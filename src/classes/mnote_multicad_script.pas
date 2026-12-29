unit mnote_multicad_script;
{$mode objfpc}{$H+}{$codepage utf8}
interface
uses Classes, SysUtils;
procedure MultiCADCompletion(Values: TStrings);
function MultiCADAIInstructions: string;
var
  { MultiCAD que pediu para abrir o script; vazio usa MNOTE_MULTICAD_EXE }
  MultiCADExecutable: string = '';
{ MultiCAD a usar; vazio se nao foi achado }
function FindMultiCAD: string;
{ Guarda o MultiCAD para a proxima vez que o MNote2 abrir sozinho }
procedure RememberMultiCAD(const Exe: string);
function MultiCADRun(const ScriptFile: string; out Report, ErrorText: string;
  out ErrorLine, ErrorColumn: Integer; AllowOverwrite: Boolean = False): Boolean;
implementation
uses Process, fpjson, jsonparser;
procedure MultiCADCompletion(Values: TStrings);
var Catalog, Name, Details: string; F: TStringList; Data: TJSONData;
    Obj, Method: TJSONObject; Methods: TJSONArray; I, J: Integer;
begin
  { Preferir catálogo do executável instalado quando fornecido explicitamente. }
  Catalog := GetEnvironmentVariable('MNOTE_MULTICAD_CATALOG');
  if Catalog <> '' then
  begin
    F := TStringList.Create;
    Data := nil;
    try
      try
        F.LoadFromFile(Catalog);
        Data := GetJSON(F.Text);
        if not (Data is TJSONObject) then raise Exception.Create('Catálogo inválido');
        Obj := TJSONObject(Data);
        if Obj.Get('format','') <> 'multicad-modelscript-api' then
          raise Exception.Create('Formato desconhecido');
        Methods := Obj.Arrays['methods'];
        if Methods.Count = 0 then raise Exception.Create('Catálogo vazio');
        for I := 0 to Methods.Count-1 do
        begin
          Method := Methods.Objects[I];
          if not Method.Get('implemented',False) then Continue;
          Name := Method.Get('name','');
          if (Name='') or (Pos('|',Name)>0) then Continue;
          Details := Method.Get('signature','')+' '+Method.Get('help','');
          J := 0;
          while (J<Values.Count) and not SameText(Copy(Values[J],1,Length(Name)+1),Name+'|') do Inc(J);
          if J=Values.Count then J:=-1;
          if J<0 then Values.Add(Name+'|'+Details)
          else Values[J] := Values[J]+' / '+Details;
        end;
        if Values.Count > 0 then Exit;
      except
        Values.Clear;
      end;
    finally
      Data.Free;
      F.Free;
    end;
  end;
  { Snapshot gerado pelo MultiCAD 0.1-overloads. Usado apenas como assistência
    de edição, não como prova de que o executável instalado suporta cada método. }
  Values.Add('NovaPeca|procedure NovaPeca(Nome: string); Dá nome à peça.');
  Values.Add('Material|procedure Material(Nome: string); Escolhe o material: ''Aço 1020'', ''PLA'', ''PETG''...');
  Values.Add('Mostrar|procedure Mostrar(Texto: string); Escreve uma mensagem embaixo do programa.');
  Values.Add('EsbocoPlano|function EsbocoPlano(Plano: string): Integer; Começa um desenho num plano: ''superior'', ''frontal'' ou ''lateral''.');
  Values.Add('EsbocoAltura|function EsbocoAltura(Altura: Double): Integer; Começa um desenho num plano deitado, na altura dada.');
  Values.Add('EsbocoNaFace|function EsbocoNaFace(Operacao: Integer; Lado: string): Integer; Começa um desenho no ''topo'' ou na ''base'' de um sólido.');
  Values.Add('Circulo|procedure Circulo(X: Double; Y: Double; Diametro: Double); Círculo: centro X, Y e diâmetro.');
  Values.Add('Retangulo|procedure Retangulo(X: Double; Y: Double; Largura: Double; Altura: Double); Retângulo: centro X, Y, largura e altura.');
  Values.Add('Sextavado|procedure Sextavado(X: Double; Y: Double; Chave: Double); Hexágono: centro X, Y e medida da chave (entre faces).');
  Values.Add('Poligono|procedure Poligono(X: Double; Y: Double; Diametro: Double; Lados: Integer); Polígono regular dentro de um círculo.');
  Values.Add('Linha|procedure Linha(X1: Double; Y1: Double; X2: Double; Y2: Double); Linha de um ponto a outro. O contorno precisa fechar.');
  Values.Add('Extrudar|function Extrudar(Altura: Double): Integer; Levanta o desenho e vira sólido. / function Extrudar(Esboco:Integer; Op:TExtrusao):Integer; Extrudar completo / function Extrudar(Esboco:Integer; Altura:Double; Inverter:Boolean):Integer; Extrudar com esboco e direcao');
  Values.Add('NovoCorpo|function NovoCorpo(Altura: Double): Integer; Levanta o desenho como uma peça separada. / function NovoCorpo(Esboco:Integer; Op:TExtrusao):Integer; NovoCorpo completo / function NovoCorpo(Esboco:Integer; Altura:Double; Inverter:Boolean):Integer; NovoCorpo com esboco e direcao');
  Values.Add('Cortar|function Cortar(Profundidade: Double): Integer; Corta o sólido com o desenho, até a profundidade dada. / function Cortar(Esboco:Integer; Op:TExtrusao):Integer; Cortar completo / function Cortar(Esboco:Integer; Altura:Double; Inverter:Boolean):Integer; Cortar com esboco e direcao');
  Values.Add('CortarTudo|function CortarTudo: Integer; Corta o sólido de lado a lado com o desenho. / function CortarTudo(Esboco:Integer):Integer; Corte passante por esboco / function CortarTudo(Esboco:Integer; Op:TExtrusao):Integer; Corte passante completo');
  Values.Add('Chanfro|procedure Chanfro(Operacao: Integer; Lado: string; Medida: Double); Quebra a quina do ''topo'' ou da ''base'' (45 graus).');
  Values.Add('Filete|procedure Filete(Operacao: Integer; Lado: string; Raio: Double); Arredonda a quina do ''topo'' ou da ''base''.');
  Values.Add('Rosca|procedure Rosca(Operacao: Integer; Medida: string; Comprimento: Double; Folga: Double); Rosca de verdade num pino ou num furo. Comprimento 0 = inteiro.');
  Values.Add('Nominal|function Nominal(Medida: string): Double; Diâmetro do pino da rosca: Nominal(''M8'') = 8.');
  Values.Add('Passo|function Passo(Medida: string): Double; Quanto a rosca avança em uma volta.');
  Values.Add('FuroDaRosca|function FuroDaRosca(Medida: string): Double; Diâmetro do furo antes de abrir a rosca.');
  Values.Add('FuroDePassagem|function FuroDePassagem(Medida: string): Double; Diâmetro do furo por onde o parafuso passa solto.');
  Values.Add('Chave|function Chave(Medida: string): Double; Medida da chave (entre faces do sextavado).');
  Values.Add('AlturaCabeca|function AlturaCabeca(Medida: string): Double; Altura da cabeça do parafuso.');
  Values.Add('AlturaPorca|function AlturaPorca(Medida: string): Double; Altura da porca.');
  Values.Add('Volume|function Volume: Double; Volume da peça até aqui, em mm³.');
  Values.Add('Numero|function Numero(Valor: Double): string; Transforma um número em texto, para usar em Mostrar.');
  Values.Add('Plano|function Plano(Base:string; Distancia:Double):Integer; Plano deslocado / function Plano(Tipo,R1,R2:string; Valor:Double):Integer; Plano por tipo e referencias / function Plano(Tipo,R1,R2,R3:string; Distancia,Angulo:Double; Inverter:Boolean; Quantidade:Integer):Integer; Plano completo');
  Values.Add('Eixo|function Eixo(Referencia:string):Integer; Eixo por referencia / function Eixo(Tipo,R1,R2:string):Integer; Eixo completo');
  Values.Add('Esboco|function Esboco(Referencia:string):Integer; Esboco por referencia / function Esboco(Referencia,Nome:string):Integer; Esboco com nome');
  Values.Add('FinalizarEsboco|function FinalizarEsboco:Integer; Finaliza esboco ativo / function FinalizarEsboco(Esboco:Integer):Integer; Finaliza esboco especificado');
  Values.Add('Furo|function Furo(Op:TFuro):Integer; Furo completo / function Furo(Esboco:Integer; Diametro:Double):Integer; Furo simples passante / function Furo(Esboco:Integer; Diametro,Profundidade:Double):Integer; Furo simples cego');
  Values.Add('PlanoPadrao|function PlanoPadrao(Nome:string):Integer; PlanoPadrao');
  Values.Add('RefPlano|function RefPlano(Id:Integer):string; RefPlano');
  Values.Add('RefEixo|function RefEixo(Id:Integer):string; RefEixo');
  Values.Add('Ponto|function Ponto(X,Y:Double):Integer; Ponto');
  Values.Add('PadraoExtrusao|function PadraoExtrusao(Corte:Boolean):TExtrusao; Opcoes padrao');
  Values.Add('PadraoFuro|function PadraoFuro:TFuro; Opcoes padrao de furo');
