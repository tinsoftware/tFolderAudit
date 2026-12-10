{ tFolderAudit – hộp thoại "Email & cảnh báo" (PRO) và "Bộ nguồn quét" (quét nhiều nguồn – PRO).
  Cấu hình dùng chung với dòng lệnh / bản máy chủ: mail.ini (tfa_mail, tfa_alerts), sources.ini (tfa_sources). }
unit tfa_mailform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls;

procedure ShowMailSettings(AOwner: TComponent);
{ khung Email & cảnh báo đặt trong trang (thẻ Cài đặt) – tự cuộn }
function CreateMailPane(AOwner: TComponent; AParent: TWinControl): TWinControl;
{ khung Người nhận theo nhóm dữ liệu (thẻ Cài đặt): Units = tên nhóm dữ liệu gợi ý (từ các hồ sơ báo cáo) }
function CreateUnitMailPane(AOwner: TComponent; AParent: TWinControl; Units: TStrings): TWinControl;
{ quản lý bộ nguồn quét; True khi người dùng bấm "Quét bộ này" (AName, APaths = bộ cần quét) }
function ShowSourceSets(AOwner: TComponent; const ASelect: string; out AName, APaths: string): Boolean;


implementation

uses
  Dialogs, Math, StrUtils, Grids, tfa_ui, tfa_i18n, tfa_mail, tfa_alerts, tfa_sources, tfa_pro, tfa_brand, tfa_sys, tfa_scan,
  tfa_copy, tfa_guideform, tfa_remote, Clipbrd, LCLIntf;

{ ================= Email & cảnh báo ================= }

type
  TMailForm = class(TScrollBox)
  private
    CbPreset, CbSec: TComboBox;
    EdRepeat, EdUrgent: TEdit;
    ChkFail, ChkLate: TCheckBox;
    EdHost, EdPort, EdUser, EdPass, EdFrom, EdFromName, EdTo, EdPrefix, EdMax: TEdit;
    ChkDisk, ChkGrow, ChkQuota, ChkRansom: TCheckBox;
    EdDiskPct, EdFullDays, EdGrowPct, EdGrowMin, EdGrowGB, EdQuotaWarn: TEdit;
    MmQuotas: TMemo;
    LblMsg: TLabel;
    FHadPass: Boolean;
    FGraphIdx: Integer;   // mục "Microsoft 365 – Graph" trong Dịch vụ (-1 = chưa bật tính năng thử nghiệm)
    LblPass, LblPassHint: TLabel;
    procedure PresetChange(Sender: TObject);
    procedure UpdatePassHint;
    function GraphLogin: Boolean;
    procedure SaveClick(Sender: TObject);
    procedure TestClick(Sender: TObject);
    function Collect(out C: TMailCfg; out A: TAlertCfg): Boolean;
  public
    constructor CreateDlg(AOwner: TComponent; AParent: TWinControl);
  end;

constructor TMailForm.CreateDlg(AOwner: TComponent; AParent: TWinControl);
var
  c: TMailCfg;
  a: TAlertCfg;
  x0, x1, cw, y0, y, y1, i: Integer;
  b: TTfaButton;
  l, lastLbl: TLabel;

  function Lbl(const Cap: string; X, AY, W: Integer; Muted: Boolean = False): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Caption := Cap;
    if Muted then
      Result.Font.Color := ClrMuted;
    Result.SetBounds(X, AY, W, S(20));
  end;

  function Ed(const Cap, V: string; X, W: Integer; var AY: Integer; const Hint: string = ''): TEdit;
  begin
    lastLbl := Lbl(Cap, X, AY, W);
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.Text := V;
    Result.TextHint := Hint;
    Result.SetBounds(X, AY + S(20), W, S(28));
    Inc(AY, S(54));
  end;

  function Sec(const Cap: string; X, W: Integer; var AY: Integer): TLabel;
  begin
    Result := Lbl(Cap, X, AY, W);
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrPrimary;
    Inc(AY, S(26));
  end;

  function Ck(const Cap: string; V: Boolean; X, W: Integer; var AY: Integer): TCheckBox;
  begin
    Result := TCheckBox.Create(Self);
    Result.Parent := Self;
    Result.Caption := Cap;
    Result.Checked := V;
    Result.SetBounds(X, AY, W, S(24));
    Inc(AY, S(28));
  end;

  function Num(const Cap: string; V, X, W: Integer; AY: Integer): TEdit;
  begin
    Lbl(Cap, X, AY, W, True);
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.Text := IntToStr(V);
    Result.NumbersOnly := True;
    Result.SetBounds(X, AY + S(20), W, S(28));
  end;

begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BorderStyle := bsNone;
  Color := clWhite;
  HorzScrollBar.Visible := False;
  VertScrollBar.Tracking := True;
  x0 := S(20);
  cw := S(400);
  x1 := x0 + cw + S(32);
  c := LoadMailCfg;
  a := LoadAlertCfg;
  FHadPass := c.Pass <> '';
  y0 := S(12);
  l := Lbl(_('Email & cảnh báo theo ngưỡng') + ' · ' + ProTag, x0, y0, x1 + cw - x0);
  l.Font.Style := [fsBold];
  l.Font.Size := FS(11);
  l.Height := S(26);
  Inc(y0, S(34));

  // ---- cột trái: máy chủ gửi thư ----
  y := y0;
  Sec(_('Máy chủ gửi thư (SMTP)'), x0, cw, y);
  Lbl(_('Dịch vụ'), x0, y, cw);
  CbPreset := TComboBox.Create(Self);
  CbPreset.Parent := Self;
  CbPreset.Style := csDropDownList;
  CbPreset.Items.Add(_('Tự nhập (máy chủ riêng, Exchange…)'));
  for i := 0 to High(MAIL_PRESETS) do
    CbPreset.Items.Add(MAIL_PRESETS[i].Name);
  CbPreset.ItemIndex := 0;
  for i := 0 to High(MAIL_PRESETS) do
    if SameText(MAIL_PRESETS[i].Host, c.Host) then
      CbPreset.ItemIndex := i + 1;
  // gửi qua Microsoft Graph (không cần SMTP AUTH – nhiều tenant Microsoft 365 đã tắt) – thử nghiệm
  FGraphIdx := -1;
  if RemoteEnabled or (c.Via = MAIL_VIA_GRAPH) then
    FGraphIdx := CbPreset.Items.Add(_('Microsoft 365 – gửi qua Microsoft Graph (thử nghiệm)'));
  if (c.Via = MAIL_VIA_GRAPH) and (FGraphIdx >= 0) then
    CbPreset.ItemIndex := FGraphIdx;
  CbPreset.SetBounds(x0, y + S(20), cw, S(28));
  CbPreset.OnChange := @PresetChange;
  Inc(y, S(54));
  y1 := y;
  EdHost := Ed(_('Máy chủ SMTP'), c.Host, x0, cw - S(200), y, 'smtp.office365.com');
  y := y1;
  EdPort := Ed(_('Cổng'), IntToStr(c.Port), x0 + cw - S(190), S(60), y);
  EdPort.NumbersOnly := True;
  Lbl(_('Bảo mật'), x0 + cw - S(120), y1, S(120));
  CbSec := TComboBox.Create(Self);
  CbSec.Parent := Self;
  CbSec.Style := csDropDownList;
  for i := 0 to 2 do
    CbSec.Items.Add(MailSecName(i));
  CbSec.ItemIndex := EnsureRange(c.Security, 0, 2);
  CbSec.SetBounds(x0 + cw - S(120), y1 + S(20), S(120), S(28));
  y1 := y;
  EdUser := Ed(_('Tài khoản'), c.User, x0, (cw - S(10)) div 2, y, 'it@congty.vn');
  y := y1;
  EdPass := Ed(_('Mật khẩu / mật khẩu ứng dụng'), '', x0 + (cw + S(10)) div 2, (cw - S(10)) div 2, y,
    IfThen(FHadPass, _('đã lưu – để trống nếu không đổi'), ''));
  EdPass.PasswordChar := '*';
  LblPass := lastLbl;   // nhãn của ô mật khẩu – đổi theo dịch vụ
  // chú thích theo dịch vụ: Gmail / Yahoo / Zoho / Microsoft 365 cần mật khẩu ứng dụng hoặc bật SMTP
  LblPassHint := Lbl('', x0, y - S(4), cw);
  LblPassHint.Font.Color := ClrPrimary;
  LblPassHint.Height := S(76);
  Inc(y, S(76));
  y1 := y;
  EdFrom := Ed(_('Địa chỉ gửi'), c.From, x0, (cw - S(10)) div 2, y, _('mặc định = tài khoản'));
  y := y1;
  EdFromName := Ed(_('Tên người gửi'), c.FromName, x0 + (cw + S(10)) div 2, (cw - S(10)) div 2, y, AppName);
  EdTo := Ed(_('Người nhận (ngăn cách ;)'), c.ToList, x0, cw, y, 'it@congty.vn; giamdoc@congty.vn');
  y1 := y;
  EdPrefix := Ed(_('Tiền tố tiêu đề'), c.Prefix, x0, (cw - S(10)) div 2, y);
  y := y1;
  EdMax := Ed(_('Đính kèm tối đa (MB)'), IntToStr(c.MaxAttachMB), x0 + (cw + S(10)) div 2, (cw - S(10)) div 2, y);
  EdMax.NumbersOnly := True;
  {$IFDEF WINDOWS}
  l := Lbl(_('Mật khẩu lưu trên máy này, mã hoá bằng DPAPI của Windows.'), x0, y, cw, True);
  l.Height := S(22);
  Inc(y, S(26));
  {$ENDIF}

  // ---- cột phải: ngưỡng cảnh báo ----
  y1 := y;
  y := y0;
  Sec(_('Ngưỡng cảnh báo (kiểm tra sau mỗi lần quét)'), x1, cw, y);
  ChkDisk := Ck(_('Ổ đĩa sắp đầy'), a.DiskOn, x1, cw, y);
  EdDiskPct := Num(_('đã dùng ≥ (%)'), a.DiskPct, x1 + S(24), S(150), y);
  EdFullDays := Num(_('dự báo đầy trong ≤ (ngày)'), a.FullDays, x1 + S(200), S(180), y);
  Inc(y, S(56));
  ChkGrow := Ck(_('Tăng đột biến so với lần quét trước'), a.GrowOn, x1, cw, y);
  EdGrowPct := Num(_('tăng ≥ (%)'), a.GrowPct, x1 + S(24), S(100), y);
  EdGrowMin := Num(_('và ít nhất (MB)'), a.GrowMinMB, x1 + S(140), S(110), y);
  EdGrowGB := Num(_('hoặc ≥ (GB)'), a.GrowGB, x1 + S(270), S(110), y);
  Inc(y, S(56));
  ChkQuota := Ck(_('Nhóm dữ liệu / thư mục vượt hạn mức'), a.QuotaOn, x1, cw, y);
  Lbl(_('Mỗi dòng: tên nhóm dữ liệu hoặc thư mục = dung lượng'), x1 + S(24), y, cw - S(24), True);
  Inc(y, S(20));
  MmQuotas := TMemo.Create(Self);
  MmQuotas.Parent := Self;
  MmQuotas.ScrollBars := ssAutoVertical;
  MmQuotas.Text := StringReplace(StringReplace(a.Quotas, '; ', LineEnding, [rfReplaceAll]), ';', LineEnding, [rfReplaceAll]);
  MmQuotas.TextHint := 'Kế toán = 500 GB' + LineEnding + 'Du an\2026 = 2 TB'; {noi18n}
  MmQuotas.SetBounds(x1 + S(24), y, cw - S(24), S(70));
  Inc(y, S(76));
  EdQuotaWarn := Num(_('báo trước khi chạm (%)'), a.QuotaWarnPct, x1 + S(24), S(170), y);
  Inc(y, S(58));
  ChkRansom := Ck(_('Dấu hiệu mã độc tống tiền (đánh dấu KHẨN)'), a.RansomOn, x1, cw, y);
  Inc(y, S(6));
  Sec(_('Chống làm phiền'), x1, cw, y);
  EdRepeat := Num(_('cảnh báo chưa xử lý: nhắc lại sau (ngày)'), a.RepeatDays, x1, S(280), y);
  Inc(y, S(56));
  l := Lbl(_('Cùng một cảnh báo chỉ báo khi mới xuất hiện, khi nặng hơn hoặc tới hạn nhắc lại; cảnh báo đã hết được ghi "đã hết" trong thư sau.'), x1, y, cw, True);
  l.Height := S(40);
  Inc(y, S(44));
  EdUrgent := Ed(_('Cảnh báo KHẨN gửi thêm tới (ngăn cách ;)'), a.UrgentTo, x1, cw, y, 'giamdoc@congty.vn');
  ChkFail := Ck(_('Báo khi lịch chạy lỗi / không mở được nguồn'), a.NotifyFail, x1, cw, y);
  ChkLate := Ck(_('Báo khi một lịch không chạy đúng hẹn (máy tắt, đổi mật khẩu…)'), a.NotifyLate, x1, cw, y);
  l := Lbl(_('Gửi email khi nào: chọn ở từng lịch (Cài đặt › Lịch & tác vụ; bản máy chủ: từng công việc).'), x1, y, cw, True);
  l.Height := S(40);
  Inc(y, S(44));
  y := Max(y, y1);

  LblMsg := Lbl('', x0, y, ClientWidth - 2 * x0, True);
  LblMsg.Height := S(36);
  Inc(y, S(40));
  i := x1 + cw;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkPrimary;
  b.Icon := 'save';
  b.Caption := _('Lưu');
  b.FitWidth;
  b.Width := Max(b.Width, S(100));
  b.SetBounds(i - S(10) - b.Width, y, b.Width, S(34));
  b.OnClick := @SaveClick;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Icon := 'send';
  b.Caption := _('Lưu & gửi thư thử');
  b.FitWidth;
  b.SetBounds(x0, y, b.Width, S(34));
  b.OnClick := @TestClick;
  UpdatePassHint;
  // khoảng trống cuối để cuộn hết
  with TLabel.Create(Self) do
  begin
    Parent := Self;
    Caption := '';
    SetBounds(x0, y + S(50), S(10), S(10));
  end;
