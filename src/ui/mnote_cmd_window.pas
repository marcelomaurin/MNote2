unit mnote_cmd_window;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  LCLType, mnote_process_service;

type
  TfrmPromptCMD = class;

  { TCMDPromptThread }

  TCMDPromptThread = class(TThread)
  private
    FOwnerForm: TfrmPromptCMD;
    FService: TMNoteProcessService;
    FCommand: string;
    FWorkingDirectory: string;
    FChunk: string;
    FSuccess: Boolean;
    FError: string;
    procedure ProcessOutput(Sender: TObject; const AText: string;
      AIsStdErr: Boolean);
    procedure DeliverOutput;
    procedure DeliverComplete;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwnerForm: TfrmPromptCMD; const ACommand,
      AWorkingDirectory: string);
    destructor Destroy; override;
    procedure CancelExecution;
  end;

  { TfrmPromptCMD }

  TfrmPromptCMD = class(TForm)
  private
    FConsole: TMemo;
    FWorkingDir: string;
    FPromptStartPos: Integer;
    FHistory: TStringList;
    FHistoryIndex: Integer;
    FThread: TCMDPromptThread;
    FIsRunning: Boolean;

    procedure WritePrompt(ANewLineFirst: Boolean = True);
    function CurrentCommandText: string;
    procedure ReplaceCurrentCommand(const ACmd: string);
    procedure MoveCaretToEnd;
    procedure RunCommand(const ACmd: string);
    function TryHandleBuiltin(const ACmd: string): Boolean;
    procedure ReleaseFinishedThread;

    procedure ConsoleKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ConsoleKeyPress(Sender: TObject; var Key: char);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetWorkingDirectory(const ADir: string);
    procedure AppendConsoleText(const AText: string);
    procedure CommandCompleted(ASuccess: Boolean; const AError: string);
  end;

procedure ShowPromptCMDWindow(AOwner: TComponent; const AWorkingDir: string);

implementation

uses
  mnote_i18n;

var
  GPromptCMDWindow: TfrmPromptCMD = nil;

procedure ShowPromptCMDWindow(AOwner: TComponent; const AWorkingDir: string);
var
  Dir: string;
begin
  Dir := Trim(AWorkingDir);
  if (Dir = '') or (not DirectoryExists(Dir)) then
    Dir := GetCurrentDir;

  if GPromptCMDWindow = nil then
    GPromptCMDWindow := TfrmPromptCMD.Create(AOwner);
  GPromptCMDWindow.SetWorkingDirectory(Dir);
  if GPromptCMDWindow.WindowState = wsMinimized then
    GPromptCMDWindow.WindowState := wsNormal;
  GPromptCMDWindow.Show;
  GPromptCMDWindow.BringToFront;
  GPromptCMDWindow.SetFocus;
  if GPromptCMDWindow.FConsole.CanFocus then
    GPromptCMDWindow.FConsole.SetFocus;
end;

{ TCMDPromptThread }

