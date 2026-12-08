unit mquery_objetos;

{ Objetos de banco do Query Tools além das tabelas: views, procedures,
  functions e triggers. Lista os objetos, lê o código para edição e gera
  modelos para criação. Motores: 0 MySQL, 1 PostgreSQL, 2 SQLite,
  3 SQL Server, 4 Oracle.

  O código devolvido é aberto numa aba de consulta. A aba executa como um
  único comando todo texto com CREATE PROCEDURE/FUNCTION/TRIGGER, CREATE OR
  REPLACE ou BEGIN; quando é preciso apagar antes de recriar, os comandos são
  separados por uma linha "GO" (ver SplitSQLStatements). }

{$mode objfpc}{$H+}{$codepage utf8}

interface

uses
  Classes, SysUtils, StrUtils, ZConnection, ZDataset;

type
  TMQObjTipo = (motView, motProcedure, motFunction, motTrigger);

const
  MQ_OBJ_SEPARADOR = 'GO';

function MQObjNomeTipo(ATipo: TMQObjTipo): string;
function MQObjSuportado(AEngine: Integer; ATipo: TMQObjTipo): Boolean;

{ Views, procedures ou functions do schema (nomes; no PostgreSQL "nome(args)"). }
procedure MQObjListar(AConn: TZConnection; AEngine: Integer; const ASchema: string;
  ATipo: TMQObjTipo; AList: TStrings);
{ Nomes dos triggers de uma tabela. }
procedure MQObjListarTriggers(AConn: TZConnection; AEngine: Integer;
  const ASchema, ATabela: string; AList: TStrings);
{ SQL Server: chave primária e estrangeiras de uma tabela, uma linha por
  restrição: "NOME (COLS)" e "NOME (COLS) → SCHEMA.TABELA(COLS)". }
procedure MQObjListarPKMSSQL(AConn: TZConnection; const ASchema, ATabela: string; AList: TStrings);
procedure MQObjListarFKMSSQL(AConn: TZConnection; const ASchema, ATabela: string; AList: TStrings);

{ Código do objeto pronto para editar e executar (recria o objeto). }
function MQObjDefinicao(AConn: TZConnection; AEngine: Integer; const ASchema: string;
  ATipo: TMQObjTipo; const ANome, ATabela: string): string;
{ Modelo para criar um objeto novo. ATabela só é usada por triggers. }
function MQObjModelo(AEngine: Integer; const ASchema: string; ATipo: TMQObjTipo;
  const ANome, ATabela: string): string;

implementation

const
  NL = LineEnding;

function MQObjNomeTipo(ATipo: TMQObjTipo): string;
begin
  case ATipo of
    motView: Result := 'view';
    motProcedure: Result := 'procedure';
    motFunction: Result := 'function';
  else
    Result := 'trigger';
  end;
end;

function MQObjSuportado(AEngine: Integer; ATipo: TMQObjTipo): Boolean;
begin
  // SQLite não tem procedures nem functions armazenadas
  Result := not ((AEngine = 2) and (ATipo in [motProcedure, motFunction]));
end;

function Q(AEngine: Integer; const AName: string): string;
begin
  case AEngine of
    0: Result := '`' + StringReplace(AName, '`', '``', [rfReplaceAll]) + '`';
    3: Result := '[' + StringReplace(AName, ']', ']]', [rfReplaceAll]) + ']';
  else
    Result := '"' + StringReplace(AName, '"', '""', [rfReplaceAll]) + '"';
  end;
end;

function QS(AEngine: Integer; const ASchema, AName: string): string;
begin
  if (AEngine in [1, 3, 4]) and (ASchema <> '') then
    Result := Q(AEngine, ASchema) + '.' + Q(AEngine, AName)
  else
    Result := Q(AEngine, AName);
end;

function NovaQuery(AConn: TZConnection; const ASQL: string): TZQuery;
begin
  Result := TZQuery.Create(nil);
  Result.Connection := AConn;
  Result.SQL.Text := ASQL;
end;

