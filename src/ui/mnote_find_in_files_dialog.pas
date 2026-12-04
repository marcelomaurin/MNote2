unit mnote_find_in_files_dialog;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  ComCtrls, mnote_search_types, mnote_file_search_service,
  mnote_file_replace_service, mnote_language_registry, mnote_language_profile;

type
  TMNoteFindInFilesNavigateEvent = procedure(
    const AFileName: string; ALine, AColumn, ALength: Integer) of object;

  TMNoteCanReplaceFileEvent = function(const AFileName: string): Boolean of object;
  TMNoteFileReplacedEvent = procedure(const AFileName: string) of object;

  { TfrmFindInFiles }

  TfrmFindInFiles = class(TForm)
  private
    FCbFind: TComboBox;
    FCbReplace: TComboBox;
    FCbLanguage: TComboBox;
    FEdFilters: TEdit;
    FEdFolder: TEdit;
    FChkWholeWord: TCheckBox;
    FChkMatchCase: TCheckBox;
    FChkSubfolders: TCheckBox;
    FRbNormal: TRadioButton;
    FRbExtended: TRadioButton;
    FRbRegex: TRadioButton;
    FLblStatus: TLabel;
    FResultsList: TListView;

    FSearchService: TMNoteFileSearchService;
    FReplaceService: TMNoteFileReplaceService;
    FResults: TMNoteSearchResults;
    FActiveFileDir: string;
    FOnNavigate: TMNoteFindInFilesNavigateEvent;
    FOnCanReplaceFile: TMNoteCanReplaceFileEvent;
    FOnFileReplaced: TMNoteFileReplacedEvent;

    procedure PopulateLanguages;
    function BuildOptions: TMNoteSearchOptions;
    function EffectiveQuery(const ARaw: string): string;
    function DecodeExtendedEscapes(const S: string): string;
    procedure AddToHistory(ACombo: TComboBox; const AText: string);

    procedure LanguageChange(Sender: TObject);
    procedure BrowseFolderClick(Sender: TObject);
    procedure UseActiveDirClick(Sender: TObject);
    procedure FindAllClick(Sender: TObject);
    procedure ReplaceInFilesClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure ResultsDblClick(Sender: TObject);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure PrepareContext(const AInitialQuery, AFolder, AActiveFileDir: string);
    property OnNavigate: TMNoteFindInFilesNavigateEvent read FOnNavigate write FOnNavigate;
  end;

procedure ShowFindInFilesDialog(AOwner: TComponent;
  const AInitialQuery, AFolder, AActiveFileDir: string;
  AOnNavigate: TMNoteFindInFilesNavigateEvent;
  AOnCanReplaceFile: TMNoteCanReplaceFileEvent;
  AOnFileReplaced: TMNoteFileReplacedEvent);

function ConfirmFileReplacePreview(APreview: TMNoteFileReplacePreview;
  ACanReplaceFile: TMNoteCanReplaceFileEvent): Boolean;

implementation

uses
  CheckLst, mnote_visual_identity, mnote_i18n;

var
  GFindInFilesForm: TfrmFindInFiles = nil;

procedure ShowFindInFilesDialog(AOwner: TComponent;
  const AInitialQuery, AFolder, AActiveFileDir: string;
  AOnNavigate: TMNoteFindInFilesNavigateEvent;
  AOnCanReplaceFile: TMNoteCanReplaceFileEvent;
  AOnFileReplaced: TMNoteFileReplacedEvent);
begin
  if GFindInFilesForm = nil then
    GFindInFilesForm := TfrmFindInFiles.Create(AOwner);
  GFindInFilesForm.OnNavigate := AOnNavigate;
  GFindInFilesForm.FOnCanReplaceFile := AOnCanReplaceFile;
  GFindInFilesForm.FOnFileReplaced := AOnFileReplaced;
  GFindInFilesForm.PrepareContext(AInitialQuery, AFolder, AActiveFileDir);
  if GFindInFilesForm.WindowState = wsMinimized then
    GFindInFilesForm.WindowState := wsNormal;
  GFindInFilesForm.Show;
  GFindInFilesForm.BringToFront;
  GFindInFilesForm.SetFocus;
end;

