; Inno Setup script for MNote2
; 32-bit app for Windows x86/x64

#define MyAppName "MNote2"
#define MyAppVersion "2.86"
#define MyAppPublisher "Maurinsoft"
#define MyAppURL "http://maurinsoft.com.br"
#define MyAppExeName "MNote2.exe"
#define ProjectRoot SourcePath + "\.."

[Setup]
; Instalador e aplicativo 32 bits (x86); roda em Windows x86 e x64 (WOW64)
ArchitecturesAllowed=x86compatible
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=commandline

AppId={{5D8E2FD0-2823-4697-B0CE-7623F3C4ECF6}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
DefaultDirName={commonpf32}\{#MyAppName}
DisableProgramGroupPage=yes
OutputDir={#ProjectRoot}\bin
OutputBaseFilename=win_MNote2_86
SetupIconFile={#ProjectRoot}\src\MNote2.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma
SolidCompression=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Dirs]
Name: "{app}\db"
Name: "{app}\libs"
Name: "{app}\libs\sqlite\win32"
Name: "{app}\libs\mysql\win32\lib"
Name: "{app}\libs\postgres\win32"
Name: "{app}\libs\oracle\win32"
Name: "{app}\libs\mssql\win32"
Name: "{app}\runtime\python\libs\windows\x86"

[InstallDelete]
; libpq.dll antigo de versoes anteriores na raiz: o programa o carrega antes de
; libs\postgres\win32 e ele falha (erro 126) por falta de libintl-8/MSVCR120
Type: files; Name: "{app}\libpq.dll"

[Files]
; Main executable
Source: "{#ProjectRoot}\src\MNote2.exe"; DestDir: "{app}"; Flags: ignoreversion

; Support files
Source: "{#ProjectRoot}\src\*.dci"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectRoot}\src\*.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectRoot}\src\*.bat"; DestDir: "{app}"; Flags: ignoreversion

; Connection files (.con JSON and .cfg)
Source: "{#ProjectRoot}\src\*.con"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectRoot}\src\Setbanco*.cfg"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

; OpenSSL 32-bit runtime DLLs in application root
Source: "{#ProjectRoot}\src\libssl-1_1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectRoot}\src\libcrypto-1_1.dll"; DestDir: "{app}"; Flags: ignoreversion

; Database client DLLs
; libmysql.dll em src\ e 64 bits: instala a versao 32 bits com o nome que o programa carrega
Source: "{#ProjectRoot}\src\libmysql32.dll"; DestDir: "{app}"; DestName: "libmysql.dll"; Flags: ignoreversion
Source: "{#ProjectRoot}\src\libmysql32.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectRoot}\libs\mysql\win32\lib\libcrypto-1_1.dll"; DestDir: "{app}\libs\mysql\win32\lib"; Flags: ignoreversion
Source: "{#ProjectRoot}\libs\mysql\win32\lib\libssl-1_1.dll"; DestDir: "{app}\libs\mysql\win32\lib"; Flags: ignoreversion
Source: "{#ProjectRoot}\libs\mysql\win32\lib\mysqlcppconn-9-vs14.dll"; DestDir: "{app}\libs\mysql\win32\lib"; Flags: ignoreversion
Source: "{#ProjectRoot}\libs\mysql\win32\lib\mysqlcppconn8-2-vs14.dll"; DestDir: "{app}\libs\mysql\win32\lib"; Flags: ignoreversion

; PostgreSQL 32-bit runtime
Source: "{#ProjectRoot}\libs\postgres\win32\*.dll"; DestDir: "{app}\libs\postgres\win32"; Flags: ignoreversion
; Dependencias do libpq.dll (OpenSSL 3 e VC++ 2015+ 32 bits), ignoradas pelo .gitignore nessa pasta
Source: "{#ProjectRoot}\runtime\python\libs\windows\x86\libcrypto-3.dll"; DestDir: "{app}\libs\postgres\win32"; Flags: ignoreversion
Source: "{#ProjectRoot}\runtime\python\libs\windows\x86\libssl-3.dll"; DestDir: "{app}\libs\postgres\win32"; Flags: ignoreversion
Source: "{#ProjectRoot}\runtime\python\libs\windows\x86\vcruntime140.dll"; DestDir: "{app}\libs\postgres\win32"; Flags: ignoreversion

; Oracle 32-bit runtime (Oracle Instant Client completo, inclusive subpastas)
Source: "{#ProjectRoot}\libs\oracle\win32\*"; DestDir: "{app}\libs\oracle\win32"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist

; SQL Server 32-bit runtime (FreeTDS sybdb.dll ou ntwdblib.dll, com dependencias)
Source: "{#ProjectRoot}\libs\mssql\win32\*"; DestDir: "{app}\libs\mssql\win32"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist

; SQLite 32-bit runtime
Source: "{#ProjectRoot}\libs\sqlite\win32\sqlite3.dll"; DestDir: "{app}\libs\sqlite\win32"; Flags: ignoreversion

; Python 3.12 32-bit runtime (CHATGPT PythonConnector)
Source: "{#ProjectRoot}\runtime\python\libs\windows\x86\*"; DestDir: "{app}\runtime\python\libs\windows\x86"; Excludes: ".gitkeep,__pycache__,*.pyc"; Flags: ignoreversion recursesubdirs createallsubdirs

; Tools

; Samples
Source: "{#ProjectRoot}\sample\gcc\hello.c"; DestDir: "{app}\sample\gcc"; Flags: ignoreversion
Source: "{#ProjectRoot}\sample\python\hello\hello.py"; DestDir: "{app}\sample\python\hello"; Flags: ignoreversion

; Default database template used by New Project
Source: "{#ProjectRoot}\db\projeto_padrao.db"; DestDir: "{app}\db"; Flags: ignoreversion

; Editor themes
Source: "{#ProjectRoot}\themes\*.json"; DestDir: "{app}\themes"; Flags: ignoreversion

[Icons]
Name: "{commonprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{commondesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent runascurrentuser
