unit sobre;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, LCLIntf, LCLVersion;

type

  { TfrmSobre }

  TfrmSobre = class(TForm)
    Bevel1: TBevel;
    btnFechar: TButton;
    Image1: TImage;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    lblBuildInfo: TLabel;
    lblDescricao: TLabel;
    lblSite: TLabel;
    lbversao: TLabel;
    procedure btnFecharClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure Image1Click(Sender: TObject);
    procedure Image1DblClick(Sender: TObject);
    procedure Label4Click(Sender: TObject);
    procedure Label4DblClick(Sender: TObject);
    procedure lblSiteClick(Sender: TObject);
  private
    { private declarations }
  public
    { public declarations }
  end;

var
  frmSobre: TfrmSobre;

implementation

uses
  mnote_visual_identity;

{$R *.lfm}

{ TfrmSobre }

procedure TfrmSobre.FormCreate(Sender: TObject);
begin
  MNoteApplyVisualIdentity(Self);

  Label3.Font.Size := 14;
  Label3.Font.Style := [fsBold];

  lblDescricao.Font.Color := clGrayText;
  lblBuildInfo.Caption := 'Compilado em ' + {$I %DATE%} + '  |  FPC ' + {$I %FPCVERSION%} +
    '  |  LCL ' + lcl_version;
  lblBuildInfo.Font.Size := 8;
  lblBuildInfo.Font.Color := clGrayText;

  lblSite.Font.Color := clHighlight;
  lblSite.Font.Style := [fsUnderline];
  lblSite.Cursor := crHandPoint;
end;

procedure TfrmSobre.btnFecharClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmSobre.lblSiteClick(Sender: TObject);
begin
  OpenURL('https://github.com/marcelomaurin/MNote2');
end;

procedure TfrmSobre.Image1Click(Sender: TObject);
begin

end;

procedure TfrmSobre.Image1DblClick(Sender: TObject);
begin

end;

procedure TfrmSobre.Label4Click(Sender: TObject);
begin

end;

procedure TfrmSobre.Label4DblClick(Sender: TObject);
begin

end;

end.
