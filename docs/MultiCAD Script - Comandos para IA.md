# MultiCAD Script — instruções operacionais para a IA do MNote2

Versão do catálogo: 0.1-overloads (API experimental; não confundir com a proposta 1.0).
Extensão: .mcscript. Código Pascal Script, não é um projeto compilável por FPC.
A IA do MNote2 deve gerar ou modificar exclusivamente o script solicitado. Não execute
comandos de máquina, shell, rede, sistema de arquivos pelo script; não chame funções internas.
Use WriteFile/ReplaceInFile do próprio MNote2 somente para o arquivo .mcscript autorizado,
mantendo as confirmações do editor. Não execute o script automaticamente sem pedido.
Para validar e construir use o comando Executar do MNote2 (MultiCAD --script); não use
Compile/RunProject de Pascal comum. A geração cria uma nova peça .mcad e não sobrescreve.
Se houver erro, mostre linha/coluna e proponha correção. Não diga que validou se não executou.
Retorne código Pascal completo, begin ... end., ou trecho solicitado; não invente APIs.
Medidas em mm, ângulos em graus, decimal com ponto. Identificadores de operações são
retornados pelo interpretador: guarde em variáveis Integer e use referências explícitas.
Crie esboço, desenhe perfis fechados e realize operação. Para furo crie esboço na face,
Ponto(0,0), Furo(esboco,diametro), ou use TFuro. Para plano use Plano em 2, 4 ou 8
argumentos; quantidade maior que 1 ainda não é suportada. Não use campos ou variantes
da especificação futura que não constem do catálogo abaixo.
Exemplo: begin EsbocoPlano('superior'); Retangulo(0,0,40,20); Extrudar(10); end.
Exemplo completo: var E:Integer; O:TExtrusao; begin E:=EsbocoPlano('superior');
Retangulo(0,0,40,20); O:=PadraoExtrusao(False); O.Direcao1.Condicao:='mid_plane';
O.Direcao1.Profundidade:=10; Extrudar(E,O); end.
Tipos completos: TDirecaoExtrusao:
Condicao:string; Profundidade:Double; Expressao:string; Inverter:Boolean; ReferenciaDirecao:string; Alvo:string; Deslocamento:Double; InverterDeslocamento:Boolean; TransladarSuperficie:Boolean; Inclinacao:Double; InclinacaoParaFora:Boolean
TExtrusao: Inicio:string; ReferenciaInicio:string; DeslocamentoInicio:Double; InverterInicio:Boolean; Direcao1:TDirecaoExtrusao; Direcao2:TDirecaoExtrusao; UsarDirecao2:Boolean; Fino:Boolean; TipoFino:string; Espessura1:Double; Espessura2:Double; InverterFino:Boolean; TamparExtremidades:Boolean; EspessuraTampa:Double; Contornos:string; Mesclar:Boolean; InverterLadoCorte:Boolean; EscopoTodos:Boolean; EscopoAutomatico:Boolean; Corpos:string
TFuro: Esboco:Integer; Tipo:string; Medida:string; Ajuste:string; PassoFino:Boolean; Diametro:Double; Condicao:string; Profundidade:Double; PontaBroca:Boolean; Inverter:Boolean; ComprimentoRosca:Double

## Assinaturas atualmente disponíveis

