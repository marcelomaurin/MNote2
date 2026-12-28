unit mnote_multiarm_client;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, IniFiles, Process, fpjson, jsonparser, sockets
  {$IFDEF WINDOWS}, Windows, WinSock2, JwaTlHelp32{$ELSE}, BaseUnix, Unix{$ENDIF},
  mnote_multiarm_language;

const
  MNOTE_MULTIARM_IDE_FILENAME = 'multiarm_ide.json';
  MNOTE_MULTIARM_MAX_LINE_BYTES = 4 * 1024 * 1024;
  MNOTE_MULTIARM_VERSION = 1;

type
  {$IFDEF WINDOWS}
  TMNoteSocket = sockets.TSocket;
  {$ELSE}
  TMNoteSocket = cint;
  {$ENDIF}

  TMNoteMultiArmVariable = record
    Name: string;
    VarType: string;
    Value: string;
  end;
  TMNoteMultiArmVariables = array of TMNoteMultiArmVariable;

  TMNoteMultiArmProblem = record
    FileName: string;
    Line: Integer;
    Column: Integer;
    MessageText: string;
  end;
  TMNoteMultiArmProblems = array of TMNoteMultiArmProblem;

  TMNoteMultiArmIntArray = array of Integer;

  TMNoteMultiArmTextEvent = procedure(Sender: TObject; const AText: string) of object;
  TMNoteMultiArmStateEvent = procedure(Sender: TObject; const AState: string;
    ALine: Integer; const AMessage: string) of object;
  TMNoteMultiArmLineEvent = procedure(Sender: TObject; ALine: Integer) of object;
  TMNoteMultiArmErrorEvent = procedure(Sender: TObject; const AMessage: string;
    ALine, AColumn: Integer; const AFileName: string) of object;
  TMNoteMultiArmCheckEvent = procedure(Sender: TObject; AOk: Boolean;
    AErrors: Integer) of object;
  TMNoteMultiArmClientTrFunc = function(const AKey: string): string;
  TMNotePickExeFunc = function(out APath: string): Boolean of object;
  TMNoteLaunchProcFunc = function(const AExe, AArg: string): Boolean of object;
  TMNoteIsRunningFunc = function(const AExe: string): Boolean of object;

  { TMNoteMultiArmClient }

  TMNoteMultiArmClient = class(TComponent)
  private
    FSock: TMNoteSocket;
    FConnected: Boolean;
    FAuthed: Boolean;
    FTargetKnown: Boolean;
    FSimulated: Boolean;
    FRobotName: string;
    FRobotEnabled: Boolean;
    FRobotAlarm: string;
    FJoints: array of Double;
    FGripper: Double;
    FRunState: string;
    FCurrentLine: Integer;
    FLastMessage: string;
    FLastError: string;
    FRecvBuf: RawByteString;
    FSendBuf: RawByteString;
    FLastLoadedFile: string;
    FSimProcess: TProcess;
    FSimLineBuf: string;
    FSimMode: string;
    FSimTempFile: string;
    FSimState: string;
    FSimLine: Integer;
    FMultiArmcPath: string;
    FCameras: TStringList;
    FAreas: TStringList;
    FObjects: TStringList;
    FVariables: TMNoteMultiArmVariables;
    FProblems: TMNoteMultiArmProblems;
    FAcceptedBreakpoints: TMNoteMultiArmIntArray;

    FOnConnectionChanged: TNotifyEvent;
    FOnStateChanged: TMNoteMultiArmStateEvent;
    FOnLineChanged: TMNoteMultiArmLineEvent;
    FOnRobotChanged: TNotifyEvent;
    FOnLog: TMNoteMultiArmTextEvent;
    FOnError: TMNoteMultiArmErrorEvent;
    FOnCheckFinished: TMNoteMultiArmCheckEvent;
    FOnVariablesReceived: TNotifyEvent;
    FOnNamesReceived: TNotifyEvent;
    FOnBreakpointsChanged: TNotifyEvent;

    procedure CloseSocketClean(const AReason: string);
    procedure QueueCommand(AObj: TJSONObject);
    procedure FlushSend;
    procedure ProcessJsonLine(const ALine: string; AFromSim: Boolean = False);
    procedure HandleEventObject(ARoot: TJSONObject; AFromSim: Boolean = False);
    procedure AddProblem(const AFileName: string; ALine, AColumn: Integer;
      const AMsg: string);
    procedure StopSimProcess;
    procedure PollSimProcess;
    function FindMultiArmcExe: string;
    function StartMultiArmc(const AMethod, AFileName, ASource: string;
      out AError: string): Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    class function DefaultIdeConfigPath: string;
    class function LoadIdeConfig(const AConfigPath: string;
      out AHost: string; out APort: Word; out APassword: string;
      out AError: string): Boolean;

    function ConnectFromConfig(out AError: string;
      const AConfigPath: string = ''): Boolean;
    function ConnectTo(const AHost: string; APort: Word;
      const APassword: string; out AError: string): Boolean;
    procedure Disconnect;
    procedure Poll;

    procedure ClearProblems;
    procedure RequestNames;
    function CheckProgram(const AFileName, ASource: string;
      out AError: string): Boolean;
    function SimulateProgram(const AFileName, ASource: string;
      out AError: string): Boolean;
    function LoadProgram(const AFileName, ASource: string): Boolean;
    function SetBreakpoints(const ALines: array of Integer): Boolean;
    function RunProgram: Boolean;
    function StepProgram: Boolean;
    function PauseProgram: Boolean;
    function ContinueProgram: Boolean;
    function StopProgram: Boolean;
    function RequestVariables: Boolean;

    function TargetDisplayText: string;
    function IsRunningLocalSim: Boolean;
    function JointCount: Integer;
    function JointValue(AIndex: Integer): Double;
    function VariableCount: Integer;
    function VariableAt(AIndex: Integer): TMNoteMultiArmVariable;
    function ProblemCount: Integer;
    function ProblemAt(AIndex: Integer): TMNoteMultiArmProblem;
    function AcceptedBreakpointCount: Integer;
    function AcceptedBreakpointAt(AIndex: Integer): Integer;

    property Connected: Boolean read FConnected;
    property Authed: Boolean read FAuthed;
    property TargetKnown: Boolean read FTargetKnown;
    property Simulated: Boolean read FSimulated;
    property RobotName: string read FRobotName;
    property RobotEnabled: Boolean read FRobotEnabled;
    property RobotAlarm: string read FRobotAlarm;
    property Gripper: Double read FGripper;
    property RunState: string read FRunState;
    property SimState: string read FSimState;
    property CurrentLine: Integer read FCurrentLine;
    property LastMessage: string read FLastMessage;
    property LastError: string read FLastError;
    property MultiArmcPath: string read FMultiArmcPath write FMultiArmcPath;
    property Cameras: TStringList read FCameras;
    property Areas: TStringList read FAreas;
    property Objects: TStringList read FObjects;

    property OnConnectionChanged: TNotifyEvent read FOnConnectionChanged write FOnConnectionChanged;
    property OnStateChanged: TMNoteMultiArmStateEvent read FOnStateChanged write FOnStateChanged;
    property OnLineChanged: TMNoteMultiArmLineEvent read FOnLineChanged write FOnLineChanged;
    property OnRobotChanged: TNotifyEvent read FOnRobotChanged write FOnRobotChanged;
    property OnLog: TMNoteMultiArmTextEvent read FOnLog write FOnLog;
    property OnError: TMNoteMultiArmErrorEvent read FOnError write FOnError;
    property OnCheckFinished: TMNoteMultiArmCheckEvent read FOnCheckFinished write FOnCheckFinished;
    property OnVariablesReceived: TNotifyEvent read FOnVariablesReceived write FOnVariablesReceived;
    property OnNamesReceived: TNotifyEvent read FOnNamesReceived write FOnNamesReceived;
    property OnBreakpointsChanged: TNotifyEvent read FOnBreakpointsChanged write FOnBreakpointsChanged;
  end;

