program ci_core_runner;

{$mode objfpc}{$H+}
{$codepage utf8}

uses
  Classes, SysUtils, sockets{$IFDEF WINDOWS}, WinSock2{$ENDIF}, fpjson, jsonparser,
  mnote_ai_router, mnote_ai_types, mnote_search_types, mnote_text_search_service,
  mnote_token_estimator, mnote_token_usage, mnote_voice_command,
  mnote_unified_diff, mnote_completion_types, mnote_pascal_semantic_resolver,
  mnote_editor_theme, mnote_secret_store, mnote_task_execution_flow,
  mnote_language_profile, mnote_language_registry, mnote_multiarm_language,
  mnote_multiarm_completion_provider, mnote_multiarm_client;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then raise Exception.Create(AMessage);
end;

type
  TTaskHandlerFixture = class
    Mode: Integer;
    function RunStep(AStep: TMNoteTaskExecutionStep;
      out AEvidence, AError: string): Boolean;
  end;

function TTaskHandlerFixture.RunStep(AStep: TMNoteTaskExecutionStep;
  out AEvidence, AError: string): Boolean;
begin
  AEvidence := '';
  AError := '';
  if Mode = 2 then raise Exception.Create('fixture exception');
  Result := Mode <> 1;
  if Mode = 0 then AEvidence := 'fixture step ' + IntToStr(Ord(AStep));
  if Mode = 1 then AError := 'fixture failure';
end;

procedure CheckTaskHandler;
var
  Flow: TMNoteTaskExecutionFlow;
  Handler: TTaskHandlerFixture;
  Step: TMNoteTaskExecutionStep;
begin
  Flow := TMNoteTaskExecutionFlow.Create('HANDLER', False);
  Handler := TTaskHandlerFixture.Create;
  try
    Check(not Flow.ExecuteNextStep(nil), 'Missing handler accepted');
    Handler.Mode := 1;
    Check(not Flow.ExecuteNextStep(@Handler.RunStep) and
      (Flow.State(tesPrepareContext).Status = esFailed), 'Failure not recorded');
    Handler.Mode := 2;
    Check(not Flow.ExecuteNextStep(@Handler.RunStep) and
      (Flow.LastError = 'fixture exception'), 'Exception not recorded');
    Handler.Mode := 3;
    Check(not Flow.ExecuteNextStep(@Handler.RunStep), 'Empty evidence accepted');
    Handler.Mode := 0;
    for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
      Check(Flow.ExecuteNextStep(@Handler.RunStep), 'Handler step failed');
    Check(Flow.IsReallyCompleted, 'Handler flow did not complete');
    Check(not Flow.ExecuteNextStep(@Handler.RunStep), 'Completed flow reran');
  finally
    Handler.Free;
    Flow.Free;
  end;
end;

procedure CheckTaskFlow;
var
  Flow, Restored: TMNoteTaskExecutionFlow;
  Snapshot, StateFile: string;
  Step: TMNoteTaskExecutionStep;
