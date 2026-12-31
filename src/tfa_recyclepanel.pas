{ tFolderAudit – thẻ Ổ đĩa › Thùng rác: dung lượng theo ổ & người dùng, danh sách mục (tên, chỗ cũ, ngày xoá, cỡ),
  lọc theo tuổi, Khôi phục, Xoá vĩnh viễn, Làm trống Thùng rác… (hỏi xác nhận: ổ, của ai, bao nhiêu mục / GB – không hoàn tác).
  PRO: mọi người dùng, máy chủ / NAS, chỉ xoá mục cũ hơn N ngày, lịch. Lõi: tfa_recycle. }
unit tfa_recyclepanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Menus, Types,
  tfa_profiles, tfa_ui, tfa_recycle;

type
  TRecycleThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Opt: TRecycleOpt;
    R: TRecycleResult;
  end;

  TRecyclePanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FR: TRecycleResult;
    FRows: array of Integer;     // chỉ số mục đang hiện (sau lọc)
    FThread, FOld: TRecycleThread;
    FDone: Boolean;
    Bar1, Bar2: TPanel;
    BtnRun, BtnEmpty, BtnRestore, BtnDelete, BtnSched, BtnCk: TTfaButton;
    ChkAll: TCheckBox;
    EdExtra: TEdit;
    CbAge: TComboBox;
    LblInfo, LblList: TLabel;
    LvBins, LvItems: TListView;
    FOnSchedule: TNotifyEvent;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure EmptyClick(Sender: TObject);
    procedure RestoreClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure CkClick(Sender: TObject);
    procedure AllClick(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure BinSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ShowBins;
    procedure ShowItems;
    function AgeDays: Integer;
    function SelBin: Integer;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    property OnSchedule: TNotifyEvent read FOnSchedule write FOnSchedule;
  end;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_brand, tfa_kitlink, tfa_services;

type
  { giữ lần đọc Thùng rác đang chạy + kết quả đang xem khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TRecyclePark = class(TSvcThreadPark)
    R: TRecycleResult;
    WasDone: Boolean;
  end;

const
  PARK_RECYCLEPANEL = 'recyclepanel';  {noi18n}


procedure TRecycleThread.Execute;
begin
  try
    if GetEnvironmentVariable('TFA_DEMO') <> '' then
      R := RecycleDemo
    else
      R := RecycleScan(Opt);
  except
    on E: Exception do
      R.Note := E.Message;
  end;
end;

function MkLv(AOwner: TComponent; AParent: TWinControl): TListView;
begin
  Result := TListView.Create(AOwner);
  Result.Parent := AParent;
  Result.ViewStyle := vsReport;
  Result.ReadOnly := True;
  Result.RowSelect := True;
  Result.BorderStyle := bsNone;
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

constructor TRecyclePanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  BuildUI;
  ShowBins;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận việc đang chạy / kết quả đang xem }
procedure TRecyclePanel.TakeParked;
var
  pk: TRecyclePark;
  done: Boolean;
begin
  pk := TRecyclePark(SvcTake(PARK_RECYCLEPANEL));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    FDone := pk.WasDone;
    FThread := TRecycleThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  ShowBins;
  if FThread <> nil then
  begin
    BtnRun.Enabled := False;
    BtnEmpty.Enabled := False;
    LblInfo.Caption := _('Đang đọc Thùng rác…');
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TRecyclePanel.Destroy;
var
  pk: TRecyclePark;
begin
  if SvcRebuilding then
  begin
    pk := TRecyclePark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.R := FR;
    pk.WasDone := FDone;
    SvcPark(PARK_RECYCLEPANEL, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TRecyclePanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TRecyclePanel.BuildUI;
var
  sp: TSplitter;
  lb: TLabel;
begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  BtnRun := MkBtn(Bar1, bkLight, _('Đọc lại'), 'refresh-cw', @RunClick);
  ChkAll := TCheckBox.Create(Self);
  ChkAll.Parent := Bar1;
  ChkAll.Caption := _('Mọi người dùng') + ProSuffix;
  ChkAll.Hint := _('Cả Thùng rác của các tài khoản khác trên máy – cần Quyền quản trị');
  ChkAll.ShowHint := True;
  ChkAll.OnChange := @AllClick;
  EdExtra := TEdit.Create(Self);
  EdExtra.Parent := Bar1;
  EdExtra.TextHint := _('Máy chủ / NAS: \\fs01\Data; /volume1/share (PRO)');
  EdExtra.Hint := _('Thùng rác cục bộ của máy chủ (qua \\máy\X$) hoặc Thùng rác của thư mục chia sẻ NAS (#recycle, @Recycle, .recycle). Xoá qua mạng SMB không vào Thùng rác.');
  EdExtra.ShowHint := True;
  EdExtra.Text := FSettings.VStr('recycle.extra', '');
  BtnSched := MkBtn(Bar1, bkLight, _('Đặt lịch…'), 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Lịch "Làm trống Thùng rác": tự xoá mục đã nằm trong Thùng rác lâu hơn N ngày (PRO)');
  BtnEmpty := MkBtn(Bar1, bkPrimary, _('Làm trống Thùng rác…'), 'trash-2', @EmptyClick);
  BtnCk := MkBtn(Bar1, bkLight, _('Dọn rác khác…'), 'eraser', @CkClick);
  BtnCk.Hint := _('Mở tCleanKit: dọn file tạm, cache trình duyệt, Windows Update, Zalo, cache AI & lập trình – xem trước, cách ly, hoàn tác');
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.Align := alTop;
  LblInfo.Top := S(46);
  LblInfo.ShowAccelChar := False;
  LblInfo.BorderSpacing.Left := S(12);
  LblInfo.BorderSpacing.Bottom := S(4);
  LblInfo.Font.Color := ClrText;

  LvBins := MkLv(Self, Self);
  LvBins.Top := S(70);
  LvBins.Align := alTop;
  LvBins.Height := S(150);
  AddCol(LvBins, _('Ổ'), S(160));
  AddCol(LvBins, _('Của'), S(240));
  AddCol(LvBins, _('Dung lượng'), S(110), True);
  AddCol(LvBins, _('Số mục'), S(80), True);
  AddCol(LvBins, _('Mục cũ nhất'), S(130), True);
  AddCol(LvBins, _('Loại'), S(220));
  AddCol(LvBins, _('Ghi chú'), S(300));
  LvBins.OnSelectItem := @BinSelect;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alTop;
  sp.Top := LvBins.Top + LvBins.Height + 1;
  sp.Height := S(5);

  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alTop;
  Bar2.Top := sp.Top + S(6);
  Bar2.Height := S(42);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  LblList := TLabel.Create(Self);
  LblList.Parent := Bar2;
  LblList.ShowAccelChar := False;
  LblList.Font.Name := UIFontHead;
  LblList.Font.Style := [fsBold];
  LblList.Font.Color := ClrInk;
  LblList.SetBounds(S(12), S(12), S(360), S(22));
  lb := TLabel.Create(Self);
  lb.Parent := Bar2;
  lb.Caption := _('Đã nằm trong Thùng rác');
  lb.SetBounds(S(380), S(13), S(170), S(20));
  CbAge := TComboBox.Create(Self);
  CbAge.Parent := Bar2;
  CbAge.Style := csDropDownList;
  CbAge.Items.Add(_('mọi mục'));
  CbAge.Items.Add(_('hơn 7 ngày'));
  CbAge.Items.Add(_('hơn 14 ngày'));
  CbAge.Items.Add(_('hơn 30 ngày'));
  CbAge.Items.Add(_('hơn 60 ngày'));
  CbAge.Items.Add(_('hơn 90 ngày'));
  CbAge.ItemIndex := 0;
  CbAge.OnChange := @FilterChange;
  CbAge.SetBounds(S(552), S(8), S(140), S(28));
  BtnRestore := MkBtn(Bar2, bkLight, _('Khôi phục'), 'undo-2', @RestoreClick);
  BtnRestore.Hint := _('Trả mục đang chọn về chỗ cũ (trùng tên thì thêm "(khôi phục N)")');
  BtnRestore.SetBounds(S(704), S(6), BtnRestore.Width, S(30));
  BtnDelete := MkBtn(Bar2, bkLight, _('Xoá vĩnh viễn…'), 'trash-2', @DeleteClick);
  BtnDelete.SetBounds(BtnRestore.Left + BtnRestore.Width + S(8), S(6), BtnDelete.Width, S(30));

  LvItems := MkLv(Self, Self);
  LvItems.Align := alClient;
  LvItems.MultiSelect := True;
  AddCol(LvItems, _('Tên'), S(280));
  AddCol(LvItems, _('Chỗ cũ'), S(420));
  AddCol(LvItems, _('Ngày xoá'), S(140), True);
  AddCol(LvItems, _('Dung lượng'), S(110), True);
  AddCol(LvItems, _('Của'), S(200));
end;

procedure TRecyclePanel.LayoutBar(Sender: TObject);
var
  y, x: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  y := (Bar1.Height - S(30)) div 2;
  BtnRun.SetBounds(S(10), y, BtnRun.Width, S(30));
  x := BtnRun.Left + BtnRun.Width + S(12);
  ChkAll.SetBounds(x, y + S(5), S(200), S(22));
  x := x + S(206);
  BtnEmpty.SetBounds(Bar1.Width - S(10) - BtnEmpty.Width, y, BtnEmpty.Width, S(30));
  BtnSched.SetBounds(BtnEmpty.Left - S(8) - BtnSched.Width, y, BtnSched.Width, S(30));
  BtnCk.SetBounds(BtnSched.Left - S(8) - BtnCk.Width, y, BtnCk.Width, S(30));
  EdExtra.SetBounds(x, y + S(1), Max(S(120), BtnCk.Left - x - S(12)), S(28));
end;

procedure TRecyclePanel.Activated;
begin
  if not FDone and (FThread = nil) then
    RunClick(nil);
end;

procedure TRecyclePanel.AllClick(Sender: TObject);
begin
  if ChkAll.Checked and ChkAll.Focused and not ProAllowed(pfRecycle) then
  begin
    ChkAll.Checked := False;
    ProLockedDlg(pfRecycle);
    Exit;
  end;
  if ChkAll.Focused then
    RunClick(nil);
end;

procedure TRecyclePanel.RunClick(Sender: TObject);
begin
  if FThread <> nil then
    Exit;
  if (Trim(EdExtra.Text) <> '') and not ProAllowed(pfRecycle) then
  begin
    ProLockedDlg(pfRecycle);
    EdExtra.Text := '';
  end;
  FSettings.SetV('recycle.extra', Trim(EdExtra.Text));
  FDone := True;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TRecycleThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Opt := DefaultRecycleOpt;
  FThread.Opt.AllUsers := ChkAll.Checked;
  FThread.Opt.Extra := Trim(EdExtra.Text);
  FThread.OnTerminate := @ThreadDone;
  BtnRun.Enabled := False;
  BtnEmpty.Enabled := False;
  LblInfo.Font.Color := ClrText;
  LblInfo.Caption := _('Đang đọc Thùng rác…');
  FThread.Start;
end;

procedure TRecyclePanel.ThreadDone(Sender: TObject);
begin
  FR := FThread.R;
  FOld := FThread;     // không giải phóng luồng trong OnTerminate của chính nó
  FThread := nil;
  BtnRun.Enabled := True;
  ShowBins;
end;

function TRecyclePanel.SelBin: Integer;
begin
  if (LvBins.Selected <> nil) and (LvBins.Selected.Index <= High(FR.Bins)) then
    Result := LvBins.Selected.Index
  else
    Result := -1;
end;

function TRecyclePanel.AgeDays: Integer;
begin
  case CbAge.ItemIndex of
    1: Result := 7;
    2: Result := 14;
    3: Result := 30;
    4: Result := 60;
    5: Result := 90;
  else
    Result := 0;
  end;
end;

procedure TRecyclePanel.ShowBins;
var
  i: Integer;
  it: TListItem;
  b: TRecycleBin;
begin
  LvBins.Items.BeginUpdate;
  try
    LvBins.Items.Clear;
    for i := 0 to High(FR.Bins) do
    begin
      b := FR.Bins[i];
      it := LvBins.Items.Add;
      it.Caption := b.Volume;
      it.SubItems.Add(b.Owner + IfThen(b.Mine, ' ' + _('(bạn)'), ''));
      it.SubItems.Add(FmtSize(b.Size));
      it.SubItems.Add(FmtInt(b.Count));
      it.SubItems.Add(IfThen(b.Oldest > 0, FmtDateOnly(b.Oldest), ''));
      it.SubItems.Add(RecycleKindName(b.Kind));
      it.SubItems.Add(IfThen(b.Err <> '', b.Err, IfThen(not b.Listed and (b.Count > 0), _('không liệt kê tên mục (riêng tư)'), '')));
    end;
  finally
    LvBins.Items.EndUpdate;
  end;
  if not FDone then
    LblInfo.Caption := ''
  else if Length(FR.Bins) = 0 then
    LblInfo.Caption := _('Thùng rác trống.') + IfThen(FR.Note <> '', '  ' + FR.Note, '')
  else
    LblInfo.Caption := Format(_('Tổng: %s trong %s mục.'), [FmtSize(FR.Total), FmtInt(FR.Count)]) +
      IfThen(FR.Note <> '', '  ' + FR.Note, '');
  BtnEmpty.Enabled := FR.Count > 0;
  ShowItems;
end;

procedure TRecyclePanel.BinSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected then
    ShowItems;
end;

procedure TRecyclePanel.FilterChange(Sender: TObject);
begin
  if (AgeDays > 0) and not ProAllowed(pfRecycle) then
  begin
    CbAge.ItemIndex := 0;
    ProLockedDlg(pfRecycle);
  end;
  ShowItems;
end;

procedure TRecyclePanel.ShowItems;
var
  i, b, days: Integer;
  it: TListItem;
  x: TRecycleItem;
  tot: Int64;
begin
  b := SelBin;
  days := AgeDays;
  FRows := nil;
  tot := 0;
  LvItems.Items.BeginUpdate;
  try
    LvItems.Items.Clear;
    for i := 0 to High(FR.Items) do
    begin
      x := FR.Items[i];
      if (b >= 0) and (x.Bin <> b) then
        Continue;
      if (days > 0) and ((x.Deleted = 0) or (x.Deleted > Now - days)) then
        Continue;
      SetLength(FRows, Length(FRows) + 1);
      FRows[High(FRows)] := i;
      Inc(tot, x.Size);
      it := LvItems.Items.Add;
      it.Caption := x.Name + IfThen(x.IsDir, PathDelim, '');
      it.SubItems.Add(ExtractFileDir(x.OrigPath));
      it.SubItems.Add(IfThen(x.Deleted > 0, FmtDate(x.Deleted), ''));
      it.SubItems.Add(FmtSize(x.Size));
      if x.Bin <= High(FR.Bins) then
        it.SubItems.Add(FR.Bins[x.Bin].Owner)
      else
        it.SubItems.Add('');
    end;
  finally
    LvItems.Items.EndUpdate;
  end;
  if b >= 0 then
    LblList.Caption := Format(_('Mục trong Thùng rác %s: %s · %s'), [FR.Bins[b].Volume, FmtInt(Length(FRows)), FmtSize(tot)])
  else
    LblList.Caption := Format(_('Mục: %s · %s'), [FmtInt(Length(FRows)), FmtSize(tot)]);
  BtnRestore.Enabled := Length(FRows) > 0;
  BtnDelete.Enabled := Length(FRows) > 0;
end;

procedure TRecyclePanel.RestoreClick(Sender: TObject);
var
  i, n, k: Integer;
  np, err, errs: string;
begin
  n := 0;
  errs := '';
  for i := 0 to LvItems.Items.Count - 1 do
    if LvItems.Items[i].Selected and (i <= High(FRows)) then
    begin
      k := FRows[i];
      if RecycleRestore(FR, k, np, err) then
        Inc(n)
      else if errs = '' then
        errs := err;
    end;
  if n = 0 then
  begin
    MessageDlg(AppName, IfThen(errs <> '', errs, _('Chọn mục cần khôi phục ở danh sách.')), mtInformation, [mbOK], 0);
    Exit;
  end;
  MessageDlg(AppName, Format(_('Đã khôi phục %d mục về chỗ cũ.'), [n]) + IfThen(errs <> '', LineEnding + errs, ''),
    mtInformation, [mbOK], 0);
  RunClick(nil);
end;

procedure TRecyclePanel.DeleteClick(Sender: TObject);
var
  i, n: Integer;
  idx: array of Integer;
  tot, freed: Int64;
  err: string;
begin
  idx := nil;
  tot := 0;
  for i := 0 to LvItems.Items.Count - 1 do
    if LvItems.Items[i].Selected and (i <= High(FRows)) then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := FRows[i];
      Inc(tot, FR.Items[FRows[i]].Size);
    end;
  if Length(idx) = 0 then
  begin
    MessageDlg(AppName, _('Chọn mục cần xoá ở danh sách.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Xoá vĩnh viễn'), Format(_('Xoá vĩnh viễn %d mục (%s) khỏi Thùng rác?%sKhông khôi phục được.'),
    [Length(idx), FmtSize(tot), LineEnding + LineEnding]), mtWarning, [mbYes, mbCancel], 0, mbCancel) <> mrYes then
    Exit;
  n := RecycleDeleteItems(FR, idx, freed, err);
  MessageDlg(AppName, Format(_('Đã xoá vĩnh viễn %d mục, giải phóng %s.'), [n, FmtSize(freed)]) +
    IfThen(err <> '', LineEnding + err, ''), mtInformation, [mbOK], 0);
  RunClick(nil);
end;

procedure TRecyclePanel.EmptyClick(Sender: TObject);
var
  b, days, n, i, cnt: Integer;
  tot, freed: Int64;
  who, err, msg: string;
  others: Boolean;
  bins: array of Integer;
  o: TRecycleOpt;
begin
  b := SelBin;
  days := AgeDays;
  bins := nil;
  if b >= 0 then
  begin
    SetLength(bins, 1);
    bins[0] := b;
  end;
  // đếm sẽ xoá bao nhiêu
  cnt := 0;
  tot := 0;
  others := False;
  if days > 0 then
  begin
    for i := 0 to High(FR.Items) do
      if ((b < 0) or (FR.Items[i].Bin = b)) and (FR.Items[i].Deleted > 0) and (FR.Items[i].Deleted < Now - days) then
      begin
        Inc(cnt);
        Inc(tot, FR.Items[i].Size);
      end;
  end
  else
    for i := 0 to High(FR.Bins) do
      if (b < 0) or (i = b) then
      begin
        Inc(cnt, FR.Bins[i].Count);
        Inc(tot, FR.Bins[i].Size);
      end;
  for i := 0 to High(FR.Bins) do
    if ((b < 0) or (i = b)) and not FR.Bins[i].Mine and (FR.Bins[i].Count > 0) then
      others := True;
  if cnt = 0 then
  begin
    MessageDlg(AppName, _('Không có mục nào để xoá.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if others and not ProAllowed(pfRecycle) then
  begin
    ProLockedDlg(pfRecycle);
    Exit;
  end;
  if b >= 0 then
    who := Format(_('Thùng rác %s của %s'), [FR.Bins[b].Volume, FR.Bins[b].Owner])
  else if others then
    who := _('Thùng rác của MỌI người dùng đã liệt kê ở trên')
  else
    who := _('Thùng rác của bạn trên mọi ổ');
  msg := Format(_('Làm trống %s?'), [who]) + LineEnding + LineEnding +
    Format(_('Xoá vĩnh viễn %s mục (%s)%s.'), [FmtInt(cnt), FmtSize(tot),
    IfThen(days > 0, ' ' + Format(_('đã nằm trong Thùng rác hơn %d ngày'), [days]), '')]) + LineEnding +
    _('Không khôi phục được. Mỗi lần làm trống được ghi vào nhật ký.');
  if MessageDlg(_('Làm trống Thùng rác'), msg, mtWarning, [mbYes, mbCancel], 0, mbCancel) <> mrYes then
    Exit;
  if others and (MessageDlg(_('Làm trống Thùng rác'), _('Thao tác này xoá cả dữ liệu người khác đã bỏ vào Thùng rác. Tôi hiểu và muốn tiếp tục?'),
    mtWarning, [mbYes, mbCancel], 0, mbCancel) <> mrYes) then
    Exit;
  // Thùng rác của người khác chưa liệt kê mục → đọc lại kèm mục rồi xoá
  if others then
  begin
    o := DefaultRecycleOpt;
    o.AllUsers := ChkAll.Checked;
    o.Others := True;
    o.Extra := Trim(EdExtra.Text);
    FR := RecycleScan(o);
  end;
  Screen.Cursor := crHourGlass;
  try
    n := RecycleEmpty(FR, bins, days, freed, err);
  finally
    Screen.Cursor := crDefault;
  end;
  MessageDlg(AppName, Format(_('Đã làm trống Thùng rác: xoá vĩnh viễn %s mục, giải phóng %s.'), [FmtInt(n), FmtSize(freed)]) +
    IfThen(err <> '', LineEnding + _('Bỏ qua: ') + err, ''), mtInformation, [mbOK], 0);
  RunClick(nil);
end;

procedure TRecyclePanel.CkClick(Sender: TObject);
begin
  OpenCleanKit('clean');
end;

procedure TRecyclePanel.SchedClick(Sender: TObject);
begin
  if not ProAllowed(pfRecycle) then
  begin
    ProLockedDlg(pfRecycle);
    Exit;
  end;
  if Assigned(FOnSchedule) then
    FOnSchedule(Self);
end;

end.
