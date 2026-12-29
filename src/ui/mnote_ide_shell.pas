unit mnote_ide_shell;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, ComCtrls, StdCtrls, Menus, ImgList, SynEdit,
  SynEditTypes, mnote_tool_windows, mnote_language_registry,
  mnote_language_profile;

type
  { TMNoteIDEShell }

  TMNoteIDEShell = class(TComponent)
  private
    FWindowManager: TMNoteToolWindowManager;
    FHost: TWinControl;
    FCenterPanel: TPanel;
    FLeftPanel: TPanel;
    FLeftSplitter: TSplitter;
    FLeftPages: TPageControl;
    FSolutionPage: TTabSheet;
    FFilesPage: TTabSheet;
    FDatabasePage: TTabSheet;
    FRightPanel: TPanel;
    FRightSplitter: TSplitter;
    FRightPages: TPageControl;
    FAIPage: TTabSheet;
    FTasksPage: TTabSheet;
    FPropertiesPage: TTabSheet;
    FChangesPage: TTabSheet;
    FMonitorPage: TTabSheet;
    FComponentsLabPage: TTabSheet;
    FBottomPanel: TPanel;
    FBottomSplitter: TSplitter;
    FBottomPages: TPageControl;
    FPanelHidePopup: TPopupMenu;
    FPopupTargetControl: TControl;
    FPopupTargetTab: TTabSheet;
    FSearchPage: TTabSheet;
    FSearchResultsList: TListView;
    FProblemsPage: TTabSheet;
    FOutputPage: TTabSheet;
    FTerminalPage: TTabSheet;
    FTaskListPage: TTabSheet;
    FProblemsList: TListView;
    FTaskList: TListView;
    FViewMenu: TMenuItem;
    FResetLayoutItem: TMenuItem;
    FViewItems: array[TMNoteToolWindowKind] of TMenuItem;
    FStatusBar: TStatusBar;
    FActiveEditor: TSynEdit;
    FActiveFile: string;
    FActiveLanguage: string;
    FActiveEncoding: string;
    FActiveProject: string;
    FAIState: string;
    function AddInfoPage(APages: TPageControl; const ACaption,
      AMessage: string): TTabSheet;
    procedure AddViewItem(AKind: TMNoteToolWindowKind; const ACaption: string);
    procedure CreateViewMenu(AMainMenu: TMainMenu);
    procedure ViewMenuClick(Sender: TObject);
    procedure ResetLayoutClick(Sender: TObject);
    procedure ToolVisibilityChanged(Sender: TObject;
      AKind: TMNoteToolWindowKind; AVisible: Boolean);
    procedure ActivateToolWindow(AKind: TMNoteToolWindowKind);
    procedure UpdatePanelVisibility;
    procedure PanelHidePopupHandler(Sender: TObject);
    procedure PanelContextPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure CreateStatusBar;
    procedure EditorStatusChanged(Sender: TObject; Changes: TSynStatusChanges);
    procedure RefreshStatus;
    function LanguageFromFile(const AFileName: string): string;
    function KindForTabSheet(ATab: TTabSheet; out AKind: TMNoteToolWindowKind): Boolean;
    procedure TabHidePopupHandler(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Initialize(AHost: TWinControl; ACenterPanel: TPanel;
      AEditorPages: TPageControl; AAIContent, APropertiesContent: TPanel;
      ASearchResults: TListBox; AOutput: TMemo; AMainMenu: TMainMenu);
    procedure ApplyLayout(ALeftWidth, ARightWidth, ABottomHeight: Integer;
      ALeftVisible, ARightVisible, ABottomVisible: Boolean;
      ALeftTab, ARightTab, ABottomTab: Integer);
    procedure CaptureLayout(out ALeftWidth, ARightWidth,
      ABottomHeight: Integer; out ALeftVisible, ARightVisible,
      ABottomVisible: Boolean; out ALeftTab, ARightTab, ABottomTab: Integer);
    procedure ResetLayout;
    { ALanguage vazio usa a extensao do arquivo }
    procedure SetActiveEditor(AEditor: TSynEdit; const AFileName,
      AProject: string; const ALanguage: string = '');
    procedure SetAIState(const AState: string);
    procedure ShowToolWindow(AKind: TMNoteToolWindowKind);
    procedure ApplyIcons(AImages: TCustomImageList);
    property WindowManager: TMNoteToolWindowManager read FWindowManager;
    property LeftPanel: TPanel read FLeftPanel;
    property LeftPages: TPageControl read FLeftPages;
    property SolutionPage: TTabSheet read FSolutionPage;
    property FilesPage: TTabSheet read FFilesPage;
    property DatabasePage: TTabSheet read FDatabasePage;
    property RightPanel: TPanel read FRightPanel;
    property RightPages: TPageControl read FRightPages;
    property BottomPanel: TPanel read FBottomPanel;
    property BottomPages: TPageControl read FBottomPages;
    property SearchResultsList: TListView read FSearchResultsList;
    property TasksPage: TTabSheet read FTasksPage;
    property ChangesPage: TTabSheet read FChangesPage;
    property MonitorPage: TTabSheet read FMonitorPage;
    property ComponentsLabPage: TTabSheet read FComponentsLabPage;
    property ProblemsPage: TTabSheet read FProblemsPage;
    property OutputPage: TTabSheet read FOutputPage;
    property TerminalPage: TTabSheet read FTerminalPage;
    property ProblemsList: TListView read FProblemsList;
    property TaskList: TListView read FTaskList;
    property StatusBar: TStatusBar read FStatusBar;
  end;

implementation

uses
  mnote_visual_identity;

constructor TMNoteIDEShell.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FWindowManager := TMNoteToolWindowManager.Create;
end;

destructor TMNoteIDEShell.Destroy;
begin
  if FActiveEditor <> nil then
    FActiveEditor.UnRegisterStatusChangedHandler(@EditorStatusChanged);
  FWindowManager.Free;
  inherited Destroy;
end;

function TMNoteIDEShell.AddInfoPage(APages: TPageControl; const ACaption,
  AMessage: string): TTabSheet;
var
  Info: TLabel;
begin
  Result := TTabSheet.Create(Self);
  Result.PageControl := APages;
  Result.Caption := ACaption;

  Info := TLabel.Create(Self);
  Info.Parent := Result;
  Info.Align := alTop;
  Info.BorderSpacing.Around := 10;
  Info.Caption := AMessage;
end;

procedure TMNoteIDEShell.AddViewItem(AKind: TMNoteToolWindowKind;
  const ACaption: string);
begin
  FViewItems[AKind] := TMenuItem.Create(Self);
  FViewItems[AKind].Caption := ACaption;
  FViewItems[AKind].Tag := Ord(AKind);
  FViewItems[AKind].OnClick := @ViewMenuClick;
  FViewMenu.Add(FViewItems[AKind]);
end;

procedure TMNoteIDEShell.CreateViewMenu(AMainMenu: TMainMenu);
begin
  FViewMenu := TMenuItem.Create(Self);
  FViewMenu.Caption := 'View';
  AMainMenu.Items.Add(FViewMenu);

  AddViewItem(twkSolution, 'Solution');
  AddViewItem(twkFiles, 'Files');
  AddViewItem(twkDatabase, 'Database');
  AddViewItem(twkAI, 'AI');
  AddViewItem(twkTasks, 'Tasks');
  AddViewItem(twkProperties, 'Properties');
  AddViewItem(twkChanges, 'Changes');
  AddViewItem(twkAIMonitor, 'AI Monitor');
  AddViewItem(twkComponentsLab, 'AI Components Lab');
  AddViewItem(twkSearch, 'Search Results');
  AddViewItem(twkProblems, 'Problems');
  AddViewItem(twkOutput, 'Output');
  AddViewItem(twkTerminal, 'Terminal');
  AddViewItem(twkTaskList, 'Task List');

  FViewMenu.AddSeparator;
  FResetLayoutItem := TMenuItem.Create(Self);
  FResetLayoutItem.Caption := 'Reset Layout';
  FResetLayoutItem.OnClick := @ResetLayoutClick;
  FViewMenu.Add(FResetLayoutItem);
end;

procedure TMNoteIDEShell.ViewMenuClick(Sender: TObject);
var
  Kind: TMNoteToolWindowKind;
begin
  Kind := TMNoteToolWindowKind(TMenuItem(Sender).Tag);
  if FWindowManager.IsVisible(Kind) then
    FWindowManager.Hide(Kind)
  else
  begin
    FWindowManager.Show(Kind);
    ActivateToolWindow(Kind);
  end;
end;

procedure TMNoteIDEShell.ResetLayoutClick(Sender: TObject);
begin
  ResetLayout;
end;

procedure TMNoteIDEShell.ToolVisibilityChanged(Sender: TObject;
  AKind: TMNoteToolWindowKind; AVisible: Boolean);
begin
  if FViewItems[AKind] <> nil then
    FViewItems[AKind].Checked := AVisible;
  UpdatePanelVisibility;
end;

procedure TMNoteIDEShell.ActivateToolWindow(AKind: TMNoteToolWindowKind);
begin
  case AKind of
    twkSolution: FLeftPages.ActivePage := FSolutionPage;
    twkFiles: FLeftPages.ActivePage := FFilesPage;
    twkDatabase: FLeftPages.ActivePage := FDatabasePage;
    twkAI: FRightPages.ActivePage := FAIPage;
    twkTasks: FRightPages.ActivePage := FTasksPage;
    twkProperties: FRightPages.ActivePage := FPropertiesPage;
    twkChanges: FRightPages.ActivePage := FChangesPage;
    twkAIMonitor: FRightPages.ActivePage := FMonitorPage;
    twkComponentsLab: FRightPages.ActivePage := FComponentsLabPage;
    twkSearch: FBottomPages.ActivePage := FSearchPage;
    twkProblems: FBottomPages.ActivePage := FProblemsPage;
    twkOutput: FBottomPages.ActivePage := FOutputPage;
    twkTerminal: FBottomPages.ActivePage := FTerminalPage;
    twkTaskList: FBottomPages.ActivePage := FTaskListPage;
  end;
end;

function TMNoteIDEShell.KindForTabSheet(ATab: TTabSheet;
  out AKind: TMNoteToolWindowKind): Boolean;
begin
  Result := True;
  if ATab = FSolutionPage then AKind := twkSolution
  else if ATab = FFilesPage then AKind := twkFiles
  else if ATab = FDatabasePage then AKind := twkDatabase
  else if ATab = FAIPage then AKind := twkAI
  else if ATab = FTasksPage then AKind := twkTasks
  else if ATab = FPropertiesPage then AKind := twkProperties
  else if ATab = FChangesPage then AKind := twkChanges
  else if ATab = FMonitorPage then AKind := twkAIMonitor
  else if ATab = FComponentsLabPage then AKind := twkComponentsLab
  else if ATab = FSearchPage then AKind := twkSearch
  else if ATab = FProblemsPage then AKind := twkProblems
  else if ATab = FOutputPage then AKind := twkOutput
  else if ATab = FTerminalPage then AKind := twkTerminal
  else if ATab = FTaskListPage then AKind := twkTaskList
  else Result := False;
end;

procedure TMNoteIDEShell.PanelContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
var
  PC: TPageControl;
  Idx: Integer;
begin
  FPopupTargetTab := nil;
  if Sender is TControl then
    FPopupTargetControl := TControl(Sender);
  if Sender is TPageControl then
  begin
    PC := TPageControl(Sender);
    Idx := PC.IndexOfPageAt(MousePos.X, MousePos.Y);
    if (Idx >= 0) and (Idx < PC.PageCount) then
      FPopupTargetTab := PC.Pages[Idx]
    else
      FPopupTargetTab := PC.ActivePage;
  end;
  if (FPanelHidePopup <> nil) and (FPanelHidePopup.Items.Count >= 2) then
    FPanelHidePopup.Items[0].Visible := (FPopupTargetTab <> nil);
  Handled := False;
end;

procedure TMNoteIDEShell.TabHidePopupHandler(Sender: TObject);
var
  Kind: TMNoteToolWindowKind;
begin
  if (FPopupTargetTab <> nil) and KindForTabSheet(FPopupTargetTab, Kind) then
  begin
    FWindowManager.Hide(Kind);
    UpdatePanelVisibility;
  end;
end;

procedure TMNoteIDEShell.PanelHidePopupHandler(Sender: TObject);
var
  Kind: TMNoteToolWindowKind;
begin
  if (FPopupTargetControl = FLeftPanel) or (FPopupTargetControl = FLeftPages) then
  begin
    for Kind in [twkSolution, twkFiles, twkDatabase] do
      FWindowManager.Hide(Kind);
  end
  else if (FPopupTargetControl = FRightPanel) or (FPopupTargetControl = FRightPages) then
  begin
    for Kind in [twkAI, twkTasks, twkProperties, twkChanges, twkAIMonitor, twkComponentsLab] do
      FWindowManager.Hide(Kind);
  end
  else if (FPopupTargetControl = FBottomPanel) or (FPopupTargetControl = FBottomPages) then
  begin
    for Kind in [twkSearch, twkProblems, twkOutput, twkTerminal, twkTaskList] do
      FWindowManager.Hide(Kind);
  end;
  UpdatePanelVisibility;
end;

procedure TMNoteIDEShell.UpdatePanelVisibility;
begin
  FLeftPanel.Visible :=
    FWindowManager.IsVisible(twkSolution) or
    FWindowManager.IsVisible(twkFiles) or
    FWindowManager.IsVisible(twkDatabase);
  FLeftSplitter.Visible := FLeftPanel.Visible;

  FRightPanel.Visible :=
    FWindowManager.IsVisible(twkAI) or
    FWindowManager.IsVisible(twkTasks) or
    FWindowManager.IsVisible(twkProperties) or
    FWindowManager.IsVisible(twkChanges) or
    FWindowManager.IsVisible(twkAIMonitor) or
    FWindowManager.IsVisible(twkComponentsLab);
  FRightSplitter.Visible := FRightPanel.Visible;

  FBottomPanel.Visible :=
    FWindowManager.IsVisible(twkSearch) or
    FWindowManager.IsVisible(twkProblems) or
    FWindowManager.IsVisible(twkOutput) or
    FWindowManager.IsVisible(twkTerminal) or
    FWindowManager.IsVisible(twkTaskList);
  FBottomSplitter.Visible := FBottomPanel.Visible;
end;

procedure TMNoteIDEShell.CreateStatusBar;
const
  Widths: array[0..6] of Integer = (250, 100, 110, 90, 90, 180, 100);
var
  Panel: TStatusPanel;
  I: Integer;
begin
  if not (Owner is TWinControl) then
    Exit;
  FStatusBar := TStatusBar.Create(Self);
  FStatusBar.Name := 'sbIDEStatus';
  FStatusBar.Parent := TWinControl(Owner);
  FStatusBar.Align := alBottom;
  FStatusBar.SimplePanel := False;
  for I := Low(Widths) to High(Widths) do
  begin
    Panel := FStatusBar.Panels.Add;
    Panel.Width := Widths[I];
  end;
  FAIState := 'Idle';
  RefreshStatus;
end;

function TMNoteIDEShell.LanguageFromFile(const AFileName: string): string;
var
  Profile: TMNoteLanguageProfile;
begin
  Profile := MNoteLanguages.FindByExtension(ExtractFileExt(AFileName));
  if Profile <> nil then
    Result := Profile.Name
  else
    Result := 'Text';
end;

procedure TMNoteIDEShell.EditorStatusChanged(Sender: TObject;
  Changes: TSynStatusChanges);
begin
  if Sender = FActiveEditor then
    RefreshStatus;
end;

procedure TMNoteIDEShell.RefreshStatus;
var
  Line, Column: Integer;
  ModifiedText: string;
begin
  if FStatusBar = nil then
    Exit;
  Line := 0;
  Column := 0;
  ModifiedText := 'Saved';
  if FActiveEditor <> nil then
  begin
    Line := FActiveEditor.CaretY;
    Column := FActiveEditor.CaretX;
    if FActiveEditor.Modified then
      ModifiedText := 'Modified';
  end;
  FStatusBar.Panels[0].Text := 'File: ' + FActiveFile;
  FStatusBar.Panels[1].Text := FActiveLanguage;
  FStatusBar.Panels[2].Text := Format('Ln %d, Col %d', [Line, Column]);
  FStatusBar.Panels[3].Text := FActiveEncoding;
  FStatusBar.Panels[4].Text := ModifiedText;
  FStatusBar.Panels[5].Text := 'Project: ' + FActiveProject;
  FStatusBar.Panels[6].Text := 'AI: ' + FAIState;
end;

procedure TMNoteIDEShell.SetActiveEditor(AEditor: TSynEdit;
  const AFileName, AProject: string; const ALanguage: string);
begin
  if FActiveEditor <> AEditor then
  begin
    if FActiveEditor <> nil then
      FActiveEditor.UnRegisterStatusChangedHandler(@EditorStatusChanged);
    FActiveEditor := AEditor;
    if FActiveEditor <> nil then
      FActiveEditor.RegisterStatusChangedHandler(@EditorStatusChanged,
        [scCaretX, scCaretY, scModified]);
  end;
  FActiveFile := AFileName;
  if ALanguage <> '' then
    FActiveLanguage := ALanguage
  else
    FActiveLanguage := LanguageFromFile(AFileName);
  FActiveEncoding := 'UTF-8';
  FActiveProject := AProject;
  RefreshStatus;
end;

procedure TMNoteIDEShell.SetAIState(const AState: string);
begin
  FAIState := AState;
  RefreshStatus;
end;

procedure TMNoteIDEShell.ShowToolWindow(AKind: TMNoteToolWindowKind);
begin
  FWindowManager.Show(AKind);
  ActivateToolWindow(AKind);
end;

procedure TMNoteIDEShell.ApplyIcons(AImages: TCustomImageList);
begin
  if AImages = nil then Exit;
  FLeftPages.Images := AImages;
  FRightPages.Images := AImages;
  FBottomPages.Images := AImages;

  FSolutionPage.ImageIndex := MNOTE_ICON_SOLUTION;
  FFilesPage.ImageIndex := MNOTE_ICON_FILE;
  FDatabasePage.ImageIndex := MNOTE_ICON_DATABASE;
  FAIPage.ImageIndex := MNOTE_ICON_AI;
  FTasksPage.ImageIndex := MNOTE_ICON_TASKS;
  FPropertiesPage.ImageIndex := MNOTE_ICON_PROPERTIES;
  FChangesPage.ImageIndex := MNOTE_ICON_CHANGES;
  FMonitorPage.ImageIndex := MNOTE_ICON_MONITOR;
  FComponentsLabPage.ImageIndex := MNOTE_ICON_LAB;
  FSearchPage.ImageIndex := MNOTE_ICON_SEARCH;
  FProblemsPage.ImageIndex := MNOTE_ICON_PROBLEM;
  FOutputPage.ImageIndex := MNOTE_ICON_OUTPUT;
  FTerminalPage.ImageIndex := MNOTE_ICON_TERMINAL;
  FTaskListPage.ImageIndex := MNOTE_ICON_TASKS;

  if FViewMenu <> nil then
    FViewMenu.ImageIndex := MNOTE_ICON_VIEW;
  if FResetLayoutItem <> nil then
    FResetLayoutItem.ImageIndex := MNOTE_ICON_REFRESH;
  if FViewItems[twkSolution] <> nil then FViewItems[twkSolution].ImageIndex := MNOTE_ICON_SOLUTION;
  if FViewItems[twkFiles] <> nil then FViewItems[twkFiles].ImageIndex := MNOTE_ICON_FILE;
  if FViewItems[twkDatabase] <> nil then FViewItems[twkDatabase].ImageIndex := MNOTE_ICON_DATABASE;
  if FViewItems[twkAI] <> nil then FViewItems[twkAI].ImageIndex := MNOTE_ICON_AI;
  if FViewItems[twkTasks] <> nil then FViewItems[twkTasks].ImageIndex := MNOTE_ICON_TASKS;
  if FViewItems[twkProperties] <> nil then FViewItems[twkProperties].ImageIndex := MNOTE_ICON_PROPERTIES;
  if FViewItems[twkChanges] <> nil then FViewItems[twkChanges].ImageIndex := MNOTE_ICON_CHANGES;
  if FViewItems[twkAIMonitor] <> nil then FViewItems[twkAIMonitor].ImageIndex := MNOTE_ICON_MONITOR;
  if FViewItems[twkComponentsLab] <> nil then FViewItems[twkComponentsLab].ImageIndex := MNOTE_ICON_LAB;
  if FViewItems[twkSearch] <> nil then FViewItems[twkSearch].ImageIndex := MNOTE_ICON_SEARCH;
  if FViewItems[twkProblems] <> nil then FViewItems[twkProblems].ImageIndex := MNOTE_ICON_PROBLEM;
  if FViewItems[twkOutput] <> nil then FViewItems[twkOutput].ImageIndex := MNOTE_ICON_OUTPUT;
  if FViewItems[twkTerminal] <> nil then FViewItems[twkTerminal].ImageIndex := MNOTE_ICON_TERMINAL;
  if FViewItems[twkTaskList] <> nil then FViewItems[twkTaskList].ImageIndex := MNOTE_ICON_TASKS;
end;

procedure TMNoteIDEShell.ApplyLayout(ALeftWidth, ARightWidth,
  ABottomHeight: Integer; ALeftVisible, ARightVisible,
  ABottomVisible: Boolean; ALeftTab, ARightTab, ABottomTab: Integer);
var
  Kind: TMNoteToolWindowKind;
begin
  if ALeftWidth < 120 then ALeftWidth := 240;
  if ARightWidth < 160 then ARightWidth := 340;
  if ABottomHeight < 100 then ABottomHeight := 180;
  FLeftPanel.Width := ALeftWidth;
  FRightPanel.Width := ARightWidth;
  FBottomPanel.Height := ABottomHeight;

  if not ALeftVisible then
    for Kind := twkSolution to twkDatabase do
      FWindowManager.Hide(Kind);
  if not ARightVisible then
    for Kind := twkAI to twkComponentsLab do
      FWindowManager.Hide(Kind);
  if not ABottomVisible then
    for Kind := twkSearch to twkTaskList do
      FWindowManager.Hide(Kind);

  if (ALeftTab >= 0) and (ALeftTab < FLeftPages.PageCount) then
    FLeftPages.ActivePageIndex := ALeftTab;
  if (ARightTab >= 0) and (ARightTab < FRightPages.PageCount) then
    FRightPages.ActivePageIndex := ARightTab;
  if (ABottomTab >= 0) and (ABottomTab < FBottomPages.PageCount) then
    FBottomPages.ActivePageIndex := ABottomTab;
  UpdatePanelVisibility;
end;

procedure TMNoteIDEShell.CaptureLayout(out ALeftWidth, ARightWidth,
  ABottomHeight: Integer; out ALeftVisible, ARightVisible,
  ABottomVisible: Boolean; out ALeftTab, ARightTab, ABottomTab: Integer);
begin
  ALeftWidth := FLeftPanel.Width;
  ARightWidth := FRightPanel.Width;
  ABottomHeight := FBottomPanel.Height;
  ALeftVisible := FLeftPanel.Visible;
  ARightVisible := FRightPanel.Visible;
  ABottomVisible := FBottomPanel.Visible;
  ALeftTab := FLeftPages.ActivePageIndex;
  ARightTab := FRightPages.ActivePageIndex;
  ABottomTab := FBottomPages.ActivePageIndex;
end;

procedure TMNoteIDEShell.ResetLayout;
var
  Kind: TMNoteToolWindowKind;
begin
  FLeftPanel.Width := 240;
  FRightPanel.Width := 340;
  FBottomPanel.Height := 180;
  for Kind := Low(TMNoteToolWindowKind) to High(TMNoteToolWindowKind) do
    FWindowManager.Show(Kind);
  FLeftPages.ActivePage := FSolutionPage;
  FRightPages.ActivePage := FAIPage;
  FBottomPages.ActivePage := FSearchPage;

  UpdatePanelVisibility;
end;

procedure TMNoteIDEShell.Initialize(AHost: TWinControl; ACenterPanel: TPanel;
  AEditorPages: TPageControl; AAIContent, APropertiesContent: TPanel;
  ASearchResults: TListBox; AOutput: TMemo; AMainMenu: TMainMenu);
begin
  FHost := AHost;
  FCenterPanel := ACenterPanel;

  FCenterPanel.Parent := FHost;
  FCenterPanel.Align := alClient;
  FCenterPanel.Visible := True;
  AEditorPages.Align := alClient;

  FLeftPanel := TPanel.Create(Self);
  FLeftPanel.Name := 'pnIDELeft';
  FLeftPanel.Caption := '';
  FLeftPanel.Parent := FHost;
  FLeftPanel.Align := alLeft;
  FLeftPanel.Width := 240;
  FLeftPanel.BevelOuter := bvNone;

  FLeftSplitter := TSplitter.Create(Self);
  FLeftSplitter.Name := 'spIDELeft';
  FLeftSplitter.Parent := FHost;
  FLeftSplitter.Align := alLeft;
  FLeftSplitter.Width := 5;
  FLeftSplitter.Left := FLeftPanel.Width;

  FLeftPages := TPageControl.Create(Self);
  FLeftPages.Name := 'pcIDELeft';
  FLeftPages.Parent := FLeftPanel;
  FLeftPages.Align := alClient;

  FSolutionPage := AddInfoPage(FLeftPages, 'Solution',
    'Projetos e arquivos da solução');
  FFilesPage := AddInfoPage(FLeftPages, 'Files',
    'Arquivos e pastas do projeto');
  FDatabasePage := AddInfoPage(FLeftPages, 'Database',
    'Conexões e dicionário de dados');
  FLeftPages.ActivePage := FSolutionPage;

  FRightPanel := TPanel.Create(Self);
  FRightPanel.Name := 'pnIDERight';
  FRightPanel.Caption := '';
  FRightPanel.Parent := FHost;
  FRightPanel.Align := alRight;
  FRightPanel.Width := 340;
  FRightPanel.BevelOuter := bvNone;

  FRightSplitter := TSplitter.Create(Self);
  FRightSplitter.Name := 'spIDERight';
  FRightSplitter.Parent := FHost;
  FRightSplitter.Align := alRight;
  FRightSplitter.Width := 5;
  FRightSplitter.Left := FHost.ClientWidth - FRightPanel.Width -
    FRightSplitter.Width;

  FRightPages := TPageControl.Create(Self);
  FRightPages.Name := 'pcIDERight';
  FRightPages.Parent := FRightPanel;
  FRightPages.Align := alClient;

  FAIPage := TTabSheet.Create(Self);
  FAIPage.PageControl := FRightPages;
  FAIPage.Caption := 'AI';
  AAIContent.Parent := FAIPage;
  AAIContent.Align := alClient;
  AAIContent.Visible := True;

  FTasksPage := AddInfoPage(FRightPages, 'Tasks',
    'Tarefas do projeto');

  FPropertiesPage := TTabSheet.Create(Self);
  FPropertiesPage.PageControl := FRightPages;
  FPropertiesPage.Caption := 'Properties';
  APropertiesContent.Parent := FPropertiesPage;
  APropertiesContent.Align := alClient;
  APropertiesContent.Visible := True;

  FChangesPage := AddInfoPage(FRightPages, 'Changes',
    'Mudanças propostas e histórico');
  FMonitorPage := AddInfoPage(FRightPages, 'AI Monitor',
    'Sessão, papéis, chamadas e orçamentos');
  FComponentsLabPage := AddInfoPage(FRightPages, 'Components Lab',
    'Capacidades opcionais e dependências reais');
  FRightPages.ActivePage := FAIPage;

  FBottomPanel := TPanel.Create(Self);
  FBottomPanel.Name := 'pnIDEBottom';
  FBottomPanel.Caption := '';
  FBottomPanel.Parent := FHost;
  FBottomPanel.Align := alBottom;
  FBottomPanel.Height := 180;
  FBottomPanel.BevelOuter := bvNone;

  FBottomSplitter := TSplitter.Create(Self);
  FBottomSplitter.Name := 'spIDEBottom';
  FBottomSplitter.Parent := FHost;
  FBottomSplitter.Align := alBottom;
  FBottomSplitter.Height := 5;
  FBottomSplitter.Top := FHost.ClientHeight - FBottomPanel.Height -
    FBottomSplitter.Height;

  FBottomPages := TPageControl.Create(Self);
  FBottomPages.Name := 'pcIDEBottom';
  FBottomPages.Parent := FBottomPanel;
  FBottomPages.Align := alClient;

  FSearchPage := TTabSheet.Create(Self);
  FSearchPage.PageControl := FBottomPages;
  FSearchPage.Caption := 'Search Results';
  ASearchResults.Visible := False;
  FSearchResultsList := TListView.Create(Self);
  FSearchResultsList.Parent := FSearchPage;
  FSearchResultsList.Align := alClient;
  FSearchResultsList.ViewStyle := vsReport;
  FSearchResultsList.ReadOnly := True;
  FSearchResultsList.RowSelect := True;
  with FSearchResultsList.Columns.Add do
  begin
    Caption := 'File';
    Width := 280;
  end;
  with FSearchResultsList.Columns.Add do
  begin
    Caption := 'Line';
    Width := 60;
  end;
  with FSearchResultsList.Columns.Add do
  begin
    Caption := 'Column';
    Width := 70;
  end;
  with FSearchResultsList.Columns.Add do
  begin
    Caption := 'Preview';
    Width := 520;
  end;

  FProblemsPage := TTabSheet.Create(Self);
  FProblemsPage.PageControl := FBottomPages;
  FProblemsPage.Caption := 'Problems';
  FProblemsList := TListView.Create(Self);
  FProblemsList.Parent := FProblemsPage;
  FProblemsList.Align := alClient;
  FProblemsList.ViewStyle := vsReport;
  FProblemsList.ReadOnly := True;
  with FProblemsList.Columns.Add do
  begin
    Caption := 'Severity';
    Width := 80;
  end;
  with FProblemsList.Columns.Add do
  begin
    Caption := 'Message';
    Width := 360;
  end;
  with FProblemsList.Columns.Add do
  begin
    Caption := 'File';
    Width := 240;
  end;
  with FProblemsList.Columns.Add do
  begin
    Caption := 'Line';
    Width := 60;
  end;

  FOutputPage := TTabSheet.Create(Self);
  FOutputPage.PageControl := FBottomPages;
  FOutputPage.Caption := 'Output';
  AOutput.Parent := FOutputPage;
  AOutput.Align := alClient;
  AOutput.Visible := True;

  FTerminalPage := AddInfoPage(FBottomPages, 'Terminal',
    'Terminal do projeto');

  FTaskListPage := TTabSheet.Create(Self);
  FTaskListPage.PageControl := FBottomPages;
  FTaskListPage.Caption := 'Task List';
  FTaskList := TListView.Create(Self);
  FTaskList.Parent := FTaskListPage;
  FTaskList.Align := alClient;
  FTaskList.ViewStyle := vsReport;
  FTaskList.ReadOnly := True;
  with FTaskList.Columns.Add do
  begin
    Caption := 'Token';
    Width := 80;
  end;
  with FTaskList.Columns.Add do
  begin
    Caption := 'Description';
    Width := 420;
  end;
  with FTaskList.Columns.Add do
  begin
    Caption := 'File';
    Width := 260;
  end;
  FBottomPages.ActivePage := FSearchPage;

  CreateViewMenu(AMainMenu);
  FWindowManager.OnVisibilityChanged := @ToolVisibilityChanged;

  FWindowManager.Show(twkSolution);
  FWindowManager.Show(twkFiles);
  FWindowManager.Show(twkDatabase);
  FWindowManager.Show(twkAI);
  FWindowManager.Show(twkTasks);
  FWindowManager.Show(twkProperties);
  FWindowManager.Show(twkChanges);
  FWindowManager.Show(twkAIMonitor);
  FWindowManager.Show(twkComponentsLab);
  FWindowManager.Show(twkSearch);
  FWindowManager.Show(twkProblems);
  FWindowManager.Show(twkOutput);
  FWindowManager.Show(twkTerminal);
  FWindowManager.Show(twkTaskList);
  CreateStatusBar;
  UpdatePanelVisibility;

    FPanelHidePopup := TPopupMenu.Create(Self);
  with FPanelHidePopup.Items do
  begin
    Add(TMenuItem.Create(FPanelHidePopup));
    Items[0].Caption := 'Hide Tab';
    Items[0].OnClick := @TabHidePopupHandler;
    Add(TMenuItem.Create(FPanelHidePopup));
    Items[1].Caption := 'Hide Panel';
    Items[1].OnClick := @PanelHidePopupHandler;
  end;
  FLeftPanel.PopupMenu := FPanelHidePopup;
  FLeftPages.PopupMenu := FPanelHidePopup;
  FLeftPanel.OnContextPopup := @PanelContextPopup;
  FLeftPages.OnContextPopup := @PanelContextPopup;
  FRightPanel.PopupMenu := FPanelHidePopup;
  FRightPages.PopupMenu := FPanelHidePopup;
  FRightPanel.OnContextPopup := @PanelContextPopup;
  FRightPages.OnContextPopup := @PanelContextPopup;
  FBottomPanel.PopupMenu := FPanelHidePopup;
  FBottomPages.PopupMenu := FPanelHidePopup;
  FBottomPanel.OnContextPopup := @PanelContextPopup;
  FBottomPages.OnContextPopup := @PanelContextPopup;
end;

end.
