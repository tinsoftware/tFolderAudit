{ tFolderAudit – hộp thoại "Có bản mới": ghi chú phát hành, Cập nhật ngay / Bỏ qua bản này / Để sau,
  tuỳ chọn tự kiểm tra mỗi ngày. Bản Windows portable tự tải & thay file (tfa_update);
  macOS / Linux / máy chủ chỉ mở trang tải. }
unit tfa_updateform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Dialogs, LCLIntf,
  tfa_update, tfa_profiles;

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

{ hiện hộp thoại khi có bản mới hơn AppVersion. True = đã cài xong, app cần đóng để chạy bản mới }
function ShowUpdateDialog(AOwner: TComponent; const Info: TUpdInfo; Settings: TAppSettings): Boolean;
{ bấm "Kiểm tra bản mới" (Giới thiệu): kiểm tra ngay, báo kết quả }
procedure CheckForUpdatesNow(AOwner: TComponent; Settings: TAppSettings);
{ tự kiểm tra (tối đa 1 lần / ngày) đã đến lúc chưa }
function AutoCheckDue(Settings: TAppSettings): Boolean;
procedure MarkChecked(Settings: TAppSettings);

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
  Info := FetchLatest;
end;

type
  TInstallThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Info: TUpdInfo;
    Res: string;
  end;

procedure TInstallThread.Execute;
begin
  Res := DownloadAndInstall(Info);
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
  LblState.AutoSize := False;
  LblState.Font.Color := ClrMuted;
  {$IFDEF WINDOWS}
  LblState.Caption := _('Tải gói từ GitHub, kiểm tra mã SHA-256 rồi thay file cạnh tFolderAudit.exe. ') +
    _('Cài đặt & hồ sơ giữ nguyên.');
  {$ELSE}
  LblState.Caption := _('Bản này không tự cài được – mở trang tải để lấy gói mới (máy chủ / NAS: cập nhật gói hoặc image).');
  {$ENDIF}
  LblState.SetBounds(S(24), y, w - S(48), S(36));
  Inc(y, S(42));

  ChkAuto := TCheckBox.Create(Self);
  ChkAuto.Parent := Self;
  ChkAuto.Caption := _('Tự kiểm tra bản mới mỗi ngày (chỉ hỏi GitHub số phiên bản, không gửi dữ liệu)');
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
  {$IFDEF WINDOWS}
  if (FInfo.ZipUrl <> '') and (FInfo.ShaUrl <> '') then
    BtnNow.Caption := _('Cập nhật ngay')
  else
  {$ENDIF}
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
  {$IFDEF WINDOWS}
  if (FInfo.ZipUrl <> '') and (FInfo.ShaUrl <> '') then
  begin
    BtnNow.Enabled := False;
    BtnSkip.Enabled := False;
    BtnLater.Enabled := False;
    LblState.Font.Color := ClrPrimary;
    LblState.Caption := _('Đang tải và kiểm tra gói cập nhật…');
    Screen.Cursor := crHourGlass;
    t := TInstallThread.Create(True);
    try
      t.Info := FInfo;
      t.Start;
      while not t.Finished do
      begin
        Application.ProcessMessages;
        Sleep(30);
      end;
      Screen.Cursor := crDefault;
      if t.Res = '' then
      begin
        Installed := True;
        MessageDlg(AppName, Format(_('Đã cập nhật lên %s. tFolderAudit sẽ khởi động lại.'), [FInfo.Version]),
          mtInformation, [mbOK], 0);
        ModalResult := mrOk;
      end
      else
      begin
        LblState.Font.Color := ClrDanger;
        LblState.Caption := _('Không cập nhật được: ') + t.Res;
        BtnNow.Caption := _('Mở trang tải');
        BtnNow.FitWidth;
        FInfo.ZipUrl := '';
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
  {$ENDIF}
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
begin
  Result := Settings.VBool('upd.auto', True) and
    (Settings.VStr('upd.last', '') <> FormatDateTime('yyyy-mm-dd', Date));
end;

procedure MarkChecked(Settings: TAppSettings);
begin
  Settings.SetV('upd.last', FormatDateTime('yyyy-mm-dd', Date));
  Settings.Save;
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
    if t.Info.Ok and (CompareVersions(t.Info.Version, AppVersion) > 0) then
    begin
      if ShowUpdateDialog(AOwner, t.Info, Settings) then
      begin
        RestartApp;
        Application.Terminate;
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