function ConfirmFileReplacePreview(APreview: TMNoteFileReplacePreview;
  ACanReplaceFile: TMNoteCanReplaceFileEvent): Boolean;
var
  PreviewForm: TForm;
  FileList: TCheckListBox;
  ButtonPanel: TPanel;
  ApplyButton, CancelButton: TButton;
  I: Integer;
begin
  PreviewForm := TForm.CreateNew(nil);
  try
    PreviewForm.Caption := MNoteTr('replace_preview');
    PreviewForm.Position := poOwnerFormCenter;
    PreviewForm.Width := 760;
    PreviewForm.Height := 440;
    PreviewForm.BorderStyle := bsSizeable;

    FileList := TCheckListBox.Create(PreviewForm);
    FileList.Parent := PreviewForm;
    FileList.Align := alClient;
    for I := 0 to APreview.Count - 1 do
    begin
      FileList.Items.Add(Format('%s — %d ocorrência(s)',
        [APreview[I].FileName, APreview[I].MatchCount]));
      FileList.Checked[I] := True;
    end;

    ButtonPanel := TPanel.Create(PreviewForm);
    ButtonPanel.Parent := PreviewForm;
    ButtonPanel.Align := alBottom;
    ButtonPanel.Height := 46;
    ButtonPanel.BevelOuter := bvNone;

    ApplyButton := TButton.Create(PreviewForm);
    ApplyButton.Parent := ButtonPanel;
    ApplyButton.Caption := MNoteTr('apply_selected');
    ApplyButton.ModalResult := mrOK;
    ApplyButton.SetBounds(470, 8, 140, 30);
    ApplyButton.Anchors := [akTop, akRight];

    CancelButton := TButton.Create(PreviewForm);
    CancelButton.Parent := ButtonPanel;
    CancelButton.Caption := MNoteTr('cancel');
    CancelButton.ModalResult := mrCancel;
    CancelButton.SetBounds(618, 8, 100, 30);
    CancelButton.Anchors := [akTop, akRight];

    if PreviewForm.ShowModal <> mrOK then Exit(False);
    for I := 0 to APreview.Count - 1 do
      APreview[I].Enabled := FileList.Checked[I];
    Result := False;
    for I := 0 to APreview.Count - 1 do
      if APreview[I].Enabled then
      begin
        if Assigned(ACanReplaceFile) and not ACanReplaceFile(APreview[I].FileName) then
        begin
          ShowMessage(MNoteUI('Salve ou descarte as alterações na aba antes de substituir: ') +
            APreview[I].FileName);
          Exit(False);
        end;
        Result := True;
      end;
  finally
    PreviewForm.Free;
  end;

end;

{ TfrmFindInFiles }

constructor TfrmFindInFiles.Create(AOwner: TComponent);
var
  TopPanel, ModeBox: TPanel;
  GrpMode: TGroupBox;
  Lbl: TLabel;
  Btn: TButton;
