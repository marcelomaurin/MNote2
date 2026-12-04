unit newproject;

{$mode ObjFPC}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, StrUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  EditBtn, ComCtrls, CheckLst, fpjson, jsonparser, base, funcoes, hint, setmain,
  mnote_ai_service, mnote_visual_identity, mnote_i18n;

type
  TWizardTaskItem = record
    Title: string;
    Description: string;
    Priority: string;
    OwnerRole: string;
  end;

  TWizardLanguageItem = record
    Name: string;
    Focus: string;
    Selected: Boolean;
  end;

  TWizardSSHTarget = record
    Name: string;
    TargetType: string;
    Path: string;
    Focus: string;
  end;

  TWizardSSHServer = record
    ProfileName: string;
    Host: string;
    Port: Integer;
    Username: string;
    AuthMethod: Integer;
    Password: string;
    KeyFile: string;
    Focus: string;
    Targets: array of TWizardSSHTarget;
  end;

  TWizardDBItem = record
    DBTypeIndex: Integer;
    DBTypeName: string;
    Host: string;
    Schema: string;
    Database: string;
    Username: string;
    Password: string;
  end;

  { TfrmNewProject }

  TfrmNewProject = class(TForm)
    Button1: TButton;
    Button2: TButton;
    btProcess: TButton;
    cbDataBase: TComboBox;
    deTarget: TDirectoryEdit;
    edBancoPost: TEdit;
    edHostNamePost: TEdit;
    edPasswrdPost: TEdit;
    edproject: TEdit;
    edSchemaPost: TEdit;
    edusuarioPost: TEdit;
    Image1: TImage;
    Label1: TLabel;
    Label10: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    edPropose: TMemo;
    mespec: TMemo;
    PageControl1: TPageControl;
    tsProject: TTabSheet;
    tsSpec: TTabSheet;
    tsDatabase: TTabSheet;
    procedure btProcessClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
    procedure PageControl1Change(Sender: TObject);
  private
    FWizardInitialized: Boolean;
    FWizardHeader: TPanel;
    FWizardFooter: TPanel;
    FLblWizardTitle: TLabel;
    FLblWizardStep: TLabel;
    FStepPills: array[0..4] of TPanel;
    FStepPillLabels: array[0..4] of TLabel;
    FBtnBack: TButton;
    FBtnNext: TButton;
    FBtnFinish: TButton;
    FBtnCancel: TButton;

    // Step 1: Project Mode (Novo vs Importar)
    FRgProjectMode: TRadioGroup;

    // Step 2: AI Spec
    FBtnAISpec: TButton;
    FLblAISpecStatus: TLabel;

    // Step 3: Languages + SSH Servers & Targets
    FStepStackPage: TTabSheet;
    FClbLanguages: TCheckListBox;
    FCbLangFocus: TComboBox;
    FLblSelectedLang: TLabel;
    FWizardLangs: array of TWizardLanguageItem;

    FCbSavedSSH: TComboBox;
    FEdSSHHost, FEdSSHPort, FEdSSHUser, FEdSSHFocus: TEdit;
    FLvSSHServers: TListView;
    FLvSSHTargets: TListView;
    FEdTargetName, FEdTargetPath, FEdTargetFocus: TEdit;
    FCbTargetType: TComboBox;
    FWizardSSH: array of TWizardSSHServer;
    FSavedSSHProfiles: array of TWizardSSHServer;

    // Step 4: Database(s)
    FBtnTestDB: TButton;
    FChkSkipDBValidation: TCheckBox;
    FLvExtraDBs: TListView;
    FWizardDBs: array of TWizardDBItem;

    // Step 5: Activities
    FStepTasksPage: TTabSheet;
    FBtnAITasks: TButton;
    FBtnAddTask: TButton;
    FBtnRemoveTask: TButton;
    FLblAITasksStatus: TLabel;
    FLvTasks: TListView;
    FWizardTasks: array of TWizardTaskItem;
    procedure InitializeWizardUI;
    procedure UpdateWizardStepUI;
    procedure WizardFooterResize(Sender: TObject);
    procedure BuildStackStep;
    procedure BuildExtraDBPanel;
    procedure InitDefaultLanguages;
    procedure LoadSavedSSHProfiles;
    procedure SyncLanguagesToUI;
    procedure SyncSSHServersToUI;
    procedure SyncSSHTargetsToUI(AServerIdx: Integer);
    procedure SyncExtraDBsToUI;
    function BuildStackSummaryText: string;
    function BuildLanguagesJSON: TJSONArray;
    function BuildSSHServersJSON: TJSONArray;
    function BuildDatabasesJSON: TJSONArray;
    procedure DetectLanguagesInFolder(const AFolder: string);
    procedure ProjectModeClick(Sender: TObject);
    procedure TargetDirChange(Sender: TObject);
    procedure LanguageClick(Sender: TObject);
    procedure LanguageCheckChange(Sender: TObject);
    procedure LanguageFocusChange(Sender: TObject);
    procedure SavedSSHChange(Sender: TObject);
    procedure AddSSHServerClick(Sender: TObject);
    procedure RemoveSSHServerClick(Sender: TObject);
    procedure SSHServerSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure AddSSHTargetClick(Sender: TObject);
    procedure RemoveSSHTargetClick(Sender: TObject);
    procedure AddExtraDBClick(Sender: TObject);
    procedure RemoveExtraDBClick(Sender: TObject);
    procedure AjustaCamposBanco;
    function ValidateProjectPage(out AError: string): Boolean;
    function ValidateDatabasePage(out AError: string): Boolean;
    function TestDatabaseConnection: Boolean;
    function CreateProjectFiles: Boolean;
    function LegacyDatabasePath: string;
    function ProjectSQLitePath: string;
    function AskAIResponsive(const APrompt, ADevMsg: string; out AResponse: string): Boolean;
    procedure SaveConnectionDefaults;
    procedure DatabaseTypeChange(Sender: TObject);
    procedure PopulateDefaultDatabaseFields;
    procedure PopulateFallbackTasks;
    procedure SyncTasksToListView;
    function ParseAITasksJSON(const AResponse: string): Boolean;
    procedure WizardBackClick(Sender: TObject);
    procedure WizardNextClick(Sender: TObject);
    procedure WizardFinishClick(Sender: TObject);
    procedure WizardCancelClick(Sender: TObject);
    procedure GenerateAISpecClick(Sender: TObject);
    procedure GenerateAITasksClick(Sender: TObject);
    procedure AddManualTaskClick(Sender: TObject);
    procedure RemoveSelectedTaskClick(Sender: TObject);
    procedure TestDatabaseClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    function ValidaConexao(): boolean;
    function ProjectFileName: string;
    function WizardTaskCount: Integer;
    function WizardTaskAt(AIndex: Integer): TWizardTaskItem;
  end;

var
  frmNewProject: TfrmNewProject;

implementation

{$R *.lfm}

uses FileUtil, LazFileUtils, ZConnection, mquery2, mquery_sqlassist, mnote_project_service
  {$IFDEF WINDOWS}, Windows{$ELSE}, BaseUnix{$ENDIF};

constructor TfrmNewProject.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  MNoteTranslateResourceText(Self);
  InitializeWizardUI;
  cbDataBase.OnChange := @DatabaseTypeChange;
end;

procedure TfrmNewProject.InitializeWizardUI;
const
  StepNames: array[0..4] of string = (
    '1. Projeto',
    '2. Escopo IA',
    '3. Linguagens e SSH',
    '4. Banco de Dados',
    '5. Atividades'
  );
var
  I, X: Integer;
  SpecToolbar, DBFooterBar, TasksToolbar: TPanel;
  Col: TListColumn;
