unit umigracaowizard;

{ Wizard de migração de tabelas (estrutura e dados) entre bancos do Query Tools.
  Motores: 0 MySQL, 1 PostgreSQL, 2 SQLite, 3 SQL Server, 4 Oracle.

  A origem é a conexão da aba Tools que abriu o wizard. O destino pode ser
  outra conexão aberta (inclusive de outro tipo de banco), outro banco/schema
  no mesmo servidor da origem ou um arquivo SQLite (novo ou existente).

  Passos: 1 origem e destino, 2 tabelas, 3 opções, 4 revisão do script de
  estrutura (editável), 5 execução (estrutura e cópia dos dados). }

{$mode objfpc}{$H+}{$codepage utf8}

interface

uses
  Classes, SysUtils, Math, StrUtils, LazUTF8, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, ComCtrls, CheckLst, DB, FmtBCD,
  SynEdit, SynHighlighterSQL, ZConnection, ZDataset, ZDatasetParam, ZSqlMetadata;

const
  MIG_MODO_CONEXAO = 0;      // outra conexão aberta no Query Tools
  MIG_MODO_MESMO_SERV = 1;   // outro banco/schema no servidor da origem
  MIG_MODO_SQLITE = 2;       // arquivo SQLite (Conn serve de modelo)

type
  TMigLado = record
    Engine: Integer;
    Conn: TZConnection;
    Banco, Schema: string;
    Descricao: string;
    Modo: Integer;
  end;
  TMigLados = array of TMigLado;

  TMigColuna = record
    Nome: string;
    FieldType: TFieldType;
    Tamanho, Precisao, Escala: Integer;
    TipoNativo: string;
    NotNull, PK: Boolean;
  end;
  TMigColunas = array of TMigColuna;

  { TfrmMigracaoWizard }

  TfrmMigracaoWizard = class(TForm)
  private
    FOrigem: TMigLado;
    FDestinos: TMigLados;
    FDestino: TMigLado;
    FDestinoTemp: Boolean;      // FDestino.Conn foi criada pelo wizard
    FTabelasOrigemLidas: Boolean;
    FTabelasDestino: TStringList;
    FExecutando, FCancelar, FConcluido: Boolean;

    FPnlHeader: TPanel;
    FLblStepTitle, FLblStepDesc: TLabel;
    FPnlFooter: TPanel;
    FBtnBack, FBtnNext, FBtnClose: TButton;
    FPC: TPageControl;
    FTS1, FTS2, FTS3, FTS4, FTS5: TTabSheet;

    // Passo 1
    FLblOrigem: TLabel;
    FRgDestino: TRadioGroup;
    FLblBanco, FLblSchema, FLblDestHint: TLabel;
    FEdBanco, FEdSchema: TEdit;
    FBtnArquivo: TButton;
    FSaveSQLiteDlg: TSaveDialog;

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
    procedure UpdateStepUI;
    function NomeMotor(AEngine: Integer): string;
    function QuoteId(AEngine: Integer; const AName: string): string;
    function Qualificado(const ALado: TMigLado; const ATabela: string): string;
    function NomeDestino(const AName: string): string;
    function ClonarConexao(ABase: TZConnection; const ABanco: string): TZConnection;
    procedure LiberarDestino;
    function PrepararDestino: Boolean;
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

    procedure RgDestinoClick(Sender: TObject);
    procedure BtnArquivoClick(Sender: TObject);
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
    constructor CreateWizard(AOwner: TComponent; const AOrigem: TMigLado;
      const ADestinos: TMigLados);
    destructor Destroy; override;
  end;

implementation

const
  TIPOS_TEXTO = [ftString, ftFixedChar, ftWideString, ftFixedWideChar];
  TIPOS_MEMO = [ftMemo, ftWideMemo, ftFmtMemo, ftOraClob];
  TIPOS_BLOB = [ftBlob, ftGraphic, ftBytes, ftVarBytes, ftOraBlob, ftTypedBinary];

{ TfrmMigracaoWizard }

constructor TfrmMigracaoWizard.CreateWizard(AOwner: TComponent;
  const AOrigem: TMigLado; const ADestinos: TMigLados);
