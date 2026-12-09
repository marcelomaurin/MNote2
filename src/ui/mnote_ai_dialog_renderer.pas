unit mnote_ai_dialog_renderer;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, StrUtils, fpjson, jsonparser, mnote_ai_trace;

function UnwrapAIConversationalJSON(const ARaw: string): string;
{ AThinkingHTML: bloco já montado por RenderAIThinkingBlock (linha de
  raciocínio da IA), exibido entre a pergunta e a resposta; vazio = sem bloco. }
function RenderAIDialogHTML(const AQuestion, AResponse: string;
  ASuccess: Boolean; ADarkMode: Boolean = False;
  const AThinkingHTML: string = ''): string;
{ Tela "pensando": pergunta enviada + cronômetro + etapas da IA. }
function RenderAIThinkingHTML(const AQuestion: string; AElapsedMS: QWord;
  ASteps: TStrings; ADarkMode: Boolean = False;
  const ALiveText: string = ''): string;
{ Bloco da linha de raciocínio. ASteps: "mm:ss<TAB>texto" por etapa (a
  última é a atual enquanto ARunning). }
function RenderAIThinkingBlock(AElapsedMS: QWord; ASteps: TStrings;
  ARunning, ADarkMode: Boolean; const ALiveText: string = ''): string;
{ Últimos caracteres do texto ao vivo, cortados num limite de linha. }
function AILiveTail(const AText: string; AMaxChars: Integer = 600): string;
{ Tempo legível: "8 s", "1 min 05 s". }
function FormatAIElapsed(AElapsedMS: QWord): string;
{ Converte uma entrada do log da IA numa etapa legível para o usuário;
  False quando a entrada é detalhe interno que não vale mostrar. }
function AIThinkingStepText(const AEntry: TMNoteAITraceEntry;
  out AText: string): Boolean;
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

function FormatAIElapsed(AElapsedMS: QWord): string;
var
  Secs: QWord;
begin
  Secs := AElapsedMS div 1000;
  if Secs < 60 then
    Result := Format('%d s', [Secs])
  else
    Result := Format('%d min %.2d s', [Secs div 60, Secs mod 60]);
end;

function AIThinkingStepText(const AEntry: TMNoteAITraceEntry;
  out AText: string): Boolean;
var
  Ev, Summary, Name, Rest: string;
  P: Integer;
begin
  Result := False;
  AText := '';
  Ev := AEntry.Event;
  Summary := AITraceShort(AEntry.Summary, 140);
  if AEntry.Level = atlError then
    AText := 'Erro: ' + Ev + IfThen(Summary <> '', ' — ' + Summary, '')
  else if Ev = 'Rota escolhida' then
    AText := 'Analisando o pedido: ' + Summary
  else if Ev = 'Conversa simples sem ferramentas' then
    AText := 'Mensagem simples: respondendo direto, sem ferramentas'
  else if Ev = 'Pergunta atendida pela IA principal' then
    AText := 'IA principal escolhida (' + Summary + ')'
  else if Pos('Chamada ao perfil ', Ev) = 1 then
  begin
    Name := Copy(Ev, Length('Chamada ao perfil ') + 1, MaxInt);
    P := Pos(' • ', Summary);
    Rest := Summary;
    if P > 0 then Rest := Copy(Summary, 1, P - 1);
    if Pos('arbitration', Rest) = 1 then
      AText := 'Consultando o Árbitro sobre uma ação repetida...'
    else if Pos('after_tool', Rest) > 0 then
      AText := 'Pensando com base nos resultados obtidos (' + Name + ')...'
    else
      AText := 'Pensando (' + Name + ')...';
  end
  else if Pos('Resposta do perfil ', Ev) = 1 then
  begin
    { "answer • 16344 ms • 41 caracteres • texto" }
    AText := 'IA respondeu';
    P := Pos(' ms', Summary);
    if P > 0 then
    begin
      Rest := Copy(Summary, 1, P - 1);
      P := LastDelimiter(' ', Rest);
      Rest := Copy(Rest, P + 1, MaxInt);
      if StrToInt64Def(Rest, -1) >= 0 then
        AText := AText + ' em ' + FormatAIElapsed(StrToInt64(Rest));
    end;
  end
  else if Ev = 'IA solicitou ferramenta' then
  begin
    P := Pos(': ', Summary);
    if P > 0 then
      AText := 'Decidiu usar a ferramenta ' + Copy(Summary, P + 2, MaxInt)
    else
      AText := 'Decidiu usar uma ferramenta: ' + Summary;
  end
  else if Pos('Ferramenta executada: ', Ev) = 1 then
    AText := 'Concluído: ' + Copy(Ev, Length('Ferramenta executada: ') + 1, MaxInt)
  else if Pos('Ferramenta falhou: ', Ev) = 1 then
    AText := 'Falhou: ' + Copy(Ev, Length('Ferramenta falhou: ') + 1, MaxInt) +
      IfThen(Summary <> '', ' — ' + Summary, '')
  else if Ev = 'Continuação com evidências' then
    AText := 'Analisando os resultados (' + Summary + ')'
  else if Ev = 'Veredito do Árbitro' then
    AText := 'Árbitro decidiu: ' + Summary
  else if Ev = 'Confirmação do usuário' then
    AText := 'Sua confirmação: ' + Summary
  else if Ev = 'Prévia da alteração' then
    AText := 'Prévia da alteração: ' + Summary
  else if (AEntry.Level = atlWarning) or (AEntry.Level = atlDecision) then
    AText := Ev + IfThen(Summary <> '', ': ' + Summary, '');
  Result := AText <> '';