constructor TCMDPromptThread.Create(AOwnerForm: TfrmPromptCMD;
  const ACommand, AWorkingDirectory: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FOwnerForm := AOwnerForm;
  FCommand := ACommand;
  FWorkingDirectory := AWorkingDirectory;
  FService := TMNoteProcessService.Create;
  FService.OnOutput := @ProcessOutput;
end;

destructor TCMDPromptThread.Destroy;
begin
  FService.OnOutput := nil;
  FService.Free;
  inherited Destroy;
end;

procedure TCMDPromptThread.ProcessOutput(Sender: TObject; const AText: string;
  AIsStdErr: Boolean);
begin
  FChunk := AText;
  Synchronize(@DeliverOutput);
end;

procedure TCMDPromptThread.DeliverOutput;
begin
  if FOwnerForm <> nil then
    FOwnerForm.AppendConsoleText(FChunk);
end;

procedure TCMDPromptThread.DeliverComplete;
begin
  if FOwnerForm <> nil then
    FOwnerForm.CommandCompleted(FSuccess, FError);
end;

procedure TCMDPromptThread.Execute;
var
  Arguments: TStringList;
  ExecutableName: string;
begin
  Arguments := TStringList.Create;
  try
    {$IFDEF WINDOWS}
    ExecutableName := GetEnvironmentVariable('COMSPEC');
    if ExecutableName = '' then ExecutableName := 'cmd.exe';
    Arguments.Add('/D');
    Arguments.Add('/S');
    Arguments.Add('/C');
    Arguments.Add(FCommand);
    {$ELSE}
    ExecutableName := '/bin/sh';
    Arguments.Add('-c');
    Arguments.Add(FCommand);
    {$ENDIF}
    FSuccess := FService.Execute(ExecutableName, Arguments, FWorkingDirectory, 0);
    FError := FService.LastError;
  finally
    Arguments.Free;
  end;
  Synchronize(@DeliverComplete);
end;

procedure TCMDPromptThread.CancelExecution;
begin
  FService.Cancel;
end;

{ TfrmPromptCMD }

constructor TfrmPromptCMD.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
  Caption := MNoteUI('Prompt de Comando');
  Position := poScreenCenter;
  Width := 820;
  Height := 480;
  Constraints.MinWidth := 480;
  Constraints.MinHeight := 260;
  Color := RGBToColor(12, 12, 12);
  OnClose := @FormCloseHandler;

  FHistory := TStringList.Create;
  FHistoryIndex := -1;
  FWorkingDir := GetCurrentDir;
  FIsRunning := False;

  FConsole := TMemo.Create(Self);
  FConsole.Parent := Self;
  FConsole.Align := alClient;
  FConsole.BorderStyle := bsNone;
  FConsole.Color := RGBToColor(12, 12, 12);
  FConsole.Font.Name := 'Consolas';
  FConsole.Font.Size := 11;
  FConsole.Font.Color := RGBToColor(204, 204, 204);
  FConsole.ScrollBars := ssVertical;
  FConsole.WordWrap := True;
  FConsole.WantReturns := True;
  FConsole.OnKeyDown := @ConsoleKeyDown;
  FConsole.OnKeyPress := @ConsoleKeyPress;

  FConsole.Lines.Add('Microsoft Windows [MNote2 Prompt de Comando]');
  FConsole.Lines.Add('(c) Todos os direitos reservados.');
  WritePrompt(True);
end;

destructor TfrmPromptCMD.Destroy;
begin
  if FThread <> nil then
  begin
    FThread.CancelExecution;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
  FHistory.Free;
  inherited Destroy;
end;

procedure TfrmPromptCMD.MoveCaretToEnd;
begin
  FConsole.SelStart := Length(FConsole.Text);
  FConsole.SelLength := 0;
end;

procedure TfrmPromptCMD.WritePrompt(ANewLineFirst: Boolean);
var
  PromptStr: string;
begin
  PromptStr := FWorkingDir + '>';
  if FConsole.HandleAllocated then
  begin
    MoveCaretToEnd;
    if ANewLineFirst then
    begin
      if (Length(FConsole.Text) > 0) and
         not (FConsole.Text[Length(FConsole.Text)] in [#10, #13]) then
        FConsole.SelText := LineEnding + LineEnding + PromptStr
      else
        FConsole.SelText := LineEnding + PromptStr;
    end
    else
      FConsole.SelText := PromptStr;
  end
  else
  begin
    if ANewLineFirst and (Length(FConsole.Text) > 0) then
      FConsole.Text := FConsole.Text + LineEnding + PromptStr
    else
      FConsole.Text := FConsole.Text + PromptStr;
  end;

  MoveCaretToEnd;
  FPromptStartPos := Length(FConsole.Text);
end;

function TfrmPromptCMD.CurrentCommandText: string;
var
  FullText: string;
begin
  FullText := FConsole.Text;
  if FPromptStartPos < Length(FullText) then
    Result := Copy(FullText, FPromptStartPos + 1, Length(FullText) - FPromptStartPos)
  else
    Result := '';
  Result := StringReplace(Result, #13, '', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '', [rfReplaceAll]);
end;

procedure TfrmPromptCMD.ReplaceCurrentCommand(const ACmd: string);
begin
  FConsole.SelStart := FPromptStartPos;
  FConsole.SelLength := Length(FConsole.Text) - FPromptStartPos;
  FConsole.SelText := ACmd;
  MoveCaretToEnd;
end;

procedure TfrmPromptCMD.SetWorkingDirectory(const ADir: string);
var
  CleanDir: string;
begin
  CleanDir := ExcludeTrailingPathDelimiter(Trim(ADir));
  if (CleanDir <> '') and DirectoryExists(CleanDir) then
  begin
    if not SameText(FWorkingDir, ExpandFileName(CleanDir)) then
    begin
      FWorkingDir := ExpandFileName(CleanDir);
      if not FIsRunning then
        WritePrompt(True);
    end;
  end;
end;

procedure TfrmPromptCMD.AppendConsoleText(const AText: string);
begin
  MoveCaretToEnd;
  FConsole.SelText := AText;
  MoveCaretToEnd;
end;

procedure TfrmPromptCMD.ReleaseFinishedThread;
begin
  if (FThread <> nil) and FThread.Finished then
  begin
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

function TfrmPromptCMD.TryHandleBuiltin(const ACmd: string): Boolean;
var
  TrimCmd, LowerCmd, TargetDir, Candidate: string;
begin
  Result := False;
  TrimCmd := Trim(ACmd);
  LowerCmd := LowerCase(TrimCmd);

  if (LowerCmd = 'cls') or (LowerCmd = 'clear') then
  begin
    FConsole.Clear;
    WritePrompt(False);
    Exit(True);
  end;

  if LowerCmd = 'exit' then
  begin
    Close;
    Exit(True);
  end;

  // Troca de unidade (ex: D: ou C:)
  if (Length(TrimCmd) = 2) and (TrimCmd[1] in ['A'..'Z', 'a'..'z']) and (TrimCmd[2] = ':') then
  begin
    Candidate := UpperCase(TrimCmd) + PathDelim;
    if DirectoryExists(Candidate) then
    begin
      FWorkingDir := ExcludeTrailingPathDelimiter(Candidate);
      WritePrompt(True);
    end
    else
    begin
      AppendConsoleText(LineEnding + 'O sistema não pode encontrar a unidade especificada.');
      WritePrompt(True);
    end;
    Exit(True);
  end;

  // Comando cd
  if (LowerCmd = 'cd') then
  begin
    AppendConsoleText(LineEnding + FWorkingDir);
    WritePrompt(True);
    Exit(True);
  end;

  if (Copy(LowerCmd, 1, 3) = 'cd ') or (Copy(LowerCmd, 1, 5) = 'cd /d') or (Copy(LowerCmd, 1, 3) = 'cd\') then
  begin
    if Copy(LowerCmd, 1, 5) = 'cd /d' then
      TargetDir := Trim(Copy(TrimCmd, 6, Length(TrimCmd)))
    else if Copy(LowerCmd, 1, 3) = 'cd\' then
      TargetDir := Copy(TrimCmd, 3, Length(TrimCmd))
    else
      TargetDir := Trim(Copy(TrimCmd, 4, Length(TrimCmd)));

    if (Length(TargetDir) >= 2) and (TargetDir[1] = '"') and (TargetDir[Length(TargetDir)] = '"') then
      TargetDir := Copy(TargetDir, 2, Length(TargetDir) - 2);

    if TargetDir = '' then
    begin
      AppendConsoleText(LineEnding + FWorkingDir);
      WritePrompt(True);
      Exit(True);
    end;

    if (Length(TargetDir) >= 2) and ((TargetDir[2] = ':') or (TargetDir[1] = '\') or (TargetDir[1] = '/')) then
      Candidate := TargetDir
    else
      Candidate := IncludeTrailingPathDelimiter(FWorkingDir) + TargetDir;

    if DirectoryExists(Candidate) then
      FWorkingDir := ExcludeTrailingPathDelimiter(ExpandFileName(Candidate))
    else
      AppendConsoleText(LineEnding + 'O sistema não pode encontrar o caminho especificado.');

    WritePrompt(True);
    Exit(True);
  end;
end;

procedure TfrmPromptCMD.RunCommand(const ACmd: string);
var
  TrimCmd: string;
begin
  TrimCmd := Trim(ACmd);
  if TrimCmd = '' then
  begin
    WritePrompt(True);
    Exit;
  end;

  if (FHistory.Count = 0) or (FHistory[FHistory.Count - 1] <> TrimCmd) then
    FHistory.Add(TrimCmd);
  FHistoryIndex := FHistory.Count;

  if TryHandleBuiltin(TrimCmd) then Exit;

  ReleaseFinishedThread;
  if FThread <> nil then Exit;

  AppendConsoleText(LineEnding);
  FIsRunning := True;
  FConsole.ReadOnly := True;
  FThread := TCMDPromptThread.Create(Self, TrimCmd, FWorkingDir);
  FThread.Start;
end;

procedure TfrmPromptCMD.CommandCompleted(ASuccess: Boolean; const AError: string);
begin
  FIsRunning := False;
  FConsole.ReadOnly := False;
  if (not ASuccess) and (Trim(AError) <> '') then
    AppendConsoleText(LineEnding + AError);
  WritePrompt(True);
end;

procedure TfrmPromptCMD.ConsoleKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Cmd: string;
begin
  if (ssCtrl in Shift) and (Key = Ord('C')) then
  begin
    if FIsRunning and (FThread <> nil) then
    begin
      FThread.CancelExecution;
      AppendConsoleText(LineEnding + '^C');
      Key := 0;
    end;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('L')) then
  begin
    if not FIsRunning then
    begin
      FConsole.Clear;
      WritePrompt(False);
    end;
    Key := 0;
    Exit;
  end;

  if FIsRunning then
  begin
    Key := 0;
    Exit;
  end;

  if Key = VK_RETURN then
  begin
    Key := 0;
    Cmd := CurrentCommandText;
    RunCommand(Cmd);
    Exit;
  end;

  if Key = VK_HOME then
  begin
    Key := 0;
    FConsole.SelStart := FPromptStartPos;
    FConsole.SelLength := 0;
    Exit;
  end;

  if Key = VK_BACK then
  begin
    if (FConsole.SelStart <= FPromptStartPos) and (FConsole.SelLength = 0) then
      Key := 0
    else if FConsole.SelStart < FPromptStartPos then
      Key := 0;
    Exit;
  end;

  if Key = VK_LEFT then
  begin
    if FConsole.SelStart <= FPromptStartPos then
      Key := 0;
    Exit;
  end;

  if Key = VK_UP then
  begin
    Key := 0;
    if FHistory.Count > 0 then
    begin
      if FHistoryIndex > 0 then Dec(FHistoryIndex) else FHistoryIndex := 0;
      ReplaceCurrentCommand(FHistory[FHistoryIndex]);
    end;
    Exit;
  end;

  if Key = VK_DOWN then
  begin
    Key := 0;
    if FHistory.Count > 0 then
    begin
      if FHistoryIndex < FHistory.Count - 1 then
      begin
        Inc(FHistoryIndex);
        ReplaceCurrentCommand(FHistory[FHistoryIndex]);
      end
      else
      begin
        FHistoryIndex := FHistory.Count;
        ReplaceCurrentCommand('');
      end;
    end;
    Exit;
  end;
end;

procedure TfrmPromptCMD.ConsoleKeyPress(Sender: TObject; var Key: char);
begin
  if FIsRunning then
  begin
    Key := #0;
    Exit;
  end;

  if Key = #13 then
  begin
    Key := #0;
    Exit;
  end;

  if Ord(Key) >= 32 then
  begin
    if FConsole.SelStart < FPromptStartPos then
      MoveCaretToEnd;
  end;
end;

procedure TfrmPromptCMD.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  if FThread <> nil then
    FThread.CancelExecution;
  CloseAction := caFree;
  if GPromptCMDWindow = Self then
    GPromptCMDWindow := nil;
end;

end.