begin
  if FWizardInitialized then Exit;
  FWizardInitialized := True;

  Caption := MNoteUI('Assistente de Novo Projeto (Wizard + IA)');
  Width := 940;
  Height := 640;
  Constraints.MinWidth := 860;
  Constraints.MinHeight := 580;
  Position := poMainFormCenter;

  // Hide legacy per-tab buttons; navigation is unified in the Wizard footer
  Button1.Visible := False;
  Button2.Visible := False;
  btProcess.Visible := False;

  // Hide raw tabs so user navigates cleanly through the wizard steps
  PageControl1.ShowTabs := False;

  // Wizard Header
  FWizardHeader := TPanel.Create(Self);
  FWizardHeader.Parent := Self;
  FWizardHeader.Align := alTop;
  FWizardHeader.Height := 84;
  FWizardHeader.BevelOuter := bvNone;

  FLblWizardTitle := TLabel.Create(Self);
  FLblWizardTitle.Parent := FWizardHeader;
  FLblWizardTitle.SetBounds(16, 10, 500, 22);
  FLblWizardTitle.Caption := MNoteUI('Novo Projeto Guiado por IA');
  FLblWizardTitle.Font.Size := 13;
  FLblWizardTitle.Font.Style := [fsBold];

  FLblWizardStep := TLabel.Create(Self);
  FLblWizardStep.Parent := FWizardHeader;
  FLblWizardStep.SetBounds(16, 34, 680, 18);
  FLblWizardStep.Caption := MNoteUI('Etapa 1 de 5 - Identificação, Modo e Destino');
  FLblWizardStep.Font.Color := clGrayText;

  X := 16;
  for I := 0 to 4 do
  begin
    FStepPills[I] := TPanel.Create(Self);
    FStepPills[I].Parent := FWizardHeader;
    FStepPills[I].SetBounds(X, 56, 172, 24);
    FStepPills[I].BevelOuter := bvNone;
    FStepPills[I].BorderStyle := bsSingle;

    FStepPillLabels[I] := TLabel.Create(Self);
    FStepPillLabels[I].Parent := FStepPills[I];
    FStepPillLabels[I].Align := alClient;
    FStepPillLabels[I].Alignment := taCenter;
    FStepPillLabels[I].Layout := tlCenter;
    FStepPillLabels[I].Caption := MNoteUI(StepNames[I]);
    FStepPillLabels[I].Font.Style := [fsBold];
    Inc(X, 180);
  end;

  // Step 1 (tsProject): Caminho do Projeto (Novo vs Importar)
  FRgProjectMode := TRadioGroup.Create(Self);
  FRgProjectMode.Parent := tsProject;
  FRgProjectMode.Caption := MNoteUI('Origem do Projeto');
  FRgProjectMode.Items.Add(MNoteUI('Novo (recém criado)'));
  FRgProjectMode.Items.Add(MNoteUI('Importar já pronto'));
  FRgProjectMode.ItemIndex := 0;
  FRgProjectMode.SetBounds(18, 152, 158, 92);
  FRgProjectMode.OnClick := @ProjectModeClick;
  deTarget.OnChange := @TargetDirChange;

  // Wizard Footer
  FWizardFooter := TPanel.Create(Self);
  FWizardFooter.Parent := Self;
  FWizardFooter.Align := alBottom;
  FWizardFooter.Height := 52;
  FWizardFooter.BevelOuter := bvNone;
  FWizardFooter.OnResize := @WizardFooterResize;

  FBtnCancel := TButton.Create(Self);
  FBtnCancel.Parent := FWizardFooter;
  FBtnCancel.SetBounds(16, 11, 100, 30);
  FBtnCancel.Caption := MNoteTr('cancel');
  FBtnCancel.OnClick := @WizardCancelClick;

  FBtnBack := TButton.Create(Self);
  FBtnBack.Parent := FWizardFooter;
  FBtnBack.SetBounds(670, 11, 110, 30);
  FBtnBack.Caption := MNoteTr('wizard_back');
  FBtnBack.OnClick := @WizardBackClick;

  FBtnNext := TButton.Create(Self);
  FBtnNext.Parent := FWizardFooter;
  FBtnNext.SetBounds(788, 11, 120, 30);
  FBtnNext.Caption := MNoteTr('wizard_next');
  FBtnNext.OnClick := @WizardNextClick;

  FBtnFinish := TButton.Create(Self);
  FBtnFinish.Parent := FWizardFooter;
  FBtnFinish.SetBounds(770, 11, 138, 30);
  FBtnFinish.Caption := MNoteTr('wizard_finish');
  FBtnFinish.OnClick := @WizardFinishClick;

  WizardFooterResize(nil);

  // Step 2 (tsSpec): AI Spec toolbar
  SpecToolbar := TPanel.Create(Self);
  SpecToolbar.Parent := tsSpec;
  SpecToolbar.Align := alTop;
  SpecToolbar.Height := 42;
  SpecToolbar.BevelOuter := bvNone;

  FBtnAISpec := TButton.Create(Self);
  FBtnAISpec.Parent := SpecToolbar;
  FBtnAISpec.SetBounds(10, 7, 195, 28);
  FBtnAISpec.Caption := MNoteUI('Gerar Especificação com IA');
  FBtnAISpec.OnClick := @GenerateAISpecClick;

  FLblAISpecStatus := TLabel.Create(Self);
  FLblAISpecStatus.Parent := SpecToolbar;
  FLblAISpecStatus.SetBounds(216, 12, 540, 18);
  FLblAISpecStatus.Caption := MNoteUI('Use a IA para estruturar escopo, módulos e requisitos a partir da proposta.');
  FLblAISpecStatus.Font.Color := clGrayText;

  mespec.Align := alClient;
  mespec.ScrollBars := ssAutoBoth;

  // Step 3: Linguagens e Servidores SSH / Alvos
  BuildStackStep;

  // Step 4 (tsDatabase): Test Connection + Skip validation + Multi-DB panel
  BuildExtraDBPanel;
  DBFooterBar := TPanel.Create(Self);
  DBFooterBar.Parent := tsDatabase;
  DBFooterBar.Align := alBottom;
  DBFooterBar.Height := 46;
  DBFooterBar.BevelOuter := bvNone;

  FBtnTestDB := TButton.Create(Self);
  FBtnTestDB.Parent := DBFooterBar;
  FBtnTestDB.SetBounds(16, 8, 150, 28);
  FBtnTestDB.Caption := MNoteUI('Testar Conexão');
  FBtnTestDB.OnClick := @TestDatabaseClick;

  FChkSkipDBValidation := TCheckBox.Create(Self);
  FChkSkipDBValidation.Parent := DBFooterBar;
  FChkSkipDBValidation.SetBounds(182, 12, 390, 22);
  FChkSkipDBValidation.Caption := MNoteUI('Permitir concluir sem conexão ativa (configurar banco depois)');
  FChkSkipDBValidation.Checked := True;

  // Step 5: Project Management & Activities
  FStepTasksPage := TTabSheet.Create(PageControl1);
  FStepTasksPage.PageControl := PageControl1;
  FStepTasksPage.Caption := MNoteUI('Atividades do Projeto');

  // Ordem exata: 0=tsProject, 1=tsSpec, 2=FStepStackPage, 3=tsDatabase, 4=FStepTasksPage
  tsProject.PageIndex := 0;
  tsSpec.PageIndex := 1;
  FStepStackPage.PageIndex := 2;
  tsDatabase.PageIndex := 3;
  FStepTasksPage.PageIndex := 4;

  TasksToolbar := TPanel.Create(Self);
  TasksToolbar.Parent := FStepTasksPage;
  TasksToolbar.Align := alTop;
  TasksToolbar.Height := 44;
  TasksToolbar.BevelOuter := bvNone;

  FBtnAITasks := TButton.Create(Self);
  FBtnAITasks.Parent := TasksToolbar;
  FBtnAITasks.SetBounds(10, 8, 185, 28);
  FBtnAITasks.Caption := MNoteUI('Gerar Atividades com IA');
  FBtnAITasks.OnClick := @GenerateAITasksClick;

  FBtnAddTask := TButton.Create(Self);
  FBtnAddTask.Parent := TasksToolbar;
  FBtnAddTask.SetBounds(202, 8, 130, 28);
  FBtnAddTask.Caption := MNoteUI('+ Adicionar Tarefa');
  FBtnAddTask.OnClick := @AddManualTaskClick;

  FBtnRemoveTask := TButton.Create(Self);
  FBtnRemoveTask.Parent := TasksToolbar;
  FBtnRemoveTask.SetBounds(340, 8, 130, 28);
  FBtnRemoveTask.Caption := MNoteUI('Remover');
  FBtnRemoveTask.OnClick := @RemoveSelectedTaskClick;

  FLblAITasksStatus := TLabel.Create(Self);
  FLblAITasksStatus.Parent := TasksToolbar;
  FLblAITasksStatus.SetBounds(480, 13, 300, 18);
  FLblAITasksStatus.Caption := MNoteUI('Atividades criadas serão enviadas ao painel Tasks.');
  FLblAITasksStatus.Font.Color := clGrayText;

  FLvTasks := TListView.Create(Self);
  FLvTasks.Parent := FStepTasksPage;
  FLvTasks.Align := alClient;
  FLvTasks.ViewStyle := vsReport;
  FLvTasks.RowSelect := True;
  FLvTasks.ReadOnly := True;
  FLvTasks.GridLines := True;

  Col := FLvTasks.Columns.Add; Col.Caption := '#'; Col.Width := 42;
  Col := FLvTasks.Columns.Add; Col.Caption := MNoteUI('Atividade / Tarefa'); Col.Width := 220;
  Col := FLvTasks.Columns.Add; Col.Caption := MNoteUI('Descrição'); Col.Width := 320;
  Col := FLvTasks.Columns.Add; Col.Caption := MNoteUI('Prioridade'); Col.Width := 85;
  Col := FLvTasks.Columns.Add; Col.Caption := MNoteUI('Área'); Col.Width := 110;

  PageControl1.ActivePage := tsProject;
  MNoteApplyVisualIdentity(Self);
  UpdateWizardStepUI;
end;

procedure TfrmNewProject.UpdateWizardStepUI;
const
  StepDescriptions: array[0..4] of string = (
    'Etapa 1 de 5 — Identificação, Modo (Novo/Importar), Proposta e Destino',
    'Etapa 2 de 5 — Especificação & Arquitetura assistida por IA',
    'Etapa 3 de 5 — Linguagens Usadas (com foco) e Servidores SSH / Alvos',
    'Etapa 4 de 5 — Configuração de Banco(s) de Dados',
    'Etapa 5 de 5 — Plano de Atividades & Gerenciamento de Projeto'
  );
var
  Idx, I: Integer;
begin
  if not FWizardInitialized then Exit;
  Idx := PageControl1.ActivePageIndex;
  if (Idx < 0) or (Idx > 4) then Idx := 0;

  FLblWizardStep.Caption := MNoteUI(StepDescriptions[Idx]);
  for I := 0 to 4 do
  begin
    if I = Idx then
    begin
      FStepPills[I].Color := RGBToColor(37, 99, 235);
      FStepPillLabels[I].Font.Color := clWhite;
    end
    else if I < Idx then
    begin
      FStepPills[I].Color := RGBToColor(22, 163, 74);
      FStepPillLabels[I].Font.Color := clWhite;
    end
    else
    begin
      FStepPills[I].Color := clBtnFace;
      FStepPillLabels[I].Font.Color := clWindowText;
    end;
  end;

  FBtnBack.Enabled := Idx > 0;
  FBtnNext.Visible := Idx < 4;
  FBtnFinish.Visible := Idx = 4;
  WizardFooterResize(nil);
end;

procedure TfrmNewProject.WizardFooterResize(Sender: TObject);
var
  FooterW, RightX: Integer;
begin
  if (FWizardFooter = nil) or (FBtnFinish = nil) or (FBtnNext = nil) or (FBtnBack = nil) then
    Exit;
  FooterW := FWizardFooter.ClientWidth;
  if FooterW < 400 then
    FooterW := ClientWidth;
  if FooterW < 400 then
    FooterW := 924;

  RightX := FooterW - 16;
  FBtnFinish.SetBounds(RightX - FBtnFinish.Width, 11, FBtnFinish.Width, 30);
  FBtnNext.SetBounds(RightX - FBtnNext.Width, 11, FBtnNext.Width, 30);

  if FBtnFinish.Visible then
    RightX := FBtnFinish.Left - 8
  else if FBtnNext.Visible then
    RightX := FBtnNext.Left - 8;

  FBtnBack.SetBounds(RightX - FBtnBack.Width, 11, FBtnBack.Width, 30);
end;

