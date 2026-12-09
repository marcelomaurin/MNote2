unit mnote_ai_trace;

{ Log de desenvolvimento do pipeline de IA.

  Registra, em ordem, cada passo interno de uma solicitação à IA (da pergunta
  na interface até a resposta exibida): roteamento, orçamento de tokens,
  chamadas aos perfis/provedores, ferramentas, validações de contrato,
  recuperações e mudanças de estado. Cada entrada informa ONDE ocorreu
  (Unidade.Método), O QUE ocorreu (evento), um resumo e os dados completos.

  É thread-safe: o serviço de IA roda em TThread e grava aqui diretamente.
  A interface (TMNoteAILogPanel) lê por Snapshot/Version, sem eventos
  cruzando threads. }

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, SyncObjs, LazUTF8;

type
  TMNoteAITraceLevel = (atlInfo, atlRequest, atlResponse, atlDecision,
    atlTool, atlState, atlWarning, atlError);

  TMNoteAITraceEntry = record
    Seq: Int64;
    Time: TDateTime;
    ElapsedMS: QWord;
    ThreadID: PtrUInt;
    MainThread: Boolean;
    Level: TMNoteAITraceLevel;
    Location: string;
    Event: string;
    Summary: string;
    Data: string;
  end;
  TMNoteAITraceEntryArray = array of TMNoteAITraceEntry;

  { TMNoteAITrace }

  TMNoteAITrace = class
  private
    FLock: TCriticalSection;
    FEntries: TMNoteAITraceEntryArray;
    FCount: Integer;
    FStart: Integer;
    FNextSeq: Int64;
    FVersion: Int64;
    FGeneration: Integer;
    FStartTick: QWord;
    FMaxEntries: Integer;
    FMaxDataLength: Integer;
    FEnabled: Boolean;
    FLiveLabel: string;
    FLiveText: string;
    FLiveVersion: Int64;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(ALevel: TMNoteAITraceLevel; const ALocation, AEvent,
      ASummary: string; const AData: string = '');
    procedure Clear;
    { Copia as entradas com Seq > ASinceSeq. }
    function Snapshot(ASinceSeq: Int64): TMNoteAITraceEntryArray;
    function Count: Integer;
    function Version: Int64;
    function Generation: Integer;
    function AsText: string;
    { Texto que o modelo está gerando agora (streaming do TCHATGPT).
      LiveBegin zera o texto da chamada; LiveAppend acrescenta um pedaço;
      LiveSnapshot devolve a versão (muda a cada alteração). Thread-safe. }
    procedure LiveBegin(const ALabel: string);
    procedure LiveAppend(const AChunk: string);
    function LiveSnapshot(out ALabel, AText: string): Int64;
    property MaxEntries: Integer read FMaxEntries write FMaxEntries;
    property MaxDataLength: Integer read FMaxDataLength write FMaxDataLength;
    property Enabled: Boolean read FEnabled write FEnabled;
  end;

function AITrace: TMNoteAITrace;
procedure AITraceLog(ALevel: TMNoteAITraceLevel; const ALocation, AEvent,
  ASummary: string; const AData: string = '');
{ Monta "nome: valor" por linha. ANamesValues = [nome1, valor1, nome2, ...]. }
function AITraceKV(const ANamesValues: array of string): string;
{ Bloco rotulado para textos longos (prompt, resposta, JSON bruto). }
function AITraceBlock(const ATitle, AText: string): string;
function AITraceShort(const AText: string; AMaxLength: Integer = 160): string;
function AITraceLevelName(ALevel: TMNoteAITraceLevel): string;
function AITraceProviderName(AProvider: Integer): string;
function AITraceBool(AValue: Boolean): string;
function AITraceFormatEntry(const AEntry: TMNoteAITraceEntry): string;

implementation

var
  GTrace: TMNoteAITrace = nil;

