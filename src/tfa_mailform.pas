{ tFolderAudit – hộp thoại "Email & cảnh báo" (PRO) và "Bộ nguồn quét" (quét nhiều nguồn – PRO).
  Cấu hình dùng chung với dòng lệnh / bản máy chủ: mail.ini (tfa_mail, tfa_alerts), sources.ini (tfa_sources). }
unit tfa_mailform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls;

procedure ShowMailSettings(AOwner: TComponent);
{ quản lý bộ nguồn quét; True khi người dùng bấm "Quét bộ này" (AName, APaths = bộ cần quét) }
function ShowSourceSets(AOwner: TComponent; const ASelect: string; out AName, APaths: string): Boolean;
{ lịch quét & gửi báo cáo (Windows Task Scheduler chạy bản dòng lệnh; Linux: dòng crontab) – PRO.
  ScanSpec = thư mục hoặc "nguồn 1|nguồn 2"; SetName = tên bộ nguồn ('' nếu một nguồn) }
procedure ShowScanSchedule(AOwner: TComponent; const ScanSpec, SetName: string; Profiles: TStrings;
  const AProfile, AOutDir: string);

implementation

uses
  Dialogs, Math, StrUtils, tfa_ui, tfa_i18n, tfa_mail, tfa_alerts, tfa_sources, tfa_pro, tfa_brand, tfa_sys, tfa_scan,
  tfa_copy, tfa_cliguide, tfa_remote, Clipbrd, LCLIntf;

{ ================= Email & cảnh báo ================= }

type
  TMailForm = class(TForm)
  private
    CbPreset, CbSec: TComboBox;
    EdHost, EdPort, EdUser, EdPass, EdFrom, EdFromName, EdTo, EdPrefix, EdMax: TEdit;
    ChkDisk, ChkGrow, ChkQuota, ChkRansom: TCheckBox;
    EdDiskPct, EdFullDays, EdGrowPct, EdGrowMin, EdGrowGB, EdQuotaWarn: TEdit;
    MmQuotas: TMemo;
    LblMsg: TLabel;
    FHadPass: Boolean;
    FGraphIdx: Integer;   // mục "Microsoft 365 – Graph" trong Dịch vụ (-1 = chưa bật tính năng thử nghiệm)
    procedure PresetChange(Sender: TObject);
    function GraphLogin: Boolean;
    procedure SaveClick(Sender: TObject);
    procedure TestClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    function Collect(out C: TMailCfg; out A: TAlertCfg): Boolean;
  public
    constructor CreateDlg(AOwner: TComponent);
  end;

constructor TMailForm.CreateDlg(AOwner: TComponent);
var
  hd: TTfaHeader;
  c: TMailCfg;
  a: TAlertCfg;
  x0, x1, cw, y0, y, y1, i: Integer;
  b: TTfaButton;
  l: TLabel;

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
    Lbl(Cap, X, AY, W);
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
  inherited CreateNew(AOwner, 1);
  Caption := _('Email & cảnh báo') + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(20);
  cw := S(400);
  x1 := x0 + cw + S(32);
  ClientWidth := x1 + cw + S(20);
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.SubTitle := _('Email & cảnh báo theo ngưỡng') + ' · ' + ProTag;
  c := LoadMailCfg;
  a := LoadAlertCfg;
  FHadPass := c.Pass <> '';
  y0 := hd.Height + S(12);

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
  l := Lbl({$IFDEF WINDOWS}_('Mật khẩu mã hoá bằng DPAPI của Windows. Gmail / Microsoft 365 bật xác minh 2 bước thì dùng mật khẩu ứng dụng.'){$ELSE}
    _('Gmail / Microsoft 365 bật xác minh 2 bước thì dùng mật khẩu ứng dụng.'){$ENDIF}, x0, y, cw, True);
  l.Height := S(40);
  Inc(y, S(44));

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
  l := Lbl(_('Gửi email khi nào: chọn ở từng lịch (Xuất báo cáo › Lịch quét & gửi báo cáo; bản máy chủ: từng công việc).'), x1, y, cw, True);
  l.Height := S(56);
  Inc(y, S(60));
  y := Max(y, y1);

  LblMsg := Lbl('', x0, y, ClientWidth - 2 * x0, True);
  LblMsg.Height := S(36);
  Inc(y, S(40));
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkLight;
  b.Caption := _('Đóng');
  b.FitWidth;
  b.Width := Max(b.Width, S(100));
  b.SetBounds(ClientWidth - x0 - b.Width, y, b.Width, S(34));
  b.OnClick := @CloseClick;
  i := b.Left;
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
  ClientHeight := y + S(34) + S(16);
