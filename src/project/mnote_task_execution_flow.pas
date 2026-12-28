unit mnote_task_execution_flow;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson, jsonparser;

type
  TMNoteTaskExecutionStep = (tesPrepareContext, tesRequestSolution,
    tesValidateProposal, tesReviewDiff, tesApply, tesTest, tesConclude);
  TMNoteExecutionStatus = (esPending, esCompleted, esSkipped, esFailed);

  TMNoteExecutionStepState = record
    Status: TMNoteExecutionStatus;
    Evidence: string;
  end;

  TMNoteExecutionHandler = function(AStep: TMNoteTaskExecutionStep;
    out AEvidence, AError: string): Boolean of object;

  TMNoteTaskExecutionFlow = class
  private
    FTaskID: string;
    FPlanOnly: Boolean;
    FStates: array[TMNoteTaskExecutionStep] of TMNoteExecutionStepState;
    FLastError: string;
    FStateFile: string;
    function PreviousReady(AStep: TMNoteTaskExecutionStep): Boolean;
  public
    constructor Create(const ATaskID: string; APlanOnly: Boolean);
    function PrepareContext(const AContextEvidence: string): Boolean;
    function RecordStep(AStep: TMNoteTaskExecutionStep;
      AStatus: TMNoteExecutionStatus; const AEvidence: string): Boolean;
    function State(AStep: TMNoteTaskExecutionStep): TMNoteExecutionStepState;
    function IsReallyCompleted: Boolean;
    function NextPendingStep(out AStep: TMNoteTaskExecutionStep): Boolean;
    function ExecuteNextStep(AHandler: TMNoteExecutionHandler): Boolean;
    function ExportState: string;
    function SaveStateToFile(const AFileName: string): Boolean;
    function LoadStateFromFile(const AFileName: string): Boolean;
    function RestoreState(const AJSON: string): Boolean;
    property StateFile: string read FStateFile write FStateFile;
    property TaskID: string read FTaskID;
    property PlanOnly: Boolean read FPlanOnly;
    property LastError: string read FLastError;
  end;

implementation

{$IFDEF WINDOWS}
uses Windows;
{$ENDIF}

constructor TMNoteTaskExecutionFlow.Create(const ATaskID: string;
  APlanOnly: Boolean);
var
  Step: TMNoteTaskExecutionStep;
begin
  inherited Create;
  FTaskID := ATaskID;
  FPlanOnly := APlanOnly;
  for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
  begin
    FStates[Step].Status := esPending;
    FStates[Step].Evidence := '';
  end;
end;

function TMNoteTaskExecutionFlow.PreviousReady(
  AStep: TMNoteTaskExecutionStep): Boolean;
var
  Previous: TMNoteTaskExecutionStep;
begin
  if AStep = Low(TMNoteTaskExecutionStep) then Exit(True);
  Previous := Pred(AStep);
  Result := FStates[Previous].Status in [esCompleted, esSkipped];
end;

function TMNoteTaskExecutionFlow.PrepareContext(
  const AContextEvidence: string): Boolean;
begin
  Result := RecordStep(tesPrepareContext, esCompleted, AContextEvidence);
  if Result and FPlanOnly then
    Result := RecordStep(tesRequestSolution, esSkipped,
      'PlanOnly: nenhuma solução foi solicitada ou executada.');
end;

function TMNoteTaskExecutionFlow.RecordStep(AStep: TMNoteTaskExecutionStep;
  AStatus: TMNoteExecutionStatus; const AEvidence: string): Boolean;
var
  Step: TMNoteTaskExecutionStep;
  PreviousStates: array[TMNoteTaskExecutionStep] of TMNoteExecutionStepState;
