{ tFolderAudit – TrungLap: hộp thoại CẢNH BÁO NGHIÊM TRỌNG trước khi xử lý file trùng (bậc 2–5).
  Nút thực hiện chỉ bật khi đã tích "Tôi đã đọc và hiểu…"; bậc 4 (hard link) và 5 (xoá vĩnh viễn) phải gõ thêm
  đúng số file sẽ xử lý. Nút mặc định là Huỷ. }
unit tfa_dupwarn;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Dialogs;

{ QuarDir: thư mục cách ly (chỉ với bậc 2 – người dùng đổi được). Trả True nếu xác nhận. }
function ConfirmDupAction(AOwner: TComponent; Action, Count: Integer; Bytes: Int64; var QuarDir: string;
  const Root: string; ForCmp: Boolean = False): Boolean;

implementation

uses
  Math, tfa_ui, tfa_brand, tfa_i18n, tfa_fmt, tfa_dupact, tfa_sys, tfa_profiles, tfa_cmpdel;

type
  TDupWarnForm = class(TForm)
  private
    FAction, FCount: Integer;
    Band: TPanel;
    ChkAgree: TCheckBox;
    EdType: TEdit;
    EdQuar: TEdit;
    BtnGo, BtnCancel, BtnQuar: TTfaButton;
    procedure Changed(Sender: TObject);
    procedure BandPaint(Sender: TObject);
    procedure GoClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure QuarClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent; AAct, Count: Integer; Bytes: Int64; const QuarDir, Root: string; ForCmp: Boolean);
  end;

{ So sánh thư mục › Xoá ở A các file đã có ở B }
function CmpConsequences(Action: Integer): string;
var
  b: string;
begin
  b := '•  ';
  case Action of
    DA_QUAR:
      Result :=
        b + _('Các file ở A đã XÁC MINH có bản trùng ở B sẽ bị DỜI sang thư mục cách ly (giữ nguyên cấu trúc thư mục).') + LineEnding +
        b + _('Người dùng, phím tắt, liên kết đang trỏ tới đường dẫn ở A sẽ KHÔNG tìm thấy file – từ nay dùng bản ở B.') + LineEnding +
        b + _('Thư mục cách ly khác ổ đĩa: file được chép rồi xoá (chậm hơn, nhận quyền của thư mục cách ly).') + LineEnding +
        b + _('Hoàn tác được (Xoá ở A… › Hoàn tác một lần cách ly) bằng nhật ký trong thư mục cách ly – miễn là chưa xoá thư mục đó.') + LineEnding +
        b + _('Cách ly cùng ổ chưa giải phóng dung lượng – kiểm tra xong thì xoá thư mục cách ly.');
    DA_RECYCLE:
      Result :=
        b + _('Các file ở A đã XÁC MINH có bản trùng ở B sẽ chuyển vào Thùng rác của máy này.') + LineEnding +
        b + _('Thùng rác có giới hạn dung lượng: file quá lớn Windows có thể hỏi xoá vĩnh viễn; Thùng rác đầy sẽ tự xoá file cũ.') + LineEnding +
        b + _('Người dùng / phần mềm đang dùng đường dẫn ở A sẽ không tìm thấy file.');
  else
    Result :=
      b + _('Các file ở A đã XÁC MINH có bản trùng ở B sẽ bị XOÁ HẲN – không qua Thùng rác, KHÔNG KHÔI PHỤC ĐƯỢC. Bản còn lại duy nhất là ở B.') + LineEnding +
      b + _('Chỉ nên làm khi B là nơi lưu trữ tin cậy (có sao lưu) và đã báo cho người dùng liên quan.');
  end;
  Result := Result + LineEnding + LineEnding +
    _('Ngay trước khi xử lý, tFolderAudit đọc lại và so từng byte file ở A với bản ở B: file vừa sửa, đang khoá, bản ở B không còn, file hệ thống sẽ được bỏ qua. B không bao giờ bị đụng tới. File chưa xác minh giữ nguyên ở A.') +
    LineEnding + _('Mọi thao tác được ghi nhật ký: ') + CmpLogDir;