function TfrmNewProject.ValidateProjectPage(out AError: string): Boolean;
begin
  AError := '';
  if Trim(deTarget.Text) = '' then
  begin
    AError := 'Selecione a pasta de destino.';
    Exit(False);
  end;
  if Trim(edproject.Text) = '' then
  begin
    AError := 'Informe o nome do projeto.';
    Exit(False);
  end;
  if (Trim(edproject.Text) = '.') or (Trim(edproject.Text) = '..') or
    (ExtractFileName(Trim(edproject.Text)) <> Trim(edproject.Text)) or
    (Pos(':', edproject.Text) > 0) or (Pos('*', edproject.Text) > 0) or
    (Pos('?', edproject.Text) > 0) or (Pos('"', edproject.Text) > 0) or
    (Pos('<', edproject.Text) > 0) or (Pos('>', edproject.Text) > 0) or
    (Pos('|', edproject.Text) > 0) or (Pos('/', edproject.Text) > 0) or
    (Pos(#92, edproject.Text) > 0) then
  begin
    AError := 'Informe um nome de arquivo válido para o projeto.';
    Exit(False);
  end;
  if FileExists(ProjectFileName) or DirectoryExists(ProjectFileName) or
    FileExists(LegacyDatabasePath) or DirectoryExists(LegacyDatabasePath) then
  begin
    AError := 'Já existe um projeto ou banco com esse nome na pasta selecionada.';
    Exit(False);
  end;
  Result := True;
end;

function TfrmNewProject.ValidateDatabasePage(out AError: string): Boolean;
begin
  AError := '';
  if (cbDataBase.ItemIndex < 0) or (cbDataBase.ItemIndex > 4) then
  begin
    AError := 'Selecione o tipo de banco de dados.';
    Exit(False);
  end;

  if cbDataBase.ItemIndex = 2 then
  begin
    if Trim(edBancoPost.Text) = '' then
    begin
      AError := 'Informe o arquivo SQLite.';
      Exit(False);
    end;
  end
  else
  begin
    if Trim(edHostNamePost.Text) = '' then
    begin
      AError := 'Informe o hostname do banco.';
      Exit(False);
    end;
    if Trim(edBancoPost.Text) = '' then
    begin
      AError := 'Informe o banco de dados.';
      Exit(False);
    end;
  end;
  Result := True;
end;

function TfrmNewProject.LegacyDatabasePath: string;
begin
  Result := IncludeTrailingPathDelimiter(ExpandFileName(Trim(deTarget.Text))) +
    Trim(edproject.Text) + '.db';
end;

function TfrmNewProject.ProjectSQLitePath: string;
begin
  { Banco da aplicação do projeto: <destino>\db\<nome>.db (não o banco global do MNote). }
  if (Trim(deTarget.Text) = '') or (Trim(edproject.Text) = '') then
    Exit(FSetMain.BancoSQLite);
  Result := IncludeTrailingPathDelimiter(ExpandFileName(Trim(deTarget.Text))) +
    'db' + PathDelim + LowerCase(Trim(edproject.Text)) + '.db';
end;

function TfrmNewProject.AskAIResponsive(const APrompt, ADevMsg: string; out AResponse: string): Boolean;
var
  OldCursor: TCursor;
begin
  OldCursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  Enabled := False;
  try
    Result := MNoteAI.SendQuestionPumped(APrompt, ADevMsg, AResponse);
  finally
    Enabled := True;
    Screen.Cursor := OldCursor;
  end;
end;

function TfrmNewProject.ProjectFileName: string;
begin
  Result := ChangeFileExt(LegacyDatabasePath, '.mnoteproj.json');
end;

function PublishProjectFile(const ASource, ADestination: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := Windows.MoveFileW(PWideChar(UTF8Decode(ASource)),
    PWideChar(UTF8Decode(ADestination)));
  {$ELSE}
  Result := fpLink(PChar(ASource), PChar(ADestination)) = 0;
  {$ENDIF}
end;

function TfrmNewProject.CreateProjectFiles: Boolean;
var
  Root, Stage, StageDB, StageProject, Template, ExeDir, LibraryPath, ErrorText: string;
  StageID: TGUID;
  DB: TdmBase;
  Project: TMNoteProjectService;
  DBPublished: Boolean;
  I: Integer;
begin
  Result := False;
  if not ValidateProjectPage(ErrorText) then
  begin
    MessageHint(ErrorText);
    Exit;
  end;
  Root := ExtractFileDir(LegacyDatabasePath);
  ExeDir := IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName));
  Template := ExeDir + 'db' + PathDelim + 'projeto_padrao.db';
  if not FileExists(Template) then
    Template := ExpandFileName(ExeDir + '..' + PathDelim + 'db' + PathDelim + 'projeto_padrao.db');
  LibraryPath := ObterCaminhoSQLiteLib;
  {$IFDEF WINDOWS}
  if not FileExists(LibraryPath) then
    LibraryPath := ExeDir + 'libs\sqlite\win32\sqlite3.dll';
  if not FileExists(LibraryPath) then
    LibraryPath := ExpandFileName(ExeDir + '..\libs\sqlite\win32\sqlite3.dll');
  {$ENDIF}

  if (cbDataBase.ItemIndex = 2) and (Trim(edBancoPost.Text) <> '') then
    ForceDirectories(ExtractFileDir(ExpandFileName(Trim(edBancoPost.Text))));
  if not ForceDirectories(Root) or (CreateGUID(StageID) <> 0) then
  begin
    MessageHint(MNoteUI('Não foi possível preparar a pasta do projeto.'));
    Exit;
  end;
  Stage := IncludeTrailingPathDelimiter(Root) + '.mnote-' + GUIDToString(StageID);
  if not CreateDirUTF8(Stage) then
  begin
    MessageHint(MNoteUI('Não foi possível preparar os arquivos do projeto.'));
    Exit;
  end;
  StageDB := IncludeTrailingPathDelimiter(Stage) + 'project.db';
  StageProject := IncludeTrailingPathDelimiter(Stage) + 'project.mnoteproj.json';
  DBPublished := False;
  try
    try
      if not FileUtil.CopyFile(Template, StageDB, []) then
        raise Exception.Create(MNoteUI('Não foi possível copiar o banco modelo: ') + Template);
      DB := TdmBase.Create(nil);
      try
        if not DB.ConectaSQLite(StageDB, LibraryPath) then
          raise Exception.Create(MNoteUI('Não foi possível abrir o banco modelo SQLite.'));
        if not DB.SalvarDadosMaster(Trim(edproject.Text), edPropose.Text,
          LegacyDatabasePath, cbDataBase.ItemIndex) then
          raise Exception.Create(MNoteUI('Não foi possível salvar os dados do projeto.'));
        DB.RegistraParam('SPEC', mespec.Text);
        DB.RegistraParam('HOSTNAME', Trim(edHostNamePost.Text));
        DB.RegistraParam('SCHEMA', Trim(edSchemaPost.Text));
        DB.RegistraParam('DATABASE', Trim(edBancoPost.Text));
        DB.RegistraParam('USER', Trim(edusuarioPost.Text));
        DB.RegistraParam('PASSWORD', edPasswrdPost.Text);
        DB.RegistraParam('DEFAULTFOLDER', Root);
        if (FRgProjectMode <> nil) and (FRgProjectMode.ItemIndex = 1) then
          DB.RegistraParam('PROJECT_MODE', 'import')
        else
          DB.RegistraParam('PROJECT_MODE', 'new');
        with BuildLanguagesJSON do
        try
          DB.RegistraParam('LANGUAGES_JSON', AsJSON);
        finally
          Free;
        end;
        with BuildSSHServersJSON do
        try
          DB.RegistraParam('SSH_SERVERS_JSON', AsJSON);
        finally
          Free;
        end;
        with BuildDatabasesJSON do
        try
          DB.RegistraParam('DATABASES_JSON', AsJSON);
        finally
          Free;
        end;
      finally
        DB.Free;
      end;
      Project := TMNoteProjectService.Create;
      try
        Project.NewProject(Trim(edproject.Text), Root);
        Project.Project.Description := edPropose.Text;
        Project.Project.Goal := edPropose.Text;
        Project.Project.Scope := mespec.Text;
        if (FRgProjectMode <> nil) and (FRgProjectMode.ItemIndex = 1) then
          Project.Project.ProjectData.Strings['project_mode'] := 'import'
        else
          Project.Project.ProjectData.Strings['project_mode'] := 'new';
        Project.Project.ProjectData.Delete('languages');
        Project.Project.ProjectData.Add('languages', BuildLanguagesJSON);
        Project.Project.ProjectData.Delete('ssh_servers');
        Project.Project.ProjectData.Add('ssh_servers', BuildSSHServersJSON);
        Project.Project.ProjectData.Delete('databases');
        Project.Project.ProjectData.Add('databases', BuildDatabasesJSON);
        for I := 0 to High(FWizardTasks) do
          Project.Tasks.AddTask(FWizardTasks[I].Title, FWizardTasks[I].Description,
            FWizardTasks[I].Priority, FWizardTasks[I].OwnerRole, '', I + 1);
        if not Project.SaveAs(StageProject) then
          raise Exception.Create(Project.LastError);
      finally
        Project.Free;
      end;
      DBPublished := PublishProjectFile(StageDB, LegacyDatabasePath);
      if not DBPublished or not PublishProjectFile(StageProject, ProjectFileName) then
        raise Exception.Create(MNoteUI('Não foi possível publicar o projeto. Confira se o nome está disponível.'));
      Result := True;
    except
      on E: Exception do
        MessageHint(E.Message);
    end;
  finally
    if DBPublished and not Result then
      if not DeleteFileUTF8(LegacyDatabasePath) then
        MessageHint(MNoteUI('Não foi possível remover o banco criado parcialmente: ') + LegacyDatabasePath);
    if FileExists(StageDB) then DeleteFileUTF8(StageDB);
    if FileExists(StageProject) then DeleteFileUTF8(StageProject);
    RemoveDirUTF8(Stage);
  end;
end;

function TfrmNewProject.TestDatabaseConnection: Boolean;
var
  Connection: TZConnection;
  ErrorText, ExeDir: string;
begin
  Result := False;
  if not ValidateDatabasePage(ErrorText) then
  begin
    MessageHint(ErrorText);
    Exit;
  end;
  ExeDir := IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName));
  Connection := TZConnection.Create(nil);
  try
    try
      Connection.HostName := Trim(edHostNamePost.Text);
      Connection.Database := Trim(edBancoPost.Text);
      Connection.User := Trim(edusuarioPost.Text);
      Connection.Password := edPasswrdPost.Text;
      case cbDataBase.ItemIndex of
        0:
          begin
            Connection.Protocol := 'mysql';
            Connection.LibraryLocation := FSetMain.DLLMyPath;
            {$IFDEF WINDOWS}
            if Connection.LibraryLocation = '' then
              if FileExists(ExeDir + 'libmysql.dll') then
                Connection.LibraryLocation := ExeDir + 'libmysql.dll';
            {$ENDIF}
          end;
        1:
          begin
            Connection.Protocol := 'postgresql';
            {$IFDEF WINDOWS}
            Connection.LibraryLocation := ResolvePostgresLibPath(FSetMain.DLLPostPath);
            {$ELSE}
            Connection.LibraryLocation := FSetMain.DLLPostPath;
            {$ENDIF}
            if FSetMain.PortaPost > 0 then
              Connection.Port := FSetMain.PortaPost;
          end;
        2:
          begin
            Connection.Protocol := 'sqlite';
            if SameFileName(Connection.Database, LegacyDatabasePath) then
            begin
              Connection.Database := ExeDir + 'db' + PathDelim + 'projeto_padrao.db';
              if not FileExists(Connection.Database) then
                Connection.Database := ExpandFileName(ExeDir + '..' + PathDelim +
                  'db' + PathDelim + 'projeto_padrao.db');
            end;
            if not FileExists(Connection.Database) then
              raise Exception.Create(MNoteUI('Arquivo SQLite não encontrado.'));
            Connection.ReadOnly := True;
            Connection.LibraryLocation := ObterCaminhoSQLiteLib;
            if not FileExists(Connection.LibraryLocation) then
              Connection.LibraryLocation := LocalizaBibliotecaBanco('sqlite',
                ['sqlite3.dll', 'libsqlite3.so'], '');
          end;
        3:
          begin
            Connection.Protocol := 'mssql';
            {$IFDEF WINDOWS}
            Connection.LibraryLocation := LocalizaBibliotecaBanco('mssql',
              ['sybdb.dll', 'libsybdb-5.dll', 'ntwdblib.dll'], FSetMain.DLLMSSQLPath);
            {$ELSE}
            Connection.LibraryLocation := LocalizaBibliotecaBanco('mssql',
              ['libsybdb.so.5', 'libsybdb.so'], FSetMain.DLLMSSQLPath);
            {$ENDIF}
            PreparaPastaBiblioteca(Connection.LibraryLocation);
            if Pos('sybdb', LowerCase(ExtractFileName(Connection.LibraryLocation))) > 0 then
              Connection.Protocol := 'FreeTDS_MsSQL>=2005';
          end;
        4:
          begin
            Connection.Protocol := 'oracle';
            {$IFDEF WINDOWS}
            Connection.LibraryLocation := LocalizaBibliotecaBanco('oracle',
              ['oci.dll'], FSetMain.DLLOraclePath);
            {$ELSE}
            Connection.LibraryLocation := LocalizaBibliotecaBanco('oracle',
              ['libclntsh.so'], FSetMain.DLLOraclePath);
            {$ENDIF}
            PreparaPastaBiblioteca(Connection.LibraryLocation);
            Connection.Database := BuildOracleConnectString(Connection.HostName,
              Connection.Database, Connection.Port, False);
          end;
      end;
      Connection.Connect;
      Result := Connection.Connected;
    except
      on E: Exception do
        MessageHint(MNoteUI('Conexão inválida: ') + E.Message);
    end;
  finally
    Connection.Free;
  end;
