unit umigracaowizard;

{ Wizard de migração de tabelas (estrutura e dados) entre bancos do Query Tools.
  Motores: 0 MySQL, 1 PostgreSQL, 2 SQLite, 3 SQL Server, 4 Oracle.

  Qualquer banco para qualquer banco: o passo 1 escolhe o tipo e os acessos
  (servidor, porta, usuário, senha, banco/arquivo, schema) da origem e do
  destino. O wizard abre conexões próprias, sem mexer nas conexões das abas;
  o formulário principal só informa como preparar a biblioteca cliente de
  cada tipo de banco (TMigConfigurarConexao).

  Passos: 1 origem e destino, 2 tabelas, 3 opções, 4 revisão do script de
  estrutura (editável), 5 execução (estrutura e cópia dos dados). }

{$mode objfpc}{$H+}{$codepage utf8}

interface

uses
  Classes, SysUtils, Math, StrUtils, LazUTF8, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, ComCtrls, CheckLst, DB, FmtBCD,
  SynEdit, SynHighlighterSQL, ZConnection, ZDataset, ZDatasetParam, ZSqlMetadata,
  mquery_sqlassist;

type
  { Acessos de um tipo de banco (valores iniciais vindos do Query Tools) }
  TMigAcesso = record
    Host: string;
    Porta: Integer;
    Usuario, Senha, Banco, Schema: string;
  end;
  TMigAcessos = array[0..4] of TMigAcesso;

  { Ajusta protocolo e biblioteca cliente de AConn para o tipo de banco }
  TMigConfigurarConexao = function(AEngine: Integer; AConn: TZConnection;
    out AErro: string): Boolean of object;

  TMigLado = record
    Engine: Integer;
    Conn: TZConnection;
    Banco, Schema: string;
    Descricao: string;
  end;

  TMigColuna = record
    Nome: string;
    FieldType: TFieldType;
    Tamanho, Precisao, Escala: Integer;
    TipoNativo: string;
    NotNull, PK: Boolean;
  end;
  TMigColunas = array of TMigColuna;

  { Campos de conexão de um lado (0 origem, 1 destino) }
  TMigPainel = record
    GB: TGroupBox;
    CbTipo: TComboBox;
    LblHost, LblPorta, LblUsuario, LblSenha, LblBanco, LblSchema, LblStatus: TLabel;
    EdHost, EdPorta, EdUsuario, EdSenha, EdBanco, EdSchema: TEdit;
    BtnArquivo, BtnTestar: TButton;
  end;

  { TfrmMigracaoWizard }

  TfrmMigracaoWizard = class(TForm)
  private
    FAcessos: TMigAcessos;
    FConfigurar: TMigConfigurarConexao;
    FEngineOrigemInicial, FEngineDestinoInicial: Integer;
    FOrigem: TMigLado;
    FDestino: TMigLado;
    FAssinaturaOrigem: string;  // tabelas da origem já lidas para estes acessos
    FTabelasDestino: TStringList;
    FExecutando, FCancelar, FConcluido: Boolean;

    FPnlHeader: TPanel;
    FLblStepTitle, FLblStepDesc: TLabel;
    FPnlFooter: TPanel;
    FBtnBack, FBtnNext, FBtnClose: TButton;
    FPC: TPageControl;
    FTS1, FTS2, FTS3, FTS4, FTS5: TTabSheet;

    // Passo 1
    FPainel: array[0..1] of TMigPainel;
    FLblDestHint: TLabel;
    FOpenSQLiteDlg, FSaveSQLiteDlg: TOpenDialog;

    // Passo 2
    FClbTabelas: TCheckListBox;
    FBtnMarcar, FBtnDesmarcar: TButton;
    FLblTabelasInfo: TLabel;

    // Passo 3
    FChkCriar, FChkDados, FChkLimpar, FChkPararErro: TCheckBox;
    FRgExiste: TRadioGroup;
    FCbNomes: TComboBox;
    FEdLote: TEdit;
    FLblOpcoesHint: TLabel;

    // Passo 4
    FSynSQL: TSynEdit;
    FSQLSyn: TSynSQLSyn;
    FBtnRegerar, FBtnSalvarSQL: TButton;
    FSaveSQLDlg: TSaveDialog;

    // Passo 5
    FProgress: TProgressBar;
    FLblProgresso: TLabel;
    FMemoLog: TMemo;

    procedure BuildUI;
    procedure BuildPainel(ALado: Integer; ALeft: Integer; const ATitulo: string);
    procedure UpdateStepUI;
    function NomeMotor(AEngine: Integer): string;
    function QuoteId(AEngine: Integer; const AName: string): string;
    function Qualificado(const ALado: TMigLado; const ATabela: string): string;
    function NomeDestino(const AName: string): string;
    function PainelEngine(ALado: Integer): Integer;
    procedure PreencherPainel(ALado: Integer);
    procedure AjustarPainel(ALado: Integer);
    procedure SugerirNomes;
    function AbrirConexao(ALado: Integer; out AResultado: TMigLado; out AErro: string): Boolean;
    procedure LiberarConexoes;
    function PrepararConexoes: Boolean;
    procedure LerTabelas(const ALado: TMigLado; AList: TStrings);
    function LerColunas(const ALado: TMigLado; const ATabela: string): TMigColunas;
    function TipoDestino(const ACol: TMigColuna): string;
    function TipoGenerico(const ACol: TMigColuna; AEngine: Integer): string;
    function GerarScript: string;
    function TabelasSelecionadas: TStringList;
    procedure DividirScript(const AScript: string; AOut: TStrings);
    procedure Log(const AMsg: string);
    procedure ExecutarMigracao;
    function CopiarDados(const ATabela: string; out ALinhas: Int64): Boolean;
    procedure AtribuirParam(P: TZParam; F: TField);

    procedure CbTipoChange(Sender: TObject);
    procedure BtnArquivoClick(Sender: TObject);
    procedure BtnTestarClick(Sender: TObject);
    procedure BtnMarcarClick(Sender: TObject);
    procedure BtnDesmarcarClick(Sender: TObject);
    procedure ClbTabelasClickCheck(Sender: TObject);
    procedure BtnRegerarClick(Sender: TObject);
    procedure BtnSalvarSQLClick(Sender: TObject);
    procedure BtnBackClick(Sender: TObject);
    procedure BtnNextClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  public
    { AEngineOrigem: tipo de banco da aba que abriu o wizard; AEngineDestino:
      sugestão inicial para o destino. }
    constructor CreateWizard(AOwner: TComponent; AEngineOrigem, AEngineDestino: Integer;
      const AAcessos: TMigAcessos; AConfigurar: TMigConfigurarConexao);
    destructor Destroy; override;
  end;

implementation

const
  TIPOS_TEXTO = [ftString, ftFixedChar, ftWideString, ftFixedWideChar];
  TIPOS_MEMO = [ftMemo, ftWideMemo, ftFmtMemo, ftOraClob];
  TIPOS_BLOB = [ftBlob, ftGraphic, ftBytes, ftVarBytes, ftOraBlob, ftTypedBinary];
  PORTA_PADRAO: array[0..4] of Integer = (3306, 5432, 0, 1433, 1521);

{ TfrmMigracaoWizard }

constructor TfrmMigracaoWizard.CreateWizard(AOwner: TComponent;
  AEngineOrigem, AEngineDestino: Integer; const AAcessos: TMigAcessos;
  AConfigurar: TMigConfigurarConexao);
begin
  inherited CreateNew(AOwner);
  FAcessos := AAcessos;
  FConfigurar := AConfigurar;
  FEngineOrigemInicial := EnsureRange(AEngineOrigem, 0, 4);
  FEngineDestinoInicial := EnsureRange(AEngineDestino, 0, 4);
  FTabelasDestino := TStringList.Create;
  FTabelasDestino.CaseSensitive := False;

  Caption := 'Wizard de Migração de Tabelas';
  Width := 980;
  Height := 680;
  Position := poScreenCenter;
  OnCloseQuery := @FormCloseQuery;

  BuildUI;
  UpdateStepUI;
end;

destructor TfrmMigracaoWizard.Destroy;
begin
  LiberarConexoes;
  FTabelasDestino.Free;
  inherited Destroy;
end;

procedure TfrmMigracaoWizard.BuildUI;
var
  I: Integer;
  Lbl: TLabel;
  Pnl: TPanel;
