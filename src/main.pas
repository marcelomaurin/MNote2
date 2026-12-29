unit main;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, FileUtil, fpjson, jsonparser, SynEdit, Forms, Controls, Graphics, Dialogs,
  Menus, ExtCtrls, ComCtrls, StdCtrls, Grids, PopupNotifier, item, types,
  setmain, TypeDB, folders, funcoes, LCLType, ValEdit, PairSplitter, chgtext,
  hint, registro, splash, setFolders, scripts_config, database_config, SynEditKeyCmds, PythonEngine,
  mquery2, porradawebapi,
  SynEditHighlighter, SynEditTypes, codigo, jsonmain, ToolsFalar, ToolsOuvir,
  newproject, uProjetoDB, IA, uPdfText, uDocText, mnote_python_service,
  mnote_version, mnote_ai_service, mnote_ide_shell, mnote_commands,
  mnote_command_palette, mnote_search_panel, mnote_search_types,
  mnote_editor_theme, mnote_theme_applier, SynGutter, mnote_language_toolbar,
  mnote_language_registry, mnote_language_profile, mnote_editor_options,
  mnote_tool_windows, mnote_project_symbol_index, mnote_token_estimator,
  aiproject_core, mnote_tasks_panel, mnote_changes_panel, mnote_ai_change_contract,
  mnote_source_change_types, mnote_db_dictionary_panel, mnote_task_list_panel,
  mnote_output_panel, mnote_output_model, mnote_problems_panel,
  mnote_build_service, mnote_console_runner, mnote_terminal_panel, mnote_ai_types,
  mnote_ai_session, mnote_ai_monitor_panel, ia_config, LCLIntf,
  mnote_ai_actions, mnote_database_completion_provider,
  mnote_sql_validation_service, mnote_ai_plan_contract,
  mnote_git_read_service, mnote_files_panel, mnote_components_lab_panel,
  mnote_project_context, mnote_solution_explorer_panel,
  mnote_neural_api_bootstrap, mnote_memory_map_panel, mnote_ai_log_panel,
  mnote_ai_trace, IpHtml,
  mnote_ai_dialog_renderer, mnote_ai_questions_tree,
  voice_output_config, voice_recognition_config, confpython, mnote_voice_output_service, mnote_visual_identity, mnote_window_manager, mnote_python_debug_window, mnote_diagnostics, mnote_multiarm_language, mnote_multiarm_client, mnote_multiarm_panel, mnote_cmd_window, mnote_ssh_window, mnote_serial_analyzer_window, mnote_hash_tools, mnote_i18n, Clipbrd;