end;

procedure TfrmNewProject.DatabaseTypeChange(Sender: TObject);
begin
  PopulateDefaultDatabaseFields;
end;

procedure TfrmNewProject.PopulateDefaultDatabaseFields;
begin
  case cbDataBase.ItemIndex of
    0:
      begin
        edHostNamePost.Text := FSetMain.HostnameMy;
        edSchemaPost.Text := '';
        edBancoPost.Text := FSetMain.BancoMy;
        edusuarioPost.Text := FSetMain.UsernameMy;
        edPasswrdPost.Text := FSetMain.PasswordMy;
      end;
    1:
      begin
        edHostNamePost.Text := FSetMain.HostnamePost;
        edSchemaPost.Text := FSetMain.SchemaPost;
        edBancoPost.Text := FSetMain.BancoPOST;
        edusuarioPost.Text := FSetMain.UsernamePost;
        edPasswrdPost.Text := FSetMain.PasswordPost;
      end;
    2:
      begin
        edHostNamePost.Text := '';
        edSchemaPost.Text := '';
        edBancoPost.Text := ProjectSQLitePath;
        edusuarioPost.Text := '';
        edPasswrdPost.Text := '';
      end;
    3:
      begin
        edHostNamePost.Text := FSetMain.HostnameMSSQL;
        edSchemaPost.Text := FSetMain.SchemaMSSQL;
        edBancoPost.Text := FSetMain.BancoMSSQL;
        edusuarioPost.Text := FSetMain.UsernameMSSQL;
        edPasswrdPost.Text := FSetMain.PasswordMSSQL;
      end;
    4:
      begin
        edHostNamePost.Text := FSetMain.HostnameOracle;
        edSchemaPost.Text := FSetMain.SchemaOracle;
        edBancoPost.Text := FSetMain.BancoOracle;
        edusuarioPost.Text := FSetMain.UsernameOracle;
        edPasswrdPost.Text := FSetMain.PasswordOracle;
      end;
  end;
  AjustaCamposBanco;
end;

procedure TfrmNewProject.SaveConnectionDefaults;
begin
  case cbDataBase.ItemIndex of
    0:
      begin
        FSetMain.HostnameMy := Trim(edHostNamePost.Text);
        FSetMain.BancoMy := Trim(edBancoPost.Text);
        FSetMain.UsernameMy := Trim(edusuarioPost.Text);
        FSetMain.PasswordMy := edPasswrdPost.Text;
      end;
    1:
      begin
        FSetMain.HostnamePost := Trim(edHostNamePost.Text);
        FSetMain.SchemaPost := Trim(edSchemaPost.Text);
        FSetMain.BancoPOST := Trim(edBancoPost.Text);
        FSetMain.UsernamePost := Trim(edusuarioPost.Text);
        FSetMain.PasswordPost := edPasswrdPost.Text;
      end;
    2:
      FSetMain.BancoSQLite := Trim(edBancoPost.Text);
    3:
      begin
        FSetMain.HostnameMSSQL := Trim(edHostNamePost.Text);
        FSetMain.SchemaMSSQL := Trim(edSchemaPost.Text);
        FSetMain.BancoMSSQL := Trim(edBancoPost.Text);
        FSetMain.UsernameMSSQL := Trim(edusuarioPost.Text);
        FSetMain.PasswordMSSQL := edPasswrdPost.Text;
      end;
    4:
      begin
        FSetMain.HostnameOracle := Trim(edHostNamePost.Text);
        FSetMain.SchemaOracle := Trim(edSchemaPost.Text);
        FSetMain.BancoOracle := Trim(edBancoPost.Text);
        FSetMain.UsernameOracle := Trim(edusuarioPost.Text);
        FSetMain.PasswordOracle := edPasswrdPost.Text;
      end;
  end;

end;

procedure TfrmNewProject.Button1Click(Sender: TObject);
begin
  WizardNextClick(Sender);
end;

procedure TfrmNewProject.btProcessClick(Sender: TObject);
begin
  WizardNextClick(Sender);
end;

procedure TfrmNewProject.Button2Click(Sender: TObject);
begin
  WizardNextClick(Sender);
end;

procedure TfrmNewProject.WizardBackClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := PageControl1.ActivePageIndex;
  if Idx > 0 then
  begin
    PageControl1.ActivePageIndex := Idx - 1;
    UpdateWizardStepUI;
  end;
end;

procedure TfrmNewProject.WizardNextClick(Sender: TObject);
var
  ErrorText: string;
begin
  case PageControl1.ActivePageIndex of
    0:
      begin
        if not ValidateProjectPage(ErrorText) then
        begin
          MessageHint(ErrorText);
          Exit;
        end;
        PageControl1.ActivePage := tsSpec;
        UpdateWizardStepUI;
      end;
    1:
      begin
        if Trim(mespec.Text) = '' then
        begin
          MessageHint(MNoteUI('Informe ou gere com IA a especificação do projeto.'));
          Exit;
        end;
        PageControl1.ActivePage := FStepStackPage;
        UpdateWizardStepUI;
      end;
    2:
      begin
        PageControl1.ActivePage := tsDatabase;
        PopulateDefaultDatabaseFields;
        UpdateWizardStepUI;
      end;
    3:
      begin
        if not FChkSkipDBValidation.Checked and not TestDatabaseConnection then
          Exit;
        PageControl1.ActivePage := FStepTasksPage;
        if Length(FWizardTasks) = 0 then
          PopulateFallbackTasks;
        UpdateWizardStepUI;
      end;
  end;
end;

procedure TfrmNewProject.WizardFinishClick(Sender: TObject);
var
  RequireConn: Boolean;
begin
  RequireConn := not ((FChkSkipDBValidation <> nil) and FChkSkipDBValidation.Checked);
  if RequireConn and not TestDatabaseConnection then Exit;
  if CreateProjectFiles then
  begin
    SaveConnectionDefaults;
    { Close em formulário modal redefine ModalResult para mrCancel; basta definir mrOk. }
    ModalResult := mrOk;
  end;
end;

procedure TfrmNewProject.WizardCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
  Close;
end;

procedure TfrmNewProject.GenerateAISpecClick(Sender: TObject);
var
  Prompt, DevMsg, Response: string;
begin
  FLblAISpecStatus.Caption := MNoteUI('Consultando IA para gerar especificação...');
  Application.ProcessMessages;

  Prompt := Format(
    'Crie uma especificação técnica objetiva em português para um novo projeto:' + LineEnding +
    '- Nome do projeto: %s' + LineEnding +
    '- Proposta / Objetivo: %s' + LineEnding +
    '- Banco de dados previsto: %s' + LineEnding +
    '- Diretório: %s' + LineEnding + LineEnding +
    'Inclua: 1) Visão Geral, 2) Módulos Principais, 3) Requisitos Funcionais, ' +
    '4) Estrutura de Dados / Integrações, 5) Critérios de Pronto.',
    [Trim(edproject.Text), Trim(edPropose.Text), cbDataBase.Text, Trim(deTarget.Text)]);
  DevMsg := 'Responda em texto limpo estruturado, pronto para documentação técnica de projeto.';

  if AskAIResponsive(Prompt, DevMsg, Response) and (Trim(Response) <> '') then
  begin
    mespec.Text := Trim(Response);
    FLblAISpecStatus.Caption := MNoteUI('Especificação gerada com IA. Revise ou edite antes de avançar.');
  end
  else
  begin
    if Trim(mespec.Text) = '' then
      mespec.Text :=
        '1. Visão Geral' + LineEnding +
        'Projeto: ' + Trim(edproject.Text) + LineEnding +
        'Objetivo: ' + Trim(edPropose.Text) + LineEnding + LineEnding +
        '2. Módulos Principais' + LineEnding +
        '- Núcleo de domínio e regras de negócio' + LineEnding +
        '- Persistência e integração (' + cbDataBase.Text + ')' + LineEnding +
        '- Interface e fluxo do usuário' + LineEnding + LineEnding +
        '3. Critérios de Pronto' + LineEnding +
        '- Build limpo e validação funcional das entregas.';
    FLblAISpecStatus.Caption := MNoteUI('IA indisponível; modelo base preenchido para edição.');
  end;
end;

