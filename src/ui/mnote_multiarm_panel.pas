unit mnote_multiarm_panel;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  ComCtrls, mnote_multiarm_client;

type
  TMNoteMultiArmGetProgramEvent = procedure(Sender: TObject;
    out AFileName, ASource: string) of object;
  TMNoteMultiArmEditorLocationEvent = procedure(Sender: TObject;
    const AFileName: string; ALine: Integer) of object;
  TMNoteMultiArmProblemsEvent = procedure(Sender: TObject;
    AClient: TMNoteMultiArmClient) of object;

  { TfrmMultiArmPanel }

  TfrmMultiArmPanel = class(TForm)
  private
    FClient: TMNoteMultiArmClient;
    FTimer: TTimer;
    FTargetPanel: TPanel;
    FLblTarget: TLabel;
    FLblRobot: TLabel;
    FLblState: TLabel;
    FBtnConnect: TButton;
    FBtnCheck: TButton;
    FBtnSimulate: TButton;
    FBtnRun: TButton;
    FBtnStep: TButton;
    FBtnPause: TButton;
    FBtnStop: TButton;
    FBtnOpenMultiArm: TButton;
    FEdBpLine: TEdit;
    FBtnAddBp: TButton;
    FBtnClearBp: TButton;
    FLblBps: TLabel;
    FBtnVars: TButton;
    FVarsList: TListView;
    FMeLog: TMemo;
    FBreakpoints: array of Integer;
    FActiveFileName: string;
    FAwaitingApproval: Boolean;

    FOnGetProgram: TMNoteMultiArmGetProgramEvent;
    FOnEditorLocation: TMNoteMultiArmEditorLocationEvent;
    FOnProblemsUpdated: TMNoteMultiArmProblemsEvent;
    FOnNamesUpdated: TNotifyEvent;
    FOnOpenMultiArm: TNotifyEvent;

    function TranslateStateName(const AState: string): string;
    procedure AppendLog(const AText: string);
    procedure UpdateTargetBanner;
    procedure UpdateControls;
    procedure SyncBreakpoints;
    function FetchProgram(out AFileName, ASource: string): Boolean;
    function BreakpointsArray: TMNoteMultiArmIntArray;

    procedure TimerTick(Sender: TObject);
    procedure ClientConnectionChanged(Sender: TObject);
    procedure ClientStateChanged(Sender: TObject; const AState: string;
      ALine: Integer; const AMessage: string);
    procedure ClientLineChanged(Sender: TObject; ALine: Integer);
    procedure ClientRobotChanged(Sender: TObject);
    procedure ClientLog(Sender: TObject; const AText: string);
    procedure ClientError(Sender: TObject; const AMessage: string;
      ALine, AColumn: Integer; const AFileName: string);
    procedure ClientCheckFinished(Sender: TObject; AOk: Boolean; AErrors: Integer);
    procedure ClientVariablesReceived(Sender: TObject);
    procedure ClientNamesReceived(Sender: TObject);
    procedure ClientBreakpointsChanged(Sender: TObject);

    procedure BtnConnectClick(Sender: TObject);
    procedure BtnCheckClick(Sender: TObject);
    procedure BtnSimulateClick(Sender: TObject);
    procedure BtnRunClick(Sender: TObject);
    procedure BtnStepClick(Sender: TObject);
    procedure BtnPauseClick(Sender: TObject);
    procedure BtnStopClick(Sender: TObject);
    procedure BtnOpenMultiArmClick(Sender: TObject);
    procedure BtnAddBpClick(Sender: TObject);
    procedure BtnClearBpClick(Sender: TObject);
    procedure BtnVarsClick(Sender: TObject);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure TriggerConnect;
    procedure TriggerCheck;
    procedure TriggerSimulate;
    procedure TriggerRun;
    procedure TriggerStep;
    procedure TriggerPauseOrContinue;
    procedure TriggerStop;
    procedure AddBreakpointLine(ALine: Integer);
    procedure ClearBreakpoints;
    function TargetBannerText: string;
    function StateBannerText: string;

    property Client: TMNoteMultiArmClient read FClient;
    property BtnConnect: TButton read FBtnConnect;
    property BtnCheck: TButton read FBtnCheck;
    property BtnSimulate: TButton read FBtnSimulate;
    property BtnRun: TButton read FBtnRun;
    property BtnStep: TButton read FBtnStep;
    property BtnPause: TButton read FBtnPause;
    property BtnStop: TButton read FBtnStop;
    property BtnOpenMultiArm: TButton read FBtnOpenMultiArm;
    property VarsList: TListView read FVarsList;
    property MeLog: TMemo read FMeLog;

    property OnGetProgram: TMNoteMultiArmGetProgramEvent read FOnGetProgram write FOnGetProgram;
    property OnEditorLocation: TMNoteMultiArmEditorLocationEvent read FOnEditorLocation write FOnEditorLocation;
    property OnProblemsUpdated: TMNoteMultiArmProblemsEvent read FOnProblemsUpdated write FOnProblemsUpdated;
    property OnNamesUpdated: TNotifyEvent read FOnNamesUpdated write FOnNamesUpdated;
    property OnOpenMultiArm: TNotifyEvent read FOnOpenMultiArm write FOnOpenMultiArm;
  end;

