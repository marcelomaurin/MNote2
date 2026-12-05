unit scripts_config;

{$mode objfpc}{$H+}
{ utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls, StdCtrls, Dialogs, Process,
  setmain;

type
  TMNoteScriptKind = (mskInstall, mskClean, mskRun, mskDebug, mskCompile);
  TMNoteScriptTarget = (mstLazarus, mstPython, mstC, mstJava, mstGeneric);

  TMNoteDetectedScripts = record
    InstallScript: string;
    CleanScript: string;
    RunScript: string;
    DebugScript: string;
    CompileScript: string;
  end;

  { TfrmScriptsConfig }

  TfrmScriptsConfig = class(TForm)
  private
    FInstall: TEdit;
    FClean: TEdit;
    FRun: TEdit;
    FDebug: TEdit;
    FCompile: TEdit;
    FStatus: TLabel;
    procedure BrowseInstallClick(Sender: TObject);
    procedure BrowseCleanClick(Sender: TObject);
    procedure BrowseRunClick(Sender: TObject);
    procedure BrowseDebugClick(Sender: TObject);
    procedure BrowseCompileClick(Sender: TObject);
    procedure AutoConfigClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    function StoreControls(out AError: string): Boolean;
    procedure BrowseScript(AEdit: TEdit; const ATitle: string);
  public
    constructor Create(AOwner: TComponent); override;
  end;

function PromptScriptTarget(AOwner: TComponent; const AProjectRoot: string;
  out ATarget: TMNoteScriptTarget): Boolean;
function AutoDetectOSScripts(const AProjectRoot: string;
  ATarget: TMNoteScriptTarget = mstGeneric): TMNoteDetectedScripts;
function EnsureOpenSourceCompilerInstalled(AOwner: TComponent;
  const AProjectRoot: string; ATarget: TMNoteScriptTarget;
  var ADetected: TMNoteDetectedScripts): Boolean;

implementation

uses
  mnote_visual_identity;

function FindFirstCandidate(ADirs: TStrings; const ANames: array of string): string;
var
  I, J: Integer;
  BaseDir, Candidate: string;
begin
  Result := '';
  if ADirs = nil then Exit;
  for I := 0 to ADirs.Count - 1 do
  begin
    BaseDir := Trim(ADirs[I]);
    if (BaseDir = '') or (not DirectoryExists(BaseDir)) then Continue;
    BaseDir := IncludeTrailingPathDelimiter(BaseDir);
    for J := Low(ANames) to High(ANames) do
    begin
      Candidate := BaseDir + ANames[J];
      if FileExists(Candidate) then
        Exit(ExpandFileName(Candidate));
    end;
  end;
end;

function FindInSystemPath(const AExeName: string): string;
var
  PathEnv, DirPath, Candidate: string;
  Parts: TStringList;
  I: Integer;
begin
  Result := '';
  PathEnv := GetEnvironmentVariable('PATH');
  if Trim(PathEnv) = '' then Exit;
  Parts := TStringList.Create;
  try
    Parts.StrictDelimiter := True;
    {$IFDEF WINDOWS}
    Parts.Delimiter := ';';
    {$ELSE}
    Parts.Delimiter := ':';
    {$ENDIF}
    Parts.DelimitedText := PathEnv;
    for I := 0 to Parts.Count - 1 do
    begin
      DirPath := Trim(Parts[I]);
      if DirPath = '' then Continue;
      Candidate := IncludeTrailingPathDelimiter(DirPath) + AExeName;
      if FileExists(Candidate) then
        Exit(ExpandFileName(Candidate));
    end;
  finally
    Parts.Free;
  end;
end;

function GuessDefaultTarget(const AProjectRoot: string): TMNoteScriptTarget;
var
  Root: string;
  Search: TSearchRec;
  Ext: string;
begin
  Result := mstGeneric;
  Root := Trim(AProjectRoot);
  if (Root = '') and (FSetMain <> nil) then
  begin
    if Trim(FSetMain.Project) <> '' then
    begin
      Ext := LowerCase(ExtractFileExt(FSetMain.Project));
      if (Ext = '.lpi') or (Ext = '.lpr') or (Ext = '.pas') then Exit(mstLazarus);
      if DirectoryExists(FSetMain.Project) then
        Root := FSetMain.Project
      else
        Root := ExtractFileDir(FSetMain.Project);
    end
    else
      Root := FSetMain.Defaultfolder;
  end;
  if (Root = '') or (not DirectoryExists(Root)) then Exit;

  if FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faAnyFile, Search) = 0 then
  try
    repeat
      if (Search.Attr and faDirectory) <> 0 then Continue;
      Ext := LowerCase(ExtractFileExt(Search.Name));
      if (Ext = '.lpi') or (Ext = '.lpr') or (Ext = '.pas') then Exit(mstLazarus);
      if Ext = '.py' then Exit(mstPython);
      if (Ext = '.c') or (Ext = '.cpp') or (Ext = '.h') then Exit(mstC);
      if Ext = '.java' then Exit(mstJava);
    until FindNext(Search) <> 0;
  finally
    FindClose(Search);
  end;
