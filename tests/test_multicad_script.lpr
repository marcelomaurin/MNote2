program test_multicad_script;
{$mode objfpc}{$H+}{$codepage utf8}
uses Classes, SysUtils, mnote_multicad_script;
var L:TStringList; S:string; I:Integer; Found:Boolean;
begin
  L:=TStringList.Create;
  try
    MultiCADCompletion(L);
    if L.Count<38 then Halt(1);
    Found:=False;
    for I:=0 to L.Count-1 do
      if Pos('Extrudar|',L[I])=1 then
      begin
        Found:= (Pos('TExtrusao',L[I])>0) and (Pos('Inverter',L[I])>0);
        if not Found then Halt(2);
      end;
    if not Found then Halt(3);
    S:=MultiCADAIInstructions;
    if (Pos('TDirecaoExtrusao',S)=0) or (Pos('TFuro',S)=0) or
      (Pos('begin EsbocoPlano',S)=0) or (Pos('Extrudar|',S)=0) then Halt(4);
    WriteLn('OK: catálogo e instruções para IA, ',L.Count,' comandos.');
  finally L.Free;end;
end.