function ShowMultiArmPanel(AOwner: TComponent;
  AOnGetProgram: TMNoteMultiArmGetProgramEvent;
  AOnLocation: TMNoteMultiArmEditorLocationEvent = nil;
  AOnProblems: TMNoteMultiArmProblemsEvent = nil;
  AOnNames: TNotifyEvent = nil;
  AOnOpenMultiArm: TNotifyEvent = nil): TfrmMultiArmPanel;

implementation

uses
  mnote_i18n, mnote_multiarm_completion_provider;

var
  GMultiArmPanel: TfrmMultiArmPanel = nil;

function ShowMultiArmPanel(AOwner: TComponent;
  AOnGetProgram: TMNoteMultiArmGetProgramEvent;
  AOnLocation: TMNoteMultiArmEditorLocationEvent;
  AOnProblems: TMNoteMultiArmProblemsEvent;
  AOnNames: TNotifyEvent;
  AOnOpenMultiArm: TNotifyEvent): TfrmMultiArmPanel;
begin
  if GMultiArmPanel = nil then
    GMultiArmPanel := TfrmMultiArmPanel.Create(AOwner);
  GMultiArmPanel.OnGetProgram := AOnGetProgram;
  GMultiArmPanel.OnEditorLocation := AOnLocation;
  GMultiArmPanel.OnProblemsUpdated := AOnProblems;
  GMultiArmPanel.OnNamesUpdated := AOnNames;
  GMultiArmPanel.OnOpenMultiArm := AOnOpenMultiArm;
  if GMultiArmPanel.WindowState = wsMinimized then
    GMultiArmPanel.WindowState := wsNormal;
  GMultiArmPanel.Show;
  GMultiArmPanel.BringToFront;
  Result := GMultiArmPanel;
end;

{ TfrmMultiArmPanel }

