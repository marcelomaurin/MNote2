unit mnote_ai_questions_tree;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, StrUtils, Controls, ExtCtrls, StdCtrls, ComCtrls,
  Dialogs, Contnrs;

type
  TMNoteQuestionNodeKind = (qnkTopic, qnkQuestion);

  TMNoteQuestionNodeData = class
  public
    Kind: TMNoteQuestionNodeKind;
    Topic: string;
    QuestionText: string;
    Timestamp: string;
    ParentNode: TMNoteQuestionNodeData;
    Children: TObjectList;
    constructor Create;
    destructor Destroy; override;
  end;

  TMNoteQuestionActionEvent = procedure(Sender: TObject;
    const AQuestion: string) of object;

  { TMNoteQuestionsTreePanel }

  TMNoteQuestionsTreePanel = class(TComponent)
  private
    FRootPanel: TPanel;
    FFilterEdit: TEdit;
    FTree: TTreeView;
    FRelationLabel: TLabel;
    FTopics: TObjectList;
    FAllData: TObjectList;
    FLastQuestionNode: TMNoteQuestionNodeData;
    FOnUseQuestion: TMNoteQuestionActionEvent;
    FOnResendQuestion: TMNoteQuestionActionEvent;
    function FindOrCreateTopic(const ATopic: string): TMNoteQuestionNodeData;
    function SelectedData: TMNoteQuestionNodeData;
    function MatchesFilter(ANode: TMNoteQuestionNodeData;
      const AFilter: string): Boolean;
    procedure AddTreeChildren(AParentTreeNode: TTreeNode;
      AData: TMNoteQuestionNodeData; const AFilter: string;
      AToSelect: TMNoteQuestionNodeData; var AFoundSelect: TTreeNode);
    procedure UpdateRelationLabel;
    procedure FilterChange(Sender: TObject);
    procedure TreeSelectionChanged(Sender: TObject; Node: TTreeNode);
    procedure TreeDblClick(Sender: TObject);
    procedure NewTopicClick(Sender: TObject);
    procedure UseClick(Sender: TObject);
    procedure ResendClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Initialize(AParent: TWinControl);
    function InferTopic(const AQuestion, AActiveFile: string): string;
    function IsFollowUpQuestion(const AQuestion: string): Boolean;
    procedure AddQuestion(const AQuestion, AActiveFile: string);
    function GetSelectedDependencyContext: string;
    procedure GetFlatQuestions(AList: TStrings);
    procedure RefreshTree(ASelectData: TMNoteQuestionNodeData = nil);
    procedure ClearAll;
    property OnUseQuestion: TMNoteQuestionActionEvent
      read FOnUseQuestion write FOnUseQuestion;
    property OnResendQuestion: TMNoteQuestionActionEvent
      read FOnResendQuestion write FOnResendQuestion;
  end;

implementation

constructor TMNoteQuestionNodeData.Create;
begin
  inherited Create;
  Children := TObjectList.Create(False);
end;

destructor TMNoteQuestionNodeData.Destroy;
begin
  Children.Free;
  inherited Destroy;
end;

constructor TMNoteQuestionsTreePanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTopics := TObjectList.Create(False);
  FAllData := TObjectList.Create(True);
end;

destructor TMNoteQuestionsTreePanel.Destroy;
begin
  FTopics.Free;
  FAllData.Free;
  inherited Destroy;
end;

procedure TMNoteQuestionsTreePanel.Initialize(AParent: TWinControl);
var
  Bar, BottomBar: TPanel;
  Btn: TButton;
