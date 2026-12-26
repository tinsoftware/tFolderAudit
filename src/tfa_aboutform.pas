{ tFolderAudit – cửa sổ Giới thiệu: phiên bản, nhà phát triển, phím tắt, quyền riêng tư, chế độ portable. }
unit tfa_aboutform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math, Forms, Controls, Graphics, StdCtrls, ExtCtrls, LCLIntf;

procedure ShowAbout(AOwner: TComponent; ASettings: TObject = nil);
{ mở cửa sổ hướng dẫn sử dụng trong app, Anchor = mục (VD 'perm', '' = đầu trang) }
procedure OpenUserGuide(const Anchor: string);

implementation

uses
  tfa_brand, tfa_ui, tfa_sys, tfa_profiles, tfa_i18n, tfa_updateform, tfa_cliguide, tfa_userguide, tfa_license, tfa_proform, tfa_guideform;

type
  TAboutForm = class(TForm)
  private
    FProLbl: TLabel;
    procedure LinkClick(Sender: TObject);
    procedure MailClick(Sender: TObject);
    procedure DonateClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure UpdClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
    procedure UserGuideClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
    procedure PolicyClick(Sender: TObject);
    procedure TermsClick(Sender: TObject);
  public
    Settings: TAppSettings;
    constructor CreateDlg(AOwner: TComponent);
  end;

{ độ rộng chữ theo phông của nhãn }
function TextW(const Txt: string; AFont: TFont): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(Txt);
  finally
    b.Free;
  end;
end;

{ chiều cao thật của đoạn chữ khi ngắt dòng theo độ rộng W (đo bằng phông của nhãn) }
function WrapHeight(const Txt: string; AFont: TFont; W: Integer): Integer;
var
  b: TBitmap;
  words: TStringArray;
  line, t: string;
  i, n, lh: Integer;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    lh := b.Canvas.TextHeight('ÁgỹQ') + S(1);  {noi18n}
    words := Txt.Split([' ']);
    n := 1;
    line := '';
    for i := 0 to High(words) do
    begin
      if line = '' then
        t := words[i]
      else
        t := line + ' ' + words[i];
      if (line <> '') and (b.Canvas.TextWidth(t) > W - S(4)) then
      begin
        Inc(n);
        line := words[i];
      end
      else
        line := t;
    end;
    Result := n * lh + S(2);
  finally
    b.Free;
  end;
end;