constructor TfrmMultiArmPanel.Create(AOwner: TComponent);
var
  ToolPanel, BpPanel, MainSplit, VarsPanel, LogPanel: TPanel;
  VarsHeader, LogHeader: TPanel;
  Lbl: TLabel;
  Col: TListColumn;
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
  MNoteMultiArmClientTr := @MNoteTr;
  MNoteMultiArmCompletionTr := @MNoteTr;
  Caption := MNoteTr('multiarm_panel_title');
  Position := poScreenCenter;
  Width := 980;
  Height := 580;
  Constraints.MinWidth := 760;
  Constraints.MinHeight := 420;
  OnClose := @FormCloseHandler;

  FClient := TMNoteMultiArmClient.Create(Self);
  FClient.OnConnectionChanged := @ClientConnectionChanged;
  FClient.OnStateChanged := @ClientStateChanged;
  FClient.OnLineChanged := @ClientLineChanged;
  FClient.OnRobotChanged := @ClientRobotChanged;
  FClient.OnLog := @ClientLog;
  FClient.OnError := @ClientError;
  FClient.OnCheckFinished := @ClientCheckFinished;
  FClient.OnVariablesReceived := @ClientVariablesReceived;
  FClient.OnNamesReceived := @ClientNamesReceived;
  FClient.OnBreakpointsChanged := @ClientBreakpointsChanged;

  FTargetPanel := TPanel.Create(Self);
  FTargetPanel.Parent := Self;
  FTargetPanel.Align := alTop;
  FTargetPanel.Height := 48;
  FTargetPanel.BevelOuter := bvNone;
  FTargetPanel.ParentBackground := False;

  FLblTarget := TLabel.Create(Self);
  FLblTarget.Parent := FTargetPanel;
  FLblTarget.SetBounds(12, 6, 460, 20);
  FLblTarget.Font.Style := [fsBold];

  FLblRobot := TLabel.Create(Self);
  FLblRobot.Parent := FTargetPanel;
  FLblRobot.SetBounds(12, 26, 840, 18);

  ToolPanel := TPanel.Create(Self);
  ToolPanel.Parent := Self;
  ToolPanel.Align := alTop;
  ToolPanel.Height := 40;
  ToolPanel.BevelOuter := bvNone;

  X := 8;
  FBtnConnect := AddBtn(ToolPanel, MNoteTr('multiarm_connect'), 95, @BtnConnectClick);
  FBtnCheck := AddBtn(ToolPanel, MNoteTr('multiarm_check'), 85, @BtnCheckClick);
  FBtnSimulate := AddBtn(ToolPanel, MNoteTr('multiarm_simulate'), 85, @BtnSimulateClick);
  FBtnRun := AddBtn(ToolPanel, MNoteTr('multiarm_run'), 155, @BtnRunClick);
  FBtnStep := AddBtn(ToolPanel, MNoteTr('multiarm_step'), 75, @BtnStepClick);
  FBtnPause := AddBtn(ToolPanel, MNoteTr('multiarm_pause'), 90, @BtnPauseClick);
  FBtnStop := AddBtn(ToolPanel, MNoteTr('multiarm_stop'), 85, @BtnStopClick);
  FBtnOpenMultiArm := AddBtn(ToolPanel, MNoteTr('multiarm_open_app'), 135, @BtnOpenMultiArmClick);

  BpPanel := TPanel.Create(Self);
  BpPanel.Parent := Self;
  BpPanel.Align := alTop;
  BpPanel.Height := 34;
  BpPanel.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := BpPanel;
  Lbl.Caption := MNoteTr('multiarm_bp_line');
  Lbl.SetBounds(10, 9, 86, 18);

  FEdBpLine := TEdit.Create(Self);
  FEdBpLine.Parent := BpPanel;
  FEdBpLine.SetBounds(100, 5, 65, 24);
  FEdBpLine.Text := '1';

  FBtnAddBp := TButton.Create(Self);
  FBtnAddBp.Parent := BpPanel;
  FBtnAddBp.Caption := MNoteTr('multiarm_bp_add');
  FBtnAddBp.SetBounds(171, 5, 76, 24);
  FBtnAddBp.OnClick := @BtnAddBpClick;

  FBtnClearBp := TButton.Create(Self);
  FBtnClearBp.Parent := BpPanel;
  FBtnClearBp.Caption := MNoteTr('multiarm_bp_clear');
  FBtnClearBp.SetBounds(253, 5, 70, 24);
  FBtnClearBp.OnClick := @BtnClearBpClick;

  FLblBps := TLabel.Create(Self);
  FLblBps.Parent := BpPanel;
  FLblBps.SetBounds(332, 9, 250, 18);
  FLblBps.Caption := MNoteTr('multiarm_bps_label') + ' ' + MNoteTr('multiarm_bps_none');

  FLblState := TLabel.Create(Self);
  FLblState.Parent := BpPanel;
  FLblState.SetBounds(590, 9, 280, 18);
  FLblState.Caption := MNoteTr('multiarm_state_label') + ' ' + TranslateStateName('parado');

  MainSplit := TPanel.Create(Self);
  MainSplit.Parent := Self;
  MainSplit.Align := alClient;
  MainSplit.BevelOuter := bvNone;

  VarsPanel := TPanel.Create(Self);
  VarsPanel.Parent := MainSplit;
  VarsPanel.Align := alRight;
  VarsPanel.Width := 320;
  VarsPanel.BevelOuter := bvNone;

  VarsHeader := TPanel.Create(Self);
  VarsHeader.Parent := VarsPanel;
  VarsHeader.Align := alTop;
  VarsHeader.Height := 28;
  VarsHeader.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := VarsHeader;
  Lbl.Caption := MNoteTr('multiarm_vars_title');
  Lbl.SetBounds(8, 6, 170, 18);
  Lbl.Font.Style := [fsBold];

  FBtnVars := TButton.Create(Self);
  FBtnVars.Parent := VarsHeader;
  FBtnVars.Caption := MNoteTr('multiarm_refresh');
  FBtnVars.SetBounds(230, 2, 82, 24);
  FBtnVars.OnClick := @BtnVarsClick;

  FVarsList := TListView.Create(Self);
  FVarsList.Parent := VarsPanel;
  FVarsList.Align := alClient;
  FVarsList.ViewStyle := vsReport;
  FVarsList.ReadOnly := True;
  FVarsList.RowSelect := True;
  Col := FVarsList.Columns.Add;
  Col.Caption := MNoteTr('multiarm_col_name');
  Col.Width := 95;
  Col := FVarsList.Columns.Add;
  Col.Caption := MNoteTr('multiarm_col_type');
  Col.Width := 85;
  Col := FVarsList.Columns.Add;
  Col.Caption := MNoteTr('multiarm_col_value');
  Col.Width := 125;

  LogPanel := TPanel.Create(Self);
  LogPanel.Parent := MainSplit;
  LogPanel.Align := alClient;
  LogPanel.BevelOuter := bvNone;

  LogHeader := TPanel.Create(Self);
  LogHeader.Parent := LogPanel;
  LogHeader.Align := alTop;
  LogHeader.Height := 28;
  LogHeader.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := LogHeader;
  Lbl.Caption := MNoteTr('multiarm_log_title');
  Lbl.SetBounds(8, 6, 120, 18);
  Lbl.Font.Style := [fsBold];

  FMeLog := TMemo.Create(Self);
  FMeLog.Parent := LogPanel;
  FMeLog.Align := alClient;
  FMeLog.ReadOnly := True;
  FMeLog.ScrollBars := ssBoth;
  FMeLog.WordWrap := False;

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 40;
  FTimer.OnTimer := @TimerTick;
  FTimer.Enabled := True;

  UpdateTargetBanner;
  UpdateControls;
