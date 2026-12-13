{ tFolderAudit – hộp thoại "Thông tin báo cáo": tiêu đề, phụ đề / kỳ báo cáo, số hiệu, ngày báo cáo & kiểu ngày,
  kính gửi, mức độ mật, đơn vị, người lập, chân trang, ẩn thông tin kỹ thuật, báo cáo sạch. Có dòng xem trước.
  Dùng chung cho Hồ sơ báo cáo (báo cáo dung lượng) và thẻ Phân quyền. }
unit tfa_headform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, tfa_rephead;

{ Root: thư mục gốc để xem trước mẫu {name}. Trả True nếu bấm Lưu. }
function EditReportHead(AOwner: TComponent; var H: TReportHead; const Root: string): Boolean;

implementation

uses
  Math, StrUtils, tfa_ui, tfa_brand, tfa_i18n, tfa_pro, tfa_proform;

type
  THeadForm = class(TForm)
  private
    FRoot: string;
    EdTitle, EdSub, EdNo, EdDate, EdTo, EdOrg, EdAuthor, EdFooter: TEdit;
    CbDateFmt, CbClassif: TComboBox;
    ChkHideTech, ChkClean: TCheckBox;
    LblPreview: TLabel;
    BtnOk, BtnCancel: TTfaButton;
    function Lbl(const Cap: string; X, Y: Integer): TLabel;
    function Ed(X, Y, W: Integer; const AHint: string = ''): TEdit;
    procedure Changed(Sender: TObject);
    procedure CleanChange(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent; const ARoot: string);
    procedure SetHead(const H: TReportHead);
    function GetHead(const Base: TReportHead): TReportHead;
  end;

