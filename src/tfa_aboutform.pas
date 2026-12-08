{ tFolderAudit – cửa sổ Giới thiệu: phiên bản, nhà phát triển, phím tắt, quyền riêng tư, chế độ portable. }
unit tfa_aboutform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math, Forms, Controls, Graphics, StdCtrls, ExtCtrls, LCLIntf;

procedure ShowAbout(AOwner: TComponent; ASettings: TObject = nil);
{ mở hướng dẫn sử dụng trong trình duyệt, Anchor = mục (VD 'perm', '' = đầu trang) }
procedure OpenUserGuide(const Anchor: string);

implementation

uses
  tfa_brand, tfa_ui, tfa_sys, tfa_profiles, tfa_i18n, tfa_updateform, tfa_cliguide, tfa_userguide, tfa_license, tfa_proform;

type
  TAboutForm = class(TForm)
  private
    FProLbl: TLabel;
    procedure LinkClick(Sender: TObject);
    procedure MailClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure UpdClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
    procedure UserGuideClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
  public
    Settings: TAppSettings;
    constructor CreateDlg(AOwner: TComponent);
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
var
  hd: TTfaHeader;
  x, y, w: Integer;
  btn: TTfaButton;

  function L(const Cap: string; Bold: Boolean; Clr: TColor; H: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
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
    H := Max(H, WrapHeight(Cap, Result.Font, w - S(48)));
    Result.SetBounds(S(24), y, w - S(48), H);
    Inc(y, H + S(6));
  end;

var
  lnk: TLabel;
begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Giới thiệu ') + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := S(520);
  ClientWidth := w;
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.Height := S(60);
  y := S(76);
  L(_('Phiên bản ') + AppVersion + ' · ' + OSDescription, True, ClrInk, S(20));
  FProLbl := L(ProStatusText, True, IfThen(ProState = psLicensed, ClrOk, IfThen(ProState = psTrial, ClrPrimary, ClrDanger)), S(20));
  FProLbl.Cursor := crHandPoint;
  FProLbl.OnClick := @ProClick;
  L(_('Kiểm kê dung lượng ổ đĩa / thư mục, dọn dẹp, báo cáo HTML / PDF / CSV theo hồ sơ. ') +
    _('Phân quyền NTFS & Active Directory: giai đoạn 2.'), False, ClrText, S(36));
  L(_('Phát triển bởi ') + Developer, True, ClrInk, S(20));
  lnk := L(DeveloperUrl, False, ClrPrimary, S(18));
  lnk.Cursor := crHandPoint;
  lnk.Font.Style := [fsUnderline];
  lnk.OnClick := @LinkClick;
  lnk := L(DeveloperEmail, False, ClrPrimary, S(18));
  lnk.Cursor := crHandPoint;
  lnk.Font.Style := [fsUnderline];
  lnk.OnClick := @MailClick;
  Inc(y, S(6));
  L(_('Quyền riêng tư'), True, ClrInk, S(20));
  L(_(PrivacyNote), False, ClrText, S(36));
  L(_(UpdateNote), False, ClrMuted, S(36));
  L(_('Cài đặt & hồ sơ lưu tại: ') + ConfigDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''),
    False, ClrMuted, S(36));
  Inc(y, S(6));
  L(_('Phím tắt'), True, ClrInk, S(20));
  L(_('F1 hướng dẫn · F5 quét · Del xoá vào Thùng rác · Shift+Del xoá vĩnh viễn · Enter mở · Ctrl+C sao chép đường dẫn · ') +
    _('Ctrl+E xuất báo cáo · phím Menu / Shift+F10 menu chuột phải · Shift+chuột phải: thêm lệnh của Windows'),
    False, ClrText, S(52));
  lnk := L(_('Hướng dẫn sử dụng (F1) – mở trong trình duyệt'), False, ClrPrimary, S(18));
  lnk.Cursor := crHandPoint;
  lnk.Font.Style := [fsUnderline];
  lnk.OnClick := @UserGuideClick;
  lnk := L(_('Hướng dẫn dòng lệnh (tFolderAudit-cli.exe) – mở trong trình duyệt'), False, ClrPrimary, S(18));
  lnk.Cursor := crHandPoint;
  lnk.Font.Style := [fsUnderline];
  lnk.OnClick := @GuideClick;
  L(_('Phông Chakra Petch, Exo 2 (SIL OFL) · biểu tượng Lucide (ISC).'), False, ClrMuted, S(18));
  Inc(y, S(8));
  btn := TTfaButton.Create(Self);
  btn.Parent := Self;
  btn.Caption := _('Kiểm tra bản mới');
  btn.Icon := 'refresh-cw';
  btn.FitWidth;
  btn.SetBounds(S(24), y, btn.Width, S(36));
  btn.OnClick := @UpdClick;
  x := btn.BoundsRect.Right + S(8);
  btn := TTfaButton.Create(Self);
  btn.Parent := Self;
  btn.Caption := _('Kích hoạt Pro');
  btn.Icon := 'key';
  btn.FitWidth;
  btn.SetBounds(x, y, btn.Width, S(36));
  btn.OnClick := @ProClick;
  btn := TTfaButton.Create(Self);
  btn.Parent := Self;
  btn.Kind := bkPrimary;
  btn.Upper := True;
  btn.Caption := _('Đóng');
  btn.SetBounds(w - S(134), y, S(110), S(36));
  btn.OnClick := @CloseClick;
  ClientHeight := y + S(52);
end;

procedure TAboutForm.LinkClick(Sender: TObject);
begin
  OpenURL(DeveloperUrl);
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
var
  f: string;
begin
  f := WriteCliGuide('');
  if f <> '' then
    OpenDocument(f);
end;

procedure TAboutForm.UserGuideClick(Sender: TObject);
begin
  OpenUserGuide('');
end;

procedure OpenUserGuide(const Anchor: string);
var
  f: string;
begin
  f := WriteUserGuide('', Anchor);
  if f <> '' then
    OpenDocument(f);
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
