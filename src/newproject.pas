unit newproject;

{$mode ObjFPC}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  EditBtn, ComCtrls, fpjson, jsonparser, base, funcoes, hint, setmain,
  mnote_ai_service, mnote_visual_identity;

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
    function EnsureProjectDatabaseInitialized: Boolean;
    function SaveDatabaseSettings(ARequireConnectionTest: Boolean): Boolean;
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
    function WizardTaskCount: Integer;
    function WizardTaskAt(AIndex: Integer): TWizardTaskItem;
  end;

var
  frmNewProject: TfrmNewProject;

implementation

{$R *.lfm}

uses mquery2;

constructor TfrmNewProject.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  InitializeWizardUI;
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

  Caption := 'Assistente de Novo Projeto (Wizard + IA)';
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
  FLblWizardTitle.Caption := 'Novo Projeto Guiado por IA';
  FLblWizardTitle.Font.Size := 13;
  FLblWizardTitle.Font.Style := [fsBold];

  FLblWizardStep := TLabel.Create(Self);
  FLblWizardStep.Parent := FWizardHeader;
  FLblWizardStep.SetBounds(16, 34, 620, 18);
  FLblWizardStep.Caption := 'Etapa 1 de 4 — Identificação e Proposta';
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
    FStepPillLabels[I].Caption := StepNames[I];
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
  FBtnCancel.Caption := 'Cancelar';
  FBtnCancel.OnClick := @WizardCancelClick;

  FBtnBack := TButton.Create(Self);
  FBtnBack.Parent := FWizardFooter;
  FBtnBack.SetBounds(420, 11, 110, 30);
  FBtnBack.Anchors := [akTop, akRight];
  FBtnBack.Caption := '< Voltar';
  FBtnBack.OnClick := @WizardBackClick;

  FBtnNext := TButton.Create(Self);
  FBtnNext.Parent := FWizardFooter;
  FBtnNext.SetBounds(538, 11, 120, 30);
  FBtnNext.Anchors := [akTop, akRight];
  FBtnNext.Caption := 'Avançar >';
  FBtnNext.OnClick := @WizardNextClick;

  FBtnFinish := TButton.Create(Self);
  FBtnFinish.Parent := FWizardFooter;
  FBtnFinish.SetBounds(666, 11, 138, 30);
  FBtnFinish.Anchors := [akTop, akRight];
  FBtnFinish.Caption := 'Criar Projeto';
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
  FBtnAISpec.Caption := 'Gerar Especificação com IA';
  FBtnAISpec.OnClick := @GenerateAISpecClick;

  FLblAISpecStatus := TLabel.Create(Self);
  FLblAISpecStatus.Parent := SpecToolbar;
  FLblAISpecStatus.SetBounds(216, 12, 540, 18);
  FLblAISpecStatus.Caption := 'Use a IA para estruturar escopo, módulos e requisitos a partir da proposta.';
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
  FBtnTestDB.Caption := 'Testar Conexão';
  FBtnTestDB.OnClick := @TestDatabaseClick;

  FChkSkipDBValidation := TCheckBox.Create(Self);
  FChkSkipDBValidation.Parent := DBFooterBar;
  FChkSkipDBValidation.SetBounds(182, 12, 390, 22);
  FChkSkipDBValidation.Caption := 'Permitir concluir sem conexão ativa (configurar banco depois)';
  FChkSkipDBValidation.Checked := True;

  // Step 4: Project Management & Activities
  FStepTasksPage := TTabSheet.Create(PageControl1);
  FStepTasksPage.PageControl := PageControl1;
  FStepTasksPage.Caption := 'Atividades do Projeto';

  TasksToolbar := TPanel.Create(Self);
  TasksToolbar.Parent := FStepTasksPage;
  TasksToolbar.Align := alTop;
  TasksToolbar.Height := 44;
  TasksToolbar.BevelOuter := bvNone;

  FBtnAITasks := TButton.Create(Self);
  FBtnAITasks.Parent := TasksToolbar;
  FBtnAITasks.SetBounds(10, 8, 185, 28);
  FBtnAITasks.Caption := 'Gerar Atividades com IA';
  FBtnAITasks.OnClick := @GenerateAITasksClick;

  FBtnAddTask := TButton.Create(Self);
  FBtnAddTask.Parent := TasksToolbar;
  FBtnAddTask.SetBounds(202, 8, 130, 28);
  FBtnAddTask.Caption := '+ Adicionar Tarefa';
  FBtnAddTask.OnClick := @AddManualTaskClick;

  FBtnRemoveTask := TButton.Create(Self);
  FBtnRemoveTask.Parent := TasksToolbar;
  FBtnRemoveTask.SetBounds(340, 8, 130, 28);
  FBtnRemoveTask.Caption := 'Remover';
  FBtnRemoveTask.OnClick := @RemoveSelectedTaskClick;

  FLblAITasksStatus := TLabel.Create(Self);
  FLblAITasksStatus.Parent := TasksToolbar;
  FLblAITasksStatus.SetBounds(480, 13, 300, 18);
  FLblAITasksStatus.Caption := 'Atividades criadas serão enviadas ao painel Tasks.';
  FLblAITasksStatus.Font.Color := clGrayText;

  FLvTasks := TListView.Create(Self);
  FLvTasks.Parent := FStepTasksPage;
  FLvTasks.Align := alClient;
  FLvTasks.ViewStyle := vsReport;
  FLvTasks.RowSelect := True;
  FLvTasks.ReadOnly := True;
  FLvTasks.GridLines := True;

  Col := FLvTasks.Columns.Add; Col.Caption := '#'; Col.Width := 42;
  Col := FLvTasks.Columns.Add; Col.Caption := 'Atividade / Tarefa'; Col.Width := 220;
  Col := FLvTasks.Columns.Add; Col.Caption := 'Descrição'; Col.Width := 320;
  Col := FLvTasks.Columns.Add; Col.Caption := 'Prioridade'; Col.Width := 85;
  Col := FLvTasks.Columns.Add; Col.Caption := 'Área'; Col.Width := 110;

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

  FLblWizardStep.Caption := StepDescriptions[Idx];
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
  if not DirectoryExists(deTarget.Text) then
  begin
    if not ForceDirectories(deTarget.Text) then
    begin
      AError := 'Não foi possível criar a pasta de destino.';
      Exit(False);
    end;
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

