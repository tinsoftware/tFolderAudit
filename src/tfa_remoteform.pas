{ tFolderAudit – hộp thoại "Nguồn quét từ xa" (GĐ7g – BẢN THỬ NGHIỆM): kết nối FTP / FTPS / SFTP (miễn phí) và
  OneDrive / SharePoint (PRO, Microsoft Graph, đăng nhập bằng mã thiết bị). Kết nối dùng chung với dòng lệnh (remote.ini). }
unit tfa_remoteform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls;

{ quản lý kết nối; True khi người dùng bấm "Quét kết nối này" (AUri = đường dẫn cần quét) }
function ShowRemoteSources(AOwner: TComponent; const ASelect: string; out AUri: string): Boolean;

implementation

uses
  Dialogs, Math, StrUtils, Clipbrd, LCLIntf, tfa_ui, tfa_i18n, tfa_remote, tfa_pro, tfa_brand;

type
  TRemoteForm = class(TForm)
  private
    LbConn: TListBox;
    ChkOn: TCheckBox;
    LblLock: TLabel;
    EdName, EdHost, EdPort, EdUser, EdPass, EdRoot, EdKey, EdTenant, EdClient, EdSite, EdLib: TEdit;
    CbKind, CbAuth: TComboBox;
    ChkCert: TCheckBox;
    LblAcct, LblMsg, LblPass: TLabel;
    FFtp, FM365: array of TControl;
    BtnLogin: TTfaButton;
    FHadPass: Boolean;
    FOldName: string;
    FUri: string;
    procedure Fill(const Sel: string);
    procedure ConnClick(Sender: TObject);
    procedure KindChange(Sender: TObject);
    procedure OnChange(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure TestClick(Sender: TObject);
    procedure LoginClick(Sender: TObject);
    procedure ScanClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    function Collect(out P: TRemoteProfile): Boolean;
    function CheckOpen: Boolean;
    procedure Msg(const S: string; C: TColor);
  public
    constructor CreateDlg(AOwner: TComponent; const ASelect: string);
  end;

constructor TRemoteForm.CreateDlg(AOwner: TComponent; const ASelect: string);
var
  hd: TTfaHeader;
  x0, lw, rx, rw, y, y0, hw: Integer;
  b: TTfaButton;
  k: TRemoteKind;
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

  function Ed(X, AY, W: Integer; const Hint: string = ''): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.TextHint := Hint;
    Result.SetBounds(X, AY, W, S(28));
  end;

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

  procedure Ftp(C: TControl);
  begin
    SetLength(FFtp, Length(FFtp) + 1);
    FFtp[High(FFtp)] := C;
  end;

  procedure M365(C: TControl);
  begin
    SetLength(FM365, Length(FM365) + 1);
    FM365[High(FM365)] := C;
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Nguồn quét từ xa') + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(20);
  lw := S(220);
  rx := x0 + lw + S(20);
  rw := S(540);
  hw := (rw - S(16)) div 2;
  ClientWidth := rx + rw + S(20);
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.SubTitle := _('FTP / SFTP · OneDrive / SharePoint') + ' · ' + _('BẢN THỬ NGHIỆM');
  y := hd.Height + S(12);
  l := Lbl(_('Chỉ đọc danh sách thư mục & file (tên, dung lượng, ngày sửa) – không tải nội dung, không sửa gì trên máy chủ. Đường dẫn quét: ftp://<kết nối>/<thư mục>, dùng được trong bộ nguồn quét và dòng lệnh.'),
    x0, y, ClientWidth - 2 * x0, True);
  l.Height := S(40);
  Inc(y, S(44));
  ChkOn := TCheckBox.Create(Self);
  ChkOn.Parent := Self;
  ChkOn.Caption := _('Bật nguồn quét từ xa (bản thử nghiệm – chưa kiểm thử đầy đủ)');
  ChkOn.Checked := RemoteEnabled;
  ChkOn.SetBounds(x0, y, ClientWidth - 2 * x0, S(24));
  ChkOn.OnClick := @OnChange;
  Inc(y, S(26));
  LblLock := Lbl('', x0, y, ClientWidth - 2 * x0);
  LblLock.Font.Color := ClrWarn;
  LblLock.Height := S(20);
  Inc(y, S(26));
  y0 := y;
  LbConn := TListBox.Create(Self);
  LbConn.Parent := Self;
  LbConn.SetBounds(x0, y, lw, S(330));
  LbConn.OnClick := @ConnClick;
  Lbl(_('Tên kết nối'), rx, y, hw);
  Lbl(_('Loại'), rx + hw + S(16), y, hw);
  EdName := Ed(rx, y + S(20), hw, _('VD NAS01'));
  CbKind := TComboBox.Create(Self);
  CbKind.Parent := Self;
  CbKind.Style := csDropDownList;
  for k := Low(TRemoteKind) to High(TRemoteKind) do
    if IsM365Kind(k) then
      CbKind.Items.Add(RemoteKindName(k) + ProSuffix)
    else
      CbKind.Items.Add(RemoteKindName(k));
  CbKind.ItemIndex := 0;
  CbKind.SetBounds(rx + hw + S(16), y + S(20), hw, S(28));
  CbKind.OnChange := @KindChange;
  Inc(y, S(56));
  // FTP / SFTP
  Ftp(Lbl(_('Máy chủ'), rx, y, hw));
  Ftp(Lbl(_('Cổng (trống = mặc định)'), rx + hw + S(16), y, hw));
  EdHost := Ed(rx, y + S(20), hw, 'nas01.congty.local'); {noi18n}
  Ftp(EdHost);
  EdPort := Ed(rx + hw + S(16), y + S(20), hw, '21 · 990 · 22'); {noi18n}
  EdPort.NumbersOnly := True;
  Ftp(EdPort);
  // M365
  M365(Lbl(_('Cách đăng nhập'), rx, y, hw));
  M365(Lbl(_('Tenant (trống = organizations)'), rx + hw + S(16), y, hw));
  CbAuth := TComboBox.Create(Self);
  CbAuth.Parent := Self;
  CbAuth.Style := csDropDownList;
  CbAuth.Items.Add(_('Ứng dụng tinsoftware (sắp có)'));
  CbAuth.Items.Add(_('Client ID riêng (Microsoft Entra ID)'));
  CbAuth.ItemIndex := 1;
  CbAuth.SetBounds(rx, y + S(20), hw, S(28));
  CbAuth.OnChange := @OnChange;
  M365(CbAuth);
  EdTenant := Ed(rx + hw + S(16), y + S(20), hw, 'congty.onmicrosoft.com'); {noi18n}
  M365(EdTenant);
  Inc(y, S(56));
  Ftp(Lbl(_('Tài khoản'), rx, y, hw));
  LblPass := Lbl(_('Mật khẩu'), rx + hw + S(16), y, hw);
  Ftp(LblPass);
  EdUser := Ed(rx, y + S(20), hw, _('trống = ẩn danh / khoá SSH'));
  Ftp(EdUser);
  EdPass := Ed(rx + hw + S(16), y + S(20), hw);
  EdPass.PasswordChar := '*';
  Ftp(EdPass);
  M365(Lbl(_('Client ID (Application ID)'), rx, y, rw));
  EdClient := Ed(rx, y + S(20), rw, '00000000-0000-0000-0000-000000000000'); {noi18n}
  M365(EdClient);
  Inc(y, S(56));
  Ftp(Lbl(_('Vân tay khoá máy chủ SFTP (SHA256, base64 – trống = không kiểm tra)'), rx, y, rw));
  EdKey := Ed(rx, y + S(20), rw);
  Ftp(EdKey);
  M365(Lbl(_('Site SharePoint (VD https://congty.sharepoint.com/sites/KeToan)'), rx, y, hw * 2));
  EdSite := Ed(rx, y + S(20), hw, 'https://congty.sharepoint.com/sites/KeToan'); {noi18n}
  M365(EdSite);
  EdLib := Ed(rx + hw + S(16), y + S(20), hw, _('thư viện – trống = Documents'));
  M365(EdLib);
  Inc(y, S(56));
  Lbl(_('Thư mục gốc (trống = gốc máy chủ / thư viện)'), rx, y, rw);
  EdRoot := Ed(rx, y + S(20), rw, '/data');  {noi18n}
  Inc(y, S(54));
  ChkCert := TCheckBox.Create(Self);
  ChkCert.Parent := Self;
  ChkCert.Caption := _('FTPS: chấp nhận chứng chỉ tự ký (NAS trong mạng nội bộ)');
  ChkCert.SetBounds(rx, y, rw, S(24));
  Ftp(ChkCert);
  LblAcct := Lbl('', rx, y + S(4), rw - S(200), True);
  M365(LblAcct);
  BtnLogin := Btn(_('Đăng nhập Microsoft…'), 'log-in', 0, y, @LoginClick);
  BtnLogin.Left := rx + rw - BtnLogin.Width;
  M365(BtnLogin);
  Inc(y, S(34));
  b := Btn(_('Lưu'), 'save', rx, y, @SaveClick);
  b := Btn(_('Kiểm tra kết nối'), 'plug', b.Left + b.Width + S(8), y, @TestClick);
  b := Btn(_('Xoá'), 'trash-2', b.Left + b.Width + S(8), y, @DelClick);
  Btn(_('Mới'), 'plus', x0, y0 + S(338), @NewClick);
  y := Max(y + S(40), y0 + S(380));
  LblMsg := Lbl('', x0, y, ClientWidth - 2 * x0, True);
  LblMsg.Height := S(40);
  Inc(y, S(44));
  b := Btn(_('Đóng'), '', 0, y, @CloseClick);
  b.Width := Max(b.Width, S(100));
  b.Left := ClientWidth - x0 - b.Width;
  rx := b.Left;
  b := Btn(_('Quét kết nối này'), 'play', 0, y, @ScanClick, bkPrimary);
  b.Left := rx - S(10) - b.Width;
  ClientHeight := y + S(32) + S(16);
  Fill(ASelect);
  OnChange(nil);
end;

procedure TRemoteForm.Msg(const S: string; C: TColor);
begin
  LblMsg.Font.Color := C;
  LblMsg.Caption := S;
end;

procedure TRemoteForm.Fill(const Sel: string);
var
  l: TStringList;
  i: Integer;
begin
  l := ListRemoteProfiles;
  try
    LbConn.Items.Assign(l);
  finally
    l.Free;
  end;
  LbConn.ItemIndex := -1;
  for i := 0 to LbConn.Items.Count - 1 do
    if SameText(LbConn.Items[i], Sel) then
      LbConn.ItemIndex := i;
  if (LbConn.ItemIndex < 0) and (LbConn.Items.Count > 0) then
    LbConn.ItemIndex := 0;
  if LbConn.ItemIndex >= 0 then
    ConnClick(nil)
  else
    NewClick(nil);
end;

procedure TRemoteForm.ConnClick(Sender: TObject);
var
  p: TRemoteProfile;
begin
  if (LbConn.ItemIndex < 0) or not LoadRemoteProfile(LbConn.Items[LbConn.ItemIndex], p) then
    Exit;
  FOldName := p.Name;
  EdName.Text := p.Name;
  CbKind.ItemIndex := Ord(p.Kind);
  EdHost.Text := p.Host;
  if p.Port > 0 then
    EdPort.Text := IntToStr(p.Port)
  else
    EdPort.Text := '';
  EdUser.Text := p.User;
  EdPass.Text := '';
  FHadPass := p.Pass <> '';
  if FHadPass then
    LblPass.Caption := _('Mật khẩu (đã lưu – trống = giữ)')
  else
    LblPass.Caption := _('Mật khẩu');
  EdRoot.Text := p.Root;
  ChkCert.Checked := p.IgnoreCert;
  EdKey.Text := p.HostKey;
  CbAuth.ItemIndex := EnsureRange(p.AuthMode, 0, 1);
  EdTenant.Text := IfThen(p.Tenant = 'organizations', '', p.Tenant);
  EdClient.Text := p.ClientId;
  EdSite.Text := p.SiteUrl;
  EdLib.Text := p.DocLib;
  if p.Refresh <> '' then
    LblAcct.Caption := _('Đã đăng nhập') + IfThen(p.Account <> '', ': ' + p.Account)
  else
    LblAcct.Caption := _('Chưa đăng nhập Microsoft 365');
  KindChange(nil);
  Msg('', ClrMuted);
end;

procedure TRemoteForm.KindChange(Sender: TObject);
var
  m: Boolean;
  c: TControl;
  k: TRemoteKind;
begin
  k := TRemoteKind(Max(0, CbKind.ItemIndex));
  m := IsM365Kind(k);
  for c in FFtp do
    c.Visible := not m;
  for c in FM365 do
    c.Visible := m;
  EdSite.Enabled := k = rkSharePoint;
  EdLib.Enabled := k = rkSharePoint;
  EdKey.Enabled := k = rkSftp;
  ChkCert.Enabled := k = rkFtps;
  if Sender <> nil then
    case k of
      rkFtp: EdPort.TextHint := '21';
      rkFtps: EdPort.TextHint := '21';
      rkSftp: EdPort.TextHint := '22';
    end;
end;

procedure TRemoteForm.OnChange(Sender: TObject);
begin
  if Sender = ChkOn then
    SetRemoteEnabled(ChkOn.Checked);
  if RemoteEnabled then
    LblLock.Caption := ''
  else
    LblLock.Caption := _('Đang khoá: lưu kết nối được, nhưng chưa kiểm tra / quét được cho tới khi bật ô trên.');
  EdClient.Enabled := CbAuth.ItemIndex = 1;
end;

procedure TRemoteForm.NewClick(Sender: TObject);
begin
  LbConn.ItemIndex := -1;
  FOldName := '';
  FHadPass := False;
  EdName.Text := '';
  EdHost.Text := '';
  EdPort.Text := '';
  EdUser.Text := '';
  EdPass.Text := '';
  LblPass.Caption := _('Mật khẩu');
  EdRoot.Text := '';
  EdKey.Text := '';
  EdTenant.Text := '';
  EdClient.Text := '';
  EdSite.Text := '';
  EdLib.Text := '';
  ChkCert.Checked := False;
  CbAuth.ItemIndex := IfThen(M365_SHARED_CLIENT_ID = '', 1, 0);
  LblAcct.Caption := '';
  KindChange(nil);
  Msg('', ClrMuted);
  if EdName.CanFocus then
    EdName.SetFocus;
end;

function TRemoteForm.Collect(out P: TRemoteProfile): Boolean;
var
  old: TRemoteProfile;
  n: string;
begin
  Result := False;
  n := Trim(EdName.Text);
  if (n = '') or (Pos('/', n) > 0) or (Pos('|', n) > 0) or (Pos(':', n) > 0) then
  begin
    Msg(_('Hãy đặt tên kết nối (không chứa / | :).'), ClrDanger);
    Exit;
  end;
  if (FOldName = '') or not LoadRemoteProfile(FOldName, old) then
    old := DefaultRemoteProfile(rkFtp);
  P := old;
  P.Name := n;
  P.Kind := TRemoteKind(Max(0, CbKind.ItemIndex));
  P.Host := Trim(EdHost.Text);
  P.Port := StrToIntDef(Trim(EdPort.Text), 0);
  P.User := Trim(EdUser.Text);
  if EdPass.Text <> '' then
    P.Pass := EdPass.Text
  else if not FHadPass then
    P.Pass := '';
  P.Root := Trim(EdRoot.Text);
  P.IgnoreCert := ChkCert.Checked;
  P.HostKey := Trim(EdKey.Text);
  P.AuthMode := Max(0, CbAuth.ItemIndex);
  P.Tenant := Trim(EdTenant.Text);
  if P.Tenant = '' then
    P.Tenant := 'organizations';
  // đổi tenant / Client ID → phải đăng nhập lại
  if (P.ClientId <> Trim(EdClient.Text)) or (old.Tenant <> P.Tenant) or (old.AuthMode <> P.AuthMode) then
  begin
    P.Refresh := '';
    P.Account := '';
  end;
  P.ClientId := Trim(EdClient.Text);
  P.SiteUrl := Trim(EdSite.Text);
  P.DocLib := Trim(EdLib.Text);
  if not IsM365Kind(P.Kind) and (P.Host = '') then
  begin
    Msg(_('Chưa nhập máy chủ.'), ClrDanger);
    Exit;
  end;
  if (P.Kind = rkSharePoint) and (P.SiteUrl = '') then
  begin
    Msg(_('Chưa nhập địa chỉ site SharePoint.'), ClrDanger);
    Exit;
  end;
  Result := True;
end;

procedure TRemoteForm.SaveClick(Sender: TObject);
var
  p: TRemoteProfile;
begin
  if not Collect(p) then
    Exit;
  if (FOldName <> '') and not SameText(FOldName, p.Name) then
    DeleteRemoteProfile(FOldName);
  SaveRemoteProfile(p);
  Fill(p.Name);
  Msg(_('Đã lưu kết nối ') + ProfileUri(p), ClrOk);
end;

procedure TRemoteForm.DelClick(Sender: TObject);
begin
  if FOldName = '' then
    Exit;
  if MessageDlg(AppName, Format(_('Xoá kết nối "%s"? (Không đụng tới dữ liệu trên máy chủ.)'), [FOldName]),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  DeleteRemoteProfile(FOldName);
  Fill('');
end;

{ đã bật thử nghiệm + đủ quyền PRO cho OneDrive / SharePoint }
function TRemoteForm.CheckOpen: Boolean;
begin
  Result := False;
  if not RemoteEnabled then
  begin
    Msg(RemoteLockedMsg, ClrWarn);
    Exit;
  end;
  if IsM365Kind(TRemoteKind(Max(0, CbKind.ItemIndex))) and not ProAllowed(pfM365) then
  begin
    Msg(_('Nguồn OneDrive / SharePoint là tính năng PRO.'), ClrDanger);
    Exit;
  end;
  Result := True;
end;

procedure TRemoteForm.TestClick(Sender: TObject);
var
  p: TRemoteProfile;
  m: string;
begin
  if not Collect(p) or not CheckOpen then
    Exit;
  SaveClick(nil);
  Msg(_('Đang kết nối…'), ClrMuted);
  Screen.Cursor := crHourGlass;
  try
    Application.ProcessMessages;
    if TestRemote(ProfileUri(p), m) then
      Msg(m, ClrOk)
    else
      Msg(m, ClrDanger);
  finally
    Screen.Cursor := crDefault;
  end;
end;

{ đăng nhập Microsoft 365 bằng mã thiết bị: mở trang đăng nhập, người dùng nhập mã, app hỏi lại tới khi xong }
procedure TRemoteForm.LoginClick(Sender: TObject);
var
  p: TRemoteProfile;
  code, url, dev, err: string;
  iv, tries: Integer;
  pend: Boolean;
begin
  if not Collect(p) or not CheckOpen then
    Exit;
  SaveClick(nil);
  LoadRemoteProfile(p.Name, p);
  Screen.Cursor := crHourGlass;
  try
    if not M365DeviceStart(p, code, url, dev, iv, err) then
    begin
      Msg(err, ClrDanger);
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
      Msg(_('Đã huỷ đăng nhập.'), ClrMuted);
      Exit;
    end;
    for tries := 1 to 3 do
    begin
      Screen.Cursor := crHourGlass;
      try
        if M365DevicePoll(p, dev, pend, err) then
        begin
          p.Account := '';
          SaveRemoteProfile(p);
          Fill(p.Name);
          Msg(_('Đã đăng nhập Microsoft 365.'), ClrOk);
          Exit;
        end;
      finally
        Screen.Cursor := crDefault;
      end;
      if not pend then
      begin
        Msg(err, ClrDanger);
        Exit;
      end;
      Sleep(Max(iv, 2) * 1000);
      Application.ProcessMessages;
    end;
  end;
end;

procedure TRemoteForm.ScanClick(Sender: TObject);
var
  p: TRemoteProfile;
begin
  if not Collect(p) or not CheckOpen then
    Exit;
  SaveClick(nil);
  FUri := ProfileUri(p);
  ModalResult := mrOK;
end;

procedure TRemoteForm.CloseClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function ShowRemoteSources(AOwner: TComponent; const ASelect: string; out AUri: string): Boolean;
var
  f: TRemoteForm;
begin
  AUri := '';
  f := TRemoteForm.CreateDlg(AOwner, ASelect);
  try
    Result := f.ShowModal = mrOK;
    if Result then
      AUri := f.FUri;
  finally
    f.Free;
  end;
end;

end.
