{ tFolderAudit – Công cụ › So sánh thư mục: so thư mục A với thư mục B, hoặc kiểm tra thư mục theo danh mục SHA-256.
  Chạy nền (quét A, quét B rồi so), lọc theo trạng thái, sắp xếp theo cột, xuất HTML / CSV.
  Dòng kết luận "A đã lưu đủ ở B chưa" (CmpVerdict) + tuỳ chọn tìm ở bất kỳ đâu trong B theo nội dung.
  So sánh chỉ ĐỌC. Thay đổi chỉ khi người dùng bấm: Chép phần thiếu… (Sao chép & di chuyển) ·
  Xoá ở A các file đã có ở B… (PRO – tfa_cmpdel: chỉ file đã xác minh nội dung, cảnh báo nghiêm trọng, nhật ký, hoàn tác cách ly). }
unit tfa_cmppanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Types, Menus, LCLType, Clipbrd,
  laz.VirtualTrees, tfa_model, tfa_profiles, tfa_ui, tfa_cmpdir;

type
  TCmpThread = class(TThread)
  protected
    procedure Execute; override;
  public
    PathA, PathB, ManifestFile: string;
    Opt: TCmpOptions;
    R: TCmpResult;
    Err: string;
    Cancel: Boolean;
    Stage: Integer;          // 1 quét A, 2 quét B / đọc danh mục, 3 so, 4 đọc nội dung
    PFiles, PDone, PTotal: Int64;
    procedure Prog(const AStage: string; Done, Total: Int64; var ACancel: Boolean);
  end;

  TGetRootPathFunc = function: string of object;

  TCopyMissingEvent = procedure(const A, B: string; const Rels: TStringArray) of object;

  { TCmpPanel }

  TCmpPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRootPath: TGetRootPathFunc;
    FR: TCmpResult;
    FThread: TCmpThread;
    FOld: TCmpThread;
    FIdx: array of Integer;     // dòng đang hiện (sau lọc, đã sắp xếp)
    FSortCol: Integer;
    FSortDesc: Boolean;
    Bar1, InfoBar, VerdictBar, FilterBar, Note: TPanel;
    LblVerdict: TLabel;
    ChkAny: TCheckBox;
    BtnDel: TTfaButton;
    PopDel: TPopupMenu;
    FDeleting, FDelCancel: Boolean;
    LblA: TLabel;
    EdA, EdB: TEdit;
    CbMode: TComboBox;
    BtnA, BtnB, BtnRun, BtnStop, BtnExport, BtnCopy: TTfaButton;
    ChkContent, ChkAcl, ChkSame: TCheckBox;
    ChkF: array[TCmpStatus] of TCheckBox;
    LblInfo: TLabel;
    Prog: TProgressBar;
    Tree: TLazVirtualStringTree;
    PopExport, PopTree: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    procedure LayoutFilter(Sender: TObject);
    procedure ModeChange(Sender: TObject);
    procedure BrowseA(Sender: TObject);
    procedure BrowseB(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure TimerTick(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure ExportBtnClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure ExportCsvClick(Sender: TObject);
    procedure CopyMissingClick(Sender: TObject);
    procedure LayoutVerdict(Sender: TObject);
    procedure DelBtnClick(Sender: TObject);
    procedure DelQuarClick(Sender: TObject);
    procedure DelRecycleClick(Sender: TObject);
    procedure DelDeleteClick(Sender: TObject);
    procedure UndoQuarClick(Sender: TObject);
    procedure DoDelete(Act: Integer);
    procedure DelProgress(Done, Total: Integer; const Path: string);
    procedure SaveOpts;
    procedure ApplyFilter;
    procedure UpdateInfo;
    procedure UpdateButtons;
    function RowOf(Node: PVirtualNode): Integer;
    function SidePath(Row, Side: Integer): string;
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
    procedure TreeDblClick(Sender: TObject);
    procedure TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
    procedure PopTreePopup(Sender: TObject);
    procedure MiRevealA(Sender: TObject);
    procedure MiRevealB(Sender: TObject);
    procedure MiCopyPath(Sender: TObject);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings;
      AGetRootPath: TGetRootPathFunc);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    function Busy: Boolean;
    function Deleting: Boolean;
    procedure DemoCopyMissing;
  public
    OnCopyMissing: TCopyMissingEvent;   // Chép phần thiếu → Sao chép & di chuyển
    procedure Run;
    procedure SetPaths(const A, B: string);
  end;

implementation

uses
  Math, StrUtils, tfa_scan, tfa_manifest, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_i18n, tfa_brand, tfa_dupact,
  tfa_dupwarn, tfa_cmpdel, tfa_services;

type
  { giữ lần so sánh đang chạy + kết quả đang xem khi dựng lại cửa sổ chính – tfa_services }
  TCmpPark = class(TSvcThreadPark)
    R: TCmpResult;
    SortCol: Integer;
    SortDesc: Boolean;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

const
  PARK_CMP = 'cmppanel';  {noi18n}

procedure TCmpPark.StopThread;
begin
  TCmpThread(Th).Cancel := True;
end;

destructor TCmpPark.Destroy;
var
  tr: TCmpResult;
begin
  tr := nil;
  if Th <> nil then
  begin
    StopThread;
    Th.WaitFor;
    tr := TCmpThread(Th).R;
  end;
  inherited Destroy;
  tr.Free;
  R.Free;
end;


const
  COL_STATUS = 0;
  COL_PATH = 1;
  COL_SIZEA = 2;
  COL_SIZEB = 3;
  COL_TIMEA = 4;
  COL_TIMEB = 5;
  COL_DIFF = 6;

function StatusColor(S: TCmpStatus): TColor;
begin
  case S of
    csSame: Result := HexToColor('#15803D');
    csChanged: Result := HexToColor('#B45309');
    csOnlyA: Result := HexToColor('#1D4ED8');
    csOnlyB: Result := HexToColor('#BE185D');
    csElsewhere: Result := HexToColor('#0F766E');
  else
    Result := HexToColor('#DC2626');
  end;
end;

{ ---------- luồng ---------- }

procedure TCmpThread.Prog(const AStage: string; Done, Total: Int64; var ACancel: Boolean);
begin
  if Total > 0 then
    Stage := 4;
  PDone := Done;
  PTotal := Total;
  if Cancel then
    ACancel := True;
end;

procedure TCmpThread.Execute;
var
  ta, tb: TDirNode;
  m: TManifest;
  e: string;

  function Scan(const P: string): TDirNode;
  var
    job: TScanJob;
  begin
    Result := nil;
    job := TScanJob.Create(NormalizeScanPath(P), DefaultScanOptions);
    try
      job.Start;
      while not job.Done do
      begin
        if Cancel then
          job.Cancel;
        PFiles := job.FilesScanned;
        Sleep(50);
      end;
      if not Cancel then
        Result := job.DetachRoot;
    finally
      job.Free;
    end;
  end;

begin
  ta := nil;
  tb := nil;
  m := nil;
  try
    try
      Stage := 1;
      ta := Scan(PathA);
      if Cancel or (ta = nil) then
        Exit;
      Stage := 2;
      PFiles := 0;
      if ManifestFile <> '' then
      begin
        m := LoadManifest(ManifestFile, e);
        if (m = nil) or (e <> '') then
        begin
          Err := e;
          Exit;
        end;
        Stage := 3;
        R := CompareWithManifest(ta, m, ManifestFile, Opt, @Prog);
      end
      else
      begin
        tb := Scan(PathB);
        if Cancel or (tb = nil) then
          Exit;
        Stage := 3;
        R := CompareTrees(ta, tb, Opt, @Prog);
      end;
    except
      on E: Exception do
        Err := E.Message;
    end;
  finally
    ta.Free;
    tb.Free;
    m.Free;
  end;
end;

{ ---------- panel ---------- }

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

function MkChk(AParent: TWinControl; const Cap: string; AChecked: Boolean; AClick: TNotifyEvent): TCheckBox;
begin
  Result := TCheckBox.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.Checked := AChecked;
  Result.OnChange := AClick;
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

constructor TCmpPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings;
  AGetRootPath: TGetRootPathFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  FGetRootPath := AGetRootPath;
  FSortCol := -1;
  BuildUI;
  Timer := TTimer.Create(Self);
  Timer.Enabled := False;
  Timer.Interval := 200;
  Timer.OnTimer := @TimerTick;
  UpdateInfo;
  UpdateButtons;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần so sánh đang chạy / kết quả đang xem (đường dẫn A, B do TUiSnap giữ) }