begin
  if AParent = nil then Exit;

  FRootPanel := TPanel.Create(Self);
  FRootPanel.Parent := AParent;
  FRootPanel.Align := alClient;
  FRootPanel.BevelOuter := bvNone;

  Bar := TPanel.Create(Self);
  Bar.Parent := FRootPanel;
  Bar.Align := alTop;
  Bar.Height := 34;
  Bar.BevelOuter := bvNone;

  FFilterEdit := TEdit.Create(Self);
  FFilterEdit.Parent := Bar;
  FFilterEdit.Align := alClient;
  FFilterEdit.BorderSpacing.Around := 4;
  FFilterEdit.TextHint := 'Filtrar tópicos ou questões...';
  FFilterEdit.OnChange := @FilterChange;

  Btn := TButton.Create(Self);
  Btn.Parent := Bar;
  Btn.Align := alRight;
  Btn.Width := 54;
  Btn.BorderSpacing.Around := 4;
  Btn.Caption := 'Limpar';
  Btn.Hint := 'Limpar árvore de questões';
  Btn.ShowHint := True;
  Btn.OnClick := @ClearClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Bar;
  Btn.Align := alRight;
  Btn.Width := 64;
  Btn.BorderSpacing.Around := 4;
  Btn.Caption := 'Reenviar';
  Btn.Hint := 'Reenviar questão selecionada para a IA';
  Btn.ShowHint := True;
  Btn.OnClick := @ResendClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Bar;
  Btn.Align := alRight;
  Btn.Width := 46;
  Btn.BorderSpacing.Around := 4;
  Btn.Caption := 'Usar';
  Btn.Hint := 'Copiar questão selecionada para a caixa de entrada';
  Btn.ShowHint := True;
  Btn.OnClick := @UseClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Bar;
  Btn.Align := alRight;
  Btn.Width := 64;
  Btn.BorderSpacing.Around := 4;
  Btn.Caption := '+ Tópico';
  Btn.Hint := 'Criar novo tópico para agrupar questões';
  Btn.ShowHint := True;
  Btn.OnClick := @NewTopicClick;

  BottomBar := TPanel.Create(Self);
  BottomBar.Parent := FRootPanel;
  BottomBar.Align := alBottom;
  BottomBar.Height := 24;
  BottomBar.BevelOuter := bvNone;

  FRelationLabel := TLabel.Create(Self);
  FRelationLabel.Parent := BottomBar;
  FRelationLabel.Align := alClient;
  FRelationLabel.BorderSpacing.Left := 6;
  FRelationLabel.BorderSpacing.Top := 4;
  FRelationLabel.Caption := 'Relação: (selecione um tópico ou questão)';

  FTree := TTreeView.Create(Self);
  FTree.Parent := FRootPanel;
  FTree.Align := alClient;
  FTree.ReadOnly := True;
  FTree.RowSelect := True;
  FTree.ShowHint := True;
  FTree.Hint := 'Duplo clique em uma questão para reutilizar; novas perguntas de acompanhamento ficam vinculadas abaixo da selecionada.';
  FTree.OnChange := @TreeSelectionChanged;
  FTree.OnDblClick := @TreeDblClick;

  RefreshTree;
end;

function TMNoteQuestionsTreePanel.FindOrCreateTopic(
  const ATopic: string): TMNoteQuestionNodeData;
var
  I: Integer;
  TopicName: string;
  Node: TMNoteQuestionNodeData;
begin
  TopicName := Trim(ATopic);
  if TopicName = '' then TopicName := 'Geral';

  for I := 0 to FTopics.Count - 1 do
  begin
    Node := TMNoteQuestionNodeData(FTopics[I]);
    if SameText(Node.Topic, TopicName) then
      Exit(Node);
  end;

  Node := TMNoteQuestionNodeData.Create;
  Node.Kind := qnkTopic;
  Node.Topic := TopicName;
  Node.Timestamp := FormatDateTime('hh:nn', Now);
  FAllData.Add(Node);
  FTopics.Add(Node);
  Result := Node;
end;

function TMNoteQuestionsTreePanel.IsFollowUpQuestion(
  const AQuestion: string): Boolean;
var
  Lower: string;
