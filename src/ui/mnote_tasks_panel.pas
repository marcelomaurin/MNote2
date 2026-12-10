unit mnote_tasks_panel;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, StrUtils, Forms, Controls, ComCtrls, StdCtrls, ExtCtrls, Dialogs, Menus, Types,
  Graphics, Clipbrd, CheckLst, fpjson, jsonparser, mnote_project_service,
  mnote_ai_plan_contract, mnote_document_export_service, aiproject_core,
  mnote_task_validator;

type
  TMNotePlanRequestEvent = procedure(Sender: TObject; ARevision: Boolean) of object;
  TMNoteTaskLinkEvent = procedure(Sender: TObject; const AValue: string) of object;
  TMNoteTaskExecuteAIEvent = procedure(Sender: TObject; const ATaskID, APrompt: string) of object;
  TMNoteOrchestratorActionEvent = procedure(Sender: TObject; const AAction, AContext: string) of object;

  { TMNoteTasksPanel }

  TMNoteTasksPanel = class(TComponent)
  private
    FService: TMNoteProjectService;
    FPages: TPageControl;
    FTabPopup: TPopupMenu;
    FPagesTargetTab: TTabSheet;

    // Aba 1: Tarefas & EAP
    FTasksTab: TTabSheet;
    FList: TListView;
    FDetails: TMemo;
    FLinks: TListBox;
    FAction: TComboBox;

    // Aba 2: Objetivos & Escopo
    FObjectivesTab: TTabSheet;
    FedProjectName: TEdit;
    FedProjectAuthor: TEdit;
    FedProjectVersion: TEdit;
    FmeProjectGoal: TMemo;
    FmeProjectScope: TMemo;
    FmeProjectConstraints: TMemo;
    FmeProjectDeliverables: TMemo;

    // Aba 3: Requisitos (RF / RNF)
    FRequirementsTab: TTabSheet;
    FlvFunctional: TListView;
    FlvNonFunctional: TListView;

    // Aba 4: Bancos & Conexões
    FDatabaseTab: TTabSheet;
    FcbDBType: TComboBox;
    FedDBHost: TEdit;
    FedDBPort: TEdit;
    FedDBName: TEdit;
    FedDBSchema: TEdit;
    FedDBUser: TEdit;
    FedDBPassword: TEdit;
    FlblDBStatus: TLabel;

    // Aba 5: Web APIs & Acessos Externos
    FAPIsTab: TTabSheet;
    FlvAPIs: TListView;
    FmeAPISpec: TMemo;

    // Aba: Servidores & Alvos de implantação
    FServersTab: TTabSheet;
    FlvServers: TListView;

    // Aba 6: Orquestrador IA
    FOrchestratorTab: TTabSheet;
    FlblOrchestratorStatus: TLabel;
    FmeOrchestratorLog: TMemo;
    FAutoRun: Boolean;
    FAutoRunSteps: Integer;
    FAutoRunStartedQuietly: Boolean;
    FConsecutiveFailures: Integer;
    FRunningTaskID: string;
    // Validação obrigatória
    FValidator: TMNoteTaskValidator;
    FValidating: Boolean;
    FFinalAttempts: Integer;

    // Eventos
    FOnPlanRequested: TMNotePlanRequestEvent;
    FOnOpenFile: TMNoteTaskLinkEvent;
    FOnOpenCommit: TMNoteTaskLinkEvent;
    FOnExecuteTaskAI: TMNoteTaskExecuteAIEvent;
    FOnOrchestratorAction: TMNoteOrchestratorActionEvent;
    FOnNeedProject: TNotifyEvent;
    FOnFileWritten: TMNoteTaskLinkEvent;
    function EnsureProjectOpen: Boolean;

    // Construtores de interface
    procedure BuildTasksTab;
    procedure BuildObjectivesTab;
    procedure BuildRequirementsTab;
    procedure BuildDatabaseTab;
    procedure BuildAPIsTab;
    procedure BuildServersTab;
    procedure BuildOrchestratorTab;

    // Atualização de dados
    procedure RefreshList;
    procedure RefreshObjectives;
    procedure RefreshRequirements;
    procedure RefreshDatabase;
    procedure RefreshAPIs;
    procedure RefreshServers;
    function ServersArray(ACreate: Boolean): TJSONArray;
    function SelectedServerRef(out AServer, ATarget: Integer): Boolean;
    procedure AddServerClick(Sender: TObject);
    procedure AddServerTargetClick(Sender: TObject);
    procedure EditServerClick(Sender: TObject);
    procedure DeleteServerClick(Sender: TObject);
    function ServersPromptText: string;
    procedure RefreshOrchestrator;

    // Handlers de tarefas
    procedure SelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure NewTask(Sender: TObject);
    procedure NewSummary(Sender: TObject);
    procedure NewMilestone(Sender: TObject);
    procedure EditTask(Sender: TObject);
    procedure DeleteTask(Sender: TObject);
    procedure IndentTask(Sender: TObject);
    procedure OutdentTask(Sender: TObject);
    procedure MoveTaskUp(Sender: TObject);
    procedure MoveTaskDown(Sender: TObject);
    procedure ApplyAction(Sender: TObject);
    procedure ExecuteTaskAIClick(Sender: TObject);
    procedure ExportTask(Sender: TObject);
    procedure ExportReport(Sender: TObject);
    procedure GeneratePlan(Sender: TObject);
    procedure RevisePlan(Sender: TObject);
    procedure LinkDoubleClick(Sender: TObject);

    // Handlers de Objetivos
    procedure SaveObjectivesClick(Sender: TObject);
    procedure SuggestObjectivesAIClick(Sender: TObject);

    // Handlers de Requisitos
    procedure AddRFClick(Sender: TObject);
    procedure EditRFClick(Sender: TObject);
    procedure DeleteRFClick(Sender: TObject);
    procedure AddRNFClick(Sender: TObject);
    procedure EditRNFClick(Sender: TObject);
    procedure DeleteRNFClick(Sender: TObject);
    procedure SaveRequirementsClick(Sender: TObject);
    procedure SuggestRequirementsAIClick(Sender: TObject);

    // Handlers de Banco
    procedure DBTypeChange(Sender: TObject);
    procedure TestDBConnectionClick(Sender: TObject);
    procedure SaveDBConnectionClick(Sender: TObject);

    // Handlers de APIs
    procedure AddAPIClick(Sender: TObject);
    procedure EditAPIClick(Sender: TObject);
    procedure DeleteAPIClick(Sender: TObject);
    procedure SaveAPIsClick(Sender: TObject);
    procedure APISelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);

    // Handlers do Orquestrador
    procedure OrchestratorStep1Click(Sender: TObject);
    procedure OrchestratorStep2Click(Sender: TObject);
    procedure OrchestratorStep3Click(Sender: TObject);
    procedure OrchestratorAutoRunClick(Sender: TObject);
    procedure OrchestratorStopClick(Sender: TObject);
    procedure AutoRunAsync(Data: PtrInt);
    procedure RunNextTask;
    function StartTaskExecution(AIndex: Integer): Boolean;
    procedure RegisterTaskFailure(const ATaskID, AReason: string);
    procedure StartValidation(const ATaskID: string; AFinal: Boolean);
    procedure ValidationDone(Sender: TObject);
    procedure HandleValidationFailure(AIndex: Integer; const AOutput: string);
    procedure MarkRevalidationFrom(AIndex: Integer; AExceptIndex: Integer = -1);
    function NextRevalidationIndex: Integer;
    function InsertFixTask(AAfterIndex: Integer; const ATitle, ADescription,
      AFixFor: string; AFiles: TJSONArray; ALevel: Integer;
      const AParentID: string): string;
    procedure ImportTaskNode(ANode: TJSONObject; const AParentID: string;
      ALevel: Integer; var ACount: Integer);
    procedure OrchLog(const AText: string);
    function ProjectRootDir: string;
    function TaskIndexByID(const AID: string): Integer;
    function InFixChain(ATask: TJSONObject): Boolean;
    function LastDescendantIndex(AIndex: Integer): Integer;
    function ParentTaskIndex(AIndex: Integer): Integer;
    function NextTaskID: string;
    function NextExecutableTaskIndex: Integer;
    function EnsureTaskStatus(const AID, ATarget: string): Boolean;
    procedure RollUpParents(AIndex: Integer);
    function ListProjectFilesText(AMax: Integer): string;
    function ProjectSchemaText(ALimit: Integer): string;
    function FileOwnerTaskID(const ARelPath, AExceptTaskID: string): string;
    function FilesOwnedByOtherTasks(const ATaskID: string): string;

    function SelectedTask: TJSONObject;
    function SelectedTaskIndex: Integer;
    function EditTaskDialog(ATask: TJSONObject; ANew: Boolean; const AKind: string = 'code'): Boolean;
    procedure SaveAndRefresh;
    function BuildTaskExecutionPrompt(ATask: TJSONObject): string;
    procedure PagesContextPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure HideSubTabClick(Sender: TObject);
    procedure ShowAllSubTabsClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Initialize(AParent: TWinControl; const AProjectRoot, AProjectName: string);
    procedure OpenProject(const AProjectRoot, AProjectName: string);
    procedure CloseProject;
    procedure Refresh;
    procedure ShowObjectivesTab;
    procedure ShowTasksTab;
    function ReviewAndApplyPlan(const AJSON, AInput: string; ARevision: Boolean; out AError: string): Boolean;
    { Execução de tarefas por IA: aplica o contrato JSON (arquivos + subtarefas). }
    function ApplyTaskExecutionResult(const ATaskID, AResponse: string; out AMessage: string): Boolean;
    procedure TaskExecutionFailed(const ATaskID, AError: string);
    procedure ContinueAutoRun;
    procedure StopAutoRun(const AReason: string);
    { Plano decidido pela IA no chat: cria as tarefas (com subtarefas) na
      ordem indicada. }
    function ImportTaskTree(ATasks: TJSONArray; out ACount: Integer;
      out AError: string): Boolean;
    { Inicia a execução automática sem perguntar (o plano já foi aprovado). }
    procedure StartAutoRunQuiet;
    property Validating: Boolean read FValidating;
    { API usada pelas ações da IA (CreateTask, CreateSubtask, UpdateTask,
      ListTasks). Persistem no .mnoteproj.json e atualizam a lista. }
    function AIHasProject: Boolean;
    function AIListTasks(const AStatus: string; AMax: Integer): TJSONArray;
    function AICreateTask(AParams: TJSONObject; out ATask: TJSONObject;
      out AError: string): Boolean;
    function AIUpdateTask(AParams: TJSONObject; out ATask: TJSONObject;
      out AError: string): Boolean;
    property AutoRunning: Boolean read FAutoRun;

    property Service: TMNoteProjectService read FService;
    property OnPlanRequested: TMNotePlanRequestEvent read FOnPlanRequested write FOnPlanRequested;
    property OnOpenFile: TMNoteTaskLinkEvent read FOnOpenFile write FOnOpenFile;
    property OnOpenCommit: TMNoteTaskLinkEvent read FOnOpenCommit write FOnOpenCommit;
    property OnExecuteTaskAI: TMNoteTaskExecuteAIEvent read FOnExecuteTaskAI write FOnExecuteTaskAI;
    property OnOrchestratorAction: TMNoteOrchestratorActionEvent read FOnOrchestratorAction write FOnOrchestratorAction;
    property OnNeedProject: TNotifyEvent read FOnNeedProject write FOnNeedProject;
    { Disparado com o caminho completo de cada arquivo gravado por uma tarefa. }
    property OnFileWritten: TMNoteTaskLinkEvent read FOnFileWritten write FOnFileWritten;
  end;

implementation

uses
  FileUtil, mquery2, setmain, mnote_ai_service, mnote_ai_types;

procedure AddColumn(AList: TListView; const ACaption: string; AWidth: Integer);
begin
  with AList.Columns.Add do
  begin
    Caption := ACaption;
    Width := AWidth;
  end;
end;

function JSONArrayText(AData: TJSONData): string;
var
  ArrayData: TJSONArray;
  I: Integer;
begin
  Result := '';
  if not (AData is TJSONArray) then Exit;
  ArrayData := TJSONArray(AData);
  for I := 0 to ArrayData.Count - 1 do
  begin
    if Result <> '' then Result := Result + ', ';
    Result := Result + ArrayData.Strings[I];
  end;
end;

function SafeGetArray(AObj: TJSONObject; const AName: string): TJSONArray;
var
  Data: TJSONData;
begin
  Result := nil;
  if AObj = nil then Exit;
  Data := AObj.Find(AName);
  if (Data <> nil) and (Data is TJSONArray) then
    Result := TJSONArray(Data);
end;

function SafeGetObject(AObj: TJSONObject; const AName: string): TJSONObject;
var
  Data: TJSONData;
begin
  Result := nil;
  if AObj = nil then Exit;
  Data := AObj.Find(AName);
  if (Data <> nil) and (Data is TJSONObject) then
    Result := TJSONObject(Data);
end;

function EnsureArray(AObj: TJSONObject; const AName: string): TJSONArray;
var
  Data: TJSONData;
begin
  Result := nil;
  if AObj = nil then Exit;
  Data := AObj.Find(AName);
  if (Data <> nil) and (Data is TJSONArray) then
    Result := TJSONArray(Data)
  else
  begin
    if Data <> nil then AObj.Delete(AName);
    Result := TJSONArray.Create;
    AObj.Add(AName, Result);
  end;
end;

function EnsureObject(AObj: TJSONObject; const AName: string): TJSONObject;
var
  Data: TJSONData;
begin
  Result := nil;
  if AObj = nil then Exit;
  Data := AObj.Find(AName);
  if (Data <> nil) and (Data is TJSONObject) then
    Result := TJSONObject(Data)
  else
  begin
    if Data <> nil then AObj.Delete(AName);
    Result := TJSONObject.Create;
    AObj.Add(AName, Result);
  end;
end;

procedure CalculateWBS(ATasks: TJSONArray);
var
  I, L, K: Integer;
  Counters: array[1..10] of Integer;
  WBSStr: string;
  Task: TJSONObject;
begin
  if ATasks = nil then Exit;
  for K := 1 to 10 do Counters[K] := 0;
  for I := 0 to ATasks.Count - 1 do
  begin
    if not (ATasks.Items[I] is TJSONObject) then Continue;
    Task := ATasks.Objects[I];
    L := Task.Get('level', 1);
    if L < 1 then L := 1;
    if L > 10 then L := 10;
    for K := L + 1 to 10 do Counters[K] := 0;
    Inc(Counters[L]);
    WBSStr := IntToStr(Counters[1]);
    for K := 2 to L do
      WBSStr := WBSStr + '.' + IntToStr(Counters[K]);
    if Task.IndexOfName('wbs') >= 0 then
      Task.Strings['wbs'] := WBSStr
    else
      Task.Add('wbs', WBSStr);
  end;
end;

constructor TMNoteTasksPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FService := TMNoteProjectService.Create;
end;

destructor TMNoteTasksPanel.Destroy;
begin
  if FValidator <> nil then
  begin
    FValidator.OnTerminate := nil;
    FValidator.Cancel;
    FValidator := nil;
  end;
  FService.Free;
  inherited Destroy;
end;

procedure TMNoteTasksPanel.Initialize(AParent: TWinControl; const AProjectRoot, AProjectName: string);
begin
  while AParent.ControlCount > 0 do AParent.Controls[0].Free;

  FPages := TPageControl.Create(Self);
  FPages.Parent := AParent;
  FPages.Align := alClient;

  BuildTasksTab;
  BuildObjectivesTab;
  BuildRequirementsTab;
  BuildDatabaseTab;
  BuildAPIsTab;
  BuildServersTab;
  BuildOrchestratorTab;

  FTabPopup := TPopupMenu.Create(Self);
  with FTabPopup.Items do
  begin
    Add(TMenuItem.Create(FTabPopup));
    Items[0].Caption := 'Hide';
    Items[0].OnClick := @HideSubTabClick;
    Add(TMenuItem.Create(FTabPopup));
    Items[1].Caption := 'Mostrar Todas as Abas';
    Items[1].OnClick := @ShowAllSubTabsClick;
  end;
  FPages.PopupMenu := FTabPopup;
  FPages.OnContextPopup := @PagesContextPopup;

  FPages.ActivePageIndex := 0;

  if DirectoryExists(AProjectRoot) then OpenProject(AProjectRoot, AProjectName)
  else CloseProject;
end;

procedure TMNoteTasksPanel.BuildTasksTab;
var
  Toolbar, DetailsPanel: TPanel;
  Btn: TButton;
  Splitter: TSplitter;
begin
  FTasksTab := TTabSheet.Create(Self);
  FTasksTab.PageControl := FPages;
  FTasksTab.Caption := 'Tarefas (EAP)';

  Toolbar := TPanel.Create(Self);
  Toolbar.Parent := FTasksTab;
  Toolbar.Align := alTop;
  Toolbar.Height := 34;
  Toolbar.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '+ Tarefa'; Btn.Left := 4; Btn.Top := 4; Btn.Width := 60;
  Btn.OnClick := @NewTask;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '+ Resumo'; Btn.Left := 66; Btn.Top := 4; Btn.Width := 64;
  Btn.OnClick := @NewSummary;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '+ Marco'; Btn.Left := 132; Btn.Top := 4; Btn.Width := 56;
  Btn.OnClick := @NewMilestone;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '->'; Btn.Hint := 'Indentar (Subtarefa)'; Btn.ShowHint := True;
  Btn.Left := 190; Btn.Top := 4; Btn.Width := 26; Btn.OnClick := @IndentTask;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '<-'; Btn.Hint := 'Recuar Nível'; Btn.ShowHint := True;
  Btn.Left := 218; Btn.Top := 4; Btn.Width := 26; Btn.OnClick := @OutdentTask;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '^'; Btn.Hint := 'Mover Acima'; Btn.ShowHint := True;
  Btn.Left := 246; Btn.Top := 4; Btn.Width := 24; Btn.OnClick := @MoveTaskUp;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := 'v'; Btn.Hint := 'Mover Abaixo'; Btn.ShowHint := True;
  Btn.Left := 272; Btn.Top := 4; Btn.Width := 24; Btn.OnClick := @MoveTaskDown;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := 'Editar'; Btn.Left := 298; Btn.Top := 4; Btn.Width := 46;
  Btn.OnClick := @EditTask;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := 'Excluir'; Btn.Left := 346; Btn.Top := 4; Btn.Width := 48;
  Btn.OnClick := @DeleteTask;

  FAction := TComboBox.Create(Self);
  FAction.Parent := Toolbar; FAction.Left := 396; FAction.Top := 4; FAction.Width := 86;
  FAction.Style := csDropDownList;
  FAction.Items.AddStrings(['Confirm', 'Reject', 'Start', 'Finish', 'Cancel', 'Block', 'Unblock', 'Reopen', 'Comment', 'Request Revision']);
  FAction.ItemIndex := 0;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := 'Aplicar'; Btn.Left := 484; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @ApplyAction;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '🤖 Implementar IA'; Btn.Left := 536; Btn.Top := 4; Btn.Width := 115;
  Btn.Font.Style := [fsBold];
  Btn.OnClick := @ExecuteTaskAIClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '📋 Plano IA'; Btn.Left := 653; Btn.Top := 4; Btn.Width := 74;
  Btn.OnClick := @GeneratePlan;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := '🔄 Revisar'; Btn.Left := 729; Btn.Top := 4; Btn.Width := 68;
  Btn.OnClick := @RevisePlan;

  Btn := TButton.Create(Self);
  Btn.Parent := Toolbar; Btn.Caption := 'Relatório'; Btn.Left := 799; Btn.Top := 4; Btn.Width := 65;
  Btn.OnClick := @ExportReport;

  FList := TListView.Create(Self);
  FList.Parent := FTasksTab;
  FList.Align := alClient;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.OnSelectItem := @SelectionChanged;
  AddColumn(FList, 'EAP', 55);
  AddColumn(FList, 'ID', 52);
  AddColumn(FList, 'Título', 240);
  AddColumn(FList, 'Tipo', 85);
  AddColumn(FList, 'Status', 90);
  AddColumn(FList, 'Prior.', 60);
  AddColumn(FList, 'Responsável', 90);
  AddColumn(FList, '%', 38);
  AddColumn(FList, 'Horas', 45);

  Splitter := TSplitter.Create(Self);
  Splitter.Parent := FTasksTab;
  Splitter.Align := alBottom;
  Splitter.Height := 4;

  DetailsPanel := TPanel.Create(Self);
  DetailsPanel.Parent := FTasksTab;
  DetailsPanel.Align := alBottom;
  DetailsPanel.Height := 180;
  DetailsPanel.BevelOuter := bvNone;

  FDetails := TMemo.Create(Self);
  FDetails.Parent := DetailsPanel;
  FDetails.Align := alClient;
  FDetails.ReadOnly := True;
  FDetails.WordWrap := True;
  FDetails.ScrollBars := ssAutoVertical;

  { Vínculos (arquivos/commits) embaixo, ocupando a largura toda: lado a lado
    o histórico ficava espremido numa coluna estreita no painel lateral. }
  FLinks := TListBox.Create(Self);
  FLinks.Parent := DetailsPanel;
  FLinks.Align := alBottom;
  FLinks.Height := 60;
  FLinks.OnDblClick := @LinkDoubleClick;
end;

procedure TMNoteTasksPanel.BuildObjectivesTab;
var
  Scroll: TScrollBox;
  TopPnl, BottomPnl: TPanel;
  Lbl: TLabel;
  Btn: TButton;