end;

destructor TfrmMultiArmPanel.Destroy;
begin
  if GMultiArmPanel = Self then
    GMultiArmPanel := nil;
  inherited Destroy;
end;

procedure TfrmMultiArmPanel.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caHide;
end;

function TfrmMultiArmPanel.TranslateStateName(const AState: string): string;
begin
  if SameText(AState, 'parado') then Result := MNoteTr('multiarm_state_parado')
  else if SameText(AState, 'executando') then Result := MNoteTr('multiarm_state_executando')
  else if SameText(AState, 'pausado') then Result := MNoteTr('multiarm_state_pausado')
  else if SameText(AState, 'terminado') then Result := MNoteTr('multiarm_state_terminado')
  else if SameText(AState, 'erro') then Result := MNoteTr('multiarm_state_erro')
  else Result := AState;
end;

procedure TfrmMultiArmPanel.AppendLog(const AText: string);
begin
  if FMeLog <> nil then
    FMeLog.Lines.Add(AText);
end;

procedure TfrmMultiArmPanel.UpdateTargetBanner;
var
  I: Integer;
  JStr, AlarmStr, EnStr: string;
begin
  if FClient.Connected and FClient.TargetKnown then
  begin
    if FClient.Simulated then
    begin
      FLblTarget.Caption := MNoteTr('multiarm_target_sim') + ' (' + FClient.RobotName + ')';
      FTargetPanel.Color := $00E6F4EA;
      FLblTarget.Font.Color := $001E5631;
    end
    else
    begin
      FLblTarget.Caption := MNoteTr('multiarm_target_real') + ' (' + FClient.RobotName + ')';
      FTargetPanel.Color := $00E2E2FE;
      FLblTarget.Font.Color := $001B1B99;
    end;
    JStr := '';
    for I := 0 to FClient.JointCount - 1 do
    begin
      if JStr <> '' then JStr := JStr + ', ';
      JStr := JStr + FormatFloat('0.0', FClient.JointValue(I));
    end;
    if JStr = '' then JStr := '-';
    if FClient.RobotAlarm <> '' then AlarmStr := ' | ' + MNoteTr('multiarm_alarm') + ': ' + FClient.RobotAlarm
    else AlarmStr := '';
    if FClient.RobotEnabled then EnStr := MNoteTr('multiarm_yes')
    else EnStr := MNoteTr('multiarm_no');
    FLblRobot.Caption := Format(MNoteTr('multiarm_robot_status'),
      [EnStr, JStr, FormatFloat('0.0', FClient.Gripper), AlarmStr]);
    Exit;
  end;
  if FClient.IsRunningLocalSim then
  begin
    FLblTarget.Caption := MNoteTr('multiarm_target_local_sim');
    FTargetPanel.Color := $00EAF4FF;
    FLblTarget.Font.Color := $008A4B08;
    FLblRobot.Caption := MNoteTr('multiarm_sim_hint');
    Exit;
  end;
  FLblTarget.Caption := MNoteTr('multiarm_target_disconnected');
  FTargetPanel.Color := $00EAEAEA;
  FLblTarget.Font.Color := $00333333;
  FLblRobot.Caption := MNoteTr('multiarm_connect_hint');