procedure SetParam(AQry: TZQuery; const ANome, AValor: string);
begin
  if AQry.Params.FindParam(ANome) <> nil then
    AQry.ParamByName(ANome).AsString := AValor;
end;

procedure ListaPrimeiraColuna(AQry: TZQuery; AList: TStrings);
begin
  AQry.Open;
  while not AQry.EOF do
  begin
    if Trim(AQry.Fields[0].AsString) <> '' then
      AList.Add(Trim(AQry.Fields[0].AsString));
    AQry.Next;
  end;
  AQry.Close;
end;

procedure MQObjListar(AConn: TZConnection; AEngine: Integer; const ASchema: string;
  ATipo: TMQObjTipo; AList: TStrings);
var
  Qry: TZQuery;
  S: string;
begin
  if not MQObjSuportado(AEngine, ATipo) or (ATipo = motTrigger) then Exit;
  S := '';
  case AEngine of
    0:
      if ATipo = motView then
        S := 'SELECT TABLE_NAME FROM information_schema.VIEWS ' +
             'WHERE TABLE_SCHEMA = DATABASE() ORDER BY TABLE_NAME'
      else
        S := 'SELECT ROUTINE_NAME FROM information_schema.ROUTINES ' +
             'WHERE ROUTINE_SCHEMA = DATABASE() AND ROUTINE_TYPE = ' +
             IfThen(ATipo = motProcedure, '''PROCEDURE''', '''FUNCTION''') +
             ' ORDER BY ROUTINE_NAME';
    1:
      case ATipo of
        motView:
          S := 'SELECT c.relname FROM pg_catalog.pg_class c ' +
               'JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace ' +
               'WHERE n.nspname = :esquema AND c.relkind IN (''v'', ''m'') ORDER BY c.relname';
        motProcedure, motFunction:
          S := 'SELECT p.proname || ''('' || pg_catalog.pg_get_function_identity_arguments(p.oid) || '')'' ' +
               'FROM pg_catalog.pg_proc p ' +
               'JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace ' +
               'WHERE n.nspname = :esquema AND p.prokind = ' +
               IfThen(ATipo = motProcedure, '''p''', '''f''') + ' ORDER BY 1';
      end;
    2:
      S := 'SELECT name FROM sqlite_master WHERE type = ''view'' ORDER BY name';
    3:
      case ATipo of
        motView:
          S := 'SELECT name FROM sys.views WHERE SCHEMA_NAME(schema_id) = :esquema ORDER BY name';
        motProcedure:
          S := 'SELECT name FROM sys.procedures WHERE SCHEMA_NAME(schema_id) = :esquema ORDER BY name';
        motFunction:
          S := 'SELECT name FROM sys.objects WHERE SCHEMA_NAME(schema_id) = :esquema ' +
               'AND type IN (''FN'', ''IF'', ''TF'', ''FS'', ''FT'') ORDER BY name';
      end;
    4:
      case ATipo of
        motView:
          S := 'SELECT VIEW_NAME FROM ALL_VIEWS WHERE OWNER = :esquema ORDER BY VIEW_NAME';
        motProcedure, motFunction:
          S := 'SELECT OBJECT_NAME FROM ALL_OBJECTS WHERE OWNER = :esquema AND OBJECT_TYPE = ' +
               IfThen(ATipo = motProcedure, '''PROCEDURE''', '''FUNCTION''') + ' ORDER BY OBJECT_NAME';
      end;
  end;
  if S = '' then Exit;

  Qry := NovaQuery(AConn, S);
  try
    SetParam(Qry, 'esquema', ASchema);
    try
      ListaPrimeiraColuna(Qry, AList);
    except
      // PostgreSQL < 11 não tem pg_proc.prokind: só functions, sem procedures
      if (AEngine = 1) and (ATipo = motFunction) then
      begin
        Qry.Close;
        Qry.SQL.Text :=
          'SELECT p.proname || ''('' || pg_catalog.pg_get_function_identity_arguments(p.oid) || '')'' ' +
          'FROM pg_catalog.pg_proc p ' +
          'JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace ' +
          'WHERE n.nspname = :esquema AND NOT p.proisagg ORDER BY 1';
        SetParam(Qry, 'esquema', ASchema);
        ListaPrimeiraColuna(Qry, AList);
      end
      else if not ((AEngine = 1) and (ATipo = motProcedure)) then
        raise;
    end;
  finally
    Qry.Free;
  end;
