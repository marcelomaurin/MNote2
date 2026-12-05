# MNote2

MNote2 is a cross-platform text and code editor built with Lazarus/Free Pascal. It combines tabbed editing, script execution, database tooling, AI integration, document extraction, and auxiliary voice tools.

Current source version: **2.82**.

## Screenshots

### Tabbed editor with IDE panels
![Tabbed editor with IDE panels](screenshots/MNote2_2_79_editor.png)

### Project open with Solution tree, Build/Run and WBS tasks
![Project open with Solution tree, Build/Run and WBS tasks](screenshots/MNote2_2_79_ide_projeto_tarefas.png)

### New Project wizard guided by AI (5 steps)
![New Project wizard guided by AI (5 steps)](screenshots/MNote2_2_79_novo_projeto_1.png)

### Wizard activities sent to the Tasks panel
![Wizard activities sent to the Tasks panel](screenshots/MNote2_2_79_novo_projeto_5_atividades.png)

### MQuery2: ER diagram and SELECT generation
![MQuery2: ER diagram and SELECT generation](screenshots/MNote2_2_79_mquery_der_select.png)

### MQuery2: query results grid
![MQuery2: query results grid](screenshots/MNote2_2_79_mquery_grid.png)

### MQuery2: charts
![MQuery2: charts](screenshots/MNote2_2_79_mquery_grafico.png)

### Stress Web API Studio
![Stress Web API Studio](screenshots/MNote2_2_79_stress_web_api.png)

### SSH / SFTP manager
![SSH / SFTP manager](screenshots/MNote2_2_79_ssh_sftp.png)

### Dark theme
![Dark theme](screenshots/MNote2_2_79_ide_tema_escuro.png)

## Key Features

### New in the 2.7x series

- **New Project wizard** (Project > New Project), 5 steps: project, AI-assisted
  scope, languages and SSH, database, and activities. It creates the
  `.mnoteproj.json` descriptor, the SQLite project database, and the WBS tasks.
- **Tasks** panel with WBS (EAP) tasks, summaries and milestones, Objective/Scope,
  and RF/RNF requirements.
- **MQuery2**: SQL Server and Oracle connections, ER diagram with SELECT
  generation, result grid with CSV/JSON export, and charts (Chart window and
  chart wizard).
- **Tools menu**: Stress Web API Studio, SSH/SFTP manager (login, SFTP files,
  remote editor and terminal), Prompt CMD in the project folder, Python
  diagnostics, and MD5/SHA hash generators.
- Linux `.deb` packages for amd64 and arm64.

### Editor and files

- Multi-tab editor based on SynEdit.
- Syntax highlighting support for Pascal, Python, Java, SQL, PHP, C, and other file types configured through helper lists.
- Search, replace, copy/paste, undo/redo, block selection, and font configuration.
- Open and save files in independent tabs.
- Text extraction from PDF, DOC, and DOCX files.
- Per-file conversation history stored in associated .RIA files.
- Integration with folder and project organization.

### Projects, folders, and AI analysis

- Folder traversal with source and document analysis.
- Generates technical per-file summaries cached as .RIA.
- Generates question-oriented analyses cached as .PIA.
- Removes .RIA cache when the source file changes after the summary.
- Generates a textual mind map to consolidate relevant points from a question.
- Automatically ignores .RIA and .PIA cache files during new analysis.
- Supports extensions such as .pas, .pp, .lfm, .lpr, .ini, .json, .yml, .yaml, .php, .htm, .html, .js, .xml, .c, .cpp, .txt, .doc, .docx, .pdf, .sql, .jsp, .py, .cob, and .md.

### Artificial Intelligence

- AI client encapsulated in TCHATGPT, internal version 1.5.
- Supported providers: OpenAI, OpenRouter, Cerebras, and Local/llama.cpp compatible with the /v1/chat/completions API.
- Models represented in code: gpt-3.5-turbo, gpt-4, gpt-4-turbo-preview, gpt-4o, gpt-o3-mini, gpt-4.1, gpt-4.1-mini, and gpt-5.
- Local/Ollama-style models are also represented, including llama3.2:3b, Qwen, and DeepSeek.
- Custom model support when configured.
- Local endpoint configuration through IPLocalIA.
- Conversation history, memory map, and thinking notes persisted in .RIA files.
- Conversation continuity classification.
- Context preparation from history, memory map, project, database, and analyzed files.
- AI-assisted actions, including SQL generation and table-structure creation.

### Python and automation

- Executes Python code opened in the editor through PythonEngine.
- Configurable Python DLL path.
- Execution output directed to the results area.
- Inspection of global and local variables after execution.
- External scripts can be configured for run, debug, clean, install, and compile.
- Samples live in sample/python, sample/gcc, and helper scripts under src.

### Database and MQuery2

MQuery2 works as the built-in SQL manager.