type

  { TfrmMNote }

  TfrmMNote = class(TForm)
    btIA2: TButton;
    edChat: TMemo;
    FindDialog1: TFindDialog;
    FontDialog1: TFontDialog;
    ImageList1: TImageList;
    lstFind: TListBox;
    MainMenu1: TMainMenu;
    meChatHist: TSynEdit;
    meCodes: TSynEdit;
    meDialog: TMemo;
    MenuItem19: TMenuItem;
    MenuItem20: TMenuItem;
    MenuItem22: TMenuItem;
    MenuItem23: TMenuItem;
    MenuItem24: TMenuItem;
    miRecentProjects: TMenuItem;
    MenuItem25: TMenuItem;
    MenuItem26: TMenuItem;
    btIA: TMenuItem;
    mequestion: TMemo;
    miIAThisSource: TMenuItem;
    mnCompile: TMenuItem;
    miIMGJSON: TMenuItem;
    MenuItem14: TMenuItem;
    MenuItem17: TMenuItem;
    MenuItem18: TMenuItem;
    miporrada: TMenuItem;
    miChatGPT: TMenuItem;
    miTestarPython: TMenuItem;
    miDiagnosticoPython: TMenuItem;
    mniJSONVALID: TMenuItem;
    mnidos2unix: TMenuItem;
    PageControl1: TPageControl;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    pcInspector: TPageControl;
    pgMain: TPageControl;
    pnChatGPT: TPanel;
    pnChatGPT2: TPanel;
    pmchatgpt: TPopupMenu;
    pnclient: TPanel;
    pnInspector: TPanel;
    pnWait: TPanel;
    Separator4: TMenuItem;
    miRedo: TMenuItem;
    miSelectAll: TMenuItem;
    miSelectCmd: TMenuItem;
    miSelectBlock: TMenuItem;
    Separator3: TMenuItem;
    Separator2: TMenuItem;
    miPaste: TMenuItem;
    micopy: TMenuItem;
    mnHideResult: TMenuItem;
    meResult: TMemo;
    MenuItem1: TMenuItem;
    MenuItem10: TMenuItem;
    btNovo: TMenuItem;
    MenuItem11: TMenuItem;
    MenuItem12: TMenuItem;
    MenuItem13: TMenuItem;
    mnNone: TMenuItem;
    mnJava: TMenuItem;
    mnSQL: TMenuItem;
    MenuItem15: TMenuItem;
    MenuItem16: TMenuItem;
    mnrun: TMenuItem;
    mndebug: TMenuItem;
    mnclean: TMenuItem;
    mninstall: TMenuItem;
    mnPHP: TMenuItem;
    mnMultiCADScript: TMenuItem;
    mnRunMultiCAD: TMenuItem;
    pnResult: TPanel;
    pmResult: TPopupMenu;
    Separator1: TMenuItem;
    miConfig: TMenuItem;
    miIAConfig: TMenuItem;
    miVoiceOutputConfig: TMenuItem;
    miVoiceRecognitionConfig: TMenuItem;
    miPythonConfig: TMenuItem;
    miScriptsConfig: TMenuItem;
    miDatabaseConfig: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem9: TMenuItem;
    miUndo: TMenuItem;
    mnFixW: TMenuItem;
    mnOnTopW: TMenuItem;
    mnDesktopCenterW: TMenuItem;
    mnDesktopCenter: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    mnFixar: TMenuItem;
    mnStay: TMenuItem;
    mnLazarus: TMenuItem;
    mnFechar2: TMenuItem;
    mnPython: TMenuItem;
    mnC: TMenuItem;
    mnAssociar: TMenuItem;
    mnfont: TMenuItem;
    mnSetup: TMenuItem;
    mnScript: TMenuItem;
    mnSepW: TMenuItem;
    mnWindowManagerW: TMenuItem;
    miPromptCMD: TMenuItem;
    miHashToolsSep: TMenuItem;
    miMD5Tool: TMenuItem;
    miMD5FromEditor: TMenuItem;
    miMD5FromFile: TMenuItem;
    miSHA1Tool: TMenuItem;
    miSHA1FromEditor: TMenuItem;
    miSHA1FromFile: TMenuItem;
    miSHA256Tool: TMenuItem;
    miSHA256FromEditor: TMenuItem;
    miSHA256FromFile: TMenuItem;
    miSHA512Tool: TMenuItem;
    miSHA512FromEditor: TMenuItem;
    miSHA512FromFile: TMenuItem;
    miHashGenerator: TMenuItem;
    mnFechar: TMenuItem;
    mnCarregar: TMenuItem;
    MenuItem3: TMenuItem;
    mnSalvar: TMenuItem;
    mnSalvarComo: TMenuItem;
    MenuItem6: TMenuItem;
    mnPesqItem: TMenuItem;
    mnReplaceItem: TMenuItem;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    popFechar: TPopupMenu;
    popFind: TPopupMenu;
    popSysEdit: TPopupMenu;
    PopupMenu1: TPopupMenu;
    ReplaceDialog1: TReplaceDialog;
    SaveDialog1: TSaveDialog;
    Splitter1: TSplitter;
    Splitter2: TSplitter;
    Splitter3: TSplitter;
    Splitter4: TSplitter;
    tsCode: TTabSheet;
    tsDialog: TTabSheet;
    tsGlobal: TTabSheet;
    tsHistory: TTabSheet;
    TrayIcon1: TTrayIcon;
    tsLocal: TTabSheet;
    tsQuestion: TTabSheet;
    vlGlobal: TValueListEditor;
    vlLocal: TValueListEditor;
    procedure btHideChange(Sender: TObject);
    procedure btIA2Click(Sender: TObject);
    procedure btIAClick(Sender: TObject);
    procedure edChatKeyPress(Sender: TObject; var Key: char);
    procedure FindDialog1Find(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure btNovoClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lstFindChangeBounds(Sender: TObject);
    procedure lstFindClick(Sender: TObject);
    procedure lstFindContextPopup(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);
    procedure lstFindDblClick(Sender: TObject);
    procedure lstFindSelectionChange(Sender: TObject; User: boolean);
    procedure meChatHistChange(Sender: TObject);
    procedure meChatHistClick(Sender: TObject);
    procedure MenuItem10Click(Sender: TObject);
    procedure MenuItem12Click(Sender: TObject);
    procedure MenuItem14Click(Sender: TObject);
    procedure MenuItem18Click(Sender: TObject);
    procedure MenuItem19Click(Sender: TObject);
    procedure MenuItem20Click(Sender: TObject);
    procedure MenuItem23Click(Sender: TObject);
    procedure MenuItem24Click(Sender: TObject);
    procedure MenuItem25Click(Sender: TObject);
    procedure MenuItem26Click(Sender: TObject);
    procedure miIAThisSourceClick(Sender: TObject);
    procedure MenuItem7Click(Sender: TObject);
    procedure miChatGPTClick(Sender: TObject);
    procedure micopyClick(Sender: TObject);
    procedure miIMGJSONClick(Sender: TObject);
    procedure miPasteClick(Sender: TObject);
    procedure miporradaClick(Sender: TObject);
    procedure miTestarPythonClick(Sender: TObject);
    procedure miDiagnosticoPythonClick(Sender: TObject);
    procedure miRedoClick(Sender: TObject);
    procedure miSelectAllClick(Sender: TObject);
    procedure miSelectBlockClick(Sender: TObject);
    procedure miSelectCmdClick(Sender: TObject);
    procedure mncleanClick(Sender: TObject);
    procedure mnCompileClick(Sender: TObject);
    procedure mndebugClick(Sender: TObject);
    procedure mnHideResultClick(Sender: TObject);
    procedure mnidos2unixClick(Sender: TObject);
    procedure mniJSONVALIDClick(Sender: TObject);
    procedure mninstallClick(Sender: TObject);
    procedure mnJavaClick(Sender: TObject);
    procedure mnNoneClick(Sender: TObject);
    procedure mnPHPClick(Sender: TObject);
    procedure mnSQLClick(Sender: TObject);
    procedure MenuItem15Click(Sender: TObject);
    procedure MenuItem16Click(Sender: TObject);
    procedure mnrunClick(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure miConfigClick(Sender: TObject);
    procedure miIAConfigClick(Sender: TObject);
    procedure miVoiceOutputConfigClick(Sender: TObject);
    procedure miVoiceRecognitionConfigClick(Sender: TObject);
    procedure miPythonConfigClick(Sender: TObject);
    procedure miScriptsConfigClick(Sender: TObject);
    procedure miDatabaseConfigClick(Sender: TObject);
    procedure miUndoClick(Sender: TObject);
    procedure mnFixWClick(Sender: TObject);
    procedure mnOnTopWClick(Sender: TObject);
    procedure mnDesktopCenterWClick(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure mnDesktopCenterClick(Sender: TObject);
    procedure mnCClick(Sender: TObject);
    procedure mnFechar2Click(Sender: TObject);
    procedure mnFixarClick(Sender: TObject);
    procedure mnLazarusClick(Sender: TObject);
    procedure mnAssociarClick(Sender: TObject);
    procedure mnRunMultiCADClick(Sender: TObject);
    procedure popSysEditPopup(Sender: TObject);
    procedure mnfontClick(Sender: TObject);
    procedure mnPythonClick(Sender: TObject);
    procedure mnScriptClick(Sender: TObject);
    procedure MenuItem6Click(Sender: TObject);
    procedure MenuItem8Click(Sender: TObject);
    procedure MenuItem9Click(Sender: TObject);
    procedure mnFecharClick(Sender: TObject);
    procedure mnPesqItemClick(Sender: TObject);
    procedure mnReplaceItemClick(Sender: TObject);
    procedure mnSalvarClick(Sender: TObject);
    procedure mnSalvarComoClick(Sender: TObject);
    procedure mnCarregarClick(Sender: TObject);
    procedure MenuItem3Click(Sender: TObject);
    procedure mnStayClick(Sender: TObject);
    procedure PageControl1Change(Sender: TObject);
    procedure Panel1Click(Sender: TObject);
    procedure pgMainChanging(Sender: TObject; var AllowChange: Boolean);
    procedure pnBottonClick(Sender: TObject);
    procedure pnChatGPT2Resize(Sender: TObject);
    procedure ReplaceDialog1Find(Sender: TObject);
    procedure ReplaceDialog1Replace(Sender: TObject);
    procedure pntvClick(Sender: TObject);
    procedure pgMainChange(Sender: TObject);
    procedure pgMainMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);


    procedure TabSheet1ContextPopup(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);
    procedure TabSheet2ContextPopup(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);

    procedure MudaTodasaFontes();
    procedure mnWindowManagerWClick(Sender: TObject);
    procedure miPromptCMDClick(Sender: TObject);
    procedure miSSHManagerClick(Sender: TObject);
    procedure InstallSSHMenu;
    procedure miSerialAnalyzerClick(Sender: TObject);
    procedure InstallSerialAnalyzerMenu;
    procedure OpenRemoteSSHFile(const ARemotePath, AContent,
      AHost: string; APort: Integer; const AUser: string; AAuthMethod: Integer;
      const APass, AKeyFile: string);
    procedure miHashFromEditorClick(Sender: TObject);
    procedure miHashFromFileClick(Sender: TObject);
    procedure miHashGeneratorClick(Sender: TObject);
  private
    { private declarations }
    FIDEShell: TMNoteIDEShell;
    FCommandRegistry: TMNoteCommandRegistry;
    FCommandPalette: TMNoteCommandPalette;
    FSearchPanel: TMNoteSearchPanel;
    FThemeService: TMNoteEditorThemeService;
    FThemeMenu: TMenuItem;
    FTopBarPopup: TPopupMenu;
    FTopBarMenuItem: TMenuItem;
    FThemeItems: array[0..2] of TMenuItem;
    FLanguageToolbar: TMNoteLanguageToolbar;
    FPythonService: TMNotePythonService;
    FTasksPanel: TMNoteTasksPanel;
    FChangesPanel: TMNoteChangesPanel;
    FDBDictionaryPanel: TMNoteDBDictionaryPanel;
    FTaskListPanel: TMNoteTaskListPanel;
    FOutputPanel: TMNoteOutputPanel;
    FProblemsPanel: TMNoteProblemsPanel;
    FBuildService: TMNoteBuildService;
    FBuildStartTick: QWord;
    FRunCapture: TMemo;
    FConsoleRunner: TMNoteConsoleRunner;
    FConsoleCanal: TMNoteOutputChannel;
    FBuildRebuild: Boolean;
    FTerminalPanel: TMNoteTerminalPanel;
    FAIMonitorPanel: TMNoteAIMonitorPanel;
    FFilesPanel: TMNoteFilesPanel;
    FComponentsLabPanel: TMNoteComponentsLabPanel;
    FProjectContext: TMNoteProjectContext;
    FDialogHtml: TIpHtmlPanel;
    FQuestionsTreePanel: TMNoteQuestionsTreePanel;
    FQuestionsPanel: TPanel;
    FQuestionsFilter: TEdit;
    FQuestionsList: TListBox;
    FQuestionsItems: TStringList;
    FQuestionsDisplay: TStringList;
    FRecentProjectPaths: TStringList;
    FSolutionExplorer: TMNoteSolutionExplorerPanel;
    FChatMemoryMapPanel: TMNoteMemoryMapPanel;
    FChatLogPanel: TMNoteAILogPanel;
    FNeuralApiBootstrap: TMNoteNeuralApiBootstrap;
    FNeuralApiCheckStarted: Boolean;
    FPendingAIQuestion: string;
    { Linha de raciocínio ao vivo no diálogo: cronômetro + etapas do trace +
      texto que a IA está escrevendo (streaming do TCHATGPT). }
    FThinkTimer: TTimer;
    { arquivos que outro MNote2 pediu para abrir aqui }
    FInstanceTimer: TTimer;
    FInstanceFiles: TStringList;
    FInstanceShow: Boolean;
    FThinkSteps: TStringList;
    FThinkStart: QWord;
    FThinkStartTime: TDateTime;
    FThinkSinceSeq: Int64;
    FThinkLiveStartVersion: Int64;
    FThinkLiveVersion: Int64;
    FThinkLastSecond: QWord;
    FThinkActive: Boolean;
    FThinkQuestion: string;
    FThinkFinalHTML: string;
    FPendingAIInputWasVoice: Boolean;
    FAIAutoApprove: Boolean;
    FPendingImageFile: string;
    FStartTasksAfterAI: Boolean;
    FAIImageButton: TButton;
    { Ação de código em andamento e última sugestão da IA (para "Implementar"). }
    FPendingCodeAction: TMNoteAICodeAction;
    FPendingCodeActionActive: Boolean;
    FPendingCodeFile: string;
    FLastAISuggestion: string;
    FLastAISuggestionKind: TMNoteAICodeAction;
    FLastAISuggestionFile: string;
    FAIStopButton: TButton;
    FAIStopItem: TMenuItem;
    FPendingAIProposal: Boolean;
    FPendingSQLGeneration: Boolean;
    FPendingPlanGeneration: Boolean;
    FPendingPlanRevision: Boolean;
    FPendingPlanInput: string;
    FPendingTaskExecution: Boolean;
    FPendingTaskID: string;
    FPendingOrchestratorAction: Boolean;
    FPendingOrchestratorKind: string;
    FPendingChangeValidation: Boolean;
    FAIProposalRetryCount: Integer;
    FAIProposalRetryQuestion: string;
    FAIProposalDeveloperMessage: string;
    procedure InitializeCommands;
    procedure ExecuteCommand(const ACommandID: string; Sender: TObject);
    procedure CommandOpen(Sender: TObject);
    procedure CommandSave(Sender: TObject);
    procedure CommandSaveAll(Sender: TObject);
    procedure CommandClose(Sender: TObject);
    procedure CommandFind(Sender: TObject);
    procedure CommandFindFiles(Sender: TObject);
    procedure CommandFindDirectory(Sender: TObject);
    procedure CommandReplace(Sender: TObject);
    procedure CollectPaletteFiles(AFiles: TStrings);
    procedure OpenPaletteFile(const AFileName: string);
    procedure PaletteClosed(Sender: TObject);
    procedure CollectSearchDocuments(ADocuments: TMNoteSearchDocuments);
    procedure NavigateSearchResult(const AFileName: string;
      ALine, AColumn, ALength: Integer);
    function GetProjectSearchFolder(out AFolder: string): Boolean;
    function EnsureScriptConfigured(AKind: TMNoteScriptKind;
      const ALabel: string; var APath: string): Boolean;
    function ActivateProject(const APath: string; APersist: Boolean): Boolean;
    procedure RefreshProjectIntegration;
    procedure RefreshRecentProjectsMenu;
    procedure RecentProjectMenuClick(Sender: TObject);
    procedure ClearRecentProjectsMenuClick(Sender: TObject);
    procedure InitializeQuestionsUI;
    procedure AddQuestionToHistory(const AQuestion: string);
    procedure QuestionsTreeUse(Sender: TObject; const AQuestion: string);
    procedure QuestionsTreeResend(Sender: TObject; const AQuestion: string);
    procedure CommandProjectNew(Sender: TObject);
    procedure OpenProjectTaskManager(Sender: TObject);
    procedure CommandProjectOpen(Sender: TObject);
    procedure CommandProjectOpenFolder(Sender: TObject);
    procedure CommandProjectClose(Sender: TObject);
    procedure CommandProjectSave(Sender: TObject);
    procedure CommandProjectRefresh(Sender: TObject);
    procedure ShowProjectProperties(Sender: TObject);
    function ProjectSQLiteLibraryPath: string;
    procedure InitializeThemeMenu;
    procedure ThemeMenuClick(Sender: TObject);
    function ThemeFilePath(const AThemeName: string): string;
    procedure ApplyTheme(const AThemeName: string);
    procedure ApplyThemeToAll;
    procedure UpdateLanguageUI;
    procedure CommandProjectBuild(Sender: TObject);
    procedure CommandProjectRebuild(Sender: TObject);
    procedure CommandProjectBuildStop(Sender: TObject);
    procedure StartProjectBuild(ARebuild: Boolean);
    procedure BuildOutput(Sender: TObject; const AText: string;
      AIsStdErr: Boolean);
    procedure BuildCompleted(Sender: TObject; ASuccess: Boolean;
      AExitCode: Integer; const AOutput, AError: string);
    procedure CommandProjectRun(Sender: TObject);
    procedure CommandPythonRun(Sender: TObject);
    procedure CommandPythonStop(Sender: TObject);
    procedure CommandPythonEnvironment(Sender: TObject);
    procedure CommandSQLExecute(Sender: TObject);
    procedure CommandShowDatabase(Sender: TObject);
    procedure GenerateDataDictionary(Sender: TObject);
    procedure RefreshSolutionDatabase;
    procedure AskDatabaseAI(Sender: TObject);
    procedure GenerateDatabaseSQL(Sender: TObject);
    procedure ProjectTaskCreated(Sender: TObject);
    procedure ProjectPlanRequested(Sender: TObject; ARevision: Boolean);
    procedure ProjectTaskExecuteAI(Sender: TObject; const ATaskID, APrompt: string);
    procedure ProjectOrchestratorAction(Sender: TObject; const AAction, AContext: string);
    procedure OpenTaskFile(Sender: TObject; const AFileName: string);
    procedure TaskFileWritten(Sender: TObject; const AFileName: string);
    procedure OpenTaskCommit(Sender: TObject; const ACommit: string);
    procedure ChangesApplied(Sender: TObject);
    procedure CommandShowOutput(Sender: TObject);
    procedure RefreshLogOutput;
    procedure CommandShowProperties(Sender: TObject);
    procedure CommandShowOutline(Sender: TObject);
    procedure CommandWebPreview(Sender: TObject);
    procedure CommandToggleComment(Sender: TObject);
    procedure CommandGotoDefinition(Sender: TObject);
    procedure CommandFindReferences(Sender: TObject);
    procedure CommandAIExplain(Sender: TObject);
    procedure CommandAIFindBugs(Sender: TObject);
    procedure CommandAISuggestImprovement(Sender: TObject);
    procedure CommandAICompletion(Sender: TObject);
    procedure CommandAIProposeChange(Sender: TObject);
    procedure CommandAIStop(Sender: TObject);
    procedure CommandAIEvaluate(Sender: TObject);
    procedure CommandAIAttachImage(Sender: TObject);
    function ShowAIDiffPreview(AExecutor: TObject;
      ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject): Integer;
    function AIProposePlan(AParams, AOutput: TJSONObject; out AError: string): Boolean;
    function AIPlanTasks(AParams, AOutput: TJSONObject; out AError: string): Boolean;
    procedure StartTasksAutoRunAsync(Data: PtrInt);
    procedure CommandAIProfiles(Sender: TObject);
    procedure CommandAIComponentsLab(Sender: TObject);
    procedure OpenInventoryFile(Sender: TObject; const AFileName: string);
    procedure RetryAIChangeContract(Data: PtrInt);
    procedure FocarSynEdit(Data: PtrInt);
    procedure StartCodeAction(AAction: TMNoteAICodeAction;
      const ATitle: string; const AExtraContext: string = '');
    procedure CommandAIApplyImprovement(Sender: TObject);
    procedure CommandAIUndoChanges(Sender: TObject);
    procedure CommandAIRedoChanges(Sender: TObject);
    procedure ApplyAIRestore(ARedo: Boolean);
    function AIWorkFolder: string;
    procedure CommandAIFixBugs(Sender: TObject);
    procedure CommandAIImplementLastSuggestion(Sender: TObject);
    procedure OfferImplementSuggestion(Data: PtrInt);
    procedure AIChartFormClose(Sender: TObject; var CloseAction: TCloseAction);
    function AIShowChart(AParams, AOutput: TJSONObject; out AError: string): Boolean;
    function AIReadHistory(AParams, AOutput: TJSONObject; out AError: string): Boolean;
    function AIReadOutput(AParams, AOutput: TJSONObject; out AError: string): Boolean;
    procedure AIStateChanged(Sender: TObject; AState: TMNoteAIState);
    procedure AISessionChanged(Sender: TObject);
    procedure AICompleted(Sender: TObject; ASuccess: Boolean;
      const AResponse, AError: string);
    function AIIDECommand(Sender: TObject; const ACommand,
      AParametersJSON: string; out AResultJSON, AError: string): Boolean;
    function AICreateProject(AParams: TJSONObject; AResult: TJSONObject;
      out AError: string): Boolean;
    function AIProjectInfo: TJSONObject;
    function ConfirmAIAction(Sender: TObject;
      ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject;
      out AReason: string): Boolean;
    procedure PresentAIResponse(const AResponse: string; ASuccess: Boolean);
    function DialogDarkMode: Boolean;
    procedure StartAIThinking(const AQuestion, AFirstStep: string);
    function CollectAIThinkingSteps: Boolean;
    procedure RenderAIThinkingNow;
    procedure ThinkTimerTick(Sender: TObject);
    { Para o cronômetro e devolve o bloco final ("Pensou por ...") para ficar
      entre a pergunta e a resposta; vazio se não havia pensamento ativo. }
    function StopAIThinking: string;
    procedure SpeakAIResponse(const AResponse: string);
    procedure VoiceCommandReceived(Sender: TObject; const ACommand: string);
    procedure NeuralApiBootstrapCompleted(Sender: TObject;
      AStatus: TMNoteNeuralApiStatus; const AInstallerFile, AError: string);
    procedure InitializeProjectSymbolIndex;
    procedure QuestionChat();
    procedure AplicarEstilo(SynEdit: TSynEdit; StartLine, EndLine: Integer);
    procedure AnalisarSynEdit(SynEdit: TSynEdit);
    procedure CarregarParametros();
    procedure AbrirArquivos(Arquivos: TStrings);
    procedure InstanceTimer(Sender: TObject);
    procedure CarregarOld();
    procedure Carregar(arquivo : String);
    procedure SalvarTab(tb : TTabSheet);
    procedure synChange(Sender: TObject);
    procedure UpdateIDEStatus;
    procedure SalvarComo(tb :TTabSheet);
    function Mudou(): boolean;
    function PerguntaSalvar(): boolean;
    procedure SalvarTudo();
    procedure CarregaContexto();
    procedure AssociarExtensao(item: Titem);
    procedure SynEditkey(Sender: TObject; var Key: char);
    function SubmeteChatGPT( info : string) : string;

    function FindFilePage(const Arquivo: string): Integer;  // helper
    procedure ModelessFormClose(Sender: TObject; var CloseAction: TCloseAction);
    function ShowOrFocusModelessForm(AFormClass: TFormClass): TForm;
    function CanReplaceSearchFile(const AFileName: string): Boolean;
    procedure ReloadReplacedSearchFile(const AFileName: string);
    procedure OnPythonDebugLocation(Sender: TObject; const AFileName: string; ALine: Integer);
    procedure OnMultiArmGetProgram(Sender: TObject; out AFileName, ASource: string);
    procedure OnMultiArmLocation(Sender: TObject; const AFileName: string; ALine: Integer);
    procedure OnMultiArmProblems(Sender: TObject; AClient: TMNoteMultiArmClient);
    procedure OnMultiArmNames(Sender: TObject);
    procedure OnOpenMultiArm(Sender: TObject);
    function PickMultiArmExe(out APath: string): Boolean;
    procedure mnMultiArmClick(Sender: TObject);
    procedure AttachTopBarHideMenu;
    procedure BuildLanguageMenu;
    procedure RefreshPropertiesInspector;
    procedure UILanguageMenuClick(Sender: TObject);
    procedure TopBarHideClick(Sender: TObject);
    procedure TopBarViewToggleClick(Sender: TObject);
  public
    { public declarations }
    function NovoItem():TTabSheet;
    procedure OpenGeneratedFile(const AFileName: string);
    procedure OpenDatabaseDictionaryTab;
    procedure CloseTab(APage: TTabSheet = nil);
    procedure AnalisaFonte();

    function ExistFileOpen(Arquivo : string): boolean;
    procedure LoadArquivo(arquivo : string);
    procedure NewContext();
    procedure FazPergunta();
    procedure CarregarHistorico();

    function FileLoad(const FullName: string): Boolean;
    function FileNewSave(const FullName: string; Texto : widestring): boolean;
    function FocusFile(const FullName: string): Boolean;
    function GetFile(const FullName: string): WideString;
    function DuracaoDesde(AStartTick: QWord): string;
    function PythonExecutavel: string;
    function IniciarRunConsole(AItem: TItem; const AArquivo: string;
      AForcarPython: Boolean): Boolean;
    procedure ConsoleFinished(Sender: TObject; AExitCode: Integer;
      ADurationMS: QWord; const AError: string);
    procedure RodaScript();
    procedure RodaSQL();
    procedure MudaDoc();
    procedure SalvarWorkspaceState;
    procedure RestaurarWorkspaceState;
    procedure SyncLastFilesFromTabs;
    procedure TestarPythonConnector;
    procedure DiagnosticoPythonConnector;
    procedure RunCloseTabTest(Data: PtrInt);
    procedure RunSolutionExplorerTest(Data: PtrInt);
    procedure SyncSolutionDatabaseFromMQuery;
    procedure OpenSolutionDiagram(Sender: TObject; const AContextId, ATable: string);
  end;

  function FileLoad(const FullName: string): Boolean;

var
  frmMNote: TfrmMNote;

implementation

{$R *.lfm}

uses
  Sobre, base, ZDataset, DateUtils, aidb_types, ZConnection, uquerychart,
  mnote_ai_system_actions, mnote_ai_backup, mnote_ai_extra_actions,
  mnote_multicad_script, mnote_single_instance, SynHighlighterDiff;

{ -------------------------------------------------------------------- }
{  Helper para extrair texto de DOC/DOCX/PDF                           }
{ -------------------------------------------------------------------- }

function LoadBinaryDocAsText(const AFileName: string): string;
var
  ext: string;
begin
  Result := '';
  ext := LowerCase(ExtractFileExt(AFileName));

  // ðŸ”¹ Ajuste os nomes das funções abaixo conforme tiver em uPdfText/uDocText
  if ext = '.pdf' then
  begin
    // Ex.: função em uPdfText
    Result := PdfFileToText(AFileName);
  end
  else
  if (ext = '.doc') or (ext = '.docx') then
  begin
    // Ex.: função em uDocText
    Result := DocFileToText(AFileName);
  end;
end;

{ TfrmMNote }

function FileLoad(const FullName: string): Boolean;
begin
  result := frmMNote.FileLoad(FullName);
end;


function TfrmMNote.FocusFile(const FullName: string): Boolean;
var
  alvo: string;
  i: Integer;
  item: TItem;
  openedPath: string;
begin
  Result := False;
  if Trim(FullName) = '' then Exit;

  alvo := ExpandFileName(FullName);

  if not FileLoad(alvo) then
    Exit(False);

  for i := 0 to pgMain.PageCount - 1 do
  begin
    item := TItem(pgMain.Pages[i].Tag);
    if item <> nil then
    begin
      openedPath := ExpandFileName(IncludeTrailingPathDelimiter(item.DirName) + item.FileName);
      if SameText(openedPath, alvo) then
      begin
        pgMain.ActivePageIndex := i;
        Result := True;
        Exit;
      end;
    end;
  end;
end;

function TfrmMNote.GetFile(const FullName: string): WideString;
var
  alvo: string;
  i: Integer;
  item: TItem;
  syn : TSynEdit;
  openedPath: string;
begin
  Result := '';
  if Trim(FullName) = '' then Exit;

  alvo := ExpandFileName(FullName);

  if not FileLoad(alvo) then
    Exit('');

  for i := 0 to pgMain.PageCount - 1 do
  begin
    item := TItem(pgMain.Pages[i].Tag);
    if item <> nil then
    begin
      openedPath := ExpandFileName(IncludeTrailingPathDelimiter(item.DirName) + item.FileName);
      if SameText(openedPath, alvo) then
      begin
        pgMain.ActivePageIndex := i;
        item := TItem(pgMain.Pages[i].Tag);
        syn  := item.syn;
        Result := syn.Lines.Text ;
        Exit;
      end;
    end;
  end;
end;

procedure TfrmMNote.RodaScript();
var
  tb: TTabSheet;
  syn: TSynEdit;
  item: TItem;
  i, n: NativeInt;

  gil: PyGILState_STATE;
  keyObj: PPyObject;
  valObj: PPyObject;
  reprObj: PPyObject;
  globalsDict, localsDict: PPyObject;

  nameU, valU: UnicodeString;
  nameS, valS: String;
  Canal: TMNoteOutputChannel;
  StartTick: QWord;

  procedure AddRowSafe(AList: TValueListEditor; const AKey, AValue: String);
  begin
    if Assigned(AList) then
      AList.InsertRow(AKey, AValue, True);
  end;

  function InRangeY(ASyn: TSynEdit; AY: Integer): Boolean;
  begin
    Result := (ASyn <> nil) and (AY >= 1) and (AY <= ASyn.Lines.Count);
  end;

  procedure FinalizaLog;
  var
    Saida: string;
  begin
    if FOutputPanel = nil then Exit;
    Saida := TrimRight(FRunCapture.Text);
    if Saida <> '' then
      FOutputPanel.AddLine(Canal, Saida)
    else
      FOutputPanel.AddLine(Canal, '(o programa não escreveu nada)');
    FOutputPanel.AddLine(Canal, '---------------------------------------');
    if item.Error then
    begin
      if item.LinhaError > 0 then
        FOutputPanel.AddStep(Canal, Format('Erro na linha %d. %s',
          [item.LinhaError, item.FileError]))
      else if item.FileError <> '' then
        FOutputPanel.AddStep(Canal, 'Erro: ' + item.FileError);
      FOutputPanel.AddStep(Canal, 'Execução interrompida após ' + DuracaoDesde(StartTick) + '.');
      FOutputPanel.AddLine(Canal, '========== Execução falhou ==========');
    end
    else
    begin
      FOutputPanel.AddStep(Canal, 'Execução concluída em ' + DuracaoDesde(StartTick) + '.');
      FOutputPanel.AddLine(Canal, '========== Execução concluída ==========');
    end;
    FOutputPanel.Select(Canal);
    // o memo do Build também foi usado como saída antiga; redesenha do modelo
    FOutputPanel.Refresh(mocBuild);
  end;

begin
  if (pgMain = nil) or (pgMain.PageCount = 0) then Exit;
  if (pgMain.ActivePageIndex < 0) or (pgMain.ActivePageIndex >= pgMain.PageCount) then Exit;

  tb := pgMain.Pages[pgMain.ActivePageIndex];
  if (tb = nil) or (tb.Tag = 0) then
  begin
    ShowMessage('Aba não está associada a um item válido.');
    Exit;
  end;

  item := TItem(tb.Tag);
  if (item = nil) then
  begin
    ShowMessage('Item não encontrado.');
    Exit;
  end;

  try
    mnSalvarClick(Self);
  except
    on E: Exception do
    begin
      ShowMessage('Falha ao salvar antes de executar: ' + E.Message);
      Exit;
    end;
  end;

  // programa roda numa janela de console própria (permite digitar)
  if item.DirName <> '' then
    if IniciarRunConsole(item, IncludeTrailingPathDelimiter(item.DirName) +
      item.FileName, False) then Exit;

  // sem console: a saída do programa é capturada num memo oculto e depois vai
  // para o canal do Output junto com as etapas da execução
  if FRunCapture = nil then
  begin
    FRunCapture := TMemo.Create(Self);
    FRunCapture.Visible := False;
  end;
  FRunCapture.Lines.Clear;
  item.Resultado := FRunCapture;
  pnInspector.Visible := False;
  if Assigned(vlGlobal) then vlGlobal.Strings.Clear;
  if Assigned(vlLocal)  then vlLocal.Strings.Clear;

  if item.ItemType = ti_PY then Canal := mocPython else Canal := mocBuild;
  if FOutputPanel <> nil then
  begin
    FOutputPanel.Clear(Canal);
    FOutputPanel.AddLine(Canal, '========== Run iniciado em ' +
      FormatDateTime('dd/mm/yyyy hh:nn:ss', Now) + ' ==========');
    if item.DirName <> '' then
      FOutputPanel.AddStep(Canal, 'Arquivo: ' +
        IncludeTrailingPathDelimiter(item.DirName) + item.FileName)
    else
      FOutputPanel.AddStep(Canal, 'Arquivo: ' + tb.Caption);
    FOutputPanel.AddStep(Canal, 'Arquivo salvo.');
    if item.ItemType = ti_PY then
    begin
      if FSetMain.UsePythonConnector then
        FOutputPanel.AddStep(Canal, 'Interpretador: Python embutido (PythonConnector)')
      else if FSetMain.DLLPath <> '' then
        FOutputPanel.AddStep(Canal, 'Interpretador: ' + FSetMain.DLLPath)
      else
        FOutputPanel.AddStep(Canal, 'Comando: ' + FSetMain.RunScript + ' ' + item.FileName);
    end
    else
      FOutputPanel.AddStep(Canal, 'Comando: ' + FSetMain.RunScript);
    FOutputPanel.AddStep(Canal, 'Executando...');
    FOutputPanel.AddLine(Canal, '---------- saída do programa ----------');
    FOutputPanel.Select(Canal);
  end;
  CommandShowOutput(Self);
  Application.ProcessMessages;

  StartTick := GetTickCount64;
  try
    item.Run;
  except
    on E: Exception do
    begin
      FRunCapture.Lines.Add('Exceção: ' + E.Message);
      FinalizaLog;
      Exit;
    end;
  end;
  FinalizaLog;

  syn := item.syn;
  if item.Error then
  begin
    if InRangeY(syn, item.LinhaError) then
      syn.CaretY := item.LinhaError;
    Exit;
  end;

  if (item.PythonCtrl <> nil) and item.PythonCtrl.VarsCheck then
  begin
    gil := item.PythonCtrl.PythonEngine.PyGILState_Ensure();
    try
      globalsDict := item.PythonCtrl.PythonEngine.PyEval_GetGlobals();
      localsDict  := item.PythonCtrl.PythonEngine.PyEval_GetLocals();

      n := item.PythonCtrl.VarListGlobal_Size;
      for i := 0 to n - 1 do
      begin
        keyObj := item.PythonCtrl.PythonEngine.PyList_GetItem(item.PythonCtrl.VarsGlobalKeys, i);
        if keyObj <> nil then
        begin
          nameU := item.PythonCtrl.PythonEngine.PyUnicodeAsString(keyObj);
          nameS := UTF8Encode(nameU);

          valS := '';
          if globalsDict <> nil then
          begin
            valObj := item.PythonCtrl.PythonEngine.PyDict_GetItem(globalsDict, keyObj);
            if valObj <> nil then
            begin
              reprObj := item.PythonCtrl.PythonEngine.PyObject_Repr(valObj);
              try
                if reprObj <> nil then
                begin
                  valU := item.PythonCtrl.PythonEngine.PyUnicodeAsString(reprObj);
                  valS := UTF8Encode(valU);
                end;
              finally
                if reprObj <> nil then
                  item.PythonCtrl.PythonEngine.Py_DecRef(reprObj);
              end;
            end;
          end;

          AddRowSafe(vlGlobal, nameS, valS);
        end;
      end;

      n := item.PythonCtrl.VarListLocal_Size;
      for i := 0 to n - 1 do
      begin
        keyObj := item.PythonCtrl.PythonEngine.PyList_GetItem(item.PythonCtrl.VarsLocalKeys, i);
        if keyObj <> nil then
        begin
          nameU := item.PythonCtrl.PythonEngine.PyUnicodeAsString(keyObj);
          nameS := UTF8Encode(nameU);

          valS := '';
          if localsDict <> nil then
          begin
            valObj := item.PythonCtrl.PythonEngine.PyDict_GetItem(localsDict, keyObj);
            if valObj <> nil then
            begin
              reprObj := item.PythonCtrl.PythonEngine.PyObject_Repr(valObj);
              try
                if reprObj <> nil then
                begin
                  valU := item.PythonCtrl.PythonEngine.PyUnicodeAsString(reprObj);
                  valS := UTF8Encode(valU);
                end;
              finally
                if reprObj <> nil then
                  item.PythonCtrl.PythonEngine.Py_DecRef(reprObj);
              end;
            end;
          end;

          AddRowSafe(vlLocal, nameS, valS);
        end;
      end;

    finally
      item.PythonCtrl.PythonEngine.PyGILState_Release(gil);
    end;

    pnInspector.Visible := True;
  end;
end;

{ Python usado no Run: primeiro o runtime instalado com o MNote2
  (runtime\python\libs\windows\x86\python.exe), depois o configurado. }
function TfrmMNote.PythonExecutavel: string;
var
  Bundled: string;
begin
  Result := '';
  Bundled := ResolveBundledPythonPath(1);
  if (Bundled <> '') and FileExists(Bundled) then
    Exit(Bundled);
  if FSetMain <> nil then
    Result := ResolvePythonExecutable(FSetMain.DLLPath);
end;

{ O Python embutido (com arquivo ._pth) não põe a pasta do script no
  sys.path; um inicializador faz isso e roda o script como __main__. }
function PythonComandoRun(const AExe, AArquivo: string): string;
var
  SR: TSearchRec;
  Isolado: Boolean;
  Boot: string;
  L: TStringList;
begin
  Result := '"' + AExe + '" -u "' + AArquivo + '"';
  Isolado := FindFirst(IncludeTrailingPathDelimiter(ExtractFileDir(AExe)) + '*._pth',
    faAnyFile, SR) = 0;
  if Isolado then FindClose(SR) else Exit;
  Boot := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'mnote_run_boot.py';
  L := TStringList.Create;
  try
    L.Add('import os, sys, runpy');
    L.Add('_f = os.path.abspath(sys.argv[1])');
    L.Add('sys.argv = sys.argv[1:]');
    L.Add('sys.path.insert(0, os.path.dirname(_f))');
    L.Add('runpy.run_path(_f, run_name="__main__")');
    try
      L.SaveToFile(Boot);
    except
      Exit;
    end;
  finally
    L.Free;
  end;
  Result := '"' + AExe + '" -u "' + Boot + '" "' + AArquivo + '"';
end;

{ Abre uma janela de console rodando o arquivo. Retorna False quando não há
  como rodar em console (o chamador usa a execução antiga). }
function TfrmMNote.IniciarRunConsole(AItem: TItem; const AArquivo: string;
  AForcarPython: Boolean): Boolean;
var
  Exe, Cmd, Erro, Pasta: string;
  Python: Boolean;
begin
  Result := False;
  if (FConsoleRunner = nil) or (AItem = nil) or (AArquivo = '') then Exit;
  if AItem.IsMultiCADScript then Exit;
  Python := AForcarPython or (AItem.ItemType = ti_PY);
  if Python then
  begin
    Exe := PythonExecutavel;
    if Exe = '' then
    begin
      if FOutputPanel <> nil then
        FOutputPanel.AddStep(mocPython, 'python.exe não encontrado; usando o Python embutido (sem console).');
      Exit;
    end;
    Cmd := PythonComandoRun(Exe, AArquivo);
    FConsoleCanal := mocPython;
  end
  else
  begin
    if (FSetMain = nil) or (Trim(FSetMain.RunScript) = '') then Exit;
    Cmd := FSetMain.RunScript;
    FConsoleCanal := mocBuild;
  end;
  Pasta := ExtractFileDir(AArquivo);

  Result := True;  // daqui em diante o resultado é registrado no log
  if FOutputPanel <> nil then
  begin
    FOutputPanel.Clear(FConsoleCanal);
    FOutputPanel.AddLine(FConsoleCanal, '========== Run iniciado em ' +
      FormatDateTime('dd/mm/yyyy hh:nn:ss', Now) + ' ==========');
    FOutputPanel.AddStep(FConsoleCanal, 'Arquivo: ' + AArquivo);
    if Python then
      FOutputPanel.AddStep(FConsoleCanal, 'Interpretador: ' + Exe);
    FOutputPanel.AddStep(FConsoleCanal, 'Pasta de trabalho: ' + Pasta);
    FOutputPanel.AddStep(FConsoleCanal, 'Comando: ' + Cmd);
    FOutputPanel.AddStep(FConsoleCanal, 'Abrindo a janela de console...');
    FOutputPanel.Select(FConsoleCanal);
  end;
  CommandShowOutput(Self);

  if not FConsoleRunner.Start('MNote2 - ' + ExtractFileName(AArquivo), Cmd,
    Pasta, Erro) then
  begin
    if FOutputPanel <> nil then
    begin
      FOutputPanel.AddStep(FConsoleCanal, 'Erro: ' + Erro);
      FOutputPanel.AddLine(FConsoleCanal, '========== Run não executado ==========');
    end;
    MessageHint(Erro);
    Exit;
  end;
  if FOutputPanel <> nil then
  begin
    FOutputPanel.AddStep(FConsoleCanal, Format('Programa rodando no console (PID %d). ' +
      'A entrada e a saída do programa ficam na janela; Stop encerra.',
      [FConsoleRunner.ProcessId]));
  end;
end;

procedure TfrmMNote.ConsoleFinished(Sender: TObject; AExitCode: Integer;
  ADurationMS: QWord; const AError: string);
var
  Duracao: string;
begin
  if FOutputPanel = nil then Exit;
  if ADurationMS < 1000 then
    Duracao := IntToStr(ADurationMS) + ' ms'
  else if ADurationMS < 60000 then
    Duracao := FormatFloat('0.0', ADurationMS / 1000) + ' s'
  else
    Duracao := Format('%d min %d s', [ADurationMS div 60000, (ADurationMS mod 60000) div 1000]);
  if AError <> '' then
    FOutputPanel.AddStep(FConsoleCanal, 'Erro ao acompanhar o processo: ' + AError);
  FOutputPanel.AddStep(FConsoleCanal, Format('Console fechado. Programa finalizado com código %d; ' +
    'janela aberta por %s.', [AExitCode, Duracao]));
  if AExitCode = 0 then
    FOutputPanel.AddLine(FConsoleCanal, '========== Execução concluída ==========')
  else
    FOutputPanel.AddLine(FConsoleCanal, '========== Execução terminou com erro ==========');
  FOutputPanel.Select(FConsoleCanal);
end;

procedure TfrmMNote.RodaSQL();
var
  tb: TTabSheet;
  syn: TSynEdit;
  item: TItem;
begin
   tb := pgMain.ActivePage;
   item := TItem(tb.Tag);
   syn := item.syn;

   if(frmmquery2.zconpost.Connected) then
   begin
      frmmquery2.edSQLPost.text := syn.Lines.text;
      frmmquery2.pgmain.ActivePage :=  frmmquery2.tspostgree;
      frmmquery2.show;
      frmmquery2.OpenSelectPost();
   end;
   if(frmmquery2.zconmysql.Connected) then
   begin
      frmmquery2.pgmain.ActivePage :=  frmmquery2.tsMysql;
      frmmquery2.edSQL.text := syn.Lines.text;
      frmmquery2.show;
      frmmquery2.OpenSelectMy();
   end;
end;

procedure TfrmMNote.MudaDoc();
var
  tb       : TTabSheet;
  item     : TItem;
  fullfile : string;
begin
  pnChatGPT.Visible := False;

  if pgMain.ActivePage = nil then Exit;

  tb := pgMain.ActivePage;
  item := TItem(tb.Tag);
  if item = nil then Exit;

  fullfile := IncludeTrailingPathDelimiter(item.DirName) + item.FileName + '.RIA';

  if FileExists(fullfile) then
  begin
    try
      meDialog.Lines.LoadFromFile(fullfile);
    except
      on E: Exception do
        MessageHint('Erro ao carregar arquivo: ' + E.Message);
    end;
  end
  else
  begin
    meDialog.Clear;
  end;
end;



function TfrmMNote.FileLoad(const FullName: string): Boolean;
var
  alvo: string;
begin
  Result := False;

  if Trim(FullName) = '' then
  begin
    LoadArquivo('');

    Result := (pgMain.PageCount > 0);
    Exit;
  end;

  alvo := ExpandFileName(FullName);

  if not FileExists(alvo) then
  begin
    MessageHint('File not found: ' + alvo);
    Exit(False);
  end;

  LoadArquivo(alvo);


  Result := ExistFileOpen(alvo);
end;

function TfrmMNote.FileNewSave(const FullName: string; Texto: widestring
  ): boolean;
var
   tb : TTabSheet;
   item: TItem;
   syn : TSynEdit;
begin
  Result := False;

  NovoItem();
  if (pgMain.ActivePage <> nil) then
  begin
    tb := pgMain.ActivePage;
    if (tb = nil) then Exit(False);

    item := TItem(tb.Tag);
    if item = nil then Exit(False);

    syn  := item.syn;
    syn.Text := Texto;

    item.DirName  := ExtractFileDir(FullName);
    item.FileName := ExtractFileName(FullName);
    item.FileExt  := ExtractFileExt(FullName);

    if (item.FileName <> '') then
      tb.Caption := ExtractFileName(item.FileName);

    if (FullName <> '') then
    begin
      try
        item.Savefile(FullName);
        item.Salvo := True;
        Result := True;
      except
        on E: Exception do
        begin
          MessageHint('Erro ao salvar arquivo: ' + E.Message);
          Result := False;
        end;
      end;
    end;

    pgMain.ActivePage := tb;
    UpdateIDEStatus;
  end;
end;

function TfrmMNote.FindFilePage(const Arquivo: string): Integer;
var
  i: Integer;
  item: TItem;
  alvo, atual: string;
begin
  Result := -1;
  if Trim(Arquivo) = '' then Exit;

  alvo := ExpandFileName(Arquivo);

  for i := 0 to pgMain.PageCount - 1 do
  begin
    item := TItem(pgMain.Pages[i].Tag);
    if item <> nil then
    begin
      if item.FileName <> '' then
        atual := ExpandFileName(IncludeTrailingPathDelimiter(item.DirName) + item.FileName)
      else
        atual := '';

      if (atual <> '') and SameText(alvo, atual) then
      begin
        Result := i;
        Exit;
      end;
    end;
  end;
end;

function TfrmMNote.ExistFileOpen(Arquivo: string): boolean;
begin
  Result := FindFilePage(Arquivo) <> -1;
end;

procedure TfrmMNote.synChange(Sender: TObject);
var
  item : TItem;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  item.mudou();
  UpdateIDEStatus;
  if FSearchPanel <> nil then
    FSearchPanel.EditorChanged;
end;

procedure TfrmMNote.UpdateIDEStatus;
var
  Item: TItem;
  FullName, ProjectName: string;
  HasProject: Boolean;
begin
  HasProject := (FProjectContext <> nil) and FProjectContext.IsOpen;
  if Panel1 <> nil then
    Panel1.Visible := HasProject;
  if FTopBarMenuItem <> nil then
    FTopBarMenuItem.Checked := HasProject;

  if HasProject then
    ProjectName := FProjectContext.DisplayName
  else ProjectName := '';
  if (pgMain.ActivePage = nil) or (pgMain.ActivePage.Tag = 0) then
  begin
    if FIDEShell <> nil then
      FIDEShell.SetActiveEditor(nil, '', ProjectName);
    if FSearchPanel <> nil then
      FSearchPanel.SetActiveEditor(nil, '');
    Exit;
  end;
  Item := TItem(pgMain.ActivePage.Tag);
  FullName := Item.FileName;
  if Item.DirName <> '' then
    FullName := IncludeTrailingPathDelimiter(Item.DirName) + Item.FileName;
  if FIDEShell <> nil then
    FIDEShell.SetActiveEditor(Item.syn, FullName, ProjectName,
      Item.LanguageProfile.Name);
  if FSearchPanel <> nil then
    FSearchPanel.SetActiveEditor(Item.syn, FullName);
  if FSolutionExplorer <> nil then FSolutionExplorer.SelectFile(FullName);
  UpdateLanguageUI;
end;

procedure TfrmMNote.UpdateLanguageUI;
var
  PageItem: TItem;
  Profile: TMNoteLanguageProfile;
begin
  if (FLanguageToolbar = nil) or (pgMain.ActivePage = nil) or
    (pgMain.ActivePage.Tag = 0) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  Profile := PageItem.LanguageProfile;
  if (FThemeService <> nil) and (PageItem.syn <> nil) then
    TMNoteThemeApplier.Apply(PageItem.syn, FThemeService.Current);
  FLanguageToolbar.SetProfile(Profile);
  RefreshPropertiesInspector;
end;

procedure TfrmMNote.SynEditkey(Sender: TObject; var Key: char);
var
  syn : TSynEdit;
  PageItem: TItem;
begin
   syn := TSynedit(Sender);
   if (syn.Parent is TTabSheet) and (TTabSheet(syn.Parent).Tag <> 0) then
   begin
     PageItem := TItem(TTabSheet(syn.Parent).Tag);
     PageItem.HandleEditorKeyPress(Key);
   end;
   case Key of
      char(VK_C):
      begin
      end;
      char(VK_V):
      begin
      end;
      char(VK_X):
      begin
        syn.CommandProcessor(TSynEditorCommand(ecCut), ' ', nil);
      end;
   end;
end;

function TfrmMNote.SubmeteChatGPT(info: string): string;
var
  resultado : string;
begin
  if (FSetMain.CHATGPT = '') then
  begin
    Resultado := 'Inclua o token do chatgpt';
  end
  else
  begin
    Resultado:= 'Not yet';
  end;
  result := resultado;
end;

procedure TfrmMNote.FocarSynEdit(Data: PtrInt);
var
  ASyn: TSynEdit;
begin
  try
    ASyn := TSynEdit(Data);
    if (ASyn <> nil) and (pgMain <> nil) and (pgMain.ActivePage <> nil) and
       (ASyn.Parent = pgMain.ActivePage) then
    begin
      ActiveControl := ASyn;
      if Self.CanFocus and ASyn.CanFocus then
        ASyn.SetFocus;
    end;
  except
    // Ignora silenciosamente falha de foco se o controle/form não estiver pronto
  end;
end;

procedure TfrmMNote.Carregar(arquivo : String);
var
  tb  : TTabSheet;
  syn : TSynEdit;
  item: TItem;
  idx : Integer;
  ext : string;
  txt : string;
  fileSize: Int64;
  SR: TSearchRec;
begin
  RegistraEventosLog('--------------------------------------------------');
  RegistraEventosLog('[Ponto 1] Carregar: Solicitada carga do arquivo: "' + arquivo + '"');

  // Ponto 1: Verificação de existência e tamanho do arquivo
  if not FileExists(arquivo) then
  begin
    RegistraEventosLog('[Ponto 1 ERRO]: Arquivo nao existe no disco: ' + arquivo);
    MessageHint(arquivo + ' not exists');
    Exit;
  end;

  fileSize := 0;
  if FindFirst(arquivo, faAnyFile, SR) = 0 then
  begin
    fileSize := SR.Size;
    FindClose(SR);
  end;
  RegistraEventosLog(Format('[Ponto 1 OK]: Arquivo encontrado no disco. Tamanho: %d bytes', [fileSize]));

  // Ponto 2: Verificação se o arquivo já está aberto em alguma aba
  idx := FindFilePage(arquivo);
  if idx <> -1 then
  begin
    pgMain.ActivePageIndex := idx;
    RegistraEventosLog(Format('[Ponto 2 REUTILIZA]: Arquivo ja esta aberto no indice %d do pgMain. Aba reativada.', [idx]));
    UpdateIDEStatus;
    Exit;
  end;
  RegistraEventosLog('[Ponto 2 OK]: Arquivo nao estava aberto. Prosseguindo para criar nova aba.');

  // Ponto 3: Instanciação da aba e dos componentes (NovoItem)
  RegistraEventosLog('[Ponto 3]: Invocando NovoItem()...');
  tb := NovoItem();
  if (tb = nil) or (tb.Tag = 0) then
  begin
    RegistraEventosLog('[Ponto 3 ERRO]: NovoItem() falhou ou retornou Tag=0');
    MessageHint('Erro ao criar aba no editor');
    Exit;
  end;

  item := TItem(tb.Tag);
  if (item = nil) then
  begin
    RegistraEventosLog('[Ponto 3 ERRO]: Objeto TItem(tb.Tag) e nil');
    Exit;
  end;

  syn := item.syn;
  if (syn = nil) then
  begin
    RegistraEventosLog('[Ponto 3 ERRO]: Instancia syn (TSynEdit) no TItem e nil');
    Exit;
  end;
  RegistraEventosLog(Format('[Ponto 3 OK]: Aba instanciada com sucesso. (Caption Inicial: "%s", Pointer Item: %p, Pointer Syn: %p)',
    [tb.Caption, Pointer(item), Pointer(syn)]));

  // Ponto 4: Atribuição de caminhos e extensão
  item.DirName  := ExtractFileDir(arquivo);
  item.FileExt  := ExtractFileExt(arquivo);
  item.FileName := ExtractFileName(arquivo);

  if (item.DirName = '') and (FSetMain <> nil) then
    item.DirName := ExtractFileDir(FSetMain.Defaultfolder);

  ext := LowerCase(ExtractFileExt(arquivo));
  RegistraEventosLog(Format('[Ponto 4 OK]: Diretorio: "%s", Arquivo: "%s", Extensao: "%s"',
    [item.DirName, item.FileName, item.FileExt]));

  // Ponto 5: Leitura do arquivo via item.Loadfile
  RegistraEventosLog('[Ponto 5]: Executando item.Loadfile("' + arquivo + '")...');
  try
    item.Loadfile(arquivo);
    ApplyThemeToAll;
    MudaDoc();
    RegistraEventosLog('[Ponto 5 OK]: item.Loadfile concluido sem excecoes.');
  except
    on E: Exception do
    begin
      tb.Free;
      RegistraEventosLog('[Ponto 5 ERRO]: Excecao em item.Loadfile: ' + E.Message);
      MessageHint('File cannot be read: ' + E.Message);
      Exit;
    end;
  end;

  // Ponto 6: Processamento especial para arquivos binários (PDF/DOC/DOCX)
  if (ext = '.pdf') or (ext = '.doc') or (ext = '.docx') then
  begin
    RegistraEventosLog('[Ponto 6]: Extensao binaria detectada (' + ext + '). Invocando LoadBinaryDocAsText...');
    txt := LoadBinaryDocAsText(arquivo);
    if syn <> nil then
      syn.Lines.Text := txt;
    RegistraEventosLog(Format('[Ponto 6 OK]: Texto extraido. Tamanho: %d caracteres.', [Length(txt)]));
    if Trim(txt) = '' then
      MessageHint('Nenhum texto extraído de ' + ExtractFileName(arquivo));
  end;

  // Ponto 7: Configuração de propriedades visuais da aba
  tb.Tag        := PtrInt(item);
  tb.ImageIndex := 0;
  tb.PopupMenu  := popFechar;
  tb.TabVisible := True;
  tb.Visible    := True;

  item.Salvo := True;

  if (syn <> nil) and ((FileGetAttr(arquivo) and faReadOnly) <> 0) then
    syn.ReadOnly := True;

  if item.Nome <> '' then
    tb.Caption := item.Nome
  else
    tb.Caption := ExtractFileName(arquivo);

  RegistraEventosLog(Format('[Ponto 7 OK]: Titulo final da aba configurado: "%s"', [tb.Caption]));

  // Ponto 8: Garantia de visibilidade e alinhamento do editor
  pnclient.Visible := True;
  pgMain.Visible := True;
  pgMain.ActivePage := tb;
  if syn <> nil then
  begin
    syn.Parent := tb;
    syn.Align := alClient;
    syn.Visible := True;
    syn.BringToFront;
    syn.Invalidate;
    ActiveControl := syn;
    if Self.CanFocus and syn.CanFocus then
    begin
      try
        syn.SetFocus;
      except
        // Ignora se o SO/janela não permitir foco no momento
      end;
    end;
  end;
  pgMain.Refresh;
  Application.ProcessMessages;
  RegistraEventosLog('[Ponto 8 OK]: Controles visuais pnclient, pgMain e syn forçados para Visible=True e focados.');

  // Ponto 9: Sincronização do estado da IDE
  UpdateIDEStatus;
  RegistraEventosLog('[Ponto 9 OK]: UpdateIDEStatus executado.');

  // Ponto 10: Verificação final do estado de exibição
  if (syn <> nil) then
  begin
    RegistraEventosLog(Format('[Ponto 10 CONCLUSÃO]: CARGA FINALIZADA COM SUCESSO! Aba: "%s", Linhas no SynEdit: %d, CharCount: %d, Total Abas no pgMain: %d',
      [tb.Caption, syn.Lines.Count, Length(syn.Text), pgMain.PageCount]));
  end
  else
  begin
    RegistraEventosLog('[Ponto 10 ALERTA]: Carga finalizada, porem syn (TSynEdit) e nil na aba "' + tb.Caption + '"');
  end;
  RegistraEventosLog('--------------------------------------------------');
end;

procedure TfrmMNote.LoadArquivo(arquivo : string);
begin
  if (arquivo = '') then
  begin
    RegistraEventosLog('LoadArquivo: Abrindo dialogo de selecao de arquivo...');
    if (FSetMain <> nil) and (FSetMain.DEFAULTFOLDER <> '') then
      OpenDialog1.InitialDir := FSetMain.DEFAULTFOLDER
    else
      OpenDialog1.InitialDir := GetCurrentDir;

    try
      if OpenDialog1.execute then
      begin
        if FileExists(OpenDialog1.FileName) then
        begin
          RegistraEventosLog('LoadArquivo: Arquivo selecionado no dialogo: ' + OpenDialog1.FileName);
          Carregar(OpenDialog1.FileName);
          Application.ProcessMessages;
        end
        else
        begin
          RegistraEventosLog('LoadArquivo [AVISO]: Arquivo selecionado nao existe: ' + OpenDialog1.FileName);
          MessageHint('File not found!');
        end;
      end
      else
        RegistraEventosLog('LoadArquivo: Dialogo cancelado pelo usuario.');
    except
      on E: Exception do
      begin
        RegistraEventosLog('LoadArquivo [ERRO]: Excecao no dialogo de selecao: ' + E.Message);
        MessageHint('Erro ao carregar arquivo: ' + E.Message);
      end;
    end;
  end
  else
  begin
    RegistraEventosLog('LoadArquivo: Solicitada abertura direta do arquivo: ' + arquivo);
    if FileExists(arquivo) then
    begin
      try
        Carregar(arquivo);
      except
        on E: Exception do
        begin
          RegistraEventosLog('LoadArquivo [ERRO]: Falha ao carregar arquivo "' + arquivo + '": ' + E.Message);
          MessageHint('Erro ao carregar arquivo: ' + E.Message);
        end;
      end;
    end
    else
    begin
      RegistraEventosLog('LoadArquivo [AVISO]: Arquivo informado nao existe: ' + arquivo);
      MessageHint('File not found!');
    end;
  end;
end;

procedure TfrmMNote.NewContext;
begin
  mequestion.Text := '';
end;

procedure TfrmMNote.FazPergunta;
begin
   FPendingAIInputWasVoice := False;
   pnWait.Visible:=true;
   Application.ProcessMessages;
   QuestionChat();
   pnWait.Visible:=false;
end;

procedure TfrmMNote.CarregarHistorico();
var
  arquivo : string;
  syn : TSynEdit;
  item : TItem;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  arquivo := IncludeTrailingPathDelimiter(item.DirName) + item.FileName + '_historico.RIA';

  if FileExists(arquivo) then
    meChatHist.Lines.LoadFromFile(arquivo)
  else
    meChatHist.Clear;
end;

function TfrmMNote.NovoItem():TTabSheet;
var
   tb : TTabSheet;
   syn : TSynEdit;
   item : TItem;
begin
  tb := pgMain.AddTabSheet();

  syn := TSynEdit.Create(tb);
  syn.Parent := tb;
  syn.Align:= alClient;
  syn.Visible := True;
  syn.Lines.Clear;
  syn.PopupMenu := popSysEdit;
  syn.OnChange:= @synChange;
  syn.Font := FSetMain.Font;
  syn.OnKeyPress:= @SynEditkey;

  item := TItem.create(self);
  item.AtribuiNovoNome();
  item.syn := syn;
  if FThemeService <> nil then
    TMNoteThemeApplier.Apply(syn, FThemeService.Current);

  tb.PopupMenu := popFechar;
  tb.Tag:= PtrInt(item);
  tb.ImageIndex:=0;

  tb.Caption:= item.Nome;
  pnclient.Visible := True;
  pgMain.Visible := True;
  pgMain.ActivePage := tb;
  pgMain.Refresh();
  application.ProcessMessages;
  UpdateIDEStatus;
  result := tb;
end;

procedure TfrmMNote.CloseTab(APage: TTabSheet = nil);
var
  page: TTabSheet;
  item: TItem;
begin
  if APage <> nil then
    page := APage
  else
    page := pgMain.ActivePage;

  if page = nil then Exit;
  item := TItem(page.Tag);

  // Os painéis mantêm referências ao editor ativo para busca, caret e status.
  // Desconecte-os enquanto o editor ainda existe; após remover a aba,
  // UpdateIDEStatus ligará a próxima aba ativa.
  if FSearchPanel <> nil then
    FSearchPanel.SetActiveEditor(nil, '');
  if FIDEShell <> nil then
    FIDEShell.SetActiveEditor(nil, '', '');

  // O item ainda precisa do editor vivo para remover handlers, completion e
  // highlighter no destrutor. Limpe o Tag e libere-o antes da aba, que é dona
  // do TSynEdit.
  page.Tag := 0;
  if item <> nil then
    item.Free;

  page.PageControl := nil;
  page.Free;
  SyncLastFilesFromTabs;
  UpdateIDEStatus;
end;

procedure TfrmMNote.RunCloseTabTest(Data: PtrInt);
begin
  NovoItem;
  CloseTab;
  Application.Terminate;
end;

procedure TfrmMNote.RunSolutionExplorerTest(Data: PtrInt);
var
  Tables: TStringList;
begin
  if (ParamCount < 2) or not DirectoryExists(ParamStr(2)) or
    (FSolutionExplorer = nil) then Halt(1);
  Tables := TStringList.Create;
  try
    Tables.Add('public.clientes');
    Tables.Add('public.pedidos');
    FSolutionExplorer.SetProject(ParamStr(2), 'Projeto de teste', '',
      mpkFolder);
    FSolutionExplorer.SetDatabase('teste.db', Tables);
    if not FSolutionExplorer.ContainsNode('projeto.lpi') then Halt(1);
    if not FSolutionExplorer.ContainsNode('src') then Halt(1);
    if not FSolutionExplorer.ContainsNode('Banco de dados ''teste.db''') then
      Halt(1);
    if not FSolutionExplorer.ContainsNode('Tabelas (2)') then Halt(1);
    if not FSolutionExplorer.ContainsNode('public.clientes') then Halt(1);
    if not FSolutionExplorer.ContainsNode('public.pedidos') then Halt(1);
  finally
    Tables.Free;
  end;
  Application.Terminate;
end;

procedure TfrmMNote.OpenSolutionDiagram(Sender: TObject; const AContextId, ATable: string);
begin
  if frmmquery2 <> nil then frmmquery2.OpenDiagramContext(AContextId, ATable);
end;

procedure TfrmMNote.SyncSolutionDatabaseFromMQuery;
var
  DatabaseName, ContextId: string;
  Tables: TStringList;
  I: Integer;
begin
  if (FSolutionExplorer = nil) or (frmmquery2 = nil) then Exit;
  Tables := TStringList.Create;
  try
    FSolutionExplorer.ClearDatabase;
    for I := 0 to 4 do
      if frmmquery2.GetDatabaseTree(I, DatabaseName, ContextId, Tables) then
        FSolutionExplorer.AddDatabaseContext(DatabaseName, ContextId, Tables);
    FSolutionExplorer.Refresh;
  finally Tables.Free; end;
end;

procedure TfrmMNote.AnalisaFonte();
begin
   pnChatGPT.Visible:=true;
end;

procedure TfrmMNote.CarregarParametros();
var
  i: Integer;
  Lista: TStringList;
begin
  Lista := TStringList.Create;
  try
    for i := 1 to ParamCount do Lista.Add(ParamStr(i));
    AbrirArquivos(Lista);
  finally
    Lista.Free;
  end;
end;

{ O MNote2 que a pessoa abriu depois entregou os arquivos dele e saiu. Com uma
  pergunta na tela, eles esperam ela ser respondida. }
procedure TfrmMNote.InstanceTimer(Sender: TObject);
var
  MultiCAD: string;
begin
  FInstanceTimer.Enabled := False;
  try
    if MNoteTakeRequest(FInstanceFiles, MultiCAD) then
    begin
      FInstanceShow := True;
      if (MultiCAD <> '') and FileExists(MultiCAD) then MultiCADExecutable := MultiCAD;
    end;
    if not FInstanceShow or (Application.ModalLevel > 0) then Exit;
    FInstanceShow := False;
    if WindowState = wsMinimized then WindowState := wsNormal;
    Application.BringToFront;
    BringToFront;
    AbrirArquivos(FInstanceFiles);
    FInstanceFiles.Clear;
  finally
    FInstanceTimer.Enabled := True;
  end;
end;

procedure TfrmMNote.AbrirArquivos(Arquivos: TStrings);
var
  i: Integer;
  p: string;
begin
  for i := 0 to Arquivos.Count - 1 do
  begin
    p := Arquivos[i];
    { Projeto MNote passado na linha de comando: ativa o projeto em vez de
      abrir o JSON como texto. }
    if FileExists(p) and SameText(Copy(p, Length(p) - 14, 15), '.mnoteproj.json') then
    begin
      ActivateProject(ExpandFileName(p), True);
      Continue;
    end;
    { ja aberto: Carregar so mostra a aba, sem reler o arquivo }
    if FileExists(p) then
    begin
      Carregar(p);

      Application.ProcessMessages;
    end;
  end;
end;

procedure TfrmMNote.CarregarOld();
var
   a : integer;
   lista : TStringlist;
   strparametros : string;
   info : string;
begin
  strparametros := FsetMain.lastfiles;
  lista := TStringList.create;
  try
    lista.Delimiter := ' ';
    lista.DelimitedText :=  strparametros;
    for a  := 0 to lista.Count-1 do
    begin
       info := lista[a];
       if(FileExists(info)) then
       begin
         if not ExistFileOpen(info) then
           Carregar(info);
         Application.ProcessMessages;
       end;
    end;
  finally
    lista.Free;
  end;
  application.ProcessMessages;
end;

procedure TfrmMNote.InitializeCommands;
var
  NavigationMenu, GoDefinitionItem, FindReferencesItem: TMenuItem;
  AIMenu, AICompletionItem, AIProposeItem, AILabItem, AIApplyItem,
  AIFixItem, AIImplementItem, AIUndoItem, AIRedoItem: TMenuItem;
begin
  FreeAndNil(FCommandRegistry);
  FCommandRegistry := TMNoteCommandRegistry.Create;
  FCommandRegistry.RegisterCommand('file.open', 'Abrir arquivo', 'Arquivo',
    mnCarregar.ShortCut, @CommandOpen);
  FCommandRegistry.RegisterCommand('file.save', 'Salvar', 'Arquivo',
    mnSalvar.ShortCut, @CommandSave);
  FCommandRegistry.RegisterCommand('file.save_all', 'Salvar Tudo', 'Arquivo',
    MenuItem9.ShortCutKey2, @CommandSaveAll);
  FCommandRegistry.RegisterCommand('file.close', 'Fechar documento', 'Arquivo',
    mnFechar.ShortCut, @CommandClose);
  FCommandRegistry.RegisterCommand('search.find_tab', 'Pesquisa na aba', 'Pesquisar',
    ShortCut(VK_F, [ssCtrl]), @CommandFind);
  FCommandRegistry.RegisterCommand('search.find_files', 'Pesquisa em fontes', 'Pesquisar',
    ShortCut(VK_F, [ssCtrl, ssShift]), @CommandFindFiles);
  FCommandRegistry.RegisterCommand('search.find_directory', 'Pesquisa por diretório', 'Pesquisar',
    0, @CommandFindDirectory);
  FCommandRegistry.RegisterCommand('search.replace_tab', 'Substituir na aba', 'Pesquisar',
    ShortCut(VK_H, [ssCtrl]), @CommandReplace);
  FCommandRegistry.RegisterCommand('project.new', 'Novo Projeto', 'Projeto', 0,
    @CommandProjectNew);
  FCommandRegistry.RegisterCommand('project.open', 'Abrir Projeto',
    'Projeto', 0, @CommandProjectOpen);
  FCommandRegistry.RegisterCommand('project.open_folder', 'Abrir Pasta',
    'Projeto', 0, @CommandProjectOpenFolder);
  FCommandRegistry.RegisterCommand('project.save', 'Salvar Projeto', 'Projeto',
    0, @CommandProjectSave);
  FCommandRegistry.RegisterCommand('project.close', 'Fechar Projeto',
    'Projeto', 0, @CommandProjectClose);
  FCommandRegistry.RegisterCommand('project.refresh',
    'Atualizar Solution Explorer', 'Projeto', 0, @CommandProjectRefresh);
  FCommandRegistry.RegisterCommand('project.build', 'Build', 'Projeto', 0,
    @CommandProjectBuild);
  FCommandRegistry.RegisterCommand('project.rebuild', 'Rebuild', 'Projeto', 0,
    @CommandProjectRebuild);
  FCommandRegistry.RegisterCommand('project.build.stop', 'Parar Build',
    'Projeto', 0, @CommandProjectBuildStop);
  FCommandRegistry.RegisterCommand('project.run', 'Run', 'Projeto', 0,
    @CommandProjectRun);
  FCommandRegistry.RegisterCommand('python.run', 'Run Python', 'Python', 0,
    @CommandPythonRun);
  FCommandRegistry.RegisterCommand('python.stop', 'Stop Python', 'Python', 0,
    @CommandPythonStop);
  FCommandRegistry.RegisterCommand('python.environment', 'Ambiente', 'Python',
    0, @CommandPythonEnvironment);
  FCommandRegistry.RegisterCommand('sql.execute', 'Execute SQL', 'SQL', 0,
    @CommandSQLExecute);
  FCommandRegistry.RegisterCommand('database.show', 'Database', 'SQL', 0,
    @CommandShowDatabase);
  FCommandRegistry.RegisterCommand('database.dictionary', 'Dictionary', 'SQL',
    0, @CommandShowDatabase);
  FCommandRegistry.RegisterCommand('output.show', 'Output', 'IDE', 0,
    @CommandShowOutput);
  FCommandRegistry.RegisterCommand('variables.show', 'Variables', 'Python', 0,
    @CommandShowProperties);
  FCommandRegistry.RegisterCommand('outline.show', 'Outline', 'Pascal', 0,
    @CommandShowOutline);
  FCommandRegistry.RegisterCommand('web.preview', 'Preview', 'Web', 0,
    @CommandWebPreview);
  FCommandRegistry.RegisterCommand('editor.toggle_comment', 'Comentar',
    'Editar', 0, @CommandToggleComment);
  FCommandRegistry.RegisterCommand('symbol.navigate', 'Ir para definição',
    'Navegação', Menus.ShortCut(VK_F12, []), @CommandGotoDefinition);
  FCommandRegistry.RegisterCommand('symbol.references',
    'Localizar todas as referências', 'Navegação',
    Menus.ShortCut(VK_F12, [ssShift]), @CommandFindReferences);
  FCommandRegistry.RegisterCommand('ai.explain_code', 'Explain Code', 'IA',
    0, @CommandAIExplain);
  FCommandRegistry.RegisterCommand('ai.find_bugs', 'Find Bugs', 'IA', 0,
    @CommandAIFindBugs);
  FCommandRegistry.RegisterCommand('ai.suggest_improvement',
    'Suggest Improvement', 'IA', 0, @CommandAISuggestImprovement);
  FCommandRegistry.RegisterCommand('ai.complete_code',
    'Sugerir continuação com IA', 'IA',
    Menus.ShortCut(VK_SPACE, [ssCtrl, ssAlt]), @CommandAICompletion);
  FCommandRegistry.RegisterCommand('ai.propose_change',
    'Propor correção com IA', 'IA', 0, @CommandAIProposeChange);
  FCommandRegistry.RegisterCommand('ai.apply_improvement',
    'Implementar melhoria com IA (altera o fonte)', 'IA', 0,
    @CommandAIApplyImprovement);
  FCommandRegistry.RegisterCommand('ai.fix_bugs',
    'Corrigir o fonte com IA (altera o fonte)', 'IA', 0, @CommandAIFixBugs);
  FCommandRegistry.RegisterCommand('ai.undo_changes',
    'Desfazer alterações da IA (último pedido)', 'IA', 0,
    @CommandAIUndoChanges);
  FCommandRegistry.RegisterCommand('ai.redo_changes',
    'Refazer alterações da IA desfeitas', 'IA', 0, @CommandAIRedoChanges);
  FCommandRegistry.RegisterCommand('ai.implement_last_suggestion',
    'Implementar a última sugestão da IA', 'IA', 0,
    @CommandAIImplementLastSuggestion);
  FCommandRegistry.RegisterCommand('ai.stop', 'Parar IA', 'IA', 0,
    @CommandAIStop);
  FCommandRegistry.RegisterCommand('ai.evaluate',
    'Avaliar a IA principal (bateria de testes)', 'IA', 0, @CommandAIEvaluate);
  FCommandRegistry.RegisterCommand('ai.attach_image',
    'Anexar imagem à pergunta da IA', 'IA', 0, @CommandAIAttachImage);
  FCommandRegistry.RegisterCommand('ai.profiles', 'Configurar IAs',
    'IA', 0, @CommandAIProfiles);
  FCommandRegistry.RegisterCommand('ai.components_lab', 'AI Components Lab',
    'IA', 0, @CommandAIComponentsLab);

  NavigationMenu := TMenuItem.Create(Self);
  NavigationMenu.Caption := 'Navegação';
  NavigationMenu.Name := 'i18n_navigation';
  NavigationMenu.ImageIndex := MNOTE_ICON_NAVIGATE;
  MainMenu1.Items.Add(NavigationMenu);
  GoDefinitionItem := TMenuItem.Create(Self);
  GoDefinitionItem.Caption := 'Ir para definição';
  GoDefinitionItem.ImageIndex := MNOTE_ICON_NAVIGATE;
  GoDefinitionItem.ShortCut := Menus.ShortCut(VK_F12, []);
  GoDefinitionItem.OnClick := @CommandGotoDefinition;
  NavigationMenu.Add(GoDefinitionItem);
  FindReferencesItem := TMenuItem.Create(Self);
  FindReferencesItem.Caption := 'Localizar todas as referências';
  FindReferencesItem.ImageIndex := MNOTE_ICON_SEARCH;
  FindReferencesItem.ShortCut := Menus.ShortCut(VK_F12, [ssShift]);
  FindReferencesItem.OnClick := @CommandFindReferences;
  NavigationMenu.Add(FindReferencesItem);
  AIMenu := TMenuItem.Create(Self);
  AIMenu.Caption := 'IA';
  AIMenu.Name := 'i18n_ai';
  AIMenu.ImageIndex := MNOTE_ICON_AI;
  MainMenu1.Items.Add(AIMenu);
  AICompletionItem := TMenuItem.Create(Self);
  AICompletionItem.Caption := 'Sugerir continuação';
  AICompletionItem.ImageIndex := MNOTE_ICON_AI;
  AICompletionItem.ShortCut := Menus.ShortCut(VK_SPACE, [ssCtrl, ssAlt]);
  AICompletionItem.OnClick := @CommandAICompletion;
  AIMenu.Add(AICompletionItem);
  AIProposeItem := TMenuItem.Create(Self);
  AIProposeItem.Caption := 'Propor correção com IA';
  AIProposeItem.ImageIndex := MNOTE_ICON_AI;
  AIProposeItem.OnClick := @CommandAIProposeChange;
  AIMenu.Add(AIProposeItem);
  AIApplyItem := TMenuItem.Create(Self);
  AIApplyItem.Caption := 'Implementar melhoria com IA';
  AIApplyItem.ImageIndex := MNOTE_ICON_AI;
  AIApplyItem.OnClick := @CommandAIApplyImprovement;
  AIMenu.Add(AIApplyItem);
  AIFixItem := TMenuItem.Create(Self);
  AIFixItem.Caption := 'Corrigir o fonte com IA';
  AIFixItem.ImageIndex := MNOTE_ICON_AI;
  AIFixItem.OnClick := @CommandAIFixBugs;
  AIMenu.Add(AIFixItem);
  AIImplementItem := TMenuItem.Create(Self);
  AIImplementItem.Caption := 'Implementar a última sugestão da IA';
  AIImplementItem.ImageIndex := MNOTE_ICON_AI;
  AIImplementItem.OnClick := @CommandAIImplementLastSuggestion;
  AIMenu.Add(AIImplementItem);
  AIUndoItem := TMenuItem.Create(Self);
  AIUndoItem.Caption := 'Desfazer alterações da IA';
  AIUndoItem.OnClick := @CommandAIUndoChanges;
  AIMenu.Add(AIUndoItem);
  AIRedoItem := TMenuItem.Create(Self);
  AIRedoItem.Caption := 'Refazer alterações da IA';
  AIRedoItem.OnClick := @CommandAIRedoChanges;
  AIMenu.Add(AIRedoItem);
  FAIStopItem := TMenuItem.Create(Self);
  FAIStopItem.Caption := 'Parar IA';
  FAIStopItem.ShortCut := Menus.ShortCut(VK_PAUSE, []);
  FAIStopItem.Enabled := False;
  FAIStopItem.OnClick := @CommandAIStop;
  AIMenu.Add(FAIStopItem);
  AIRedoItem := TMenuItem.Create(Self);
  AIRedoItem.Caption := 'Anexar imagem à pergunta...';
  AIRedoItem.OnClick := @CommandAIAttachImage;
  AIMenu.Add(AIRedoItem);
  AIRedoItem := TMenuItem.Create(Self);
  AIRedoItem.Caption := 'Avaliar a IA principal';
  AIRedoItem.OnClick := @CommandAIEvaluate;
  AIMenu.Add(AIRedoItem);
  AILabItem := TMenuItem.Create(Self);
  AILabItem.Caption := 'AI Components Lab';
  AILabItem.ImageIndex := MNOTE_ICON_LAB;
  AILabItem.OnClick := @CommandAIComponentsLab;
  AIMenu.Add(AILabItem);
end;

procedure TfrmMNote.ExecuteCommand(const ACommandID: string; Sender: TObject);
begin
  if (FCommandRegistry = nil) or
    (not FCommandRegistry.Execute(ACommandID, Sender)) then
    MessageHint('Comando indisponível: ' + ACommandID);
end;

procedure TfrmMNote.CommandOpen(Sender: TObject);
begin
  LoadArquivo('');
end;

procedure TfrmMNote.CommandSave(Sender: TObject);
var
  tb: TTabSheet;
  item: TItem;
begin
  if pgMain.ActivePage = nil then Exit;
  tb := pgMain.ActivePage;
  item := TItem(tb.Tag);
  SalvarTab(tb);
  if item.FileName <> '' then
    MessageHint('Saved in ' + item.FileName);
end;

procedure TfrmMNote.CommandSaveAll(Sender: TObject);
var
  PageIndex: Integer;
begin
  for PageIndex := 0 to pgMain.PageCount - 1 do
    SalvarTab(pgMain.Pages[PageIndex]);
  MessageHint('All Saved!');
end;

procedure TfrmMNote.CommandClose(Sender: TObject);
begin
  CloseTab;
end;

procedure TfrmMNote.CommandFind(Sender: TObject);
begin
  if FSearchPanel <> nil then
    FSearchPanel.ShowFindInTab
  else
    FindDialog1.Execute;
end;

procedure TfrmMNote.CommandFindFiles(Sender: TObject);
begin
  if FSearchPanel <> nil then
    FSearchPanel.ShowFindInFiles;
end;

procedure TfrmMNote.CommandFindDirectory(Sender: TObject);
begin
  if FSearchPanel <> nil then
    FSearchPanel.ShowFindInDirectory;
end;

procedure TfrmMNote.CommandReplace(Sender: TObject);
begin
  if FSearchPanel <> nil then
    FSearchPanel.ShowReplaceInTab
  else
    ReplaceDialog1.Execute;
end;

procedure TfrmMNote.CommandProjectBuild(Sender: TObject);
begin
  StartProjectBuild(False);
end;

procedure TfrmMNote.CommandProjectRebuild(Sender: TObject);
begin
  StartProjectBuild(True);
end;

procedure TfrmMNote.CommandProjectBuildStop(Sender: TObject);
begin
  if FBuildService <> nil then FBuildService.Cancel;
end;

procedure TfrmMNote.StartProjectBuild(ARebuild: Boolean);
var
  ProjectRoot, ErrorText, Exe, WorkDir, Titulo, Origem: string;
  Args: TStringList;
  I: Integer;
begin
  if (FBuildService = nil) or (not GetProjectSearchFolder(ProjectRoot)) then
  begin
    MessageHint('Abra um projeto antes de compilar.');
    Exit;
  end;
  if ARebuild then Titulo := 'Rebuild' else Titulo := 'Build';
  FBuildRebuild := ARebuild;
  if FOutputPanel <> nil then
  begin
    FOutputPanel.Clear(mocBuild);
    FOutputPanel.AddLine(mocBuild, '========== ' + Titulo + ' iniciado em ' +
      FormatDateTime('dd/mm/yyyy hh:nn:ss', Now) + ' ==========');
    FOutputPanel.AddStep(mocBuild, 'Projeto: ' + ProjectRoot);
    FOutputPanel.AddStep(mocBuild, 'Salvando os arquivos abertos...');
    FOutputPanel.Select(mocBuild);
  end;
  if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkOutput);
  SalvarTudo;

  // Mostra o que será executado antes de iniciar
  Args := TStringList.Create;
  try
    if FBuildService.Prepare(ProjectRoot, ARebuild, Exe, WorkDir, Args,
      ErrorText) and (FOutputPanel <> nil) then
    begin
      if FileExists(IncludeTrailingPathDelimiter(ProjectRoot) + '.mnote' +
        PathDelim + 'build.json') then
        Origem := 'perfil .mnote' + PathDelim + 'build.json'
      else
        Origem := 'projeto Lazarus (.lpi)';
      FOutputPanel.AddStep(mocBuild, 'Configuração de compilação: ' + Origem);
      FOutputPanel.AddStep(mocBuild, 'Pasta de trabalho: ' + WorkDir);
      Titulo := Exe;
      for I := 0 to Args.Count - 1 do
        if Pos(' ', Args[I]) > 0 then
          Titulo := Titulo + ' "' + Args[I] + '"'
        else
          Titulo := Titulo + ' ' + Args[I];
      FOutputPanel.AddStep(mocBuild, 'Comando: ' + Titulo);
    end;
  finally
    Args.Free;
  end;

  if FOutputPanel <> nil then
    FOutputPanel.AddStep(mocBuild, 'Compilando...');
  FBuildStartTick := GetTickCount64;
  if not FBuildService.Start(ProjectRoot, ARebuild, ErrorText) then
  begin
    FBuildStartTick := 0;
    if FOutputPanel <> nil then
    begin
      FOutputPanel.AddStep(mocBuild, 'Não foi possível iniciar: ' + ErrorText);
      FOutputPanel.AddLine(mocBuild, '========== Build não executado ==========');
    end;
    MessageHint(ErrorText);
  end;
end;

function TfrmMNote.DuracaoDesde(AStartTick: QWord): string;
var
  MS: QWord;
begin
  Result := '';
  if AStartTick = 0 then Exit;
  MS := GetTickCount64 - AStartTick;
  if MS < 1000 then
    Result := IntToStr(MS) + ' ms'
  else if MS < 60000 then
    Result := FormatFloat('0.0', MS / 1000) + ' s'
  else
    Result := Format('%d min %d s', [MS div 60000, (MS mod 60000) div 1000]);
end;

procedure TfrmMNote.BuildOutput(Sender: TObject; const AText: string;
  AIsStdErr: Boolean);
begin
  if FOutputPanel <> nil then FOutputPanel.Add(mocBuild, AText);
end;

procedure TfrmMNote.BuildCompleted(Sender: TObject; ASuccess: Boolean;
  AExitCode: Integer; const AOutput, AError: string);
begin
  if FProblemsPanel <> nil then
    FProblemsPanel.ParseBuildOutput(AOutput, 'Build');
  if FOutputPanel <> nil then
  begin
    if Trim(AOutput) = '' then
      FOutputPanel.AddStep(mocBuild,
        'O compilador não gerou mensagens (modo silencioso ou nada a relatar).');
    if FBuildStartTick > 0 then
      FOutputPanel.AddStep(mocBuild, Format('Processo finalizado com código %d em %s.',
        [AExitCode, DuracaoDesde(FBuildStartTick)]))
    else
      FOutputPanel.AddStep(mocBuild, Format('Processo finalizado com código %d.', [AExitCode]));
    if (FProblemsPanel <> nil) and (FProblemsPanel.Diagnostics.Count > 0) then
      FOutputPanel.AddStep(mocBuild, Format('%d problema(s) listado(s) na aba Problems.',
        [FProblemsPanel.Diagnostics.Count]));
    if ASuccess then
      FOutputPanel.AddLine(mocBuild, '========== Build concluído com sucesso ==========')
    else
    begin
      if Trim(AError) <> '' then
        FOutputPanel.AddStep(mocBuild, 'Erro: ' + AError);
      FOutputPanel.AddLine(mocBuild, '========== Build falhou ==========');
    end;
    FOutputPanel.Select(mocBuild);
  end;
  FBuildStartTick := 0;
  if not ASuccess then
  begin
    if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkProblems);
    MessageHint(Format('Build falhou (código %d).', [AExitCode]));
  end;
  if FPendingChangeValidation then
  begin
    FPendingChangeValidation := False;
    if ASuccess then
      MessageDlg('Changes', 'Validação pós-Apply concluída com sucesso.',
        mtInformation, [mbOK], 0)
    else if MessageDlg('Changes',
      'A validação pós-Apply falhou. Restaurar agora o change set?',
      mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      if not FChangesPanel.RollbackCurrent then
        MessageDlg('Changes', FChangesPanel.Manager.LastError, mtError,
          [mbOK], 0)
      else
        MessageHint('Rollback concluído após falha de validação.');
    end;
  end;
end;

procedure TfrmMNote.CommandProjectRun(Sender: TObject);
begin
  mnrunClick(Sender);
end;

procedure TfrmMNote.CommandPythonRun(Sender: TObject);
var
  PageItem: TItem;
  StartTick: QWord;
  Ok: Boolean;
  Nome: string;
begin
  if (pgMain.ActivePage = nil) or (FPythonService = nil) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  if PageItem = nil then Exit;
  Nome := PageItem.FileName;
  if Nome = '' then Nome := pgMain.ActivePage.Caption;

  // Roda numa janela de console (permite input()); sem arquivo salvo usa
  // um .py temporário com o texto do editor
  if PageItem.DirName <> '' then
  begin
    try
      mnSalvarClick(Self);
    except
    end;
    Nome := IncludeTrailingPathDelimiter(PageItem.DirName) + PageItem.FileName;
  end
  else
  begin
    Nome := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'mnote_run.py';
    try
      PageItem.syn.Lines.SaveToFile(Nome);
    except
      Nome := '';
    end;
  end;
  if (Nome <> '') and IniciarRunConsole(PageItem, Nome, True) then Exit;
  Nome := PageItem.FileName;
  if Nome = '' then Nome := pgMain.ActivePage.Caption;

  if FOutputPanel <> nil then
  begin
    FOutputPanel.Clear(mocPython);
    FOutputPanel.AddLine(mocPython, '========== Run Python iniciado em ' +
      FormatDateTime('dd/mm/yyyy hh:nn:ss', Now) + ' ==========');
    FOutputPanel.AddStep(mocPython, 'Script: ' + Nome);
    if FPythonService.Python <> nil then
      FOutputPanel.AddStep(mocPython, 'Interpretador: ' + FPythonService.Python.DLLPath);
    if not FPythonService.Python.IsInitialized then
      FOutputPanel.AddStep(mocPython, 'Iniciando o interpretador Python...');
    FOutputPanel.AddStep(mocPython, Format('Executando %d linha(s)...',
      [PageItem.syn.Lines.Count]));
    FOutputPanel.AddLine(mocPython, '---------- saída do programa ----------');
    FOutputPanel.Select(mocPython);
  end;
  CommandShowOutput(Sender);
  Application.ProcessMessages;

  StartTick := GetTickCount64;
  Ok := FPythonService.ExecuteLines(PageItem.syn.Lines);
  if FOutputPanel <> nil then
  begin
    if FPythonService.LastOutput <> '' then
      FOutputPanel.AddLine(mocPython, TrimRight(FPythonService.LastOutput))
    else
      FOutputPanel.AddLine(mocPython, '(o programa não escreveu nada)');
    FOutputPanel.AddLine(mocPython, '---------------------------------------');
    if Ok then
    begin
      FOutputPanel.AddStep(mocPython, 'Execução concluída em ' + DuracaoDesde(StartTick) + '.');
      FOutputPanel.AddLine(mocPython, '========== Run Python concluído ==========');
    end
    else
    begin
      FOutputPanel.AddStep(mocPython, 'Erro: ' + FPythonService.LastError);
      FOutputPanel.AddStep(mocPython, 'Execução interrompida após ' + DuracaoDesde(StartTick) + '.');
      FOutputPanel.AddLine(mocPython, '========== Run Python falhou ==========');
    end;
    FOutputPanel.Select(mocPython);
  end;
end;

procedure TfrmMNote.CommandPythonStop(Sender: TObject);
begin
  if (FConsoleRunner <> nil) and FConsoleRunner.Running then
  begin
    FConsoleRunner.Stop;
    if FOutputPanel <> nil then
      FOutputPanel.AddStep(FConsoleCanal, 'Stop: encerrando o programa e a janela do console...');
  end;
  if FPythonService <> nil then
    FPythonService.Stop;
  MessageHint('Execução Python interrompida.');
end;

procedure TfrmMNote.CommandPythonEnvironment(Sender: TObject);
begin
  if FPythonService = nil then Exit;
  FPythonService.GetDiagnosticReport(meResult.Lines);
  if FOutputPanel <> nil then
  begin
    FOutputPanel.SetText(mocPython, meResult.Text);
    FOutputPanel.Select(mocPython);
  end;
  CommandShowOutput(Sender);
end;

procedure TfrmMNote.CommandSQLExecute(Sender: TObject);
begin
  if frmmquery2 = nil then
    frmmquery2 := Tfrmmquery2.Create(Self);
  RodaSQL;
end;

procedure TfrmMNote.CommandShowDatabase(Sender: TObject);
begin
  if FIDEShell <> nil then
    FIDEShell.ShowToolWindow(twkDatabase);
end;

procedure TfrmMNote.GenerateDataDictionary(Sender: TObject);
var
  Generated: Boolean;
  Completions: TStringList;
begin
  if FDBDictionaryPanel = nil then Exit;
  if FOutputPanel <> nil then
  begin
    FOutputPanel.Select(mocDatabase);
    FOutputPanel.Add(mocDatabase, 'Iniciando leitura de metadados da conexão ativa...' +
      LineEnding);
  end;
  if frmmquery2 = nil then frmmquery2 := Tfrmmquery2.Create(Self);
  Generated := False;
  if frmmquery2.zconpost.Connected then
    Generated := FDBDictionaryPanel.GenerateFor(frmmquery2.zconpost)
  else if frmmquery2.zconsqlite.Connected then
    Generated := FDBDictionaryPanel.GenerateFor(frmmquery2.zconsqlite)
  else
  begin
    MessageHint('Conecte PostgreSQL ou SQLite no MQuery2 antes de gerar o dicionário.');
    frmmquery2.Show;
  end;
  if Generated then
  begin
    if FOutputPanel <> nil then FOutputPanel.Add(mocDatabase,
      'Dicionário gerado: tabelas, colunas e relacionamentos carregados.' +
      LineEnding);
    MNoteAI.SetDatabaseDictionaryCache(FDBDictionaryPanel.Service.AsJSON);
    Completions := TStringList.Create;
    try
      FDBDictionaryPanel.Service.CollectSQLCompletions(Completions);
      MNoteDatabaseCompletions.Update(Completions);
    finally
      Completions.Free;
    end;
    RefreshSolutionDatabase;
    OpenDatabaseDictionaryTab;
  end;
  if (not Generated) and (FOutputPanel <> nil) then
    FOutputPanel.Add(mocDatabase, 'Dicionário não gerado: ' +
      FDBDictionaryPanel.Service.LastError + LineEnding);
end;

procedure TfrmMNote.RefreshSolutionDatabase;
var
  Tables: TStringList;
  Table: TAIDBTableInfo;
  DatabaseName, TableName: string;
  I: Integer;
begin
  if FSolutionExplorer = nil then Exit;
  if (FDBDictionaryPanel = nil) or
    (FDBDictionaryPanel.Service.Dictionary = nil) or
    (FDBDictionaryPanel.Service.Dictionary.DataDictionary = nil) then
  begin
    if frmmquery2 <> nil then SyncSolutionDatabaseFromMQuery
    else FSolutionExplorer.ClearDatabase;
    Exit;
  end;
  if frmmquery2 <> nil then begin SyncSolutionDatabaseFromMQuery; Exit; end;
  DatabaseName := '';
  if FDBDictionaryPanel.Service.Connection <> nil then
  begin
    DatabaseName := Trim(FDBDictionaryPanel.Service.Connection.Database);
    if Pos('sqlite', LowerCase(
      FDBDictionaryPanel.Service.Connection.Protocol)) > 0 then
      DatabaseName := ExtractFileName(DatabaseName);
    if DatabaseName = '' then
      DatabaseName := FDBDictionaryPanel.Service.Connection.Protocol;
  end;
  if DatabaseName = '' then DatabaseName := 'conexão ativa';
  Tables := TStringList.Create;
  try
    for I := 0 to FDBDictionaryPanel.Service.Dictionary.DataDictionary.Tables.Count - 1 do
    begin
      Table := FDBDictionaryPanel.Service.Dictionary.DataDictionary.Tables[I];
      TableName := Table.TableName;
      if Trim(Table.SchemaName) <> '' then
        TableName := Table.SchemaName + '.' + TableName;
      Tables.Add(TableName);
    end;
    FSolutionExplorer.SetDatabase(DatabaseName, Tables);
  finally
    Tables.Free;
  end;
end;

procedure TfrmMNote.ProjectTaskCreated(Sender: TObject);
begin
  if FTasksPanel <> nil then FTasksPanel.Refresh;
end;

procedure TfrmMNote.ProjectPlanRequested(Sender: TObject; ARevision: Boolean);
var
  Objective, ProjectRoot, ExistingPlan: string;
begin
  if (FTasksPanel = nil) or MNoteAI.IsBusy then
  begin
    if MNoteAI.IsBusy then MessageHint('Aguarde a operação de IA atual terminar.');
    Exit;
  end;
  Objective := '';
  if ARevision then
  begin
    if not InputQuery('Revisar plano com IA',
      'Descreva a correção desejada:', Objective) or (Trim(Objective) = '') then Exit;
    ExistingPlan := FTasksPanel.Service.Project.ProjectData.Objects[
      'planning'].FormatJSON;
    Objective := 'Revise o plano atual conforme esta solicitação: ' + Objective +
      LineEnding + 'PLANO ATUAL:' + LineEnding + ExistingPlan;
  end
  else if not InputQuery('Gerar plano com IA',
    'Descreva o objetivo do projeto:', Objective) or
    (Trim(Objective) = '') then Exit;
  if GetProjectSearchFolder(ProjectRoot) then MNoteAI.SetProjectRoot(ProjectRoot);
  FPendingPlanGeneration := True;
  FPendingPlanRevision := ARevision;
  FPendingPlanInput := Objective;
  FPendingAIQuestion := Objective;
  FPendingSQLGeneration := False;
  FPendingAIProposal := False;
  if not MNoteAI.SendRoutedAsync(aikPlanning, Objective,
    'Planeje somente após a etapa Entender. Não persista nada; o usuário revisará cada tarefa.') then
  begin
    FPendingPlanGeneration := False;
    MessageHint(MNoteAI.LastError);
  end;
end;

procedure TfrmMNote.ProjectTaskExecuteAI(Sender: TObject; const ATaskID, APrompt: string);
var
  ProjectRoot: string;
begin
  if MNoteAI.IsBusy then
  begin
    if FTasksPanel <> nil then FTasksPanel.StopAutoRun('IA ocupada');
    MessageHint('Aguarde a operação de IA atual terminar.');
    Exit;
  end;
  if GetProjectSearchFolder(ProjectRoot) then
    MNoteAI.SetProjectRoot(ProjectRoot);
  FPendingTaskExecution := True;
  FPendingTaskID := ATaskID;
  if not MNoteAI.SendRoutedAsync(aikTaskExecution, APrompt,
    'Você é o arquiteto e desenvolvedor sênior responsável pela execução desta tarefa do projeto. ' +
    'Responda SOMENTE com um objeto JSON válido no contrato pedido, sem markdown e sem texto fora do JSON.') then
  begin
    FPendingTaskExecution := False;
    if FTasksPanel <> nil then FTasksPanel.StopAutoRun(MNoteAI.LastError);
    MessageHint(MNoteAI.LastError);
  end
  else
    MessageHint('Executando tarefa ' + ATaskID + ' com IA...');
end;

procedure TfrmMNote.ProjectOrchestratorAction(Sender: TObject; const AAction, AContext: string);
var
  ProjectRoot: string;
begin
  if MNoteAI.IsBusy then
  begin
    MessageHint('Aguarde a operação de IA atual terminar.');
    Exit;
  end;
  if GetProjectSearchFolder(ProjectRoot) then
    MNoteAI.SetProjectRoot(ProjectRoot);
  FPendingOrchestratorAction := True;
  FPendingOrchestratorKind := AAction;
  if not MNoteAI.SendRoutedAsync(aikPlanning, AContext,
    'Você é o orquestrador e arquiteto de software da equipe. ' +
    'Analise as informações do projeto e retorne recomendações estruturadas para objetivos e requisitos.') then
  begin
    FPendingOrchestratorAction := False;
    MessageHint(MNoteAI.LastError);
  end
  else
    MessageHint('Solicitação enviada ao orquestrador de IA...');
end;

procedure TfrmMNote.TaskFileWritten(Sender: TObject; const AFileName: string);
begin
  { Arquivo gravado por uma tarefa: atualiza a aba aberta para mostrar o fonte novo. }
  ReloadReplacedSearchFile(AFileName);
end;

procedure TfrmMNote.OpenTaskFile(Sender: TObject; const AFileName: string);
var
  Root, FullName, RootPrefix: string;
begin
  if not GetProjectSearchFolder(Root) then Exit;
  RootPrefix := IncludeTrailingPathDelimiter(ExpandFileName(Root));
  FullName := ExpandFileName(RootPrefix + StringReplace(AFileName, '/',
    PathDelim, [rfReplaceAll]));
  if Pos(LowerCase(RootPrefix), LowerCase(FullName)) <> 1 then
  begin MessageHint('O vínculo aponta para fora do projeto.'); Exit; end;
  if not FileExists(FullName) then
  begin MessageHint('Arquivo vinculado não encontrado: ' + AFileName); Exit; end;
  OpenPaletteFile(FullName);
end;

procedure TfrmMNote.OpenTaskCommit(Sender: TObject; const ACommit: string);
var
  Root, Diff: string;
  Git: TMNoteGitReadService;
begin
  if not GetProjectSearchFolder(Root) then Exit;
  Git := TMNoteGitReadService.Create;
  try
    if not Git.CommitDiff(Root, ACommit, Diff) then
    begin MessageHint(Git.LastError); Exit; end;
    FChangesPanel.PresentGitDiff('Commit ' + ACommit, Diff);
    FIDEShell.ShowToolWindow(twkChanges);
  finally
    Git.Free;
  end;
end;

procedure TfrmMNote.ChangesApplied(Sender: TObject);
var
  ProjectRoot, ErrorText: string;
  Started: Boolean;
begin
  if (FBuildService = nil) or FBuildService.Running then
  begin
    if MessageDlg('Changes',
      'Não foi possível iniciar a validação porque já existe um build. ' +
      'Restaurar o change set agora?', mtConfirmation,
      [mbYes, mbNo], 0) = mrYes then
      FChangesPanel.RollbackCurrent;
    Exit;
  end;
  FPendingChangeValidation := True;
  ErrorText := '';
  if not GetProjectSearchFolder(ProjectRoot) then
  begin
    ErrorText := 'projeto não encontrado';
    Started := False;
  end
  else
  begin
    FBuildStartTick := GetTickCount64;
    Started := FBuildService.Start(ProjectRoot, False, ErrorText);
  end;
  if not Started then
  begin
    FPendingChangeValidation := False;
    if MessageDlg('Changes',
      'Nenhuma validação de build pôde ser iniciada (' + ErrorText +
      '). Restaurar o change set?',
      mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      FChangesPanel.RollbackCurrent;
    Exit;
  end;
  if FOutputPanel <> nil then
  begin
    FOutputPanel.Clear(mocBuild);
    FOutputPanel.Add(mocBuild,
      'Validação pós-Apply iniciada sem regravar os editores...' + LineEnding);
    FOutputPanel.Select(mocBuild);
  end;
  FIDEShell.ShowToolWindow(twkOutput);
end;

procedure TfrmMNote.AskDatabaseAI(Sender: TObject);
var
  Question, ProjectRoot: string;
begin
  if (FDBDictionaryPanel = nil) or
    (Trim(FDBDictionaryPanel.Service.AsJSON) = '') then
  begin
    MessageHint('Gere o dicionário antes de consultar a IA.');
    Exit;
  end;
  Question := '';
  if not InputQuery('Dicionário e IA',
    'Pergunta sobre a estrutura do banco:', Question) or
    (Trim(Question) = '') then Exit;
  if GetProjectSearchFolder(ProjectRoot) then MNoteAI.SetProjectRoot(ProjectRoot);
  MNoteAI.SetDatabaseDictionaryCache(FDBDictionaryPanel.Service.AsJSON);
  FPendingAIQuestion := Question;
  FPendingSQLGeneration := False;
  if not MNoteAI.SendRoutedAsync(aikDatabase,
    Question + #10'Use a ação DBDictionary; cite somente objetos existentes no cache.',
    'Consulte somente metadados já carregados. Não abra conexão nem execute SQL.') then
    MessageHint(MNoteAI.LastError);
end;

procedure TfrmMNote.GenerateDatabaseSQL(Sender: TObject);
var
  Objective, ProjectRoot: string;
begin
  if (FDBDictionaryPanel = nil) or
    (Trim(FDBDictionaryPanel.Service.AsJSON) = '') then
  begin
    MessageHint('Gere o dicionário antes de solicitar SQL.');
    Exit;
  end;
  Objective := '';
  if not InputQuery('Gerar SQL sem executar',
    'Descreva o SQL desejado:', Objective) or
    (Trim(Objective) = '') then Exit;
  if GetProjectSearchFolder(ProjectRoot) then MNoteAI.SetProjectRoot(ProjectRoot);
  MNoteAI.SetDatabaseDictionaryCache(FDBDictionaryPanel.Service.AsJSON);
  FPendingAIQuestion := Objective;
  FPendingSQLGeneration := True;
  if not MNoteAI.SendRoutedAsync(aikDatabase,
    'Gere SQL para: ' + Objective + #10+
    'Primeiro use DBDictionary. Retorne somente SQL, sem markdown, e não execute.',
    'Use somente metadados do cache. A resposta será validada antes de ir ao editor.') then
  begin
    FPendingSQLGeneration := False;
    MessageHint(MNoteAI.LastError);
  end;
end;

procedure TfrmMNote.CommandShowOutput(Sender: TObject);
begin
  if FIDEShell <> nil then
    FIDEShell.ShowToolWindow(twkOutput);
end;

procedure TfrmMNote.RefreshLogOutput;
var
  LogPath: string;
  AllLines, TailLines: TStringList;
  StartIdx, I: Integer;
begin
  if FOutputPanel = nil then Exit;
  LogPath := ExtractFilePath(Application.ExeName) + 'EVENTOS.LOG';
  if not FileExists(LogPath) then
    LogPath := GetCurrentDir + PathDelim + 'EVENTOS.LOG';
  if FileExists(LogPath) then
  begin
    AllLines := TStringList.Create;
    TailLines := TStringList.Create;
    try
      AllLines.LoadFromFile(LogPath);
      StartIdx := AllLines.Count - 500;
      if StartIdx < 0 then StartIdx := 0;
      for I := StartIdx to AllLines.Count - 1 do
        TailLines.Add(AllLines[I]);
      if TailLines.Count = 0 then
        FOutputPanel.SetText(mocLog, 'Nenhuma saída registrada nesta sessão.')
      else
        FOutputPanel.SetText(mocLog, TailLines.Text);
    finally
      TailLines.Free;
      AllLines.Free;
    end;
  end
  else
    FOutputPanel.SetText(mocLog, 'Nenhuma saída registrada nesta sessão.');
end;

procedure TfrmMNote.CommandShowProperties(Sender: TObject);
begin
  if FIDEShell <> nil then
    FIDEShell.ShowToolWindow(twkProperties);
end;

procedure TfrmMNote.CommandShowOutline(Sender: TObject);
begin
  if FIDEShell <> nil then
    FIDEShell.ShowToolWindow(twkSolution);
end;

procedure TfrmMNote.CommandWebPreview(Sender: TObject);
var
  PageItem: TItem;
  FullName: string;
begin
  if pgMain.ActivePage = nil then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  FullName := IncludeTrailingPathDelimiter(PageItem.DirName) +
    PageItem.FileName;
  if FileExists(FullName) then
    OpenDocument(FullName)
  else
    MessageHint('Salve o arquivo antes de abrir o preview.');
end;

procedure TfrmMNote.CommandToggleComment(Sender: TObject);
var
  PageItem: TItem;
  Profile: TMNoteLanguageProfile;
  SourceText, ChangedText: string;
  LineIndex: Integer;
begin
  if pgMain.ActivePage = nil then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  Profile := PageItem.LanguageProfile;
  if (Profile = nil) or (Profile.LineComment = '') then
  begin
    MessageHint('A linguagem atual não possui comentário de linha.');
    Exit;
  end;
  PageItem.syn.BeginUndoBlock;
  try
    if PageItem.syn.SelText <> '' then
    begin
      SourceText := PageItem.syn.SelText;
      ChangedText := TMNoteEditorOptions.ToggleLineComments(SourceText,
        Profile);
      PageItem.syn.SelText := ChangedText;
    end
    else
    begin
      LineIndex := PageItem.syn.CaretY - 1;
      SourceText := PageItem.syn.Lines[LineIndex];
      PageItem.syn.Lines[LineIndex] :=
        TMNoteEditorOptions.ToggleLineComments(SourceText, Profile);
    end;
  finally
    PageItem.syn.EndUndoBlock;
  end;
end;

procedure TfrmMNote.CommandGotoDefinition(Sender: TObject);
var
  PageItem: TItem;
  DefinitionFile: string;
  DefinitionLine: Integer;
begin
  if (pgMain.ActivePage = nil) or (pgMain.ActivePage.Tag = 0) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  if PageItem.FindDefinitionAtCaret(DefinitionFile, DefinitionLine) then
    NavigateSearchResult(DefinitionFile, DefinitionLine, 1, 0)
  else
    MessageHint('Definição não encontrada no índice local.');
end;

procedure TfrmMNote.CommandFindReferences(Sender: TObject);
var
  PageItem: TItem;
  SymbolName: string;
begin
  if (pgMain.ActivePage = nil) or (pgMain.ActivePage.Tag = 0) or
    (FSearchPanel = nil) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  SymbolName := PageItem.syn.GetWordAtRowCol(PageItem.syn.LogicalCaretXY);
  if SymbolName = '' then
  begin
    MessageHint('Posicione o cursor sobre um símbolo.');
    Exit;
  end;
  if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkSearch);
  FSearchPanel.FindAllReferences(SymbolName);
end;

procedure TfrmMNote.InitializeProjectSymbolIndex;
var
  ProjectRoot, CacheFile: string;
begin
  if not GetProjectSearchFolder(ProjectRoot) then Exit;
  CacheFile := IncludeTrailingPathDelimiter(ProjectRoot) + '.mnote' +
    PathDelim + 'symbols.cache';
  MNoteProjectSymbols.LoadCache(CacheFile);
  if MNoteProjectSymbols.IndexFolder(ProjectRoot) then
    MNoteProjectSymbols.SaveCache(CacheFile);
end;

procedure TfrmMNote.StartCodeAction(AAction: TMNoteAICodeAction;
  const ATitle: string; const AExtraContext: string);
var
  PageItem: TItem;
  CodeText, DeveloperMessage, ProjectRoot, FullName, RelativeName,
  LanguageName, OriginText, CADInstructions: string;
  Estimate: TMNoteTokenEstimate;
  StartLine, EndLine: Integer;
  HasSelection, Applying: Boolean;
begin
  if (pgMain.ActivePage = nil) or (pgMain.ActivePage.Tag = 0) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  Applying := AAction in [aicaApplyImprovement, aicaFixBugs];
  if Applying then
  begin
    { A IA altera o arquivo no disco: grava o editor antes, para que ela leia
      o conteúdo atual e a aba seja recarregada sem conflito depois. }
    if Trim(PageItem.FileName) = '' then
    begin
      MessageHint('Salve o arquivo antes de pedir para a IA alterá-lo.');
      Exit;
    end;
    SalvarTab(pgMain.ActivePage);
  end;
  CodeText := PageItem.syn.SelText;
  HasSelection := CodeText <> '';
  if HasSelection then
  begin
    StartLine := PageItem.syn.BlockBegin.Y;
    EndLine := PageItem.syn.BlockEnd.Y;
    if StartLine > EndLine then
    begin
      StartLine := PageItem.syn.BlockEnd.Y;
      EndLine := PageItem.syn.BlockBegin.Y;
    end;
    if (PageItem.syn.BlockEnd.X = 1) and (EndLine > StartLine) then
      Dec(EndLine);
  end
  else
  begin
    CodeText := PageItem.syn.Text;
    StartLine := 1;
    EndLine := PageItem.syn.Lines.Count;
  end;
  CADInstructions := '';
  if PageItem.IsMultiCADScript then
    CADInstructions := MultiCADAIInstructions;
  Estimate := MNoteAI.EstimateContext(CodeText + CADInstructions);
  meDialog.Lines.Text := Format('%s â€” estimativa: %d tokens + %d de margem; limite %d; %s',
    [ATitle, Estimate.EstimatedTokens, Estimate.SafetyMargin,
     Estimate.ContextLimit, Estimate.Method]);
  if Estimate.ExceedsLimit and
    (not ShowConfirm('O contexto estimado excede o limite configurado. Continuar?')) then
    Exit;
  LanguageName := PageItem.LanguageProfile.Name;
  RelativeName := '(não salvo)';
  FullName := IncludeTrailingPathDelimiter(PageItem.DirName) + PageItem.FileName;
  if GetProjectSearchFolder(ProjectRoot) then
  begin
    MNoteAI.SetProjectRoot(ProjectRoot);
    if (PageItem.FileName <> '') and FileExists(FullName) then
    begin
      RelativeName := StringReplace(ExtractRelativePath(
        IncludeTrailingPathDelimiter(ProjectRoot), FullName), '\', '/',
        [rfReplaceAll]);
      if Pos('../', RelativeName) = 1 then RelativeName := '(fora da raiz)';
    end;
  end;
  if Applying and ((RelativeName = '(não salvo)') or
    (RelativeName = '(fora da raiz)')) and FileExists(FullName) then
  begin
    { Arquivo fora de projeto: a pasta do arquivo vira a raiz de trabalho. }
    MNoteAI.SetProjectRoot(ExcludeTrailingPathDelimiter(PageItem.DirName));
    RelativeName := PageItem.FileName;
  end;
  if HasSelection then OriginText := 'seleção do editor'
  else OriginText := 'buffer completo do editor';
  DeveloperMessage := 'titulo: ' + ATitle + LineEnding +
    'arquivo_relativo: ' + RelativeName + LineEnding +
    'linguagem: ' + LanguageName + LineEnding +
    Format('linhas: %d-%d', [StartLine, EndLine]) + LineEnding +
    'origem: ' + OriginText;
  if CADInstructions <> '' then
    DeveloperMessage := DeveloperMessage + LineEnding + CADInstructions;
  if Applying then
    DeveloperMessage := DeveloperMessage + LineEnding +
      'alterar_arquivo: ' + RelativeName + LineEnding +
      'instrucao: aplique as alterações diretamente neste arquivo com ' +
      'ReplaceInFile/WriteFile; o editor já foi salvo e será recarregado.';
  if Trim(AExtraContext) <> '' then
    DeveloperMessage := DeveloperMessage + LineEnding +
      'sugestao_anterior (implementar exatamente isto):' + LineEnding +
      AExtraContext;
  FPendingCodeAction := AAction;
  FPendingCodeActionActive := True;
  FPendingCodeFile := FullName;
  FPendingAIQuestion := ATitle;
  FPendingAIInputWasVoice := False;
  if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkAI);
  AITraceLog(atlRequest, 'main.StartCodeAction', 'Ação de código',
    ATitle, AITraceKV(['arquivo', RelativeName, 'linguagem', LanguageName,
      'origem', OriginText, 'linhas', Format('%d-%d', [StartLine, EndLine]),
      'tokens_estimados', IntToStr(Estimate.EstimatedTokens)]) +
    AITraceBlock('CÓDIGO ENVIADO', CodeText) +
    AITraceBlock('MENSAGEM DE DESENVOLVEDOR', DeveloperMessage));
  if not MNoteAI.SendCodeActionAsync(AAction, CodeText,
    DeveloperMessage) then
  begin
    AITraceLog(atlError, 'main.StartCodeAction', 'Envio recusado',
      MNoteAI.LastError);
    FPendingCodeActionActive := False;
    MessageHint(MNoteAI.LastError);
  end;