begin
  Flow := TMNoteTaskExecutionFlow.Create('CI001', False);
  Restored := TMNoteTaskExecutionFlow.Create('CI001', False);
  StateFile := '';
  try
    StateFile := GetTempFileName(GetTempDir(False), 'mnt');
    Check(Flow.NextPendingStep(Step) and (Step = tesPrepareContext),
      'New flow must prepare context');
    for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
      Check(Flow.RecordStep(Step, esCompleted, 'evidence'), 'Initial step');
    Check(Flow.IsReallyCompleted, 'Initial completion');
    Check(not Flow.NextPendingStep(Step), 'Completed flow returned a step');
    Check(Flow.RecordStep(tesApply, esCompleted, 'evidence') and
      Flow.IsReallyCompleted, 'Identical evidence');
    Check(Flow.RecordStep(tesApply, esCompleted, 'new evidence') and
      (Flow.State(tesTest).Status = esPending) and
      (Flow.State(tesTest).Evidence = '') and
      (not Flow.IsReallyCompleted), 'Stale completion');
    Check(not Flow.RecordStep(tesConclude, esCompleted, 'premature'),
      'Conclusion without retest');
    Check(Flow.RecordStep(tesTest, esCompleted, 'retest') and
      Flow.RecordStep(tesConclude, esCompleted, 'done') and
      Flow.IsReallyCompleted, 'Retest completion');
    Check(Flow.RecordStep(tesApply, esFailed, 'failure') and
      (not Flow.IsReallyCompleted), 'Failure invalidation');
    Check(Flow.NextPendingStep(Step) and (Step = tesApply),
      'Failed apply must be retried first');
    Snapshot := Flow.ExportState;
    Check(Restored.RestoreState(Snapshot), 'Restore failed: ' + Restored.LastError);
    Check((Restored.State(tesApply).Status = esFailed) and
      (Restored.State(tesApply).Evidence = 'failure') and
      (Restored.State(tesTest).Status = esPending), 'Restore lost evidence');
    Check(Restored.NextPendingStep(Step) and (Step = tesApply),
      'Restored flow must resume failed apply');
    Check(not Restored.RestoreState('{invalid'), 'Malformed snapshot accepted');
    Check(Restored.ExportState = Snapshot, 'Invalid restore modified state');
    Check(not Restored.RestoreState(StringReplace(Snapshot, 'CI001',
      'OTHER', [])), 'Foreign task snapshot accepted');
    Check(Restored.ExportState = Snapshot, 'Foreign restore modified state');
    Check(Flow.SaveStateToFile(StateFile), 'Save failed: ' + Flow.LastError);
    Check(Restored.LoadStateFromFile(StateFile), 'Load failed: ' + Restored.LastError);
    Check(Restored.ExportState = Snapshot, 'Disk roundtrip mismatch');
    Check(Flow.RecordStep(tesApply, esCompleted, 'second apply'), 'Second apply');
    Check(Flow.NextPendingStep(Step) and (Step = tesTest),
      'Retried apply must advance to tests');
    Check(Flow.SaveStateToFile(StateFile), 'Overwrite failed: ' + Flow.LastError);
    Check(Restored.LoadStateFromFile(StateFile), 'Reload failed: ' + Restored.LastError);
    Check(Restored.ExportState = Flow.ExportState, 'Overwrite mismatch');
    Check(DeleteFile(StateFile), 'Delete fixture failed');
    Check(not Restored.LoadStateFromFile(StateFile), 'Missing file accepted');
    Check(Restored.ExportState = Flow.ExportState, 'Failed load changed state');
    Flow.StateFile := StateFile;
    Check(Flow.RecordStep(tesTest, esCompleted, 'automatic test'),
      'Automatic save failed: ' + Flow.LastError);
    Check(Restored.LoadStateFromFile(StateFile) and
      (Restored.ExportState = Flow.ExportState), 'Automatic save mismatch');
    Snapshot := Flow.ExportState;
    Flow.StateFile := IncludeTrailingPathDelimiter(StateFile) + 'invalid.json';
    Check(not Flow.RecordStep(tesConclude, esCompleted, 'cannot save'),
      'Unwritable destination accepted');
    Check(Flow.ExportState = Snapshot, 'Failed automatic save changed state');
    Flow.StateFile := StateFile;
    Check(Flow.RecordStep(tesConclude, esCompleted, 'saved conclusion') and
      Restored.LoadStateFromFile(StateFile) and Restored.IsReallyCompleted,
      'Automatic conclusion not persisted');
  finally
    if StateFile <> '' then DeleteFile(StateFile);
    Restored.Free;
    Flow.Free;
  end;
end;

procedure CheckAIRouter;
var
  Router: TMNoteAIRouter;
  Estimator: TMNoteTokenEstimator;
  Parts: TStringList;
  Overflow: Boolean;
  Verdict, Reason: string;
begin
  Router := TMNoteAIRouter.Create;
  Estimator := TMNoteTokenEstimator.Create;
  Parts := TStringList.Create;
  try
    Check(Router.ClassifyError('HTTP 429 token rate limit', False, False) =
      aieTransient, '429 token rate limit');
    Check(Router.StepFingerprint(airLightWork, 'ReadFile A.pas', aieNone) <>
      Router.StepFingerprint(airLightWork, 'ReadFile a.pas', aieNone),
      'Fingerprint case-sensitive');
    Check(Router.SplitTriage('x'#10 + StringOfChar('X', 4096), 32,
      Estimator, Parts, Overflow) and Overflow and (Parts.Count = 2) and
      (Parts[1] = StringOfChar('X', 4096)), 'Split overflow');
    Check(not Router.ValidateArbitration('{"desconhecido":"x"}',
      Verdict, Reason), 'Invalid verdict');
    Check(not Router.ValidateArbitration('{"executavel":null}',
      Verdict, Reason), 'Null verdict');
    Check(not Router.ArbitrationUsed, 'Invalid verdict consumed arbitration');
    Check(Router.ValidateArbitration('{"executavel":"ok"}', Verdict, Reason),
      'Valid verdict rejected');
  finally
    Parts.Free;
    Estimator.Free;
    Router.Free;
  end;
end;

procedure CheckSecretStore;
const
  Names: array[0..3] of string = ('CHATGPT', 'PASSWORDMY', 'PASSWORDPOST',
    'PASSWORDORACLE');
var
  Values: array[0..3] of string;
  Stored: string;
  I: Integer;
