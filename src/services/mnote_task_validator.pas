unit mnote_task_validator;

{ Validação obrigatória das tarefas executadas pela IA no orquestrador.

  Para cada tarefa: verificação de sintaxe/compilação dos arquivos que ela
  gravou (Python, PHP, JavaScript, JSON, Lazarus/Free Pascal) e o comando de
  validação que a própria IA indicou para a tarefa.
  Validação final do projeto: compila os projetos .lpi e executa os testes
  automatizados (pytest/unittest, npm, cargo, go, make, .lpi de testes).

  Roda numa thread própria para não travar a interface; o resultado volta
  pelo evento OnDone, executado na thread da interface. }

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, mnote_process_service;

type

  { TMNoteTaskValidator }

  TMNoteTaskValidator = class(TThread)
  private
    FRoot: string;
    FTaskID: string;
    FFiles: TStringList;
    FCommand: string;
    FFinal: Boolean;
    FPassed: Boolean;
    FNoTests: Boolean;
    FChecks: Integer;
    FOutput: TStringList;
    FOnDone: TNotifyEvent;
    FProcess: TMNoteProcessService;
    procedure DoDone;
    function RunStep(const ATitle, ACommand, ADir: string;
      AOptionalTool: Boolean): Boolean;
    procedure CheckJSON(const AFile: string);
    procedure ValidateFiles;
    procedure ValidateFinal;
  protected
    procedure Execute; override;
  public
    constructor Create(const ARoot, ATaskID: string; AFiles: TStrings;
      const ACommand: string; AFinal: Boolean; AOnDone: TNotifyEvent);
    destructor Destroy; override;
    procedure Cancel;
    function OutputText: string;
    property TaskID: string read FTaskID;
    property Final: Boolean read FFinal;
    property Passed: Boolean read FPassed;
    property NoTests: Boolean read FNoTests;
    property Checks: Integer read FChecks;
  end;

{ Comando de compilação do Lazarus (lazbuild) disponível nesta máquina. }
function MNoteLazbuildCommand: string;

implementation

uses
  StrUtils, FileUtil, mnote_ai_system_actions, mnote_ai_extra_actions;

function MNoteLazbuildCommand: string;
begin
  {$IFDEF WINDOWS}
  if FileExists('C:\lazarus\lazbuild.exe') then
    Exit('"C:\lazarus\lazbuild.exe"');
  {$ENDIF}
  Result := 'lazbuild';
end;

function PythonCmd: string;
begin
  {$IFDEF WINDOWS}
  Result := 'python';
  {$ELSE}
  Result := 'python3';
  {$ENDIF}
end;

function Q(const S: string): string;
begin
  Result := '"' + S + '"';
end;

function TailText(const S: string; AMax: Integer): string;
begin
  if Length(S) <= AMax then Result := S
  else Result := '...' + Copy(S, Length(S) - AMax + 1, AMax);
end;

{ TMNoteTaskValidator }

constructor TMNoteTaskValidator.Create(const ARoot, ATaskID: string;
  AFiles: TStrings; const ACommand: string; AFinal: Boolean;
  AOnDone: TNotifyEvent);
begin
  inherited Create(True);
  FreeOnTerminate := True;
  FRoot := IncludeTrailingPathDelimiter(ARoot);
  FTaskID := ATaskID;
  FFiles := TStringList.Create;
  if AFiles <> nil then FFiles.Assign(AFiles);
  FCommand := Trim(ACommand);
  FFinal := AFinal;
  FOnDone := AOnDone;
  FOutput := TStringList.Create;
  FProcess := TMNoteProcessService.Create;
  FPassed := True;
end;

destructor TMNoteTaskValidator.Destroy;
begin
  FProcess.Free;
  FOutput.Free;
  FFiles.Free;
  inherited Destroy;
end;

procedure TMNoteTaskValidator.Cancel;
begin
  Terminate;
  FProcess.Cancel;
end;

function TMNoteTaskValidator.OutputText: string;
begin
  Result := TailText(FOutput.Text, 12000);
end;

procedure TMNoteTaskValidator.DoDone;
begin
  if Assigned(FOnDone) then FOnDone(Self);
end;

{ Executa um passo. AOptionalTool: se a ferramenta não existir na máquina
  (cmd 9009 / sh 127), o passo é ignorado em vez de reprovar. }
function TMNoteTaskValidator.RunStep(const ATitle, ACommand, ADir: string;
  AOptionalTool: Boolean): Boolean;
var
  Params: TJSONObject;
  Data: TJSONData;
  Truncated: Boolean;
  Error, Text: string;