end;

procedure TfrmMultiArmPanel.UpdateControls;
var
  RemoteBusy, Paused, LocalSim, Conn: Boolean;
begin
  Conn := FClient.Connected and FClient.Authed;
  LocalSim := FClient.IsRunningLocalSim;
  RemoteBusy := (FClient.RunState = 'executando') or FAwaitingApproval;
  Paused := FClient.RunState = 'pausado';

  if FClient.Connected then
    FBtnConnect.Caption := MNoteTr('multiarm_disconnect')
  else
    FBtnConnect.Caption := MNoteTr('multiarm_connect');

  FBtnCheck.Enabled := not RemoteBusy and not Paused and not LocalSim;
  FBtnSimulate.Enabled := not RemoteBusy and not Paused and not LocalSim;
  FBtnRun.Enabled := Conn and not RemoteBusy and not Paused and not LocalSim;
  FBtnStep.Enabled := Conn and not RemoteBusy and not LocalSim;
  FBtnPause.Enabled := Conn and ((FClient.RunState = 'executando') or Paused);
  if Paused then
    FBtnPause.Caption := MNoteTr('multiarm_continue')
  else
    FBtnPause.Caption := MNoteTr('multiarm_pause');
  FBtnStop.Enabled := Conn or LocalSim;
  FBtnVars.Enabled := Conn and Paused;
  UpdateTargetBanner;
end;