begin
  FObjectivesTab := TTabSheet.Create(Self);
  FObjectivesTab.PageControl := FPages;
  FObjectivesTab.Caption := 'Objetivo & Escopo';

  Scroll := TScrollBox.Create(Self);
  Scroll.Parent := FObjectivesTab;
  Scroll.Align := alClient;

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := Scroll;
  TopPnl.Align := alTop;
  TopPnl.Height := 60;
  TopPnl.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 10; Lbl.Top := 8; Lbl.Caption := 'Nome do Projeto:';
  FedProjectName := TEdit.Create(Self);
  FedProjectName.Parent := TopPnl; FedProjectName.Left := 10; FedProjectName.Top := 26; FedProjectName.Width := 300;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 320; Lbl.Top := 8; Lbl.Caption := 'Autor:';
  FedProjectAuthor := TEdit.Create(Self);
  FedProjectAuthor.Parent := TopPnl; FedProjectAuthor.Left := 320; FedProjectAuthor.Top := 26; FedProjectAuthor.Width := 180;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 510; Lbl.Top := 8; Lbl.Caption := 'Versão:';
  FedProjectVersion := TEdit.Create(Self);
  FedProjectVersion.Parent := TopPnl; FedProjectVersion.Left := 510; FedProjectVersion.Top := 26; FedProjectVersion.Width := 80;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Scroll; Lbl.Align := alTop; Lbl.BorderSpacing.Around := 6;
  Lbl.Caption := 'Objetivo Geral / Visão Arquitetural:';
  FmeProjectGoal := TMemo.Create(Self);
  FmeProjectGoal.Parent := Scroll; FmeProjectGoal.Align := alTop; FmeProjectGoal.Height := 90;
  FmeProjectGoal.ScrollBars := ssAutoVertical;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Scroll; Lbl.Align := alTop; Lbl.BorderSpacing.Around := 6;
  Lbl.Caption := 'Escopo do Projeto (O que deve ser desenvolvido):';
  FmeProjectScope := TMemo.Create(Self);
  FmeProjectScope.Parent := Scroll; FmeProjectScope.Align := alTop; FmeProjectScope.Height := 90;
  FmeProjectScope.ScrollBars := ssAutoVertical;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Scroll; Lbl.Align := alTop; Lbl.BorderSpacing.Around := 6;
  Lbl.Caption := 'Restrições e Fora de Escopo (O que NÃO fazer):';
  FmeProjectConstraints := TMemo.Create(Self);
  FmeProjectConstraints.Parent := Scroll; FmeProjectConstraints.Align := alTop; FmeProjectConstraints.Height := 70;
  FmeProjectConstraints.ScrollBars := ssAutoVertical;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Scroll; Lbl.Align := alTop; Lbl.BorderSpacing.Around := 6;
  Lbl.Caption := 'Critérios de Sucesso / Entregáveis Esperados:';
  FmeProjectDeliverables := TMemo.Create(Self);
  FmeProjectDeliverables.Parent := Scroll; FmeProjectDeliverables.Align := alTop; FmeProjectDeliverables.Height := 70;
  FmeProjectDeliverables.ScrollBars := ssAutoVertical;

  BottomPnl := TPanel.Create(Self);
  BottomPnl.Parent := FObjectivesTab;
  BottomPnl.Align := alBottom;
  BottomPnl.Height := 40;
  BottomPnl.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomPnl; Btn.Caption := '💾 Salvar Objetivos'; Btn.Left := 10; Btn.Top := 6; Btn.Width := 140;
  Btn.OnClick := @SaveObjectivesClick;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomPnl; Btn.Caption := '🤖 Aprimorar Objetivos com IA'; Btn.Left := 160; Btn.Top := 6; Btn.Width := 190;
  Btn.OnClick := @SuggestObjectivesAIClick;
end;

procedure TMNoteTasksPanel.BuildRequirementsTab;
var
  TopPnl, BottomPnl, PnlRF, PnlRNF: TPanel;
  Lbl: TLabel;
  Btn: TButton;
  Splitter: TSplitter;
begin
  FRequirementsTab := TTabSheet.Create(Self);
  FRequirementsTab.PageControl := FPages;
  FRequirementsTab.Caption := 'Requisitos (RF/RNF)';

  PnlRF := TPanel.Create(Self);
  PnlRF.Parent := FRequirementsTab;
  PnlRF.Align := alTop;
  PnlRF.Height := 240;
  PnlRF.BevelOuter := bvNone;

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := PnlRF; TopPnl.Align := alTop; TopPnl.Height := 32; TopPnl.BevelOuter := bvNone;
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 8; Lbl.Top := 8; Lbl.Caption := 'Requisitos Funcionais (RF):';
  Lbl.Font.Style := [fsBold];

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '+ RF'; Btn.Left := 220; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @AddRFClick;
  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Editar'; Btn.Left := 274; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @EditRFClick;
  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Excluir'; Btn.Left := 328; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @DeleteRFClick;

  FlvFunctional := TListView.Create(Self);
  FlvFunctional.Parent := PnlRF;
  FlvFunctional.Align := alClient;
  FlvFunctional.ViewStyle := vsReport;
  FlvFunctional.ReadOnly := True;
  FlvFunctional.RowSelect := True;
  AddColumn(FlvFunctional, 'ID', 60);
  AddColumn(FlvFunctional, 'Título', 200);
  AddColumn(FlvFunctional, 'Prioridade', 80);
  AddColumn(FlvFunctional, 'Status', 80);
  AddColumn(FlvFunctional, 'Descrição', 300);

  Splitter := TSplitter.Create(Self);
  Splitter.Parent := FRequirementsTab;
  Splitter.Align := alTop;
  Splitter.Height := 4;

  PnlRNF := TPanel.Create(Self);
  PnlRNF.Parent := FRequirementsTab;
  PnlRNF.Align := alClient;
  PnlRNF.BevelOuter := bvNone;

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := PnlRNF; TopPnl.Align := alTop; TopPnl.Height := 32; TopPnl.BevelOuter := bvNone;
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 8; Lbl.Top := 8; Lbl.Caption := 'Requisitos Não-Funcionais (RNF - Performance, Segurança, Stack):';
  Lbl.Font.Style := [fsBold];

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '+ RNF'; Btn.Left := 440; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @AddRNFClick;
  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Editar'; Btn.Left := 494; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @EditRNFClick;
  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Excluir'; Btn.Left := 548; Btn.Top := 4; Btn.Width := 50;
  Btn.OnClick := @DeleteRNFClick;

  FlvNonFunctional := TListView.Create(Self);
  FlvNonFunctional.Parent := PnlRNF;
  FlvNonFunctional.Align := alClient;
  FlvNonFunctional.ViewStyle := vsReport;
  FlvNonFunctional.ReadOnly := True;
  FlvNonFunctional.RowSelect := True;
  AddColumn(FlvNonFunctional, 'ID', 60);
  AddColumn(FlvNonFunctional, 'Categoria', 120);
  AddColumn(FlvNonFunctional, 'Prioridade', 80);
  AddColumn(FlvNonFunctional, 'Descrição', 400);

  BottomPnl := TPanel.Create(Self);
  BottomPnl.Parent := FRequirementsTab;
  BottomPnl.Align := alBottom;
  BottomPnl.Height := 40;
  BottomPnl.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomPnl; Btn.Caption := '💾 Salvar Requisitos'; Btn.Left := 10; Btn.Top := 6; Btn.Width := 140;
  Btn.OnClick := @SaveRequirementsClick;

  Btn := TButton.Create(Self);
  Btn.Parent := BottomPnl; Btn.Caption := '🤖 Sugerir Requisitos com IA'; Btn.Left := 160; Btn.Top := 6; Btn.Width := 190;
  Btn.OnClick := @SuggestRequirementsAIClick;
end;

procedure TMNoteTasksPanel.BuildDatabaseTab;
var
  Lbl: TLabel;
  Btn: TButton;
  TopPnl: TPanel;
begin
  FDatabaseTab := TTabSheet.Create(Self);
  FDatabaseTab.PageControl := FPages;
  FDatabaseTab.Caption := 'Bancos & Conexões';

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := FDatabaseTab;
  TopPnl.Align := alClient;
  TopPnl.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 20; Lbl.Top := 15; Lbl.Caption := 'Tipo de Banco de Dados:';
  FcbDBType := TComboBox.Create(Self);
  FcbDBType.Parent := TopPnl; FcbDBType.Left := 20; FcbDBType.Top := 33; FcbDBType.Width := 200;
  FcbDBType.Style := csDropDownList;
  FcbDBType.Items.AddStrings(['MySQL / MariaDB', 'PostgreSQL', 'SQLite', 'Microsoft SQL Server', 'Oracle Database']);
  FcbDBType.ItemIndex := 1;
  FcbDBType.OnChange := @DBTypeChange;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 20; Lbl.Top := 70; Lbl.Caption := 'Hostname (ou Host:Porta):';
  FedDBHost := TEdit.Create(Self);
  FedDBHost.Parent := TopPnl; FedDBHost.Left := 20; FedDBHost.Top := 88; FedDBHost.Width := 260;
  FedDBHost.Text := '127.0.0.1';

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 290; Lbl.Top := 70; Lbl.Caption := 'Porta:';
  FedDBPort := TEdit.Create(Self);
  FedDBPort.Parent := TopPnl; FedDBPort.Left := 290; FedDBPort.Top := 88; FedDBPort.Width := 80;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 20; Lbl.Top := 125; Lbl.Caption := 'Banco de Dados (Database):';
  FedDBName := TEdit.Create(Self);
  FedDBName.Parent := TopPnl; FedDBName.Left := 20; FedDBName.Top := 143; FedDBName.Width := 260;
  FedDBName.Text := 'meubanco';

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 290; Lbl.Top := 125; Lbl.Caption := 'Schema (Esquema opcional):';
  FedDBSchema := TEdit.Create(Self);
  FedDBSchema.Parent := TopPnl; FedDBSchema.Left := 290; FedDBSchema.Top := 143; FedDBSchema.Width := 160;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 20; Lbl.Top := 180; Lbl.Caption := 'Usuário:';
  FedDBUser := TEdit.Create(Self);
  FedDBUser.Parent := TopPnl; FedDBUser.Left := 20; FedDBUser.Top := 198; FedDBUser.Width := 200;
  FedDBUser.Text := 'postgres';

  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPnl; Lbl.Left := 230; Lbl.Top := 180; Lbl.Caption := 'Senha:';
  FedDBPassword := TEdit.Create(Self);
  FedDBPassword.Parent := TopPnl; FedDBPassword.Left := 230; FedDBPassword.Top := 198; FedDBPassword.Width := 220;
  FedDBPassword.EchoMode := emPassword;
  FedDBPassword.PasswordChar := '*';

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '🔌 Testar Conexão'; Btn.Left := 20; Btn.Top := 245; Btn.Width := 150;
  Btn.OnClick := @TestDBConnectionClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '💾 Salvar Conexão no Projeto'; Btn.Left := 180; Btn.Top := 245; Btn.Width := 190;
  Btn.OnClick := @SaveDBConnectionClick;

  FlblDBStatus := TLabel.Create(Self);
  FlblDBStatus.Parent := TopPnl; FlblDBStatus.Left := 20; FlblDBStatus.Top := 285;
  FlblDBStatus.Caption := 'Status: Não testado.';
  FlblDBStatus.Font.Style := [fsBold];
end;

procedure TMNoteTasksPanel.BuildAPIsTab;
var
  TopPnl, SplitterPnl: TPanel;
  Lbl: TLabel;
  Btn: TButton;
  Splitter: TSplitter;
begin
  FAPIsTab := TTabSheet.Create(Self);
  FAPIsTab.PageControl := FPages;
  FAPIsTab.Caption := 'Web APIs';

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := FAPIsTab; TopPnl.Align := alTop; TopPnl.Height := 34; TopPnl.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '+ Nova API'; Btn.Left := 8; Btn.Top := 4; Btn.Width := 85;
  Btn.OnClick := @AddAPIClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Editar'; Btn.Left := 98; Btn.Top := 4; Btn.Width := 60;
  Btn.OnClick := @EditAPIClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Excluir'; Btn.Left := 162; Btn.Top := 4; Btn.Width := 60;
  Btn.OnClick := @DeleteAPIClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '💾 Salvar APIs'; Btn.Left := 228; Btn.Top := 4; Btn.Width := 95;
  Btn.OnClick := @SaveAPIsClick;

  FlvAPIs := TListView.Create(Self);
  FlvAPIs.Parent := FAPIsTab;
  FlvAPIs.Align := alTop;
  FlvAPIs.Height := 180;
  FlvAPIs.ViewStyle := vsReport;
  FlvAPIs.ReadOnly := True;
  FlvAPIs.RowSelect := True;
  FlvAPIs.OnSelectItem := @APISelectionChanged;
  AddColumn(FlvAPIs, 'ID', 60);
  AddColumn(FlvAPIs, 'Nome', 150);
  AddColumn(FlvAPIs, 'URL Base / Endpoint', 250);
  AddColumn(FlvAPIs, 'Método', 70);
  AddColumn(FlvAPIs, 'Autenticação', 100);

  Splitter := TSplitter.Create(Self);
  Splitter.Parent := FAPIsTab;
  Splitter.Align := alTop;
  Splitter.Height := 4;

  SplitterPnl := TPanel.Create(Self);
  SplitterPnl.Parent := FAPIsTab;
  SplitterPnl.Align := alClient;
  SplitterPnl.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := SplitterPnl; Lbl.Align := alTop; Lbl.BorderSpacing.Around := 4;
  Lbl.Caption := 'Especificação de Contratos, Headers e Payloads JSON:';

  FmeAPISpec := TMemo.Create(Self);
  FmeAPISpec.Parent := SplitterPnl;
  FmeAPISpec.Align := alClient;
  FmeAPISpec.ScrollBars := ssAutoBoth;
end;

procedure TMNoteTasksPanel.BuildOrchestratorTab;
var
  TopPnl: TPanel;
  Btn: TButton;
  Lbl: TLabel;
begin
  FOrchestratorTab := TTabSheet.Create(Self);
  FOrchestratorTab.PageControl := FPages;
  FOrchestratorTab.Caption := 'Orquestrador IA';

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := FOrchestratorTab;
  TopPnl.Align := alTop;
  TopPnl.Height := 96;
  TopPnl.BevelOuter := bvNone;

  FlblOrchestratorStatus := TLabel.Create(Self);
  FlblOrchestratorStatus.Parent := TopPnl; FlblOrchestratorStatus.Left := 10; FlblOrchestratorStatus.Top := 8;
  FlblOrchestratorStatus.Caption := 'Fluxo de Orquestração: Projeto pronto para análise.';
  FlblOrchestratorStatus.Font.Style := [fsBold];

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '1️⃣ Analisar Projeto & Requisitos';
  Btn.Left := 10; Btn.Top := 36; Btn.Width := 200; Btn.OnClick := @OrchestratorStep1Click;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '2️⃣ Planejar Tarefas EAP';
  Btn.Left := 216; Btn.Top := 36; Btn.Width := 160; Btn.OnClick := @OrchestratorStep2Click;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '3️⃣ Executar Próxima Tarefa com IA';
  Btn.Left := 382; Btn.Top := 36; Btn.Width := 220; Btn.OnClick := @OrchestratorStep3Click;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '▶ Executar Todas (automático)';
  Btn.Left := 10; Btn.Top := 62; Btn.Width := 200; Btn.OnClick := @OrchestratorAutoRunClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '■ Parar';
  Btn.Left := 216; Btn.Top := 62; Btn.Width := 100; Btn.OnClick := @OrchestratorStopClick;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := FOrchestratorTab; Lbl.Top := TopPnl.Top + TopPnl.Height + 1;
  Lbl.Align := alTop; Lbl.BorderSpacing.Around := 6;
  Lbl.Caption := 'Log da Orquestração e Orientações da IA:';

  FmeOrchestratorLog := TMemo.Create(Self);
  FmeOrchestratorLog.Parent := FOrchestratorTab;
  FmeOrchestratorLog.Align := alClient;
  FmeOrchestratorLog.ReadOnly := True;
  FmeOrchestratorLog.ScrollBars := ssAutoBoth;
end;

procedure TMNoteTasksPanel.OpenProject(const AProjectRoot, AProjectName: string);
var
  ProjectFile, ProjectDisplayName, LoadError: string;
  Search: TSearchRec;
begin
  ProjectDisplayName := AProjectName;
  if ProjectDisplayName = '' then
    ProjectDisplayName := ExtractFileName(ExcludeTrailingPathDelimiter(AProjectRoot));
  if ProjectDisplayName = '' then ProjectDisplayName := 'MNote2';

  ProjectFile := '';
  if FindFirst(IncludeTrailingPathDelimiter(AProjectRoot) + '*.mnoteproj.json', faAnyFile, Search) = 0 then
  try
    repeat
      if Search.Attr and faDirectory = 0 then
      begin
        ProjectFile := IncludeTrailingPathDelimiter(AProjectRoot) + Search.Name;
        Break;
      end;
    until FindNext(Search) <> 0;
  finally
    FindClose(Search);
  end;

  if ProjectFile = '' then
    ProjectFile := IncludeTrailingPathDelimiter(AProjectRoot) + ProjectDisplayName + '.mnoteproj.json';

  if FileExists(ProjectFile) then
  begin
    if not FService.Load(ProjectFile) then
    begin
      LoadError := FService.LastError;
      CloseProject;
      MessageDlg('Projeto', LoadError, mtError, [mbOK], 0);
    end;
  end
  else
  begin
    FService.NewProject(ProjectDisplayName, AProjectRoot);
    if not FService.SaveAs(ProjectFile) then
      MessageDlg('Projeto', FService.LastError, mtError, [mbOK], 0);
  end;

  Refresh;
end;

procedure TMNoteTasksPanel.CloseProject;
begin
  FService.NewProject('', '');
  Refresh;
end;

procedure TMNoteTasksPanel.Refresh;
begin
  RefreshList;
  RefreshObjectives;
  RefreshRequirements;
  RefreshDatabase;
  RefreshAPIs;
  RefreshServers;
  RefreshOrchestrator;
end;

procedure TMNoteTasksPanel.ShowObjectivesTab;
begin
  if FPages <> nil then FPages.ActivePage := FObjectivesTab;
end;

procedure TMNoteTasksPanel.ShowTasksTab;
begin
  if FPages <> nil then FPages.ActivePage := FTasksTab;
end;

procedure TMNoteTasksPanel.RefreshList;
var
  I: Integer;
  Task: TJSONObject;
  Item: TListItem;
  TasksArray: TJSONArray;
  WBSVal, TitleVal, KindVal, StatusVal, PriorityVal, AssignedVal: string;
  LevelVal, ProgVal, HoursVal: Integer;
  EstObj: TJSONObject;
begin
  TasksArray := FService.Tasks.Tasks;
  CalculateWBS(TasksArray);

  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    if TasksArray <> nil then
      for I := 0 to TasksArray.Count - 1 do
      begin
        if not (TasksArray.Items[I] is TJSONObject) then Continue;
        Task := TasksArray.Objects[I];

        WBSVal := Task.Get('wbs', '');
        LevelVal := Task.Get('level', 1);
        KindVal := Task.Get('kind', 'code');
        TitleVal := Task.Get('title', '');
        if LevelVal > 1 then
          TitleVal := StringOfChar(' ', (LevelVal - 1) * 3) + TitleVal;

        StatusVal := Task.Get('status', 'planned');
        PriorityVal := Task.Get('priority', 'medium');
        AssignedVal := Task.Get('assigned_to', 'Dev');
        ProgVal := Task.Get('progress_percent', 0);

        HoursVal := 1;
        EstObj := SafeGetObject(Task, 'estimated_hours');
        if EstObj <> nil then
          HoursVal := EstObj.Get('mid_level', 1);

        Item := FList.Items.Add;
        Item.Caption := WBSVal;
        Item.SubItems.Add(Task.Get('id', ''));
        Item.SubItems.Add(TitleVal);
        Item.SubItems.Add(KindVal);
        Item.SubItems.Add(StatusVal);
        Item.SubItems.Add(PriorityVal);
        Item.SubItems.Add(AssignedVal);
        Item.SubItems.Add(IntToStr(ProgVal));
        Item.SubItems.Add(IntToStr(HoursVal));
      end;
  finally
    FList.Items.EndUpdate;
  end;
end;

procedure TMNoteTasksPanel.RefreshObjectives;
var
  ProjObj: TJSONObject;
begin
  FedProjectName.Text := FService.Project.Name;
  FmeProjectGoal.Text := FService.Project.Goal;
  FmeProjectScope.Text := FService.Project.Scope;
  FmeProjectConstraints.Text := FService.Project.Constraints;
  FmeProjectDeliverables.Text := FService.Project.ExpectedDeliverables;

  ProjObj := SafeGetObject(FService.Project.ProjectData, 'project');
  if ProjObj <> nil then
  begin
    FedProjectAuthor.Text := ProjObj.Get('author', '');
    FedProjectVersion.Text := ProjObj.Get('revision', '1.0');
  end;
end;

procedure TMNoteTasksPanel.RefreshRequirements;
var
  Agile: TJSONObject;
  FRArray, NFRArray: TJSONArray;
  I: Integer;
  Obj: TJSONObject;
  Item: TListItem;
begin
  FlvFunctional.Items.BeginUpdate;
  try
    FlvFunctional.Items.Clear;
    Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
    if Agile <> nil then
    begin
      FRArray := SafeGetArray(Agile, 'functional_requirements');
      if FRArray <> nil then
        for I := 0 to FRArray.Count - 1 do
          if FRArray.Items[I] is TJSONObject then
          begin
            Obj := FRArray.Objects[I];
            Item := FlvFunctional.Items.Add;
            Item.Caption := Obj.Get('id', '');
            Item.SubItems.Add(Obj.Get('title', ''));
            Item.SubItems.Add(Obj.Get('priority', 'medium'));
            Item.SubItems.Add(Obj.Get('status', 'draft'));
            Item.SubItems.Add(Obj.Get('description', ''));
          end;
    end;
  finally
    FlvFunctional.Items.EndUpdate;
  end;

  FlvNonFunctional.Items.BeginUpdate;
  try
    FlvNonFunctional.Items.Clear;
    if Agile <> nil then
    begin
      NFRArray := SafeGetArray(Agile, 'non_functional_requirements');
      if NFRArray <> nil then
        for I := 0 to NFRArray.Count - 1 do
          if NFRArray.Items[I] is TJSONObject then
          begin
            Obj := NFRArray.Objects[I];
            Item := FlvNonFunctional.Items.Add;
            Item.Caption := Obj.Get('id', '');
            Item.SubItems.Add(Obj.Get('category', 'performance'));
            Item.SubItems.Add(Obj.Get('priority', 'medium'));
            Item.SubItems.Add(Obj.Get('description', ''));
          end;
    end;
  finally
    FlvNonFunctional.Items.EndUpdate;
  end;
