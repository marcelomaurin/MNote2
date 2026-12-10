unit mnote_ai_actions;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Contnrs, fpjson, jsonparser, mnote_ai_types,
  mnote_process_service, aiagentsafety;

type
  TMNoteAIActionEffect = (aaeReadOnly, aaeBuildArtifact, aaeSourceWrite,
    aaeExternalWrite, aaeIDEState, aaeSystemChange);

  { TMNoteAIActionDescriptor }

  TMNoteAIActionDescriptor = class
  private
    FParameters: TStringList;
  public
    Name: string;
    Effect: TMNoteAIActionEffect;
    MaxOutputChars: Integer;
    RequiresConfirmation: Boolean;
    { Mesmo com "Sim para todos", pede confirmação a cada execução
      (sistema operacional, servidores remotos, SQL que altera dados). }
    AlwaysConfirm: Boolean;
    { core | database | system | remote: o catálogo enviado à IA traz só os
      grupos que o pedido parece precisar; os outros vêm por ListTools. }
    Group: string;
    Description: string;
    constructor Create(const AName: string; AEffect: TMNoteAIActionEffect;
      AMaxOutputChars: Integer; ARequiresConfirmation: Boolean);
    destructor Destroy; override;
    procedure AddParameter(const AName: string);
    function AcceptsParameter(const AName: string): Boolean;
    property Parameters: TStringList read FParameters;
  end;

  TMNoteAIActionConfirmEvent = function(Sender: TObject;
    ADescriptor: TMNoteAIActionDescriptor; AParameters: TJSONObject;
    out AReason: string): Boolean of object;
  TMNoteAIDictionaryEvent = function(Sender: TObject; out AJSON,
    AError: string): Boolean of object;
  TMNoteAIActionLogEvent = procedure(Sender: TObject;
    const ALogJSON: string) of object;
  { Comando executado pela IDE (thread da interface). Parâmetros e resultado
    trafegam como JSON em texto para não compartilhar objetos entre threads. }
  TMNoteAIIDECommandEvent = function(Sender: TObject; const ACommand,
    AParametersJSON: string; out AResultJSON, AError: string): Boolean of object;

  { TMNoteAIActionExecutor }

  TMNoteAIActionExecutor = class
  private
    FRootPath: string;
    FActions: TObjectList;
    FProcess: TMNoteProcessService;
    FSafety: TAIAgentSafety;
    FOnConfirm: TMNoteAIActionConfirmEvent;
    FOnGetDictionary: TMNoteAIDictionaryEvent;
    FOnLog: TMNoteAIActionLogEvent;
    FOnIDECommand: TMNoteAIIDECommandEvent;
    FLastErrorIsContract: Boolean;
    function FindAction(const AName: string): TMNoteAIActionDescriptor;
    function ParseRequest(const AJSON: string;
      out ADescriptor: TMNoteAIActionDescriptor;
      out AParameters: TJSONObject; out AData: TJSONData;
      out AError: string): Boolean;
    function RoleMayExecute(ARole: TMNoteAIRole;
      ADescriptor: TMNoteAIActionDescriptor): Boolean;
    function ResolveProjectFile(const AValue: string; out AFileName,
      AError: string): Boolean;
    function ExecuteReadFile(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ExecuteFileOutline(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ExecuteSearchProject(AParameters: TJSONObject;
      out AData: TJSONData; out ATruncated: Boolean;
      out AError: string): Boolean;
    function ExecuteListSymbols(AParameters: TJSONObject;
      out AData: TJSONData; out ATruncated: Boolean;
      out AError: string): Boolean;
    function ExecuteFindDefinition(AParameters: TJSONObject;
      out AData: TJSONData; out ATruncated: Boolean;
      out AError: string): Boolean;
    function ExecuteDependencyGraph(AParameters: TJSONObject;
      out AData: TJSONData; out ATruncated: Boolean;
      out AError: string): Boolean;
    function ExecuteBuildDiagnostics(AParameters: TJSONObject;
      out AData: TJSONData; out ATruncated: Boolean;
      out AError: string): Boolean;
    function ExecuteListProjectFiles(AParameters: TJSONObject;
      out AData: TJSONData; out ATruncated: Boolean;
      out AError: string): Boolean;
    function ExecuteGitLog(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ExecuteGitDiff(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ExecuteDictionary(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ExecuteSystemAction(const AName: string;
      AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string; out AHandled: Boolean): Boolean;
    function ExecuteReadAILog(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ExecuteCompile(AParameters: TJSONObject; out AData: TJSONData;
      out ATruncated: Boolean; out AError: string): Boolean;
    function ResolveWritablePath(const AValue: string; out AFileName,
      AError: string): Boolean;
    function ExecuteWriteFile(AParameters: TJSONObject; out AData: TJSONData;
      out AError: string): Boolean;
    function PrepareReplaceInFile(AParameters: TJSONObject;
      out AFileName, AText, AOldText, ANewText: string; out AFound: Integer;
      out AError: string): Boolean;
    function ExecuteReplaceInFile(AParameters: TJSONObject;
      out AData: TJSONData; out AError: string): Boolean;
    function ExecuteUpdateMemory(AParameters: TJSONObject;
      out AData: TJSONData; out AError: string): Boolean;
    function ExecuteCreateDirectory(AParameters: TJSONObject;
      out AData: TJSONData; out AError: string): Boolean;
    function ExecuteIDECommand(const ACommand: string;
      AParameters: TJSONObject; out AData: TJSONData;
      out AError: string): Boolean;
    procedure NotifyIDE(const ACommand: string; AParameters: TJSONObject);
    function LimitText(const AText: string; AMax: Integer;
      out ATruncated: Boolean): string;
    function ResultJSON(const AAction: string; ASuccess,
      ATruncated: Boolean; AData: TJSONData; const AError: string): string;
    procedure LogResult(const AAction: string; ARole: TMNoteAIRole;
      ASuccess, ATruncated: Boolean; const AError: string);
    procedure RegisterActions;
  public
    constructor Create(const ARootPath: string);
    destructor Destroy; override;
    function DescribeActions(AReadOnlyOnly: Boolean = False;
      const AGroups: string = '*'): string;
    { Catálogo enxuto: só os grupos que o texto do pedido indica. }
    function DescribeActionsFor(const ARequest: string;
      AReadOnlyOnly: Boolean = False): string;
    procedure SetRootPath(const ARootPath: string);
    function ActionIsReadOnly(const AName: string): Boolean;
    function ValidateRequestContract(const ARequestJSON: string;
      out AActionName, AError: string): Boolean;
    function ExecuteRequest(const ARequestJSON: string; ARole: TMNoteAIRole;
      out AResultJSON, AError: string): Boolean;
    procedure Cancel;
    { Para a prévia (diff): o arquivo como está e como ficará após o
      ReplaceInFile, com a mesma busca/normalização da execução real. }
    function PreviewReplaceInFile(AParameters: TJSONObject;
      out AFileName, ACurrent, AProposed, AError: string): Boolean;
    property RootPath: string read FRootPath;
    property Safety: TAIAgentSafety read FSafety;
    property OnConfirm: TMNoteAIActionConfirmEvent read FOnConfirm
      write FOnConfirm;
    property OnGetDictionary: TMNoteAIDictionaryEvent read FOnGetDictionary
      write FOnGetDictionary;
    property OnLog: TMNoteAIActionLogEvent read FOnLog write FOnLog;
    property OnIDECommand: TMNoteAIIDECommandEvent read FOnIDECommand
      write FOnIDECommand;
    property LastErrorIsContract: Boolean read FLastErrorIsContract;
  end;

function MNoteAIActionEffectName(AEffect: TMNoteAIActionEffect): string;
{ Grupos de ferramentas indicados pelo texto (sempre inclui core). }
function MNoteAISelectToolGroups(const AText: string): string;
{ Verdadeiro se o valor parece um caminho de exemplo inventado pela IA. }
function MNoteAIIsPlaceholderPath(const AValue: string): Boolean;

implementation

uses
  StrUtils, mnote_search_types, mnote_file_search_service,
  mnote_completion_types, mnote_pascal_symbol_parser, mnote_project_symbol_index,
  mnote_dependency_graph_service, aidependencygraph,
  mnote_git_read_service, mnote_build_service, mnote_diagnostics,
  mnote_ai_system_actions, mnote_ai_trace, mnote_ai_backup,
  mnote_ai_extra_actions;

function MNoteAISelectToolGroups(const AText: string): string;
var
  T: string;

  function Has(const AWords: array of string): Boolean;
  var
    I: Integer;
  begin
    Result := False;
    for I := Low(AWords) to High(AWords) do
      if Pos(AWords[I], T) > 0 then Exit(True);
  end;
  { Só o pedido digitado decide os grupos: o código-fonte e o resto do
    contexto (ex.: "consultar", "programa") ativavam banco e sistema à toa. }
  function UserRequest(const AFull: string): string;
  var
    Mark: string;
    P, E: Integer;
  begin
    Result := AFull;
    Mark := 'PEDIDO DO USUÁRIO:'#10;
    P := Pos(Mark, AFull);
    if P <= 0 then Exit;
    Result := Copy(AFull, P + Length(Mark), MaxInt);
    E := Pos(#10#10, Result);
    if E > 0 then Result := Copy(Result, 1, E - 1);
  end;
var
  ActiveMark: string;
begin
  T := LowerCase(UserRequest(AText));
  ActiveMark := 'ARQUIVO ATIVO NO EDITOR:';
  { Pedido sobre o arquivo aberto: catálogo enxuto ("edit") com as
    ferramentas de arquivo; o resto do núcleo vem por ListTools. Modelos
    locais pequenos se perdem com 60 ferramentas no prompt. }
  if (Pos(ActiveMark, AText) > 0) and not Has(['projeto', 'tarefa', 'task',
    'git', 'commit', 'branch', 'memória', 'memoria', 'plano', 'planej',
    'pasta', 'diretório', 'diretorio']) then
    Result := 'edit'
  else
    Result := 'core';
  if Has(['banco', 'database', 'sql', 'tabela', 'registro', 'select ',
    'insert', 'update ', 'delete ', 'dicion', 'conex', 'gráfico', 'grafico',
    'chart', 'export', 'csv', 'query', 'consulta', 'postgres', 'mysql',
    'mariadb', 'sqlite', 'firebird', 'oracle', 'sql server', 'mssql']) then
    Result := Result + ',database';
  if Has(['instal', 'desinstal', 'remov', 'programa', 'pacote', 'winget',
    'choco', 'scoop', 'pip ', 'npm', 'apt', 'comando', 'terminal', 'cmd',
    'powershell', 'sistema operacional', 'execut', 'rodar ', 'roda ',
    'atualiz']) then
    Result := Result + ',system';
  if Has(['servidor', 'remot', 'ssh', 'scp', 'sftp', 'host']) then
    Result := Result + ',remote';
  if Has(['http', 'www.', 'site', 'web', 'internet', 'documenta', 'docs',
    'pesquis', 'url']) then
    Result := Result + ',web';
end;

function MNoteAIIsPlaceholderPath(const AValue: string): Boolean;
var
  V: string;
begin
  V := LowerCase(StringReplace(AValue, '\', '/', [rfReplaceAll]));
  Result := (Pos('caminho/para', V) > 0) or (Pos('path/to', V) > 0) or
    (Pos('seunome', V) > 0) or (Pos('seu_usuario', V) > 0) or
    (Pos('seuusuario', V) > 0) or (Pos('seu-usuario', V) > 0) or
    (Pos('yourname', V) > 0) or (Pos('your_name', V) > 0) or
    (Pos('username/', V) > 0) or (Pos('<', V) > 0) or (Pos('>', V) > 0) or
    (Pos('exemplo/caminho', V) > 0) or (Pos('/caminho/', V) = 1);
end;

function MNoteAIActionEffectName(AEffect: TMNoteAIActionEffect): string;
begin
  case AEffect of
    aaeBuildArtifact: Result := 'build_artifact';
    aaeSourceWrite: Result := 'source_write';
    aaeExternalWrite: Result := 'external_write';
    aaeIDEState: Result := 'ide_state';
    aaeSystemChange: Result := 'system_change';
  else
    Result := 'read_only';
  end;
end;

function JSONString(AObject: TJSONObject; const AName,
  ADefault: string): string;
var
  Value: TJSONData;
begin
  Result := ADefault;
  if AObject = nil then Exit;
  Value := AObject.Find(AName);
  if (Value <> nil) and (Value.JSONType = jtString) then Result := Value.AsString;
end;

function JSONInteger(AObject: TJSONObject; const AName: string;
  ADefault: Integer): Integer;
var
  Value: TJSONData;
begin
  Result := ADefault;
  if AObject = nil then Exit;
  Value := AObject.Find(AName);
  if (Value <> nil) and (Value.JSONType = jtNumber) then Result := Value.AsInteger;
end;

function JSONBoolean(AObject: TJSONObject; const AName: string;
  ADefault: Boolean): Boolean;
var
  Value: TJSONData;
begin
  Result := ADefault;
  if AObject = nil then Exit;
  Value := AObject.Find(AName);
  if (Value <> nil) and (Value.JSONType = jtBoolean) then Result := Value.AsBoolean;
end;

function IsAllowedExtension(const AFileName: string): Boolean;
var
  Ext: string;
begin
  Ext := LowerCase(ExtractFileExt(AFileName));
  Result := (Ext = '.pas') or (Ext = '.pp') or (Ext = '.inc') or (Ext = '.lpr') or
    (Ext = '.lpi') or (Ext = '.lpk') or (Ext = '.json') or (Ext = '.md') or
    (Ext = '.txt') or (Ext = '.sql') or (Ext = '.py') or (Ext = '.c') or
    (Ext = '.h') or (Ext = '.cpp') or (Ext = '.ini') or (Ext = '.cfg') or
    (Ext = '.xml') or (Ext = '.yml') or (Ext = '.yaml') or (Ext = '.sh') or
    (Ext = '.lfm') or (Ext = '.html') or (Ext = '.htm') or (Ext = '.css') or
    (Ext = '.js') or (Ext = '.ts') or (Ext = '.java') or (Ext = '.cs') or
    (Ext = '.php') or (Ext = '.go') or (Ext = '.rs') or (Ext = '.hpp') or
    (Ext = '.bat') or (Ext = '.csv') or (Ext = '.toml') or (Ext = '.dpr') or
    (Ext = '.dfm') or (Ext = '.mnoteproj');
end;

function IsSensitivePath(const AFileName: string): Boolean;
var
  Value, BaseName, Extension: string;
begin
  Value := LowerCase(StringReplace(AFileName, '\', '/', [rfReplaceAll]));
  BaseName := LowerCase(ExtractFileName(AFileName));
  Extension := LowerCase(ExtractFileExt(AFileName));
  Result := (Pos('/.git/', '/' + Value + '/') > 0) or
    (BaseName = '.env') or AnsiStartsStr('.env.', BaseName) or
    (Pos('credential', BaseName) > 0) or (Pos('secret', BaseName) > 0) or
    (BaseName = 'id_rsa') or (BaseName = 'id_ed25519') or
    (Extension = '.key') or (Extension = '.pfx') or
    (Extension = '.p12') or (Extension = '.pem');
end;

function HasSymbolicPathPart(const ARoot, AFileName: string): Boolean;
var
  RelativeName, CurrentName: string;
  Parts: TStringList;
  I, Attributes: Integer;
begin
  Result := False;
  RelativeName := Copy(AFileName,
    Length(IncludeTrailingPathDelimiter(ARoot)) + 1, MaxInt);
  RelativeName := StringReplace(RelativeName, '\', '/', [rfReplaceAll]);
  Parts := TStringList.Create;
  try
    Parts.StrictDelimiter := True;
    Parts.Delimiter := '/';
    Parts.DelimitedText := RelativeName;
    CurrentName := ExcludeTrailingPathDelimiter(ARoot);
    for I := 0 to Parts.Count - 1 do
    begin
      if Parts[I] = '' then Continue;
      CurrentName := IncludeTrailingPathDelimiter(CurrentName) + Parts[I];
      Attributes := FileGetAttr(CurrentName);
      {$IF declared(faSymLink)}
      if (Attributes <> -1) and ((Attributes and faSymLink) <> 0) then
        Exit(True);
      {$ENDIF}
    end;
  finally
    Parts.Free;
  end;
end;

function ExistingFileSize(const AFileName: string): Int64;
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    Result := Stream.Size;
  finally
    Stream.Free;
  end;
end;

function LoadFileBytes(const AFileName: string): string;
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    if Stream.Size > MaxInt then
      raise Exception.Create('O arquivo é grande demais para leitura.');
    SetLength(Result, Stream.Size);
    if Stream.Size > 0 then Stream.ReadBuffer(Result[1], Stream.Size);
  finally
    Stream.Free;
  end;
end;

function RawLineCount(const AText: string): Integer;
var
  I: Integer;
begin
  if AText = '' then Exit(0);
  Result := 0;
  for I := 1 to Length(AText) do
    if AText[I] = #10 then Inc(Result);
  if AText[Length(AText)] <> #10 then Inc(Result);
end;

function RawLineStart(const AText: string; ALine: Integer): Integer;
var
  I, CurrentLine: Integer;
begin
  if ALine <= 1 then Exit(1);
  CurrentLine := 1;
  for I := 1 to Length(AText) do
    if AText[I] = #10 then
    begin
      Inc(CurrentLine);
      if CurrentLine = ALine then Exit(I + 1);
    end;
  Result := Length(AText) + 1;
end;

function RawLineEnd(const AText: string; ALine: Integer): Integer;
var
  I, CurrentLine: Integer;
begin
  CurrentLine := 1;
  for I := 1 to Length(AText) do
    if AText[I] = #10 then
    begin
      if CurrentLine = ALine then Exit(I);
      Inc(CurrentLine);
    end;
  Result := Length(AText);
end;

function RawLineAt(const AText: string; APosition: Integer): Integer;
var
  I, LastPosition: Integer;
begin
  if AText = '' then Exit(0);
  LastPosition := APosition;
  if LastPosition < 1 then LastPosition := 1;
  if LastPosition > Length(AText) then LastPosition := Length(AText);
  Result := 1;
  for I := 1 to LastPosition - 1 do
    if AText[I] = #10 then Inc(Result);
end;

constructor TMNoteAIActionDescriptor.Create(const AName: string;
  AEffect: TMNoteAIActionEffect; AMaxOutputChars: Integer;
  ARequiresConfirmation: Boolean);
begin
  inherited Create;
  Name := AName;
  Effect := AEffect;
  MaxOutputChars := AMaxOutputChars;
  RequiresConfirmation := ARequiresConfirmation;
  FParameters := TStringList.Create;
  FParameters.CaseSensitive := False;
  FParameters.Sorted := True;
  FParameters.Duplicates := dupIgnore;
end;

destructor TMNoteAIActionDescriptor.Destroy;
begin
  FParameters.Free;
  inherited Destroy;
end;

procedure TMNoteAIActionDescriptor.AddParameter(const AName: string);
begin
  FParameters.Add(AName);
end;

function TMNoteAIActionDescriptor.AcceptsParameter(
  const AName: string): Boolean;
begin
  Result := FParameters.IndexOf(AName) >= 0;
end;

constructor TMNoteAIActionExecutor.Create(const ARootPath: string);
begin
  inherited Create;
  FRootPath := ExcludeTrailingPathDelimiter(ExpandFileName(ARootPath));
  FActions := TObjectList.Create(True);
  FProcess := TMNoteProcessService.Create;
  FSafety := TAIAgentSafety.Create(nil);
  FSafety.Enabled := True;
  FSafety.SimulationMode := False;
  { Escrita e mutação de estado ficam liberadas no módulo de segurança; o
    controle é feito por ação (confirmação do usuário, raiz do projeto,
    extensões e arquivos sensíveis). }
  FSafety.ReadOnlyMode := False;
  FSafety.AllowFileWrite := True;
  FSafety.AllowProcessExec := True;
  FSafety.AllowNetwork := False;
  FSafety.RequireConfirmation := False;
  FSafety.SafeBasePath := FRootPath;
  RegisterActions;
end;

destructor TMNoteAIActionExecutor.Destroy;
begin
  FSafety.Free;
  FProcess.Free;
  FActions.Free;
  inherited Destroy;
end;

procedure TMNoteAIActionExecutor.RegisterActions;
var
  Action: TMNoteAIActionDescriptor;
  I: Integer;
begin
  Action := TMNoteAIActionDescriptor.Create('ReadFile', aaeReadOnly,
    20000, False);
  Action.Description := 'Lê um arquivo do projeto (caminho relativo à raiz).';
  Action.AddParameter('path');
  Action.AddParameter('max_chars');
  Action.AddParameter('start_line');
  Action.AddParameter('end_line');
  Action.AddParameter('offset_chars');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('FileOutline', aaeReadOnly,
    16000, False);
  Action.AddParameter('path');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('SearchProject', aaeReadOnly,
    16000, False);
  Action.AddParameter('query');
  Action.AddParameter('include');
  Action.AddParameter('exclude');
  Action.AddParameter('regex');
  Action.AddParameter('match_case');
  Action.AddParameter('whole_word');
  Action.AddParameter('max_results');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ListSymbols', aaeReadOnly,
    16000, False);
  Action.AddParameter('max_results');
  Action.AddParameter('name_contains');
  Action.AddParameter('kind');
  Action.AddParameter('path_contains');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('FindDefinition', aaeReadOnly,
    16000, False);
  Action.AddParameter('name');
  Action.AddParameter('max_results');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DependencyGraph', aaeReadOnly,
    20000, False);
  Action.AddParameter('unit_name');
  Action.AddParameter('direction');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('BuildDiagnostics', aaeReadOnly,
    20000, False);
  Action.AddParameter('severity');
  Action.AddParameter('path_contains');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ListProjectFiles', aaeReadOnly,
    20000, False);
  Action.AddParameter('include');
  Action.AddParameter('exclude');
  Action.AddParameter('max_results');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('GitLog', aaeReadOnly,
    12000, False);
  Action.AddParameter('count');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('GitDiff', aaeReadOnly,
    24000, False);
  Action.AddParameter('commit');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBDictionary', aaeReadOnly,
    24000, False);
  Action.Description := 'Dicionário de dados do banco (tabelas, colunas, chaves, relacionamentos). Com connection = gera ao vivo pelo perfil (PostgreSQL/SQLite); sem connection = usa o dicionário já gerado ou a conexão ativa do MQuery2. open_in_editor=true abre o dicionário numa aba.';
  Action.AddParameter('connection');
  Action.AddParameter('open_in_editor');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('Compile', aaeBuildArtifact,
    30000, True);
  Action.Description := 'Compila o projeto ativo (.lpi via lazbuild ou perfil .mnote/build.json) e devolve erros com arquivo/linha.';
  Action.AddParameter('rebuild');
  FActions.Add(Action);

  { ---- Escrita de fontes ---- }
  Action := TMNoteAIActionDescriptor.Create('WriteFile', aaeSourceWrite,
    4000, True);
  Action.Description := 'Cria ou sobrescreve um arquivo de texto dentro do projeto com o conteúdo COMPLETO informado. overwrite=true para substituir arquivo existente; open_in_editor=true abre no editor.';
  Action.AddParameter('path');
  Action.AddParameter('content');
  Action.AddParameter('overwrite');
  Action.AddParameter('open_in_editor');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ReplaceInFile', aaeSourceWrite,
    4000, True);
  Action.Description := 'Preenche/altera um trecho de um arquivo: troca old_text (texto exato existente) por new_text. expected_count = ocorrências esperadas (padrão 1).';
  Action.AddParameter('path');
  Action.AddParameter('old_text');
  Action.AddParameter('new_text');
  Action.AddParameter('expected_count');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('CreateDirectory', aaeSourceWrite,
    2000, False);
  Action.Description := 'Cria uma pasta (e subpastas) dentro do projeto.';
  Action.AddParameter('path');
  FActions.Add(Action);

  { ---- IDE ---- }
  Action := TMNoteAIActionDescriptor.Create('OpenInEditor', aaeIDEState,
    2000, False);
  Action.Description := 'Abre um arquivo do projeto no editor do MNote2, opcionalmente na linha informada.';
  Action.AddParameter('path');
  Action.AddParameter('line');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ProjectInfo', aaeReadOnly,
    8000, False);
  Action.Description := 'Informa o projeto ativo no MNote2 (nome, raiz, tipo, arquivo ativo, abas abertas, quantidade de tarefas).';
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('CreateProject', aaeSourceWrite,
    6000, True);
  Action.Description := 'Cria um novo projeto MNote2 (pasta + .mnoteproj.json) e o torna o projeto ativo. template: empty | lazarus_console | lazarus_gui | python. location = pasta onde criar (padrão: pasta padrão do MNote2).';
  Action.AddParameter('name');
  Action.AddParameter('location');
  Action.AddParameter('description');
  Action.AddParameter('template');
  FActions.Add(Action);

  { ---- Tarefas ---- }
  Action := TMNoteAIActionDescriptor.Create('ListTasks', aaeReadOnly,
    20000, False);
  Action.Description := 'Lista as tarefas do projeto ativo (id, título, status, nível, pai). status filtra opcionalmente.';
  Action.AddParameter('status');
  Action.AddParameter('max_results');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('CreateTask', aaeIDEState,
    4000, False);
  Action.Description := 'Cria uma tarefa no painel Tasks do projeto ativo. Informe parent_id para criá-la como subtarefa. files_affected = lista de caminhos relativos.';
  Action.AddParameter('title');
  Action.AddParameter('description');
  Action.AddParameter('acceptance_criteria');
  Action.AddParameter('priority');
  Action.AddParameter('estimated_hours');
  Action.AddParameter('files_affected');
  Action.AddParameter('notes');
  Action.AddParameter('parent_id');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('CreateSubtask', aaeIDEState,
    4000, False);
  Action.Description := 'Cria uma subtarefa abaixo da tarefa parent_id (obrigatório).';
  Action.AddParameter('parent_id');
  Action.AddParameter('title');
  Action.AddParameter('description');
  Action.AddParameter('acceptance_criteria');
  Action.AddParameter('priority');
  Action.AddParameter('estimated_hours');
  Action.AddParameter('files_affected');
  Action.AddParameter('notes');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('UpdateTask', aaeIDEState,
    4000, False);
  Action.Description := 'Atualiza campos de uma tarefa existente. status: draft | confirmed | in_progress | review | completed | blocked | canceled.';
  Action.AddParameter('id');
  Action.AddParameter('title');
  Action.AddParameter('description');
  Action.AddParameter('acceptance_criteria');
  Action.AddParameter('status');
  Action.AddParameter('progress_percent');
  Action.AddParameter('notes');
  Action.AddParameter('files_affected');
  FActions.Add(Action);

  { ---- Interação com o usuário e descoberta de ferramentas ---- }
  Action := TMNoteAIActionDescriptor.Create('ChooseFolder', aaeIDEState, 2000, False);
  Action.Description := 'Abre a janela para o USUÁRIO escolher uma pasta e devolve o caminho escolhido. Use quando o usuário quiser escolher onde gravar ou quando não souber o caminho.';
  Action.AddParameter('title');
  Action.AddParameter('initial_dir');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('AskUser', aaeIDEState, 4000, False);
  Action.Description := 'Faz uma pergunta ao usuário e devolve a resposta (options = lista opcional de opções). Use em vez de inventar nomes, caminhos ou valores.';
  Action.AddParameter('question');
  Action.AddParameter('default');
  Action.AddParameter('options');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ListTools', aaeReadOnly, 16000, False);
  Action.Description := 'Mostra ferramentas de outro grupo: database (bancos de dados), system (comandos, instalar programas), remote (servidores SSH).';
  Action.AddParameter('group');
  FActions.Add(Action);

  { ---- IDE: salvar, abrir, histórico, saídas, log ---- }
  Action := TMNoteAIActionDescriptor.Create('SaveAll', aaeIDEState, 2000, False);
  Action.Description := 'Salva todos os arquivos abertos no editor e o projeto ativo.';
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('SaveProject', aaeIDEState, 2000, False);
  Action.Description := 'Salva o projeto MNote2 ativo (.mnoteproj.json: tarefas e metadados).';
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('OpenProject', aaeIDEState, 4000, True);
  Action.Description := 'Abre/carrega um projeto no MNote2 e o torna ativo. project_path = .mnoteproj.json, .lpi, .lpr ou pasta.';
  Action.AddParameter('project_path');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ReadHistory', aaeReadOnly, 20000, False);
  Action.Description := 'Lê o histórico realizado: kind = questions (perguntas feitas à IA), chat (histórico de conversa do arquivo ativo) ou session (passos do último pedido da IA).';
  Action.AddParameter('kind');
  Action.AddParameter('max_chars');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ReadOutput', aaeReadOnly, 20000, False);
  Action.Description := 'Lê um canal do painel Output: build (informações de compilação), ai, search, database, python, agent, log. tail = últimos caracteres (padrão 12000).';
  Action.AddParameter('channel');
  Action.AddParameter('tail');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ReadAILog', aaeReadOnly, 20000, False);
  Action.Description := 'Lê o log interno da IA (aba Log): últimas entradas, com filtro opcional por texto.';
  Action.AddParameter('max_entries');
  Action.AddParameter('filter');
  FActions.Add(Action);

  { ---- Sistema operacional ---- }
  Action := TMNoteAIActionDescriptor.Create('RunCommand', aaeSystemChange, 20000, True);
  Action.AlwaysConfirm := True;
  Action.Description := {$IFDEF WINDOWS}'Executa um comando no sistema operacional (cmd.exe /c) e devolve saída e código de retorno. working_dir padrão = raiz do projeto.'{$ELSE}'Executa um comando no sistema operacional (/bin/sh -c) e devolve saída e código de retorno. working_dir padrão = raiz do projeto.'{$ENDIF};
  Action.AddParameter('command');
  Action.AddParameter('working_dir');
  Action.AddParameter('timeout_seconds');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('InstallProgram', aaeSystemChange, 16000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Instala um programa/pacote. manager: winget (padrão no Windows; package = Id, ex. Git.Git), choco, scoop, pip, npm, apt, dnf. Use SearchProgram antes para achar o Id.';
  Action.AddParameter('package');
  Action.AddParameter('manager');
  Action.AddParameter('version');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('UninstallProgram', aaeSystemChange, 16000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Remove um programa/pacote instalado (mesmos gerenciadores de InstallProgram).';
  Action.AddParameter('package');
  Action.AddParameter('manager');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('UpgradeProgram', aaeSystemChange, 16000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Atualiza/modifica a versão de um programa (package vazio = atualizar todos).';
  Action.AddParameter('package');
  Action.AddParameter('manager');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('SearchProgram', aaeReadOnly, 16000, False);
  Action.Description := 'Pesquisa pacotes disponíveis no gerenciador (winget search etc.).';
  Action.AddParameter('package');
  Action.AddParameter('manager');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ListInstalledPrograms', aaeReadOnly, 16000, False);
  Action.Description := 'Lista programas instalados (package filtra opcionalmente).';
  Action.AddParameter('package');
  Action.AddParameter('manager');
  FActions.Add(Action);

  { ---- Banco de dados ---- }
  Action := TMNoteAIActionDescriptor.Create('DBConnections', aaeReadOnly, 8000, False);
  Action.Description := 'Lista os perfis de conexão de banco disponíveis para a IA (sem senhas).';
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBSaveConnection', aaeSystemChange, 4000, True);
  Action.Description := 'Cria/atualiza um perfil de conexão (configuração de acesso). protocol: postgresql | mysql | sqlite | mssql | firebird | oracle. No SQLite, database = caminho do arquivo.';
  Action.AddParameter('name');
  Action.AddParameter('protocol');
  Action.AddParameter('host');
  Action.AddParameter('port');
  Action.AddParameter('database');
  Action.AddParameter('user');
  Action.AddParameter('password');
  Action.AddParameter('library_location');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBDeleteConnection', aaeSystemChange, 2000, True);
  Action.Description := 'Remove um perfil de conexão.';
  Action.AddParameter('name');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBTestConnection', aaeReadOnly, 4000, False);
  Action.Description := 'Testa a conexão de um perfil.';
  Action.AddParameter('connection');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBCreateDatabase', aaeSystemChange, 4000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Cria um banco de dados no servidor do perfil (PostgreSQL, MySQL, SQL Server) ou um arquivo SQLite.';
  Action.AddParameter('connection');
  Action.AddParameter('database');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBListTables', aaeReadOnly, 16000, False);
  Action.Description := 'Lista tabelas do banco do perfil (pattern opcional, ex. cli%).';
  Action.AddParameter('connection');
  Action.AddParameter('pattern');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBQuery', aaeReadOnly, 24000, False);
  Action.Description := 'Busca dados: executa UMA consulta de leitura (SELECT/WITH/SHOW/EXPLAIN/PRAGMA) e devolve as linhas (max_rows padrão 100, máx. 1000).';
  Action.AddParameter('connection');
  Action.AddParameter('sql');
  Action.AddParameter('max_rows');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBExecute', aaeSystemChange, 4000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Executa SQL que altera o banco: CREATE/ALTER/DROP TABLE, INSERT, UPDATE, DELETE, CREATE USER/GRANT. script=true executa várias instruções separadas por ";".';
  Action.AddParameter('connection');
  Action.AddParameter('sql');
  Action.AddParameter('script');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBExport', aaeSourceWrite, 4000, True);
  Action.Description := 'Exporta o resultado de um SELECT para arquivo dentro do projeto. format: csv (separador ;) ou json.';
  Action.AddParameter('connection');
  Action.AddParameter('sql');
  Action.AddParameter('path');
  Action.AddParameter('format');
  Action.AddParameter('max_rows');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('DBChart', aaeIDEState, 4000, False);
  Action.Description := 'Gera um gráfico com a ferramenta de gráficos do MNote2 a partir de um SELECT e o mostra numa janela. chart_type: bar | horizontal_bar | line | pie | donut | area | scatter | map. category/value = colunas; aggregate: sum | count | avg | max | min. save_path (opcional) = PNG dentro do projeto.';
  Action.AddParameter('connection');
  Action.AddParameter('sql');
  Action.AddParameter('chart_type');
  Action.AddParameter('category');
  Action.AddParameter('value');
  Action.AddParameter('aggregate');
  Action.AddParameter('title');
  Action.AddParameter('save_path');
  FActions.Add(Action);

  { ---- Servidores remotos (perfis do Gerenciador SSH) ---- }
  Action := TMNoteAIActionDescriptor.Create('RemoteServers', aaeReadOnly, 6000, False);
  Action.Description := 'Lista os servidores remotos cadastrados no Gerenciador SSH do MNote2 (sem senhas).';
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RemoteExec', aaeSystemChange, 20000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Executa um comando no servidor remoto via SSH. server = nome do perfil.';
  Action.AddParameter('server');
  Action.AddParameter('command');
  Action.AddParameter('working_dir');
  Action.AddParameter('timeout_seconds');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RemoteListDir', aaeReadOnly, 16000, False);
  Action.Description := 'Lista uma pasta do servidor remoto (ls -la). Caminho relativo usa a pasta remota do perfil.';
  Action.AddParameter('server');
  Action.AddParameter('path');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RemoteReadFile', aaeReadOnly, 20000, False);
  Action.Description := 'Lê um arquivo do servidor remoto.';
  Action.AddParameter('server');
  Action.AddParameter('path');
  Action.AddParameter('max_chars');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RemoteWriteFile', aaeSystemChange, 4000, True);
  Action.Description := 'Cria ou sobrescreve um arquivo no servidor remoto com o conteúdo COMPLETO (cria as pastas que faltarem).';
  Action.AddParameter('server');
  Action.AddParameter('path');
  Action.AddParameter('content');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RemoteReplaceInFile', aaeSystemChange, 4000, True);
  Action.Description := 'Edita um arquivo remoto trocando old_text (trecho exato) por new_text.';
  Action.AddParameter('server');
  Action.AddParameter('path');
  Action.AddParameter('old_text');
  Action.AddParameter('new_text');
  Action.AddParameter('expected_count');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RemoteCreateDirectory', aaeSystemChange, 2000, True);
  Action.Description := 'Cria uma pasta (e subpastas) no servidor remoto.';
  Action.AddParameter('server');
  Action.AddParameter('path');
  FActions.Add(Action);

  { ---- Executar, testar, Git, memória, plano, web, busca semântica ---- }
  Action := TMNoteAIActionDescriptor.Create('RunProject', aaeBuildArtifact, 20000, True);
  Action.Description := 'Executa o programa do projeto e devolve a saída. file = arquivo principal (padrão: detecta main.py / .lpi compilado); args; input = texto enviado ao teclado (use \n entre linhas, ex. "2\n3\n+"); timeout_seconds (padrão 60). Use depois de criar/alterar o código para conferir se funciona.';
  Action.AddParameter('file');
  Action.AddParameter('args');
  Action.AddParameter('input');
  Action.AddParameter('command');
  Action.AddParameter('timeout_seconds');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('RunTests', aaeBuildArtifact, 20000, True);
  Action.Description := 'Executa os testes do projeto (detecta pytest/unittest, npm, cargo, go, make ou .lpi de testes) e devolve o resultado. framework/command opcionais.';
  Action.AddParameter('framework');
  Action.AddParameter('command');
  Action.AddParameter('timeout_seconds');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('GitStatus', aaeReadOnly, 20000, False);
  Action.Description := 'Mostra o estado do Git do projeto (branch, arquivos alterados, resumo do diff). diff=true inclui o diff completo.';
  Action.AddParameter('diff');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('GitCommit', aaeSourceWrite, 8000, True);
  Action.Description := 'Faz commit no repositório Git do projeto. message obrigatório; files = lista de arquivos (padrão: todos os alterados).';
  Action.AddParameter('message');
  Action.AddParameter('files');
  Action.AddParameter('add_all');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('GitBranch', aaeSourceWrite, 8000, True);
  Action.Description := 'Lista branches (name vazio), cria uma branch (create=true, checkout=true) ou troca de branch (create=false).';
  Action.AddParameter('name');
  Action.AddParameter('create');
  Action.AddParameter('checkout');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ReadProjectMemory', aaeReadOnly, 20000, False);
  Action.Description := 'Lê a memória do projeto (MNOTE.md na raiz): convenções, comandos de build, decisões.';
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('UpdateProjectMemory', aaeSourceWrite, 4000, False);
  Action.Description := 'Grava na memória do projeto (MNOTE.md). mode: append (padrão, acrescenta content) ou replace (substitui tudo). Registre convenções, comandos e decisões úteis para as próximas conversas.';
  Action.AddParameter('content');
  Action.AddParameter('mode');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('ProposePlan', aaeIDEState, 4000, False);
  Action.Description := 'Mostra ao usuário o plano (steps = lista de passos) antes de uma tarefa longa (vários arquivos ou etapas) e devolve approved=true ou o ajuste pedido (feedback).';
  Action.AddParameter('summary');
  Action.AddParameter('steps');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('PlanTasks', aaeIDEState, 4000, False);
  Action.Description := 'Fatia um pedido grande (vários arquivos/etapas, ex. criar um projeto) em tarefas que o MNote2 executa e VALIDA em ordem. tasks = [{"title","description" (o que fazer, claro e específico),"acceptance_criteria","validation" (como comprovar),"validation_command" (opcional),"files_affected":[...],"subtasks":[...]}]. Inclua uma tarefa de testes automatizados. Precisa de projeto aberto (CreateProject antes). Pedido simples: faça direto, sem PlanTasks.';
  Action.AddParameter('objective');
  Action.AddParameter('tasks');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('SemanticSearch', aaeReadOnly, 16000, False);
  Action.Description := 'Procura no projeto os trechos de código mais relacionados a uma pergunta em linguagem natural (ex. "onde é calculado o desconto?"). Devolve arquivo, linhas e trecho.';
  Action.AddParameter('query');
  Action.AddParameter('max_results');
  Action.AddParameter('rebuild');
  FActions.Add(Action);

  Action := TMNoteAIActionDescriptor.Create('WebFetch', aaeReadOnly, 16000, True);
  Action.AlwaysConfirm := True;
  Action.Description := 'Busca uma página de documentação na web (somente domínios liberados) e devolve o texto. url obrigatório; max_chars opcional.';
  Action.AddParameter('url');
  Action.AddParameter('max_chars');
  FActions.Add(Action);

  { Catálogo de capacidades do módulo de segurança (fail-closed): toda ação
    precisa estar registrada, senão é recusada. }
  for I := 0 to FActions.Count - 1 do
  begin
    Action := TMNoteAIActionDescriptor(FActions[I]);
    if (Pos('DB', Action.Name) = 1) then Action.Group := 'database'
    else if Pos('Remote', Action.Name) = 1 then Action.Group := 'remote'
    else if SameText(Action.Name, 'RunCommand') or
      (Pos('Program', Action.Name) > 0) then Action.Group := 'system'
    else if SameText(Action.Name, 'WebFetch') then Action.Group := 'web'
    else Action.Group := 'core';
  end;
  RegisterActionCapability('ChooseFolder', [acStateMutation]);
  RegisterActionCapability('AskUser', [acStateMutation]);
  RegisterActionCapability('ListTools', [acFileRead]);
  RegisterActionCapability('ReadFile', [acFileRead]);
  RegisterActionCapability('FileOutline', [acFileRead]);
  RegisterActionCapability('SearchProject', [acFileRead]);
  RegisterActionCapability('ListSymbols', [acFileRead]);
  RegisterActionCapability('FindDefinition', [acFileRead]);
  RegisterActionCapability('DependencyGraph', [acFileRead]);
  RegisterActionCapability('BuildDiagnostics', [acFileRead]);
  RegisterActionCapability('ListProjectFiles', [acFileRead]);
  RegisterActionCapability('GitLog', [acFileRead]);
  RegisterActionCapability('GitDiff', [acFileRead]);
  RegisterActionCapability('DBDictionary', [acFileRead]);
  RegisterActionCapability('Compile', [acProcessExec]);
  RegisterActionCapability('WriteFile', [acFileWrite]);
  RegisterActionCapability('ReplaceInFile', [acFileRead, acFileWrite]);
  RegisterActionCapability('CreateDirectory', [acFileWrite]);
  RegisterActionCapability('OpenInEditor', [acStateMutation]);
  RegisterActionCapability('ProjectInfo', [acFileRead]);
  RegisterActionCapability('CreateProject', [acFileWrite, acStateMutation]);
  RegisterActionCapability('ListTasks', [acFileRead]);
  RegisterActionCapability('CreateTask', [acStateMutation]);
  RegisterActionCapability('CreateSubtask', [acStateMutation]);
  RegisterActionCapability('UpdateTask', [acStateMutation]);
  RegisterActionCapability('SaveAll', [acFileWrite, acStateMutation]);
  RegisterActionCapability('SaveProject', [acFileWrite, acStateMutation]);
  RegisterActionCapability('OpenProject', [acFileRead, acStateMutation]);
  RegisterActionCapability('ReadHistory', [acFileRead]);
  RegisterActionCapability('ReadOutput', [acFileRead]);
  RegisterActionCapability('ReadAILog', [acFileRead]);
  RegisterActionCapability('RunCommand', [acProcessExec, acStateMutation]);
  RegisterActionCapability('InstallProgram', [acProcessExec, acStateMutation]);
  RegisterActionCapability('UninstallProgram', [acProcessExec, acStateMutation]);
  RegisterActionCapability('UpgradeProgram', [acProcessExec, acStateMutation]);
  RegisterActionCapability('SearchProgram', [acProcessExec]);
  RegisterActionCapability('ListInstalledPrograms', [acProcessExec]);
  RegisterActionCapability('DBConnections', [acFileRead]);
  RegisterActionCapability('DBSaveConnection', [acFileWrite, acStateMutation]);
  RegisterActionCapability('DBDeleteConnection', [acFileWrite, acStateMutation]);
  RegisterActionCapability('DBTestConnection', [acFileRead]);
  RegisterActionCapability('DBCreateDatabase', [acStateMutation]);
  RegisterActionCapability('DBListTables', [acFileRead]);
  RegisterActionCapability('DBQuery', [acFileRead]);
  RegisterActionCapability('DBExecute', [acStateMutation]);
  RegisterActionCapability('DBExport', [acFileRead, acFileWrite]);
  RegisterActionCapability('DBChart', [acFileRead, acStateMutation]);
  RegisterActionCapability('RemoteServers', [acFileRead]);
  RegisterActionCapability('RemoteExec', [acProcessExec, acStateMutation]);
  RegisterActionCapability('RemoteListDir', [acProcessExec]);
  RegisterActionCapability('RemoteReadFile', [acProcessExec]);
  RegisterActionCapability('RemoteWriteFile', [acProcessExec, acStateMutation]);
  RegisterActionCapability('RemoteReplaceInFile', [acProcessExec, acStateMutation]);
  RegisterActionCapability('RemoteCreateDirectory', [acProcessExec, acStateMutation]);
  RegisterActionCapability('RunProject', [acProcessExec]);
  RegisterActionCapability('RunTests', [acProcessExec]);
  RegisterActionCapability('GitStatus', [acProcessExec, acFileRead]);
  RegisterActionCapability('GitCommit', [acProcessExec, acStateMutation]);
  RegisterActionCapability('GitBranch', [acProcessExec, acStateMutation]);
  RegisterActionCapability('ReadProjectMemory', [acFileRead]);
  RegisterActionCapability('UpdateProjectMemory', [acFileWrite]);
  RegisterActionCapability('ProposePlan', [acStateMutation]);
  RegisterActionCapability('PlanTasks', [acStateMutation]);
  RegisterActionCapability('SemanticSearch', [acFileRead]);
  { WebFetch: protegido pela lista de domínios liberados e confirmação. }
  RegisterActionCapability('WebFetch', [acFileRead]);

  FSafety.AllowedActions.Clear;
  for I := 0 to FActions.Count - 1 do
    FSafety.AllowedActions.Add(TMNoteAIActionDescriptor(FActions[I]).Name);
end;

procedure TMNoteAIActionExecutor.SetRootPath(const ARootPath: string);
begin
  FRootPath := ExcludeTrailingPathDelimiter(ExpandFileName(ARootPath));
  FSafety.SafeBasePath := FRootPath;
end;

function TMNoteAIActionExecutor.ResolveWritablePath(const AValue: string;
  out AFileName, AError: string): Boolean;
var
  RootWithDelimiter, Candidate: string;
begin
  Result := False;
  AFileName := '';
  AError := '';
  if Trim(AValue) = '' then
  begin
    AError := 'O caminho é obrigatório.';
    Exit;
  end;
  if (Trim(FRootPath) = '') or not DirectoryExists(FRootPath) then
  begin
    AError := 'Nenhum projeto ativo. Use CreateProject ou peça ao usuário para abrir um projeto.';
    Exit;
  end;
  RootWithDelimiter := IncludeTrailingPathDelimiter(FRootPath);
  if ExtractFileDrive(AValue) <> '' then Candidate := ExpandFileName(AValue)
  else Candidate := ExpandFileName(RootWithDelimiter +
    StringReplace(AValue, '/', PathDelim, [rfReplaceAll]));
  {$IFDEF WINDOWS}
  if not SameText(Copy(IncludeTrailingPathDelimiter(Candidate), 1,
    Length(RootWithDelimiter)), RootWithDelimiter) then
  {$ELSE}
  if Copy(IncludeTrailingPathDelimiter(Candidate), 1,
    Length(RootWithDelimiter)) <> RootWithDelimiter then
  {$ENDIF}
  begin
    AError := 'Escrita fora da raiz do projeto não é permitida: ' + Candidate;
    Exit;
  end;
  if not FSafety.ValidateFilePath(Candidate, AError) then
  begin
    AError := 'Agent Safety: ' + AError;
    Exit;
  end;
  if HasSymbolicPathPart(FRootPath, Candidate) then
  begin
    AError := 'Links simbólicos não são permitidos em ações da IA.';
    Exit;
  end;
  if IsSensitivePath(Candidate) then
  begin
    AError := 'Gravação em arquivos sensíveis (.git, .env, chaves, credenciais) não é permitida.';
    Exit;
  end;
  AFileName := Candidate;
  Result := True;
end;

function TextToFile(const AFileName, AText: string; out AError: string): Boolean;
var
  Stream: TFileStream;
begin
  Result := False;
  AError := '';
  { Cópia de segurança antes de gravar: permite "Desfazer alterações da IA". }
  MNoteAIBackupFile(AFileName);
  try
    Stream := TFileStream.Create(AFileName, fmCreate);
    try
      if AText <> '' then Stream.WriteBuffer(AText[1], Length(AText));
    finally
      Stream.Free;
    end;
    Result := True;
  except
    on E: Exception do AError := 'Falha ao gravar ' + AFileName + ': ' + E.Message;
  end;
end;

function FileToText(const AFileName: string; out AText, AError: string): Boolean;
var
  Stream: TFileStream;
begin
  Result := False;
  AText := '';
  AError := '';
  try
    Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
    try
      SetLength(AText, Stream.Size);
      if Stream.Size > 0 then Stream.ReadBuffer(AText[1], Stream.Size);
    finally
      Stream.Free;
    end;
    Result := True;
  except
    on E: Exception do AError := 'Falha ao ler ' + AFileName + ': ' + E.Message;
  end;
end;

function CountOccurrences(const ASub, AText: string): Integer;
var
  P: Integer;
begin
  Result := 0;
  if ASub = '' then Exit;
  P := PosEx(ASub, AText, 1);
  while P > 0 do
  begin
    Inc(Result);
    P := PosEx(ASub, AText, P + Length(ASub));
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

procedure TMNoteAIActionExecutor.NotifyIDE(const ACommand: string;
  AParameters: TJSONObject);
var
  IDEResult, Error: string;
begin
  if not Assigned(FOnIDECommand) then Exit;
  try
    FOnIDECommand(Self, ACommand, AParameters.AsJSON, IDEResult, Error);
  except
    { Notificação visual: falhas da interface não desfazem a gravação. }
  end;
end;

function TMNoteAIActionExecutor.ExecuteWriteFile(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  FileName, Content: string;
  Existed: Boolean;
  Output, Notice: TJSONObject;
begin
  Result := False;
  AData := nil;
  if not ResolveWritablePath(JSONString(AParameters, 'path', ''), FileName,
    AError) then Exit;
  if not IsAllowedExtension(FileName) then
  begin
    AError := 'Extensão não permitida para gravação pela IA: ' +
      ExtractFileExt(FileName);
    Exit;
  end;
  if (AParameters.Find('content') = nil) or
    (AParameters.Find('content').JSONType <> jtString) then
  begin
    AError := 'O parâmetro content (texto) é obrigatório.';
    Exit;
  end;
  Content := AParameters.Strings['content'];
  Existed := FileExists(FileName);
  if Existed and not JSONBoolean(AParameters, 'overwrite', False) then
  begin
    AError := 'O arquivo já existe. Use overwrite=true para substituí-lo ou ReplaceInFile para alterar um trecho: ' + FileName;
    Exit;
  end;
  MNoteAIBackupDirectory(ExtractFileDir(FileName));
  if not ForceDirectories(ExtractFileDir(FileName)) then
  begin
    AError := 'Não foi possível criar a pasta de ' + FileName;
    Exit;
  end;
  if not TextToFile(FileName, Content, AError) then Exit;
  Output := TJSONObject.Create;
  Output.Add('path', FileName);
  Output.Add('created', not Existed);
  Output.Add('bytes', Length(Content));
  Output.Add('lines', LineCount(Content));
  AData := Output;
  Notice := TJSONObject.Create;
  try
    Notice.Add('path', FileName);
    Notice.Add('open', JSONBoolean(AParameters, 'open_in_editor', True));
    NotifyIDE('FileChanged', Notice);
  finally
    Notice.Free;
  end;
  Result := True;
end;

{ Valida um ReplaceInFile sem gravar nada: caminho, trecho existente,
  alteração real. Usada também antes da prévia, para não mostrar ao usuário
  uma alteração que vai falhar ou que não muda nada. }
function TMNoteAIActionExecutor.PrepareReplaceInFile(AParameters: TJSONObject;
  out AFileName, AText, AOldText, ANewText: string; out AFound: Integer;
  out AError: string): Boolean;
var
  Expected: Integer;
  TargetEOL: string;

  function SplitLinesLF(const S: string): TStringArray;
  var
    StartPos, I, Count: Integer;
    Norm: string;
  begin
    Norm := StringReplace(S, #13#10, #10, [rfReplaceAll]);
    Norm := StringReplace(Norm, #13, #10, [rfReplaceAll]);
    Count := 1;
    for I := 1 to Length(Norm) do
      if Norm[I] = #10 then Inc(Count);
    SetLength(Result, Count);
    Count := 0;
    StartPos := 1;
    for I := 1 to Length(Norm) do
      if Norm[I] = #10 then
      begin
        Result[Count] := Copy(Norm, StartPos, I - StartPos);
        Inc(Count);
        StartPos := I + 1;
      end;
    Result[Count] := Copy(Norm, StartPos, MaxInt);
  end;

  function LeadingSpaces(const S: string): Integer;
  begin
    Result := 0;
    while (Result < Length(S)) and (S[Result + 1] = ' ') do
      Inc(Result);
  end;

  function ShiftIndent(const S, AEOL: string; ADelta: Integer): string;
  var
    Lines: TStringArray;
    I, Cur: Integer;
  begin
    if ADelta = 0 then
    begin
      Result := StringReplace(StringReplace(S, #13#10, #10, [rfReplaceAll]),
        #10, AEOL, [rfReplaceAll]);
      Exit;
    end;
    Lines := SplitLinesLF(S);
    Result := '';
    for I := 0 to Length(Lines) - 1 do
    begin
      if I > 0 then Result := Result + AEOL;
      if Trim(Lines[I]) = '' then
        Result := Result + Lines[I]
      else if ADelta > 0 then
        Result := Result + StringOfChar(' ', ADelta) + Lines[I]
      else
      begin
        Cur := LeadingSpaces(Lines[I]);
        if Cur >= -ADelta then
          Result := Result + Copy(Lines[I], 1 - ADelta, MaxInt)
        else
          Result := Result + Copy(Lines[I], Cur + 1, MaxInt);
      end;
    end;
  end;

  function TryMatchNormalizedIndent: Boolean;
  var
    FileLines, OldLines: TStringArray;
    I, J, K, MatchIdx, MatchCount, Delta: Integer;
    AllMatch: Boolean;
    CandidateOld: string;
  begin
    Result := False;
    if Expected <> 1 then Exit;
    FileLines := SplitLinesLF(AText);
    OldLines := SplitLinesLF(AOldText);
    if (Length(OldLines) = 0) or (Length(OldLines) > Length(FileLines)) then Exit;
    K := -1;
    for J := 0 to Length(OldLines) - 1 do
      if Trim(OldLines[J]) <> '' then
      begin
        K := J;
        Break;
      end;
    if K < 0 then Exit;
    if (Length(OldLines) = 1) and (Length(Trim(OldLines[0])) < 8) then Exit;

    MatchCount := 0;
    MatchIdx := -1;
    for I := 0 to Length(FileLines) - Length(OldLines) do
    begin
      AllMatch := True;
      for J := 0 to Length(OldLines) - 1 do
        if Trim(FileLines[I + J]) <> Trim(OldLines[J]) then
        begin
          AllMatch := False;
          Break;
        end;
      if AllMatch then
      begin
        Inc(MatchCount);
        MatchIdx := I;
        if MatchCount > 1 then Exit;
      end;
    end;
    if MatchCount <> 1 then Exit;

    CandidateOld := '';
    for J := 0 to Length(OldLines) - 1 do
    begin
      if J > 0 then CandidateOld := CandidateOld + TargetEOL;
      CandidateOld := CandidateOld + FileLines[MatchIdx + J];
    end;
    if CountOccurrences(CandidateOld, AText) <> 1 then Exit;

    Delta := LeadingSpaces(FileLines[MatchIdx + K]) - LeadingSpaces(OldLines[K]);
    AOldText := CandidateOld;
    ANewText := ShiftIndent(ANewText, TargetEOL, Delta);
    AFound := 1;
    Result := True;
  end;
begin
  Result := False;
  AText := '';
  AFound := 0;
  AError := '';
  if not ResolveWritablePath(JSONString(AParameters, 'path', ''), AFileName,
    AError) then Exit;
  if not FileExists(AFileName) then
  begin
    AError := 'Arquivo inexistente (use WriteFile para criar): ' + AFileName;
    Exit;
  end;
  if not IsAllowedExtension(AFileName) then
  begin
    AError := 'Extensão não permitida para gravação pela IA: ' +
      ExtractFileExt(AFileName);
    Exit;
  end;
  AOldText := JSONString(AParameters, 'old_text', '');
  ANewText := JSONString(AParameters, 'new_text', '');
  if AOldText = '' then
  begin
    AError := 'old_text é obrigatório e deve ser um trecho exato do arquivo.';
    Exit;
  end;
  if (Pos('caracteres resumida]', AOldText) > 0) or
    (Pos('caracteres omitidos;', AOldText) > 0) then
  begin
    AError := 'old_text contém um resumo do MNote2, não o texto do arquivo. ' +
      'Leia o arquivo (ReadFile) e copie o trecho exato.';
    Exit;
  end;
  if StringReplace(AOldText, #13, '', [rfReplaceAll]) =
    StringReplace(ANewText, #13, '', [rfReplaceAll]) then
  begin
    AError := 'new_text é idêntico a old_text: nenhuma alteração seria feita. ' +
      'Envie em new_text o código já modificado com a melhoria ' +
      '(só o trecho que muda, não o arquivo inteiro).';
    Exit;
  end;
  Expected := JSONInteger(AParameters, 'expected_count', 1);
  if not FileToText(AFileName, AText, AError) then Exit;
  AFound := CountOccurrences(AOldText, AText);
  if AFound = 0 then
  begin
    if Pos(#13#10, AText) > 0 then
      TargetEOL := #13#10
    else
      TargetEOL := #10;
    AOldText := StringReplace(StringReplace(AOldText, #13#10, #10, [rfReplaceAll]),
      #10, TargetEOL, [rfReplaceAll]);
    ANewText := StringReplace(StringReplace(ANewText, #13#10, #10, [rfReplaceAll]),
      #10, TargetEOL, [rfReplaceAll]);
    AFound := CountOccurrences(AOldText, AText);
    if AFound = 0 then
      TryMatchNormalizedIndent;
  end;
  if AFound = 0 then
  begin
    AError := 'old_text não encontrado no arquivo. Leia o arquivo (ReadFile) e envie o trecho exato.';
    Exit;
  end;
  if (Expected > 0) and (AFound <> Expected) then
  begin
    AError := Format('old_text ocorre %d vez(es), mas expected_count = %d. Envie um trecho mais específico.',
      [AFound, Expected]);
    Exit;
  end;
  Result := True;
end;

function TMNoteAIActionExecutor.PreviewReplaceInFile(AParameters: TJSONObject;
  out AFileName, ACurrent, AProposed, AError: string): Boolean;
var
  OldText, NewText: string;
  Found: Integer;
begin
  AProposed := '';
  Result := PrepareReplaceInFile(AParameters, AFileName, ACurrent, OldText,
    NewText, Found, AError);
  if Result then
    AProposed := StringReplace(ACurrent, OldText, NewText, [rfReplaceAll]);
end;

function TMNoteAIActionExecutor.ExecuteReplaceInFile(
  AParameters: TJSONObject; out AData: TJSONData;
  out AError: string): Boolean;
var
  FileName, Text, OldText, NewText: string;
  Found: Integer;
  Output, Notice: TJSONObject;
begin
  Result := False;
  AData := nil;
  if not PrepareReplaceInFile(AParameters, FileName, Text, OldText, NewText,
    Found, AError) then Exit;
  Text := StringReplace(Text, OldText, NewText, [rfReplaceAll]);
  if not TextToFile(FileName, Text, AError) then Exit;
  Output := TJSONObject.Create;
  Output.Add('path', FileName);
  Output.Add('replacements', Found);
  Output.Add('lines', LineCount(Text));
  AData := Output;
  Notice := TJSONObject.Create;
  try
    Notice.Add('path', FileName);
    Notice.Add('open', False);
    NotifyIDE('FileChanged', Notice);
  finally
    Notice.Free;
  end;
  Result := True;
end;

function TMNoteAIActionExecutor.ExecuteCreateDirectory(
  AParameters: TJSONObject; out AData: TJSONData;
  out AError: string): Boolean;
var
  DirName: string;
  Output: TJSONObject;
begin
  Result := False;
  AData := nil;
  if not ResolveWritablePath(JSONString(AParameters, 'path', ''), DirName,
    AError) then Exit;
  MNoteAIBackupDirectory(DirName);
  if not ForceDirectories(DirName) then
  begin
    AError := 'Não foi possível criar a pasta: ' + DirName;
    Exit;
  end;
  Output := TJSONObject.Create;
  Output.Add('path', DirName);
  AData := Output;
  Result := True;
end;

function TMNoteAIActionExecutor.ExecuteIDECommand(const ACommand: string;
  AParameters: TJSONObject; out AData: TJSONData;
  out AError: string): Boolean;
var
  Request: TJSONObject;
  IDEResult, PathValue, FileName: string;
begin
  Result := False;
  AData := nil;
  AError := '';
  if not Assigned(FOnIDECommand) then
  begin
    AError := 'A IDE não está disponível para o comando ' + ACommand + '.';
    Exit;
  end;
  Request := TJSONObject(AParameters.Clone);
  try
    { Caminhos chegam à IDE já resolvidos e validados. }
    PathValue := JSONString(Request, 'path', '');
    if PathValue <> '' then
    begin
      if not ResolveProjectFile(PathValue, FileName, AError) then Exit;
      Request.Strings['path'] := FileName;
    end;
    if not FOnIDECommand(Self, ACommand, Request.AsJSON, IDEResult,
      AError) then Exit;
  finally
    Request.Free;
  end;
  if Trim(IDEResult) <> '' then
    try
      AData := GetJSON(IDEResult);
    except
      AData := TJSONString.Create(IDEResult);
    end;
  Result := True;
end;

function TMNoteAIActionExecutor.FindAction(
  const AName: string): TMNoteAIActionDescriptor;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FActions.Count - 1 do
    if SameText(TMNoteAIActionDescriptor(FActions[I]).Name, AName) then
      Exit(TMNoteAIActionDescriptor(FActions[I]));
end;

function TMNoteAIActionExecutor.ParseRequest(const AJSON: string;
  out ADescriptor: TMNoteAIActionDescriptor; out AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  Root: TJSONObject;
  Value: TJSONData;
  I: Integer;
begin
  Result := False;
  ADescriptor := nil;
  AParameters := nil;
  AData := nil;
  AError := '';
  if (Trim(AJSON) = '') or (Trim(AJSON)[1] <> '{') or
    (Trim(AJSON)[Length(Trim(AJSON))] <> '}') then
  begin
    AError := 'A solicitação deve conter somente um objeto JSON.';
    Exit;
  end;
  try
    AData := GetJSON(AJSON);
  except
    on E: Exception do
    begin
      AError := 'JSON de ação inválido: ' + E.Message;
      Exit;
    end;
  end;
  if not (AData is TJSONObject) then
  begin
    AError := 'A raiz da ação deve ser um objeto JSON.';
    FreeAndNil(AData);
    Exit;
  end;
  Root := TJSONObject(AData);
  { Modelos pequenos às vezes põem os parâmetros no nível de cima
    ({"action":"X","path":"..."}): em vez de gastar uma rodada de correção,
    eles são movidos para "parameters". }
  if Root.Find('parameters') = nil then
  begin
    Value := TJSONObject.Create;
    for I := Root.Count - 1 downto 0 do
      if (Root.Names[I] <> 'action') and (Root.Names[I] <> 'name') then
      begin
        TJSONObject(Value).Add(Root.Names[I], Root.Items[I].Clone);
        Root.Delete(I);
      end;
    Root.Add('parameters', Value);
  end;
  for I := 0 to Root.Count - 1 do
    if (Root.Names[I] <> 'action') and (Root.Names[I] <> 'parameters') and (Root.Names[I] <> 'name') then
    begin
      AError := 'Campo desconhecido na ação: ' + Root.Names[I];
      FreeAndNil(AData);
      Exit;
    end;
  Value := Root.Find('action');
  if (Value = nil) or (Value.JSONType <> jtString) then
    Value := Root.Find('name');
  if (Value = nil) or (Value.JSONType <> jtString) then
  begin
    AError := 'O campo action (ou name) é obrigatório e deve ser texto.';
    FreeAndNil(AData);
    Exit;
  end;
  ADescriptor := FindAction(Value.AsString);
  if ADescriptor = nil then
  begin
    AError := 'Ação não autorizada: ' + Value.AsString;
    FreeAndNil(AData);
    Exit;
  end;
  Value := Root.Find('parameters');
  if (Value = nil) or not (Value is TJSONObject) then
  begin
    AError := 'O campo parameters é obrigatório e deve ser um objeto.';
    FreeAndNil(AData);
    Exit;
  end;
  AParameters := TJSONObject(Value);
  for I := 0 to AParameters.Count - 1 do
    if not ADescriptor.AcceptsParameter(AParameters.Names[I]) then
    begin
      AError := 'Parâmetro não declarado para ' + ADescriptor.Name + ': ' +
        AParameters.Names[I];
      AParameters := nil;
      FreeAndNil(AData);
      Exit;
    end;
  Result := True;
end;

function TMNoteAIActionExecutor.RoleMayExecute(ARole: TMNoteAIRole;
  ADescriptor: TMNoteAIActionDescriptor): Boolean;
begin
  Result := (ADescriptor <> nil) and
    not (ARole in [airTriage, airArbiter]);
  if Result and SameText(ADescriptor.Name, 'DBDictionary') then
    Result := ARole in [airLightWork, airRecovery, airDatabase, airManagement];
  if Result and SameText(ADescriptor.Name, 'Compile') then
    Result := ARole in [airLightWork, airRecovery, airManagement];
end;

function TMNoteAIActionExecutor.ResolveProjectFile(const AValue: string;
  out AFileName, AError: string): Boolean;
var
  RootWithDelimiter, Candidate: string;
  InProjectRoot: Boolean;
begin
  Result := False;
  AFileName := '';
  AError := '';
  if Trim(AValue) = '' then
  begin
    AError := 'O caminho do arquivo é obrigatório.';
    Exit;
  end;
  RootWithDelimiter := IncludeTrailingPathDelimiter(FRootPath);
  if ExtractFileDrive(AValue) <> '' then Candidate := ExpandFileName(AValue)
  else Candidate := ExpandFileName(RootWithDelimiter + AValue);
  InProjectRoot := (RootWithDelimiter <> '') and (RootWithDelimiter <> DirectorySeparator);
  {$IFDEF WINDOWS}
  if InProjectRoot then
    InProjectRoot := SameText(Copy(IncludeTrailingPathDelimiter(Candidate), 1,
      Length(RootWithDelimiter)), RootWithDelimiter);
  {$ELSE}
  if InProjectRoot then
    InProjectRoot := (Copy(IncludeTrailingPathDelimiter(Candidate), 1,
      Length(RootWithDelimiter)) = RootWithDelimiter);
  {$ENDIF}
  if not InProjectRoot then
  begin
    if not FileExists(Candidate) then
    begin
      AError := 'O caminho informado está fora da raiz do projeto ou arquivo não encontrado: ' + Candidate;
      Exit;
    end;
  end;
  if not FileExists(Candidate) then
  begin
    AError := 'Arquivo inexistente: ' + Candidate;
    Exit;
  end;
  if not FSafety.ValidateFilePath(Candidate, AError) then
  begin
    AError := 'Agent Safety: ' + AError;
    Exit;
  end;
  if InProjectRoot and HasSymbolicPathPart(FRootPath, Candidate) then
  begin
    AError := 'Links simbólicos não são permitidos em ações da IA.';
    Exit;
  end;
  if IsSensitivePath(Candidate) then
  begin
    AError := 'A leitura de arquivos sensíveis não é permitida.';
    Exit;
  end;
  if not IsAllowedExtension(Candidate) then
  begin
    AError := 'Extensão não suportada para leitura pela IA: ' +
      ExtractFileExt(Candidate);
    Exit;
  end;
  AFileName := Candidate;
  Result := True;
end;

function TMNoteAIActionExecutor.LimitText(const AText: string; AMax: Integer;
  out ATruncated: Boolean): string;
const
  TruncationMarker = #10'[saída truncada pelo limite da ferramenta]';
begin
  if AMax < Length(TruncationMarker) + 1 then AMax := 1024;
  ATruncated := Length(AText) > AMax;
  if ATruncated then
    Result := Copy(AText, 1, AMax - Length(TruncationMarker)) +
      TruncationMarker
  else
    Result := AText;
end;

function TMNoteAIActionExecutor.ExecuteReadFile(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  FileName, RawContent, SliceContent: string;
  MaxChars, ReqStartLine, ReqEndLine, OffsetChars: Integer;
  TotalChars, TotalLines: Integer;
  StartCharIdx, EndCharIdx: Integer;
  ActualStartLine, ActualEndLine: Integer;
  NextOffset: Integer;
  IsEOF, HasStartLine, HasEndLine, HasOffset: Boolean;
  OutputObject: TJSONObject;
begin
  AData := nil;
  ATruncated := False;
  if not ResolveProjectFile(JSONString(AParameters, 'path', ''), FileName,
    AError) then Exit(False);
  if ExistingFileSize(FileName) > 2 * 1024 * 1024 then
  begin
    AError := 'O arquivo excede o limite de leitura de 2 MB.';
    Exit(False);
  end;

  MaxChars := JSONInteger(AParameters, 'max_chars', 20000);
  if MaxChars < 256 then MaxChars := 256;
  if MaxChars > 20000 then MaxChars := 20000;

  HasStartLine := AParameters.Find('start_line') <> nil;
  HasEndLine := AParameters.Find('end_line') <> nil;
  HasOffset := AParameters.Find('offset_chars') <> nil;
  ReqStartLine := JSONInteger(AParameters, 'start_line', 1);
  ReqEndLine := JSONInteger(AParameters, 'end_line', 0);
  OffsetChars := JSONInteger(AParameters, 'offset_chars', 0);
  RawContent := LoadFileBytes(FileName);
  TotalChars := Length(RawContent);
  TotalLines := RawLineCount(RawContent);

  if (OffsetChars < 0) or (OffsetChars > TotalChars) then
  begin
    AError := Format('offset_chars deve estar entre 0 e %d.', [TotalChars]);
    Exit(False);
  end;
  if HasStartLine and ((ReqStartLine < 1) or (ReqStartLine > TotalLines)) then
  begin
    AError := Format('start_line deve estar entre 1 e %d.', [TotalLines]);
    Exit(False);
  end;
  if HasEndLine and ((ReqEndLine < 1) or (ReqEndLine > TotalLines)) then
  begin
    AError := Format('end_line deve estar entre 1 e %d.', [TotalLines]);
    Exit(False);
  end;
  if HasEndLine and (ReqEndLine < ReqStartLine) then
  begin
    AError := 'end_line não pode ser menor que start_line.';
    Exit(False);
  end;

  if TotalLines = 0 then
  begin
    StartCharIdx := 1;
    EndCharIdx := 0;
  end
  else
  begin
    StartCharIdx := RawLineStart(RawContent, ReqStartLine);
    if HasOffset and (OffsetChars + 1 > StartCharIdx) then
      StartCharIdx := OffsetChars + 1;
    if HasEndLine then EndCharIdx := RawLineEnd(RawContent, ReqEndLine)
    else EndCharIdx := TotalChars;
  end;

  if StartCharIdx > EndCharIdx then SliceContent := ''
  else
  begin
    if EndCharIdx - StartCharIdx + 1 > MaxChars then
      EndCharIdx := StartCharIdx + MaxChars - 1;
    SliceContent := Copy(RawContent, StartCharIdx, EndCharIdx - StartCharIdx + 1);
  end;

  NextOffset := StartCharIdx - 1 + Length(SliceContent);
  if HasEndLine then IsEOF := NextOffset >= RawLineEnd(RawContent, ReqEndLine)
  else IsEOF := NextOffset >= TotalChars;
  ATruncated := not IsEOF;
  ActualStartLine := RawLineAt(RawContent, StartCharIdx);
  if SliceContent = '' then ActualEndLine := ActualStartLine
  else ActualEndLine := RawLineAt(RawContent, NextOffset);

  OutputObject := TJSONObject.Create;
  OutputObject.Add('path', ExtractRelativePath(
    IncludeTrailingPathDelimiter(FRootPath), FileName));
  OutputObject.Add('content', SliceContent);
  OutputObject.Add('total_chars', TotalChars);
  OutputObject.Add('total_lines', TotalLines);
  OutputObject.Add('start_line', ActualStartLine);
  OutputObject.Add('end_line', ActualEndLine);
  OutputObject.Add('next_offset', NextOffset);
  OutputObject.Add('eof', IsEOF);
  OutputObject.Add('truncated', ATruncated);
  AData := OutputObject;
  Result := True;
end;

function TMNoteAIActionExecutor.ExecuteFileOutline(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  FileName, Ext, TargetUnitName: string;
  Lines: TStringList;
  TotalLines, I, InterfaceLine, ImplementationLine: Integer;
  Parser: TMNotePascalSymbolParser;
  Items: TMNoteCompletionItems;
  OutputObject, SectionsObject, SymObj: TJSONObject;
  SymbolsArray: TJSONArray;
begin
  AData := nil;
  ATruncated := False;
  if not ResolveProjectFile(JSONString(AParameters, 'path', ''), FileName,
    AError) then Exit(False);
  if ExistingFileSize(FileName) > 2 * 1024 * 1024 then
  begin
    AError := 'O arquivo excede o limite de leitura de 2 MB.';
    Exit(False);
  end;

  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    TotalLines := Lines.Count;
    TargetUnitName := ChangeFileExt(ExtractFileName(FileName), '');
    InterfaceLine := 0;
    ImplementationLine := 0;

    for I := 0 to TotalLines - 1 do
    begin
      if (InterfaceLine = 0) and SameText(Trim(Lines[I]), 'interface') then
        InterfaceLine := I + 1;
      if (ImplementationLine = 0) and SameText(Trim(Lines[I]), 'implementation') then
        ImplementationLine := I + 1;
    end;

    SymbolsArray := TJSONArray.Create;
    Ext := LowerCase(ExtractFileExt(FileName));
    if (Ext = '.pas') or (Ext = '.pp') or (Ext = '.inc') or (Ext = '.lpr') then
    begin
      Parser := TMNotePascalSymbolParser.Create;
      Items := TMNoteCompletionItems.Create;
      try
        Parser.Parse(Lines.Text, FileName, 'FileOutline', Items);
        for I := 0 to Items.Count - 1 do
        begin
          SymObj := TJSONObject.Create;
          SymObj.Add('name', Items[I].Text);
          SymObj.Add('kind', CompletionKindName(Items[I].Kind));
          SymObj.Add('signature', Items[I].Signature);
          SymObj.Add('line', Items[I].Line);
          if Length(SymbolsArray.AsJSON) + Length(SymObj.AsJSON) + 512 > 16000 then
          begin
            SymObj.Free;
            ATruncated := True;
            Break;
          end;
          SymbolsArray.Add(SymObj);
        end;
      finally
        Items.Free;
        Parser.Free;
      end;
    end;

    SectionsObject := TJSONObject.Create;
    SectionsObject.Add('interface_line', InterfaceLine);
    SectionsObject.Add('implementation_line', ImplementationLine);

    OutputObject := TJSONObject.Create;
    OutputObject.Add('unit_name', TargetUnitName);
    OutputObject.Add('path', ExtractRelativePath(
      IncludeTrailingPathDelimiter(FRootPath), FileName));
    OutputObject.Add('total_lines', TotalLines);
    OutputObject.Add('sections', SectionsObject);
    OutputObject.Add('symbols', SymbolsArray);

    AData := OutputObject;
    Result := True;
  finally
    Lines.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteSearchProject(
  AParameters: TJSONObject; out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  SearchService: TMNoteFileSearchService;
  Results: TMNoteSearchResults;
  Options: TMNoteSearchOptions;
  OutputArray: TJSONArray;
  Item: TJSONObject;
  Query: string;
  I, Maximum: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  Query := JSONString(AParameters, 'query', '');
  if Query = '' then
  begin
    AError := 'O texto de busca é obrigatório.';
    Exit;
  end;
  Options := DefaultSearchOptions;
  Options.Scope := ssProject;
  Options.IncludePatterns := JSONString(AParameters, 'include', '*.*');
  Options.ExcludePatterns := JSONString(AParameters, 'exclude',
    '!.git/**;!lib/**;!backup/**;!.mnote/**');
  Options.RegularExpression := JSONBoolean(AParameters, 'regex', False);
  Options.MatchCase := JSONBoolean(AParameters, 'match_case', False);
  Options.WholeWord := JSONBoolean(AParameters, 'whole_word', False);
  Maximum := JSONInteger(AParameters, 'max_results', 100);
  if Maximum < 1 then Maximum := 1;
  if Maximum > 200 then Maximum := 200;
  SearchService := TMNoteFileSearchService.Create;
  Results := TMNoteSearchResults.Create;
  OutputArray := TJSONArray.Create;
  try
    if not SearchService.SearchFolder(FRootPath, Query, Options, Results) then
    begin
      AError := SearchService.LastError;
      Exit;
    end;
    ATruncated := Results.Count > Maximum;
    for I := 0 to Results.Count - 1 do
    begin
      if I >= Maximum then Break;
      Item := TJSONObject.Create;
      Item.Add('path', ExtractRelativePath(IncludeTrailingPathDelimiter(
        FRootPath), Results[I].FileName));
      Item.Add('line', Results[I].Line);
      Item.Add('column', Results[I].Column);
      Item.Add('preview', Results[I].Preview);
      OutputArray.Add(Item);
    end;
    AData := OutputArray;
    OutputArray := nil;
    Result := True;
  finally
    OutputArray.Free;
    Results.Free;
    SearchService.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteListSymbols(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  Symbols: TMNoteCompletionItems;
  OutputObject: TJSONObject;
  SymbolsArray, FailedPathsArray: TJSONArray;
  ItemObj: TJSONObject;
  I, Maximum, MatchCount: Integer;
  NameFilter, KindFilter, PathFilter: string;
  SymName, SymKind, SymPath: string;
  IndexedCount, FailedCount: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;

  Maximum := JSONInteger(AParameters, 'max_results', 200);
  if Maximum < 1 then Maximum := 1;
  if Maximum > 500 then Maximum := 500;

  NameFilter := LowerCase(JSONString(AParameters, 'name_contains', ''));
  KindFilter := LowerCase(JSONString(AParameters, 'kind', ''));
  PathFilter := LowerCase(StringReplace(JSONString(AParameters, 'path_contains', ''), '\', '/', [rfReplaceAll]));

  if not MNoteProjectSymbols.IndexFolder(FRootPath) then
  begin
    AError := 'Não foi possível indexar nenhum arquivo de símbolos do projeto.';
    Exit(False);
  end;
  IndexedCount := MNoteProjectSymbols.IndexedCount + MNoteProjectSymbols.ReusedCount;
  FailedCount := MNoteProjectSymbols.FailedFiles.Count;
  if IndexedCount = 0 then
  begin
    AError := 'Não foi possível indexar nenhum arquivo de símbolos do projeto.';
    Exit(False);
  end;

  Symbols := TMNoteCompletionItems.Create;
  SymbolsArray := TJSONArray.Create;
  FailedPathsArray := TJSONArray.Create;
  try
    for I := 0 to MNoteProjectSymbols.FailedFiles.Count - 1 do
      FailedPathsArray.Add(StringReplace(ExtractRelativePath(
        IncludeTrailingPathDelimiter(FRootPath),
        MNoteProjectSymbols.FailedFiles[I]), '\', '/', [rfReplaceAll]));

    MNoteProjectSymbols.ListSymbols(Symbols, MaxInt);
    MatchCount := 0;

    for I := 0 to Symbols.Count - 1 do
    begin
      SymName := Symbols[I].Text;
      SymKind := CompletionKindName(Symbols[I].Kind);
      SymPath := StringReplace(ExtractRelativePath(IncludeTrailingPathDelimiter(FRootPath), Symbols[I].FileName), '\', '/', [rfReplaceAll]);

      if (NameFilter <> '') and (Pos(NameFilter, LowerCase(SymName)) = 0) then Continue;
      if (KindFilter <> '') and not SameText(KindFilter, SymKind) then Continue;
      if (PathFilter <> '') and (Pos(PathFilter, LowerCase(SymPath)) = 0) then Continue;

      Inc(MatchCount);
      if MatchCount <= Maximum then
      begin
        ItemObj := TJSONObject.Create;
        ItemObj.Add('name', SymName);
        ItemObj.Add('kind', SymKind);
        ItemObj.Add('signature', Symbols[I].Signature);
        ItemObj.Add('path', SymPath);
        ItemObj.Add('line', Symbols[I].Line);
        SymbolsArray.Add(ItemObj);
      end;
    end;

    ATruncated := (MatchCount > Maximum);

    OutputObject := TJSONObject.Create;
    OutputObject.Add('indexed_files', IndexedCount);
    OutputObject.Add('failed_files', FailedCount);
    OutputObject.Add('failed_paths', FailedPathsArray);
    FailedPathsArray := nil;
    OutputObject.Add('total_matches', MatchCount);
    OutputObject.Add('symbols', SymbolsArray);
    SymbolsArray := nil;

    AData := OutputObject;
    Result := True;
  finally
    FailedPathsArray.Free;
    SymbolsArray.Free;
    Symbols.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteFindDefinition(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  TargetName: string;
  Maximum, I, J, MatchCount: Integer;
  Symbols: TMNoteCompletionItems;
  AllHomonyms: TStringList;
  HomonymsArray, OutputArray: TJSONArray;
  ItemObj, OutputObj: TJSONObject;
  SymPath, HomonymStr: string;
begin
  AData := nil;
  ATruncated := False;

  TargetName := JSONString(AParameters, 'name', '');
  if Trim(TargetName) = '' then
  begin
    AError := 'O nome do símbolo é obrigatório.';
    Exit(False);
  end;

  Maximum := JSONInteger(AParameters, 'max_results', 50);
  if Maximum < 1 then Maximum := 1;
  if Maximum > 500 then Maximum := 500;

  if not MNoteProjectSymbols.IndexFolder(FRootPath) then
  begin
    AError := 'Não foi possível indexar nenhum arquivo de símbolos do projeto.';
    Exit(False);
  end;

  Symbols := TMNoteCompletionItems.Create;
  AllHomonyms := TStringList.Create;
  OutputArray := TJSONArray.Create;
  try
    MNoteProjectSymbols.ListSymbols(Symbols, MaxInt);
    MatchCount := 0;

    for I := 0 to Symbols.Count - 1 do
    begin
      if SameText(Symbols[I].Text, TargetName) then
      begin
        SymPath := StringReplace(ExtractRelativePath(IncludeTrailingPathDelimiter(FRootPath), Symbols[I].FileName), '\', '/', [rfReplaceAll]);
        HomonymStr := SymPath + ':' + IntToStr(Symbols[I].Line) + ' (' + Symbols[I].Signature + ')';
        AllHomonyms.Add(HomonymStr);
      end;
    end;

    for I := 0 to Symbols.Count - 1 do
    begin
      if SameText(Symbols[I].Text, TargetName) then
      begin
        Inc(MatchCount);
        if MatchCount <= Maximum then
        begin
          SymPath := StringReplace(ExtractRelativePath(IncludeTrailingPathDelimiter(FRootPath), Symbols[I].FileName), '\', '/', [rfReplaceAll]);
          ItemObj := TJSONObject.Create;
          ItemObj.Add('name', Symbols[I].Text);
          ItemObj.Add('path', SymPath);
          ItemObj.Add('line', Symbols[I].Line);
          ItemObj.Add('kind', CompletionKindName(Symbols[I].Kind));
          ItemObj.Add('signature', Symbols[I].Signature);

          HomonymsArray := TJSONArray.Create;
          for J := 0 to AllHomonyms.Count - 1 do
            HomonymsArray.Add(AllHomonyms[J]);
          ItemObj.Add('all_homonyms', HomonymsArray);

          OutputArray.Add(ItemObj);
        end;
      end;
    end;

    ATruncated := (MatchCount > Maximum);

    OutputObj := TJSONObject.Create;
    OutputObj.Add('name', TargetName);
    OutputObj.Add('total_matches', MatchCount);
    OutputObj.Add('symbols', OutputArray);

    AData := OutputObj;
    Result := True;
  finally
    AllHomonyms.Free;
    Symbols.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteDependencyGraph(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  Service: TMNoteDependencyGraphService;
  UnitNameFilter, DirectionFilter: string;
  OutputObj: TJSONObject;
  EdgesArray, HighestDegreeArray: TJSONArray;
  EdgeObj, UnitObj: TJSONObject;
  I, MaxIndex, MaxDegree: Integer;
  FromNode, ToNode: TAIDependencyNode;
  IncludeEdge: Boolean;
  UnitDegrees: TStringList;
  Deg: Integer;

  procedure CountDegree(AEdge: TAIDependencyEdge);
  var
    LocalFrom, LocalTo: TAIDependencyNode;
  begin
    if (AEdge = nil) or not SameText(AEdge.EdgeType, AIDG_EDGE_USES_UNIT) then
      Exit;
    LocalFrom := Service.Graph.FindNode(AEdge.FromId);
    LocalTo := Service.Graph.FindNode(AEdge.ToId);
    if (LocalFrom <> nil) and SameText(LocalFrom.NodeType, AIDG_NODE_UNIT) then
    begin
      Deg := StrToIntDef(UnitDegrees.Values[LocalFrom.Name], 0);
      UnitDegrees.Values[LocalFrom.Name] := IntToStr(Deg + 1);
    end;
    if (LocalTo <> nil) and SameText(LocalTo.NodeType, AIDG_NODE_UNIT) then
    begin
      Deg := StrToIntDef(UnitDegrees.Values[LocalTo.Name], 0);
      UnitDegrees.Values[LocalTo.Name] := IntToStr(Deg + 1);
    end;
  end;

  procedure AddFilteredEdge(AEdge: TAIDependencyEdge;
    const AOrigin: string);
  begin
    if ATruncated or (AEdge = nil) or
      not SameText(AEdge.EdgeType, AIDG_EDGE_USES_UNIT) then Exit;
    FromNode := Service.Graph.FindNode(AEdge.FromId);
    ToNode := Service.Graph.FindNode(AEdge.ToId);
    if (FromNode = nil) or (ToNode = nil) then Exit;

    IncludeEdge := False;
    if ((DirectionFilter = 'uses') or (DirectionFilter = 'both')) and
      SameText(FromNode.Name, UnitNameFilter) then IncludeEdge := True;
    if ((DirectionFilter = 'used_by') or (DirectionFilter = 'both')) and
      SameText(ToNode.Name, UnitNameFilter) then IncludeEdge := True;
    if not IncludeEdge then Exit;

    EdgeObj := TJSONObject.Create;
    EdgeObj.Add('from', FromNode.Name);
    EdgeObj.Add('to', ToNode.Name);
    EdgeObj.Add('edge_type', AEdge.EdgeType);
    EdgeObj.Add('origin', AOrigin);
    if AOrigin = 'inferred' then
    begin
      EdgeObj.Add('confidence', AEdge.Confidence);
      EdgeObj.Add('source', AEdge.Source);
    end
    else
    begin
      EdgeObj.Add('source_file', AEdge.Evidence.SourceFile);
      EdgeObj.Add('source_line', AEdge.Evidence.Line);
    end;
    if Length(OutputObj.AsJSON) + Length(EdgeObj.AsJSON) + 128 > 20000 then
    begin
      EdgeObj.Free;
      ATruncated := True;
      Exit;
    end;
    EdgesArray.Add(EdgeObj);
  end;
begin
  AData := nil;
  ATruncated := False;

  UnitNameFilter := JSONString(AParameters, 'unit_name', '');
  DirectionFilter := LowerCase(JSONString(AParameters, 'direction', 'both'));
  if (DirectionFilter <> 'uses') and (DirectionFilter <> 'used_by') and
    (DirectionFilter <> 'both') then
  begin
    AError := 'direction deve ser uses, used_by ou both.';
    Exit(False);
  end;

  Service := TMNoteDependencyGraphService.Create;
  try
    if not Service.Build(FRootPath) then
    begin
      AError := 'Não foi possível construir o grafo de dependências: ' +
        Service.LastError;
      Exit(False);
    end;

    OutputObj := TJSONObject.Create;

    if Trim(UnitNameFilter) = '' then
    begin
      OutputObj.Add('total_nodes', Service.Graph.Nodes.Count);
      OutputObj.Add('total_edges', Service.Graph.Edges.Count +
        Service.Graph.InferredEdges.Count);
      OutputObj.Add('factual_edges_count', Service.Graph.Edges.Count);
      OutputObj.Add('inferred_edges_count', Service.Graph.InferredEdges.Count);

      UnitDegrees := TStringList.Create;
      try
        for I := 0 to Service.Graph.Edges.Count - 1 do
          CountDegree(Service.Graph.Edges[I]);
        for I := 0 to Service.Graph.InferredEdges.Count - 1 do
          CountDegree(Service.Graph.InferredEdges[I]);

        HighestDegreeArray := TJSONArray.Create;
        while (UnitDegrees.Count > 0) and (HighestDegreeArray.Count < 10) do
        begin
          MaxIndex := 0;
          MaxDegree := StrToIntDef(UnitDegrees.ValueFromIndex[0], 0);
          for I := 1 to UnitDegrees.Count - 1 do
            if StrToIntDef(UnitDegrees.ValueFromIndex[I], 0) > MaxDegree then
            begin
              MaxIndex := I;
              MaxDegree := StrToIntDef(UnitDegrees.ValueFromIndex[I], 0);
            end;
          UnitObj := TJSONObject.Create;
          UnitObj.Add('unit', UnitDegrees.Names[MaxIndex]);
          UnitObj.Add('degree', MaxDegree);
          HighestDegreeArray.Add(UnitObj);
          UnitDegrees.Delete(MaxIndex);
        end;
        OutputObj.Add('highest_degree_units', HighestDegreeArray);
      finally
        UnitDegrees.Free;
      end;
    end
    else
    begin
      OutputObj.Add('unit_name', UnitNameFilter);
      OutputObj.Add('direction', DirectionFilter);
      EdgesArray := TJSONArray.Create;
      OutputObj.Add('edges', EdgesArray);
      for I := 0 to Service.Graph.Edges.Count - 1 do
        AddFilteredEdge(Service.Graph.Edges[I], 'factual');
      for I := 0 to Service.Graph.InferredEdges.Count - 1 do
        AddFilteredEdge(Service.Graph.InferredEdges[I], 'inferred');
    end;

    AData := OutputObj;
    Result := True;
  finally
    Service.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteBuildDiagnostics(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  SevFilter, PathFilter: string;
  Diagnostics: TMNoteDiagnostics;
  OutputObj: TJSONObject;
  DiagArray: TJSONArray;
  DiagObj: TJSONObject;
  I, MatchCount: Integer;
  SevStr, DiagPath: string;
  IncludeDiag, HasPreviousBuild: Boolean;
begin
  AData := nil;
  ATruncated := False;

  SevFilter := LowerCase(JSONString(AParameters, 'severity', 'all'));
  if (SevFilter <> 'all') and (SevFilter <> 'error') and
    (SevFilter <> 'warning') and (SevFilter <> 'message') then
  begin
    AError := 'severity deve ser all, error, warning ou message.';
    Exit(False);
  end;
  PathFilter := LowerCase(StringReplace(JSONString(AParameters, 'path_contains', ''), '\', '/', [rfReplaceAll]));

  Diagnostics := TMNoteDiagnostics.Create;
  OutputObj := TJSONObject.Create;
  DiagArray := TJSONArray.Create;
  try
    MNoteSnapshotBuildDiagnostics(Diagnostics, HasPreviousBuild);

    MatchCount := 0;
    for I := 0 to Diagnostics.Count - 1 do
    begin
      SevStr := TMNoteDiagnosticParser.SeverityName(Diagnostics[I].Severity);
      DiagPath := StringReplace(Diagnostics[I].FileName, '\', '/', [rfReplaceAll]);

      IncludeDiag := True;
      if (SevFilter <> 'all') and not SameText(SevFilter, SevStr) then IncludeDiag := False;
      if (PathFilter <> '') and (Pos(PathFilter, LowerCase(DiagPath)) = 0) then IncludeDiag := False;

      if IncludeDiag then
      begin
        Inc(MatchCount);
        DiagObj := TJSONObject.Create;
        DiagObj.Add('path', Diagnostics[I].FileName);
        DiagObj.Add('line', Diagnostics[I].Line);
        DiagObj.Add('column', Diagnostics[I].Column);
        DiagObj.Add('severity', SevStr);
        DiagObj.Add('code', Diagnostics[I].Code);
        DiagObj.Add('message', Diagnostics[I].MessageText);
        if Length(DiagArray.AsJSON) + Length(DiagObj.AsJSON) + 512 > 20000 then
        begin
          DiagObj.Free;
          ATruncated := True;
          Continue;
        end;
        DiagArray.Add(DiagObj);
      end;
    end;

    OutputObj.Add('has_previous_build', HasPreviousBuild);
    OutputObj.Add('total_diagnostics', Diagnostics.Count);
    OutputObj.Add('matched_diagnostics', MatchCount);
    OutputObj.Add('diagnostics', DiagArray);

    AData := OutputObj;
    Result := True;
  finally
    Diagnostics.Free;
  end;
end;

function MaskMatches(const AFileName, AMasks: string): Boolean;
var
  Values: TStringList;
  I: Integer;
  Mask, NameValue, MaskValue: string;
begin
  if Trim(AMasks) = '' then Exit(True);
  Result := False;
  Values := TStringList.Create;
  try
    Values.StrictDelimiter := True;
    Values.Delimiter := ';';
    Values.DelimitedText := AMasks;
    NameValue := LowerCase(StringReplace(AFileName, '\', '/', [rfReplaceAll]));
    for I := 0 to Values.Count - 1 do
    begin
      Mask := Trim(Values[I]);
      if Mask = '' then Continue;
      MaskValue := LowerCase(StringReplace(Mask, '\', '/', [rfReplaceAll]));
      if (MaskValue = '*') or (MaskValue = '*.*') or
        ((Length(MaskValue) > 1) and (MaskValue[1] = '*') and
         AnsiEndsStr(Copy(MaskValue, 2, MaxInt), NameValue)) or
        SameText(ExtractFileName(NameValue), MaskValue) then Exit(True);
    end;
  finally
    Values.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteListProjectFiles(
  AParameters: TJSONObject; out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  IncludeMask, ExcludeMask, RootPrefix: string;
  Maximum, Added: Integer;
  Files: TJSONArray;
  Output: TJSONObject;
  procedure Scan(const AFolder: string);
  var
    Search: TSearchRec;
    FullName, RelativeName: string;
  begin
    if ATruncated then Exit;
    if FindFirst(IncludeTrailingPathDelimiter(AFolder) + '*', faAnyFile,
      Search) <> 0 then Exit;
    try
      repeat
        if (Search.Name = '.') or (Search.Name = '..') then Continue;
        FullName := IncludeTrailingPathDelimiter(AFolder) + Search.Name;
        RelativeName := Copy(FullName, Length(RootPrefix) + 1, MaxInt);
        RelativeName := StringReplace(RelativeName, '\', '/', [rfReplaceAll]);
        if (Search.Attr and faDirectory) <> 0 then
        begin
          if SameText(Search.Name, '.git') or SameText(Search.Name, '.mnote') or
            SameText(Search.Name, 'lib') or SameText(Search.Name, 'backup') or
            SameText(Search.Name, 'bin') or
            ((Trim(ExcludeMask) <> '') and
             MaskMatches(RelativeName + '/', ExcludeMask)) then Continue;
          {$IF declared(faSymLink)}
          if (Search.Attr and faSymLink) <> 0 then Continue;
          {$ENDIF}
          Scan(FullName);
        end
        else if MaskMatches(RelativeName, IncludeMask) and
          ((Trim(ExcludeMask) = '') or
           (not MaskMatches(RelativeName, ExcludeMask))) and
          (not IsSensitivePath(RelativeName)) then
        begin
          if (Added >= Maximum) or (Length(Output.AsJSON) >= 19500) then
          begin
            ATruncated := True;
            Exit;
          end;
          Files.Add(TJSONObject.Create(['path', RelativeName,
            'extension', LowerCase(ExtractFileExt(RelativeName)),
            'size', Search.Size]));
          Inc(Added);
        end;
      until FindNext(Search) <> 0;
    finally
      FindClose(Search);
    end;
  end;
begin
  Result := False;
  AData := nil;
  AError := '';
  ATruncated := False;
  IncludeMask := JSONString(AParameters, 'include', '*');
  ExcludeMask := JSONString(AParameters, 'exclude', '');
  if (Pos('..', IncludeMask) > 0) or (Pos(':', IncludeMask) > 0) or
    (Pos('..', ExcludeMask) > 0) or (Pos(':', ExcludeMask) > 0) then
  begin
    AError := 'Máscara de arquivo insegura.';
    Exit;
  end;
  Maximum := JSONInteger(AParameters, 'max_results', 500);
  if Maximum < 1 then Maximum := 1;
  if Maximum > 500 then Maximum := 500;
  if not DirectoryExists(FRootPath) then
  begin
    AError := 'A raiz do projeto não existe.';
    Exit;
  end;
  RootPrefix := IncludeTrailingPathDelimiter(ExpandFileName(FRootPath));
  Output := TJSONObject.Create;
  Files := TJSONArray.Create;
  Output.Add('root', FRootPath);
  Output.Add('files', Files);
  Added := 0;
  try
    Scan(FRootPath);
    Output.Add('count', Added);
    Output.Add('truncated', ATruncated);
    AData := Output;
    Output := nil;
    Result := True;
  finally
    Output.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteGitLog(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  Service: TMNoteGitReadService;
  Output: string;
  Count: Integer;
begin
  AData := nil;
  ATruncated := False;
  Count := JSONInteger(AParameters, 'count', 20);
  Service := TMNoteGitReadService.Create;
  try
    if not Service.ShortLog(FRootPath, Count, Output) then
    begin
      AError := Service.LastError;
      Exit(False);
    end;
    AData := TJSONString.Create(LimitText(Output, 12000, ATruncated));
    Result := True;
  finally
    Service.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteGitDiff(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  Service: TMNoteGitReadService;
  Output: string;
begin
  AData := nil;
  ATruncated := False;
  Service := TMNoteGitReadService.Create;
  try
    if not Service.CommitDiff(FRootPath,
      JSONString(AParameters, 'commit', ''), Output) then
    begin
      AError := Service.LastError;
      Exit(False);
    end;
    AData := TJSONString.Create(LimitText(Output, 24000, ATruncated));
    Result := True;
  finally
    Service.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteDictionary(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean; out AError: string): Boolean;
var
  DictionaryJSON, DictionaryMarkdown: string;
  IDEData: TJSONData;
  Notify: TJSONObject;
  SourceData: TJSONData;
  SourceObject, OutputObject: TJSONObject;
  SourceTables, OutputTables: TJSONArray;
  I, OmittedTables: Integer;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  SourceData := nil;
  OutputObject := nil;
  if Trim(JSONString(AParameters, 'connection', '')) <> '' then
  begin
    { Geração ao vivo pelo perfil de conexão; a IDE recebe o resultado para
      atualizar o cache e, se pedido, abrir a aba do dicionário. }
    Result := MNoteAIDBGenerateDictionary(AParameters, AData, ATruncated,
      DictionaryJSON, DictionaryMarkdown, AError);
    if Result and Assigned(FOnIDECommand) then
    begin
      Notify := TJSONObject.Create;
      try
        Notify.Add('json', DictionaryJSON);
        Notify.Add('markdown', DictionaryMarkdown);
        Notify.Add('open_in_editor', JSONBoolean(AParameters,
          'open_in_editor', False));
        NotifyIDE('DBDictionaryReady', Notify);
      finally
        Notify.Free;
      end;
    end;
    Exit;
  end;
  if not Assigned(FOnGetDictionary) then
  begin
    AError := 'Nenhum dicionário de banco foi gerado nesta sessão.';
    Exit;
  end;
  if (not FOnGetDictionary(Self, DictionaryJSON, AError)) or
    (Trim(DictionaryJSON) = '') then
  begin
    { Sem cache: pede à IDE para gerar pela conexão ativa do MQuery2. }
    IDEData := nil;
    if Assigned(FOnIDECommand) and ExecuteIDECommand('GenerateDBDictionary',
      AParameters, IDEData, AError) then
    begin
      IDEData.Free;
      if not FOnGetDictionary(Self, DictionaryJSON, AError) then Exit;
    end
    else
    begin
      IDEData.Free;
      AError := AError + ' Informe connection (perfil de DBConnections) para gerar o dicionário ao vivo.';
      Exit;
    end;
  end
  else if JSONBoolean(AParameters, 'open_in_editor', False) and
    Assigned(FOnIDECommand) then
    NotifyIDE('OpenDBDictionary', AParameters);
  if Trim(DictionaryJSON) = '' then
  begin
    AError := 'O cache do dicionário de banco está vazio.';
    Exit;
  end;
  try
    try
      SourceData := GetJSON(DictionaryJSON);
      if not (SourceData is TJSONObject) then
      begin
        AError := 'O cache do dicionário não contém um objeto JSON.';
        Exit;
      end;
      SourceObject := TJSONObject(SourceData);
      if not (SourceObject.Find('tables') is TJSONArray) then
      begin
        AError := 'O cache do dicionário não contém a lista de tabelas.';
        Exit;
      end;
      SourceTables := SourceObject.Arrays['tables'];
      OutputObject := TJSONObject.Create;
      OutputObject.Add('engine', JSONString(SourceObject, 'engine', ''));
      OutputObject.Add('schema', JSONString(SourceObject, 'schema', ''));
      OutputObject.Add('database', JSONString(SourceObject, 'database', ''));
      OutputTables := TJSONArray.Create;
      OutputObject.Add('tables', OutputTables);
      OmittedTables := 0;
      for I := 0 to SourceTables.Count - 1 do
        if Length(OutputObject.AsJSON) + Length(SourceTables.Items[I].AsJSON) +
          256 <= 24000 then
          OutputTables.Add(SourceTables.Items[I].Clone)
        else
          Inc(OmittedTables);
      OutputObject.Add('omitted_tables', OmittedTables);
      OutputObject.Add('truncated_by_table', OmittedTables > 0);
      ATruncated := OmittedTables > 0;
      AData := OutputObject;
      OutputObject := nil;
    except
      on E: Exception do
        AError := 'O cache do dicionário não contém JSON válido: ' + E.Message;
    end;
  finally
    OutputObject.Free;
    SourceData.Free;
  end;
  if AData = nil then Exit;
  Result := True;
end;

function TMNoteAIActionExecutor.ExecuteCompile(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean;
  out AError: string): Boolean;
var
  Build: TMNoteBuildService;
  Arguments: TStringList;
  ExecutableName, WorkingDirectory, Output, LimitedOutput: string;
  Diagnostics: TMNoteDiagnostics;
  OutputObject, DiagnosticObject: TJSONObject;
  DiagnosticArray: TJSONArray;
  I, DiagnosticCount, TotalErrors: Integer;
  FirstErrorMsg: string;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  Build := TMNoteBuildService.Create;
  Arguments := TStringList.Create;
  Diagnostics := TMNoteDiagnostics.Create;
  try
    if not Build.Prepare(FRootPath,
      JSONBoolean(AParameters, 'rebuild', False), ExecutableName,
      WorkingDirectory, Arguments, AError) then Exit;
    if not FProcess.Execute(ExecutableName, Arguments, WorkingDirectory,
      10 * 60 * 1000) then AError := FProcess.LastError;
    Output := FProcess.StdOut + FProcess.StdErr;
    LimitedOutput := LimitText(Output, 30000, ATruncated);
    TMNoteDiagnosticParser.Parse(Output, 'AI Compile', Diagnostics);
    OutputObject := TJSONObject.Create;
    OutputObject.Add('exit_code', FProcess.ExitCode);
    OutputObject.Add('timed_out', FProcess.TimedOut);
    OutputObject.Add('cancelled', FProcess.WasCancelled);
    OutputObject.Add('output', LimitedOutput);
    DiagnosticArray := TJSONArray.Create;
    DiagnosticCount := Diagnostics.Count;
    if DiagnosticCount > 200 then
    begin
      DiagnosticCount := 200;
      ATruncated := True;
    end;

    FirstErrorMsg := '';
    TotalErrors := 0;
    for I := 0 to Diagnostics.Count - 1 do
    begin
      if Diagnostics[I].Severity = mdsError then
      begin
        Inc(TotalErrors);
        if FirstErrorMsg = '' then FirstErrorMsg := Diagnostics[I].MessageText;
      end;
      if I < DiagnosticCount then
      begin
        DiagnosticObject := TJSONObject.Create;
        DiagnosticObject.Add('path', Diagnostics[I].FileName);
        DiagnosticObject.Add('line', Diagnostics[I].Line);
        DiagnosticObject.Add('column', Diagnostics[I].Column);
        DiagnosticObject.Add('severity',
          TMNoteDiagnosticParser.SeverityName(Diagnostics[I].Severity));
        DiagnosticObject.Add('code', Diagnostics[I].Code);
        DiagnosticObject.Add('message', Diagnostics[I].MessageText);
        DiagnosticArray.Add(DiagnosticObject);
      end;
    end;

    if FirstErrorMsg = '' then FirstErrorMsg := FProcess.LastError;
    if FirstErrorMsg = '' then FirstErrorMsg := 'ExitCode ' + IntToStr(FProcess.ExitCode);

    OutputObject.Add('ok', FProcess.ExitCode = 0);
    OutputObject.Add('first_error', FirstErrorMsg);
    OutputObject.Add('total_errors', TotalErrors);
    OutputObject.Add('diagnostics', DiagnosticArray);
    MNoteRememberBuildDiagnostics(Diagnostics);
    if Assigned(FOnIDECommand) then
    begin
      DiagnosticObject := TJSONObject.Create;
      try
        DiagnosticObject.Add('output', Output);
        DiagnosticObject.Add('ok', FProcess.ExitCode = 0);
        NotifyIDE('BuildFinished', DiagnosticObject);
      finally
        DiagnosticObject.Free;
      end;
    end;
    AData := OutputObject;
    Result := (FProcess.ExitCode = 0);
    if Result then AError := ''
    else AError := 'Compilação com falhas. Primeiro erro: ' + FirstErrorMsg;
  finally
    Diagnostics.Free;
    Arguments.Free;
    Build.Free;
  end;
end;

function TMNoteAIActionExecutor.ResultJSON(const AAction: string; ASuccess,
  ATruncated: Boolean; AData: TJSONData; const AError: string): string;
var
  Output: TJSONObject;
begin
  Output := TJSONObject.Create;
  try
    Output.Add('ok', ASuccess);
    Output.Add('action', AAction);
    Output.Add('simulated', False);
    Output.Add('truncated', ATruncated);
    if AData <> nil then Output.Add('data', AData)
    else Output.Add('data', TJSONNull.Create);
    if AError <> '' then Output.Add('error', AError);
    Result := Output.AsJSON;
  finally
    Output.Free;
  end;
end;

procedure TMNoteAIActionExecutor.LogResult(const AAction: string;
  ARole: TMNoteAIRole; ASuccess, ATruncated: Boolean; const AError: string);
var
  LogObject: TJSONObject;
begin
  if not Assigned(FOnLog) then Exit;
  LogObject := TJSONObject.Create;
  try
    LogObject.Add('action', AAction);
    LogObject.Add('role', MNoteAIRoleID(ARole));
    LogObject.Add('ok', ASuccess);
    LogObject.Add('truncated', ATruncated);
    if AError <> '' then LogObject.Add('error', AError);
    FOnLog(Self, LogObject.AsJSON);
  finally
    LogObject.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteReadAILog(AParameters: TJSONObject;
  out AData: TJSONData; out ATruncated: Boolean; out AError: string): Boolean;
var
  Lines, Output: TStringList;
  Filter: string;
  MaxEntries, I: Integer;
  Text: string;
begin
  AError := '';
  ATruncated := False;
  MaxEntries := JSONInteger(AParameters, 'max_entries', 80);
  if (MaxEntries < 1) or (MaxEntries > 1000) then MaxEntries := 80;
  Filter := LowerCase(Trim(JSONString(AParameters, 'filter', '')));
  Lines := TStringList.Create;
  Output := TStringList.Create;
  try
    Lines.Text := AITrace.AsText;
    for I := Lines.Count - 1 downto 0 do
    begin
      if (Filter <> '') and (Pos(Filter, LowerCase(Lines[I])) = 0) then Continue;
      Output.Insert(0, Lines[I]);
      if Output.Count >= MaxEntries then
      begin
        ATruncated := True;
        Break;
      end;
    end;
    Text := LimitText(Output.Text, 20000, ATruncated);
    AData := TJSONObject.Create(['lines', Output.Count, 'log', Text]);
    Result := True;
  finally
    Output.Free;
    Lines.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteSystemAction(const AName: string;
  AParameters: TJSONObject; out AData: TJSONData; out ATruncated: Boolean;
  out AError: string; out AHandled: Boolean): Boolean;
var
  FileName: string;
  Request: TJSONObject;
begin
  Result := False;
  AData := nil;
  ATruncated := False;
  AHandled := True;
  if SameText(AName, 'RunCommand') then
    Result := MNoteAIRunCommand(FProcess, AParameters, FRootPath, AData,
      ATruncated, AError)
  else if SameText(AName, 'InstallProgram') then
    Result := MNoteAIPackageOperation(FProcess, 'install', AParameters, AData,
      ATruncated, AError)
  else if SameText(AName, 'UninstallProgram') then
    Result := MNoteAIPackageOperation(FProcess, 'uninstall', AParameters, AData,
      ATruncated, AError)
  else if SameText(AName, 'UpgradeProgram') then
    Result := MNoteAIPackageOperation(FProcess, 'upgrade', AParameters, AData,
      ATruncated, AError)
  else if SameText(AName, 'SearchProgram') then
    Result := MNoteAIPackageOperation(FProcess, 'search', AParameters, AData,
      ATruncated, AError)
  else if SameText(AName, 'ListInstalledPrograms') then
    Result := MNoteAIPackageOperation(FProcess, 'list', AParameters, AData,
      ATruncated, AError)
  else if SameText(AName, 'DBConnections') then
    Result := MNoteAIDBListConnections(AData, AError)
  else if SameText(AName, 'DBSaveConnection') then
    Result := MNoteAIDBSaveConnection(AParameters, AData, AError)
  else if SameText(AName, 'DBDeleteConnection') then
    Result := MNoteAIDBDeleteConnection(AParameters, AData, AError)
  else if SameText(AName, 'DBTestConnection') then
    Result := MNoteAIDBTestConnection(AParameters, AData, AError)
  else if SameText(AName, 'DBCreateDatabase') then
    Result := MNoteAIDBCreateDatabase(AParameters, AData, AError)
  else if SameText(AName, 'DBListTables') then
    Result := MNoteAIDBListTables(AParameters, AData, ATruncated, AError)
  else if SameText(AName, 'DBQuery') then
    Result := MNoteAIDBQuery(AParameters, AData, ATruncated, AError)
  else if SameText(AName, 'DBExecute') then
    Result := MNoteAIDBExecute(AParameters, AData, AError)
  else if SameText(AName, 'DBExport') then
  begin
    if not ResolveWritablePath(JSONString(AParameters, 'path', ''), FileName,
      AError) then Exit;
    MNoteAIBackupDirectory(ExtractFileDir(FileName));
    MNoteAIBackupFile(FileName);
    Result := MNoteAIDBExport(AParameters, FileName, AData, AError);
    if Result then
    begin
      Request := TJSONObject.Create(['path', FileName]);
      try
        NotifyIDE('FileChanged', Request);
      finally
        Request.Free;
      end;
    end;
  end
  else if SameText(AName, 'DBChart') then
  begin
    Request := TJSONObject(AParameters.Clone);
    try
      if Trim(JSONString(Request, 'save_path', '')) <> '' then
      begin
        if not ResolveWritablePath(JSONString(Request, 'save_path', ''),
          FileName, AError) then Exit;
        Request.Strings['save_path'] := FileName;
      end;
      Result := ExecuteIDECommand('DBChart', Request, AData, AError);
    finally
      Request.Free;
    end;
  end
  else if SameText(AName, 'RemoteServers') then
    Result := MNoteAIRemoteProfiles(AData, AError)
  else if SameText(AName, 'RemoteExec') then
    Result := MNoteAIRemoteExec(AParameters, AData, ATruncated, AError)
  else if SameText(AName, 'RemoteListDir') then
    Result := MNoteAIRemoteListDir(AParameters, AData, ATruncated, AError)
  else if SameText(AName, 'RemoteReadFile') then
    Result := MNoteAIRemoteReadFile(AParameters, AData, ATruncated, AError)
  else if SameText(AName, 'RemoteWriteFile') then
    Result := MNoteAIRemoteWriteFile(AParameters, AData, AError)
  else if SameText(AName, 'RemoteReplaceInFile') then
    Result := MNoteAIRemoteReplaceInFile(AParameters, AData, AError)
  else if SameText(AName, 'RemoteCreateDirectory') then
    Result := MNoteAIRemoteCreateDirectory(AParameters, AData, AError)
  else
    AHandled := False;
end;

function TMNoteAIActionExecutor.DescribeActionsFor(const ARequest: string;
  AReadOnlyOnly: Boolean): string;
var
  Groups, Missing: string;
begin
  Groups := MNoteAISelectToolGroups(ARequest);
  Result := DescribeActions(AReadOnlyOnly, Groups);
  Missing := '';
  if Pos('database', Groups) = 0 then Missing := Missing + ' database (bancos de dados, SQL, gráficos, exportação);';
  if Pos('system', Groups) = 0 then Missing := Missing + ' system (comandos do sistema, instalar/remover programas);';
  if Pos('remote', Groups) = 0 then Missing := Missing + ' remote (servidores SSH);';
  if Pos('web', Groups) = 0 then Missing := Missing + ' web (consultar documentação em sites liberados);';
  if Pos('edit', Groups) > 0 then Missing := Missing + ' core (projeto, tarefas, git, memória e demais ferramentas da IDE);';
  if (Missing <> '') and not AReadOnlyOnly then
    Result := Result + #10'Outros grupos, sob pedido com {"action":"ListTools","parameters":{"group":"nome"}}:' + Missing;
end;

function TMNoteAIActionExecutor.DescribeActions(
  AReadOnlyOnly: Boolean; const AGroups: string): string;
var
  Output: TJSONArray;
  ActionObject: TJSONObject;
  ParameterArray: TJSONArray;
  Descriptor: TMNoteAIActionDescriptor;
  I, J: Integer;
begin
  Output := TJSONArray.Create;
  try
    for I := 0 to FActions.Count - 1 do
    begin
      Descriptor := TMNoteAIActionDescriptor(FActions[I]);
      if AReadOnlyOnly and (Descriptor.Effect <> aaeReadOnly) then Continue;
      if (AGroups <> '*') and (AGroups <> '') then
      begin
        if Pos('only:', AGroups) = 1 then
        begin
          if not SameText(Descriptor.Group, Copy(AGroups, 6, MaxInt)) then
            Continue;
        end
        else if (Pos('edit', AGroups) > 0) and SameText(Descriptor.Group, 'core') then
        begin
          if not MatchText(Descriptor.Name, ['ReadFile', 'FileOutline',
            'SearchProject', 'FindDefinition', 'ReplaceInFile', 'WriteFile',
            'OpenInEditor', 'Compile', 'BuildDiagnostics', 'RunProject',
            'RunTests', 'AskUser', 'ListTools', 'PlanTasks', 'ListTasks',
            'CreateProject']) then
            Continue;
        end
        else if Pos(Descriptor.Group, AGroups) = 0 then Continue;
      end;
      { Formato enxuto: o catálogo vai em todo prompt e modelos locais têm
        orçamento curto. }
      ActionObject := TJSONObject.Create;
      ActionObject.Add('name', Descriptor.Name);
      if Descriptor.Description <> '' then
        ActionObject.Add('description', Descriptor.Description);
      if Descriptor.Effect <> aaeReadOnly then
        ActionObject.Add('effect', MNoteAIActionEffectName(Descriptor.Effect));
      if Descriptor.RequiresConfirmation then
        ActionObject.Add('requires_confirmation', True);
      ParameterArray := TJSONArray.Create;
      for J := 0 to Descriptor.Parameters.Count - 1 do
        ParameterArray.Add(Descriptor.Parameters[J]);
      ActionObject.Add('parameters', ParameterArray);
      Output.Add(ActionObject);
    end;
    Result := Output.AsJSON;
  finally
    Output.Free;
  end;
end;

function TMNoteAIActionExecutor.ActionIsReadOnly(
  const AName: string): Boolean;
var
  Descriptor: TMNoteAIActionDescriptor;
begin
  Descriptor := FindAction(AName);
  Result := (Descriptor <> nil) and (Descriptor.Effect = aaeReadOnly);
end;

function TMNoteAIActionExecutor.ValidateRequestContract(
  const ARequestJSON: string; out AActionName, AError: string): Boolean;
var
  Descriptor: TMNoteAIActionDescriptor;
  Parameters: TJSONObject;
  Data: TJSONData;
begin
  AActionName := '';
  Data := nil;
  Result := ParseRequest(ARequestJSON, Descriptor, Parameters, Data, AError);
  if Result then AActionName := Descriptor.Name;
  Data.Free;
end;

function TMNoteAIActionExecutor.ExecuteRequest(const ARequestJSON: string;
  ARole: TMNoteAIRole; out AResultJSON, AError: string): Boolean;
var
  Descriptor: TMNoteAIActionDescriptor;
  Parameters: TJSONObject;
  RequestData, ResultData: TJSONData;
  Truncated: Boolean;
  ConfirmationReason: string;
  SafetyParams: TStringList;
  Handled: Boolean;
  I: Integer;
  PName, PVal: string;
  PreFile, PreText, PreOld, PreNew: string;
  PreFound: Integer;
begin
  Result := False;
  FLastErrorIsContract := False;
  Truncated := False;
  AResultJSON := '';
  AError := '';
  ResultData := nil;
  if not ParseRequest(ARequestJSON, Descriptor, Parameters, RequestData,
    AError) then
  begin
    FLastErrorIsContract := True;
    AResultJSON := ResultJSON('', False, False, nil, AError);
    Exit;
  end;
  try
    { O MNote2 conhece as pastas do projeto: se a IA informar só o nome do
      arquivo (ou a pasta errada), procura o arquivo existente. }
    if (Parameters <> nil) and (SameText(Descriptor.Name, 'ReadFile') or
      SameText(Descriptor.Name, 'ReplaceInFile') or
      SameText(Descriptor.Name, 'FileOutline') or
      SameText(Descriptor.Name, 'OpenInEditor') or
      (SameText(Descriptor.Name, 'WriteFile') and
       JSONBoolean(Parameters, 'overwrite', False))) and
      (Trim(JSONString(Parameters, 'path', '')) <> '') then
    begin
      PVal := MNoteAIResolveExistingRelative(FRootPath,
        JSONString(Parameters, 'path', ''));
      if PVal <> '' then
      begin
        LogResult(Descriptor.Name + ' (caminho ' + JSONString(Parameters,
          'path', '') + ' → ' + PVal + ')', ARole, True, False, '');
        Parameters.Strings['path'] := PVal;
      end;
    end;
    if (Parameters <> nil) and SameText(Descriptor.Name, 'RunProject') and
      (Trim(JSONString(Parameters, 'file', '')) <> '') then
    begin
      PVal := MNoteAIResolveExistingRelative(FRootPath,
        JSONString(Parameters, 'file', ''));
      if PVal <> '' then Parameters.Strings['file'] := PVal;
    end;
    SafetyParams := TStringList.Create;
    try
      if Parameters <> nil then
        for I := 0 to Parameters.Count - 1 do
        begin
          PName := Parameters.Names[I];
          if Parameters.Items[I].JSONType in [jtArray, jtObject, jtNull] then
            PVal := Parameters.Items[I].AsJSON
          else
            PVal := Parameters.Items[I].AsString;
          { Conteúdo de arquivo não é caminho nem URL. }
          if SameText(PName, 'content') or SameText(PName, 'old_text') or
            SameText(PName, 'new_text') or SameText(PName, 'description') or
            SameText(PName, 'notes') or SameText(PName, 'acceptance_criteria') or
            SameText(PName, 'files_affected') or SameText(PName, 'command') or
            SameText(PName, 'sql') or SameText(PName, 'password') or
            SameText(PName, 'host') or SameText(PName, 'title') or
            SameText(PName, 'url') or SameText(PName, 'files') or
            SameText(PName, 'input') or SameText(PName, 'args') or
            SameText(PName, 'message') or SameText(PName, 'query') or
            SameText(PName, 'steps') or SameText(PName, 'summary') or
            SameText(PName, 'question') or SameText(PName, 'tasks') or
            SameText(PName, 'objective') then
            Continue;
          { Caminhos remotos não são caminhos locais. }
          if (Pos('Remote', Descriptor.Name) = 1) and SameText(PName, 'path') then
            Continue;
          if (SameText(PName, 'path') or SameText(PName, 'file')) and (Trim(PVal) <> '') then
          begin
            if ExtractFileDrive(PVal) <> '' then PVal := ExpandFileName(PVal)
            else PVal := ExpandFileName(IncludeTrailingPathDelimiter(FRootPath) + PVal);
          end;
          SafetyParams.Add(PName + '=' + PVal);
        end;

      for I := 0 to Parameters.Count - 1 do
        if ((Pos('path', LowerCase(Parameters.Names[I])) > 0) or
          SameText(Parameters.Names[I], 'location') or
          SameText(Parameters.Names[I], 'working_dir')) and
          (Parameters.Items[I].JSONType = jtString) and
          MNoteAIIsPlaceholderPath(Parameters.Items[I].AsString) then
        begin
          AError := 'O caminho "' + Parameters.Items[I].AsString +
            '" é um exemplo inventado. Não invente caminhos: use ChooseFolder ' +
            'para o usuário escolher a pasta, AskUser para perguntar, ou ' +
            'ProjectInfo/ListProjectFiles para descobrir caminhos reais.';
          Break;
        end;
      if AError <> '' then
      else if not RoleMayExecute(ARole, Descriptor) then
        AError := 'O papel ' + MNoteAIRoleName(ARole) +
          ' não tem permissão para executar ' + Descriptor.Name + '.'
      else if not FSafety.ValidateAction(Descriptor.Name, SafetyParams, AError) then
        AError := 'Agent Safety: ' + AError
      else if Descriptor.Effect = aaeExternalWrite then
        AError := 'Efeitos externos não são permitidos para a IA.'
      else if SameText(Descriptor.Name, 'ReplaceInFile') and
        (not PrepareReplaceInFile(Parameters, PreFile, PreText, PreOld, PreNew,
          PreFound, AError)) then
        { Recusa antes da prévia: não pede ao usuário para aprovar uma
          alteração vazia ou que não encontra o trecho. }
      else if Descriptor.RequiresConfirmation and
        ((not Assigned(FOnConfirm)) or
         (not FOnConfirm(Self, Descriptor, Parameters, ConfirmationReason))) then
      begin
        if ConfirmationReason = '' then
          ConfirmationReason := 'A execução não foi confirmada pelo usuário.';
        AError := ConfirmationReason;
      end;
    finally
      SafetyParams.Free;
    end;

    if AError = '' then
    begin
      if SameText(Descriptor.Name, 'ReadFile') then
        Result := ExecuteReadFile(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'FileOutline') then
        Result := ExecuteFileOutline(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'SearchProject') then
        Result := ExecuteSearchProject(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'ListSymbols') then
        Result := ExecuteListSymbols(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'FindDefinition') then
        Result := ExecuteFindDefinition(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'DependencyGraph') then
        Result := ExecuteDependencyGraph(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'BuildDiagnostics') then
        Result := ExecuteBuildDiagnostics(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'ListProjectFiles') then
        Result := ExecuteListProjectFiles(Parameters, ResultData, Truncated,
          AError)
      else if SameText(Descriptor.Name, 'GitLog') then
        Result := ExecuteGitLog(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'GitDiff') then
        Result := ExecuteGitDiff(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'DBDictionary') then
        Result := ExecuteDictionary(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'ListTools') then
      begin
        ResultData := TJSONString.Create(DescribeActions(False,
          'only:' + LowerCase(Trim(JSONString(Parameters, 'group', '')))));
        Result := True;
      end
      else if SameText(Descriptor.Name, 'ReadAILog') then
        Result := ExecuteReadAILog(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'Compile') then
        Result := ExecuteCompile(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'WriteFile') then
        Result := ExecuteWriteFile(Parameters, ResultData, AError)
      else if SameText(Descriptor.Name, 'ReplaceInFile') then
        Result := ExecuteReplaceInFile(Parameters, ResultData, AError)
      else if SameText(Descriptor.Name, 'CreateDirectory') then
        Result := ExecuteCreateDirectory(Parameters, ResultData, AError)
      else if SameText(Descriptor.Name, 'AskUser') and
        MNoteAIAutoAnswerFromProject(FRootPath,
          JSONString(Parameters, 'question', ''), PVal) then
      begin
        ResultData := TJSONObject.Create(['answer', PVal, 'answered_by',
          'MNote2', 'note', 'O usuário não foi incomodado: a informação vem do projeto.']);
        Result := True;
      end
      else if SameText(Descriptor.Name, 'ReadProjectMemory') then
      begin
        PVal := MNoteAIReadProjectMemory(FRootPath, 20000);
        if PVal = '' then
          ResultData := TJSONObject.Create(['exists', False, 'path',
            MNoteAIProjectMemoryFile(FRootPath), 'note',
            'MNOTE.md ainda não existe; crie com UpdateProjectMemory.'])
        else
          ResultData := TJSONObject.Create(['exists', True, 'content', PVal]);
        Result := True;
      end
      else if SameText(Descriptor.Name, 'UpdateProjectMemory') then
        Result := ExecuteUpdateMemory(Parameters, ResultData, AError)
      else if SameText(Descriptor.Name, 'ProposePlan') then
        Result := ExecuteIDECommand('ProposePlan', Parameters, ResultData, AError)
      else if SameText(Descriptor.Name, 'PlanTasks') then
        Result := ExecuteIDECommand('PlanTasks', Parameters, ResultData, AError)
      else if SameText(Descriptor.Name, 'RunProject') then
        Result := MNoteAIRunProject(FProcess, Parameters, FRootPath, ResultData,
          Truncated, AError)
      else if SameText(Descriptor.Name, 'RunTests') then
        Result := MNoteAIRunTests(FProcess, Parameters, FRootPath, ResultData,
          Truncated, AError)
      else if SameText(Descriptor.Name, 'GitStatus') then
        Result := MNoteAIGitStatus(FProcess, Parameters, FRootPath, ResultData,
          Truncated, AError)
      else if SameText(Descriptor.Name, 'GitCommit') then
        Result := MNoteAIGitCommit(FProcess, Parameters, FRootPath, ResultData,
          Truncated, AError)
      else if SameText(Descriptor.Name, 'GitBranch') then
        Result := MNoteAIGitBranch(FProcess, Parameters, FRootPath, ResultData,
          Truncated, AError)
      else if SameText(Descriptor.Name, 'SemanticSearch') then
        Result := MNoteAISemanticSearch(Parameters, FRootPath, ResultData,
          Truncated, AError)
      else if SameText(Descriptor.Name, 'WebFetch') then
        Result := MNoteAIWebFetch(Parameters, ResultData, Truncated, AError)
      else if SameText(Descriptor.Name, 'CreateSubtask') then
      begin
        if JSONString(Parameters, 'parent_id', '') = '' then
          AError := 'parent_id é obrigatório em CreateSubtask.'
        else
          Result := ExecuteIDECommand('CreateTask', Parameters, ResultData,
            AError);
      end
      else if SameText(Descriptor.Name, 'OpenInEditor') or
        SameText(Descriptor.Name, 'ProjectInfo') or
        SameText(Descriptor.Name, 'CreateProject') or
        SameText(Descriptor.Name, 'ListTasks') or
        SameText(Descriptor.Name, 'CreateTask') or
        SameText(Descriptor.Name, 'UpdateTask') or
        SameText(Descriptor.Name, 'SaveAll') or
        SameText(Descriptor.Name, 'SaveProject') or
        SameText(Descriptor.Name, 'OpenProject') or
        SameText(Descriptor.Name, 'ReadHistory') or
        SameText(Descriptor.Name, 'ReadOutput') or
        SameText(Descriptor.Name, 'ChooseFolder') or
        SameText(Descriptor.Name, 'AskUser') then
        Result := ExecuteIDECommand(Descriptor.Name, Parameters, ResultData,
          AError)
      else
      begin
        Result := ExecuteSystemAction(Descriptor.Name, Parameters, ResultData,
          Truncated, AError, Handled);
        if not Handled then
          AError := 'Ação sem implementação: ' + Descriptor.Name;
      end;
    end;
    AResultJSON := ResultJSON(Descriptor.Name, Result, Truncated,
      ResultData, AError);
    ResultData := nil;
    LogResult(Descriptor.Name, ARole, Result, Truncated, AError);
  finally
    ResultData.Free;
    RequestData.Free;
  end;
end;

function TMNoteAIActionExecutor.ExecuteUpdateMemory(AParameters: TJSONObject;
  out AData: TJSONData; out AError: string): Boolean;
var
  FileName, Current, Content, Mode, Ignored: string;
  Request: TJSONObject;
begin
  Result := False;
  AData := nil;
  AError := '';
  Content := JSONString(AParameters, 'content', '');
  if Trim(Content) = '' then
  begin
    AError := 'content é obrigatório.';
    Exit;
  end;
  if not ResolveWritablePath('MNOTE.md', FileName, AError) then Exit;
  Mode := LowerCase(Trim(JSONString(AParameters, 'mode', 'append')));
  Current := '';
  if FileExists(FileName) then
    FileToText(FileName, Current, Ignored);
  MNoteAIBackupFile(FileName);
  if (Mode = 'replace') or (Trim(Current) = '') then
  begin
    if (Mode <> 'replace') and (Pos('# ', Content) <> 1) then
      Content := '# Memória do projeto (MNote2)' + LineEnding + LineEnding + Content;
  end
  else
    Content := TrimRight(Current) + LineEnding + LineEnding + Content;
  if not TextToFile(FileName, Content + LineEnding, AError) then Exit;
  Request := TJSONObject.Create(['path', FileName]);
  try
    NotifyIDE('FileChanged', Request);
  finally
    Request.Free;
  end;
  AData := TJSONObject.Create(['path', FileName, 'mode', Mode,
    'chars', Length(Content)]);
  Result := True;
end;

procedure TMNoteAIActionExecutor.Cancel;
begin
  FProcess.Cancel;
end;

end.
