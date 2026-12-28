unit mnote_multiarm_language;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMNoteMultiArmMember = record
    Name: string;
    Kind: string;
    Signature: string;
    Help: string;
  end;

  TMNoteMultiArmMemberArray = array of TMNoteMultiArmMember;

  TMNoteMultiArmType = record
    Name: string;
    Kind: string;
    ElementType: string;
    Help: string;
    Fields: TMNoteMultiArmMemberArray;
  end;

  TMNoteMultiArmObject = record
    Name: string;
    TypeName: string;
    Help: string;
    Members: TMNoteMultiArmMemberArray;
  end;

  TMNoteMultiArmSnippet = record
    Name: string;
    Text: string;
    Help: string;
  end;

  TMNoteMultiArmLanguageSpec = class
  private
    FLanguageVersion: string;
    FSourcePath: string;
    FStatusWarning: string;
    FIsEmbeddedFallback: Boolean;
    FKeywords: array of string;
    FExtensions: array of string;
    FTypes: array of TMNoteMultiArmType;
    FObjects: array of TMNoteMultiArmObject;
    FFunctions: TMNoteMultiArmMemberArray;
    FSnippets: array of TMNoteMultiArmSnippet;
    FCameraNames: TStringList;
    FAreaNames: TStringList;
    FObjectNames: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetDynamicNames(ACameras, AAreas, AObjects: TStrings);
    procedure Clear;
    function LoadFromJSON(const AJsonText, ASourcePath: string;
      out AError: string): Boolean;
    function LoadFromFile(const AFileName: string; out AError: string): Boolean;
    procedure LoadEmbeddedFallback(const AWarningReason: string = '');
    procedure LoadBestAvailable(const AConfigDirOverride: string = '';
      const AAppDirOverride: string = '');

    function KeywordCount: Integer;
    function KeywordAt(AIndex: Integer): string;
    function TypeCount: Integer;
    function TypeAt(AIndex: Integer): TMNoteMultiArmType;
    function ObjectCount: Integer;
    function ObjectAt(AIndex: Integer): TMNoteMultiArmObject;
    function FunctionCount: Integer;
    function FunctionAt(AIndex: Integer): TMNoteMultiArmMember;
    function SnippetCount: Integer;
    function SnippetAt(AIndex: Integer): TMNoteMultiArmSnippet;

    function FindObject(const AName: string;
      out AObj: TMNoteMultiArmObject): Boolean;
    function FindType(const AName: string;
      out AType: TMNoteMultiArmType): Boolean;
    function FindFunction(const AName: string;
      out AFunc: TMNoteMultiArmMember): Boolean;
    function IsMultiArmObject(const AName: string): Boolean;
    function IsMultiArmType(const AName: string): Boolean;

    property LanguageVersion: string read FLanguageVersion;
    property SourcePath: string read FSourcePath;
    property StatusWarning: string read FStatusWarning;
    property IsEmbeddedFallback: Boolean read FIsEmbeddedFallback;
    property CameraNames: TStringList read FCameraNames;
    property AreaNames: TStringList read FAreaNames;
    property ObjectNames: TStringList read FObjectNames;
  end;