begin
  // Cabeçalho
  FPnlHeader := TPanel.Create(Self);
  FPnlHeader.Parent := Self;
  FPnlHeader.Align := alTop;
  FPnlHeader.Height := 58;
  FPnlHeader.BevelOuter := bvNone;
  FPnlHeader.Color := RGBToColor(238, 242, 246);

  FLblStepTitle := TLabel.Create(FPnlHeader);
  FLblStepTitle.Parent := FPnlHeader;
  FLblStepTitle.Font.Size := 12;
  FLblStepTitle.Font.Style := [fsBold];
  FLblStepTitle.SetBounds(14, 8, 900, 22);

  FLblStepDesc := TLabel.Create(FPnlHeader);
  FLblStepDesc.Parent := FPnlHeader;
  FLblStepDesc.Font.Color := RGBToColor(71, 85, 105);
  FLblStepDesc.SetBounds(14, 33, 900, 18);

  // Rodapé
  FPnlFooter := TPanel.Create(Self);
  FPnlFooter.Parent := Self;
  FPnlFooter.Align := alBottom;
  FPnlFooter.Height := 46;
  FPnlFooter.BevelOuter := bvNone;
  FPnlFooter.Color := RGBToColor(245, 247, 250);

  { Botões ancorados à direita do rodapé (Cancelar, Avançar, Voltar). Antes
    usavam coordenadas fixas (x 640..955) definidas quando o rodapé ainda
    não tinha a largura da janela: ficavam fora da área visível. }
  FBtnClose := TButton.Create(FPnlFooter);
  FBtnClose.Parent := FPnlFooter;
  FBtnClose.Caption := 'Cancelar';
  FBtnClose.Width := 100;
  FBtnClose.Height := 28;
  FBtnClose.AnchorSideRight.Control := FPnlFooter;
  FBtnClose.AnchorSideRight.Side := asrBottom;
  FBtnClose.AnchorVerticalCenterTo(FPnlFooter);
  FBtnClose.Anchors := [akRight, akTop];
  FBtnClose.BorderSpacing.Right := 14;
  FBtnClose.Cancel := True;
  FBtnClose.OnClick := @BtnCloseClick;

  FBtnNext := TButton.Create(FPnlFooter);
  FBtnNext.Parent := FPnlFooter;
  FBtnNext.Caption := 'Avançar >';
  FBtnNext.Width := 120;
  FBtnNext.Height := 28;
  FBtnNext.AnchorSideRight.Control := FBtnClose;
  FBtnNext.AnchorSideRight.Side := asrTop;
  FBtnNext.AnchorVerticalCenterTo(FPnlFooter);
  FBtnNext.Anchors := [akRight, akTop];
  FBtnNext.BorderSpacing.Right := 8;
  FBtnNext.Default := True;
  FBtnNext.OnClick := @BtnNextClick;

  FBtnBack := TButton.Create(FPnlFooter);
  FBtnBack.Parent := FPnlFooter;
  FBtnBack.Caption := '< Voltar';
  FBtnBack.Width := 100;
  FBtnBack.Height := 28;
  FBtnBack.AnchorSideRight.Control := FBtnNext;
  FBtnBack.AnchorSideRight.Side := asrTop;
  FBtnBack.AnchorVerticalCenterTo(FPnlFooter);
  FBtnBack.Anchors := [akRight, akTop];
  FBtnBack.BorderSpacing.Right := 8;
  FBtnBack.OnClick := @BtnBackClick;

  FPC := TPageControl.Create(Self);
  FPC.Parent := Self;
  FPC.Align := alClient;
  FPC.ShowTabs := False;

  FTS1 := TTabSheet.Create(FPC); FTS1.PageControl := FPC;
  FTS2 := TTabSheet.Create(FPC); FTS2.PageControl := FPC;
  FTS3 := TTabSheet.Create(FPC); FTS3.PageControl := FPC;
  FTS4 := TTabSheet.Create(FPC); FTS4.PageControl := FPC;
  FTS5 := TTabSheet.Create(FPC); FTS5.PageControl := FPC;

  // ==================== PASSO 1: origem e destino ====================
  BuildPainel(0, 12, 'Origem');
  BuildPainel(1, 486, 'Destino');

  FLblDestHint := TLabel.Create(FTS1);
  FLblDestHint.Parent := FTS1;
  FLblDestHint.WordWrap := True;
  FLblDestHint.AutoSize := False;
  FLblDestHint.Font.Color := RGBToColor(71, 85, 105);
  FLblDestHint.SetBounds(12, 386, 940, 90);
  FLblDestHint.Caption :=
    'Escolha o tipo de banco e os acessos da origem e do destino: qualquer banco para ' +
    'qualquer banco (ex.: PostgreSQL -> MySQL, MySQL -> Oracle, SQL Server -> PostgreSQL) ' +
    'ou outro banco/schema do mesmo tipo. Os campos começam com os acessos configurados ' +
    'no Query Tools. O wizard abre conexões próprias e não altera as conexões das abas. ' +
    'No SQLite informe o arquivo (o de destino é criado se não existir). No Oracle, ' +
    '"Banco" é o serviço (ou SID) e "Schema" o dono das tabelas.';

  FOpenSQLiteDlg := TOpenDialog.Create(Self);
  FOpenSQLiteDlg.Title := 'Arquivo SQLite de origem';
  FOpenSQLiteDlg.Filter := 'Bancos SQLite (*.db;*.sqlite;*.sqlite3;*.db3)|*.db;*.sqlite;*.sqlite3;*.db3|Todos os arquivos (*.*)|*.*';
  FSaveSQLiteDlg := TSaveDialog.Create(Self);
  FSaveSQLiteDlg.Title := 'Arquivo SQLite de destino';
  FSaveSQLiteDlg.DefaultExt := 'db';
  FSaveSQLiteDlg.Filter := FOpenSQLiteDlg.Filter;
  FSaveSQLiteDlg.Options := FSaveSQLiteDlg.Options - [ofOverwritePrompt];

  FPainel[0].CbTipo.ItemIndex := FEngineOrigemInicial;
  FPainel[1].CbTipo.ItemIndex := FEngineDestinoInicial;
  PreencherPainel(0);
  PreencherPainel(1);
  // ==================== PASSO 2: tabelas ====================
  Pnl := TPanel.Create(FTS2);
  Pnl.Parent := FTS2;
  Pnl.Align := alTop;
  Pnl.Height := 42;
  Pnl.BevelOuter := bvNone;

  FBtnMarcar := TButton.Create(Pnl);
  FBtnMarcar.Parent := Pnl;
  FBtnMarcar.Caption := 'Marcar todas';
  FBtnMarcar.SetBounds(12, 8, 120, 26);
  FBtnMarcar.OnClick := @BtnMarcarClick;

  FBtnDesmarcar := TButton.Create(Pnl);
  FBtnDesmarcar.Parent := Pnl;
  FBtnDesmarcar.Caption := 'Desmarcar todas';
  FBtnDesmarcar.SetBounds(140, 8, 120, 26);
  FBtnDesmarcar.OnClick := @BtnDesmarcarClick;

  FLblTabelasInfo := TLabel.Create(Pnl);
  FLblTabelasInfo.Parent := Pnl;
  FLblTabelasInfo.SetBounds(276, 13, 650, 18);

  FClbTabelas := TCheckListBox.Create(FTS2);
  FClbTabelas.Parent := FTS2;
  FClbTabelas.Align := alClient;
  FClbTabelas.BorderSpacing.Around := 8;
  FClbTabelas.Columns := 3;
  FClbTabelas.OnClickCheck := @ClbTabelasClickCheck;

  // ==================== PASSO 3: opções ====================
  FChkCriar := TCheckBox.Create(FTS3);
  FChkCriar.Parent := FTS3;
  FChkCriar.Caption := 'Criar a estrutura das tabelas no destino (CREATE TABLE com colunas, NOT NULL e chave primária)';
  FChkCriar.Checked := True;
  FChkCriar.SetBounds(16, 16, 900, 22);

  FRgExiste := TRadioGroup.Create(FTS3);
  FRgExiste.Parent := FTS3;
  FRgExiste.Caption := 'Se a tabela já existir no destino';
  FRgExiste.Items.Add('Manter a tabela existente (não recriar)');
  FRgExiste.Items.Add('Apagar e recriar (DROP TABLE + CREATE TABLE)');
  FRgExiste.ItemIndex := 0;
  FRgExiste.SetBounds(36, 44, 500, 74);

  FChkDados := TCheckBox.Create(FTS3);
  FChkDados.Parent := FTS3;
  FChkDados.Caption := 'Copiar os dados (registros) das tabelas';
  FChkDados.Checked := True;
  FChkDados.SetBounds(16, 132, 900, 22);

  FChkLimpar := TCheckBox.Create(FTS3);
  FChkLimpar.Parent := FTS3;
  FChkLimpar.Caption := 'Apagar os registros que já existem na tabela de destino antes de copiar (DELETE)';
  FChkLimpar.SetBounds(36, 158, 880, 22);

  Lbl := TLabel.Create(FTS3);
  Lbl.Parent := FTS3;
  Lbl.Caption := 'Commit a cada (registros):';
  Lbl.SetBounds(36, 192, 170, 18);

  FEdLote := TEdit.Create(FTS3);
  FEdLote.Parent := FTS3;
  FEdLote.Text := '1000';
  FEdLote.SetBounds(210, 189, 90, 24);

  Lbl := TLabel.Create(FTS3);
  Lbl.Parent := FTS3;
  Lbl.Caption := 'Nomes de tabelas e colunas no destino:';
  Lbl.SetBounds(16, 232, 250, 18);

  FCbNomes := TComboBox.Create(FTS3);
  FCbNomes.Parent := FTS3;
  FCbNomes.Style := csDropDownList;
  FCbNomes.Items.Add('Manter como na origem');
  FCbNomes.Items.Add('Converter para MAIÚSCULAS');
  FCbNomes.ItemIndex := 0;
  SugerirNomes;
  FCbNomes.SetBounds(270, 228, 260, 24);

  FChkPararErro := TCheckBox.Create(FTS3);
  FChkPararErro.Parent := FTS3;
  FChkPararErro.Caption := 'Parar no primeiro erro (senão registra o erro no log e segue para a próxima tabela)';
  FChkPararErro.SetBounds(16, 268, 900, 22);

  FLblOpcoesHint := TLabel.Create(FTS3);
  FLblOpcoesHint.Parent := FTS3;
  FLblOpcoesHint.WordWrap := True;
  FLblOpcoesHint.AutoSize := False;
  FLblOpcoesHint.Font.Color := RGBToColor(71, 85, 105);
  FLblOpcoesHint.SetBounds(16, 306, 930, 90);
  FLblOpcoesHint.Caption :=
    'Entre bancos do mesmo tipo os tipos de coluna são mantidos; entre tipos diferentes ' +
    'eles são convertidos para o equivalente no destino. O script de estrutura aparece ' +
    'no próximo passo e pode ser editado antes da execução. Índices, chaves estrangeiras, ' +
    'valores padrão, sequências e gatilhos não são migrados. Os dados são gravados nas ' +
    'tabelas com o nome convertido conforme a opção acima.';

  // ==================== PASSO 4: script ====================
  Pnl := TPanel.Create(FTS4);
  Pnl.Parent := FTS4;
  Pnl.Align := alTop;
  Pnl.Height := 42;
  Pnl.BevelOuter := bvNone;

  FBtnRegerar := TButton.Create(Pnl);
  FBtnRegerar.Parent := Pnl;
  FBtnRegerar.Caption := 'Regerar script';
  FBtnRegerar.SetBounds(12, 8, 130, 26);
  FBtnRegerar.OnClick := @BtnRegerarClick;

  FBtnSalvarSQL := TButton.Create(Pnl);
  FBtnSalvarSQL.Parent := Pnl;
  FBtnSalvarSQL.Caption := 'Salvar .sql...';
  FBtnSalvarSQL.SetBounds(150, 8, 130, 26);
  FBtnSalvarSQL.OnClick := @BtnSalvarSQLClick;

  Lbl := TLabel.Create(Pnl);
  Lbl.Parent := Pnl;
  Lbl.Caption := 'Cada comando termina com ";" no fim da linha.';
  Lbl.Font.Color := RGBToColor(71, 85, 105);
  Lbl.SetBounds(296, 13, 600, 18);

  FSQLSyn := TSynSQLSyn.Create(Self);
  FSynSQL := TSynEdit.Create(FTS4);
  FSynSQL.Parent := FTS4;
  FSynSQL.Align := alClient;
  FSynSQL.Highlighter := FSQLSyn;
  FSynSQL.Font.Name := 'Consolas';
  FSynSQL.Font.Size := 10;

  FSaveSQLDlg := TSaveDialog.Create(Self);
  FSaveSQLDlg.Title := 'Salvar script de estrutura';
  FSaveSQLDlg.DefaultExt := 'sql';
  FSaveSQLDlg.Filter := 'Arquivos SQL (*.sql)|*.sql|Todos os arquivos (*.*)|*.*';

  // ==================== PASSO 5: execução ====================
  Pnl := TPanel.Create(FTS5);
  Pnl.Parent := FTS5;
  Pnl.Align := alTop;
  Pnl.Height := 56;
  Pnl.BevelOuter := bvNone;

  FLblProgresso := TLabel.Create(Pnl);
  FLblProgresso.Parent := Pnl;
  FLblProgresso.SetBounds(12, 6, 930, 18);

  FProgress := TProgressBar.Create(Pnl);
  FProgress.Parent := Pnl;
  FProgress.SetBounds(12, 28, 930, 18);

  FMemoLog := TMemo.Create(FTS5);
  FMemoLog.Parent := FTS5;
  FMemoLog.Align := alClient;
  FMemoLog.ReadOnly := True;
  FMemoLog.ScrollBars := ssAutoBoth;
  FMemoLog.Font.Name := 'Consolas';
  FMemoLog.Font.Size := 9;

  FPC.ActivePage := FTS1;