procedure TfrmNewProject.PopulateFallbackTasks;
begin
  SetLength(FWizardTasks, 5);
  FWizardTasks[0].Title := 'Estruturar arquitetura e repositório';
  FWizardTasks[0].Description := 'Organizar pastas, dependências iniciais e configuração do projeto ' + Trim(edproject.Text);
  FWizardTasks[0].Priority := 'alta';
  FWizardTasks[0].OwnerRole := 'Arquitetura';

  FWizardTasks[1].Title := 'Modelar banco de dados (' + cbDataBase.Text + ')';
  FWizardTasks[1].Description := 'Definir tabelas, chaves, índices e scripts iniciais de persistência';
  FWizardTasks[1].Priority := 'alta';
  FWizardTasks[1].OwnerRole := 'Dados';

  FWizardTasks[2].Title := 'Implementar núcleo de regras de negócio';
  FWizardTasks[2].Description := 'Desenvolver os casos de uso descritos na proposta e especificação';
  FWizardTasks[2].Priority := 'alta';
  FWizardTasks[2].OwnerRole := 'Backend';

  FWizardTasks[3].Title := 'Construir interface e fluxos principais';
  FWizardTasks[3].Description := 'Implementar telas/rotas de interação e validação de entrada';
  FWizardTasks[3].Priority := 'normal';
  FWizardTasks[3].OwnerRole := 'Frontend/UI';

  FWizardTasks[4].Title := 'Validar build, testes e documentação';
  FWizardTasks[4].Description := 'Executar testes de integração, revisar erros e atualizar README/escopo';
  FWizardTasks[4].Priority := 'normal';
  FWizardTasks[4].OwnerRole := 'QA';

  SyncTasksToListView;
end;

function TfrmNewProject.ParseAITasksJSON(const AResponse: string): Boolean;
var
  CleanText: string;
  StartIdx, EndIdx, I: Integer;
  Data: TJSONData;
  Arr: TJSONArray;
  Obj: TJSONObject;
  Tasks: array of TWizardTaskItem;