end;

procedure TMailForm.PresetChange(Sender: TObject);
var
  k: Integer;
begin
  if (FGraphIdx >= 0) and (CbPreset.ItemIndex = FGraphIdx) then
  begin
    LblMsg.Font.Color := ClrMuted;
    LblMsg.Caption := _('Graph: không dùng máy chủ SMTP / mật khẩu – bấm Lưu để đăng nhập Microsoft 365 bằng mã thiết bị (quyền Mail.Send).');
    UpdatePassHint;
    Exit;
  end;
  k := CbPreset.ItemIndex - 1;
  if (k < 0) or (k > High(MAIL_PRESETS)) then
    Exit;
  EdHost.Text := MAIL_PRESETS[k].Host;
  EdPort.Text := IntToStr(MAIL_PRESETS[k].Port);
  CbSec.ItemIndex := MAIL_PRESETS[k].Security;
  UpdatePassHint;
end;

procedure TMailForm.UpdatePassHint;
var
  h: string;
  app: Boolean;
begin
  if LblPassHint = nil then
    Exit;
  h := LowerCase(EdHost.Text);
  app := False;
  if (FGraphIdx >= 0) and (CbPreset.ItemIndex = FGraphIdx) then
    LblPassHint.Caption := _('Gửi qua Microsoft Graph: không cần mật khẩu – bấm Lưu để đăng nhập Microsoft 365 bằng mã thiết bị.')
  else if (Pos('gmail', h) > 0) or (Pos('googlemail', h) > 0) then
  begin
    app := True;
    LblPassHint.Caption := _('Gmail / Google Workspace: nhập Mật khẩu ứng dụng 16 ký tự, KHÔNG dùng mật khẩu Google. Tạo ở myaccount.google.com › Bảo mật › bật Xác minh 2 bước › Mật khẩu ứng dụng. Tài khoản tổ chức: quản trị Workspace phải cho phép mật khẩu ứng dụng.');
  end
  else if Pos('yahoo', h) > 0 then
  begin
    app := True;
    LblPassHint.Caption := _('Yahoo Mail: nhập mật khẩu ứng dụng – tạo ở login.yahoo.com › Bảo mật tài khoản › Tạo mật khẩu ứng dụng.');
  end
  else if Pos('zoho', h) > 0 then
    LblPassHint.Caption := _('Zoho Mail: bật xác minh 2 bước thì nhập mật khẩu ứng dụng – tạo ở accounts.zoho.com › Bảo mật › Mật khẩu ứng dụng.')
  else if (Pos('office365', h) > 0) or (Pos('outlook', h) > 0) then
    LblPassHint.Caption := _('Microsoft 365: quản trị phải bật "Authenticated SMTP" cho hộp thư (nhiều tenant tắt sẵn); tài khoản có MFA thì dùng mật khẩu ứng dụng – hoặc chọn gửi qua Microsoft Graph (không cần mật khẩu).')
  else
    LblPassHint.Caption := _('Máy chủ riêng / Exchange: tài khoản & mật khẩu của hộp thư gửi; máy chủ cho gửi không cần đăng nhập (SMTP relay) thì để trống. Dịch vụ bật xác minh 2 bước thì dùng mật khẩu ứng dụng.');
  if LblPass <> nil then
    if app then
      LblPass.Caption := _('Mật khẩu ứng dụng (16 ký tự)')
    else
      LblPass.Caption := _('Mật khẩu / mật khẩu ứng dụng');
