unit mnote_cmd_window;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  mnote_terminal_panel;

type
  { TfrmPromptCMD }

  TfrmPromptCMD = class(TForm)
  private
    FTerminal: TMNoteTerminalPanel;
    FEdDir: TEdit;
    FBtnApplyDir: TButton;
    procedure ApplyDirClick(Sender: TObject);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetWorkingDirectory(const ADir: string);
  end;

procedure ShowPromptCMDWindow(AOwner: TComponent; const AWorkingDir: string);

implementation

uses mnote_i18n,
  mnote_visual_identity;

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
end;

{ TfrmPromptCMD }

constructor TfrmPromptCMD.Create(AOwner: TComponent);
var
  TopBar, HostPanel: TPanel;
  Lbl: TLabel;
begin
  inherited CreateNew(AOwner, 1);
  Caption := MNoteUI('Prompt CMD');
  Position := poScreenCenter;
  Width := 780;
  Height := 480;
  Constraints.MinWidth := 560;
  Constraints.MinHeight := 320;
  OnClose := @FormCloseHandler;

  TopBar := TPanel.Create(Self);
  TopBar.Parent := Self;
  TopBar.Align := alTop;
  TopBar.Height := 38;
  TopBar.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopBar;
  Lbl.Caption := MNoteUI('Diretório:');
  Lbl.SetBounds(10, 11, 58, 16);

  FEdDir := TEdit.Create(Self);
  FEdDir.Parent := TopBar;
  FEdDir.SetBounds(72, 7, 588, 24);
  FEdDir.Anchors := [akLeft, akTop, akRight];
  FEdDir.Text := GetCurrentDir;

  FBtnApplyDir := TButton.Create(Self);
  FBtnApplyDir.Parent := TopBar;
  FBtnApplyDir.Caption := MNoteUI('Aplicar Pasta');
  FBtnApplyDir.SetBounds(668, 6, 100, 26);
  FBtnApplyDir.Anchors := [akTop, akRight];
  FBtnApplyDir.OnClick := @ApplyDirClick;

  HostPanel := TPanel.Create(Self);
  HostPanel.Parent := Self;
  HostPanel.Align := alClient;
  HostPanel.BevelOuter := bvNone;

  FTerminal := TMNoteTerminalPanel.Create(Self);
  FTerminal.Initialize(HostPanel, GetCurrentDir);

  MNoteApplyVisualIdentity(Self);
end;

destructor TfrmPromptCMD.Destroy;
begin
  if FTerminal <> nil then
    FTerminal.Cancel;
  inherited Destroy;
end;

procedure TfrmPromptCMD.SetWorkingDirectory(const ADir: string);
begin
  if (Trim(ADir) <> '') and DirectoryExists(ADir) then
  begin
    FEdDir.Text := ADir;
    FTerminal.SetWorkingDirectory(ADir);
  end;
end;

procedure TfrmPromptCMD.ApplyDirClick(Sender: TObject);
begin
  if DirectoryExists(Trim(FEdDir.Text)) then
    FTerminal.SetWorkingDirectory(Trim(FEdDir.Text))
  else
    ShowMessage(MNoteUI('Diretório não encontrado: ') + Trim(FEdDir.Text));
end;

procedure TfrmPromptCMD.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  if FTerminal <> nil then
    FTerminal.Cancel;
  CloseAction := caFree;
  if GPromptCMDWindow = Self then
    GPromptCMDWindow := nil;
end;

end.