begin
  inherited CreateNew(AOwner, 1);
  Caption := MNoteTr('find_files_title');
  Position := poScreenCenter;
  Width := 760;
  Height := 580;
  Constraints.MinWidth := 680;
  Constraints.MinHeight := 480;
  OnClose := @FormCloseHandler;

  FSearchService := TMNoteFileSearchService.Create;
  FReplaceService := TMNoteFileReplaceService.Create;
  FResults := TMNoteSearchResults.Create;

  TopPanel := TPanel.Create(Self);
  TopPanel.Parent := Self;
  TopPanel.Align := alTop;
  TopPanel.Height := 272;
  TopPanel.BevelOuter := bvNone;

  // Localizar
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPanel;
  Lbl.Caption := MNoteTr('find_label');
  Lbl.SetBounds(16, 16, 95, 16);

  FCbFind := TComboBox.Create(Self);
  FCbFind.Parent := TopPanel;
  FCbFind.SetBounds(118, 12, 430, 24);
  FCbFind.Anchors := [akLeft, akTop, akRight];

  // Substituir por
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPanel;
  Lbl.Caption := MNoteTr('replace_label');
  Lbl.SetBounds(16, 48, 95, 16);

  FCbReplace := TComboBox.Create(Self);
  FCbReplace.Parent := TopPanel;
  FCbReplace.SetBounds(118, 44, 430, 24);
  FCbReplace.Anchors := [akLeft, akTop, akRight];

  // Linguagem suportada
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPanel;
  Lbl.Caption := MNoteUI('Linguagem:');
  Lbl.SetBounds(16, 80, 95, 16);

  FCbLanguage := TComboBox.Create(Self);
  FCbLanguage.Parent := TopPanel;
  FCbLanguage.Style := csDropDownList;
  FCbLanguage.SetBounds(118, 76, 430, 24);
  FCbLanguage.Anchors := [akLeft, akTop, akRight];
  FCbLanguage.OnChange := @LanguageChange;

  // Filtros
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPanel;
  Lbl.Caption := MNoteUI('Filtros:');
  Lbl.SetBounds(16, 112, 95, 16);

  FEdFilters := TEdit.Create(Self);
  FEdFilters.Parent := TopPanel;
  FEdFilters.SetBounds(118, 108, 430, 24);
  FEdFilters.Anchors := [akLeft, akTop, akRight];
  FEdFilters.Text := '*.*';

  // Pasta
  Lbl := TLabel.Create(Self);
  Lbl.Parent := TopPanel;
  Lbl.Caption := MNoteTr('folder_label');
  Lbl.SetBounds(16, 144, 95, 16);

  FEdFolder := TEdit.Create(Self);
  FEdFolder.Parent := TopPanel;
  FEdFolder.SetBounds(118, 140, 356, 24);
  FEdFolder.Anchors := [akLeft, akTop, akRight];

  Btn := TButton.Create(Self);
  Btn.Parent := TopPanel;
  Btn.Caption := '...';
  Btn.SetBounds(480, 139, 32, 26);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @BrowseFolderClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPanel;
  Btn.Caption := '<<';
  Btn.Hint := 'Usar pasta do arquivo ativo';
  Btn.ShowHint := True;
  Btn.SetBounds(516, 139, 32, 26);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @UseActiveDirClick;

  // Botões à direita
  Btn := TButton.Create(Self);
  Btn.Parent := TopPanel;
  Btn.Caption := MNoteTr('find_all');
  Btn.Default := True;
  Btn.SetBounds(570, 11, 170, 28);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @FindAllClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPanel;
  Btn.Caption := MNoteTr('replace_files');
  Btn.SetBounds(570, 44, 170, 28);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @ReplaceInFilesClick;

  Btn := TButton.Create(Self);
  Btn.Parent := TopPanel;
  Btn.Caption := MNoteUI('Fechar');
  Btn.Cancel := True;
  Btn.SetBounds(570, 77, 170, 28);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @CloseClick;

  // Checkboxes
  FChkWholeWord := TCheckBox.Create(Self);
  FChkWholeWord.Parent := TopPanel;
  FChkWholeWord.Caption := MNoteUI('Coincidir palavra inteira');
  FChkWholeWord.SetBounds(16, 178, 220, 20);

  FChkMatchCase := TCheckBox.Create(Self);
  FChkMatchCase.Parent := TopPanel;
  FChkMatchCase.Caption := MNoteUI('Diferenciar maiúsculas/minúsculas');
  FChkMatchCase.SetBounds(16, 202, 250, 20);

  FChkSubfolders := TCheckBox.Create(Self);
  FChkSubfolders.Parent := TopPanel;
  FChkSubfolders.Caption := MNoteUI('Incluir subpastas');
  FChkSubfolders.Checked := True;
  FChkSubfolders.SetBounds(310, 178, 170, 20);

  // Modo de pesquisa
  GrpMode := TGroupBox.Create(Self);
  GrpMode.Parent := TopPanel;
  GrpMode.Caption := MNoteUI('Modo de pesquisa');
  GrpMode.SetBounds(500, 174, 240, 84);
  GrpMode.Anchors := [akTop, akRight];

  ModeBox := TPanel.Create(Self);
  ModeBox.Parent := GrpMode;
  ModeBox.Align := alClient;
  ModeBox.BevelOuter := bvNone;

  FRbNormal := TRadioButton.Create(Self);
  FRbNormal.Parent := ModeBox;
  FRbNormal.Caption := 'Normal';
  FRbNormal.Checked := True;
  FRbNormal.SetBounds(10, 4, 210, 20);

  FRbExtended := TRadioButton.Create(Self);
  FRbExtended.Parent := ModeBox;
  FRbExtended.Caption := MNoteUI('Estendida (\n, \r, \t)');
  FRbExtended.SetBounds(10, 24, 210, 20);

  FRbRegex := TRadioButton.Create(Self);
  FRbRegex.Parent := ModeBox;
  FRbRegex.Caption := MNoteUI('Expressão regular');
  FRbRegex.SetBounds(10, 44, 210, 20);

  FLblStatus := TLabel.Create(Self);
  FLblStatus.Parent := TopPanel;
  FLblStatus.Caption := MNoteUI('Informe o termo e clique em "Localizar todos".');
  FLblStatus.SetBounds(16, 240, 470, 18);

  // Resultados
  FResultsList := TListView.Create(Self);
  FResultsList.Parent := Self;
  FResultsList.Align := alClient;
  FResultsList.ViewStyle := vsReport;
  FResultsList.ReadOnly := True;
  FResultsList.RowSelect := True;
  FResultsList.OnDblClick := @ResultsDblClick;

  with FResultsList.Columns.Add do
  begin
    Caption := MNoteUI('Arquivo');
    Width := 280;
  end;
  with FResultsList.Columns.Add do
  begin
    Caption := MNoteUI('Linha');
    Width := 60;
  end;
  with FResultsList.Columns.Add do
  begin
    Caption := MNoteUI('Col');
    Width := 50;
  end;
  with FResultsList.Columns.Add do
  begin
    Caption := MNoteUI('Trecho');
    Width := 340;
  end;

  PopulateLanguages;
  MNoteApplyVisualIdentity(Self);