end;

procedure TMailForm.PresetChange(Sender: TObject);
var
  k: Integer;
begin
  if (FGraphIdx >= 0) and (CbPreset.ItemIndex = FGraphIdx) then
  begin
    LblMsg.Font.Color := ClrMuted;
    LblMsg.Caption := _('Graph: không dùng máy chủ SMTP / mật khẩu – bấm Lưu để đăng nhập Microsoft 365 bằng mã thiết bị (quyền Mail.Send).');
    Exit;
  end;
  k := CbPreset.ItemIndex - 1;
  if (k < 0) or (k > High(MAIL_PRESETS)) then
    Exit;
  EdHost.Text := MAIL_PRESETS[k].Host;
  EdPort.Text := IntToStr(MAIL_PRESETS[k].Port);
  CbSec.ItemIndex := MAIL_PRESETS[k].Security;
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

procedure TMailForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure ShowMailSettings(AOwner: TComponent);
var
  f: TMailForm;
begin
  f := TMailForm.CreateDlg(AOwner);
  try
    f.ShowModal;
  finally
    f.Free;
  end;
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

{ ================= Lịch quét & gửi báo cáo ================= }

type
  TSchedForm = class(TForm)
  private
    FSpec, FSet: string;
    EdName, EdDir, EdTime, EdEvery: TEdit;
    CbProf, CbFreq, CbDay, CbMail: TComboBox;
    ChkPdf, ChkHtml, ChkCsv, ChkSec: TCheckBox;
    MmCmd: TMemo;
    LblMsg: TLabel;
    function Cmd: string;
    function TaskName: string;
    procedure Changed(Sender: TObject);
    procedure DirClick(Sender: TObject);
    procedure SetClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent; const ScanSpec, ASetName: string; Profiles: TStrings;
      const AProfile, AOutDir: string);
  end;

constructor TSchedForm.CreateDlg(AOwner: TComponent; const ScanSpec, ASetName: string; Profiles: TStrings;
  const AProfile, AOutDir: string);
