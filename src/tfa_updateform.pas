{ tFolderAudit – hộp thoại "Có bản mới": ghi chú phát hành, Cập nhật ngay / Bỏ qua bản này / Để sau,
  tuỳ chọn tự kiểm tra (≥ 6 giờ / lần). Bản Windows portable tự tải & thay file (tfa_update);
  macOS / Linux / máy chủ chỉ mở trang tải. }
unit tfa_updateform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Dialogs, LCLIntf,
  tfa_update, tfa_profiles;

type
  TQuitRestartProc = procedure of object;

var
  { cửa sổ chính gán: đóng hẳn rồi mới chạy bản mới (tránh bản mới chuyển tham số sang cửa sổ cũ đang đóng rồi tự thoát) }
  UpdQuitAndRestart: TQuitRestartProc = nil;

type
  { kiểm tra bản mới ở luồng nền }
  TUpdCheckThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Info: TUpdInfo;
    Manual: Boolean;
    constructor Create(AManual: Boolean);
  end;

  { tải & cài ở luồng nền (Res = '' khi xong) }
  TInstallThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Info: TUpdInfo;
    Res: string;
    constructor Create(const AInfo: TUpdInfo);
  end;

{ hộp đếm ngược "Đã tải bản mới – khởi động lại sau N giây". True = khởi động lại (bấm ngay hoặc hết giờ) }
function ShowRestartCountdown(AOwner: TComponent; const Version: string; Seconds: Integer): Boolean;
{ hiện hộp thoại khi có bản mới hơn AppVersion. True = đã cài xong, app cần đóng để chạy bản mới }
function ShowUpdateDialog(AOwner: TComponent; const Info: TUpdInfo; Settings: TAppSettings): Boolean;
{ bấm "Kiểm tra bản mới" (Giới thiệu): kiểm tra ngay, báo kết quả }
procedure CheckForUpdatesNow(AOwner: TComponent; Settings: TAppSettings);
{ tự kiểm tra (khi mở app, cách lần trước ≥ 6 giờ) đã đến lúc chưa }
function AutoCheckDue(Settings: TAppSettings): Boolean;
procedure MarkChecked(Settings: TAppSettings);

type
  { tình trạng cập nhật cho nút phiên bản trên thanh đầu (tGKIT mục 5) }
  TUpdState = (usUnknown, usLatest, usNew, usOld);
{ nhớ bản mới nhất vừa hỏi được (upd.latest, upd.pub) – tô màu nút phiên bản ngay khi mở app, chưa cần mạng }
procedure RememberLatest(Settings: TAppSettings; const Info: TUpdInfo);
{ usLatest xanh · usNew cam (có bản mới) · usOld đỏ (bản mới đã ra ≥ 30 ngày hoặc cách ≥ 2 bản) · usUnknown chưa kiểm tra }
function UpdState(Settings: TAppSettings): TUpdState;
{ bản mới nhất đã biết ('' = chưa biết) }
function UpdLatestKnown(Settings: TAppSettings): string;
{ lý do "đã cũ": "bản 1.0.25 đã ra 45 ngày" / "cách 3 bản" }
function UpdOldReason(Settings: TAppSettings): string;

implementation

uses
  tfa_brand, tfa_ui, tfa_i18n;

constructor TUpdCheckThread.Create(AManual: Boolean);
begin
  Manual := AManual;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TUpdCheckThread.Execute;
begin
  try
    Info := FetchLatest;
  except
    Info := Default(TUpdInfo);   // lỗi bất ngờ = chưa kiểm tra được (Ok = False)
  end;
end;

constructor TInstallThread.Create(const AInfo: TUpdInfo);
begin
  Info := AInfo;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TInstallThread.Execute;
begin
  // Res = '' nghĩa là cài xong → ngoại lệ không bắt trước đây bị hiểu là "đã cập nhật" rồi khởi động lại bản cũ
  try
    Res := DownloadAndInstall(Info);
  except
    on E: Exception do
      Res := E.ClassName + ': ' + E.Message;
  end;