const
  MULTIARM_LANGUAGE_FILENAME = 'multiarm_linguagem.json';
  EMBEDDED_MULTIARM_LANG_JSON =
    '{  "format" : "MultiArm.Language",  "schema_version" : 1,  "language_version" : "0.2",  "extensions"' +
    ' : [    ".mpas"  ],  "keywords" : [    "and",    "array",    "begin",    "break",    "case",    "chr' +
    '",    "const",    "continue",    "div",    "do",    "downto",    "else",    "end",    "except",    "' +
    'exit",    "false",    "finally",    "for",    "forward",    "function",    "if",    "in",    "mod", ' +
    '   "nil",    "not",    "of",    "or",    "ord",    "out",    "procedure",    "program",    "record",' +
    '    "repeat",    "set",    "shl",    "shr",    "then",    "to",    "true",    "try",    "type",    "' +
    'until",    "var",    "while",    "with",    "xor"  ],  "types" : [    {      "name" : "Integer",    ' +
    '  "kind" : "basic",      "help" : "Numero inteiro."    },    {      "name" : "Int64",      "kind" : ' +
    '"basic",      "help" : "Numero inteiro grande."    },    {      "name" : "Double",      "kind" : "ba' +
    'sic",      "help" : "Numero com casas decimais."    },    {      "name" : "Boolean",      "kind" : "' +
    'basic",      "help" : "True ou False."    },    {      "name" : "string",      "kind" : "basic",    ' +
    '  "help" : "Texto."    },    {      "name" : "Char",      "kind" : "basic",      "help" : "Uma letra' +
    '."    },    {      "name" : "Byte",      "kind" : "basic",      "help" : "Numero de 0 a 255."    }, ' +
    '   {      "name" : "TObjeto",      "kind" : "record",      "help" : "Objeto detectado pela visao (Id' +
    ', Nome, X, Y, Z, Angulo, Largura, Comprimento, Altura, Confianca, Duvidoso).",      "fields" : [    ' +
    '    {          "name" : "Id",          "type" : "Integer",          "help" : "Numero do objeto nesta' +
    ' imagem."        },        {          "name" : "Nome",          "type" : "string",          "help" :' +
    ' "Nome ensinado; vazio = desconhecido."        },        {          "name" : "X",          "type" : ' +
    '"Double",          "help" : "Centro em X, mm na base do robo."        },        {          "name" : ' +
    '"Y",          "type" : "Double",          "help" : "Centro em Y, mm na base do robo."        },     ' +
    '   {          "name" : "Z",          "type" : "Double",          "help" : "Topo do objeto, mm acima ' +
    'da mesa."        },        {          "name" : "Angulo",          "type" : "Double",          "help"' +
    ' : "Direcao do lado maior, em graus."        },        {          "name" : "Largura",          "type' +
    '" : "Double",          "help" : "Lado menor, em mm."        },        {          "name" : "Comprimen' +
    'to",          "type" : "Double",          "help" : "Lado maior, em mm."        },        {          ' +
    '"name" : "Altura",          "type" : "Double",          "help" : "Altura, em mm."        },        {' +
    '          "name" : "Confianca",          "type" : "Double",          "help" : "De 0 a 100."        }' +
    ',        {          "name" : "Duvidoso",          "type" : "Boolean",          "help" : "Encostado e' +
    'm outro ou cortado pela borda."        }      ]    },    {      "name" : "TObjetos",      "kind" : "' +
    'array",      "help" : "Lista de objetos detectados (array of TObjeto).",      "element" : "TObjeto" ' +
    '   },    {      "name" : "TLugar",      "kind" : "record",      "help" : "Posicao livre calculada em' +
    ' uma area (Id, Area, X, Y, Livre).",      "fields" : [        {          "name" : "Id",          "ty' +
    'pe" : "Integer",          "help" : "Numero do lugar."        },        {          "name" : "Area",  ' +
    '        "type" : "string",          "help" : "Area onde o lugar fica."        },        {          "' +
    'name" : "X",          "type" : "Double",          "help" : "Centro em X, mm."        },        {    ' +
    '      "name" : "Y",          "type" : "Double",          "help" : "Centro em Y, mm."        },      ' +
    '  {          "name" : "Livre",          "type" : "Boolean",          "help" : "Falso = a area esta c' +
    'heia."        }      ]    },    {      "name" : "TTrajetoria",      "kind" : "record",      "help" :' +
    ' "Trajetoria calculada sem mover o robo (Id, X, Y, Z, Valida, Erro, Motivo).",      "fields" : [    ' +
    '    {          "name" : "Id",          "type" : "Integer",          "help" : "Numero da trajetoria."' +
    '        },        {          "name" : "X",          "type" : "Double",          "help" : "Destino em' +
    ' X, mm."        },        {          "name" : "Y",          "type" : "Double",          "help" : "De' +
    'stino em Y, mm."        },        {          "name" : "Z",          "type" : "Double",          "hel' +
    'p" : "Destino em Z, mm."        },        {          "name" : "Valida",          "type" : "Boolean",' +
    '          "help" : "Verdadeiro = pode ser seguida."        },        {          "name" : "Erro",    ' +
    '      "type" : "Double",          "help" : "Erro de posicao previsto, em mm."        },        {    ' +
    '      "name" : "Motivo",          "type" : "string",          "help" : "Por que nao e valida."      ' +
    '  }      ]    }  ],  "objects" : [    {      "name" : "Robo",      "type" : "TRobo",      "help" : "' +
    'O braco: movimentos, velocidade e posicao atual.",      "members" : [        {          "name" : "Ve' +
    'locidade",          "kind" : "procedure",          "signature" : "Velocidade(Pct: Double)",         ' +
    ' "help" : "Velocidade dos proximos movimentos, 1 a 100."        },        {          "name" : "Mover' +
    'Para",          "kind" : "procedure",          "signature" : "MoverPara(X, Y, Z: Double)",          ' +
    '"help" : "Vai direto ao ponto, em mm na base do robo."        },        {          "name" : "MoverJu' +
    'nta",          "kind" : "procedure",          "signature" : "MoverJunta(Junta: Integer; Valor: Doubl' +
    'e)",          "help" : "Move uma junta do braco; 90 = centro. Junta reta: mm."        },        {   ' +
    '       "name" : "MoverJuntas",          "kind" : "procedure",          "signature" : "MoverJuntas(co' +
    'nst Valores: array of Double)",          "help" : "Move todas as juntas do perfil juntas; a esteira,' +
    ' se houver, vem primeiro, em mm."        },        {          "name" : "Calcular",          "kind" :' +
    ' "function",          "signature" : "Calcular(X, Y, Z, AlturaSegura: Double): TTrajetoria",         ' +
    ' "help" : "Calcula o caminho passando pela altura segura; nao move."        },        {          "na' +
    'me" : "Seguir",          "kind" : "procedure",          "signature" : "Seguir(const T: TTrajetoria)"' +
    ',          "help" : "Executa a trajetoria calculada."        },        {          "name" : "Inicio",' +
    '          "kind" : "procedure",          "signature" : "Inicio",          "help" : "Posicao inicial ' +
    'do perfil."        },        {          "name" : "X",          "kind" : "function",          "signat' +
    'ure" : "X: Double",          "help" : "Posicao atual em X, mm."        },        {          "name" :' +
    ' "Y",          "kind" : "function",          "signature" : "Y: Double",          "help" : "Posicao a' +
    'tual em Y, mm."        },        {          "name" : "Z",          "kind" : "function",          "si' +
    'gnature" : "Z: Double",          "help" : "Posicao atual em Z, mm."        },        {          "nam' +
    'e" : "Comando",          "kind" : "procedure",          "signature" : "Comando(const Linha: string)"' +
    ',          "help" : "Uma linha do padrao de comandos ou um comando do usuario."        }      ]    }' +
    ',    {      "name" : "Garra",      "type" : "TGarra",      "help" : "A garra do braco.",      "membe' +
    'rs" : [        {          "name" : "Abrir",          "kind" : "procedure",          "signature" : "A' +
    'brir",          "help" : "Abre a garra."        },        {          "name" : "Fechar",          "ki' +
    'nd" : "procedure",          "signature" : "Fechar",          "help" : "Fecha a garra."        },    ' +
    '    {          "name" : "Posicionar",          "kind" : "procedure",          "signature" : "Posicio' +
    'nar(Pct: Double)",          "help" : "0 = aberta, 100 = fechada."        }      ]    },    {      "n' +
    'ame" : "Esteira",      "type" : "TEsteira",      "help" : "A esteira onde o braco anda, se houver.",' +
    '      "members" : [        {          "name" : "MoverPara",          "kind" : "procedure",          ' +
    '"signature" : "MoverPara(Mm: Double)",          "help" : "Posicao da esteira, em mm."        },     ' +
    '   {          "name" : "Posicao",          "kind" : "function",          "signature" : "Posicao: Dou' +
    'ble",          "help" : "Posicao atual da esteira, em mm."        }      ]    },    {      "name" : ' +
    '"Camera",      "type" : "TCamera",      "help" : "Selecao e captura de imagem da camera.",      "mem' +
    'bers" : [        {          "name" : "Usar",          "kind" : "procedure",          "signature" : "' +
    'Usar(const Nome: string)",          "help" : "Seleciona uma camera cadastrada com sua calibracao."  ' +
    '      },        {          "name" : "Capturar",          "kind" : "function",          "signature" :' +
    ' "Capturar: Boolean",          "help" : "Tira uma imagem nova da camera selecionada."        }      ' +
    ']    },    {      "name" : "Visao",      "type" : "TVisao",      "help" : "Deteccao de objetos na me' +
    'sa pela camera.",      "members" : [        {          "name" : "Detectar",          "kind" : "funct' +
    'ion",          "signature" : "Detectar(const Objeto, Area: string): TObjetos",          "help" : "Pr' +
    'ocura um objeto ensinado dentro da area."        },        {          "name" : "DetectarTodos",     ' +
    '     "kind" : "function",          "signature" : "DetectarTodos(const Area: string; Altura: Double):' +
    ' TObjetos",          "help" : "Acha qualquer objeto dentro da area; Altura vale sem profundidade."  ' +
    '      },        {          "name" : "Ignorar",          "kind" : "procedure",          "signature" :' +
    ' "Ignorar(const Objeto: TObjeto; const Motivo: string)",          "help" : "Nao oferece mais este ob' +
    'jeto nesta execucao."        }      ]    },    {      "name" : "Areas",      "type" : "TAreas",     ' +
    ' "help" : "Areas de trabalho e lugares livres na mesa.",      "members" : [        {          "name"' +
    ' : "Definir",          "kind" : "procedure",          "signature" : "Definir(const Nome: string; con' +
    'st Pontos: array of Double)",          "help" : "Cria ou atualiza uma area em mm com 3 pontos ou mai' +
    's."        },        {          "name" : "LugarLivre",          "kind" : "function",          "signa' +
    'ture" : "LugarLivre(const Area: string; const Objeto: TObjeto; Folga: Double): TLugar",          "he' +
    'lp" : "Acha um lugar livre dentro da area."        },        {          "name" : "Ocupar",          ' +
    '"kind" : "procedure",          "signature" : "Ocupar(const Lugar: TLugar)",          "help" : "Marca' +
    ' o lugar como ocupado."        },        {          "name" : "Limpar",          "kind" : "procedure"' +
    ',          "signature" : "Limpar(const Area: string)",          "help" : "Esquece os lugares ocupado' +
    's na area."        }      ]    }  ],  "functions" : [    {      "name" : "Registrar",      "kind" : ' +
    '"procedure",      "signature" : "Registrar(const Texto: string)",      "help" : "Escreve no registro' +
    '."    },    {      "name" : "Esperar",      "kind" : "procedure",      "signature" : "Esperar(Ms: Do' +
    'uble)",      "help" : "Espera em milissegundos."    },    {      "name" : "Perguntar",      "kind" :' +
    ' "function",      "signature" : "Perguntar(const Texto: string): Boolean",      "help" : "Pergunta S' +
    'im ou Nao ao operador."    },    {      "name" : "Falhar",      "kind" : "procedure",      "signatur' +
    'e" : "Falhar(const Texto: string)",      "help" : "Gera um erro, que try..except pode tratar."    },' +
    '    {      "name" : "MotivoDoErro",      "kind" : "function",      "signature" : "MotivoDoErro: stri' +
    'ng",      "help" : "Dentro do except: por que o comando falhou."    },    {      "name" : "Format", ' +
    '     "kind" : "function",      "signature" : "Format(const Texto: string; const Valores: array of co' +
    'nst): string",      "help" : "Monta um texto com valores."    },    {      "name" : "IntToStr",     ' +
    ' "kind" : "function",      "signature" : "IntToStr(I: Int64): string",      "help" : "Numero inteiro' +
    ' para texto."    },    {      "name" : "StrToInt",      "kind" : "function",      "signature" : "Str' +
    'ToInt(S: string): Integer",      "help" : "Texto para numero inteiro; erro se nao for numero."    },' +
    '    {      "name" : "StrToIntDef",      "kind" : "function",      "signature" : "StrToIntDef(S: stri' +
    'ng; Def: Integer): Integer",      "help" : "Texto para inteiro, ou Def se nao for numero."    },    ' +
    '{      "name" : "FloatToStr",      "kind" : "function",      "signature" : "FloatToStr(E: Extended):' +
    ' string",      "help" : "Numero com casas decimais para texto."    },    {      "name" : "StrToFloat' +
    '",      "kind" : "function",      "signature" : "StrToFloat(S: string): Extended",      "help" : "Te' +
    'xto para numero com casas decimais."    },    {      "name" : "StrToInt64",      "kind" : "function"' +
    ',      "signature" : "StrToInt64(S: string): Int64",      "help" : "Texto para inteiro grande."    }' +
    ',    {      "name" : "StrToInt64Def",      "kind" : "function",      "signature" : "StrToInt64Def(S:' +
    ' string; Def: Int64): Int64",      "help" : "Texto para inteiro grande, ou Def."    },    {      "na' +
    'me" : "Int64ToStr",      "kind" : "function",      "signature" : "Int64ToStr(I: Int64): string",    ' +
    '  "help" : "Inteiro grande para texto."    },    {      "name" : "Copy",      "kind" : "function",  ' +
    '    "signature" : "Copy(S: string; Inicio, Quantos: Integer): string",      "help" : "Parte de um te' +
    'xto; o primeiro e 1."    },    {      "name" : "Pos",      "kind" : "function",      "signature" : "' +
    'Pos(Parte, S: string): Integer",      "help" : "Onde Parte aparece em S; 0 = nao aparece."    },    ' +
    '{      "name" : "Delete",      "kind" : "procedure",      "signature" : "Delete(var S: string; Inici' +
    'o, Quantos: Integer)",      "help" : "Apaga parte de um texto."    },    {      "name" : "Insert",  ' +
    '    "kind" : "procedure",      "signature" : "Insert(Parte: string; var S: string; Inicio: Integer)"' +
    ',      "help" : "Insere Parte em um texto."    },    {      "name" : "Length",      "kind" : "functi' +
    'on",      "signature" : "Length(S: string): Integer",      "help" : "Tamanho de um texto. Para matri' +
    'z, use GetArrayLength."    },    {      "name" : "SetLength",      "kind" : "procedure",      "signa' +
    'ture" : "SetLength(var S: string; Tamanho: Integer)",      "help" : "Muda o tamanho de um texto. Par' +
    'a matriz, use SetArrayLength."    },    {      "name" : "GetArrayLength",      "kind" : "function", ' +
    '     "signature" : "GetArrayLength(Matriz): Integer",      "help" : "Quantos itens a matriz tem."   ' +
    ' },    {      "name" : "SetArrayLength",      "kind" : "procedure",      "signature" : "SetArrayLeng' +
    'th(var Matriz; Quantos: Integer)",      "help" : "Muda quantos itens a matriz tem."    },    {      ' +
    '"name" : "UpperCase",      "kind" : "function",      "signature" : "UpperCase(S: string): string",  ' +
    '    "help" : "Texto em maiusculas."    },    {      "name" : "LowerCase",      "kind" : "function", ' +
    '     "signature" : "LowerCase(S: string): string",      "help" : "Texto em minusculas."    },    {  ' +
    '    "name" : "AnsiUpperCase",      "kind" : "function",      "signature" : "AnsiUpperCase(S: string)' +
    ': string",      "help" : "Texto em maiusculas, com acentos."    },    {      "name" : "AnsiLowerCase' +
    '",      "kind" : "function",      "signature" : "AnsiLowerCase(S: string): string",      "help" : "T' +
    'exto em minusculas, com acentos."    },    {      "name" : "Trim",      "kind" : "function",      "s' +
    'ignature" : "Trim(S: string): string",      "help" : "Tira espacos do comeco e do fim."    },    {  ' +
    '    "name" : "StringOfChar",      "kind" : "function",      "signature" : "StringOfChar(C: Char; Qua' +
    'ntos: Integer): string",      "help" : "Repete uma letra."    },    {      "name" : "Sin",      "kin' +
    'd" : "function",      "signature" : "Sin(E: Extended): Extended",      "help" : "Seno, em radianos."' +
    '    },    {      "name" : "Cos",      "kind" : "function",      "signature" : "Cos(E: Extended): Ext' +
    'ended",      "help" : "Cosseno, em radianos."    },    {      "name" : "Sqrt",      "kind" : "functi' +
    'on",      "signature" : "Sqrt(E: Extended): Extended",      "help" : "Raiz quadrada."    },    {    ' +
    '  "name" : "Round",      "kind" : "function",      "signature" : "Round(E: Extended): Integer",     ' +
    ' "help" : "Arredonda para o inteiro mais proximo."    },    {      "name" : "Trunc",      "kind" : "' +
    'function",      "signature" : "Trunc(E: Extended): Integer",      "help" : "Tira as casas decimais."' +
    '    },    {      "name" : "Int",      "kind" : "function",      "signature" : "Int(E: Extended): Ext' +
    'ended",      "help" : "Parte inteira, ainda como numero decimal."    },    {      "name" : "Abs",   ' +
    '   "kind" : "function",      "signature" : "Abs(E: Extended): Extended",      "help" : "Valor sem si' +
    'nal."    },    {      "name" : "Pi",      "kind" : "function",      "signature" : "Pi: Extended",   ' +
    '   "help" : "3,14159..."    },    {      "name" : "Inc",      "kind" : "procedure",      "signature"' +
    ' : "Inc(var X)",      "help" : "Soma 1."    },    {      "name" : "Dec",      "kind" : "procedure", ' +
    '     "signature" : "Dec(var X)",      "help" : "Subtrai 1."    },    {      "name" : "Include",     ' +
    ' "kind" : "procedure",      "signature" : "Include(var Conjunto; Item)",      "help" : "Poe um item ' +
    'no conjunto."    },    {      "name" : "Exclude",      "kind" : "procedure",      "signature" : "Exc' +
    'lude(var Conjunto; Item)",      "help" : "Tira um item do conjunto."    },    {      "name" : "Low",' +
    '      "kind" : "function",      "signature" : "Low(X): Int64",      "help" : "Menor indice ou valor.' +
    '"    },    {      "name" : "High",      "kind" : "function",      "signature" : "High(X): Int64",   ' +
    '   "help" : "Maior indice ou valor."    },    {      "name" : "PadL",      "kind" : "function",     ' +
    ' "signature" : "PadL(S: string; Tamanho: Integer): string",      "help" : "Completa com espacos a es' +
    'querda."    }  ],  "snippets" : [    {      "name" : "programa",      "text" : "program Novo;\nbegin' +
    '\n  Robo.Velocidade(30);\n  Robo.Inicio;\n  Garra.Abrir;\nend.\n",      "help" : "Programa vazio, co' +
    'mecando da posicao inicial."    },    {      "name" : "pegar",      "text" : "Garra.Abrir;\nRobo.Mov' +
    'erPara(X, Y, ZAlto);\nRobo.MoverPara(X, Y, ZBaixo);\nGarra.Fechar;\nEsperar(300);\nRobo.MoverPara(X,' +
    ' Y, ZAlto);\n",      "help" : "Desce, fecha a garra e sobe. Troque X, Y e as alturas."    },    {   ' +
    '   "name" : "tentar",      "text" : "try\n  Robo.MoverPara(X, Y, Z);\nexcept\n  Registrar(''Nao deu:' +
    ' '' + MotivoDoErro);\nend;\n",      "help" : "Trata um comando recusado sem parar o programa."    },' +
    '    {      "name" : "repetir",      "text" : "for I := 1 to 10 do\nbegin\n  Registrar(''Volta '' + I' +
    'ntToStr(I));\nend;\n",      "help" : "Repete um numero certo de vezes."    }  ]}';

