unit confpython;

{$mode ObjFPC}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, EditBtn,
  setmain, mnote_python_service, pythonconnector;

type

  { TfrmconfPython }

  TfrmconfPython = class(TForm)
    btAutoDetect: TButton;
    btSave: TButton;
    btCancel: TButton;
    cbDetectedPython: TComboBox;
    Label1: TLabel;
    Label6: TLabel;
    edDLLPATH: TFileNameEdit;
    chkUsePythonConnector: TCheckBox;
    cbPythonExecutionMode: TComboBox;
    btTestarPython: TButton;
    procedure btAutoDetectClick(Sender: TObject);
    procedure btCancelClick(Sender: TObject);
    procedure btSaveClick(Sender: TObject);
    procedure cbDetectedPythonChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btTestarPythonClick(Sender: TObject);
  private
    FDetectedList: TStringList;
    procedure PopulateDetectedPythons(AUpdatePathIfEmpty: Boolean);
    procedure PythonExecutionModeChange(Sender: TObject);
    function ValidateControls(out AError: string): Boolean;
  public

  end;

var
  frmconfPython: TfrmconfPython;

implementation

uses mnote_i18n;

{$R *.lfm}

{ TfrmconfPython }

function TfrmconfPython.ValidateControls(out AError: string): Boolean;
begin
  AError := '';
  if (cbPythonExecutionMode.ItemIndex < 0) or
     (cbPythonExecutionMode.ItemIndex > 1) then
  begin
    AError := MNoteUI('Selecione o modo de execução do Python.');
    Exit(False);
  end;

  if chkUsePythonConnector.Checked and (Trim(edDLLPATH.Text) = '') then
  begin
    PopulateDetectedPythons(True);
    if Trim(edDLLPATH.Text) = '' then
    begin
      if ResolveBundledPythonPath(cbPythonExecutionMode.ItemIndex) <> '' then
        edDLLPATH.Text := ResolveBundledPythonPath(cbPythonExecutionMode.ItemIndex)
      else
      begin
        AError := MNoteUI('Informe a DLL do Python ou o executável python/python3.');
        Exit(False);
      end;
    end;
  end;

  Result := True;
end;

procedure TfrmconfPython.PopulateDetectedPythons(AUpdatePathIfEmpty: Boolean);
var
  I: Integer;
begin
  if FDetectedList = nil then
    FDetectedList := TStringList.Create;

  cbDetectedPython.Items.Clear;
  DetectSystemPythons(cbPythonExecutionMode.ItemIndex, FDetectedList);
  for I := 0 to FDetectedList.Count - 1 do
    cbDetectedPython.Items.Add(FDetectedList.Names[I]);

  if cbDetectedPython.Items.Count > 0 then
  begin
    cbDetectedPython.ItemIndex := 0;
    if AUpdatePathIfEmpty or (Trim(edDLLPATH.Text) = '') then
      edDLLPATH.Text := FDetectedList.ValueFromIndex[0];
  end;
end;

procedure TfrmconfPython.btAutoDetectClick(Sender: TObject);
begin
  PopulateDetectedPythons(True);
  if FDetectedList.Count > 0 then
    ShowMessage(Format(MNoteUI('Python detectado (%d opção(ões)):'), [FDetectedList.Count]) +
      LineEnding + cbDetectedPython.Text)
  else
    ShowMessage(MNoteUI('Nenhuma instalação Python foi encontrada automaticamente no sistema.'));
end;

procedure TfrmconfPython.cbDetectedPythonChange(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := cbDetectedPython.ItemIndex;
  if (FDetectedList <> nil) and (Idx >= 0) and (Idx < FDetectedList.Count) then
    edDLLPATH.Text := FDetectedList.ValueFromIndex[Idx];
end;

procedure TfrmconfPython.btSaveClick(Sender: TObject);
var
  ErrorText: string;
begin
  if not ValidateControls(ErrorText) then
  begin
    MessageDlg('Python', ErrorText, mtWarning, [mbOK], 0);
    Exit;
  end;

  FSetMain.DLLPath := Trim(edDLLPATH.Text);
  FSetMain.UsePythonConnector := chkUsePythonConnector.Checked;
  FSetMain.PythonExecutionMode := cbPythonExecutionMode.ItemIndex;
  FSetMain.SalvaContexto(False);
  ModalResult := mrOK;
  Close;
end;

procedure TfrmconfPython.PythonExecutionModeChange(Sender: TObject);
var
  BundledPath: string;
begin
  if (Trim(edDLLPATH.Text) = '') or IsBundledPythonPath(edDLLPATH.Text) then
  begin
    BundledPath := ResolveBundledPythonPath(cbPythonExecutionMode.ItemIndex);
    if BundledPath <> '' then
      edDLLPATH.Text := BundledPath;
  end;
  PopulateDetectedPythons(Trim(edDLLPATH.Text) = '');
end;

procedure TfrmconfPython.FormCreate(Sender: TObject);
begin
  MNoteTranslateResourceText(Self);
  FDetectedList := TStringList.Create;

  if (FSetMain.PythonExecutionMode >= 0) and
     (FSetMain.PythonExecutionMode <= 1) then
    cbPythonExecutionMode.ItemIndex := FSetMain.PythonExecutionMode
  else
    cbPythonExecutionMode.ItemIndex := 1;
  edDLLPATH.Text := FSetMain.DLLPath;
  if Trim(edDLLPATH.Text) = '' then
    edDLLPATH.Text := ResolveBundledPythonPath(cbPythonExecutionMode.ItemIndex);
  chkUsePythonConnector.Checked := FSetMain.UsePythonConnector;
  cbPythonExecutionMode.OnChange := @PythonExecutionModeChange;

  PopulateDetectedPythons(Trim(edDLLPATH.Text) = '');
end;

procedure TfrmconfPython.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FDetectedList);
end;

procedure TfrmconfPython.btCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
  Close;
end;

procedure TfrmconfPython.btTestarPythonClick(Sender: TObject);
var
  Py: TMNotePythonService;
  Report: TStringList;
  Code, ErrorText: string;
begin
  if not ValidateControls(ErrorText) then
  begin
    MessageDlg('Python', ErrorText, mtWarning, [mbOK], 0);
    Exit;
  end;

  Py := TMNotePythonService.Create(Self);
  Report := TStringList.Create;
  try
    { O teste deve usar imediatamente o valor digitado na tela, mesmo antes
      de o usuário pressionar Salvar. }
    Py.ApplySettings(cbPythonExecutionMode.ItemIndex, Trim(edDLLPATH.Text));

    Code := 'import sys' + LineEnding +
      'print("Versao Python:", sys.version)' + LineEnding +
      'print("Executavel:", sys.executable)';
    if Py.ExecuteCode(Code) then
      ShowMessage(MNoteUI('Sucesso!') + LineEnding + Py.LastOutput)
    else
    begin
      Py.GetDiagnosticReport(Report);
      ShowMessage(MNoteUI('Erro: ') + Py.LastError + LineEnding + LineEnding + Report.Text);
    end;
  finally
    Report.Free;
    Py.Free;
  end;
end;

end.