procedure TCmpPanel.TakeParked;
var
  pk: TCmpPark;
  done: Boolean;
begin
  pk := TCmpPark(SvcTake(PARK_CMP));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    pk.R := nil;
    FSortCol := pk.SortCol;
    FSortDesc := pk.SortDesc;
    FThread := TCmpThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if FThread <> nil then
  begin
    Prog.Visible := True;
    LayoutInfo(nil);
    Timer.Enabled := True;
    TimerTick(nil);
    UpdateButtons;
    if done then
      ThreadDone(FThread);
  end
  else
  begin
    ApplyFilter;
    UpdateInfo;
    UpdateButtons;
  end;
end;

destructor TCmpPanel.Destroy;
var
  pk: TCmpPark;
begin
  if SvcRebuilding and not FDeleting then
  begin
    pk := TCmpPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if Tree <> nil then
      Tree.Clear;
    FIdx := nil;
    pk.R := FR;
    FR := nil;
    pk.SortCol := FSortCol;
    pk.SortDesc := FSortDesc;
    SvcPark(PARK_CMP, pk);
  end;
  StopAndWait;
  FOld.Free;
  FR.Free;
  inherited Destroy;
end;

procedure TCmpPanel.BuildUI;
var
  st: TCmpStatus;

  function NewMi(Menu: TPopupMenu; const Cap, AIcon: string; AClick: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(Menu);
    Result.Caption := Cap;
    Result.OnClick := AClick;
    if AIcon <> '' then
      Result.ImageIndex := AddIconToList(Menu.Images, AIcon, 'D');
    Menu.Items.Add(Result);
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

begin
  // ---- thanh nhập: A | B / danh mục; tuỳ chọn; nút ----
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(80);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  LblA := MkLbl(Bar1, 'A');
  EdA := TEdit.Create(Self);
  EdA.Parent := Bar1;
  EdA.TextHint := _('thư mục A – VD bản gốc');
  EdA.Text := FSettings.VStr('cmp.a', '');
  BtnA := MkBtn(Bar1, bkLight, '', 'folder-open', @BrowseA);
  BtnA.IconOnly := True;
  BtnA.Hint := _('Chọn thư mục A');
  CbMode := TComboBox.Create(Self);
  CbMode.Parent := Bar1;
  CbMode.Style := csDropDownList;
  CbMode.Items.Add(_('so với thư mục B'));
  CbMode.Items.Add(_('so với danh mục SHA-256') + ProSuffix);
  CbMode.ItemIndex := EnsureRange(StrToIntDef(FSettings.VStr('cmp.mode', '0'), 0), 0, 1);
  CbMode.Hint := _('Thư mục B: VD bản sao lưu, bản đã chép sang máy chủ mới.') + LineEnding +
    _('Danh mục SHA-256: file _sha256.csv / .sha256 đã xuất kèm báo cáo trước đó (Xuất báo cáo › Kèm danh mục SHA-256)') +
    LineEnding + _('– kiểm tra file nào đã bị sửa, thiếu hoặc mới thêm so với lúc lập danh mục.');
  CbMode.ShowHint := True;
  CbMode.OnChange := @ModeChange;
  EdB := TEdit.Create(Self);
  EdB.Parent := Bar1;
  EdB.Text := FSettings.VStr('cmp.b', '');
  BtnB := MkBtn(Bar1, bkLight, '', 'folder-open', @BrowseB);
  BtnB.IconOnly := True;
  ChkContent := MkChk(Bar1, _('So nội dung') + ProSuffix, FSettings.VBool('cmp.content', False), nil);
  ChkAny := MkChk(Bar1, _('Tìm ở bất kỳ đâu trong B') + ProSuffix, FSettings.VBool('cmp.anywhere', False), nil);
  ChkAny.Hint := _('File chỉ có ở A (hoặc khác nhau) → tìm bản trùng từng byte ở bất kỳ thư mục nào trong B.') + LineEnding +
    _('Dùng khi ở B đã sắp xếp lại thư mục (VD Ảnh\2024 → Lưu trữ\Ảnh). Luôn so nội dung – chậm hơn.');
  ChkAcl := MkChk(Bar1, _('So quyền NTFS') + ProSuffix, FSettings.VBool('cmp.acl', False), nil);
  ChkAcl.Hint := _('So quyền tường minh (không tính quyền kế thừa) và trạng thái chặn kế thừa của từng thư mục có ở cả hai bên.') +
    LineEnding + _('Hữu ích khi chuyển dữ liệu sang máy chủ mới: kiểm tra quyền đã chép đủ chưa.');
  ChkSame := MkChk(Bar1, _('Liệt kê cả file giống nhau'), FSettings.VBool('cmp.same', False), nil);   // đặt ở thanh lọc (bên phải)
  ChkSame.Hint := _('Mặc định chỉ liệt kê khác biệt (gọn, nhanh với thư mục lớn).');
  BtnRun := MkBtn(Bar1, bkPrimary, _('So sánh'), 'git-compare', @RunClick);
  BtnRun.Hint := _('Quét A và B (hoặc đọc danh mục) rồi so – chỉ đọc, không thay đổi gì');
  BtnStop := MkBtn(Bar1, bkLight, _('Dừng'), 'square', @StopClick);
  BtnExport := MkBtn(Bar1, bkLight, _('Xuất kết quả'), 'file-down', @ExportBtnClick);

  // ---- dòng kết luận "A đã lưu đủ ở B chưa" + thao tác theo kết quả ----
  VerdictBar := TPanel.Create(Self);
  VerdictBar.Parent := Self;
  VerdictBar.Align := alTop;
  VerdictBar.Height := S(40);
  VerdictBar.BevelOuter := bvNone;
  VerdictBar.Visible := False;
  VerdictBar.OnResize := @LayoutVerdict;
  LblVerdict := TLabel.Create(Self);
  LblVerdict.Parent := VerdictBar;
  LblVerdict.ShowAccelChar := False;
  LblVerdict.AutoSize := False;
  LblVerdict.Layout := tlCenter;
  LblVerdict.WordWrap := True;
  LblVerdict.Font.Style := [fsBold];
  BtnCopy := MkBtn(VerdictBar, bkLight, _('Chép phần thiếu…'), 'copy-plus', @CopyMissingClick);
  BtnCopy.Hint := _('Chép các mục chỉ có ở A sang B bằng công cụ Sao chép & di chuyển (chạy thử, xác nhận, nhật ký, hoàn tác)');
  BtnDel := MkBtn(VerdictBar, bkWarn, _('Xoá ở A các file đã có ở B…') + ProSuffix, 'trash-2', @DelBtnClick);
  BtnDel.Hint := _('Giải phóng A sau khi đã lưu sang B: chỉ xử lý file đã xác minh trùng từng byte với bản ở B.') + LineEnding +
    _('Cách ly (hoàn tác được) · Thùng rác · Xoá vĩnh viễn – đọc lại cả hai bên ngay trước khi xoá.');
  PopDel := TPopupMenu.Create(Self);
  PopDel.Images := MakeImageList(Self, S(16));
  NewMi(PopDel, _('Dời vào thư mục cách ly (hoàn tác được)…'), 'folder-lock', @DelQuarClick);
  NewMi(PopDel, _('Chuyển vào Thùng rác…'), 'trash-2', @DelRecycleClick);
  NewMi(PopDel, _('Xoá vĩnh viễn…'), 'octagon-alert', @DelDeleteClick);
  NewMi(PopDel, '-', '', nil);
  NewMi(PopDel, _('Hoàn tác một lần cách ly…'), 'refresh-cw', @UndoQuarClick);

  PopExport := TPopupMenu.Create(Self);
  PopExport.Images := MakeImageList(Self, S(16));
  NewMi(PopExport, _('Báo cáo HTML (in / lưu PDF từ trình duyệt)…'), 'file-text', @ExportHtmlClick);
  NewMi(PopExport, _('Danh sách CSV (Excel) – đủ mọi dòng…'), 'sheet', @ExportCsvClick);

  // ---- dòng thông tin ----
  InfoBar := TPanel.Create(Self);
  InfoBar.Parent := Self;
  InfoBar.Align := alTop;
  InfoBar.Top := Bar1.Height;
  InfoBar.Height := S(30);
  InfoBar.BevelOuter := bvNone;
  InfoBar.Color := HexToColor('#F8FAFC');
  InfoBar.OnResize := @LayoutInfo;
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := InfoBar;
  LblInfo.ShowAccelChar := False;
  LblInfo.Font.Color := ClrText;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  Prog := TProgressBar.Create(Self);
  Prog.Parent := InfoBar;
  Prog.Visible := False;
  Prog.Max := 1000;

  // ---- lọc theo trạng thái ----
  FilterBar := TPanel.Create(Self);
  FilterBar.Parent := Self;
  FilterBar.Align := alTop;
  VerdictBar.Top := InfoBar.Top + InfoBar.Height;
  FilterBar.Top := VerdictBar.Top + VerdictBar.Height;
  FilterBar.Height := S(30);
  FilterBar.BevelOuter := bvNone;
  FilterBar.Color := clWhite;
  FilterBar.OnResize := @LayoutFilter;
  for st := Low(TCmpStatus) to High(TCmpStatus) do
  begin
    ChkF[st] := MkChk(FilterBar, '', st <> csSame, @FilterChange);
    ChkF[st].Font.Color := StatusColor(st);
  end;
  ChkSame.Parent := FilterBar;

  Note := TPanel.Create(Self);
  Note.Parent := Self;
  Note.Align := alBottom;
  Note.Height := S(26);
  Note.BevelOuter := bvNone;
  Note.Color := HexToColor('#F0F9FF');
  Note.Font.Color := HexToColor('#075985');
  Note.Alignment := taLeftJustify;
  Note.Caption := '   ' + _('So sánh chỉ đọc – chỉ thay đổi khi bấm Chép phần thiếu… / Xoá ở A… · Ngày sửa lệch ≤ 2 giây coi như bằng (ổ FAT / NAS).');

  // ---- danh sách ----
  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize, hoShowHint, hoShowSortGlyphs];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toThemeAware, toUseBlendedImages, toHotTrack, toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect, toMultiSelect];
  Tree.TreeOptions.MiscOptions := [toFullRepaintOnResize, toWheelPanning];
  Tree.HintMode := hmTooltip;
  Tree.ShowHint := True;
  AddCol(_('Trạng thái'), S(130), False);
  AddCol(_('Đường dẫn'), S(340), False);
  AddCol(_('Dung lượng A'), S(95), True);
  AddCol(_('Dung lượng B'), S(95), True);
  AddCol(_('Sửa lần cuối A'), S(125), False);
  AddCol(_('Sửa lần cuối B'), S(125), False);
  AddCol(_('Khác biệt'), S(320), False);
  Tree.OnGetText := @TreeGetText;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnHeaderClick := @TreeHeaderClick;
  Tree.OnDblClick := @TreeDblClick;
  Tree.OnGetHint := @TreeGetHint;
  PopTree := TPopupMenu.Create(Self);
  PopTree.Images := MakeImageList(Self, S(16));
  PopTree.OnPopup := @PopTreePopup;
  NewMi(PopTree, _('Mở vị trí ở A'), 'folder-open', @MiRevealA);
  NewMi(PopTree, _('Mở vị trí ở B'), 'folder-open', @MiRevealB);
  NewMi(PopTree, _('Sao chép đường dẫn'), 'copy', @MiCopyPath);
  Tree.PopupMenu := PopTree;
  ModeChange(nil);