begin
  Result := False;
  CleanText := Trim(AResponse);
  StartIdx := Pos('[', CleanText);
  EndIdx := LastDelimiter(']', CleanText);
  if (StartIdx <= 0) or (EndIdx <= StartIdx) then Exit;
  CleanText := Copy(CleanText, StartIdx, EndIdx - StartIdx + 1);
  try
    Data := GetJSON(CleanText);
    try
      if not (Data is TJSONArray) then Exit;
      Arr := TJSONArray(Data);
      if Arr.Count = 0 then Exit;
      if Arr.Count > 12 then Exit;
      SetLength(Tasks, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        if not (Arr.Items[I] is TJSONObject) then Exit;
        Obj := TJSONObject(Arr.Items[I]);
        if (Obj.Find('title') = nil) or
          (Obj.Find('title').JSONType <> jtString) then Exit;
        Tasks[I].Title := Trim(Obj.Get('title', ''));
        if Tasks[I].Title = '' then Exit;
        Tasks[I].Description := Trim(Obj.Get('description', ''));
        Tasks[I].Priority := LowerCase(Trim(Obj.Get('priority', 'normal')));
        if (Tasks[I].Priority <> 'alta') and (Tasks[I].Priority <> 'normal') and
          (Tasks[I].Priority <> 'baixa') then Exit;
        Tasks[I].OwnerRole := Trim(Obj.Get('area', 'Dev'));
      end;
      FWizardTasks := Tasks;
      SyncTasksToListView;
      Result := True;
    finally
      Data.Free;
    end;
  except
    Result := False;
  end;
end;

procedure TfrmNewProject.SyncTasksToListView;
var
  I: Integer;
  Item: TListItem;
begin
  if FLvTasks = nil then Exit;
  FLvTasks.Items.BeginUpdate;
  try
    FLvTasks.Items.Clear;
    for I := 0 to High(FWizardTasks) do
    begin
      Item := FLvTasks.Items.Add;
      Item.Caption := IntToStr(I + 1);
      Item.SubItems.Add(FWizardTasks[I].Title);
      Item.SubItems.Add(FWizardTasks[I].Description);
      Item.SubItems.Add(FWizardTasks[I].Priority);
      Item.SubItems.Add(FWizardTasks[I].OwnerRole);
    end;
  finally
    FLvTasks.Items.EndUpdate;
  end;
end;

procedure TfrmNewProject.GenerateAITasksClick(Sender: TObject);
var
  Prompt, DevMsg, Response: string;
begin
  FLblAITasksStatus.Caption := MNoteUI('Gerando plano de atividades com IA...');
  Application.ProcessMessages;

  Prompt := Format(
    'Com base no projeto "%s" (modo: %s), proposta "%s", banco "%s", stack/infraestrutura:' + LineEnding +
    '%s' + LineEnding + 'e especificação:' + LineEnding +
    '%s' + LineEnding + LineEnding +
    'Cubra TODOS os componentes citados (aplicações, portal web, banco, infraestrutura/implantação). ' +
    'Gere de 5 a 10 atividades práticas para o gerenciamento do projeto em JSON array puro, ' +
    'com objetos contendo: "title", "description", "priority" ("alta"|"normal"|"baixa"), "area".',
    [Trim(edproject.Text),
     IfThen((FRgProjectMode <> nil) and (FRgProjectMode.ItemIndex = 1), 'Importar projeto existente', 'Novo projeto'),
     Trim(edPropose.Text), cbDataBase.Text, BuildStackSummaryText, Trim(mespec.Text)]);
  DevMsg := 'Retorne somente um array JSON válido sem markdown.';

  if AskAIResponsive(Prompt, DevMsg, Response) and ParseAITasksJSON(Response) then
    FLblAITasksStatus.Caption := Format(MNoteUI('%d atividades geradas com IA.'), [Length(FWizardTasks)])
  else
  begin
    if Length(FWizardTasks) = 0 then
      PopulateFallbackTasks;
    FLblAITasksStatus.Caption := MNoteUI('A IA não retornou um plano válido. A lista atual foi preservada.');
  end;
end;

procedure TfrmNewProject.AddManualTaskClick(Sender: TObject);
var
  Title, Desc: string;
  N: Integer;
begin
  Title := '';
  if not InputQuery(MNoteUI('Nova Atividade'), MNoteUI('Título da atividade:'), Title) then Exit;
  Title := Trim(Title);
  if Title = '' then Exit;
  Desc := '';
  InputQuery(MNoteUI('Nova Atividade'), MNoteUI('Descrição:'), Desc);

  N := Length(FWizardTasks);
  SetLength(FWizardTasks, N + 1);
  FWizardTasks[N].Title := Title;
  FWizardTasks[N].Description := Trim(Desc);
  FWizardTasks[N].Priority := 'normal';
  FWizardTasks[N].OwnerRole := 'Projeto';
  SyncTasksToListView;
end;

procedure TfrmNewProject.RemoveSelectedTaskClick(Sender: TObject);
var
  Idx, I: Integer;
begin
  if (FLvTasks = nil) or (FLvTasks.Selected = nil) then Exit;
  Idx := FLvTasks.Selected.Index;
  if (Idx < 0) or (Idx >= Length(FWizardTasks)) then Exit;
  for I := Idx to High(FWizardTasks) - 1 do
    FWizardTasks[I] := FWizardTasks[I + 1];
  SetLength(FWizardTasks, Length(FWizardTasks) - 1);
  SyncTasksToListView;
end;

procedure TfrmNewProject.TestDatabaseClick(Sender: TObject);
var
  ErrorText: string;
begin
  if not ValidateDatabasePage(ErrorText) then
  begin
    MessageHint(ErrorText);
    Exit;
  end;
  if TestDatabaseConnection then
    MessageDlg(MNoteUI('Banco de Dados'), MNoteUI('Conexão validada com sucesso!'), mtInformation, [mbOK], 0);
end;

function TfrmNewProject.WizardTaskCount: Integer;
begin
  Result := Length(FWizardTasks);
end;

function TfrmNewProject.WizardTaskAt(AIndex: Integer): TWizardTaskItem;
begin
  Result := FWizardTasks[AIndex];
end;

procedure TfrmNewProject.PageControl1Change(Sender: TObject);
begin
  if PageControl1.ActivePage = tsDatabase then
    AjustaCamposBanco;
  UpdateWizardStepUI;
end;

procedure TfrmNewProject.AjustaCamposBanco;
var
  dbType: Integer;
begin
  dbType := cbDataBase.ItemIndex;
  Label6.Visible := True;
  edHostNamePost.Visible := True;
  Label10.Visible := True;
  edSchemaPost.Visible := True;
  Label7.Visible := True;
  edBancoPost.Visible := True;
  Label8.Visible := True;
  edusuarioPost.Visible := True;
  Label9.Visible := True;
  edPasswrdPost.Visible := True;

  case dbType of
    0: // MySQL
      begin
        Label10.Visible := False;
        edSchemaPost.Visible := False;
      end;
    1: // PostgreSQL
      begin
      end;
    2: // SQLite
      begin
        if (Trim(edBancoPost.Text) = '') or SameText(Trim(edBancoPost.Text), Trim(FSetMain.BancoSQLite)) or
          SameText(Trim(edBancoPost.Text), LegacyDatabasePath) then
          edBancoPost.Text := ProjectSQLitePath;
        Label6.Visible := False;
        edHostNamePost.Visible := False;
        Label10.Visible := False;
        edSchemaPost.Visible := False;
        Label8.Visible := False;
        edusuarioPost.Visible := False;
        Label9.Visible := False;
        edPasswrdPost.Visible := False;
      end;
    3, 4: // MSSQL / Oracle
      begin
      end;
  end;
end;

function TfrmNewProject.ValidaConexao(): boolean;
begin
  Result := TestDatabaseConnection;
end;

procedure TfrmNewProject.InitDefaultLanguages;
  procedure AddLang(const AName, AFocus: string);
  var
    N: Integer;
  begin
    N := Length(FWizardLangs);
    SetLength(FWizardLangs, N + 1);
    FWizardLangs[N].Name := AName;
    FWizardLangs[N].Focus := AFocus;
    FWizardLangs[N].Selected := False;
  end;
begin
  SetLength(FWizardLangs, 0);
  AddLang('Lazarus / Pascal', 'Desktop');
  AddLang('PHP', 'Web');
  AddLang('C', 'Sistema / Daemon');
  AddLang('C++', 'Desktop / Alta Performance');
  AddLang('C#', 'Desktop / Web / API');
  AddLang('Java', 'Backend / Web / Mobile');
  AddLang('Kotlin', 'Mobile / Backend');
  AddLang('Python', 'IA / Scripts / Backend');
  AddLang('JavaScript / TypeScript', 'Web / Frontend / Node');
  AddLang('HTML', 'Web / Interface');
  AddLang('CSS', 'Web / Estilo');
  AddLang('SQL', 'Banco de Dados');
  AddLang('Shell / Bash', 'Automação / Servidor Linux');
  AddLang('Batch (.bat/.cmd)', 'Automação Windows');
  AddLang('JSON / YAML / XML', 'Configuração / Integração');
  AddLang('Markdown', 'Documentação');
  SyncLanguagesToUI;
end;

procedure TfrmNewProject.LoadSavedSSHProfiles;
var
  ProfileFile: string;
  SL: TStringList;
  JData: TJSONData;
  Arr: TJSONArray;
  Obj: TJSONObject;
  I, N: Integer;
begin
  SetLength(FSavedSSHProfiles, 0);
  if FCbSavedSSH = nil then Exit;
  FCbSavedSSH.Items.Clear;
  FCbSavedSSH.Items.Add('(Novo servidor manual)');

  ProfileFile := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'ssh_profiles.json';
  if FileExists(ProfileFile) then
  begin
    SL := TStringList.Create;
    JData := nil;
    try
      SL.LoadFromFile(ProfileFile, TEncoding.UTF8);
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
            N := Length(FSavedSSHProfiles);
            SetLength(FSavedSSHProfiles, N + 1);
            FSavedSSHProfiles[N].ProfileName := Obj.Get('name', 'Perfil');
            FSavedSSHProfiles[N].Host := Obj.Get('host', '');
            FSavedSSHProfiles[N].Port := Obj.Get('port', 22);
            FSavedSSHProfiles[N].Username := Obj.Get('user', 'root');
            FSavedSSHProfiles[N].AuthMethod := Obj.Get('auth', 0);
            FSavedSSHProfiles[N].Password := Obj.Get('password', '');
            FSavedSSHProfiles[N].KeyFile := Obj.Get('key_file', '');
            FSavedSSHProfiles[N].Focus := '';
            FCbSavedSSH.Items.Add(FSavedSSHProfiles[N].ProfileName + ' (' + FSavedSSHProfiles[N].Host + ')');
          end;
        end;
      end;
    finally
      if JData <> nil then JData.Free;
      SL.Free;
    end;
  end;
  FCbSavedSSH.ItemIndex := 0;
end;

procedure TfrmNewProject.BuildStackStep;
var
  PnlLeft, PnlRight, PnlLangTop, PnlSSHTop, PnlTargetsBar: TPanel;
  Split: TSplitter;
  Lbl: TLabel;
  B: TButton;
  Col: TListColumn;
begin
  FStepStackPage := TTabSheet.Create(PageControl1);
  FStepStackPage.PageControl := PageControl1;
  FStepStackPage.Caption := MNoteUI('Linguagens e SSH');

  // Left: Linguagens Usadas + Foco
  PnlLeft := TPanel.Create(Self);
  PnlLeft.Parent := FStepStackPage;
  PnlLeft.Align := alLeft;
  PnlLeft.Width := 340;
  PnlLeft.BevelOuter := bvNone;

  PnlLangTop := TPanel.Create(Self);
  PnlLangTop.Parent := PnlLeft;
  PnlLangTop.Align := alBottom;
  PnlLangTop.Height := 76;
  PnlLangTop.BevelOuter := bvNone;

  FLblSelectedLang := TLabel.Create(Self);
  FLblSelectedLang.Parent := PnlLangTop;
  FLblSelectedLang.Caption := MNoteUI('Foco da linguagem selecionada:');
  FLblSelectedLang.Font.Style := [fsBold];
  FLblSelectedLang.SetBounds(8, 8, 320, 16);

  FCbLangFocus := TComboBox.Create(Self);
  FCbLangFocus.Parent := PnlLangTop;
  FCbLangFocus.Style := csDropDown;
  FCbLangFocus.Items.Add('Desktop');
  FCbLangFocus.Items.Add('Web');
  FCbLangFocus.Items.Add('Mobile');
  FCbLangFocus.Items.Add('Backend / API');
  FCbLangFocus.Items.Add('Daemon / Serviço');
  FCbLangFocus.Items.Add('Banco de Dados');
  FCbLangFocus.Items.Add('IA / Scripts / Automação');
  FCbLangFocus.Items.Add('Documentação / Config');
  FCbLangFocus.SetBounds(8, 30, 320, 24);
  FCbLangFocus.OnChange := @LanguageFocusChange;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := PnlLeft;
  Lbl.Align := alTop;
  Lbl.Height := 24;
  Lbl.Caption := MNoteUI(' Linguagens usadas no projeto (marque e defina o foco):');
  Lbl.Font.Style := [fsBold];

  FClbLanguages := TCheckListBox.Create(Self);
  FClbLanguages.Parent := PnlLeft;
  FClbLanguages.Align := alClient;
  FClbLanguages.OnClick := @LanguageClick;
  FClbLanguages.OnClickCheck := @LanguageCheckChange;

  Split := TSplitter.Create(Self);
  Split.Parent := FStepStackPage;
  Split.Align := alLeft;
  Split.Width := 5;

  // Right: Servidores SSH + Alvos
  PnlRight := TPanel.Create(Self);
  PnlRight.Parent := FStepStackPage;
  PnlRight.Align := alClient;
  PnlRight.BevelOuter := bvNone;

  PnlSSHTop := TPanel.Create(Self);
  PnlSSHTop.Parent := PnlRight;
  PnlSSHTop.Align := alTop;
  PnlSSHTop.Height := 124;
  PnlSSHTop.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self); Lbl.Parent := PnlSSHTop;
  Lbl.Caption := MNoteUI('Servidores SSH do Projeto (perfil ou manual):');
  Lbl.Font.Style := [fsBold]; Lbl.SetBounds(8, 4, 340, 16);

  FCbSavedSSH := TComboBox.Create(Self); FCbSavedSSH.Parent := PnlSSHTop;
  FCbSavedSSH.Style := csDropDownList;
  FCbSavedSSH.SetBounds(8, 24, 240, 24);
  FCbSavedSSH.OnChange := @SavedSSHChange;

  FEdSSHHost := TEdit.Create(Self); FEdSSHHost.Parent := PnlSSHTop;
  FEdSSHHost.TextHint := 'Host / IP'; FEdSSHHost.SetBounds(254, 24, 150, 24);

  FEdSSHPort := TEdit.Create(Self); FEdSSHPort.Parent := PnlSSHTop;
  FEdSSHPort.Text := '22'; FEdSSHPort.SetBounds(410, 24, 46, 24);

  FEdSSHUser := TEdit.Create(Self); FEdSSHUser.Parent := PnlSSHTop;
  FEdSSHUser.Text := 'root'; FEdSSHUser.TextHint := 'Usuário';
  FEdSSHUser.SetBounds(462, 24, 88, 24);

  Lbl := TLabel.Create(Self); Lbl.Parent := PnlSSHTop;
  Lbl.Caption := MNoteUI('Foco / Descrição do Servidor (para a IA):');
  Lbl.SetBounds(8, 56, 280, 16);

  FEdSSHFocus := TEdit.Create(Self); FEdSSHFocus.Parent := PnlSSHTop;
  FEdSSHFocus.TextHint := 'Ex: Servidor produção Web + API + Daemon';
  FEdSSHFocus.SetBounds(8, 74, 340, 24);

  B := TButton.Create(Self); B.Parent := PnlSSHTop;
  B.Caption := MNoteUI('+ Servidor'); B.SetBounds(354, 73, 96, 26);
  B.OnClick := @AddSSHServerClick;

  B := TButton.Create(Self); B.Parent := PnlSSHTop;
  B.Caption := MNoteUI('Remover'); B.SetBounds(456, 73, 86, 26);
  B.OnClick := @RemoveSSHServerClick;

  // Targets panel at bottom
  PnlTargetsBar := TPanel.Create(Self);
  PnlTargetsBar.Parent := PnlRight;
  PnlTargetsBar.Align := alBottom;
  PnlTargetsBar.Height := 196;
  PnlTargetsBar.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self); Lbl.Parent := PnlTargetsBar;
  Lbl.Caption := MNoteUI('Alvos no servidor selecionado (pasta web, serviço daemon, etc.):');
  Lbl.Font.Style := [fsBold]; Lbl.SetBounds(8, 4, 450, 16);

  FEdTargetName := TEdit.Create(Self); FEdTargetName.Parent := PnlTargetsBar;
  FEdTargetName.TextHint := 'Nome do alvo'; FEdTargetName.SetBounds(8, 24, 120, 24);

  FCbTargetType := TComboBox.Create(Self); FCbTargetType.Parent := PnlTargetsBar;
  FCbTargetType.Style := csDropDownList;
  FCbTargetType.Items.Add('Pasta Web');
  FCbTargetType.Items.Add('Serviço / Daemon');
  FCbTargetType.Items.Add('Banco de Dados');
  FCbTargetType.Items.Add('API / Backend');
  FCbTargetType.Items.Add('Outro');
  FCbTargetType.ItemIndex := 0;
  FCbTargetType.SetBounds(134, 24, 125, 24);

  FEdTargetPath := TEdit.Create(Self); FEdTargetPath.Parent := PnlTargetsBar;
  FEdTargetPath.TextHint := '/var/www/html ou systemctl...';
  FEdTargetPath.SetBounds(265, 24, 195, 24);

  FEdTargetFocus := TEdit.Create(Self); FEdTargetFocus.Parent := PnlTargetsBar;
  FEdTargetFocus.TextHint := 'Foco / Descrição do alvo';
  FEdTargetFocus.SetBounds(8, 54, 340, 24);

  B := TButton.Create(Self); B.Parent := PnlTargetsBar;
  B.Caption := MNoteUI('+ Alvo'); B.SetBounds(354, 53, 85, 26);
  B.OnClick := @AddSSHTargetClick;

  B := TButton.Create(Self); B.Parent := PnlTargetsBar;
  B.Caption := MNoteUI('Remover Alvo'); B.SetBounds(445, 53, 105, 26);
  B.OnClick := @RemoveSSHTargetClick;

  FLvSSHTargets := TListView.Create(Self);
  FLvSSHTargets.Parent := PnlTargetsBar;
  FLvSSHTargets.SetBounds(8, 84, 542, 106);
  FLvSSHTargets.Anchors := [akLeft, akTop, akRight, akBottom];
  FLvSSHTargets.ViewStyle := vsReport;
  FLvSSHTargets.RowSelect := True;
  FLvSSHTargets.ReadOnly := True;
  FLvSSHTargets.GridLines := True;
  Col := FLvSSHTargets.Columns.Add; Col.Caption := 'Alvo'; Col.Width := 110;
  Col := FLvSSHTargets.Columns.Add; Col.Caption := 'Tipo'; Col.Width := 110;
  Col := FLvSSHTargets.Columns.Add; Col.Caption := 'Caminho'; Col.Width := 155;
  Col := FLvSSHTargets.Columns.Add; Col.Caption := 'Foco'; Col.Width := 155;

  FLvSSHServers := TListView.Create(Self);
  FLvSSHServers.Parent := PnlRight;
  FLvSSHServers.Align := alClient;
  FLvSSHServers.ViewStyle := vsReport;
  FLvSSHServers.RowSelect := True;
  FLvSSHServers.ReadOnly := True;
  FLvSSHServers.GridLines := True;
  Col := FLvSSHServers.Columns.Add; Col.Caption := 'Servidor'; Col.Width := 160;
  Col := FLvSSHServers.Columns.Add; Col.Caption := 'Porta'; Col.Width := 52;
  Col := FLvSSHServers.Columns.Add; Col.Caption := 'Usuário'; Col.Width := 85;
  Col := FLvSSHServers.Columns.Add; Col.Caption := 'Foco (IA)'; Col.Width := 230;
  FLvSSHServers.OnSelectItem := @SSHServerSelect;

  InitDefaultLanguages;
  LoadSavedSSHProfiles;