end;

destructor TfrmFindInFiles.Destroy;
begin
  FreeAndNil(FResults);
  FreeAndNil(FReplaceService);
  FreeAndNil(FSearchService);
  inherited Destroy;
end;

procedure TfrmFindInFiles.PopulateLanguages;
var
  I, J: Integer;
  Prof: TMNoteLanguageProfile;
  ExtStr: string;
begin
  FCbLanguage.Items.Clear;
  FCbLanguage.Items.Add(MNoteUI('Todas as linguagens (*.*)'));

  for I := 0 to MNoteLanguages.Count - 1 do
  begin
    Prof := MNoteLanguages.Profiles[I];
    ExtStr := '';
    for J := 0 to Prof.Extensions.Count - 1 do
    begin
      if ExtStr <> '' then
        ExtStr := ExtStr + ';';
      if Pos('*', Prof.Extensions[J]) > 0 then
        ExtStr := ExtStr + Prof.Extensions[J]
      else if Pos('.', Prof.Extensions[J]) = 1 then
        ExtStr := ExtStr + '*' + Prof.Extensions[J]
      else
        ExtStr := ExtStr + '*.' + Prof.Extensions[J];
    end;
    if ExtStr = '' then
      ExtStr := '*.*';
    FCbLanguage.Items.AddObject(Prof.Name + ' (' + ExtStr + ')', Prof);
  end;

  FCbLanguage.ItemIndex := 0;
end;

procedure TfrmFindInFiles.LanguageChange(Sender: TObject);
var
  Idx, J: Integer;
  Prof: TMNoteLanguageProfile;
  ExtStr: string;
begin
  Idx := FCbLanguage.ItemIndex;
  if Idx <= 0 then
  begin
    FEdFilters.Text := '*.*';
    Exit;
  end;

  Prof := TMNoteLanguageProfile(FCbLanguage.Items.Objects[Idx]);
  if Prof = nil then
    Exit;

  ExtStr := '';
  for J := 0 to Prof.Extensions.Count - 1 do
  begin
    if ExtStr <> '' then
      ExtStr := ExtStr + ';';
    if Pos('*', Prof.Extensions[J]) > 0 then
      ExtStr := ExtStr + Prof.Extensions[J]
    else if Pos('.', Prof.Extensions[J]) = 1 then
      ExtStr := ExtStr + '*' + Prof.Extensions[J]
    else
      ExtStr := ExtStr + '*.' + Prof.Extensions[J];
  end;
  if ExtStr <> '' then
    FEdFilters.Text := ExtStr;
