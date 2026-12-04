# MNote2

MNote2 é uma IDE desktop leve, escrita em Lazarus/Free Pascal, com editor em
abas, busca de projeto, autocomplete local, gestão de tarefas, banco de dados,
build e assistência multi-IA por texto ou voz.

Versão desta entrega: **2.79**.

![MNote2 2.79 — editor com painéis Solution, AI, Tasks e Terminal](screenshots/MNote2_2_79_editor.png)

## Capturas de tela

| Editor em abas com tema escuro | IDE com IA |
| --- | --- |
| ![Tema escuro com várias abas](screenshots/MNote2_2_79_tema_escuro_abas.png) | ![IDE com IA](screenshots/MNote2_IDE_IA_2_63.png) |
| **AI Monitor** | **MQuery2 — consultas e autocomplete** |
| ![AI Monitor](screenshots/MNote2_AI_Monitor_2_63.png) | ![MQuery2](imgs/mquery_consultas.png) |
| **Gestão de arquivos** | **Gerenciador de banco** |
| ![Gestão de arquivos](screenshots/Gest%C3%A3o%20de%20Arquivos.jpg) | ![MQuery](screenshots/MQUERY.jpg) |

## Instalação

### Windows

Use o instalador `bin/win_MNote2_79.exe` (gerado por `instalador/MNote2.iss`).

### Linux (x86_64 e ARM64)

Os pacotes `.deb` são compilados automaticamente pelo GitHub Actions
(workflow [Linux packages](.github/workflows/linux-packages.yml)) em máquinas
Linux nativas e publicados na [página de releases](https://github.com/marcelomaurin/MNote2/releases/latest):

| Pacote | Plataforma |
| --- | --- |
| `mnote2-2.79_amd64.deb` | PCs Linux x86_64 (Debian, Ubuntu, Mint…) |
| `mnote2-2.79_arm64.deb` | ARM 64 bits (Raspberry Pi 4/5 com SO 64 bits, Orange Pi…) |

Requer Ubuntu 22.04+, Debian 12+ ou Raspberry Pi OS "bookworm" (64 bits).

```bash
sudo apt install ./mnote2-2.79_amd64.deb   # ou ./mnote2-2.79_arm64.deb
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
- projetos, Tasks, Task List, Gantt, Timeline e Risk Matrix;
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