end;

type
  TUpdForm = class(TForm)
  private
    FInfo: TUpdInfo;
    FSettings: TAppSettings;
    LblState: TLabel;
    ChkAuto: TCheckBox;
    BtnNow, BtnSkip, BtnLater: TTfaButton;
    procedure NowClick(Sender: TObject);
    procedure SkipClick(Sender: TObject);
    procedure LaterClick(Sender: TObject);
    procedure SaveAuto;
  public
    Installed: Boolean;
    constructor CreateDlg(AOwner: TComponent; const AInfo: TUpdInfo; ASettings: TAppSettings);
  end;

{ bỏ ký hiệu markdown thường gặp để đọc dễ trong ô văn bản }
function PlainNotes(const S: string): string;
var
  sl: TStringList;
  i: Integer;
  t: string;
begin
  sl := TStringList.Create;
  try
    sl.Text := StringReplace(S, #13, '', [rfReplaceAll]);
    for i := 0 to sl.Count - 1 do
    begin
      t := sl[i];
      while (t <> '') and (t[1] = '#') do
        Delete(t, 1, 1);
      if (Copy(t, 1, 2) = '- ') or (Copy(t, 1, 2) = '* ') then
        t := '• ' + Copy(t, 3, MaxInt);
      t := StringReplace(t, '**', '', [rfReplaceAll]);
      t := StringReplace(t, '`', '', [rfReplaceAll]);
      sl[i] := TrimLeft(t);
    end;
    Result := Trim(sl.Text);
  finally
    sl.Free;
  end;
end;

constructor TUpdForm.CreateDlg(AOwner: TComponent; const AInfo: TUpdInfo; ASettings: TAppSettings);
var
  hd: TTfaHeader;
  w, y: Integer;
  lb: TLabel;
  memo: TMemo;
begin
  inherited CreateNew(AOwner, 1);
  FInfo := AInfo;
  FSettings := ASettings;
  Caption := _('Cập nhật ') + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := S(560);
  ClientWidth := w;
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.Height := S(60);
  y := S(74);

  lb := TLabel.Create(Self);
  lb.Parent := Self;
  lb.Font.Name := UIFontHead;
  lb.Font.Style := [fsBold];
  lb.Font.Size := FS(12);
  lb.Font.Color := ClrInk;
  lb.Caption := Format(_('Có bản mới: %s %s'), [AppName, FInfo.Version]);
  lb.SetBounds(S(24), y, w - S(48), S(26));
  Inc(y, S(30));

  lb := TLabel.Create(Self);
  lb.Parent := Self;
  lb.Font.Color := ClrMuted;
  lb.Caption := Format(_('Đang dùng %s. Thay đổi trong bản mới:'), [AppVersion]);
  lb.SetBounds(S(24), y, w - S(48), S(20));
  Inc(y, S(24));

  memo := TMemo.Create(Self);
  memo.Parent := Self;
  memo.ReadOnly := True;
  memo.ScrollBars := ssAutoVertical;
  memo.WordWrap := True;
  memo.Text := PlainNotes(FInfo.Notes);
  if memo.Text = '' then
    memo.Text := _('(Bản phát hành không có ghi chú.)');
  memo.SetBounds(S(24), y, w - S(48), S(170));
  Inc(y, S(180));

  LblState := TLabel.Create(Self);
  LblState.Parent := Self;
  LblState.WordWrap := True;
  LblState.ShowAccelChar := False;   // chữ "&" (Cài đặt & hồ sơ) không phải phím tắt
  LblState.AutoSize := False;
  LblState.Font.Color := ClrMuted;
  LblState.Caption := UpdHowText(FInfo);
  LblState.SetBounds(S(24), y, w - S(48), S(36));
  Inc(y, S(42));

  ChkAuto := TCheckBox.Create(Self);
  ChkAuto.Parent := Self;
  ChkAuto.Caption := _('Tự cập nhật: hỏi GitHub bản mới khi mở app, tự tải và khởi động lại (không gửi dữ liệu)');
  ChkAuto.Checked := FSettings.VBool('upd.auto', True);
  ChkAuto.SetBounds(S(24), y, w - S(48), S(24));
  Inc(y, S(36));

  BtnLater := TTfaButton.Create(Self);
  BtnLater.Parent := Self;
  BtnLater.Caption := _('Để sau');
  BtnLater.FitWidth;
  BtnLater.SetBounds(w - S(24) - BtnLater.Width, y, BtnLater.Width, S(36));
  BtnLater.OnClick := @LaterClick;

  BtnSkip := TTfaButton.Create(Self);
  BtnSkip.Parent := Self;
  BtnSkip.Caption := _('Bỏ qua bản này');
  BtnSkip.FitWidth;
  BtnSkip.SetBounds(BtnLater.Left - S(8) - BtnSkip.Width, y, BtnSkip.Width, S(36));
  BtnSkip.OnClick := @SkipClick;

  BtnNow := TTfaButton.Create(Self);
  BtnNow.Parent := Self;
  BtnNow.Kind := bkPrimary;
  BtnNow.Upper := True;
  if UpdCanInstall(FInfo) then
    BtnNow.Caption := _('Cập nhật ngay')
  else
    BtnNow.Caption := _('Mở trang tải');
  BtnNow.FitWidth;
  BtnNow.SetBounds(BtnSkip.Left - S(8) - BtnNow.Width, y, BtnNow.Width, S(36));
  BtnNow.OnClick := @NowClick;
  ClientHeight := y + S(52);
end;

procedure TUpdForm.SaveAuto;
begin
  FSettings.SetVBool('upd.auto', ChkAuto.Checked);
  FSettings.Save;
end;

procedure TUpdForm.NowClick(Sender: TObject);
var
  t: TInstallThread;
begin
  SaveAuto;
  if UpdCanInstall(FInfo) then
  begin
    BtnNow.Enabled := False;
    BtnSkip.Enabled := False;
    BtnLater.Enabled := False;
    LblState.Font.Color := ClrPrimary;
    LblState.Caption := _('Đang tải và kiểm tra gói cập nhật…');
    Screen.Cursor := crHourGlass;
    t := TInstallThread.Create(FInfo);
    try
      while not t.Finished do
      begin
        Application.ProcessMessages;
        Sleep(30);
      end;
      Screen.Cursor := crDefault;
      if t.Res = '' then
      begin
        Installed := True;   // tải xong → khởi động lại ngay
        ModalResult := mrOk;
      end
      else
      begin
        LblState.Font.Color := ClrDanger;
        LblState.Caption := _('Không cập nhật được: ') + t.Res;
        BtnNow.Caption := _('Mở trang tải');
        BtnNow.FitWidth;
        FInfo.ZipUrl := '';
        FInfo.TarUrl := '';
        FInfo.DebUrl := '';
        BtnNow.Enabled := True;
        BtnSkip.Enabled := True;
        BtnLater.Enabled := True;
      end;
    finally
      Screen.Cursor := crDefault;
      t.Free;
    end;
    Exit;
  end;
  OpenURL(FInfo.PageUrl);
  ModalResult := mrCancel;
end;

procedure TUpdForm.SkipClick(Sender: TObject);
begin
  SaveAuto;
  FSettings.SetV('upd.skip', FInfo.Version);
  FSettings.Save;
  ModalResult := mrCancel;
end;

procedure TUpdForm.LaterClick(Sender: TObject);
begin
  SaveAuto;
  ModalResult := mrCancel;
end;

type
  TRestartForm = class(TForm)
  private
    FLeft: Integer;
    FVer: string;
    Lbl: TLabel;
    Tmr: TTimer;
    procedure Tick(Sender: TObject);
    procedure NowClick(Sender: TObject);
    procedure LaterClick(Sender: TObject);
    procedure UpdateText;
  public
    constructor CreateDlg(AOwner: TComponent; const AVer: string; ASeconds: Integer);
  end;

constructor TRestartForm.CreateDlg(AOwner: TComponent; const AVer: string; ASeconds: Integer);
var
  w: Integer;
  b1, b2: TTfaButton;
begin
  inherited CreateNew(AOwner, 1);
  FLeft := ASeconds;
  FVer := AVer;
  Caption := AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := S(440);
  ClientWidth := w;
  Lbl := TLabel.Create(Self);
  Lbl.Parent := Self;
  Lbl.AutoSize := False;
  Lbl.WordWrap := True;
  Lbl.Font.Color := ClrInk;
  Lbl.SetBounds(S(20), S(18), w - S(40), S(48));
  b2 := TTfaButton.Create(Self);
  b2.Parent := Self;
  b2.Caption := _('Để sau');
  b2.FitWidth;
  b2.SetBounds(w - S(20) - b2.Width, S(76), b2.Width, S(34));
  b2.OnClick := @LaterClick;
  b1 := TTfaButton.Create(Self);
  b1.Parent := Self;
  b1.Kind := bkPrimary;
  b1.Caption := _('Khởi động lại ngay');
  b1.FitWidth;
  b1.SetBounds(b2.Left - S(8) - b1.Width, S(76), b1.Width, S(34));
  b1.OnClick := @NowClick;
  ClientHeight := S(126);
  Tmr := TTimer.Create(Self);
  Tmr.Interval := 1000;
  Tmr.OnTimer := @Tick;
  UpdateText;
end;

procedure TRestartForm.UpdateText;
begin
  Lbl.Caption := Format(_('Đã tải và cài bản %s. tFolderAudit tự khởi động lại sau %d giây…'), [FVer, FLeft]);
end;

procedure TRestartForm.Tick(Sender: TObject);
begin
  Dec(FLeft);
  if FLeft <= 0 then
  begin
    Tmr.Enabled := False;
    ModalResult := mrOk;
  end
  else
    UpdateText;
end;

procedure TRestartForm.NowClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TRestartForm.LaterClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function ShowRestartCountdown(AOwner: TComponent; const Version: string; Seconds: Integer): Boolean;
var
  f: TRestartForm;
begin
  f := TRestartForm.CreateDlg(AOwner, Version, Seconds);
  try
    Result := f.ShowModal = mrOk;
  finally
    f.Free;
  end;
end;

function ShowUpdateDialog(AOwner: TComponent; const Info: TUpdInfo; Settings: TAppSettings): Boolean;
var
  f: TUpdForm;
begin
  f := TUpdForm.CreateDlg(AOwner, Info, Settings);
  try
    f.ShowModal;
    Result := f.Installed;
  finally
    f.Free;
  end;
end;

function AutoCheckDue(Settings: TAppSettings): Boolean;
var
  v: string;
  t: TDateTime;
  fs: TFormatSettings;
begin
  if not Settings.VBool('upd.auto', True) then
    Exit(False);
  // mỗi lần mở app, cách lần hỏi trước ≥ 6 giờ (bản cũ lưu 'yyyy-mm-dd' → tính từ 0 giờ ngày đó)
  v := Settings.VStr('upd.last', '');
  fs := DefaultFormatSettings;
  fs.DateSeparator := '-';
  fs.ShortDateFormat := 'yyyy-mm-dd';
  fs.TimeSeparator := ':';
  fs.ShortTimeFormat := 'hh:nn';
  if (v = '') or not TryStrToDateTime(v, t, fs) then
    Exit(True);
  Result := (Now - t >= 6 / 24) or (t > Now);
end;

procedure MarkChecked(Settings: TAppSettings);
begin
  Settings.SetV('upd.last', FormatDateTime('yyyy-mm-dd hh:nn', Now));
  Settings.Save;
end;

procedure RememberLatest(Settings: TAppSettings; const Info: TUpdInfo);
begin
  if Info.Ok then
  begin
    Settings.SetV('upd.latest', Info.Version);
    Settings.SetV('upd.pub', Info.Published);
  end
  else if Info.NoRelease then
  begin
    Settings.SetV('upd.latest', AppVersion);
    Settings.SetV('upd.pub', '');
  end
  else
    Exit;
  Settings.Save;
end;

function UpdLatestKnown(Settings: TAppSettings): string;
begin
  Result := Settings.VStr('upd.latest', '');
end;

{ số bản cách nhau: cùng số chính & phụ thì hiệu số bản sửa, khác thì tính 1 bản }
function VerGap(const ANew, ACur: string): Integer;
var
  a, b: TStringArray;
  na, nb: string;
begin
  na := ANew;
  nb := ACur;
  if (na <> '') and (na[1] in ['v', 'V']) then Delete(na, 1, 1);
  if (nb <> '') and (nb[1] in ['v', 'V']) then Delete(nb, 1, 1);
  a := na.Split(['.']);
  b := nb.Split(['.']);
  if (Length(a) >= 3) and (Length(b) >= 3) and (a[0] = b[0]) and (a[1] = b[1]) then
    Result := StrToIntDef(a[2], 0) - StrToIntDef(b[2], 0)
  else
    Result := 1;
end;

function PubDays(Settings: TAppSettings): Integer;
var
  d: TDateTime;
  v: string;
begin
  Result := -1;
  v := Settings.VStr('upd.pub', '');
  if Length(v) = 10 then
    try
      d := EncodeDate(StrToInt(Copy(v, 1, 4)), StrToInt(Copy(v, 6, 2)), StrToInt(Copy(v, 9, 2)));
      Result := Trunc(Date - d);
    except
      Result := -1;
    end;
end;

function UpdState(Settings: TAppSettings): TUpdState;
var
  lv: string;
begin
  lv := UpdLatestKnown(Settings);
  if lv = '' then
    Exit(usUnknown);
  if CompareVersions(lv, AppVersion) <= 0 then
    Exit(usLatest);
  if (PubDays(Settings) >= 30) or (VerGap(lv, AppVersion) >= 2) then
    Result := usOld
  else
    Result := usNew;
end;

function UpdOldReason(Settings: TAppSettings): string;
var
  d, g: Integer;
  lv: string;
begin
  lv := UpdLatestKnown(Settings);
  d := PubDays(Settings);
  g := VerGap(lv, AppVersion);
  if d >= 30 then
    Result := Format(_('Bản %s đã ra %d ngày mà máy này chưa cập nhật.'), [lv, d])
  else if g >= 2 then
    Result := Format(_('Bản đang dùng (%s) cách bản mới nhất (%s) %d bản.'), [AppVersion, lv, g])
  else
    Result := '';
end;

procedure CheckForUpdatesNow(AOwner: TComponent; Settings: TAppSettings);
var
  t: TUpdCheckThread;
begin
  Screen.Cursor := crHourGlass;
  t := TUpdCheckThread.Create(True);
  try
    while not t.Finished do
    begin
      Application.ProcessMessages;
      Sleep(30);
    end;
    Screen.Cursor := crDefault;
    MarkChecked(Settings);
    RememberLatest(Settings, t.Info);
    if t.Info.Ok and (CompareVersions(t.Info.Version, AppVersion) > 0) then
    begin
      if ShowUpdateDialog(AOwner, t.Info, Settings) then
      begin
        if Assigned(UpdQuitAndRestart) then
          UpdQuitAndRestart
        else
        begin
          RestartApp;
          Application.Terminate;
        end;
      end;
    end
    else if t.Info.Ok or t.Info.NoRelease then
      MessageDlg(AppName, Format(_('Bạn đang dùng bản mới nhất (%s).'), [AppVersion]), mtInformation, [mbOK], 0)
    else
      MessageDlg(AppName, _('Không kiểm tra được bản mới: ') + t.Info.Error, mtWarning, [mbOK], 0);
  finally
    Screen.Cursor := crDefault;
    t.Free;
  end;
end;

end.