function MNoteMultiArmLanguage: TMNoteMultiArmLanguageSpec;
function MultiArmSuiteConfigDir: string;

implementation

uses
  fpjson, jsonparser;

var
  GMultiArmLanguage: TMNoteMultiArmLanguageSpec = nil;

function MultiArmSuiteConfigDir: string;
var
  EnvDir, BaseDir: string;
begin
  EnvDir := Trim(GetEnvironmentVariable('MULTISUITE_CONFIG_DIR'));
  if EnvDir <> '' then
    Exit(ExcludeTrailingPathDelimiter(EnvDir));
  {$IFDEF WINDOWS}
  BaseDir := Trim(GetEnvironmentVariable('LOCALAPPDATA'));
  if BaseDir = '' then
    BaseDir := ExcludeTrailingPathDelimiter(GetUserDir);
  Result := IncludeTrailingPathDelimiter(BaseDir) + 'Maurinsoft' + PathDelim + 'MultiSuite';
  {$ELSE}
  BaseDir := Trim(GetEnvironmentVariable('XDG_CONFIG_HOME'));
  if BaseDir = '' then
    BaseDir := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(GetUserDir)) + '.config';
  Result := IncludeTrailingPathDelimiter(BaseDir) + 'Maurinsoft' + PathDelim + 'MultiSuite';
  {$ENDIF}