end;
function MultiCADAIInstructions: string;
var Values:TStringList; I:Integer;
begin
  Result := '# MultiCAD Script — instruções operacionais para a IA do MNote2'+LineEnding+
    ''+LineEnding+
    'Versão do catálogo: 0.1-overloads (API experimental; não confundir com a proposta 1.0).'+LineEnding+
    'Extensão: .mcscript. Código Pascal Script, não é um projeto compilável por FPC.'+LineEnding+
    'A IA do MNote2 deve gerar ou modificar exclusivamente o script solicitado. Não execute'+LineEnding+
    'comandos de máquina, shell, rede, sistema de arquivos pelo script; não chame funções internas.'+LineEnding+
    'Use WriteFile/ReplaceInFile do próprio MNote2 somente para o arquivo .mcscript autorizado,'+LineEnding+
    'mantendo as confirmações do editor. Não execute o script automaticamente sem pedido.'+LineEnding+
    'Para validar e construir use o comando Executar do MNote2 (MultiCAD --script); não use'+LineEnding+
    'Compile/RunProject de Pascal comum. A geração cria uma nova peça .mcad e não sobrescreve.'+LineEnding+
    'Se houver erro, mostre linha/coluna e proponha correção. Não diga que validou se não executou.'+LineEnding+
    'Retorne código Pascal completo, begin ... end., ou trecho solicitado; não invente APIs.'+LineEnding+
    'Medidas em mm, ângulos em graus, decimal com ponto. Identificadores de operações são'+LineEnding+
    'retornados pelo interpretador: guarde em variáveis Integer e use referências explícitas.'+LineEnding+
    'Crie esboço, desenhe perfis fechados e realize operação. Para furo crie esboço na face,'+LineEnding+
    'Ponto(0,0), Furo(esboco,diametro), ou use TFuro. Para plano use Plano em 2, 4 ou 8'+LineEnding+
    'argumentos; quantidade maior que 1 ainda não é suportada. Não use campos ou variantes'+LineEnding+
    'da especificação futura que não constem do catálogo abaixo.'+LineEnding+
    'Exemplo: begin EsbocoPlano(''superior''); Retangulo(0,0,40,20); Extrudar(10); end.'+LineEnding+
    'Exemplo completo: var E:Integer; O:TExtrusao; begin E:=EsbocoPlano(''superior'');'+LineEnding+
    'Retangulo(0,0,40,20); O:=PadraoExtrusao(False); O.Direcao1.Condicao:=''mid_plane'';'+LineEnding+
    'O.Direcao1.Profundidade:=10; Extrudar(E,O); end.'+LineEnding+
    'Tipos completos: TDirecaoExtrusao:'+LineEnding+
    'Condicao:string; Profundidade:Double; Expressao:string; Inverter:Boolean; ReferenciaDirecao:string; Alvo:string; Deslocamento:Double; InverterDeslocamento:Boolean; TransladarSuperficie:Boolean; Inclinacao:Double; InclinacaoParaFora:Boolean'+LineEnding+
    'TExtrusao: Inicio:string; ReferenciaInicio:string; DeslocamentoInicio:Double; InverterInicio:Boolean; Direcao1:TDirecaoExtrusao; Direcao2:TDirecaoExtrusao; UsarDirecao2:Boolean; Fino:Boolean; TipoFino:string; Espessura1:Double; Espessura2:Double; InverterFino:Boolean; TamparExtremidades:Boolean; EspessuraTampa:Double; Contornos:string; Mesclar:Boolean; InverterLadoCorte:Boolean; EscopoTodos:Boolean; EscopoAutomatico:Boolean; Corpos:string'+LineEnding+
    'TFuro: Esboco:Integer; Tipo:string; Medida:string; Ajuste:string; PassoFino:Boolean; Diametro:Double; Condicao:string; Profundidade:Double; PontaBroca:Boolean; Inverter:Boolean; ComprimentoRosca:Double'+LineEnding+
    '';
  Result := Result+LineEnding+'Assinaturas disponíveis (snapshot ou catálogo do executável):'+LineEnding;
  Values:=TStringList.Create;
  try
    MultiCADCompletion(Values);
    for I:=0 to Values.Count-1 do Result:=Result+Values[I]+LineEnding;
  finally Values.Free;end;
