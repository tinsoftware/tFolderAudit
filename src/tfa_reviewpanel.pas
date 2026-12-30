{ tFolderAudit – Phân quyền › Rà soát quyền định kỳ (Access review). Lõi: tfa_review.
  Lập đợt (đọc quyền thư mục từng nhóm dữ liệu) → gửi người phụ trách (PRO) → nhập file đã điền / đánh dấu tại chỗ →
  thu hồi hàng loạt (PRO, tự sao lưu quyền) → biên bản. }
unit tfa_reviewpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Menus,
  tfa_profiles, tfa_ui, tfa_review;

type
  TReviewRootFunc = function: string of object;
  TReviewTargetsFunc = function: TReviewTargetArray of object;

  TReviewThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Root: string;
    T: TReviewTargetArray;
    Days: Integer;
    Admins: Boolean;
    Ok: Boolean;
    C: TReviewCampaign;
    Err: string;
  end;

  TReviewPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TReviewRootFunc;
    FGetTargets: TReviewTargetsFunc;
    FOnSchedule: TNotifyEvent;
    FC: TReviewCampaign;
    FHas: Boolean;
    FThread, FOld: TReviewThread;
    Bar, Bar2: TPanel;
    CbCamp: TComboBox;
    BtnNew, BtnSend, BtnImport, BtnApply, BtnMinutes, BtnCsv, BtnSched: TTfaButton;
    LblInfo: TLabel;
    Lv: TListView;
    Pop: TPopupMenu;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure LoadCampaigns(const Select: string);
    procedure CampChange(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure ImportClick(Sender: TObject);
    procedure ApplyClick(Sender: TObject);
    procedure MinutesClick(Sender: TObject);
    procedure CsvClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure MarkKeep(Sender: TObject);
    procedure MarkRevoke(Sender: TObject);
    procedure MarkNone(Sender: TObject);
    procedure Mark(D: TReviewDecision);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure ShowResult;
    procedure SaveCur;
    procedure LvDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TReviewRootFunc;
      AGetTargets: TReviewTargetsFunc);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    property OnSchedule: TNotifyEvent read FOnSchedule write FOnSchedule;
  end;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_access, tfa_diskpanel, tfa_services;

type
  { giữ lần lập đợt rà soát đang chạy (đọc quyền) + đợt đang xem khi dựng lại cửa sổ chính – tfa_services }
  TReviewPark = class(TSvcThreadPark)
    CurId: string;
  end;

const
  PARK_REVIEW = 'reviewpanel';  {noi18n}


procedure TReviewThread.Execute;
begin
  try
    Ok := ReviewBuild(Root, T, Days, Admins, C, Err);
  except
    on E: Exception do
    begin
      Ok := False;
      Err := E.Message;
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

constructor TReviewPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings;
  AGetRoot: TReviewRootFunc; AGetTargets: TReviewTargetsFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  FGetTargets := AGetTargets;
  BuildUI;
  LoadCampaigns('');
  TakeParked;
end;

procedure TReviewPanel.TakeParked;
var
  pk: TReviewPark;
  done: Boolean;
begin
  pk := TReviewPark(SvcTake(PARK_REVIEW));
  if pk = nil then
    Exit;
  try
    if pk.CurId <> '' then
      LoadCampaigns(pk.CurId);
    FThread := TReviewThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if FThread <> nil then
  begin
    LblInfo.Caption := Format(_('Đang đọc quyền của %d thư mục…'), [Length(FThread.T)]);
    ShowResult;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TReviewPanel.Destroy;
var
  pk: TReviewPark;