var
  MNoteMultiArmClientTr: TMNoteMultiArmClientTrFunc = nil;

function MultiArmFindExeByName(const AExeName, ASavedPath: string): string;
function MultiArmLoadSavedExe(const AKey: string; const AIniPath: string = ''): string;
procedure MultiArmSaveExe(const AKey, APath: string; const AIniPath: string = '');
function MultiArmIsExeRunning(const AExeName: string): Boolean;
function MultiArmOpenExternalApp(const AExeName, ASavedKey, AFileArg: string;
  APicker: TMNotePickExeFunc; AIsRunning: TMNoteIsRunningFunc;
  ALaunch: TMNoteLaunchProcFunc; out AMessage: string;
  const AIniPath: string = ''): Boolean;

implementation

const
  {$IFDEF WINDOWS}
  MA_INVALID_SOCKET = TMNoteSocket(INVALID_SOCKET);
  {$ELSE}
  MA_INVALID_SOCKET = -1;
  {$ENDIF}

function SetSockNonBlocking(ASock: TMNoteSocket): Boolean;
{$IFDEF WINDOWS}
var
  Mode: u_long;
begin
  Mode := 1;
  Result := ioctlsocket(WinSock2.TSocket(ASock), LongInt(FIONBIO), @Mode) = 0;
end;
{$ELSE}
var
  Flags: cint;
begin
  Flags := FpFcntl(ASock, F_GetFl, 0);
  if Flags < 0 then Exit(False);
  Result := FpFcntl(ASock, F_SetFl, Flags or O_NONBLOCK) = 0;
end;
{$ENDIF}

function SockWouldBlock: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := WSAGetLastError = WSAEWOULDBLOCK;
  {$ELSE}
  Result := (fpgeterrno = ESysEWOULDBLOCK) or (fpgeterrno = ESysEAGAIN);
  {$ENDIF}
end;

function SockSendFlags: LongInt;
begin
  {$IFDEF LINUX}
  Result := MSG_NOSIGNAL;
  {$ELSE}
  Result := 0;
  {$ENDIF}
end;

function ClientTr(const AKey, AFallback: string): string;
begin
  if Assigned(MNoteMultiArmClientTr) then
  begin
    Result := MNoteMultiArmClientTr(AKey);
    if (Result <> '') and (Result <> AKey) then Exit;
  end;
  Result := AFallback;
end;

function MultiArmFindExeByName(const AExeName, ASavedPath: string): string;
var
  AppDir, Cand, PathEnv, Dir: string;
  SepPos: Integer;
begin
  if (Trim(ASavedPath) <> '') and FileExists(ASavedPath) then
    Exit(ASavedPath);
  AppDir := ExtractFilePath(ParamStr(0));
  Cand := AppDir + AExeName;
  if FileExists(Cand) then Exit(Cand);
  Cand := ExpandFileName(AppDir + '..' + PathDelim + 'bin' + PathDelim + AExeName);
  if FileExists(Cand) then Exit(Cand);
  {$IFDEF WINDOWS}
  Cand := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('LOCALAPPDATA')) +
    'Programs\MultiSuite\' + AExeName;
  if FileExists(Cand) then Exit(Cand);
  Cand := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('ProgramFiles')) +
    'MultiSuite\' + AExeName;
  if FileExists(Cand) then Exit(Cand);
  {$ENDIF}
  PathEnv := SysUtils.GetEnvironmentVariable('PATH');
  while PathEnv <> '' do
  begin
    {$IFDEF WINDOWS}
    SepPos := Pos(';', PathEnv);
    {$ELSE}
    SepPos := Pos(':', PathEnv);
    {$ENDIF}
    if SepPos > 0 then
    begin
      Dir := Trim(Copy(PathEnv, 1, SepPos - 1));
      Delete(PathEnv, 1, SepPos);
    end
    else
    begin
      Dir := Trim(PathEnv);
      PathEnv := '';
    end;
    if Dir <> '' then
    begin
      Cand := IncludeTrailingPathDelimiter(Dir) + AExeName;
      if FileExists(Cand) then Exit(Cand);
    end;
  end;
  Result := '';