end;

function ReadFileUTF8(const AFileName: string): string;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.LoadFromFile(AFileName);
    Result := SL.Text;
  finally
    SL.Free;
  end;
end;

function ParseMemberArray(AJsonArr: TJSONArray;
  out AMembers: TMNoteMultiArmMemberArray; out AError: string): Boolean;
var
  I, N: Integer;
  ItemObj: TJSONObject;
  TypeNameStr, SigStr: string;
begin
  Result := True;
  AError := '';
  SetLength(AMembers, 0);
  if AJsonArr = nil then Exit;

  SetLength(AMembers, AJsonArr.Count);
  N := 0;
  for I := 0 to AJsonArr.Count - 1 do
  begin
    if not (AJsonArr.Items[I] is TJSONObject) then
    begin
      AError := 'Item de membro não é objeto JSON.';
      SetLength(AMembers, 0);
      Exit(False);
    end;
    ItemObj := TJSONObject(AJsonArr.Items[I]);
    if (ItemObj.Find('name') = nil) or (ItemObj.Find('name').JSONType <> jtString) then
    begin
      AError := 'Membro sem nome válido.';
      SetLength(AMembers, 0);
      Exit(False);
    end;
    AMembers[N].Name := Trim(ItemObj.Find('name').AsString);
    if AMembers[N].Name = '' then Continue;
    AMembers[N].Kind := Trim(ItemObj.Get('kind', 'procedure'));
    SigStr := Trim(ItemObj.Get('signature', ''));
    TypeNameStr := Trim(ItemObj.Get('type', ''));
    if SigStr <> '' then
      AMembers[N].Signature := SigStr
    else if TypeNameStr <> '' then
      AMembers[N].Signature := AMembers[N].Name + ': ' + TypeNameStr
    else
      AMembers[N].Signature := AMembers[N].Name;
    AMembers[N].Help := Trim(ItemObj.Get('help', ''));
    Inc(N);
  end;
  SetLength(AMembers, N);