function TfrmNewProject.EnsureProjectDatabaseInitialized: Boolean;
var
  original, destino, biblioteca, basePath, ErrorText: string;
begin
  Result := False;
  if not ValidateProjectPage(ErrorText) then
  begin
    MessageHint(ErrorText);
    Exit;
  end;

  basePath := IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName));

  {$IFDEF WINDOWS}
  original := basePath + 'db\projeto_padrao.db';
  destino := IncludeTrailingPathDelimiter(deTarget.Text) + edproject.Text + '.db';
  if Pos('\src', LowerCase(basePath)) > 0 then
    biblioteca := ExpandFileName(basePath + '..\libs\sqlite\win32\sqlite3.dll')
  else
    biblioteca := basePath + 'libs\sqlite\win32\sqlite3.dll';
  {$ENDIF}

  {$IFDEF LINUX}
  original := basePath + 'db/projeto_padrao.db';
  destino := IncludeTrailingPathDelimiter(deTarget.Text) + edproject.Text + '.db';
  biblioteca := basePath + 'libs/linux64/libsqlite3.so';
  {$ENDIF}

  if not FileExists(original) then
  begin
    MessageHint('Arquivo de base não encontrado: ' + original);
    Exit;
  end;

  try
    CopiarArquivo(original, destino);
  except
    on E: Exception do
    begin
      MessageHint('Falha ao copiar o arquivo: ' + E.Message);
      Exit;
    end;
  end;

  if dmBase = nil then
    dmBase := TdmBase.Create(Self);

  if dmBase.ConectaSQLite(destino, biblioteca) then
  begin
    dmBase.SalvarDadosMaster(edproject.Text, edPropose.Text, destino,
      cbDataBase.ItemIndex);
    FSetMain.Project := destino;
    FSetMain.Defaultfolder := deTarget.Text;
    Result := True;
  end
  else
    MessageHint('Não foi possível conectar ao SQLite.');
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
          edBancoPost.Text := IncludeTrailingPathDelimiter(deTarget.Text) +
            edproject.Text + '.db';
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