begin
  Lower := LowerCase(Trim(AQuestion));
  Result :=
    (Pos('e ', Lower) = 1) or
    (Pos('mas ', Lower) = 1) or
    (Pos('agora ', Lower) = 1) or
    (Pos('antes', Lower) > 0) or
    (Pos('anterior', Lower) > 0) or
    (Pos('isso', Lower) > 0) or
    (Pos('disso', Lower) > 0) or
    (Pos('nesse', Lower) > 0) or
    (Pos('neste', Lower) > 0) or
    (Pos('ele ', Lower) > 0) or
    (Pos('ela ', Lower) > 0) or
    (Pos('altere', Lower) = 1) or
    (Pos('melhore', Lower) = 1) or
    (Pos('corrija', Lower) = 1) or
    (Pos('explique', Lower) = 1) or
    (Pos('qual ', Lower) = 1) or
    (Pos('como ', Lower) = 1) or
    (Pos('por que', Lower) = 1) or
    (Pos('oque ', Lower) = 1) or
    (Pos('o que ', Lower) = 1);
end;

function TMNoteQuestionsTreePanel.InferTopic(
  const AQuestion, AActiveFile: string): string;
var
  Lower, Ext: string;
  Sel: TMNoteQuestionNodeData;
begin
  Lower := LowerCase(Trim(AQuestion));
  Ext := LowerCase(ExtractFileExt(AActiveFile));

  if (Pos('python', Lower) > 0) or (Pos('pip', Lower) > 0) or
     (Pos('pdb', Lower) > 0) or (Ext = '.py') then
    Exit('Python');
  if (Pos('sql', Lower) > 0) or (Pos('banco', Lower) > 0) or
     (Pos('sqlite', Lower) > 0) or (Pos('mysql', Lower) > 0) or
     (Pos('postgres', Lower) > 0) or (Pos('tabela', Lower) > 0) then
    Exit('Banco de Dados');
  if (Pos('lazarus', Lower) > 0) or (Pos('pascal', Lower) > 0) or
     (Pos('fpc', Lower) > 0) or (Ext = '.pas') or (Ext = '.lpi') then
    Exit('Lazarus / Pascal');
  if (Pos('java', Lower) > 0) or (Pos('gcc', Lower) > 0) or
     (Pos('compil', Lower) > 0) or (Pos('script', Lower) > 0) or
     (Pos('debug', Lower) > 0) or (Pos('install', Lower) > 0) then
    Exit('Build & Scripts');
  if (Pos('projeto', Lower) > 0) or (Pos('pasta', Lower) > 0) or
     (Pos('arquivo', Lower) > 0) then
    Exit('Projeto');

  Sel := SelectedData;
  if (Sel <> nil) and (Trim(Sel.Topic) <> '') then
    Exit(Sel.Topic);

  if (FLastQuestionNode <> nil) and IsFollowUpQuestion(AQuestion) and
     (Trim(FLastQuestionNode.Topic) <> '') then
    Exit(FLastQuestionNode.Topic);

  Result := 'Geral';
end;

procedure TMNoteQuestionsTreePanel.AddQuestion(
  const AQuestion, AActiveFile: string);
var
  CleanQ, TopicName: string;
  Sel, ParentData, NewData: TMNoteQuestionNodeData;
  I: Integer;
begin
  CleanQ := Trim(AQuestion);
  if CleanQ = '' then Exit;

  Sel := SelectedData;
  TopicName := InferTopic(CleanQ, AActiveFile);

  ParentData := nil;
  if (Sel <> nil) and SameText(Sel.Topic, TopicName) and
     ((Sel.Kind = qnkTopic) or IsFollowUpQuestion(CleanQ)) then
    ParentData := Sel
  else if (FLastQuestionNode <> nil) and IsFollowUpQuestion(CleanQ) and
          SameText(FLastQuestionNode.Topic, TopicName) then
    ParentData := FLastQuestionNode
  else
    ParentData := FindOrCreateTopic(TopicName);

  // Evita duplicata exata no mesmo pai
  for I := 0 to ParentData.Children.Count - 1 do
  begin
    NewData := TMNoteQuestionNodeData(ParentData.Children[I]);
    if SameText(NewData.QuestionText, CleanQ) then
    begin
      NewData.Timestamp := FormatDateTime('hh:nn', Now);
      FLastQuestionNode := NewData;
      RefreshTree(NewData);
      Exit;
    end;
  end;

  NewData := TMNoteQuestionNodeData.Create;
  NewData.Kind := qnkQuestion;
  NewData.Topic := ParentData.Topic;
  NewData.QuestionText := CleanQ;
  NewData.Timestamp := FormatDateTime('hh:nn', Now);
  NewData.ParentNode := ParentData;
  FAllData.Add(NewData);
  ParentData.Children.Add(NewData);
  FLastQuestionNode := NewData;

  RefreshTree(NewData);