end;

procedure TfrmMNote.CommandAIApplyImprovement(Sender: TObject);
var
  Request: string;
begin
  Request := '';
  if not InputQuery('Implementar melhoria com IA',
    'Descreva a melhoria (vazio = a IA escolhe as melhorias mais relevantes):',
    Request) then Exit;
  if Trim(Request) <> '' then
    StartCodeAction(aicaApplyImprovement, 'Implementar melhoria: ' +
      Trim(Request), 'pedido do usuário: ' + Trim(Request))
  else
    StartCodeAction(aicaApplyImprovement,
      'Implementar as melhorias mais relevantes no código');
end;

procedure TfrmMNote.CommandAIFixBugs(Sender: TObject);
begin
  StartCodeAction(aicaFixBugs, 'Corrigir bugs e erros no código');
end;

procedure TfrmMNote.CommandAIImplementLastSuggestion(Sender: TObject);
var
  Suggestion: string;
  Kind: TMNoteAICodeAction;
begin
  if Trim(FLastAISuggestion) = '' then
  begin
    MessageHint('Ainda não há sugestão da IA para implementar. Use "Sugerir melhoria" ou "Localizar bugs" antes.');
    Exit;
  end;
  if (FLastAISuggestionFile <> '') and FileExists(FLastAISuggestionFile) then
    OpenPaletteFile(FLastAISuggestionFile);
  Suggestion := FLastAISuggestion;
  if Length(Suggestion) > 12000 then
    Suggestion := Copy(Suggestion, 1, 12000) + LineEnding + '...';
  if FLastAISuggestionKind = aicaFindBugs then Kind := aicaFixBugs
  else Kind := aicaApplyImprovement;
  FLastAISuggestion := '';
  if Kind = aicaFixBugs then
    StartCodeAction(Kind, 'Corrigir os bugs apontados pela IA', Suggestion)
  else
    StartCodeAction(Kind, 'Implementar a melhoria sugerida pela IA', Suggestion);