begin
  inherited CreateNew(AOwner);
  FOrigem := AOrigem;
  FDestinos := Copy(ADestinos);
  FTabelasDestino := TStringList.Create;
  FTabelasDestino.CaseSensitive := False;

  Caption := 'Wizard de Migração de Tabelas (' + NomeMotor(FOrigem.Engine) + ')';
  Width := 980;
  Height := 680;
  Position := poScreenCenter;
  OnCloseQuery := @FormCloseQuery;

  BuildUI;
  UpdateStepUI;
end;

destructor TfrmMigracaoWizard.Destroy;
begin
  LiberarDestino;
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

  FBtnBack := TButton.Create(FPnlFooter);
  FBtnBack.Parent := FPnlFooter;
  FBtnBack.Caption := '< Voltar';
  FBtnBack.SetBounds(640, 10, 95, 26);
  FBtnBack.Anchors := [akTop, akRight];
  FBtnBack.OnClick := @BtnBackClick;

  FBtnNext := TButton.Create(FPnlFooter);
  FBtnNext.Parent := FPnlFooter;
  FBtnNext.Caption := 'Avançar >';
  FBtnNext.SetBounds(742, 10, 110, 26);
  FBtnNext.Anchors := [akTop, akRight];
  FBtnNext.OnClick := @BtnNextClick;

  FBtnClose := TButton.Create(FPnlFooter);
  FBtnClose.Parent := FPnlFooter;
  FBtnClose.Caption := 'Fechar';
  FBtnClose.SetBounds(860, 10, 95, 26);
  FBtnClose.Anchors := [akTop, akRight];
  FBtnClose.OnClick := @BtnCloseClick;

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
  Lbl := TLabel.Create(FTS1);
  Lbl.Parent := FTS1;
  Lbl.Caption := 'Origem:';
  Lbl.Font.Style := [fsBold];
  Lbl.SetBounds(16, 16, 80, 18);

  FLblOrigem := TLabel.Create(FTS1);
  FLblOrigem.Parent := FTS1;
  FLblOrigem.Caption := FOrigem.Descricao;
  FLblOrigem.SetBounds(100, 16, 840, 18);

  FRgDestino := TRadioGroup.Create(FTS1);
  FRgDestino.Parent := FTS1;
  FRgDestino.Caption := 'Destino';
  FRgDestino.SetBounds(16, 46, 930, 40 + 24 * Max(1, Length(FDestinos)));
  for I := 0 to High(FDestinos) do
    FRgDestino.Items.Add(FDestinos[I].Descricao);
  FRgDestino.OnClick := @RgDestinoClick;

  FLblBanco := TLabel.Create(FTS1);
  FLblBanco.Parent := FTS1;
  FLblBanco.SetBounds(16, FRgDestino.Top + FRgDestino.Height + 18, 130, 18);

  FEdBanco := TEdit.Create(FTS1);
  FEdBanco.Parent := FTS1;
  FEdBanco.SetBounds(150, FLblBanco.Top - 3, 560, 24);

  FBtnArquivo := TButton.Create(FTS1);
  FBtnArquivo.Parent := FTS1;
  FBtnArquivo.Caption := 'Escolher...';
  FBtnArquivo.SetBounds(718, FEdBanco.Top, 100, 24);
  FBtnArquivo.OnClick := @BtnArquivoClick;

  FLblSchema := TLabel.Create(FTS1);
  FLblSchema.Parent := FTS1;
  FLblSchema.Caption := 'Schema:';
  FLblSchema.SetBounds(16, FLblBanco.Top + 34, 130, 18);

  FEdSchema := TEdit.Create(FTS1);
  FEdSchema.Parent := FTS1;
  FEdSchema.SetBounds(150, FLblSchema.Top - 3, 260, 24);

  FLblDestHint := TLabel.Create(FTS1);
  FLblDestHint.Parent := FTS1;
  FLblDestHint.WordWrap := True;
  FLblDestHint.AutoSize := False;
  FLblDestHint.Font.Color := RGBToColor(71, 85, 105);
  FLblDestHint.SetBounds(16, FLblSchema.Top + 40, 930, 60);
  FLblDestHint.Caption :=
    'Para migrar para outro tipo de banco, conecte-o antes na aba dele no Query Tools; ' +
    'a conexão aberta passa a aparecer nesta lista. O destino pode ser um banco/schema ' +
    'diferente no mesmo servidor ou um arquivo SQLite (criado se não existir).';

  FSaveSQLiteDlg := TSaveDialog.Create(Self);
  FSaveSQLiteDlg.Title := 'Arquivo SQLite de destino';
  FSaveSQLiteDlg.DefaultExt := 'db';
  FSaveSQLiteDlg.Filter := 'Bancos SQLite (*.db;*.sqlite;*.sqlite3;*.db3)|*.db;*.sqlite;*.sqlite3;*.db3|Todos os arquivos (*.*)|*.*';
  FSaveSQLiteDlg.Options := FSaveSQLiteDlg.Options - [ofOverwritePrompt];

  if FRgDestino.Items.Count > 0 then
    FRgDestino.ItemIndex := 0;
  RgDestinoClick(nil);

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
  FCbNomes.Items.Add('Converter para minúsculas');
  FCbNomes.ItemIndex := 0;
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
         FLblStepDesc.Caption := 'Acompanhe a migração. O botão Fechar interrompe ao fim do registro atual.';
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