begin
  if SvcRebuilding then
  begin
    pk := TReviewPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if FHas then
      pk.CurId := FC.Id;
    SvcPark(PARK_REVIEW, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TReviewPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TReviewPanel.BuildUI;
var
  mi: TMenuItem;
begin
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := S(44);
  Bar.BevelOuter := bvNone;
  Bar.Color := clWhite;
  Bar.OnResize := @LayoutBar;
  BtnNew := MkBtn(Bar, bkPrimary, _('Lập đợt rà soát'), 'clipboard-check', @NewClick);
  BtnNew.Hint := _('Đọc quyền thư mục của từng nhóm dữ liệu (không có nhóm: các thư mục con cấp 1) – danh sách ai đang có quyền');
  CbCamp := TComboBox.Create(Self);
  CbCamp.Parent := Bar;
  CbCamp.Style := csDropDownList;
  CbCamp.OnChange := @CampChange;
  BtnSend := MkBtn(Bar, bkLight, _('Gửi người phụ trách…') + ProSuffix, 'send', @SendClick);
  BtnSend.Hint := _('Gửi mỗi nhóm dữ liệu cho người nhận của nhóm (Cài đặt › Email & cảnh báo) kèm file CSV để điền GIỮ / THU HỒI');
  BtnImport := MkBtn(Bar, bkLight, _('Nhập file đã điền…'), 'folder-input', @ImportClick);
  BtnSched := MkBtn(Bar, bkLight, _('Lịch rà soát…') + ProSuffix, 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Tự lập đợt mới và gửi người phụ trách mỗi quý');

  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alTop;
  Bar2.Top := S(46);
  Bar2.Height := S(44);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  Bar2.OnResize := @LayoutBar;
  BtnApply := MkBtn(Bar2, bkWarn, _('Thu hồi các mục THU HỒI…') + ProSuffix, 'user-x', @ApplyClick);
  BtnApply.Hint := _('Gỡ quyền ghi trực tiếp của các tài khoản được đánh dấu THU HỒI (tự sao lưu quyền trước)');
  BtnMinutes := MkBtn(Bar2, bkLight, _('Biên bản…'), 'file-text', @MinutesClick);
  BtnCsv := MkBtn(Bar2, bkLight, _('Xuất CSV…'), 'sheet', @CsvClick);
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Bar2;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  LblInfo.Font.Color := ClrText;

  Pop := TPopupMenu.Create(Self);
  mi := TMenuItem.Create(Pop);
  mi.Caption := _('GIỮ quyền');
  mi.OnClick := @MarkKeep;
  Pop.Items.Add(mi);
  mi := TMenuItem.Create(Pop);
  mi.Caption := _('THU HỒI quyền');
  mi.OnClick := @MarkRevoke;
  Pop.Items.Add(mi);
  mi := TMenuItem.Create(Pop);
  mi.Caption := _('Chưa quyết định');
  mi.OnClick := @MarkNone;
  Pop.Items.Add(mi);

  Lv := TListView.Create(Self);
  Lv.Parent := Self;
  Lv.Align := alClient;
  Lv.ViewStyle := vsReport;
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.MultiSelect := True;
  Lv.BorderStyle := bsNone;
  Lv.PopupMenu := Pop;
  Lv.OnCustomDrawSubItem := @LvDraw;
  with Lv.Columns.Add do begin Caption := 'ID'; Width := S(50); Alignment := taRightJustify; end;
  with Lv.Columns.Add do begin Caption := _('Nhóm dữ liệu'); Width := S(170); end;
  with Lv.Columns.Add do begin Caption := _('Tài khoản'); Width := S(220); end;
  with Lv.Columns.Add do begin Caption := _('Họ tên'); Width := S(170); end;
  with Lv.Columns.Add do begin Caption := _('Loại'); Width := S(110); end;
  with Lv.Columns.Add do begin Caption := _('Quyền'); Width := S(110); end;
  with Lv.Columns.Add do begin Caption := _('Nguồn quyền'); Width := S(150); end;
  with Lv.Columns.Add do begin Caption := _('Quyết định'); Width := S(90); end;
  with Lv.Columns.Add do begin Caption := _('Thực hiện'); Width := S(200); end;
  with Lv.Columns.Add do begin Caption := _('Ghi chú'); Width := S(220); end;
end;

procedure TReviewPanel.LayoutBar(Sender: TObject);
var
  y, x: Integer;
begin
  y := (S(44) - S(30)) div 2;
  x := S(10);
  BtnNew.SetBounds(x, y, BtnNew.Width, S(30));
  Inc(x, BtnNew.Width + S(8));
  CbCamp.SetBounds(x, y + S(2), S(250), S(26));
  Inc(x, CbCamp.Width + S(8));
  BtnSend.SetBounds(x, y, BtnSend.Width, S(30));
  Inc(x, BtnSend.Width + S(8));
  BtnImport.SetBounds(x, y, BtnImport.Width, S(30));
  Inc(x, BtnImport.Width + S(8));
  BtnSched.SetBounds(x, y, BtnSched.Width, S(30));
  x := S(10);
  BtnApply.SetBounds(x, y, BtnApply.Width, S(30));
  Inc(x, BtnApply.Width + S(8));
  BtnMinutes.SetBounds(x, y, BtnMinutes.Width, S(30));
  Inc(x, BtnMinutes.Width + S(8));
  BtnCsv.SetBounds(x, y, BtnCsv.Width, S(30));
  Inc(x, BtnCsv.Width + S(12));
  LblInfo.SetBounds(x, 0, Max(S(50), Bar2.Width - x - S(10)), Bar2.Height);
end;

procedure TReviewPanel.Activated;
begin
  if CbCamp.Items.Count = 0 then
    LoadCampaigns('');
end;

procedure TReviewPanel.LoadCampaigns(const Select: string);
var
  l: TStringArray;
  i: Integer;
begin
  l := ReviewList;
  CbCamp.Items.BeginUpdate;
  try
    CbCamp.Items.Clear;
    for i := 0 to High(l) do
      CbCamp.Items.Add(l[i]);
  finally
    CbCamp.Items.EndUpdate;
  end;
  if CbCamp.Items.Count > 0 then
  begin
    i := CbCamp.Items.IndexOf(Select);
    CbCamp.ItemIndex := Max(0, i);
    CampChange(nil);
  end
  else
  begin
    FHas := False;
    ShowResult;
  end;
end;

procedure TReviewPanel.CampChange(Sender: TObject);
var
  e: string;
begin
  FHas := (CbCamp.ItemIndex >= 0) and ReviewLoad(CbCamp.Items[CbCamp.ItemIndex], FC, e);
  ShowResult;
end;

procedure TReviewPanel.SaveCur;
var
  e: string;
begin
  if FHas and not ReviewSave(FC, e) then
    MessageDlg(e, mtError, [mbOK], 0);
end;

procedure TReviewPanel.ShowResult;
var
  i, keep, rev, pend, appl: Integer;
  it: TListItem;
begin
  BtnSend.Enabled := FHas and (FThread = nil);
  BtnImport.Enabled := FHas;
  BtnApply.Enabled := FHas;
  BtnMinutes.Enabled := FHas;
  BtnCsv.Enabled := FHas;
  BtnNew.Enabled := FThread = nil;
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    if not FHas then
    begin
      if FThread = nil then
        LblInfo.Caption := _('Chưa có đợt rà soát. Bấm Lập đợt rà soát – nên làm mỗi quý (ISO 27001 A.5.18).');
      Exit;
    end;
    for i := 0 to High(FC.Items) do
      with FC.Items[i] do
      begin
        it := Lv.Items.Add;
        it.Caption := IntToStr(Id);
        it.SubItems.Add(Group);
        it.SubItems.Add(Account);
        it.SubItems.Add(Display);
        if Orphan then
          it.SubItems.Add(_('không xác định'))
        else if IsGroup then
          it.SubItems.Add(_('nhóm'))
        else if Disabled then
          it.SubItems.Add(_('đã vô hiệu hoá'))
        else
          it.SubItems.Add(_('người dùng'));
        it.SubItems.Add(AccessLevelName(Level));
        it.SubItems.Add(IfThen(Explicit, _('cấp trực tiếp'), _('kế thừa')) + IfThen(Deny, ' · ' + _('Từ chối')));
        it.SubItems.Add(IfThen(Decision = rdNone, '–', ReviewDecisionName(Decision)));
        if Applied = 'ok' then
          it.SubItems.Add(_('đã thu hồi') + ' ' + FmtDate(AppliedAt))
        else if Copy(Applied, 1, 5) = 'skip:' then
          it.SubItems.Add(Trim(Copy(Applied, 6, MaxInt)))
        else if Copy(Applied, 1, 4) = 'err:' then
          it.SubItems.Add(_('lỗi: ') + Trim(Copy(Applied, 5, MaxInt)))
        else
          it.SubItems.Add('');
        it.SubItems.Add(Note);
        it.Data := Pointer(PtrInt(i));
      end;
  finally
    Lv.Items.EndUpdate;
  end;
  ReviewStats(FC, keep, rev, pend, appl);
  LblInfo.Caption := Format(_('%s · %d mục · giữ %d · thu hồi %d (đã làm %d) · chưa quyết định %d · hạn %s'),
    [FC.Root, Length(FC.Items), keep, rev, appl, pend, FmtDateOnly(FC.Deadline)]) +
    IfThen(FC.Sent <> '', ' · ' + _('đã gửi'));
end;

procedure TReviewPanel.LvDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var
  k: PtrInt;
begin
  DefaultDraw := True;
  Sender.Canvas.Font.Color := ClrText;
  k := PtrInt(Item.Data);
  if not FHas or (k < 0) or (k > High(FC.Items)) then
    Exit;
  if SubItem = 7 then
    case FC.Items[k].Decision of
      rdKeep: Sender.Canvas.Font.Color := ClrOk;
      rdRevoke: Sender.Canvas.Font.Color := ClrDanger;
    end
  else if (SubItem = 3) and (FC.Items[k].Orphan or FC.Items[k].Disabled) then
    Sender.Canvas.Font.Color := ClrWarn;
end;

procedure TReviewPanel.NewClick(Sender: TObject);
var
  root, s: string;
  t: TReviewTargetArray;
  days: Integer;
  d: TSelectDirectoryDialog;
begin
  if FThread <> nil then
    Exit;
  root := '';
  if Assigned(FGetRoot) then
    root := FGetRoot();
  t := nil;
  if Assigned(FGetTargets) then
    t := FGetTargets();
  if (root = '') or (Length(t) = 0) then
  begin
    d := TSelectDirectoryDialog.Create(Self);
    try
      d.Title := _('Chọn thư mục dữ liệu chung (mỗi thư mục con = một nhóm cần rà soát)');
      if DirectoryExists(root) then
        d.InitialDir := root;
      if not d.Execute then
        Exit;
      root := d.FileName;
    finally
      d.Free;
    end;
    t := ReviewTargetsFromSpec(root, '');
  end;
  if Length(t) = 0 then
  begin
    MessageDlg(_('Không có thư mục con nào để rà soát.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  s := '14';
  if not InputQuery(_('Lập đợt rà soát'), Format(_('%d thư mục / nhóm dữ liệu dưới %s.%sHạn người phụ trách trả lời (số ngày):'),
    [Length(t), root, LineEnding]), s) then
    Exit;
  days := EnsureRange(StrToIntDef(Trim(s), 14), 1, 180);
  FreeAndNil(FOld);
  FThread := TReviewThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Root := root;
  FThread.T := t;
  FThread.Days := days;
  FThread.Admins := False;
  FThread.OnTerminate := @ThreadDone;
  LblInfo.Caption := Format(_('Đang đọc quyền của %d thư mục…'), [Length(t)]);
  FThread.Start;
  ShowResult;
end;

procedure TReviewPanel.ThreadDone(Sender: TObject);
var
  e: string;
begin
  FOld := FThread;
  FThread := nil;
  if not FOld.Ok then
  begin
    ShowResult;
    MessageDlg(FOld.Err, mtWarning, [mbOK], 0);
    Exit;
  end;
  if not ReviewSave(FOld.C, e) then
  begin
    MessageDlg(e, mtError, [mbOK], 0);
    Exit;
  end;
  LoadCampaigns(FOld.C.Id);
end;

procedure TReviewPanel.Mark(D: TReviewDecision);
var
  i: Integer;
  k: PtrInt;
begin
  if not FHas then
    Exit;
  for i := 0 to Lv.Items.Count - 1 do
    if Lv.Items[i].Selected then
    begin
      k := PtrInt(Lv.Items[i].Data);
      if (k < 0) or (k > High(FC.Items)) or (FC.Items[k].Applied = 'ok') then
        Continue;
      FC.Items[k].Decision := D;
      FC.Items[k].DecidedBy := CurrentUserName;
      FC.Items[k].DecidedAt := Now;
    end;
  SaveCur;
  ShowResult;
end;

procedure TReviewPanel.MarkKeep(Sender: TObject);
begin
  Mark(rdKeep);
end;

procedure TReviewPanel.MarkRevoke(Sender: TObject);
begin
  Mark(rdRevoke);
end;

procedure TReviewPanel.MarkNone(Sender: TObject);
begin
  Mark(rdNone);
end;

procedure TReviewPanel.SendClick(Sender: TObject);
var
  log: TStringList;
  n: Integer;
  e: string;
begin
  if not FHas then
    Exit;
  if not ProAllowed(pfAccessReview) then
  begin
    ProLockedDlg(pfAccessReview);
    Exit;
  end;
  if MessageDlg(_('Gửi người phụ trách'), Format(_('Gửi %d nhóm dữ liệu cho người nhận của từng nhóm (không có thì gửi người nhận chung)?'),
    [Length(ReviewGroups(FC))]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  log := TStringList.Create;
  Screen.Cursor := crHourGlass;
  try
    n := ReviewSendMails(FC, log, e);
    SaveCur;
  finally
    Screen.Cursor := crDefault;
  end;
  try
    if e <> '' then
      MessageDlg(e, mtWarning, [mbOK], 0)
    else
      MessageDlg(Format(_('Đã gửi %d thư.'), [n]) + LineEnding + LineEnding + log.Text, mtInformation, [mbOK], 0);
  finally
    log.Free;
  end;
  ShowResult;
end;

procedure TReviewPanel.ImportClick(Sender: TObject);
var
  d: TOpenDialog;
  n, i: Integer;
  e, msg: string;
begin
  if not FHas then
    Exit;
  d := TOpenDialog.Create(Self);
  try
    d.Title := _('Nhập file CSV người phụ trách đã điền');
    d.Filter := _('CSV (Excel)|*.csv;*.txt|Mọi file|*.*');
    d.Options := d.Options + [ofAllowMultiSelect, ofFileMustExist];
    if not d.Execute then
      Exit;
    msg := '';
    for i := 0 to d.Files.Count - 1 do
    begin
      if ReviewImportCsv(FC, d.Files[i], ExtractFileName(d.Files[i]), n, e) then
        msg := msg + Format(_('%s: %d quyết định'), [ExtractFileName(d.Files[i]), n]) + IfThen(e <> '', ' – ' + e) + LineEnding
      else
        msg := msg + ExtractFileName(d.Files[i]) + ': ' + e + LineEnding;
    end;
  finally
    d.Free;
  end;
  SaveCur;
  ShowResult;
  MessageDlg(msg, mtInformation, [mbOK], 0);
end;

procedure TReviewPanel.ApplyClick(Sender: TObject);
var
  keep, rev, pend, appl, ok, fail: Integer;
  log: TStringList;
begin
  if not FHas then
    Exit;
  if not ProAllowed(pfAccessReview) then
  begin
    ProLockedDlg(pfAccessReview);
    Exit;
  end;
  ReviewStats(FC, keep, rev, pend, appl);
  if rev - appl <= 0 then
  begin
    MessageDlg(_('Không có mục THU HỒI nào chờ thực hiện.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Thu hồi quyền'), Format(_('Gỡ quyền của %d mục THU HỒI? Quyền thư mục được sao lưu trước – khôi phục ở Phân quyền › Sao lưu & sửa quyền.'),
    [rev - appl]), mtWarning, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  log := TStringList.Create;
  Screen.Cursor := crHourGlass;
  try
    ReviewApply(FC, log, ok, fail);
    SaveCur;
  finally
    Screen.Cursor := crDefault;
  end;
  ShowResult;
  try
    if fail = 0 then
      MessageDlg(Format(_('Đã thu hồi %d · không làm được %d'), [ok, fail]) + LineEnding + LineEnding + log.Text,
        mtInformation, [mbOK], 0)
    else
      MessageDlg(Format(_('Đã thu hồi %d · không làm được %d'), [ok, fail]) + LineEnding + LineEnding + log.Text,
        mtWarning, [mbOK], 0);
  finally
    log.Free;
  end;
end;

procedure TReviewPanel.MinutesClick(Sender: TObject);
var
  fn: string;
begin
  if not FHas or not AskSave(Self, FSettings, _('Biên bản rà soát quyền'), _('Trang HTML|*.html'), 'html',
    _('BienBan_RaSoatQuyen') + '_' + FC.Id, fn) then
    Exit;
  ReviewWriteMinutes(FC, fn);
  ShellOpen(fn);
end;

procedure TReviewPanel.CsvClick(Sender: TObject);
var
  fn: string;
begin
  if not FHas or not AskSave(Self, FSettings, _('Xuất danh sách rà soát quyền'), _('CSV (Excel)|*.csv'), 'csv',
    _('RaSoatQuyen') + '_' + FC.Id, fn) then
    Exit;
  ReviewWriteCsv(FC, '', fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
end;

procedure TReviewPanel.SchedClick(Sender: TObject);
begin
  if not ProAllowed(pfAccessReview) then
  begin
    ProLockedDlg(pfAccessReview);
    Exit;
  end;
  if Assigned(FOnSchedule) then
    FOnSchedule(Self);
end;

end.
