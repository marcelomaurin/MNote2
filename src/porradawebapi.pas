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

  TMNoteAPIRequest = class(TThread)
  private
    FClient: TFPHTTPClient;
    FTimeout: Integer;
    FHeaders: TStringList;
    FBody: string;
  protected
    procedure Execute; override;
  public
    Verb, URL, Response, StatusText, ErrorText: string;
    StatusCode: Integer;
    ElapsedMs: QWord;
    constructor Create(const AVerb, AURL, ABody, AContentType: string;
      ATimeout: Integer; AHeaders: TStrings);
    destructor Destroy; override;
    procedure Cancel;
    function CancellationRequested: Boolean;
  end;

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
    FRequest: TMNoteAPIRequest;
    FRequestTimer: TTimer;
    FStressRequests: Integer;
    FRequestIsStress: Boolean;
    procedure RequestCompleted(Sender: TObject);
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

uses mnote_i18n;

{$R *.lfm}

constructor TMNoteAPIRequest.Create(const AVerb, AURL, ABody,
  AContentType: string; ATimeout: Integer; AHeaders: TStrings);
begin
  inherited Create(True);
  Verb := AVerb;
  URL := AURL;
  FBody := ABody;
  FTimeout := ATimeout;
  FHeaders := TStringList.Create;
  if AHeaders <> nil then FHeaders.Assign(AHeaders);
  FClient := TFPHTTPClient.Create(nil);
  FClient.AddHeader('Content-Type', AContentType);
end;

destructor TMNoteAPIRequest.Destroy;
begin
  Cancel;
  if not Suspended then WaitFor;
  FClient.Free;
  FHeaders.Free;
  inherited Destroy;
end;

procedure TMNoteAPIRequest.Cancel;
begin
  Terminate;
  if FClient <> nil then FClient.Terminate;
end;

function TMNoteAPIRequest.CancellationRequested: Boolean;
begin
  Result := Terminated;
end;

procedure TMNoteAPIRequest.Execute;
var
  StartTick: QWord;
  Header: string;
  Separator: Integer;
  RequestBody, ResponseBody: TStringStream;
begin
  StartTick := GetTickCount64;
  try
    try
      if Terminated then Exit;
      if Pos('https://', LowerCase(URL)) = 1 then
        if not InitializeMNoteSSL(ErrorText) then Exit;
      FClient.ConnectTimeout := FTimeout;
      FClient.IOTimeout := FTimeout;
      for Header in FHeaders do
      begin
        Separator := Pos(':', Header);
        if Separator > 1 then
          FClient.AddHeader(Trim(Copy(Header, 1, Separator - 1)),
            Trim(Copy(Header, Separator + 1, MaxInt)));
      end;
      RequestBody := nil;
      ResponseBody := TStringStream.Create('');
      try
        if (Verb = 'POST') or (Verb = 'PUT') or (Verb = 'PATCH') then
        begin
          RequestBody := TStringStream.Create(FBody);
          FClient.RequestBody := RequestBody;
        end;
        if Terminated then Exit;
        FClient.HTTPMethod(Verb, URL, ResponseBody, []);
        StatusCode := FClient.ResponseStatusCode;
        StatusText := FClient.ResponseStatusText;
        Response := ResponseBody.DataString;
      finally
        FClient.RequestBody := nil;
        RequestBody.Free;
        ResponseBody.Free;
      end;
    except
      on E: Exception do ErrorText := E.Message;
    end;
  finally
    ElapsedMs := GetTickCount64 - StartTick;
  end;