end;
const
  MULTICAD_NAME = 'multicad'{$IFDEF WINDOWS}+'.exe'{$ENDIF};

function RememberFile: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'multicad.txt';
end;

function RememberedMultiCAD: string;
var F: TStringList;
begin
  Result := '';
  if not FileExists(RememberFile) then Exit;
  F := TStringList.Create;
  try
    try
      F.LoadFromFile(RememberFile);
      Result := Trim(F.Text);
    except
      Result := '';
    end;
  finally
    F.Free;
  end;
end;

procedure RememberMultiCAD(const Exe: string);
var F: TStringList;
begin
  MultiCADExecutable := Exe;
  if SameFileName(RememberedMultiCAD, Exe) then Exit;
  F := TStringList.Create;
  try
    try
      F.Text := Exe;
      ForceDirectories(ExtractFileDir(RememberFile));
      F.SaveToFile(RememberFile);
    except
      { sem guardar, vale so para esta vez }
    end;
  finally
    F.Free;
  end;
end;

function FindMultiCAD: string;
var Home: string;
  function Found(const S: string): Boolean;
  begin
    Result := (S <> '') and FileExists(S);
    if Result then FindMultiCAD := ExpandFileName(S);
  end;
begin
  Result := '';
  Home := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  if Found(MultiCADExecutable) then Exit;
  if Found(GetEnvironmentVariable('MNOTE_MULTICAD_EXE')) then Exit;
  { instalado junto }
  if Found(Home + MULTICAD_NAME) then Exit;
  if Found(RememberedMultiCAD) then Exit;
  { MNote2/src ou MNote2/bin, com o repositorio multicnc ao lado }
  if Found(Home + SetDirSeparators('../../multicnc/bin/') + MULTICAD_NAME) then Exit;