end;

constructor TMNoteMultiArmLanguageSpec.Create;
begin
  inherited Create;
  FCameraNames := TStringList.Create;
  FAreaNames := TStringList.Create;
  FObjectNames := TStringList.Create;
  Clear;
end;

destructor TMNoteMultiArmLanguageSpec.Destroy;
begin
  FCameraNames.Free;
  FAreaNames.Free;
  FObjectNames.Free;
  inherited Destroy;
end;

procedure TMNoteMultiArmLanguageSpec.SetDynamicNames(ACameras, AAreas,
  AObjects: TStrings);
begin
  FCameraNames.Clear;
  if ACameras <> nil then FCameraNames.AddStrings(ACameras);
  FAreaNames.Clear;
  if AAreas <> nil then FAreaNames.AddStrings(AAreas);
  FObjectNames.Clear;
  if AObjects <> nil then FObjectNames.AddStrings(AObjects);
end;

procedure TMNoteMultiArmLanguageSpec.Clear;
begin
  FLanguageVersion := '';
  FSourcePath := '';
  FStatusWarning := '';
  FIsEmbeddedFallback := False;
  SetLength(FKeywords, 0);
  SetLength(FExtensions, 0);
  SetLength(FTypes, 0);
  SetLength(FObjects, 0);
  SetLength(FFunctions, 0);
  SetLength(FSnippets, 0);