end;

procedure TMNoteTasksPanel.RefreshDatabase;
var
  Agile: TJSONObject;
  DBArray: TJSONArray;
  Obj: TJSONObject;
begin
  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  DBArray := SafeGetArray(Agile, 'database_connections');
  if (DBArray <> nil) and (DBArray.Count > 0) and (DBArray.Items[0] is TJSONObject) then
  begin
    Obj := DBArray.Objects[0];
    FcbDBType.ItemIndex := Obj.Get('db_type', 1);
    FedDBHost.Text := Obj.Get('host', '127.0.0.1');
    FedDBPort.Text := Obj.Get('port', '');
    FedDBName.Text := Obj.Get('database', '');
    FedDBSchema.Text := Obj.Get('schema', '');
    FedDBUser.Text := Obj.Get('user', '');
  end;
end;

procedure TMNoteTasksPanel.RefreshAPIs;
var
  Agile: TJSONObject;
  APIArray: TJSONArray;
  I: Integer;
  Obj: TJSONObject;
  Item: TListItem;
begin
  FlvAPIs.Items.BeginUpdate;
  try
    FlvAPIs.Items.Clear;
    Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
    if Agile <> nil then
    begin
      APIArray := SafeGetArray(Agile, 'external_apis');
      if APIArray <> nil then
        for I := 0 to APIArray.Count - 1 do
          if APIArray.Items[I] is TJSONObject then
          begin
            Obj := APIArray.Objects[I];
            Item := FlvAPIs.Items.Add;
            Item.Caption := Obj.Get('id', '');
            Item.SubItems.Add(Obj.Get('name', ''));
            Item.SubItems.Add(Obj.Get('base_url', ''));
            Item.SubItems.Add(Obj.Get('method', 'GET'));
            Item.SubItems.Add(Obj.Get('auth_type', 'Bearer'));
          end;
    end;
  finally
    FlvAPIs.Items.EndUpdate;
  end;
end;

procedure TMNoteTasksPanel.RefreshOrchestrator;
var
  Total, Done, InProg: Integer;
  TasksArray: TJSONArray;
  I: Integer;
  Task: TJSONObject;
  Status: string;
begin
  Total := 0; Done := 0; InProg := 0;
  TasksArray := FService.Tasks.Tasks;
  if TasksArray <> nil then
  begin
    Total := TasksArray.Count;
    for I := 0 to Total - 1 do
      if TasksArray.Items[I] is TJSONObject then
      begin
        Task := TasksArray.Objects[I];
        Status := LowerCase(Task.Get('status', ''));
        if (Status = 'done') or (Status = 'concluida') or (Status = 'completed') then Inc(Done)
        else if (Status = 'in_progress') or (Status = 'review') then Inc(InProg);
      end;
  end;

  FlblOrchestratorStatus.Caption := Format('Projeto: %s | Total Tarefas: %d | Concluídas: %d | Em Andamento: %d',
    [FService.Project.Name, Total, Done, InProg]);

  if FAutoRun then
    FlblOrchestratorStatus.Caption := FlblOrchestratorStatus.Caption + ' | EXECUÇÃO AUTOMÁTICA';
  if FmeOrchestratorLog.Lines.Count > 0 then Exit;
  FmeOrchestratorLog.Lines.Add('=== FLUXO DE ORQUESTRAÇÃO POR IA ===');
  FmeOrchestratorLog.Lines.Add('1. Defina o Objetivo e Escopo na aba Objetivos.');
  FmeOrchestratorLog.Lines.Add('2. Cadastre ou gere os Requisitos Funcionais e Não Funcionais.');
  FmeOrchestratorLog.Lines.Add('3. Configure o Banco de Dados e as Web APIs para que a IA conheça o ecossistema.');
  FmeOrchestratorLog.Lines.Add('4. Gere a EAP e as tarefas usando o botão "Plano IA".');
  FmeOrchestratorLog.Lines.Add('5. Selecione qualquer tarefa e clique em "🤖 Implementar com IA" para gerar o código.');
  FmeOrchestratorLog.Lines.Add('6. Ou use "Executar Todas": tarefas principais viram subtarefas e as subtarefas geram os arquivos.');
  FmeOrchestratorLog.Lines.Add('');
end;

procedure TMNoteTasksPanel.SaveAndRefresh;
var
  SaveDlg: TSaveDialog;
begin
  if FService.FileName = '' then
  begin
    SaveDlg := TSaveDialog.Create(nil);
    try
      SaveDlg.Title := 'Salvar Projeto MNote';
      SaveDlg.Filter := 'Projeto MNote (*.mnoteproj.json)|*.mnoteproj.json|Todos os arquivos (*.*)|*.*';
      SaveDlg.DefaultExt := 'mnoteproj.json';
      if SaveDlg.Execute then
      begin
        if not FService.SaveAs(SaveDlg.FileName) then
          MessageDlg('Projeto', FService.LastError, mtError, [mbOK], 0);
      end;
    finally
      SaveDlg.Free;
    end;
  end
  else
  begin
    if not FService.Save then
      MessageDlg('Tarefas', FService.LastError, mtError, [mbOK], 0);
  end;
  Refresh;
end;

function TMNoteTasksPanel.SelectedTaskIndex: Integer;
begin
  Result := -1;
  if (FList = nil) or (FList.Selected = nil) then Exit;
  Result := FList.Selected.Index;
end;

function TMNoteTasksPanel.SelectedTask: TJSONObject;
var
  Idx: Integer;
begin
  Result := nil;
  Idx := SelectedTaskIndex;
  if (Idx >= 0) and (Idx < FService.Tasks.Tasks.Count) then
    Result := FService.Tasks.Tasks.Objects[Idx];
end;

procedure TMNoteTasksPanel.SelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  Task: TJSONObject;
  History: TJSONArray;
  Entry: TJSONObject;
  Dependencies, Files, Commits: TJSONArray;
  I: Integer;
begin
  if not Selected then Exit;
  Task := SelectedTask;
  if Task = nil then Exit;

  FDetails.Lines.Text := 'EAP: ' + Task.Get('wbs', '') + ' | ID: ' + Task.Get('id', '') +
    ' | Tipo: ' + Task.Get('kind', 'code') + LineEnding +
    'Título: ' + Task.Get('title', '') + LineEnding +
    'Status: ' + Task.Get('status', 'draft') + ' | Prioridade: ' + Task.Get('priority', 'medium') +
    ' | Responsável: ' + Task.Get('assigned_to', 'Dev') + LineEnding +
    '------------------------------------------------------------' + LineEnding +
    'Descrição:' + LineEnding + Task.Get('description', '') + LineEnding + LineEnding +
    'Especificação Arquitetural / Descrição Longa:' + LineEnding + Task.Get('long_description', '') + LineEnding + LineEnding +
    'Critérios de Aceite:' + LineEnding + Task.Get('acceptance_criteria', '') + LineEnding + LineEnding +
    'Dependências: ' + JSONArrayText(Task.Find('dependencies')) + LineEnding +
    'Arquivos Afetados: ' + JSONArrayText(Task.Find('files_affected')) + LineEnding +
    'Commits: ' + JSONArrayText(Task.Find('commits')) + LineEnding + LineEnding +
    'Notas:' + LineEnding + Task.Get('notes', '');

  History := SafeGetArray(FService.Project.ProjectData, 'task_actions');
  if History <> nil then
  begin
    FDetails.Lines.Add(LineEnding + '--- Histórico de Ações ---');
    for I := 0 to History.Count - 1 do
    begin
      if History.Items[I] is TJSONObject then
      begin
        Entry := History.Objects[I];
        if SameText(Entry.Get('task_id', ''), Task.Get('id', '')) then
          FDetails.Lines.Add(Format('%s: %s (%s -> %s) %s',
            [Entry.Get('created_at', ''), Entry.Get('action', ''),
             Entry.Get('previous_status', ''), Entry.Get('new_status', ''),
             Entry.Get('comment', '')]));
      end;
    end;
  end;

  FLinks.Items.Clear;
  Dependencies := SafeGetArray(Task, 'dependencies');
  if Dependencies <> nil then
    for I := 0 to Dependencies.Count - 1 do
      FLinks.Items.Add('DEPENDÊNCIA: ' + Dependencies.Strings[I]);
  Files := SafeGetArray(Task, 'files_affected');
  if Files <> nil then
    for I := 0 to Files.Count - 1 do
      FLinks.Items.Add('ARQUIVO: ' + Files.Strings[I]);
  Commits := SafeGetArray(Task, 'commits');
  if Commits <> nil then
    for I := 0 to Commits.Count - 1 do
      FLinks.Items.Add('COMMIT: ' + Commits.Strings[I]);
end;

function TMNoteTasksPanel.EditTaskDialog(ATask: TJSONObject; ANew: Boolean; const AKind: string = 'code'): Boolean;
var
  Dialog: TForm;
  TitleEdit, HoursEdit, AssignedEdit, FilesEdit, CriteriaEdit: TEdit;
  DescriptionEdit, LongEdit: TMemo;
  KindCombo, PriorityCombo, StatusCombo: TComboBox;
  OkButton, CancelButton: TButton;
  Lbl: TLabel;
  ID, SelectedKind: string;
begin
  Dialog := TForm.Create(nil);
  try
    Dialog.Caption := IfThen(ANew, 'Nova Tarefa do Projeto', 'Editar Tarefa');
    Dialog.Position := poScreenCenter;
    Dialog.Width := 560; Dialog.Height := 540;

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(12, 10, 80, 18); Lbl.Caption := 'Tipo:';
    KindCombo := TComboBox.Create(Dialog); KindCombo.Parent := Dialog; KindCombo.SetBounds(12, 28, 140, 24);
    KindCombo.Style := csDropDownList;
    KindCombo.Items.AddStrings(['code', 'summary', 'milestone', 'database', 'api', 'test', 'general']);
    KindCombo.ItemIndex := KindCombo.Items.IndexOf(AKind);
    if KindCombo.ItemIndex < 0 then KindCombo.ItemIndex := 0;

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(160, 10, 100, 18); Lbl.Caption := 'Prioridade:';
    PriorityCombo := TComboBox.Create(Dialog); PriorityCombo.Parent := Dialog; PriorityCombo.SetBounds(160, 28, 110, 24);
    PriorityCombo.Style := csDropDownList;
    PriorityCombo.Items.AddStrings(['high', 'medium', 'low']);
    PriorityCombo.ItemIndex := 1;

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(280, 10, 100, 18); Lbl.Caption := 'Status:';
    StatusCombo := TComboBox.Create(Dialog); StatusCombo.Parent := Dialog; StatusCombo.SetBounds(280, 28, 120, 24);
    StatusCombo.Style := csDropDownList;
    StatusCombo.Items.AddStrings(['suggested', 'planned', 'in_progress', 'review', 'done', 'blocked']);
    StatusCombo.ItemIndex := 1;

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(410, 10, 80, 18); Lbl.Caption := 'Horas:';
    HoursEdit := TEdit.Create(Dialog); HoursEdit.Parent := Dialog; HoursEdit.SetBounds(410, 28, 120, 24);
    HoursEdit.Text := '2';

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(12, 60, 100, 18); Lbl.Caption := 'Título:';
    TitleEdit := TEdit.Create(Dialog); TitleEdit.Parent := Dialog; TitleEdit.SetBounds(12, 78, 520, 24);

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(12, 110, 100, 18); Lbl.Caption := 'Responsável:';
    AssignedEdit := TEdit.Create(Dialog); AssignedEdit.Parent := Dialog; AssignedEdit.SetBounds(12, 128, 250, 24);
    AssignedEdit.Text := 'Dev';

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(270, 110, 150, 18); Lbl.Caption := 'Arquivos Afetados:';
    FilesEdit := TEdit.Create(Dialog); FilesEdit.Parent := Dialog; FilesEdit.SetBounds(270, 128, 262, 24);

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(12, 160, 150, 18); Lbl.Caption := 'Critérios de Aceite:';
    CriteriaEdit := TEdit.Create(Dialog); CriteriaEdit.Parent := Dialog; CriteriaEdit.SetBounds(12, 178, 520, 24);

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(12, 210, 100, 18); Lbl.Caption := 'Descrição:';
    DescriptionEdit := TMemo.Create(Dialog); DescriptionEdit.Parent := Dialog; DescriptionEdit.SetBounds(12, 228, 520, 80);

    Lbl := TLabel.Create(Dialog); Lbl.Parent := Dialog; Lbl.SetBounds(12, 316, 200, 18); Lbl.Caption := 'Especificação / Detalhes Arquiteturais:';
    LongEdit := TMemo.Create(Dialog); LongEdit.Parent := Dialog; LongEdit.SetBounds(12, 334, 520, 110);

    if ATask <> nil then
    begin
      TitleEdit.Text := ATask.Get('title', '');
      DescriptionEdit.Text := ATask.Get('description', '');
      LongEdit.Text := ATask.Get('long_description', '');
      CriteriaEdit.Text := ATask.Get('acceptance_criteria', '');
      AssignedEdit.Text := ATask.Get('assigned_to', 'Dev');
      SelectedKind := ATask.Get('kind', 'code');
      KindCombo.ItemIndex := KindCombo.Items.IndexOf(SelectedKind);
      PriorityCombo.ItemIndex := PriorityCombo.Items.IndexOf(ATask.Get('priority', 'medium'));
      StatusCombo.ItemIndex := StatusCombo.Items.IndexOf(ATask.Get('status', 'planned'));
      if SafeGetObject(ATask, 'estimated_hours') <> nil then
        HoursEdit.Text := IntToStr(SafeGetObject(ATask, 'estimated_hours').Get('mid_level', 1));
      FilesEdit.Text := JSONArrayText(ATask.Find('files_affected'));
    end;

    OkButton := TButton.Create(Dialog); OkButton.Parent := Dialog; OkButton.Caption := 'Salvar';
    OkButton.ModalResult := mrOk; OkButton.SetBounds(350, 460, 85, 30);

    CancelButton := TButton.Create(Dialog); CancelButton.Parent := Dialog; CancelButton.Caption := 'Cancelar';
    CancelButton.ModalResult := mrCancel; CancelButton.SetBounds(447, 460, 85, 30);

    Result := Dialog.ShowModal = mrOk;
    if not Result then Exit;
    if Trim(TitleEdit.Text) = '' then Exit(False);

    if ANew then
    begin
      ID := FService.Tasks.AddTask(TitleEdit.Text, DescriptionEdit.Text,
        PriorityCombo.Text, 'DEV', AssignedEdit.Text, StrToIntDef(HoursEdit.Text, 1));
      ATask := FService.Tasks.GetTaskByID(ID);
      if ATask <> nil then
      begin
        if ATask.IndexOfName('kind') >= 0 then ATask.Strings['kind'] := KindCombo.Text
        else ATask.Add('kind', KindCombo.Text);
        if ATask.IndexOfName('level') < 0 then ATask.Add('level', 1);
      end;
    end;

    if ATask <> nil then
    begin
      FService.Tasks.UpdateTask(ATask.Get('id', ''), TitleEdit.Text,
        DescriptionEdit.Text, LongEdit.Text, PriorityCombo.Text,
        AssignedEdit.Text, StrToIntDef(HoursEdit.Text, 1));

      if ATask.IndexOfName('kind') >= 0 then ATask.Strings['kind'] := KindCombo.Text
      else ATask.Add('kind', KindCombo.Text);

      if ATask.IndexOfName('status') >= 0 then ATask.Strings['status'] := StatusCombo.Text
      else ATask.Add('status', StatusCombo.Text);

      if ATask.IndexOfName('acceptance_criteria') >= 0 then ATask.Strings['acceptance_criteria'] := CriteriaEdit.Text
      else ATask.Add('acceptance_criteria', CriteriaEdit.Text);
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TMNoteTasksPanel.PagesContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
var
  Idx: Integer;
begin
  Idx := FPages.IndexOfPageAt(MousePos.X, MousePos.Y);
  if (Idx >= 0) and (Idx < FPages.PageCount) then
    FPagesTargetTab := FPages.Pages[Idx]
  else
    FPagesTargetTab := FPages.ActivePage;
  Handled := False;
end;

procedure TMNoteTasksPanel.HideSubTabClick(Sender: TObject);
var
  I: Integer;
begin
  if FPagesTargetTab = nil then
    Exit;
  FPagesTargetTab.TabVisible := False;
  for I := 0 to FPages.PageCount - 1 do
    if FPages.Pages[I].TabVisible then
    begin
      FPages.ActivePage := FPages.Pages[I];
      Break;
    end;
end;

procedure TMNoteTasksPanel.ShowAllSubTabsClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to FPages.PageCount - 1 do
    FPages.Pages[I].TabVisible := True;
end;

function TMNoteTasksPanel.EnsureProjectOpen: Boolean;
begin
  Result := (FService <> nil) and (Trim(FService.FileName) <> '');
  if (not Result) and Assigned(FOnNeedProject) then
  begin
    FOnNeedProject(Self);
    Result := (FService <> nil) and (Trim(FService.FileName) <> '');
  end;
end;

procedure TMNoteTasksPanel.NewTask(Sender: TObject);
begin
  if not EnsureProjectOpen then Exit;
  if EditTaskDialog(nil, True, 'code') then SaveAndRefresh;
end;

procedure TMNoteTasksPanel.NewSummary(Sender: TObject);
begin
  if not EnsureProjectOpen then Exit;
  if EditTaskDialog(nil, True, 'summary') then SaveAndRefresh;
end;

procedure TMNoteTasksPanel.NewMilestone(Sender: TObject);
begin
  if not EnsureProjectOpen then Exit;
  if EditTaskDialog(nil, True, 'milestone') then SaveAndRefresh;
end;

procedure TMNoteTasksPanel.EditTask(Sender: TObject);
var
  Task: TJSONObject;
begin
  Task := SelectedTask;
  if (Task <> nil) and EditTaskDialog(Task, False, Task.Get('kind', 'code')) then SaveAndRefresh;
end;

