unit mnote_ai_log_panel;

{ Aba "Log" do painel de IA: mostra o rastro interno de cada solicitação,
  da pergunta até a resposta, lido de mnote_ai_trace. Ferramenta de
  desenvolvimento: lista cronológica (onde/evento/resumo) + detalhe com os
  dados completos da entrada selecionada. Botão direito → Limpar log. }

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Menus, Graphics,
  Forms, Dialogs, Clipbrd, mnote_ai_trace;

type

  { TMNoteAILogPanel }

  TMNoteAILogPanel = class(TPanel)
  private
    FHeader: TPanel;
    FSummary: TLabel;
    FFilter: TEdit;
    FAutoScroll: TCheckBox;
    FFullView: TCheckBox;
    FFullRendered: Integer;
    FList: TListView;
    FSplitter: TSplitter;
    FDetails: TMemo;
    FPopup: TPopupMenu;
    FTimer: TTimer;
    FEntries: TMNoteAITraceEntryArray;
    FVisible: array of Integer;
    FLastSeq: Int64;
    FLastVersion: Int64;
    FLastGeneration: Integer;
    procedure TimerTick(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure ListData(Sender: TObject; Item: TListItem);
    procedure ListSelectItem(Sender: TObject; Item: TListItem;
      Selected: Boolean);
    procedure ListCustomDrawItem(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure ClearLogClick(Sender: TObject);
    procedure CopyEntryClick(Sender: TObject);
    procedure CopyAllClick(Sender: TObject);
    procedure SaveLogClick(Sender: TObject);
    procedure PopupOpen(Sender: TObject);
    procedure PullNewEntries;
    procedure RebuildVisible;
    procedure UpdateSummary;
    function Matches(const AEntry: TMNoteAITraceEntry): Boolean;
    function SelectedEntryIndex: Integer;
    function LevelColor(ALevel: TMNoteAITraceLevel): TColor;
    function VisibleText: string;
    procedure FullViewChange(Sender: TObject);
    procedure RenderFull(AFromScratch: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    procedure RefreshLog;
    procedure ClearLog;
  end;

implementation

constructor TMNoteAILogPanel.Create(AOwner: TComponent);

  procedure AddColumn(const ACaption: string; AWidth: Integer;
    AAutoSize: Boolean = False);
  var
    Column: TListColumn;
  begin
    Column := FList.Columns.Add;
    Column.Caption := ACaption;
    Column.Width := AWidth;
    Column.AutoSize := AAutoSize;
  end;

  function AddMenu(const ACaption: string; AHandler: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(FPopup);
    Result.Caption := ACaption;
    Result.OnClick := AHandler;
    FPopup.Items.Add(Result);
  end;

begin
  inherited Create(AOwner);
  Align := alClient;
  BevelOuter := bvNone;
  Caption := '';
  FLastSeq := 0;
  FLastVersion := -1;
  FLastGeneration := -1;

  FHeader := TPanel.Create(Self);
  FHeader.Parent := Self;
  FHeader.Align := alTop;
  FHeader.Height := 30;
  FHeader.BevelOuter := bvNone;
  FHeader.Caption := '';

  FAutoScroll := TCheckBox.Create(Self);
  FAutoScroll.Parent := FHeader;
  FAutoScroll.Align := alRight;
  FAutoScroll.BorderSpacing.Around := 4;
  FAutoScroll.Caption := 'Auto-rolar';
  FAutoScroll.Checked := True;

  FFullView := TCheckBox.Create(Self);
  FFullView.Parent := FHeader;
  FFullView.Align := alRight;
  FFullView.BorderSpacing.Around := 4;
  FFullView.Caption := 'Completo';
  FFullView.Hint := 'Mostra o log inteiro (todas as entradas com seus dados) num único texto';
  FFullView.ShowHint := True;
  FFullView.OnChange := @FullViewChange;

  FFilter := TEdit.Create(Self);
  FFilter.Parent := FHeader;
  FFilter.Align := alRight;
  FFilter.Width := 140;
  FFilter.BorderSpacing.Around := 3;
  FFilter.TextHint := 'Filtrar...';
  FFilter.Hint := 'Filtra por local, evento, resumo ou dados';
  FFilter.ShowHint := True;
  FFilter.OnChange := @FilterChange;

  FSummary := TLabel.Create(Self);
  FSummary.Parent := FHeader;
  FSummary.Align := alClient;
  FSummary.Layout := tlCenter;
  FSummary.BorderSpacing.Left := 6;
  FSummary.Caption := 'Log da IA';

  FDetails := TMemo.Create(Self);
  FDetails.Parent := Self;
  FDetails.Align := alBottom;
  FDetails.Height := 220;
  FDetails.ReadOnly := True;
  FDetails.ScrollBars := ssBoth;
  FDetails.WordWrap := False;
  FDetails.Font.Name := 'Consolas';
  FDetails.Font.Size := 9;

  FSplitter := TSplitter.Create(Self);
  FSplitter.Parent := Self;
  FSplitter.Align := alBottom;
  FSplitter.Height := 5;
  FSplitter.Top := FDetails.Top - 5;

  FPopup := TPopupMenu.Create(Self);
  FPopup.OnPopup := @PopupOpen;
  AddMenu('Limpar log', @ClearLogClick);
  AddMenu('-', nil);
  AddMenu('Copiar entrada selecionada', @CopyEntryClick);
  AddMenu('Copiar log visível', @CopyAllClick);
  AddMenu('Salvar log em arquivo...', @SaveLogClick);

  FList := TListView.Create(Self);
  FList.Parent := Self;
  FList.Align := alClient;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.HideSelection := False;
  FList.MultiSelect := False;
  FList.GridLines := True;
  FList.OwnerData := True;
  FList.OnData := @ListData;
  FList.OnSelectItem := @ListSelectItem;
  FList.OnCustomDrawItem := @ListCustomDrawItem;
  FList.PopupMenu := FPopup;
  FDetails.PopupMenu := FPopup;
  AddColumn('#', 44);
  AddColumn('Hora', 86);
  AddColumn('+ms', 62);
  AddColumn('Thread', 56);
  AddColumn('Tipo', 62);
  AddColumn('Local', 190);
  AddColumn('Evento', 150);
  AddColumn('Resumo', 400);

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 300;
  FTimer.OnTimer := @TimerTick;
  FTimer.Enabled := True;
end;

procedure TMNoteAILogPanel.TimerTick(Sender: TObject);
begin
  if AITrace.Version <> FLastVersion then RefreshLog;
end;

procedure TMNoteAILogPanel.RefreshLog;
begin
  PullNewEntries;
end;

procedure TMNoteAILogPanel.PullNewEntries;
var
  NewItems: TMNoteAITraceEntryArray;
  Generation, I, OldLen, FirstNewVisible: Integer;
  MaxKeep, Drop: Integer;
begin
  FLastVersion := AITrace.Version;
  Generation := AITrace.Generation;
  if Generation <> FLastGeneration then
  begin
    FLastGeneration := Generation;
    FEntries := nil;
    FLastSeq := 0;
    FDetails.Clear;
    FFullRendered := 0;
  end;
  NewItems := AITrace.Snapshot(FLastSeq);
  if Length(NewItems) = 0 then
  begin
    if FEntries = nil then RebuildVisible;
    Exit;
  end;
  OldLen := Length(FEntries);
  SetLength(FEntries, OldLen + Length(NewItems));
  for I := 0 to High(NewItems) do FEntries[OldLen + I] := NewItems[I];
  FLastSeq := NewItems[High(NewItems)].Seq;

  { Mantém o mesmo teto do buffer do trace. }
  MaxKeep := AITrace.MaxEntries;
  if Length(FEntries) > MaxKeep then
  begin
    Drop := Length(FEntries) - MaxKeep;
    for I := 0 to MaxKeep - 1 do FEntries[I] := FEntries[I + Drop];
    SetLength(FEntries, MaxKeep);
    RebuildVisible;
  end
  else
  begin
    FirstNewVisible := Length(FVisible);
    for I := OldLen to High(FEntries) do
      if Matches(FEntries[I]) then
      begin
        SetLength(FVisible, Length(FVisible) + 1);
        FVisible[High(FVisible)] := I;
      end;
    if FirstNewVisible <> Length(FVisible) then
    begin
      FList.Items.Count := Length(FVisible);
      FList.Invalidate;
    end;
    UpdateSummary;
  end;
  if FAutoScroll.Checked and (Length(FVisible) > 0) then
    FList.Items[Length(FVisible) - 1].MakeVisible(False);
  if FFullView.Checked then RenderFull(False);
end;

procedure TMNoteAILogPanel.RebuildVisible;
var
  I: Integer;
begin
  SetLength(FVisible, 0);
  for I := 0 to High(FEntries) do
    if Matches(FEntries[I]) then
    begin
      SetLength(FVisible, Length(FVisible) + 1);
      FVisible[High(FVisible)] := I;
    end;
  FList.Items.Count := Length(FVisible);
  FList.Invalidate;
  UpdateSummary;
  if (FFullView <> nil) and FFullView.Checked then RenderFull(True);
end;

procedure TMNoteAILogPanel.UpdateSummary;
var
  Errors, I: Integer;
begin
  Errors := 0;
  for I := 0 to High(FEntries) do
    if FEntries[I].Level = atlError then Inc(Errors);
  if Length(FVisible) = Length(FEntries) then
    FSummary.Caption := Format('%d entradas  •  %d erro(s)',
      [Length(FEntries), Errors])
  else
    FSummary.Caption := Format('%d de %d entradas  •  %d erro(s)',
      [Length(FVisible), Length(FEntries), Errors]);
end;

function TMNoteAILogPanel.Matches(const AEntry: TMNoteAITraceEntry): Boolean;
var
  Needle: string;
begin
  Needle := LowerCase(Trim(FFilter.Text));
  if Needle = '' then Exit(True);
  Result := (Pos(Needle, LowerCase(AEntry.Location)) > 0) or
    (Pos(Needle, LowerCase(AEntry.Event)) > 0) or
    (Pos(Needle, LowerCase(AEntry.Summary)) > 0) or
    (Pos(Needle, LowerCase(AITraceLevelName(AEntry.Level))) > 0) or
    (Pos(Needle, LowerCase(AEntry.Data)) > 0);
end;

procedure TMNoteAILogPanel.FilterChange(Sender: TObject);
begin
  RebuildVisible;
end;

procedure TMNoteAILogPanel.ListData(Sender: TObject; Item: TListItem);
var
  Entry: TMNoteAITraceEntry;
  ThreadText: string;
begin
  if (Item.Index < 0) or (Item.Index > High(FVisible)) then Exit;
  Entry := FEntries[FVisible[Item.Index]];
  if Entry.MainThread then ThreadText := 'UI'
  else ThreadText := 'T' + IntToStr(Entry.ThreadID);
  Item.Caption := IntToStr(Entry.Seq);
  Item.SubItems.Add(FormatDateTime('hh:nn:ss.zzz', Entry.Time));
  Item.SubItems.Add(IntToStr(Entry.ElapsedMS));
  Item.SubItems.Add(ThreadText);
  Item.SubItems.Add(AITraceLevelName(Entry.Level));
  Item.SubItems.Add(Entry.Location);
  Item.SubItems.Add(Entry.Event);
  Item.SubItems.Add(AITraceShort(Entry.Summary, 300));
end;

procedure TMNoteAILogPanel.ListSelectItem(Sender: TObject; Item: TListItem;
  Selected: Boolean);
var
  Index: Integer;
begin
  if not Selected then Exit;
  Index := SelectedEntryIndex;
  if Index < 0 then Exit;
  FDetails.Lines.Text := AITraceFormatEntry(FEntries[Index]);
  FDetails.SelStart := 0;
end;

procedure TMNoteAILogPanel.ListCustomDrawItem(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  DefaultDraw := True;
  if (Item = nil) or (Item.Index < 0) or (Item.Index > High(FVisible)) then
    Exit;
  if cdsSelected in State then Exit;
  Sender.Canvas.Font.Color := LevelColor(FEntries[FVisible[Item.Index]].Level);
end;

function TMNoteAILogPanel.LevelColor(ALevel: TMNoteAITraceLevel): TColor;
begin
  case ALevel of
    atlRequest: Result := RGBToColor(25, 90, 180);
    atlResponse: Result := RGBToColor(20, 130, 60);
    atlDecision: Result := RGBToColor(130, 60, 170);
    atlTool: Result := RGBToColor(0, 120, 130);
    atlState: Result := clGray;
    atlWarning: Result := RGBToColor(190, 110, 0);
    atlError: Result := clRed;
  else
    Result := clWindowText;
  end;
end;

function TMNoteAILogPanel.SelectedEntryIndex: Integer;
begin
  Result := -1;
  if (FList.ItemIndex < 0) or (FList.ItemIndex > High(FVisible)) then Exit;
  Result := FVisible[FList.ItemIndex];
end;

procedure TMNoteAILogPanel.ClearLog;
begin
  AITrace.Clear;
  FEntries := nil;
  SetLength(FVisible, 0);
  FLastSeq := 0;
  FList.Items.Count := 0;
  FList.Invalidate;
  FDetails.Clear;
  RefreshLog;
end;

procedure TMNoteAILogPanel.ClearLogClick(Sender: TObject);
begin
  if MessageDlg('Limpar log',
    'Deseja apagar todas as entradas do log da IA?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    ClearLog;
end;

procedure TMNoteAILogPanel.CopyEntryClick(Sender: TObject);
var
  Index: Integer;
begin
  Index := SelectedEntryIndex;
  if Index >= 0 then
    Clipboard.AsText := AITraceFormatEntry(FEntries[Index]);
end;

procedure TMNoteAILogPanel.FullViewChange(Sender: TObject);
begin
  { Modo completo: a lista some e o texto ocupa o painel inteiro, com todas
    as entradas (respeitando o filtro) e todos os dados de cada uma. }
  FList.Visible := not FFullView.Checked;
  FSplitter.Visible := not FFullView.Checked;
  if FFullView.Checked then
  begin
    FDetails.Align := alClient;
    RenderFull(True);
  end
  else
  begin
    FDetails.Align := alBottom;
    FDetails.Height := 220;
    FSplitter.Top := FDetails.Top - 5;
    FDetails.Clear;
  end;
end;

procedure TMNoteAILogPanel.RenderFull(AFromScratch: Boolean);
var
  Lines: TStringList;
  I: Integer;
begin
  if AFromScratch then
  begin
    FDetails.Lines.BeginUpdate;
    try
      FDetails.Lines.Text := VisibleText;
    finally
      FDetails.Lines.EndUpdate;
    end;
    FFullRendered := Length(FVisible);
  end
  else if FFullRendered < Length(FVisible) then
  begin
    Lines := TStringList.Create;
    try
      for I := FFullRendered to High(FVisible) do
        Lines.Add(AITraceFormatEntry(FEntries[FVisible[I]]));
      FDetails.Lines.BeginUpdate;
      try
        FDetails.Lines.AddStrings(Lines);
      finally
        FDetails.Lines.EndUpdate;
      end;
    finally
      Lines.Free;
    end;
    FFullRendered := Length(FVisible);
  end
  else
    Exit;
  if FAutoScroll.Checked then
  begin
    FDetails.SelStart := Length(FDetails.Text);
    FDetails.SelLength := 0;
  end;
end;

function TMNoteAILogPanel.VisibleText: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FVisible) do
    Result := Result + AITraceFormatEntry(FEntries[FVisible[I]]) + LineEnding;
end;

procedure TMNoteAILogPanel.CopyAllClick(Sender: TObject);
begin
  Clipboard.AsText := VisibleText;
end;

procedure TMNoteAILogPanel.SaveLogClick(Sender: TObject);
var
  Dialog: TSaveDialog;
  Lines: TStringList;
begin
  Dialog := TSaveDialog.Create(nil);
  Lines := TStringList.Create;
  try
    Dialog.Title := 'Salvar log da IA';
    Dialog.DefaultExt := 'log';
    Dialog.Filter := 'Log (*.log)|*.log|Texto (*.txt)|*.txt|Todos|*.*';
    Dialog.FileName := 'mnote_ai_' + FormatDateTime('yyyymmdd_hhnnss', Now) +
      '.log';
    if not Dialog.Execute then Exit;
    Lines.Text := VisibleText;
    Lines.SaveToFile(Dialog.FileName);
  finally
    Lines.Free;
    Dialog.Free;
  end;
end;

procedure TMNoteAILogPanel.PopupOpen(Sender: TObject);
begin
  FPopup.Items[0].Enabled := Length(FEntries) > 0;
  FPopup.Items[2].Enabled := SelectedEntryIndex >= 0;
  FPopup.Items[3].Enabled := Length(FVisible) > 0;
  FPopup.Items[4].Enabled := Length(FVisible) > 0;
end;

end.