end;

function TMNoteMultiArmLanguageSpec.LoadFromJSON(const AJsonText,
  ASourcePath: string; out AError: string): Boolean;
var
  Data, Node, SubNode: TJSONData;
  Root, ObjItem: TJSONObject;
  Arr, SubArr: TJSONArray;
  I, N: Integer;
  Fmt: string;
  SchemaVer: Integer;
begin
  Result := False;
  AError := '';
  Data := nil;
  try
    try
      Data := GetJSON(AJsonText);
    except
      on E: Exception do
      begin
        AError := 'JSON inválido: ' + E.Message;
        Exit;
      end;
    end;
    if not (Data is TJSONObject) then
    begin
      AError := 'Raiz JSON não é objeto.';
      Exit;
    end;
    Root := TJSONObject(Data);
    Fmt := Root.Get('format', '');
    if Fmt <> 'MultiArm.Language' then
    begin
      AError := 'Formato inesperado: "' + Fmt + '".';
      Exit;
    end;
    SchemaVer := Root.Get('schema_version', 0);
    if SchemaVer <> 1 then
    begin
      AError := 'schema_version incompatível: ' + IntToStr(SchemaVer) + '.';
      Exit;
    end;

    Node := Root.Find('objects');
    if not (Node is TJSONArray) or (TJSONArray(Node).Count = 0) then
    begin
      AError := 'Campo "objects" ausente, inválido ou vazio.';
      Exit;
    end;

    Clear;
    FLanguageVersion := Trim(Root.Get('language_version', '0.1'));
    FSourcePath := ASourcePath;

    Node := Root.Find('extensions');
    if Node <> nil then
    begin
      if not (Node is TJSONArray) then
      begin
        AError := 'Campo "extensions" não é vetor.';
        Clear; Exit;
      end;
      Arr := TJSONArray(Node);
      SetLength(FExtensions, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        if Arr.Items[I].JSONType <> jtString then
        begin
          AError := 'Item de "extensions" não é texto.';
          Clear; Exit;
        end;
        FExtensions[I] := Trim(Arr.Items[I].AsString);
      end;
    end;

    Node := Root.Find('keywords');
    if Node <> nil then
    begin
      if not (Node is TJSONArray) then
      begin
        AError := 'Campo "keywords" não é vetor.';
        Clear; Exit;
      end;
      Arr := TJSONArray(Node);
      SetLength(FKeywords, Arr.Count);
      N := 0;
      for I := 0 to Arr.Count - 1 do
      begin
        if Arr.Items[I].JSONType <> jtString then
        begin
          AError := 'Item de "keywords" não é texto.';
          Clear; Exit;
        end;
        if Trim(Arr.Items[I].AsString) <> '' then
        begin
          FKeywords[N] := Trim(Arr.Items[I].AsString);
          Inc(N);
        end;
      end;
      SetLength(FKeywords, N);
    end;

    Node := Root.Find('types');
    if Node <> nil then
    begin
      if not (Node is TJSONArray) then
      begin
        AError := 'Campo "types" não é vetor.';
        Clear; Exit;
      end;
      Arr := TJSONArray(Node);
      SetLength(FTypes, Arr.Count);
      N := 0;
      for I := 0 to Arr.Count - 1 do
      begin
        if not (Arr.Items[I] is TJSONObject) then
        begin
          AError := 'Item de "types" não é objeto.';
          Clear; Exit;
        end;
        ObjItem := TJSONObject(Arr.Items[I]);
        FTypes[N].Name := Trim(ObjItem.Get('name', ''));
        if FTypes[N].Name = '' then Continue;
        FTypes[N].Kind := Trim(ObjItem.Get('kind', 'basic'));
        FTypes[N].ElementType := Trim(ObjItem.Get('element', ''));
        FTypes[N].Help := Trim(ObjItem.Get('help', ''));
        SubNode := ObjItem.Find('fields');
        if SubNode <> nil then
        begin
          if not (SubNode is TJSONArray) then
          begin
            AError := 'Campo "fields" de tipo não é vetor.';
            Clear; Exit;
          end;
          SubArr := TJSONArray(SubNode);
        end
        else
          SubArr := nil;
        if not ParseMemberArray(SubArr, FTypes[N].Fields, AError) then
        begin
          Clear; Exit;
        end;
        Inc(N);
      end;
      SetLength(FTypes, N);
    end;

    Arr := TJSONArray(Root.Find('objects'));
    SetLength(FObjects, Arr.Count);
    N := 0;
    for I := 0 to Arr.Count - 1 do
    begin
      if not (Arr.Items[I] is TJSONObject) then
      begin
        AError := 'Item de "objects" não é objeto.';
        Clear; Exit;
      end;
      ObjItem := TJSONObject(Arr.Items[I]);
      FObjects[N].Name := Trim(ObjItem.Get('name', ''));
      if FObjects[N].Name = '' then Continue;
      FObjects[N].TypeName := Trim(ObjItem.Get('type', ''));
      FObjects[N].Help := Trim(ObjItem.Get('help', ''));
      SubNode := ObjItem.Find('members');
      if SubNode <> nil then
      begin
        if not (SubNode is TJSONArray) then
        begin
          AError := 'Campo "members" de objeto não é vetor.';
          Clear; Exit;
        end;
        SubArr := TJSONArray(SubNode);
      end
      else
        SubArr := nil;
      if not ParseMemberArray(SubArr, FObjects[N].Members, AError) then
      begin
        Clear; Exit;
      end;
      Inc(N);
    end;
    SetLength(FObjects, N);
    if Length(FObjects) = 0 then
    begin
      AError := 'Nenhum objeto válido em "objects".';
      Clear; Exit;
    end;

    Node := Root.Find('functions');
    if Node <> nil then
    begin
      if not (Node is TJSONArray) then
      begin
        AError := 'Campo "functions" não é vetor.';
        Clear; Exit;
      end;
      if not ParseMemberArray(TJSONArray(Node), FFunctions, AError) then
      begin
        Clear; Exit;
      end;
    end;

    Node := Root.Find('snippets');
    if Node <> nil then
    begin
      if not (Node is TJSONArray) then
      begin
        AError := 'Campo "snippets" não é vetor.';
        Clear; Exit;
      end;
      Arr := TJSONArray(Node);
      SetLength(FSnippets, Arr.Count);
      N := 0;
      for I := 0 to Arr.Count - 1 do
      begin
        if not (Arr.Items[I] is TJSONObject) then
        begin
          AError := 'Item de "snippets" não é objeto.';
          Clear; Exit;
        end;
        ObjItem := TJSONObject(Arr.Items[I]);
        FSnippets[N].Name := Trim(ObjItem.Get('name', ''));
        if FSnippets[N].Name = '' then Continue;
        FSnippets[N].Text := ObjItem.Get('text', '');
        FSnippets[N].Help := Trim(ObjItem.Get('help', ''));
        Inc(N);
      end;
      SetLength(FSnippets, N);
    end;

    Result := True;
  finally
    Data.Free;
  end;
end;

function TMNoteMultiArmLanguageSpec.LoadFromFile(const AFileName: string;
  out AError: string): Boolean;
var
  Content: string;
begin
  Result := False;
  AError := '';
  if not FileExists(AFileName) then
  begin
    AError := 'Arquivo não encontrado: ' + AFileName;
    Exit;
  end;
  try
    Content := ReadFileUTF8(AFileName);
  except
    on E: Exception do
    begin
      AError := 'Erro ao ler ' + AFileName + ': ' + E.Message;
      Exit;
    end;
  end;
  Result := LoadFromJSON(Content, AFileName, AError);
end;

procedure TMNoteMultiArmLanguageSpec.LoadEmbeddedFallback(
  const AWarningReason: string);
var
  Err: string;
begin
  if LoadFromJSON(EMBEDDED_MULTIARM_LANG_JSON, 'embedded', Err) then
  begin
    FIsEmbeddedFallback := True;
    if AWarningReason <> '' then
      FStatusWarning := Format('%s Usando cópia embutida (language_version=%s).',
        [AWarningReason, FLanguageVersion])
    else
      FStatusWarning := Format('Usando cópia embutida de %s (language_version=%s).',
        [MULTIARM_LANGUAGE_FILENAME, FLanguageVersion]);
  end
  else
  begin
    FIsEmbeddedFallback := True;
    FStatusWarning := 'Falha ao carregar especificação MultiArm embutida: ' + Err;
  end;
end;

procedure TMNoteMultiArmLanguageSpec.LoadBestAvailable(
  const AConfigDirOverride: string; const AAppDirOverride: string);
var
  Candidates: array of string;
  ConfigDir, AppDir, Err, FirstWarning: string;
  I: Integer;
begin
  ConfigDir := Trim(AConfigDirOverride);
  if ConfigDir = '' then
    ConfigDir := MultiArmSuiteConfigDir;
  AppDir := Trim(AAppDirOverride);
  if AppDir = '' then
    AppDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));

  SetLength(Candidates, 0);
  if ConfigDir <> '' then
  begin
    SetLength(Candidates, Length(Candidates) + 1);
    Candidates[High(Candidates)] := IncludeTrailingPathDelimiter(ConfigDir) +
      MULTIARM_LANGUAGE_FILENAME;
  end;
  if AppDir <> '' then
  begin
    SetLength(Candidates, Length(Candidates) + 1);
    Candidates[High(Candidates)] := IncludeTrailingPathDelimiter(AppDir) +
      MULTIARM_LANGUAGE_FILENAME;
  end;

  FirstWarning := '';
  for I := 0 to High(Candidates) do
  begin
    if FileExists(Candidates[I]) then
    begin
      if LoadFromFile(Candidates[I], Err) then
      begin
        FIsEmbeddedFallback := False;
        FStatusWarning := '';
        Exit;
      end
      else if FirstWarning = '' then
        FirstWarning := Format('Arquivo inválido (%s): %s', [Candidates[I], Err]);
    end;
  end;

  if FirstWarning = '' then
    FirstWarning := Format('%s não encontrado na pasta de configuração nem na pasta de instalação.',
      [MULTIARM_LANGUAGE_FILENAME]);
  LoadEmbeddedFallback(FirstWarning);