function TfrmMultiArmPanel.FetchProgram(out AFileName, ASource: string): Boolean;
begin
  AFileName := '';
  ASource := '';
  Result := False;
  if Assigned(FOnGetProgram) then
  begin
    FOnGetProgram(Self, AFileName, ASource);
    FActiveFileName := AFileName;
    if not SameText(ExtractFileExt(AFileName), '.mpas') then
    begin
      AppendLog('[MultiArm] ' + MNoteTr('multiarm_no_mpas'));
      Exit(False);
    end;
    Result := Trim(ASource) <> '';
  end;
  if not Result then
    AppendLog('[MultiArm] ' + MNoteTr('multiarm_no_mpas'));
end;

function TfrmMultiArmPanel.BreakpointsArray: TMNoteMultiArmIntArray;
var
  I: Integer;
begin
  SetLength(Result, Length(FBreakpoints));
  for I := 0 to High(FBreakpoints) do
    Result[I] := FBreakpoints[I];
end;

procedure TfrmMultiArmPanel.SyncBreakpoints;
var
  Arr: TMNoteMultiArmIntArray;
begin
  Arr := BreakpointsArray;
  if FClient.Connected and FClient.Authed then
    FClient.SetBreakpoints(Arr);
end;

procedure TfrmMultiArmPanel.TimerTick(Sender: TObject);
begin
  FClient.Poll;
end;

procedure TfrmMultiArmPanel.ClientConnectionChanged(Sender: TObject);
begin
  if not FClient.Connected then
    FAwaitingApproval := False;
  UpdateControls;
end;

procedure TfrmMultiArmPanel.ClientStateChanged(Sender: TObject;
  const AState: string; ALine: Integer; const AMessage: string);
var
  S: string;
begin
  FAwaitingApproval := False;
  S := MNoteTr('multiarm_state_label') + ' ' + TranslateStateName(AState);
  if ALine > 0 then
    S := S + ' (' + Format(MNoteTr('multiarm_line_fmt'), [ALine]) + ')';
  if AMessage <> '' then S := S + ' — ' + AMessage;
  FLblState.Caption := S;
  AppendLog('[' + MNoteTr('multiarm_tag_state') + '] ' + S);
  if (ALine > 0) and ((AState = 'pausado') or (AState = 'erro')) and
     Assigned(FOnEditorLocation) then
    FOnEditorLocation(Self, FActiveFileName, ALine);
  UpdateControls;
end;

procedure TfrmMultiArmPanel.ClientLineChanged(Sender: TObject; ALine: Integer);
var
  St: string;
begin
  { durante a simulacao local, o estado do canal continua "parado" }
  if FClient.IsRunningLocalSim then St := 'executando' else St := FClient.RunState;
  FLblState.Caption := MNoteTr('multiarm_state_label') + ' ' + TranslateStateName(St) +
    ' (' + Format(MNoteTr('multiarm_line_fmt'), [ALine]) + ')';
end;

procedure TfrmMultiArmPanel.ClientRobotChanged(Sender: TObject);
begin
  UpdateTargetBanner;
end;

procedure TfrmMultiArmPanel.ClientLog(Sender: TObject; const AText: string);
begin
  AppendLog(AText);
end;

procedure TfrmMultiArmPanel.ClientError(Sender: TObject; const AMessage: string;
  ALine, AColumn: Integer; const AFileName: string);
var
  Loc: string;
begin
  FAwaitingApproval := False;
  Loc := '';
  if ALine > 0 then Loc := ' (' + Format(MNoteTr('multiarm_line_fmt'), [ALine]) + ')';
  FLblState.Caption := MNoteTr('multiarm_state_label') + ' ' + TranslateStateName(FClient.RunState) + ' — ' + AMessage;
  AppendLog('[' + MNoteTr('multiarm_tag_error') + ']' + Loc + ' ' + AMessage);
  if Assigned(FOnProblemsUpdated) then
    FOnProblemsUpdated(Self, FClient);
  UpdateControls;
end;

procedure TfrmMultiArmPanel.ClientCheckFinished(Sender: TObject; AOk: Boolean;
  AErrors: Integer);