begin
  Values[0] := 'sk-teste-123';
  Values[1] := 'S3nh@-de-teste çãé';
  Values[2] := StringOfChar('x', 4096);
  Values[3] := '';
  for I := Low(Names) to High(Names) do
  begin
    Stored := ProtectSecret(Names[I], Values[I]);
    Check(UnprotectSecret(Names[I], Stored) = Values[I],
      'Segredo não sobreviveu à ida e volta: ' + Names[I]);
    if Values[I] = '' then
      Check(Stored = '', 'Segredo vazio deve continuar vazio')
    else
    begin
      {$IFDEF WINDOWS}
      Check(IsProtectedSecret(Stored),
        'Segredo não foi protegido: ' + Names[I] + ' ' + SecretStoreLastError);
      {$ENDIF}
      if IsProtectedSecret(Stored) then
        Check(Pos(Values[I], Stored) = 0,
          'Valor protegido contém o segredo em texto: ' + Names[I]);
    end;
  end;
  Check(UnprotectSecret('PASSWORDMY', 'senha:antiga') = 'senha:antiga',
    'Valor antigo em texto puro deve ser devolvido intacto');
  Check(not IsProtectedSecret('senha:antiga'),
    'Texto puro foi classificado como protegido');
  Check(UnprotectSecret('CHATGPT', 'dpapi:@@invalido@@') = '',
    'Valor protegido inválido deve devolver vazio');
  {$IFDEF WINDOWS}
  Stored := ProtectSecret('PASSWORDMY', 'troca-de-campo');
  Check(UnprotectSecret('CHATGPT', Stored) = '',
    'Segredo de um campo não pode abrir em outro');
  {$ENDIF}
end;

procedure CheckSemanticCompletion;
var
  Context: TMNoteCompletionContext;
  Items: TMNoteCompletionItems;
begin
  Context := TMNoteCompletionContext.Create;
  Items := TMNoteCompletionItems.Create;
  try
    Context.LanguageID := 'pascal';
    Context.FileName := 'semantic_fixture.pas';
    Context.TextBeforeCursor := 'Cliente.';
    Context.DocumentText :=
      'type' + LineEnding +
      '  TPessoa = class' + LineEnding +
      '  public' + LineEnding +
      '    procedure Salvar;' + LineEnding +
      '  end;' + LineEnding +
      '  TCliente = class(TPessoa)' + LineEnding +
      '  public' + LineEnding +
      '    function Nome: string;' + LineEnding +
      '    property Codigo: Integer read FCodigo;' + LineEnding +
      '  end;' + LineEnding +
      'var Cliente, Outro: TCliente;' + LineEnding;
    Check(TMNotePascalSemanticResolver.CollectQualifiedMembers(Context, Items),
      'resolver semântico não coletou membros');
    Check(Items.FindByInsertText('Nome') <> nil,
      'membro da classe não foi resolvido');
    Check(Items.FindByInsertText('Codigo') <> nil,
      'property não foi resolvida');
    Check(Items.FindByInsertText('Salvar') <> nil,
      'membro herdado não foi resolvido');
  finally
    Items.Free;
    Context.Free;
  end;
end;

procedure CheckMultiArmLanguageAndCompletion;
var
  Profile: TMNoteLanguageProfile;
  Spec: TMNoteMultiArmLanguageSpec;
  Provider: TMNoteMultiArmCompletionProvider;
  Context: TMNoteCompletionContext;
  Items: TMNoteCompletionItems;
  Item: TMNoteCompletionItem;
  TempDir, EmptyDir, JsonPath, ExtendedJson, BadErr: string;
  SL: TStringList;
  BadCases: array[0..2] of string;
  K: Integer;