end;

procedure TfrmMigracaoWizard.UpdateStepUI;
begin
  FBtnBack.Enabled := (FPC.ActivePageIndex > 0) and (FPC.ActivePageIndex < 4);
  FBtnNext.Enabled := FPC.ActivePageIndex < 4;
  FBtnNext.Caption := 'Avançar >';
  if (FPC.ActivePageIndex < 4) or FExecutando then
    FBtnClose.Caption := 'Cancelar'
  else
    FBtnClose.Caption := 'Fechar';
  case FPC.ActivePageIndex of
    0: begin
         FLblStepTitle.Caption := 'Passo 1 de 5 — Origem e destino';
         FLblStepDesc.Caption := 'Escolha para onde as tabelas serão migradas.';
       end;
    1: begin
         FLblStepTitle.Caption := 'Passo 2 de 5 — Tabelas';
         FLblStepDesc.Caption := 'Marque as tabelas da origem que serão migradas.';
       end;
    2: begin
         FLblStepTitle.Caption := 'Passo 3 de 5 — Opções';
         FLblStepDesc.Caption := 'Defina se cria a estrutura, se copia os dados e como tratar tabelas existentes.';
         FBtnNext.Caption := 'Gerar script >';
       end;
    3: begin
         FLblStepTitle.Caption := 'Passo 4 de 5 — Revisar script de estrutura';
         FLblStepDesc.Caption := 'Confira e ajuste o script; ao clicar em Migrar ele é executado no destino e os dados são copiados.';
         FBtnNext.Caption := 'Migrar';
       end;
    4: begin
         FLblStepTitle.Caption := 'Passo 5 de 5 — Execução';
         FLblStepDesc.Caption := 'Acompanhe a migração. O botão Cancelar interrompe ao fim do registro atual.';
       end;
  end;
end;

function TfrmMigracaoWizard.NomeMotor(AEngine: Integer): string;
begin
  case AEngine of
    0: Result := 'MySQL';
    1: Result := 'PostgreSQL';
    2: Result := 'SQLite';
    3: Result := 'SQL Server';
    4: Result := 'Oracle';
  else
    Result := '?';
  end;
end;

function TfrmMigracaoWizard.QuoteId(AEngine: Integer; const AName: string): string;
begin
  case AEngine of
    0: Result := '`' + StringReplace(AName, '`', '``', [rfReplaceAll]) + '`';
    3: Result := '[' + StringReplace(AName, ']', ']]', [rfReplaceAll]) + ']';
  else
    Result := '"' + StringReplace(AName, '"', '""', [rfReplaceAll]) + '"';
  end;
end;

function TfrmMigracaoWizard.Qualificado(const ALado: TMigLado; const ATabela: string): string;
begin
  if (ALado.Engine in [1, 3, 4]) and (ALado.Schema <> '') then
    Result := QuoteId(ALado.Engine, ALado.Schema) + '.' + QuoteId(ALado.Engine, ATabela)
  else
    Result := QuoteId(ALado.Engine, ATabela);
end;

function TfrmMigracaoWizard.NomeDestino(const AName: string): string;
begin
  case FCbNomes.ItemIndex of
    1: Result := UTF8UpperCase(AName);
    2: Result := UTF8LowerCase(AName);
  else
    Result := AName;
  end;
