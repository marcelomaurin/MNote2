# Manual do usuário — MNote2 IDE com IA

Este manual descreve a interface e os recursos do MNote2 (versão 2.81).

![Tela principal do MNote2 2.79](../screenshots/MNote2_2_79_editor.png)

### Instalação

- **Windows**: execute `bin/win_MNote2_81.exe`.
- **Linux x86_64 / ARM64**: baixe o `.deb` da arquitetura na
  [página de releases](https://github.com/marcelomaurin/MNote2/releases/latest) e instale com
  `sudo apt install ./mnote2-2.81_amd64.deb` (ou `_arm64.deb` para Raspberry
  Pi 4/5 e outras placas ARM de 64 bits). Detalhes em
  [Build e pacotes Linux](build_linux.md).

## 1. Interface da IDE

A área central contém os documentos abertos em abas. As janelas de ferramenta
ficam organizadas como em uma IDE:

- esquerda: Solution, Files e Database;
- direita: AI, Tasks, Properties, Changes, AI Monitor e AI Components Lab;
- inferior: Search Results, Problems, Output, Terminal e Task List.

![Projeto aberto: Solution à esquerda, barra Build/Run e tarefas EAP à direita](../screenshots/MNote2_2_79_ide_projeto_tarefas.png)

Com um projeto aberto, a barra contextual mostra a linguagem do documento e os
botões **Outline**, **Build**, **Run**, **Ir para definição** e **Comentar**,
além da pesquisa de comandos (`Ctrl+Q`) e do botão **IA**.

O menu **View** mostra ou oculta cada painel. **View > Reset Layout** recupera
as posições e tamanhos iniciais. O layout é preservado ao fechar normalmente o
programa. A barra de status mostra linha, coluna, linguagem, codificação, estado
da IA e estado do projeto.

### Componente neural-api

Ao abrir, o MNote2 verifica se existe a pasta `neural-api` ao lado do
executável. Se ela não existir, a busca pelo instalador ocorre em segundo plano
na pasta `bin` do repositório `marcelomaurin/neural-api`. O arquivo é salvo na
pasta local de downloads do MNote2 e só é oferecido para execução depois da
validação de tamanho e integridade. O instalador nunca é executado sem uma
confirmação do usuário. Se o repositório ainda não tiver a pasta `bin`, a IDE
continua funcionando e apresenta um aviso.

## 2. Arquivos, comandos e atalhos

Use **File > New**, **Load**, **Save** e **Save as** para trabalhar com
documentos. O painel Files faz a varredura da raiz do projeto sem travar a tela
e permite abrir arquivos encontrados.

Atalhos principais:

| Atalho | Ação |
|---|---|
| `Ctrl+N` | novo documento |
| `Ctrl+L` | abrir arquivo |
| `Ctrl+S` | salvar |
| `Ctrl+Shift+S` | salvar todos |
| `Ctrl+F` ou `F3` | localizar |
| `Ctrl+H` | substituir |
| `F3` / `Shift+F3` | próxima/anterior ocorrência |
| `Ctrl+Shift+H` | Replace in Files |
| `Ctrl+Q` ou `Ctrl+Shift+P` | paleta de comandos |
| `Ctrl+P` | abrir arquivo rapidamente |
| `F12` | ir para definição |
| `Shift+F12` | localizar referências |
| `Ctrl+Alt+Space` | sugestão explícita da IA |

A paleta pesquisa por nome e categoria; por exemplo, digitar “salvar” permite
executar **Salvar Tudo** sem navegar pelos menus.

## 3. Linguagens, tema e autocomplete

A linguagem é identificada pela extensão e aparece na barra contextual. Há
perfis para Pascal/Lazarus, Python, SQL, JavaScript, JSON, XML, HTML, CSS,
Markdown e arquivos de texto/configuração. Comentários e opções editoriais
respeitam o perfil atual.

O tema e a fonte são persistidos. Se um tema JSON for inválido, o MNote2 usa o
tema de fallback e registra o problema. Os temas `Light`, `Dark` e `Blue` ficam
em `themes/*.json` e são escolhidos pelo menu **Theme**.

![Tema escuro com arquivos Pascal, SQL e Python abertos em abas](../screenshots/MNote2_2_79_tema_escuro_abas.png)

O autocomplete local agrega palavras da linguagem, identificadores do buffer,
símbolos Pascal do projeto, snippets e objetos do dicionário SQL. Ele é
determinístico e não chama a internet. Sugestão de código por IA é uma ação
separada e explícita em `Ctrl+Alt+Space`; os dois popups não se sobrepõem.

## 4. Busca e substituição

A barra de busca funciona sem bloquear a edição. Ela oferece:

- busca literal, palavra inteira e expressão regular;
- destaque de ocorrências e contador;
- documento atual, documentos abertos ou arquivos da raiz;
- máscaras Include/Exclude e exclusão de binários;
- progresso, cancelamento e histórico;
- navegação exata por linha e coluna, inclusive em UTF-8.

Replace in Files sempre apresenta preview. É possível desmarcar arquivos antes
do Apply. A operação usa backup, escrita atômica e rollback; uma falha em um
arquivo restaura o que já havia sido alterado.

## 5. Projetos e tarefas

Crie ou abra um projeto pelo menu **Projeto** (logo após **Arquivo**: Novo,
Abrir, Salvar e Fechar Projeto) ou pelos botões do **Solution Explorer**. O MNote2 reconhece a pasta diretamente, o descritor
`.mnoteproj.json`, projetos Lazarus `.lpi`/`.lpr` e o formato legado `.db`.

O projeto ativo é um contexto único. Ao trocá-lo, Solution Explorer, Files,
Tasks, Task List, Changes, Terminal, busca, índice de símbolos, Build e IA
passam juntos para a nova raiz. Fechar o projeto preserva os documentos já
abertos, mas desativa as operações dependentes de projeto.

O Solution Explorer apresenta pastas e arquivos hierarquicamente, abre o item
com duplo clique, acompanha o arquivo ativo e oferece atualizar, recolher,
mostrar arquivos gerados, criar, renomear, excluir item vazio, copiar caminho e
consultar propriedades. Diretórios internos como `.git`, `.mnote` e artefatos
de compilação ficam ocultos por padrão.

### 5.1. Assistente de Novo Projeto

**Projeto > Novo Projeto** abre o assistente guiado por IA, em cinco etapas:

1. **Projeto**: nome, proposta, origem (novo ou importar pasta existente),
   pasta de destino e banco de dados;
2. **Escopo IA**: especificação com escopo, módulos e requisitos. O botão
   **Gerar Especificação com IA** escreve a partir da proposta, mas o texto
   também pode ser digitado à mão;
3. **Linguagens e SSH**: linguagens do projeto e, opcionalmente, o servidor
   remoto;
4. **Banco de Dados**: tipo e dados de conexão do banco do sistema;
5. **Atividades**: lista inicial de tarefas (área, prioridade e descrição),
   gerada com IA ou editada com **Adicionar Tarefa** e **Remover**.

![Etapa 1 do assistente de novo projeto](../screenshots/MNote2_2_79_novo_projeto_1.png)

![Etapa 3: linguagens e servidor SSH](../screenshots/MNote2_2_79_novo_projeto_3_linguagens_ssh.png)

![Etapa 4: banco de dados do sistema](../screenshots/MNote2_2_79_novo_projeto_4_bancos.png)

![Etapa 5: atividades que serão enviadas ao painel Tasks](../screenshots/MNote2_2_79_novo_projeto_5_atividades.png)

**Concluir** cria na pasta de destino o descritor `<nome>.mnoteproj.json` e o
banco `<nome>.db` (copiado de `db/projeto_padrao.db`), e envia as atividades ao
painel Tasks. Abra o projeto em seguida por **Projeto > Abrir Projeto**.

### 5.2. Tarefas

A aba Tasks tem as subabas **Tarefas (EAP)**, **Objetivo/Escopo** e
**Requisitos (RF/RNF)**. Os botões **+ Tarefa**, **+ Resumo** e **+ Marco**
montam a estrutura analítica; as setas movem e indentam itens. A aba permite criar,
editar, confirmar, iniciar e concluir tarefas. Cada tarefa pode conter descrição
longa, critérios de aceite, dependências, estimativas, perfil responsável,
arquivos, restrições, commits e arquivos exclusivos.

O histórico registra estado anterior e novo. Gantt, Timeline e Risk Matrix
aparecem como visões opcionais e mostram uma mensagem clara quando não há
dados. Task List indexa `TODO`, `FIXME`, `HACK`, `NOTE` e tokens configurados nos
fontes; um comentário pode originar uma tarefa mantendo arquivo e linha.

Planos gerados por IA são contratos JSON validados. A revisão usa checkboxes,
mantém revisões anteriores e só persiste a substituição depois da confirmação.

## 6. Conversa digitada e conversa por voz

O comportamento depende da entrada:

- pergunta digitada: a resposta aparece por escrito e não é falada;
- comando reconhecido por voz: a resposta aparece no histórico e é falada.

O padrão de ativação é **“OK MNote”**, no mesmo conceito de “OK Google”. Uma
frase recebida por voz sem o prefixo não é enviada à IA. Dizer apenas “OK MNote”
faz o programa responder “Estou ouvindo”. Exemplo:

```text
OK MNote, explique a função selecionada
```

Ative e configure ToolsOuvir para o serviço de reconhecimento TCP. Configure
ToolsFalar para o serviço de síntese; no Windows, a fala possui fallback real
por SAPI quando o serviço TCP não está disponível. A frase de ativação pode ser
alterada na configuração. Se voz estiver desativada ou indisponível, o programa
informa o estado e continua funcionando por texto.

## 7. IA e confirmação de dúvidas

Providers configuráveis: OpenAI, OpenRouter, Cerebras, servidor local
compatível e Gemini. Tokens ficam apenas no `mnote.cfg` local.

A IA usa camadas separadas de Gestão, Triagem, Trabalho Leve, Recuperação,
Árbitro e Banco. O router escolhe o perfil por regras reproduzíveis. Quando
faltam objetivo, escopo ou autorização relevantes, Gestão pergunta e aguarda a
confirmação; a dúvida não é convertida em ação por suposição.

O orçamento mostrado é uma estimativa, não uma contagem exata. O programa
separa janela de entrada e saída reservada, limita tentativas e rodadas,
classifica erros antes de retry e bloqueia ciclos entre agentes. **Parar IA**
cancela a sessão ativa.

O AI Monitor mostra a árvore de solicitações, decisões, ações, resultados,
tentativas, orçamento e motivos de roteamento sem revelar tokens.

![AI Monitor](../screenshots/MNote2_AI_Monitor_2_63.png)

## 8. Alterações de fonte propostas pela IA

**IA > Propor correção com IA** cria uma proposta; nenhum fonte muda nessa
etapa. O painel Changes mostra original, proposta e diff. É possível aceitar ou
rejeitar arquivos e hunks individuais.

O Apply exige confirmação explícita e valida novamente caminho, texto esperado
e hash. Depois grava de forma atômica, mantém backup/histórico e executa a
validação configurada. Se o teste falhar, a tarefa não é concluída e o rollback
é oferecido. O rollback recusa apagar uma alteração manual feita depois do
Apply.

## 9. Banco de dados e SQL

MQuery2 continua executando consultas solicitadas diretamente pelo usuário. A
aba Data Dictionary reutiliza a mesma conexão Zeos:

- PostgreSQL e SQLite: suportados;
- MySQL, Firebird, Oracle e MSSQL: experimentais;
- protocolo desconhecido: indisponível.

![Conexão SQLite no MQuery2 com a árvore de tabelas, campos e chaves](../screenshots/MNote2_2_79_mquery_sqlite_conexao.png)

O dicionário pode ser exportado sem consultar novamente e alimenta autocomplete
e contexto resumido para IA. A IA de banco recebe metadados, propõe SQL e valida
placeholders, mas nunca executa o SQL gerado. A transferência ao editor principal
exige confirmação. Em produção, revise especialmente `UPDATE`, `DELETE`,
`DROP`, `ALTER` e `CREATE`.

### 9.1. Consultas e autocomplete SQL

Cada banco do MQuery2 (MySQL, PostgreSQL, SQLite, SQL Server e Oracle) tem a
aba **Consultas**, logo depois da aba de conexão. Nela é possível manter várias
consultas abertas ao mesmo tempo, cada uma com o editor em cima e o resultado
embaixo, separados por um divisor arrastável.

![Aba Consultas do MQuery2 com autocomplete de colunas pelo apelido](../imgs/mquery_consultas.png)

- **Nova consulta** (Ctrl+N) abre outra aba SQL1, SQL2…; **Abrir** (Ctrl+O)
  carrega um ou mais arquivos `.sql`; **Salvar** (Ctrl+S) e **Salvar como**
  (Ctrl+Shift+S) gravam o texto; **Fechar** (Ctrl+W ou clique do meio na aba)
  pergunta antes de descartar alterações. O asterisco no título indica texto
  não salvo. O menu de contexto das abas também oferece **Fechar as outras**.
- **Executar** (F5 ou Ctrl+Enter) executa o trecho selecionado ou, sem seleção,
  o texto todo. Comandos separados por `;` são executados em sequência e a
  execução para no primeiro erro. Blocos de procedimento (`CREATE FUNCTION`,
  `CREATE PROCEDURE`, `CREATE TRIGGER`, `BEGIN … END`, `DECLARE`) são enviados
  inteiros.
- O resultado tem duas abas: **Dados**, com a grade e a barra de navegação, e
  **Mensagens**, com o registro de cada comando (registros retornados, linhas
  afetadas ou erro). A barra inferior mostra a situação, o total de registros
  e o tempo de execução.
- A grade abre somente para leitura; marque **Permitir edição na grade** para
  alterar registros.
- Todas as consultas de um banco usam a conexão da aba de conexão daquele
  banco. Sem conexão, a execução é recusada com aviso.

O autocomplete vale para as abas de consulta e para os editores SQL antigos de
cada banco:

- abre com Ctrl+Espaço e sozinho ao digitar `.`;
- depois de `apelido.` lista as colunas da tabela daquele apelido
  (`FROM Person.Person p` → `p.` mostra as colunas de `Person`);
- depois de `FROM`, `JOIN`, `INTO` e `UPDATE` lista apenas tabelas;
- nos demais pontos mostra primeiro as colunas das tabelas usadas na consulta,
  depois apelidos, palavras-chave e tabelas;
- a lista é filtrada conforme a digitação.

As tabelas e colunas vêm da árvore do banco; conecte e carregue a estrutura
antes de usar. No PostgreSQL a árvore guarda o nome da tabela sem o schema:
`schema.tabela` é reconhecido, mas o schema em si não é sugerido.

As abas antigas **SQL** e **Grid** continuam disponíveis, porque a IA de banco
e o envio de SQL a partir do editor principal ainda usam esses editores.

A aba **Grid** mostra o resultado com navegação, edição opcional
(**Editar na grade**), **Atualizar (F5)**, **Editar SQL (DER)**, **Chart**,
**Exportar CSV** e exportação **JSON**.

![Resultado de uma consulta na aba Grid](../screenshots/MNote2_2_79_mquery_grid.png)

**Chart** abre a janela **Gráficos e Mapa**: escolha o tipo (barras, linhas,
pizza…), a coluna da categoria (eixo X), a coluna do valor (eixo Y), a
agregação e quantos itens exibir. **Exportar PNG**, **Imprimir**,
**Personalizar** e **Wizard Gráfico** completam a janela.

![Gráfico de pedidos por região](../screenshots/MNote2_2_79_mquery_grafico.png)

### 9.2. Diagrama do banco

Na pasta do banco no MQuery, use **Abrir diagrama do banco**. O Solution Explorer
oferece o mesmo comando em cada banco conectado e em suas tabelas. O comando
mantém a conexão da pasta escolhida, independentemente da aba ativa. Ao partir
de uma tabela, mostra essa tabela e suas relações diretas; **Todas** remove o foco.

A aba **DER (SELECT)** da conexão mostra as tabelas e as relações e monta o
`SELECT` com os `JOIN` das tabelas marcadas; o texto pode ser editado e
executado direto (F5), com o resultado na aba **Grid**.

![DER com SELECT gerado a partir de clientes, pedidos e produtos](../screenshots/MNote2_2_79_mquery_der_select.png)

Arraste as tabelas pelo cabeçalho. Use **+**, **−**, **Ajustar**, as barras de
rolagem e o filtro de schema/tabela para navegar. **Organizar** distribui as
caixas em grade, aproximando tabelas relacionadas. PK/FK indicam as chaves; o asterisco indica NOT NULL.

**Salvar posições** grava posições, zoom, filtro e tabela em foco por banco, no diretório
de configuração da aplicação, subpasta diagrams. **Exportar PNG** salva a imagem
visível pelo filtro. **Atualizar** relê a conexão original e mantém posições de
objetos ainda existentes; se a conexão mudou ou está desconectada, mantém o
snapshot anterior e informa o erro. Objetos renomeados são tratados como novos.

A leitura SQLite foi testada localmente e cobre o schema main. Oracle,
PostgreSQL, SQL Server e MySQL têm integração pelo Zeos, ainda pendente de
validação em servidores reais. A leitura ocorre em segundo plano com uma conexão
independente. **Cancelar** descarta a nova leitura e mantém o diagrama anterior.
Se o driver estiver aguardando uma resposta, o cancelamento será observado quando
a operação retornar; a interface continua disponível. Fechar a janela não espera
essa operação. Metadados não confirmados e objetos temporários da sessão original
não são transportados. SQLite em memória é recusado neste modo; use um arquivo
persistido. Não há edição da estrutura nem aplicação de DDL.
Veja o [plano e acompanhamento](plano_diagrama_mquery.md) para as pendências.

### 9.3. Conexão e dicionário Oracle

- **Servidor**: informe `host` ou `host:porta` (padrão 1521). Com o servidor
  preenchido, o MQuery conecta direto em `//host:porta/banco`, sem precisar de
  `tnsnames.ora`. Se o servidor não reconhecer o nome como serviço (ORA-12514),
  tenta de novo como SID. Com o servidor vazio, o campo **Banco** é procurado
  no `tnsnames.ora` (em `libs\oracle\win32\network\admin`).
- **Schema**: dono das tabelas. Vazio usa o próprio usuário. Um número nesse
  campo é tratado como porta digitada no lugar errado e é ignorado, com aviso
  no log. A árvore, o dicionário, a comparação, o diagrama e as dependências
  usam sempre o mesmo dono: o que a árvore carregou.
- **Árvore**: cada tabela mostra `fields`, `Primary Key`, `Chave Estrangeira`,
  `Índices` e `Triggers`. Tabelas internas de índices de domínio (`DR$…`, Oracle
  Text) e da lixeira (`BIN$…`) não são listadas.
- **Dicionário de dados**: gera `CREATE TABLE` com tipos completos
  (`VARCHAR2(n CHAR)`, `NVARCHAR2`, `NUMBER(p,s)`), chave primária, chaves
  estrangeiras (inclusive para outro schema), índices (`CREATE [UNIQUE|BITMAP]
  INDEX`) e descrições. A descrição de cada campo aparece ao lado da coluna e
  também como `COMMENT ON TABLE/COLUMN`. Índices de domínio e baseados em
  função saem como comentário. Uma falha em uma parte do catálogo é registrada
  no log e o restante do dicionário é gerado.

## 10. Build, Problems, Output e Terminal

Build e Rebuild escolhem o perfil do projeto e executam processo real fora da
UI. Stdout e stderr aparecem no canal Build do Output. Mensagens FPC/Lazarus são
convertidas em Problems com arquivo, linha, coluna, severidade e código; duplo
clique abre a posição. **Parar Build** cancela o processo.

O Output mantém canais independentes, incluindo Build e AI. Limpar um canal não
apaga os outros. O Terminal inicia na raiz do projeto e executa somente o comando
digitado pelo usuário.

## 11. Files, documentos e Components Lab

Files gera inventário real da raiz. As ferramentas de documento exportam dados
para TXT e PDF e pedem confirmação antes de gravar. O grafo distingue relações
factuais das inferidas.

AI Components Lab lista cada capacidade e sua disponibilidade. Chromium/CEF,
visão, ML, rede, industrial e hardware são opcionais; a ausência deles nunca
impede o núcleo da IDE de iniciar e não é apresentada como integração simulada.

## 12. Menu Ferramentas

O menu **Ferramentas** reúne MQuery (`F4`), Pastas (`F2`), Visualizador de Log
(`F11`), ChatGPT, ImgJSON, DOS2UNIX, Validar JSON, Stress Web API Studio,
Testar componente Python, Diagnóstico Python, Prompt CMD, Gerenciador SSH/SFTP
e os geradores de hash MD5, SHA-1, SHA-256, SHA-512 e **Gerador de Hash
Completo**.

### 12.1. Stress Web API Studio

Testa endpoints HTTP/HTTPS. Escolha o verbo, a URL base e o caminho; **Enviar
(1x)** faz uma chamada e **Iniciar Stress** repete no intervalo definido (com
limite opcional de requisições). Os cartões mostram enviadas, sucesso, falhas,
retornos, latência e taxa; a grade registra cada chamada. As abas **Log de
Eventos**, **Payload (JSON)**, **Última Resposta** e **Configurações**
completam a ferramenta. **Zerar** limpa as métricas.

![Stress Web API Studio](../screenshots/MNote2_2_79_stress_web_api.png)

No Windows, HTTPS usa `libssl-1_1.dll` e `libcrypto-1_1.dll` na pasta do
executável; sem elas a chamada falha com "Arquivo não encontrado".

### 12.2. Gerenciador SSH / SFTP

Guarda perfis de servidor (**Salvar Perfil**, **Salvar Como**, **Excluir
Perfil**) com host, porta, pasta remota, usuário e autenticação por senha ou
chave `.pem`. Depois de **Conectar SSH**, as abas **Arquivos (SFTP)**, **Editor
Remoto** e **Terminal Remoto (SSH)** permitem navegar, editar e executar
comandos no servidor.

![Gerenciador SSH / SFTP](../screenshots/MNote2_2_79_ssh_sftp.png)

### 12.3. Prompt CMD e Diagnóstico Python

**Prompt CMD** abre um prompt de comando do sistema já posicionado na pasta do
projeto ativo. **Diagnóstico Python** gera no canal Python do Output o
relatório do conector (DLL carregada, versão e caminhos), útil quando a
execução de scripts falha.

![Prompt CMD na pasta do projeto](../screenshots/MNote2_2_79_prompt_cmd.png)

## 13. Configuração, privacidade e diagnóstico

`mnote.cfg` fica no perfil local do usuário e pode conter tokens, senhas de
banco, endpoints, paths e preferências. Não publique esse arquivo. Use
`mnote.example.cfg` como modelo seguro.

Arquivos de projeto, sessão e relatório não devem conter credenciais. O MNote2
limita tamanho de contexto e saída, não segue caminhos para fora da raiz e não
executa instruções encontradas dentro do conteúdo de um arquivo.

Em caso de problema:

- IA: confira provider, modelo, token, rede e o motivo no AI Monitor;
- voz: confira ToolsOuvir/ToolsFalar, IP, porta e a frase “OK MNote”;
- Python: confira DLL, versão e arquitetura;
- banco: confira protocolo Zeos, biblioteca cliente e conexão;
- build: confira Output e Problems;
- layout: use **View > Reset Layout**.
