unit mnote_ai_system_actions;

{ Ações da IA que atuam fora do projeto:
  - Sistema operacional: executar comando, instalar/remover/atualizar/listar
    programas por gerenciador de pacotes (winget, choco, scoop, pip, npm, apt).
  - Banco de dados (ZEOS): perfis de conexão, criar banco, consultar (SELECT),
    executar DDL/DML, listar tabelas e gerar o dicionário de dados.

  Tudo aqui roda na thread do agente; nada toca a interface. Os perfis de
  conexão ficam no diretório de configuração do usuário (fora do projeto,
  para que senhas não sejam versionadas por engano). }

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, mnote_process_service;

{ ---- Sistema operacional ---- }

function MNoteAIRunCommand(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ADefaultDir: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
{ AOperation: install | uninstall | upgrade | search | list }
function MNoteAIPackageOperation(AProcess: TMNoteProcessService;
  const AOperation: string; AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;

{ ---- Banco de dados ---- }

procedure MNoteAIDBSetDefaultLibrary(const AProtocol, ALibrary: string);
function MNoteAIDBConnectionsFile: string;
function MNoteAIDBListConnections(out AData: TJSONData;
  out AError: string): Boolean;
function MNoteAIDBSaveConnection(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
function MNoteAIDBDeleteConnection(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
function MNoteAIDBTestConnection(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
function MNoteAIDBCreateDatabase(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
function MNoteAIDBListTables(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIDBQuery(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIDBExecute(AParameters: TJSONObject; out AData: TJSONData;
  out AError: string): Boolean;
{ Gera o dicionário ao vivo pela conexão nomeada (PostgreSQL/SQLite).
  ADictionaryJSON recebe o JSON completo, para alimentar o cache da IA. }
function MNoteAIDBGenerateDictionary(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean; out ADictionaryJSON,
  ADictionaryMarkdown, AError: string): Boolean;
{ Verdadeiro se o SQL é somente leitura (SELECT/WITH/SHOW/EXPLAIN...). }
function MNoteAIDBIsReadOnlySQL(const ASQL: string): Boolean;
function MNoteAIDBNormalizeProtocol(const AValue: string): string;
{ Abre a conexão do perfil nomeado (parâmetro connection). Quem chama libera. }
function MNoteAIDBOpenConnection(AParameters: TJSONObject; out AProfile,
  AError: string): TObject;
{ Exporta o resultado de um SELECT para CSV ou JSON em AFileName. }
function MNoteAIDBExport(AParameters: TJSONObject; const AFileName: string;
  out AData: TJSONData; out AError: string): Boolean;

{ ---- Servidores remotos (SSH/OpenSSH, perfis do Gerenciador SSH) ---- }

function MNoteAISSHProfilesFile: string;
function MNoteAIRemoteProfiles(out AData: TJSONData;
  out AError: string): Boolean;
function MNoteAIRemoteExec(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIRemoteListDir(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIRemoteReadFile(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIRemoteWriteFile(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
function MNoteAIRemoteReplaceInFile(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
function MNoteAIRemoteCreateDirectory(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;

implementation

uses
  SyncObjs, Process, LazUTF8, FileUtil, DB, ZConnection, ZDataset, ZSqlProcessor,
  ZScriptParser, mnote_db_dictionary_service;

var
  DBLock: TCriticalSection;
  DefaultLibraries: TStringList;

function ParamStr(AParams: TJSONObject; const AName, ADefault: string): string;
var
  Value: TJSONData;
begin
  Result := ADefault;
  if AParams = nil then Exit;
  Value := AParams.Find(AName);
  if (Value <> nil) and (Value.JSONType in [jtString, jtNumber, jtBoolean]) then
    Result := Value.AsString;
end;

function ParamInt(AParams: TJSONObject; const AName: string;
  ADefault: Integer): Integer;
begin
  Result := StrToIntDef(ParamStr(AParams, AName, IntToStr(ADefault)), ADefault);
end;

function ParamBool(AParams: TJSONObject; const AName: string;
  ADefault: Boolean): Boolean;
var
  Value: TJSONData;
begin
  Result := ADefault;
  if AParams = nil then Exit;
  Value := AParams.Find(AName);
  if Value = nil then Exit;
  if Value.JSONType = jtBoolean then Result := Value.AsBoolean
  else if Value.JSONType = jtString then
    Result := SameText(Value.AsString, 'true') or (Value.AsString = '1') or
      SameText(Value.AsString, 'sim');
end;

function LimitOutput(const AText: string; AMax: Integer;
  var ATruncated: Boolean): string;
begin
  if Length(AText) <= AMax then Exit(AText);
  ATruncated := True;
  { Mantém o começo e o fim, onde costumam estar o comando e o erro. }
  Result := Copy(AText, 1, AMax div 3) + LineEnding +
    Format('... [%d caracteres omitidos] ...', [Length(AText) - AMax]) +
    LineEnding + Copy(AText, Length(AText) - (AMax * 2 div 3) + 1, MaxInt);
end;

function ConsoleText(const AText: string): string;
begin
  {$IFDEF WINDOWS}
  if FindInvalidUTF8Codepoint(PChar(AText), Length(AText)) >= 0 then
    Result := ConsoleToUTF8(AText)
  else
    Result := AText;
  {$ELSE}
  Result := AText;
  {$ENDIF}
end;

function ResolveExecutable(const AName: string): string;
begin
  Result := FindDefaultExecutablePath(AName);
  if Result = '' then Result := AName;
end;

function ProcessResult(AProcess: TMNoteProcessService;
  const ACommandLine: string; AMaxChars: Integer; out ATruncated: Boolean;
  AExecuted: Boolean): TJSONObject;
begin
  ATruncated := False;
  Result := TJSONObject.Create;
  Result.Add('command', ACommandLine);
  Result.Add('executed', AExecuted);
  Result.Add('exit_code', AProcess.ExitCode);
  Result.Add('timed_out', AProcess.TimedOut);
  Result.Add('cancelled', AProcess.WasCancelled);
  Result.Add('stdout', LimitOutput(ConsoleText(AProcess.StdOut),
    AMaxChars, ATruncated));
  Result.Add('stderr', LimitOutput(ConsoleText(AProcess.StdErr),
    AMaxChars div 3, ATruncated));
  if AProcess.LastError <> '' then
    Result.Add('process_error', AProcess.LastError);
end;

function MNoteAIRunCommand(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ADefaultDir: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Command, WorkDir, Shell: string;
  Args: TStringList;
  TimeoutSec: Integer;
  Executed: Boolean;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AError := '';
  Command := Trim(ParamStr(AParameters, 'command', ''));
  if Command = '' then
  begin
    AError := 'command é obrigatório.';
    Exit;
  end;
  WorkDir := Trim(ParamStr(AParameters, 'working_dir', ''));
  if WorkDir = '' then WorkDir := ADefaultDir;
  if (WorkDir <> '') and not DirectoryExists(WorkDir) then
  begin
    AError := 'working_dir não existe: ' + WorkDir;
    Exit;
  end;
  TimeoutSec := ParamInt(AParameters, 'timeout_seconds', 300);
  if TimeoutSec < 5 then TimeoutSec := 5;
  if TimeoutSec > 3600 then TimeoutSec := 3600;
  Args := TStringList.Create;
  try
    {$IFDEF WINDOWS}
    Shell := ResolveExecutable('cmd.exe');
    Args.Add('/d');
    Args.Add('/s');
    Args.Add('/c');
    Args.Add(Command);
    {$ELSE}
    Shell := '/bin/sh';
    Args.Add('-c');
    Args.Add(Command);
    {$ENDIF}
    Executed := AProcess.Execute(Shell, Args, WorkDir,
      Cardinal(TimeoutSec) * 1000);
    AData := ProcessResult(AProcess, Command, 20000, ATruncated, Executed);
    TJSONObject(AData).Add('working_dir', WorkDir);
    Result := Executed and (AProcess.ExitCode = 0);
    if not Executed then AError := AProcess.LastError
    else if AProcess.ExitCode <> 0 then
      AError := Format('O comando terminou com código %d.',
        [AProcess.ExitCode]);
  finally
    Args.Free;
  end;
end;

function ValidPackageName(const AName: string): Boolean;
var
  C: Char;
begin
  Result := (Trim(AName) <> '') and (Length(AName) <= 200);
  if not Result then Exit;
  for C in AName do
    if not (C in ['A'..'Z', 'a'..'z', '0'..'9', '.', '_', '-', '+', '@',
      '/', ':', '=', '<', '>', '~', ' ']) then Exit(False);
end;

function DefaultPackageManager: string;
begin
  {$IFDEF WINDOWS}
  Result := 'winget';
  {$ELSE}
  if FileExists('/usr/bin/apt-get') then Result := 'apt'
  else if FileExists('/usr/bin/dnf') then Result := 'dnf'
  else Result := 'apt';
  {$ENDIF}
end;

function MNoteAIPackageOperation(AProcess: TMNoteProcessService;
  const AOperation: string; AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Manager, Package, Op, Exe, CommandLine, Version: string;
  Args: TStringList;
  Executed, NeedsPackage: Boolean;
  I: Integer;

  procedure Add(const AValues: array of string);
  var
    J: Integer;
  begin
    for J := Low(AValues) to High(AValues) do Args.Add(AValues[J]);
  end;

  procedure UseSudo(const AProgram: string);
  begin
    { sudo -n não pede senha: se não houver permissão, falha com mensagem
      clara em vez de travar esperando entrada. }
    Exe := '/usr/bin/sudo';
    Add(['-n', AProgram]);
  end;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AError := '';
  Op := LowerCase(Trim(AOperation));
  Manager := LowerCase(Trim(ParamStr(AParameters, 'manager', '')));
  if Manager = '' then Manager := DefaultPackageManager;
  Package := Trim(ParamStr(AParameters, 'package', ''));
  if Package = '' then Package := Trim(ParamStr(AParameters, 'query', ''));
  Version := Trim(ParamStr(AParameters, 'version', ''));
  NeedsPackage := (Op = 'install') or (Op = 'uninstall') or (Op = 'search');
  if NeedsPackage and (Package = '') then
  begin
    AError := 'package é obrigatório.';
    Exit;
  end;
  if ((Package <> '') and not ValidPackageName(Package)) or
    ((Version <> '') and not ValidPackageName(Version)) then
  begin
    AError := 'Nome de pacote/versão contém caracteres não permitidos.';
    Exit;
  end;

  Args := TStringList.Create;
  try
    if Manager = 'winget' then
    begin
      Exe := 'winget';
      if Op = 'install' then
      begin
        Add(['install', '--id', Package, '-e', '--silent',
          '--accept-package-agreements', '--accept-source-agreements',
          '--disable-interactivity']);
        if Version <> '' then Add(['--version', Version]);
      end
      else if Op = 'uninstall' then
        Add(['uninstall', '--id', Package, '-e', '--silent',
          '--disable-interactivity'])
      else if Op = 'upgrade' then
      begin
        if Package = '' then Add(['upgrade', '--all'])
        else Add(['upgrade', '--id', Package, '-e']);
        Add(['--silent', '--accept-package-agreements',
          '--accept-source-agreements', '--disable-interactivity']);
      end
      else if Op = 'search' then
        Add(['search', Package, '--accept-source-agreements',
          '--disable-interactivity'])
      else
      begin
        Add(['list', '--accept-source-agreements', '--disable-interactivity']);
        if Package <> '' then Args.Add(Package);
      end;
    end
    else if Manager = 'choco' then
    begin
      Exe := 'choco';
      if Op = 'install' then
      begin
        Add(['install', Package, '-y', '--no-progress']);
        if Version <> '' then Add(['--version', Version]);
      end
      else if Op = 'uninstall' then Add(['uninstall', Package, '-y'])
      else if Op = 'upgrade' then
      begin
        if Package = '' then Add(['upgrade', 'all', '-y'])
        else Add(['upgrade', Package, '-y']);
      end
      else if Op = 'search' then Add(['search', Package])
      else Add(['list']);
    end
    else if Manager = 'scoop' then
    begin
      Exe := 'scoop.cmd';
      if Op = 'install' then Add(['install', Package])
      else if Op = 'uninstall' then Add(['uninstall', Package])
      else if Op = 'upgrade' then
      begin
        if Package = '' then Add(['update', '*']) else Add(['update', Package]);
      end
      else if Op = 'search' then Add(['search', Package])
      else Add(['list']);
    end
    else if (Manager = 'pip') or (Manager = 'pip3') then
    begin
      {$IFDEF WINDOWS}Exe := 'python';{$ELSE}Exe := 'python3';{$ENDIF}
      Add(['-m', 'pip']);
      if Op = 'install' then
      begin
        if Version <> '' then Add(['install', Package + '==' + Version])
        else Add(['install', Package]);
      end
      else if Op = 'uninstall' then Add(['uninstall', '-y', Package])
      else if Op = 'upgrade' then Add(['install', '--upgrade', Package])
      else if Op = 'search' then Add(['index', 'versions', Package])
      else Add(['list']);
    end
    else if Manager = 'npm' then
    begin
      {$IFDEF WINDOWS}Exe := 'npm.cmd';{$ELSE}Exe := 'npm';{$ENDIF}
      if Op = 'install' then
      begin
        if Version <> '' then Add(['install', '-g', Package + '@' + Version])
        else Add(['install', '-g', Package]);
      end
      else if Op = 'uninstall' then Add(['uninstall', '-g', Package])
      else if Op = 'upgrade' then Add(['update', '-g', Package])
      else if Op = 'search' then Add(['search', Package])
      else Add(['list', '-g', '--depth=0']);
    end
    else if (Manager = 'apt') or (Manager = 'dnf') then
    begin
      if Op = 'search' then
      begin
        if Manager = 'apt' then Exe := 'apt-cache' else Exe := 'dnf';
        Add(['search', Package]);
      end
      else if Op = 'list' then
      begin
        if Manager = 'apt' then
        begin
          Exe := 'dpkg-query';
          Add(['-W', '-f=${Package} ${Version}\n']);
        end
        else
        begin
          Exe := 'dnf';
          Add(['list', 'installed']);
        end;
        if Package <> '' then Args.Add(Package);
      end
      else
      begin
        if Manager = 'apt' then UseSudo('apt-get') else UseSudo('dnf');
        if Op = 'install' then Add(['install', '-y', Package])
        else if Op = 'uninstall' then Add(['remove', '-y', Package])
        else if Package = '' then Add(['upgrade', '-y'])
        else Add(['install', '--only-upgrade', '-y', Package]);
      end;
    end
    else
    begin
      AError := 'Gerenciador não suportado: ' + Manager +
        ' (use winget, choco, scoop, pip, npm, apt ou dnf).';
      Exit;
    end;

    if (Op <> 'install') and (Op <> 'uninstall') and (Op <> 'upgrade') and
      (Op <> 'search') and (Op <> 'list') then
    begin
      AError := 'Operação de pacote inválida: ' + Op;
      Exit;
    end;

    CommandLine := Exe;
    for I := 0 to Args.Count - 1 do CommandLine := CommandLine + ' ' + Args[I];
    Executed := AProcess.Execute(ResolveExecutable(Exe), Args, '',
      30 * 60 * 1000);
    AData := ProcessResult(AProcess, CommandLine, 16000, ATruncated, Executed);
    TJSONObject(AData).Add('manager', Manager);
    TJSONObject(AData).Add('operation', Op);
    Result := Executed and (AProcess.ExitCode = 0);
    if not Executed then
      AError := 'Não foi possível executar ' + Exe + ': ' + AProcess.LastError
    else if AProcess.ExitCode <> 0 then
      AError := Format('%s terminou com código %d.', [Exe, AProcess.ExitCode]);
  finally
    Args.Free;
  end;
end;

{ ---- Banco de dados ---- }

procedure MNoteAIDBSetDefaultLibrary(const AProtocol, ALibrary: string);
var
  Key: string;
begin
  Key := MNoteAIDBNormalizeProtocol(AProtocol);
  DBLock.Acquire;
  try
    DefaultLibraries.Values[Key] := ALibrary;
  finally
    DBLock.Release;
  end;
end;

function DefaultLibrary(const AProtocol: string): string;
begin
  DBLock.Acquire;
  try
    Result := DefaultLibraries.Values[AProtocol];
  finally
    DBLock.Release;
  end;
end;

function MNoteAIDBNormalizeProtocol(const AValue: string): string;
var
  V: string;
begin
  V := LowerCase(Trim(AValue));
  if (V = 'postgres') or (V = 'postgresql') or (V = 'pg') or
    (Pos('postgresql', V) = 1) then Result := 'postgresql'
  else if (V = 'mysql') or (V = 'mariadb') or (Pos('mysql', V) = 1) or
    (Pos('mariadb', V) = 1) then Result := 'mysql'
  else if (V = 'sqlite') or (V = 'sqlite3') or (V = 'sqlite-3') then
    Result := 'sqlite'
  else if (V = 'mssql') or (V = 'sqlserver') or (V = 'sql server') then
    Result := 'mssql'
  else if (V = 'firebird') or (V = 'interbase') or (Pos('firebird', V) = 1) then
    Result := 'firebird'
  else if V = 'oracle' then Result := 'oracle'
  else Result := V;
end;

function MNoteAIDBConnectionsFile: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
    'ai_db_connections.json';
end;

function LoadStore: TJSONObject;
var
  Lines: TStringList;
  Data: TJSONData;
begin
  Result := nil;
  if FileExists(MNoteAIDBConnectionsFile) then
  begin
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(MNoteAIDBConnectionsFile);
      try
        Data := GetJSON(Lines.Text);
        if Data is TJSONObject then Result := TJSONObject(Data)
        else Data.Free;
      except
        Result := nil;
      end;
    finally
      Lines.Free;
    end;
  end;
  if Result = nil then Result := TJSONObject.Create;
  if Result.Find('connections', jtArray) = nil then
  begin
    if Result.IndexOfName('connections') >= 0 then Result.Delete('connections');
    Result.Add('connections', TJSONArray.Create);
  end;
end;

function SaveStore(AStore: TJSONObject; out AError: string): Boolean;
var
  Lines: TStringList;
begin
  AError := '';
  Result := False;
  try
    ForceDirectories(ExtractFileDir(MNoteAIDBConnectionsFile));
    Lines := TStringList.Create;
    try
      Lines.Text := AStore.FormatJSON;
      Lines.SaveToFile(MNoteAIDBConnectionsFile);
    finally
      Lines.Free;
    end;
    Result := True;
  except
    on E: Exception do AError := 'Falha ao gravar perfis de conexão: ' + E.Message;
  end;
end;

function FindConnection(AStore: TJSONObject; const AName: string): Integer;
var
  Arr: TJSONArray;
  I: Integer;
begin
  Result := -1;
  Arr := AStore.Arrays['connections'];
  for I := 0 to Arr.Count - 1 do
    if (Arr.Items[I] is TJSONObject) and
      SameText(Arr.Objects[I].Get('name', ''), Trim(AName)) then Exit(I);
end;

function PublicConnection(AConn: TJSONObject): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('name', AConn.Get('name', ''));
  Result.Add('protocol', AConn.Get('protocol', ''));
  Result.Add('host', AConn.Get('host', ''));
  Result.Add('port', AConn.Get('port', 0));
  Result.Add('database', AConn.Get('database', ''));
  Result.Add('user', AConn.Get('user', ''));
  Result.Add('has_password', AConn.Get('password', '') <> '');
  Result.Add('library_location', AConn.Get('library_location', ''));
end;

function MNoteAIDBListConnections(out AData: TJSONData;
  out AError: string): Boolean;
var
  Store: TJSONObject;
  Arr, Output: TJSONArray;
  I: Integer;
  Obj: TJSONObject;
begin
  AError := '';
  DBLock.Acquire;
  try
    Store := LoadStore;
  finally
    DBLock.Release;
  end;
  try
    Arr := Store.Arrays['connections'];
    Output := TJSONArray.Create;
    for I := 0 to Arr.Count - 1 do
      if Arr.Items[I] is TJSONObject then
        Output.Add(PublicConnection(Arr.Objects[I]));
    Obj := TJSONObject.Create;
    Obj.Add('connections', Output);
    Obj.Add('store', MNoteAIDBConnectionsFile);
    AData := Obj;
    Result := True;
  finally
    Store.Free;
  end;
end;

function MNoteAIDBSaveConnection(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Store, Conn: TJSONObject;
  Name, Protocol: string;
  Index: Integer;
  Arr: TJSONArray;

  procedure SetValue(const AKey: string);
  begin
    if AParameters.Find(AKey) = nil then Exit;
    if Conn.IndexOfName(AKey) >= 0 then Conn.Delete(AKey);
    if AKey = 'port' then Conn.Add(AKey, ParamInt(AParameters, AKey, 0))
    else Conn.Add(AKey, ParamStr(AParameters, AKey, ''));
  end;
begin
  Result := False;
  AData := nil;
  AError := '';
  Name := Trim(ParamStr(AParameters, 'name', ''));
  if Name = '' then
  begin
    AError := 'name é obrigatório (nome do perfil de conexão).';
    Exit;
  end;
  DBLock.Acquire;
  try
    Store := LoadStore;
    try
      Arr := Store.Arrays['connections'];
      Index := FindConnection(Store, Name);
      if Index >= 0 then Conn := Arr.Objects[Index]
      else
      begin
        Conn := TJSONObject.Create;
        Conn.Add('name', Name);
        Arr.Add(Conn);
      end;
      SetValue('protocol');
      SetValue('host');
      SetValue('port');
      SetValue('database');
      SetValue('user');
      SetValue('password');
      SetValue('library_location');
      Protocol := MNoteAIDBNormalizeProtocol(Conn.Get('protocol', ''));
      if Protocol = '' then
      begin
        AError := 'protocol é obrigatório (postgresql, mysql, sqlite, mssql, firebird, oracle).';
        Exit;
      end;
      if Conn.IndexOfName('protocol') >= 0 then Conn.Delete('protocol');
      Conn.Add('protocol', Protocol);
      if not SaveStore(Store, AError) then Exit;
      AData := PublicConnection(Conn);
      TJSONObject(AData).Add('created', Index < 0);
      Result := True;
    finally
      Store.Free;
    end;
  finally
    DBLock.Release;
  end;
end;

function MNoteAIDBDeleteConnection(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Store: TJSONObject;
  Index: Integer;
begin
  Result := False;
  AData := nil;
  AError := '';
  DBLock.Acquire;
  try
    Store := LoadStore;
    try
      Index := FindConnection(Store, ParamStr(AParameters, 'name', ''));
      if Index < 0 then
      begin
        AError := 'Perfil de conexão não encontrado.';
        Exit;
      end;
      Store.Arrays['connections'].Delete(Index);
      if not SaveStore(Store, AError) then Exit;
      AData := TJSONObject.Create(['deleted', ParamStr(AParameters, 'name', '')]);
      Result := True;
    finally
      Store.Free;
    end;
  finally
    DBLock.Release;
  end;
end;

{ Cria uma TZConnection a partir do perfil nomeado (parâmetro connection),
  permitindo trocar o banco com ADatabaseOverride. }
function OpenConnection(AParameters: TJSONObject;
  const ADatabaseOverride: string; AUseOverride, AConnect: Boolean;
  out AProfile: string; out AError: string): TZConnection;
var
  Store, Conn: TJSONObject;
  Index: Integer;
  Lib: string;
begin
  Result := nil;
  AError := '';
  AProfile := Trim(ParamStr(AParameters, 'connection', ''));
  if AProfile = '' then AProfile := Trim(ParamStr(AParameters, 'name', ''));
  if AProfile = '' then
  begin
    AError := 'connection é obrigatório (nome de um perfil salvo com DBSaveConnection; veja DBConnections).';
    Exit;
  end;
  DBLock.Acquire;
  try
    Store := LoadStore;
  finally
    DBLock.Release;
  end;
  try
    Index := FindConnection(Store, AProfile);
    if Index < 0 then
    begin
      AError := 'Perfil de conexão não encontrado: ' + AProfile +
        '. Use DBConnections para listar ou DBSaveConnection para criar.';
      Exit;
    end;
    Conn := Store.Arrays['connections'].Objects[Index];
    Result := TZConnection.Create(nil);
    try
      Result.LoginPrompt := False;
      Result.Protocol := MNoteAIDBNormalizeProtocol(Conn.Get('protocol', ''));
      Result.HostName := Conn.Get('host', '');
      Result.Port := Conn.Get('port', 0);
      Result.User := Conn.Get('user', '');
      Result.Password := Conn.Get('password', '');
      if AUseOverride then Result.Database := ADatabaseOverride
      else Result.Database := Conn.Get('database', '');
      Lib := Conn.Get('library_location', '');
      if Lib = '' then Lib := DefaultLibrary(Result.Protocol);
      if Lib <> '' then Result.LibraryLocation := Lib;
      if (Result.Protocol = 'sqlite') and (Result.Database <> '') then
        ForceDirectories(ExtractFileDir(ExpandFileName(Result.Database)));
      if AConnect then Result.Connect;
    except
      on E: Exception do
      begin
        AError := 'Falha ao conectar em "' + AProfile + '": ' + E.Message;
        FreeAndNil(Result);
      end;
    end;
  finally
    Store.Free;
  end;
end;

function MNoteAIDBTestConnection(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Conn: TZConnection;
  Profile: string;
begin
  AData := nil;
  Conn := OpenConnection(AParameters, '', False, True, Profile, AError);
  Result := Conn <> nil;
  if not Result then Exit;
  try
    AData := TJSONObject.Create(['connection', Profile, 'connected', True,
      'protocol', Conn.Protocol, 'database', Conn.Database]);
  finally
    Conn.Free;
  end;
end;

function ValidIdentifier(const AName: string): Boolean;
var
  C: Char;
begin
  Result := (AName <> '') and (Length(AName) <= 128);
  if not Result then Exit;
  for C in AName do
    if not (C in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$']) then Exit(False);
end;

function MNoteAIDBCreateDatabase(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Conn: TZConnection;
  Profile, Database, Probe, SQL: string;
  Rows: Integer;
begin
  Result := False;
  AData := nil;
  Database := Trim(ParamStr(AParameters, 'database', ''));
  if Database = '' then
  begin
    AError := 'database é obrigatório (nome do banco ou, no SQLite, caminho do arquivo).';
    Exit;
  end;
  { Abre sem conectar para descobrir o protocolo do perfil. }
  Conn := OpenConnection(AParameters, '', False, False, Profile, AError);
  if Conn = nil then Exit;
  try
    Probe := Conn.Protocol;
  finally
    Conn.Free;
  end;

  if Probe = 'sqlite' then
  begin
    { No SQLite, conectar a um arquivo inexistente cria o banco. }
    Database := ExpandFileName(Database);
    Conn := OpenConnection(AParameters, Database, True, True, Profile, AError);
    if Conn = nil then Exit;
    try
      Conn.ExecuteDirect('PRAGMA user_version');
      AData := TJSONObject.Create(['connection', Profile, 'database', Database,
        'created', FileExists(Database)]);
      Result := FileExists(Database);
      if not Result then AError := 'Arquivo SQLite não foi criado.';
    finally
      Conn.Free;
    end;
    Exit;
  end;

  if not ValidIdentifier(Database) then
  begin
    AError := 'Nome de banco inválido (use letras, números e _).';
    Exit;
  end;
  { Conecta no banco de manutenção do servidor para emitir CREATE DATABASE. }
  if Probe = 'postgresql' then
    Conn := OpenConnection(AParameters, 'postgres', True, True, Profile, AError)
  else if Probe = 'mssql' then
    Conn := OpenConnection(AParameters, 'master', True, True, Profile, AError)
  else if Probe = 'mysql' then
    Conn := OpenConnection(AParameters, '', True, True, Profile, AError)
  else
  begin
    AError := 'CREATE DATABASE automático não suportado para ' + Probe +
      '. Crie pelo utilitário do servidor ou use RunCommand.';
    Exit;
  end;
  if Conn = nil then Exit;
  try
    SQL := 'CREATE DATABASE ' + Database;
    try
      Rows := 0;
      Conn.ExecuteDirect(SQL, Rows);
      AData := TJSONObject.Create(['connection', Profile, 'database', Database,
        'sql', SQL, 'created', True,
        'hint', 'Use DBSaveConnection para apontar um perfil para o novo banco.']);
      Result := True;
    except
      on E: Exception do AError := 'Falha ao criar o banco: ' + E.Message;
    end;
  finally
    Conn.Free;
  end;
end;

function MNoteAIDBListTables(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Conn: TZConnection;
  Profile: string;
  Names: TStringList;
  Arr: TJSONArray;
  I: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  Conn := OpenConnection(AParameters, '', False, True, Profile, AError);
  if Conn = nil then Exit;
  Names := TStringList.Create;
  try
    try
      Conn.GetTableNames(ParamStr(AParameters, 'pattern', ''), Names);
    except
      on E: Exception do
      begin
        AError := 'Falha ao listar tabelas: ' + E.Message;
        Exit;
      end;
    end;
    Arr := TJSONArray.Create;
    for I := 0 to Names.Count - 1 do
    begin
      if I >= 1000 then
      begin
        ATruncated := True;
        Break;
      end;
      Arr.Add(Names[I]);
    end;
    AData := TJSONObject.Create(['connection', Profile, 'count', Names.Count,
      'tables', Arr]);
    Result := True;
  finally
    Names.Free;
    Conn.Free;
  end;
end;

function FirstWord(const ASQL: string): string;
var
  S: string;
  I: Integer;
begin
  S := TrimLeft(ASQL);
  { Ignora comentários iniciais "--". }
  while Copy(S, 1, 2) = '--' do
  begin
    I := Pos(#10, S);
    if I = 0 then Exit('');
    S := TrimLeft(Copy(S, I + 1, MaxInt));
  end;
  I := 1;
  while (I <= Length(S)) and (S[I] in ['A'..'Z', 'a'..'z']) do Inc(I);
  Result := UpperCase(Copy(S, 1, I - 1));
end;

function MNoteAIDBIsReadOnlySQL(const ASQL: string): Boolean;
var
  W, Body: string;
begin
  W := FirstWord(ASQL);
  Result := (W = 'SELECT') or (W = 'WITH') or (W = 'SHOW') or
    (W = 'EXPLAIN') or (W = 'DESCRIBE') or (W = 'DESC') or (W = 'PRAGMA') or
    (W = 'VALUES');
  if not Result then Exit;
  { Uma instrução só: ";" apenas no final. }
  Body := Trim(ASQL);
  while (Body <> '') and (Body[Length(Body)] = ';') do
    Body := Trim(Copy(Body, 1, Length(Body) - 1));
  if Pos(';', Body) > 0 then Exit(False);
  { WITH ... DELETE/UPDATE/INSERT (CTE de escrita no PostgreSQL). }
  if W = 'WITH' then
  begin
    Body := ' ' + UpperCase(Body) + ' ';
    if (Pos(' DELETE ', Body) > 0) or (Pos(' UPDATE ', Body) > 0) or
      (Pos(' INSERT ', Body) > 0) then Exit(False);
  end;
end;

function FieldJSON(AField: TField): TJSONData;
begin
  if AField.IsNull then Exit(TJSONNull.Create);
  case AField.DataType of
    ftSmallint, ftInteger, ftWord, ftAutoInc:
      Result := TJSONIntegerNumber.Create(AField.AsInteger);
    ftLargeint:
      Result := TJSONInt64Number.Create(AField.AsLargeInt);
    ftFloat, ftCurrency, ftBCD, ftFMTBcd:
      Result := TJSONFloatNumber.Create(AField.AsFloat);
    ftBoolean:
      Result := TJSONBoolean.Create(AField.AsBoolean);
    ftBlob, ftGraphic, ftVarBytes, ftBytes:
      Result := TJSONString.Create(Format('[binário %d bytes]',
        [AField.DataSize]));
  else
    Result := TJSONString.Create(UTF8Copy(AField.AsString, 1, 2000));
  end;
end;

function MNoteAIDBQuery(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Conn: TZConnection;
  Query: TZQuery;
  Profile, SQL: string;
  MaxRows, I, Count: Integer;
  Rows, Columns: TJSONArray;
  Row: TJSONObject;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  SQL := Trim(ParamStr(AParameters, 'sql', ''));
  if SQL = '' then
  begin
    AError := 'sql é obrigatório.';
    Exit;
  end;
  if not MNoteAIDBIsReadOnlySQL(SQL) then
  begin
    AError := 'DBQuery aceita apenas uma consulta de leitura (SELECT/WITH/SHOW/EXPLAIN/PRAGMA). Para alterar dados ou estrutura use DBExecute.';
    Exit;
  end;
  MaxRows := ParamInt(AParameters, 'max_rows', 100);
  if MaxRows < 1 then MaxRows := 1;
  if MaxRows > 1000 then MaxRows := 1000;
  Conn := OpenConnection(AParameters, '', False, True, Profile, AError);
  if Conn = nil then Exit;
  Query := TZQuery.Create(nil);
  try
    try
      Query.Connection := Conn;
      Query.SQL.Text := SQL;
      Query.Open;
      Columns := TJSONArray.Create;
      for I := 0 to Query.FieldCount - 1 do
        Columns.Add(Query.Fields[I].FieldName);
      Rows := TJSONArray.Create;
      Count := 0;
      while not Query.EOF do
      begin
        if Count >= MaxRows then
        begin
          ATruncated := True;
          Break;
        end;
        Row := TJSONObject.Create;
        for I := 0 to Query.FieldCount - 1 do
          Row.Add(Query.Fields[I].FieldName, FieldJSON(Query.Fields[I]));
        Rows.Add(Row);
        Inc(Count);
        Query.Next;
      end;
      AData := TJSONObject.Create(['connection', Profile, 'columns', Columns,
        'rows', Rows, 'row_count', Count, 'more_rows', ATruncated]);
      Result := True;
    except
      on E: Exception do AError := 'Erro na consulta: ' + E.Message;
    end;
  finally
    Query.Free;
    Conn.Free;
  end;
end;

function MNoteAIDBExecute(AParameters: TJSONObject; out AData: TJSONData;
  out AError: string): Boolean;
var
  Conn: TZConnection;
  Processor: TZSQLProcessor;
  Query: TZQuery;
  Profile, SQL: string;
  Rows: Integer;
begin
  Result := False;
  AData := nil;
  SQL := Trim(ParamStr(AParameters, 'sql', ''));
  if SQL = '' then
  begin
    AError := 'sql é obrigatório.';
    Exit;
  end;
  Conn := OpenConnection(AParameters, '', False, True, Profile, AError);
  if Conn = nil then Exit;
  try
    try
      if ParamBool(AParameters, 'script', False) then
      begin
        { Várias instruções separadas por ";" (ou GO / SET TERM). }
        Processor := TZSQLProcessor.Create(nil);
        try
          Processor.Connection := Conn;
          Processor.DelimiterType := dtDefault;
          Processor.Script.Text := SQL;
          Processor.Execute;
          AData := TJSONObject.Create(['connection', Profile, 'script', True,
            'statements', Processor.StatementCount]);
        finally
          Processor.Free;
        end;
      end
      else
      begin
        Query := TZQuery.Create(nil);
        try
          Query.Connection := Conn;
          Query.SQL.Text := SQL;
          Query.ExecSQL;
          Rows := Query.RowsAffected;
          AData := TJSONObject.Create(['connection', Profile, 'script', False,
            'rows_affected', Rows]);
        finally
          Query.Free;
        end;
      end;
      Result := True;
    except
      on E: Exception do AError := 'Erro ao executar SQL: ' + E.Message;
    end;
  finally
    Conn.Free;
  end;
end;

function MNoteAIDBGenerateDictionary(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean; out ADictionaryJSON,
  ADictionaryMarkdown, AError: string): Boolean;
var
  Conn: TZConnection;
  Service: TMNoteDBDictionaryService;
  Profile, Text: string;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  ADictionaryJSON := '';
  ADictionaryMarkdown := '';
  Conn := OpenConnection(AParameters, '', False, True, Profile, AError);
  if Conn = nil then Exit;
  Service := TMNoteDBDictionaryService.Create;
  try
    if not Service.AttachConnection(Conn) then
    begin
      AError := Service.LastError;
      Exit;
    end;
    if not Service.Generate then
    begin
      AError := 'Falha ao gerar o dicionário: ' + Service.LastError;
      Exit;
    end;
    ADictionaryJSON := Service.AsJSON;
    ADictionaryMarkdown := Service.AsMarkdown;
    Text := Service.AsAIPrompt;
    AData := TJSONObject.Create(['connection', Profile,
      'dictionary', LimitOutput(Text, 24000, ATruncated)]);
    Result := True;
  finally
    Service.Free;
    Conn.Free;
  end;
end;

function MNoteAIDBOpenConnection(AParameters: TJSONObject; out AProfile,
  AError: string): TObject;
begin
  Result := OpenConnection(AParameters, '', False, True, AProfile, AError);
end;

function CSVField(const AValue: string): string;
begin
  if (Pos(';', AValue) > 0) or (Pos('"', AValue) > 0) or
    (Pos(#10, AValue) > 0) or (Pos(#13, AValue) > 0) then
    Result := '"' + StringReplace(AValue, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := AValue;
end;

function MNoteAIDBExport(AParameters: TJSONObject; const AFileName: string;
  out AData: TJSONData; out AError: string): Boolean;
var
  Conn: TZConnection;
  Query: TZQuery;
  Profile, SQL, Format_, Line: string;
  Output: TStringList;
  Rows: TJSONArray;
  Row: TJSONObject;
  I, Count, MaxRows: Integer;
begin
  Result := False;
  AData := nil;
  SQL := Trim(ParamStr(AParameters, 'sql', ''));
  if not MNoteAIDBIsReadOnlySQL(SQL) then
  begin
    AError := 'DBExport exige uma consulta de leitura (SELECT/WITH).';
    Exit;
  end;
  Format_ := LowerCase(Trim(ParamStr(AParameters, 'format', '')));
  if Format_ = '' then
  begin
    if SameText(ExtractFileExt(AFileName), '.json') then Format_ := 'json'
    else Format_ := 'csv';
  end;
  if (Format_ <> 'csv') and (Format_ <> 'json') then
  begin
    AError := 'format deve ser csv ou json.';
    Exit;
  end;
  MaxRows := ParamInt(AParameters, 'max_rows', 1000000);
  Conn := OpenConnection(AParameters, '', False, True, Profile, AError);
  if Conn = nil then Exit;
  Query := TZQuery.Create(nil);
  Output := TStringList.Create;
  Rows := nil;
  try
    try
      Query.Connection := Conn;
      Query.SQL.Text := SQL;
      Query.Open;
      Count := 0;
      if Format_ = 'csv' then
      begin
        Line := '';
        for I := 0 to Query.FieldCount - 1 do
        begin
          if I > 0 then Line := Line + ';';
          Line := Line + CSVField(Query.Fields[I].FieldName);
        end;
        Output.Add(Line);
        while (not Query.EOF) and (Count < MaxRows) do
        begin
          Line := '';
          for I := 0 to Query.FieldCount - 1 do
          begin
            if I > 0 then Line := Line + ';';
            if not Query.Fields[I].IsNull then
              Line := Line + CSVField(Query.Fields[I].AsString);
          end;
          Output.Add(Line);
          Inc(Count);
          Query.Next;
        end;
      end
      else
      begin
        Rows := TJSONArray.Create;
        while (not Query.EOF) and (Count < MaxRows) do
        begin
          Row := TJSONObject.Create;
          for I := 0 to Query.FieldCount - 1 do
            Row.Add(Query.Fields[I].FieldName, FieldJSON(Query.Fields[I]));
          Rows.Add(Row);
          Inc(Count);
          Query.Next;
        end;
        Output.Text := Rows.FormatJSON;
      end;
      ForceDirectories(ExtractFileDir(AFileName));
      Output.SaveToFile(AFileName);
      AData := TJSONObject.Create(['connection', Profile, 'file', AFileName,
        'format', Format_, 'rows', Count]);
      Result := True;
    except
      on E: Exception do AError := 'Falha ao exportar: ' + E.Message;
    end;
  finally
    Rows.Free;
    Output.Free;
    Query.Free;
    Conn.Free;
  end;
end;

{ ---- SSH ---- }

type
  TSSHTarget = record
    Name, Host, User, Password, KeyFile, RemoteDir: string;
    Port, Auth: Integer;
  end;

function MNoteAISSHProfilesFile: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
    'ssh_profiles.json';
end;

function LoadSSHProfiles: TJSONArray;
var
  Lines: TStringList;
  Data: TJSONData;
begin
  Result := nil;
  if FileExists(MNoteAISSHProfilesFile) then
  begin
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(MNoteAISSHProfilesFile);
      try
        Data := GetJSON(Lines.Text);
        if Data is TJSONArray then Result := TJSONArray(Data)
        else Data.Free;
      except
        Result := nil;
      end;
    finally
      Lines.Free;
    end;
  end;
  if Result = nil then Result := TJSONArray.Create;
end;

function FindSSHTarget(AParameters: TJSONObject; out ATarget: TSSHTarget;
  out AError: string): Boolean;
var
  Profiles: TJSONArray;
  Obj: TJSONObject;
  Name: string;
  I: Integer;
begin
  Result := False;
  AError := '';
  ATarget := Default(TSSHTarget);
  Name := Trim(ParamStr(AParameters, 'server', ''));
  if Name = '' then Name := Trim(ParamStr(AParameters, 'profile', ''));
  if Name = '' then
  begin
    AError := 'server é obrigatório (nome de um perfil do Gerenciador SSH; veja RemoteServers).';
    Exit;
  end;
  Profiles := LoadSSHProfiles;
  try
    for I := 0 to Profiles.Count - 1 do
      if Profiles.Items[I] is TJSONObject then
      begin
        Obj := Profiles.Objects[I];
        if not SameText(Obj.Get('name', ''), Name) then Continue;
        ATarget.Name := Obj.Get('name', '');
        ATarget.Host := Obj.Get('host', '');
        ATarget.Port := Obj.Get('port', 22);
        ATarget.User := Obj.Get('user', 'root');
        ATarget.Auth := Obj.Get('auth', 0);
        ATarget.Password := Obj.Get('password', '');
        ATarget.KeyFile := Obj.Get('key_file', '');
        ATarget.RemoteDir := Obj.Get('remote_dir', '');
        Result := Trim(ATarget.Host) <> '';
        if not Result then AError := 'Perfil SSH sem host: ' + Name;
        Exit;
      end;
    AError := 'Perfil SSH não encontrado: ' + Name +
      '. Cadastre-o no Gerenciador SSH do MNote2.';
  finally
    Profiles.Free;
  end;
end;

function MNoteAIRemoteProfiles(out AData: TJSONData;
  out AError: string): Boolean;
var
  Profiles, Output: TJSONArray;
  Obj: TJSONObject;
  I: Integer;
begin
  AError := '';
  Profiles := LoadSSHProfiles;
  try
    Output := TJSONArray.Create;
    for I := 0 to Profiles.Count - 1 do
      if Profiles.Items[I] is TJSONObject then
      begin
        Obj := Profiles.Objects[I];
        Output.Add(TJSONObject.Create(['name', Obj.Get('name', ''),
          'host', Obj.Get('host', ''), 'port', Obj.Get('port', 22),
          'user', Obj.Get('user', ''),
          'key_auth', Obj.Get('auth', 0) = 1,
          'remote_dir', Obj.Get('remote_dir', '')]));
      end;
    AData := TJSONObject.Create(['servers', Output,
      'store', MNoteAISSHProfilesFile]);
    Result := True;
  finally
    Profiles.Free;
  end;
end;

function FindSSHBinary(const AName: string): string;
var
  SysRoot, Candidate: string;
begin
  {$IFDEF WINDOWS}
  SysRoot := GetEnvironmentVariable('SystemRoot');
  if SysRoot = '' then SysRoot := 'C:\Windows';
  { Processo 32 bits: System32 é redirecionado; SysNative aponta o real. }
  Candidate := IncludeTrailingPathDelimiter(SysRoot) + 'SysNative\OpenSSH\' + AName + '.exe';
  if FileExists(Candidate) then Exit(Candidate);
  Candidate := IncludeTrailingPathDelimiter(SysRoot) + 'System32\OpenSSH\' + AName + '.exe';
  if FileExists(Candidate) then Exit(Candidate);
  Result := ResolveExecutable(AName + '.exe');
  {$ELSE}
  Result := ResolveExecutable(AName);
  {$ENDIF}
end;

function PosixQuote(const S: string): string;
begin
  Result := '''' + StringReplace(S, '''', '''\''''', [rfReplaceAll]) + '''';
end;

{ Executa "ssh destino comando", enviando AStdin. Sem interface: pode rodar na
  thread do agente. Senha via SSH_ASKPASS (o próprio MNote2 responde). }
function RunSSH(const ATarget: TSSHTarget; const ARemoteCommand,
  AStdin: string; ATimeoutMS: Cardinal; out AStdOut, AStdErr: string;
  out AExitCode: Integer; out AError: string): Boolean;
var
  Proc: TProcess;
  Buf: array[0..8191] of Byte;
  OutMS, ErrMS: TMemoryStream;
  N, I: Integer;
  StartedAt: QWord;

  procedure Drain;
  begin
    while Proc.Output.NumBytesAvailable > 0 do
    begin
      N := Proc.Output.Read(Buf, SizeOf(Buf));
      if N > 0 then OutMS.Write(Buf, N);
    end;
    while Proc.Stderr.NumBytesAvailable > 0 do
    begin
      N := Proc.Stderr.Read(Buf, SizeOf(Buf));
      if N > 0 then ErrMS.Write(Buf, N);
    end;
  end;
begin
  Result := False;
  AStdOut := '';
  AStdErr := '';
  AExitCode := -1;
  AError := '';
  Proc := TProcess.Create(nil);
  OutMS := TMemoryStream.Create;
  ErrMS := TMemoryStream.Create;
  try
    try
      Proc.Executable := FindSSHBinary('ssh');
      Proc.Parameters.Add('-p');
      if ATarget.Port > 0 then Proc.Parameters.Add(IntToStr(ATarget.Port))
      else Proc.Parameters.Add('22');
      Proc.Parameters.Add('-o');
      Proc.Parameters.Add('StrictHostKeyChecking=accept-new');
      Proc.Parameters.Add('-o');
      Proc.Parameters.Add('ConnectTimeout=15');
      if (ATarget.Auth = 1) and (Trim(ATarget.KeyFile) <> '') then
      begin
        Proc.Parameters.Add('-i');
        Proc.Parameters.Add(Trim(ATarget.KeyFile));
        Proc.Parameters.Add('-o');
        Proc.Parameters.Add('BatchMode=yes');
      end;
      Proc.Parameters.Add(Trim(ATarget.User) + '@' + Trim(ATarget.Host));
      Proc.Parameters.Add(ARemoteCommand);
      Proc.Options := [poUsePipes, poNoConsole];
      for I := 1 to GetEnvironmentVariableCount do
        Proc.Environment.Add(GetEnvironmentString(I));
      if (ATarget.Auth <> 1) and (ATarget.Password <> '') then
      begin
        Proc.Environment.Values['MNOTE_SSH_ASKPASS'] := '1';
        Proc.Environment.Values['MNOTE_SSH_PASS'] := ATarget.Password;
        Proc.Environment.Values['SSH_ASKPASS'] := System.ParamStr(0);
        Proc.Environment.Values['SSH_ASKPASS_REQUIRE'] := 'force';
        Proc.Environment.Values['DISPLAY'] := '1';
      end;
      Proc.Execute;
      if AStdin <> '' then Proc.Input.Write(AStdin[1], Length(AStdin));
      Proc.CloseInput;
      StartedAt := GetTickCount64;
      while Proc.Running do
      begin
        Drain;
        if GetTickCount64 - StartedAt > ATimeoutMS then
        begin
          Proc.Terminate(255);
          AError := 'Tempo limite excedido na conexão SSH.';
          Break;
        end;
        Sleep(15);
      end;
      Drain;
      AExitCode := Proc.ExitStatus;
      SetString(AStdOut, PAnsiChar(OutMS.Memory), OutMS.Size);
      SetString(AStdErr, PAnsiChar(ErrMS.Memory), ErrMS.Size);
      Result := (AError = '') and (AExitCode = 0);
      if (not Result) and (AError = '') then
      begin
        AError := Trim(ConsoleText(AStdErr));
        if AError = '' then
          AError := Format('ssh terminou com código %d.', [AExitCode]);
      end;
    except
      on E: Exception do AError := 'Falha ao executar ssh: ' + E.Message;
    end;
  finally
    ErrMS.Free;
    OutMS.Free;
    Proc.Free;
  end;
end;

function RemotePath(const ATarget: TSSHTarget; const APath: string): string;
begin
  Result := Trim(APath);
  if (Result <> '') and (Result[1] <> '/') and (Result[1] <> '~') and
    (Trim(ATarget.RemoteDir) <> '') then
  begin
    Result := ATarget.RemoteDir;
    if Result[Length(Result)] <> '/' then Result := Result + '/';
    Result := Result + Trim(APath);
  end;
end;

function RemoteRun(AParameters: TJSONObject; const ACommand, AStdin: string;
  ATimeoutMS: Cardinal; out ATarget: TSSHTarget; out AStdOut: string;
  out AError: string): Boolean;
var
  StdErr: string;
  ExitCode: Integer;
begin
  Result := FindSSHTarget(AParameters, ATarget, AError);
  if not Result then Exit;
  Result := RunSSH(ATarget, ACommand, AStdin, ATimeoutMS, AStdOut, StdErr,
    ExitCode, AError);
end;

function MNoteAIRemoteExec(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Target: TSSHTarget;
  Command, WorkDir, StdOut, StdErr: string;
  ExitCode, TimeoutSec: Integer;
begin
  AData := nil;
  ATruncated := False;
  Command := Trim(ParamStr(AParameters, 'command', ''));
  if Command = '' then
  begin
    AError := 'command é obrigatório.';
    Exit(False);
  end;
  if not FindSSHTarget(AParameters, Target, AError) then Exit(False);
  WorkDir := Trim(ParamStr(AParameters, 'working_dir', ''));
  if WorkDir <> '' then
    Command := 'cd ' + PosixQuote(RemotePath(Target, WorkDir)) + ' && ' + Command;
  TimeoutSec := ParamInt(AParameters, 'timeout_seconds', 300);
  if TimeoutSec < 5 then TimeoutSec := 5;
  if TimeoutSec > 3600 then TimeoutSec := 3600;
  Result := RunSSH(Target, Command, '', Cardinal(TimeoutSec) * 1000, StdOut,
    StdErr, ExitCode, AError);
  AData := TJSONObject.Create(['server', Target.Name, 'command', Command,
    'exit_code', ExitCode,
    'stdout', LimitOutput(ConsoleText(StdOut), 20000, ATruncated),
    'stderr', LimitOutput(ConsoleText(StdErr), 6000, ATruncated)]);
end;

function MNoteAIRemoteListDir(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Target: TSSHTarget;
  Path, Output: string;
begin
  AData := nil;
  ATruncated := False;
  if not FindSSHTarget(AParameters, Target, AError) then Exit(False);
  Path := RemotePath(Target, ParamStr(AParameters, 'path', ''));
  if Path = '' then Path := Target.RemoteDir;
  if Path = '' then Path := '.';
  Result := RemoteRun(AParameters, 'ls -la ' + PosixQuote(Path), '', 30000,
    Target, Output, AError);
  if Result then
    AData := TJSONObject.Create(['server', Target.Name, 'path', Path,
      'listing', LimitOutput(Output, 16000, ATruncated)]);
end;

function MNoteAIRemoteReadFile(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Target: TSSHTarget;
  Path, Output: string;
  MaxChars: Integer;
begin
  AData := nil;
  ATruncated := False;
  if not FindSSHTarget(AParameters, Target, AError) then Exit(False);
  Path := RemotePath(Target, ParamStr(AParameters, 'path', ''));
  if Path = '' then
  begin
    AError := 'path é obrigatório.';
    Exit(False);
  end;
  MaxChars := ParamInt(AParameters, 'max_chars', 20000);
  if (MaxChars < 100) or (MaxChars > 60000) then MaxChars := 20000;
  Result := RemoteRun(AParameters, 'cat ' + PosixQuote(Path), '', 60000,
    Target, Output, AError);
  if Result then
  begin
    if Length(Output) > MaxChars then
    begin
      Output := Copy(Output, 1, MaxChars);
      ATruncated := True;
    end;
    AData := TJSONObject.Create(['server', Target.Name, 'path', Path,
      'content', Output, 'truncated', ATruncated]);
  end;
end;

function RemoteWrite(AParameters: TJSONObject; const APath,
  AContent: string; out ATarget: TSSHTarget; out AError: string): Boolean;
var
  Output, Dir, Command: string;
  P: Integer;
begin
  Result := FindSSHTarget(AParameters, ATarget, AError);
  if not Result then Exit;
  Command := '';
  P := LastDelimiter('/', APath);
  if P > 1 then
  begin
    Dir := Copy(APath, 1, P - 1);
    Command := 'mkdir -p ' + PosixQuote(Dir) + ' && ';
  end;
  Command := Command + 'cat > ' + PosixQuote(APath);
  Result := RemoteRun(AParameters, Command, AContent, 120000, ATarget, Output, AError);
end;

function MNoteAIRemoteWriteFile(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Target: TSSHTarget;
  Path, Content: string;
begin
  AData := nil;
  if not FindSSHTarget(AParameters, Target, AError) then Exit(False);
  Path := RemotePath(Target, ParamStr(AParameters, 'path', ''));
  if Path = '' then
  begin
    AError := 'path é obrigatório.';
    Exit(False);
  end;
  Content := ParamStr(AParameters, 'content', '');
  Result := RemoteWrite(AParameters, Path, Content, Target, AError);
  if Result then
    AData := TJSONObject.Create(['server', Target.Name, 'path', Path,
      'bytes', Length(Content), 'written', True]);
end;

function CountOccurrences(const AText, APattern: string): Integer;
var
  P, Start: Integer;
begin
  Result := 0;
  if APattern = '' then Exit;
  Start := 1;
  repeat
    P := Pos(APattern, Copy(AText, Start, MaxInt));
    if P > 0 then
    begin
      Inc(Result);
      Start := Start + P - 1 + Length(APattern);
    end;
  until P = 0;
end;

function MNoteAIRemoteReplaceInFile(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Target: TSSHTarget;
  Path, Content, OldText, NewText: string;
  Count, Expected: Integer;
begin
  AData := nil;
  Result := False;
  if not FindSSHTarget(AParameters, Target, AError) then Exit;
  Path := RemotePath(Target, ParamStr(AParameters, 'path', ''));
  OldText := ParamStr(AParameters, 'old_text', '');
  NewText := ParamStr(AParameters, 'new_text', '');
  if (Path = '') or (OldText = '') then
  begin
    AError := 'path e old_text são obrigatórios.';
    Exit;
  end;
  if not RemoteRun(AParameters, 'cat ' + PosixQuote(Path), '', 60000, Target,
    Content, AError) then Exit;
  { Arquivo remoto com CRLF: adapta o trecho pedido. }
  if (Pos(#13#10, Content) > 0) and (Pos(#13#10, OldText) = 0) then
  begin
    OldText := StringReplace(OldText, #10, #13#10, [rfReplaceAll]);
    NewText := StringReplace(NewText, #10, #13#10, [rfReplaceAll]);
  end;
  Count := CountOccurrences(Content, OldText);
  Expected := ParamInt(AParameters, 'expected_count', 1);
  if Count = 0 then
  begin
    AError := 'old_text não encontrado no arquivo remoto. Leia o arquivo com RemoteReadFile e copie o trecho exato.';
    Exit;
  end;
  if (Expected > 0) and (Count <> Expected) then
  begin
    AError := Format('old_text ocorre %d vez(es); esperado %d.', [Count, Expected]);
    Exit;
  end;
  Content := StringReplace(Content, OldText, NewText, [rfReplaceAll]);
  Result := RemoteWrite(AParameters, Path, Content, Target, AError);
  if Result then
    AData := TJSONObject.Create(['server', Target.Name, 'path', Path,
      'replacements', Count]);
end;

function MNoteAIRemoteCreateDirectory(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Target: TSSHTarget;
  Path, Output: string;
begin
  AData := nil;
  if not FindSSHTarget(AParameters, Target, AError) then Exit(False);
  Path := RemotePath(Target, ParamStr(AParameters, 'path', ''));
  if Path = '' then
  begin
    AError := 'path é obrigatório.';
    Exit(False);
  end;
  Result := RemoteRun(AParameters, 'mkdir -p ' + PosixQuote(Path), '', 30000,
    Target, Output, AError);
  if Result then
    AData := TJSONObject.Create(['server', Target.Name, 'path', Path,
      'created', True]);
end;

initialization
  DBLock := TCriticalSection.Create;
  DefaultLibraries := TStringList.Create;

finalization
  DefaultLibraries.Free;
  DBLock.Free;

end.