begin
  if AOk then
    AppendLog(MNoteTr('multiarm_check_ok'))
  else
    AppendLog(Format(MNoteTr('multiarm_check_errors'), [AErrors]));
  if Assigned(FOnProblemsUpdated) then
    FOnProblemsUpdated(Self, FClient);
  UpdateControls;
end;

procedure TfrmMultiArmPanel.ClientVariablesReceived(Sender: TObject);
var
  I: Integer;
  Item: TListItem;
  V: TMNoteMultiArmVariable;
begin
  FVarsList.Items.BeginUpdate;
  try
    FVarsList.Items.Clear;
    for I := 0 to FClient.VariableCount - 1 do
    begin
      V := FClient.VariableAt(I);
      Item := FVarsList.Items.Add;
      Item.Caption := V.Name;
      Item.SubItems.Add(V.VarType);
      Item.SubItems.Add(V.Value);
    end;
  finally
    FVarsList.Items.EndUpdate;
  end;
end;

procedure TfrmMultiArmPanel.ClientNamesReceived(Sender: TObject);
begin
  if Assigned(FOnNamesUpdated) then
    FOnNamesUpdated(Self);
end;

procedure TfrmMultiArmPanel.ClientBreakpointsChanged(Sender: TObject);
var
  I: Integer;
  S: string;
begin
  S := '';
  for I := 0 to FClient.AcceptedBreakpointCount - 1 do
  begin
    if S <> '' then S := S + ', ';
    S := S + IntToStr(FClient.AcceptedBreakpointAt(I));
  end;
  if S = '' then S := MNoteTr('multiarm_bps_none');
  FLblBps.Caption := MNoteTr('multiarm_bps_label') + ' ' + S;
end;

procedure TfrmMultiArmPanel.BtnConnectClick(Sender: TObject);
begin
  TriggerConnect;
end;

procedure TfrmMultiArmPanel.BtnCheckClick(Sender: TObject);
begin
  TriggerCheck;
end;

procedure TfrmMultiArmPanel.BtnSimulateClick(Sender: TObject);
begin
  TriggerSimulate;
end;

procedure TfrmMultiArmPanel.BtnRunClick(Sender: TObject);
begin
  TriggerRun;
end;

procedure TfrmMultiArmPanel.BtnStepClick(Sender: TObject);
begin
  TriggerStep;
end;

procedure TfrmMultiArmPanel.BtnPauseClick(Sender: TObject);
begin
  TriggerPauseOrContinue;
end;

procedure TfrmMultiArmPanel.BtnStopClick(Sender: TObject);
begin
  TriggerStop;
end;

procedure TfrmMultiArmPanel.BtnOpenMultiArmClick(Sender: TObject);
begin
  if Assigned(FOnOpenMultiArm) then
    FOnOpenMultiArm(Self);
end;

procedure TfrmMultiArmPanel.BtnAddBpClick(Sender: TObject);
var
  Ln: Integer;
begin
  Ln := StrToIntDef(Trim(FEdBpLine.Text), 0);
  if Ln > 0 then AddBreakpointLine(Ln);
end;

procedure TfrmMultiArmPanel.BtnClearBpClick(Sender: TObject);
begin
  ClearBreakpoints;
end;

procedure TfrmMultiArmPanel.BtnVarsClick(Sender: TObject);
begin
  FClient.RequestVariables;
end;

procedure TfrmMultiArmPanel.TriggerConnect;
var
  Err: string;
begin
  if FClient.Connected then
  begin
    FClient.Disconnect;
    AppendLog(MNoteTr('multiarm_disconnected_log'));
  end
  else if FClient.ConnectFromConfig(Err) then
    AppendLog(MNoteTr('multiarm_connected_log'))
  else
    AppendLog('[MultiArm] ' + Err);
  UpdateControls;
end;

procedure TfrmMultiArmPanel.TriggerCheck;
var
  FN, Src, Err: string;