function TfrmNewProject.SaveDatabaseSettings(ARequireConnectionTest: Boolean): Boolean;
var
  ErrorText: string;
begin
  Result := False;
  if not ValidateProjectPage(ErrorText) then
  begin
    MessageHint(ErrorText);
    Exit;
  end;

  if ARequireConnectionTest and not ValidateDatabasePage(ErrorText) then
  begin
    MessageHint(ErrorText);
    Exit;
  end;

  if dmBase = nil then
    dmBase := TdmBase.Create(Self);

  if Trim(edHostNamePost.Text) <> '' then dmBase.RegistraParam('HOSTNAME', Trim(edHostNamePost.Text));
  if Trim(edSchemaPost.Text) <> '' then dmBase.RegistraParam('SCHEMA', Trim(edSchemaPost.Text));
  if Trim(edBancoPost.Text) <> '' then dmBase.RegistraParam('DATABASE', Trim(edBancoPost.Text));
  if Trim(edusuarioPost.Text) <> '' then dmBase.RegistraParam('USER', Trim(edusuarioPost.Text));
  if edPasswrdPost.Text <> '' then dmBase.RegistraParam('PASSWORD', edPasswrdPost.Text);
  dmBase.RegistraParam('DEFAULTFOLDER', Trim(deTarget.Text));
  dmBase.RegistraParam('DATABASETYPE', IntToStr(cbDataBase.ItemIndex));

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

  FSetMain.Defaultfolder := Trim(deTarget.Text);
  FSetMain.Project := IncludeTrailingPathDelimiter(deTarget.Text) +
    edproject.Text + '.db';

  if ARequireConnectionTest then
  begin
    if frmmquery2 = nil then
      frmmquery2 := Tfrmmquery2.Create(Self);
    if not frmmquery2.ValidaConexao(cbDataBase.ItemIndex) then
    begin
      MessageHint('Conexão inválida. Verifique os parâmetros do banco.');
      Exit;
    end;
  end;

  FSetMain.SalvaContexto(False);
  Result := True;
end;

procedure TfrmNewProject.Button1Click(Sender: TObject);
begin
  if EnsureProjectDatabaseInitialized then
  begin
    PageControl1.ActivePage := tsSpec;
    UpdateWizardStepUI;
  end;
end;

procedure TfrmNewProject.btProcessClick(Sender: TObject);
begin
  if SaveDatabaseSettings(not ((FChkSkipDBValidation <> nil) and FChkSkipDBValidation.Checked)) then
  begin
    ModalResult := mrOK;
    Close;
  end;
end;

