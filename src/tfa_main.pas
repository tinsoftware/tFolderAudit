{ tFolderAudit – cửa sổ chính: quét ổ đĩa / thư mục, cây dung lượng (giống TreeSize), sắp xếp, xoá,
  menu chuột phải (mục riêng + menu Windows), top file, theo loại, theo tuổi, thư mục không đọc được. }
unit tfa_main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls, ComCtrls, Menus, LCLType, LCLIntf,
  Clipbrd, Types, LazUTF8, laz.VirtualTrees, Process, DateUtils,
  tfa_model, tfa_scan, tfa_report, tfa_profiles, tfa_ui, tfa_shellmenu, tfa_permpanel, tfa_snapshot, tfa_promo, tfa_duppanel, tfa_typepanel, tfa_mkpanel, tfa_cmppanel, tfa_copypanel, tfa_orgpanel, tfa_organize, tfa_secpanel, tfa_treemap, tfa_flatmap, tfa_update, tfa_updateform, tfa_viewtable, tfa_subnav, tfa_trendview, tfa_findbar, tfa_find, tfa_jobs, tfa_jobsform, tfa_diskpanel, tfa_recyclepanel, tfa_usbfixpanel, tfa_permfixpanel, tfa_quickpanel, tfa_cost, tfa_accesspanel, tfa_growthpanel, tfa_migratepanel, tfa_handover, tfa_ownerpanel, tfa_reviewpanel, tfa_canarypanel, tfa_review, tfa_canary, tfa_xmenu, tfa_single;

type
  TNodeKind = (nkDir, nkFile);

  TNodeData = record
    Kind: TNodeKind;
    Dir: TDirNode;
    Idx: Integer;       // chỉ số file trong Dir.Files; với danh sách: chỉ số dòng
  end;
  PNodeData = ^TNodeData;

  TSelItem = record
    Kind: TNodeKind;
    Dir: TDirNode;
    Idx: Integer;
    Path: string;
  end;
  TSelItems = array of TSelItem;

  { TMainForm }

  TMainForm = class(TForm)
  private
    { ===== TRƯỜNG GIAO DIỆN: mọi trường trỏ tới component do BuildUI tạo – CHỈ khai báo ở giữa FUiFirst và FUiLast,
      và CHỈ kiểu lớp TComponent (hoặc mảng tĩnh của chúng). Không string / mảng động / số / record / đối tượng không phải
      component ở đây (mảng động component như FSetChk, LblLink… để ngoài khối, RebuildUI tự xoá). DestroyUi (đổi ngôn ngữ /
      cỡ chữ áp dụng ngay) chỉ quét từ @FUiFirst tới @FUiLast và gán nil ô nào trỏ vào component vừa huỷ; CheckUiFields
      (chạy thử TFA_RELIVE_LOG) kiểm tra mọi ô là nil hoặc component còn sống của form. ===== }
    FUiFirst: Pointer;
    FMenuSource: TBaseVirtualTree;
    Header: TTfaHeader;
    BtnAdmin, BtnProfiles, BtnExport, BtnGuide, BtnAbout, BtnZoom, BtnLang, BtnSettings: TTfaButton;
    BtnVer: TTfaButton;       // nút phiên bản cố định (tGKIT mục 5): xanh mới nhất · cam có bản mới / chờ khởi động lại · đỏ đã cũ
    ExportMenu: TPopupMenu;
    ZoomMenu, LangMenu: TPopupMenu;
    Tool: TPanel;
    LblPath: TLabel;
    CbPath: TComboBox;
    BtnDrives, BtnBrowse, BtnScan, BtnStop: TTfaButton;
    InfoBar: TPanel;
    LblSum, LblSum2: TLabel;
    Usage: TTfaUsageBar;
    Pages: TPageControl;
    TsTree, TsUnits, TsPerm, TsSec, TsVol, TsShare: TTabSheet;
    TsGrpClass, TsGrpFind, TsTools: TTabSheet;
    NavClass, NavFind, NavTools, NavSet, NavVol, NavPerm, NavSec: TTfaSubNav;
    MailPages: TPageControl;
    TsSet: TTabSheet;
    PgSetView, PgSetScan, PgSetMail, PgSetJobs, PgSetUnits, PgSetCost, PgSetMenu, PgSetAi, PgSetLink, PgSetLic: TPanel;
    EdCostPer, EdCostCopies: TEdit;
    CbCostCur: TComboBox;
    LblInstDir: TLabel;          // Cài đặt › Bản quyền & cập nhật › Thư mục cài
    LblBrowser: TLabel;                // Cài đặt › Ứng dụng liên kết › Trình duyệt (extension tKit tinsoftware – tkit_browser)
    FMcpMemo: array[0..3] of TMemo;   // Cài đặt › Trợ lý AI: đoạn cấu hình Claude Desktop / Claude Code / VS Code
    JobsPane: TJobsPane;
    FMailPane, FUnitPane: TWinControl;
    LblSetPro, LblSetApplies: TLabel;
    TsTypes, TsAges, TsDenied, TsFind, TsType, TsFiles, TsDup, TsMk, TsCmp, TsCopy, TsOrg, TsVolMain, TsDisk, TsRecycle, TsUsbFix, TsPermFix, TsQuick, TsPermMx, TsAccess, TsTemp, TsGrowth, TsMigrate, TsOwners, TsReview, TsSecMain, TsCanary: TPanel;
    FindBar: TFindBar;
    PermPanel: TPermPanel;
    DupPanel: TDupPanel;
    TypePanel: TTypePanel;
    MkPanel: TMkPanel;
    CmpPanel: TCmpPanel;
    CopyPanel: TCopyPanel;
    OrgPanel: TOrgPanel;
    SecPanel: TSecPanel;
    VolPanel: TVolPanel;
    DiskPanel: TDiskPanel;
    RecyclePanel: TRecyclePanel;
    UsbFixPanel: TUsbFixPanel;
    PermFixPanel: TPermFixPanel;
    QuickPanel: TQuickPanel;
    AccessPanel: TAccessPanel;
    TempPanel: TTempPanel;
    GrowthPanel: TGrowthPanel;
    SharePanel: TVolPanel;
    OwnerPanel: TOwnerPanel;
    ReviewPanel: TReviewPanel;
    CanaryPanel: TCanaryPanel;
    MigratePanel: TMigratePanel;
    UnitsBar: TPanel;
    TrendView: TTrendView;
    CbUnitProf: TComboBox;
    LblUnits: TLabel;
    BtnUnitEdit: TTfaButton;
    ChkUnitsNet: TCheckBox;   // hiện khi có nhóm dữ liệu nằm trong nhóm dữ liệu khác
    LvUnits: TLazVirtualStringTree;
    TreeBar: TPanel;
    ChkFiles, ChkShell: TCheckBox;
    LblHint: TLabel;
    BtnBack, BtnFwd, BtnParent, BtnExpand, BtnView, BtnFilter: TTfaButton;
    FilterMenu: TPopupMenu;
    Crumbs: TTfaCrumbs;
    EdFind: TEdit;
    LblFind: TLabel;
    ExpandMenu, ViewMenu: TPopupMenu;
    FindTimer: TTimer;
    Tree, LvFiles, LvFind, LvTypes, LvAges, LvDenied: TLazVirtualStringTree;
    StatusBar: TPanel;
    LblStatus, LblExcl: TLabel;
    Promo: TPromoSlot;
    Prog: TProgressBar;
    TreeImages, TabImages: TImageList;
    DrivesMenu: TPopupMenu;
    TmPanel, TmBar: TPanel;
    TmSplit: TSplitter;
    FmPanel: array[0..3] of TPanel;
    FmSplit: array[0..3] of TSplitter;
    FmView: array[0..3] of TFlatMapView;
    FmList: array[0..3] of TLazVirtualStringTree;
    Tm: TTreemapView;
    BtnTmUp, BtnTmHome, BtnTmPos, BtnTmClose, BtnMap: TTfaButton;
    CbTmDepth, CbTmColor: TComboBox;
    LblTm: TLabel;
    FUiLast: Pointer;
    // ===== hết khối trường giao diện – dưới đây là trạng thái (giữ nguyên khi dựng lại giao diện) =====
    FSettings: TAppSettings;
    FProfiles: TProfileList;
    FRoot: TDirNode;
    FJob: TScanJob;
    FRescanJob: TScanJob;
    FRescanTarget: TDirNode;
    FInfo: TScanInfo;
    FTopRefs: TFileRefArray;
    FFindRefs: TFileRefArray;   // Tìm file › Theo điều kiện
    FFindActive: Boolean;
    FFindText: string;
    FTypes, FCats, FAges: TStatRowArray;
    FDenied: TStringList;
    FPendingCheck: TStringList;
    FCheckRounds: Integer;
    FAutoScanPath: string;
    FAutoPage: string;
    FAutoSet: string;         // --source-set <tên> / --source-file <tệp>        // --page perm|files|tree… : mở thẻ này khi quét xong (tNetKit gọi sang)
    FUpdThread: TThread;      // kiểm tra bản mới ở nền
    FInstThread: TInstallThread; // tự tải & cài bản mới ở nền
    FUpdInfo: TUpdInfo;
    FUpdReady: Boolean;       // đã cài xong, chờ lúc rảnh để khởi động lại
    UpdTimer: TTimer;
    FMenuItems: TSelItems;
    FShown: Boolean;
    FVerFull, FVerShort: string;   // chữ nút phiên bản: đầy đủ / màn hình hẹp
    FVerCompact, FInLayout: Boolean;
    FSetSync: Boolean;
    FSetChk: array of TCheckBox;
    FSetCmb: array of TComboBox;
    FLangCodes: TStringArray;
    LblLink: array of TLabel;
    LnkMove, LnkAbout: array of TTfaButton;   // nút Di chuyển… (chỉ khi app đã có) & Giới thiệu dời sang trái khi ẩn
    MovedTimer: TTimer;
    LblMcpCli: array of TLabel;        // Cài đặt › Trợ lý AI: trạng thái từng trợ lý AI (Claude Desktop, Cursor…)          // Cài đặt › Ứng dụng liên kết: trạng thái từng app
    FBatch: TStringList;          // thư mục chọn nhiều trong Explorer → gom quét chung
    FBatchPage: string;
    FBatchTimer: TTimer;
    FInitScanPath: string;        // thư mục quét lúc mở app (gom chung khi chọn nhiều thư mục)
    FInitScanAt: TDateTime;
    FPendingPath, FPendingPage: string;   // quét sau khi dừng lần quét đang chạy
    FPendTimer: TTimer;
    Tray: TTrayIcon;
    FQuitting, FTrayStart, FTrayTold: Boolean;
    FRestartAfter: Boolean;   // cập nhật xong: mở lại app sau khi cửa sổ đã huỷ (xem Destroy)
    FScanSet: string;       // quét nhiều nguồn: tên bộ nguồn ('' = một nguồn)
    FScanSetPending: string; // tên bộ nguồn chọn từ menu / hộp thoại cho lần quét sắp chạy
    FPrevSnap: string;      // lần quét trước của cùng thư mục (lịch sử trên máy) – để so sánh
    FUnits: TUnitRowArray;
    FHideEmpty: Boolean;
    FFilterPat: string;           // mẫu lọc file (VD *.mp4;*.mkv) – rỗng = không lọc
    FFilterMasks: TStringArray;
    FFilterHits: TFPList;         // thư mục có file khớp mẫu (đã sắp xếp theo con trỏ)
    FFilterFiles, FFilterSize: Int64;
    FHist: TStringList;
    FHistPos: Integer;
    FNavLock: Boolean;
    FCrumbDirs: array of TDirNode;
    FFind: array of TSelItem;
    FFindPos: Integer;
    FFindQ: string;
    FOrgStartTmr: TTimer;         // bật lại theo dõi thư mục ~300 ms sau khi mở (giữ khi dựng lại)
    // đổi ngôn ngữ / cỡ chữ áp dụng ngay: dựng lại giao diện trong cùng cửa sổ (RebuildUI), việc dài chạy tiếp
    FBuilt: Boolean;              // đã dựng giao diện lần đầu (BuildUI lần sau không đặt lại vị trí / kích thước cửa sổ)
    FRebuilding, FReliveQueued: Boolean;
    FReliveTestTmr: TTimer;       // chạy thử TFA_RELANG / TFA_REZOOM
    FReliveTimer: TTimer;         // đang vướng (việc trên luồng giao diện / hộp thoại modal) → thử lại sau, tự áp dụng
    FRelivePending: Boolean;      // đã hoãn ít nhất một lượt (ghi log chạy thử khi áp dụng)
    FReliveDlgAt: QWord;          // chạy thử TFA_RELIVE_DLG: lúc mở hộp thoại modal thử
    FReliveSteps: TStringList;    // chạy thử: TFA_RELANG / TFA_REZOOM – mỗi dòng "ngôn ngữ|cỡ chữ"
    FReliveAt: QWord;
    FReliveLog: string;
    procedure QueueRelive;
    procedure ReliveAsync(Data: PtrInt);
    procedure ReliveRetry(Sender: TObject);
    function CanRebuild(out Later: Boolean): Boolean;
    function RebuildUI: Integer;
    procedure DestroyUi;
    function CheckUiFields: string;
    procedure SetTrayCaptions;
    procedure ReliveTestTick;
    procedure ReliveRepaint(Data: PtrInt);
    procedure ReliveLogLine(const S: string);
    procedure ReliveDlgShow(Data: PtrInt);
    procedure ReliveDlgClose(Sender: TObject);
    procedure BuildTreeBar;
    procedure NavRecord(D: TDirNode);
    procedure NavGo(Delta: Integer);
    procedure NavUpdateButtons;
    procedure UpdateCrumbs(D: TDirNode);
    procedure CrumbClick(Index: Integer);
    procedure BtnBackClick(Sender: TObject);
    procedure BtnFwdClick(Sender: TObject);
    procedure BtnParentClick(Sender: TObject);
    procedure BtnExpandClick(Sender: TObject);
    procedure ExpandItemClick(Sender: TObject);
    procedure ExpandToLevel(Level: Integer; Start: PVirtualNode = nil);
    procedure BtnViewClick(Sender: TObject);
    procedure ViewItemClick(Sender: TObject);
    procedure DoViewTag(T: Integer);
    function ViewState(T: Integer): Boolean;
    procedure ShowSettings;
    procedure SyncSettings;
    procedure SetChkClick(Sender: TObject);
    procedure SetCmbChange(Sender: TObject);
    procedure SetExclChange(Sender: TObject);
    procedure SetUpdNowClick(Sender: TObject);
    procedure SetMailClick(Sender: TObject);
    procedure SourceSetsClick(Sender: TObject);
    procedure NetKitClick(Sender: TObject);
    procedure SetLinkClick(Sender: TObject);
    procedure SetInstOpenClick(Sender: TObject);
    procedure SetMoveSelfClick(Sender: TObject);
    procedure MovedTick(Sender: TObject);
    procedure DiskSchedule(Sender: TObject);
    procedure RecycleSchedule(Sender: TObject);
    procedure PermBackupSchedule(Sender: TObject);
    procedure QuickScan(const P: string);
    procedure GrowthSchedule(Sender: TObject);
    procedure ReviewSchedule(Sender: TObject);
    procedure XMenuToggle(I: Integer);
    // lệnh từ Explorer / tKit Link chuyển sang cửa sổ đang chạy (tfa_single)
    procedure ExternalOpen(const Args: TStringArray);
    procedure RunDirectPage(const User: string);
    procedure BatchTimerTick(Sender: TObject);
    procedure OpenScanTarget(const APath, APage: string);
    procedure PendingTimerTick(Sender: TObject);
    function XMenuItemOn(I: Integer): Boolean;
    procedure CanarySchedule(Sender: TObject);
    procedure CanaryAlarm(Sender: TObject);
    procedure OwnersFixOrphans(Sender: TObject);
    function ReviewRoot: string;
    function ReviewTargets: TReviewTargetArray;
    procedure HandoverExport;
    function ArgAfter(const AName: string): string;
    procedure AccessToTemp(Sender: TObject);
    procedure McpCliClick(Sender: TObject);
    procedure BrowserConnectClick(Sender: TObject);
    procedure BrowserRemoveClick(Sender: TObject);
    procedure RefreshBrowser;
    procedure CostSaveClick(Sender: TObject);
    procedure McpCliRefresh;
    procedure SourceSetItemClick(Sender: TObject);
    procedure RemoteClick(Sender: TObject);
    procedure RemoteItemClick(Sender: TObject);
    procedure SetExpClick(Sender: TObject);
    function RemoteGate(const APath: string): Boolean;
    function RootScanSpec: string;
    procedure CheckAlerts;
    procedure ScheduleScanClick;
    procedure BuildSettingsTab;
    procedure BuildUnitPane;
    function OpenJobFor(K: TJobKind; const Target: string): Boolean;
    procedure SettingsActivated;
    function JobCtx: TJobContext;
    procedure SetProClick(Sender: TObject);
    procedure SetBuyClick(Sender: TObject);
    procedure SetMcpCopyClick(Sender: TObject);
    procedure SetMcpLogClick(Sender: TObject);
    procedure SetSourcesClick(Sender: TObject);
    procedure SetRemoteClick(Sender: TObject);
    procedure SetHistKeepChange(Sender: TObject);
    procedure SetCloseClick(Sender: TObject);
    procedure BtnSettingsClick(Sender: TObject);
    procedure ExportMenuClick(Sender: TObject);
    procedure ExportView(C: TWinControl; Fmt: Integer);
    procedure FullReport;
    procedure LoadViewOptions;
    procedure BuildSideMap(K: Integer; Tab: TWinControl; L: TLazVirtualStringTree; const Title: string);
    procedure UpdateSideMap(K: Integer);
    procedure ShowSideMaps(AShow: Boolean);
    procedure SideMapPick(Sender: TObject; Index: Integer);
    procedure SideMapClose(Sender: TObject);
    procedure SideMapResized(Sender: TObject);
    procedure ListFocusChanged(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex);
    procedure BtnFilterClick(Sender: TObject);
    procedure FilterItemClick(Sender: TObject);
    procedure FilterRecompute;
    procedure FilterApply;
    function FileMatches(const AName: string): Boolean;
    function NodePasses(d: PNodeData): Boolean;
    procedure UpdateFilterButton;
    procedure ApplyViewOptions;
    procedure AttachColumnMenu(T: TLazVirtualStringTree; const Key: string);
    procedure ColMenuPopup(Sender: TObject);
    procedure ColMenuClick(Sender: TObject);
    procedure ListPaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure EdFindChange(Sender: TObject);
    procedure EdFindKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FindTimerTick(Sender: TObject);
    procedure DoFind;
    procedure FindGo(Delta: Integer);
    procedure FindReset;
    function RevealFile(D: TDirNode; Idx: Integer): PVirtualNode;
  private
    FBoldBig, FNameBar, FSizeFirst, FAttrColor: Boolean;
    FCompactMenu: Boolean;   // menu chuột phải gọn: 1 mục "t F o l d e r A u d i t ▸" chứa mọi lệnh
    FExclCount: Integer;
    Timer, CheckTimer: TTimer;
    FTmLock: Boolean;
    // tuỳ chọn hiển thị (nút Hiển thị)
    // bản đồ dung lượng (treemap) cạnh cây
    // bản đồ phẳng cạnh các danh sách: 0 nhóm dữ liệu · 1 loại file · 2 tuổi file · 3 file lớn nhất
    procedure BuildTreemap;
    procedure TmPlace;
    procedure TmSaveState;
    procedure TmShow(AShow: Boolean);
    procedure TmSetRoot(D: TDirNode);
    procedure TmDetach(D: TDirNode; KeepD: Boolean);
    procedure TmPick(D: TDirNode; Zoom: Boolean);
    procedure TmContext(D: TDirNode; const ScreenPt: TPoint);
    procedure LayoutTmBar(Sender: TObject);
    procedure LayoutTreeBar(Sender: TObject);
    procedure BtnMapClick(Sender: TObject);
    procedure BtnTmUpClick(Sender: TObject);
    procedure BtnTmHomeClick(Sender: TObject);
    procedure BtnTmPosClick(Sender: TObject);
    procedure BtnTmCloseClick(Sender: TObject);
    procedure CbTmChange(Sender: TObject);
    procedure TreeFocusChanged(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex);
    function RevealDir(D: TDirNode; AFocus: Boolean): PVirtualNode;
    procedure BuildUI;
    function NewTree(AParent: TWinControl; Hierarchical: Boolean): TLazVirtualStringTree;
    procedure AddCol(T: TLazVirtualStringTree; const Cap: string; W: Integer; Right: Boolean);
    procedure LayoutHeader(Sender: TObject);
    procedure LayoutHeaderOnce;
    procedure RefreshVerBtn;
    procedure BtnVerClick(Sender: TObject);
    procedure LayoutTool(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    procedure LayoutStatus(Sender: TObject);
    procedure PromoHide(Sender: TObject);
    function DupRoot: TDirNode;
    function CmpRootPath: string;
    procedure CmpCopyMissing(const A, B: string; const Rels: TStringArray);
    procedure OrgWatchChange(Sender: TObject);
    procedure OrgWatchBatch(const ASetName: string; const Stats: TOrgRunStats; NActions: Integer);
    procedure TrayRestore(Sender: TObject);
    procedure TrayStopAll(Sender: TObject);
    procedure TrayQuit(Sender: TObject);
    procedure OrgStartTimer(Sender: TObject);
    function SizeTree(out ScanTime: TDateTime): TDirNode;
    function DupUnits: TUnitRowArray;
    function VolPath: string;
    procedure DupModelChanged(Sender: TObject);
    procedure PagesChange(Sender: TObject);
    { thẻ chính hoặc thẻ con (trong Phân loại file / Tìm file / Công cụ) }
    function NavOf(P: TWinControl): TTfaSubNav;
    procedure ShowPage(P: TWinControl);
    function IsShown(P: TWinControl): Boolean;
    function CurPage: TWinControl;
    function CurPageCaption: string;
    function GuideAnchor: string;
    procedure PromoShowClick(Sender: TObject);
    procedure UpdateAdminButton;
    // quét
    procedure StartScan(const APath: string);
    procedure StopScan;
    procedure TimerTick(Sender: TObject);
    procedure ScanFinished;
    procedure ClearResults;
    procedure FillResults;
    procedure RefreshDerived;
    procedure RestoreDerived(const ATop: TFileRefArray; const ATypes, ACats, AAges: TStatRowArray);
    procedure ClearLists;
    procedure UpdateSummary;
    procedure UpdateDrive(const APath: string);
    procedure SetBusy(B: Boolean);
    // cây
    procedure TreeInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
      var InitialStates: TVirtualNodeInitStates);
    procedure TreeInitChildren(Sender: TBaseVirtualTree; Node: PVirtualNode; var ChildCount: Cardinal);
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreeGetImage(Sender: TBaseVirtualTree; Node: PVirtualNode; Kind: TVTImageKind;
      Column: TColumnIndex; var Ghosted: Boolean; var ImageIndex: Integer);
    procedure TreeCompare(Sender: TBaseVirtualTree; Node1, Node2: PVirtualNode; Column: TColumnIndex;
      var Result: Integer);
    procedure TreeBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
    procedure AnyHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
    procedure AnyMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure AnyKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure AnyDblClick(Sender: TObject);
    // danh sách
    procedure ListInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
      var InitialStates: TVirtualNodeInitStates);
    procedure ListGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure ListGetImage(Sender: TBaseVirtualTree; Node: PVirtualNode; Kind: TVTImageKind;
      Column: TColumnIndex; var Ghosted: Boolean; var ImageIndex: Integer);
    procedure ListCompare(Sender: TBaseVirtualTree; Node1, Node2: PVirtualNode; Column: TColumnIndex;
      var Result: Integer);
    procedure ListBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
    // lệnh
    function GatherSelection(Src: TBaseVirtualTree; Focus: PVirtualNode): TSelItems;
    procedure ShowContextMenu(Src: TBaseVirtualTree; const ScreenPt: TPoint);
    procedure MenuPicked(Id: Integer);
    procedure RunCommand(Id: Integer; const Items: TSelItems);
    procedure DeleteItems(const Items: TSelItems; Permanent: Boolean);
    procedure RemoveMissing(Paths: TStrings);
    function RemoveFromResult(Paths: TStrings; OnlyMissing: Boolean): Integer;
    procedure ExcludeItems(const Items: TSelItems; Always: Boolean);
    procedure UpdateExclLabel;
    procedure LblExclClick(Sender: TObject);
    procedure EditExcludes;
    procedure RemoveTreeNodesFor(Kind: TNodeKind; D: TDirNode; Idx: Integer);
    function FindByPath(const P: string; out D: TDirNode; out Idx: Integer): Boolean;
    function FindVNode(D: TDirNode): PVirtualNode;
    procedure RescanBranch(D: TDirNode);
    procedure RescanFinished;
    function ModelLocked(Quiet: Boolean = False): Boolean;
    procedure StartPendingTimer;
    procedure CheckTimerTick(Sender: TObject);
    procedure ReportFor(D: TDirNode);
    function UnitProfile: TReportProfile;
    procedure FillUnitProfiles;
    procedure RefreshUnits;
    procedure UnitProfChange(Sender: TObject);
    procedure TrendToggle(Sender: TObject);
    procedure FindSearch(Sender: TObject);
    procedure FindExport(Sender: TObject);
    procedure FindRun(Tell: Boolean);
    function RefsOf(T: TBaseVirtualTree): PFileRefArray;
    procedure RefreshTrend;
    procedure UnitEditClick(Sender: TObject);
    procedure AddUnit(D: TDirNode; Children: Boolean);
    procedure LayoutUnitsBar(Sender: TObject);
    procedure UnitsNetClick(Sender: TObject);
    // nút
    procedure BtnScanClick(Sender: TObject);
    procedure BtnStopClick(Sender: TObject);
    procedure BtnBrowseClick(Sender: TObject);
    procedure BtnDrivesClick(Sender: TObject);
    procedure DriveItemClick(Sender: TObject);
    procedure BtnAdminClick(Sender: TObject);
    procedure BtnProfilesClick(Sender: TObject);
    procedure BtnExportClick(Sender: TObject);
    procedure BtnGuideClick(Sender: TObject);
    procedure BtnAboutClick(Sender: TObject);
    procedure BtnZoomClick(Sender: TObject);
    procedure ZoomItemClick(Sender: TObject);
    procedure BtnLangClick(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure TreeAfterPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas);
    procedure LangItemClick(Sender: TObject);
    procedure ChkFilesChange(Sender: TObject);
    procedure ChkShellChange(Sender: TObject);
    procedure CbPathKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure QuitAndRestart;
    procedure FormShowHandler(Sender: TObject);
    procedure DemoStep;
    procedure OpenAutoPage;
    procedure StartSourceSet(const AName: string);
    function ImportSourceFile(const AFile, AName: string): string;
    procedure UpdTimerTick(Sender: TObject);
    procedure UpdTimerStep;
    procedure DemoTimer(Sender: TObject);
    function PermRoot: string;
    procedure PathTextChanged(Sender: TObject);
    procedure FormKeyDownHandler(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  MainForm: TMainForm;

implementation

uses
  Math, StrUtils, tfa_mkdir, tfa_brand, tfa_fmt, tfa_sys, tfa_exportform, tfa_profileform, tfa_aboutform, tfa_folderpick, tfa_rephead, tfa_headform, tfa_i18n, tfa_styleform, tfa_dupwarn, tfa_skin, tfa_tmlayout, tfa_viewexp, tfa_pdf, tfa_treetxtform, tfa_trend, tfa_pro, tfa_sources, tfa_mailform, tfa_alerts, tfa_mail, tfa_remote, tfa_remoteform, tfa_proform, tfa_guideform, tfa_license, tfa_permprof, tfa_permsnap, tfa_mcp, tfa_kitlink, tkit_link, tfa_mcpclients, tfa_recycle, tkit_browser, tfa_nativehost,
  tfa_services, tfa_uistate;

procedure TfaAfterMove(const OldDir, NewDir: string); forward;
function TfaCliExePath: string; forward;
var
  GAfterMoveMsg: string = '';

const
  // ảnh trong cây
  imFolder = 0;
  imFile = 1;
  imDrive = 2;
  imDenied = 3;
  imLink = 4;
  // lệnh menu
  cmOpen = 1;
  cmReveal = 2;
  cmCopyPath = 3;
  cmScanHere = 4;
  cmRescan = 5;
  cmReport = 6;
  cmCmd = 7;
  cmPowerShell = 8;
  cmRecycle = 9;
  cmDelete = 10;
  cmProps = 11;
  cmExpandAll = 12;
  cmUnitAdd = 13;
  cmUnitChildren = 14;
  cmExclTemp = 15;
  cmExclAlways = 16;
  cmExpand1 = 17;
  cmExpand2 = 18;
  cmExpand3 = 19;
  cmCollapse = 20;
  cmTreeTxt = 21;
  cmCleanKit = 22;
  cmAccessCheck = 23;
  cmGrowthHere = 24;

{ TMainForm }

constructor TMainForm.Create(TheOwner: TComponent);
var
  i: Integer;
  srcFile, srcName: string;
begin
  inherited CreateNew(TheOwner, 1);
  UpdQuitAndRestart := @QuitAndRestart;   // Kiểm tra cập nhật › Cập nhật ngay: đóng hẳn rồi mới chạy bản mới
  FSettings := TAppSettings.Create;
  FSettings.Load;
  UiZoom := FSettings.UiZoom;
  I18nInit(FSettings.Lang);   // trước khi dựng giao diện & tạo hồ sơ mặc định
  FProfiles := TProfileList.Create;
  FProfiles.LoadAll;
  FDenied := TStringList.Create;
  FPendingCheck := TStringList.Create;
  SkinInit;   // ô nhập & ô chọn: viền mảnh bo góc, chevron (Windows)
  if IsElevated then
    EnableBackupPrivilege;
  KitLinkInit;   // tKit Link: ghi danh tFolderAudit để tNetKit / tVideoAuto… tìm thấy (HKCU / ~/.config); nối hàm dịch trước khi dựng giao diện
  KitOnMoved := @TfaAfterMove;   // thư mục cài vừa đổi chỗ (Di chuyển…): sửa lịch chạy, trợ lý AI, khởi động cùng Windows
  BuildUI;
  // vừa được Di chuyển… tới đây: xoá thư mục cũ & sửa đường dẫn sau khi cửa sổ đã hiện (bản cũ còn đang thoát)
  MovedTimer := TTimer.Create(Self);
  MovedTimer.Interval := 1500;
  MovedTimer.OnTimer := @MovedTick;
  MovedTimer.Enabled := True;
  // menu Explorer "t F o l d e r A u d i t ▸": bản portable dời chỗ → cập nhật đường dẫn exe; máy đã có mục cũ
  // "Quét bằng tFolderAudit" (≤ 1.0.22) → tự chuyển sang menu mới
  XMenuRefresh(FSettings.VStr('xmenu.off', ''));
  // tham số dòng lệnh: tFolderAudit.exe "D:\Thư mục" → quét luôn
  //   --page perm|files|tree|types|ages|units|dup|security|volume|disk|recycle = mở thẻ đó khi quét xong
  //   --source-set <tên> = quét bộ nguồn đã lưu
  //   --source-file <tệp> [--name <tên>] = lưu danh sách nguồn trong tệp (VD tNetKit xuất thư mục chia sẻ)
  //     thành bộ nguồn rồi quét
  srcFile := '';
  srcName := '';
  for i := 1 to ArgCount - 1 do
  begin
    if SameText(ArgStr(i), '--page') then
      FAutoPage := LowerCase(ArgStr(i + 1))
    else if SameText(ArgStr(i), '--source-set') then
      FAutoSet := ArgStr(i + 1)
    else if SameText(ArgStr(i), '--source-file') then
      srcFile := ArgStr(i + 1)
    else if SameText(ArgStr(i), '--name') then
      srcName := ArgStr(i + 1);
  end;
  if srcFile <> '' then
    FAutoSet := ImportSourceFile(srcFile, srcName);
  for i := 1 to ArgCount do
    if (i > 1) and (SameText(ArgStr(i - 1), '--page') or SameText(ArgStr(i - 1), '--source-set') or
      SameText(ArgStr(i - 1), '--source-file') or SameText(ArgStr(i - 1), '--name') or SameText(ArgStr(i - 1), '--user')) then
      Continue
    else if (Copy(ArgStr(i), 1, 1) <> '-') {$IFDEF WINDOWS}and (Copy(ArgStr(i), 1, 1) <> '/'){$ENDIF} then
    begin
      FAutoScanPath := ArgStr(i);
      // Explorer truyền "C:\" → Windows tách thành C:" (dấu \" bị hiểu là ngoặc kép) – sửa lại
      while (FAutoScanPath <> '') and (FAutoScanPath[Length(FAutoScanPath)] = '"') do
        SetLength(FAutoScanPath, Length(FAutoScanPath) - 1);
      if (Length(FAutoScanPath) = 2) and (FAutoScanPath[2] = ':') then
        FAutoScanPath := FAutoScanPath + PathDelim;
      Break;
    end;
  // theo dõi thư mục (Sắp xếp theo quy tắc): bật lại các bộ đang theo dõi; --tray = khởi động cùng Windows, ẩn ở khay
  for i := 1 to ArgCount do
    if SameText(ArgStr(i), '--tray') then
      FTrayStart := True;
  FOrgStartTmr := TTimer.Create(Self);
  FOrgStartTmr.Interval := 300;
  FOrgStartTmr.OnTimer := @OrgStartTimer;
  FOrgStartTmr.Enabled := True;
  FBuilt := True;
end;

procedure TMainForm.OrgStartTimer(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  if GetEnvironmentVariable('TFA_DEMO') = '' then
    OrgPanel.StartSavedWatchers;
  if FTrayStart then
  begin
    if OrgPanel.WatchCount = 0 then
    begin
      // không có gì để theo dõi → mở cửa sổ như thường
      FTrayStart := False;
      Show;
    end
    else
      FTrayTold := True;
  end;
end;

procedure TMainForm.OrgWatchChange(Sender: TObject);
var
  m: TPopupMenu;
  mi: TMenuItem;

  procedure Add(const Cap: string; AClick: TNotifyEvent);
  begin
    mi := TMenuItem.Create(m);
    mi.Caption := Cap;
    mi.OnClick := AClick;
    m.Items.Add(mi);
  end;

begin
  if SvcRebuilding or (OrgPanel = nil) then
    Exit;   // đang huỷ giao diện cũ – theo dõi thư mục vẫn chạy (cất trong tfa_services)
  if OrgPanel.WatchCount > 0 then
  begin
    if Tray = nil then
    begin
      Tray := TTrayIcon.Create(Self);
      Tray.Icon.Assign(Application.Icon);
      m := TPopupMenu.Create(Self);
      Add('', @TrayRestore);   // chữ: SetTrayCaptions (đổi theo ngôn ngữ khi dựng lại giao diện, khay giữ nguyên)
      Add('', @TrayStopAll);
      Add('-', nil);
      Add('', @TrayQuit);
      Tray.PopUpMenu := m;
      Tray.OnClick := @TrayRestore;
      Tray.OnDblClick := @TrayRestore;
    end;
    SetTrayCaptions;
    Tray.Visible := True;
  end
  else if Tray <> nil then
  begin
    Tray.Visible := False;
    if not Visible and not FQuitting then
      TrayRestore(nil);
  end;
end;

{ chữ menu khay & gợi ý theo ngôn ngữ hiện tại – khay giữ nguyên khi dựng lại cửa sổ (không chớp biểu tượng) }
procedure TMainForm.SetTrayCaptions;
begin
  if (Tray = nil) or (Tray.PopUpMenu = nil) or (Tray.PopUpMenu.Items.Count < 4) then
    Exit;
  Tray.PopUpMenu.Items[0].Caption := _('Mở tFolderAudit');
  Tray.PopUpMenu.Items[1].Caption := _('Dừng theo dõi tất cả');
  Tray.PopUpMenu.Items[3].Caption := _('Thoát');
  if OrgPanel <> nil then
    Tray.Hint := AppName + ' – ' + _('đang theo dõi: ') + OrgPanel.WatchSummary;
end;

procedure TMainForm.OrgWatchBatch(const ASetName: string; const Stats: TOrgRunStats; NActions: Integer);
begin
  if (Tray = nil) or not Tray.Visible then
    Exit;
  Tray.BalloonTitle := _('Sắp xếp theo quy tắc') + ' – ' + ASetName;
  Tray.BalloonHint := Format(_('Đã sắp xếp %d file'), [Stats.Done]) +
    IfThen(Stats.Failed > 0, ' · ' + Format(_('%d lỗi'), [Stats.Failed]), '');
  Tray.BalloonFlags := bfInfo;
  Tray.ShowBalloonHint;
end;

procedure TMainForm.TrayRestore(Sender: TObject);
begin
  FTrayStart := False;
  Show;
  if WindowState = wsMinimized then
    WindowState := wsNormal;
  BringToFront;
end;

procedure TMainForm.TrayStopAll(Sender: TObject);
begin
  OrgPanel.StopAllWatchers(False);
end;

procedure TMainForm.TrayQuit(Sender: TObject);
begin
  FQuitting := True;
  Close;
end;

destructor TMainForm.Destroy;
var
  restart: Boolean;
begin
  Timer.Enabled := False;
  CheckTimer.Enabled := False;
  if UpdTimer <> nil then
    UpdTimer.Enabled := False;
  if (FUpdThread <> nil) and FUpdThread.Finished then
    FreeAndNil(FUpdThread); // còn đang hỏi mạng thì để hệ điều hành dọn khi thoát
  if FInstThread <> nil then
  begin
    FInstThread.WaitFor;    // đang thay file → chờ xong (lỗi thì đã tự trả lại file cũ) để không hỏng exe
    FreeAndNil(FInstThread);
  end;
  FreeAndNil(FJob);
  FreeAndNil(FRescanJob);
  if DupPanel <> nil then
    DupPanel.Reset;
  if TypePanel <> nil then
    TypePanel.Reset;
  if SecPanel <> nil then
    SecPanel.Reset;
  ClearLists;
  Tree.Clear;
  if Tm <> nil then
  begin
    Tm.Selected := nil;
    Tm.Root := nil;
    Tm.ModelChanged;
  end;
  FreeAndNil(FRoot);
  FDenied.Free;
  FPendingCheck.Free;
  FHist.Free;
  FFilterHits.Free;
  FReliveSteps.Free;
  FProfiles.Free;
  FSettings.Free;
  restart := FRestartAfter;
  inherited Destroy;
  // mở bản mới khi cửa sổ cũ đã huỷ – tránh lệnh mở bị chuyển sang cửa sổ cũ (tfa_single)
  if restart then
    RestartApp;
end;

{ thoát hẳn (kể cả khi đang thu xuống khay) rồi mở lại app }
procedure TMainForm.QuitAndRestart;
begin
  FQuitting := True;
  FRestartAfter := True;
  Close;
  if not Application.Terminated then
  begin
    // người dùng huỷ đóng (đang sao chép…) → không khởi động lại
    FQuitting := False;
    FRestartAfter := False;
  end;
end;

procedure TMainForm.AddCol(T: TLazVirtualStringTree; const Cap: string; W: Integer; Right: Boolean);
begin
  with T.Header.Columns.Add do
  begin
    Text := Cap;
    Width := S(W);
    MinWidth := S(40);
    if Right then
      Alignment := taRightJustify;
    Options := Options + [coAllowClick, coResizable];
  end;
end;

function TMainForm.NewTree(AParent: TWinControl; Hierarchical: Boolean): TLazVirtualStringTree;
begin
  Result := TLazVirtualStringTree.Create(Self);
  Result.Parent := AParent;
  Result.Align := alClient;
  Result.BorderStyle := bsNone;
  Result.NodeDataSize := SizeOf(TNodeData);
  Result.DefaultNodeHeight := S(24);
  Result.Header.Height := S(28);
  Result.Header.Options := [hoVisible, hoColumnResize, hoHotTrack, hoShowSortGlyphs, hoDblClickResize, hoShowHint];
  Result.Header.Font.Name := UIFontHead;
  Result.Header.Font.Style := [fsBold];
  Result.Header.ParentFont := False;
  Result.Font.Name := UIFontBody;
  Result.Font.Size := FS(9);
  Result.TreeOptions.PaintOptions := [toShowButtons, toShowRoot, toThemeAware, toUseBlendedImages, toHotTrack,
    toUseExplorerTheme, toHideFocusRect];
  if not Hierarchical then
    Result.TreeOptions.PaintOptions := Result.TreeOptions.PaintOptions - [toShowButtons, toShowRoot];
  // không dùng toRightClickSelect: chuột phải lên dòng đang chọn phải giữ nguyên cả nhóm đang chọn
  // (để xoá / sao chép nhiều mục) – AnyMouseUp tự chọn dòng khi chuột phải lên dòng chưa chọn
  Result.TreeOptions.SelectionOptions := [toFullRowSelect, toMultiSelect];
  Result.TreeOptions.MiscOptions := [toFullRepaintOnResize, toToggleOnDblClick, toWheelPanning, toInitOnSave];
  Result.TreeOptions.AutoOptions := [toAutoSort, toAutoScrollOnExpand, toAutoDeleteMovedNodes, toAutoChangeScale];
  Result.Header.SortDirection := sdDescending;
  Result.HintMode := hmTooltip;
  Result.ShowHint := True;
  Result.Indent := S(16);
  Result.OnHeaderClick := @AnyHeaderClick;
  Result.OnMouseUp := @AnyMouseUp;
  Result.OnKeyDown := @AnyKeyDown;
  Result.OnDblClick := @AnyDblClick;
end;

procedure TMainForm.BuildUI;
var
  lbl: TLabel;
  pnl: TPanel;
  i: Integer;
  mi: TMenuItem;
begin
  Caption := AppName + ' – ' + _(AppTagline);   // phiên bản ở nút phiên bản trên thanh đầu (Chuẩn tKit 12/2026), không lặp trên tiêu đề cửa sổ
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrBg;
  if not FBuilt then   // dựng lại (đổi ngôn ngữ / cỡ chữ): giữ vị trí, kích thước, trạng thái cửa sổ
  begin
    Position := poScreenCenter;
    Width := S(FSettings.WinWidth);
    Height := S(FSettings.WinHeight);
    if (FSettings.WinLeft >= 0) and (FSettings.WinTop >= 0) then
    begin
      Position := poDesigned;
      Left := FSettings.WinLeft;
      Top := FSettings.WinTop;
      Width := FSettings.WinWidth;
      Height := FSettings.WinHeight;
    end;
    if FSettings.WinMax then
      WindowState := wsMaximized;
  end;
  Constraints.MinWidth := S(760);
  Constraints.MinHeight := S(480);
  SnapKeep := EnsureRange(FSettings.VInt('hist.keep', SnapKeepDefault), 2, 1000);
  KeyPreview := True;
  OnCloseQuery := @FormCloseQuery;
  OnShow := @FormShowHandler;
  OnKeyDown := @FormKeyDownHandler;

  TreeImages := MakeImageList(Self, S(16));
  AddIconToList(TreeImages, 'folder', 'G');        // 0
  AddIconToList(TreeImages, 'file', 'M');          // 1
  AddIconToList(TreeImages, 'hard-drive', 'D');    // 2
  AddIconToList(TreeImages, 'folder-lock', 'R');   // 3
  AddIconToList(TreeImages, 'folder-symlink', 'M');// 4
  TabImages := MakeImageList(Self, S(16));
  AddIconToList(TabImages, 'folder-tree', 'D');    // 0
  AddIconToList(TabImages, 'files', 'D');          // 1
  AddIconToList(TabImages, 'chart-pie', 'D');      // 2
  AddIconToList(TabImages, 'calendar-clock', 'D'); // 3
  AddIconToList(TabImages, 'triangle-alert', 'D'); // 4
  AddIconToList(TabImages, 'shield-check', 'D');   // 5
  AddIconToList(TabImages, 'copy', 'D');           // 6 trùng lặp
  AddIconToList(TabImages, 'building-2', 'D');     // 7
  AddIconToList(TabImages, 'folder-plus', 'D');    // 8 tạo thư mục
  AddIconToList(TabImages, 'shield-alert', 'D');   // 9 bảo mật
  AddIconToList(TabImages, 'hard-drive', 'D');     // 10 ổ đĩa & chia sẻ
  AddIconToList(TabImages, 'file-search', 'D');    // 11 tìm file
  AddIconToList(TabImages, 'wrench', 'D');         // 12 công cụ
  AddIconToList(TabImages, 'settings-2', 'D');     // 13 cài đặt
  AddIconToList(TabImages, 'share-2', 'D');        // 14 thư mục chia sẻ

  // ---------- thanh đầu ----------
  Header := TTfaHeader.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.Height := S(60);
  Header.OnResize := @LayoutHeader;
  Header.OnLogoClick := @BtnAboutClick;   // tGKIT mục 5: bấm logo = Giới thiệu
  Header.Hint := Format(_('Giới thiệu %s'), [AppName]);
  Header.ShowHint := True;

  BtnVer := TTfaButton.Create(Self);
  BtnVer.Parent := Header;
  BtnVer.Kind := bkGhost;
  BtnVer.ShowHint := True;
  BtnVer.OnClick := @BtnVerClick;

  BtnGuide := TTfaButton.Create(Self);
  BtnGuide.Parent := Header;
  BtnGuide.Kind := bkGhost;
  BtnGuide.Icon := 'book-open';
  BtnGuide.IconOnly := True;
  BtnGuide.Hint := _('Hướng dẫn sử dụng (F1) – mở đúng mục của thẻ đang xem');
  BtnGuide.ShowHint := True;
  BtnGuide.OnClick := @BtnGuideClick;

  BtnAbout := TTfaButton.Create(Self);
  BtnAbout.Parent := Header;
  BtnAbout.Kind := bkGhost;
  BtnAbout.Icon := 'info';
  BtnAbout.IconOnly := True;
  BtnAbout.Hint := _('Giới thiệu, phím tắt, quyền riêng tư');
  BtnAbout.ShowHint := True;
  BtnAbout.OnClick := @BtnAboutClick;

  BtnSettings := TTfaButton.Create(Self);
  BtnSettings.Parent := Header;
  BtnSettings.Kind := bkGhost;
  BtnSettings.Icon := 'settings-2';
  BtnSettings.IconOnly := True;
  BtnSettings.Hint := _('Cài đặt: hiển thị, số liệu, menu chuột phải, quét, cập nhật (Ctrl+,)');
  BtnSettings.ShowHint := True;
  BtnSettings.OnClick := @BtnSettingsClick;
  ExportMenu := TPopupMenu.Create(Self);

  BtnZoom := TTfaButton.Create(Self);
  BtnZoom.Parent := Header;
  BtnZoom.Kind := bkGhost;
  BtnZoom.Icon := 'a-large-small';
  BtnZoom.IconOnly := True;
  BtnZoom.Hint := _('Cỡ chữ (') + IntToStr(UiZoom) + '%)';
  BtnZoom.ShowHint := True;
  BtnZoom.OnClick := @BtnZoomClick;
  ZoomMenu := TPopupMenu.Create(Self);
  for i := 0 to High(UI_ZOOMS) do
  begin
    mi := TMenuItem.Create(ZoomMenu);
    mi.Caption := IntToStr(UI_ZOOMS[i]) + '%' + IfThen(UI_ZOOMS[i] = UI_ZOOM_DEFAULT, _(' (mặc định)'), '');
    mi.Tag := UI_ZOOMS[i];
    mi.RadioItem := True;
    mi.Checked := UI_ZOOMS[i] = UiZoom;
    mi.OnClick := @ZoomItemClick;
    ZoomMenu.Items.Add(mi);
  end;
  // ngôn ngữ giao diện & báo cáo
  BtnLang := TTfaButton.Create(Self);
  BtnLang.Parent := Header;
  BtnLang.Kind := bkGhost;
  BtnLang.Icon := 'languages';
  BtnLang.Caption := UpperCase(CurLang);
  BtnLang.Hint := _('Ngôn ngữ giao diện & báo cáo');
  BtnLang.ShowHint := True;
  BtnLang.OnClick := @BtnLangClick;
  LangMenu := TPopupMenu.Create(Self);
  FLangCodes := AvailableLangs;
  mi := TMenuItem.Create(LangMenu);
  mi.Caption := _('Tự động – theo ngôn ngữ Windows') + ' (' + LangName(SystemLang) + ')';
  mi.Tag := -1;
  mi.RadioItem := True;
  mi.Checked := (FSettings.Lang = '') or SameText(FSettings.Lang, 'auto');
  mi.OnClick := @LangItemClick;
  LangMenu.Items.Add(mi);
  for i := 0 to High(FLangCodes) do
  begin
    mi := TMenuItem.Create(LangMenu);
    mi.Caption := LangName(FLangCodes[i]);
    mi.Tag := i;
    mi.RadioItem := True;
    mi.Checked := SameText(FSettings.Lang, FLangCodes[i]);
    mi.OnClick := @LangItemClick;
    LangMenu.Items.Add(mi);
  end;

  BtnExport := TTfaButton.Create(Self);
  BtnExport.Parent := Header;
  BtnExport.Kind := bkPrimary;
  BtnExport.Upper := True;
  BtnExport.Icon := 'file-down';
  BtnExport.Caption := _('Xuất báo cáo');
  BtnExport.Hint := _('Báo cáo đầy đủ theo hồ sơ (Ctrl+E) hoặc thẻ đang xem như đang hiển thị (Ctrl+Shift+E)');
  BtnExport.ShowHint := True;
  BtnExport.OnClick := @BtnExportClick;

  BtnProfiles := TTfaButton.Create(Self);
  BtnProfiles.Parent := Header;
  BtnProfiles.Kind := bkGhost;
  BtnProfiles.Icon := 'settings-2';
  BtnProfiles.Caption := _('Hồ sơ báo cáo');
  BtnProfiles.Hint := _('Tạo / sửa bộ hồ sơ báo cáo tuỳ chỉnh');
  BtnProfiles.ShowHint := True;
  BtnProfiles.OnClick := @BtnProfilesClick;

  BtnAdmin := TTfaButton.Create(Self);
  BtnAdmin.Parent := Header;
  BtnAdmin.ShowHint := True;
  BtnAdmin.OnClick := @BtnAdminClick;
  UpdateAdminButton;

  // ---------- thanh công cụ ----------
  Tool := TPanel.Create(Self);
  Tool.Parent := Self;
  Tool.Align := alTop;
  Tool.Top := Header.Height;
  Tool.Height := S(56);
  Tool.BevelOuter := bvNone;
  Tool.Color := clWhite;
  Tool.OnResize := @LayoutTool;

  LblPath := TLabel.Create(Self);
  LblPath.Parent := Tool;
  LblPath.Caption := _('Ổ đĩa / thư mục');
  LblPath.Font.Name := UIFontHead;
  LblPath.Font.Style := [fsBold];
  LblPath.Font.Color := ClrText;

  CbPath := TComboBox.Create(Self);
  CbPath.Parent := Tool;
  CbPath.Style := csDropDown;
  CbPath.Items.Assign(FSettings.Recent);
  CbPath.Text := FSettings.LastPath;
  CbPath.OnKeyDown := @CbPathKeyDown;
  CbPath.OnChange := @PathTextChanged;
  CbPath.Hint := _('Gõ hoặc dán đường dẫn (VD D:\Data, \\maychu\share) rồi Enter');
  CbPath.ShowHint := True;

  BtnDrives := TTfaButton.Create(Self);
  BtnDrives.Parent := Tool;
  BtnDrives.Icon := 'hard-drive';
  BtnDrives.Caption := _('Nguồn quét');
  BtnDrives.Hint := _('Chọn nhanh ổ đĩa trên máy, bộ nguồn quét (quét nhiều nguồn – PRO)');
  BtnDrives.ShowHint := True;
  BtnDrives.OnClick := @BtnDrivesClick;

  BtnBrowse := TTfaButton.Create(Self);
  BtnBrowse.Parent := Tool;
  BtnBrowse.Icon := 'folder-open';
  BtnBrowse.Caption := _('Chọn thư mục…');
  BtnBrowse.OnClick := @BtnBrowseClick;

  BtnScan := TTfaButton.Create(Self);
  BtnScan.Parent := Tool;
  BtnScan.Kind := bkPrimary;
  BtnScan.Upper := True;
  BtnScan.Icon := 'play';
  BtnScan.Caption := _('Quét');
  BtnScan.Hint := _('Quét dung lượng (F5 · Shift+F5: quét lại nhánh đang chọn)');
  BtnScan.ShowHint := True;
  BtnScan.OnClick := @BtnScanClick;

  BtnStop := TTfaButton.Create(Self);
  BtnStop.Parent := Tool;
  BtnStop.Icon := 'square';
  BtnStop.Caption := _('Dừng');
  BtnStop.Enabled := False;
  BtnStop.OnClick := @BtnStopClick;

  DrivesMenu := TPopupMenu.Create(Self);
  DrivesMenu.Images := MakeImageList(Self, S(16));

  // ---------- thanh tóm tắt ----------
  InfoBar := TPanel.Create(Self);
  InfoBar.Parent := Self;
  InfoBar.Align := alTop;
  InfoBar.Top := Tool.Top + Tool.Height;
  InfoBar.Height := S(50);
  InfoBar.BevelOuter := bvNone;
  InfoBar.Color := ClrBg;
  InfoBar.OnResize := @LayoutInfo;

  LblSum := TLabel.Create(Self);
  LblSum.Parent := InfoBar;
  LblSum.Font.Name := UIFontHead;
  LblSum.Font.Style := [fsBold];
  LblSum.Font.Size := FS(11);
  LblSum.Font.Color := ClrInk;
  LblSum.Caption := _('Chưa quét');

  LblSum2 := TLabel.Create(Self);
  LblSum2.ShowAccelChar := False;
  LblSum2.Parent := InfoBar;
  LblSum2.Font.Color := ClrMuted;
  LblSum2.Caption := _('Chọn ổ đĩa hoặc thư mục rồi bấm QUÉT – hoặc kéo thả thư mục vào cửa sổ.');

  Usage := TTfaUsageBar.Create(Self);
  Usage.Parent := InfoBar;
  Usage.Color := ClrBg;

  // ---------- thanh trạng thái ----------
  StatusBar := TPanel.Create(Self);
  StatusBar.Parent := Self;
  StatusBar.Align := alBottom;
  StatusBar.Height := S(28);
  StatusBar.BevelOuter := bvNone;
  StatusBar.Color := HexToColor('#E2E8F0');
  StatusBar.OnResize := @LayoutStatus;

  LblStatus := TLabel.Create(Self);
  LblStatus.ShowAccelChar := False;
  LblStatus.Parent := StatusBar;
  LblStatus.Font.Color := ClrText;
  LblStatus.Caption := _('Sẵn sàng');

  // số mục đang loại tạm khỏi kết quả – bấm để quét lại cho đủ
  LblExcl := TLabel.Create(Self);
  LblExcl.ShowAccelChar := False;
  LblExcl.Parent := StatusBar;
  LblExcl.Font.Color := HexToColor('#B45309');
  LblExcl.Font.Style := [fsUnderline];
  LblExcl.Cursor := crHandPoint;
  LblExcl.Hint := _('Bấm để quét lại và hiện lại các mục đã loại');
  LblExcl.ShowHint := True;
  LblExcl.Visible := False;
  LblExcl.OnClick := @LblExclClick;

  Prog := TProgressBar.Create(Self);
  Prog.Parent := StatusBar;
  Prog.Style := pbstMarquee;
  Prog.Visible := False;

  // ô giới thiệu app khác của tinsoftware (góc phải) – chuột phải để ẩn; chuột phải thanh trạng thái để hiện lại
  Promo := TPromoSlot.Create(Self);
  Promo.Parent := StatusBar;
  Promo.Lines := 1;   // thanh trạng thái 1 dòng; app có thanh 2 dòng (tVideoAuto) dùng Lines := 2
  Promo.OnHideRequest := @PromoHide;
  Promo.OnChange := @LayoutStatus;   // xoay vòng sang app khác → bề rộng đổi
  Promo.Visible := FSettings.ShowPromo and Promo.HasApps;
  StatusBar.PopupMenu := TPopupMenu.Create(Self);
  StatusBar.PopupMenu.Images := MakeImageList(Self, S(16));
  StatusBar.PopupMenu.Items.Add(NewItem(_('Hiện ô giới thiệu app tinsoftware'), 0, False, True, @PromoShowClick, 0, ''));
  StatusBar.PopupMenu.Items[0].ImageIndex := AddIconToList(StatusBar.PopupMenu.Images, 'eye', 'D');

  // ---------- các thẻ ----------
  Pages := TPageControl.Create(Self);
  Pages.Parent := Self;
  Pages.Align := alClient;
  Pages.Images := TabImages;
  Pages.BorderSpacing.Around := S(8);
  Pages.BorderSpacing.Top := 0;
  Pages.OnChange := @PagesChange;

  // Thứ tự thẻ: DUNG LƯỢNG (tổng quan → chi tiết → ngoại lệ) · BẢO MẬT (quyền → dấu hiệu → ổ & chia sẻ) · CÔNG CỤ ghi dữ liệu
  TsTree := Pages.AddTabSheet;
  TsTree.Caption := _('Cây thư mục');
  TsTree.ImageIndex := 0;
  TsUnits := Pages.AddTabSheet;
  TsUnits.Caption := _('Nhóm dữ liệu');
  TsUnits.ImageIndex := 7;
  // Phân loại file › Theo loại · Theo tuổi · Không đọc được
  TsGrpClass := Pages.AddTabSheet;
  TsGrpClass.Caption := _('Phân loại file');
  TsGrpClass.ImageIndex := 2;
  NavClass := TTfaSubNav.CreateNav(Self, TsGrpClass, False);
  NavClass.OnChange := @PagesChange;
  TsTypes := NavClass.AddPage(_('Theo loại file'), 'chart-pie');
  TsAges := NavClass.AddPage(_('Theo tuổi file'), 'calendar-clock');
  TsOwners := NavClass.AddPage(_('Theo chủ sở hữu'), 'users');
  NavClass.SetHint(TsOwners, _('Ai đang chiếm bao nhiêu dung lượng – theo chủ sở hữu (Owner) của file'));
  // Tìm file › File lớn nhất · Trùng lặp
  TsGrpFind := Pages.AddTabSheet;
  TsGrpFind.Caption := _('Tìm file');
  TsGrpFind.ImageIndex := 11;
  NavFind := TTfaSubNav.CreateNav(Self, TsGrpFind, False);
  NavFind.OnChange := @PagesChange;
  TsQuick := NavFind.AddPage(_('Tìm nhanh'), 'zap');
  NavFind.SetHint(TsQuick, _('Tìm theo tên trên cả ổ, gõ tới đâu ra tới đó – không cần quét (NTFS: đọc MFT). Ctrl+Shift+F'));
  TsFind := NavFind.AddPage(_('Theo điều kiện'), 'file-search');
  TsType := NavFind.AddPage(_('Theo định dạng'), 'shapes');
  NavFind.SetHint(TsType, _('Video, ảnh, nhạc, tài liệu… – theo đuôi; nhận diện loại thật (PRO) tìm cả file đã đổi đuôi, giả dạng'));
  TsFiles := NavFind.AddPage(_('File lớn nhất'), 'files');
  TsDup := NavFind.AddPage(_('Trùng lặp'), 'copy');
  TsPerm := Pages.AddTabSheet;
  TsPerm.Caption := _('Phân quyền');
  TsPerm.ImageIndex := 5;
  // Phân quyền › Ma trận quyền · Kiểm tra truy cập · Quyền tạm thời · Sao lưu & sửa quyền
  NavPerm := TTfaSubNav.CreateNav(Self, TsPerm, False);
  NavPerm.OnChange := @PagesChange;
  TsPermMx := NavPerm.AddPage(_('Ma trận quyền'), 'table-2');
  TsAccess := NavPerm.AddPage(_('Kiểm tra truy cập'), 'user-search');
  NavPerm.SetHint(TsAccess, _('Vì sao một người không vào được thư mục? Quyền hiệu lực (chia sẻ + NTFS + nhóm + Từ chối) và chỗ đang chặn'));
  TsTemp := NavPerm.AddPage(_('Quyền tạm thời'), 'timer');
  NavPerm.SetHint(TsTemp, _('Cấp quyền có ngày hết hạn – tự thu hồi đúng hạn'));
  TsReview := NavPerm.AddPage(_('Rà soát quyền định kỳ'), 'clipboard-check');
  NavPerm.SetHint(TsReview, _('Access review: người phụ trách từng nhóm dữ liệu xác nhận ai được giữ quyền – thu hồi hàng loạt, biên bản (ISO 27001)'));
  TsPermFix := NavPerm.AddPage(_('Sao lưu & sửa quyền'), 'shield-check');
  NavPerm.SetHint(TsPermFix, _('Sao lưu / khôi phục quyền NTFS (ACL), bật kế thừa, đặt lại quyền, xoá tài khoản không xác định (SID mồ côi), nhận quyền sở hữu'));
  TsDenied := NavPerm.AddPage(_('Bị từ chối khi quét'), 'triangle-alert');
  NavPerm.SetHint(TsDenied, _('Thư mục / file bị từ chối truy cập (Access denied) hoặc lỗi khi quét'));
  TsSec := Pages.AddTabSheet;
  TsSec.Caption := _('Bảo mật');
  TsSec.ImageIndex := 9;
  // Bảo mật › Dấu hiệu bất thường · Bẫy mã độc tống tiền
  NavSec := TTfaSubNav.CreateNav(Self, TsSec, False);
  NavSec.OnChange := @PagesChange;
  TsSecMain := NavSec.AddPage(_('Dấu hiệu bất thường'), 'shield-alert');
  NavSec.SetHint(TsSecMain, _('Dấu hiệu mã độc tống tiền, EFS, ADS, file ẩn, tài khoản không xác định, Auditing… (chỉ đọc)'));
  TsCanary := NavSec.AddPage(_('Bẫy mã độc tống tiền'), 'siren');
  NavSec.SetHint(TsCanary, _('File mồi trong thư mục chia sẻ: bị mã hoá / sửa / xoá là báo động ngay, ngắt phiên SMB người nghi ngờ'));
  TsVol := Pages.AddTabSheet;
  TsVol.Caption := _('Ổ đĩa');
  TsVol.ImageIndex := 10;
  // Ổ đĩa › Tổng quan ổ đĩa · Sức khoẻ ổ đĩa (S.M.A.R.T.)
  NavVol := TTfaSubNav.CreateNav(Self, TsVol, False);
  NavVol.OnChange := @PagesChange;
  TsVolMain := NavVol.AddPage(_('Tổng quan ổ đĩa'), 'hard-drive');
  NavVol.SetHint(TsVolMain, _('BitLocker, Shadow Copy (VSS), hạn mức (quota) của ổ chứa thư mục'));
  TsGrowth := NavVol.AddPage(_('Tăng trưởng gần đây'), 'trending-up');
  NavVol.SetHint(TsGrowth, _('Ai vừa làm đầy ổ? File mới / to lên trong 1 giờ / 24 giờ / 7 ngày qua, theo chủ sở hữu & thư mục'));
  TsDisk := NavVol.AddPage(_('Sức khoẻ ổ đĩa'), 'heart-pulse');
  NavVol.SetHint(TsDisk, _('S.M.A.R.T.: tuổi thọ, nhiệt độ, dữ liệu đã ghi, lỗi – kết luận ổ còn tốt hay sắp hỏng'));
  TsRecycle := NavVol.AddPage(_('Thùng rác'), 'trash-2');
  NavVol.SetHint(TsRecycle, _('Thùng rác từng ổ: bao nhiêu dữ liệu, của ai, mục cũ nhất – khôi phục, làm trống'));
  // Thư mục chia sẻ (như Computer Management › Shared Folders): Chia sẻ · Phiên SMB · File đang mở · Tiến trình khoá file
  TsShare := Pages.AddTabSheet;
  TsShare.Caption := _('Thư mục chia sẻ');
  TsShare.ImageIndex := 14;
  // Công cụ (thao tác trên thư mục, không phải kiểm kê) – thẻ con dọc
  TsTools := Pages.AddTabSheet;
  TsTools.Caption := _('Công cụ');
  TsTools.ImageIndex := 12;
  NavTools := TTfaSubNav.CreateNav(Self, TsTools, True);
  NavTools.OnChange := @PagesChange;
  TsMk := NavTools.AddPage(_('Tạo thư mục'), 'folder-plus');
  TsCopy := NavTools.AddPage(_('Sao chép & di chuyển'), 'folder-sync');
  TsOrg := NavTools.AddPage(_('Sắp xếp theo quy tắc'), 'workflow');
  TsCmp := NavTools.AddPage(_('So sánh thư mục'), 'git-compare');
  TsMigrate := NavTools.AddPage(_('Chuyển máy chủ file'), 'truck');
  NavTools.SetHint(TsMigrate, _('Kiểm tra trước · sao lưu quyền · chép · chép bù · xác minh · chuyển chia sẻ · biên bản'));
  TsUsbFix := NavTools.AddPage(_('Khôi phục file ẩn (USB)'), 'usb');
  NavTools.SetHint(TsUsbFix, _('USB / thẻ nhớ bị virus shortcut: hiện lại file bị ẩn, cách ly shortcut giả, autorun.inf'));
  // Cài đặt (cuối) – thẻ con dọc theo nhóm; nút bánh răng / Ctrl+, mở thẻ này
  TsSet := Pages.AddTabSheet;
  TsSet.Caption := _('Cài đặt');
  TsSet.ImageIndex := 13;
  NavSet := TTfaSubNav.CreateNav(Self, TsSet, True);
  NavSet.OnChange := @PagesChange;
  PgSetView := NavSet.AddPage(_('Hiển thị'), 'eye');
  PgSetScan := NavSet.AddPage(_('Quét'), 'scan-search');
  PgSetMail := NavSet.AddPage(_('Email & cảnh báo'), 'mail');
  PgSetJobs := NavSet.AddPage(_('Lịch & tác vụ'), 'calendar-clock');
  PgSetCost := NavSet.AddPage(_('Chi phí lưu trữ'), 'wallet');
  NavSet.SetHint(PgSetCost, _('Quy dung lượng ra tiền (ước tính) để báo cáo cho lãnh đạo'));
  PgSetMenu := NavSet.AddPage(_('Menu chuột phải'), 'mouse-pointer-click');
  PgSetAi := NavSet.AddPage(_('Trợ lý AI (MCP)'), 'bot');
  PgSetLink := NavSet.AddPage(KitLinkTitle, KIT_LINK_ICON);
  PgSetLic := NavSet.AddPage(_('Bản quyền & cập nhật'), 'badge-check');
  NavSet.SetBadge(PgSetMail, 'PRO', False);
  NavSet.SetBadge(PgSetJobs, 'PRO', False);
  NavSet.SetHint(PgSetMail, _('Máy chủ thư, ngưỡng cảnh báo, người nhận theo nhóm dữ liệu (mỗi phòng ban nhận báo cáo của mình)'));
  NavSet.SetBadge(PgSetAi, 'PRO', False);
  {$IFNDEF WINDOWS}
  // nhãn thống nhất cho trang chỉ đọc được trên Windows (Linux / macOS hiện dữ liệu mẫu hoặc hướng dẫn thay thế)
  NavVol.SetBadge(TsVolMain, 'Windows', False);
  NavSet.SetBadge(PgSetMenu, 'Windows', False);
  TsShare.Caption := _('Thư mục chia sẻ') + ' (Windows)';
  {$ENDIF}

  // thẻ cây
  TreeBar := TPanel.Create(Self);
  TreeBar.Parent := TsTree;
  TreeBar.Align := alTop;
  TreeBar.Height := S(34);
  TreeBar.BevelOuter := bvNone;
  TreeBar.Color := clWhite;
  TreeBar.OnResize := @LayoutTreeBar;

  ChkFiles := TCheckBox.Create(Self);
  ChkFiles.Parent := TreeBar;
  ChkFiles.Caption := _('Hiện file trong cây');
  ChkFiles.Checked := FSettings.ShowFiles;
  ChkFiles.Visible := False;   // bật / tắt ở menu Hiển thị
  ChkFiles.OnChange := @ChkFilesChange;

  ChkShell := TCheckBox.Create(Self);
  ChkShell.Parent := TreeBar;
  ChkShell.Caption := _('Menu chuột phải của Windows');
  ChkShell.Checked := FSettings.ShellMenu;
  ChkShell.OnChange := @ChkShellChange;
  ChkShell.Visible := False;
  BuildTreeBar;

  BuildTreemap;
  BuildSettingsTab;

  Tree := NewTree(TsTree, True);
  Tree.Images := TreeImages;
  AddCol(Tree, _('Tên'), 340, False);
  Tree.Header.Columns[0].MinWidth := S(200);
  AddCol(Tree, _('Dung lượng'), 100, True);
  AddCol(Tree, _('Trên đĩa'), 96, True);
  AddCol(Tree, _('% thư mục cha'), 150, True);
  AddCol(Tree, _('Số file'), 84, True);
  AddCol(Tree, _('Thư mục con'), 92, True);
  AddCol(Tree, _('Sửa gần nhất'), 128, True);
  Tree.Header.MainColumn := 0;
  Tree.Header.AutoSizeIndex := 0;
  Tree.Header.Options := Tree.Header.Options + [hoAutoResize];
  Tree.Header.SortColumn := 1;
  Tree.OnInitNode := @TreeInitNode;
  Tree.OnInitChildren := @TreeInitChildren;
  Tree.OnGetText := @TreeGetText;
  Tree.OnGetImageIndex := @TreeGetImage;
  Tree.OnCompareNodes := @TreeCompare;
  Tree.OnBeforeCellPaint := @TreeBeforeCellPaint;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnGetHint := @TreeGetHint;
  Tree.OnFocusChanged := @TreeFocusChanged;
  Tree.OnAfterPaint := @TreeAfterPaint;   // chưa quét: gợi ý kéo thả thư mục vào
  // kéo thả thư mục / ổ đĩa (hoặc file → thư mục chứa) từ Explorer vào cửa sổ để quét
  AllowDropFiles := True;
  OnDropFiles := @FormDropFiles;
  LoadViewOptions;
  AttachColumnMenu(Tree, 'tree');
  TmShow(FSettings.VBool('tm.show', True));

  // thẻ nhóm dữ liệu (phòng ban…)
  UnitsBar := TPanel.Create(Self);
  UnitsBar.Parent := TsUnits;
  UnitsBar.Align := alTop;
  UnitsBar.Height := S(40);
  UnitsBar.BevelOuter := bvNone;
  UnitsBar.Color := clWhite;
  UnitsBar.OnResize := @LayoutUnitsBar;
  lbl := TLabel.Create(Self);
  lbl.Parent := UnitsBar;
  lbl.Caption := _('Hồ sơ');
  lbl.Font.Name := UIFontHead;
  lbl.Font.Style := [fsBold];
  lbl.SetBounds(S(8), S(12), S(50), S(18));
  CbUnitProf := TComboBox.Create(Self);
  CbUnitProf.Parent := UnitsBar;
  CbUnitProf.Style := csDropDownList;
  CbUnitProf.SetBounds(S(60), S(7), S(220), S(26));
  CbUnitProf.OnChange := @UnitProfChange;
  BtnUnitEdit := TTfaButton.Create(Self);
  BtnUnitEdit.Parent := UnitsBar;
  BtnUnitEdit.Icon := 'pencil';
  BtnUnitEdit.Caption := _('Sửa nhóm dữ liệu…');
  BtnUnitEdit.SetBounds(S(290), S(5), S(130), S(30));
  BtnUnitEdit.FitWidth;   // rộng theo chữ – cỡ chữ lớn / tiếng Anh không bị cắt
  BtnUnitEdit.OnClick := @UnitEditClick;
  ChkUnitsNet := TCheckBox.Create(Self);
  ChkUnitsNet.Parent := UnitsBar;
  ChkUnitsNet.Caption := _('Trừ nhóm con khỏi nhóm cha');
  ChkUnitsNet.Hint := _('Có nhóm dữ liệu nằm trong nhóm dữ liệu khác (VD Kế toán và Kế toán\Hoá đơn).') + LineEnding +
    _('Bật: dung lượng nhóm cha không gồm phần của nhóm con – mỗi byte chỉ tính một lần, tổng các dòng = 100%.') + LineEnding +
    _('Tắt: nhóm cha tính cả thư mục (như Properties của Windows); nhóm con không cộng trùng khi gom nhóm.');
  ChkUnitsNet.ShowHint := True;
  ChkUnitsNet.Visible := False;
  ChkUnitsNet.OnClick := @UnitsNetClick;
  LblUnits := TLabel.Create(Self);
  LblUnits.ShowAccelChar := False;
  LblUnits.Parent := UnitsBar;
  LblUnits.Font.Color := ClrMuted;
  LblUnits.AutoSize := False;
  LblUnits.SetBounds(S(432), S(12), S(600), S(18));

  // xu hướng dung lượng (từ lịch sử quét) – dưới danh sách nhóm dữ liệu, bấm tiêu đề để thu gọn
  TrendView := TTrendView.Create(Self);
  TrendView.Parent := TsUnits;
  TrendView.Align := alBottom;
  TrendView.Collapsed := not FSettings.VBool('trend.open', True);
  TrendView.Height := TrendView.WantedHeight;
  TrendView.OnToggle := @TrendToggle;

  LvUnits := NewTree(TsUnits, False);
  LvUnits.Tag := 5;
  LvUnits.Images := TreeImages;
  AddCol(LvUnits, _('Nhóm dữ liệu'), 300, False);
  AddCol(LvUnits, _('Dung lượng'), 100, True);
  AddCol(LvUnits, _('% tổng'), 170, True);
  AddCol(LvUnits, _('Số file'), 90, True);
  AddCol(LvUnits, _('Thư mục con'), 92, True);
  AddCol(LvUnits, _('File cũ'), 110, True);
  AddCol(LvUnits, _('Sửa gần nhất'), 128, True);
  AddCol(LvUnits, _('Khối'), 130, False);
  AddCol(LvUnits, _('So với lần trước'), 120, True);
  AddCol(LvUnits, _('Chi phí/năm (ước tính)'), 150, True);
  LvUnits.Header.SortColumn := 1;
  LvUnits.OnInitNode := @ListInitNode;
  LvUnits.OnGetText := @ListGetText;
  if not Assigned(LvUnits.OnPaintText) then
    LvUnits.OnPaintText := @ListPaintText;
  LvUnits.OnGetImageIndex := @ListGetImage;
  LvUnits.OnCompareNodes := @ListCompare;
  LvUnits.OnBeforeCellPaint := @ListBeforeCellPaint;
  LvUnits.OnGetHint := @TreeGetHint;
  AttachColumnMenu(LvUnits, 'units');
  FillUnitProfiles;

  // thẻ file lớn nhất
  LvFiles := NewTree(TsFiles, False);
  LvFiles.Tag := 1;
  LvFiles.Images := TreeImages;
  AddCol(LvFiles, _('Tên file'), 300, False);
  AddCol(LvFiles, _('Dung lượng'), 100, True);
  AddCol(LvFiles, _('Trên đĩa'), 96, True);
  AddCol(LvFiles, _('Sửa lần cuối'), 128, True);
  AddCol(LvFiles, _('Thư mục'), 420, False);
  LvFiles.Header.SortColumn := 1;
  LvFiles.OnInitNode := @ListInitNode;
  LvFiles.OnGetText := @ListGetText;
  if not Assigned(LvFiles.OnPaintText) then
    LvFiles.OnPaintText := @ListPaintText;
  LvFiles.OnGetImageIndex := @ListGetImage;
  LvFiles.OnCompareNodes := @ListCompare;
  LvFiles.OnGetHint := @TreeGetHint;
  AttachColumnMenu(LvFiles, 'files');

  // thẻ tìm file theo điều kiện (dùng chung cách hiện & menu chuột phải với File lớn nhất)
  FindBar := TFindBar.CreateBar(Self, TsFind, FSettings);
  FindBar.OnSearch := @FindSearch;
  FindBar.OnExport := @FindExport;
  LvFind := NewTree(TsFind, False);
  LvFind.Tag := 1;
  LvFind.Images := TreeImages;
  AddCol(LvFind, _('Tên file'), 300, False);
  AddCol(LvFind, _('Dung lượng'), 100, True);
  AddCol(LvFind, _('Trên đĩa'), 96, True);
  AddCol(LvFind, _('Sửa lần cuối'), 128, True);
  AddCol(LvFind, _('Thư mục'), 420, False);
  AddCol(LvFind, _('Thuộc tính'), 80, False);
  LvFind.Header.SortColumn := 1;
  LvFind.OnInitNode := @ListInitNode;
  LvFind.OnGetText := @ListGetText;
  LvFind.OnPaintText := @ListPaintText;
  LvFind.OnGetImageIndex := @ListGetImage;
  LvFind.OnCompareNodes := @ListCompare;
  LvFind.OnGetHint := @TreeGetHint;
  AttachColumnMenu(LvFind, 'find');

  // thẻ loại file
  LvTypes := NewTree(TsTypes, False);
  LvTypes.Tag := 2;
  AddCol(LvTypes, _('Đuôi file'), 140, False);
  AddCol(LvTypes, _('@cat|Nhóm'), 150, False);
  AddCol(LvTypes, _('Số file'), 100, True);
  AddCol(LvTypes, _('Dung lượng'), 110, True);
  AddCol(LvTypes, _('Tỷ trọng'), 260, True);
  LvTypes.Header.SortColumn := 3;
  LvTypes.TreeOptions.SelectionOptions := [toFullRowSelect];
  LvTypes.OnInitNode := @ListInitNode;
  LvTypes.OnGetText := @ListGetText;
  if not Assigned(LvTypes.OnPaintText) then
    LvTypes.OnPaintText := @ListPaintText;
  LvTypes.OnCompareNodes := @ListCompare;
  LvTypes.OnBeforeCellPaint := @ListBeforeCellPaint;

  // thẻ tuổi file
  LvAges := NewTree(TsAges, False);
  LvAges.Tag := 3;
  AddCol(LvAges, _('Lần sửa cuối'), 180, False);
  AddCol(LvAges, _('Số file'), 100, True);
  AddCol(LvAges, _('Dung lượng'), 110, True);
  AddCol(LvAges, _('Tỷ trọng'), 320, True);
  LvAges.Header.SortColumn := -1;
  LvAges.TreeOptions.SelectionOptions := [toFullRowSelect];
  LvAges.TreeOptions.AutoOptions := LvAges.TreeOptions.AutoOptions - [toAutoSort];
  LvAges.OnInitNode := @ListInitNode;
  LvAges.OnGetText := @ListGetText;
  if not Assigned(LvAges.OnPaintText) then
    LvAges.OnPaintText := @ListPaintText;
  LvAges.OnCompareNodes := @ListCompare;
  LvAges.OnBeforeCellPaint := @ListBeforeCellPaint;

  // thẻ không đọc được
  LvDenied := NewTree(TsDenied, False);
  LvDenied.Tag := 4;
  LvDenied.Images := TreeImages;
  AddCol(LvDenied, _('Thư mục'), 600, False);
  AddCol(LvDenied, _('Lý do'), 260, False);
  LvDenied.Header.SortColumn := 0;
  LvDenied.Header.SortDirection := sdAscending;
  LvDenied.OnInitNode := @ListInitNode;
  LvDenied.OnGetText := @ListGetText;
  LvDenied.OnGetImageIndex := @ListGetImage;
  LvDenied.OnCompareNodes := @ListCompare;

  // bản đồ dung lượng phẳng bên phải các danh sách (mặc định bật; chuột phải tiêu đề cột hoặc nút × để tắt)
  BuildSideMap(0, TsUnits, LvUnits, _('Bản đồ nhóm dữ liệu'));
  BuildSideMap(1, TsTypes, LvTypes, _('Bản đồ theo loại file'));
  BuildSideMap(2, TsAges, LvAges, _('Bản đồ theo tuổi file'));
  BuildSideMap(3, TsFiles, LvFiles, _('Bản đồ file lớn nhất'));
  AttachColumnMenu(LvTypes, 'types');
  AttachColumnMenu(LvAges, 'ages');
  ShowSideMaps(FSettings.VBool('fm.show', True));

  // thẻ phân quyền (giai đoạn 2) – unit riêng tfa_permpanel
  PermPanel := TPermPanel.CreatePanel(Self, FSettings, @PermRoot);
  PermPanel.OnGetSizeTree := @SizeTree;
  PermPanel.Parent := TsPermMx;
  PermPanel.Align := alClient;

  // thẻ trùng lặp (TrungLap) – unit riêng tfa_duppanel
  DupPanel := TDupPanel.CreatePanel(Self, TsDup, FSettings, @DupRoot, @DupUnits);
  DupPanel.OnModelChanged := @DupModelChanged;

  // thẻ Tìm file › Theo loại – unit riêng tfa_typepanel
  TypePanel := TTypePanel.CreatePanel(Self, TsType, FSettings, @DupRoot);
  TypePanel.OnModelChanged := @DupModelChanged;

  // thẻ tạo thư mục (TaoThuMuc) – unit riêng tfa_mkpanel
  MkPanel := TMkPanel.CreatePanel(Self, TsMk, @PermRoot, @DupUnits);
  CmpPanel := TCmpPanel.CreatePanel(Self, TsCmp, FSettings, @CmpRootPath);
  CopyPanel := TCopyPanel.CreatePanel(Self, TsCopy, FSettings);
  CmpPanel.OnCopyMissing := @CmpCopyMissing;
  OrgPanel := TOrgPanel.CreatePanel(Self, TsOrg, FSettings);
  OrgPanel.OnWatchChange := @OrgWatchChange;
  OrgPanel.OnWatchBatch := @OrgWatchBatch;

  // thẻ bảo mật, ổ đĩa & chia sẻ (giai đoạn 5) – unit riêng tfa_secpanel
  SecPanel := TSecPanel.CreatePanel(Self, TsSecMain, FSettings, @DupRoot);
  VolPanel := TVolPanel.CreatePanel(Self, TsVolMain, FSettings, @VolPath);
  SharePanel := TVolPanel.CreatePanel(Self, TsShare, FSettings, @VolPath, vpShares, VolPanel);
  OwnerPanel := TOwnerPanel.CreatePanel(Self, TsOwners, FSettings, @DupRoot);
  OwnerPanel.OnFixOrphans := @OwnersFixOrphans;
  DiskPanel := TDiskPanel.CreatePanel(Self, TsDisk, FSettings);
  DiskPanel.OnSchedule := @DiskSchedule;
  RecyclePanel := TRecyclePanel.CreatePanel(Self, TsRecycle, FSettings);
  RecyclePanel.OnSchedule := @RecycleSchedule;
  UsbFixPanel := TUsbFixPanel.CreatePanel(Self, TsUsbFix, FSettings);
  PermFixPanel := TPermFixPanel.CreatePanel(Self, TsPermFix, FSettings);
  PermFixPanel.OnSchedule := @PermBackupSchedule;
  QuickPanel := TQuickPanel.CreatePanel(Self, TsQuick, FSettings);
  QuickPanel.OnScan := @QuickScan;
  AccessPanel := TAccessPanel.CreatePanel(Self, TsAccess, FSettings);
  TempPanel := TTempPanel.CreatePanel(Self, TsTemp, FSettings);
  AccessPanel.TempPanel := TempPanel;
  AccessPanel.OnTemp := @AccessToTemp;
  GrowthPanel := TGrowthPanel.CreatePanel(Self, TsGrowth, FSettings);
  GrowthPanel.OnSchedule := @GrowthSchedule;
  MigratePanel := TMigratePanel.CreatePanel(Self, TsMigrate, FSettings);
  ReviewPanel := TReviewPanel.CreatePanel(Self, TsReview, FSettings, @ReviewRoot, @ReviewTargets);
  ReviewPanel.OnSchedule := @ReviewSchedule;
  CanaryPanel := TCanaryPanel.CreatePanel(Self, TsCanary, FSettings);
  CanaryPanel.OnSchedule := @CanarySchedule;
  CanaryPanel.OnAlarm := @CanaryAlarm;

  ShowPage(TsTree);

  if Timer = nil then   // đồng hồ quét / kiểm tra giữ nguyên khi dựng lại giao diện (đang quét thì vẫn chạy)
  begin
    Timer := TTimer.Create(Self);
    Timer.Interval := 150;
    Timer.Enabled := False;
    Timer.OnTimer := @TimerTick;
    CheckTimer := TTimer.Create(Self);
    CheckTimer.Interval := 1200;
    CheckTimer.Enabled := False;
    CheckTimer.OnTimer := @CheckTimerTick;
  end;

  UpdateDrive(CbPath.Text);
end;

procedure TMainForm.UpdateAdminButton;
begin
  if IsElevated then
  begin
    BtnAdmin.Kind := bkOk;
    BtnAdmin.Icon := 'shield-check';
    BtnAdmin.Caption := _('Quyền quản trị');
    BtnAdmin.Hint := _('Đang chạy với quyền quản trị (Admin) – đã bật SeBackupPrivilege, đọc được thư mục bị chặn quyền');
    BtnAdmin.Cursor := crDefault;
  end
  else
  begin
    BtnAdmin.Kind := bkWarn;
    BtnAdmin.Icon := 'shield-alert';
    BtnAdmin.Caption := _('Chạy quyền quản trị');
    BtnAdmin.Hint := _('Mở lại với quyền quản trị (Admin, qua UAC) để đọc cả thư mục hệ thống / bị chặn quyền');
  end;
  {$IFNDEF WINDOWS}
  BtnAdmin.Visible := IsElevated;
  {$ENDIF}
end;

procedure TMainForm.LayoutHeader(Sender: TObject);
begin
  if FInLayout then
    Exit;
  FInLayout := True;
  try
    // nút phiên bản đầy đủ chữ; thiếu chỗ (nút bên trái đè lên logo) → thu còn biểu tượng + số phiên bản
    FVerCompact := False;
    LayoutHeaderOnce;
    if (Header.LogoWidth > 0) and (BtnVer.Left < Header.LogoWidth + S(12)) then
    begin
      FVerCompact := True;
      LayoutHeaderOnce;
    end;
  finally
    FInLayout := False;
  end;
end;

procedure TMainForm.LayoutHeaderOnce;
var
  x, h, y: Integer;
begin
  h := S(34);
  y := (Header.Height - h) div 2;
  x := Header.Width - S(14);
  // góc phải (tGKIT): … Hướng dẫn · Giới thiệu · Cài đặt (ngoài cùng)
  BtnSettings.Height := h;
  BtnSettings.FitWidth;
  Dec(x, BtnSettings.Width);
  BtnSettings.SetBounds(x, y, BtnSettings.Width, h);
  BtnAbout.Height := h;
  BtnAbout.FitWidth;
  Dec(x, BtnAbout.Width + S(4));
  BtnAbout.SetBounds(x, y, BtnAbout.Width, h);
  BtnGuide.Height := h;
  BtnGuide.FitWidth;
  Dec(x, BtnGuide.Width + S(4));
  BtnGuide.SetBounds(x, y, BtnGuide.Width, h);
  BtnZoom.Height := h;
  BtnZoom.FitWidth;
  Dec(x, BtnZoom.Width + S(4));
  BtnZoom.SetBounds(x, y, BtnZoom.Width, h);
  BtnLang.Height := h;
  BtnLang.FitWidth;
  Dec(x, BtnLang.Width + S(4));
  BtnLang.SetBounds(x, y, BtnLang.Width, h);
  BtnExport.Height := h;
  BtnExport.FitWidth;
  Dec(x, BtnExport.Width + S(8));
  BtnExport.SetBounds(x, y, BtnExport.Width, h);
  BtnProfiles.Height := h;
  BtnProfiles.FitWidth;
  Dec(x, BtnProfiles.Width + S(8));
  BtnProfiles.SetBounds(x, y, BtnProfiles.Width, h);
  BtnAdmin.Height := h;
  BtnAdmin.FitWidth;
  if BtnAdmin.Visible then
  begin
    Dec(x, BtnAdmin.Width + S(8));
    BtnAdmin.SetBounds(x, y, BtnAdmin.Width, h);
  end;
  // nút phiên bản: ĐẦU dãy nút bên phải (tGKIT mục 5) – cạnh nút trạng thái Quyền quản trị, gần logo; luôn hiện,
  // thiếu chỗ thì chỉ còn biểu tượng + số phiên bản
  BtnVer.Upper := False;
  BtnVer.Height := h;
  if FVerCompact then
    BtnVer.Caption := FVerShort
  else
    BtnVer.Caption := FVerFull;
  BtnVer.FitWidth;
  Dec(x, BtnVer.Width + S(8));
  BtnVer.SetBounds(x, y, BtnVer.Width, h);
  // màn hình hẹp: ẩn chữ, chỉ giữ biểu tượng
  BtnProfiles.Visible := x > S(320);
end;

procedure TMainForm.LayoutTool(Sender: TObject);
var
  x, h, y, rx: Integer;
begin
  h := S(34);
  y := (Tool.Height - h) div 2;
  x := S(14);
  LblPath.SetBounds(x, y + (h - LblPath.Height) div 2, LblPath.Canvas.TextWidth(LblPath.Caption) + S(4), LblPath.Height);
  x := x + LblPath.Width + S(10);
  rx := Tool.Width - S(14);
  BtnStop.Height := h;
  BtnStop.FitWidth;
  Dec(rx, BtnStop.Width);
  BtnStop.SetBounds(rx, y, BtnStop.Width, h);
  BtnScan.Height := h;
  BtnScan.FitWidth;
  BtnScan.Width := Max(BtnScan.Width, S(110));
  Dec(rx, BtnScan.Width + S(8));
  BtnScan.SetBounds(rx, y, BtnScan.Width, h);
  BtnBrowse.Height := h;
  BtnBrowse.FitWidth;
  Dec(rx, BtnBrowse.Width + S(8));
  BtnBrowse.SetBounds(rx, y, BtnBrowse.Width, h);
  BtnDrives.Height := h;
  BtnDrives.FitWidth;
  Dec(rx, BtnDrives.Width + S(8));
  BtnDrives.SetBounds(rx, y, BtnDrives.Width, h);
  CbPath.SetBounds(x, y + (h - CbPath.Height) div 2, Max(S(120), rx - x - S(10)), CbPath.Height);
end;

procedure TMainForm.LayoutInfo(Sender: TObject);
var
  uw: Integer;
begin
  uw := Min(S(420), InfoBar.Width div 2);
  Usage.SetBounds(InfoBar.Width - uw - S(22), S(7), uw, S(36));
  LblSum.SetBounds(S(22), S(6), InfoBar.Width - uw - S(60), LblSum.Height);
  LblSum2.SetBounds(S(22), S(28), InfoBar.Width - uw - S(60), LblSum2.Height);
end;

procedure TMainForm.LayoutStatus(Sender: TObject);
var
  pw, ew: Integer;
begin
  pw := 0;
  // thanh trạng thái tFolderAudit ít thông tin → ô giới thiệu app 1 dòng (Promo.Lines = 1)
  if (Promo <> nil) and Promo.Visible then
  begin
    pw := Promo.PreferredWidth(Max(S(200), StatusBar.Width div 3));
    Promo.SetBounds(StatusBar.Width - pw, 0, pw, StatusBar.Height);
  end;
  Prog.SetBounds(StatusBar.Width - pw - S(190), (StatusBar.Height - S(14)) div 2, S(176), S(14));
  ew := 0;
  if (LblExcl <> nil) and LblExcl.Visible then
  begin
    ew := LblExcl.Canvas.TextWidth(LblExcl.Caption) + S(4);
    LblExcl.SetBounds(StatusBar.Width - pw - S(206) - ew, (StatusBar.Height - LblExcl.Height) div 2, ew,
      LblExcl.Height);
    Inc(ew, S(16));
  end;
  LblStatus.SetBounds(S(14), (StatusBar.Height - LblStatus.Height) div 2,
    Max(S(40), StatusBar.Width - pw - S(220) - ew), LblStatus.Height);
end;

procedure TMainForm.PromoHide(Sender: TObject);
begin
  Promo.Visible := False;
  FSettings.ShowPromo := False;
  FSettings.Save;
  LayoutStatus(nil);
end;

procedure TMainForm.PromoShowClick(Sender: TObject);
begin
  Promo.Visible := Promo.HasApps;
  FSettings.ShowPromo := True;
  FSettings.Save;
  LayoutStatus(nil);
end;

{ --page mở thẳng thẻ, không cần quét trước: TFA_DIRECT_PAGES (tfa_nativehost – danh sách chung với extension trình duyệt, tkit.open) }
procedure TMainForm.RunDirectPage(const User: string);
begin
    if FAutoPage = 'access' then
    begin
      ShowPage(TsAccess);
      AccessPanel.SetTarget(User, FAutoScanPath, (User <> '') and (FAutoScanPath <> ''));
    end
    else if FAutoPage = 'growth' then
    begin
      ShowPage(TsGrowth);
      if FAutoScanPath <> '' then
        GrowthPanel.SetPath(FAutoScanPath, True);
    end
    else if FAutoPage = 'tempaccess' then
      ShowPage(TsTemp)
    else if FAutoPage = 'canary' then
    begin
      ShowPage(TsCanary);
      if FAutoScanPath <> '' then
        CanaryPanel.SetPath(FAutoScanPath);
    end
    else if FAutoPage = 'review' then
      ShowPage(TsReview)
    else if FAutoPage = 'openfiles' then
    begin
      // menu Explorer › Ai đang mở thư mục này: kiểm tra ngay máy chủ chứa thư mục (không quét)
      if FAutoScanPath <> '' then
        CbPath.Text := FAutoScanPath;
      ShowPage(TsShare);
      SharePanel.ShowOpenTab;
      SharePanel.Activated;
    end
    else if FAutoPage = 'permfix' then
    begin
      ShowPage(TsPermFix);
      if FAutoScanPath <> '' then
        PermFixPanel.SetRoot(FAutoScanPath);
      PermFixPanel.Activated;
    end
    else if FAutoPage = 'copy' then
    begin
      ShowPage(TsCopy);
      CopyPanel.Activated;
      if FAutoScanPath <> '' then
        CopyPanel.StartFromSource(FAutoScanPath);
    end
    else
      ShowPage(TsMigrate);
  FAutoPage := '';
end;

procedure TMainForm.FormShowHandler(Sender: TObject);
begin
  if FShown then
    Exit;
  FShown := True;
  LayoutHeader(nil);
  LayoutTool(nil);
  LayoutInfo(nil);
  LayoutStatus(nil);
  // tKit Link: --page access|growth|tempaccess|migrate mở thẳng thẻ, không quét (VD tNetKit: "\\máy\chia sẻ" --page access --user X)
  if AnsiMatchStr(FAutoPage, TFA_DIRECT_PAGES) then
    RunDirectPage(ArgAfter('--user'))
  else if FAutoSet <> '' then
    StartSourceSet(FAutoSet)
  else if FAutoScanPath <> '' then
  begin
    CbPath.Text := FAutoScanPath;
    StartScan(FAutoScanPath);
    FInitScanPath := FAutoScanPath;
    FInitScanAt := Now;
  end;
  // một cửa sổ: lệnh từ menu Explorer / mở app lần nữa chuyển sang đây (Windows)
  SingleRegister(Handle, @ExternalOpen);
  // cập nhật: dọn *.old của lần trước; tự kiểm tra bản mới (khi mở app, cách lần trước ≥ 6 giờ, tắt được)
  CleanupOldFiles;
  if AutoCheckDue(FSettings) and (GetEnvironmentVariable('TFA_DEMO') = '') and
    (GetEnvironmentVariable('TFA_NO_UPDATE') = '') then
  begin
    UpdTimer := TTimer.Create(Self);
    UpdTimer.Interval := 4000;
    UpdTimer.OnTimer := @UpdTimerTick;
    UpdTimer.Enabled := True;
  end;
  RefreshVerBtn;
  // chạy thử đổi ngôn ngữ / cỡ chữ áp dụng ngay (TFA_RELANG / TFA_REZOOM – CLAUDE.md › Kiểm tra)
  if (GetEnvironmentVariable('TFA_RELANG') <> '') or (GetEnvironmentVariable('TFA_REZOOM') <> '') then
  begin
    FReliveTestTmr := TTimer.Create(Self);
    FReliveTestTmr.Interval := 200;
    FReliveTestTmr.OnTimer := @ReliveRetry;
    FReliveTestTmr.Enabled := True;
  end;
end;

{ tự cập nhật: kiểm tra → (Windows portable) tự tải, kiểm tra SHA-256, thay file ở nền → chờ lúc không quét
  → đếm ngược 10 giây rồi tự khởi động lại. Máy khác: hộp thoại có nút mở trang tải. }
procedure TMainForm.UpdTimerTick(Sender: TObject);
begin
  UpdTimerStep;
  RefreshVerBtn;
end;

procedure TMainForm.UpdTimerStep;
var
  busy: Boolean;
  err: string;
begin
  busy := (FJob <> nil) or (FRescanJob <> nil) or (Screen.ActiveForm <> Self);
  // 1) kiểm tra
  if (FUpdThread = nil) and (FInstThread = nil) and not FUpdReady then
  begin
    FUpdThread := TUpdCheckThread.Create(False);
    UpdTimer.Interval := 500;
    Exit;
  end;
  if FUpdThread <> nil then
  begin
    if not FUpdThread.Finished then
      Exit;
    FUpdInfo := TUpdCheckThread(FUpdThread).Info;
    FreeAndNil(FUpdThread);
    if FUpdInfo.Ok or FUpdInfo.NoRelease then
      MarkChecked(FSettings);
    RememberLatest(FSettings, FUpdInfo);
    if not (FUpdInfo.Ok and (CompareVersions(FUpdInfo.Version, AppVersion) > 0)) then
    begin
      UpdTimer.Enabled := False;
      Exit;
    end;
    // Windows portable / Linux tar.gz: tự tải & thay file ở nền. Linux .deb cần mật khẩu quản trị → hỏi qua hộp thoại.
    if (UpdModeOf(FUpdInfo) in [umZip, umTar]) and FSettings.VBool('upd.auto', True) then
    begin
      FInstThread := TInstallThread.Create(FUpdInfo);
      LblStatus.Caption := Format(_('Đang tải bản mới %s ở nền…'), [FUpdInfo.Version]);
      Exit;
    end;
    FUpdReady := False;
    UpdTimer.Enabled := False;
    if FUpdInfo.Version <> FSettings.VStr('upd.skip', '') then
      if ShowUpdateDialog(Self, FUpdInfo, FSettings) then   // Linux .deb (hỏi mật khẩu) / máy khác: mở trang tải
      begin
        QuitAndRestart;
      end;
    Exit;
  end;
  // 2) đang tải / cài ở nền
  if FInstThread <> nil then
  begin
    if not FInstThread.Finished then
      Exit;
    err := FInstThread.Res;
    FreeAndNil(FInstThread);
    if err <> '' then
    begin
      UpdTimer.Enabled := False;
      LblStatus.Caption := _('Không tự cập nhật được: ') + err;
      FUpdInfo.ZipUrl := ''; // hộp thoại chỉ còn nút mở trang tải
      FUpdInfo.TarUrl := '';
      FUpdInfo.DebUrl := '';
      if not busy and ShowUpdateDialog(Self, FUpdInfo, FSettings) then
      begin
        QuitAndRestart;
      end;
      Exit;
    end;
    FUpdReady := True;
    LblStatus.Caption := Format(_('Đã tải bản mới %s – sẽ khởi động lại khi quét xong.'), [FUpdInfo.Version]);
  end;
  // 3) đã cài – đợi lúc rảnh rồi đếm ngược khởi động lại
  if FUpdReady and not busy then
  begin
    UpdTimer.Enabled := False;
    if ShowRestartCountdown(Self, FUpdInfo.Version, 10) then
    begin
      QuitAndRestart;
    end
    else
      LblStatus.Caption := Format(_('Bản %s đã cài – dùng từ lần mở app sau.'), [FUpdInfo.Version]);
  end;
end;

procedure TMainForm.FormKeyDownHandler(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  items: TSelItems;
begin
  if (Key = VK_F5) and (Shift - [ssShift] = []) then
  begin
    Key := 0;
    if (FJob <> nil) or (FRescanJob <> nil) then
      Exit;
    // F5 = quét lại cả gốc · Shift+F5 = quét lại nhánh đang chọn trong cây (file → thư mục chứa nó)
    if (ssShift in Shift) and (FRoot <> nil) then
    begin
      items := GatherSelection(Tree, Tree.FocusedNode);
      if Length(items) >= 1 then
        RescanBranch(items[0].Dir);
      Exit;
    end;
    StartScan(CbPath.Text);
  end
  else if (Pages.ActivePage = TsTree) and (FRoot <> nil) and (((Key = VK_F) and (Shift = [ssCtrl])) or
    ((Key = VK_F3) and (Shift - [ssShift] = []))) then
  begin
    if Key = VK_F then
    begin
      EdFind.SetFocus;
      EdFind.SelectAll;
    end
    else if ssShift in Shift then
      FindGo(-1)
    else
      FindGo(1);
    Key := 0;
  end
  else if (Pages.ActivePage = TsTree) and (ActiveControl = Tree) and (Shift = [ssAlt]) and
    (Key in [VK_LEFT, VK_RIGHT, VK_UP]) then
  begin
    case Key of
      VK_LEFT: NavGo(-1);
      VK_RIGHT: NavGo(1);
      VK_UP: BtnParentClick(nil);
    end;
    Key := 0;
  end
  else if (Key = VK_E) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    if BtnExport.Enabled then
      BtnExportClick(nil);
  end
  else if (Key = VK_F) and (Shift = [ssCtrl, ssShift]) then
  begin
    Key := 0;
    ShowPage(TsQuick);
    QuickPanel.Activated;
  end
  else if (Key = VK_E) and (Shift = [ssCtrl, ssShift]) then
  begin
    Key := 0;
    ExportView(nil, 0);
  end
  else if (Key = VK_OEM_COMMA) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    ShowSettings;
  end
  else if (Key = VK_F1) and (Shift = []) then
  begin
    // hướng dẫn sử dụng – mở đúng mục của thẻ đang xem
    Key := 0;
    OpenUserGuide(GuideAnchor);
  end
  else if (Key = VK_ESCAPE) and ((FJob <> nil) or (FRescanJob <> nil)) then
  begin
    Key := 0;
    StopScan;
  end;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if ModelLocked then
  begin
    CanClose := False;   // RunDupAction đang chạy trên luồng giao diện – đóng lúc này sẽ giải phóng dữ liệu đang dùng
    Exit;
  end;
  if (CmpPanel <> nil) and CmpPanel.Deleting then
  begin
    CanClose := False;   // đang "Xoá ở A các file đã có ở B" – bấm Dừng trước
    LblStatus.Caption := _('Đang xoá ở A các file đã có ở B – bấm Dừng ở thẻ So sánh thư mục trước khi thoát.');
    Exit;
  end;
  // đang theo dõi thư mục → thu nhỏ xuống khay, không thoát (Thoát hẳn: menu khay)
  if (OrgPanel <> nil) and (OrgPanel.WatchCount > 0) and not FQuitting and (Tray <> nil) then
  begin
    CanClose := False;
    Hide;
    if not FTrayTold then
    begin
      FTrayTold := True;
      Tray.BalloonTitle := AppName;
      Tray.BalloonHint := _('Vẫn đang theo dõi thư mục ở khay hệ thống. Thoát hẳn: chuột phải biểu tượng › Thoát.');
      Tray.BalloonFlags := bfInfo;
      Tray.ShowBalloonHint;
    end;
    Exit;
  end;
  if (CopyPanel <> nil) and CopyPanel.Busy and (MessageDlg(_('Sao chép & di chuyển'),
    _('Đang sao chép – dừng lại và thoát? (Chạy lại tác vụ sau sẽ làm tiếp phần còn lại.)'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
  begin
    CanClose := False;
    Exit;
  end;
  if FJob <> nil then
    FJob.Cancel;
  if FRescanJob <> nil then
    FRescanJob.Cancel;
  FSettings.WinMax := WindowState = wsMaximized;
  if WindowState = wsNormal then
  begin
    FSettings.WinLeft := Left;
    FSettings.WinTop := Top;
    FSettings.WinWidth := Width;
    FSettings.WinHeight := Height;
  end;
  FSettings.LastPath := CbPath.Text;
  TmSaveState;
  if DupPanel <> nil then
    DupPanel.StopAndWait;
  if TypePanel <> nil then
    TypePanel.StopAndWait;
  if SecPanel <> nil then
    SecPanel.StopAndWait;
  if SharePanel <> nil then
    SharePanel.StopAndWait;
  if VolPanel <> nil then
    VolPanel.StopAndWait;
  if OwnerPanel <> nil then
    OwnerPanel.StopAndWait;
  if ReviewPanel <> nil then
    ReviewPanel.StopAndWait;
  if DiskPanel <> nil then
    DiskPanel.StopAndWait;
  if RecyclePanel <> nil then
    RecyclePanel.StopAndWait;
  if UsbFixPanel <> nil then
    UsbFixPanel.StopAndWait;
  if PermFixPanel <> nil then
    PermFixPanel.StopAndWait;
  if QuickPanel <> nil then
    QuickPanel.StopAndWait;
  if AccessPanel <> nil then
    AccessPanel.StopAndWait;
  if GrowthPanel <> nil then
    GrowthPanel.StopAndWait;
  if MigratePanel <> nil then
    MigratePanel.StopAndWait;
  if PermPanel <> nil then
    PermPanel.StopAndWait;
  if CmpPanel <> nil then
    CmpPanel.StopAndWait;
  if CopyPanel <> nil then
    CopyPanel.StopAndWait;
  if OrgPanel <> nil then
  begin
    OrgPanel.StopAndWait;
    OrgPanel.StopAllWatchers(True);   // giữ đánh dấu: lần mở sau tự theo dõi lại
  end;
  if Tray <> nil then
    Tray.Visible := False;
  FSettings.Save;
  CanClose := True;
end;

{ ---------------- quét ---------------- }

procedure TMainForm.SetBusy(B: Boolean);
begin
  BtnScan.Enabled := not B;
  BtnStop.Enabled := B;
  BtnExport.Enabled := not B;
  BtnBrowse.Enabled := not B;
  BtnDrives.Enabled := not B;
  Prog.Visible := B;
  if B then
    Screen.Cursor := crAppStart
  else
    Screen.Cursor := crDefault;
end;

procedure TMainForm.ClearLists;
var
  i: Integer;
begin
  LvFiles.Clear;
  LvFind.Clear;
  FFindRefs := nil;
  LvTypes.Clear;
  LvAges.Clear;
  LvDenied.Clear;
  LvUnits.Clear;
  FTopRefs := nil;
  FUnits := nil;
  for i := 0 to 3 do
    if FmView[i] <> nil then
      FmView[i].Clear;
  FindReset;
  FCrumbDirs := nil;
  if Crumbs <> nil then
    Crumbs.SetItems(nil);
end;

procedure TMainForm.ClearResults;
begin
  if DupPanel <> nil then
    DupPanel.Reset;   // kết quả trùng lặp trỏ vào mô hình cũ
  if TypePanel <> nil then
    TypePanel.Reset;
  if SecPanel <> nil then
    SecPanel.Reset;
  if VolPanel <> nil then
    VolPanel.Reset;
  if OwnerPanel <> nil then
    OwnerPanel.Reset;
  ClearLists;
  Tree.Clear;
  if Tm <> nil then
  begin
    // bản đồ không được giữ con trỏ vào mô hình sắp giải phóng
    Tm.Selected := nil;
    Tm.Root := nil;
    Tm.ModelChanged;
  end;
  FreeAndNil(FRoot);
  if (Tm <> nil) and not (csDestroying in ComponentState) then
    TmSetRoot(nil);   // FRoot = nil → nhãn & nút về trạng thái trống
  FTypes := nil;
  FCats := nil;
  FAges := nil;
  FDenied.Clear;
  if (PermPanel <> nil) and not (csDestroying in ComponentState) then
    PermPanel.SizesChanged;   // bỏ dung lượng cũ ở tiêu đề ma trận phân quyền
end;

procedure TMainForm.StartScan(const APath: string);
var
  p, miss: string;
  opt: TScanOptions;
  srcs: TStringArray;
  i, ok: Integer;
  setsL: TStringList;
  ss: TSourceSet;
begin
  if (FJob <> nil) or (FRescanJob <> nil) or ModelLocked then
    Exit;
  if not RemoteGate(APath) then
    Exit;
  // quét nhiều nguồn: "nguồn 1|nguồn 2|…" (PRO) – gốc ảo mang tên bộ nguồn
  if IsMultiSource(APath) then
  begin
    if not ProAllowed(pfMultiSource) then
    begin
      ProLockedDlg(pfMultiSource);
      Exit;
    end;
    srcs := SplitSources(APath);
    miss := '';
    ok := 0;
    for i := 0 to High(srcs) do
      if IsRemoteUri(srcs[i]) or DirectoryExists(NormalizeScanPath(srcs[i])) then
        Inc(ok)
      else
        miss := miss + LineEnding + '  ' + srcs[i];
    if ok = 0 then
    begin
      MessageDlg(AppName, _('Không mở được nguồn nào:') + miss, mtWarning, [mbOK], 0);
      Exit;
    end;
    if (miss <> '') and (MessageDlg(AppName, _('Không mở được các nguồn sau – vẫn quét các nguồn còn lại?') + miss,
      mtWarning, [mbYes, mbNo], 0) <> mrYes) then
      Exit;
    p := JoinSources(srcs);
    if FScanSetPending <> '' then
      FScanSet := FScanSetPending
    else
    begin
      FScanSet := _('Nhiều nguồn');
      setsL := ListSourceSets;
      try
        for i := 0 to setsL.Count - 1 do
          if LoadSourceSet(setsL[i], ss) and SameText(JoinSources(ss.Paths), p) then
            FScanSet := ss.Name;
      finally
        setsL.Free;
      end;
    end;
    FScanSetPending := '';
    CbPath.Text := p;
    FSettings.AddRecent(p);
    FSettings.LastPath := p;
    CbPath.Items.Assign(FSettings.Recent);
    CbPath.Text := p;
    ClearResults;
    UpdateDrive(srcs[0]);
    LblSum.Caption := _('Đang quét…');
    LblSum2.Caption := FScanSet + ' (' + IntToStr(Length(srcs)) + ')';
    opt := DefaultScanOptions;
    opt.Threads := FSettings.Threads;
    opt.Excludes := FSettings.Excludes;
    FJob := TScanJob.CreateMulti(FScanSet, srcs, opt);
    FJob.Start;
    SetBusy(True);
    Timer.Enabled := True;
    Exit;
  end;
  FScanSet := '';
  FScanSetPending := '';
  p := NormalizeScanPath(APath);
  if p = '' then
  begin
    MessageDlg(AppName, _('Hãy nhập hoặc chọn ổ đĩa / thư mục cần quét.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if not IsRemoteUri(p) and not DirectoryExists(p) then
  begin
    MessageDlg(AppName, _('Không tìm thấy hoặc không mở được:') + LineEnding + p, mtWarning, [mbOK], 0);
    Exit;
  end;
  CbPath.Text := p;
  FSettings.AddRecent(p);
  FSettings.LastPath := p;
  CbPath.Items.Assign(FSettings.Recent);
  CbPath.Text := p;
  ClearResults;
  UpdateDrive(p);
  LblSum.Caption := _('Đang quét…');
  LblSum2.Caption := p;
  opt := DefaultScanOptions;
  opt.Threads := FSettings.Threads;
  opt.Excludes := FSettings.Excludes;
  FJob := TScanJob.Create(p, opt);
  FJob.Start;
  SetBusy(True);
  Timer.Enabled := True;
end;

procedure TMainForm.StopScan;
begin
  if FJob <> nil then
    FJob.Cancel;
  if FRescanJob <> nil then
    FRescanJob.Cancel;
  LblStatus.Caption := _('Đang dừng…');
end;

procedure TMainForm.TimerTick(Sender: TObject);
var
  j: TScanJob;
begin
  j := FJob;
  if j = nil then
    j := FRescanJob;
  if j = nil then
  begin
    Timer.Enabled := False;
    Exit;
  end;
  if j.Done then
  begin
    if (j = FRescanJob) and ModelLocked(True) then
      Exit;   // chờ xử lý trùng lặp xong rồi mới thay nhánh (timer vẫn chạy)
    Timer.Enabled := False;
    if j = FJob then
      ScanFinished
    else
      RescanFinished;
    Exit;
  end;
  LblStatus.Caption := Format(_('Đang quét: %s file · %s thư mục · %s · %s – %s'),
    [FmtInt(j.FilesScanned), FmtInt(j.DirsScanned), FmtSize(j.BytesScanned), FmtDuration(j.ElapsedMs),
    j.CurrentPath]);
  if j = FJob then
    LblSum.Caption := _('Đang quét… ') + FmtSize(j.BytesScanned);
end;

procedure TMainForm.ScanFinished;
var
  i: Integer;
  miss, rerr: string;
begin
  miss := '';
  FInfo.Path := FJob.Path;
  FInfo.ScanMs := FJob.ElapsedMs;
  FInfo.Partial := FJob.Cancelled;
  FInfo.Elevated := IsElevated;
  FInfo.ScanEnd := Now;
  rerr := FJob.RemoteError;
  FRoot := FJob.DetachRoot;
  FreeAndNil(FJob);
  SetBusy(False);
  FPrevSnap := '';
  if FSettings.History then
    FPrevSnap := FindPrevSnapshot(FRoot.FullPath, FInfo.ScanEnd);
  if FRoot.Virtual then
  begin
    for i := 0 to FRoot.DirCount - 1 do
      if dfError in FRoot.Dirs[i].Flags then
        miss := miss + LineEnding + '  ' + FRoot.Dirs[i].Name + ' – ' + ErrorText(FRoot.Dirs[i].ErrorCode);
    if miss <> '' then
      MessageDlg(AppName, _('Không đọc được nguồn:') + miss + IfThen(rerr <> '', LineEnding + LineEnding + rerr), mtWarning, [mbOK], 0)
    else if rerr <> '' then
      LblStatus.Caption := rerr;
  end
  else if ((dfError in FRoot.Flags) or (IsRemoteUri(FRoot.Name) and (dfDenied in FRoot.Flags))) and
    (FRoot.DirCount = 0) and (FRoot.FileCount = 0) then
  begin
    LblStatus.Caption := _('Không đọc được ') + FRoot.FullPath + ' – ' + ErrorText(FRoot.ErrorCode);
    MessageDlg(AppName, _('Không đọc được ') + FRoot.FullPath + LineEnding + ErrorText(FRoot.ErrorCode) +
      IfThen(rerr <> '', LineEnding + LineEnding + rerr), mtError, [mbOK], 0);
  end
  else if rerr <> '' then
    LblStatus.Caption := _('Có thư mục không đọc được: ') + rerr;
  FillResults;
  CheckAlerts;
  // lưu lần quét này vào lịch sử (trên máy) để lần sau so sánh
  if FSettings.History and not FInfo.Partial and (FRoot.TotalFiles + FRoot.TotalDirs > 0) then
    SaveSnapshot(FRoot, FUnits, FInfo.ScanEnd);
  RefreshTrend;
  DemoStep;
  if (FAutoPage <> '') and not FInfo.Partial then
    OpenAutoPage;
  // lệnh từ Explorer chờ lần quét này dừng / xong
  StartPendingTimer;
  if FInfo.Partial then
    LblStatus.Caption := Format(_('Đã dừng sau %s – số liệu chưa đầy đủ.'), [FmtDuration(FInfo.ScanMs)])
  else
    LblStatus.Caption := Format(_('Hoàn tất quét trong %s · %s · %s file · %s thư mục · %s thư mục không đọc được'),
      [FmtDuration(FInfo.ScanMs), FmtSize(FRoot.TotalSize), FmtInt(FRoot.TotalFiles), FmtInt(FRoot.TotalDirs),
      FmtInt(FRoot.DeniedCount)]);
end;

{ Chụp ảnh tự động (CI / tài liệu): biến môi trường TFA_DEMO = units | files | types | ages | denied | perm |
  export | profiles | style | about – sau khi quét xong mở thẻ / hộp thoại tương ứng. }
procedure TMainForm.DemoStep;
var
  t: TTimer;
begin
  if GetEnvironmentVariable('TFA_DEMO') = '' then
    Exit;
  t := TTimer.Create(Self);
  t.Interval := 400;
  t.OnTimer := @DemoTimer;
  t.Enabled := True;
end;

procedure TMainForm.DemoTimer(Sender: TObject);
var
  d, r: string;
  sl: TStringList;
  hd: TReportHead;
  n: PVirtualNode;
  rc: TRect;
  mi: TMenuItem;
  ui: TUpdInfo;
  vt: TViewTable;
  k: Integer;
begin
  TTimer(Sender).Enabled := False;
  d := LowerCase(GetEnvironmentVariable('TFA_DEMO'));
  if d = 'mail' then
  begin
    ShowPage(PgSetMail);
    Exit;
  end;
  if (d = 'settings') or (d = 'settingsscan') or (d = 'settingslic') or (d = 'settingsai') or (d = 'settingslink') then
  begin
    if d = 'settingsscan' then ShowPage(PgSetScan)
    else if d = 'settingsai' then ShowPage(PgSetAi)
    else if d = 'settingslink' then ShowPage(PgSetLink)
    else if d = 'settingslic' then ShowPage(PgSetLic)
    else ShowPage(PgSetView);
    Exit;
  end;
  if d = 'unitmail' then
  begin
    ShowPage(PgSetMail);
    MailPages.ActivePageIndex := 1;
    Exit;
  end;
  if (d = 'jobs') or (d = 'jobedit') then
  begin
    ShowPage(PgSetJobs);
    if d = 'jobedit' then
      JobsPane.NewJob(jkScan);
    Exit;
  end;
  if d = 'sources' then
  begin
    SourceSetsClick(nil);
    Exit;
  end;
  if d = 'schedule' then
  begin
    ScheduleScanClick;
    Exit;
  end;
  if d = 'remote' then
  begin
    RemoteClick(nil);
    Exit;
  end;
  if d = 'pro' then
  begin
    ShowProActivate(Self);
    Exit;
  end;
  if d = 'prolocked' then
  begin
    ProLockedDlg(pfMultiSource);
    Exit;
  end;
  if d = 'find' then
  begin
    // tìm trong cây: TFA_DEMO_FIND = chuỗi cần tìm (mặc định "log")
    EdFind.Text := GetEnvironmentVariable('TFA_DEMO_FIND');
    if EdFind.Text = '' then
      EdFind.Text := 'log';
    FindTimer.Enabled := False;
    DoFind;
    FindGo(1);
  end
  else if d = 'expand' then
    ExpandToLevel(2)
  else if d = 'filter' then
  begin
    // lọc: chỉ ảnh + ẩn thư mục rỗng
    mi := TMenuItem.Create(nil);
    try
      mi.Tag := 11;
      FilterItemClick(mi);
      if not FHideEmpty then
      begin
        mi.Tag := 1;
        FilterItemClick(mi);
      end;
    finally
      mi.Free;
    end;
    ExpandToLevel(2);
  end
  else if d = 'update' then
  begin
    // hộp thoại có bản mới (dữ liệu mẫu, không gọi mạng)
    ui := Default(TUpdInfo);
    ui.Ok := True;
    ui.Version := '1.1.0';
    ui.Notes := '## ' + _('Thay đổi') + LineEnding + '- ' + _('Bản đồ dung lượng ở mọi thẻ') + LineEnding + '- ' +
      _('Sửa lỗi khi quét ổ mạng');
    ui.ZipUrl := 'x';
    ui.ShaUrl := 'x';
    ui.TarUrl := 'x';
    ui.TarShaUrl := 'x';
    ShowUpdateDialog(Self, ui, FSettings);
  end
  else if d = 'restart' then
    ShowRestartCountdown(Self, '1.1.0', 8)
  else if d = 'settings' then
    ShowSettings
  else if d = 'exportmenu' then
    BtnExportClick(BtnExport)
  else if d = 'viewexp' then
  begin
    // xuất bảng "như đang hiển thị" của cây (mở 1 cấp) và thẻ Loại file vào TFA_DEMO_OUT
    ExpandToLevel(1);
    r := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TFA_DEMO_OUT'));
    for k := 0 to 1 do
    begin
      if k = 1 then
        ShowPage(TsTypes);
      vt := TableFromControl(FindTableIn(CurPage, nil));
      try
        vt.Title := CurPageCaption;
        vt.RootPath := FRoot.FullPath;
        vt.Notes.Add(_('Thư mục: ') + FRoot.FullPath);
        WriteTableCsv(vt, r + 'view' + IntToStr(k) + '.csv', ';');
        WriteTableHtml(vt, r + 'view' + IntToStr(k) + '.html', '', False);
        WritePdfTable(vt, FProfiles[0], r + 'view' + IntToStr(k) + '.pdf');
      finally
        vt.Free;
      end;
    end;
    Close;
  end
  else if d = 'viewmenu' then
    BtnViewClick(nil)
  else if d = 'menu' then
  begin
    // menu chuột phải: loại tạm 1 thư mục (hiện số đếm ở thanh trạng thái) rồi mở menu ở thư mục kế
    ExpandToLevel(1);
    n := Tree.GetFirstChild(Tree.GetFirst);
    if n <> nil then
    begin
      Tree.ClearSelection;
      Tree.FocusedNode := n;
      Tree.Selected[n] := True;
      ExcludeItems(GatherSelection(Tree, n), False);
      n := Tree.GetFirstChild(Tree.GetFirst);
      if n <> nil then
      begin
        Tree.ClearSelection;
        Tree.FocusedNode := n;
        Tree.Selected[n] := True;
        rc := Tree.GetDisplayRect(n, 0, True);
        ShowContextMenu(Tree, Tree.ClientToScreen(Point(rc.Left + S(40), rc.Bottom)));
      end;
    end;
  end
  else if d = 'units' then ShowPage(TsUnits)
  else if d = 'findq' then
  begin
    ShowPage(TsFind);
    FindBar.SetQueryText(GetEnvironmentVariable('TFA_FIND'));
    FindRun(True);
  end
  else if d = 'files' then ShowPage(TsFiles)
  else if d = 'types' then ShowPage(TsTypes)
  else if d = 'ages' then ShowPage(TsAges)
  else if d = 'denied' then ShowPage(TsDenied)
  else if (d = 'ftype') or (d = 'ftypereal') then
  begin
    ShowPage(TsType);
    TypePanel.Run(IfThen(d = 'ftype', 'video', ''), d = 'ftypereal');
  end
  else if (d = 'dup') or (d = 'dupwarn') then
  begin
    ShowPage(TsDup);
    DupPanel.Run;
    if d = 'dupwarn' then
    begin
      r := 'D:\tFolderAudit-CachLy';
      ConfirmDupAction(Self, 2, 3, 4900000, r, PermRoot);
    end;
  end
  else if (d = 'perm') or (d = 'permexport') then
  begin
    ShowPage(TsPermMx);
    PermPanel.Run;
  end
  else if d = 'owners' then
    ShowPage(TsOwners)
  else if d = 'review' then
  begin
    ShowPage(TsReview);
    ReviewPanel.Activated;
  end
  else if d = 'canary' then
  begin
    ShowPage(TsCanary);
    CanaryPanel.Activated;
  end
  else if d = 'shares' then
  begin
    ShowPage(TsShare);
    SharePanel.Activated;
  end
  else if (d = 'security') or (d = 'securitydeep') then
  begin
    ShowPage(TsSecMain);
    SecPanel.Activated;
    if d = 'securitydeep' then
      SecPanel.RunDeep;
  end
  else if d = 'disk' then
  begin
    ShowPage(TsDisk);
    DiskPanel.Activated;
  end
  else if d = 'recycle' then
  begin
    ShowPage(TsRecycle);
    RecyclePanel.Activated;
  end
  else if d = 'usbfix' then
  begin
    ShowPage(TsUsbFix);
    UsbFixPanel.Activated;
    UsbFixPanel.SetPath('E:\');
    UsbFixPanel.CheckNow;
  end
  else if d = 'permfix' then
  begin
    ShowPage(TsPermFix);
    PermFixPanel.Activated;
  end
  else if d = 'access' then
  begin
    ShowPage(TsAccess);
    AccessPanel.SetTarget(GetEnvironmentVariable('TFA_ACCESS_USER'), GetEnvironmentVariable('TFA_ACCESS_PATH'), True);
  end
  else if d = 'tempaccess' then
  begin
    ShowPage(TsTemp);
    TempPanel.Activated;
  end
  else if d = 'migrate' then
    ShowPage(TsMigrate)
  else if d = 'growth' then
  begin
    ShowPage(TsGrowth);
    GrowthPanel.SetPath('D:\Data', True);
  end
  else if d = 'quick' then
  begin
    ShowPage(TsQuick);
    QuickPanel.SetQuery(GetEnvironmentVariable('TFA_FIND'));
    QuickPanel.Activated;
  end
  else if d = 'volume' then
  begin
    ShowPage(TsVolMain);
    VolPanel.Activated;
  end
  else if d = 'volopen' then
  begin
    ShowPage(TsShare);
    SharePanel.Activated;
    SharePanel.ShowOpenTab;
  end
  else if d = 'mkdir' then
  begin
    ShowPage(TsMk);
    MkPanel.Activated;
  end
  else if d = 'cmp' then
  begin
    ShowPage(TsCmp);
    if GetEnvironmentVariable('TFA_CMP_A') <> '' then
      CmpPanel.SetPaths(GetEnvironmentVariable('TFA_CMP_A'), GetEnvironmentVariable('TFA_CMP_B'));
    CmpPanel.Activated;
    if GetEnvironmentVariable('TFA_CMP_A') <> '' then
      CmpPanel.Run;
    if GetEnvironmentVariable('TFA_CMP_COPY') <> '' then
    begin
      while CmpPanel.Busy do
      begin
        Application.ProcessMessages;
        Sleep(20);
      end;
      CmpPanel.DemoCopyMissing;
    end;
  end
  else if d = 'organize' then
  begin
    ShowPage(TsOrg);
    OrgPanel.Activated;
    if GetEnvironmentVariable('TFA_CMP_A') <> '' then
      OrgPanel.DemoPlan(GetEnvironmentVariable('TFA_CMP_A'), StrToIntDef(GetEnvironmentVariable('TFA_ORG_PRESET'), 0));
  end
  else if d = 'copy' then
  begin
    ShowPage(TsCopy);
    CopyPanel.Activated;
    if GetEnvironmentVariable('TFA_CMP_A') <> '' then
      CopyPanel.DemoPlan(GetEnvironmentVariable('TFA_CMP_A'), GetEnvironmentVariable('TFA_CMP_B'),
        StrToIntDef(GetEnvironmentVariable('TFA_COPY_MODE'), 0));
  end
  else if (d = 'export') or (d = 'exportsplit') or (d = 'exportbook') then BtnExportClick(nil)
  else if d = 'profiles' then BtnProfilesClick(nil)
  else if (d = 'style') and (FProfiles.Count > 0) then EditReportStyle(Self, FProfiles[0], FRoot)
  else if d = 'about' then BtnAboutClick(nil)
  else if d = 'guide' then OpenUserGuide(GetEnvironmentVariable('TFA_DEMO_ANCHOR'))
  else if d = 'guidecli' then ShowGuide(gkCli, GetEnvironmentVariable('TFA_DEMO_ANCHOR'))
  else if d = 'head' then
  begin
    hd := FSettings.PermHead;
    hd.Subtitle := _('Kỳ báo cáo: Quý {quarter}/{year}');
    hd.DocNo := 'PQ-{year}-01/CNTT';
    hd.Classif := _('Nội bộ');
    hd.Recipient := _('Ban Giám đốc');
    hd.DateFmt := 2;
    hd.Footer := _('Tài liệu nội bộ – không phát tán');
    EditReportHead(Self, hd, PermRoot);
  end
  else if d = 'folderpick' then
  begin
    sl := TStringList.Create;
    try
      r := PermRoot;
      PickUnitFolders(Self, r, True, sl);
    finally
      sl.Free;
    end;
  end;
end;

function TMainForm.PermRoot: string;
begin
  Result := Trim(CbPath.Text);
end;

procedure TMainForm.PathTextChanged(Sender: TObject);
begin
  if PermPanel <> nil then
    PermPanel.RootChanged;
end;

procedure TMainForm.FillResults;
begin
  FExclCount := 0;
  FilterRecompute;
  UpdateExclLabel;
  Tree.BeginUpdate;
  try
    Tree.Clear;
    if FRoot <> nil then
      Tree.RootNodeCount := 1;
  finally
    Tree.EndUpdate;
  end;
  Tm.Selected := nil;
  TmSetRoot(FRoot);
  Tm.ModelChanged;
  FHist.Clear;
  FHistPos := -1;
  if Tree.GetFirst <> nil then
  begin
    Tree.FocusedNode := Tree.GetFirst;
    Tree.Selected[Tree.GetFirst] := True;
  end;
  RefreshDerived;
  UpdateSummary;
end;

{ dựng lại giao diện (đổi ngôn ngữ / cỡ chữ): như RefreshDerived nhưng dùng lại số liệu đã tính (không duyệt lại mô hình) }
procedure TMainForm.RestoreDerived(const ATop: TFileRefArray; const ATypes, ACats, AAges: TStatRowArray);
begin
  FilterApply;
  FTopRefs := ATop;
  FTypes := ATypes;
  FCats := ACats;
  FAges := AAges;
  LvFiles.RootNodeCount := Length(FTopRefs);
  LvTypes.RootNodeCount := Length(FTypes);
  LvAges.RootNodeCount := Length(FAges);
  LvDenied.RootNodeCount := FDenied.Count;
  UpdateSideMap(1);
  UpdateSideMap(2);
  UpdateSideMap(3);
  NavFind.SetBadge(TsFiles, FmtInt(Length(FTopRefs)), False);
  if FFindActive then
    FindRun(False);
  NavPerm.SetBadge(TsDenied, FmtInt(FDenied.Count), FDenied.Count > 0);
  if FDenied.Count > 0 then
    TsGrpClass.Caption := Format(_('Phân loại file (%s)'), [FmtInt(FDenied.Count)])
  else
    TsGrpClass.Caption := _('Phân loại file');
  RefreshUnits;
  if Tree.FocusedNode <> nil then
    TreeFocusChanged(Tree, Tree.FocusedNode, 0);
end;

procedure TMainForm.RefreshDerived;
begin
  FilterRecompute;
  FilterApply;
  ClearLists;
  FDenied.Clear;
  if FRoot = nil then
    Exit;
  FTopRefs := CollectTopFiles(FRoot, 1000);
  FTypes := ComputeTypes(FRoot, FCats);
  FAges := ComputeAges(FRoot, Now);
  CollectDenied(FRoot, FDenied, 100000);
  LvFiles.RootNodeCount := Length(FTopRefs);
  LvTypes.RootNodeCount := Length(FTypes);
  LvAges.RootNodeCount := Length(FAges);
  LvDenied.RootNodeCount := FDenied.Count;
  UpdateSideMap(1);
  UpdateSideMap(2);
  UpdateSideMap(3);
  NavFind.SetBadge(TsFiles, FmtInt(Length(FTopRefs)), False);
  if FFindActive then
    FindRun(False);
  NavPerm.SetBadge(TsDenied, FmtInt(FDenied.Count), FDenied.Count > 0);
  // còn thư mục không đọc được → báo ngay trên thẻ nhóm để không bị bỏ sót
  if FDenied.Count > 0 then
    // bỏ ⚠ (Exo 2 không có → ô vuông), giữ chuỗi dịch sẵn
    TsGrpClass.Caption := Format(_('Phân loại file (%s)'), [FmtInt(FDenied.Count)])
  else
    TsGrpClass.Caption := _('Phân loại file');
  RefreshUnits;
  if DupPanel <> nil then
    DupPanel.ModelRefreshed;
  if PermPanel <> nil then
    PermPanel.SizesChanged;   // dung lượng ở tiêu đề ma trận phân quyền
  // đường dẫn (breadcrumb) theo mục đang chọn – sau khi xoá / quét lại
  if Tree.FocusedNode <> nil then
    TreeFocusChanged(Tree, Tree.FocusedNode, 0);
end;

function TMainForm.SizeTree(out ScanTime: TDateTime): TDirNode;
begin
  ScanTime := FInfo.ScanEnd;
  Result := DupRoot;
end;

procedure TMainForm.CmpCopyMissing(const A, B: string; const Rels: TStringArray);
begin
  ShowPage(TsCopy);
  CopyPanel.Activated;
  CopyPanel.LoadFromCompare(A, B, Rels);
end;

function TMainForm.CmpRootPath: string;
begin
  if DupRoot <> nil then
    Result := DupRoot.FullPath
  else
    Result := '';
end;

function TMainForm.DupRoot: TDirNode;
begin
  if (FJob <> nil) or (FRescanJob <> nil) then
    Result := nil   // đang quét
  else
    Result := FRoot;
end;

function TMainForm.VolPath: string;
begin
  if DupRoot <> nil then
    Result := FRoot.FullPath
  else
    Result := PermRoot;
end;

function TMainForm.DupUnits: TUnitRowArray;
begin
  Result := FUnits;
end;

function TMainForm.NavOf(P: TWinControl): TTfaSubNav;
begin
  Result := nil;
  if (NavClass <> nil) and NavClass.HasPage(P) then
    Result := NavClass
  else if (NavFind <> nil) and NavFind.HasPage(P) then
    Result := NavFind
  else if (NavTools <> nil) and NavTools.HasPage(P) then
    Result := NavTools
  else if (NavSet <> nil) and NavSet.HasPage(P) then
    Result := NavSet
  else if (NavVol <> nil) and NavVol.HasPage(P) then
    Result := NavVol
  else if (NavPerm <> nil) and NavPerm.HasPage(P) then
    Result := NavPerm
  else if (NavSec <> nil) and NavSec.HasPage(P) then
    Result := NavSec;
end;

procedure TMainForm.ShowPage(P: TWinControl);
var
  nav: TTfaSubNav;
begin
  if P is TTabSheet then
  begin
    Pages.ActivePage := TTabSheet(P);
    PagesChange(nil);
    Exit;
  end;
  nav := NavOf(P);
  if nav = nil then
    Exit;
  Pages.ActivePage := TTabSheet(nav.Parent);
  nav.ActivePage := TPanel(P);
  PagesChange(nil);
end;

function TMainForm.IsShown(P: TWinControl): Boolean;
var
  nav: TTfaSubNav;
begin
  if P is TTabSheet then
    Exit(Pages.ActivePage = P);
  nav := NavOf(P);
  Result := (nav <> nil) and (Pages.ActivePage = nav.Parent) and (nav.ActivePage = P);
end;

function TMainForm.CurPage: TWinControl;
var
  i: Integer;
begin
  Result := Pages.ActivePage;
  if Result = nil then
    Exit;
  for i := 0 to Pages.ActivePage.ControlCount - 1 do
    if Pages.ActivePage.Controls[i] is TTfaSubNav then
      Exit(TTfaSubNav(Pages.ActivePage.Controls[i]).ActivePage);
end;

function TMainForm.CurPageCaption: string;
var
  p: TWinControl;
  nav: TTfaSubNav;
begin
  p := CurPage;
  nav := NavOf(p);
  if nav <> nil then
    Result := nav.GetCaption(TPanel(p))
  else if p <> nil then
    Result := StringReplace(TTabSheet(p).Caption, '&&', '&', [rfReplaceAll])
  else
    Result := '';
end;

{ neo trong hướng dẫn sử dụng (docs/huong-dan-su-dung.md – "## Tên {#neo}") của thẻ đang xem }
function TMainForm.GuideAnchor: string;
var
  p: TWinControl;
begin
  p := CurPage;
  if p = TsTree then
    Result := 'tree'
  else if p = TsUnits then
    Result := 'units'
  else if p = TsTypes then
    Result := 'types'
  else if p = TsAges then
    Result := 'ages'
  else if p = TsDenied then
    Result := 'denied'
  else if p = TsOwners then
    Result := 'owners'
  else if p = TsReview then
    Result := 'review'
  else if p = TsCanary then
    Result := 'canary'
  else if p = TsShare then
    Result := 'shares'
  else if p = TsFind then
    Result := 'find'
  else if p = TsType then
    Result := 'ftype'
  else if p = TsFiles then
    Result := 'files'
  else if p = TsDup then
    Result := 'dup'
  else if (p = TsPerm) or (p = TsPermMx) then
    Result := 'perm'
  else if (p = TsSec) or (p = TsSecMain) then
    Result := 'sec'
  else if (p = TsVol) or (p = TsVolMain) then
    Result := 'vol'
  else if p = TsDisk then
    Result := 'disk'
  else if p = TsRecycle then
    Result := 'recycle'
  else if p = TsUsbFix then
    Result := 'usbfix'
  else if p = TsPermFix then
    Result := 'permfix'
  else if p = TsQuick then
    Result := 'quick'
  else if p = TsAccess then
    Result := 'access'
  else if p = TsTemp then
    Result := 'tempaccess'
  else if p = TsGrowth then
    Result := 'growth'
  else if p = TsMigrate then
    Result := 'migrate'
  else if p = TsMk then
    Result := 'mk'
  else if p = TsCopy then
    Result := 'copy'
  else if p = TsOrg then
    Result := 'org'
  else if p = TsCmp then
    Result := 'cmp'
  else
    Result := '';
  // chưa quét: các thẻ cần kết quả quét → mục Bắt đầu (Phân quyền, Ổ đĩa, Công cụ dùng được khi chưa quét)
  if (FRoot = nil) and AnsiMatchStr(Result, ['', 'tree', 'units', 'types', 'ages', 'denied', 'owners', 'find', 'files', 'dup', 'sec']) then
    Result := 'start';
end;

procedure TMainForm.PagesChange(Sender: TObject);
begin
  if SvcRebuilding then
    Exit;   // đang huỷ giao diện cũ (đổi ngôn ngữ / cỡ chữ)
  if (MkPanel <> nil) and IsShown(TsMk) then
    MkPanel.Activated;
  if (CmpPanel <> nil) and IsShown(TsCmp) then
    CmpPanel.Activated;
  if (CopyPanel <> nil) and IsShown(TsCopy) then
    CopyPanel.Activated;
  if (OrgPanel <> nil) and IsShown(TsOrg) then
    OrgPanel.Activated;
  if (OwnerPanel <> nil) and IsShown(TsOwners) then
    OwnerPanel.Activated;
  if (ReviewPanel <> nil) and IsShown(TsReview) then
    ReviewPanel.Activated;
  if (CanaryPanel <> nil) and IsShown(TsCanary) then
    CanaryPanel.Activated;
  if (SharePanel <> nil) and IsShown(TsShare) then
    SharePanel.Activated;
  if (SecPanel <> nil) and IsShown(TsSecMain) then
    SecPanel.Activated;
  if (VolPanel <> nil) and IsShown(TsVolMain) then
    VolPanel.Activated;   // lập lại xem trước (ổ có thể vừa thay đổi)
  if (DiskPanel <> nil) and IsShown(TsDisk) then
    DiskPanel.Activated;
  if (RecyclePanel <> nil) and IsShown(TsRecycle) then
    RecyclePanel.Activated;
  if (UsbFixPanel <> nil) and IsShown(TsUsbFix) then
    UsbFixPanel.Activated;
  if (PermFixPanel <> nil) and IsShown(TsPermFix) then
    PermFixPanel.Activated;
  if (QuickPanel <> nil) and IsShown(TsQuick) then
    QuickPanel.Activated;
  if (AccessPanel <> nil) and IsShown(TsAccess) then
    AccessPanel.Activated;
  if (TempPanel <> nil) and IsShown(TsTemp) then
    TempPanel.Activated;
  if (GrowthPanel <> nil) and IsShown(TsGrowth) then
    GrowthPanel.Activated;
  if (TsSet <> nil) and (Pages.ActivePage = TsSet) then
    SettingsActivated;
end;

procedure TMainForm.DupModelChanged(Sender: TObject);
begin
  if SvcRebuilding then
    Exit;   // đang huỷ giao diện cũ (đổi ngôn ngữ / cỡ chữ)
  // thẻ Trùng lặp vừa dời / xoá file → dựng lại cây & số liệu
  FillResults;
end;

procedure TMainForm.UpdateSummary;
var
  s: string;
begin
  if FRoot = nil then
    Exit;
  LblSum.Caption := Format(_('%s  ·  %s file  ·  %s thư mục'), [FmtSize(FRoot.TotalSize), FmtInt(FRoot.TotalFiles),
    FmtInt(FRoot.TotalDirs)]) + IfThen(CostEnabled, '  ·  ' + CostText(FRoot.TotalAlloc), '');
  s := _('Trên đĩa ') + FmtSize(FRoot.TotalAlloc) + _(' · quét ') + FmtDuration(FInfo.ScanMs) + _(' lúc ') +
    FmtDate(FInfo.ScanEnd);
  if FRoot.DeniedCount > 0 then
    s := s + ' · ' + FmtInt(FRoot.DeniedCount) + _(' thư mục không đọc được');
  if FInfo.Partial then
    s := s + _(' · ĐÃ DỪNG GIỮA CHỪNG');
  LblSum2.Caption := s;
end;

procedure TMainForm.UpdateDrive(const APath: string);
var
  rb, rbn: Int64;
  t, f, cl: Int64;
  p, fs, extra: string;
begin
  p := NormalizeScanPath(APath);
  if (p <> '') and not IsRemoteUri(p) and GetDiskSpace(p, t, f) and (t > 0) then
  begin
    extra := '';
    if GetVolumeFsInfo(p, cl, fs) and (cl > 0) then
    begin
      if cl mod 1024 = 0 then
        extra := IntToStr(cl div 1024) + ' KB'
      else
        extra := IntToStr(cl) + ' B';
      extra := ' · ' + Format(_('cụm %s'), [extra]);
      if fs <> '' then
        extra := extra + ' · ' + fs;
    end;
    // Thùng rác của người đang dùng trên ổ này (nhanh – SHQueryRecycleBin); chi tiết ở Ổ đĩa › Thùng rác
    rb := RecycleSizeOfVolume(p, rbn);
    if rb > 0 then
      extra := extra + ' · ' + Format(_('Thùng rác %s'), [FmtSize(rb)]);
    Usage.SetData((t - f) * 100.0 / t, Format(_('Ổ %s · đã dùng %s / %s · còn trống %s'),
      [PathRoot(p), FmtSize(t - f), FmtSize(t), FmtSize(f)]) + extra, 85);
  end
  else
    Usage.ClearData('');
end;

{ ---------------- cây ---------------- }

procedure TMainForm.TreeInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
  var InitialStates: TVirtualNodeInitStates);
var
  d, pd: PNodeData;
  i: Integer;
begin
  d := Sender.GetNodeData(Node);
  if ParentNode = nil then
  begin
    d^.Kind := nkDir;
    d^.Dir := FRoot;
    d^.Idx := -1;
    Include(InitialStates, ivsExpanded);
  end
  else
  begin
    pd := Sender.GetNodeData(ParentNode);
    i := Node^.Index;
    if i < pd^.Dir.DirCount then
    begin
      d^.Kind := nkDir;
      d^.Dir := pd^.Dir.Dirs[i];
      d^.Idx := -1;
    end
    else
    begin
      d^.Kind := nkFile;
      d^.Dir := pd^.Dir;
      d^.Idx := pd^.Dir.LiveFileIndex(i - pd^.Dir.DirCount);
    end;
  end;
  if (d^.Kind = nkDir) and ((d^.Dir.DirCount > 0) or (ChkFiles.Checked and (d^.Dir.LiveFileCount > 0))) then
    Include(InitialStates, ivsHasChildren);
  if (ParentNode <> nil) and not NodePasses(d) then
    Sender.IsFiltered[Node] := True;
end;

procedure TMainForm.TreeInitChildren(Sender: TBaseVirtualTree; Node: PVirtualNode; var ChildCount: Cardinal);
var
  d: PNodeData;
begin
  d := Sender.GetNodeData(Node);
  ChildCount := d^.Dir.DirCount;
  if ChkFiles.Checked then
    Inc(ChildCount, d^.Dir.LiveFileCount);
end;

var
  GPctMode: Integer = 0; // % thư mục cha tính theo: 0 dung lượng · 1 trên đĩa · 2 số file

function DirMeasure(D: TDirNode): Int64;
begin
  case GPctMode of
    1: Result := D.TotalAlloc;
    2: Result := D.TotalFiles;
  else
    Result := D.TotalSize;
  end;
end;

function NodePct(d: PNodeData): Double;
var
  parentTotal, v: Int64;
begin
  if d^.Kind = nkFile then
  begin
    parentTotal := DirMeasure(d^.Dir);
    case GPctMode of
      1: v := d^.Dir.Files[d^.Idx].Alloc;
      2: v := 1;
    else
      v := d^.Dir.Files[d^.Idx].Size;
    end;
    if parentTotal > 0 then
      Result := v * 100.0 / parentTotal
    else
      Result := 0;
  end
  else if d^.Dir.Parent = nil then
    Result := 100
  else if DirMeasure(d^.Dir.Parent) > 0 then
    Result := DirMeasure(d^.Dir) * 100.0 / DirMeasure(d^.Dir.Parent)
  else
    Result := 0;
end;

function NodeSize(d: PNodeData): Int64;
begin
  if d^.Kind = nkFile then
    Result := d^.Dir.Files[d^.Idx].Size
  else
    Result := d^.Dir.TotalSize;
end;

procedure TMainForm.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  d: PNodeData;
begin
  d := Sender.GetNodeData(Node);
  CellText := '';
  if (d = nil) or (d^.Dir = nil) then
    Exit;
  if d^.Kind = nkFile then
  begin
    if (d^.Idx < 0) or (d^.Idx >= d^.Dir.FileCount) then
      Exit;
    with d^.Dir.Files[d^.Idx] do
      case Column of
        0:
          if FSizeFirst then
            CellText := '[' + FmtSizeUi(Size) + ']  ' + Name
          else
            CellText := Name;
        1: CellText := FmtSizeUi(Size);
        2: CellText := FmtSizeUi(Alloc);
        3: CellText := FmtPct(NodePct(d));
        6: CellText := FmtDate(MTime);
      end;
  end
  else
    with d^.Dir do
      case Column of
        0:
          begin
            if Parent = nil then
              CellText := FullPath
            else if IsRecycleDirName(Name) then
              CellText := RecycleDisplayName(Name)   // $Recycle.Bin · #recycle · .Trash-1000 → "Thùng rác (…)"
            else
              CellText := Name;
            if dfDenied in Flags then
              CellText := CellText + _('  (không có quyền)')
            else if dfReparse in Flags then
              CellText := CellText + _('  (liên kết – bỏ qua)')
            else if dfError in Flags then
              CellText := CellText + '  (' + ErrorText(ErrorCode) + ')';
            if FSizeFirst and (Parent <> nil) then
              CellText := '[' + FmtSizeUi(TotalSize) + ']  ' + CellText;
          end;
        1: CellText := FmtSizeUi(TotalSize);
        2: CellText := FmtSizeUi(TotalAlloc);
        3: CellText := FmtPct(NodePct(d));
        4: CellText := FmtInt(TotalFiles);
        5: CellText := FmtInt(TotalDirs);
        6: CellText := FmtDate(NewestMTime);
      end;
end;

procedure TMainForm.TreeGetImage(Sender: TBaseVirtualTree; Node: PVirtualNode; Kind: TVTImageKind;
  Column: TColumnIndex; var Ghosted: Boolean; var ImageIndex: Integer);
var
  d: PNodeData;
begin
  if (Column <> 0) or not (Kind in [ikNormal, ikSelected]) then
    Exit;
  d := Sender.GetNodeData(Node);
  if (d = nil) or (d^.Dir = nil) then
    Exit;
  if d^.Kind = nkFile then
    ImageIndex := imFile
  else if d^.Dir.Parent = nil then
    ImageIndex := imDrive
  else if (dfDenied in d^.Dir.Flags) or (dfError in d^.Dir.Flags) then
    ImageIndex := imDenied
  else if dfReparse in d^.Dir.Flags then
    ImageIndex := imLink
  else
    ImageIndex := imFolder;
end;

function CmpI64(A, B: Int64): Integer; inline;
begin
  if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

function CmpDbl(A, B: Double): Integer; inline;
begin
  if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

procedure TMainForm.TreeCompare(Sender: TBaseVirtualTree; Node1, Node2: PVirtualNode; Column: TColumnIndex;
  var Result: Integer);
var
  a, b: PNodeData;

  function Sz(d: PNodeData): Int64;
  begin
    if d^.Kind = nkFile then Result := d^.Dir.Files[d^.Idx].Size else Result := d^.Dir.TotalSize;
  end;

  function Al(d: PNodeData): Int64;
  begin
    if d^.Kind = nkFile then Result := d^.Dir.Files[d^.Idx].Alloc else Result := d^.Dir.TotalAlloc;
  end;

  function Nm(d: PNodeData): string;
  begin
    if d^.Kind = nkFile then Result := d^.Dir.Files[d^.Idx].Name else Result := d^.Dir.Name;
  end;

  function Dt(d: PNodeData): TDateTime;
  begin
    if d^.Kind = nkFile then Result := d^.Dir.Files[d^.Idx].MTime else Result := d^.Dir.NewestMTime;
  end;

  function Fc(d: PNodeData): Int64;
  begin
    if d^.Kind = nkFile then Result := 0 else Result := d^.Dir.TotalFiles;
  end;

  function Dc(d: PNodeData): Int64;
  begin
    if d^.Kind = nkFile then Result := 0 else Result := d^.Dir.TotalDirs;
  end;

begin
  a := Sender.GetNodeData(Node1);
  b := Sender.GetNodeData(Node2);
  case Column of
    0:
      begin
        Result := Ord(a^.Kind) - Ord(b^.Kind); // thư mục trước file
        if Result = 0 then
          Result := UTF8CompareText(Nm(a), Nm(b));
      end;
    2: Result := CmpI64(Al(a), Al(b));
    3, 1: Result := CmpI64(Sz(a), Sz(b));
    4: Result := CmpI64(Fc(a), Fc(b));
    5: Result := CmpI64(Dc(a), Dc(b));
    6: Result := CmpDbl(Dt(a), Dt(b));
  else
    Result := 0;
  end;
end;

procedure DrawBar(Cv: TCanvas; const CellRect: TRect; Pct: Double; Col: TColor; TextRoom: Integer);
var
  r: TRect;
  w: Integer;
begin
  r := CellRect;
  InflateRect(r, -S(6), 0);
  r.Right := r.Right - TextRoom;
  if r.Right - r.Left < S(16) then
    Exit;
  r.Top := (CellRect.Top + CellRect.Bottom) div 2 - S(4);
  r.Bottom := r.Top + S(8);
  Cv.Pen.Color := HexToColor('#E2E8F0');
  Cv.Brush.Color := HexToColor('#E2E8F0');
  Cv.RoundRect(r.Left, r.Top, r.Right, r.Bottom, S(6), S(6));
  w := Round((r.Right - r.Left) * EnsureRange(Pct, 0, 100) / 100);
  if w > 0 then
  begin
    Cv.Pen.Color := Col;
    Cv.Brush.Color := Col;
    Cv.RoundRect(r.Left, r.Top, r.Left + Max(w, S(3)), r.Bottom, S(6), S(6));
  end;
end;

procedure TMainForm.TreeBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
var
  d: PNodeData;
  col: TColor;
  r: TRect;
  w: Integer;
begin
  if CellPaintMode <> cpmPaint then
    Exit;
  d := Sender.GetNodeData(Node);
  if (d = nil) or (d^.Dir = nil) then
    Exit;
  // thanh dung lượng làm nền cột Tên (giống TreeSize) – dài theo % thư mục cha
  if (Column = 0) and FNameBar and not (Sender.Selected[Node]) then
  begin
    r := ContentRect;
    w := Round((r.Right - r.Left) * EnsureRange(NodePct(d), 0, 100) / 100);
    if w > 0 then
    begin
      if d^.Kind = nkFile then
        TargetCanvas.Brush.Color := HexToColor('#F1F5F9')
      else
        TargetCanvas.Brush.Color := HexToColor('#DBEAFE');
      TargetCanvas.FillRect(Rect(r.Left, r.Top + 1, r.Left + w, r.Bottom - 1));
    end;
  end;
  if Column <> 3 then
    Exit;
  if d^.Kind = nkFile then
    col := HexToColor('#94A3B8')
  else
    case Sender.GetNodeLevel(Node) mod 4 of
      0: col := HexToColor('#2563EB');
      1: col := HexToColor('#F59E0B');
      2: col := HexToColor('#10B981');
    else
      col := HexToColor('#8B5CF6');
    end;
  DrawBar(TargetCanvas, CellRect, NodePct(d), col, S(58));
end;

function FindFold(const S: string): string;
var
  i: Integer;
  ascii: Boolean;
begin
  ascii := True;
  for i := 1 to Length(S) do
    if Ord(S[i]) >= 128 then
    begin
      ascii := False;
      Break;
    end;
  if ascii then
    Result := LowerCase(S)
  else
    Result := UTF8LowerCase(MkStripAccents(S));
end;

procedure TMainForm.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  d: PNodeData;
  uc: TColor;
  at: LongWord;
begin
  d := Sender.GetNodeData(Node);
  if (d = nil) or (d^.Dir = nil) then
    Exit;
  if (d^.Kind = nkDir) and (d^.Dir.Parent = nil) then
    TargetCanvas.Font.Style := [fsBold]
  else
    TargetCanvas.Font.Style := [];
  // mục lớn (≥ 10% thư mục cha) in đậm
  if FBoldBig and not ((d^.Kind = nkDir) and (d^.Dir.Parent = nil)) and (NodePct(d) >= 10) then
    TargetCanvas.Font.Style := [fsBold];
  if Sender.Selected[Node] and Sender.Focused then
    Exit;
  if d^.Kind = nkFile then
    TargetCanvas.Font.Color := HexToColor('#475569')
  else if (dfDenied in d^.Dir.Flags) or (dfError in d^.Dir.Flags) then
    TargetCanvas.Font.Color := ClrDanger
  else
    TargetCanvas.Font.Color := ClrInk;
  {$IFDEF WINDOWS}
  // NTFS: nén = xanh dương, mã hoá (EFS) = xanh lá (như Explorer)
  if FAttrColor and (Column = 0) then
  begin
    if d^.Kind = nkFile then
      at := d^.Dir.Files[d^.Idx].Attr
    else
      at := d^.Dir.Attr;
    if at and $4000 <> 0 then
      TargetCanvas.Font.Color := HexToColor('#15803D')
    else if at and $800 <> 0 then
      TargetCanvas.Font.Color := HexToColor('#2563EB');
  end;
  {$ENDIF}
  if (Column in [1, 2]) and SizeUnitColor(TLazVirtualStringTree(Sender).Text[Node, Column], uc) then
    TargetCanvas.Font.Color := uc;
  if (Column = 0) and (FFindQ <> '') and (Sender = Tree) then
    if ((d^.Kind = nkDir) and (Pos(FFindQ, FindFold(d^.Dir.Name)) > 0)) or
      ((d^.Kind = nkFile) and (Pos(FFindQ, FindFold(d^.Dir.Files[d^.Idx].Name)) > 0)) then
    begin
      TargetCanvas.Font.Style := TargetCanvas.Font.Style + [fsBold, fsUnderline];
      TargetCanvas.Font.Color := HexToColor('#B45309');
    end;
end;

{ các danh sách khác: tô màu chữ dung lượng theo đơn vị (TB đỏ đậm → B nhạt) }
procedure TMainForm.ListPaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  uc: TColor;
begin
  if Sender.Selected[Node] and Sender.Focused then
    Exit;
  if (Sender = LvUnits) and (Column = 8) then
    Exit; // cột chênh lệch có màu riêng
  if (Column > 0) and SizeUnitColor(TLazVirtualStringTree(Sender).Text[Node, Column], uc) then
    TargetCanvas.Font.Color := uc;
end;

procedure TMainForm.TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
var
  d: PNodeData;
begin
  d := Sender.GetNodeData(Node);
  HintText := '';
  if (d = nil) or (d^.Dir = nil) then
    Exit;
  if Sender = Tree then
  begin
    if d^.Kind = nkFile then
      HintText := d^.Dir.FilePath(d^.Idx)
    else
      HintText := d^.Dir.FullPath;
  end
  else if RefsOf(Sender) <> nil then
  begin
    if d^.Idx < Length(RefsOf(Sender)^) then
      with RefsOf(Sender)^[d^.Idx] do
        HintText := Dir.FilePath(Idx);
  end
  else if (Sender = LvUnits) and (d^.Idx < Length(FUnits)) then
    HintText := FUnits[d^.Idx].Path;
end;

procedure TMainForm.AnyHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
var
  t: TLazVirtualStringTree;
begin
  if (HitInfo.Button <> mbLeft) or (HitInfo.Column < 0) then
    Exit;
  t := TLazVirtualStringTree(Sender.Treeview);
  if t.Header.SortColumn = HitInfo.Column then
  begin
    if t.Header.SortDirection = sdAscending then
      t.Header.SortDirection := sdDescending
    else
      t.Header.SortDirection := sdAscending;
  end
  else
  begin
    t.Header.SortColumn := HitInfo.Column;
    // cột chữ: A→Z; cột số: lớn → nhỏ
    if ((t = Tree) and (HitInfo.Column = 0)) or (((t = LvFiles) or (t = LvFind)) and (HitInfo.Column in [0, 4, 5])) or
      ((t = LvTypes) and (HitInfo.Column in [0, 1])) or (t = LvDenied) or ((t = LvAges) and (HitInfo.Column = 0)) then
      t.Header.SortDirection := sdAscending
    else
      t.Header.SortDirection := sdDescending;
  end;
  if not (toAutoSort in t.TreeOptions.AutoOptions) then
    t.SortTree(t.Header.SortColumn, t.Header.SortDirection);
end;

{ ---------------- điều hướng cây ---------------- }

procedure TMainForm.BuildTreeBar;

  function NewBtn(const AIcon, ACap, AHint: string; AClick: TNotifyEvent; IconOnlyB: Boolean): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := TreeBar;
    Result.Kind := bkLight;
    Result.Icon := AIcon;
    Result.Caption := ACap;
    Result.IconOnly := IconOnlyB;
    Result.Hint := AHint;
    Result.ShowHint := True;
    Result.OnClick := AClick;
  end;

var
  i: Integer;
  mi: TMenuItem;
begin
  if FHist = nil then   // lịch sử lùi / tiến giữ khi dựng lại giao diện
  begin
    FHist := TStringList.Create;
    FHistPos := -1;
  end;
  BtnBack := NewBtn('arrow-left', '', _('Lùi (Alt+←)'), @BtnBackClick, True);
  BtnFwd := NewBtn('arrow-right', '', _('Tiến (Alt+→)'), @BtnFwdClick, True);
  BtnParent := NewBtn('arrow-up-from-line', '', _('Lên thư mục cha (Alt+↑ / Backspace)'), @BtnParentClick, True);
  BtnExpand := NewBtn('chevrons-up-down', _('Mở rộng'), _('Mở rộng cây đến cấp…'), @BtnExpandClick, False);
  BtnView := NewBtn('sliders-horizontal', _('Hiển thị'), _('Tuỳ chọn hiển thị cây'), @BtnViewClick, False);
  BtnFilter := NewBtn('funnel', _('Lọc'), _('Ẩn thư mục rỗng, lọc file theo mẫu (VD *.mp4;*.mkv)'), @BtnFilterClick, False);
  FilterMenu := TPopupMenu.Create(Self);
  if FFilterHits = nil then
    FFilterHits := TFPList.Create;

  Crumbs := TTfaCrumbs.Create(Self);
  Crumbs.Parent := TreeBar;
  Crumbs.Font.Name := UIFontBody;
  Crumbs.Font.Size := FS(9);
  Crumbs.Hint := _('Bấm một đoạn đường dẫn để chuyển tới thư mục đó');
  Crumbs.OnSegClick := @CrumbClick;

  EdFind := TEdit.Create(Self);
  EdFind.Parent := TreeBar;
  EdFind.TextHint := _('Tìm trong cây…  Ctrl+F');
  EdFind.Hint := _('Tìm theo tên thư mục / file (không phân biệt hoa thường, có dấu hay không dấu).') + LineEnding +
    _('Enter / F3: kết quả kế tiếp · Shift+Enter / Shift+F3: kết quả trước · Esc: xoá');
  EdFind.ShowHint := True;
  EdFind.OnChange := @EdFindChange;
  EdFind.OnKeyDown := @EdFindKeyDown;

  LblFind := TLabel.Create(Self);
  LblFind.Parent := TreeBar;
  LblFind.ShowAccelChar := False;
  LblFind.AutoSize := False;
  LblFind.Font.Color := ClrMuted;
  LblFind.Caption := '';

  FindTimer := TTimer.Create(Self);
  FindTimer.Enabled := False;
  FindTimer.Interval := 350;
  FindTimer.OnTimer := @FindTimerTick;

  ExpandMenu := TPopupMenu.Create(Self);
  ExpandMenu.Images := MakeImageList(Self, S(16));
  for i := 1 to 6 do
  begin
    mi := TMenuItem.Create(ExpandMenu);
    mi.Caption := Format(_('Đến cấp %d'), [i]);
    mi.Tag := i;
    mi.OnClick := @ExpandItemClick;
    ExpandMenu.Items.Add(mi);
  end;
  mi := TMenuItem.Create(ExpandMenu);
  mi.Caption := _('Mở rộng hết');
  mi.Tag := 99;
  mi.ImageIndex := AddIconToList(ExpandMenu.Images, 'list-tree', 'D');
  mi.OnClick := @ExpandItemClick;
  ExpandMenu.Items.Add(mi);
  ExpandMenu.Items.AddSeparator;
  mi := TMenuItem.Create(ExpandMenu);
  mi.Caption := _('Thu gọn hết');
  mi.Tag := 0;
  mi.ImageIndex := AddIconToList(ExpandMenu.Images, 'chevrons-down-up', 'D');
  mi.OnClick := @ExpandItemClick;
  ExpandMenu.Items.Add(mi);

  ViewMenu := TPopupMenu.Create(Self);
  NavUpdateButtons;
end;

procedure TMainForm.NavUpdateButtons;
begin
  BtnBack.Enabled := FHistPos > 0;
  BtnFwd.Enabled := (FHistPos >= 0) and (FHistPos < FHist.Count - 1);
  BtnParent.Enabled := Length(FCrumbDirs) > 1;
end;

procedure TMainForm.NavRecord(D: TDirNode);
var
  p: string;
begin
  if FNavLock or (D = nil) then
    Exit;
  p := D.FullPath;
  if (FHistPos >= 0) and (FHistPos < FHist.Count) and (FHist[FHistPos] = p) then
    Exit;
  while FHist.Count > FHistPos + 1 do
    FHist.Delete(FHist.Count - 1);
  FHist.Add(p);
  if FHist.Count > 200 then
    FHist.Delete(0);
  FHistPos := FHist.Count - 1;
  NavUpdateButtons;
end;

procedure TMainForm.NavGo(Delta: Integer);
var
  np, idx: Integer;
  d: TDirNode;
begin
  np := FHistPos + Delta;
  while (np >= 0) and (np < FHist.Count) do
  begin
    if FindByPath(FHist[np], d, idx) and (idx < 0) then
    begin
      FHistPos := np;
      FNavLock := True;
      try
        RevealDir(d, True);
      finally
        FNavLock := False;
      end;
      Break;
    end;
    // thư mục đã xoá → bỏ khỏi lịch sử
    FHist.Delete(np);
    if np <= FHistPos then
      Dec(FHistPos);
    if Delta > 0 then
      np := FHistPos + Delta
    else
      np := FHistPos + Delta;
    if (Delta > 0) and (np > FHist.Count - 1) then
      Break;
  end;
  NavUpdateButtons;
end;

procedure TMainForm.BtnBackClick(Sender: TObject);
begin
  NavGo(-1);
end;

procedure TMainForm.BtnFwdClick(Sender: TObject);
begin
  NavGo(1);
end;

procedure TMainForm.BtnParentClick(Sender: TObject);
begin
  if Length(FCrumbDirs) > 1 then
    RevealDir(FCrumbDirs[High(FCrumbDirs) - 1], True);
end;

procedure TMainForm.UpdateCrumbs(D: TDirNode);
var
  n, i: Integer;
  x: TDirNode;
  items: TStringArray;
begin
  n := 0;
  x := D;
  while x <> nil do
  begin
    Inc(n);
    x := x.Parent;
  end;
  SetLength(FCrumbDirs, n);
  SetLength(items, n);
  x := D;
  for i := n - 1 downto 0 do
  begin
    FCrumbDirs[i] := x;
    if x.Parent = nil then
      items[i] := x.FullPath
    else
      items[i] := x.Name;
    x := x.Parent;
  end;
  Crumbs.SetItems(items);
  NavUpdateButtons;
end;

procedure TMainForm.CrumbClick(Index: Integer);
begin
  if (Index >= 0) and (Index <= High(FCrumbDirs)) then
    RevealDir(FCrumbDirs[Index], True);
end;

procedure TMainForm.BtnExpandClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnExpand.ClientToScreen(Point(0, BtnExpand.Height));
  ExpandMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ExpandItemClick(Sender: TObject);
begin
  ExpandToLevel(TMenuItem(Sender).Tag);
end;

procedure TMainForm.ExpandToLevel(Level: Integer; Start: PVirtualNode);

  procedure Walk(N: PVirtualNode; Lvl: Integer);
  var
    c: PVirtualNode;
    pd: PNodeData;
  begin
    pd := Tree.GetNodeData(N);
    if (pd = nil) or (pd^.Kind <> nkDir) then
      Exit;
    if Lvl < Level then
    begin
      Tree.Expanded[N] := True;
      c := Tree.GetFirstChild(N);
      while c <> nil do
      begin
        Walk(c, Lvl + 1);
        c := Tree.GetNextSibling(c);
      end;
    end
    else if Tree.Expanded[N] then
      Tree.Expanded[N] := False;
  end;

var
  root: PVirtualNode;
begin
  root := Start;
  if root = nil then
    root := Tree.GetFirst;
  if root = nil then
    Exit;
  Screen.Cursor := crHourGlass;
  Tree.BeginUpdate;
  try
    if (Level = 0) and (Start = nil) then
    begin
      Tree.FullCollapse(nil);
      Tree.Expanded[root] := True;
    end
    else if Level = 0 then
      Tree.FullCollapse(root)
    else
      Walk(root, 0);
  finally
    Tree.EndUpdate;
    Screen.Cursor := crDefault;
  end;
  if Tree.FocusedNode <> nil then
    Tree.ScrollIntoView(Tree.FocusedNode, False);
end;

procedure TMainForm.BtnViewClick(Sender: TObject);

  function Item(AParent: TMenuItem; const Cap: string; ATag: Integer; AChecked: Boolean;
    ARadio: Boolean = False): TMenuItem;
  begin
    Result := TMenuItem.Create(ViewMenu);
    Result.Caption := Cap;
    Result.Tag := ATag;
    Result.Checked := AChecked;
    Result.RadioItem := ARadio;
    if ARadio then
      Result.GroupIndex := 1 + ATag div 100;
    if Cap <> '-' then
      Result.OnClick := @ViewItemClick;
    if AParent = nil then
      ViewMenu.Items.Add(Result)
    else
      AParent.Add(Result);
  end;

var
  p: TPoint;
  sub: TMenuItem;
  i: Integer;
begin
  ViewMenu.Items.Clear;
  Item(nil, _('Hiện file trong cây'), 1, ChkFiles.Checked);
  {$IFDEF WINDOWS}
  Item(nil, _('Menu chuột phải của Windows (Mở bằng, Gửi tới, 7-Zip…)'), 2, ChkShell.Checked);
  {$ENDIF}
  Item(nil, _('Bản đồ dung lượng'), 3, TmPanel.Visible);
  Item(nil, _('Bản đồ dung lượng ở các thẻ Nhóm dữ liệu, Theo loại file, Theo tuổi file, File lớn nhất'), 6,
    (FmPanel[0] <> nil) and FmPanel[0].Visible);
  Item(nil, '-', 0, False);
  Item(nil, _('Tô màu dung lượng theo đơn vị (TB đỏ đậm → KB xám)'), 10, UiSizeColors);
  Item(nil, _('In đậm mục lớn (≥ 10% thư mục cha)'), 11, FBoldBig);
  Item(nil, _('Thanh dung lượng làm nền cột Tên'), 12, FNameBar);
  Item(nil, _('Ghi dung lượng trước tên'), 13, FSizeFirst);
  {$IFDEF WINDOWS}
  Item(nil, _('Tô màu mục nén (xanh dương) / mã hoá (xanh lá)'), 14, FAttrColor);
  {$ENDIF}
  sub := Item(nil, _('% thư mục cha tính theo'), 0, False);
  Item(sub, _('Dung lượng'), 100, GPctMode = 0, True);
  Item(sub, _('Dung lượng trên đĩa'), 101, GPctMode = 1, True);
  Item(sub, _('Số file'), 102, GPctMode = 2, True);
  sub := Item(nil, _('Đơn vị dung lượng'), 0, False);
  Item(sub, _('Tự động'), 200, UiSizeUnit = 0, True);
  Item(sub, 'KB', 201, UiSizeUnit = 1, True);
  Item(sub, 'MB', 202, UiSizeUnit = 2, True);
  Item(sub, 'GB', 203, UiSizeUnit = 3, True);
  Item(sub, 'TB', 204, UiSizeUnit = 4, True);
  sub := Item(nil, _('Số chữ số thập phân'), 0, False);
  Item(sub, _('Tự động'), 300, UiSizeDec < 0, True);
  for i := 0 to 3 do
    Item(sub, IntToStr(i), 301 + i, UiSizeDec = i, True);
  sub := Item(nil, _('Menu chuột phải của tFolderAudit'), 0, False);
  Item(sub, _('Mở rộng (lệnh chính ở ngoài, lệnh khác trong menu con)'), 400, not FCompactMenu, True);
  Item(sub, _('Gọn (1 mục tFolderAudit ▸ chứa mọi lệnh)'), 401, FCompactMenu, True);
  Item(nil, '-', 0, False);
  Item(nil, _('Thư mục luôn bỏ qua khi quét…'), 4, False);
  {$IFDEF WINDOWS}
  Item(nil, Format(_('Thêm menu "%s ▸" vào menu chuột phải của Explorer'), [XMenuTitle]), 5, XMenuInstalled);
  {$ENDIF}
  Item(nil, '-', 0, False);
  Item(nil, _('Tất cả cài đặt…') + #9'Ctrl+,', 7, False);
  p := BtnView.ClientToScreen(Point(0, BtnView.Height));
  ViewMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ViewItemClick(Sender: TObject);
begin
  DoViewTag(TMenuItem(Sender).Tag);
end;

procedure TMainForm.DoViewTag(T: Integer);
begin
  case T of
    7: ShowSettings;
    1: ChkFiles.Checked := not ChkFiles.Checked;
    2: ChkShell.Checked := not ChkShell.Checked;
    3: BtnMapClick(nil);
    4: EditExcludes;
    6: ShowSideMaps(not FmPanel[0].Visible);
    5:
      if XMenuInstalled then
      begin
        XMenuRemove;
        LblStatus.Caption := Format(_('Đã gỡ menu "%s" khỏi Explorer.'), [XMenuTitle]);
      end
      else if MessageDlg(AppName, Format(_('Thêm menu "%s ▸" vào menu chuột phải của thư mục, ổ đĩa và file trong Explorer?'), [XMenuTitle]) +
        LineEnding + LineEnding +
        _('• Chỉ ghi cho tài khoản Windows hiện tại (HKCU), không cần quyền quản trị, gỡ được bất cứ lúc nào ở đây.') + LineEnding +
        _('• Windows 11: nằm trong "Hiện thêm tuỳ chọn" (Shift+F10).') + LineEnding +
        _('• Bản portable: nếu dời thư mục chứa tFolderAudit, mở app một lần để tự cập nhật đường dẫn.'),
        mtConfirmation, [mbOK, mbCancel], 0) = mrOK then
      begin
        if XMenuInstall(FSettings.VStr('xmenu.off', '')) then
          LblStatus.Caption := Format(_('Đã thêm menu "%s ▸" vào menu chuột phải của Explorer.'), [XMenuTitle])
        else
          MessageDlg(AppName, _('Không ghi được vào registry (HKCU).'), mtError, [mbOK], 0);
      end;
    10: UiSizeColors := not UiSizeColors;
    11: FBoldBig := not FBoldBig;
    12: FNameBar := not FNameBar;
    13: FSizeFirst := not FSizeFirst;
    14: FAttrColor := not FAttrColor;
    100..102: GPctMode := t - 100;
    200..204: UiSizeUnit := t - 200;
    300: UiSizeDec := -1;
    301..304: UiSizeDec := t - 301;
    400..401: FCompactMenu := t = 401;
    500..599: XMenuToggle(t - 500);
    410..411: FSettings.SetVBool('xmenu.newwin', t = 411);
  end;
  if t >= 10 then
  begin
    FSettings.SetVBool('v.unitcolor', UiSizeColors);
    FSettings.SetVBool('v.boldbig', FBoldBig);
    FSettings.SetVBool('v.namebar', FNameBar);
    FSettings.SetVBool('v.sizefirst', FSizeFirst);
    FSettings.SetVBool('v.attrcolor', FAttrColor);
    FSettings.SetVInt('v.pct', GPctMode);
    FSettings.SetVInt('v.unit', UiSizeUnit);
    FSettings.SetVInt('v.dec', UiSizeDec);
    FSettings.SetVBool('v.ctxcompact', FCompactMenu);
    FSettings.Save;
    ApplyViewOptions;
  end;
end;

function TMainForm.ViewState(T: Integer): Boolean;
begin
  case T of
    1: Result := ChkFiles.Checked;
    2: Result := ChkShell.Checked;
    3: Result := TmPanel.Visible;
    5: Result := XMenuInstalled;
    500..599: Result := XMenuItemOn(t - 500);
    6: Result := (FmPanel[0] <> nil) and FmPanel[0].Visible;
    10: Result := UiSizeColors;
    11: Result := FBoldBig;
    12: Result := FNameBar;
    13: Result := FSizeFirst;
    14: Result := FAttrColor;
    50: Result := FSettings.VBool('upd.auto', True);
  else
    Result := False;
  end;
end;

procedure TMainForm.SyncSettings;
var
  i: Integer;
begin
  FSetSync := True;
  try
    for i := 0 to High(FSetChk) do
      FSetChk[i].Checked := ViewState(FSetChk[i].Tag);
    for i := 0 to High(FSetCmb) do
      case FSetCmb[i].Tag of
        100: FSetCmb[i].ItemIndex := GPctMode;
        200: FSetCmb[i].ItemIndex := UiSizeUnit;
        300: FSetCmb[i].ItemIndex := UiSizeDec + 1;
        400: FSetCmb[i].ItemIndex := Ord(FCompactMenu);
        410: FSetCmb[i].ItemIndex := Ord(FSettings.VBool('xmenu.newwin', False));
      end;
  finally
    FSetSync := False;
  end;
end;

procedure TMainForm.SetChkClick(Sender: TObject);
var
  t: Integer;
begin
  if FSetSync then
    Exit;
  t := TCheckBox(Sender).Tag;
  if t = 50 then
  begin
    FSettings.SetVBool('upd.auto', TCheckBox(Sender).Checked);
    FSettings.Save;
  end
  else if ViewState(t) <> TCheckBox(Sender).Checked then
    DoViewTag(t);
  SyncSettings;
end;

procedure TMainForm.SetCmbChange(Sender: TObject);
var
  c: TComboBox;
begin
  if FSetSync then
    Exit;
  c := TComboBox(Sender);
  if c.ItemIndex < 0 then
    Exit;
  if c.Tag = 300 then
  begin
    if c.ItemIndex = 0 then
      DoViewTag(300)
    else
      DoViewTag(300 + c.ItemIndex);
  end
  else
    DoViewTag(c.Tag + c.ItemIndex);
  SyncSettings;
end;

procedure TMainForm.SetExclChange(Sender: TObject);
begin
  if FSetSync then
    Exit;
  FSettings.Excludes := Trim(TEdit(Sender).Text);
  FSettings.Save;
end;

procedure TMainForm.SetUpdNowClick(Sender: TObject);
begin
  CheckForUpdatesNow(TControl(Sender).Owner, FSettings);
end;

procedure TMainForm.SetCloseClick(Sender: TObject);
begin
  GetParentForm(TControl(Sender)).ModalResult := mrOk;
end;

procedure TMainForm.BtnSettingsClick(Sender: TObject);
begin
  ShowSettings;
end;

{ bảng cài đặt chung: mọi tuỳ chọn ở một chỗ, đổi là áp dụng ngay (cũng có ở menu Hiển thị) }
procedure TMainForm.ShowSettings;
begin
  if NavSet = nil then
    Exit;
  if NavSet.ActivePage <> nil then
    ShowPage(NavSet.ActivePage)
  else
    ShowPage(PgSetView);
end;

{ trợ lý AI chạy bản dòng lệnh cạnh exe (Windows: tFolderAudit-cli.exe · Linux: tfolderaudit-cli); không có thì chính exe này }
{ KitOnMoved của tFolderAudit: sửa phần riêng của app sau khi thư mục cài đổi chỗ (menu Explorer tự sửa lúc mở – XMenuRefresh) }
procedure TfaAfterMove(const OldDir, NewDir: string);
var
  jobs: TJobArray;
  i, nj, nm, bad: Integer;
  msg, outp: string;
  st: TMcpClientState;
begin
  nj := 0;
  nm := 0;
  bad := 0;
  // lịch chạy (Task Scheduler): đổi lệnh sang exe ở chỗ mới, giữ tài khoản chạy
  jobs := LoadJobs;
  for i := 0 to High(jobs) do
    if jobs[i].TaskName <> '' then
    begin
      {$IFDEF WINDOWS}
      if RunCommand('schtasks', ['/Change', '/TN', jobs[i].TaskName, '/TR', JobCommandLine(jobs[i])], outp, [poNoConsole], swoHide) then
        Inc(nj)
      else
        Inc(bad);
      {$ENDIF}
    end;
  // trợ lý AI (MCP) đã thêm: ghi lại đường dẫn exe dòng lệnh mới
  for i := 0 to High(MCP_CLIENTS) do
  begin
    st := McpClientState(i);
    if st.Configured and McpClientInstall(i, TfaCliExePath, [], msg) then
      Inc(nm);
  end;
  // khởi động cùng Windows (theo dõi thư mục – Sắp xếp theo quy tắc)
  if OrgAutoStartEnabled then
    SetOrgAutoStart(True);
  KitBrowserRefresh('tfa', TfaCliExePath);   // extension trình duyệt: ghi lại đường dẫn bản dòng lệnh mới
  GAfterMoveMsg := Format(_('Đã sửa: menu chuột phải Explorer, %d lịch chạy, %d trợ lý AI, extension trình duyệt, lối tắt Desktop / Start menu.'), [nj, nm]);
  if bad > 0 then
    GAfterMoveMsg := GAfterMoveMsg + LineEnding + Format(_('%d lịch chạy chưa sửa được (tài khoản chạy cần mật khẩu) – mở Cài đặt › Lịch & tác vụ, Sửa rồi Lưu lại.'), [bad]);
end;

function TfaCliExePath: string;
begin
  {$IFDEF WINDOWS}
  Result := ExtractFilePath(ExpandFileName(ParamStr(0))) + 'tFolderAudit-cli.exe';
  {$ELSE}
  Result := ExtractFilePath(ExpandFileName(ParamStr(0))) + 'tfolderaudit-cli';
  {$ENDIF}
  if not FileExists(Result) then
    Result := ExpandFileName(ParamStr(0));
end;

{ thẻ Cài đặt: mỗi nhóm một trang tự cuộn (đổi là áp dụng ngay – cũng có ở menu Hiển thị) }
procedure TMainForm.BuildSettingsTab;
var
  box: TScrollBox;
  cy, cw, x0, i: Integer;
  ka: TKitAction;
  b: TTfaButton;
  ed: TEdit;
  lb: TLabel;
  ck: TCheckBox;
  xi: TXMenuItemArray;

  function Page(P: TPanel; const Title: string): TScrollBox;
  var
    l: TLabel;
  begin
    Result := TScrollBox.Create(Self);
    Result.Parent := P;
    Result.Align := alClient;
    Result.BorderStyle := bsNone;
    Result.Color := clWhite;
    Result.HorzScrollBar.Visible := False;
    Result.VertScrollBar.Tracking := True;
    cy := S(12);
    l := TLabel.Create(Self);
    l.Parent := Result;
    l.ShowAccelChar := False;
    l.Caption := Title;
    l.Font.Style := [fsBold];
    l.Font.Size := FS(11);
    l.SetBounds(x0, cy, cw, S(26));
    Inc(cy, S(34));
  end;

  procedure Sec(const Cap: string);
  var
    l: TLabel;
  begin
    if cy > S(50) then
      Inc(cy, S(10));
    l := TLabel.Create(Self);
    l.Parent := box;
    l.ShowAccelChar := False;
    l.Caption := Cap;
    l.Font.Style := [fsBold];
    l.Font.Color := ClrPrimary;
    l.SetBounds(x0, cy, cw, S(22));
    Inc(cy, S(26));
  end;

  function Note(const Cap: string; H: Integer = 22): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := box;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Font.Color := ClrMuted;
    Result.Caption := Cap;
    Result.SetBounds(x0 + S(4), cy, cw - S(4), S(H));
    Inc(cy, S(H + 4));
  end;

  procedure Chk(const Cap: string; T: Integer);
  var
    c: TCheckBox;
  begin
    c := TCheckBox.Create(Self);
    c.Parent := box;
    c.Caption := Cap;
    c.Tag := T;
    c.SetBounds(x0 + S(4), cy, cw - S(4), S(24));
    c.OnClick := @SetChkClick;
    SetLength(FSetChk, Length(FSetChk) + 1);
    FSetChk[High(FSetChk)] := c;
    Inc(cy, S(28));
  end;

  procedure Cmb(const Cap: string; T: Integer; const Items: array of string);
  var
    c: TComboBox;
    l: TLabel;
    i: Integer;
  begin
    l := TLabel.Create(Self);
    l.Parent := box;
    l.Caption := Cap;
    l.SetBounds(x0 + S(4), cy + S(4), S(220), S(22));
    c := TComboBox.Create(Self);
    c.Parent := box;
    c.Style := csDropDownList;
    for i := 0 to High(Items) do
      c.Items.Add(Items[i]);
    c.Tag := T;
    c.SetBounds(x0 + S(230), cy, S(300), S(28));
    c.OnChange := @SetCmbChange;
    SetLength(FSetCmb, Length(FSetCmb) + 1);
    FSetCmb[High(FSetCmb)] := c;
    Inc(cy, S(36));
  end;

  function Btn(const Cap, Ic: string; X: Integer; Ev: TNotifyEvent; K: TBtnKind = bkLight): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := box;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.FitWidth;
    Result.SetBounds(X, cy, Result.Width, S(34));
    Result.OnClick := Ev;
  end;

  procedure EndPage;
  begin
    with TLabel.Create(Self) do
    begin
      Parent := box;
      Caption := '';
      SetBounds(x0, cy + S(20), S(10), S(4));
    end;
  end;


  function McpCliPath: string;
  begin
    Result := TfaCliExePath;
  end;

  function McpCliPathJson: string;
  begin
    Result := '"' + McpCliPath + '"';
  end;

  procedure McpAdd(I: Integer; const Cap, Txt: string; H: Integer);
  var
    bt: TTfaButton;
  begin
    Note(Cap, IfThen(Length(Cap) > 80, 40, 22));
    FMcpMemo[I] := TMemo.Create(Self);
    FMcpMemo[I].Parent := box;
    FMcpMemo[I].ReadOnly := True;
    FMcpMemo[I].ScrollBars := ssAutoBoth;
    FMcpMemo[I].WordWrap := False;
    FMcpMemo[I].Font.Name := 'Consolas';
    FMcpMemo[I].Text := Txt;
    FMcpMemo[I].SetBounds(x0 + S(4), cy, cw - S(110), S(H));
    bt := TTfaButton.Create(Self);
    bt.Parent := box;
    bt.Kind := bkLight;
    bt.Caption := _('Sao chép');
    bt.Icon := 'copy';
    bt.Tag := I;
    bt.OnClick := @SetMcpCopyClick;
    bt.FitWidth;
    bt.SetBounds(x0 + cw - S(98), cy, S(98), S(30));
    Inc(cy, S(H + 10));
  end;
begin
  FSetChk := nil;
  FSetCmb := nil;
  x0 := S(24);
  cw := S(640);

  // ---- Hiển thị ----
  box := Page(PgSetView, _('Hiển thị'));
  Sec(_('Cây thư mục & danh sách'));
  Chk(_('Hiện file trong cây'), 1);
  Chk(_('Tô màu dung lượng theo đơn vị (TB đỏ đậm → KB xám)'), 10);
  Chk(_('In đậm mục lớn (≥ 10% thư mục cha)'), 11);
  Chk(_('Thanh dung lượng làm nền cột Tên'), 12);
  Chk(_('Ghi dung lượng trước tên'), 13);
  {$IFDEF WINDOWS}
  Chk(_('Tô màu mục nén (xanh dương) / mã hoá (xanh lá)'), 14);
  {$ENDIF}
  Sec(_('Bản đồ dung lượng'));
  Chk(_('Dưới cây thư mục'), 3);
  Chk(_('Bên phải các thẻ Nhóm dữ liệu, Theo loại file, Theo tuổi file, File lớn nhất'), 6);
  Sec(_('Số liệu'));
  Cmb(_('% thư mục cha tính theo'), 100, [_('Dung lượng'), _('Dung lượng trên đĩa'), _('Số file')]);
  Cmb(_('Đơn vị dung lượng'), 200, [_('Tự động'), 'KB', 'MB', 'GB', 'TB']);
  Cmb(_('Số chữ số thập phân'), 300, [_('Tự động'), '0', '1', '2', '3']);
  Sec(_('Ngôn ngữ & cỡ chữ'));
  Note(_('Đổi bằng nút ngôn ngữ (VI / EN) và nút Aa trên thanh đầu.'));
  EndPage;

  // ---- Quét ----
  box := Page(PgSetScan, _('Quét'));
  Sec(_('Thư mục luôn bỏ qua'));
  Note(_('Ngăn cách ; – dùng được * ?. Áp dụng từ lần quét sau (F5).'));
  ed := TEdit.Create(Self);
  ed.Parent := box;
  ed.Text := FSettings.Excludes;
  ed.TextHint := 'node_modules;.git;*.tmp';
  ed.SetBounds(x0 + S(4), cy, cw - S(4), S(28));
  ed.OnChange := @SetExclChange;
  Inc(cy, S(36));
  Sec(_('Lịch sử quét'));
  Note(_('Mỗi lần quét lưu một ảnh chụp nhỏ trên máy (so sánh, xu hướng dung lượng, cảnh báo tăng đột biến). Giữ tối đa số lần gần nhất cho mỗi thư mục:'), 40);
  ed := TEdit.Create(Self);
  ed.Parent := box;
  ed.NumbersOnly := True;
  ed.Text := IntToStr(FSettings.VInt('hist.keep', 60));
  ed.SetBounds(x0 + S(4), cy, S(100), S(28));
  ed.OnChange := @SetHistKeepChange;
  Inc(cy, S(36));
  Sec(_('Nguồn quét'));
  b := Btn(_('Bộ nguồn quét…'), 'layers', x0 + S(4), @SetSourcesClick);
  b.Hint := _('Quét nhiều ổ / thư mục / chia sẻ mạng thành một cây (PRO)');
  b.ShowHint := True;
  b := Btn(_('Kết nối từ xa…'), 'cloud', b.Left + b.Width + S(10), @SetRemoteClick);
  Inc(cy, S(44));
  ck := TCheckBox.Create(Self);
  ck.Parent := box;
  ck.Caption := _('Nguồn quét từ xa: FTP / SFTP, OneDrive / SharePoint (PRO)');
  ck.Checked := RemoteEnabled;
  ck.SetBounds(x0 + S(4), cy, cw - S(4), S(24));
  ck.OnClick := @SetExpClick;
  Inc(cy, S(28));
  Note(_('Bản thử nghiệm, chưa kiểm thử đầy đủ – chỉ đọc danh sách thư mục & file.'), 36);
  EndPage;

  // ---- Email & cảnh báo: thẻ Máy chủ thư & cảnh báo · Người nhận theo nhóm dữ liệu ----
  MailPages := TPageControl.Create(Self);
  MailPages.Parent := PgSetMail;
  MailPages.Align := alClient;
  with MailPages.AddTabSheet do
  begin
    Caption := _('Máy chủ thư && cảnh báo');
    FMailPane := CreateMailPane(Self, MailPages.Pages[0]);
  end;
  with MailPages.AddTabSheet do
    Caption := _('Người nhận theo nhóm dữ liệu');
  PgSetUnits := TPanel.Create(Self);
  PgSetUnits.Parent := MailPages.Pages[1];
  PgSetUnits.Align := alClient;
  PgSetUnits.BevelOuter := bvNone;
  PgSetUnits.Color := clWhite;
  BuildUnitPane;
  // ---- Lịch & tác vụ ----
  JobsPane := TJobsPane.CreatePane(Self, PgSetJobs, @JobCtx);
  JobScheduleHook := @OpenJobFor;

  // ---- Menu chuột phải ----
  box := Page(PgSetMenu, _('Menu chuột phải'));
  Cmb(_('Menu của tFolderAudit'), 400, [_('Mở rộng'), _('Gọn (1 mục tFolderAudit ▸)')]);
  {$IFDEF WINDOWS}
  Chk(_('Menu chuột phải của Windows (Mở bằng, Gửi tới, 7-Zip…)'), 2);
  Chk(Format(_('Thêm menu "%s ▸" vào Explorer (thư mục, ổ đĩa, file)'), [XMenuTitle]), 5);
  FSetChk[High(FSetChk)].ShowHint := True;
  FSetChk[High(FSetChk)].Hint := _('Menu con trong menu chuột phải của Explorer – Windows 11: trong "Hiện thêm tuỳ chọn"');
  Cmb(_('Lệnh từ Explorer mở thẻ'), 410, [_('Dùng cửa sổ đang mở'), _('Luôn mở cửa sổ mới')]);
  Note(_('Lệnh nhanh (sao chép đường dẫn, SHA-256, thuộc tính, mở dòng lệnh…) luôn chạy riêng. Giữ Shift khi bấm = mở cửa sổ mới.'), 36);
  Sec(_('Các lệnh trong menu Explorer'));
  xi := XMenuItems;
  for i := 0 to High(xi) do
    Chk(StringReplace(xi[i].Caption, '&', '&&', [rfReplaceAll]) + IfThen(xi[i].Scopes = [xsFile], '  (' + _('file') + ')', ''), 500 + i);
  {$ELSE}
  Note(_('Menu chuột phải của Windows / Explorer chỉ có trên Windows.'));
  {$ENDIF}
  EndPage;

  // ---- Chi phí lưu trữ (ước tính) – tfa_cost ----
  box := Page(PgSetCost, _('Chi phí lưu trữ (ước tính)'));
  Note(_('Nhập đơn giá lưu trữ của đơn vị bạn – tFolderAudit quy dung lượng ra tiền mỗi năm ở thanh tổng, cột Chi phí của Nhóm dữ liệu, Trùng lặp và báo cáo. Để trống (0) = không hiện tiền. Con số chỉ là ƯỚC TÍNH theo đơn giá bạn nhập.'), 58);
  Sec(_('Đơn giá'));
  lb := TLabel.Create(Self);
  lb.Parent := box;
  lb.Caption := _('Đơn giá mỗi TB mỗi tháng');
  lb.SetBounds(x0 + S(4), cy + S(4), S(260), S(22));
  EdCostPer := TEdit.Create(Self);
  EdCostPer.Parent := box;
  EdCostPer.SetBounds(x0 + S(270), cy, S(160), S(28));
  CbCostCur := TComboBox.Create(Self);
  CbCostCur.Parent := box;
  CbCostCur.Items.CommaText := '₫,USD,EUR';
  CbCostCur.SetBounds(x0 + S(440), cy, S(90), S(28));
  Inc(cy, S(36));
  lb := TLabel.Create(Self);
  lb.Parent := box;
  lb.Caption := _('Số bản lưu (bản chính + sao lưu)');
  lb.SetBounds(x0 + S(4), cy + S(4), S(260), S(22));
  EdCostCopies := TEdit.Create(Self);
  EdCostCopies.Parent := box;
  EdCostCopies.SetBounds(x0 + S(270), cy, S(80), S(28));
  Inc(cy, S(36));
  Note(_('Gợi ý cách tính đơn giá: (giá ổ cứng / NAS / máy chủ ÷ số năm dùng + điện + bảo trì) ÷ dung lượng dùng được ÷ 12; dịch vụ đám mây: giá mua thêm dung lượng / TB / tháng. Số bản lưu = 1 bản chính + số bản sao lưu (VD sao lưu ra NAS + đám mây = 3).'), 58);
  with LoadCostCfg do
  begin
    EdCostPer.Text := IfThen(PerTB > 0, FloatToStr(PerTB), '');
    EdCostCopies.Text := FloatToStr(Copies);
    CbCostCur.Text := Currency;
  end;
  b := Btn(_('Lưu'), 'save', x0 + S(4), @CostSaveClick, bkPrimary);
  Inc(cy, S(44));
  EndPage;

  // ---- Trợ lý AI (MCP) ----
  box := Page(PgSetAi, _('Trợ lý AI (MCP)'));
  Sec(_('Kết nối trợ lý AI (PRO)'));
  Note(_('Cho Claude, VS Code Copilot, Cursor… gọi tFolderAudit để trả lời bằng số liệu thật: "ổ D đầy vì đâu?", "ai ghi được thư mục Kế toán?", "dọn được bao nhiêu?". Trợ lý AI tự chạy tFolderAudit-cli --mcp – không cần mở app.'), 58);
  Note(_('Mặc định chỉ đọc. Thêm "--mcp-roots", "D:\Data;\\fs01\share" vào args để giới hạn thư mục; "--mcp-allow-write" để bật cách ly file trùng / sửa đuôi (luôn 2 bước có mã xác nhận, hoàn tác được).'), 58);
  // ---- thêm nhanh: tự ghi đúng tệp cấu hình của từng trợ lý AI (tfa_mcpclients) ----
  Sec(_('Thêm nhanh vào trợ lý AI trên máy này'));
  Note(_('tFolderAudit tự ghi đúng tệp cấu hình (cả bản Claude Desktop cài từ Microsoft Store): sao lưu tệp cũ, giữ nguyên các mục khác, tự sửa tệp lỗi do dán thêm khối { } hoặc dán nhầm vào "preferences". Xong thì thoát hẳn trợ lý AI rồi mở lại.'), 58);
  b := Btn(_('Thêm vào mọi trợ lý AI có trên máy'), 'plug', x0 + S(4), @McpCliClick, bkPrimary);
  b.Tag := 9999;
  Inc(cy, S(44));
  SetLength(LblMcpCli, Length(MCP_CLIENTS));
  for i := 0 to High(MCP_CLIENTS) do
  begin
    LblMcpCli[i] := TLabel.Create(Self);
    LblMcpCli[i].Parent := box;
    LblMcpCli[i].ShowAccelChar := False;
    LblMcpCli[i].AutoSize := False;
    LblMcpCli[i].Layout := tlCenter;
    LblMcpCli[i].SetBounds(x0 + S(4), cy, cw - S(250), S(32));
    b := Btn(_('Thêm / sửa'), 'plus', x0 + cw - S(240), @McpCliClick);
    b.Height := S(30);
    b.Tag := i * 10;
    b := Btn(_('Gỡ'), 'trash-2', b.Left + b.Width + S(8), @McpCliClick);
    b.Height := S(30);
    b.Tag := i * 10 + 1;
    Inc(cy, S(36));
  end;
  McpCliRefresh;
  Inc(cy, S(8));
  Sec(_('Hoặc tự sửa tay – Claude Desktop từng bước'));
  Note(_('1. Mở Claude Desktop › Settings › Developer › Edit Config (mở đúng tệp claude_desktop_config.json đang dùng – đừng tự tìm trong AppData).'), 40);
  Note(_('2. Tệp trống hoặc chỉ có {} → thay toàn bộ bằng đoạn dưới. Tệp ĐÃ có nội dung (VD "preferences": {…}) → KHÔNG dán thêm khối { } thứ hai ở cuối: chỉ chép phần "mcpServers": {…} vào BÊN TRONG cặp { } ngoài cùng, trước dấu } cuối tệp, và thêm dấu phẩy sau mục đứng trước.'), 58);
  Note(_('3. Lưu, thoát hẳn Claude (chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại. Settings › Developer thấy tfolderaudit · running là xong. Báo "Unexpected non-whitespace character after JSON" = tệp có hai khối { } → làm lại bước 2.'), 58);
  McpAdd(0, _('Đoạn cấu hình (đường dẫn đúng máy này):'), McpConfigSnippet(McpCliPath), 150);
  Sec(_('Claude Code · VS Code · Cursor'));
  McpAdd(1, _('Claude Code (dòng lệnh – cấu hình riêng, không dùng chung với Claude Desktop) – chạy trong cửa sổ lệnh, rồi kiểm tra bằng: claude mcp list (thấy ✓ Connected là được):'),
    'claude mcp add --scope user tfolderaudit -- "' + McpCliPath + '" --mcp', 40);
  McpAdd(2, _('VS Code (Copilot – chế độ Agent) – tạo .vscode/mcp.json:'),
    '{' + LineEnding + '  "servers": {' + LineEnding + '    "tfolderaudit": { "type": "stdio", "command": ' +
    StringReplace(McpCliPathJson, '', '\', [rfReplaceAll]) + ', "args": ["--mcp"] }' + LineEnding + '  }' + LineEnding + '}', 110);
  Sec(_('Kết nối xong – dùng thế nào?'));
  Note(_('Cứ hỏi bằng lời trong khung chat và nêu rõ thư mục / ổ – trợ lý AI tự gọi tFolderAudit. Lần đầu Claude hỏi quyền chạy công cụ: chọn Allow / Always allow. Thư mục mới được quét trước (thư mục lớn mất vài phút), các câu sau dùng lại kết quả. Mẫu lệnh có sẵn: trong khung chat bấm + › chọn mẫu của tfolderaudit.'), 58);
  McpAdd(3, _('Câu hỏi mẫu (sửa đường dẫn cho đúng máy bạn):'),
    _('Dùng tfolderaudit quét D:\Data – thư mục nào chiếm nhiều nhất, file nào lớn nhất?') + LineEnding +
    _('Trong D:\Data có file trùng không, dọn được bao nhiêu GB? Lập kế hoạch dọn an toàn.') + LineEnding +
    _('Video, file nén cũ hơn 1 năm trong D:\Data – liệt kê 20 file lớn nhất.') + LineEnding +
    _('Ai ghi / xoá được thư mục D:\Data\KeToan? Có rủi ro phân quyền nào không?') + LineEnding +
    _('Ổ D tăng nhanh thế nào, bao giờ đầy?') + LineEnding +
    _('Sức khoẻ ổ đĩa máy này thế nào, ổ nào sắp phải thay?') + LineEnding +
    _('Xuất báo cáo dung lượng D:\Data ra HTML.'), 150);
  Note(_('Máy chủ / NAS (tFolderAudit-cli --serve): bật ở trang web Cài đặt › Trợ lý AI (MCP) – địa chỉ http://<máy-chủ>:8080/mcp, xác thực bằng token.'), 40);
  Note(_('Dữ liệu trả cho trợ lý AI (tên thư mục, file, tài khoản, dung lượng) được gửi tới nhà cung cấp AI đó. Mỗi lần gọi ghi vào mcp-log.csv.'), 40);
  b := Btn(_('Mở nhật ký MCP'), 'file-text', x0 + S(4), @SetMcpLogClick);
  Inc(cy, S(44));
  EndPage;

  // ---- Ứng dụng liên kết (tKit Link) ----
  // bố cục & chữ giống hệt tNetKit, tVideoAuto – skill tkit-link mục 6 (chữ lấy từ tkit_link)
  box := Page(PgSetLink, KitLinkTitle);
  Note(KitLinkIntro, 62);
  SetLength(LblLink, Length(KIT_APPS));
  SetLength(LnkMove, Length(KIT_APPS));
  SetLength(LnkAbout, Length(KIT_APPS));
  for i := 0 to High(KIT_APPS) do
  begin
    if KIT_APPS[i].Key = 'tfa' then
      Continue;
    Sec(KIT_APPS[i].Name);
    Note(KitAppDesc(KIT_APPS[i].Key), 40);
    LblLink[i] := Note('', 22);
    b := nil;
    for ka := Low(TKitAction) to High(TKitAction) do
    begin
      if b = nil then
        b := Btn(KitActionCaption(ka), KIT_ACTION_ICON[ka], x0 + S(4), @SetLinkClick, bkPrimary)
      else
        b := Btn(KitActionCaption(ka), KIT_ACTION_ICON[ka], b.Left + b.Width + S(10), @SetLinkClick);
      b.Tag := i * 10 + Ord(ka);
      if ka = kaMove then
        LnkMove[i] := b
      else if ka = kaAbout then
        LnkAbout[i] := b;
    end;
    Inc(cy, S(44));
  end;
  // extension trình duyệt tKit tinsoftware (Native Messaging – tkit_browser, giống hệt mọi app tKit – skill tkit-link mục 7d)
  Sec(_('Trình duyệt – extension tKit tinsoftware'));
  Note(_('Kết nối để extension tKit tinsoftware (Chrome, Edge, Brave, Cốc Cốc, Firefox) gọi được tFolderAudit trên máy này.') + ' ' +
    _('Chuột phải lên đường dẫn thư mục / link file:// › Mở trong tFolderAudit; popup có nút Dọn thư mục Tải về. Extension chỉ mở app với thư mục bạn chọn – không đọc tệp, không mở cổng mạng, không đọc lịch sử duyệt web.'), 84);
  LblBrowser := Note('', 22);
  b := Btn(_('Kết nối trình duyệt'), 'plug', x0 + S(4), @BrowserConnectClick, bkPrimary);
  b.Upper := True;
  b.FitWidth;
  Btn(_('Gỡ kết nối'), 'x', b.Left + b.Width + S(10), @BrowserRemoveClick);
  Inc(cy, S(44));
  EndPage;

  // ---- Bản quyền & cập nhật ----
  box := Page(PgSetLic, _('Bản quyền & cập nhật'));
  Sec(_('Bản quyền Pro'));
  LblSetPro := Note('', 40);
  LblSetApplies := Note('', 24);
  b := Btn(_('Kích hoạt Pro…'), 'key', x0 + S(4), @SetProClick, bkPrimary);
  b := Btn(_('Mua bản quyền'), 'shopping-cart', b.Left + b.Width + S(10), @SetBuyClick);
  Inc(cy, S(44));
  Note(_('Máy không có Internet: Kích hoạt Pro hiện "Mã máy này" – lấy mã cho máy đó ở tbox.tinsoftware.net/activate bằng điện thoại hoặc máy khác.'), 40);
  Note(_('Mã tKit Trọn bộ (TKS-…) mở Pro mọi app tKit trên máy (tFolderAudit, tNetKit, tCleanKit, tVideoAuto…): kích hoạt ở một app, app khác tự nhận.'), 40);
  Sec(_('Cập nhật'));
  Chk(_('Tự cập nhật: tự tải bản mới và khởi động lại'), 50);
  FSetChk[High(FSetChk)].ShowHint := True;
  FSetChk[High(FSetChk)].Hint := _('Hỏi GitHub có bản mới khi mở app (cách nhau ≥ 6 giờ) – không gửi dữ liệu');
  b := Btn(_('Kiểm tra bản mới'), 'refresh-cw', x0 + S(4), @SetUpdNowClick);
  Inc(cy, S(44));
  lb := Note(AppName + ' ' + AppVersion);
  Sec(_('Thư mục cài'));
  LblInstDir := Note('', 40);
  b := Btn(_('Mở thư mục'), 'folder-open', x0 + S(4), @SetInstOpenClick);
  b := Btn(_('Di chuyển…'), 'folder-input', b.Left + b.Width + S(10), @SetMoveSelfClick);
  Inc(cy, S(44));
  Note(_('Di chuyển… chép cả thư mục cài sang chỗ mới (giữ cấu hình, giấy phép, dữ liệu portable), mở lại app ở chỗ mới rồi xoá chỗ cũ; tự sửa lối tắt, menu chuột phải Explorer, lịch chạy, trợ lý AI, extension trình duyệt, khởi động cùng Windows.'), 50);
  EndPage;
  SyncSettings;
end;

procedure TMainForm.SettingsActivated;
var
  i: Integer;
begin
  SyncSettings;
  if LblSetPro <> nil then
    LblSetPro.Caption := ProStatusText;
  if LblSetApplies <> nil then
    LblSetApplies.Caption := _('Áp dụng cho:') + ' ' + LicenseAppliesText;
  for i := 0 to High(LblLink) do
    if LblLink[i] <> nil then
    begin
      LblLink[i].Caption := KitStatusText(KIT_APPS[i].Key);
      // Di chuyển… chỉ hiện khi app đã có; ẩn thì Giới thiệu dời vào chỗ đó
      if (LnkMove[i] <> nil) and (LnkAbout[i] <> nil) then
      begin
        LnkMove[i].Visible := KitInstalledDir(KIT_APPS[i].Key) <> '';
        if LnkMove[i].Visible then
          LnkAbout[i].Left := LnkMove[i].Left + LnkMove[i].Width + S(10)
        else
          LnkAbout[i].Left := LnkMove[i].Left;
      end;
    end;
  RefreshBrowser;
  if LblInstDir <> nil then
    LblInstDir.Caption := ExcludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(0)))) + '  ·  ' +
      IfThen(IsPortable, _('bản portable – cấu hình nằm trong thư mục này, đi theo khi di chuyển'),
        Format(_('cấu hình ở %s (không di chuyển)'), [ExcludeTrailingPathDelimiter(ConfigDir)]));
  McpCliRefresh;
  if IsShown(PgSetJobs) then
    JobsPane.Activated;
end;

procedure TMainForm.BuildUnitPane;
var
  units: TStringList;
  i: Integer;
  m: TUnitMapArray;
  e: TUnitMapEntry;
  t: string;
begin
  // gợi ý tên nhóm dữ liệu từ các hồ sơ báo cáo (bảng ánh xạ) + nhóm dữ liệu đang xem
  units := TStringList.Create;
  try
    units.Sorted := True;
    units.Duplicates := dupIgnore;
    units.CaseSensitive := False;
    for i := 0 to FProfiles.Count - 1 do
    begin
      m := ParseUnitSpec(FProfiles[i].Units);
      for e in m do
      begin
        t := e.Title;
        if t = '' then
          t := ExtractFileName(ExcludeTrailingPathDelimiter(StringReplace(e.Path, '\*', '', [])));
        if (t <> '') and (t <> '*') then
          units.Add(t);
      end;
    end;
    for i := 0 to High(FUnits) do
      if not FUnits[i].IsRest and not FUnits[i].Missing then
        units.Add(UnitLabel(FUnits[i]));
    FUnitPane := CreateUnitMailPane(Self, PgSetUnits, units);
  finally
    units.Free;
  end;
end;

function TMainForm.OpenJobFor(K: TJobKind; const Target: string): Boolean;
begin
  ShowPage(PgSetJobs);
  Result := JobsPane.NewOrEdit(K, Target);
end;

function TMainForm.JobCtx: TJobContext;
begin
  Result := Default(TJobContext);
  Result.Path := RootScanSpec;
  if Result.Path = '' then
    Result.Path := Trim(CbPath.Text);
  if (FScanSet <> '') and IsMultiSource(Result.Path) then
    Result.SetName := FScanSet;
  Result.Profile := FSettings.LastProfile;
  Result.PermProfile := PermProfileActive;
  Result.OutDir := FSettings.ExportDir;
  if Result.OutDir = '' then
    Result.OutDir := IncludeTrailingPathDelimiter(GetUserDir) + 'tFolderAudit';
end;

procedure TMainForm.SetProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  if LblSetPro <> nil then
    LblSetPro.Caption := ProStatusText;
  if LblSetApplies <> nil then
    LblSetApplies.Caption := _('Áp dụng cho:') + ' ' + LicenseAppliesText;
end;

procedure TMainForm.SetBuyClick(Sender: TObject);
begin
  OpenURL(LICENSE_BUY_URL);
end;

procedure TMainForm.SetMcpCopyClick(Sender: TObject);
var
  i: Integer;
begin
  i := TComponent(Sender).Tag;
  if (i >= 0) and (i <= High(FMcpMemo)) and (FMcpMemo[i] <> nil) then
  begin
    Clipboard.AsText := FMcpMemo[i].Text;
    if not ProAllowed(pfMcp) then
      ProLockedDlg(pfMcp);
  end;
end;

procedure TMainForm.McpCliRefresh;
var
  i: Integer;
  st: TMcpClientState;
begin
  for i := 0 to High(LblMcpCli) do
    if LblMcpCli[i] <> nil then
    begin
      st := McpClientState(i);
      if st.Broken then
      begin
        LblMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('cấu hình lỗi / đặt sai chỗ – bấm Thêm / sửa');
        LblMcpCli[i].Font.Color := ClrDanger;
      end
      else if st.Configured then
      begin
        LblMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('đã thêm');
        LblMcpCli[i].Font.Color := ClrOk;
      end
      else if st.Installed then
      begin
        LblMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('có trên máy, chưa thêm');
        LblMcpCli[i].Font.Color := ClrInk;
      end
      else
      begin
        LblMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('không thấy trên máy');
        LblMcpCli[i].Font.Color := ClrMuted;
      end;
    end;
end;

{ Tag = chỉ số trợ lý AI × 10 + thao tác (0 thêm / sửa · 1 gỡ); 9999 = thêm vào mọi trợ lý AI có trên máy }
procedure TMainForm.CostSaveClick(Sender: TObject);
var
  c: TCostCfg;
begin
  c.PerTB := ParseNum(EdCostPer.Text, 0);
  c.Copies := Max(1, ParseNum(EdCostCopies.Text, 2));
  c.Currency := Trim(CbCostCur.Text);
  if c.Currency = '' then
    c.Currency := '₫';
  SaveCostCfg(c);
  UpdateSummary;
  LvUnits.Invalidate;
  if DupPanel <> nil then
    DupPanel.Invalidate;
  MessageDlg(AppName, IfThen(c.PerTB > 0, Format(_('Đã lưu. 1 TB ≈ %s/năm.'), [MoneyText(CostYear(Int64(1) shl 40), c.Currency)]),
    _('Đã tắt hiện chi phí.')), mtInformation, [mbOK], 0);
end;

procedure TMainForm.McpCliClick(Sender: TObject);
var
  k, a, i: Integer;
  msg, all: string;
  ok, done: Boolean;
begin
  if not ProAllowed(pfMcp) then
  begin
    ProLockedDlg(pfMcp);
    Exit;
  end;
  k := TComponent(Sender).Tag;
  all := '';
  done := False;
  Screen.Cursor := crHourGlass;
  try
    if k = 9999 then
    begin
      for i := 0 to High(MCP_CLIENTS) do
        if McpClientState(i).Installed then
        begin
          ok := McpClientInstall(i, TfaCliExePath, [], msg);
          all := all + IfThen(ok, '✓ ', '✗ ') + MCP_CLIENTS[i].Name + LineEnding + IfThen(msg <> '', msg + LineEnding);
          done := True;
        end;
      if not done then
        all := _('Không thấy trợ lý AI nào trên máy này – cài Claude Desktop (claude.ai/download) hoặc chọn từng dòng ở dưới để tạo cấu hình.');
    end
    else
    begin
      a := k mod 10;
      k := k div 10;
      if (k < 0) or (k > High(MCP_CLIENTS)) then
        Exit;
      if a = 1 then
        ok := McpClientUninstall(k, msg)
      else
        ok := McpClientInstall(k, TfaCliExePath, [], msg);
      all := IfThen(ok, IfThen(a = 1, _('Đã gỡ khỏi '), _('Đã thêm vào ')), _('Lỗi – ')) + MCP_CLIENTS[k].Name + LineEnding + msg;
      done := ok and (a = 0);
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  McpCliRefresh;
  if done then
    all := all + LineEnding + _('Bước cuối: thoát hẳn trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại. Trong chat mới hỏi: "Dùng tfolderaudit quét D:\ – thư mục nào lớn nhất?"');
  MessageDlg(AppName, all, mtInformation, [mbOK], 0);
end;

procedure TMainForm.RefreshBrowser;
begin
  if LblBrowser <> nil then
    LblBrowser.Caption := KitBrowserSummary('tfa');
end;

procedure TMainForm.BrowserConnectClick(Sender: TObject);
var
  msg: string;
  n: Integer;
begin
  n := KitBrowserInstallAll('tfa', TfaCliExePath, msg);
  RefreshBrowser;
  if n > 0 then
    MessageDlg(AppName, Format(_('Đã kết nối %d trình duyệt. Cài extension tKit tinsoftware rồi bấm Làm mới trong extension.'), [n]) +
      LineEnding + LineEnding + Trim(msg), mtInformation, [mbOK], 0)
  else
    MessageDlg(AppName, Trim(msg), mtWarning, [mbOK], 0);
end;

procedure TMainForm.BrowserRemoveClick(Sender: TObject);
var
  b: TKitBrowser;
  m, all: string;
begin
  all := '';
  for b := Low(TKitBrowser) to High(TKitBrowser) do
    if KitBrowserState('tfa', b).Registered then
    begin
      KitBrowserUninstall('tfa', b, m);
      all := all + m + LineEnding;
    end;
  RefreshBrowser;
  MessageDlg(AppName, IfThen(all <> '', Trim(all), _('Chưa kết nối trình duyệt nào.')), mtInformation, [mbOK], 0);
end;

procedure TMainForm.SetMcpLogClick(Sender: TObject);
var
  f: string;
begin
  f := IncludeTrailingPathDelimiter(ConfigDir) + 'mcp-log.csv';
  if FileExists(f) then
    ShellOpen(f)
  else
    MessageDlg(_('Chưa có lần gọi nào từ trợ lý AI.'), mtInformation, [mbOK], 0);
end;

procedure TMainForm.SetSourcesClick(Sender: TObject);
begin
  SourceSetsClick(Sender);
end;

procedure TMainForm.SetRemoteClick(Sender: TObject);
begin
  RemoteClick(Sender);
end;

procedure TMainForm.SetHistKeepChange(Sender: TObject);
var
  n: Integer;
begin
  n := StrToIntDef(TEdit(Sender).Text, 0);
  if n < 2 then
    Exit;
  FSettings.SetVInt('hist.keep', EnsureRange(n, 2, 1000));
  FSettings.Save;
  SnapKeep := EnsureRange(n, 2, 1000);
end;

procedure TMainForm.LoadViewOptions;
begin
  UiSizeColors := FSettings.VBool('v.unitcolor', True);
  FBoldBig := FSettings.VBool('v.boldbig', True);
  FNameBar := FSettings.VBool('v.namebar', False);
  FSizeFirst := FSettings.VBool('v.sizefirst', False);
  FAttrColor := FSettings.VBool('v.attrcolor', True);
  FHideEmpty := FSettings.VBool('v.hideempty', False);
  FCompactMenu := FSettings.VBool('v.ctxcompact', False);
  GPctMode := EnsureRange(FSettings.VInt('v.pct', 0), 0, 2);
  UiSizeUnit := EnsureRange(FSettings.VInt('v.unit', 0), 0, 4);
  UiSizeDec := EnsureRange(FSettings.VInt('v.dec', -1), -1, 3);
  ApplyViewOptions;
end;

procedure TMainForm.ApplyViewOptions;
var
  cap: string;
begin
  case GPctMode of
    1: cap := _('% cha (trên đĩa)');
    2: cap := _('% cha (số file)');
  else
    cap := _('% thư mục cha');
  end;
  Tree.Header.Columns[3].Text := cap;
  Tree.Invalidate;
  if LvFiles <> nil then LvFiles.Invalidate;
  if LvUnits <> nil then LvUnits.Invalidate;
  if LvTypes <> nil then LvTypes.Invalidate;
  if LvAges <> nil then LvAges.Invalidate;
end;

{ chuột phải tiêu đề cột → ẩn / hiện cột (cột đầu luôn hiện); lưu ở [view] cols.<khoá> }
procedure TMainForm.AttachColumnMenu(T: TLazVirtualStringTree; const Key: string);
var
  m: TPopupMenu;
  hidden: string;
  i: Integer;
begin
  m := TPopupMenu.Create(Self);
  m.Tag := PtrInt(T);
  m.OnPopup := @ColMenuPopup;
  T.Header.PopupMenu := m;
  T.HelpKeyword := Key;
  hidden := ',' + FSettings.VStr('cols.' + Key, '') + ',';
  for i := 1 to T.Header.Columns.Count - 1 do
    if Pos(',' + IntToStr(i) + ',', hidden) > 0 then
      T.Header.Columns[i].Options := T.Header.Columns[i].Options - [coVisible];
end;

procedure TMainForm.ColMenuPopup(Sender: TObject);
var
  m: TPopupMenu;
  T: TLazVirtualStringTree;
  mi: TMenuItem;
  i: Integer;
begin
  m := TPopupMenu(Sender);
  T := TLazVirtualStringTree(PtrInt(m.Tag));
  m.Items.Clear;
  for i := 1 to T.Header.Columns.Count - 1 do
  begin
    mi := TMenuItem.Create(m);
    mi.Caption := T.Header.Columns[i].Text;
    mi.Tag := i;
    mi.Checked := coVisible in T.Header.Columns[i].Options;
    mi.OnClick := @ColMenuClick;
    m.Items.Add(mi);
  end;
  m.Items.Add(NewLine);
  mi := TMenuItem.Create(m);
  mi.Caption := _('Xuất bảng này như đang hiển thị (PDF / HTML / CSV)…');
  mi.Tag := -2;
  mi.OnClick := @ColMenuClick;
  m.Items.Add(mi);
  if (T <> Tree) and (FmPanel[0] <> nil) then
  begin
    m.Items.Add(NewLine);
    mi := TMenuItem.Create(m);
    mi.Caption := _('Bản đồ dung lượng bên phải');
    mi.Tag := -1;
    mi.Checked := FmPanel[0].Visible;
    mi.OnClick := @ColMenuClick;
    m.Items.Add(mi);
  end;
end;

procedure TMainForm.ColMenuClick(Sender: TObject);
var
  mi: TMenuItem;
  T: TLazVirtualStringTree;
  i: Integer;
  hidden: string;
begin
  mi := TMenuItem(Sender);
  if mi.Tag = -1 then
  begin
    ShowSideMaps(not FmPanel[0].Visible);
    Exit;
  end;
  if mi.Tag = -2 then
  begin
    ExportView(TLazVirtualStringTree(PtrInt(TPopupMenu(mi.Owner).Tag)), 0);
    Exit;
  end;
  T := TLazVirtualStringTree(PtrInt(TPopupMenu(mi.Owner).Tag));
  with T.Header.Columns[mi.Tag] do
    if coVisible in Options then
      Options := Options - [coVisible]
    else
      Options := Options + [coVisible];
  hidden := '';
  for i := 1 to T.Header.Columns.Count - 1 do
    if not (coVisible in T.Header.Columns[i].Options) then
    begin
      if hidden <> '' then
        hidden := hidden + ',';
      hidden := hidden + IntToStr(i);
    end;
  FSettings.SetV('cols.' + T.HelpKeyword, hidden);
  FSettings.Save;
end;

{ ---------------- lọc cây ---------------- }

function PtrCompare(A, B: Pointer): Integer;
begin
  if PtrUInt(A) < PtrUInt(B) then
    Result := -1
  else if PtrUInt(A) > PtrUInt(B) then
    Result := 1
  else
    Result := 0;
end;

function TMainForm.FileMatches(const AName: string): Boolean;
var
  i: Integer;
begin
  for i := 0 to High(FFilterMasks) do
    if WildMatch(FFilterMasks[i], AName) then
      Exit(True);
  Result := False;
end;

function TMainForm.NodePasses(d: PNodeData): Boolean;
var
  lo, hi, mid, c: Integer;
begin
  Result := True;
  if (d = nil) or (d^.Dir = nil) then
    Exit;
  if d^.Kind = nkFile then
  begin
    if FFilterPat <> '' then
      Result := (d^.Idx >= 0) and FileMatches(d^.Dir.Files[d^.Idx].Name);
    Exit;
  end;
  if d^.Dir.Parent = nil then
    Exit;
  if FHideEmpty and (d^.Dir.TotalFiles = 0) then
    Exit(False);
  if FFilterPat <> '' then
  begin
    // tìm nhị phân trong danh sách thư mục có file khớp
    lo := 0;
    hi := FFilterHits.Count - 1;
    while lo <= hi do
    begin
      mid := (lo + hi) div 2;
      c := PtrCompare(FFilterHits[mid], d^.Dir);
      if c = 0 then
        Exit(True);
      if c < 0 then
        lo := mid + 1
      else
        hi := mid - 1;
    end;
    Result := False;
  end;
end;

{ đánh dấu mọi thư mục có (trong nhánh) file khớp mẫu; đếm số file & dung lượng khớp }
procedure TMainForm.FilterRecompute;

  function Walk(D: TDirNode): Boolean;
  var
    i: Integer;
  begin
    Result := False;
    for i := 0 to D.FileCount - 1 do
      if (not D.Files[i].Deleted) and FileMatches(D.Files[i].Name) then
      begin
        Result := True;
        Inc(FFilterFiles);
        Inc(FFilterSize, D.Files[i].Size);
      end;
    for i := 0 to D.DirCount - 1 do
      if Walk(D.Dirs[i]) then
        Result := True;
    if Result then
      FFilterHits.Add(D);
  end;

begin
  FFilterHits.Clear;
  FFilterFiles := 0;
  FFilterSize := 0;
  if (FFilterPat = '') or (FRoot = nil) then
    Exit;
  Walk(FRoot);
  FFilterHits.Sort(@PtrCompare);
end;

{ áp lại lọc cho các nút đã khởi tạo (nút mới khởi tạo tự xét trong TreeInitNode) }
procedure TMainForm.FilterApply;
var
  n: PVirtualNode;
begin
  if Tree = nil then
    Exit;
  Tree.BeginUpdate;
  try
    n := Tree.GetFirstNoInit;
    while n <> nil do
    begin
      if (vsInitialized in n^.States) and (n^.Parent <> Tree.RootNode) then
        Tree.IsFiltered[n] := not NodePasses(Tree.GetNodeData(n));
      n := Tree.GetNextNoInit(n);
    end;
  finally
    Tree.EndUpdate;
  end;
  UpdateFilterButton;
end;

procedure TMainForm.UpdateFilterButton;
begin
  if BtnFilter = nil then
    Exit;
  if (FFilterPat <> '') or FHideEmpty then
    BtnFilter.Kind := bkWarn
  else
    BtnFilter.Kind := bkLight;
  if FFilterPat <> '' then
    BtnFilter.Hint := Format(_('Đang lọc %s: %s file · %s'), [FFilterPat, FmtInt(FFilterFiles), FmtSize(FFilterSize)])
  else
    BtnFilter.Hint := _('Ẩn thư mục rỗng, lọc file theo mẫu (VD *.mp4;*.mkv)');
  BtnFilter.Invalidate;
end;

procedure TMainForm.BtnFilterClick(Sender: TObject);

  procedure Item(const Cap: string; ATag: Integer; AChecked: Boolean; AEnabled: Boolean = True);
  var
    mi: TMenuItem;
  begin
    mi := TMenuItem.Create(FilterMenu);
    mi.Caption := Cap;
    mi.Tag := ATag;
    mi.Checked := AChecked;
    mi.Enabled := AEnabled;
    if Cap <> '-' then
      mi.OnClick := @FilterItemClick;
    FilterMenu.Items.Add(mi);
  end;

var
  p: TPoint;
begin
  FilterMenu.Items.Clear;
  Item(_('Ẩn thư mục rỗng (không có file)'), 1, FHideEmpty);
  Item('-', 0, False);
  if FFilterPat <> '' then
    Item(Format(_('Lọc theo mẫu: %s…'), [FFilterPat]), 2, True)
  else
    Item(_('Lọc file theo mẫu…'), 2, False);
  Item(_('Chỉ video (*.mp4;*.mkv;*.avi;*.mov…)'), 10, False);
  Item(_('Chỉ ảnh (*.jpg;*.png;*.heic…)'), 11, False);
  Item(_('Chỉ file nén / sao lưu (*.zip;*.rar;*.7z;*.bak…)'), 12, False);
  Item(_('Chỉ ảnh đĩa / máy ảo (*.iso;*.vhdx;*.vmdk…)'), 13, False);
  Item('-', 0, False);
  Item(_('Bỏ lọc'), 3, False, (FFilterPat <> '') or FHideEmpty);
  p := BtnFilter.ClientToScreen(Point(0, BtnFilter.Height));
  FilterMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.FilterItemClick(Sender: TObject);
var
  v: string;
  parts: TStringArray;
  i, n: Integer;
begin
  v := FFilterPat;
  case TMenuItem(Sender).Tag of
    1: FHideEmpty := not FHideEmpty;
    2:
      if not InputQuery(AppName, _('Mẫu tên file, ngăn cách bằng dấu ; (VD: *.mp4;*.mkv · bao*cao* · không có * thì tìm chứa chuỗi)'), v) then
        Exit;
    3:
      begin
        FHideEmpty := False;
        v := '';
      end;
    10: v := '*.mp4;*.mkv;*.avi;*.mov;*.wmv;*.m4v;*.flv;*.webm;*.mpg;*.mpeg;*.ts';
    11: v := '*.jpg;*.jpeg;*.png;*.gif;*.bmp;*.tif;*.tiff;*.heic;*.webp;*.raw;*.cr2;*.nef;*.arw;*.dng';
    12: v := '*.zip;*.rar;*.7z;*.tar;*.gz;*.bz2;*.xz;*.bak;*.tib;*.vbk;*.wbcat';
    13: v := '*.iso;*.img;*.vhd;*.vhdx;*.vmdk;*.vdi;*.qcow2;*.ova';
  end;
  v := Trim(v);
  FFilterPat := v;
  parts := v.Split([';', ',', '|']);
  SetLength(FFilterMasks, Length(parts));
  n := 0;
  for i := 0 to High(parts) do
    if Trim(parts[i]) <> '' then
    begin
      FFilterMasks[n] := Trim(parts[i]);
      if (Pos('*', FFilterMasks[n]) = 0) and (Pos('?', FFilterMasks[n]) = 0) then
        FFilterMasks[n] := '*' + FFilterMasks[n] + '*';
      Inc(n);
    end;
  SetLength(FFilterMasks, n);
  if n = 0 then
    FFilterPat := '';
  FSettings.SetVBool('v.hideempty', FHideEmpty);
  FSettings.Save;
  FilterRecompute;
  // lọc theo mẫu file → bật hiện file trong cây để thấy file khớp
  if (FFilterPat <> '') and not ChkFiles.Checked then
    ChkFiles.Checked := True;
  FilterApply;
  if FFilterPat <> '' then
    LblStatus.Caption := Format(_('Đang lọc %s: %s file · %s'), [FFilterPat, FmtInt(FFilterFiles), FmtSize(FFilterSize)])
  else if FHideEmpty then
    LblStatus.Caption := _('Đang ẩn thư mục rỗng.')
  else
    LblStatus.Caption := _('Đã bỏ lọc.');
end;

{ ---------------- tìm trong cây ---------------- }

procedure TMainForm.FindReset;
begin
  FFind := nil;
  FFindPos := -1;
  if (LblFind <> nil) and (FFindQ <> '') then
  begin
    FFindQ := '';
    LblFind.Caption := '';
    LayoutTreeBar(nil);
  end;
  FFindQ := '';
end;

procedure TMainForm.EdFindChange(Sender: TObject);
begin
  FindTimer.Enabled := False;
  FindTimer.Enabled := True;
end;

procedure TMainForm.FindTimerTick(Sender: TObject);
begin
  FindTimer.Enabled := False;
  DoFind;
end;

type
  TFindCtx = record
    Q: string;
    Res: array of TSelItem;
    N: Integer;
  end;
  PFindCtx = ^TFindCtx;

procedure FindAdd(var C: TFindCtx; D: TDirNode; Idx: Integer);
begin
  if C.N = Length(C.Res) then
    SetLength(C.Res, Max(64, C.N * 2));
  C.Res[C.N].Kind := nkDir;
  if Idx >= 0 then
    C.Res[C.N].Kind := nkFile;
  C.Res[C.N].Dir := D;
  C.Res[C.N].Idx := Idx;
  C.Res[C.N].Path := '';
  Inc(C.N);
end;

procedure FindWalk(D: TDirNode; var C: TFindCtx);
var
  i: Integer;
begin
  if C.N >= 20000 then
    Exit;
  if (D.Parent <> nil) and (Pos(C.Q, FindFold(D.Name)) > 0) then
    FindAdd(C, D, -1);
  for i := 0 to D.FileCount - 1 do
    if not D.Files[i].Deleted and (Pos(C.Q, FindFold(D.Files[i].Name)) > 0) then
      FindAdd(C, D, i);
  for i := 0 to D.DirCount - 1 do
    FindWalk(D.Dirs[i], C);
end;

procedure TMainForm.DoFind;
var
  c: TFindCtx;
begin
  FFind := nil;
  FFindPos := -1;
  FFindQ := FindFold(Trim(EdFind.Text));
  if (FFindQ = '') or (FRoot = nil) then
  begin
    FFindQ := '';
    LblFind.Caption := '';
    LayoutTreeBar(nil);
    Tree.Invalidate;
    Exit;
  end;
  c.Q := FFindQ;
  c.Res := nil;
  c.N := 0;
  Screen.Cursor := crHourGlass;
  try
    FindWalk(FRoot, c);
  finally
    Screen.Cursor := crDefault;
  end;
  SetLength(c.Res, c.N);
  FFind := c.Res;
  if c.N = 0 then
    LblFind.Caption := _('không thấy')
  else
    LblFind.Caption := Format('0 / %s', [FmtInt(c.N)]) + IfThen(c.N >= 20000, '+', '');
  LayoutTreeBar(nil);
  Tree.Invalidate;
  if c.N > 0 then
    FindGo(1);
end;

procedure TMainForm.FindGo(Delta: Integer);
var
  it: TSelItem;
begin
  if Length(FFind) = 0 then
  begin
    if Trim(EdFind.Text) <> '' then
      DoFind;
    Exit;
  end;
  FFindPos := FFindPos + Delta;
  if FFindPos > High(FFind) then
    FFindPos := 0
  else if FFindPos < 0 then
    FFindPos := High(FFind);
  it := FFind[FFindPos];
  if it.Kind = nkFile then
  begin
    if RevealFile(it.Dir, it.Idx) = nil then
    begin
      RevealDir(it.Dir, True);
      LblStatus.Caption := Format(_('File "%s" nằm trong thư mục này – bật Hiển thị › Hiện file trong cây để thấy file.'),
        [it.Dir.Files[it.Idx].Name]);
    end;
  end
  else
    RevealDir(it.Dir, True);
  LblFind.Caption := Format('%s / %s', [FmtInt(FFindPos + 1), FmtInt(Length(FFind))]);
  LayoutTreeBar(nil);
end;

procedure TMainForm.EdFindKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN:
      begin
        if FindTimer.Enabled then
        begin
          FindTimer.Enabled := False;
          DoFind;
        end
        else if ssShift in Shift then
          FindGo(-1)
        else
          FindGo(1);
        Key := 0;
      end;
    VK_ESCAPE:
      begin
        EdFind.Text := '';
        FindTimer.Enabled := False;
        DoFind;
        Tree.SetFocus;
        Key := 0;
      end;
    VK_DOWN:
      begin
        Tree.SetFocus;
        Key := 0;
      end;
  end;
end;

function TMainForm.RevealFile(D: TDirNode; Idx: Integer): PVirtualNode;
var
  n, c: PVirtualNode;
  pd: PNodeData;
begin
  Result := nil;
  if not ChkFiles.Checked then
    Exit;
  n := RevealDir(D, False);
  if n = nil then
    Exit;
  Tree.Expanded[n] := True;
  c := Tree.GetFirstChild(n);
  while c <> nil do
  begin
    pd := Tree.GetNodeData(c);
    if (pd^.Kind = nkFile) and (pd^.Dir = D) and (pd^.Idx = Idx) then
      Break;
    c := Tree.GetNextSibling(c);
  end;
  if c = nil then
    Exit;
  Tree.ClearSelection;
  Tree.Selected[c] := True;
  Tree.FocusedNode := c;
  Tree.ScrollIntoView(c, True);
  Result := c;
end;

{ ---------------- bản đồ phẳng cạnh danh sách ---------------- }

function RgbColor(Clr: LongWord): TColor;
begin
  Result := TColor(((Clr and $FF) shl 16) or (Clr and $FF00) or ((Clr shr 16) and $FF));
end;

procedure TMainForm.BuildSideMap(K: Integer; Tab: TWinControl; L: TLazVirtualStringTree; const Title: string);
var
  bar: TPanel;
  lb: TLabel;
  btn: TTfaButton;
begin
  FmList[K] := L;
  FmPanel[K] := TPanel.Create(Self);
  FmPanel[K].Parent := Tab;
  FmPanel[K].Align := alRight;
  FmPanel[K].Width := FSettings.VInt('fm.w', S(380));
  FmPanel[K].BevelOuter := bvNone;
  FmPanel[K].Color := clWhite;
  FmPanel[K].OnResize := @SideMapResized;
  FmSplit[K] := TSplitter.Create(Self);
  FmSplit[K].Parent := Tab;
  FmSplit[K].Align := alRight;
  FmSplit[K].Left := FmPanel[K].Left - 1;
  FmSplit[K].ResizeStyle := rsUpdate;
  FmSplit[K].Color := ClrLine;

  bar := TPanel.Create(Self);
  bar.Parent := FmPanel[K];
  bar.Align := alTop;
  bar.Height := S(30);
  bar.BevelOuter := bvNone;
  bar.Color := clWhite;
  lb := TLabel.Create(Self);
  lb.Parent := bar;
  lb.ShowAccelChar := False;
  lb.Caption := Title;
  lb.Font.Name := UIFontHead;
  lb.Font.Style := [fsBold];
  lb.Font.Color := ClrInk;
  lb.Left := S(8);
  lb.Top := S(6);
  btn := TTfaButton.Create(Self);
  btn.Parent := bar;
  btn.Kind := bkLight;
  btn.Icon := 'x';
  btn.IconOnly := True;
  btn.Hint := _('Ẩn bản đồ (bật lại: chuột phải tiêu đề cột)');
  btn.ShowHint := True;
  btn.Align := alRight;
  btn.Width := S(28);
  btn.BorderSpacing.Around := S(2);
  btn.OnClick := @SideMapClose;

  FmView[K] := TFlatMapView.Create(Self);
  FmView[K].Parent := FmPanel[K];
  FmView[K].Align := alClient;
  FmView[K].Font.Name := UIFontBody;
  FmView[K].Font.Size := FS(8);
  FmView[K].Tag := K;
  FmView[K].OnPick := @SideMapPick;
  if not Assigned(L.OnFocusChanged) then
    L.OnFocusChanged := @ListFocusChanged;
end;

procedure TMainForm.ShowSideMaps(AShow: Boolean);
var
  i: Integer;
begin
  for i := 0 to 3 do
    if FmPanel[i] <> nil then
    begin
      FmPanel[i].Visible := AShow;
      FmSplit[i].Visible := AShow;
      if AShow then
        FmSplit[i].Left := FmPanel[i].Left - 1;
    end;
  FSettings.SetVBool('fm.show', AShow);
end;

procedure TMainForm.SideMapClose(Sender: TObject);
begin
  ShowSideMaps(False);
  FSettings.Save;
end;

procedure TMainForm.SideMapResized(Sender: TObject);
var
  i: Integer;
begin
  // kéo thanh chia ở một thẻ → các thẻ khác cùng độ rộng
  if not TPanel(Sender).Visible or (TPanel(Sender).Width < S(120)) then
    Exit;
  FSettings.SetVInt('fm.w', TPanel(Sender).Width);
  for i := 0 to 3 do
    if (FmPanel[i] <> nil) and (FmPanel[i] <> Sender) and (FmPanel[i].Width <> TPanel(Sender).Width) then
      FmPanel[i].Width := TPanel(Sender).Width;
end;

procedure TMainForm.UpdateSideMap(K: Integer);
const
  // tuổi file: mới (xanh lá) → cũ (đỏ)
  AgeClr: array[0..6] of LongWord = ($16A34A, $65A30D, $CA8A04, $EA580C, $DC2626, $B91C1C, $7F1D1D);
var
  caps: array of string;
  sizes: array of Int64;
  cols: array of TColor;
  i, n, c: Integer;
begin
  if FmView[K] = nil then
    Exit;
  caps := nil;
  sizes := nil;
  cols := nil;
  case K of
    0: n := Length(FUnits);
    1: n := Length(FTypes);
    2: n := Length(FAges);
  else
    n := Length(FTopRefs);
  end;
  SetLength(caps, n);
  SetLength(sizes, n);
  SetLength(cols, n);
  for i := 0 to n - 1 do
    case K of
      0:
        begin
          if FUnits[i].IsRest then
            caps[i] := _('Phần còn lại')
          else if FUnits[i].Title <> '' then
            caps[i] := FUnits[i].Title
          else
            caps[i] := FUnits[i].Name;
          if FUnits[i].Missing then
            sizes[i] := 0
          else
            sizes[i] := FUnits[i].Size;
          if FUnits[i].IsRest then
            cols[i] := HexToColor('#CBD5E1')
          else
            cols[i] := RgbColor(TmCatColor(i mod 12));
        end;
      1:
        begin
          caps[i] := FTypes[i].Caption;
          sizes[i] := FTypes[i].Size;
          cols[i] := clNone;
          for c := 0 to CatCount - 1 do
            if CatName(c) = FTypes[i].Category then
            begin
              cols[i] := RgbColor(TmCatColor(c));
              Break;
            end;
        end;
      2:
        begin
          caps[i] := FAges[i].Caption;
          sizes[i] := FAges[i].Size;
          cols[i] := RgbColor(AgeClr[Min(i, High(AgeClr))]);
        end;
      3:
        with FTopRefs[i].Dir.Files[FTopRefs[i].Idx] do
        begin
          caps[i] := Name;
          sizes[i] := Size;
          cols[i] := RgbColor(TmCatColor(CatIndex(ExtOf(Name))));
        end;
    end;
  FmView[K].SetData(caps, sizes, cols);
end;

{ bấm ô trên bản đồ → chọn dòng tương ứng trong danh sách }
procedure TMainForm.SideMapPick(Sender: TObject; Index: Integer);
var
  L: TLazVirtualStringTree;
  n: PVirtualNode;
  d: PNodeData;
begin
  L := FmList[TFlatMapView(Sender).Tag];
  n := L.GetFirst;
  while n <> nil do
  begin
    d := L.GetNodeData(n);
    if (d <> nil) and (d^.Idx = Index) then
    begin
      L.ClearSelection;
      L.FocusedNode := n;
      L.Selected[n] := True;
      L.ScrollIntoView(n, True);
      Exit;
    end;
    n := L.GetNext(n);
  end;
end;

procedure TMainForm.ListFocusChanged(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex);
var
  k: Integer;
  d: PNodeData;
begin
  for k := 0 to 3 do
    if (FmList[k] = Sender) and (FmView[k] <> nil) then
    begin
      d := nil;
      if Node <> nil then
        d := Sender.GetNodeData(Node);
      if d <> nil then
        FmView[k].Selected := d^.Idx
      else
        FmView[k].Selected := -1;
    end;
end;

{ ---------------- bản đồ dung lượng (treemap) ---------------- }

procedure TMainForm.BuildTreemap;
var
  i: Integer;
begin
  TmPanel := TPanel.Create(Self);
  TmPanel.Parent := TsTree;
  TmPanel.BevelOuter := bvNone;
  TmPanel.Color := clWhite;
  TmSplit := TSplitter.Create(Self);
  TmSplit.Parent := TsTree;
  TmSplit.ResizeStyle := rsUpdate;
  TmSplit.Color := ClrLine;

  TmBar := TPanel.Create(Self);
  TmBar.Parent := TmPanel;
  TmBar.Align := alTop;
  TmBar.Height := S(34);
  TmBar.BevelOuter := bvNone;
  TmBar.Color := clWhite;
  TmBar.OnResize := @LayoutTmBar;

  BtnTmHome := TTfaButton.Create(Self);
  BtnTmHome.Parent := TmBar;
  BtnTmHome.Kind := bkLight;
  BtnTmHome.Icon := 'house';
  BtnTmHome.IconOnly := True;
  BtnTmHome.Hint := _('Về thư mục gốc của lần quét');
  BtnTmHome.ShowHint := True;
  BtnTmHome.OnClick := @BtnTmHomeClick;

  BtnTmUp := TTfaButton.Create(Self);
  BtnTmUp.Parent := TmBar;
  BtnTmUp.Kind := bkLight;
  BtnTmUp.Icon := 'arrow-up-from-line';
  BtnTmUp.IconOnly := True;
  BtnTmUp.Hint := _('Lên thư mục cha');
  BtnTmUp.ShowHint := True;
  BtnTmUp.OnClick := @BtnTmUpClick;

  LblTm := TLabel.Create(Self);
  LblTm.Parent := TmBar;
  LblTm.ShowAccelChar := False;
  LblTm.AutoSize := False;
  LblTm.Font.Name := UIFontHead;
  LblTm.Font.Style := [fsBold];
  LblTm.Font.Color := ClrInk;
  LblTm.Layout := tlCenter;

  CbTmDepth := TComboBox.Create(Self);
  CbTmDepth.Parent := TmBar;
  CbTmDepth.Style := csDropDownList;
  for i := 1 to 8 do
    CbTmDepth.Items.Add(Format(_('%d cấp'), [i]));
  CbTmDepth.ItemIndex := EnsureRange(FSettings.VInt('tm.depth', 4), 1, 8) - 1;
  CbTmDepth.Hint := _('Số cấp thư mục lồng nhau trên bản đồ');
  CbTmDepth.ShowHint := True;
  CbTmDepth.OnChange := @CbTmChange;

  CbTmColor := TComboBox.Create(Self);
  CbTmColor.Parent := TmBar;
  CbTmColor.Style := csDropDownList;
  CbTmColor.Items.Add(_('Màu theo cấp'));
  CbTmColor.Items.Add(_('Màu theo loại file'));
  CbTmColor.ItemIndex := EnsureRange(FSettings.VInt('tm.color', 0), 0, 1);
  CbTmColor.OnChange := @CbTmChange;

  BtnTmPos := TTfaButton.Create(Self);
  BtnTmPos.Parent := TmBar;
  BtnTmPos.Kind := bkLight;
  BtnTmPos.IconOnly := True;
  BtnTmPos.ShowHint := True;
  BtnTmPos.OnClick := @BtnTmPosClick;

  BtnTmClose := TTfaButton.Create(Self);
  BtnTmClose.Parent := TmBar;
  BtnTmClose.Kind := bkLight;
  BtnTmClose.Icon := 'x';
  BtnTmClose.IconOnly := True;
  BtnTmClose.Hint := _('Ẩn bản đồ dung lượng');
  BtnTmClose.ShowHint := True;
  BtnTmClose.OnClick := @BtnTmCloseClick;

  Tm := TTreemapView.Create(Self);
  Tm.Parent := TmPanel;
  Tm.Align := alClient;
  Tm.BorderSpacing.Around := S(4);
  Tm.BorderSpacing.Top := 0;
  Tm.Font.Name := UIFontBody;
  Tm.Font.Size := FS(8);
  Tm.Depth := CbTmDepth.ItemIndex + 1;
  Tm.Mode := TTmColorMode(CbTmColor.ItemIndex);
  Tm.OnPick := @TmPick;
  Tm.OnContext := @TmContext;

  // nút bật / tắt ở thanh trên cây
  BtnMap := TTfaButton.Create(Self);
  BtnMap.Parent := TreeBar;
  BtnMap.Kind := bkLight;
  BtnMap.Icon := 'layout-dashboard';
  BtnMap.Caption := _('Bản đồ dung lượng');
  BtnMap.Hint := _('Hiện / ẩn bản đồ dung lượng (treemap): mỗi ô là một thư mục, diện tích theo dung lượng');
  BtnMap.ShowHint := True;
  BtnMap.OnClick := @BtnMapClick;
  BtnMap.FitWidth;
  TmPlace;
end;

procedure TMainForm.TmPlace;
var
  bottom: Boolean;
begin
  bottom := FSettings.VInt('tm.pos', 0) = 1;
  TmPanel.Align := alNone;
  TmSplit.Align := alNone;
  if bottom then
  begin
    TmPanel.Height := Max(S(160), FSettings.VInt('tm.h', S(300)));
    TmPanel.Align := alBottom;
    TmSplit.Align := alBottom;
    TmSplit.Height := S(5);
    TmSplit.Top := TmPanel.Top - 1;
    BtnTmPos.Icon := 'panel-right';
    BtnTmPos.Hint := _('Đưa bản đồ sang bên phải');
  end
  else
  begin
    TmPanel.Width := Max(S(220), FSettings.VInt('tm.w', S(420)));
    TmPanel.Align := alRight;
    TmSplit.Align := alRight;
    TmSplit.Width := S(5);
    TmSplit.Left := TmPanel.Left - 1;
    BtnTmPos.Icon := 'panel-bottom';
    BtnTmPos.Hint := _('Đưa bản đồ xuống dưới');
  end;
end;

procedure TMainForm.TmSaveState;
begin
  if TmPanel = nil then
    Exit;
  FSettings.SetVBool('tm.show', TmPanel.Visible);
  if TmPanel.Visible then
    if TmPanel.Align = alRight then
      FSettings.SetVInt('tm.w', TmPanel.Width)
    else
      FSettings.SetVInt('tm.h', TmPanel.Height);
  FSettings.SetVInt('tm.depth', CbTmDepth.ItemIndex + 1);
  FSettings.SetVInt('tm.color', CbTmColor.ItemIndex);
end;

procedure TMainForm.TmShow(AShow: Boolean);
begin
  TmPanel.Visible := AShow;
  TmSplit.Visible := AShow;
  if AShow then
  begin
    TmPlace;
    BtnMap.Kind := bkPrimary;
    TmSetRoot(Tm.Root);
  end
  else
    BtnMap.Kind := bkLight;
  BtnMap.Invalidate;
end;

procedure TMainForm.TmSetRoot(D: TDirNode);
begin
  if D = nil then
    D := FRoot;
  Tm.Root := D;
  if D = nil then
    LblTm.Caption := _('Bản đồ dung lượng')
  else
  begin
    if D.Parent = nil then
      LblTm.Caption := D.FullPath
    else
      LblTm.Caption := D.Name;
    LblTm.Caption := LblTm.Caption + '  ·  ' + FmtSize(D.TotalSize);
  end;
  LblTm.Hint := '';
  if D <> nil then
    LblTm.Hint := D.FullPath;
  LblTm.ShowHint := True;
  BtnTmUp.Enabled := (D <> nil) and (D.Parent <> nil);
  BtnTmHome.Enabled := (D <> nil) and (D <> FRoot);
end;

function IsUnderDir(X, D: TDirNode): Boolean;
begin
  while X <> nil do
  begin
    if X = D then
      Exit(True);
    X := X.Parent;
  end;
  Result := False;
end;

procedure TMainForm.TmDetach(D: TDirNode; KeepD: Boolean);
var
  target: TDirNode;
begin
  // D (hoặc các con của D khi KeepD) sắp bị giải phóng → bản đồ không được giữ con trỏ cũ
  if KeepD then
    target := D
  else
    target := D.Parent;
  if (Tm.Root <> nil) and IsUnderDir(Tm.Root, D) and not (KeepD and (Tm.Root = D)) then
    Tm.Root := target;
  if (Tm.Selected <> nil) and IsUnderDir(Tm.Selected, D) and not (KeepD and (Tm.Selected = D)) then
    Tm.Selected := nil;
  Tm.ModelChanged;
end;

function TMainForm.RevealDir(D: TDirNode; AFocus: Boolean): PVirtualNode;
var
  chain: array of TDirNode;
  n, c: PVirtualNode;
  x: TDirNode;
  i: Integer;
  pd: PNodeData;
begin
  Result := nil;
  if (D = nil) or (FRoot = nil) then
    Exit;
  chain := nil;
  x := D;
  while x <> nil do
  begin
    SetLength(chain, Length(chain) + 1);
    chain[High(chain)] := x;
    x := x.Parent;
  end;
  n := Tree.GetFirst;
  if n = nil then
    Exit;
  for i := High(chain) - 1 downto 0 do
  begin
    Tree.Expanded[n] := True;
    c := Tree.GetFirstChild(n);
    while c <> nil do
    begin
      pd := Tree.GetNodeData(c);
      if (pd^.Kind = nkDir) and (pd^.Dir = chain[i]) then
        Break;
      c := Tree.GetNextSibling(c);
    end;
    if c = nil then
      Break;
    n := c;
  end;
  Result := n;
  if AFocus then
  begin
    Tree.ClearSelection;
    Tree.Selected[n] := True;
    Tree.FocusedNode := n;
    Tree.ScrollIntoView(n, False);
  end;
end;

procedure TMainForm.TreeFocusChanged(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex);
var
  pd: PNodeData;
begin
  if (Node = nil) or SvcRebuilding then
    Exit;
  pd := Tree.GetNodeData(Node);
  if (pd = nil) or (pd^.Dir = nil) then
    Exit;
  UpdateCrumbs(pd^.Dir);
  if pd^.Kind = nkDir then
    NavRecord(pd^.Dir);
  if FTmLock or not TmPanel.Visible then
    Exit;
  // bản đồ theo nhánh đang chọn (file → thư mục chứa nó)
  Tm.Selected := nil;
  if (pd^.Kind = nkDir) and (pd^.Dir.DirCount + pd^.Dir.LiveFileCount > 0) then
    TmSetRoot(pd^.Dir)
  else
  begin
    if pd^.Kind = nkDir then
      Tm.Selected := pd^.Dir;
    if pd^.Dir.Parent <> nil then
      TmSetRoot(pd^.Dir.Parent)
    else
      TmSetRoot(pd^.Dir);
    if pd^.Kind = nkFile then
      TmSetRoot(pd^.Dir);
  end;
end;

procedure TMainForm.TmPick(D: TDirNode; Zoom: Boolean);
begin
  if D = nil then
    Exit;
  if Zoom then
  begin
    // bấm đúp: phóng vào thư mục
    RevealDir(D, True);
    TmSetRoot(D);
    Tm.Selected := nil;
  end
  else
  begin
    // bấm: chọn trong cây, bản đồ giữ nguyên
    FTmLock := True;
    try
      RevealDir(D, True);
    finally
      FTmLock := False;
    end;
    Tm.Selected := D;
  end;
end;

procedure TMainForm.TmContext(D: TDirNode; const ScreenPt: TPoint);
begin
  FTmLock := True;
  try
    if RevealDir(D, True) = nil then
      Exit;
  finally
    FTmLock := False;
  end;
  Tm.Selected := D;
  ShowContextMenu(Tree, ScreenPt);
end;

procedure TMainForm.LayoutTmBar(Sender: TObject);
var
  x, r, h, cw, dw: Integer;
begin
  h := S(28);
  x := S(4);
  BtnTmHome.SetBounds(x, S(3), h, h);
  Inc(x, h + S(4));
  BtnTmUp.SetBounds(x, S(3), h, h);
  Inc(x, h + S(8));
  r := TmBar.ClientWidth - S(4);
  BtnTmClose.SetBounds(r - h, S(3), h, h);
  Dec(r, h + S(4));
  BtnTmPos.SetBounds(r - h, S(3), h, h);
  Dec(r, h + S(8));
  cw := S(160);
  dw := S(86);
  // hẹp: bỏ ô màu trước, rồi đến tên thư mục
  CbTmColor.Visible := r - x >= cw + dw + S(120);
  if CbTmColor.Visible then
  begin
    CbTmColor.SetBounds(r - cw, S(4), cw, S(26));
    Dec(r, cw + S(4));
  end;
  CbTmDepth.SetBounds(r - dw, S(4), dw, S(26));
  Dec(r, dw + S(8));
  LblTm.Visible := r - x > S(30);
  LblTm.SetBounds(x, S(3), Max(S(20), r - x), h);
end;

procedure TMainForm.LayoutTreeBar(Sender: TObject);
var
  x, r, h, fw: Integer;
  narrow: Boolean;

  procedure PlaceRight(B: TTfaButton);
  begin
    B.IconOnly := narrow;
    if narrow then
      B.Width := h
    else
      B.FitWidth;
    B.SetBounds(r - B.Width, S(3), B.Width, h);
    Dec(r, B.Width + S(4));
  end;

begin
  if (BtnMap = nil) or (BtnBack = nil) then
    Exit;
  h := S(28);
  x := S(4);
  BtnBack.SetBounds(x, S(3), h, h);
  Inc(x, h + S(2));
  BtnFwd.SetBounds(x, S(3), h, h);
  Inc(x, h + S(2));
  BtnParent.SetBounds(x, S(3), h, h);
  Inc(x, h + S(8));
  r := TreeBar.ClientWidth - S(4);
  narrow := TreeBar.ClientWidth < S(900);
  PlaceRight(BtnMap);
  PlaceRight(BtnView);
  PlaceRight(BtnFilter);
  PlaceRight(BtnExpand);
  Dec(r, S(4));
  fw := S(220);
  if narrow then
    fw := S(150);
  LblFind.Canvas.Font.Assign(LblFind.Font);
  LblFind.Width := LblFind.Canvas.TextWidth(LblFind.Caption) + S(4);
  if LblFind.Caption <> '' then
  begin
    LblFind.SetBounds(r - LblFind.Width, S(9), LblFind.Width, S(18));
    Dec(r, LblFind.Width + S(4));
  end;
  EdFind.SetBounds(r - fw, S(4), fw, S(26));
  Dec(r, fw + S(8));
  Crumbs.SetBounds(x, S(3), Max(0, r - x), h);
end;

procedure TMainForm.BtnMapClick(Sender: TObject);
begin
  TmShow(not TmPanel.Visible);
  if TmPanel.Visible and (Tree.FocusedNode <> nil) then
    TreeFocusChanged(Tree, Tree.FocusedNode, 0);
end;

procedure TMainForm.BtnTmUpClick(Sender: TObject);
begin
  if (Tm.Root <> nil) and (Tm.Root.Parent <> nil) then
  begin
    FTmLock := True;
    try
      RevealDir(Tm.Root.Parent, True);
    finally
      FTmLock := False;
    end;
    Tm.Selected := Tm.Root;
    TmSetRoot(Tm.Root.Parent);
  end;
end;

procedure TMainForm.BtnTmHomeClick(Sender: TObject);
begin
  Tm.Selected := nil;
  TmSetRoot(FRoot);
end;

procedure TMainForm.BtnTmPosClick(Sender: TObject);
begin
  TmSaveState;
  if FSettings.VInt('tm.pos', 0) = 1 then
    FSettings.SetVInt('tm.pos', 0)
  else
    FSettings.SetVInt('tm.pos', 1);
  TmPlace;
end;

procedure TMainForm.BtnTmCloseClick(Sender: TObject);
begin
  TmShow(False);
end;

procedure TMainForm.CbTmChange(Sender: TObject);
begin
  Tm.Depth := CbTmDepth.ItemIndex + 1;
  Tm.Mode := TTmColorMode(CbTmColor.ItemIndex);
end;

{ ---------------- danh sách ---------------- }

procedure TMainForm.ListInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
  var InitialStates: TVirtualNodeInitStates);
var
  d: PNodeData;
begin
  d := Sender.GetNodeData(Node);
  d^.Idx := Node^.Index;
  d^.Kind := nkFile;
  d^.Dir := nil;
  if (RefsOf(Sender) <> nil) and (d^.Idx < Length(RefsOf(Sender)^)) then
    d^.Dir := RefsOf(Sender)^[d^.Idx].Dir
  else if (Sender = LvDenied) and (d^.Idx < FDenied.Count) then
  begin
    d^.Kind := nkDir;
    d^.Dir := TDirNode(FDenied.Objects[d^.Idx]);
  end
  else if (Sender = LvUnits) and (d^.Idx < Length(FUnits)) then
  begin
    d^.Kind := nkDir;
    d^.Dir := FUnits[d^.Idx].Dir;   // nil: dòng "Phần còn lại" / không tìm thấy
  end;
end;

procedure TMainForm.ListGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  d: PNodeData;
  i, k: Integer;
  s: string;
begin
  d := Sender.GetNodeData(Node);
  i := d^.Idx;
  CellText := '';
  if RefsOf(Sender) <> nil then
  begin
    if i >= Length(RefsOf(Sender)^) then
      Exit;
    with RefsOf(Sender)^[i], Dir.Files[Idx] do
      case Column of
        0: CellText := Name;
        1: CellText := FmtSizeUi(Size);
        2: CellText := FmtSizeUi(Alloc);
        3: CellText := FmtDate(MTime);
        4: CellText := Dir.FullPath;
        5: CellText := AttrLetters(Attr);
      end;
  end
  else if Sender = LvTypes then
  begin
    if i >= Length(FTypes) then
      Exit;
    case Column of
      0: CellText := FTypes[i].Caption;
      1: CellText := FTypes[i].Category;
      2: CellText := FmtInt(FTypes[i].Count);
      3: CellText := FmtSizeUi(FTypes[i].Size);
      4: CellText := FmtPct(FTypes[i].Pct);
    end;
  end
  else if Sender = LvAges then
  begin
    if i >= Length(FAges) then
      Exit;
    case Column of
      0: CellText := FAges[i].Caption;
      1: CellText := FmtInt(FAges[i].Count);
      2: CellText := FmtSizeUi(FAges[i].Size);
      3: CellText := FmtPct(FAges[i].Pct);
    end;
  end
  else if Sender = LvUnits then
  begin
    if i >= Length(FUnits) then
      Exit;
    with FUnits[i] do
      case Column of
        0:
          if IsRest then
            CellText := _('Phần còn lại (không thuộc nhóm dữ liệu nào)')
          else if Missing then
            CellText := UnitLabel(FUnits[i]) + _('  (không tìm thấy ') + Name + ')'
          else if Denied > 0 then
            CellText := UnitLabel(FUnits[i]) + Format(_('  (%s thư mục không đọc được)'), [FmtInt(Denied)])
          else
          begin
            if Title <> '' then
              CellText := Title + '   ·   ' + Name
            else
              CellText := Name;
            if Net and (NetExcl <> '') then
              CellText := CellText + _('   (đã trừ: ') + NetExcl + ')'
            else if Nested and not Net and (ParentLabel <> '') then
              CellText := CellText + _('   (nằm trong ') + ParentLabel + ')';
          end;
        1: if not Missing then CellText := FmtSizeUi(Size);
        2: if not Missing then CellText := FmtPct(Pct);
        3: if not Missing then CellText := FmtInt(Files);
        4: if not Missing then CellText := FmtInt(Dirs);
        5: if OldSize > 0 then CellText := FmtSizeUi(OldSize);
        6: CellText := FmtDate(MTime);
        7: CellText := Group;
        8: if HasDelta then CellText := FmtSizeDelta(Delta) else if (FPrevSnap <> '') and not Missing then CellText := _('mới');
        9: if not Missing then CellText := CostText(Size, True);
      end;
  end
  else if Sender = LvDenied then
  begin
    if i >= FDenied.Count then
      Exit;
    s := FDenied[i];
    k := Pos(#9, s);
    if Column = 0 then
      CellText := Copy(s, 1, k - 1)
    else
      CellText := Copy(s, k + 1, MaxInt);
  end;
end;

procedure TMainForm.ListGetImage(Sender: TBaseVirtualTree; Node: PVirtualNode; Kind: TVTImageKind;
  Column: TColumnIndex; var Ghosted: Boolean; var ImageIndex: Integer);
begin
  if (Column <> 0) or not (Kind in [ikNormal, ikSelected]) then
    Exit;
  if RefsOf(Sender) <> nil then
    ImageIndex := imFile
  else if Sender = LvDenied then
    ImageIndex := imDenied
  else if (Sender = LvUnits) and (PNodeData(Sender.GetNodeData(Node))^.Idx < Length(FUnits)) then
    with FUnits[PNodeData(Sender.GetNodeData(Node))^.Idx] do
      if Missing or (Denied > 0) then
        ImageIndex := imDenied
      else
        ImageIndex := imFolder;
end;

procedure TMainForm.ListCompare(Sender: TBaseVirtualTree; Node1, Node2: PVirtualNode; Column: TColumnIndex;
  var Result: Integer);
var
  a, b: Integer;
  fa, fb: PFileItem;
  refs: PFileRefArray;
begin
  a := PNodeData(Sender.GetNodeData(Node1))^.Idx;
  b := PNodeData(Sender.GetNodeData(Node2))^.Idx;
  Result := 0;
  if RefsOf(Sender) <> nil then
  begin
    refs := RefsOf(Sender);
    fa := @refs^[a].Dir.Files[refs^[a].Idx];
    fb := @refs^[b].Dir.Files[refs^[b].Idx];
    case Column of
      0: Result := UTF8CompareText(fa^.Name, fb^.Name);
      1: Result := CmpI64(fa^.Size, fb^.Size);
      2: Result := CmpI64(fa^.Alloc, fb^.Alloc);
      3: Result := CmpDbl(fa^.MTime, fb^.MTime);
      4: Result := UTF8CompareText(refs^[a].Dir.FullPath, refs^[b].Dir.FullPath);
      5: Result := CompareStr(AttrLetters(fa^.Attr), AttrLetters(fb^.Attr));
    end;
  end
  else if Sender = LvTypes then
    case Column of
      0: Result := CompareText(FTypes[a].Key, FTypes[b].Key);
      1: Result := UTF8CompareText(FTypes[a].Category, FTypes[b].Category);
      2: Result := CmpI64(FTypes[a].Count, FTypes[b].Count);
      3, 4: Result := CmpI64(FTypes[a].Size, FTypes[b].Size);
    end
  else if Sender = LvAges then
    case Column of
      0: Result := a - b;
      1: Result := CmpI64(FAges[a].Count, FAges[b].Count);
      2, 3: Result := CmpI64(FAges[a].Size, FAges[b].Size);
    end
  else if Sender = LvUnits then
  begin
    // "Phần còn lại" luôn ở cuối
    if FUnits[a].IsRest <> FUnits[b].IsRest then
    begin
      if FUnits[a].IsRest then Result := 1 else Result := -1;
      if TLazVirtualStringTree(Sender).Header.SortDirection = sdDescending then
        Result := -Result;
      Exit;
    end;
    case Column of
      0: Result := UTF8CompareText(UnitLabel(FUnits[a]), UnitLabel(FUnits[b]));
      1, 2: Result := CmpI64(FUnits[a].Size, FUnits[b].Size);
      3: Result := CmpI64(FUnits[a].Files, FUnits[b].Files);
      4: Result := CmpI64(FUnits[a].Dirs, FUnits[b].Dirs);
      5: Result := CmpI64(FUnits[a].OldSize, FUnits[b].OldSize);
      6: Result := CmpDbl(FUnits[a].MTime, FUnits[b].MTime);
      7: Result := UTF8CompareText(FUnits[a].Group, FUnits[b].Group);
      8: Result := CmpI64(FUnits[a].Delta, FUnits[b].Delta);
    end;
  end
  else if Sender = LvDenied then
    Result := UTF8CompareText(FDenied[a], FDenied[b]);
end;

procedure TMainForm.ListBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
var
  i: Integer;
begin
  if CellPaintMode <> cpmPaint then
    Exit;
  i := PNodeData(Sender.GetNodeData(Node))^.Idx;
  if (Sender = LvUnits) and (Column = 2) and (i < Length(FUnits)) then
  begin
    if FUnits[i].IsRest then
      DrawBar(TargetCanvas, CellRect, FUnits[i].Pct, HexToColor('#94A3B8'), S(58))
    else if not FUnits[i].Missing then
      DrawBar(TargetCanvas, CellRect, FUnits[i].Pct, ClrPrimary, S(58));
  end
  else if (Sender = LvTypes) and (Column = 4) and (i < Length(FTypes)) then
    DrawBar(TargetCanvas, CellRect, FTypes[i].Pct, ClrPrimary, S(58))
  else if (Sender = LvAges) and (Column = 3) and (i < Length(FAges)) then
  begin
    if i >= 4 then
      DrawBar(TargetCanvas, CellRect, FAges[i].Pct, ClrWarn, S(58))
    else
      DrawBar(TargetCanvas, CellRect, FAges[i].Pct, HexToColor('#10B981'), S(58));
  end;
end;

{ ---------------- chọn & menu ---------------- }

function TMainForm.GatherSelection(Src: TBaseVirtualTree; Focus: PVirtualNode): TSelItems;
var
  nodes: TNodeArray;
  i, n: Integer;
  d: PNodeData;
begin
  Result := nil;
  if (Src <> Tree) and (RefsOf(Src) = nil) and (Src <> LvDenied) and (Src <> LvUnits) then
    Exit;
  nodes := Src.GetSortedSelection(True);
  if (Length(nodes) = 0) and (Focus <> nil) then
  begin
    SetLength(nodes, 1);
    nodes[0] := Focus;
  end;
  n := 0;
  SetLength(Result, Length(nodes));
  for i := 0 to High(nodes) do
  begin
    d := Src.GetNodeData(nodes[i]);
    if (d = nil) or (d^.Dir = nil) then
      Continue;
    if RefsOf(Src) <> nil then
    begin
      Result[n].Kind := nkFile;
      Result[n].Dir := RefsOf(Src)^[d^.Idx].Dir;
      Result[n].Idx := RefsOf(Src)^[d^.Idx].Idx;
    end
    else
    begin
      Result[n].Kind := d^.Kind;
      Result[n].Dir := d^.Dir;
      Result[n].Idx := d^.Idx;
    end;
    if Result[n].Kind = nkFile then
      Result[n].Path := Result[n].Dir.FilePath(Result[n].Idx)
    else
      Result[n].Path := Result[n].Dir.FullPath;
    Inc(n);
  end;
  SetLength(Result, n);
end;

procedure TMainForm.ShowContextMenu(Src: TBaseVirtualTree; const ScreenPt: TPoint);
var
  items: TSelItems;
  spec: TMenuSpecArray;
  paths: TStringList;
  i: Integer;
  oneDir, hasRoot, anyFile, allDirs, useSub: Boolean;
  cap: string;
  r: TShellMenuResult;
begin
  items := GatherSelection(Src, Src.FocusedNode);
  if Length(items) = 0 then
    Exit;
  oneDir := (Length(items) = 1) and (items[0].Kind = nkDir);
  hasRoot := False;
  anyFile := False;
  allDirs := True;
  for i := 0 to High(items) do
  begin
    if items[i].Kind <> nkDir then
      allDirs := False;
    if (items[i].Kind = nkDir) and (items[i].Dir.Parent = nil) then
      hasRoot := True;
    if items[i].Kind = nkFile then
      anyFile := True;
  end;
  spec := nil;
  // menu Windows đang bật → gom lệnh tFolderAudit vào menu con "tFolderAudit ▸" cho gọn (giống TreeSize)
  useSub := ChkShell.Checked and not FCompactMenu {$IFNDEF WINDOWS} and False {$ENDIF};
  if FCompactMenu then
    AddSubBegin(spec, 't F o l d e r A u d i t', 'hard-drive');
  if Length(items) = 1 then
  begin
    if oneDir then
      AddSpec(spec, cmOpen, _('Mở thư mục'), 'folder-open', 'D', True, True)
    else
      AddSpec(spec, cmOpen, _('Mở file'), 'external-link', 'D', True, True);
    AddSpec(spec, cmReveal, _('Hiện trong Explorer'), 'folder-search');
  end;
  AddSpec(spec, cmCopyPath, _('Sao chép đường dẫn'), 'copy');
  AddSep(spec);
  if Length(items) >= 1 then
    AddSpec(spec, cmRescan, _('Quét lại nhánh này') + #9 + 'Shift+F5', 'refresh-cw', 'D', FRescanJob = nil);
  if oneDir and (Src = Tree) and (items[0].Dir.DirCount > 0) then
  begin
    AddSubBegin(spec, _('Mở rộng'), 'chevrons-up-down');
    AddSpec(spec, cmExpand1, _('1 cấp'), '');
    AddSpec(spec, cmExpand2, _('2 cấp'), '');
    AddSpec(spec, cmExpand3, _('3 cấp'), '');
    AddSpec(spec, cmExpandAll, _('Tất cả'), '');
    AddSep(spec);
    AddSpec(spec, cmCollapse, _('Thu gọn'), '');
    AddSubEnd(spec);
  end;
  if useSub then
    AddSubBegin(spec, AppName, 'hard-drive')
  else
    AddSep(spec);
  if oneDir then
  begin
    AddSpec(spec, cmScanHere, _('Quét thư mục này (làm gốc)'), 'scan-search');
    AddSpec(spec, cmReport, _('Xuất báo cáo thư mục này…'), 'file-down');
    AddSpec(spec, cmTreeTxt, _('Xuất sơ đồ cây thư mục…'), 'list-tree');
    AddSpec(spec, cmAccessCheck, _('Kiểm tra truy cập…'), 'user-search');
    AddSpec(spec, cmGrowthHere, _('Tăng trưởng gần đây…'), 'trending-up');
    // thư mục rác / cache (Temp, node_modules, .ollama, Zalo…) → dọn an toàn bằng tCleanKit (tKit Link)
    if CleanKitPageFor(items[0].Path) <> '' then
      AddSpec(spec, cmCleanKit, _('Dọn bằng tCleanKit…'), 'eraser');
    if (items[0].Dir.Parent <> nil) and (Src = Tree) then
    begin
      AddSpec(spec, cmUnitAdd, _('Đặt làm nhóm dữ liệu'), 'building-2');
      if items[0].Dir.DirCount > 0 then
        AddSpec(spec, cmUnitChildren, _('Đặt các thư mục con làm nhóm dữ liệu'), 'network');
    end;
    AddSep(spec);
  end;
  if Src <> LvDenied then
  begin
    AddSpec(spec, cmExclTemp, _('Loại khỏi kết quả (lần quét này)'), 'eye-off', 'D', not hasRoot);
    if allDirs then
    begin
      if Length(items) = 1 then
        cap := Format(_('Luôn bỏ qua thư mục tên "%s" khi quét…'), [items[0].Dir.Name])
      else
        cap := _('Luôn bỏ qua các thư mục cùng tên này khi quét…');
      AddSpec(spec, cmExclAlways, cap, 'ban', 'D', not hasRoot);
    end;
    AddSep(spec);
  end;
  {$IFDEF WINDOWS}
  if oneDir then
  begin
    AddSpec(spec, cmCmd, _('Mở CMD tại đây'), 'terminal');
    AddSpec(spec, cmPowerShell, _('Mở PowerShell tại đây'), 'square-terminal');
    AddSep(spec);
  end;
  {$ENDIF}
  if Src <> LvDenied then
  begin
    AddSpec(spec, cmRecycle, _('Xoá vào Thùng rác') + #9 + 'Del', 'trash-2', 'D', not hasRoot);
    AddSpec(spec, cmDelete, _('Xoá vĩnh viễn…') + #9 + 'Shift+Del', 'trash-2', 'R', not hasRoot);
  end;
  if useSub then
    AddSubEnd(spec);
  if FCompactMenu then
    AddSubEnd(spec);
  if anyFile then; // (để dành: mục riêng cho file)
  paths := TStringList.Create;
  try
    for i := 0 to High(items) do
      paths.Add(items[i].Path);
    FMenuSource := Src;
    FMenuItems := items;
    r := ShowItemMenu(Handle, paths, ScreenPt, spec, ChkShell.Checked, GetKeyState(VK_SHIFT) < 0, @MenuPicked);
    case r.Kind of
      smCustom: MenuPicked(r.Id);
      smShell:
        begin
          // lệnh của Windows (xoá, cắt, đổi tên…) – kiểm tra lại các mục sau ít giây
          FPendingCheck.Assign(paths);
          FCheckRounds := 0;
          CheckTimer.Enabled := True;
        end;
    end;
  finally
    paths.Free;
  end;
end;

procedure TMainForm.MenuPicked(Id: Integer);
begin
  RunCommand(Id, FMenuItems);
end;

procedure TMainForm.RunCommand(Id: Integer; const Items: TSelItems);
var
  s: string;
  i: Integer;
begin
  if Length(Items) = 0 then
    Exit;
  case Id of
    cmOpen: ShellOpen(Items[0].Path);
    cmReveal: RevealInExplorer(Items[0].Path);
    cmCopyPath:
      begin
        s := '';
        for i := 0 to High(Items) do
        begin
          if i > 0 then
            s := s + LineEnding;
          s := s + Items[i].Path;
        end;
        Clipboard.AsText := s;
        LblStatus.Caption := _('Đã sao chép đường dẫn.');
      end;
    cmScanHere: StartScan(Items[0].Path);
    cmRescan: RescanBranch(Items[0].Dir);
    cmReport: ReportFor(Items[0].Dir);
    cmTreeTxt: ShowTreeTextDialog(Self, Items[0].Dir, FInfo.ScanEnd);
    cmCleanKit: OpenCleanKit(CleanKitPageFor(Items[0].Path));
    cmAccessCheck:
      begin
        ShowPage(TsAccess);
        AccessPanel.SetTarget('', Items[0].Path, False);
      end;
    cmGrowthHere:
      begin
        ShowPage(TsGrowth);
        GrowthPanel.SetPath(Items[0].Path, True);
      end;
    cmCmd: OpenConsoleAt(Items[0].Path, False);
    cmPowerShell: OpenConsoleAt(Items[0].Path, True);
    cmRecycle: DeleteItems(Items, False);
    cmDelete: DeleteItems(Items, True);
    cmProps: ShowProperties(Items[0].Path, Handle);
    cmUnitAdd: AddUnit(Items[0].Dir, False);
    cmUnitChildren: AddUnit(Items[0].Dir, True);
    cmExclTemp: ExcludeItems(Items, False);
    cmExclAlways: ExcludeItems(Items, True);
    cmExpand1, cmExpand2, cmExpand3, cmExpandAll, cmCollapse:
      if FMenuSource = Tree then
      begin
        case Id of
          cmExpand1: i := 1;
          cmExpand2: i := 2;
          cmExpand3: i := 3;
          cmExpandAll: i := 99;
        else
          i := 0;
        end;
        ExpandToLevel(i, Tree.FocusedNode);
      end;
  end;
end;

procedure TMainForm.AnyMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  t: TBaseVirtualTree;
  n: PVirtualNode;
begin
  if Button <> mbRight then
    Exit;
  t := TBaseVirtualTree(Sender);
  n := t.GetNodeAt(X, Y);
  if n = nil then
    Exit;
  if not t.Selected[n] then
  begin
    t.ClearSelection;
    t.Selected[n] := True;
  end;
  t.FocusedNode := n;
  ShowContextMenu(t, t.ClientToScreen(Point(X, Y)));
end;

procedure TMainForm.AnyKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  t: TBaseVirtualTree;
  items: TSelItems;
  r: TRect;
  p: TPoint;
begin
  t := TBaseVirtualTree(Sender);
  case Key of
    VK_DELETE:
      begin
        items := GatherSelection(t, t.FocusedNode);
        if (Length(items) > 0) and (t <> LvDenied) then
          DeleteItems(items, ssShift in Shift);
        Key := 0;
      end;
    VK_RETURN:
      begin
        items := GatherSelection(t, t.FocusedNode);
        if Length(items) > 0 then
          RunCommand(cmOpen, items);
        Key := 0;
      end;
    VK_APPS, VK_F10:
      if (Key = VK_APPS) or (ssShift in Shift) then
      begin
        if t.FocusedNode <> nil then
        begin
          r := t.GetDisplayRect(t.FocusedNode, 0, True);
          p := t.ClientToScreen(Point(r.Left + S(20), r.Bottom));
        end
        else
          p := t.ClientToScreen(Point(S(40), S(40)));
        ShowContextMenu(t, p);
        Key := 0;
      end;
    VK_BACK:
      if t = Tree then
      begin
        BtnParentClick(nil);
        Key := 0;
      end;
    VK_C:
      if ssCtrl in Shift then
      begin
        items := GatherSelection(t, t.FocusedNode);
        RunCommand(cmCopyPath, items);
        Key := 0;
      end;
  end;
end;

procedure TMainForm.AnyDblClick(Sender: TObject);
var
  t: TBaseVirtualTree;
  items: TSelItems;
begin
  t := TBaseVirtualTree(Sender);
  if (t = Tree) then
  begin
    // thư mục: mở/đóng nhánh (mặc định); file: mở file
    items := GatherSelection(t, t.FocusedNode);
    if (Length(items) = 1) and (items[0].Kind = nkFile) then
      ShellOpen(items[0].Path);
  end
  else if (t = LvFiles) or (t = LvFind) or (t = LvDenied) then
  begin
    items := GatherSelection(t, t.FocusedNode);
    if Length(items) = 1 then
      RevealInExplorer(items[0].Path);
  end;
end;

{ ---------------- xoá & cập nhật ---------------- }

procedure TMainForm.DeleteItems(const Items: TSelItems; Permanent: Boolean);
var
  i: Integer;
  total: Int64;
  nf, nd: Integer;
  msg: string;
  paths: TStringList;
  net, ok: Boolean;
begin
  if (Length(Items) = 0) or (FJob <> nil) or (FRescanJob <> nil) or ModelLocked then
    Exit;
  total := 0;
  nf := 0;
  nd := 0;
  for i := 0 to High(Items) do
  begin
    if (Items[i].Kind = nkDir) and (Items[i].Dir.Parent = nil) then
    begin
      MessageDlg(AppName, _('Không xoá thư mục gốc đang quét.'), mtInformation, [mbOK], 0);
      Exit;
    end;
    if Items[i].Kind = nkFile then
    begin
      Inc(total, Items[i].Dir.Files[Items[i].Idx].Size);
      Inc(nf);
    end
    else
    begin
      Inc(total, Items[i].Dir.TotalSize);
      Inc(nd);
    end;
  end;
  net := IsNetworkPath(Items[0].Path);
  if Length(Items) = 1 then
    msg := Items[0].Path
  else
  begin
    // liệt kê tối đa 12 mục để kiểm tra trước khi xoá
    if nd = 0 then
      msg := Format(_('%d file:'), [nf])
    else if nf = 0 then
      msg := Format(_('%d thư mục:'), [nd])
    else
      msg := Format(_('%d thư mục, %d file:'), [nd, nf]);
    for i := 0 to Min(High(Items), 11) do
      msg := msg + LineEnding + '  • ' + Items[i].Path;
    if Length(Items) > 12 then
      msg := msg + LineEnding + '  ' + Format(_('… và %d mục khác'), [Length(Items) - 12]);
  end;
  msg := msg + LineEnding + _('Dung lượng: ') + FmtSize(total);
  if Permanent then
  begin
    if QuestionDlg(_('Xoá vĩnh viễn'), _('XOÁ VĨNH VIỄN (không vào Thùng rác, không khôi phục được):') + LineEnding +
      LineEnding + msg, mtWarning, [mrYes, _('Xoá vĩnh viễn'), mrCancel, _('Huỷ'), 'IsDefault'], 0) <> mrYes then
      Exit;
  end
  else
  begin
    if net then
      msg := msg + LineEnding + LineEnding + _('Lưu ý: ổ mạng không có Thùng rác – Windows sẽ hỏi xoá vĩnh viễn.');
    if QuestionDlg(_('Xoá vào Thùng rác'), _('Chuyển vào Thùng rác:') + LineEnding + LineEnding + msg, mtConfirmation,
      [mrYes, _('Xoá vào Thùng rác'), mrCancel, _('Huỷ'), 'IsDefault'], 0) <> mrYes then
      Exit;
  end;
  paths := TStringList.Create;
  try
    for i := 0 to High(Items) do
      paths.Add(Items[i].Path);
    Screen.Cursor := crHourGlass;
    try
      ok := DeletePaths(paths, not Permanent, Handle);
    finally
      Screen.Cursor := crDefault;
    end;
    RemoveMissing(paths);
    {$IFNDEF WINDOWS}
    // Windows tự báo lỗi trong hộp thoại của Explorer; Linux / macOS phải tự báo (VD ổ không có Thùng rác)
    if not ok then
    begin
      nf := 0;
      for i := 0 to paths.Count - 1 do
        if PathExists(paths[i]) then
          Inc(nf);
      if nf > 0 then
        MessageDlg(AppName, Format(_('Không xoá được %d mục (không có quyền, đang được dùng, hoặc ổ này không có Thùng rác – thử Xoá vĩnh viễn).'),
          [nf]), mtWarning, [mbOK], 0);
    end;
    {$ENDIF}
  finally
    paths.Free;
  end;
end;

function TMainForm.FindByPath(const P: string; out D: TDirNode; out Idx: Integer): Boolean;
var
  base, rel: string;
  parts: TStringArray;
  i, j: Integer;
  cur: TDirNode;
  found: Boolean;
begin
  Result := False;
  D := nil;
  Idx := -1;
  if FRoot = nil then
    Exit;
  base := IncludeTrailingPathDelimiter(FRoot.FullPath);
  if SameText(ExcludeTrailingPathDelimiter(P), ExcludeTrailingPathDelimiter(FRoot.FullPath)) then
  begin
    D := FRoot;
    Exit(True);
  end;
  if not SameText(Copy(P, 1, Length(base)), base) then
    Exit;
  rel := ExcludeTrailingPathDelimiter(Copy(P, Length(base) + 1, MaxInt));
  parts := rel.Split([PathDelim]);
  cur := FRoot;
  for i := 0 to High(parts) do
  begin
    found := False;
    for j := 0 to cur.DirCount - 1 do
      if SameText(cur.Dirs[j].Name, parts[i]) then
      begin
        cur := cur.Dirs[j];
        found := True;
        Break;
      end;
    if found then
      Continue;
    if i = High(parts) then
      for j := 0 to cur.FileCount - 1 do
        if (not cur.Files[j].Deleted) and SameText(cur.Files[j].Name, parts[i]) then
        begin
          D := cur;
          Idx := j;
          Exit(True);
        end;
    Exit(False);
  end;
  D := cur;
  Result := True;
end;

function TMainForm.FindVNode(D: TDirNode): PVirtualNode;
var
  n: PVirtualNode;
  pd: PNodeData;
begin
  n := Tree.GetFirstNoInit;
  while n <> nil do
  begin
    if vsInitialized in n^.States then
    begin
      pd := Tree.GetNodeData(n);
      if (pd^.Kind = nkDir) and (pd^.Dir = D) then
        Exit(n);
    end;
    n := Tree.GetNextNoInit(n);
  end;
  Result := nil;
end;

procedure TMainForm.RemoveTreeNodesFor(Kind: TNodeKind; D: TDirNode; Idx: Integer);
var
  n, nx: PVirtualNode;
  pd: PNodeData;
begin
  n := Tree.GetFirstNoInit;
  while n <> nil do
  begin
    nx := Tree.GetNextNoInit(n);
    if vsInitialized in n^.States then
    begin
      pd := Tree.GetNodeData(n);
      if (pd^.Kind = Kind) and (pd^.Dir = D) and ((Kind = nkDir) or (pd^.Idx = Idx)) then
      begin
        nx := Tree.GetNextSiblingNoInit(n);
        if nx = nil then
          nx := Tree.GetNextNoInit(n^.Parent);
        Tree.DeleteNode(n);
        Exit;
      end;
    end;
    n := nx;
  end;
end;

procedure TMainForm.RemoveMissing(Paths: TStrings);
var
  removed: Integer;
begin
  removed := RemoveFromResult(Paths, True);
  if removed > 0 then
    LblStatus.Caption := Format(_('Đã xoá %d mục khỏi kết quả.'), [removed]);
end;

{ bỏ các đường dẫn khỏi kết quả (cây, bản đồ, tổng) – OnlyMissing: chỉ những mục không còn trên đĩa }
function TMainForm.RemoveFromResult(Paths: TStrings; OnlyMissing: Boolean): Integer;
var
  i, idx: Integer;
  d: TDirNode;
begin
  Result := 0;
  if ModelLocked(True) then
    Exit;   // đang xử lý trùng lặp – không giải phóng nút giữa chừng
  ClearLists; // danh sách giữ tham chiếu tới file/thư mục – xoá trước khi giải phóng
  Tree.BeginUpdate;
  try
    for i := 0 to Paths.Count - 1 do
    begin
      if OnlyMissing and PathExists(Paths[i]) then
        Continue;
      if not FindByPath(Paths[i], d, idx) then
        Continue;
      if idx >= 0 then
      begin
        RemoveTreeNodesFor(nkFile, d, idx);
        d.MarkFileDeleted(idx);
        Inc(Result);
      end
      else if d.Parent <> nil then
      begin
        RemoveTreeNodesFor(nkDir, d, -1);
        if DupPanel <> nil then
          DupPanel.Reset;
        if TypePanel <> nil then
          TypePanel.Reset;
        if SecPanel <> nil then
          SecPanel.Reset;
        if OwnerPanel <> nil then
          OwnerPanel.Reset;   // luồng đọc chủ sở hữu đang duyệt cây → huỷ & chờ
        TmDetach(d, False);
        d.Parent.RemoveChildDir(d);
        Inc(Result);
      end;
    end;
  finally
    Tree.EndUpdate;
  end;
  Tm.ModelChanged;
  TmSetRoot(Tm.Root);
  RefreshDerived;
  UpdateSummary;
  UpdateDrive(CbPath.Text);
  Tree.Invalidate;
end;

{ Loại khỏi kết quả: chỉ ẩn trong lần quét này (KHÔNG đụng tới file trên đĩa).
  Always = thêm tên thư mục vào danh sách luôn bỏ qua khi quét (sửa ở Hiển thị › Thư mục luôn bỏ qua). }
procedure TMainForm.ExcludeItems(const Items: TSelItems; Always: Boolean);
var
  paths, names: TStringList;
  i, n: Integer;
  cur, msg: string;
begin
  if (Length(Items) = 0) or (FJob <> nil) or (FRescanJob <> nil) or ModelLocked then
    Exit;
  paths := TStringList.Create;
  names := TStringList.Create;
  try
    names.CaseSensitive := False;
    for i := 0 to High(Items) do
    begin
      if (Items[i].Kind = nkDir) and (Items[i].Dir.Parent = nil) then
        Continue; // không loại thư mục gốc
      paths.Add(Items[i].Path);
      if Always and (Items[i].Kind = nkDir) and (names.IndexOf(Items[i].Dir.Name) < 0) then
        names.Add(Items[i].Dir.Name);
    end;
    if paths.Count = 0 then
      Exit;
    if Always then
    begin
      msg := _('Các lần quét sau sẽ luôn bỏ qua mọi thư mục có tên:') + LineEnding + LineEnding;
      for i := 0 to names.Count - 1 do
        msg := msg + '  • ' + names[i] + LineEnding;
      msg := msg + LineEnding + _('Bỏ lại ở nút Hiển thị › Thư mục luôn bỏ qua khi quét.');
      if MessageDlg(AppName, msg, mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
        Exit;
      cur := FSettings.Excludes;
      for i := 0 to names.Count - 1 do
        if Pos(';' + LowerCase(names[i]) + ';', ';' + LowerCase(cur) + ';') = 0 then
        begin
          if cur <> '' then
            cur := cur + ';';
          cur := cur + names[i];
        end;
      FSettings.Excludes := cur;
      FSettings.Save;
    end;
    n := RemoveFromResult(paths, False);
    Inc(FExclCount, n);
    UpdateExclLabel;
    if Always then
      LblStatus.Caption := Format(_('Đã loại %d mục; thêm vào danh sách luôn bỏ qua khi quét.'), [n])
    else
      LblStatus.Caption := Format(_('Đã loại %d mục khỏi kết quả (file trên đĩa không bị đụng tới).'), [n]);
  finally
    names.Free;
    paths.Free;
  end;
end;

procedure TMainForm.UpdateExclLabel;
begin
  if LblExcl = nil then
    Exit;
  LblExcl.Visible := FExclCount > 0;
  if FExclCount > 0 then
    LblExcl.Caption := Format(_('Đang loại %d mục · Quét lại'), [FExclCount]);
  LayoutStatus(nil);
end;

procedure TMainForm.LblExclClick(Sender: TObject);
begin
  if (FRoot <> nil) and (FJob = nil) and (FRescanJob = nil) then
    StartScan(RootScanSpec);
end;

procedure TMainForm.EditExcludes;
var
  v: string;
begin
  v := FSettings.Excludes;
  if not InputQuery(AppName, _('Tên thư mục luôn bỏ qua khi quét, ngăn cách bằng dấu ; (có thể dùng * ?, VD: node_modules;.git;*.tmp)'), v) then
    Exit;
  FSettings.Excludes := Trim(v);
  FSettings.Save;
  LblStatus.Caption := _('Đã lưu. Áp dụng từ lần quét sau (F5).');
end;

procedure TMainForm.CheckTimerTick(Sender: TObject);
var
  i: Integer;
  missing: Boolean;
begin
  if ModelLocked(True) then
    Exit;   // đang xử lý trùng lặp → kiểm tra ở nhịp sau
  Inc(FCheckRounds);
  missing := False;
  for i := 0 to FPendingCheck.Count - 1 do
    if not PathExists(FPendingCheck[i]) then
      missing := True;
  if missing then
    RemoveMissing(FPendingCheck);
  if missing or (FCheckRounds >= 8) then
  begin
    CheckTimer.Enabled := False;
    FPendingCheck.Clear;
  end;
end;

{ ---------------- quét lại một nhánh ---------------- }

procedure TMainForm.RescanBranch(D: TDirNode);
var
  opt: TScanOptions;
begin
  if (FJob <> nil) or (FRescanJob <> nil) or (D = nil) or ModelLocked then
    Exit;
  if D.Parent = nil then
  begin
    FScanSetPending := FScanSet;
    StartScan(RootScanSpec);
    Exit;
  end;
  opt := DefaultScanOptions;
  opt.Threads := FSettings.Threads;
  opt.Excludes := FSettings.Excludes;
  FRescanTarget := D;
  FRescanJob := TScanJob.Create(D.FullPath, opt);
  FRescanJob.Start;
  SetBusy(True);
  Timer.Enabled := True;
end;

procedure TMainForm.RescanFinished;
var
  vn: PVirtualNode;
  src: TDirNode;
  cnt: Cardinal;
begin
  if FRescanJob.Cancelled then
  begin
    // đã dừng giữa chừng → giữ số liệu cũ của nhánh, không thay bằng dữ liệu dở
    LblStatus.Caption := Format(_('Đã dừng quét lại %s – giữ số liệu cũ.'), [FRescanTarget.FullPath]);
    FreeAndNil(FRescanJob);
    FRescanTarget := nil;
    SetBusy(False);
    StartPendingTimer;
    Exit;
  end;
  ClearLists;
  vn := FindVNode(FRescanTarget);
  if vn <> nil then
    Tree.DeleteChildren(vn, True);
  src := FRescanJob.Root;
  if DupPanel <> nil then
    DupPanel.Reset;
  if TypePanel <> nil then
    TypePanel.Reset;
  if SecPanel <> nil then
    SecPanel.Reset;
  if OwnerPanel <> nil then
    OwnerPanel.Reset;   // luồng đọc chủ sở hữu đang duyệt cây → huỷ & chờ
  TmDetach(FRescanTarget, True);
  FRescanTarget.TakeContentFrom(src);
  Tm.ModelChanged;
  TmSetRoot(Tm.Root);
  FreeAndNil(FRescanJob);
  if vn <> nil then
  begin
    cnt := FRescanTarget.DirCount;
    if ChkFiles.Checked then
      Inc(cnt, FRescanTarget.LiveFileCount);
    Tree.ChildCount[vn] := cnt;
    Tree.Expanded[vn] := True;
    Tree.Sort(vn, Tree.Header.SortColumn, Tree.Header.SortDirection);
  end;
  SetBusy(False);
  RefreshDerived;
  UpdateSummary;
  Tree.Invalidate;
  LblStatus.Caption := _('Đã quét lại ') + FRescanTarget.FullPath + ' – ' + FmtSize(FRescanTarget.TotalSize);
  FRescanTarget := nil;
  StartPendingTimer;   // lệnh từ Explorer chờ lần quét lại này xong
end;

{ đang dời / xoá file ở thẻ Trùng lặp (chạy trên luồng giao diện) → không đổi cấu trúc mô hình }
function TMainForm.ModelLocked(Quiet: Boolean): Boolean;
begin
  Result := (DupPanel <> nil) and DupPanel.Acting;
  if Result and not Quiet then
    LblStatus.Caption := _('Đang xử lý file trùng lặp – chờ xong rồi thử lại.');
end;

procedure TMainForm.StartPendingTimer;
begin
  if FPendingPath = '' then
    Exit;
  if FPendTimer = nil then
  begin
    FPendTimer := TTimer.Create(Self);
    FPendTimer.Interval := 300;
    FPendTimer.OnTimer := @PendingTimerTick;
  end;
  FPendTimer.Enabled := True;
end;

{ ---------------- báo cáo ---------------- }

procedure TMainForm.ReportFor(D: TDirNode);
begin
  if D = nil then
    Exit;
  ShowExportDialog(Self, D, FInfo, FProfiles, FSettings);
end;

{ ---------------- nhóm dữ liệu ---------------- }

function TMainForm.UnitProfile: TReportProfile;
begin
  Result := nil;
  if CbUnitProf.ItemIndex >= 0 then
    Result := FProfiles.Find(CbUnitProf.Items[CbUnitProf.ItemIndex]);
  if (Result = nil) and (FProfiles.Count > 0) then
    Result := FProfiles[0];
end;

procedure TMainForm.FillUnitProfiles;
var
  i, k: Integer;
  cur: string;
begin
  cur := CbUnitProf.Text;
  if cur = '' then
    cur := FSettings.LastProfile;
  CbUnitProf.Items.Clear;
  k := -1;
  for i := 0 to FProfiles.Count - 1 do
  begin
    CbUnitProf.Items.Add(FProfiles[i].Name);
    if SameText(FProfiles[i].Name, cur) then
      k := i;
  end;
  // chưa chọn: ưu tiên hồ sơ đã có nhóm dữ liệu
  if k < 0 then
    for i := 0 to FProfiles.Count - 1 do
      if FProfiles[i].SecUnits then
      begin
        k := i;
        Break;
      end;
  if (k < 0) and (CbUnitProf.Items.Count > 0) then
    k := 0;
  CbUnitProf.ItemIndex := k;
end;

procedure TMainForm.RefreshUnits;
var
  p: TReportProfile;
  map: TUnitMapArray;
  k: Integer;
  t, u: string;
begin
  LvUnits.Clear;
  FUnits := nil;
  p := UnitProfile;
  if p = nil then
    Exit;
  if Trim(p.Units) = '' then
    LblUnits.Caption := _('Hồ sơ này chưa có nhóm dữ liệu – bấm "Sửa nhóm dữ liệu…" hoặc chuột phải thư mục › Đặt làm nhóm dữ liệu.')
  else
  begin
    map := ParseUnitSpec(p.Units);
    t := '';
    for k := 0 to High(map) do
    begin
      if map[k].Path = '*' then
        u := _('* (mọi thư mục cấp 1)')
      else if map[k].Title <> '' then
        u := map[k].Title
      else
        u := map[k].Path;
      if map[k].Group <> '' then
        u := u + ' [' + map[k].Group + ']';
      t := t + IfThen(t <> '', '  ·  ') + u;
    end;
    LblUnits.Caption := _('Nhóm dữ liệu: ') + t + IfThen(p.SecUnits, '', _('   (chưa bật trong báo cáo)'));
  end;
  if (FRoot = nil) or (Trim(p.Units) = '') then
  begin
    TsUnits.Caption := _('Nhóm dữ liệu');
    Exit;
  end;
  FUnits := ComputeUnits(FRoot, p.Units, p.UnitsRest, Now - Max(1, p.OldYears) * 365.25, p.UnitsNet);
  ChkUnitsNet.OnClick := nil;
  ChkUnitsNet.Checked := p.UnitsNet;
  ChkUnitsNet.OnClick := @UnitsNetClick;
  ChkUnitsNet.Visible := HasNestedUnits(FUnits);
  LayoutUnitsBar(nil);
  ApplyUnitDeltas(FUnits, FPrevSnap);
  LvUnits.RootNodeCount := Length(FUnits);
  UpdateSideMap(0);
  TsUnits.Caption := Format(_('Nhóm dữ liệu (%d)'), [Length(FUnits)]);
end;

function TMainForm.RefsOf(T: TBaseVirtualTree): PFileRefArray;
begin
  if T = nil then
    Result := nil
  else if T = LvFiles then
    Result := @FTopRefs
  else if T = LvFind then
    Result := @FFindRefs
  else
    Result := nil;
end;

procedure TMainForm.FindRun(Tell: Boolean);
var
  q: TFindQuery;
  err: string;
  r: TFindResult;
begin
  LvFind.Clear;
  FFindRefs := nil;
  if not FindBar.Query(q, err) then
  begin
    FindBar.SetInfo(_('Điều kiện chưa đúng: ') + err, True);
    Exit;
  end;
  if FRoot = nil then
  begin
    FindBar.SetInfo(_('Chưa có kết quả quét – chọn thư mục rồi bấm QUÉT trước.'), True);
    Exit;
  end;
  if FindQueryIsEmpty(q) and Tell then
  begin
    FindBar.SetInfo(_('Chưa đặt điều kiện nào – nhập ít nhất một điều kiện (hoặc chọn bộ có sẵn).'), True);
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  try
    r := RunFind(FRoot, q, FInfo.ScanEnd);
  finally
    Screen.Cursor := crDefault;
  end;
  FFindActive := True;
  FFindText := FindQueryText(q);
  FFindRefs := r.Refs;
  LvFind.RootNodeCount := Length(FFindRefs);
  LvFind.SortTree(LvFind.Header.SortColumn, LvFind.Header.SortDirection);
  NavFind.SetBadge(TsFind, FmtInt(r.Count), False);
  if r.Truncated then
    FindBar.SetInfo(Format(_('%s file khớp (%s) – hiện %s file lớn nhất. Điều kiện: %s'), [FmtInt(r.Count), FmtSize(r.Size),
      FmtInt(Length(r.Refs)), FFindText]), True)
  else
    FindBar.SetInfo(Format(_('%s file khớp · tổng %s · điều kiện: %s'), [FmtInt(r.Count), FmtSize(r.Size), FFindText]));
end;

procedure TMainForm.FindSearch(Sender: TObject);
begin
  FindRun(True);
end;

procedure TMainForm.FindExport(Sender: TObject);
begin
  if Length(FFindRefs) = 0 then
  begin
    FindBar.SetInfo(_('Chưa có kết quả để xuất – bấm TÌM trước.'), True);
    Exit;
  end;
  ExportView(LvFind, 0);
end;

procedure TMainForm.TrendToggle(Sender: TObject);
begin
  TrendView.Height := TrendView.WantedHeight;
  FSettings.SetVBool('trend.open', not TrendView.Collapsed);
end;

procedure TMainForm.RefreshTrend;
var
  t: TTrendInfo;
begin
  t := Default(TTrendInfo);
  t.DaysToFull := -1;
  if (FRoot <> nil) and FSettings.History and not FInfo.Partial then
    t := LoadTrend(FRoot.FullPath, FInfo.ScanEnd, FRoot.TotalSize);
  if not FSettings.History then
    TrendView.SetInfo(t, _('đang tắt lưu lịch sử quét (Cài đặt) – bật lên để theo dõi tốc độ tăng.'))
  else
    TrendView.SetInfo(t);
  TrendView.Height := TrendView.WantedHeight;
end;

procedure TMainForm.UnitProfChange(Sender: TObject);
begin
  RefreshUnits;
end;

procedure TMainForm.UnitEditClick(Sender: TObject);
begin
  BtnProfilesClick(nil);
end;

procedure TMainForm.LayoutUnitsBar(Sender: TObject);
var
  x: Integer;
begin
  x := BtnUnitEdit.Left + BtnUnitEdit.Width + S(14);
  if ChkUnitsNet.Visible then
  begin
    ChkUnitsNet.SetBounds(x, S(10), Canvas.TextWidth(ChkUnitsNet.Caption) * 11 div 10 + S(30), S(20));
    Inc(x, ChkUnitsNet.Width + S(12));
  end;
  LblUnits.Left := x;
  LblUnits.Width := Max(S(100), UnitsBar.Width - LblUnits.Left - S(8));
end;

procedure TMainForm.UnitsNetClick(Sender: TObject);
var
  p: TReportProfile;
begin
  p := UnitProfile;
  if p = nil then
    Exit;
  p.UnitsNet := ChkUnitsNet.Checked;
  try
    FProfiles.SaveAll;
  except
    on E: Exception do
      MessageDlg(AppName, _('Không lưu được hồ sơ: ') + E.Message, mtError, [mbOK], 0);
  end;
  RefreshUnits;
end;

procedure TMainForm.AddUnit(D: TDirNode; Children: Boolean);
var
  p: TReportProfile;
  rel, cur: string;
  x: TDirNode;
  L: TStringList;
begin
  p := UnitProfile;
  if (p = nil) or (D = nil) or (D.Parent = nil) then
    Exit;
  rel := '';
  x := D;
  while (x <> nil) and (x.Parent <> nil) do
  begin
    if rel = '' then
      rel := x.Name
    else
      rel := x.Name + '\' + rel;
    x := x.Parent;
  end;
  if Children then
    rel := rel + '\*';
  L := SplitUnitSpec(p.Units);
  try
    // hồ sơ mặc định "*" (mọi thư mục cấp 1) → thay bằng danh sách chọn tay
    if (L.Count = 1) and (L[0] = '*') and not p.SecUnits then
      L.Clear;
    if L.IndexOf(rel) < 0 then
      L.Add(rel);
    L.Delimiter := ';';
    L.StrictDelimiter := True;
    cur := L.DelimitedText;
  finally
    L.Free;
  end;
  p.Units := cur;
  p.SecUnits := True;
  try
    FProfiles.SaveAll;
  except
    on E: Exception do
      MessageDlg(AppName, _('Không lưu được hồ sơ: ') + E.Message, mtError, [mbOK], 0);
  end;
  RefreshUnits;
  LblStatus.Caption := Format(_('Đã thêm "%s" vào nhóm dữ liệu của hồ sơ "%s".'), [rel, p.Name]);
end;

{ ---------------- nút ---------------- }

procedure TMainForm.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  dirs: TStringList;
  f, d: string;
begin
  if (FJob <> nil) or (FRescanJob <> nil) then
  begin
    LblStatus.Caption := _('Đang quét – thả thư mục lại sau khi quét xong.');
    Exit;
  end;
  dirs := TStringList.Create;
  try
    dirs.CaseSensitive := False;
    for f in FileNames do
    begin
      d := ExcludeTrailingPathDelimiter(f);
      if (d = '') or (Length(d) = 2) and (d[2] = ':') then
        d := IncludeTrailingPathDelimiter(f);   // ổ đĩa "D:\"
      if not DirectoryExists(d) then
        d := ExtractFileDir(f);                  // thả file → quét thư mục chứa
      if (d <> '') and DirectoryExists(d) and (dirs.IndexOf(d) < 0) then
        dirs.Add(d);
    end;
    if dirs.Count = 0 then
      Exit;
    if dirs.Count = 1 then
      CbPath.Text := dirs[0]
    else
    begin
      // nhiều thư mục → quét chung (Quét nhiều nguồn – PRO)
      dirs.Delimiter := '|';
      dirs.StrictDelimiter := True;
      CbPath.Text := dirs.DelimitedText;
    end;
  finally
    dirs.Free;
  end;
  ShowPage(TsTree);
  StartScan(CbPath.Text);
end;

procedure TMainForm.TreeAfterPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas);
var
  r: TRect;
  cx, y, w: Integer;
  t1, t2: string;
begin
  if (FRoot <> nil) or (FJob <> nil) or (Tree.RootNodeCount > 0) then
    Exit;
  r := Tree.ClientRect;
  cx := (r.Left + r.Right) div 2;
  y := r.Top + Max(S(40), (r.Bottom - r.Top) div 2 - S(70));
  t1 := _('Kéo thả thư mục hoặc ổ đĩa vào đây để quét');
  t2 := _('hoặc chọn thư mục ở ô phía trên rồi bấm QUÉT · thả nhiều thư mục = quét chung (PRO)');
  TargetCanvas.Font.Name := UIFontBody;
  TargetCanvas.Font.Size := FS(9);
  w := TargetCanvas.TextWidth(t2);
  TargetCanvas.Font.Name := UIFontHead;
  TargetCanvas.Font.Size := FS(12);
  TargetCanvas.Font.Style := [fsBold];
  w := Min(Max(w, TargetCanvas.TextWidth(t1)) + S(64), r.Right - r.Left - S(24));
  // khung nét đứt kiểu "thả vào đây"
  TargetCanvas.Pen.Color := HexToColor('#CBD5E1');
  TargetCanvas.Pen.Style := psDash;
  TargetCanvas.Brush.Style := bsClear;
  TargetCanvas.RoundRect(cx - w div 2, y - S(20), cx + w div 2, y + S(130), S(16), S(16));
  TargetCanvas.Pen.Style := psSolid;
  DrawIcon(TargetCanvas, 'folder', 'G', cx - S(20), y, S(40));
  TargetCanvas.Font.Color := ClrInk;
  TargetCanvas.TextOut(cx - TargetCanvas.TextWidth(t1) div 2, y + S(52), t1);
  TargetCanvas.Font.Name := UIFontBody;
  TargetCanvas.Font.Size := FS(9);
  TargetCanvas.Font.Style := [];
  TargetCanvas.Font.Color := ClrMuted;
  TargetCanvas.TextOut(cx - TargetCanvas.TextWidth(t2) div 2, y + S(84), t2);
end;

procedure TMainForm.BtnScanClick(Sender: TObject);
begin
  StartScan(CbPath.Text);
end;

procedure TMainForm.BtnStopClick(Sender: TObject);
begin
  StopScan;
end;

procedure TMainForm.BtnBrowseClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
begin
  dlg := TSelectDirectoryDialog.Create(Self);
  try
    dlg.Title := _('Chọn thư mục cần quét');
    if DirectoryExists(NormalizeScanPath(CbPath.Text)) then
      dlg.InitialDir := NormalizeScanPath(CbPath.Text);
    if dlg.Execute then
    begin
      CbPath.Text := dlg.FileName;
      StartScan(dlg.FileName);
    end;
  finally
    dlg.Free;
  end;
end;

function DriveIcon(const Kind: string): string;
begin
  if Kind = _('USB / thẻ nhớ') then
    Result := 'usb'
  else if Kind = _('Ổ mạng') then
    Result := 'server'
  else if Kind = 'CD / DVD' then
    Result := 'disc'
  else
    Result := 'hard-drive';
end;

procedure TMainForm.BtnDrivesClick(Sender: TObject);
var
  sets: TStringList;
  drives: TDriveInfoArray;
  i: Integer;
  mi: TMenuItem;
  p: TPoint;
  s: string;
  rp: TRemoteProfile;
begin
  DrivesMenu.Items.Clear;
  DrivesMenu.Images.Clear;
  drives := ListDrives;
  for i := 0 to High(drives) do
  begin
    mi := TMenuItem.Create(DrivesMenu);
    s := drives[i].Path;
    if drives[i].Lbl <> '' then
      s := s + '  ' + drives[i].Lbl;
    if drives[i].Total > 0 then
      s := s + Format(_('   (%s – trống %s / %s)'), [drives[i].Kind, FmtSize(drives[i].Free), FmtSize(drives[i].Total)])
    else if drives[i].Kind <> '' then
      s := s + '   (' + drives[i].Kind + ')';
    mi.Caption := s;
    mi.Hint := drives[i].Path;
    mi.Tag := i;
    mi.OnClick := @DriveItemClick;
    mi.ImageIndex := AddIconToList(DrivesMenu.Images, DriveIcon(drives[i].Kind), 'D');
    DrivesMenu.Items.Add(mi);
  end;
  // bộ nguồn quét (quét nhiều nguồn – PRO)
  DrivesMenu.Items.AddSeparator;
  sets := ListSourceSets;
  try
    for i := 0 to sets.Count - 1 do
    begin
      mi := TMenuItem.Create(DrivesMenu);
      mi.Caption := sets[i];
      mi.Hint := sets[i];
      mi.OnClick := @SourceSetItemClick;
      mi.ImageIndex := AddIconToList(DrivesMenu.Images, 'layers', 'S');
      DrivesMenu.Items.Add(mi);
    end;
  finally
    sets.Free;
  end;
  mi := TMenuItem.Create(DrivesMenu);
  mi.Caption := _('Bộ nguồn quét…') + ProSuffix;
  mi.OnClick := @SourceSetsClick;
  mi.ImageIndex := AddIconToList(DrivesMenu.Images, 'layers', 'S');
  DrivesMenu.Items.Add(mi);
  // tKit Link: tìm máy / thư mục chia sẻ trong mạng bằng tNetKit (chưa có → hộp thoại cài)
  mi := TMenuItem.Create(DrivesMenu);
  mi.Caption := _('Tìm thư mục chia sẻ trong mạng bằng tNetKit…');
  mi.OnClick := @NetKitClick;
  mi.ImageIndex := AddIconToList(DrivesMenu.Images, 'network', 'D');
  DrivesMenu.Items.Add(mi);
  // nguồn từ xa (bản thử nghiệm): kết nối đã lưu + quản lý kết nối
  DrivesMenu.Items.AddSeparator;
  sets := ListRemoteProfiles;
  try
    for i := 0 to sets.Count - 1 do
      if LoadRemoteProfile(sets[i], rp) then
      begin
        mi := TMenuItem.Create(DrivesMenu);
        mi.Caption := ProfileUri(rp);
        mi.Hint := ProfileUri(rp);
        mi.OnClick := @RemoteItemClick;
        if IsM365Kind(rp.Kind) then
          mi.ImageIndex := AddIconToList(DrivesMenu.Images, 'cloud', 'S')
        else
          mi.ImageIndex := AddIconToList(DrivesMenu.Images, 'server', 'S');
        mi.Enabled := RemoteEnabled;
        DrivesMenu.Items.Add(mi);
      end;
  finally
    sets.Free;
  end;
  mi := TMenuItem.Create(DrivesMenu);
  mi.Caption := _('FTP / SFTP · OneDrive / SharePoint…') + ' · ' + _('thử nghiệm');
  mi.OnClick := @RemoteClick;
  mi.ImageIndex := AddIconToList(DrivesMenu.Images, 'cloud', 'S');
  DrivesMenu.Items.Add(mi);
  p := BtnDrives.ClientToScreen(Point(0, BtnDrives.Height));
  DrivesMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.RemoteItemClick(Sender: TObject);
begin
  StartScan(TMenuItem(Sender).Hint);
end;

procedure TMainForm.RemoteClick(Sender: TObject);
var
  u: string;
begin
  if ShowRemoteSources(Self, '', u) then
    StartScan(u);
end;

procedure TMainForm.SetExpClick(Sender: TObject);
begin
  SetRemoteEnabled(TCheckBox(Sender).Checked);
end;

{ nguồn từ xa: bản thử nghiệm (khoá) · OneDrive / SharePoint là PRO }
function TMainForm.RemoteGate(const APath: string): Boolean;
var
  x: string;
  k: TRemoteKind;
begin
  Result := True;
  for x in SplitSources(APath) do
    if RemoteKindOf(x, k) then
    begin
      if not RemoteEnabled then
      begin
        MessageDlg(AppName, RemoteLockedMsg, mtInformation, [mbOK], 0);
        Exit(False);
      end;
      if IsM365Kind(k) and not ProAllowed(pfM365) then
      begin
        ProLockedDlg(pfM365);
        Exit(False);
      end;
    end;
end;

procedure TMainForm.SourceSetItemClick(Sender: TObject);
begin
  StartSourceSet(TMenuItem(Sender).Hint);
end;

{ quét một bộ nguồn đã lưu (menu Bộ nguồn, tham số --sources <tên>) }
procedure TMainForm.StartSourceSet(const AName: string);
var
  ss: TSourceSet;
begin
  if not LoadSourceSet(AName, ss) then
  begin
    MessageDlg(AppName, Format(_('Không có bộ nguồn "%s".'), [AName]), mtWarning, [mbOK], 0);
    Exit;
  end;
  if Length(ss.Paths) = 1 then
  begin
    CbPath.Text := ss.Paths[0];
    StartScan(ss.Paths[0]);
    Exit;
  end;
  FScanSetPending := ss.Name;
  StartScan(JoinSources(ss.Paths));
end;

{ --source-file: lưu danh sách nguồn thành bộ nguồn (tên mặc định "tNetKit"), trả về tên bộ; lỗi → '' }
function TMainForm.ImportSourceFile(const AFile, AName: string): string;
var
  ss: TSourceSet;
begin
  Result := '';
  if not FileExists(AFile) then
  begin
    MessageDlg(AppName, _('Không mở được tệp danh sách nguồn:') + LineEnding + AFile, mtWarning, [mbOK], 0);
    Exit;
  end;
  ss.Name := Trim(AName);
  if ss.Name = '' then
    ss.Name := 'tNetKit';  {noi18n}
  ss.Paths := ReadSourceList(AFile);
  if Length(ss.Paths) = 0 then
  begin
    MessageDlg(AppName, _('Tệp không có đường dẫn nào (\\máy\chia sẻ, ổ đĩa hoặc thư mục):') + LineEnding + AFile,
      mtWarning, [mbOK], 0);
    Exit;
  end;
  SaveSourceSet(ss);
  Result := ss.Name;
end;

{ --page …: quét xong thì mở thẻ được yêu cầu (một lần) }
procedure TMainForm.OpenAutoPage;
var
  pg: string;
begin
  pg := FAutoPage;
  FAutoPage := '';
  if pg = 'perm' then
  begin
    ShowPage(TsPermMx);
    PermPanel.Run;
  end
  else if (pg = 'files') or (pg = 'largest') then
    ShowPage(TsFiles)
  else if pg = 'tree' then
    ShowPage(TsTree)
  else if pg = 'types' then
    ShowPage(TsTypes)
  else if pg = 'ages' then
    ShowPage(TsAges)
  else if pg = 'units' then
    ShowPage(TsUnits)
  else if pg = 'dup' then
  begin
    ShowPage(TsDup);
    DupPanel.Run;
  end
  else if pg = 'security' then
  begin
    ShowPage(TsSecMain);
    SecPanel.Activated;
  end
  else if pg = 'canary' then
    ShowPage(TsCanary)
  else if pg = 'review' then
    ShowPage(TsReview)
  else if pg = 'owners' then
    ShowPage(TsOwners)
  else if (pg = 'shares') or (pg = 'openfiles') then
  begin
    ShowPage(TsShare);
    SharePanel.Activated;
    if pg = 'openfiles' then
      SharePanel.ShowOpenTab;
  end
  else if pg = 'volume' then
  begin
    ShowPage(TsVolMain);
    VolPanel.Activated;
  end
  else if pg = 'disk' then
  begin
    ShowPage(TsDisk);
    DiskPanel.Activated;
  end
  else if pg = 'recycle' then
  begin
    ShowPage(TsRecycle);
    RecyclePanel.Activated;
  end
  else if pg = 'usbfix' then
  begin
    ShowPage(TsUsbFix);
    UsbFixPanel.Activated;
  end
  else if pg = 'permfix' then
  begin
    ShowPage(TsPermFix);
    PermFixPanel.Activated;
  end
  else if pg = 'access' then
    ShowPage(TsAccess)
  else if pg = 'tempaccess' then
    ShowPage(TsTemp)
  else if pg = 'growth' then
    ShowPage(TsGrowth)
  else if pg = 'migrate' then
    ShowPage(TsMigrate)
  else if pg = 'quick' then
  begin
    ShowPage(TsQuick);
    QuickPanel.Activated;
  end;
end;

{ giá trị sau một tham số dòng lệnh ('' nếu không có) }
function TMainForm.ArgAfter(const AName: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to ArgCount - 1 do
    if SameText(ArgStr(i), AName) then
      Exit(ArgStr(i + 1));
end;

procedure TMainForm.GrowthSchedule(Sender: TObject);
begin
  OpenJobFor(jkGrowth, FSettings.VStr('growth.path', ''));
end;

function TMainForm.XMenuItemOn(I: Integer): Boolean;
var
  xi: TXMenuItemArray;
begin
  xi := XMenuItems;
  Result := (I >= 0) and (I <= High(xi)) and
    (Pos(',' + xi[I].Key + ',', ',' + FSettings.VStr('xmenu.off', '') + ',') = 0);
end;

procedure TMainForm.XMenuToggle(I: Integer);
var
  xi: TXMenuItemArray;
  l: TStringList;
  k: Integer;
begin
  xi := XMenuItems;
  if (I < 0) or (I > High(xi)) then
    Exit;
  l := TStringList.Create;
  try
    l.CommaText := FSettings.VStr('xmenu.off', '');
    k := l.IndexOf(xi[I].Key);
    if k >= 0 then
      l.Delete(k)
    else
      l.Add(xi[I].Key);
    FSettings.SetV('xmenu.off', l.CommaText);
    FSettings.Save;
  finally
    l.Free;
  end;
  if XMenuInstalled then
    XMenuInstall(FSettings.VStr('xmenu.off', ''));
end;

procedure TMainForm.ExternalOpen(const Args: TStringArray);
var
  i: Integer;
  path, page, user, a: string;
begin
  // hiện cửa sổ lên trước (kể cả khi đang ẩn ở khay / thu nhỏ)
  if not Visible then
    Show;
  if WindowState = wsMinimized then
    WindowState := wsNormal;
  Application.Restore;
  BringToFront;
  path := '';
  page := '';
  user := '';
  i := 0;
  while i <= High(Args) do
  begin
    a := Args[i];
    if SameText(a, '--page') and (i < High(Args)) then
    begin
      page := LowerCase(Args[i + 1]);
      Inc(i);
    end
    else if SameText(a, '--user') and (i < High(Args)) then
    begin
      user := Args[i + 1];
      Inc(i);
    end
    else if (SameText(a, '--source-set') or SameText(a, '--source-file') or SameText(a, '--name')) and (i < High(Args)) then
      Inc(i)
    else if (Copy(a, 1, 1) <> '-') and (path = '') then
    begin
      path := a;
      while (path <> '') and (path[Length(path)] = '"') do
        SetLength(path, Length(path) - 1);
      if (Length(path) = 2) and (path[2] = ':') then
        path := path + PathDelim;
    end;
    Inc(i);
  end;
  if (path = '') and not AnsiMatchStr(page, TFA_DIRECT_PAGES) then
    Exit;   // mở app lần nữa không tham số → chỉ đưa cửa sổ lên (--page mở thẳng – VD extension trình duyệt – vẫn mở thẻ)
  if AnsiMatchStr(page, TFA_DIRECT_PAGES) then
  begin
    FAutoPage := page;
    FAutoScanPath := path;
    RunDirectPage(user);
    Exit;
  end;
  // quét / thẻ cần kết quả quét: gom các thư mục chọn cùng lúc trong Explorer (Windows gọi mỗi thư mục một lần)
  if FBatch = nil then
  begin
    FBatch := TStringList.Create;
    FBatchTimer := TTimer.Create(Self);
    FBatchTimer.Enabled := False;
    FBatchTimer.Interval := 700;
    FBatchTimer.OnTimer := @BatchTimerTick;
  end;
  if (FBatch.Count > 0) and (FBatchPage <> page) then
    BatchTimerTick(nil);
  FBatchPage := page;
  if FBatch.IndexOf(path) < 0 then
    FBatch.Add(path);
  FBatchTimer.Enabled := False;
  FBatchTimer.Enabled := True;
end;

procedure TMainForm.BatchTimerTick(Sender: TObject);
var
  l: TStringList;
  pg: string;
begin
  FBatchTimer.Enabled := False;
  if FBatch.Count = 0 then
    Exit;
  l := TStringList.Create;
  try
    l.Assign(FBatch);
    FBatch.Clear;
    pg := FBatchPage;
    // thư mục đầu tiên đang quét (app vừa mở bằng chính lệnh này) → gom chung
    if (l.Count >= 1) and (FInitScanPath <> '') and (pg = '') and (SecondsBetween(Now, FInitScanAt) <= 4) and
      ((FJob <> nil) or (FRescanJob <> nil)) and (l.IndexOf(FInitScanPath) < 0) then
    begin
      l.Insert(0, FInitScanPath);
      FInitScanPath := '';
      l.Delimiter := '|';
      l.StrictDelimiter := True;
      FPendingPath := l.DelimitedText;
      FPendingPage := pg;
      StopScan;
      Exit;
    end;
    if l.Count > 1 then
    begin
      l.Delimiter := '|';
      l.StrictDelimiter := True;
      OpenScanTarget(l.DelimitedText, pg);   // nhiều thư mục → Quét nhiều nguồn (PRO)
    end
    else
      OpenScanTarget(l[0], pg);
  finally
    l.Free;
  end;
end;

procedure TMainForm.OpenScanTarget(const APath, APage: string);
var
  d: TDirNode;
  idx: Integer;
begin
  if (FJob <> nil) or (FRescanJob <> nil) then
  begin
    case QuestionDlg(AppName, Format(_('Đang quét %s. Mở %s thế nào?'), [CbPath.Text, APath]), mtConfirmation,
      [mrYes, StringReplace(_('Dừng & quét thư mục mới'), '&', '&&', [rfReplaceAll]), mrNo, _('Mở cửa sổ mới'), mrCancel, _('Huỷ')], 0) of
      mrYes:
        begin
          FPendingPath := APath;
          FPendingPage := APage;
          StopScan;
        end;
      mrNo:
        with TProcess.Create(nil) do
        try
          Executable := ParamStr(0);
          if Pos('|', APath) = 0 then
            Parameters.Add(APath);
          if APage <> '' then
          begin
            Parameters.Add('--page');
            Parameters.Add(APage);
          end;
          Parameters.Add('--new-window');
          Execute;
        finally
          Free;
        end;
    end;
    Exit;
  end;
  // thư mục nằm trong cây đã quét → nhảy tới nhánh đó, dùng lại kết quả (không quét lại)
  if (Pos('|', APath) = 0) and FindByPath(APath, d, idx) and (d <> nil) and (idx < 0) then
  begin
    ShowPage(TsTree);
    RevealDir(d, True);
    if APage <> '' then
    begin
      FAutoPage := APage;
      OpenAutoPage;
    end;
    Exit;
  end;
  FAutoPage := APage;
  CbPath.Text := APath;
  ShowPage(TsTree);
  StartScan(APath);
end;

procedure TMainForm.PendingTimerTick(Sender: TObject);
var
  p, pg: string;
begin
  if ModelLocked(True) then
    Exit;   // đang xử lý trùng lặp → thử lại ở nhịp sau (timer vẫn bật)
  FPendTimer.Enabled := False;
  if (FJob <> nil) or (FRescanJob <> nil) or (FPendingPath = '') then
    Exit;
  p := FPendingPath;
  pg := FPendingPage;
  FPendingPath := '';
  FPendingPage := '';
  OpenScanTarget(p, pg);
end;

procedure TMainForm.ReviewSchedule(Sender: TObject);
begin
  OpenJobFor(jkReview, ReviewRoot);
end;

procedure TMainForm.CanarySchedule(Sender: TObject);
begin
  OpenJobFor(jkCanary, '');
end;

procedure TMainForm.CanaryAlarm(Sender: TObject);
var
  h: TCanaryHitArray;
  i: Integer;
  msg: string;
begin
  h := CanaryPanel.LastHits;
  if Length(h) = 0 then
    Exit;
  if WindowState = wsMinimized then
    WindowState := wsNormal;
  Show;
  BringToFront;
  ShowPage(TsCanary);
  msg := _('File mồi phát hiện mã độc tống tiền vừa bị tác động:') + LineEnding + LineEnding;
  for i := 0 to High(h) do
    msg := msg + '• ' + h[i].Path + LineEnding + '   ' + h[i].What +
      IfThen(h[i].Suspects <> '', LineEnding + '   ' + _('nghi ngờ: ') + h[i].Suspects) +
      IfThen(h[i].Blocked <> '', LineEnding + '   ' + _('đã ngắt phiên: ') + h[i].Blocked) + LineEnding;
  msg := msg + LineEnding + _('Ngắt mạng máy nghi nhiễm, tạm dừng chia sẻ, kiểm tra Shadow Copy / bản sao lưu.');
  MessageDlg(_('BÁO ĐỘNG mã độc tống tiền'), msg, mtWarning, [mbOK], 0);
end;

procedure TMainForm.OwnersFixOrphans(Sender: TObject);
begin
  ShowPage(TsPermFix);
  PermFixPanel.Activated;
end;

function TMainForm.ReviewRoot: string;
begin
  Result := VolPath;
end;

function TMainForm.ReviewTargets: TReviewTargetArray;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to High(FUnits) do
    if not FUnits[i].IsRest and not FUnits[i].Missing and (FUnits[i].Path <> '') and DirectoryExists(FUnits[i].Path) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)].Title := UnitLabel(FUnits[i]);
      Result[High(Result)].Path := FUnits[i].Path;
    end;
end;

procedure TMainForm.AccessToTemp(Sender: TObject);
begin
  ShowPage(TsTemp);
end;

procedure TMainForm.QuickScan(const P: string);
begin
  StartScan(P);
end;

procedure TMainForm.PermBackupSchedule(Sender: TObject);
begin
  OpenJobFor(jkPermBackup, FSettings.VStr('permfix.root', ''));
end;

procedure TMainForm.RecycleSchedule(Sender: TObject);
begin
  OpenJobFor(jkRecycle, '');
end;

procedure TMainForm.DiskSchedule(Sender: TObject);
begin
  OpenJobFor(jkDisk, '');
end;

procedure TMainForm.NetKitClick(Sender: TObject);
begin
  // tNetKit mở thẳng danh sách chia sẻ; chọn xong bấm "Mở bằng tFolderAudit" → gọi lại tFA (--source-file / đường dẫn)
  KitOpenApp('tnk', ['--page', 'shares', '--for', 'tfa'],
    _('tNetKit quét mạng nội bộ tìm máy và thư mục chia sẻ, rồi gửi sang tFolderAudit để kiểm kê dung lượng & phân quyền.'));
end;

procedure TMainForm.SetLinkClick(Sender: TObject);
var
  k, a: Integer;
  f: TKitFound;
begin
  // Tag = chỉ số app × 10 + thao tác (0 mở · 1 cài / cài lại · 2 chọn đường dẫn · 3 trang giới thiệu)
  k := TComponent(Sender).Tag div 10;
  a := TComponent(Sender).Tag mod 10;
  if (k < 0) or (k > High(KIT_APPS)) then
    Exit;
  case TKitAction(a) of
    kaOpen: KitOpenApp(KIT_APPS[k].Key, [], '');
    kaInstall: KitInstallDialog(KIT_APPS[k].Key, '', f);
    kaChoose: KitChooseExe(KIT_APPS[k].Key, f);
    kaMove: KitMoveDialog(KIT_APPS[k].Key);
    kaAbout: OpenURL(KIT_APPS[k].Page);
  end;
  SettingsActivated;
end;

procedure TMainForm.SetInstOpenClick(Sender: TObject);
begin
  OpenDocument(ExtractFilePath(ExpandFileName(ParamStr(0))));
end;

{ Di chuyển… chính tFolderAudit (skill tkit-link mục 6c): chép sang chỗ mới → mở bản ở chỗ mới (--moved-from) → thoát;
  bản mới xoá thư mục cũ & sửa đường dẫn (MovedTick → KitHandleMoved → TfaAfterMove) }
procedure TMainForm.SetMoveSelfClick(Sender: TObject);
var
  dst, exe, err, old: string;
  p: TProcess;
begin
  if (FJob <> nil) or (FRescanJob <> nil) then
  begin
    MessageDlg(_('Đang quét – dừng quét rồi di chuyển.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  old := ExcludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(0))));
  dst := KitPickDir('tfa', ExtractFilePath(old) + AppName, Format(_('Di chuyển %s'), [AppName]), False);
  if dst = '' then
    Exit;
  if KitDirKind('tfa', dst) <> kdEmpty then
    dst := IncludeTrailingPathDelimiter(dst) + AppName;
  if MessageDlg(Format(_('Di chuyển %s'), [AppName]),
    Format(_('Từ: %s'), [old]) + LineEnding + Format(_('Tới: %s'), [dst]) + LineEnding + LineEnding +
    _('App sẽ chép cả thư mục cài sang chỗ mới, mở lại ở đó rồi xoá chỗ cũ. Lịch chạy, menu Explorer, trợ lý AI, lối tắt được sửa theo.'),
    mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
    Exit;
  FSettings.Save;   // cấu hình portable mới nhất đi theo bản chép
  Screen.Cursor := crHourGlass;
  try
    if not KitMoveSelfPrepare('tfa', dst, nil, exe, err) then
    begin
      Screen.Cursor := crDefault;
      MessageDlg(Format(_('Không chuyển được %s: %s'), [AppName, err]), mtError, [mbOK], 0);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  p := TProcess.Create(nil);
  try
    p.Executable := exe;
    p.Parameters.Add('--new-window');
    p.Parameters.Add('--moved-from');
    p.Parameters.Add(old);
    p.Options := [];
    try
      p.Execute;
    except
      on E: Exception do
      begin
        MessageDlg(Format(_('Đã chép sang %s nhưng không mở được app ở đó: %s'), [dst, E.Message]), mtWarning, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    p.Free;
  end;
  Close;
end;

procedure TMainForm.MovedTick(Sender: TObject);
var
  old: string;
begin
  MovedTimer.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    old := KitHandleMoved('tfa');
  finally
    Screen.Cursor := crDefault;
  end;
  if old <> '' then
    MessageDlg(Format(_('Đã chuyển %s từ %s tới %s.'), [AppName, old, ExcludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(0))))]) +
      LineEnding + LineEnding + GAfterMoveMsg, mtInformation, [mbOK], 0);
end;

procedure TMainForm.SourceSetsClick(Sender: TObject);
var
  nm, paths: string;
begin
  if not ProAllowed(pfMultiSource) then
  begin
    ProLockedDlg(pfMultiSource);
    Exit;
  end;
  if ShowSourceSets(Self, FScanSet, nm, paths) then
  begin
    FScanSetPending := nm;
    StartScan(paths);
  end;
end;

{ đường dẫn để quét lại cả cây: một nguồn = thư mục gốc; nhiều nguồn = "nguồn 1|nguồn 2|…" }
function TMainForm.RootScanSpec: string;
var
  i: Integer;
begin
  Result := '';
  if FRoot = nil then
    Exit;
  if not FRoot.Virtual then
    Exit(FRoot.FullPath);
  for i := 0 to FRoot.DirCount - 1 do
    Result := Result + IfThen(i > 0, '|') + FRoot.Dirs[i].Name;
end;

{ cảnh báo theo ngưỡng sau khi quét (PRO) – chỉ khi đã thiết lập ở Cài đặt › Email & cảnh báo }
procedure TMainForm.CheckAlerts;
var
  a: TAlertArray;
  dt: TMsgDlgType;
begin
  if (FRoot = nil) or FInfo.Partial or not ProAllowed(pfEmail) or not FileExists(MailIniFile) or
    (GetEnvironmentVariable('TFA_DEMO') <> '') then
    Exit;
  a := EvaluateAlerts(FRoot, FUnits, LoadAlertCfg, FInfo.ScanEnd, FPrevSnap);
  if Length(a) = 0 then
    Exit;
  if HasCritical(a) then
    dt := mtError
  else
    dt := mtWarning;
  MessageDlg(AppName, Format(_('Cảnh báo theo ngưỡng (%d):'), [Length(a)]) + LineEnding + LineEnding + TrimRight(AlertsText(a)) +
    LineEnding + LineEnding + _('Đổi ngưỡng: Cài đặt › Email & cảnh báo.'), dt, [mbOK], 0);
end;

procedure TMainForm.ScheduleScanClick;
begin
  // Xuất báo cáo › Lịch quét & gửi báo cáo → Cài đặt › Lịch & tác vụ, lịch mới điền sẵn thư mục / bộ nguồn đang xem
  ShowPage(PgSetJobs);
  JobsPane.NewJob(jkScan);
end;

procedure TMainForm.SetMailClick(Sender: TObject);
begin
  ShowPage(PgSetMail);
end;

procedure TMainForm.DriveItemClick(Sender: TObject);
begin
  CbPath.Text := TMenuItem(Sender).Hint;
  StartScan(TMenuItem(Sender).Hint);
end;

procedure TMainForm.BtnAdminClick(Sender: TObject);
var
  par: string;
begin
  if IsElevated then
    Exit;
  par := '';
  if Trim(CbPath.Text) <> '' then
    par := '"' + NormalizeScanPath(CbPath.Text) + '"';
  FSettings.LastPath := CbPath.Text;
  FSettings.Save;
  if RelaunchAsAdmin(par) then
    Close
  else
    MessageDlg(AppName, _('Không mở lại được với quyền quản trị (đã huỷ hoặc tài khoản không có quyền).'),
      mtWarning, [mbOK], 0);
end;

procedure TMainForm.BtnProfilesClick(Sender: TObject);
var
  cur: string;
begin
  cur := ShowProfileEditor(Self, FProfiles, CbUnitProf.Text, PermRoot);
  FillUnitProfiles;
  if FProfiles.IndexOf(cur) >= 0 then
    CbUnitProf.ItemIndex := FProfiles.IndexOf(cur);
  RefreshUnits;
end;

procedure TMainForm.BtnExportClick(Sender: TObject);
var
  p: TPoint;
  mi: TMenuItem;
  tab: string;

  procedure Add(const Cap: string; ATag: Integer);
  begin
    mi := TMenuItem.Create(ExportMenu);
    mi.Caption := StringReplace(Cap, '&', '&&', [rfReplaceAll]);   // "&" trong menu là phím tắt – viết "&&" để hiện dấu &
    mi.Tag := ATag;
    if Cap <> '-' then
      mi.OnClick := @ExportMenuClick;
    ExportMenu.Items.Add(mi);
  end;

begin
  if Sender = nil then
  begin
    FullReport;
    Exit;
  end;
  tab := CurPageCaption;
  if Pos(' (', tab) > 0 then
    tab := Copy(tab, 1, Pos(' (', tab) - 1);
  ExportMenu.Items.Clear;
  Add(_('Báo cáo đầy đủ theo hồ sơ (HTML / PDF / CSV)…') + #9'Ctrl+E', 0);
  Add('-', 0);
  Add(Format(_('Thẻ "%s" như đang hiển thị – PDF…'), [tab]) + #9'Ctrl+Shift+E', 1);
  Add(Format(_('Thẻ "%s" như đang hiển thị – HTML…'), [tab]), 2);
  Add(Format(_('Thẻ "%s" như đang hiển thị – CSV (Excel)…'), [tab]), 3);
  Add('-', 0);
  Add(_('Sơ đồ cây thư mục (.txt, như lệnh tree)…'), 9);
  Add(_('Tài liệu bàn giao máy chủ file…'), 11);
  Add('-', 0);
  Add(_('Lịch quét & gửi báo cáo qua email…') + ProSuffix, 10);
  p := BtnExport.ClientToScreen(Point(0, BtnExport.Height));
  ExportMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ExportMenuClick(Sender: TObject);
begin
  if TMenuItem(Sender).Tag = 0 then
    FullReport
  else if TMenuItem(Sender).Tag = 9 then
    ShowTreeTextDialog(Self, FRoot, FInfo.ScanEnd)
  else if TMenuItem(Sender).Tag = 10 then
    ScheduleScanClick
  else if TMenuItem(Sender).Tag = 11 then
    HandoverExport
  else
    ExportView(nil, TMenuItem(Sender).Tag);
end;

{ Xuất báo cáo › Tài liệu bàn giao máy chủ file – tfa_handover }
procedure TMainForm.HandoverExport;
var
  d: TSaveDialog;
  root, err: string;
begin
  if FRoot <> nil then
    root := FRoot.FullPath
  else
    root := Trim(CbPath.Text);
  if not DirectoryExists(root) then
  begin
    MessageDlg(AppName, _('Chọn ổ / thư mục gốc của máy chủ file ở ô Ổ / thư mục rồi thử lại.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  d := TSaveDialog.Create(Self);
  try
    d.Filter := 'HTML (*.html)|*.html';
    d.DefaultExt := 'html';
    d.FileName := 'ho-so-he-thong-file_' + FormatDateTime('yyyy-mm-dd', Now) + '.html';
    if not d.Execute then
      Exit;
    Screen.Cursor := crHourGlass;
    try
      if not HandoverHtml(root, FRoot, d.FileName, err) then
      begin
        Screen.Cursor := crDefault;
        MessageDlg(AppName, err, mtError, [mbOK], 0);
        Exit;
      end;
    finally
      Screen.Cursor := crDefault;
    end;
    OpenDocument(d.FileName);
  finally
    d.Free;
  end;
end;

{ xuất bảng đang xem của thẻ hiện tại (cột, thứ tự, bộ lọc, nhánh đang mở – đúng như trên màn hình).
  C = nil: tự chọn bảng trong thẻ; Fmt 0 = hỏi (theo đuôi file) · 1 PDF · 2 HTML · 3 CSV }
procedure TMainForm.ExportView(C: TWinControl; Fmt: Integer);
var
  T: TViewTable;
  dlg: TSaveDialog;
  tab, fn, dir, ext: string;
  prof: TReportProfile;
  sep: Char;
begin
  if C = nil then
    C := FindTableIn(CurPage, ActiveControl);
  tab := CurPageCaption;
  if Pos(' (', tab) > 0 then
    tab := Copy(tab, 1, Pos(' (', tab) - 1);
  if C = nil then
  begin
    MessageDlg(AppName, Format(_('Thẻ "%s" chưa có bảng nào để xuất.'), [tab]), mtInformation, [mbOK], 0);
    Exit;
  end;
  T := TableFromControl(C);
  try
    if (T = nil) or (T.RowCount = 0) then
    begin
      MessageDlg(AppName, Format(_('Thẻ "%s" chưa có dữ liệu để xuất (hãy quét hoặc tải dữ liệu trước).'), [tab]),
        mtInformation, [mbOK], 0);
      Exit;
    end;
    T.Title := tab;
    if FRoot <> nil then
    begin
      T.RootPath := FRoot.FullPath;
      T.Notes.Add(_('Thư mục: ') + FRoot.FullPath + ' · ' + _('quét lúc ') +
        FmtDate(FInfo.ScanEnd));
    end;
    if (C = LvFind) and (FindBar <> nil) then
      T.Notes.Add(_('Điều kiện: ') + FFindText);
    if (C = Tree) and ((FFilterPat <> '') or FHideEmpty) then
      T.Notes.Add(_('Đang lọc: ') + IfThen(FFilterPat <> '', FFilterPat, '') +
        IfThen(FHideEmpty, IfThen(FFilterPat <> '', ' · ') + _('ẩn thư mục rỗng'), ''));
    if T.Tree then
      T.Notes.Add(_('Cây xuất đúng các nhánh đang mở.'));
    dlg := TSaveDialog.Create(Self);
    try
      dlg.Title := Format(_('Xuất thẻ "%s" như đang hiển thị'), [tab]);
      dlg.Filter := 'PDF (*.pdf)|*.pdf|HTML (*.html)|*.html|CSV – Excel (*.csv)|*.csv';
      if Fmt in [1..3] then
        dlg.FilterIndex := Fmt
      else
        dlg.FilterIndex := EnsureRange(FSettings.VInt('exp.fmt', 1), 1, 3);
      case dlg.FilterIndex of
        2: ext := '.html';
        3: ext := '.csv';
      else
        ext := '.pdf';
      end;
      dlg.DefaultExt := Copy(ext, 2, 9);
      dir := FSettings.VStr('exp.dir', '');
      if (dir <> '') and DirectoryExists(dir) then
        dlg.InitialDir := dir;
      dlg.FileName := SafeFileName(AppName + ' - ' + tab + ' - ' + FormatDateTime('yyyy-mm-dd hhnn', Now)) + ext;
      dlg.Options := dlg.Options + [ofOverwritePrompt];
      if not dlg.Execute then
        Exit;
      fn := dlg.FileName;
      ext := LowerCase(ExtractFileExt(fn));
      if (ext <> '.pdf') and (ext <> '.html') and (ext <> '.htm') and (ext <> '.csv') then
      begin
        case dlg.FilterIndex of
          2: ext := '.html';
          3: ext := '.csv';
        else
          ext := '.pdf';
        end;
        fn := fn + ext;
      end;
      FSettings.SetV('exp.dir', ExtractFileDir(fn));
      FSettings.SetVInt('exp.fmt', dlg.FilterIndex);
      FSettings.Save;
    finally
      dlg.Free;
    end;
    prof := UnitProfile;
    Screen.Cursor := crHourGlass;
    try
      if ext = '.csv' then
      begin
        sep := ',';
        if DefaultFormatSettings.DecimalSeparator = ',' then
          sep := ';';
        WriteTableCsv(T, fn, sep);
      end
      else if ext = '.pdf' then
      begin
        if prof = nil then
        begin
          prof := TReportProfile.Create;
          try
            WritePdfTable(T, prof, fn);
          finally
            prof.Free;
          end;
        end
        else
          WritePdfTable(T, prof, fn);
      end
      else if prof <> nil then
        WriteTableHtml(T, fn, prof.Org, ProClean(prof.Clean))
      else
        WriteTableHtml(T, fn, '', False);
    finally
      Screen.Cursor := crDefault;
    end;
    LblStatus.Caption := Format(_('Đã xuất %s dòng: %s'), [FmtInt(T.RowCount), fn]);
    OpenDocument(fn);
  finally
    T.Free;
  end;
end;

procedure TMainForm.FullReport;
var
  items: TSelItems;
  d: TDirNode;
begin
  if FRoot = nil then
  begin
    MessageDlg(AppName, _('Hãy quét một ổ đĩa / thư mục trước khi xuất báo cáo.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  d := FRoot;
  if Pages.ActivePage = TsTree then
  begin
    items := GatherSelection(Tree, Tree.FocusedNode);
    if (Length(items) = 1) and (items[0].Kind = nkDir) then
      d := items[0].Dir;
  end;
  ReportFor(d);
end;

procedure TMainForm.BtnGuideClick(Sender: TObject);
begin
  OpenUserGuide(GuideAnchor);
end;

procedure TMainForm.BtnAboutClick(Sender: TObject);
begin
  ShowAbout(Self, FSettings);
  RefreshVerBtn;   // Giới thiệu có nút Kiểm tra bản mới
end;

{ nút phiên bản (tGKIT mục 5) – chữ, màu, gợi ý theo tình trạng cập nhật }
procedure TMainForm.RefreshVerBtn;
var
  lv, chk: string;
begin
  if BtnVer = nil then
    Exit;
  lv := UpdLatestKnown(FSettings);
  chk := FSettings.VStr('upd.last', '');
  if FUpdReady then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'rotate-cw';
    FVerFull := _('Khởi động lại để cập nhật');
    BtnVer.Hint := Format(_('Đã tải bản %s – bấm để khởi động lại và dùng bản mới (đang dùng %s).'), [FUpdInfo.Version, AppVersion]);
  end
  else if FInstThread <> nil then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'cloud-download';
    FVerFull := Format(_('Đang tải %s…'), [FUpdInfo.Version]);
    BtnVer.Hint := Format(_('Đang tải bản %s ở nền (đang dùng %s).'), [FUpdInfo.Version, AppVersion]);
  end
  else
    case UpdState(FSettings) of
      usLatest:
        begin
          BtnVer.Kind := bkOk;
          BtnVer.Icon := 'check';
          FVerFull := AppVersion;
          BtnVer.Hint := Format(_('Đang dùng bản mới nhất (%s) · kiểm tra lúc %s – bấm để xem Giới thiệu.'), [AppVersion, chk]);
        end;
      usNew:
        begin
          BtnVer.Kind := bkWarn;
          BtnVer.Icon := 'cloud-download';
          FVerFull := Format(_('Có bản %s'), [lv]);
          BtnVer.Hint := Format(_('Có bản mới %s (đang dùng %s) – bấm để xem có gì mới và cập nhật.'), [lv, AppVersion]);
        end;
      usOld:
        begin
          BtnVer.Kind := bkErr;
          BtnVer.Icon := 'triangle-alert';
          FVerFull := Format(_('%s · đã cũ'), [AppVersion]);
          BtnVer.Hint := UpdOldReason(FSettings) + ' ' + _('Bấm để cập nhật.');
        end;
    else
      begin
        BtnVer.Kind := bkGhost;
        BtnVer.Icon := 'refresh-cw';
        FVerFull := AppVersion;
        BtnVer.Hint := Format(_('Phiên bản %s · chưa kiểm tra bản mới – bấm để kiểm tra ngay.'), [AppVersion]);
      end;
    end;
  FVerShort := AppVersion;
  if (not FUpdReady) and (FInstThread = nil) and (UpdState(FSettings) = usNew) then
    FVerShort := lv;   // hẹp: còn biểu tượng + số bản mới
  LayoutHeader(nil);
  BtnVer.Invalidate;
end;

procedure TMainForm.BtnVerClick(Sender: TObject);
begin
  if FUpdReady then
  begin
    if ShowRestartCountdown(Self, FUpdInfo.Version, 10) then
    begin
      QuitAndRestart;
    end;
    Exit;
  end;
  if FInstThread <> nil then
  begin
    LblStatus.Caption := Format(_('Đang tải bản mới %s ở nền…'), [FUpdInfo.Version]);
    Exit;
  end;
  case UpdState(FSettings) of
    usLatest:
      ShowAbout(Self, FSettings);
    usNew, usOld:
      if FUpdInfo.Ok and (CompareVersions(FUpdInfo.Version, AppVersion) > 0) then
      begin
        if ShowUpdateDialog(Self, FUpdInfo, FSettings) then
        begin
          QuitAndRestart;
        end;
      end
      else
        CheckForUpdatesNow(Self, FSettings);
  else
    CheckForUpdatesNow(Self, FSettings);
  end;
  RefreshVerBtn;
end;

procedure TMainForm.BtnZoomClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnZoom.ClientToScreen(Point(0, BtnZoom.Height));
  ZoomMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.BtnLangClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnLang.ClientToScreen(Point(0, BtnLang.Height));
  LangMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.LangItemClick(Sender: TObject);
var
  code: string;
begin
  if TMenuItem(Sender).Tag < 0 then
    code := 'auto'
  else
    code := FLangCodes[TMenuItem(Sender).Tag];
  if SameText(code, FSettings.Lang) then
    Exit;
  FSettings.Lang := code;
  FSettings.Save;
  QueueRelive;   // áp dụng ngay – dựng lại giao diện sau khi menu đóng
end;

procedure TMainForm.ZoomItemClick(Sender: TObject);
var
  z: Integer;
begin
  z := TMenuItem(Sender).Tag;
  if z = FSettings.UiZoom then
    Exit;
  FSettings.UiZoom := z;
  FSettings.Save;
  QueueRelive;
end;

{ ---------- đổi ngôn ngữ / cỡ chữ áp dụng ngay (dựng lại giao diện, không mở lại app) ----------
  Giao diện dựng bằng mã một lần theo ngôn ngữ (_()) và cỡ chữ (S() / FS()) → đổi thì dựng lại TOÀN BỘ giao diện trong
  CÙNG cửa sổ (giữ vị trí, kích thước, phóng to, khay hệ thống, Application.MainForm, khoá một cửa sổ tfa_single):
    1. chụp trạng thái người dùng chọn / gõ (TUiSnap – thẻ, thẻ con, ô nhập, ô chọn) + nhánh đang mở / đang chọn trong cây;
    2. huỷ mọi component của form trừ các đồng hồ giữ việc (quét, cập nhật, gom lệnh Explorer…) và khay, với
       SvcRebuilding = True – panel nào sở hữu việc dài (đọc quyền, tìm trùng, sao chép, sắp xếp, so sánh, chuyển máy chủ…),
       theo dõi thư mục hay kết quả chỉ có trong bộ nhớ cất vào tfa_services thay vì dừng;
    3. xoá con trỏ cũ (chỉ quét khối trường giao diện FUiFirst … FUiLast), BuildUI lại – panel mới nhận lại (SvcTake);
    4. nạp lại dữ liệu từ các trường của form (mô hình quét FRoot, lần quét / quét lại nhánh đang chạy FJob / FRescanJob,
       kiểm tra / tải bản mới FUpdThread / FInstThread… vẫn nằm nguyên trong form) rồi khôi phục trạng thái.
  Việc thoát app (dừng việc, lưu cài đặt, cài bản mới, khởi động lại) ở FormCloseQuery / Destroy – không chạy. }

{$IFDEF WINDOWS}
const
  WM_SETREDRAW_ = $000B;   // WM_SETREDRAW (không dùng unit Windows ở đây – trùng tên DeleteFile / CopyFile…)
{$ENDIF}

procedure TMainForm.QueueRelive;
begin
  if FReliveQueued then
    Exit;
  FReliveQueued := True;
  // chạy sau khi menu / nút gọi đã xong – huỷ chính menu đang bấm trong lúc xử lý sự kiện của nó là lỗi
  Application.QueueAsyncCall(@ReliveAsync, 0);
end;

{ hộp thoại modal đang mở (Xuất báo cáo, Hồ sơ, chọn thư mục, hỏi xác nhận…) – không thể huỷ chủ của nó → hoãn tới khi
  đóng (FReliveTimer thử lại, tự áp dụng – không hỏi mở lại). Việc chạy trên luồng giao diện có vòng ProcessMessages (xử lý bản trùng, xoá ở A các file đã có ở B) → Later: thử lại sau }
function TMainForm.CanRebuild(out Later: Boolean): Boolean;
var
  i: Integer;
begin
  Later := False;
  Result := not FRebuilding;
  if not Result then
    Exit;
  if ModelLocked(True) or ((CmpPanel <> nil) and CmpPanel.Deleting) then
  begin
    Later := True;
    Exit(False);
  end;
  for i := 0 to Screen.FormCount - 1 do
    if (Screen.Forms[i] <> Self) and (fsModal in Screen.Forms[i].FormState) then
      Exit(False);
  if Screen.ActiveForm <> nil then
    if (Screen.ActiveForm <> Self) and (fsModal in Screen.ActiveForm.FormState) then
      Exit(False);
end;

procedure TMainForm.ReliveRetry(Sender: TObject);
begin
  if Sender = FReliveTestTmr then
  begin
    ReliveTestTick;
    Exit;
  end;
  FReliveTimer.Enabled := False;
  QueueRelive;
end;

procedure TMainForm.ReliveAsync(Data: PtrInt);
var
  phase: Integer;
  later: Boolean;
begin
  FReliveQueued := False;
  if Application.Terminated or FQuitting then
    Exit;
  if not CanRebuild(later) then
  begin
    if FRebuilding then
      Exit;
    // hoãn: việc trên luồng giao diện đang chạy hoặc hộp thoại modal đang mở → FReliveTimer thử lại, hết vướng thì tự
    // dựng lại (không hỏi mở lại app, không ngắt việc đang chạy)
    if FReliveTimer = nil then
    begin
      FReliveTimer := TTimer.Create(Self);
      FReliveTimer.Interval := 500;
      FReliveTimer.OnTimer := @ReliveRetry;
    end;
    FReliveTimer.Enabled := True;
    if not FRelivePending then
      ReliveLogLine(Format('pending lang=%s zoom=%d reason=%s', [FSettings.Lang, FSettings.UiZoom,  {noi18n}
        IfThen(later, 'busy', 'modal')]));  {noi18n}
    FRelivePending := True;
    if LblStatus <> nil then
      if later then
        LblStatus.Caption := _('Ngôn ngữ / cỡ chữ mới sẽ áp dụng ngay khi xử lý xong việc đang chạy.')
      else
        LblStatus.Caption := _('Đã lưu. Ngôn ngữ / cỡ chữ mới sẽ áp dụng khi đóng hộp thoại đang mở.');
    Exit;
  end;
  phase := 0;
  try
    I18nInit(FSettings.Lang);
    UiZoom := FSettings.UiZoom;
    phase := RebuildUI;   // 2 = đã huỷ giao diện cũ
    if FRelivePending then
    begin
      FRelivePending := False;
      ReliveLogLine(Format('applied-after-pending lang=%s zoom=%d uifields=%s', [CurLang, UiZoom,  {noi18n}
        IfThen(CheckUiFields = '', 'ok', CheckUiFields)]));  {noi18n}
    end;
  except
    on E: Exception do
    begin
      if phase < 2 then
        phase := 2;   // RebuildUI ném lỗi thì không biết đã huỷ tới đâu – coi như giao diện hỏng
      MessageDlg(AppName, _('Không áp dụng ngay được ngôn ngữ / cỡ chữ mới: ') + E.Message + LineEnding + LineEnding +
        _('tFolderAudit sẽ mở lại để áp dụng.'), mtWarning, [mbOK], 0);
      FQuitting := True;
      if RelaunchSelf then
        Close
      else
        Application.Terminate;
    end;
  end;
end;

{ mục menu tạo bằng NewItem (Owner = nil) không nằm trong cây sở hữu – chỉ nằm trong cây Items của menu }
procedure AddMenuItems(L: TFPList; M: TMenuItem);
var
  j: Integer;
begin
  for j := 0 to M.Count - 1 do
  begin
    if L.IndexOf(M.Items[j]) < 0 then
      L.Add(M.Items[j]);
    AddMenuItems(L, M.Items[j]);
  end;
end;

{ huỷ mọi component của form trừ các đồng hồ giữ việc & khay; xong thì gán nil mọi trường giao diện còn trỏ vào cái đã huỷ }
procedure TMainForm.DestroyUi;
var
  freed: TFPList;
  keep: TFPList;

  procedure Collect(C: TComponent);
  var
    j: Integer;
  begin
    freed.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      Collect(C.Components[j]);
    if C is TMenu then
      AddMenuItems(freed, TMenu(C).Items);
    if C is TWinControl then
      for j := 0 to TWinControl(C).ControlCount - 1 do
        if freed.IndexOf(TWinControl(C).Controls[j]) < 0 then
          Collect(TWinControl(C).Controls[j]);
  end;

  function Kept(C: TComponent): Boolean;
  begin
    Result := keep.IndexOf(C) >= 0;
  end;

  procedure KeepIt(C: TComponent);
  var
    j: Integer;
  begin
    if C = nil then
      Exit;
    keep.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      KeepIt(C.Components[j]);
  end;

var
  i: Integer;
  p: PPointer;
  c: TComponent;
begin
  freed := TFPList.Create;
  keep := TFPList.Create;
  try
    // đồng hồ giữ việc: quét / kiểm tra file vừa đổi / cập nhật / Di chuyển… / gom lệnh Explorer / quét chờ / bật theo dõi
    KeepIt(Timer);
    KeepIt(CheckTimer);
    KeepIt(UpdTimer);
    KeepIt(MovedTimer);
    KeepIt(FBatchTimer);
    KeepIt(FPendTimer);
    KeepIt(FOrgStartTmr);
    KeepIt(FReliveTimer);
    KeepIt(FReliveTestTmr);
    if Tray <> nil then
    begin
      KeepIt(Tray);
      KeepIt(Tray.PopUpMenu);   // mục menu khay thuộc menu (Owner) → giữ cả
    end;
    for i := 0 to ComponentCount - 1 do
      if not Kept(Components[i]) then
        Collect(Components[i]);
    // huỷ từ cuối – component huỷ thì tự rời danh sách của chủ (và có thể kéo theo con), nên tìm lại mỗi lượt
    repeat
      c := nil;
      for i := ComponentCount - 1 downto 0 do
        if not Kept(Components[i]) then
        begin
          c := Components[i];
          Break;
        end;
      if c <> nil then
        c.Free;
    until c = nil;
    // control còn gắn vào form mà không thuộc form (hiếm) cũng huỷ
    for i := ControlCount - 1 downto 0 do
      if not Kept(Controls[i]) then
        Controls[i].Free;
    { xoá con trỏ cũ: trường giao diện (khối FUiFirst…FUiLast – chỉ trường kiểu component) còn trỏ vào component vừa
      huỷ thì gán nil – BuildUI gán lại cái nó tạo; cái tạo có điều kiện thành nil thay vì trỏ vào vùng nhớ đã giải
      phóng. Không quét ngoài khối: trường số / chuỗi / mảng động không bao giờ bị ghi đè }
    p := PPointer(@FUiFirst);
    Inc(p);
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (freed.IndexOf(p^) >= 0) then
        p^ := nil;
      Inc(p);
    end;
  finally
    keep.Free;
    freed.Free;
  end;
end;

{ kiểm tra khối trường giao diện (chạy thử – TFA_RELIVE_LOG): mọi ô giữa FUiFirst và FUiLast là nil hoặc trỏ tới một
  component còn sống thuộc form (Owner nằm trong cây sở hữu của form) – phát hiện trường không phải component lọt vào
  khối, hoặc con trỏ treo (mục menu tính theo cây Items). Trả về '' nếu ổn, không thì mô tả ô sai đầu tiên }
function TMainForm.CheckUiFields: string;
var
  live: TFPList;
  p: PPointer;
  n: Integer;

  procedure Collect(C: TComponent);
  var
    j: Integer;
  begin
    live.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      Collect(C.Components[j]);
    if C is TMenu then
      AddMenuItems(live, TMenu(C).Items);
  end;

begin
  Result := '';
  if PtrUInt(@FUiLast) <= PtrUInt(@FUiFirst) then
    Exit('FUiLast <= FUiFirst');  {noi18n}
  live := TFPList.Create;
  try
    Collect(Self);
    p := PPointer(@FUiFirst);
    Inc(p);
    n := 0;
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (live.IndexOf(p^) < 0) then
        Exit(Format('slot %d (offset %d): %p is not a live component of the form', [n,  {noi18n}
          PtrUInt(p) - PtrUInt(Self), p^]));
      Inc(p);
      Inc(n);
    end;
  finally
    live.Free;
  end;
end;

{ dựng lại giao diện theo ngôn ngữ / cỡ chữ hiện tại; trả về 2 khi xong }
function TMainForm.RebuildUI: Integer;
var
  snap: TUiSnap;
  ws: TWindowState;
  scanning, wasUpd: Boolean;
  focusDir: TDirNode;
  expanded: array of TDirNode;
  topRefs: TFileRefArray;
  types, cats, ages: TStatRowArray;
  n: PVirtualNode;
  pd: PNodeData;
  i, dropped: Integer;
begin
  Result := 0;
  FRebuilding := True;
  snap := TUiSnap.Create;
  try
    // 1. chụp trạng thái
    snap.Capture(Self);
    ws := WindowState;
    scanning := (FJob <> nil) or (FRescanJob <> nil);
    wasUpd := (UpdTimer <> nil) and UpdTimer.Enabled;
    focusDir := nil;
    expanded := nil;
    if (Tree <> nil) and (FRoot <> nil) then
    begin
      n := Tree.FocusedNode;
      if n <> nil then
      begin
        pd := Tree.GetNodeData(n);
        if pd <> nil then
          focusDir := pd^.Dir;
      end;
      // nhánh đang mở (cha trước con – thứ tự duyệt cây)
      n := Tree.GetFirstNoInit;
      while n <> nil do
      begin
        if (vsInitialized in n^.States) and (vsExpanded in n^.States) then
        begin
          pd := Tree.GetNodeData(n);
          if (pd <> nil) and (pd^.Kind = nkDir) and (pd^.Dir <> nil) then
          begin
            SetLength(expanded, Length(expanded) + 1);
            expanded[High(expanded)] := pd^.Dir;
          end;
        end;
        n := Tree.GetNextNoInit(n);
      end;
    end;
    Result := 1;

    // 2. huỷ giao diện cũ (việc dài / dữ liệu của panel → tfa_services)
    DisableAutoSizing;
    {$IFDEF WINDOWS}
    SendMessage(Handle, WM_SETREDRAW_, 0, 0);   // Windows: không vẽ dở dang trong lúc huỷ / dựng (đỡ nháy)
    {$ENDIF}
    try
      Result := 2;
      // số liệu suy ra từ mô hình (file lớn nhất, loại, tuổi) – giữ lại, không tính lại trên cây lớn
      topRefs := FTopRefs;
      types := FTypes;
      cats := FCats;
      ages := FAges;
      SvcRebuilding := True;
      try
        // như lúc đóng cửa sổ: bảng / bản đồ không còn giữ con trỏ vào mô hình (mô hình FRoot giữ nguyên)
        ClearLists;
        Tree.Clear;
        if Tm <> nil then
        begin
          Tm.Selected := nil;
          Tm.Root := nil;
        end;
        DestroyUi;
      finally
        SvcRebuilding := False;
      end;
      // mảng động component (ngoài khối trường giao diện) – BuildUI tạo lại
      FSetChk := nil;
      FSetCmb := nil;
      LblLink := nil;
      LnkMove := nil;
      LnkAbout := nil;
      LblMcpCli := nil;
      FCrumbDirs := nil;

      // 3. dựng lại
      BuildUI;
      LayoutHeader(nil);
      LayoutTool(nil);
      LayoutInfo(nil);
      LayoutStatus(nil);
      SetTrayCaptions;
    finally
      EnableAutoSizing;
      {$IFDEF WINDOWS}
      SendMessage(Handle, WM_SETREDRAW_, 1, 0);
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_FRAME or RDW_INVALIDATE or RDW_ALLCHILDREN);
      {$ENDIF}
    end;
    dropped := SvcDropAll;   // việc không có panel nào nhận (không nên có) – dừng đúng cách

    // 4. nạp lại dữ liệu & khôi phục trạng thái
    snap.Restore(Self);
    FNavLock := True;
    try
      if FRoot <> nil then
      begin
        FilterRecompute;
        UpdateExclLabel;
        Tree.BeginUpdate;
        try
          Tree.Clear;
          Tree.RootNodeCount := 1;
        finally
          Tree.EndUpdate;
        end;
        Tm.Selected := nil;
        TmSetRoot(FRoot);
        Tm.ModelChanged;
        for i := 0 to High(expanded) do
        begin
          n := RevealDir(expanded[i], False);
          if n <> nil then
            Tree.Expanded[n] := True;
        end;
        if focusDir <> nil then
          RevealDir(focusDir, True)
        else if Tree.GetFirst <> nil then
        begin
          Tree.FocusedNode := Tree.GetFirst;
          Tree.Selected[Tree.GetFirst] := True;
        end;
        RestoreDerived(topRefs, types, cats, ages);
        UpdateSummary;
        RefreshTrend;
      end;
    finally
      FNavLock := False;
    end;
    NavUpdateButtons;
    if scanning then
    begin
      SetBusy(True);
      if FJob <> nil then
      begin
        LblSum.Caption := _('Đang quét…');
        if FScanSet <> '' then
          LblSum2.Caption := FScanSet
        else
          LblSum2.Caption := FJob.Path;
      end;
      Timer.Enabled := True;
      TimerTick(nil);   // thanh trạng thái: tiến độ quét ngay
    end
    else
    begin
      if FUpdReady then
        LblStatus.Caption := Format(_('Đã tải bản mới %s – sẽ khởi động lại khi quét xong.'), [FUpdInfo.Version])
      else if (FInstThread <> nil) and wasUpd then
        LblStatus.Caption := Format(_('Đang tải bản mới %s ở nền…'), [FUpdInfo.Version])
      else
        LblStatus.Caption := _('Đã áp dụng ngôn ngữ và cỡ chữ mới.');
    end;
    PagesChange(nil);
    RefreshVerBtn;
    if (OrgPanel <> nil) and (OrgPanel.WatchCount > 0) then
      OrgWatchChange(nil);   // biểu tượng khay: gợi ý theo ngôn ngữ mới
    if WindowState <> ws then
      WindowState := ws;
    if dropped > 0 then
      LblStatus.Caption := LblStatus.Caption + Format(' (%d)', [dropped]);  {noi18n}
    Application.QueueAsyncCall(@ReliveRepaint, 0);
    Result := 2;
  finally
    snap.Free;
    FRebuilding := False;
  end;
end;

{ sau khi bố cục đã xong: GTK2 có thể để control tạo trong lúc cửa sổ đang hiện ở cỡ mặc định – sắp xếp lại các thanh }
procedure TMainForm.ReliveRepaint(Data: PtrInt);
begin
  if FRebuilding or (Header = nil) then
    Exit;
  LayoutHeader(nil);
  LayoutTool(nil);
  LayoutInfo(nil);
  LayoutStatus(nil);
  Invalidate;
end;

{ chạy thử (chỉ khi đặt biến môi trường): TFA_RELANG=en,vi,en · TFA_REZOOM=125,100 · TFA_RELIVE_EVERY=<ms> (mặc định
  2000) · TFA_RELIVE_LOG=<tệp> ghi mỗi lượt: thời gian dựng, RSS, số việc đang cất, đang quét, kiểm tra khối trường giao
  diện · TFA_RELIVE_QUIT=<ms> đóng app sau lượt cuối (đo rò bộ nhớ bằng bản -gh) }
procedure TMainForm.ReliveLogLine(const S: string);
var
  f: TextFile;
begin
  if FReliveLog = '' then
    Exit;
  AssignFile(f, FReliveLog);
  try
    if FileExists(FReliveLog) then
      Append(f)
    else
      Rewrite(f);
    WriteLn(f, S);
    CloseFile(f);
  except
  end;
end;

{ chạy thử TFA_RELIVE_DLG=<ms>: mở một hộp thoại modal (ngay trước lượt đổi đầu tiên), tự đóng sau <ms> – đổi ngôn ngữ / cỡ chữ
  lúc hộp đang mở phải hoãn (log "pending … reason=modal") rồi tự áp dụng khi hộp đóng ("applied-after-pending") }
procedure TMainForm.ReliveDlgShow(Data: PtrInt);
var
  d: TForm;
  t: TTimer;
  l: TLabel;
begin
  d := TForm.CreateNew(nil);
  try
    d.Caption := 'TFA_RELIVE_DLG';  {noi18n}
    d.Position := poMainFormCenter;
    d.Width := 360;
    d.Height := 120;
    l := TLabel.Create(d);
    l.Parent := d;
    l.Left := 16;
    l.Top := 16;
    l.Caption := 'Modal test dialog (auto close)';  {noi18n}
    t := TTimer.Create(d);
    t.Interval := StrToIntDef(GetEnvironmentVariable('TFA_RELIVE_DLG'), 4000);
    t.OnTimer := @ReliveDlgClose;
    ReliveLogLine('dialog open');  {noi18n}
    d.ShowModal;
    ReliveLogLine('dialog closed');  {noi18n}
  finally
    d.Free;
  end;
end;

procedure TMainForm.ReliveDlgClose(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  TForm(TTimer(Sender).Owner).ModalResult := mrCancel;
end;

procedure TMainForm.ReliveTestTick;
var
  ln, lg, zm, rss: string;
  p, k: Integer;
  t0: QWord;
  sl: TStringList;
  f: TextFile;
begin
  if FReliveSteps = nil then
  begin
    lg := GetEnvironmentVariable('TFA_RELANG');
    zm := GetEnvironmentVariable('TFA_REZOOM');
    FReliveSteps := TStringList.Create;
    if (lg = '') and (zm = '') then
      Exit;
    sl := TStringList.Create;
    try
      sl.CommaText := lg;
      for k := 0 to sl.Count - 1 do
        FReliveSteps.Add(sl[k] + '|');
      sl.CommaText := zm;
      for k := 0 to sl.Count - 1 do
        if k < FReliveSteps.Count then
          FReliveSteps[k] := FReliveSteps[k] + sl[k]
        else
          FReliveSteps.Add('|' + sl[k]);
    finally
      sl.Free;
    end;
    FReliveLog := GetEnvironmentVariable('TFA_RELIVE_LOG');
    if FReliveLog <> '' then   // khối trường giao diện sau BuildUI lần đầu
      with TStringList.Create do
        try
          Add(Format('start win=%dx%d tool=%d uifields=', [Width, Height, Tool.Width]) + IfThen(CheckUiFields = '', 'ok', CheckUiFields));  {noi18n}
          SaveToFile(FReliveLog);
        finally
          Free;
        end;
    FReliveAt := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('TFA_RELIVE_EVERY'), 2000)) + 3000;
    if GetEnvironmentVariable('TFA_RELIVE_DLG') <> '' then
      FReliveDlgAt := FReliveAt - 1000;
    Exit;
  end;
  if (FReliveDlgAt > 0) and (GetTickCount64 >= FReliveDlgAt) then
  begin
    FReliveDlgAt := 0;
    Application.QueueAsyncCall(@ReliveDlgShow, 0);
  end;
  if (FReliveSteps.Count = 0) or (GetTickCount64 < FReliveAt) then
  begin
    if (FReliveSteps.Count = 0) and (FReliveAt > 0) and (GetEnvironmentVariable('TFA_RELIVE_QUIT') <> '') and
      (GetTickCount64 > FReliveAt + QWord(StrToIntDef(GetEnvironmentVariable('TFA_RELIVE_QUIT'), 3000))) then
    begin
      FReliveAt := 0;
      FQuitting := True;
      Close;
    end;
    Exit;
  end;
  ln := FReliveSteps[0];
  FReliveSteps.Delete(0);
  p := Pos('|', ln);
  lg := Copy(ln, 1, p - 1);
  zm := Copy(ln, p + 1, MaxInt);
  if lg <> '' then
    FSettings.Lang := lg;
  if zm <> '' then
    FSettings.UiZoom := StrToIntDef(zm, FSettings.UiZoom);
  t0 := GetTickCount64;
  ReliveAsync(0);
  if FRelivePending then
  begin
    FReliveAt := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('TFA_RELIVE_EVERY'), 2000));
    Exit;   // hoãn – dòng "pending" đã ghi; lượt áp dụng ghi "applied-after-pending"
  end;
  rss := '';
  {$IFDEF LINUX}
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile('/proc/self/status');  {noi18n}
      for k := 0 to sl.Count - 1 do
        if Copy(sl[k], 1, 6) = 'VmRSS:' then  {noi18n}
          rss := Trim(Copy(sl[k], 7, MaxInt));
    except
    end;
  finally
    sl.Free;
  end;
  {$ENDIF}
  if FReliveLog <> '' then
  begin
    AssignFile(f, FReliveLog);
    try
      if FileExists(FReliveLog) then
        Append(f)
      else
        Rewrite(f);
      ln := '';   // việc dài đang chạy sau lượt dựng lại
      if PermPanel.Busy then ln := ln + 'perm,';  {noi18n}
      if DupPanel.Busy then ln := ln + 'dup,';  {noi18n}
      if TypePanel.Busy then ln := ln + 'type,';  {noi18n}
      if CmpPanel.Busy then ln := ln + 'cmp,';  {noi18n}
      if CopyPanel.Busy then ln := ln + 'copy,';  {noi18n}
      if OrgPanel.Busy then ln := ln + 'org,';  {noi18n}
      if SecPanel.Busy then ln := ln + 'sec,';  {noi18n}
      if OwnerPanel.Busy then ln := ln + 'owner,';  {noi18n}
      WriteLn(f, Format('step lang=%s zoom=%d ms=%d rss=%s win=%dx%d tool=%d scanning=%s busy=%s watch=%d parked=%d comps=%d uifields=%s',  {noi18n}
        [CurLang, UiZoom, GetTickCount64 - t0, rss, Width, Height, Tool.Width, BoolToStr((FJob <> nil) or (FRescanJob <> nil), True), ln,
        OrgPanel.WatchCount, SvcParkedCount, ComponentCount, IfThen(CheckUiFields = '', 'ok', CheckUiFields)]));
      CloseFile(f);
    except
    end;
  end;
  FReliveAt := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('TFA_RELIVE_EVERY'), 2000));
end;

procedure TMainForm.ChkFilesChange(Sender: TObject);
begin
  FSettings.ShowFiles := ChkFiles.Checked;
  if FRoot <> nil then
  begin
    Tree.BeginUpdate;
    try
      Tree.Clear;
      Tree.RootNodeCount := 1;
    finally
      Tree.EndUpdate;
    end;
  end;
end;

procedure TMainForm.ChkShellChange(Sender: TObject);
begin
  FSettings.ShellMenu := ChkShell.Checked;
end;

procedure TMainForm.CbPathKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    StartScan(CbPath.Text);
  end;
end;

end.