end;

procedure TfrmNewProject.BuildExtraDBPanel;
var
  PnlExtraDB, PnlTop: TPanel;
  Lbl: TLabel;
  B: TButton;
  Col: TListColumn;
begin
  PnlExtraDB := TPanel.Create(Self);
  PnlExtraDB.Parent := tsDatabase;
  PnlExtraDB.Align := alRight;
  PnlExtraDB.Width := 370;
  PnlExtraDB.BevelOuter := bvNone;

  PnlTop := TPanel.Create(Self);
  PnlTop.Parent := PnlExtraDB;
  PnlTop.Align := alTop;
  PnlTop.Height := 58;
  PnlTop.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := PnlTop;
  Lbl.Caption := MNoteUI('Bancos de Dados do Projeto (suporta múltiplos):');
  Lbl.Font.Style := [fsBold];
  Lbl.SetBounds(8, 6, 355, 16);

  B := TButton.Create(Self);
  B.Parent := PnlTop;
  B.Caption := MNoteUI('+ Adicionar Banco Atual');
  B.SetBounds(8, 28, 175, 25);
  B.OnClick := @AddExtraDBClick;

  B := TButton.Create(Self);
  B.Parent := PnlTop;
  B.Caption := MNoteUI('Remover Selecionado');
  B.SetBounds(190, 28, 155, 25);
  B.OnClick := @RemoveExtraDBClick;

  FLvExtraDBs := TListView.Create(Self);
  FLvExtraDBs.Parent := PnlExtraDB;
  FLvExtraDBs.Align := alClient;
  FLvExtraDBs.ViewStyle := vsReport;
  FLvExtraDBs.RowSelect := True;
  FLvExtraDBs.ReadOnly := True;
  FLvExtraDBs.GridLines := True;
  Col := FLvExtraDBs.Columns.Add; Col.Caption := 'Tipo'; Col.Width := 90;
  Col := FLvExtraDBs.Columns.Add; Col.Caption := 'Host'; Col.Width := 110;
  Col := FLvExtraDBs.Columns.Add; Col.Caption := 'Banco'; Col.Width := 105;
  Col := FLvExtraDBs.Columns.Add; Col.Caption := 'Usuário'; Col.Width := 75;
end;

procedure TfrmNewProject.SyncLanguagesToUI;
var
  I: Integer;
begin
  if FClbLanguages = nil then Exit;
  FClbLanguages.Items.BeginUpdate;
  try
    FClbLanguages.Items.Clear;
    for I := 0 to High(FWizardLangs) do
    begin
      FClbLanguages.Items.Add(FWizardLangs[I].Name + ' [' + FWizardLangs[I].Focus + ']');
      FClbLanguages.Checked[I] := FWizardLangs[I].Selected;
    end;
  finally
    FClbLanguages.Items.EndUpdate;
  end;
end;

procedure TfrmNewProject.SyncSSHServersToUI;
var
  I: Integer;
  Item: TListItem;
begin
  if FLvSSHServers = nil then Exit;
  FLvSSHServers.Items.BeginUpdate;
  try
    FLvSSHServers.Items.Clear;
    for I := 0 to High(FWizardSSH) do
    begin
      Item := FLvSSHServers.Items.Add;
      Item.Caption := FWizardSSH[I].Host;
      Item.SubItems.Add(IntToStr(FWizardSSH[I].Port));
      Item.SubItems.Add(FWizardSSH[I].Username);
      Item.SubItems.Add(FWizardSSH[I].Focus);
    end;
  finally
    FLvSSHServers.Items.EndUpdate;
  end;
end;

procedure TfrmNewProject.SyncSSHTargetsToUI(AServerIdx: Integer);
var
  I: Integer;
  Item: TListItem;
begin
  if FLvSSHTargets = nil then Exit;
  FLvSSHTargets.Items.BeginUpdate;
  try
    FLvSSHTargets.Items.Clear;
    if (AServerIdx < 0) or (AServerIdx > High(FWizardSSH)) then Exit;
    for I := 0 to High(FWizardSSH[AServerIdx].Targets) do
    begin
      Item := FLvSSHTargets.Items.Add;
      Item.Caption := FWizardSSH[AServerIdx].Targets[I].Name;
      Item.SubItems.Add(FWizardSSH[AServerIdx].Targets[I].TargetType);
      Item.SubItems.Add(FWizardSSH[AServerIdx].Targets[I].Path);
      Item.SubItems.Add(FWizardSSH[AServerIdx].Targets[I].Focus);
    end;
  finally
    FLvSSHTargets.Items.EndUpdate;
  end;
end;

procedure TfrmNewProject.SyncExtraDBsToUI;
var
  I: Integer;
  Item: TListItem;
begin
  if FLvExtraDBs = nil then Exit;
  FLvExtraDBs.Items.BeginUpdate;
  try
    FLvExtraDBs.Items.Clear;
    for I := 0 to High(FWizardDBs) do
    begin
      Item := FLvExtraDBs.Items.Add;
      Item.Caption := FWizardDBs[I].DBTypeName;
      Item.SubItems.Add(FWizardDBs[I].Host);
      Item.SubItems.Add(FWizardDBs[I].Database);
      Item.SubItems.Add(FWizardDBs[I].Username);
    end;
  finally
    FLvExtraDBs.Items.EndUpdate;
  end;
end;

function TfrmNewProject.BuildLanguagesJSON: TJSONArray;
var
  I: Integer;
  Obj: TJSONObject;
begin
  Result := TJSONArray.Create;
  for I := 0 to High(FWizardLangs) do
  begin
    if not FWizardLangs[I].Selected then Continue;
    Obj := TJSONObject.Create;
    Obj.Add('name', FWizardLangs[I].Name);
    Obj.Add('focus', FWizardLangs[I].Focus);
    Result.Add(Obj);
  end;
end;

function TfrmNewProject.BuildSSHServersJSON: TJSONArray;
var
  I, J: Integer;
  SrvObj, TgtObj: TJSONObject;
  TgtArr: TJSONArray;
begin
  Result := TJSONArray.Create;
  for I := 0 to High(FWizardSSH) do
  begin
    SrvObj := TJSONObject.Create;
    SrvObj.Add('profile_name', FWizardSSH[I].ProfileName);
    SrvObj.Add('host', FWizardSSH[I].Host);
    SrvObj.Add('port', FWizardSSH[I].Port);
    SrvObj.Add('user', FWizardSSH[I].Username);
    SrvObj.Add('auth', FWizardSSH[I].AuthMethod);
    SrvObj.Add('key_file', FWizardSSH[I].KeyFile);
    SrvObj.Add('focus', FWizardSSH[I].Focus);
    TgtArr := TJSONArray.Create;
    for J := 0 to High(FWizardSSH[I].Targets) do
    begin
      TgtObj := TJSONObject.Create;
      TgtObj.Add('name', FWizardSSH[I].Targets[J].Name);
      TgtObj.Add('type', FWizardSSH[I].Targets[J].TargetType);
      TgtObj.Add('path', FWizardSSH[I].Targets[J].Path);
      TgtObj.Add('focus', FWizardSSH[I].Targets[J].Focus);
      TgtArr.Add(TgtObj);
    end;
    SrvObj.Add('targets', TgtArr);
    Result.Add(SrvObj);
  end;
end;

function TfrmNewProject.BuildDatabasesJSON: TJSONArray;
var
  I: Integer;
  Obj: TJSONObject;
begin
  Result := TJSONArray.Create;
  if Length(FWizardDBs) = 0 then
  begin
    Obj := TJSONObject.Create;
    Obj.Add('type_index', cbDataBase.ItemIndex);
    Obj.Add('type', cbDataBase.Text);
    Obj.Add('host', Trim(edHostNamePost.Text));
    Obj.Add('schema', Trim(edSchemaPost.Text));
    Obj.Add('database', Trim(edBancoPost.Text));
    Obj.Add('user', Trim(edusuarioPost.Text));
    Result.Add(Obj);
    Exit;
  end;
  for I := 0 to High(FWizardDBs) do
  begin
    Obj := TJSONObject.Create;
    Obj.Add('type_index', FWizardDBs[I].DBTypeIndex);
    Obj.Add('type', FWizardDBs[I].DBTypeName);
    Obj.Add('host', FWizardDBs[I].Host);
    Obj.Add('schema', FWizardDBs[I].Schema);
    Obj.Add('database', FWizardDBs[I].Database);
    Obj.Add('user', FWizardDBs[I].Username);
    Result.Add(Obj);
  end;
end;

function TfrmNewProject.BuildStackSummaryText: string;
var
  SL: TStringList;
  I, J: Integer;
begin
  SL := TStringList.Create;
  try
    SL.Add('Linguagens:');
    for I := 0 to High(FWizardLangs) do
      if FWizardLangs[I].Selected then
        SL.Add('  - ' + FWizardLangs[I].Name + ' (Foco: ' + FWizardLangs[I].Focus + ')');
    if Length(FWizardSSH) > 0 then
    begin
      SL.Add('Servidores SSH:');
      for I := 0 to High(FWizardSSH) do
      begin
        SL.Add(Format('  - %s@%s:%d (%s)',
          [FWizardSSH[I].Username, FWizardSSH[I].Host, FWizardSSH[I].Port, FWizardSSH[I].Focus]));
        for J := 0 to High(FWizardSSH[I].Targets) do
          SL.Add(Format('      * Alvo %s [%s]: %s (%s)',
            [FWizardSSH[I].Targets[J].Name, FWizardSSH[I].Targets[J].TargetType,
             FWizardSSH[I].Targets[J].Path, FWizardSSH[I].Targets[J].Focus]));
      end;
    end;
    Result := SL.Text;
  finally
    SL.Free;
  end;
