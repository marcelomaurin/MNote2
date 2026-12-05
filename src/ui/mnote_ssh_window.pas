unit mnote_ssh_window;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  ComCtrls, Menus, LCLType, Process, fpjson, jsonparser,
  SynEdit, setmain;

type
  TSSHOpenRemoteFileEvent = procedure(const ARemotePath, AContent,
    AHost: string; APort: Integer; const AUser: string; AAuthMethod: Integer;
    const APass, AKeyFile: string) of object;

  { TSSHProfile }

  TSSHProfile = class
  public
    Name: string;
    Host: string;
    Port: Integer;
    Username: string;
    AuthMethod: Integer; // 0 = password, 1 = key
    Password: string;
    KeyFile: string;
    RemoteDir: string;
    LocalDir: string;
  end;

  { TfrmSSHManager }

  TfrmSSHManager = class(TForm)
  private
    // Left sidebar
    FPnlSidebar: TPanel;
    FCbProfiles: TComboBox;
    FBtnSaveProfile: TButton;
    FBtnSaveAsProfile: TButton;
    FBtnDeleteProfile: TButton;
    FBtnConnect: TButton;
    FBtnDisconnect: TButton;
    FLblConnStatus: TLabel;

    // Main PageControl
    FPC: TPageControl;
    FTSLogin, FTSSFTP, FTSEditor, FTSTerminal: TTabSheet;

    // Tab 1: Login
    FEdHost, FEdPort, FEdUser, FEdPass, FEdKeyFile, FEdInitRemoteDir: TEdit;
    FCbAuthMethod: TComboBox;
    FBtnBrowseKey: TButton;
    FLogMemo: TMemo;
    FOpenKeyDlg: TOpenDialog;

    // Tab 2: SFTP/SCP Dual Pane
    FEdLocalDir, FEdLocalFilter: TEdit;
    FLVLocal: TListView;
    FEdRemoteDir, FEdRemoteFilter: TEdit;
    FLVRemote: TListView;
    FBtnUpload, FBtnDownload, FBtnEditRemote: TButton;
    FBtnRemoteMkdir, FBtnRemoteRename, FBtnRemoteDelete: TButton;
    FLblSFTPStatus: TLabel;

    // Tab 3: Remote Editor
    FLblRemoteFile: TLabel;
    FBtnSaveRemote, FBtnReloadRemote: TButton;
    FRemoteEditor: TSynEdit;
    FCurrentRemoteFile: string;

    // Tab 4: Remote Terminal
    FTermConsole: TMemo;
    FTermDir: string;
    FTermPromptPos: Integer;
    FTermHistory: TStringList;
    FTermHistIdx: Integer;

    // State
    FProfiles: TList;
    FConnected: Boolean;
    FLocalDir: string;
    FRemoteDir: string;
    FSSHExe: string;
    FSCPExe: string;
    FOnOpenRemoteFile: TSSHOpenRemoteFileEvent;

    procedure BuildUI;
    function FindOpenSSHExe(const AName: string): string;
    function ShellQuote(const S: string): string;
    function ProfilesFilePath: string;
    procedure LoadProfiles;
    procedure SaveProfiles;
    procedure RefreshProfilesCombo(const ASelectName: string = '');
    procedure ApplyProfileToFields(P: TSSHProfile);
    function ReadProfileFromFields(const AName: string): TSSHProfile;
    procedure LogMsg(const AMsg: string);

    function RunSSHProc(const AExe: string; AParams: TStrings; const AStdin: string;
      out AStdOut, AStdErr: string; out AExitCode: Integer): Boolean;
    function ExecSSH(const ARemoteCmd, AStdin: string;
      out AStdOut, AStdErr: string): Boolean;
    function ExecSCP(const ASrc, ADst: string; out AErr: string): Boolean;

    // Local & Remote helpers
    procedure RefreshLocalList;
    procedure RefreshRemoteList;
    procedure UpdateConnUI;
    procedure OpenRemoteFileInEditor(const ARemotePath: string);

    // Terminal helpers
    procedure WriteTermPrompt(ANewLineFirst: Boolean = True);
    function CurrentTermCmd: string;
    procedure ReplaceTermCmd(const ACmd: string);
    procedure MoveTermCaretEnd;
    procedure RunRemoteTerminalCmd(const ACmd: string);

    // Events
    procedure CbProfilesChange(Sender: TObject);
    procedure BtnSaveProfileClick(Sender: TObject);
    procedure BtnSaveAsProfileClick(Sender: TObject);
    procedure BtnDeleteProfileClick(Sender: TObject);
    procedure BtnConnectClick(Sender: TObject);
    procedure BtnDisconnectClick(Sender: TObject);
    procedure BtnBrowseKeyClick(Sender: TObject);
    procedure LocalUpClick(Sender: TObject);
    procedure LocalRefreshClick(Sender: TObject);
    procedure LocalMkdirClick(Sender: TObject);
    procedure LocalFilterChange(Sender: TObject);
    procedure LVLocalDblClick(Sender: TObject);
    procedure RemoteUpClick(Sender: TObject);
    procedure RemoteHomeClick(Sender: TObject);
    procedure RemoteRefreshClick(Sender: TObject);
    procedure RemoteFilterChange(Sender: TObject);
    procedure LVRemoteDblClick(Sender: TObject);
    procedure BtnUploadClick(Sender: TObject);
    procedure BtnDownloadClick(Sender: TObject);
    procedure BtnEditRemoteClick(Sender: TObject);
    procedure BtnRemoteMkdirClick(Sender: TObject);
    procedure BtnRemoteRenameClick(Sender: TObject);
    procedure BtnRemoteDeleteClick(Sender: TObject);
    procedure BtnSaveRemoteClick(Sender: TObject);
    procedure BtnReloadRemoteClick(Sender: TObject);
    procedure RemoteEditorKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TermKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TermKeyPress(Sender: TObject; var Key: char);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetInitialLocalDir(const ADir: string);
    property OnOpenRemoteFile: TSSHOpenRemoteFileEvent read FOnOpenRemoteFile write FOnOpenRemoteFile;
  end;

procedure ShowSSHManagerWindow(AOwner: TComponent; const ALocalDir: string;
  AOnOpenRemote: TSSHOpenRemoteFileEvent = nil);

function SaveRemoteFileOverSSH(const AHost: string; APort: Integer;
  const AUser: string; AAuthMethod: Integer;
  const APass, AKeyFile, ARemotePath, AContent: string;
  out AErr: string): Boolean;

implementation

uses
  mnote_i18n;

var
  GSSHWindow: TfrmSSHManager = nil;

procedure ShowSSHManagerWindow(AOwner: TComponent; const ALocalDir: string;
  AOnOpenRemote: TSSHOpenRemoteFileEvent);
begin
  if GSSHWindow = nil then
    GSSHWindow := TfrmSSHManager.Create(AOwner);
  if Assigned(AOnOpenRemote) then
    GSSHWindow.OnOpenRemoteFile := AOnOpenRemote;
  if (Trim(ALocalDir) <> '') and DirectoryExists(ALocalDir) then
    GSSHWindow.SetInitialLocalDir(ALocalDir);
  if GSSHWindow.WindowState = wsMinimized then
    GSSHWindow.WindowState := wsNormal;
  GSSHWindow.Show;
  GSSHWindow.BringToFront;
  GSSHWindow.SetFocus;
end;

function FindOpenSSHBinary(const AName: string): string;
var
  SysRoot, Candidate: string;
begin
  {$IFDEF WINDOWS}
  SysRoot := GetEnvironmentVariable('SystemRoot');
  if SysRoot = '' then SysRoot := 'C:\Windows';
  Candidate := IncludeTrailingPathDelimiter(SysRoot) + 'System32\OpenSSH\' + AName + '.exe';
  if FileExists(Candidate) then Exit(Candidate);
  Candidate := IncludeTrailingPathDelimiter(SysRoot) + 'SysNative\OpenSSH\' + AName + '.exe';
  if FileExists(Candidate) then Exit(Candidate);
  Result := ExeSearch(AName + '.exe', GetEnvironmentVariable('PATH'));
  if Result = '' then Result := AName + '.exe';
  {$ELSE}
  Result := ExeSearch(AName, GetEnvironmentVariable('PATH'));
  if Result = '' then Result := AName;
  {$ENDIF}
end;

