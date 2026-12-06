{ tFolderAudit – hộp thoại "Nhóm mã quyền tự đặt": mỗi dòng "Tên = mã icacls / mã icacls : ghi chú".
  Chỉ đổi cách hiển thị / xuất (bật ở menu Hiển thị hoặc khi xuất báo cáo), không đổi việc kiểm tra. }
unit tfa_permcodeform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls;

{ Map: chuỗi CodeMap (tfa_permcode); Use: bật hiển thị theo nhóm tự đặt. True nếu bấm Lưu. }
function EditCodeMap(AOwner: TComponent; var Map: string; var Use: Boolean): Boolean;

implementation

uses
  Dialogs, tfa_ui, tfa_permcode, tfa_i18n;

type
  TCodeForm = class(TForm)
  private
    Memo: TMemo;
    ChkUse: TCheckBox;
    LblErr: TLabel;
    BtnOk, BtnCancel: TTfaButton;
    procedure Changed(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent);
  end;

constructor TCodeForm.CreateDlg(AOwner: TComponent);
var
  x0, y, w: Integer;
  l: TLabel;
  i: Integer;
  std: TStringArray;

  function Lbl(const Cap: string; H: Integer; Muted: Boolean): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.Caption := Cap;
    Result.ShowAccelChar := False;
    Result.WordWrap := True;
    Result.AutoSize := False;
    Result.SetBounds(x0, y, w, H);
    if Muted then
      Result.Font.Color := ClrMuted
    else
      Result.Font.Color := ClrText;
    Inc(y, H + S(4));
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Nhóm mã quyền tự đặt');
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(16);
  w := S(620);
  ClientWidth := w + 2 * x0;
  y := S(12);
  l := Lbl(_('Mã chuẩn icacls (Windows) – luôn dùng khi kiểm tra và lưu lịch sử:'), S(20), False);
  l.Font.Style := [fsBold];
  std := StdCodeLegend;
  for i := 0 to High(std) do
    Lbl('   ' + std[i], S(18), True);
  Inc(y, S(6));
  l := Lbl(_('Nhóm tự đặt – mỗi dòng: Tên = mã / mã : ghi chú'), S(20), False);
  l.Font.Style := [fsBold];
  Lbl(_('VD:  R1 = R / RX : Chỉ đọc        RW = M / F : Đọc ghi        DOC = RX,W : Đọc & ghi, không xoá') + LineEnding +
    _('Tên nhóm không được trùng mã của icacls (N, F, M, RX, R, W, D, RD, WD…); mỗi mã chỉ thuộc một nhóm;') + ' ' +
    _('mã không thuộc nhóm nào giữ nguyên mã icacls. Dấu * (quyền đặc biệt) giữ nguyên sau tên nhóm.'), S(56), True);
  Memo := TMemo.Create(Self);
  Memo.Parent := Self;
  Memo.SetBounds(x0, y, w, S(130));
  Memo.ScrollBars := ssAutoVertical;
  Memo.Font.Name := 'Consolas';
  Memo.OnChange := @Changed;
  Inc(y, S(136));
  LblErr := Lbl('', S(40), False);
  LblErr.Font.Color := ClrDanger;
  ChkUse := TCheckBox.Create(Self);
  ChkUse.Parent := Self;
  ChkUse.Caption := _('Hiển thị và xuất báo cáo theo nhóm tự đặt (chú giải ghi rõ nhóm gồm mã icacls nào)');
  ChkUse.SetBounds(x0, y, w, S(24));
  Inc(y, S(36));
  BtnCancel := TTfaButton.Create(Self);
  BtnCancel.Parent := Self;
  BtnCancel.Kind := bkLight;
  BtnCancel.Caption := _('Huỷ');
  BtnCancel.SetBounds(ClientWidth - S(126), y, S(110), S(36));
  BtnCancel.OnClick := @CancelClick;
  BtnOk := TTfaButton.Create(Self);
  BtnOk.Parent := Self;
  BtnOk.Kind := bkPrimary;
  BtnOk.Upper := True;
  BtnOk.Icon := 'check';
  BtnOk.Caption := _('Lưu');
  BtnOk.SetBounds(ClientWidth - S(256), y, S(120), S(36));
  BtnOk.OnClick := @OkClick;
  ClientHeight := y + S(52);
end;

procedure TCodeForm.Changed(Sender: TObject);
var
  e: string;
begin
  LinesToCodeMap(Memo.Text, e);
  LblErr.Caption := e;
end;

procedure TCodeForm.OkClick(Sender: TObject);
var
  e: string;
begin
  LinesToCodeMap(Memo.Text, e);
  if (e <> '') and (MessageDlg(Caption, e + LineEnding + LineEnding + _('Bỏ các dòng sai và lưu phần còn lại?'),
    mtWarning, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  ModalResult := mrOk;
end;

procedure TCodeForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function EditCodeMap(AOwner: TComponent; var Map: string; var Use: Boolean): Boolean;
var
  f: TCodeForm;
  e: string;
begin
  f := TCodeForm.CreateDlg(AOwner);
  try
    f.Memo.Text := CodeMapToLines(Map);
    f.ChkUse.Checked := Use;
    f.Changed(nil);
    Result := f.ShowModal = mrOk;
    if Result then
    begin
      Map := LinesToCodeMap(f.Memo.Text, e);
      Use := f.ChkUse.Checked and (Map <> '');
    end;
  finally
    f.Free;
  end;
end;

end.
