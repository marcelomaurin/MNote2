unit mnote_hash_tools;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Clipbrd, md5, sha1;

type
  TMNoteHashKind = (mhkMD5, mhkSHA1, mhkSHA256, mhkSHA512);

  { TfrmHashTools }

  TfrmHashTools = class(TForm)
  private
    FMeInput: TMemo;
    FEdFile: TEdit;
    FEdMD5: TEdit;
    FEdSHA1: TEdit;
    FEdSHA256: TEdit;
    FEdSHA512: TEdit;
    procedure ComputeFromTextClick(Sender: TObject);
    procedure BrowseFileClick(Sender: TObject);
    procedure ComputeFromFileClick(Sender: TObject);
    procedure CopyMD5Click(Sender: TObject);
    procedure CopySHA1Click(Sender: TObject);
    procedure CopySHA256Click(Sender: TObject);
    procedure CopySHA512Click(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure FormCloseHandler(Sender: TObject; var CloseAction: TCloseAction);
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetInitialText(const AText: string);
  end;

function ComputeHashString(AKind: TMNoteHashKind; const AText: string): string;
function ComputeHashFile(AKind: TMNoteHashKind; const AFileName: string): string;
function HashKindName(AKind: TMNoteHashKind): string;
procedure ShowHashToolsWindow(AOwner: TComponent; const AInitialText: string = '');

implementation

uses mnote_i18n,
  mnote_visual_identity;

var
  GHashToolsWindow: TfrmHashTools = nil;

{ --- SHA-256 (FIPS 180-4) --- }

const
  SHA256_K: array[0..63] of Cardinal = (
    $428a2f98, $71374491, $b5c0fbcf, $e9b5dba5, $3956c25b, $59f111f1, $923f82a4, $ab1c5ed5,
    $d807aa98, $12835b01, $243185be, $550c7dc3, $72be5d74, $80deb1fe, $9bdc06a7, $c19bf174,
    $e49b69c1, $efbe4786, $0fc19dc6, $240ca1cc, $2de92c6f, $4a7484aa, $5cb0a9dc, $76f988da,
    $983e5152, $a831c66d, $b00327c8, $bf597fc7, $c6e00bf3, $d5a79147, $06ca6351, $14292967,
    $27b70a85, $2e1b2138, $4d2c6dfc, $53380d13, $650a7354, $766a0abb, $81c2c92e, $92722c85,
    $a2bfe8a1, $a81a664b, $c24b8b70, $c76c51a3, $d192e819, $d6990624, $f40e3585, $106aa070,
    $19a4c116, $1e376c08, $2748774c, $34b0bcb5, $391c0cb3, $4ed8aa4a, $5b9cca4f, $682e6ff3,
    $748f82ee, $78a5636f, $84c87814, $8cc70208, $90befffa, $a4506ceb, $bef9a3f7, $c67178f2
  );

  SHA512_K: array[0..79] of QWord = (
    $428a2f98d728ae22, $7137449123ef65cd, $b5c0fbcfec4d3b2f, $e9b5dba58189dbbc,
    $3956c25bf348b538, $59f111f1b605d019, $923f82a4af194f9b, $ab1c5ed5da6d8118,
    $d807aa98a3030242, $12835b0145706fbe, $243185be4ee4b28c, $550c7dc3d5ffb4e2,
    $72be5d74f27b896f, $80deb1fe3b1696b1, $9bdc06a725c71235, $c19bf174cf692694,
    $e49b69c19ef14ad2, $efbe4786384f25e3, $0fc19dc68b8cd5b5, $240ca1cc77ac9c65,
    $2de92c6f592b0275, $4a7484aa6ea6e483, $5cb0a9dcbd41fbd4, $76f988da831153b5,
    $983e5152ee66dfab, $a831c66d2db43210, $b00327c898fb213f, $bf597fc7beef0ee4,
    $c6e00bf33da88fc2, $d5a79147930aa725, $06ca6351e003826f, $142929670a0e6e70,
    $27b70a8546d22ffc, $2e1b21385c26c926, $4d2c6dfc5ac42aed, $53380d139d95b3df,
    $650a73548baf63de, $766a0abb3c77b2a8, $81c2c92e47edaee6, $92722c851482353b,
    $a2bfe8a14cf10364, $a81a664bbc423001, $c24b8b70d0f89791, $c76c51a30654be30,
    $d192e819d6ef5218, $d69906245565a910, $f40e35855771202a, $106aa07032bbd1b8,
    $19a4c116b8d2d0c8, $1e376c085141ab53, $2748774cdf8eeb99, $34b0bcb5e19b48a8,
    $391c0cb3c5c95a63, $4ed8aa4ae3418acb, $5b9cca4f7763e373, $682e6ff3d6b2b8a3,
    $748f82ee5defb2fc, $78a5636f43172f60, $84c87814a1f0ab72, $8cc702081a6439ec,
    $90befffa23631e28, $a4506cebde82bde9, $bef9a3f7b2c67915, $c67178f2e372532b,
    $ca273eceea26619c, $d186b8c721c0c207, $eada7dd6cde0eb1e, $f57d4f7fee6ed178,
    $06f067aa72176fba, $0a637dc5a2c898a6, $113f9804bef90dae, $1b710b35131c471b,
    $28db77f523047d84, $32caab7b40c72493, $3c9ebe0a15c9bebc, $431d67c49c100d4c,
    $4cc5d4becb3e42b6, $597f299cfc657e2a, $5fcb6fab3ad6faec, $6c44198c4a475817
  );

function Ror32(X: Cardinal; N: Byte): Cardinal; inline;
begin
  Result := (X shr N) or (X shl (32 - N));
end;

function Ror64(X: QWord; N: Byte): QWord; inline;
begin
  Result := (X shr N) or (X shl (64 - N));
end;

function ComputeSHA256Stream(AStream: TStream): string;
var
  H: array[0..7] of Cardinal;
  W: array[0..63] of Cardinal;
  Block: array[0..63] of Byte;
  Buf: array[0..8191] of Byte;
  TotalBytes: QWord;
  BufLen, I, J, Rem: Integer;
  A, B, C, D, E, F, G, HH, S0, S1, Ch, Maj, T1, T2: Cardinal;

  procedure CompressBlock;
  var
    K: Integer;
  begin
    for K := 0 to 15 do
      W[K] := (Cardinal(Block[K * 4]) shl 24) or (Cardinal(Block[K * 4 + 1]) shl 16) or
              (Cardinal(Block[K * 4 + 2]) shl 8) or Cardinal(Block[K * 4 + 3]);
    for K := 16 to 63 do
    begin
      S0 := Ror32(W[K - 15], 7) xor Ror32(W[K - 15], 18) xor (W[K - 15] shr 3);
      S1 := Ror32(W[K - 2], 17) xor Ror32(W[K - 2], 19) xor (W[K - 2] shr 10);
      W[K] := W[K - 16] + S0 + W[K - 7] + S1;
    end;
    A := H[0]; B := H[1]; C := H[2]; D := H[3];
    E := H[4]; F := H[5]; G := H[6]; HH := H[7];
    for K := 0 to 63 do
    begin
      S1 := Ror32(E, 6) xor Ror32(E, 11) xor Ror32(E, 25);
      Ch := (E and F) xor ((not E) and G);
      T1 := HH + S1 + Ch + SHA256_K[K] + W[K];
      S0 := Ror32(A, 2) xor Ror32(A, 13) xor Ror32(A, 22);
      Maj := (A and B) xor (A and C) xor (B and C);
      T2 := S0 + Maj;
      HH := G; G := F; F := E; E := D + T1;
      D := C; C := B; B := A; A := T1 + T2;
    end;
    H[0] := H[0] + A; H[1] := H[1] + B; H[2] := H[2] + C; H[3] := H[3] + D;
    H[4] := H[4] + E; H[5] := H[5] + F; H[6] := H[6] + G; H[7] := H[7] + HH;
  end;

begin
  H[0] := $6a09e667; H[1] := $bb67ae85; H[2] := $3c6ef372; H[3] := $a54ff53a;
  H[4] := $510e527f; H[5] := $9b05688c; H[6] := $1f83d9ab; H[7] := $5be0cd19;

  TotalBytes := 0;
  BufLen := 0;
  repeat
    I := AStream.Read(Buf[0], SizeOf(Buf));
    if I > 0 then
    begin
      Inc(TotalBytes, QWord(I));
      J := 0;
      while J < I do
      begin
        Rem := 64 - BufLen;
        if I - J < Rem then
          Rem := I - J;
        Move(Buf[J], Block[BufLen], Rem);
        Inc(BufLen, Rem);
        Inc(J, Rem);
        if BufLen = 64 then
        begin
          CompressBlock;
          BufLen := 0;
        end;
      end;
    end;
  until I = 0;

  Block[BufLen] := $80;
  Inc(BufLen);
  if BufLen > 56 then
  begin
    if BufLen < 64 then
      FillChar(Block[BufLen], 64 - BufLen, 0);
    CompressBlock;
    BufLen := 0;
  end;
  if BufLen < 56 then
    FillChar(Block[BufLen], 56 - BufLen, 0);

  TotalBytes := TotalBytes * 8;
  for I := 0 to 7 do
    Block[56 + I] := Byte((TotalBytes shr ((7 - I) * 8)) and $FF);
  CompressBlock;

  Result := '';
  for I := 0 to 7 do
    Result := Result + LowerCase(IntToHex(H[I], 8));
end;

function ComputeSHA512Stream(AStream: TStream): string;
var
  H: array[0..7] of QWord;
  W: array[0..79] of QWord;
  Block: array[0..127] of Byte;
  Buf: array[0..8191] of Byte;
  TotalBytes: QWord;
  BufLen, I, J, Rem: Integer;
  A, B, C, D, E, F, G, HH, S0, S1, Ch, Maj, T1, T2: QWord;

  procedure CompressBlock;
  var
    K, BIdx: Integer;
  begin
    for K := 0 to 15 do
    begin
      BIdx := K * 8;
      W[K] := (QWord(Block[BIdx]) shl 56) or (QWord(Block[BIdx + 1]) shl 48) or
              (QWord(Block[BIdx + 2]) shl 40) or (QWord(Block[BIdx + 3]) shl 32) or
              (QWord(Block[BIdx + 4]) shl 24) or (QWord(Block[BIdx + 5]) shl 16) or
              (QWord(Block[BIdx + 6]) shl 8) or QWord(Block[BIdx + 7]);
    end;
    for K := 16 to 79 do
    begin
      S0 := Ror64(W[K - 15], 1) xor Ror64(W[K - 15], 8) xor (W[K - 15] shr 7);
      S1 := Ror64(W[K - 2], 19) xor Ror64(W[K - 2], 61) xor (W[K - 2] shr 6);
      W[K] := W[K - 16] + S0 + W[K - 7] + S1;
    end;
    A := H[0]; B := H[1]; C := H[2]; D := H[3];
    E := H[4]; F := H[5]; G := H[6]; HH := H[7];
    for K := 0 to 79 do
    begin
      S1 := Ror64(E, 14) xor Ror64(E, 18) xor Ror64(E, 41);
      Ch := (E and F) xor ((not E) and G);
      T1 := HH + S1 + Ch + SHA512_K[K] + W[K];
      S0 := Ror64(A, 28) xor Ror64(A, 34) xor Ror64(A, 39);
      Maj := (A and B) xor (A and C) xor (B and C);
      T2 := S0 + Maj;
      HH := G; G := F; F := E; E := D + T1;
      D := C; C := B; B := A; A := T1 + T2;
    end;
    H[0] := H[0] + A; H[1] := H[1] + B; H[2] := H[2] + C; H[3] := H[3] + D;
    H[4] := H[4] + E; H[5] := H[5] + F; H[6] := H[6] + G; H[7] := H[7] + HH;
  end;

begin
  H[0] := $6a09e667f3bcc908; H[1] := $bb67ae8584caa73b;
  H[2] := $3c6ef372fe94f82b; H[3] := $a54ff53a5f1d36f1;
  H[4] := $510e527fade682d1; H[5] := $9b05688c2b3e6c1f;
  H[6] := $1f83d9abfb41bd6b; H[7] := $5be0cd19137e2179;

  TotalBytes := 0;
  BufLen := 0;
  repeat
    I := AStream.Read(Buf[0], SizeOf(Buf));
    if I > 0 then
    begin
      Inc(TotalBytes, QWord(I));
      J := 0;
      while J < I do
      begin
        Rem := 128 - BufLen;
        if I - J < Rem then
          Rem := I - J;
        Move(Buf[J], Block[BufLen], Rem);
        Inc(BufLen, Rem);
        Inc(J, Rem);
        if BufLen = 128 then
        begin
          CompressBlock;
          BufLen := 0;
        end;
      end;
    end;
  until I = 0;

  Block[BufLen] := $80;
  Inc(BufLen);
  if BufLen > 112 then
  begin
    if BufLen < 128 then
      FillChar(Block[BufLen], 128 - BufLen, 0);
    CompressBlock;
    BufLen := 0;
  end;
  if BufLen < 112 then
    FillChar(Block[BufLen], 112 - BufLen, 0);

  TotalBytes := TotalBytes * 8;
  FillChar(Block[112], 8, 0);
  for I := 0 to 7 do
    Block[120 + I] := Byte((TotalBytes shr ((7 - I) * 8)) and $FF);
  CompressBlock;

  Result := '';
  for I := 0 to 7 do
    Result := Result + LowerCase(IntToHex(H[I], 16));
end;

function HashKindName(AKind: TMNoteHashKind): string;
begin
  case AKind of
    mhkMD5: Result := 'MD5';
    mhkSHA1: Result := 'SHA-1';
    mhkSHA256: Result := 'SHA-256';
    mhkSHA512: Result := 'SHA-512';
  else
    Result := 'Hash';
  end;
end;

function ComputeHashString(AKind: TMNoteHashKind; const AText: string): string;
var
  MS: TMemoryStream;
begin
  case AKind of
    mhkMD5:
      Result := LowerCase(MD5Print(MD5String(AText)));
    mhkSHA1:
      Result := LowerCase(SHA1Print(SHA1String(AText)));
    mhkSHA256, mhkSHA512:
      begin
        MS := TMemoryStream.Create;
        try
          if Length(AText) > 0 then
            MS.WriteBuffer(AText[1], Length(AText));
          MS.Position := 0;
          if AKind = mhkSHA256 then
            Result := ComputeSHA256Stream(MS)
          else
            Result := ComputeSHA512Stream(MS);
        finally
          MS.Free;
        end;
      end;
  else
    Result := '';
  end;
end;

function ComputeHashFile(AKind: TMNoteHashKind; const AFileName: string): string;
var
  FS: TFileStream;
begin
  Result := '';
  if not FileExists(AFileName) then
    Exit;

  case AKind of
    mhkMD5:
      Result := LowerCase(MD5Print(MD5File(AFileName)));
    mhkSHA1:
      Result := LowerCase(SHA1Print(SHA1File(AFileName)));
    mhkSHA256, mhkSHA512:
      begin
        FS := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
        try
          if AKind = mhkSHA256 then
            Result := ComputeSHA256Stream(FS)
          else
            Result := ComputeSHA512Stream(FS);
        finally
          FS.Free;
        end;
      end;
  end;
end;

procedure ShowHashToolsWindow(AOwner: TComponent; const AInitialText: string);
begin
  if GHashToolsWindow = nil then
    GHashToolsWindow := TfrmHashTools.Create(AOwner);
  GHashToolsWindow.SetInitialText(AInitialText);
  if GHashToolsWindow.WindowState = wsMinimized then
    GHashToolsWindow.WindowState := wsNormal;
  GHashToolsWindow.Show;
  GHashToolsWindow.BringToFront;
  GHashToolsWindow.SetFocus;
end;

{ TfrmHashTools }

constructor TfrmHashTools.Create(AOwner: TComponent);
var
  Panel: TPanel;
  Lbl: TLabel;
  Btn: TButton;

  procedure AddHashRow(const ACaption: string; ATop: Integer;
    out AEdit: TEdit; AOnCopy: TNotifyEvent);
  var
    RowLbl: TLabel;
    CopyBtn: TButton;
  begin
    RowLbl := TLabel.Create(Self);
    RowLbl.Parent := Panel;
    RowLbl.Caption := ACaption;
    RowLbl.SetBounds(14, ATop + 4, 70, 16);

    AEdit := TEdit.Create(Self);
    AEdit.Parent := Panel;
    AEdit.ReadOnly := True;
    AEdit.SetBounds(88, ATop, 520, 24);
    AEdit.Anchors := [akLeft, akTop, akRight];

    CopyBtn := TButton.Create(Self);
    CopyBtn.Parent := Panel;
    CopyBtn.Caption := MNoteUI('Copiar');
    CopyBtn.SetBounds(616, ATop - 1, 80, 26);
    CopyBtn.Anchors := [akTop, akRight];
    CopyBtn.OnClick := AOnCopy;
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := MNoteUI('Ferramentas de Hash (MD5 / SHA-1 / SHA-256 / SHA-512)');
  Position := poScreenCenter;
  Width := 720;
  Height := 480;
  Constraints.MinWidth := 620;
  Constraints.MinHeight := 430;
  OnClose := @FormCloseHandler;

  Panel := TPanel.Create(Self);
  Panel.Parent := Self;
  Panel.Align := alClient;
  Panel.BevelOuter := bvNone;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Panel;
  Lbl.Caption := MNoteUI('Texto para gerar hash:');
  Lbl.SetBounds(14, 12, 200, 16);

  FMeInput := TMemo.Create(Self);
  FMeInput.Parent := Panel;
  FMeInput.SetBounds(14, 32, 682, 110);
  FMeInput.Anchors := [akLeft, akTop, akRight];
  FMeInput.ScrollBars := ssVertical;

  Btn := TButton.Create(Self);
  Btn.Parent := Panel;
  Btn.Caption := MNoteUI('Gerar Hashes do Texto');
  Btn.SetBounds(14, 148, 170, 28);
  Btn.OnClick := @ComputeFromTextClick;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Panel;
  Lbl.Caption := MNoteUI('Arquivo:');
  Lbl.SetBounds(14, 190, 60, 16);

  FEdFile := TEdit.Create(Self);
  FEdFile.Parent := Panel;
  FEdFile.SetBounds(88, 186, 408, 24);
  FEdFile.Anchors := [akLeft, akTop, akRight];

  Btn := TButton.Create(Self);
  Btn.Parent := Panel;
  Btn.Caption := MNoteUI('Buscar...');
  Btn.SetBounds(504, 185, 84, 26);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @BrowseFileClick;

  Btn := TButton.Create(Self);
  Btn.Parent := Panel;
  Btn.Caption := MNoteUI('Gerar Arquivo');
  Btn.SetBounds(594, 185, 102, 26);
  Btn.Anchors := [akTop, akRight];
  Btn.OnClick := @ComputeFromFileClick;

  AddHashRow('MD5:', 232, FEdMD5, @CopyMD5Click);
  AddHashRow('SHA-1:', 268, FEdSHA1, @CopySHA1Click);
  AddHashRow('SHA-256:', 304, FEdSHA256, @CopySHA256Click);
  AddHashRow('SHA-512:', 340, FEdSHA512, @CopySHA512Click);

  Btn := TButton.Create(Self);
  Btn.Parent := Panel;
  Btn.Caption := MNoteUI('Fechar');
  Btn.Cancel := True;
  Btn.SetBounds(606, 392, 90, 30);
  Btn.Anchors := [akRight, akBottom];
  Btn.OnClick := @CloseClick;

  MNoteApplyVisualIdentity(Self);
end;

procedure TfrmHashTools.SetInitialText(const AText: string);
begin
  if AText <> '' then
  begin
    FMeInput.Text := AText;
    ComputeFromTextClick(Self);
  end;
end;

procedure TfrmHashTools.ComputeFromTextClick(Sender: TObject);
var
  S: string;
begin
  S := FMeInput.Text;
  FEdMD5.Text := ComputeHashString(mhkMD5, S);
  FEdSHA1.Text := ComputeHashString(mhkSHA1, S);
  FEdSHA256.Text := ComputeHashString(mhkSHA256, S);
  FEdSHA512.Text := ComputeHashString(mhkSHA512, S);
end;

procedure TfrmHashTools.BrowseFileClick(Sender: TObject);
var
  Dlg: TOpenDialog;
begin
  Dlg := TOpenDialog.Create(Self);
  try
    if Dlg.Execute then
    begin
      FEdFile.Text := Dlg.FileName;
      ComputeFromFileClick(Self);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TfrmHashTools.ComputeFromFileClick(Sender: TObject);
var
  FN: string;
begin
  FN := Trim(FEdFile.Text);
  if (FN = '') or (not FileExists(FN)) then
  begin
    ShowMessage(MNoteUI('Selecione um arquivo válido.'));
    Exit;
  end;
  FEdMD5.Text := ComputeHashFile(mhkMD5, FN);
  FEdSHA1.Text := ComputeHashFile(mhkSHA1, FN);
  FEdSHA256.Text := ComputeHashFile(mhkSHA256, FN);
  FEdSHA512.Text := ComputeHashFile(mhkSHA512, FN);
end;

procedure TfrmHashTools.CopyMD5Click(Sender: TObject);
begin
  Clipboard.AsText := FEdMD5.Text;
end;

procedure TfrmHashTools.CopySHA1Click(Sender: TObject);
begin
  Clipboard.AsText := FEdSHA1.Text;
end;

procedure TfrmHashTools.CopySHA256Click(Sender: TObject);
begin
  Clipboard.AsText := FEdSHA256.Text;
end;

procedure TfrmHashTools.CopySHA512Click(Sender: TObject);
begin
  Clipboard.AsText := FEdSHA512.Text;
end;

procedure TfrmHashTools.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmHashTools.FormCloseHandler(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  if GHashToolsWindow = Self then
    GHashToolsWindow := nil;
end;

end.