end;

procedure MQObjListarTriggers(AConn: TZConnection; AEngine: Integer;
  const ASchema, ATabela: string; AList: TStrings);
var
  Qry: TZQuery;
  S: string;
begin
  case AEngine of
    0: S := 'SELECT TRIGGER_NAME FROM information_schema.TRIGGERS ' +
            'WHERE EVENT_OBJECT_SCHEMA = DATABASE() AND EVENT_OBJECT_TABLE = :tabela ORDER BY TRIGGER_NAME';
    1: S := 'SELECT tg.tgname FROM pg_catalog.pg_trigger tg ' +
            'JOIN pg_catalog.pg_class t ON t.oid = tg.tgrelid ' +
            'JOIN pg_catalog.pg_namespace n ON n.oid = t.relnamespace ' +
            'WHERE n.nspname = :esquema AND t.relname = :tabela AND NOT tg.tgisinternal ORDER BY tg.tgname';
    2: S := 'SELECT name FROM sqlite_master WHERE type = ''trigger'' AND tbl_name = :tabela ORDER BY name';
    3: S := 'SELECT name FROM sys.triggers WHERE parent_id = OBJECT_ID(:objeto) ORDER BY name';
    4: S := 'SELECT TRIGGER_NAME FROM ALL_TRIGGERS WHERE TABLE_OWNER = :esquema ' +
            'AND TABLE_NAME = :tabela ORDER BY TRIGGER_NAME';
  else
    Exit;
  end;
  Qry := NovaQuery(AConn, S);
  try
    SetParam(Qry, 'esquema', ASchema);
    SetParam(Qry, 'tabela', ATabela);
    SetParam(Qry, 'objeto', QS(AEngine, ASchema, ATabela));
    ListaPrimeiraColuna(Qry, AList);
  finally
    Qry.Free;
  end;
end;

procedure MQObjListarPKMSSQL(AConn: TZConnection; const ASchema, ATabela: string; AList: TStrings);
var
  Qry: TZQuery;
  Nome, Cols: string;
begin
  Qry := NovaQuery(AConn,
    'SELECT kc.name AS nome, c.name AS coluna ' +
    'FROM sys.key_constraints kc ' +
    'JOIN sys.index_columns ic ON ic.object_id = kc.parent_object_id AND ic.index_id = kc.unique_index_id ' +
    'JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id ' +
    'WHERE kc.type = ''PK'' AND kc.parent_object_id = OBJECT_ID(:objeto) ' +
    'ORDER BY ic.key_ordinal');
  try
    SetParam(Qry, 'objeto', QS(3, ASchema, ATabela));
    Qry.Open;
    Nome := '';
    Cols := '';
    while not Qry.EOF do
    begin
      Nome := Qry.FieldByName('nome').AsString;
      if Cols <> '' then Cols := Cols + ', ';
      Cols := Cols + Qry.FieldByName('coluna').AsString;
      Qry.Next;
    end;
    if Nome <> '' then
      AList.Add(Nome + ' (' + Cols + ')');
  finally
    Qry.Free;
  end;
end;

procedure MQObjListarFKMSSQL(AConn: TZConnection; const ASchema, ATabela: string; AList: TStrings);
var
  Qry: TZQuery;
  Nome, Atual, Cols, RCols, Ref: string;

  procedure Emite;
  begin
    if Atual <> '' then
      AList.Add(Atual + ' (' + Cols + ') → ' + Ref + '(' + RCols + ')');
  end;