end;

function TMNoteMultiArmLanguageSpec.KeywordCount: Integer;
begin
  Result := Length(FKeywords);
end;

function TMNoteMultiArmLanguageSpec.KeywordAt(AIndex: Integer): string;
begin
  Result := FKeywords[AIndex];
end;

function TMNoteMultiArmLanguageSpec.TypeCount: Integer;
begin
  Result := Length(FTypes);
end;

function TMNoteMultiArmLanguageSpec.TypeAt(AIndex: Integer): TMNoteMultiArmType;
begin
  Result := FTypes[AIndex];
end;

function TMNoteMultiArmLanguageSpec.ObjectCount: Integer;
begin
  Result := Length(FObjects);
end;

function TMNoteMultiArmLanguageSpec.ObjectAt(AIndex: Integer): TMNoteMultiArmObject;
begin
  Result := FObjects[AIndex];
end;

function TMNoteMultiArmLanguageSpec.FunctionCount: Integer;
begin
  Result := Length(FFunctions);
end;

function TMNoteMultiArmLanguageSpec.FunctionAt(AIndex: Integer): TMNoteMultiArmMember;
begin
  Result := FFunctions[AIndex];
end;

function TMNoteMultiArmLanguageSpec.SnippetCount: Integer;
begin
  Result := Length(FSnippets);
