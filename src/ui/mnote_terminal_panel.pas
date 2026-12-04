unit mnote_terminal_panel;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, Graphics, LCLType,
  mnote_process_service;

type
  TMNoteTerminalPanel = class;

  { TMNoteTerminalThread }

  TMNoteTerminalThread = class(TThread)
  private
    FOwnerPanel: TMNoteTerminalPanel;
    FService: TMNoteProcessService;
    FCommand: string;
    FWorkingDirectory: string;
    FChunk: string;
    FChunkIsStdErr: Boolean;
    FSuccess: Boolean;
    FError: string;
    procedure ProcessOutput(Sender: TObject; const AText: string;
      AIsStdErr: Boolean);
    procedure DeliverOutput;
    procedure DeliverComplete;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwnerPanel: TMNoteTerminalPanel; const ACommand,
      AWorkingDirectory: string);
    destructor Destroy; override;
    procedure CancelExecution;
  end;

  { TMNoteTerminalPanel }

  TMNoteTerminalPanel = class(TComponent)
  private
    FThread: TMNoteTerminalThread;
    FConsole: TMemo;
    FWorkingDirectory: string;
    FPromptStartPos: Integer;
    FHistory: TStringList;
    FHistoryIndex: Integer;
    FIsRunning: Boolean;

    procedure MoveCaretToEnd;
    procedure WritePrompt(ANewLineFirst: Boolean = True);
    function CurrentCommandText: string;
    procedure ReplaceCurrentCommand(const ACmd: string);
    function TryHandleBuiltin(const ACmd: string): Boolean;
    procedure ConsoleKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ConsoleKeyPress(Sender: TObject; var Key: char);
    procedure AppendOutput(const AText: string; AIsStdErr: Boolean);
    procedure ExecutionCompleted(ASuccess: Boolean; const AError: string);
    procedure ReleaseFinishedThread;
  public
    destructor Destroy; override;
    procedure Initialize(AParent: TWinControl; const AWorkingDirectory: string);
    procedure SetWorkingDirectory(const AWorkingDirectory: string);
    procedure ExecuteCommand(const ACommand: string);
    procedure Cancel;
  end;

implementation