end;

function MultiCADRun(const ScriptFile: string; out Report, ErrorText: string;
  out ErrorLine, ErrorColumn: Integer; AllowOverwrite: Boolean): Boolean;
var Exe, Target, ResultFile, Temp, Captured: string;
    F: TStringList; D: TJSONData; O: TJSONObject; OK: Boolean;
begin
  Result:=False; Report:=''; ErrorText:=''; ErrorLine:=0; ErrorColumn:=0;
  ResultFile:=''; Temp:=''; D:=nil; F:=nil;
  try
    try
      if not FileExists(ScriptFile) then raise Exception.Create('Salve o script antes de executar.');
      Exe := FindMultiCAD;
      if Exe='' then
        raise Exception.Create('MultiCAD não encontrado. Rode de novo e indique o programa.');
      Target:=ChangeFileExt(ExpandFileName(ScriptFile),'.mcad');
      if FileExists(Target) and not AllowOverwrite then
        raise Exception.Create('A peça já existe: '+Target+
          '. Salve o script com outro nome para gerar uma nova peça.');
      Temp:=GetTempFileName(ExtractFilePath(Target),'mcs');
      ResultFile:=Temp+'.json';
      OK:=RunCommand(Exe,['--script',ExpandFileName(ScriptFile),'--result',ResultFile,
        '--output',Target,'--mode','new'],Captured,[poStderrToOutput]);
      if Captured<>'' then Report:=Captured+LineEnding;
      if not FileExists(ResultFile) then raise Exception.Create('MultiCAD não devolveu o relatório JSON.');
      F:=TStringList.Create; F.LoadFromFile(ResultFile); Report:=Report+F.Text;
      D:=GetJSON(F.Text);
      if not (D is TJSONObject) then raise Exception.Create('Relatório inválido.');
      RememberMultiCAD(Exe);
      O:=TJSONObject(D);
      ErrorText:=O.Get('error','');
      ErrorLine:=O.Get('line',0); ErrorColumn:=O.Get('column',0);
      Result:=OK and O.Get('ok',False) and FileExists(Target);
      if Result then Report:=Report+LineEnding+'Peça: '+Target
      else if ErrorText='' then ErrorText:='MultiCAD não gerou a peça.';
    except
      on E: Exception do begin ErrorText:=E.Message; Result:=False; end;
    end;
  finally
    D.Free; F.Free;
    if ResultFile<>'' then DeleteFile(ResultFile);
    if Temp<>'' then DeleteFile(Temp);
  end;
end;
end.