constructor TAboutForm.CreateDlg(AOwner: TComponent);
{ bố cục chuẩn tGKIT (docs/tGKIT.md): thanh đầu · nội dung cuộn được · chân cố định (nút cập nhật / Pro / Đóng) }
var
  hd: TTfaHeader;
  sb: TScrollBox;
  ft, ln: TPanel;
  x, y, w, tw: Integer;
  btn: TTfaButton;
  box, bar: TShape;
  y0: Integer;
  lbl: TLabel;

  function L(const Cap: string; Bold: Boolean; Clr: TColor; H: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    H := Max(H, WrapHeight(Cap, Result.Font, tw));
    Result.SetBounds(S(24), y, tw, H);
    Inc(y, H + S(4));
  end;

  { mục trên một dòng: nhãn tự co, đặt nối tiếp từ x }
  function R(const Cap: string; Bold: Boolean; Clr: TColor; Click: TNotifyEvent): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    if Assigned(Click) then
    begin
      Result.Cursor := crHandPoint;
      Result.Font.Style := Result.Font.Style + [fsUnderline];
      Result.OnClick := Click;
    end;
    // đo bằng canvas (nhãn chưa hiện thì AutoSize chưa tính được độ rộng)
    Result.AutoSize := False;
    Result.SetBounds(x, y, TextW(Cap, Result.Font) + S(10), S(22));
    Inc(x, Result.Width);
  end;

  procedure Sep;
  begin
    R(' · ', False, ClrMuted, nil);
  end;

  { biểu tượng Lucide 16px đầu dòng, chữ bắt đầu sau đó }
  procedure Ico(const Name: string; C: Char);
  var
    im: TImage;
    pg: TPortableNetworkGraphic;
  begin
    im := TImage.Create(Self);
    im.Parent := sb;
    im.SetBounds(x, y + S(3), S(16), S(16));
    im.Stretch := True;
    pg := LoadIcon(Name, C, S(16));
    if pg <> nil then
      im.Picture.Assign(pg);
    Inc(x, S(24));
  end;

  procedure Gap;
  begin
    Inc(y, S(10));
  end;

  function FootBtn(const Cap, Icon: string; Kind: TBtnKind; Click: TNotifyEvent): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := ft;
    Result.Kind := Kind;
    Result.Caption := Cap;
    Result.Icon := Icon;
    Result.FitWidth;
    Result.SetBounds(x, S(12), Result.Width, S(36));
    Result.OnClick := Click;
    Inc(x, Result.Width + S(8));
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Giới thiệu ') + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := S(640);   // tGKIT mục 7: Giới thiệu rộng 640px – dòng tác giả / Ủng hộ vừa một dòng
  tw := w - S(48) - S(16);   // chừa chỗ thanh cuộn
  ClientWidth := w;
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.Height := S(60);

  // chân cố định: luôn thấy nút, dù màn hình thấp
  ft := TPanel.Create(Self);
  ft.Parent := Self;
  ft.Align := alBottom;
  ft.SetBounds(0, 0, w, S(60));
  ft.BevelOuter := bvNone;
  ft.Color := ClrSoft;
  ft.ParentColor := False;
  ln := TPanel.Create(Self);
  ln.Parent := ft;
  ln.Align := alTop;
  ln.Height := 1;
  ln.BevelOuter := bvNone;
  ln.Color := ClrLine;
  ln.ParentColor := False;
  x := S(24);
  FootBtn(_('Kiểm tra bản mới'), 'refresh-cw', bkLight, @UpdClick);
  FootBtn(_('Kích hoạt Pro'), 'key', bkLight, @ProClick);
  btn := TTfaButton.Create(Self);
  btn.Parent := ft;
  btn.Kind := bkPrimary;
  btn.Upper := True;
  btn.Caption := _('Đóng');
  btn.SetBounds(w - S(24) - S(110), S(12), S(110), S(36));
  btn.Anchors := [akTop, akRight];
  btn.OnClick := @CloseClick;

  sb := TScrollBox.Create(Self);
  sb.Parent := Self;
  sb.Align := alClient;
  sb.BorderStyle := bsNone;
  sb.Color := clWhite;
  sb.HorzScrollBar.Visible := False;
  sb.VertScrollBar.Tracking := True;
  sb.VertScrollBar.Increment := S(24);

  y := S(14);
  L(_('Phiên bản ') + AppVersion + ' · ' + OSDescription, True, ClrInk, S(20));
  FProLbl := L(ProStatusText, True, IfThen(ProState = psLicensed, ClrOk, IfThen(ProState = psTrial, ClrPrimary, ClrDanger)), S(20));
  FProLbl.Cursor := crHandPoint;
  FProLbl.OnClick := @ProClick;
  L(_('Kiểm kê dung lượng ổ đĩa / thư mục, dọn dẹp, báo cáo HTML / PDF / CSV theo hồ sơ. ') +
    _('Phân quyền NTFS & Active Directory: giai đoạn 2.'), False, ClrText, S(20));
  // khối tác giả + Ủng hộ: nền nhạt, vạch màu thương hiệu bên trái – tách khỏi phần mô tả (tạo TShape trước để nằm dưới chữ)
  Inc(y, S(4));
  box := TShape.Create(Self);
  box.Parent := sb;
  box.Shape := stRoundRect;
  box.Brush.Color := ClrSoft;
  box.Pen.Color := ClrLine;
  bar := TShape.Create(Self);
  bar.Parent := sb;
  bar.Brush.Color := ClrPrimary;
  bar.Pen.Style := psClear;
  y0 := y;
  Inc(y, S(8));
  x := S(40);
  Ico('code-xml', 'B');
  R(_('Phát triển bởi ') + Developer, True, ClrInk, nil);
  Sep;
  R(StringReplace(DeveloperUrl, 'https://', '', []), False, ClrPrimary, @LinkClick);
  Sep;
  R(DeveloperEmail, False, ClrPrimary, @MailClick);
  Inc(y, S(26));
  // Ủng hộ: đúng một dòng (Chuẩn tKit 12/2026 – tGKIT mục 7): không số tài khoản trong app, không nút / hộp nhắc
  x := S(40);
  Ico('heart', 'R');
  R(_('Thấy app hữu ích?'), False, ClrText, nil);
  R(_('Ủng hộ tinsoftware'), True, ClrPrimary, @DonateClick);
  // phần trong ngoặc không vừa dòng (cỡ chữ lớn, tiếng Anh…) → xuống dòng, thẳng hàng với chữ sau biểu tượng
  lbl := R(_('(cà phê giúp code chạy nhanh hơn)'), False, ClrMuted, nil);
  if lbl.Left + lbl.Width > S(24) + tw - S(8) then
  begin
    Inc(y, S(22));
    lbl.SetBounds(S(40) + S(24), y, lbl.Width, lbl.Height);
  end;
  Inc(y, S(22) + S(8));
  box.SetBounds(S(24), y0, tw, y - y0);
  bar.SetBounds(S(24), y0 + S(6), S(3), y - y0 - S(12));
  Inc(y, S(10));
  // hướng dẫn: tiêu đề riêng, các link cùng một dòng (mỗi link có biểu tượng)
  L(_('Hướng dẫn'), True, ClrInk, S(20));
  x := S(24);
  Ico('book-open', 'D');
  R(_('Hướng dẫn sử dụng (F1)'), False, ClrPrimary, @UserGuideClick);
  Inc(x, S(20));
  Ico('square-terminal', 'D');
  R(_('Hướng dẫn dòng lệnh'), False, ClrPrimary, @GuideClick);
  Inc(y, S(24));
  Gap;
  L(_('Quyền riêng tư'), True, ClrInk, S(20));
  L(_(PrivacyNote), False, ClrText, S(20));
  L(_(UpdateNote), False, ClrMuted, S(20));
  L(_('Cài đặt & hồ sơ lưu tại: ') + ConfigDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''),
    False, ClrMuted, S(20));
  x := S(24);
  R(_('Chính sách quyền riêng tư'), False, ClrPrimary, @PolicyClick);
  Sep;
  R(_('Điều khoản sử dụng'), False, ClrPrimary, @TermsClick);
  Inc(y, S(24));
  Gap;
  L(_('Phím tắt'), True, ClrInk, S(20));
  L(_('F1 hướng dẫn · F5 quét · Del xoá vào Thùng rác · Shift+Del xoá vĩnh viễn · Enter mở · Ctrl+C sao chép đường dẫn · ') +
    _('Ctrl+E xuất báo cáo · phím Menu / Shift+F10 menu chuột phải · Shift+chuột phải: thêm lệnh của Windows'),
    False, ClrText, S(20));
  Gap;
  L(_('Phông Chakra Petch, Exo 2 (SIL OFL) · biểu tượng Lucide (ISC).'), False, ClrMuted, S(18));
  Inc(y, S(6));
  // cao vừa nội dung, tối đa 85% vùng làm việc của màn hình – phần còn lại cuộn
  ClientHeight := Min(hd.Height + y + ft.Height, Screen.WorkAreaHeight * 85 div 100 - S(40));
