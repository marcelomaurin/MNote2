program test_single_instance;

{ Dois MNote2: o segundo entrega os arquivos ao primeiro. Sem parametro, roda
  o teste; "receber N" e "entregar" sao os outros processos dele. }

{$mode objfpc}{$H+}{$codepage utf8}

uses
  {$IFDEF UNIX}cthreads, cwstring,{$ENDIF}
  Classes, SysUtils, Process, mnote_single_instance;

var
  Failures: Integer = 0;

procedure Check(AOK: Boolean; const AText: string);
begin
  if AOK then WriteLn('OK    ', AText)
  else begin Inc(Failures); WriteLn('FALHA ', AText); end;
end;

function Start(const AArgs: array of string): TProcess;
var
  I: Integer;
begin
  Result := TProcess.Create(nil);
  Result.Executable := ParamStr(0);
  for I := 0 to High(AArgs) do Result.Parameters.Add(AArgs[I]);
  Result.Execute;
end;

procedure Hold;
var
  Files: TStringList;
  Cad: string;
  Limit: QWord;
begin
  { "receber": atende um pedido; "travado": so diz que esta aberto }
  Files := TStringList.Create;
  MNoteStartReceiving;
  Limit := GetTickCount64 + 8000;
  while GetTickCount64 < Limit do
  begin
    if (ParamStr(1) = 'receber') and MNoteTakeRequest(Files, Cad) then
    begin
      Files.Add(Cad);
      Files.SaveToFile(ParamStr(2));
      Break;
    end;
    Sleep(50);
  end;
  Sleep(300);
  MNoteStopReceiving;
  Files.Free;
end;

function WaitReceiver: Boolean;
var
  I: Integer;
begin
  for I := 1 to 100 do
  begin
    if MNoteReceiverRunning then Exit(True);
    Sleep(50);
  end;
  Result := False;
end;

var
  Files, Got: TStringList;
  P: TProcess;
  OutFile, Cad: string;
  T: QWord;
  SR: TSearchRec;
  Left: Integer;
begin
  { como a LCL faz no MNote2 }
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  if (ParamStr(1) = 'receber') or (ParamStr(1) = 'travado') then
  begin
    Hold;
    Exit;
  end;
  Files := TStringList.Create;
  Got := TStringList.Create;
  Files.Add('C:\peças\suporte ação.pas');
  Files.Add('/tmp/outro.pas');
  OutFile := MNoteInstanceDir + 'recebido.txt';
  DeleteFile(OutFile);

  Check(not MNoteReceiverRunning, 'nenhum MNote2 aberto');
  Check(not MNoteHandOver(Files, '', 500), 'sem outro aberto, abre normalmente');

  with TStringList.Create do
  begin
    SaveToFile(MNoteInstanceDir + 'ativo-999999991.txt');
    Free;
  end;
  Check(not MNoteReceiverRunning, 'aviso de programa que ja saiu nao vale');
  Check(not FileExists(MNoteInstanceDir + 'ativo-999999991.txt'), 'e e apagado');

  P := Start(['receber', OutFile]);
  Check(WaitReceiver, 'o MNote2 aberto e encontrado');
  Check(MNoteHandOver(Files, 'C:\cad\multicad.exe', 5000), 'o aberto recebe o pedido');
  P.WaitOnExit;
  P.Free;
  if FileExists(OutFile) then Got.LoadFromFile(OutFile);
  Check((Got.Count = 3) and (Got[0] = Files[0]) and (Got[1] = Files[1]),
    'os arquivos chegam com acento e na ordem');
  Check((Got.Count = 3) and (Got[2] = 'C:\cad\multicad.exe'), 'o MultiCAD chega junto');
  DeleteFile(OutFile);
  Check(not MNoteReceiverRunning, 'ao fechar, o aviso sai');

  P := Start(['travado']);
  Check(WaitReceiver, 'MNote2 aberto sem responder');
  T := GetTickCount64;
  Check(not MNoteHandOver(Files, '', 700), 'sem resposta, abre normalmente');
  Check(GetTickCount64 - T < 3000, 'sem esperar demais');
  Check(P.Running, 'e o outro MNote2 continua aberto');
  Got.Clear;
  Check(not MNoteTakeRequest(Got, Cad), 'o pedido desistido nao abre depois');
  P.WaitOnExit;
  P.Free;

  Left := 0;
  if FindFirst(MNoteInstanceDir + '*', faAnyFile, SR) = 0 then
  repeat
    if (SR.Attr and faDirectory) = 0 then Inc(Left);
  until FindNext(SR) <> 0;
  FindClose(SR);
  Check(Left = 0, 'nada fica na pasta');
  Got.Free;
  Files.Free;
  WriteLn('Falhas: ', Failures);
  if Failures > 0 then Halt(1);
end.
