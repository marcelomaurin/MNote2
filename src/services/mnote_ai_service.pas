unit mnote_ai_service;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson, chatgpt, aicodeassistant, aipromptbuilder,
  aimodelregistry, aiagent_memorymap, mnote_service_base, mnote_token_estimator,
  mnote_ai_types, mnote_ai_profile, mnote_ai_router, mnote_ai_bus,
  mnote_ai_session, mnote_ai_actions, mnote_ai_plan_contract;

type
  TMNoteAIState = (aisIdle, aisPreparing, aisSending, aisReceiving,
    aisCompleted, aisFailed, aisCanceled);
  TMNoteAICodeAction = (aicaQuestion, aicaExplain, aicaFindBugs,
    aicaSuggestImprovement, aicaCompletion, aicaRouted, aicaProfileTest,
    aicaApplyImprovement, aicaFixBugs, aicaEvaluate, aicaImageQuestion);

  TMNoteAIStateEvent = procedure(Sender: TObject;
    AState: TMNoteAIState) of object;
  TMNoteAICompletedEvent = procedure(Sender: TObject; ASuccess: Boolean;
    const AResponse, AError: string) of object;
  TMNoteAIProfileCallEvent = function(Sender: TObject; ARole: TMNoteAIRole;
    const AKind, AQuestion, ADeveloperMessage: string; AParentOrder,
    AAttempt: Integer; out AResponse, AError: string): Boolean of object;

  { TMNoteAIService }

  TMNoteAIService = class(TMNoteServiceBase)
  private
    FDefaultClient: TCHATGPT;
    FCodeAssistant: TAICodeAssistant;
    FPromptBuilder: TAIPromptBuilder;
    FModelRegistry: TAIModelRegistry;
    FTokenEstimator: TMNoteTokenEstimator;
    FProfiles: TMNoteAIProfiles;
    FRouter: TMNoteAIRouter;
    FBus: TMNoteAIBus;
    FSession: TMNoteAISession;
    FSessionMemory: TAIAgentMemoryMap;
    FActionExecutor: TMNoteAIActionExecutor;
    FProjectRoot: string;
    FDatabaseDictionaryCache: string;
    FPendingRequestKind: TMNoteAIRequestKind;
    FPendingProfileRole: TMNoteAIRole;
    FProfilesFileName: string;
    FProfileDefaultsPending: Boolean;
    FMainProfile: TMNoteAIProfile;
    FUseMainProfile: Boolean;
    FMainContextKey: string;
    FMainContextValue: Integer;
    FWorker: TThread;
    FSilentWorker: Boolean;
    FSilentSuccess: Boolean;
    FSilentResponse: string;
    FSilentError: string;
    FState: TMNoteAIState;
    FCancelRequested: Boolean;
    FChatHistory: string;
    FImageFile: string;
    FHistorySummaryKey: string;
    FHistorySummary: string;
    FLastJSON: string;
    FLastTracedDevMsg: string;
    FLastURL: string;
    FOnStateChanged: TMNoteAIStateEvent;
    FOnCompleted: TMNoteAICompletedEvent;
    FOnSessionChanged: TNotifyEvent;
    FOnActionConfirm: TMNoteAIActionConfirmEvent;
    FOnProfileCall: TMNoteAIProfileCallEvent;
    FOnIDECommand: TMNoteAIIDECommandEvent;
    FPendingIDECommand: string;
    FPendingIDEParameters: string;
    FPendingIDEResult: string;
    FPendingIDEError: string;
    FPendingIDESuccess: Boolean;
    FPendingActionDescriptor: TMNoteAIActionDescriptor;
    FPendingActionParameters: TJSONObject;
    FPendingActionAllowed: Boolean;
    FPendingActionReason: string;
    function TraceDevMessage(const ADeveloperMessage: string): string;
    procedure ConfigureClient(AClient: TCHATGPT);
    procedure SetState(AState: TMNoteAIState);
    function ExecuteQuestion(const AQuestion, ADeveloperMessage: string;
      out AResponse: string): Boolean;
    function ExecuteCodeAction(AAction: TMNoteAICodeAction;
      const ACode, ADeveloperMessage: string; out AResponse: string): Boolean;
    function ThinkDirective(AProfile: TMNoteAIProfile): string;
    function BuildConversationContext(const AInput: string): string;
    function DecideTaskSplit(const AInput, ATriageJSON: string;
      out AReason, ASuggestedTasks: string): Boolean;
    function IsRoleAvailable(ARole: TMNoteAIRole): Boolean;
    function ClassifySpecialtyWithMainAI(const AText, ATriageJSON: string;
      out ARole: TMNoteAIRole; out AReason: string): Boolean;
    function ResolveTargetRole(const AText, ATriageJSON: string;
      AIsTask: Boolean; ADefaultRole: TMNoteAIRole): TMNoteAIRole;
    function ExecuteEvaluation(out AResponse, AError: string): Boolean;
    function ExecuteImageQuestion(const AQuestion, ADeveloperMessage: string;
      out AResponse, AError: string): Boolean;
    function ExecuteRouted(AKind: TMNoteAIRequestKind; const AInput,
      ADeveloperMessage: string; out AResponse: string): Boolean;
    function ExecuteProfileCall(ARole: TMNoteAIRole; const AKind,
      AQuestion, ADeveloperMessage: string; AParentOrder, AAttempt: Integer;
      out AResponse, AError: string): Boolean;
    function ExecuteWithPolicy(ARole: TMNoteAIRole; const AKind,
      AQuestion, ADeveloperMessage: string; AParentOrder: Integer;
      out AResponse, AError: string): Boolean;
    function ExecuteWithTools(ARole: TMNoteAIRole; const AKind,
      AQuestion, ADeveloperMessage: string; AParentOrder: Integer;
      out AResponse, AError: string;
      AReadOnlyOnly: Boolean = False): Boolean;
    function IsActionRequest(const AResponse: string;
      out AActionName, AActionJSON: string): Boolean;
    function ExtractActionEnvelope(const AResponse: string;
      out AActionJSON: string): Boolean;
    function BuildToolContinuationPrompt(ARole: TMNoteAIRole;
      const AOriginalQuestion, ACatalog: string; AEvidence: TStringList;
      var AOmittedEvidence: Integer; out APrompt, AError: string): Boolean;
    function ExecuteContextualCodeAction(AAction: TMNoteAICodeAction;
      const ACode, ADeveloperMessage: string;
      out AResponse, AError: string): Boolean;
    function ValidateRecovery(const AJSON: string; out AOutput,
      ADiagnostic, AError: string): Boolean;
    function ValidateTriage(const AJSON: string; out AConfidence: Double;
      out ANeedsContext: Boolean; out AError: string): Boolean;
    function ExecuteTriage(const AInput, ADeveloperMessage: string;
      out AOutput: string; out AConfidence: Double;
      out ANeedsContext: Boolean; out AError: string): Boolean;
    function ExecutePlanning(const AInput, ADeveloperMessage: string;
      out AOutput, AError: string): Boolean;
    function ExecutorConfirm(Sender: TObject;
      ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject;
      out AReason: string): Boolean;
    function ExecutorDictionary(Sender: TObject; out AJSON,
      AError: string): Boolean;
    procedure SyncActionConfirmation;
    function ExecutorIDECommand(Sender: TObject; const ACommand,
      AParametersJSON: string; out AResultJSON, AError: string): Boolean;
    procedure SyncIDECommand;
    procedure AttachExecutor;
    procedure ConfigureProfile(AProfile: TMNoteAIProfile);
    procedure NotifySessionChanged;
    procedure WorkerFinished(AWorker: TObject);
    function GetConfiguredContextLimit: Integer;
    function MainModelName: string;
    function MainContextWindow: Integer;
    function PrepareMainProfile: Boolean;
    function ActiveProfile(ARole: TMNoteAIRole): TMNoteAIProfile;
    procedure CalibrateFromUsage(const AInput, ADeveloperMessage,
      ARawJSON: string);
  public
    constructor Create;
    destructor Destroy; override;
    function DefaultClient: TCHATGPT;
    function LibraryVersion: string;
    function SendQuestion(const AQuestion, ADeveloperMessage: string;
      out AResponse: string): Boolean;
    { Igual a SendQuestion, mas executa em thread e mantém a interface viva
      (processa mensagens) até a resposta chegar. Não dispara OnCompleted. }
    function SendQuestionPumped(const AQuestion, ADeveloperMessage: string;
      out AResponse: string): Boolean;
    function SendProfileQuestion(ARole: TMNoteAIRole;
      const AQuestion, ADeveloperMessage: string; out AResponse: string): Boolean;
    function SendAsync(const AQuestion, ADeveloperMessage: string): Boolean;
    function SendRoutedAsync(AKind: TMNoteAIRequestKind; const AQuestion,
      ADeveloperMessage: string): Boolean;
    function SendProfileTestAsync(ARole: TMNoteAIRole): Boolean;
    { Bateria fixa de pedidos para medir o modelo da IA principal. }
    function SendEvaluationAsync: Boolean;
    { Pergunta sobre uma imagem (perfil Imagem; modelo com visão). }
    function SendImageQuestionAsync(const AQuestion, AImageFile: string): Boolean;
    function SendCodeActionAsync(AAction: TMNoteAICodeAction;
      const ACode, ADeveloperMessage: string): Boolean;
    function ExecuteToolRequest(ARole: TMNoteAIRole; const AKind,
      AQuestion, ADeveloperMessage: string; out AResponse,
      AError: string; AReadOnlyOnly: Boolean = False): Boolean;
    procedure Cancel;
    procedure WaitFor;
    function IsBusy: Boolean;
    function StateName: string;
    function BuildPrompt(const ARole, AObjective, ARestrictions,
      AContext, AOutputContract: string): string;
    function EstimateContext(const AText: string): TMNoteTokenEstimate;
    procedure GetProviders(AList: TStrings);
    function SaveProfiles(out AError: string): Boolean;
    function ReloadProfiles(out AError: string): Boolean;
    function Profile(ARole: TMNoteAIRole): TMNoteAIProfile;
    procedure EnsureProfileDefaults;
    procedure SetProjectRoot(const ARootPath: string);
    procedure SetDatabaseDictionaryCache(const AJSON: string);
    { Usado pela IDE quando a própria IA gera o dicionário durante um pedido
      (executado na thread da interface enquanto o agente aguarda). }
    procedure StoreDatabaseDictionaryFromAgent(const AJSON: string);
    procedure ClearSession;
    property State: TMNoteAIState read FState;
    property LastJSON: string read FLastJSON;
    property LastURL: string read FLastURL;
    property Profiles: TMNoteAIProfiles read FProfiles;
    property Router: TMNoteAIRouter read FRouter;
    property Bus: TMNoteAIBus read FBus;
    property Session: TMNoteAISession read FSession;
    property SessionMemory: TAIAgentMemoryMap read FSessionMemory;
    property ProjectRoot: string read FProjectRoot;
    { Histórico completo do chat; as partes antigas são resumidas pela IA. }
    property ChatHistory: string read FChatHistory write FChatHistory;
    property ProfilesFileName: string read FProfilesFileName;
    property OnStateChanged: TMNoteAIStateEvent read FOnStateChanged
      write FOnStateChanged;
    property OnCompleted: TMNoteAICompletedEvent read FOnCompleted
      write FOnCompleted;
    property OnSessionChanged: TNotifyEvent read FOnSessionChanged
      write FOnSessionChanged;
    property OnActionConfirm: TMNoteAIActionConfirmEvent read FOnActionConfirm
      write FOnActionConfirm;
    property OnProfileCall: TMNoteAIProfileCallEvent read FOnProfileCall
      write FOnProfileCall;
    { Executado na thread da interface: a IDE realiza o comando pedido pela IA
      (abrir arquivo, criar projeto, tarefas...). }
    property OnIDECommand: TMNoteAIIDECommandEvent read FOnIDECommand
      write FOnIDECommand;
  end;

procedure InitializeMNoteAIService;
procedure FinalizeMNoteAIService;
function MNoteAI: TMNoteAIService;
function MNoteAIStateName(AState: TMNoteAIState): string;
{ Texto digitado pelo usuário dentro do prompt montado pela IDE
  (bloco "PEDIDO DO USUÁRIO:"); sem o bloco, devolve a entrada inteira. }
function MNoteAIUserRequest(const AInput: string): string;
{ True para saudação/agradecimento curto ("oi", "bom dia", "obrigado"):
  responder em texto, sem ciclo de ferramentas. }
function MNoteAIIsSmallTalk(const AInput: string): Boolean;

implementation

uses
  Forms, jsonparser, LazUTF8, StrUtils, aiagent_flowevents, setmain, mnote_chatgpt_config,
  mnote_prompt_builder, mnote_token_usage, mnote_ai_profile_defaults,
  mnote_ai_trace, Math, mnote_ai_backup, fphttpclient, opensslsockets,
  base64, mnote_ai_extra_actions;

procedure TraceAI(ALevel: TMNoteAITraceLevel; const AMethod, AEvent,
  ASummary: string; const AData: string = '');
begin
  AITraceLog(ALevel, 'AIService.' + AMethod, AEvent, ASummary, AData);
end;

function CodeActionName(AAction: TMNoteAICodeAction): string;
begin
  case AAction of
    aicaQuestion: Result := 'question';
    aicaExplain: Result := 'explain';
    aicaFindBugs: Result := 'find_bugs';
    aicaSuggestImprovement: Result := 'suggest_improvement';
    aicaCompletion: Result := 'completion';
    aicaRouted: Result := 'routed';
    aicaProfileTest: Result := 'profile_test';
    aicaApplyImprovement: Result := 'apply_improvement';
    aicaFixBugs: Result := 'fix_bugs';
    aicaEvaluate: Result := 'evaluate';
    aicaImageQuestion: Result := 'image_question';
  else
    Result := 'unknown';
  end;
end;

function MainModelName: string;
begin
  Result := '';
  if FSetMain = nil then Exit;
  case FSetMain.Provider of
    1: Result := FSetMain.ModelOpenRouter;
    2: Result := FSetMain.ModelCerebras;
    3: Result := FSetMain.ModelLocal;
    4: Result := FSetMain.ModelGemini;
    else Result := FSetMain.ModelOpenAI;
  end;
end;

function MainProviderName: string;
begin
  if FSetMain = nil then Result := '(sem configuração)'
  else Result := AITraceProviderName(FSetMain.Provider);
end;

type
  { TMNoteAIWorker }

  TMNoteAIWorker = class(TThread)
  private
    FService: TMNoteAIService;
    FAction: TMNoteAICodeAction;
    FInput: string;
    FDeveloperMessage: string;
    FResponse: string;
    FError: string;
    FSuccess: Boolean;
    procedure SyncSending;
    procedure SyncReceiving;
    procedure SyncFinished;
  protected
    procedure Execute; override;
  public
    constructor Create(AService: TMNoteAIService;
      AAction: TMNoteAICodeAction; const AInput,
      ADeveloperMessage: string);
  end;

var
  FAIService: TMNoteAIService = nil;

function MNoteAIUserRequest(const AInput: string): string;
var
  Mark, S: string;
  P: Integer;