begin
  Result := True;
  if Terminated then Exit(False);
  Params := TJSONObject.Create;
  Data := nil;
  try
    Params.Add('command', ACommand);
    Params.Add('working_dir', ADir);
    Params.Add('timeout_seconds', 600);
    Result := MNoteAIRunCommand(FProcess, Params, ADir, Data, Truncated, Error);
    Text := Trim(FProcess.StdOut + LineEnding + FProcess.StdErr);
    if (not Result) and AOptionalTool and
      ((FProcess.ExitCode = 9009) or (FProcess.ExitCode = 127) or
       (Pos('não é reconhecido', Text) > 0) or
       (Pos('is not recognized', Text) > 0) or
       (Pos('not found', LowerCase(Text)) > 0)) then
    begin
      FOutput.Add('○ ' + ATitle + ': ferramenta não instalada, verificação ignorada.');
      Exit(True);
    end;
    Inc(FChecks);
    if Result then
      FOutput.Add('✔ ' + ATitle)
    else
    begin
      FPassed := False;
      FOutput.Add('✖ ' + ATitle + ' (código ' + IntToStr(FProcess.ExitCode) + ')');
      FOutput.Add('  comando: ' + ACommand);
      if Text <> '' then FOutput.Add(TailText(Text, 3000))
      else if Error <> '' then FOutput.Add(Error);
    end;
  finally
    Data.Free;
    Params.Free;
  end;
end;

procedure TMNoteTaskValidator.CheckJSON(const AFile: string);
var
  L: TStringList;
  D: TJSONData;
begin
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(AFile);
      D := GetJSON(L.Text);
      D.Free;
      Inc(FChecks);
      FOutput.Add('✔ JSON válido: ' + ExtractFileName(AFile));
    except
      on E: Exception do
      begin
        Inc(FChecks);
        FPassed := False;
        FOutput.Add('✖ JSON inválido: ' + ExtractFileName(AFile) + ': ' + E.Message);
      end;
    end;
  finally
    L.Free;
  end;
end;

procedure TMNoteTaskValidator.ValidateFiles;
var
  I, J: Integer;
  F, Ext, Lpi, Cmd, Targets, Rest: string;
  Parts: TStringList;
  Lpis, Built: TStringList;
  HasPascal: Boolean;
begin
  HasPascal := False;
  for I := 0 to FFiles.Count - 1 do
  begin
    if Terminated then Exit;
    F := FFiles[I];
    if ExtractFileDrive(F) = '' then
      F := FRoot + StringReplace(F, '/', PathDelim, [rfReplaceAll]);
    if not FileExists(F) then
    begin
      FPassed := False;
      FOutput.Add('✖ Arquivo da tarefa não existe: ' + FFiles[I]);
      Continue;
    end;
    Ext := LowerCase(ExtractFileExt(F));
    if Ext = '.py' then
      RunStep('Python compila: ' + FFiles[I], PythonCmd + ' -m py_compile ' + Q(F),
        ExtractFileDir(F), True)
    else if Ext = '.php' then
      RunStep('PHP sem erro de sintaxe: ' + FFiles[I], 'php -l ' + Q(F),
        ExtractFileDir(F), True)
    else if (Ext = '.js') or (Ext = '.mjs') or (Ext = '.cjs') then
      RunStep('JavaScript sem erro de sintaxe: ' + FFiles[I], 'node --check ' + Q(F),
        ExtractFileDir(F), True)
    else if Ext = '.json' then
      CheckJSON(F)
    else if (Ext = '.pas') or (Ext = '.pp') or (Ext = '.lpr') or (Ext = '.inc') or
      (Ext = '.lfm') or (Ext = '.lpi') then
      HasPascal := True;
  end;
  if HasPascal and not Terminated then
  begin
    Lpis := FindAllFiles(ExcludeTrailingPathDelimiter(FRoot), '*.lpi', True);
    Built := TStringList.Create;
    try
      for I := 0 to FFiles.Count - 1 do
      begin
        Ext := LowerCase(ExtractFileExt(FFiles[I]));
        if not ((Ext = '.pas') or (Ext = '.pp') or (Ext = '.lpr') or
          (Ext = '.inc') or (Ext = '.lfm') or (Ext = '.lpi')) then Continue;
        F := FRoot + StringReplace(FFiles[I], '/', PathDelim, [rfReplaceAll]);
        { o .lpi mais próximo acima do arquivo }
        Lpi := '';
        for J := 0 to Lpis.Count - 1 do
          if (Pos('backup', LowerCase(Lpis[J])) = 0) and
            AnsiStartsText(IncludeTrailingPathDelimiter(ExtractFileDir(Lpis[J])),
              IncludeTrailingPathDelimiter(ExtractFileDir(F))) and
            ((Lpi = '') or (Length(Lpis[J]) > Length(Lpi))) then
            Lpi := Lpis[J];
        if (Lpi <> '') and (Built.IndexOf(Lpi) < 0) then
        begin
          Built.Add(Lpi);
          RunStep('Compila ' + ExtractFileName(Lpi),
            MNoteLazbuildCommand + ' ' + Q(Lpi), ExtractFileDir(Lpi), True);
        end;
      end;
      if Built.Count = 0 then
        FOutput.Add('○ Fontes Pascal sem projeto .lpi: compilação ficará para a validação final.');
    finally
      Built.Free;
      Lpis.Free;
    end;
  end;
  if (FCommand <> '') and not Terminated then
  begin
    Cmd := FCommand;
    { pytest ausente é falha de ambiente, não do código: roda os mesmos testes
      com o executor embutido em vez de gerar tarefas de correção sem fim. }
    if (Pos('pytest', LowerCase(Cmd)) > 0) and
      not MNotePythonHasModule(FProcess, ExcludeTrailingPathDelimiter(FRoot), 'pytest') then
    begin
      Targets := '';
      Rest := Copy(Cmd, Pos('pytest', LowerCase(Cmd)) + Length('pytest'), MaxInt);
      Parts := TStringList.Create;
      try
        Parts.Delimiter := ' ';
        Parts.StrictDelimiter := True;
        Parts.DelimitedText := Rest;
        for I := 0 to Parts.Count - 1 do
          if (Trim(Parts[I]) <> '') and (Parts[I][1] <> '-') then
            Targets := Targets + ' ' + Q(Trim(Parts[I]));
      finally
        Parts.Free;
      end;
      Cmd := MNotePythonTestRunnerCommand(FRoot, Targets);
      FOutput.Add('○ pytest não está instalado neste Python: os testes rodam com o executor embutido do MNote2.');
    end;
    RunStep('Validação da tarefa: ' + FCommand, Cmd,
      ExcludeTrailingPathDelimiter(FRoot), False);
  end;