begin
  Profile := MNoteLanguages.FindByExtension('.mpas');
  Check((Profile <> nil) and (Profile.ID = 'multiarm') and
    (Profile.HighlighterKind = hkMultiArm),
    'perfil multiarm não registrado para .mpas');
  Profile := MNoteLanguages.FindByExtension('.pas');
  Check((Profile <> nil) and (Profile.ID = 'pascal') and
    (Profile.HighlighterKind = hkPascal),
    'perfil pascal foi alterado indevidamente');

  TempDir := IncludeTrailingPathDelimiter(GetTempDir) + 'mnote_multiarm_test_' +
    IntToStr(GetProcessID);
  EmptyDir := IncludeTrailingPathDelimiter(TempDir) + 'empty';
  ForceDirectories(TempDir);
  ForceDirectories(EmptyDir);
  JsonPath := IncludeTrailingPathDelimiter(TempDir) + MULTIARM_LANGUAGE_FILENAME;
  Spec := TMNoteMultiArmLanguageSpec.Create;
  try
    // 1. Arquivo ausente -> fallback embutido com aviso e language_version
    Spec.LoadBestAvailable(EmptyDir, EmptyDir);
    Check(Spec.IsEmbeddedFallback, 'deveria usar cópia embutida quando arquivo falta');
    Check(Pos(Spec.LanguageVersion, Spec.StatusWarning) > 0,
      'aviso de fallback ausente deveria informar language_version');
    Check(Spec.IsMultiArmObject('Robo') and Spec.IsMultiArmObject('Garra') and
      Spec.IsMultiArmObject('Esteira') and Spec.IsMultiArmObject('Camera') and
      Spec.IsMultiArmObject('Visao') and Spec.IsMultiArmObject('Areas'),
      'objetos MultiArm não carregados no fallback');
    Check(Spec.SnippetCount >= 4, 'snippets MultiArm não carregados no fallback');

    // 1b. M6: autocompletar usando a cópia incluída (fallback)
    Provider := TMNoteMultiArmCompletionProvider.Create(Spec);
    Context := TMNoteCompletionContext.Create;
    Items := TMNoteCompletionItems.Create;
    try
      Context.LanguageID := 'multiarm';
      Context.FileName := 'visao_m6.mpas';
      Context.DocumentText :=
        'var' + LineEnding +
        '  Lista: TObjetos;' + LineEnding +
        '  T: TTrajetoria;' + LineEnding +
        'begin' + LineEnding +
        '  Camera.' + LineEnding +
        '  Visao.' + LineEnding +
        '  Areas.' + LineEnding +
        '  Lista[0].' + LineEnding +
        '  T.' + LineEnding +
        'end.';

      Items.Clear;
      Context.TextBeforeCursor := '  Camera.';
      Context.CursorLine := 5;
      Context.CursorColumn := 10;
      Provider.Collect(Context, Items);
      Check((Items.FindByInsertText('Usar') <> nil) and
            (Items.FindByInsertText('Capturar') <> nil),
        'M6: Camera. não completou no fallback embutido');

      Items.Clear;
      Context.TextBeforeCursor := '  Visao.';
      Context.CursorLine := 6;
      Context.CursorColumn := 9;
      Provider.Collect(Context, Items);
      Check((Items.FindByInsertText('Detectar') <> nil) and
            (Items.FindByInsertText('DetectarTodos') <> nil) and
            (Items.FindByInsertText('Ignorar') <> nil),
        'M6: Visao. não completou no fallback embutido');

      Items.Clear;
      Context.TextBeforeCursor := '  Areas.';
      Context.CursorLine := 7;
      Context.CursorColumn := 9;
      Provider.Collect(Context, Items);
      Check((Items.FindByInsertText('Definir') <> nil) and
            (Items.FindByInsertText('LugarLivre') <> nil) and
            (Items.FindByInsertText('Ocupar') <> nil) and
            (Items.FindByInsertText('Limpar') <> nil),
        'M6: Areas. não completou no fallback embutido');

      Items.Clear;
      Context.TextBeforeCursor := '  Lista[0].';
      Context.CursorLine := 8;
      Context.CursorColumn := 12;
      Provider.Collect(Context, Items);
      Item := Items.FindByInsertText('X');
      Check((Item <> nil) and (Item.Signature = 'X: Double') and
            (Items.FindByInsertText('Nome') <> nil),
        'M6: Lista[0]. (TObjetos) não completou no fallback embutido');

      Items.Clear;
      Context.TextBeforeCursor := '  T.';
      Context.CursorLine := 9;
      Context.CursorColumn := 5;
      Provider.Collect(Context, Items);
      Item := Items.FindByInsertText('Valida');
      Check((Item <> nil) and (Item.Signature = 'Valida: Boolean') and
            (Items.FindByInsertText('Motivo') <> nil),
        'M6: T. (TTrajetoria) não completou no fallback embutido');
    finally
      Items.Free;
      Context.Free;
      Provider.Free;
    end;

    // 2. Arquivo inválido -> fallback embutido com aviso e language_version
    SL := TStringList.Create;
    try
      SL.Text := '{json invalido';
      SL.SaveToFile(JsonPath);
    finally
      SL.Free;
    end;
    Spec.LoadBestAvailable(TempDir, EmptyDir);
    Check(Spec.IsEmbeddedFallback, 'deveria usar cópia embutida quando arquivo é inválido');
    Check(Pos(Spec.LanguageVersion, Spec.StatusWarning) > 0,
      'aviso de fallback inválido deveria informar language_version');

    // 2b. JSON válido com tipos errados ou sem objects -> cai no fallback sem exceção
    BadCases[0] := '{"format":"MultiArm.Language","schema_version":1,"keywords":[{}],"objects":[{"name":"Robo"}]}';
    BadCases[1] := '{"format":"MultiArm.Language","schema_version":1,"objects":"x"}';
    BadCases[2] := '{"format":"MultiArm.Language","schema_version":1,"keywords":["begin"]}';
    for K := Low(BadCases) to High(BadCases) do
    begin
      Check(not Spec.LoadFromJSON(BadCases[K], 'bad.json', BadErr),
        'JSON malformado semanticamente deveria falhar: ' + IntToStr(K));
      SL := TStringList.Create;
      try
        SL.Text := BadCases[K];
        SL.SaveToFile(JsonPath);
      finally
        SL.Free;
      end;
      Spec.LoadBestAvailable(TempDir, EmptyDir);
      Check(Spec.IsEmbeddedFallback and (Pos(Spec.LanguageVersion, Spec.StatusWarning) > 0),
        'JSON com tipo errado deveria cair no fallback com aviso: ' + IntToStr(K));
    end;

    // 3. Arquivo válido externo com TObjeto e TObjetos (campo com type sem signature)
    ExtendedJson := EMBEDDED_MULTIARM_LANG_JSON;
    SL := TStringList.Create;
    try
      SL.Text := ExtendedJson;
      SL.SaveToFile(JsonPath);
    finally
      SL.Free;
    end;
    Spec.LoadBestAvailable(TempDir, EmptyDir);
    Check(not Spec.IsEmbeddedFallback, 'deveria carregar JSON válido externo');
    Check(Spec.StatusWarning = '', 'JSON válido não deveria gerar aviso');

    Provider := TMNoteMultiArmCompletionProvider.Create(Spec);
    Context := TMNoteCompletionContext.Create;
    Items := TMNoteCompletionItems.Create;
    try
      // .pas não deve ser tratado pelo provider MultiArm
      Context.LanguageID := 'pascal';
      Context.FileName := 'teste.pas';
      Context.TextBeforeCursor := 'Robo.';
      Check(not Provider.Supports(Context), 'provider MultiArm não deve atuar em .pas');
      Provider.Collect(Context, Items);
      Check(Items.Count = 0, '.pas não deve receber itens MultiArm');

      Context.LanguageID := 'multiarm';
      Context.FileName := 'teste.mpas';
      Context.DocumentText :=
        'const' + LineEnding +
        '  LimiteZ = 120;' + LineEnding +
        'type' + LineEnding +
        '  TV = array of TObjeto;' + LineEnding +
        'var' + LineEnding +
        '  GlobalPos: Double;' + LineEnding +
        '  Lista: TObjetos;' + LineEnding +
        '  ListaLocal: TV;' + LineEnding +
        'procedure MinhaRotina(A: Integer);' + LineEnding +
        'var' + LineEnding +
        '  LocalIdx: Integer;' + LineEnding +
        'begin' + LineEnding +
        '  Robo.' + LineEnding +
        'end;' + LineEnding +
        'function Dobro(V: Double): Double;' + LineEnding +
        'begin' + LineEnding +
        '  Result := V * 2;' + LineEnding +
        'end;' + LineEnding +
        'begin' + LineEnding +
        '  Lista[0].' + LineEnding +
        '  ListaLocal[0].' + LineEnding +
        'end.';

      // Robo.
      Items.Clear;
      Context.TextBeforeCursor := '  Robo.';
      Context.CursorLine := 13;
      Context.CursorColumn := 8;
      Provider.Collect(Context, Items);
      Item := Items.FindByInsertText('MoverPara');
      Check((Item <> nil) and (Pos('MoverPara(X, Y, Z: Double)', Item.Documentation) > 0),
        'Robo.MoverPara não encontrado ou sem assinatura/ajuda');

      // Lista[0]. (via TObjetos do JSON) e campo X sem signature (mostra X: Double)
      Items.Clear;
      Context.TextBeforeCursor := '  Lista[0].';
      Context.CursorLine := 20;
      Context.CursorColumn := 12;
      Provider.Collect(Context, Items);
      Item := Items.FindByInsertText('X');
      Check((Item <> nil) and (Item.Signature = 'X: Double') and
            (Items.FindByInsertText('Nome') <> nil),
        'Lista[0]. (TObjetos) não resolveu campos de TObjeto ou assinatura X: Double');

      // ListaLocal[0]. (via type TV = array of TObjeto)
      Items.Clear;
      Context.TextBeforeCursor := '  ListaLocal[0].';
      Context.CursorLine := 21;
      Context.CursorColumn := 17;
      Provider.Collect(Context, Items);
      Check((Items.FindByInsertText('X') <> nil) and
            (Items.FindByInsertText('Nome') <> nil),
        'ListaLocal[0]. (type TV = array of TObjeto) não resolveu campos');

      // Escopo local vs global + procedures, functions e const do programa
      Items.Clear;
      Context.TextBeforeCursor := '  ';
      Context.CursorLine := 13;
      Context.CursorColumn := 3;
      Provider.Collect(Context, Items);
      Check((Items.FindByInsertText('LocalIdx') <> nil) and
            (Items.FindByInsertText('GlobalPos') <> nil) and
            (Items.FindByInsertText('MinhaRotina') <> nil) and
            (Items.FindByInsertText('Dobro') <> nil) and
            (Items.FindByInsertText('LimiteZ') <> nil),
        'variáveis, rotinas ou constantes do programa não sugeridas no escopo local');

      Item := Items.FindByInsertText('Dobro');
      Check((Item <> nil) and (Pos('function Dobro(V: Double): Double', Item.Signature) > 0),
        'assinatura da função do programa ausente');

      // Escopo global (fora de MinhaRotina)
      Items.Clear;
      Context.TextBeforeCursor := '  ';
      Context.CursorLine := 20;
      Context.CursorColumn := 3;
      Provider.Collect(Context, Items);
      Check((Items.FindByInsertText('GlobalPos') <> nil) and
            (Items.FindByInsertText('LocalIdx') = nil),
        'variável local vazou para o escopo global');

      // Acentos antes do cursor (coluna em caracteres UTF-8, não bytes)
      Context.DocumentText := '  Registrar(''ação é ''); Robo.';
      Items.Clear;
      Context.TextBeforeCursor := '  Registrar(''ação é ''); Robo.';
      Context.CursorLine := 1;
      Context.CursorColumn := 29; // após 'Robo.' em caracteres UTF-8 (5 acentos antes)
      Provider.Collect(Context, Items);
      Check(Items.FindByInsertText('MoverPara') <> nil,
        'acentos antes do cursor não deveriam suprimir o autocompletar após fechar a string');

      // Dentro de comentário //, { }, (* *) e string '...'
      Context.DocumentText :=
        '// Robo.' + LineEnding +
        '{ Robo. }' + LineEnding +
        '(* Robo. *)' + LineEnding +
        '  Registrar(''Robo.'');';
      Items.Clear;
      Context.TextBeforeCursor := '// Robo.';
      Context.CursorLine := 1;
      Context.CursorColumn := 9;
      Provider.Collect(Context, Items);
      Check(Items.Count = 0, 'autocompletar não deve abrir em comentário //');

      Items.Clear;
      Context.TextBeforeCursor := '{ Robo.';
      Context.CursorLine := 2;
      Context.CursorColumn := 8;
      Provider.Collect(Context, Items);
      Check(Items.Count = 0, 'autocompletar não deve abrir em comentário { }');

      Items.Clear;
      Context.TextBeforeCursor := '(* Robo.';
      Context.CursorLine := 3;
      Context.CursorColumn := 9;
      Provider.Collect(Context, Items);
      Check(Items.Count = 0, 'autocompletar não deve abrir em comentário (* *)');

      Items.Clear;
      Context.TextBeforeCursor := '  Registrar(''Robo.';
      Context.CursorLine := 4;
      Context.CursorColumn := 19;
      Provider.Collect(Context, Items);
      Check(Items.Count = 0, 'autocompletar não deve abrir em string');
    finally
      Items.Free;
      Context.Free;
      Provider := nil;
    end;
  finally
    Spec.Free;
    DeleteFile(JsonPath);
    RemoveDir(EmptyDir);
    RemoveDir(TempDir);
  end;