begin
  if not FetchProgram(FN, Src) then Exit;
  if Assigned(FOnProblemsUpdated) then
  begin
    FClient.ClearProblems;
    FOnProblemsUpdated(Self, FClient);
  end;
  if not FClient.CheckProgram(FN, Src, Err) then
    AppendLog('[Conferir] ' + Err);
  UpdateControls;
end;

procedure TfrmMultiArmPanel.TriggerSimulate;
var
  FN, Src, Err: string;
begin
  if not FetchProgram(FN, Src) then Exit;
  if not FClient.SimulateProgram(FN, Src, Err) then
    AppendLog('[Simular] ' + Err);
  UpdateControls;
end;

procedure TfrmMultiArmPanel.TriggerRun;
var
  FN, Src: string;
begin
  if not FClient.Connected or not FClient.Authed then
  begin
    AppendLog('[MultiArm] Conecte ao MultiArm antes de executar.');
    Exit;
  end;
  if not FetchProgram(FN, Src) then Exit;
  FClient.LoadProgram(FN, Src);
  SyncBreakpoints;
  if not FClient.Simulated then
  begin
    FAwaitingApproval := True;
    FLblState.Caption := MNoteTr('multiarm_awaiting_approval');
    AppendLog('[MultiArm] ' + MNoteTr('multiarm_awaiting_approval'));
    UpdateControls;
  end;
  FClient.RunProgram;
end;

procedure TfrmMultiArmPanel.TriggerStep;
var
  FN, Src: string;
begin
  if not FClient.Connected or not FClient.Authed then
  begin
    AppendLog('[MultiArm] ' + MNoteTr('multiarm_connect_hint'));
    Exit;
  end;
  if FClient.RunState = 'pausado' then
  begin
    FClient.StepProgram;
    Exit;
  end;
  if not FetchProgram(FN, Src) then Exit;
  FClient.LoadProgram(FN, Src);
  SyncBreakpoints;
  if not FClient.Simulated then
  begin
    FAwaitingApproval := True;
    FLblState.Caption := MNoteTr('multiarm_awaiting_approval');
    AppendLog('[MultiArm] ' + MNoteTr('multiarm_awaiting_approval'));
    UpdateControls;
  end;
  FClient.StepProgram;
end;

procedure TfrmMultiArmPanel.TriggerPauseOrContinue;
begin
  if not FClient.Connected or not FClient.Authed then Exit;
  if FClient.RunState = 'pausado' then
    FClient.ContinueProgram
  else
    FClient.PauseProgram;
end;

procedure TfrmMultiArmPanel.TriggerStop;
begin
  FAwaitingApproval := False;
  FClient.StopProgram;
  UpdateControls;
end;

procedure TfrmMultiArmPanel.AddBreakpointLine(ALine: Integer);
var
  I, N: Integer;
  S: string;
begin
  if ALine <= 0 then Exit;
  for I := 0 to High(FBreakpoints) do
    if FBreakpoints[I] = ALine then Exit;
  N := Length(FBreakpoints);
  SetLength(FBreakpoints, N + 1);
  FBreakpoints[N] := ALine;
  S := '';
  for I := 0 to High(FBreakpoints) do
  begin
    if S <> '' then S := S + ', ';
    S := S + IntToStr(FBreakpoints[I]);
  end;
  FLblBps.Caption := MNoteTr('multiarm_bps_label') + ' ' + S;
  SyncBreakpoints;
end;

procedure TfrmMultiArmPanel.ClearBreakpoints;
begin
  SetLength(FBreakpoints, 0);
  FLblBps.Caption := MNoteTr('multiarm_bps_label') + ' ' + MNoteTr('multiarm_bps_none');
  SyncBreakpoints;
end;

function TfrmMultiArmPanel.TargetBannerText: string;
begin
  Result := FLblTarget.Caption;
end;

function TfrmMultiArmPanel.StateBannerText: string;
begin
  Result := FLblState.Caption;
end;

end.