end;

procedure TfrmFindInFiles.PrepareContext(const AInitialQuery, AFolder,
  AActiveFileDir: string);
begin
  FActiveFileDir := Trim(AActiveFileDir);
  if Trim(AInitialQuery) <> '' then
    FCbFind.Text := AInitialQuery;
  if (Trim(FEdFolder.Text) = '') or (not DirectoryExists(Trim(FEdFolder.Text))) then
  begin
    if (Trim(AFolder) <> '') and DirectoryExists(Trim(AFolder)) then
      FEdFolder.Text := AFolder
    else if (FActiveFileDir <> '') and DirectoryExists(FActiveFileDir) then
      FEdFolder.Text := FActiveFileDir
    else
      FEdFolder.Text := GetCurrentDir;
  end;
end;

procedure TfrmFindInFiles.BrowseFolderClick(Sender: TObject);
var
  Dir: string;
begin
  Dir := Trim(FEdFolder.Text);
  if SelectDirectory(MNoteUI('Selecione a pasta para pesquisar'), '', Dir) then
    FEdFolder.Text := Dir;
end;

procedure TfrmFindInFiles.UseActiveDirClick(Sender: TObject);
begin
  if (FActiveFileDir <> '') and DirectoryExists(FActiveFileDir) then
    FEdFolder.Text := FActiveFileDir;
end;

