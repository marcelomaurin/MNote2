# MNote2

MNote2 é uma IDE desktop leve, escrita em Lazarus/Free Pascal, com editor em
abas, busca de projeto, autocomplete local, gestão de tarefas, banco de dados,
build e assistência multi-IA por texto ou voz.

Versão desta entrega: **2.83**.

![MNote2 2.79 — editor com painéis Solution, AI, Tasks e Terminal](screenshots/MNote2_2_79_editor.png)

## Capturas de tela

| Projeto aberto com tarefas (EAP) | Tema escuro |
| --- | --- |
| ![Projeto com Solution, Build/Run e tarefas EAP](screenshots/MNote2_2_79_ide_projeto_tarefas.png) | ![Tema escuro](screenshots/MNote2_2_79_ide_tema_escuro.png) |
| **Novo Projeto guiado por IA (5 etapas)** | **Atividades geradas para o painel Tasks** |
| ![Assistente de novo projeto](screenshots/MNote2_2_79_novo_projeto_1.png) | ![Etapa de atividades](screenshots/MNote2_2_79_novo_projeto_5_atividades.png) |
| **MQuery2 — DER e SELECT** | **MQuery2 — resultado na grade** |
| ![DER do MQuery2](screenshots/MNote2_2_79_mquery_der_select.png) | ![Grade do MQuery2](screenshots/MNote2_2_79_mquery_grid.png) |
| **MQuery2 — gráficos** | **MQuery2 — consultas e autocomplete** |
| ![Gráfico do MQuery2](screenshots/MNote2_2_79_mquery_grafico.png) | ![MQuery2](imgs/mquery_consultas.png) |
| **Stress Web API Studio** | **Gerenciador SSH / SFTP** |
| ![Stress Web API Studio](screenshots/MNote2_2_79_stress_web_api.png) | ![Gerenciador SSH/SFTP](screenshots/MNote2_2_79_ssh_sftp.png) |
| **AI Monitor** | **Editor em abas com tema escuro** |
| ![AI Monitor](screenshots/MNote2_AI_Monitor_2_63.png) | ![Tema escuro com várias abas](screenshots/MNote2_2_79_tema_escuro_abas.png) |

## Instalação

### Windows

Use o instalador `bin/win_MNote2_79.exe` (gerado por `instalador/MNote2.iss`).

### Linux (x86_64 e ARM64)

Os pacotes `.deb` são compilados automaticamente pelo GitHub Actions
(workflow [Linux packages](.github/workflows/linux-packages.yml)) em máquinas
Linux nativas e publicados na [página de releases](https://github.com/marcelomaurin/MNote2/releases/latest):

| Pacote | Plataforma |
| --- | --- |
| `mnote2-2.81_amd64.deb` | PCs Linux x86_64 (Debian, Ubuntu, Mint…) |
| `mnote2-2.81_arm64.deb` | ARM 64 bits (Raspberry Pi 4/5 com SO 64 bits, Orange Pi…) |

Requer Ubuntu 22.04+, Debian 12+ ou Raspberry Pi OS "bookworm" (64 bits).

```bash
sudo apt install ./mnote2-2.81_amd64.deb   # ou ./mnote2-2.81_arm64.deb
mnote2
```

Para empacotar localmente em uma máquina Linux já com o binário compilado
(`lazbuild src/MNote2.lpi`), use `./buildlinux.sh`, que detecta a arquitetura
e chama `scripts/build_deb.sh`.

## Destaques

- interface de desenvolvimento com painéis persistentes e paleta de comandos;
- Search/Replace UTF-8, regex, filtros, preview, backup e rollback;
- perfis de linguagem, temas, snippets, símbolos, F12 e referências;
- explorador de soluções com projeto, arquivos e a conexão
  ativa do MQuery2 organizada por banco e tabelas;
- assistente **Novo Projeto** em 5 etapas (projeto, escopo com IA, linguagens e
  SSH, banco de dados, atividades) que cria o projeto, o banco SQLite e as
  tarefas EAP;
- projetos, Tasks (EAP, objetivo/escopo, requisitos RF/RNF), Task List, Gantt,
  Timeline e Risk Matrix;
- MQuery2 com SQLite, PostgreSQL, MySQL, SQL Server e Oracle, DER com geração
  de SELECT, gráficos, exportação CSV/JSON e Wizard de gráficos;
- Ferramentas: Prompt CMD na pasta do projeto, Gerenciador SSH/SFTP (login,
  arquivos, editor e terminal remotos), Stress Web API Studio, Diagnóstico
  Python, Pastas e gerador de hash (MD5/SHA);
- seis papéis de IA, router determinístico, limites, cancelamento e AI Monitor;
- entrada digitada responde por texto; voz ativada por “OK MNote” responde por
  fala e também preserva o texto;
- propostas de fonte em JSON, diff por hunk, confirmação, Apply atômico, testes
  e rollback;
- Data Dictionary PostgreSQL/SQLite, autocomplete SQL e geração sem execução;
- MQuery2 com várias consultas por banco, resultado na grade abaixo do editor
  e autocomplete de tabelas e colunas que reconhece apelidos
  ([manual](docs/manual_usuario.md#91-consultas-e-autocomplete-sql));
- Problems, Output por canal, Build/Rebuild e Terminal;
- núcleo portátil validado em CI Windows e Linux x64.
- na inicialização, verifica a pasta `neural-api` e, quando ausente, procura o
  instalador mais recente na pasta `bin` do repositório oficial, valida sua
  integridade e pede confirmação antes de executá-lo.

## Documentação

- [Manual do usuário](docs/manual_usuario.md)
- [Build e pacotes Linux](docs/build_linux.md)
- [Arquitetura](docs/arquitetura_ide_ia.md)
- [Matriz de capacidades](docs/capability_matrix.md)
- [Testes e CI](docs/ci.md)
- [Calibração real do estimador](docs/tokenest_calibracao.md)

## Desenvolvimento e validação

O projeto de referência usa Lazarus 4.4 e FPC 3.2.2. No Windows:

```powershell
powershell -ExecutionPolicy Bypass -File tests/run_tests.ps1
powershell -ExecutionPolicy Bypass -File tests/run_smoke.ps1
powershell -ExecutionPolicy Bypass -File tests/run_close_tab.ps1
src\MNote2.exe --neural-api-check
```

O instalador Windows é gerado por `instalador/MNote2.iss`. Credenciais ficam no
`mnote.cfg` local; use `mnote.example.cfg` como referência segura.

## Segurança

Respostas livres da IA nunca são executadas como comandos. Leitura, build e
alteração de fonte possuem permissões distintas. Escrita exige proposta
validada, diff e confirmação. Não publique `mnote.cfg`.

## Licença

Consulte [LICENSE](LICENSE).