begin
  FLastError := '';
  Result := False;
  if not PreviousReady(AStep) then
  begin FLastError := 'A etapa anterior ainda não foi concluída ou pulada.'; Exit; end;
  if (AStatus = esCompleted) and (Trim(AEvidence) = '') then
  begin FLastError := 'Uma etapa concluída exige evidência real.'; Exit; end;
  if FPlanOnly and (AStatus = esCompleted) and
    (AStep in [tesRequestSolution, tesReviewDiff, tesApply, tesTest, tesConclude]) then
  begin FLastError := 'PlanOnly não pode declarar execução concluída.'; Exit; end;
  if (AStep = tesConclude) and (AStatus = esCompleted) and
    ((FStates[tesApply].Status <> esCompleted) or
     (FStates[tesTest].Status <> esCompleted)) then
  begin FLastError := 'Conclusão exige Apply e testes reais.'; Exit; end;
  for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
    PreviousStates[Step] := FStates[Step];
  if (FStates[AStep].Status <> AStatus) or
    (FStates[AStep].Evidence <> AEvidence) then
    for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
      if Ord(Step) > Ord(AStep) then
      begin
        FStates[Step].Status := esPending;
        FStates[Step].Evidence := '';
      end;
  FStates[AStep].Status := AStatus;
  FStates[AStep].Evidence := AEvidence;
  if (FStateFile <> '') and (not SaveStateToFile(FStateFile)) then
  begin
    for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
      FStates[Step] := PreviousStates[Step];
    Exit;
  end;
  Result := True;
end;

function TMNoteTaskExecutionFlow.State(
  AStep: TMNoteTaskExecutionStep): TMNoteExecutionStepState;
begin
  Result := FStates[AStep];
end;

function TMNoteTaskExecutionFlow.NextPendingStep(
  out AStep: TMNoteTaskExecutionStep): Boolean;
var
  Step: TMNoteTaskExecutionStep;
begin
  Result := False;
  AStep := Low(TMNoteTaskExecutionStep);
  if FPlanOnly or IsReallyCompleted then Exit;
  for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
    if FStates[Step].Status in [esPending, esFailed] then
    begin
      AStep := Step;
      Exit(PreviousReady(Step));
    end;
end;

function TMNoteTaskExecutionFlow.ExecuteNextStep(
  AHandler: TMNoteExecutionHandler): Boolean;
var
  Step: TMNoteTaskExecutionStep;
  Evidence, ErrorText: string;
  Success: Boolean;
begin
  Result := False;
  FLastError := '';
  if not Assigned(AHandler) then
  begin
    FLastError := 'Executor de etapa não configurado.';
    Exit;
  end;
  if not NextPendingStep(Step) then
  begin
    FLastError := 'Nenhuma etapa disponível para execução.';
    Exit;
  end;
  Evidence := '';
  ErrorText := '';
  try
    Success := AHandler(Step, Evidence, ErrorText);
  except
    on E: Exception do
    begin
      Success := False;
      ErrorText := E.Message;
    end;
  end;
  if Success and (Trim(Evidence) <> '') then
    Exit(RecordStep(Step, esCompleted, Evidence));
  if Trim(ErrorText) = '' then
    ErrorText := 'Etapa sem evidência de sucesso.';
  if RecordStep(Step, esFailed, ErrorText) then
    FLastError := ErrorText;
end;

function TMNoteTaskExecutionFlow.IsReallyCompleted: Boolean;
begin
  Result := (not FPlanOnly) and
    (FStates[tesConclude].Status = esCompleted);
end;


function TMNoteTaskExecutionFlow.ExportState: string;
var
  Root: TJSONObject;
  Steps: TJSONArray;
  Step: TMNoteTaskExecutionStep;
begin
  Root := TJSONObject.Create;
  try
    Root.Add('version', 1);
    Root.Add('task_id', FTaskID);
    Root.Add('plan_only', FPlanOnly);
    Steps := TJSONArray.Create;
    Root.Add('steps', Steps);
    for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
      Steps.Add(TJSONObject.Create(['status', Ord(FStates[Step].Status),
        'evidence', FStates[Step].Evidence]));
    Result := Root.AsJSON;
  finally
    Root.Free;
  end;
end;

function TMNoteTaskExecutionFlow.RestoreState(const AJSON: string): Boolean;
var
  Data: TJSONData;
  Root, Item: TJSONObject;
  Steps: TJSONArray;
  Candidate: TMNoteTaskExecutionFlow;
  Step: TMNoteTaskExecutionStep;
  Status: Integer;
