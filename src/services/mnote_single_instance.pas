unit mnote_single_instance;

{ Um MNote2 so por pessoa, sem fechar nada: quem abre o segundo quer abrir um
  arquivo. O segundo entrega a lista ao que ja esta aberto e sai.

  Pasta da pessoa, sem rede nem porta:
    ativo-<pid>.txt   o MNote2 aberto conta que sabe receber arquivos
    abrir-<pid>.json  o segundo pede: { "format", "multicad", "files": [...] }

  O pedido vale quando o MNote2 aberto troca o nome dele. Se ninguem pegar
  (programa travado), o segundo desiste do pedido e abre normalmente: nenhum
  MNote2 e encerrado a forca, porque pode ter texto nao salvo.
  O MultiCAD procura o texto MNote2.OpenFiles no executavel para saber que este
  MNote2 nao encerra o outro: nao mude esse texto.
  So FCL. }

{$mode objfpc}{$H+}{$codepage utf8}

interface

uses
  Classes, SysUtils;

const
  MNOTE_HANDOVER_WAIT_MS = 6000;

{ Do segundo MNote2: True quando o aberto recebeu os arquivos e este pode sair. }
function MNoteHandOver(AFiles: TStrings; const AMultiCAD: string;
  AWaitMS: Integer = MNOTE_HANDOVER_WAIT_MS): Boolean;
{ Do MNote2 aberto: avisar que recebe, parar de receber e buscar pedidos. }
procedure MNoteStartReceiving;
procedure MNoteStopReceiving;
function MNoteTakeRequest(AFiles: TStrings; out AMultiCAD: string): Boolean;
{ Ha outro MNote2 aberto que recebe arquivos? }
function MNoteReceiverRunning: Boolean;
function MNoteInstanceDir: string;

implementation

uses
  {$IFDEF WINDOWS}Windows, JwaTlHelp32,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  fpjson, jsonparser;

const
  REQUEST_FORMAT = 'MNote2.OpenFiles';

{$IFDEF WINDOWS}
function AllowSetForegroundWindow(AProcess: DWORD): BOOL; stdcall; external 'user32.dll';
{$ENDIF}

function MNoteInstanceDir: string;
begin
  Result := SysUtils.GetEnvironmentVariable('MNOTE_INSTANCE_DIR');
  if Result = '' then
  begin
    Result := {$IFDEF WINDOWS}SysUtils.GetEnvironmentVariable('LOCALAPPDATA')
      {$ELSE}GetUserDir + '.config'{$ENDIF};
    if Result = '' then Exit;
    Result := IncludeTrailingPathDelimiter(Result) + 'mnote2' + PathDelim + 'abrir';
  end;
  Result := IncludeTrailingPathDelimiter(ExpandFileName(Result));
  if not ForceDirectories(Result) then Result := '';
end;

{ O numero de um processo encerrado pode voltar em outro programa: confere
  tambem se e o mesmo executavel. }
function IsMNoteProcess(APid: Int64): Boolean;
{$IFDEF WINDOWS}
var
  Snap: THandle;
  Entry: TProcessEntry32W;
begin
  Result := False;
  Snap := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if Snap = INVALID_HANDLE_VALUE then Exit;
  try
    Entry := Default(TProcessEntry32W);
    Entry.dwSize := SizeOf(Entry);
    if Process32FirstW(Snap, Entry) then
      repeat
        if Int64(Entry.th32ProcessID) = APid then
          Exit(SameText(UTF8Encode(UnicodeString(PWideChar(@Entry.szExeFile[0]))),
            ExtractFileName(ParamStr(0))));
      until not Process32NextW(Snap, Entry);
  finally
    CloseHandle(Snap);
  end;
end;
{$ELSE}
begin
  {$IFDEF LINUX}
  Result := SameText(ExtractFileName(fpReadLink('/proc/' + IntToStr(APid) + '/exe')),
    ExtractFileName(ParamStr(0)));
  {$ELSE}
  Result := fpKill(APid, 0) = 0;
  {$ENDIF}
end;
{$ENDIF}

function ActiveFile(const ADir: string; APid: Int64): string;
begin
  Result := ADir + 'ativo-' + IntToStr(APid) + '.txt';
end;

procedure ListFiles(const AMask: string; AList: TStrings);
var
  SR: TSearchRec;
begin
  if SysUtils.FindFirst(AMask, faAnyFile, SR) <> 0 then Exit;
  try
    repeat AList.Add(SR.Name) until SysUtils.FindNext(SR) <> 0;
  finally
    SysUtils.FindClose(SR);
  end;
end;

function NumberIn(const AName: string): Int64;
var
  S: string;
begin
  S := ChangeFileExt(AName, '');
  Delete(S, 1, LastDelimiter('-', S));
  Result := StrToInt64Def(S, 0);