- `procedure NovaPeca(Nome: string);` — Dá nome à peça.
- `procedure Material(Nome: string);` — Escolhe o material: 'Aço 1020', 'PLA', 'PETG'...
- `procedure Mostrar(Texto: string);` — Escreve uma mensagem embaixo do programa.
- `function EsbocoPlano(Plano: string): Integer;` — Começa um desenho num plano: 'superior', 'frontal' ou 'lateral'.
- `function EsbocoAltura(Altura: Double): Integer;` — Começa um desenho num plano deitado, na altura dada.
- `function EsbocoNaFace(Operacao: Integer; Lado: string): Integer;` — Começa um desenho no 'topo' ou na 'base' de um sólido.
- `procedure Circulo(X: Double; Y: Double; Diametro: Double);` — Círculo: centro X, Y e diâmetro.
- `procedure Retangulo(X: Double; Y: Double; Largura: Double; Altura: Double);` — Retângulo: centro X, Y, largura e altura.
- `procedure Sextavado(X: Double; Y: Double; Chave: Double);` — Hexágono: centro X, Y e medida da chave (entre faces).
- `procedure Poligono(X: Double; Y: Double; Diametro: Double; Lados: Integer);` — Polígono regular dentro de um círculo.
- `procedure Linha(X1: Double; Y1: Double; X2: Double; Y2: Double);` — Linha de um ponto a outro. O contorno precisa fechar.
- `function Extrudar(Altura: Double): Integer;` — Levanta o desenho e vira sólido.
- `function NovoCorpo(Altura: Double): Integer;` — Levanta o desenho como uma peça separada.
- `function Cortar(Profundidade: Double): Integer;` — Corta o sólido com o desenho, até a profundidade dada.
- `function CortarTudo: Integer;` — Corta o sólido de lado a lado com o desenho.
- `procedure Chanfro(Operacao: Integer; Lado: string; Medida: Double);` — Quebra a quina do 'topo' ou da 'base' (45 graus).
- `procedure Filete(Operacao: Integer; Lado: string; Raio: Double);` — Arredonda a quina do 'topo' ou da 'base'.
- `procedure Rosca(Operacao: Integer; Medida: string; Comprimento: Double; Folga: Double);` — Rosca de verdade num pino ou num furo. Comprimento 0 = inteiro.
- `function Nominal(Medida: string): Double;` — Diâmetro do pino da rosca: Nominal('M8') = 8.
- `function Passo(Medida: string): Double;` — Quanto a rosca avança em uma volta.
- `function FuroDaRosca(Medida: string): Double;` — Diâmetro do furo antes de abrir a rosca.
- `function FuroDePassagem(Medida: string): Double;` — Diâmetro do furo por onde o parafuso passa solto.
- `function Chave(Medida: string): Double;` — Medida da chave (entre faces do sextavado).
- `function AlturaCabeca(Medida: string): Double;` — Altura da cabeça do parafuso.
- `function AlturaPorca(Medida: string): Double;` — Altura da porca.
- `function Volume: Double;` — Volume da peça até aqui, em mm³.
- `function Numero(Valor: Double): string;` — Transforma um número em texto, para usar em Mostrar.
- `function Plano(Base:string; Distancia:Double):Integer;` — Plano deslocado
- `function Plano(Tipo,R1,R2:string; Valor:Double):Integer;` — Plano por tipo e referencias
- `function Plano(Tipo,R1,R2,R3:string; Distancia,Angulo:Double; Inverter:Boolean; Quantidade:Integer):Integer;` — Plano completo
- `function Eixo(Referencia:string):Integer;` — Eixo por referencia
- `function Eixo(Tipo,R1,R2:string):Integer;` — Eixo completo
- `function Esboco(Referencia:string):Integer;` — Esboco por referencia
- `function Esboco(Referencia,Nome:string):Integer;` — Esboco com nome
- `function FinalizarEsboco:Integer;` — Finaliza esboco ativo
- `function FinalizarEsboco(Esboco:Integer):Integer;` — Finaliza esboco especificado
- `function Extrudar(Esboco:Integer; Op:TExtrusao):Integer;` — Extrudar completo
- `function Extrudar(Esboco:Integer; Altura:Double; Inverter:Boolean):Integer;` — Extrudar com esboco e direcao
- `function Cortar(Esboco:Integer; Op:TExtrusao):Integer;` — Cortar completo
- `function Cortar(Esboco:Integer; Altura:Double; Inverter:Boolean):Integer;` — Cortar com esboco e direcao
- `function NovoCorpo(Esboco:Integer; Op:TExtrusao):Integer;` — NovoCorpo completo
- `function NovoCorpo(Esboco:Integer; Altura:Double; Inverter:Boolean):Integer;` — NovoCorpo com esboco e direcao
- `function CortarTudo(Esboco:Integer):Integer;` — Corte passante por esboco
- `function CortarTudo(Esboco:Integer; Op:TExtrusao):Integer;` — Corte passante completo
- `function Furo(Op:TFuro):Integer;` — Furo completo
- `function Furo(Esboco:Integer; Diametro:Double):Integer;` — Furo simples passante
- `function Furo(Esboco:Integer; Diametro,Profundidade:Double):Integer;` — Furo simples cego
- `function PlanoPadrao(Nome:string):Integer;` — PlanoPadrao
- `function RefPlano(Id:Integer):string;` — RefPlano
- `function RefEixo(Id:Integer):string;` — RefEixo
- `function Ponto(X,Y:Double):Integer;` — Ponto
- `function PadraoExtrusao(Corte:Boolean):TExtrusao;` — Opcoes padrao
- `function PadraoFuro:TFuro;` — Opcoes padrao de furo
