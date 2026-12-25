program ci_core_runner;

{$mode objfpc}{$H+}
{$codepage utf8}

uses
  Classes, SysUtils, mnote_ai_router, mnote_ai_types, mnote_search_types, mnote_text_search_service,
  mnote_token_estimator, mnote_token_usage, mnote_voice_command,
  mnote_unified_diff, mnote_completion_types, mnote_pascal_semantic_resolver,
  mnote_editor_theme, mnote_secret_store, mnote_task_execution_flow;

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