end;

procedure TCmpPanel.LayoutBar(Sender: TObject);
var
  x, y, h, w, wm, ed: Integer;

  procedure Place(C: TControl; AW: Integer);
  begin
    C.SetBounds(x, y, AW, h);
    x := x + AW + S(8);
  end;

begin
  if not Bar1.HandleAllocated then
    Exit;
  h := S(28);
  // hàng 1: A [...] [📁]  [chế độ]  [...] [📁]
  y := S(8);
  x := S(10);
  w := Bar1.ClientWidth;
  LblA.SetBounds(x, y + S(5), TextW(LblA.Caption) + S(8), S(20));
  x := x + LblA.Width + S(4);
  wm := TextW(CbMode.Items[1]) + S(44);
  ed := Max(S(120), (w - x - S(10) - 2 * (S(30) + S(8)) - (wm + S(8)) - S(8)) div 2);
  Place(EdA, ed);
  Place(BtnA, S(30));
  Place(CbMode, wm);
  Place(EdB, ed);
  Place(BtnB, S(30));
  // hàng 2: tuỳ chọn + nút
  y := S(44);
  x := S(10);
  Place(ChkContent, TextW(ChkContent.Caption) + S(28));
  if ChkAny.Visible then
    Place(ChkAny, TextW(ChkAny.Caption) + S(28));
  if ChkAcl.Visible then
    Place(ChkAcl, TextW(ChkAcl.Caption) + S(28));
  x := Max(x + S(8), w - S(10) - BtnRun.Width - BtnStop.Width - BtnExport.Width - 2 * S(8));
  Place(BtnRun, BtnRun.Width);
  Place(BtnStop, BtnStop.Width);
  Place(BtnExport, BtnExport.Width);