end;

function TMNoteMultiArmLanguageSpec.SnippetAt(AIndex: Integer): TMNoteMultiArmSnippet;
begin
  Result := FSnippets[AIndex];
end;

function TMNoteMultiArmLanguageSpec.FindObject(const AName: string;
  out AObj: TMNoteMultiArmObject): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FObjects) do
    if SameText(FObjects[I].Name, AName) then
    begin
      AObj := FObjects[I];
      Exit(True);
    end;
  Result := False;
end;

function TMNoteMultiArmLanguageSpec.FindType(const AName: string;
  out AType: TMNoteMultiArmType): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FTypes) do
    if SameText(FTypes[I].Name, AName) then
    begin
      AType := FTypes[I];
      Exit(True);
    end;
  Result := False;
end;

function TMNoteMultiArmLanguageSpec.FindFunction(const AName: string;
  out AFunc: TMNoteMultiArmMember): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FFunctions) do
    if SameText(FFunctions[I].Name, AName) then
    begin
      AFunc := FFunctions[I];
      Exit(True);
    end;
  Result := False;
end;

function TMNoteMultiArmLanguageSpec.IsMultiArmObject(const AName: string): Boolean;
var
  Obj: TMNoteMultiArmObject;
begin
  Result := FindObject(AName, Obj);
end;

function TMNoteMultiArmLanguageSpec.IsMultiArmType(const AName: string): Boolean;
var
  Typ: TMNoteMultiArmType;
begin
  Result := FindType(AName, Typ);
end;

function MNoteMultiArmLanguage: TMNoteMultiArmLanguageSpec;
begin
  if GMultiArmLanguage = nil then
  begin
    GMultiArmLanguage := TMNoteMultiArmLanguageSpec.Create;
    GMultiArmLanguage.LoadBestAvailable;
  end;
  Result := GMultiArmLanguage;
end;

initialization

finalization
  FreeAndNil(GMultiArmLanguage);

end.
