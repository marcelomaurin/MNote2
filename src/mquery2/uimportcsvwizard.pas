unit uimportcsvwizard;

{$mode objfpc}{$H+}{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Grids, Menus, LCLType, LConvEncoding,
  SynEdit, SynHighlighterSQL, ZConnection, ZDataset, DB;

type
  TCSVSendSQLCallback = procedure(AEngineIndex: Integer; const ASQL: string) of object;
  TCSVRefreshTablesCallback = procedure(AEngineIndex: Integer) of object;

  { TfrmImportCSVWizard }

  TfrmImportCSVWizard = class(TForm)
  private
    FConnection: TZConnection;
    FEngineIndex: Integer;
    FEngineName: string;
    FTables: TStringList;
    FOnSendToDER: TCSVSendSQLCallback;
    FOnRefreshTables: TCSVRefreshTablesCallback;

    // Header & Wizard navigation
    FPnlHeader: TPanel;
    FLblStepTitle: TLabel;
    FLblStepDesc: TLabel;
    FPC: TPageControl;
    FTS1, FTS2, FTS3: TTabSheet;
    FPnlFooter: TPanel;
    FBtnBack: TButton;
    FBtnNext: TButton;
    FBtnClose: TButton;

    // Step 1: CSV File & Preview
    FPnlStep1Top: TPanel;
    FEdFile: TEdit;
    FBtnBrowse: TButton;
    FCbDelim: TComboBox;
    FEdCustomDelim: TEdit;
    FCbEncoding: TComboBox;
    FChkHeader: TCheckBox;
    FBtnReload: TButton;
    FLblPreviewInfo: TLabel;
    FGridPreview: TStringGrid;
    FOpenDlg: TOpenDialog;

    // Step 2: Destination & Mapping
    FPnlStep2Top: TPanel;
    FRgDestMode: TRadioGroup;
    FLblDestTable: TLabel;
    FCbDestTable: TComboBox;
    FEdWorkTable: TEdit;
    FChkTempTable: TCheckBox;
    FBtnAutoMap: TButton;
    FBtnToggleAll: TButton;
    FLblMapHint: TLabel;
    FGridMap: TStringGrid;
    FDestCols: TStringList;

    // Step 3: SQL Preview & Execution
    FPnlStep3Top: TPanel;
    FChkIncludeCreate: TCheckBox;
    FChkUseTransaction: TCheckBox;
    FBtnRegenSQL: TButton;
    FBtnSaveSQL: TButton;
    FBtnSendDER: TButton;
    FBtnExecuteNow: TButton;
    FLblExecStatus: TLabel;
    FSynSQL: TSynEdit;
    FSQLSyn: TSynSQLSyn;
    FSaveDlg: TSaveDialog;

    // Parsed CSV data
    FHeaders: TStringList;
    FRows: TList; // list of TStringList
    FAllSelected: Boolean;

    procedure BuildUI;
    procedure UpdateStepUI;
    procedure ClearParsedData;
    function CurrentDelimiter: Char;
    procedure ParseCSVLine(const ALine: string; ADelim: Char; AOut: TStrings);
    procedure LoadCSVFile;
    function SanitizeIdent(const S: string): string;
    function DetectColumnType(AColIdx: Integer): string;
    function DetectColumnFormat(AColIdx: Integer): string;
    procedure LoadDestTableColumns(const ATableName: string);
    procedure PopulateMappingGrid;
    procedure AutoMapColumns;
    function QuoteIdent(const AName: string): string;
    function FormatSQLValue(const ARaw, AFmt: string): string;
    function BuildCreateTableSQL(const ATableName: string; AIsTemp: Boolean): string;
    function BuildFullSQL(AMaxInsertPreview: Integer = 0): string;

    // Events
    procedure BtnBrowseClick(Sender: TObject);
    procedure BtnReloadClick(Sender: TObject);
    procedure CbDelimChange(Sender: TObject);
    procedure BtnBackClick(Sender: TObject);
    procedure BtnNextClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure RgDestModeClick(Sender: TObject);
    procedure CbDestTableChange(Sender: TObject);
    procedure GridMapMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure GridMapSelectEditor(Sender: TObject; aCol, aRow: Integer; var Editor: TWinControl);
    procedure BtnAutoMapClick(Sender: TObject);
    procedure BtnToggleAllClick(Sender: TObject);
    procedure BtnRegenSQLClick(Sender: TObject);
    procedure BtnSaveSQLClick(Sender: TObject);
    procedure BtnSendDERClick(Sender: TObject);
    procedure BtnExecuteNowClick(Sender: TObject);
  public
    constructor CreateWizard(AOwner: TComponent; AConnection: TZConnection;
      AEngineIndex: Integer; const AEngineName: string; ATables: TStrings);
    destructor Destroy; override;
    property OnSendToDER: TCSVSendSQLCallback read FOnSendToDER write FOnSendToDER;
    property OnRefreshTables: TCSVRefreshTablesCallback read FOnRefreshTables write FOnRefreshTables;
  end;

implementation

const
  COL_INCLUDE = 0;
  COL_CSV     = 1;
  COL_SAMPLE  = 2;
  COL_DEST    = 3;
  COL_TYPE    = 4;
  COL_FORMAT  = 5;

  FMT_TEXT    = 'Texto (aspas)';
  FMT_NUMBER  = 'Número (vírgula->ponto)';
  FMT_INT     = 'Inteiro';
  FMT_DATE_BR = 'Data BR (DD/MM/AAAA)';
  FMT_NULL_IF = 'Texto (vazio->NULL)';

{ TfrmImportCSVWizard }

constructor TfrmImportCSVWizard.CreateWizard(AOwner: TComponent;
  AConnection: TZConnection; AEngineIndex: Integer; const AEngineName: string;
  ATables: TStrings);
begin
  inherited CreateNew(AOwner);
  FConnection := AConnection;
  FEngineIndex := AEngineIndex;
  FEngineName := AEngineName;
  FTables := TStringList.Create;
  if ATables <> nil then
    FTables.Assign(ATables);
  FDestCols := TStringList.Create;
  FHeaders := TStringList.Create;
  FRows := TList.Create;
  FAllSelected := True;

  Caption := 'Wizard de Importação CSV -> SQL (' + FEngineName + ')';
  Width := 980;
  Height := 680;
  Position := poScreenCenter;

  BuildUI;
  UpdateStepUI;
end;

destructor TfrmImportCSVWizard.Destroy;
begin
  ClearParsedData;
  FRows.Free;
  FHeaders.Free;
  FDestCols.Free;
  FTables.Free;
  inherited Destroy;
end;

procedure TfrmImportCSVWizard.ClearParsedData;
var
  I: Integer;
begin
  for I := 0 to FRows.Count - 1 do
    TObject(FRows[I]).Free;
  FRows.Clear;
  FHeaders.Clear;
end;

procedure TfrmImportCSVWizard.BuildUI;
var
  Lbl: TLabel;
begin
  // Header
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

  // Footer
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

  // PageControl
  FPC := TPageControl.Create(Self);
  FPC.Parent := Self;
  FPC.Align := alClient;
  FPC.ShowTabs := False;

  FTS1 := TTabSheet.Create(FPC); FTS1.PageControl := FPC; FTS1.Caption := '1. CSV';
  FTS2 := TTabSheet.Create(FPC); FTS2.PageControl := FPC; FTS2.Caption := '2. Mapeamento';
  FTS3 := TTabSheet.Create(FPC); FTS3.PageControl := FPC; FTS3.Caption := '3. SQL e Execução';

  // ==================== STEP 1 ====================
  FPnlStep1Top := TPanel.Create(FTS1);
  FPnlStep1Top.Parent := FTS1;
  FPnlStep1Top.Align := alTop;
  FPnlStep1Top.Height := 94;
  FPnlStep1Top.BevelOuter := bvNone;

  Lbl := TLabel.Create(FPnlStep1Top);
  Lbl.Parent := FPnlStep1Top;
  Lbl.Caption := 'Arquivo CSV:';
  Lbl.SetBounds(12, 14, 80, 16);

  FEdFile := TEdit.Create(FPnlStep1Top);
  FEdFile.Parent := FPnlStep1Top;
  FEdFile.SetBounds(95, 10, 720, 24);
  FEdFile.Anchors := [akTop, akLeft, akRight];

  FBtnBrowse := TButton.Create(FPnlStep1Top);
  FBtnBrowse.Parent := FPnlStep1Top;
  FBtnBrowse.Caption := 'Selecionar CSV...';
  FBtnBrowse.SetBounds(825, 9, 130, 26);
  FBtnBrowse.Anchors := [akTop, akRight];
  FBtnBrowse.OnClick := @BtnBrowseClick;

  Lbl := TLabel.Create(FPnlStep1Top);
  Lbl.Parent := FPnlStep1Top;
  Lbl.Caption := 'Delimitador:';
  Lbl.SetBounds(12, 48, 75, 16);

  FCbDelim := TComboBox.Create(FPnlStep1Top);
  FCbDelim.Parent := FPnlStep1Top;
  FCbDelim.Style := csDropDownList;
  FCbDelim.SetBounds(95, 44, 150, 24);
  FCbDelim.Items.Add('Ponto e vírgula (;)');
  FCbDelim.Items.Add('Vírgula (,)');
  FCbDelim.Items.Add('Tabulação (TAB)');
  FCbDelim.Items.Add('Pipe (|)');
  FCbDelim.Items.Add('Outro');
  FCbDelim.ItemIndex := 0;
  FCbDelim.OnChange := @CbDelimChange;

  FEdCustomDelim := TEdit.Create(FPnlStep1Top);
  FEdCustomDelim.Parent := FPnlStep1Top;
  FEdCustomDelim.SetBounds(252, 44, 34, 24);
  FEdCustomDelim.MaxLength := 1;
  FEdCustomDelim.Text := ';';
  FEdCustomDelim.Visible := False;

  Lbl := TLabel.Create(FPnlStep1Top);
  Lbl.Parent := FPnlStep1Top;
  Lbl.Caption := 'Codificação:';
  Lbl.SetBounds(300, 48, 75, 16);

  FCbEncoding := TComboBox.Create(FPnlStep1Top);
  FCbEncoding.Parent := FPnlStep1Top;
  FCbEncoding.Style := csDropDownList;
  FCbEncoding.SetBounds(378, 44, 130, 24);
  FCbEncoding.Items.Add('UTF-8');
  FCbEncoding.Items.Add('ANSI / Latin1');
  FCbEncoding.ItemIndex := 0;

  FChkHeader := TCheckBox.Create(FPnlStep1Top);
  FChkHeader.Parent := FPnlStep1Top;
  FChkHeader.Caption := '1ª linha é cabeçalho';
  FChkHeader.SetBounds(522, 46, 160, 20);
  FChkHeader.Checked := True;

  FBtnReload := TButton.Create(FPnlStep1Top);
  FBtnReload.Parent := FPnlStep1Top;
  FBtnReload.Caption := 'Recarregar CSV';
  FBtnReload.SetBounds(692, 43, 120, 26);
  FBtnReload.OnClick := @BtnReloadClick;

  FLblPreviewInfo := TLabel.Create(FPnlStep1Top);
  FLblPreviewInfo.Parent := FPnlStep1Top;
  FLblPreviewInfo.Caption := 'Selecione um arquivo CSV para visualizar os dados.';
  FLblPreviewInfo.Font.Color := RGBToColor(71, 85, 105);
  FLblPreviewInfo.SetBounds(12, 74, 800, 16);

  FGridPreview := TStringGrid.Create(FTS1);
  FGridPreview.Parent := FTS1;
  FGridPreview.Align := alClient;
  FGridPreview.Options := FGridPreview.Options + [goColSizing, goRowSelect];
  FGridPreview.FixedCols := 0;
  FGridPreview.RowCount := 1;
  FGridPreview.ColCount := 1;

  FOpenDlg := TOpenDialog.Create(Self);
  FOpenDlg.Title := 'Selecionar arquivo CSV';
  FOpenDlg.Filter := 'Arquivos CSV (*.csv;*.txt)|*.csv;*.txt|Todos os arquivos (*.*)|*.*';

  // ==================== STEP 2 ====================
  FPnlStep2Top := TPanel.Create(FTS2);
  FPnlStep2Top.Parent := FTS2;
  FPnlStep2Top.Align := alTop;
  FPnlStep2Top.Height := 124;
  FPnlStep2Top.BevelOuter := bvNone;

  FRgDestMode := TRadioGroup.Create(FPnlStep2Top);
  FRgDestMode.Parent := FPnlStep2Top;
  FRgDestMode.Caption := 'Destino dos dados';
  FRgDestMode.Columns := 2;
  FRgDestMode.Items.Add('Tabela existente no banco');
  FRgDestMode.Items.Add('Criar tabela de trabalho / temporária');
  FRgDestMode.ItemIndex := 0;
  FRgDestMode.SetBounds(12, 6, 460, 52);
  FRgDestMode.OnClick := @RgDestModeClick;

  FLblDestTable := TLabel.Create(FPnlStep2Top);
  FLblDestTable.Parent := FPnlStep2Top;
  FLblDestTable.Caption := 'Tabela destino:';
  FLblDestTable.SetBounds(486, 12, 100, 16);

  FCbDestTable := TComboBox.Create(FPnlStep2Top);
  FCbDestTable.Parent := FPnlStep2Top;
  FCbDestTable.SetBounds(486, 32, 260, 24);
  FCbDestTable.Items.Assign(FTables);
  FCbDestTable.OnChange := @CbDestTableChange;
  if FCbDestTable.Items.Count > 0 then
    FCbDestTable.ItemIndex := 0;

  FEdWorkTable := TEdit.Create(FPnlStep2Top);
  FEdWorkTable.Parent := FPnlStep2Top;
  FEdWorkTable.SetBounds(486, 32, 260, 24);
  FEdWorkTable.Text := 'tmp_import_csv';
  FEdWorkTable.Visible := False;

  FChkTempTable := TCheckBox.Create(FPnlStep2Top);
  FChkTempTable.Parent := FPnlStep2Top;
  FChkTempTable.Caption := 'Criar como tabela temporária (TEMP / #tmp)';
  FChkTempTable.SetBounds(756, 34, 215, 20);
  FChkTempTable.Checked := True;
  FChkTempTable.Visible := False;

  FBtnAutoMap := TButton.Create(FPnlStep2Top);
  FBtnAutoMap.Parent := FPnlStep2Top;
  FBtnAutoMap.Caption := 'Auto-mapear';
  FBtnAutoMap.SetBounds(12, 68, 105, 26);
  FBtnAutoMap.OnClick := @BtnAutoMapClick;

  FBtnToggleAll := TButton.Create(FPnlStep2Top);
  FBtnToggleAll.Parent := FPnlStep2Top;
  FBtnToggleAll.Caption := 'Marcar/Desmarcar';
  FBtnToggleAll.SetBounds(124, 68, 130, 26);
  FBtnToggleAll.OnClick := @BtnToggleAllClick;

  FLblMapHint := TLabel.Create(FPnlStep2Top);
  FLblMapHint.Parent := FPnlStep2Top;
  FLblMapHint.Caption := 'Ajuste a coluna destino, tipo SQL e formato de conversão para cada campo do CSV.';
  FLblMapHint.Font.Color := RGBToColor(71, 85, 105);
  FLblMapHint.SetBounds(12, 100, 900, 16);

  FGridMap := TStringGrid.Create(FTS2);
  FGridMap.Parent := FTS2;
  FGridMap.Align := alClient;
  FGridMap.FixedCols := 0;
  FGridMap.ColCount := 6;
  FGridMap.RowCount := 1;
  FGridMap.Options := FGridMap.Options + [goEditing, goColSizing, goAlwaysShowEditor];
  FGridMap.Cells[COL_INCLUDE, 0] := 'Usar';
  FGridMap.Cells[COL_CSV, 0]     := 'Coluna CSV';
  FGridMap.Cells[COL_SAMPLE, 0]  := 'Amostra';
  FGridMap.Cells[COL_DEST, 0]    := 'Coluna Destino';
  FGridMap.Cells[COL_TYPE, 0]    := 'Tipo SQL (nova tabela)';
  FGridMap.Cells[COL_FORMAT, 0]  := 'Ajuste / Formato';
  FGridMap.ColWidths[COL_INCLUDE] := 48;
  FGridMap.ColWidths[COL_CSV]     := 160;
  FGridMap.ColWidths[COL_SAMPLE]  := 180;
  FGridMap.ColWidths[COL_DEST]    := 180;
  FGridMap.ColWidths[COL_TYPE]    := 150;
  FGridMap.ColWidths[COL_FORMAT]  := 200;
  FGridMap.OnMouseDown := @GridMapMouseDown;
  FGridMap.OnSelectEditor := @GridMapSelectEditor;

  // ==================== STEP 3 ====================
  FPnlStep3Top := TPanel.Create(FTS3);
  FPnlStep3Top.Parent := FTS3;
  FPnlStep3Top.Align := alTop;
  FPnlStep3Top.Height := 72;
  FPnlStep3Top.BevelOuter := bvNone;

  FChkIncludeCreate := TCheckBox.Create(FPnlStep3Top);
  FChkIncludeCreate.Parent := FPnlStep3Top;
  FChkIncludeCreate.Caption := 'Incluir CREATE TABLE';
  FChkIncludeCreate.SetBounds(12, 10, 160, 20);
  FChkIncludeCreate.Checked := True;

  FChkUseTransaction := TCheckBox.Create(FPnlStep3Top);
  FChkUseTransaction.Parent := FPnlStep3Top;
  FChkUseTransaction.Caption := 'Usar transação (BEGIN / COMMIT)';
  FChkUseTransaction.SetBounds(180, 10, 215, 20);
  FChkUseTransaction.Checked := False;

  FBtnRegenSQL := TButton.Create(FPnlStep3Top);
  FBtnRegenSQL.Parent := FPnlStep3Top;
  FBtnRegenSQL.Caption := 'Atualizar SQL';
  FBtnRegenSQL.SetBounds(405, 7, 105, 26);
  FBtnRegenSQL.OnClick := @BtnRegenSQLClick;

  FBtnSaveSQL := TButton.Create(FPnlStep3Top);
  FBtnSaveSQL.Parent := FPnlStep3Top;
  FBtnSaveSQL.Caption := 'Salvar SQL...';
  FBtnSaveSQL.SetBounds(516, 7, 105, 26);
  FBtnSaveSQL.OnClick := @BtnSaveSQLClick;

  FBtnSendDER := TButton.Create(FPnlStep3Top);
  FBtnSendDER.Parent := FPnlStep3Top;
  FBtnSendDER.Caption := 'Enviar para DER';
  FBtnSendDER.SetBounds(627, 7, 120, 26);
  FBtnSendDER.OnClick := @BtnSendDERClick;

  FBtnExecuteNow := TButton.Create(FPnlStep3Top);
  FBtnExecuteNow.Parent := FPnlStep3Top;
  FBtnExecuteNow.Caption := 'Executar no Banco Agora';
  FBtnExecuteNow.SetBounds(753, 7, 195, 26);
  FBtnExecuteNow.OnClick := @BtnExecuteNowClick;

  FLblExecStatus := TLabel.Create(FPnlStep3Top);
  FLblExecStatus.Parent := FPnlStep3Top;
  FLblExecStatus.Caption := 'Revise os comandos gerados e clique em "Executar no Banco Agora" ou "Enviar para DER".';
  FLblExecStatus.Font.Color := RGBToColor(71, 85, 105);
  FLblExecStatus.SetBounds(12, 44, 930, 18);

  FSQLSyn := TSynSQLSyn.Create(Self);
  FSynSQL := TSynEdit.Create(FTS3);
  FSynSQL.Parent := FTS3;
  FSynSQL.Align := alClient;
  FSynSQL.Highlighter := FSQLSyn;
  FSynSQL.Font.Name := 'Consolas';
  FSynSQL.Font.Size := 10;

  FSaveDlg := TSaveDialog.Create(Self);
  FSaveDlg.Title := 'Salvar script SQL de importação';
  FSaveDlg.DefaultExt := 'sql';
  FSaveDlg.Filter := 'Arquivos SQL (*.sql)|*.sql|Todos os arquivos (*.*)|*.*';

  FPC.ActivePage := FTS1;
end;

procedure TfrmImportCSVWizard.UpdateStepUI;
begin
  case FPC.ActivePageIndex of
    0: begin
         FLblStepTitle.Caption := 'Passo 1 de 3 — Carregar arquivo CSV e configurar leitura';
         FLblStepDesc.Caption := 'Escolha o CSV, ajuste o delimitador/codificação e confira os dados na pré-visualização.';
         FBtnBack.Enabled := False;
         FBtnNext.Enabled := True;
         FBtnNext.Caption := 'Avançar >';
       end;
    1: begin
         FLblStepTitle.Caption := 'Passo 2 de 3 — Destino e mapeamento de estrutura';
         FLblStepDesc.Caption := 'Mapeie colunas do CSV para uma tabela existente ou crie uma tabela de trabalho/temporária.';
         FBtnBack.Enabled := True;
         FBtnNext.Enabled := True;
         FBtnNext.Caption := 'Gerar SQL >';
       end;
    2: begin
         FLblStepTitle.Caption := 'Passo 3 de 3 — Revisar INSERTs e importar dados';
         FLblStepDesc.Caption := 'Confira o script gerado, envie para o DER, salve em arquivo ou execute direto no banco.';
         FBtnBack.Enabled := True;
         FBtnNext.Enabled := False;
       end;
  end;
end;

function TfrmImportCSVWizard.CurrentDelimiter: Char;
begin
  case FCbDelim.ItemIndex of
    0: Result := ';';
    1: Result := ',';
    2: Result := #9;
    3: Result := '|';
  else
    if Length(FEdCustomDelim.Text) > 0 then
      Result := FEdCustomDelim.Text[1]
    else
      Result := ';';
  end;
end;

procedure TfrmImportCSVWizard.ParseCSVLine(const ALine: string; ADelim: Char; AOut: TStrings);
var
  I, N: Integer;
  InQuotes: Boolean;
  FieldVal: string;
  C: Char;
begin
  AOut.Clear;
  FieldVal := '';
  InQuotes := False;
  I := 1;
  N := Length(ALine);
  while I <= N do
  begin
    C := ALine[I];
    if InQuotes then
    begin
      if C = '"' then
      begin
        if (I < N) and (ALine[I + 1] = '"') then
        begin
          FieldVal := FieldVal + '"';
          Inc(I);
        end
        else
          InQuotes := False;
      end
      else
        FieldVal := FieldVal + C;
    end
    else
    begin
      if C = '"' then
        InQuotes := True
      else if C = ADelim then
      begin
        AOut.Add(FieldVal);
        FieldVal := '';
      end
      else
        FieldVal := FieldVal + C;
    end;
    Inc(I);
  end;
  AOut.Add(FieldVal);
end;

procedure TfrmImportCSVWizard.LoadCSVFile;
var
  RawLines, Parsed: TStringList;
  I, J, MaxCols, PreviewRows: Integer;
  Delim: Char;
  LineText: string;
  RowList: TStringList;
begin
  if (Trim(FEdFile.Text) = '') or (not FileExists(FEdFile.Text)) then
  begin
    ShowMessage('Selecione um arquivo CSV válido.');
    Exit;
  end;

  ClearParsedData;
  Delim := CurrentDelimiter;
  RawLines := TStringList.Create;
  Parsed := TStringList.Create;
  try
    RawLines.LoadFromFile(FEdFile.Text);
    MaxCols := 0;

    for I := 0 to RawLines.Count - 1 do
    begin
      LineText := RawLines[I];
      if Trim(LineText) = '' then Continue;

      // Remove BOM UTF-8 na primeira linha se houver
      if (I = 0) and (Copy(LineText, 1, 3) = #$EF#$BB#$BF) then
        Delete(LineText, 1, 3);

      if FCbEncoding.ItemIndex = 1 then
        LineText := CP1252ToUTF8(LineText);

      ParseCSVLine(LineText, Delim, Parsed);
      if Parsed.Count > MaxCols then
        MaxCols := Parsed.Count;

      if (FHeaders.Count = 0) and FChkHeader.Checked then
      begin
        for J := 0 to Parsed.Count - 1 do
          if Trim(Parsed[J]) <> '' then
            FHeaders.Add(Trim(Parsed[J]))
          else
            FHeaders.Add('col_' + IntToStr(J + 1));
      end
      else
      begin
        RowList := TStringList.Create;
        RowList.Assign(Parsed);
        FRows.Add(RowList);
      end;
    end;

    if not FChkHeader.Checked then
    begin
      for J := 0 to MaxCols - 1 do
        FHeaders.Add('col_' + IntToStr(J + 1));
    end;

    // Preenche grid de preview (ate 100 linhas para manter interface rapida)
    if MaxCols < 1 then MaxCols := 1;
    PreviewRows := FRows.Count;
    if PreviewRows > 100 then PreviewRows := 100;

    FGridPreview.ColCount := MaxCols;
    FGridPreview.RowCount := PreviewRows + 1;
    for J := 0 to MaxCols - 1 do
    begin
      if J < FHeaders.Count then
        FGridPreview.Cells[J, 0] := FHeaders[J]
      else
        FGridPreview.Cells[J, 0] := 'col_' + IntToStr(J + 1);
      FGridPreview.ColWidths[J] := 130;
    end;

    for I := 0 to PreviewRows - 1 do
    begin
      RowList := TStringList(FRows[I]);
      for J := 0 to MaxCols - 1 do
      begin
        if J < RowList.Count then
          FGridPreview.Cells[J, I + 1] := RowList[J]
        else
          FGridPreview.Cells[J, I + 1] := '';
      end;
    end;

    FLblPreviewInfo.Caption := Format('Carregado: %d coluna(s) | %d linha(s) de dados.', [FHeaders.Count, FRows.Count]);
    PopulateMappingGrid;
  finally
    Parsed.Free;
    RawLines.Free;
  end;
end;

function TfrmImportCSVWizard.SanitizeIdent(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if C in ['A'..'Z', 'a'..'z', '0'..'9', '_'] then
      Result := Result + LowerCase(C)
    else if (C = ' ') or (C = '-') then
      Result := Result + '_';
  end;
  if Result = '' then
    Result := 'coluna';
  if Result[1] in ['0'..'9'] then
    Result := 'c_' + Result;
end;

function TfrmImportCSVWizard.DetectColumnType(AColIdx: Integer): string;
var
  I, CheckCount: Integer;
  RowList: TStringList;
  V: string;
  AllInt, AllNum, AllDate: Boolean;
  IntVal: Int64;
  DblVal: Double;
  FS: TFormatSettings;
begin
  AllInt := True;
  AllNum := True;
  AllDate := True;
  CheckCount := 0;
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  for I := 0 to FRows.Count - 1 do
  begin
    if I >= 100 then Break;
    RowList := TStringList(FRows[I]);
    if AColIdx >= RowList.Count then Continue;
    V := Trim(RowList[AColIdx]);
    if V = '' then Continue;
    Inc(CheckCount);

    if not TryStrToInt64(V, IntVal) then
      AllInt := False;
    if not TryStrToFloat(StringReplace(V, ',', '.', [rfReplaceAll]), DblVal, FS) then
      AllNum := False;
    if not ((Length(V) = 10) and (V[3] = '/') and (V[6] = '/')) and
       not ((Length(V) = 10) and (V[5] = '-') and (V[8] = '-')) then
      AllDate := False;
  end;

  if CheckCount = 0 then
    Result := 'VARCHAR(255)'
  else if AllInt then
    Result := 'INTEGER'
  else if AllNum then
    Result := 'NUMERIC(15,2)'
  else if AllDate then
    Result := 'DATE'
  else
    Result := 'VARCHAR(255)';
end;

function TfrmImportCSVWizard.DetectColumnFormat(AColIdx: Integer): string;
var
  T: string;
  I: Integer;
  RowList: TStringList;
  V: string;
begin
  T := DetectColumnType(AColIdx);
  if T = 'INTEGER' then
    Exit(FMT_INT);
  if T = 'NUMERIC(15,2)' then
    Exit(FMT_NUMBER);
  if T = 'DATE' then
  begin
    for I := 0 to FRows.Count - 1 do
    begin
      if I >= 50 then Break;
      RowList := TStringList(FRows[I]);
      if AColIdx < RowList.Count then
      begin
        V := Trim(RowList[AColIdx]);
        if (Length(V) = 10) and (V[3] = '/') and (V[6] = '/') then
          Exit(FMT_DATE_BR);
      end;
    end;
  end;
  Result := FMT_TEXT;
end;

procedure TfrmImportCSVWizard.LoadDestTableColumns(const ATableName: string);
var
  Q: TZQuery;
  I: Integer;
  SQLText: string;
begin
  FDestCols.Clear;
  if (FConnection = nil) or (not FConnection.Connected) or (Trim(ATableName) = '') then Exit;

  Q := TZQuery.Create(nil);
  try
    Q.Connection := FConnection;
    try
      // Consulta rapida sem linhas apenas para obter nomes reais das colunas
      if FEngineIndex = 4 then
        SQLText := 'SELECT * FROM ' + ATableName + ' WHERE 1=0'
      else
        SQLText := 'SELECT * FROM ' + ATableName + ' WHERE 1=0';
      Q.SQL.Text := SQLText;
      Q.Open;
      for I := 0 to Q.Fields.Count - 1 do
        FDestCols.Add(Q.Fields[I].FieldName);
    except
      // Se falhar (ex: tabela com schema especifico), mantem lista vazia para edicao manual
    end;
  finally
    Q.Free;
  end;
end;

procedure TfrmImportCSVWizard.PopulateMappingGrid;
var
  I, J: Integer;
  Sample: string;
  RowList: TStringList;
begin
  if FHeaders.Count = 0 then
  begin
    FGridMap.RowCount := 1;
    Exit;
  end;

  FGridMap.RowCount := FHeaders.Count + 1;
  for I := 0 to FHeaders.Count - 1 do
  begin
    Sample := '';
    for J := 0 to FRows.Count - 1 do
    begin
      if J >= 20 then Break;
      RowList := TStringList(FRows[J]);
      if (I < RowList.Count) and (Trim(RowList[I]) <> '') then
      begin
        Sample := Trim(RowList[I]);
        Break;
      end;
    end;

    FGridMap.Cells[COL_INCLUDE, I + 1] := '[x]';
    FGridMap.Cells[COL_CSV, I + 1]     := FHeaders[I];
    FGridMap.Cells[COL_SAMPLE, I + 1]  := Sample;
    FGridMap.Cells[COL_DEST, I + 1]    := SanitizeIdent(FHeaders[I]);
    FGridMap.Cells[COL_TYPE, I + 1]    := DetectColumnType(I);
    FGridMap.Cells[COL_FORMAT, I + 1]  := DetectColumnFormat(I);
  end;

  if FRgDestMode.ItemIndex = 0 then
  begin
    LoadDestTableColumns(FCbDestTable.Text);
    AutoMapColumns;
  end;
end;

procedure TfrmImportCSVWizard.AutoMapColumns;
var
  I, J: Integer;
  CsvCol, NormCsv, NormDest: string;
begin
  if FRgDestMode.ItemIndex = 1 then
  begin
    for I := 1 to FGridMap.RowCount - 1 do
      FGridMap.Cells[COL_DEST, I] := SanitizeIdent(FGridMap.Cells[COL_CSV, I]);
    Exit;
  end;

  if FDestCols.Count = 0 then Exit;

  for I := 1 to FGridMap.RowCount - 1 do
  begin
    CsvCol := FGridMap.Cells[COL_CSV, I];
    NormCsv := SanitizeIdent(CsvCol);
    for J := 0 to FDestCols.Count - 1 do
    begin
      NormDest := SanitizeIdent(FDestCols[J]);
      if SameText(CsvCol, FDestCols[J]) or SameText(NormCsv, NormDest) then
      begin
        FGridMap.Cells[COL_DEST, I] := FDestCols[J];
        Break;
      end;
    end;
  end;
end;

function TfrmImportCSVWizard.QuoteIdent(const AName: string): string;
begin
  Result := Trim(AName);
end;

function TfrmImportCSVWizard.FormatSQLValue(const ARaw, AFmt: string): string;
var
  V, D, M, Y: string;
  IntVal: Int64;
  DblVal: Double;
  FS: TFormatSettings;
begin
  V := Trim(ARaw);
  if V = '' then
  begin
    if (AFmt = FMT_INT) or (AFmt = FMT_NUMBER) or (AFmt = FMT_DATE_BR) or (AFmt = FMT_NULL_IF) then
      Exit('NULL')
    else
      Exit('''''');
  end;

  if AFmt = FMT_INT then
  begin
    if TryStrToInt64(V, IntVal) then
      Result := IntToStr(IntVal)
    else
      Result := 'NULL';
  end
  else if AFmt = FMT_NUMBER then
  begin
    V := StringReplace(V, '.', '', [rfReplaceAll]);
    V := StringReplace(V, ',', '.', [rfReplaceAll]);
    FS := DefaultFormatSettings;
    FS.DecimalSeparator := '.';
    if TryStrToFloat(V, DblVal, FS) then
      Result := FloatToStr(DblVal, FS)
    else
      Result := 'NULL';
  end
  else if AFmt = FMT_DATE_BR then
  begin
    // DD/MM/YYYY -> 'YYYY-MM-DD'
    if (Length(V) >= 10) and (V[3] = '/') and (V[6] = '/') then
    begin
      D := Copy(V, 1, 2);
      M := Copy(V, 4, 2);
      Y := Copy(V, 7, 4);
      Result := QuotedStr(Y + '-' + M + '-' + D);
    end
    else
      Result := QuotedStr(V);
  end
  else
    Result := QuotedStr(V);
end;

function TfrmImportCSVWizard.BuildCreateTableSQL(const ATableName: string; AIsTemp: Boolean): string;
var
  SL: TStringList;
  I: Integer;
  ColDef, TblName: string;
  FirstCol: Boolean;
begin
  Result := '';
  TblName := Trim(ATableName);
  if TblName = '' then Exit;

  SL := TStringList.Create;
  try
    if AIsTemp then
    begin
      case FEngineIndex of
        3: begin
             if TblName[1] <> '#' then TblName := '#' + TblName;
             SL.Add('CREATE TABLE ' + TblName + ' (');
           end;
        4: SL.Add('CREATE GLOBAL TEMPORARY TABLE ' + TblName + ' (');
      else
        SL.Add('CREATE TEMPORARY TABLE ' + TblName + ' (');
      end;
    end
    else
      SL.Add('CREATE TABLE ' + TblName + ' (');

    FirstCol := True;
    for I := 1 to FGridMap.RowCount - 1 do
    begin
      if FGridMap.Cells[COL_INCLUDE, I] <> '[x]' then Continue;
      ColDef := '  ' + QuoteIdent(FGridMap.Cells[COL_DEST, I]) + ' ' +
        Trim(FGridMap.Cells[COL_TYPE, I]);
      if not FirstCol then
        SL[SL.Count - 1] := SL[SL.Count - 1] + ',';
      SL.Add(ColDef);
      FirstCol := False;
    end;

    if AIsTemp and (FEngineIndex = 4) then
      SL.Add(') ON COMMIT PRESERVE ROWS;')
    else
      SL.Add(');');

    Result := SL.Text;
  finally
    SL.Free;
  end;
end;

function TfrmImportCSVWizard.BuildFullSQL(AMaxInsertPreview: Integer): string;
var
  SL: TStringList;
  TblName, ColList, ValList, RawVal: string;
  I, R, LimitRows: Integer;
  FirstCol, IsWorkMode, IsTemp: Boolean;
  RowList: TStringList;
begin
  Result := '';
  IsWorkMode := FRgDestMode.ItemIndex = 1;
  IsTemp := IsWorkMode and FChkTempTable.Checked;

  if IsWorkMode then
  begin
    TblName := Trim(FEdWorkTable.Text);
    if IsTemp and (FEngineIndex = 3) and (TblName <> '') and (TblName[1] <> '#') then
      TblName := '#' + TblName;
  end
  else
    TblName := Trim(FCbDestTable.Text);

  if TblName = '' then
    TblName := 'tabela_destino';

  ColList := '';
  FirstCol := True;
  for I := 1 to FGridMap.RowCount - 1 do
  begin
    if FGridMap.Cells[COL_INCLUDE, I] <> '[x]' then Continue;
    if not FirstCol then ColList := ColList + ', ';
    ColList := ColList + QuoteIdent(FGridMap.Cells[COL_DEST, I]);
    FirstCol := False;
  end;

  if ColList = '' then
  begin
    Result := '-- Nenhuma coluna selecionada para importação.';
    Exit;
  end;

  SL := TStringList.Create;
  try
    if FChkUseTransaction.Checked then
    begin
      if FEngineIndex = 3 then
        SL.Add('BEGIN TRANSACTION;')
      else
        SL.Add('BEGIN;');
      SL.Add('');
    end;

    if IsWorkMode and FChkIncludeCreate.Checked then
    begin
      SL.Add(BuildCreateTableSQL(TblName, IsTemp));
      SL.Add('');
    end;

    LimitRows := FRows.Count;
    if (AMaxInsertPreview > 0) and (LimitRows > AMaxInsertPreview) then
      LimitRows := AMaxInsertPreview;

    for R := 0 to LimitRows - 1 do
    begin
      RowList := TStringList(FRows[R]);
      ValList := '';
      FirstCol := True;
      for I := 1 to FGridMap.RowCount - 1 do
      begin
        if FGridMap.Cells[COL_INCLUDE, I] <> '[x]' then Continue;
        if (I - 1) < RowList.Count then
          RawVal := RowList[I - 1]
        else
          RawVal := '';
        if not FirstCol then ValList := ValList + ', ';
        ValList := ValList + FormatSQLValue(RawVal, FGridMap.Cells[COL_FORMAT, I]);
        FirstCol := False;
      end;
      SL.Add('INSERT INTO ' + TblName + ' (' + ColList + ') VALUES (' + ValList + ');');
    end;

    if (AMaxInsertPreview > 0) and (FRows.Count > AMaxInsertPreview) then
      SL.Add(Format('-- ... (%d linhas adicionais serão incluídas ao salvar ou executar)',
        [FRows.Count - AMaxInsertPreview]));

    if FChkUseTransaction.Checked then
    begin
      SL.Add('');
      SL.Add('COMMIT;');
    end;

    Result := SL.Text;
  finally
    SL.Free;
  end;
end;

procedure TfrmImportCSVWizard.BtnBrowseClick(Sender: TObject);
begin
  if FOpenDlg.Execute then
  begin
    FEdFile.Text := FOpenDlg.FileName;
    LoadCSVFile;
  end;
end;

procedure TfrmImportCSVWizard.BtnReloadClick(Sender: TObject);
begin
  LoadCSVFile;
end;

procedure TfrmImportCSVWizard.CbDelimChange(Sender: TObject);
begin
  FEdCustomDelim.Visible := (FCbDelim.ItemIndex = 4);
end;

procedure TfrmImportCSVWizard.BtnBackClick(Sender: TObject);
begin
  if FPC.ActivePageIndex > 0 then
  begin
    FPC.ActivePageIndex := FPC.ActivePageIndex - 1;
    UpdateStepUI;
  end;
end;

procedure TfrmImportCSVWizard.BtnNextClick(Sender: TObject);
begin
  if FPC.ActivePageIndex = 0 then
  begin
    if FHeaders.Count = 0 then
    begin
      ShowMessage('Carregue um arquivo CSV antes de avançar.');
      Exit;
    end;
    FPC.ActivePageIndex := 1;
    UpdateStepUI;
  end
  else if FPC.ActivePageIndex = 1 then
  begin
    if (FRgDestMode.ItemIndex = 0) and (Trim(FCbDestTable.Text) = '') then
    begin
      ShowMessage('Selecione ou informe a tabela de destino.');
      Exit;
    end;
    if (FRgDestMode.ItemIndex = 1) and (Trim(FEdWorkTable.Text) = '') then
    begin
      ShowMessage('Informe o nome da tabela de trabalho / temporária.');
      Exit;
    end;
    FChkIncludeCreate.Visible := (FRgDestMode.ItemIndex = 1);
    FPC.ActivePageIndex := 2;
    FSynSQL.Lines.Text := BuildFullSQL(500);
    UpdateStepUI;
  end;
end;

procedure TfrmImportCSVWizard.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmImportCSVWizard.RgDestModeClick(Sender: TObject);
var
  IsWork: Boolean;
begin
  IsWork := (FRgDestMode.ItemIndex = 1);
  FCbDestTable.Visible := not IsWork;
  FEdWorkTable.Visible := IsWork;
  FChkTempTable.Visible := IsWork;
  if IsWork then
    FLblDestTable.Caption := 'Tabela de trabalho:'
  else
  begin
    FLblDestTable.Caption := 'Tabela destino:';
    LoadDestTableColumns(FCbDestTable.Text);
  end;
  AutoMapColumns;
end;

procedure TfrmImportCSVWizard.CbDestTableChange(Sender: TObject);
begin
  LoadDestTableColumns(FCbDestTable.Text);
  AutoMapColumns;
end;

procedure TfrmImportCSVWizard.GridMapMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow: Integer;
begin
  FGridMap.MouseToCell(X, Y, ACol, ARow);
  if (ARow > 0) and (ACol = COL_INCLUDE) then
  begin
    if FGridMap.Cells[COL_INCLUDE, ARow] = '[x]' then
      FGridMap.Cells[COL_INCLUDE, ARow] := '[ ]'
    else
      FGridMap.Cells[COL_INCLUDE, ARow] := '[x]';
  end;
end;

procedure TfrmImportCSVWizard.GridMapSelectEditor(Sender: TObject; aCol, aRow: Integer;
  var Editor: TWinControl);
var
  CB: TPickListCellEditor;
begin
  if aRow <= 0 then Exit;
  if (aCol = COL_DEST) and (FRgDestMode.ItemIndex = 0) and (FDestCols.Count > 0) then
  begin
    Editor := FGridMap.EditorByStyle(cbsPickList);
    if Editor is TPickListCellEditor then
    begin
      CB := TPickListCellEditor(Editor);
      CB.Items.Assign(FDestCols);
    end;
  end
  else if aCol = COL_TYPE then
  begin
    Editor := FGridMap.EditorByStyle(cbsPickList);
    if Editor is TPickListCellEditor then
    begin
      CB := TPickListCellEditor(Editor);
      CB.Items.Clear;
      CB.Items.Add('VARCHAR(255)');
      CB.Items.Add('TEXT');
      CB.Items.Add('INTEGER');
      CB.Items.Add('NUMERIC(15,2)');
      CB.Items.Add('DATE');
      CB.Items.Add('TIMESTAMP');
    end;
  end
  else if aCol = COL_FORMAT then
  begin
    Editor := FGridMap.EditorByStyle(cbsPickList);
    if Editor is TPickListCellEditor then
    begin
      CB := TPickListCellEditor(Editor);
      CB.Items.Clear;
      CB.Items.Add(FMT_TEXT);
      CB.Items.Add(FMT_NULL_IF);
      CB.Items.Add(FMT_NUMBER);
      CB.Items.Add(FMT_INT);
      CB.Items.Add(FMT_DATE_BR);
    end;
  end;
end;

procedure TfrmImportCSVWizard.BtnAutoMapClick(Sender: TObject);
begin
  if FRgDestMode.ItemIndex = 0 then
    LoadDestTableColumns(FCbDestTable.Text);
  AutoMapColumns;
end;

procedure TfrmImportCSVWizard.BtnToggleAllClick(Sender: TObject);
var
  I: Integer;
  Mark: string;
begin
  FAllSelected := not FAllSelected;
  if FAllSelected then Mark := '[x]' else Mark := '[ ]';
  for I := 1 to FGridMap.RowCount - 1 do
    FGridMap.Cells[COL_INCLUDE, I] := Mark;
end;

procedure TfrmImportCSVWizard.BtnRegenSQLClick(Sender: TObject);
begin
  FSynSQL.Lines.Text := BuildFullSQL(500);
end;

procedure TfrmImportCSVWizard.BtnSaveSQLClick(Sender: TObject);
var
  SL: TStringList;
begin
  if FSaveDlg.Execute then
  begin
    SL := TStringList.Create;
    try
      SL.Text := BuildFullSQL(0);
      SL.SaveToFile(FSaveDlg.FileName, TEncoding.UTF8);
      FLblExecStatus.Caption := 'Script SQL salvo em: ' + FSaveDlg.FileName;
    finally
      SL.Free;
    end;
  end;
end;

procedure TfrmImportCSVWizard.BtnSendDERClick(Sender: TObject);
var
  FullSQL: string;
begin
  FullSQL := BuildFullSQL(0);
  if Assigned(FOnSendToDER) then
  begin
    FOnSendToDER(FEngineIndex, FullSQL);
    Close;
  end;
end;

procedure TfrmImportCSVWizard.BtnExecuteNowClick(Sender: TObject);
var
  Q: TZQuery;
  TblName, ColList, ValList, RawVal, CreateSQL: string;
  I, R, OkCount, ErrCount: Integer;
  FirstCol, IsWorkMode, IsTemp, InTrans: Boolean;
  RowList: TStringList;
  LastErr: string;
begin
  if (FConnection = nil) or (not FConnection.Connected) then
  begin
    ShowMessage('Conecte ao banco ' + FEngineName + ' antes de executar a importação.');
    Exit;
  end;

  IsWorkMode := FRgDestMode.ItemIndex = 1;
  IsTemp := IsWorkMode and FChkTempTable.Checked;
  if IsWorkMode then
  begin
    TblName := Trim(FEdWorkTable.Text);
    if IsTemp and (FEngineIndex = 3) and (TblName <> '') and (TblName[1] <> '#') then
      TblName := '#' + TblName;
  end
  else
    TblName := Trim(FCbDestTable.Text);

  ColList := '';
  FirstCol := True;
  for I := 1 to FGridMap.RowCount - 1 do
  begin
    if FGridMap.Cells[COL_INCLUDE, I] <> '[x]' then Continue;
    if not FirstCol then ColList := ColList + ', ';
    ColList := ColList + QuoteIdent(FGridMap.Cells[COL_DEST, I]);
    FirstCol := False;
  end;

  if (TblName = '') or (ColList = '') then
  begin
    ShowMessage('Informe a tabela e selecione ao menos uma coluna.');
    Exit;
  end;

  OkCount := 0;
  ErrCount := 0;
  LastErr := '';
  InTrans := False;

  Q := TZQuery.Create(nil);
  try
    Q.Connection := FConnection;
    try
      if FChkUseTransaction.Checked then
      begin
        FConnection.StartTransaction;
        InTrans := True;
      end;

      if IsWorkMode and FChkIncludeCreate.Checked then
      begin
        CreateSQL := BuildCreateTableSQL(TblName, IsTemp);
        Q.SQL.Text := CreateSQL;
        Q.ExecSQL;
      end;

      for R := 0 to FRows.Count - 1 do
      begin
        RowList := TStringList(FRows[R]);
        ValList := '';
        FirstCol := True;
        for I := 1 to FGridMap.RowCount - 1 do
        begin
          if FGridMap.Cells[COL_INCLUDE, I] <> '[x]' then Continue;
          if (I - 1) < RowList.Count then
            RawVal := RowList[I - 1]
          else
            RawVal := '';
          if not FirstCol then ValList := ValList + ', ';
          ValList := ValList + FormatSQLValue(RawVal, FGridMap.Cells[COL_FORMAT, I]);
          FirstCol := False;
        end;

        try
          Q.SQL.Text := 'INSERT INTO ' + TblName + ' (' + ColList + ') VALUES (' + ValList + ');';
          Q.ExecSQL;
          Inc(OkCount);
        except
          on E: Exception do
          begin
            Inc(ErrCount);
            LastErr := E.Message;
          end;
        end;
      end;

      if InTrans then
      begin
        if ErrCount = 0 then
          FConnection.Commit
        else
          FConnection.Rollback;
      end;
    except
      on E: Exception do
      begin
        if InTrans then
          FConnection.Rollback;
        ShowMessage('Erro na importação: ' + E.Message);
        FLblExecStatus.Caption := 'Erro: ' + E.Message;
        Exit;
      end;
    end;
  finally
    Q.Free;
  end;

  if ErrCount = 0 then
    FLblExecStatus.Caption := Format('Importação concluída: %d registro(s) inserido(s) em %s.', [OkCount, TblName])
  else
    FLblExecStatus.Caption := Format('Concluído com avisos: %d inserido(s), %d erro(s). Último erro: %s', [OkCount, ErrCount, LastErr]);

  if IsWorkMode and (not IsTemp) and Assigned(FOnRefreshTables) then
    FOnRefreshTables(FEngineIndex);

  ShowMessage(FLblExecStatus.Caption);
end;

end.
