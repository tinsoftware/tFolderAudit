{ tFolderAudit – Bảo mật › Bẫy mã độc tống tiền (canary files). Lõi: tfa_canary.
  Đặt / gỡ / đặt lại file mồi, kiểm tra mỗi 15 giây khi app đang mở (kể cả khi đang ở thẻ khác), nhật ký sự kiện.
  Email khẩn, tự ngắt phiên SMB, theo dõi liên tục bằng lịch (khi app đóng) = PRO (pfCanary). }
unit tfa_canarypanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms,
  tfa_profiles, tfa_ui, tfa_canary;

type
  TCanaryPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FOnSchedule, FOnAlarm: TNotifyEvent;
    FLastHits: TCanaryHitArray;
    Bar, Bar2, Status: TPanel;
    CbPath: TComboBox;
    BtnBrowse, BtnPlace, BtnRemove, BtnCheck, BtnRearm, BtnSched, BtnKick: TTfaButton;
    ChkMail, ChkBlock: TCheckBox;
    LblStatus, LblHint: TLabel;
    Lv, LvLog: TListView;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure PlaceClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
    procedure CheckClick(Sender: TObject);
    procedure RearmClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure KickClick(Sender: TObject);
    procedure CfgClick(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure DoCheck(Manual: Boolean);
    procedure ShowList;
    procedure ShowLog;
    function SelFolder: string;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure SetPath(const P: string);
    property LastHits: TCanaryHitArray read FLastHits;
    property OnSchedule: TNotifyEvent read FOnSchedule write FOnSchedule;
    property OnAlarm: TNotifyEvent read FOnAlarm write FOnAlarm;
  end;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_services;

type
  { giữ lần phát hiện gần nhất (để ngắt phiên SMB người nghi ngờ) khi dựng lại cửa sổ chính – tfa_services }
  TCanaryPark = class
    Hits: TCanaryHitArray;
  end;

const
  PARK_CANARY = 'canarypanel';  {noi18n}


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

constructor TCanaryPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
var
  pk: TCanaryPark;
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  Timer := TTimer.Create(Self);
  Timer.Interval := 15000;
  Timer.OnTimer := @TimerTick;
  Timer.Enabled := Length(CanaryLoad) > 0;
  BuildUI;
  ShowList;
  ShowLog;
  pk := TCanaryPark(SvcTake(PARK_CANARY));
  if pk <> nil then
  begin
    FLastHits := pk.Hits;
    pk.Free;
  end;
end;

destructor TCanaryPanel.Destroy;
var
  pk: TCanaryPark;
begin
  if SvcRebuilding and (Length(FLastHits) > 0) then
  begin
    pk := TCanaryPark.Create;
    pk.Hits := FLastHits;
    SvcPark(PARK_CANARY, pk);
  end;
  inherited Destroy;
end;

procedure TCanaryPanel.BuildUI;
var
  cfg: TCanaryCfg;
  sp: TSplitter;
begin
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := S(44);
  Bar.BevelOuter := bvNone;
  Bar.Color := clWhite;
  Bar.OnResize := @LayoutBar;
  CbPath := TComboBox.Create(Self);
  CbPath.Parent := Bar;
  CbPath.Style := csDropDown;
  CbPath.TextHint := _('Thư mục chia sẻ cần canh (VD \\máy chủ\Data\KeToan)');
  CbPath.Text := FSettings.VStr('canary.path', '');
  BtnBrowse := MkBtn(Bar, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.Width := S(34);
  BtnPlace := MkBtn(Bar, bkPrimary, _('Đặt file mồi'), 'siren', @PlaceClick);
  BtnPlace.Hint := _('Đặt 2 file mồi (tên đứng đầu và cuối danh sách) vào thư mục – không ảnh hưởng dữ liệu thật');
  BtnRemove := MkBtn(Bar, bkLight, _('Gỡ'), 'trash-2', @RemoveClick);
  BtnRemove.Hint := _('Gỡ file mồi của thư mục đang chọn (chọn dòng trong bảng hoặc nhập thư mục)');
  BtnCheck := MkBtn(Bar, bkLight, _('Kiểm tra ngay'), 'refresh-cw', @CheckClick);
  BtnRearm := MkBtn(Bar, bkLight, _('Đặt lại'), 'rotate-ccw', @RearmClick);
  BtnRearm.Hint := _('Sau khi xử lý xong sự cố: đặt lại file mồi đã bị kích hoạt');

  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alTop;
  Bar2.Top := S(46);
  Bar2.Height := S(40);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  Bar2.OnResize := @LayoutBar;
  cfg := CanaryCfgLoad;
  ChkMail := TCheckBox.Create(Self);
  ChkMail.Parent := Bar2;
  ChkMail.Caption := _('Gửi email khẩn') + ProSuffix;
  ChkMail.Checked := cfg.Mail;
  ChkMail.OnClick := @CfgClick;
  ChkBlock := TCheckBox.Create(Self);
  ChkBlock.Parent := Bar2;
  ChkBlock.Caption := _('Tự ngắt phiên SMB của người nghi ngờ') + ProSuffix;
  ChkBlock.Hint := _('Khi file mồi bị tác động: ngắt mọi kết nối chia sẻ của người đang mở file đó trên máy chủ (Windows, cần quyền quản trị)');
  ChkBlock.ShowHint := True;
  ChkBlock.Checked := cfg.AutoBlock;
  ChkBlock.OnClick := @CfgClick;
  BtnSched := MkBtn(Bar2, bkLight, _('Theo dõi liên tục (khi app đóng)…') + ProSuffix, 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Lịch chạy nền mỗi giờ, kiểm tra mỗi 30 giây – báo động cả khi không mở tFolderAudit');

  Status := TPanel.Create(Self);
  Status.Parent := Self;
  Status.Align := alTop;
  Status.Top := S(88);
  Status.Height := S(52);
  Status.BevelOuter := bvNone;
  Status.ParentBackground := False;
  LblStatus := TLabel.Create(Self);
  LblStatus.Parent := Status;
  LblStatus.Align := alTop;
  LblStatus.Font.Size := 12;
  LblStatus.Font.Style := [fsBold];
  LblStatus.BorderSpacing.Left := S(12);
  LblStatus.BorderSpacing.Top := S(6);
  LblStatus.ShowAccelChar := False;
  LblHint := TLabel.Create(Self);
  LblHint.Parent := Status;
  LblHint.Align := alTop;
  LblHint.Top := S(30);
  LblHint.BorderSpacing.Left := S(12);
  LblHint.ShowAccelChar := False;
  BtnKick := MkBtn(Status, bkWarn, _('Ngắt phiên người nghi ngờ'), 'user-x', @KickClick);
  BtnKick.Anchors := [akTop, akRight];
  BtnKick.Visible := False;

  LvLog := TListView.Create(Self);
  LvLog.Parent := Self;
  LvLog.Align := alBottom;
  LvLog.Height := S(170);
  LvLog.ViewStyle := vsReport;
  LvLog.ReadOnly := True;
  LvLog.RowSelect := True;
  LvLog.BorderStyle := bsNone;
  with LvLog.Columns.Add do begin Caption := _('Lúc'); Width := S(150); end;
  with LvLog.Columns.Add do begin Caption := _('Sự kiện'); Width := S(300); end;
  with LvLog.Columns.Add do begin Caption := _('File / thư mục'); Width := S(380); end;
  with LvLog.Columns.Add do begin Caption := _('Nghi ngờ'); Width := S(160); end;
  with LvLog.Columns.Add do begin Caption := _('Đã ngắt phiên'); Width := S(140); end;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alBottom;
  Lv := TListView.Create(Self);
  Lv.Parent := Self;
  Lv.Align := alClient;
  Lv.ViewStyle := vsReport;
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.BorderStyle := bsNone;
  with Lv.Columns.Add do begin Caption := _('Thư mục'); Width := S(330); end;
  with Lv.Columns.Add do begin Caption := _('File mồi'); Width := S(300); end;
  with Lv.Columns.Add do begin Caption := _('Trạng thái'); Width := S(380); end;
  with Lv.Columns.Add do begin Caption := _('Đặt lúc'); Width := S(140); end;
end;

procedure TCanaryPanel.LayoutBar(Sender: TObject);
var
  y, x, w: Integer;
begin
  y := (S(44) - S(30)) div 2;
  w := BtnPlace.Width + BtnRemove.Width + BtnCheck.Width + BtnRearm.Width + S(4 * 8 + 34 + 30);
  CbPath.SetBounds(S(10), y + S(2), Max(S(200), Bar.Width - w - S(10)), S(26));
  x := CbPath.Left + CbPath.Width + S(6);
  BtnBrowse.SetBounds(x, y, S(34), S(30));
  Inc(x, S(42));
  BtnPlace.SetBounds(x, y, BtnPlace.Width, S(30));
  Inc(x, BtnPlace.Width + S(8));
  BtnRemove.SetBounds(x, y, BtnRemove.Width, S(30));
  Inc(x, BtnRemove.Width + S(8));
  BtnCheck.SetBounds(x, y, BtnCheck.Width, S(30));
  Inc(x, BtnCheck.Width + S(8));
  BtnRearm.SetBounds(x, y, BtnRearm.Width, S(30));
  ChkMail.SetBounds(S(12), S(8), S(190), S(24));
  ChkBlock.SetBounds(S(210), S(8), S(380), S(24));
  BtnSched.SetBounds(S(600), S(5), BtnSched.Width, S(30));
  if Status.Width > 0 then
    BtnKick.SetBounds(Status.Width - BtnKick.Width - S(12), S(10), BtnKick.Width, S(30));
end;

procedure TCanaryPanel.Activated;
begin
  ShowList;
  ShowLog;
end;

procedure TCanaryPanel.SetPath(const P: string);
begin
  CbPath.Text := P;
end;

function TCanaryPanel.SelFolder: string;
var
  A: TCanaryArray;
  k: PtrInt;
begin
  Result := Trim(CbPath.Text);
  if (Lv.Selected <> nil) then
  begin
    A := CanaryLoad;
    k := PtrInt(Lv.Selected.Data);
    if (k >= 0) and (k <= High(A)) then
      Result := A[k].Folder;
  end;
end;

procedure TCanaryPanel.BrowseClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    if DirectoryExists(CbPath.Text) then
      d.InitialDir := CbPath.Text;
    if d.Execute then
      CbPath.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TCanaryPanel.PlaceClick(Sender: TObject);
var
  n: Integer;
  e: string;
begin
  if Trim(CbPath.Text) = '' then
  begin
    MessageDlg(_('Nhập hoặc chọn thư mục chia sẻ cần canh.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  n := CanaryPlace(CbPath.Text, e);
  FSettings.SetV('canary.path', CbPath.Text);
  if e <> '' then
    MessageDlg(e, mtWarning, [mbOK], 0);
  if n > 0 then
    Timer.Enabled := True;
  ShowList;
  ShowLog;
end;

procedure TCanaryPanel.RemoveClick(Sender: TObject);
var
  f: string;
begin
  f := SelFolder;
  if f = '' then
    Exit;
  if MessageDlg(Format(_('Gỡ file mồi ở %s?'), [f]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  CanaryRemove(f);
  Timer.Enabled := Length(CanaryLoad) > 0;
  ShowList;
  ShowLog;
end;

procedure TCanaryPanel.RearmClick(Sender: TObject);
begin
  CanaryRearm('');
  ShowList;
  ShowLog;
end;

procedure TCanaryPanel.CheckClick(Sender: TObject);
begin
  DoCheck(True);
end;

procedure TCanaryPanel.TimerTick(Sender: TObject);
begin
  DoCheck(False);
end;

procedure TCanaryPanel.DoCheck(Manual: Boolean);
var
  hits: TCanaryHitArray;
  log: TStringList;
begin
  log := TStringList.Create;
  try
    // email / ngắt phiên = PRO; phát hiện & báo trên màn hình luôn miễn phí
    hits := CanaryCheck(ProAllowed(pfCanary), log);
  finally
    log.Free;
  end;
  if Length(hits) > 0 then
  begin
    FLastHits := hits;
    ShowList;
    ShowLog;
    if Assigned(FOnAlarm) then
      FOnAlarm(Self);
  end
  else if Manual then
    ShowList;
end;

procedure TCanaryPanel.KickClick(Sender: TObject);
var
  u: TStringArray;
  e: string;
begin
  if Length(FLastHits) = 0 then
    Exit;
  if not ProAllowed(pfCanary) then
  begin
    ProLockedDlg(pfCanary);
    Exit;
  end;
  u := CanaryOpenUsers(ExtractFileDir(FLastHits[0].Path));
  if Length(u) = 0 then
  begin
    MessageDlg(_('Không thấy ai đang mở file trong thư mục này trên máy chủ.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(Format(_('Ngắt mọi phiên SMB của %s trên máy chủ?'), [u[0]]), mtWarning, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if CanaryKickUser(FLastHits[0].Path, u[0], e) then
    MessageDlg(Format(_('Đã ngắt phiên của %s.'), [u[0]]), mtInformation, [mbOK], 0)
  else
    MessageDlg(e, mtError, [mbOK], 0);
end;

procedure TCanaryPanel.CfgClick(Sender: TObject);
var
  c: TCanaryCfg;
begin
  if ((Sender = ChkBlock) and ChkBlock.Checked or (Sender = ChkMail) and ChkMail.Checked) and not ProAllowed(pfCanary) then
  begin
    TCheckBox(Sender).Checked := False;
    ProLockedDlg(pfCanary);
    Exit;
  end;
  c.Mail := ChkMail.Checked;
  c.AutoBlock := ChkBlock.Checked;
  CanaryCfgSave(c);
end;

procedure TCanaryPanel.SchedClick(Sender: TObject);
begin
  if not ProAllowed(pfCanary) then
  begin
    ProLockedDlg(pfCanary);
    Exit;
  end;
  if Assigned(FOnSchedule) then
    FOnSchedule(Self);
end;

procedure TCanaryPanel.ShowList;
var
  A: TCanaryArray;
  i, trip: Integer;
  it: TListItem;
begin
  A := CanaryLoad;
  trip := 0;
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    for i := 0 to High(A) do
    begin
      it := Lv.Items.Add;
      it.Caption := A[i].Folder;
      it.SubItems.Add(ExtractFileName(A[i].Path));
      it.SubItems.Add(CanaryStateText(A[i]));
      it.SubItems.Add(FmtDate(A[i].Placed));
      it.Data := Pointer(PtrInt(i));
      if A[i].State = csTripped then
        Inc(trip);
    end;
  finally
    Lv.Items.EndUpdate;
  end;
  if trip > 0 then
  begin
    Status.Color := HexToColor('#FEE2E2');
    LblStatus.Font.Color := ClrDanger;
    LblStatus.Caption := Format(_('BÁO ĐỘNG: %d file mồi bị tác động – nghi mã độc tống tiền đang mã hoá dữ liệu'), [trip]);
    LblHint.Caption := _('Ngắt mạng máy nghi nhiễm, tạm dừng chia sẻ, kiểm tra Shadow Copy / bản sao lưu. Xử lý xong bấm Đặt lại.');
    BtnKick.Visible := {$IFDEF WINDOWS}True{$ELSE}False{$ENDIF};
  end
  else if Length(A) > 0 then
  begin
    Status.Color := HexToColor('#DCFCE7');
    LblStatus.Font.Color := ClrOk;
    LblStatus.Caption := Format(_('Đang canh %d file mồi ở %d thư mục'), [Length(A), Length(CanaryFolders(A))]);
    LblHint.Caption := IfThen(Timer.Enabled, _('Kiểm tra mỗi 15 giây khi tFolderAudit đang mở.'), '') + ' ' +
      _('Khi app đóng: bật Theo dõi liên tục (lịch chạy nền).');
    BtnKick.Visible := False;
  end
  else
  begin
    Status.Color := HexToColor('#F1F5F9');
    LblStatus.Font.Color := ClrText;
    LblStatus.Caption := _('Chưa đặt file mồi nào');
    LblHint.Caption := _('Đặt file mồi vào các thư mục chia sẻ quan trọng: mã độc mã hoá tới file mồi là bị phát hiện ngay, trước khi lan hết dữ liệu.');
    BtnKick.Visible := False;
  end;
end;

procedure TCanaryPanel.ShowLog;
var
  sl: TStringList;
  i: Integer;
  f: TStringArray;
  it: TListItem;
  ev: string;
begin
  LvLog.Items.BeginUpdate;
  sl := TStringList.Create;
  try
    LvLog.Items.Clear;
    if FileExists(CanaryLogFile) then
      try
        sl.LoadFromFile(CanaryLogFile);
      except
      end;
    for i := sl.Count - 1 downto Max(1, sl.Count - 200) do
    begin
      f := sl[i].Split([';'], '"');
      if Length(f) < 4 then
        Continue;
      it := LvLog.Items.Add;
      it.Caption := f[0];
      ev := AnsiDequotedStr(f[3], '"');
      if ev = 'placed' then
        ev := _('đặt file mồi')
      else if ev = 'removed' then
        ev := _('gỡ file mồi');
      it.SubItems.Add(ev);
      it.SubItems.Add(AnsiDequotedStr(f[2], '"'));
      it.SubItems.Add(IfThen(Length(f) > 4, AnsiDequotedStr(f[4], '"')));
      it.SubItems.Add(IfThen(Length(f) > 5, AnsiDequotedStr(f[5], '"')));
    end;
  finally
    sl.Free;
    LvLog.Items.EndUpdate;
  end;
end;

end.