procedure TMNoteTasksPanel.DeleteTask(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := SelectedTaskIndex;
  if Idx < 0 then Exit;
  if MessageDlg('Tarefas', 'Deseja excluir a tarefa selecionada?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FService.Tasks.Tasks.Delete(Idx);
    SaveAndRefresh;
  end;
end;

procedure TMNoteTasksPanel.IndentTask(Sender: TObject);
var
  Idx, L, MaxL: Integer;
  Task, PrevTask: TJSONObject;
begin
  Idx := SelectedTaskIndex;
  if Idx <= 0 then Exit;
  Task := FService.Tasks.Tasks.Objects[Idx];
  PrevTask := FService.Tasks.Tasks.Objects[Idx - 1];
  L := Task.Get('level', 1);
  MaxL := PrevTask.Get('level', 1) + 1;
  if L < MaxL then
  begin
    if Task.IndexOfName('level') >= 0 then Task.Integers['level'] := L + 1
    else Task.Add('level', L + 1);
    SaveAndRefresh;
    if (FList <> nil) and (Idx < FList.Items.Count) then
      FList.Items[Idx].Selected := True;
  end;
end;

procedure TMNoteTasksPanel.OutdentTask(Sender: TObject);
var
  Idx, L: Integer;
  Task: TJSONObject;
begin
  Idx := SelectedTaskIndex;
  if Idx < 0 then Exit;
  Task := FService.Tasks.Tasks.Objects[Idx];
  L := Task.Get('level', 1);
  if L > 1 then
  begin
    if Task.IndexOfName('level') >= 0 then Task.Integers['level'] := L - 1
    else Task.Add('level', L - 1);
    SaveAndRefresh;
    if (FList <> nil) and (Idx < FList.Items.Count) then
      FList.Items[Idx].Selected := True;
  end;
end;

procedure TMNoteTasksPanel.MoveTaskUp(Sender: TObject);
var
  Idx: Integer;
  Tasks: TJSONArray;
  Item: TJSONData;
begin
  Idx := SelectedTaskIndex;
  if Idx <= 0 then Exit;
  Tasks := FService.Tasks.Tasks;
  Item := Tasks.Items[Idx];
  Tasks.Extract(Idx);
  Tasks.Insert(Idx - 1, Item);
  SaveAndRefresh;
  if (FList <> nil) and (Idx - 1 < FList.Items.Count) then
    FList.Items[Idx - 1].Selected := True;
end;

procedure TMNoteTasksPanel.MoveTaskDown(Sender: TObject);
var
  Idx: Integer;
  Tasks: TJSONArray;
  Item: TJSONData;
begin
  Idx := SelectedTaskIndex;
  Tasks := FService.Tasks.Tasks;
  if (Idx < 0) or (Idx >= Tasks.Count - 1) then Exit;
  Item := Tasks.Items[Idx];
  Tasks.Extract(Idx);
  Tasks.Insert(Idx + 1, Item);
  SaveAndRefresh;
  if (FList <> nil) and (Idx + 1 < FList.Items.Count) then
    FList.Items[Idx + 1].Selected := True;
end;

procedure TMNoteTasksPanel.ApplyAction(Sender: TObject);
var
  Task: TJSONObject;
  Comment, Head, Reason: string;
  Action: TAIProjectTaskAction;
begin
  Task := SelectedTask;
  if Task = nil then Exit;
  Comment := '';
  if FAction.ItemIndex in [8, 9] then
    if not InputQuery('Ação de tarefa', 'Comentário:', Comment) then Exit;
  Head := '';
  Action := TAIProjectTaskAction(FAction.ItemIndex);
  if Action = taFinishTask then
  begin
    if FService.CurrentGitHead(Head, Reason) then
    begin
      if MessageDlg('Tarefas', 'Vincular o commit HEAD ' + Copy(Head, 1, 12) +
        ' à tarefa concluída?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Head := '';
    end;
  end;
  if not FService.ApplyTaskAction(Task.Get('id', ''), 'MNote2', Action, Comment, Head) then
    MessageDlg('Tarefas', FService.LastError, mtWarning, [mbOK], 0)
  else SaveAndRefresh;
end;

procedure TMNoteTasksPanel.ExecuteTaskAIClick(Sender: TObject);
var
  Task: TJSONObject;
  Prompt: string;
begin
  Task := SelectedTask;
  if Task = nil then
  begin
    MessageDlg('Tarefas', 'Selecione uma tarefa para implementar com IA.', mtInformation, [mbOK], 0);
    Exit;
  end;

  if FAutoRun then
  begin
    MessageDlg('Tarefas', 'A execução automática está em andamento.', mtInformation, [mbOK], 0);
    Exit;
  end;
  Prompt := Task.Get('id', '');
  StartTaskExecution(TaskIndexByID(Prompt));
end;

procedure TMNoteTasksPanel.GeneratePlan(Sender: TObject);
begin
  if Assigned(FOnPlanRequested) then FOnPlanRequested(Self, False);
end;

procedure TMNoteTasksPanel.RevisePlan(Sender: TObject);
begin
  if Assigned(FOnPlanRequested) then FOnPlanRequested(Self, True);
end;

procedure TMNoteTasksPanel.LinkDoubleClick(Sender: TObject);
var
  Value: string;
  I: Integer;
begin
  if FLinks.ItemIndex < 0 then Exit;
  Value := FLinks.Items[FLinks.ItemIndex];
  I := Pos(': ', Value);
  if I = 0 then Exit;
  if Pos('DEPENDÊNCIA:', Value) = 1 then
  begin
    Value := Copy(Value, I + 2, MaxInt);
    for I := 0 to FList.Items.Count - 1 do
      if SameText(FList.Items[I].SubItems[0], Value) then
      begin FList.Items[I].Selected := True; FList.Items[I].MakeVisible(False); Exit; end;
  end
  else if Pos('ARQUIVO:', Value) = 1 then
  begin
    Value := Copy(Value, I + 2, MaxInt);
    if Assigned(FOnOpenFile) then FOnOpenFile(Self, Value);
  end
  else if Pos('COMMIT:', Value) = 1 then
  begin
    Value := Copy(Value, I + 2, MaxInt);
    if Assigned(FOnOpenCommit) then FOnOpenCommit(Self, Value);
  end;
end;

function TMNoteTasksPanel.ReviewAndApplyPlan(const AJSON, AInput: string;
  ARevision: Boolean; out AError: string): Boolean;
var
  Plan: TJSONObject;
  Tasks: TJSONArray;
  Dialog: TForm;
  Checklist: TCheckListBox;
  Preview: TMemo;
  Info: TLabel;
  OkButton, CancelButton: TButton;
  SelectedIDs: TStringList;
  I: Integer;
  RevisionTitle: string;
begin
  Result := False;
  AError := '';
  Plan := nil;
  if not TMNoteAIPlanContract.ParsePlan(AJSON, Plan, AError) then Exit;
  Dialog := TForm.Create(nil);
  SelectedIDs := TStringList.Create;
  try
    Dialog.Caption := IfThen(ARevision, 'Revisar plano proposto pela IA', 'Revisar plano proposto pela IA');
    Dialog.Position := poScreenCenter;
    Dialog.Width := 820; Dialog.Height := 580;
    Info := TLabel.Create(Dialog); Info.Parent := Dialog; Info.SetBounds(12, 10, 780, 20);
    Info.Caption := 'Marque as tarefas que serão persistidas. Nada é salvo antes desta confirmação.';
    Checklist := TCheckListBox.Create(Dialog); Checklist.Parent := Dialog; Checklist.SetBounds(12, 34, 350, 475);
    Tasks := SafeGetArray(Plan, 'tasks');
    if Tasks <> nil then
      for I := 0 to Tasks.Count - 1 do
      begin
        Checklist.Items.Add(Tasks.Objects[I].Strings['id'] + ' — ' + Tasks.Objects[I].Strings['title']);
        Checklist.Checked[I] := True;
      end;
    Preview := TMemo.Create(Dialog); Preview.Parent := Dialog; Preview.SetBounds(370, 34, 425, 475);
    Preview.ReadOnly := True; Preview.ScrollBars := ssAutoBoth;
    Preview.Lines.Text := Plan.FormatJSON;

    OkButton := TButton.Create(Dialog); OkButton.Parent := Dialog; OkButton.Caption := 'Confirmar e salvar';
    OkButton.ModalResult := mrOk; OkButton.SetBounds(630, 518, 110, 28);
    CancelButton := TButton.Create(Dialog); CancelButton.Parent := Dialog; CancelButton.Caption := 'Cancelar';
    CancelButton.ModalResult := mrCancel; CancelButton.SetBounds(744, 518, 70, 28);

    if Dialog.ShowModal <> mrOk then
    begin AError := 'Plano cancelado pelo usuário; nenhuma tarefa foi alterada.'; Exit; end;

    SelectedIDs.CaseSensitive := False;
    for I := 0 to Checklist.Count - 1 do
      if Checklist.Checked[I] then SelectedIDs.Add(Tasks.Objects[I].Strings['id']);
    RevisionTitle := IfThen(ARevision, 'Revisão de plano por IA', 'Plano inicial por IA');
    if not TMNoteAIPlanContract.ApplyPlan(FService.Project, Plan, SelectedIDs, AInput, RevisionTitle, AError) then Exit;
    if not FService.Save then
    begin AError := FService.LastError; Exit; end;
    Refresh;
    Result := True;
  finally
    SelectedIDs.Free;
    Dialog.Free;
    Plan.Free;
  end;
end;

procedure TMNoteTasksPanel.ExportTask(Sender: TObject);
var
  Task: TJSONObject;
  FileName, Markdown, Root: string;
begin
  Task := SelectedTask;
  if Task = nil then Exit;
  Root := ExtractFileDir(FService.FileName);
  if FService.ExportTaskMarkdown(Task.Get('id', ''),
    IncludeTrailingPathDelimiter(Root) + 'tasks', FileName, Markdown) then
  begin
    Clipboard.AsText := Markdown;
    MessageDlg('Tarefas', 'Contrato salvo em ' + FileName + ' e copiado para a área de transferência.', mtInformation, [mbOK], 0);
  end
  else MessageDlg('Tarefas', FService.LastError, mtWarning, [mbOK], 0);
end;

procedure TMNoteTasksPanel.ExportReport(Sender: TObject);
var
  Dialog: TSaveDialog;
  Exporter: TMNoteDocumentExportService;
  DocumentFormat: TMNoteDocumentFormat;
  Content: string;
begin
  Dialog := TSaveDialog.Create(nil);
  Exporter := TMNoteDocumentExportService.Create;
  try
    Dialog.Title := 'Exportar análise, plano e tarefas';
    Dialog.Filter := 'Texto (*.txt)|*.txt|PDF (*.pdf)|*.pdf';
    Dialog.DefaultExt := 'txt';
    if not Dialog.Execute then Exit;
    if Dialog.FilterIndex = 2 then DocumentFormat := mdfPDF
    else DocumentFormat := mdfText;
    Content := FService.Project.ProjectData.FormatJSON;
    if not Exporter.ExportDocument('Plano e tarefas do projeto', Content, Dialog.FileName, DocumentFormat) then
      MessageDlg('Relatório', Exporter.LastError, mtError, [mbOK], 0)
    else
      MessageDlg('Relatório', 'Documento criado em:' + LineEnding + Dialog.FileName, mtInformation, [mbOK], 0);
  finally
    Exporter.Free;
    Dialog.Free;
  end;
end;

procedure TMNoteTasksPanel.SaveObjectivesClick(Sender: TObject);
var
  ProjObj: TJSONObject;
begin
  FService.Project.Name := Trim(FedProjectName.Text);
  FService.Project.Goal := FmeProjectGoal.Text;
  FService.Project.Scope := FmeProjectScope.Text;
  FService.Project.Constraints := FmeProjectConstraints.Text;
  FService.Project.ExpectedDeliverables := FmeProjectDeliverables.Text;

  ProjObj := EnsureObject(FService.Project.ProjectData, 'project');
  if ProjObj <> nil then
  begin
    if ProjObj.IndexOfName('author') >= 0 then ProjObj.Strings['author'] := Trim(FedProjectAuthor.Text)
    else ProjObj.Add('author', Trim(FedProjectAuthor.Text));

    if ProjObj.IndexOfName('revision') >= 0 then ProjObj.Strings['revision'] := Trim(FedProjectVersion.Text)
    else ProjObj.Add('revision', Trim(FedProjectVersion.Text));
  end;

  SaveAndRefresh;
  MessageDlg('Objetivos', 'Objetivos e escopo salvos no projeto com sucesso.', mtInformation, [mbOK], 0);
end;

procedure TMNoteTasksPanel.SuggestObjectivesAIClick(Sender: TObject);
var
  Prompt: string;
begin
  Prompt := 'Analise e aprimore os objetivos, escopo e critérios de sucesso para o seguinte projeto:' + LineEnding +
    'Nome: ' + FedProjectName.Text + LineEnding +
    'Objetivo Atual: ' + FmeProjectGoal.Text + LineEnding +
    'Escopo: ' + FmeProjectScope.Text;
  if Assigned(FOnOrchestratorAction) then
    FOnOrchestratorAction(Self, 'suggest_objectives', Prompt);
end;

procedure TMNoteTasksPanel.AddRFClick(Sender: TObject);
var
  Agile: TJSONObject;
  FRArray: TJSONArray;
  RFObj: TJSONObject;
  TitleStr, DescStr: string;
  NewID: string;
begin
  TitleStr := '';
  if not InputQuery('Novo Requisito Funcional', 'Título do Requisito (ex: Autenticação de Usuários):', TitleStr) then Exit;
  DescStr := '';
  if not InputQuery('Novo Requisito Funcional', 'Descrição detalhada:', DescStr) then Exit;

  Agile := EnsureObject(FService.Project.ProjectData, 'agile_documents');
  FRArray := EnsureArray(Agile, 'functional_requirements');

  NewID := 'RF' + Format('%.3d', [FRArray.Count + 1]);
  RFObj := TJSONObject.Create([
    'id', NewID,
    'title', TitleStr,
    'description', DescStr,
    'priority', 'high',
    'status', 'approved'
  ]);
  FRArray.Add(RFObj);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.EditRFClick(Sender: TObject);
var
  Agile: TJSONObject;
  FRArray: TJSONArray;
  Idx: Integer;
  RFObj: TJSONObject;
  TitleStr, DescStr: string;
begin
  if (FlvFunctional.Selected = nil) then Exit;
  Idx := FlvFunctional.Selected.Index;
  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  FRArray := SafeGetArray(Agile, 'functional_requirements');
  if (FRArray = nil) or (Idx >= FRArray.Count) then Exit;

  RFObj := FRArray.Objects[Idx];
  TitleStr := RFObj.Get('title', '');
  if not InputQuery('Editar Requisito Funcional', 'Título:', TitleStr) then Exit;
  DescStr := RFObj.Get('description', '');
  if not InputQuery('Editar Requisito Funcional', 'Descrição:', DescStr) then Exit;

  RFObj.Strings['title'] := TitleStr;
  RFObj.Strings['description'] := DescStr;
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.DeleteRFClick(Sender: TObject);
var
  Agile: TJSONObject;
  FRArray: TJSONArray;
  Idx: Integer;
begin
  if (FlvFunctional.Selected = nil) then Exit;
  Idx := FlvFunctional.Selected.Index;
  if MessageDlg('Requisitos', 'Deseja excluir este Requisito Funcional?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;

  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  FRArray := SafeGetArray(Agile, 'functional_requirements');
  if (FRArray = nil) or (Idx >= FRArray.Count) then Exit;

  FRArray.Delete(Idx);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.AddRNFClick(Sender: TObject);
var
  Agile: TJSONObject;
  NFRArray: TJSONArray;
  Obj: TJSONObject;
  CatStr, DescStr: string;
  NewID: string;
begin
  CatStr := 'performance';
  if not InputQuery('Novo Requisito Não-Funcional', 'Categoria (performance, seguranca, arquitetura, stack):', CatStr) then Exit;
  DescStr := '';
  if not InputQuery('Novo Requisito Não-Funcional', 'Descrição detalhada do RNF:', DescStr) then Exit;

  Agile := EnsureObject(FService.Project.ProjectData, 'agile_documents');
  NFRArray := EnsureArray(Agile, 'non_functional_requirements');

  NewID := 'RNF' + Format('%.3d', [NFRArray.Count + 1]);
  Obj := TJSONObject.Create([
    'id', NewID,
    'category', CatStr,
    'description', DescStr,
    'priority', 'high'
  ]);
  NFRArray.Add(Obj);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.EditRNFClick(Sender: TObject);
var
  Agile: TJSONObject;
  NFRArray: TJSONArray;
  Idx: Integer;
  Obj: TJSONObject;
  CatStr, DescStr: string;
begin
  if (FlvNonFunctional.Selected = nil) then Exit;
  Idx := FlvNonFunctional.Selected.Index;
  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  NFRArray := SafeGetArray(Agile, 'non_functional_requirements');
  if (NFRArray = nil) or (Idx >= NFRArray.Count) then Exit;

  Obj := NFRArray.Objects[Idx];
  CatStr := Obj.Get('category', '');
  if not InputQuery('Editar RNF', 'Categoria:', CatStr) then Exit;
  DescStr := Obj.Get('description', '');
  if not InputQuery('Editar RNF', 'Descrição:', DescStr) then Exit;

  Obj.Strings['category'] := CatStr;
  Obj.Strings['description'] := DescStr;
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.DeleteRNFClick(Sender: TObject);
var
  Agile: TJSONObject;
  NFRArray: TJSONArray;
  Idx: Integer;
begin
  if (FlvNonFunctional.Selected = nil) then Exit;
  Idx := FlvNonFunctional.Selected.Index;
  if MessageDlg('Requisitos', 'Deseja excluir este Requisito Não-Funcional?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;

  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  NFRArray := SafeGetArray(Agile, 'non_functional_requirements');
  if (NFRArray = nil) or (Idx >= NFRArray.Count) then Exit;

  NFRArray.Delete(Idx);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.SaveRequirementsClick(Sender: TObject);
begin
  SaveAndRefresh;
  MessageDlg('Requisitos', 'Requisitos salvos no projeto com sucesso.', mtInformation, [mbOK], 0);
end;

procedure TMNoteTasksPanel.SuggestRequirementsAIClick(Sender: TObject);
var
  Prompt: string;
begin
  Prompt := 'A partir do objetivo e escopo do projeto ' + FService.Project.Name + ':' + LineEnding +
    'Objetivo: ' + FService.Project.Goal + LineEnding +
    'Escopo: ' + FService.Project.Scope + LineEnding +
    'Sugira uma lista completa de Requisitos Funcionais (RF) e Não-Funcionais (RNF) para o sistema.';
  if Assigned(FOnOrchestratorAction) then
    FOnOrchestratorAction(Self, 'suggest_requirements', Prompt);
end;

procedure TMNoteTasksPanel.DBTypeChange(Sender: TObject);
begin
  if FcbDBType.ItemIndex = 2 then // SQLite
  begin
    FedDBHost.Enabled := False;
    FedDBPort.Enabled := False;
    FedDBSchema.Enabled := False;
    FedDBUser.Enabled := False;
    FedDBPassword.Enabled := False;
  end
  else
  begin
    FedDBHost.Enabled := True;
    FedDBPort.Enabled := True;
    FedDBSchema.Enabled := True;
    FedDBUser.Enabled := True;
    FedDBPassword.Enabled := True;
  end;
end;

procedure TMNoteTasksPanel.TestDBConnectionClick(Sender: TObject);
var
  DBType: Integer;
  Success: Boolean;
begin
  DBType := FcbDBType.ItemIndex;
  if DBType < 0 then DBType := 0;

  case DBType of
    0:
    begin
      FSetMain.HostnameMy := Trim(FedDBHost.Text);
      FSetMain.BancoMy := Trim(FedDBName.Text);
      FSetMain.UsernameMy := Trim(FedDBUser.Text);
      if FedDBPassword.Text <> '' then FSetMain.PasswordMy := FedDBPassword.Text;
    end;
    1:
    begin
      FSetMain.HostnamePost := Trim(FedDBHost.Text);
      FSetMain.BancoPOST := Trim(FedDBName.Text);
      FSetMain.SchemaPost := Trim(FedDBSchema.Text);
      FSetMain.UsernamePost := Trim(FedDBUser.Text);
      if FedDBPassword.Text <> '' then FSetMain.PasswordPost := FedDBPassword.Text;
    end;
    2:
      FSetMain.BancoSQLite := Trim(FedDBName.Text);
    3:
    begin
      FSetMain.HostnameMSSQL := Trim(FedDBHost.Text);
      FSetMain.BancoMSSQL := Trim(FedDBName.Text);
      FSetMain.SchemaMSSQL := Trim(FedDBSchema.Text);
      FSetMain.UsernameMSSQL := Trim(FedDBUser.Text);
      if FedDBPassword.Text <> '' then FSetMain.PasswordMSSQL := FedDBPassword.Text;
    end;
    4:
    begin
      FSetMain.HostnameOracle := Trim(FedDBHost.Text);
      FSetMain.BancoOracle := Trim(FedDBName.Text);
      FSetMain.SchemaOracle := Trim(FedDBSchema.Text);
      FSetMain.UsernameOracle := Trim(FedDBUser.Text);
      if FedDBPassword.Text <> '' then FSetMain.PasswordOracle := FedDBPassword.Text;
    end;
  end;

  if frmmquery2 = nil then
    frmmquery2 := Tfrmmquery2.Create(Application);

  Success := frmmquery2.ValidaConexao(DBType);
  if Success then
  begin
    FlblDBStatus.Caption := 'Status: Conexão estabelecida com sucesso!';
    FlblDBStatus.Font.Color := clGreen;
    MessageDlg('Banco de Dados', 'Conexão com o banco de dados validada com sucesso!', mtInformation, [mbOK], 0);
  end
  else
  begin
    FlblDBStatus.Caption := 'Status: Falha ao conectar.';
    FlblDBStatus.Font.Color := clRed;
    MessageDlg('Banco de Dados', 'Falha ao conectar com o banco de dados.' + LineEnding +
      'Verifique se o serviço do banco está ativo, as credenciais estão corretas e as bibliotecas clientes 32-bit estão instaladas em libs\.', mtWarning, [mbOK], 0);
  end;
end;

procedure TMNoteTasksPanel.SaveDBConnectionClick(Sender: TObject);
var
  Agile: TJSONObject;
  DBArray: TJSONArray;
  DBObj: TJSONObject;
begin
  Agile := EnsureObject(FService.Project.ProjectData, 'agile_documents');
  DBArray := EnsureArray(Agile, 'database_connections');
  DBArray.Clear;
  DBObj := TJSONObject.Create([
    'db_type', FcbDBType.ItemIndex,
    'db_name', FcbDBType.Text,
    'host', Trim(FedDBHost.Text),
    'port', Trim(FedDBPort.Text),
    'schema', Trim(FedDBSchema.Text),
    'database', Trim(FedDBName.Text),
    'user', Trim(FedDBUser.Text)
  ]);
  DBArray.Add(DBObj);
  SaveAndRefresh;
  MessageDlg('Banco de Dados', 'Configuração de conexão salva no projeto com sucesso.', mtInformation, [mbOK], 0);
end;

procedure TMNoteTasksPanel.AddAPIClick(Sender: TObject);
var
  Agile: TJSONObject;
  APIArray: TJSONArray;
  Obj: TJSONObject;
  NameStr, UrlStr, MethodStr, AuthStr, NewID: string;
begin
  NameStr := '';
  if not InputQuery('Nova Web API', 'Nome do Serviço / API:', NameStr) then Exit;
  UrlStr := 'https://api.exemplo.com/v1';
  if not InputQuery('Nova Web API', 'URL Base / Endpoint:', UrlStr) then Exit;
  MethodStr := 'GET';
  if not InputQuery('Nova Web API', 'Método HTTP (GET/POST/PUT/DELETE):', MethodStr) then Exit;
  AuthStr := 'Bearer';
  if not InputQuery('Nova Web API', 'Tipo de Autenticação (Bearer / ApiKey / Basic / None):', AuthStr) then Exit;

  Agile := EnsureObject(FService.Project.ProjectData, 'agile_documents');
  APIArray := EnsureArray(Agile, 'external_apis');

  NewID := 'API' + Format('%.3d', [APIArray.Count + 1]);
  Obj := TJSONObject.Create([
    'id', NewID,
    'name', NameStr,
    'base_url', UrlStr,
    'method', MethodStr,
    'auth_type', AuthStr,
    'description', '',
    'payload_spec', ''
  ]);
  APIArray.Add(Obj);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.EditAPIClick(Sender: TObject);
var
  Agile: TJSONObject;
  APIArray: TJSONArray;
  Idx: Integer;
  Obj: TJSONObject;
  NameStr, UrlStr: string;
begin
  if FlvAPIs.Selected = nil then Exit;
  Idx := FlvAPIs.Selected.Index;
  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  APIArray := SafeGetArray(Agile, 'external_apis');
  if (APIArray = nil) or (Idx >= APIArray.Count) then Exit;

  Obj := APIArray.Objects[Idx];
  NameStr := Obj.Get('name', '');
  if not InputQuery('Editar API', 'Nome:', NameStr) then Exit;
  UrlStr := Obj.Get('base_url', '');
  if not InputQuery('Editar API', 'URL Base:', UrlStr) then Exit;

  Obj.Strings['name'] := NameStr;
  Obj.Strings['base_url'] := UrlStr;
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.DeleteAPIClick(Sender: TObject);
var
  Agile: TJSONObject;
  APIArray: TJSONArray;
  Idx: Integer;
begin
  if FlvAPIs.Selected = nil then Exit;
  Idx := FlvAPIs.Selected.Index;
  if MessageDlg('Web APIs', 'Deseja excluir esta especificação de API?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;

  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  APIArray := SafeGetArray(Agile, 'external_apis');
  if (APIArray = nil) or (Idx >= APIArray.Count) then Exit;

  APIArray.Delete(Idx);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.SaveAPIsClick(Sender: TObject);
var
  Agile: TJSONObject;
  APIArray: TJSONArray;
  Idx: Integer;
  Obj: TJSONObject;
begin
  if FlvAPIs.Selected <> nil then
  begin
    Idx := FlvAPIs.Selected.Index;
    Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
    if Agile <> nil then
    begin
      APIArray := SafeGetArray(Agile, 'external_apis');
      if (APIArray <> nil) and (Idx < APIArray.Count) then
      begin
        Obj := APIArray.Objects[Idx];
        if Obj.IndexOfName('payload_spec') >= 0 then Obj.Strings['payload_spec'] := FmeAPISpec.Text
        else Obj.Add('payload_spec', FmeAPISpec.Text);
      end;
    end;
  end;
  SaveAndRefresh;
  MessageDlg('Web APIs', 'Especificações de APIs salvas com sucesso.', mtInformation, [mbOK], 0);
end;

procedure TMNoteTasksPanel.APISelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  Agile: TJSONObject;
  APIArray: TJSONArray;
  Idx: Integer;
begin
  if not Selected then Exit;
  Idx := Item.Index;
  Agile := SafeGetObject(FService.Project.ProjectData, 'agile_documents');
  if Agile = nil then Exit;
  APIArray := SafeGetArray(Agile, 'external_apis');
  if (APIArray = nil) or (Idx >= APIArray.Count) then Exit;

  FmeAPISpec.Text := APIArray.Objects[Idx].Get('payload_spec', '');
end;

procedure TMNoteTasksPanel.OrchestratorStep1Click(Sender: TObject);
begin
  SuggestRequirementsAIClick(Sender);
end;

procedure TMNoteTasksPanel.OrchestratorStep2Click(Sender: TObject);
begin
  GeneratePlan(Sender);
end;

procedure TMNoteTasksPanel.OrchestratorStep3Click(Sender: TObject);
begin
  if not EnsureProjectOpen then Exit;
  if FAutoRun then Exit;
  if (FService.Tasks.Tasks = nil) or (FService.Tasks.Tasks.Count = 0) then
  begin
    MessageDlg('Orquestrador', 'Nenhuma tarefa cadastrada. Execute o Passo 2 para gerar o plano EAP.', mtInformation, [mbOK], 0);
    Exit;
  end;
  FAutoRunStartedQuietly := False;
  RunNextTask;
end;

{ ===================== Execução de tarefas por IA ===================== }

const
  MinTaskExecutionOutput = 6000;
  MaxAIFilesPerTask = 12;
  MaxAIFileBytes = 256 * 1024;
  MaxAutoRunSteps = 80;
  MaxTaskAttempts = 2;

function TaskLevelOf(ATask: TJSONObject): Integer;
begin
  Result := 1;
  if ATask = nil then Exit;
  try
    Result := ATask.Get('level', 1);
  except
    Result := 1;
  end;
  if Result < 1 then Result := 1;
end;

function IsClosedTaskStatus(const AStatus: string): Boolean;
begin
  Result := SameText(AStatus, 'completed') or SameText(AStatus, 'canceled') or
    SameText(AStatus, 'rejected') or SameText(AStatus, 'done') or
    SameText(AStatus, 'concluida');
end;

{ Modelos menores costumam devolver JSON com quebras de linha cruas e barras
  invertidas inválidas dentro de strings (código-fonte, caminhos Windows).
  Esta rotina escapa esses caracteres somente dentro de literais string. }
function RepairLooseJSON(const AText: string): string;
var
  I: Integer;
  C: Char;
  InString, Escaped: Boolean;
begin
  Result := '';
  InString := False;
  Escaped := False;
  I := 1;
  while I <= Length(AText) do
  begin
    C := AText[I];
    if not InString then
    begin
      if C = '"' then InString := True;
      Result := Result + C;
    end
    else if Escaped then
    begin
      Escaped := False;
      if C in ['"', '\', '/', 'b', 'f', 'n', 'r', 't', 'u'] then
        Result := Result + C
      else
        Result := Result + '\' + C;
    end
    else
      case C of
        '\':
          begin
            Escaped := True;
            Result := Result + C;
          end;
        '"':
          begin
            InString := False;
            Result := Result + C;
          end;
        #10: Result := Result + '\n';
        #13: Result := Result + '\r';
        #9: Result := Result + '\t';
      else
        if Ord(C) < 32 then
          Result := Result + ' '
        else
          Result := Result + C;
      end;
    Inc(I);
  end;
end;

function ExtractTaskResultJSON(const AResponse: string; out AObj: TJSONObject;
  out AError: string): Boolean;
var
  Text, Candidate: string;
  StartIdx, EndIdx: Integer;
  Data: TJSONData;
begin
  Result := False;
  AObj := nil;
  AError := '';
  Text := Trim(AResponse);
  StartIdx := Pos('{', Text);
  EndIdx := LastDelimiter('}', Text);
  if (StartIdx <= 0) or (EndIdx <= StartIdx) then
  begin
    AError := 'a resposta não contém um objeto JSON';
    Exit;
  end;
  Candidate := Copy(Text, StartIdx, EndIdx - StartIdx + 1);
  Data := nil;
  try
    Data := GetJSON(Candidate);
  except
    Data := nil;
  end;
  if Data = nil then
    try
      Data := GetJSON(RepairLooseJSON(Candidate));
    except
      on E: Exception do
      begin
        AError := 'JSON inválido: ' + E.Message;
        Exit;
      end;
    end;
  if not (Data is TJSONObject) then
  begin
    Data.Free;
    AError := 'o JSON não é um objeto';
    Exit;
  end;
  AObj := TJSONObject(Data);
  Result := True;
end;

function NormalizeProjectRelativePath(const ARoot, APath: string; out ANormalized,
  AError: string): Boolean;
var
  P, RootSlash: string;
  Parts: TStringList;
  I: Integer;
begin
  Result := False;
  ANormalized := '';
  P := Trim(StringReplace(APath, '\', '/', [rfReplaceAll]));
  { Modelos às vezes devolvem o caminho absoluto dentro da pasta do projeto:
    converte para relativo em vez de rejeitar. }
  RootSlash := StringReplace(IncludeTrailingPathDelimiter(ARoot), '\', '/', [rfReplaceAll]);
  if (RootSlash <> '/') and (Length(P) > Length(RootSlash)) and
    SameText(Copy(P, 1, Length(RootSlash)), RootSlash) then
    Delete(P, 1, Length(RootSlash));
  while (P <> '') and (Copy(P, 1, 2) = './') do Delete(P, 1, 2);
  if P = '' then begin AError := 'caminho vazio'; Exit; end;
  if (P[1] = '/') or (Pos(':', P) > 0) then
  begin
    AError := 'caminho absoluto não permitido: ' + APath;
    Exit;
  end;
  Parts := TStringList.Create;
  try
    Parts.Delimiter := '/';
    Parts.StrictDelimiter := True;
    Parts.DelimitedText := P;
    for I := 0 to Parts.Count - 1 do
      if (Parts[I] = '..') or (Parts[I] = '') or (Parts[I] = '.') then
      begin
        AError := 'caminho inválido: ' + APath;
        Exit;
      end;
    if SameText(Parts[0], '.mnote') or SameText(Parts[0], '.git') then
    begin
      AError := 'pasta reservada: ' + APath;
      Exit;
    end;
  finally
    Parts.Free;
  end;
  if AnsiEndsText('.mnoteproj.json', P) then
  begin
    AError := 'o arquivo do projeto MNote não pode ser sobrescrito pela IA';
    Exit;
  end;
  ANormalized := P;
  Result := True;
end;

function TaskDeclaresFile(ATask: TJSONObject; const ARelPath: string): Boolean;
var
  Files: TJSONArray;
  I: Integer;
begin
  Result := False;
  Files := SafeGetArray(ATask, 'files_affected');
  if Files = nil then Exit;
  for I := 0 to Files.Count - 1 do
    if (Files.Items[I].JSONType = jtString) and SameText(Files.Strings[I], ARelPath) then
      Exit(True);
end;

function TMNoteTasksPanel.ProjectRootDir: string;
begin
  Result := '';
  if FService.FileName <> '' then
    Result := IncludeTrailingPathDelimiter(ExtractFileDir(ExpandFileName(FService.FileName)));
end;

function TMNoteTasksPanel.InFixChain(ATask: TJSONObject): Boolean;
var
  Cur: TJSONObject;
  Idx, Guard: Integer;
begin
  Result := False;
  Cur := ATask;
  Guard := 0;
  while (Cur <> nil) and (Guard < 10) do
  begin
    if Cur.Get('fix_for', '') <> '' then Exit(True);
    Idx := TaskIndexByID(Cur.Get('parent_id', ''));
    if Idx < 0 then Break;
    Cur := FService.Tasks.Tasks.Objects[Idx];
    Inc(Guard);
  end;
end;

function TMNoteTasksPanel.TaskIndexByID(const AID: string): Integer;
var
  Arr: TJSONArray;
  I: Integer;
begin
  Result := -1;
  Arr := FService.Tasks.Tasks;
  if Arr = nil then Exit;
  for I := 0 to Arr.Count - 1 do
    if (Arr.Items[I] is TJSONObject) and SameText(Arr.Objects[I].Get('id', ''), AID) then
      Exit(I);
end;

function TMNoteTasksPanel.LastDescendantIndex(AIndex: Integer): Integer;
var
  Arr: TJSONArray;
  L: Integer;
begin
  Arr := FService.Tasks.Tasks;
  Result := AIndex;
  if (Arr = nil) or (AIndex < 0) or (AIndex >= Arr.Count) then Exit;
  L := TaskLevelOf(Arr.Objects[AIndex]);
  while (Result + 1 < Arr.Count) and (Arr.Items[Result + 1] is TJSONObject) and
    (TaskLevelOf(Arr.Objects[Result + 1]) > L) do
    Inc(Result);
end;

function TMNoteTasksPanel.ParentTaskIndex(AIndex: Integer): Integer;
var
  Arr: TJSONArray;
  L, I: Integer;
begin
  Result := -1;
  Arr := FService.Tasks.Tasks;
  if (Arr = nil) or (AIndex <= 0) or (AIndex >= Arr.Count) then Exit;
  L := TaskLevelOf(Arr.Objects[AIndex]);
  if L <= 1 then Exit;
  for I := AIndex - 1 downto 0 do
    if (Arr.Items[I] is TJSONObject) and (TaskLevelOf(Arr.Objects[I]) < L) then
      Exit(I);
end;

function TMNoteTasksPanel.NextTaskID: string;
var
  Arr: TJSONArray;
  I, N, MaxN: Integer;
  ID: string;
begin
  MaxN := 0;
  Arr := FService.Tasks.Tasks;
  if Arr <> nil then
    for I := 0 to Arr.Count - 1 do
      if Arr.Items[I] is TJSONObject then
      begin
        ID := Arr.Objects[I].Get('id', '');
        if (Length(ID) > 1) and (UpCase(ID[1]) = 'T') and
          TryStrToInt(Copy(ID, 2, MaxInt), N) and (N > MaxN) then
          MaxN := N;
      end;
  Result := 'T' + Format('%.3d', [MaxN + 1]);
end;

function TMNoteTasksPanel.NextExecutableTaskIndex: Integer;
var
  Arr: TJSONArray;
  I: Integer;
  Task: TJSONObject;
  Status: string;
begin
  Result := -1;
  Arr := FService.Tasks.Tasks;
  if Arr = nil then Exit;
  for I := 0 to Arr.Count - 1 do
  begin
    if not (Arr.Items[I] is TJSONObject) then Continue;
    Task := Arr.Objects[I];
    Status := LowerCase(Task.Get('status', 'draft'));
    if IsClosedTaskStatus(Status) or (Status = 'blocked') then Continue;
    { Em validação ou aguardando a tarefa de correção. }
    if Status = 'review' then Continue;
    { Tarefa com subtarefas é concluída pelo roll-up dos filhos. }
    if LastDescendantIndex(I) > I then Continue;
    if Task.Get('ai_attempts', 0) >= MaxTaskAttempts + 1 then Continue;
    Exit(I);
  end;
end;

{ A execução de tarefas usa o perfil Gestão. Com saída pequena o modelo corta
  o JSON no meio de um arquivo e a tarefa falha; avisa antes de começar. }
function ManagementBudgetWarning: string;
var
  Config: TMNoteAIProfileConfig;
begin
  Result := '';
  if (MNoteAI = nil) or (MNoteAI.Profiles = nil) then Exit;
  Config := MNoteAI.Profiles.Profile(airManagement).Config;
  if Config.OutputBudget < MinTaskExecutionOutput then
    Result := Format('O perfil Gestão está com saída de %d tokens (entrada %d). ' +
      'Para executar tarefas recomenda-se pelo menos %d de saída (ex.: entrada 16000 / saída 8000), ' +
      'senão as respostas com arquivos são cortadas. Ajuste em Configurações > IA > Gestão.',
      [Config.OutputBudget, Config.InputBudget, MinTaskExecutionOutput]);
end;

procedure TMNoteTasksPanel.OrchLog(const AText: string);
begin
  if FmeOrchestratorLog = nil then Exit;
  FmeOrchestratorLog.Lines.Add(FormatDateTime('hh:nn:ss', Now) + '  ' + AText);
  FmeOrchestratorLog.SelStart := Length(FmeOrchestratorLog.Text);
end;

function TMNoteTasksPanel.EnsureTaskStatus(const AID, ATarget: string): Boolean;
var
  Guard, Idx: Integer;
  Status: string;
  Action: TAIProjectTaskAction;
  Task: TJSONObject;
begin
  Result := False;
  for Guard := 1 to 8 do
  begin
    Idx := TaskIndexByID(AID);
    if Idx < 0 then Exit;
    Task := FService.Tasks.Tasks.Objects[Idx];
    Status := LowerCase(Task.Get('status', 'draft'));
    if Status = ATarget then Exit(True);
    if Status = 'draft' then Action := taConfirmTask
    else if (Status = 'confirmed') or (Status = 'reopened') then Action := taStartTask
    else if Status = 'in_progress' then
    begin
      if ATarget = 'completed' then Action := taFinishTask else Exit(True);
    end
    else if Status = 'revision_requested' then Action := taBlockTask
    else if Status = 'blocked' then Action := taUnblockTask
    else if IsClosedTaskStatus(Status) then Action := taReopenTask
    else
    begin
      { Status fora do fluxo do núcleo (planned/suggested...): normaliza. }
      Task.Strings['status'] := 'confirmed';
      Continue;
    end;
    if not FService.ApplyTaskAction(AID, 'AI Agent', Action, 'Orquestrador IA', '') then
    begin
      OrchLog('  ! ' + AID + ': ' + FService.LastError);
      Exit(False);
    end;
  end;
end;

procedure TMNoteTasksPanel.RollUpParents(AIndex: Integer);
var
  Arr: TJSONArray;
  P, I, Last: Integer;
  AllDone: Boolean;
  ParentID: string;
begin
  Arr := FService.Tasks.Tasks;
  P := ParentTaskIndex(AIndex);
  while P >= 0 do
  begin
    Last := LastDescendantIndex(P);
    AllDone := True;
    for I := P + 1 to Last do
      if not IsClosedTaskStatus(Arr.Objects[I].Get('status', '')) then
      begin
        AllDone := False;
        Break;
      end;
    if not AllDone then Exit;
    ParentID := Arr.Objects[P].Get('id', '');
    if not IsClosedTaskStatus(Arr.Objects[P].Get('status', '')) then
      if EnsureTaskStatus(ParentID, 'completed') then
        OrchLog('✔ ' + ParentID + ' concluída (todas as subtarefas finalizadas).');
    P := ParentTaskIndex(P);
  end;
end;

function TMNoteTasksPanel.ListProjectFilesText(AMax: Integer): string;
var
  Root, Rel, Lower: string;
  Files: TStringList;
  I, Added: Integer;
begin
  Result := '';
  Root := ProjectRootDir;
  if Root = '' then Exit;
  Files := FindAllFiles(Root, '*', True);
  try
    Files.Sort;
    Added := 0;
    for I := 0 to Files.Count - 1 do
    begin
      Rel := StringReplace(Copy(Files[I], Length(Root) + 1, MaxInt), '\', '/', [rfReplaceAll]);
      Lower := LowerCase(Rel);
      if (Pos('.mnote/', Lower) = 1) or (Pos('.git/', Lower) = 1) or
        (Pos('/lib/', '/' + Lower) > 0) or (Pos('/backup/', '/' + Lower) > 0) or
        AnsiEndsText('.mnoteproj.json', Lower) or AnsiEndsText('.o', Lower) or
        AnsiEndsText('.ppu', Lower) or AnsiEndsText('.exe', Lower) or
        AnsiEndsText('.compiled', Lower) or AnsiEndsText('.res', Lower) then
        Continue;
      if Added >= AMax then
      begin
        Result := Result + '- ... (mais arquivos omitidos)' + LineEnding;
        Break;
      end;
      Result := Result + '- ' + Rel + LineEnding;
      Inc(Added);
    end;
  finally
    Files.Free;
  end;
  if Result = '' then Result := '(nenhum arquivo ainda)' + LineEnding;
end;

function ReadTextFileLimited(const AFileName: string; ALimit: Integer): string;
var
  S: TStringList;
begin
  Result := '';
  if not FileExists(AFileName) then Exit;
  S := TStringList.Create;
  try
    try
      S.LoadFromFile(AFileName);
      Result := S.Text;
    except
      Result := '';
    end;
  finally
    S.Free;
  end;
  if Length(Result) > ALimit then
    Result := Copy(Result, 1, ALimit) + LineEnding + '... (truncado)';
end;

function TMNoteTasksPanel.FileOwnerTaskID(const ARelPath, AExceptTaskID: string): string;
var
  Arr, Files: TJSONArray;
  I, J: Integer;
  Task: TJSONObject;
begin
  Result := '';
  Arr := FService.Tasks.Tasks;
  if Arr = nil then Exit;
  for I := 0 to Arr.Count - 1 do
  begin
    if not (Arr.Items[I] is TJSONObject) then Continue;
    Task := Arr.Objects[I];
    if SameText(Task.Get('id', ''), AExceptTaskID) then Continue;
    if not IsClosedTaskStatus(Task.Get('status', '')) then Continue;
    Files := SafeGetArray(Task, 'files_affected');
    if Files = nil then Continue;
    for J := 0 to Files.Count - 1 do
      if (Files.Items[J].JSONType = jtString) and SameText(Files.Strings[J], ARelPath) then
        Exit(Task.Get('id', ''));
  end;
end;

function TMNoteTasksPanel.FilesOwnedByOtherTasks(const ATaskID: string): string;
var
  Arr, Files, Own: TJSONArray;
  I, J, K: Integer;
  Task, Current: TJSONObject;
  Seen: TStringList;
  Mine: Boolean;
begin
  Result := '';
  Arr := FService.Tasks.Tasks;
  if Arr = nil then Exit;
  Current := nil;
  I := TaskIndexByID(ATaskID);
  if I >= 0 then Current := Arr.Objects[I];
  Own := SafeGetArray(Current, 'files_affected');
  Seen := TStringList.Create;
  try
    Seen.Sorted := True;
    Seen.Duplicates := dupIgnore;
    for I := 0 to Arr.Count - 1 do
    begin
      if not (Arr.Items[I] is TJSONObject) then Continue;
      Task := Arr.Objects[I];
      if (Task = Current) or not IsClosedTaskStatus(Task.Get('status', '')) then Continue;
      Files := SafeGetArray(Task, 'files_affected');
      if Files = nil then Continue;
      for J := 0 to Files.Count - 1 do
        if Files.Items[J].JSONType = jtString then
        begin
          Mine := False;
          if Own <> nil then
            for K := 0 to Own.Count - 1 do
              if (Own.Items[K].JSONType = jtString) and SameText(Own.Strings[K], Files.Strings[J]) then
                Mine := True;
          if not Mine then Seen.Add(Files.Strings[J]);
        end;
    end;
    for I := 0 to Seen.Count - 1 do
      Result := Result + '- ' + Seen[I] + LineEnding;
  finally
    Seen.Free;
  end;
  Result := TrimRight(Result);
end;

function TMNoteTasksPanel.ProjectSchemaText(ALimit: Integer): string;
var
  Root, Rel: string;
  Files: TStringList;
  I: Integer;
begin
  Result := '';
  Root := ProjectRootDir;
  if Root = '' then Exit;
  Files := FindAllFiles(Root, '*.sql', True);
  try
    Files.Sort;
    for I := 0 to Files.Count - 1 do
    begin
      Rel := StringReplace(Copy(Files[I], Length(Root) + 1, MaxInt), '\', '/', [rfReplaceAll]);
      if Pos('.mnote/', LowerCase(Rel)) = 1 then Continue;
      Result := Result + '-- ' + Rel + LineEnding + ReadTextFileLimited(Files[I], ALimit) + LineEnding;
      if Length(Result) >= ALimit then Break;
    end;
  finally
    Files.Free;
  end;
  if Length(Result) > ALimit then
    Result := Copy(Result, 1, ALimit) + LineEnding + '-- ... (truncado)';
end;

function TMNoteTasksPanel.BuildTaskExecutionPrompt(ATask: TJSONObject): string;
var
  Lines: TStringList;
  Data: TJSONData;
  Arr, FilesArray: TJSONArray;
  I, Idx, Level, P, Last: Integer;
  Langs, LowerLangs, SchemaText, Root, FilePath, Content, Scope, OtherFiles: string;
  Parent, Sib: TJSONObject;
  IncludedFiles: Integer;
begin
  Root := ProjectRootDir;
  Idx := TaskIndexByID(ATask.Get('id', ''));
  Level := TaskLevelOf(ATask);
  Lines := TStringList.Create;
  try
    Lines.Add('=== PROJETO ===');
    Lines.Add('Nome: ' + FService.Project.Name);
    Lines.Add('Pasta raiz do projeto (todos os caminhos são relativos a ela): ' + Root);
    if FService.Project.Goal <> '' then
      Lines.Add('Objetivo: ' + FService.Project.Goal);
    Scope := FService.Project.Scope;
    if Length(Scope) > 2500 then Scope := Copy(Scope, 1, 2500) + ' ...';
    if Scope <> '' then
      Lines.Add('Escopo / especificação:' + LineEnding + Scope);
    if FService.Project.Constraints <> '' then
      Lines.Add('Restrições: ' + FService.Project.Constraints);

    Langs := '';
    Data := FService.Project.ProjectData.Find('languages');
    if Data is TJSONArray then
      for I := 0 to TJSONArray(Data).Count - 1 do
        if TJSONArray(Data).Items[I] is TJSONObject then
        begin
          if Langs <> '' then Langs := Langs + ', ';
          Langs := Langs + TJSONArray(Data).Objects[I].Get('name', '');
        end
        else if TJSONArray(Data).Items[I].JSONType = jtString then
        begin
          if Langs <> '' then Langs := Langs + ', ';
          Langs := Langs + TJSONArray(Data).Strings[I];
        end;
    if Langs <> '' then Lines.Add('Linguagens/stack: ' + Langs);

    Data := FService.Project.ProjectData.Find('databases');
    if (Data is TJSONArray) and (TJSONArray(Data).Count > 0) then
    begin
      Lines.Add('Bancos de dados:');
      for I := 0 to TJSONArray(Data).Count - 1 do
        if TJSONArray(Data).Items[I] is TJSONObject then
          Lines.Add('- tipo=' + TJSONArray(Data).Objects[I].Get('type', '') +
            ' arquivo/banco=' + TJSONArray(Data).Objects[I].Get('database', ''));
    end;

    Lines.Add('');
    Lines.Add('=== CONVENÇÕES TÉCNICAS (obrigatórias) ===');
    LowerLangs := LowerCase(Langs);
    if (Pos('lazarus', LowerLangs) > 0) or (Pos('pascal', LowerLangs) > 0) then
      Lines.Add('- Lazarus/Free Pascal (pasta desktop/): FPC 3.2 + LCL, {$mode objfpc}{$H+} em todas as units. ' +
        'NÃO é Delphi: proibido usar as units Windows, Messages, Variants, DBTables, TTable, {$R *.dfm} ou {$R *.lfm}. ' +
        'Formulários criados por código (constructor CreateNew + componentes com Parent definido). ' +
        'Banco via SQLdb: units sqldb, sqlite3conn, db (TSQLite3Connection, TSQLTransaction, TSQLQuery). ' +
        'Programa principal .lpr com uses Interfaces, Forms e Application.Initialize/CreateForm/Run.');
    if Pos('php', LowerLangs) > 0 then
      Lines.Add('- PHP (pasta portal/): PHP 8, PDO sqlite, prepared statements, htmlspecialchars na saída, ' +
        'conexão centralizada em portal/config.php com caminho do banco relativo a __DIR__; sem frameworks.');
    if (Pos('batch', LowerLangs) > 0) or (Pos('shell', LowerLangs) > 0) or (Pos('powershell', LowerLangs) > 0) then
      Lines.Add('- Infraestrutura Windows (pasta infra/): scripts .ps1 ou .bat idempotentes, caminhos relativos ao script (%~dp0 ou $PSScriptRoot).');
    Lines.Add('- Esquema SQL em db/. Todas as aplicações usam o MESMO arquivo SQLite e exatamente as tabelas/colunas do esquema.');
    Lines.Add('- Não invente colunas: se precisar de uma coluna nova, entregue também o arquivo de esquema atualizado.');

    if ServersPromptText <> '' then
    begin
      Lines.Add('');
      Lines.Add('=== SERVIDORES E ALVOS DE IMPLANTAÇÃO ===');
      Lines.Add(TrimRight(ServersPromptText));
      Lines.Add('Scripts de infraestrutura devem publicar/instalar exatamente nesses alvos (caminhos parametrizados no topo do script).');
    end;

    SchemaText := ProjectSchemaText(3500);
    if SchemaText <> '' then
    begin
      Lines.Add('');
      Lines.Add('=== ESQUEMA DO BANCO (fonte da verdade) ===');
      Lines.Add(SchemaText);
    end;

    Lines.Add('');
    Lines.Add('=== ARQUIVOS JÁ EXISTENTES NO PROJETO ===');
    Lines.Add(TrimRight(ListProjectFilesText(60)));

    P := ParentTaskIndex(Idx);
    if P >= 0 then
    begin
      Parent := FService.Tasks.Tasks.Objects[P];
      Lines.Add('');
      Lines.Add('=== TAREFA-MÃE ===');
      Lines.Add(Parent.Get('id', '') + ' ' + Parent.Get('title', '') + ': ' + Parent.Get('description', ''));
      Lines.Add('Subtarefas irmãs:');
      Last := LastDescendantIndex(P);
      for I := P + 1 to Last do
      begin
        Sib := FService.Tasks.Tasks.Objects[I];
        if TaskLevelOf(Sib) = Level then
          Lines.Add('- ' + Sib.Get('id', '') + ' [' + Sib.Get('status', '') + '] ' + Sib.Get('title', ''));
      end;
    end;

    Lines.Add('');
    Lines.Add('=== TAREFA A EXECUTAR ===');
    Lines.Add('ID: ' + ATask.Get('id', '') + '   WBS: ' + ATask.Get('wbs', '') +
      '   Nível: ' + IntToStr(Level));
    Lines.Add('Título: ' + ATask.Get('title', ''));
    if ATask.Get('description', '') <> '' then
      Lines.Add('Descrição: ' + ATask.Get('description', ''));
    if ATask.Get('long_description', '') <> '' then
      Lines.Add('Detalhes: ' + ATask.Get('long_description', ''));
    if ATask.Get('acceptance_criteria', '') <> '' then
      Lines.Add('Critérios de aceite: ' + ATask.Get('acceptance_criteria', ''));
    if ATask.Get('validation', '') <> '' then
      Lines.Add('Como será validada: ' + ATask.Get('validation', ''));
    if ATask.Get('ai_last_error', '') <> '' then
      Lines.Add('ATENÇÃO, a tentativa anterior falhou: ' + ATask.Get('ai_last_error', ''));
    Lines.Add('A tarefa será VALIDADA automaticamente (compilação/sintaxe dos arquivos e validation_command); ' +
      'se a validação falhar, uma tarefa de correção será criada.');

    FilesArray := SafeGetArray(ATask, 'files_affected');
    IncludedFiles := 0;
    if (FilesArray <> nil) and (FilesArray.Count > 0) and (Root <> '') then
    begin
      Lines.Add('Arquivos desta tarefa: ' + FilesArray.AsJSON);
      for I := 0 to FilesArray.Count - 1 do
        if (FilesArray.Items[I].JSONType = jtString) and (IncludedFiles < 2) then
        begin
          FilePath := Root + StringReplace(FilesArray.Strings[I], '/', PathDelim, [rfReplaceAll]);
          Content := ReadTextFileLimited(FilePath, 6000);
          if Content <> '' then
          begin
            Lines.Add('Conteúdo atual de ' + FilesArray.Strings[I] +
              ' (se for alterá-lo, devolva o arquivo inteiro PRESERVANDO o que já existe e acrescentando a sua parte):');
            Lines.Add(Content);
            Inc(IncludedFiles);
          end;
        end;
    end;

    OtherFiles := FilesOwnedByOtherTasks(ATask.Get('id', ''));
    if OtherFiles <> '' then
    begin
      Lines.Add('');
      Lines.Add('=== ARQUIVOS JÁ ENTREGUES POR OUTRAS TAREFAS (protegidos) ===');
      Lines.Add(OtherFiles);
      Lines.Add('NÃO devolva esses arquivos: crie arquivos novos para esta tarefa e apenas referencie/importe os existentes.');
    end;

    Lines.Add('');
    Lines.Add('=== COMO RESPONDER ===');
    if Level <= 1 then
    begin
      Lines.Add('Esta é uma TAREFA PRINCIPAL. Se ela for grande, NÃO escreva o código agora: ' +
        'divida-a em 2 a 6 subtarefas pequenas e objetivas (cada uma gera 1 ou 2 arquivos). ' +
        'Cada subtarefa deve ter arquivos PRÓPRIOS e distintos em "files_affected" (uma unit/página/script por ' +
        'funcionalidade); nunca repita o mesmo arquivo em duas subtarefas. ' +
        'Se for pequena, implemente-a diretamente em "files" e deixe "subtasks" vazio.');
    end
    else if Level = 2 then
      Lines.Add('Esta é uma SUBTAREFA. Implemente-a agora em "files" (no máximo 2 arquivos, ' +
        'cada um com até ~150 linhas). Só crie subtarefas se for impossível concluir em uma resposta (máx. 3).')
    else
      Lines.Add('Esta é uma SUBTAREFA de último nível. Implemente-a agora em "files" (no máximo 2 arquivos). ' +
        '"subtasks" deve ficar vazio.');
    Lines.Add('Responda SOMENTE com um objeto JSON (sem markdown), exatamente neste formato:');
    Lines.Add('{"summary":"o que foi feito","status":"done|partial",' +
      '"validation_command":"comando que comprova que a tarefa funciona (ex.: python -m pytest tests/test_calc.py) ou vazio",' +
      '"files":[{"path":"pasta/arquivo.ext","content":"conteúdo completo do arquivo"}],' +
      '"subtasks":[{"title":"...","description":"o que fazer","acceptance_criteria":"...",' +
      '"priority":"alta|normal|baixa","files_affected":["pasta/arquivo.ext"]}]}');
    Lines.Add('Regras: caminhos relativos à raiz do projeto, com "/"; "content" é o arquivo inteiro ' +
      '(substitui o existente); escape aspas e quebras de linha conforme JSON; nada fora do JSON.');
    Lines.Add('Falha de ambiente (ex.: "No module named pytest", programa não instalado) NÃO se corrige ' +
      'editando setup.py/requirements: o MNote2 roda os testes Python mesmo sem pytest. Corrija só o código ' +
      'ou o teste; se o arquivo já estiver certo, não o devolva igual.');

    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function TMNoteTasksPanel.StartTaskExecution(AIndex: Integer): Boolean;
var
  Task: TJSONObject;
  ID: string;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FService.Tasks.Tasks.Count) then Exit;
  Task := FService.Tasks.Tasks.Objects[AIndex];
  ID := Task.Get('id', '');
  if not Assigned(FOnExecuteTaskAI) then Exit;
  EnsureTaskStatus(ID, 'in_progress');
  FService.Save;
  Refresh;
  if (FList <> nil) and (AIndex < FList.Items.Count) then
  begin
    FList.Items[AIndex].Selected := True;
    FList.Items[AIndex].MakeVisible(False);
  end;
  if (not FAutoRun) and (ManagementBudgetWarning <> '') then
    OrchLog('! ' + ManagementBudgetWarning);
  OrchLog('▶ Executando ' + ID + ' (' + Task.Get('wbs', '') + ') ' + Task.Get('title', '') + ' ...');
  FRunningTaskID := ID;
  FOnExecuteTaskAI(Self, ID, BuildTaskExecutionPrompt(Task));
  Result := True;
end;

procedure TMNoteTasksPanel.RegisterTaskFailure(const ATaskID, AReason: string);
var
  Idx, Attempts: Integer;
  Task: TJSONObject;
begin
  Idx := TaskIndexByID(ATaskID);
  OrchLog('✖ ' + ATaskID + ': ' + AReason);
  Inc(FConsecutiveFailures);
  if Idx < 0 then Exit;
  Task := FService.Tasks.Tasks.Objects[Idx];
  Attempts := Task.Get('ai_attempts', 0) + 1;
  if Task.IndexOfName('ai_attempts') >= 0 then Task.Integers['ai_attempts'] := Attempts
  else Task.Add('ai_attempts', Attempts);
  if Task.IndexOfName('ai_last_error') >= 0 then Task.Strings['ai_last_error'] := Copy(AReason, 1, 300)
  else Task.Add('ai_last_error', Copy(AReason, 1, 300));
  if Attempts > MaxTaskAttempts then
  begin
    if LowerCase(Task.Get('status', '')) <> 'blocked' then
      FService.ApplyTaskAction(ATaskID, 'AI Agent', taBlockTask, 'Falhas repetidas da IA', '');
    OrchLog('  ' + ATaskID + ' bloqueada após ' + IntToStr(Attempts) + ' tentativas; revise manualmente.');
  end;
  FService.Save;
  Refresh;
end;

procedure TMNoteTasksPanel.TaskExecutionFailed(const ATaskID, AError: string);
begin
  FRunningTaskID := '';
  RegisterTaskFailure(ATaskID, 'falha na chamada de IA: ' + Copy(AError, 1, 200));
  if FConsecutiveFailures >= 3 then
    StopAutoRun('3 falhas seguidas da IA');
end;

function TMNoteTasksPanel.ApplyTaskExecutionResult(const ATaskID, AResponse: string;
  out AMessage: string): Boolean;
var
  Obj, FileObj, SubObj, TaskObj: TJSONObject;
  FilesArr, SubArr, Affected, NewAffected: TJSONArray;
  Idx, InsertAt, Level, I, J, Written, Written2: Integer;
  ParseError, RelPath, Root, FullPath, BackupDir, Content, SourceFile,
    Summary, Status, SubTitle, Priority, NewID, Notes, Preview: string;
  ValidPaths, ValidContents: TStringList;
  Stream: TFileStream;
begin
  Result := False;
  AMessage := '';
  FRunningTaskID := '';
  Idx := TaskIndexByID(ATaskID);
  if Idx < 0 then
  begin
    AMessage := 'Tarefa ' + ATaskID + ' não encontrada no projeto.';
    Exit;
  end;
  Root := ProjectRootDir;
  if Root = '' then
  begin
    AMessage := 'Projeto sem arquivo salvo; não é possível gravar os arquivos.';
    Exit;
  end;
  if not ExtractTaskResultJSON(AResponse, Obj, ParseError) then
  begin
    AMessage := 'Resposta fora do contrato (' + ParseError + ').';
    RegisterTaskFailure(ATaskID, AMessage);
    Exit;
  end;
  ValidPaths := TStringList.Create;
  ValidContents := TStringList.Create;
  try
    Summary := Trim(Obj.Get('summary', ''));
    Status := LowerCase(Trim(Obj.Get('status', 'done')));
    FilesArr := SafeGetArray(Obj, 'files');
    SubArr := SafeGetArray(Obj, 'subtasks');
    Level := TaskLevelOf(FService.Tasks.Tasks.Objects[Idx]);

    { Validação dos arquivos }
    if FilesArr <> nil then
      for I := 0 to FilesArr.Count - 1 do
      begin
        if not (FilesArr.Items[I] is TJSONObject) then Continue;
        FileObj := FilesArr.Objects[I];
        if not NormalizeProjectRelativePath(Root, FileObj.Get('path', ''), RelPath, ParseError) then
        begin
          OrchLog('  ignorado: ' + ParseError);
          Continue;
        end;
        Content := FileObj.Get('content', '');
        SourceFile := Trim(FileObj.Get('source_file', ''));
        if (Trim(Content) = '') and (SourceFile <> '') and FileExists(SourceFile) then
          Content := ReadFileToString(SourceFile);
        if Content = '' then Continue;
        if Length(Content) > MaxAIFileBytes then
        begin
          OrchLog('  ignorado (grande demais): ' + RelPath);
          Continue;
        end;
        if ValidPaths.Count >= MaxAIFilesPerTask then Break;
        if FileExists(Root + StringReplace(RelPath, '/', PathDelim, [rfReplaceAll])) and
          not TaskDeclaresFile(FService.Tasks.Tasks.Objects[Idx], RelPath) then
        begin
          ParseError := FileOwnerTaskID(RelPath, ATaskID);
          if ParseError <> '' then
          begin
            OrchLog('  protegido (entregue por ' + ParseError + '): ' + RelPath);
            Continue;
          end;
        end;
        J := ValidPaths.IndexOf(RelPath);
        if J >= 0 then ValidContents[J] := Content
        else
        begin
          ValidPaths.Add(RelPath);
          ValidContents.Add(Content);
        end;
      end;

    if (Level >= 3) or InFixChain(FService.Tasks.Tasks.Objects[Idx]) then SubArr := nil;

    { A IA devolveu os arquivos exatamente como já estão: nada mudou. Repetir a
      mesma tarefa só gera o mesmo resultado, então ela é bloqueada. }
    if (ValidPaths.Count > 0) and ((SubArr = nil) or (SubArr.Count = 0)) then
    begin
      Written := 0;
      for I := 0 to ValidPaths.Count - 1 do
      begin
        FullPath := Root + StringReplace(ValidPaths[I], '/', PathDelim, [rfReplaceAll]);
        if FileExists(FullPath) and
          (StringReplace(ReadFileToString(FullPath), #13#10, #10, [rfReplaceAll]) =
           StringReplace(ValidContents[I], #13#10, #10, [rfReplaceAll])) then
          Inc(Written);
      end;
      if (Written = ValidPaths.Count) and
        ((FService.Tasks.Tasks.Objects[Idx].Get('ai_last_error', '') <> '') or
         InFixChain(FService.Tasks.Tasks.Objects[Idx])) then
      begin
        AMessage := 'A IA devolveu os arquivos sem nenhuma mudança; a tentativa não resolve a falha.';
        TaskObj := FService.Tasks.Tasks.Objects[Idx];
        if TaskObj.IndexOfName('ai_attempts') >= 0 then TaskObj.Integers['ai_attempts'] := MaxTaskAttempts
        else TaskObj.Add('ai_attempts', MaxTaskAttempts);
        RegisterTaskFailure(ATaskID, AMessage);
        Exit;
      end;
    end;

    if (ValidPaths.Count = 0) and ((SubArr = nil) or (SubArr.Count = 0)) then
    begin
      AMessage := 'A IA não produziu arquivos nem subtarefas.';
      RegisterTaskFailure(ATaskID, AMessage);
      Exit;
    end;

    { Confirmação do usuário quando não está no modo automático (que já foi
      confirmado uma vez ao iniciar). }
    if not FAutoRun then
    begin
      Preview := 'Aplicar o resultado da IA para a tarefa ' + ATaskID + '?' + LineEnding + LineEnding;
      if Summary <> '' then Preview := Preview + Summary + LineEnding + LineEnding;
      for I := 0 to ValidPaths.Count - 1 do
      begin
        if FileExists(Root + StringReplace(ValidPaths[I], '/', PathDelim, [rfReplaceAll])) then
          Preview := Preview + 'Sobrescrever: ' + ValidPaths[I] + LineEnding
        else
          Preview := Preview + 'Criar: ' + ValidPaths[I] + LineEnding;
      end;
      if (SubArr <> nil) then
        for I := 0 to SubArr.Count - 1 do
          if SubArr.Items[I] is TJSONObject then
            Preview := Preview + 'Subtarefa: ' + SubArr.Objects[I].Get('title', '') + LineEnding;
      if MessageDlg('Executar tarefa com IA', Preview, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      begin
        AMessage := 'Resultado descartado pelo usuário.';
        OrchLog('  ' + ATaskID + ': ' + AMessage);
        Exit;
      end;
    end;

    { Gravação dos arquivos com backup }
    Written := 0;
    BackupDir := Root + '.mnote' + PathDelim + 'backup' + PathDelim +
      FormatDateTime('yyyymmdd_hhnnss', Now) + '_' + ATaskID + PathDelim;
    for I := 0 to ValidPaths.Count - 1 do
    begin
      FullPath := Root + StringReplace(ValidPaths[I], '/', PathDelim, [rfReplaceAll]);
      try
        if FileExists(FullPath) then
        begin
          ForceDirectories(ExtractFileDir(BackupDir + StringReplace(ValidPaths[I], '/', PathDelim, [rfReplaceAll])));
          CopyFile(FullPath, BackupDir + StringReplace(ValidPaths[I], '/', PathDelim, [rfReplaceAll]));
        end;
        ForceDirectories(ExtractFileDir(FullPath));
        Content := ValidContents[I];
        Stream := TFileStream.Create(FullPath, fmCreate);
        try
          if Content <> '' then Stream.WriteBuffer(Content[1], Length(Content));
        finally
          Stream.Free;
        end;
        Inc(Written);
        OrchLog('  arquivo: ' + ValidPaths[I] + ' (' + IntToStr(Length(Content)) + ' bytes)');
        if Assigned(FOnFileWritten) then FOnFileWritten(Self, FullPath);
      except
        on E: Exception do
          OrchLog('  erro ao gravar ' + ValidPaths[I] + ': ' + E.Message);
      end;
    end;

    { Atualiza a tarefa }
    TaskObj := FService.Tasks.Tasks.Objects[Idx];
    Affected := EnsureArray(TaskObj, 'files_affected');
    for I := 0 to ValidPaths.Count - 1 do
    begin
      J := 0;
      while (J < Affected.Count) and not ((Affected.Items[J].JSONType = jtString) and
        SameText(Affected.Strings[J], ValidPaths[I])) do Inc(J);
      if J >= Affected.Count then Affected.Add(ValidPaths[I]);
    end;
    Notes := TaskObj.Get('notes', '');
    if Summary <> '' then
    begin
      if Notes <> '' then Notes := Notes + LineEnding;
      Notes := Notes + '[IA ' + FormatDateTime('dd/mm hh:nn', Now) + '] ' + Summary;
      TaskObj.Strings['notes'] := Notes;
    end;
    if TaskObj.IndexOfName('ai_executed') >= 0 then TaskObj.Booleans['ai_executed'] := True
    else TaskObj.Add('ai_executed', True);
    if TaskObj.IndexOfName('ai_last_error') >= 0 then TaskObj.Delete('ai_last_error');

    { Subtarefas: inseridas logo após os descendentes atuais da tarefa }
    J := 0;
    if (SubArr <> nil) and (SubArr.Count > 0) then
    begin
      InsertAt := LastDescendantIndex(Idx) + 1;
      for I := 0 to SubArr.Count - 1 do
      begin
        if not (SubArr.Items[I] is TJSONObject) then Continue;
        if J >= 8 then Break;
        SubObj := SubArr.Objects[I];
        SubTitle := Trim(SubObj.Get('title', ''));
        if SubTitle = '' then Continue;
        Priority := LowerCase(Trim(SubObj.Get('priority', 'normal')));
        if (Priority <> 'alta') and (Priority <> 'baixa') then Priority := 'normal';
        NewID := NextTaskID;
        FService.Tasks.AddTask(SubTitle, SubObj.Get('description', ''), Priority,
          FService.Tasks.Tasks.Objects[Idx].Get('responsible_profile', ''), 'AI Agent', 2);
        { AddTask anexa no fim com ID baseado em Count; corrige ID e posição }
        TaskObj := FService.Tasks.Tasks.Objects[FService.Tasks.Tasks.Count - 1];
        TaskObj.Strings['id'] := NewID;
        TaskObj.Strings['acceptance_criteria'] := SubObj.Get('acceptance_criteria', '');
        TaskObj.Strings['status'] := 'confirmed';
        if TaskObj.IndexOfName('level') >= 0 then TaskObj.Integers['level'] := Level + 1
        else TaskObj.Add('level', Level + 1);
        TaskObj.Add('parent_id', ATaskID);
        NewAffected := SafeGetArray(SubObj, 'files_affected');
        if NewAffected <> nil then
        begin
          Affected := EnsureArray(TaskObj, 'files_affected');
          for Written2 := 0 to NewAffected.Count - 1 do
            if (NewAffected.Items[Written2].JSONType = jtString) and
              NormalizeProjectRelativePath(Root, NewAffected.Strings[Written2], RelPath, ParseError) then
              Affected.Add(RelPath);
        end;
        FService.Tasks.Tasks.Extract(FService.Tasks.Tasks.Count - 1);
        FService.Tasks.Tasks.Insert(InsertAt, TaskObj);
        Inc(InsertAt);
        Inc(J);
        OrchLog('  + subtarefa ' + NewID + ': ' + SubTitle);
      end;
    end;

    if J = 0 then
    begin
      { Sem subtarefas: tarefa concluída (ou parcial, aguardando nova rodada) }
      if (Status = 'partial') and (Written > 0) then
      begin
        RegisterTaskFailure(ATaskID, 'IA informou conclusão parcial: ' + Summary);
        AMessage := Format('%d arquivo(s) gravado(s); tarefa parcial.', [Written]);
      end
      else
      begin
        { Validação obrigatória: a tarefa só é concluída depois de validada. }
        FConsecutiveFailures := 0;
        TaskObj := FService.Tasks.Tasks.Objects[TaskIndexByID(ATaskID)];
        if Trim(Obj.Get('validation_command', '')) <> '' then
        begin
          if TaskObj.IndexOfName('validation_command') >= 0 then
            TaskObj.Strings['validation_command'] := Trim(Obj.Get('validation_command', ''))
          else
            TaskObj.Add('validation_command', Trim(Obj.Get('validation_command', '')));
        end;
        TaskObj.Strings['status'] := 'review';
        OrchLog('● ' + ATaskID + ' executada. ' + Summary);
        AMessage := Format('%d arquivo(s) gravado(s); tarefa em validação.', [Written]);
        FService.Save;
        StartValidation(ATaskID, False);
      end;
    end
    else
    begin
      FConsecutiveFailures := 0;
      AMessage := Format('%d arquivo(s) gravado(s); %d subtarefa(s) criada(s).', [Written, J]);
    end;
    CalculateWBS(FService.Tasks.Tasks);
    if not FService.Save then
      OrchLog('  ! erro ao salvar o projeto: ' + FService.LastError);
    Refresh;
    Result := True;
  finally
    ValidPaths.Free;
    ValidContents.Free;
    Obj.Free;
  end;
end;

procedure TMNoteTasksPanel.RunNextTask;
var
  Idx, RevIdx: Integer;
begin
  if FValidating then Exit;
  Idx := NextExecutableTaskIndex;
  RevIdx := NextRevalidationIndex;
  { Segue a ordem do plano: revalida antes de executar o que vem depois. }
  if (RevIdx >= 0) and ((Idx < 0) or (RevIdx < Idx)) then
  begin
    OrchLog('↻ Revalidando ' + FService.Tasks.Tasks.Objects[RevIdx].Get('id', '') +
      ' ' + FService.Tasks.Tasks.Objects[RevIdx].Get('title', ''));
    StartValidation(FService.Tasks.Tasks.Objects[RevIdx].Get('id', ''), False);
    Exit;
  end;
  if (Idx < 0) and FAutoRun and (FFinalAttempts < 3) and (ProjectRootDir <> '') then
  begin
    { Validação final obrigatória: compila e roda os testes do projeto. }
    Inc(FFinalAttempts);
    OrchLog('▶ Validação final do projeto (compilação e testes)...');
    StartValidation('', True);
    Exit;
  end;
  if Idx < 0 then
  begin
    if FAutoRun then
      OrchLog('■ Execução automática finalizada: não há tarefas pendentes executáveis.');
    FAutoRun := False;
    RefreshOrchestrator;
    if not FAutoRunStartedQuietly then
      MessageDlg('Orquestrador', 'Não há tarefas pendentes executáveis.', mtInformation, [mbOK], 0);
    Exit;
  end;
  if not StartTaskExecution(Idx) then
    StopAutoRun('não foi possível iniciar a tarefa');
end;

procedure TMNoteTasksPanel.AutoRunAsync(Data: PtrInt);
begin
  if not FAutoRun then Exit;
  Inc(FAutoRunSteps);
  if FAutoRunSteps > MaxAutoRunSteps then
  begin
    StopAutoRun('limite de ' + IntToStr(MaxAutoRunSteps) + ' execuções atingido');
    Exit;
  end;
  FAutoRunStartedQuietly := True;
  RunNextTask;
end;

procedure TMNoteTasksPanel.ContinueAutoRun;
begin
  RefreshOrchestrator;
  { Com validação em andamento, quem continua é ValidationDone. }
  if FValidating then Exit;
  if FAutoRun then
    Application.QueueAsyncCall(@AutoRunAsync, 0);
end;

procedure TMNoteTasksPanel.StopAutoRun(const AReason: string);
begin
  if FAutoRun then
    OrchLog('■ Execução automática interrompida: ' + AReason);
  FAutoRun := False;
  RefreshOrchestrator;
end;

procedure TMNoteTasksPanel.OrchestratorAutoRunClick(Sender: TObject);
var
  Warning: string;
begin
  if not EnsureProjectOpen then Exit;
  if FAutoRun then Exit;
  if (FService.Tasks.Tasks = nil) or (FService.Tasks.Tasks.Count = 0) then
  begin
    MessageDlg('Orquestrador', 'Nenhuma tarefa cadastrada. Execute o Passo 2 para gerar o plano EAP.',
      mtInformation, [mbOK], 0);
    Exit;
  end;
  Warning := ManagementBudgetWarning;
  if Warning <> '' then
  begin
    OrchLog('! ' + Warning);
    if MessageDlg('Orquestrador', Warning + LineEnding + LineEnding + 'Continuar mesmo assim?',
      mtWarning, [mbYes, mbNo], 0) <> mrYes then Exit;
  end;
  if MessageDlg('Orquestrador',
    'A IA vai executar as tarefas em sequência: tarefas principais geram subtarefas, ' +
    'e as subtarefas gravam arquivos na pasta do projeto (com backup em .mnote/backup).' +
    LineEnding + LineEnding + 'Pasta: ' + ProjectRootDir + LineEnding + LineEnding +
    'Deseja iniciar a execução automática?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  FAutoRun := True;
  FAutoRunSteps := 0;
  FConsecutiveFailures := 0;
  FFinalAttempts := 0;
  FAutoRunStartedQuietly := True;
  OrchLog('▶ Execução automática iniciada.');
  RunNextTask;
end;

procedure TMNoteTasksPanel.OrchestratorStopClick(Sender: TObject);
begin
  StopAutoRun('interrompida pelo usuário (a tarefa em andamento termina normalmente)');
end;


{ ===================== Servidores & Alvos ===================== }

procedure TMNoteTasksPanel.BuildServersTab;
var
  TopPnl: TPanel;
  Btn: TButton;
  Lbl: TLabel;
begin
  FServersTab := TTabSheet.Create(Self);
  FServersTab.PageControl := FPages;
  FServersTab.Caption := 'Servidores';

  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := FServersTab; TopPnl.Align := alTop; TopPnl.Height := 34; TopPnl.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '+ Servidor'; Btn.Left := 8; Btn.Top := 4; Btn.Width := 85;
  Btn.OnClick := @AddServerClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := '+ Alvo'; Btn.Left := 98; Btn.Top := 4; Btn.Width := 70;
  Btn.OnClick := @AddServerTargetClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Editar'; Btn.Left := 172; Btn.Top := 4; Btn.Width := 60;
  Btn.OnClick := @EditServerClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPnl; Btn.Caption := 'Excluir'; Btn.Left := 236; Btn.Top := 4; Btn.Width := 60;
  Btn.OnClick := @DeleteServerClick;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := FServersTab; Lbl.Align := alBottom; Lbl.BorderSpacing.Around := 6;
  Lbl.WordWrap := True;
  Lbl.Caption := 'Servidores e alvos (pasta web, banco, serviço) onde o projeto é implantado. ' +
    'São enviados à IA ao executar tarefas, para que scripts de infraestrutura usem os caminhos corretos. ' +
    'Senhas não são guardadas no projeto.';

  FlvServers := TListView.Create(Self);
  FlvServers.Parent := FServersTab;
  FlvServers.Align := alClient;
  FlvServers.ViewStyle := vsReport;
  FlvServers.ReadOnly := True;
  FlvServers.RowSelect := True;
  FlvServers.OnDblClick := @EditServerClick;
  AddColumn(FlvServers, 'Servidor', 130);
  AddColumn(FlvServers, 'Porta', 45);
  AddColumn(FlvServers, 'Usuário', 80);
  AddColumn(FlvServers, 'Alvo', 80);
  AddColumn(FlvServers, 'Tipo', 100);
  AddColumn(FlvServers, 'Caminho', 180);
  AddColumn(FlvServers, 'Foco (IA)', 300);
end;

function TMNoteTasksPanel.ServersArray(ACreate: Boolean): TJSONArray;
begin
  if ACreate then
    Result := EnsureArray(FService.Project.ProjectData, 'ssh_servers')
  else
    Result := SafeGetArray(FService.Project.ProjectData, 'ssh_servers');
end;

procedure TMNoteTasksPanel.RefreshServers;
var
  Arr, Targets: TJSONArray;
  I, J: Integer;
  Srv, Tgt: TJSONObject;
  Item: TListItem;
begin
  if FlvServers = nil then Exit;
  FlvServers.Items.BeginUpdate;
  try
    FlvServers.Items.Clear;
    Arr := ServersArray(False);
    if Arr = nil then Exit;
    for I := 0 to Arr.Count - 1 do
    begin
      if not (Arr.Items[I] is TJSONObject) then Continue;
      Srv := Arr.Objects[I];
      Item := FlvServers.Items.Add;
      Item.Caption := Srv.Get('host', '');
      Item.SubItems.Add(IntToStr(Srv.Get('port', 22)));
      Item.SubItems.Add(Srv.Get('user', ''));
      Item.SubItems.Add('');
      Item.SubItems.Add('(servidor)');
      Item.SubItems.Add('');
      Item.SubItems.Add(Srv.Get('focus', ''));
      Item.Data := Pointer(PtrInt(I * 1000));
      Targets := SafeGetArray(Srv, 'targets');
      if Targets <> nil then
        for J := 0 to Targets.Count - 1 do
          if Targets.Items[J] is TJSONObject then
          begin
            Tgt := Targets.Objects[J];
            Item := FlvServers.Items.Add;
            Item.Caption := '   └ ' + Srv.Get('host', '');
            Item.SubItems.Add('');
            Item.SubItems.Add('');
            Item.SubItems.Add(Tgt.Get('name', ''));
            Item.SubItems.Add(Tgt.Get('type', ''));
            Item.SubItems.Add(Tgt.Get('path', ''));
            Item.SubItems.Add(Tgt.Get('focus', ''));
            Item.Data := Pointer(PtrInt(I * 1000 + J + 1));
          end;
    end;
  finally
    FlvServers.Items.EndUpdate;
  end;
end;

function TMNoteTasksPanel.SelectedServerRef(out AServer, ATarget: Integer): Boolean;
var
  Code: PtrInt;
begin
  AServer := -1;
  ATarget := -1;
  Result := (FlvServers <> nil) and (FlvServers.Selected <> nil);
  if not Result then Exit;
  Code := PtrInt(FlvServers.Selected.Data);
  AServer := Code div 1000;
  ATarget := (Code mod 1000) - 1;
end;

procedure TMNoteTasksPanel.AddServerClick(Sender: TObject);
var
  Host, Port, User, Focus: string;
  Srv: TJSONObject;
  P: Integer;
begin
  if not EnsureProjectOpen then Exit;
  Host := ''; Port := '22'; User := ''; Focus := '';
  if not InputQuery('Novo servidor', 'Host / IP:', Host) or (Trim(Host) = '') then Exit;
  if not InputQuery('Novo servidor', 'Porta SSH:', Port) then Exit;
  if not InputQuery('Novo servidor', 'Usuário:', User) then Exit;
  if not InputQuery('Novo servidor', 'Foco / descrição do servidor (para a IA):', Focus) then Exit;
  P := StrToIntDef(Trim(Port), 22);
  Srv := TJSONObject.Create(['profile_name', Trim(User) + '@' + Trim(Host),
    'host', Trim(Host), 'port', P, 'user', Trim(User), 'auth', 0, 'key_file', '',
    'focus', Trim(Focus), 'targets', TJSONArray.Create]);
  ServersArray(True).Add(Srv);
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.AddServerTargetClick(Sender: TObject);
var
  S, T: Integer;
  TgtName, Kind, Path, Focus: string;
  Srv: TJSONObject;
begin
  if not SelectedServerRef(S, T) then
  begin
    MessageDlg('Servidores', 'Selecione o servidor que receberá o alvo.', mtInformation, [mbOK], 0);
    Exit;
  end;
  Srv := ServersArray(False).Objects[S];
  TgtName := ''; Kind := 'Pasta Web'; Path := ''; Focus := '';
  if not InputQuery('Novo alvo em ' + Srv.Get('host', ''), 'Nome do alvo:', TgtName) or (Trim(TgtName) = '') then Exit;
  if not InputQuery('Novo alvo', 'Tipo (Pasta Web, Serviço / Daemon, Banco de Dados, API / Backend, Outro):', Kind) then Exit;
  if not InputQuery('Novo alvo', 'Caminho / identificação no servidor:', Path) then Exit;
  if not InputQuery('Novo alvo', 'Foco / descrição (para a IA):', Focus) then Exit;
  EnsureArray(Srv, 'targets').Add(TJSONObject.Create(['name', Trim(TgtName), 'type', Trim(Kind),
    'path', Trim(Path), 'focus', Trim(Focus)]));
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.EditServerClick(Sender: TObject);
var
  S, T: Integer;
  Obj: TJSONObject;
  Host, Port, User, TgtName, Kind, Path, Focus: string;
begin
  if not SelectedServerRef(S, T) then Exit;
  Obj := ServersArray(False).Objects[S];
  if T < 0 then
  begin
    Host := Obj.Get('host', ''); Port := IntToStr(Obj.Get('port', 22));
    User := Obj.Get('user', ''); Focus := Obj.Get('focus', '');
    if not InputQuery('Editar servidor', 'Host / IP:', Host) or (Trim(Host) = '') then Exit;
    if not InputQuery('Editar servidor', 'Porta SSH:', Port) then Exit;
    if not InputQuery('Editar servidor', 'Usuário:', User) then Exit;
    if not InputQuery('Editar servidor', 'Foco / descrição (para a IA):', Focus) then Exit;
    Obj.Strings['host'] := Trim(Host);
    Obj.Integers['port'] := StrToIntDef(Trim(Port), 22);
    Obj.Strings['user'] := Trim(User);
    Obj.Strings['focus'] := Trim(Focus);
    Obj.Strings['profile_name'] := Trim(User) + '@' + Trim(Host);
  end
  else
  begin
    Obj := SafeGetArray(Obj, 'targets').Objects[T];
    TgtName := Obj.Get('name', ''); Kind := Obj.Get('type', '');
    Path := Obj.Get('path', ''); Focus := Obj.Get('focus', '');
    if not InputQuery('Editar alvo', 'Nome do alvo:', TgtName) or (Trim(TgtName) = '') then Exit;
    if not InputQuery('Editar alvo', 'Tipo:', Kind) then Exit;
    if not InputQuery('Editar alvo', 'Caminho / identificação:', Path) then Exit;
    if not InputQuery('Editar alvo', 'Foco / descrição (para a IA):', Focus) then Exit;
    Obj.Strings['name'] := Trim(TgtName);
    Obj.Strings['type'] := Trim(Kind);
    Obj.Strings['path'] := Trim(Path);
    Obj.Strings['focus'] := Trim(Focus);
  end;
  SaveAndRefresh;
end;

procedure TMNoteTasksPanel.DeleteServerClick(Sender: TObject);
var
  S, T: Integer;
  Arr: TJSONArray;
begin
  if not SelectedServerRef(S, T) then Exit;
  Arr := ServersArray(False);
  if T < 0 then
  begin
    if MessageDlg('Servidores', 'Excluir o servidor ' + Arr.Objects[S].Get('host', '') +
      ' e todos os seus alvos?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    Arr.Delete(S);
  end
  else
  begin
    if MessageDlg('Servidores', 'Excluir o alvo selecionado?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    SafeGetArray(Arr.Objects[S], 'targets').Delete(T);
  end;
  SaveAndRefresh;
end;

function TMNoteTasksPanel.ServersPromptText: string;
var
  Arr, Targets: TJSONArray;
  I, J: Integer;
  Srv, Tgt: TJSONObject;
begin
  Result := '';
  Arr := ServersArray(False);
  if Arr = nil then Exit;
  for I := 0 to Arr.Count - 1 do
  begin
    if not (Arr.Items[I] is TJSONObject) then Continue;
    Srv := Arr.Objects[I];
    Result := Result + '- Servidor ' + Srv.Get('host', '') + ':' + IntToStr(Srv.Get('port', 22)) +
      ' (usuário ' + Srv.Get('user', '') + '): ' + Srv.Get('focus', '') + LineEnding;
    Targets := SafeGetArray(Srv, 'targets');
    if Targets <> nil then
      for J := 0 to Targets.Count - 1 do
        if Targets.Items[J] is TJSONObject then
        begin
          Tgt := Targets.Objects[J];
          Result := Result + '    alvo "' + Tgt.Get('name', '') + '" [' + Tgt.Get('type', '') + '] ' +
            Tgt.Get('path', '') + ' — ' + Tgt.Get('focus', '') + LineEnding;
        end;
  end;
end;

{ ---- API para ações da IA ---- }

function TMNoteTasksPanel.AIHasProject: Boolean;
begin
  Result := (FService <> nil) and (Trim(FService.FileName) <> '');
end;

function TMNoteTasksPanel.AIListTasks(const AStatus: string;
  AMax: Integer): TJSONArray;
var
  Arr: TJSONArray;
  Task, Item: TJSONObject;
  I, P: Integer;
  Status: string;
begin
  Result := TJSONArray.Create;
  if not AIHasProject then Exit;
  Arr := FService.Tasks.Tasks;
  if Arr = nil then Exit;
  if AMax <= 0 then AMax := 200;
  for I := 0 to Arr.Count - 1 do
  begin
    if not (Arr.Items[I] is TJSONObject) then Continue;
    Task := Arr.Objects[I];
    Status := Task.Get('status', 'draft');
    if (Trim(AStatus) <> '') and not SameText(Status, Trim(AStatus)) then
      Continue;
    Item := TJSONObject.Create;
    Item.Add('id', Task.Get('id', ''));
    Item.Add('wbs', Task.Get('wbs', ''));
    Item.Add('title', Task.Get('title', ''));
    Item.Add('status', Status);
    Item.Add('level', TaskLevelOf(Task));
    P := ParentTaskIndex(I);
    if P >= 0 then Item.Add('parent_id', Arr.Objects[P].Get('id', ''))
    else Item.Add('parent_id', '');
    Item.Add('progress_percent', Task.Get('progress_percent', 0));
    Item.Add('has_subtasks', LastDescendantIndex(I) > I);
    Result.Add(Item);
    if Result.Count >= AMax then Break;
  end;
end;

function AIStringList(AParams: TJSONObject; const AName: string): TJSONArray;
var
  Value: TJSONData;
  Parts: TStringList;
  I: Integer;
begin
  Result := TJSONArray.Create;
  Value := AParams.Find(AName);
  if Value = nil then Exit;
  if Value is TJSONArray then
  begin
    for I := 0 to TJSONArray(Value).Count - 1 do
      if TJSONArray(Value).Items[I].JSONType = jtString then
        Result.Add(TJSONArray(Value).Strings[I]);
  end
  else if Value.JSONType = jtString then
  begin
    Parts := TStringList.Create;
    try
      Parts.StrictDelimiter := True;
      Parts.Delimiter := ',';
      Parts.DelimitedText := Value.AsString;
      for I := 0 to Parts.Count - 1 do
        if Trim(Parts[I]) <> '' then Result.Add(Trim(Parts[I]));
    finally
      Parts.Free;
    end;
  end;
end;

function AIParamString(AParams: TJSONObject; const AName,
  ADefault: string): string;
var
  Value: TJSONData;
begin
  Result := ADefault;
  Value := AParams.Find(AName);
  if (Value <> nil) and (Value.JSONType in [jtString, jtNumber]) then
    Result := Value.AsString;
end;

function AIParamInt(AParams: TJSONObject; const AName: string;
  ADefault: Integer): Integer;
var
  Value: TJSONData;
begin
  Result := ADefault;
  Value := AParams.Find(AName);
  if Value = nil then Exit;
  if Value.JSONType = jtNumber then Result := Value.AsInteger
  else if Value.JSONType = jtString then
    Result := StrToIntDef(Value.AsString, ADefault);
end;

procedure AISetString(ATask: TJSONObject; const AName, AValue: string);
begin
  if ATask.IndexOfName(AName) >= 0 then ATask.Delete(AName);
  ATask.Add(AName, AValue);
end;

procedure AISetInteger(ATask: TJSONObject; const AName: string; AValue: Integer);
begin
  if ATask.IndexOfName(AName) >= 0 then ATask.Delete(AName);
  ATask.Add(AName, AValue);
end;

function TMNoteTasksPanel.AICreateTask(AParams: TJSONObject;
  out ATask: TJSONObject; out AError: string): Boolean;
var
  Arr: TJSONArray;
  Task, Origin: TJSONObject;
  ParentID, Title, Priority, ID: string;
  ParentIndex, InsertAt, Level, Hours: Integer;
begin
  Result := False;
  ATask := nil;
  AError := '';
  if not AIHasProject then
  begin
    AError := 'Nenhum projeto MNote2 aberto. Use CreateProject antes de criar tarefas.';
    Exit;
  end;
  Title := Trim(AIParamString(AParams, 'title', ''));
  if Title = '' then
  begin
    AError := 'title é obrigatório.';
    Exit;
  end;
  Arr := FService.Tasks.Tasks;
  ParentID := Trim(AIParamString(AParams, 'parent_id', ''));
  Level := 1;
  InsertAt := Arr.Count;
  if ParentID <> '' then
  begin
    ParentIndex := TaskIndexByID(ParentID);
    if ParentIndex < 0 then
    begin
      AError := 'Tarefa pai não encontrada: ' + ParentID;
      Exit;
    end;
    Level := TaskLevelOf(Arr.Objects[ParentIndex]) + 1;
    InsertAt := LastDescendantIndex(ParentIndex) + 1;
  end;
  Priority := LowerCase(Trim(AIParamString(AParams, 'priority', 'normal')));
  if Priority = '' then Priority := 'normal';
  Hours := AIParamInt(AParams, 'estimated_hours', 1);
  if Hours < 0 then Hours := 0;
  ID := NextTaskID;
  Origin := TJSONObject.Create(['source', 'ai_action',
    'created_at', FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now)]);
  Task := TJSONObject.Create([
    'id', ID, 'epic_id', 'E001', 'title', Title,
    'description', AIParamString(AParams, 'description', ''),
    'acceptance_criteria', AIParamString(AParams, 'acceptance_criteria', ''),
    'priority', Priority, 'status', 'draft', 'dependency_type', 'serial',
    'dependencies', TJSONArray.Create, 'can_run_in_parallel', False,
    'estimated_hours', TJSONObject.Create(['intern', Hours * 2,
      'junior', Hours, 'mid_level', Hours, 'senior', Hours]),
    'suggested_skill_level', 'mid_level', 'assigned_skill_level', 'mid_level',
    'assigned_to', '', 'responsible_profile', 'DEV',
    'estimated_duration_days', 1, 'deliverable', '',
    'notes', AIParamString(AParams, 'notes', ''),
    'progress_percent', 0, 'revision_created', 1, 'revision_updated', 1,
    'long_description', '',
    'files_affected', AIStringList(AParams, 'files_affected'),
    'must_not_do', TJSONArray.Create, 'commits', TJSONArray.Create,
    'exclusive_files', TJSONArray.Create, 'origin', Origin,
    'level', Level]);
  if InsertAt >= Arr.Count then Arr.Add(Task)
  else Arr.Insert(InsertAt, Task);
  CalculateWBS(Arr);
  if not FService.Save then
  begin
    AError := 'Tarefa criada, mas o projeto não pôde ser salvo: ' +
      FService.LastError;
    Refresh;
    Exit;
  end;
  Refresh;
  ShowTasksTab;
  ATask := Task;
  Result := True;
end;

function TMNoteTasksPanel.AIUpdateTask(AParams: TJSONObject;
  out ATask: TJSONObject; out AError: string): Boolean;
var
  Task: TJSONObject;
  Index: Integer;
  ID, Status: string;
begin
  Result := False;
  ATask := nil;
  AError := '';
  if not AIHasProject then
  begin
    AError := 'Nenhum projeto MNote2 aberto.';
    Exit;
  end;
  ID := Trim(AIParamString(AParams, 'id', ''));
  Index := TaskIndexByID(ID);
  if Index < 0 then
  begin
    AError := 'Tarefa não encontrada: ' + ID;
    Exit;
  end;
  Task := FService.Tasks.Tasks.Objects[Index];
  if AParams.Find('title') <> nil then
    AISetString(Task, 'title', AIParamString(AParams, 'title', ''));
  if AParams.Find('description') <> nil then
    AISetString(Task, 'description', AIParamString(AParams, 'description', ''));
  if AParams.Find('acceptance_criteria') <> nil then
    AISetString(Task, 'acceptance_criteria',
      AIParamString(AParams, 'acceptance_criteria', ''));
  if AParams.Find('notes') <> nil then
    AISetString(Task, 'notes', AIParamString(AParams, 'notes', ''));
  if AParams.Find('progress_percent') <> nil then
    AISetInteger(Task, 'progress_percent',
      AIParamInt(AParams, 'progress_percent', 0));
  if AParams.Find('files_affected') <> nil then
  begin
    if Task.IndexOfName('files_affected') >= 0 then Task.Delete('files_affected');
    Task.Add('files_affected', AIStringList(AParams, 'files_affected'));
  end;
  if AParams.Find('status') <> nil then
  begin
    Status := LowerCase(Trim(AIParamString(AParams, 'status', '')));
    if (Status <> 'draft') and (Status <> 'confirmed') and
      (Status <> 'in_progress') and (Status <> 'review') and
      (Status <> 'completed') and (Status <> 'blocked') and
      (Status <> 'canceled') then
    begin
      AError := 'status inválido: ' + Status;
      Exit;
    end;
    AISetString(Task, 'status', Status);
    if Status = 'completed' then
    begin
      AISetInteger(Task, 'progress_percent', 100);
      RollUpParents(Index);
    end;
  end;
  AISetInteger(Task, 'revision_updated', Task.Get('revision_updated', 0) + 1);
  if not FService.Save then
  begin
    AError := 'Tarefa alterada, mas o projeto não pôde ser salvo: ' +
      FService.LastError;
    Refresh;
    Exit;
  end;
  Refresh;
  ATask := Task;
  Result := True;
end;

{ ===================== Validação obrigatória ===================== }

procedure TMNoteTasksPanel.StartValidation(const ATaskID: string; AFinal: Boolean);
var
  Files: TStringList;
  Task: TJSONObject;
  Arr: TJSONArray;
  I, Idx: Integer;
  Command: string;
begin
  if FValidating then Exit;
  Files := TStringList.Create;
  try
    Command := '';
    if not AFinal then
    begin
      Idx := TaskIndexByID(ATaskID);
      if Idx < 0 then Exit;
      Task := FService.Tasks.Tasks.Objects[Idx];
      Arr := SafeGetArray(Task, 'files_affected');
      if Arr <> nil then
        for I := 0 to Arr.Count - 1 do
          if Arr.Items[I].JSONType = jtString then Files.Add(Arr.Strings[I]);
      Command := Task.Get('validation_command', '');
      OrchLog('  validando ' + ATaskID + ' (' + IntToStr(Files.Count) + ' arquivo(s)' +
        IfThen(Command <> '', '; comando: ' + Command, '') + ')...');
    end;
    FValidating := True;
    RefreshOrchestrator;
    FValidator := TMNoteTaskValidator.Create(ProjectRootDir, ATaskID, Files,
      Command, AFinal, @ValidationDone);
    FValidator.Start;
  finally
    Files.Free;
  end;
end;

procedure TMNoteTasksPanel.MarkRevalidationFrom(AIndex: Integer; AExceptIndex: Integer);
var
  I: Integer;
  Task: TJSONObject;
begin
  if AIndex < 0 then AIndex := 0;
  for I := AIndex to FService.Tasks.Tasks.Count - 1 do
  begin
    if I = AExceptIndex then Continue;
    Task := FService.Tasks.Tasks.Objects[I];
    if not SameText(Task.Get('status', ''), 'completed') then Continue;
    { Tarefas-mãe são validadas pelos filhos. }
    if LastDescendantIndex(I) > I then Continue;
    if Task.IndexOfName('needs_revalidation') >= 0 then
      Task.Booleans['needs_revalidation'] := True
    else
      Task.Add('needs_revalidation', True);
  end;
end;

function TMNoteTasksPanel.NextRevalidationIndex: Integer;
var
  I: Integer;
begin
  Result := -1;
  if FService.Tasks.Tasks = nil then Exit;
  for I := 0 to FService.Tasks.Tasks.Count - 1 do
    if FService.Tasks.Tasks.Objects[I].Get('needs_revalidation', False) then
      Exit(I);
end;

function TMNoteTasksPanel.InsertFixTask(AAfterIndex: Integer; const ATitle,
  ADescription, AFixFor: string; AFiles: TJSONArray; ALevel: Integer;
  const AParentID: string): string;
var
  Params: TJSONObject;
  Task: TJSONObject;
  Error: string;
  NewIndex, InsertAt: Integer;
begin
  Result := '';
  Params := TJSONObject.Create;
  try
    Params.Add('title', ATitle);
    Params.Add('description', ADescription);
    Params.Add('acceptance_criteria', 'A validação automática passa sem erros.');
    Params.Add('priority', 'alta');
    if AFiles <> nil then Params.Add('files_affected', AFiles.Clone);
    if not AICreateTask(Params, Task, Error) then
    begin
      OrchLog('  ! não foi possível criar a tarefa de correção: ' + Error);
      Exit;
    end;
  finally
    Params.Free;
  end;
  Result := Task.Get('id', '');
  { Posiciona logo após a tarefa que falhou, no mesmo nível. }
  NewIndex := TaskIndexByID(Result);
  FService.Tasks.Tasks.Extract(NewIndex);
  if AAfterIndex >= 0 then
    InsertAt := LastDescendantIndex(AAfterIndex) + 1
  else
    InsertAt := FService.Tasks.Tasks.Count;
  if InsertAt > FService.Tasks.Tasks.Count then InsertAt := FService.Tasks.Tasks.Count;
  FService.Tasks.Tasks.Insert(InsertAt, Task);
  Task.Integers['level'] := ALevel;
  if AParentID <> '' then Task.Add('parent_id', AParentID);
  if AFixFor <> '' then Task.Add('fix_for', AFixFor);
  Task.Strings['status'] := 'confirmed';
  CalculateWBS(FService.Tasks.Tasks);
  OrchLog('  + tarefa de correção ' + Result + ': ' + ATitle);
end;

procedure TMNoteTasksPanel.HandleValidationFailure(AIndex: Integer;
  const AOutput: string);
var
  Task, Other: TJSONObject;
  Arr: TJSONArray;
  I, J, RelatedIndex, Redo: Integer;
  ID, FileName, FixID, Reason: string;
begin
  Task := FService.Tasks.Tasks.Objects[AIndex];
  ID := Task.Get('id', '');
  Reason := Copy(AOutput, 1, 2500);
  { 1) Tarefa de correção (ou parte dela) que falhou: tenta de novo, com
       limite de tentativas; nunca cria correção de correção. }
  if InFixChain(Task) then
  begin
    Task.Strings['status'] := 'confirmed';
    RegisterTaskFailure(ID, 'validação falhou: ' + Reason);
    Exit;
  end;
  { 2) A falha aponta para arquivo de uma tarefa já executada: refaz aquela
       tarefa e revalida tudo o que veio depois dela. }
  RelatedIndex := -1;
  for I := 0 to AIndex - 1 do
  begin
    Other := FService.Tasks.Tasks.Objects[I];
    if not SameText(Other.Get('status', ''), 'completed') then Continue;
    Arr := SafeGetArray(Other, 'files_affected');
    if Arr = nil then Continue;
    for J := 0 to Arr.Count - 1 do
      if Arr.Items[J].JSONType = jtString then
      begin
        FileName := ExtractFileName(StringReplace(Arr.Strings[J], '/', PathDelim, [rfReplaceAll]));
        if (FileName <> '') and (Pos(FileName, AOutput) > 0) and
          not TaskDeclaresFile(Task, Arr.Strings[J]) then
        begin
          RelatedIndex := I;
          Break;
        end;
      end;
    if RelatedIndex >= 0 then Break;
  end;
  if RelatedIndex >= 0 then
  begin
    Other := FService.Tasks.Tasks.Objects[RelatedIndex];
    Redo := Other.Get('redo_count', 0);
    if Redo < 2 then
    begin
      if Other.IndexOfName('redo_count') >= 0 then Other.Integers['redo_count'] := Redo + 1
      else Other.Add('redo_count', Redo + 1);
      if Other.IndexOfName('ai_last_error') >= 0 then
        Other.Strings['ai_last_error'] := 'Refazer: a validação de ' + ID + ' falhou por causa desta tarefa: ' + Reason
      else
        Other.Add('ai_last_error', 'Refazer: a validação de ' + ID + ' falhou por causa desta tarefa: ' + Reason);
      if Other.IndexOfName('ai_attempts') >= 0 then Other.Integers['ai_attempts'] := 0;
      FService.ApplyTaskAction(Other.Get('id', ''), 'AI Agent', taReopenTask,
        'Falha detectada na validação de ' + ID, '');
      OrchLog('  ↺ ' + ID + ' falhou por causa de ' + Other.Get('id', '') +
        ' (já executada): ela será refeita e as tarefas seguintes revalidadas.');
      { A tarefa atual fica em revisão e será revalidada depois da refeita. }
      Task.Strings['status'] := 'completed';
      MarkRevalidationFrom(RelatedIndex + 1);
      Exit;
    end;
  end;
  { 3) Cria a tarefa de correção logo depois da tarefa que falhou. }
  FixID := InsertFixTask(AIndex, 'Corrigir ' + ID + ': ' + Task.Get('title', ''),
    'A validação automática da tarefa ' + ID + ' (' + Task.Get('title', '') +
    ') falhou. Corrija os arquivos para que a validação passe, sem quebrar o que já funciona.' +
    LineEnding + 'Saída da validação:' + LineEnding + Reason,
    ID, SafeGetArray(Task, 'files_affected'), TaskLevelOf(Task),
    Task.Get('parent_id', ''));
  if FixID <> '' then
  begin
    AIndex := TaskIndexByID(ID);
    Task := FService.Tasks.Tasks.Objects[AIndex];
    Task.Strings['status'] := 'review';
    if Task.IndexOfName('awaiting_fix') >= 0 then Task.Strings['awaiting_fix'] := FixID
    else Task.Add('awaiting_fix', FixID);
  end
  else
    RegisterTaskFailure(ID, 'validação falhou: ' + Reason);
end;

procedure TMNoteTasksPanel.ValidationDone(Sender: TObject);
var
  V: TMNoteTaskValidator;
  ID, Output, OrigID, NewID: string;
  Passed, Final, NoTests: Boolean;
  Idx, OrigIdx: Integer;
  Task, Orig, Data: TJSONObject;
begin
  V := TMNoteTaskValidator(Sender);
  ID := V.TaskID;
  Output := V.OutputText;
  Passed := V.Passed;
  Final := V.Final;
  NoTests := V.NoTests;
  FValidator := nil;
  FValidating := False;
  if Trim(Output) <> '' then OrchLog(TrimRight(Output));
  if Final then
  begin
    if NoTests then
    begin
      Data := FService.Project.ProjectData;
      if not Data.Get('ai_tests_task_created', False) then
      begin
        Data.Add('ai_tests_task_created', True);
        NewID := InsertFixTask(-1, 'Criar testes automatizados do projeto',
          'O teste e a validação são obrigatórios. Crie testes automatizados que ' +
          'cubram os critérios de aceite das tarefas (Python: pasta tests/ com unittest ou pytest; ' +
          'Lazarus: projeto de testes *test*.lpi; Node: script "test" no package.json). ' +
          'Os testes devem rodar sem interação do usuário.', '', nil, 1, '');
        OrchLog('✖ Projeto sem testes automatizados: criada a tarefa ' + NewID + '.');
        FFinalAttempts := 0;
      end
      else
      begin
        OrchLog('✖ O projeto continua sem testes automatizados detectáveis; revise a tarefa de testes.');
        FAutoRun := False;
      end;
    end
    else if Passed then
    begin
      OrchLog('✔ Projeto validado: compilação e testes passaram.');
      FAutoRun := False;
    end
    else
      InsertFixTask(-1, 'Corrigir falhas da validação final do projeto',
        'A validação final (compilação e testes automatizados) falhou. ' +
        'Corrija o código (ou o teste, se o teste estiver errado) até tudo passar.' +
        LineEnding + 'Saída:' + LineEnding + Copy(Output, 1, 3000), 'final', nil, 1, '');
  end
  else
  begin
    Idx := TaskIndexByID(ID);
    if Idx >= 0 then
    begin
      Task := FService.Tasks.Tasks.Objects[Idx];
      if Task.IndexOfName('needs_revalidation') >= 0 then Task.Delete('needs_revalidation');
      if Passed then
      begin
        if Task.IndexOfName('validated_at') >= 0 then
          Task.Strings['validated_at'] := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now)
        else
          Task.Add('validated_at', FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
        if not SameText(Task.Get('status', ''), 'completed') then
          EnsureTaskStatus(ID, 'completed');
        OrchLog('✔ ' + ID + ' validada e concluída.');
        RollUpParents(TaskIndexByID(ID));
        { Correção aprovada: a tarefa original e as seguintes são revalidadas. }
        OrigID := Task.Get('fix_for', '');
        if OrigID <> '' then
        begin
          OrigIdx := TaskIndexByID(OrigID);
          if OrigIdx >= 0 then
          begin
            Orig := FService.Tasks.Tasks.Objects[OrigIdx];
            if Orig.IndexOfName('awaiting_fix') >= 0 then Orig.Delete('awaiting_fix');
            Orig.Strings['status'] := 'completed';
            MarkRevalidationFrom(OrigIdx, TaskIndexByID(ID));
            OrchLog('  ' + OrigID + ' e as tarefas seguintes serão revalidadas.');
          end;
        end;
      end
      else
      begin
        OrchLog('✖ ' + ID + ': validação falhou.');
        HandleValidationFailure(Idx, Output);
      end;
    end;
  end;
  CalculateWBS(FService.Tasks.Tasks);
  if not FService.Save then
    OrchLog('  ! erro ao salvar o projeto: ' + FService.LastError);
  Refresh;
  RefreshOrchestrator;
  if FAutoRun then
    Application.QueueAsyncCall(@AutoRunAsync, 0);
end;

{ ===================== Plano decidido pela IA no chat ===================== }

procedure TMNoteTasksPanel.ImportTaskNode(ANode: TJSONObject;
  const AParentID: string; ALevel: Integer; var ACount: Integer);
var
  Params, Task: TJSONObject;
  Error, ID, Validation: string;
  Subs: TJSONArray;
  I: Integer;
begin
  if Trim(ANode.Get('title', '')) = '' then Exit;
  Params := TJSONObject.Create;
  try
    Params.Add('title', ANode.Get('title', ''));
    Params.Add('description', ANode.Get('description', ''));
    Params.Add('acceptance_criteria', ANode.Get('acceptance_criteria', ''));
    Params.Add('priority', ANode.Get('priority', 'normal'));
    if SafeGetArray(ANode, 'files_affected') <> nil then
      Params.Add('files_affected', SafeGetArray(ANode, 'files_affected').Clone);
    if AParentID <> '' then Params.Add('parent_id', AParentID);
    if not AICreateTask(Params, Task, Error) then Exit;
  finally
    Params.Free;
  end;
  ID := Task.Get('id', '');
  Task.Strings['status'] := 'confirmed';
  Validation := Trim(ANode.Get('validation', ''));
  if Validation <> '' then Task.Add('validation', Validation);
  if Trim(ANode.Get('validation_command', '')) <> '' then
    Task.Add('validation_command', Trim(ANode.Get('validation_command', '')));
  if AParentID <> '' then Task.Add('parent_id', AParentID);
  Inc(ACount);
  Subs := SafeGetArray(ANode, 'subtasks');
  if (Subs <> nil) and (ALevel < 3) then
    for I := 0 to Subs.Count - 1 do
      if Subs.Items[I] is TJSONObject then
        ImportTaskNode(Subs.Objects[I], ID, ALevel + 1, ACount);
end;

function TMNoteTasksPanel.ImportTaskTree(ATasks: TJSONArray; out ACount: Integer;
  out AError: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  ACount := 0;
  AError := '';
  if not AIHasProject then
  begin
    AError := 'Nenhum projeto MNote2 aberto. Use CreateProject (ou OpenProject) antes de PlanTasks.';
    Exit;
  end;
  if (ATasks = nil) or (ATasks.Count = 0) then
  begin
    AError := 'tasks está vazio.';
    Exit;
  end;
  for I := 0 to ATasks.Count - 1 do
    if ATasks.Items[I] is TJSONObject then
      ImportTaskNode(ATasks.Objects[I], '', 1, ACount);
  CalculateWBS(FService.Tasks.Tasks);
  if not FService.Save then
  begin
    AError := FService.LastError;
    Exit;
  end;
  Refresh;
  ShowTasksTab;
  OrchLog('▶ Plano da IA: ' + IntToStr(ACount) + ' tarefa(s) criada(s) na ordem indicada.');
  Result := ACount > 0;
  if not Result then AError := 'Nenhuma tarefa válida (title obrigatório).';
end;

procedure TMNoteTasksPanel.StartAutoRunQuiet;
begin
  if FAutoRun then Exit;
  FAutoRun := True;
  FAutoRunSteps := 0;
  FConsecutiveFailures := 0;
  FFinalAttempts := 0;
  FAutoRunStartedQuietly := True;
  OrchLog('▶ Execução automática iniciada (plano aprovado no chat): executar, validar, corrigir.');
  RefreshOrchestrator;
  RunNextTask;
end;

end.
