unit mnote_window_manager;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  ComCtrls;

type

  { TfrmWindowManager }

  TfrmWindowManager = class(TForm)
  private
    FList: TListView;
    FTimer: TTimer;
    FChkVisibleOnly: TCheckBox;
    procedure RefreshList;
    function SelectedTargetForm: TForm;
    procedure BtnRefreshClick(Sender: TObject);
    procedure BtnBringFrontClick(Sender: TObject);
    procedure BtnCenterClick(Sender: TObject);
    procedure BtnCloseWindowClick(Sender: TObject);
    procedure BtnCloseManagerClick(Sender: TObject);
    procedure ListDblClick(Sender: TObject);
    procedure ChkVisibleOnlyChange(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure FormActivateHandler(Sender: TObject);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
  end;

procedure ShowOpenWindowsManager(AOwner: TComponent);

implementation

uses mnote_i18n,
  mnote_visual_identity;

var
  GWindowManager: TfrmWindowManager = nil;

procedure ShowOpenWindowsManager(AOwner: TComponent);
begin
  if GWindowManager = nil then
    GWindowManager := TfrmWindowManager.Create(AOwner);
  if GWindowManager.WindowState = wsMinimized then
    GWindowManager.WindowState := wsNormal;
  GWindowManager.RefreshList;
  GWindowManager.Show;
  GWindowManager.BringToFront;
  GWindowManager.SetFocus;
end;

{ TfrmWindowManager }

constructor TfrmWindowManager.Create(AOwner: TComponent);
var
  TopBar, BottomBar: TPanel;
  Btn: TButton;
begin
  inherited CreateNew(AOwner, 1);
  Caption := MNoteUI('Gerenciador de Janelas Abertas');
  Position := poScreenCenter;
  Width := 680;
  Height := 420;
  Constraints.MinWidth := 560;
  Constraints.MinHeight := 320;
  OnActivate := @FormActivateHandler;
  OnClose := @FormCloseHandler;

  TopBar := TPanel.Create(Self);
  TopBar.Parent := Self;
  TopBar.Align := alTop;
  TopBar.Height := 40;
  TopBar.BevelOuter := bvNone;

  FChkVisibleOnly := TCheckBox.Create(Self);
  FChkVisibleOnly.Parent := TopBar;
  FChkVisibleOnly.Caption := MNoteUI('Mostrar apenas janelas visíveis');
  FChkVisibleOnly.Checked := True;
  FChkVisibleOnly.SetBounds(12, 10, 240, 22);
  FChkVisibleOnly.OnChange := @ChkVisibleOnlyChange;

  Btn := TButton.Create(Self);
  Btn.Parent := TopBar;
  Btn.Caption := MNoteUI('Atualizar');
  Btn.SetBounds(572, 6, 94, 28);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @BtnRefreshClick;

  FList := TListView.Create(Self);
  FList.Parent := Self;
  FList.Align := alClient;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.OnDblClick := @ListDblClick;

  with FList.Columns.Add do
  begin
    Caption := MNoteUI('Título');
    Width := 250;
  end;
  with FList.Columns.Add do
  begin
    Caption := MNoteUI('Classe');
    Width := 150;
  end;
  with FList.Columns.Add do
  begin
    Caption := MNoteUI('Estado');
    Width := 95;
  end;
  with FList.Columns.Add do
  begin
    Caption := MNoteUI('Posição / Tamanho');
    Width := 155;
  end;

  BottomBar := TPanel.Create(Self);
  BottomBar.Parent := Self;
  BottomBar.Align := alBottom;
  BottomBar.Height := 48;
  BottomBar.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomBar;
  Btn.Caption := MNoteUI('Trazer para Frente');
  Btn.SetBounds(12, 9, 145, 30);
  Btn.OnClick := @BtnBringFrontClick;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomBar;
  Btn.Caption := MNoteUI('Centralizar');
  Btn.SetBounds(165, 9, 110, 30);
  Btn.OnClick := @BtnCenterClick;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomBar;
  Btn.Caption := MNoteUI('Fechar Janela');
  Btn.SetBounds(283, 9, 115, 30);
  Btn.OnClick := @BtnCloseWindowClick;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomBar;
  Btn.Caption := MNoteUI('Fechar');
  Btn.SetBounds(572, 9, 94, 30);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @BtnCloseManagerClick;

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 1200;
  FTimer.OnTimer := @TimerTick;
  FTimer.Enabled := True;

  MNoteApplyVisualIdentity(Self);
  RefreshList;
end;

procedure TfrmWindowManager.RefreshList;
var
  I: Integer;
  Frm, SelectedFrm: TForm;
  Item: TListItem;
  StateStr: string;
begin
  SelectedFrm := SelectedTargetForm;
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    for I := 0 to Screen.FormCount - 1 do
    begin
      Frm := Screen.Forms[I];
      if Frm = Self then
        Continue;
      if FChkVisibleOnly.Checked and (not Frm.Visible) then
        Continue;

      Item := FList.Items.Add;
      if Trim(Frm.Caption) <> '' then
        Item.Caption := Frm.Caption
      else
        Item.Caption := '(' + Frm.Name + ')';

      Item.SubItems.Add(Frm.ClassName);

      if not Frm.Visible then
        StateStr := MNoteUI('Oculta')
      else if Frm.WindowState = wsMinimized then
        StateStr := MNoteUI('Minimizada')
      else if Frm.WindowState = wsMaximized then
        StateStr := MNoteUI('Maximizada')
      else
        StateStr := MNoteUI('Visível');
      Item.SubItems.Add(StateStr);

      Item.SubItems.Add(Format('%d,%d (%dx%d)', [Frm.Left, Frm.Top, Frm.Width, Frm.Height]));
      Item.Data := Frm;

      if Frm = SelectedFrm then
        Item.Selected := True;
    end;
  finally
    FList.Items.EndUpdate;
  end;
end;

function TfrmWindowManager.SelectedTargetForm: TForm;
var
  I: Integer;
  Cand: TForm;
begin
  Result := nil;
  if (FList.Selected = nil) or (FList.Selected.Data = nil) then
    Exit;
  Cand := TForm(FList.Selected.Data);
  for I := 0 to Screen.FormCount - 1 do
    if Screen.Forms[I] = Cand then
      Exit(Cand);
end;

procedure TfrmWindowManager.BtnRefreshClick(Sender: TObject);
begin
  RefreshList;
end;

procedure TfrmWindowManager.BtnBringFrontClick(Sender: TObject);
var
  Frm: TForm;
begin
  Frm := SelectedTargetForm;
  if Frm = nil then
    Exit;
  if Frm.WindowState = wsMinimized then
    Frm.WindowState := wsNormal;
  Frm.Show;
  Frm.BringToFront;
  Frm.SetFocus;
end;

procedure TfrmWindowManager.BtnCenterClick(Sender: TObject);
var
  Frm: TForm;
  Area: TRect;
begin
  Frm := SelectedTargetForm;
  if Frm = nil then
    Exit;
  if Frm.WindowState = wsMinimized then
    Frm.WindowState := wsNormal;
  if Application.MainForm <> nil then
    Area := Application.MainForm.Monitor.WorkareaRect
  else
    Area := Screen.PrimaryMonitor.WorkareaRect;

  Frm.Left := Area.Left + ((Area.Right - Area.Left) - Frm.Width) div 2;
  Frm.Top := Area.Top + ((Area.Bottom - Area.Top) - Frm.Height) div 2;
  Frm.Show;
  Frm.BringToFront;
  Frm.SetFocus;
  RefreshList;
end;

procedure TfrmWindowManager.BtnCloseWindowClick(Sender: TObject);
var
  Frm: TForm;
begin
  Frm := SelectedTargetForm;
  if (Frm = nil) or (Frm = Application.MainForm) then
    Exit;
  Frm.Close;
  RefreshList;
end;

procedure TfrmWindowManager.BtnCloseManagerClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmWindowManager.ListDblClick(Sender: TObject);
begin
  BtnBringFrontClick(Sender);
end;

procedure TfrmWindowManager.ChkVisibleOnlyChange(Sender: TObject);
begin
  RefreshList;
end;

procedure TfrmWindowManager.TimerTick(Sender: TObject);
begin
  if Visible then
    RefreshList;
end;

procedure TfrmWindowManager.FormActivateHandler(Sender: TObject);
begin
  RefreshList;
end;

procedure TfrmWindowManager.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  FTimer.Enabled := False;
  CloseAction := caFree;
  if GWindowManager = Self then
    GWindowManager := nil;
end;

end.