end;

procedure TfrmMNote.OfferImplementSuggestion(Data: PtrInt);
var
  What: string;
begin
  if (Trim(FLastAISuggestion) = '') or MNoteAI.IsBusy then Exit;
  if FLastAISuggestionKind = aicaFindBugs then
    What := 'corrija esses bugs'
  else
    What := 'implemente essa melhoria';
  if MessageDlg('IA', 'Deseja que a IA ' + What + ' agora, alterando o fonte?' +
    LineEnding + LineEnding + 'Cada alteração em arquivo será confirmada.',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    AITraceLog(atlDecision, 'main.OfferImplementSuggestion',
      'Usuário pediu para implementar a sugestão', What);
    CommandAIImplementLastSuggestion(nil);
  end;
end;

procedure TfrmMNote.CommandAIExplain(Sender: TObject);
begin
  StartCodeAction(aicaExplain, 'Explicar o código selecionado');
end;

procedure TfrmMNote.CommandAIFindBugs(Sender: TObject);
begin
  StartCodeAction(aicaFindBugs, 'Localizar bugs no código selecionado');
end;

procedure TfrmMNote.CommandAISuggestImprovement(Sender: TObject);
begin
  StartCodeAction(aicaSuggestImprovement,
    'Sugerir melhoria sem aplicar automaticamente');
end;

procedure TfrmMNote.CommandAICompletion(Sender: TObject);
begin
  StartCodeAction(aicaCompletion,
    'Sugerir continuação explícita do código');
end;

procedure TfrmMNote.CommandAIProposeChange(Sender: TObject);
var
  PageItem: TItem;
  ProjectRoot, FullName, RelativeName, ContextText: string;
begin
  if (FChangesPanel = nil) or (not GetProjectSearchFolder(ProjectRoot)) then
  begin MessageHint('Abra um projeto antes de propor alterações.'); Exit; end;
  if (pgMain.ActivePage = nil) or (pgMain.ActivePage.Tag = 0) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  FullName := IncludeTrailingPathDelimiter(PageItem.DirName) + PageItem.FileName;
  if (FullName = '') or (not FileExists(FullName)) then
  begin MessageHint('Salve o arquivo antes de solicitar uma proposta.'); Exit; end;
  if not PageItem.Salvo then SalvarTab(pgMain.ActivePage);
  RelativeName := ExtractRelativePath(IncludeTrailingPathDelimiter(ProjectRoot), FullName);
  ContextText := PageItem.syn.SelText;
  if ContextText = '' then ContextText := PageItem.syn.Text;
  FAIProposalDeveloperMessage := MNoteAI.BuildPrompt(
    'engenheiro de software que apenas propõe mudanças revisáveis',
    'propor uma correção segura para o arquivo informado',
    'não executar comandos; não usar markdown; não adicionar campos; caminhos relativos',
    'arquivo: ' + RelativeName + LineEnding + 'conteúdo/seleção:' + LineEnding + ContextText,
    '{"task_id":"","request":"","model":"","changes":[' +
    '{"kind":"exact_replace|line_range|new_file","file":"relativo",' +
    '"expected_text":"obrigatório para replace/linha","new_text":"",' +
    '"expected_count":1,"start_line":1,"end_line":1,"content":"novo arquivo"}]}');
  if PageItem.IsMultiCADScript then
    FAIProposalDeveloperMessage := FAIProposalDeveloperMessage + LineEnding + MultiCADAIInstructions;
  FPendingAIQuestion := 'Propor correção com IA para ' + RelativeName;
  FPendingAIInputWasVoice := False;
  FPendingAIProposal := True;
  FAIProposalRetryCount := 0;
  AITraceLog(atlRequest, 'main.CommandAIProposeChange', 'Proposta de alteração',
    FPendingAIQuestion, AITraceBlock('MENSAGEM DE DESENVOLVEDOR (contrato)',
      FAIProposalDeveloperMessage));
  if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkAI);
  if not MNoteAI.SendAsync(FPendingAIQuestion, FAIProposalDeveloperMessage) then
  begin FPendingAIProposal := False; MessageHint(MNoteAI.LastError); end;
end;

procedure TfrmMNote.RetryAIChangeContract(Data: PtrInt);
begin
  if not FPendingAIProposal then Exit;
  if MNoteAI.IsBusy then
  begin Application.QueueAsyncCall(@RetryAIChangeContract, Data); Exit; end;
  AITraceLog(atlWarning, 'main.RetryAIChangeContract', 'Nova tentativa do contrato',
    Format('Tentativa %d de correção do contrato de alteração.',
      [FAIProposalRetryCount]), AITraceBlock('PEDIDO DE CORREÇÃO',
      FAIProposalRetryQuestion));
  if not MNoteAI.SendAsync(FAIProposalRetryQuestion,
    FAIProposalDeveloperMessage) then
  begin
    FPendingAIProposal := False;
    MessageHint(MNoteAI.LastError);
  end;
end;

function AIJSONString(AObject: TJSONObject; const AName,
  ADefault: string): string; forward;