begin
  Result := False;
  FLastError := '';
  Data := nil;
  Candidate := nil;
  try
    try
      Data := GetJSON(AJSON);
      if not (Data is TJSONObject) then
        raise Exception.Create('Estado deve ser um objeto.');
      Root := TJSONObject(Data);
      if (Root.Get('version', 0) <> 1) or
        (Root.Get('task_id', '') <> FTaskID) or
        (Root.Get('plan_only', not FPlanOnly) <> FPlanOnly) then
        raise Exception.Create('Estado incompatível com a tarefa.');
      Steps := Root.Arrays['steps'];
      if Steps.Count <> Ord(High(TMNoteTaskExecutionStep)) + 1 then
        raise Exception.Create('Quantidade de etapas inválida.');
      Candidate := TMNoteTaskExecutionFlow.Create(FTaskID, FPlanOnly);
      for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
      begin
        Item := Steps.Objects[Ord(Step)];
        Status := Item.Get('status', -1);
        if (Status < Ord(Low(TMNoteExecutionStatus))) or
          (Status > Ord(High(TMNoteExecutionStatus))) then
          raise Exception.Create('Estado de etapa inválido.');
        if Status = Ord(esPending) then
        begin
          if Item.Get('evidence', '') <> '' then
            raise Exception.Create('Etapa pendente contém evidência.');
          Continue;
        end;
        if not Candidate.RecordStep(Step, TMNoteExecutionStatus(Status),
          Item.Get('evidence', '')) then
          raise Exception.Create(Candidate.LastError);
      end;
      for Step := Low(TMNoteTaskExecutionStep) to High(TMNoteTaskExecutionStep) do
        FStates[Step] := Candidate.FStates[Step];
      Result := True;
    except
      on E: Exception do FLastError := E.Message;
    end;
  finally
    Candidate.Free;
    Data.Free;
  end;
end;

function TMNoteTaskExecutionFlow.SaveStateToFile(const AFileName: string): Boolean;
var
  Stream: TFileStream;
  Payload: string;
  TempName: string;
begin
  Result := False;
  FLastError := '';
  TempName := '';
  try
    if Trim(AFileName) = '' then
      raise Exception.Create('Arquivo de estado não informado.');
    TempName := SysUtils.GetTempFileName(ExtractFileDir(ExpandFileName(AFileName)), 'mnt');
    Payload := ExportState;
    Stream := TFileStream.Create(TempName, fmCreate);
    try
      if Length(Payload) > 0 then
        Stream.WriteBuffer(Payload[1], Length(Payload));
    finally
      Stream.Free;
    end;
    {$IFDEF WINDOWS}
    if not MoveFileExW(PWideChar(UTF8Decode(TempName)),
      PWideChar(UTF8Decode(AFileName)),
      MOVEFILE_REPLACE_EXISTING or $00000008) then
    {$ELSE}
    if not RenameFile(TempName, AFileName) then
    {$ENDIF}
      raise Exception.Create('Não foi possível substituir o arquivo de estado.');
    TempName := '';
    Result := True;
  except
    on E: Exception do FLastError := E.Message;
  end;
  if TempName <> '' then SysUtils.DeleteFile(TempName);
end;

function TMNoteTaskExecutionFlow.LoadStateFromFile(const AFileName: string): Boolean;
var
  Stream: TFileStream;
  Payload: string;
begin
  Result := False;
  FLastError := '';
  try
    Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite);
    try
      if Stream.Size > 16 * 1024 * 1024 then
        raise Exception.Create('Arquivo de estado excede o limite de 16 MB.');
      SetLength(Payload, Stream.Size);
      if Length(Payload) > 0 then
        Stream.ReadBuffer(Payload[1], Length(Payload));
    finally
      Stream.Free;
    end;
    Result := RestoreState(Payload);
  except
    on E: Exception do FLastError := E.Message;
  end;
end;

end.