end;

procedure TAboutForm.LinkClick(Sender: TObject);
begin
  OpenURL(DeveloperUrl);
end;

{ chính sách & điều khoản: trang riêng dưới trang sản phẩm (song ngữ – bản tiếng Anh ở #en) }
procedure TAboutForm.PolicyClick(Sender: TObject);
begin
  OpenURL('https://tinsoftware.net/app/tfolderaudit/privacy' + IfThen(CurLang = 'en', '#en', ''));  {noi18n}
end;

procedure TAboutForm.TermsClick(Sender: TObject);
begin
  OpenURL('https://tinsoftware.net/app/tfolderaudit/terms' + IfThen(CurLang = 'en', '#en', ''));  {noi18n}
end;

{ trang Liên hệ & Ủng hộ chung của tinsoftware – tài khoản soạn ở Quản trị › Giới thiệu, đổi không cần phát hành lại app }
procedure TAboutForm.DonateClick(Sender: TObject);
begin
  OpenURL(IfThen(CurLang = 'en', 'https://tinsoftware.net/en/about#lien-he', 'https://tinsoftware.net/gioi-thieu#lien-he'));  {noi18n}
end;

procedure TAboutForm.MailClick(Sender: TObject);
begin
  OpenURL('mailto:' + DeveloperEmail + '?subject=' + AppName + '%20' + AppVersion);
end;

procedure TAboutForm.UpdClick(Sender: TObject);
begin
  if Settings <> nil then
    CheckForUpdatesNow(Self, Settings);
end;

procedure TAboutForm.ProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  FProLbl.Caption := ProStatusText;
  FProLbl.Font.Color := IfThen(ProState = psLicensed, ClrOk, IfThen(ProState = psTrial, ClrPrimary, ClrDanger));
end;

procedure TAboutForm.GuideClick(Sender: TObject);
begin
  ShowGuide(gkCli);
end;

procedure TAboutForm.UserGuideClick(Sender: TObject);
begin
  OpenUserGuide('');
end;

procedure OpenUserGuide(const Anchor: string);
begin
  ShowGuide(gkUser, Anchor);
end;

procedure TAboutForm.CloseClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure ShowAbout(AOwner: TComponent; ASettings: TObject = nil);
var
  f: TAboutForm;
begin
  f := TAboutForm.CreateDlg(AOwner);
  try
    f.Settings := TAppSettings(ASettings);   // thiếu dòng này → nút "Kiểm tra bản mới" không làm gì
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.