end;

function PromptScriptTarget(AOwner: TComponent; const AProjectRoot: string;
  out ATarget: TMNoteScriptTarget): Boolean;
var
  Dlg: TForm;
  RG: TRadioGroup;
  BtnOk, BtnCancel: TButton;
begin
  Result := False;
  ATarget := GuessDefaultTarget(AProjectRoot);

  Dlg := TForm.CreateNew(AOwner, 1);
  try
    Dlg.Caption := 'Alvo da Autoconfiguracao';
    Dlg.Position := poScreenCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.Width := 340;
    Dlg.Height := 250;

    RG := TRadioGroup.Create(Dlg);
    RG.Parent := Dlg;
    RG.Caption := 'Selecione a linguagem / plataforma alvo:';
    RG.SetBounds(16, 12, 304, 155);
    RG.Items.Add('Lazarus / Free Pascal');
    RG.Items.Add('Python');
    RG.Items.Add('C / C++ (GCC)');
    RG.Items.Add('Java');
    RG.Items.Add('Generico (Shell / Batch)');
    RG.ItemIndex := Ord(ATarget);

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'OK';
    BtnOk.Default := True;
    BtnOk.ModalResult := mrOk;
    BtnOk.SetBounds(140, 180, 86, 30);

    BtnCancel := TButton.Create(Dlg);
    BtnCancel.Parent := Dlg;
    BtnCancel.Caption := 'Cancelar';
    BtnCancel.Cancel := True;
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.SetBounds(234, 180, 86, 30);

    MNoteApplyVisualIdentity(Dlg);

    if Dlg.ShowModal = mrOk then
    begin
      if (RG.ItemIndex >= 0) and (RG.ItemIndex <= Ord(High(TMNoteScriptTarget))) then
        ATarget := TMNoteScriptTarget(RG.ItemIndex);
      Result := True;
    end;
  finally
    Dlg.Free;
  end;
end;

function AutoDetectOSScripts(const AProjectRoot: string;
  ATarget: TMNoteScriptTarget): TMNoteDetectedScripts;
var
  SearchDirs: TStringList;

  procedure AddDirIfExists(const ADir: string);
  var
    CleanDir: string;
  begin
    CleanDir := Trim(ADir);
    if (CleanDir <> '') and DirectoryExists(CleanDir) then
    begin
      CleanDir := ExcludeTrailingPathDelimiter(ExpandFileName(CleanDir));
      if SearchDirs.IndexOf(CleanDir) < 0 then
        SearchDirs.Add(CleanDir);
    end;
  end;

  procedure AddProjectTree(const ARoot: string);
  begin
    if Trim(ARoot) = '' then Exit;
    AddDirIfExists(ARoot);
    AddDirIfExists(IncludeTrailingPathDelimiter(ARoot) + 'scripts');
    AddDirIfExists(IncludeTrailingPathDelimiter(ARoot) + 'src');
    AddDirIfExists(IncludeTrailingPathDelimiter(ARoot) + 'bin');
    AddDirIfExists(IncludeTrailingPathDelimiter(ARoot) + 'instalador');
    AddDirIfExists(IncludeTrailingPathDelimiter(ARoot) + 'build');
    AddDirIfExists(IncludeTrailingPathDelimiter(ARoot) + 'tools');
  end;

var
  ProjDir, AppDir: string;
