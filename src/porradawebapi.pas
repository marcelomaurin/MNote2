unit porradawebapi;

{$mode ObjFPC}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Spin, Clipbrd, lNetComponents, lNet, switches, MKnob, LedNumber,
  fphttpclient, opensslsockets, fpjson, jsonparser, mnote_ssl_loader,
  mnote_visual_identity;

type

  { Tfrmporradawebapi }

  Tfrmporradawebapi = class(TForm)
    btSend: TButton;
    cbtype: TComboBox;
    edInline: TEdit;
    edPort: TEdit;
    edURL: TEdit;
    edMethod: TEdit;
    Label1: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    lnNumber: TLEDNumber;
    ledRespostas: TLEDNumber;
    ledRealizadas: TLEDNumber;
    ledFalhas: TLEDNumber;
    ledSucesso: TLEDNumber;
    melog: TMemo;
    meJSON: TMemo;
    meLastReceive: TMemo;
    mrequest: TmKnob;
    OnOffSwitch1: TOnOffSwitch;
    PageControl1: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    tsStatus: TTabSheet;
    tslog: TTabSheet;
    Timer1: TTimer;
    tssetup: TTabSheet;
    procedure btSendClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure mrequestChange(Sender: TObject; AValue: Longint);
    procedure OnOffSwitch1Change(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    FInitializedModernUI: Boolean;
    FTopBar: TPanel;
    FStatusBadge: TLabel;
    FBtnToggleStress: TButton;
    FBtnReset: TButton;
    FMetricsPanel: TPanel;
    FValSend: TLabel;
    FValSuccess: TLabel;
    FValFail: TLabel;
    FValReturn: TLabel;
    FValLatency: TLabel;
    FValRate: TLabel;
    FSubSuccess: TLabel;
    FSubLatency: TLabel;
    FSubRate: TLabel;
    FSpInterval: TSpinEdit;
    FSpMaxRequests: TSpinEdit;
    FSpTimeout: TSpinEdit;
    FProgressStress: TProgressBar;
    FLvHistory: TListView;
    FCbContentType: TComboBox;
    FLblResponseMeta: TLabel;
    FMeHeaders: TMemo;
    FTotalLatencyMs: Int64;
    FMinLatencyMs: Int64;
    FMaxLatencyMs: Int64;
    FLastLatencyMs: Int64;
    FLastStatusText: string;
    FLastStatusCode: Integer;
    FLastPayloadBytes: Integer;
    procedure InitializeModernUI;
    function CreateMetricCard(AParent: TWinControl; const ATitle: string;
      AAccent: TColor; out AValueLabel, ASubLabel: TLabel): TPanel;
    procedure UpdateMetricsUI;
    procedure SyncStressButtons;
    function BuildTargetURL: string;
    procedure AddHistoryRow(const AMethod, AUrl: string; AStatusCode: Integer;
      ALatencyMs: Int64; ABytes: Integer; const AResultText: string);
    procedure ToggleStressClick(Sender: TObject);
    procedure ResetMetricsClick(Sender: TObject);
    procedure IntervalChange(Sender: TObject);
    procedure FormatJSONClick(Sender: TObject);
    procedure ClearJSONClick(Sender: TObject);
    procedure FormatResponseJSONClick(Sender: TObject);
    procedure CopyResponseClick(Sender: TObject);
    procedure ClearLogClick(Sender: TObject);
    procedure CopyLogClick(Sender: TObject);
    procedure StatusResize(Sender: TObject);
    procedure SendData;
  public
    contador: integer;
    contsucesso: integer;
    conterro: integer;
    contrespostas: integer;
    contmedia: integer;
  end;

var
  frmporradawebapi: Tfrmporradawebapi;

implementation

{$R *.lfm}

{ Tfrmporradawebapi }

function Tfrmporradawebapi.CreateMetricCard(AParent: TWinControl;
  const ATitle: string; AAccent: TColor;
  out AValueLabel, ASubLabel: TLabel): TPanel;
var
  AccentBar, TitleLbl: TLabel;
  TopAccent: TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := AParent;
  Result.BevelOuter := bvNone;
  Result.BorderStyle := bsSingle;
  Result.Color := clWindow;

  TopAccent := TPanel.Create(Self);
  TopAccent.Parent := Result;
  TopAccent.Align := alTop;
  TopAccent.Height := 4;
  TopAccent.BevelOuter := bvNone;
  TopAccent.Color := AAccent;

  AccentBar := TLabel.Create(Self);
  AccentBar.Parent := Result;
  AccentBar.Visible := False;

  TitleLbl := TLabel.Create(Self);
  TitleLbl.Parent := Result;
  TitleLbl.SetBounds(12, 10, 160, 18);
  TitleLbl.Caption := ATitle;
  TitleLbl.Font.Size := 9;
  TitleLbl.Font.Style := [fsBold];
  TitleLbl.Font.Color := clGrayText;

  AValueLabel := TLabel.Create(Self);
  AValueLabel.Parent := Result;
  AValueLabel.SetBounds(12, 30, 180, 28);
  AValueLabel.Caption := '0';
  AValueLabel.Font.Size := 16;
  AValueLabel.Font.Style := [fsBold];
  AValueLabel.Font.Color := clWindowText;

  ASubLabel := TLabel.Create(Self);
  ASubLabel.Parent := Result;
  ASubLabel.SetBounds(12, 62, 180, 18);
  ASubLabel.Caption := '';
  ASubLabel.Font.Size := 8;
  ASubLabel.Font.Color := clGrayText;
end;

procedure Tfrmporradawebapi.InitializeModernUI;
var
  StressBar, JsonToolbar, RespToolbar, LogToolbar, SetupCard: TPanel;
  Lbl: TLabel;
  BtnFmt, BtnClr, BtnCopyResp, BtnFmtResp, BtnClrLog, BtnCopyLog: TButton;
  Col: TListColumn;
  DummySub: TLabel;
begin
  if FInitializedModernUI then Exit;
  FInitializedModernUI := True;

  Caption := 'Stress Web API Studio';
  Width := 1000;
  Height := 680;
  Constraints.MinWidth := 840;
  Constraints.MinHeight := 560;
  Position := poMainFormCenter;

  // Clean HTTP verb list (remove trailing empty entries from legacy LFM)
  cbtype.Items.Clear;
  cbtype.Items.Add('GET');
  cbtype.Items.Add('POST');
  cbtype.Items.Add('PUT');
  cbtype.Items.Add('DELETE');
  cbtype.Items.Add('PATCH');
  cbtype.Items.Add('HEAD');
  cbtype.Style := csDropDownList;
  cbtype.ItemIndex := 0;

  // Hide legacy 7-segment LEDs, toggle switch & knob (keep state synced invisibly)
  ledRealizadas.Visible := False;
  ledFalhas.Visible := False;
  ledRespostas.Visible := False;
  ledSucesso.Visible := False;
  Label8.Visible := False;
  Label9.Visible := False;
  Label10.Visible := False;
  Label11.Visible := False;
  Label4.Visible := False;
  OnOffSwitch1.Visible := False;
  mrequest.Visible := False;
  lnNumber.Visible := False;
  Label3.Visible := False;

  // Top Request Bar across entire form
  FTopBar := TPanel.Create(Self);
  FTopBar.Parent := Self;
  FTopBar.Align := alTop;
  FTopBar.Height := 58;
  FTopBar.BevelOuter := bvNone;
  FTopBar.BorderSpacing.Around := 6;

  cbtype.Parent := FTopBar;
  cbtype.SetBounds(8, 14, 92, 28);

  edURL.Parent := FTopBar;
  edURL.SetBounds(108, 14, 290, 28);
  edURL.TextHint := 'https://api.exemplo.com';

  edMethod.Parent := FTopBar;
  edMethod.SetBounds(404, 14, 150, 28);
  edMethod.TextHint := '/endpoint';

  btSend.Parent := FTopBar;
  btSend.SetBounds(562, 13, 108, 30);
  btSend.Caption := 'Enviar (1x)';

  FBtnToggleStress := TButton.Create(Self);
  FBtnToggleStress.Parent := FTopBar;
  FBtnToggleStress.SetBounds(676, 13, 118, 30);
  FBtnToggleStress.Caption := 'Iniciar Stress';
  FBtnToggleStress.OnClick := @ToggleStressClick;

  FBtnReset := TButton.Create(Self);
  FBtnReset.Parent := FTopBar;
  FBtnReset.SetBounds(800, 13, 76, 30);
  FBtnReset.Caption := 'Zerar';
  FBtnReset.OnClick := @ResetMetricsClick;

  FStatusBadge := TLabel.Create(Self);
  FStatusBadge.Parent := FTopBar;
  FStatusBadge.SetBounds(884, 19, 105, 20);
  FStatusBadge.Caption := 'Pronto';
  FStatusBadge.Font.Style := [fsBold];
  FStatusBadge.Font.Color := clGrayText;

  // Rename tabs cleanly and start on Status
  tsStatus.Caption := 'Monitoramento & Stress';
  tslog.Caption := 'Log de Eventos';
  TabSheet1.Caption := 'Payload (JSON)';
  TabSheet2.Caption := 'Última Resposta';
  tssetup.Caption := 'Configurações';
  PageControl1.ActivePage := tsStatus;

  // --- Tab: Monitoramento & Stress ---
  FMetricsPanel := TPanel.Create(Self);
  FMetricsPanel.Parent := tsStatus;
  FMetricsPanel.Align := alTop;
  FMetricsPanel.Height := 102;
  FMetricsPanel.BevelOuter := bvNone;
  FMetricsPanel.OnResize := @StatusResize;

  CreateMetricCard(FMetricsPanel, 'ENVIADAS', RGBToColor(37, 99, 235),
    FValSend, DummySub);
  CreateMetricCard(FMetricsPanel, 'SUCESSO', RGBToColor(22, 163, 74),
    FValSuccess, FSubSuccess);
  CreateMetricCard(FMetricsPanel, 'FALHAS', RGBToColor(220, 38, 38),
    FValFail, DummySub);
  CreateMetricCard(FMetricsPanel, 'RETORNOS', RGBToColor(14, 116, 144),
    FValReturn, DummySub);
  CreateMetricCard(FMetricsPanel, 'LATÊNCIA (MS)', RGBToColor(217, 119, 6),
    FValLatency, FSubLatency);
  CreateMetricCard(FMetricsPanel, 'TAXA / INTERVALO', RGBToColor(109, 40, 217),
    FValRate, FSubRate);

  StressBar := TPanel.Create(Self);
  StressBar.Parent := tsStatus;
  StressBar.Align := alTop;
  StressBar.Height := 48;
  StressBar.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := StressBar;
  Lbl.SetBounds(12, 15, 92, 18);
  Lbl.Caption := 'Intervalo (ms):';

  FSpInterval := TSpinEdit.Create(Self);
  FSpInterval.Parent := StressBar;
  FSpInterval.SetBounds(106, 11, 84, 26);
  FSpInterval.MinValue := 50;
  FSpInterval.MaxValue := 60000;
  FSpInterval.Increment := 100;
  FSpInterval.Value := 1000;
  FSpInterval.OnChange := @IntervalChange;
  Timer1.Interval := 1000;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := StressBar;
  Lbl.SetBounds(206, 15, 130, 18);
  Lbl.Caption := 'Limite req. (0 = cont.):';

  FSpMaxRequests := TSpinEdit.Create(Self);
  FSpMaxRequests.Parent := StressBar;
  FSpMaxRequests.SetBounds(342, 11, 78, 26);
  FSpMaxRequests.MinValue := 0;
  FSpMaxRequests.MaxValue := 1000000;
  FSpMaxRequests.Value := 0;

  FProgressStress := TProgressBar.Create(Self);
  FProgressStress.Parent := StressBar;
  FProgressStress.SetBounds(434, 14, 280, 20);
  FProgressStress.Min := 0;
  FProgressStress.Max := 100;
  FProgressStress.Position := 0;

  FLvHistory := TListView.Create(Self);
  FLvHistory.Parent := tsStatus;
  FLvHistory.Align := alClient;
  FLvHistory.ViewStyle := vsReport;
  FLvHistory.RowSelect := True;
  FLvHistory.ReadOnly := True;
  FLvHistory.GridLines := True;

  Col := FLvHistory.Columns.Add; Col.Caption := '#'; Col.Width := 54;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Hora'; Col.Width := 82;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Verbo'; Col.Width := 68;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Endpoint'; Col.Width := 300;
  Col := FLvHistory.Columns.Add; Col.Caption := 'HTTP'; Col.Width := 68;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Latência'; Col.Width := 86;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Bytes'; Col.Width := 78;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Resultado'; Col.Width := 210;

  // --- Tab: Payload (JSON) ---
  JsonToolbar := TPanel.Create(Self);
  JsonToolbar.Parent := TabSheet1;
  JsonToolbar.Align := alTop;
  JsonToolbar.Height := 38;
  JsonToolbar.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := JsonToolbar;
  Lbl.SetBounds(10, 10, 84, 18);
  Lbl.Caption := 'Content-Type:';

  FCbContentType := TComboBox.Create(Self);
  FCbContentType.Parent := JsonToolbar;
  FCbContentType.SetBounds(98, 6, 220, 26);
  FCbContentType.Style := csDropDownList;
  FCbContentType.Items.Add('application/json');
  FCbContentType.Items.Add('application/x-www-form-urlencoded');
  FCbContentType.Items.Add('text/plain');
  FCbContentType.ItemIndex := 0;

  BtnFmt := TButton.Create(Self);
  BtnFmt.Parent := JsonToolbar;
  BtnFmt.SetBounds(328, 5, 118, 28);
  BtnFmt.Caption := 'Formatar JSON';
  BtnFmt.OnClick := @FormatJSONClick;

  BtnClr := TButton.Create(Self);
  BtnClr.Parent := JsonToolbar;
  BtnClr.SetBounds(454, 5, 90, 28);
  BtnClr.Caption := 'Limpar';
  BtnClr.OnClick := @ClearJSONClick;

  meJSON.Font.Name := 'Consolas';
  meJSON.Font.Size := 10;
  meJSON.ScrollBars := ssAutoBoth;
  meJSON.WordWrap := False;

  // --- Tab: Última Resposta ---
  RespToolbar := TPanel.Create(Self);
  RespToolbar.Parent := TabSheet2;
  RespToolbar.Align := alTop;
  RespToolbar.Height := 38;
  RespToolbar.BevelOuter := bvNone;

  FLblResponseMeta := TLabel.Create(Self);
  FLblResponseMeta.Parent := RespToolbar;
  FLblResponseMeta.SetBounds(10, 10, 420, 18);
  FLblResponseMeta.Caption := 'Nenhuma resposta recebida ainda.';
  FLblResponseMeta.Font.Style := [fsBold];

  BtnFmtResp := TButton.Create(Self);
  BtnFmtResp.Parent := RespToolbar;
  BtnFmtResp.SetBounds(440, 5, 118, 28);
  BtnFmtResp.Caption := 'Formatar JSON';
  BtnFmtResp.OnClick := @FormatResponseJSONClick;

  BtnCopyResp := TButton.Create(Self);
  BtnCopyResp.Parent := RespToolbar;
  BtnCopyResp.SetBounds(566, 5, 128, 28);
  BtnCopyResp.Caption := 'Copiar Resposta';
  BtnCopyResp.OnClick := @CopyResponseClick;

  meLastReceive.Font.Name := 'Consolas';
  meLastReceive.Font.Size := 10;
  meLastReceive.ReadOnly := True;
  meLastReceive.ScrollBars := ssAutoBoth;
  meLastReceive.WordWrap := False;

  // --- Tab: Log ---
  LogToolbar := TPanel.Create(Self);
  LogToolbar.Parent := tslog;
  LogToolbar.Align := alTop;
  LogToolbar.Height := 38;
  LogToolbar.BevelOuter := bvNone;

  BtnClrLog := TButton.Create(Self);
  BtnClrLog.Parent := LogToolbar;
  BtnClrLog.SetBounds(10, 5, 105, 28);
  BtnClrLog.Caption := 'Limpar Log';
  BtnClrLog.OnClick := @ClearLogClick;

  BtnCopyLog := TButton.Create(Self);
  BtnCopyLog.Parent := LogToolbar;
  BtnCopyLog.SetBounds(122, 5, 105, 28);
  BtnCopyLog.Caption := 'Copiar Log';
  BtnCopyLog.OnClick := @CopyLogClick;

  melog.Font.Name := 'Consolas';
  melog.Font.Size := 9;
  melog.ReadOnly := True;
  melog.ScrollBars := ssAutoBoth;

  // --- Tab: Configurações ---
  SetupCard := TPanel.Create(Self);
  SetupCard.Parent := tssetup;
  SetupCard.Align := alClient;
  SetupCard.BevelOuter := bvNone;

  Label6.Parent := SetupCard;
  Label6.SetBounds(16, 16, 90, 18);
  Label6.Caption := 'Porta (opcional):';
  edPort.Parent := SetupCard;
  edPort.SetBounds(16, 38, 120, 28);

  Label5.Parent := SetupCard;
  Label5.SetBounds(156, 16, 220, 18);
  Label5.Caption := 'Parâmetros Inline / Query String:';
  edInline.Parent := SetupCard;
  edInline.SetBounds(156, 38, 480, 28);
  edInline.TextHint := 'ex: ?page=1&limit=20';

  Lbl := TLabel.Create(Self);
  Lbl.Parent := SetupCard;
  Lbl.SetBounds(654, 16, 120, 18);
  Lbl.Caption := 'Timeout HTTP (ms):';

  FSpTimeout := TSpinEdit.Create(Self);
  FSpTimeout.Parent := SetupCard;
  FSpTimeout.SetBounds(654, 38, 120, 28);
  FSpTimeout.MinValue := 500;
  FSpTimeout.MaxValue := 60000;
  FSpTimeout.Increment := 500;
  FSpTimeout.Value := 5000;

  Label1.Visible := False;
  Label2.Visible := False;
  Label7.Visible := False;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := SetupCard;
  Lbl.SetBounds(16, 84, 340, 18);
  Lbl.Caption := 'Headers HTTP customizados (um por linha — Chave: Valor):';

  FMeHeaders := TMemo.Create(Self);
  FMeHeaders.Parent := SetupCard;
  FMeHeaders.SetBounds(16, 108, 758, 190);
  FMeHeaders.Anchors := [akTop, akLeft, akRight, akBottom];
  FMeHeaders.Font.Name := 'Consolas';
  FMeHeaders.Font.Size := 10;
  FMeHeaders.ScrollBars := ssAutoBoth;
  FMeHeaders.Lines.Text := 'Accept: application/json';

  MNoteApplyVisualIdentity(Self);
  StatusResize(nil);
  UpdateMetricsUI;
  SyncStressButtons;
end;

procedure Tfrmporradawebapi.StatusResize(Sender: TObject);
var
  I, CardW, Gap, X: Integer;
  Card: TControl;
begin
  if FMetricsPanel = nil then Exit;
  Gap := 8;
  if FMetricsPanel.ControlCount = 0 then Exit;
  CardW := (FMetricsPanel.ClientWidth - Gap * (FMetricsPanel.ControlCount + 1))
    div FMetricsPanel.ControlCount;
  if CardW < 110 then CardW := 110;
  X := Gap;
  for I := 0 to FMetricsPanel.ControlCount - 1 do
  begin
    Card := FMetricsPanel.Controls[I];
    Card.SetBounds(X, 8, CardW, FMetricsPanel.ClientHeight - 16);
    Inc(X, CardW + Gap);
  end;
end;

procedure Tfrmporradawebapi.UpdateMetricsUI;
var
  SuccessPct, AvgMs: Double;
  RateStr: string;
begin
  if not FInitializedModernUI then Exit;
  FValSend.Caption := IntToStr(contador);
  FValSuccess.Caption := IntToStr(contsucesso);
  FValFail.Caption := IntToStr(conterro);
  FValReturn.Caption := IntToStr(contrespostas);

  if contador > 0 then
    SuccessPct := (contsucesso * 100.0) / contador
  else
    SuccessPct := 0;
  FSubSuccess.Caption := Format('%.1f%% de taxa', [SuccessPct]);

  if contador > 0 then
    AvgMs := FTotalLatencyMs / contador
  else
    AvgMs := 0;
  FValLatency.Caption := Format('%d ms', [FLastLatencyMs]);
  if contador > 0 then
    FSubLatency.Caption := Format('média %.0f | min %d | max %d',
      [AvgMs, FMinLatencyMs, FMaxLatencyMs])
  else
    FSubLatency.Caption := 'aguardando envio';

  if Timer1.Interval > 0 then
    RateStr := Format('%.1f req/s', [1000.0 / Timer1.Interval])
  else
    RateStr := '0 req/s';
  FValRate.Caption := RateStr;
  FSubRate.Caption := Format('intervalo %d ms', [Timer1.Interval]);

  if (FSpMaxRequests <> nil) and (FSpMaxRequests.Value > 0) then
  begin
    FProgressStress.Max := FSpMaxRequests.Value;
    if contador <= FSpMaxRequests.Value then
      FProgressStress.Position := contador
    else
      FProgressStress.Position := FSpMaxRequests.Value;
  end
  else if FProgressStress <> nil then
    FProgressStress.Position := 0;
end;

procedure Tfrmporradawebapi.SyncStressButtons;
begin
  if not FInitializedModernUI then Exit;
  if Timer1.Enabled then
  begin
    FBtnToggleStress.Caption := 'Parar Stress';
    FStatusBadge.Caption := 'Executando...';
    FStatusBadge.Font.Color := RGBToColor(22, 163, 74);
  end
  else
  begin
    FBtnToggleStress.Caption := 'Iniciar Stress';
    if contador = 0 then
    begin
      FStatusBadge.Caption := 'Pronto';
      FStatusBadge.Font.Color := clGrayText;
    end
    else if FLastStatusCode >= 400 then
    begin
      FStatusBadge.Caption := Format('HTTP %d (%d ms)', [FLastStatusCode, FLastLatencyMs]);
      FStatusBadge.Font.Color := RGBToColor(220, 38, 38);
    end
    else if FLastStatusCode > 0 then
    begin
      FStatusBadge.Caption := Format('HTTP %d (%d ms)', [FLastStatusCode, FLastLatencyMs]);
      FStatusBadge.Font.Color := RGBToColor(22, 163, 74);
    end
    else
    begin
      FStatusBadge.Caption := 'Erro';
      FStatusBadge.Font.Color := RGBToColor(220, 38, 38);
    end;
  end;
end;

function Tfrmporradawebapi.BuildTargetURL: string;
var
  Base, Meth, InlineQ, PortStr: string;
  SchemePos, SlashPos: Integer;
begin
  Base := Trim(edURL.Text);
  Meth := Trim(edMethod.Text);
  InlineQ := Trim(edInline.Text);
  PortStr := Trim(edPort.Text);

  if (PortStr <> '') and (PortStr <> '80') and (PortStr <> '443') and (Base <> '') then
  begin
    SchemePos := Pos('://', Base);
    if SchemePos > 0 then
      SlashPos := Pos('/', Copy(Base, SchemePos + 3, MaxInt))
    else
      SlashPos := Pos('/', Base);
    if (SlashPos = 0) and (Pos(':', Copy(Base, SchemePos + 3, MaxInt)) = 0) then
      Base := Base + ':' + PortStr;
  end;

  if (Base <> '') and (Meth <> '') then
  begin
    if (Base[Length(Base)] = '/') and (Meth[1] = '/') then
      Result := Base + Copy(Meth, 2, MaxInt)
    else if (Base[Length(Base)] <> '/') and (Meth[1] <> '/') then
      Result := Base + '/' + Meth
    else
      Result := Base + Meth;
  end
  else
    Result := Base + Meth;

  if InlineQ <> '' then
  begin
    if (InlineQ[1] <> '?') and (InlineQ[1] <> '&') then
    begin
      if Pos('?', Result) > 0 then
        InlineQ := '&' + InlineQ
      else
        InlineQ := '?' + InlineQ;
    end;
    Result := Result + InlineQ;
  end;
end;

procedure Tfrmporradawebapi.AddHistoryRow(const AMethod, AUrl: string;
  AStatusCode: Integer; ALatencyMs: Int64; ABytes: Integer;
  const AResultText: string);
var
  Item: TListItem;
begin
  if FLvHistory = nil then Exit;
  Item := FLvHistory.Items.Insert(0);
  Item.Caption := IntToStr(contador);
  Item.SubItems.Add(FormatDateTime('hh:nn:ss', Now));
  Item.SubItems.Add(AMethod);
  Item.SubItems.Add(AUrl);
  if AStatusCode > 0 then
    Item.SubItems.Add(IntToStr(AStatusCode))
  else
    Item.SubItems.Add('ERR');
  Item.SubItems.Add(IntToStr(ALatencyMs) + ' ms');
  Item.SubItems.Add(IntToStr(ABytes));
  Item.SubItems.Add(AResultText);
  while FLvHistory.Items.Count > 250 do
    FLvHistory.Items.Delete(FLvHistory.Items.Count - 1);
end;

procedure Tfrmporradawebapi.Timer1Timer(Sender: TObject);
begin
  SendData;
end;

procedure Tfrmporradawebapi.FormCreate(Sender: TObject);
begin
  FMinLatencyMs := 0;
  FMaxLatencyMs := 0;
  FLastLatencyMs := 0;
  FTotalLatencyMs := 0;
  FLastStatusCode := 0;
  InitializeModernUI;
end;

procedure Tfrmporradawebapi.btSendClick(Sender: TObject);
begin
  SendData;
end;

procedure Tfrmporradawebapi.ToggleStressClick(Sender: TObject);
begin
  OnOffSwitch1.Checked := not Timer1.Enabled;
  Timer1.Enabled := OnOffSwitch1.Checked;
  SyncStressButtons;
end;

procedure Tfrmporradawebapi.ResetMetricsClick(Sender: TObject);
begin
  contador := 0;
  contsucesso := 0;
  conterro := 0;
  contrespostas := 0;
  contmedia := 0;
  FTotalLatencyMs := 0;
  FMinLatencyMs := 0;
  FMaxLatencyMs := 0;
  FLastLatencyMs := 0;
  FLastStatusCode := 0;
  FLastStatusText := '';
  FLastPayloadBytes := 0;
  ledRealizadas.Caption := '0';
  ledFalhas.Caption := '0';
  ledRespostas.Caption := '0';
  ledSucesso.Caption := '0';
  if FLvHistory <> nil then FLvHistory.Items.Clear;
  if FLblResponseMeta <> nil then
    FLblResponseMeta.Caption := 'Nenhuma resposta recebida ainda.';
  UpdateMetricsUI;
  SyncStressButtons;
end;

procedure Tfrmporradawebapi.IntervalChange(Sender: TObject);
begin
  if FSpInterval <> nil then
  begin
    Timer1.Interval := FSpInterval.Value;
    UpdateMetricsUI;
  end;
end;

procedure Tfrmporradawebapi.FormatJSONClick(Sender: TObject);
var
  Data: TJSONData;
begin
  if Trim(meJSON.Text) = '' then Exit;
  try
    Data := GetJSON(meJSON.Text);
    try
      meJSON.Text := Data.FormatJSON([], 2);
    finally
      Data.Free;
    end;
  except
    on E: Exception do
      MessageDlg('JSON inválido', E.Message, mtWarning, [mbOK], 0);
  end;
end;

procedure Tfrmporradawebapi.ClearJSONClick(Sender: TObject);
begin
  meJSON.Clear;
end;

procedure Tfrmporradawebapi.FormatResponseJSONClick(Sender: TObject);
var
  Data: TJSONData;
begin
  if Trim(meLastReceive.Text) = '' then Exit;
  try
    Data := GetJSON(meLastReceive.Text);
    try
      meLastReceive.Text := Data.FormatJSON([], 2);
    finally
      Data.Free;
    end;
  except
    on E: Exception do
      MessageDlg('Resposta não é JSON válido', E.Message, mtInformation, [mbOK], 0);
  end;
end;

procedure Tfrmporradawebapi.CopyResponseClick(Sender: TObject);
begin
  Clipboard.AsText := meLastReceive.Text;
end;

procedure Tfrmporradawebapi.ClearLogClick(Sender: TObject);
begin
  melog.Clear;
end;

procedure Tfrmporradawebapi.CopyLogClick(Sender: TObject);
begin
  Clipboard.AsText := melog.Text;
end;

procedure Tfrmporradawebapi.SendData;
var
  httpResponse: string;
  lHTTP1: TFPHttpClient;
  lData: TStrings;
  BodyStream: TStringStream;
  comando, Verb, SSLErr, Line, Key, Val, CT: string;
  StartTick, ElapsedMs: QWord;
  I, ColonPos: Integer;
begin
  inc(contmedia);
  inc(contador);

  Verb := cbtype.Text;
  if Verb = '' then Verb := 'GET';
  comando := BuildTargetURL;

  if not InitializeMNoteSSL(SSLErr) then
  begin
    inc(conterro);
    FLastStatusCode := 0;
    FLastLatencyMs := 0;
    melog.Lines.Append('Erro SSL [' + TimeToStr(Now) + ']: ' + SSLErr);
    ledRealizadas.Caption := IntToStr(contador);
    ledFalhas.Caption := IntToStr(conterro);
    AddHistoryRow(Verb, comando, 0, 0, 0, 'Erro SSL: ' + SSLErr);
    UpdateMetricsUI;
    SyncStressButtons;
    Exit;
  end;

  StartTick := GetTickCount64;
  httpResponse := '';
  FLastStatusCode := 0;
  FLastStatusText := '';
  try
    lHTTP1 := TFPHttpClient.Create(nil);
    lData := TStringList.Create;
    BodyStream := nil;
    try
      lHTTP1.AllowRedirect := True;
      if FSpTimeout <> nil then
      begin
        lHTTP1.ConnectTimeout := FSpTimeout.Value;
        lHTTP1.IOTimeout := FSpTimeout.Value;
      end
      else
      begin
        lHTTP1.ConnectTimeout := 5000;
        lHTTP1.IOTimeout := 5000;
      end;

      CT := 'application/json';
      if FCbContentType <> nil then CT := FCbContentType.Text;
      lHTTP1.AddHeader('Content-Type', CT);

      if FMeHeaders <> nil then
      begin
        for I := 0 to FMeHeaders.Lines.Count - 1 do
        begin
          Line := Trim(FMeHeaders.Lines[I]);
          ColonPos := Pos(':', Line);
          if ColonPos > 1 then
          begin
            Key := Trim(Copy(Line, 1, ColonPos - 1));
            Val := Trim(Copy(Line, ColonPos + 1, MaxInt));
            if Key <> '' then
              lHTTP1.AddHeader(Key, Val);
          end;
        end;
      end;

      case cbtype.ItemIndex of
        0: httpResponse := lHTTP1.Get(comando);
        1:
          begin
            if SameText(CT, 'application/x-www-form-urlencoded') then
            begin
              lData.Add(meJSON.Text);
              httpResponse := lHTTP1.FormPost(comando, lData);
            end
            else
            begin
              BodyStream := TStringStream.Create(meJSON.Text, TEncoding.UTF8);
              lHTTP1.RequestBody := BodyStream;
              httpResponse := lHTTP1.Post(comando);
            end;
          end;
        2:
          begin
            BodyStream := TStringStream.Create(meJSON.Text, TEncoding.UTF8);
            lHTTP1.RequestBody := BodyStream;
            httpResponse := lHTTP1.Put(comando);
          end;
        3: httpResponse := lHTTP1.Delete(comando);
        4:
          begin
            BodyStream := TStringStream.Create(meJSON.Text, TEncoding.UTF8);
            lHTTP1.RequestBody := BodyStream;
            httpResponse := lHTTP1.SimpleFormPost(comando, nil);
            if httpResponse = '' then
              httpResponse := lHTTP1.Put(comando);
          end;
        5: httpResponse := lHTTP1.Get(comando);
      end;

      ElapsedMs := GetTickCount64 - StartTick;
      FLastLatencyMs := Int64(ElapsedMs);
      FTotalLatencyMs := FTotalLatencyMs + FLastLatencyMs;
      if (FMinLatencyMs = 0) or (FLastLatencyMs < FMinLatencyMs) then
        FMinLatencyMs := FLastLatencyMs;
      if FLastLatencyMs > FMaxLatencyMs then
        FMaxLatencyMs := FLastLatencyMs;

      FLastStatusCode := lHTTP1.ResponseStatusCode;
      FLastStatusText := lHTTP1.ResponseStatusText;
      FLastPayloadBytes := Length(httpResponse);

      if (httpResponse <> '') or ((FLastStatusCode >= 200) and (FLastStatusCode < 300)) then
      begin
        inc(contrespostas);
        if (FLastStatusCode = 0) or ((FLastStatusCode >= 200) and (FLastStatusCode < 400)) then
          inc(contsucesso)
        else
          inc(conterro);
        meLastReceive.Text := httpResponse;
        melog.Lines.Append(Format('[%s] %s %s -> HTTP %d (%d ms, %d bytes)',
          [TimeToStr(Now), Verb, comando, FLastStatusCode, FLastLatencyMs, FLastPayloadBytes]));
        if FLblResponseMeta <> nil then
          FLblResponseMeta.Caption := Format('HTTP %d %s  |  %d ms  |  %d bytes',
            [FLastStatusCode, FLastStatusText, FLastLatencyMs, FLastPayloadBytes]);
        AddHistoryRow(Verb, comando, FLastStatusCode, FLastLatencyMs,
          FLastPayloadBytes, FLastStatusText);
      end
      else
      begin
        inc(conterro);
        AddHistoryRow(Verb, comando, FLastStatusCode, FLastLatencyMs, 0, 'Sem resposta');
      end;
    finally
      lHTTP1.RequestBody := nil;
      if BodyStream <> nil then BodyStream.Free;
      if lData <> nil then lData.Free;
      if lHTTP1 <> nil then lHTTP1.Free;
    end;
  except
    on E: Exception do
    begin
      ElapsedMs := GetTickCount64 - StartTick;
      FLastLatencyMs := Int64(ElapsedMs);
      FTotalLatencyMs := FTotalLatencyMs + FLastLatencyMs;
      inc(conterro);
      melog.Lines.Append('Erro [' + TimeToStr(Now) + ']: ' + E.Message);
      AddHistoryRow(Verb, comando, FLastStatusCode, FLastLatencyMs, 0, E.Message);
    end;
  end;

  // Atualizar a interface do usuário
  ledRealizadas.Caption := IntToStr(contador);
  ledFalhas.Caption := IntToStr(conterro);
  ledRespostas.Caption := IntToStr(contrespostas);
  ledSucesso.Caption := IntToStr(contsucesso);

  if (FSpMaxRequests <> nil) and (FSpMaxRequests.Value > 0) and
    (contador >= FSpMaxRequests.Value) and Timer1.Enabled then
  begin
    Timer1.Enabled := False;
    OnOffSwitch1.Checked := False;
  end;

  UpdateMetricsUI;
  SyncStressButtons;
end;

procedure Tfrmporradawebapi.FormDestroy(Sender: TObject);
begin
  Timer1.Enabled := False;
end;

procedure Tfrmporradawebapi.mrequestChange(Sender: TObject; AValue: Longint);
begin
  lnNumber.Caption := IntToStr(mrequest.Position);
end;

procedure Tfrmporradawebapi.OnOffSwitch1Change(Sender: TObject);
begin
  Timer1.Enabled := OnOffSwitch1.Checked;
  SyncStressButtons;
end;

end.
