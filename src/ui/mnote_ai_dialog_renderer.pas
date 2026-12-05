unit mnote_ai_dialog_renderer;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, StrUtils, fpjson, jsonparser;

function UnwrapAIConversationalJSON(const ARaw: string): string;
function RenderAIDialogHTML(const AQuestion, AResponse: string;
  ASuccess: Boolean; ADarkMode: Boolean = False): string;
function RenderAIStatusHTML(const ATitle, AMessage: string;
  ADarkMode: Boolean = False): string;

implementation

function EscapeHTML(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

function StripSingleJsonFence(const S: string): string;
var
  Trimmed, AfterFence: string;
  LastFence: Integer;
begin
  Trimmed := Trim(S);
  Result := Trimmed;
  if Pos('```', Trimmed) <> 1 then Exit;

  AfterFence := Copy(Trimmed, 4, MaxInt);
  if (Length(AfterFence) >= 4) and
     SameText(Copy(AfterFence, 1, 4), 'json') and
     ((Length(AfterFence) = 4) or (AfterFence[5] in [' ', #9, #10, #13, '{', '['])) then
    AfterFence := Copy(AfterFence, 5, MaxInt);

  LastFence := RPos('```', AfterFence);
  if LastFence <= 0 then Exit;
  if Trim(Copy(AfterFence, LastFence + 3, MaxInt)) <> '' then Exit;

  Result := Trim(Copy(AfterFence, 1, LastFence - 1));
end;

function UnwrapAIConversationalJSON(const ARaw: string): string;
var
  Candidate, Key: string;
  Data: TJSONData;
  Obj: TJSONObject;
  Val: TJSONData;
const
  KEYS: array[0..5] of string = (
    'message', 'response', 'answer', 'text', 'content', 'reply'
  );
var
  I: Integer;
begin
  Result := ARaw;
  Candidate := StripSingleJsonFence(ARaw);
  if (Candidate = '') or (Candidate[1] <> '{') then Exit;

  Data := nil;
  try
    Data := GetJSON(Candidate);
    if (Data <> nil) and (Data.JSONType = jtObject) then
    begin
      Obj := TJSONObject(Data);
      for I := Low(KEYS) to High(KEYS) do
      begin
        Key := KEYS[I];
        Val := Obj.Find(Key);
        if (Val <> nil) and (Val.JSONType = jtString) and
           (Trim(Val.AsString) <> '') then
        begin
          Result := Val.AsString;
          Exit;
        end;
      end;
    end;
  except
    Result := ARaw;
  end;
  if Data <> nil then Data.Free;
end;

function FormatInlineMarkdown(const ALine: string): string;
var
  S, OutStr, Token: string;
  I, N, NextTick, NextBold: Integer;
begin
  S := ALine;
  OutStr := '';
  I := 1;
  N := Length(S);
  while I <= N do
  begin
    if S[I] = '`' then
    begin
      NextTick := PosEx('`', S, I + 1);
      if NextTick > 0 then
      begin
        Token := Copy(S, I + 1, NextTick - I - 1);
        OutStr := OutStr + '<font face="Consolas, monospace" color="#1e40af"><code>' +
          EscapeHTML(Token) + '</code></font>';
        I := NextTick + 1;
        Continue;
      end;
    end;

    if (I < N) and (S[I] = '*') and (S[I + 1] = '*') then
    begin
      NextBold := PosEx('**', S, I + 2);
      if NextBold > 0 then
      begin
        Token := Copy(S, I + 2, NextBold - I - 2);
        OutStr := OutStr + '<b>' + EscapeHTML(Token) + '</b>';
        I := NextBold + 2;
        Continue;
      end;
    end;

    OutStr := OutStr + EscapeHTML(S[I]);
    Inc(I);
  end;
  Result := OutStr;
end;

function MarkdownToHTMLBody(const AText: string; ADarkMode: Boolean): string;
var
  Lines: TStringList;
  I: Integer;
  Line, Trimmed, CodeBg, CodeFg: string;
  InCode, InList: Boolean;
begin
  Result := '';
  if ADarkMode then
  begin
    CodeBg := '#0f172a';
    CodeFg := '#e2e8f0';
  end
  else
  begin
    CodeBg := '#f1f5f9';
    CodeFg := '#0f172a';
  end;

  Lines := TStringList.Create;
  try
    Lines.Text := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
    InCode := False;
    InList := False;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Trimmed := Trim(Line);

      if Pos('```', Trimmed) = 1 then
      begin
        if InList then
        begin
          Result := Result + '</ul>';
          InList := False;
        end;
        if not InCode then
        begin
          InCode := True;
          Result := Result + '<table width="100%" cellpadding="8" cellspacing="0" bgcolor="' +
            CodeBg + '"><tr><td><font face="Consolas, monospace" size="2" color="' +
            CodeFg + '"><pre>';
        end
        else
        begin
          InCode := False;
          Result := Result + '</pre></font></td></tr></table><br>';
        end;
        Continue;
      end;

      if InCode then
      begin
        Result := Result + EscapeHTML(Line) + #10;
        Continue;
      end;

      if (Pos('- ', Trimmed) = 1) or (Pos('* ', Trimmed) = 1) then
      begin
        if not InList then
        begin
          Result := Result + '<ul>';
          InList := True;
        end;
        Result := Result + '<li>' + FormatInlineMarkdown(Copy(Trimmed, 3, MaxInt)) + '</li>';
        Continue;
      end
      else if InList then
      begin
        Result := Result + '</ul>';
        InList := False;
      end;

      if Pos('### ', Trimmed) = 1 then
        Result := Result + '<h4>' + FormatInlineMarkdown(Copy(Trimmed, 5, MaxInt)) + '</h4>'
      else if Pos('## ', Trimmed) = 1 then
        Result := Result + '<h3>' + FormatInlineMarkdown(Copy(Trimmed, 4, MaxInt)) + '</h3>'
      else if Pos('# ', Trimmed) = 1 then
        Result := Result + '<h3>' + FormatInlineMarkdown(Copy(Trimmed, 3, MaxInt)) + '</h3>'
      else if Trimmed = '' then
        Result := Result + '<br>'
      else
        Result := Result + FormatInlineMarkdown(Line) + '<br>';
    end;

    if InList then Result := Result + '</ul>';
    if InCode then Result := Result + '</pre></font></td></tr></table>';
  finally
    Lines.Free;
  end;
end;

function RenderAIDialogHTML(const AQuestion, AResponse: string;
  ASuccess: Boolean; ADarkMode: Boolean): string;
var
  BgPage, FgText, QBg, QBorder, RBg, RAccent: string;
begin
  if ADarkMode then
  begin
    BgPage := '#111827';
    FgText := '#e5e7eb';
    QBg := '#1e3a5f';
    QBorder := '#3b82f6';
    RBg := '#1f2937';
    if ASuccess then RAccent := '#10b981' else RAccent := '#ef4444';
  end
  else
  begin
    BgPage := '#f8fafc';
    FgText := '#1e293b';
    QBg := '#e0f2fe';
    QBorder := '#0284c7';
    RBg := '#ffffff';
    if ASuccess then RAccent := '#059669' else RAccent := '#dc2626';
  end;

  Result :=
    '<html><head><meta charset="utf-8"></head>' +
    '<body bgcolor="' + BgPage + '" text="' + FgText + '" leftmargin="8" topmargin="8">' +
    '<font face="Segoe UI, Arial, sans-serif" size="3">';

  if Trim(AQuestion) <> '' then
  begin
    Result := Result +
      '<table width="100%" cellpadding="8" cellspacing="0" bgcolor="' + QBg + '">' +
      '<tr><td>' +
      '<font size="2" color="' + QBorder + '"><b>Pergunta</b></font><br>' +
      EscapeHTML(AQuestion) +
      '</td></tr></table><br>';
  end;

  Result := Result +
    '<table width="100%" cellpadding="10" cellspacing="0" bgcolor="' + RBg + '">' +
    '<tr><td>' +
    '<font size="2" color="' + RAccent + '"><b>Resposta IA</b></font><br><br>' +
    MarkdownToHTMLBody(AResponse, ADarkMode) +
    '</td></tr></table>' +
    '</font></body></html>';
end;

function RenderAIStatusHTML(const ATitle, AMessage: string;
  ADarkMode: Boolean): string;
var
  BgPage, FgText, CardBg, Accent: string;
begin
  if ADarkMode then
  begin
    BgPage := '#111827';
    FgText := '#e5e7eb';
    CardBg := '#1f2937';
    Accent := '#60a5fa';
  end
  else
  begin
    BgPage := '#f8fafc';
    FgText := '#1e293b';
    CardBg := '#ffffff';
    Accent := '#2563eb';
  end;

  Result :=
    '<html><head><meta charset="utf-8"></head>' +
    '<body bgcolor="' + BgPage + '" text="' + FgText + '" leftmargin="8" topmargin="8">' +
    '<font face="Segoe UI, Arial, sans-serif" size="3">' +
    '<table width="100%" cellpadding="10" cellspacing="0" bgcolor="' + CardBg + '">' +
    '<tr><td>' +
    '<font size="2" color="' + Accent + '"><b>' + EscapeHTML(ATitle) + '</b></font><br><br>' +
    EscapeHTML(AMessage) +
    '</td></tr></table>' +
    '</font></body></html>';
end;

end.