end;

procedure TMNoteTaskValidator.ValidateFinal;
var
  Lpis: TStringList;
  I, Count: Integer;
  Data: TJSONData;
  Truncated: Boolean;
  Error, Text: string;
begin
  { 1) compila os projetos Lazarus (até 3) }
  Lpis := FindAllFiles(ExcludeTrailingPathDelimiter(FRoot), '*.lpi', True);
  try
    Count := 0;
    for I := 0 to Lpis.Count - 1 do
    begin
      if Terminated or (Count >= 3) then Break;
      if (Pos(PathDelim + 'backup' + PathDelim, LowerCase(Lpis[I])) > 0) or
        (Pos(PathDelim + '.mnote' + PathDelim, LowerCase(Lpis[I])) > 0) then Continue;
      Inc(Count);
      RunStep('Compila ' + ExtractFileName(Lpis[I]),
        MNoteLazbuildCommand + ' ' + Q(Lpis[I]), ExtractFileDir(Lpis[I]), True);
    end;
  finally
    Lpis.Free;
  end;
  { 2) verifica a sintaxe de todos os fontes Python/PHP/JS do projeto }
  Lpis := FindAllFiles(ExcludeTrailingPathDelimiter(FRoot), '*.py;*.php;*.js', True);
  try
    for I := 0 to Lpis.Count - 1 do
    begin
      if Terminated or (I >= 60) then Break;
      if (Pos('node_modules', LowerCase(Lpis[I])) > 0) or
        (Pos(PathDelim + '.', Lpis[I]) > 0) or
        (Pos('backup', LowerCase(Lpis[I])) > 0) then Continue;
      FFiles.Clear;
      FFiles.Add(Lpis[I]);
      ValidateFiles;
    end;
  finally
    Lpis.Free;
  end;
  if Terminated then Exit;
  { 3) testes automatizados (obrigatórios) }
  Data := nil;
  try
    if MNoteAIRunTests(FProcess, nil, ExcludeTrailingPathDelimiter(FRoot), Data,
      Truncated, Error) then
    begin
      Inc(FChecks);
      FOutput.Add('✔ Testes automatizados passaram');
      Text := Trim(FProcess.StdOut + LineEnding + FProcess.StdErr);
      if Text <> '' then FOutput.Add(TailText(Text, 1500));
    end
    else if (Pos('Não identifiquei testes', Error) > 0) or
      (Pos('NENHUM TESTE ENCONTRADO', FProcess.StdOut) > 0) then
    begin
      FNoTests := True;
      FOutput.Add('✖ O projeto não tem testes automatizados (obrigatórios).');
    end
    else
    begin
      Inc(FChecks);
      FPassed := False;
      FOutput.Add('✖ Testes automatizados falharam');
      Text := Trim(FProcess.StdOut + LineEnding + FProcess.StdErr);
      if Text <> '' then FOutput.Add(TailText(Text, 4000))
      else FOutput.Add(Error);
    end;
  finally
    Data.Free;
  end;
end;

procedure TMNoteTaskValidator.Execute;
begin
  try
    if FFinal then ValidateFinal
    else ValidateFiles;
    if Terminated then
    begin
      FPassed := False;
      FOutput.Add('Validação interrompida.');
    end;
  except
    on E: Exception do
    begin
      FPassed := False;
      FOutput.Add('Erro na validação: ' + E.Message);
    end;
  end;
  Synchronize(@DoDone);
end;

end.