end;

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

  Caption := MNoteUI('Stress Web API Studio');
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
  btSend.Caption := MNoteUI('Enviar (1x)');

  FBtnToggleStress := TButton.Create(Self);
  FBtnToggleStress.Parent := FTopBar;
  FBtnToggleStress.SetBounds(676, 13, 118, 30);
  FBtnToggleStress.Caption := MNoteUI('Iniciar Stress');
  FBtnToggleStress.OnClick := @ToggleStressClick;

  FBtnReset := TButton.Create(Self);
  FBtnReset.Parent := FTopBar;
  FBtnReset.SetBounds(800, 13, 76, 30);
  FBtnReset.Caption := MNoteUI('Zerar');
  FBtnReset.OnClick := @ResetMetricsClick;

  FStatusBadge := TLabel.Create(Self);
  FStatusBadge.Parent := FTopBar;
  FStatusBadge.SetBounds(884, 19, 105, 20);
  FStatusBadge.Caption := MNoteUI('Pronto');
  FStatusBadge.Font.Style := [fsBold];
  FStatusBadge.Font.Color := clGrayText;

  // Rename tabs cleanly and start on Status
  tsStatus.Caption := MNoteUI('Monitoramento & Stress');
  tslog.Caption := MNoteUI('Log de Eventos');
  TabSheet1.Caption := MNoteUI('Payload (JSON)');
  TabSheet2.Caption := MNoteUI('Última Resposta');
  tssetup.Caption := MNoteUI('Configurações');
  PageControl1.ActivePage := tsStatus;

  // --- Tab: Monitoramento & Stress ---
  FMetricsPanel := TPanel.Create(Self);
  FMetricsPanel.Parent := tsStatus;
  FMetricsPanel.Align := alTop;
  FMetricsPanel.Height := 102;
  FMetricsPanel.BevelOuter := bvNone;
  FMetricsPanel.OnResize := @StatusResize;

  CreateMetricCard(FMetricsPanel, MNoteUI('ENVIADAS'), RGBToColor(37, 99, 235),
    FValSend, DummySub);
  CreateMetricCard(FMetricsPanel, MNoteUI('SUCESSO'), RGBToColor(22, 163, 74),
    FValSuccess, FSubSuccess);
  CreateMetricCard(FMetricsPanel, MNoteUI('FALHAS'), RGBToColor(220, 38, 38),
    FValFail, DummySub);
  CreateMetricCard(FMetricsPanel, MNoteUI('RETORNOS'), RGBToColor(14, 116, 144),
    FValReturn, DummySub);
  CreateMetricCard(FMetricsPanel, MNoteUI('LATÊNCIA (MS)'), RGBToColor(217, 119, 6),
    FValLatency, FSubLatency);
  CreateMetricCard(FMetricsPanel, MNoteUI('TAXA / INTERVALO'), RGBToColor(109, 40, 217),
    FValRate, FSubRate);

  StressBar := TPanel.Create(Self);
  StressBar.Parent := tsStatus;
  StressBar.Align := alTop;
  StressBar.Height := 48;
  StressBar.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := StressBar;
  Lbl.SetBounds(12, 15, 92, 18);
  Lbl.Caption := MNoteUI('Intervalo (ms):');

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
  Lbl.Caption := MNoteUI('Limite req. (0 = cont.):');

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
  Col := FLvHistory.Columns.Add; Col.Caption := MNoteUI('Hora'); Col.Width := 82;
  Col := FLvHistory.Columns.Add; Col.Caption := MNoteUI('Verbo'); Col.Width := 68;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Endpoint'; Col.Width := 300;
  Col := FLvHistory.Columns.Add; Col.Caption := 'HTTP'; Col.Width := 68;
  Col := FLvHistory.Columns.Add; Col.Caption := MNoteUI('Latência'); Col.Width := 86;
  Col := FLvHistory.Columns.Add; Col.Caption := 'Bytes'; Col.Width := 78;
  Col := FLvHistory.Columns.Add; Col.Caption := MNoteUI('Resultado'); Col.Width := 210;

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
  BtnFmt.Caption := MNoteUI('Formatar JSON');
  BtnFmt.OnClick := @FormatJSONClick;

  BtnClr := TButton.Create(Self);
  BtnClr.Parent := JsonToolbar;
  BtnClr.SetBounds(454, 5, 90, 28);
  BtnClr.Caption := MNoteUI('Limpar');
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
  FLblResponseMeta.Caption := MNoteUI('Nenhuma resposta recebida ainda.');
  FLblResponseMeta.Font.Style := [fsBold];

  BtnFmtResp := TButton.Create(Self);
  BtnFmtResp.Parent := RespToolbar;
  BtnFmtResp.SetBounds(440, 5, 118, 28);
  BtnFmtResp.Caption := MNoteUI('Formatar JSON');
  BtnFmtResp.OnClick := @FormatResponseJSONClick;

  BtnCopyResp := TButton.Create(Self);
  BtnCopyResp.Parent := RespToolbar;
  BtnCopyResp.SetBounds(566, 5, 128, 28);
  BtnCopyResp.Caption := MNoteUI('Copiar Resposta');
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
  BtnClrLog.Caption := MNoteUI('Limpar Log');
  BtnClrLog.OnClick := @ClearLogClick;

  BtnCopyLog := TButton.Create(Self);
  BtnCopyLog.Parent := LogToolbar;
  BtnCopyLog.SetBounds(122, 5, 105, 28);
  BtnCopyLog.Caption := MNoteUI('Copiar Log');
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
  Label6.Caption := MNoteUI('Porta (opcional):');
  edPort.Parent := SetupCard;
  edPort.SetBounds(16, 38, 120, 28);

  Label5.Parent := SetupCard;
  Label5.SetBounds(156, 16, 220, 18);
  Label5.Caption := MNoteUI('Parâmetros Inline / Query String:');
  edInline.Parent := SetupCard;
  edInline.SetBounds(156, 38, 480, 28);
  edInline.TextHint := 'ex: ?page=1&limit=20';

  Lbl := TLabel.Create(Self);
  Lbl.Parent := SetupCard;
  Lbl.SetBounds(654, 16, 120, 18);
  Lbl.Caption := MNoteUI('Timeout HTTP (ms):');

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
  Lbl.Caption := MNoteUI('Headers HTTP customizados (um por linha — Chave: Valor):');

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
  FSubSuccess.Caption := Format(MNoteUI('%.1f%% de taxa'), [SuccessPct]);

  if contador > 0 then
    AvgMs := FTotalLatencyMs / contador
  else
    AvgMs := 0;
  FValLatency.Caption := Format('%d ms', [FLastLatencyMs]);
  if contador > 0 then
    FSubLatency.Caption := Format(MNoteUI('média %.0f | min %d | max %d'),
      [AvgMs, FMinLatencyMs, FMaxLatencyMs])
  else
    FSubLatency.Caption := MNoteUI('aguardando envio');

  if Timer1.Interval > 0 then
    RateStr := Format('%.1f req/s', [1000.0 / Timer1.Interval])
  else
    RateStr := '0 req/s';
  FValRate.Caption := RateStr;
  FSubRate.Caption := Format(MNoteUI('intervalo %d ms'), [Timer1.Interval]);

  if (FSpMaxRequests <> nil) and (FSpMaxRequests.Value > 0) then
  begin
    FProgressStress.Max := FSpMaxRequests.Value;
    if FStressRequests <= FSpMaxRequests.Value then
      FProgressStress.Position := FStressRequests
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
    FBtnToggleStress.Caption := MNoteUI('Parar Stress');
    FStatusBadge.Caption := MNoteUI('Executando...');
    FStatusBadge.Font.Color := RGBToColor(22, 163, 74);
  end
  else
  begin
    FBtnToggleStress.Caption := MNoteUI('Iniciar Stress');
    if contador = 0 then
    begin
      FStatusBadge.Caption := MNoteUI('Pronto');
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
      FStatusBadge.Caption := MNoteUI('Erro');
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
  if FRequest <> nil then Exit;
  if (FSpMaxRequests.Value > 0) and (FStressRequests >= FSpMaxRequests.Value) then
  begin
    OnOffSwitch1.Checked := False;
    Timer1.Enabled := False;
    SyncStressButtons;
    Exit;
  end;
  FRequestIsStress := True;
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
  FRequestTimer := TTimer.Create(Self);
  FRequestTimer.Interval := 40;
  FRequestTimer.Enabled := False;
  FRequestTimer.OnTimer := @RequestCompleted;
