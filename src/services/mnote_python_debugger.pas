unit mnote_python_debugger;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Process;

type
  TMNotePyDebugOutputEvent = procedure(Sender: TObject; const AText: string) of object;
  TMNotePyDebugLocationEvent = procedure(Sender: TObject; const AFileName: string; ALine: Integer) of object;
  TMNotePyDebugFinishedEvent = procedure(Sender: TObject; AExitCode: Integer) of object;

  { TMNotePythonDebugger }

  TMNotePythonDebugger = class(TComponent)
  private
    FProcess: TProcess;
    FRunning: Boolean;
    FPythonExe: string;
    FScriptPath: string;
    FCurrentFile: string;
    FCurrentLine: Integer;
    FLineBuffer: string;
    FLastError: string;

    FOnOutput: TMNotePyDebugOutputEvent;
    FOnLocationChanged: TMNotePyDebugLocationEvent;
    FOnFinished: TMNotePyDebugFinishedEvent;

    procedure ParseLines(const AChunk: string);
    procedure TryParsePdbLocation(const ALine: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    function Start(const APythonExe, AScriptPath: string): Boolean;
    procedure Stop;
    procedure Poll;

    procedure SendCommand(const ACmd: string);
    procedure ContinueRun;
    procedure StepOver;
    procedure StepInto;
    procedure StepOut;
    procedure AddBreakpoint(ALine: Integer);
    procedure ClearBreakpoint(ALine: Integer);
    procedure ShowLocals;
    procedure ShowStack;
    procedure PrintExpr(const AExpr: string);

    property Running: Boolean read FRunning;
    property PythonExe: string read FPythonExe;
    property ScriptPath: string read FScriptPath;
    property CurrentFile: string read FCurrentFile;
    property CurrentLine: Integer read FCurrentLine;
    property LastError: string read FLastError;

    property OnOutput: TMNotePyDebugOutputEvent read FOnOutput write FOnOutput;
    property OnLocationChanged: TMNotePyDebugLocationEvent read FOnLocationChanged write FOnLocationChanged;
    property OnFinished: TMNotePyDebugFinishedEvent read FOnFinished write FOnFinished;
  end;

implementation

{ TMNotePythonDebugger }

constructor TMNotePythonDebugger.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FRunning := False;
  FCurrentLine := 0;
  FLineBuffer := '';
end;

destructor TMNotePythonDebugger.Destroy;
begin
  Stop;
  inherited Destroy;
end;

function TMNotePythonDebugger.Start(const APythonExe, AScriptPath: string): Boolean;
begin
  Result := False;
  Stop;
  FLastError := '';
  FLineBuffer := '';
  FCurrentFile := AScriptPath;
  FCurrentLine := 0;

  if Trim(APythonExe) = '' then
  begin
    FLastError := 'Executável Python não encontrado. Configure ou use Auto Detectar em Setup > Python.';
    Exit;
  end;

  if not FileExists(AScriptPath) then
  begin
    FLastError := 'Arquivo Python não encontrado: ' + AScriptPath;
    Exit;
  end;

  FPythonExe := APythonExe;
  FScriptPath := AScriptPath;

  FProcess := TProcess.Create(nil);
  try
    FProcess.Executable := FPythonExe;
    FProcess.Parameters.Add('-u');
    FProcess.Parameters.Add('-m');
    FProcess.Parameters.Add('pdb');
    FProcess.Parameters.Add(FScriptPath);
    FProcess.CurrentDirectory := ExtractFileDir(FScriptPath);
    FProcess.Options := [poUsePipes, poNoConsole, poStderrToOutPut];
    FProcess.Execute;
    FRunning := True;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := 'Falha ao iniciar motor de debug Python (pdb): ' + E.Message;
      FreeAndNil(FProcess);
      FRunning := False;
    end;
  end;
end;

procedure TMNotePythonDebugger.Stop;
begin
  if FProcess <> nil then
  begin
    try
      if FProcess.Running then
      begin
        SendCommand('q');
        Sleep(80);
        if FProcess.Running then
          FProcess.Terminate(0);
      end;
    except
    end;
    FreeAndNil(FProcess);
  end;
  FRunning := False;
end;

procedure TMNotePythonDebugger.TryParsePdbLocation(const ALine: string);
var
  S, FilePart, LinePart: string;
  PStart, PEnd, LineNum: Integer;
begin
  // Formato padrão pdb: > c:\caminho\arquivo.py(12)<module>()
  S := Trim(ALine);
  if Pos('> ', S) <> 1 then
    Exit;
  Delete(S, 1, 2);

  LineNum := 0;
  for PStart := Length(S) - 2 downto 2 do
  begin
    if S[PStart] <> '(' then Continue;
    PEnd := Pos(')', Copy(S, PStart + 1, MaxInt));
    if PEnd <= 1 then Continue;
    LinePart := Copy(S, PStart + 1, PEnd - 1);
    LineNum := StrToIntDef(LinePart, 0);
    if LineNum > 0 then Break;
  end;
  FilePart := Copy(S, 1, PStart - 1);
  if LineNum > 0 then
  begin
    FCurrentFile := FilePart;
    FCurrentLine := LineNum;
    if Assigned(FOnLocationChanged) then
      FOnLocationChanged(Self, FCurrentFile, FCurrentLine);
  end;
end;

procedure TMNotePythonDebugger.ParseLines(const AChunk: string);
var
  P: Integer;
  OneLine: string;
begin
  FLineBuffer := FLineBuffer + StringReplace(AChunk, #13#10, #10, [rfReplaceAll]);
  while True do
  begin
    P := Pos(#10, FLineBuffer);
    if P = 0 then
      Break;
    OneLine := Copy(FLineBuffer, 1, P - 1);
    while Pos('(Pdb) ', OneLine) = 1 do Delete(OneLine, 1, 6);
    Delete(FLineBuffer, 1, P);
    TryParsePdbLocation(OneLine);
  end;
end;

procedure TMNotePythonDebugger.Poll;
var
  Avail: DWord;
  Buf: string;
  BytesRead, ExitCode: Integer;
begin
  if FProcess = nil then
    Exit;

  while FProcess.Output.NumBytesAvailable > 0 do
  begin
    Avail := FProcess.Output.NumBytesAvailable;
    if Avail > 8192 then
      Avail := 8192;
    SetLength(Buf, Avail);
    BytesRead := FProcess.Output.Read(Buf[1], Avail);
    if BytesRead <= 0 then
      Break;
    SetLength(Buf, BytesRead);
    if Assigned(FOnOutput) then
      FOnOutput(Self, Buf);
    ParseLines(Buf);
  end;

  if not FProcess.Running then
  begin
    ExitCode := FProcess.ExitStatus;
    FRunning := False;
    FreeAndNil(FProcess);
    if Assigned(FOnFinished) then
      FOnFinished(Self, ExitCode);
  end;
end;

procedure TMNotePythonDebugger.SendCommand(const ACmd: string);
var
  Payload: string;
begin
  if (FProcess = nil) or (not FProcess.Running) then
    Exit;
  Payload := ACmd + LineEnding;
  FProcess.Input.WriteBuffer(Payload[1], Length(Payload));
end;

procedure TMNotePythonDebugger.ContinueRun;
begin
  SendCommand('c');
end;

procedure TMNotePythonDebugger.StepOver;
begin
  SendCommand('n');
end;

procedure TMNotePythonDebugger.StepInto;
begin
  SendCommand('s');
end;

procedure TMNotePythonDebugger.StepOut;
begin
  SendCommand('r');
end;

procedure TMNotePythonDebugger.AddBreakpoint(ALine: Integer);
begin
  if ALine > 0 then
    SendCommand('b ' + FCurrentFile + ':' + IntToStr(ALine));
end;

procedure TMNotePythonDebugger.ClearBreakpoint(ALine: Integer);
begin
  if ALine > 0 then
    SendCommand('cl ' + FCurrentFile + ':' + IntToStr(ALine));
end;

procedure TMNotePythonDebugger.ShowLocals;
begin
  SendCommand('pp locals()');
end;

procedure TMNotePythonDebugger.ShowStack;
begin
  SendCommand('w');
end;

procedure TMNotePythonDebugger.PrintExpr(const AExpr: string);
begin
  if Trim(AExpr) <> '' then
    SendCommand('p ' + Trim(AExpr));
end;

end.
