unit mnote_output_model;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMNoteOutputChannel = (mocBuild, mocAI, mocSearch, mocDatabase,
    mocPython, mocAgent, mocLog);
  TMNoteOutputChangedEvent = procedure(Sender: TObject;
    AChannel: TMNoteOutputChannel) of object;

  { TMNoteOutputModel }

  TMNoteOutputModel = class
  private
    FLines: array[TMNoteOutputChannel] of TStringList;
    // última linha do canal ainda sem quebra (saída de processo em pedaços)
    FOpenLine: array[TMNoteOutputChannel] of Boolean;
    FOnChanged: TMNoteOutputChangedEvent;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(AChannel: TMNoteOutputChannel; const AText: string);
    { Acrescenta AText como linha(s) completa(s), sempre começando em linha nova. }
    procedure AddLine(AChannel: TMNoteOutputChannel; const AText: string);
    procedure SetText(AChannel: TMNoteOutputChannel; const AText: string);
    procedure Clear(AChannel: TMNoteOutputChannel);
    function TextOf(AChannel: TMNoteOutputChannel): string;
    function LinesOf(AChannel: TMNoteOutputChannel): TStrings;
    class function ChannelName(AChannel: TMNoteOutputChannel): string; static;
    property OnChanged: TMNoteOutputChangedEvent read FOnChanged write FOnChanged;
  end;

implementation

constructor TMNoteOutputModel.Create;
var
  Channel: TMNoteOutputChannel;
begin
  inherited Create;
  for Channel := Low(TMNoteOutputChannel) to High(TMNoteOutputChannel) do
    FLines[Channel] := TStringList.Create;
end;

destructor TMNoteOutputModel.Destroy;
var
  Channel: TMNoteOutputChannel;
begin
  for Channel := Low(TMNoteOutputChannel) to High(TMNoteOutputChannel) do
    FLines[Channel].Free;
  inherited Destroy;
end;

procedure TMNoteOutputModel.Add(AChannel: TMNoteOutputChannel;
  const AText: string);
var
  Value, Part: string;
  I, Start: Integer;
  First: Boolean;
  L: TStringList;
begin
  if AText = '' then Exit;
  Value := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
  Value := StringReplace(Value, #13, #10, [rfReplaceAll]);
  L := FLines[AChannel];
  First := True;
  Start := 1;
  for I := 1 to Length(Value) + 1 do
    if (I > Length(Value)) or (Value[I] = #10) then
    begin
      Part := Copy(Value, Start, I - Start);
      Start := I + 1;
      // texto terminado em quebra: não cria linha vazia no fim
      if (I > Length(Value)) and (Part = '') and not First then Break;
      if First and FOpenLine[AChannel] and (L.Count > 0) then
        L[L.Count - 1] := L[L.Count - 1] + Part
      else
        L.Add(Part);
      First := False;
    end;
  FOpenLine[AChannel] := Value[Length(Value)] <> #10;
  if Assigned(FOnChanged) then FOnChanged(Self, AChannel);
end;

procedure TMNoteOutputModel.AddLine(AChannel: TMNoteOutputChannel;
  const AText: string);
begin
  FOpenLine[AChannel] := False;
  Add(AChannel, AText + #10);
end;

procedure TMNoteOutputModel.SetText(AChannel: TMNoteOutputChannel;
  const AText: string);
begin
  FLines[AChannel].Text := AText;
  FOpenLine[AChannel] := False;
  if Assigned(FOnChanged) then FOnChanged(Self, AChannel);
end;

procedure TMNoteOutputModel.Clear(AChannel: TMNoteOutputChannel);
begin
  FLines[AChannel].Clear;
  FOpenLine[AChannel] := False;
  if Assigned(FOnChanged) then FOnChanged(Self, AChannel);
end;

function TMNoteOutputModel.TextOf(AChannel: TMNoteOutputChannel): string;
begin
  Result := FLines[AChannel].Text;
end;

function TMNoteOutputModel.LinesOf(AChannel: TMNoteOutputChannel): TStrings;
begin
  Result := FLines[AChannel];
end;

class function TMNoteOutputModel.ChannelName(
  AChannel: TMNoteOutputChannel): string;
begin
  case AChannel of
    mocBuild: Result := 'Build';
    mocAI: Result := 'AI';
    mocSearch: Result := 'Search';
    mocDatabase: Result := 'Database';
    mocPython: Result := 'Python';
    mocAgent: Result := 'Agent';
  else
    Result := 'Log';
  end;
end;

end.