function TfrmFindInFiles.DecodeExtendedEscapes(const S: string): string;
begin
  Result := StringReplace(S, '\r\n', #13#10, [rfReplaceAll]);
  Result := StringReplace(Result, '\n', #10, [rfReplaceAll]);
  Result := StringReplace(Result, '\r', #13, [rfReplaceAll]);
  Result := StringReplace(Result, '\t', #9, [rfReplaceAll]);
end;

function TfrmFindInFiles.EffectiveQuery(const ARaw: string): string;
begin
  if FRbExtended.Checked then
    Result := DecodeExtendedEscapes(ARaw)
  else
    Result := ARaw;
end;

function TfrmFindInFiles.BuildOptions: TMNoteSearchOptions;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Scope := ssFolder;
  Result.MatchCase := FChkMatchCase.Checked;
  Result.WholeWord := FChkWholeWord.Checked;
  Result.RegularExpression := FRbRegex.Checked;
  Result.WrapAround := True;
  Result.IncludePatterns := Trim(FEdFilters.Text);
  if Result.IncludePatterns = '' then
    Result.IncludePatterns := '*.*';
  if not FChkSubfolders.Checked then
    Result.ExcludePatterns := '*/*'
  else
    Result.ExcludePatterns := '.git;.git/*;node_modules;node_modules/*;lib;lib/*;backup;backup/*';
end;

procedure TfrmFindInFiles.AddToHistory(ACombo: TComboBox; const AText: string);
var
  Idx: Integer;
begin
  if Trim(AText) = '' then
    Exit;
  Idx := ACombo.Items.IndexOf(AText);
  if Idx >= 0 then
    ACombo.Items.Delete(Idx);
  ACombo.Items.Insert(0, AText);
  ACombo.Text := AText;
end;

procedure TfrmFindInFiles.FindAllClick(Sender: TObject);
var
  QueryStr, FolderPath: string;
  Opts: TMNoteSearchOptions;
  I: Integer;
  Res: TMNoteSearchResult;
  Item: TListItem;
begin
  QueryStr := EffectiveQuery(FCbFind.Text);
  if QueryStr = '' then
  begin
    ShowMessage(MNoteUI('Informe o texto para localizar.'));
    Exit;
  end;

  FolderPath := Trim(FEdFolder.Text);
  if (FolderPath = '') or (not DirectoryExists(FolderPath)) then
  begin
    ShowMessage(MNoteUI('Pasta inválida: ') + FolderPath);
    Exit;
  end;

  AddToHistory(FCbFind, FCbFind.Text);
  FResults.Clear;
  FResultsList.Items.Clear;
  Opts := BuildOptions;

  FLblStatus.Caption := MNoteUI('Pesquisando...');

  if FSearchService.SearchFolder(FolderPath, QueryStr, Opts, FResults) then
  begin
    FResultsList.Items.BeginUpdate;
    try
      for I := 0 to FResults.Count - 1 do
      begin
        Res := FResults[I];
        Item := FResultsList.Items.Add;
        Item.Caption := Res.FileName;
        Item.SubItems.Add(IntToStr(Res.Line));
        Item.SubItems.Add(IntToStr(Res.Column));
        Item.SubItems.Add(Trim(Res.Preview));
        Item.Data := Res;
      end;
    finally
      FResultsList.Items.EndUpdate;
    end;
    FLblStatus.Caption := Format(MNoteUI('%d ocorrência(s) encontrada(s) em %d arquivo(s) analisado(s).'),
      [FResults.Count, FSearchService.FilesScanned]);
  end
  else
    FLblStatus.Caption := MNoteUI('Erro na pesquisa: ') + FSearchService.LastError;
end;

procedure TfrmFindInFiles.ReplaceInFilesClick(Sender: TObject);
var
  QueryStr, ReplStr, FolderPath: string;
  Opts: TMNoteSearchOptions;
  Preview: TMNoteFileReplacePreview;
  ReplaceResults: TMNoteSearchResults;
  I, FilesChanged, ReplCount: Integer;
begin
  QueryStr := EffectiveQuery(FCbFind.Text);
  if QueryStr = '' then
  begin
    ShowMessage(MNoteUI('Informe o texto para localizar.'));
    Exit;
  end;

  FolderPath := Trim(FEdFolder.Text);
  if (FolderPath = '') or (not DirectoryExists(FolderPath)) then
  begin
    ShowMessage(MNoteUI('Pasta inválida: ') + FolderPath);
    Exit;
  end;

  ReplStr := EffectiveQuery(FCbReplace.Text);
  AddToHistory(FCbFind, FCbFind.Text);
  AddToHistory(FCbReplace, FCbReplace.Text);

  Opts := BuildOptions;
  ReplaceResults := TMNoteSearchResults.Create;
  Preview := TMNoteFileReplacePreview.Create;
  try
    if not FSearchService.SearchFolder(FolderPath, QueryStr, Opts, ReplaceResults) then
    begin
      ShowMessage(MNoteUI('Erro ao localizar arquivos: ') + FSearchService.LastError);
      Exit;
    end;
    if ReplaceResults.Count = 0 then
    begin
      ShowMessage(MNoteUI('Nenhuma ocorrência encontrada para substituir.'));
      Exit;
    end;
    if not FReplaceService.BuildPreview(QueryStr, ReplStr, Opts, ReplaceResults, Preview) then
    begin
      ShowMessage(MNoteUI('Falha ao preparar substituição: ') + FReplaceService.LastError);
      Exit;
    end;
    if not ConfirmFileReplacePreview(Preview, FOnCanReplaceFile) then Exit;
    if FReplaceService.ApplyPreview(Preview, FilesChanged, ReplCount) then
    begin
      if Assigned(FOnFileReplaced) then
        for I := 0 to Preview.Count - 1 do
          if Preview[I].Enabled then FOnFileReplaced(Preview[I].FileName);
      FLblStatus.Caption := Format(MNoteUI('Substituído: %d ocorrência(s) em %d arquivo(s).'),
        [ReplCount, FilesChanged]);
      FindAllClick(Sender);
    end
    else
      ShowMessage(MNoteUI('Falha ao aplicar substituição: ') + FReplaceService.LastError);
  finally
    Preview.Free;
    ReplaceResults.Free;
  end;
end;

procedure TfrmFindInFiles.ResultsDblClick(Sender: TObject);
var
  Res: TMNoteSearchResult;
begin
  if (FResultsList.Selected = nil) or (FResultsList.Selected.Data = nil) then
    Exit;
  Res := TMNoteSearchResult(FResultsList.Selected.Data);
  if Assigned(FOnNavigate) then
    FOnNavigate(Res.FileName, Res.Line, Res.Column, Res.Length);
end;

procedure TfrmFindInFiles.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmFindInFiles.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  if GFindInFilesForm = Self then
    GFindInFilesForm := nil;
end;

end.