end;

function TMailForm.Collect(out C: TMailCfg; out A: TAlertCfg): Boolean;
var
  bad: string;
begin
  C := LoadMailCfg;
  C.Host := Trim(EdHost.Text);
  C.Port := EnsureRange(StrToIntDef(EdPort.Text, 587), 1, 65535);
  C.Security := CbSec.ItemIndex;
  C.User := Trim(EdUser.Text);
  if EdPass.Text <> '' then
    C.Pass := EdPass.Text;
  C.From := Trim(EdFrom.Text);
  C.FromName := Trim(EdFromName.Text);
  C.ToList := Trim(EdTo.Text);
  C.Prefix := Trim(EdPrefix.Text);
  C.MaxAttachMB := EnsureRange(StrToIntDef(EdMax.Text, 15), 0, 100);
  if (FGraphIdx >= 0) and (CbPreset.ItemIndex = FGraphIdx) then
    C.Via := MAIL_VIA_GRAPH
  else
    C.Via := MAIL_VIA_SMTP;
  A := LoadAlertCfg;
  A.DiskOn := ChkDisk.Checked;
  A.DiskPct := EnsureRange(StrToIntDef(EdDiskPct.Text, 90), 1, 100);
  A.FullDays := EnsureRange(StrToIntDef(EdFullDays.Text, 30), 0, 3650);
  A.GrowOn := ChkGrow.Checked;
  A.GrowPct := EnsureRange(StrToIntDef(EdGrowPct.Text, 20), 0, 10000);
  A.GrowMinMB := EnsureRange(StrToIntDef(EdGrowMin.Text, 100), 0, 10000000);
  A.GrowGB := EnsureRange(StrToIntDef(EdGrowGB.Text, 50), 0, 1000000);
  A.QuotaOn := ChkQuota.Checked;
  A.Quotas := StringReplace(StringReplace(Trim(MmQuotas.Text), #13, '', [rfReplaceAll]), #10, '; ', [rfReplaceAll]);
  A.QuotaWarnPct := EnsureRange(StrToIntDef(EdQuotaWarn.Text, 90), 1, 100);
  A.RansomOn := ChkRansom.Checked;
  A.RepeatDays := EnsureRange(StrToIntDef(EdRepeat.Text, 7), 0, 365);
  A.UrgentTo := Trim(EdUrgent.Text);
  A.NotifyFail := ChkFail.Checked;
  A.NotifyLate := ChkLate.Checked;
  ParseQuotas(A.Quotas, bad);
  Result := bad = '';
  if not Result then
  begin
    LblMsg.Font.Color := ClrDanger;
    LblMsg.Caption := _('Hạn mức không hiểu: ') + bad + ' – ' + _('VD Kế toán = 500 GB');
  end;
end;

procedure TMailForm.SaveClick(Sender: TObject);
var
  c: TMailCfg;
  a: TAlertCfg;
begin
  if not Collect(c, a) then
    Exit;
  SaveMailCfg(c);
  SaveAlertCfg(a);
  if (c.Via = MAIL_VIA_GRAPH) and (c.GRefresh = '') and not GraphLogin then
    Exit;
  LblMsg.Font.Color := ClrOk;
  LblMsg.Caption := _('Đã lưu.') + ' ' + MailIniFile;
end;

{ đăng nhập Microsoft 365 để gửi thư qua Graph: Client ID ứng dụng (Microsoft Entra ID) → mã thiết bị → chờ người dùng đăng nhập }
function TMailForm.GraphLogin: Boolean;
var
  c: TMailCfg;
  cid, ten, code, url, dev, err: string;
  iv, tries: Integer;
  pend: Boolean;
begin
  Result := False;
  c := LoadMailCfg;
  cid := c.GClientId;
  ten := c.GTenant;
  if not InputQuery(AppName, _('Client ID ứng dụng (Microsoft Entra ID, quyền ủy quyền Mail.Send):'), cid) then
    Exit;
  if not InputQuery(AppName, _('Tenant (để trống = organizations):'), ten) then
    Exit;
  c.GClientId := Trim(cid);
  c.GTenant := Trim(ten);
  SaveMailCfg(c);
  Screen.Cursor := crHourGlass;
  try
    if not MailGraphLoginStart(code, url, dev, iv, err) then
    begin
      LblMsg.Font.Color := ClrDanger;
      LblMsg.Caption := err;
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  Clipboard.AsText := code;
  OpenURL(url);
  while True do
  begin
    if MessageDlg(AppName, Format(_('Mở %s (đã mở trong trình duyệt) và nhập mã: %s – mã đã chép vào bộ nhớ tạm. Đăng nhập xong thì bấm OK.'), [url, code]), mtInformation, [mbOK, mbCancel], 0) <> mrOK then
    begin
      LblMsg.Font.Color := ClrMuted;
      LblMsg.Caption := _('Đã huỷ đăng nhập.');
      Exit;
    end;
    for tries := 1 to 3 do
    begin
      Screen.Cursor := crHourGlass;
      try
        if MailGraphLoginPoll(dev, pend, err) then
        begin
          c := LoadMailCfg;
          EdFrom.Text := c.From;
          LblMsg.Font.Color := ClrOk;
          LblMsg.Caption := _('Đã đăng nhập Microsoft 365 – gửi thư từ: ') + c.GAccount;
          Exit(True);
        end;
      finally
        Screen.Cursor := crDefault;
      end;
      if not pend then
      begin
        LblMsg.Font.Color := ClrDanger;
        LblMsg.Caption := err;
        Exit;
      end;
      Sleep(Max(iv, 2) * 1000);
      Application.ProcessMessages;
    end;
  end;
end;

procedure TMailForm.TestClick(Sender: TObject);
var
  c: TMailCfg;
  a: TAlertCfg;
  err: string;
begin
  if not Collect(c, a) then
    Exit;
  SaveMailCfg(c);
  SaveAlertCfg(a);
  if (c.Via = MAIL_VIA_GRAPH) and (c.GRefresh = '') then
  begin
    if not GraphLogin then
      Exit;
    c := LoadMailCfg;
  end;
  LblMsg.Font.Color := ClrMuted;
  LblMsg.Caption := _('Đang gửi thư thử…');
  Application.ProcessMessages;
  Screen.Cursor := crHourGlass;
  try
    if SendMail(c, _('Thư thử'), Format(_('Thư thử từ %s trên máy %s – cấu hình email đã dùng được.'),
      [AppName + ' ' + AppVersion, MachineName]), '', [], err) then
    begin
      LblMsg.Font.Color := ClrOk;
      LblMsg.Caption := _('Đã gửi thư thử tới ') + c.ToList;
    end
    else
    begin
      LblMsg.Font.Color := ClrDanger;
      LblMsg.Caption := _('Không gửi được email: ') + err;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure ShowMailSettings(AOwner: TComponent);
var
  f: TForm;
begin
  f := TForm.CreateNew(AOwner, 1);
  try
    f.Caption := _('Email & cảnh báo') + ' – ' + AppName;
    f.Position := poOwnerFormCenter;
    f.Font.Name := UIFontBody;
    f.Font.Size := FS(9);
    f.Color := clWhite;
    f.ClientWidth := S(900);
    f.ClientHeight := Min(S(760), Screen.WorkAreaHeight * 85 div 100 - S(40));
    TMailForm.CreateDlg(f, f);
    f.ShowModal;
  finally
    f.Free;
  end;
end;

function CreateMailPane(AOwner: TComponent; AParent: TWinControl): TWinControl;
begin
  Result := TMailForm.CreateDlg(AOwner, AParent);
end;


{ ================= Người nhận theo nhóm dữ liệu ================= }

type
  TUnitMailPane = class(TScrollBox)
  private
    Grid: TStringGrid;
    LblMsg: TLabel;
    procedure SaveClick(Sender: TObject);
    procedure AddClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure TestClick(Sender: TObject);
  public
    constructor CreatePane(AOwner: TComponent; AParent: TWinControl; Units: TStrings);
  end;

constructor TUnitMailPane.CreatePane(AOwner: TComponent; AParent: TWinControl; Units: TStrings);
var
  x0, w, y, i, r: Integer;
  l: TLabel;
  b: TTfaButton;
  rc: TStringList;

  function Lbl(const Cap: string; AY, AH: Integer; Muted: Boolean): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Caption := Cap;
    if Muted then
      Result.Font.Color := ClrMuted;
    Result.SetBounds(x0, AY, w, AH);
  end;

  function Btn(const Cap, Ic: string; X: Integer; K: TBtnKind; Ev: TNotifyEvent): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := Self;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.FitWidth;
    Result.SetBounds(X, y, Result.Width, S(34));
    Result.OnClick := Ev;
  end;

begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BorderStyle := bsNone;
  Color := clWhite;
  HorzScrollBar.Visible := False;
  VertScrollBar.Tracking := True;
  x0 := S(20);
  w := S(820);
  y := S(12);
  l := Lbl(_('Người nhận theo nhóm dữ liệu') + ' · ' + ProTag, y, S(26), False);
  l.Font.Style := [fsBold];
  l.Font.Size := FS(11);
  Inc(y, S(34));
  Lbl(_('Mỗi nhóm dữ liệu (phòng ban…) một danh sách người nhận. Lịch quét bật "Gửi riêng báo cáo từng nhóm dữ liệu" thì mỗi người chỉ nhận báo cáo của nhóm mình (kèm cảnh báo vượt hạn mức của nhóm); IT vẫn nhận bản tổng hợp. Tên nhóm dữ liệu đúng như trong báo cáo (thẻ Nhóm dữ liệu).'), y, S(60), True);
  Inc(y, S(66));
  Grid := TStringGrid.Create(Self);
  Grid.Parent := Self;
  Grid.ColCount := 2;
  Grid.FixedCols := 0;
  Grid.FixedRows := 1;
  Grid.RowCount := 1;
  Grid.Options := Grid.Options + [goEditing, goColSizing, goTabs, goAlwaysShowEditor] - [goRangeSelect];
  Grid.Cells[0, 0] := _('Nhóm dữ liệu');
  Grid.Cells[1, 0] := _('Người nhận (ngăn cách ;)');
  Grid.ColWidths[0] := S(260);
  Grid.ColWidths[1] := w - S(260) - S(24);
  Grid.DefaultRowHeight := S(28);
  rc := LoadUnitRecipients;
  try
    for i := 0 to rc.Count - 1 do
    begin
      r := Grid.RowCount;
      Grid.RowCount := r + 1;
      Grid.Cells[0, r] := rc.Names[i];
      Grid.Cells[1, r] := rc.ValueFromIndex[i];
    end;
    if Units <> nil then
      for i := 0 to Units.Count - 1 do
        if (Trim(Units[i]) <> '') and (rc.IndexOfName(Units[i]) < 0) then
        begin
          r := Grid.RowCount;
          Grid.RowCount := r + 1;
          Grid.Cells[0, r] := Units[i];
        end;
  finally
    rc.Free;
  end;
  if Grid.RowCount = 1 then
    Grid.RowCount := 2;
  Grid.SetBounds(x0, y, w, S(320));
  Inc(y, S(330));
  Btn(_('Thêm dòng'), 'plus', x0, bkLight, @AddClick);
  b := Btn(_('Xoá dòng'), 'trash-2', x0 + S(130), bkLight, @DelClick);
  b := Btn(_('Gửi thư thử tới dòng đang chọn'), 'send', b.Left + b.Width + S(10), bkLight, @TestClick);
  b := Btn(_('Lưu'), 'save', 0, bkPrimary, @SaveClick);
  b.Left := x0 + w - b.Width;
  Inc(y, S(44));
  LblMsg := Lbl('', y, S(40), True);
  Inc(y, S(50));
  Lbl('', y, S(10), True);
end;

procedure TUnitMailPane.AddClick(Sender: TObject);
begin
  Grid.RowCount := Grid.RowCount + 1;
  Grid.Row := Grid.RowCount - 1;
  Grid.Col := 0;
  Grid.SetFocus;
end;

procedure TUnitMailPane.DelClick(Sender: TObject);
begin
  if (Grid.Row >= 1) and (Grid.RowCount > 2) then
    Grid.DeleteRow(Grid.Row)
  else if Grid.Row >= 1 then
  begin
    Grid.Cells[0, Grid.Row] := '';
    Grid.Cells[1, Grid.Row] := '';
  end;
end;

procedure TUnitMailPane.SaveClick(Sender: TObject);
var
  l: TStringList;
  i: Integer;
begin
  l := TStringList.Create;
  try
    for i := 1 to Grid.RowCount - 1 do
      if (Trim(Grid.Cells[0, i]) <> '') and (Trim(Grid.Cells[1, i]) <> '') then
        l.Add(Trim(Grid.Cells[0, i]) + '=' + Trim(Grid.Cells[1, i]));
    SaveUnitRecipients(l);
    LblMsg.Font.Color := ClrOk;
    LblMsg.Caption := Format(_('Đã lưu %d nhóm dữ liệu có người nhận.'), [l.Count]);
  finally
    l.Free;
  end;
end;

procedure TUnitMailPane.TestClick(Sender: TObject);
var
  c: TMailCfg;
  err, nm: string;
begin
  if Grid.Row < 1 then
    Exit;
  nm := Trim(Grid.Cells[0, Grid.Row]);
  c := LoadMailCfg;
  c.ToList := Trim(Grid.Cells[1, Grid.Row]);
  err := MailCfgProblem(c);
  if err = '' then
  begin
    Screen.Cursor := crHourGlass;
    try
      if not SendMail(c, Format(_('Thư thử – báo cáo nhóm dữ liệu %s'), [nm]), Format(_('Thư thử từ %s: địa chỉ này sẽ nhận báo cáo định kỳ của nhóm dữ liệu %s.'), [AppName, nm]), '', [], err) then
        err := _('Không gửi được email: ') + err;
    finally
      Screen.Cursor := crDefault;
    end;
  end;
  if err = '' then
  begin
    LblMsg.Font.Color := ClrOk;
    LblMsg.Caption := _('Đã gửi thư thử tới ') + c.ToList;
  end
  else
  begin
    LblMsg.Font.Color := ClrDanger;
    LblMsg.Caption := err;
  end;
end;

function CreateUnitMailPane(AOwner: TComponent; AParent: TWinControl; Units: TStrings): TWinControl;
begin
  Result := TUnitMailPane.CreatePane(AOwner, AParent, Units);
end;

{ ================= Bộ nguồn quét ================= }

type
  TSourcesForm = class(TForm)
  private
    LbSets: TListBox;
    EdName: TEdit;
    MmPaths: TMemo;
    LblMsg: TLabel;
    FScan: Boolean;
    procedure Fill(const Sel: string);
    procedure SetClick(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure AddDirClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure ScanClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    function Current(out S: TSourceSet): Boolean;
  public
    constructor CreateDlg(AOwner: TComponent; const ASelect: string);
  end;

constructor TSourcesForm.CreateDlg(AOwner: TComponent; const ASelect: string);
var
  hd: TTfaHeader;
  x0, y, lw, rx, rw: Integer;
  b: TTfaButton;
  l: TLabel;

  function Btn(const Cap, Ic: string; X, AY: Integer; Ev: TNotifyEvent; K: TBtnKind = bkLight): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := Self;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.FitWidth;
    Result.SetBounds(X, AY, Result.Width, S(32));
    Result.OnClick := Ev;
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Bộ nguồn quét') + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(20);
  lw := S(220);
  rx := x0 + lw + S(20);
  rw := S(520);
  ClientWidth := rx + rw + S(20);
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.SubTitle := _('Quét nhiều nguồn thành một cây') + ' · ' + ProTag;
  y := hd.Height + S(12);
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.ShowAccelChar := False;
  l.AutoSize := False;
  l.WordWrap := True;
  l.Font.Color := ClrMuted;
  l.Caption := _('Mỗi nguồn (ổ đĩa, thư mục, chia sẻ mạng \\máy\chia sẻ) là một nhánh cấp 1. Các thẻ xem chung cả bộ; báo cáo: tổng hợp + mỗi nguồn một báo cáo. Dòng lệnh / lịch: --sources "<tên bộ>".');
  l.SetBounds(x0, y, ClientWidth - 2 * x0, S(40));
  Inc(y, S(46));
  LbSets := TListBox.Create(Self);
  LbSets.Parent := Self;
  LbSets.SetBounds(x0, y, lw, S(250));
  LbSets.OnClick := @SetClick;
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.Caption := _('Tên bộ nguồn');
  l.SetBounds(rx, y, rw, S(20));
  EdName := TEdit.Create(Self);
  EdName.Parent := Self;
  EdName.TextHint := _('VD Máy chủ file');
  EdName.SetBounds(rx, y + S(20), rw, S(28));
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.Caption := _('Nguồn – mỗi dòng một đường dẫn');
  l.SetBounds(rx, y + S(56), rw, S(20));
  MmPaths := TMemo.Create(Self);
  MmPaths.Parent := Self;
  MmPaths.ScrollBars := ssAutoBoth;
  MmPaths.WordWrap := False;
  MmPaths.TextHint := '\\fs01\Data' + LineEnding + '\\fs02\Share' + LineEnding + 'D:\Projects'; {noi18n}
  MmPaths.SetBounds(rx, y + S(76), rw, S(134));
  b := Btn(_('Thêm thư mục…'), 'folder-plus', rx, y + S(218), @AddDirClick);
  b := Btn(_('Lưu bộ'), 'save', b.Left + b.Width + S(8), y + S(218), @SaveClick);
  b := Btn(_('Xoá bộ'), 'trash-2', b.Left + b.Width + S(8), y + S(218), @DelClick, bkLight);
  b := Btn(_('Mới'), 'plus', x0, y + S(258), @NewClick, bkLight);
  Inc(y, S(300));
  LblMsg := TLabel.Create(Self);
  LblMsg.Parent := Self;
  LblMsg.ShowAccelChar := False;
  LblMsg.AutoSize := False;
  LblMsg.WordWrap := True;
  LblMsg.Font.Color := ClrMuted;
  LblMsg.SetBounds(x0, y, ClientWidth - 2 * x0, S(36));
  Inc(y, S(40));
  b := Btn(_('Đóng'), '', 0, y, @CloseClick, bkLight);
  b.Width := Max(b.Width, S(100));
  b.Left := ClientWidth - x0 - b.Width;
  rx := b.Left;
  b := Btn(_('Quét bộ này'), 'play', 0, y, @ScanClick, bkPrimary);
  b.Left := rx - S(10) - b.Width;
  ClientHeight := y + S(32) + S(16);
  Fill(ASelect);
end;

procedure TSourcesForm.Fill(const Sel: string);
var
  l: TStringList;
  i: Integer;
begin
  l := ListSourceSets;
  try
    LbSets.Items.Assign(l);
  finally
    l.Free;
  end;
  i := -1;
  if Sel <> '' then
    for i := LbSets.Items.Count - 1 downto -1 do
      if (i >= 0) and SameText(LbSets.Items[i], Sel) then
        Break;
  if (i < 0) and (LbSets.Items.Count > 0) and (Sel = '') then
    i := 0;
  LbSets.ItemIndex := i;
  SetClick(nil);
end;

procedure TSourcesForm.SetClick(Sender: TObject);
var
  s: TSourceSet;
  p: string;
begin
  if (LbSets.ItemIndex >= 0) and LoadSourceSet(LbSets.Items[LbSets.ItemIndex], s) then
  begin
    EdName.Text := s.Name;
    MmPaths.Lines.Clear;
    for p in s.Paths do
      MmPaths.Lines.Add(p);
  end;
end;

procedure TSourcesForm.NewClick(Sender: TObject);
begin
  LbSets.ItemIndex := -1;
  EdName.Text := '';
  MmPaths.Lines.Clear;
  EdName.SetFocus;
end;

procedure TSourcesForm.AddDirClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Thêm nguồn quét');
    if d.Execute then
      MmPaths.Lines.Add(d.FileName);
  finally
    d.Free;
  end;
end;

function TSourcesForm.Current(out S: TSourceSet): Boolean;
var
  p: string;
begin
  S.Name := Trim(EdName.Text);
  S.Paths := SplitSources(StringReplace(MmPaths.Text, LineEnding, '|', [rfReplaceAll]));
  Result := False;
  LblMsg.Font.Color := ClrDanger;
  if S.Name = '' then
    LblMsg.Caption := _('Hãy đặt tên bộ nguồn.')
  else if Pos('|', S.Name) > 0 then
    LblMsg.Caption := _('Tên bộ nguồn không được có ký tự |')
  else if Length(S.Paths) = 0 then
    LblMsg.Caption := _('Chưa có nguồn nào.')
  else
  begin
    Result := True;
    LblMsg.Font.Color := ClrMuted;
    LblMsg.Caption := '';
    for p in S.Paths do
      if not DirectoryExists(NormalizeScanPath(p)) then
      begin
        LblMsg.Font.Color := ClrWarn;
        LblMsg.Caption := LblMsg.Caption + IfThen(LblMsg.Caption <> '', ' · ', _('Hiện không mở được: ')) + p;
      end;
  end;
end;

procedure TSourcesForm.SaveClick(Sender: TObject);
var
  s: TSourceSet;
begin
  if not Current(s) then
    Exit;
  if (LbSets.ItemIndex >= 0) and not SameText(LbSets.Items[LbSets.ItemIndex], s.Name) then
    DeleteSourceSet(LbSets.Items[LbSets.ItemIndex]);   // đổi tên
  SaveSourceSet(s);
  Fill(s.Name);
  if LblMsg.Caption = '' then
  begin
    LblMsg.Font.Color := ClrOk;
    LblMsg.Caption := _('Đã lưu bộ nguồn ') + s.Name;
  end;
end;

procedure TSourcesForm.DelClick(Sender: TObject);
begin
  if LbSets.ItemIndex < 0 then
    Exit;
  if MessageDlg(AppName, Format(_('Xoá bộ nguồn "%s"? (Không đụng tới dữ liệu.)'), [LbSets.Items[LbSets.ItemIndex]]),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  DeleteSourceSet(LbSets.Items[LbSets.ItemIndex]);
  Fill('');
end;

procedure TSourcesForm.ScanClick(Sender: TObject);
var
  s: TSourceSet;
begin
  if not Current(s) then
    Exit;
  SaveSourceSet(s);
  FScan := True;
  Close;
end;

procedure TSourcesForm.CloseClick(Sender: TObject);
begin
  Close;
end;

function ShowSourceSets(AOwner: TComponent; const ASelect: string; out AName, APaths: string): Boolean;
var
  f: TSourcesForm;
  s: TSourceSet;
begin
  AName := '';
  APaths := '';
  f := TSourcesForm.CreateDlg(AOwner, ASelect);
  try
    f.ShowModal;
    Result := f.FScan and f.Current(s);
    if Result then
    begin
      AName := s.Name;
      APaths := JoinSources(s.Paths);
    end;
  finally
    f.Free;
  end;
end;


end.