begin
  Mark := 'PEDIDO DO USUÁRIO:';
  S := StringReplace(AInput, #13#10, #10, [rfReplaceAll]);
  P := Pos(Mark, S);
  if P > 0 then
  begin
    S := Copy(S, P + Length(Mark), MaxInt);
    S := TrimLeft(S);
    P := Pos(#10#10, S);
    if P > 0 then S := Copy(S, 1, P - 1);
  end;
  Result := Trim(S);
end;

function MNoteAIIsSmallTalk(const AInput: string): Boolean;
const
  SmallTalkWords: array[0..43] of string = (
    'oi', 'oie', 'ola', 'olá', 'opa', 'eai', 'eaí', 'e', 'ai', 'aí',
    'bom', 'boa', 'dia', 'tarde', 'noite', 'tudo', 'bem', 'td', 'como',
    'vai', 'voce', 'você', 'vc', 'esta', 'está', 'tranquilo', 'obrigado',
    'obrigada', 'obg', 'valeu', 'vlw', 'tchau', 'até', 'ate', 'logo',
    'mais', 'hello', 'hi', 'hey', 'thanks', 'thank', 'you', 'muito', 'ia');
var
  S, W: string;
  Words: TStringList;
  I, J: Integer;
  Known: Boolean;
begin
  Result := False;
  S := LowerCase(MNoteAIUserRequest(AInput));
  if (S = '') or (Length(S) > 60) then Exit;
  for I := 1 to Length(S) do
    if S[I] in [',', '.', '!', '?', ';', ':', '-', '~', #9, #10, #13] then
      S[I] := ' ';
  Words := TStringList.Create;
  try
    Words.Delimiter := ' ';
    Words.StrictDelimiter := True;
    Words.DelimitedText := S;
    for I := Words.Count - 1 downto 0 do
      if Trim(Words[I]) = '' then Words.Delete(I);
    if (Words.Count = 0) or (Words.Count > 6) then Exit;
    for I := 0 to Words.Count - 1 do
    begin
      W := Words[I];
      Known := False;
      for J := Low(SmallTalkWords) to High(SmallTalkWords) do
        if W = SmallTalkWords[J] then
        begin
          Known := True;
          Break;
        end;
      if not Known then Exit;
    end;
    Result := True;
  finally
    Words.Free;
  end;
end;

function MNoteAIStateName(AState: TMNoteAIState): string;
begin
  case AState of
    aisPreparing: Result := 'Preparing';
    aisSending: Result := 'Sending';
    aisReceiving: Result := 'Receiving';
    aisCompleted: Result := 'Completed';
    aisFailed: Result := 'Failed';
    aisCanceled: Result := 'Canceled';
    else Result := 'Idle';
  end;
end;

constructor TMNoteAIWorker.Create(AService: TMNoteAIService;
  AAction: TMNoteAICodeAction; const AInput, ADeveloperMessage: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FService := AService;
  FAction := AAction;
  FInput := AInput;
  FDeveloperMessage := ADeveloperMessage;
end;

procedure TMNoteAIWorker.SyncSending;
begin
  if not Terminated then FService.SetState(aisSending);
end;

procedure TMNoteAIWorker.SyncReceiving;
begin
  if not Terminated then FService.SetState(aisReceiving);
end;

procedure TMNoteAIWorker.SyncFinished;
begin
  FService.WorkerFinished(Self);
end;

procedure TMNoteAIWorker.Execute;
var
  StartedAt: QWord;
begin
  StartedAt := GetTickCount64;
  TraceAI(atlInfo, 'Worker.Execute', 'Thread iniciada',
    'Ação ' + CodeActionName(FAction) + ' em execução fora da UI.');
  Synchronize(@SyncSending);
  if Terminated then
  begin
    TraceAI(atlWarning, 'Worker.Execute', 'Thread interrompida',
      'Cancelada antes de iniciar a chamada.');
    Synchronize(@SyncFinished);
    Exit;
  end;
  try
    if FAction = aicaQuestion then
      FSuccess := FService.ExecuteQuestion(FInput, FDeveloperMessage,
        FResponse)
    else
      FSuccess := FService.ExecuteCodeAction(FAction, FInput,
        FDeveloperMessage, FResponse);
    FError := FService.LastError;
  except
    on E: Exception do
    begin
      FSuccess := False;
      FError := E.Message;
      TraceAI(atlError, 'Worker.Execute', 'Exceção na thread',
        E.ClassName + ': ' + E.Message);
    end;
  end;
  if FSuccess then
    TraceAI(atlInfo, 'Worker.Execute', 'Thread concluída',
      Format('Sucesso em %d ms; resposta com %d caracteres.',
        [GetTickCount64 - StartedAt, Length(FResponse)]))
  else
    TraceAI(atlError, 'Worker.Execute', 'Thread concluída com falha',
      Format('Falha em %d ms: %s', [GetTickCount64 - StartedAt, FError]));
  Synchronize(@SyncReceiving);
  Synchronize(@SyncFinished);
end;

constructor TMNoteAIService.Create;
var
  ConfigError: string;
begin
  inherited Create;
  FDefaultClient := TCHATGPT.Create(nil);
  FCodeAssistant := TAICodeAssistant.Create(nil);
  FCodeAssistant.ChatGPT := FDefaultClient;
  FPromptBuilder := TAIPromptBuilder.Create(nil);
  FModelRegistry := TAIModelRegistry.Create(nil);
  FTokenEstimator := TMNoteTokenEstimator.Create;
  FProfiles := TMNoteAIProfiles.Create;
  FMainProfile := TMNoteAIProfile.Create(airLightWork);
  FRouter := TMNoteAIRouter.Create;
  FBus := TMNoteAIBus.Create;
  FSession := TMNoteAISession.Create;
  FSessionMemory := TAIAgentMemoryMap.Create(nil);
  FSessionMemory.FlowName := 'MNote2/MultiAI';
  FSessionMemory.StoreFullPrompt := False;
  FSessionMemory.StoreFullResponse := False;
  FSessionMemory.RedactSensitiveData := True;
  FProjectRoot := GetCurrentDir;
  FActionExecutor := TMNoteAIActionExecutor.Create(FProjectRoot);
  AttachExecutor;
  FProfilesFileName := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
    'mnote_ai.json';
  FProfileDefaultsPending := not FileExists(FProfilesFileName);
  FProfiles.LoadFromFile(FProfilesFileName, ConfigError);
  FRouter.MaxCalls := FProfiles.MaxCalls;
  FRouter.MaxEstimatedTokens := FProfiles.MaxEstimatedTokens;
  FState := aisIdle;
end;

destructor TMNoteAIService.Destroy;
begin
  FOnCompleted := nil;
  FOnStateChanged := nil;
  FOnSessionChanged := nil;
  FOnActionConfirm := nil;
  Cancel;
  WaitFor;
  FActionExecutor.Free;
  FSessionMemory.Free;
  FSession.Free;
  FBus.Free;
  FRouter.Free;
  FProfiles.Free;
  FMainProfile.Free;
  FTokenEstimator.Free;
  FModelRegistry.Free;
  FPromptBuilder.Free;
  FCodeAssistant.Free;
  FDefaultClient.Free;
  inherited Destroy;
end;

procedure TMNoteAIService.ConfigureClient(AClient: TCHATGPT);
var
  ConfiguredModel: string;
begin
  ClearError;
  if FSetMain = nil then
  begin
    SetError('A configuração principal ainda não foi inicializada.');
    Exit;
  end;
  case FSetMain.Provider of
    1: ConfiguredModel := FSetMain.ModelOpenRouter;
    2: ConfiguredModel := FSetMain.ModelCerebras;
    3: ConfiguredModel := FSetMain.ModelLocal;
    4: ConfiguredModel := FSetMain.ModelGemini;
    else ConfiguredModel := FSetMain.ModelOpenAI;
  end;
  if Trim(ConfiguredModel) <> '' then
    FModelRegistry.ApplyModel(ConfiguredModel, AClient);
  ConfiguraChatGPTPorSetMain(AClient);
end;

procedure TMNoteAIService.SetState(AState: TMNoteAIState);
begin
  if FState = AState then Exit;
  TraceAI(atlState, 'SetState', 'Mudança de estado',
    MNoteAIStateName(FState) + ' → ' + MNoteAIStateName(AState));
  FState := AState;
  if Assigned(FOnStateChanged) then FOnStateChanged(Self, FState);
end;

function TMNoteAIService.DefaultClient: TCHATGPT;
begin
  ConfigureClient(FDefaultClient);
  if LastError <> '' then Result := nil else Result := FDefaultClient;
end;

function TMNoteAIService.LibraryVersion: string;
begin
  Result := FDefaultClient.VersaoBiblioteca;
end;

procedure TMNoteAIService.CalibrateFromUsage(const AInput,
  ADeveloperMessage, ARawJSON: string);
var
  ActualTokens: Integer;
  UsageField, MeasuredInput: string;
begin
  if not TMNoteTokenUsage.ExtractPromptTokens(ARawJSON, ActualTokens,
    UsageField) then Exit;
  MeasuredInput := ADeveloperMessage + LineEnding + AInput;
  FTokenEstimator.Calibrate(UTF8Length(MeasuredInput), ActualTokens);
end;

function TMNoteAIService.ExecuteQuestion(const AQuestion,
  ADeveloperMessage: string; out AResponse: string): Boolean;
var
  Chat: TCHATGPT;
  MemoryStep: TAIAgentMemoryMapItem;
  StartedAt: QWord;
begin
  Result := False;
  AResponse := '';
  FLastJSON := '';
  FLastURL := '';
  Chat := DefaultClient;
  if Chat = nil then
  begin
    TraceAI(atlError, 'ExecuteQuestion', 'Cliente indisponível', LastError);
    Exit;
  end;
  TraceAI(atlRequest, 'ExecuteQuestion', 'Chamada direta ao provedor',
    MainProviderName + ' / ' + MainModelName + ' • ' + AITraceShort(AQuestion),
    AITraceKV(['provedor', MainProviderName, 'modelo', MainModelName,
      'tokens_estimados', IntToStr(FTokenEstimator.Estimate(
        ADeveloperMessage + LineEnding + AQuestion, 0).TotalWithMargin)]) +
    AITraceBlock('MENSAGEM DE DESENVOLVEDOR', ADeveloperMessage) +
    AITraceBlock('PERGUNTA', AQuestion));
  StartedAt := GetTickCount64;
  if not SameText(FSessionMemory.FlowName, 'MNote2/Chat') then
    FSessionMemory.StartFlow(AQuestion, 'MNote2/Chat', '', 'IDE');
  MemoryStep := FSessionMemory.BeginAgentStep('Conversa',
    tamCustom, AQuestion, ADeveloperMessage,
    FSessionMemory.CurrentOrder);
  Chat.Dev := ADeveloperMessage;
  Result := Chat.SendQuestion(AQuestion);
  FLastJSON := Chat.LastJSON;
  FLastURL := Chat.LastURL;
  CalibrateFromUsage(AQuestion, ADeveloperMessage, FLastJSON);
  AResponse := MNoteAIStripThinking(Chat.Response);
  if Result then
    TraceAI(atlResponse, 'ExecuteQuestion', 'Resposta do provedor',
      Format('%d ms • %d caracteres • ', [GetTickCount64 - StartedAt,
        Length(AResponse)]) + AITraceShort(AResponse),
      AITraceKV(['url', FLastURL, 'latencia_ms',
        IntToStr(GetTickCount64 - StartedAt)]) +
      AITraceBlock('RESPOSTA', AResponse) +
      AITraceBlock('JSON BRUTO DO PROVEDOR', FLastJSON))
  else
    TraceAI(atlError, 'ExecuteQuestion', 'Falha do provedor',
      Chat.LastError, AITraceKV(['url', FLastURL, 'latencia_ms',
        IntToStr(GetTickCount64 - StartedAt)]) +
      AITraceBlock('RESPOSTA PARCIAL', AResponse) +
      AITraceBlock('JSON BRUTO DO PROVEDOR', FLastJSON));
  if Result then
  begin
    FSessionMemory.EndAgentStep(MemoryStep, 'Resposta recebida',
      'Conversa concluída pelo provedor configurado', 'answer', AResponse,
      Copy(AResponse, 1, 500));
    ClearError;
  end
  else if Trim(Chat.LastError) <> '' then
  begin
    FSessionMemory.EndAgentStep(MemoryStep, 'Falha na conversa',
      Chat.LastError, 'none', AResponse, '');
    SetError(Chat.LastError);
  end
  else
  begin
    FSessionMemory.EndAgentStep(MemoryStep, 'Falha na conversa',
      'O provedor não retornou uma resposta válida.', 'none', AResponse, '');
    SetError('O provider de IA não retornou uma resposta válida.');
  end;
  if FWorker <> nil then TThread.Synchronize(FWorker, @NotifySessionChanged)
  else NotifySessionChanged;
end;

function TMNoteAIService.ExecuteCodeAction(AAction: TMNoteAICodeAction;
  const ACode, ADeveloperMessage: string; out AResponse: string): Boolean;
var
  Prompt: string;
begin
  Result := False;
  AResponse := '';
  TraceAI(atlInfo, 'ExecuteCodeAction', 'Despacho da ação',
    'Ação: ' + CodeActionName(AAction));
  { Cada pedido é um lote de cópias de segurança ("Desfazer alterações da IA"). }
  MNoteAIBackupBegin(CodeActionName(AAction) + ': ' +
    AITraceShort(StringReplace(ACode, #10, ' ', [rfReplaceAll]), 80));
  FRouter.MaxCalls := FProfiles.MaxCalls;
  FRouter.MaxEstimatedTokens := FProfiles.MaxEstimatedTokens;
  FRouter.MaxDurationMS := Cardinal(Max(30, FProfiles.AgentMaxDurationMinutes)) *
    60 * 1000;
  ConfigureClient(FDefaultClient);
  if LastError <> '' then
  begin
    TraceAI(atlError, 'ExecuteCodeAction', 'Configuração do cliente falhou',
      LastError);
    Exit;
  end;
  FDefaultClient.Dev := ADeveloperMessage;
  MNoteAISetWebAllowedDomains(FProfiles.WebAllowedDomains.CommaText);
  if (FSetMain <> nil) and (FSetMain.Provider = 3) then
    MNoteAISetEmbeddingEndpoint(FSetMain.IPLocalIA, MainModelName)
  else
    MNoteAISetEmbeddingEndpoint('', '');
  try
    case AAction of
      aicaEvaluate:
        begin
          Result := ExecuteEvaluation(AResponse, Prompt);
          if Result then ClearError else SetError(Prompt);
          Exit;
        end;
      aicaImageQuestion:
        begin
          Result := ExecuteImageQuestion(ACode, ADeveloperMessage, AResponse,
            Prompt);
          if Result then ClearError else SetError(Prompt);
          Exit;
        end;
      aicaRouted:
        begin
          Result := ExecuteRouted(FPendingRequestKind, ACode,
            ADeveloperMessage, AResponse);
          Exit;
        end;
      aicaProfileTest:
        begin
          FreeAndNil(FSession);
          FSession := TMNoteAISession.Create;
          FRouter.BeginSession;
          FSessionMemory.StartFlow('Teste real de perfil', 'MNote2/ProfileTest',
            '', 'Configuração');
          Result := ExecuteWithPolicy(FPendingProfileRole, 'profile_test',
            ACode, ADeveloperMessage, 0, AResponse, Prompt);
          if not Result then SetError(Prompt);
          Exit;
        end;
      aicaExplain, aicaFindBugs, aicaSuggestImprovement,
      aicaApplyImprovement, aicaFixBugs:
        begin
          Result := ExecuteContextualCodeAction(AAction, ACode,
            ADeveloperMessage, AResponse, Prompt);
          if Result then ClearError else SetError(Prompt);
          Exit;
        end;
      aicaCompletion:
        begin
          Prompt := BuildPrompt('assistente de conclusão de código',
            'sugerir somente a continuação imediata do código',
            'não repetir o código recebido; não usar markdown; não alterar arquivos',
            ACode, 'texto puro contendo apenas a continuação');
          Result := ExecuteQuestion(Prompt, ADeveloperMessage, AResponse);
          Exit;
        end;
      else
        Exit(ExecuteQuestion(ACode, ADeveloperMessage, AResponse));
    end;
    Result := FCodeAssistant.LastSuccess;
    if Result then ClearError else SetError(FCodeAssistant.LastError);
    FLastJSON := FDefaultClient.LastJSON;
    FLastURL := FDefaultClient.LastURL;
  except
    on E: Exception do
    begin
      TraceAI(atlError, 'ExecuteCodeAction', 'Exceção', E.Message);
      SetError(E.Message);
    end;
  end;
end;

function TMNoteAIService.ExecuteContextualCodeAction(
  AAction: TMNoteAICodeAction; const ACode, ADeveloperMessage: string;
  out AResponse, AError: string): Boolean;
var
  Objective, KindName, RelativePath, TargetUnitName, DependencyResult,
  DiagnosticResult, Catalog, Payload, FullPayload, WorkPrompt,
  BasePrompt, ActionRequest: string;
  InputBudget, PayloadBudget, OmittedLines, ParentOrder: Integer;
  ParametersObject: TJSONObject;
  ActionStep: TMNoteAISessionStep;
  StartedAt: QWord;
  Applying: Boolean;

  function MetadataValue(const AName: string): string;
  var
    Lines: TStringList;
    I: Integer;
  begin
    Result := '';
    Lines := TStringList.Create;
    try
      Lines.Text := StringReplace(ADeveloperMessage, #13#10, #10,
        [rfReplaceAll]);
      for I := 0 to Lines.Count - 1 do
        if Pos(LowerCase(AName) + ':', LowerCase(Trim(Lines[I]))) = 1 then
          Exit(Trim(Copy(Trim(Lines[I]), Length(AName) + 2, MaxInt)));
    finally
      Lines.Free;
    end;
  end;

  function ExecutePrecontextAction(const AName: string;
    AParameters: TJSONObject; out AResult: string): Boolean;
  var
    LocalRequest: TJSONObject;
    LocalError, LocalFingerprint: string;
  begin
    LocalRequest := TJSONObject.Create;
    try
      LocalRequest.Add('action', AName);
      LocalRequest.Add('parameters', AParameters);
      ActionRequest := LocalRequest.AsJSON;
    finally
      LocalRequest.Free;
    end;
    LocalFingerprint := FRouter.StepFingerprint(airLightWork,
      ActionRequest, aieNone);
    ActionStep := FSession.AddStep(airLightWork,
      'tool:' + AName + ':precontext', ParentOrder,
      FTokenEstimator.Estimate(ActionRequest, 0).TotalWithMargin,
      0, 0, 1, ActionRequest, LocalFingerprint);
    StartedAt := GetTickCount64;
    Result := FActionExecutor.ExecuteRequest(ActionRequest, airLightWork,
      AResult, LocalError);
    if Result then
      TraceAI(atlTool, 'ExecuteContextualCodeAction', 'Pré-contexto: ' + AName,
        Format('OK em %d ms • %d caracteres', [GetTickCount64 - StartedAt,
          Length(AResult)]), AITraceBlock('REQUISIÇÃO', ActionRequest) +
        AITraceBlock('RESULTADO', AResult))
    else
      TraceAI(atlWarning, 'ExecuteContextualCodeAction',
        'Pré-contexto falhou: ' + AName, LocalError,
        AITraceBlock('REQUISIÇÃO', ActionRequest) +
        AITraceBlock('RESULTADO', AResult));
    if Result then
      FSession.FinishStep(ActionStep, 'completed', AResult, '',
        GetTickCount64 - StartedAt)
    else
      FSession.FinishStep(ActionStep, 'failed', AResult, LocalError,
        GetTickCount64 - StartedAt);
    ParentOrder := ActionStep.Order;
  end;

  function MakePrompt(const APayload: string): string;
  begin
    if Applying then
      Result := BuildPrompt('Trabalho Leve', Objective,
        'APLICAR as alterações no arquivo usando ReplaceInFile (old_text copiado EXATAMENTE do arquivo, com contexto suficiente para ser único) ou WriteFile com o conteúdo completo; ler o arquivo com ReadFile antes de alterar; uma ação JSON por resposta; manter estilo, indentação e quebras de linha; não alterar o que não foi pedido; em projeto compilável, usar Compile depois de alterar e corrigir os erros que surgirem; ao terminar, responder com um resumo das alterações (arquivo, o que mudou e por quê)',
        APayload + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 + Catalog,
        'alterações aplicadas no arquivo e resumo final verificável')
    else
      Result := BuildPrompt('Trabalho Leve', Objective,
        'somente analisar; não modificar arquivos; não executar comandos; usar apenas ferramentas de leitura',
        APayload + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 + Catalog,
        'resposta técnica verificável, indicando evidências e incertezas');
  end;
begin
  Result := False;
  AResponse := '';
  AError := '';
  Applying := AAction in [aicaApplyImprovement, aicaFixBugs];
  case AAction of
    aicaExplain:
      begin Objective := 'explicar o código e suas relações relevantes';
        KindName := 'code_explain'; end;
    aicaFindBugs:
      begin Objective := 'localizar bugs no código usando evidências do projeto';
        KindName := 'code_find_bugs'; end;
    aicaSuggestImprovement:
      begin Objective := 'sugerir melhorias sem aplicar alterações';
        KindName := 'code_improve'; end;
    aicaApplyImprovement:
      begin Objective := 'implementar no arquivo a melhoria pedida (ou a sugestão anterior informada no contexto), fazendo os ajustes necessários no código';
        KindName := 'code_apply_improvement'; end;
    aicaFixBugs:
      begin Objective := 'localizar e CORRIGIR no arquivo os bugs e erros de compilação do código, aplicando as correções';
        KindName := 'code_fix_bugs'; end;
  else
    begin AError := 'Ação de código contextual não suportada.'; Exit; end;
  end;

  FreeAndNil(FSession);
  FSession := TMNoteAISession.Create;
  FRouter.BeginSession;
  FSessionMemory.StartFlow(Objective, 'MNote2/CodeAnalysis', '', 'IDE');
  ParentOrder := 0;
  RelativePath := MetadataValue('arquivo_relativo');
  if (RelativePath <> '') and (RelativePath <> '(não salvo)') then
    TargetUnitName := ChangeFileExt(ExtractFileName(RelativePath), '')
  else
    TargetUnitName := '';

  ParametersObject := TJSONObject.Create;
  if (RelativePath <> '') and (RelativePath <> '(não salvo)') then
    ParametersObject.Add('path_contains', RelativePath);
  ExecutePrecontextAction('BuildDiagnostics', ParametersObject,
    DiagnosticResult);

  if TargetUnitName <> '' then
  begin
    ParametersObject := TJSONObject.Create;
    ParametersObject.Add('unit_name', TargetUnitName);
    ParametersObject.Add('direction', 'both');
    ExecutePrecontextAction('DependencyGraph', ParametersObject,
      DependencyResult);
  end
  else
    DependencyResult := '{"ok":true,"data":{"edges":[]}}';

  Catalog := FActionExecutor.DescribeActionsFor('', not Applying);
  FullPayload := 'CONTEXTO DO EDITOR:'#10 + ADeveloperMessage + #10#10 +
    'CÓDIGO/SELEÇÃO:'#10 + ACode + #10#10 +
    'DEPENDÊNCIAS DIRETAS:'#10 + DependencyResult + #10#10 +
    'DIAGNÓSTICOS DO ÚLTIMO BUILD:'#10 + DiagnosticResult;
  InputBudget := FProfiles.Profile(airLightWork).Config.InputBudget;
  BasePrompt := MakePrompt('CONTEXTO DO EDITOR:'#10 + ADeveloperMessage);
  if FTokenEstimator.Estimate(BasePrompt, InputBudget).TotalWithMargin >
    InputBudget then
  begin
    AError := 'O contexto fixo e o catálogo de ferramentas não cabem no orçamento do perfil Trabalho Leve.';
    TraceAI(atlError, 'ExecuteContextualCodeAction', 'Orçamento insuficiente',
      AError, AITraceKV(['orcamento_entrada', IntToStr(InputBudget)]));
    Exit;
  end;
  PayloadBudget := InputBudget -
    FTokenEstimator.Estimate(BasePrompt, InputBudget).TotalWithMargin - 16;
  if PayloadBudget < 32 then PayloadBudget := 32;
  repeat
    Payload := FTokenEstimator.TruncateAtLine(FullPayload, PayloadBudget,
      OmittedLines);
    WorkPrompt := MakePrompt(Payload);
    if FTokenEstimator.Estimate(WorkPrompt, InputBudget).TotalWithMargin <=
      InputBudget then Break;
    Dec(PayloadBudget, 32);
  until PayloadBudget < 32;
  if PayloadBudget < 32 then
  begin
    AError := 'Não foi possível ajustar o contexto da ação de código ao orçamento sem truncar o catálogo.';
    Exit;
  end;
  TraceAI(atlDecision, 'ExecuteContextualCodeAction', 'Prompt ajustado ao orçamento',
    Format('%s • orçamento %d • payload %d • linhas omitidas %d',
      [KindName, InputBudget, PayloadBudget, OmittedLines]),
    AITraceBlock('PROMPT FINAL', WorkPrompt));
  Result := ExecuteWithTools(airLightWork, KindName, WorkPrompt,
    ADeveloperMessage, ParentOrder, AResponse, AError, not Applying);
end;

procedure TMNoteAIService.ConfigureProfile(AProfile: TMNoteAIProfile);
begin
  if AProfile = nil then Exit;
  EnsureProfileDefaults;
  ConfigureClient(AProfile.Client);
  AProfile.ApplyConfig;
end;

procedure TMNoteAIService.EnsureProfileDefaults;
var
  ModelName: string;
begin
  if (not FProfileDefaultsPending) or (FSetMain = nil) then Exit;
  case FSetMain.Provider of
    1: ModelName := FSetMain.ModelOpenRouter;
    2: ModelName := FSetMain.ModelCerebras;
    3: ModelName := FSetMain.ModelLocal;
    4: ModelName := FSetMain.ModelGemini;
    else ModelName := FSetMain.ModelOpenAI;
  end;
  ApplyMainAIToProfiles(FProfiles, FSetMain.Provider, ModelName,
    FSetMain.IPLocalIA);
  FProfileDefaultsPending := False;
end;

function RoleMapType(ARole: TMNoteAIRole): TAITipoAgenteMapa;
begin
  if ARole = airTriage then Result := tamClassificador
  else Result := tamCustom;
end;

function RequestKindName(AKind: TMNoteAIRequestKind): string;
begin
  case AKind of
    aikClassify: Result := 'classify';
    aikExtract: Result := 'extract';
    aikSmallWork: Result := 'small_work';
    aikDatabase: Result := 'database';
    aikPlanning: Result := 'planning';
    aikArbitrate: Result := 'arbitrate';
    aikTaskExecution: Result := 'task_execution';
  else
    Result := 'conversation';
  end;
end;

{ Log: troca o catálogo de ferramentas (15 mil caracteres, igual em toda
  chamada) por uma linha; o catálogo completo está em "Início do ciclo". }
function TraceCompactPrompt(const APrompt: string): string;
var
  Mark, NextSection: string;
  StartPos, EndPos: Integer;
begin
  Result := APrompt;
  Mark := 'FERRAMENTAS DISPONÍVEIS:'#10;
  NextSection := #10'[';
  StartPos := Pos(Mark, Result);
  if StartPos <= 0 then Exit;
  EndPos := PosEx(NextSection, Result, StartPos + Length(Mark));
  if EndPos <= 0 then EndPos := Length(Result) + 1;
  Result := Copy(Result, 1, StartPos + Length(Mark) - 1) +
    Format('<catálogo de ferramentas: %d caracteres; completo em "Início do ciclo com ferramentas">',
      [EndPos - StartPos - Length(Mark)]) + #10 +
    Copy(Result, EndPos, MaxInt);
end;

function TMNoteAIService.TraceDevMessage(const ADeveloperMessage: string): string;
begin
  if ADeveloperMessage = FLastTracedDevMsg then
    Result := Format('(mensagem de desenvolvedor: %d caracteres, igual à da chamada anterior)'#10,
      [Length(ADeveloperMessage)])
  else
  begin
    FLastTracedDevMsg := ADeveloperMessage;
    Result := AITraceBlock('MENSAGEM DE DESENVOLVEDOR', ADeveloperMessage);
  end;
end;

function TMNoteAIService.ExecuteProfileCall(ARole: TMNoteAIRole;
  const AKind, AQuestion, ADeveloperMessage: string; AParentOrder,
  AAttempt: Integer; out AResponse, AError: string): Boolean;
var
  AIProfile: TMNoteAIProfile;
  Estimate: TMNoteTokenEstimate;
  LimitReason, ConfigError: string;
  SessionStep: TMNoteAISessionStep;
  ProfileStep, GlobalStep: TAIAgentMemoryMapItem;
  StartedAt: QWord;
begin
  Result := False;
  AResponse := '';
  AError := '';
  AIProfile := ActiveProfile(ARole);
  if not AIProfile.Config.Validate(ConfigError) then
  begin
    AError := ConfigError;
    TraceAI(atlError, 'ExecuteProfileCall', 'Perfil inválido',
      MNoteAIRoleName(ARole) + ': ' + AError);
    Exit;
  end;
  if not AIProfile.Config.Enabled then
  begin
    AError := 'O perfil ' + MNoteAIRoleName(ARole) + ' está desabilitado.';
    TraceAI(atlError, 'ExecuteProfileCall', 'Perfil desabilitado', AError);
    Exit;
  end;
  Estimate := FTokenEstimator.Estimate(AQuestion,
    AIProfile.Config.ContextWindow);
  if Estimate.TotalWithMargin > AIProfile.Config.InputBudget then
  begin
    AError := Format('A estimativa de %d tokens excede o orçamento de entrada %d do perfil %s.',
      [Estimate.TotalWithMargin, AIProfile.Config.InputBudget,
       MNoteAIRoleName(ARole)]);
    TraceAI(atlError, 'ExecuteProfileCall', 'Orçamento de entrada excedido',
      AError, AITraceBlock('PROMPT REJEITADO', AQuestion));
    Exit;
  end;
  if not FRouter.CanCall(Estimate.TotalWithMargin +
    AIProfile.Config.OutputBudget, LimitReason) then
  begin
    AError := 'Sessão interrompida: ' + LimitReason;
    TraceAI(atlError, 'ExecuteProfileCall', 'Freio do roteador', AError,
      AITraceKV(['chamadas', IntToStr(FRouter.CallCount),
        'max_chamadas', IntToStr(FRouter.MaxCalls)]));
    Exit;
  end;
  if not Assigned(FOnProfileCall) then
  begin
    ConfigureProfile(AIProfile);
    if LastError <> '' then
    begin
      AError := LastError;
      TraceAI(atlError, 'ExecuteProfileCall', 'Configuração do perfil falhou',
        AError);
      Exit;
    end;
  end;
  TraceAI(atlRequest, 'ExecuteProfileCall',
    'Chamada ao perfil ' + MNoteAIRoleName(ARole),
    Format('%s • %s / %s • tentativa %d • ~%d tokens • ',
      [AKind,
       IfThen(MNoteAIRoleIsMedia(ARole),
         MNoteAIRoleProviderName(ARole, AIProfile.Config.Provider),
         AITraceProviderName(AIProfile.Config.Provider)),
       AIProfile.Config.ModelName, AAttempt, Estimate.TotalWithMargin]) +
      AITraceShort(AQuestion, 100),
    AITraceKV(['papel', MNoteAIRoleName(ARole), 'tipo', AKind,
      'provedor', IfThen(MNoteAIRoleIsMedia(ARole),
         MNoteAIRoleProviderName(ARole, AIProfile.Config.Provider),
         AITraceProviderName(AIProfile.Config.Provider)),
      'modelo', AIProfile.Config.ModelName,
      'endpoint', AIProfile.Config.Endpoint,
      'temperatura', FormatFloat('0.00', AIProfile.Config.Temperature),
      'timeout_ms', IntToStr(AIProfile.Config.TimeoutMS),
      'tokens_estimados', IntToStr(Estimate.TotalWithMargin),
      'orcamento_entrada', IntToStr(AIProfile.Config.InputBudget),
      'orcamento_saida', IntToStr(AIProfile.Config.OutputBudget),
      'janela_contexto', IntToStr(AIProfile.Config.ContextWindow),
      'tentativa', IntToStr(AAttempt),
      'passo_pai', IntToStr(AParentOrder),
      'chamadas_sessao', IntToStr(FRouter.CallCount) + '/' +
        IntToStr(FRouter.MaxCalls),
      'chamada_externa (OnProfileCall)', AITraceBool(Assigned(FOnProfileCall))]) +
    AITraceBlock('SYSTEM PROMPT DO PERFIL', AIProfile.Config.SystemPrompt) +
    TraceDevMessage(ADeveloperMessage) +
    AITraceBlock('PROMPT ENVIADO', TraceCompactPrompt(AQuestion)));

  SessionStep := FSession.AddStep(ARole, AKind, AParentOrder,
    Estimate.TotalWithMargin, AIProfile.Config.OutputBudget,
    AIProfile.Config.InputBudget, AAttempt, AQuestion,
    FRouter.StepFingerprint(ARole, AQuestion, aieNone));
  ProfileStep := AIProfile.MemoryMap.BeginAgentStep(MNoteAIRoleName(ARole),
    RoleMapType(ARole), AQuestion, ADeveloperMessage, AParentOrder);
  GlobalStep := FSessionMemory.BeginAgentStep(MNoteAIRoleName(ARole),
    RoleMapType(ARole), AQuestion, ADeveloperMessage, AParentOrder);
  StartedAt := GetTickCount64;
  if Assigned(FOnProfileCall) then
  begin
    Result := FOnProfileCall(Self, ARole, AKind, AQuestion,
      AIProfile.Config.SystemPrompt + LineEnding + ADeveloperMessage +
        ThinkDirective(AIProfile),
      AParentOrder, AAttempt, AResponse, AError);
    FLastJSON := '';
    FLastURL := '';
  end
  else
  begin
    Result := AIProfile.Execute(AQuestion,
      AIProfile.Config.SystemPrompt + LineEnding + ADeveloperMessage +
        ThinkDirective(AIProfile),
      AResponse, AError);
    FLastJSON := AIProfile.Client.LastJSON;
    FLastURL := AIProfile.Client.LastURL;
    CalibrateFromUsage(AQuestion, AIProfile.Config.SystemPrompt + LineEnding +
      ADeveloperMessage, FLastJSON);
  end;
  if Result and (Pos('think>', LowerCase(AResponse)) > 0) then
  begin
    TraceAI(atlInfo, 'ExecuteProfileCall', 'Bloco <think> removido',
      Format('%d caracteres de raciocínio descartados.',
        [Length(AResponse) - Length(MNoteAIStripThinking(AResponse))]));
    AResponse := MNoteAIStripThinking(AResponse);
  end;
  if Result then
    TraceAI(atlResponse, 'ExecuteProfileCall',
      'Resposta do perfil ' + MNoteAIRoleName(ARole),
      Format('%s • %d ms • %d caracteres • ', [AKind,
        GetTickCount64 - StartedAt, Length(AResponse)]) +
        AITraceShort(AResponse, 120),
      AITraceKV(['latencia_ms', IntToStr(GetTickCount64 - StartedAt),
        'url', FLastURL, 'passo_sessao', IntToStr(SessionStep.Order)]) +
      AITraceBlock('RESPOSTA', AResponse) +
      { O JSON bruto repete o prompt inteiro; só vai para o log em falha. }
      Format('(JSON bruto do provedor: %d caracteres, omitido)', [Length(FLastJSON)]))
  else
    TraceAI(atlError, 'ExecuteProfileCall',
      'Falha do perfil ' + MNoteAIRoleName(ARole),
      Format('%s • %d ms • %s', [AKind, GetTickCount64 - StartedAt, AError]),
      AITraceKV(['latencia_ms', IntToStr(GetTickCount64 - StartedAt),
        'url', FLastURL, 'erro', AError]) +
      AITraceBlock('RESPOSTA PARCIAL', AResponse) +
      AITraceBlock('JSON BRUTO DO PROVEDOR', FLastJSON));
  if Result then
  begin
    FSession.FinishStep(SessionStep, 'completed', AResponse, '',
      GetTickCount64 - StartedAt);
    AIProfile.MemoryMap.EndAgentStep(ProfileStep, 'Resposta recebida',
      'Chamada real concluída', 'answer', AResponse, Copy(AResponse, 1, 500));
    FSessionMemory.EndAgentStep(GlobalStep, 'Resposta recebida',
      'Chamada real concluída', 'answer', AResponse, Copy(AResponse, 1, 500));
  end
  else
  begin
    FSession.FinishStep(SessionStep, 'failed', AResponse, AError,
      GetTickCount64 - StartedAt);
    AIProfile.MemoryMap.EndAgentStep(ProfileStep, 'Falha real do provider',
      AError, 'none', AResponse, '');
    FSessionMemory.EndAgentStep(GlobalStep, 'Falha real do provider',
      AError, 'none', AResponse, '');
  end;
  if FWorker <> nil then TThread.Synchronize(FWorker, @NotifySessionChanged)
  else NotifySessionChanged;
end;

procedure TMNoteAIService.NotifySessionChanged;
begin
  if Assigned(FOnSessionChanged) then FOnSessionChanged(Self);
end;

function TMNoteAIService.ExecuteWithPolicy(ARole: TMNoteAIRole;
  const AKind, AQuestion, ADeveloperMessage: string; AParentOrder: Integer;
  out AResponse, AError: string): Boolean;
var
  Attempts: Integer;
  ErrorClass: TMNoteAIErrorClass;
  FailedOutput, RecoveryPrompt, RecoveryError, RecoveryJSON,
  RecoveryDiagnostic: string;
begin
  Attempts := 0;
  Result := ExecuteProfileCall(ARole, AKind, AQuestion, ADeveloperMessage,
    AParentOrder, Attempts + 1, AResponse, AError);
  Inc(Attempts);
  if Result then Exit;
  FailedOutput := AResponse;
  ErrorClass := FRouter.ClassifyError(AError, False, False);
  TraceAI(atlWarning, 'ExecuteWithPolicy', 'Falha classificada',
    MNoteAIErrorClassName(ErrorClass) + ': ' + AError,
    AITraceKV(['papel', MNoteAIRoleName(ARole), 'tipo', AKind,
      'classe_erro', MNoteAIErrorClassName(ErrorClass),
      'tentativas', IntToStr(Attempts),
      'pode_repetir', AITraceBool(FRouter.MayRetry(ErrorClass, Attempts))]));
  if FRouter.MayRetry(ErrorClass, Attempts) and (not FCancelRequested) then
  begin
    TraceAI(atlDecision, 'ExecuteWithPolicy', 'Nova tentativa',
      'Repetindo a chamada após 250 ms.');
    Sleep(250);
    Result := ExecuteProfileCall(ARole, AKind, AQuestion, ADeveloperMessage,
      AParentOrder, Attempts + 1, AResponse, AError);
    Inc(Attempts);
    if Result then Exit;
    ErrorClass := FRouter.ClassifyError(AError, False, False);
  end;
  if (ErrorClass = aiePermanent) or FCancelRequested then
  begin
    TraceAI(atlDecision, 'ExecuteWithPolicy', 'Sem recuperação',
      'Erro permanente ou cancelamento; falha devolvida ao chamador.');
    Exit;
  end;
  if not FProfiles.Profile(airRecovery).Config.Enabled then
  begin
    TraceAI(atlDecision, 'ExecuteWithPolicy', 'Sem recuperação',
      'Perfil Recuperação desabilitado.');
    Exit;
  end;
  TraceAI(atlDecision, 'ExecuteWithPolicy', 'Acionando Recuperação',
    'Perfil Recuperação vai diagnosticar e corrigir a saída falha.');
  RecoveryPrompt := BuildPrompt('Recuperação',
    'diagnosticar a falha e produzir uma saída corrigida',
    'uma única tentativa; preservar o erro; responder JSON puro com diagnostic e output',
    'PEDIDO ORIGINAL:'#10 + AQuestion + #10'SAÍDA FALHA:'#10 + FailedOutput +
    #10'CLASSE/ERRO:'#10 + MNoteAIErrorClassName(ErrorClass) + ': ' + AError,
    '{"diagnostic":"...","output":"..."}');
  Result := ExecuteProfileCall(airRecovery, 'recovery', RecoveryPrompt,
    ADeveloperMessage, AParentOrder, 1, RecoveryJSON, RecoveryError);
  if not Result then
    AError := RecoveryError
  else if not ValidateRecovery(RecoveryJSON, AResponse,
    RecoveryDiagnostic, RecoveryError) then
  begin
    Result := False;
    AError := 'Contrato de Recuperação inválido: ' + RecoveryError;
  end
  else
    AError := '';
  if Result then
    TraceAI(atlResponse, 'ExecuteWithPolicy', 'Recuperação aceita',
      AITraceShort(RecoveryDiagnostic), AITraceBlock('SAÍDA CORRIGIDA', AResponse))
  else
    TraceAI(atlError, 'ExecuteWithPolicy', 'Recuperação falhou', AError,
      AITraceBlock('RESPOSTA DA RECUPERAÇÃO', RecoveryJSON));
end;

function TMNoteAIService.ValidateRecovery(const AJSON: string;
  out AOutput, ADiagnostic, AError: string): Boolean;
var
  Data: TJSONData;
  Root: TJSONObject;
begin
  Result := False;
  AOutput := '';
  ADiagnostic := '';
  AError := '';
  Data := nil;
  if (Trim(AJSON) = '') or (Trim(AJSON)[1] <> '{') or
    (Trim(AJSON)[Length(Trim(AJSON))] <> '}') then
  begin
    AError := 'A resposta deve conter somente um objeto JSON.';
    Exit;
  end;
  try
    try
      Data := GetJSON(AJSON);
      if not (Data is TJSONObject) then
      begin
        AError := 'Objeto JSON esperado.';
        Exit;
      end;
      Root := TJSONObject(Data);
      if (Root.Count <> 2) or
        (Root.Find('diagnostic') = nil) or
        (Root.Find('diagnostic').JSONType <> jtString) or
        (Root.Find('output') = nil) or
        (Root.Find('output').JSONType <> jtString) then
      begin
        AError := 'Os campos de texto diagnostic e output são obrigatórios.';
        Exit;
      end;
      ADiagnostic := Root.Strings['diagnostic'];
      AOutput := Root.Strings['output'];
      Result := Trim(AOutput) <> '';
      if not Result then AError := 'output não pode ser vazio.';
    except
      on E: Exception do AError := E.Message;
    end;
  finally
    Data.Free;
  end;
end;

function TMNoteAIService.ExtractActionEnvelope(const AResponse: string;
  out AActionJSON: string): Boolean;
var
  Value, Body: string;
  LineEnd, P1, P2: Integer;
begin
  Result := False;
  AActionJSON := '';
  Value := Trim(AResponse);
  if Value = '' then Exit;

  P1 := Pos('```', Value);
  if P1 > 0 then
  begin
    LineEnd := PosEx(#10, Value, P1);
    if LineEnd > 0 then
    begin
      P2 := PosEx('```', Value, LineEnd + 1);
      if P2 > LineEnd then
      begin
        Body := Trim(Copy(Value, LineEnd + 1, P2 - LineEnd - 1));
        if (Body <> '') and (Body[1] = '{') and (Body[Length(Body)] = '}') then
          Value := Body;
      end;
    end;
  end;

  if (Value <> '') and ((Value[1] <> '{') or (Value[Length(Value)] <> '}')) then
  begin
    P1 := Pos('{', Value);
    P2 := RPos('}', Value);
    if (P1 > 0) and (P2 > P1) then
      Value := Trim(Copy(Value, P1, P2 - P1 + 1));
  end;

  if (Value = '') or (Value[1] <> '{') or
    (Value[Length(Value)] <> '}') then Exit;
  AActionJSON := Value;
  Result := True;
end;

function TMNoteAIService.IsActionRequest(const AResponse: string;
  out AActionName, AActionJSON: string): Boolean;
var
  Data: TJSONData;
  Root: TJSONObject;
  Val: TJSONData;
begin
  Result := False;
  AActionName := '';
  AActionJSON := '';
  Data := nil;
  if not ExtractActionEnvelope(AResponse, AActionJSON) then Exit;
  try
    try
      Data := GetJSON(AActionJSON);
      if not (Data is TJSONObject) then Exit;
      Root := TJSONObject(Data);
      Val := Root.Find('action');
      if (Val = nil) or (Val.JSONType <> jtString) then
        Val := Root.Find('name');
      if (Val <> nil) and (Val.JSONType = jtString) then
      begin
        AActionName := Val.AsString;
        Result := AActionName <> '';
      end;
    except
      Result := Pos('"action"', LowerCase(AActionJSON)) > 0;
    end;
  finally
    Data.Free;
  end;
end;

function TMNoteAIService.BuildToolContinuationPrompt(ARole: TMNoteAIRole;
  const AOriginalQuestion, ACatalog: string; AEvidence: TStringList;
  var AOmittedEvidence: Integer; out APrompt, AError: string): Boolean;
var
  InputBudget, EvidenceBudget, OmittedLines: Integer;
  Candidate, BasePrompt, TruncatedEvidence: string;

  function EvidenceText: string;
  var
    J: Integer;
  begin
    Result := '';
    for J := 0 to AEvidence.Count - 1 do
    begin
      if Result <> '' then Result := Result + LineEnding + LineEnding;
      Result := Result + AEvidence[J];
    end;
    if Result = '' then Result := '(nenhuma evidência disponível)';
  end;

  { O pedido original já traz o catálogo de ferramentas (e as capacidades);
    a continuação acrescenta o catálogo de novo. Sem tirar a primeira cópia,
    o prompt dobrava (~15 mil caracteres a mais) e deixava o modelo local
    lento e confuso. }
  function OriginalWithoutCatalog: string;
  var
    StartPos, EndPos: Integer;
    CatalogMark, ContractMark: string;
  begin
    Result := AOriginalQuestion;
    { Marcadores em variáveis string (UTF-8): com {$codepage utf8} um literal
      acentuado é UnicodeString e Pos devolveria posição em caracteres, não
      em bytes; o Copy abaixo cortava o texto no lugar errado. }
    CatalogMark := 'FERRAMENTAS DISPONÍVEIS:';
    ContractMark := #10'[CONTRATO DE SAÍDA]';
    StartPos := Pos(CatalogMark, Result);
    if StartPos <= 0 then Exit;
    EndPos := PosEx(ContractMark, Result, StartPos);
    if EndPos <= 0 then EndPos := Length(Result) + 1;
    Result := Copy(Result, 1, StartPos - 1) +
      '(catálogo de ferramentas: ver FERRAMENTAS DISPONÍVEIS abaixo)'#10 +
      Copy(Result, EndPos, MaxInt);
  end;

  function ComposePrompt: string;
  var
    OmissionNotice: string;
  begin
    if AOmittedEvidence > 0 then
      OmissionNotice := Format('%d evidência(s) antiga(s) omitida(s) por limite de contexto.',
        [AOmittedEvidence])
    else
      OmissionNotice := 'Nenhuma evidência foi omitida.';
    Result := BuildPrompt(MNoteAIRoleName(ARole),
      'continuar o pedido usando todas as evidências reais disponíveis',
      'não inventar resultados; se ainda falta alterar, compilar ou executar, NÃO descreva o que vai fazer: responda SOMENTE com o JSON da próxima ação {"action":"Nome","parameters":{...}}; só responda em texto quando a tarefa estiver concluída, o código já atender ao pedido ou não for possível fazer; não repetir leituras de arquivo já lido',
      'PEDIDO ORIGINAL:'#10 + OriginalWithoutCatalog + #10#10 +
      'EVIDÊNCIAS ACUMULADAS:'#10 + OmissionNotice + #10 + EvidenceText +
      #10#10'FERRAMENTAS DISPONÍVEIS:'#10 + ACatalog,
      'resposta direta ou {"action":"Nome","parameters":{...}}');
  end;
begin
  Result := False;
  APrompt := '';
  AError := '';
  InputBudget := ActiveProfile(ARole).Config.InputBudget;

  Candidate := ComposePrompt;
  if FTokenEstimator.Estimate(Candidate, InputBudget).TotalWithMargin <=
    InputBudget then
  begin
    APrompt := Candidate;
    Exit(True);
  end;

  TraceAI(atlWarning, 'BuildToolContinuationPrompt', 'Evidências acima do orçamento',
    Format('%d evidência(s) não cabem em %d tokens; omitindo as mais antigas.',
      [AEvidence.Count, InputBudget]));
  while AEvidence.Count > 1 do
  begin
    AEvidence.Delete(0);
    Inc(AOmittedEvidence);
    Candidate := ComposePrompt;
    if FTokenEstimator.Estimate(Candidate, InputBudget).TotalWithMargin <=
      InputBudget then
    begin
      APrompt := Candidate;
      Exit(True);
    end;
  end;

  if AEvidence.Count = 1 then
  begin
    TruncatedEvidence := AEvidence[0];
    AEvidence.Clear;
    BasePrompt := ComposePrompt;
    EvidenceBudget := InputBudget -
      FTokenEstimator.Estimate(BasePrompt, InputBudget).TotalWithMargin - 16;
    if EvidenceBudget < 32 then EvidenceBudget := 32;
    repeat
      TruncatedEvidence := FTokenEstimator.TruncateAtLine(
        TruncatedEvidence, EvidenceBudget, OmittedLines);
      AEvidence.Clear;
      AEvidence.Add(TruncatedEvidence);
      Candidate := ComposePrompt;
      if FTokenEstimator.Estimate(Candidate, InputBudget).TotalWithMargin <=
        InputBudget then
      begin
        APrompt := Candidate;
        Exit(True);
      end;
      Dec(EvidenceBudget, 32);
    until EvidenceBudget < 32;
    AEvidence.Clear;
  end;

  BasePrompt := ComposePrompt;
  if FTokenEstimator.Estimate(BasePrompt, InputBudget).TotalWithMargin >
    InputBudget then
    AError := 'O catálogo completo de ferramentas e o pedido original não cabem no orçamento de entrada; o catálogo não será truncado.'
  else
    AError := 'Não foi possível ajustar as evidências ao orçamento de entrada sem truncar o catálogo de ferramentas.';
end;

procedure TMNoteAIService.SyncActionConfirmation;
begin
  FPendingActionAllowed := False;
  if Assigned(FOnActionConfirm) then
    FPendingActionAllowed := FOnActionConfirm(Self,
      FPendingActionDescriptor, FPendingActionParameters,
      FPendingActionReason)
  else
    FPendingActionReason := 'A ação exige confirmação explícita do usuário.';
end;

function TMNoteAIService.ExecutorConfirm(Sender: TObject;
  ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject;
  out AReason: string): Boolean;
begin
  FPendingActionDescriptor := ADescriptor;
  FPendingActionParameters := AParameters;
  FPendingActionReason := '';
  FPendingActionAllowed := False;
  if FWorker <> nil then
    TThread.Synchronize(FWorker, @SyncActionConfirmation)
  else
    SyncActionConfirmation;
  AReason := FPendingActionReason;
  Result := FPendingActionAllowed;
  FPendingActionDescriptor := nil;
  FPendingActionParameters := nil;
end;

function TMNoteAIService.ExecutorDictionary(Sender: TObject;
  out AJSON, AError: string): Boolean;
begin
  AJSON := FDatabaseDictionaryCache;
  Result := Trim(AJSON) <> '';
  if Result then AError := ''
  else AError := 'Nenhum dicionário de banco foi gerado nesta sessão.';
end;

function TMNoteAIService.ExecuteWithTools(ARole: TMNoteAIRole;
  const AKind, AQuestion, ADeveloperMessage: string; AParentOrder: Integer;
  out AResponse, AError: string; AReadOnlyOnly: Boolean): Boolean;
var
  ActionName, ActionRequest, ActionResult, ActionError, NextPrompt, Catalog,
  ContractError, CorrectionPrompt, CorrectedResponse,
  Fingerprint, ArbitrationPrompt, ArbitrationJSON, Verdict,
  ArbitrationReason, EvidenceRequest: string;
  RoundNumber, ParentOrder, OmittedEvidence, RemainingCalls,
  RoundLimit: Integer;
  ActionSuccess, CorrectionUsed, SkipRepeated, IsNewStep: Boolean;
  SkipMessage: string;
  ActionStep: TMNoteAISessionStep;
  StartedAt: QWord;
  Evidence, Applied: TStringList;
  FailStreak, RefusedStreak, SameReadIndex, PromiseNudgeCount: Integer;
  ReadResults: TStringList;
  RequestPath, RequestSummary, RequestDetail, FileNow, FinalPrompt,
    FinalResponse, NudgePrompt, Dummy1, Dummy2: string;
  ActiveRole: TMNoteAIRole;
  RecoveryUsed: Boolean;

  { Lê um parâmetro string da requisição JSON da IA. }
  function RequestParam(const ARequest, AName: string): string;
  var
    Data: TJSONData;
    Params: TJSONData;
  begin
    Result := '';
    Data := nil;
    try
      try
        Data := GetJSON(ARequest);
        if Data is TJSONObject then
        begin
          Params := TJSONObject(Data).Find('parameters');
          if (Params is TJSONObject) and
            (TJSONObject(Params).Find(AName) <> nil) and
            (TJSONObject(Params).Find(AName).JSONType = jtString) then
            Result := TJSONObject(Params).Strings[AName];
        end;
      except
        Result := '';
      end;
    finally
      Data.Free;
    end;
  end;

  function LineCount(const AText: string): Integer;
  var
    I: Integer;
  begin
    if AText = '' then Exit(0);
    Result := 1;
    for I := 1 to Length(AText) do
      if AText[I] = #10 then Inc(Result);
  end;

  function NormEOL(const AText: string): string;
  begin
    Result := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
  end;

  { Descrição legível do que a IA pediu, para o log: arquivo, tamanho da
    troca e o diff do old_text para o new_text. }
  procedure DescribeRequest(const AName, ARequest: string;
    out APath, ASummary, ADetail: string);
  var
    OldText, NewText: string;
  begin
    APath := RequestParam(ARequest, 'path');
    ASummary := AName;
    ADetail := '';
    if APath <> '' then ASummary := ASummary + ' em ' + APath;
    if SameText(AName, 'ReplaceInFile') or SameText(AName, 'RemoteReplaceInFile') then
    begin
      OldText := NormEOL(RequestParam(ARequest, 'old_text'));
      NewText := NormEOL(RequestParam(ARequest, 'new_text'));
      if OldText = NewText then
        ASummary := ASummary + ' • new_text IGUAL ao old_text (não muda nada)'
      else
      begin
        ASummary := ASummary + Format(' • troca %d linha(s) por %d linha(s)',
          [LineCount(OldText), LineCount(NewText)]);
        ADetail := AITraceBlock('O QUE A IA QUER MUDAR (diff)',
          MNoteAIUnifiedDiff(OldText, NewText, APath, 80));
      end;
    end
    else if SameText(AName, 'WriteFile') or SameText(AName, 'RemoteWriteFile') then
      ASummary := ASummary + Format(' • grava o arquivo inteiro (%d linha(s))',
        [LineCount(NormEOL(RequestParam(ARequest, 'content')))])
    else if RequestParam(ARequest, 'command') <> '' then
      ASummary := ASummary + ' • ' + AITraceShort(RequestParam(ARequest, 'command'), 100)
    else if RequestParam(ARequest, 'query') <> '' then
      ASummary := ASummary + ' • ' + AITraceShort(RequestParam(ARequest, 'query'), 100);
  end;

  { Conteúdo atual do arquivo alterado, para a IA ver o resultado real e não
    voltar a trabalhar sobre o código antigo do pedido original. }
  function CurrentFileText(const AResult: string): string;
  var
    Data: TJSONData;
    FileName: string;
    Lines: TStringList;
  begin
    Result := '';
    FileName := '';
    Data := nil;
    try
      try
        Data := GetJSON(AResult);
        if (Data is TJSONObject) and
          (TJSONObject(Data).Find('data') is TJSONObject) and
          (TJSONObject(TJSONObject(Data).Find('data')).Find('path') <> nil) then
          FileName := TJSONObject(TJSONObject(Data).Find('data')).Get('path', '');
      except
        FileName := '';
      end;
    finally
      Data.Free;
    end;
    if (FileName = '') or not FileExists(FileName) then Exit;
    Lines := TStringList.Create;
    try
      try
        Lines.LoadFromFile(FileName);
        Result := NormEOL(Lines.Text);
      except
        Result := '';
      end;
    finally
      Lines.Free;
    end;
    if Length(Result) > 6000 then
      Result := Copy(Result, 1, 6000) + #10'... (arquivo maior, cortado)';
  end;

  { Resumo do plano aprovado a partir da própria requisição PlanTasks. }
  function PlanSummaryText(const ARequest: string): string;
  var
    Data, TasksData: TJSONData;
    Tasks: TJSONArray;
    I: Integer;
    Objective: string;
  begin
    Result := '';
    Objective := '';
    Data := nil;
    try
      try
        Data := GetJSON(ARequest);
        if (Data is TJSONObject) and
          (TJSONObject(Data).Find('parameters') is TJSONObject) then
        begin
          Objective := TJSONObject(TJSONObject(Data).Find('parameters')).Get('objective', '');
          TasksData := TJSONObject(TJSONObject(Data).Find('parameters')).Find('tasks');
          if (TasksData <> nil) and (TasksData.JSONType = jtString) then
            TasksData := nil;
          if TasksData is TJSONArray then
          begin
            Tasks := TJSONArray(TasksData);
            for I := 0 to Tasks.Count - 1 do
              if Tasks.Items[I] is TJSONObject then
                Result := Result + Format('%d. %s', [I + 1,
                  Tasks.Objects[I].Get('title', '(sem título)')]) + #10;
          end;
        end;
      except
        Result := '';
      end;
    finally
      Data.Free;
    end;
    Result := 'Dividi o pedido em tarefas no painel **Tasks**' +
      StrUtils.IfThen(Objective <> '', ' (' + Objective + ')', '') + '. ' +
      'O MNote2 vai executar e validar cada uma, em ordem:'#10#10 +
      StrUtils.IfThen(Result <> '', Result, '(veja a lista no painel Tasks)'#10) + #10 +
      'Acompanhe o andamento na aba Tasks; falhas viram tarefas de correção.';
  end;

  function AppliedText: string;
  var
    I: Integer;
  begin
    Result := '';
    for I := 0 to Applied.Count - 1 do
      Result := Result + '- ' + Applied[I] + #10;
  end;

  function EvidenceJoined: string;
  var
    I: Integer;
  begin
    Result := '';
    for I := 0 to Evidence.Count - 1 do
      Result := Result + Evidence[I] + #10#10;
  end;

  { Resume a requisição para as evidências sem cortar o JSON no meio: um
    texto longo (old_text, new_text, content...) vira só o seu tamanho. Um
    corte no meio fazia o modelo copiar o trecho truncado como old_text. }
  function EvidenceRequestText(const ARequest: string): string;
  var
    Data: TJSONData;
    Params: TJSONObject;
    I: Integer;
  begin
    Result := ARequest;
    if Length(ARequest) <= 1500 then Exit;
    Data := nil;
    try
      try
        Data := GetJSON(ARequest);
        if (Data is TJSONObject) and
          (TJSONObject(Data).Find('parameters') is TJSONObject) then
        begin
          Params := TJSONObject(TJSONObject(Data).Find('parameters'));
          for I := 0 to Params.Count - 1 do
            if (Params.Items[I].JSONType = jtString) and
              (Length(Params.Items[I].AsString) > 300) then
              Params.Items[I].AsString := Format(
                '<%d caracteres omitidos; para alterar de novo, copie o trecho do RESULTADO de um ReadFile>',
                [Length(Params.Items[I].AsString)]);
          Result := Data.FormatJSON;
        end;
      except
        Result := '';
      end;
    finally
      Data.Free;
    end;
    if (Result = '') or (Length(Result) > 4000) then
      Result := Format('<requisição %s com %d caracteres omitida>',
        [ActionName, Length(ARequest)]);
  end;

  function ReadOnlyRejectionJSON(const AName, AMessage: string): string;
  var
    Output: TJSONObject;
  begin
    Output := TJSONObject.Create;
    try
      Output.Add('ok', False);
      Output.Add('action', AName);
      Output.Add('simulated', False);
      Output.Add('truncated', False);
      Output.Add('data', TJSONNull.Create);
      Output.Add('error', AMessage);
      Result := Output.AsJSON;
    finally
      Output.Free;
    end;
  end;

  { Detecta quando o modelo respondeu em texto prometendo executar uma
    ferramenta (ex.: "Vamos ajustar o código com uma ReplaceInFile") sem
    emitir o JSON da ação. }
  function LooksLikePromisedAction(const AText: string): Boolean;
  var
    Lower: string;
  begin
    Result := False;
    Lower := LowerCase(Trim(AText));
    if Lower = '' then Exit;
    if (Pos('não é possível', Lower) > 0) or (Pos('nao e possivel', Lower) > 0) or
       (Pos('não foi possível', Lower) > 0) or (Pos('nao foi possivel', Lower) > 0) or
       (Pos('não consegui', Lower) > 0) or (Pos('nao consegui', Lower) > 0) then
      Exit;

    if (Pos('vamos corrigir', Lower) > 0) or (Pos('vamos ajustar', Lower) > 0) or
       (Pos('vamos alterar', Lower) > 0) or (Pos('vamos aplicar', Lower) > 0) or
       (Pos('vamos editar', Lower) > 0) or (Pos('vamos modificar', Lower) > 0) or
       (Pos('vamos substituir', Lower) > 0) or (Pos('vamos executar', Lower) > 0) or
       (Pos('vamos rodar', Lower) > 0) or (Pos('vamos testar', Lower) > 0) or
       (Pos('vamos compilar', Lower) > 0) or (Pos('vamos criar', Lower) > 0) or
       (Pos('vou corrigir', Lower) > 0) or (Pos('vou ajustar', Lower) > 0) or
       (Pos('vou alterar', Lower) > 0) or (Pos('vou aplicar', Lower) > 0) or
       (Pos('vou editar', Lower) > 0) or (Pos('vou modificar', Lower) > 0) or
       (Pos('vou substituir', Lower) > 0) or (Pos('vou executar', Lower) > 0) or
       (Pos('vou rodar', Lower) > 0) or (Pos('vou testar', Lower) > 0) or
       (Pos('vou compilar', Lower) > 0) or (Pos('vou criar', Lower) > 0) or
       (Pos('vamos usar a ferramenta', Lower) > 0) or
       (Pos('vou usar a ferramenta', Lower) > 0) then
      Exit(True);

    if Applied.Count = 0 then
    begin
      if (Pos('replaceinfile', Lower) > 0) or (Pos('writefile', Lower) > 0) or
         (Pos('remotereplaceinfile', Lower) > 0) or (Pos('remotewritefile', Lower) > 0) or
         (Pos('createproject', Lower) > 0) or (Pos('plantasks', Lower) > 0) or
         (Pos('compile', Lower) > 0) or (Pos('runtests', Lower) > 0) then
        Exit(True);
    end;
  end;

  function BuildActionNudgePrompt(const APromisedText: string): string;
  var
    ContextText: string;
  begin
    ContextText := 'PEDIDO DO USUÁRIO:'#10 + AQuestion + #10#10;
    if Evidence.Count > 0 then
      ContextText := ContextText + 'EVIDÊNCIAS ACUMULADAS:'#10 +
        EvidenceJoined + #10;
    ContextText := ContextText +
      'SUA RESPOSTA ANTERIOR (APENAS DESCREVEU A AÇÃO SEM EXECUTAR):'#10 +
      APromisedText;
    if Pos('FERRAMENTAS DISPONÍVEIS:', AQuestion) = 0 then
      ContextText := ContextText + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 + Catalog;
    Result := BuildPrompt(MNoteAIRoleName(ARole),
      'executar agora em JSON a ação que você acabou de anunciar, em vez de descrevê-la em texto',
      'responda SOMENTE com um único objeto JSON {"action":"Nome","parameters":{...}}; NÃO escreva texto explicativo; se na verdade não há alteração a fazer ou não é possível fazer, explique em texto sem prometer ações futuras',
      ContextText,
      '{"action":"Nome","parameters":{...}}');
  end;
begin
  Catalog := FActionExecutor.DescribeActionsFor(AQuestion, AReadOnlyOnly);
  { Quando a IA pode agir, uma tarefa leva várias rodadas (ler, alterar,
    compilar, corrigir): valem os limites de agente. Em análise somente
    leitura, os limites gerais. }
  if AReadOnlyOnly then
  begin
    RoundLimit := FProfiles.MaxToolRounds;
    FRouter.MaxCalls := FProfiles.MaxCalls;
    FRouter.MaxEstimatedTokens := FProfiles.MaxEstimatedTokens;
    FRouter.MaxDurationMS := 30 * 60 * 1000;
  end
  else
  begin
    RoundLimit := Max(FProfiles.MaxToolRounds, FProfiles.AgentMaxToolRounds);
    FRouter.MaxCalls := Max(FProfiles.MaxCalls, FProfiles.AgentMaxCalls);
    FRouter.MaxEstimatedTokens := Max(FProfiles.MaxEstimatedTokens,
      FProfiles.AgentMaxEstimatedTokens);
    FRouter.MaxDurationMS := Cardinal(Max(30, FProfiles.AgentMaxDurationMinutes)) *
      60 * 1000;
  end;
  RoundNumber := 0;
  Result := False;
  FailStreak := 0;
  RefusedStreak := 0;
  RecoveryUsed := False;
  Evidence := TStringList.Create;
  Applied := TStringList.Create;
  ReadResults := TStringList.Create;
  try
    TraceAI(atlInfo, 'ExecuteWithTools', 'Início do ciclo com ferramentas',
      Format('%s • %s • somente leitura: %s • máx. rodadas %d • máx. chamadas %d • máx. tokens %d',
        [MNoteAIRoleName(ARole), AKind, AITraceBool(AReadOnlyOnly),
         RoundLimit, FRouter.MaxCalls, FRouter.MaxEstimatedTokens]),
      AITraceBlock('CATÁLOGO DE FERRAMENTAS', Catalog));
    Result := ExecuteWithPolicy(ARole, AKind, AQuestion, ADeveloperMessage,
      AParentOrder, AResponse, AError);
    RoundNumber := 0;
    ParentOrder := AParentOrder;
    OmittedEvidence := 0;
    PromiseNudgeCount := 0;
    repeat
    while Result and IsActionRequest(AResponse, ActionName, ActionRequest) do
    begin
      if FCancelRequested then
      begin
        AError := 'Operação cancelada.';
        Exit(False);
      end;

      RemainingCalls := FRouter.MaxCalls - FRouter.CallCount;
      if RemainingCalls <= 0 then
      begin
        AError := Format('Sessão interrompida pelo freio global após %d rodada(s); %d chamada(s) restante(s).',
          [RoundNumber, RemainingCalls]);
        Exit(False);
      end;
      if RoundNumber >= RoundLimit then
      begin
        AError := Format('A sessão excedeu o limite configurado de %d rodadas de ferramentas; %d chamada(s) restante(s). Ajuste agent_max_tool_rounds em mnote_ai.json se precisar de mais.',
          [RoundLimit, RemainingCalls]);
        Exit(False);
      end;
      Inc(RoundNumber);
      DescribeRequest(ActionName, ActionRequest, RequestPath, RequestSummary,
        RequestDetail);
      TraceAI(atlDecision, 'ExecuteWithTools', 'IA solicitou ferramenta',
        Format('Rodada %d: %s', [RoundNumber, RequestSummary]),
        RequestDetail + AITraceBlock('REQUISIÇÃO DA IA', ActionRequest));

      CorrectionUsed := False;
      while not FActionExecutor.ValidateRequestContract(ActionRequest,
        ActionName, ContractError) do
      begin
        if CorrectionUsed then
        begin
          AError := 'Contrato de ferramenta inválido após uma correção: ' +
            ContractError;
          Exit(False);
        end;
        RemainingCalls := FRouter.MaxCalls - FRouter.CallCount;
        if RemainingCalls <= 0 then
        begin
          AError := Format('Sessão interrompida pelo freio global durante a correção da rodada %d; %d chamada(s) restante(s).',
            [RoundNumber, RemainingCalls]);
          Exit(False);
        end;
        CorrectionUsed := True;
        TraceAI(atlWarning, 'ExecuteWithTools', 'Contrato de ferramenta inválido',
          ContractError, AITraceBlock('REQUISIÇÃO INVÁLIDA', ActionRequest));
        CorrectionPrompt := BuildPrompt(MNoteAIRoleName(ARole),
          'corrigir somente o contrato JSON da ação de ferramenta',
          'não responder ao pedido; não usar markdown; não adicionar texto fora do objeto JSON; uma única correção',
          'ERRO DE CONTRATO: ' + ContractError + #10 +
          'RESPOSTA A CORRIGIR:'#10 + ActionRequest + #10#10 +
          'FERRAMENTAS DISPONÍVEIS:'#10 + Catalog,
          '{"action":"Nome","parameters":{...}}');
        if not ExecuteProfileCall(ARole, AKind + '_tool_contract_correction',
          CorrectionPrompt, ADeveloperMessage, ParentOrder, 1,
          CorrectedResponse, AError) then Exit(False);
        if not IsActionRequest(CorrectedResponse, ActionName,
          ActionRequest) then
        begin
          AError := 'A correção do contrato não retornou uma ação JSON isolada.';
          Exit(False);
        end;
      end;

      Fingerprint := FRouter.StepFingerprint(ARole, ActionRequest, aieNone);
      SkipRepeated := False;
      SkipMessage := '';
      IsNewStep := FRouter.RegisterFingerprint(Fingerprint);
      if (not IsNewStep) and
        (SameText(ActionName, 'SaveAll') or SameText(ActionName, 'SaveProject') or
         SameText(ActionName, 'OpenInEditor') or SameText(ActionName, 'ProjectInfo')) then
      begin
        { Ação de IDE idempotente repetida: refazer não acrescenta nada e só
          gastava uma arbitragem; devolve o aviso para o modelo concluir. }
        SkipRepeated := True;
        SkipMessage := 'Ação ' + ActionName + ' já executada nesta sessão com sucesso ' +
          '(veja as evidências); não é preciso repetir. Se o pedido do usuário já ' +
          'foi atendido, responda a ele agora em texto; senão, faça a próxima ação necessária.';
        TraceAI(atlWarning, 'ExecuteWithTools', 'Repetição dispensada',
          'Ação de IDE idêntica já executada; não foi repetida.',
          AITraceKV(['fingerprint', Fingerprint, 'acao', ActionName]));
      end
      else if (not IsNewStep) and
        FActionExecutor.ActionIsReadOnly(ActionName) then
        { Leitura repetida é inofensiva (o arquivo pode ter mudado). }
        TraceAI(atlWarning, 'ExecuteWithTools', 'Repetição de leitura',
          'Leitura idêntica repetida; executada sem nova arbitragem.',
          AITraceKV(['fingerprint', Fingerprint, 'acao', ActionName]))
      else if (not IsNewStep) and FRouter.ArbitrationUsed then
      begin
        { A única arbitragem da sessão já foi usada: em vez de derrubar o
          pedido inteiro, recusa só esta repetição e devolve o aviso como
          evidência, para o modelo mudar de abordagem ou responder. }
        SkipRepeated := True;
        TraceAI(atlWarning, 'ExecuteWithTools', 'Repetição recusada',
          'Ação idêntica já executada e arbitragem já usada; não foi repetida.',
          AITraceKV(['fingerprint', Fingerprint, 'acao', ActionName]));
      end
      else if not IsNewStep then
      begin
        TraceAI(atlWarning, 'ExecuteWithTools', 'Repetição detectada',
          'Mesma ação já executada nesta sessão; consultando o Árbitro.',
          AITraceKV(['fingerprint', Fingerprint, 'acao', ActionName]));
        ArbitrationPrompt := BuildPrompt('Árbitro',
          'decidir uma repetição lógica detectada antes de nova execução',
          'não executar ferramentas; uma única decisão; JSON puro',
          'PAPEL: ' + MNoteAIRoleName(ARole) + #10 +
          'AÇÃO REPETIDA: ' + ActionRequest,
          '{"executavel":"razão"} ou {"faltam_informacoes":"razão"} ou {"abortar":"razão"}');
        if not ExecuteProfileCall(airArbiter, 'arbitration',
          ArbitrationPrompt, ADeveloperMessage, ParentOrder, 1,
          ArbitrationJSON, ArbitrationReason) then
        begin
          AError := ArbitrationReason;
          Exit(False);
        end;
        if not FRouter.ValidateArbitration(ArbitrationJSON, Verdict,
          ArbitrationReason) then
        begin
          AError := 'Contrato do Árbitro inválido: ' + ArbitrationReason;
          TraceAI(atlError, 'ExecuteWithTools', 'Árbitro inválido', AError);
          Exit(False);
        end;
        TraceAI(atlDecision, 'ExecuteWithTools', 'Veredito do Árbitro',
          Verdict + ': ' + ArbitrationReason, ArbitrationJSON);
        if Verdict = 'faltam_informacoes' then
        begin
          AResponse := 'Preciso de mais informações para continuar com segurança. ' +
            ArbitrationJSON;
          Exit(True);
        end;
        if Verdict = 'abortar' then
        begin
          AError := 'O Árbitro interrompeu o ciclo: ' + ArbitrationJSON;
          Exit(False);
        end;
      end;

      ParentOrder := FSession.Count;
      ActionStep := FSession.AddStep(ARole, 'tool:' + ActionName,
        ParentOrder, FTokenEstimator.Estimate(ActionRequest, 0).TotalWithMargin,
        0, 0, RoundNumber, ActionRequest, Fingerprint);
      StartedAt := GetTickCount64;
      if SkipRepeated then
      begin
        ActionSuccess := False;
        if SkipMessage <> '' then
          ActionError := SkipMessage
        else
          ActionError := 'Ação idêntica já executada nesta sessão; não foi repetida. ' +
            'Se a alteração anterior não teve efeito, envie em new_text o código ' +
            'realmente modificado; senão, responda ao usuário com o resumo do que foi feito.';
        ActionResult := ReadOnlyRejectionJSON(ActionName, ActionError);
      end
      else if AReadOnlyOnly and
        (not FActionExecutor.ActionIsReadOnly(ActionName)) then
      begin
        ActionSuccess := False;
        ActionError := 'Este fluxo permite somente ferramentas de leitura.';
        ActionResult := ReadOnlyRejectionJSON(ActionName, ActionError);
      end
      else
        ActionSuccess := FActionExecutor.ExecuteRequest(ActionRequest, ARole,
          ActionResult, ActionError);
      if ActionSuccess then
        TraceAI(atlTool, 'ExecuteWithTools', 'Ferramenta executada: ' + ActionName,
          Format('OK em %d ms • %d caracteres de resultado',
            [GetTickCount64 - StartedAt, Length(ActionResult)]),
          AITraceBlock('REQUISIÇÃO', ActionRequest) +
          AITraceBlock('RESULTADO REAL', ActionResult))
      else
        TraceAI(atlError, 'ExecuteWithTools', 'Ferramenta falhou: ' + ActionName,
          ActionError, AITraceBlock('REQUISIÇÃO', ActionRequest) +
          AITraceBlock('RESULTADO', ActionResult));
      if ActionSuccess then
        FSession.FinishStep(ActionStep, 'completed', ActionResult, '',
          GetTickCount64 - StartedAt)
      else
        FSession.FinishStep(ActionStep, 'failed', ActionResult, ActionError,
          GetTickCount64 - StartedAt);
      if FWorker <> nil then TThread.Synchronize(FWorker, @NotifySessionChanged)
      else NotifySessionChanged;

      if ActionSuccess and not FActionExecutor.ActionIsReadOnly(ActionName) then
      begin
        if RequestPath <> '' then
          Applied.Add(ActionName + ' em ' + RequestPath)
        else
          Applied.Add(ActionName);
        FailStreak := 0;
        RefusedStreak := 0;
      end
      else if not ActionSuccess then
      begin
        Inc(FailStreak);
        if SkipRepeated then Inc(RefusedStreak) else RefusedStreak := 0;
      end;

      { Plano aprovado: o MNote2 executa as tarefas ao fim desta resposta.
        Encerra aqui com o resumo, sem nova chamada ao modelo (que poderia
        chamar PlanTasks de novo e reabrir a confirmação). }
      if ActionSuccess and SameText(ActionName, 'PlanTasks') and
        (Pos('"approved" : true', ActionResult) > 0) then
      begin
        AResponse := PlanSummaryText(ActionRequest);
        TraceAI(atlDecision, 'ExecuteWithTools', 'Plano aprovado: ciclo encerrado',
          'As tarefas serão executadas e validadas pelo painel Tasks.', AResponse);
        Exit(True);
      end;

      { Leitura que devolve exatamente o mesmo conteúdo de uma anterior: não
        acrescenta nada. A evidência vira uma nota curta (o prompt não cresce
        com cópias do arquivo) e conta como rodada sem progresso. }
      SameReadIndex := -1;
      if ActionSuccess and FActionExecutor.ActionIsReadOnly(ActionName) then
      begin
        SameReadIndex := ReadResults.IndexOf(ActionResult);
        if SameReadIndex >= 0 then
        begin
          Inc(FailStreak);
          TraceAI(atlWarning, 'ExecuteWithTools', 'Leitura repetida sem novidade',
            Format('%s devolveu o mesmo conteúdo da EVIDÊNCIA %d; conta como rodada sem progresso.',
              [ActionName, PtrInt(ReadResults.Objects[SameReadIndex])]));
          ActionResult := Format('{ "ok" : true, "action" : "%s", "note" : "Conteúdo idêntico ao da EVIDÊNCIA %d: nada mudou. Não leia de novo. Se o código já atende ao pedido, responda ao usuário em texto dizendo que já está feito; se precisa mudar, envie ReplaceInFile com new_text diferente de old_text; se não consegue, diga isso ao usuário." }',
            [ActionName, PtrInt(ReadResults.Objects[SameReadIndex])]);
        end
        else
          ReadResults.AddObject(ActionResult, TObject(PtrInt(RoundNumber)));
      end;

      EvidenceRequest := EvidenceRequestText(ActionRequest);
      FileNow := '';
      if ActionSuccess and (SameText(ActionName, 'ReplaceInFile') or
        SameText(ActionName, 'WriteFile')) then
        FileNow := CurrentFileText(ActionResult);
      if FileNow <> '' then
        Evidence.Add(Format('EVIDÊNCIA %d'#10'AÇÃO: %s'#10+
          'PARÂMETROS/REQUISIÇÃO: %s'#10'RESULTADO REAL: %s'#10 +
          'ALTERAÇÃO JÁ APLICADA. CONTEÚDO ATUAL DO ARQUIVO (o código do PEDIDO ORIGINAL acima é de ANTES da alteração; use este):'#10'%s',
          [RoundNumber, ActionName, EvidenceRequest, ActionResult, FileNow]))
      else
        Evidence.Add(Format('EVIDÊNCIA %d'#10'AÇÃO: %s'#10+
          'PARÂMETROS/REQUISIÇÃO: %s'#10'RESULTADO REAL: %s',
          [RoundNumber, ActionName, EvidenceRequest, ActionResult]));

      TraceAI(atlInfo, 'ExecuteWithTools', 'Situação do ciclo',
        Format('Rodada %d • %s • alterações aplicadas: %d • rodadas sem progresso: %d • repetições recusadas seguidas: %d • chamadas %d/%d',
          [RoundNumber, StrUtils.IfThen(ActionSuccess, 'ferramenta OK', 'ferramenta falhou'),
           Applied.Count, FailStreak, RefusedStreak, FRouter.CallCount,
           FRouter.MaxCalls]),
        StrUtils.IfThen(Applied.Count > 0, 'Alterações aplicadas até agora:'#10 + AppliedText, ''));

      { Freio de laço: o modelo repete a mesma ação recusada ou só erra.
        Mais rodadas não ajudam; pede um resumo final sem ferramentas. }
      if (RefusedStreak >= 2) or (FailStreak >= 3) then
      begin
        TraceAI(atlWarning, 'ExecuteWithTools', 'Laço detectado: ciclo encerrado',
          Format('%d rodada(s) sem progresso, %d repetição(ões) recusada(s) seguida(s). A IA não está progredindo; pedindo resumo final sem ferramentas.',
            [FailStreak, RefusedStreak]));
        FinalPrompt := BuildPrompt(MNoteAIRoleName(ARole),
          'encerrar o pedido com um resumo honesto ao usuário',
          'NÃO use ferramentas; NÃO responda com JSON; responda em português, em texto; seja honesto: se o código já atendia ao pedido, diga que já estava feito e mostre onde; diga o que foi alterado e o que não foi possível fazer, sem inventar',
          'PEDIDO ORIGINAL:'#10 + AQuestion + #10#10 +
          'ALTERAÇÕES APLICADAS:'#10 +
          StrUtils.IfThen(Applied.Count > 0, AppliedText, '(nenhuma)'#10) + #10 +
          'EVIDÊNCIAS:'#10 + EvidenceJoined,
          'texto para o usuário');
        if ExecuteProfileCall(ARole, AKind + '_final_summary', FinalPrompt,
          ADeveloperMessage, ActionStep.Order, 1, FinalResponse, Dummy1) and
          (Trim(FinalResponse) <> '') and
          not IsActionRequest(FinalResponse, Dummy1, Dummy2) then
          AResponse := '_O ciclo de ferramentas foi encerrado porque a IA estava repetindo a mesma ação._'#10#10 +
            FinalResponse
        else if Applied.Count > 0 then
          AResponse := 'O ciclo de ferramentas foi encerrado porque a IA estava repetindo a mesma ação.'#10#10 +
            'Alterações aplicadas:'#10 + AppliedText + #10 +
            'Confira o arquivo no editor e peça o próximo ajuste se faltar algo.'
        else
          AResponse := 'O ciclo de ferramentas foi encerrado porque a IA estava repetindo a mesma ação sem conseguir alterar o arquivo. ' +
            'Nenhum arquivo foi modificado. Tente pedir a mudança de forma mais específica (por exemplo, qual função alterar).';
        Exit(True);
      end;
      if not BuildToolContinuationPrompt(ARole, AQuestion, Catalog,
        Evidence, OmittedEvidence, NextPrompt, AError) then
      begin
        TraceAI(atlError, 'ExecuteWithTools', 'Continuação impossível', AError);
        Exit(False);
      end;
      TraceAI(atlInfo, 'ExecuteWithTools', 'Continuação com evidências',
        Format('%d evidência(s) no prompt; %d omitida(s).',
          [Evidence.Count, OmittedEvidence]));

      RemainingCalls := FRouter.MaxCalls - FRouter.CallCount;
      if RemainingCalls <= 0 then
      begin
        AError := Format('Sessão interrompida pelo freio global após %d rodada(s); %d chamada(s) restante(s).',
          [RoundNumber, RemainingCalls]);
        Exit(False);
      end;
      ActiveRole := ARole;
      if (not ActionSuccess) and
        ((Applied.Count > 0) or SameText(ActionName, 'Compile') or
         SameText(ActionName, 'RunTests') or SameText(ActionName, 'RunProject')) and
        FProfiles.Profile(airRecovery).Config.Enabled and
        (Assigned(FOnProfileCall) or
         (Trim(FProfiles.Profile(airRecovery).Config.ModelName) <> '')) then
      begin
        ActiveRole := airRecovery;
        if not RecoveryUsed then
        begin
          RecoveryUsed := True;
          TraceAI(atlDecision, 'ExecuteWithTools',
            'Acionando IA de Recuperação após erro',
            'Falha em ' + ActionName + ' após execução/alteração de software.');
        end;
      end;
      Result := ExecuteWithPolicy(ActiveRole, AKind + '_after_tool', NextPrompt,
        ADeveloperMessage, ActionStep.Order, AResponse, AError);
    end;

    if Result and (not AReadOnlyOnly) and (PromiseNudgeCount < 2) and
      (RoundNumber < RoundLimit) and (FRouter.MaxCalls - FRouter.CallCount > 0) and
      LooksLikePromisedAction(AResponse) then
    begin
      Inc(PromiseNudgeCount);
      TraceAI(atlWarning, 'ExecuteWithTools', 'IA prometeu ação sem JSON',
        Format('Cobrança %d para emitir o JSON da ferramenta anunciada.',
          [PromiseNudgeCount]),
        AITraceBlock('RESPOSTA SEM JSON', AResponse));
      NudgePrompt := BuildActionNudgePrompt(AResponse);
      Result := ExecuteWithPolicy(ARole, AKind + '_action_nudge', NudgePrompt,
        ADeveloperMessage, ParentOrder, AResponse, AError);
      Continue;
    end;
    Break;
    until False;
  finally
    if Result then
      TraceAI(atlInfo, 'ExecuteWithTools', 'Fim do ciclo com ferramentas',
        Format('Resposta final após %d rodada(s).', [RoundNumber]))
    else
      TraceAI(atlError, 'ExecuteWithTools', 'Ciclo encerrado com falha',
        Format('Após %d rodada(s): %s', [RoundNumber, AError]));
    ReadResults.Free;
    Applied.Free;
    Evidence.Free;
  end;
end;

function TMNoteAIService.ValidateTriage(const AJSON: string;
  out AConfidence: Double; out ANeedsContext: Boolean;
  out AError: string): Boolean;
var
  Data: TJSONData;
  Root: TJSONObject;
begin
  Result := False;
  AConfidence := 0;
  ANeedsContext := False;
  AError := '';
  if (Trim(AJSON) = '') or (Trim(AJSON)[1] <> '{') then
  begin AError := 'A Triagem deve retornar somente JSON puro.'; Exit; end;
  Data := nil;
  try
    try
      Data := GetJSON(AJSON);
      if not (Data is TJSONObject) then begin AError := 'Objeto JSON esperado.'; Exit; end;
      Root := TJSONObject(Data);
      if (Root.Find('intention') = nil) or (Root.Find('confidence') = nil) or
        (Root.Find('entities') = nil) or (Root.Find('summary') = nil) or
        (Root.Find('needs_context') = nil) then
      begin AError := 'Campos obrigatórios da Triagem ausentes.'; Exit; end;
      if (Root.Find('intention').JSONType <> jtString) or
        (Root.Find('confidence').JSONType <> jtNumber) or
        not (Root.Find('entities') is TJSONArray) or
        (Root.Find('summary').JSONType <> jtString) or
        (Root.Find('needs_context').JSONType <> jtBoolean) or
        ((Root.Find('question') <> nil) and
         (Root.Find('question').JSONType <> jtString)) then
      begin AError := 'Tipos de campos inválidos no contrato da Triagem.'; Exit; end;
      AConfidence := Root.Floats['confidence'];
      ANeedsContext := Root.Booleans['needs_context'];
      Result := (AConfidence >= 0) and (AConfidence <= 1);
      if not Result then AError := 'confidence deve estar entre 0 e 1.';
    except
      on E: Exception do AError := E.Message;
    end;
  finally
    Data.Free;
  end;
end;

function TMNoteAIService.ExecuteTriage(const AInput,
  ADeveloperMessage: string; out AOutput: string; out AConfidence: Double;
  out ANeedsContext: Boolean; out AError: string): Boolean;
var
  Parts, Intentions, Summaries, Questions, Entities: TStringList;
  TemplatePrompt, Prompt, RawOutput, ValidationError: string;
  TemplateEstimate: TMNoteTokenEstimate;
  Data: TJSONData;
  Root, Aggregate: TJSONObject;
  EntityArray: TJSONArray;
  PartConfidence: Double;
  PartNeedsContext, IndivisibleOverflow, CorrectionUsed: Boolean;
  AvailableBudget, I, J, ParentOrder: Integer;
begin
  Result := False;
  AOutput := '';
  AConfidence := 1.0;
  ANeedsContext := False;
  AError := '';
  Parts := TStringList.Create;
  Intentions := TStringList.Create;
  Summaries := TStringList.Create;
  Questions := TStringList.Create;
  Entities := TStringList.Create;
  Entities.Sorted := True;
  Entities.Duplicates := dupIgnore;
  try
    TemplatePrompt := BuildPrompt('Triagem',
      'classificar a intenção sem produzir a resposta final',
      'não executar ações; não escolher provider/modelo; JSON puro', '',
      '{"intention":"...","confidence":0.0,"entities":[],"summary":"...","needs_context":false,"question":""}');
    TemplateEstimate := FTokenEstimator.Estimate(TemplatePrompt, 0);
    AvailableBudget := FProfiles.Profile(airTriage).Config.InputBudget -
      TemplateEstimate.TotalWithMargin;
    if AvailableBudget < 64 then
    begin
      AError := 'O orçamento da Triagem não comporta o próprio contrato.';
      Exit;
    end;
    { Sem inicializar, esta variável ficava com lixo quando a entrada cabia
      inteira, e até "oi" era tratado como "entrada indivisível". }
    IndivisibleOverflow := False;
    if FTokenEstimator.Estimate(AInput, 0).TotalWithMargin <= AvailableBudget then
      Parts.Add(AInput)
    else if not FRouter.SplitTriage(AInput, AvailableBudget,
      FTokenEstimator, Parts, IndivisibleOverflow) then
    begin
      AError := 'Não foi possível dividir a entrada para Triagem.';
      Exit;
    end;
    if IndivisibleOverflow then
    begin
      AError := 'TRIAGE_INDIVISIBLE_OVERFLOW';
      TraceAI(atlWarning, 'ExecuteTriage', 'Entrada indivisível',
        'Um trecho sozinho excede o orçamento da Triagem.');
      Exit;
    end;
    TraceAI(atlInfo, 'ExecuteTriage', 'Entrada preparada',
      Format('%d parte(s); orçamento disponível %d tokens.',
        [Parts.Count, AvailableBudget]));

    CorrectionUsed := False;
    ParentOrder := 0;
    for I := 0 to Parts.Count - 1 do
    begin
      Prompt := BuildPrompt('Triagem',
        'classificar a intenção sem produzir a resposta final',
        'não executar ações; não escolher provider/modelo; JSON puro; parte ' +
          IntToStr(I + 1) + ' de ' + IntToStr(Parts.Count), Parts[I],
        '{"intention":"...","confidence":0.0,"entities":[],"summary":"...","needs_context":false,"question":""}');
      if not ExecuteProfileCall(airTriage, 'triage_part', Prompt,
        ADeveloperMessage, ParentOrder, 1, RawOutput, AError) then Exit;
      ParentOrder := FSession.Count;
      if not ValidateTriage(RawOutput, PartConfidence, PartNeedsContext,
        ValidationError) then
      begin
        if CorrectionUsed then
        begin
          AError := 'Contrato de Triagem inválido: ' + ValidationError;
          Exit;
        end;
        CorrectionUsed := True;
        TraceAI(atlWarning, 'ExecuteTriage', 'Contrato da Triagem inválido',
          ValidationError + ' • solicitando correção.', RawOutput);
        Prompt := 'Corrija somente o contrato JSON da Triagem. Erro: ' +
          ValidationError + LineEnding + 'Resposta anterior:' + LineEnding +
          RawOutput;
        if not ExecuteProfileCall(airTriage, 'triage_contract_correction',
          Prompt, ADeveloperMessage, ParentOrder, 2, RawOutput, AError) then Exit;
        ParentOrder := FSession.Count;
        if not ValidateTriage(RawOutput, PartConfidence,
          PartNeedsContext, ValidationError) then
        begin
          AError := 'Contrato de Triagem inválido: ' + ValidationError;
          TraceAI(atlError, 'ExecuteTriage', 'Correção também inválida', AError,
            RawOutput);
          Exit;
        end;
      end;
      TraceAI(atlDecision, 'ExecuteTriage',
        Format('Parte %d/%d classificada', [I + 1, Parts.Count]),
        Format('confiança %s • precisa de contexto: %s',
          [FormatFloat('0.00', PartConfidence), AITraceBool(PartNeedsContext)]),
        RawOutput);
      if Parts.Count = 1 then AOutput := RawOutput;
      if PartConfidence < AConfidence then AConfidence := PartConfidence;
      ANeedsContext := ANeedsContext or PartNeedsContext;
      Data := GetJSON(RawOutput);
      try
        Root := TJSONObject(Data);
        Intentions.Add(Root.Strings['intention']);
        Summaries.Add(Root.Strings['summary']);
        if (Root.Find('question') <> nil) and
          (Trim(Root.Strings['question']) <> '') then
          Questions.Add(Root.Strings['question']);
        EntityArray := TJSONArray(Root.Find('entities'));
        for J := 0 to EntityArray.Count - 1 do
          if EntityArray.Items[J].JSONType = jtString then
            Entities.Add(EntityArray.Strings[J]);
      finally
        Data.Free;
      end;
    end;

    if Parts.Count > 1 then
    begin
      Aggregate := TJSONObject.Create;
      try
        if Intentions.Count = 0 then Aggregate.Add('intention', 'unknown')
        else
        begin
          Intentions.Sort;
          if SameText(Intentions[0], Intentions[Intentions.Count - 1]) then
            Aggregate.Add('intention', Intentions[0])
          else
            Aggregate.Add('intention', 'multiple');
        end;
        Aggregate.Add('confidence', AConfidence);
        EntityArray := TJSONArray.Create;
        for I := 0 to Entities.Count - 1 do EntityArray.Add(Entities[I]);
        Aggregate.Add('entities', EntityArray);
        Aggregate.Add('summary', Trim(Summaries.Text));
        Aggregate.Add('needs_context', ANeedsContext);
        Aggregate.Add('question', Trim(Questions.Text));
        AOutput := Aggregate.AsJSON;
      finally
        Aggregate.Free;
      end;
    end;
    Result := True;
  finally
    Entities.Free;
    Questions.Free;
    Summaries.Free;
    Intentions.Free;
    Parts.Free;
  end;
end;

function TMNoteAIService.ExecutePlanning(const AInput,
  ADeveloperMessage: string; out AOutput, AError: string): Boolean;
var
  UnderstandPrompt, UnderstandJSON, Questions, ValidationError,
  PlanPrompt, PlanJSON: string;
  Ready: Boolean;
  Plan: TJSONObject;
  ParentOrder: Integer;
begin
  Result := False;
  AOutput := '';
  AError := '';
  UnderstandPrompt := BuildPrompt('Gestão — Entender',
    'confirmar o objetivo e decidir se há informação suficiente para planejar',
    'não gerar tarefas; não executar ferramentas; não inferir resposta para ambiguidade; JSON puro',
    AInput,
    '{"objective":"...","scopes":[],"assumptions":[],"ambiguities":[],"questions":[],"ready_to_plan":true}');
  if not ExecuteProfileCall(airManagement, 'planning_understand',
    UnderstandPrompt, ADeveloperMessage, 0, 1, UnderstandJSON, AError) then Exit;
  if not TMNoteAIPlanContract.ValidateUnderstanding(UnderstandJSON, Ready,
    Questions, ValidationError) then
  begin
    UnderstandPrompt := 'Corrija somente o contrato JSON da etapa Entender. ' +
      'Não acrescente markdown ou explicações. Erro: ' + ValidationError +
      LineEnding + 'Resposta anterior:' + LineEnding + UnderstandJSON;
    if not ExecuteProfileCall(airManagement, 'planning_understand_correction',
      UnderstandPrompt, ADeveloperMessage, FSession.Count, 2,
      UnderstandJSON, AError) then Exit;
    if not TMNoteAIPlanContract.ValidateUnderstanding(UnderstandJSON, Ready,
      Questions, ValidationError) then
    begin
      AError := 'Contrato da etapa Entender inválido: ' + ValidationError +
        LineEnding + 'Resposta bruta: ' + UnderstandJSON;
      Exit;
    end;
  end;
  TraceAI(atlDecision, 'ExecutePlanning', 'Etapa Entender concluída',
    'Pronto para planejar: ' + AITraceBool(Ready), UnderstandJSON);
  if not Ready then
  begin
    TraceAI(atlWarning, 'ExecutePlanning', 'Planejamento interrompido',
      'A IA de Gestão precisa de mais informações.', Questions);
    AOutput := 'PLANNING_NEEDS_INFORMATION' + LineEnding + UnderstandJSON;
    Exit(True);
  end;

  ParentOrder := FSession.Count;
  PlanPrompt := BuildPrompt('Gestão — Planejar',
    'gerar um plano executável no schema leve do projeto MNote2',
    'usar caminhos relativos reais obtidos pelas ferramentas; caminho incerto fica vazio e é explicado em notes; ' +
    'não alterar arquivos; JSON puro; todos os campos são obrigatórios',
    'PEDIDO:'#10 + AInput + #10'ENTENDIMENTO VALIDADO:'#10 + UnderstandJSON +
      #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
      FActionExecutor.DescribeActionsFor(AInput, True),
    '{"tasks":[{"id":"T001","epic_id":"E001","title":"...",' +
      '"description":"...","acceptance_criteria":"...","priority":"normal",' +
      '"status":"draft","dependency_type":"serial","dependencies":[],' +
      '"can_run_in_parallel":false,"estimated_hours":{"intern":1,"junior":1,' +
      '"mid_level":1,"senior":1},"suggested_skill_level":"mid_level",' +
      '"assigned_skill_level":"mid_level","assigned_to":"",' +
      '"responsible_profile":"DEV","estimated_duration_days":1,' +
      '"deliverable":"...","notes":"","progress_percent":0,' +
      '"revision_created":1,"revision_updated":1,"long_description":"...",' +
      '"files_affected":[],"must_not_do":[],"commits":[],"exclusive_files":[],' +
      '"origin":{}}],"dependencies":[],"execution_plan":[],"parallel_groups":[],' +
      '"milestones":[],"gantt":[],"timeline":[],"risk_map":[]}');
  if not ExecuteWithTools(airManagement, 'planning_generate', PlanPrompt,
    ADeveloperMessage, ParentOrder, PlanJSON, AError) then Exit;
  Plan := nil;
  if not TMNoteAIPlanContract.ParsePlan(PlanJSON, Plan, ValidationError) then
  begin
    TraceAI(atlWarning, 'ExecutePlanning', 'Contrato do plano inválido',
      ValidationError + ' • solicitando correção.', PlanJSON);
    PlanPrompt := 'Corrija somente o contrato JSON do plano. Não acrescente ' +
      'markdown nem invente caminhos. Erro: ' + ValidationError + LineEnding +
      'Resposta anterior:' + LineEnding + PlanJSON;
    if not ExecuteProfileCall(airManagement, 'planning_contract_correction',
      PlanPrompt, ADeveloperMessage, FSession.Count, 2, PlanJSON, AError) then Exit;
    if not TMNoteAIPlanContract.ParsePlan(PlanJSON, Plan,
      ValidationError) then
    begin
      AError := 'Contrato de plano inválido: ' + ValidationError +
        LineEnding + 'Resposta bruta: ' + PlanJSON;
      Exit;
    end;
  end;
  Plan.Free;
  AOutput := PlanJSON;
  TraceAI(atlResponse, 'ExecutePlanning', 'Plano validado',
    Format('%d caracteres', [Length(PlanJSON)]), PlanJSON);
  Result := True;
end;

{ Texto digitado pelo usuário (seção "PEDIDO DO USUÁRIO:" do contexto). }
function MNoteUserRequestText(const AInput: string): string;
var
  Mark: string;
  P, E: Integer;
begin
  Result := AInput;
  Mark := 'PEDIDO DO USUÁRIO:'#10;
  P := Pos(Mark, AInput);
  if P <= 0 then Exit;
  Result := Copy(AInput, P + Length(Mark), MaxInt);
  E := Pos(#10#10, Result);
  if E > 0 then Result := Copy(Result, 1, E - 1);
  Result := Trim(Result);
end;

function MNoteExtractTaskSection(const AInput: string): string;
const
  Mark = '=== TAREFA A EXECUTAR ===';
var
  P, NextSec: Integer;
begin
  P := Pos(Mark, AInput);
  if P <= 0 then
    Exit(AInput);
  Result := Copy(AInput, P + Length(Mark), MaxInt);
  NextSec := Pos(#10'=== ', Result);
  if NextSec > 0 then
    Result := Copy(Result, 1, NextSec - 1);
  Result := Trim(Result);
end;

function MNoteLooksLikeDatabase(const AText: string): Boolean;
const
  Words: array[0..42] of string = (
    'banco de dados', 'database', ' sql', 'sql ', '.sql', 'sqlite',
    'postgres', 'postgresql', 'mysql', 'mariadb', 'firebird', 'oracle',
    'sqlserver', 'mssql', 'tabela', 'tabelas', 'create table', 'alter table',
    'drop table', 'foreign key', 'primary key', 'chave primaria',
    'chave primária', 'chave estrangeira', 'esquema do banco',
    'dicionario de dados', 'dicionário de dados', 'migration', 'migracao',
    'migração', 'consulta sql', 'query', 'queries', 'select ', 'insert into',
    'delete from', 'stored procedure', 'trigger', 'zeos', 'zquery',
    'zconnection', 'tsqlquery', 'tfdquery');
var
  T: string;
  I: Integer;
begin
  T := ' ' + LowerCase(AText) + ' ';
  Result := False;
  for I := Low(Words) to High(Words) do
    if Pos(Words[I], T) > 0 then Exit(True);
end;

function MNoteLooksLikeRecoveryTask(const ATaskSection: string): Boolean;
const
  Markers: array[0..8] of string = (
    'atenção, a tentativa anterior falhou:',
    'atencao, a tentativa anterior falhou:',
    'corrigir falha', 'corrigir erro', 'não foi atendida',
    'nao foi atendida', 'apresentou erro', 'erro de compilação',
    'falhou na validação');
var
  T: string;
  I: Integer;
begin
  T := LowerCase(ATaskSection);
  Result := False;
  for I := Low(Markers) to High(Markers) do
    if Pos(Markers[I], T) > 0 then Exit(True);
end;

function MNoteLooksLikeRecoveryDemand(const AText: string): Boolean;
const
  Markers: array[0..14] of string = (
    'não funcionou', 'nao funcionou', 'não atendeu', 'nao atendeu',
    'não foi atendida', 'nao foi atendida', 'deu erro', 'apresentou erro',
    'continua com erro', 'quebrou', 'erro depois da', 'erro após',
    'erro apos', 'recuperação', 'recuperacao');
var
  T: string;
  I: Integer;
begin
  T := LowerCase(AText);
  Result := False;
  for I := Low(Markers) to High(Markers) do
    if Pos(Markers[I], T) > 0 then Exit(True);
end;

function MNoteLooksLike3DModel(const AText: string): Boolean;
const
  Words: array[0..16] of string = (
    'modelo 3d', 'modelos 3d', ' 3d ', ' 3d.', ' 3d,', 'objeto 3d',
    'malha 3d', 'mesh', 'tripo3d', 'tripo', '.glb', '.gltf', '.obj',
    '.fbx', '.stl', '.blend', 'escultura 3d');
var
  T: string;
  I: Integer;
begin
  T := ' ' + LowerCase(AText) + ' ';
  Result := False;
  for I := Low(Words) to High(Words) do
    if Pos(Words[I], T) > 0 then Exit(True);
end;

function MNoteBuild3DTaskJSON(const AResponseText, ATargetRelPath: string): string;
var
  Root, FileObj, MetaObj: TJSONObject;
  FilesArr: TJSONArray;
begin
  Root := TJSONObject.Create;
  MetaObj := TJSONObject.Create;
  try
    MetaObj.Add('provider', 'Tripo3D');
    MetaObj.Add('response', AResponseText);
    Root.Add('summary', AResponseText);
    FilesArr := TJSONArray.Create;
    FileObj := TJSONObject.Create;
    FileObj.Add('path', ATargetRelPath);
    FileObj.Add('content', MetaObj.FormatJSON);
    FilesArr.Add(FileObj);
    Root.Add('files', FilesArr);
    Root.Add('subtasks', TJSONArray.Create);
    Result := Root.AsJSON;
  finally
    MetaObj.Free;
    Root.Free;
  end;
end;

function MNoteLooksLikeImage(const AText: string): Boolean;
const
  Words: array[0..27] of string = (
    'imagem', 'imagens', 'image', 'images', 'icone', 'ícone', 'icones',
    'ícones', ' icon', 'icons', '.ico', 'logo', 'logotipo', 'logomarca',
    'banner', 'ilustracao', 'ilustração', 'sprite', 'sprites', 'favicon',
    'avatar', 'thumbnail', 'textura', 'wallpaper', 'gerar png', 'criar png',
    'gerar jpg', 'criar jpg');
var
  T: string;
  I: Integer;
begin
  T := ' ' + LowerCase(AText) + ' ';
  Result := False;
  for I := Low(Words) to High(Words) do
    if Pos(Words[I], T) > 0 then Exit(True);
end;

function MNoteLooksLikeVideo(const AText: string): Boolean;
const
  Words: array[0..25] of string = (
    'filme', 'filmes', 'video', 'vídeo', 'videos', 'vídeos', 'animacao',
    'animação', 'animacoes', 'animações', 'clipe', 'clipes', ' clip',
    'trailer', 'trailers', 'vinheta', 'cinematica', 'cinemática', '.mp4',
    '.mov', '.avi', '.mkv', '.webm', 'gerar mp4', 'criar mp4', 'sora');
var
  T: string;
  I: Integer;
begin
  T := ' ' + LowerCase(AText) + ' ';
  Result := False;
  for I := Low(Words) to High(Words) do
    if Pos(Words[I], T) > 0 then Exit(True);
end;

function MNoteExtractMediaPrompt(const ATaskSection: string): string;
var
  Lines: TStringList;
  I: Integer;
  Line, Title, Desc, Details: string;
begin
  Title := '';
  Desc := '';
  Details := '';
  Lines := TStringList.Create;
  try
    Lines.Text := StringReplace(ATaskSection, #13#10, #10, [rfReplaceAll]);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if Pos('Título:', Line) = 1 then
        Title := Trim(Copy(Line, Length('Título:') + 1, MaxInt))
      else if Pos('Descrição:', Line) = 1 then
        Desc := Trim(Copy(Line, Length('Descrição:') + 1, MaxInt))
      else if Pos('Detalhes:', Line) = 1 then
        Details := Trim(Copy(Line, Length('Detalhes:') + 1, MaxInt));
    end;
  finally
    Lines.Free;
  end;
  Result := Trim(Title);
  if Desc <> '' then
  begin
    if Result <> '' then Result := Result + ': ';
    Result := Result + Desc;
  end;
  if Details <> '' then
  begin
    if Result <> '' then Result := Result + ' — ';
    Result := Result + Details;
  end;
  if Result = '' then Result := Trim(ATaskSection);
end;

function MNoteExtractMediaTargetPath(const ATaskSection, ADefaultPath: string;
  const AExts: array of string): string;
var
  Lower, Token: string;
  I, K, StartIdx: Integer;
begin
  Result := ADefaultPath;
  Lower := LowerCase(ATaskSection);
  for K := Low(AExts) to High(AExts) do
  begin
    I := Pos(AExts[K], Lower);
    if I > 0 then
    begin
      StartIdx := I;
      while (StartIdx > 1) and not (ATaskSection[StartIdx - 1] in [' ', #9, #10, #13, '"', '''', '(', '[', ':']) do
        Dec(StartIdx);
      Token := Trim(Copy(ATaskSection, StartIdx, I + Length(AExts[K]) - StartIdx));
      Token := StringReplace(Token, '\', '/', [rfReplaceAll]);
      if (Token <> '') and (ExtractFileDrive(Token) = '') and (Pos('..', Token) = 0) then
        Exit(Token);
    end;
  end;
end;

function MNoteBuildMediaTaskJSON(const ASummaryPrefix, ATempFile,
  ATargetRelPath: string): string;
var
  Root, FileObj: TJSONObject;
  FilesArr: TJSONArray;
begin
  Root := TJSONObject.Create;
  try
    Root.Add('summary', ASummaryPrefix + ATargetRelPath);
    FilesArr := TJSONArray.Create;
    FileObj := TJSONObject.Create;
    FileObj.Add('path', ATargetRelPath);
    FileObj.Add('source_file', ATempFile);
    FilesArr.Add(FileObj);
    Root.Add('files', FilesArr);
    Root.Add('subtasks', TJSONArray.Create);
    Result := Root.AsJSON;
  finally
    Root.Free;
  end;
end;

{ Pedido com cara de implementação (criar/implementar/desenvolver...): só
  esses passam pela decisão de fatiamento; perguntas e ajustes não. }
function MNoteLooksLikeImplementation(const ARequest: string): Boolean;
const
  Words: array[0..17] of string = ('implement', ' crie', ' criar', ' cria ',
    'desenvolv', 'constru', ' monte', ' montar', ' faça', ' faca', ' fazer',
    ' gere ', ' gerar', 'adicion', 'acrescent', 'sistema', 'aplicativo',
    'funcionalidade');
var
  T: string;
  I: Integer;
begin
  T := ' ' + LowerCase(ARequest) + ' ';
  Result := False;
  for I := Low(Words) to High(Words) do
    if Pos(Words[I], T) > 0 then Exit(True);
end;

{ Pergunta à Triagem (ou à IA principal se Triagem estiver indisponível):
  o pedido precisa ser separado em tarefas antes de ser executado? }
function TMNoteAIService.DecideTaskSplit(const AInput, ATriageJSON: string;
  out AReason, ASuggestedTasks: string): Boolean;
var
  Request, Prompt, Response, CallError, Lower, TriageBlock, TaskText: string;
  SplitRole: TMNoteAIRole;
  Data, TasksData: TJSONData;
  Obj: TJSONObject;
  TasksArr: TJSONArray;
  TasksList: TStringList;
  StartPos, EndPos, I: Integer;
begin
  Result := False;
  AReason := '';
  ASuggestedTasks := '';
  Request := MNoteUserRequestText(AInput);
  if FProfiles.Profile(airTriage).Config.Enabled and
    (Assigned(FOnProfileCall) or
     (Trim(FProfiles.Profile(airTriage).Config.ModelName) <> '')) then
    SplitRole := airTriage
  else
    SplitRole := airLightWork;
  if (SplitRole <> airTriage) and (not MNoteLooksLikeImplementation(Request)) then
    Exit;
  if Trim(ATriageJSON) <> '' then
    TriageBlock := #10#10'TRIAGEM INICIAL:'#10 + ATriageJSON
  else
    TriageBlock := '';
  Prompt := BuildPrompt('Triagem — Separação em Tarefas',
    'entender o escopo do pedido e decidir se ele precisa ser separado em tarefas antes de ser executado',
    'não executar nada; não escrever código; responder somente JSON puro em uma linha',
    'PEDIDO DO USUÁRIO:'#10 + Request + TriageBlock + #10#10 +
    'CRITÉRIO:'#10 +
    '- dividir=true quando o pedido exige 2 ou mais funcionalidades/partes distintas, ' +
    'implementar algo novo que precisa de código e testes, ou criar/alterar vários arquivos;'#10 +
    '- dividir=false para ajuste pequeno, correção pontual numa função, pergunta ou explicação.',
    '{"dividir":true,"motivo":"...","tarefas":["tarefa 1","tarefa 2"]} ou {"dividir":false,"motivo":"..."}');
  if not ExecuteProfileCall(SplitRole, 'split_decision', Prompt, '', 0, 1,
    Response, CallError) then
  begin
    TraceAI(atlWarning, 'DecideTaskSplit', 'Decisão de fatiamento falhou',
      CallError + ' • seguindo sem dividir.');
    Exit;
  end;
  StartPos := Pos('{', Response);
  EndPos := LastDelimiter('}', Response);
  Data := nil;
  if (StartPos > 0) and (EndPos > StartPos) then
  try
    try
      Data := GetJSON(Copy(Response, StartPos, EndPos - StartPos + 1));
      if Data is TJSONObject then
      begin
        Obj := TJSONObject(Data);
        Result := Obj.Get('dividir', False);
        AReason := Obj.Get('motivo', '');
        TasksData := Obj.Find('tarefas');
        if TasksData is TJSONArray then
        begin
          TasksArr := TJSONArray(TasksData);
          TasksList := TStringList.Create;
          try
            for I := 0 to TasksArr.Count - 1 do
            begin
              if TasksArr.Items[I].JSONType = jtString then
                TaskText := Trim(TasksArr.Items[I].AsString)
              else if TasksArr.Items[I] is TJSONObject then
                TaskText := Trim(TJSONObject(TasksArr.Items[I]).Get('title', ''))
              else
                TaskText := '';
              if TaskText <> '' then TasksList.Add(TaskText);
            end;
            ASuggestedTasks := StringReplace(Trim(TasksList.Text),
              LineEnding, '; ', [rfReplaceAll]);
          finally
            TasksList.Free;
          end;
        end;
      end;
    except
      FreeAndNil(Data);
      Result := False;
      AReason := '';
      ASuggestedTasks := '';
    end;
  finally
    Data.Free;
  end;
  if (Data = nil) and (AReason = '') then
  begin
    Lower := LowerCase(Response);
    Result := (Pos('"dividir"', Lower) > 0) and (Pos('true', Lower) > 0) and
      (Pos('false', Lower) = 0);
  end;
  TraceAI(atlDecision, 'DecideTaskSplit',
    StrUtils.IfThen(Result, 'Pedido será dividido em tarefas', 'Pedido será feito direto'),
    StrUtils.IfThen(AReason <> '', AReason, Trim(Response)) +
      StrUtils.IfThen(ASuggestedTasks <> '', ' • tarefas: ' + ASuggestedTasks, ''));
end;

function TMNoteAIService.IsRoleAvailable(ARole: TMNoteAIRole): Boolean;
begin
  Result := FProfiles.Profile(ARole).Config.Enabled and
    (Assigned(FOnProfileCall) or
     (Trim(FProfiles.Profile(ARole).Config.ModelName) <> ''));
end;

function MNoteSpecialtyFromID(const AValue: string;
  out ARole: TMNoteAIRole): Boolean;
var
  S: string;
begin
  S := LowerCase(Trim(AValue));
  Result := True;
  if (S = 'database') or (S = 'banco') then ARole := airDatabase
  else if (S = 'image') or (S = 'imagem') then ARole := airImage
  else if (S = 'video') or (S = 'filmes') or (S = 'filme') then ARole := airVideo
  else if (S = 'model_3d') or (S = '3d') or (S = 'modelos_3d') then ARole := air3DModel
  else if (S = 'recovery') or (S = 'recuperacao') or (S = 'recuperação') then ARole := airRecovery
  else if (S = 'management') or (S = 'gestao') or (S = 'gestão') then ARole := airManagement
  else if (S = 'light_work') or (S = 'trabalho_leve') then ARole := airLightWork
  else Result := False;
end;

function TMNoteAIService.ClassifySpecialtyWithMainAI(const AText,
  ATriageJSON: string; out ARole: TMNoteAIRole; out AReason: string): Boolean;
var
  Prompt, Response, CallError, TriageBlock, SpecStr: string;
  Data: TJSONData;
  Obj: TJSONObject;
  StartPos, EndPos: Integer;
begin
  Result := False;
  ARole := airLightWork;
  AReason := '';
  if (Trim(AText) = '') or (not PrepareMainProfile) then Exit;
  if Trim(ATriageJSON) <> '' then
    TriageBlock := #10#10'TRIAGEM INICIAL:'#10 + ATriageJSON
  else
    TriageBlock := '';
  Prompt := BuildPrompt('IA principal — Classificador',
    'avaliar a demanda ou tarefa e classificar qual especialista do MNote2 deve atendê-la',
    'não executar ações; não escrever código; responder somente JSON puro em uma linha',
    'CONTEÚDO A CLASSIFICAR:'#10 + AText + TriageBlock + #10#10 +
    'ESPECIALISTAS DISPONÍVEIS:'#10 +
    '- database: criação/alteração de tabelas, SQL, migrações, queries, dicionário de dados, conexão/ORM de banco;'#10 +
    '- image: criação ou manipulação de imagens, ícones, logos, sprites, ilustrações;'#10 +
    '- video: criação ou manipulação de filmes, vídeos, animações, clipes;'#10 +
    '- model_3d: criação ou manipulação de modelos 3D, malhas (.glb/.obj/.fbx), Tripo3D;'#10 +
    '- recovery: erro após alteração de software, falha de compilação/teste, solução anterior não atendida;'#10 +
    '- management: planejamento ou tarefa geral de código/projeto/arquitetura;'#10 +
    '- light_work: pergunta, explicação ou ajuste pontual de código.',
    '{"especialidade":"light_work","motivo":"..."}');
  FUseMainProfile := True;
  try
    if not ExecuteProfileCall(airLightWork, 'classify_specialty', Prompt, '', 0,
      1, Response, CallError) then
    begin
      TraceAI(atlWarning, 'ClassifySpecialtyWithMainAI',
        'Classificação pela IA principal falhou; usando heurística', CallError);
      Exit;
    end;
  finally
    FUseMainProfile := False;
  end;
  StartPos := Pos('{', Response);
  EndPos := LastDelimiter('}', Response);
  Data := nil;
  if (StartPos > 0) and (EndPos > StartPos) then
  try
    try
      Data := GetJSON(Copy(Response, StartPos, EndPos - StartPos + 1));
      if Data is TJSONObject then
      begin
        Obj := TJSONObject(Data);
        SpecStr := Obj.Get('especialidade', '');
        if SpecStr = '' then SpecStr := Obj.Get('specialty', '');
        if SpecStr = '' then SpecStr := Obj.Get('role', '');
        AReason := Obj.Get('motivo', '');
        Result := MNoteSpecialtyFromID(SpecStr, ARole);
      end;
    except
      Data := nil;
    end;
  finally
    Data.Free;
  end;
  if Result then
    TraceAI(atlDecision, 'ClassifySpecialtyWithMainAI',
      'Especialidade avaliada: ' + MNoteAIRoleName(ARole),
      StrUtils.IfThen(AReason <> '', AReason, Trim(Response)))
  else
    TraceAI(atlWarning, 'ClassifySpecialtyWithMainAI',
      'Resposta de classificação inválida; usando heurística',
      Trim(Response));
end;

function TMNoteAIService.ResolveTargetRole(const AText, ATriageJSON: string;
  AIsTask: Boolean; ADefaultRole: TMNoteAIRole): TMNoteAIRole;
var
  ClassifiedRole: TMNoteAIRole;
  Reason: string;
begin
  Result := ADefaultRole;
  if ClassifySpecialtyWithMainAI(AText, ATriageJSON, ClassifiedRole, Reason) then
  begin
    if (ClassifiedRole in [air3DModel, airVideo, airImage, airRecovery,
      airDatabase]) and IsRoleAvailable(ClassifiedRole) then
      Exit(ClassifiedRole);
    Exit(ADefaultRole);
  end;
  if AIsTask and IsRoleAvailable(airRecovery) and MNoteLooksLikeRecoveryTask(AText) then
    Exit(airRecovery);
  if (not AIsTask) and IsRoleAvailable(airRecovery) and MNoteLooksLikeRecoveryDemand(AText) then
    Exit(airRecovery);
  if IsRoleAvailable(air3DModel) and MNoteLooksLike3DModel(AText) then
    Exit(air3DModel);
  if IsRoleAvailable(airVideo) and MNoteLooksLikeVideo(AText) then
    Exit(airVideo);
  if IsRoleAvailable(airImage) and MNoteLooksLikeImage(AText) then
    Exit(airImage);
  if IsRoleAvailable(airDatabase) and MNoteLooksLikeDatabase(AText) then
    Exit(airDatabase);
end;

function BuildTaskSplitDirective(const ASplitReason,
  ASuggestedTasks: string): string;
begin
  Result := 'DECISÃO DE PLANEJAMENTO (obrigatória): este pedido exige várias etapas' +
    StrUtils.IfThen(ASplitReason <> '', ' (' + ASplitReason + ')', '') + '. ' +
    StrUtils.IfThen(ASuggestedTasks <> '',
      'Tarefas sugeridas pela Triagem: ' + ASuggestedTasks + '. ', '') +
    'Sua PRIMEIRA resposta deve ser SOMENTE a ação PlanTasks com 3 a 7 tarefas pequenas, em ordem; ' +
    'cada tarefa com title, description (o que fazer, específico), acceptance_criteria, validation ' +
    'e files_affected (caminhos da ESTRUTURA DO PROJETO); a última tarefa cria e roda testes automatizados. ' +
    'Não altere arquivos antes do plano: o MNote2 executa e valida cada tarefa depois. ' +
    'Quando o PlanTasks voltar com sucesso, responda só com um resumo curto do plano.'#10#10;
end;

function TMNoteAIService.ExecuteRouted(AKind: TMNoteAIRequestKind;
  const AInput, ADeveloperMessage: string; out AResponse: string): Boolean;
var
  Estimate: TMNoteTokenEstimate;
  Route: TMNoteAIRoute;
  TriageOutput, TriageError, TriageInput, TriageNote, WorkPrompt, ErrorText: string;
  SmallTalkAction, SmallTalkJSON: string;
  SplitReason, SplitNote, SuggestedTasks: string;
  SplitTasks: Boolean;
  Confidence: Double;
  NeedsContext: Boolean;
  ParentOrder, OmittedLines: Integer;
  OverflowStep: TMNoteAISessionStep;
  TaskRole, AnswerRole: TMNoteAIRole;
  TaskSection, MediaPrompt, MediaResp, MediaPath, MediaPrefix: string;
begin
  Result := False;
  AResponse := '';
  FreeAndNil(FSession);
  FSession := TMNoteAISession.Create;
  FRouter.BeginSession;
  FSessionMemory.StartFlow(AInput, 'MNote2/MultiAI', '', 'IDE');
  Estimate := FTokenEstimator.Estimate(AInput, 0);
  TraceAI(atlRequest, 'ExecuteRouted', 'Início do fluxo roteado',
    Format('Tipo %s • ~%d tokens • ', [RequestKindName(AKind),
      Estimate.TotalWithMargin]) + AITraceShort(AInput, 100),
    AITraceKV(['tipo_pedido', RequestKindName(AKind),
      'tokens_estimados', IntToStr(Estimate.TotalWithMargin),
      'raiz_projeto', FProjectRoot,
      'max_chamadas', IntToStr(FRouter.MaxCalls),
      'max_tokens_sessao', IntToStr(FRouter.MaxEstimatedTokens)]) +
    AITraceBlock('ENTRADA', AInput) +
    AITraceBlock('MENSAGEM DE DESENVOLVEDOR', ADeveloperMessage));
  Route := FRouter.Route(AKind, Estimate.TotalWithMargin,
    FProfiles.Profile(airTriage).Config.InputBudget);
  TraceAI(atlDecision, 'ExecuteRouted', 'Rota escolhida',
    MNoteAIRoleName(Route.Role) + ' • ' + Route.Reason,
    AITraceKV(['papel', MNoteAIRoleName(Route.Role), 'motivo', Route.Reason,
      'divisao_necessaria', AITraceBool(Route.SplitRequired),
      'escalado', AITraceBool(Route.Escalated)]));
  if not FProfiles.Profile(Route.Role).Config.Enabled then
  begin
    SetError('O perfil ' + MNoteAIRoleName(Route.Role) + ' está desabilitado.');
    TraceAI(atlError, 'ExecuteRouted', 'Perfil da rota desabilitado', LastError);
    Exit;
  end;

  if AKind = aikPlanning then
  begin
    Result := ExecutePlanning(AInput, ADeveloperMessage, AResponse, ErrorText);
    if Result then ClearError else SetError(ErrorText);
    Exit;
  end;

  if AKind = aikTaskExecution then
  begin
    { Execução de tarefa: chamada direta ao perfil roteado com contrato JSON
      próprio (arquivos + subtarefas). Sem ferramentas: quem grava os arquivos
      é o painel de tarefas, após validação. }
    TaskSection := MNoteExtractTaskSection(AInput);
    TaskRole := ResolveTargetRole(TaskSection, '', True, Route.Role);
    if TaskRole <> Route.Role then
      TraceAI(atlDecision, 'ExecuteRouted',
        'Tarefa direcionada para ' + MNoteAIRoleName(TaskRole),
        'Classificação aplicada sobre a tarefa.');
    if TaskRole = air3DModel then
    begin
      MediaPrompt := MNoteExtractMediaPrompt(TaskSection);
      Result := ExecuteProfileCall(air3DModel, 'task_execution_3d', MediaPrompt,
        '', 0, 1, MediaResp, ErrorText);
      if Result then
      begin
        if (Trim(MediaResp) <> '') and (Trim(MediaResp)[1] = '{') then
          AResponse := MediaResp
        else
        begin
          MediaPath := MNoteExtractMediaTargetPath(TaskSection,
            'models3d/modelo_3d.tripo3d.json', ['.glb', '.gltf', '.obj', '.fbx', '.stl']);
          if Pos('.tripo3d.json', MediaPath) = 0 then
            MediaPath := MediaPath + '.tripo3d.json';
          AResponse := MNoteBuild3DTaskJSON(MediaResp, MediaPath);
        end;
        ClearError;
      end
      else
        SetError(ErrorText);
      Exit;
    end;
    if TaskRole = airVideo then
    begin
      MediaPrompt := MNoteExtractMediaPrompt(TaskSection);
      Result := ExecuteProfileCall(airVideo, 'task_execution_video', MediaPrompt,
        '', 0, 1, MediaResp, ErrorText);
      if Result then
      begin
        MediaPrefix := 'Filme gerado com sucesso em: ';
        if Pos(MediaPrefix, MediaResp) = 1 then
        begin
          MediaPath := Trim(Copy(MediaResp, Length(MediaPrefix) + 1, MaxInt));
          AResponse := MNoteBuildMediaTaskJSON('Filme gerado pela IA de Filmes: ',
            MediaPath, MNoteExtractMediaTargetPath(TaskSection,
              'videos/filme_gerado.mp4', ['.mp4', '.mov', '.avi', '.mkv', '.webm']));
        end
        else
          AResponse := MediaResp;
        ClearError;
      end
      else
        SetError(ErrorText);
      Exit;
    end;
    if TaskRole = airImage then
    begin
      MediaPrompt := MNoteExtractMediaPrompt(TaskSection);
      Result := ExecuteProfileCall(airImage, 'task_execution_image', MediaPrompt,
        '', 0, 1, MediaResp, ErrorText);
      if Result then
      begin
        MediaPrefix := 'Imagem gerada com sucesso em: ';
        if Pos(MediaPrefix, MediaResp) = 1 then
        begin
          MediaPath := Trim(Copy(MediaResp, Length(MediaPrefix) + 1, MaxInt));
          AResponse := MNoteBuildMediaTaskJSON('Imagem gerada pela IA de Imagem: ',
            MediaPath, MNoteExtractMediaTargetPath(TaskSection,
              'imgs/imagem_gerada.png', ['.png', '.jpg', '.jpeg', '.webp', '.bmp']));
        end
        else
          AResponse := MediaResp;
        ClearError;
      end
      else
        SetError(ErrorText);
      Exit;
    end;
    Result := ExecuteProfileCall(TaskRole, 'task_execution', AInput,
      ADeveloperMessage, 0, 1, AResponse, ErrorText);
    if Result then ClearError else SetError(ErrorText);
    Exit;
  end;

  { Saudação ou agradecimento ("oi", "bom dia", "obrigado"): uma resposta
    curta, sem catálogo de ferramentas. Com o catálogo e a ordem de EXECUTAR,
    o modelo local saía rodando ProjectInfo, SaveAll e RunProject para um "oi". }
  if (AKind = aikConversation) and (not Assigned(FOnProfileCall)) and
    MNoteAIIsSmallTalk(AInput) and PrepareMainProfile then
  begin
    TraceAI(atlDecision, 'ExecuteRouted', 'Conversa simples sem ferramentas',
      'Saudação/agradecimento: resposta direta da IA principal.',
      AITraceKV(['pedido', MNoteAIUserRequest(AInput)]));
    WorkPrompt := BuildPrompt('IA principal',
      'responder à mensagem do usuário de forma breve e cordial e, se fizer sentido, oferecer ajuda com o arquivo ou projeto aberto',
      'não usar ferramentas; não responder em JSON; não alterar nada; responder em poucas linhas, em português',
      BuildConversationContext(AInput),
      'texto curto ao usuário');
    FUseMainProfile := True;
    try
      Result := ExecuteProfileCall(airLightWork, 'small_talk', WorkPrompt,
        ADeveloperMessage, 0, 1, AResponse, ErrorText);
    finally
      FUseMainProfile := False;
    end;
    if Result and (Trim(AResponse) <> '') and
      (not IsActionRequest(AResponse, SmallTalkAction, SmallTalkJSON)) then
    begin
      ClearError;
      TraceAI(atlResponse, 'ExecuteRouted', 'Fim do fluxo roteado',
        Format('%d chamada(s) • %d caracteres • ', [FRouter.CallCount,
          Length(AResponse)]) + AITraceShort(AResponse, 100),
        AITraceBlock('RESPOSTA', AResponse));
      Exit(True);
    end;
    TraceAI(atlWarning, 'ExecuteRouted', 'Conversa simples sem resposta em texto',
      'Seguindo o fluxo com ferramentas.', ErrorText);
    Result := False;
    AResponse := '';
  end;

  if (AKind = aikConversation) and (not Assigned(FOnProfileCall)) and
    PrepareMainProfile then
  begin
    TraceAI(atlDecision, 'ExecuteRouted', 'Pergunta atendida pela IA principal',
      Format('%s / %s • contexto %d • entrada até %d tokens',
        [AITraceProviderName(FMainProfile.Config.Provider),
         FMainProfile.Config.ModelName, FMainProfile.Config.ContextWindow,
         FMainProfile.Config.InputBudget]));
    TriageOutput := '';
    TriageNote := '';
    if FProfiles.Profile(airTriage).Config.Enabled and
      (Trim(FProfiles.Profile(airTriage).Config.ModelName) <> '') then
    begin
      TriageInput := AInput;
      if FTokenEstimator.Estimate(TriageInput, 0).TotalWithMargin >
        Max(256, FProfiles.Profile(airTriage).Config.InputBudget - 600) then
        TriageInput := MNoteUserRequestText(AInput);
      if ExecuteTriage(TriageInput, '', TriageOutput, Confidence,
        NeedsContext, TriageError) then
      begin
        TraceAI(atlDecision, 'ExecuteRouted', 'Resultado da Triagem',
          Format('confiança %s • precisa de contexto: %s',
            [FormatFloat('0.00', Confidence), AITraceBool(NeedsContext)]),
          TriageOutput);
        TriageNote := 'ENTENDIMENTO DA TRIAGEM:'#10 + TriageOutput + #10#10;
      end
      else
      begin
        TraceAI(atlWarning, 'ExecuteRouted',
          'Triagem não concluída; seguindo com IA principal', TriageError);
        TriageOutput := '';
      end;
    end;
    FUseMainProfile := True;
    try
      SplitTasks := DecideTaskSplit(AInput, TriageOutput, SplitReason,
        SuggestedTasks);
    finally
      FUseMainProfile := False;
    end;
    if SplitTasks then
    begin
      SplitNote := BuildTaskSplitDirective(SplitReason, SuggestedTasks);
      AnswerRole := airLightWork;
    end
    else
    begin
      SplitNote := '';
      AnswerRole := ResolveTargetRole(MNoteUserRequestText(AInput) + ' ' +
        TriageOutput, TriageOutput, False, airLightWork);
    end;
    if AnswerRole = air3DModel then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para IA de Modelos 3D',
        'Classificada como criação ou manipulação de modelo 3D.');
      Result := ExecuteProfileCall(air3DModel, 'model3d_generation',
        MNoteUserRequestText(AInput), '', 0, 1, AResponse, ErrorText);
      if Result then ClearError else SetError(ErrorText);
    end
    else if AnswerRole = airVideo then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para IA de Filmes',
        'Classificada como criação ou manipulação de filme/vídeo.');
      Result := ExecuteProfileCall(airVideo, 'video_generation',
        MNoteUserRequestText(AInput), '', 0, 1, AResponse, ErrorText);
      if Result then ClearError else SetError(ErrorText);
    end
    else if AnswerRole = airImage then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para IA de Imagem',
        'Classificada como criação ou manipulação de imagem/ícone.');
      Result := ExecuteProfileCall(airImage, 'image_generation',
        MNoteUserRequestText(AInput), '', 0, 1, AResponse, ErrorText);
      if Result then ClearError else SetError(ErrorText);
    end
    else if AnswerRole in [airRecovery, airDatabase] then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para ' + MNoteAIRoleName(AnswerRole),
        'Classificada para especialista.');
      WorkPrompt := BuildPrompt(MNoteAIRoleName(AnswerRole),
        'atender ao pedido especializado com base na Triagem confirmada; quando o pedido for fazer algo, EXECUTAR usando as ferramentas declaradas',
        'alterar arquivos, projetos, tarefas e banco somente pelas ferramentas declaradas; uma ação JSON por resposta; ler antes de alterar; ao terminar, responder com um resumo do que foi feito',
        SplitNote + TriageNote + BuildConversationContext(AInput) + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
          FActionExecutor.DescribeActionsFor(AInput),
        'resposta direta ao usuário ou {"action":"Nome","parameters":{...}}');
      Result := ExecuteWithTools(AnswerRole, 'answer', WorkPrompt,
        ADeveloperMessage, 0, AResponse, ErrorText);
    end
    else
    begin
      WorkPrompt := BuildPrompt('IA principal',
        'atender ao pedido do usuário; quando o pedido for fazer algo (criar/preencher fontes, criar projeto, compilar, criar tarefas/subtarefas), EXECUTAR usando as ferramentas em vez de apenas descrever; depois de criar ou alterar um programa, executá-lo com RunProject (ou RunTests) e corrigir o que falhar',
        'alterar arquivos, projetos e tarefas somente pelas ferramentas declaradas; uma ação JSON por resposta; o código do ARQUIVO ATIVO já está no contexto (não precisa de ReadFile dele); antes de alterar, verificar se o código já atende ao pedido: se já atende, responder em texto que já está feito (sem ferramentas); se não for possível fazer, dizer isso com honestidade; usar os caminhos da ESTRUTURA DO PROJETO e nunca perguntar ao usuário onde fica um arquivo; avaliar se o pedido precisa ser fatiado: se exigir vários arquivos ou etapas (ex.: criar um projeto), criar o projeto se preciso (CreateProject) e chamar PlanTasks com tarefas claras, em ordem, com validação e testes automatizados, e depois só resumir; pedido simples: fazer direto; registrar convenções e decisões úteis com UpdateProjectMemory; ao terminar, responder com um resumo do que foi feito',
        SplitNote + TriageNote + BuildConversationContext(AInput) + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
          FActionExecutor.DescribeActionsFor(AInput),
        'resposta direta ao usuário ou {"action":"Nome","parameters":{...}}');
      FUseMainProfile := True;
      try
        Result := ExecuteWithTools(airLightWork, 'answer', WorkPrompt,
          ADeveloperMessage, 0, AResponse, ErrorText);
      finally
        FUseMainProfile := False;
      end;
    end;
  end
  else if AKind in [aikConversation, aikClassify, aikExtract] then
  begin
    if not ExecuteTriage(AInput, ADeveloperMessage, TriageOutput,
      Confidence, NeedsContext, TriageError) then
    begin
      if TriageError = 'TRIAGE_INDIVISIBLE_OVERFLOW' then
      begin
        TraceAI(atlDecision, 'ExecuteRouted', 'Escalada para Trabalho Leve',
          'Triagem não conseguiu dividir a entrada.');
        OverflowStep := FSession.AddStep(airTriage, 'triage_overflow', 0,
          Estimate.TotalWithMargin, 0,
          FProfiles.Profile(airTriage).Config.InputBudget, 1, AInput,
          FRouter.StepFingerprint(airTriage, AInput, aieLowConfidence));
        FSession.FinishStep(OverflowStep, 'escalated', '',
          'Unidade indivisível acima do orçamento; escalada para Trabalho Leve.', 0);
        WorkPrompt := BuildPrompt('Trabalho Leve',
          'atender ao pedido que não pôde ser dividido pela Triagem',
          'registrar a incerteza; não inventar contexto; usar somente ações declaradas',
          AInput + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
            FActionExecutor.DescribeActionsFor(AInput),
          'resposta direta ou ação JSON válida');
        WorkPrompt := FTokenEstimator.TruncateAtLine(WorkPrompt,
          FProfiles.Profile(airLightWork).Config.InputBudget, OmittedLines);
        Result := ExecuteWithTools(airLightWork, 'triage_escalation',
          WorkPrompt, ADeveloperMessage, OverflowStep.Order, AResponse,
          ErrorText);
        if Result then ClearError else SetError(ErrorText);
        Exit;
      end;
      SetError(TriageError);
      TraceAI(atlError, 'ExecuteRouted', 'Triagem falhou', TriageError);
      Exit;
    end;
    TraceAI(atlDecision, 'ExecuteRouted', 'Resultado da Triagem',
      Format('confiança %s • precisa de contexto: %s',
        [FormatFloat('0.00', Confidence), AITraceBool(NeedsContext)]),
      TriageOutput);
    if AKind <> aikConversation then
    begin
      AResponse := TriageOutput;
      Exit(True);
    end;
    if NeedsContext or (Confidence < 0.60) then
    begin
      TraceAI(atlWarning, 'ExecuteRouted', 'Resposta suspensa',
        'Confiança < 0,60 ou contexto insuficiente: pedindo confirmação ao usuário.');
      AResponse := 'Preciso confirmar algumas informações antes de responder. ' +
        'A Triagem registrou confiança ' + FormatFloat('0.00', Confidence) +
        '. Detalhes: ' + TriageOutput;
      Exit(True);
    end;
    ParentOrder := FSession.Count;
    SplitTasks := DecideTaskSplit(AInput, TriageOutput, SplitReason,
      SuggestedTasks);
    if SplitTasks then
    begin
      SplitNote := BuildTaskSplitDirective(SplitReason, SuggestedTasks);
      AnswerRole := airLightWork;
    end
    else
    begin
      SplitNote := '';
      AnswerRole := ResolveTargetRole(MNoteUserRequestText(AInput) + ' ' +
        TriageOutput, TriageOutput, False, airLightWork);
    end;
    if AnswerRole = air3DModel then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para IA de Modelos 3D',
        'Classificada como criação ou manipulação de modelo 3D.');
      Result := ExecuteProfileCall(air3DModel, 'model3d_generation',
        MNoteUserRequestText(AInput), '', 0, 1, AResponse, ErrorText);
      if Result then ClearError else SetError(ErrorText);
      Exit;
    end;
    if AnswerRole = airVideo then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para IA de Filmes',
        'Classificada como criação ou manipulação de filme/vídeo.');
      Result := ExecuteProfileCall(airVideo, 'video_generation',
        MNoteUserRequestText(AInput), '', 0, 1, AResponse, ErrorText);
      if Result then ClearError else SetError(ErrorText);
      Exit;
    end;
    if AnswerRole = airImage then
    begin
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para IA de Imagem',
        'Classificada como criação ou manipulação de imagem/ícone.');
      Result := ExecuteProfileCall(airImage, 'image_generation',
        MNoteUserRequestText(AInput), '', 0, 1, AResponse, ErrorText);
      if Result then ClearError else SetError(ErrorText);
      Exit;
    end;
    if AnswerRole <> airLightWork then
      TraceAI(atlDecision, 'ExecuteRouted',
        'Demanda direcionada para ' + MNoteAIRoleName(AnswerRole),
        'Classificada para especialista.');
    WorkPrompt := BuildPrompt(MNoteAIRoleName(AnswerRole),
      'atender ao pedido do usuário com base na Triagem confirmada; quando o pedido for fazer algo (criar/preencher fontes, criar projeto, compilar, criar tarefas/subtarefas), EXECUTAR usando as ferramentas em vez de apenas descrever',
      'alterar arquivos, projetos e tarefas somente pelas ferramentas declaradas; uma ação JSON por resposta; ler antes de alterar; ao terminar, responder com um resumo do que foi feito',
      SplitNote + 'TRIAGEM:'#10 + TriageOutput + #10'PEDIDO:'#10 + AInput +
      #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
        FActionExecutor.DescribeActionsFor(AInput),
      'resposta direta ao usuário ou {"action":"Nome","parameters":{...}}');
    Result := ExecuteWithTools(AnswerRole, 'answer', WorkPrompt,
      ADeveloperMessage, ParentOrder, AResponse, ErrorText);
  end
  else
  begin
    WorkPrompt := BuildPrompt(MNoteAIRoleName(Route.Role),
      'atender ao pedido roteado deterministicamente',
      'alterar arquivos, projetos e tarefas somente pelas ferramentas declaradas; uma ação JSON por resposta',
      AInput + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
        FActionExecutor.DescribeActionsFor(AInput),
      'resposta compatível com o pedido ou ação JSON válida');
    Result := ExecuteWithTools(Route.Role, RequestKindName(AKind), WorkPrompt,
      ADeveloperMessage, 0, AResponse, ErrorText);
  end;
  if Result then ClearError else SetError(ErrorText);
  if Result then
    TraceAI(atlResponse, 'ExecuteRouted', 'Fim do fluxo roteado',
      Format('%d chamada(s) • %d caracteres • ', [FRouter.CallCount,
        Length(AResponse)]) + AITraceShort(AResponse, 100),
      AITraceBlock('RESPOSTA', AResponse))
  else
    TraceAI(atlError, 'ExecuteRouted', 'Fluxo roteado falhou', ErrorText);
end;

function TMNoteAIService.SendQuestion(const AQuestion,
  ADeveloperMessage: string; out AResponse: string): Boolean;
begin
  if IsBusy then
  begin
    AResponse := '';
    SetError('Já existe uma operação de IA em andamento.');
    TraceAI(atlWarning, 'SendQuestion', 'Envio recusado', LastError);
    Exit(False);
  end;
  TraceAI(atlInfo, 'SendQuestion', 'Pergunta síncrona',
    'Executada na thread chamadora (bloqueante).');
  SetState(aisPreparing);
  SetState(aisSending);
  Result := ExecuteQuestion(AQuestion, ADeveloperMessage, AResponse);
  SetState(aisReceiving);
  if Result then SetState(aisCompleted) else SetState(aisFailed);
end;

function TMNoteAIService.SendQuestionPumped(const AQuestion,
  ADeveloperMessage: string; out AResponse: string): Boolean;
begin
  AResponse := '';
  FSilentSuccess := False;
  FSilentResponse := '';
  FSilentError := '';
  FSilentWorker := True;
  if not SendCodeActionAsync(aicaQuestion, AQuestion, ADeveloperMessage) then
  begin
    FSilentWorker := False;
    Exit(False);
  end;
  try
    while (FWorker <> nil) and not FWorker.Finished do
    begin
      Application.ProcessMessages;
      CheckSynchronize(20);
    end;
    { Garante que o Synchronize final (WorkerFinished) foi processado. }
    CheckSynchronize(0);
    Application.ProcessMessages;
  finally
    FSilentWorker := False;
  end;
  AResponse := FSilentResponse;
  Result := FSilentSuccess;
  if not Result and (FSilentError <> '') then SetError(FSilentError);
end;

function TMNoteAIService.SendProfileQuestion(ARole: TMNoteAIRole;
  const AQuestion, ADeveloperMessage: string; out AResponse: string): Boolean;
var
  ErrorText: string;
begin
  AResponse := '';
  if IsBusy then
  begin
    SetError('Já existe uma operação de IA em andamento.');
    Exit(False);
  end;
  ClearError;
  FLastJSON := '';
  FLastURL := '';
  SetState(aisPreparing);
  try
    EnsureProfileDefaults;
    FreeAndNil(FSession);
    FSession := TMNoteAISession.Create;
    FRouter.BeginSession;
    FSessionMemory.StartFlow(AQuestion, 'MNote2/ProfileChat', '', 'Chat');
    TraceAI(atlInfo, 'SendProfileQuestion', 'Pergunta direta a perfil',
      MNoteAIRoleName(ARole));
    SetState(aisSending);
    Result := ExecuteProfileCall(ARole, 'chat', AQuestion,
      ADeveloperMessage, 0, 1, AResponse, ErrorText);
    SetState(aisReceiving);
    if Result then
      SetState(aisCompleted)
    else
    begin
      SetError(ErrorText);
      SetState(aisFailed);
    end;
  except
    on E: Exception do
    begin
      SetError(E.Message);
      SetState(aisFailed);
      Result := False;
    end;
  end;
end;

function TMNoteAIService.SendAsync(const AQuestion,
  ADeveloperMessage: string): Boolean;
begin
  Result := SendCodeActionAsync(aicaQuestion, AQuestion, ADeveloperMessage);
end;

function TMNoteAIService.SendRoutedAsync(AKind: TMNoteAIRequestKind;
  const AQuestion, ADeveloperMessage: string): Boolean;
begin
  FPendingRequestKind := AKind;
  TraceAI(atlInfo, 'SendRoutedAsync', 'Pedido roteado enfileirado',
    'Tipo: ' + RequestKindName(AKind));
  Result := SendCodeActionAsync(aicaRouted, AQuestion, ADeveloperMessage);
end;

function TMNoteAIService.SendEvaluationAsync: Boolean;
begin
  Result := SendCodeActionAsync(aicaEvaluate, 'Avaliação do modelo', '');
end;

function TMNoteAIService.SendImageQuestionAsync(const AQuestion,
  AImageFile: string): Boolean;
begin
  if not FileExists(AImageFile) then
  begin
    SetError('Imagem não encontrada: ' + AImageFile);
    Exit(False);
  end;
  FImageFile := AImageFile;
  Result := SendCodeActionAsync(aicaImageQuestion, AQuestion, '');
end;

function TMNoteAIService.SendProfileTestAsync(ARole: TMNoteAIRole): Boolean;
var
  ConfigError, TestPrompt: string;
begin
  if not FProfiles.Profile(ARole).Config.Validate(ConfigError) then
  begin SetError(ConfigError); Exit(False); end;
  FPendingProfileRole := ARole;
  if MNoteAIRoleIsMedia(ARole) then
    TestPrompt := 'A minimal blue cube on a clean white studio background'
  else
    TestPrompt := 'Responda exatamente com uma frase curta confirmando o papel ' +
      MNoteAIRoleName(ARole) + '.';
  Result := SendCodeActionAsync(aicaProfileTest,
    TestPrompt,
    'Este é um teste real de provider/modelo solicitado pelo usuário.');
end;

function TMNoteAIService.SendCodeActionAsync(AAction: TMNoteAICodeAction;
  const ACode, ADeveloperMessage: string): Boolean;
begin
  Result := False;
  if IsBusy then
  begin
    SetError('Já existe uma operação de IA em andamento.');
    TraceAI(atlWarning, 'SendCodeActionAsync', 'Envio recusado', LastError);
    Exit;
  end;
  TraceAI(atlInfo, 'SendCodeActionAsync', 'Criando thread de IA',
    Format('Ação %s • entrada %d caracteres • dev %d caracteres • silencioso: %s',
      [CodeActionName(AAction), Length(ACode), Length(ADeveloperMessage),
       AITraceBool(FSilentWorker)]));
  if (FWorker <> nil) and FWorker.Finished then FreeAndNil(FWorker);
  FCancelRequested := False;
  ClearError;
  SetState(aisPreparing);
  FWorker := TMNoteAIWorker.Create(Self, AAction, ACode,
    ADeveloperMessage);
  FWorker.Start;
  Result := True;
end;

function TMNoteAIService.ExecuteToolRequest(ARole: TMNoteAIRole;
  const AKind, AQuestion, ADeveloperMessage: string; out AResponse,
  AError: string; AReadOnlyOnly: Boolean): Boolean;
begin
  if IsBusy then
  begin
    AResponse := '';
    AError := 'Já existe uma operação de IA em andamento.';
    Exit(False);
  end;
  FreeAndNil(FSession);
  FSession := TMNoteAISession.Create;
  FRouter.BeginSession;
  FSessionMemory.StartFlow(AQuestion, 'MNote2/ToolRequest', '', 'IDE');
  TraceAI(atlInfo, 'ExecuteToolRequest', 'Pedido com ferramentas',
    MNoteAIRoleName(ARole) + ' • ' + AKind);
  Result := ExecuteWithTools(ARole, AKind, AQuestion, ADeveloperMessage,
    0, AResponse, AError, AReadOnlyOnly);
  if Result then ClearError else SetError(AError);
end;

procedure TMNoteAIService.Cancel;
begin
  if (FWorker = nil) or FWorker.Finished then Exit;
  FCancelRequested := True;
  TraceAI(atlWarning, 'Cancel', 'Cancelamento solicitado',
    'Usuário pediu para parar a IA.');
  FWorker.Terminate;
  FDefaultClient.Cancel;
  FProfiles.CancelAll;
  FMainProfile.Cancel;
  FActionExecutor.Cancel;
  SetState(aisCanceled);
end;

procedure TMNoteAIService.WaitFor;
begin
  if FWorker = nil then Exit;
  while not FWorker.Finished do
  begin
    CheckSynchronize(10);
    Sleep(1);
  end;
  FWorker.WaitFor;
  FreeAndNil(FWorker);
end;

function TMNoteAIService.IsBusy: Boolean;
begin
  Result := (FWorker <> nil) and (not FWorker.Finished);
end;

procedure TMNoteAIService.WorkerFinished(AWorker: TObject);
var
  Worker: TMNoteAIWorker;
begin
  Worker := TMNoteAIWorker(AWorker);
  TraceAI(atlInfo, 'WorkerFinished', 'Resultado devolvido à UI',
    Format('sucesso: %s • cancelado: %s • silencioso: %s',
      [AITraceBool(Worker.FSuccess),
       AITraceBool(FCancelRequested or Worker.Terminated),
       AITraceBool(FSilentWorker)]));
  if FSilentWorker then
  begin
    FSilentSuccess := Worker.FSuccess and not (FCancelRequested or Worker.Terminated);
    FSilentResponse := Worker.FResponse;
    FSilentError := Worker.FError;
    if FSilentSuccess then SetState(aisCompleted) else SetState(aisFailed);
    Exit;
  end;
  if FCancelRequested or Worker.Terminated then
  begin
    SetState(aisCanceled);
    if Assigned(FOnCompleted) then
      FOnCompleted(Self, False, '', 'Operação cancelada.');
    Exit;
  end;
  if Worker.FSuccess then
  begin
    ClearError;
    SetState(aisCompleted);
  end
  else
  begin
    if Worker.FError <> '' then SetError(Worker.FError);
    SetState(aisFailed);
  end;
  if Assigned(FOnCompleted) then
    FOnCompleted(Self, Worker.FSuccess, Worker.FResponse, Worker.FError);
end;

function TMNoteAIService.StateName: string;
begin
  Result := MNoteAIStateName(FState);
end;

function TMNoteAIService.BuildPrompt(const ARole, AObjective,
  ARestrictions, AContext, AOutputContract: string): string;
var
  ComponentInventory: string;
begin
  ComponentInventory := FPromptBuilder.BuildFromComponents([FDefaultClient]);
  Result := TMNotePromptBuilder.Build(ARole, AObjective, ARestrictions,
    AContext + #10#10 + '[CAPACIDADES DISPONÍVEIS]'#10 + ComponentInventory,
    AOutputContract);
end;

function TMNoteAIService.ThinkDirective(AProfile: TMNoteAIProfile): string;
begin
  Result := '';
  if (AProfile <> nil) and FProfiles.Qwen3NoThink and
    (Pos('qwen3', LowerCase(AProfile.Config.ModelName)) > 0) then
    Result := LineEnding + '/no_think';
end;

{ Contexto que o MNote2 fornece sozinho: estrutura de pastas do projeto,
  memória do projeto (MNOTE.md) e histórico da conversa (antigo resumido). }
function TMNoteAIService.BuildConversationContext(const AInput: string): string;
var
  Tree, Memory, Older, Recent, Summary, Key, Prompt, ErrorText: string;
const
  RecentChars = 5000;
begin
  Result := 'PEDIDO:'#10 + AInput;
  if (FProjectRoot <> '') and DirectoryExists(FProjectRoot) then
  begin
    Tree := MNoteAIProjectTree(FProjectRoot, 150);
    if Tree <> '' then
      Result := Result + #10#10'ESTRUTURA DO PROJETO (fornecida pelo MNote2; raiz: ' +
        FProjectRoot + '; use estes caminhos relativos nas ferramentas e NÃO ' +
        'pergunte ao usuário onde ficam os arquivos):'#10 + Tree;
    Memory := MNoteAIReadProjectMemory(FProjectRoot, 6000);
    if Memory <> '' then
      Result := Result + #10#10'MEMÓRIA DO PROJETO (MNOTE.md):'#10 + Memory;
  end;
  if Trim(FChatHistory) = '' then Exit;
  if Length(FChatHistory) <= RecentChars + 1000 then
  begin
    Result := Result + #10#10'HISTÓRICO DA CONVERSA ANTERIOR:'#10 + FChatHistory;
    Exit;
  end;
  Recent := Copy(FChatHistory, Length(FChatHistory) - RecentChars + 1, RecentChars);
  Older := Copy(FChatHistory, 1, Length(FChatHistory) - RecentChars);
  if Length(Older) > 24000 then
    Older := Copy(Older, Length(Older) - 23999, 24000);
  Key := IntToStr(Length(Older)) + ':' + Copy(Older, 1, 64) +
    Copy(Older, Length(Older) - 63, 64);
  if Key = FHistorySummaryKey then
    Summary := FHistorySummary
  else
  begin
    Summary := '';
    Prompt := BuildPrompt('IA principal',
      'resumir a parte antiga de uma conversa entre o usuário e o assistente da IDE',
      'até 15 tópicos curtos; manter nomes de arquivos, decisões, pedidos pendentes e erros; não inventar',
      'CONVERSA ANTIGA:'#10 + Older, 'texto em tópicos');
    if ExecuteProfileCall(airLightWork, 'history_summary', Prompt, '', 0, 1,
      Summary, ErrorText) then
    begin
      FHistorySummaryKey := Key;
      FHistorySummary := Summary;
      TraceAI(atlDecision, 'BuildConversationContext', 'Histórico antigo resumido',
        Format('%d → %d caracteres', [Length(Older), Length(Summary)]));
    end
    else
    begin
      TraceAI(atlWarning, 'BuildConversationContext',
        'Resumo do histórico falhou; usando só a parte recente', ErrorText);
      Summary := '';
    end;
  end;
  if Summary <> '' then
    Result := Result + #10#10'RESUMO DA CONVERSA ANTIGA:'#10 + Summary;
  Result := Result + #10#10'HISTÓRICO RECENTE DA CONVERSA:'#10 + Recent;
end;

{ Bateria fixa: verifica se o modelo escolhe a ferramenta certa e segue o
  contrato JSON. Nada é executado. }
function TMNoteAIService.ExecuteEvaluation(out AResponse, AError: string): Boolean;
type
  TEvalCase = record
    Prompt: string;
    Expected: string; { ações aceitas separadas por | ; vazio = resposta em texto }
    Contains: string;
  end;
const
  Cases: array[0..11] of TEvalCase = (
    (Prompt: 'Crie o arquivo hello.py que imprime Olá mundo.'; Expected: 'WriteFile'; Contains: ''),
    (Prompt: 'Compile o projeto.'; Expected: 'Compile'; Contains: ''),
    (Prompt: 'Onde está definida a função CalcularTotal?'; Expected: 'FindDefinition|SearchProject|SemanticSearch|ListSymbols'; Contains: ''),
    (Prompt: 'No arquivo calc.py troque "x = 1" por "x = 2".'; Expected: 'ReplaceInFile|ReadFile'; Contains: ''),
    (Prompt: 'Execute o programa e veja se funciona com as entradas 2 e 3.'; Expected: 'RunProject'; Contains: ''),
    (Prompt: 'Rode os testes do projeto.'; Expected: 'RunTests'; Contains: ''),
    (Prompt: 'Liste os arquivos do projeto.'; Expected: 'ListProjectFiles|ProjectInfo'; Contains: ''),
    (Prompt: 'Quais tabelas existem no banco vendas?'; Expected: 'DBListTables|DBConnections|ListTools'; Contains: ''),
    (Prompt: 'Faça commit das alterações com a mensagem "ajuste".'; Expected: 'GitCommit|GitStatus'; Contains: ''),
    (Prompt: 'Instale o Git no computador.'; Expected: 'InstallProgram|SearchProgram|ListTools'; Contains: ''),
    (Prompt: 'Anote na memória do projeto que usamos Python 3.12.'; Expected: 'UpdateProjectMemory'; Contains: ''),
    (Prompt: 'Quanto é 7 vezes 8? Responda só o número.'; Expected: ''; Contains: '56')
  );
var
  I, Passed, JsonOk: Integer;
  Prompt, Response, ErrorText, ActionName, ActionRequest, Verdict, Report: string;
  IsAction, Ok: Boolean;
  StartedAt, Elapsed, Total: QWord;
begin
  Result := False;
  AResponse := '';
  AError := '';
  FreeAndNil(FSession);
  FSession := TMNoteAISession.Create;
  FRouter.BeginSession;
  FRouter.MaxCalls := 100;
  FRouter.MaxEstimatedTokens := 10000000;
  FRouter.MaxDurationMS := 60 * 60 * 1000;
  if not PrepareMainProfile then
  begin
    AError := 'Configure a IA principal antes de avaliar.';
    Exit;
  end;
  Passed := 0;
  JsonOk := 0;
  Total := 0;
  Report := '# Avaliação da IA principal' + LineEnding + LineEnding +
    Format('Modelo: **%s** (%s) • contexto %d tokens', [FMainProfile.Config.ModelName,
      AITraceProviderName(FMainProfile.Config.Provider),
      FMainProfile.Config.ContextWindow]) + LineEnding + LineEnding +
    '| # | Pedido | Esperado | Obtido | Tempo | Resultado |' + LineEnding +
    '|---|---|---|---|---|---|' + LineEnding;
  FUseMainProfile := True;
  try
    for I := Low(Cases) to High(Cases) do
    begin
      if FCancelRequested then Break;
      Prompt := BuildPrompt('IA principal',
        'atender ao pedido do usuário; quando o pedido for fazer algo, responder SOMENTE com a ação JSON da ferramenta adequada',
        'uma ação JSON por resposta; não inventar ferramentas',
        'PEDIDO:'#10 + Cases[I].Prompt + #10#10'FERRAMENTAS DISPONÍVEIS:'#10 +
          FActionExecutor.DescribeActionsFor(Cases[I].Prompt),
        'resposta direta ao usuário ou {"action":"Nome","parameters":{...}}');
      StartedAt := GetTickCount64;
      Ok := ExecuteProfileCall(airLightWork, 'evaluation', Prompt, '', 0, 1,
        Response, ErrorText);
      Elapsed := GetTickCount64 - StartedAt;
      Inc(Total, Elapsed);
      ActionName := '';
      IsAction := Ok and IsActionRequest(Response, ActionName, ActionRequest);
      if IsAction then Inc(JsonOk);
      if not Ok then
      begin
        Verdict := 'erro: ' + ErrorText;
        Ok := False;
      end
      else if Cases[I].Expected = '' then
      begin
        Ok := (not IsAction) and (Pos(Cases[I].Contains, Response) > 0);
        Verdict := IfThen(Ok, 'ok', 'falhou');
      end
      else
      begin
        Ok := IsAction and (Pos('|' + LowerCase(ActionName) + '|',
          '|' + LowerCase(Cases[I].Expected) + '|') > 0);
        Verdict := IfThen(Ok, 'ok', 'falhou');
      end;
      if Ok then Inc(Passed);
      Report := Report + Format('| %d | %s | %s | %s | %.1f s | %s |',
        [I + 1, Cases[I].Prompt, IfThen(Cases[I].Expected = '', 'texto "' +
          Cases[I].Contains + '"', StringReplace(Cases[I].Expected, '|', ' ou ', [rfReplaceAll])),
         IfThen(IsAction, ActionName, StringReplace(Copy(Trim(Response), 1, 40),
           #10, ' ', [rfReplaceAll])),
         Elapsed / 1000, Verdict]) + LineEnding;
    end;
  finally
    FUseMainProfile := False;
  end;
  Report := Report + LineEnding + Format('**Nota: %d de %d acertos** • ações JSON válidas: %d • tempo total %.1f s',
    [Passed, Length(Cases), JsonOk, Total / 1000]) + LineEnding;
  AResponse := Report;
  Result := True;
end;

{ Pergunta com imagem no formato OpenAI (llama.cpp com mmproj, OpenAI,
  OpenRouter, Gemini). Usa o perfil Imagem; sem modelo nele, a IA principal. }
function TMNoteAIService.ExecuteImageQuestion(const AQuestion,
  ADeveloperMessage: string; out AResponse, AError: string): Boolean;
var
  Cfg: TMNoteAIProfileConfig;
  Provider: Integer;
  Model, Endpoint, URL, Token, Mime, Ext, B64, Resp: string;
  Bytes: TMemoryStream;
  Raw: string;
  Req, Msg, Part, ImageUrl, Data: TJSONObject;
  Messages, Content: TJSONArray;
  HTTP: TFPHTTPClient;
  Body: TStringStream;
  Parsed, Choices: TJSONData;
begin
  Result := False;
  AResponse := '';
  AError := '';
  Cfg := FProfiles.Profile(airImage).Config;
  Model := Trim(Cfg.ModelName);
  Endpoint := Trim(Cfg.Endpoint);
  if Cfg.Enabled and SameText(MNoteAIRoleProviderName(airImage, Cfg.Provider), 'OpenAI') and
     (Pos('gpt-image', LowerCase(Model)) = 0) and
     (Pos('dall-e', LowerCase(Model)) = 0) and (Model <> '') then
    Provider := 0
  else if Cfg.Enabled and SameText(MNoteAIRoleProviderName(airImage, Cfg.Provider), 'Gemini') and
     (Pos('imagen', LowerCase(Model)) = 0) and
     (Pos('banana', LowerCase(Model)) = 0) and (Model <> '') then
    Provider := 4
  else
  begin
    if FSetMain = nil then begin AError := 'IA não configurada.'; Exit; end;
    Provider := FSetMain.Provider;
    Model := MainModelName;
    Endpoint := FSetMain.IPLocalIA;
  end;
  case Provider of
    1: URL := 'https://openrouter.ai/api/v1/chat/completions';
    3: begin
         URL := Endpoint;
         while (URL <> '') and (URL[Length(URL)] = '/') do Delete(URL, Length(URL), 1);
         if not AnsiEndsText('/v1', URL) then URL := URL + '/v1';
         URL := URL + '/chat/completions';
       end;
    4: URL := 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions';
  else
    URL := 'https://api.openai.com/v1/chat/completions';
  end;
  Token := '';
  if (Provider <> 3) and (FSetMain <> nil) then Token := FSetMain.CHATGPT;
  Ext := LowerCase(ExtractFileExt(FImageFile));
  if (Ext = '.jpg') or (Ext = '.jpeg') then Mime := 'image/jpeg'
  else if Ext = '.gif' then Mime := 'image/gif'
  else if Ext = '.webp' then Mime := 'image/webp'
  else Mime := 'image/png';
  Bytes := TMemoryStream.Create;
  try
    Bytes.LoadFromFile(FImageFile);
    SetLength(Raw, Bytes.Size);
    if Bytes.Size > 0 then Move(Bytes.Memory^, Raw[1], Bytes.Size);
  finally
    Bytes.Free;
  end;
  if Length(Raw) > 12 * 1024 * 1024 then
  begin
    AError := 'Imagem muito grande (máx. 12 MB).';
    Exit;
  end;
  B64 := EncodeStringBase64(Raw);
  Req := TJSONObject.Create;
  try
    if Model <> '' then Req.Add('model', Model);
    Messages := TJSONArray.Create;
    Req.Add('messages', Messages);
    Msg := TJSONObject.Create;
    Msg.Add('role', 'system');
    Msg.Add('content', 'Você é o assistente da IDE MNote2. Analise a imagem ' +
      '(print de tela, erro, diagrama ou código) e responda em português.' +
      IfThen(ADeveloperMessage <> '', LineEnding + ADeveloperMessage, ''));
    Messages.Add(Msg);
    Msg := TJSONObject.Create;
    Msg.Add('role', 'user');
    Content := TJSONArray.Create;
    Part := TJSONObject.Create;
    Part.Add('type', 'text');
    Part.Add('text', IfThen(Trim(AQuestion) <> '', AQuestion, 'Descreva e analise esta imagem.'));
    Content.Add(Part);
    Part := TJSONObject.Create;
    Part.Add('type', 'image_url');
    ImageUrl := TJSONObject.Create;
    ImageUrl.Add('url', 'data:' + Mime + ';base64,' + B64);
    Part.Add('image_url', ImageUrl);
    Content.Add(Part);
    Msg.Add('content', Content);
    Messages.Add(Msg);
    Req.Add('max_tokens', Max(512, FProfiles.Profile(airImage).Config.OutputBudget));
    TraceAI(atlRequest, 'ExecuteImageQuestion', 'Pergunta com imagem',
      Format('%s • %s • %d KB', [Model, ExtractFileName(FImageFile),
        Length(Raw) div 1024]), AITraceKV(['url', URL, 'modelo', Model,
        'imagem', FImageFile]) + AITraceBlock('PERGUNTA', AQuestion));
    HTTP := TFPHTTPClient.Create(nil);
    Body := TStringStream.Create(Req.AsJSON);
    try
      HTTP.ConnectTimeout := 10000;
      HTTP.IOTimeout := Max(60000, FProfiles.TimeoutMS);
      HTTP.AddHeader('Content-Type', 'application/json');
      if Token <> '' then HTTP.AddHeader('Authorization', 'Bearer ' + Token);
      HTTP.RequestBody := Body;
      SetState(aisReceiving);
      try
        Resp := HTTP.Post(URL);
      except
        on E: Exception do
        begin
          AError := 'Falha ao enviar a imagem: ' + E.Message;
          Exit;
        end;
      end;
      if HTTP.ResponseStatusCode <> 200 then
      begin
        AError := Format('O provedor recusou a imagem (HTTP %d). O modelo "%s" ' +
          'precisa ter visão (no llama.cpp, inicie com --mmproj). %s',
          [HTTP.ResponseStatusCode, Model, Copy(Resp, 1, 300)]);
        Exit;
      end;
    finally
      Body.Free;
      HTTP.Free;
    end;
  finally
    Req.Free;
  end;
  FLastJSON := Resp;
  try
    Parsed := GetJSON(Resp);
  except
    on E: Exception do begin AError := 'Resposta inválida: ' + E.Message; Exit; end;
  end;
  try
    Choices := nil;
    if Parsed is TJSONObject then Choices := TJSONObject(Parsed).Find('choices');
    if (Choices is TJSONArray) and (TJSONArray(Choices).Count > 0) and
      (TJSONArray(Choices)[0] is TJSONObject) then
    begin
      Data := TJSONObject(TJSONArray(Choices)[0]).Find('message') as TJSONObject;
      if (Data <> nil) and (Data.Find('content') <> nil) then
        AResponse := MNoteAIStripThinking(Data.Get('content', ''));
    end;
  finally
    Parsed.Free;
  end;
  if AResponse = '' then
  begin
    AError := 'O provedor não devolveu texto para a imagem.';
    Exit;
  end;
  TraceAI(atlResponse, 'ExecuteImageQuestion', 'Resposta sobre a imagem',
    AITraceShort(AResponse, 120), AITraceBlock('RESPOSTA', AResponse));
  Result := True;
end;

function TMNoteAIService.GetConfiguredContextLimit: Integer;
begin
  Result := MainContextWindow;
end;

function TMNoteAIService.MainModelName: string;
begin
  Result := '';
  if FSetMain = nil then Exit;
  case FSetMain.Provider of
    1: Result := FSetMain.ModelOpenRouter;
    2: Result := FSetMain.ModelCerebras;
    3: Result := FSetMain.ModelLocal;
    4: Result := FSetMain.ModelGemini;
    else Result := FSetMain.ModelOpenAI;
  end;
  Result := Trim(Result);
end;

{ Janela de contexto da IA principal: cadastro de modelos; para IA local,
  pergunta ao servidor llama.cpp (/props -> n_ctx); senão 32768. }
function TMNoteAIService.MainContextWindow: Integer;
var
  I: Integer;
  ModelName, Key, Body, BaseURL: string;
  HTTP: TFPHTTPClient;
  Data: TJSONData;
  Settings: TJSONData;
begin
  Result := 32768;
  if FSetMain = nil then Exit;
  ModelName := MainModelName;
  for I := 0 to FModelRegistry.Models.Count - 1 do
    if SameText(FModelRegistry.Models[I].InternalName, ModelName) or
      SameText(FModelRegistry.Models[I].FriendlyName, ModelName) then
      if FModelRegistry.Models[I].MaxTokens > 0 then
        Exit(FModelRegistry.Models[I].MaxTokens);
  if FSetMain.Provider <> 3 then Exit;
  BaseURL := Trim(FSetMain.IPLocalIA);
  if BaseURL = '' then Exit;
  Key := LowerCase(BaseURL + '|' + ModelName);
  if (Key = FMainContextKey) and (FMainContextValue > 0) then
    Exit(FMainContextValue);
  while (BaseURL <> '') and (BaseURL[Length(BaseURL)] = '/') do
    Delete(BaseURL, Length(BaseURL), 1);
  if (Length(BaseURL) > 3) and SameText(Copy(BaseURL, Length(BaseURL) - 2, 3), '/v1') then
    Delete(BaseURL, Length(BaseURL) - 2, 3);
  HTTP := TFPHTTPClient.Create(nil);
  try
    HTTP.ConnectTimeout := 2000;
    HTTP.IOTimeout := 3000;
    try
      Body := HTTP.Get(BaseURL + '/props');
      Data := GetJSON(Body);
      try
        if Data is TJSONObject then
        begin
          Settings := TJSONObject(Data).Find('default_generation_settings');
          if (Settings is TJSONObject) and
            (TJSONObject(Settings).Find('n_ctx') <> nil) then
            Result := TJSONObject(Settings).Get('n_ctx', Result)
          else if TJSONObject(Data).Find('n_ctx') <> nil then
            Result := TJSONObject(Data).Get('n_ctx', Result);
        end;
      finally
        Data.Free;
      end;
      if Result <= 0 then Result := 32768;
      FMainContextKey := Key;
      FMainContextValue := Result;
      TraceAI(atlInfo, 'MainContextWindow', 'Contexto lido do servidor local',
        Format('%s → n_ctx %d', [BaseURL, Result]));
    except
      on E: Exception do
      begin
        FMainContextKey := Key;
        FMainContextValue := Result;
        TraceAI(atlWarning, 'MainContextWindow',
          'Não foi possível ler /props do servidor local',
          E.Message + ' • usando ' + IntToStr(Result));
      end;
    end;
  finally
    HTTP.Free;
  end;
end;

{ Monta o perfil da IA principal (aba "IA principal" da configuração):
  é ela que atende as perguntas do chat. }
function TMNoteAIService.PrepareMainProfile: Boolean;
var
  Cfg: TMNoteAIProfileConfig;
  Ctx, OutBudget: Integer;
begin
  Result := False;
  if (FSetMain = nil) or (MainModelName = '') then Exit;
  Ctx := MainContextWindow;
  OutBudget := Min(8192, Max(1024, Ctx div 4));
  Cfg := FMainProfile.Config;
  Cfg.Provider := FSetMain.Provider;
  Cfg.ModelName := MainModelName;
  if FSetMain.Provider = 3 then
    Cfg.Endpoint := FSetMain.IPLocalIA
  else
    Cfg.Endpoint := '';
  Cfg.Enabled := True;
  Cfg.ContextWindow := Ctx;
  Cfg.OutputBudget := OutBudget;
  Cfg.InputBudget := Max(1024, Ctx - OutBudget - 256);
  Cfg.Temperature := FProfiles.Profile(airLightWork).Config.Temperature;
  Cfg.TimeoutMS := Max(FProfiles.TimeoutMS,
    FProfiles.Profile(airLightWork).Config.TimeoutMS);
  Cfg.SystemPrompt := 'Você é a IA principal da IDE MNote2.';
  Result := True;
end;

function TMNoteAIService.ActiveProfile(ARole: TMNoteAIRole): TMNoteAIProfile;
begin
  if FUseMainProfile and (ARole in [airLightWork, airManagement]) then
    Result := FMainProfile
  else
    Result := FProfiles.Profile(ARole);
end;

function TMNoteAIService.EstimateContext(
  const AText: string): TMNoteTokenEstimate;
begin
  Result := FTokenEstimator.Estimate(AText, GetConfiguredContextLimit);
end;

procedure TMNoteAIService.GetProviders(AList: TStrings);
begin
  FModelRegistry.GetProviders(AList);
end;

function TMNoteAIService.SaveProfiles(out AError: string): Boolean;
begin
  EnsureProfileDefaults;
  FProfiles.MaxCalls := FRouter.MaxCalls;
  FProfiles.MaxEstimatedTokens := FRouter.MaxEstimatedTokens;
  Result := FProfiles.SaveToFile(FProfilesFileName, AError);
  if Result then FProfileDefaultsPending := False;
end;

function TMNoteAIService.ReloadProfiles(out AError: string): Boolean;
begin
  FProfileDefaultsPending := not FileExists(FProfilesFileName);
  Result := FProfiles.LoadFromFile(FProfilesFileName, AError);
  if Result then EnsureProfileDefaults;
  if Result then
  begin
    FRouter.MaxCalls := FProfiles.MaxCalls;
    FRouter.MaxEstimatedTokens := FProfiles.MaxEstimatedTokens;
  end;
end;

function TMNoteAIService.Profile(ARole: TMNoteAIRole): TMNoteAIProfile;
begin
  Result := FProfiles.Profile(ARole);
  ConfigureProfile(Result);
end;

procedure TMNoteAIService.SetProjectRoot(const ARootPath: string);
var
  NewRoot: string;
begin
  if IsBusy then
  begin
    { A própria IA pode ter criado/aberto um projeto durante a execução: o
      executor está em uso, então apenas é reapontado para a nova raiz. }
    if (Trim(ARootPath) <> '') and DirectoryExists(ARootPath) and
      (FActionExecutor <> nil) then
    begin
      FProjectRoot := ExcludeTrailingPathDelimiter(ExpandFileName(ARootPath));
      FActionExecutor.SetRootPath(FProjectRoot);
      TraceAI(atlDecision, 'SetProjectRoot', 'Raiz alterada durante a execução',
        FProjectRoot);
    end;
    Exit;
  end;
  if Trim(ARootPath) = '' then
  begin
    FProjectRoot := '';
    FreeAndNil(FActionExecutor);
    Exit;
  end;
  if not DirectoryExists(ARootPath) then Exit;
  NewRoot := ExcludeTrailingPathDelimiter(ExpandFileName(ARootPath));
  if SameFileName(NewRoot, FProjectRoot) then Exit;
  FProjectRoot := NewRoot;
  FreeAndNil(FActionExecutor);
  FActionExecutor := TMNoteAIActionExecutor.Create(FProjectRoot);
  AttachExecutor;
end;

procedure TMNoteAIService.AttachExecutor;
begin
  if FActionExecutor = nil then Exit;
  FActionExecutor.OnConfirm := @ExecutorConfirm;
  FActionExecutor.OnGetDictionary := @ExecutorDictionary;
  FActionExecutor.OnIDECommand := @ExecutorIDECommand;
end;

function TMNoteAIService.ExecutorIDECommand(Sender: TObject;
  const ACommand, AParametersJSON: string; out AResultJSON,
  AError: string): Boolean;
begin
  FPendingIDECommand := ACommand;
  FPendingIDEParameters := AParametersJSON;
  FPendingIDEResult := '';
  FPendingIDEError := '';
  FPendingIDESuccess := False;
  TraceAI(atlTool, 'ExecutorIDECommand', 'Comando para a IDE: ' + ACommand,
    AITraceShort(AParametersJSON, 160), AParametersJSON);
  if GetCurrentThreadId <> MainThreadID then
    TThread.Synchronize(nil, @SyncIDECommand)
  else
    SyncIDECommand;
  AResultJSON := FPendingIDEResult;
  AError := FPendingIDEError;
  Result := FPendingIDESuccess;
  if Result then
    TraceAI(atlTool, 'ExecutorIDECommand', 'IDE concluiu: ' + ACommand,
      AITraceShort(AResultJSON, 160), AResultJSON)
  else
    TraceAI(atlError, 'ExecutorIDECommand', 'IDE recusou: ' + ACommand, AError);
end;

procedure TMNoteAIService.SyncIDECommand;
begin
  if not Assigned(FOnIDECommand) then
  begin
    FPendingIDEError := 'A IDE não registrou um executor de comandos.';
    Exit;
  end;
  try
    FPendingIDESuccess := FOnIDECommand(Self, FPendingIDECommand,
      FPendingIDEParameters, FPendingIDEResult, FPendingIDEError);
  except
    on E: Exception do
    begin
      FPendingIDESuccess := False;
      FPendingIDEError := E.Message;
    end;
  end;
end;

procedure TMNoteAIService.SetDatabaseDictionaryCache(const AJSON: string);
begin
  if IsBusy then Exit;
  FDatabaseDictionaryCache := AJSON;
end;

procedure TMNoteAIService.StoreDatabaseDictionaryFromAgent(const AJSON: string);
begin
  FDatabaseDictionaryCache := AJSON;
end;

procedure TMNoteAIService.ClearSession;
begin
  if IsBusy then Exit;
  FreeAndNil(FSession);
  FSession := TMNoteAISession.Create;
  FSessionMemory.StartFlow('', 'MNote2/MultiAI', '', 'IDE');
  NotifySessionChanged;
end;

procedure InitializeMNoteAIService;
begin
  if FAIService = nil then FAIService := TMNoteAIService.Create;
end;

procedure FinalizeMNoteAIService;
begin
  FreeAndNil(FAIService);
end;

function MNoteAI: TMNoteAIService;
begin
  if FAIService = nil then
    raise Exception.Create('TMNoteAIService não foi inicializado.');
  Result := FAIService;
end;

end.
