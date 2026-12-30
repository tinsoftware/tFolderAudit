{ tFolderAudit – thẻ Ổ đĩa › Tăng trưởng gần đây: file mới / to lên trong 1 giờ / 24 giờ / 7 ngày qua,
  gom theo chủ sở hữu và thư mục + file lớn nhất. Xem miễn phí; lịch cảnh báo, xuất báo cáo = PRO (pfGrowth). Lõi: tfa_growth. }
unit tfa_growthpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Menus,
  tfa_profiles, tfa_ui, tfa_growth;

type
  TGrowthThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Root: string;
    Hours: Integer;
    Cancel: Boolean;
    R: TGrowthResult;
  end;

  TGrowthPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FR: TGrowthResult;
    FThread, FOld: TGrowthThread;
    FOnSchedule: TNotifyEvent;
    Bar: TPanel;
    CbPath, CbHours: TComboBox;
    BtnBrowse, BtnRun, BtnSched, BtnExport: TTfaButton;
    LblInfo: TLabel;
    LvOwn, LvDir, LvFiles: TListView;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure ShowResult;
    procedure FilesDbl(Sender: TObject);
    function Hours: Integer;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    procedure SetPath(const P: string; Run: Boolean);
    property OnSchedule: TNotifyEvent read FOnSchedule write FOnSchedule;
  end;

function GrowthDemo: TGrowthResult;

implementation

uses
  Math, StrUtils, LCLIntf, tfa_i18n, tfa_fmt, tfa_sys, tfa_brand, tfa_pro, tfa_proform, tfa_quickfind, tfa_cost, tfa_services;

