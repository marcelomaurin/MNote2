program highlighter_ownership_test;

{$mode objfpc}{$H+}

uses
  Interfaces, Classes, SysUtils, Graphics, SynEditHighlighter, SynHighlighterPas,
  mnote_language_registry, mnote_language_profile, mnote_highlighter_factory;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then raise Exception.Create(AMessage);
end;

var
  OwnerA, OwnerB: TComponent;
  Profile: TMNoteLanguageProfile;
  HighlighterA, HighlighterB, HighlighterM: TSynCustomHighlighter;
  MultiSyn: TSynPasSyn;
  OriginalColor, NewColor: TColor;
  SawRoboKey, SawDoubleKey, SawIdent: Boolean;
begin
  OwnerA := TComponent.Create(nil);
  OwnerB := TComponent.Create(nil);
  try
    Profile := MNoteLanguages.FindByID('pascal');
    HighlighterA := TMNoteHighlighterFactory.CreateHighlighter(OwnerA, Profile);
    HighlighterB := TMNoteHighlighterFactory.CreateHighlighter(OwnerB, Profile);
    Check((HighlighterA <> nil) and (HighlighterB <> nil),
      'A fábrica não criou os highlighters Pascal.');
    Check(HighlighterA <> HighlighterB,
      'Abas diferentes não podem compartilhar highlighter mutável.');
    Check((HighlighterA.Owner = OwnerA) and (HighlighterB.Owner = OwnerB),
      'O ownership do highlighter não pertence à aba lógica.');
    Check((OwnerA.ComponentCount = 1) and (OwnerB.ComponentCount = 1),
      'O owner não registrou exatamente seu highlighter.');
    if (HighlighterA.AttrCount > 0) and (HighlighterB.AttrCount > 0) then
    begin
      OriginalColor := HighlighterB.Attribute[0].Foreground;
      if OriginalColor = clRed then NewColor := clBlue else NewColor := clRed;
      HighlighterA.Attribute[0].Foreground := NewColor;
      Check(HighlighterB.Attribute[0].Foreground = OriginalColor,
        'Atributos visuais vazaram entre duas abas.');
    end;

    Profile := MNoteLanguages.FindByExtension('.mpas');
    Check((Profile <> nil) and (Profile.ID = 'multiarm'),
      'Perfil multiarm não encontrado para .mpas');
    HighlighterM := TMNoteHighlighterFactory.CreateHighlighter(OwnerA, Profile);
    Check((HighlighterM <> nil) and (HighlighterM is TSynPasSyn),
      'Highlighter MultiArm não foi criado.');
    MultiSyn := TSynPasSyn(HighlighterM);
    MultiSyn.ResetRange;
    MultiSyn.SetLine('Robo.Velocidade(30); // Robo', 0);
    SawRoboKey := False;
    SawIdent := False;
    while not MultiSyn.GetEol do
    begin
      if (MultiSyn.GetToken = 'Robo') and
         (MultiSyn.GetTokenAttribute = MultiSyn.KeyAttri) then
        SawRoboKey := True;
      if (MultiSyn.GetToken = 'Velocidade') and
         (MultiSyn.GetTokenAttribute = MultiSyn.IdentifierAttri) then
        SawIdent := True;
      MultiSyn.Next;
    end;
    Check(SawRoboKey and SawIdent,
      'Highlighter MultiArm não destacou Robo como palavra-chave e Velocidade como identificador.');

    MultiSyn.SetLine('var X: Double;', 1);
    SawDoubleKey := False;
    while not MultiSyn.GetEol do
    begin
      if (MultiSyn.GetToken = 'Double') and
         (MultiSyn.GetTokenAttribute = MultiSyn.KeyAttri) then
        SawDoubleKey := True;
      MultiSyn.Next;
    end;
    Check(SawDoubleKey, 'Highlighter MultiArm não destacou o tipo Double.');
  finally
    OwnerB.Free;
    OwnerA.Free;
  end;
  Writeln('OK: highlighters distintos, ownership por aba e sem estado cruzado');
end.