end;

function DefaultMultiArmIniPath(const AIniPath: string): string;
begin
  if Trim(AIniPath) <> '' then Exit(AIniPath);
  Result := IncludeTrailingPathDelimiter(MultiArmSuiteConfigDir) + 'mnote_multiarm.ini';
end;

function MultiArmLoadSavedExe(const AKey: string; const AIniPath: string): string;
var
  Ini: TIniFile;
  Path: string;
begin
  Result := '';
  Path := DefaultMultiArmIniPath(AIniPath);
  if not FileExists(Path) then Exit;
  Ini := TIniFile.Create(Path);
  try
    Result := Trim(Ini.ReadString('paths', AKey, ''));
  finally
    Ini.Free;
  end;
end;

procedure MultiArmSaveExe(const AKey, APath: string; const AIniPath: string);
var
  Ini: TIniFile;
  Path: string;
begin
  Path := DefaultMultiArmIniPath(AIniPath);
  ForceDirectories(ExtractFileDir(Path));
  Ini := TIniFile.Create(Path);
  try
    Ini.WriteString('paths', AKey, APath);
  finally
    Ini.Free;
  end;
end;

function MultiArmIsExeRunning(const AExeName: string): Boolean;
{$IFDEF WINDOWS}
var
  Snap: THandle;
  PE: TProcessEntry32;
begin
  Result := False;
  Snap := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if Snap = INVALID_HANDLE_VALUE then Exit;
  try
    FillChar(PE, SizeOf(PE), 0);
    PE.dwSize := SizeOf(PE);
    if Process32First(Snap, PE) then
    begin
      repeat
        if SameText(ExtractFileName(StrPas(PE.szExeFile)), ExtractFileName(AExeName)) then
          Exit(True);
      until not Process32Next(Snap, PE);
    end;
  finally
    CloseHandle(Snap);
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function DefaultLaunchExe(const AExe, AArg: string): Boolean;
var
  P: TProcess;
begin
  Result := False;
  P := TProcess.Create(nil);
  try
    try
      P.Executable := AExe;
      if Trim(AArg) <> '' then
        P.Parameters.Add(AArg);
      P.Options := [];
      P.Execute;
      Result := True;
    except
      Result := False;
    end;
  finally
    P.Free;
  end;
end;

function MultiArmOpenExternalApp(const AExeName, ASavedKey, AFileArg: string;
  APicker: TMNotePickExeFunc; AIsRunning: TMNoteIsRunningFunc;
  ALaunch: TMNoteLaunchProcFunc; out AMessage: string;
  const AIniPath: string): Boolean;
var
  Saved, Exe, Picked: string;
  Running: Boolean;
begin
  Result := False;
  AMessage := '';
  if (Trim(AFileArg) <> '') and not FileExists(AFileArg) then
  begin
    AMessage := 'Arquivo não encontrado: ' + AFileArg;
    Exit;
  end;

  Saved := MultiArmLoadSavedExe(ASavedKey, AIniPath);
  Exe := MultiArmFindExeByName(AExeName, Saved);
  if Exe = '' then
  begin
    if Assigned(APicker) and APicker(Picked) and (Trim(Picked) <> '') and FileExists(Picked) then
    begin
      Exe := Picked;
      MultiArmSaveExe(ASavedKey, Exe, AIniPath);
    end;
  end;
  if Exe = '' then
  begin
    AMessage := ClientTr('multiarm_exe_missing', AExeName + ' não encontrado.');
    Exit;
  end;

  if Assigned(AIsRunning) then
    Running := AIsRunning(Exe)
  else
    Running := MultiArmIsExeRunning(ExtractFileName(Exe));
  if Running then
  begin
    AMessage := ClientTr('multiarm_already_open', ExtractFileName(Exe) + ' já está aberto.');
    Exit(True);
  end;

  if Assigned(ALaunch) then
    Result := ALaunch(Exe, AFileArg)
  else
    Result := DefaultLaunchExe(Exe, AFileArg);
  if not Result then
    AMessage := 'Falha ao abrir ' + Exe;
end;

procedure CloseRawSocket(var ASock: TMNoteSocket);
begin
  if ASock <> MA_INVALID_SOCKET then
  begin
    CloseSocket(ASock);
    ASock := MA_INVALID_SOCKET;
  end;
end;

{ TMNoteMultiArmClient }

constructor TMNoteMultiArmClient.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSock := MA_INVALID_SOCKET;
  FRunState := 'parado';
  FCameras := TStringList.Create;
  FAreas := TStringList.Create;
  FObjects := TStringList.Create;
end;

destructor TMNoteMultiArmClient.Destroy;
begin
  Disconnect;
  StopSimProcess;
  FCameras.Free;
  FAreas.Free;
  FObjects.Free;
  inherited Destroy;
end;

class function TMNoteMultiArmClient.DefaultIdeConfigPath: string;
begin
  Result := IncludeTrailingPathDelimiter(MultiArmSuiteConfigDir) + MNOTE_MULTIARM_IDE_FILENAME;
end;

class function TMNoteMultiArmClient.LoadIdeConfig(const AConfigPath: string;
  out AHost: string; out APort: Word; out APassword: string;
  out AError: string): Boolean;
var
  Path, Raw: string;
  SL: TStringList;
  Data: TJSONData;
  Obj: TJSONObject;
  PortInt: Integer;