function TfrmMigracaoWizard.ClonarConexao(ABase: TZConnection; const ABanco: string): TZConnection;
begin
  Result := TZConnection.Create(nil);
  try
    Result.Protocol := ABase.Protocol;
    Result.HostName := ABase.HostName;
    Result.Port := ABase.Port;
    Result.User := ABase.User;
    Result.Password := ABase.Password;
    Result.LibraryLocation := ABase.LibraryLocation;
    {$IFDEF WINDOWS}
    if (Result.LibraryLocation = '') and (Pos('sqlite', LowerCase(ABase.Protocol)) > 0) then
    begin
      if FileExists(ExtractFilePath(Application.ExeName) + 'libs\sqlite\win32\sqlite3.dll') then
        Result.LibraryLocation := ExtractFilePath(Application.ExeName) + 'libs\sqlite\win32\sqlite3.dll'
      else if FileExists(ExpandFileName(ExtractFilePath(Application.ExeName) + '..\libs\sqlite\win32\sqlite3.dll')) then
        Result.LibraryLocation := ExpandFileName(ExtractFilePath(Application.ExeName) + '..\libs\sqlite\win32\sqlite3.dll');
    end;
    {$ENDIF}
    Result.ClientCodepage := ABase.ClientCodepage;
    Result.ControlsCodePage := ABase.ControlsCodePage;
    Result.Properties.Assign(ABase.Properties);
    Result.LoginPrompt := False;
    Result.Database := ABanco;
    Result.Connect;
  except
    Result.Free;
    raise;
  end;
end;

procedure TfrmMigracaoWizard.LiberarDestino;
begin
  if FDestinoTemp and (FDestino.Conn <> nil) then
  begin
    try
      FDestino.Conn.Disconnect;
    except
    end;
    FreeAndNil(FDestino.Conn);
  end;
  FDestinoTemp := False;
  FDestino.Conn := nil;
end;

{ Monta FDestino a partir do passo 1 e conecta; lê as tabelas que já existem. }
function TfrmMigracaoWizard.PrepararDestino: Boolean;
var
  Sel: TMigLado;
  Banco, Schema: string;