end;

procedure TfrmMigracaoWizard.BuildPainel(ALado: Integer; ALeft: Integer; const ATitulo: string);
var
  P: ^TMigPainel;
  Y: Integer;

  function NovoLabel(const ACaption: string; ATop: Integer): TLabel;
  begin
    Result := TLabel.Create(P^.GB);
    Result.Parent := P^.GB;
    Result.Caption := ACaption;
    Result.SetBounds(12, ATop + 3, 110, 18);
  end;

  function NovoEdit(ATop, AWidth: Integer): TEdit;
  begin
    Result := TEdit.Create(P^.GB);
    Result.Parent := P^.GB;
    Result.SetBounds(126, ATop, AWidth, 24);
  end;

begin
  P := @FPainel[ALado];
  P^.GB := TGroupBox.Create(FTS1);
  P^.GB.Parent := FTS1;
  P^.GB.Caption := ATitulo;
  P^.GB.SetBounds(ALeft, 8, 462, 370);

  Y := 10;
  NovoLabel('Tipo de banco:', Y);
  P^.CbTipo := TComboBox.Create(P^.GB);
  P^.CbTipo.Parent := P^.GB;
  P^.CbTipo.Style := csDropDownList;
  P^.CbTipo.Items.CommaText := 'MySQL,PostgreSQL,SQLite,"SQL Server",Oracle';
  P^.CbTipo.SetBounds(126, Y, 200, 24);
  P^.CbTipo.Tag := ALado;
  P^.CbTipo.OnChange := @CbTipoChange;

  Inc(Y, 36);
  P^.LblHost := NovoLabel('Servidor:', Y);
  P^.EdHost := NovoEdit(Y, 320);
  Inc(Y, 32);
  P^.LblPorta := NovoLabel('Porta:', Y);
  P^.EdPorta := NovoEdit(Y, 90);
  Inc(Y, 32);
  P^.LblUsuario := NovoLabel('Usuário:', Y);
  P^.EdUsuario := NovoEdit(Y, 200);
  Inc(Y, 32);
  P^.LblSenha := NovoLabel('Senha:', Y);
  P^.EdSenha := NovoEdit(Y, 200);
  P^.EdSenha.PasswordChar := '*';
  Inc(Y, 32);
  P^.LblBanco := NovoLabel('Banco:', Y);
  P^.EdBanco := NovoEdit(Y, 250);
  P^.BtnArquivo := TButton.Create(P^.GB);
  P^.BtnArquivo.Parent := P^.GB;
  P^.BtnArquivo.Caption := '...';
  P^.BtnArquivo.SetBounds(382, Y, 64, 24);
  P^.BtnArquivo.Tag := ALado;
  P^.BtnArquivo.OnClick := @BtnArquivoClick;
  Inc(Y, 32);
  P^.LblSchema := NovoLabel('Schema:', Y);
  P^.EdSchema := NovoEdit(Y, 200);

  Inc(Y, 40);
  P^.BtnTestar := TButton.Create(P^.GB);
  P^.BtnTestar.Parent := P^.GB;
  P^.BtnTestar.Caption := 'Testar conexão';
  P^.BtnTestar.SetBounds(126, Y, 130, 28);
  P^.BtnTestar.Tag := ALado;
  P^.BtnTestar.OnClick := @BtnTestarClick;

  P^.LblStatus := TLabel.Create(P^.GB);
  P^.LblStatus.Parent := P^.GB;
  P^.LblStatus.AutoSize := False;
  P^.LblStatus.WordWrap := True;
  P^.LblStatus.SetBounds(12, Y + 34, 436, 40);
end;

function TfrmMigracaoWizard.PainelEngine(ALado: Integer): Integer;
begin
  Result := FPainel[ALado].CbTipo.ItemIndex;
end;

procedure TfrmMigracaoWizard.PreencherPainel(ALado: Integer);
var
  E: Integer;
  A: TMigAcesso;
begin
  E := PainelEngine(ALado);
  if E < 0 then Exit;
  A := FAcessos[E];
  with FPainel[ALado] do
  begin
    EdHost.Text := A.Host;
    if A.Porta > 0 then
      EdPorta.Text := IntToStr(A.Porta)
    else if PORTA_PADRAO[E] > 0 then
      EdPorta.Text := IntToStr(PORTA_PADRAO[E])
    else
      EdPorta.Text := '';
    EdUsuario.Text := A.Usuario;
    EdSenha.Text := A.Senha;
    EdBanco.Text := A.Banco;
    EdSchema.Text := A.Schema;
    if (EdSchema.Text = '') then
      case E of
        1: EdSchema.Text := 'public';
        3: EdSchema.Text := 'dbo';
        4: EdSchema.Text := UpperCase(A.Usuario);
      end;
    LblStatus.Caption := '';
  end;
  AjustarPainel(ALado);
  SugerirNomes;
end;

procedure TfrmMigracaoWizard.AjustarPainel(ALado: Integer);
var
  E: Integer;
  Servidor: Boolean;
begin
  E := PainelEngine(ALado);
  Servidor := E <> 2;
  with FPainel[ALado] do
  begin
    EdHost.Enabled := Servidor;      LblHost.Enabled := Servidor;
    EdPorta.Enabled := Servidor;     LblPorta.Enabled := Servidor;
    EdUsuario.Enabled := Servidor;   LblUsuario.Enabled := Servidor;
    EdSenha.Enabled := Servidor;     LblSenha.Enabled := Servidor;
    EdSchema.Enabled := E in [1, 3, 4];
    LblSchema.Enabled := EdSchema.Enabled;
    BtnArquivo.Visible := E = 2;
    case E of
      2: LblBanco.Caption := 'Arquivo:';
      4: LblBanco.Caption := 'Serviço/SID:';
    else
      LblBanco.Caption := 'Banco:';
    end;
    if E = 4 then
      LblSchema.Caption := 'Schema (dono):'
    else
      LblSchema.Caption := 'Schema:';
  end;
end;

procedure TfrmMigracaoWizard.SugerirNomes;
var
  O, D: Integer;
begin
  if FCbNomes = nil then Exit;
  O := PainelEngine(0);
  D := PainelEngine(1);
  if (D = 4) and (O <> 4) then
    FCbNomes.ItemIndex := 1
  else if (O = 4) and (D <> 4) then
    FCbNomes.ItemIndex := 2
  else
    FCbNomes.ItemIndex := 0;
end;

{ Abre uma conexão nova com os acessos do painel ALado. }
function TfrmMigracaoWizard.AbrirConexao(ALado: Integer; out AResultado: TMigLado;
  out AErro: string): Boolean;
var
  E, Porta, P: Integer;
  Host, Banco, Schema, ConnStr, SIDStr: string;
  C: TZConnection;
