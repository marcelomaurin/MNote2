unit mnote_ai_backup;

{ Cópia de segurança das alterações feitas pela IA.

  Cada pedido à IA abre um "lote". Antes de a IA gravar um arquivo, a versão
  anterior é copiada para o lote (ou fica registrado que o arquivo não
  existia). "Desfazer" restaura o último lote: devolve o conteúdo antigo,
  apaga os arquivos criados e remove as pastas criadas que ficaram vazias.
  O próprio desfazer gera um lote, então também pode ser desfeito.

  Os lotes ficam em <config do MNote2>/ai_backups/<data_hora>/ com um
  manifest.json; são mantidos os 40 mais recentes. Thread-safe: a IA grava
  na thread do agente e a interface desfaz na thread principal. }

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, fpjson;

{ Diretório base (padrão: <config>/ai_backups). Usado pelos testes. }
procedure MNoteAIBackupSetBaseDir(const ADir: string);
function MNoteAIBackupBaseDir: string;
{ Abre um novo lote. A pasta só é criada na primeira gravação. }
procedure MNoteAIBackupBegin(const ALabel: string; const AKind: string = 'ai');
{ Chamar ANTES de criar/alterar o arquivo. Idempotente dentro do lote. }
function MNoteAIBackupFile(const AFileName: string): Boolean;
{ Chamar ANTES de criar a pasta. }
procedure MNoteAIBackupDirectory(const ADirectory: string);
{ Último lote ainda não desfeito: label, data e arquivos. nil se não houver. }
function MNoteAIBackupLastBatch: TJSONObject;
{ Lista os lotes, do mais recente para o mais antigo. }
function MNoteAIBackupListBatches(AMax: Integer): TJSONArray;
{ Desfaz o último lote não desfeito. ARestored recebe os arquivos afetados
  (caminho completo). }
function MNoteAIBackupUndoLast(ARestored: TStrings; out ALabel,
  AError: string): Boolean;
{ Refaz: desfaz o último "desfazer" (volta as alterações da IA). }
function MNoteAIBackupRedoLast(ARestored: TStrings; out ALabel,
  AError: string): Boolean;
{ Rótulo do último lote que seria desfeito (ARedo = do último desfazer). }
function MNoteAIBackupPeek(ARedo: Boolean; out ALabel: string;
  AFiles: TStrings): Boolean;

implementation

uses
  SyncObjs, jsonparser, FileUtil;

const
  MAX_BATCHES = 40;

var
  Lock: TCriticalSection;
  BaseDirOverride: string;
  PendingLabel: string;
  PendingKind: string;
  CurrentDir: string;
  Manifest: TJSONObject;

function MNoteAIBackupBaseDir: string;
begin
  if BaseDirOverride <> '' then Result := BaseDirOverride
  else Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
    'ai_backups';
end;

procedure MNoteAIBackupSetBaseDir(const ADir: string);
begin
  Lock.Acquire;
  try
    BaseDirOverride := ExcludeTrailingPathDelimiter(ADir);
  finally
    Lock.Release;
  end;
end;

function NormalizePath(const AFileName: string): string;
begin
  Result := ExpandFileName(AFileName);
end;

function LoadManifest(const ABatchDir: string): TJSONObject;
var
  Lines: TStringList;
  Data: TJSONData;
begin
  Result := nil;
  if not FileExists(IncludeTrailingPathDelimiter(ABatchDir) + 'manifest.json') then
    Exit;
  Lines := TStringList.Create;
  try
    try
      Lines.LoadFromFile(IncludeTrailingPathDelimiter(ABatchDir) + 'manifest.json');
      Data := GetJSON(Lines.Text);
      if Data is TJSONObject then Result := TJSONObject(Data)
      else Data.Free;
    except
      Result := nil;
    end;
  finally
    Lines.Free;
  end;
end;