function AITrace: TMNoteAITrace;
begin
  if GTrace = nil then GTrace := TMNoteAITrace.Create;
  Result := GTrace;
end;

procedure AITraceLog(ALevel: TMNoteAITraceLevel; const ALocation, AEvent,
  ASummary: string; const AData: string);
begin
  try
    AITrace.Add(ALevel, ALocation, AEvent, ASummary, AData);
  except
    { O log nunca pode derrubar o fluxo da IA. }
  end;
end;

function AITraceKV(const ANamesValues: array of string): string;
var
  I: Integer;
begin
  Result := '';
  I := 0;
  while I < High(ANamesValues) do
  begin
    Result := Result + ANamesValues[I] + ': ' + ANamesValues[I + 1] + LineEnding;
    Inc(I, 2);
  end;
end;

function AITraceBlock(const ATitle, AText: string): string;
begin
  Result := LineEnding + '----- ' + ATitle + Format(' (%d caracteres) -----',
    [Length(AText)]) + LineEnding + AText + LineEnding;
end;

function AITraceShort(const AText: string; AMaxLength: Integer): string;
begin
  Result := StringReplace(AText, #13#10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #9, ' ', [rfReplaceAll]);
  Result := Trim(Result);
  if UTF8Length(Result) > AMaxLength then
    Result := UTF8Copy(Result, 1, AMaxLength) + '...';
end;

function AITraceLevelName(ALevel: TMNoteAITraceLevel): string;
begin
  case ALevel of
    atlRequest: Result := 'REQ';
    atlResponse: Result := 'RESP';
    atlDecision: Result := 'DECISÃO';
    atlTool: Result := 'TOOL';
    atlState: Result := 'ESTADO';
    atlWarning: Result := 'AVISO';
    atlError: Result := 'ERRO';
  else
    Result := 'INFO';
  end;
end;

function AITraceProviderName(AProvider: Integer): string;
begin
  case AProvider of
    0: Result := 'OpenAI';
    1: Result := 'OpenRouter';
    2: Result := 'Cerebras';
    3: Result := 'Local';
    4: Result := 'Gemini';
  else
    Result := 'Provider ' + IntToStr(AProvider);
  end;
end;

function AITraceBool(AValue: Boolean): string;
begin
  if AValue then Result := 'sim' else Result := 'não';
end;

function AITraceFormatEntry(const AEntry: TMNoteAITraceEntry): string;
var
  ThreadText: string;
begin
  if AEntry.MainThread then ThreadText := 'UI'
  else ThreadText := 'T' + IntToStr(AEntry.ThreadID);
  Result := Format('#%d  %s  +%d ms  [%s]  %s  <%s>  %s',
    [AEntry.Seq, FormatDateTime('hh:nn:ss.zzz', AEntry.Time),
     AEntry.ElapsedMS, ThreadText, AITraceLevelName(AEntry.Level),
     AEntry.Location, AEntry.Event]) + LineEnding +
    '  ' + AEntry.Summary + LineEnding;
  if AEntry.Data <> '' then
    Result := Result + AEntry.Data + LineEnding;
end;

{ TMNoteAITrace }

constructor TMNoteAITrace.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FMaxEntries := 4000;
  FMaxDataLength := 60000;
  FEnabled := True;
  FNextSeq := 1;
  FStartTick := GetTickCount64;
end;

destructor TMNoteAITrace.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

procedure TMNoteAITrace.Add(ALevel: TMNoteAITraceLevel; const ALocation,
  AEvent, ASummary: string; const AData: string);
var
  Entry: TMNoteAITraceEntry;
  Index: Integer;
begin
  if not FEnabled then Exit;
  Entry.Time := Now;
  Entry.ThreadID := PtrUInt(GetCurrentThreadId);
  Entry.MainThread := GetCurrentThreadId = MainThreadID;
  Entry.Level := ALevel;
  Entry.Location := ALocation;
  Entry.Event := AEvent;
  Entry.Summary := ASummary;
  if Length(AData) > FMaxDataLength then
    Entry.Data := Copy(AData, 1, FMaxDataLength) + LineEnding +
      Format('[... log truncado: %d de %d caracteres exibidos]',
        [FMaxDataLength, Length(AData)])
  else
    Entry.Data := AData;
  FLock.Enter;
  try
    Entry.Seq := FNextSeq;
    Inc(FNextSeq);
    Entry.ElapsedMS := GetTickCount64 - FStartTick;
    if Length(FEntries) <> FMaxEntries then
    begin
      { Primeira gravação, após Clear ou capacidade alterada: novo buffer. }
      SetLength(FEntries, FMaxEntries);
      FCount := 0;
      FStart := 0;
    end;
    if FCount < FMaxEntries then
    begin
      Index := (FStart + FCount) mod FMaxEntries;
      Inc(FCount);
    end
    else
    begin
      Index := FStart;
      FStart := (FStart + 1) mod FMaxEntries;
    end;
    FEntries[Index] := Entry;
    Inc(FVersion);
  finally
    FLock.Leave;
  end;
end;

procedure TMNoteAITrace.Clear;
begin
  FLock.Enter;
  try
    SetLength(FEntries, 0);
    FCount := 0;
    FStart := 0;
    FStartTick := GetTickCount64;
    Inc(FGeneration);
    Inc(FVersion);
  finally
    FLock.Leave;
  end;
end;

function TMNoteAITrace.Snapshot(ASinceSeq: Int64): TMNoteAITraceEntryArray;
var
  I, N: Integer;
begin
  Result := nil;
  FLock.Enter;
  try
    SetLength(Result, FCount);
    N := 0;
    for I := 0 to FCount - 1 do
      if FEntries[(FStart + I) mod Length(FEntries)].Seq > ASinceSeq then
      begin
        Result[N] := FEntries[(FStart + I) mod Length(FEntries)];
        Inc(N);
      end;
    SetLength(Result, N);
  finally
    FLock.Leave;
  end;
end;

function TMNoteAITrace.Count: Integer;
begin
  FLock.Enter;
  try
    Result := FCount;
  finally
    FLock.Leave;
  end;
end;

function TMNoteAITrace.Version: Int64;
begin
  FLock.Enter;
  try
    Result := FVersion;
  finally
    FLock.Leave;
  end;
end;

function TMNoteAITrace.Generation: Integer;
begin
  FLock.Enter;
  try
    Result := FGeneration;
  finally
    FLock.Leave;
  end;
end;

function TMNoteAITrace.AsText: string;
var
  Items: TMNoteAITraceEntryArray;
  I: Integer;
begin
  Items := Snapshot(0);
  Result := '';
  for I := 0 to High(Items) do
    Result := Result + AITraceFormatEntry(Items[I]) + LineEnding;
end;

procedure TMNoteAITrace.LiveBegin(const ALabel: string);
begin
  FLock.Enter;
  try
    FLiveLabel := ALabel;
    FLiveText := '';
    Inc(FLiveVersion);
  finally
    FLock.Leave;
  end;
end;

procedure TMNoteAITrace.LiveAppend(const AChunk: string);
const
  MaxLive = 20000;
begin
  if AChunk = '' then Exit;
  FLock.Enter;
  try
    FLiveText := FLiveText + AChunk;
    if Length(FLiveText) > MaxLive then
      Delete(FLiveText, 1, Length(FLiveText) - MaxLive);
    Inc(FLiveVersion);
  finally
    FLock.Leave;
  end;
end;

function TMNoteAITrace.LiveSnapshot(out ALabel, AText: string): Int64;
begin
  FLock.Enter;
  try
    ALabel := FLiveLabel;
    AText := FLiveText;
    Result := FLiveVersion;
  finally
    FLock.Leave;
  end;
end;

finalization
  FreeAndNil(GTrace);

end.
