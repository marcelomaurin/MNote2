unit mnote_console_runner;

{ Executa um programa numa janela de console própria (prompt), para que o
  usuário possa digitar (input(), readln...). Uma thread acompanha o processo
  e avisa no fim com o código de saída e a duração.

  A janela roda um .cmd temporário: entra na pasta, executa o comando, mostra
  o código de saída e espera uma tecla (pause), para a saída continuar
  visível. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process;

type
  TMNoteConsoleFinishedEvent = procedure(Sender: TObject; AExitCode: Integer;
    ADurationMS: QWord; const AError: string) of object;

  TMNoteConsoleRunner = class;

  { TMNoteConsoleThread }

  TMNoteConsoleThread = class(TThread)
  private
    FOwnerRunner: TMNoteConsoleRunner;
    FProcess: TProcess;
    FScriptFile: string;
    FExitCode: Integer;
    FDuration: QWord;
    FError: string;
    procedure DeliverFinished;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwnerRunner: TMNoteConsoleRunner; AProcess: TProcess;
      const AScriptFile: string);
    destructor Destroy; override;
  end;

  { TMNoteConsoleRunner }

  TMNoteConsoleRunner = class
  private
    FThread: TMNoteConsoleThread;
    FProcessId: Cardinal;
    FOnFinished: TMNoteConsoleFinishedEvent;
    procedure ThreadFinished(AExitCode: Integer; ADurationMS: QWord;
      const AError: string);
    procedure ReleaseFinishedThread;
  public
    destructor Destroy; override;
    { ACommandLine já com aspas onde for preciso. }
    function Start(const ATitle, ACommandLine, AWorkingDirectory: string;
      out AError: string): Boolean;
    { Fecha a janela e o programa (árvore de processos). }
    procedure Stop;
    function Running: Boolean;
    property ProcessId: Cardinal read FProcessId;
    property OnFinished: TMNoteConsoleFinishedEvent read FOnFinished write FOnFinished;
  end;

{ Monta o texto do .cmd usado pela janela (exposto para teste). }
function MNoteConsoleScript(const ATitle, ACommandLine,
  AWorkingDirectory: string): string;

implementation

function SanitizeTitle(const S: string): string;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if Result[I] in ['&', '|', '<', '>', '^', '%', '"'] then
      Result[I] := ' ';
end;

function MNoteConsoleScript(const ATitle, ACommandLine,
  AWorkingDirectory: string): string;
begin
  {$IFDEF WINDOWS}
  Result :=
    '@echo off' + #13#10 +
    'chcp 65001 >nul' + #13#10 +
    'title ' + SanitizeTitle(ATitle) + #13#10;
  if AWorkingDirectory <> '' then
    Result := Result + 'cd /d "' + AWorkingDirectory + '"' + #13#10;
  Result := Result +
    ACommandLine + #13#10 +
    'set MNOTE_RC=%ERRORLEVEL%' + #13#10 +
    'echo.' + #13#10 +
    'echo ===== Programa finalizado (codigo %MNOTE_RC%) =====' + #13#10 +
    'pause' + #13#10 +
    'exit /b %MNOTE_RC%' + #13#10;
  {$ELSE}
  Result := '#!/bin/sh' + LineEnding;
  if AWorkingDirectory <> '' then
    Result := Result + 'cd "' + AWorkingDirectory + '"' + LineEnding;
  Result := Result + ACommandLine + LineEnding +
    'RC=$?' + LineEnding +
    'echo' + LineEnding +
    'echo "===== Programa finalizado (codigo $RC) ====="' + LineEnding +
    'printf "Pressione Enter para fechar..."; read _' + LineEnding +
    'exit $RC' + LineEnding;
  {$ENDIF}
end;

{ TMNoteConsoleThread }