begin
  Result := False;
  AErro := '';
  AResultado.Conn := nil;
  E := PainelEngine(ALado);
  AResultado.Engine := E;
  if E < 0 then
  begin
    AErro := 'Escolha o tipo de banco.';
    Exit;
  end;

  with FPainel[ALado] do
  begin
    Host := Trim(EdHost.Text);
    Porta := StrToIntDef(Trim(EdPorta.Text), 0);
    Banco := Trim(EdBanco.Text);
    Schema := Trim(EdSchema.Text);
  end;
  if (E = 2) and (Banco = '') then
  begin
    AErro := 'Informe o arquivo SQLite.';
    Exit;
  end;
  if (E = 2) and (ALado = 0) and not FileExists(Banco) then
  begin
    AErro := 'Arquivo SQLite não encontrado: ' + Banco;
    Exit;
  end;
  if (E <> 2) and (Host = '') and (E <> 4) then
  begin
    AErro := 'Informe o servidor.';
    Exit;
  end;
  // host:porta no campo servidor (exceto Oracle, que monta a string própria)
  if (E in [0, 1, 3]) then
  begin
    P := LastDelimiter(':', Host);
    if (P > 1) and (Pos(':', Copy(Host, 1, P - 1)) = 0) then
    begin
      Porta := StrToIntDef(Copy(Host, P + 1, MaxInt), Porta);
      Host := Copy(Host, 1, P - 1);
    end;
  end;

  C := TZConnection.Create(nil);
  try
    C.LoginPrompt := False;
    if Assigned(FConfigurar) and not FConfigurar(E, C, AErro) then
      raise Exception.Create(AErro);
    if E = 2 then
      C.Database := Banco
    else
    begin
      C.User := FPainel[ALado].EdUsuario.Text;
      C.Password := FPainel[ALado].EdSenha.Text;
      if E = 4 then
      begin
        C.HostName := Host;
        if Porta > 0 then C.Port := Porta;
        ConnStr := BuildOracleConnectString(Host, Banco, Porta, False);
        C.Database := ConnStr;
      end
      else
      begin
        C.HostName := Host;
        if Porta > 0 then C.Port := Porta;
        C.Database := Banco;
      end;
    end;

    try
      C.Connect;
    except
      on Ex: Exception do
      begin
        // Oracle: serviço desconhecido -> tenta o mesmo nome como SID
        SIDStr := '';
        if E = 4 then
          SIDStr := BuildOracleConnectString(Host, Banco, Porta, True);
        if (E = 4) and (Pos('ORA-12514', Ex.Message) > 0) and (SIDStr <> ConnStr) then
        begin
          C.Database := SIDStr;
          C.Connect;
        end
        else
          raise;
      end;
    end;

    case E of
      1: if Schema = '' then Schema := 'public';
      3: if Schema = '' then Schema := 'dbo';
      4: if Schema = '' then Schema := UpperCase(C.User) else Schema := UpperCase(Schema);
    else
      Schema := '';
    end;
    AResultado.Conn := C;
    AResultado.Banco := Banco;
    AResultado.Schema := Schema;
    if E = 2 then
      AResultado.Descricao := 'SQLite - arquivo ' + Banco
    else
      AResultado.Descricao := NomeMotor(E) + ' - ' + Host +
        IfThen(Porta > 0, ':' + IntToStr(Porta), '') +
        IfThen(Banco <> '', ' / banco ' + Banco, '') +
        IfThen(Schema <> '', ' / schema ' + Schema, '');
    Result := True;
  except
    on Ex: Exception do
    begin
      if AErro = '' then
        AErro := Ex.Message;
      C.Free;
      AResultado.Conn := nil;
    end;
  end;
end;

procedure TfrmMigracaoWizard.LiberarConexoes;

  procedure Libera(var ALado: TMigLado);
  begin
    if ALado.Conn <> nil then
    begin
      try
        ALado.Conn.Disconnect;
      except
      end;
      FreeAndNil(ALado.Conn);
    end;
  end;

begin
  Libera(FOrigem);
  Libera(FDestino);
end;

{ Conecta origem e destino com os acessos do passo 1 e lê as tabelas que já
  existem no destino. }
function TfrmMigracaoWizard.PrepararConexoes: Boolean;
var
  Erro: string;
begin
  Result := False;
  LiberarConexoes;
  if not AbrirConexao(0, FOrigem, Erro) then
  begin
    FPainel[0].LblStatus.Font.Color := clRed;
    FPainel[0].LblStatus.Caption := 'Falha: ' + Erro;
    ShowMessage('Não foi possível conectar na origem:' + LineEnding + Erro);
    Exit;
  end;
  FPainel[0].LblStatus.Font.Color := clGreen;
  FPainel[0].LblStatus.Caption := 'Conectado.';
  if not AbrirConexao(1, FDestino, Erro) then
  begin
    FPainel[1].LblStatus.Font.Color := clRed;
    FPainel[1].LblStatus.Caption := 'Falha: ' + Erro;
    ShowMessage('Não foi possível conectar no destino:' + LineEnding + Erro);
    LiberarConexoes;
    Exit;
  end;
  FPainel[1].LblStatus.Font.Color := clGreen;
  FPainel[1].LblStatus.Caption := 'Conectado.';

  if (FOrigem.Engine = FDestino.Engine) and
     SameText(FOrigem.Descricao, FDestino.Descricao) then
  begin
    ShowMessage('Origem e destino são o mesmo banco/schema. Escolha outro destino.');
    LiberarConexoes;
    Exit;
  end;

  try
    FTabelasDestino.Clear;
    LerTabelas(FDestino, FTabelasDestino);
    Result := True;
  except
    on E: Exception do
    begin
      ShowMessage('Erro ao ler as tabelas do destino: ' + E.Message);
      LiberarConexoes;
    end;
  end;
end;
procedure TfrmMigracaoWizard.LerTabelas(const ALado: TMigLado; AList: TStrings);
var
  Q: TZQuery;
begin
  Q := TZQuery.Create(nil);
  try
    Q.Connection := ALado.Conn;
    case ALado.Engine of
      0: Q.SQL.Text :=
           'SELECT TABLE_NAME AS TABELA FROM information_schema.TABLES ' +
           'WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = ''BASE TABLE'' ORDER BY TABLE_NAME';
      1: begin
           Q.SQL.Text :=
             'SELECT table_name AS tabela FROM information_schema.tables ' +
             'WHERE table_schema = :esquema AND table_type = ''BASE TABLE'' ORDER BY table_name';
           Q.ParamByName('esquema').AsString := ALado.Schema;
         end;
      2: Q.SQL.Text :=
           'SELECT name AS tabela FROM sqlite_master WHERE type = ''table'' ' +
           'AND name NOT LIKE ''sqlite_%'' ORDER BY name';
      3: begin
           Q.SQL.Text :=
             'SELECT TABLE_NAME AS TABELA FROM INFORMATION_SCHEMA.TABLES ' +
             'WHERE TABLE_SCHEMA = :esquema AND TABLE_TYPE = ''BASE TABLE'' ORDER BY TABLE_NAME';
           Q.ParamByName('esquema').AsString := ALado.Schema;
         end;
      4: begin
           Q.SQL.Text := 'SELECT TABLE_NAME AS TABELA FROM ALL_TABLES WHERE OWNER = :dono ORDER BY TABLE_NAME';
           Q.ParamByName('dono').AsString := ALado.Schema;
         end;
    end;
    Q.Open;
    while not Q.EOF do
    begin
      AList.Add(Q.Fields[0].AsString);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function TfrmMigracaoWizard.LerColunas(const ALado: TMigLado; const ATabela: string): TMigColunas;
var
  Q: TZQuery;
  M: TZSQLMetadata;
  I, J: Integer;
  F, FNome, FTabela: TField;
begin
  Result := nil;
  Q := TZQuery.Create(nil);
  try
    // Tipos e tamanhos pelos campos do próprio dataset (igual em todos os motores)
    Q.Connection := ALado.Conn;
    Q.SQL.Text := 'SELECT * FROM ' + Qualificado(ALado, ATabela) + ' WHERE 1 = 0';
    Q.Open;
    SetLength(Result, Q.FieldCount);
    for I := 0 to Q.FieldCount - 1 do
    begin
      F := Q.Fields[I];
      Result[I].Nome := F.FieldName;
      Result[I].FieldType := F.DataType;
      Result[I].Tamanho := F.Size;
      Result[I].Precisao := 0;
      Result[I].Escala := 0;
      if F is TBCDField then
      begin
        Result[I].Precisao := TBCDField(F).Precision;
        Result[I].Escala := TBCDField(F).Size;
      end
      else if F is TFMTBCDField then
      begin
        Result[I].Precisao := TFMTBCDField(F).Precision;
        Result[I].Escala := TFMTBCDField(F).Size;
      end;
      Result[I].TipoNativo := '';
      Result[I].NotNull := False;
      Result[I].PK := False;
    end;
    Q.Close;
  finally
    Q.Free;
  end;

  // NOT NULL, nome do tipo nativo e chave primária pelo metadata do Zeos
  M := TZSQLMetadata.Create(nil);
  try
    try
      M.Connection := ALado.Conn;
      if ALado.Engine in [0, 3] then
        M.Catalog := ALado.Conn.Database;
      if ALado.Engine in [1, 3, 4] then
        M.Schema := ALado.Schema;
      M.TableName := ATabela;
      M.MetadataType := mdColumns;
      M.Open;
      FNome := M.FindField('COLUMN_NAME');
      FTabela := M.FindField('TABLE_NAME');
      while (FNome <> nil) and not M.EOF do
      begin
        if (FTabela = nil) or SameText(FTabela.AsString, ATabela) then
          for J := 0 to High(Result) do
            if SameText(Result[J].Nome, FNome.AsString) then
            begin
              if M.FindField('TYPE_NAME') <> nil then
                Result[J].TipoNativo := Trim(M.FieldByName('TYPE_NAME').AsString);
              if M.FindField('NULLABLE') <> nil then
                Result[J].NotNull := M.FieldByName('NULLABLE').AsInteger = 0;
              if (Result[J].FieldType in [ftBCD, ftFMTBcd]) and
                 (M.FindField('COLUMN_SIZE') <> nil) and (Result[J].Precisao <= 0) then
              begin
                Result[J].Precisao := M.FieldByName('COLUMN_SIZE').AsInteger;
                if M.FindField('DECIMAL_DIGITS') <> nil then
                  Result[J].Escala := M.FieldByName('DECIMAL_DIGITS').AsInteger;
              end;
              Break;
            end;
        M.Next;
      end;
      M.Close;

      M.MetadataType := mdPrimaryKeys;
      M.Open;
      FNome := M.FindField('COLUMN_NAME');
      FTabela := M.FindField('TABLE_NAME');
      while (FNome <> nil) and not M.EOF do
      begin
        if (FTabela = nil) or SameText(FTabela.AsString, ATabela) then
          for J := 0 to High(Result) do
            if SameText(Result[J].Nome, FNome.AsString) then
            begin
              Result[J].PK := True;
              Result[J].NotNull := True;
            end;
        M.Next;
      end;
      M.Close;
    except
      // Sem metadata: segue só com os tipos (todas as colunas aceitam nulo, sem PK)
    end;
  finally
    M.Free;
  end;