end;

function TMNoteQuestionsTreePanel.MatchesFilter(
  ANode: TMNoteQuestionNodeData; const AFilter: string): Boolean;
var
  I: Integer;
begin
  if AFilter = '' then Exit(True);
  if (ANode.Kind = qnkTopic) and (Pos(AFilter, LowerCase(ANode.Topic)) > 0) then
    Exit(True);
  if (ANode.Kind = qnkQuestion) and
     (Pos(AFilter, LowerCase(ANode.QuestionText)) > 0) then
    Exit(True);
  for I := 0 to ANode.Children.Count - 1 do
    if MatchesFilter(TMNoteQuestionNodeData(ANode.Children[I]), AFilter) then
      Exit(True);
  Result := False;
end;

procedure TMNoteQuestionsTreePanel.AddTreeChildren(
  AParentTreeNode: TTreeNode; AData: TMNoteQuestionNodeData;
  const AFilter: string; AToSelect: TMNoteQuestionNodeData;
  var AFoundSelect: TTreeNode);
var
  I: Integer;
  ChildData: TMNoteQuestionNodeData;
  ChildNode: TTreeNode;
  LabelText: string;
begin
  for I := 0 to AData.Children.Count - 1 do
  begin
    ChildData := TMNoteQuestionNodeData(AData.Children[I]);
    if not MatchesFilter(ChildData, AFilter) then Continue;
    LabelText := Format('[%s] %s', [ChildData.Timestamp, ChildData.QuestionText]);
    ChildNode := FTree.Items.AddChildObject(AParentTreeNode, LabelText, ChildData);
    if ChildData = AToSelect then
      AFoundSelect := ChildNode;
    AddTreeChildren(ChildNode, ChildData, AFilter, AToSelect, AFoundSelect);
    ChildNode.Expand(False);
  end;
end;

procedure TMNoteQuestionsTreePanel.RefreshTree(
  ASelectData: TMNoteQuestionNodeData);
var
  I: Integer;
  FilterText, TopicLabel: string;
  TopicData: TMNoteQuestionNodeData;
  TopicNode, ToSelectNode: TTreeNode;
begin
  if FTree = nil then Exit;
  FilterText := '';
  if FFilterEdit <> nil then
    FilterText := LowerCase(Trim(FFilterEdit.Text));

  ToSelectNode := nil;
  FTree.Items.BeginUpdate;
  try
    FTree.Items.Clear;
    for I := 0 to FTopics.Count - 1 do
    begin
      TopicData := TMNoteQuestionNodeData(FTopics[I]);
      if not MatchesFilter(TopicData, FilterText) then Continue;
      TopicLabel := Format('%s (%d)', [TopicData.Topic, TopicData.Children.Count]);
      TopicNode := FTree.Items.AddObject(nil, TopicLabel, TopicData);
      if TopicData = ASelectData then
        ToSelectNode := TopicNode;
      AddTreeChildren(TopicNode, TopicData, FilterText, ASelectData, ToSelectNode);
      TopicNode.Expand(True);
    end;
  finally
    FTree.Items.EndUpdate;
  end;

  if ToSelectNode <> nil then
  begin
    FTree.Selected := ToSelectNode;
    ToSelectNode.MakeVisible;
  end;
  UpdateRelationLabel;
end;

function TMNoteQuestionsTreePanel.SelectedData: TMNoteQuestionNodeData;
begin
  Result := nil;
  if (FTree <> nil) and (FTree.Selected <> nil) and
     (FTree.Selected.Data <> nil) then
    Result := TMNoteQuestionNodeData(FTree.Selected.Data);
end;

procedure TMNoteQuestionsTreePanel.UpdateRelationLabel;
var
  Cur: TMNoteQuestionNodeData;
  Chain, Part: string;