begin
  Qry := NovaQuery(AConn,
    'SELECT fk.name AS nome, pc.name AS coluna, SCHEMA_NAME(rt.schema_id) AS ref_schema, ' +
    '  rt.name AS ref_tabela, rc.name AS ref_coluna ' +
    'FROM sys.foreign_keys fk ' +
    'JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id ' +
    'JOIN sys.columns pc ON pc.object_id = fkc.parent_object_id AND pc.column_id = fkc.parent_column_id ' +
    'JOIN sys.tables rt ON rt.object_id = fkc.referenced_object_id ' +
    'JOIN sys.columns rc ON rc.object_id = fkc.referenced_object_id AND rc.column_id = fkc.referenced_column_id ' +
    'WHERE fk.parent_object_id = OBJECT_ID(:objeto) ' +
    'ORDER BY fk.name, fkc.constraint_column_id');
  try
    SetParam(Qry, 'objeto', QS(3, ASchema, ATabela));
    Qry.Open;
    Atual := '';
    while not Qry.EOF do
    begin
      Nome := Qry.FieldByName('nome').AsString;
      if Nome <> Atual then
      begin
        Emite;
        Atual := Nome;
        Cols := '';
        RCols := '';
      end;
      Ref := Qry.FieldByName('ref_schema').AsString + '.' + Qry.FieldByName('ref_tabela').AsString;
      if Cols <> '' then Cols := Cols + ', ';
      Cols := Cols + Qry.FieldByName('coluna').AsString;
      if RCols <> '' then RCols := RCols + ', ';
      RCols := RCols + Qry.FieldByName('ref_coluna').AsString;
      Qry.Next;
    end;
    Emite;
  finally
    Qry.Free;
  end;
end;

{ Lê um valor único (primeira linha) de uma consulta. }
function Valor(AConn: TZConnection; const ASQL: string; const AParams: array of string;
  const ACampo: string = ''; ACampoIdx: Integer = 0): string;
var
  Qry: TZQuery;
  I: Integer;
begin
  Result := '';
  Qry := NovaQuery(AConn, ASQL);
  try
    I := 0;
    while I + 1 <= High(AParams) do
    begin
      SetParam(Qry, AParams[I], AParams[I + 1]);
      Inc(I, 2);
    end;
    Qry.Open;
    if not Qry.EOF then
    begin
      if (ACampo <> '') and (Qry.FindField(ACampo) <> nil) then
        Result := Qry.FieldByName(ACampo).AsString
      else if ACampoIdx < Qry.FieldCount then
        Result := Qry.Fields[ACampoIdx].AsString;
    end;
  finally
    Qry.Free;
  end;
end;

{ Troca o primeiro "CREATE" do texto por ANovo (ex.: CREATE OR ALTER). }
function TrocaCreate(const ADef, ANovo: string): string;
var
  P: Integer;
begin
  P := Pos('CREATE', UpperCase(ADef));
  if P > 0 then
    Result := Copy(ADef, 1, P - 1) + ANovo + Copy(ADef, P + 6, MaxInt)
  else
    Result := ADef;
end;

procedure SeparaNomeArgs(const ATexto: string; out ANome, AArgs: string);
var
  P: Integer;
begin
  P := Pos('(', ATexto);
  if P > 0 then
  begin
    ANome := Trim(Copy(ATexto, 1, P - 1));
    AArgs := Copy(ATexto, P + 1, MaxInt);
    if (AArgs <> '') and (AArgs[Length(AArgs)] = ')') then
      Delete(AArgs, Length(AArgs), 1);
  end
  else
  begin
    ANome := Trim(ATexto);
    AArgs := '';
  end;
end;

function MQObjDefinicao(AConn: TZConnection; AEngine: Integer; const ASchema: string;
  ATipo: TMQObjTipo; const ANome, ATabela: string): string;
var
  Def, Nome, Args, Tipo, Cab, Func: string;
  Qry: TZQuery;
  Linhas: TStringList;