end;

procedure TfrmNewProject.DetectLanguagesInFolder(const AFolder: string);
  procedure MarkLang(const AName: string);
  var
    K: Integer;
  begin
    for K := 0 to High(FWizardLangs) do
      if SameText(FWizardLangs[K].Name, AName) then
        FWizardLangs[K].Selected := True;
  end;
var
  Files: TStringList;
  I: Integer;
  Ext: string;
begin
  if not DirectoryExists(AFolder) then Exit;
  Files := FindAllFiles(AFolder, '*', True);
  try
    for I := 0 to Files.Count - 1 do
    begin
      if I > 500 then Break;
      Ext := LowerCase(ExtractFileExt(Files[I]));
      if (Ext = '.pas') or (Ext = '.lpi') or (Ext = '.lpr') then MarkLang('Lazarus / Pascal')
      else if (Ext = '.php') or (Ext = '.phtml') then MarkLang('PHP')
      else if Ext = '.c' then MarkLang('C')
      else if (Ext = '.cpp') or (Ext = '.hpp') or (Ext = '.cc') then MarkLang('C++')
      else if Ext = '.cs' then MarkLang('C#')
      else if Ext = '.java' then MarkLang('Java')
      else if (Ext = '.kt') or (Ext = '.kts') then MarkLang('Kotlin')
      else if Ext = '.py' then MarkLang('Python')
      else if (Ext = '.js') or (Ext = '.ts') or (Ext = '.tsx') then MarkLang('JavaScript / TypeScript')
      else if (Ext = '.html') or (Ext = '.htm') then MarkLang('HTML')
      else if (Ext = '.css') or (Ext = '.scss') then MarkLang('CSS')
      else if Ext = '.sql' then MarkLang('SQL')
      else if Ext = '.sh' then MarkLang('Shell / Bash')
      else if (Ext = '.bat') or (Ext = '.cmd') then MarkLang('Batch (.bat/.cmd)')
      else if (Ext = '.json') or (Ext = '.yaml') or (Ext = '.yml') or (Ext = '.xml') then MarkLang('JSON / YAML / XML')
      else if Ext = '.md' then MarkLang('Markdown');
    end;
    SyncLanguagesToUI;
  finally
    Files.Free;
  end;
end;

procedure TfrmNewProject.ProjectModeClick(Sender: TObject);
begin
  if (FRgProjectMode <> nil) and (FRgProjectMode.ItemIndex = 1) then
    TargetDirChange(Sender);
end;

procedure TfrmNewProject.TargetDirChange(Sender: TObject);
var
  DirClean: string;
begin
  if (FRgProjectMode = nil) or (FRgProjectMode.ItemIndex <> 1) then Exit;
  DirClean := ExcludeTrailingPathDelimiter(Trim(deTarget.Text));
  if DirectoryExists(DirClean) then
  begin
    if Trim(edproject.Text) = '' then
      edproject.Text := ExtractFileName(DirClean);
    DetectLanguagesInFolder(DirClean);
  end;
end;

procedure TfrmNewProject.LanguageClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FClbLanguages.ItemIndex;
  if (Idx >= 0) and (Idx <= High(FWizardLangs)) then
  begin
    FLblSelectedLang.Caption := 'Foco (' + FWizardLangs[Idx].Name + '):';
    FCbLangFocus.Text := FWizardLangs[Idx].Focus;
  end;
end;

procedure TfrmNewProject.LanguageCheckChange(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FClbLanguages.ItemIndex;
  if (Idx >= 0) and (Idx <= High(FWizardLangs)) then
    FWizardLangs[Idx].Selected := FClbLanguages.Checked[Idx];
end;

procedure TfrmNewProject.LanguageFocusChange(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FClbLanguages.ItemIndex;
  if (Idx >= 0) and (Idx <= High(FWizardLangs)) then
  begin
    FWizardLangs[Idx].Focus := Trim(FCbLangFocus.Text);
    FClbLanguages.Items[Idx] := FWizardLangs[Idx].Name + ' [' + FWizardLangs[Idx].Focus + ']';
    FClbLanguages.Checked[Idx] := FWizardLangs[Idx].Selected;
  end;
end;

procedure TfrmNewProject.SavedSSHChange(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FCbSavedSSH.ItemIndex - 1;
  if (Idx >= 0) and (Idx <= High(FSavedSSHProfiles)) then
  begin
    FEdSSHHost.Text := FSavedSSHProfiles[Idx].Host;
    FEdSSHPort.Text := IntToStr(FSavedSSHProfiles[Idx].Port);
    FEdSSHUser.Text := FSavedSSHProfiles[Idx].Username;
  end;
end;

procedure TfrmNewProject.AddSSHServerClick(Sender: TObject);
var
  N, ProfIdx: Integer;
begin
  if Trim(FEdSSHHost.Text) = '' then
  begin
    MessageHint('Informe o Host / IP do servidor SSH.');
    Exit;
  end;
  N := Length(FWizardSSH);
  SetLength(FWizardSSH, N + 1);
  ProfIdx := FCbSavedSSH.ItemIndex - 1;
  if (ProfIdx >= 0) and (ProfIdx <= High(FSavedSSHProfiles)) then
  begin
    FWizardSSH[N].ProfileName := FSavedSSHProfiles[ProfIdx].ProfileName;
    FWizardSSH[N].AuthMethod := FSavedSSHProfiles[ProfIdx].AuthMethod;
    FWizardSSH[N].KeyFile := FSavedSSHProfiles[ProfIdx].KeyFile;
  end
  else
  begin
    FWizardSSH[N].ProfileName := Trim(FEdSSHUser.Text) + '@' + Trim(FEdSSHHost.Text);
    FWizardSSH[N].AuthMethod := 0;
    FWizardSSH[N].KeyFile := '';
  end;
  FWizardSSH[N].Host := Trim(FEdSSHHost.Text);
  FWizardSSH[N].Port := StrToIntDef(Trim(FEdSSHPort.Text), 22);
  FWizardSSH[N].Username := Trim(FEdSSHUser.Text);
  FWizardSSH[N].Focus := Trim(FEdSSHFocus.Text);
  SetLength(FWizardSSH[N].Targets, 0);
  SyncSSHServersToUI;
  if FLvSSHServers.Items.Count > 0 then
    FLvSSHServers.ItemIndex := FLvSSHServers.Items.Count - 1;
end;

procedure TfrmNewProject.RemoveSSHServerClick(Sender: TObject);
var
  Idx, I: Integer;
begin
  if FLvSSHServers.Selected = nil then Exit;
  Idx := FLvSSHServers.Selected.Index;
  for I := Idx to High(FWizardSSH) - 1 do
    FWizardSSH[I] := FWizardSSH[I + 1];
  SetLength(FWizardSSH, Length(FWizardSSH) - 1);
  SyncSSHServersToUI;
  SyncSSHTargetsToUI(-1);
end;

procedure TfrmNewProject.SSHServerSelect(Sender: TObject; Item: TListItem;
  Selected: Boolean);
begin
  if Selected and (Item <> nil) then
    SyncSSHTargetsToUI(Item.Index)
  else
    SyncSSHTargetsToUI(-1);
end;

procedure TfrmNewProject.AddSSHTargetClick(Sender: TObject);
var
  SrvIdx, N: Integer;
begin
  if FLvSSHServers.Selected = nil then
  begin
    MessageHint('Selecione um servidor SSH na lista acima antes de adicionar um alvo.');
    Exit;
  end;
  if Trim(FEdTargetName.Text) = '' then
  begin
    MessageHint('Informe o nome do alvo (ex: Web Principal, Daemon API).');
    Exit;
  end;
  SrvIdx := FLvSSHServers.Selected.Index;
  N := Length(FWizardSSH[SrvIdx].Targets);
  SetLength(FWizardSSH[SrvIdx].Targets, N + 1);
  FWizardSSH[SrvIdx].Targets[N].Name := Trim(FEdTargetName.Text);
  FWizardSSH[SrvIdx].Targets[N].TargetType := FCbTargetType.Text;
  FWizardSSH[SrvIdx].Targets[N].Path := Trim(FEdTargetPath.Text);
  FWizardSSH[SrvIdx].Targets[N].Focus := Trim(FEdTargetFocus.Text);
  SyncSSHTargetsToUI(SrvIdx);
end;

procedure TfrmNewProject.RemoveSSHTargetClick(Sender: TObject);
var
  SrvIdx, TgtIdx, I: Integer;
begin
  if (FLvSSHServers.Selected = nil) or (FLvSSHTargets.Selected = nil) then Exit;
  SrvIdx := FLvSSHServers.Selected.Index;
  TgtIdx := FLvSSHTargets.Selected.Index;
  for I := TgtIdx to High(FWizardSSH[SrvIdx].Targets) - 1 do
    FWizardSSH[SrvIdx].Targets[I] := FWizardSSH[SrvIdx].Targets[I + 1];
  SetLength(FWizardSSH[SrvIdx].Targets, Length(FWizardSSH[SrvIdx].Targets) - 1);
  SyncSSHTargetsToUI(SrvIdx);
end;

procedure TfrmNewProject.AddExtraDBClick(Sender: TObject);
var
  N: Integer;
begin
  N := Length(FWizardDBs);
  SetLength(FWizardDBs, N + 1);
  FWizardDBs[N].DBTypeIndex := cbDataBase.ItemIndex;
  FWizardDBs[N].DBTypeName := cbDataBase.Text;
  FWizardDBs[N].Host := Trim(edHostNamePost.Text);
  FWizardDBs[N].Schema := Trim(edSchemaPost.Text);
  FWizardDBs[N].Database := Trim(edBancoPost.Text);
  FWizardDBs[N].Username := Trim(edusuarioPost.Text);
  FWizardDBs[N].Password := edPasswrdPost.Text;
  SyncExtraDBsToUI;
end;

procedure TfrmNewProject.RemoveExtraDBClick(Sender: TObject);
var
  Idx, I: Integer;
begin
  if FLvExtraDBs.Selected = nil then Exit;
  Idx := FLvExtraDBs.Selected.Index;
  for I := Idx to High(FWizardDBs) - 1 do
    FWizardDBs[I] := FWizardDBs[I + 1];
  SetLength(FWizardDBs, Length(FWizardDBs) - 1);
  SyncExtraDBsToUI;
end;

end.