end;

function AILiveTail(const AText: string; AMaxChars: Integer): string;
var
  Start, P: Integer;
begin
  Result := Trim(AText);
  if Length(Result) <= AMaxChars then Exit;
  Start := Length(Result) - AMaxChars + 1;
  { Não começa no meio de um caractere UTF-8 (bytes 10xxxxxx). }
  while (Start <= Length(Result)) and ((Ord(Result[Start]) and $C0) = $80) do
    Inc(Start);
  Result := Copy(Result, Start, MaxInt);
  P := Pos(#10, Result);
  if (P > 0) and (P < 120) then Delete(Result, 1, P);
  Result := '... ' + Result;
end;

function RenderAIThinkingBlock(AElapsedMS: QWord; ASteps: TStrings;
  ARunning, ADarkMode: Boolean; const ALiveText: string): string;
const
  MaxShown = 30;
var
  CardBg, Accent, Muted, Line, StepTime, StepText, Mark: string;
  I, First, P: Integer;
begin
  if ADarkMode then
  begin
    CardBg := '#1f2937';
    Accent := '#a78bfa';
    Muted := '#9ca3af';
  end
  else
  begin
    CardBg := '#f5f3ff';
    Accent := '#7c3aed';
    Muted := '#6b7280';
  end;
  Result := '<table width="100%" cellpadding="8" cellspacing="0" bgcolor="' +
    CardBg + '"><tr><td><font size="2" color="' + Accent + '"><b>';
  if ARunning then
    Result := Result + 'Pensando... ' + FormatAIElapsed(AElapsedMS)
  else
    Result := Result + 'Pensou por ' + FormatAIElapsed(AElapsedMS);
  Result := Result + '</b></font><br>';
  if (ASteps <> nil) and (ASteps.Count > 0) then
  begin
    First := 0;
    if ASteps.Count > MaxShown then
    begin
      First := ASteps.Count - MaxShown;
      Result := Result + '<font size="1" color="' + Muted + '">... ' +
        IntToStr(First) + ' etapa(s) anterior(es)</font><br>';
    end;
    Result := Result + '<font size="2">';
    for I := First to ASteps.Count - 1 do
    begin
      Line := ASteps[I];
      P := Pos(#9, Line);
      if P > 0 then
      begin
        StepTime := Copy(Line, 1, P - 1);
        StepText := Copy(Line, P + 1, MaxInt);
      end
      else
      begin
        StepTime := '';
        StepText := Line;
      end;
      if ARunning and (I = ASteps.Count - 1) then
        Mark := '<font color="' + Accent + '">&#9654;</font> <b>' +
          EscapeHTML(StepText) + '</b>'
      else
        Mark := '<font color="' + Muted + '">&#10003;</font> ' + EscapeHTML(StepText);
      Result := Result + '<font size="1" color="' + Muted + '">' +
        EscapeHTML(StepTime) + '</font>&nbsp;&nbsp;' + Mark + '<br>';
    end;
    Result := Result + '</font>';
  end;
  if ARunning and (Trim(ALiveText) <> '') then
    Result := Result + '<br><font size="1" color="' + Muted +
      '"><i>IA escrevendo:</i></font><br><font face="Consolas, monospace" size="1" color="' +
      Muted + '">' + StringReplace(StringReplace(EscapeHTML(AILiveTail(ALiveText)), #13, '', [rfReplaceAll]), #10, '<br>',
      [rfReplaceAll]) + '</font>';
  Result := Result + '</td></tr></table><br>';
end;

function RenderAIThinkingHTML(const AQuestion: string; AElapsedMS: QWord;
  ASteps: TStrings; ADarkMode: Boolean; const ALiveText: string): string;
var
  BgPage, FgText, QBg, QBorder: string;
begin
  if ADarkMode then
  begin
    BgPage := '#111827';
    FgText := '#e5e7eb';
    QBg := '#1e3a5f';
    QBorder := '#3b82f6';
  end
  else
  begin
    BgPage := '#f8fafc';
    FgText := '#1e293b';
    QBg := '#e0f2fe';
    QBorder := '#0284c7';
  end;
  Result :=
    '<html><head><meta charset="utf-8"></head>' +
    '<body bgcolor="' + BgPage + '" text="' + FgText + '" leftmargin="8" topmargin="8">' +
    '<font face="Segoe UI, Arial, sans-serif" size="3">';
  if Trim(AQuestion) <> '' then
    Result := Result +
      '<table width="100%" cellpadding="8" cellspacing="0" bgcolor="' + QBg + '">' +
      '<tr><td><font size="2" color="' + QBorder + '"><b>Pergunta</b></font><br>' +
      EscapeHTML(AQuestion) + '</td></tr></table><br>';
  Result := Result + RenderAIThinkingBlock(AElapsedMS, ASteps, True, ADarkMode, ALiveText) +
    '</font></body></html>';
end;

function RenderAIDialogHTML(const AQuestion, AResponse: string;
  ASuccess: Boolean; ADarkMode: Boolean; const AThinkingHTML: string): string;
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

  Result := Result + AThinkingHTML +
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