end;

procedure TCmpPanel.LayoutVerdict(Sender: TObject);
var
  x, h: Integer;
begin
  h := S(28);
  // đo lại chữ khi thanh đã hiện (lúc tạo thanh còn ẩn – đo sai, chữ bị cắt)
  if VerdictBar.HandleAllocated then
  begin
    BtnDel.FitWidth;
    BtnCopy.FitWidth;
  end;
  x := VerdictBar.ClientWidth - S(10);
  BtnDel.SetBounds(x - BtnDel.Width, (VerdictBar.ClientHeight - h) div 2, BtnDel.Width, h);
  x := BtnDel.Left - S(8);
  BtnCopy.SetBounds(x - BtnCopy.Width, (VerdictBar.ClientHeight - h) div 2, BtnCopy.Width, h);
  LblVerdict.SetBounds(S(10), 0, Max(S(60), BtnCopy.Left - S(20)), VerdictBar.ClientHeight);
end;

procedure TCmpPanel.LayoutInfo(Sender: TObject);
var
  pw: Integer;
begin
  pw := IfThen(Prog.Visible, S(220), 0);
  LblInfo.SetBounds(S(10), 0, Max(S(50), InfoBar.ClientWidth - S(20) - pw - S(8)), InfoBar.ClientHeight);
  if Prog.Visible then
    Prog.SetBounds(InfoBar.ClientWidth - S(10) - pw, (InfoBar.ClientHeight - S(14)) div 2, pw, S(14));
end;

procedure TCmpPanel.LayoutFilter(Sender: TObject);
var
  x: Integer;
  st: TCmpStatus;
begin
  x := S(10);
  for st := Low(TCmpStatus) to High(TCmpStatus) do
  begin
    ChkF[st].Visible := ((st <> csError) or ((FR <> nil) and (FR.NError > 0))) and
      ((st <> csElsewhere) or ((FR <> nil) and FR.Opt.Anywhere));
    if not ChkF[st].Visible then
      Continue;
    ChkF[st].SetBounds(x, S(4), TextW(ChkF[st].Caption) + S(28), S(22));
    x := x + ChkF[st].Width + S(14);
  end;
  ChkSame.SetBounds(Max(x, FilterBar.ClientWidth - S(10) - TextW(ChkSame.Caption) - S(28)), S(4),
    TextW(ChkSame.Caption) + S(28), S(22));
end;

procedure TCmpPanel.ModeChange(Sender: TObject);
var
  mf: Boolean;
begin
  mf := CbMode.ItemIndex = 1;
  LblA.Caption := IfThen(mf, _('Thư mục'), 'A');
  EdB.TextHint := IfThen(mf, _('file danh mục (_sha256.csv / .sha256)'), _('thư mục B – VD bản sao lưu'));
  BtnB.Icon := IfThen(mf, 'file-search', 'folder-open');
  BtnB.Hint := IfThen(mf, _('Chọn file danh mục'), _('Chọn thư mục B'));
  ChkAcl.Visible := not mf;
  ChkAny.Visible := not mf;
  if mf then
  begin
    ChkContent.Caption := _('Đọc lại SHA-256') + ProSuffix;
    ChkContent.Hint := _('Đọc lại nội dung từng file và so mã SHA-256 với danh mục (chậm – đọc toàn bộ dữ liệu).') +
      LineEnding + _('Bỏ chọn: chỉ so dung lượng + ngày sửa (nhanh).');
  end
  else
  begin
    ChkContent.Caption := _('So nội dung') + ProSuffix;
    ChkContent.Hint := _('Đọc và so từng byte các file cùng tên, cùng dung lượng (chậm – đọc dữ liệu cả hai bên).') +
      LineEnding + _('Bỏ chọn: chỉ so tên + dung lượng + ngày sửa (nhanh).');
  end;
  if Sender <> nil then
    FSettings.SetV('cmp.mode', IntToStr(CbMode.ItemIndex));
  LayoutBar(nil);
end;

