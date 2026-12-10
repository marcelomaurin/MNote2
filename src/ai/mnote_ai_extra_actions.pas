unit mnote_ai_extra_actions;

{ Ações e utilidades complementares do agente de IA do MNote2:
  - limpeza do bloco <think> de modelos de raciocínio (Qwen3, DeepSeek-R1);
  - localização de arquivos e estrutura de pastas do projeto (o MNote2 informa
    os caminhos, a IA não precisa perguntar ao usuário);
  - executar o programa e os testes do projeto;
  - Git (status, commit, branch);
  - memória do projeto (MNOTE.md);
  - busca na web (somente domínios liberados);
  - busca semântica no projeto (embeddings do servidor local, com BM25 como
    reserva);
  - diff unificado para a prévia de alterações.

  Tudo aqui roda na thread do agente; nada toca a interface. }

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, mnote_process_service;

{ ---- Texto do modelo ---- }

{ Remove blocos <think>...</think> (e um </think> órfão do início). }
function MNoteAIStripThinking(const AText: string): string;
function MNoteAIIsReasoningModel(const AModelName: string): Boolean;

{ ---- Arquivos e pastas do projeto ---- }

{ Procura arquivos cujo nome (ou final do caminho relativo) coincide com
  AName. AMatches recebe caminhos absolutos. }
procedure MNoteAIFindProjectFiles(const ARoot, AName: string;
  AMatches: TStrings; AMaxResults: Integer = 20);
{ Se AValue não existir na raiz, tenta achar um único arquivo do projeto com
  o mesmo nome; devolve o caminho relativo encontrado ou ''. }
function MNoteAIResolveExistingRelative(const ARoot, AValue: string): string;
{ Árvore de pastas/arquivos do projeto (caminhos relativos). }
function MNoteAIProjectTree(const ARoot: string; AMaxFiles: Integer = 200): string;
{ Responde perguntas do tipo "em qual pasta está X.py?" com os dados do
  projeto. Devolve True quando conseguiu responder. }
function MNoteAIAutoAnswerFromProject(const ARoot, AQuestion: string;
  out AAnswer: string): Boolean;

{ ---- Executar programa e testes ---- }

