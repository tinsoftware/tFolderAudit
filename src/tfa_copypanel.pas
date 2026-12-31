{ tFolderAudit – Công cụ › Sao chép & di chuyển hàng loạt.
  Tác vụ đã lưu (chạy nhiều tác vụ = hàng đợi), Chạy thử = lập kế hoạch (chưa đụng tới file), Chạy = hỏi lại rồi làm theo
  kế hoạch; nhật ký + hoàn tác; lập lịch (Task Scheduler) cho tác vụ đã lưu. }
unit tfa_copypanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Types, Menus, LCLType, Clipbrd,
  laz.VirtualTrees, tfa_profiles, tfa_ui, tfa_copy;

type
  TCopyThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Jobs: array of TCopyJob;
    Plans: array of TCopyPlan;     // RunMode: kế hoạch đã có (luồng không giải phóng)
    RunMode: Boolean;
    Stats: array of TCopyRunStats;
    Cancel: Boolean;
    Err: string;                    // ngoại lệ trong luồng (trước đây mất im lặng – giao diện báo "Xong")
    Cur: Integer;
    PDoneB, PTotalB: Int64;
    PDoneN, PTotalN: Integer;
    procedure Prog(DoneBytes, TotalBytes: Int64; DoneItems, TotalItems: Integer; const Path: string; var ACancel: Boolean);
  end;

  TCopyRow = record
    P, I: Integer;   // kế hoạch, mục
  end;

  { TCopyPanel }

  TCopyPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FThread: TCopyThread;
    FOld: TCopyThread;
    FPlans: array of TCopyPlan;
    FPlanSig: string;            // tác vụ ứng với kế hoạch đang hiện
    FRows: array of TCopyRow;
    FFiles: TStringArray;        // chỉ các mục này (từ So sánh thư mục)
    FLastLog: string;
    FPendingRun: Boolean;        // chạy thử xong thì hỏi chạy luôn
    Side, Body, Form1, InfoBar, Note: TPanel;
    LbJobs: TListBox;
    BtnNew, BtnDel, BtnSched, BtnSave, BtnPlan, BtnRun, BtnStop, BtnUndo, BtnLog, BtnExport, BtnSrc, BtnDst: TTfaButton;
    EdName, EdSrc, EdDst, EdFilter, EdExcl: TEdit;
    CbMode, CbConflict, CbExtras, CbEngine: TComboBox;
    ChkAcl, ChkVerify, ChkBackup, ChkSub, ChkHideSkip: TCheckBox;
    LblFiles, LblInfo: TLabel;
    Lbl: array of TLabel;
    Prog: TProgressBar;
    Tree: TLazVirtualStringTree;
    PopTree: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutForm(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    procedure LayoutSide(Sender: TObject);
    function ReadJob: TCopyJob;
    procedure ShowJob(const J: TCopyJob);
    function JobSig(const J: TCopyJob): string;
    procedure RefreshJobs;
    procedure ModeChange(Sender: TObject);
    procedure JobClick(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure SrcClick(Sender: TObject);
    procedure DstClick(Sender: TObject);
    procedure PlanClick(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure LogClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure ClearFilesClick(Sender: TObject);
    procedure HideSkipClick(Sender: TObject);
    procedure StartThread(const AJobs: array of TCopyJob; ARun: Boolean);
    procedure ThreadDone(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure FreePlans;
    procedure FillRows;
    procedure TakeParked;
    procedure PendingRunAsync(Data: PtrInt);
    procedure UpdateInfo;
    procedure UpdateButtons;
    function SelectedJobs(out Jobs: TStringArray): Boolean;
    function ConfirmRun: Boolean;
    function ItemOf(Node: PVirtualNode; out P: TCopyPlan): Integer;
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeDblClick(Sender: TObject);
    procedure MiRevealSrc(Sender: TObject);
    procedure MiRevealDst(Sender: TObject);
    procedure MiCopyPath(Sender: TObject);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    function Busy: Boolean;
    { từ So sánh thư mục: chép các mục chỉ có ở A sang B (lập kế hoạch ngay) }
    procedure LoadFromCompare(const A, B: string; const Rels: TStringArray);
    { menu Explorer › Sao chép / di chuyển tới…: tác vụ mới với nguồn điền sẵn }
    procedure StartFromSource(const Src: string);
    procedure DemoPlan(const Src, Dst: string; AMode: Integer);
  end;

implementation

uses tfa_jobs, tfa_jobsform,
  Math, StrUtils, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_i18n, tfa_services;

type
  { giữ lần chạy thử / chạy thật đang chạy + kế hoạch đang xem khi dựng lại cửa sổ chính – tfa_services }
  TCopyPark = class(TSvcThreadPark)
    Plans: array of TCopyPlan;
    PlanSig, LastLog: string;
    Files: TStringArray;
    PendingRun: Boolean;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

const
  PARK_COPY = 'copypanel';  {noi18n}

procedure TCopyPark.StopThread;
begin
  TCopyThread(Th).Cancel := True;
end;

destructor TCopyPark.Destroy;
var
  i: Integer;
begin
  if Th <> nil then
  begin
    StopThread;
    Th.WaitFor;
    if not TCopyThread(Th).RunMode then
      for i := 0 to High(TCopyThread(Th).Plans) do
        TCopyThread(Th).Plans[i].Free;
  end;
  inherited Destroy;
  for i := 0 to High(Plans) do
    Plans[i].Free;
end;


const
  COL_ACT = 0;
  COL_PATH = 1;
  COL_SIZE = 2;
  COL_SRCT = 3;
  COL_DSTT = 4;
  COL_RES = 5;

function KindColor(K: TCopyKind): TColor;
begin
  case K of
    ckNew: Result := HexToColor('#1D4ED8');
    ckOverwrite, ckRename: Result := HexToColor('#B45309');
    ckExtra, ckExtraDir: Result := HexToColor('#BE185D');
    ckDir: Result := HexToColor('#475569');
  else
    Result := HexToColor('#94A3B8');
  end;
end;

{ ---------- luồng ---------- }

procedure TCopyThread.Prog(DoneBytes, TotalBytes: Int64; DoneItems, TotalItems: Integer; const Path: string;
  var ACancel: Boolean);
begin
  PDoneB := DoneBytes;
  PTotalB := TotalBytes;
  PDoneN := DoneItems;
  PTotalN := TotalItems;
  if Cancel then
    ACancel := True;
end;

procedure TCopyThread.Execute;
var
  i: Integer;
begin
  try
    if RunMode then
    begin
      SetLength(Stats, Length(Plans));
      for i := 0 to High(Plans) do
      begin
        if Cancel then
          Break;
        Cur := i;
        Stats[i] := RunCopyPlan(Plans[i], @Prog);
      end;
    end
    else
    begin
      SetLength(Plans, Length(Jobs));
      for i := 0 to High(Jobs) do
      begin
        Cur := i;
        if Cancel then
          Plans[i] := nil
        else
          Plans[i] := BuildCopyPlan(Jobs[i], @Prog);
      end;
    end;
  except
    on E: Exception do
      Err := E.Message;
  end;
end;

{ ---------- tiện ích ---------- }

function MkLbl(AParent: TWinControl; const Cap: string): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  Result.Font.Name := UIFontHead;
  Result.Font.Style := [fsBold];
  Result.Font.Color := ClrInk;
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

function MkCombo(AParent: TWinControl; const Items: array of string): TComboBox;
var
  i: Integer;
begin
  Result := TComboBox.Create(AParent);
  Result.Parent := AParent;
  Result.Style := csDropDownList;
  for i := 0 to High(Items) do
    Result.Items.Add(Items[i]);
  Result.ItemIndex := 0;
  Result.ShowHint := True;
end;

function MkChk(AParent: TWinControl; const Cap: string): TCheckBox;
begin
  Result := TCheckBox.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.ShowHint := True;
end;

function TextW(const S: string): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Name := UIFontBody;
    b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(S);
  finally
    b.Free;
  end;
end;

function HeadW(const S: string): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Name := UIFontHead;
    b.Canvas.Font.Style := [fsBold];
    b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(S);
  finally
    b.Free;
  end;
end;

{ ---------- panel ---------- }

constructor TCopyPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
var
  j: TCopyJob;
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  BuildUI;
  Timer := TTimer.Create(Self);
  Timer.Enabled := False;
  Timer.Interval := 200;
  Timer.OnTimer := @TimerTick;
  RefreshJobs;
  j := DefaultCopyJob;
  ShowJob(j);
  UpdateInfo;
  UpdateButtons;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần chạy đang chạy / kế hoạch đang xem (ô tác vụ đang soạn do TUiSnap giữ) }
procedure TCopyPanel.TakeParked;
var
  pk: TCopyPark;
  done: Boolean;
  i: Integer;
begin
  pk := TCopyPark(SvcTake(PARK_COPY));
  if pk = nil then
    Exit;
  try
    SetLength(FPlans, Length(pk.Plans));
    for i := 0 to High(pk.Plans) do
      FPlans[i] := pk.Plans[i];
    pk.Plans := nil;
    FPlanSig := pk.PlanSig;
    FLastLog := pk.LastLog;
    FFiles := pk.Files;
    FPendingRun := pk.PendingRun;
    FThread := TCopyThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  FillRows;
  UpdateInfo;
  if FThread <> nil then
  begin
    Prog.Visible := True;
    LayoutInfo(nil);
    Timer.Enabled := True;
    TimerTick(nil);
    if done then
      ThreadDone(FThread);
  end;
  UpdateButtons;  if FPendingRun and (FThread = nil) then
    Application.QueueAsyncCall(@PendingRunAsync, 0);
end;

{ chạy thử xong (bấm Chạy khi chưa có kế hoạch) → hỏi rồi chạy thật }
procedure TCopyPanel.PendingRunAsync(Data: PtrInt);
begin
  if not FPendingRun or Busy then
    Exit;
  FPendingRun := False;
  if ConfirmRun then
    StartThread([], True);
end;

destructor TCopyPanel.Destroy;
var
  pk: TCopyPark;
  i: Integer;
begin
  Application.RemoveAsyncCalls(Self);
  if SvcRebuilding then
  begin
    pk := TCopyPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if Tree <> nil then
      Tree.Clear;
    SetLength(pk.Plans, Length(FPlans));
    for i := 0 to High(FPlans) do
      pk.Plans[i] := FPlans[i];
    FPlans := nil;
    FRows := nil;
    pk.PlanSig := FPlanSig;
    pk.LastLog := FLastLog;
    pk.Files := FFiles;
    pk.PendingRun := FPendingRun;
    SvcPark(PARK_COPY, pk);
  end;
  StopAndWait;
  FOld.Free;
  FreePlans;
  inherited Destroy;
end;

procedure TCopyPanel.BuildUI;
var
  sp: TSplitter;
  lh: TLabel;

  function FL(const Cap: string): TLabel;
  begin
    Result := MkLbl(Form1, Cap);
    SetLength(Lbl, Length(Lbl) + 1);
    Lbl[High(Lbl)] := Result;
  end;

  procedure AddCol(const Cap: string; W: Integer; Right: Boolean);
  begin
    with Tree.Header.Columns.Add do
    begin
      Text := Cap;
      Width := W;
      if Right then
        Alignment := taRightJustify;
    end;
  end;

  procedure NewMi(const Cap, AIcon: string; AClick: TNotifyEvent);
  var
    mi: TMenuItem;
  begin
    mi := TMenuItem.Create(PopTree);
    mi.Caption := Cap;
    mi.OnClick := AClick;
    mi.ImageIndex := AddIconToList(PopTree.Images, AIcon, 'D');
    PopTree.Items.Add(mi);
  end;

begin
  // ---- bên trái: tác vụ đã lưu ----
  Side := TPanel.Create(Self);
  Side.Parent := Self;
  Side.Align := alLeft;
  Side.Width := S(200);
  Side.BevelOuter := bvNone;
  Side.Color := HexToColor('#F8FAFC');
  Side.OnResize := @LayoutSide;
  lh := MkLbl(Side, _('Tác vụ đã lưu'));
  lh.Tag := 1;
  LbJobs := TListBox.Create(Self);
  LbJobs.Parent := Side;
  LbJobs.MultiSelect := True;
  LbJobs.OnClick := @JobClick;
  LbJobs.ShowHint := True;
  LbJobs.Hint := _('Chọn nhiều tác vụ (Ctrl / Shift) rồi Chạy thử / Chạy = hàng đợi, chạy lần lượt.');
  BtnNew := MkBtn(Side, bkLight, _('Mới'), 'plus', @NewClick);
  BtnDel := MkBtn(Side, bkLight, '', 'trash-2', @DelClick);
  BtnDel.IconOnly := True;
  BtnDel.Hint := _('Xoá tác vụ đã lưu (không đụng tới file)');
  BtnSched := MkBtn(Side, bkLight, _('Lịch…') + ProSuffix, 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Chạy tác vụ đã lưu theo lịch (Windows Task Scheduler, chạy bản dòng lệnh)');
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alLeft;
  sp.Left := Side.Width;
  sp.Width := S(5);

  Body := TPanel.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BevelOuter := bvNone;
  Body.Color := clWhite;

  // ---- biểu mẫu tác vụ ----
  Form1 := TPanel.Create(Self);
  Form1.Parent := Body;
  Form1.Align := alTop;
  Form1.Height := S(236);
  Form1.BevelOuter := bvNone;
  Form1.Color := clWhite;
  Form1.OnResize := @LayoutForm;
  FL(_('Tên'));
  EdName := TEdit.Create(Self);
  EdName.Parent := Form1;
  EdName.TextHint := _('VD Sao lưu Kế toán hằng tuần');
  FL(_('Chế độ'));
  CbMode := MkCombo(Form1, [CopyModeName(cmCopy), CopyModeName(cmMove), CopyModeName(cmMirror) + ProSuffix]);
  CbMode.Hint := _('Sao chép: giữ nguồn.') + LineEnding + _('Di chuyển: chép xong (đủ dung lượng) mới xoá nguồn; cùng ổ thì đổi chỗ.') +
    LineEnding + _('Đồng bộ một chiều: đích giống nguồn – file có ở đích mà nguồn không có được dời vào cách ly / Thùng rác (không xoá hẳn).');
  CbMode.OnChange := @ModeChange;
  FL(_('Bộ chép'));
  CbEngine := MkCombo(Form1, [CopyEngineName(cnAuto), CopyEngineName(cnBuiltin), CopyEngineName(cnRobocopy)]);
  CbEngine.Hint := _('Tự chọn: robocopy (Windows – nhanh, đa luồng, giữ quyền chuẩn) khi tác vụ dùng được, còn lại bộ chép tích hợp.') +
    LineEnding + _('Bộ chép tích hợp: chép ra file tạm rồi mới đổi tên (không để file dở), chạy lại thì chép tiếp, đổi tên bản trùng được.');
  FL(_('Nguồn'));
  EdSrc := TEdit.Create(Self);
  EdSrc.Parent := Form1;
  EdSrc.TextHint := _('thư mục nguồn – nhiều nguồn ngăn cách bằng |');
  BtnSrc := MkBtn(Form1, bkLight, '', 'folder-plus', @SrcClick);
  BtnSrc.IconOnly := True;
  BtnSrc.Hint := _('Thêm thư mục nguồn');
  FL(_('Đích'));
  EdDst := TEdit.Create(Self);
  EdDst.Parent := Form1;
  EdDst.TextHint := _('thư mục đích – VD \\fs02\Data hoặc ổ sao lưu');
  BtnDst := MkBtn(Form1, bkLight, '', 'folder-open', @DstClick);
  BtnDst.IconOnly := True;
  BtnDst.Hint := _('Chọn thư mục đích');
  FL(_('Trùng tên'));
  CbConflict := MkCombo(Form1, [CopyConflictName(ccSkip), CopyConflictName(ccNewer), CopyConflictName(ccDiff),
    CopyConflictName(ccAlways), CopyConflictName(ccRename)]);
  CbConflict.Hint := _('Khi đích đã có file cùng tên. File giống hệt (cùng dung lượng + ngày sửa) luôn được bỏ qua.');
  FL(_('File thừa ở đích'));
  CbExtras := MkCombo(Form1, [CopyExtrasName(ceQuarantine), CopyExtrasName(ceRecycle), CopyExtrasName(ceKeep)]);
  FL(_('Lọc file'));
  EdFilter := TEdit.Create(Self);
  EdFilter.Parent := Form1;
  EdFilter.TextHint := _('VD ext=docx,xlsx,pdf; age<=30 – cú pháp như Tìm file › Theo điều kiện');
  EdFilter.ShowHint := True;
  EdFilter.Hint := _('Bỏ trống = mọi file. name= notname= ext= path= size>= size< age>= age<= after= before= attr= noattr=');
  FL(_('Bỏ qua thư mục'));
  EdExcl := TEdit.Create(Self);
  EdExcl.Parent := Form1;
  EdExcl.TextHint := _('VD node_modules;.git;~snapshot');
  ChkAcl := MkChk(Form1, _('Giữ quyền NTFS'));
  ChkAcl.Hint := _('Chép cả danh sách quyền (DACL) của file / thư mục. robocopy: /COPY:DATS.');
  ChkVerify := MkChk(Form1, _('Xác minh SHA-256') + ProSuffix);
  ChkVerify.Hint := _('Đọc lại nguồn và đích, so mã SHA-256 sau khi chép (chậm gấp đôi) – mã ghi vào nhật ký.');
  ChkBackup := MkChk(Form1, _('Cất bản bị ghi đè (hoàn tác được)'));
  ChkBackup.Hint := _('Bản cũ ở đích được dời vào thư mục cách ly trước khi ghi đè – Hoàn tác trả lại được.');
  ChkSub := MkChk(Form1, _('Tạo thư mục con theo tên nguồn'));
  ChkSub.Hint := _('Bật: <đích>\<tên thư mục nguồn>\… · Tắt: chép nội dung nguồn vào thẳng đích.');
  LblFiles := TLabel.Create(Self);
  LblFiles.Parent := Form1;
  LblFiles.ShowAccelChar := False;
  LblFiles.Font.Color := HexToColor('#1D4ED8');
  LblFiles.Font.Style := [fsUnderline];
  LblFiles.Cursor := crHandPoint;
  LblFiles.OnClick := @ClearFilesClick;
  LblFiles.Visible := False;
  BtnSave := MkBtn(Form1, bkLight, _('Lưu tác vụ'), 'save', @SaveClick);
  BtnPlan := MkBtn(Form1, bkPrimary, _('Chạy thử'), 'scan-search', @PlanClick);
  BtnPlan.Hint := _('Lập kế hoạch: quét nguồn + đích, liệt kê việc sẽ làm – CHƯA thay đổi gì');
  BtnRun := MkBtn(Form1, bkWarn, _('Chạy…'), 'play', @RunClick);
  BtnRun.Hint := _('Làm theo kế hoạch (chạy thử trước nếu chưa có) – hỏi lại trước khi làm');
  BtnStop := MkBtn(Form1, bkLight, _('Dừng'), 'square', @StopClick);
  BtnUndo := MkBtn(Form1, bkLight, _('Hoàn tác…'), 'undo-2', @UndoClick);
  BtnUndo.Hint := _('Hoàn tác một lần chạy theo nhật ký: gỡ bản đã chép, dời ngược file đã di chuyển, trả bản cũ / file thừa từ cách ly');
  BtnLog := MkBtn(Form1, bkLight, '', 'history', @LogClick);
  BtnLog.IconOnly := True;
  BtnLog.Hint := _('Mở thư mục nhật ký sao chép');
  BtnExport := MkBtn(Form1, bkLight, '', 'file-down', @ExportClick);
  BtnExport.IconOnly := True;
  BtnExport.Hint := _('Xuất kế hoạch / kết quả ra CSV');

  // ---- dòng thông tin ----
  InfoBar := TPanel.Create(Self);
  InfoBar.Parent := Body;
  InfoBar.Align := alTop;
  InfoBar.Top := Form1.Height;
  InfoBar.Height := S(30);
  InfoBar.BevelOuter := bvNone;
  InfoBar.Color := HexToColor('#F8FAFC');
  InfoBar.OnResize := @LayoutInfo;
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := InfoBar;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  LblInfo.Font.Color := ClrText;
  ChkHideSkip := MkChk(InfoBar, _('Ẩn mục bỏ qua'));
  ChkHideSkip.Checked := True;
  ChkHideSkip.OnChange := @HideSkipClick;
  Prog := TProgressBar.Create(Self);
  Prog.Parent := InfoBar;
  Prog.Visible := False;
  Prog.Max := 1000;

  Note := TPanel.Create(Self);
  Note.Parent := Body;
  Note.Align := alBottom;
  Note.Height := S(26);
  Note.BevelOuter := bvNone;
  Note.Color := HexToColor('#FFFBEB');
  Note.Font.Color := HexToColor('#92400E');
  Note.Alignment := taLeftJustify;
  Note.Caption := '   ' + _('Công cụ này THAY ĐỔI dữ liệu – luôn Chạy thử trước; có cách ly, nhật ký và hoàn tác.');

  // ---- kế hoạch ----
  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Body;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize, hoShowHint];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toThemeAware, toUseBlendedImages, toHotTrack, toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect, toMultiSelect];
  Tree.TreeOptions.MiscOptions := [toFullRepaintOnResize, toWheelPanning];
  AddCol(_('Thao tác'), S(150), False);
  AddCol(_('Đường dẫn'), S(380), False);
  AddCol(_('Dung lượng'), S(90), True);
  AddCol(_('Nguồn sửa'), S(125), False);
  AddCol(_('Đích sửa'), S(125), False);
  AddCol(_('Kết quả'), S(260), False);
  Tree.OnGetText := @TreeGetText;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnDblClick := @TreeDblClick;
  PopTree := TPopupMenu.Create(Self);
  PopTree.Images := MakeImageList(Self, S(16));
  NewMi(_('Mở vị trí ở nguồn'), 'folder-open', @MiRevealSrc);
  NewMi(_('Mở vị trí ở đích'), 'folder-open', @MiRevealDst);
  NewMi(_('Sao chép đường dẫn'), 'copy', @MiCopyPath);
  Tree.PopupMenu := PopTree;
end;

procedure TCopyPanel.LayoutSide(Sender: TObject);
var
  w, y, i: Integer;
begin
  w := Side.ClientWidth - S(16);
  for i := 0 to Side.ControlCount - 1 do
    if (Side.Controls[i] is TLabel) and (Side.Controls[i].Tag = 1) then
      Side.Controls[i].SetBounds(S(8), S(10), w, S(20));
  y := S(34);
  LbJobs.SetBounds(S(8), y, w, Max(S(60), Side.ClientHeight - y - S(80)));
  y := Side.ClientHeight - S(72);
  BtnNew.SetBounds(S(8), y, w - S(36), S(28));
  BtnDel.SetBounds(S(8) + w - S(30), y, S(30), S(28));
  BtnSched.SetBounds(S(8), y + S(34), w, S(28));
end;

procedure TCopyPanel.LayoutForm(Sender: TObject);
var
  lw, x, y, w, h, half, gap, i, mw, ew, l1, l2: Integer;
  chks: array[0..3] of TCheckBox;

  procedure Row(ALbl: TLabel; C: TControl; X0, AW: Integer; ALw: Integer = -1);
  begin
    if ALw < 0 then
      ALw := lw;
    ALbl.SetBounds(X0, y + S(5), ALw, S(20));
    C.SetBounds(X0 + ALw + S(6), y, AW, h);
  end;

begin
  if not Form1.HandleAllocated then
    Exit;
  h := S(28);
  gap := S(8);
  lw := 0;
  for i := 0 to High(Lbl) do
    if (i <> 1) and (i <> 2) then
      lw := Max(lw, HeadW(Lbl[i].Caption) + S(4));
  w := Form1.ClientWidth - S(20);
  half := (w - S(24)) div 2;
  x := S(10);
  // 1: tên | chế độ | bộ chép
  y := S(8);
  mw := 0;
  for i := 0 to CbMode.Items.Count - 1 do
    mw := Max(mw, TextW(CbMode.Items[i]));
  ew := 0;
  for i := 0 to CbEngine.Items.Count - 1 do
    ew := Max(ew, TextW(CbEngine.Items[i]));
  mw := mw + S(40);
  ew := ew + S(40);
  l1 := HeadW(Lbl[1].Caption) + S(4);
  l2 := HeadW(Lbl[2].Caption) + S(4);
  Row(Lbl[0], EdName, x, Max(S(100), w - lw - l1 - l2 - mw - ew - S(54)));
  Row(Lbl[1], CbMode, EdName.Left + EdName.Width + S(18), mw, l1);
  Row(Lbl[2], CbEngine, CbMode.Left + CbMode.Width + S(18), ew, l2);
  // 2: nguồn
  y := y + h + gap;
  Row(Lbl[3], EdSrc, x, w - lw - S(6) - S(36));
  BtnSrc.SetBounds(EdSrc.Left + EdSrc.Width + S(6), y, S(30), h);
  // 3: đích
  y := y + h + gap;
  Row(Lbl[4], EdDst, x, w - lw - S(6) - S(36));
  BtnDst.SetBounds(EdDst.Left + EdDst.Width + S(6), y, S(30), h);
  // 4: trùng tên | file thừa
  y := y + h + gap;
  Row(Lbl[5], CbConflict, x, half - lw - S(6));
  Row(Lbl[6], CbExtras, x + half + S(24), half - lw - S(6));
  Lbl[6].Visible := CbMode.ItemIndex = 2;
  CbExtras.Visible := Lbl[6].Visible;
  // 5: lọc | bỏ qua thư mục
  y := y + h + gap;
  Row(Lbl[7], EdFilter, x, half - lw - S(6));
  Row(Lbl[8], EdExcl, x + half + S(24), half - lw - S(6));
  // 6: tuỳ chọn (xuống dòng khi hẹp)
  y := y + h + gap;
  chks[0] := ChkAcl;
  chks[1] := ChkVerify;
  chks[2] := ChkBackup;
  chks[3] := ChkSub;
  x := S(10);
  for i := 0 to 3 do
  begin
    mw := TextW(chks[i].Caption) + S(28);
    if (x > S(10)) and (x + mw > w + S(10)) then
    begin
      x := S(10);
      y := y + S(26);
    end;
    chks[i].SetBounds(x, y + S(3), mw, S(22));
    x := x + mw + S(14);
  end;
  // 7: nút (phải) + nhãn danh sách chọn (trái)
  y := y + h + gap;
  x := w + S(10);
  for i := 0 to 6 do
  begin
    case i of
      0: with BtnExport do begin x := x - S(30); SetBounds(x, y, S(30), h); end;
      1: with BtnLog do begin x := x - S(36); SetBounds(x, y, S(30), h); end;
      2: with BtnUndo do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      3: with BtnStop do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      4: with BtnRun do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      5: with BtnPlan do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      6: with BtnSave do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
    end;
  end;
  if LblFiles.Visible then
  begin
    if TextW(LblFiles.Caption) + S(20) > BtnSave.Left - S(10) then
    begin
      LblFiles.SetBounds(S(10), y + S(5), w, S(20));
      y := y + S(26);
      for i := 0 to Form1.ControlCount - 1 do
        if Form1.Controls[i] is TTfaButton then
          with Form1.Controls[i] do
            if Top = y - S(26) then
              Top := y;
    end
    else
      LblFiles.SetBounds(S(10), y + S(5), BtnSave.Left - S(20), S(20));
  end;
  Form1.Height := y + h + S(10);
end;

procedure TCopyPanel.LayoutInfo(Sender: TObject);
var
  pw, cw: Integer;
begin
  pw := IfThen(Prog.Visible, S(220), 0);
  cw := TextW(ChkHideSkip.Caption) + S(28);
  ChkHideSkip.SetBounds(InfoBar.ClientWidth - S(10) - cw, S(4), cw, S(22));
  LblInfo.SetBounds(S(10), 0, Max(S(50), InfoBar.ClientWidth - S(30) - pw - cw - S(8)), InfoBar.ClientHeight);
  if Prog.Visible then
    Prog.SetBounds(ChkHideSkip.Left - S(10) - pw, (InfoBar.ClientHeight - S(14)) div 2, pw, S(14));
end;

function SplitSrc(const T: string): TStringArray;
var
  parts: TStringArray;
  i: Integer;
  x: string;
begin
  Result := nil;
  parts := T.Split(['|']);
  for i := 0 to High(parts) do
  begin
    x := Trim(parts[i]);
    if x <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := x;
    end;
  end;
end;

function TCopyPanel.ReadJob: TCopyJob;
begin
  Result := DefaultCopyJob;
  Result.Name := Trim(EdName.Text);
  Result.Sources := SplitSrc(EdSrc.Text);
  Result.Dest := Trim(EdDst.Text);
  Result.Mode := TCopyMode(EnsureRange(CbMode.ItemIndex, 0, 2));
  Result.Conflict := TCopyConflict(EnsureRange(CbConflict.ItemIndex, 0, 4));
  Result.Extras := TCopyExtras(EnsureRange(CbExtras.ItemIndex, 0, 2));
  Result.Engine := TCopyEngine(EnsureRange(CbEngine.ItemIndex, 0, 2));
  Result.Filter := Trim(EdFilter.Text);
  Result.ExcludeDirs := Trim(EdExcl.Text);
  Result.CopyAcl := ChkAcl.Checked;
  Result.Verify := ChkVerify.Checked and ProAllowed(pfCopyVerify);
  Result.BackupOld := ChkBackup.Checked;
  Result.SubPerSource := ChkSub.Checked;
  Result.Files := FFiles;
end;

procedure TCopyPanel.ShowJob(const J: TCopyJob);
begin
  EdName.Text := J.Name;
  EdSrc.Text := string.Join(' | ', J.Sources);
  EdDst.Text := J.Dest;
  CbMode.ItemIndex := Ord(J.Mode);
  CbConflict.ItemIndex := Ord(J.Conflict);
  CbExtras.ItemIndex := Ord(J.Extras);
  CbEngine.ItemIndex := Ord(J.Engine);
  EdFilter.Text := J.Filter;
  EdExcl.Text := J.ExcludeDirs;
  ChkAcl.Checked := J.CopyAcl;
  ChkVerify.Checked := J.Verify;
  ChkBackup.Checked := J.BackupOld;
  ChkSub.Checked := J.SubPerSource;
  FFiles := J.Files;
  LblFiles.Visible := Length(FFiles) > 0;
  LblFiles.Caption := Format(_('Chỉ %s mục chọn từ So sánh thư mục – bấm để bỏ, chép cả thư mục'), [FmtInt(Length(FFiles))]);
  ModeChange(nil);
end;

function TCopyPanel.JobSig(const J: TCopyJob): string;
begin
  Result := string.Join('|', J.Sources) + #1 + J.Dest + #1 + IntToStr(Ord(J.Mode)) + IntToStr(Ord(J.Conflict)) +
    IntToStr(Ord(J.Extras)) + #1 + J.Filter + #1 + J.ExcludeDirs + #1 + BoolToStr(J.SubPerSource, True) + #1 +
    IntToStr(Length(J.Files));
end;

procedure TCopyPanel.RefreshJobs;
var
  keep: string;
  i: Integer;
begin
  keep := '';
  if LbJobs.ItemIndex >= 0 then
    keep := LbJobs.Items[LbJobs.ItemIndex];
  ListCopyJobs(LbJobs.Items);
  for i := 0 to LbJobs.Items.Count - 1 do
    if LbJobs.Items[i] = keep then
      LbJobs.ItemIndex := i;
end;

procedure TCopyPanel.ModeChange(Sender: TObject);
begin
  if (CbMode.ItemIndex = 2) and (Sender <> nil) and not ProAllowed(pfCopyMirror) then
  begin
    CbMode.ItemIndex := 0;
    ProLockedDlg(pfCopyMirror);
  end;
  LayoutForm(nil);
end;

procedure TCopyPanel.JobClick(Sender: TObject);
var
  j: TCopyJob;
begin
  if (LbJobs.ItemIndex < 0) or Busy then
    Exit;
  if LoadCopyJob(LbJobs.Items[LbJobs.ItemIndex], j) then
    ShowJob(j);
  UpdateButtons;
end;

procedure TCopyPanel.NewClick(Sender: TObject);
begin
  LbJobs.ClearSelection;
  ShowJob(DefaultCopyJob);
  FreePlans;
  FillRows;
  UpdateInfo;
  UpdateButtons;
end;

procedure TCopyPanel.DelClick(Sender: TObject);
var
  names: TStringArray;
  i: Integer;
  e: string;
begin
  if not SelectedJobs(names) then
    Exit;
  if MessageDlg(_('Xoá tác vụ'), Format(_('Xoá %d tác vụ đã lưu? (Không đụng tới file; lịch chạy của tác vụ cũng bị gỡ.)'),
    [Length(names)]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  for i := 0 to High(names) do
  begin
    if CopyJobScheduled(names[i]) then
      ScheduleCopyJob(names[i], 0, 0, '', e);
    DeleteCopyJob(names[i]);
  end;
  RefreshJobs;
  UpdateButtons;
end;

procedure TCopyPanel.SaveClick(Sender: TObject);
var
  j: TCopyJob;
  nm: string;
begin
  j := ReadJob;
  if j.Name = '' then
  begin
    nm := '';
    if not InputQuery(_('Lưu tác vụ'), _('Tên tác vụ:'), nm) or (Trim(nm) = '') then
      Exit;
    j.Name := Trim(nm);
    EdName.Text := j.Name;
  end;
  if Length(j.Files) > 0 then
  begin
    MessageDlg(_('Lưu tác vụ'), _('Tác vụ đang chép theo danh sách từ So sánh thư mục – danh sách không được lưu, tác vụ đã lưu sẽ chép cả thư mục.'),
      mtInformation, [mbOK], 0);
    j.Files := nil;
  end;
  SaveCopyJob(j);
  RefreshJobs;
  LbJobs.ClearSelection;
  LbJobs.ItemIndex := LbJobs.Items.IndexOf(j.Name);
  if LbJobs.ItemIndex >= 0 then
    LbJobs.Selected[LbJobs.ItemIndex] := True;
  UpdateButtons;
end;

procedure TCopyPanel.SchedClick(Sender: TObject);
var
  f: TForm;
  rg: TRadioGroup;
  cbDay: TComboBox;
  edT: TEdit;
  lb, lbCmd: TLabel;
  bOk, bCancel: TButton;
  nm, err: string;
  sched: Boolean;
  i: Integer;
begin
  if (LbJobs.ItemIndex < 0) or (LbJobs.SelCount <> 1) then
  begin
    MessageDlg(_('Lịch chạy'), _('Lưu tác vụ rồi chọn đúng một tác vụ trong danh sách để đặt lịch.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if not ProAllowed(pfCopySchedule) then
  begin
    ProLockedDlg(pfCopySchedule);
    Exit;
  end;
  nm := LbJobs.Items[LbJobs.ItemIndex];
  // lịch dùng chung: Cài đặt › Lịch & tác vụ (nhật ký, chạy bù, email…); lưu xong gỡ tác vụ kiểu cũ (nếu có)
  if Assigned(JobScheduleHook) then
  begin
    if JobScheduleHook(jkCopy, nm) and CopyJobScheduled(nm) then
      ScheduleCopyJob(nm, 0, 0, '', err);
    Exit;
  end;
  sched := CopyJobScheduled(nm);
  f := TForm.CreateNew(nil);
  try
    f.Caption := _('Lịch chạy – ') + nm;
    f.Position := poOwnerFormCenter;
    f.BorderStyle := bsDialog;
    f.ClientWidth := S(460);
    f.ClientHeight := S(250);
    f.Font.Name := UIFontBody;
    rg := TRadioGroup.Create(f);
    rg.Parent := f;
    rg.SetBounds(S(12), S(10), S(200), S(100));
    rg.Caption := _('Chạy');
    rg.Items.Add(_('Không theo lịch'));
    rg.Items.Add(_('Hằng ngày'));
    rg.Items.Add(_('Hằng tuần'));
    rg.ItemIndex := IfThen(sched, 1, 1);
    lb := TLabel.Create(f);
    lb.Parent := f;
    lb.SetBounds(S(228), S(22), S(80), S(20));
    lb.Caption := _('Lúc (HH:MM)');
    edT := TEdit.Create(f);
    edT.Parent := f;
    edT.SetBounds(S(330), S(18), S(110), S(26));
    edT.Text := '22:00';
    lb := TLabel.Create(f);
    lb.Parent := f;
    lb.SetBounds(S(228), S(60), S(80), S(20));
    lb.Caption := _('Thứ');
    cbDay := TComboBox.Create(f);
    cbDay.Parent := f;
    cbDay.Style := csDropDownList;
    cbDay.SetBounds(S(330), S(56), S(110), S(26));
    for i := 2 to 7 do
      cbDay.Items.Add(_('Thứ ') + IntToStr(i));
    cbDay.Items.Add(_('Chủ nhật'));
    cbDay.ItemIndex := 5;
    lbCmd := TLabel.Create(f);
    lbCmd.Parent := f;
    lbCmd.WordWrap := True;
    lbCmd.AutoSize := False;
    lbCmd.SetBounds(S(12), S(120), S(436), S(80));
    lbCmd.Caption := IfThen(sched, _('Đang có lịch trong Task Scheduler.') + ' ', '') +
      _('Lệnh chạy (tài khoản hiện tại, quyền cao nhất):') + LineEnding + CopyJobCommand(nm) + LineEnding +
      _('Tác vụ chạy theo lịch dùng cấu hình đã lưu; file thừa (đồng bộ một chiều) xử lý như đã chọn.');
    bOk := TButton.Create(f);
    bOk.Parent := f;
    bOk.Caption := 'OK';
    bOk.ModalResult := mrOk;
    bOk.Default := True;
    bOk.SetBounds(S(270), S(210), S(84), S(30));
    bCancel := TButton.Create(f);
    bCancel.Parent := f;
    bCancel.Caption := _('Huỷ');
    bCancel.ModalResult := mrCancel;
    bCancel.Cancel := True;
    bCancel.SetBounds(S(364), S(210), S(84), S(30));
    if f.ShowModal <> mrOk then
      Exit;
    if ScheduleCopyJob(nm, rg.ItemIndex, cbDay.ItemIndex + 1, Trim(edT.Text), err) then
      MessageDlg(_('Lịch chạy'), IfThen(rg.ItemIndex = 0, _('Đã gỡ lịch chạy.'), _('Đã đặt lịch trong Task Scheduler: ') +
        CopyJobTaskName(nm)), mtInformation, [mbOK], 0)
    else
      MessageDlg(_('Lịch chạy'), err, mtWarning, [mbOK], 0);
  finally
    f.Free;
  end;
end;

procedure TCopyPanel.SrcClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Thêm thư mục nguồn');
    if d.Execute then
    begin
      if Trim(EdSrc.Text) = '' then
        EdSrc.Text := d.FileName
      else
      begin
        EdSrc.Text := Trim(EdSrc.Text) + ' | ' + d.FileName;
        ChkSub.Checked := True;
      end;
    end;
  finally
    d.Free;
  end;
end;

procedure TCopyPanel.DstClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục đích');
    if DirectoryExists(EdDst.Text) then
      d.InitialDir := EdDst.Text;
    if d.Execute then
      EdDst.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TCopyPanel.ClearFilesClick(Sender: TObject);
begin
  FFiles := nil;
  LblFiles.Visible := False;
  LayoutForm(nil);
end;

function TCopyPanel.SelectedJobs(out Jobs: TStringArray): Boolean;
var
  i: Integer;
begin
  Jobs := nil;
  for i := 0 to LbJobs.Items.Count - 1 do
    if LbJobs.Selected[i] then
    begin
      SetLength(Jobs, Length(Jobs) + 1);
      Jobs[High(Jobs)] := LbJobs.Items[i];
    end;
  Result := Length(Jobs) > 0;
end;

procedure TCopyPanel.FreePlans;
var
  i: Integer;
begin
  for i := 0 to High(FPlans) do
    FPlans[i].Free;
  FPlans := nil;
  FRows := nil;
  FPlanSig := '';
end;

procedure TCopyPanel.StartThread(const AJobs: array of TCopyJob; ARun: Boolean);
var
  i: Integer;
begin
  FreeAndNil(FOld);
  FThread := TCopyThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.RunMode := ARun;
  if ARun then
  begin
    SetLength(FThread.Plans, Length(FPlans));
    for i := 0 to High(FPlans) do
      FThread.Plans[i] := FPlans[i];
  end
  else
  begin
    SetLength(FThread.Jobs, Length(AJobs));
    for i := 0 to High(AJobs) do
      FThread.Jobs[i] := AJobs[i];
  end;
  FThread.OnTerminate := @ThreadDone;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  Timer.Enabled := True;
  FThread.Start;
  UpdateButtons;
  TimerTick(nil);
end;

{ jobs: các tác vụ chọn trong danh sách (≥ 2) hoặc tác vụ đang soạn }
procedure TCopyPanel.PlanClick(Sender: TObject);
var
  names: TStringArray;
  jobs: array of TCopyJob;
  j: TCopyJob;
  i: Integer;
  e: string;
begin
  if Busy then
    Exit;
  jobs := nil;
  if SelectedJobs(names) and (Length(names) > 1) then
  begin
    for i := 0 to High(names) do
      if LoadCopyJob(names[i], j) then
      begin
        SetLength(jobs, Length(jobs) + 1);
        jobs[High(jobs)] := j;
      end;
  end
  else
  begin
    SetLength(jobs, 1);
    jobs[0] := ReadJob;
  end;
  for i := 0 to High(jobs) do
  begin
    if (jobs[i].Mode = cmMirror) and not ProAllowed(pfCopyMirror) then
    begin
      ProLockedDlg(pfCopyMirror);
      Exit;
    end;
    e := CopyJobProblem(jobs[i]);
    if e <> '' then
    begin
      MessageDlg(_('Sao chép & di chuyển'), IfThen(jobs[i].Name <> '', jobs[i].Name + ': ', '') + e, mtWarning, [mbOK], 0);
      FPendingRun := False;
      Exit;
    end;
  end;
  FreePlans;
  FillRows;
  if Length(jobs) = 1 then
    FPlanSig := JobSig(jobs[0])
  else
    FPlanSig := 'queue:' + string.Join('|', names);
  StartThread(jobs, False);
end;

function TCopyPanel.ConfirmRun: Boolean;
var
  i, nf, ne, nd: Integer;
  b, be: Int64;
  s, ex: string;
  mirror: Boolean;
begin
  nf := 0;
  ne := 0;
  nd := 0;
  b := 0;
  be := 0;
  mirror := False;
  ex := '';
  if GetEnvironmentVariable('TFA_COPY_RUN') <> '' then
    Exit(True);   // chạy thử tự động (DemoPlan): chạy thật ngay sau chạy thử, không hỏi
  for i := 0 to High(FPlans) do
  begin
    Inc(nf, FPlans[i].NFiles);
    Inc(nd, FPlans[i].NDirs);
    Inc(b, FPlans[i].BytesToCopy);
    if FPlans[i].Job.Mode = cmMirror then
    begin
      Inc(ne, FPlans[i].NExtra);
      Inc(be, FPlans[i].BytesExtra);
      if (FPlans[i].NExtra > 0) then
      begin
        mirror := True;
        ex := CopyExtrasName(FPlans[i].Job.Extras);
      end;
    end;
  end;
  if (nf = 0) and (nd = 0) and (ne = 0) then
  begin
    MessageDlg(_('Sao chép & di chuyển'), _('Không có gì cần làm – đích đã đủ.'), mtInformation, [mbOK], 0);
    Exit(False);
  end;
  s := IfThen(Length(FPlans) > 1, Format(_('Chạy lần lượt %d tác vụ.'), [Length(FPlans)]) + LineEnding, '') +
    Format(_('%s: %s file (%s) · %s thư mục mới.'), [CopyModeName(FPlans[0].Job.Mode), FmtInt(nf), FmtSize(b), FmtInt(nd)]);
  if FPlans[0].Job.Mode = cmMove then
    s := s + LineEnding + _('File nguồn bị xoá sau khi đã chép đủ sang đích.');
  if mirror then
    s := s + LineEnding + LineEnding + Format(_('File thừa ở đích: %s mục (%s) → %s.'), [FmtInt(ne), FmtSize(be), ex]);
  s := s + LineEnding + LineEnding + _('Mọi thao tác được ghi nhật ký; Hoàn tác trả lại được (trừ file đã vào Thùng rác). Tiếp tục?');
  Result := MessageDlg(_('Xác nhận'), s, mtWarning, [mbYes, mbNo], 0) = mrYes;
end;

procedure TCopyPanel.RunClick(Sender: TObject);
var
  names: TStringArray;
  cur: string;
begin
  if Busy then
    Exit;
  if SelectedJobs(names) and (Length(names) > 1) then
    cur := 'queue:' + string.Join('|', names)
  else
    cur := JobSig(ReadJob);
  // chưa có kế hoạch cho cấu hình hiện tại → chạy thử trước rồi mới hỏi
  if (Length(FPlans) = 0) or (cur <> FPlanSig) then
  begin
    FPendingRun := True;
    PlanClick(nil);
    Exit;
  end;
  if not ConfirmRun then
    Exit;
  StartThread([], True);
end;

procedure TCopyPanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
end;

procedure TCopyPanel.TimerTick(Sender: TObject);
var
  t: TCopyThread;
  n: Integer;
begin
  t := FThread;
  if t = nil then
    Exit;
  n := Max(Length(t.Jobs), Length(t.Plans));
  if not t.RunMode then
  begin
    LblInfo.Caption := Format(_('Chạy thử – đang quét nguồn và đích: %s file…'), [FmtInt(t.PDoneN)]) +
      IfThen(n > 1, Format(' (%d / %d)', [t.Cur + 1, n]), '');
    Prog.Style := pbstMarquee;
  end
  else
  begin
    LblInfo.Caption := Format(_('Đang chạy: %s / %s file · %s / %s'), [FmtInt(t.PDoneN), FmtInt(t.PTotalN),
      FmtSize(t.PDoneB), FmtSize(t.PTotalB)]) + IfThen(n > 1, Format(' (%d / %d)', [t.Cur + 1, n]), '');
    Prog.Style := pbstNormal;
    if t.PTotalB > 0 then
      Prog.Position := Round(Min(1.0, t.PDoneB / t.PTotalB) * 1000);
    Tree.Invalidate;
  end;
end;

procedure TCopyPanel.ThreadDone(Sender: TObject);
var
  t: TCopyThread;
  i, d, f: Integer;
  s: string;
begin
  t := FThread;
  FThread := nil;
  Timer.Enabled := False;
  Prog.Visible := False;
  LayoutInfo(nil);
  if t = nil then
    Exit;
  FOld := t;
  if t.Err <> '' then
    MessageDlg(_('Sao chép & di chuyển'), _('Lỗi: ') + t.Err, mtError, [mbOK], 0);
  if not t.RunMode then
  begin
    if t.Err <> '' then
      FPendingRun := False;   // chạy thử lỗi giữa chừng → kế hoạch thiếu, không chạy thật
    SetLength(FPlans, 0);
    for i := 0 to High(t.Plans) do
      if t.Plans[i] <> nil then
      begin
        SetLength(FPlans, Length(FPlans) + 1);
        FPlans[High(FPlans)] := t.Plans[i];
      end;
    t.Plans := nil;
    FillRows;
    UpdateInfo;
    UpdateButtons;
    if t.Cancel then
    begin
      FPendingRun := False;
      FreePlans;
      FillRows;
      LblInfo.Caption := _('Đã dừng chạy thử.');
    end
    else if FPendingRun then
      // hỏi & chạy thật sau khi OnTerminate xong – StartThread giải phóng FOld (chính luồng đang gọi OnTerminate)
      // ngay trong OnTerminate thì WaitFor chờ chính nó mãi
      Application.QueueAsyncCall(@PendingRunAsync, 0);
    Exit;
  end;
  // chạy xong
  d := 0;
  f := 0;
  s := '';
  for i := 0 to High(t.Stats) do
  begin
    Inc(d, t.Stats[i].Done);
    Inc(f, t.Stats[i].Failed);
    FLastLog := t.Stats[i].LogFile;
    if t.Stats[i].QuarDir <> '' then
      s := s + LineEnding + _('Cách ly: ') + t.Stats[i].QuarDir;
  end;
  t.Plans := nil;
  FPlanSig := '';   // kế hoạch đã dùng – chạy lại phải chạy thử lại
  FillRows;
  UpdateInfo;
  UpdateButtons;
  if t.Cancel then
    LblInfo.Caption := Format(_('Đã dừng: %d mục xong, %d lỗi – chạy lại sẽ làm tiếp phần còn lại.'), [d, f])
  else
    LblInfo.Caption := Format(_('Xong: %d mục · %d lỗi'), [d, f]) + IfThen(Length(t.Stats) > 0,
      ' · ' + FmtSize(t.Stats[0].Bytes) + ' · ' + FmtDuration(t.Stats[0].ElapsedMs) + ' (' +
      CopyEngineName(t.Stats[0].EngineUsed) + ')', '');
  if (f > 0) and not t.Cancel then
    MessageDlg(_('Sao chép & di chuyển'), Format(_('%d mục lỗi – xem cột Kết quả và nhật ký:'), [f]) + LineEnding + FLastLog + s,
      mtWarning, [mbOK], 0);
end;

procedure TCopyPanel.FillRows;
var
  p, i, n: Integer;
  hideSk: Boolean;
begin
  Tree.Clear;
  hideSk := ChkHideSkip.Checked;
  n := 0;
  for p := 0 to High(FPlans) do
    Inc(n, FPlans[p].Count);
  SetLength(FRows, n);
  n := 0;
  for p := 0 to High(FPlans) do
    for i := 0 to FPlans[p].Count - 1 do
      if not hideSk or not (FPlans[p].Items[i].Kind in [ckSame, ckSkip]) or (FPlans[p].Items[i].State = csFailed) then
      begin
        FRows[n].P := p;
        FRows[n].I := i;
        Inc(n);
      end;
  SetLength(FRows, n);
  Tree.RootNodeCount := n;
end;

procedure TCopyPanel.HideSkipClick(Sender: TObject);
begin
  FillRows;
end;

procedure TCopyPanel.UpdateInfo;
var
  i, nf, ns, nsk, ne, nd: Integer;
  b, be: Int64;
  why: string;
begin
  if Busy then
    Exit;
  if Length(FPlans) = 0 then
  begin
    LblInfo.Caption := _('Chọn nguồn, đích rồi bấm Chạy thử để xem kế hoạch – chưa có gì thay đổi.');
    Exit;
  end;
  nf := 0; ns := 0; nsk := 0; ne := 0; nd := 0; b := 0; be := 0;
  for i := 0 to High(FPlans) do
  begin
    Inc(nf, FPlans[i].NFiles);
    Inc(ns, FPlans[i].NSame);
    Inc(nsk, FPlans[i].NSkip);
    Inc(ne, FPlans[i].NExtra);
    Inc(nd, FPlans[i].NDirs);
    Inc(b, FPlans[i].BytesToCopy);
    Inc(be, FPlans[i].BytesExtra);
  end;
  LblInfo.Caption := Format(_('Kế hoạch: %s file cần chép (%s) · %s thư mục mới · %s giống · %s bỏ qua'),
    [FmtInt(nf), FmtSize(b), FmtInt(nd), FmtInt(ns), FmtInt(nsk)]) +
    IfThen(ne > 0, ' · ' + Format(_('%s thừa ở đích (%s)'), [FmtInt(ne), FmtSize(be)]), '');
  if (Length(FPlans) = 1) and (FPlans[0].Job.Engine <> cnBuiltin) then
  begin
    if RobocopyCompatible(FPlans[0].Job, why) then
      LblInfo.Caption := LblInfo.Caption + ' · robocopy'
    else if FPlans[0].Job.Engine = cnRobocopy then
      LblInfo.Caption := LblInfo.Caption + ' · ' + _('bộ chép tích hợp (robocopy: ') + why + ')';
  end;
  if (Length(FPlans) > 0) and (FPlans[0].Errors.Count > 0) then
    LblInfo.Caption := LblInfo.Caption + ' · ' + FPlans[0].Errors[0];
end;

procedure TCopyPanel.UpdateButtons;
var
  b: Boolean;
begin
  b := Busy;
  BtnPlan.Enabled := not b;
  BtnRun.Enabled := not b;
  BtnStop.Enabled := b;
  BtnSave.Enabled := not b;
  BtnNew.Enabled := not b;
  BtnDel.Enabled := not b and (LbJobs.SelCount > 0);
  BtnSched.Enabled := not b and (LbJobs.SelCount = 1);
  BtnUndo.Enabled := not b;
  BtnExport.Enabled := not b and (Length(FPlans) > 0);
end;

function TCopyPanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TCopyPanel.StopAndWait;
var
  i: Integer;
begin
  if FThread <> nil then
  begin
    FThread.Cancel := True;
    FThread.WaitFor;
    FThread.OnTerminate := nil;
    if not FThread.RunMode then
      for i := 0 to High(FThread.Plans) do
        FThread.Plans[i].Free;
    FreeAndNil(FThread);
    Timer.Enabled := False;
  end;
end;

procedure TCopyPanel.Activated;
begin
  LayoutForm(nil);
  LayoutSide(nil);
  LayoutInfo(nil);
end;

procedure TCopyPanel.LoadFromCompare(const A, B: string; const Rels: TStringArray);
var
  j: TCopyJob;
begin
  if Busy then
    Exit;
  j := DefaultCopyJob;
  j.Name := _('Chép phần thiếu');
  j.Sources := [A];
  j.Dest := B;
  j.Conflict := ccSkip;
  j.Files := Rels;
  LbJobs.ClearSelection;
  ShowJob(j);
  FreePlans;
  FillRows;
  PlanClick(nil);
end;

procedure TCopyPanel.StartFromSource(const Src: string);
var
  j: TCopyJob;
begin
  if Busy then
    Exit;
  j := DefaultCopyJob;
  j.Name := ExtractFileName(ExcludeTrailingPathDelimiter(Src));
  j.Sources := [Src];
  LbJobs.ClearSelection;
  ShowJob(j);
  FreePlans;
  FillRows;
end;

procedure TCopyPanel.DemoPlan(const Src, Dst: string; AMode: Integer);
var
  j: TCopyJob;
begin
  j := DefaultCopyJob;
  j.Name := 'demo';
  j.Sources := [Src];
  j.Dest := Dst;
  j.Mode := TCopyMode(EnsureRange(AMode, 0, 2));
  ShowJob(j);
  PlanClick(nil);
  FPendingRun := GetEnvironmentVariable('TFA_COPY_RUN') <> '';   // TFA_COPY_RUN: chạy thật luôn sau chạy thử
end;

procedure TCopyPanel.UndoClick(Sender: TObject);
const
  DlgKind: array[Boolean] of TMsgDlgType = (mtInformation, mtWarning);
var
  d: TOpenDialog;
  errs: TStringList;
  n: Integer;
  fn: string;
begin
  d := TOpenDialog.Create(Self);
  errs := TStringList.Create;
  try
    d.Title := _('Chọn nhật ký lần chạy cần hoàn tác');
    d.Filter := _('Nhật ký sao chép') + ' (*.csv)|*.csv';
    d.InitialDir := CopyLogDir;
    if FLastLog <> '' then
      d.FileName := FLastLog;
    if not d.Execute then
      Exit;
    fn := d.FileName;
    if MessageDlg(_('Hoàn tác'), _('Hoàn tác lần chạy theo nhật ký:') + LineEnding + fn + LineEnding + LineEnding +
      _('Gỡ bản đã chép (nếu chưa bị sửa), dời ngược file đã di chuyển, trả bản cũ / file thừa từ thư mục cách ly. Tiếp tục?'),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    Screen.Cursor := crHourGlass;
    try
      UndoCopyRun(fn, errs, n);
    finally
      Screen.Cursor := crDefault;
    end;
    MessageDlg(_('Hoàn tác'), Format(_('Đã hoàn tác %d mục.'), [n]) +
      IfThen(errs.Count > 0, LineEnding + LineEnding + Format(_('%d mục không hoàn tác được:'), [errs.Count]) + LineEnding +
      Copy(errs.Text, 1, 1500), ''), DlgKind[errs.Count > 0], [mbOK], 0);
    FreePlans;
    FillRows;
    UpdateInfo;
  finally
    errs.Free;
    d.Free;
  end;
end;

procedure TCopyPanel.LogClick(Sender: TObject);
begin
  ForceDirectories(CopyLogDir);
  ShellOpen(CopyLogDir);
end;

procedure TCopyPanel.ExportClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if Length(FPlans) = 0 then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất kế hoạch (CSV)');
    d.Filter := 'CSV (*.csv)|*.csv';
    d.DefaultExt := 'csv';
    d.FileName := 'ke-hoach-sao-chep_' + FormatDateTime('yyyy-mm-dd', Now) + '.csv';
    d.Options := d.Options + [ofOverwritePrompt];
    if d.Execute then
    begin
      WriteCopyPlanCsv(FPlans[0], d.FileName);
      RevealInExplorer(d.FileName);
    end;
  finally
    d.Free;
  end;
end;

function TCopyPanel.ItemOf(Node: PVirtualNode; out P: TCopyPlan): Integer;
var
  r: TCopyRow;
begin
  Result := -1;
  P := nil;
  if (Node = nil) or (Integer(Node^.Index) >= Length(FRows)) then
    Exit;
  r := FRows[Node^.Index];
  if (r.P > High(FPlans)) or (r.I >= FPlans[r.P].Count) then
    Exit;
  P := FPlans[r.P];
  Result := r.I;
end;

procedure TCopyPanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  p: TCopyPlan;
  i: Integer;

  function T(D: TDateTime): string;
  begin
    if D = 0 then
      Result := ''
    else
      Result := FmtDate(D);
  end;

begin
  CellText := '';
  i := ItemOf(Node, p);
  if i < 0 then
    Exit;
  with p.Items[i] do
    case Column of
      COL_ACT: CellText := CopyKindName(Kind, p.Job.Mode);
      COL_PATH:
        begin
          CellText := IfThen(Length(FPlans) > 1, IfThen(p.Job.Name <> '', p.Job.Name, '#') + ': ', '') + Rel;
          if Kind = ckRename then
            CellText := CellText + '  →  ' + ExtractFileName(Dst);
          if Kind in [ckDir, ckExtraDir] then
            CellText := CellText + PathDelim;
        end;
      COL_SIZE: if Kind <> ckDir then CellText := FmtSize(Size);
      COL_SRCT: CellText := T(SrcTime);
      COL_DSTT: CellText := T(DstTime);
      COL_RES:
        case State of
          csDone: CellText := 'OK' + IfThen(Note <> '', ' · ' + Note, '');
          csFailed: CellText := _('Lỗi: ') + Note;
          csSkippedRun: CellText := _('giữ nguyên');
        else
          if (Kind in [ckExtra, ckExtraDir]) and (p.Job.Extras = ceKeep) then
            CellText := _('giữ nguyên, chỉ báo cáo')
          else
            CellText := Note;
        end;
    end;
end;

procedure TCopyPanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  p: TCopyPlan;
  i: Integer;
begin
  i := ItemOf(Node, p);
  if i < 0 then
    Exit;
  if Column = COL_ACT then
  begin
    TargetCanvas.Font.Color := KindColor(p.Items[i].Kind);
    TargetCanvas.Font.Style := [fsBold];
  end
  else if Column = COL_RES then
    case p.Items[i].State of
      csDone: TargetCanvas.Font.Color := HexToColor('#15803D');
      csFailed: TargetCanvas.Font.Color := HexToColor('#DC2626');
    end;
end;

procedure TCopyPanel.TreeDblClick(Sender: TObject);
var
  p: TCopyPlan;
  i: Integer;
begin
  i := ItemOf(Tree.FocusedNode, p);
  if i < 0 then
    Exit;
  if p.Items[i].Src <> '' then
    MiRevealSrc(nil)
  else
    MiRevealDst(nil);
end;

procedure TCopyPanel.MiRevealSrc(Sender: TObject);
var
  p: TCopyPlan;
  i: Integer;
begin
  i := ItemOf(Tree.FocusedNode, p);
  if (i >= 0) and (p.Items[i].Src <> '') then
    RevealInExplorer(p.Items[i].Src);
end;

procedure TCopyPanel.MiRevealDst(Sender: TObject);
var
  p: TCopyPlan;
  i: Integer;
begin
  i := ItemOf(Tree.FocusedNode, p);
  if i < 0 then
    Exit;
  if PathExists(p.Items[i].Dst) then
    RevealInExplorer(p.Items[i].Dst)
  else
    ShellOpen(ExtractFileDir(p.Items[i].Dst));
end;

procedure TCopyPanel.MiCopyPath(Sender: TObject);
var
  n: PVirtualNode;
  p: TCopyPlan;
  i: Integer;
  L: TStringList;
begin
  L := TStringList.Create;
  try
    n := Tree.GetFirstSelected;
    while n <> nil do
    begin
      i := ItemOf(n, p);
      if i >= 0 then
        L.Add(IfThen(p.Items[i].Src <> '', p.Items[i].Src, p.Items[i].Dst));
      n := Tree.GetNextSelected(n);
    end;
    if L.Count > 0 then
      Clipboard.AsText := TrimRight(L.Text);
  finally
    L.Free;
  end;
end;

end.