procedure TCmpPanel.BrowseA(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục A');
    if DirectoryExists(EdA.Text) then
      d.InitialDir := EdA.Text;
    if d.Execute then
      EdA.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TCmpPanel.BrowseB(Sender: TObject);
var
  d: TSelectDirectoryDialog;
  o: TOpenDialog;
begin
  if CbMode.ItemIndex = 1 then
  begin
    o := TOpenDialog.Create(Self);
    try
      o.Title := _('Chọn file danh mục SHA-256');
      o.Filter := _('Danh mục SHA-256') + ' (*_sha256.csv;*.sha256;*.csv)|*_sha256.csv;*.sha256;*.csv|' + _('Mọi file') + '|*.*';
      if FileExists(EdB.Text) then
        o.InitialDir := ExtractFileDir(EdB.Text);
      if o.Execute then
        EdB.Text := o.FileName;
    finally
      o.Free;
    end;
  end
  else
  begin
    d := TSelectDirectoryDialog.Create(Self);
    try
      d.Title := _('Chọn thư mục B');
      if DirectoryExists(EdB.Text) then
        d.InitialDir := EdB.Text;
      if d.Execute then
        EdB.Text := d.FileName;
    finally
      d.Free;
    end;
  end;
end;

procedure TCmpPanel.SaveOpts;
begin
  FSettings.SetV('cmp.a', EdA.Text);
  FSettings.SetV('cmp.b', EdB.Text);
  FSettings.SetV('cmp.mode', IntToStr(CbMode.ItemIndex));
  FSettings.SetVBool('cmp.content', ChkContent.Checked);
  FSettings.SetVBool('cmp.anywhere', ChkAny.Checked);
  FSettings.SetVBool('cmp.acl', ChkAcl.Checked);
  FSettings.SetVBool('cmp.same', ChkSame.Checked);
end;

procedure TCmpPanel.Activated;
begin
  if (Trim(EdA.Text) = '') and Assigned(FGetRootPath) then
    EdA.Text := FGetRootPath();
  LayoutBar(nil);
  LayoutFilter(nil);
end;

procedure TCmpPanel.SetPaths(const A, B: string);
begin
  EdA.Text := A;
  EdB.Text := B;
  CbMode.ItemIndex := IfThen(FileExists(B) and not DirectoryExists(B), 1, 0);
  ModeChange(nil);
end;

function TCmpPanel.Deleting: Boolean;
begin
  Result := FDeleting;
end;

function TCmpPanel.Busy: Boolean;
begin
  Result := (FThread <> nil) or FDeleting;
end;

procedure TCmpPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.Cancel := True;
    FThread.WaitFor;
    FThread.OnTerminate := nil;
    FreeAndNil(FThread);
    Timer.Enabled := False;
  end;
end;

procedure TCmpPanel.RunClick(Sender: TObject);
begin
  Run;
end;

procedure TCmpPanel.Run;
var
  a, b: string;
  mf: Boolean;
begin
  if Busy then
    Exit;
  a := Trim(EdA.Text);
  b := Trim(EdB.Text);
  mf := CbMode.ItemIndex = 1;
  if (a = '') or not DirectoryExists(a) then
  begin
    MessageDlg(_('So sánh thư mục'), _('Chọn thư mục A (thư mục có thật trên máy / mạng).'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if mf and not FileExists(b) then
  begin
    MessageDlg(_('So sánh thư mục'), _('Chọn file danh mục SHA-256 (_sha256.csv hoặc .sha256).'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if not mf and ((b = '') or not DirectoryExists(b)) then
  begin
    MessageDlg(_('So sánh thư mục'), _('Chọn thư mục B (thư mục có thật trên máy / mạng).'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if not mf and SameFileName(ExcludeTrailingPathDelimiter(ExpandFileName(a)), ExcludeTrailingPathDelimiter(ExpandFileName(b))) then
  begin
    MessageDlg(_('So sánh thư mục'), _('A và B là cùng một thư mục.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if mf and not ProAllowed(pfManifest) then
  begin
    ProLockedDlg(pfManifest);
    Exit;
  end;
  SaveOpts;
  FreeAndNil(FOld);
  FThread := TCmpThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.PathA := a;
  if mf then
    FThread.ManifestFile := b
  else
    FThread.PathB := b;
  FThread.Opt := DefaultCmpOptions;
  if mf then
    FThread.Opt.Content := ChkContent.Checked
  else
    FThread.Opt.Content := ChkContent.Checked and ProAllowed(pfCmpContent);
  FThread.Opt.Acl := ChkAcl.Checked and not mf and ProAllowed(pfCmpAcl);
  // tìm ở bất kỳ đâu trong B: so nội dung (PRO) – bao hàm "So nội dung"
  FThread.Opt.Anywhere := ChkAny.Checked and not mf and ProAllowed(pfCmpContent);
  FThread.Opt.ListSame := ChkSame.Checked;
  ChkF[csSame].Checked := ChkSame.Checked;
  FThread.OnTerminate := @ThreadDone;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  Timer.Enabled := True;
  FThread.Start;
  UpdateButtons;
  TimerTick(nil);
end;

procedure TCmpPanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
  if FDeleting then
    FDelCancel := True;
end;

procedure TCmpPanel.TimerTick(Sender: TObject);
var
  t: TCmpThread;
begin
  t := FThread;
  if t = nil then
    Exit;
  case t.Stage of
    1: LblInfo.Caption := Format(_('Đang quét %s: %s file…'), [IfThen(t.ManifestFile <> '', _('thư mục'), 'A'), FmtInt(t.PFiles)]);
    2: LblInfo.Caption := IfThen(t.ManifestFile <> '', _('Đang đọc danh mục…'),
         Format(_('Đang quét B: %s file…'), [FmtInt(t.PFiles)]));
    3: LblInfo.Caption := _('Đang so…');
    4: LblInfo.Caption := Format(_('Đang đọc nội dung: %s / %s…'), [FmtSize(t.PDone), FmtSize(t.PTotal)]);
  end;
  if (t.Stage = 4) and (t.PTotal > 0) then
  begin
    Prog.Style := pbstNormal;
    Prog.Position := Round(t.PDone / t.PTotal * 1000);
  end
  else
    Prog.Style := pbstMarquee;
end;

procedure TCmpPanel.ThreadDone(Sender: TObject);
var
  t: TCmpThread;
begin
  t := FThread;
  FThread := nil;
  Timer.Enabled := False;
  Prog.Visible := False;
  LayoutInfo(nil);
  if t = nil then
    Exit;
  if t.R <> nil then
  begin
    FR.Free;
    FR := t.R;
    t.R := nil;
  end;
  FOld := t;
  if t.Err <> '' then
    MessageDlg(_('So sánh thư mục'), _('Lỗi: ') + t.Err, mtError, [mbOK], 0);
  ApplyFilter;
  UpdateInfo;
  UpdateButtons;
end;

procedure TCmpPanel.UpdateInfo;
var
  st: TCmpStatus;
  n: Int64;
  vok: Boolean;
begin
  // kết luận "A đã lưu đủ ở B chưa"
  VerdictBar.Visible := (FR <> nil) and not FR.ManifestMode;
  if VerdictBar.Visible then
  begin
    LblVerdict.Caption := CmpVerdict(FR, vok);
    VerdictBar.Color := IfThen(vok, HexToColor('#ECFDF5'), HexToColor('#FFFBEB'));
    LblVerdict.Font.Color := IfThen(vok, HexToColor('#065F46'), HexToColor('#92400E'));
    LblVerdict.Hint := LblVerdict.Caption;
    LblVerdict.ShowHint := True;
    LayoutVerdict(nil);
  end;
  if FR = nil then
  begin
    if not Busy then
      LblInfo.Caption := _('Chọn hai thư mục (hoặc thư mục + danh mục SHA-256) rồi bấm So sánh.');
    for st := Low(TCmpStatus) to High(TCmpStatus) do
      ChkF[st].Caption := CmpStatusName(st, CbMode.ItemIndex = 1);
    LayoutFilter(nil);
    Exit;
  end;
  for st := Low(TCmpStatus) to High(TCmpStatus) do
  begin
    case st of
      csSame: n := FR.NSame;
      csChanged: n := FR.NChanged + FR.NDirAcl;
      csOnlyA: n := FR.NOnlyA;
      csOnlyB: n := FR.NOnlyB;
      csElsewhere: n := FR.NElsewhere;
    else
      n := FR.NError;
    end;
    ChkF[st].Caption := CmpStatusName(st, FR.ManifestMode) + ' (' + FmtInt(n) + ')';
  end;
  LayoutFilter(nil);
  if FR.Cancelled then
    LblInfo.Caption := _('Đã dừng – kết quả chưa đầy đủ.')
  else if FR.Identical then
    LblInfo.Caption := IfThen(FR.ManifestMode, _('Thư mục khớp hoàn toàn với danh mục.'), _('Hai thư mục giống nhau.')) +
      ' ' + Format(_('%s file đã so'), [FmtInt(FR.NSame)]) + ' · ' + FmtDuration(FR.ElapsedMs)
  else if FR.ManifestMode then
    LblInfo.Caption := Format(_('%s đã sửa · %s mới (%s) · %s thiếu (%s)'),
      [FmtInt(FR.NChanged), FmtInt(FR.NOnlyA), FmtSize(FR.BytesOnlyA), FmtInt(FR.NOnlyB), FmtSize(FR.BytesOnlyB)]) +
      IfThen(FR.Opt.Content, ' · ' + Format(_('đã đọc lại SHA-256 %s file'), [FmtInt(FR.ContentChecked)]), '') +
      ' · ' + FmtDuration(FR.ElapsedMs)
  else
    LblInfo.Caption := Format(_('%s khác nhau · %s chỉ có ở A (%s) · %s chỉ có ở B (%s)'),
      [FmtInt(FR.NChanged), FmtInt(FR.NOnlyA), FmtSize(FR.BytesOnlyA), FmtInt(FR.NOnlyB), FmtSize(FR.BytesOnlyB)]) +
      IfThen(FR.Opt.Acl, ' · ' + Format(_('%s thư mục khác quyền'), [FmtInt(FR.NDirAcl)]), '') +
      IfThen(FR.Opt.Content, ' · ' + Format(_('đã so nội dung %s file'), [FmtInt(FR.ContentChecked)]), '') +
      ' · ' + FmtDuration(FR.ElapsedMs);
  if FR.ManifestMode then
  begin
    Tree.Header.Columns[COL_SIZEB].Text := _('Dung lượng (danh mục)');
    Tree.Header.Columns[COL_TIMEB].Text := _('Sửa lần cuối (danh mục)');
    Tree.Header.Columns[COL_SIZEA].Text := _('Dung lượng');
    Tree.Header.Columns[COL_TIMEA].Text := _('Sửa lần cuối');
  end
  else
  begin
    Tree.Header.Columns[COL_SIZEA].Text := _('Dung lượng A');
    Tree.Header.Columns[COL_SIZEB].Text := _('Dung lượng B');
    Tree.Header.Columns[COL_TIMEA].Text := _('Sửa lần cuối A');
    Tree.Header.Columns[COL_TIMEB].Text := _('Sửa lần cuối B');
  end;
end;

procedure TCmpPanel.UpdateButtons;
begin
  BtnRun.Enabled := not Busy;
  BtnStop.Enabled := Busy;
  BtnExport.Enabled := not Busy and (FR <> nil);
  BtnCopy.Enabled := not Busy and (FR <> nil) and not FR.ManifestMode and (FR.NOnlyA > 0);
  BtnDel.Enabled := not Busy and (FR <> nil) and not FR.ManifestMode;
end;

procedure TCmpPanel.FilterChange(Sender: TObject);
begin
  if (Sender = ChkF[csSame]) and ChkF[csSame].Checked and (FR <> nil) and not FR.Opt.ListSame and (FR.NSame > 0) then
    LblInfo.Caption := _('File giống nhau không được liệt kê – chọn "Liệt kê cả file giống nhau" rồi so lại.');
  ApplyFilter;
end;

procedure TCmpPanel.ApplyFilter;
var
  i, n: Integer;

  function Less(X, Y: Integer): Boolean;
  var
    a, b: TCmpRow;
    c: Integer;
  begin
    a := FR.Rows[X];
    b := FR.Rows[Y];
    case FSortCol of
      COL_STATUS: c := Ord(a.Status) - Ord(b.Status);
      COL_SIZEA: c := CompareValue(a.SizeA, b.SizeA);
      COL_SIZEB: c := CompareValue(a.SizeB, b.SizeB);
      COL_TIMEA: c := CompareValue(a.TimeA, b.TimeA);
      COL_TIMEB: c := CompareValue(a.TimeB, b.TimeB);
      COL_DIFF: c := CompareText(CmpDiffText(a, FR.ManifestMode), CmpDiffText(b, FR.ManifestMode));
    else
      c := CompareText(a.Rel, b.Rel);
    end;
    if c = 0 then
      c := X - Y;
    if FSortDesc then
      c := -c;
    Result := c < 0;
  end;

  procedure Q(L, H: Integer);
  var
    a, b, p, t: Integer;
  begin
    repeat
      a := L;
      b := H;
      p := FIdx[(L + H) div 2];
      repeat
        while Less(FIdx[a], p) do Inc(a);
        while Less(p, FIdx[b]) do Dec(b);
        if a <= b then
        begin
          t := FIdx[a];
          FIdx[a] := FIdx[b];
          FIdx[b] := t;
          Inc(a);
          Dec(b);
        end;
      until a > b;
      if L < b then
        Q(L, b);
      L := a;
    until a >= H;
  end;

begin
  Tree.Clear;
  FIdx := nil;
  if FR = nil then
    Exit;
  SetLength(FIdx, FR.Count);
  n := 0;
  for i := 0 to FR.Count - 1 do
    if ChkF[FR.Rows[i].Status].Checked then
    begin
      FIdx[n] := i;
      Inc(n);
    end;
  SetLength(FIdx, n);
  if (FSortCol >= 0) and (n > 1) then
    Q(0, n - 1);
  Tree.RootNodeCount := n;
end;

function TCmpPanel.RowOf(Node: PVirtualNode): Integer;
begin
  Result := -1;
  if (Node = nil) or (FR = nil) or (Integer(Node^.Index) >= Length(FIdx)) then
    Exit;
  Result := FIdx[Node^.Index];
end;

function TCmpPanel.SidePath(Row, Side: Integer): string;
begin
  Result := '';
  if (FR = nil) or (Row < 0) then
    Exit;
  if Side = 0 then
    Result := IncludeTrailingPathDelimiter(FR.RootA)
  else if FR.ManifestMode then
    Exit
  else
    Result := IncludeTrailingPathDelimiter(FR.RootB);
  if (Side = 1) and (FR.Rows[Row].AltRel <> '') then
    Result := Result + FR.Rows[Row].AltRel
  else if FR.Rows[Row].Rel <> '.' then
    Result := Result + FR.Rows[Row].Rel
  else
    Result := ExcludeTrailingPathDelimiter(Result);
end;

procedure TCmpPanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  r: Integer;

  function T(D: TDateTime): string;
  begin
    if D = 0 then
      Result := ''
    else
      Result := FmtDate(D);
  end;

begin
  CellText := '';
  r := RowOf(Node);
  if r < 0 then
    Exit;
  with FR.Rows[r] do
    case Column of
      COL_STATUS: CellText := CmpStatusName(Status, FR.ManifestMode);
      COL_PATH: CellText := Rel + IfThen(IsDir and (Rel <> '.'), PathDelim, '');
      COL_SIZEA: if Status <> csOnlyB then CellText := FmtSize(SizeA);
      COL_SIZEB: if (Status <> csOnlyA) and (SizeB >= 0) then CellText := FmtSize(SizeB);
      COL_TIMEA: if Status <> csOnlyB then CellText := T(TimeA);
      COL_TIMEB: if Status <> csOnlyA then CellText := T(TimeB);
      COL_DIFF: CellText := CmpDiffText(FR.Rows[r], FR.ManifestMode);
    end;
end;

procedure TCmpPanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  r: Integer;
begin
  r := RowOf(Node);
  if r < 0 then
    Exit;
  if Column = COL_STATUS then
  begin
    TargetCanvas.Font.Color := StatusColor(FR.Rows[r].Status);
    TargetCanvas.Font.Style := [fsBold];
  end
  else if (Column = COL_PATH) and FR.Rows[r].IsDir then
    TargetCanvas.Font.Style := [fsBold];
end;

procedure TCmpPanel.TreeHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
begin
  if HitInfo.Button <> mbLeft then
    Exit;
  if FSortCol = HitInfo.Column then
    FSortDesc := not FSortDesc
  else
  begin
    FSortCol := HitInfo.Column;
    FSortDesc := HitInfo.Column in [COL_SIZEA, COL_SIZEB, COL_TIMEA, COL_TIMEB];
  end;
  Tree.Header.SortColumn := FSortCol;
  if FSortDesc then
    Tree.Header.SortDirection := sdDescending
  else
    Tree.Header.SortDirection := sdAscending;
  ApplyFilter;
end;

procedure TCmpPanel.TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
var
  r: Integer;
begin
  r := RowOf(Node);
  if r < 0 then
    Exit;
  HintText := SidePath(r, 0);
  if not FR.ManifestMode then
    HintText := HintText + LineEnding + SidePath(r, 1);
  if CmpDiffText(FR.Rows[r], FR.ManifestMode) <> '' then
    HintText := HintText + LineEnding + CmpDiffText(FR.Rows[r], FR.ManifestMode);
end;

procedure TCmpPanel.TreeDblClick(Sender: TObject);
var
  r: Integer;
begin
  r := RowOf(Tree.FocusedNode);
  if r < 0 then
    Exit;
  if FR.Rows[r].Status = csOnlyB then
    MiRevealB(nil)
  else
    MiRevealA(nil);
end;

procedure TCmpPanel.PopTreePopup(Sender: TObject);
var
  r: Integer;
begin
  r := RowOf(Tree.FocusedNode);
  PopTree.Items[0].Enabled := (r >= 0) and (FR.Rows[r].Status <> csOnlyB);
  PopTree.Items[1].Enabled := (r >= 0) and not FR.ManifestMode and (FR.Rows[r].Status <> csOnlyA);
  PopTree.Items[1].Visible := (FR = nil) or not FR.ManifestMode;
  PopTree.Items[2].Enabled := r >= 0;
end;

procedure TCmpPanel.MiRevealA(Sender: TObject);
var
  r: Integer;
begin
  r := RowOf(Tree.FocusedNode);
  if r >= 0 then
    RevealInExplorer(SidePath(r, 0));
end;

procedure TCmpPanel.MiRevealB(Sender: TObject);
var
  r: Integer;
begin
  r := RowOf(Tree.FocusedNode);
  if (r >= 0) and not FR.ManifestMode then
    RevealInExplorer(SidePath(r, 1));
end;

procedure TCmpPanel.MiCopyPath(Sender: TObject);
var
  n: PVirtualNode;
  L: TStringList;
  r: Integer;
begin
  L := TStringList.Create;
  try
    n := Tree.GetFirstSelected;
    while n <> nil do
    begin
      r := RowOf(n);
      if r >= 0 then
        L.Add(IfThen(FR.Rows[r].Status = csOnlyB, SidePath(r, 1), SidePath(r, 0)));
      n := Tree.GetNextSelected(n);
    end;
    if L.Count > 0 then
      Clipboard.AsText := TrimRight(L.Text);
  finally
    L.Free;
  end;
end;

procedure TCmpPanel.ExportBtnClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnExport.ClientToScreen(Point(0, BtnExport.Height));
  PopExport.PopUp(p.X, p.Y);
end;

function DefaultName(R: TCmpResult): string;
begin
  Result := IfThen(R.ManifestMode, 'kiem-tra-danh-muc_', 'so-sanh_') +
    SafeFileName(ExtractFileName(ExcludeTrailingPathDelimiter(R.RootA))) + '_' + FormatDateTime('yyyy-mm-dd', Now);
end;

procedure TCmpPanel.ExportHtmlClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if FR = nil then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất kết quả so sánh (HTML)');
    d.Filter := 'HTML (*.html)|*.html';
    d.DefaultExt := 'html';
    d.FileName := DefaultName(FR) + '.html';
    d.Options := d.Options + [ofOverwritePrompt];
    if not d.Execute then
      Exit;
    WriteCmpHtml(FR, d.FileName);
    ShellOpen(d.FileName);
  finally
    d.Free;
  end;
end;

procedure TCmpPanel.ExportCsvClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if FR = nil then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất kết quả so sánh (CSV)');
    d.Filter := 'CSV (*.csv)|*.csv';
    d.DefaultExt := 'csv';
    d.FileName := DefaultName(FR) + '.csv';
    d.Options := d.Options + [ofOverwritePrompt];
    if not d.Execute then
      Exit;
    WriteCmpCsv(FR, d.FileName);
    RevealInExplorer(d.FileName);
  finally
    d.Free;
  end;
end;

procedure TCmpPanel.DemoCopyMissing;
begin
  CopyMissingClick(nil);
end;

procedure TCmpPanel.CopyMissingClick(Sender: TObject);
var
  rels: TStringArray;
  i, n: Integer;
begin
  if (FR = nil) or FR.ManifestMode or Busy or not Assigned(OnCopyMissing) then
    Exit;
  SetLength(rels, FR.Count);
  n := 0;
  for i := 0 to FR.Count - 1 do
    if (FR.Rows[i].Status = csOnlyA) and (FR.Rows[i].Rel <> '.') then
    begin
      rels[n] := FR.Rows[i].Rel;
      Inc(n);
    end;
  SetLength(rels, n);
  if n = 0 then
    Exit;
  OnCopyMissing(FR.RootA, FR.RootB, rels);
end;

{ ---------- Xoá ở A các file đã có ở B (PRO) ---------- }

procedure TCmpPanel.DelBtnClick(Sender: TObject);
var
  p: TPoint;
begin
  if not ProAllowed(pfCmpDelete) then
  begin
    ProLockedDlg(pfCmpDelete);
    Exit;
  end;
  p := BtnDel.ClientToScreen(Point(0, BtnDel.Height));
  PopDel.PopUp(p.X, p.Y);
end;

procedure TCmpPanel.DelQuarClick(Sender: TObject);
begin
  DoDelete(DA_QUAR);
end;

procedure TCmpPanel.DelRecycleClick(Sender: TObject);
begin
  DoDelete(DA_RECYCLE);
end;

procedure TCmpPanel.DelDeleteClick(Sender: TObject);
begin
  DoDelete(DA_DELETE);
end;

procedure TCmpPanel.DelProgress(Done, Total: Integer; const Path: string);
begin
  if Total > 0 then
  begin
    Prog.Style := pbstNormal;
    Prog.Position := Round(Done / Total * 1000);
  end;
  LblInfo.Caption := Format(_('Đang xử lý %s / %s: %s'), [FmtInt(Done + 1), FmtInt(Total), Path]);
  Application.ProcessMessages;
end;

procedure TCmpPanel.DoDelete(Act: Integer);
var
  e, quar, msg, vd: string;
  vok: Boolean;
  n: Integer;
  st: TCmpDelStats;
  skips: TStringList;
begin
  if Busy or (FR = nil) then
    Exit;
  if not ProAllowed(pfCmpDelete) then
  begin
    ProLockedDlg(pfCmpDelete);
    Exit;
  end;
  e := CmpDeleteProblem(FR, Act);
  if e <> '' then
  begin
    MessageDlg(_('Xoá ở A các file đã có ở B'), e, mtInformation, [mbOK], 0);
    Exit;
  end;
  vd := CmpVerdict(FR, vok);
  if not vok then
    if MessageDlg(_('Xoá ở A các file đã có ở B'), vd + LineEnding + LineEnding +
      Format(_('Chỉ %s file đã xác minh có ở B được xử lý – các file còn lại giữ nguyên ở A. Tiếp tục?'),
      [FmtInt(FR.VerCount)]), mtWarning, [mbYes, mbNo], 0) <> mrYes then
      Exit;
  quar := IncludeTrailingPathDelimiter(CmpDefaultQuarDir(FR.RootA));
  if not ConfirmDupAction(Self, Act, FR.VerCount, FR.VerBytes, quar, FR.RootA, True) then
    Exit;
  FDeleting := True;
  FDelCancel := False;
  UpdateButtons;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  skips := TStringList.Create;
  try
    try
      st := CmpDeleteVerified(FR, Act, quar, Handle, False, @DelProgress, @FDelCancel, skips);
    except
      on Ex: Exception do
      begin
        st := Default(TCmpDelStats);
        st.Error := Ex.Message;
      end;
    end;
  finally
    FDeleting := False;
    Prog.Visible := False;
    LayoutInfo(nil);
  end;
  try
    if st.Error <> '' then
      msg := _('Không xoá: ') + st.Error
    else
    begin
      msg := Format(_('%s: xong %s file (%s), bỏ qua %s, dọn %s thư mục rỗng.'), [DupActionName(Act), FmtInt(st.Done),
        FmtSize(st.Freed), FmtInt(st.Skipped), FmtInt(st.Dirs)]);
      if FDelCancel then
        msg := msg + ' ' + _('(đã dừng giữa chừng)');
      if (Act = DA_QUAR) and (st.Done > 0) then
        msg := msg + LineEnding + LineEnding + _('Thư mục cách ly: ') + st.QuarDir + LineEnding +
          _('Hoàn tác: Xoá ở A… › Hoàn tác một lần cách ly – chọn file ') + QUAR_LOG + _(' trong thư mục trên.');
      if skips.Count > 0 then
      begin
        n := skips.Count;
        while skips.Count > 10 do
          skips.Delete(skips.Count - 1);
        msg := msg + LineEnding + LineEnding + Format(_('Bỏ qua %s file:'), [FmtInt(n)]) + LineEnding + '• ' +
          StringReplace(Trim(skips.Text), LineEnding, LineEnding + '• ', [rfReplaceAll]) + IfThen(n > 10, LineEnding + '…', '');
      end;
      if st.LogFile <> '' then
        msg := msg + LineEnding + LineEnding + _('Nhật ký: ') + st.LogFile;
    end;
    if st.Error <> '' then
      MessageDlg(AppName, msg, mtWarning, [mbOK], 0)
    else
      MessageDlg(AppName, msg, mtInformation, [mbOK], 0);
    if st.Done > 0 then
    begin
      // A đã đổi – kết quả cũ không còn đúng: xoá kết quả, mời so lại
      FreeAndNil(FR);
      ApplyFilter;
      UpdateInfo;
      LblInfo.Caption := StringReplace(Copy(msg, 1, Pos(LineEnding, msg + LineEnding) - 1), LineEnding, ' ', [rfReplaceAll]) +
        ' ' + _('Bấm So sánh để cập nhật.');
    end
    else
      UpdateInfo;
  finally
    skips.Free;
    UpdateButtons;
  end;
end;

procedure TCmpPanel.UndoQuarClick(Sender: TObject);
var
  d: TOpenDialog;
  errs: TStringList;
  n: Integer;
  s: string;
begin
  d := TOpenDialog.Create(Self);
  errs := TStringList.Create;
  try
    d.Title := _('Chọn nhật ký cách ly để hoàn tác');
    d.Filter := QUAR_LOG + '|' + QUAR_LOG + '|CSV|*.csv';
    if (FR <> nil) and DirectoryExists(CmpDefaultQuarDir(FR.RootA)) then
      d.InitialDir := CmpDefaultQuarDir(FR.RootA)
    else if DirectoryExists(CmpDefaultQuarDir(Trim(EdA.Text))) then
      d.InitialDir := CmpDefaultQuarDir(Trim(EdA.Text));
    if not d.Execute then
      Exit;
    if MessageDlg(AppName, _('Đưa các file trong lần cách ly này về lại vị trí cũ?') + LineEnding +
      _('File nào ở vị trí cũ đã có file khác sẽ được giữ nguyên (không ghi đè).'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    UndoQuarantine(d.FileName, errs, n);
    s := Format(_('Đã trả %s file về chỗ cũ.'), [FmtInt(n)]);
    if errs.Count > 0 then
      s := s + LineEnding + LineEnding + Trim(errs.Text);
    MessageDlg(AppName, s, mtInformation, [mbOK], 0);
  finally
    errs.Free;
    d.Free;
  end;
end;

end.
