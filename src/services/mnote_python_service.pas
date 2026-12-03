unit mnote_python_service;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process, pythonconnector, aipythonruntime, setmain;

type
  TMNotePythonExecutionMode = (
    mpemDLL,
    mpemProcess
  );

  { TMNotePythonService }

  TMNotePythonService = class(TComponent)
  private
    FPython: TPythonConnector;
    FRuntime: TAIPythonRuntime;
    FLastError: string;
    FLastOutput: string;
    FLastDiagnostic: TStringList;
    FCustomConfigApplied: Boolean;

    procedure ConfigurarConnector;
    procedure EnsureRuntimeDirInPath(const APythonPath: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure ApplySettings(AExecutionMode: Integer; const ADLLPath: string);
    function Start: Boolean;
    procedure Stop;

    function ExecuteCode(const ACode: string): Boolean;
    function ExecuteLines(ALines: TStrings): Boolean;
    function GetVar(const AVarName: string): string;
    function Eval(const AExpression: string): string;

    procedure GetDiagnosticReport(AReport: TStrings);

    property LastError: string read FLastError;
    property LastOutput: string read FLastOutput;
    property Python: TPythonConnector read FPython;
    property Runtime: TAIPythonRuntime read FRuntime;
  end;

function DetectSystemPythons(AExecutionMode: Integer; AResults: TStrings): Boolean;
function ResolvePythonExecutable(const AConfiguredPath: string): string;

implementation

{$IFDEF WINDOWS}
uses
  Windows;
{$ENDIF}

{ TMNotePythonService }

constructor TMNotePythonService.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  FLastError := '';
  FLastOutput := '';
  FLastDiagnostic := TStringList.Create;

  FPython := TPythonConnector.Create(Self);
  FRuntime := TAIPythonRuntime.Create(Self);

  ConfigurarConnector;
end;

destructor TMNotePythonService.Destroy;
begin
  Stop;
  FLastDiagnostic.Free;
  inherited Destroy;
end;

procedure TMNotePythonService.EnsureRuntimeDirInPath(const APythonPath: string);
var
  RuntimeDir, OldPath: string;
begin
  RuntimeDir := Trim(APythonPath);
  if RuntimeDir = '' then
    Exit;
  if FileExists(RuntimeDir) then
    RuntimeDir := ExtractFileDir(RuntimeDir)
  else if not DirectoryExists(RuntimeDir) then
    Exit;
  if RuntimeDir = '' then
    Exit;

  OldPath := SysUtils.GetEnvironmentVariable('PATH');
  if Pos(LowerCase(RuntimeDir), LowerCase(OldPath)) > 0 then
    Exit;

  {$IFDEF WINDOWS}
  Windows.SetEnvironmentVariable('PATH', PChar(RuntimeDir + PathSeparator + OldPath));
  {$ENDIF}
end;

procedure TMNotePythonService.ApplySettings(AExecutionMode: Integer;
  const ADLLPath: string);
var
  ResolvedPath, InDirPath: string;
begin
  if FPython = nil then
    Exit;

  if AExecutionMode = 0 then
    FPython.ExecutionMode := pemDLL
  else
    FPython.ExecutionMode := pemProcess;
  FPython.LoadMode := plmAuto;

  ResolvedPath := Trim(ADLLPath);
  if ResolvedPath = '' then
    ResolvedPath := ResolveBundledPythonPath(AExecutionMode);

  if (ResolvedPath <> '') and DirectoryExists(ResolvedPath) then
  begin
    InDirPath := ResolvePythonFileInDir(ResolvedPath, AExecutionMode);
    if InDirPath <> '' then
      ResolvedPath := InDirPath;
  end;

  if ResolvedPath <> '' then
    FPython.DLLPath := ResolvedPath;

  FPython.MinPythonMajor := 3;
  FPython.MinPythonMinor := 8;
  FPython.MaxPythonMajor := 3;
  FPython.MaxPythonMinor := 14;
  FCustomConfigApplied := True;
end;

procedure TMNotePythonService.ConfigurarConnector;
begin
  ApplySettings(FSetMain.PythonExecutionMode, FSetMain.DLLPath);
  FCustomConfigApplied := False;
end;

function TMNotePythonService.Start: Boolean;
begin
  FLastError := '';
  FLastOutput := '';

  if not FCustomConfigApplied then
    ConfigurarConnector;

  if Assigned(FRuntime) then
  begin
    FRuntime.DetectRuntime;
    FRuntime.ConfigureEnvironment;
  end;

  if FPython <> nil then
    EnsureRuntimeDirInPath(FPython.DLLPath);

  Result := FPython.StartPython;

  if not Result then
  begin
    FLastError := FPython.LastError;
    FPython.GetDiagnosticReport(FLastDiagnostic);
  end;
end;

procedure TMNotePythonService.Stop;
begin
  if Assigned(FPython) then
    FPython.StopExecution;
end;

function TMNotePythonService.ExecuteCode(const ACode: string): Boolean;
begin
  FLastError := '';
  FLastOutput := '';

  if not FPython.IsInitialized then
  begin
    if not Start then
      Exit(False);
  end;

  Result := FPython.ExecString(ACode);

  FLastOutput := FPython.LastOutput;

  if not Result then
    FLastError := FPython.LastError;
end;

function TMNotePythonService.ExecuteLines(ALines: TStrings): Boolean;
begin
  if ALines = nil then
  begin
    FLastError := 'Lista de linhas Python não informada.';
    Exit(False);
  end;

  Result := ExecuteCode(ALines.Text);
end;

// Implementações do GetVar e Eval corrigidas baseadas no que estiver declarado no TPythonConnector do pacote:
// Se o pacote declara GetVar como WideString ou string, vamos nos atentar.
function TMNotePythonService.GetVar(const AVarName: string): string;
begin
  Result := '';

  if not FPython.IsInitialized then
  begin
    if not Start then
      Exit;
  end;

  Result := FPython.GetVar(AVarName);
end;

function TMNotePythonService.Eval(const AExpression: string): string;
begin
  Result := '';

  if not FPython.IsInitialized then
  begin
    if not Start then
      Exit;
  end;

  Result := FPython.Eval(AExpression);
end;

procedure TMNotePythonService.GetDiagnosticReport(AReport: TStrings);
begin
  if AReport = nil then
    Exit;

  AReport.Clear;

  if Assigned(FPython) then
    FPython.GetDiagnosticReport(AReport)
  else
    AReport.Add('TPythonConnector não criado.');
end;

function RunCommandCapture(const AExe: string; const AArgs: array of string;
  out AOutput: string): Boolean;
var
  P: TProcess;
  I: Integer;
  SL: TStringList;
begin
  Result := False;
  AOutput := '';
  P := TProcess.Create(nil);
  SL := TStringList.Create;
  try
    P.Executable := AExe;
    for I := Low(AArgs) to High(AArgs) do
      P.Parameters.Add(AArgs[I]);
    P.Options := [poWaitOnExit, poUsePipes, poNoConsole, poStderrToOutPut];
    try
      P.Execute;
      SL.LoadFromStream(P.Output);
      AOutput := SL.Text;
      Result := (P.ExitStatus = 0);
    except
      Result := False;
    end;
  finally
    SL.Free;
    P.Free;
  end;
end;

function QueryPythonVersionLabel(const APythonExe: string): string;
var
  OutStr: string;
begin
  Result := '';
  if not FileExists(APythonExe) then
    Exit;
  if RunCommandCapture(APythonExe, ['--version'], OutStr) then
    Result := Trim(OutStr);
  if Result = '' then
    Result := ExtractFileName(APythonExe);
end;

function DetectSystemPythons(AExecutionMode: Integer; AResults: TStrings): Boolean;
var
  Seen: TStringList;

  procedure AddCandidatePath(const ACandidatePath, ALabelHint: string);
  var
    TargetPath, ExePath, DirPath, LabelStr, Key: string;
  begin
    TargetPath := Trim(ACandidatePath);
    if TargetPath = '' then
      Exit;

    if DirectoryExists(TargetPath) then
      DirPath := IncludeTrailingPathDelimiter(TargetPath)
    else if FileExists(TargetPath) then
      DirPath := IncludeTrailingPathDelimiter(ExtractFileDir(TargetPath))
    else
      Exit;

    ExePath := ResolvePythonFileInDir(DirPath, 1);
    if AExecutionMode = 0 then
    begin
      TargetPath := ResolvePythonFileInDir(DirPath, 0);
      if TargetPath = '' then
        TargetPath := ExePath;
    end
    else
      TargetPath := ExePath;

    if (TargetPath = '') or (not FileExists(TargetPath)) then
      Exit;

    Key := LowerCase(TargetPath);
    if Seen.IndexOf(Key) >= 0 then
      Exit;
    Seen.Add(Key);

    if ALabelHint <> '' then
      LabelStr := ALabelHint
    else if (ExePath <> '') and FileExists(ExePath) then
      LabelStr := QueryPythonVersionLabel(ExePath)
    else
      LabelStr := ExtractFileName(TargetPath);

    AResults.Add(LabelStr + ' - ' + TargetPath + '=' + TargetPath);
  end;

  procedure ScanWildcardDirs(const ABasedir, APattern: string);
  var
    SR: TSearchRec;
  begin
    if not DirectoryExists(ABasedir) then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(ABasedir) + APattern, faDirectory, SR) = 0 then
    begin
      try
        repeat
          if ((SR.Attr and faDirectory) <> 0) and (SR.Name <> '.') and (SR.Name <> '..') then
            AddCandidatePath(IncludeTrailingPathDelimiter(ABasedir) + SR.Name, '');
        until FindNext(SR) <> 0;
      finally
        SysUtils.FindClose(SR);
      end;
    end;
  end;