end;

function TfrmMigracaoWizard.TipoGenerico(const ACol: TMigColuna; AEngine: Integer): string;
var
  N, P, S: Integer;
begin
  N := ACol.Tamanho;
  P := ACol.Precisao;
  S := ACol.Escala;
  if ACol.FieldType in TIPOS_TEXTO then
  begin
    case AEngine of
      0: if (N > 0) and (N <= 4000) then Result := Format('VARCHAR(%d)', [N]) else Result := 'LONGTEXT';
      1: if (N > 0) and (N <= 10485760) then Result := Format('VARCHAR(%d)', [N]) else Result := 'TEXT';
      2: Result := 'TEXT';
      3: if (N > 0) and (N <= 4000) then Result := Format('NVARCHAR(%d)', [N]) else Result := 'NVARCHAR(MAX)';
      4: if (N > 0) and (N <= 4000) then Result := Format('VARCHAR2(%d CHAR)', [N]) else Result := 'CLOB';
    end;
    Exit;
  end;
  if ACol.FieldType in TIPOS_MEMO then
  begin
    case AEngine of
      0: Result := 'LONGTEXT';
      3: Result := 'NVARCHAR(MAX)';
      4: Result := 'CLOB';
    else
      Result := 'TEXT';
    end;
    Exit;
  end;
  if ACol.FieldType in TIPOS_BLOB then
  begin
    case AEngine of
      0: Result := 'LONGBLOB';
      1: Result := 'BYTEA';
      3: Result := 'VARBINARY(MAX)';
    else
      Result := 'BLOB';
    end;
    Exit;
  end;

  case ACol.FieldType of
    ftSmallint, ftWord:
      if AEngine = 4 then Result := 'NUMBER(5)' else Result := 'SMALLINT';
    ftInteger, ftAutoInc:
      case AEngine of
        0: Result := 'INT';
        4: Result := 'NUMBER(10)';
      else
        Result := 'INTEGER';
      end;
    ftLargeint:
      case AEngine of
        2: Result := 'INTEGER';
        4: Result := 'NUMBER(19)';
      else
        Result := 'BIGINT';
      end;
    ftBoolean:
      case AEngine of
        0: Result := 'TINYINT(1)';
        1: Result := 'BOOLEAN';
        2: Result := 'INTEGER';
        3: Result := 'BIT';
        4: Result := 'NUMBER(1)';
      end;
    ftFloat:
      case AEngine of
        0: Result := 'DOUBLE';
        1: Result := 'DOUBLE PRECISION';
        2: Result := 'REAL';
        3: Result := 'FLOAT';
        4: Result := 'BINARY_DOUBLE';
      end;
    ftCurrency:
      if AEngine = 4 then Result := 'NUMBER(19,4)' else Result := 'DECIMAL(19,4)';
    ftBCD, ftFMTBcd:
      begin
        if AEngine = 4 then Result := 'NUMBER' else Result := 'DECIMAL';
        if P > 0 then
        begin
          P := Min(P, IfThen(AEngine = 0, 65, 38));
          S := EnsureRange(S, 0, P);
          Result := Result + Format('(%d,%d)', [P, S]);
        end
        else if AEngine = 0 then
          Result := 'DECIMAL(38,10)';
      end;
    ftDate:
      Result := 'DATE';
    ftTime:
      if AEngine = 4 then Result := 'DATE' else Result := 'TIME';
    ftDateTime, ftTimeStamp:
      case AEngine of
        0, 2: Result := 'DATETIME';
        3: Result := 'DATETIME2';
      else
        Result := 'TIMESTAMP';
      end;
    ftGuid:
      if AEngine = 4 then Result := 'VARCHAR2(38)' else Result := 'VARCHAR(38)';
  else
    case AEngine of
      0: Result := 'LONGTEXT';
      3: Result := 'NVARCHAR(MAX)';
      4: Result := 'CLOB';
    else
      Result := 'TEXT';
    end;
  end;
end;

function TfrmMigracaoWizard.TipoDestino(const ACol: TMigColuna): string;
var
  T, U: string;
begin
  // Mesmo tipo de banco: mantém o tipo nativo da origem
  if (FDestino.Engine = FOrigem.Engine) and (ACol.TipoNativo <> '') then
  begin
    T := ACol.TipoNativo;
    U := UpperCase(T);
    if Pos('(', T) = 0 then
    begin
      if (ACol.FieldType in TIPOS_TEXTO) and
         ((Pos('CHAR', U) > 0) or (Pos('BINARY', U) > 0)) then
      begin
        if (FDestino.Engine = 3) and ((ACol.Tamanho <= 0) or (ACol.Tamanho > 4000)) then
          T := T + '(MAX)'
        else if (ACol.Tamanho > 0) and (ACol.Tamanho <= 10485760) then
          T := T + Format('(%d)', [ACol.Tamanho]);
      end
      else if (ACol.FieldType in [ftBCD, ftFMTBcd]) and (ACol.Precisao > 0) and
              ((U = 'NUMERIC') or (U = 'DECIMAL') or (U = 'NUMBER')) then
        T := T + Format('(%d,%d)', [ACol.Precisao, Max(0, ACol.Escala)]);
    end;
    Result := T;
  end
  else
    Result := TipoGenerico(ACol, FDestino.Engine);
end;

function TfrmMigracaoWizard.TabelasSelecionadas: TStringList;
var
  I: Integer;
begin
  Result := TStringList.Create;
  for I := 0 to FClbTabelas.Items.Count - 1 do
    if FClbTabelas.Checked[I] then
      Result.Add(FClbTabelas.Items[I]);
end;

function TfrmMigracaoWizard.GerarScript: string;
var
  S, Tabelas, PK: TStringList;
  Cols: TMigColunas;
  I, J: Integer;
  Destino, Linha: string;
  Existe: Boolean;
begin
  S := TStringList.Create;
  Tabelas := TabelasSelecionadas;
  PK := TStringList.Create;
  Screen.Cursor := crHourGlass;
  try
    S.Add('-- Migração de ' + FOrigem.Descricao);
    S.Add('-- para ' + NomeMotor(FDestino.Engine) +
      IfThen(FDestino.Banco <> '', ' - ' + FDestino.Banco, '') +
      IfThen(FDestino.Schema <> '', ' / ' + FDestino.Schema, ''));
    S.Add('-- Gerado em ' + FormatDateTime('dd/mm/yyyy hh:nn:ss', Now));
    S.Add('');
    if not FChkCriar.Checked then
    begin
      S.Add('-- Criação da estrutura desmarcada: nenhum comando de estrutura será executado.');
      Exit(S.Text);
    end;

    for I := 0 to Tabelas.Count - 1 do
    begin
      Destino := NomeDestino(Tabelas[I]);
      Existe := FTabelasDestino.IndexOf(Destino) >= 0;
      if Existe and (FRgExiste.ItemIndex = 0) then
      begin
        S.Add('-- ' + Destino + ': já existe no destino, estrutura mantida.');
        S.Add('');
        Continue;
      end;
      try
        Cols := LerColunas(FOrigem, Tabelas[I]);
      except
        on E: Exception do
        begin
          S.Add('-- ' + Tabelas[I] + ': erro ao ler a estrutura na origem: ' + E.Message);
          S.Add('');
          Continue;
        end;
      end;

      if Existe then
        S.Add('DROP TABLE ' + Qualificado(FDestino, Destino) + ';');
      S.Add('CREATE TABLE ' + Qualificado(FDestino, Destino) + ' (');
      PK.Clear;
      for J := 0 to High(Cols) do
        if Cols[J].PK then
          PK.Add(QuoteId(FDestino.Engine, NomeDestino(Cols[J].Nome)));
      for J := 0 to High(Cols) do
      begin
        Linha := '  ' + QuoteId(FDestino.Engine, NomeDestino(Cols[J].Nome)) + ' ' + TipoDestino(Cols[J]);
        if Cols[J].NotNull then
          Linha := Linha + ' NOT NULL';
        if (J < High(Cols)) or (PK.Count > 0) then
          Linha := Linha + ',';
        S.Add(Linha);
      end;
      if PK.Count > 0 then
      begin
        { Junta à mão: DelimitedText põe aspas de novo em itens que já têm
          aspas ("id" virava """id""" no PostgreSQL). }
        Linha := '';
        for J := 0 to PK.Count - 1 do
        begin
          if J > 0 then Linha := Linha + ', ';
          Linha := Linha + PK[J];
        end;
        S.Add('  PRIMARY KEY (' + Linha + ')');
      end;
      S.Add(');');
      S.Add('');
    end;
    Result := S.Text;
  finally
    Screen.Cursor := crDefault;
    PK.Free;
    Tabelas.Free;
    S.Free;
  end;