function MNoteAIRunProject(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIRunTests(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
{ True quando o Python do sistema consegue importar o módulo. }
function MNotePythonHasModule(AProcess: TMNoteProcessService;
  const ARoot, AModule: string): Boolean;
{ Comando que roda os testes Python (estilo pytest e unittest) com o executor
  embutido do MNote2, usado quando o pytest não está instalado. ATargets =
  arquivos/pastas de teste separados por espaço (vazio = projeto inteiro). }
function MNotePythonTestRunnerCommand(const ARoot, ATargets: string): string;

{ ---- Git ---- }

function MNoteAIGitStatus(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIGitCommit(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
function MNoteAIGitBranch(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;

{ ---- Memória do projeto ---- }

function MNoteAIProjectMemoryFile(const ARoot: string): string;
function MNoteAIReadProjectMemory(const ARoot: string; AMaxChars: Integer = 6000): string;

{ ---- Web ---- }

procedure MNoteAISetWebAllowedDomains(const ACommaText: string);
function MNoteAIWebDomainAllowed(const AURL: string; out AHost: string): Boolean;
function MNoteAIWebFetch(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;

{ ---- Busca semântica ---- }

procedure MNoteAISetEmbeddingEndpoint(const AURL, AModel: string);
function MNoteAISemanticSearch(AParameters: TJSONObject; const ARoot: string;
  out AData: TJSONData; out ATruncated: Boolean; out AError: string): Boolean;

{ ---- Diff ---- }

function MNoteAIUnifiedDiff(const AOld, ANew, AName: string;
  AMaxLines: Integer = 400): string;

implementation

uses
  Math, StrUtils, fphttpclient, opensslsockets, syncobjs,
  mnote_ai_system_actions;

const
  SkipDirs: array[0..14] of string = ('.git', '.svn', '.hg', 'node_modules',
    '__pycache__', '.venv', 'venv', 'lib', 'backup', '.mnote', 'dist',
    'build', '.idea', '.vs', 'bin');
  TextExts = '.pas.pp.lpr.inc.lfm.lpi.py.js.ts.tsx.jsx.java.cs.c.cpp.h.hpp.' +
    'go.rs.php.rb.sql.md.txt.json.xml.html.htm.css.sh.bat.ps1.yml.yaml.ini.' +
    'cfg.toml.kt.swift.lua.r.m.vue.svelte.';

var
  WebDomains: TStringList;
  EmbedURL, EmbedModel: string;
  EmbedUnavailableFor: string;
  IndexLock: TCriticalSection;
  IndexRoot: string;
  IndexChunks: TList;

type
  TSemChunk = class
    FileName: string;
    StartLine, EndLine: Integer;
    Text: string;
    Tokens: TStringList;
    Embedding: array of Single;
    destructor Destroy; override;
  end;

destructor TSemChunk.Destroy;
begin
  Tokens.Free;
  inherited Destroy;
end;

{ ---------------------------------------------------------------- helpers }

function PStr(AParams: TJSONObject; const AName, ADefault: string): string;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParams = nil then Exit;
  D := AParams.Find(AName);
  if (D = nil) or (D.JSONType = jtNull) then Exit;
  if D.JSONType in [jtArray, jtObject] then Result := D.AsJSON
  else Result := D.AsString;
end;

function PInt(AParams: TJSONObject; const AName: string; ADefault: Integer): Integer;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParams = nil then Exit;
  D := AParams.Find(AName);
  if D = nil then Exit;
  case D.JSONType of
    jtNumber: Result := D.AsInteger;
    jtString: Result := StrToIntDef(Trim(D.AsString), ADefault);
  else
  end;
end;

function PBool(AParams: TJSONObject; const AName: string; ADefault: Boolean): Boolean;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParams = nil then Exit;
  D := AParams.Find(AName);
  if D = nil then Exit;
  case D.JSONType of
    jtBoolean: Result := D.AsBoolean;
    jtNumber: Result := D.AsInteger <> 0;
    jtString: Result := SameText(D.AsString, 'true') or (D.AsString = '1') or
      SameText(D.AsString, 'sim');
  else
  end;
end;

function Quote(const S: string): string;
begin
  Result := '"' + S + '"';
end;

function SafeShellArg(const S: string): Boolean;
var
  C: Char;
begin
  Result := Trim(S) <> '';
  for C in S do
    if C in ['"', '&', '|', '<', '>', '^', '%', '`', '$', #10, #13] then
      Exit(False);
end;

function TempFileWith(const AText, AExt: string): string;
var
  L: TStringList;
begin
  Result := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'mnote_ai_' + FormatDateTime('hhnnsszzz', Now) + IntToStr(Random(100000)) + AExt;
  L := TStringList.Create;
  try
    L.Text := AText;
    L.SaveToFile(Result);
  finally
    L.Free;
  end;
end;

function RelPath(const ARoot, AFile: string): string;
var
  R: string;
begin
  R := IncludeTrailingPathDelimiter(ARoot);
  if SameText(Copy(AFile, 1, Length(R)), R) then
    Result := Copy(AFile, Length(R) + 1, MaxInt)
  else
    Result := AFile;
  Result := StringReplace(Result, '\', '/', [rfReplaceAll]);
end;

function IsSkipDir(const AName: string): Boolean;
var
  S: string;
begin
  Result := (AName = '') or (AName[1] = '.') and (AName <> '.');
  if Result then Exit;
  for S in SkipDirs do
    if SameText(S, AName) then Exit(True);
end;

procedure ScanFiles(const ARoot: string; AList: TStrings; AMax: Integer);

  procedure Walk(const ADir: string; ADepth: Integer);
  var
    SR: TSearchRec;
    Dirs: TStringList;
    I: Integer;
  begin
    if (AList.Count >= AMax) or (ADepth > 12) then Exit;
    Dirs := TStringList.Create;
    try
      if FindFirst(IncludeTrailingPathDelimiter(ADir) + '*', faAnyFile, SR) = 0 then
      try
        repeat
          if (SR.Name = '.') or (SR.Name = '..') then Continue;
          if (SR.Attr and faDirectory) <> 0 then
          begin
            if not IsSkipDir(SR.Name) then
              Dirs.Add(IncludeTrailingPathDelimiter(ADir) + SR.Name);
          end
          else if AList.Count < AMax then
            AList.Add(IncludeTrailingPathDelimiter(ADir) + SR.Name);
        until FindNext(SR) <> 0;
      finally
        FindClose(SR);
      end;
      Dirs.Sort;
      for I := 0 to Dirs.Count - 1 do
        Walk(Dirs[I], ADepth + 1);
    finally
      Dirs.Free;
    end;
  end;

begin
  if (ARoot = '') or not DirectoryExists(ARoot) then Exit;
  Walk(ExcludeTrailingPathDelimiter(ARoot), 0);
end;

function RunShell(AProcess: TMNoteProcessService; const ACommand, ADir: string;
  ATimeout: Integer; out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  P: TJSONObject;
begin
  P := TJSONObject.Create;
  try
    P.Add('command', ACommand);
    P.Add('working_dir', ADir);
    P.Add('timeout_seconds', ATimeout);
    Result := MNoteAIRunCommand(AProcess, P, ADir, AData, ATruncated, AError);
  finally
    P.Free;
  end;
end;

{ ------------------------------------------------------------ think/model }

function MNoteAIStripThinking(const AText: string): string;
var
  StartPos, EndPos: Integer;
  Lower: string;
begin
  Result := AText;
  Lower := LowerCase(Result);
  { Bloco órfão: resposta começa no meio do raciocínio e só tem </think>. }
  EndPos := Pos('</think>', Lower);
  StartPos := Pos('<think>', Lower);
  if (EndPos > 0) and ((StartPos = 0) or (StartPos > EndPos)) then
  begin
    Delete(Result, 1, EndPos + Length('</think>') - 1);
    Lower := LowerCase(Result);
  end;
  repeat
    StartPos := Pos('<think>', Lower);
    if StartPos = 0 then Break;
    EndPos := PosEx('</think>', Lower, StartPos);
    if EndPos = 0 then
    begin
      { Raciocínio sem fim (resposta cortada): descarta o resto. }
      Delete(Result, StartPos, MaxInt);
      Break;
    end;
    Delete(Result, StartPos, EndPos + Length('</think>') - StartPos);
    Lower := LowerCase(Result);
  until False;
  Result := Trim(Result);
end;

function MNoteAIIsReasoningModel(const AModelName: string): Boolean;
var
  M: string;
begin
  M := LowerCase(AModelName);
  Result := (Pos('qwen3', M) > 0) or (Pos('qwq', M) > 0) or
    (Pos('deepseek-r1', M) > 0) or (Pos('r1-distill', M) > 0);
end;

{ ------------------------------------------------------- project files }

procedure MNoteAIFindProjectFiles(const ARoot, AName: string;
  AMatches: TStrings; AMaxResults: Integer);
var
  All: TStringList;
  I: Integer;
  Target, BaseName, Rel: string;
begin
  AMatches.Clear;
  Target := LowerCase(StringReplace(Trim(AName), '\', '/', [rfReplaceAll]));
  while (Target <> '') and ((Target[1] = '/') or (Copy(Target, 1, 2) = './')) do
    if Target[1] = '/' then Delete(Target, 1, 1) else Delete(Target, 1, 2);
  if Target = '' then Exit;
  BaseName := LowerCase(ExtractFileName(StringReplace(Target, '/', PathDelim, [rfReplaceAll])));
  All := TStringList.Create;
  try
    ScanFiles(ARoot, All, 20000);
    { Primeiro: final do caminho relativo coincide (pasta/arquivo). }
    for I := 0 to All.Count - 1 do
    begin
      Rel := LowerCase(RelPath(ARoot, All[I]));
      if (Rel = Target) or AnsiEndsStr('/' + Target, Rel) then
        AMatches.Add(All[I]);
      if AMatches.Count >= AMaxResults then Exit;
    end;
    if AMatches.Count > 0 then Exit;
    for I := 0 to All.Count - 1 do
      if LowerCase(ExtractFileName(All[I])) = BaseName then
      begin
        AMatches.Add(All[I]);
        if AMatches.Count >= AMaxResults then Exit;
      end;
  finally
    All.Free;
  end;
end;

function MNoteAIResolveExistingRelative(const ARoot, AValue: string): string;
var
  Matches: TStringList;
  Candidate: string;
begin
  Result := '';
  if (Trim(ARoot) = '') or (Trim(AValue) = '') then Exit;
  if ExtractFileDrive(AValue) <> '' then Candidate := AValue
  else Candidate := IncludeTrailingPathDelimiter(ARoot) +
    StringReplace(AValue, '/', PathDelim, [rfReplaceAll]);
  if FileExists(Candidate) or DirectoryExists(Candidate) then Exit;
  Matches := TStringList.Create;
  try
    MNoteAIFindProjectFiles(ARoot, ExtractFileName(StringReplace(AValue, '/',
      PathDelim, [rfReplaceAll])), Matches, 2);
    if Matches.Count = 1 then
      Result := RelPath(ARoot, Matches[0]);
  finally
    Matches.Free;
  end;
end;

function MNoteAIProjectTree(const ARoot: string; AMaxFiles: Integer): string;
var
  All: TStringList;
  I: Integer;
begin
  Result := '';
  All := TStringList.Create;
  try
    ScanFiles(ARoot, All, AMaxFiles + 1);
    for I := 0 to Min(All.Count, AMaxFiles) - 1 do
      Result := Result + RelPath(ARoot, All[I]) + #10;
    if All.Count > AMaxFiles then
      Result := Result + Format('... (mais arquivos; use ListProjectFiles)'#10, []);
  finally
    All.Free;
  end;
end;

function MNoteAIAutoAnswerFromProject(const ARoot, AQuestion: string;
  out AAnswer: string): Boolean;
var
  Q, Token: string;
  I, StartPos: Integer;
  Matches, Found: TStringList;
  LowerQ: string;
begin
  Result := False;
  AAnswer := '';
  if (Trim(ARoot) = '') or not DirectoryExists(ARoot) then Exit;
  LowerQ := LowerCase(AQuestion);
  { Só responde perguntas sobre localização. }
  if (Pos('pasta', LowerQ) = 0) and (Pos('caminho', LowerQ) = 0) and
    (Pos('diret', LowerQ) = 0) and (Pos('onde', LowerQ) = 0) and
    (Pos('local', LowerQ) = 0) and (Pos('path', LowerQ) = 0) then Exit;
  Q := AQuestion + ' ';
  Found := TStringList.Create;
  Matches := TStringList.Create;
  try
    I := 1;
    while I <= Length(Q) do
    begin
      if Q[I] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-', '.', '/', '\'] then
      begin
        StartPos := I;
        while (I <= Length(Q)) and
          (Q[I] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-', '.', '/', '\']) do
          Inc(I);
        Token := Copy(Q, StartPos, I - StartPos);
        while (Token <> '') and (Token[Length(Token)] in ['.', '/', '\']) do
          Delete(Token, Length(Token), 1);
        if (Pos('.', Token) > 1) and (Length(ExtractFileExt(Token)) in [2..6]) then
        begin
          MNoteAIFindProjectFiles(ARoot, ExtractFileName(
            StringReplace(Token, '/', PathDelim, [rfReplaceAll])), Matches, 5);
          if Matches.Count > 0 then
            Found.Add(Token + ' → ' + RelPath(ARoot, Matches[0]) +
              IfThen(Matches.Count > 1, Format(' (e mais %d)', [Matches.Count - 1]), ''));
        end;
      end
      else
        Inc(I);
    end;
    if Found.Count = 0 then Exit;
    AAnswer := 'Resposta fornecida pelo MNote2 (raiz do projeto: ' + ARoot +
      '): ' + StringReplace(Trim(Found.Text), LineEnding, '; ', [rfReplaceAll]) +
      '. Use estes caminhos relativos à raiz nas ferramentas.';
    Result := True;
  finally
    Matches.Free;
    Found.Free;
  end;
end;

{ --------------------------------------------------------- run / tests }

function ReadLpiTarget(const ALpi: string): string;
var
  L: TStringList;
  S: string;
  P, Q: Integer;
begin
  Result := '';
  L := TStringList.Create;
  try
    L.LoadFromFile(ALpi);
    S := L.Text;
  finally
    L.Free;
  end;
  P := Pos('<Target>', S);
  if P = 0 then Exit;
  P := PosEx('<Filename Value="', S, P);
  if P = 0 then Exit;
  Inc(P, Length('<Filename Value="'));
  Q := PosEx('"', S, P);
  Result := Copy(S, P, Q - P);
  Result := StringReplace(Result, '/', PathDelim, [rfReplaceAll]);
  Result := ExpandFileName(IncludeTrailingPathDelimiter(ExtractFileDir(ALpi)) + Result);
  {$IFDEF WINDOWS}
  if ExtractFileExt(Result) = '' then Result := Result + '.exe';
  {$ENDIF}
end;

function FirstFile(const ARoot, AMask: string): string;
var
  SR: TSearchRec;
begin
  Result := '';
  if FindFirst(IncludeTrailingPathDelimiter(ARoot) + AMask, faAnyFile, SR) = 0 then
  try
    repeat
      if (SR.Attr and faDirectory) = 0 then
        Exit(IncludeTrailingPathDelimiter(ARoot) + SR.Name);
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
end;

function FileHasText(const AFile, AText: string): Boolean;
var
  L: TStringList;
begin
  Result := False;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(AFile);
      Result := Pos(AText, L.Text) > 0;
    except
    end;
  finally
    L.Free;
  end;
end;

function PythonExe: string;
begin
  {$IFDEF WINDOWS}
  Result := 'python';
  {$ELSE}
  Result := 'python3';
  {$ENDIF}
end;

function NullInput: string;
begin
  {$IFDEF WINDOWS}
  Result := ' < NUL';
  {$ELSE}
  Result := ' < /dev/null';
  {$ENDIF}
end;

function DetectMainFile(const ARoot: string): string;
var
  All: TStringList;
  I: Integer;
  Names: array[0..4] of string = ('main.py', 'app.py', '__main__.py', 'run.py', 'manage.py');
  N: string;
begin
  for N in Names do
    if FileExists(IncludeTrailingPathDelimiter(ARoot) + N) then
      Exit(IncludeTrailingPathDelimiter(ARoot) + N);
  Result := FirstFile(ARoot, '*.lpi');
  if Result <> '' then Exit;
  All := TStringList.Create;
  try
    ScanFiles(ARoot, All, 3000);
    for I := 0 to All.Count - 1 do
      if SameText(ExtractFileExt(All[I]), '.py') and
        FileHasText(All[I], '__name__') and FileHasText(All[I], '__main__') then
        Exit(All[I]);
    for N in Names do
      for I := 0 to All.Count - 1 do
        if SameText(ExtractFileName(All[I]), N) then Exit(All[I]);
    for I := 0 to All.Count - 1 do
      if SameText(ExtractFileExt(All[I]), '.py') then Exit(All[I]);
  finally
    All.Free;
  end;
  Result := '';
end;

function MNoteAIRunProject(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Command, FileName, Args, InputText, InputFile, WorkDir, Ext: string;
  Timeout: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AError := '';
  if (ARoot = '') or not DirectoryExists(ARoot) then
  begin
    AError := 'Nenhum projeto ativo.';
    Exit;
  end;
  Timeout := PInt(AParameters, 'timeout_seconds', 60);
  Args := Trim(PStr(AParameters, 'args', ''));
  if (Args <> '') and (Pos('"', Args) = 0) and not SafeShellArg(Args) then
  begin
    AError := 'args contém caracteres não permitidos (& | < > ^ %).';
    Exit;
  end;
  InputText := PStr(AParameters, 'input', '');
  InputText := StringReplace(InputText, '\n', LineEnding, [rfReplaceAll]);
  WorkDir := ARoot;
  Command := Trim(PStr(AParameters, 'command', ''));
  if Command = '' then
  begin
    FileName := Trim(PStr(AParameters, 'file', ''));
    if FileName <> '' then
    begin
      if ExtractFileDrive(FileName) = '' then
        FileName := IncludeTrailingPathDelimiter(ARoot) +
          StringReplace(FileName, '/', PathDelim, [rfReplaceAll]);
      if not FileExists(FileName) then
      begin
        FileName := MNoteAIResolveExistingRelative(ARoot, PStr(AParameters, 'file', ''));
        if FileName <> '' then
          FileName := IncludeTrailingPathDelimiter(ARoot) +
            StringReplace(FileName, '/', PathDelim, [rfReplaceAll]);
      end;
    end
    else
      FileName := DetectMainFile(ARoot);
    if (FileName = '') or not FileExists(FileName) then
    begin
      AError := 'Não encontrei o arquivo principal. Informe file (ex.: main.py) ou command.';
      Exit;
    end;
    Ext := LowerCase(ExtractFileExt(FileName));
    WorkDir := ExtractFileDir(FileName);
    if Ext = '.py' then Command := PythonExe + ' -u ' + Quote(FileName)
    else if (Ext = '.js') or (Ext = '.mjs') then Command := 'node ' + Quote(FileName)
    else if Ext = '.lpi' then
    begin
      FileName := ReadLpiTarget(FileName);
      if (FileName = '') or not FileExists(FileName) then
      begin
        AError := 'O executável do projeto Lazarus ainda não existe. Use Compile antes de RunProject.';
        Exit;
      end;
      Command := Quote(FileName);
    end
    else if (Ext = '.exe') or (Ext = '') or (Ext = '.sh') or (Ext = '.bat') or (Ext = '.cmd') then
      Command := Quote(FileName)
    else
    begin
      AError := 'Não sei executar arquivos ' + Ext + '. Informe command.';
      Exit;
    end;
    if Args <> '' then Command := Command + ' ' + Args;
  end;
  InputFile := '';
  if InputText <> '' then
  begin
    if not AnsiEndsStr(LineEnding, InputText) then InputText := InputText + LineEnding;
    InputFile := TempFileWith(InputText, '.txt');
    Command := Command + ' < ' + Quote(InputFile);
  end
  else
    Command := Command + NullInput;
  try
    Result := RunShell(AProcess, Command, WorkDir, Timeout, AData, ATruncated, AError);
    if (AData is TJSONObject) and (InputText <> '') then
      TJSONObject(AData).Add('input', InputText);
  finally
    if InputFile <> '' then DeleteFile(InputFile);
  end;
end;

function MNotePythonTestRunnerCommand(const ARoot, ATargets: string): string;
var
  L: TStringList;
  Dir, F: string;
begin
  Dir := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'mnote_pyrunner';
  ForceDirectories(Dir);
  F := IncludeTrailingPathDelimiter(Dir) + 'mnote_runtests.py';
  L := TStringList.Create;
  try
    L.Add('import sys, os, types, traceback, importlib.util, unittest, inspect, re');
    L.Add('root = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.getcwd()');
    L.Add('targets = sys.argv[2:]');
    L.Add('os.chdir(root)');
    L.Add('sys.path.insert(0, root)');
    L.Add('abs_ = abs');
    L.Add('if importlib.util.find_spec("pytest") is None:');
    L.Add('    pt = types.ModuleType("pytest")');
    L.Add('    class _Raises:');
    L.Add('        def __init__(self, exc, match=None):');
    L.Add('            self.exc = exc');
    L.Add('            self.match = match');
    L.Add('            self.value = None');
    L.Add('        def __enter__(self):');
    L.Add('            return self');
    L.Add('        def __exit__(self, t, v, tb):');
    L.Add('            if t is None:');
    L.Add('                raise AssertionError("DID NOT RAISE " + str(self.exc))');
    L.Add('            if not issubclass(t, self.exc):');
    L.Add('                return False');
    L.Add('            self.value = v');
    L.Add('            if self.match is not None and not re.search(self.match, str(v)):');
    L.Add('                raise AssertionError("mensagem da excecao nao confere: " + str(v))');
    L.Add('            return True');
    L.Add('    def raises(exc, *args, match=None, **kw):');
    L.Add('        if args:');
    L.Add('            with _Raises(exc, match):');
    L.Add('                args[0](*args[1:], **kw)');
    L.Add('            return None');
    L.Add('        return _Raises(exc, match)');
    L.Add('    class _Approx:');
    L.Add('        def __init__(self, expected, rel, tol):');
    L.Add('            self.e = expected');
    L.Add('            self.rel = rel');
    L.Add('            self.tol = tol');
    L.Add('        def _eq(self, a, b):');
    L.Add('            return abs_(a - b) <= max(self.rel * abs_(b), self.tol)');
    L.Add('        def __eq__(self, other):');
    L.Add('            try:');
    L.Add('                if isinstance(self.e, (list, tuple)):');
    L.Add('                    return len(other) == len(self.e) and all(self._eq(a, b) for a, b in zip(other, self.e))');
    L.Add('                return self._eq(other, self.e)');
    L.Add('            except Exception:');
    L.Add('                return False');
    L.Add('        def __repr__(self):');
    L.Add('            return "approx(" + repr(self.e) + ")"');
    L.Add('    def approx(expected, rel=1e-6, abs=1e-12):');
    L.Add('        return _Approx(expected, rel, abs)');
    L.Add('    def fail(msg=""):');
    L.Add('        raise AssertionError(msg)');
    L.Add('    def skip(msg=""):');
    L.Add('        raise unittest.SkipTest(msg)');
    L.Add('    def fixture(*a, **k):');
    L.Add('        if len(a) == 1 and callable(a[0]) and not k:');
    L.Add('            return a[0]');
    L.Add('        return lambda f: f');
    L.Add('    class _Mark:');
    L.Add('        def __getattr__(self, name):');
    L.Add('            def deco(*a, **k):');
    L.Add('                if len(a) == 1 and callable(a[0]) and not k:');
    L.Add('                    return a[0]');
    L.Add('                return lambda f: f');
    L.Add('            return deco');
    L.Add('    pt.raises = raises');
    L.Add('    pt.approx = approx');
    L.Add('    pt.fail = fail');
    L.Add('    pt.skip = skip');
    L.Add('    pt.fixture = fixture');
    L.Add('    pt.mark = _Mark()');
    L.Add('    sys.modules["pytest"] = pt');
    L.Add('SKIP_DIRS = ("venv", ".venv", "env", "node_modules", "__pycache__", "backup", "build", "dist")');
    L.Add('def collect():');
    L.Add('    files = []');
    L.Add('    for t in (targets or ["."]):');
    L.Add('        t = t.split("::")[0]');
    L.Add('        p = os.path.join(root, t)');
    L.Add('        if os.path.isfile(p):');
    L.Add('            files.append(p)');
    L.Add('        elif os.path.isdir(p):');
    L.Add('            for d, dirs, names in os.walk(p):');
    L.Add('                dirs[:] = [x for x in dirs if not x.startswith(".") and x not in SKIP_DIRS]');
    L.Add('                for n in sorted(names):');
    L.Add('                    if n.endswith(".py") and (n.startswith("test_") or n.endswith("_test.py")):');
    L.Add('                        files.append(os.path.join(d, n))');
    L.Add('    return files');
    L.Add('passed = failed = skipped = 0');
    L.Add('def call(label, fn):');
    L.Add('    global passed, failed, skipped');
    L.Add('    try:');
    L.Add('        fn()');
    L.Add('        passed += 1');
    L.Add('        print("PASSOU   " + label)');
    L.Add('    except unittest.SkipTest:');
    L.Add('        skipped += 1');
    L.Add('        print("IGNORADO " + label)');
    L.Add('    except Exception:');
    L.Add('        failed += 1');
    L.Add('        print("FALHOU   " + label)');
    L.Add('        traceback.print_exc(file=sys.stdout)');
    L.Add('def needs_args(fn, skip_self):');
    L.Add('    ps = [p for p in inspect.signature(fn).parameters.values() if p.default is p.empty]');
    L.Add('    return len(ps) > (1 if skip_self else 0)');
    L.Add('for path in collect():');
    L.Add('    rel = os.path.relpath(path, root)');
    L.Add('    name = "mnote_t_" + re.sub(r"\W", "_", rel)');
    L.Add('    try:');
    L.Add('        spec = importlib.util.spec_from_file_location(name, path)');
    L.Add('        mod = importlib.util.module_from_spec(spec)');
    L.Add('        sys.modules[name] = mod');
    L.Add('        spec.loader.exec_module(mod)');
    L.Add('    except Exception:');
    L.Add('        failed += 1');
    L.Add('        print("ERRO ao importar " + rel)');
    L.Add('        traceback.print_exc(file=sys.stdout)');
    L.Add('        continue');
    L.Add('    for attr in sorted(dir(mod)):');
    L.Add('        obj = getattr(mod, attr)');
    L.Add('        if getattr(obj, "__module__", None) != name:');
    L.Add('            continue');
    L.Add('        if inspect.isclass(obj) and issubclass(obj, unittest.TestCase):');
    L.Add('            r = unittest.TextTestRunner(stream=sys.stdout, verbosity=2).run(');
    L.Add('                unittest.defaultTestLoader.loadTestsFromTestCase(obj))');
    L.Add('            f = len(r.failures) + len(r.errors)');
    L.Add('            s = len(r.skipped)');
    L.Add('            failed += f');
    L.Add('            skipped += s');
    L.Add('            passed += r.testsRun - f - s');
    L.Add('        elif inspect.isclass(obj) and attr.startswith("Test"):');
    L.Add('            for m in sorted(dir(obj)):');
    L.Add('                fn = getattr(obj, m)');
    L.Add('                if m.startswith("test") and callable(fn):');
    L.Add('                    if needs_args(fn, True):');
    L.Add('                        skipped += 1');
    L.Add('                        print("IGNORADO " + rel + "::" + attr + "::" + m + " (usa fixtures)")');
    L.Add('                    else:');
    L.Add('                        call(rel + "::" + attr + "::" + m, lambda o=obj, mm=m: getattr(o(), mm)())');
    L.Add('        elif attr.startswith("test") and inspect.isfunction(obj):');
    L.Add('            if needs_args(obj, False):');
    L.Add('                skipped += 1');
    L.Add('                print("IGNORADO " + rel + "::" + attr + " (usa fixtures)")');
    L.Add('            else:');
    L.Add('                call(rel + "::" + attr, obj)');
    L.Add('print("")');
    L.Add('print("Executor de testes do MNote2 (sem pytest): %d passaram, %d falharam, %d ignorados" % (passed, failed, skipped))');
    L.Add('if passed + failed == 0:');
    L.Add('    print("NENHUM TESTE ENCONTRADO")');
    L.Add('    sys.exit(5)');
    L.Add('sys.exit(1 if failed else 0)');
    L.SaveToFile(F);
  finally
    L.Free;
  end;
  Result := PythonExe + ' ' + Quote(F) + ' ' + Quote(ExcludeTrailingPathDelimiter(ARoot));
  if Trim(ATargets) <> '' then Result := Result + ' ' + Trim(ATargets);
end;

function MNotePythonHasModule(AProcess: TMNoteProcessService;
  const ARoot, AModule: string): Boolean;
var
  Probe: TJSONData;
  Trunc: Boolean;
  Err: string;
begin
  Probe := nil;
  try
    Result := RunShell(AProcess, PythonExe + ' -c "import ' + AModule + '"', ARoot, 30,
      Probe, Trunc, Err);
  finally
    Probe.Free;
  end;
end;

function MNoteAIRunTests(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Command, Framework, Lpi, Target, Lazbuild: string;
  Timeout: Integer;
  Probe: TJSONData;
  ProbeTrunc: Boolean;
  ProbeErr: string;
  HasPy: Boolean;
  All: TStringList;
  I: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AError := '';
  if (ARoot = '') or not DirectoryExists(ARoot) then
  begin
    AError := 'Nenhum projeto ativo.';
    Exit;
  end;
  Timeout := PInt(AParameters, 'timeout_seconds', 300);
  Command := Trim(PStr(AParameters, 'command', ''));
  Framework := LowerCase(Trim(PStr(AParameters, 'framework', '')));
  if Command = '' then
  begin
    if Framework = '' then
    begin
      if FileExists(IncludeTrailingPathDelimiter(ARoot) + 'package.json') then Framework := 'npm'
      else if FileExists(IncludeTrailingPathDelimiter(ARoot) + 'Cargo.toml') then Framework := 'cargo'
      else if FileExists(IncludeTrailingPathDelimiter(ARoot) + 'go.mod') then Framework := 'go'
      else
      begin
        HasPy := False;
        Lpi := '';
        All := TStringList.Create;
        try
          ScanFiles(ARoot, All, 5000);
          for I := 0 to All.Count - 1 do
          begin
            if SameText(ExtractFileExt(All[I]), '.py') then HasPy := True;
            if (Lpi = '') and SameText(ExtractFileExt(All[I]), '.lpi') and
              (Pos('test', LowerCase(ExtractFileName(All[I]))) > 0) then
              Lpi := All[I];
          end;
        finally
          All.Free;
        end;
        if HasPy then Framework := 'python'
        else if Lpi <> '' then Framework := 'lazarus'
        else if FileExists(IncludeTrailingPathDelimiter(ARoot) + 'Makefile') then Framework := 'make'
        else
        begin
          AError := 'Não identifiquei testes no projeto. Informe command (ex.: "python -m pytest").';
          Exit;
        end;
      end;
    end;
    if Framework = 'npm' then Command := 'npm test'
    else if Framework = 'cargo' then Command := 'cargo test'
    else if Framework = 'go' then Command := 'go test ./...'
    else if Framework = 'make' then Command := 'make test'
    else if (Framework = 'python') or (Framework = 'pytest') or (Framework = 'unittest') then
    begin
      if Framework = 'python' then
      begin
        Framework := 'unittest';
        if RunShell(AProcess, PythonExe + ' -c "import pytest"', ARoot, 30, Probe,
          ProbeTrunc, ProbeErr) then Framework := 'pytest';
        Probe.Free;
      end;
      if Framework = 'pytest' then Command := PythonExe + ' -m pytest -q'
      else if Framework = 'unittest' then
        { Sem pytest: o executor embutido roda testes no estilo pytest e
          unittest (o "unittest discover" não acha funções test_* soltas
          nem pastas tests/ sem __init__.py e acusa "Ran 0 tests"). }
        Command := MNotePythonTestRunnerCommand(ARoot, '')
      else Command := PythonExe + ' -m unittest discover -v';
    end
    else if Framework = 'lazarus' then
    begin
      if Lpi = '' then Lpi := FirstFile(ARoot, '*test*.lpi');
      if Lpi = '' then
      begin
        AError := 'Projeto de testes .lpi não encontrado. Informe command.';
        Exit;
      end;
      {$IFDEF WINDOWS}
      if FileExists('C:\lazarus\lazbuild.exe') then Lazbuild := Quote('C:\lazarus\lazbuild.exe')
      else Lazbuild := 'lazbuild';
      {$ELSE}
      Lazbuild := 'lazbuild';
      {$ENDIF}
      Target := ReadLpiTarget(Lpi);
      Command := Lazbuild + ' ' + Quote(Lpi);
      if Target <> '' then Command := Command + ' && ' + Quote(Target);
    end
    else
    begin
      AError := 'framework desconhecido: ' + Framework;
      Exit;
    end;
  end;
  Result := RunShell(AProcess, Command + NullInput, ARoot, Timeout, AData,
    ATruncated, AError);
  if AData is TJSONObject then
  begin
    TJSONObject(AData).Add('framework', Framework);
    TJSONObject(AData).Add('passed', Result);
  end;
  if not Result and (AError <> '') then
    AError := 'Testes falharam ou não executaram: ' + AError;
end;

{ ------------------------------------------------------------------ git }

function MNoteAIGitStatus(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Command: string;
begin
  Command := 'git status --short --branch && git diff --stat';
  if PBool(AParameters, 'diff', False) then
    Command := Command + ' && git diff';
  Result := RunShell(AProcess, Command, ARoot, 60, AData, ATruncated, AError);
end;

function MNoteAIGitCommit(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Msg, MsgFile, Command, FilesText, F: string;
  Files: TStringList;
  D: TJSONData;
  I: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  Msg := Trim(PStr(AParameters, 'message', ''));
  if Msg = '' then
  begin
    AError := 'message é obrigatório.';
    Exit;
  end;
  Files := TStringList.Create;
  try
    D := nil;
    if AParameters <> nil then D := AParameters.Find('files');
    if (D <> nil) and (D.JSONType = jtArray) then
      for I := 0 to TJSONArray(D).Count - 1 do
        Files.Add(TJSONArray(D).Strings[I])
    else
    begin
      FilesText := Trim(PStr(AParameters, 'files', ''));
      if FilesText <> '' then
      begin
        Files.Delimiter := ',';
        Files.StrictDelimiter := True;
        Files.DelimitedText := FilesText;
      end;
    end;
    if Files.Count > 0 then
    begin
      Command := 'git add --';
      for F in Files do
      begin
        if not SafeShellArg(F) then
        begin
          AError := 'Nome de arquivo inválido: ' + F;
          Exit;
        end;
        Command := Command + ' ' + Quote(Trim(F));
      end;
    end
    else if PBool(AParameters, 'add_all', True) then
      Command := 'git add -A'
    else
      Command := '';
    MsgFile := TempFileWith(Msg, '.txt');
    try
      if Command <> '' then Command := Command + ' && ';
      Command := Command + 'git commit -F ' + Quote(MsgFile) +
        ' && git log --oneline -1';
      Result := RunShell(AProcess, Command, ARoot, 120, AData, ATruncated, AError);
    finally
      DeleteFile(MsgFile);
    end;
  finally
    Files.Free;
  end;
end;

function ValidBranchName(const S: string): Boolean;
var
  C: Char;
begin
  Result := (S <> '') and (Length(S) <= 120) and (S[1] <> '-') and
    (Pos('..', S) = 0);
  if not Result then Exit;
  for C in S do
    if not (C in ['A'..'Z', 'a'..'z', '0'..'9', '.', '_', '-', '/']) then
      Exit(False);
end;

function MNoteAIGitBranch(AProcess: TMNoteProcessService;
  AParameters: TJSONObject; const ARoot: string; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  Name, Command: string;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  Name := Trim(PStr(AParameters, 'name', ''));
  if Name = '' then
    Command := 'git branch -a'
  else
  begin
    if not ValidBranchName(Name) then
    begin
      AError := 'Nome de branch inválido: ' + Name;
      Exit;
    end;
    if PBool(AParameters, 'create', True) then
    begin
      if PBool(AParameters, 'checkout', True) then
        Command := 'git checkout -b ' + Name
      else
        Command := 'git branch ' + Name;
    end
    else
      Command := 'git checkout ' + Name;
    Command := Command + ' && git branch --show-current';
  end;
  Result := RunShell(AProcess, Command, ARoot, 60, AData, ATruncated, AError);
end;

{ --------------------------------------------------------------- memory }

function MNoteAIProjectMemoryFile(const ARoot: string): string;
begin
  if Trim(ARoot) = '' then Exit('');
  Result := IncludeTrailingPathDelimiter(ARoot) + 'MNOTE.md';
end;

function MNoteAIReadProjectMemory(const ARoot: string; AMaxChars: Integer): string;
var
  L: TStringList;
  F: string;
begin
  Result := '';
  F := MNoteAIProjectMemoryFile(ARoot);
  if (F = '') or not FileExists(F) then Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(F);
      Result := Trim(L.Text);
    except
      Result := '';
    end;
  finally
    L.Free;
  end;
  if Length(Result) > AMaxChars then
    Result := Copy(Result, 1, AMaxChars) + #10'... (MNOTE.md resumido; use ReadProjectMemory)';
end;

{ ------------------------------------------------------------------ web }

procedure MNoteAISetWebAllowedDomains(const ACommaText: string);
begin
  IndexLock.Acquire;
  try
    WebDomains.CommaText := ACommaText;
  finally
    IndexLock.Release;
  end;
end;

function MNoteAIWebDomainAllowed(const AURL: string; out AHost: string): Boolean;
var
  S, D: string;
  P, I: Integer;
begin
  Result := False;
  S := Trim(AURL);
  AHost := '';
  if AnsiStartsText('https://', S) then Delete(S, 1, 8)
  else if AnsiStartsText('http://', S) then Delete(S, 1, 7)
  else Exit;
  P := Pos('/', S);
  if P > 0 then S := Copy(S, 1, P - 1);
  P := Pos('@', S);
  if P > 0 then Exit; { credenciais na URL: recusa }
  P := Pos(':', S);
  if P > 0 then S := Copy(S, 1, P - 1);
  AHost := LowerCase(S);
  IndexLock.Acquire;
  try
    for I := 0 to WebDomains.Count - 1 do
    begin
      D := LowerCase(Trim(WebDomains[I]));
      if D = '' then Continue;
      if D = '*' then Exit(True);
      if (AHost = D) or AnsiEndsStr('.' + D, AHost) then Exit(True);
    end;
  finally
    IndexLock.Release;
  end;
end;

function HTMLToText(const AHTML: string): string;
var
  S, Lower: string;
  P, Q: Integer;
  B: TStringBuilder;
  InTag: Boolean;
  C: Char;

  procedure RemoveBlocks(const ATag: string);
  begin
    repeat
      Lower := LowerCase(S);
      P := Pos('<' + ATag, Lower);
      if P = 0 then Break;
      Q := PosEx('</' + ATag + '>', Lower, P);
      if Q = 0 then begin Delete(S, P, MaxInt); Break; end;
      Delete(S, P, Q + Length(ATag) + 3 - P);
    until False;
  end;

begin
  S := AHTML;
  RemoveBlocks('script');
  RemoveBlocks('style');
  RemoveBlocks('noscript');
  RemoveBlocks('svg');
  S := StringReplace(S, '<br', #10'<br', [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '</p>', '</p>'#10, [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '</div>', '</div>'#10, [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '</li>', '</li>'#10, [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '</tr>', '</tr>'#10, [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '<h', #10'<h', [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '<pre', #10'<pre', [rfReplaceAll, rfIgnoreCase]);
  B := TStringBuilder.Create;
  try
    InTag := False;
    for C in S do
    begin
      if C = '<' then InTag := True
      else if C = '>' then InTag := False
      else if not InTag then B.Append(C);
    end;
    Result := B.ToString;
  finally
    B.Free;
  end;
  Result := StringReplace(Result, '&nbsp;', ' ', [rfReplaceAll]);
  Result := StringReplace(Result, '&lt;', '<', [rfReplaceAll]);
  Result := StringReplace(Result, '&gt;', '>', [rfReplaceAll]);
  Result := StringReplace(Result, '&quot;', '"', [rfReplaceAll]);
  Result := StringReplace(Result, '&#39;', '''', [rfReplaceAll]);
  Result := StringReplace(Result, '&amp;', '&', [rfReplaceAll]);
  Result := StringReplace(Result, #13, '', [rfReplaceAll]);
  Result := StringReplace(Result, #9, ' ', [rfReplaceAll]);
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
  while Pos(#10' '#10, Result) > 0 do
    Result := StringReplace(Result, #10' '#10, #10#10, [rfReplaceAll]);
  while Pos(#10#10#10, Result) > 0 do
    Result := StringReplace(Result, #10#10#10, #10#10, [rfReplaceAll]);
  Result := Trim(Result);
end;

function MNoteAIWebFetch(AParameters: TJSONObject; out AData: TJSONData;
  out ATruncated: Boolean; out AError: string): Boolean;
var
  URL, Host, Body, ContentType, Text: string;
  HTTP: TFPHTTPClient;
  MaxChars: Integer;
  Output: TJSONObject;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AError := '';
  URL := Trim(PStr(AParameters, 'url', ''));
  if URL = '' then
  begin
    AError := 'url é obrigatório.';
    Exit;
  end;
  if not MNoteAIWebDomainAllowed(URL, Host) then
  begin
    AError := 'Domínio não liberado para a IA: ' + Host +
      '. Domínios liberados ficam em web_allowed_domains (mnote_ai.json).';
    Exit;
  end;
  MaxChars := PInt(AParameters, 'max_chars', 12000);
  if MaxChars < 500 then MaxChars := 500;
  if MaxChars > 40000 then MaxChars := 40000;
  HTTP := TFPHTTPClient.Create(nil);
  try
    HTTP.AllowRedirect := True;
    HTTP.MaxRedirects := 5;
    HTTP.ConnectTimeout := 10000;
    HTTP.IOTimeout := 20000;
    HTTP.AddHeader('User-Agent', 'MNote2-IDE');
    try
      Body := HTTP.Get(URL);
    except
      on E: Exception do
      begin
        AError := 'Falha ao buscar ' + URL + ': ' + E.Message;
        Exit;
      end;
    end;
    ContentType := LowerCase(HTTP.ResponseHeaders.Values['Content-Type']);
  finally
    HTTP.Free;
  end;
  if (Pos('html', ContentType) > 0) or (Pos('<html', LowerCase(Copy(Body, 1, 2000))) > 0) then
    Text := HTMLToText(Body)
  else
    Text := Body;
  ATruncated := Length(Text) > MaxChars;
  if ATruncated then Text := Copy(Text, 1, MaxChars);
  Output := TJSONObject.Create;
  Output.Add('url', URL);
  Output.Add('content_type', ContentType);
  Output.Add('text', Text);
  AData := Output;
  Result := True;
end;

{ ------------------------------------------------------- semantic search }

procedure MNoteAISetEmbeddingEndpoint(const AURL, AModel: string);
begin
  IndexLock.Acquire;
  try
    if (AURL <> EmbedURL) or (AModel <> EmbedModel) then
    begin
      EmbedURL := AURL;
      EmbedModel := AModel;
      EmbedUnavailableFor := '';
    end;
  finally
    IndexLock.Release;
  end;
end;

procedure Tokenize(const AText: string; AOut: TStrings);
var
  I, StartPos: Integer;
  W: string;

  procedure AddWord(const S: string);
  var
    J, Last: Integer;
  begin
    if Length(S) < 2 then Exit;
    AOut.Add(LowerCase(S));
    { camelCase/PascalCase: também as partes }
    Last := 1;
    for J := 2 to Length(S) do
      if (S[J] in ['A'..'Z']) and (S[J - 1] in ['a'..'z']) then
      begin
        if J - Last >= 3 then AOut.Add(LowerCase(Copy(S, Last, J - Last)));
        Last := J;
      end;
    if (Last > 1) and (Length(S) - Last + 1 >= 3) then
      AOut.Add(LowerCase(Copy(S, Last, MaxInt)));
  end;

begin
  I := 1;
  while I <= Length(AText) do
  begin
    if AText[I] in ['A'..'Z', 'a'..'z', '0'..'9', '_', #128..#255] then
    begin
      StartPos := I;
      while (I <= Length(AText)) and
        (AText[I] in ['A'..'Z', 'a'..'z', '0'..'9', '_', #128..#255]) do Inc(I);
      W := Copy(AText, StartPos, I - StartPos);
      if Pos('_', W) > 0 then
      begin
        AddWord(StringReplace(W, '_', '', [rfReplaceAll]));
        W := StringReplace(W, '_', ' ', [rfReplaceAll]);
        Tokenize(W, AOut);
      end
      else
        AddWord(W);
    end
    else
      Inc(I);
  end;
end;

function LocalFileSize(const AFile: string): Int64;
var
  SR: TSearchRec;
begin
  Result := -1;
  if FindFirst(AFile, faAnyFile, SR) = 0 then
  try
    Result := SR.Size;
  finally
    FindClose(SR);
  end;
end;

procedure ClearIndex;
var
  I: Integer;
begin
  if IndexChunks = nil then Exit;
  for I := 0 to IndexChunks.Count - 1 do
    TObject(IndexChunks[I]).Free;
  IndexChunks.Clear;
end;

procedure BuildIndex(const ARoot: string);
var
  All, Lines: TStringList;
  I, L, StartLine: Integer;
  Chunk: TSemChunk;
  Ext: string;
begin
  ClearIndex;
  IndexRoot := ARoot;
  All := TStringList.Create;
  Lines := TStringList.Create;
  try
    ScanFiles(ARoot, All, 4000);
    for I := 0 to All.Count - 1 do
    begin
      Ext := LowerCase(ExtractFileExt(All[I]));
      if (Ext = '') or (Pos(Ext + '.', TextExts) = 0) then Continue;
      try
        if LocalFileSize(All[I]) > 400000 then Continue;
        Lines.LoadFromFile(All[I]);
      except
        Continue;
      end;
      StartLine := 0;
      while StartLine < Lines.Count do
      begin
        Chunk := TSemChunk.Create;
        Chunk.FileName := All[I];
        Chunk.StartLine := StartLine + 1;
        Chunk.EndLine := Min(Lines.Count, StartLine + 40);
        Chunk.Text := '';
        for L := StartLine to Chunk.EndLine - 1 do
          Chunk.Text := Chunk.Text + Lines[L] + #10;
        Chunk.Tokens := TStringList.Create;
        Chunk.Tokens.Sorted := False;
        Tokenize(RelPath(ARoot, All[I]) + ' ' + Chunk.Text, Chunk.Tokens);
        IndexChunks.Add(Chunk);
        Inc(StartLine, 30);
        if IndexChunks.Count >= 3000 then Exit;
      end;
    end;
  finally
    Lines.Free;
    All.Free;
  end;
end;

function EmbeddingsURL: string;
var
  B: string;
begin
  B := Trim(EmbedURL);
  while (B <> '') and (B[Length(B)] = '/') do Delete(B, Length(B), 1);
  if AnsiEndsText('/v1', B) then Result := B + '/embeddings'
  else Result := B + '/v1/embeddings';
end;

{ Pede embeddings de vários textos de uma vez (API compatível com OpenAI). }
function RequestEmbeddings(ATexts: TStrings; out AVectors: TJSONArray;
  out AError: string): Boolean;
var
  HTTP: TFPHTTPClient;
  Req: TJSONObject;
  Input: TJSONArray;
  Body: TStringStream;
  Resp: string;
  Data: TJSONData;
  I: Integer;
begin
  Result := False;
  AVectors := nil;
  AError := '';
  Req := TJSONObject.Create;
  Input := TJSONArray.Create;
  for I := 0 to ATexts.Count - 1 do Input.Add(ATexts[I]);
  Req.Add('input', Input);
  if EmbedModel <> '' then Req.Add('model', EmbedModel);
  HTTP := TFPHTTPClient.Create(nil);
  Body := TStringStream.Create(Req.AsJSON);
  try
    HTTP.ConnectTimeout := 3000;
    HTTP.IOTimeout := 120000;
    HTTP.AddHeader('Content-Type', 'application/json');
    HTTP.RequestBody := Body;
    try
      Resp := HTTP.Post(EmbeddingsURL);
    except
      on E: Exception do begin AError := E.Message; Exit; end;
    end;
    if HTTP.ResponseStatusCode <> 200 then
    begin
      AError := 'HTTP ' + IntToStr(HTTP.ResponseStatusCode) + ': ' + Copy(Resp, 1, 200);
      Exit;
    end;
    try
      Data := GetJSON(Resp);
    except
      on E: Exception do begin AError := E.Message; Exit; end;
    end;
    if (Data is TJSONObject) and (TJSONObject(Data).Find('data') is TJSONArray) then
    begin
      AVectors := TJSONArray(TJSONObject(Data).Extract('data'));
      Result := AVectors.Count = ATexts.Count;
      if not Result then AError := 'Resposta de embeddings incompleta.';
    end
    else
      AError := 'Resposta de embeddings sem "data".';
    Data.Free;
  finally
    Body.Free;
    HTTP.Free;
    Req.Free;
  end;
end;

function ToVector(AItem: TJSONData): TJSONArray;
begin
  Result := nil;
  if (AItem is TJSONObject) and (TJSONObject(AItem).Find('embedding') is TJSONArray) then
    Result := TJSONArray(TJSONObject(AItem).Find('embedding'));
end;

function Cosine(const A, B: array of Single): Double;
var
  I: Integer;
  Dot, NA, NB: Double;
begin
  Result := 0;
  if (Length(A) = 0) or (Length(A) <> Length(B)) then Exit;
  Dot := 0; NA := 0; NB := 0;
  for I := 0 to High(A) do
  begin
    Dot := Dot + A[I] * B[I];
    NA := NA + A[I] * A[I];
    NB := NB + B[I] * B[I];
  end;
  if (NA > 0) and (NB > 0) then Result := Dot / (Sqrt(NA) * Sqrt(NB));
end;

{ Garante embeddings para os trechos indicados. False se o servidor não
  oferece embeddings (o resultado fica só com BM25). }
function EnsureEmbeddings(ACandidates: TList; out AError: string): Boolean;
var
  Batch: TStringList;
  Pending: TList;
  Vectors: TJSONArray;
  Vec: TJSONArray;
  I, J, K: Integer;
  Chunk: TSemChunk;
begin
  Result := False;
  AError := '';
  if (Trim(EmbedURL) = '') then begin AError := 'Sem servidor de embeddings.'; Exit; end;
  if EmbedUnavailableFor = EmbedURL then begin AError := 'Servidor sem embeddings.'; Exit; end;
  Pending := TList.Create;
  Batch := TStringList.Create;
  try
    for I := 0 to ACandidates.Count - 1 do
      if Length(TSemChunk(ACandidates[I]).Embedding) = 0 then
        Pending.Add(ACandidates[I]);
    I := 0;
    while I < Pending.Count do
    begin
      Batch.Clear;
      for J := I to Min(Pending.Count - 1, I + 15) do
        Batch.Add(Copy(TSemChunk(Pending[J]).Text, 1, 2000));
      if not RequestEmbeddings(Batch, Vectors, AError) then
      begin
        EmbedUnavailableFor := EmbedURL;
        Exit;
      end;
      try
        for J := 0 to Vectors.Count - 1 do
        begin
          Vec := ToVector(Vectors[J]);
          if Vec = nil then Continue;
          Chunk := TSemChunk(Pending[I + J]);
          SetLength(Chunk.Embedding, Vec.Count);
          for K := 0 to Vec.Count - 1 do
            Chunk.Embedding[K] := Vec.Floats[K];
        end;
      finally
        Vectors.Free;
      end;
      Inc(I, Batch.Count);
    end;
    Result := True;
  finally
    Batch.Free;
    Pending.Free;
  end;
end;

function MNoteAISemanticSearch(AParameters: TJSONObject; const ARoot: string;
  out AData: TJSONData; out ATruncated: Boolean; out AError: string): Boolean;
var
  Query, EmbedError, Method: string;
  QTokens: TStringList;
  Scores: array of Double;
  DocFreq: TStringList;
  I, J, K, N, MaxResults, Best, Idx: Integer;
  Chunk: TSemChunk;
  AvgLen, IDF, TF, Score, MaxBM: Double;
  Top: TList;
  QVec: TJSONArray;
  QItem: TJSONArray;
  QEmb: array of Single;
  QBatch: TStringList;
  Output, Item: TJSONObject;
  Results: TJSONArray;
  Used: array of Boolean;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AError := '';
  Query := Trim(PStr(AParameters, 'query', ''));
  if Query = '' then
  begin
    AError := 'query é obrigatório.';
    Exit;
  end;
  if (ARoot = '') or not DirectoryExists(ARoot) then
  begin
    AError := 'Nenhum projeto ativo.';
    Exit;
  end;
  MaxResults := PInt(AParameters, 'max_results', 8);
  if MaxResults < 1 then MaxResults := 1;
  if MaxResults > 20 then MaxResults := 20;
  IndexLock.Acquire;
  QTokens := TStringList.Create;
  DocFreq := TStringList.Create;
  Top := TList.Create;
  try
    if (IndexRoot <> ARoot) or PBool(AParameters, 'rebuild', False) or
      (IndexChunks.Count = 0) then
      BuildIndex(ARoot);
    N := IndexChunks.Count;
    if N = 0 then
    begin
      AError := 'Nenhum arquivo de texto indexável no projeto.';
      Exit;
    end;
    { BM25 }
    Tokenize(Query, QTokens);
    QTokens.Sorted := True;
    QTokens.Duplicates := dupIgnore;
    SetLength(Scores, N);
    AvgLen := 0;
    for I := 0 to N - 1 do
      AvgLen := AvgLen + TSemChunk(IndexChunks[I]).Tokens.Count;
    AvgLen := AvgLen / N;
    if AvgLen <= 0 then AvgLen := 1;
    for J := 0 to QTokens.Count - 1 do
    begin
      K := 0;
      for I := 0 to N - 1 do
        if TSemChunk(IndexChunks[I]).Tokens.IndexOf(QTokens[J]) >= 0 then Inc(K);
      if K = 0 then Continue;
      IDF := Ln(1 + (N - K + 0.5) / (K + 0.5));
      for I := 0 to N - 1 do
      begin
        Chunk := TSemChunk(IndexChunks[I]);
        TF := 0;
        for Idx := 0 to Chunk.Tokens.Count - 1 do
          if Chunk.Tokens[Idx] = QTokens[J] then TF := TF + 1;
        if TF > 0 then
          Scores[I] := Scores[I] + IDF * (TF * 2.2) /
            (TF + 1.2 * (0.25 + 0.75 * Chunk.Tokens.Count / AvgLen));
      end;
    end;
    MaxBM := 0;
    for I := 0 to N - 1 do
      if Scores[I] > MaxBM then MaxBM := Scores[I];
    if MaxBM > 0 then
      for I := 0 to N - 1 do Scores[I] := Scores[I] / MaxBM;
    Method := 'bm25';
    { Embeddings: reclassifica os 60 melhores do BM25 (ou os primeiros
      trechos, se o BM25 não achou nada). }
    SetLength(Used, N);
    for K := 0 to Min(N, 60) - 1 do
    begin
      Best := -1;
      for I := 0 to N - 1 do
        if not Used[I] and ((Best < 0) or (Scores[I] > Scores[Best])) then Best := I;
      if Best < 0 then Break;
      Used[Best] := True;
      Top.Add(IndexChunks[Best]);
    end;
    if EnsureEmbeddings(Top, EmbedError) then
    begin
      QBatch := TStringList.Create;
      try
        QBatch.Add(Query);
        if RequestEmbeddings(QBatch, QVec, EmbedError) then
        try
          QItem := ToVector(QVec[0]);
          if QItem <> nil then
          begin
            SetLength(QEmb, QItem.Count);
            for K := 0 to QItem.Count - 1 do QEmb[K] := QItem.Floats[K];
            Method := 'embeddings+bm25';
            for I := 0 to N - 1 do
              if Used[I] then
                Scores[I] := 0.7 * Cosine(QEmb, TSemChunk(IndexChunks[I]).Embedding) +
                  0.3 * Scores[I];
          end;
        finally
          QVec.Free;
        end;
      finally
        QBatch.Free;
      end;
    end;
    Output := TJSONObject.Create;
    Results := TJSONArray.Create;
    Output.Add('method', Method);
    if Method = 'bm25' then
      Output.Add('note', 'Busca por palavras (o servidor de IA não oferece embeddings; inicie o llama-server com --embeddings para busca semântica).');
    Output.Add('indexed_chunks', N);
    Output.Add('results', Results);
    for I := 0 to N - 1 do Used[I] := False;
    for K := 0 to MaxResults - 1 do
    begin
      Best := -1;
      for I := 0 to N - 1 do
        if not Used[I] and ((Best < 0) or (Scores[I] > Scores[Best])) then Best := I;
      if (Best < 0) or (Scores[Best] <= 0) then Break;
      Used[Best] := True;
      Chunk := TSemChunk(IndexChunks[Best]);
      Item := TJSONObject.Create;
      Item.Add('path', RelPath(ARoot, Chunk.FileName));
      Item.Add('start_line', Chunk.StartLine);
      Item.Add('end_line', Chunk.EndLine);
      Item.Add('score', Round(Scores[Best] * 1000) / 1000);
      Item.Add('snippet', Copy(Chunk.Text, 1, 1200));
      Results.Add(Item);
    end;
    AData := Output;
    Result := True;
  finally
    Top.Free;
    DocFreq.Free;
    QTokens.Free;
    IndexLock.Release;
  end;
end;

{ ------------------------------------------------------------------ diff }

function MNoteAIUnifiedDiff(const AOld, ANew, AName: string;
  AMaxLines: Integer): string;
var
  A, B: TStringList;
  N, M, I, J: Integer;
  LCS: array of array of Integer;
  Ops: TStringList; { ' x', '-x', '+x' }
  Out: TStringList;
  K, HunkStart, HunkEnd, Ctx: Integer;
  Changed: array of Boolean;
begin
  A := TStringList.Create;
  B := TStringList.Create;
  Ops := TStringList.Create;
  Out := TStringList.Create;
  try
    A.Text := AOld;
    B.Text := ANew;
    N := A.Count;
    M := B.Count;
    Out.Add('--- ' + AName + ' (atual)');
    Out.Add('+++ ' + AName + ' (proposto)');
    if Int64(N + 1) * Int64(M + 1) > 6000000 then
    begin
      { Arquivo grande demais para LCS: mostra o novo conteúdo resumido. }
      Out.Add(Format('@@ arquivo grande: %d → %d linhas @@', [N, M]));
      for I := 0 to Min(M, AMaxLines) - 1 do Out.Add('+' + B[I]);
      Exit(Out.Text);
    end;
    SetLength(LCS, N + 1, M + 1);
    for I := N - 1 downto 0 do
      for J := M - 1 downto 0 do
        if A[I] = B[J] then LCS[I][J] := LCS[I + 1][J + 1] + 1
        else LCS[I][J] := Max(LCS[I + 1][J], LCS[I][J + 1]);
    I := 0; J := 0;
    while (I < N) or (J < M) do
    begin
      if (I < N) and (J < M) and (A[I] = B[J]) then
      begin Ops.Add(' ' + A[I]); Inc(I); Inc(J); end
      else if (J < M) and ((I >= N) or (LCS[I][J + 1] >= LCS[I + 1][J])) then
      begin Ops.Add('+' + B[J]); Inc(J); end
      else
      begin Ops.Add('-' + A[I]); Inc(I); end;
    end;
    SetLength(LCS, 0);
    if Ops.Count = 0 then Exit(Out.Text);
    SetLength(Changed, Ops.Count);
    Ctx := 3;
    for K := 0 to Ops.Count - 1 do
      Changed[K] := (Ops[K] <> '') and (Ops[K][1] <> ' ');
    K := 0;
    while K < Ops.Count do
    begin
      if not Changed[K] then begin Inc(K); Continue; end;
      HunkStart := Max(0, K - Ctx);
      HunkEnd := K;
      while True do
      begin
        J := HunkEnd + 1;
        while (J < Ops.Count) and not Changed[J] and (J - HunkEnd <= 2 * Ctx) do Inc(J);
        if (J < Ops.Count) and Changed[J] then HunkEnd := J else Break;
      end;
      Out.Add('@@');
      for J := HunkStart to Min(Ops.Count - 1, HunkEnd + Ctx) do
        Out.Add(Ops[J]);
      K := HunkEnd + Ctx + 1;
      if Out.Count > AMaxLines then
      begin
        Out.Add('... (diff resumido)');
        Break;
      end;
    end;
    if Out.Count = 2 then Out.Add('(sem diferenças)');
    Result := Out.Text;
  finally
    Out.Free;
    Ops.Free;
    B.Free;
    A.Free;
  end;
end;

initialization
  WebDomains := TStringList.Create;
  WebDomains.CommaText := 'docs.python.org,wiki.freepascal.org,www.freepascal.org';
  IndexLock := TCriticalSection.Create;
  IndexChunks := TList.Create;

finalization
  ClearIndex;
  IndexChunks.Free;
  IndexLock.Free;
  WebDomains.Free;

end.