var
  Bundled, OutStr, LineStr, ExePart: string;
  Lines: TStringList;
  I, DashPos: Integer;
begin
  Result := False;
  if AResults = nil then
    Exit;
  AResults.Clear;
  Seen := TStringList.Create;
  Lines := TStringList.Create;
  try
    Bundled := ResolveBundledPythonPath(AExecutionMode);
    if Bundled <> '' then
      AddCandidatePath(Bundled, 'Runtime Embutido (CHATGPT-AI)');

    {$IFDEF WINDOWS}
    if RunCommandCapture('py', ['-0p'], OutStr) then
    begin
      Lines.Text := OutStr;
      for I := 0 to Lines.Count - 1 do
      begin
        LineStr := Trim(Lines[I]);
        if LineStr = '' then
          Continue;
        DashPos := Pos(':', LineStr);
        if DashPos > 1 then
        begin
          ExePart := Trim(Copy(LineStr, DashPos - 1, Length(LineStr)));
          if FileExists(ExePart) then
            AddCandidatePath(ExePart, '');
        end;
      end;
    end;

    if RunCommandCapture('where', ['python'], OutStr) then
    begin
      Lines.Text := OutStr;
      for I := 0 to Lines.Count - 1 do
        if FileExists(Trim(Lines[I])) then
          AddCandidatePath(Trim(Lines[I]), '');
    end;

    ScanWildcardDirs(SysUtils.GetEnvironmentVariable('LocalAppData') + '\Programs\Python', 'Python*');
    ScanWildcardDirs('C:\', 'Python*');
    ScanWildcardDirs(SysUtils.GetEnvironmentVariable('ProgramFiles'), 'Python*');
    {$ELSE}
    if RunCommandCapture('which', ['-a', 'python3'], OutStr) then
    begin
      Lines.Text := OutStr;
      for I := 0 to Lines.Count - 1 do
        if FileExists(Trim(Lines[I])) then
          AddCandidatePath(Trim(Lines[I]), '');
    end;
    AddCandidatePath('/usr/bin/python3', '');
    AddCandidatePath('/usr/local/bin/python3', '');
    {$ENDIF}

    Result := AResults.Count > 0;
  finally
    Lines.Free;
    Seen.Free;
  end;
end;

function ResolvePythonExecutable(const AConfiguredPath: string): string;
var
  DirPath, Candidate: string;
  Detected: TStringList;
begin
  Result := '';
  Candidate := Trim(AConfiguredPath);
  if Candidate <> '' then
  begin
    if FileExists(Candidate) then
    begin
      if Pos('python', LowerCase(ExtractFileName(Candidate))) > 0 then
      begin
        if (ExtractFileExt(Candidate) = '.exe') or (ExtractFileExt(Candidate) = '') then
          Exit(Candidate);
      end;
      DirPath := ExtractFileDir(Candidate);
      Candidate := ResolvePythonFileInDir(DirPath, 1);
      if (Candidate <> '') and FileExists(Candidate) then
        Exit(Candidate);
    end
    else if DirectoryExists(Candidate) then
    begin
      Candidate := ResolvePythonFileInDir(Candidate, 1);
      if (Candidate <> '') and FileExists(Candidate) then
        Exit(Candidate);
    end;
  end;

  Detected := TStringList.Create;
  try
    if DetectSystemPythons(1, Detected) and (Detected.Count > 0) then
      Result := Detected.ValueFromIndex[0];
  finally
    Detected.Free;
  end;
end;

end.