begin
  Result := False;
  if FRgDestino.ItemIndex < 0 then
  begin
    ShowMessage('Escolha um destino.');
    Exit;
  end;
  LiberarDestino;
  Sel := FDestinos[FRgDestino.ItemIndex];
  Banco := Trim(FEdBanco.Text);
  Schema := Trim(FEdSchema.Text);
  FDestino := Sel;
  FDestino.Conn := nil;

  try
    case Sel.Modo of
      MIG_MODO_CONEXAO:
        begin
          FDestino.Conn := Sel.Conn;
          FDestino.Banco := Sel.Conn.Database;
          FDestino.Schema := Schema;
        end;
      MIG_MODO_MESMO_SERV:
        begin
          FDestino.Schema := Schema;
          if Sel.Engine = 4 then
          begin
            // Oracle: mesma conexão, outro schema (dono)
            FDestino.Conn := Sel.Conn;
            FDestino.Schema := UpperCase(Schema);
          end
          else if (Banco = '') or SameText(Banco, Sel.Conn.Database) then
          begin
            FDestino.Conn := Sel.Conn;
            FDestino.Banco := Sel.Conn.Database;
          end
          else
          begin
            FDestino.Conn := ClonarConexao(Sel.Conn, Banco);
            FDestinoTemp := True;
            FDestino.Banco := Banco;
          end;
        end;
      MIG_MODO_SQLITE:
        begin
          if Banco = '' then
          begin
            ShowMessage('Informe o arquivo SQLite de destino.');
            Exit;
          end;
          FDestino.Conn := ClonarConexao(Sel.Conn, Banco);
          FDestinoTemp := True;
          FDestino.Banco := Banco;
          FDestino.Schema := '';
        end;
    end;

    if (FDestino.Engine in [1, 3, 4]) and (FDestino.Schema = '') then
    begin
      ShowMessage('Informe o schema de destino.');
      LiberarDestino;
      Exit;
    end;
    if (FDestino.Conn = FOrigem.Conn) and SameText(FDestino.Schema, FOrigem.Schema) then
    begin
      ShowMessage('Origem e destino são o mesmo banco/schema. Escolha outro destino.');
      LiberarDestino;
      Exit;
    end;
    if not FDestino.Conn.Connected then
      FDestino.Conn.Connect;

    FTabelasDestino.Clear;
    LerTabelas(FDestino, FTabelasDestino);
    Result := True;
  except
    on E: Exception do
    begin
      LiberarDestino;
      ShowMessage('Não foi possível usar o destino: ' + E.Message);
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
        PK.Delimiter := ',';
        PK.StrictDelimiter := True;
        S.Add('  PRIMARY KEY (' + StringReplace(PK.DelimitedText, ',', ', ', [rfReplaceAll]) + ')');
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

procedure TfrmMigracaoWizard.RgDestinoClick(Sender: TObject);
var
  D: TMigLado;
begin
  if FRgDestino.ItemIndex < 0 then Exit;
  D := FDestinos[FRgDestino.ItemIndex];
  FBtnArquivo.Visible := D.Modo = MIG_MODO_SQLITE;
  FLblBanco.Caption := IfThen(D.Modo = MIG_MODO_SQLITE, 'Arquivo SQLite:', 'Banco:');
  FEdBanco.Text := D.Banco;
  FEdSchema.Text := D.Schema;

  case D.Modo of
    MIG_MODO_CONEXAO:
      FEdBanco.Enabled := False;
    MIG_MODO_MESMO_SERV:
      FEdBanco.Enabled := D.Engine in [0, 1, 3];
    MIG_MODO_SQLITE:
      FEdBanco.Enabled := True;
  end;
  FEdSchema.Enabled := (D.Engine in [1, 3, 4]) and (D.Modo <> MIG_MODO_SQLITE);
  FLblSchema.Enabled := FEdSchema.Enabled;
  if not FEdSchema.Enabled then
    FEdSchema.Text := '';

  // Sugestão de conversão de nomes conforme o destino
  if FCbNomes <> nil then
  begin
    if (D.Engine = 4) and (FOrigem.Engine <> 4) then
      FCbNomes.ItemIndex := 1
    else if (FOrigem.Engine = 4) and (D.Engine <> 4) then
      FCbNomes.ItemIndex := 2
    else
      FCbNomes.ItemIndex := 0;
  end;
end;

procedure TfrmMigracaoWizard.BtnArquivoClick(Sender: TObject);
begin
  FSaveSQLiteDlg.FileName := FEdBanco.Text;
  if FSaveSQLiteDlg.Execute then
    FEdBanco.Text := FSaveSQLiteDlg.FileName;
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
          if not PrepararDestino then Exit;
          if not FTabelasOrigemLidas then
          begin
            Tabs := TStringList.Create;
            try
              LerTabelas(FOrigem, Tabs);
              FClbTabelas.Items.Assign(Tabs);
              FClbTabelas.CheckAll(cbChecked);
              FTabelasOrigemLidas := True;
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