end;

function Consequences(Action: Integer; const Root: string): string;
var
  b: string;
begin
  b := '•  ';
  case Action of
    DA_QUAR:
      Result :=
        b + _('Các bản thừa ĐƯỢC CHỌN sẽ bị DỜI khỏi vị trí hiện tại sang thư mục cách ly (giữ nguyên cấu trúc thư mục).') + LineEnding +
        b + _('Người dùng, phím tắt, liên kết trong Excel / Word, phần mềm kế toán… đang trỏ tới đường dẫn cũ sẽ KHÔNG tìm thấy file.') + LineEnding +
        b + _('Thư mục cách ly khác ổ đĩa: file được chép rồi xoá – MẤT quyền NTFS gốc, nhận quyền của thư mục cách ly (có thể lộ dữ liệu cho người có quyền ở đó).') + LineEnding +
        b + _('Hoàn tác được (Xử lý › Hoàn tác cách ly) bằng nhật ký trong thư mục cách ly – miễn là chưa xoá thư mục đó.');
    DA_RECYCLE:
      Result :=
        b + _('Các bản thừa ĐƯỢC CHỌN sẽ chuyển vào Thùng rác của máy này.') + LineEnding +
        b + _('Ổ mạng (\\máy chủ\…) KHÔNG có Thùng rác – các file đó sẽ bị bỏ qua (dùng Cách ly).') + LineEnding +
        b + _('Thùng rác có giới hạn dung lượng: file quá lớn Windows có thể hỏi xoá vĩnh viễn; Thùng rác đầy sẽ tự xoá file cũ.') + LineEnding +
        b + _('Người dùng / phần mềm đang dùng đường dẫn cũ sẽ không tìm thấy file.');
    DA_LINK:
      Result :=
        b + _('Mỗi bản thừa được thay bằng HARD LINK tới bản giữ lại: đường dẫn vẫn còn nhưng tất cả là CÙNG MỘT FILE.') + LineEnding +
        b + _('SỬA một nơi là TẤT CẢ các nơi đổi theo – người phòng này sửa sẽ làm thay đổi file của phòng khác.') + LineEnding +
        b + _('Quyền NTFS của mọi đường dẫn trở thành MỘT (quyền của bản giữ lại) → có thể lộ dữ liệu giữa các phòng ban.') + LineEnding +
        b + _('Xoá một nơi không giải phóng dung lượng cho tới khi xoá hết; phần mềm sao lưu có thể sao lưu nhiều lần hoặc khôi phục sai.') + LineEnding +
        b + _('Chỉ làm được trên cùng ổ NTFS. KHÔNG có hoàn tác tự động. Không khuyên dùng cho tài liệu người dùng.');
    DA_DELETE:
      Result :=
        b + _('Các bản thừa ĐƯỢC CHỌN sẽ bị XOÁ HẲN – không qua Thùng rác, KHÔNG KHÔI PHỤC ĐƯỢC (trừ khi có bản sao lưu).') + LineEnding +
        b + _('Người dùng / phần mềm đang dùng đường dẫn cũ sẽ không tìm thấy file.') + LineEnding +
        b + _('Chỉ nên làm khi đã có bản sao lưu đầy đủ và đã báo cho các phòng ban liên quan.');
  end;
  Result := Result + LineEnding + LineEnding +
    _('tFolderAudit băm lại nội dung bản giữ lại và từng bản thừa ngay trước khi xử lý: file đã thay đổi, đang khoá, file hệ thống, thư mục Windows / Program Files sẽ được bỏ qua. Bản giữ lại không bao giờ bị đụng tới.') +
    LineEnding + _('Mọi thao tác được ghi nhật ký: ') + DupLogDir;