end;

function MNoteReceiverRunning: Boolean;
var
  Dir: string;
  L: TStringList;
  I: Integer;
  Pid: Int64;
begin
  Result := False;
  Dir := MNoteInstanceDir;
  if Dir = '' then Exit;
  L := TStringList.Create;
  try
    ListFiles(Dir + 'ativo-*.txt', L);
    for I := 0 to L.Count - 1 do
    begin
      Pid := NumberIn(L[I]);
      if Pid = Int64(GetProcessID) then Continue;
      if IsMNoteProcess(Pid) then
        Result := True
      else
        SysUtils.DeleteFile(Dir + L[I]);
    end;
  finally
    L.Free;
  end;
end;

procedure SaveText(const AFile, AText: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(AFile, fmCreate);
  try
    if AText <> '' then F.WriteBuffer(AText[1], Length(AText));
  finally
    F.Free;
  end;
end;

procedure MNoteStartReceiving;
var
  Dir: string;
begin
  Dir := MNoteInstanceDir;
  if Dir = '' then Exit;
  try
    SaveText(ActiveFile(Dir, GetProcessID), 'MNote2');
  except
    { sem a pasta, cada MNote2 abre separado }
  end;
end;

procedure MNoteStopReceiving;
var
  Dir: string;
begin
  Dir := MNoteInstanceDir;
  if Dir <> '' then SysUtils.DeleteFile(ActiveFile(Dir, GetProcessID));
end;

function MNoteHandOver(AFiles: TStrings; const AMultiCAD: string;
  AWaitMS: Integer): Boolean;
var
  Dir, Request, Temp, Back: string;
  O: TJSONObject;
  A: TJSONArray;
  I: Integer;
  Limit: QWord;
begin
  Result := False;
  if not MNoteReceiverRunning then Exit;
  Dir := MNoteInstanceDir;
  Request := Dir + 'abrir-' + IntToStr(GetProcessID) + '.json';
  Temp := ChangeFileExt(Request, '.tmp');
  Back := ChangeFileExt(Request, '.back');
  try
    O := TJSONObject.Create;
    try
      O.Add('format', REQUEST_FORMAT);
      O.Add('multicad', AMultiCAD);
      A := TJSONArray.Create;
      O.Add('files', A);
      for I := 0 to AFiles.Count - 1 do A.Add(AFiles[I]);
      SaveText(Temp, O.AsJSON);
    finally
      O.Free;
    end;
    {$IFDEF WINDOWS}AllowSetForegroundWindow(DWORD(-1));{$ENDIF}
    SysUtils.DeleteFile(Request);
    if not RenameFile(Temp, Request) then Exit;
  except
    Exit;
  end;
  Limit := GetTickCount64 + QWord(AWaitMS);
  while FileExists(Request) and (GetTickCount64 < Limit) do Sleep(40);
  { quem conseguir trocar o nome fica com o pedido }
  Result := not RenameFile(Request, Back);
  if not Result then SysUtils.DeleteFile(Back);
end;

function MNoteTakeRequest(AFiles: TStrings; out AMultiCAD: string): Boolean;
var
  Dir, Name, Claim: string;
  L, Text: TStringList;
  D: TJSONData;
  A: TJSONArray;
  I, K: Integer;
begin
  Result := False;
  AMultiCAD := '';
  Dir := MNoteInstanceDir;
  if Dir = '' then Exit;
  L := TStringList.Create;
  Text := TStringList.Create;
  try
    ListFiles(Dir + 'abrir-*.json', L);
    for I := 0 to L.Count - 1 do
    begin
      Name := Dir + L[I];
      { quem pediu ja saiu: o pedido e resto antigo }
      if (NumberIn(L[I]) <> Int64(GetProcessID)) and not IsMNoteProcess(NumberIn(L[I])) then
      begin
        SysUtils.DeleteFile(Name);
        Continue;
      end;
      Claim := ChangeFileExt(Name, '.' + IntToStr(GetProcessID));
      if not RenameFile(Name, Claim) then Continue;
      D := nil;
      try
        try
          Text.LoadFromFile(Claim);
          D := GetJSON(Text.Text);
          if (D is TJSONObject) and (TJSONObject(D).Get('format', '') = REQUEST_FORMAT) then
          begin
            AMultiCAD := TJSONObject(D).Get('multicad', '');
            A := TJSONObject(D).Get('files', TJSONArray(nil));
            if A <> nil then
              for K := 0 to A.Count - 1 do AFiles.Add(A.Strings[K]);
            Result := True;
          end;
        except
          Result := False;
        end;
      finally
        D.Free;
        SysUtils.DeleteFile(Claim);
      end;
      if Result then Exit;
    end;
  finally
    Text.Free;
    L.Free;
  end;
end;

end.