begin
  Result := False;
  AHost := '127.0.0.1';
  APort := 0;
  APassword := '';
  AError := '';
  Path := Trim(AConfigPath);
  if Path = '' then Path := DefaultIdeConfigPath;
  if not FileExists(Path) then
  begin
    AError := ClientTr('multiarm_connect_hint', 'Ligue "Ligar IDE (MNote2)" no MultiArm e clique em Conectar.') +
      ' (multiarm_ide.json: ' + Path + ')';
    Exit;
  end;
  SL := TStringList.Create;
  try
    SL.LoadFromFile(Path);
    Raw := SL.Text;
  finally
    SL.Free;
  end;
  Data := nil;
  try
    try
      Data := GetJSON(Raw);
    except
      on E: Exception do
      begin
        AError := 'Arquivo multiarm_ide.json inválido: ' + E.Message;
        Exit;
      end;
    end;
    if not (Data is TJSONObject) then
    begin
      AError := 'multiarm_ide.json deve conter um objeto JSON.';
      Exit;
    end;
    Obj := TJSONObject(Data);
    AHost := Trim(Obj.Get('host', '127.0.0.1'));
    if AHost = '' then AHost := '127.0.0.1';
    PortInt := Obj.Get('port', 0);
    APassword := Obj.Get('password', '');
    if (PortInt <= 0) or (PortInt > 65535) or (APassword = '') then
    begin
      AError := 'multiarm_ide.json sem porta ou senha válida.';
      Exit;
    end;
    APort := Word(PortInt);
    Result := True;
  finally
    Data.Free;
  end;
end;

procedure TMNoteMultiArmClient.CloseSocketClean(const AReason: string);
var
  WasRunning: Boolean;
begin
  WasRunning := FConnected and ((FRunState = 'executando') or (FRunState = 'pausado'));
  CloseRawSocket(FSock);
  FConnected := False;
  FAuthed := False;
  FRecvBuf := '';
  FSendBuf := '';
  if WasRunning then
  begin
    FRunState := 'parado';
    if AReason <> '' then
    begin
      FLastError := AReason;
      if Assigned(FOnError) then FOnError(Self, AReason, 0, 0, FLastLoadedFile);
    end;
    if Assigned(FOnStateChanged) then FOnStateChanged(Self, FRunState, FCurrentLine, AReason);
  end
  else if (AReason <> '') and (FLastError = '') then
  begin
    FLastError := AReason;
    if Assigned(FOnError) then FOnError(Self, AReason, 0, 0, FLastLoadedFile);
  end;
  if Assigned(FOnConnectionChanged) then FOnConnectionChanged(Self);
end;

function TMNoteMultiArmClient.ConnectFromConfig(out AError: string;
  const AConfigPath: string): Boolean;
var
  Host, Pwd: string;
  Port: Word;
begin
  Result := False;
  if not LoadIdeConfig(AConfigPath, Host, Port, Pwd, AError) then Exit;
  Result := ConnectTo(Host, Port, Pwd, AError);
end;

function TMNoteMultiArmClient.ConnectTo(const AHost: string; APort: Word;
  const APassword: string; out AError: string): Boolean;
var
  Addr: TInetSockAddr;
  HelloObj: TJSONObject;
begin
  Result := False;
  AError := '';
  Disconnect;
  if (Trim(AHost) <> '') and (Trim(AHost) <> '127.0.0.1') and
     (LowerCase(Trim(AHost)) <> 'localhost') then
  begin
    AError := 'Conexão permitida apenas em 127.0.0.1.';
    FLastError := AError;
    Exit;
  end;
  if (APort = 0) or (APassword = '') then
  begin
    AError := 'Porta ou senha inválida.';
    FLastError := AError;
    Exit;
  end;

  FSock := fpSocket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  if FSock = MA_INVALID_SOCKET then
  begin
    AError := 'Não foi possível criar socket TCP.';
    FLastError := AError;
    Exit;
  end;

  FillChar(Addr, SizeOf(Addr), 0);
  Addr.sin_family := AF_INET;
  Addr.sin_port := htons(APort);
  Addr.sin_addr.s_addr := htonl($7F000001);

  if fpConnect(FSock, @Addr, SizeOf(Addr)) <> 0 then
  begin
    CloseRawSocket(FSock);
    AError := ClientTr('multiarm_connect_hint', 'Ligue "Ligar IDE (MNote2)" no MultiArm e clique em Conectar.') +
      ' (127.0.0.1:' + IntToStr(APort) + ')';
    FLastError := AError;
    Exit;
  end;

  if not SetSockNonBlocking(FSock) then
  begin
    CloseRawSocket(FSock);
    AError := 'Falha ao configurar socket não bloqueante.';
    FLastError := AError;
    Exit;
  end;

  FConnected := True;
  FAuthed := False;
  FTargetKnown := False;
  FRunState := 'parado';
  FRecvBuf := '';
  FSendBuf := '';
  HelloObj := TJSONObject.Create([
    'cmd', 'hello',
    'password', APassword,
    'version', MNOTE_MULTIARM_VERSION
  ]);
  QueueCommand(HelloObj);
  FlushSend;
  if Assigned(FOnConnectionChanged) then FOnConnectionChanged(Self);
  Result := True;
end;

procedure TMNoteMultiArmClient.Disconnect;
begin
  if FConnected or (FSock <> MA_INVALID_SOCKET) then
  begin
    CloseRawSocket(FSock);
    FConnected := False;
    FAuthed := False;
    FTargetKnown := False;
    FRecvBuf := '';
    FSendBuf := '';
    FRunState := 'parado';
    if Assigned(FOnConnectionChanged) then FOnConnectionChanged(Self);
  end;
end;

procedure TMNoteMultiArmClient.QueueCommand(AObj: TJSONObject);
var
  Line: RawByteString;
begin
  if AObj = nil then Exit;
  try
    if not FConnected or (FSock = MA_INVALID_SOCKET) then Exit;
    Line := RawByteString(AObj.AsJSON) + #10;
    FSendBuf := FSendBuf + Line;
  finally
    AObj.Free;
  end;
end;

procedure TMNoteMultiArmClient.FlushSend;
var
  Sent: LongInt;