end;

constructor TDupWarnForm.CreateDlg(AOwner: TComponent; AAct, Count: Integer; Bytes: Int64; const QuarDir, Root: string; ForCmp: Boolean);
var
  x, y, w: Integer;
  l: TLabel;
  m: TMemo;
begin
  inherited CreateNew(AOwner, 1);
  FAction := AAct;
  FCount := Count;
  Caption := _('Cảnh báo nghiêm trọng – ') + DupActionName(AAct);
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := S(620);
  ClientWidth := w;
  x := S(18);

  Band := TPanel.Create(Self);
  Band.Parent := Self;
  Band.SetBounds(0, 0, w, S(64));
  Band.BevelOuter := bvNone;
  Band.Color := HexToColor('#B91C1C');
  Band.OnPaint := @BandPaint;

  y := S(76);
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.ShowAccelChar := False;
  l.Font.Name := UIFontHead;
  l.Font.Style := [fsBold];
  l.Font.Size := FS(10);
  l.Font.Color := ClrInk;
  l.Caption := Format(_('%s: %s file · %s'), [DupActionName(AAct), FmtInt(Count), FmtSize(Bytes)]);
  l.SetBounds(x, y, w - 2 * x, S(22));
  Inc(y, S(28));

  m := TMemo.Create(Self);
  m.Parent := Self;
  m.ReadOnly := True;
  m.ScrollBars := ssAutoVertical;
  m.WordWrap := True;
  m.BorderStyle := bsNone;
  m.Color := HexToColor('#FEF2F2');
  m.Font.Color := HexToColor('#7F1D1D');
  if ForCmp then
    m.Text := CmpConsequences(AAct)
  else
    m.Text := Consequences(AAct, Root);
  m.SetBounds(x, y, w - 2 * x, S(IfThen(AAct = DA_LINK, 230, 200)));
  Inc(y, m.Height + S(12));

  if AAct = DA_QUAR then
  begin
    l := TLabel.Create(Self);
    l.Parent := Self;
    l.Caption := _('Thư mục cách ly');
    l.Font.Style := [fsBold];
    l.SetBounds(x, y + S(4), S(120), S(20));
    EdQuar := TEdit.Create(Self);
    EdQuar.Parent := Self;
    EdQuar.Text := QuarDir;
    EdQuar.SetBounds(x + S(124), y, w - 2 * x - S(124) - S(40), S(26));
    EdQuar.OnChange := @Changed;
    BtnQuar := TTfaButton.Create(Self);
    BtnQuar.Parent := Self;
    BtnQuar.Kind := bkLight;
    BtnQuar.Icon := 'folder-open';
    BtnQuar.IconOnly := True;
    BtnQuar.SetBounds(w - x - S(34), y, S(34), S(26));
    BtnQuar.OnClick := @QuarClick;
    Inc(y, S(30));
    l := TLabel.Create(Self);
    l.Parent := Self;
    l.ShowAccelChar := False;
    l.Font.Color := ClrMuted;
    l.Caption := _('Nên chọn thư mục trên CÙNG ổ với dữ liệu (dời nhanh, giữ quyền NTFS) và chỉ quản trị viên truy cập được. Mỗi lần xử lý tạo một thư mục con theo thời điểm.');
    l.WordWrap := True;
    l.AutoSize := False;
    l.SetBounds(x, y, w - 2 * x, S(36));
    Inc(y, S(40));
  end;

  ChkAgree := TCheckBox.Create(Self);
  ChkAgree.Parent := Self;
  ChkAgree.Caption := _('Tôi đã đọc và hiểu các hậu quả trên, đã có bản sao lưu và chịu trách nhiệm với thao tác này');
  ChkAgree.Font.Style := [fsBold];
  ChkAgree.SetBounds(x, y, w - 2 * x, S(24));
  ChkAgree.OnChange := @Changed;
  Inc(y, S(30));

  if AAct in [DA_LINK, DA_DELETE] then
  begin
    l := TLabel.Create(Self);
    l.Parent := Self;
    l.ShowAccelChar := False;
    l.Caption := Format(_('Gõ số file sẽ xử lý (%d) để xác nhận:'), [Count]);
    l.SetBounds(x, y + S(4), S(300), S(20));
    EdType := TEdit.Create(Self);
    EdType.Parent := Self;
    EdType.SetBounds(x + S(304), y, S(120), S(26));
    EdType.OnChange := @Changed;
    Inc(y, S(34));
  end;

  Inc(y, S(6));
  BtnCancel := TTfaButton.Create(Self);
  BtnCancel.Parent := Self;
  BtnCancel.Kind := bkPrimary;
  BtnCancel.Caption := _('Huỷ – không xử lý');
  BtnCancel.FitWidth;
  BtnCancel.SetBounds(w - x - BtnCancel.Width, y, BtnCancel.Width, S(34));
  BtnCancel.OnClick := @CancelClick;
  BtnGo := TTfaButton.Create(Self);
  BtnGo.Parent := Self;
  BtnGo.Kind := bkWarn;
  BtnGo.Icon := 'triangle-alert';
  BtnGo.Caption := DupActionName(AAct);
  BtnGo.FitWidth;
  BtnGo.SetBounds(BtnCancel.Left - S(10) - BtnGo.Width, y, BtnGo.Width, S(34));
  BtnGo.OnClick := @GoClick;
  BtnGo.Enabled := False;
  ClientHeight := y + S(34) + S(16);
  ActiveControl := ChkAgree;