begin
  Def := '';
  Cab := '-- ' + MQObjNomeTipo(ATipo) + ' ' + ANome +
    IfThen(ATabela <> '', ' (tabela ' + ATabela + ')', '') + NL +
    '-- Ajuste o código e execute para gravar a alteração no banco.' + NL;
  case AEngine of
    0:
      case ATipo of
        motView:
          begin
            Def := Valor(AConn, 'SHOW CREATE VIEW ' + Q(0, ANome), [], 'Create View', 1);
            Result := Cab + TrocaCreate(Def, 'CREATE OR REPLACE');
          end;
        motProcedure, motFunction, motTrigger:
          begin
            Tipo := UpperCase(MQObjNomeTipo(ATipo));
            Def := Valor(AConn, 'SHOW CREATE ' + Tipo + ' ' + Q(0, ANome), [],
              IfThen(ATipo = motTrigger, 'SQL Original Statement', 'Create ' + MQObjNomeTipo(ATipo)), 2);
            if Def = '' then
              raise Exception.Create('O MySQL não devolveu o código de ' + ANome +
                ' (falta de privilégio para ler a definição?).');
            Result := Cab + 'DROP ' + Tipo + ' IF EXISTS ' + Q(0, ANome) + ';' + NL +
              MQ_OBJ_SEPARADOR + NL + Def;
          end;
      end;
    1:
      case ATipo of
        motView:
          begin
            Def := Valor(AConn,
              'SELECT c.relkind, pg_catalog.pg_get_viewdef(c.oid, true) AS def ' +
              'FROM pg_catalog.pg_class c JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace ' +
              'WHERE n.nspname = :esquema AND c.relname = :nome',
              ['esquema', ASchema, 'nome', ANome], 'def');
            if Valor(AConn,
              'SELECT c.relkind FROM pg_catalog.pg_class c JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace ' +
              'WHERE n.nspname = :esquema AND c.relname = :nome',
              ['esquema', ASchema, 'nome', ANome]) = 'm' then
              Result := Cab + 'DROP MATERIALIZED VIEW IF EXISTS ' + QS(1, ASchema, ANome) + ';' + NL +
                MQ_OBJ_SEPARADOR + NL +
                'CREATE MATERIALIZED VIEW ' + QS(1, ASchema, ANome) + ' AS' + NL + Def
            else
              Result := Cab + 'CREATE OR REPLACE VIEW ' + QS(1, ASchema, ANome) + ' AS' + NL + Def;
          end;
        motProcedure, motFunction:
          begin
            SeparaNomeArgs(ANome, Nome, Args);
            Def := Valor(AConn,
              'SELECT pg_catalog.pg_get_functiondef(p.oid) FROM pg_catalog.pg_proc p ' +
              'JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace ' +
              'WHERE n.nspname = :esquema AND p.proname = :nome ' +
              'AND pg_catalog.pg_get_function_identity_arguments(p.oid) = :args',
              ['esquema', ASchema, 'nome', Nome, 'args', Args]);
            Result := Cab + Def;
          end;
        motTrigger:
          begin
            Qry := NovaQuery(AConn,
              'SELECT pg_catalog.pg_get_triggerdef(tg.oid, true) AS def, tg.tgfoid::regproc::text AS func ' +
              'FROM pg_catalog.pg_trigger tg ' +
              'JOIN pg_catalog.pg_class t ON t.oid = tg.tgrelid ' +
              'JOIN pg_catalog.pg_namespace n ON n.oid = t.relnamespace ' +
              'WHERE n.nspname = :esquema AND t.relname = :tabela AND tg.tgname = :nome');
            try
              SetParam(Qry, 'esquema', ASchema);
              SetParam(Qry, 'tabela', ATabela);
              SetParam(Qry, 'nome', ANome);
              Qry.Open;
              if not Qry.EOF then
              begin
                Def := Qry.FieldByName('def').AsString;
                Func := Qry.FieldByName('func').AsString;
              end;
            finally
              Qry.Free;
            end;
            Result := Cab;
            if Func <> '' then
              Result := Result + '-- Código executado pela trigger: function ' + Func +
                ' (edite pela pasta Functions).' + NL;
            Result := Result + 'DROP TRIGGER IF EXISTS ' + Q(1, ANome) + ' ON ' +
              QS(1, ASchema, ATabela) + ';' + NL + MQ_OBJ_SEPARADOR + NL + Def + ';';
          end;
      end;
    2:
      begin
        Def := Valor(AConn, 'SELECT sql FROM sqlite_master WHERE type = :tipo AND name = :nome',
          ['tipo', MQObjNomeTipo(ATipo), 'nome', ANome]);
        Result := Cab + 'DROP ' + UpperCase(MQObjNomeTipo(ATipo)) + ' IF EXISTS ' + Q(2, ANome) + ';' + NL +
          MQ_OBJ_SEPARADOR + NL + Def + ';';
      end;
    3:
      begin
        // Triggers ficam no schema da tabela
        Def := Valor(AConn, 'SELECT OBJECT_DEFINITION(OBJECT_ID(:objeto))',
          ['objeto', QS(3, ASchema, ANome)]);
        if Def = '' then
          raise Exception.Create('O SQL Server não devolveu o código de ' + ANome +
            ' (objeto criptografado ou falta de permissão VIEW DEFINITION?).');
        Result := Cab + '-- CREATE OR ALTER exige SQL Server 2016 SP1 ou superior.' + NL +
          TrocaCreate(Def, 'CREATE OR ALTER');
      end;
    4:
      begin
        if ATipo = motView then
        begin
          Def := Valor(AConn, 'SELECT TEXT FROM ALL_VIEWS WHERE OWNER = :esquema AND VIEW_NAME = :nome',
            ['esquema', ASchema, 'nome', ANome]);
          Result := Cab + 'CREATE OR REPLACE VIEW ' + QS(4, ASchema, ANome) + ' AS' + NL + TrimRight(Def);
        end
        else
        begin
          Linhas := TStringList.Create;
          Qry := NovaQuery(AConn,
            'SELECT TEXT FROM ALL_SOURCE WHERE OWNER = :esquema AND NAME = :nome AND TYPE = :tipo ORDER BY LINE');
          try
            SetParam(Qry, 'esquema', ASchema);
            SetParam(Qry, 'nome', ANome);
            SetParam(Qry, 'tipo', UpperCase(MQObjNomeTipo(ATipo)));
            Qry.Open;
            Def := '';
            while not Qry.EOF do
            begin
              Def := Def + Qry.Fields[0].AsString;
              Qry.Next;
            end;
          finally
            Qry.Free;
            Linhas.Free;
          end;
          if Trim(Def) = '' then
            raise Exception.Create('O Oracle não devolveu o código de ' + ANome + '.');
          Result := Cab + '-- Schema (dono): ' + ASchema + NL + 'CREATE OR REPLACE ' + TrimRight(Def);
        end;
      end;
  end;
