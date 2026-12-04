unit mnote_python_debug_window;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  mnote_python_debugger;

type
  { TfrmPythonDebug }

  TfrmPythonDebug = class(TForm)
  private
    FDebugger: TMNotePythonDebugger;
    FTimer: TTimer;
    FLblLocation: TLabel;
    FEdBpLine: TEdit;
    FEdCmd: TEdit;
    FMeOutput: TMemo;
    FOnEditorLocation: TMNotePyDebugLocationEvent;

    procedure AppendOutput(const AText: string);
    procedure DebuggerOutput(Sender: TObject; const AText: string);
    procedure DebuggerLocationChanged(Sender: TObject; const AFileName: string; ALine: Integer);
    procedure DebuggerFinished(Sender: TObject; AExitCode: Integer);
    procedure TimerTick(Sender: TObject);

    procedure BtnContinueClick(Sender: TObject);
    procedure BtnStepOverClick(Sender: TObject);
    procedure BtnStepIntoClick(Sender: TObject);
    procedure BtnStepOutClick(Sender: TObject);
    procedure BtnLocalsClick(Sender: TObject);
    procedure BtnStackClick(Sender: TObject);
    procedure BtnStopClick(Sender: TObject);
    procedure BtnAddBpClick(Sender: TObject);
    procedure BtnClearBpClick(Sender: TObject);
    procedure BtnSendCmdClick(Sender: TObject);
    procedure EdCmdKeyPress(Sender: TObject; var Key: Char);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function StartSession(const APythonExe, AScriptPath: string; AInitialLine: Integer = 1): Boolean;
    property OnEditorLocation: TMNotePyDebugLocationEvent read FOnEditorLocation write FOnEditorLocation;
  end;

function ShowPythonDebugger(AOwner: TComponent; const APythonExe, AScriptPath: string;
  AInitialLine: Integer = 1; AOnLocation: TMNotePyDebugLocationEvent = nil): TfrmPythonDebug;

implementation

uses
  mnote_visual_identity, mnote_i18n;

var
  GPythonDebugWindow: TfrmPythonDebug = nil;

function ShowPythonDebugger(AOwner: TComponent; const APythonExe, AScriptPath: string;
  AInitialLine: Integer; AOnLocation: TMNotePyDebugLocationEvent): TfrmPythonDebug;
begin
  if GPythonDebugWindow = nil then
    GPythonDebugWindow := TfrmPythonDebug.Create(AOwner);
  GPythonDebugWindow.OnEditorLocation := AOnLocation;
  if GPythonDebugWindow.WindowState = wsMinimized then
    GPythonDebugWindow.WindowState := wsNormal;
  GPythonDebugWindow.Show;
  GPythonDebugWindow.BringToFront;
  GPythonDebugWindow.StartSession(APythonExe, AScriptPath, AInitialLine);
  Result := GPythonDebugWindow;
end;

{ TfrmPythonDebug }