end;

procedure TDupWarnForm.BandPaint(Sender: TObject);
var
  c: TCanvas;
begin
  c := Band.Canvas;
  DrawIcon(c, 'octagon-alert', 'W', S(18), (Band.Height - S(32)) div 2, S(32));
  c.Brush.Style := bsClear;
  c.Font.Name := UIFontHead;
  c.Font.Style := [fsBold];
  c.Font.Size := FS(13);
  c.Font.Color := clWhite;
  c.TextOut(S(62), S(10), _('CẢNH BÁO NGHIÊM TRỌNG'));
  c.Font.Name := UIFontBody;
  c.Font.Style := [];
  c.Font.Size := FS(9);
  c.Font.Color := HexToColor('#FECACA');
  c.TextOut(S(62), S(36), _('Thao tác này THAY ĐỔI dữ liệu trên ổ đĩa – cân nhắc kỹ trước khi tiếp tục'));
end;

procedure TDupWarnForm.Changed(Sender: TObject);
var
  ok: Boolean;
begin
  ok := ChkAgree.Checked;
  if EdType <> nil then
    ok := ok and (Trim(EdType.Text) = IntToStr(FCount));
  if EdQuar <> nil then
    ok := ok and (Trim(EdQuar.Text) <> '');
  BtnGo.Enabled := ok;
end;

procedure TDupWarnForm.QuarClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục cách ly');
    d.InitialDir := ExtractFileDir(ExcludeTrailingPathDelimiter(EdQuar.Text));
    if d.Execute then
      EdQuar.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TDupWarnForm.GoClick(Sender: TObject);
begin
  if BtnGo.Enabled then
    ModalResult := mrOk;
end;

procedure TDupWarnForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function ConfirmDupAction(AOwner: TComponent; Action, Count: Integer; Bytes: Int64; var QuarDir: string;
  const Root: string; ForCmp: Boolean): Boolean;
var
  f: TDupWarnForm;
begin
  f := TDupWarnForm.CreateDlg(AOwner, Action, Count, Bytes, QuarDir, Root, ForCmp);
  try
    Result := f.ShowModal = mrOk;
    if Result and (f.EdQuar <> nil) then
      QuarDir := Trim(f.EdQuar.Text);
  finally
    f.Free;
  end;
end;

end.