procedure TfrmNewProject.Button2Click(Sender: TObject);
begin
  if Trim(mespec.Text) = '' then
  begin
    MessageHint('Informe a especificação do projeto.');
    Exit;
  end;

  if dmBase = nil then
    dmBase := TdmBase.Create(Self);
  dmBase.RegistraParam('SPEC', mespec.Text);
  PageControl1.ActivePage := tsDatabase;
  PopulateDefaultDatabaseFields;
  UpdateWizardStepUI;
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
        if EnsureProjectDatabaseInitialized then
        begin
          PageControl1.ActivePage := tsSpec;
          UpdateWizardStepUI;
        end;
      end;
    1:
      begin
        if Trim(mespec.Text) = '' then
        begin
          MessageHint('Informe ou gere com IA a especificação do projeto.');
          Exit;
        end;
        if dmBase = nil then
          dmBase := TdmBase.Create(Self);
        dmBase.RegistraParam('SPEC', mespec.Text);
        PageControl1.ActivePage := tsDatabase;
        PopulateDefaultDatabaseFields;
        UpdateWizardStepUI;
      end;
    2:
      begin
        if not ((FChkSkipDBValidation <> nil) and FChkSkipDBValidation.Checked) then
        begin
          if not ValidateDatabasePage(ErrorText) then
          begin
            MessageHint(ErrorText);
            Exit;
          end;
          if frmmquery2 = nil then
            frmmquery2 := Tfrmmquery2.Create(Self);
          if not frmmquery2.ValidaConexao(cbDataBase.ItemIndex) then
          begin
            MessageHint('Conexão inválida. Verifique os parâmetros ou marque a opção para configurar depois.');
            Exit;
          end;
        end;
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
  if SaveDatabaseSettings(RequireConn) then
  begin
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
  FLblAISpecStatus.Caption := 'Consultando IA para gerar especificação...';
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
    FLblAISpecStatus.Caption := 'Especificação gerada com IA. Revise ou edite antes de avançar.';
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
    FLblAISpecStatus.Caption := 'IA indisponível; modelo base preenchido para edição.';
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
      SetLength(FWizardTasks, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        if Arr.Items[I] is TJSONObject then
        begin
          Obj := TJSONObject(Arr.Items[I]);
          FWizardTasks[I].Title := Obj.Get('title', 'Atividade ' + IntToStr(I + 1));
          FWizardTasks[I].Description := Obj.Get('description', '');
          FWizardTasks[I].Priority := Obj.Get('priority', 'normal');
          FWizardTasks[I].OwnerRole := Obj.Get('area', 'Dev');
        end;
      end;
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
  FLblAITasksStatus.Caption := 'Gerando plano de atividades com IA...';
  Application.ProcessMessages;

  Prompt := Format(
    'Com base no projeto "%s", proposta "%s", banco "%s" e especificação:' + LineEnding +
    '%s' + LineEnding + LineEnding +
    'Gere de 5 a 8 atividades práticas para o gerenciamento do projeto em JSON array puro, ' +
    'com objetos contendo: "title", "description", "priority" ("alta"|"normal"|"baixa"), "area".',
    [Trim(edproject.Text), Trim(edPropose.Text), cbDataBase.Text, Trim(mespec.Text)]);
  DevMsg := 'Retorne somente um array JSON válido sem markdown.';

  if MNoteAI.SendQuestion(Prompt, DevMsg, Response) and ParseAITasksJSON(Response) then
    FLblAITasksStatus.Caption := Format('%d atividades geradas com IA.', [Length(FWizardTasks)])
  else
  begin
    PopulateFallbackTasks;
    FLblAITasksStatus.Caption := 'Plano inicial padrão gerado (IA indisponível ou resposta não estruturada).';
  end;
end;

procedure TfrmNewProject.AddManualTaskClick(Sender: TObject);
var
  Title, Desc: string;
  N: Integer;
begin
  Title := '';
  if not InputQuery('Nova Atividade', 'Título da atividade:', Title) then Exit;
  Title := Trim(Title);
  if Title = '' then Exit;
  Desc := '';
  InputQuery('Nova Atividade', 'Descrição:', Desc);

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
  if SaveDatabaseSettings(True) then
    MessageDlg('Banco de Dados', 'Conexão validada com sucesso!', mtInformation, [mbOK], 0);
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
  if frmmquery2 = nil then
    frmmquery2 := Tfrmmquery2.Create(Self);

  Result := frmmquery2.ValidaConexao(cbDataBase.ItemIndex);
end;

end.
