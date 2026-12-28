unit mnote_multiarm_completion_provider;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,
  mnote_completion_types, mnote_completion_provider, mnote_multiarm_language;

type
  TMNoteMultiArmCompletionTrFunc = function(const AKey: string): string;

var
  MNoteMultiArmCompletionTr: TMNoteMultiArmCompletionTrFunc = nil;

type
  TMNoteMultiArmCompletionProvider = class(TInterfacedObject, IMNoteCompletionProvider)
  private
    FSpec: TMNoteMultiArmLanguageSpec;
    function ActiveSpec: TMNoteMultiArmLanguageSpec;
  public
    constructor Create(ASpec: TMNoteMultiArmLanguageSpec = nil);
    function Supports(AContext: TMNoteCompletionContext): Boolean;
    procedure Collect(AContext: TMNoteCompletionContext;
      AItems: TMNoteCompletionItems);
    function ResolveDocumentation(AItem: TMNoteCompletionItem): string;
  end;

implementation

type
  TParsedVar = record
    Name: string;
    TypeName: string;
    ElementType: string;
    IsArray: Boolean;
    IsLocal: Boolean;
    ScopeStartLine: Integer;
    ScopeEndLine: Integer;
  end;

  TParsedRecordField = record
    Name: string;
    TypeName: string;
  end;

  TParsedRecord = record
    Name: string;
    Fields: array of TParsedRecordField;
  end;

  TParsedTypeAlias = record
    Name: string;
    ElementType: string;
    IsArray: Boolean;
  end;

  TParsedRoutine = record
    Name: string;
    Kind: string;
    Signature: string;
  end;

  TParsedConst = record
    Name: string;
    TypeName: string;
  end;

function IsIdentStart(Ch: Char): Boolean; inline;
begin
  Result := Ch in ['A'..'Z', 'a'..'z', '_'];
end;

function IsIdentChar(Ch: Char): Boolean; inline;
begin
  Result := Ch in ['A'..'Z', 'a'..'z', '0'..'9', '_'];
end;

function StartsWithCI(const AText, APrefix: string): Boolean;
begin
  if APrefix = '' then Exit(True);
  Result := (Length(AText) >= Length(APrefix)) and
    SameText(Copy(AText, 1, Length(APrefix)), APrefix);
end;

function IsInsideCommentOrString(const ADocumentText, ATextBeforeCursor: string;
  ACursorLine, ACursorColumn: Integer): Boolean;
type
  TScanState = (ssNormal, ssLineComment, ssBraceComment, ssParenComment, ssString);
var
  State: TScanState;
  Line, Col, I, Len: Integer;
  TextToScan: string;
  Ch, NextCh: Char;
  HasLineCol: Boolean;
