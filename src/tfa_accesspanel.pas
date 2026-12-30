{ tFolderAudit – thẻ Phân quyền › Kiểm tra truy cập (TAccessPanel) và Phân quyền › Quyền tạm thời (TTempPanel).
  Kiểm tra truy cập: tài khoản + thư mục → mức truy cập thực tế (chia sẻ ∩ NTFS), cấp nào chặn, mục quyền nào gây ra, kế thừa từ đâu,
  lời khuyên; sửa nhanh: cấp quyền Đọc / Sửa (ghi nhật ký) hoặc cấp tạm thời. Lõi: tfa_access, tfa_permfix.PermGrant.
  Quyền tạm thời: cấp quyền kèm ngày hết hạn, tự thu hồi (lịch mỗi giờ), thu hồi ngay, gia hạn. Lõi: tfa_tempaccess. PRO pfTempAccess. }
unit tfa_accesspanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms,
  tfa_profiles, tfa_ui, tfa_access, tfa_permfix, tfa_tempaccess, tfa_accountpick;

type
  TAccessThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Account, Path: string;
    R: TAccessResult;
  end;

  TTempPanel = class;

  TAccessPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FR: TAccessResult;
    FThread, FOld: TAccessThread;
    FTemp: TTempPanel;
    FOnTemp: TNotifyEvent;
    EdUser: TComboBox;
    EdPath: TEdit;
    FPick: TAccountPicker;
    BtnBrowse, BtnCheck, BtnRead, BtnModify, BtnTemp: TTfaButton;
    LblVerdict, LblLayers, LblAdvice, LblGroups: TLabel;
    Lv: TListView;
    PnlBtns: TPanel;
    procedure BuildUI;
    procedure CheckClick(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure GrantClick(Sender: TObject);
    procedure TempClick(Sender: TObject);
    procedure KeyDownEd(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ShowResult;
    function PathText: string;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    procedure SetTarget(const Account, Path: string; Run: Boolean);
    property TempPanel: TTempPanel read FTemp write FTemp;
    property OnTemp: TNotifyEvent read FOnTemp write FOnTemp;
  end;

  TTempPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FList: TTempGrantArray;
    FRows: array of Integer;
    EdPath, EdReason: TEdit;
    EdUser: TComboBox;
    FPick: TAccountPicker;
    CbLevel, CbDays: TComboBox;
    BtnBrowse, BtnGrant, BtnRevoke, BtnExtend: TTfaButton;
    ChkAll: TCheckBox;
    LblInfo: TLabel;
    Lv: TListView;
    procedure BuildUI;
    procedure BrowseClick(Sender: TObject);
    procedure GrantClick(Sender: TObject);
    procedure RevokeClick(Sender: TObject);
    procedure ExtendClick(Sender: TObject);
    procedure AllClick(Sender: TObject);
    procedure Reload;
    function SelId: string;
    function PathText: string;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    procedure Activated;
    procedure Prefill(const Path, Account: string);
  end;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_brand, tfa_pro, tfa_proform, tfa_perm, tfa_acl, tfa_services;

type
  { giữ lần kiểm tra truy cập đang chạy + kết quả đang xem khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TAccessPark = class(TSvcThreadPark)
    R: TAccessResult;
  end;

const
  PARK_ACCESSPANEL = 'accesspanel';  {noi18n}


procedure TAccessThread.Execute;
begin
  try
    R := AccessCheck(Account, Path);
  except
    on E: Exception do
    begin
      R := Default(TAccessResult);
      R.Err := E.Message;
    end;
  end;
end;

function MkBtn(AParent: TWinControl; AKind: TBtnKind; const Cap, AIcon: string; AClick: TNotifyEvent): TTfaButton;
begin
  Result := TTfaButton.Create(AParent);
  Result.Parent := AParent;
  Result.Kind := AKind;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.OnClick := AClick;
  Result.ShowHint := True;
  if Cap <> '' then
    Result.FitWidth;
end;

function MkLbl(AParent: TWinControl; const Cap: string; X, Y, W: Integer): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, W, S(20));
end;

function MkEd(AParent: TWinControl; X, Y, W: Integer; const Hint: string): TEdit;
begin
  Result := TEdit.Create(AParent);
  Result.Parent := AParent;
  Result.TextHint := Hint;
  Result.SetBounds(X, Y, W, S(28));
end;

procedure AddCol(LV: TListView; const Cap: string; W: Integer);
begin
  with LV.Columns.Add do
  begin
    Caption := Cap;
    Width := W;
  end;
end;

function MkLv(AParent: TWinControl): TListView;
begin
  Result := TListView.Create(AParent);
  Result.Parent := AParent;
  Result.ViewStyle := vsReport;
  Result.ReadOnly := True;
  Result.RowSelect := True;
  Result.BorderStyle := bsNone;
end;

function PickDir(const Cur, Title: string): string;
var
  d: TSelectDirectoryDialog;
begin
  Result := '';
  d := TSelectDirectoryDialog.Create(nil);
  try
    d.Title := Title;
    if DirectoryExists(Cur) then
      d.InitialDir := Cur;
    if d.Execute then
      Result := d.FileName;
  finally
    d.Free;
  end;
end;

{ ================= Kiểm tra truy cập ================= }

constructor TAccessPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  BuildUI;
  ShowResult;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận việc đang chạy / kết quả đang xem }
procedure TAccessPanel.TakeParked;
var
  pk: TAccessPark;
  done: Boolean;
begin
  pk := TAccessPark(SvcTake(PARK_ACCESSPANEL));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    FThread := TAccessThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  ShowResult;
  if FThread <> nil then
  begin
    BtnCheck.Enabled := False;
    LblVerdict.Caption := _('Đang kiểm tra (đọc nhóm của tài khoản, quyền chia sẻ, quyền NTFS)…');
    Screen.Cursor := crAppStart;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TAccessPanel.Destroy;
var
  pk: TAccessPark;
begin
  if SvcRebuilding then
  begin
    pk := TAccessPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.R := FR;
    SvcPark(PARK_ACCESSPANEL, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TAccessPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TAccessPanel.BuildUI;
var
  pTop: TPanel;
  y: Integer;
begin
  pTop := TPanel.Create(Self);
  pTop.Parent := Self;
  pTop.Align := alTop;
  pTop.Height := S(210);
  pTop.BevelOuter := bvNone;
  pTop.Color := clWhite;
  MkLbl(pTop, _('Tài khoản'), S(14), S(17), S(140));
  EdUser := MakeAccountCombo(pTop, pTop, S(160), S(12), S(360), _('VD CONGTY\lan.nguyen · lan.nguyen · tên nhóm'));
  EdUser.OnKeyDown := @KeyDownEd;
  MkLbl(pTop, _('Thư mục'), S(14), S(53), S(140));
  EdPath := MkEd(pTop, S(160), S(48), S(560), _('VD \\fs01\Data\Ke toan hoặc D:\Data\Ke toan'));
  EdPath.OnKeyDown := @KeyDownEd;
  BtnBrowse := MkBtn(pTop, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.SetBounds(S(726), S(47), S(34), S(30));
  BtnCheck := MkBtn(pTop, bkPrimary, _('Vì sao bị từ chối?'), 'user-search', @CheckClick);
  BtnCheck.Hint := _('Tính quyền hiệu lực của tài khoản ở thư mục: quyền chia sẻ + NTFS + nhóm (cả nhóm lồng nhau) + Từ chối + kế thừa');
  BtnCheck.SetBounds(S(530), S(11), BtnCheck.Width, S(30));
  y := S(90);
  LblVerdict := MkLbl(pTop, '', S(14), y, S(900));
  LblVerdict.Font.Name := UIFontHead;
  LblVerdict.Font.Style := [fsBold];
  LblVerdict.Font.Size := FS(12);
  LblVerdict.Height := S(26);
  LblVerdict.Anchors := [akLeft, akTop, akRight];
  LblVerdict.Width := pTop.ClientWidth - S(28);
  LblLayers := MkLbl(pTop, '', S(14), y + S(30), S(900));
  LblLayers.Anchors := [akLeft, akTop, akRight];
  LblAdvice := MkLbl(pTop, '', S(14), y + S(54), S(900));
  LblAdvice.WordWrap := True;
  LblAdvice.AutoSize := False;
  LblAdvice.Height := S(64);
  LblAdvice.Anchors := [akLeft, akTop, akRight];
  LblAdvice.Width := pTop.ClientWidth - S(28);

  PnlBtns := TPanel.Create(Self);
  PnlBtns.Parent := Self;
  PnlBtns.Align := alBottom;
  PnlBtns.Height := S(80);
  PnlBtns.BevelOuter := bvNone;
  PnlBtns.Color := clWhite;
  LblGroups := MkLbl(PnlBtns, '', S(14), S(6), S(900));
  LblGroups.WordWrap := True;
  LblGroups.AutoSize := False;
  LblGroups.Height := S(32);
  LblGroups.Font.Color := ClrMuted;
  LblGroups.Anchors := [akLeft, akTop, akRight];
  BtnRead := MkBtn(PnlBtns, bkLight, _('Cấp quyền Đọc…'), 'eye', @GrantClick);
  BtnRead.Tag := 0;
  BtnRead.SetBounds(S(14), S(42), BtnRead.Width, S(30));
  BtnModify := MkBtn(PnlBtns, bkLight, _('Cấp quyền Sửa…'), 'pencil', @GrantClick);
  BtnModify.Tag := 1;
  BtnModify.SetBounds(BtnRead.Left + BtnRead.Width + S(8), S(42), BtnModify.Width, S(30));
  BtnTemp := MkBtn(PnlBtns, bkLight, _('Cấp tạm thời…') + ProSuffix, 'timer', @TempClick);
  BtnTemp.Hint := _('Cấp quyền có ngày hết hạn – tự thu hồi đúng hạn');
  BtnTemp.SetBounds(BtnModify.Left + BtnModify.Width + S(8), S(42), BtnTemp.Width, S(30));

  Lv := MkLv(Self);
  Lv.Align := alClient;
  AddCol(Lv, _('Lớp'), S(90));
  AddCol(Lv, _('Loại'), S(100));
  AddCol(Lv, _('Quyền'), S(220));
  AddCol(Lv, _('Tài khoản / nhóm'), S(280));
  AddCol(Lv, _('Kế thừa từ'), S(380));
  EdUser.Text := FSettings.VStr('access.user', '');
  FPick := TAccountPicker.CreatePicker(Self, EdUser, FSettings, @PathText);
end;

function TAccessPanel.PathText: string;
begin
  Result := Trim(EdPath.Text);
end;

procedure TAccessPanel.Activated;
begin
  if (EdUser.Text = '') and EdUser.CanFocus then
  try
    EdUser.SetFocus;
  except
  end;
end;

procedure TAccessPanel.SetTarget(const Account, Path: string; Run: Boolean);
begin
  if Account <> '' then
    EdUser.Text := Account;
  if Path <> '' then
    EdPath.Text := Path;
  if Run and (EdUser.Text <> '') and (EdPath.Text <> '') then
    CheckClick(nil);
end;

procedure TAccessPanel.KeyDownEd(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = 13 then
  begin
    Key := 0;
    CheckClick(nil);
  end;
end;

procedure TAccessPanel.BrowseClick(Sender: TObject);
var
  p: string;
begin
  p := PickDir(EdPath.Text, _('Chọn thư mục cần kiểm tra'));
  if p <> '' then
    EdPath.Text := p;
end;

procedure TAccessPanel.CheckClick(Sender: TObject);
begin
  if FThread <> nil then
    Exit;
  if (FPick.Account = '') or (Trim(EdPath.Text) = '') then
  begin
    MessageDlg(AppName, _('Nhập tài khoản và thư mục cần kiểm tra.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  EdUser.Text := FPick.Account;
  FSettings.SetV('access.user', FPick.Account);
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TAccessThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Account := FPick.Account;
  FThread.Path := Trim(EdPath.Text);
  FThread.OnTerminate := @ThreadDone;
  BtnCheck.Enabled := False;
  LblVerdict.Font.Color := ClrText;
  LblVerdict.Caption := _('Đang kiểm tra (đọc nhóm của tài khoản, quyền chia sẻ, quyền NTFS)…');
  LblLayers.Caption := '';
  LblAdvice.Caption := '';
  Screen.Cursor := crAppStart;
  FThread.Start;
end;

procedure TAccessPanel.ThreadDone(Sender: TObject);
begin
  FR := FThread.R;
  FOld := FThread;
  FThread := nil;
  Screen.Cursor := crDefault;
  if FR.Ok then
    FPick.Remember(FR.Account);
  BtnCheck.Enabled := True;
  ShowResult;
end;

procedure TAccessPanel.ShowResult;
var
  c: TAccessCause;
  it: TListItem;
  s, g: string;
begin
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    for c in FR.Causes do
    begin
      it := Lv.Items.Add;
      it.Caption := IfThen(c.Layer = 'share', _('Chia sẻ'), {$IFDEF WINDOWS}'NTFS'{$ELSE}'ACL'{$ENDIF});
      it.SubItems.Add(IfThen(c.Allow, _('Cho phép'), _('TỪ CHỐI')));
      it.SubItems.Add(MaskName(c.Mask));
      it.SubItems.Add(c.Account);
      it.SubItems.Add(IfThen(c.IsInherited, IfThen(c.FromPath <> '', c.FromPath, _('(thư mục cha)')), _('(ghi trực tiếp ở đây)')));
    end;
  finally
    Lv.Items.EndUpdate;
  end;
  BtnRead.Enabled := FR.Ok;
  BtnModify.Enabled := FR.Ok;
  BtnTemp.Enabled := FR.Ok;
  if not FR.Ok then
  begin
    LblVerdict.Font.Color := IfThen(FR.Err <> '', ClrDanger, ClrMuted);
    LblVerdict.Caption := IfThen(FR.Err <> '', FR.Err, _('Nhập tài khoản (người hoặc nhóm) và thư mục, rồi bấm "Vì sao bị từ chối?".'));
    LblLayers.Caption := '';
    LblAdvice.Caption := _('tFolderAudit tính quyền THỰC TẾ: quyền chia sẻ (khi vào qua \\máy\chia sẻ) và quyền NTFS, lấy phần chung; gồm mọi nhóm của người đó (kể cả nhóm lồng nhau), quyền Từ chối (Deny), kế thừa từ thư mục cha – rồi chỉ ra đúng chỗ đang chặn.');
    LblGroups.Caption := '';
    Exit;
  end;
  case FR.Level of
    lvNone: LblVerdict.Font.Color := ClrDanger;
    lvList, lvRead: LblVerdict.Font.Color := ClrWarn;
  else
    LblVerdict.Font.Color := ClrOk;
  end;
  LblVerdict.Caption := FR.Verdict;
  if FR.HasShare then
    LblLayers.Caption := Format(_('Quyền chia sẻ: %s   ·   Quyền %s: %s   ·   Thực tế: %s'), [AccessLevelName(FR.ShareLevel),
      {$IFDEF WINDOWS}'NTFS'{$ELSE}'ACL'{$ENDIF}, AccessLevelName(FR.NtfsLevel), AccessLevelName(FR.Level)])
  else
    LblLayers.Caption := Format(_('Quyền %s: %s'), [{$IFDEF WINDOWS}'NTFS'{$ELSE}'ACL'{$ENDIF}, AccessLevelName(FR.NtfsLevel)]) +
      IfThen(FR.ShareUnc = '', '   ·   ' + _('(thư mục không nằm trong chia sẻ nào – chỉ tính quyền thư mục)'), '');
  s := FR.Advice;
  for g in FR.Notes do
    s := s + LineEnding + '• ' + g;
  LblAdvice.Caption := s;
  s := '';
  for g in FR.Groups do
    s := s + IfThen(s <> '', ', ', '') + g;
  LblGroups.Caption := IfThen(s <> '', _('Thuộc nhóm: ') + s, '');
end;

procedure TAccessPanel.GrantClick(Sender: TObject);
var
  lvl: TGrantLevel;
  ace, err: string;
begin
  if not FR.Ok then
    Exit;
  if TComponent(Sender).Tag = 1 then
    lvl := glModify
  else
    lvl := glRead;
  if MessageDlg(_('Cấp quyền'), Format(_('Cấp quyền %s cho %s ở %s (áp dụng cho mọi thư mục con & file bên trong)?%sNên cấp cho NHÓM phòng ban thay vì từng người – dễ quản lý hơn. Thay đổi được ghi nhật ký perm-fix-log.csv.'),
    [GrantLevelName(lvl), FR.Account, FR.Path, LineEnding + LineEnding]), mtConfirmation, [mbYes, mbCancel], 0, mbCancel) <> mrYes then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    if not PermGrant(FR.Path, FR.Account, lvl, ace, err) then
    begin
      Screen.Cursor := crDefault;
      MessageDlg(AppName, err, mtError, [mbOK], 0);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  CheckClick(nil);
end;

procedure TAccessPanel.TempClick(Sender: TObject);
begin
  if not ProAllowed(pfTempAccess) then
  begin
    ProLockedDlg(pfTempAccess);
    Exit;
  end;
  if FTemp <> nil then
    FTemp.Prefill(FR.Path, FR.Account);
  if Assigned(FOnTemp) then
    FOnTemp(Self);
end;

{ ================= Quyền tạm thời ================= }

constructor TTempPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  BuildUI;
end;

procedure TTempPanel.BuildUI;
var
  pTop, pBot: TPanel;
  lb: TLabel;
begin
  pTop := TPanel.Create(Self);
  pTop.Parent := Self;
  pTop.Align := alTop;
  pTop.Height := S(178);
  pTop.BevelOuter := bvNone;
  pTop.Color := clWhite;
  MkLbl(pTop, _('Thư mục'), S(14), S(17), S(140));
  EdPath := MkEd(pTop, S(160), S(12), S(560), _('VD \\fs01\Data\Kiem toan 2026'));
  BtnBrowse := MkBtn(pTop, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.SetBounds(S(726), S(11), S(34), S(30));
  MkLbl(pTop, _('Tài khoản'), S(14), S(53), S(140));
  EdUser := MakeAccountCombo(pTop, pTop, S(160), S(48), S(300), _('người hoặc nhóm'));
  MkLbl(pTop, _('Quyền'), S(476), S(53), S(100));
  CbLevel := TComboBox.Create(pTop);
  CbLevel.Parent := pTop;
  CbLevel.Style := csDropDownList;
  CbLevel.Items.Add(GrantLevelName(glRead));
  CbLevel.Items.Add(GrantLevelName(glModify));
  CbLevel.ItemIndex := 0;
  CbLevel.SetBounds(S(580), S(48), S(140), S(28));
  MkLbl(pTop, _('Thời hạn'), S(14), S(89), S(140));
  CbDays := TComboBox.Create(pTop);
  CbDays.Parent := pTop;
  CbDays.Style := csDropDownList;
  CbDays.Items.Add(_('1 ngày'));
  CbDays.Items.Add(_('3 ngày'));
  CbDays.Items.Add(_('7 ngày'));
  CbDays.Items.Add(_('14 ngày'));
  CbDays.Items.Add(_('30 ngày'));
  CbDays.Items.Add(_('90 ngày'));
  CbDays.ItemIndex := 2;
  CbDays.SetBounds(S(160), S(84), S(140), S(28));
  lb := MkLbl(pTop, _('Lý do'), S(316), S(89), S(60));
  if lb = nil then ;
  EdReason := MkEd(pTop, S(380), S(84), S(380), _('VD Kiểm toán năm 2026 – yêu cầu của chị Lan'));
  BtnGrant := MkBtn(pTop, bkPrimary, _('Cấp quyền tạm thời') + ProSuffix, 'timer', @GrantClick);
  BtnGrant.SetBounds(S(160), S(122), BtnGrant.Width, S(32));
  LblInfo := MkLbl(pTop, _('Hết hạn thì tFolderAudit tự thu hồi đúng mục quyền đã cấp (lịch "Thu hồi quyền tạm thời" mỗi giờ – tự tạo ở Cài đặt › Lịch & tác vụ), email nhắc trước 1 ngày nếu đã cài email.'),
    S(14), S(158), S(900));
  LblInfo.Font.Color := ClrMuted;
  LblInfo.Anchors := [akLeft, akTop, akRight];

  pBot := TPanel.Create(Self);
  pBot.Parent := Self;
  pBot.Align := alBottom;
  pBot.Height := S(46);
  pBot.BevelOuter := bvNone;
  pBot.Color := clWhite;
  BtnRevoke := MkBtn(pBot, bkLight, _('Thu hồi ngay…'), 'undo-2', @RevokeClick);
  BtnRevoke.SetBounds(S(14), S(8), BtnRevoke.Width, S(30));
  BtnExtend := MkBtn(pBot, bkLight, _('Gia hạn 7 ngày'), 'calendar-clock', @ExtendClick);
  BtnExtend.SetBounds(BtnRevoke.Left + BtnRevoke.Width + S(8), S(8), BtnExtend.Width, S(30));
  ChkAll := TCheckBox.Create(pBot);
  ChkAll.Parent := pBot;
  ChkAll.Caption := _('Hiện cả mục đã thu hồi');
  ChkAll.OnChange := @AllClick;
  ChkAll.SetBounds(BtnExtend.Left + BtnExtend.Width + S(20), S(12), S(260), S(22));

  Lv := MkLv(Self);
  Lv.Align := alClient;
  AddCol(Lv, _('Thư mục'), S(330));
  AddCol(Lv, _('Tài khoản'), S(200));
  AddCol(Lv, _('Quyền'), S(80));
  AddCol(Lv, _('Từ'), S(130));
  AddCol(Lv, _('Hết hạn'), S(130));
  AddCol(Lv, _('Trạng thái'), S(150));
  AddCol(Lv, _('Người cấp'), S(160));
  AddCol(Lv, _('Lý do'), S(260));
  FPick := TAccountPicker.CreatePicker(Self, EdUser, FSettings, @PathText);
end;

function TTempPanel.PathText: string;
begin
  Result := Trim(EdPath.Text);
end;

procedure TTempPanel.Prefill(const Path, Account: string);
begin
  EdPath.Text := Path;
  EdUser.Text := Account;
end;

procedure TTempPanel.Activated;
var
  log: TStringList;
  soon: TTempGrantArray;
begin
  // mở thẻ: thu hồi luôn các mục đã quá hạn (phòng khi lịch chưa chạy)
  log := TStringList.Create;
  try
    try
      TempRevokeDue(log, soon);
    except
      // tệp đang bị lịch chạy giữ – lần mở sau / lịch mỗi giờ sẽ thu hồi; vẫn hiện danh sách
    end;
  finally
    log.Free;
  end;
  Reload;
end;

procedure TTempPanel.Reload;
var
  i: Integer;
  it: TListItem;
  g: TTempGrant;
  tLeft: Double;
begin
  FList := TempLoad;
  FRows := nil;
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    for i := High(FList) downto 0 do
    begin
      g := FList[i];
      if not ChkAll.Checked and (g.State <> tsActive) then
        Continue;
      SetLength(FRows, Length(FRows) + 1);
      FRows[High(FRows)] := i;
      it := Lv.Items.Add;
      it.Caption := g.Path;
      it.SubItems.Add(g.Account);
      it.SubItems.Add(GrantLevelName(g.Level));
      it.SubItems.Add(FmtDate(g.Start));
      it.SubItems.Add(FmtDate(g.Expires));
      if g.State = tsActive then
      begin
        tLeft := g.Expires - Now;
        if tLeft >= 1 then
          it.SubItems.Add(Format(_('còn %d ngày'), [Trunc(tLeft)]))
        else
          it.SubItems.Add(Format(_('còn %d giờ'), [Max(0, Round(tLeft * 24))]));
      end
      else
        it.SubItems.Add(TempStateName(g.State) + IfThen(g.Note <> '', ' – ' + g.Note, ''));
      it.SubItems.Add(g.GrantedBy);
      it.SubItems.Add(g.Reason);
    end;
  finally
    Lv.Items.EndUpdate;
  end;
end;

function TTempPanel.SelId: string;
begin
  if (Lv.ItemIndex >= 0) and (Lv.ItemIndex <= High(FRows)) then
    Result := FList[FRows[Lv.ItemIndex]].Id
  else
    Result := '';
end;

procedure TTempPanel.BrowseClick(Sender: TObject);
var
  p: string;
begin
  p := PickDir(EdPath.Text, _('Chọn thư mục'));
  if p <> '' then
    EdPath.Text := p;
end;

procedure TTempPanel.AllClick(Sender: TObject);
begin
  Reload;
end;

procedure TTempPanel.GrantClick(Sender: TObject);
const
  DAYS: array[0..5] of Integer = (1, 3, 7, 14, 30, 90);
var
  g: TTempGrant;
  err: string;
  lvl: TGrantLevel;
  d: Integer;
begin
  if not ProAllowed(pfTempAccess) then
  begin
    ProLockedDlg(pfTempAccess);
    Exit;
  end;
  if not DirectoryExists(Trim(EdPath.Text)) or (FPick.Account = '') then
  begin
    MessageDlg(AppName, _('Chọn thư mục và nhập tài khoản cần cấp quyền.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if CbLevel.ItemIndex = 1 then lvl := glModify else lvl := glRead;
  d := DAYS[Max(0, CbDays.ItemIndex)];
  if MessageDlg(_('Quyền tạm thời'), Format(_('Cấp quyền %s cho %s ở %s trong %d ngày (đến %s)?'), [GrantLevelName(lvl),
    FPick.Account, Trim(EdPath.Text), d, FmtDate(Now + d)]), mtConfirmation, [mbYes, mbCancel], 0, mbYes) <> mrYes then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    if not TempGrant(NormDir(Trim(EdPath.Text)), FPick.Account, lvl, Now + d, Trim(EdReason.Text), g, err) then
    begin
      Screen.Cursor := crDefault;
      MessageDlg(AppName, err, mtError, [mbOK], 0);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  FPick.Remember(g.Account);
  if err <> '' then
    MessageDlg(AppName, err, mtWarning, [mbOK], 0);
  EdReason.Text := '';
  Reload;
end;

procedure TTempPanel.RevokeClick(Sender: TObject);
var
  id, err: string;
begin
  id := SelId;
  if id = '' then
  begin
    MessageDlg(AppName, _('Chọn một dòng ở danh sách.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Thu hồi quyền'), _('Thu hồi quyền tạm thời này ngay bây giờ?'), mtConfirmation, [mbYes, mbCancel], 0, mbYes) <> mrYes then
    Exit;
  try
    if not TempRevoke(id, err) then
      MessageDlg(AppName, err, mtError, [mbOK], 0);
  except
    on E: Exception do
      MessageDlg(AppName, E.Message, mtError, [mbOK], 0);
  end;
  Reload;
end;

procedure TTempPanel.ExtendClick(Sender: TObject);
begin
  if SelId = '' then
    Exit;
  try
    TempExtend(SelId, 7);
  except
    on E: Exception do
      MessageDlg(AppName, E.Message, mtError, [mbOK], 0);
  end;
  Reload;
end;

end.