constructor TfrmPythonDebug.Create(AOwner: TComponent);
var
  ToolPanel, BpPanel, CmdPanel: TPanel;
  Lbl: TLabel;
  Btn: TButton;
  X: Integer;

  function AddBtn(AParent: TWinControl; const ACaption: string; AWidth: Integer;
    AOnClick: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACaption;
    Result.SetBounds(X, 6, AWidth, 28);
    Result.OnClick := AOnClick;
    Inc(X, AWidth + 6);
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := MNoteTr('python_debug_title');
  Position := poScreenCenter;
  Width := 780;
  Height := 520;
  Constraints.MinWidth := 620;
  Constraints.MinHeight := 360;
  OnClose := @FormCloseHandler;

  FDebugger := TMNotePythonDebugger.Create(Self);
  FDebugger.OnOutput := @DebuggerOutput;
  FDebugger.OnLocationChanged := @DebuggerLocationChanged;
  FDebugger.OnFinished := @DebuggerFinished;

  ToolPanel := TPanel.Create(Self);
  ToolPanel.Parent := Self;
  ToolPanel.Align := alTop;
  ToolPanel.Height := 40;
  ToolPanel.BevelOuter := bvNone;

  X := 8;
  AddBtn(ToolPanel, MNoteUI('Continuar (c)'), 105, @BtnContinueClick);
  AddBtn(ToolPanel, MNoteUI('Step Over (n)'), 105, @BtnStepOverClick);
  AddBtn(ToolPanel, MNoteUI('Step Into (s)'), 100, @BtnStepIntoClick);
  AddBtn(ToolPanel, MNoteUI('Step Out (r)'), 95, @BtnStepOutClick);
  AddBtn(ToolPanel, MNoteUI('Locais'), 70, @BtnLocalsClick);
  AddBtn(ToolPanel, MNoteUI('Pilha'), 70, @BtnStackClick);
  AddBtn(ToolPanel, MNoteUI('Parar'), 70, @BtnStopClick);

  BpPanel := TPanel.Create(Self);
  BpPanel.Parent := Self;
  BpPanel.Align := alTop;
  BpPanel.Top := 42;
  BpPanel.Height := 36;
  BpPanel.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := BpPanel;
  Lbl.Caption := MNoteUI('Linha BP:');
  Lbl.SetBounds(10, 10, 56, 16);

  FEdBpLine := TEdit.Create(Self);
  FEdBpLine.Parent := BpPanel;
  FEdBpLine.SetBounds(70, 6, 60, 24);
  FEdBpLine.Text := '1';

  Btn := TButton.Create(Self);
  Btn.Parent := BpPanel;
  Btn.Caption := MNoteUI('Add BP');
  Btn.SetBounds(136, 5, 72, 26);
  Btn.OnClick := @BtnAddBpClick;

  Btn := TButton.Create(Self);
  Btn.Parent := BpPanel;
  Btn.Caption := MNoteUI('Limpar BP');
  Btn.SetBounds(214, 5, 82, 26);
  Btn.OnClick := @BtnClearBpClick;

  FLblLocation := TLabel.Create(Self);
  FLblLocation.Parent := BpPanel;
  FLblLocation.Caption := MNoteUI('Aguardando inicio...');
  FLblLocation.SetBounds(310, 10, 450, 16);

  FMeOutput := TMemo.Create(Self);
  FMeOutput.Parent := Self;
  FMeOutput.Align := alClient;
  FMeOutput.ReadOnly := True;
  FMeOutput.ScrollBars := ssBoth;
  FMeOutput.Font.Name := 'Consolas';
  FMeOutput.Font.Size := 10;

  CmdPanel := TPanel.Create(Self);
  CmdPanel.Parent := Self;
  CmdPanel.Align := alBottom;
  CmdPanel.Height := 40;
  CmdPanel.BevelOuter := bvNone;

  FEdCmd := TEdit.Create(Self);
  FEdCmd.Parent := CmdPanel;
  FEdCmd.SetBounds(8, 8, 660, 24);
  FEdCmd.Anchors := [akLeft, akTop, akRight];
  FEdCmd.TextHint := MNoteUI('Comando pdb (ex: p minha_var, l, w, pp locals())');
  FEdCmd.OnKeyPress := @EdCmdKeyPress;

  Btn := TButton.Create(Self);
  Btn.Parent := CmdPanel;
  Btn.Caption := MNoteUI('Enviar');
  Btn.SetBounds(676, 7, 92, 26);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @BtnSendCmdClick;

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 60;
  FTimer.OnTimer := @TimerTick;
  FTimer.Enabled := False;

  MNoteApplyVisualIdentity(Self);
end;

destructor TfrmPythonDebug.Destroy;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  if FDebugger <> nil then
    FDebugger.Stop;
  inherited Destroy;
end;

function TfrmPythonDebug.StartSession(const APythonExe, AScriptPath: string;
  AInitialLine: Integer): Boolean;
begin
  FMeOutput.Lines.Clear;
  FEdBpLine.Text := IntToStr(AInitialLine);
  AppendOutput('>>> ' + MNoteUI('Iniciando depuração: ') + APythonExe + ' -u -m pdb "' + AScriptPath + '"' + LineEnding);
  Result := FDebugger.Start(APythonExe, AScriptPath);
  if Result then
  begin
    if AInitialLine > 1 then FDebugger.AddBreakpoint(AInitialLine);
    FTimer.Enabled := True;
    FLblLocation.Caption := MNoteUI('Em execução: ') + ExtractFileName(AScriptPath);
  end
  else
  begin
    AppendOutput('[ERRO] ' + FDebugger.LastError + LineEnding);
    FLblLocation.Caption := MNoteUI('Erro ao iniciar');
  end;
end;

procedure TfrmPythonDebug.AppendOutput(const AText: string);
begin
  FMeOutput.Lines.BeginUpdate;
  try
    FMeOutput.Text := FMeOutput.Text + AText;
    FMeOutput.SelStart := Length(FMeOutput.Text);
  finally
    FMeOutput.Lines.EndUpdate;
  end;
end;

procedure TfrmPythonDebug.DebuggerOutput(Sender: TObject; const AText: string);
begin
  AppendOutput(AText);
end;

procedure TfrmPythonDebug.DebuggerLocationChanged(Sender: TObject;
  const AFileName: string; ALine: Integer);
begin
  FLblLocation.Caption := Format(MNoteUI('Linha %d — %s'), [ALine, ExtractFileName(AFileName)]);
  FEdBpLine.Text := IntToStr(ALine);
  if Assigned(FOnEditorLocation) then
    FOnEditorLocation(Self, AFileName, ALine);
end;

procedure TfrmPythonDebug.DebuggerFinished(Sender: TObject; AExitCode: Integer);
begin
  FTimer.Enabled := False;
  AppendOutput(LineEnding + '>>> ' + Format(MNoteUI('Sessão de depuração encerrada (código %d).'), [AExitCode]) + LineEnding);
  FLblLocation.Caption := Format(MNoteUI('Encerrado (código %d)'), [AExitCode]);
end;

procedure TfrmPythonDebug.TimerTick(Sender: TObject);
begin
  FDebugger.Poll;
end;

procedure TfrmPythonDebug.BtnContinueClick(Sender: TObject);
begin
  FDebugger.ContinueRun;
end;

procedure TfrmPythonDebug.BtnStepOverClick(Sender: TObject);
begin
  FDebugger.StepOver;
end;

procedure TfrmPythonDebug.BtnStepIntoClick(Sender: TObject);
begin
  FDebugger.StepInto;
end;

procedure TfrmPythonDebug.BtnStepOutClick(Sender: TObject);
begin
  FDebugger.StepOut;
end;

procedure TfrmPythonDebug.BtnLocalsClick(Sender: TObject);
begin
  FDebugger.ShowLocals;
end;

procedure TfrmPythonDebug.BtnStackClick(Sender: TObject);
begin
  FDebugger.ShowStack;
end;

procedure TfrmPythonDebug.BtnStopClick(Sender: TObject);
begin
  FDebugger.Stop;
  FTimer.Enabled := False;
  FLblLocation.Caption := MNoteUI('Interrompido pelo usuário');
end;

procedure TfrmPythonDebug.BtnAddBpClick(Sender: TObject);
begin
  FDebugger.AddBreakpoint(StrToIntDef(Trim(FEdBpLine.Text), 0));
end;

procedure TfrmPythonDebug.BtnClearBpClick(Sender: TObject);
begin
  FDebugger.ClearBreakpoint(StrToIntDef(Trim(FEdBpLine.Text), 0));
end;

procedure TfrmPythonDebug.BtnSendCmdClick(Sender: TObject);
var
  Cmd: string;
begin
  Cmd := Trim(FEdCmd.Text);
  if Cmd = '' then
    Exit;
  AppendOutput('(pdb) ' + Cmd + LineEnding);
  FDebugger.SendCommand(Cmd);
  FEdCmd.Clear;
end;

procedure TfrmPythonDebug.EdCmdKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    BtnSendCmdClick(Sender);
  end;
end;

procedure TfrmPythonDebug.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  FTimer.Enabled := False;
  FDebugger.Stop;
  CloseAction := caFree;
  if GPythonDebugWindow = Self then
    GPythonDebugWindow := nil;
end;

end.