begin
  if FRelationLabel = nil then Exit;
  Cur := SelectedData;
  if Cur = nil then
  begin
    FRelationLabel.Caption := 'Relação: (selecione um tópico ou questão)';
    Exit;
  end;

  Chain := '';
  while Cur <> nil do
  begin
    if Cur.Kind = qnkTopic then
      Part := '[' + Cur.Topic + ']'
    else
    begin
      Part := Cur.QuestionText;
      if Length(Part) > 32 then Part := Copy(Part, 1, 29) + '...';
      Part := '"' + Part + '"';
    end;
    if Chain = '' then Chain := Part else Chain := Part + ' > ' + Chain;
    Cur := Cur.ParentNode;
  end;
  FRelationLabel.Caption := 'Relação: ' + Chain;
end;

function TMNoteQuestionsTreePanel.GetSelectedDependencyContext: string;
var
  Cur: TMNoteQuestionNodeData;
  Chain: TStringList;
  I: Integer;
begin
  Result := '';
  Cur := SelectedData;
  if Cur = nil then Cur := FLastQuestionNode;
  if Cur = nil then Exit;

  Chain := TStringList.Create;
  try
    while Cur <> nil do
    begin
      if Cur.Kind = qnkTopic then
        Chain.Insert(0, 'Tópico: ' + Cur.Topic)
      else
        Chain.Insert(0, Format('- [%s] %s', [Cur.Timestamp, Cur.QuestionText]));
      Cur := Cur.ParentNode;
    end;
    for I := 0 to Chain.Count - 1 do
    begin
      if Result <> '' then Result := Result + LineEnding;
      Result := Result + Chain[I];
    end;
  finally
    Chain.Free;
  end;
end;

procedure TMNoteQuestionsTreePanel.GetFlatQuestions(AList: TStrings);
var
  I: Integer;
  Item: TMNoteQuestionNodeData;
begin
  if AList = nil then Exit;
  AList.Clear;
  for I := 0 to FAllData.Count - 1 do
  begin
    Item := TMNoteQuestionNodeData(FAllData[I]);
    if Item.Kind = qnkQuestion then
      AList.Add(Item.QuestionText);
  end;
end;

procedure TMNoteQuestionsTreePanel.ClearAll;
begin
  FLastQuestionNode := nil;
  FTopics.Clear;
  FAllData.Clear;
  RefreshTree;
end;

procedure TMNoteQuestionsTreePanel.FilterChange(Sender: TObject);
begin
  RefreshTree;
end;

procedure TMNoteQuestionsTreePanel.TreeSelectionChanged(Sender: TObject;
  Node: TTreeNode);
begin
  UpdateRelationLabel;
end;

procedure TMNoteQuestionsTreePanel.TreeDblClick(Sender: TObject);
begin
  UseClick(Sender);
end;

procedure TMNoteQuestionsTreePanel.NewTopicClick(Sender: TObject);
var
  TopicName: string;
  TopicData: TMNoteQuestionNodeData;
begin
  TopicName := '';
  if not InputQuery('Novo Tópico', 'Nome do tópico para agrupar questões:', TopicName) then
    Exit;
  TopicName := Trim(TopicName);
  if TopicName = '' then Exit;
  TopicData := FindOrCreateTopic(TopicName);
  RefreshTree(TopicData);
end;

procedure TMNoteQuestionsTreePanel.UseClick(Sender: TObject);
var
  Data: TMNoteQuestionNodeData;
begin
  Data := SelectedData;
  if (Data <> nil) and (Data.Kind = qnkQuestion) and Assigned(FOnUseQuestion) then
    FOnUseQuestion(Self, Data.QuestionText);
end;

procedure TMNoteQuestionsTreePanel.ResendClick(Sender: TObject);
var
  Data: TMNoteQuestionNodeData;
begin
  Data := SelectedData;
  if (Data <> nil) and (Data.Kind = qnkQuestion) and Assigned(FOnResendQuestion) then
    FOnResendQuestion(Self, Data.QuestionText);
end;

procedure TMNoteQuestionsTreePanel.ClearClick(Sender: TObject);
begin
  ClearAll;
end;

end.
