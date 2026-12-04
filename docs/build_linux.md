# Build e pacotes Linux (amd64 e arm64)

O MNote2 é distribuído no Linux como pacote `.deb` para duas arquiteturas:

| Arquitetura | Pacote | Exemplos de máquina |
| --- | --- | --- |
| `amd64` | `mnote2-<versão>_amd64.deb` | PCs e notebooks x86_64 com Debian, Ubuntu, Mint |
| `arm64` | `mnote2-<versão>_arm64.deb` | Raspberry Pi 4/5 (Raspberry Pi OS 64 bits), Orange Pi, servidores ARM |

Requisito: glibc 2.35 ou superior — Ubuntu 22.04+, Debian 12+, Linux Mint 21+
ou Raspberry Pi OS "bookworm" 64 bits. Os binários são compilados no Ubuntu
22.04 e não rodam em sistemas mais antigos (Debian 11, Raspberry Pi OS
"bullseye"); nesses casos, compile localmente (veja abaixo).

## Instalação

Baixe o pacote da [página de releases](https://github.com/marcelomaurin/MNote2/releases/latest)
e instale com o `apt`, que resolve as dependências (GTK2 e SQLite):

```bash
sudo apt install ./mnote2-2.80_amd64.deb     # PC x86_64
sudo apt install ./mnote2-2.80_arm64.deb     # ARM 64 bits
```

O pacote instala:

- `/usr/bin/mnote2`: executável (widgetset GTK2);
- `/usr/bin/*.dci`, `/usr/bin/*list.txt`: snippets e listas de autocomplete;
- `/usr/bin/themes/*.json`: temas Light, Dark e Blue;
- `/usr/share/applications/mnote2.desktop`: atalho no menu **Desenvolvimento**;
- `/usr/share/doc/mnote2/mnote.example.cfg`: modelo de configuração.

As configurações do usuário ficam em `~/.config/MNote2/`.

Para remover: `sudo apt remove mnote2`.

## Build automático (GitHub Actions)

O workflow [`.github/workflows/linux-packages.yml`](../.github/workflows/linux-packages.yml)
roda a cada push em `master` que altere `src/`, `themes/` ou os scripts de
empacotamento. Ele também pode ser disparado manualmente em
**Actions > Linux packages > Run workflow**.

Para cada arquitetura, em runners Linux nativos (`ubuntu-22.04` e
`ubuntu-22.04-arm`), o workflow:

1. instala FPC 3.2.2 e GTK2 pelo `apt`;
2. compila o `lazbuild` do Lazarus 4.4 a partir do código-fonte (com cache);
3. executa `scripts/ci_fetch_deps.py`, que lê os pacotes exigidos por
   `src/MNote2.lpi` e baixa os que não vêm com o Lazarus: os pacotes
   `openai_*` do repositório [CHATGPT](https://github.com/marcelomaurin/CHATGPT)
   e os demais do Online Package Manager (`packages.lazarus-ide.org`),
   resolvendo as dependências de forma recursiva;
4. registra os pacotes e compila `src/MNote2.lpi` com `lazbuild`;
5. gera o `.deb` com `scripts/build_deb.sh`.

Ao final, o job **Publish release** cria (ou atualiza) a release
`v<versão>` com os dois pacotes. A versão vem de `MNOTE_APP_VERSION` em
`src/mnote_version.pas`. Se a compilação falhar, as primeiras mensagens de erro
do `lazbuild` aparecem como anotações na execução do workflow.

## Build local em uma máquina Linux

```bash
sudo apt install fpc lazarus libgtk2.0-dev libsqlite3-dev
python3 scripts/ci_fetch_deps.py /usr/lib/lazarus/<versão> ~/mnote2-deps
while read -r lpk; do lazbuild --add-package-link "$lpk"; done < ~/mnote2-deps/packages.txt
lazbuild -B src/MNote2.lpi
./buildlinux.sh            # detecta a arquitetura e gera bin/mnote2-<versão>_<arch>.deb
```

`buildlinux.sh` aceita também arquitetura e binário explícitos:
`./buildlinux.sh arm64 caminho/do/MNote2`.