end;

procedure TfrmMigracaoWizard.DividirScript(const AScript: string; AOut: TStrings);
var
  Linhas: TStringList;
  Atual: TStringList;
  I: Integer;
  L: string;
begin
  Linhas := TStringList.Create;
  Atual := TStringList.Create;
  try
    Linhas.Text := AScript;
    for I := 0 to Linhas.Count - 1 do
    begin
      L := TrimRight(Linhas[I]);
      if (Atual.Count = 0) and ((Trim(L) = '') or (Copy(TrimLeft(L), 1, 2) = '--')) then
        Continue;
      if (L <> '') and (L[Length(L)] = ';') then
      begin
        Atual.Add(Copy(L, 1, Length(L) - 1));
        AOut.Add(Trim(Atual.Text));
        Atual.Clear;
      end
      else
        Atual.Add(L);
    end;
    if Trim(Atual.Text) <> '' then
      AOut.Add(Trim(Atual.Text));
  finally
    Atual.Free;
    Linhas.Free;
  end;
end;

procedure TfrmMigracaoWizard.Log(const AMsg: string);
begin
  FMemoLog.Lines.Add('[' + FormatDateTime('hh:nn:ss', Now) + '] ' + AMsg);
  Application.ProcessMessages;
end;

procedure TfrmMigracaoWizard.AtribuirParam(P: TZParam; F: TField);
begin
  if F.IsNull then
  begin
    if F.DataType = ftAutoInc then
      P.DataType := ftInteger
    else
      P.DataType := F.DataType;
    P.IsNull := True;
    Exit;
  end;
  if F.DataType in TIPOS_BLOB then
    P.AsBytes := F.AsBytes
  else if F.DataType in TIPOS_MEMO then
    P.AsMemo := F.AsString
  else
    case F.DataType of
      ftBoolean:
        if FDestino.Engine = 1 then
          P.AsBoolean := F.AsBoolean
        else
          P.AsInteger := Ord(F.AsBoolean);
      ftSmallint, ftInteger, ftWord, ftAutoInc:
        P.AsInteger := F.AsInteger;
      ftLargeint:
        P.AsInt64 := F.AsLargeInt;
      ftFloat, ftCurrency:
        P.AsDouble := F.AsFloat;
      ftBCD, ftFMTBcd:
        P.AsFmtBCD := F.AsBCD;
      ftDate:
        P.AsDate := F.AsDateTime;
      ftTime, ftDateTime, ftTimeStamp:
        P.AsDateTime := F.AsDateTime;
    else
      P.AsString := F.AsString;
    end;
end;

function TfrmMigracaoWizard.CopiarDados(const ATabela: string; out ALinhas: Int64): Boolean;
var
  Src: TZReadOnlyQuery;
  Ins, Exec: TZQuery;
  Destino, Cols, Vals: string;
  I, Lote: Integer;
  Identity: Boolean;
  ColsOrigem: TMigColunas;
  EmTransacao: Boolean;
begin
  Result := False;
  ALinhas := 0;
  Destino := Qualificado(FDestino, NomeDestino(ATabela));
  Lote := StrToIntDef(Trim(FEdLote.Text), 1000);
  if Lote < 1 then Lote := 1000;
  Identity := False;
  EmTransacao := False;

  Src := TZReadOnlyQuery.Create(nil);
  Ins := TZQuery.Create(nil);
  Exec := TZQuery.Create(nil);
  try
    try
      Src.Connection := FOrigem.Conn;
      Src.SQL.Text := 'SELECT * FROM ' + Qualificado(FOrigem, ATabela);
      Src.Open;

      Cols := '';
      Vals := '';
      for I := 0 to Src.FieldCount - 1 do
      begin
        if I > 0 then
        begin
          Cols := Cols + ', ';
          Vals := Vals + ', ';
        end;
        Cols := Cols + QuoteId(FDestino.Engine, NomeDestino(Src.Fields[I].FieldName));
        Vals := Vals + ':p' + IntToStr(I);
      end;

      Exec.Connection := FDestino.Conn;
      Exec.ParamCheck := False;
      if FChkLimpar.Checked then
      begin
        Exec.SQL.Text := 'DELETE FROM ' + Destino;
        Exec.ExecSQL;
        Log('  registros anteriores apagados em ' + Destino);
      end;

      // SQL Server -> SQL Server com coluna IDENTITY: permite gravar os valores originais
      if (FDestino.Engine = 3) and (FOrigem.Engine = 3) then
      begin
        ColsOrigem := LerColunas(FOrigem, ATabela);
        for I := 0 to High(ColsOrigem) do
          if Pos('IDENTITY', UpperCase(ColsOrigem[I].TipoNativo)) > 0 then
            Identity := True;
        if Identity then
        begin
          Exec.SQL.Text := 'SET IDENTITY_INSERT ' + Destino + ' ON';
          Exec.ExecSQL;
        end;
      end;

      Ins.Connection := FDestino.Conn;
      Ins.ParamCheck := True;
      Ins.SQL.Text := 'INSERT INTO ' + Destino + ' (' + Cols + ') VALUES (' + Vals + ')';

      if not FDestino.Conn.InTransaction then
      begin
        FDestino.Conn.StartTransaction;
        EmTransacao := True;
      end;
      while not Src.EOF do
      begin
        if FCancelar then
          raise Exception.Create('migração interrompida pelo usuário');
        for I := 0 to Src.FieldCount - 1 do
          AtribuirParam(Ins.Params[I], Src.Fields[I]);
        Ins.ExecSQL;
        Inc(ALinhas);
        if (ALinhas mod Lote = 0) then
        begin
          if EmTransacao then
          begin
            FDestino.Conn.Commit;
            FDestino.Conn.StartTransaction;
          end;
          FLblProgresso.Caption := Format('%s: %d registro(s) copiado(s)...', [ATabela, ALinhas]);
          Application.ProcessMessages;
        end;
        Src.Next;
      end;
      if EmTransacao then
      begin
        FDestino.Conn.Commit;
        EmTransacao := False;
      end;

      if Identity then
      begin
        Exec.SQL.Text := 'SET IDENTITY_INSERT ' + Destino + ' OFF';
        Exec.ExecSQL;
      end;
      Result := True;
    except
      on E: Exception do
      begin
        if EmTransacao and FDestino.Conn.InTransaction then
        try
          FDestino.Conn.Rollback;
        except
        end;
        Log(Format('  ERRO ao copiar %s (lote em andamento desfeito; %d registro(s) já gravados antes dele): %s',
          [ATabela, ALinhas - (ALinhas mod Lote), E.Message]));
      end;
    end;
  finally
    Exec.Free;
    Ins.Free;
    Src.Free;
  end;
end;

procedure TfrmMigracaoWizard.ExecutarMigracao;
var
  Cmds, Tabelas: TStringList;
  I, Erros: Integer;
  Linhas, Total: Int64;
  Ok: Boolean;
