unit newproject;

{$mode ObjFPC}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  EditBtn, ComCtrls, fpjson, jsonparser, base, funcoes, hint, setmain,
  mnote_ai_service, mnote_visual_identity, mnote_i18n;

type
  TWizardTaskItem = record
    Title: string;
    Description: string;
    Priority: string;
    OwnerRole: string;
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
    FStepPills: array[0..3] of TPanel;
    FStepPillLabels: array[0..3] of TLabel;
    FBtnBack: TButton;
    FBtnNext: TButton;
    FBtnFinish: TButton;
    FBtnCancel: TButton;
    FBtnAISpec: TButton;
    FLblAISpecStatus: TLabel;
    FBtnTestDB: TButton;
    FChkSkipDBValidation: TCheckBox;
    FStepTasksPage: TTabSheet;
    FBtnAITasks: TButton;
    FBtnAddTask: TButton;
    FBtnRemoveTask: TButton;
    FLblAITasksStatus: TLabel;
    FLvTasks: TListView;
    FWizardTasks: array of TWizardTaskItem;
    procedure InitializeWizardUI;
    procedure UpdateWizardStepUI;
    procedure AjustaCamposBanco;
    function ValidateProjectPage(out AError: string): Boolean;
    function ValidateDatabasePage(out AError: string): Boolean;
    function TestDatabaseConnection: Boolean;
    function CreateProjectFiles: Boolean;
    function LegacyDatabasePath: string;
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
  StepNames: array[0..3] of string = (
    '1. Projeto',
    '2. Escopo IA',
    '3. Banco de Dados',
    '4. Atividades'
  );
var
  I, X: Integer;
  SpecToolbar, DBFooterBar, TasksToolbar: TPanel;
  Col: TListColumn;
begin
  if FWizardInitialized then Exit;
  FWizardInitialized := True;

  Caption := MNoteUI('Assistente de Novo Projeto (Wizard + IA)');
  Width := 820;
  Height := 580;
  Constraints.MinWidth := 740;
  Constraints.MinHeight := 520;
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
  FLblWizardStep.SetBounds(16, 34, 620, 18);
  FLblWizardStep.Caption := MNoteUI('Etapa 1 de 4 - Identificação, Proposta e Destino');
  FLblWizardStep.Font.Color := clGrayText;

  X := 16;
  for I := 0 to 3 do
  begin
    FStepPills[I] := TPanel.Create(Self);
    FStepPills[I].Parent := FWizardHeader;
    FStepPills[I].SetBounds(X, 56, 175, 24);
    FStepPills[I].BevelOuter := bvNone;
    FStepPills[I].BorderStyle := bsSingle;

    FStepPillLabels[I] := TLabel.Create(Self);
    FStepPillLabels[I].Parent := FStepPills[I];
    FStepPillLabels[I].Align := alClient;
    FStepPillLabels[I].Alignment := taCenter;
    FStepPillLabels[I].Layout := tlCenter;
    FStepPillLabels[I].Caption := MNoteUI(StepNames[I]);
    FStepPillLabels[I].Font.Style := [fsBold];
    Inc(X, 185);
  end;

  // Wizard Footer
  FWizardFooter := TPanel.Create(Self);
  FWizardFooter.Parent := Self;
  FWizardFooter.Align := alBottom;
  FWizardFooter.Height := 52;
  FWizardFooter.BevelOuter := bvNone;

  FBtnCancel := TButton.Create(Self);
  FBtnCancel.Parent := FWizardFooter;
  FBtnCancel.SetBounds(16, 11, 100, 30);
  FBtnCancel.Caption := MNoteTr('cancel');
  FBtnCancel.OnClick := @WizardCancelClick;

  FBtnBack := TButton.Create(Self);
  FBtnBack.Parent := FWizardFooter;
  FBtnBack.SetBounds(420, 11, 110, 30);
  FBtnBack.Anchors := [akTop, akRight];
  FBtnBack.Caption := MNoteTr('wizard_back');
  FBtnBack.OnClick := @WizardBackClick;

  FBtnNext := TButton.Create(Self);
  FBtnNext.Parent := FWizardFooter;
  FBtnNext.SetBounds(538, 11, 120, 30);
  FBtnNext.Anchors := [akTop, akRight];
  FBtnNext.Caption := MNoteTr('wizard_next');
  FBtnNext.OnClick := @WizardNextClick;

  FBtnFinish := TButton.Create(Self);
  FBtnFinish.Parent := FWizardFooter;
  FBtnFinish.SetBounds(666, 11, 138, 30);
  FBtnFinish.Anchors := [akTop, akRight];
  FBtnFinish.Caption := MNoteTr('wizard_finish');
  FBtnFinish.OnClick := @WizardFinishClick;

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

  // Step 3 (tsDatabase): Test Connection + Skip validation option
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

  // Step 4: Project Management & Activities
  FStepTasksPage := TTabSheet.Create(PageControl1);
  FStepTasksPage.PageControl := PageControl1;
  FStepTasksPage.Caption := MNoteUI('Atividades do Projeto');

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
  StepDescriptions: array[0..3] of string = (
    'Etapa 1 de 4 — Identificação, Proposta e Destino',
    'Etapa 2 de 4 — Especificação & Arquitetura assistida por IA',
    'Etapa 3 de 4 — Configuração de Banco de Dados',
    'Etapa 4 de 4 — Plano de Atividades & Gerenciamento de Projeto'
  );
var
  Idx, I: Integer;
begin
  if not FWizardInitialized then Exit;
  Idx := PageControl1.ActivePageIndex;
  if (Idx < 0) or (Idx > 3) then Idx := 0;

  FLblWizardStep.Caption := MNoteUI(StepDescriptions[Idx]);
  for I := 0 to 3 do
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
  FBtnNext.Visible := Idx < 3;
  FBtnFinish.Visible := Idx = 3;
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
      finally
        DB.Free;
      end;
      Project := TMNoteProjectService.Create;
      try
        Project.NewProject(Trim(edproject.Text), Root);
        Project.Project.Description := edPropose.Text;
        Project.Project.Goal := edPropose.Text;
        Project.Project.Scope := mespec.Text;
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
        if Trim(FSetMain.BancoSQLite) <> '' then
          edBancoPost.Text := FSetMain.BancoSQLite
        else
          edBancoPost.Text := LegacyDatabasePath;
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
        PageControl1.ActivePage := tsDatabase;
        PopulateDefaultDatabaseFields;
        UpdateWizardStepUI;
      end;
    2:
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
    ModalResult := mrOk;
    Close;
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

  if MNoteAI.SendQuestion(Prompt, DevMsg, Response) and (Trim(Response) <> '') then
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
      if Arr.Count > 8 then Exit;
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
    'Com base no projeto "%s", proposta "%s", banco "%s" e especificação:' + LineEnding +
    '%s' + LineEnding + LineEnding +
    'Gere de 5 a 8 atividades práticas para o gerenciamento do projeto em JSON array puro, ' +
    'com objetos contendo: "title", "description", "priority" ("alta"|"normal"|"baixa"), "area".',
    [Trim(edproject.Text), Trim(edPropose.Text), cbDataBase.Text, Trim(mespec.Text)]);
  DevMsg := 'Retorne somente um array JSON válido sem markdown.';

  if MNoteAI.SendQuestion(Prompt, DevMsg, Response) and ParseAITasksJSON(Response) then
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

end.