procedure TfrmMNote.CommandAIEvaluate(Sender: TObject);
begin
  if MNoteAI.IsBusy then
  begin
    MessageHint('A IA está ocupada. Aguarde ou use Parar.');
    Exit;
  end;
  if MessageDlg('Avaliar a IA principal',
    'Serão enviados 12 pedidos de teste à IA principal para medir se ela ' +
    'escolhe a ferramenta certa (nada é executado). Pode levar alguns minutos. Continuar?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  FPendingAIQuestion := 'Avaliação da IA principal';
  FPendingPlanGeneration := False;
  FPendingSQLGeneration := False;
  FPendingAIProposal := False;
  if FDialogHtml <> nil then
    FDialogHtml.SetHtmlFromStr(RenderAIStatusHTML('Avaliando a IA principal...',
      'Bateria de 12 pedidos; acompanhe na aba Log.',
      (FSetMain <> nil) and SameText(Trim(FSetMain.EditorTheme), 'Dark')));
  if not MNoteAI.SendEvaluationAsync then
    ShowMessage('Não foi possível iniciar a avaliação: ' + MNoteAI.LastError);
end;

procedure TfrmMNote.CommandAIAttachImage(Sender: TObject);
var
  Dlg: TOpenDialog;
  Pic: TPicture;
  FileName: string;
begin
  FileName := '';
  if Clipboard.HasPictureFormat and
    (MessageDlg('Anexar imagem', 'Há uma imagem na área de transferência. ' +
      'Usar essa imagem? (Não = escolher um arquivo)', mtConfirmation,
      [mbYes, mbNo], 0) = mrYes) then
  begin
    Pic := TPicture.Create;
    try
      Pic.Assign(Clipboard);
      FileName := IncludeTrailingPathDelimiter(GetTempDir(False)) +
        'mnote_ai_clip_' + FormatDateTime('yyyymmdd_hhnnss', Now) + '.png';
      Pic.SaveToFile(FileName, 'png');
    finally
      Pic.Free;
    end;
  end
  else
  begin
    Dlg := TOpenDialog.Create(Self);
    try
      Dlg.Title := 'Imagem para a IA';
      Dlg.Filter := 'Imagens|*.png;*.jpg;*.jpeg;*.gif;*.webp;*.bmp|Todos|*.*';
      if Dlg.Execute then FileName := Dlg.FileName;
    finally
      Dlg.Free;
    end;
  end;
  if FileName = '' then Exit;
  if SameText(ExtractFileExt(FileName), '.bmp') then
  begin
    Pic := TPicture.Create;
    try
      Pic.LoadFromFile(FileName);
      FileName := IncludeTrailingPathDelimiter(GetTempDir(False)) +
        ChangeFileExt(ExtractFileName(FileName), '.png');
      Pic.SaveToFile(FileName, 'png');
    finally
      Pic.Free;
    end;
  end;
  FPendingImageFile := FileName;
  if FAIImageButton <> nil then FAIImageButton.Caption := 'Imagem ✓';
  MessageHint('Imagem anexada: ' + ExtractFileName(FileName) +
    '. Escreva a pergunta e envie.');
end;

function TfrmMNote.ShowAIDiffPreview(AExecutor: TObject;
  ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject): Integer;
var
  Form: TForm;
  Editor: TSynEdit;
  Highlighter: TSynDiffSyn;
  Bottom: TPanel;
  Info: TLabel;
  BtnApply, BtnAll, BtnReject: TButton;
  PathValue, FileName, OldText, NewText, Note, PrepError: string;
  Lines: TStringList;
begin
  Result := mrNo;
  PathValue := AIJSONString(AParameters, 'path', '');
  if ExtractFileDrive(PathValue) <> '' then FileName := PathValue
  else FileName := IncludeTrailingPathDelimiter(MNoteAI.ProjectRoot) +
    StringReplace(PathValue, '/', PathDelim, [rfReplaceAll]);
  OldText := '';
  if FileExists(FileName) then
  begin
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(FileName);
      OldText := Lines.Text;
    finally
      Lines.Free;
    end;
  end;
  Note := '';
  if SameText(ADescriptor.Name, 'WriteFile') then
  begin
    NewText := AIJSONString(AParameters, 'content', '');
    if OldText = '' then Note := 'Arquivo novo.'
    else if TrimRight(StringReplace(OldText, #13, '', [rfReplaceAll])) =
      TrimRight(StringReplace(NewText, #13, '', [rfReplaceAll])) then
      Exit(mrYes); { conteúdo idêntico: nada a revisar }
  end
  else
  begin
    { Mesma busca da execução real (CRLF/LF etc.). Se não há alteração
      válida, não mostra prévia vazia: deixa a execução devolver o erro
      exato para a IA corrigir. }
    if not (AExecutor is TMNoteAIActionExecutor) or
      not TMNoteAIActionExecutor(AExecutor).PreviewReplaceInFile(AParameters,
        FileName, OldText, NewText, PrepError) or (OldText = NewText) then
      Exit(mrYes);
  end;
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Prévia da alteração da IA — ' + ExtractFileName(FileName);
    Form.Position := poMainFormCenter;
    Form.Width := 1000;
    Form.Height := 680;
    Bottom := TPanel.Create(Form);
    Bottom.Parent := Form;
    Bottom.Align := alBottom;
    Bottom.Height := 44;
    Bottom.BevelOuter := bvNone;
    Info := TLabel.Create(Form);
    Info.Parent := Bottom;
    Info.Left := 10;
    Info.Top := 14;
    Info.Caption := ADescriptor.Name + ': ' + PathValue;
    if Note <> '' then Info.Caption := Info.Caption + '   ' + Note;
    BtnReject := TButton.Create(Form);
    BtnReject.Parent := Bottom;
    BtnReject.Align := alRight;
    BtnReject.Width := 110;
    BtnReject.Caption := 'Rejeitar';
    BtnReject.ModalResult := mrNo;
    BtnReject.Cancel := True;
    BtnAll := TButton.Create(Form);
    BtnAll.Parent := Bottom;
    BtnAll.Align := alRight;
    BtnAll.Width := 150;
    BtnAll.Caption := 'Aplicar todas';
    BtnAll.Hint := 'Aplica esta e as próximas alterações deste pedido sem prévia';
    BtnAll.ShowHint := True;
    BtnAll.ModalResult := mrYesToAll;
    BtnApply := TButton.Create(Form);
    BtnApply.Parent := Bottom;
    BtnApply.Align := alRight;
    BtnApply.Width := 110;
    BtnApply.Caption := 'Aplicar';
    BtnApply.ModalResult := mrYes;
    BtnApply.Default := True;
    Highlighter := TSynDiffSyn.Create(Form);
    Editor := TSynEdit.Create(Form);
    Editor.Parent := Form;
    Editor.Align := alClient;
    Editor.ReadOnly := True;
    Editor.Highlighter := Highlighter;
    Editor.Font.Name := 'Consolas';
    Editor.Font.Size := 10;
    Editor.Lines.Text := MNoteAIUnifiedDiff(OldText, NewText, PathValue, 3000);
    Result := Form.ShowModal;
    if not (Result in [mrYes, mrYesToAll]) then Result := mrNo;
  finally
    Form.Free;
  end;
end;

function TfrmMNote.AIProposePlan(AParams, AOutput: TJSONObject;
  out AError: string): Boolean;
var
  StepsData: TJSONData;
  PlanText, Feedback: string;
  I: Integer;
begin
  Result := False;
  AError := '';
  PlanText := AIJSONString(AParams, 'summary', '');
  if PlanText <> '' then PlanText := PlanText + LineEnding + LineEnding;
  StepsData := AParams.Find('steps');
  if (StepsData <> nil) and (StepsData.JSONType = jtArray) then
    for I := 0 to TJSONArray(StepsData).Count - 1 do
    begin
      if TJSONArray(StepsData)[I].JSONType in [jtObject, jtArray] then
        PlanText := PlanText + IntToStr(I + 1) + '. ' + TJSONArray(StepsData)[I].AsJSON + LineEnding
      else
        PlanText := PlanText + IntToStr(I + 1) + '. ' + TJSONArray(StepsData)[I].AsString + LineEnding;
    end
  else
    PlanText := PlanText + AIJSONString(AParams, 'steps', '');
  if Length(PlanText) > 3000 then PlanText := Copy(PlanText, 1, 3000) + LineEnding + '...';
  AITraceLog(atlDecision, 'main.AIProposePlan', 'Plano proposto pela IA',
    AITraceShort(PlanText, 120), AITraceBlock('PLANO', PlanText));
  if MessageDlg('Plano proposto pela IA', PlanText + LineEnding + LineEnding +
    'Aprovar este plano? (Não = pedir ajustes)', mtConfirmation,
    [mbYes, mbNo], 0) = mrYes then
  begin
    AOutput.Add('approved', True);
    Result := True;
    Exit;
  end;
  Feedback := '';
  if InputQuery('Ajustar o plano', 'O que deve mudar no plano?', Feedback) and
    (Trim(Feedback) <> '') then
  begin
    AOutput.Add('approved', False);
    AOutput.Add('feedback', Feedback);
    Result := True;
  end
  else
    AError := 'O usuário recusou o plano e não pediu ajustes: pare e resuma.';
end;

procedure TfrmMNote.StartTasksAutoRunAsync(Data: PtrInt);
begin
  if FTasksPanel = nil then Exit;
  FTasksPanel.ShowTasksTab;
  FTasksPanel.StartAutoRunQuiet;
end;

function TfrmMNote.AIPlanTasks(AParams, AOutput: TJSONObject;
  out AError: string): Boolean;
var
  Tasks: TJSONArray;
  Data: TJSONData;
  PlanText, Feedback: string;
  Count: Integer;

  procedure Describe(ANodes: TJSONArray; const APrefix: string; ADepth: Integer);
  var
    I: Integer;
    N: TJSONObject;
    Num: string;
  begin
    if (ANodes = nil) or (ADepth > 3) then Exit;
    for I := 0 to ANodes.Count - 1 do
      if ANodes.Items[I] is TJSONObject then
      begin
        N := ANodes.Objects[I];
        Num := APrefix + IntToStr(I + 1);
        PlanText := PlanText + StringOfChar(' ', (ADepth - 1) * 4) + Num + '. ' +
          N.Get('title', '') + LineEnding;
        if N.Get('description', '') <> '' then
          PlanText := PlanText + StringOfChar(' ', (ADepth - 1) * 4 + 4) +
            Copy(N.Get('description', ''), 1, 160) + LineEnding;
        if N.Get('validation', '') <> '' then
          PlanText := PlanText + StringOfChar(' ', (ADepth - 1) * 4 + 4) +
            'Validação: ' + Copy(N.Get('validation', ''), 1, 120) + LineEnding;
        if N.Find('subtasks') is TJSONArray then
          Describe(TJSONArray(N.Find('subtasks')), Num + '.', ADepth + 1);
      end;
  end;

begin
  Result := False;
  AError := '';
  if FTasksPanel = nil then
  begin
    AError := 'O painel de tarefas não está disponível.';
    Exit;
  end;
  if not FTasksPanel.AIHasProject then
  begin
    AError := 'Nenhum projeto MNote2 aberto. Use CreateProject (ou OpenProject) e depois chame PlanTasks de novo.';
    Exit;
  end;
  if FTasksPanel.AutoRunning or FTasksPanel.Validating then
  begin
    AError := 'O orquestrador já está executando tarefas; aguarde terminar.';
    Exit;
  end;
  Data := AParams.Find('tasks');
  if (Data <> nil) and (Data.JSONType = jtString) then
  try
    Data := GetJSON(Data.AsString);
    AParams.Delete('tasks');
    AParams.Add('tasks', Data);
  except
    Data := nil;
  end;
  if not (Data is TJSONArray) or (TJSONArray(Data).Count = 0) then
  begin
    AError := 'tasks deve ser uma lista de tarefas [{"title","description","acceptance_criteria","validation","files_affected","subtasks":[...]}].';
    Exit;
  end;
  Tasks := TJSONArray(Data);
  PlanText := '';
  if AIJSONString(AParams, 'objective', '') <> '' then
    PlanText := 'Objetivo: ' + AIJSONString(AParams, 'objective', '') + LineEnding + LineEnding;
  Describe(Tasks, '', 1);
  if Length(PlanText) > 3500 then PlanText := Copy(PlanText, 1, 3500) + LineEnding + '...';
  AITraceLog(atlDecision, 'main.AIPlanTasks', 'A IA decidiu fatiar o pedido em tarefas',
    AITraceShort(PlanText, 120), AITraceBlock('PLANO', PlanText));
  if MessageDlg('A IA dividiu o pedido em tarefas', PlanText + LineEnding +
    'Cada tarefa será executada NA ORDEM acima e validada (compilação/sintaxe, ' +
    'comando de validação e, no fim, os testes automatizados). Falhas geram ' +
    'tarefas de correção e revalidação.' + LineEnding + LineEnding +
    'Executar este plano? (Não = pedir ajustes)', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
  begin
    Feedback := '';
    if InputQuery('Ajustar o plano', 'O que deve mudar no plano?', Feedback) and
      (Trim(Feedback) <> '') then
    begin
      AOutput.Add('approved', False);
      AOutput.Add('feedback', Feedback);
      Result := True;
    end
    else
      AError := 'O usuário recusou o plano. Pare e resuma.';
    Exit;
  end;
  if not FTasksPanel.ImportTaskTree(Tasks, Count, AError) then Exit;
  FStartTasksAfterAI := True;
  AOutput.Add('approved', True);
  AOutput.Add('tasks_created', Count);
  AOutput.Add('note', 'O MNote2 vai executar e validar as tarefas em ordem assim que ' +
    'você terminar esta resposta. NÃO execute as tarefas agora: responda apenas com ' +
    'um resumo curto do plano.');
  Result := True;
end;

procedure TfrmMNote.CommandAIStop(Sender: TObject);
begin
  if not MNoteAI.IsBusy then Exit;
  AITraceLog(atlWarning, 'main.CommandAIStop', 'Parar solicitado',
    'O usuário clicou em Parar.');
  MNoteAI.Cancel;
  if FAIStopButton <> nil then
  begin
    FAIStopButton.Enabled := False;
    FAIStopButton.Caption := 'Parando...';
  end;
  MessageHint('IA interrompida. As alterações já feitas podem ser desfeitas em IA > Desfazer alterações da IA.');
end;

function TfrmMNote.AIWorkFolder: string;
begin
  { Pasta de trabalho quando não há projeto: nunca a pasta de instalação
    (C:\Program Files...), onde não se deve gravar. }
  if (FSetMain <> nil) and (Trim(FSetMain.Defaultfolder) <> '') and
    DirectoryExists(FSetMain.Defaultfolder) then
    Exit(ExcludeTrailingPathDelimiter(FSetMain.Defaultfolder));
  Result := IncludeTrailingPathDelimiter(GetUserDir) + 'Documents' +
    PathDelim + 'MNote2';
  ForceDirectories(Result);
end;

procedure TfrmMNote.ApplyAIRestore(ARedo: Boolean);
var
  Files, Restored: TStringList;
  LabelText, ErrorText, Listing, Verb: string;
  I: Integer;
  OK: Boolean;
begin
  if MNoteAI.IsBusy then
  begin
    MessageHint('Pare a IA antes de desfazer alterações.');
    Exit;
  end;
  if ARedo then Verb := 'Refazer' else Verb := 'Desfazer';
  Files := TStringList.Create;
  Restored := TStringList.Create;
  try
    if not MNoteAIBackupPeek(ARedo, LabelText, Files) then
    begin
      if ARedo then MessageHint('Não há alterações desfeitas para refazer.')
      else MessageHint('Não há alterações da IA para desfazer.');
      Exit;
    end;
    { Grava as abas antes: o desfazer trabalha no disco. }
    CommandSaveAll(nil);
    Listing := '';
    for I := 0 to Files.Count - 1 do
      if I < 15 then Listing := Listing + LineEnding + '  ' + Files[I];
    if Files.Count > 15 then
      Listing := Listing + LineEnding + Format('  ... e mais %d arquivo(s)',
        [Files.Count - 15]);
    if MessageDlg(Verb + ' alterações da IA',
      Verb + ' o pedido "' + LabelText + '"?' + LineEnding +
      'Arquivos afetados:' + Listing + LineEnding + LineEnding +
      'Arquivos criados pela IA serão apagados e os alterados voltam ao ' +
      'conteúdo anterior. Alterações em bancos de dados, programas ' +
      'instalados e servidores remotos não são desfeitas.',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    if ARedo then OK := MNoteAIBackupRedoLast(Restored, LabelText, ErrorText)
    else OK := MNoteAIBackupUndoLast(Restored, LabelText, ErrorText);
    for I := 0 to Restored.Count - 1 do
      ReloadReplacedSearchFile(Restored[I]);
    if FSolutionExplorer <> nil then FSolutionExplorer.Refresh;
    if FFilesPanel <> nil then FFilesPanel.Refresh;
    AITraceLog(atlDecision, 'main.ApplyAIRestore', Verb + ' alterações da IA',
      Format('%s • %d arquivo(s) • ok: %s', [LabelText, Restored.Count,
        AITraceBool(OK)]), Restored.Text + ErrorText);
    if OK then
      MessageHint(Format('%s concluído: %d arquivo(s).', [Verb, Restored.Count]))
    else
      MessageDlg(Verb + ' alterações da IA', ErrorText, mtWarning, [mbOK], 0);
  finally
    Restored.Free;
    Files.Free;
  end;
end;

procedure TfrmMNote.CommandAIUndoChanges(Sender: TObject);
begin
  ApplyAIRestore(False);
end;

procedure TfrmMNote.CommandAIRedoChanges(Sender: TObject);
begin
  ApplyAIRestore(True);
end;

procedure TfrmMNote.CommandAIProfiles(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmIAConfig);
end;

procedure TfrmMNote.CommandAIComponentsLab(Sender: TObject);
begin
  if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkComponentsLab);
end;

procedure TfrmMNote.OpenInventoryFile(Sender: TObject;
  const AFileName: string);
begin
  OpenPaletteFile(AFileName);
end;

procedure TfrmMNote.AIStateChanged(Sender: TObject; AState: TMNoteAIState);
var
  Working: Boolean;
begin
  if FIDEShell <> nil then FIDEShell.SetAIState(MNoteAIStateName(AState));
  Working := AState in [aisPreparing, aisSending, aisReceiving];
  if FAIStopButton <> nil then
  begin
    FAIStopButton.Enabled := Working;
    if Working then FAIStopButton.Caption := '■ Parar'
    else FAIStopButton.Caption := 'Parar';
  end;
  if FAIStopItem <> nil then FAIStopItem.Enabled := Working;
end;

function AIJSONString(AObject: TJSONObject; const AName,
  ADefault: string): string;
var
  Value: TJSONData;
begin
  Result := ADefault;
  if AObject = nil then Exit;
  Value := AObject.Find(AName);
  if (Value <> nil) and (Value.JSONType in [jtString, jtNumber]) then
    Result := Value.AsString;
end;

function AIPascalIdentifier(const AName: string): string;
var
  C: Char;
begin
  Result := '';
  for C in AName do
    if C in ['a'..'z', 'A'..'Z', '0'..'9', '_'] then Result := Result + C
    else if (C in [' ', '-', '.']) and (Result <> '') and
      (Result[Length(Result)] <> '_') then Result := Result + '_';
  if Result = '' then Result := 'Projeto';
  if Result[1] in ['0'..'9'] then Result := 'P' + Result;
end;

function AIOptionsText(AParams: TJSONObject): string;
var
  Options: TJSONData;
  I: Integer;
begin
  Result := '';
  Options := AParams.Find('options');
  if not (Options is TJSONArray) then Exit;
  for I := 0 to TJSONArray(Options).Count - 1 do
    Result := Result + LineEnding + Format('  %d) %s',
      [I + 1, TJSONArray(Options).Items[I].AsString]);
  if Result <> '' then
    Result := LineEnding + 'Opções:' + Result;
end;

function AISaveText(const AFileName, AText: string): Boolean;
var
  Lines: TStringList;
begin
  Result := False;
  MNoteAIBackupDirectory(ExtractFileDir(AFileName));
  MNoteAIBackupFile(AFileName);
  Lines := TStringList.Create;
  try
    Lines.Text := AText;
    try
      Lines.SaveToFile(AFileName);
      Result := True;
    except
      Result := False;
    end;
  finally
    Lines.Free;
  end;
end;

function AILazarusProjectXML(const AName: string; AGui: Boolean): string;
begin
  Result :=
    '<?xml version="1.0" encoding="UTF-8"?>' + LineEnding +
    '<CONFIG>' + LineEnding +
    '  <ProjectOptions>' + LineEnding +
    '    <Version Value="11"/>' + LineEnding +
    '    <General>' + LineEnding +
    '      <SessionStorage Value="InProjectDir"/>' + LineEnding +
    '      <Title Value="' + AName + '"/>' + LineEnding +
    '      <UseAppBundle Value="False"/>' + LineEnding +
    '    </General>' + LineEnding +
    '    <BuildModes Count="1">' + LineEnding +
    '      <Item1 Name="Default" Default="True"/>' + LineEnding +
    '    </BuildModes>' + LineEnding +
    '    <PublishOptions>' + LineEnding +
    '      <Version Value="2"/>' + LineEnding +
    '    </PublishOptions>' + LineEnding +
    '    <RunParams>' + LineEnding +
    '      <FormatVersion Value="2"/>' + LineEnding +
    '    </RunParams>' + LineEnding;
  if AGui then
    Result := Result +
      '    <RequiredPackages Count="1">' + LineEnding +
      '      <Item1>' + LineEnding +
      '        <PackageName Value="LCL"/>' + LineEnding +
      '      </Item1>' + LineEnding +
      '    </RequiredPackages>' + LineEnding +
      '    <Units Count="2">' + LineEnding +
      '      <Unit0>' + LineEnding +
      '        <Filename Value="' + AName + '.lpr"/>' + LineEnding +
      '        <IsPartOfProject Value="True"/>' + LineEnding +
      '      </Unit0>' + LineEnding +
      '      <Unit1>' + LineEnding +
      '        <Filename Value="unit1.pas"/>' + LineEnding +
      '        <IsPartOfProject Value="True"/>' + LineEnding +
      '        <ComponentName Value="Form1"/>' + LineEnding +
      '        <HasResources Value="True"/>' + LineEnding +
      '        <ResourceBaseClass Value="Form"/>' + LineEnding +
      '        <UnitName Value="Unit1"/>' + LineEnding +
      '      </Unit1>' + LineEnding +
      '    </Units>' + LineEnding
  else
    Result := Result +
      '    <Units Count="1">' + LineEnding +
      '      <Unit0>' + LineEnding +
      '        <Filename Value="' + AName + '.lpr"/>' + LineEnding +
      '        <IsPartOfProject Value="True"/>' + LineEnding +
      '      </Unit0>' + LineEnding +
      '    </Units>' + LineEnding;
  Result := Result +
    '  </ProjectOptions>' + LineEnding +
    '  <CompilerOptions>' + LineEnding +
    '    <Version Value="11"/>' + LineEnding +
    '    <Target>' + LineEnding +
    '      <Filename Value="' + AName + '"/>' + LineEnding +
    '    </Target>' + LineEnding +
    '    <SearchPaths>' + LineEnding +
    '      <IncludeFiles Value="$(ProjOutDir)"/>' + LineEnding +
    '      <UnitOutputDirectory Value="lib/$(TargetCPU)-$(TargetOS)"/>' + LineEnding +
    '    </SearchPaths>' + LineEnding;
  if AGui then
    Result := Result +
      '    <Linking>' + LineEnding +
      '      <Options>' + LineEnding +
      '        <Win32>' + LineEnding +
      '          <GraphicApplication Value="True"/>' + LineEnding +
      '        </Win32>' + LineEnding +
      '      </Options>' + LineEnding +
      '    </Linking>' + LineEnding;
  Result := Result +
    '  </CompilerOptions>' + LineEnding +
    '</CONFIG>' + LineEnding;
end;

function TfrmMNote.AICreateProject(AParams: TJSONObject;
  AResult: TJSONObject; out AError: string): Boolean;
var
  ProjectName, Location, Description, Template, Ident, Root: string;
  Context: TMNoteProjectContext;
  Files: TJSONArray;

  procedure AddFile(const ARelative, AText: string);
  begin
    if AISaveText(IncludeTrailingPathDelimiter(Root) + ARelative, AText) then
      Files.Add(ARelative);
  end;

begin
  Result := False;
  AError := '';
  ProjectName := Trim(AIJSONString(AParams, 'name', ''));
  if ProjectName = '' then
  begin
    AError := 'name é obrigatório.';
    Exit;
  end;
  Location := Trim(AIJSONString(AParams, 'location', ''));
  if (Location = '') or (not DirectoryExists(Location)) or
    (AIJSONString(AParams, 'ask_location', '') = 'true') then
  begin
    { O usuário escolhe onde gravar quando a IA não informou uma pasta
      válida (modelos pequenos costumam inventar caminhos). }
    Location := AIWorkFolder;
    if not SelectDirectory('Onde criar o projeto "' + ProjectName + '"?',
      Location, Location) then
    begin
      AError := 'O usuário cancelou a escolha da pasta do projeto.';
      Exit;
    end;
  end;
  if Location = '' then
  begin
    if (FSetMain <> nil) and DirectoryExists(FSetMain.Defaultfolder) then
      Location := FSetMain.Defaultfolder
    else if (FProjectContext <> nil) and FProjectContext.IsOpen then
      Location := ExtractFileDir(ExcludeTrailingPathDelimiter(
        FProjectContext.RootPath))
    else
      Location := GetUserDir;
  end;
  if not DirectoryExists(Location) then
  begin
    AError := 'A pasta de localização não existe: ' + Location;
    Exit;
  end;
  Description := AIJSONString(AParams, 'description', '');
  Template := LowerCase(Trim(AIJSONString(AParams, 'template', 'empty')));
  Context := TMNoteProjectContext.Create;
  try
    MNoteAIBackupDirectory(IncludeTrailingPathDelimiter(Location) + ProjectName);
    if not Context.CreateNew(Location, ProjectName, Description, True) then
    begin
      AError := Context.LastError;
      Exit;
    end;
    Root := Context.RootPath;
    Files := TJSONArray.Create;
    Files.Add(ExtractFileName(Context.ProjectFile));
    Ident := AIPascalIdentifier(ProjectName);
    if Template = 'lazarus_console' then
    begin
      AddFile(Ident + '.lpi', AILazarusProjectXML(Ident, False));
      AddFile(Ident + '.lpr',
        'program ' + Ident + ';' + LineEnding + LineEnding +
        '{$mode objfpc}{$H+}' + LineEnding + LineEnding +
        'uses' + LineEnding + '  {$IFDEF UNIX}cthreads,{$ENDIF}' + LineEnding +
        '  Classes, SysUtils;' + LineEnding + LineEnding +
        'begin' + LineEnding + '  WriteLn(''' + Ident + ''');' + LineEnding +
        'end.' + LineEnding);
    end
    else if Template = 'lazarus_gui' then
    begin
      AddFile(Ident + '.lpi', AILazarusProjectXML(Ident, True));
      AddFile(Ident + '.lpr',
        'program ' + Ident + ';' + LineEnding + LineEnding +
        '{$mode objfpc}{$H+}' + LineEnding + LineEnding +
        'uses' + LineEnding + '  {$IFDEF UNIX}cthreads,{$ENDIF}' + LineEnding +
        '  Interfaces, Forms, unit1;' + LineEnding + LineEnding +
        'begin' + LineEnding +
        '  RequireDerivedFormResource := True;' + LineEnding +
        '  Application.Initialize;' + LineEnding +
        '  Application.CreateForm(TForm1, Form1);' + LineEnding +
        '  Application.Run;' + LineEnding + 'end.' + LineEnding);
      AddFile('unit1.pas',
        'unit Unit1;' + LineEnding + LineEnding +
        '{$mode objfpc}{$H+}' + LineEnding + LineEnding +
        'interface' + LineEnding + LineEnding +
        'uses' + LineEnding +
        '  Classes, SysUtils, Forms, Controls, Graphics, Dialogs;' + LineEnding +
        LineEnding + 'type' + LineEnding +
        '  TForm1 = class(TForm)' + LineEnding + '  private' + LineEnding +
        '  public' + LineEnding + '  end;' + LineEnding + LineEnding +
        'var' + LineEnding + '  Form1: TForm1;' + LineEnding + LineEnding +
        'implementation' + LineEnding + LineEnding + '{$R *.lfm}' + LineEnding +
        LineEnding + 'end.' + LineEnding);
      AddFile('unit1.lfm',
        'object Form1: TForm1' + LineEnding + '  Left = 300' + LineEnding +
        '  Height = 400' + LineEnding + '  Top = 200' + LineEnding +
        '  Width = 600' + LineEnding + '  Caption = ''' + Ident + '''' +
        LineEnding + 'end' + LineEnding);
    end
    else if Template = 'python' then
    begin
      AddFile('main.py', 'def main():' + LineEnding + '    print("' + Ident +
        '")' + LineEnding + LineEnding + LineEnding +
        'if __name__ == "__main__":' + LineEnding + '    main()' + LineEnding);
      ForceDirectories(IncludeTrailingPathDelimiter(Root) + '.mnote');
      AddFile('.mnote' + PathDelim + 'build.json',
        '{"active":"default","profiles":{"default":{"executable":"python",' +
        '"working_directory":".","build_arguments":["-m","compileall","-q","."],' +
        '"rebuild_arguments":["-m","compileall","-f","-q","."]}}}');
    end
    else if (Template <> '') and (Template <> 'empty') then
    begin
      AError := 'template desconhecido: ' + Template +
        ' (use empty, lazarus_console, lazarus_gui ou python).';
      Exit;
    end;
    if not ActivateProject(Context.ProjectFile, True) then
    begin
      AError := 'Projeto criado em ' + Root + ', mas não pôde ser ativado.';
      Exit;
    end;
    AResult.Add('name', ProjectName);
    AResult.Add('root', Root);
    AResult.Add('project_file', Context.ProjectFile);
    AResult.Add('template', Template);
    AResult.Add('files', Files);
    Result := True;
  finally
    Context.Free;
  end;
end;

function TfrmMNote.AIProjectInfo: TJSONObject;
var
  OpenFiles: TJSONArray;
  I: Integer;
  PageItem: TItem;
  FullName: string;
begin
  Result := TJSONObject.Create;
  Result.Add('open', (FProjectContext <> nil) and FProjectContext.IsOpen);
  if (FProjectContext <> nil) and FProjectContext.IsOpen then
  begin
    Result.Add('name', FProjectContext.DisplayName);
    Result.Add('root', FProjectContext.RootPath);
    Result.Add('project_file', FProjectContext.ProjectFile);
    Result.Add('kind', MNoteProjectKindName(FProjectContext.Kind));
  end;
  if (FSetMain <> nil) then Result.Add('default_folder', FSetMain.Defaultfolder);
  OpenFiles := TJSONArray.Create;
  for I := 0 to pgMain.PageCount - 1 do
  begin
    PageItem := TItem(pgMain.Pages[I].Tag);
    if (PageItem = nil) or (Trim(PageItem.FileName) = '') then Continue;
    FullName := IncludeTrailingPathDelimiter(PageItem.DirName) + PageItem.FileName;
    OpenFiles.Add(FullName);
    if pgMain.Pages[I] = pgMain.ActivePage then
      Result.Add('active_file', FullName);
  end;
  Result.Add('open_files', OpenFiles);
  if (FTasksPanel <> nil) and FTasksPanel.AIHasProject then
    Result.Add('tasks_count', FTasksPanel.Service.Tasks.Count)
  else
    Result.Add('tasks_count', 0);
end;

function TfrmMNote.AIIDECommand(Sender: TObject; const ACommand,
  AParametersJSON: string; out AResultJSON, AError: string): Boolean;
var
  Data: TJSONData;
  Params, Output, Task: TJSONObject;
  FileName: string;
  Line: Integer;
  Tasks: TJSONArray;
begin
  Result := False;
  AResultJSON := '';
  AError := '';
  Data := nil;
  Output := TJSONObject.Create;
  try
    try
      if Trim(AParametersJSON) <> '' then Data := GetJSON(AParametersJSON);
      if Data is TJSONObject then Params := TJSONObject(Data)
      else Params := TJSONObject.Create;
      try
        FileName := AIJSONString(Params, 'path', '');
        if SameText(ACommand, 'OpenFile') or SameText(ACommand, 'OpenInEditor') then
        begin
          if not FileExists(FileName) then
          begin
            AError := 'Arquivo não encontrado: ' + FileName;
            Exit;
          end;
          OpenPaletteFile(FileName);
          Line := StrToIntDef(AIJSONString(Params, 'line', '0'), 0);
          if Line > 0 then NavigateSearchResult(FileName, Line, 1, 0);
          Output.Add('opened', FileName);
          Result := True;
        end
        else if SameText(ACommand, 'FileChanged') then
        begin
          ReloadReplacedSearchFile(FileName);
          if (Params.Find('open') <> nil) and (Params.Find('open').JSONType = jtBoolean) and
            Params.Booleans['open'] and FileExists(FileName) then
            OpenPaletteFile(FileName);
          if FSolutionExplorer <> nil then FSolutionExplorer.Refresh;
          if FFilesPanel <> nil then FFilesPanel.Refresh;
          Output.Add('path', FileName);
          Result := True;
        end
        else if SameText(ACommand, 'BuildFinished') then
        begin
          if FOutputPanel <> nil then
            FOutputPanel.Add(mocBuild, LineEnding + '[IA] ' +
              AIJSONString(Params, 'output', '') + LineEnding);
          if FProblemsPanel <> nil then
            FProblemsPanel.ParseBuildOutput(AIJSONString(Params, 'output', ''),
              'Build (IA)');
          Result := True;
        end
        else if SameText(ACommand, 'ProjectInfo') then
        begin
          FreeAndNil(Output);
          Output := AIProjectInfo;
          Result := True;
        end
        else if SameText(ACommand, 'CreateProject') then
          Result := AICreateProject(Params, Output, AError)
        else if SameText(ACommand, 'ListTasks') then
        begin
          if (FTasksPanel = nil) or not FTasksPanel.AIHasProject then
          begin
            AError := 'Nenhum projeto MNote2 aberto.';
            Exit;
          end;
          Tasks := FTasksPanel.AIListTasks(AIJSONString(Params, 'status', ''),
            StrToIntDef(AIJSONString(Params, 'max_results', '200'), 200));
          Output.Add('count', Tasks.Count);
          Output.Add('tasks', Tasks);
          Result := True;
        end
        else if SameText(ACommand, 'CreateTask') then
        begin
          if FTasksPanel = nil then
          begin
            AError := 'Painel de tarefas indisponível.';
            Exit;
          end;
          Result := FTasksPanel.AICreateTask(Params, Task, AError);
          if Result then
          begin
            Output.Add('id', Task.Get('id', ''));
            Output.Add('wbs', Task.Get('wbs', ''));
            Output.Add('level', Task.Get('level', 1));
            Output.Add('title', Task.Get('title', ''));
            if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkTasks);
          end;
        end
        else if SameText(ACommand, 'SaveAll') then
        begin
          CommandSaveAll(nil);
          Output.Add('saved_tabs', pgMain.PageCount);
          if (FTasksPanel <> nil) and FTasksPanel.AIHasProject then
            Output.Add('project_saved', FTasksPanel.Service.Save);
          Result := True;
        end
        else if SameText(ACommand, 'SaveProject') then
        begin
          if (FTasksPanel = nil) or (FProjectContext = nil) or
            not FProjectContext.IsOpen then
            AError := 'Nenhum projeto aberto.'
          else if not FTasksPanel.Service.Save then
            AError := FTasksPanel.Service.LastError
          else
          begin
            Output.Add('saved', True);
            Result := True;
          end;
        end
        else if SameText(ACommand, 'OpenProject') then
        begin
          FileName := AIJSONString(Params, 'project_path', '');
          if (FileName = '') or not (FileExists(FileName) or
            DirectoryExists(FileName)) then
            AError := 'Projeto não encontrado: ' + FileName
          else if not ActivateProject(FileName, True) then
            AError := 'Não foi possível abrir o projeto: ' + FileName
          else
          begin
            FreeAndNil(Output);
            Output := AIProjectInfo;
            Result := True;
          end;
        end
        else if SameText(ACommand, 'ChooseFolder') then
        begin
          FileName := AIJSONString(Params, 'initial_dir', '');
          if (FileName = '') or not DirectoryExists(FileName) then
            FileName := AIWorkFolder;
          if SelectDirectory(AIJSONString(Params, 'title', 'Escolha uma pasta'),
            FileName, FileName) then
          begin
            Output.Add('path', FileName);
            Result := True;
          end
          else AError := 'O usuário cancelou a escolha da pasta.';
        end
        else if SameText(ACommand, 'AskUser') then
        begin
          FileName := AIJSONString(Params, 'default', '');
          if InputQuery('Pergunta da IA', AIJSONString(Params, 'question',
            'A IA precisa de uma informação:') + AIOptionsText(Params),
            FileName) then
          begin
            Output.Add('answer', FileName);
            Result := True;
          end
          else AError := 'O usuário não respondeu (cancelou).';
        end
        else if SameText(ACommand, 'ProposePlan') then
          Result := AIProposePlan(Params, Output, AError)
        else if SameText(ACommand, 'PlanTasks') then
          Result := AIPlanTasks(Params, Output, AError)
        else if SameText(ACommand, 'ReadHistory') then
          Result := AIReadHistory(Params, Output, AError)
        else if SameText(ACommand, 'ReadOutput') then
          Result := AIReadOutput(Params, Output, AError)
        else if SameText(ACommand, 'DBChart') then
          Result := AIShowChart(Params, Output, AError)
        else if SameText(ACommand, 'GenerateDBDictionary') then
        begin
          if (frmmquery2 = nil) or not (frmmquery2.zconpost.Connected or
            frmmquery2.zconsqlite.Connected) then
            AError := 'Nenhuma conexão PostgreSQL/SQLite ativa no MQuery2.'
          else
          begin
            GenerateDataDictionary(nil);
            if (FDBDictionaryPanel <> nil) and
              (Trim(FDBDictionaryPanel.Service.AsJSON) <> '') then
            begin
              MNoteAI.StoreDatabaseDictionaryFromAgent(
                FDBDictionaryPanel.Service.AsJSON);
              Output.Add('generated', True);
              Result := True;
            end
            else AError := 'O dicionário não pôde ser gerado pela conexão do MQuery2.';
          end;
        end
        else if SameText(ACommand, 'DBDictionaryReady') then
        begin
          MNoteAI.StoreDatabaseDictionaryFromAgent(AIJSONString(Params, 'json', ''));
          if (Params.Find('open_in_editor') <> nil) and
            (Params.Find('open_in_editor').JSONType = jtBoolean) and
            Params.Booleans['open_in_editor'] then
          begin
            FileName := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
              'dicionario_ia.md';
            ForceDirectories(ExtractFileDir(FileName));
            AISaveText(FileName, AIJSONString(Params, 'markdown', ''));
            OpenGeneratedFile(FileName);
          end;
          Result := True;
        end
        else if SameText(ACommand, 'OpenDBDictionary') then
        begin
          OpenDatabaseDictionaryTab;
          Result := True;
        end
        else if SameText(ACommand, 'UpdateTask') then
        begin
          if FTasksPanel = nil then
          begin
            AError := 'Painel de tarefas indisponível.';
            Exit;
          end;
          Result := FTasksPanel.AIUpdateTask(Params, Task, AError);
          if Result then
          begin
            Output.Add('id', Task.Get('id', ''));
            Output.Add('status', Task.Get('status', ''));
            Output.Add('progress_percent', Task.Get('progress_percent', 0));
          end;
        end
        else
          AError := 'Comando de IDE desconhecido: ' + ACommand;
      finally
        if Params <> Data then Params.Free;
      end;
    except
      on E: Exception do
      begin
        Result := False;
        AError := ACommand + ': ' + E.Message;
      end;
    end;
    if Result and (Output <> nil) then AResultJSON := Output.AsJSON;
  finally
    Output.Free;
    Data.Free;
  end;
end;

procedure TfrmMNote.AIChartFormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
end;

function TfrmMNote.AIShowChart(AParams, AOutput: TJSONObject;
  out AError: string): Boolean;
var
  Conn: TZConnection;
  Query: TZQuery;
  ChartForm: TForm;
  Chart: TQueryChartPanel;
  Profile, SQL, Title, SavePath: string;
  FieldsOK: Boolean;
begin
  Result := False;
  AError := '';
  SQL := AIJSONString(AParams, 'sql', '');
  if not MNoteAIDBIsReadOnlySQL(SQL) then
  begin
    AError := 'DBChart exige uma consulta de leitura (SELECT/WITH).';
    Exit;
  end;
  Conn := TZConnection(MNoteAIDBOpenConnection(AParams, Profile, AError));
  if Conn = nil then Exit;
  Title := AIJSONString(AParams, 'title', '');
  if Title = '' then Title := 'Gráfico da IA';
  ChartForm := TForm.CreateNew(Self);
  try
    ChartForm.InsertComponent(Conn);
    ChartForm.Caption := Title + ' — ' + Profile;
    ChartForm.Width := 960;
    ChartForm.Height := 620;
    ChartForm.Position := poMainFormCenter;
    ChartForm.OnClose := @AIChartFormClose;
    Query := TZQuery.Create(ChartForm);
    Query.Connection := Conn;
    Query.SQL.Text := SQL;
    Query.Open;
    Chart := TQueryChartPanel.Create(ChartForm);
    Chart.Parent := ChartForm;
    Chart.Align := alClient;
    ChartForm.Show;
    Chart.LoadFromDataSet(Query, Title, SQL);
    FieldsOK := Chart.ConfigureChart(AIJSONString(AParams, 'chart_type', ''),
      AIJSONString(AParams, 'category', ''), AIJSONString(AParams, 'value', ''),
      AIJSONString(AParams, 'aggregate', ''), False);
    Application.ProcessMessages;
    AOutput.Add('shown', True);
    AOutput.Add('rows', Query.RecordCount);
    if not FieldsOK then
      AOutput.Add('warning', 'category/value não encontrados; o gráfico usou as colunas automáticas.');
    SavePath := AIJSONString(AParams, 'save_path', '');
    if SavePath <> '' then
    begin
      if Chart.SaveToPNG(SavePath) then AOutput.Add('saved_png', SavePath)
      else AOutput.Add('saved_png', '');
    end;
    Result := True;
  except
    on E: Exception do
    begin
      AError := 'Falha ao gerar o gráfico: ' + E.Message;
      ChartForm.Free;
    end;
  end;
end;

function TfrmMNote.AIReadHistory(AParams, AOutput: TJSONObject;
  out AError: string): Boolean;
var
  Kind, HistText: string;
  MaxChars: Integer;

  function Tail(const AText: string): string;
  begin
    if Length(AText) > MaxChars then
      Result := Copy(AText, Length(AText) - MaxChars + 1, MaxChars)
    else Result := AText;
  end;
begin
  AError := '';
  Kind := LowerCase(AIJSONString(AParams, 'kind', ''));
  MaxChars := StrToIntDef(AIJSONString(AParams, 'max_chars', '12000'), 12000);
  if (MaxChars < 200) or (MaxChars > 20000) then MaxChars := 12000;
  if (Kind = '') or (Kind = 'questions') then
  begin
    if mequestion <> nil then HistText := mequestion.Lines.Text else HistText := '';
    AOutput.Add('questions', Tail(HistText));
  end;
  if (Kind = '') or (Kind = 'chat') then
  begin
    if meChatHist <> nil then HistText := meChatHist.Lines.Text else HistText := '';
    AOutput.Add('chat', Tail(HistText));
  end;
  if (Kind = '') or (Kind = 'session') then
    AOutput.Add('session', Tail(MNoteAI.Session.AsJSON));
  Result := True;
end;

function TfrmMNote.AIReadOutput(AParams, AOutput: TJSONObject;
  out AError: string): Boolean;
var
  ChannelText, OutText: string;
  Channel, Found: TMNoteOutputChannel;
  Known: Boolean;
  TailChars: Integer;
begin
  Result := False;
  AError := '';
  if FOutputPanel = nil then
  begin
    AError := 'Painel Output indisponível.';
    Exit;
  end;
  ChannelText := LowerCase(Trim(AIJSONString(AParams, 'channel', 'build')));
  if ChannelText = '' then ChannelText := 'build';
  Known := False;
  Found := mocBuild;
  for Channel := Low(TMNoteOutputChannel) to High(TMNoteOutputChannel) do
    if SameText(TMNoteOutputModel.ChannelName(Channel), ChannelText) then
    begin
      Found := Channel;
      Known := True;
    end;
  if not Known then
  begin
    AError := 'Canal desconhecido: ' + ChannelText +
      ' (use build, ai, search, database, python, agent ou log).';
    Exit;
  end;
  TailChars := StrToIntDef(AIJSONString(AParams, 'tail', '12000'), 12000);
  if (TailChars < 200) or (TailChars > 20000) then TailChars := 12000;
  OutText := FOutputPanel.Model.TextOf(Found);
  if Length(OutText) > TailChars then
    OutText := Copy(OutText, Length(OutText) - TailChars + 1, TailChars);
  AOutput.Add('channel', TMNoteOutputModel.ChannelName(Found));
  AOutput.Add('text', OutText);
  if (Found = mocBuild) and (FProblemsPanel <> nil) then
    AOutput.Add('hint', 'Use BuildDiagnostics para erros estruturados (arquivo/linha).');
  Result := True;
end;

function TfrmMNote.ConfirmAIAction(Sender: TObject;
  ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject;
  out AReason: string): Boolean;
var
  Details: string;
  Masked: TJSONObject;
  Buttons: TMsgDlgButtons;
  Warning: string;
begin
  AReason := '';
  if ADescriptor = nil then
  begin
    AReason := 'A ação solicitada não possui descritor válido.';
    Exit(False);
  end;
  if AParameters <> nil then
  begin
    Masked := TJSONObject(AParameters.Clone);
    try
      if Masked.IndexOfName('password') >= 0 then
        Masked.Strings['password'] := '********';
      Details := Masked.FormatJSON;
    finally
      Masked.Free;
    end;
  end
  else Details := '{}';
  if (SameText(ADescriptor.Name, 'WriteFile') or
    SameText(ADescriptor.Name, 'ReplaceInFile')) and
    MNoteAI.Profiles.PreviewChanges and (not FAIAutoApprove) then
  begin
    case ShowAIDiffPreview(Sender, ADescriptor, AParameters) of
      mrYes: Result := True;
      mrYesToAll:
        begin
          FAIAutoApprove := True;
          Result := True;
        end;
    else
      Result := False;
    end;
    if not Result then AReason := 'A alteração foi rejeitada pelo usuário na prévia (diff).';
    AITraceLog(atlDecision, 'main.ConfirmAIAction', 'Prévia da alteração',
      ADescriptor.Name + ' → aplicada: ' + AITraceBool(Result));
    Exit;
  end;
  if FAIAutoApprove and not ADescriptor.AlwaysConfirm then
  begin
    AITraceLog(atlDecision, 'main.ConfirmAIAction', 'Aprovação automática',
      ADescriptor.Name + ' aprovada por "Sim para todos" deste pedido.');
    Exit(True);
  end;
  if Length(Details) > 1500 then
    Details := Copy(Details, 1, 1500) + LineEnding + '... (conteúdo resumido)';
  if ADescriptor.AlwaysConfirm then
  begin
    { Sistema operacional, servidores remotos e SQL que altera dados:
      confirmação individual, sem "Sim para todos". }
    Buttons := [mbYes, mbNo];
    Warning := 'ATENÇÃO: esta ação altera o sistema, um servidor ou um banco ' +
      'de dados e sempre pede confirmação.';
  end
  else
  begin
    Buttons := [mbYes, mbYesToAll, mbNo];
    Warning := '("Sim para todos" aprova as próximas ações até o fim deste pedido.)';
  end;
  case MessageDlg('Confirmar ação da IA',
    'A IA solicitou a ação real "' + ADescriptor.Name + '".' +
    LineEnding + 'Efeito: ' + MNoteAIActionEffectName(ADescriptor.Effect) +
    LineEnding + 'Parâmetros:' + LineEnding + Details + LineEnding +
    LineEnding + 'Deseja executar?' + LineEnding + Warning,
    mtConfirmation, Buttons, 0) of
    mrYes: Result := True;
    mrYesToAll:
      begin
        FAIAutoApprove := True;
        Result := True;
      end;
  else
    Result := False;
  end;
  if not Result then AReason := 'A ação foi recusada pelo usuário.';
  AITraceLog(atlDecision, 'main.ConfirmAIAction', 'Confirmação do usuário',
    ADescriptor.Name + ' → aprovada: ' + AITraceBool(Result),
    AITraceKV(['acao', ADescriptor.Name,
      'efeito', MNoteAIActionEffectName(ADescriptor.Effect),
      'aprovada', AITraceBool(Result)]) +
    AITraceBlock('PARÂMETROS', Details));
end;

procedure TfrmMNote.AISessionChanged(Sender: TObject);
var
  Step: TMNoteAISessionStep;
begin
  if FChatMemoryMapPanel <> nil then FChatMemoryMapPanel.RefreshMap;
  if FAIMonitorPanel <> nil then FAIMonitorPanel.Refresh;
  if (FOutputPanel <> nil) and (MNoteAI.Session.Count > 0) then
  begin
    Step := MNoteAI.Session[MNoteAI.Session.Count - 1];
    FOutputPanel.Add(mocAgent, Format('%d. %s â€” %s â€” %d ms',
      [Step.Order, MNoteAIRoleName(Step.Role), Step.Status, Step.LatencyMS]) +
      LineEnding);
  end;
end;

procedure TfrmMNote.AICompleted(Sender: TObject; ASuccess: Boolean;
  const AResponse, AError: string);
var
  ResponseText: string;
  SQLText, SQLValidationError, SQLProtocol: string;
  ChangeSet: TAISourceChangeSet;
  ContractError: string;
  SQLValidator: TMNoteSQLValidationService;
  SQLPage: TTabSheet;
  GeneratedItem: TItem;
  PlanError, UnderstandingJSON, Questions: string;
  PlanReady: Boolean;
  Destination: string;
  TraceLevel: TMNoteAITraceLevel;
begin
  FAIAutoApprove := False;
  StopAIThinking;
  if FStartTasksAfterAI then
  begin
    { A IA aprovou um plano com PlanTasks: executa e valida as tarefas. }
    FStartTasksAfterAI := False;
    Application.QueueAsyncCall(@StartTasksAutoRunAsync, 0);
  end;
  if FPendingPlanGeneration then Destination := 'planejamento (Tasks)'
  else if FPendingTaskExecution then Destination := 'execução de tarefa ' + FPendingTaskID
  else if FPendingOrchestratorAction then Destination := 'orquestrador (' + FPendingOrchestratorKind + ')'
  else if FPendingSQLGeneration then Destination := 'geração de SQL'
  else if FPendingAIProposal then Destination := 'proposta de alteração (Changes)'
  else Destination := 'diálogo';
  if ASuccess then TraceLevel := atlResponse else TraceLevel := atlError;
  AITraceLog(TraceLevel, 'main.AICompleted', 'Resposta entregue à interface',
    'Sucesso: ' + AITraceBool(ASuccess) + ' • destino: ' + Destination +
    ' • ' + AITraceShort(AResponse + AError, 120),
    AITraceKV(['sucesso', AITraceBool(ASuccess), 'destino', Destination,
      'pergunta', FPendingAIQuestion, 'erro', AError]) +
    AITraceBlock('RESPOSTA FINAL', AResponse));
  ResponseText := AResponse;
  if (not ASuccess) and (Trim(AError) <> '') then
  begin
    { Na falha, o erro é a resposta. Uma ação JSON pendente (pedido de
      ferramenta que não chegou a rodar) não é resposta para o usuário. }
    ResponseText := 'A IA não concluiu o pedido: ' + AError;
    if (Trim(AResponse) <> '') and (Pos('"action"', AResponse) = 0) then
      ResponseText := ResponseText + LineEnding + LineEnding + AResponse;
  end;
  if Trim(ResponseText) = '' then
    ResponseText := 'A operação terminou sem resposta.';
  if FPendingPlanGeneration then
  begin
    FPendingPlanGeneration := False;
    if not ASuccess then
    begin
      PresentAIResponse(ResponseText, False);
      Exit;
    end;
    if Pos('PLANNING_NEEDS_INFORMATION' + LineEnding, AResponse) = 1 then
    begin
      UnderstandingJSON := Copy(AResponse,
        Length('PLANNING_NEEDS_INFORMATION' + LineEnding) + 1, MaxInt);
      if TMNoteAIPlanContract.ValidateUnderstanding(UnderstandingJSON,
        PlanReady, Questions, PlanError) then
        PresentAIResponse('A IA de Gestão interrompeu o planejamento para confirmar:' +
          LineEnding + Questions + LineEnding + LineEnding + UnderstandingJSON, True)
      else
        PresentAIResponse('A etapa Entender retornou um contrato inválido: ' +
          PlanError + LineEnding + UnderstandingJSON, False);
      Exit;
    end;
    if FTasksPanel.ReviewAndApplyPlan(AResponse, FPendingPlanInput,
      FPendingPlanRevision, PlanError) then
      PresentAIResponse('Plano revisado e salvo após sua confirmação.', True)
    else
      PresentAIResponse(PlanError + LineEnding + LineEnding + AResponse,
        Pos('cancelado pelo usuário', LowerCase(PlanError)) > 0);
    Exit;
  end;
  if FPendingTaskExecution then
  begin
    FPendingTaskExecution := False;
    if FTasksPanel = nil then Exit;
    if not ASuccess then
    begin
      FTasksPanel.TaskExecutionFailed(FPendingTaskID, ResponseText);
      PresentAIResponse(ResponseText, False);
      Exit;
    end;
    PlanReady := FTasksPanel.ApplyTaskExecutionResult(FPendingTaskID, AResponse, PlanError);
    PresentAIResponse('=== EXECUÇÃO DA TAREFA ' + FPendingTaskID + ' ===' + LineEnding +
      PlanError + LineEnding + LineEnding + AResponse, PlanReady);
    MessageHint('Tarefa ' + FPendingTaskID + ': ' + PlanError);
    FTasksPanel.ContinueAutoRun;
    Exit;
  end;
  if FPendingOrchestratorAction then
  begin
    FPendingOrchestratorAction := False;
    if not ASuccess then
    begin
      PresentAIResponse(ResponseText, False);
      Exit;
    end;
    PresentAIResponse('=== RESPOSTA DO ORQUESTRADOR IA (' + FPendingOrchestratorKind + ') ===' + LineEnding + LineEnding + AResponse, True);
    MessageHint('Sugestão da IA recebida. Verifique o painel de resultados.');
    Exit;
  end;
  if FPendingSQLGeneration then
  begin
    FPendingSQLGeneration := False;
    if not ASuccess then
    begin
      PresentAIResponse(ResponseText, False);
      Exit;
    end;
    SQLText := TMNoteSQLValidationService.StripMarkdown(AResponse);
    SQLProtocol := 'generic';
    if (frmmquery2 <> nil) and frmmquery2.zconpost.Connected then
      SQLProtocol := frmmquery2.zconpost.Protocol
    else if (frmmquery2 <> nil) and frmmquery2.zconsqlite.Connected then
      SQLProtocol := frmmquery2.zconsqlite.Protocol;
    SQLValidator := TMNoteSQLValidationService.Create;
    try
      if not SQLValidator.ValidatePlaceholders(SQLText, SQLProtocol) then
      begin
        PresentAIResponse('O SQL proposto foi recusado pela validação local: ' +
          SQLValidator.LastError + LineEnding + LineEnding + AResponse, False);
        Exit;
      end;
      if ((UpperCase(Copy(Trim(SQLText), 1, 6)) = 'SELECT') or
          (UpperCase(Copy(Trim(SQLText), 1, 4)) = 'WITH')) and
        (frmmquery2 <> nil) then
      begin
        if frmmquery2.zconpost.Connected then
          SQLValidator.ValidateWithExplain(frmmquery2.zconpost, SQLText)
        else if frmmquery2.zconsqlite.Connected then
          SQLValidator.ValidateWithExplain(frmmquery2.zconsqlite, SQLText);
        SQLValidationError := SQLValidator.LastError;
        if SQLValidationError <> '' then
        begin
          PresentAIResponse('O SQL proposto não passou no EXPLAIN: ' +
            SQLValidationError + LineEnding + LineEnding + SQLText, False);
          Exit;
        end;
      end;
    finally
      SQLValidator.Free;
    end;
    if not ShowConfirm('SQL validado e não executado. Abrir em uma nova aba para revisão?') then
    begin
      PresentAIResponse(SQLText, True);
      Exit;
    end;
    SQLPage := NovoItem;
    GeneratedItem := TItem(SQLPage.Tag);
    GeneratedItem.FileExt := '.sql';
    GeneratedItem.syn.Text := SQLText;
    SQLPage.Caption := 'SQL gerado (não executado)';
    PresentAIResponse('SQL validado e transferido para uma nova aba. Nada foi executado.', True);
    Exit;
  end;
  if FPendingAIProposal then
  begin
    if ASuccess and TMNoteAIChangeContract.Parse(AResponse,
      FChangesPanel.Manager, ChangeSet, ContractError) then
    begin
      FPendingAIProposal := False;
      FChangesPanel.Present(ChangeSet);
      if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkChanges);
      PresentAIResponse('Proposta estruturada validada. Revise o diff em Changes; nenhum arquivo foi alterado.', True);
      Exit;
    end;
    if ASuccess and TMNoteAIChangeContract.MayRetry(aceInvalidContract,
      FAIProposalRetryCount) then
    begin
      Inc(FAIProposalRetryCount);
      FAIProposalRetryQuestion := 'Corrija somente o contrato JSON. Erro: ' +
        ContractError + LineEnding + 'Resposta inválida anterior:' + LineEnding +
        AResponse;
      Application.QueueAsyncCall(@RetryAIChangeContract, 0);
      Exit;
    end;
    FPendingAIProposal := False;
    if ASuccess then
    begin
      ResponseText := 'Contrato inválido: ' + ContractError +
        LineEnding + LineEnding + 'Resposta bruta:' + LineEnding + AResponse;
      ASuccess := False;
    end;
  end;
  if FPendingCodeActionActive then
  begin
    FPendingCodeActionActive := False;
    if ASuccess and (FPendingCodeAction in [aicaSuggestImprovement,
      aicaFindBugs]) and (Trim(AResponse) <> '') then
    begin
      FLastAISuggestion := AResponse;
      FLastAISuggestionKind := FPendingCodeAction;
      FLastAISuggestionFile := FPendingCodeFile;
      PresentAIResponse(ResponseText, ASuccess);
      Application.QueueAsyncCall(@OfferImplementSuggestion, 0);
      Exit;
    end;
    if (FPendingCodeAction in [aicaApplyImprovement, aicaFixBugs]) and
      (FPendingCodeFile <> '') and FileExists(FPendingCodeFile) then
      ReloadReplacedSearchFile(FPendingCodeFile);
  end;
  PresentAIResponse(ResponseText, ASuccess);
end;

function TfrmMNote.DialogDarkMode: Boolean;
begin
  Result := (FSetMain <> nil) and SameText(Trim(FSetMain.EditorTheme), 'Dark');
end;

procedure TfrmMNote.StartAIThinking(const AQuestion, AFirstStep: string);
var
  Items: TMNoteAITraceEntryArray;
  LiveLabel, LiveText: string;
begin
  if FThinkSteps = nil then FThinkSteps := TStringList.Create;
  FThinkSteps.Clear;
  Items := AITrace.Snapshot(0);
  if Length(Items) > 0 then FThinkSinceSeq := Items[High(Items)].Seq
  else FThinkSinceSeq := 0;
  FThinkLiveStartVersion := AITrace.LiveSnapshot(LiveLabel, LiveText);
  FThinkLiveVersion := FThinkLiveStartVersion;
  FThinkStart := GetTickCount64;
  FThinkStartTime := Now;
  FThinkLastSecond := 0;
  FThinkQuestion := AQuestion;
  FThinkFinalHTML := '';
  FThinkActive := True;
  if AFirstStep <> '' then FThinkSteps.Add('00:00'#9 + AFirstStep);
  if FThinkTimer = nil then
  begin
    FThinkTimer := TTimer.Create(Self);
    FThinkTimer.Interval := 500;
    FThinkTimer.OnTimer := @ThinkTimerTick;
  end;
  FThinkTimer.Enabled := True;
  RenderAIThinkingNow;
end;

function TfrmMNote.CollectAIThinkingSteps: Boolean;
var
  Items: TMNoteAITraceEntryArray;
  I: Integer;
  StepText: string;
  StepMS: Int64;
begin
  Result := False;
  if FThinkSteps = nil then Exit;
  Items := AITrace.Snapshot(FThinkSinceSeq);
  for I := 0 to High(Items) do
  begin
    FThinkSinceSeq := Items[I].Seq;
    if not AIThinkingStepText(Items[I], StepText) then Continue;
    StepMS := Round((Items[I].Time - FThinkStartTime) * MSecsPerDay);
    if StepMS < 0 then StepMS := 0;
    FThinkSteps.Add(Format('%.2d:%.2d', [StepMS div 60000, (StepMS div 1000) mod 60]) +
      #9 + StepText);
    Result := True;
  end;
end;

procedure TfrmMNote.RenderAIThinkingNow;
var
  LiveLabel, LiveText: string;
begin
  if (FDialogHtml = nil) or not FThinkActive then Exit;
  FThinkLiveVersion := AITrace.LiveSnapshot(LiveLabel, LiveText);
  if FThinkLiveVersion = FThinkLiveStartVersion then LiveText := '';
  FDialogHtml.SetHtmlFromStr(RenderAIThinkingHTML(FThinkQuestion,
    GetTickCount64 - FThinkStart, FThinkSteps, DialogDarkMode, LiveText));
end;

procedure TfrmMNote.ThinkTimerTick(Sender: TObject);
var
  NeedRender: Boolean;
  Second: QWord;
  LiveLabel, LiveText: string;
begin
  if not FThinkActive then
  begin
    if FThinkTimer <> nil then FThinkTimer.Enabled := False;
    Exit;
  end;
  NeedRender := CollectAIThinkingSteps;
  if AITrace.LiveSnapshot(LiveLabel, LiveText) <> FThinkLiveVersion then
    NeedRender := True;
  Second := (GetTickCount64 - FThinkStart) div 1000;
  if Second <> FThinkLastSecond then
  begin
    FThinkLastSecond := Second;
    NeedRender := True;
  end;
  if NeedRender then RenderAIThinkingNow;
end;

function TfrmMNote.StopAIThinking: string;
begin
  if FThinkTimer <> nil then FThinkTimer.Enabled := False;
  if FThinkActive then
  begin
    CollectAIThinkingSteps;
    FThinkActive := False;
    FThinkFinalHTML := RenderAIThinkingBlock(GetTickCount64 - FThinkStart,
      FThinkSteps, False, DialogDarkMode);
  end;
  Result := FThinkFinalHTML;
end;

procedure TfrmMNote.PresentAIResponse(const AResponse: string;
  ASuccess: Boolean);
var
  CodeBlocks: TCodigo;
  CodeItem: TFonte;
  I: Integer;
  CleanResponse: string;
  IsDarkTheme: Boolean;
  ThinkingHTML: string;
begin
  ThinkingHTML := StopAIThinking;
  FThinkFinalHTML := '';
  CleanResponse := UnwrapAIConversationalJSON(AResponse);
  if FOutputPanel <> nil then
    FOutputPanel.SetText(mocAI, CleanResponse);
  meChatHist.Lines.Add('');
  meChatHist.Lines.Add('Question: ' + FPendingAIQuestion);
  meChatHist.Lines.Add('Response: ' + CleanResponse);
  meDialog.Lines.Clear;
  meDialog.Lines.Add('Question: ' + FPendingAIQuestion);
  meDialog.Lines.Add('Response: ' + CleanResponse);
  if FDialogHtml <> nil then
  begin
    IsDarkTheme := (FSetMain <> nil) and
      SameText(Trim(FSetMain.EditorTheme), 'Dark');
    FDialogHtml.SetHtmlFromStr(
      RenderAIDialogHTML(FPendingAIQuestion, CleanResponse, ASuccess, IsDarkTheme,
        ThinkingHTML)
    );
  end;
  meCodes.Lines.Clear;
  if ASuccess then
  begin
    CodeBlocks := TCodigo.Create;
    try
      CodeBlocks.AnalisaTexto(CleanResponse);
      for I := 0 to CodeBlocks.Count - 1 do
      begin
        CodeItem := TFonte(CodeBlocks.Items[I]);
        meCodes.Lines.Add(CodeItem.codigo);
        meCodes.Lines.Add('');
      end;
    finally
      CodeBlocks.Free;
    end;
  end;
  if FPendingAIInputWasVoice and ASuccess then SpeakAIResponse(CleanResponse);
  { A pergunta já saiu da caixa no envio; só limpa se ainda for ela (não
    apaga o que o usuário começou a digitar enquanto a IA pensava). }
  if edChat.Text = FPendingAIQuestion then edChat.Clear;
end;

procedure TfrmMNote.SpeakAIResponse(const AResponse: string);
begin
  if not MNoteVoiceOutput.Speak(AResponse) and
    FSetMain.VoiceOutputEnabled then
    MessageHint('Voice Output: ' + MNoteVoiceOutput.LastError);
end;

procedure TfrmMNote.VoiceCommandReceived(Sender: TObject;
  const ACommand: string);
begin
  if Trim(ACommand) = '' then
  begin
    SpeakAIResponse('Estou ouvindo.');
    Exit;
  end;
  edChat.Text := ACommand;
  FPendingAIInputWasVoice := True;
  QuestionChat;
end;

procedure TfrmMNote.CollectPaletteFiles(AFiles: TStrings);
var
  PageIndex: Integer;
  PageItem: TItem;
  FullName: string;
begin
  for PageIndex := 0 to pgMain.PageCount - 1 do
  begin
    PageItem := TItem(pgMain.Pages[PageIndex].Tag);
    if (PageItem = nil) or (PageItem.FileName = '') then Continue;
    FullName := IncludeTrailingPathDelimiter(PageItem.DirName) +
      PageItem.FileName;
    if AFiles.IndexOf(FullName) < 0 then
      AFiles.Add(FullName);
  end;
end;

procedure TfrmMNote.OpenDatabaseDictionaryTab;
var
  BaseDir, FileName: string;
begin
  { Gera o DDL do dicionario da conexao ativa do MQuery e abre numa aba. }
  if frmmquery2 = nil then Exit;
  {$IFDEF WINDOWS}
  BaseDir := GetAppConfigDir(False);
  {$ELSE}
  BaseDir := GetUserDir;
  {$ENDIF}
  ForceDirectories(BaseDir);
  try
    if frmmquery2.zconpost.Connected then
    begin
      FileName := IncludeTrailingPathDelimiter(BaseDir) + 'dicionario.sql';
      frmmquery2.CriaDicionarioPost(FileName);
    end
    else if frmmquery2.zconsqlite.Connected then
    begin
      FileName := IncludeTrailingPathDelimiter(BaseDir) + 'dicionario_sqlite.sql';
      frmmquery2.CriaDicionarioSQLite(FileName);
    end
    else
      Exit;
    OpenGeneratedFile(FileName);
  except
    on E: Exception do
      if FOutputPanel <> nil then
        FOutputPanel.Add(mocDatabase, 'Dicionário não aberto no editor: ' +
          E.Message + LineEnding);
  end;
end;

procedure TfrmMNote.OpenGeneratedFile(const AFileName: string);
var
  Item: TItem;
begin
  { Abre (ou recarrega) um arquivo gerado por outra janela, como o dicionario
    de dados do MQuery, numa aba do editor principal e traz o MNote2 a frente. }
  if (Trim(AFileName) = '') or not FileExists(AFileName) then Exit;
  if FocusFile(AFileName) then
  begin
    Item := TItem(pgMain.ActivePage.Tag);
    if (Item <> nil) and (Item.syn <> nil) then
    begin
      Item.syn.Lines.LoadFromFile(AFileName);
      Item.syn.Modified := False;
    end;
  end
  else
    Carregar(AFileName);
  if WindowState = wsMinimized then WindowState := wsNormal;
  Show;
  BringToFront;
  if (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    Item := TItem(pgMain.ActivePage.Tag);
    if (Item <> nil) and (Item.syn <> nil) and Item.syn.CanFocus then
      Item.syn.SetFocus;
  end;
end;

procedure TfrmMNote.OpenPaletteFile(const AFileName: string);
begin
  if not FocusFile(AFileName) then
    LoadArquivo(AFileName);
end;

procedure TfrmMNote.PaletteClosed(Sender: TObject);
var
  PageItem: TItem;
begin
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    PageItem := TItem(pgMain.ActivePage.Tag);
    if (PageItem <> nil) and (PageItem.syn <> nil) and PageItem.syn.CanFocus then
      PageItem.syn.SetFocus;
  end;
end;

procedure TfrmMNote.CollectSearchDocuments(
  ADocuments: TMNoteSearchDocuments);
var
  PageIndex: Integer;
  PageItem: TItem;
  FullName: string;
begin
  for PageIndex := 0 to pgMain.PageCount - 1 do
  begin
    PageItem := TItem(pgMain.Pages[PageIndex].Tag);
    if PageItem = nil then Continue;
    FullName := PageItem.FileName;
    if PageItem.DirName <> '' then
      FullName := IncludeTrailingPathDelimiter(PageItem.DirName) +
        PageItem.FileName;
    if FullName = '' then
      FullName := pgMain.Pages[PageIndex].Caption;
    ADocuments.Add(TMNoteSearchDocument.Create(FullName,
      PageItem.syn.Text));
  end;
end;

function TfrmMNote.CanReplaceSearchFile(const AFileName: string): Boolean;
var
  I: Integer;
  EditorItem: TItem;
begin
  for I := 0 to pgMain.PageCount - 1 do
    if pgMain.Pages[I].Tag <> 0 then
    begin
      EditorItem := TItem(pgMain.Pages[I].Tag);
      if (EditorItem.syn <> nil) and EditorItem.syn.Modified and
        SameFileName(EditorItem.Nome, AFileName) then Exit(False);
    end;
  Result := True;
end;

procedure TfrmMNote.ReloadReplacedSearchFile(const AFileName: string);
var
  I: Integer;
  EditorItem: TItem;
  Caret: TPoint;
begin
  for I := 0 to pgMain.PageCount - 1 do
    if pgMain.Pages[I].Tag <> 0 then
    begin
      EditorItem := TItem(pgMain.Pages[I].Tag);
      if EditorItem.syn = nil then Continue;
      { Nome guarda só o nome do arquivo; compara o caminho completo da aba. }
      if not SameFileName(ExpandFileName(IncludeTrailingPathDelimiter(
        EditorItem.DirName) + EditorItem.FileName), ExpandFileName(AFileName)) then
        Continue;
      if EditorItem.syn.Modified then
      begin
        MessageHint('O arquivo foi alterado no disco, mas a aba tem alterações ' +
          'não salvas: ' + ExtractFileName(AFileName));
        Continue;
      end;
      Caret := EditorItem.syn.CaretXY;
      try
        EditorItem.Loadfile(AFileName);
        EditorItem.syn.ClearUndo;
        EditorItem.syn.Modified := False;
        EditorItem.syn.CaretXY := Caret;
      except
        on E: Exception do MessageHint('O arquivo foi alterado no disco. Reabra a aba: ' +
          AFileName + ' (' + E.Message + ')');
      end;
    end;
end;

procedure TfrmMNote.NavigateSearchResult(const AFileName: string;
  ALine, AColumn, ALength: Integer);
var
  PageItem: TItem;
begin
  if (AFileName <> '') and (not FocusFile(AFileName)) and
    FileExists(AFileName) then
    LoadArquivo(AFileName);
  if (pgMain.ActivePage = nil) or (pgMain.ActivePage.Tag = 0) then Exit;
  PageItem := TItem(pgMain.ActivePage.Tag);
  PageItem.syn.SetFocus;
  ActiveControl := PageItem.syn;
  PageItem.syn.CaretXY := Point(AColumn, ALine);
  PageItem.syn.BlockBegin := Point(AColumn, ALine);
  PageItem.syn.BlockEnd := Point(AColumn + ALength, ALine);
end;

function TfrmMNote.EnsureScriptConfigured(AKind: TMNoteScriptKind;
  const ALabel: string; var APath: string): Boolean;
var
  ProjectRoot, OSName: string;
  Target: TMNoteScriptTarget;
  Detected: TMNoteDetectedScripts;
begin
  APath := Trim(APath);
  if (APath <> '') and FileExists(APath) then
    Exit(True);

  if MessageDlg('Scripts',
    Format('Script de %s não configurado.' + LineEnding +
      'Deseja configurar automaticamente buscando no sistema operacional?', [ALabel]),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit(False);

  ProjectRoot := '';
  if not GetProjectSearchFolder(ProjectRoot) then
  begin
    if FSetMain <> nil then
      ProjectRoot := FSetMain.Defaultfolder;
  end;

  if not PromptScriptTarget(Self, ProjectRoot, Target) then
    Exit(False);

  Detected := AutoDetectOSScripts(ProjectRoot, Target);
  EnsureOpenSourceCompilerInstalled(Self, ProjectRoot, Target, Detected);

  if FSetMain <> nil then
  begin
    if (Trim(FSetMain.Install) = '') and (Detected.InstallScript <> '') then
      FSetMain.Install := Detected.InstallScript;
    if (Trim(FSetMain.CleanScript) = '') and (Detected.CleanScript <> '') then
      FSetMain.CleanScript := Detected.CleanScript;
    if (Trim(FSetMain.RunScript) = '') and (Detected.RunScript <> '') then
      FSetMain.RunScript := Detected.RunScript;
    if (Trim(FSetMain.DebugScript) = '') and (Detected.DebugScript <> '') then
      FSetMain.DebugScript := Detected.DebugScript;
    if (Trim(FSetMain.Compile) = '') and (Detected.CompileScript <> '') then
      FSetMain.Compile := Detected.CompileScript;
    FSetMain.SalvaContexto(False);
  end;

  case AKind of
    mskInstall: APath := Detected.InstallScript;
    mskClean: APath := Detected.CleanScript;
    mskRun: APath := Detected.RunScript;
    mskDebug: APath := Detected.DebugScript;
    mskCompile: APath := Detected.CompileScript;
  end;

  if (APath <> '') and FileExists(APath) then
  begin
    MessageHint(Format('Script de %s configurado: %s', [ALabel, APath]));
    Exit(True);
  end;

  {$IFDEF WINDOWS}
  OSName := 'Windows';
  {$ELSE}
  OSName := 'Linux';
  {$ENDIF}
  MessageDlg('Scripts',
    Format('Não foi possível localizar automaticamente um script de %s para %s.' +
      LineEnding + 'Selecione manualmente na tela de Scripts.', [ALabel, OSName]),
    mtInformation, [mbOK], 0);
  miScriptsConfigClick(Self);
  Result := False;
end;

function TfrmMNote.GetProjectSearchFolder(out AFolder: string): Boolean;
begin
  AFolder := '';
  if FProjectContext <> nil then
  begin
    if FProjectContext.IsOpen then AFolder := FProjectContext.RootPath;
    Exit(FProjectContext.IsOpen and DirectoryExists(AFolder));
  end;
  if FSetMain = nil then Exit(False);
  if Trim(FSetMain.Project) <> '' then
  begin
    if DirectoryExists(FSetMain.Project) then
      AFolder := ExpandFileName(FSetMain.Project)
    else
      AFolder := ExpandFileName(ExtractFileDir(FSetMain.Project));
  end
  else if DirectoryExists(FSetMain.Defaultfolder) then
    AFolder := ExpandFileName(FSetMain.Defaultfolder)
  else if (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
    AFolder := TItem(pgMain.ActivePage.Tag).DirName;
  Result := DirectoryExists(AFolder);
end;

function TfrmMNote.ActivateProject(const APath: string;
  APersist: Boolean): Boolean;
begin
  Result := False;
  if FProjectContext = nil then
    FProjectContext := TMNoteProjectContext.Create;
  if not FProjectContext.Open(APath) then
  begin
    MessageHint(FProjectContext.LastError);
    Exit;
  end;
  FSetMain.Project := FProjectContext.PreferredPath;
  FSetMain.Defaultfolder := FProjectContext.RootPath;
  FSetMain.AddRecentProject(FProjectContext.PreferredPath);
  if APersist then FSetMain.SalvaContexto(False);
  RefreshRecentProjectsMenu;
  RefreshProjectIntegration;
  Result := True;
end;

procedure TfrmMNote.RefreshProjectIntegration;
var
  Root, ProjectDisplayName: string;
begin
  if (FProjectContext = nil) or not FProjectContext.IsOpen then Exit;
  Root := FProjectContext.RootPath;
  ProjectDisplayName := FProjectContext.DisplayName;
  if ProjetoDB <> nil then FreeAndNil(ProjetoDB);
  if (FProjectContext.Kind = mpkLegacyDatabase) and
    FileExists(FProjectContext.ProjectFile) then
  begin
    ProjetoDB := TProjetoDB.Create(Self);
    ProjetoDB.CarregarProjeto(FProjectContext.ProjectFile,
      ProjectSQLiteLibraryPath);
  end;
  MNoteAI.SetProjectRoot(Root);
  if FSolutionExplorer <> nil then
    FSolutionExplorer.SetProject(Root, ProjectDisplayName,
      FProjectContext.ProjectFile,
      FProjectContext.Kind);
  RefreshSolutionDatabase;
  if FFilesPanel <> nil then FFilesPanel.SetProjectRoot(Root);
  if FComponentsLabPanel <> nil then FComponentsLabPanel.SetProjectRoot(Root);
  if FTerminalPanel <> nil then FTerminalPanel.SetWorkingDirectory(Root);
  if FTasksPanel <> nil then FTasksPanel.OpenProject(Root, ProjectDisplayName);
  if FTaskListPanel <> nil then
    FTaskListPanel.Scan(Root);
  if FChangesPanel <> nil then FChangesPanel.SetProjectRoot(Root);
  MNoteProjectSymbols.Clear;
  InitializeProjectSymbolIndex;
  UpdateIDEStatus;
  if FIDEShell <> nil then FIDEShell.ShowToolWindow(twkSolution);
  MessageHint('Projeto ativo: ' + ProjectDisplayName);
end;

procedure TfrmMNote.OpenProjectTaskManager(Sender: TObject);
begin
  if (FProjectContext = nil) or (not FProjectContext.IsOpen) then
  begin
    CommandProjectNew(Sender);
    if (FProjectContext = nil) or (not FProjectContext.IsOpen) then
      Exit;
  end;

  if FIDEShell <> nil then
    FIDEShell.ShowToolWindow(twkTasks);
  if FTasksPanel <> nil then
    FTasksPanel.ShowTasksTab;
end;

procedure TfrmMNote.CommandProjectNew(Sender: TObject);
var
  Wizard: TfrmNewProject;
begin
  Wizard := TfrmNewProject.Create(Self);
  try
    if DirectoryExists(FSetMain.Defaultfolder) then
      Wizard.deTarget.Text := FSetMain.Defaultfolder;
    if (Wizard.ShowModal = mrOk) and ActivateProject(Wizard.ProjectFileName, True) then
    begin
      if FTasksPanel <> nil then
      begin
        if Wizard.WizardTaskCount > 0 then
          FTasksPanel.ShowTasksTab
        else
          FTasksPanel.ShowObjectivesTab;
      end;
      if FIDEShell <> nil then
        FIDEShell.ShowToolWindow(twkTaskList);
    end;
  finally
    Wizard.Free;
  end;
end;

procedure TfrmMNote.CommandProjectOpen(Sender: TObject);
var
  Dialog: TOpenDialog;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Title := 'Abrir projeto';
    Dialog.Filter := 'Projetos MNote2/Lazarus (*.mnoteproj.json;*.lpi;*.lpr;*.db)|'+
      '*.mnoteproj.json;*.lpi;*.lpr;*.db|Todos os arquivos (*.*)|*.*';
    if DirectoryExists(FSetMain.Defaultfolder) then
      Dialog.InitialDir := FSetMain.Defaultfolder;
    if Dialog.Execute then ActivateProject(Dialog.FileName, True);
  finally
    Dialog.Free;
  end;
end;

procedure TfrmMNote.CommandProjectOpenFolder(Sender: TObject);
var
  Dialog: TSelectDirectoryDialog;
begin
  Dialog := TSelectDirectoryDialog.Create(Self);
  try
    Dialog.Title := 'Abrir pasta como projeto';
    if DirectoryExists(FSetMain.Defaultfolder) then
      Dialog.InitialDir := FSetMain.Defaultfolder;
    if Dialog.Execute then ActivateProject(Dialog.FileName, True);
  finally
    Dialog.Free;
  end;
end;

procedure TfrmMNote.CommandProjectClose(Sender: TObject);
var
  ProjectRoot, FullPath: string;
  I: Integer;
  tb: TTabSheet;
  it: TItem;
begin
  if (FProjectContext = nil) or not FProjectContext.IsOpen then Exit;
  if MessageDlg('Fechar projeto', 'Fechar o projeto ativo?', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then Exit;

  ProjectRoot := ExcludeTrailingPathDelimiter(FProjectContext.RootPath);

  // Fecha as abas abertas pertencentes ao projeto que esta sendo fechado
  if (pgMain <> nil) and (ProjectRoot <> '') then
  begin
    for I := pgMain.PageCount - 1 downto 0 do
    begin
      tb := pgMain.Pages[I];
      it := TItem(tb.Tag);
      if (it <> nil) and (not it.IsRemote) and (Trim(it.FileName) <> '') then
      begin
        FullPath := IncludeTrailingPathDelimiter(it.DirName) + it.FileName;
        if Pos(LowerCase(IncludeTrailingPathDelimiter(ProjectRoot)), LowerCase(FullPath)) = 1 then
          CloseTab(tb);
      end;
    end;
  end;

  FProjectContext.Close;
  FSetMain.Project := '';
  SyncLastFilesFromTabs;
  FSetMain.SalvaContexto(False);
  MNoteProjectSymbols.Clear;
  MNoteAI.SetProjectRoot(GetCurrentDir);
  if FSolutionExplorer <> nil then FSolutionExplorer.ClearProject;
  if FFilesPanel <> nil then FFilesPanel.SetProjectRoot('');
  if FComponentsLabPanel <> nil then FComponentsLabPanel.SetProjectRoot('');
  if FTerminalPanel <> nil then FTerminalPanel.SetWorkingDirectory('');
  if FTasksPanel <> nil then FTasksPanel.CloseProject;
  if FTaskListPanel <> nil then FTaskListPanel.Scan('');
  if FChangesPanel <> nil then FChangesPanel.SetProjectRoot('');
  if ProjetoDB <> nil then FreeAndNil(ProjetoDB);
  UpdateIDEStatus;
end;

procedure TfrmMNote.CommandProjectSave(Sender: TObject);
begin
  if (FTasksPanel = nil) or (FProjectContext = nil) or
    not FProjectContext.IsOpen then
  begin
    MessageHint('Nenhum projeto aberto.');
    Exit;
  end;
  if FTasksPanel.Service.Save then
    MessageHint('Projeto salvo.')
  else MessageHint(FTasksPanel.Service.LastError);
end;

procedure TfrmMNote.CommandProjectRefresh(Sender: TObject);
begin
  if FSolutionExplorer <> nil then FSolutionExplorer.Refresh;
  RefreshSolutionDatabase;
  if FFilesPanel <> nil then FFilesPanel.Refresh;
  if FTaskListPanel <> nil then
  begin
    if (FProjectContext <> nil) and FProjectContext.IsOpen then
      FTaskListPanel.Scan(FProjectContext.RootPath);
  end;
  MNoteProjectSymbols.Clear;
  InitializeProjectSymbolIndex;
end;

procedure TfrmMNote.ShowProjectProperties(Sender: TObject);
begin
  if (FProjectContext = nil) or not FProjectContext.IsOpen then
  begin
    MessageHint('Nenhum projeto aberto.');
    Exit;
  end;
  if FIDEShell <> nil then
  begin
    FIDEShell.ShowToolWindow(twkTasks);
    if FTasksPanel <> nil then
      FTasksPanel.ShowObjectivesTab;
  end;
end;

function TfrmMNote.ProjectSQLiteLibraryPath: string;
var
  BasePath: string;
begin
  BasePath := ExtractFileDir(Application.ExeName);
  {$IFDEF WINDOWS}
  if Pos('\src', LowerCase(BasePath)) > 0 then
    Result := ExpandFileName(BasePath + '\..\libs\sqlite\win32\sqlite3.dll')
  else Result := BasePath + '\libs\sqlite\win32\sqlite3.dll';
  {$ENDIF}
  {$IFDEF LINUX}
  Result := IncludeTrailingPathDelimiter(BasePath) +
    'libs/linux64/libsqlite3.so';
  {$ENDIF}
end;

procedure TfrmMNote.InitializeThemeMenu;
const
  ThemeNames: array[0..2] of string = ('Light', 'Dark', 'Blue');
var
  I: Integer;
begin
  FThemeMenu := TMenuItem.Create(Self);
  FThemeMenu.Caption := 'Theme';
  FThemeMenu.Name := 'i18n_theme';
  FThemeMenu.ImageIndex := MNOTE_ICON_THEME;
  MainMenu1.Items.Add(FThemeMenu);
  for I := Low(FThemeItems) to High(FThemeItems) do
  begin
    FThemeItems[I] := TMenuItem.Create(Self);
    FThemeItems[I].Caption := ThemeNames[I];
    FThemeItems[I].Name := 'i18n_' + LowerCase(ThemeNames[I]);
    FThemeItems[I].ImageIndex := MNOTE_ICON_THEME;
    FThemeItems[I].RadioItem := True;
    FThemeItems[I].GroupIndex := 42;
    FThemeItems[I].AutoCheck := False;
    FThemeItems[I].Tag := I;
    FThemeItems[I].OnClick := @ThemeMenuClick;
    FThemeMenu.Add(FThemeItems[I]);
  end;
end;

procedure TfrmMNote.ThemeMenuClick(Sender: TObject);
const
  ThemeNames: array[0..2] of string = ('Light', 'Dark', 'Blue');
var
  ThemeName: string;
begin
  ThemeName := '';
  if (Sender is TMenuItem) then
  begin
    if (TMenuItem(Sender).Tag >= Low(ThemeNames)) and (TMenuItem(Sender).Tag <= High(ThemeNames)) then
      ThemeName := ThemeNames[TMenuItem(Sender).Tag]
    else
      ThemeName := StringReplace(TMenuItem(Sender).Caption, '&', '', [rfReplaceAll]);
  end;
  ApplyTheme(ThemeName);
end;

function TfrmMNote.ThemeFilePath(const AThemeName: string): string;
var
  ThemeFile, CleanName: string;
begin
  CleanName := LowerCase(Trim(StringReplace(AThemeName, '&', '', [rfReplaceAll])));
  ThemeFile := CleanName + '.json';
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName)) +
    'themes' + PathDelim + ThemeFile;
  if FileExists(Result) then Exit;
  Result := ExpandFileName(IncludeTrailingPathDelimiter(
    ExtractFilePath(Application.ExeName)) + '..' + PathDelim + 'themes' +
    PathDelim + ThemeFile);
  if FileExists(Result) then Exit;
  Result := ExpandFileName('themes' + PathDelim + ThemeFile);
end;

procedure TfrmMNote.ApplyTheme(const AThemeName: string);
const
  ThemeNames: array[0..2] of string = ('Light', 'Dark', 'Blue');
var
  I: Integer;
  ThemeName, CleanName: string;
begin
  if FThemeService = nil then Exit;
  CleanName := Trim(StringReplace(AThemeName, '&', '', [rfReplaceAll]));
  if CleanName = '' then CleanName := 'Light';
  if not FThemeService.LoadTheme(CleanName, ThemeFilePath(CleanName)) then
    CleanName := 'Light';
  ThemeName := FThemeService.Current.Name;
  FSetMain.EditorTheme := ThemeName;
  FSetMain.SalvaContexto(False);
  for I := Low(FThemeItems) to High(FThemeItems) do
    FThemeItems[I].Checked := SameText(ThemeNames[I], ThemeName);
  ApplyThemeToAll;
end;

procedure TfrmMNote.ApplyThemeToAll;
var
  I: Integer;
  PageItem: TItem;
begin
  if FThemeService = nil then Exit;
  for I := 0 to pgMain.PageCount - 1 do
  begin
    PageItem := TItem(pgMain.Pages[I].Tag);
    if (PageItem = nil) or (PageItem.syn = nil) then Continue;
    TMNoteThemeApplier.Apply(PageItem.syn, FThemeService.Current);
    if FSetMain.Font <> nil then
    begin
      PageItem.syn.Font.Name := FSetMain.Font.Name;
      PageItem.syn.Font.Size := FSetMain.Font.Size;
      PageItem.syn.Font.Style := FSetMain.Font.Style;
    end;
    PageItem.syn.Font.Color := TColor(FThemeService.Current.EditorForeground);
    if FSetMain.EditorTabWidth > 0 then
      PageItem.syn.TabWidth := FSetMain.EditorTabWidth;
    if FSetMain.EditorShowSpaces then
      PageItem.syn.VisibleSpecialChars :=
        [vscSpace, vscTabAtFirst, vscTabAtLast]
    else
      PageItem.syn.VisibleSpecialChars := [];
    if PageItem.syn.Gutter.LineNumberPart <> nil then
      PageItem.syn.Gutter.LineNumberPart.Visible :=
        FSetMain.EditorShowLineNumbers;
    PageItem.syn.Invalidate;
  end;
end;

procedure TfrmMNote.FormCreate(Sender: TObject);
var
   plataforma: string;
   biblioteca : string;
   basePath : string;
   ProjectRoot, ProjectName: string;
   ChatMemoryTab: TTabSheet;
   ChatLogTab: TTabSheet;
   mnMultiArmItem: TMenuItem;
begin
  LimpaEventosLog;
  RegistraEventosLog('========================================');
  RegistraEventosLog('=== INICIANDO MNOTE2 ===');
  {$IFDEF MSWINDOWS}
    plataforma := 'Windows ';
  {$ENDIF}
  {$IFDEF LINUX}
    plataforma := 'Linux ';
  {$ENDIF}

  {$IFDEF CPU64}
    plataforma := plataforma + '64 bits';
  {$ELSE}
    plataforma := plataforma + '32 bits';
  {$ENDIF}

  frmSplash := TfrmSplash.Create(self);
  frmSplash.lbversao.Caption := MNOTE_APP_VERSION + ' - ' + plataforma;
  frmSplash.ShowAnimated;

  frmSplash.UpdateStatus('Carregando preferências e projeto...', 28);

  if (FSetMain = nil) then
    FsetMain := TsetMain.Create();

  FProjectContext := TMNoteProjectContext.Create;
  if (Trim(FSetMain.Project) <> '') and
    (not FProjectContext.Open(FSetMain.Project)) then
    FProjectContext.Close;
  if FProjectContext.IsOpen then
    FSetMain.AddRecentProject(FProjectContext.PreferredPath);

  FThemeService := TMNoteEditorThemeService.Create;
  InitializeCommands;
  FPythonService := TMNotePythonService.Create(Self);

  frmSplash.UpdateStatus('Montando o ambiente de desenvolvimento...', 46);

  Panel4.Align := alClient;
  pnChatGPT.Visible := False;
  pnResult.Visible := False;
  Splitter1.Visible := False;
  Splitter2.Visible := False;
  Splitter3.Visible := False;
  if tsDialog <> nil then
  begin
    FDialogHtml := TIpHtmlPanel.Create(Self);
    FDialogHtml.Parent := tsDialog;
    FDialogHtml.Align := alClient;
    FDialogHtml.DefaultFontSize := 10;
    if meDialog <> nil then meDialog.Visible := False;
  end;
  InitializeQuestionsUI;
  FIDEShell := TMNoteIDEShell.Create(Self);
  FIDEShell.Initialize(Panel4, pnclient, pgMain, pnChatGPT2, pnInspector,
    lstFind, meResult, MainMenu1);
  FSolutionExplorer := TMNoteSolutionExplorerPanel.Create(Self);
  FSolutionExplorer.OnOpenFile := @OpenInventoryFile;
  FSolutionExplorer.OnOpenDatabaseDiagram := @OpenSolutionDiagram;
  FSolutionExplorer.OnNewProject := @CommandProjectNew;
  FSolutionExplorer.OnOpenProject := @CommandProjectOpen;
  FSolutionExplorer.OnOpenFolder := @CommandProjectOpenFolder;
  FSolutionExplorer.OnProjectProperties := @ShowProjectProperties;
  FSolutionExplorer.Initialize(FIDEShell.SolutionPage);
  FOutputPanel := TMNoteOutputPanel.Create(Self);
  FOutputPanel.Initialize(FIDEShell.OutputPage, meResult);
  RefreshLogOutput;
  FProblemsPanel := TMNoteProblemsPanel.Create(Self);
  FProblemsPanel.OnNavigate := @NavigateSearchResult;
  FProblemsPanel.Initialize(FIDEShell.ProblemsPage, FIDEShell.ProblemsList);
  if (mndebug <> nil) and (mndebug.Parent <> nil) then
  begin
    mnMultiArmItem := TMenuItem.Create(Self);
    mnMultiArmItem.Caption := 'MultiArm...';
    mnMultiArmItem.OnClick := @mnMultiArmClick;
    mndebug.Parent.Add(mnMultiArmItem);
    mnMultiArmItem := TMenuItem.Create(Self);
    mnMultiArmItem.Caption := MNoteTr('multiarm_open_app') + '...';
    mnMultiArmItem.OnClick := @OnOpenMultiArm;
    mndebug.Parent.Add(mnMultiArmItem);
  end;
  FBuildService := TMNoteBuildService.Create;
  FBuildService.OnOutput := @BuildOutput;
  FBuildService.OnCompleted := @BuildCompleted;
  FConsoleRunner := TMNoteConsoleRunner.Create;
  FConsoleRunner.OnFinished := @ConsoleFinished;
  FNeuralApiBootstrap := TMNoteNeuralApiBootstrap.Create;
  FNeuralApiBootstrap.OnCompleted := @NeuralApiBootstrapCompleted;
  FAIMonitorPanel := TMNoteAIMonitorPanel.Create(Self);
  FAIMonitorPanel.Initialize(FIDEShell.MonitorPage, MNoteAI);
  FDBDictionaryPanel := TMNoteDBDictionaryPanel.Create(Self);
  FDBDictionaryPanel.OnGenerateRequested := @GenerateDataDictionary;
  FDBDictionaryPanel.OnUseAIRequested := @AskDatabaseAI;
  FDBDictionaryPanel.OnGenerateSQLRequested := @GenerateDatabaseSQL;
  FDBDictionaryPanel.Initialize(FIDEShell.DatabasePage);
  MNoteAI.OnStateChanged := @AIStateChanged;
  MNoteAI.OnCompleted := @AICompleted;
  MNoteAI.OnSessionChanged := @AISessionChanged;
  MNoteAI.OnActionConfirm := @ConfirmAIAction;
  MNoteAI.OnIDECommand := @AIIDECommand;
  FAIStopButton := TButton.Create(Self);
  FAIStopButton.Parent := Panel3;
  FAIStopButton.Align := alRight;
  FAIStopButton.Width := 78;
  FAIStopButton.Caption := 'Parar';
  FAIStopButton.Hint := 'Interrompe o que a IA está fazendo (Pause)';
  FAIStopButton.ShowHint := True;
  FAIStopButton.Enabled := False;
  FAIStopButton.OnClick := @CommandAIStop;
  FAIImageButton := TButton.Create(Self);
  FAIImageButton.Parent := Panel3;
  FAIImageButton.Align := alRight;
  FAIImageButton.Width := 70;
  FAIImageButton.Caption := 'Imagem';
  FAIImageButton.Hint := 'Anexa uma imagem (arquivo ou área de transferência) à próxima pergunta';
  FAIImageButton.ShowHint := True;
  FAIImageButton.OnClick := @CommandAIAttachImage;
  if FSetMain <> nil then
  begin
    MNoteAIDBSetDefaultLibrary('postgresql', FSetMain.DLLPostPath);
    MNoteAIDBSetDefaultLibrary('mysql', FSetMain.DLLMyPath);
    MNoteAIDBSetDefaultLibrary('mssql', FSetMain.DLLMSSQLPath);
    MNoteAIDBSetDefaultLibrary('oracle', FSetMain.DLLOraclePath);
  end;
  ChatMemoryTab := TTabSheet.Create(PageControl1);
  ChatMemoryTab.PageControl := PageControl1;
  ChatMemoryTab.Caption := 'Mapa de Memória';
  FChatMemoryMapPanel := TMNoteMemoryMapPanel.Create(Self);
  FChatMemoryMapPanel.Parent := ChatMemoryTab;
  FChatMemoryMapPanel.SetMemoryMap(MNoteAI.SessionMemory);
  ChatLogTab := TTabSheet.Create(PageControl1);
  ChatLogTab.PageControl := PageControl1;
  ChatLogTab.Caption := 'Log';
  FChatLogPanel := TMNoteAILogPanel.Create(Self);
  FChatLogPanel.Parent := ChatLogTab;
  AITraceLog(atlInfo, 'main.FormCreate', 'Log iniciado',
    'Aba Log da IA criada; registrando o pipeline de IA desta sessão.');
  FCommandPalette := TMNoteCommandPalette.Create(Self);
  FCommandPalette.OnCollectFiles := @CollectPaletteFiles;
  FCommandPalette.OnOpenFile := @OpenPaletteFile;
  FCommandPalette.OnClose := @PaletteClosed;
  FCommandPalette.Initialize(Panel1, MainMenu1, FCommandRegistry);
  FLanguageToolbar := TMNoteLanguageToolbar.Create(Self);
  FLanguageToolbar.Initialize(Panel1, FCommandRegistry);
  AttachTopBarHideMenu;
  BuildLanguageMenu;
  RefreshPropertiesInspector;
  FSearchPanel := TMNoteSearchPanel.Create(Self);
  FSearchPanel.OnCollectDocuments := @CollectSearchDocuments;
  FSearchPanel.OnCanReplaceFile := @CanReplaceSearchFile;
  FSearchPanel.OnFileReplaced := @ReloadReplacedSearchFile;
  FSearchPanel.OnNavigate := @NavigateSearchResult;
  FSearchPanel.OnGetProjectFolder := @GetProjectSearchFolder;
  FSearchPanel.Initialize(Panel4, MainMenu1, FIDEShell.SearchResultsList);
  mnPesqItem.ShortCut := 0;
  mnPesqItem.ShortCutKey2 := 0;
  mnReplaceItem.ShortCut := 0;
  ProjectRoot := '';
  if FProjectContext.IsOpen then ProjectRoot := FProjectContext.RootPath;
  if ProjectRoot <> '' then MNoteAI.SetProjectRoot(ProjectRoot)
  else MNoteAI.SetProjectRoot(GetCurrentDir);
  FFilesPanel := TMNoteFilesPanel.Create(Self);
  FFilesPanel.OnOpenFile := @OpenInventoryFile;
  FFilesPanel.Initialize(FIDEShell.FilesPage, ProjectRoot,
    FSetMain.UseAIDiskScanner);
  FComponentsLabPanel := TMNoteComponentsLabPanel.Create(Self);
  FComponentsLabPanel.Initialize(FIDEShell.ComponentsLabPage, ProjectRoot,
    FSetMain.ToolsOuvir or FSetMain.ToolsFalar);
  FTerminalPanel := TMNoteTerminalPanel.Create(Self);
  FTerminalPanel.Initialize(FIDEShell.TerminalPage, ProjectRoot);
  if FProjectContext.IsOpen then ProjectName := FProjectContext.DisplayName
  else ProjectName := '';
  FTasksPanel := TMNoteTasksPanel.Create(Self);
  FTasksPanel.Initialize(FIDEShell.TasksPage, ProjectRoot, ProjectName);
  FTasksPanel.OnPlanRequested := @ProjectPlanRequested;
  FTasksPanel.OnOpenFile := @OpenTaskFile;
  FTasksPanel.OnFileWritten := @TaskFileWritten;
  FTasksPanel.OnOpenCommit := @OpenTaskCommit;
  FTasksPanel.OnExecuteTaskAI := @ProjectTaskExecuteAI;
  FTasksPanel.OnOrchestratorAction := @ProjectOrchestratorAction;
  FTasksPanel.OnNeedProject := @CommandProjectNew;
  FTaskListPanel := TMNoteTaskListPanel.Create(Self);
  FTaskListPanel.OnNavigate := @NavigateSearchResult;
  FTaskListPanel.OnTaskCreated := @ProjectTaskCreated;
  FTaskListPanel.OnOpenTaskManager := @OpenProjectTaskManager;
  FTaskListPanel.Initialize(FIDEShell.TaskList, FTasksPanel.Service);
  FTaskListPanel.Scan(ProjectRoot);
  FChangesPanel := TMNoteChangesPanel.Create(Self);
  FChangesPanel.Initialize(FIDEShell.ChangesPage, ProjectRoot);
  FChangesPanel.OnApplied := @ChangesApplied;
  frmSplash.UpdateStatus('Restaurando painéis e ferramentas...', 72);
  if FProjectContext.IsOpen then
    FSolutionExplorer.SetProject(ProjectRoot, ProjectName,
      FProjectContext.ProjectFile, FProjectContext.Kind)
  else FSolutionExplorer.ClearProject;
  InitializeProjectSymbolIndex;
  InitializeThemeMenu;
  ApplyTheme(FSetMain.EditorTheme);
  FIDEShell.ApplyLayout(FSetMain.IDELeftWidth, FSetMain.IDERightWidth,
    FSetMain.IDEBottomHeight, FSetMain.IDELeftVisible,
    FSetMain.IDERightVisible, FSetMain.IDEBottomVisible,
    FSetMain.IDELeftTab, FSetMain.IDERightTab, FSetMain.IDEBottomTab);

  InstallSSHMenu;
  InstallSerialAnalyzerMenu;

  basePath := ExtractFileDir(Application.ExeName);
  {$IFDEF WINDOWS}
  if (Pos('\src', basePath) > 0) then
    biblioteca := basePath + '\..\libs\sqlite\win32\sqlite3.dll'
  else
    biblioteca := basePath + '\libs\sqlite\win32\sqlite3.dll';
  {$ENDIF}

  {$IFDEF LINUX}
  biblioteca := basePath + 'libs/linux64/libsqlite3.so';
  {$ENDIF}

  if (FSetMain.Project <> '') and
    SameText(ExtractFileExt(FSetMain.Project), '.db') then
  begin
     ProjetoDB := TProjetoDB.create(self);
     ProjetoDB.CarregarProjeto(FSetMain.Project,biblioteca);
     try
       RestaurarWorkspaceState;
     except
       // Silencia erros para nao interromper a carga inicial da IDE
     end;
  end;

  if(frmHint= nil) then
    frmHint := TfrmHint.create(self);

  frmSplash.UpdateStatus('Aplicando configurações do usuário...', 88);
  CarregaContexto();

  if(frmIA=nil) then
    frmIA := TfrmIA.create(self);

  {$ifdef Darwin}
  {$else}
  {$endif}

  CarregarOld();
  CarregarParametros();
  FInstanceFiles := TStringList.Create;
  FInstanceTimer := TTimer.Create(Self);
  FInstanceTimer.Interval := 300;
  FInstanceTimer.OnTimer := @InstanceTimer;
  MNoteStartReceiving;
  ApplyThemeToAll;
  MNoteBuildProfessionalIcons(ImageList1);
  FIDEShell.ApplyIcons(ImageList1);
  if FSolutionExplorer <> nil then FSolutionExplorer.ApplyIcons(ImageList1);
  if (MenuItem10 <> nil) and (MainMenu1 <> nil) and (MainMenu1.Items <> nil) then
  begin
    MainMenu1.Items.Remove(MenuItem10);
    MainMenu1.Items.Add(MenuItem10);
  end;
  if popFechar <> nil then popFechar.Images := ImageList1;
  if popSysEdit <> nil then popSysEdit.Images := ImageList1;
  if PopupMenu1 <> nil then PopupMenu1.Images := ImageList1;
  if popFind <> nil then popFind.Images := ImageList1;
  if pmResult <> nil then pmResult.Images := ImageList1;
  if pmchatgpt <> nil then pmchatgpt.Images := ImageList1;
  MNoteApplyMenuIcons(MainMenu1);
  MNoteApplyMenuIcons(popFechar);
  MNoteApplyMenuIcons(popSysEdit);
  MNoteApplyMenuIcons(PopupMenu1);
  MNoteApplyMenuIcons(popFind);
  MNoteApplyMenuIcons(pmResult);
  MNoteApplyMenuIcons(pmchatgpt);
  MNoteApplyVisualIdentity(Self);

  frmSplash.UpdateStatus('Finalizando a inicialização...', 96);
  (*
  try
    RegistraEventosLog('Startup: Instanciando frmRegistrar e executando Identifica...');
    frmRegistrar := TfrmRegistrar.Create(self);
    frmRegistrar.Identifica();
  except
    on E: Exception do
      RegistraEventosLog('Startup [AVISO]: Excecao no registro/SSL isolada com sucesso: ' + E.Message);
  end;
  *)
  RegistraEventosLog('Startup [OK]: Inicializacao da IDE concluida com sucesso (' + plataforma + ')');

end;

procedure TfrmMNote.CarregaContexto();
begin
  FSetMain.CarregaContexto();
  Left:= FsetMain.posx;
  top:= FSetMain.posy;
  Width:=   FSetMain.width;
  Height:= FSetMain.Height;
  if FSetMain.stay then
  begin
    FormStyle:= fsStayOnTop;
    mnStay.Caption:='Normal';
    mnOnTopW.Caption:='Normal';
  end
  else
  begin
    FormStyle:= fsNormal;
    mnStay.Caption:='On Top';
    mnOnTopW.Caption:='On Top';
  end;
  // Legacy FIXAR must not restore a fixed/borderless IDE on startup.
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu, biMinimize, biMaximize];
  FSetMain.fixar := False;
  mnFixar.Caption := 'Fix';
  mnFixW.Caption := 'Fix';
end;

procedure TfrmMNote.AssociarExtensao(item: Titem);
var
   arquivo: string;
   ext : string;
begin
   ext := ExtractFileExt(item.FileName);
   arquivo := Application.ExeName;

   if not (ext = '') then
   begin
        ext := copy(ext,2,Length(ext));
        {$ifdef WINDOWS}
        if IsAdministrator then
        begin
          if not VerificaRegExt(ext) then
          begin
             if ShowConfirm('Associa extensão '+ext + ' a aplicação!') then
             begin
                  if  RegistrarExtensao(  ExtractFileExt(application.ExeName), 'Aplicativo de edição de texto', ExtractFileName(application.ExeName), Application.ExeName) then
                  begin
                  end
                  else
                  begin
                  end;
             end;
          end;
        end
        else
        begin
        end;
        {$endif}
   end;
end;

procedure TfrmMNote.mnStayClick(Sender: TObject);
begin
  if FormStyle = fsNormal then
  begin
    FormStyle:= fsStayOnTop;
    Fsetmain.stay := true;
    mnStay.Caption:='Normal';
    mnOnTopW.Caption:='Normal';
  end
  else
  begin
    FormStyle:=fsNormal;
    Fsetmain.stay := false;
    mnStay.Caption:='On Top';
    mnOnTopW.Caption:='On Top';
  end;
  refresh;
  Fsetmain.SalvaContexto(false);
end;

function TfrmMNote.Mudou(): boolean;
var
   a : integer;
   resultado : boolean;
   syn : TSynEdit;
   item : TItem;
   tb :TTabSheet;
begin
   resultado := true;
   for a := 0 to pgMain.PageCount-1 do
   begin
      tb := pgMain.Pages[a];
      item := TItem(tb.tag);
      syn := item.syn;
      resultado :=  resultado and  item.Salvo;
   end;
   result := resultado;
end;

function TfrmMNote.PerguntaSalvar(): boolean;
var
   reply, BOXStyle : integer;
   resultado : boolean;
begin
   resultado := false;
   BoxStyle := MB_ICONQuestion + MB_YESNO;
   Reply := Application.MessageBox('Do you want to save the files?', 'Confirm', BOXStyle);
   if Reply = IDYES then
     resultado := true;
   result := resultado;
end;

procedure TfrmMNote.SalvarTudo();
var
   tb : TTabSheet;
   syn : TSynEdit;
   item : TItem;
   a : integer;
begin
   for a := 0 to pgMain.PageCount-1 do
   begin
      tb := pgMain.Pages[a];
      item := TItem(tb.tag);
      syn := item.syn;
      if not(item.Salvo) then
        SalvarTab(tb);
   end;
end;

procedure TfrmMNote.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  try
    SalvarWorkspaceState;
  except
    // Silencia erros no fechamento para garantir encerramento limpo
  end;

  SyncLastFilesFromTabs;
  if FSetMain <> nil then
    FSetMain.SalvaContexto(False);

  if not Mudou() then
  begin
    if PerguntaSalvar() then
      SalvarTudo();
  end;
  CloseAction:= caFree;
end;

procedure TfrmMNote.FindDialog1Find(Sender: TObject);
begin
  if FSearchPanel <> nil then
    FSearchPanel.ShowFind;
end;

procedure TfrmMNote.AplicarEstilo(SynEdit: TSynEdit; StartLine, EndLine: Integer);
var
  i: Integer;
  TempAttr: TSynHighlighterAttributes;
begin
  TempAttr := TSynHighlighterAttributes.Create('TempHighlight', '');
  try
    TempAttr.Background := clBlack;
    TempAttr.Foreground := clWhite;
    TempAttr.Style := [];
    for i := StartLine to EndLine do
    begin
      // exemplo conceitual
    end;
  finally
    TempAttr.Free;
  end;
end;

procedure TfrmMNote.AnalisarSynEdit(SynEdit: TSynEdit);
var
  StartPos, EndPos: Integer;
  InCodeBlock: Boolean;
  i: Integer;
  Line: string;
begin
  InCodeBlock := False;
  StartPos := -1;
  EndPos := -1;

  for i := 0 to SynEdit.Lines.Count - 1 do
  begin
    Line := SynEdit.Lines[i];

    if Pos('```', Line) > 0 then
    begin
      if not InCodeBlock then
      begin
        StartPos := i;
        InCodeBlock := True;
      end
      else
      begin
        EndPos := i;
        InCodeBlock := False;
        AplicarEstilo(SynEdit, StartPos, EndPos);
        StartPos := -1;
        EndPos := -1;
      end;
    end;
  end;
end;

procedure TfrmMNote.edChatKeyPress(Sender: TObject; var Key: char);
begin
  if Key = #13 then
  begin
    Key := #0;
    FazPergunta;
  end;
end;

procedure TfrmMNote.btIAClick(Sender: TObject);
var
   tb : TTabSheet;
   syn : TSynEdit;
   item : TItem;
begin
  //pnChatGPT.Visible:= not pnChatGPT.Visible;
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;

  edChat.clear;
  edChat.Lines.Append('Analise esse fonte e comente sobre ele, apresentando um resumo tecnico bem elaborado:');
  edChat.Lines.Append(syn.Lines.text);
  FazPergunta;
end;

procedure TfrmMNote.btHideChange(Sender: TObject);
begin
  //pnChatGPT.Visible:= false;
end;

procedure TfrmMNote.btIA2Click(Sender: TObject);
begin
    frmIA.show;
end;

procedure TfrmMNote.btNovoClick(Sender: TObject);
begin
  NovoItem();
end;

procedure TfrmMNote.FormDestroy(Sender: TObject);
var
  info       : string;
  syn        : TSynEdit;
  tb         : TTabSheet;
  item       : TItem;
  a          : Integer;
  LeftWidth, RightWidth, BottomHeight: Integer;
  LeftTab, RightTab, BottomTab: Integer;
  LeftVisible, RightVisible, BottomVisible: Boolean;
  ProjectRoot, CacheFile: string;
begin
  MNoteStopReceiving;
  if FInstanceTimer <> nil then FInstanceTimer.Enabled := False;
  FreeAndNil(FInstanceFiles);
  if FNeuralApiBootstrap <> nil then
  begin
    FNeuralApiBootstrap.OnCompleted := nil;
    FreeAndNil(FNeuralApiBootstrap);
  end;
  if FThinkTimer <> nil then FThinkTimer.Enabled := False;
  FThinkActive := False;
  FreeAndNil(FThinkSteps);
  MNoteAI.OnCompleted := nil;
  MNoteAI.OnStateChanged := nil;
  MNoteAI.OnSessionChanged := nil;
  MNoteAI.Cancel;
  if frmToolsOuvir <> nil then frmToolsOuvir.OnCommand := nil;
  Fsetmain.posx   := Left;
  Fsetmain.posy   := Top;
  Fsetmain.Width  := Width;
  Fsetmain.Height := Height;

  if (frmFolders <> nil) then
    FreeAndNil(frmFolders);

  SyncLastFilesFromTabs;

  FIDEShell.CaptureLayout(LeftWidth, RightWidth, BottomHeight,
    LeftVisible, RightVisible, BottomVisible, LeftTab, RightTab, BottomTab);
  FSetMain.IDELeftWidth := LeftWidth;
  FSetMain.IDERightWidth := RightWidth;
  FSetMain.IDEBottomHeight := BottomHeight;
  FSetMain.IDELeftVisible := LeftVisible;
  FSetMain.IDERightVisible := RightVisible;
  FSetMain.IDEBottomVisible := BottomVisible;
  FSetMain.IDELeftTab := LeftTab;
  FSetMain.IDERightTab := RightTab;
  FSetMain.IDEBottomTab := BottomTab;

  Fsetmain.SalvaContexto(False);

  if GetProjectSearchFolder(ProjectRoot) then
  begin
    CacheFile := IncludeTrailingPathDelimiter(ProjectRoot) + '.mnote' +
      PathDelim + 'symbols.cache';
    MNoteProjectSymbols.SaveCache(CacheFile);
  end;

  FreeAndNil(FPythonService);
  FreeAndNil(FChatMemoryMapPanel);
  FreeAndNil(FChatLogPanel);
  FreeAndNil(FLanguageToolbar);
  FreeAndNil(FTasksPanel);
  FreeAndNil(FChangesPanel);
  FreeAndNil(FTaskListPanel);
  FreeAndNil(FDBDictionaryPanel);
  if FBuildService <> nil then
  begin
    FBuildService.OnOutput := nil;
    FBuildService.OnCompleted := nil;
    FreeAndNil(FBuildService);
  end;
  FreeAndNil(FConsoleRunner);
  FreeAndNil(FTerminalPanel);
  FreeAndNil(FFilesPanel);
  FreeAndNil(FComponentsLabPanel);
  FreeAndNil(FSolutionExplorer);
  FreeAndNil(FProjectContext);
  FreeAndNil(FRecentProjectPaths);
  FreeAndNil(FQuestionsTreePanel);
  FreeAndNil(FProblemsPanel);
  FreeAndNil(FOutputPanel);
  FreeAndNil(FAIMonitorPanel);

  if Fsetmain <> nil then
    FreeAndNil(Fsetmain);

  FreeAndNil(FSearchPanel);
  FreeAndNil(FCommandPalette);
  FreeAndNil(FCommandRegistry);
  FreeAndNil(FThemeService);

end;

procedure TfrmMNote.FormShow(Sender: TObject);
begin
  if (frmSplash <> nil) then
  begin
    frmSplash.CloseAnimated;
    frmSplash.Free;
    frmSplash := nil;
  end;
  if (not FNeuralApiCheckStarted) and (FNeuralApiBootstrap <> nil) then
  begin
    FNeuralApiCheckStarted := True;
    FNeuralApiBootstrap.Start;
  end;
  if(Fsetmain.ToolsOuvir) then
  begin
    if(frmToolsOuvir= nil) then
      frmToolsOuvir := TfrmToolsOuvir.create(self);
    frmToolsOuvir.WakeWord := FSetMain.VoiceWakeWord;
    frmToolsOuvir.OnCommand := @VoiceCommandReceived;
    frmToolsOuvir.Conectar();
  end;

  if frmmquery2 = nil then
    frmmquery2 := Tfrmmquery2.Create(self);

  if (frmFolders = nil) then
  begin
    frmFolders := TfrmFolders.Create(self);
    frmFolders.flagMudanca:= true;
  end;
end;

procedure TfrmMNote.NeuralApiBootstrapCompleted(Sender: TObject;
  AStatus: TMNoteNeuralApiStatus; const AInstallerFile, AError: string);
var
  PromptText: string;
begin
  case AStatus of
    nasInstalled: Exit;
    nasUnavailable, nasError:
      begin
        if Trim(AError) <> '' then
          MessageHint('neural-api: ' + AError);
        Exit;
      end;
    nasDownloaded:
      PromptText := 'O instalador mais recente do neural-api foi baixado e ' +
        'validado.' + LineEnding + LineEnding + 'Deseja instalá-lo agora?';
    nasInstallerReady:
      PromptText := 'A pasta neural-api ainda não existe, mas já há um ' +
        'instalador validado.' + LineEnding + LineEnding +
        'Deseja instalá-lo agora?';
  end;
  if (AInstallerFile <> '') and
    (MessageDlg('neural-api', PromptText, mtConfirmation,
      [mbYes, mbNo], 0) = mrYes) and not OpenDocument(AInstallerFile) then
    MessageHint('Não foi possível abrir o instalador: ' + AInstallerFile);
end;

procedure TfrmMNote.lstFindChangeBounds(Sender: TObject);
begin
end;

procedure TfrmMNote.lstFindClick(Sender: TObject);
begin
  if (FSearchPanel <> nil) and (lstFind.ItemIndex >= 0) then
    FSearchPanel.NavigateResult(lstFind.ItemIndex);
end;

procedure TfrmMNote.lstFindContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
begin
end;

procedure TfrmMNote.lstFindDblClick(Sender: TObject);
begin
end;

procedure TfrmMNote.lstFindSelectionChange(Sender: TObject; User: boolean);
begin
end;

procedure TfrmMNote.meChatHistChange(Sender: TObject);
begin
end;

procedure TfrmMNote.meChatHistClick(Sender: TObject);
begin
end;

procedure TfrmMNote.MenuItem10Click(Sender: TObject);
var
   plataforma : string;
begin
   {$IFDEF MSWINDOWS}
    plataforma := 'Windows ';
  {$ENDIF}
  {$IFDEF LINUX}
    plataforma := 'Linux ';
  {$ENDIF}

  {$IFDEF CPU64}
    plataforma := plataforma + '64 bits';
  {$ELSE}
    plataforma := plataforma + '32 bits';
  {$ENDIF}
  frmSobre := TfrmSobre(ShowOrFocusModelessForm(TfrmSobre));
  frmSobre.lbversao.Caption := MNOTE_APP_VERSION + ' - ' + plataforma;
end;

procedure TfrmMNote.MenuItem12Click(Sender: TObject);
begin
end;

procedure TfrmMNote.MenuItem14Click(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.CutToClipboard;
end;

procedure TfrmMNote.MenuItem18Click(Sender: TObject);
begin
  meChatHist.Text := '';
  meDialog.text:= '';
  meCodes.text := '';
end;

procedure TfrmMNote.MenuItem19Click(Sender: TObject);
begin
  meCodes.SelectAll;
  meCodes.CopyToClipboard;

end;

procedure TfrmMNote.MenuItem20Click(Sender: TObject);
begin
  NewContext();
end;

procedure TfrmMNote.MenuItem23Click(Sender: TObject);
begin
  CommandProjectNew(Sender);
end;

procedure TfrmMNote.MenuItem24Click(Sender: TObject);
begin
  CommandProjectOpen(Sender);
end;

procedure TfrmMNote.MenuItem25Click(Sender: TObject);
begin
  CommandProjectClose(Sender);
end;

procedure TfrmMNote.MenuItem26Click(Sender: TObject);
begin
  CommandProjectSave(Sender);
end;

procedure TfrmMNote.RefreshRecentProjectsMenu;
var
  I: Integer;
  Item: TMenuItem;
  ProjectPath: string;
begin
  if miRecentProjects = nil then Exit;

  if FRecentProjectPaths = nil then
    FRecentProjectPaths := TStringList.Create;

  miRecentProjects.Clear;
  FRecentProjectPaths.Clear;

  if FSetMain <> nil then
    FSetMain.GetRecentProjects(FRecentProjectPaths);

  if FRecentProjectPaths.Count = 0 then
  begin
    Item := TMenuItem.Create(Self);
    Item.Caption := MNoteTr('recent_projects_empty');
    Item.Enabled := False;
    miRecentProjects.Add(Item);
    Exit;
  end;

  for I := 0 to FRecentProjectPaths.Count - 1 do
  begin
    ProjectPath := FRecentProjectPaths[I];
    Item := TMenuItem.Create(Self);
    Item.Caption := Format('&%d %s', [I + 1, ProjectPath]);
    Item.Hint := ProjectPath;
    Item.Tag := I;
    Item.OnClick := @RecentProjectMenuClick;
    miRecentProjects.Add(Item);
  end;

  Item := TMenuItem.Create(Self);
  Item.Caption := '-';
  miRecentProjects.Add(Item);

  Item := TMenuItem.Create(Self);
  Item.Caption := MNoteTr('clear_recent_projects');
  Item.OnClick := @ClearRecentProjectsMenuClick;
  miRecentProjects.Add(Item);
end;

procedure TfrmMNote.RecentProjectMenuClick(Sender: TObject);
var
  Idx: Integer;
  TargetPath: string;
begin
  if not (Sender is TMenuItem) then Exit;
  if FRecentProjectPaths = nil then Exit;
  Idx := TMenuItem(Sender).Tag;
  if (Idx < 0) or (Idx >= FRecentProjectPaths.Count) then Exit;
  TargetPath := FRecentProjectPaths[Idx];
  ActivateProject(TargetPath, True);
end;

procedure TfrmMNote.ClearRecentProjectsMenuClick(Sender: TObject);
begin
  if FSetMain <> nil then
  begin
    FSetMain.ClearRecentProjects;
    FSetMain.SalvaContexto(False);
  end;
  RefreshRecentProjectsMenu;
end;

procedure TfrmMNote.InitializeQuestionsUI;
begin
  if tsQuestion = nil then Exit;
  if mequestion <> nil then mequestion.Visible := False;
  if FQuestionsTreePanel = nil then
    FQuestionsTreePanel := TMNoteQuestionsTreePanel.Create(Self);
  FQuestionsTreePanel.OnUseQuestion := @QuestionsTreeUse;
  FQuestionsTreePanel.OnResendQuestion := @QuestionsTreeResend;
  FQuestionsTreePanel.Initialize(tsQuestion);
end;

procedure TfrmMNote.AddQuestionToHistory(const AQuestion: string);
var
  ActiveFile: string;
begin
  ActiveFile := '';
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
    ActiveFile := TItem(pgMain.ActivePage.Tag).FileName;
  if FQuestionsTreePanel <> nil then
  begin
    FQuestionsTreePanel.AddQuestion(AQuestion, ActiveFile);
    if mequestion <> nil then
      FQuestionsTreePanel.GetFlatQuestions(mequestion.Lines);
  end
  else if mequestion <> nil then
    mequestion.Lines.Add(AQuestion);
end;

procedure TfrmMNote.QuestionsTreeUse(Sender: TObject; const AQuestion: string);
begin
  edChat.Text := AQuestion;
  if edChat.CanFocus then edChat.SetFocus;
end;

procedure TfrmMNote.QuestionsTreeResend(Sender: TObject; const AQuestion: string);
begin
  edChat.Text := AQuestion;
  QuestionChat;
end;

procedure TfrmMNote.miIAThisSourceClick(Sender: TObject);
begin
  AnalisaFonte();
end;

procedure TfrmMNote.MenuItem7Click(Sender: TObject);
begin
end;

procedure TfrmMNote.miChatGPTClick(Sender: TObject);
begin
  frmIA.show;
end;

procedure TfrmMNote.micopyClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.CopyToClipboard;
end;

procedure TfrmMNote.miIMGJSONClick(Sender: TObject);
begin
  if (frmmainJSON = nil) then
    frmmainJSON := TfrmmainJSON.create(self);
  frmmainJSON.show;
end;

procedure TfrmMNote.miPasteClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.PasteFromClipboard;
end;

procedure TfrmMNote.miporradaClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(Tfrmporradawebapi);
end;

procedure TfrmMNote.miRedoClick(Sender: TObject);
var
  item : TItem;
  syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.Redo;
end;

procedure TfrmMNote.miSelectAllClick(Sender: TObject);
begin
end;

procedure TfrmMNote.miSelectBlockClick(Sender: TObject);
begin
end;

procedure TfrmMNote.miSelectCmdClick(Sender: TObject);
begin
end;

procedure TfrmMNote.mncleanClick(Sender: TObject);
var
     Output : string;
     filename : string;
begin
     mnSalvarClick(self);
     filename := FSetMain.CleanScript;
     if not EnsureScriptConfigured(mskClean, 'Limpeza (Clean)', filename) then
     begin
       pnResult.Visible := false;
       Exit;
     end;

     if(Callprg(filename, '', Output)=true) then
     begin
          MessageHint('Clean script '+ filename);
          meResult.Lines.Text:= Output;
          pnResult.Visible:= true;
     end
     else
     begin
          MessageHint('fail clean script '+ filename);
          pnResult.Visible:= false;
     end;
end;

procedure TfrmMNote.mnCompileClick(Sender: TObject);
begin
  CommandProjectBuild(Sender);
end;

procedure TfrmMNote.OnPythonDebugLocation(Sender: TObject;
  const AFileName: string; ALine: Integer);
begin
  if (ALine < 1) or not FileExists(AFileName) then Exit;
  NavigateSearchResult(AFileName, ALine, 1, 0);
end;

procedure TfrmMNote.OnMultiArmGetProgram(Sender: TObject; out AFileName,
  ASource: string);
var
  tb: TTabSheet;
  item: TItem;
begin
  AFileName := '';
  ASource := '';
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    tb := pgMain.ActivePage;
    item := TItem(tb.Tag);
    if item <> nil then
    begin
      AFileName := Trim(item.FileName);
      if AFileName = '' then AFileName := tb.Caption;
      if not SameText(ExtractFileExt(AFileName), '.mpas') then
      begin
        AFileName := '';
        ASource := '';
        Exit;
      end;
      if item.syn <> nil then ASource := item.syn.Lines.Text;
    end;
  end;
end;

procedure TfrmMNote.OnMultiArmLocation(Sender: TObject;
  const AFileName: string; ALine: Integer);
var
  tb: TTabSheet;
  item: TItem;
begin
  if ALine < 1 then Exit;
  if (AFileName <> '') and FileExists(AFileName) then
  begin
    NavigateSearchResult(AFileName, ALine, 1, 0);
    Exit;
  end;
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    tb := pgMain.ActivePage;
    item := TItem(tb.Tag);
    if (item <> nil) and (item.syn <> nil) and
      (SameText(Trim(item.FileName), AFileName) or SameText(tb.Caption, AFileName)) then
    begin
      item.syn.CaretXY := Point(1, ALine);
      item.syn.EnsureCursorPosVisible;
    end;
  end;
end;

procedure TfrmMNote.OnMultiArmProblems(Sender: TObject;
  AClient: TMNoteMultiArmClient);
var
  I: Integer;
  P: TMNoteMultiArmProblem;
begin
  if FProblemsPanel = nil then Exit;
  for I := FProblemsPanel.Diagnostics.Count - 1 downto 0 do
    if SameText(FProblemsPanel.Diagnostics[I].Origin, 'MultiArm') then
      FProblemsPanel.Diagnostics.Delete(I);
  if AClient <> nil then
  begin
    for I := 0 to AClient.ProblemCount - 1 do
    begin
      P := AClient.ProblemAt(I);
      FProblemsPanel.Diagnostics.AddDiagnostic(
        P.FileName, P.Line, P.Column, mdsError, '', P.MessageText, 'MultiArm');
    end;
  end;
  FProblemsPanel.Refresh;
  if (AClient <> nil) and (AClient.ProblemCount > 0) and (FIDEShell <> nil) then
    FIDEShell.ShowToolWindow(twkProblems);
end;

procedure TfrmMNote.OnMultiArmNames(Sender: TObject);
var
  P: TfrmMultiArmPanel;
begin
  if not (Sender is TfrmMultiArmPanel) then Exit;
  P := TfrmMultiArmPanel(Sender);
  if P.Client <> nil then
    MNoteMultiArmLanguage.SetDynamicNames(
      P.Client.Cameras, P.Client.Areas, P.Client.Objects);
end;

function TfrmMNote.PickMultiArmExe(out APath: string): Boolean;
var
  Dlg: TOpenDialog;
begin
  Result := False;
  APath := '';
  Dlg := TOpenDialog.Create(Self);
  try
    Dlg.Title := MNoteTr('multiarm_pick_exe');
    {$IFDEF WINDOWS}
    Dlg.Filter := 'MultiArm (multiarm.exe)|multiarm.exe|Executável (*.exe)|*.exe';
    {$ELSE}
    Dlg.Filter := 'MultiArm (*)|*';
    {$ENDIF}
    Dlg.Options := [ofFileMustExist, ofPathMustExist];
    if Dlg.Execute then
    begin
      APath := Dlg.FileName;
      Result := True;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TfrmMNote.OnOpenMultiArm(Sender: TObject);
var
  Msg, ExeName: string;
begin
  {$IFDEF WINDOWS}ExeName := 'multiarm.exe';{$ELSE}ExeName := 'multiarm';{$ENDIF}
  if not MultiArmOpenExternalApp(ExeName, 'multiarm', '', @PickMultiArmExe, nil, nil, Msg) then
    MessageDlg(MNoteTr('multiarm_open_app'), Msg, mtWarning, [mbOK], 0)
  else if Msg <> '' then
    MessageHint(Msg);
end;

procedure TfrmMNote.mnMultiArmClick(Sender: TObject);
begin
  ShowMultiArmPanel(Self, @OnMultiArmGetProgram, @OnMultiArmLocation,
    @OnMultiArmProblems, @OnMultiArmNames, @OnOpenMultiArm);
end;

procedure TfrmMNote.mndebugClick(Sender: TObject);
var
  Output: string;
  filename, PyExe, ScriptPath: string;
  tb: TTabSheet;
  item: TItem;
  IsPy: Boolean;
begin
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    tb := pgMain.ActivePage;
    item := TItem(tb.Tag);
    if (item <> nil) and (
       SameText(ExtractFileExt(item.FileName), '.mpas') or
       SameText(ExtractFileExt(tb.Caption), '.mpas')) then
    begin
      mnMultiArmClick(Sender);
      Exit;
    end;
    IsPy := (item <> nil) and (
      (item.PythonCtrl <> nil) or
      (item.ItemType = ti_PY) or
      (LowerCase(ExtractFileExt(item.FileName)) = '.py') or
      (LowerCase(ExtractFileExt(item.Nome)) = '.py') or
      (LowerCase(ExtractFileExt(tb.Caption)) = '.py')
    );
    if IsPy then
    begin
      if (Trim(item.FileName) <> '') and (Trim(item.DirName) <> '') then
        ScriptPath := IncludeTrailingPathDelimiter(item.DirName) + item.FileName
      else
        ScriptPath := Trim(item.Nome);

      if (ScriptPath <> '') and FileExists(ScriptPath) then
      begin
        mnSalvarClick(Self);
        if (Trim(item.FileName) <> '') and (Trim(item.DirName) <> '') then
          ScriptPath := IncludeTrailingPathDelimiter(item.DirName) + item.FileName;
      end
      else
      begin
        MessageDlg('Debug Python', 'Salve o script antes de iniciar a depuração.',
          mtInformation, [mbOK], 0);
        Exit;
      end;

      PyExe := ResolvePythonExecutable(FSetMain.DLLPath);
      if PyExe = '' then
      begin
        MessageDlg('Debug Python',
          'Nenhuma instalação Python foi encontrada. Configure em Setup > Python (Auto Detectar).',
          mtWarning, [mbOK], 0);
        Exit;
      end;

      if item.syn <> nil then
        ShowPythonDebugger(Self, PyExe, ScriptPath, item.syn.CaretY, @OnPythonDebugLocation)
      else
        ShowPythonDebugger(Self, PyExe, ScriptPath, 1, @OnPythonDebugLocation);
      Exit;
    end;
  end;

  mnSalvarClick(self);
  filename := FSetMain.DebugScript;
  if not EnsureScriptConfigured(mskDebug, 'Depuração (Debug)', filename) then
  begin
    pnResult.Visible := false;
    Exit;
  end;

  if (Callprg(filename, '', Output) = true) then
  begin
    MessageHint('Debug script ' + filename);
    meResult.Lines.Text := Output;
    pnResult.Visible := true;
  end
  else
  begin
    MessageHint('fail debug script ' + filename);
    pnResult.Visible := false;
  end;
end;

procedure TfrmMNote.mnHideResultClick(Sender: TObject);
begin
  pnResult.Visible:=false;
end;

procedure TfrmMNote.mnidos2unixClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  if (pgMain.PageCount <>0 ) then
  begin
    item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
    syn := item.syn;
    RemoveCtrlMFromSynEdit(syn);
  end;
end;

procedure TfrmMNote.mniJSONVALIDClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  if (pgMain.PageCount <>0 ) then
  begin
    item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
    syn := item.syn;
    if ValidateJson(syn) then
      ShowMessage('JSON VALID!')
    else
      ShowMessage('JSON NOT VALID!');
  end;
end;

procedure TfrmMNote.mninstallClick(Sender: TObject);
var
     Output : string;
     filename : string;
begin
   mnSalvarClick(self);
   filename := FSetMain.Install;
   if not EnsureScriptConfigured(mskInstall, 'Instalação (Install)', filename) then
   begin
     pnResult.Visible := false;
     Exit;
   end;

   if(Callprg(filename, '', Output)=true) then
   begin
        MessageHint('Install script '+ filename);
        meResult.Lines.Text:= Output;
        pnResult.Visible:= true;
   end
   else
   begin
        MessageHint('fail Install script '+ filename);
        pnResult.Visible:= false;
   end;
end;

procedure TfrmMNote.mnJavaClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.Highlighter := nil;
end;

procedure TfrmMNote.mnNoneClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.Highlighter := nil;
end;

procedure TfrmMNote.mnPHPClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.Highlighter := nil;
end;

procedure TfrmMNote.mnSQLClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  // configurar highlighter SQL se desejar
end;

procedure TfrmMNote.MenuItem15Click(Sender: TObject);
begin
  if (frmFolders = nil) then
    frmFolders := TfrmFolders.Create(self);
  {$ifndef Darwin}
  if frmFolders.Showing then
    frmFolders.hide
  else
    frmFolders.show();
  {$else}
   MessageHint('Folder not run in MACOS');
  {$ENDIF}
end;

procedure TfrmMNote.MenuItem16Click(Sender: TObject);
begin
  RefreshLogOutput;
  if FOutputPanel <> nil then
    FOutputPanel.Select(mocLog);
  CommandShowOutput(Sender);
end;

procedure TfrmMNote.mnrunClick(Sender: TObject);
var
 tb : TTabSheet;
 syn : TSynEdit;
 item : TItem;
begin
  if(pgMain.ActivePage=nil) then
  begin
    MessageHint('No tab sheet ');
    exit();
  end;
  tb := pgMain.ActivePage;
  item := TItem(tb.Tag);
  syn := item.syn;

  if(item.ItemType = ti_SQL) then
    RodaSQL()
  else
    RodaScript();
end;

procedure TfrmMNote.MenuItem4Click(Sender: TObject);
begin
  if frmmquery2 = nil then
    frmmquery2 := Tfrmmquery2.Create(self);

  if frmmquery2.Showing then
    frmmquery2.Hide
  else
    frmmquery2.Show;
end;

procedure TfrmMNote.miConfigClick(Sender: TObject);
begin
  miScriptsConfigClick(Sender);
end;

procedure TfrmMNote.miScriptsConfigClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmScriptsConfig);
end;

procedure TfrmMNote.miDatabaseConfigClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmDatabaseConfig);
end;

procedure TfrmMNote.miUndoClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  syn.Undo;
end;

procedure TfrmMNote.mnFixWClick(Sender: TObject);
begin
  mnFixarClick(self);
end;

procedure TfrmMNote.mnOnTopWClick(Sender: TObject);
begin
  mnStayClick(self);
end;

procedure TfrmMNote.mnDesktopCenterWClick(Sender: TObject);
begin
  mnDesktopCenterClick(self);
end;

procedure TfrmMNote.MenuItem1Click(Sender: TObject);
begin
end;

procedure TfrmMNote.MenuItem2Click(Sender: TObject);
begin
    lstFind.Visible:= false;
    pnResult.Visible:=false;
end;

procedure TfrmMNote.mnDesktopCenterClick(Sender: TObject);
var
  WA: TRect;
begin
  WA := Screen.WorkAreaRect;
  Left := WA.Left + (WA.Width  - Width)  div 2;
  Top  := WA.Top  + (WA.Height - Height) div 2;

  Fsetmain.posx := Left;
  Fsetmain.posy := Top;
  Fsetmain.width := Width;
  Fsetmain.Height := Height;
end;

procedure TfrmMNote.mnCClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  // configurar highlighter C se desejar
end;

procedure TfrmMNote.mnFechar2Click(Sender: TObject);
begin
  CloseTab();
end;

procedure TfrmMNote.mnFixarClick(Sender: TObject);
begin
    if (BorderStyle = bsNone) then
    begin
      BorderStyle := bsSizeable;
      BorderIcons := [biSystemMenu, biMinimize, biMaximize];
      Fsetmain.fixar := false;
      mnFixar.Caption:='Fix';
      mnFixW.caption := 'Fix';
      self.refresh;
    end
    else
    begin
      BorderStyle:=bsNone;
      Fsetmain.fixar := true;
      mnFixar.Caption:='Move';
      mnFixW.caption := 'Move';
      self.refresh;
    end;
    Fsetmain.SalvaContexto(false);
end;

procedure TfrmMNote.mnLazarusClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  // configurar highlighter Pascal se desejar
end;

procedure TfrmMNote.mnAssociarClick(Sender: TObject);
begin
end;

{ O mesmo que F5. O MultiCAD aberto mostra a peca; fechado, ele e aberto. }
procedure TfrmMNote.mnRunMultiCADClick(Sender: TObject);
begin
  ExecuteCommand('project.run', Sender);
end;

procedure TfrmMNote.popSysEditPopup(Sender: TObject);
begin
  mnRunMultiCAD.Enabled := (pgMain.ActivePage <> nil) and
    (pgMain.ActivePage.Tag <> 0) and
    TItem(pgMain.ActivePage.Tag).IsMultiCADScript;
end;

procedure TfrmMNote.MudaTodasaFontes();
var
   item : TItem;
   syn  : TSynEdit;
   a : integer;
begin
  for a := 0 to pgMain.PageCount-1 do
  begin
       item := TItem(pgMain.Pages[a].Tag);
       syn := item.syn;
       syn.Font := FSetMain.Font;
  end;
  meChatHist.Font := FSetMain.Font;
  meCodes.font := FSetMain.Font;
  mequestion.font := FSetMain.Font;
  meDialog.font := FSetMain.Font;
end;

procedure TfrmMNote.QuestionChat();
var
  resposta : string;
  i        : integer;
  pergunta : WideString;
  fonte    : WideString;
  mapa     : WideString;
  ritem    : TItem;
  OtherItem: TItem;
  syn      : TSynEdit;
  DevMsg   : string;
  Estimate : TMNoteTokenEstimate;
  FirstLine, LastLine: Integer;
  ContextLines: TStringList;
  ActivePath, ActiveRel: string;
  OtherFiles: string;
  SelectedSnippet: string;
  ProjectDir: string;
  HistText: string;
begin
  ritem := nil;
  syn := nil;
  ActivePath := '';
  SelectedSnippet := '';
  fonte := '';

  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePageIndex >= 0) then
  begin
    if pgMain.Pages[pgMain.ActivePageIndex].Tag <> 0 then
      ritem := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
    if ritem <> nil then
    begin
      syn := ritem.syn;
      ActivePath := ritem.Filename;
    end;
    if ActivePath = '' then
      ActivePath := pgMain.Pages[pgMain.ActivePageIndex].Caption;
  end;

  ProjectDir := '';
  if GetProjectSearchFolder(ProjectDir) and (ProjectDir <> '') then
    MNoteAI.SetProjectRoot(ProjectDir)
  else if (ritem <> nil) and (ritem.DirName <> '') and DirectoryExists(ritem.DirName) then
    MNoteAI.SetProjectRoot(ritem.DirName)
  else if (ActivePath <> '') and FileExists(ActivePath) then
    MNoteAI.SetProjectRoot(ExtractFileDir(ActivePath))
  else
    MNoteAI.SetProjectRoot(AIWorkFolder);

  { Caminho do arquivo ativo relativo à raiz do projeto: só o nome levava a
    IA a usar "calculadora.py" e gravar um arquivo novo na raiz. }
  ActiveRel := ActivePath;
  if (ritem <> nil) and (ritem.DirName <> '') then
  begin
    ActiveRel := IncludeTrailingPathDelimiter(ritem.DirName) +
      ExtractFileName(ActivePath);
    if (MNoteAI.ProjectRoot <> '') and
      (Pos(LowerCase(IncludeTrailingPathDelimiter(MNoteAI.ProjectRoot)), LowerCase(ActiveRel)) = 1) then
      ActiveRel := ExtractRelativePath(
        IncludeTrailingPathDelimiter(MNoteAI.ProjectRoot), ActiveRel);
  end;

  if syn <> nil then
  begin
    SelectedSnippet := syn.SelText;
    if Length(syn.Lines.Text) <= 60000 then
      fonte := syn.Lines.Text
    else
    begin
      ContextLines := TStringList.Create;
      try
        FirstLine := syn.CaretY - 120;
        if FirstLine < 1 then FirstLine := 1;
        LastLine := syn.CaretY + 120;
        if LastLine > syn.Lines.Count then LastLine := syn.Lines.Count;
        for i := FirstLine to LastLine do ContextLines.Add(syn.Lines[i - 1]);
        fonte := Format('[Aviso: Arquivo extenso (%d linhas, %d caracteres). Exibindo linhas %d a %d. Para ler outras partes, use a ferramenta ReadFile.]'#10#10,
          [syn.Lines.Count, Length(syn.Lines.Text), FirstLine, LastLine]) + ContextLines.Text;
      finally
        ContextLines.Free;
      end;
    end;
  end;

  OtherFiles := '';
  if pgMain <> nil then
    for i := 0 to pgMain.PageCount - 1 do
    begin
      if (i <> pgMain.ActivePageIndex) and (pgMain.Pages[i].Tag <> 0) then
      begin
        OtherItem := TItem(pgMain.Pages[i].Tag);
        if (OtherItem <> nil) and (OtherItem.Filename <> '') then
        begin
          if OtherFiles <> '' then OtherFiles := OtherFiles + LineEnding;
          OtherFiles := OtherFiles + '- ' + ExtractFileName(OtherItem.Filename) +
            ' (caminho: ' + OtherItem.Filename + ')';
        end;
      end;
    end;

  if FPendingImageFile <> '' then
  begin
    { Pergunta sobre imagem: vai para o perfil Imagem (modelo com visão). }
    AddQuestionToHistory(edChat.Text + ' [imagem: ' +
      ExtractFileName(FPendingImageFile) + ']');
    FPendingAIQuestion := edChat.Text;
    FPendingPlanGeneration := False;
    FPendingSQLGeneration := False;
    FPendingAIProposal := False;
    StartAIThinking(edChat.Text, 'Analisando a imagem ' +
      ExtractFileName(FPendingImageFile) + '...');
    if MNoteAI.SendImageQuestionAsync(edChat.Text, FPendingImageFile) then
      edChat.Clear
    else
    begin
      StopAIThinking;
      FThinkFinalHTML := '';
      ShowMessage('Não foi possível enviar a imagem: ' + MNoteAI.LastError);
    end;
    FPendingImageFile := '';
    if FAIImageButton <> nil then FAIImageButton.Caption := 'Imagem';
    Exit;
  end;

  AddQuestionToHistory(edChat.Text);

  if Assigned(frmIA) then
    mapa := frmIA.mePensamento.Lines.Text
  else
    mapa := '';
  if Length(mapa) > 6000 then mapa := Copy(mapa, Length(mapa) - 5999, 6000);

  pergunta := 'PEDIDO DO USUÁRIO:'#10 + edChat.Text + #10#10;

  if syn <> nil then
  begin
    pergunta := pergunta +
      'ARQUIVO ATIVO NO EDITOR:'#10 +
      'Nome: ' + ExtractFileName(ActivePath) + #10 +
      'Caminho: ' + ActiveRel + ' (use este caminho nas ferramentas)'#10 +
      'Total de linhas: ' + IntToStr(syn.Lines.Count) + ' | Linha do cursor: ' + IntToStr(syn.CaretY) + #10#10;

    if SelectedSnippet <> '' then
      pergunta := pergunta + 'TRECHO SELECIONADO NO EDITOR:'#10 + SelectedSnippet + #10#10;

    pergunta := pergunta + 'CÓDIGO FONTE DO ARQUIVO ATIVO:'#10 + fonte + #10#10;
  end;

  if OtherFiles <> '' then
    pergunta := pergunta +
      'OUTROS ARQUIVOS ABERTOS NO EDITOR (disponíveis para análise; use a ferramenta ReadFile com o caminho do arquivo se precisar examiná-los):'#10 +
      OtherFiles + #10#10;

  if (ProjectDir <> '') then
    pergunta := pergunta +
      'PASTA DO PROJETO / DIRETÓRIO DE TRABALHO: ' + ProjectDir + #10 +
      'Caso necessite consultar outros arquivos do projeto, utilize a ferramenta ReadFile ou ListProjectFiles.'#10#10;

  if mapa <> '' then
    pergunta := pergunta + 'MEMÓRIA RECENTE:'#10 + mapa + #10#10;

  { O histórico completo vai para o serviço, que resume as partes antigas
    com a IA principal em vez de simplesmente cortá-las. }
  HistText := '';
  if meChatHist <> nil then
  begin
    HistText := Trim(meChatHist.Lines.Text);
    if Length(HistText) > 60000 then
      HistText := Copy(HistText, Length(HistText) - 59999, 60000);
  end;
  MNoteAI.ChatHistory := HistText;
  if (FQuestionsTreePanel <> nil) and
     (FQuestionsTreePanel.GetSelectedDependencyContext <> '') then
    pergunta := pergunta + 'CADEIA DE TÓPICO E INTERDEPENDÊNCIA DE QUESTÕES:'#10 +
      FQuestionsTreePanel.GetSelectedDependencyContext + #10#10;

  { Fatiar ou não em tarefas é decisão da IA (ferramenta PlanTasks),
    não de palavras-chave. }

  DevMsg :=
    'Você é um assistente sênior de desenvolvimento de software integrado à IDE MNote2.' + LineEnding +
    'O código fonte do arquivo ativo (quando houver aba aberta) e o histórico da conversa anterior (quando houver) foram fornecidos acima para sua análise.' + LineEnding +
    'Considere o histórico da conversa para responder perguntas de acompanhamento.' + LineEnding +
    'Responda em português com clareza, explicando o funcionamento, estrutura, boas práticas e pontos de atenção.' + LineEnding +
    'Resposta ao usuário: texto legível (Markdown permitido), sem JSON. Para usar uma ferramenta, responda SOMENTE com a ação JSON {"action":"Nome","parameters":{...}}, sem texto em volta.' + LineEnding +
    'No ReplaceInFile, old_text = só o trecho que muda (poucas linhas), copiado exatamente do arquivo; new_text = esse mesmo trecho já modificado. Nunca envie new_text igual a old_text. Se mudar a assinatura ou o comportamento de uma função, ajuste também quem a usa (outra ReplaceInFile ou WriteFile com o arquivo completo). Nunca termine dizendo que ainda vai ajustar ou testar: faça a ação.' + LineEnding +
    'Antes de alterar um fonte, VERIFIQUE se o código já faz o que o usuário pediu. Se já faz, NÃO use ferramentas: responda que já está atendido e mostre onde (função/linha). Se precisar mudar, proponha a alteração com ReplaceInFile (o usuário vê a prévia). Se não conseguir fazer, diga isso com honestidade e explique o motivo. Nunca diga que fez algo que não foi feito.' + LineEnding +
    'Se precisar examinar outros arquivos abertos ou do projeto para responder, utilize a ferramenta ReadFile com o caminho do arquivo.' + LineEnding +
    'Você pode AGIR diretamente no MNote2 pelas ferramentas: ProjectInfo, CreateProject, OpenProject, SaveAll, SaveProject, CreateDirectory, WriteFile (criar/preencher fontes com conteúdo completo), ReplaceInFile (alterar trechos), OpenInEditor, Compile, ListTasks, CreateTask, CreateSubtask e UpdateTask.' + LineEnding +
    'Executar e verificar: RunProject (roda o programa com input simulado), RunTests, GitStatus, GitCommit, GitBranch. Busca: SearchProject, SemanticSearch, FindDefinition, ReadFile com start_line/end_line. Memória: ReadProjectMemory/UpdateProjectMemory (MNOTE.md). Tarefas: avalie se o pedido precisa ser fatiado; se exigir vários arquivos ou etapas (ex.: criar um projeto), chame PlanTasks com tarefas claras e em ordem (title, description, acceptance_criteria, validation, files_affected, subtasks), incluindo testes automatizados; o MNote2 executa e valida cada uma. Web: WebFetch (só domínios liberados).' + LineEnding +
    'A estrutura de pastas do projeto é fornecida pelo MNote2: use os caminhos dela e NUNCA pergunte ao usuário onde fica um arquivo.' + LineEnding +
    'Também: sistema operacional (RunCommand, InstallProgram, UninstallProgram, UpgradeProgram, SearchProgram, ListInstalledPrograms); banco de dados (DBConnections, DBSaveConnection, DBTestConnection, DBCreateDatabase, DBListTables, DBQuery, DBExecute, DBDictionary, DBExport, DBChart); servidores remotos via SSH (RemoteServers, RemoteExec, RemoteListDir, RemoteReadFile, RemoteWriteFile, RemoteReplaceInFile, RemoteCreateDirectory); leitura de histórico, saídas de compilação e log (ReadHistory, ReadOutput, BuildDiagnostics, ReadAILog).' + LineEnding +
    'Quando o usuário pedir para criar, preencher, alterar, corrigir, melhorar, compilar, instalar, consultar ou organizar, EXECUTE as ações (uma ação JSON por resposta) em vez de apenas mostrar código; ao propor uma melhoria ou correção num fonte, aplique-a com ReplaceInFile; depois de compilar, corrija os erros apontados e compile de novo; depois de criar ou alterar um programa, rode-o com RunProject (ou RunTests) e corrija o que falhar.' + LineEnding +
    'Ao terminar, responda com um resumo do que foi feito (arquivos, tarefas, resultado da compilação).';

  if Length(DevMsg) > 6000 then
    DevMsg := Copy(DevMsg, Length(DevMsg) - 5999, 6000);

  { O catálogo deve entrar DEPOIS do limite da instrução geral,
    para não ser truncado. A estimativa inclui a orientação inteira. }
  if SameText(ExtractFileExt(ActivePath), '.mcscript') or
    (Pos('multicad', LowerCase(edChat.Text)) > 0) then
    DevMsg := DevMsg + LineEnding + MultiCADAIInstructions;

  Estimate := MNoteAI.EstimateContext(pergunta + DevMsg);
  meDialog.Lines.Text := Format('Contexto — estimativa: %d tokens + %d de margem; limite %d; %s',
    [Estimate.EstimatedTokens, Estimate.SafetyMargin, Estimate.ContextLimit,
     Estimate.Method]);
  if Estimate.ExceedsLimit and
    (not ShowConfirm('O contexto estimado excede o limite configurado. Continuar?')) then
    Exit;

  FPendingAIQuestion := edChat.Text;
  { A pergunta sai da caixa e vai para o diálogo, com o pensamento abaixo. }
  StartAIThinking(FPendingAIQuestion, Format(
    'Contexto montado: ~%d tokens (limite %d)',
    [Estimate.EstimatedTokens, Estimate.ContextLimit]));
  AITraceLog(atlRequest, 'main.QuestionChat', 'Pergunta do usuário',
    AITraceShort(edChat.Text),
    AITraceKV(['arquivo_ativo', ActivePath,
      'trecho_selecionado', AITraceBool(SelectedSnippet <> ''),
      'outros_arquivos_abertos', AITraceBool(OtherFiles <> ''),
      'pasta_projeto', ProjectDir,
      'historico_incluido', AITraceBool(HistText <> ''),
      'tokens_estimados', IntToStr(Estimate.EstimatedTokens),
      'margem', IntToStr(Estimate.SafetyMargin),
      'limite_contexto', IntToStr(Estimate.ContextLimit),
      'excede_limite', AITraceBool(Estimate.ExceedsLimit),
      'metodo_estimativa', Estimate.Method]) +
    AITraceBlock('PERGUNTA DIGITADA', edChat.Text) +
    AITraceBlock('PROMPT MONTADO (contexto enviado)', UTF8Encode(pergunta)) +
    AITraceBlock('MENSAGEM DE DESENVOLVEDOR', DevMsg));
  if MNoteAI.SendRoutedAsync(aikConversation, pergunta, DevMsg) then
    edChat.Clear
  else
  begin
    StopAIThinking;
    FThinkFinalHTML := '';
    AITraceLog(atlError, 'main.QuestionChat', 'Envio recusado',
      MNoteAI.LastError);
    if FDialogHtml <> nil then
      FDialogHtml.SetHtmlFromStr(RenderAIStatusHTML('Envio recusado',
        MNoteAI.LastError, DialogDarkMode));
    MessageHint(MNoteAI.LastError);
  end;
end;

procedure TfrmMNote.miIAConfigClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmIAConfig);
end;

procedure TfrmMNote.miVoiceOutputConfigClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmVoiceOutputConfig);
end;

procedure TfrmMNote.miVoiceRecognitionConfigClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmVoiceRecognitionConfig);
end;

procedure TfrmMNote.miPythonConfigClick(Sender: TObject);
begin
  ShowOrFocusModelessForm(TfrmconfPython);
end;

procedure TfrmMNote.ModelessFormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  if Sender = frmSobre then
    frmSobre := nil;
end;

function TfrmMNote.ShowOrFocusModelessForm(AFormClass: TFormClass): TForm;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Screen.FormCount - 1 do
  begin
    if Screen.Forms[I].ClassType = AFormClass then
    begin
      Result := Screen.Forms[I];
      Break;
    end;
  end;

  if Result = nil then
  begin
    Result := AFormClass.Create(Self);
    if not Assigned(Result.OnClose) then
      Result.OnClose := @ModelessFormClose;
  end;

  if Result.WindowState = wsMinimized then
    Result.WindowState := wsNormal;
  Result.Show;
  Result.BringToFront;
  Result.SetFocus;
end;

procedure TfrmMNote.mnWindowManagerWClick(Sender: TObject);
begin
  ShowOpenWindowsManager(Self);
end;

procedure TfrmMNote.RefreshPropertiesInspector;
var
  tb: TTabSheet;
  item: TItem;
  syn: TSynEdit;
  Profile: TMNoteLanguageProfile;
  LangName, PyPath, FileSizeStr: string;
  SR: TSearchRec;

  procedure PutProp(AList: TValueListEditor; const AKey, AValue: string);
  begin
    if Assigned(AList) then
      AList.InsertRow(AKey, AValue, True);
  end;

begin
  if pnInspector <> nil then
    pnInspector.Visible := True;

  if Assigned(vlGlobal) then
  begin
    vlGlobal.Strings.Clear;
    if (FProjectContext <> nil) and FProjectContext.IsOpen then
      PutProp(vlGlobal, 'Projeto', FProjectContext.DisplayName)
    else
      PutProp(vlGlobal, 'Projeto', '(sem projeto)');

    if (FProjectContext <> nil) and (Trim(FProjectContext.RootPath) <> '') then
      PutProp(vlGlobal, 'Pasta do Projeto', FProjectContext.RootPath)
    else
      PutProp(vlGlobal, 'Pasta do Projeto', GetCurrentDir);

    PutProp(vlGlobal, 'Idioma UI', MNoteUILanguageDisplayName(MNoteGetUILanguage));
    if FThemeService <> nil then
      PutProp(vlGlobal, 'Tema', FThemeService.Current.Name);

    PyPath := Trim(FSetMain.DLLPath);
    if PyPath = '' then
      PyPath := '(auto-detectar)';
    PutProp(vlGlobal, 'Python', PyPath);
    if FSetMain.PythonExecutionMode = 0 then
      PutProp(vlGlobal, 'Modo Python', 'DLL/SO')
    else
      PutProp(vlGlobal, 'Modo Python', 'Processo');
    PutProp(vlGlobal, 'Banco SQLite', FSetMain.BancoSQLite);
    if pgMain <> nil then
      PutProp(vlGlobal, 'Abas Abertas', IntToStr(pgMain.PageCount));
  end;

  if Assigned(vlLocal) then
  begin
    vlLocal.Strings.Clear;
    if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
    begin
      tb := pgMain.ActivePage;
      item := TItem(tb.Tag);
      if item <> nil then
      begin
        if Trim(item.Nome) <> '' then
          PutProp(vlLocal, 'Arquivo', item.Nome)
        else
          PutProp(vlLocal, 'Arquivo', tb.Caption);
        PutProp(vlLocal, 'Diretório', ExtractFileDir(item.Nome));

        Profile := item.LanguageProfile;
        if Profile <> nil then
          LangName := Profile.Name
        else
          LangName := 'Text';
        PutProp(vlLocal, 'Linguagem', LangName);

        FileSizeStr := '-';
        if (Trim(item.Nome) <> '') and (FindFirst(item.Nome, faAnyFile, SR) = 0) then
        begin
          FileSizeStr := IntToStr(SR.Size) + ' bytes';
          SysUtils.FindClose(SR);
        end;
        PutProp(vlLocal, 'Tamanho', FileSizeStr);

        syn := item.syn;
        if syn <> nil then
        begin
          PutProp(vlLocal, 'Linhas', IntToStr(syn.Lines.Count));
          PutProp(vlLocal, 'Caracteres', IntToStr(Length(syn.Lines.Text)));
          PutProp(vlLocal, 'Cursor', Format('Ln %d, Col %d', [syn.CaretY, syn.CaretX]));
          if syn.Modified then
            PutProp(vlLocal, 'Modificado', 'Sim')
          else
            PutProp(vlLocal, 'Modificado', 'Não');
          if syn.ReadOnly then
            PutProp(vlLocal, 'Somente Leitura', 'Sim')
          else
            PutProp(vlLocal, 'Somente Leitura', 'Não');
        end;
      end;
    end;
  end;
end;

procedure TfrmMNote.BuildLanguageMenu;
var
  L, ActiveLang: TMNoteUILanguage;
  Item: TMenuItem;
begin
  if MenuItem5 = nil then
    Exit;

  ActiveLang := MNoteUILanguageFromCode(FSetMain.UILanguage);
  MNoteSetUILanguage(ActiveLang);

  MenuItem5.Clear;
  for L := Low(TMNoteUILanguage) to High(TMNoteUILanguage) do
  begin
    Item := TMenuItem.Create(Self);
    Item.Caption := MNoteUILanguageDisplayName(L);
    Item.ImageIndex := 14;
    Item.RadioItem := True;
    Item.GroupIndex := 43;
    Item.Tag := Ord(L);
    Item.Checked := (L = ActiveLang);
    Item.OnClick := @UILanguageMenuClick;
    MenuItem5.Add(Item);
  end;

  MNoteTranslateMainMenu(MainMenu1);
  RefreshRecentProjectsMenu;
end;

procedure TfrmMNote.UILanguageMenuClick(Sender: TObject);
var
  Lang: TMNoteUILanguage;
  I: Integer;
begin
  if not (Sender is TMenuItem) then
    Exit;
  Lang := TMNoteUILanguage(TMenuItem(Sender).Tag);
  MNoteSetUILanguage(Lang);
  FSetMain.UILanguage := MNoteUILanguageCode(Lang);
  FSetMain.SalvaContexto(False);

  for I := 0 to MenuItem5.Count - 1 do
    MenuItem5.Items[I].Checked := (MenuItem5.Items[I].Tag = Ord(Lang));

  MNoteTranslateMainMenu(MainMenu1);
  RefreshRecentProjectsMenu;
  MessageHint(MNoteUI('Interface em ') + MNoteUILanguageDisplayName(Lang));
end;

procedure TfrmMNote.AttachTopBarHideMenu;
var
  I: Integer;
begin
  FTopBarPopup := TPopupMenu.Create(Self);
  with FTopBarPopup.Items do
  begin
    Add(TMenuItem.Create(FTopBarPopup));
    Items[0].Caption := 'Hide';
    Items[0].OnClick := @TopBarHideClick;
  end;
  Panel1.PopupMenu := FTopBarPopup;
  if FLanguageToolbar.Panel <> nil then
    FLanguageToolbar.Panel.PopupMenu := FTopBarPopup;

  for I := 0 to MainMenu1.Items.Count - 1 do
    if SameText(StringReplace(MainMenu1.Items[I].Caption, '&', '', [rfReplaceAll]), 'View') then
    begin
      FTopBarMenuItem := TMenuItem.Create(Self);
      FTopBarMenuItem.Caption := 'Toolbar';
  FTopBarMenuItem.Name := 'i18n_toolbar';
      FTopBarMenuItem.Checked := Panel1.Visible;
      FTopBarMenuItem.OnClick := @TopBarViewToggleClick;
      MainMenu1.Items[I].Insert(0, FTopBarMenuItem);
      Break;
    end;
end;

procedure TfrmMNote.TopBarHideClick(Sender: TObject);
begin
  Panel1.Visible := False;
  if FTopBarMenuItem <> nil then
    FTopBarMenuItem.Checked := False;
end;

procedure TfrmMNote.TopBarViewToggleClick(Sender: TObject);
begin
  Panel1.Visible := not Panel1.Visible;
  if FTopBarMenuItem <> nil then
    FTopBarMenuItem.Checked := Panel1.Visible;
end;

procedure TfrmMNote.miPromptCMDClick(Sender: TObject);
var
  WorkDir: string;
begin
  WorkDir := '';
  if FProjectContext <> nil then
    WorkDir := FProjectContext.RootPath;
  if (Trim(WorkDir) = '') or (not DirectoryExists(WorkDir)) then
    WorkDir := GetCurrentDir;
  ShowPromptCMDWindow(Self, WorkDir);
end;

procedure TfrmMNote.InstallSSHMenu;
var
  MI: TMenuItem;
begin
  if (miPromptCMD <> nil) and (miPromptCMD.Parent <> nil) then
  begin
    MI := TMenuItem.Create(Self);
    MI.Caption := MNoteUI('Gerenciador SSH / SFTP...');
    MI.OnClick := @miSSHManagerClick;
    miPromptCMD.Parent.Insert(miPromptCMD.MenuIndex + 1, MI);
  end;
end;

procedure TfrmMNote.miSSHManagerClick(Sender: TObject);
var
  WorkDir: string;
begin
  WorkDir := '';
  if FProjectContext <> nil then
    WorkDir := FProjectContext.RootPath;
  if (Trim(WorkDir) = '') or (not DirectoryExists(WorkDir)) then
    WorkDir := GetCurrentDir;
  ShowSSHManagerWindow(Self, WorkDir, @OpenRemoteSSHFile);
end;

procedure TfrmMNote.InstallSerialAnalyzerMenu;
var
  MI: TMenuItem;
begin
  if (miPromptCMD <> nil) and (miPromptCMD.Parent <> nil) then
  begin
    MI := TMenuItem.Create(Self);
    MI.Caption := MNoteUI('Analisador Serial...');
    MI.OnClick := @miSerialAnalyzerClick;
    miPromptCMD.Parent.Insert(miPromptCMD.MenuIndex + 2, MI);
  end;
end;

procedure TfrmMNote.miSerialAnalyzerClick(Sender: TObject);
begin
  ShowSerialAnalyzerWindow(Self);
end;

procedure TfrmMNote.OpenRemoteSSHFile(const ARemotePath, AContent,
  AHost: string; APort: Integer; const AUser: string; AAuthMethod: Integer;
  const APass, AKeyFile: string);
var
  I: Integer;
  ts: TTabSheet;
  it: TItem;
  BaseName: string;
begin
  // Se ja estiver aberto, apenas foca a aba
  if pgMain <> nil then
  begin
    for I := 0 to pgMain.PageCount - 1 do
    begin
      ts := pgMain.Pages[I];
      it := TItem(ts.Tag);
      if (it <> nil) and it.IsRemote and
         SameText(it.RemoteHost, AHost) and (it.RemotePath = ARemotePath) then
      begin
        it.RemotePort := APort;
        it.RemoteUser := AUser;
        it.RemoteAuthMethod := AAuthMethod;
        it.RemotePassword := APass;
        it.RemoteKeyFile := AKeyFile;
        it.syn.Lines.Text := AContent;
        it.Salvo := True;
        it.syn.Modified := False;
        pgMain.ActivePage := ts;
        Self.BringToFront;
        if it.syn.CanFocus then it.syn.SetFocus;
        Exit;
      end;
    end;
  end;

  BaseName := ExtractFileName(StringReplace(ARemotePath, '/', PathDelim, [rfReplaceAll]));
  if BaseName = '' then BaseName := 'remoto.txt';

  ts := NovoItem();
  it := TItem(ts.Tag);
  it.IsRemote := True;
  it.RemoteHost := AHost;
  it.RemotePort := APort;
  it.RemoteUser := AUser;
  it.RemoteAuthMethod := AAuthMethod;
  it.RemotePassword := APass;
  it.RemoteKeyFile := AKeyFile;
  it.RemotePath := ARemotePath;

  it.AtribuiNome(BaseName);
  it.FileName := BaseName;
  it.DirName := 'SSH://' + AUser + '@' + AHost + ':' + IntToStr(APort);
  it.FileExt := ExtractFileExt(BaseName);
  it.syn.Lines.Text := AContent;
  it.Salvo := True;
  it.syn.Modified := False;

  ts.Caption := '[SSH] ' + BaseName;
  ts.Hint := 'Remoto (SSH): ' + AUser + '@' + AHost + ':' + ARemotePath;
  ts.ShowHint := True;

  ApplyThemeToAll;
  UpdateIDEStatus;
  Self.BringToFront;
  if it.syn.CanFocus then it.syn.SetFocus;
end;

procedure TfrmMNote.miHashFromEditorClick(Sender: TObject);
var
  Kind: TMNoteHashKind;
  SrcText, Digest: string;
  item: TItem;
begin
  Kind := TMNoteHashKind(TMenuItem(Sender).Tag);
  SrcText := '';
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    item := TItem(pgMain.ActivePage.Tag);
    if (item <> nil) and (item.syn <> nil) then
    begin
      if item.syn.SelAvail then
        SrcText := item.syn.SelText
      else
        SrcText := item.syn.Lines.Text;
    end;
  end;
  Digest := ComputeHashString(Kind, SrcText);
  Clipboard.AsText := Digest;
  meResult.Lines.Text := HashKindName(Kind) + ': ' + Digest;
  pnResult.Visible := True;
  MessageHint(HashKindName(Kind) + ' copiado: ' + Digest);
end;

procedure TfrmMNote.miHashFromFileClick(Sender: TObject);
var
  Kind: TMNoteHashKind;
  Dlg: TOpenDialog;
  Digest: string;
begin
  Kind := TMNoteHashKind(TMenuItem(Sender).Tag);
  Dlg := TOpenDialog.Create(Self);
  try
    if Dlg.Execute then
    begin
      Digest := ComputeHashFile(Kind, Dlg.FileName);
      Clipboard.AsText := Digest;
      meResult.Lines.Text := HashKindName(Kind) + ' (' + ExtractFileName(Dlg.FileName) + '): ' + Digest;
      pnResult.Visible := True;
      MessageHint(HashKindName(Kind) + ' copiado: ' + Digest);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TfrmMNote.miHashGeneratorClick(Sender: TObject);
var
  SrcText: string;
  item: TItem;
begin
  SrcText := '';
  if (pgMain <> nil) and (pgMain.ActivePage <> nil) and (pgMain.ActivePage.Tag <> 0) then
  begin
    item := TItem(pgMain.ActivePage.Tag);
    if (item <> nil) and (item.syn <> nil) then
    begin
      if item.syn.SelAvail then
        SrcText := item.syn.SelText
      else
        SrcText := item.syn.Lines.Text;
    end;
  end;
  ShowHashToolsWindow(Self, SrcText);
end;

procedure TfrmMNote.mnfontClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  FontDialog1.Font := syn.Font;

  if FontDialog1.Execute then
  begin
      syn.Font := FontDialog1.Font;
      FSetMain.Font := FontDialog1.Font;
      meChatHist.Font := FontDialog1.Font;
      meCodes.font := FontDialog1.Font;
      mequestion.font := FontDialog1.Font;
      meDialog.font := FontDialog1.Font;
      MudaTodasaFontes();
      FSetMain.SalvaContexto(false);
  end;
end;

procedure TfrmMNote.mnPythonClick(Sender: TObject);
var
   item : TItem;
   syn  : TSynEdit;
begin
  item := TItem(pgMain.Pages[pgMain.ActivePageIndex].Tag);
  syn := item.syn;
  // configurar highlighter Python se desejar
end;

procedure TfrmMNote.mnScriptClick(Sender: TObject);
begin
end;

procedure TfrmMNote.MenuItem6Click(Sender: TObject);
begin
  close;
end;

procedure TfrmMNote.MenuItem8Click(Sender: TObject);
begin
end;

procedure TfrmMNote.MenuItem9Click(Sender: TObject);
begin
  ExecuteCommand('file.save_all', Sender);
end;

procedure TfrmMNote.mnFecharClick(Sender: TObject);
begin
  ExecuteCommand('file.close', Sender);
end;

procedure TfrmMNote.mnPesqItemClick(Sender: TObject);
begin
  ExecuteCommand('edit.find', Sender);
end;

procedure TfrmMNote.mnReplaceItemClick(Sender: TObject);
begin
  ExecuteCommand('edit.replace', Sender);
end;

procedure TfrmMNote.SalvarComo(tb: TTabSheet);
var
  item: TItem;
  syn : TSynEdit;
begin
  item := TItem(tb.Tag);
  syn  := item.syn;

  if item.FileName <> '' then
    SaveDialog1.InitialDir := ExtractFilePath(item.FileName)
  else
    SaveDialog1.InitialDir := ExtractFilePath(Application.ExeName);

  if item.IsMultiCADScript then
    SaveDialog1.DefaultExt := '.mcscript'
  else
    SaveDialog1.DefaultExt := '';

  if SaveDialog1.Execute then
  begin
    item.Savefile(SaveDialog1.FileName);
    item.DirName:= ExtractFileDir(SaveDialog1.FileName);
    item.FileName:=ExtractFileName(SaveDialog1.FileName);
    item.FileExt:= ExtractFileExt(SaveDialog1.FileName);

    tb.Caption := ExtractFileName(SaveDialog1.FileName);

    item.Salvo := False;
    SalvarTab(tb);
    ApplyThemeToAll;
  end;
end;

procedure TfrmMNote.SalvarTab(tb: TTabSheet);
var
  item: TItem;
  syn : TSynEdit;
  fullname, ErrMsg : string;
begin
  item := TItem(tb.Tag);
  syn  := item.syn;

  if item.IsRemote then
  begin
    if SaveRemoteFileOverSSH(item.RemoteHost, item.RemotePort, item.RemoteUser,
         item.RemoteAuthMethod, item.RemotePassword, item.RemoteKeyFile,
         item.RemotePath, syn.Lines.Text, ErrMsg) then
    begin
      item.Salvo := True;
      syn.Modified := False;
      tb.Caption := '[SSH] ' + item.FileName;
      UpdateIDEStatus;
    end
    else
      ShowMessage('Erro ao salvar arquivo remoto (' + item.RemotePath + '): ' + ErrMsg);
    Exit;
  end;

  if( item.FileName = '') then
  begin
    SalvarComo(tb);
    Exit;
  end;
  if(item.DirName='') then
    item.DirName := ExtractFileDir(Application.ExeName);

  //if not item.Salvo then
  //begin
  fullname:= IncludeTrailingPathDelimiter(item.DirName)+item.FileName;
  syn.Lines.SaveToFile(fullname);
  item.Salvo := True;
  //end;
end;

procedure TfrmMNote.mnSalvarClick(Sender: TObject);
begin
  ExecuteCommand('file.save', Sender);
end;

procedure TfrmMNote.mnSalvarComoClick(Sender: TObject);
var
   tb : TTabSheet;
begin
   if (pgMain.ActivePage <> nil) then
   begin
     tb := pgMain.ActivePage;
     SalvarComo(tb);
   end;
end;

procedure TfrmMNote.mnCarregarClick(Sender: TObject);
begin
  ExecuteCommand('file.open', Sender);
end;

procedure TfrmMNote.MenuItem3Click(Sender: TObject);
begin
end;

procedure TfrmMNote.PageControl1Change(Sender: TObject);
begin
end;

procedure TfrmMNote.Panel1Click(Sender: TObject);
begin
end;

procedure TfrmMNote.pgMainChanging(Sender: TObject; var AllowChange: Boolean);
begin
end;

procedure TfrmMNote.pnBottonClick(Sender: TObject);
begin
end;

procedure TfrmMNote.pnChatGPT2Resize(Sender: TObject);
begin
end;

procedure TfrmMNote.ReplaceDialog1Find(Sender: TObject);
begin
end;

procedure TfrmMNote.ReplaceDialog1Replace(Sender: TObject);
var
   tb : TTabSheet;
begin
   if (pgMain.ActivePage <> nil) then
   begin
      tb := pgMain.ActivePage;
      // implementar se quiser replace manual
   end;
end;

procedure TfrmMNote.pntvClick(Sender: TObject);
begin
end;

procedure TfrmMNote.pgMainChange(Sender: TObject);
var
  tb: TTabSheet;
  item: TItem;
begin
  MudaDoc();

  if (frmFolders <> nil) and (pgMain.ActivePage <> nil) then
  begin
    tb := pgMain.ActivePage;
    item := TItem(tb.Tag);
    if (item <> nil) and (item.syn <> nil) then
      frmFolders.AtualizarOutline(item.syn.Lines.Text);
  end;
  UpdateIDEStatus;
end;

procedure TfrmMNote.pgMainMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  TabIndex: Integer;
  R: TRect;
  ImgWidth: Integer;
  TargetPage: TTabSheet;
begin
  if (Button <> mbLeft) or (pgMain = nil) then Exit;

  TabIndex := pgMain.IndexOfTabAt(X, Y);
  if (TabIndex < 0) or (TabIndex >= pgMain.PageCount) then Exit;

  R := pgMain.TabRect(TabIndex);
  ImgWidth := 16;
  if (pgMain.Images <> nil) and (pgMain.Images.Width > 0) then
    ImgWidth := pgMain.Images.Width;

  if (X >= R.Left) and (X <= R.Left + ImgWidth + 14) and
     (Y >= R.Top) and (Y <= R.Bottom) then
  begin
    TargetPage := pgMain.Pages[TabIndex];
    CloseTab(TargetPage);
  end;
end;

procedure TfrmMNote.TabSheet1ContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
begin
end;

procedure TfrmMNote.TabSheet2ContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
begin
end;

procedure TfrmMNote.SyncLastFilesFromTabs;
var
  I: Integer;
  tb: TTabSheet;
  it: TItem;
  Info, FullPath: string;
begin
  if FSetMain = nil then Exit;
  Info := '';
  if pgMain <> nil then
  begin
    for I := 0 to pgMain.PageCount - 1 do
    begin
      tb := pgMain.Pages[I];
      if tb = nil then Continue;
      it := TItem(tb.Tag);
      if (it = nil) or it.IsRemote or (Trim(it.FileName) = '') then Continue;
      FullPath := IncludeTrailingPathDelimiter(it.DirName) + it.FileName;
      if FileExists(FullPath) then
        Info := Info + '"' + FullPath + '" ';
    end;
  end;
  FSetMain.lastfiles := Trim(Info);
end;

procedure TfrmMNote.SalvarWorkspaceState;
var
  i, dirId, fsId, posX, posY, ativa, abaIndex: Integer;
  item: TItem;
  tb: TTabSheet;
  caminhoCompleto: string;
  Q: TZQuery;
begin
  if (dmBase = nil) or (dmBase.zconlocal = nil) or (not dmBase.zconlocal.Connected) then Exit;

  Q := TZQuery.Create(Self);
  try
    Q.Connection := dmBase.zconlocal;
    Q.SQL.Text := 'DELETE FROM workspace_tabs;';
    Q.ExecSQL;

    for i := 0 to pgMain.PageCount - 1 do
    begin
      tb := pgMain.Pages[i];
      if tb = nil then Continue;
      item := TItem(tb.Tag);
      if item = nil then Continue;

      caminhoCompleto := IncludeTrailingPathDelimiter(item.DirName) + item.FileName;
      if (Trim(item.FileName) <> '') and FileExists(caminhoCompleto) then
      begin
        dirId := dmBase.Buscafs_IDpeloDiretorio(item.DirName);
        if dirId <= 0 then
        begin
          dirId := dmBase.EnsureDirUnderParent(dmBase.EnsureRootId, item.DirName, DateTimeToUnix(Now));
        end;

        if dirId > 0 then
        begin
          dmBase.UpsertFile(dirId, item.FileName, caminhoCompleto);
          fsId := dmBase.Buscafs_IDpeloNome(dirId, item.FileName);
        end
        else
          fsId := 0;

        if fsId > 0 then
        begin
          posX := 1;
          posY := 1;
          if item.syn <> nil then
          begin
            posX := item.syn.CaretX;
            posY := item.syn.CaretY;
          end;

          if pgMain.ActivePageIndex = i then
            ativa := 1
          else
            ativa := 0;

          abaIndex := i;

          Q.SQL.Text :=
            'INSERT INTO workspace_tabs (id_fs, pos_x, pos_y, aba_index, ativa) ' +
            'VALUES (:fs, :x, :y, :aba, :act);';
          Q.ParamByName('fs').AsInteger := fsId;
          Q.ParamByName('x').AsInteger := posX;
          Q.ParamByName('y').AsInteger := posY;
          Q.ParamByName('aba').AsInteger := abaIndex;
          Q.ParamByName('act').AsInteger := ativa;
          Q.ExecSQL;
        end;
      end;
    end;
  finally
    Q.Free;
  end;
end;

procedure TfrmMNote.RestaurarWorkspaceState;
var
  Q: TZQuery;
  fsId, posX, posY, ativa, abaIndex, idxActive: Integer;
  caminhoCompleto: string;
  item: TItem;
  tb: TTabSheet;
begin
  if (dmBase = nil) or (dmBase.zconlocal = nil) or (not dmBase.zconlocal.Connected) then Exit;

  while pgMain.PageCount > 0 do
    CloseTab();

  Q := TZQuery.Create(Self);
  try
    Q.Connection := dmBase.zconlocal;
    Q.SQL.Text :=
      'SELECT id_fs, pos_x, pos_y, aba_index, ativa ' +
      'FROM workspace_tabs ' +
      'ORDER BY aba_index ASC;';
    Q.Open;

    idxActive := -1;
    while not Q.EOF do
    begin
      fsId := Q.FieldByName('id_fs').AsInteger;
      posX := Q.FieldByName('pos_x').AsInteger;
      posY := Q.FieldByName('pos_y').AsInteger;
      abaIndex := Q.FieldByName('aba_index').AsInteger;
      ativa := Q.FieldByName('ativa').AsInteger;

      caminhoCompleto := dmBase.ObterCaminhoCompletoFS(fsId);
      if (caminhoCompleto <> '') and FileExists(caminhoCompleto) then
      begin
        if FileLoad(caminhoCompleto) then
        begin
          if pgMain.PageCount > 0 then
          begin
            tb := pgMain.Pages[pgMain.PageCount - 1];
            if tb <> nil then
            begin
              item := TItem(tb.Tag);
              if (item <> nil) and (item.syn <> nil) then
              begin
                item.syn.CaretX := posX;
                item.syn.CaretY := posY;
              end;
            end;
          end;

          if ativa = 1 then
            idxActive := pgMain.PageCount - 1;
        end;
      end;
      Q.Next;
    end;

    if (idxActive >= 0) and (idxActive < pgMain.PageCount) then
      pgMain.ActivePageIndex := idxActive;

  finally
    Q.Free;
  end;
end;

procedure TfrmMNote.TestarPythonConnector;
var
  Py: TMNotePythonService;
  Report, OutLines: TStringList;
begin
  Py := TMNotePythonService.Create(Self);
  Report := TStringList.Create;
  OutLines := TStringList.Create;
  try
    if Py.ExecuteCode(
      'print("MNOTE2_PYTHON_OK")' + LineEnding +
      'x = 10 + 20' + LineEnding +
      'print("x=", x)'
    ) then
    begin
      OutLines.Add('Python executado com sucesso.');
      OutLines.Add(Py.LastOutput);
      OutLines.Add('x = ' + Py.GetVar('x'));
    end
    else
    begin
      Py.GetDiagnosticReport(Report);
      OutLines.Add('Erro no Python Connector:');
      OutLines.Add(Py.LastError);
      OutLines.Add('');
      OutLines.AddStrings(Report);
    end;

    if Assigned(meResult) then
      meResult.Lines.Assign(OutLines);
    if FOutputPanel <> nil then
    begin
      FOutputPanel.SetText(mocPython, OutLines.Text);
      FOutputPanel.Select(mocPython);
    end;
    CommandShowOutput(Self);
  finally
    OutLines.Free;
    Report.Free;
    Py.Free;
  end;
end;

procedure TfrmMNote.DiagnosticoPythonConnector;
var
  Py: TMNotePythonService;
  Report: TStringList;
  Started: Boolean;
begin
  Py := TMNotePythonService.Create(Self);
  Report := TStringList.Create;
  try
    Started := Py.Start;
    Py.GetDiagnosticReport(Report);
    if (not Started) and (Trim(Py.LastError) <> '') then
    begin
      Report.Insert(0, 'Status de inicialização: FALHA - ' + Py.LastError);
      Report.Insert(1, '');
    end
    else if Started then
    begin
      Report.Insert(0, 'Status de inicialização: OK');
      Report.Insert(1, '');
    end;

    if Assigned(meResult) then
      meResult.Lines.Assign(Report);
    if FOutputPanel <> nil then
    begin
      FOutputPanel.SetText(mocPython, Report.Text);
      FOutputPanel.Select(mocPython);
    end;
    CommandShowOutput(Self);
  finally
    Report.Free;
    Py.Free;
  end;
end;

procedure TfrmMNote.miTestarPythonClick(Sender: TObject);
begin
  TestarPythonConnector;
end;

procedure TfrmMNote.miDiagnosticoPythonClick(Sender: TObject);
begin
  DiagnosticoPythonConnector;
end;

end.