var
  hd: TTfaHeader;
  x0, w, y, i: Integer;
  b: TTfaButton;
  nm: string;

  function Lbl(const Cap: string; X, AY, AW: Integer; Muted: Boolean = False): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Caption := Cap;
    if Muted then
      Result.Font.Color := ClrMuted;
    Result.SetBounds(X, AY, AW, S(20));
  end;

  function Cb(X, AY, AW: Integer; const Items: array of string; Idx: Integer): TComboBox;
  var
    k: Integer;
  begin
    Result := TComboBox.Create(Self);
    Result.Parent := Self;
    Result.Style := csDropDownList;
    for k := 0 to High(Items) do
      Result.Items.Add(Items[k]);
    Result.ItemIndex := Idx;
    Result.SetBounds(X, AY, AW, S(28));
    Result.OnChange := @Changed;
  end;

  function Ck(const Cap: string; X, AY, AW: Integer; V: Boolean): TCheckBox;
  begin
    Result := TCheckBox.Create(Self);
    Result.Parent := Self;
    Result.Caption := Cap;
    Result.Checked := V;
    Result.SetBounds(X, AY, AW, S(24));
    Result.OnClick := @Changed;
  end;

  function Ed(X, AY, AW: Integer; const V: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.Text := V;
    Result.SetBounds(X, AY, AW, S(28));
    Result.OnChange := @Changed;
  end;

begin
  inherited CreateNew(AOwner, 1);
  FSpec := ScanSpec;
  FSet := ASetName;
  Caption := _('Lịch quét & gửi báo cáo') + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(20);
  w := S(640);
  ClientWidth := w + 2 * x0;
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.SubTitle := _('Lịch quét & gửi báo cáo qua email') + ' · ' + ProTag;
  y := hd.Height + S(12);
  if ASetName <> '' then
    nm := ASetName
  else
    nm := ExtractFileName(ExcludeTrailingPathDelimiter(ScanSpec));
  if nm = '' then
    nm := StringReplace(ScanSpec, ':', '', [rfReplaceAll]);
  Lbl(_('Quét: ') + IfThen(ASetName <> '', ASetName + ' – ' + StringReplace(ScanSpec, '|', ' · ', [rfReplaceAll]), ScanSpec),
    x0, y, w, True).Height := S(36);
  Inc(y, S(40));
  Lbl(_('Tên lịch'), x0, y, S(300));
  Lbl(_('Hồ sơ báo cáo'), x0 + S(320), y, S(320));
  EdName := Ed(x0, y + S(20), S(300), nm);
  CbProf := Cb(x0 + S(320), y + S(20), S(320), [], -1);
  CbProf.Items.Assign(Profiles);
  CbProf.ItemIndex := Max(0, CbProf.Items.IndexOf(AProfile));
  Inc(y, S(56));
  Lbl(_('Chạy'), x0, y, S(200));
  CbFreq := Cb(x0, y + S(20), S(200), [_('Hằng ngày'), _('Hằng tuần'), _('Mỗi vài giờ')], 1);
  Lbl(_('Giờ'), x0 + S(220), y, S(100));
  EdTime := Ed(x0 + S(220), y + S(20), S(100), '07:00');
  Lbl(_('Thứ (hằng tuần)'), x0 + S(340), y, S(150));
  CbDay := Cb(x0 + S(340), y + S(20), S(150), [_('Thứ Hai'), _('Thứ Ba'), _('Thứ Tư'), _('Thứ Năm'), _('Thứ Sáu'),
    _('Thứ Bảy'), _('Chủ Nhật')], 0);
  Lbl(_('Cách (giờ)'), x0 + S(510), y, S(130));
  EdEvery := Ed(x0 + S(510), y + S(20), S(130), '6');
  EdEvery.NumbersOnly := True;
  Inc(y, S(56));
  Lbl(_('Lưu báo cáo vào thư mục'), x0, y, w);
  EdDir := Ed(x0, y + S(20), w - S(110), AOutDir);
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkLight;
  b.Icon := 'folder-open';
  b.Caption := _('Chọn…');
  b.SetBounds(x0 + w - S(100), y + S(18), S(100), S(32));
  b.OnClick := @DirClick;
  Inc(y, S(56));
  ChkPdf := Ck('PDF', x0, y, S(90), True);
  ChkHtml := Ck('HTML', x0 + S(100), y, S(90), False);
  ChkCsv := Ck('CSV', x0 + S(200), y, S(90), False);
  ChkSec := Ck(_('kèm báo cáo Bảo mật'), x0 + S(300), y, S(300), False);
  Inc(y, S(32));
  Lbl(_('Gửi email sau khi quét'), x0, y, S(300));
  CbMail := Cb(x0, y + S(20), S(300), [MailModeName(mmAlways), MailModeName(mmAlert), MailModeName(mmNever)], 0);
  Lbl(_('Máy chủ SMTP, người nhận, ngưỡng: Cài đặt › Email & cảnh báo.'), x0 + S(320), y + S(22), w - S(320), True).Height := S(36);
  Inc(y, S(60));
  Lbl(_('Lệnh sẽ chạy (bản dòng lệnh – dùng được cho Task Scheduler / cron trên máy khác):'), x0, y, w - S(170), True);
  with Lbl(_('Hướng dẫn dòng lệnh'), x0 + w - S(170), y, S(170)) do
  begin
    Alignment := taRightJustify;
    Font.Color := ClrPrimary;
    Font.Style := [fsUnderline];
    Cursor := crHandPoint;
    OnClick := @GuideClick;
  end;
  Inc(y, S(20));
  MmCmd := TMemo.Create(Self);
  MmCmd.Parent := Self;
  MmCmd.ReadOnly := True;
  MmCmd.WordWrap := True;
  MmCmd.ScrollBars := ssAutoVertical;
  {$IFDEF WINDOWS}MmCmd.Font.Name := 'Consolas';{$ELSE}MmCmd.Font.Name := 'Monospace';{$ENDIF}
  MmCmd.SetBounds(x0, y, w, S(72));
  Inc(y, S(78));
  LblMsg := Lbl('', x0, y, w, True);
  LblMsg.Height := S(36);
  Inc(y, S(40));
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkLight;
  b.Caption := _('Đóng');
  b.SetBounds(ClientWidth - x0 - S(100), y, S(100), S(34));
  b.OnClick := @CloseClick;
  i := b.Left;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkPrimary;
  b.Icon := 'calendar-clock';
  b.Caption := _('Đặt lịch');
  b.FitWidth;
  b.SetBounds(i - S(10) - b.Width, y, b.Width, S(34));
  b.OnClick := @SetClick;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkLight;
  b.Icon := 'trash-2';
  b.Caption := _('Gỡ lịch');
  b.FitWidth;
  b.SetBounds(x0, y, b.Width, S(34));
  b.OnClick := @RemoveClick;
  ClientHeight := y + S(34) + S(16);
  Changed(nil);
end;

function TSchedForm.TaskName: string;
begin
  Result := 'tFolderAudit\' + _('Quét') + ' - ' + StringReplace(Trim(EdName.Text), '\', '-', [rfReplaceAll]);
end;

function TSchedForm.Cmd: string;
var
  base: string;
  ss: TSourceSet;
begin
  Result := '"' + CliExe + '" --lang ' + CurLang;
  if (FSet <> '') and LoadSourceSet(FSet, ss) and SameText(JoinSources(ss.Paths), FSpec) then
    Result := Result + ' --sources "' + FSet + '"'
  else
  begin
    Result := Result + ' --scan "' + FSpec + '"';
    if FSet <> '' then
      Result := Result + ' --set-name "' + FSet + '"';
  end;
  if CbProf.ItemIndex >= 0 then
    Result := Result + ' --profile "' + CbProf.Text + '"';
  base := IncludeTrailingPathDelimiter(Trim(EdDir.Text)) + '{name}_{date}';
  if ChkPdf.Checked then
    Result := Result + ' --pdf "' + base + '.pdf"';
  if ChkHtml.Checked then
    Result := Result + ' --html "' + base + '.html"';
  if ChkCsv.Checked then
    Result := Result + ' --csv "' + base + '.csv"';
  if ChkSec.Checked then
    Result := Result + ' --sec-html "' + base + '_baomat.html"';
  case CbMail.ItemIndex of
    0: Result := Result + ' --mail always';
    1: Result := Result + ' --mail alert';
  else
    Result := Result + ' --alerts';
  end;
end;

procedure TSchedForm.Changed(Sender: TObject);
begin
  if MmCmd = nil then
    Exit;
  CbDay.Enabled := CbFreq.ItemIndex = 1;
  EdEvery.Enabled := CbFreq.ItemIndex = 2;
  MmCmd.Text := Cmd;
end;

procedure TSchedForm.DirClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Lưu báo cáo vào thư mục');
    if DirectoryExists(EdDir.Text) then
      d.InitialDir := EdDir.Text;
    if d.Execute then
      EdDir.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TSchedForm.SetClick(Sender: TObject);
var
  err: string;
  freq, day: Integer;
begin
  if not ProAllowed(pfEmail) then
  begin
    LblMsg.Font.Color := ClrDanger;
    LblMsg.Caption := ProLockedMsg(pfEmail);
    Exit;
  end;
  if (Trim(EdName.Text) = '') or (Trim(EdDir.Text) = '') then
  begin
    LblMsg.Font.Color := ClrDanger;
    LblMsg.Caption := _('Cần tên lịch và thư mục lưu báo cáo.');
    Exit;
  end;
  if not (ChkPdf.Checked or ChkHtml.Checked or ChkCsv.Checked) then
    ChkPdf.Checked := True;
  ForceDirectories(Trim(EdDir.Text));
  freq := CbFreq.ItemIndex + 1;
  if freq = 3 then
    day := EnsureRange(StrToIntDef(EdEvery.Text, 6), 1, 23)
  else
    day := CbDay.ItemIndex + 1;
  if ScheduleTask(TaskName, Cmd, freq, day, Trim(EdTime.Text), err) then
  begin
    LblMsg.Font.Color := ClrOk;
    LblMsg.Caption := _('Đã đặt lịch trong Task Scheduler: ') + TaskName;
  end
  else
  begin
    {$IFDEF WINDOWS}LblMsg.Font.Color := ClrDanger;{$ELSE}LblMsg.Font.Color := ClrMuted;{$ENDIF}
    LblMsg.Caption := err;
  end;
end;

procedure TSchedForm.RemoveClick(Sender: TObject);
var
  err: string;
begin
  if ScheduleTask(TaskName, '', 0, 0, '', err) then
  begin
    LblMsg.Font.Color := ClrMuted;
    LblMsg.Caption := _('Đã gỡ lịch ') + TaskName;
  end
  else
  begin
    LblMsg.Font.Color := ClrDanger;
    LblMsg.Caption := err;
  end;
end;

procedure TSchedForm.GuideClick(Sender: TObject);
var
  f: string;
begin
  f := WriteCliGuide('');
  if f <> '' then
    OpenDocument(f);
end;

procedure TSchedForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure ShowScanSchedule(AOwner: TComponent; const ScanSpec, SetName: string; Profiles: TStrings;
  const AProfile, AOutDir: string);
var
  f: TSchedForm;
begin
  f := TSchedForm.CreateDlg(AOwner, ScanSpec, SetName, Profiles, AProfile, AOutDir);
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.