begin
  State := ssNormal;
  HasLineCol := (ACursorLine > 0) and (ACursorColumn > 0) and (ADocumentText <> '');
  if HasLineCol then
    TextToScan := ADocumentText
  else
    TextToScan := ATextBeforeCursor;

  Line := 1;
  Col := 1;
  I := 1;
  Len := Length(TextToScan);
  while I <= Len do
  begin
    if HasLineCol and ((Line > ACursorLine) or
      ((Line = ACursorLine) and (Col >= ACursorColumn))) then
      Break;

    Ch := TextToScan[I];
    if I < Len then NextCh := TextToScan[I + 1] else NextCh := #0;

    case State of
      ssNormal:
        begin
          if Ch = '''' then
            State := ssString
          else if (Ch = '/') and (NextCh = '/') then
          begin
            State := ssLineComment;
            Inc(I); Inc(Col);
          end
          else if Ch = '{' then
            State := ssBraceComment
          else if (Ch = '(') and (NextCh = '*') then
          begin
            State := ssParenComment;
            Inc(I); Inc(Col);
          end;
        end;
      ssLineComment:
        begin
          if Ch = #10 then
            State := ssNormal;
        end;
      ssBraceComment:
        begin
          if Ch = '}' then
            State := ssNormal;
        end;
      ssParenComment:
        begin
          if (Ch = '*') and (NextCh = ')') then
          begin
            State := ssNormal;
            Inc(I); Inc(Col);
          end;
        end;
      ssString:
        begin
          if Ch = '''' then
          begin
            if NextCh = '''' then
            begin
              Inc(I); Inc(Col);
            end
            else
              State := ssNormal;
          end
          else if (Ch = #10) or (Ch = #13) then
            State := ssNormal;
        end;
    end;

    if Ch = #10 then
    begin
      Inc(Line);
      Col := 1;
    end
    else if (Ch <> #13) and ((Byte(Ch) and $C0) <> $80) then
      Inc(Col);

    Inc(I);
  end;

  Result := State <> ssNormal;
end;

function ExtractTrailingIdent(const AText: string): string;
var
  I, StartPos: Integer;
begin
  I := Length(AText);
  while (I >= 1) and IsIdentChar(AText[I]) do
    Dec(I);
  StartPos := I + 1;
  Result := Copy(AText, StartPos, Length(AText) - StartPos + 1);
end;

function ExtractQualifierBeforeDot(const ATextBeforeCursor: string;
  out AQualifier, AMemberPrefix: string; out AIsIndexed: Boolean): Boolean;
var
  I, EndIdent, Depth: Integer;
begin
  Result := False;
  AQualifier := '';
  AMemberPrefix := '';
  AIsIndexed := False;

  I := Length(ATextBeforeCursor);
  while (I >= 1) and IsIdentChar(ATextBeforeCursor[I]) do
    Dec(I);
  AMemberPrefix := Copy(ATextBeforeCursor, I + 1, Length(ATextBeforeCursor) - I);

  if (I < 1) or (ATextBeforeCursor[I] <> '.') then
    Exit;
  Dec(I);

  while (I >= 1) and (ATextBeforeCursor[I] in [' ', #9]) do
    Dec(I);

  if (I >= 1) and (ATextBeforeCursor[I] = ']') then
  begin
    AIsIndexed := True;
    Depth := 1;
    Dec(I);
    while (I >= 1) and (Depth > 0) do
    begin
      if ATextBeforeCursor[I] = ']' then Inc(Depth)
      else if ATextBeforeCursor[I] = '[' then Dec(Depth);
      Dec(I);
    end;
    if Depth <> 0 then Exit;
    while (I >= 1) and (ATextBeforeCursor[I] in [' ', #9]) do
      Dec(I);
  end;

  EndIdent := I;
  while (I >= 1) and IsIdentChar(ATextBeforeCursor[I]) do
    Dec(I);
  AQualifier := Copy(ATextBeforeCursor, I + 1, EndIdent - I);
  Result := (AQualifier <> '') and IsIdentStart(AQualifier[1]);
end;

type
  TToken = record
    Text: string;
    Line: Integer;
    IsIdent: Boolean;
  end;
  TTokenArray = array of TToken;

procedure TokenizeCode(const ASource: string; out ATokens: TTokenArray);
type
  TScanState = (ssNormal, ssLineComment, ssBraceComment, ssParenComment, ssString);
var
  State: TScanState;
  I, Len, Line, StartPos, Cap, Count: Integer;
  Ch, NextCh: Char;

  procedure AddTok(const S: string; ALine: Integer; AIsIdent: Boolean);
  begin
    if Count >= Cap then
    begin
      if Cap = 0 then Cap := 128 else Cap := Cap * 2;
      SetLength(ATokens, Cap);
    end;
    ATokens[Count].Text := S;
    ATokens[Count].Line := ALine;
    ATokens[Count].IsIdent := AIsIdent;
    Inc(Count);
  end;

begin
  Cap := 0;
  Count := 0;
  SetLength(ATokens, 0);
  State := ssNormal;
  Line := 1;
  I := 1;
  Len := Length(ASource);
  while I <= Len do
  begin
    Ch := ASource[I];
    if I < Len then NextCh := ASource[I + 1] else NextCh := #0;
    case State of
      ssNormal:
        begin
          if Ch = '''' then
            State := ssString
          else if (Ch = '/') and (NextCh = '/') then
          begin
            State := ssLineComment;
            Inc(I);
          end
          else if Ch = '{' then
            State := ssBraceComment
          else if (Ch = '(') and (NextCh = '*') then
          begin
            State := ssParenComment;
            Inc(I);
          end
          else if IsIdentStart(Ch) then
          begin
            StartPos := I;
            while (I < Len) and IsIdentChar(ASource[I + 1]) do
              Inc(I);
            AddTok(Copy(ASource, StartPos, I - StartPos + 1), Line, True);
          end
          else if not (Ch in [' ', #9, #10, #13]) then
            AddTok(Ch, Line, False);
        end;
      ssLineComment:
        if Ch = #10 then State := ssNormal;
      ssBraceComment:
        if Ch = '}' then State := ssNormal;
      ssParenComment:
        if (Ch = '*') and (NextCh = ')') then
        begin
          State := ssNormal;
          Inc(I);
        end;
      ssString:
        if Ch = '''' then
        begin
          if NextCh = '''' then Inc(I)
          else State := ssNormal;
        end
        else if (Ch = #10) or (Ch = #13) then
          State := ssNormal;
    end;
    if Ch = #10 then Inc(Line);
    Inc(I);
  end;
  SetLength(ATokens, Count);
end;

procedure ParseTypeSpec(const ATokens: TTokenArray; var Idx: Integer;
  out ATypeName, AElementType: string; out AIsArray: Boolean);
begin
  ATypeName := '';
  AElementType := '';
  AIsArray := False;
  if Idx > High(ATokens) then Exit;

  if SameText(ATokens[Idx].Text, 'array') then
  begin
    AIsArray := True;
    Inc(Idx);
    if (Idx <= High(ATokens)) and (ATokens[Idx].Text = '[') then
    begin
      while (Idx <= High(ATokens)) and (ATokens[Idx].Text <> ']') do
        Inc(Idx);
      if (Idx <= High(ATokens)) and (ATokens[Idx].Text = ']') then
        Inc(Idx);
    end;
    if (Idx <= High(ATokens)) and SameText(ATokens[Idx].Text, 'of') then
      Inc(Idx);
    if (Idx <= High(ATokens)) and ATokens[Idx].IsIdent then
    begin
      AElementType := ATokens[Idx].Text;
      ATypeName := 'array of ' + AElementType;
      Inc(Idx);
    end;
  end
  else if ATokens[Idx].IsIdent then
  begin
    ATypeName := ATokens[Idx].Text;
    Inc(Idx);
  end;
end;

type
  TParsedVarList = array of TParsedVar;
  TParsedRecordList = array of TParsedRecord;
  TParsedTypeAliasList = array of TParsedTypeAlias;
  TParsedRoutineList = array of TParsedRoutine;
  TParsedConstList = array of TParsedConst;

procedure ParseDocumentSymbols(const ADocumentText: string;
  out AVars: TParsedVarList; out ARecords: TParsedRecordList;
  out AAliases: TParsedTypeAliasList; out ARoutines: TParsedRoutineList;
  out AConsts: TParsedConstList);
var
  Tokens: TTokenArray;
  I, J, Depth, ScopeStart, RoutineIdx: Integer;
  InRoutine, InRoutineBody, InTypeSection, InConstSection: Boolean;
  Names: array of string;
  TypeName, ElemType, RKind, RName, RSig: string;
  IsArr: Boolean;
  Rec: TParsedRecord;
  Alias: TParsedTypeAlias;

  procedure AddVar(const AName, AType, AElem: string; AIsArr, AIsLocal: Boolean;
    AScopeStart, AScopeEnd: Integer);
  var
    K: Integer;
  begin
    K := Length(AVars);
    SetLength(AVars, K + 1);
    AVars[K].Name := AName;
    AVars[K].TypeName := AType;
    AVars[K].ElementType := AElem;
    AVars[K].IsArray := AIsArr;
    AVars[K].IsLocal := AIsLocal;
    AVars[K].ScopeStartLine := AScopeStart;
    AVars[K].ScopeEndLine := AScopeEnd;
  end;

  procedure CloseRoutineScope(AEndLine: Integer);
  var
    K: Integer;
  begin
    for K := 0 to High(AVars) do
      if AVars[K].IsLocal and (AVars[K].ScopeEndLine = MaxInt) then
        AVars[K].ScopeEndLine := AEndLine;
    InRoutine := False;
    InRoutineBody := False;
    Depth := 0;
  end;

  procedure ParseVarDeclList(AIsLocal: Boolean; AScopeStart: Integer);
  var
    K, NCount: Integer;
  begin
    while (I <= High(Tokens)) do
    begin
      if SameText(Tokens[I].Text, 'begin') or
         SameText(Tokens[I].Text, 'procedure') or
         SameText(Tokens[I].Text, 'function') or
         SameText(Tokens[I].Text, 'type') or
         SameText(Tokens[I].Text, 'const') or
         SameText(Tokens[I].Text, 'end') then
        Break;
      if not Tokens[I].IsIdent then
      begin
        Inc(I);
        Continue;
      end;

      SetLength(Names, 0);
      NCount := 0;
      while (I <= High(Tokens)) and Tokens[I].IsIdent do
      begin
        SetLength(Names, NCount + 1);
        Names[NCount] := Tokens[I].Text;
        Inc(NCount);
        Inc(I);
        if (I <= High(Tokens)) and (Tokens[I].Text = ',') then
          Inc(I)
        else
          Break;
      end;

      if (I <= High(Tokens)) and (Tokens[I].Text = ':') then
      begin
        Inc(I);
        ParseTypeSpec(Tokens, I, TypeName, ElemType, IsArr);
        for K := 0 to High(Names) do
          AddVar(Names[K], TypeName, ElemType, IsArr, AIsLocal, AScopeStart, MaxInt);
      end;

      while (I <= High(Tokens)) and (Tokens[I].Text <> ';') and
            not SameText(Tokens[I].Text, 'begin') and
            not SameText(Tokens[I].Text, 'procedure') and
            not SameText(Tokens[I].Text, 'function') do
        Inc(I);
      if (I <= High(Tokens)) and (Tokens[I].Text = ';') then
        Inc(I);
    end;
  end;

  procedure ParseParamList(AScopeStart: Integer; out AParamSig: string);
  var
    K, NCount: Integer;
    SigPart, ModStr, NamesStr: string;
  begin
    AParamSig := '';
    if (I > High(Tokens)) or (Tokens[I].Text <> '(') then Exit;
    Inc(I);
    while (I <= High(Tokens)) and (Tokens[I].Text <> ')') do
    begin
      ModStr := '';
      if SameText(Tokens[I].Text, 'var') or
         SameText(Tokens[I].Text, 'const') or
         SameText(Tokens[I].Text, 'out') then
      begin
        ModStr := LowerCase(Tokens[I].Text) + ' ';
        Inc(I);
      end;

      SetLength(Names, 0);
      NCount := 0;
      NamesStr := '';
      while (I <= High(Tokens)) and Tokens[I].IsIdent do
      begin
        SetLength(Names, NCount + 1);
        Names[NCount] := Tokens[I].Text;
        if NamesStr <> '' then NamesStr := NamesStr + ', ';
        NamesStr := NamesStr + Tokens[I].Text;
        Inc(NCount);
        Inc(I);
        if (I <= High(Tokens)) and (Tokens[I].Text = ',') then
          Inc(I)
        else
          Break;
      end;

      if (I <= High(Tokens)) and (Tokens[I].Text = ':') then
      begin
        Inc(I);
        ParseTypeSpec(Tokens, I, TypeName, ElemType, IsArr);
        for K := 0 to High(Names) do
          AddVar(Names[K], TypeName, ElemType, IsArr, True, AScopeStart, MaxInt);
        SigPart := ModStr + NamesStr + ': ' + TypeName;
        if AParamSig <> '' then AParamSig := AParamSig + '; ';
        AParamSig := AParamSig + SigPart;
      end;

      while (I <= High(Tokens)) and (Tokens[I].Text <> ';') and
            (Tokens[I].Text <> ')') do
        Inc(I);
      if (I <= High(Tokens)) and (Tokens[I].Text = ';') then
        Inc(I);
    end;
    if (I <= High(Tokens)) and (Tokens[I].Text = ')') then
      Inc(I);
    if AParamSig <> '' then
      AParamSig := '(' + AParamSig + ')';
  end;

begin
  SetLength(AVars, 0);
  SetLength(ARecords, 0);
  SetLength(AAliases, 0);
  SetLength(ARoutines, 0);
  SetLength(AConsts, 0);
  TokenizeCode(ADocumentText, Tokens);

  InRoutine := False;
  InRoutineBody := False;
  InTypeSection := False;
  InConstSection := False;
  Depth := 0;
  ScopeStart := 1;

  I := 0;
  while I <= High(Tokens) do
  begin
    if InRoutineBody then
    begin
      if SameText(Tokens[I].Text, 'begin') or
         SameText(Tokens[I].Text, 'try') or
         SameText(Tokens[I].Text, 'case') then
        Inc(Depth)
      else if SameText(Tokens[I].Text, 'end') then
      begin
        Dec(Depth);
        if Depth <= 0 then
          CloseRoutineScope(Tokens[I].Line);
      end;
      Inc(I);
      Continue;
    end;

    if SameText(Tokens[I].Text, 'procedure') or
       SameText(Tokens[I].Text, 'function') then
    begin
      if InRoutine then
        CloseRoutineScope(Tokens[I].Line - 1);
      InRoutine := True;
      InRoutineBody := False;
      InTypeSection := False;
      InConstSection := False;
      ScopeStart := Tokens[I].Line;
      RKind := LowerCase(Tokens[I].Text);
      Inc(I);
      RName := '';
      if (I <= High(Tokens)) and Tokens[I].IsIdent then
      begin
        RName := Tokens[I].Text;
        Inc(I);
      end;
      ParseParamList(ScopeStart, RSig);
      RSig := RKind + ' ' + RName + RSig;
      if (RKind = 'function') and (I <= High(Tokens)) and (Tokens[I].Text = ':') then
      begin
        Inc(I);
        ParseTypeSpec(Tokens, I, TypeName, ElemType, IsArr);
        if TypeName <> '' then
          RSig := RSig + ': ' + TypeName;
      end;
      if RName <> '' then
      begin
        RoutineIdx := Length(ARoutines);
        SetLength(ARoutines, RoutineIdx + 1);
        ARoutines[RoutineIdx].Name := RName;
        ARoutines[RoutineIdx].Kind := RKind;
        ARoutines[RoutineIdx].Signature := RSig;
      end;
      Continue;
    end;

    if SameText(Tokens[I].Text, 'type') then
    begin
      InTypeSection := True;
      InConstSection := False;
      Inc(I);
      Continue;
    end;

    if SameText(Tokens[I].Text, 'const') then
    begin
      InConstSection := True;
      InTypeSection := False;
      Inc(I);
      Continue;
    end;

    if InConstSection then
    begin
      if SameText(Tokens[I].Text, 'var') or
         SameText(Tokens[I].Text, 'type') or
         SameText(Tokens[I].Text, 'begin') or
         SameText(Tokens[I].Text, 'procedure') or
         SameText(Tokens[I].Text, 'function') then
      begin
        InConstSection := False;
        Continue;
      end;
      if Tokens[I].IsIdent and (I + 1 <= High(Tokens)) and
         ((Tokens[I + 1].Text = '=') or (Tokens[I + 1].Text = ':')) then
      begin
        RName := Tokens[I].Text;
        TypeName := 'const';
        Inc(I);
        if (I <= High(Tokens)) and (Tokens[I].Text = ':') then
        begin
          Inc(I);
          ParseTypeSpec(Tokens, I, TypeName, ElemType, IsArr);
        end;
        J := Length(AConsts);
        SetLength(AConsts, J + 1);
        AConsts[J].Name := RName;
        AConsts[J].TypeName := TypeName;
        while (I <= High(Tokens)) and (Tokens[I].Text <> ';') and
              not SameText(Tokens[I].Text, 'var') and
              not SameText(Tokens[I].Text, 'begin') and
              not SameText(Tokens[I].Text, 'procedure') and
              not SameText(Tokens[I].Text, 'function') do
          Inc(I);
        if (I <= High(Tokens)) and (Tokens[I].Text = ';') then Inc(I);
        Continue;
      end;
    end;

    if InTypeSection then
    begin
      if SameText(Tokens[I].Text, 'var') or
         SameText(Tokens[I].Text, 'const') or
         SameText(Tokens[I].Text, 'begin') or
         SameText(Tokens[I].Text, 'procedure') or
         SameText(Tokens[I].Text, 'function') then
      begin
        InTypeSection := False;
        Continue;
      end;
      if Tokens[I].IsIdent and (I + 2 <= High(Tokens)) and
         (Tokens[I + 1].Text = '=') and SameText(Tokens[I + 2].Text, 'record') then
      begin
        Rec.Name := Tokens[I].Text;
        SetLength(Rec.Fields, 0);
        I := I + 3;
        while (I <= High(Tokens)) and not SameText(Tokens[I].Text, 'end') do
        begin
          SetLength(Names, 0);
          J := 0;
          while (I <= High(Tokens)) and Tokens[I].IsIdent do
          begin
            SetLength(Names, J + 1);
            Names[J] := Tokens[I].Text;
            Inc(J);
            Inc(I);
            if (I <= High(Tokens)) and (Tokens[I].Text = ',') then Inc(I) else Break;
          end;
          if (I <= High(Tokens)) and (Tokens[I].Text = ':') then
          begin
            Inc(I);
            ParseTypeSpec(Tokens, I, TypeName, ElemType, IsArr);
            for J := 0 to High(Names) do
            begin
              SetLength(Rec.Fields, Length(Rec.Fields) + 1);
              Rec.Fields[High(Rec.Fields)].Name := Names[J];
              Rec.Fields[High(Rec.Fields)].TypeName := TypeName;
            end;
          end;
          while (I <= High(Tokens)) and (Tokens[I].Text <> ';') and
                not SameText(Tokens[I].Text, 'end') do
            Inc(I);
          if (I <= High(Tokens)) and (Tokens[I].Text = ';') then Inc(I);
        end;
        SetLength(ARecords, Length(ARecords) + 1);
        ARecords[High(ARecords)] := Rec;
        if (I <= High(Tokens)) and SameText(Tokens[I].Text, 'end') then Inc(I);
        Continue;
      end
      else if Tokens[I].IsIdent and (I + 2 <= High(Tokens)) and
              (Tokens[I + 1].Text = '=') then
      begin
        Alias.Name := Tokens[I].Text;
        I := I + 2;
        ParseTypeSpec(Tokens, I, TypeName, ElemType, IsArr);
        Alias.IsArray := IsArr;
        Alias.ElementType := ElemType;
        if IsArr and (ElemType <> '') then
        begin
          J := Length(AAliases);
          SetLength(AAliases, J + 1);
          AAliases[J] := Alias;
        end;
        while (I <= High(Tokens)) and (Tokens[I].Text <> ';') and
              not SameText(Tokens[I].Text, 'var') and
              not SameText(Tokens[I].Text, 'begin') do
          Inc(I);
        if (I <= High(Tokens)) and (Tokens[I].Text = ';') then Inc(I);
        Continue;
      end;
    end;

    if SameText(Tokens[I].Text, 'var') then
    begin
      InTypeSection := False;
      InConstSection := False;
      Inc(I);
      ParseVarDeclList(InRoutine, ScopeStart);
      Continue;
    end;

    if SameText(Tokens[I].Text, 'begin') then
    begin
      InTypeSection := False;
      InConstSection := False;
      if InRoutine then
      begin
        InRoutineBody := True;
        Depth := 1;
      end;
      Inc(I);
      Continue;
    end;

    Inc(I);
  end;
end;

function FormatDoc(const ASignature, AHelp: string): string;
begin
  Result := ASignature;
  if AHelp <> '' then
  begin
    if Result <> '' then
      Result := Result + LineEnding + LineEnding + AHelp
    else
      Result := AHelp;
  end;
end;

function NormalizeSnippetText(const AText: string): string;
begin
  Result := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
  if LineEnding <> #10 then
    Result := StringReplace(Result, #10, LineEnding, [rfReplaceAll]);
end;

function MakeCompletionItem(AKind: TMNoteCompletionKind;
  const AInsertText, ASignature, AOrigin, ADoc: string;
  APriority: Integer): TMNoteCompletionItem;
begin
  Result := TMNoteCompletionItem.Create(AInsertText, AKind, AOrigin, APriority);
  Result.InsertText := AInsertText;
  Result.Signature := ASignature;
  Result.Documentation := ADoc;
end;

constructor TMNoteMultiArmCompletionProvider.Create(
  ASpec: TMNoteMultiArmLanguageSpec);
begin
  inherited Create;
  FSpec := ASpec;
end;

function TMNoteMultiArmCompletionProvider.ActiveSpec: TMNoteMultiArmLanguageSpec;
begin
  if FSpec <> nil then
    Result := FSpec
  else
    Result := MNoteMultiArmLanguage;
end;

function TMNoteMultiArmCompletionProvider.Supports(
  AContext: TMNoteCompletionContext): Boolean;
begin
  Result := (AContext <> nil) and SameText(AContext.LanguageID, 'multiarm');
end;

procedure TMNoteMultiArmCompletionProvider.Collect(
  AContext: TMNoteCompletionContext; AItems: TMNoteCompletionItems);
var
  Spec: TMNoteMultiArmLanguageSpec;
  Vars: TParsedVarList;
  Records: TParsedRecordList;
  Aliases: TParsedTypeAliasList;
  Routines: TParsedRoutineList;
  Consts: TParsedConstList;
  Qualifier, MemberPrefix, Prefix, TargetType, BeforeCursor: string;
  IsIndexed: Boolean;
  Obj: TMNoteMultiArmObject;
  Typ: TMNoteMultiArmType;
  Member: TMNoteMultiArmMember;
  Snip: TMNoteMultiArmSnippet;
  Item: TMNoteCompletionItem;
  I, J, BestIdx, CursorLine: Integer;
  Kind: TMNoteCompletionKind;
begin
  if not Supports(AContext) then Exit;
  if AItems = nil then Exit;

  if IsInsideCommentOrString(AContext.DocumentText, AContext.TextBeforeCursor,
       AContext.CursorLine, AContext.CursorColumn) then
  begin
    { Dentro de aspas simples ('...'), oferece câmeras, áreas e objetos vindos do canal }
    I := 1;
    J := 0;
    BeforeCursor := AContext.TextBeforeCursor;
    BestIdx := 0;
    while I <= Length(BeforeCursor) do
    begin
      if BeforeCursor[I] = '''' then
      begin
        if (I < Length(BeforeCursor)) and (BeforeCursor[I + 1] = '''') then
          Inc(I)
        else
        begin
          Inc(J);
          BestIdx := I;
        end;
      end;
      Inc(I);
    end;
    if (J mod 2 = 1) and (BestIdx > 0) then
    begin
      Spec := ActiveSpec;
      Prefix := Copy(BeforeCursor, BestIdx + 1, Length(BeforeCursor) - BestIdx);
      for I := 0 to Spec.CameraNames.Count - 1 do
        if StartsWithCI(Spec.CameraNames[I], Prefix) then
        begin
          if Assigned(MNoteMultiArmCompletionTr) then
            TargetType := MNoteMultiArmCompletionTr('multiarm_comp_camera')
          else
            TargetType := 'Câmera';
          AItems.Add(MakeCompletionItem(ckText, Spec.CameraNames[I],
            TargetType, 'multiarm-names', TargetType + ': ' + Spec.CameraNames[I], 96));
        end;
      for I := 0 to Spec.AreaNames.Count - 1 do
        if StartsWithCI(Spec.AreaNames[I], Prefix) then
        begin
          if Assigned(MNoteMultiArmCompletionTr) then
            TargetType := MNoteMultiArmCompletionTr('multiarm_comp_area')
          else
            TargetType := 'Área';
          AItems.Add(MakeCompletionItem(ckText, Spec.AreaNames[I],
            TargetType, 'multiarm-names', TargetType + ': ' + Spec.AreaNames[I], 95));
        end;
      for I := 0 to Spec.ObjectNames.Count - 1 do
        if StartsWithCI(Spec.ObjectNames[I], Prefix) then
        begin
          if Assigned(MNoteMultiArmCompletionTr) then
            TargetType := MNoteMultiArmCompletionTr('multiarm_comp_object')
          else
            TargetType := 'Objeto';
          AItems.Add(MakeCompletionItem(ckText, Spec.ObjectNames[I],
            TargetType, 'multiarm-names', TargetType + ': ' + Spec.ObjectNames[I], 94));
        end;
    end;
    Exit;
  end;

  Spec := ActiveSpec;
  BeforeCursor := AContext.TextBeforeCursor;
  CursorLine := AContext.CursorLine;
  if CursorLine <= 0 then CursorLine := MaxInt - 1;

  ParseDocumentSymbols(AContext.DocumentText, Vars, Records, Aliases, Routines, Consts);

  if ExtractQualifierBeforeDot(BeforeCursor, Qualifier, MemberPrefix, IsIndexed) then
  begin
    if (not IsIndexed) and Spec.FindObject(Qualifier, Obj) then
    begin
      for I := 0 to High(Obj.Members) do
      begin
        Member := Obj.Members[I];
        if not StartsWithCI(Member.Name, MemberPrefix) then Continue;
        if SameText(Member.Kind, 'function') then Kind := ckFunction else Kind := ckProcedure;
        Item := MakeCompletionItem(Kind, Member.Name, Member.Signature,
          'multiarm', FormatDoc(Member.Signature, Member.Help), 95);
        AItems.Add(Item);
      end;
      Exit;
    end;

    BestIdx := -1;
    for I := 0 to High(Vars) do
    begin
      if SameText(Vars[I].Name, Qualifier) then
      begin
        if Vars[I].IsLocal then
        begin
          if (CursorLine >= Vars[I].ScopeStartLine) and
             (CursorLine <= Vars[I].ScopeEndLine) then
          begin
            BestIdx := I;
            Break;
          end;
        end
        else if BestIdx < 0 then
          BestIdx := I;
      end;
    end;

    if BestIdx >= 0 then
    begin
      if IsIndexed then
      begin
        if Vars[BestIdx].IsArray then
          TargetType := Vars[BestIdx].ElementType
        else if Spec.FindType(Vars[BestIdx].TypeName, Typ) and
                SameText(Typ.Kind, 'array') and (Typ.ElementType <> '') then
          TargetType := Typ.ElementType
        else
        begin
          TargetType := '';
          for I := 0 to High(Aliases) do
            if SameText(Aliases[I].Name, Vars[BestIdx].TypeName) and
               Aliases[I].IsArray then
            begin
              TargetType := Aliases[I].ElementType;
              Break;
            end;
        end;
      end
      else
        TargetType := Vars[BestIdx].TypeName;

      if TargetType <> '' then
      begin
        if Spec.FindType(TargetType, Typ) then
        begin
          for I := 0 to High(Typ.Fields) do
          begin
            Member := Typ.Fields[I];
            if not StartsWithCI(Member.Name, MemberPrefix) then Continue;
            Item := MakeCompletionItem(ckField, Member.Name, Member.Signature,
              'multiarm', FormatDoc(Member.Signature, Member.Help), 92);
            AItems.Add(Item);
          end;
        end;

        for I := 0 to High(Records) do
        begin
          if SameText(Records[I].Name, TargetType) then
          begin
            for J := 0 to High(Records[I].Fields) do
            begin
              if not StartsWithCI(Records[I].Fields[J].Name, MemberPrefix) then Continue;
              Item := MakeCompletionItem(ckField, Records[I].Fields[J].Name,
                Records[I].Fields[J].Name + ': ' + Records[I].Fields[J].TypeName,
                'multiarm-doc',
                Records[I].Fields[J].Name + ': ' + Records[I].Fields[J].TypeName, 90);
              AItems.Add(Item);
            end;
          end;
        end;
      end;
    end;
    Exit;
  end;

  Prefix := ExtractTrailingIdent(BeforeCursor);
  if Prefix = '' then Prefix := Trim(AContext.Query);

  for I := 0 to Spec.ObjectCount - 1 do
  begin
    Obj := Spec.ObjectAt(I);
    if not StartsWithCI(Obj.Name, Prefix) then Continue;
    Item := MakeCompletionItem(ckClass, Obj.Name, Obj.Name + ' (' + Obj.TypeName + ')',
      'multiarm', FormatDoc(Obj.Name + ': ' + Obj.TypeName, Obj.Help), 95);
    AItems.Add(Item);
  end;

  for I := 0 to Spec.FunctionCount - 1 do
  begin
    Member := Spec.FunctionAt(I);
    if not StartsWithCI(Member.Name, Prefix) then Continue;
    if SameText(Member.Kind, 'procedure') then Kind := ckProcedure else Kind := ckFunction;
    Item := MakeCompletionItem(Kind, Member.Name, Member.Signature,
      'multiarm', FormatDoc(Member.Signature, Member.Help), 90);
    AItems.Add(Item);
  end;

  for I := 0 to Spec.TypeCount - 1 do
  begin
    Typ := Spec.TypeAt(I);
    if not StartsWithCI(Typ.Name, Prefix) then Continue;
    if SameText(Typ.Kind, 'record') then Kind := ckRecord else Kind := ckClass;
    Item := MakeCompletionItem(Kind, Typ.Name, Typ.Name,
      'multiarm', FormatDoc(Typ.Name, Typ.Help), 80);
    AItems.Add(Item);
  end;

  for I := 0 to Spec.SnippetCount - 1 do
  begin
    Snip := Spec.SnippetAt(I);
    if not StartsWithCI(Snip.Name, Prefix) then Continue;
    Item := MakeCompletionItem(ckSnippet, NormalizeSnippetText(Snip.Text),
      Snip.Name + ' (snippet)', 'multiarm-snippet', Snip.Help, 85);
    Item.Text := Snip.Name;
    AItems.Add(Item);
  end;

  for I := 0 to Spec.KeywordCount - 1 do
  begin
    if not StartsWithCI(Spec.KeywordAt(I), Prefix) then Continue;
    Item := MakeCompletionItem(ckKeyword, Spec.KeywordAt(I), Spec.KeywordAt(I),
      'multiarm', '', 70);
    AItems.Add(Item);
  end;

  for I := 0 to High(Vars) do
  begin
    if Vars[I].IsLocal and
       ((CursorLine < Vars[I].ScopeStartLine) or (CursorLine > Vars[I].ScopeEndLine)) then
      Continue;
    if not StartsWithCI(Vars[I].Name, Prefix) then Continue;
    Item := MakeCompletionItem(ckVariable, Vars[I].Name,
      Vars[I].Name + ': ' + Vars[I].TypeName, 'multiarm-doc',
      Vars[I].Name + ': ' + Vars[I].TypeName, 88);
    AItems.Add(Item);
  end;

  for I := 0 to High(Routines) do
  begin
    if not StartsWithCI(Routines[I].Name, Prefix) then Continue;
    if Routines[I].Kind = 'function' then Kind := ckFunction else Kind := ckProcedure;
    Item := MakeCompletionItem(Kind, Routines[I].Name, Routines[I].Signature,
      'multiarm-doc', Routines[I].Signature, 89);
    AItems.Add(Item);
  end;

  for I := 0 to High(Consts) do
  begin
    if not StartsWithCI(Consts[I].Name, Prefix) then Continue;
    Item := MakeCompletionItem(ckConstant, Consts[I].Name,
      Consts[I].Name + ': ' + Consts[I].TypeName, 'multiarm-doc',
      'const ' + Consts[I].Name + ': ' + Consts[I].TypeName, 87);
    AItems.Add(Item);
  end;
end;

function TMNoteMultiArmCompletionProvider.ResolveDocumentation(
  AItem: TMNoteCompletionItem): string;
begin
  if AItem <> nil then
    Result := AItem.Documentation
  else
    Result := '';
end;

end.