end;

procedure Tfrmporradawebapi.btSendClick(Sender: TObject);
begin
  if FRequest <> nil then Exit;
  FRequestIsStress := False;
  SendData;
end;

procedure Tfrmporradawebapi.ToggleStressClick(Sender: TObject);
begin
  OnOffSwitch1.Checked := not Timer1.Enabled;
  OnOffSwitch1Change(OnOffSwitch1);
end;

procedure Tfrmporradawebapi.ResetMetricsClick(Sender: TObject);
begin
  if FRequest <> nil then Exit;
  contador := 0;
  FStressRequests := 0;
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
    FLblResponseMeta.Caption := MNoteUI('Nenhuma resposta recebida ainda.');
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
      MessageDlg(MNoteUI('JSON inválido'), E.Message, mtWarning, [mbOK], 0);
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
      MessageDlg(MNoteUI('Resposta não é JSON válido'), E.Message, mtInformation, [mbOK], 0);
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
  Verb, ContentType: string;
begin
  Verb := UpperCase(Trim(cbtype.Text));
  if Verb = '' then Verb := 'GET';
  ContentType := FCbContentType.Text;
  FRequest := TMNoteAPIRequest.Create(Verb, BuildTargetURL, meJSON.Text,
    ContentType, FSpTimeout.Value, FMeHeaders.Lines);
  Inc(contador);
  Inc(contmedia);
  if FRequestIsStress then Inc(FStressRequests);
  btSend.Enabled := False;
  FBtnReset.Enabled := False;
  FRequest.Start;
  FRequestTimer.Enabled := True;
  UpdateMetricsUI;