procedure SaveManifest(const ABatchDir: string; AManifest: TJSONObject);
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := AManifest.FormatJSON;
    Lines.SaveToFile(IncludeTrailingPathDelimiter(ABatchDir) + 'manifest.json');
  finally
    Lines.Free;
  end;
end;

procedure ListBatchDirs(AList: TStringList);
var
  Info: TSearchRec;
  Base: string;
begin
  AList.Clear;
  Base := IncludeTrailingPathDelimiter(MNoteAIBackupBaseDir);
  if FindFirst(Base + '*', faDirectory, Info) = 0 then
  try
    repeat
      if ((Info.Attr and faDirectory) <> 0) and (Info.Name <> '.') and
        (Info.Name <> '..') then
        AList.Add(Base + Info.Name);
    until FindNext(Info) <> 0;
  finally
    FindClose(Info);
  end;
  AList.Sort; { nomes por data/hora: ordem cronológica }
end;

procedure PruneOldBatches;
var
  Dirs: TStringList;
  I: Integer;
begin
  Dirs := TStringList.Create;
  try
    ListBatchDirs(Dirs);
    for I := 0 to Dirs.Count - MAX_BATCHES - 1 do
      DeleteDirectory(Dirs[I], False);
  finally
    Dirs.Free;
  end;
end;

procedure MNoteAIBackupBegin(const ALabel: string; const AKind: string);
begin
  Lock.Acquire;
  try
    PendingLabel := ALabel;
    PendingKind := AKind;
    CurrentDir := '';
    FreeAndNil(Manifest);
  finally
    Lock.Release;
  end;
end;

{ Cria a pasta do lote na primeira gravação. Chamar com Lock. }
function EnsureBatch: Boolean;
var
  Stamp: string;
  N: Integer;