end;

var
  Search: TMNoteTextSearchService;
  Results: TMNoteSearchResults;
  Options: TMNoteSearchOptions;
  Estimator: TMNoteTokenEstimator;
  Estimate: TMNoteTokenEstimate;
  Tokens: Integer;
  UsageField, CommandText, Diff, Rebuilt, ErrorText: string;
  Fallback: Boolean;
  Hunks: array of Boolean;
  ThemeService: TMNoteEditorThemeService;
procedure CheckMultiArmClient;
var
  ListenSock, ClientSock: sockets.TSocket;
  Addr: TInetSockAddr;
  Len: TSockLen;
  Port: Word;
  Client: TMNoteMultiArmClient;
  CfgPath, Err, Host, Pwd, Buf, LineStr: string;
  CfgPort: Word;
  SL: TStringList;

  function SetNB(S: sockets.TSocket): Boolean;
  {$IFDEF WINDOWS}
  var M: u_long;
  begin
    M := 1;
    Result := ioctlsocket(WinSock2.TSocket(S), LongInt(FIONBIO), @M) = 0;
  end;
  {$ELSE}
  begin
    Result := True;
  end;
  {$ENDIF}

  procedure SendSrv(S: sockets.TSocket; const J: string);
  var P: RawByteString;
  begin
    P := RawByteString(J) + #10;
    fpSend(S, @P[1], Length(P), 0);
  end;

  function RecvSrvCmd(S: sockets.TSocket; MaxMs: Integer = 500): string;
  var
    B: array[0..4095] of Byte;
    G, NL, El: Integer;
    Ch: string;
  begin
    El := 0;
    while El < MaxMs do
    begin
      NL := Pos(#10, Buf);
      if NL > 0 then
      begin
        Result := Copy(Buf, 1, NL - 1);
        Delete(Buf, 1, NL);
        Exit;
      end;
      G := fpRecv(S, @B[0], SizeOf(B), 0);
      if G > 0 then
      begin
        SetLength(Ch, G);
        Move(B[0], Ch[1], G);
        Buf := Buf + Ch;
        Continue;
      end;
      Client.Poll;
      Sleep(5);
      Inc(El, 5);
    end;
    Result := '';
  end;

  procedure PumpClient(Ms: Integer = 80);
  var El: Integer;
  begin
    El := 0;
    while El < Ms do
    begin
      Client.Poll;
      Sleep(5);
      Inc(El, 5);
    end;
  end;

begin
  ListenSock := fpSocket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  Check(ListenSock <> sockets.TSocket(-1), 'socket servidor falso falhou');
  FillChar(Addr, SizeOf(Addr), 0);
  Addr.sin_family := AF_INET;
  Addr.sin_port := 0;
  Addr.sin_addr.s_addr := htonl($7F000001);
  Check(fpBind(ListenSock, @Addr, SizeOf(Addr)) = 0, 'bind servidor falso falhou');
  Check(fpListen(ListenSock, 2) = 0, 'listen servidor falso falhou');
  Len := SizeOf(Addr);
  Check(fpGetSockName(ListenSock, @Addr, @Len) = 0, 'getsockname falhou');
  Port := ntohs(Addr.sin_port);
  SetNB(ListenSock);

  CfgPath := IncludeTrailingPathDelimiter(GetTempDir) + 'mnote_multiarm_ide_test.json';
  SL := TStringList.Create;
  try
    SL.Text := Format('{"host":"127.0.0.1","port":%d,"password":"segredo-teste"}', [Port]);
    SL.SaveToFile(CfgPath);
  finally
    SL.Free;
  end;

  Client := TMNoteMultiArmClient.Create(nil);
  try
    Check(TMNoteMultiArmClient.LoadIdeConfig(CfgPath, Host, CfgPort, Pwd, Err),
      'LoadIdeConfig falhou: ' + Err);
    Check((Host = '127.0.0.1') and (CfgPort = Port) and (Pwd = 'segredo-teste'),
      'LoadIdeConfig leu valores errados');
    Check(Client.ConnectFromConfig(Err, CfgPath), 'ConnectFromConfig falhou: ' + Err);

    ClientSock := sockets.TSocket(-1);
    Len := SizeOf(Addr);
    while ClientSock = sockets.TSocket(-1) do
    begin
      ClientSock := fpAccept(ListenSock, @Addr, @Len);
      if ClientSock = sockets.TSocket(-1) then Sleep(5);
    end;
    SetNB(ClientSock);
    Buf := '';

    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"hello"', LineStr) > 0, 'cliente nao mandou hello: ' + LineStr);
    SendSrv(ClientSock, '{"event":"hello","version":1,"robot":"Doctor","simulated":true,"state":"parado"}');
    SendSrv(ClientSock, '{"event":"robot","simulated":true,"enabled":true,"alarm":"","joints":[10,20,30],"gripper":50}');
    PumpClient(80);
    Check(Client.Authed and Client.Simulated, 'cliente nao autenticou em simulacao');
    Check(Pos('SIMULAÇÃO', Client.TargetDisplayText) > 0, 'destino simulacao ausente: ' + Client.TargetDisplayText);

    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"names"', LineStr) > 0, 'cliente nao pediu names: ' + LineStr);
    SendSrv(ClientSock, '{"event":"names","cameras":["cam_mesa"],"areas":["zona_a"],"objects":["peca_1"]}');
    PumpClient(60);
    Check((Client.Cameras.Count = 1) and (Client.Areas.Count = 1) and (Client.Objects.Count = 1),
      'names nao foram armazenados');

    { Conferir com erro de linha/coluna }
    Check(Client.CheckProgram('prog.mpas', 'program P; begin x := 1; end.', Err), 'CheckProgram falhou');
    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"check"', LineStr) > 0, 'nao enviou check');
    SendSrv(ClientSock, '{"event":"error","message":"Identificador desconhecido","line":1,"column":18,"file":"prog.mpas"}');
    SendSrv(ClientSock, '{"event":"check","ok":false,"errors":1}');
    PumpClient(60);
    Check((Client.ProblemCount = 1) and (Client.ProblemAt(0).Line = 1) and (Client.ProblemAt(0).Column = 18),
      'problema de check nao foi registrado');

    { Breakpoints, run, pause, variables, stop }
    Check(Client.LoadProgram('prog.mpas', 'program P; begin Esperar(10); end.'), 'LoadProgram falhou');
    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"load"', LineStr) > 0, 'nao enviou load');
    Check(Client.SetBreakpoints([1]), 'SetBreakpoints falhou');
    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"breakpoints"', LineStr) > 0, 'nao enviou breakpoints');
    SendSrv(ClientSock, '{"event":"breakpoints","lines":[1]}');
    PumpClient(40);
    Check((Client.AcceptedBreakpointCount = 1) and (Client.AcceptedBreakpointAt(0) = 1),
      'breakpoints aceitos nao atualizados');

    Check(Client.RunProgram, 'RunProgram falhou');
    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"run"', LineStr) > 0, 'nao enviou run');
    SendSrv(ClientSock, '{"event":"state","state":"pausado","line":1,"message":"Pausado"}');
    PumpClient(60);
    LineStr := RecvSrvCmd(ClientSock);
    Check(Pos('"variables"', LineStr) > 0, 'cliente nao pediu variables ao pausar');
    SendSrv(ClientSock, '{"event":"variables","items":[{"name":"G","type":"Integer","value":"7"}]}');
    PumpClient(60);
    Check((Client.VariableCount = 1) and (Client.VariableAt(0).Name = 'G') and (Client.VariableAt(0).Value = '7'),
      'variables nao foram carregadas');

    { Troca para ROBO REAL e testa recusa do operador }
    SendSrv(ClientSock, '{"event":"robot","simulated":false,"enabled":true,"alarm":"","joints":[0,0,0],"gripper":0}');
    PumpClient(60);
    Check((not Client.Simulated) and (Pos('ROBÔ REAL', Client.TargetDisplayText) > 0),
      'destino ROBÔ REAL ausente: ' + Client.TargetDisplayText);
    SendSrv(ClientSock, '{"event":"error","message":"Execucao recusada pelo operador no MultiArm."}');
    SendSrv(ClientSock, '{"event":"state","state":"parado","line":0,"message":"Recusado"}');
    PumpClient(60);
    Check(Pos('recusada', LowerCase(Client.LastError)) > 0, 'recusa do operador nao registrada');

    { Queda de ligacao com programa executando }
    SendSrv(ClientSock, '{"event":"state","state":"executando","line":1,"message":"Executando"}');
    PumpClient(60);
    Check(Client.RunState = 'executando', 'nao entrou em executando');
    CloseSocket(ClientSock);
    ClientSock := sockets.TSocket(-1);
    PumpClient(80);
    Check((not Client.Connected) and (Client.RunState = 'parado'),
      'queda da ligacao nao encerrou execucao no cliente');
  finally
    if ClientSock <> sockets.TSocket(-1) then CloseSocket(ClientSock);
    CloseSocket(ListenSock);
    if FileExists(CfgPath) then DeleteFile(CfgPath);
    Client.Free;
  end;
end;

begin
  try
    Search := TMNoteTextSearchService.Create;
    Results := TMNoteSearchResults.Create;
    try
      Options := DefaultSearchOptions;
      Check(Search.SearchText('início'#10'café fim', 'CAFÉ', 'utf8.txt',
        Options, Results), Search.LastError);
      Check((Results.Count = 1) and (Results[0].Line = 2) and
        (Results[0].Column = 1), 'posição UTF-8 incorreta');
    finally
      Results.Free;
      Search.Free;
    end;
    Estimator := TMNoteTokenEstimator.Create;
    try
      Estimate := Estimator.EstimateLanguage('texto UTF-8 em português',
        'portuguese', 100);
      Check((Estimate.EstimatedTokens > 0) and
        (Estimate.TotalWithMargin > Estimate.EstimatedTokens),
        'estimativa ou margem inválida');
    finally
      Estimator.Free;
    end;
    Check(TMNoteTokenUsage.ExtractPromptTokens(
      '{"usageMetadata":{"promptTokenCount":19}}', Tokens,
      UsageField) and (Tokens = 19), 'usage real não foi interpretado');
    Check(TMNoteVoiceCommand.TryParse('OK MNote abra o projeto', 'OK MNote',
      CommandText) and (CommandText = 'abra o projeto'),
      'wake word não foi respeitada');
    CheckSemanticCompletion;
    Diff := TMNoteUnifiedDiff.Generate(
      'a'#10'b'#10'c'#10'd'#10'e'#10'f'#10'g'#10'h'#10'i'#10'j'#10'o'#10,
      'A'#10'b'#10'c'#10'd'#10'e'#10'f'#10'g'#10'h'#10'i'#10'j'#10'O'#10,
      'fixture.pas', Fallback);
    Check(TMNoteUnifiedDiff.HunkCount(Diff) = 2,
      'diff não separou alterações distantes');
    SetLength(Hunks, 2);
    Hunks[0] := True;
    Hunks[1] := False;
    Diff := TMNoteUnifiedDiff.SelectHunks(Diff, Hunks);
    Check(TMNoteUnifiedDiff.Apply(
      'a'#10'b'#10'c'#10'd'#10'e'#10'f'#10'g'#10'h'#10'i'#10'j'#10'o'#10,
      Diff, Rebuilt, ErrorText) and
      (Rebuilt =
        'A'#10'b'#10'c'#10'd'#10'e'#10'f'#10'g'#10'h'#10'i'#10'j'#10'o'#10),
      'aplicação parcial do diff falhou: ' + ErrorText);
        ThemeService := TMNoteEditorThemeService.Create;
    try
      ThemeService.LoadBuiltInTheme('Dark');
      Check(ThemeService.Current.Name = 'Dark', 'LoadBuiltInTheme Dark falhou');
      ThemeService.LoadBuiltInTheme('Blue');
      Check(ThemeService.Current.Name = 'Blue', 'LoadBuiltInTheme Blue falhou');
      ThemeService.LoadBuiltInTheme('Light');
      Check(ThemeService.Current.Name = 'Light', 'LoadBuiltInTheme Light falhou');
      Check(ThemeService.LoadTheme('Dark', '') and (ThemeService.Current.Name = 'Dark'),
        'LoadTheme Dark com arquivo vazio falhou');
      Check(ThemeService.LoadTheme('Blue', 'arquivo_inexistente.json') and (ThemeService.Current.Name = 'Blue'),
        'LoadTheme Blue com arquivo inexistente deveria usar fallback built-in');
      Check(ThemeService.LoadTheme('Light', '') and (ThemeService.Current.Name = 'Light'),
        'LoadTheme Light falhou');
    finally
      ThemeService.Free;
    end;
    CheckSecretStore;
    CheckAIRouter;
    CheckTaskFlow;
    CheckTaskHandler;
    CheckMultiArmLanguageAndCompletion;
    CheckMultiArmClient;
    WriteLn('OK: núcleo portátil compilado e validado em ',
      {$I %FPCTARGETCPU%}, '-', {$I %FPCTARGETOS%});
    Halt(0);
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'FALHA: ', E.Message);
      Halt(1);
    end;
  end;
end.
