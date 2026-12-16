{ tFolderAudit – Cài đặt › Lịch & tác vụ (PRO): mọi lịch của app ở một nơi – quét dung lượng, kiểm tra quyền,
  dung lượng + phân quyền, kiểm tra SHA-256, sao chép, sắp xếp – kèm nhật ký từng lần chạy.
  Lõi: tfa_jobs (sổ lịch jobs.ini, Task Scheduler / crontab, chạy, nhật ký). Hộp thoại sửa lịch theo mẫu tGKIT:
  thanh đầu · nội dung cuộn · chân cố định. }
unit tfa_jobsform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, ComCtrls, Menus, tfa_jobs;

type
  { ngữ cảnh khi tạo lịch mới từ màn hình chính (thư mục đang xem, hồ sơ đang chọn…) }
  TJobContext = record
    Path, SetName, Profile, PermProfile, OutDir: string;
  end;
  TJobContextFn = function: TJobContext of object;

  TJobsPane = class(TPanel)
  private
    Bar: TPanel;
    BtnNew, BtnRun, BtnToggle, BtnEdit, BtnDel, BtnOpen, BtnRefresh: TControl;
    PopNew: TPopupMenu;
    LblInfo: TLabel;
    LvJobs, LvRuns: TListView;
    Timer: TTimer;
    FJobs: TJobArray;
    FCtx: TJobContextFn;
    procedure LayoutBar(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure NewKindClick(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure ToggleClick(Sender: TObject);
    procedure EditClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure JobSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure JobDblClick(Sender: TObject);
    procedure RunDblClick(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure PaneResize(Sender: TObject);
    function Cur: Integer;
    procedure FillRuns;
    function RunningId: string;
  public
    constructor CreatePane(AOwner: TComponent; AParent: TWinControl; Ctx: TJobContextFn);
    procedure Reload;
    procedure Activated;
    { tạo lịch mới loại K (VD nút "Lập lịch" ở Xuất báo cáo, Sao chép, Sắp xếp) – Target = tên tác vụ sao chép / bộ quy tắc }
    procedure NewJob(K: TJobKind; const Target: string = '');
    { đã có lịch loại K cho Target thì mở để sửa, chưa có thì tạo; True khi đã lưu }
    function NewOrEdit(K: TJobKind; const Target: string): Boolean;
  end;

{ hộp thoại sửa lịch; True khi đã lưu }
function EditJob(AOwner: TComponent; var J: TJobDef; IsNew: Boolean): Boolean;

type
  { nút "Lịch chạy" ở thẻ Sao chép / Sắp xếp → Cài đặt › Lịch & tác vụ (màn hình chính gán); True khi đã lưu lịch }
  TJobScheduleHook = function(K: TJobKind; const Target: string): Boolean of object;

var
  JobScheduleHook: TJobScheduleHook = nil;

implementation

uses
  Math, StrUtils, DateUtils, Dialogs, LCLIntf, tfa_accountpick, tfa_ui, tfa_i18n, tfa_brand, tfa_pro, tfa_profiles, tfa_sources,
  tfa_permprof, tfa_copy, tfa_organize, tfa_sys, tfa_guideform;

{ ---------------- hộp thoại sửa lịch ---------------- }

type
  TJobDlg = class(TForm)
  private
    FJob: TJobDef;
    Body: TScrollBox;
    Foot: TPanel;
    EdName, EdTarget, EdTime, EdEvery, EdOut, EdKeep, EdMailTo, EdPass, EdRoot: TEdit;
    EdUser: TComboBox;
    CbKind, CbSet, CbProf, CbFreq, CbMonthDay, CbMail, CbAttach, CbRunAs: TComboBox;
    ChkDay: array[1..7] of TCheckBox;
    ChkPdf, ChkHtml, ChkCsv, ChkXlsx, ChkSec, ChkUnits, ChkEnabled: TCheckBox;
    LblTarget, LblProf, LblSet, LblDays, LblMonth, LblEvery, LblTime, LblUser, LblPass, LblMsg: TLabel;
    BtnTarget: TTfaButton;
    MmCmd: TMemo;
    FBusy: Boolean;
    procedure Changed(Sender: TObject);
    procedure KindChange(Sender: TObject);
    procedure TargetClick(Sender: TObject);
    procedure OutClick(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
    procedure Collect(var J: TJobDef);
    procedure FillProfiles;
    function SchedFromUi: string;
  public
    constructor CreateDlg(AOwner: TComponent; const J: TJobDef; IsNew: Boolean);
  end;

const
  FREQ_KEYS: array[0..4] of string = ('', 'hourly', 'daily', 'weekly', 'monthly');

constructor TJobDlg.CreateDlg(AOwner: TComponent; const J: TJobDef; IsNew: Boolean);
var
  hd: TTfaHeader;
  x0, w, y, d, i, hh, mm, md, h: Integer;
  b: TTfaButton;
  kind, days: string;
  k: TJobKind;

  function Lbl(const Cap: string; X, AY, AW: Integer; Muted: Boolean = False): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Body;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Caption := Cap;
    if Muted then
      Result.Font.Color := ClrMuted;
    Result.SetBounds(X, AY, AW, S(20));
  end;

  function Sec(const Cap: string): TLabel;
  begin
    Inc(y, S(6));
    Result := Lbl(Cap, x0, y, w);
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrPrimary;
    Inc(y, S(26));
  end;

  function Cb(X, AY, AW: Integer; const Items: array of string; Idx: Integer): TComboBox;
  var
    q: Integer;
  begin
    Result := TComboBox.Create(Self);
    Result.Parent := Body;
    Result.Style := csDropDownList;
    for q := 0 to High(Items) do
      Result.Items.Add(Items[q]);
    Result.ItemIndex := Idx;
    Result.SetBounds(X, AY, AW, S(28));
    Result.OnChange := @Changed;
  end;

  function Ed(X, AY, AW: Integer; const V: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Body;
    Result.Text := V;
    Result.SetBounds(X, AY, AW, S(28));
    Result.OnChange := @Changed;
  end;

  function Ck(const Cap: string; X, AY, AW: Integer; V: Boolean): TCheckBox;
  begin
    Result := TCheckBox.Create(Self);
    Result.Parent := Body;
    Result.Caption := Cap;
    Result.Checked := V;
    Result.SetBounds(X, AY, AW, S(24));
    Result.OnClick := @Changed;
  end;

  function Btn(P: TWinControl; const Cap, Ic: string; K: TBtnKind): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := P;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.FitWidth;
    Result.Width := Max(Result.Width, S(100));
  end;

begin
  inherited CreateNew(AOwner, 1);
  FJob := J;
  FBusy := True;
  Caption := IfThen(IsNew, _('Lịch mới'), _('Sửa lịch')) + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(24);
  w := S(680);
  ClientWidth := w + 2 * x0 + S(16);
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.SubTitle := _('Lịch & tác vụ') + ' · ' + ProTag;
  Foot := TPanel.Create(Self);
  Foot.Parent := Self;
  Foot.Align := alBottom;
  Foot.Height := S(64);
  Foot.BevelOuter := bvNone;
  Foot.Color := ClrSoft;
  Body := TScrollBox.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BorderStyle := bsNone;
  Body.Color := clWhite;
  Body.HorzScrollBar.Visible := False;
  Body.VertScrollBar.Tracking := True;

  y := S(16);
  Lbl(_('Tên lịch'), x0, y, S(330));
  Lbl(_('Loại'), x0 + S(350), y, S(330));
  EdName := Ed(x0, y + S(20), S(330), J.Name);
  CbKind := Cb(x0 + S(350), y + S(20), S(330), [], 0);
  for k := Low(TJobKind) to High(TJobKind) do
    CbKind.Items.Add(JobKindName(k));
  CbKind.ItemIndex := Ord(J.Kind);
  CbKind.OnChange := @KindChange;
  Inc(y, S(56));
  ChkEnabled := Ck(_('Đang bật (bỏ chọn = tạm dừng, vẫn chạy tay được)'), x0, y, w, J.Enabled);
  Inc(y, S(30));

  Sec(_('Chạy cái gì'));
  LblTarget := Lbl(_('Thư mục / ổ / chia sẻ mạng'), x0, y, w);
  EdTarget := Ed(x0, y + S(20), w - S(110), J.Target);
  BtnTarget := TTfaButton.Create(Self);
  BtnTarget.Parent := Body;
  BtnTarget.Kind := bkLight;
  BtnTarget.Icon := 'folder-open';
  BtnTarget.Caption := _('Chọn…');
  BtnTarget.SetBounds(x0 + w - S(100), y + S(18), S(100), S(32));
  BtnTarget.OnClick := @TargetClick;
  Inc(y, S(56));
  LblSet := Lbl(_('Hoặc bộ nguồn quét (quét nhiều nguồn)'), x0, y, S(330));
  EdRoot := Ed(x0, y + S(20), S(330), J.Root);
  EdRoot.TextHint := _('để trống = thư mục chứa danh mục');
  LblProf := Lbl(_('Hồ sơ báo cáo'), x0 + S(350), y, S(330));
  CbSet := Cb(x0, y + S(20), S(330), [_('(không – quét thư mục ở trên)')], 0);
  with ListSourceSets do
  try
    for i := 0 to Count - 1 do
      CbSet.Items.Add(Strings[i]);
  finally
    Free;
  end;
  if J.SetName <> '' then
    CbSet.ItemIndex := Max(0, CbSet.Items.IndexOf(J.SetName));
  CbProf := Cb(x0 + S(350), y + S(20), S(330), [], -1);
  Inc(y, S(56));

  Sec(_('Khi nào'));
  ParseSchedule(J.Schedule, kind, hh, mm, md, days);
  Lbl(_('Lặp lại'), x0, y, S(200));
  CbFreq := Cb(x0, y + S(20), S(200), [_('Chỉ chạy tay'), _('Mỗi vài giờ'), _('Hằng ngày'), _('Hằng tuần'),
    _('Hằng tháng')], 0);
  for i := 0 to High(FREQ_KEYS) do
    if FREQ_KEYS[i] = kind then
      CbFreq.ItemIndex := i;
  LblTime := Lbl(_('Giờ'), x0 + S(220), y, S(100));
  EdTime := Ed(x0 + S(220), y + S(20), S(100), Format('%.2d:%.2d', [hh, mm]));
  LblEvery := Lbl(_('Cách (giờ)'), x0 + S(340), y, S(120));
  EdEvery := Ed(x0 + S(340), y + S(20), S(100), IntToStr(IfThen(kind = 'hourly', md, 6)));
  EdEvery.NumbersOnly := True;
  LblMonth := Lbl(_('Ngày trong tháng'), x0 + S(340), y, S(200));
  CbMonthDay := Cb(x0 + S(340), y + S(20), S(200), [], 0);
  for d := 1 to 28 do
    CbMonthDay.Items.Add(IntToStr(d));
  CbMonthDay.Items.Add(_('Ngày cuối tháng'));
  if kind = 'monthly' then
    CbMonthDay.ItemIndex := IfThen(md <= 0, 28, Min(md, 28) - 1);
  Inc(y, S(56));
  LblDays := Lbl(_('Các thứ trong tuần'), x0, y, w);
  Inc(y, S(22));
  for d := 1 to 7 do
  begin
    ChkDay[d] := Ck(DayName(d), x0 + (d - 1) * S(96), y, S(94), (kind = 'weekly') and (Pos(DAY_KEYS[d], days) > 0));
  end;
  if not (kind = 'weekly') then
    ChkDay[1].Checked := True;
  Inc(y, S(30));
  with Lbl(_('Máy tắt đúng giờ hẹn thì chạy bù ngay khi bật lại; một lịch không chạy chồng chính nó, các lịch chờ nhau (không quét hai thư mục cùng lúc).'), x0, y, w, True) do
    Height := S(36);
  Inc(y, S(40));

  Sec(_('Báo cáo'));
  Lbl(_('Lưu vào thư mục (mỗi lần chạy một thư mục con theo ngày giờ)'), x0, y, w);
  EdOut := Ed(x0, y + S(20), w - S(110), J.OutDir);
  b := TTfaButton.Create(Self);
  b.Parent := Body;
  b.Kind := bkLight;
  b.Icon := 'folder-open';
  b.Caption := _('Chọn…');
  b.SetBounds(x0 + w - S(100), y + S(18), S(100), S(32));
  b.OnClick := @OutClick;
  Inc(y, S(56));
  ChkPdf := Ck('PDF', x0, y, S(80), J.Pdf);
  ChkHtml := Ck('HTML', x0 + S(90), y, S(80), J.Html);
  ChkCsv := Ck('CSV', x0 + S(180), y, S(80), J.Csv);
  ChkXlsx := Ck('Excel', x0 + S(270), y, S(90), J.Xlsx);
  ChkSec := Ck(_('kèm báo cáo Bảo mật'), x0 + S(370), y, S(310), J.Sec);
  Inc(y, S(32));
  Lbl(_('Giữ lại (số lần chạy gần nhất, 0 = giữ hết)'), x0, y, S(330));
  EdKeep := Ed(x0 + S(340), y - S(4), S(80), IntToStr(J.Keep));
  EdKeep.NumbersOnly := True;
  Inc(y, S(34));

  Sec(_('Email'));
  Lbl(_('Gửi email sau khi chạy'), x0, y, S(330));
  Lbl(_('Báo cáo trong thư'), x0 + S(350), y, S(330));
  CbMail := Cb(x0, y + S(20), S(330), [_('Không gửi'), _('Luôn gửi báo cáo'), _('Chỉ khi có cảnh báo mới')], J.Mail);
  CbAttach := Cb(x0 + S(350), y + S(20), S(330), [_('Đính kèm (quá cỡ thì ghi đường dẫn)'), _('Chỉ ghi đường dẫn'),
    _('Không nhắc tới file')], J.Attach);
  Inc(y, S(56));
  Lbl(_('Người nhận riêng của lịch này (để trống = theo Cài đặt › Email & cảnh báo)'), x0, y, w);
  EdMailTo := Ed(x0, y + S(20), w, J.MailTo);
  EdMailTo.TextHint := 'it@congty.vn; truongphong@congty.vn';
  Inc(y, S(56));
  ChkUnits := Ck(_('Gửi riêng báo cáo từng nhóm dữ liệu cho người nhận của nhóm (Cài đặt › Người nhận theo nhóm dữ liệu)'),
    x0, y, w, J.MailUnits);
  Inc(y, S(32));

  {$IFDEF WINDOWS}
  Sec(_('Tài khoản chạy (Windows)'));
  CbRunAs := Cb(x0, y, w, [_('Người đang dùng – chỉ chạy khi đã đăng nhập Windows'),
    _('Tài khoản khác / chạy cả khi không đăng nhập (cần mật khẩu)')], IfThen(J.RunAs <> '', 1, 0));
  Inc(y, S(34));
  LblUser := Lbl(_('Tài khoản (VD CONGTY\svc-audit)'), x0, y, S(330));
  LblPass := Lbl(_('Mật khẩu (chỉ đưa cho Windows, không lưu)'), x0 + S(350), y, S(330));
  EdUser := MakeAccountCombo(Self, Body, x0, y + S(20), S(330), _('VD CONGTY\svc-audit'));
  EdUser.Text := IfThen(J.RunAs <> '', J.RunAs, GetEnvironmentVariable('USERDOMAIN') + '\' + GetEnvironmentVariable('USERNAME'));
  EdUser.OnChange := @Changed;
  TAccountPicker.CreatePicker(Self, EdUser, nil, nil);
  EdPass := Ed(x0 + S(350), y + S(20), S(330), '');
  EdPass.PasswordChar := '*';
  Inc(y, S(56));
  with Lbl(_('Quét ổ mạng (\\máy chủ\chia sẻ) khi không ai đăng nhập: dùng tài khoản dịch vụ có quyền đọc các chia sẻ đó.'),
    x0, y, w, True) do
    Height := S(36);
  Inc(y, S(40));
  {$ENDIF}

  Sec(_('Lệnh sẽ chạy'));
  with Lbl(_('Hướng dẫn dòng lệnh'), x0 + w - S(170), y - S(26), S(170)) do
  begin
    Alignment := taRightJustify;
    Font.Color := ClrPrimary;
    Font.Style := [fsUnderline];
    Cursor := crHandPoint;
    OnClick := @GuideClick;
  end;
  MmCmd := TMemo.Create(Self);
  MmCmd.Parent := Body;
  MmCmd.ReadOnly := True;
  MmCmd.WordWrap := True;
  MmCmd.ScrollBars := ssAutoVertical;
  {$IFDEF WINDOWS}MmCmd.Font.Name := 'Consolas';{$ELSE}MmCmd.Font.Name := 'Monospace';{$ENDIF}
  MmCmd.SetBounds(x0, y, w, S(96));
  Inc(y, S(110));
  with TLabel.Create(Self) do
  begin
    Parent := Body;
    Caption := '';
    SetBounds(x0, y, S(10), S(4));
  end;

  // chân cố định
  LblMsg := TLabel.Create(Self);
  LblMsg.Parent := Foot;
  LblMsg.AutoSize := False;
  LblMsg.WordWrap := True;
  LblMsg.ShowAccelChar := False;
  LblMsg.Font.Color := ClrMuted;
  b := Btn(Foot, _('Huỷ'), '', bkLight);
  b.SetBounds(ClientWidth - x0 - b.Width, S(15), b.Width, S(34));
  b.OnClick := @CancelClick;
  i := b.Left;
  b := Btn(Foot, IfThen({$IFDEF WINDOWS}True{$ELSE}False{$ENDIF}, _('Lưu & đặt lịch'), _('Lưu')), 'calendar-clock', bkPrimary);
  b.SetBounds(i - S(10) - b.Width, S(15), b.Width, S(34));
  b.OnClick := @OkClick;
  LblMsg.SetBounds(x0, S(6), b.Left - x0 - S(12), S(52));

  h := hd.Height + y + Foot.Height + S(8);
  ClientHeight := Min(h, Screen.WorkAreaHeight * 85 div 100 - S(40));
  FillProfiles;
  FBusy := False;
  KindChange(nil);
end;

procedure TJobDlg.FillProfiles;
var
  k: TJobKind;
  l: TProfileList;
  i: Integer;
  keep: string;
begin
  k := TJobKind(CbKind.ItemIndex);
  keep := FJob.Profile;
  CbProf.Items.Clear;
  if k = jkRecycle then
  begin
    LblProf.Caption := _('Xoá vĩnh viễn mục đã nằm trong Thùng rác lâu hơn');
    CbProf.Items.Add('14 – ' + _('14 ngày (Thùng rác của tài khoản chạy lịch)'));
    CbProf.Items.Add('30 – ' + _('30 ngày (Thùng rác của tài khoản chạy lịch)'));
    CbProf.Items.Add('60 – ' + _('60 ngày (Thùng rác của tài khoản chạy lịch)'));
    CbProf.Items.Add('30 all – ' + _('30 ngày, mọi người dùng (lịch chạy bằng quyền quản trị)'));
    CbProf.Items.Add('60 all – ' + _('60 ngày, mọi người dùng (lịch chạy bằng quyền quản trị)'));
    CbProf.ItemIndex := 1;
    for i := 0 to CbProf.Items.Count - 1 do
      if (keep <> '') and (Pos(Trim(keep) + ' –', CbProf.Items[i]) = 1) then
        CbProf.ItemIndex := i;
    Exit;
  end;
  if k = jkReview then
  begin
    LblProf.Caption := _('Lập đợt mới mỗi');
    CbProf.Items.Add('3 send – ' + _('3 tháng (mỗi quý) · gửi người phụ trách'));
    CbProf.Items.Add('6 send – ' + _('6 tháng · gửi người phụ trách'));
    CbProf.Items.Add('12 send – ' + _('12 tháng · gửi người phụ trách'));
    CbProf.Items.Add('3 – ' + _('3 tháng · chỉ lập đợt, không gửi'));
    CbProf.ItemIndex := 0;
    for i := 0 to CbProf.Items.Count - 1 do
      if (keep <> '') and (Pos(Trim(keep) + ' –', CbProf.Items[i]) = 1) then
        CbProf.ItemIndex := i;
    Exit;
  end;
  if k = jkGrowth then
  begin
    LblProf.Caption := _('Khoảng thời gian · cảnh báo khi một người thêm quá');
    CbProf.Items.Add('24 20 – ' + _('24 giờ qua · 20 GB'));
    CbProf.Items.Add('24 50 – ' + _('24 giờ qua · 50 GB'));
    CbProf.Items.Add('24 100 – ' + _('24 giờ qua · 100 GB'));
    CbProf.Items.Add('168 200 – ' + _('7 ngày qua · 200 GB'));
    CbProf.ItemIndex := 1;
    for i := 0 to CbProf.Items.Count - 1 do
      if (keep <> '') and (Pos(Trim(keep) + ' –', CbProf.Items[i]) = 1) then
        CbProf.ItemIndex := i;
    Exit;
  end;
  if k = jkPermBackup then
  begin
    LblProf.Caption := _('Sao lưu quyền của');
    CbProf.Items.Add('dirs – ' + _('thư mục (khuyên dùng)'));
    CbProf.Items.Add('files – ' + _('thư mục và file (chậm hơn)'));
    CbProf.ItemIndex := 0;
    if Pos('files', keep) > 0 then
      CbProf.ItemIndex := 1;
    Exit;
  end;
  if k = jkBackup then
  begin
    LblProf.Caption := _('Chính sách giữ lại mỗi chuỗi');
    CbProf.Items.Add('keep:7 – ' + _('7 bản mới nhất'));
    CbProf.Items.Add('keep:14 – ' + _('14 bản mới nhất'));
    CbProf.Items.Add('keep:30 – ' + _('30 bản mới nhất'));
    CbProf.Items.Add('age:30,3 – ' + _('bản trong 30 ngày (tối thiểu 3)'));
    CbProf.Items.Add('age:90,3 – ' + _('bản trong 90 ngày (tối thiểu 3)'));
    CbProf.Items.Add('7d,4w,12m,2y – ' + _('GFS 7 ngày · 4 tuần · 12 tháng · 2 năm'));
    CbProf.ItemIndex := 0;
    for i := 0 to CbProf.Items.Count - 1 do
      if (keep <> '') and (Pos(Trim(Copy(keep + ' ', 1, Pos(' ', keep + ' ') - 1)) + ' ', CbProf.Items[i] + ' ') = 1) then
        CbProf.ItemIndex := i;
    Exit;
  end
  else if k = jkPerm then
  begin
    LblProf.Caption := _('Hồ sơ phân quyền');
    CbProf.Items.Add(_('(mặc định)'));
    PermProfileNames(CbProf.Items);
  end
  else
  begin
    LblProf.Caption := _('Hồ sơ báo cáo');
    l := TProfileList.Create;
    try
      l.LoadAll;
      for i := 0 to l.Count - 1 do
        CbProf.Items.Add(l[i].Name);
    finally
      l.Free;
    end;
  end;
  CbProf.ItemIndex := Max(0, CbProf.Items.IndexOf(keep));
end;

procedure TJobDlg.KindChange(Sender: TObject);
var
  k: TJobKind;
  isScan: Boolean;
  l: TStringList;
  old: string;
begin
  if FBusy then
    Exit;
  k := TJobKind(CbKind.ItemIndex);
  isScan := k in [jkScan, jkScanPerm];
  old := EdTarget.Text;
  case k of
    jkScan, jkScanPerm, jkPerm: LblTarget.Caption := _('Thư mục / ổ / chia sẻ mạng');
    jkBackup: LblTarget.Caption := _('Thư mục chứa bản sao lưu (VD D:\Backup)');
    jkDisk: LblTarget.Caption := _('Mọi ổ cứng của máy này (không cần chọn)');
    jkPermBackup: LblTarget.Caption := _('Thư mục cần sao lưu quyền (ACL)');
    jkTempAccess: LblTarget.Caption := _('Thu hồi mọi quyền tạm thời đã hết hạn (không cần chọn)');
    jkGrowth: LblTarget.Caption := _('Ổ / thư mục cần theo dõi (VD D:\ hoặc \\fs01\Data)');
    jkReview: LblTarget.Caption := _('Thư mục dữ liệu chung – mỗi thư mục con là một nhóm cần rà soát (VD \\fs01\Data)');
    jkCanary: LblTarget.Caption := _('Canh mọi file mồi đã đặt (Bảo mật › Bẫy mã độc tống tiền)');
    jkRecycle: LblTarget.Caption := _('Thêm Thùng rác của máy chủ / NAS (tuỳ chọn, VD \\fs01\Data) – để trống = các ổ của máy này');
    jkVerify: LblTarget.Caption := _('File danh mục SHA-256 (.sha256 / .csv) cần kiểm tra');
    jkCopy: LblTarget.Caption := _('Tác vụ sao chép đã lưu (Công cụ › Sao chép & di chuyển)');
    jkOrganize: LblTarget.Caption := _('Bộ quy tắc sắp xếp đã lưu (Công cụ › Sắp xếp theo quy tắc)');
  end;
  // tác vụ sao chép / bộ quy tắc: gợi ý tên đã lưu
  if (k in [jkCopy, jkOrganize]) and (Sender <> nil) and (old = '') then
  begin
    l := TStringList.Create;
    try
      if k = jkCopy then ListCopyJobs(l) else ListOrgSets(l);
      if l.Count > 0 then
        EdTarget.Text := l[0];
    finally
      l.Free;
    end;
  end;
  BtnTarget.Visible := k in [jkScan, jkScanPerm, jkPerm, jkVerify, jkCopy, jkOrganize, jkBackup, jkPermBackup, jkGrowth, jkReview];
  EdTarget.Visible := not (k in [jkDisk, jkTempAccess, jkCanary]);
  BtnTarget.Visible := BtnTarget.Visible and (k <> jkRecycle);
  CbSet.Enabled := isScan;
  CbSet.Visible := not (k in [jkVerify, jkBackup, jkDisk, jkRecycle, jkPermBackup, jkTempAccess, jkGrowth, jkReview, jkCanary]);
  LblSet.Visible := CbSet.Visible or (k = jkVerify);
  EdRoot.Visible := k = jkVerify;
  if k = jkVerify then
    LblSet.Caption := _('Thư mục cần kiểm tra')
  else
    LblSet.Caption := _('Hoặc bộ nguồn quét (quét nhiều nguồn)');
  CbProf.Enabled := k in [jkScan, jkScanPerm, jkPerm, jkBackup, jkRecycle, jkPermBackup, jkGrowth, jkReview];
  ChkPdf.Enabled := isScan;
  ChkHtml.Enabled := k in [jkScan, jkScanPerm, jkPerm, jkVerify, jkBackup, jkDisk];
  ChkCsv.Enabled := k in [jkScan, jkScanPerm, jkPerm, jkVerify, jkBackup, jkDisk];
  ChkXlsx.Enabled := k = jkPerm;
  ChkSec.Enabled := isScan;
  ChkUnits.Enabled := isScan;
  CbMail.Enabled := not (k in [jkCopy, jkOrganize, jkPermBackup, jkTempAccess, jkReview, jkCanary]);
  CbAttach.Enabled := CbMail.Enabled;
  EdMailTo.Enabled := CbMail.Enabled;
  if Sender <> nil then
    FillProfiles;
  Changed(nil);
end;

function TJobDlg.SchedFromUi: string;
var
  t, days: string;
  hh, mm, p, d, md: Integer;
begin
  t := Trim(EdTime.Text);
  p := Pos(':', t);
  if p > 0 then
  begin
    hh := StrToIntDef(Copy(t, 1, p - 1), 7);
    mm := StrToIntDef(Copy(t, p + 1, 2), 0);
  end
  else
  begin
    hh := StrToIntDef(t, 7);
    mm := 0;
  end;
  days := '';
  for d := 1 to 7 do
    if ChkDay[d].Checked then
      days := days + IfThen(days <> '', ',') + DAY_KEYS[d];
  case CbFreq.ItemIndex of
    1: md := EnsureRange(StrToIntDef(EdEvery.Text, 6), 1, 23);
    4: if CbMonthDay.ItemIndex >= 28 then md := 0 else md := CbMonthDay.ItemIndex + 1;
  else
    md := 1;
  end;
  Result := MakeSchedule(FREQ_KEYS[EnsureRange(CbFreq.ItemIndex, 0, 4)], hh, mm, md, days);
end;

procedure TJobDlg.Collect(var J: TJobDef);
begin
  J.Name := Trim(EdName.Text);
  J.Kind := TJobKind(CbKind.ItemIndex);
  J.Target := Trim(EdTarget.Text);
  if (J.Kind in [jkScan, jkScanPerm]) and (CbSet.ItemIndex > 0) then
    J.SetName := CbSet.Text
  else
    J.SetName := '';
  if (J.Kind = jkPerm) and (CbProf.ItemIndex = 0) then
    J.Profile := ''
  else if CbProf.ItemIndex >= 0 then
    J.Profile := CbProf.Text
  else
    J.Profile := '';
  J.Schedule := SchedFromUi;
  if J.Kind = jkVerify then
    J.Root := Trim(EdRoot.Text)
  else
    J.Root := '';
  J.Enabled := ChkEnabled.Checked;
  J.OutDir := Trim(EdOut.Text);
  J.Pdf := ChkPdf.Checked and ChkPdf.Enabled;
  J.Html := ChkHtml.Checked and ChkHtml.Enabled;
  J.Csv := ChkCsv.Checked and ChkCsv.Enabled;
  J.Xlsx := ChkXlsx.Checked and ChkXlsx.Enabled;
  J.Sec := ChkSec.Checked and ChkSec.Enabled;
  J.Keep := EnsureRange(StrToIntDef(EdKeep.Text, 12), 0, 9999);
  J.Mail := IfThen(CbMail.Enabled, CbMail.ItemIndex, 0);
  J.Attach := CbAttach.ItemIndex;
  J.MailTo := Trim(EdMailTo.Text);
  J.MailUnits := ChkUnits.Checked and ChkUnits.Enabled;
end;

procedure TJobDlg.Changed(Sender: TObject);
var
  j: TJobDef;
  freq, d: Integer;
  args: TStringList;
  s, c: string;
begin
  if FBusy or (MmCmd = nil) then
    Exit;
  freq := CbFreq.ItemIndex;
  LblTime.Visible := freq > 0;
  EdTime.Visible := freq > 0;
  LblEvery.Visible := freq = 1;
  EdEvery.Visible := freq = 1;
  LblMonth.Visible := freq = 4;
  CbMonthDay.Visible := freq = 4;
  LblDays.Visible := freq = 3;
  for d := 1 to 7 do
    ChkDay[d].Visible := freq = 3;
  EdTarget.Enabled := not ((TJobKind(CbKind.ItemIndex) in [jkScan, jkScanPerm]) and (CbSet.ItemIndex > 0));
  {$IFDEF WINDOWS}
  EdUser.Enabled := CbRunAs.ItemIndex = 1;
  EdPass.Enabled := CbRunAs.ItemIndex = 1;
  {$ENDIF}
  j := FJob;
  Collect(j);
  args := TStringList.Create;
  try
    BuildJobArgs(j, JobRunsDir(j) + '<' + _('ngày giờ') + '>', '', args);
    s := '';
    for c in args do
      if (Pos(' ', c) > 0) or (c = '') then
        s := s + ' "' + c + '"'
      else
        s := s + ' ' + c;
  finally
    args.Free;
  end;
  s := ScheduleText(j.Schedule) + LineEnding + JobCommandLine(j) + LineEnding + '  → ' + Trim(s);
  {$IFNDEF WINDOWS}
  if j.Schedule <> '' then
    s := s + LineEnding + 'crontab: ' + CronLine(j);
  {$ENDIF}
  MmCmd.Text := s;
end;

procedure TJobDlg.TargetClick(Sender: TObject);
var
  dd: TSelectDirectoryDialog;
  od: TOpenDialog;
  l: TStringList;
  k: TJobKind;
  m: TPopupMenu;
  i: Integer;
  p: TPoint;
begin
  k := TJobKind(CbKind.ItemIndex);
  if k = jkVerify then
  begin
    od := TOpenDialog.Create(Self);
    try
      od.Filter := _('Danh mục SHA-256') + ' (*.sha256;*.csv;*.txt)|*.sha256;*.csv;*.txt|' + _('Tất cả') + '|*';
      if od.Execute then
        EdTarget.Text := od.FileName;
    finally
      od.Free;
    end;
  end
  else if k in [jkCopy, jkOrganize] then
  begin
    l := TStringList.Create;
    try
      if k = jkCopy then ListCopyJobs(l) else ListOrgSets(l);
      if l.Count = 0 then
      begin
        MessageDlg(AppName, IfThen(k = jkCopy, _('Chưa có tác vụ sao chép nào được lưu.'),
          _('Chưa có bộ quy tắc sắp xếp nào được lưu.')), mtInformation, [mbOK], 0);
        Exit;
      end;
      // chọn từ danh sách đã lưu
      m := TPopupMenu.Create(Self);
      for i := 0 to l.Count - 1 do
        m.Items.Add(NewItem(l[i], 0, False, True, nil, 0, ''));
      for i := 0 to m.Items.Count - 1 do
        m.Items[i].OnClick := @TargetClick;
      if Sender is TMenuItem then
        Exit;
      p := BtnTarget.ClientToScreen(Point(0, BtnTarget.Height));
      m.PopupComponent := BtnTarget;
      m.Popup(p.X, p.Y);
    finally
      l.Free;
    end;
  end
  else
  begin
    dd := TSelectDirectoryDialog.Create(Self);
    try
      if DirectoryExists(EdTarget.Text) then
        dd.InitialDir := EdTarget.Text;
      if dd.Execute then
        EdTarget.Text := dd.FileName;
    finally
      dd.Free;
    end;
  end;
end;

procedure TJobDlg.OutClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Lưu báo cáo vào thư mục');
    if DirectoryExists(EdOut.Text) then
      d.InitialDir := EdOut.Text;
    if d.Execute then
      EdOut.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TJobDlg.GuideClick(Sender: TObject);
begin
  ShowGuide(gkCli);
end;

procedure TJobDlg.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TJobDlg.OkClick(Sender: TObject);
var
  j: TJobDef;
  err, user, pass: string;
  ok: Boolean;
begin
  j := FJob;
  Collect(j);
  LblMsg.Font.Color := ClrDanger;
  if j.Name = '' then
  begin
    LblMsg.Caption := _('Cần tên lịch.');
    EdName.SetFocus;
    Exit;
  end;
  if (j.Target = '') and (j.SetName = '') and not (j.Kind in [jkDisk, jkRecycle, jkTempAccess, jkCanary]) then
  begin
    LblMsg.Caption := _('Cần chọn thư mục / tác vụ cần chạy.');
    Exit;
  end;
  if (CbFreq.ItemIndex = 3) and not (ChkDay[1].Checked or ChkDay[2].Checked or ChkDay[3].Checked or ChkDay[4].Checked or
    ChkDay[5].Checked or ChkDay[6].Checked or ChkDay[7].Checked) then
  begin
    LblMsg.Caption := _('Chọn ít nhất một thứ trong tuần.');
    Exit;
  end;
  if not ProAllowed(pfEmail) then
  begin
    LblMsg.Caption := ProLockedMsg(pfEmail);
    Exit;
  end;
  if (j.Kind = jkRecycle) and not ProAllowed(pfRecycle) then
  begin
    LblMsg.Caption := ProLockedMsg(pfRecycle);
    Exit;
  end;
  if (j.Kind = jkTempAccess) and not ProAllowed(pfTempAccess) then
  begin
    LblMsg.Caption := ProLockedMsg(pfTempAccess);
    Exit;
  end;
  if (j.Kind = jkReview) and not ProAllowed(pfAccessReview) then
  begin
    LblMsg.Caption := ProLockedMsg(pfAccessReview);
    Exit;
  end;
  if (j.Kind = jkCanary) and not ProAllowed(pfCanary) then
  begin
    LblMsg.Caption := ProLockedMsg(pfCanary);
    Exit;
  end;
  if (j.Kind = jkGrowth) and not ProAllowed(pfGrowth) then
  begin
    LblMsg.Caption := ProLockedMsg(pfGrowth);
    Exit;
  end;
  if (j.Kind = jkPermBackup) and not ProAllowed(pfPermFix) then
  begin
    LblMsg.Caption := ProLockedMsg(pfPermFix);
    Exit;
  end;
  if (j.Kind = jkDisk) and not ProAllowed(pfDiskHealth) then
  begin
    LblMsg.Caption := ProLockedMsg(pfDiskHealth);
    Exit;
  end;
  if j.OutDir = '' then
    j.OutDir := ExcludeTrailingPathDelimiter(JobRunsDir(j));
  user := '';
  pass := '';
  {$IFDEF WINDOWS}
  if CbRunAs.ItemIndex = 1 then
  begin
    user := AccountOfLine(EdUser.Text);
    pass := EdPass.Text;
    if (user = '') or (pass = '') then
    begin
      LblMsg.Caption := _('Chạy khi không đăng nhập cần tài khoản và mật khẩu.');
      Exit;
    end;
  end;
  {$ENDIF}
  Screen.Cursor := crHourGlass;
  try
    ok := RegisterJobTask(j, user, pass, err);
  finally
    Screen.Cursor := crDefault;
  end;
  {$IFDEF WINDOWS}
  if not ok then
  begin
    LblMsg.Caption := _('Task Scheduler báo lỗi: ') + err;
    Exit;
  end;
  if (user = '') then
    j.RunAs := '';
  {$ELSE}
  if (j.Schedule <> '') and (err <> '') then
    MessageDlg(AppName, _('Trên Linux / NAS: thêm dòng sau vào crontab (crontab -e):') + LineEnding + LineEnding + err,
      mtInformation, [mbOK], 0);
  {$ENDIF}
  FJob := j;
  ModalResult := mrOK;
end;

function EditJob(AOwner: TComponent; var J: TJobDef; IsNew: Boolean): Boolean;
var
  f: TJobDlg;
begin
  f := TJobDlg.CreateDlg(AOwner, J, IsNew);
  try
    Result := f.ShowModal = mrOK;
    if Result then
      J := f.FJob;
  finally
    f.Free;
  end;
end;

{ ---------------- trang Lịch & tác vụ ---------------- }

constructor TJobsPane.CreatePane(AOwner: TComponent; AParent: TWinControl; Ctx: TJobContextFn);
var
  sp: TSplitter;
  k: TJobKind;
  l: TLabel;

  function Btn(const Cap, Ic: string; K: TBtnKind; Ev: TNotifyEvent; const H: string): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := Bar;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.FitWidth;
    Result.OnClick := Ev;
    Result.Hint := H;
    Result.ShowHint := H <> '';
  end;

  function Lv(P: TWinControl): TListView;
  begin
    Result := TListView.Create(Self);
    Result.Parent := P;
    Result.ViewStyle := vsReport;
    Result.ReadOnly := True;
    Result.RowSelect := True;
    Result.HideSelection := False;
    Result.BorderStyle := bsNone;
  end;

  procedure Col(L: TListView; const Cap: string; W: Integer);
  begin
    with L.Columns.Add do
    begin
      Caption := Cap;
      Width := W;
    end;
  end;

begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FCtx := Ctx;
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Top := 0;
  Bar.Height := S(48);
  Bar.BevelOuter := bvNone;
  Bar.Color := clWhite;
  Bar.OnResize := @LayoutBar;
  BtnNew := Btn(_('Lịch mới'), 'plus', bkPrimary, @NewClick, _('Quét dung lượng, kiểm tra quyền, SHA-256, sao chép, sắp xếp'));
  BtnRun := Btn(_('Chạy ngay'), 'play', bkLight, @RunClick, _('Chạy lịch đang chọn ngay (ở nền, ghi nhật ký như chạy theo lịch)'));
  BtnToggle := Btn(_('Tạm dừng'), 'pause', bkLight, @ToggleClick, '');
  BtnEdit := Btn(_('Sửa'), 'pencil', bkLight, @EditClick, '');
  BtnDel := Btn(_('Xoá'), 'trash-2', bkLight, @DelClick, _('Xoá lịch (gỡ khỏi Task Scheduler) – báo cáo đã lưu giữ nguyên'));
  BtnOpen := Btn(_('Thư mục báo cáo'), 'folder-open', bkLight, @OpenClick, '');
  BtnRefresh := Btn('', 'refresh-cw', bkGhost, @RefreshClick, _('Làm mới'));
  TTfaButton(BtnRefresh).IconOnly := True;
  BtnRefresh.Width := S(36);
  PopNew := TPopupMenu.Create(Self);
  for k := Low(TJobKind) to High(TJobKind) do
  begin
    PopNew.Items.Add(NewItem(JobKindName(k), 0, False, True, @NewKindClick, 0, ''));
    PopNew.Items[PopNew.Items.Count - 1].Tag := Ord(k);
  end;
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.Align := alTop;
  LblInfo.Top := S(60);
  LblInfo.AutoSize := False;
  LblInfo.WordWrap := True;
  LblInfo.ShowAccelChar := False;
  LblInfo.Font.Color := ClrMuted;
  LblInfo.Height := S(40);
  LblInfo.BorderSpacing.Left := S(12);
  LblInfo.BorderSpacing.Right := S(12);
  LblInfo.Caption := {$IFDEF WINDOWS}_('Lịch chạy bằng Windows Task Scheduler (thư mục tFolderAudit) – không cần mở app. Máy tắt đúng giờ thì chạy bù khi bật lại.'){$ELSE}_('Linux / NAS: lịch chạy bằng crontab (lệnh hiện khi lưu) hoặc bản máy chủ (--serve). Chạy ngay dùng được ở mọi nơi.'){$ENDIF} + ' ' + ProTag;
  LvJobs := Lv(Self);
  LvJobs.Align := alTop;
  LvJobs.Top := S(120);
  LvJobs.Height := S(200);
  Col(LvJobs, _('Tên lịch'), S(220));
  Col(LvJobs, _('Loại'), S(160));
  Col(LvJobs, _('Lịch'), S(230));
  Col(LvJobs, _('Lần chạy gần nhất'), S(140));
  Col(LvJobs, _('Kết quả'), S(160));
  Col(LvJobs, _('Lần kế tiếp'), S(140));
  Col(LvJobs, _('Email'), S(150));
  LvJobs.OnSelectItem := @JobSelect;
  LvJobs.OnDblClick := @JobDblClick;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alTop;
  sp.Top := S(600);
  sp.Height := S(5);
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.Align := alTop;
  l.Top := S(610);
  l.Caption := _('Nhật ký chạy của lịch đang chọn (nhấp đúp mở thư mục lần chạy)');
  l.Font.Style := [fsBold];
  l.BorderSpacing.Left := S(12);
  l.BorderSpacing.Top := S(6);
  l.BorderSpacing.Bottom := S(4);
  LvRuns := Lv(Self);
  LvRuns.Align := alClient;
  Col(LvRuns, _('Bắt đầu'), S(150));
  Col(LvRuns, _('Thời gian'), S(90));
  Col(LvRuns, _('Kết quả'), S(130));
  Col(LvRuns, _('Cảnh báo'), S(110));
  Col(LvRuns, _('Email'), S(80));
  Col(LvRuns, _('Thư mục / ghi chú'), S(520));
  LvRuns.OnDblClick := @RunDblClick;
  OnResize := @PaneResize;
  Timer := TTimer.Create(Self);
  Timer.Interval := 5000;
  Timer.Enabled := False;
  Timer.OnTimer := @TimerTick;
end;

{ danh sách lịch ~45% chiều cao còn lại, phần dưới cho nhật ký }
procedure TJobsPane.PaneResize(Sender: TObject);
var
  avail: Integer;
begin
  avail := ClientHeight - Bar.Height - LblInfo.Height - S(40);
  if avail > 0 then
    LvJobs.Height := Max(S(90), avail * 45 div 100);
end;

procedure TJobsPane.LayoutBar(Sender: TObject);
var
  x, y: Integer;
  c: TControl;
begin
  x := S(12);
  y := (Bar.Height - S(34)) div 2;
  for c in [BtnNew, BtnRun, BtnToggle, BtnEdit, BtnDel, BtnOpen] do
  begin
    c.SetBounds(x, y, c.Width, S(34));
    Inc(x, c.Width + S(8));
  end;
  BtnRefresh.SetBounds(Bar.Width - S(12) - BtnRefresh.Width, y, BtnRefresh.Width, S(34));
end;

function TJobsPane.Cur: Integer;
begin
  if LvJobs.Selected = nil then
    Result := -1
  else
    Result := LvJobs.Selected.Index;
end;

function TJobsPane.RunningId: string;
var
  f: TextFile;
  s: string;
begin
  Result := '';
  // job-run.lock đang bị giữ = có lịch đang chạy (nội dung: mã lịch + giờ)
  if not FileExists(ConfigDir + 'job-run.lock') then
    Exit;
  try
    AssignFile(f, ConfigDir + 'job-run.lock');
    Reset(f);
    try
      ReadLn(f, s);
    finally
      CloseFile(f);
    end;
    Result := Copy(s, 1, Pos(' ', s + ' ') - 1);
  except
    Result := '';
  end;
end;

procedure TJobsPane.Reload;
var
  i, keep: Integer;
  it: TListItem;
  r: TJobRun;
  nr: TDateTime;
  run, late: string;
  since: TDateTime;
begin
  keep := Cur;
  FJobs := LoadJobs;
  run := RunningId;
  LvJobs.Items.BeginUpdate;
  try
    LvJobs.Items.Clear;
    for i := 0 to High(FJobs) do
      with FJobs[i] do
      begin
        it := LvJobs.Items.Add;
        it.Caption := Name + IfThen(not Enabled, '  [' + _('tạm dừng') + ']');
        it.SubItems.Add(JobKindName(Kind));
        it.SubItems.Add(ScheduleText(Schedule));
        if LastJobRun(Id, r) then
        begin
          it.SubItems.Add(FormatDateTime('dd"/"mm hh:nn', r.Start));
          if r.Code = 0 then
            it.SubItems.Add(_('thành công') + IfThen(r.Alerts > 0, Format(' · %d ' + _('cảnh báo'), [r.Alerts])))
          else
            it.SubItems.Add(_('lỗi ') + IntToStr(r.Code));
        end
        else
        begin
          it.SubItems.Add('–');
          it.SubItems.Add(_('chưa chạy'));
        end;
        late := '';
        if Id = run then
          late := _('đang chạy…')
        else if JobOverdue(FJobs[i], Now, since) then
          late := _('trễ lịch!')
        else if Enabled and (Schedule <> '') then
        begin
          nr := NextRun(Schedule, Now);
          if nr > 0 then
            late := FormatDateTime('dd"/"mm hh:nn', nr);
        end;
        it.SubItems.Add(late);
        case Mail of
          1: it.SubItems.Add(_('luôn gửi'));
          2: it.SubItems.Add(_('khi có cảnh báo'));
        else
          it.SubItems.Add('–');
        end;
      end;
  finally
    LvJobs.Items.EndUpdate;
  end;
  if (keep >= 0) and (keep < LvJobs.Items.Count) then
    LvJobs.Selected := LvJobs.Items[keep]
  else if LvJobs.Items.Count > 0 then
    LvJobs.Selected := LvJobs.Items[0];
  FillRuns;
end;

procedure TJobsPane.FillRuns;
var
  k, i: Integer;
  a: TJobRunArray;
  it: TListItem;
  sec: Int64;
begin
  k := Cur;
  BtnRun.Enabled := k >= 0;
  BtnToggle.Enabled := k >= 0;
  BtnEdit.Enabled := k >= 0;
  BtnDel.Enabled := k >= 0;
  BtnOpen.Enabled := k >= 0;
  if k >= 0 then
    TTfaButton(BtnToggle).Caption := IfThen(FJobs[k].Enabled, _('Tạm dừng'), _('Bật lại'));
  TTfaButton(BtnToggle).FitWidth;
  LayoutBar(nil);
  LvRuns.Items.BeginUpdate;
  try
    LvRuns.Items.Clear;
    if k < 0 then
      Exit;
    a := LoadJobRuns(FJobs[k].Id, 100);
    for i := 0 to High(a) do
    begin
      it := LvRuns.Items.Add;
      it.Caption := FormatDateTime('dd"/"mm"/"yyyy hh:nn', a[i].Start);
      sec := Max(0, SecondsBetween(a[i].Finish, a[i].Start));
      it.SubItems.Add(Format('%d:%.2d', [sec div 60, sec mod 60]));
      if a[i].Code = 0 then
        it.SubItems.Add(_('thành công'))
      else if a[i].Code = 75 then
        it.SubItems.Add(_('bỏ qua'))
      else
        it.SubItems.Add(_('lỗi ') + IntToStr(a[i].Code));
      if a[i].Alerts > 0 then
        it.SubItems.Add(Format(_('%d (mới %d)'), [a[i].Alerts, a[i].NewAlerts]))
      else
        it.SubItems.Add('–');
      it.SubItems.Add(IfThen(a[i].Mailed, _('đã gửi'), '–'));
      it.SubItems.Add(IfThen(a[i].Note <> '', a[i].Note + ' · ', '') + a[i].Dir);
      it.Data := Pointer(PtrInt(i));
    end;
  finally
    LvRuns.Items.EndUpdate;
  end;
end;

procedure TJobsPane.Activated;
begin
  Reload;
  Timer.Enabled := True;
end;

procedure TJobsPane.TimerTick(Sender: TObject);
begin
  if not IsVisible then
  begin
    Timer.Enabled := False;
    Exit;
  end;
  Reload;
end;

procedure TJobsPane.JobSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected then
    FillRuns;
end;

procedure TJobsPane.JobDblClick(Sender: TObject);
begin
  EditClick(nil);
end;

procedure TJobsPane.RunDblClick(Sender: TObject);
var
  k: Integer;
  a: TJobRunArray;
begin
  k := Cur;
  if (k < 0) or (LvRuns.Selected = nil) then
    Exit;
  a := LoadJobRuns(FJobs[k].Id, 100);
  if LvRuns.Selected.Index <= High(a) then
    if DirectoryExists(a[LvRuns.Selected.Index].Dir) then
      OpenDocument(a[LvRuns.Selected.Index].Dir);
end;

procedure TJobsPane.NewClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnNew.ClientToScreen(Point(0, BtnNew.Height));
  PopNew.Popup(p.X, p.Y);
end;

procedure TJobsPane.NewKindClick(Sender: TObject);
begin
  NewJob(TJobKind(TMenuItem(Sender).Tag));
end;

procedure TJobsPane.NewJob(K: TJobKind; const Target: string);
var
  j: TJobDef;
  c: TJobContext;
begin
  j := tfa_jobs.NewJob(K);
  c := Default(TJobContext);
  if Assigned(FCtx) then
    c := FCtx();
  case K of
    jkScan, jkScanPerm, jkPerm:
      begin
        j.Target := c.Path;
        if K <> jkPerm then
          j.SetName := c.SetName;
        if K = jkPerm then
          j.Profile := c.PermProfile
        else
          j.Profile := c.Profile;
      end;
  else
    j.Target := Target;
  end;
  if Target <> '' then
    j.Target := Target;
  if j.SetName <> '' then
    j.Name := j.SetName
  else if j.Target <> '' then
    j.Name := ExtractFileName(ExcludeTrailingPathDelimiter(j.Target));
  if j.Name = '' then
    j.Name := JobKindName(K);
  if K = jkPerm then
    j.Name := _('Quyền') + ' ' + j.Name;
  if c.OutDir <> '' then
    j.OutDir := IncludeTrailingPathDelimiter(c.OutDir) + JobSafeName(j.Name);
  if K in [jkCopy, jkOrganize] then
    j.Mail := 0;
  if not EditJob(Self, j, True) then
    Exit;
  FJobs := LoadJobs;
  SetLength(FJobs, Length(FJobs) + 1);
  FJobs[High(FJobs)] := j;
  SaveJobs(FJobs);
  Reload;
  LvJobs.Selected := LvJobs.Items[LvJobs.Items.Count - 1];
end;

function TJobsPane.NewOrEdit(K: TJobKind; const Target: string): Boolean;
var
  i, n: Integer;
begin
  Reload;
  for i := 0 to High(FJobs) do
    if (FJobs[i].Kind = K) and SameText(FJobs[i].Target, Target) then
    begin
      LvJobs.Selected := LvJobs.Items[i];
      n := LvJobs.Items.Count;
      EditClick(nil);
      Exit(True);
    end;
  n := Length(LoadJobs);
  NewJob(K, Target);
  Result := Length(LoadJobs) > n;
end;

procedure TJobsPane.EditClick(Sender: TObject);
var
  k: Integer;
  j: TJobDef;
begin
  k := Cur;
  if k < 0 then
    Exit;
  j := FJobs[k];
  if not EditJob(Self, j, False) then
    Exit;
  FJobs := LoadJobs;
  k := FindJob(FJobs, j.Id);
  if k >= 0 then
    FJobs[k] := j;
  SaveJobs(FJobs);
  Reload;
end;

procedure TJobsPane.RunClick(Sender: TObject);
var
  k: Integer;
  err: string;
begin
  k := Cur;
  if k < 0 then
    Exit;
  if not ProAllowed(pfEmail) then
  begin
    MessageDlg(AppName, ProLockedMsg(pfEmail), mtInformation, [mbOK], 0);
    Exit;
  end;
  if not StartJobDetached(FJobs[k], err) then
    MessageDlg(AppName, _('Không chạy được: ') + err, mtError, [mbOK], 0)
  else
  begin
    LblInfo.Caption := Format(_('Đã bắt đầu chạy "%s" ở nền – kết quả hiện trong nhật ký bên dưới khi xong.'),
      [FJobs[k].Name]);
    Timer.Enabled := True;
  end;
end;

procedure TJobsPane.ToggleClick(Sender: TObject);
var
  k: Integer;
  err: string;
begin
  k := Cur;
  if k < 0 then
    Exit;
  FJobs[k].Enabled := not FJobs[k].Enabled;
  if not SetJobTaskEnabled(FJobs[k], FJobs[k].Enabled, err) then
    MessageDlg(AppName, _('Task Scheduler báo lỗi: ') + err, mtWarning, [mbOK], 0);
  SaveJobs(FJobs);
  Reload;
end;

procedure TJobsPane.DelClick(Sender: TObject);
var
  k, i: Integer;
  err: string;
begin
  k := Cur;
  if k < 0 then
    Exit;
  if MessageDlg(AppName, Format(_('Xoá lịch "%s"? Báo cáo đã lưu không bị xoá.'), [FJobs[k].Name]), mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if not UnregisterJobTask(FJobs[k], err) then
    MessageDlg(AppName, _('Task Scheduler báo lỗi: ') + err, mtWarning, [mbOK], 0);
  for i := k to High(FJobs) - 1 do
    FJobs[i] := FJobs[i + 1];
  SetLength(FJobs, Length(FJobs) - 1);
  SaveJobs(FJobs);
  Reload;
end;

procedure TJobsPane.OpenClick(Sender: TObject);
var
  k: Integer;
  d: string;
begin
  k := Cur;
  if k < 0 then
    Exit;
  d := JobRunsDir(FJobs[k]);
  ForceDirectories(d);
  OpenDocument(d);
end;

procedure TJobsPane.RefreshClick(Sender: TObject);
begin
  Reload;
end;

end.