end;

procedure Tfrmporradawebapi.RequestCompleted(Sender: TObject);
var
  ResultText: string;
begin
  if (FRequest = nil) or not FRequest.Finished then Exit;
  FRequestTimer.Enabled := False;
  FLastStatusCode := FRequest.StatusCode;
  FLastStatusText := FRequest.StatusText;
  FLastLatencyMs := FRequest.ElapsedMs;
  FLastPayloadBytes := Length(FRequest.Response);
  meLastReceive.Text := FRequest.Response;
  ResultText := FLastStatusText;
  if FRequest.CancellationRequested then
    ResultText := MNoteUI('Cancelado')
  else
  begin
    FTotalLatencyMs := FTotalLatencyMs + FLastLatencyMs;
    if (FMinLatencyMs = 0) or (FLastLatencyMs < FMinLatencyMs) then
      FMinLatencyMs := FLastLatencyMs;
    if FLastLatencyMs > FMaxLatencyMs then FMaxLatencyMs := FLastLatencyMs;
    if FLastStatusCode > 0 then Inc(contrespostas);
    if (FRequest.ErrorText = '') and (FLastStatusCode >= 200) and
      (FLastStatusCode < 400) then
      Inc(contsucesso)
    else
      Inc(conterro);
    if FRequest.ErrorText <> '' then ResultText := FRequest.ErrorText;
  end;
  FLblResponseMeta.Caption := Format('HTTP %d %s | %d ms | %d bytes',
    [FLastStatusCode, ResultText, FLastLatencyMs, FLastPayloadBytes]);
  melog.Lines.Append(Format('[%s] %s %s → %s',
    [TimeToStr(Now), FRequest.Verb, FRequest.URL, FLblResponseMeta.Caption]));
  if melog.Lines.Count > 1000 then melog.Lines.Delete(0);
  AddHistoryRow(FRequest.Verb, FRequest.URL, FLastStatusCode, FLastLatencyMs,
    FLastPayloadBytes, ResultText);
  FreeAndNil(FRequest);
  btSend.Enabled := True;
  FBtnReset.Enabled := True;
  ledRealizadas.Caption := IntToStr(contador);
  ledFalhas.Caption := IntToStr(conterro);
  ledRespostas.Caption := IntToStr(contrespostas);
  ledSucesso.Caption := IntToStr(contsucesso);
  UpdateMetricsUI;
  SyncStressButtons;
end;

procedure Tfrmporradawebapi.FormDestroy(Sender: TObject);
begin
  if FRequestTimer <> nil then FRequestTimer.Enabled := False;
  Timer1.Enabled := False;
  FreeAndNil(FRequest);
end;

procedure Tfrmporradawebapi.mrequestChange(Sender: TObject; AValue: Longint);
begin
  lnNumber.Caption := IntToStr(mrequest.Position);
end;

procedure Tfrmporradawebapi.OnOffSwitch1Change(Sender: TObject);
begin
  if OnOffSwitch1.Checked and not Timer1.Enabled then FStressRequests := 0;
  Timer1.Enabled := OnOffSwitch1.Checked;
  SyncStressButtons;
  if not Timer1.Enabled and FRequestIsStress and (FRequest <> nil) then
    FRequest.Cancel;
end;

end.