constructor TMNoteTerminalThread.Create(AOwnerPanel: TMNoteTerminalPanel;
  const ACommand, AWorkingDirectory: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FOwnerPanel := AOwnerPanel;
  FCommand := ACommand;
  FWorkingDirectory := AWorkingDirectory;
  FService := TMNoteProcessService.Create;
  FService.OnOutput := @ProcessOutput;
end;

destructor TMNoteTerminalThread.Destroy;
begin
  FService.OnOutput := nil;
  FService.Free;
  inherited Destroy;
end;

procedure TMNoteTerminalThread.ProcessOutput(Sender: TObject;
  const AText: string; AIsStdErr: Boolean);
begin
  FChunk := AText;
  FChunkIsStdErr := AIsStdErr;
  Synchronize(@DeliverOutput);
end;

procedure TMNoteTerminalThread.DeliverOutput;
begin
  if FOwnerPanel <> nil then
    FOwnerPanel.AppendOutput(FChunk, FChunkIsStdErr);
end;

procedure TMNoteTerminalThread.DeliverComplete;
begin
  if FOwnerPanel <> nil then
    FOwnerPanel.ExecutionCompleted(FSuccess, FError);
end;

procedure TMNoteTerminalThread.Execute;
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
    FSuccess := FService.Execute(ExecutableName, Arguments,
      FWorkingDirectory, 0);
    FError := FService.LastError;
  finally
    Arguments.Free;
  end;
  Synchronize(@DeliverComplete);
end;

procedure TMNoteTerminalThread.CancelExecution;
begin
  FService.Cancel;
end;

destructor TMNoteTerminalPanel.Destroy;
begin
  Cancel;
  if FThread <> nil then
  begin
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
  FHistory.Free;
  inherited Destroy;
end;

procedure TMNoteTerminalPanel.MoveCaretToEnd;
begin
  if FConsole = nil then Exit;
  FConsole.SelStart := Length(FConsole.Text);
  FConsole.SelLength := 0;
end;

procedure TMNoteTerminalPanel.WritePrompt(ANewLineFirst: Boolean);
var
  PromptStr, DirShown, CurText: string;
begin
  if FConsole = nil then Exit;
  if FWorkingDirectory <> '' then
    DirShown := FWorkingDirectory
  else
    DirShown := GetCurrentDir;
  PromptStr := DirShown + '>';

  CurText := FConsole.Text;
  if ANewLineFirst and (Length(CurText) > 0) then
  begin
    if not (CurText[Length(CurText)] in [#10, #13]) then
      CurText := CurText + LineEnding + LineEnding + PromptStr
    else
      CurText := CurText + LineEnding + PromptStr;
  end
  else
    CurText := CurText + PromptStr;

  if FConsole.HandleAllocated then
  begin
    MoveCaretToEnd;
    if ANewLineFirst and (Length(FConsole.Text) > 0) then
    begin
      if not (FConsole.Text[Length(FConsole.Text)] in [#10, #13]) then
        FConsole.SelText := LineEnding + LineEnding + PromptStr
      else
        FConsole.SelText := LineEnding + PromptStr;
    end
    else
      FConsole.SelText := PromptStr;
  end
  else
    FConsole.Text := CurText;

  MoveCaretToEnd;
  FPromptStartPos := Length(FConsole.Text);
end;

procedure TMNoteTerminalPanel.Initialize(AParent: TWinControl;
  const AWorkingDirectory: string);
begin
  FHistory := TStringList.Create;
  FHistoryIndex := -1;
  FIsRunning := False;

  if (Trim(AWorkingDirectory) <> '') and DirectoryExists(AWorkingDirectory) then
    FWorkingDirectory := ExcludeTrailingPathDelimiter(ExpandFileName(AWorkingDirectory))
  else
    FWorkingDirectory := ExcludeTrailingPathDelimiter(GetCurrentDir);

  FConsole := TMemo.Create(Self);
  FConsole.Parent := AParent;
  FConsole.Align := alClient;
  FConsole.BorderStyle := bsNone;
  FConsole.ParentColor := False;
  FConsole.ParentFont := False;
  FConsole.Color := RGBToColor(12, 12, 12);
  FConsole.Font.Name := 'Consolas';
  FConsole.Font.Size := 10;
  FConsole.Font.Color := RGBToColor(204, 204, 204);
  FConsole.ScrollBars := ssVertical;
  FConsole.WordWrap := True;
  FConsole.WantReturns := True;
  FConsole.OnKeyDown := @ConsoleKeyDown;
  FConsole.OnKeyPress := @ConsoleKeyPress;

  FConsole.Text :=
    'Microsoft Windows [MNote2 Prompt de Comando]' + LineEnding +
    '(c) Todos os direitos reservados.' + LineEnding;
  WritePrompt(True);
end;

procedure TMNoteTerminalPanel.SetWorkingDirectory(
  const AWorkingDirectory: string);
var
  CleanDir: string;
begin
  CleanDir := ExcludeTrailingPathDelimiter(Trim(AWorkingDirectory));
  if (CleanDir <> '') and DirectoryExists(CleanDir) then
    CleanDir := ExpandFileName(CleanDir)
  else
    CleanDir := ExcludeTrailingPathDelimiter(GetCurrentDir);

  if not SameText(FWorkingDirectory, CleanDir) then
  begin
    FWorkingDirectory := CleanDir;
    if (FConsole <> nil) and (not FIsRunning) then
      WritePrompt(True);
  end;
end;

procedure TMNoteTerminalPanel.ReleaseFinishedThread;
begin
  if (FThread <> nil) and FThread.Finished then
  begin
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

function TMNoteTerminalPanel.CurrentCommandText: string;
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

procedure TMNoteTerminalPanel.ReplaceCurrentCommand(const ACmd: string);
begin
  FConsole.SelStart := FPromptStartPos;
  FConsole.SelLength := Length(FConsole.Text) - FPromptStartPos;
  FConsole.SelText := ACmd;
  MoveCaretToEnd;
end;

function TMNoteTerminalPanel.TryHandleBuiltin(const ACmd: string): Boolean;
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

  if (Length(TrimCmd) = 2) and (TrimCmd[1] in ['A'..'Z', 'a'..'z']) and (TrimCmd[2] = ':') then
  begin
    Candidate := UpperCase(TrimCmd) + PathDelim;
    if DirectoryExists(Candidate) then
      FWorkingDirectory := ExcludeTrailingPathDelimiter(Candidate)
    else
      AppendOutput(LineEnding + 'O sistema não pode encontrar a unidade especificada.', False);
    WritePrompt(True);
    Exit(True);
  end;

  if LowerCmd = 'cd' then
  begin
    AppendOutput(LineEnding + FWorkingDirectory, False);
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
      AppendOutput(LineEnding + FWorkingDirectory, False);
      WritePrompt(True);
      Exit(True);
    end;

    if (Length(TargetDir) >= 2) and ((TargetDir[2] = ':') or (TargetDir[1] = '\') or (TargetDir[1] = '/')) then
      Candidate := TargetDir
    else
      Candidate := IncludeTrailingPathDelimiter(FWorkingDirectory) + TargetDir;

    if DirectoryExists(Candidate) then
      FWorkingDirectory := ExcludeTrailingPathDelimiter(ExpandFileName(Candidate))
    else
      AppendOutput(LineEnding + 'O sistema não pode encontrar o caminho especificado.', False);

    WritePrompt(True);
    Exit(True);
  end;
end;

procedure TMNoteTerminalPanel.ExecuteCommand(const ACommand: string);
var
  TrimCmd: string;
begin
  TrimCmd := Trim(ACommand);
  if TrimCmd = '' then
  begin
    WritePrompt(True);
    Exit;
  end;

  if (FHistory <> nil) and ((FHistory.Count = 0) or (FHistory[FHistory.Count - 1] <> TrimCmd)) then
  begin
    FHistory.Add(TrimCmd);
    FHistoryIndex := FHistory.Count;
  end;

  if TryHandleBuiltin(TrimCmd) then Exit;

  ReleaseFinishedThread;
  if FThread <> nil then Exit;

  AppendOutput(LineEnding, False);
  FIsRunning := True;
  FConsole.ReadOnly := True;
  FThread := TMNoteTerminalThread.Create(Self, TrimCmd, FWorkingDirectory);
  FThread.Start;
end;

procedure TMNoteTerminalPanel.ConsoleKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Cmd: string;
begin
  if (ssCtrl in Shift) and (Key = Ord('C')) then
  begin
    if FIsRunning then
    begin
      Cancel;
      AppendOutput(LineEnding + '^C', False);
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
    ExecuteCommand(Cmd);
    Exit;
  end;

  if Key = VK_HOME then
  begin
    Key := 0;
    FConsole.SelStart := FPromptStartPos;
    FConsole.SelLength := 0;
    Exit;
  end;

  if (Key = VK_BACK) or (Key = VK_LEFT) then
  begin
    if FConsole.SelStart <= FPromptStartPos then
      Key := 0;
    Exit;
  end;

  if Key = VK_UP then
  begin
    Key := 0;
    if (FHistory <> nil) and (FHistory.Count > 0) then
    begin
      if FHistoryIndex > 0 then Dec(FHistoryIndex) else FHistoryIndex := 0;
      ReplaceCurrentCommand(FHistory[FHistoryIndex]);
    end;
    Exit;
  end;

  if Key = VK_DOWN then
  begin
    Key := 0;
    if (FHistory <> nil) and (FHistory.Count > 0) then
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

procedure TMNoteTerminalPanel.ConsoleKeyPress(Sender: TObject; var Key: char);
begin
  if FIsRunning or (Key = #13) then
  begin
    Key := #0;
    Exit;
  end;
  if (Ord(Key) >= 32) and (FConsole.SelStart < FPromptStartPos) then
    MoveCaretToEnd;
end;

procedure TMNoteTerminalPanel.AppendOutput(const AText: string;
  AIsStdErr: Boolean);
begin
  if FConsole = nil then Exit;
  MoveCaretToEnd;
  FConsole.SelText := AText;
  MoveCaretToEnd;
end;

procedure TMNoteTerminalPanel.ExecutionCompleted(ASuccess: Boolean;
  const AError: string);
begin
  FIsRunning := False;
  if FConsole <> nil then FConsole.ReadOnly := False;
  if (not ASuccess) and (Trim(AError) <> '') then
    AppendOutput(LineEnding + AError, True);
  WritePrompt(True);
end;

procedure TMNoteTerminalPanel.Cancel;
begin
  if FThread <> nil then FThread.CancelExecution;
end;

end.
