program multiarm_panel_test;

{$mode objfpc}{$H+}
{$codepage utf8}
{$IFDEF WINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, SysUtils, Classes, sockets
  {$IFDEF WINDOWS}, Windows, WinSock2{$ENDIF},
  mnote_multiarm_client, mnote_multiarm_panel, mnote_multiarm_language,
  mnote_completion_types, mnote_multiarm_completion_provider, mnote_i18n;

type
  THelper = class
  public
    ProblemsCalls: Integer;
    LastProblemCount: Integer;
    LastNavLine: Integer;
    ActiveFileName: string;
    ActiveSource: string;
    procedure GetProg(Sender: TObject; out AFileName, ASource: string);
    procedure OnLoc(Sender: TObject; const AFileName: string; ALine: Integer);
    procedure OnProb(Sender: TObject; AClient: TMNoteMultiArmClient);
    procedure OnNames(Sender: TObject);
  end;

  TM5AppMock = class
  public
    PickCount, LaunchCount: Integer;
    PickedExe, LastExe, LastArg: string;
    RunningState: Boolean;
    function PickExe(out APath: string): Boolean;
    function LaunchApp(const AExe, AArg: string): Boolean;
    function CheckRunning(const AExe: string): Boolean;
  end;

function TM5AppMock.PickExe(out APath: string): Boolean;
begin
  Inc(PickCount);
  APath := PickedExe;
  Result := PickedExe <> '';
end;

function TM5AppMock.LaunchApp(const AExe, AArg: string): Boolean;
begin
  Inc(LaunchCount);
  LastExe := AExe;
  LastArg := AArg;
  Result := True;
end;

function TM5AppMock.CheckRunning(const AExe: string): Boolean;
begin
  if AExe = '' then;
  Result := RunningState;
end;

procedure THelper.GetProg(Sender: TObject; out AFileName, ASource: string);
begin
  AFileName := ActiveFileName;
  ASource := ActiveSource;
end;

procedure THelper.OnNames(Sender: TObject);
begin
  if Sender is TfrmMultiArmPanel then
    MNoteMultiArmLanguage.SetDynamicNames(
      TfrmMultiArmPanel(Sender).Client.Cameras,
      TfrmMultiArmPanel(Sender).Client.Areas,
      TfrmMultiArmPanel(Sender).Client.Objects);
end;

procedure THelper.OnLoc(Sender: TObject; const AFileName: string; ALine: Integer);
begin
  LastNavLine := ALine;
end;

procedure THelper.OnProb(Sender: TObject; AClient: TMNoteMultiArmClient);
begin
  Inc(ProblemsCalls);
  if AClient <> nil then LastProblemCount := AClient.ProblemCount;
end;

procedure Check(ACond: Boolean; const AMsg: string);
begin
  if not ACond then raise Exception.Create(AMsg);
end;

function SetNB(S: sockets.TSocket): Boolean;
{$IFDEF WINDOWS}
var M: u_long;
begin
  M := 1;
  Result := ioctlsocket(WinSock2.TSocket(S), LongInt(FIONBIO), @M) = 0;
end;
{$ELSE}
begin
  Result := True;
end;
{$ENDIF}

procedure SendSrv(S: sockets.TSocket; const J: string);
var P: RawByteString;
begin
  P := RawByteString(J) + #10;
  fpSend(S, @P[1], Length(P), 0);
end;

var
  ListenSock, CliSock: sockets.TSocket;
  Addr: TInetSockAddr;
  Len: TSockLen;
  Port: Word;
  Panel: TfrmMultiArmPanel;
  Hlp: THelper;
  Buf, Err: string;
  Checks: Integer;

  procedure PumpUI(Ms: Integer = 80);
  var El: Integer;
  begin
    El := 0;
    while El < Ms do
    begin
      Panel.Client.Poll;
      Application.ProcessMessages;
      Sleep(10);
      Inc(El, 10);
    end;
  end;

  function RecvSrv(MaxMs: Integer = 500): string;
  var
    B: array[0..4095] of Byte;
    G, NL, El: Integer;
    Ch: string;
  begin
    El := 0;
    while El < MaxMs do
    begin
      NL := Pos(#10, Buf);
      if NL > 0 then
      begin
        Result := Copy(Buf, 1, NL - 1);
        Delete(Buf, 1, NL);
        Exit;
      end;
      G := fpRecv(CliSock, @B[0], SizeOf(B), 0);
      if G > 0 then
      begin
        SetLength(Ch, G);
        Move(B[0], Ch[1], G);
        Buf := Buf + Ch;
        Continue;
      end;
      PumpUI(10);
      Inc(El, 10);
    end;
    Result := '';
  end;

var
  CmdLineStr, CfgDir, CfgFile: string;
  AcceptIter: Integer;
  SL: TStringList;
  Ctx: TMNoteCompletionContext;
  CompItems: TMNoteCompletionItems;
  Prov: TMNoteMultiArmCompletionProvider;
  PanelEn: TfrmMultiArmPanel;
  M5Dir, M5Exe, M5Prog, M5Ini, M5Msg: string;
  M5Mock: TM5AppMock;
  CompItem: TMNoteCompletionItem;
begin
  Checks := 0;
  RequireDerivedFormResource := False;
  Application.Initialize;

  ListenSock := fpSocket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  Check(ListenSock <> sockets.TSocket(-1), 'socket falhou');
  FillChar(Addr, SizeOf(Addr), 0);
  Addr.sin_family := AF_INET;
  Addr.sin_port := 0;
  Addr.sin_addr.s_addr := htonl($7F000001);
  Check(fpBind(ListenSock, @Addr, SizeOf(Addr)) = 0, 'bind falhou');
  Check(fpListen(ListenSock, 2) = 0, 'listen falhou');
  Len := SizeOf(Addr);
  Check(fpGetSockName(ListenSock, @Addr, @Len) = 0, 'getsockname falhou');
  Port := ntohs(Addr.sin_port);
  SetNB(ListenSock);

  Hlp := THelper.Create;
  Hlp.ActiveFileName := 'teste.mpas';
  Hlp.ActiveSource := 'program Teste;' + LineEnding + 'begin' + LineEnding + '  Esperar(10);' + LineEnding + 'end.';
  CfgDir := IncludeTrailingPathDelimiter(GetTempDir) + 'mnote_m4_cfg_' + IntToStr(GetTickCount64);
  ForceDirectories(CfgDir);
  {$IFDEF WINDOWS}SetEnvironmentVariable('MULTISUITE_CONFIG_DIR', PChar(CfgDir));{$ENDIF}
  CfgFile := IncludeTrailingPathDelimiter(CfgDir) + MNOTE_MULTIARM_IDE_FILENAME;
  SL := TStringList.Create;
  try
    SL.Text := Format('{"host":"127.0.0.1","port":%d,"password":"pwd-ui"}', [Port]);
    SL.SaveToFile(CfgFile);
  finally
    SL.Free;
  end;

  Panel := TfrmMultiArmPanel.Create(nil);
  try
  try
    Panel.OnGetProgram := @Hlp.GetProg;
    Panel.OnEditorLocation := @Hlp.OnLoc;
    Panel.OnProblemsUpdated := @Hlp.OnProb;
    Panel.OnNamesUpdated := @Hlp.OnNames;
    Panel.Show;
    PumpUI(40);

    Check(Pos('DESCONECTADO', Panel.TargetBannerText) > 0, 'banner inicial incorreto');
    Inc(Checks);

    { Item 1: conectar clicando no botao Conectar via multiarm_ide.json }
    Panel.BtnConnect.Click;
    CliSock := sockets.TSocket(-1);
    Len := SizeOf(Addr);
    AcceptIter := 0;
    while (CliSock = sockets.TSocket(-1)) and (AcceptIter < 200) do
    begin
      CliSock := fpAccept(ListenSock, @Addr, @Len);
      if CliSock = sockets.TSocket(-1) then
      begin
        Sleep(5);
        Inc(AcceptIter);
      end;
    end;
    Check(CliSock <> sockets.TSocket(-1), 'servidor falso nao aceitou ligacao');
    SetNB(CliSock);
    Buf := '';

    CmdLineStr := RecvSrv;
    Check(Pos('"hello"', CmdLineStr) > 0, 'nao enviou hello');
    SendSrv(CliSock, '{"event":"hello","version":1,"robot":"Doctor","simulated":true,"state":"parado"}');
    SendSrv(CliSock, '{"event":"robot","simulated":true,"enabled":true,"alarm":"","joints":[1,2,3],"gripper":0}');
    PumpUI(80);
    CmdLineStr := RecvSrv;
    Check(Pos('"names"', CmdLineStr) > 0, 'nao enviou names: ' + CmdLineStr);
    Check(Pos('SIMULAÇÃO', Panel.TargetBannerText) > 0, 'banner SIMULAÇÃO ausente: ' + Panel.TargetBannerText);
    Check(Panel.BtnRun.Enabled and Panel.BtnStep.Enabled and Panel.BtnStop.Enabled, 'botoes nao habilitaram');
    Inc(Checks);

    { Item 10: nomes vindos do canal completam dentro de aspas }
    SendSrv(CliSock, '{"event":"names","cameras":["cam_mesa"],"areas":["zona_a"],"objects":["peca_1"]}');
    PumpUI(60);
    Ctx := TMNoteCompletionContext.Create;
    CompItems := TMNoteCompletionItems.Create;
    Prov := TMNoteMultiArmCompletionProvider.Create;
    try
      Ctx.LanguageID := 'multiarm';
      Ctx.FileName := 'teste.mpas';
      Ctx.TextBeforeCursor := '  Visao.Ler(''cam_';
      Ctx.DocumentText := Ctx.TextBeforeCursor;
      Ctx.CursorLine := 1;
      Ctx.CursorColumn := Length(Ctx.TextBeforeCursor) + 1;
      Prov.Collect(Ctx, CompItems);
      Check(CompItems.FindByInsertText('cam_mesa') <> nil, 'Item 10: nome de camera nao completou dentro das aspas');
    finally
      Prov.Free;
      CompItems.Free;
      Ctx.Free;
    end;
    Inc(Checks);

    { Item 11: JSON com tipo errado nao gera excecao }
    SendSrv(CliSock, '{"event":"breakpoints","lines":["x"]}');
    SendSrv(CliSock, '{"event":"robot","joints":["bad"]}');
    SendSrv(CliSock, '{"event":"variables","items":[123]}');
    PumpUI(60);
    Inc(Checks);

    { Item 6: aba que nao e .mpas e recusada }
    Hlp.ActiveFileName := 'outro.pas';
    Panel.BtnCheck.Click;
    PumpUI(40);
    Check(Pos('.mpas', Panel.MeLog.Lines.Text) > 0, 'Item 6: aba .pas nao foi recusada');
    Hlp.ActiveFileName := 'teste.mpas';

    { Botao Conferir }
    Panel.BtnCheck.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"check"', CmdLineStr) > 0, 'botao Conferir nao enviou check');
    SendSrv(CliSock, '{"event":"error","message":"Erro sintatico","line":2,"column":3,"file":"teste.mpas"}');
    SendSrv(CliSock, '{"event":"check","ok":false,"errors":1}');
    PumpUI(60);
    Check((Hlp.ProblemsCalls > 0) and (Hlp.LastProblemCount = 1), 'painel de problemas nao recebeu erro');
    Inc(Checks);

    { Botao Executar no MultiArm + Pausar + Variaveis + Continuar + PARAR }
    Panel.AddBreakpointLine(3);
    CmdLineStr := RecvSrv;
    Check(Pos('"breakpoints"', CmdLineStr) > 0, 'AddBreakpointLine nao enviou breakpoints');
    Panel.BtnRun.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"load"', CmdLineStr) > 0, 'BtnRun nao enviou load');
    CmdLineStr := RecvSrv;
    Check(Pos('"breakpoints"', CmdLineStr) > 0, 'BtnRun nao enviou breakpoints');
    CmdLineStr := RecvSrv;
    Check(Pos('"run"', CmdLineStr) > 0, 'BtnRun nao enviou run');

    { Item 5: evento line em executando NAO move cursor do editor }
    Hlp.LastNavLine := 0;
    SendSrv(CliSock, '{"event":"state","state":"executando","line":2,"message":"Executando"}');
    PumpUI(60);
    Check((not Panel.BtnRun.Enabled) and (not Panel.BtnSimulate.Enabled) and Panel.BtnStop.Enabled and
      (Hlp.LastNavLine = 0),
      'Item 3/5: executando nao travou Simular/Run ou moveu cursor do editor');
    SendSrv(CliSock, '{"event":"line","line":3}');
    PumpUI(60);
    Check((Hlp.LastNavLine = 0) and (Pos('3', Panel.StateBannerText) > 0),
      'Item 5: evento line moveu cursor do editor durante execucao');
    Inc(Checks);

    Panel.BtnPause.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"pause"', CmdLineStr) > 0, 'nao enviou pause');
    SendSrv(CliSock, '{"event":"state","state":"pausado","line":3,"message":"Pausado"}');
    PumpUI(60);
    Check(Hlp.LastNavLine = 3, 'Item 5: pausado nao moveu cursor do editor');
    CmdLineStr := RecvSrv;
    Check(Pos('"variables"', CmdLineStr) > 0, 'nao pediu variables em pausa');
    SendSrv(CliSock, '{"event":"variables","items":[{"name":"X","type":"Double","value":"12.5"}]}');
    PumpUI(60);
    Check((Panel.VarsList.Items.Count = 1) and (Panel.VarsList.Items[0].Caption = 'X'),
      'VarsList nao mostrou variavel');
    Inc(Checks);

    Panel.BtnPause.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"continue"', CmdLineStr) > 0, 'nao enviou continue');
    Panel.BtnStop.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"stop"', CmdLineStr) > 0, 'nao enviou stop');
    SendSrv(CliSock, '{"event":"state","state":"parado","line":0,"message":"Parado"}');
    PumpUI(60);
    Inc(Checks);

    { Botao Passo }
    Panel.BtnStep.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"load"', CmdLineStr) > 0, 'BtnStep nao enviou load');
    CmdLineStr := RecvSrv;
    Check(Pos('"breakpoints"', CmdLineStr) > 0, 'BtnStep nao enviou breakpoints');
    CmdLineStr := RecvSrv;
    Check(Pos('"step"', CmdLineStr) > 0, 'BtnStep nao enviou step');
    Inc(Checks);

    { Item 7 & 2: ROBO REAL + espera de aceite trava botoes + recusa limpa espera + PARAR }
    SendSrv(CliSock, '{"event":"robot","simulated":false,"enabled":true,"alarm":"","joints":[0,0,0],"gripper":0}');
    PumpUI(60);
    Check(Pos('ROBÔ REAL', Panel.TargetBannerText) > 0, 'banner ROBÔ REAL ausente: ' + Panel.TargetBannerText);
    Panel.BtnRun.Click;
    CmdLineStr := RecvSrv; { load }
    CmdLineStr := RecvSrv; { breakpoints }
    CmdLineStr := RecvSrv; { run }
    PumpUI(40);
    Check((Pos('aceite', LowerCase(Panel.StateBannerText)) > 0) and
      (not Panel.BtnRun.Enabled) and (not Panel.BtnSimulate.Enabled),
      'Item 7/3: espera de aceite nao travou Run/Simular');
    SendSrv(CliSock, '{"event":"error","message":"Execucao recusada pelo operador no MultiArm."}');
    SendSrv(CliSock, '{"event":"state","state":"parado","line":0,"message":"Recusado"}');
    PumpUI(60);
    Check((Pos('aceite', LowerCase(Panel.StateBannerText)) = 0) and Panel.BtnRun.Enabled and
      (Pos('recusada', LowerCase(Panel.MeLog.Lines.Text)) > 0),
      'Item 7: recusa do operador nao limpou espera ou nao reabilitou Run');
    Inc(Checks);

    { Item 2: PARAR sempre envia stop pelo canal }
    Panel.BtnStop.Click;
    CmdLineStr := RecvSrv;
    Check(Pos('"stop"', CmdLineStr) > 0, 'Item 2: PARAR nao enviou stop ao servidor');
    Inc(Checks);

    { Queda da ligacao com programa executando }
    SendSrv(CliSock, '{"event":"state","state":"executando","line":3,"message":"Executando"}');
    PumpUI(60);
    CloseSocket(CliSock);
    CliSock := sockets.TSocket(-1);
    PumpUI(80);
    Check((not Panel.Client.Connected) and (Pos('DESCONECTADO', Panel.TargetBannerText) > 0),
      'queda da ligacao nao atualizou painel');
    Inc(Checks);

    { Item 4: ultima mensagem antes do servidor fechar a ligacao nao se perde }
    CliSock := sockets.TSocket(-1);
    Panel.BtnConnect.Click;
    AcceptIter := 0;
    Len := SizeOf(Addr);
    while (CliSock = sockets.TSocket(-1)) and (AcceptIter < 200) do
    begin
      CliSock := fpAccept(ListenSock, @Addr, @Len);
      if CliSock = sockets.TSocket(-1) then
      begin
        Sleep(5);
        Inc(AcceptIter);
      end;
    end;
    Check(CliSock <> sockets.TSocket(-1), 'Item 4: servidor nao aceitou');
    SetNB(CliSock);
    Buf := '';
    CmdLineStr := RecvSrv;
    SendSrv(CliSock, '{"event":"error","message":"Ja existe uma IDE conectada."}');
    CloseSocket(CliSock);
    CliSock := sockets.TSocket(-1);
    PumpUI(80);
    Check(Pos('Ja existe uma IDE conectada', Panel.Client.LastError) > 0,
      'Item 4: perdeu ultima mensagem antes de fechar: ' + Panel.Client.LastError);
    Inc(Checks);

    if FileExists(CfgFile) then SysUtils.DeleteFile(CfgFile);
    RemoveDir(CfgDir);

    { M4/M5: troca para ingles e verifica que nao sobra texto em portugues no painel }
    MNoteSetUILanguage(mulEnglish);
    PanelEn := TfrmMultiArmPanel.Create(nil);
    try
      Check(Pos('DISCONNECTED', PanelEn.TargetBannerText) > 0, 'EN banner: ' + PanelEn.TargetBannerText);
      Check(PanelEn.BtnConnect.Caption = 'Connect', 'EN Connect: ' + PanelEn.BtnConnect.Caption);
      Check(PanelEn.BtnCheck.Caption = 'Check', 'EN Check: ' + PanelEn.BtnCheck.Caption);
      Check(PanelEn.BtnSimulate.Caption = 'Simulate', 'EN Simulate: ' + PanelEn.BtnSimulate.Caption);
      Check(PanelEn.BtnRun.Caption = 'Run in MultiArm', 'EN Run: ' + PanelEn.BtnRun.Caption);
      Check(PanelEn.BtnStep.Caption = 'Step', 'EN Step: ' + PanelEn.BtnStep.Caption);
      Check(PanelEn.BtnPause.Caption = 'Pause', 'EN Pause: ' + PanelEn.BtnPause.Caption);
      Check(PanelEn.BtnStop.Caption = 'STOP', 'EN Stop: ' + PanelEn.BtnStop.Caption);
      Check(PanelEn.BtnOpenMultiArm.Caption = 'Open MultiArm', 'EN Open: ' + PanelEn.BtnOpenMultiArm.Caption);
      Check(Pos('stopped', PanelEn.StateBannerText) > 0, 'EN State: ' + PanelEn.StateBannerText);
      Ctx := TMNoteCompletionContext.Create;
      CompItems := TMNoteCompletionItems.Create;
      Prov := TMNoteMultiArmCompletionProvider.Create;
      try
        Ctx.LanguageID := 'multiarm';
        Ctx.FileName := 'teste.mpas';
        Ctx.TextBeforeCursor := '  Visao.Ler(''cam_';
        Ctx.DocumentText := Ctx.TextBeforeCursor;
        Ctx.CursorLine := 1;
        Ctx.CursorColumn := Length(Ctx.TextBeforeCursor) + 1;
        Prov.Collect(Ctx, CompItems);
        CompItem := CompItems.FindByInsertText('cam_mesa');
        Check((CompItem <> nil) and (Pos('Câmera', CompItem.Documentation) = 0) and
          (Pos('Camera', CompItem.Documentation) > 0),
          'EN completion detail ficou em portugues');
      finally
        Prov.Free;
        CompItems.Free;
        Ctx.Free;
      end;
    finally
      PanelEn.Free;
      MNoteSetUILanguage(mulPortuguese);
    end;
    Inc(Checks);

    { M5: Abrir o MultiArm (espaco e acento, programa ausente, caminho salvo, ja aberto) }
    M5Dir := IncludeTrailingPathDelimiter(GetTempDir) + 'ação robô MNote M5_' + IntToStr(GetTickCount64);
    ForceDirectories(M5Dir);
    M5Exe := M5Dir + PathDelim + 'MultiArm teste áéí.exe';
    M5Prog := M5Dir + PathDelim + 'prog teste áéí.mpas';
    M5Ini := M5Dir + PathDelim + 'mnote_multiarm.ini';
    SL := TStringList.Create;
    try
      SL.Text := 'dummy';
      SL.SaveToFile(M5Exe);
      SL.Text := 'program P; begin end.';
      SL.SaveToFile(M5Prog);
    finally
      SL.Free;
    end;
    M5Mock := TM5AppMock.Create;
    try
      M5Mock.PickedExe := M5Exe;
      Check(not MultiArmOpenExternalApp('nao_existe_m5.exe', 'multiarm', M5Dir + PathDelim + 'faltando.mpas',
        @M5Mock.PickExe, @M5Mock.CheckRunning, @M5Mock.LaunchApp, M5Msg, M5Ini),
        'M5: arquivo ausente devia falhar');
      Check(MultiArmOpenExternalApp('nao_existe_m5.exe', 'multiarm', M5Prog,
        @M5Mock.PickExe, @M5Mock.CheckRunning, @M5Mock.LaunchApp, M5Msg, M5Ini),
        'M5: abertura com espaco e acento falhou: ' + M5Msg);
      Check((M5Mock.PickCount = 1) and (M5Mock.LaunchCount = 1) and
        (M5Mock.LastExe = M5Exe) and (M5Mock.LastArg = M5Prog),
        'M5: caminho salvo/argumento incorreto');
      Check(MultiArmOpenExternalApp('nao_existe_m5.exe', 'multiarm', M5Prog,
        @M5Mock.PickExe, @M5Mock.CheckRunning, @M5Mock.LaunchApp, M5Msg, M5Ini),
        'M5: segunda abertura falhou: ' + M5Msg);
      Check((M5Mock.PickCount = 1) and (M5Mock.LaunchCount = 2), 'M5: pediu caminho de novo');
      M5Mock.RunningState := True;
      Check(MultiArmOpenExternalApp('nao_existe_m5.exe', 'multiarm', M5Prog,
        @M5Mock.PickExe, @M5Mock.CheckRunning, @M5Mock.LaunchApp, M5Msg, M5Ini),
        'M5: ja aberto falhou: ' + M5Msg);
      Check(M5Mock.LaunchCount = 2, 'M5: ja aberto nao devia relancar');
    finally
      M5Mock.Free;
      if FileExists(M5Exe) then SysUtils.DeleteFile(M5Exe);
      if FileExists(M5Prog) then SysUtils.DeleteFile(M5Prog);
      if FileExists(M5Ini) then SysUtils.DeleteFile(M5Ini);
      RemoveDir(M5Dir);
    end;
    Inc(Checks);

    WriteLn('MultiArm Panel UI: OK checks=', Checks);
  finally
    if CliSock <> sockets.TSocket(-1) then CloseSocket(CliSock);
    CloseSocket(ListenSock);
    Panel.Free;
    Hlp.Free;
  end;
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'FALHA: ', E.Message);
      Halt(1);
    end;
  end;
end.