function THeadForm.Lbl(const Cap: string; X, Y: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
  Result.Caption := Cap;
  Result.ShowAccelChar := False;
  Result.SetBounds(X, Y + S(4), S(130), S(20));
  Result.Font.Color := ClrText;
end;

function THeadForm.Ed(X, Y, W: Integer; const AHint: string): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(X, Y, W, S(26));
  Result.TextHint := AHint;
  Result.OnChange := @Changed;
end;

constructor THeadForm.CreateDlg(AOwner: TComponent; const ARoot: string);
var
  x0, x1, y, w: Integer;
  i: Integer;
  l: TLabel;
begin
  inherited CreateNew(AOwner, 1);
  FRoot := ARoot;
  Caption := _('Thông tin báo cáo');
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(16);
  x1 := x0 + S(136);
  w := S(520);
  ClientWidth := x1 + w + S(16);
  y := S(14);
  Lbl(_('Tiêu đề'), x0, y);
  EdTitle := Ed(x1, y, w, _('VD: Báo cáo dung lượng tháng {month}/{year}'));
  Inc(y, S(32));
  Lbl(_('Phụ đề / kỳ báo cáo'), x0, y);
  EdSub := Ed(x1, y, w, _('VD: Kỳ báo cáo: Quý {quarter}/{year}'));
  Inc(y, S(32));
  Lbl(_('Số hiệu'), x0, y);
  EdNo := Ed(x1, y, S(200), 'VD: BC-{year}-01/CNTT');
  l := Lbl(_('Mức độ mật'), x1 + S(212), y);
  l.Width := S(90);
  CbClassif := TComboBox.Create(Self);
  CbClassif.Parent := Self;
  CbClassif.SetBounds(x1 + S(300), y, w - S(300), S(26));
  for i := 1 to High(HEAD_CLASSIFS) do
    CbClassif.Items.Add(_(HEAD_CLASSIFS[i]));
  CbClassif.TextHint := _('(không)');
  CbClassif.OnChange := @Changed;
  Inc(y, S(32));
  Lbl(_('Ngày báo cáo'), x0, y);
  EdDate := Ed(x1, y, S(200), _('trống = ngày quét / lập'));
  l := Lbl(_('Kiểu ngày'), x1 + S(212), y);
  l.Width := S(90);
  CbDateFmt := TComboBox.Create(Self);
  CbDateFmt.Parent := Self;
  CbDateFmt.Style := csDropDownList;
  CbDateFmt.SetBounds(x1 + S(300), y, w - S(300), S(26));
  for i := 0 to DATE_STYLE_COUNT - 1 do
    CbDateFmt.Items.Add(FmtDateStyle(Now, i));
  CbDateFmt.OnChange := @Changed;
  Inc(y, S(32));
  Lbl(_('Kính gửi'), x0, y);
  EdTo := Ed(x1, y, w, _('VD: Ban Giám đốc'));
  Inc(y, S(32));
  Lbl(_('@org|Đơn vị'), x0, y);
  EdOrg := Ed(x1, y, S(240));
  l := Lbl(_('Người lập'), x1 + S(252), y);
  l.Width := S(70);
  EdAuthor := Ed(x1 + S(322), y, w - S(322));
  Inc(y, S(32));
  Lbl(_('Chân trang'), x0, y);
  EdFooter := Ed(x1, y, w, _('VD: Tài liệu nội bộ – không phát tán'));
  Inc(y, S(34));
  ChkHideTech := TCheckBox.Create(Self);
  ChkHideTech.Parent := Self;
  ChkHideTech.SetBounds(x1, y, w, S(22));
  ChkHideTech.Caption := _('Ẩn thông tin kỹ thuật (máy, tài khoản chạy, thời gian quét, hồ sơ)');
  ChkHideTech.OnChange := @Changed;
  Inc(y, S(26));
  ChkClean := TCheckBox.Create(Self);
  ChkClean.Parent := Self;
  ChkClean.SetBounds(x1, y, w, S(22));
  ChkClean.Caption := _('Báo cáo sạch (không ghi tên, logo, chân trang ') + AppName + ')' + ProSuffix;
  ChkClean.OnChange := @CleanChange;
  Inc(y, S(30));
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.WordWrap := True;
  l.AutoSize := False;
  l.SetBounds(x0, y, ClientWidth - 2 * x0, S(36));
  l.Font.Color := ClrMuted;
  l.Caption := _('Mẫu dùng được: ') + _(HEAD_PLACEHOLDERS) + '.';
  Inc(y, S(40));
  LblPreview := TLabel.Create(Self);
  LblPreview.Parent := Self;
  LblPreview.WordWrap := True;
  LblPreview.AutoSize := False;
  LblPreview.ShowAccelChar := False;
  LblPreview.SetBounds(x0, y, ClientWidth - 2 * x0, S(58));
  LblPreview.Font.Color := ClrInk;
  LblPreview.Color := ClrSoft;
  LblPreview.Transparent := False;
  Inc(y, S(70));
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

procedure THeadForm.SetHead(const H: TReportHead);
begin
  EdTitle.Text := H.Title;
  EdSub.Text := H.Subtitle;
  EdNo.Text := H.DocNo;
  EdDate.Text := H.DocDate;
  CbDateFmt.ItemIndex := H.DateFmt mod 3;
  CbClassif.Text := H.Classif;
  EdTo.Text := H.Recipient;
  EdOrg.Text := H.Org;
  EdAuthor.Text := H.Author;
  EdFooter.Text := H.Footer;
  ChkHideTech.Checked := H.HideTech;
  ChkClean.Checked := H.Clean;
  Changed(nil);
end;

function THeadForm.GetHead(const Base: TReportHead): TReportHead;
begin
  Result := Base;
  Result.Title := Trim(EdTitle.Text);
  Result.Subtitle := Trim(EdSub.Text);
  Result.DocNo := Trim(EdNo.Text);
  Result.DocDate := Trim(EdDate.Text);
  Result.DateFmt := Max(0, CbDateFmt.ItemIndex);
  Result.Classif := Trim(CbClassif.Text);
  Result.Recipient := Trim(EdTo.Text);
  Result.Org := Trim(EdOrg.Text);
  Result.Author := Trim(EdAuthor.Text);
  Result.Footer := Trim(EdFooter.Text);
  Result.HideTech := ChkHideTech.Checked;
  Result.Clean := ChkClean.Checked;
end;

{ báo cáo sạch là tính năng PRO (quy tắc chung tKit – tGKIT) }
procedure THeadForm.CleanChange(Sender: TObject);
begin
  // chỉ khi người dùng bấm (nạp cấu hình cũ thì để nguyên – lúc ghi file ProClean vẫn chặn)
  if ChkClean.Checked and ChkClean.Focused and not ProAllowed(pfCleanReport) then
  begin
    ChkClean.Checked := False;
    ProLockedDlg(pfCleanReport);
  end;
  Changed(Sender);
end;

procedure THeadForm.Changed(Sender: TObject);
var
  h: TReportHead;
  s: string;
begin
  if (LblPreview = nil) or (CbDateFmt = nil) then
    Exit;
  h := GetHead(DefaultReportHead);
  s := _('Xem trước: ') + IfThen(h.DocNo <> '', _('Số: ') + HeadExpand(h.DocNo, FRoot, Now) + '  ·  ') +
    IfThen(h.Classif <> '', '[' + h.Classif + ']  ·  ') + HeadExpand(h.Title, FRoot, Now) +
    IfThen(h.Subtitle <> '', ' – ' + HeadExpand(h.Subtitle, FRoot, Now)) + LineEnding +
    _('Ngày báo cáo: ') + HeadDate(h, FRoot, Now) +
    IfThen(h.Recipient <> '', _('  ·  Kính gửi: ') + HeadExpand(h.Recipient, FRoot, Now)) +
    IfThen(h.Footer <> '', LineEnding + _('Chân trang: ') + HeadExpand(h.Footer, FRoot, Now));
  LblPreview.Caption := s;
end;

procedure THeadForm.OkClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure THeadForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function EditReportHead(AOwner: TComponent; var H: TReportHead; const Root: string): Boolean;
var
  f: THeadForm;
begin
  f := THeadForm.CreateDlg(AOwner, Root);
  try
    f.SetHead(H);
    Result := f.ShowModal = mrOk;
    if Result then
      H := f.GetHead(H);
  finally
    f.Free;
  end;
end;

end.