- Connects to MySQL, PostgreSQL, SQLite, SQL Server, and Oracle through Zeos.
- Configures DLL/SO libraries for MySQL, PostgreSQL, and SQLite.
- Navigates database trees, tables, fields, views, procedures, functions, triggers, and sequences depending on the active connection.
- Runs free-form SQL from the integrated editor.
- Generates SQL from selected tables.
- Creates tables from CSV datasets.
- Creates PostgreSQL users.
- Generates data dictionaries for PostgreSQL and SQLite.
- Generates dependency and foreign-key lists for SQLite and PostgreSQL.
- Integrates with AI to analyze SQL, suggest improvements, beautify queries, and answer questions based on DDL and dependencies.
- TSQLiteDb provides SQLite connection, transactions, recommended pragmas, parameterized execution, and utility queries.
- TProjetoDB opens the SQLite project, checks tables, and loads metadata and configuration.

### Voice tools

- ToolsFalar synthesizes speech natively using the CHATGPT voice component (TAIVoiceSynthesizer).
- ToolsOuvir connects over TCP to receive external commands and messages.
- Optional automatic activation at startup, depending on configuration.
- IP and port are configured through the UI.

### Installation and distribution

- Windows installer built with Inno Setup at instalador/MNote2.iss.
- Windows installer version: 2.82 (`bin/win_MNote2_82.exe`).
- Copies MNote2.exe, DLLs, .dci files, .txt lists, .bat scripts, samples, and the default database.
- Copies the default database to C:db.
- Historical packages and binaries live under bin.
- Linux `.deb` packages for **amd64** and **arm64** are built by GitHub Actions
  (`.github/workflows/linux-packages.yml`) and published on the
  [releases page](https://github.com/marcelomaurin/MNote2/releases/latest). Install with
  `sudo apt install ./mnote2-<version>_<arch>.deb`.
- `buildlinux.sh` packages a locally built binary through `scripts/build_deb.sh`
  (see [docs/build_linux.md](docs/build_linux.md)).

## Project Structure

- src/MNote2.lpr: Lazarus application entry point.
- src/main.pas: main form, tabs, editor, load/save, chat, history, tools, and overall integration.
- src/classes/item.pas: wraps each editable tab/item, Python execution, and configured scripts.
- src/classes/chatgpt.pas: HTTP client for AI providers.
- src/setmain.pas: global configuration and persistence in mnote.cfg.
- src/config.pas: configuration form for scripts, DLLs, AI, databases, and TCP tools.
- src/folders.pas: folder management, file analysis, .RIA/.PIA caches, and AI-based project analysis.
- src/ia.pas: AI interface with history, memory map, thinking notes, continuity, and actions.
- src/mquery2/mquery2.pas: database and SQL manager.
- src/sqlite_db.pas: SQLite wrapper.
- src/uprojetodb.pas: SQLite project loading and metadata.
- src/uPdfText.pas: simple native PDF text extraction.
- src/uDocText.pas: DOC/DOCX text extraction.
- src/toolsfalar and src/toolsouvir: TCP voice tools.
- db/projeto_padrao.db: default project database.
- screenshots: images used by the README.
- instalador: Windows packaging scripts.
- sample: Python, C, and image-processing examples.
- libs, sqlite, and tools: bundled external libraries and utilities.

## Requirements

### Development

- Lazarus IDE and Free Pascal Compiler.
- Lazarus packages used by the project, including LCL, SynEdit, TAChart, Indy, Zeos, RX, Python4Lazarus, lNet, and additional components listed in src/MNote2.lpi.
- Database libraries as needed: SQLite, MySQL client, and PostgreSQL/libpq/ODBC depending on configuration.
- Python 3 compatible with the configured DLL when Python execution is enabled.
- Inno Setup for the Windows installer.

### Usage

- Windows and Linux are the primary targets represented in the project.
- Classic .doc files require Windows with Microsoft Word installed.
- AI features require a configured token/provider or a compatible local server.
- Voice tools require the corresponding TCP service to be running.

## Configuration

The main configuration lives in mnote.cfg and is managed by TSetMain. It includes:

- Window position, size, and font.
- Recent files.
- run/debug/clean/install/compile scripts.
- AI token and provider.
- Local AI endpoint.
- Python, MySQL, and PostgreSQL DLL paths.
- MySQL, PostgreSQL, and SQLite connection details.
- ToolsFalar and ToolsOuvir activation and IP settings.
- Default folder and current project.

Note: mnote.cfg may contain AI tokens and database passwords. Protect it locally.

## Basic Usage

1. Open MNote2.
2. Configure DLL paths, scripts, databases, and AI in Settings.
3. Open or create files in the editor tabs.
4. Use the language menu to choose the file/code type.
5. Run Python directly or configured external scripts.
6. Open MQuery2 to connect to MySQL, PostgreSQL, or SQLite.
7. Use the AI panel for questions with history, memory map, and project analysis.
8. Use the folder manager to generate .RIA summaries and .PIA analyses.
9. Enable ToolsFalar/ToolsOuvir when you need TCP voice integration.

## Maintenance Notes

- The current codebase concentrates significant logic in main.pas, folders.pas, ia.pas, and mquery2.pas.
- The repository versions binaries, packages, and external libraries because the project ships artifacts alongside source.
- .RIA and .PIA files are used as AI cache/output and can be regenerated by the application.
- src/lib contains Lazarus/Free Pascal compilation artifacts for the project platforms.

## License

See the LICENSE file.
