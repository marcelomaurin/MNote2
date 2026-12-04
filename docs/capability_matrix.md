# Matriz de capacidades

Esta matriz registra apenas capacidades com uma implementação e uma prova
localizáveis. O catálogo entregue ao modelo é gerado por
`TMNoteAIActionExecutor.DescribeActions`, em `src/ai/mnote_ai_actions.pas`.

| Capacidade | Estado | Implementação | Prova |
|---|---|---|---|
| Ações contextuais Explain, Find Bugs e Improve | Integrado, somente leitura | `src/main.pas` (`StartCodeAction`) e `src/services/mnote_ai_service.pas` (`ExecuteContextualCodeAction`) | `tests/test_runner.lpr` (`TestAIToolLoop`) |
| `ReadFile` | Integrado; paginação por linha ou caractere, máximo de 20.000 caracteres por página e 2 MB por arquivo | `src/ai/mnote_ai_actions.pas` (`ExecuteReadFile`) | `TestAIActions`: remontagem exata, faixas inválidas, binário e arquivo sensível |
| `FileOutline` | Integrado para fontes Pascal | `src/ai/mnote_ai_actions.pas` (`ExecuteFileOutline`) | `TestAIActions`: seções e símbolos do arquivo |
| `SearchProject` | Integrado | `src/ai/mnote_ai_actions.pas` (`ExecuteSearchProject`) | `TestAIActions`: busca real na fixture |
| `ListSymbols` | Integrado; filtros aplicados antes do limite e falhas parciais declaradas | `src/ai/mnote_ai_actions.pas` e `src/completion/mnote_project_symbol_index.pas` | `TestAIActions`: filtros e arquivo indisponível |
| `FindDefinition` | Integrado; devolve homônimos | `src/ai/mnote_ai_actions.pas` (`ExecuteFindDefinition`) | `TestAIActions`: definição existente e inexistente |
| `DependencyGraph` | Integrado; arestas factuais e inferidas são identificadas | `src/ai/mnote_ai_actions.pas` (`ExecuteDependencyGraph`) | `TestAIActions`: direções `uses`, `used_by` e `both` |
| `BuildDiagnostics` | Integrado; consulta o último build sem iniciar processo | `src/services/mnote_diagnostics.pas`, `src/ui/mnote_problems_panel.pas` e `src/ai/mnote_ai_actions.pas` | `TestAIActions`: ausência de build, snapshot e contador de processos |
| `ListProjectFiles` | Integrado | `src/ai/mnote_ai_actions.pas` (`ExecuteListProjectFiles`) | `TestAIActions`: listagem limitada à fixture |
| `GitLog` e `GitDiff` | Integrado em modo leitura | `src/ai/mnote_ai_actions.pas` | `TestAIActions`: rejeição de argumento Git injetável |
| `DBDictionary` | Integrado quando o dicionário é fornecido pela aplicação | `src/ai/mnote_ai_actions.pas` (`ExecuteDictionary`) e `src/services/mnote_ai_service.pas` (`SetProjectRoot`) | `TestAIActions` e `TestAIProjectRootRefresh` |
| Consultas múltiplas no MQuery2 | Integrado nos cinco bancos; editor em cima, grade embaixo; validação em servidores reais pendente | `src/mquery2/mquery_querytabs.pas` (`TMQueryQueryBook`, `TMQueryQueryTab`) e `src/mquery2/mquery2.pas` (`InstalarAbasConsultas`) | `tests/test_runner.lpr` (`TestMQuerySQLAssist`: divisão de comandos e escolha entre `Open` e `ExecSQL`) |
| Autocomplete SQL por contexto | Integrado; apelidos, tabelas após `FROM`/`JOIN`, abertura ao digitar `.` e filtro | `src/mquery2/mquery_sqlassist.pas` e `src/mquery2/mquery_querytabs.pas` (`TMQueryCompletionController`) | `tests/test_runner.lpr` (`TestMQuerySQLAssist`) |
| Diagrama de banco por pasta | Leitura assíncrona, cancelamento, foco por tabela e layout v2; SQLite testado, quatro servidores pendentes | `src/services/mnote_db_diagram_*.pas`, `src/ui/mnote_db_diagram_form.pas` e integração das árvores | `tests/db_diagram_test.lpr`: 66 verificações; detalhes no [plano](plano_diagrama_mquery.md) |
| Assistente Novo Projeto (5 etapas) | Integrado; especificação e atividades podem ser geradas por IA ou digitadas; cria `.mnoteproj.json`, banco SQLite e tarefas EAP | `src/newproject.pas` | verificação manual na 2.79 (capturas em `screenshots/MNote2_2_79_novo_projeto_*.png`) |
| Grade, gráficos e exportação do MQuery2 | Integrado; Chart com tipo, eixos, agregação, Top N, PNG e impressão; exportação CSV/JSON | `src/mquery2/uquerychart.pas`, `src/chart.pas` e `src/mquery2/mquery2.pas` | verificação manual com SQLite na 2.79 |
| Stress Web API Studio | Integrado; HTTPS no Windows exige `libssl-1_1.dll` e `libcrypto-1_1.dll` | `src/porradawebapi.pas` | verificação manual na 2.79 |
| Gerenciador SSH/SFTP | Integrado; perfis, senha ou chave `.pem`, SFTP, editor e terminal remotos | `src/ui/mnote_ssh_window.pas` | verificação manual da interface na 2.79; conexão real pendente de registro |
| Prompt CMD e geradores de hash | Integrado | `src/ui/mnote_cmd_window.pas` e `src/ui/mnote_hash_tools.pas` | verificação manual na 2.79 |
| Pacotes Linux amd64/arm64 | Integrado ao CI | `.github/workflows/linux-packages.yml`, `scripts/ci_fetch_deps.py` e `scripts/build_deb.sh` | release `v2.81` com `mnote2-2.81_amd64.deb` e `mnote2-2.81_arm64.deb` |
| `Compile` | Integrado com confirmação; falha retorna diagnóstico e `ok:false` | `src/ai/mnote_ai_actions.pas` (`ExecuteCompile`) | `TestAIActions`: recusa sem confirmação e erro real |
| Ciclo de ferramentas | Integrado; dossiê acumulado, catálogo reinjetado, correção única de contrato e limites de rodada/chamadas/orçamento | `src/services/mnote_ai_service.pas` (`ExecuteWithTools`) e `src/ai/mnote_ai_profile.pas` | `TestAIToolLoop` sem acesso à rede |
| Mudanças de fonte | Integrado por fluxo separado, revisável | `src/sourcechange/*` | `TestSourceChanges` e `TestEndToEndTaskExecution` |
| Voz com “OK MNote” | Opcional | `src/services/mnote_voice_command.pas` | `tests/ci_core_runner.lpr` |
| CEF, visão, ML, industrial, rede e hardware | Opcional | inventário de componentes da IDE | ausência não é tratada como resultado simulado |

“Integrado” significa que o caminho pode ser chamado e possui teste local ou de
CI. “Opcional” nunca significa simulado.