end;

function MQObjModelo(AEngine: Integer; const ASchema: string; ATipo: TMQObjTipo;
  const ANome, ATabela: string): string;
var
  N, T: string;
begin
  N := QS(AEngine, ASchema, ANome);
  T := QS(AEngine, ASchema, ATabela);
  Result := '-- Novo(a) ' + MQObjNomeTipo(ATipo) + ': ajuste o código e execute.' + NL;
  case AEngine of
    0:
      case ATipo of
        motView: Result := Result + 'CREATE OR REPLACE VIEW ' + N + ' AS' + NL + 'SELECT 1 AS coluna';
        motProcedure: Result := Result +
          'CREATE PROCEDURE ' + N + '(IN p_id INT)' + NL +
          'BEGIN' + NL + '  SELECT p_id;' + NL + 'END';
        motFunction: Result := Result +
          'CREATE FUNCTION ' + N + '(p_valor INT) RETURNS INT' + NL +
          'DETERMINISTIC' + NL + 'BEGIN' + NL + '  RETURN p_valor;' + NL + 'END';
        motTrigger: Result := Result +
          'CREATE TRIGGER ' + N + ' BEFORE INSERT ON ' + T + NL +
          'FOR EACH ROW' + NL + 'BEGIN' + NL + '  -- SET NEW.coluna = valor;' + NL + 'END';
      end;
    1:
      case ATipo of
        motView: Result := Result + 'CREATE OR REPLACE VIEW ' + N + ' AS' + NL + 'SELECT 1 AS coluna;';
        motProcedure: Result := Result +
          'CREATE OR REPLACE PROCEDURE ' + N + '(p_id integer)' + NL +
          'LANGUAGE plpgsql' + NL + 'AS $$' + NL + 'BEGIN' + NL +
          '  RAISE NOTICE ''id: %'', p_id;' + NL + 'END;' + NL + '$$;';
        motFunction: Result := Result +
          'CREATE OR REPLACE FUNCTION ' + N + '(p_valor integer)' + NL +
          'RETURNS integer' + NL + 'LANGUAGE plpgsql' + NL + 'AS $$' + NL + 'BEGIN' + NL +
          '  RETURN p_valor;' + NL + 'END;' + NL + '$$;';
        motTrigger: Result := Result +
          'CREATE OR REPLACE FUNCTION ' + QS(1, ASchema, 'fn_' + ANome) + '()' + NL +
          'RETURNS trigger' + NL + 'LANGUAGE plpgsql' + NL + 'AS $$' + NL + 'BEGIN' + NL +
          '  -- NEW.coluna := valor;' + NL + '  RETURN NEW;' + NL + 'END;' + NL + '$$;' + NL +
          MQ_OBJ_SEPARADOR + NL +
          'CREATE TRIGGER ' + Q(1, ANome) + NL +
          'BEFORE INSERT OR UPDATE ON ' + T + NL +
          'FOR EACH ROW EXECUTE FUNCTION ' + QS(1, ASchema, 'fn_' + ANome) + '();';
      end;
    2:
      case ATipo of
        motView: Result := Result + 'CREATE VIEW ' + N + ' AS' + NL + 'SELECT 1 AS coluna;';
        motTrigger: Result := Result +
          'CREATE TRIGGER ' + N + NL + 'AFTER INSERT ON ' + T + NL +
          'BEGIN' + NL + '  -- UPDATE outra_tabela SET coluna = NEW.coluna;' + NL +
          '  SELECT 1;' + NL + 'END;';
      end;
    3:
      case ATipo of
        motView: Result := Result + 'CREATE OR ALTER VIEW ' + N + ' AS' + NL + 'SELECT 1 AS coluna';
        motProcedure: Result := Result +
          'CREATE OR ALTER PROCEDURE ' + N + NL + '  @p_id INT' + NL + 'AS' + NL +
          'BEGIN' + NL + '  SET NOCOUNT ON;' + NL + '  SELECT @p_id AS id;' + NL + 'END';
        motFunction: Result := Result +
          'CREATE OR ALTER FUNCTION ' + N + '(@p_valor INT)' + NL + 'RETURNS INT' + NL +
          'AS' + NL + 'BEGIN' + NL + '  RETURN @p_valor;' + NL + 'END';
        motTrigger: Result := Result +
          'CREATE OR ALTER TRIGGER ' + N + NL + 'ON ' + T + NL +
          'AFTER INSERT, UPDATE' + NL + 'AS' + NL + 'BEGIN' + NL +
          '  SET NOCOUNT ON;' + NL + '  -- SELECT * FROM inserted;' + NL + 'END';
      end;
    4:
      case ATipo of
        motView: Result := Result + 'CREATE OR REPLACE VIEW ' + N + ' AS' + NL + 'SELECT 1 AS COLUNA FROM DUAL';
        motProcedure: Result := Result +
          'CREATE OR REPLACE PROCEDURE ' + N + '(p_id IN NUMBER) AS' + NL +
          'BEGIN' + NL + '  NULL;' + NL + 'END;';
        motFunction: Result := Result +
          'CREATE OR REPLACE FUNCTION ' + N + '(p_valor IN NUMBER) RETURN NUMBER AS' + NL +
          'BEGIN' + NL + '  RETURN p_valor;' + NL + 'END;';
        motTrigger: Result := Result +
          'CREATE OR REPLACE TRIGGER ' + N + NL +
          'BEFORE INSERT OR UPDATE ON ' + T + NL + 'FOR EACH ROW' + NL +
          'BEGIN' + NL + '  -- :NEW.COLUNA := valor;' + NL + '  NULL;' + NL + 'END;';
      end;
  end;
end;

end.
