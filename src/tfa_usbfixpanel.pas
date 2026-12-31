{ tFolderAudit – thẻ Công cụ › Khôi phục file bị ẩn (USB): sửa hậu quả "virus shortcut" trên USB / thẻ nhớ / thư mục bất kỳ.
  Kiểm tra (chỉ đọc) → danh sách: thư mục / file bị ẩn, shortcut giả, autorun.inf, script ở gốc ổ.
  Khôi phục file bị ẩn (bỏ Ẩn / Hệ thống / Chỉ đọc) · Cách ly mục đã chọn (không xoá thẳng) · Hoàn tác lần trước ·
  Mở Windows Security. Miễn phí. Lõi: tfa_usbfix. }
unit tfa_usbfixpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms,
  tfa_profiles, tfa_ui, tfa_usbfix;

type
  TUsbThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Root: string;
    R: TUsbResult;
    Err: string;
  end;

  TUsbFixPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FR: TUsbResult;
    FThread, FOld: TUsbThread;
    Bar1, Bar2: TPanel;
    CbPath: TComboBox;
    BtnBrowse, BtnCheck, BtnUnhide, BtnQuar, BtnUndo, BtnDefender: TTfaButton;
    LblInfo, LblNote: TLabel;
    Lv: TListView;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure CheckClick(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure UnhideClick(Sender: TObject);
    procedure QuarClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure DefenderClick(Sender: TObject);
    procedure ShowResult;
    procedure FillDrives;
    procedure SyncChecks;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    procedure SetPath(const P: string);
    procedure CheckNow;
  end;

{ kết quả mẫu cho ảnh chụp hướng dẫn (TFA_DEMO) }
function UsbDemo: TUsbResult;

implementation

uses
  Math, StrUtils, LCLIntf, tfa_i18n, tfa_fmt, tfa_brand, tfa_services;

type
  { giữ lần kiểm tra USB đang chạy + kết quả đang xem khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TUsbFixPark = class(TSvcThreadPark)
    R: TUsbResult;
  end;

const
  PARK_USBFIXPANEL = 'usbfixpanel';  {noi18n}


function UsbDemo: TUsbResult;
  procedure A(K: TUsbKind; const P, D: string; Sz: Int64; Sel: Boolean);
  begin
    SetLength(Result.Items, Length(Result.Items) + 1);
    Result.Items[High(Result.Items)].Kind := K;
    Result.Items[High(Result.Items)].Path := P;
    Result.Items[High(Result.Items)].Detail := D;
    Result.Items[High(Result.Items)].Size := Sz;
    Result.Items[High(Result.Items)].Selected := Sel;
  end;
begin
  Result := Default(TUsbResult);
  Result.Root := 'E:\';
  A(ukHiddenDir, 'E:\Tai lieu', _('Ẩn + Hệ thống'), 0, False);
  A(ukHiddenDir, 'E:\Anh 2026', _('Ẩn + Hệ thống'), 0, False);
  A(ukHiddenFile, 'E:\Bao cao Q4.xlsx', _('Ẩn + Hệ thống'), 482133, False);
  A(ukFakeLnk, 'E:\Tai lieu.lnk', _('trùng tên thư mục bị ẩn · chạy cmd.exe'), 1450, True);
  A(ukFakeLnk, 'E:\Anh 2026.lnk', _('trùng tên thư mục bị ẩn · chạy cmd.exe'), 1450, True);
  A(ukAutorun, 'E:\autorun.inf', _('tự chạy khi cắm USB'), 96, True);
  A(ukScript, 'E:\x8k2.vbs', _('script bị ẩn ở gốc ổ'), 23310, True);
  Result.Hidden := 3;
  Result.Fake := 4;
  Result.Infected := True;
end;

procedure TUsbThread.Execute;
begin
  try
    if GetEnvironmentVariable('TFA_DEMO') <> '' then
      R := UsbDemo
    else
      R := UsbCheck(Root);
  except
    on E: Exception do
      Err := E.Message;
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

procedure AddCol(LV: TListView; const Cap: string; W: Integer; Right: Boolean = False);
var
  c: TListColumn;
begin
  c := LV.Columns.Add;
  c.Caption := Cap;
  c.Width := W;
  if Right then
    c.Alignment := taRightJustify;
end;

constructor TUsbFixPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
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
procedure TUsbFixPanel.TakeParked;
var
  pk: TUsbFixPark;
  done: Boolean;
begin
  pk := TUsbFixPark(SvcTake(PARK_USBFIXPANEL));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    FThread := TUsbThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  ShowResult;
  if FThread <> nil then
  begin
    BtnCheck.Enabled := False;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TUsbFixPanel.Destroy;
var
  pk: TUsbFixPark;
begin
  if SvcRebuilding then
  begin
    pk := TUsbFixPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.R := FR;
    SvcPark(PARK_USBFIXPANEL, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TUsbFixPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TUsbFixPanel.BuildUI;
var
  lb: TLabel;
begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  lb := TLabel.Create(Self);
  lb.Parent := Bar1;
  lb.Caption := _('USB / thẻ nhớ / thư mục');
  lb.Tag := 1;
  CbPath := TComboBox.Create(Self);
  CbPath.Parent := Bar1;
  CbPath.Style := csDropDown;
  CbPath.TextHint := _('Chọn ổ USB hoặc gõ đường dẫn');
  BtnBrowse := MkBtn(Bar1, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.Hint := _('Chọn thư mục…');
  BtnBrowse.Width := S(34);
  BtnCheck := MkBtn(Bar1, bkPrimary, _('Kiểm tra'), 'scan-search', @CheckClick);
  BtnCheck.Hint := _('Chỉ đọc: tìm thư mục / file bị ẩn, shortcut giả, autorun.inf, script lạ – chưa thay đổi gì');

  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.Align := alTop;
  LblInfo.Top := S(46);
  LblInfo.WordWrap := True;
  LblInfo.AutoSize := True;
  LblInfo.ShowAccelChar := False;
  LblInfo.BorderSpacing.Left := S(12);
  LblInfo.BorderSpacing.Right := S(12);
  LblInfo.BorderSpacing.Bottom := S(6);

  LblNote := TLabel.Create(Self);
  LblNote.Parent := Self;
  LblNote.Align := alBottom;
  LblNote.WordWrap := True;
  LblNote.AutoSize := True;
  LblNote.ShowAccelChar := False;
  LblNote.BorderSpacing.Around := S(10);
  LblNote.Font.Color := ClrMuted;
  LblNote.Caption := _('tFolderAudit không phải phần mềm diệt virus: công cụ này chỉ trả lại file bị ẩn và cách ly shortcut giả / autorun / script lạ (chuyển vào thư mục cách ly, không xoá thẳng – hoàn tác được). Sau đó hãy quét USB bằng Windows Security hoặc phần mềm diệt virus. Mục được tích sẵn là mục nên cách ly.');

  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alBottom;
  Bar2.Height := S(44);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  BtnUnhide := MkBtn(Bar2, bkPrimary, _('Khôi phục file bị ẩn'), 'eye', @UnhideClick);
  BtnUnhide.Hint := _('Bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc của mọi thư mục, file bị ẩn (như attrib -h -s -r /s /d) – hoàn tác được');
  BtnUnhide.SetBounds(S(10), S(7), BtnUnhide.Width, S(30));
  BtnQuar := MkBtn(Bar2, bkLight, _('Cách ly mục đã chọn…'), 'archive', @QuarClick);
  BtnQuar.Hint := _('Chuyển shortcut giả / autorun.inf / script đã tích vào thư mục cách ly (đổi đuôi .quarantine) – không xoá thẳng');
  BtnQuar.SetBounds(BtnUnhide.Left + BtnUnhide.Width + S(8), S(7), BtnQuar.Width, S(30));
  BtnUndo := MkBtn(Bar2, bkLight, _('Hoàn tác lần trước'), 'undo-2', @UndoClick);
  BtnUndo.SetBounds(BtnQuar.Left + BtnQuar.Width + S(8), S(7), BtnUndo.Width, S(30));
  BtnDefender := MkBtn(Bar2, bkLight, _('Mở Windows Security'), 'shield-check', @DefenderClick);
  BtnDefender.SetBounds(BtnUndo.Left + BtnUndo.Width + S(8), S(7), BtnDefender.Width, S(30));
  {$IFNDEF WINDOWS}
  BtnDefender.Visible := False;
  {$ENDIF}

  Lv := TListView.Create(Self);
  Lv.Parent := Self;
  Lv.Align := alClient;
  Lv.ViewStyle := vsReport;
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.Checkboxes := True;
  Lv.BorderStyle := bsNone;
  AddCol(Lv, _('Loại'), S(210));
  AddCol(Lv, _('Đường dẫn'), S(440));
  AddCol(Lv, _('Dung lượng'), S(100), True);
  AddCol(Lv, _('Ghi chú'), S(340));
  FillDrives;
end;

procedure TUsbFixPanel.LayoutBar(Sender: TObject);
var
  y, x, i: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  y := (Bar1.Height - S(30)) div 2;
  x := S(12);
  for i := 0 to Bar1.ControlCount - 1 do
    if (Bar1.Controls[i] is TLabel) and (Bar1.Controls[i].Tag = 1) then
    begin
      Bar1.Controls[i].SetBounds(x, y + S(6), S(190), S(20));
      x := x + S(192);
    end;
  BtnCheck.SetBounds(Bar1.Width - S(10) - BtnCheck.Width, y, BtnCheck.Width, S(30));
  BtnBrowse.SetBounds(BtnCheck.Left - S(8) - BtnBrowse.Width, y, BtnBrowse.Width, S(30));
  CbPath.SetBounds(x, y + S(1), Max(S(160), BtnBrowse.Left - x - S(6)), S(28));
end;

procedure TUsbFixPanel.FillDrives;
var
  d: string;
  keep: string;
begin
  keep := CbPath.Text;
  CbPath.Items.Clear;
  for d in UsbRemovableDrives do
    CbPath.Items.Add(d);
  if (keep = '') and (CbPath.Items.Count > 0) then
    CbPath.ItemIndex := 0
  else
    CbPath.Text := keep;
end;

procedure TUsbFixPanel.SetPath(const P: string);
begin
  CbPath.Text := P;
end;

procedure TUsbFixPanel.CheckNow;
begin
  CheckClick(nil);
end;

procedure TUsbFixPanel.Activated;
begin
  if FThread = nil then
    FillDrives;
end;

procedure TUsbFixPanel.BrowseClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn USB / thư mục cần kiểm tra');
    if DirectoryExists(CbPath.Text) then
      d.InitialDir := CbPath.Text;
    if d.Execute then
      CbPath.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TUsbFixPanel.CheckClick(Sender: TObject);
var
  p: string;
begin
  if FThread <> nil then
    Exit;
  p := Trim(CbPath.Text);
  if (GetEnvironmentVariable('TFA_DEMO') = '') and not DirectoryExists(p) then
  begin
    MessageDlg(AppName, _('Chọn ổ USB hoặc thư mục cần kiểm tra.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TUsbThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Root := p;
  FThread.OnTerminate := @ThreadDone;
  BtnCheck.Enabled := False;
  LblInfo.Font.Color := ClrText;
  LblInfo.Caption := Format(_('Đang kiểm tra %s…'), [p]);
  FThread.Start;
end;

procedure TUsbFixPanel.ThreadDone(Sender: TObject);
begin
  FR := FThread.R;
  if FThread.Err <> '' then
    FR.Root := '';
  FOld := FThread;
  FThread := nil;
  BtnCheck.Enabled := True;
  ShowResult;
  if (FOld <> nil) and (FOld.Err <> '') then
    LblInfo.Caption := FOld.Err;
end;

procedure TUsbFixPanel.ShowResult;
var
  it: TUsbFinding;
  li: TListItem;
begin
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    for it in FR.Items do
    begin
      li := Lv.Items.Add;
      li.Caption := UsbKindName(it.Kind);
      li.SubItems.Add(it.Path);
      li.SubItems.Add(IfThen(it.Kind in [ukHiddenDir], '', FmtSize(it.Size)));
      li.SubItems.Add(it.Detail);
      li.Checked := it.Selected;
    end;
  finally
    Lv.Items.EndUpdate;
  end;
  if FR.Root = '' then
  begin
    LblInfo.Font.Color := ClrMuted;
    LblInfo.Caption := _('Cắm USB / thẻ nhớ bị "virus shortcut" (file biến mất, chỉ còn shortcut), chọn ổ rồi bấm Kiểm tra. Kiểm tra chỉ đọc – chưa thay đổi gì.');
  end
  else if Length(FR.Items) = 0 then
  begin
    LblInfo.Font.Color := ClrOk;
    LblInfo.Caption := Format(_('✔ %s: không thấy file bị ẩn, shortcut giả hay autorun.'), [FR.Root]);
  end
  else
  begin
    if FR.Infected then
      LblInfo.Font.Color := ClrDanger
    else
      LblInfo.Font.Color := ClrWarn;
    LblInfo.Caption := Format(_('%s: %d mục bị ẩn · %d shortcut giả / autorun / script.'), [FR.Root, FR.Hidden, FR.Fake]) +
      IfThen(FR.Infected, ' ' + _('⚠ Có dấu hiệu virus shortcut – bấm Khôi phục file bị ẩn, cách ly mục đã tích, rồi quét USB bằng Windows Security.'), '');
  end;
  BtnUnhide.Enabled := FR.Hidden > 0;
  BtnQuar.Enabled := FR.Fake > 0;
  BtnUndo.Enabled := FileExists(FSettings.VStr('usbfix.lastlog', ''));
end;

procedure TUsbFixPanel.SyncChecks;
var
  i: Integer;
begin
  for i := 0 to Min(Lv.Items.Count, Length(FR.Items)) - 1 do
    FR.Items[i].Selected := Lv.Items[i].Checked;
end;

procedure TUsbFixPanel.UnhideClick(Sender: TObject);
var
  n: Integer;
  log, err: string;
begin
  if FR.Hidden = 0 then
    Exit;
  if MessageDlg(_('Khôi phục file bị ẩn'), Format(_('Bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc của %d mục trên %s?%sGhi nhật ký để hoàn tác.'),
    [FR.Hidden, FR.Root, LineEnding + LineEnding]), mtConfirmation, [mbYes, mbCancel], 0, mbYes) <> mrYes then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    n := UsbUnhide(FR, log, err);
  finally
    Screen.Cursor := crDefault;
  end;
  FSettings.SetV('usbfix.lastlog', log);
  MessageDlg(AppName, Format(_('Đã hiện lại %d mục.'), [n]) + IfThen(err <> '', LineEnding + err, ''), mtInformation, [mbOK], 0);
  CheckClick(nil);
end;

procedure TUsbFixPanel.QuarClick(Sender: TObject);
var
  n, cnt: Integer;
  it: TUsbFinding;
  log, err: string;
begin
  SyncChecks;
  cnt := 0;
  for it in FR.Items do
    if it.Selected and (it.Kind in [ukFakeLnk, ukAutorun, ukScript]) then
      Inc(cnt);
  if cnt = 0 then
  begin
    MessageDlg(AppName, _('Tích chọn shortcut giả / autorun.inf / script cần cách ly ở danh sách.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Cách ly'), Format(_('Chuyển %d mục đã tích vào thư mục cách ly?%s%s%sKhông xoá thẳng – hoàn tác được.'),
    [cnt, LineEnding, UsbLogDir, LineEnding + LineEnding]), mtConfirmation, [mbYes, mbCancel], 0, mbYes) <> mrYes then
    Exit;
  n := UsbQuarantine(FR, log, err);
  FSettings.SetV('usbfix.lastlog', log);
  MessageDlg(AppName, Format(_('Đã cách ly %d mục.'), [n]) + IfThen(err <> '', LineEnding + err, ''), mtInformation, [mbOK], 0);
  CheckClick(nil);
end;

procedure TUsbFixPanel.UndoClick(Sender: TObject);
var
  log, err: string;
  n: Integer;
begin
  log := FSettings.VStr('usbfix.lastlog', '');
  if not FileExists(log) then
    Exit;
  if MessageDlg(_('Hoàn tác'), Format(_('Hoàn tác lần sửa gần nhất (%s)?'), [ExtractFileName(log)]), mtConfirmation,
    [mbYes, mbCancel], 0, mbYes) <> mrYes then
    Exit;
  n := UsbUndo(log, err);
  if n > 0 then
    RenameFile(log, log + '.undone');
  FSettings.SetV('usbfix.lastlog', '');
  MessageDlg(AppName, Format(_('Đã hoàn tác %d mục.'), [n]) + IfThen(err <> '', LineEnding + err, ''), mtInformation, [mbOK], 0);
  if DirectoryExists(Trim(CbPath.Text)) then
    CheckClick(nil)
  else
    ShowResult;
end;

procedure TUsbFixPanel.DefenderClick(Sender: TObject);
begin
  OpenURL('windowsdefender://threat');
end;

end.