begin
  Result.InstallScript := '';
  Result.CleanScript := '';
  Result.RunScript := '';
  Result.DebugScript := '';
  Result.CompileScript := '';

  SearchDirs := TStringList.Create;
  try
    AddProjectTree(AProjectRoot);
    if FSetMain <> nil then
    begin
      if Trim(FSetMain.Project) <> '' then
      begin
        if DirectoryExists(FSetMain.Project) then
          ProjDir := FSetMain.Project
        else
          ProjDir := ExtractFileDir(FSetMain.Project);
        AddProjectTree(ProjDir);
      end;
      AddProjectTree(FSetMain.Defaultfolder);
    end;

    AppDir := ExtractFileDir(ParamStr(0));
    AddProjectTree(AppDir);
    AddProjectTree(GetCurrentDir);

    {$IFDEF WINDOWS}
    Result.CleanScript := FindFirstCandidate(SearchDirs, [
      'clean.bat', 'clean.cmd', 'clean.ps1', 'limpar.bat', 'limpeza.bat'
    ]);

    case ATarget of
      mstLazarus:
        begin
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.bat', 'compile.bat', 'compilar.bat', 'ppas.bat'
          ]);
          if Result.CompileScript = '' then
          begin
            if FileExists('C:\lazarus\lazbuild.exe') then
              Result.CompileScript := 'C:\lazarus\lazbuild.exe'
            else
              Result.CompileScript := FindInSystemPath('lazbuild.exe');
          end;
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug.bat', 'debug.cmd', 'depurar.bat'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('gdb.exe');
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run.bat', 'run.cmd', 'start.bat'
          ]);
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.bat', 'install.cmd', 'setup.bat', 'instalador.bat'
          ]);
          if Result.InstallScript = '' then
          begin
            if FileExists('C:\Program Files (x86)\Inno Setup 6\ISCC.exe') then
              Result.InstallScript := 'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
            else if FileExists('C:\Program Files (x86)\Inno Setup 5\ISCC.exe') then
              Result.InstallScript := 'C:\Program Files (x86)\Inno Setup 5\ISCC.exe'
            else
              Result.InstallScript := FindInSystemPath('ISCC.exe');
          end;
        end;
      mstPython:
        begin
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run_python.bat', 'run.bat', 'run.cmd', 'start.bat'
          ]);
          if Result.RunScript = '' then
            Result.RunScript := FindInSystemPath('python.exe');
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug_python.bat', 'debug.bat', 'debug.cmd'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('python.exe');
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.bat', 'install.cmd', 'setup.bat'
          ]);
          if Result.InstallScript = '' then
            Result.InstallScript := FindInSystemPath('pip.exe');
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.bat', 'compile.bat'
          ]);
        end;
      mstC:
        begin
          AddDirIfExists('C:\MinGW\bin');
          AddDirIfExists('C:\msys64\mingw64\bin');
          AddDirIfExists('C:\msys64\ucrt64\bin');
          AddDirIfExists('C:\TDM-GCC-64\bin');
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run_gcc.bat', 'run.bat', 'run.cmd'
          ]);
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.bat', 'compile.bat', 'make.bat'
          ]);
          if Result.CompileScript = '' then
          begin
            Result.CompileScript := FindInSystemPath('gcc.exe');
            if Result.CompileScript = '' then
              Result.CompileScript := FindInSystemPath('g++.exe');
          end;
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug.bat', 'debug.cmd'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('gdb.exe');
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.bat', 'setup.bat'
          ]);
        end;
      mstJava:
        begin
          if Trim(GetEnvironmentVariable('JAVA_HOME')) <> '' then
            AddDirIfExists(IncludeTrailingPathDelimiter(GetEnvironmentVariable('JAVA_HOME')) + 'bin');
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run_java.bat', 'run.bat', 'run.cmd'
          ]);
          if Result.RunScript = '' then
            Result.RunScript := FindInSystemPath('java.exe');
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.bat', 'compile.bat'
          ]);
          if Result.CompileScript = '' then
            Result.CompileScript := FindInSystemPath('javac.exe');
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug.bat', 'debug.cmd'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('jdb.exe');
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.bat', 'setup.bat'
          ]);
        end;
    else
      begin
        Result.InstallScript := FindFirstCandidate(SearchDirs, [
          'install.bat', 'install.cmd', 'install.ps1', 'setup.bat', 'deploy.bat', 'instalador.bat'
        ]);
        Result.RunScript := FindFirstCandidate(SearchDirs, [
          'run.bat', 'run.cmd', 'run.ps1', 'start.bat', 'executar.bat'
        ]);
        Result.DebugScript := FindFirstCandidate(SearchDirs, [
          'debug.bat', 'debug.cmd', 'debug.ps1', 'depurar.bat'
        ]);
        Result.CompileScript := FindFirstCandidate(SearchDirs, [
          'build.bat', 'compile.bat', 'compilar.bat', 'make.bat',
          'build.cmd', 'compile.cmd', 'ppas.bat'
        ]);
      end;
    end;
    {$ELSE}
    AddDirIfExists('/usr/local/bin');
    AddDirIfExists('/usr/bin');
    AddDirIfExists(IncludeTrailingPathDelimiter(GetUserDir) + '.local/bin');

    Result.CleanScript := FindFirstCandidate(SearchDirs, [
      'clean.sh', 'limpar.sh', 'limpeza.sh'
    ]);

    case ATarget of
      mstLazarus:
        begin
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'buildlinux.sh', 'build.sh', 'compile.sh', 'compilar.sh'
          ]);
          if Result.CompileScript = '' then
            Result.CompileScript := FindInSystemPath('lazbuild');
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug.sh', 'depurar.sh'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('gdb');
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run.sh', 'start.sh'
          ]);
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.sh', 'build_deb.sh', 'setup.sh'
          ]);
        end;
      mstPython:
        begin
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run_python.sh', 'run.sh', 'start.sh'
          ]);
          if Result.RunScript = '' then
          begin
            Result.RunScript := FindInSystemPath('python3');
            if Result.RunScript = '' then
              Result.RunScript := FindInSystemPath('python');
          end;
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug_python.sh', 'debug.sh'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('python3');
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.sh', 'setup.sh'
          ]);
          if Result.InstallScript = '' then
            Result.InstallScript := FindInSystemPath('pip3');
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.sh', 'compile.sh'
          ]);
        end;
      mstC:
        begin
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run_gcc.sh', 'run.sh', 'start.sh'
          ]);
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.sh', 'compile.sh'
          ]);
          if Result.CompileScript = '' then
          begin
            Result.CompileScript := FindInSystemPath('gcc');
            if Result.CompileScript = '' then
              Result.CompileScript := FindInSystemPath('g++');
          end;
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug.sh'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('gdb');
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.sh', 'setup.sh'
          ]);
        end;
      mstJava:
        begin
          Result.RunScript := FindFirstCandidate(SearchDirs, [
            'run_java.sh', 'run.sh', 'start.sh'
          ]);
          if Result.RunScript = '' then
            Result.RunScript := FindInSystemPath('java');
          Result.CompileScript := FindFirstCandidate(SearchDirs, [
            'build.sh', 'compile.sh'
          ]);
          if Result.CompileScript = '' then
            Result.CompileScript := FindInSystemPath('javac');
          Result.DebugScript := FindFirstCandidate(SearchDirs, [
            'debug.sh'
          ]);
          if Result.DebugScript = '' then
            Result.DebugScript := FindInSystemPath('jdb');
          Result.InstallScript := FindFirstCandidate(SearchDirs, [
            'install.sh', 'setup.sh'
          ]);
        end;
    else
      begin
        Result.InstallScript := FindFirstCandidate(SearchDirs, [
          'install.sh', 'build_deb.sh', 'setup.sh', 'deploy.sh'
        ]);
        Result.RunScript := FindFirstCandidate(SearchDirs, [
          'run.sh', 'start.sh', 'executar.sh'
        ]);
        Result.DebugScript := FindFirstCandidate(SearchDirs, [
          'debug.sh', 'depurar.sh'
        ]);
        Result.CompileScript := FindFirstCandidate(SearchDirs, [
          'buildlinux.sh', 'build.sh', 'compile.sh', 'compilar.sh'
        ]);
      end;
    end;
    {$ENDIF}
  finally
    SearchDirs.Free;
  end;