begin
  while (FSock <> MA_INVALID_SOCKET) and (Length(FSendBuf) > 0) do
  begin
    Sent := fpSend(FSock, @FSendBuf[1], Length(FSendBuf), SockSendFlags);
    if Sent > 0 then
      Delete(FSendBuf, 1, Sent)
    else
    begin
      if not SockWouldBlock then
        CloseSocketClean(ClientTr('multiarm_err_conn_closed', 'Ligação com o MultiArm encerrada.'));
      Break;
    end;
  end;
end;

procedure TMNoteMultiArmClient.Poll;
var
  Buf: array[0..4095] of Byte;
  Got, NL: LongInt;
  Chunk, LineStr, CloseReason, PrevError: string;
  Pending: TStringList;
  I: Integer;
begin
  PollSimProcess;

  if not FConnected or (FSock = MA_INVALID_SOCKET) then Exit;
  FlushSend;
  if not FConnected or (FSock = MA_INVALID_SOCKET) then Exit;

  CloseReason := '';
  { so o motivo recebido agora substitui o aviso de ligacao encerrada }
  PrevError := FLastError;
  FLastError := '';
  repeat
    Got := fpRecv(FSock, @Buf[0], SizeOf(Buf), 0);
    if Got > 0 then
    begin
      if Length(FRecvBuf) + Got > MNOTE_MULTIARM_MAX_LINE_BYTES then
      begin
        CloseReason := ClientTr('multiarm_err_max_msg', 'Mensagem do servidor excedeu 4 MB.');
        Break;
      end;
      SetLength(Chunk, Got);
      Move(Buf[0], Chunk[1], Got);
      FRecvBuf := FRecvBuf + RawByteString(Chunk);
    end
    else if Got = 0 then
    begin
      CloseReason := ClientTr('multiarm_err_conn_closed', 'Ligação com o MultiArm foi encerrada.');
      Break;
    end
    else
    begin
      if not SockWouldBlock then
        CloseReason := ClientTr('multiarm_err_conn_lost', 'Erro na ligação com o MultiArm.');
      Break;
    end;
  until False;

  Pending := TStringList.Create;
  try
    while True do
    begin
      NL := Pos(#10, string(FRecvBuf));
      if NL = 0 then Break;
      LineStr := Copy(string(FRecvBuf), 1, NL - 1);
      Delete(FRecvBuf, 1, NL);
      if (Length(LineStr) > 0) and (LineStr[Length(LineStr)] = #13) then
        Delete(LineStr, Length(LineStr), 1);
      if Trim(LineStr) <> '' then
        Pending.Add(LineStr);
    end;
    for I := 0 to Pending.Count - 1 do
      ProcessJsonLine(Pending[I], False);
  finally
    Pending.Free;
  end;

  if CloseReason <> '' then
    CloseSocketClean(CloseReason);
  if FLastError = '' then FLastError := PrevError;
end;

procedure TMNoteMultiArmClient.AddProblem(const AFileName: string;
  ALine, AColumn: Integer; const AMsg: string);
var
  Idx: Integer;
begin
  Idx := Length(FProblems);
  SetLength(FProblems, Idx + 1);
  FProblems[Idx].FileName := AFileName;
  FProblems[Idx].Line := ALine;
  FProblems[Idx].Column := AColumn;
  FProblems[Idx].MessageText := AMsg;
end;

procedure TMNoteMultiArmClient.ProcessJsonLine(const ALine: string;
  AFromSim: Boolean);
var
  Data: TJSONData;
begin
  Data := nil;
  try
    try
      Data := GetJSON(ALine);
    except
      Exit;
    end;
    if Data is TJSONObject then
      try
        HandleEventObject(TJSONObject(Data), AFromSim);
      except
        { valor fora do limite (1e300) nao pode virar janela de erro a cada tique }
        on E: EMathError do FLastError := E.Message;
        on E: EConvertError do FLastError := E.Message;
        on E: EIntError do FLastError := E.Message;
        on E: EJSON do FLastError := E.Message;
      end;
  finally
    Data.Free;
  end;
end;

procedure TMNoteMultiArmClient.HandleEventObject(ARoot: TJSONObject;
  AFromSim: Boolean);
var
  Evt, Msg, St, FileN: string;
  Ln, Col, I, ErrCnt: Integer;
  Arr: TJSONArray;
  ItemObj: TJSONObject;
  Node: TJSONData;
  OkVal, SimVal, EnVal: Boolean;

  function SafeStr(const AKey, ADef: string): string;
  var D: TJSONData;
  begin
    D := ARoot.Find(AKey);
    if (D <> nil) and (D.JSONType = jtString) then Result := D.AsString
    else Result := ADef;
  end;

  function SafeInt(const AKey: string; ADef: Integer): Integer;
  var D: TJSONData;
  begin
    D := ARoot.Find(AKey);
    if (D <> nil) and (D.JSONType in [jtNumber]) then Result := D.AsInteger
    else Result := ADef;
  end;

  function SafeBool(const AKey: string; ADef: Boolean): Boolean;
  var D: TJSONData;
  begin
    D := ARoot.Find(AKey);
    if (D <> nil) and (D.JSONType = jtBoolean) then Result := D.AsBoolean
    else Result := ADef;
  end;

  function SafeFloat(const AKey: string; ADef: Double): Double;
  var D: TJSONData;
  begin
    D := ARoot.Find(AKey);
    if (D <> nil) and (D.JSONType in [jtNumber]) then Result := D.AsFloat
    else Result := ADef;
  end;

begin
  Evt := LowerCase(Trim(SafeStr('event', '')));
  if AFromSim then
  begin
    if Evt = 'check' then
    begin
      OkVal := SafeBool('ok', False);
      ErrCnt := SafeInt('errors', Length(FProblems));
      if Assigned(FOnCheckFinished) then FOnCheckFinished(Self, OkVal, ErrCnt);
    end
    else if Evt = 'state' then
    begin
      St := SafeStr('state', FSimState);
      Ln := SafeInt('line', FSimLine);
      Msg := SafeStr('message', '');
      FSimState := St;
      if Ln > 0 then FSimLine := Ln;
      FLastMessage := Msg;
      if Assigned(FOnStateChanged) then FOnStateChanged(Self, St, FSimLine, Msg);
    end
    else if Evt = 'line' then
    begin
      Ln := SafeInt('line', 0);
      if Ln > 0 then
      begin
        FSimLine := Ln;
        if Assigned(FOnLineChanged) then FOnLineChanged(Self, Ln);
      end;
    end
    else if Evt = 'log' then
    begin
      Msg := SafeStr('text', '');
      if Assigned(FOnLog) then FOnLog(Self, Msg);
    end
    else if Evt = 'error' then
    begin
      Msg := SafeStr('message', '');
      Ln := SafeInt('line', 0);
      Col := SafeInt('column', 0);
      FileN := SafeStr('file', FLastLoadedFile);
      FLastError := Msg;
      if Ln > 0 then AddProblem(FileN, Ln, Col, Msg);
      if Assigned(FOnError) then FOnError(Self, Msg, Ln, Col, FileN);
    end;
    Exit;
  end;

  if Evt = 'hello' then
  begin
    FAuthed := True;
    FTargetKnown := True;
    FRobotName := SafeStr('robot', '');
    FSimulated := SafeBool('simulated', True);
    FRunState := SafeStr('state', 'parado');
    if Assigned(FOnConnectionChanged) then FOnConnectionChanged(Self);
    if Assigned(FOnRobotChanged) then FOnRobotChanged(Self);
    RequestNames;
  end
  else if Evt = 'names' then
  begin
    FCameras.Clear;
    FAreas.Clear;
    FObjects.Clear;
    if ARoot.Find('cameras', Arr) then
      for I := 0 to Arr.Count - 1 do
        if Arr.Items[I].JSONType = jtString then FCameras.Add(Arr.Items[I].AsString);
    if ARoot.Find('areas', Arr) then
      for I := 0 to Arr.Count - 1 do
        if Arr.Items[I].JSONType = jtString then FAreas.Add(Arr.Items[I].AsString);
    if ARoot.Find('objects', Arr) then
      for I := 0 to Arr.Count - 1 do
        if Arr.Items[I].JSONType = jtString then FObjects.Add(Arr.Items[I].AsString);
    if Assigned(FOnNamesReceived) then FOnNamesReceived(Self);
  end
  else if Evt = 'check' then
  begin
    OkVal := SafeBool('ok', False);
    ErrCnt := SafeInt('errors', 0);
    if Assigned(FOnCheckFinished) then
      FOnCheckFinished(Self, OkVal, ErrCnt);
  end
  else if Evt = 'load' then
  begin
    FLastLoadedFile := SafeStr('name', FLastLoadedFile);
  end
  else if Evt = 'breakpoints' then
  begin
    SetLength(FAcceptedBreakpoints, 0);
    if ARoot.Find('lines', Arr) then
    begin
      for I := 0 to Arr.Count - 1 do
      begin
        Node := Arr.Items[I];
        if (Node <> nil) and (Node.JSONType in [jtNumber]) then
        begin
          SetLength(FAcceptedBreakpoints, Length(FAcceptedBreakpoints) + 1);
          FAcceptedBreakpoints[High(FAcceptedBreakpoints)] := Node.AsInteger;
        end;
      end;
    end;
    if Assigned(FOnBreakpointsChanged) then FOnBreakpointsChanged(Self);
  end
  else if Evt = 'state' then
  begin
    St := SafeStr('state', FRunState);
    Ln := SafeInt('line', FCurrentLine);
    Msg := SafeStr('message', '');
    FRunState := St;
    if Ln > 0 then FCurrentLine := Ln;
    FLastMessage := Msg;
    if Assigned(FOnStateChanged) then FOnStateChanged(Self, St, FCurrentLine, Msg);
    if St = 'pausado' then RequestVariables;
  end
  else if Evt = 'line' then
  begin
    Ln := SafeInt('line', 0);
    if Ln > 0 then
    begin
      FCurrentLine := Ln;
      if Assigned(FOnLineChanged) then FOnLineChanged(Self, Ln);
    end;
  end
  else if Evt = 'log' then
  begin
    Msg := SafeStr('text', '');
    if Assigned(FOnLog) then FOnLog(Self, Msg);
  end
  else if Evt = 'error' then
  begin
    Msg := SafeStr('message', '');
    Ln := SafeInt('line', 0);
    Col := SafeInt('column', 0);
    FileN := SafeStr('file', FLastLoadedFile);
    FLastError := Msg;
    if Ln > 0 then AddProblem(FileN, Ln, Col, Msg);
    if Assigned(FOnError) then FOnError(Self, Msg, Ln, Col, FileN);
  end
  else if Evt = 'robot' then
  begin
    FTargetKnown := True;
    SimVal := SafeBool('simulated', FSimulated);
    EnVal := SafeBool('enabled', FRobotEnabled);
    FSimulated := SimVal;
    FRobotEnabled := EnVal;
    FRobotAlarm := SafeStr('alarm', '');
    FGripper := SafeFloat('gripper', FGripper);
    if ARoot.Find('joints', Arr) then
    begin
      SetLength(FJoints, 0);
      for I := 0 to Arr.Count - 1 do
      begin
        Node := Arr.Items[I];
        if (Node <> nil) and (Node.JSONType in [jtNumber]) then
        begin
          SetLength(FJoints, Length(FJoints) + 1);
          FJoints[High(FJoints)] := Node.AsFloat;
        end;
      end;
    end;
    if Assigned(FOnRobotChanged) then FOnRobotChanged(Self);
  end
  else if Evt = 'variables' then
  begin
    SetLength(FVariables, 0);
    if ARoot.Find('items', Arr) then
    begin
      for I := 0 to Arr.Count - 1 do
      begin
        if (Arr.Items[I] <> nil) and (Arr.Items[I].JSONType = jtObject) then
        begin
          ItemObj := TJSONObject(Arr.Items[I]);
          SetLength(FVariables, Length(FVariables) + 1);
          Node := ItemObj.Find('name');
          if (Node <> nil) and (Node.JSONType = jtString) then
            FVariables[High(FVariables)].Name := Node.AsString;
          Node := ItemObj.Find('type');
          if (Node <> nil) and (Node.JSONType = jtString) then
            FVariables[High(FVariables)].VarType := Node.AsString;
          Node := ItemObj.Find('value');
          if (Node <> nil) and not (Node.JSONType in [jtObject, jtArray, jtNull]) then
            FVariables[High(FVariables)].Value := Node.AsString;
        end;
      end;
    end;
    if Assigned(FOnVariablesReceived) then FOnVariablesReceived(Self);
  end;
end;

procedure TMNoteMultiArmClient.ClearProblems;
begin
  SetLength(FProblems, 0);
end;

procedure TMNoteMultiArmClient.RequestNames;
begin
  if not FConnected then Exit;
  QueueCommand(TJSONObject.Create(['cmd', 'names']));
  FlushSend;
end;

function TMNoteMultiArmClient.FindMultiArmcExe: string;
begin
  {$IFDEF WINDOWS}
  Result := MultiArmFindExeByName('multiarmc.exe', FMultiArmcPath);
  {$ELSE}
  Result := MultiArmFindExeByName('multiarmc', FMultiArmcPath);
  {$ENDIF}
end;

procedure TMNoteMultiArmClient.StopSimProcess;
begin
  if FSimProcess <> nil then
  begin
    try
      if FSimProcess.Running then FSimProcess.Terminate(1);
    except
    end;
    FreeAndNil(FSimProcess);
  end;
  if (FSimTempFile <> '') and FileExists(FSimTempFile) then
    SysUtils.DeleteFile(FSimTempFile);
  FSimTempFile := '';
  FSimLineBuf := '';
  FSimMode := '';
end;

function TMNoteMultiArmClient.StartMultiArmc(const AMethod, AFileName,
  ASource: string; out AError: string): Boolean;
var
  Exe, TempFile: string;
  SL: TStringList;
begin
  Result := False;
  AError := '';
  StopSimProcess;
  Exe := FindMultiArmcExe;
  if Exe = '' then
  begin
    AError := ClientTr('multiarm_exe_missing', 'multiarmc não encontrado.') + ' (multiarmc)';
    FLastError := AError;
    Exit;
  end;
  TempFile := IncludeTrailingPathDelimiter(GetTempDir) + 'mnote_multiarm_' +
    IntToStr(GetTickCount64) + '.mpas';
  SL := TStringList.Create;
  try
    SL.Text := ASource;
    SL.SaveToFile(TempFile);
  finally
    SL.Free;
  end;
  FSimTempFile := TempFile;
  FLastLoadedFile := AFileName;
  if FLastLoadedFile = '' then FLastLoadedFile := TempFile;
  FSimProcess := TProcess.Create(nil);
  try
    FSimProcess.Executable := Exe;
    FSimProcess.Parameters.Add(AMethod);
    FSimProcess.Parameters.Add('--json');
    FSimProcess.Parameters.Add(TempFile);
    FSimProcess.Options := [poUsePipes, poNoConsole, poStderrToOutPut];
    FSimProcess.Execute;
    FSimMode := AMethod;
    FSimLineBuf := '';
    if AMethod = '--simulate' then
    begin
      FSimState := 'executando';
      FSimLine := 0;
      if Assigned(FOnStateChanged) then
        FOnStateChanged(Self, FSimState, 0, ClientTr('multiarm_sim_local', 'Simulação local (multiarmc)'));
    end;
    Result := True;
  except
    on E: Exception do
    begin
      AError := 'Falha ao iniciar multiarmc: ' + E.Message;
      FLastError := AError;
      FreeAndNil(FSimProcess);
      if (FSimTempFile <> '') and FileExists(FSimTempFile) then SysUtils.DeleteFile(FSimTempFile);
      FSimTempFile := '';
    end;
  end;
end;

procedure TMNoteMultiArmClient.PollSimProcess;
var
  Avail: LongInt;
  Buf: array[0..4095] of Byte;
  Got, NL: LongInt;
  Chunk, LineStr, ModeWas: string;
  ExitCode: Integer;
  Done: Boolean;

  procedure DrainOutput;
  begin
    repeat
      Avail := FSimProcess.Output.NumBytesAvailable;
      if Avail <= 0 then Break;
      if Avail > SizeOf(Buf) then Avail := SizeOf(Buf);
      Got := FSimProcess.Output.Read(Buf[0], Avail);
      if Got <= 0 then Break;
      SetLength(Chunk, Got);
      Move(Buf[0], Chunk[1], Got);
      FSimLineBuf := FSimLineBuf + Chunk;
      while True do
      begin
        NL := Pos(#10, FSimLineBuf);
        if NL = 0 then Break;
        LineStr := Trim(Copy(FSimLineBuf, 1, NL - 1));
        Delete(FSimLineBuf, 1, NL);
        if LineStr <> '' then
        begin
          if LineStr[1] = '{' then
            ProcessJsonLine(LineStr, True)
          else if Assigned(FOnLog) then
            FOnLog(Self, LineStr);
        end;
      end;
    until False;
  end;

begin
  if FSimProcess = nil then Exit;
  DrainOutput;
  Done := not FSimProcess.Running;
  if Done then
  begin
    DrainOutput;
    if Trim(FSimLineBuf) <> '' then
    begin
      LineStr := Trim(FSimLineBuf);
      FSimLineBuf := '';
      if LineStr[1] = '{' then ProcessJsonLine(LineStr, True)
      else if Assigned(FOnLog) then FOnLog(Self, LineStr);
    end;
    ExitCode := FSimProcess.ExitCode;
    ModeWas := FSimMode;
    FreeAndNil(FSimProcess);
    if (FSimTempFile <> '') and FileExists(FSimTempFile) then SysUtils.DeleteFile(FSimTempFile);
    FSimTempFile := '';
    FSimMode := '';
    if ModeWas = '--check' then
    begin
      if Assigned(FOnCheckFinished) then
        FOnCheckFinished(Self, ExitCode = 0, Length(FProblems));
    end
    else if ModeWas = '--simulate' then
    begin
      if ExitCode = 0 then FSimState := 'terminado' else FSimState := 'erro';
      if Assigned(FOnStateChanged) then
        FOnStateChanged(Self, FSimState, FSimLine, ClientTr('multiarm_sim_done', 'Simulação local concluída'));
    end;
  end;
end;

function TMNoteMultiArmClient.CheckProgram(const AFileName, ASource: string;
  out AError: string): Boolean;
begin
  AError := '';
  ClearProblems;
  FLastLoadedFile := AFileName;
  if FConnected then
  begin
    QueueCommand(TJSONObject.Create([
      'cmd', 'check',
      'name', AFileName,
      'text', ASource
    ]));
    FlushSend;
    Exit(True);
  end;
  Result := StartMultiArmc('--check', AFileName, ASource, AError);
end;

function TMNoteMultiArmClient.SimulateProgram(const AFileName, ASource: string;
  out AError: string): Boolean;
begin
  ClearProblems;
  Result := StartMultiArmc('--simulate', AFileName, ASource, AError);
end;

function TMNoteMultiArmClient.LoadProgram(const AFileName, ASource: string): Boolean;
begin
  if not FConnected then Exit(False);
  ClearProblems;
  FLastLoadedFile := AFileName;
  QueueCommand(TJSONObject.Create([
    'cmd', 'load',
    'name', AFileName,
    'text', ASource
  ]));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.SetBreakpoints(const ALines: array of Integer): Boolean;
var
  Arr: TJSONArray;
  I: Integer;
begin
  if not FConnected then Exit(False);
  Arr := TJSONArray.Create;
  for I := 0 to High(ALines) do
    Arr.Add(ALines[I]);
  QueueCommand(TJSONObject.Create([
    'cmd', 'breakpoints',
    'lines', Arr
  ]));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.RunProgram: Boolean;
begin
  if not FConnected then Exit(False);
  QueueCommand(TJSONObject.Create(['cmd', 'run']));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.StepProgram: Boolean;
begin
  if not FConnected then Exit(False);
  QueueCommand(TJSONObject.Create(['cmd', 'step']));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.PauseProgram: Boolean;
begin
  if not FConnected then Exit(False);
  QueueCommand(TJSONObject.Create(['cmd', 'pause']));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.ContinueProgram: Boolean;
begin
  if not FConnected then Exit(False);
  QueueCommand(TJSONObject.Create(['cmd', 'continue']));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.StopProgram: Boolean;
begin
  Result := False;
  if FSimProcess <> nil then
  begin
    StopSimProcess;
    FSimState := 'parado';
    if Assigned(FOnStateChanged) then
      FOnStateChanged(Self, FSimState, FSimLine, ClientTr('multiarm_sim_stopped', 'Simulação interrompida'));
    Result := True;
  end;
  if FConnected then
  begin
    QueueCommand(TJSONObject.Create(['cmd', 'stop']));
    FlushSend;
    Result := True;
  end;
end;

function TMNoteMultiArmClient.RequestVariables: Boolean;
begin
  if not FConnected then Exit(False);
  QueueCommand(TJSONObject.Create(['cmd', 'variables']));
  FlushSend;
  Result := True;
end;

function TMNoteMultiArmClient.TargetDisplayText: string;
begin
  if FConnected and FTargetKnown then
  begin
    if FSimulated then
      Exit('DESTINO: SIMULAÇÃO (' + FRobotName + ')')
    else
      Exit('DESTINO: ROBÔ REAL (' + FRobotName + ')');
  end;
  if FSimProcess <> nil then
    Exit('DESTINO: SIMULAÇÃO (multiarmc)');
  Result := 'DESCONECTADO — Destino desconhecido';
end;

function TMNoteMultiArmClient.IsRunningLocalSim: Boolean;
begin
  Result := FSimProcess <> nil;
end;

function TMNoteMultiArmClient.JointCount: Integer;
begin
  Result := Length(FJoints);
end;

function TMNoteMultiArmClient.JointValue(AIndex: Integer): Double;
begin
  if (AIndex >= 0) and (AIndex < Length(FJoints)) then
    Result := FJoints[AIndex]
  else
    Result := 0;
end;

function TMNoteMultiArmClient.VariableCount: Integer;
begin
  Result := Length(FVariables);
end;

function TMNoteMultiArmClient.VariableAt(AIndex: Integer): TMNoteMultiArmVariable;
begin
  if (AIndex >= 0) and (AIndex < Length(FVariables)) then
    Result := FVariables[AIndex]
  else
  begin
    Result.Name := '';
    Result.VarType := '';
    Result.Value := '';
  end;
end;

function TMNoteMultiArmClient.ProblemCount: Integer;
begin
  Result := Length(FProblems);
end;

function TMNoteMultiArmClient.ProblemAt(AIndex: Integer): TMNoteMultiArmProblem;
begin
  if (AIndex >= 0) and (AIndex < Length(FProblems)) then
    Result := FProblems[AIndex]
  else
  begin
    Result.FileName := '';
    Result.Line := 0;
    Result.Column := 0;
    Result.MessageText := '';
  end;
end;

function TMNoteMultiArmClient.AcceptedBreakpointCount: Integer;
begin
  Result := Length(FAcceptedBreakpoints);
end;

function TMNoteMultiArmClient.AcceptedBreakpointAt(AIndex: Integer): Integer;
begin
  if (AIndex >= 0) and (AIndex < Length(FAcceptedBreakpoints)) then
    Result := FAcceptedBreakpoints[AIndex]
  else
    Result := 0;
end;

end.
