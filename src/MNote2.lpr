program MNote2;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  SysUtils, Classes,
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms,
  main, ToolsOuvir,
  {$ifndef Darwin}
  folders, mquery2, pesquisar, triggers, view, Views, benchmark, porradawebapi,
  chart, config2, funcoes, setmain, sobre, jsonmain, about, base, NNTrainning,
  Novo, PythonRun, setproject, SQLItem, trainning,
  newproject, uProjetoDB, sqlite_db, IA
  {$ENDIF}
  ,uDocText, uPdfText, ChangeSource, mnote_ai_service, mnote_smoke_test,
  mnote_token_calibration, mnote_neural_api_bootstrap, mnote_ssl_loader,
  mnote_legacy_ui_bridge, mnote_single_instance;


{$R *.res}

var
  SmokeReport: string;
  CalibrationReport: string;
  SSLError, SSLCLIReport: string;
  NeuralApiBootstrap: TMNoteNeuralApiBootstrap;
  NeuralApiStatus: TMNoteNeuralApiStatus;
  NeuralApiInstaller, NeuralApiError: string;
  RunCloseTabTest, RunSolutionTreeTest: Boolean;

{ Ja ha um MNote2 aberto: ele abre os arquivos, e este termina. }
function GivenToOpenMNote: Boolean;
var
  Files: TStringList;
  I: Integer;
begin
  Files := TStringList.Create;
  try
    for I := 1 to ParamCount do
      if FileExists(ParamStr(I)) then Files.Add(ExpandFileName(ParamStr(I)));
    Result := MNoteHandOver(Files, SysUtils.GetEnvironmentVariable('MNOTE_MULTICAD_EXE'));
  finally
    Files.Free;
  end;
end;

function ConsoleAvailable: Boolean;
const
  ATTACH_PARENT_PROCESS = DWORD(-1);
begin
  {$IFDEF WINDOWS}
  if GetConsoleWindow <> 0 then
    Exit(True);
  if AttachConsole(ATTACH_PARENT_PROCESS) then
  begin
    IsConsole := True;
    Exit(True);
  end;
  Result := False;
  {$ELSE}
  Result := True;
  {$ENDIF}
end;

var
  AskPassVal: string;
  AskPassBytes: DWORD;
begin
  AskPassBytes := 0;
  if SysUtils.GetEnvironmentVariable('MNOTE_SSH_ASKPASS') = '1' then
  begin
    AskPassVal := SysUtils.GetEnvironmentVariable('MNOTE_SSH_PASS') + LineEnding;
    {$IFDEF WINDOWS}
    if Length(AskPassVal) > 0 then
      Windows.WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), AskPassVal[1],
        Length(AskPassVal), AskPassBytes, nil);
    {$ELSE}
    if Length(AskPassVal) > 0 then
      FileWrite(StdOutputHandle, AskPassVal[1], Length(AskPassVal));
    {$ENDIF}
    Halt(0);
  end;

  // Inicialização central do SSL antes de qualquer serviço ou chamada HTTPS
  InitializeMNoteSSL(SSLError);

  if (ParamCount > 0) and SameText(ParamStr(1), '--ssl-check') then
  begin
    if PerformSSLCheckCLI(SSLCLIReport) then
    begin
      if ConsoleAvailable then WriteLn(SSLCLIReport);
      Halt(0);
    end
    else
    begin
      if ConsoleAvailable then WriteLn(StdErr, SSLCLIReport);
      Halt(1);
    end;
  end;

  RunCloseTabTest := (ParamCount > 0) and
    SameText(ParamStr(1), '--close-tab-test');
  RunSolutionTreeTest := (ParamCount > 1) and
    SameText(ParamStr(1), '--solution-tree-test');
  if (ParamCount > 0) and SameText(ParamStr(1), '--neural-api-check') then
  begin
    NeuralApiBootstrap := TMNoteNeuralApiBootstrap.Create;
    try
      NeuralApiBootstrap.CheckAndDownload(NeuralApiStatus,
        NeuralApiInstaller, NeuralApiError);
      if ConsoleAvailable then
      begin
        if NeuralApiError <> '' then WriteLn(NeuralApiError)
        else if NeuralApiInstaller <> '' then WriteLn(NeuralApiInstaller)
        else WriteLn(NeuralApiBootstrap.InstalledFolder);
      end;
      if NeuralApiStatus = nasError then Halt(1);
      Halt(0);
    finally
      NeuralApiBootstrap.Free;
    end;
  end;
  if (ParamCount > 0) and SameText(ParamStr(1), '--smoke-test') then
  begin
    if RunMNoteSmokeTest(SmokeReport) then
    begin
      try
        if ConsoleAvailable then WriteLn(SmokeReport);
      except
      end;
      Halt(0);
    end
    else
    begin
      try
        if ConsoleAvailable then WriteLn(StdErr, SmokeReport);
      except
      end;
      Halt(1);
    end;
  end;
  if (ParamCount > 0) and SameText(ParamStr(1), '--calibrate-tokens') then
  begin
    if TMNoteTokenCalibration.Run(
      ExpandFileName(ExtractFilePath(ParamStr(0)) + '..' + PathDelim +
        'docs' + PathDelim + 'tokenest_calibracao.md'), 20,
      CalibrationReport) then
    begin
      if ConsoleAvailable then WriteLn(CalibrationReport);
      Halt(0);
    end
    else
    begin
      if ConsoleAvailable then WriteLn(StdErr, CalibrationReport);
      Halt(1);
    end;
  end;
  if not RunCloseTabTest and not RunSolutionTreeTest and GivenToOpenMNote then
    Halt(0);
  InitializeMNoteAIService;
  try
    //RequireDerivedFormResource := True;
    Application.Initialize;
    Application.CreateForm(TfrmMNote, frmMNote);
    InitializeMNoteLegacyUIBridge(frmMNote);
    if RunCloseTabTest then
      Application.QueueAsyncCall(@frmMNote.RunCloseTabTest, 0);
    if RunSolutionTreeTest then
      Application.QueueAsyncCall(@frmMNote.RunSolutionExplorerTest, 0);
    //Application.CreateForm(TfrmMQuery, frmMQuery);
    {$ifndef Darwin}
    {$ENDIF}
    Application.Run;
  finally
    FinalizeMNoteLegacyUIBridge;
    FinalizeMNoteAIService;
  end;
end.