begin
  FExecutando := True;
  FCancelar := False;
  Erros := 0;
  Total := 0;
  FMemoLog.Clear;
  FBtnClose.Caption := 'Parar';
  Cmds := TStringList.Create;
  Tabelas := TabelasSelecionadas;
  try
    Log('Origem:  ' + FOrigem.Descricao);
    Log('Destino: ' + NomeMotor(FDestino.Engine) +
      IfThen(FDestino.Banco <> '', ' - ' + FDestino.Banco, '') +
      IfThen(FDestino.Schema <> '', ' / ' + FDestino.Schema, ''));

    // 1. Estrutura
    DividirScript(FSynSQL.Lines.Text, Cmds);
    FProgress.Max := Max(1, Cmds.Count + IfThen(FChkDados.Checked, Tabelas.Count, 0));
    FProgress.Position := 0;
    if Cmds.Count > 0 then
      Log(Format('Executando %d comando(s) de estrutura...', [Cmds.Count]));
    for I := 0 to Cmds.Count - 1 do
    begin
      if FCancelar then Break;
      FLblProgresso.Caption := Format('Estrutura: comando %d de %d', [I + 1, Cmds.Count]);
      try
        with TZQuery.Create(nil) do
        try
          Connection := FDestino.Conn;
          ParamCheck := False;
          SQL.Text := Cmds[I];
          ExecSQL;
        finally
          Free;
        end;
        Log('OK: ' + Copy(StringReplace(Cmds[I], LineEnding, ' ', [rfReplaceAll]), 1, 120));
      except
        on E: Exception do
        begin
          Inc(Erros);
          Log('ERRO: ' + Copy(StringReplace(Cmds[I], LineEnding, ' ', [rfReplaceAll]), 1, 120));
          Log('      ' + E.Message);
          if FChkPararErro.Checked then
            FCancelar := True;
        end;
      end;
      FProgress.Position := FProgress.Position + 1;
      Application.ProcessMessages;
    end;

    // 2. Dados
    if FChkDados.Checked then
      for I := 0 to Tabelas.Count - 1 do
      begin
        if FCancelar then Break;
        FLblProgresso.Caption := Format('Dados: tabela %d de %d (%s)', [I + 1, Tabelas.Count, Tabelas[I]]);
        Log('Copiando dados de ' + Tabelas[I] + '...');
        Ok := CopiarDados(Tabelas[I], Linhas);
        if Ok then
        begin
          Inc(Total, Linhas);
          Log(Format('  %d registro(s) copiado(s).', [Linhas]));
        end
        else
        begin
          Inc(Erros);
          if FChkPararErro.Checked then
            FCancelar := True;
        end;
        FProgress.Position := FProgress.Position + 1;
      end;

    if FCancelar then
      Log('Migração interrompida.')
    else
      FProgress.Position := FProgress.Max;
    Log(Format('Fim: %d erro(s), %d registro(s) copiado(s) no total.', [Erros, Total]));
    if Erros = 0 then
      FLblProgresso.Caption := 'Migração concluída sem erros.'
    else
      FLblProgresso.Caption := Format('Migração concluída com %d erro(s); veja o log.', [Erros]);
  finally
    Tabelas.Free;
    Cmds.Free;
    FExecutando := False;
    FConcluido := True;
    FBtnClose.Caption := 'Fechar';
  end;
end;

procedure TfrmMigracaoWizard.CbTipoChange(Sender: TObject);
begin
  PreencherPainel(TComponent(Sender).Tag);
end;

procedure TfrmMigracaoWizard.BtnArquivoClick(Sender: TObject);
var
  Lado: Integer;
  Dlg: TOpenDialog;
begin
  Lado := TComponent(Sender).Tag;
  if Lado = 0 then Dlg := FOpenSQLiteDlg else Dlg := FSaveSQLiteDlg;
  Dlg.FileName := FPainel[Lado].EdBanco.Text;
  if Dlg.Execute then
    FPainel[Lado].EdBanco.Text := Dlg.FileName;
end;

procedure TfrmMigracaoWizard.BtnTestarClick(Sender: TObject);
var
  Lado: Integer;
  L: TMigLado;
  Erro: string;
begin
  Lado := TComponent(Sender).Tag;
  FPainel[Lado].LblStatus.Font.Color := clDefault;
  FPainel[Lado].LblStatus.Caption := 'Conectando...';
  Application.ProcessMessages;
  Screen.Cursor := crHourGlass;
  try
    if AbrirConexao(Lado, L, Erro) then
    begin
      FPainel[Lado].LblStatus.Font.Color := clGreen;
      FPainel[Lado].LblStatus.Caption := 'Conexão OK: ' + L.Descricao;
      L.Conn.Free;
    end
    else
    begin
      FPainel[Lado].LblStatus.Font.Color := clRed;
      FPainel[Lado].LblStatus.Caption := 'Falha: ' + Erro;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;
procedure TfrmMigracaoWizard.BtnMarcarClick(Sender: TObject);
begin
  FClbTabelas.CheckAll(cbChecked);
  ClbTabelasClickCheck(nil);
end;

procedure TfrmMigracaoWizard.BtnDesmarcarClick(Sender: TObject);
begin
  FClbTabelas.CheckAll(cbUnchecked);
  ClbTabelasClickCheck(nil);
end;

procedure TfrmMigracaoWizard.ClbTabelasClickCheck(Sender: TObject);
var
  I, N, Existentes: Integer;
begin
  N := 0;
  Existentes := 0;
  for I := 0 to FClbTabelas.Items.Count - 1 do
    if FClbTabelas.Checked[I] then
    begin
      Inc(N);
      if FTabelasDestino.IndexOf(NomeDestino(FClbTabelas.Items[I])) >= 0 then
        Inc(Existentes);
    end;
  FLblTabelasInfo.Caption := Format('%d de %d tabela(s) marcada(s); %d já existe(m) no destino.',
    [N, FClbTabelas.Items.Count, Existentes]);
end;

procedure TfrmMigracaoWizard.BtnRegerarClick(Sender: TObject);
begin
  FSynSQL.Lines.Text := GerarScript;
end;

procedure TfrmMigracaoWizard.BtnSalvarSQLClick(Sender: TObject);
begin
  if FSaveSQLDlg.Execute then
    FSynSQL.Lines.SaveToFile(FSaveSQLDlg.FileName);
end;

procedure TfrmMigracaoWizard.BtnBackClick(Sender: TObject);
begin
  if FPC.ActivePageIndex > 0 then
    FPC.ActivePageIndex := FPC.ActivePageIndex - 1;
  UpdateStepUI;
end;

procedure TfrmMigracaoWizard.BtnNextClick(Sender: TObject);
var
  Tabs: TStringList;
  N: Integer;
begin
  case FPC.ActivePageIndex of
    0:
      begin
        Screen.Cursor := crHourGlass;
        try
          if not PrepararConexoes then
          begin
            Screen.Cursor := crDefault;
            Exit;
          end;
          // relê as tabelas quando os acessos da origem mudaram
          if FAssinaturaOrigem <> FOrigem.Descricao then
          begin
            Tabs := TStringList.Create;
            try
              LerTabelas(FOrigem, Tabs);
              FClbTabelas.Items.Assign(Tabs);
              FClbTabelas.CheckAll(cbChecked);
              FAssinaturaOrigem := FOrigem.Descricao;
            finally
              Tabs.Free;
            end;
          end;
        except
          on E: Exception do
          begin
            Screen.Cursor := crDefault;
            ShowMessage('Erro ao ler as tabelas da origem: ' + E.Message);
            Exit;
          end;
        end;
        Screen.Cursor := crDefault;
        ClbTabelasClickCheck(nil);
        FPC.ActivePage := FTS2;
      end;
    1:
      begin
        Tabs := TabelasSelecionadas;
        try
          N := Tabs.Count;
        finally
          Tabs.Free;
        end;
        if N = 0 then
        begin
          ShowMessage('Marque pelo menos uma tabela.');
          Exit;
        end;
        FPC.ActivePage := FTS3;
      end;
    2:
      begin
        if not FChkCriar.Checked and not FChkDados.Checked then
        begin
          ShowMessage('Marque criar a estrutura e/ou copiar os dados.');
          Exit;
        end;
        FSynSQL.Lines.Text := GerarScript;
        FPC.ActivePage := FTS4;
      end;
    3:
      begin
        if MessageDlg('Migrar',
          'Executar o script de estrutura e copiar os dados para o destino agora?',
          mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
          Exit;
        FPC.ActivePage := FTS5;
        UpdateStepUI;
        FBtnBack.Enabled := False;
        FBtnNext.Enabled := False;
        ExecutarMigracao;
        FBtnClose.Caption := 'Fechar';
        Exit;
      end;
  end;
  UpdateStepUI;
end;

procedure TfrmMigracaoWizard.BtnCloseClick(Sender: TObject);
begin
  if FExecutando then
    FCancelar := True
  else
    Close;
end;

procedure TfrmMigracaoWizard.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FExecutando then
  begin
    FCancelar := True;
    CanClose := False;
  end;
end;

end.