end;

function RunSystemCommandWait(const AExe: string; const AParams: array of string;
  AShowWindow: TShowWindowOptions = swoShow): Integer;
var
  Proc: TProcess;
  I: Integer;
begin
  Result := -1;
  Proc := TProcess.Create(nil);
  try
    Proc.Executable := AExe;
    for I := Low(AParams) to High(AParams) do
      Proc.Parameters.Add(AParams[I]);
    Proc.Options := [poWaitOnExit];
    Proc.ShowWindow := AShowWindow;
    Proc.Execute;
    Result := Proc.ExitStatus;
  finally
    Proc.Free;
  end;
end;

function EnsureOpenSourceCompilerInstalled(AOwner: TComponent;
  const AProjectRoot: string; ATarget: TMNoteScriptTarget;
  var ADetected: TMNoteDetectedScripts): Boolean;
var
  MissingCompiler: Boolean;
  TargetLabel, InstallerName, DownloadURL, TempFile, CmdScript: string;
  ExitCode: Integer;
begin
  Result := True;
  DownloadURL := '';
  CmdScript := '';

  case ATarget of
    mstLazarus:
      begin
        MissingCompiler := Trim(ADetected.CompileScript) = '';
        TargetLabel := 'Lazarus / Free Pascal';
        InstallerName := 'Lazarus 3.6 + FPC 3.2.2 (Open Source)';
      end;
    mstPython:
      begin
        MissingCompiler := Trim(ADetected.RunScript) = '';
        TargetLabel := 'Python 3';
        InstallerName := 'Python 3.12 (Open Source)';
      end;
    mstC:
      begin
        MissingCompiler := Trim(ADetected.CompileScript) = '';
        TargetLabel := 'C / C++ (GCC)';
        InstallerName := 'MSYS2 / MinGW-w64 GCC (Open Source)';
      end;
    mstJava:
      begin
        MissingCompiler := (Trim(ADetected.CompileScript) = '') or
          (Trim(ADetected.RunScript) = '');
        TargetLabel := 'Java JDK';
        InstallerName := 'Eclipse Temurin OpenJDK 21 (Open Source)';
      end;
  else
    begin
      MissingCompiler := (Trim(ADetected.CompileScript) = '') and
        (Trim(ADetected.RunScript) = '');
      if MissingCompiler then
      begin
        MessageDlg('Autoconfiguracao',
          'Nao ha compilador open source disponivel para este alvo.' + LineEnding +
          'E necessario instalar uma ferramenta proprietaria manualmente e nao e possivel finalizar a autoconfiguracao.',
          mtWarning, [mbOK], 0);
        Exit(False);
      end;
      Exit(True);
    end;
  end;

  if not MissingCompiler then Exit;

  if MessageDlg('Compilador nao encontrado',
    Format('Nenhum compilador/interpretador para %s foi encontrado no sistema.' +
      LineEnding + 'Deseja baixar e instalar o pacote open source (%s) agora?',
      [TargetLabel, InstallerName]),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit(False);

  {$IFDEF WINDOWS}
  case ATarget of
    mstLazarus:
      begin
        DownloadURL := 'https://sourceforge.net/projects/lazarus/files/Lazarus%20Windows%2064%20bits/Lazarus%203.6/lazarus-3.6-fpc-3.2.2-win64.exe/download';
        TempFile := IncludeTrailingPathDelimiter(GetTempDir) + 'lazarus-opensource-setup.exe';
      end;
    mstPython:
      begin
        DownloadURL := 'https://www.python.org/ftp/python/3.12.7/python-3.12.7-amd64.exe';
        TempFile := IncludeTrailingPathDelimiter(GetTempDir) + 'python-opensource-setup.exe';
      end;
    mstC:
      begin
        DownloadURL := 'https://github.com/msys2/msys2-installer/releases/latest/download/msys2-x86_64-latest.exe';
        TempFile := IncludeTrailingPathDelimiter(GetTempDir) + 'msys2-opensource-setup.exe';
      end;
    mstJava:
      begin
        DownloadURL := 'https://api.adoptium.net/v3/installer/latest/21/ga/windows/x64/jdk/hotspot/normal/eclipse';
        TempFile := IncludeTrailingPathDelimiter(GetTempDir) + 'temurin-jdk21-opensource.msi';
      end;
  end;

  if DownloadURL = '' then
  begin
    MessageDlg('Autoconfiguracao',
      'Nao ha instalador open source disponivel para este alvo.' + LineEnding +
      'E necessario instalar um compilador proprietario manualmente e nao e possivel finalizar a autoconfiguracao.',
      mtWarning, [mbOK], 0);
    Exit(False);
  end;

  Screen.Cursor := crHourGlass;
  try
    ExitCode := RunSystemCommandWait('curl.exe', ['-L', '-f', '-o', TempFile, DownloadURL], swoShow);
    if (ExitCode <> 0) or (not FileExists(TempFile)) then
      ExitCode := RunSystemCommandWait('powershell.exe', [
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command',
        Format('Invoke-WebRequest -Uri "%s" -OutFile "%s"', [DownloadURL, TempFile])
      ], swoShow);
  finally
    Screen.Cursor := crDefault;
  end;

  if (ExitCode <> 0) or (not FileExists(TempFile)) then
  begin
    MessageDlg('Download',
      Format('Nao foi possivel baixar o instalador open source (%s).' + LineEnding +
        'Verifique sua conexao com a internet.', [InstallerName]),
      mtError, [mbOK], 0);
    Exit(False);
  end;

  if SameText(ExtractFileExt(TempFile), '.msi') then
    ExitCode := RunSystemCommandWait('msiexec.exe', ['/i', TempFile, '/passive'], swoShow)
  else if ATarget = mstPython then
    ExitCode := RunSystemCommandWait(TempFile, ['/passive', 'PrependPath=1'], swoShow)
  else
    ExitCode := RunSystemCommandWait(TempFile, [], swoShow);
  {$ELSE}
  case ATarget of
    mstLazarus: CmdScript := 'if command -v apt-get >/dev/null; then apt-get update && apt-get install -y lazarus fpc; elif command -v dnf >/dev/null; then dnf install -y lazarus fpc; elif command -v pacman >/dev/null; then pacman -S --noconfirm lazarus fpc; fi';
    mstPython:  CmdScript := 'if command -v apt-get >/dev/null; then apt-get update && apt-get install -y python3 python3-pip; elif command -v dnf >/dev/null; then dnf install -y python3 python3-pip; elif command -v pacman >/dev/null; then pacman -S --noconfirm python python-pip; fi';
    mstC:       CmdScript := 'if command -v apt-get >/dev/null; then apt-get update && apt-get install -y build-essential gcc g++ gdb; elif command -v dnf >/dev/null; then dnf install -y gcc gcc-c++ gdb make; elif command -v pacman >/dev/null; then pacman -S --noconfirm base-devel gdb; fi';
    mstJava:    CmdScript := 'if command -v apt-get >/dev/null; then apt-get update && apt-get install -y default-jdk; elif command -v dnf >/dev/null; then dnf install -y java-21-openjdk-devel; elif command -v pacman >/dev/null; then pacman -S --noconfirm jdk-openjdk; fi';
  end;

  if FindInSystemPath('pkexec') <> '' then
    ExitCode := RunSystemCommandWait('pkexec', ['sh', '-c', CmdScript], swoShow)
  else
    ExitCode := RunSystemCommandWait('sh', ['-c', CmdScript], swoShow);
  {$ENDIF}

  ADetected := AutoDetectOSScripts(AProjectRoot, ATarget);
  Result := ExitCode = 0;
end;

procedure AddScriptLabel(AOwner: TComponent; AParent: TWinControl;
  const ACaption: string; ALeft, ATop: Integer);
var
  Lbl: TLabel;
begin
  Lbl := TLabel.Create(AOwner);
  Lbl.Parent := AParent;
  Lbl.Caption := ACaption;
  Lbl.Left := ALeft;
  Lbl.Top := ATop;
end;

constructor TfrmScriptsConfig.Create(AOwner: TComponent);
var
  Content, Buttons, Actions: TPanel;
  Btn: TButton;
begin
  inherited CreateNew(AOwner, 1);
  Caption := 'Scripts';
  Position := poScreenCenter;
  Width := 600;
  Height := 440;
  Constraints.MinWidth := 560;
  Constraints.MinHeight := 400;

  Content := TPanel.Create(Self);
  Content.Parent := Self;
  Content.Align := alClient;
  Content.BevelOuter := bvNone;

  // Install
  AddScriptLabel(Self, Content, 'Install Script:', 24, 18);
  FInstall := TEdit.Create(Self);
  FInstall.Parent := Content;
  FInstall.SetBounds(24, 38, 455, 26);
  FInstall.Text := FSetMain.Install;
  FInstall.TextHint := 'Caminho do script de instalacao';

  Btn := TButton.Create(Self);
  Btn.Parent := Content;
  Btn.Caption := 'Buscar...';
  Btn.SetBounds(488, 37, 82, 28);
  Btn.OnClick := @BrowseInstallClick;

  // Clean
  AddScriptLabel(Self, Content, 'Clean Script:', 24, 76);
  FClean := TEdit.Create(Self);
  FClean.Parent := Content;
  FClean.SetBounds(24, 96, 455, 26);
  FClean.Text := FSetMain.CleanScript;
  FClean.TextHint := 'Caminho do script de limpeza';

  Btn := TButton.Create(Self);
  Btn.Parent := Content;
  Btn.Caption := 'Buscar...';
  Btn.SetBounds(488, 95, 82, 28);
  Btn.OnClick := @BrowseCleanClick;

  // Run
  AddScriptLabel(Self, Content, 'Run Script:', 24, 134);
  FRun := TEdit.Create(Self);
  FRun.Parent := Content;
  FRun.SetBounds(24, 154, 455, 26);
  FRun.Text := FSetMain.RunScript;
  FRun.TextHint := 'Caminho do script de execucao (run)';

  Btn := TButton.Create(Self);
  Btn.Parent := Content;
  Btn.Caption := 'Buscar...';
  Btn.SetBounds(488, 153, 82, 28);
  Btn.OnClick := @BrowseRunClick;

  // Debug
  AddScriptLabel(Self, Content, 'Debug Script:', 24, 192);
  FDebug := TEdit.Create(Self);
  FDebug.Parent := Content;
  FDebug.SetBounds(24, 212, 455, 26);
  FDebug.Text := FSetMain.DebugScript;
  FDebug.TextHint := 'Caminho do script de depuracao (debug)';

  Btn := TButton.Create(Self);
  Btn.Parent := Content;
  Btn.Caption := 'Buscar...';
  Btn.SetBounds(488, 211, 82, 28);
  Btn.OnClick := @BrowseDebugClick;

  // Compile
  AddScriptLabel(Self, Content, 'Compile Script:', 24, 250);
  FCompile := TEdit.Create(Self);
  FCompile.Parent := Content;
  FCompile.SetBounds(24, 270, 455, 26);
  FCompile.Text := FSetMain.Compile;
  FCompile.TextHint := 'Caminho do script de compilacao (build)';

  Btn := TButton.Create(Self);
  Btn.Parent := Content;
  Btn.Caption := 'Buscar...';
  Btn.SetBounds(488, 269, 82, 28);
  Btn.OnClick := @BrowseCompileClick;

  // Bottom buttons
  Buttons := TPanel.Create(Self);
  Buttons.Parent := Self;
  Buttons.Align := alBottom;
  Buttons.Height := 52;
  Buttons.BevelOuter := bvNone;

  FStatus := TLabel.Create(Self);
  FStatus.Parent := Buttons;
  FStatus.SetBounds(16, 18, 240, 18);
  FStatus.Caption := 'Configuracao de scripts do projeto.';

  Actions := TPanel.Create(Self);
  Actions.Parent := Buttons;
  Actions.Align := alRight;
  Actions.Width := 325;
  Actions.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := Actions;
  Btn.Caption := 'Autoconfigurar';
  Btn.SetBounds(6, 10, 124, 30);
  Btn.OnClick := @AutoConfigClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Actions;
  Btn.Caption := 'Salvar';
  Btn.SetBounds(136, 10, 88, 30);
  Btn.OnClick := @SaveClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Actions;
  Btn.Caption := 'Fechar';
  Btn.SetBounds(230, 10, 88, 30);
  Btn.OnClick := @CloseClick;

  MNoteApplyVisualIdentity(Self);
end;

procedure TfrmScriptsConfig.BrowseScript(AEdit: TEdit; const ATitle: string);
var
  Dlg: TOpenDialog;
begin
  Dlg := TOpenDialog.Create(Self);
  try
    Dlg.Title := ATitle;
    Dlg.Filter := 'Scripts (*.sh;*.bat;*.cmd;*.py;*.ps1)|*.sh;*.bat;*.cmd;*.py;*.ps1|Todos os arquivos (*.*)|*.*';
    if Trim(AEdit.Text) <> '' then
      Dlg.FileName := Trim(AEdit.Text);
    if Dlg.Execute then
      AEdit.Text := Dlg.FileName;
  finally
    Dlg.Free;
  end;
end;

procedure TfrmScriptsConfig.BrowseInstallClick(Sender: TObject);
begin
  BrowseScript(FInstall, 'Selecionar Script de Instalacao');
end;

procedure TfrmScriptsConfig.BrowseCleanClick(Sender: TObject);
begin
  BrowseScript(FClean, 'Selecionar Script de Limpeza');
end;

procedure TfrmScriptsConfig.BrowseRunClick(Sender: TObject);
begin
  BrowseScript(FRun, 'Selecionar Script de Execucao');
end;

procedure TfrmScriptsConfig.BrowseDebugClick(Sender: TObject);
begin
  BrowseScript(FDebug, 'Selecionar Script de Debug');
end;

procedure TfrmScriptsConfig.BrowseCompileClick(Sender: TObject);
begin
  BrowseScript(FCompile, 'Selecionar Script de Compilacao');
end;

procedure TfrmScriptsConfig.AutoConfigClick(Sender: TObject);
var
  ProjectRoot, OSName: string;
  Target: TMNoteScriptTarget;
  Detected: TMNoteDetectedScripts;
  CountFound: Integer;
begin
  ProjectRoot := '';
  if FSetMain <> nil then
  begin
    if Trim(FSetMain.Project) <> '' then
    begin
      if DirectoryExists(FSetMain.Project) then
        ProjectRoot := FSetMain.Project
      else
        ProjectRoot := ExtractFileDir(FSetMain.Project);
    end
    else
      ProjectRoot := FSetMain.Defaultfolder;
  end;

  if not PromptScriptTarget(Self, ProjectRoot, Target) then
    Exit;

  Detected := AutoDetectOSScripts(ProjectRoot, Target);
  EnsureOpenSourceCompilerInstalled(Self, ProjectRoot, Target, Detected);
  CountFound := 0;

  if (Trim(FInstall.Text) = '') and (Detected.InstallScript <> '') then
  begin
    FInstall.Text := Detected.InstallScript;
    Inc(CountFound);
  end;
  if (Trim(FClean.Text) = '') and (Detected.CleanScript <> '') then
  begin
    FClean.Text := Detected.CleanScript;
    Inc(CountFound);
  end;
  if (Trim(FRun.Text) = '') and (Detected.RunScript <> '') then
  begin
    FRun.Text := Detected.RunScript;
    Inc(CountFound);
  end;
  if (Trim(FDebug.Text) = '') and (Detected.DebugScript <> '') then
  begin
    FDebug.Text := Detected.DebugScript;
    Inc(CountFound);
  end;
  if (Trim(FCompile.Text) = '') and (Detected.CompileScript <> '') then
  begin
    FCompile.Text := Detected.CompileScript;
    Inc(CountFound);
  end;

  {$IFDEF WINDOWS}
  OSName := 'Windows';
  {$ELSE}
  OSName := 'Linux';
  {$ENDIF}

  if CountFound > 0 then
  begin
    FStatus.Caption := Format('%d script(s) detectado(s) (%s).', [CountFound, OSName]);
    ShowMessage(Format('Autoconfiguracao (%s): %d script(s) preenchido(s). Clique em Salvar para confirmar.',
      [OSName, CountFound]));
  end
  else
  begin
    FStatus.Caption := Format('Nenhum script novo encontrado (%s).', [OSName]);
    ShowMessage(Format('Nenhum script adicional foi encontrado automaticamente no sistema (%s).', [OSName]));
  end;
end;

function TfrmScriptsConfig.StoreControls(out AError: string): Boolean;
begin
  AError := '';
  FSetMain.Install := Trim(FInstall.Text);
  FSetMain.CleanScript := Trim(FClean.Text);
  FSetMain.RunScript := Trim(FRun.Text);
  FSetMain.DebugScript := Trim(FDebug.Text);
  FSetMain.Compile := Trim(FCompile.Text);
  Result := True;
end;

procedure TfrmScriptsConfig.SaveClick(Sender: TObject);
var
  Err: string;
begin
  if not StoreControls(Err) then
  begin
    ShowMessage(Err);
    Exit;
  end;
  FSetMain.SalvaContexto(False);
  FStatus.Caption := 'Scripts salvos com sucesso.';
  ShowMessage('Configuracao de scripts salva com sucesso!');
end;

procedure TfrmScriptsConfig.CloseClick(Sender: TObject);
begin
  Close;
end;

end.