begin
  Result := Manifest <> nil;
  if Result then Exit;
  Stamp := FormatDateTime('yyyymmdd"_"hhnnss"_"zzz', Now);
  CurrentDir := IncludeTrailingPathDelimiter(MNoteAIBackupBaseDir) + Stamp;
  N := 1;
  while DirectoryExists(CurrentDir) do
  begin
    CurrentDir := IncludeTrailingPathDelimiter(MNoteAIBackupBaseDir) + Stamp +
      '_' + IntToStr(N);
    Inc(N);
  end;
  if not ForceDirectories(CurrentDir) then
  begin
    CurrentDir := '';
    Exit(False);
  end;
  Manifest := TJSONObject.Create;
  if PendingLabel = '' then PendingLabel := 'Pedido à IA';
  Manifest.Add('label', PendingLabel);
  if PendingKind = '' then PendingKind := 'ai';
  Manifest.Add('kind', PendingKind);
  Manifest.Add('created_at', FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
  Manifest.Add('undone', False);
  Manifest.Add('files', TJSONArray.Create);
  Manifest.Add('directories', TJSONArray.Create);
  SaveManifest(CurrentDir, Manifest);
  PruneOldBatches;
  Result := True;
end;

function AlreadyRecorded(AArray: TJSONArray; const APath: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to AArray.Count - 1 do
    if (AArray.Items[I] is TJSONObject) and
      SameFileName(AArray.Objects[I].Get('path', ''), APath) then Exit(True);
end;

function MNoteAIBackupFile(const AFileName: string): Boolean;
var
  Path, BackupName: string;
  Files: TJSONArray;
  Entry: TJSONObject;
begin
  Result := False;
  if Trim(AFileName) = '' then Exit;
  Path := NormalizePath(AFileName);
  Lock.Acquire;
  try
    try
      if not EnsureBatch then Exit;
      Files := Manifest.Arrays['files'];
      if AlreadyRecorded(Files, Path) then Exit(True);
      Entry := TJSONObject.Create;
      Entry.Add('path', Path);
      Entry.Add('existed', FileExists(Path));
      if FileExists(Path) then
      begin
        BackupName := Format('%.4d_%s', [Files.Count + 1, ExtractFileName(Path)]);
        if not CopyFile(Path, IncludeTrailingPathDelimiter(CurrentDir) +
          BackupName, [cffPreserveTime]) then
        begin
          Entry.Free;
          Exit;
        end;
        Entry.Add('backup', BackupName);
      end
      else
        Entry.Add('backup', '');
      Files.Add(Entry);
      SaveManifest(CurrentDir, Manifest);
      Result := True;
    except
      Result := False;
    end;
  finally
    Lock.Release;
  end;
end;

procedure MNoteAIBackupDirectory(const ADirectory: string);
var
  Path: string;
  Dirs: TJSONArray;
  Probe: string;
  Created: TStringList;
  I: Integer;
begin
  if Trim(ADirectory) = '' then Exit;
  Path := ExcludeTrailingPathDelimiter(NormalizePath(ADirectory));
  if DirectoryExists(Path) then Exit;
  Lock.Acquire;
  Created := TStringList.Create;
  try
    try
      if not EnsureBatch then Exit;
      Dirs := Manifest.Arrays['directories'];
      { Registra cada nível que ainda não existe (pai antes do filho). }
      Probe := Path;
      while (Probe <> '') and not DirectoryExists(Probe) do
      begin
        Created.Insert(0, Probe);
        if ExtractFileDir(Probe) = Probe then Break;
        Probe := ExtractFileDir(Probe);
      end;
      for I := 0 to Created.Count - 1 do
        if not AlreadyRecorded(Dirs, Created[I]) then
          Dirs.Add(TJSONObject.Create(['path', Created[I]]));
      SaveManifest(CurrentDir, Manifest);
    except
    end;
  finally
    Created.Free;
    Lock.Release;
  end;
end;

function FindLastBatch(ARedo: Boolean; out ADir: string): TJSONObject;
var
  Dirs: TStringList;
  I: Integer;
  Data: TJSONObject;
begin
  Result := nil;
  ADir := '';
  Dirs := TStringList.Create;
  try
    ListBatchDirs(Dirs);
    for I := Dirs.Count - 1 downto 0 do
    begin
      Data := LoadManifest(Dirs[I]);
      if Data = nil then Continue;
      { Lotes de desfazer só contam para "refazer"; lotes da IA só para
        "desfazer". Um desfazer mais recente que não foi refeito separa os
        dois: o desfazer seguinte continua voltando no histórico. }
      if (not Data.Get('undone', False)) and
        (SameText(Data.Get('kind', 'ai'), 'undo') = ARedo) and
        ((Data.Arrays['files'].Count > 0) or
         (Data.Arrays['directories'].Count > 0)) then
      begin
        ADir := Dirs[I];
        Exit(Data);
      end;
      Data.Free;
    end;
  finally
    Dirs.Free;
  end;
end;

function MNoteAIBackupLastBatch: TJSONObject;
var
  Dir: string;
begin
  Lock.Acquire;
  try
    Result := FindLastBatch(False, Dir);
    if Result <> nil then Result.Add('dir', Dir);
  finally
    Lock.Release;
  end;
end;

function MNoteAIBackupListBatches(AMax: Integer): TJSONArray;
var
  Dirs: TStringList;
  I: Integer;
  Data: TJSONObject;
begin
  Result := TJSONArray.Create;
  Lock.Acquire;
  Dirs := TStringList.Create;
  try
    ListBatchDirs(Dirs);
    for I := Dirs.Count - 1 downto 0 do
    begin
      Data := LoadManifest(Dirs[I]);
      if Data = nil then Continue;
      Result.Add(TJSONObject.Create(['label', Data.Get('label', ''),
        'created_at', Data.Get('created_at', ''),
        'undone', Data.Get('undone', False),
        'files', Data.Arrays['files'].Count]));
      Data.Free;
      if Result.Count >= AMax then Break;
    end;
  finally
    Dirs.Free;
    Lock.Release;
  end;
end;

function RestoreBatch(ARedo: Boolean; ARestored: TStrings; out ALabel,
  AError: string): Boolean;
var
  Batch: TJSONObject;
  BatchDir, Path, BackupName: string;
  Files, Dirs: TJSONArray;
  I: Integer;
  Failures: TStringList;
begin
  Result := False;
  ALabel := '';
  AError := '';
  Failures := TStringList.Create;
  Lock.Acquire;
  try
    Batch := FindLastBatch(ARedo, BatchDir);
    if Batch = nil then
    begin
      if ARedo then AError := 'Não há desfazer para refazer.'
      else AError := 'Não há alterações da IA para desfazer.';
      Exit;
    end;
    ALabel := Batch.Get('label', '');
    Files := Batch.Arrays['files'];
    Dirs := Batch.Arrays['directories'];
  finally
    Lock.Release;
  end;
  try
    { O desfazer também é um lote: dá para desfazer o desfazer. }
    if ARedo then MNoteAIBackupBegin('Refazer: ' + ALabel, 'ai')
    else MNoteAIBackupBegin('Desfazer: ' + ALabel, 'undo');
    for I := Files.Count - 1 downto 0 do
    begin
      Path := Files.Objects[I].Get('path', '');
      BackupName := Files.Objects[I].Get('backup', '');
      MNoteAIBackupFile(Path);
      if Files.Objects[I].Get('existed', False) and (BackupName <> '') then
      begin
        ForceDirectories(ExtractFileDir(Path));
        if CopyFile(IncludeTrailingPathDelimiter(BatchDir) + BackupName, Path,
          [cffOverwriteFile, cffPreserveTime]) then
          ARestored.Add(Path)
        else
          Failures.Add(Path);
      end
      else if FileExists(Path) then
      begin
        if DeleteFile(Path) then ARestored.Add(Path)
        else Failures.Add(Path);
      end;
    end;
    { Pastas criadas pela IA: remove do mais profundo para o mais raso, só
      se estiverem vazias. }
    for I := Dirs.Count - 1 downto 0 do
    begin
      Path := Dirs.Objects[I].Get('path', '');
      if DirectoryExists(Path) then RemoveDir(Path);
    end;
    Lock.Acquire;
    try
      if Batch.IndexOfName('undone') >= 0 then Batch.Delete('undone');
      Batch.Add('undone', True);
      Batch.Add('undone_at', FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
      SaveManifest(BatchDir, Batch);
    finally
      Lock.Release;
    end;
    { Não deixa o lote do desfazer aberto para o próximo pedido. }
    MNoteAIBackupBegin('');
    if Failures.Count > 0 then
      AError := 'Não foi possível restaurar: ' + Failures.CommaText;
    Result := Failures.Count = 0;
  finally
    Batch.Free;
    Failures.Free;
  end;
end;

function MNoteAIBackupUndoLast(ARestored: TStrings; out ALabel,
  AError: string): Boolean;
begin
  Result := RestoreBatch(False, ARestored, ALabel, AError);
end;

function MNoteAIBackupRedoLast(ARestored: TStrings; out ALabel,
  AError: string): Boolean;
begin
  Result := RestoreBatch(True, ARestored, ALabel, AError);
end;

function MNoteAIBackupPeek(ARedo: Boolean; out ALabel: string;
  AFiles: TStrings): Boolean;
var
  Batch: TJSONObject;
  Dir: string;
  I: Integer;
begin
  ALabel := '';
  Lock.Acquire;
  try
    Batch := FindLastBatch(ARedo, Dir);
  finally
    Lock.Release;
  end;
  Result := Batch <> nil;
  if not Result then Exit;
  try
    ALabel := Batch.Get('label', '');
    if AFiles <> nil then
      for I := 0 to Batch.Arrays['files'].Count - 1 do
        AFiles.Add(Batch.Arrays['files'].Objects[I].Get('path', ''));
  finally
    Batch.Free;
  end;
end;

initialization
  Lock := TCriticalSection.Create;

finalization
  FreeAndNil(Manifest);
  Lock.Free;

end.