constructor TMNoteConsoleThread.Create(AOwnerRunner: TMNoteConsoleRunner;
  AProcess: TProcess; const AScriptFile: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FOwnerRunner := AOwnerRunner;
  FProcess := AProcess;
  FScriptFile := AScriptFile;
end;

destructor TMNoteConsoleThread.Destroy;
begin
  FProcess.Free;
  if FScriptFile <> '' then
    DeleteFile(FScriptFile);
  inherited Destroy;
end;

procedure TMNoteConsoleThread.Execute;
var
  StartTick: QWord;
begin
  FError := '';
  FExitCode := -1;
  StartTick := GetTickCount64;
  try
    FProcess.WaitOnExit;
    FExitCode := FProcess.ExitStatus;
  except
    on E: Exception do
      FError := E.Message;
  end;
  FDuration := GetTickCount64 - StartTick;
  Synchronize(@DeliverFinished);
end;

procedure TMNoteConsoleThread.DeliverFinished;
begin
  if FOwnerRunner <> nil then
    FOwnerRunner.ThreadFinished(FExitCode, FDuration, FError);
end;

{ TMNoteConsoleRunner }

destructor TMNoteConsoleRunner.Destroy;
begin
  FOnFinished := nil;
  if FThread <> nil then
  begin
    FThread.FOwnerRunner := nil;
    // não fecha a janela do usuário; só deixa de acompanhar
    if not FThread.Finished then
    begin
      FThread.FreeOnTerminate := True;
      FThread := nil;
    end
    else
      FreeAndNil(FThread);
  end;
  inherited Destroy;
end;

procedure TMNoteConsoleRunner.ReleaseFinishedThread;
begin
  if (FThread <> nil) and FThread.Finished then
  begin
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

function TMNoteConsoleRunner.Running: Boolean;
begin
  Result := (FThread <> nil) and not FThread.Finished;
end;

function TMNoteConsoleRunner.Start(const ATitle, ACommandLine,
  AWorkingDirectory: string; out AError: string): Boolean;
var
  ScriptFile: string;
  Script: TStringList;
  P: TProcess;
begin
  Result := False;
  AError := '';
  ReleaseFinishedThread;
  if Running then
  begin
    AError := 'Já existe um programa rodando no console. Feche a janela ou use Stop.';
    Exit;
  end;

  {$IFDEF WINDOWS}
  ScriptFile := GetTempFileName(GetTempDir(False), 'mnoterun') + '.cmd';
  {$ELSE}
  ScriptFile := GetTempFileName(GetTempDir(False), 'mnoterun') + '.sh';
  {$ENDIF}
  Script := TStringList.Create;
  try
    Script.TextLineBreakStyle := tlbsCRLF;
    Script.Text := MNoteConsoleScript(ATitle, ACommandLine, AWorkingDirectory);
    try
      Script.SaveToFile(ScriptFile);
    except
      on E: Exception do
      begin
        AError := 'Não foi possível criar o script do console: ' + E.Message;
        Exit;
      end;
    end;
  finally
    Script.Free;
  end;

  P := TProcess.Create(nil);
  try
    {$IFDEF WINDOWS}
    P.Executable := GetEnvironmentVariable('COMSPEC');
    if P.Executable = '' then P.Executable := 'cmd.exe';
    P.Parameters.Add('/c');
    P.Parameters.Add(ScriptFile);
    P.Options := [poNewConsole];
    {$ELSE}
    P.Executable := 'x-terminal-emulator';
    P.Parameters.Add('-e');
    P.Parameters.Add('sh');
    P.Parameters.Add(ScriptFile);
    P.Options := [];
    {$ENDIF}
    if AWorkingDirectory <> '' then
      P.CurrentDirectory := AWorkingDirectory;
    P.Execute;
  except
    on E: Exception do
    begin
      AError := 'Não foi possível abrir o console: ' + E.Message;
      P.Free;
      DeleteFile(ScriptFile);
      Exit;
    end;
  end;

  FProcessId := P.ProcessID;
  FThread := TMNoteConsoleThread.Create(Self, P, ScriptFile);
  FThread.Start;
  Result := True;
end;

procedure TMNoteConsoleRunner.Stop;
var
  K: TProcess;
begin
  if not Running then Exit;
  {$IFDEF WINDOWS}
  // encerra cmd.exe e o programa filho
  K := TProcess.Create(nil);
  try
    K.Executable := 'taskkill';
    K.Parameters.Add('/T');
    K.Parameters.Add('/F');
    K.Parameters.Add('/PID');
    K.Parameters.Add(IntToStr(FProcessId));
    K.Options := [poNoConsole, poWaitOnExit];
    try
      K.Execute;
    except
    end;
  finally
    K.Free;
  end;
  {$ELSE}
  if FThread <> nil then
    FThread.FProcess.Terminate(1);
  {$ENDIF}
end;

procedure TMNoteConsoleRunner.ThreadFinished(AExitCode: Integer;
  ADurationMS: QWord; const AError: string);
begin
  if Assigned(FOnFinished) then
    FOnFinished(Self, AExitCode, ADurationMS, AError);
end;

end.