type
  { giữ lần đọc thay đổi gần đây đang chạy + kết quả đang xem khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TGrowthPark = class(TSvcThreadPark)
    R: TGrowthResult;
    procedure StopThread; override;
  end;

const
  PARK_GROWTHPANEL = 'growthpanel';  {noi18n}

procedure TGrowthPark.StopThread;
begin
  TGrowthThread(Th).Cancel := True;
end;


function GrowthDemo: TGrowthResult;
  procedure F(const P, O: string; Sz: Int64; N: Boolean);
  begin
    SetLength(Result.Files, Length(Result.Files) + 1);
    Result.Files[High(Result.Files)].Path := P;
    Result.Files[High(Result.Files)].Owner := O;
    Result.Files[High(Result.Files)].Size := Sz;
    Result.Files[High(Result.Files)].Modified := Now - Random(20) / 24;
    Result.Files[High(Result.Files)].IsNew := N;
  end;
  procedure G(var A: TGrowthGroupArray; const N: string; B: Int64; C: Integer);
  begin
    SetLength(A, Length(A) + 1);
    A[High(A)].Name := N;
    A[High(A)].Bytes := B;
    A[High(A)].Files := C;
  end;
begin
  Result := Default(TGrowthResult);
  Result.Root := 'D:\Data';
  Result.Hours := 24;
  Result.Since := Now - 1;
  Result.Source := 'usn';
  G(Result.Owners, 'CONGTY\tuan.le', Int64(83) * 1024 * 1024 * 1024, 41);
  G(Result.Owners, 'CONGTY\lan.nguyen', Int64(2150) * 1024 * 1024, 312);
  G(Result.Owners, 'CONGTY\svc-backup', Int64(1720) * 1024 * 1024, 6);
  G(Result.Folders, 'D:\Data\Marketing\Video su kien', Int64(82) * 1024 * 1024 * 1024, 38);
  G(Result.Folders, 'D:\Data\Ke toan\2026', Int64(2100) * 1024 * 1024, 305);
  G(Result.Folders, 'D:\Data\Backup\SQL', Int64(1720) * 1024 * 1024, 6);
  F('D:\Data\Marketing\Video su kien\YEP-2026-cam1.mp4', 'CONGTY\tuan.le', Int64(14) * 1024 * 1024 * 1024, True);
  F('D:\Data\Marketing\Video su kien\YEP-2026-cam2.mp4', 'CONGTY\tuan.le', Int64(13) * 1024 * 1024 * 1024, True);
  F('D:\Data\Marketing\Video su kien\YEP-2026-flycam.mov', 'CONGTY\tuan.le', Int64(9) * 1024 * 1024 * 1024, True);
  F('D:\Data\Backup\SQL\ERP_full.bak', 'CONGTY\svc-backup', Int64(1650) * 1024 * 1024, False);
  F('D:\Data\Ke toan\2026\So cai T12.xlsx', 'CONGTY\lan.nguyen', 48 * 1024 * 1024, False);
  Result.TotalBytes := Int64(87) * 1024 * 1024 * 1024;
  Result.TotalFiles := 359;
  Result.Seconds := 1.8;
end;

procedure TGrowthThread.Execute;
begin
  try
    if GetEnvironmentVariable('TFA_DEMO') <> '' then
      R := GrowthDemo
    else
      R := GrowthScan(Root, Hours, @Cancel);
  except
    on E: Exception do
      R.Err := E.Message;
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

function MkLv(AParent: TWinControl): TListView;
begin
  Result := TListView.Create(AParent);
  Result.Parent := AParent;
  Result.ViewStyle := vsReport;
  Result.ReadOnly := True;
  Result.RowSelect := True;
  Result.BorderStyle := bsNone;
end;

procedure AddCol(LV: TListView; const Cap: string; W: Integer; Right: Boolean = False);
begin
  with LV.Columns.Add do
  begin
    Caption := Cap;
    Width := W;
    if Right then
      Alignment := taRightJustify;
  end;
end;

constructor TGrowthPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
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
procedure TGrowthPanel.TakeParked;
var
  pk: TGrowthPark;
  done: Boolean;
begin
  pk := TGrowthPark(SvcTake(PARK_GROWTHPANEL));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    FThread := TGrowthThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  ShowResult;
  if FThread <> nil then
  begin
    BtnRun.Enabled := False;
    LblInfo.Caption := _('Đang đọc thay đổi gần đây…');
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TGrowthPanel.Destroy;
var
  pk: TGrowthPark;
begin
  if SvcRebuilding then
  begin
    pk := TGrowthPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.R := FR;
    SvcPark(PARK_GROWTHPANEL, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TGrowthPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.Cancel := True;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TGrowthPanel.BuildUI;
var
  pTop: TPanel;
  sp: TSplitter;
  d: string;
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
  CbPath.TextHint := _('Ổ / thư mục / \\máy chủ\chia sẻ');
  for d in QfDrives do
    CbPath.Items.Add(d);
  CbPath.Text := FSettings.VStr('growth.path', IfThen(CbPath.Items.Count > 0, CbPath.Items[0], ''));
  BtnBrowse := MkBtn(Bar, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.Width := S(34);
  CbHours := TComboBox.Create(Self);
  CbHours.Parent := Bar;
  CbHours.Style := csDropDownList;
  CbHours.Items.Add(_('1 giờ qua'));
  CbHours.Items.Add(_('24 giờ qua'));
  CbHours.Items.Add(_('7 ngày qua'));
  CbHours.ItemIndex := 1;
  BtnRun := MkBtn(Bar, bkPrimary, _('Xem'), 'trending-up', @RunClick);
  BtnSched := MkBtn(Bar, bkLight, _('Cảnh báo theo lịch…') + ProSuffix, 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Mỗi ngày kiểm tra và gửi email khi một người thêm quá N GB');
  BtnExport := MkBtn(Bar, bkLight, _('Xuất HTML…') + ProSuffix, 'file-down', @ExportClick);

  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.Align := alTop;
  LblInfo.Top := S(46);
  LblInfo.ShowAccelChar := False;
  LblInfo.WordWrap := True;
  LblInfo.AutoSize := True;
  LblInfo.BorderSpacing.Left := S(12);
  LblInfo.BorderSpacing.Right := S(12);
  LblInfo.BorderSpacing.Bottom := S(6);

  pTop := TPanel.Create(Self);
  pTop.Parent := Self;
  pTop.Align := alTop;
  pTop.Top := S(80);
  pTop.Height := S(210);
  pTop.BevelOuter := bvNone;
  LvOwn := MkLv(pTop);
  LvOwn.Align := alLeft;
  LvOwn.Width := S(470);
  AddCol(LvOwn, _('Chủ sở hữu'), S(220));
  AddCol(LvOwn, _('Đã thêm'), S(100), True);
  AddCol(LvOwn, _('Số file'), S(70), True);
  AddCol(LvOwn, _('Chi phí/năm'), S(110), True);
  sp := TSplitter.Create(Self);
  sp.Parent := pTop;
  sp.Align := alLeft;
  sp.Left := LvOwn.Width + 1;
  LvDir := MkLv(pTop);
  LvDir.Align := alClient;
  AddCol(LvDir, _('Thư mục'), S(420));
  AddCol(LvDir, _('Đã thêm'), S(100), True);
  AddCol(LvDir, _('Số file'), S(70), True);
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alTop;
  sp.Top := pTop.Top + pTop.Height + 1;
  LvFiles := MkLv(Self);
  LvFiles.Align := alClient;
  LvFiles.OnDblClick := @FilesDbl;
  AddCol(LvFiles, _('File'), S(520));
  AddCol(LvFiles, _('Dung lượng'), S(100), True);
  AddCol(LvFiles, _('Sửa lúc'), S(140));
  AddCol(LvFiles, _('Chủ sở hữu'), S(200));
  AddCol(LvFiles, _('Mới / thay đổi'), S(110));
end;

procedure TGrowthPanel.LayoutBar(Sender: TObject);
var
  y, x: Integer;
begin
  if not Bar.HandleAllocated then
    Exit;
  y := (Bar.Height - S(30)) div 2;
  BtnExport.SetBounds(Bar.Width - S(10) - BtnExport.Width, y, BtnExport.Width, S(30));
  BtnSched.SetBounds(BtnExport.Left - S(8) - BtnSched.Width, y, BtnSched.Width, S(30));
  BtnRun.SetBounds(BtnSched.Left - S(16) - BtnRun.Width, y, BtnRun.Width, S(30));
  CbHours.SetBounds(BtnRun.Left - S(8) - S(130), y + S(1), S(130), S(28));
  BtnBrowse.SetBounds(CbHours.Left - S(8) - BtnBrowse.Width, y, BtnBrowse.Width, S(30));
  x := S(10);
  CbPath.SetBounds(x, y + S(1), Max(S(160), BtnBrowse.Left - x - S(6)), S(28));
end;

function TGrowthPanel.Hours: Integer;
begin
  case CbHours.ItemIndex of
    0: Result := 1;
    2: Result := 168;
  else
    Result := 24;
  end;
end;

procedure TGrowthPanel.Activated;
begin
end;

procedure TGrowthPanel.SetPath(const P: string; Run: Boolean);
begin
  CbPath.Text := P;
  if Run then
    RunClick(nil);
end;

procedure TGrowthPanel.BrowseClick(Sender: TObject);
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

procedure TGrowthPanel.RunClick(Sender: TObject);
begin
  if FThread <> nil then
    Exit;
  if (GetEnvironmentVariable('TFA_DEMO') = '') and not DirectoryExists(Trim(CbPath.Text)) then
  begin
    MessageDlg(AppName, _('Chọn ổ hoặc thư mục.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  FSettings.SetV('growth.path', Trim(CbPath.Text));
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TGrowthThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Root := Trim(CbPath.Text);
  FThread.Hours := Hours;
  FThread.OnTerminate := @ThreadDone;
  BtnRun.Enabled := False;
  LblInfo.Font.Color := ClrText;
  LblInfo.Caption := _('Đang đọc thay đổi gần đây…');
  FThread.Start;
end;

procedure TGrowthPanel.ThreadDone(Sender: TObject);
begin
  FR := FThread.R;
  FOld := FThread;
  FThread := nil;
  BtnRun.Enabled := True;
  ShowResult;
end;

procedure TGrowthPanel.ShowResult;
var
  i: Integer;
  it: TListItem;
begin
  LvOwn.Items.BeginUpdate;
  LvDir.Items.BeginUpdate;
  LvFiles.Items.BeginUpdate;
  try
    LvOwn.Items.Clear;
    LvDir.Items.Clear;
    LvFiles.Items.Clear;
    for i := 0 to Min(High(FR.Owners), 199) do
    begin
      it := LvOwn.Items.Add;
      it.Caption := FR.Owners[i].Name;
      it.SubItems.Add(FmtSize(FR.Owners[i].Bytes));
      it.SubItems.Add(FmtInt(FR.Owners[i].Files));
      it.SubItems.Add(CostText(FR.Owners[i].Bytes, True));
    end;
    for i := 0 to Min(High(FR.Folders), 499) do
    begin
      it := LvDir.Items.Add;
      it.Caption := FR.Folders[i].Name;
      it.SubItems.Add(FmtSize(FR.Folders[i].Bytes));
      it.SubItems.Add(FmtInt(FR.Folders[i].Files));
    end;
    for i := 0 to Min(High(FR.Files), 1999) do
    begin
      it := LvFiles.Items.Add;
      it.Caption := FR.Files[i].Path;
      it.SubItems.Add(FmtSize(FR.Files[i].Size));
      it.SubItems.Add(FmtDate(FR.Files[i].Modified));
      it.SubItems.Add(FR.Files[i].Owner);
      it.SubItems.Add(IfThen(FR.Files[i].IsNew, _('mới'), _('thay đổi')));
    end;
  finally
    LvOwn.Items.EndUpdate;
    LvDir.Items.EndUpdate;
    LvFiles.Items.EndUpdate;
  end;
  if FR.Err <> '' then
  begin
    LblInfo.Font.Color := ClrDanger;
    LblInfo.Caption := FR.Err;
  end
  else if FR.Root = '' then
  begin
    LblInfo.Font.Color := ClrMuted;
    LblInfo.Caption := _('Ổ chia sẻ báo đầy? Chọn ổ / thư mục và khoảng thời gian rồi bấm Xem: ai vừa thêm bao nhiêu, vào thư mục nào – không cần quét lại cả ổ (Windows + NTFS + Quyền quản trị: đọc nhật ký USN, vài giây).');
  end
  else
  begin
    LblInfo.Font.Color := ClrText;
    LblInfo.Caption := Format(_('%s: %s file mới / thay đổi · %s (%s, %s)'), [FR.Root, FmtInt(FR.TotalFiles), FmtSize(FR.TotalBytes),
      IfThen(FR.Source = 'usn', _('nhật ký USN'), _('duyệt thư mục')), FmtDuration(Round(FR.Seconds * 1000))]) +
      IfThen(FR.Note <> '', LineEnding + FR.Note, '');
  end;
  BtnExport.Enabled := FR.Root <> '';
end;

procedure TGrowthPanel.FilesDbl(Sender: TObject);
begin
  if LvFiles.Selected <> nil then
    RevealInExplorer(LvFiles.Selected.Caption);
end;

procedure TGrowthPanel.SchedClick(Sender: TObject);
begin
  if not ProAllowed(pfGrowth) then
  begin
    ProLockedDlg(pfGrowth);
    Exit;
  end;
  FSettings.SetV('growth.path', Trim(CbPath.Text));
  if Assigned(FOnSchedule) then
    FOnSchedule(Self);
end;

procedure TGrowthPanel.ExportClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if not ProAllowed(pfGrowth) then
  begin
    ProLockedDlg(pfGrowth);
    Exit;
  end;
  d := TSaveDialog.Create(Self);
  try
    d.Filter := 'HTML (*.html)|*.html';
    d.DefaultExt := 'html';
    d.FileName := 'tang-truong-gan-day.html';
    if d.Execute then
    begin
      GrowthHtml(FR, d.FileName, 0);
      OpenDocument(d.FileName);
    end;
  finally
    d.Free;
  end;
end;

end.
