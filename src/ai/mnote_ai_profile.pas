unit mnote_ai_profile;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, SyncObjs, chatgpt, aibase,
  aiagent_memorymap, aiunifiedimage, aiimageproviders, aiimagemodelcatalog,
  aiunifiedvideo, aivideoproviders, aivideomodelcatalog, aitripo3dclient,
  mnote_ai_types, setmain, mnote_ai_trace;

type
  { TMNoteAIProfile }

  TMNoteAIProfile = class
  private
    FConfig: TMNoteAIProfileConfig;
    FClient: TCHATGPT;
    FImageClient: TAIUnifiedImage;
    FVideoClient: TAIUnifiedVideo;
    F3DClient: TAITripo3DClient;
    FMemoryMap: TAIAgentMemoryMap;
    FLock: TCriticalSection;
    FState: string;
    FLastReason: string;
    { Streaming do TCHATGPT: cada pedaço vai para o texto ao vivo do trace,
      que a interface mostra enquanto a IA pensa. Roda no thread da IA. }
    procedure ClientStreamData(Sender: TObject; const AData: WideString);
  public
    constructor Create(ARole: TMNoteAIRole);
    destructor Destroy; override;
    procedure ApplyConfig;
    function Execute(const AQuestion, ADeveloperMessage: string;
      out AResponse, AError: string): Boolean;
    procedure Cancel;
    property Config: TMNoteAIProfileConfig read FConfig;
    property Client: TCHATGPT read FClient;
    property ImageClient: TAIUnifiedImage read FImageClient;
    property VideoClient: TAIUnifiedVideo read FVideoClient;
    property Model3DClient: TAITripo3DClient read F3DClient;
    property MemoryMap: TAIAgentMemoryMap read FMemoryMap;
    property State: string read FState;
    property LastReason: string read FLastReason write FLastReason;
  end;

  { TMNoteAIProfiles }

  TMNoteAIProfiles = class
  private
    FItems: array[TMNoteAIRole] of TMNoteAIProfile;
    FTimeoutMS: Integer;
    FMaxCalls: Integer;
    FMaxEstimatedTokens: Integer;
    FMaxToolRounds: Integer;
    FAgentMaxToolRounds: Integer;
    FAgentMaxCalls: Integer;
    FAgentMaxEstimatedTokens: Integer;
    FAgentMaxDurationMinutes: Integer;
    FQwen3NoThink: Boolean;
    FPreviewChanges: Boolean;
    FWebAllowedDomains: TStringList;
    function ContainsSensitiveConfiguration(const AText: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    function Profile(ARole: TMNoteAIRole): TMNoteAIProfile;
    function SaveToFile(const AFileName: string; out AError: string): Boolean;
    function LoadFromFile(const AFileName: string; out AError: string): Boolean;
    procedure CancelAll;
    property TimeoutMS: Integer read FTimeoutMS write FTimeoutMS;
    property MaxCalls: Integer read FMaxCalls write FMaxCalls;
    property MaxEstimatedTokens: Integer read FMaxEstimatedTokens
      write FMaxEstimatedTokens;
    property MaxToolRounds: Integer read FMaxToolRounds write FMaxToolRounds;
    { Limites quando a IA está AGINDO (pode alterar arquivos, compilar,
      instalar...). Uma tarefa real leva várias rodadas: ler, alterar,
      compilar, corrigir. Valem o maior entre estes e os limites gerais. }
    property AgentMaxToolRounds: Integer read FAgentMaxToolRounds
      write FAgentMaxToolRounds;
    property AgentMaxCalls: Integer read FAgentMaxCalls write FAgentMaxCalls;
    property AgentMaxEstimatedTokens: Integer read FAgentMaxEstimatedTokens
      write FAgentMaxEstimatedTokens;
    property AgentMaxDurationMinutes: Integer read FAgentMaxDurationMinutes
      write FAgentMaxDurationMinutes;
    { Qwen3: envia /no_think nas chamadas (mais rápido, sem bloco <think>). }
    property Qwen3NoThink: Boolean read FQwen3NoThink write FQwen3NoThink;
    { Mostra o diff e pede Aplicar/Rejeitar antes de gravar fontes. }
    property PreviewChanges: Boolean read FPreviewChanges write FPreviewChanges;
    { Domínios que a ação WebFetch pode consultar. }
    property WebAllowedDomains: TStringList read FWebAllowedDomains;
  end;

procedure MNoteAIRoleProviders(ARole: TMNoteAIRole; AList: TStrings);
function MNoteAIRoleProviderName(ARole: TMNoteAIRole; AProviderIdx: Integer): string;
procedure MNoteAIRoleSuggestedModels(ARole: TMNoteAIRole; AProviderIdx: Integer;
  AList: TStrings);
function MNoteAIRoleDefaultModel(ARole: TMNoteAIRole; AProviderIdx: Integer): string;
procedure MNoteAIRoleProviderMeta(ARole: TMNoteAIRole; AProviderIdx: Integer;
  out ARequiresToken, AUsesEndpoint: Boolean; out ADefaultEndpoint: string);

implementation

procedure MNoteAIRoleProviders(ARole: TMNoteAIRole; AList: TStrings);
var
  I: Integer;
  Info: TAIVideoModelInfo;
begin
  if AList = nil then Exit;
  AList.Clear;
  case ARole of
    airImage:
      GetAIImageProviders(AList);
    airVideo:
      begin
        for I := 0 to AIVideoModelCount - 1 do
          if GetAIVideoModelInfo(I, Info) and (AList.IndexOf(Info.Provider) < 0) then
            AList.Add(Info.Provider);
      end;
    air3DModel:
      AList.Add('Tripo3D');
  else
    begin
      AList.Add('OpenAI');
      AList.Add('OpenRouter');
      AList.Add('Cerebras');
      AList.Add('Local (Ollama)');
      AList.Add('Google Gemini');
      AList.Add('Anthropic Claude');
    end;
  end;
end;

function MNoteAIRoleProviderName(ARole: TMNoteAIRole;
  AProviderIdx: Integer): string;
var
  List: TStringList;
begin
  Result := '';
  List := TStringList.Create;
  try
    MNoteAIRoleProviders(ARole, List);
    if (AProviderIdx >= 0) and (AProviderIdx < List.Count) then
      Result := List[AProviderIdx];
  finally
    List.Free;
  end;
end;

procedure MNoteAIRoleSuggestedModels(ARole: TMNoteAIRole; AProviderIdx: Integer;
  AList: TStrings);
var
  ProviderName: string;
begin
  if AList = nil then Exit;
  AList.Clear;
  ProviderName := MNoteAIRoleProviderName(ARole, AProviderIdx);
  case ARole of
    airImage:
      if ProviderName <> '' then
        GetAIImageModelsForProvider(ProviderName, AList, True);
    airVideo:
      if ProviderName <> '' then
        GetAIVideoModelsForProvider(ProviderName, AList, True);
    air3DModel:
      GetTripo3DGenerationModels(AList);
  else
    case AProviderIdx of
      0: // OpenAI
        begin
          AList.Add('gpt-4o');
          AList.Add('gpt-4o-mini');
          AList.Add('o3-mini');
          AList.Add('gpt-4-turbo');
        end;
      1: // OpenRouter
        begin
          AList.Add('meta-llama/llama-3-8b-instruct:free');
          AList.Add('google/gemma-2-9b-it:free');
          AList.Add('deepseek/deepseek-r1:free');
        end;
      2: // Cerebras
        begin
          AList.Add('qwen-3-235b');
          AList.Add('llama3.1-8b');
          AList.Add('llama-3.3-70b');
        end;
      3: // Local (Ollama)
        begin
          AList.Add('llama3.2:3b');
          AList.Add('qwen2.5:1.5b');
          AList.Add('deepseek-r1:1.5b');
          AList.Add('deepseek-r1:8b');
        end;
      4: // Google Gemini
        begin
          AList.Add('gemini-2.5-flash');
          AList.Add('gemini-2.5-pro');
          AList.Add('gemini-2.0-flash');
          AList.Add('gemini-1.5-flash');
        end;
      5: // Anthropic Claude
        begin
          AList.Add('claude-3-5-sonnet-20241022');
          AList.Add('claude-3-5-haiku-20241022');
        end;
    end;
  end;
end;

function MNoteAIRoleDefaultModel(ARole: TMNoteAIRole;
  AProviderIdx: Integer): string;
var
  Models: TStringList;
  ProviderName: string;
begin
  Result := '';
  ProviderName := MNoteAIRoleProviderName(ARole, AProviderIdx);
  if ARole = airImage then
  begin
    Result := GetAIImageDefaultModel(ProviderName);
    if Result <> '' then Exit;
  end
  else if ARole = airVideo then
  begin
    Result := GetAIVideoDefaultModel(ProviderName);
    if Result <> '' then Exit;
  end;
  Models := TStringList.Create;
  try
    MNoteAIRoleSuggestedModels(ARole, AProviderIdx, Models);
    if Models.Count > 0 then Result := Models[0];
  finally
    Models.Free;
  end;
end;

procedure MNoteAIRoleProviderMeta(ARole: TMNoteAIRole; AProviderIdx: Integer;
  out ARequiresToken, AUsesEndpoint: Boolean; out ADefaultEndpoint: string);
var
  ProviderName: string;
  I: Integer;
  ImgInfo: TAIImageModelInfo;
  VidInfo: TAIVideoModelInfo;
begin
  ARequiresToken := True;
  AUsesEndpoint := False;
  ADefaultEndpoint := '';
  ProviderName := MNoteAIRoleProviderName(ARole, AProviderIdx);
  case ARole of
    airImage:
      for I := 0 to AIImageModelCount - 1 do
        if GetAIImageModelInfo(I, ImgInfo) and SameText(ImgInfo.Provider, ProviderName) then
        begin
          ARequiresToken := ImgInfo.RequiresAPIKey;
          AUsesEndpoint := ImgInfo.IsLocalServer;
          ADefaultEndpoint := ImgInfo.DefaultEndpoint;
          Exit;
        end;
    airVideo:
      for I := 0 to AIVideoModelCount - 1 do
        if GetAIVideoModelInfo(I, VidInfo) and SameText(VidInfo.Provider, ProviderName) then
        begin
          ARequiresToken := VidInfo.RequiresAPIKey;
          AUsesEndpoint := VidInfo.IsLocalServer;
          ADefaultEndpoint := VidInfo.DefaultEndpoint;
          Exit;
        end;
    air3DModel:
      begin
        ARequiresToken := True;
        AUsesEndpoint := True;
        ADefaultEndpoint := Tripo3DV3BaseURL;
      end;
  else
    begin
      ARequiresToken := AProviderIdx in [0, 1, 2, 4, 5];
      AUsesEndpoint := AProviderIdx = 3;
      ADefaultEndpoint := '';
    end;
  end;
end;

constructor TMNoteAIProfile.Create(ARole: TMNoteAIRole);
begin
  inherited Create;
  FConfig := TMNoteAIProfileConfig.Create(ARole);
  FClient := TCHATGPT.Create(nil);
  FClient.OnStreamData := @ClientStreamData;
  if ARole = airImage then
    FImageClient := TAIUnifiedImage.Create(nil)
  else if ARole = airVideo then
    FVideoClient := TAIUnifiedVideo.Create(nil)
  else if ARole = air3DModel then
    F3DClient := TAITripo3DClient.Create(nil);
  FMemoryMap := TAIAgentMemoryMap.Create(nil);
  FMemoryMap.FlowName := 'MNote2/' + MNoteAIRoleName(ARole);
  FMemoryMap.StoreFullPrompt := False;
  FMemoryMap.StoreFullResponse := False;
  FMemoryMap.RedactSensitiveData := True;
  FMemoryMap.DetectInformationLoss := True;
  FLock := TCriticalSection.Create;
  FState := 'idle';
  FLastReason := 'Perfil criado pelo TMNoteAIService.';
end;

destructor TMNoteAIProfile.Destroy;
begin
  Cancel;
  FLock.Free;
  FMemoryMap.Free;
  F3DClient.Free;
  FVideoClient.Free;
  FImageClient.Free;
  FClient.Free;
  FConfig.Free;
  inherited Destroy;
end;

procedure TMNoteAIProfile.ApplyConfig;
var
  ProviderName, DefaultEp: string;
  RequiresToken, UsesEndpoint: Boolean;
begin
  if MNoteAIRoleIsMedia(FConfig.Role) then
  begin
    ProviderName := MNoteAIRoleProviderName(FConfig.Role, FConfig.Provider);
    MNoteAIRoleProviderMeta(FConfig.Role, FConfig.Provider, RequiresToken,
      UsesEndpoint, DefaultEp);
    case FConfig.Role of
      airImage:
        if FImageClient <> nil then
        begin
          FImageClient.ProviderKind := TAIImageProviderFactory.KindFromName(ProviderName);
          FImageClient.Model := FConfig.ModelName;
          if Trim(FConfig.Endpoint) <> '' then
            FImageClient.Endpoint := Trim(FConfig.Endpoint)
          else
            FImageClient.Endpoint := DefaultEp;
          if RequiresToken and Assigned(FSetMain) then
            FImageClient.Token := FSetMain.CHATGPT
          else
            FImageClient.Token := '';
          FImageClient.Timeout := FConfig.TimeoutMS;
        end;
      airVideo:
        if FVideoClient <> nil then
        begin
          FVideoClient.ProviderKind := TAIVideoProviderFactory.KindFromName(ProviderName);
          FVideoClient.Model := FConfig.ModelName;
          if Trim(FConfig.Endpoint) <> '' then
            FVideoClient.Endpoint := Trim(FConfig.Endpoint)
          else
            FVideoClient.Endpoint := DefaultEp;
          if RequiresToken and Assigned(FSetMain) then
            FVideoClient.Token := FSetMain.CHATGPT
          else
            FVideoClient.Token := '';
          FVideoClient.Timeout := FConfig.TimeoutMS;
        end;
      air3DModel:
        if F3DClient <> nil then
        begin
          if FConfig.ModelName <> '' then
            F3DClient.ModelVersion := FConfig.ModelName;
          if Trim(FConfig.Endpoint) <> '' then
            F3DClient.BaseURL := Trim(FConfig.Endpoint)
          else
            F3DClient.BaseURL := DefaultEp;
          if Assigned(FSetMain) and (Trim(FSetMain.CHATGPT) <> '') then
            F3DClient.APIKey := Trim(FSetMain.CHATGPT);
        end;
    end;
    Exit;
  end;

  if (FConfig.Provider >= Ord(Low(TAIProvider))) and
    (FConfig.Provider <= Ord(High(TAIProvider))) then
    FClient.Provider := TAIProvider(FConfig.Provider);
  if FConfig.ModelName <> '' then FClient.CustomModel := FConfig.ModelName;
  if FConfig.Endpoint <> '' then FClient.LocalIP := FConfig.Endpoint;
  if FClient.Provider = AIP_LOCAL then
    FClient.TOKEN := ''
  else if Assigned(FSetMain) then
    FClient.TOKEN := FSetMain.CHATGPT;
  FClient.MaxTokens := FConfig.OutputBudget;
  FClient.Temperature := FConfig.Temperature;
  { Recebe a resposta em pedaços (SSE) para mostrar o texto ao vivo. }
  FClient.Streaming := True;
end;

procedure TMNoteAIProfile.ClientStreamData(Sender: TObject;
  const AData: WideString);
begin
  AITrace.LiveAppend(UTF8Encode(AData));
end;

function TMNoteAIProfile.Execute(const AQuestion, ADeveloperMessage: string;
  out AResponse, AError: string): Boolean;
var
  TempOut: string;
begin
  AResponse := '';
  AError := '';
  if not FConfig.Enabled then
  begin
    AError := 'O perfil ' + MNoteAIRoleName(FConfig.Role) + ' está desabilitado.';
    FLastReason := AError;
    Exit(False);
  end;
  FLock.Acquire;
  try
    FState := 'sending';
    ApplyConfig;
    AITrace.LiveBegin(MNoteAIRoleName(FConfig.Role));
    if FConfig.Role = airImage then
    begin
      TempOut := IncludeTrailingPathDelimiter(GetTempDir) + 'mnote2_test_image.png';
      Result := (FImageClient <> nil) and FImageClient.Generate(AQuestion, TempOut);
      if Result then
      begin
        AResponse := 'Imagem gerada com sucesso em: ' + TempOut;
        FState := 'completed';
      end
      else
      begin
        if FImageClient <> nil then AError := FImageClient.LastError;
        if AError = '' then AError := 'Falha ao gerar imagem no provedor selecionado.';
        FState := 'failed';
      end;
      Exit;
    end
    else if FConfig.Role = airVideo then
    begin
      TempOut := IncludeTrailingPathDelimiter(GetTempDir) + 'mnote2_test_video.mp4';
      Result := (FVideoClient <> nil) and FVideoClient.GenerateTextToVideo(AQuestion, TempOut);
      if Result then
      begin
        AResponse := 'Filme gerado com sucesso em: ' + TempOut;
        FState := 'completed';
      end
      else
      begin
        if FVideoClient <> nil then AError := FVideoClient.LastError;
        if AError = '' then AError := 'Falha ao gerar filme no provedor selecionado.';
        FState := 'failed';
      end;
      Exit;
    end
    else if FConfig.Role = air3DModel then
    begin
      Result := (F3DClient <> nil) and F3DClient.GenerateFromText(AQuestion);
      if Result then
      begin
        AResponse := 'Tarefa 3D enviada com sucesso (TaskId: ' + F3DClient.LastTaskId + ').';
        FState := 'completed';
      end
      else
      begin
        if F3DClient <> nil then AError := F3DClient.LastError;
        if AError = '' then AError := 'Falha ao gerar modelo 3D no Tripo3D.';
        FState := 'failed';
      end;
      Exit;
    end;

    FClient.Dev := ADeveloperMessage;
    Result := FClient.SendQuestion(AQuestion);
    AResponse := FClient.Response;
    if not Result then
    begin
      AError := FClient.LastError;
      if AError = '' then AError := 'O provider não retornou uma resposta válida.';
      FState := 'failed';
    end
    else
      FState := 'completed';
  finally
    FLock.Release;
  end;
end;

procedure TMNoteAIProfile.Cancel;
begin
  if FImageClient <> nil then FImageClient.Cancel;
  if FVideoClient <> nil then FVideoClient.Cancel;
  FClient.Cancel;
  FState := 'canceled';
end;

constructor TMNoteAIProfiles.Create;
var
  Role: TMNoteAIRole;
begin
  inherited Create;
  for Role := Low(TMNoteAIRole) to High(TMNoteAIRole) do
    FItems[Role] := TMNoteAIProfile.Create(Role);
  FTimeoutMS := 300000;
  FMaxCalls := 16;
  FMaxEstimatedTokens := 80000;
  FMaxToolRounds := 8;
  FAgentMaxToolRounds := 30;
  FAgentMaxCalls := 60;
  FAgentMaxEstimatedTokens := 400000;
  FAgentMaxDurationMinutes := 60;
  FQwen3NoThink := True;
  FPreviewChanges := True;
  FWebAllowedDomains := TStringList.Create;
  FWebAllowedDomains.CommaText := 'docs.python.org,wiki.freepascal.org,' +
    'www.freepascal.org,forum.lazarus.freepascal.org,lazarus-ccr.sourceforge.io,' +
    'learn.microsoft.com,developer.mozilla.org,pypi.org,github.com,' +
    'raw.githubusercontent.com,stackoverflow.com,www.postgresql.org,' +
    'dev.mysql.com,www.sqlite.org,docs.oracle.com';
end;

destructor TMNoteAIProfiles.Destroy;
var
  Role: TMNoteAIRole;
begin
  CancelAll;
  for Role := Low(TMNoteAIRole) to High(TMNoteAIRole) do
    FItems[Role].Free;
  FWebAllowedDomains.Free;
  inherited Destroy;
end;

function TMNoteAIProfiles.Profile(ARole: TMNoteAIRole): TMNoteAIProfile;
begin
  Result := FItems[ARole];
end;

function TMNoteAIProfiles.ContainsSensitiveConfiguration(
  const AText: string): Boolean;
var
  Value: string;
begin
  Value := LowerCase(AText);
  Result := (Pos('"token"', Value) > 0) or
    (Pos('"password"', Value) > 0) or (Pos('"api_key"', Value) > 0) or
    (Pos('token=', Value) > 0) or (Pos('password=', Value) > 0) or
    (Pos('api_key=', Value) > 0);
end;

function TMNoteAIProfiles.SaveToFile(const AFileName: string;
  out AError: string): Boolean;
var
  Root, ProfilesObject: TJSONObject;
  Role: TMNoteAIRole;
  Lines: TStringList;
  JSONText, TempFile: string;
begin
  Result := False;
  AError := '';
  Root := TJSONObject.Create;
  Lines := TStringList.Create;
  try
    Root.Add('schema_version', 1);
    Root.Add('timeout_ms', FTimeoutMS);
    Root.Add('max_calls', FMaxCalls);
    Root.Add('max_estimated_tokens', FMaxEstimatedTokens);
    Root.Add('max_tool_rounds', FMaxToolRounds);
    Root.Add('agent_max_tool_rounds', FAgentMaxToolRounds);
    Root.Add('agent_max_calls', FAgentMaxCalls);
    Root.Add('agent_max_estimated_tokens', FAgentMaxEstimatedTokens);
    Root.Add('agent_max_duration_minutes', FAgentMaxDurationMinutes);
    Root.Add('qwen3_no_think', FQwen3NoThink);
    Root.Add('preview_changes', FPreviewChanges);
    Root.Add('web_allowed_domains', TJSONString.Create(FWebAllowedDomains.CommaText));
    ProfilesObject := TJSONObject.Create;
    Root.Add('profiles', ProfilesObject);
    for Role := Low(TMNoteAIRole) to High(TMNoteAIRole) do
      ProfilesObject.Add(MNoteAIRoleID(Role), FItems[Role].Config.ToJSON);
    JSONText := Root.FormatJSON;
    if ContainsSensitiveConfiguration(JSONText) then
    begin
      AError := 'A configuração contém um segredo e não será salva.';
      Exit;
    end;
    ForceDirectories(ExtractFilePath(AFileName));
    TempFile := AFileName + '.tmp';
    Lines.Text := JSONText;
    Lines.SaveToFile(TempFile);
    if FileExists(AFileName) and (not DeleteFile(AFileName)) then
    begin AError := 'Não foi possível substituir a configuração.'; Exit; end;
    if not RenameFile(TempFile, AFileName) then
    begin AError := 'Não foi possível concluir a gravação da configuração.'; Exit; end;
    Result := True;
  except
    on E: Exception do AError := E.Message;
  end;
  Lines.Free;
  Root.Free;
end;

function TMNoteAIProfiles.LoadFromFile(const AFileName: string;
  out AError: string): Boolean;
var
  Lines: TStringList;
  Data: TJSONData;
  Root, ProfilesObject: TJSONObject;
  Role: TMNoteAIRole;
  ConfigError: string;
begin
  Result := False;
  AError := '';
  if not FileExists(AFileName) then Exit(True);
  Lines := TStringList.Create;
  Data := nil;
  try
    Lines.LoadFromFile(AFileName);
    if ContainsSensitiveConfiguration(Lines.Text) then
    begin AError := 'Configuração rejeitada porque contém segredo.'; Exit; end;
    Data := GetJSON(Lines.Text);
    if not (Data is TJSONObject) then
    begin AError := 'Objeto JSON esperado.'; Exit; end;
    Root := TJSONObject(Data);
    if not (Root.Find('profiles') is TJSONObject) then
    begin AError := 'Objeto profiles ausente.'; Exit; end;
    ProfilesObject := TJSONObject(Root.Find('profiles'));
    if Root.Find('timeout_ms') <> nil then FTimeoutMS := Root.Integers['timeout_ms'];
    if Root.Find('max_calls') <> nil then FMaxCalls := Root.Integers['max_calls'];
    if Root.Find('max_estimated_tokens') <> nil then
      FMaxEstimatedTokens := Root.Integers['max_estimated_tokens'];
    if Root.Find('max_tool_rounds') <> nil then
      FMaxToolRounds := Root.Integers['max_tool_rounds'];
    if FMaxToolRounds < 1 then FMaxToolRounds := 1;
    if FMaxToolRounds > 32 then FMaxToolRounds := 32;
    if Root.Find('agent_max_tool_rounds') <> nil then
      FAgentMaxToolRounds := Root.Integers['agent_max_tool_rounds'];
    if Root.Find('agent_max_calls') <> nil then
      FAgentMaxCalls := Root.Integers['agent_max_calls'];
    if Root.Find('agent_max_estimated_tokens') <> nil then
      FAgentMaxEstimatedTokens := Root.Integers['agent_max_estimated_tokens'];
    if Root.Find('agent_max_duration_minutes') <> nil then
      FAgentMaxDurationMinutes := Root.Integers['agent_max_duration_minutes'];
    if Root.Find('qwen3_no_think') <> nil then
      FQwen3NoThink := Root.Booleans['qwen3_no_think'];
    if Root.Find('preview_changes') <> nil then
      FPreviewChanges := Root.Booleans['preview_changes'];
    if Root.Find('web_allowed_domains') <> nil then
      FWebAllowedDomains.CommaText := Root.Strings['web_allowed_domains'];
    if FAgentMaxToolRounds < 1 then FAgentMaxToolRounds := 1;
    if FAgentMaxToolRounds > 100 then FAgentMaxToolRounds := 100;
    if FAgentMaxDurationMinutes < 1 then FAgentMaxDurationMinutes := 1;
    for Role := Low(TMNoteAIRole) to High(TMNoteAIRole) do
    begin
      if not (ProfilesObject.Find(MNoteAIRoleID(Role)) is TJSONObject) then
      begin
        if Role in [airVideo, air3DModel] then
          Continue;
        AError := 'Perfil ausente: ' + MNoteAIRoleName(Role);
        Exit;
      end;
      FItems[Role].Config.FromJSON(
        TJSONObject(ProfilesObject.Find(MNoteAIRoleID(Role))));
      if not FItems[Role].Config.Validate(ConfigError) then
      begin AError := MNoteAIRoleName(Role) + ': ' + ConfigError; Exit; end;
    end;
    Result := True;
  except
    on E: Exception do AError := E.Message;
  end;
  Data.Free;
  Lines.Free;
end;

procedure TMNoteAIProfiles.CancelAll;
var
  Role: TMNoteAIRole;
begin
  for Role := Low(TMNoteAIRole) to High(TMNoteAIRole) do
    FItems[Role].Cancel;
end;

end.