function PosixShellQuote(const S: string): string;
begin
  Result := '''' + StringReplace(S, '''', '''\''''''', [rfReplaceAll]) + '''';
end;

function RunSSHProcDirect(const AExe: string; AParams: TStrings;
  const APassword, AStdin: string; out AStdOut, AStdErr: string;
  out AExitCode: Integer): Boolean;
var
  Proc: TProcess;
  I, N: Integer;
  Buf: array[0..4095] of Byte;
  OutMS, ErrMS: TMemoryStream;
  OldCursor: TCursor;
begin
  AStdOut := '';
  AStdErr := '';
  AExitCode := -1;

  Proc := TProcess.Create(nil);
  OutMS := TMemoryStream.Create;
  ErrMS := TMemoryStream.Create;
  OldCursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  try
    Proc.Executable := AExe;
    for I := 0 to AParams.Count - 1 do
      Proc.Parameters.Add(AParams[I]);
    Proc.Options := [poUsePipes, poNoConsole];

    for I := 1 to GetEnvironmentVariableCount do
      Proc.Environment.Add(GetEnvironmentString(I));

    if APassword <> '' then
    begin
      Proc.Environment.Values['MNOTE_SSH_ASKPASS'] := '1';
      Proc.Environment.Values['MNOTE_SSH_PASS'] := APassword;
      Proc.Environment.Values['SSH_ASKPASS'] := Application.ExeName;
      Proc.Environment.Values['SSH_ASKPASS_REQUIRE'] := 'force';
      Proc.Environment.Values['DISPLAY'] := '1';
    end;

    Proc.Execute;

    if Length(AStdin) > 0 then
      Proc.Input.Write(AStdin[1], Length(AStdin));
    Proc.CloseInput;

    while Proc.Running do
    begin
      while Proc.Output.NumBytesAvailable > 0 do
      begin
        N := Proc.Output.Read(Buf, SizeOf(Buf));
        if N > 0 then OutMS.Write(Buf, N);
      end;
      while Proc.Stderr.NumBytesAvailable > 0 do
      begin
        N := Proc.Stderr.Read(Buf, SizeOf(Buf));
        if N > 0 then ErrMS.Write(Buf, N);
      end;
      Sleep(10);
      Application.ProcessMessages;
    end;
    while Proc.Output.NumBytesAvailable > 0 do
    begin
      N := Proc.Output.Read(Buf, SizeOf(Buf));
      if N > 0 then OutMS.Write(Buf, N);
    end;
    while Proc.Stderr.NumBytesAvailable > 0 do
    begin
      N := Proc.Stderr.Read(Buf, SizeOf(Buf));
      if N > 0 then ErrMS.Write(Buf, N);
    end;

    AExitCode := Proc.ExitStatus;
    SetString(AStdOut, PAnsiChar(OutMS.Memory), OutMS.Size);
    SetString(AStdErr, PAnsiChar(ErrMS.Memory), ErrMS.Size);
    Result := (AExitCode = 0);
  finally
    Screen.Cursor := OldCursor;
    ErrMS.Free;
    OutMS.Free;
    Proc.Free;
  end;
end;

function SaveRemoteFileOverSSH(const AHost: string; APort: Integer;
  const AUser: string; AAuthMethod: Integer;
  const APass, AKeyFile, ARemotePath, AContent: string;
  out AErr: string): Boolean;
var
  Params: TStringList;
  StdOutStr: string;
  ExitCode: Integer;
begin
  Params := TStringList.Create;
  try
    if APort <= 0 then APort := 22;
    Params.Add('-p');
    Params.Add(IntToStr(APort));
    Params.Add('-o');
    Params.Add('StrictHostKeyChecking=no');
    Params.Add('-o');
    Params.Add('ConnectTimeout=15');
    if (AAuthMethod = 1) and (Trim(AKeyFile) <> '') then
    begin
      Params.Add('-i');
      Params.Add(Trim(AKeyFile));
    end;
    Params.Add(Trim(AUser) + '@' + Trim(AHost));
    Params.Add('cat > ' + PosixShellQuote(ARemotePath));

    Result := RunSSHProcDirect(FindOpenSSHBinary('ssh'), Params, APass,
      AContent, StdOutStr, AErr, ExitCode);
    if (not Result) and (Trim(AErr) = '') then
      AErr := Trim(StdOutStr);
  finally
    Params.Free;
  end;
end;

function FormatSizeStr(ASize: Int64): string;
begin
  if ASize < 1024 then
    Result := IntToStr(ASize) + ' B'
  else if ASize < 1024 * 1024 then
    Result := Format('%.1f KB', [ASize / 1024.0])
  else
    Result := Format('%.1f MB', [ASize / (1024.0 * 1024.0)]);
end;

function PosixJoin(const ADir, AName: string): string;
begin
  if (ADir = '') or (ADir = '/') then
    Result := '/' + AName
  else if ADir[Length(ADir)] = '/' then
    Result := ADir + AName
  else
    Result := ADir + '/' + AName;
end;

function PosixParent(const ADir: string): string;
var
  S: string;
  P: Integer;
begin
  S := ADir;
  while (Length(S) > 1) and (S[Length(S)] = '/') do
    Delete(S, Length(S), 1);
  if (S = '') or (S = '/') then
    Exit('/');
  P := LastDelimiter('/', S);
  if P <= 1 then
    Result := '/'
  else
    Result := Copy(S, 1, P - 1);
end;

{ TfrmSSHManager }

constructor TfrmSSHManager.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
  Caption := 'Gerenciador SSH / SFTP — MNote2';
  Width := 1120;
  Height := 700;
  Position := poScreenCenter;
  Constraints.MinWidth := 840;
  Constraints.MinHeight := 520;
  OnClose := @FormCloseHandler;

  FProfiles := TList.Create;
  FTermHistory := TStringList.Create;
  FTermHistIdx := -1;
  FConnected := False;
  FLocalDir := GetCurrentDir;
  FRemoteDir := '/';
  FTermDir := '~';

  FSSHExe := FindOpenSSHExe('ssh');
  FSCPExe := FindOpenSSHExe('scp');

  BuildUI;
  LoadProfiles;
  RefreshLocalList;
  UpdateConnUI;
end;

destructor TfrmSSHManager.Destroy;
var
  I: Integer;
begin
  for I := 0 to FProfiles.Count - 1 do
    TObject(FProfiles[I]).Free;
  FProfiles.Free;
  FTermHistory.Free;
  inherited Destroy;
end;

function TfrmSSHManager.FindOpenSSHExe(const AName: string): string;
begin
  Result := FindOpenSSHBinary(AName);
end;

function TfrmSSHManager.ShellQuote(const S: string): string;
begin
  Result := PosixShellQuote(S);
end;

procedure TfrmSSHManager.BuildUI;
var
  Lbl: TLabel;
  GbSrv, GbAuth: TGroupBox;
  PnlSFTPLocal, PnlSFTPRemote, PnlSFTPCenter: TPanel;
  PnlLocalBar, PnlRemoteBar, PnlEditorBar: TPanel;
  SplitSFTP: TSplitter;
  Col: TListColumn;
  B: TButton;
begin
  // Left Sidebar
  FPnlSidebar := TPanel.Create(Self);
  FPnlSidebar.Parent := Self;
  FPnlSidebar.Align := alLeft;
  FPnlSidebar.Width := 190;
  FPnlSidebar.BevelOuter := bvNone;
  FPnlSidebar.Color := RGBToColor(241, 245, 249);

  Lbl := TLabel.Create(FPnlSidebar);
  Lbl.Parent := FPnlSidebar;
  Lbl.Caption := 'Perfis SSH';
  Lbl.Font.Style := [fsBold];
  Lbl.SetBounds(12, 12, 160, 18);

  FCbProfiles := TComboBox.Create(FPnlSidebar);
  FCbProfiles.Parent := FPnlSidebar;
  FCbProfiles.Style := csDropDownList;
  FCbProfiles.SetBounds(12, 34, 166, 24);
  FCbProfiles.OnChange := @CbProfilesChange;

  FBtnSaveProfile := TButton.Create(FPnlSidebar);
  FBtnSaveProfile.Parent := FPnlSidebar;
  FBtnSaveProfile.Caption := 'Salvar Perfil';
  FBtnSaveProfile.SetBounds(12, 68, 166, 28);
  FBtnSaveProfile.OnClick := @BtnSaveProfileClick;

  FBtnSaveAsProfile := TButton.Create(FPnlSidebar);
  FBtnSaveAsProfile.Parent := FPnlSidebar;
  FBtnSaveAsProfile.Caption := 'Salvar Como...';
  FBtnSaveAsProfile.SetBounds(12, 102, 166, 28);
  FBtnSaveAsProfile.OnClick := @BtnSaveAsProfileClick;

  FBtnDeleteProfile := TButton.Create(FPnlSidebar);
  FBtnDeleteProfile.Parent := FPnlSidebar;
  FBtnDeleteProfile.Caption := 'Excluir Perfil';
  FBtnDeleteProfile.SetBounds(12, 136, 166, 28);
  FBtnDeleteProfile.OnClick := @BtnDeleteProfileClick;

  FBtnConnect := TButton.Create(FPnlSidebar);
  FBtnConnect.Parent := FPnlSidebar;
  FBtnConnect.Caption := 'Conectar SSH';
  FBtnConnect.Font.Style := [fsBold];
  FBtnConnect.SetBounds(12, 190, 166, 34);
  FBtnConnect.OnClick := @BtnConnectClick;

  FBtnDisconnect := TButton.Create(FPnlSidebar);
  FBtnDisconnect.Parent := FPnlSidebar;
  FBtnDisconnect.Caption := 'Desconectar';
  FBtnDisconnect.SetBounds(12, 230, 166, 30);
  FBtnDisconnect.OnClick := @BtnDisconnectClick;

  FLblConnStatus := TLabel.Create(FPnlSidebar);
  FLblConnStatus.Parent := FPnlSidebar;
  FLblConnStatus.Caption := 'Desconectado';
  FLblConnStatus.Font.Color := clMaroon;
  FLblConnStatus.WordWrap := True;
  FLblConnStatus.SetBounds(12, 272, 166, 48);

  // Main PageControl
  FPC := TPageControl.Create(Self);
  FPC.Parent := Self;
  FPC.Align := alClient;

  FTSLogin    := TTabSheet.Create(FPC); FTSLogin.PageControl := FPC;    FTSLogin.Caption := 'Conexão (Login)';
  FTSSFTP     := TTabSheet.Create(FPC); FTSSFTP.PageControl := FPC;     FTSSFTP.Caption := 'Arquivos (SFTP)';
  FTSEditor   := TTabSheet.Create(FPC); FTSEditor.PageControl := FPC;   FTSEditor.Caption := 'Editor Remoto';
  { Arquivos remotos abrem no editor principal do MNote2 (OnOpenRemoteFile);
    a aba Editor Remoto fica oculta. }
  FTSEditor.TabVisible := False;
  FTSTerminal := TTabSheet.Create(FPC); FTSTerminal.PageControl := FPC; FTSTerminal.Caption := 'Terminal Remoto (SSH)';

  // ==================== TAB 1: LOGIN ====================
  GbSrv := TGroupBox.Create(FTSLogin);
  GbSrv.Parent := FTSLogin;
  GbSrv.Caption := 'Servidor';
  GbSrv.SetBounds(14, 12, 410, 140);

  Lbl := TLabel.Create(GbSrv); Lbl.Parent := GbSrv; Lbl.Caption := 'Host / IP:'; Lbl.SetBounds(14, 24, 80, 16);
  FEdHost := TEdit.Create(GbSrv); FEdHost.Parent := GbSrv; FEdHost.SetBounds(110, 20, 280, 24);

  Lbl := TLabel.Create(GbSrv); Lbl.Parent := GbSrv; Lbl.Caption := 'Porta SSH:'; Lbl.SetBounds(14, 58, 80, 16);
  FEdPort := TEdit.Create(GbSrv); FEdPort.Parent := GbSrv; FEdPort.SetBounds(110, 54, 80, 24); FEdPort.Text := '22';

  Lbl := TLabel.Create(GbSrv); Lbl.Parent := GbSrv; Lbl.Caption := 'Pasta Remota:'; Lbl.SetBounds(14, 92, 90, 16);
  FEdInitRemoteDir := TEdit.Create(GbSrv); FEdInitRemoteDir.Parent := GbSrv; FEdInitRemoteDir.SetBounds(110, 88, 280, 24);
  FEdInitRemoteDir.Text := '/var/www/html';

  GbAuth := TGroupBox.Create(FTSLogin);
  GbAuth.Parent := FTSLogin;
  GbAuth.Caption := 'Autenticação';
  GbAuth.SetBounds(438, 12, 450, 160);

  Lbl := TLabel.Create(GbAuth); Lbl.Parent := GbAuth; Lbl.Caption := 'Usuário:'; Lbl.SetBounds(14, 24, 80, 16);
  FEdUser := TEdit.Create(GbAuth); FEdUser.Parent := GbAuth; FEdUser.SetBounds(115, 20, 315, 24); FEdUser.Text := 'root';

  Lbl := TLabel.Create(GbAuth); Lbl.Parent := GbAuth; Lbl.Caption := 'Método:'; Lbl.SetBounds(14, 58, 80, 16);
  FCbAuthMethod := TComboBox.Create(GbAuth); FCbAuthMethod.Parent := GbAuth;
  FCbAuthMethod.Style := csDropDownList;
  FCbAuthMethod.Items.Add('Senha (password)');
  FCbAuthMethod.Items.Add('Chave Privada (key)');
  FCbAuthMethod.ItemIndex := 0;
  FCbAuthMethod.SetBounds(115, 54, 315, 24);

  Lbl := TLabel.Create(GbAuth); Lbl.Parent := GbAuth; Lbl.Caption := 'Senha:'; Lbl.SetBounds(14, 92, 80, 16);
  FEdPass := TEdit.Create(GbAuth); FEdPass.Parent := GbAuth; FEdPass.SetBounds(115, 88, 315, 24);
  FEdPass.PasswordChar := '*';

  Lbl := TLabel.Create(GbAuth); Lbl.Parent := GbAuth; Lbl.Caption := 'Chave (.pem):'; Lbl.SetBounds(14, 124, 90, 16);
  FEdKeyFile := TEdit.Create(GbAuth); FEdKeyFile.Parent := GbAuth; FEdKeyFile.SetBounds(115, 120, 230, 24);
  FBtnBrowseKey := TButton.Create(GbAuth); FBtnBrowseKey.Parent := GbAuth;
  FBtnBrowseKey.Caption := '...'; FBtnBrowseKey.SetBounds(352, 119, 78, 25);
  FBtnBrowseKey.OnClick := @BtnBrowseKeyClick;

  FOpenKeyDlg := TOpenDialog.Create(Self);
  FOpenKeyDlg.Title := 'Selecionar chave privada SSH';
  FOpenKeyDlg.Filter := 'Chaves SSH (*.pem;*.key;*)|*.*';

  FLogMemo := TMemo.Create(FTSLogin);
  FLogMemo.Parent := FTSLogin;
  FLogMemo.SetBounds(14, 184, 874, 440);
  FLogMemo.Anchors := [akLeft, akTop, akRight, akBottom];
  FLogMemo.ReadOnly := True;
  FLogMemo.ScrollBars := ssVertical;
  FLogMemo.Font.Name := 'Consolas';
  FLogMemo.Font.Size := 9;

  // ==================== TAB 2: DUAL PANE ====================
  FLblSFTPStatus := TLabel.Create(FTSSFTP);
  FLblSFTPStatus.Parent := FTSSFTP;
  FLblSFTPStatus.Align := alBottom;
  FLblSFTPStatus.Height := 22;
  FLblSFTPStatus.Caption := ' Conecte ao servidor SSH para navegar e transferir arquivos.';

  PnlSFTPCenter := TPanel.Create(FTSSFTP);
  PnlSFTPCenter.Parent := FTSSFTP;
  PnlSFTPCenter.Align := alBottom;
  PnlSFTPCenter.Height := 42;
  PnlSFTPCenter.BevelOuter := bvNone;
  PnlSFTPCenter.Color := RGBToColor(241, 245, 249);

  FBtnUpload := TButton.Create(PnlSFTPCenter);
  FBtnUpload.Parent := PnlSFTPCenter;
  FBtnUpload.Caption := 'Upload ->';
  FBtnUpload.SetBounds(8, 8, 95, 26);
  FBtnUpload.OnClick := @BtnUploadClick;

  FBtnDownload := TButton.Create(PnlSFTPCenter);
  FBtnDownload.Parent := PnlSFTPCenter;
  FBtnDownload.Caption := '<- Download';
  FBtnDownload.SetBounds(109, 8, 105, 26);
  FBtnDownload.OnClick := @BtnDownloadClick;

  FBtnEditRemote := TButton.Create(PnlSFTPCenter);
  FBtnEditRemote.Parent := PnlSFTPCenter;
  FBtnEditRemote.Caption := 'Editar Remoto';
  FBtnEditRemote.SetBounds(226, 8, 115, 26);
  FBtnEditRemote.OnClick := @BtnEditRemoteClick;

  FBtnRemoteMkdir := TButton.Create(PnlSFTPCenter);
  FBtnRemoteMkdir.Parent := PnlSFTPCenter;
  FBtnRemoteMkdir.Caption := 'Nova Pasta Remota';
  FBtnRemoteMkdir.SetBounds(348, 8, 130, 26);
  FBtnRemoteMkdir.OnClick := @BtnRemoteMkdirClick;

  FBtnRemoteRename := TButton.Create(PnlSFTPCenter);
  FBtnRemoteRename.Parent := PnlSFTPCenter;
  FBtnRemoteRename.Caption := 'Renomear';
  FBtnRemoteRename.SetBounds(484, 8, 85, 26);
  FBtnRemoteRename.OnClick := @BtnRemoteRenameClick;

  FBtnRemoteDelete := TButton.Create(PnlSFTPCenter);
  FBtnRemoteDelete.Parent := PnlSFTPCenter;
  FBtnRemoteDelete.Caption := 'Excluir Remoto';
  FBtnRemoteDelete.SetBounds(575, 8, 110, 26);
  FBtnRemoteDelete.OnClick := @BtnRemoteDeleteClick;

  // Local Pane
  PnlSFTPLocal := TPanel.Create(FTSSFTP);
  PnlSFTPLocal.Parent := FTSSFTP;
  PnlSFTPLocal.Align := alLeft;
  PnlSFTPLocal.Width := 440;
  PnlSFTPLocal.BevelOuter := bvNone;

  PnlLocalBar := TPanel.Create(PnlSFTPLocal);
  PnlLocalBar.Parent := PnlSFTPLocal;
  PnlLocalBar.Align := alTop;
  PnlLocalBar.Height := 58;
  PnlLocalBar.BevelOuter := bvNone;

  Lbl := TLabel.Create(PnlLocalBar); Lbl.Parent := PnlLocalBar;
  Lbl.Caption := 'Arquivos Locais'; Lbl.Font.Style := [fsBold];
  Lbl.Font.Color := RGBToColor(30, 64, 175);
  Lbl.SetBounds(6, 4, 120, 16);

  FEdLocalFilter := TEdit.Create(PnlLocalBar);
  FEdLocalFilter.Parent := PnlLocalBar;
  FEdLocalFilter.TextHint := 'Filtrar...';
  FEdLocalFilter.SetBounds(270, 2, 162, 22);
  FEdLocalFilter.Anchors := [akTop, akRight];
  FEdLocalFilter.OnChange := @LocalFilterChange;

  B := TButton.Create(PnlLocalBar); B.Parent := PnlLocalBar; B.Caption := '..';
  B.SetBounds(6, 28, 30, 24); B.OnClick := @LocalUpClick;
  B := TButton.Create(PnlLocalBar); B.Parent := PnlLocalBar; B.Caption := 'Atual.';
  B.SetBounds(40, 28, 52, 24); B.OnClick := @LocalRefreshClick;
  B := TButton.Create(PnlLocalBar); B.Parent := PnlLocalBar; B.Caption := '+Pasta';
  B.SetBounds(96, 28, 54, 24); B.OnClick := @LocalMkdirClick;

  FEdLocalDir := TEdit.Create(PnlLocalBar);
  FEdLocalDir.Parent := PnlLocalBar;
  FEdLocalDir.SetBounds(154, 29, 278, 22);
  FEdLocalDir.Anchors := [akLeft, akTop, akRight];

  FLVLocal := TListView.Create(PnlSFTPLocal);
  FLVLocal.Parent := PnlSFTPLocal;
  FLVLocal.Align := alClient;
  FLVLocal.ViewStyle := vsReport;
  FLVLocal.ReadOnly := True;
  FLVLocal.RowSelect := True;
  FLVLocal.MultiSelect := True;
  Col := FLVLocal.Columns.Add; Col.Caption := 'Nome'; Col.Width := 250;
  Col := FLVLocal.Columns.Add; Col.Caption := 'Tamanho'; Col.Width := 90;
  Col := FLVLocal.Columns.Add; Col.Caption := 'Tipo'; Col.Width := 80;
  FLVLocal.OnDblClick := @LVLocalDblClick;

  SplitSFTP := TSplitter.Create(FTSSFTP);
  SplitSFTP.Parent := FTSSFTP;
  SplitSFTP.Align := alLeft;
  SplitSFTP.Width := 5;

  // Remote Pane
  PnlSFTPRemote := TPanel.Create(FTSSFTP);
  PnlSFTPRemote.Parent := FTSSFTP;
  PnlSFTPRemote.Align := alClient;
  PnlSFTPRemote.BevelOuter := bvNone;

  PnlRemoteBar := TPanel.Create(PnlSFTPRemote);
  PnlRemoteBar.Parent := PnlSFTPRemote;
  PnlRemoteBar.Align := alTop;
  PnlRemoteBar.Height := 58;
  PnlRemoteBar.BevelOuter := bvNone;

  Lbl := TLabel.Create(PnlRemoteBar); Lbl.Parent := PnlRemoteBar;
  Lbl.Caption := 'Arquivos Remotos (SSH)'; Lbl.Font.Style := [fsBold];
  Lbl.Font.Color := RGBToColor(22, 163, 74);
  Lbl.SetBounds(6, 4, 170, 16);

  FEdRemoteFilter := TEdit.Create(PnlRemoteBar);
  FEdRemoteFilter.Parent := PnlRemoteBar;
  FEdRemoteFilter.TextHint := 'Filtrar...';
  FEdRemoteFilter.SetBounds(280, 2, 162, 22);
  FEdRemoteFilter.Anchors := [akTop, akRight];
  FEdRemoteFilter.OnChange := @RemoteFilterChange;

  B := TButton.Create(PnlRemoteBar); B.Parent := PnlRemoteBar; B.Caption := '..';
  B.SetBounds(6, 28, 30, 24); B.OnClick := @RemoteUpClick;
  B := TButton.Create(PnlRemoteBar); B.Parent := PnlRemoteBar; B.Caption := '~';
  B.SetBounds(40, 28, 30, 24); B.OnClick := @RemoteHomeClick;
  B := TButton.Create(PnlRemoteBar); B.Parent := PnlRemoteBar; B.Caption := 'Atual.';
  B.SetBounds(74, 28, 52, 24); B.OnClick := @RemoteRefreshClick;

  FEdRemoteDir := TEdit.Create(PnlRemoteBar);
  FEdRemoteDir.Parent := PnlRemoteBar;
  FEdRemoteDir.SetBounds(130, 29, 312, 22);
  FEdRemoteDir.Anchors := [akLeft, akTop, akRight];

  FLVRemote := TListView.Create(PnlSFTPRemote);
  FLVRemote.Parent := PnlSFTPRemote;
  FLVRemote.Align := alClient;
  FLVRemote.ViewStyle := vsReport;
  FLVRemote.ReadOnly := True;
  FLVRemote.RowSelect := True;
  FLVRemote.MultiSelect := True;
  Col := FLVRemote.Columns.Add; Col.Caption := 'Nome'; Col.Width := 250;
  Col := FLVRemote.Columns.Add; Col.Caption := 'Tamanho'; Col.Width := 90;
  Col := FLVRemote.Columns.Add; Col.Caption := 'Permissões'; Col.Width := 85;
  FLVRemote.OnDblClick := @LVRemoteDblClick;

  // ==================== TAB 3: REMOTE EDITOR ====================
  PnlEditorBar := TPanel.Create(FTSEditor);
  PnlEditorBar.Parent := FTSEditor;
  PnlEditorBar.Align := alTop;
  PnlEditorBar.Height := 38;
  PnlEditorBar.BevelOuter := bvNone;
  PnlEditorBar.Color := RGBToColor(238, 242, 246);

  FLblRemoteFile := TLabel.Create(PnlEditorBar);
  FLblRemoteFile.Parent := PnlEditorBar;
  FLblRemoteFile.Caption := 'Nenhum arquivo remoto aberto (dê duplo clique em um arquivo na aba Arquivos).';
  FLblRemoteFile.Font.Style := [fsBold];
  FLblRemoteFile.SetBounds(10, 11, 620, 16);

  FBtnReloadRemote := TButton.Create(PnlEditorBar);
  FBtnReloadRemote.Parent := PnlEditorBar;
  FBtnReloadRemote.Caption := 'Recarregar';
  FBtnReloadRemote.SetBounds(650, 6, 95, 26);
  FBtnReloadRemote.Anchors := [akTop, akRight];
  FBtnReloadRemote.OnClick := @BtnReloadRemoteClick;

  FBtnSaveRemote := TButton.Create(PnlEditorBar);
  FBtnSaveRemote.Parent := PnlEditorBar;
  FBtnSaveRemote.Caption := 'Salvar no Servidor (Ctrl+S)';
  FBtnSaveRemote.SetBounds(752, 6, 175, 26);
  FBtnSaveRemote.Anchors := [akTop, akRight];
  FBtnSaveRemote.OnClick := @BtnSaveRemoteClick;

  FRemoteEditor := TSynEdit.Create(FTSEditor);
  FRemoteEditor.Parent := FTSEditor;
  FRemoteEditor.Align := alClient;
  FRemoteEditor.Font.Name := 'Consolas';
  FRemoteEditor.Font.Size := 10;
  FRemoteEditor.OnKeyDown := @RemoteEditorKeyDown;

  // ==================== TAB 4: REMOTE TERMINAL ====================
  FTermConsole := TMemo.Create(FTSTerminal);
  FTermConsole.Parent := FTSTerminal;
  FTermConsole.Align := alClient;
  FTermConsole.BorderStyle := bsNone;
  FTermConsole.Color := RGBToColor(12, 12, 12);
  FTermConsole.Font.Name := 'Consolas';
  FTermConsole.Font.Size := 11;
  FTermConsole.Font.Color := RGBToColor(204, 204, 204);
  FTermConsole.ScrollBars := ssVertical;
  FTermConsole.WordWrap := True;
  FTermConsole.WantReturns := True;
  FTermConsole.OnKeyDown := @TermKeyDown;
  FTermConsole.OnKeyPress := @TermKeyPress;
  FTermConsole.Lines.Add('Terminal Remoto SSH — Conecte ao servidor na aba Conexão para executar comandos.');
end;

function TfrmSSHManager.ProfilesFilePath: string;
var
  Dir: string;
begin
  Dir := IncludeTrailingPathDelimiter(GetAppConfigDir(False));
  ForceDirectories(Dir);
  Result := Dir + 'ssh_profiles.json';
end;

procedure TfrmSSHManager.LoadProfiles;
var
  SL: TStringList;
  JData: TJSONData;
  Arr: TJSONArray;
  Obj: TJSONObject;
  P: TSSHProfile;
  I: Integer;
begin
  if not FileExists(ProfilesFilePath) then Exit;
  SL := TStringList.Create;
  JData := nil;
  try
    SL.LoadFromFile(ProfilesFilePath, TEncoding.UTF8);
    try
      JData := GetJSON(SL.Text);
    except
      JData := nil;
    end;
    if (JData <> nil) and (JData is TJSONArray) then
    begin
      Arr := TJSONArray(JData);
      for I := 0 to Arr.Count - 1 do
      begin
        if Arr.Items[I] is TJSONObject then
        begin
          Obj := TJSONObject(Arr.Items[I]);
          P := TSSHProfile.Create;
          P.Name := Obj.Get('name', 'Perfil');
          P.Host := Obj.Get('host', '');
          P.Port := Obj.Get('port', 22);
          P.Username := Obj.Get('user', 'root');
          P.AuthMethod := Obj.Get('auth', 0);
          P.Password := Obj.Get('password', '');
          P.KeyFile := Obj.Get('key_file', '');
          P.RemoteDir := Obj.Get('remote_dir', '/');
          P.LocalDir := Obj.Get('local_dir', '');
          FProfiles.Add(P);
        end;
      end;
    end;
  finally
    if JData <> nil then JData.Free;
    SL.Free;
  end;

  RefreshProfilesCombo;
  if FProfiles.Count > 0 then
    ApplyProfileToFields(TSSHProfile(FProfiles[0]));
end;

procedure TfrmSSHManager.SaveProfiles;
var
  Arr: TJSONArray;
  Obj: TJSONObject;
  P: TSSHProfile;
  I: Integer;
  SL: TStringList;
begin
  Arr := TJSONArray.Create;
  SL := TStringList.Create;
  try
    for I := 0 to FProfiles.Count - 1 do
    begin
      P := TSSHProfile(FProfiles[I]);
      Obj := TJSONObject.Create;
      Obj.Add('name', P.Name);
      Obj.Add('host', P.Host);
      Obj.Add('port', P.Port);
      Obj.Add('user', P.Username);
      Obj.Add('auth', P.AuthMethod);
      Obj.Add('password', P.Password);
      Obj.Add('key_file', P.KeyFile);
      Obj.Add('remote_dir', P.RemoteDir);
      Obj.Add('local_dir', P.LocalDir);
      Arr.Add(Obj);
    end;
    SL.Text := Arr.FormatJSON();
    SL.SaveToFile(ProfilesFilePath, TEncoding.UTF8);
  finally
    SL.Free;
    Arr.Free;
  end;
end;

procedure TfrmSSHManager.RefreshProfilesCombo(const ASelectName: string);
var
  I, SelIdx: Integer;
begin
  FCbProfiles.Items.Clear;
  SelIdx := -1;
  for I := 0 to FProfiles.Count - 1 do
  begin
    FCbProfiles.Items.Add(TSSHProfile(FProfiles[I]).Name);
    if (ASelectName <> '') and SameText(TSSHProfile(FProfiles[I]).Name, ASelectName) then
      SelIdx := I;
  end;
  if (SelIdx < 0) and (FCbProfiles.Items.Count > 0) then
    SelIdx := 0;
  FCbProfiles.ItemIndex := SelIdx;
end;

procedure TfrmSSHManager.ApplyProfileToFields(P: TSSHProfile);
begin
  if P = nil then Exit;
  FEdHost.Text := P.Host;
  FEdPort.Text := IntToStr(P.Port);
  FEdUser.Text := P.Username;
  FCbAuthMethod.ItemIndex := P.AuthMethod;
  FEdPass.Text := P.Password;
  FEdKeyFile.Text := P.KeyFile;
  FEdInitRemoteDir.Text := P.RemoteDir;
  if (P.LocalDir <> '') and DirectoryExists(P.LocalDir) then
  begin
    FLocalDir := P.LocalDir;
    RefreshLocalList;
  end;
end;

function TfrmSSHManager.ReadProfileFromFields(const AName: string): TSSHProfile;
begin
  Result := TSSHProfile.Create;
  Result.Name := AName;
  Result.Host := Trim(FEdHost.Text);
  Result.Port := StrToIntDef(Trim(FEdPort.Text), 22);
  Result.Username := Trim(FEdUser.Text);
  Result.AuthMethod := FCbAuthMethod.ItemIndex;
  Result.Password := FEdPass.Text;
  Result.KeyFile := Trim(FEdKeyFile.Text);
  Result.RemoteDir := Trim(FEdInitRemoteDir.Text);
  Result.LocalDir := FLocalDir;
end;

procedure TfrmSSHManager.LogMsg(const AMsg: string);
begin
  FLogMemo.Lines.Add(FormatDateTime('hh:nn:ss.zzz', Now) + '  ' + AMsg);
end;

function TfrmSSHManager.RunSSHProc(const AExe: string; AParams: TStrings;
  const AStdin: string; out AStdOut, AStdErr: string; out AExitCode: Integer): Boolean;
begin
  Result := RunSSHProcDirect(AExe, AParams, FEdPass.Text, AStdin,
    AStdOut, AStdErr, AExitCode);
end;

function TfrmSSHManager.ExecSSH(const ARemoteCmd, AStdin: string;
  out AStdOut, AStdErr: string): Boolean;
var
  Params: TStringList;
  PortNum, ExitCode: Integer;
begin
  Params := TStringList.Create;
  try
    PortNum := StrToIntDef(Trim(FEdPort.Text), 22);
    Params.Add('-p');
    Params.Add(IntToStr(PortNum));
    Params.Add('-o');
    Params.Add('StrictHostKeyChecking=no');
    Params.Add('-o');
    Params.Add('ConnectTimeout=15');
    if (FCbAuthMethod.ItemIndex = 1) and (Trim(FEdKeyFile.Text) <> '') then
    begin
      Params.Add('-i');
      Params.Add(Trim(FEdKeyFile.Text));
    end;
    Params.Add(Trim(FEdUser.Text) + '@' + Trim(FEdHost.Text));
    Params.Add(ARemoteCmd);

    Result := RunSSHProc(FSSHExe, Params, AStdin, AStdOut, AStdErr, ExitCode);
  finally
    Params.Free;
  end;
end;

function TfrmSSHManager.ExecSCP(const ASrc, ADst: string; out AErr: string): Boolean;
var
  Params: TStringList;
  PortNum, ExitCode: Integer;
  StdOutStr: string;
begin
  Params := TStringList.Create;
  try
    PortNum := StrToIntDef(Trim(FEdPort.Text), 22);
    Params.Add('-P');
    Params.Add(IntToStr(PortNum));
    Params.Add('-o');
    Params.Add('StrictHostKeyChecking=no');
    Params.Add('-o');
    Params.Add('ConnectTimeout=15');
    Params.Add('-r');
    if (FCbAuthMethod.ItemIndex = 1) and (Trim(FEdKeyFile.Text) <> '') then
    begin
      Params.Add('-i');
      Params.Add(Trim(FEdKeyFile.Text));
    end;
    Params.Add(ASrc);
    Params.Add(ADst);

    Result := RunSSHProc(FSCPExe, Params, '', StdOutStr, AErr, ExitCode);
    if (not Result) and (Trim(AErr) = '') then
      AErr := Trim(StdOutStr);
  finally
    Params.Free;
  end;
end;

procedure TfrmSSHManager.UpdateConnUI;
begin
  FBtnConnect.Enabled := not FConnected;
  FBtnDisconnect.Enabled := FConnected;
  FBtnUpload.Enabled := FConnected;
  FBtnDownload.Enabled := FConnected;
  FBtnEditRemote.Enabled := FConnected;
  FBtnRemoteMkdir.Enabled := FConnected;
  FBtnRemoteRename.Enabled := FConnected;
  FBtnRemoteDelete.Enabled := FConnected;
  FBtnSaveRemote.Enabled := FConnected and (FCurrentRemoteFile <> '');
  FBtnReloadRemote.Enabled := FConnected and (FCurrentRemoteFile <> '');

  if FConnected then
  begin
    FLblConnStatus.Caption := 'Conectado em ' + FEdUser.Text + '@' + FEdHost.Text;
    FLblConnStatus.Font.Color := clGreen;
  end
  else
  begin
    FLblConnStatus.Caption := 'Desconectado';
    FLblConnStatus.Font.Color := clMaroon;
  end;
end;

procedure TfrmSSHManager.SetInitialLocalDir(const ADir: string);
begin
  if (Trim(ADir) <> '') and DirectoryExists(ADir) then
  begin
    FLocalDir := ExcludeTrailingPathDelimiter(ExpandFileName(ADir));
    RefreshLocalList;
  end;
end;

procedure TfrmSSHManager.RefreshLocalList;
var
  SR: TSearchRec;
  FilterStr: string;
  Dirs, Files: TStringList;
  I: Integer;
  Item: TListItem;
  SizeStr: string;
begin
  FEdLocalDir.Text := FLocalDir;
  FilterStr := LowerCase(Trim(FEdLocalFilter.Text));
  FLVLocal.Items.BeginUpdate;
  Dirs := TStringList.Create;
  Files := TStringList.Create;
  try
    FLVLocal.Items.Clear;
    if FindFirst(IncludeTrailingPathDelimiter(FLocalDir) + '*', faAnyFile, SR) = 0 then
    begin
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then Continue;
        if (FilterStr <> '') and (Pos(FilterStr, LowerCase(SR.Name)) = 0) then Continue;
        if (SR.Attr and faDirectory) <> 0 then
          Dirs.Add(SR.Name)
        else
          Files.AddObject(SR.Name, TObject(PtrInt(SR.Size)));
      until FindNext(SR) <> 0;
      FindClose(SR);
    end;
    Dirs.Sort;
    Files.Sort;

    for I := 0 to Dirs.Count - 1 do
    begin
      Item := FLVLocal.Items.Add;
      Item.Caption := Dirs[I];
      Item.SubItems.Add('');
      Item.SubItems.Add('<DIR>');
      Item.Data := Pointer(1);
    end;

    for I := 0 to Files.Count - 1 do
    begin
      Item := FLVLocal.Items.Add;
      Item.Caption := Files[I];
      SizeStr := FormatSizeStr(PtrInt(Files.Objects[I]));
      Item.SubItems.Add(SizeStr);
      Item.SubItems.Add('Arquivo');
      Item.Data := Pointer(0);
    end;
  finally
    Files.Free;
    Dirs.Free;
    FLVLocal.Items.EndUpdate;
  end;
end;

procedure TfrmSSHManager.RefreshRemoteList;
var
  OutStr, ErrStr, FilterStr, LineStr, Perms, SizeToken, NameStr: string;
  Lines, Dirs, Files: TStringList;
  I, TokIdx, P: Integer;
  Sz: Int64;
  IsDir: Boolean;
  Item: TListItem;
  ArrowPos: SizeInt;

  function NextToken(var S: string): string;
  var
    K, Len: Integer;
  begin
    S := TrimLeft(S);
    Len := Length(S);
    K := 1;
    while (K <= Len) and not (S[K] in [' ', #9]) do
      Inc(K);
    Result := Copy(S, 1, K - 1);
    Delete(S, 1, K - 1);
    S := TrimLeft(S);
  end;
begin
  if not FConnected then Exit;
  if not ExecSSH('cd ' + ShellQuote(FRemoteDir) + ' && pwd && ls -la', '', OutStr, ErrStr) then
  begin
    LogMsg('Erro ao listar remoto: ' + ErrStr);
    ShowMessage('Erro ao listar diretório remoto: ' + ErrStr);
    Exit;
  end;

  Lines := TStringList.Create;
  Dirs := TStringList.Create;
  Files := TStringList.Create;
  try
    Lines.Text := OutStr;
    if Lines.Count > 0 then
    begin
      FRemoteDir := Trim(Lines[0]);
      FEdRemoteDir.Text := FRemoteDir;
    end;

    FilterStr := LowerCase(Trim(FEdRemoteFilter.Text));
    for I := 1 to Lines.Count - 1 do
    begin
      LineStr := Trim(Lines[I]);
      if (LineStr = '') or (Pos('total ', LineStr) = 1) then Continue;
      if not (LineStr[1] in ['d', '-', 'l', 'c', 'b', 'p', 's']) then Continue;

      Perms := NextToken(LineStr);       // 1: perms
      NextToken(LineStr);                // 2: links
      NextToken(LineStr);                // 3: owner
      NextToken(LineStr);                // 4: group
      SizeToken := NextToken(LineStr);   // 5: size
      NextToken(LineStr);                // 6: month / date
      NextToken(LineStr);                // 7: day / time
      // 8: year or time (only if month wasn't YYYY-MM-DD)
      if (Length(LineStr) > 0) and (Pos(':', Copy(LineStr, 1, 6)) > 0) then
        NextToken(LineStr)
      else if (Length(LineStr) >= 4) and (LineStr[1] in ['1'..'2']) then
        NextToken(LineStr);

      NameStr := Trim(LineStr);
      if Perms[1] = 'l' then
      begin
        ArrowPos := Pos(' -> ', NameStr);
        if ArrowPos > 0 then
          NameStr := Copy(NameStr, 1, ArrowPos - 1);
      end;

      if (NameStr = '') or (NameStr = '.') or (NameStr = '..') then Continue;
      if (FilterStr <> '') and (Pos(FilterStr, LowerCase(NameStr)) = 0) then Continue;

      IsDir := (Perms[1] = 'd');
      Sz := StrToInt64Def(SizeToken, 0);
      if IsDir then
        Dirs.Add(NameStr + #9 + Perms)
      else
        Files.Add(NameStr + #9 + IntToStr(Sz) + #9 + Perms);
    end;

    Dirs.Sort;
    Files.Sort;

    FLVRemote.Items.BeginUpdate;
    try
      FLVRemote.Items.Clear;
      for I := 0 to Dirs.Count - 1 do
      begin
        P := Pos(#9, Dirs[I]);
        Item := FLVRemote.Items.Add;
        Item.Caption := Copy(Dirs[I], 1, P - 1);
        Item.SubItems.Add('<DIR>');
        Item.SubItems.Add(Copy(Dirs[I], P + 1, Length(Dirs[I])));
        Item.Data := Pointer(1);
      end;
      for I := 0 to Files.Count - 1 do
      begin
        LineStr := Files[I];
        TokIdx := Pos(#9, LineStr);
        NameStr := Copy(LineStr, 1, TokIdx - 1);
        Delete(LineStr, 1, TokIdx);
        TokIdx := Pos(#9, LineStr);
        Sz := StrToInt64Def(Copy(LineStr, 1, TokIdx - 1), 0);
        Perms := Copy(LineStr, TokIdx + 1, Length(LineStr));

        Item := FLVRemote.Items.Add;
        Item.Caption := NameStr;
        Item.SubItems.Add(FormatSizeStr(Sz));
        Item.SubItems.Add(Perms);
        Item.Data := Pointer(0);
      end;
      FLblSFTPStatus.Caption := Format(' %s — %d item(ns)', [FRemoteDir, FLVRemote.Items.Count]);
    finally
      FLVRemote.Items.EndUpdate;
    end;
  finally
    Files.Free;
    Dirs.Free;
    Lines.Free;
  end;
end;

procedure TfrmSSHManager.OpenRemoteFileInEditor(const ARemotePath: string);
var
  OutStr, ErrStr: string;
begin
  if not FConnected then Exit;
  if not ExecSSH('cat ' + ShellQuote(ARemotePath), '', OutStr, ErrStr) then
  begin
    LogMsg('Erro ao ler arquivo remoto: ' + ErrStr);
    ShowMessage('Erro ao abrir arquivo remoto: ' + ErrStr);
    Exit;
  end;

  if Assigned(FOnOpenRemoteFile) then
  begin
    LogMsg('Abrindo arquivo remoto no MNote2: ' + ARemotePath);
    FOnOpenRemoteFile(ARemotePath, OutStr, Trim(FEdHost.Text),
      StrToIntDef(Trim(FEdPort.Text), 22), Trim(FEdUser.Text),
      FCbAuthMethod.ItemIndex, FEdPass.Text, Trim(FEdKeyFile.Text));
    Exit;
  end;

  FCurrentRemoteFile := ARemotePath;
  FRemoteEditor.Lines.Text := OutStr;
  FLblRemoteFile.Caption := FEdUser.Text + '@' + FEdHost.Text + ':' + ARemotePath;
  UpdateConnUI;
  LogMsg('Arquivo aberto para edição: ' + ARemotePath);
end;

procedure TfrmSSHManager.CbProfilesChange(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FCbProfiles.ItemIndex;
  if (Idx >= 0) and (Idx < FProfiles.Count) then
    ApplyProfileToFields(TSSHProfile(FProfiles[Idx]));
end;

procedure TfrmSSHManager.BtnSaveProfileClick(Sender: TObject);
var
  Idx: Integer;
  P: TSSHProfile;
begin
  Idx := FCbProfiles.ItemIndex;
  if (Idx < 0) or (Idx >= FProfiles.Count) then
  begin
    BtnSaveAsProfileClick(Sender);
    Exit;
  end;
  P := ReadProfileFromFields(TSSHProfile(FProfiles[Idx]).Name);
  TObject(FProfiles[Idx]).Free;
  FProfiles[Idx] := P;
  SaveProfiles;
  LogMsg('Perfil salvo: ' + P.Name);
end;

procedure TfrmSSHManager.BtnSaveAsProfileClick(Sender: TObject);
var
  NameStr: string;
  P: TSSHProfile;
begin
  NameStr := InputBox('Salvar Perfil SSH', 'Nome do perfil:', FEdUser.Text + '@' + FEdHost.Text);
  if Trim(NameStr) = '' then Exit;
  P := ReadProfileFromFields(Trim(NameStr));
  FProfiles.Add(P);
  SaveProfiles;
  RefreshProfilesCombo(P.Name);
  LogMsg('Novo perfil salvo: ' + P.Name);
end;

procedure TfrmSSHManager.BtnDeleteProfileClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FCbProfiles.ItemIndex;
  if (Idx < 0) or (Idx >= FProfiles.Count) then Exit;
  if MessageDlg('Excluir perfil "' + TSSHProfile(FProfiles[Idx]).Name + '"?',
       mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  TObject(FProfiles[Idx]).Free;
  FProfiles.Delete(Idx);
  SaveProfiles;
  RefreshProfilesCombo;
end;

procedure TfrmSSHManager.BtnConnectClick(Sender: TObject);
var
  InitDir, Cmd, OutStr, ErrStr: string;
  Lines: TStringList;
begin
  if Trim(FEdHost.Text) = '' then
  begin
    ShowMessage('Informe o Host / IP do servidor SSH.');
    Exit;
  end;

  LogMsg('Conectando em ' + FEdUser.Text + '@' + FEdHost.Text + ':' + FEdPort.Text + '...');
  InitDir := Trim(FEdInitRemoteDir.Text);
  if InitDir <> '' then
    Cmd := 'cd ' + ShellQuote(InitDir) + ' 2>/dev/null; pwd && uname -a'
  else
    Cmd := 'pwd && uname -a';

  if not ExecSSH(Cmd, '', OutStr, ErrStr) then
  begin
    LogMsg('Falha na conexão: ' + ErrStr);
    ShowMessage('Falha ao conectar SSH: ' + ErrStr);
    Exit;
  end;

  Lines := TStringList.Create;
  try
    Lines.Text := OutStr;
    if Lines.Count > 0 then
      FRemoteDir := Trim(Lines[0])
    else
      FRemoteDir := '/';
    FTermDir := FRemoteDir;
    FConnected := True;

    if Lines.Count > 1 then
      LogMsg('Conectado! ' + Trim(Lines[1]))
    else
      LogMsg('Conectado em ' + FRemoteDir);

    UpdateConnUI;
    RefreshRemoteList;

    FTermConsole.Clear;
    FTermConsole.Lines.Add('Conectado via SSH: ' + FEdUser.Text + '@' + FEdHost.Text);
    if Lines.Count > 1 then
      FTermConsole.Lines.Add(Trim(Lines[1]));
    WriteTermPrompt(True);

    FPC.ActivePage := FTSSFTP;
  finally
    Lines.Free;
  end;
end;

procedure TfrmSSHManager.BtnDisconnectClick(Sender: TObject);
begin
  FConnected := False;
  FCurrentRemoteFile := '';
  FLVRemote.Items.Clear;
  FLblSFTPStatus.Caption := ' Desconectado.';
  LogMsg('Desconectado.');
  UpdateConnUI;
end;

procedure TfrmSSHManager.BtnBrowseKeyClick(Sender: TObject);
begin
  if FOpenKeyDlg.Execute then
    FEdKeyFile.Text := FOpenKeyDlg.FileName;
end;

procedure TfrmSSHManager.LocalUpClick(Sender: TObject);
begin
  FLocalDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(FLocalDir)));
  if FLocalDir = '' then FLocalDir := ExtractFileDrive(GetCurrentDir) + PathDelim;
  RefreshLocalList;
end;

procedure TfrmSSHManager.LocalRefreshClick(Sender: TObject);
begin
  if DirectoryExists(Trim(FEdLocalDir.Text)) then
    FLocalDir := ExcludeTrailingPathDelimiter(Trim(FEdLocalDir.Text));
  RefreshLocalList;
end;

procedure TfrmSSHManager.LocalMkdirClick(Sender: TObject);
var
  DirName: string;
begin
  DirName := InputBox('Nova Pasta Local', 'Nome da pasta:', '');
  if Trim(DirName) = '' then Exit;
  ForceDirectories(IncludeTrailingPathDelimiter(FLocalDir) + Trim(DirName));
  RefreshLocalList;
end;

procedure TfrmSSHManager.LocalFilterChange(Sender: TObject);
begin
  RefreshLocalList;
end;

procedure TfrmSSHManager.LVLocalDblClick(Sender: TObject);
begin
  if FLVLocal.Selected = nil then Exit;
  if PtrInt(FLVLocal.Selected.Data) = 1 then
  begin
    FLocalDir := IncludeTrailingPathDelimiter(FLocalDir) + FLVLocal.Selected.Caption;
    RefreshLocalList;
  end;
end;

procedure TfrmSSHManager.RemoteUpClick(Sender: TObject);
begin
  FRemoteDir := PosixParent(FRemoteDir);
  RefreshRemoteList;
end;

procedure TfrmSSHManager.RemoteHomeClick(Sender: TObject);
begin
  FRemoteDir := Trim(FEdInitRemoteDir.Text);
  if FRemoteDir = '' then FRemoteDir := '/';
  RefreshRemoteList;
end;

procedure TfrmSSHManager.RemoteRefreshClick(Sender: TObject);
begin
  if Trim(FEdRemoteDir.Text) <> '' then
    FRemoteDir := Trim(FEdRemoteDir.Text);
  RefreshRemoteList;
end;

procedure TfrmSSHManager.RemoteFilterChange(Sender: TObject);
begin
  RefreshRemoteList;
end;

procedure TfrmSSHManager.LVRemoteDblClick(Sender: TObject);
var
  Target: string;
begin
  if FLVRemote.Selected = nil then Exit;
  Target := PosixJoin(FRemoteDir, FLVRemote.Selected.Caption);
  if PtrInt(FLVRemote.Selected.Data) = 1 then
  begin
    FRemoteDir := Target;
    RefreshRemoteList;
  end
  else
    OpenRemoteFileInEditor(Target);
end;

procedure TfrmSSHManager.BtnUploadClick(Sender: TObject);
var
  I, OkCnt: Integer;
  Item: TListItem;
  LocalP, RemoteTarget, Err: string;
begin
  if (not FConnected) or (FLVLocal.SelCount = 0) then Exit;
  OkCnt := 0;
  for I := 0 to FLVLocal.Items.Count - 1 do
  begin
    Item := FLVLocal.Items[I];
    if not Item.Selected then Continue;
    LocalP := IncludeTrailingPathDelimiter(FLocalDir) + Item.Caption;
    RemoteTarget := Trim(FEdUser.Text) + '@' + Trim(FEdHost.Text) + ':' +
      ShellQuote(PosixJoin(FRemoteDir, Item.Caption));
    if ExecSCP(LocalP, RemoteTarget, Err) then
    begin
      Inc(OkCnt);
      LogMsg('Upload OK: ' + LocalP + ' -> ' + PosixJoin(FRemoteDir, Item.Caption));
    end
    else
    begin
      LogMsg('Erro upload ' + Item.Caption + ': ' + Err);
      ShowMessage('Erro no upload de ' + Item.Caption + ': ' + Err);
    end;
  end;
  if OkCnt > 0 then RefreshRemoteList;
end;

procedure TfrmSSHManager.BtnDownloadClick(Sender: TObject);
var
  I, OkCnt: Integer;
  Item: TListItem;
  RemoteSrc, Err: string;
begin
  if (not FConnected) or (FLVRemote.SelCount = 0) then Exit;
  OkCnt := 0;
  for I := 0 to FLVRemote.Items.Count - 1 do
  begin
    Item := FLVRemote.Items[I];
    if not Item.Selected then Continue;
    RemoteSrc := Trim(FEdUser.Text) + '@' + Trim(FEdHost.Text) + ':' +
      ShellQuote(PosixJoin(FRemoteDir, Item.Caption));
    if ExecSCP(RemoteSrc, FLocalDir, Err) then
    begin
      Inc(OkCnt);
      LogMsg('Download OK: ' + PosixJoin(FRemoteDir, Item.Caption) + ' -> ' + FLocalDir);
    end
    else
    begin
      LogMsg('Erro download ' + Item.Caption + ': ' + Err);
      ShowMessage('Erro no download de ' + Item.Caption + ': ' + Err);
    end;
  end;
  if OkCnt > 0 then RefreshLocalList;
end;

procedure TfrmSSHManager.BtnEditRemoteClick(Sender: TObject);
begin
  if (not FConnected) or (FLVRemote.Selected = nil) then Exit;
  if PtrInt(FLVRemote.Selected.Data) = 1 then
  begin
    ShowMessage('Selecione um arquivo (não uma pasta) para editar.');
    Exit;
  end;
  OpenRemoteFileInEditor(PosixJoin(FRemoteDir, FLVRemote.Selected.Caption));
end;

procedure TfrmSSHManager.BtnRemoteMkdirClick(Sender: TObject);
var
  NameStr, OutStr, ErrStr: string;
begin
  if not FConnected then Exit;
  NameStr := InputBox('Nova Pasta Remota', 'Nome da pasta:', '');
  if Trim(NameStr) = '' then Exit;
  if ExecSSH('mkdir -p ' + ShellQuote(PosixJoin(FRemoteDir, Trim(NameStr))), '', OutStr, ErrStr) then
  begin
    LogMsg('Pasta remota criada: ' + Trim(NameStr));
    RefreshRemoteList;
  end
  else
    ShowMessage('Erro ao criar pasta: ' + ErrStr);
end;

procedure TfrmSSHManager.BtnRemoteRenameClick(Sender: TObject);
var
  OldName, NewName, OutStr, ErrStr: string;
begin
  if (not FConnected) or (FLVRemote.Selected = nil) then Exit;
  OldName := FLVRemote.Selected.Caption;
  NewName := InputBox('Renomear Remoto', 'Novo nome:', OldName);
  if (Trim(NewName) = '') or (NewName = OldName) then Exit;
  if ExecSSH('mv ' + ShellQuote(PosixJoin(FRemoteDir, OldName)) + ' ' +
       ShellQuote(PosixJoin(FRemoteDir, Trim(NewName))), '', OutStr, ErrStr) then
  begin
    LogMsg('Renomeado: ' + OldName + ' -> ' + Trim(NewName));
    RefreshRemoteList;
  end
  else
    ShowMessage('Erro ao renomear: ' + ErrStr);
end;

procedure TfrmSSHManager.BtnRemoteDeleteClick(Sender: TObject);
var
  Target, OutStr, ErrStr: string;
begin
  if (not FConnected) or (FLVRemote.Selected = nil) then Exit;
  if MessageDlg('Excluir "' + FLVRemote.Selected.Caption + '" no servidor remoto?',
       mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  Target := PosixJoin(FRemoteDir, FLVRemote.Selected.Caption);
  if ExecSSH('rm -rf ' + ShellQuote(Target), '', OutStr, ErrStr) then
  begin
    LogMsg('Excluído remoto: ' + Target);
    RefreshRemoteList;
  end
  else
    ShowMessage('Erro ao excluir: ' + ErrStr);
end;

procedure TfrmSSHManager.BtnSaveRemoteClick(Sender: TObject);
var
  OutStr, ErrStr: string;
begin
  if (not FConnected) or (FCurrentRemoteFile = '') then Exit;
  if ExecSSH('cat > ' + ShellQuote(FCurrentRemoteFile), FRemoteEditor.Lines.Text, OutStr, ErrStr) then
  begin
    LogMsg('Arquivo salvo no servidor: ' + FCurrentRemoteFile);
    ShowMessage('Arquivo salvo no servidor com sucesso!');
    RefreshRemoteList;
  end
  else
    ShowMessage('Erro ao salvar no servidor: ' + ErrStr);
end;

procedure TfrmSSHManager.BtnReloadRemoteClick(Sender: TObject);
begin
  if FCurrentRemoteFile <> '' then
    OpenRemoteFileInEditor(FCurrentRemoteFile);
end;

procedure TfrmSSHManager.RemoteEditorKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (ssCtrl in Shift) and (Key = Ord('S')) then
  begin
    Key := 0;
    BtnSaveRemoteClick(Self);
  end;
end;

procedure TfrmSSHManager.MoveTermCaretEnd;
begin
  FTermConsole.SelStart := Length(FTermConsole.Text);
  FTermConsole.SelLength := 0;
end;

procedure TfrmSSHManager.WriteTermPrompt(ANewLineFirst: Boolean);
var
  PromptStr: string;
begin
  MoveTermCaretEnd;
  PromptStr := FEdUser.Text + '@' + FEdHost.Text + ':' + FTermDir + '$ ';
  if ANewLineFirst and (Length(FTermConsole.Text) > 0) and
     not (FTermConsole.Text[Length(FTermConsole.Text)] in [#10, #13]) then
    FTermConsole.SelText := LineEnding + PromptStr
  else
    FTermConsole.SelText := PromptStr;
  MoveTermCaretEnd;
  FTermPromptPos := Length(FTermConsole.Text);
end;

function TfrmSSHManager.CurrentTermCmd: string;
var
  S: string;
begin
  S := FTermConsole.Text;
  if FTermPromptPos < Length(S) then
    Result := Copy(S, FTermPromptPos + 1, Length(S) - FTermPromptPos)
  else
    Result := '';
  Result := StringReplace(Result, #13, '', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '', [rfReplaceAll]);
end;

procedure TfrmSSHManager.ReplaceTermCmd(const ACmd: string);
begin
  FTermConsole.SelStart := FTermPromptPos;
  FTermConsole.SelLength := Length(FTermConsole.Text) - FTermPromptPos;
  FTermConsole.SelText := ACmd;
  MoveTermCaretEnd;
end;

procedure TfrmSSHManager.RunRemoteTerminalCmd(const ACmd: string);
var
  TrimCmd, FullCmd, OutStr, ErrStr, LineTxt: string;
  Lines: TStringList;
  I: Integer;
begin
  TrimCmd := Trim(ACmd);
  if TrimCmd = '' then
  begin
    WriteTermPrompt(True);
    Exit;
  end;
  if (FTermHistory.Count = 0) or (FTermHistory[FTermHistory.Count - 1] <> TrimCmd) then
    FTermHistory.Add(TrimCmd);
  FTermHistIdx := FTermHistory.Count;

  if LowerCase(TrimCmd) = 'clear' then
  begin
    FTermConsole.Clear;
    WriteTermPrompt(False);
    Exit;
  end;

  if not FConnected then
  begin
    MoveTermCaretEnd;
    FTermConsole.SelText := LineEnding + 'Erro: conecte primeiro na aba Conexão.';
    WriteTermPrompt(True);
    Exit;
  end;

  MoveTermCaretEnd;
  FTermConsole.SelText := LineEnding;

  FullCmd := 'cd ' + ShellQuote(FTermDir) + ' 2>/dev/null; ' + TrimCmd +
             '; echo "__MNOTE_CWD__:$(pwd)"';
  ExecSSH(FullCmd, '', OutStr, ErrStr);

  Lines := TStringList.Create;
  try
    Lines.Text := OutStr;
    if Lines.Count > 0 then
    begin
      LineTxt := Lines[Lines.Count - 1];
      if Pos('__MNOTE_CWD__:', LineTxt) = 1 then
      begin
        FTermDir := Trim(Copy(LineTxt, Length('__MNOTE_CWD__:') + 1, Length(LineTxt)));
        Lines.Delete(Lines.Count - 1);
      end;
    end;
    for I := 0 to Lines.Count - 1 do
      FTermConsole.SelText := Lines[I] + LineEnding;
  finally
    Lines.Free;
  end;

  if Trim(ErrStr) <> '' then
    FTermConsole.SelText := ErrStr + LineEnding;

  WriteTermPrompt(False);
end;

procedure TfrmSSHManager.TermKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (ssCtrl in Shift) and (Key = Ord('L')) then
  begin
    Key := 0;
    FTermConsole.Clear;
    WriteTermPrompt(False);
    Exit;
  end;

  if Key = VK_RETURN then
  begin
    Key := 0;
    RunRemoteTerminalCmd(CurrentTermCmd);
    Exit;
  end;

  if Key = VK_HOME then
  begin
    Key := 0;
    FTermConsole.SelStart := FTermPromptPos;
    FTermConsole.SelLength := 0;
    Exit;
  end;

  if (Key = VK_BACK) or (Key = VK_LEFT) then
  begin
    if FTermConsole.SelStart <= FTermPromptPos then
      Key := 0;
    Exit;
  end;

  if Key = VK_UP then
  begin
    Key := 0;
    if FTermHistory.Count > 0 then
    begin
      if FTermHistIdx > 0 then Dec(FTermHistIdx) else FTermHistIdx := 0;
      ReplaceTermCmd(FTermHistory[FTermHistIdx]);
    end;
    Exit;
  end;

  if Key = VK_DOWN then
  begin
    Key := 0;
    if FTermHistory.Count > 0 then
    begin
      if FTermHistIdx < FTermHistory.Count - 1 then
      begin
        Inc(FTermHistIdx);
        ReplaceTermCmd(FTermHistory[FTermHistIdx]);
      end
      else
      begin
        FTermHistIdx := FTermHistory.Count;
        ReplaceTermCmd('');
      end;
    end;
    Exit;
  end;
end;

procedure TfrmSSHManager.TermKeyPress(Sender: TObject; var Key: char);
begin
  if Key = #13 then
  begin
    Key := #0;
    Exit;
  end;
  if (Ord(Key) >= 32) and (FTermConsole.SelStart < FTermPromptPos) then
    MoveTermCaretEnd;
end;

procedure TfrmSSHManager.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  if GSSHWindow = Self then
    GSSHWindow := nil;
end;

end.
