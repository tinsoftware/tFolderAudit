{ tFolderAudit – thẻ "Phân quyền" trong giao diện: lập ma trận người dùng × thư mục (CHỈ ĐỌC, chạy nền),
  xem dạng lưới tô màu theo level nguồn, xem chi tiết ô, xuất HTML / CSV. }
unit tfa_permpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Spin, Grids, Graphics, Dialogs, Forms, Types, Menus,
  tfa_perm, tfa_profiles, tfa_ui, tfa_permview, tfa_permprof, tfa_permexport, tfa_model;

type
  TGetRootFunc = function: string of object;
  { cây dung lượng đã quét (nil = chưa có / đang quét) và thời điểm quét – để ghi dung lượng ở tiêu đề thư mục }
  TGetSizeTreeFunc = function(out ScanTime: TDateTime): TDirNode of object;

  TPermThread = class(TThread)
  private
    FRoot: string;
    FOpt: TPermOptions;
    FMsg: string;
    procedure DoMsg;
    procedure Progress(const Msg: string);
  protected
    procedure Execute; override;
  public
    Matrix: TPermMatrix;
    Error: string;
    History: Boolean;   // so sánh với lần kiểm tra trước + lưu ảnh chụp quyền
    SaveSnap: Boolean;  // False khi lập lại chỉ vì đổi cách xem (mở / thu nhánh, ngoài phạm vi)
    OnMsg: TGetStrProc;
    constructor Create(const ARoot: string; const AOpt: TPermOptions);
  end;

  TPermPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TGetRootFunc;
    FGetTree: TGetSizeTreeFunc;
    FMatrix: TPermMatrix;    // bản đang hiển thị (đã sắp xếp, bỏ mục ẩn)
    FFull: TPermMatrix;      // bản đầy đủ của lần đọc quyền
    FOpt: TPermOptions;      // cách hiển thị (thứ tự, cột / mục ẩn, phần không xuất) của hồ sơ đang dùng
    FProfile: string;        // hồ sơ phân quyền đang dùng
    CbProfile: TComboBox;
    BtnProfile, BtnView: TTfaButton;
    PopProfile, PopView: TPopupMenu;
    FLoading: Boolean;
    FExpFmt: TPermExportFmt;
    FThread: TPermThread;
    FOldThread: TPermThread;   // luồng đã xong, giải phóng ở lần chạy sau (không tự giải phóng trong OnTerminate)
    FColors: string;
    Bar1, Bar2, ViewBar, DetailBar: TPanel;
    BtnVMatrix, BtnVRisk, BtnVChg, BtnHead: TTfaButton;
    LvList: TListView;
    FView: Integer;          // 0 ma trận · 1 ngoại lệ & rủi ro · 2 thay đổi
    SpDepth: TSpinEdit;
    EdDepthAt, EdUserMap: TEdit;
    ChkLdap, ChkAdmins, ChkClean: TCheckBox;
    BtnRun, BtnExport, BtnMap, BtnMapClear, BtnColorsReset: TTfaButton;
    Swatches: array[1..6] of TPanel;
    LblRoot, LblStatus, LblDetail: TLabel;
    Grid: TDrawGrid;
    Empty: TLabel;
    // thao tác trực quan: chuột phải / nhấp đúp trên ma trận, sửa họ tên tại chỗ, ngoài phạm vi kiểm tra
    PopGrid, PopScope: TPopupMenu;
    FPopFolder, FPopRow: Integer;
    FMouseX, FMouseY: Integer;
    InEdit: TEdit;
    FEditRow, FEditCol: Integer;
    FEdits: TStringList;     // tài khoản → "họ tên<TAB>phòng ban" (sửa tại chỗ, chưa lưu vào file)
    FSkipDirs, FSkipUsers: string;
    BtnMapSave, BtnScope: TTfaButton;
    procedure BuildUI;
    function FolderAt(aCol, aRow: Integer): Integer;
    function RowKey(R: Integer): string;
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure GridDblClick(Sender: TObject);
    procedure CleanChange(Sender: TObject);
    procedure GridKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure PopItem(Pop: TPopupMenu; const Cap: string; ATag: Integer; AEnabled: Boolean; Handler: TNotifyEvent;
      const AIcon: string = ''; AColor: Char = 'D');
    procedure FolderMenuClick(Sender: TObject);
    procedure RowMenuClick(Sender: TObject);
    procedure ScopeClick(Sender: TObject);
    procedure ScopeItemClick(Sender: TObject);
    procedure SetBranchDepth(const Rel: string; D: Integer);
    function BranchDepth(const Rel: string): Integer;
    procedure Rerun;
    procedure StartEdit(R, C: Integer);
    procedure EndEdit(Commit: Boolean);
    procedure InEditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure InEditExit(Sender: TObject);
    procedure ApplyEdits;
    procedure MapSaveClick(Sender: TObject);
    procedure UpdateScopeButton;
    procedure LayoutBar1(Sender: TObject);
    procedure LayoutBar2(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure MapClick(Sender: TObject);
    procedure MapClearClick(Sender: TObject);
    procedure SwatchClick(Sender: TObject);
    procedure ColorsResetClick(Sender: TObject);
    procedure ThreadMsg(const S: string);
    procedure ThreadDone(Sender: TObject);
    procedure FillGrid;
    procedure SetView(V: Integer);
    procedure ViewClick(Sender: TObject);
    procedure LayoutViewBar(Sender: TObject);
    procedure HeadClick(Sender: TObject);
    procedure FillList;
    procedure ListDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure UpdateSwatches;
    function LevelColor(L: Integer): TColor;
    function Ancestor(F, L: Integer): Integer;
    procedure GridDrawCell(Sender: TObject; aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
    procedure GridSelectCell(Sender: TObject; aCol, aRow: Integer; var CanSelect: Boolean);
    procedure GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure SaveOptions;
    function CurrentOptions: TPermOptions;
    function GatherOptions: TPermOptions;
    procedure LoadProfile(const AName: string);
    procedure FillProfiles;
    procedure ProfileChange(Sender: TObject);
    procedure ProfileBtnClick(Sender: TObject);
    procedure ProfileMenuClick(Sender: TObject);
    procedure ViewBtnClick(Sender: TObject);
    procedure ViewMenuClick(Sender: TObject);
    procedure RebuildView;
    procedure ViewChanged;
    procedure MoveRow(R, Delta: Integer);
    procedure MoveFolder(F, Delta: Integer);
    procedure SortByCol(C: Integer);
    procedure ToggleCol(const Key: string);
    procedure AttachSizes;
    procedure UpdateHeadHeights;
    procedure TakeParked;
  public
    procedure SizesChanged;
    property OnGetSizeTree: TGetSizeTreeFunc read FGetTree write FGetTree;
    constructor CreatePanel(AOwner: TComponent; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
    destructor Destroy; override;
    procedure RootChanged;
    procedure Run(SaveSnap: Boolean = True);
    function Busy: Boolean;
    procedure StopAndWait;
  end;

implementation

uses
  Math, StrUtils, LCLType, tfa_combo, tfa_permhtml, tfa_permxlsx, tfa_permrisk, tfa_permsnap, tfa_acl, tfa_sys, tfa_fmt, tfa_scan, tfa_rephead, tfa_headform, tfa_permcodeform, tfa_i18n, tfa_pro, tfa_proform, tfa_services;

type
  { giữ lần đọc quyền đang chạy + ma trận đang xem + họ tên sửa tại chỗ chưa lưu khi dựng lại cửa sổ chính
    (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TPermPark = class(TSvcThreadPark)
    Full: TPermMatrix;
    Edits: TStringList;
    Opt: TPermOptions;
    Profile, SkipDirs, SkipUsers: string;
    View: Integer;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

const
  PARK_PERM = 'permpanel';  {noi18n}

procedure TPermPark.StopThread;
begin
  // không dừng giữa chừng được (gọi hệ thống) – chờ luồng xong, bỏ kết quả
  TPermThread(Th).OnMsg := nil;
end;

destructor TPermPark.Destroy;
var
  m: TPermMatrix;
begin
  m := nil;
  if Th <> nil then
  begin
    StopThread;
    Th.WaitFor;
    m := TPermThread(Th).Matrix;
  end;
  inherited Destroy;   // giải phóng luồng
  m.Free;
  Full.Free;
  Edits.Free;
end;

const
  FIXEDCOLS = 3;

function ColorToHex(C: TColor): string;
var
  rgb: LongInt;
begin
  rgb := ColorToRGB(C);
  Result := '#' + IntToHex(Red(rgb), 2) + IntToHex(Green(rgb), 2) + IntToHex(Blue(rgb), 2);
end;

{ ---------- chữ có ký hiệu (↳ ⛔ ▸ ✕): Exo 2 / Chakra Petch không có → vẽ ký hiệu bằng phông hệ thống (tGKIT §4) ---------- }

function PermSymFont: string;
begin
  {$IFDEF WINDOWS}
  Result := 'Segoe UI Symbol';
  {$ELSE}
  Result := 'DejaVu Sans';
  {$ENDIF}
end;

{ số byte UTF-8 của ký hiệu tại T[I] (mũi tên, hình học, ⛔ ✕… từ U+2190; emoji), 0 nếu là chữ thường }
function PermSymLen(const T: string; I: Integer): Integer;
begin
  Result := 0;
  if (I + 2 <= Length(T)) and (T[I] = #$E2) and (Ord(T[I + 1]) >= $86) then  {noi18n}
    Result := 3
  else if (I + 3 <= Length(T)) and (Ord(T[I]) >= $F0) then
    Result := 4;
end;

{ vẽ T từ (X, Y), đoạn ký hiệu đổi sang phông ký hiệu; Clip: cắt theo R (TextRect); trả về bề rộng }
function SymDraw(Cv: TCanvas; const R: TRect; X, Y: Integer; const T: string; Clip, Measure: Boolean): Integer;
var
  i, j, n: Integer;
  base, seg: string;
begin
  Result := 0;
  base := Cv.Font.Name;
  i := 1;
  while i <= Length(T) do
  begin
    n := PermSymLen(T, i);
    if n > 0 then
    begin
      seg := Copy(T, i, n);
      Inc(i, n);
      Cv.Font.Name := PermSymFont;
    end
    else
    begin
      j := i;
      while (j <= Length(T)) and (PermSymLen(T, j) = 0) do
        Inc(j);
      seg := Copy(T, i, j - i);
      i := j;
      Cv.Font.Name := base;
    end;
    if not Measure then
    begin
      if Clip then
        Cv.TextRect(R, X + Result, Y, seg)
      else
        Cv.TextOut(X + Result, Y, seg);
    end;
    Inc(Result, Cv.TextWidth(seg));
  end;
  Cv.Font.Name := base;
end;

{ ---------- luồng nền ---------- }

constructor TPermThread.Create(const ARoot: string; const AOpt: TPermOptions);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FRoot := ARoot;
  FOpt := AOpt;
end;

procedure TPermThread.DoMsg;
begin
  if Assigned(OnMsg) then
    OnMsg(FMsg);
end;

procedure TPermThread.Progress(const Msg: string);
begin
  FMsg := Msg;
  Synchronize(@DoMsg);
end;

procedure TPermThread.Execute;
begin
  try
    Matrix := BuildPermMatrix(FRoot, FOpt, @Progress);
    if History then
    begin
      AttachPermCompare(Matrix, FindPrevPermSnapshot(Matrix));
      if SaveSnap then
        SavePermSnapshot(Matrix);
    end;
  except
    on E: Exception do
      Error := E.Message;
  end;
end;

{ ---------- thẻ ---------- }

constructor TPermPanel.CreatePanel(AOwner: TComponent; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
begin
  inherited Create(AOwner);
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  FColors := FSettings.PermColors;
  FSkipDirs := FSettings.PermSkipDirs;
  FSkipUsers := FSettings.PermSkipUsers;
  FOpt := DefaultPermOptions;
  FOpt.Depth := FSettings.PermDepth;
  FOpt.DepthAt := FSettings.PermDepthAt;
  FOpt.UserMap := FSettings.PermUserMap;
  FOpt.Colors := FSettings.PermColors;
  FOpt.SkipDirs := FSettings.PermSkipDirs;
  FOpt.SkipUsers := FSettings.PermSkipUsers;
  FOpt.UseLdap := FSettings.PermLdap;
  FOpt.ShowAdmins := FSettings.PermAdmins;
  FOpt.Head := FSettings.PermHead;
  FProfile := PermProfileEnsure(FOpt);   // lần đầu: hồ sơ "Mặc định" lấy từ thiết lập cũ
  FEdits := TStringList.Create;
  FEdits.CaseSensitive := False;
  FEdits.NameValueSeparator := #1;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
  LoadProfile(FProfile);
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần đọc quyền đang chạy / ma trận đang xem từ tfa_services }
procedure TPermPanel.TakeParked;
var
  pk: TPermPark;
  done: Boolean;
begin
  pk := TPermPark(SvcTake(PARK_PERM));
  if pk = nil then
    Exit;
  try
    if pk.Profile <> FProfile then
      LoadProfile(pk.Profile);
    FOpt := pk.Opt;
    FSkipDirs := pk.SkipDirs;
    FSkipUsers := pk.SkipUsers;
    FView := pk.View;
    if pk.Edits <> nil then
      FEdits.Assign(pk.Edits);
    FFull := pk.Full;
    pk.Full := nil;
    FThread := TPermThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  UpdateScopeButton;
  RootChanged;
  if FFull <> nil then
  begin
    AttachSizes;
    RebuildView;
  end;
  if FThread <> nil then
  begin
    FThread.OnMsg := @ThreadMsg;
    LblStatus.Caption := _('Đang đọc danh sách quyền…');
    BtnRun.Enabled := False;
    BtnExport.Enabled := False;
    Screen.Cursor := crAppStart;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TPermPanel.Destroy;
var
  pk: TPermPark;
begin
  if SvcRebuilding then
  begin
    EndEdit(True);
    pk := TPermPark.Create;
    if FThread <> nil then
      FThread.OnMsg := nil;
    pk.Hold(FThread);
    FThread := nil;
    pk.Full := FFull;
    FFull := nil;
    pk.Edits := FEdits;
    FEdits := nil;
    pk.Opt := FOpt;
    pk.Profile := FProfile;
    pk.SkipDirs := FSkipDirs;
    pk.SkipUsers := FSkipUsers;
    pk.View := FView;
    SvcPark(PARK_PERM, pk);
    if Screen.Cursor = crAppStart then
      Screen.Cursor := crDefault;
  end;
  StopAndWait;
  FreeAndNil(FMatrix);
  FreeAndNil(FFull);
  FreeAndNil(FEdits);
  inherited Destroy;
end;

function TPermPanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TPermPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    // không dừng giữa chừng được (gọi hệ thống) – chờ luồng xong, bỏ kết quả
    FThread.OnTerminate := nil;
    FThread.OnMsg := nil;
    FThread.WaitFor;
    FreeAndNil(FThread.Matrix);
    FreeAndNil(FThread);
  end;
  if FOldThread <> nil then
  begin
    FOldThread.WaitFor;
    FreeAndNil(FOldThread);
  end;
end;

function MkLabel(AParent: TWinControl; const Cap: string; Bold: Boolean = False): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  if Bold then
  begin
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrInk;
  end
  else
    Result.Font.Color := ClrText;
end;

procedure TPermPanel.BuildUI;
var
  i: Integer;
  lbl: TLabel;
begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar1;

  lbl := MkLabel(Bar1, _('Hồ sơ'), True);
  lbl.Tag := 5;
  CbProfile := TComboBox.Create(Self);
  CbProfile.Parent := Bar1;
  CbProfile.Style := csDropDownList;
  CbProfile.Hint := _('Hồ sơ phân quyền: ghi nhớ độ sâu, nhánh riêng, ánh xạ họ tên, ngoài phạm vi, màu level,') + LineEnding +
    _('thông tin báo cáo và cách hiển thị (thứ tự tài khoản / thư mục, cột / mục đang ẩn). Mỗi thay đổi tự lưu vào hồ sơ đang chọn.');
  CbProfile.ShowHint := True;
  CbProfile.OnChange := @ProfileChange;
  BtnProfile := TTfaButton.Create(Self);
  BtnProfile.Parent := Bar1;
  BtnProfile.Kind := bkLight;
  BtnProfile.Icon := 'ellipsis';
  BtnProfile.IconOnly := True;
  BtnProfile.Hint := _('Lưu thành hồ sơ mới, đổi tên, xoá hồ sơ');
  BtnProfile.ShowHint := True;
  BtnProfile.OnClick := @ProfileBtnClick;
  PopProfile := TPopupMenu.Create(Self);
  PopProfile.Images := MakeImageList(Self, S(16));
  lbl := MkLabel(Bar1, _('Độ sâu'), True);
  lbl.Tag := 1;
  SpDepth := TSpinEdit.Create(Self);
  SpDepth.Parent := Bar1;
  SpDepth.MinValue := 1;
  SpDepth.MaxValue := 9;
  SpDepth.Value := EnsureRange(FSettings.PermDepth, 1, 9);
  SpDepth.Hint := _('Số level hiển thị – thư mục gốc là level 1');
  SpDepth.ShowHint := True;
  lbl := MkLabel(Bar1, _('Nhánh riêng'), True);
  lbl.Tag := 2;
  EdDepthAt := TEdit.Create(Self);
  EdDepthAt.Parent := Bar1;
  EdDepthAt.Text := FSettings.PermDepthAt;
  EdDepthAt.TextHint := _('VD: Kế toán=4; Dự án\2026=5');
  EdDepthAt.Hint := _('Độ sâu riêng cho từng nhánh (thư mục tương đối so với gốc), ngăn cách bằng ";"') + LineEnding +
    _('Cách nhanh: trên ma trận nhấp đúp tiêu đề thư mục có ▸ để xem sâu thêm 1 level, hoặc chuột phải › Thu gọn nhánh.');
  EdDepthAt.ShowHint := True;
  lbl := MkLabel(Bar1, _('Họ tên'), True);
  lbl.Tag := 3;
  EdUserMap := TEdit.Create(Self);
  EdUserMap.Parent := Bar1;
  EdUserMap.ReadOnly := True;
  EdUserMap.Text := FSettings.PermUserMap;
  EdUserMap.TextHint := _('tự lấy từ Active Directory');
  EdUserMap.Hint := _('File CSV: tài khoản;họ tên;phòng ban – ưu tiên hơn thông tin trong Active Directory');
  EdUserMap.ShowHint := True;
  BtnMap := TTfaButton.Create(Self);
  BtnMap.Parent := Bar1;
  BtnMap.Kind := bkLight;
  BtnMap.Icon := 'user-search';
  BtnMap.Caption := 'CSV…';
  BtnMap.Hint := _('Chọn file ánh xạ tài khoản → họ tên, phòng ban');
  BtnMap.ShowHint := True;
  BtnMap.OnClick := @MapClick;
  BtnMapClear := TTfaButton.Create(Self);
  BtnMapClear.Parent := Bar1;
  BtnMapClear.Kind := bkLight;
  BtnMapClear.Icon := 'x';
  BtnMapClear.IconOnly := True;
  BtnMapClear.Hint := _('Bỏ file ánh xạ');
  BtnMapClear.ShowHint := True;
  BtnMapClear.OnClick := @MapClearClick;
  BtnMapSave := TTfaButton.Create(Self);
  BtnMapSave.Parent := Bar1;
  BtnMapSave.Kind := bkLight;
  BtnMapSave.Icon := 'save';
  BtnMapSave.Caption := _('Lưu họ tên');
  BtnMapSave.Hint := _('Lưu họ tên / phòng ban đã sửa trên ma trận vào file ánh xạ CSV (dùng lại cho lần sau)');
  BtnMapSave.ShowHint := True;
  BtnMapSave.Visible := False;
  BtnMapSave.OnClick := @MapSaveClick;
  BtnRun := TTfaButton.Create(Self);
  BtnRun.Parent := Bar1;
  BtnRun.Kind := bkPrimary;
  BtnRun.Upper := True;
  BtnRun.Icon := 'shield-check';
  BtnRun.Caption := _('Lập ma trận');
  BtnRun.Hint := _('Đọc danh sách quyền (chỉ đọc – không thay đổi quyền)');
  BtnRun.ShowHint := True;
  BtnRun.OnClick := @RunClick;
  BtnExport := TTfaButton.Create(Self);
  BtnExport.Parent := Bar1;
  BtnExport.Kind := bkLight;
  BtnExport.Icon := 'file-down';
  BtnExport.Caption := _('Xuất…');
  BtnExport.Hint := _('Xuất HTML (bảng ma trận) hoặc CSV');
  BtnExport.ShowHint := True;
  BtnExport.Enabled := False;
  BtnExport.OnClick := @ExportClick;

  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alTop;
  Bar2.Top := Bar1.Height;
  Bar2.Height := S(34);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  Bar2.OnResize := @LayoutBar2;
  ChkLdap := TCheckBox.Create(Self);
  ChkLdap.Parent := Bar2;
  ChkLdap.Caption := _('Tra Active Directory');
  ChkLdap.Checked := FSettings.PermLdap;
  ChkLdap.Hint := _('Lấy họ tên, phòng ban, thành viên nhóm lồng nhau từ Active Directory.') + LineEnding +
    _('Chỉ đọc, dùng chính tài khoản Windows đang chạy, có ký số & mã hoá, giới hạn thời gian và số kết quả.');
  ChkLdap.ShowHint := True;
  ChkAdmins := TCheckBox.Create(Self);
  ChkAdmins.Parent := Bar2;
  ChkAdmins.Caption := _('Hiện tài khoản quản trị / hệ thống');
  ChkAdmins.Checked := FSettings.PermAdmins;
  ChkAdmins.Hint := 'SYSTEM, Administrators, CREATOR OWNER, Domain Admins…';
  ChkAdmins.ShowHint := True;
  lbl := MkLabel(Bar2, _('Màu level'), True);
  lbl.Tag := 4;
  for i := 1 to High(Swatches) do
  begin
    Swatches[i] := TPanel.Create(Self);
    Swatches[i].Parent := Bar2;
    Swatches[i].BevelOuter := bvNone;
    Swatches[i].BorderStyle := bsSingle;
    Swatches[i].Caption := IntToStr(i);
    Swatches[i].Font.Name := UIFontHead;
    Swatches[i].Font.Style := [fsBold];
    Swatches[i].Font.Color := ClrInk;
    Swatches[i].ParentBackground := False;
    Swatches[i].Tag := i;
    Swatches[i].Cursor := crHandPoint;
    Swatches[i].Hint := _('Bấm để đổi màu level ') + IntToStr(i);
    Swatches[i].ShowHint := True;
    Swatches[i].OnClick := @SwatchClick;
  end;
  BtnColorsReset := TTfaButton.Create(Self);
  BtnColorsReset.Parent := Bar2;
  BtnColorsReset.Kind := bkLight;
  BtnColorsReset.Icon := 'palette';
  BtnColorsReset.Caption := _('Mặc định');
  BtnColorsReset.OnClick := @ColorsResetClick;
  UpdateSwatches;

  LblRoot := MkLabel(Bar2, '');
  LblRoot.Font.Color := ClrMuted;
  LblRoot.AutoSize := False;

  ViewBar := TPanel.Create(Self);
  ViewBar.Parent := Self;
  ViewBar.Align := alTop;
  ViewBar.Top := Bar1.Height + Bar2.Height;
  ViewBar.Height := S(40);
  ViewBar.BevelOuter := bvNone;
  ViewBar.Color := ClrSoft;
  ViewBar.OnResize := @LayoutViewBar;
  BtnVMatrix := TTfaButton.Create(Self);
  BtnVMatrix.Parent := ViewBar;
  BtnVMatrix.Icon := 'table-2';
  BtnVMatrix.Caption := _('Ma trận');
  BtnVMatrix.Tag := 0;
  BtnVMatrix.OnClick := @ViewClick;
  BtnVRisk := TTfaButton.Create(Self);
  BtnVRisk.Parent := ViewBar;
  BtnVRisk.Icon := 'triangle-alert';
  BtnVRisk.Caption := _('Ngoại lệ & rủi ro');
  BtnVRisk.Tag := 1;
  BtnVRisk.Hint := _('Nhóm chung có quyền ghi, cấp trực tiếp cho người dùng, Toàn quyền, SID mồ côi, tài khoản bị vô hiệu hoá, Deny, tắt kế thừa…');
  BtnVRisk.ShowHint := True;
  BtnVRisk.OnClick := @ViewClick;
  BtnVChg := TTfaButton.Create(Self);
  BtnVChg.Parent := ViewBar;
  BtnVChg.Icon := 'git-compare';
  BtnVChg.Caption := _('@tab|Thay đổi');
  BtnVChg.Tag := 2;
  BtnVChg.Hint := _('So với lần kiểm tra trước của thư mục này (ảnh chụp quyền lưu trên máy)');
  BtnVChg.ShowHint := True;
  BtnVChg.OnClick := @ViewClick;
  BtnScope := TTfaButton.Create(Self);
  BtnScope.Parent := ViewBar;
  BtnScope.Kind := bkLight;
  BtnScope.Icon := 'eye-off';
  BtnScope.Hint := _('Thư mục / tài khoản đang để ngoài phạm vi kiểm tra – bấm để đưa trở lại');
  BtnScope.ShowHint := True;
  BtnScope.OnClick := @ScopeClick;
  PopScope := TPopupMenu.Create(Self);
  PopScope.Images := MakeImageList(Self, S(16));
  BtnView := TTfaButton.Create(Self);
  BtnView.Parent := ViewBar;
  BtnView.Kind := bkLight;
  BtnView.Icon := 'arrow-up-down';
  BtnView.Caption := _('Sắp xếp & ẩn');
  BtnView.Hint := _('Sắp xếp tài khoản / thư mục, ẩn cột họ tên / phòng ban, hiện lại mục đang ẩn.') + LineEnding +
    _('Dời vị trí: chuột phải tài khoản / tiêu đề thư mục, hoặc Alt + mũi tên. Ghi nhớ vào hồ sơ phân quyền.');
  BtnView.ShowHint := True;
  BtnView.OnClick := @ViewBtnClick;
  PopView := TPopupMenu.Create(Self);
  PopGrid := TPopupMenu.Create(Self);
  PopGrid.Images := MakeImageList(Self, S(16));
  ChkClean := TCheckBox.Create(Self);
  ChkClean.Parent := ViewBar;
  ChkClean.Caption := _('Báo cáo sạch') + ProSuffix;
  ChkClean.OnChange := @CleanChange;
  ChkClean.Checked := FSettings.PermHead.Clean;
  ChkClean.Hint := _('File xuất không ghi tên, logo, chân trang tFolderAudit');
  ChkClean.ShowHint := True;
  BtnHead := TTfaButton.Create(Self);
  BtnHead.Parent := ViewBar;
  BtnHead.Icon := 'pencil';
  BtnHead.Caption := _('Thông tin báo cáo…');
  BtnHead.Hint := _('Tiêu đề, phụ đề, số hiệu, ngày báo cáo, kính gửi, mức độ mật, đơn vị, người lập, chân trang');
  BtnHead.ShowHint := True;
  BtnHead.OnClick := @HeadClick;

  LvList := TListView.Create(Self);
  LvList.Parent := Self;
  LvList.Align := alClient;
  LvList.ViewStyle := vsReport;
  LvList.ReadOnly := True;
  LvList.RowSelect := True;
  LvList.BorderStyle := bsNone;
  LvList.Visible := False;
  LvList.OnCustomDrawItem := @ListDrawItem;
  SetView(0);

  DetailBar := TPanel.Create(Self);
  DetailBar.Parent := Self;
  DetailBar.Align := alBottom;
  DetailBar.Height := S(52);
  DetailBar.BevelOuter := bvNone;
  DetailBar.Color := ClrSoft;
  LblStatus := MkLabel(DetailBar, _('Chọn thư mục ở thanh trên rồi bấm LẬP MA TRẬN. Công cụ chỉ đọc – không thay đổi quyền.'));
  LblStatus.Font.Color := ClrMuted;
  LblStatus.SetBounds(S(10), S(6), S(1200), S(18));
  LblDetail := MkLabel(DetailBar, '');
  LblDetail.Font.Color := ClrInk;
  LblDetail.SetBounds(S(10), S(27), S(1200), S(18));

  Grid := TDrawGrid.Create(Self);
  Grid.Parent := Self;
  Grid.Align := alClient;
  Grid.BorderStyle := bsNone;
  Grid.DefaultDrawing := False;
  Grid.DefaultRowHeight := S(24);
  Grid.DefaultColWidth := S(86);
  Grid.Options := [goColSizing, goThumbTracking, goDrawFocusSelected];   // đường kẻ tự vẽ (dải level liền mạch)
  Grid.GridLineWidth := 0;
  Grid.FixedCols := 0;
  Grid.FixedRows := 0;
  Grid.ColCount := 1;
  Grid.RowCount := 1;
  Grid.GridLineColor := HexToColor('#CBD5E1');
  Grid.Font.Name := UIFontBody;
  Grid.OnDrawCell := @GridDrawCell;
  Grid.OnSelectCell := @GridSelectCell;
  Grid.OnMouseMove := @GridMouseMove;
  Grid.OnMouseDown := @GridMouseDown;
  Grid.OnDblClick := @GridDblClick;
  Grid.OnKeyDown := @GridKeyDown;
  InEdit := TEdit.Create(Self);
  InEdit.Parent := Grid;
  InEdit.Visible := False;
  InEdit.OnKeyDown := @InEditKeyDown;
  InEdit.OnExit := @InEditExit;
  FEditRow := -1;
  Grid.ShowHint := True;
  Grid.Visible := False;

  Empty := MkLabel(Self, '');
  Empty.Parent := Self;
  Empty.WordWrap := True;
  Empty.AutoSize := False;
  Empty.Align := alClient;
  Empty.BorderSpacing.Around := S(24);
  Empty.Caption :=
    _('Ma trận phân quyền: hàng = người dùng, cột = thư mục (thư mục gốc là level 1).') + LineEnding + LineEnding +
    _('• Mã quyền theo chuẩn icacls: F Toàn quyền · M Sửa · RX Đọc & thực thi · R Đọc · W Ghi · * quyền đặc biệt (xem chi tiết) · ✕ bị từ chối.') + LineEnding +
    _('  Muốn gom mã cho dễ đọc (VD R1 = R / RX): Hiển thị › Nhóm mã quyền tự đặt…') + LineEnding +
    _('• Màu ô = level của thư mục nơi quyền được đặt; chữ đậm gạch chân = đặt riêng tại thư mục đó.') + LineEnding +
    _('• Quyền qua nhóm được tự mở thành từng người, ô ghi số chú thích nhóm.') + LineEnding +
    _('• Nhấp đúp tiêu đề thư mục có ▸ để xem sâu thêm 1 level; chuột phải tiêu đề: thu gọn nhánh, đưa thư mục ra ngoài phạm vi.') + LineEnding +
    _('• Nhấp đúp ô họ tên / phòng ban để sửa (Lưu họ tên → file ánh xạ CSV); chuột phải tài khoản: đưa ra ngoài phạm vi.') + LineEnding + LineEnding +
    _('An toàn: chỉ ĐỌC danh sách quyền và thông tin tài khoản; không gọi bất kỳ lệnh sửa quyền hay sửa Active Directory nào.');
end;

procedure TPermPanel.LayoutBar1(Sender: TObject);
var
  x, i: Integer;
  c: TControl;

  procedure Put(Ctl: TControl; W: Integer);
  begin
    Ctl.SetBounds(x, (Bar1.Height - Ctl.Height) div 2, W, Ctl.Height);
    Inc(x, W + S(8));
  end;

  function LabelTag(T: Integer): TLabel;
  var
    k: Integer;
  begin
    Result := nil;
    for k := 0 to Bar1.ControlCount - 1 do
      if (Bar1.Controls[k] is TLabel) and (Bar1.Controls[k].Tag = T) then
        Exit(TLabel(Bar1.Controls[k]));
  end;

begin
  x := S(10);
  BtnRun.Height := S(32);
  BtnExport.Height := S(32);
  BtnMap.Height := S(30);
  BtnMapClear.Height := S(30);
  BtnProfile.Height := S(30);
  Put(LabelTag(5), S(44));
  Put(CbProfile, S(150));
  Put(BtnProfile, S(30));
  Inc(x, S(6));
  Put(LabelTag(1), S(52));
  Put(SpDepth, S(56));
  Put(LabelTag(2), S(84));
  Put(EdDepthAt, S(150));
  Put(LabelTag(3), S(52));
  Put(EdUserMap, S(130));
  BtnMap.FitWidth;
  Put(BtnMap, BtnMap.Width);
  Put(BtnMapClear, S(30));
  if BtnMapSave.Visible then
  begin
    BtnMapSave.Height := S(30);
    BtnMapSave.FitWidth;
    Put(BtnMapSave, BtnMapSave.Width);
  end;
  BtnExport.FitWidth;
  BtnRun.FitWidth;
  x := Max(x + S(8), Bar1.ClientWidth - BtnExport.Width - BtnRun.Width - S(26));
  Put(BtnRun, BtnRun.Width);
  Put(BtnExport, BtnExport.Width);
  for i := 0 to Bar1.ControlCount - 1 do
  begin
    c := Bar1.Controls[i];
    if c is TLabel then
      c.Top := (Bar1.Height - c.Height) div 2;
  end;
end;

procedure TPermPanel.LayoutBar2(Sender: TObject);
var
  x, i, k: Integer;
begin
  x := S(10);
  ChkLdap.SetBounds(x, S(7), S(160), S(20));
  Inc(x, S(168));
  ChkAdmins.SetBounds(x, S(7), S(250), S(20));
  Inc(x, S(258));
  for k := 0 to Bar2.ControlCount - 1 do
    if (Bar2.Controls[k] is TLabel) and (Bar2.Controls[k].Tag = 4) then
    begin
      Bar2.Controls[k].SetBounds(x, S(8), S(74), S(18));
      Inc(x, S(78));
    end;
  for i := 1 to High(Swatches) do
  begin
    Swatches[i].SetBounds(x, S(6), S(26), S(22));
    Inc(x, S(30));
  end;
  BtnColorsReset.Height := S(26);
  BtnColorsReset.FitWidth;
  BtnColorsReset.SetBounds(x + S(4), S(4), BtnColorsReset.Width, S(26));
  Inc(x, BtnColorsReset.Width + S(16));
  LblRoot.SetBounds(x, S(8), Max(S(50), Bar2.ClientWidth - x - S(10)), S(18));
end;

procedure TPermPanel.LayoutViewBar(Sender: TObject);
var
  x, i: Integer;
  b: TTfaButton;
begin
  x := S(10);
  for i := 0 to 2 do
  begin
    case i of
      0: b := BtnVMatrix;
      1: b := BtnVRisk;
    else
      b := BtnVChg;
    end;
    b.Height := S(30);
    b.FitWidth;
    b.SetBounds(x, S(5), b.Width, S(30));
    Inc(x, b.Width + S(6));
  end;
  BtnView.Height := S(30);
  BtnView.FitWidth;
  BtnView.SetBounds(x + S(10), S(5), BtnView.Width, S(30));
  Inc(x, BtnView.Width + S(16));
  if BtnScope.Visible then
  begin
    BtnScope.Height := S(30);
    BtnScope.FitWidth;
    BtnScope.SetBounds(x + S(10), S(5), BtnScope.Width, S(30));
    Inc(x, BtnScope.Width + S(16));
  end;
  BtnHead.Height := S(30);
  BtnHead.FitWidth;
  x := Max(x + S(10), ViewBar.ClientWidth - S(185) - BtnHead.Width - S(10));
  BtnHead.SetBounds(x, S(5), BtnHead.Width, S(30));
  ChkClean.SetBounds(x + BtnHead.Width + S(12), S(10), S(175), S(20));
end;

procedure TPermPanel.ViewClick(Sender: TObject);
begin
  SetView(TTfaButton(Sender).Tag);
end;

procedure TPermPanel.SetView(V: Integer);
begin
  FView := V;
  BtnVMatrix.Kind := TBtnKind(IfThen(V = 0, Ord(bkPrimary), Ord(bkLight)));
  BtnVRisk.Kind := TBtnKind(IfThen(V = 1, Ord(bkPrimary), Ord(bkLight)));
  BtnVChg.Kind := TBtnKind(IfThen(V = 2, Ord(bkPrimary), Ord(bkLight)));
  BtnVMatrix.Invalidate;
  BtnVRisk.Invalidate;
  BtnVChg.Invalidate;
  if FMatrix = nil then
    Exit;
  Grid.Visible := V = 0;
  LvList.Visible := V > 0;
  if V > 0 then
    FillList;
end;

procedure TPermPanel.ListDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var
  lv: TPermRiskLevel;
begin
  DefaultDraw := True;
  if (FView <> 1) or (FMatrix = nil) or (Item.Index > High(FMatrix.Risks)) then
    Exit;
  lv := FMatrix.Risks[Item.Index].Level;
  Sender.Canvas.Font.Color := HexToColor(RiskLevelColor(lv));
  if lv = rlHigh then
    Sender.Canvas.Font.Style := [fsBold];
end;

procedure TPermPanel.FillList;

  procedure Cols(const Names: array of string; const Widths: array of Integer);
  var
    i: Integer;
  begin
    LvList.Columns.Clear;
    for i := 0 to High(Names) do
      with LvList.Columns.Add do
      begin
        Caption := Names[i];
        Width := S(Widths[i]);
      end;
  end;

var
  i: Integer;
  it: TListItem;
begin
  LvList.Items.BeginUpdate;
  try
    LvList.Items.Clear;
    if FView = 1 then
    begin
      Cols([_('Mức'), _('Vấn đề'), _('Thư mục'), _('Tài khoản'), _('Chi tiết'), _('Khuyến nghị')], [90, 250, 220, 200, 200, 600]);
      for i := 0 to High(FMatrix.Risks) do
      begin
        it := LvList.Items.Add;
        it.Caption := RiskLevelName(FMatrix.Risks[i].Level);
        it.SubItems.Add(FMatrix.Risks[i].Title);
        it.SubItems.Add(FMatrix.Risks[i].Folder);
        it.SubItems.Add(FMatrix.Risks[i].Account);
        it.SubItems.Add(FMatrix.Risks[i].Detail);
        it.SubItems.Add(FMatrix.Risks[i].Advice);
      end;
      if Length(FMatrix.Risks) = 0 then
        LvList.Items.Add.Caption := _('Không phát hiện ngoại lệ trong các thư mục đã kiểm tra.');
    end
    else
    begin
      Cols([_('Thay đổi'), _('Tài khoản'), _('Họ tên'), _('Thư mục'), _('Trước'), _('Nay')], [210, 200, 200, 300, 70, 90]);
      if not FMatrix.CmpHas then
        LvList.Items.Add.Caption := _('Chưa có lần kiểm tra trước của thư mục này – lần sau sẽ so sánh với lần này.')
      else if Length(FMatrix.Changes) = 0 then
        LvList.Items.Add.Caption := _('Không có thay đổi so với ') + FmtDate(FMatrix.CmpTime) + '.';
      for i := 0 to High(FMatrix.Changes) do
      begin
        it := LvList.Items.Add;
        it.Caption := ChangeKindName(FMatrix.Changes[i].Kind);
        it.SubItems.Add(FMatrix.Changes[i].Account);
        it.SubItems.Add(FMatrix.Changes[i].Name);
        it.SubItems.Add(FMatrix.Changes[i].Folder);
        it.SubItems.Add(PermShowCode(FMatrix.Opt, FMatrix.Changes[i].OldCode));
        it.SubItems.Add(PermShowCode(FMatrix.Opt, FMatrix.Changes[i].NewCode));
      end;
    end;
  finally
    LvList.Items.EndUpdate;
  end;
end;

procedure TPermPanel.RootChanged;
begin
  if Assigned(FGetRoot) then
    LblRoot.Caption := _('Thư mục: ') + FGetRoot();
end;

function TPermPanel.LevelColor(L: Integer): TColor;
begin
  if FMatrix <> nil then
    Result := HexToColor(FMatrix.LevelColor(L))
  else
    Result := HexToColor(DefaultLevelColors[EnsureRange(L, 0, MAX_LEVEL_COLORS - 1)]);
end;

procedure TPermPanel.UpdateSwatches;
var
  i, k, lv: Integer;
  L: TStringList;
  cols: array[1..6] of string;
begin
  for i := 1 to High(cols) do
    cols[i] := DefaultLevelColors[i];
  L := TStringList.Create;
  try
    L.Delimiter := ';';
    L.StrictDelimiter := True;
    L.DelimitedText := FColors;
    for i := 0 to L.Count - 1 do
    begin
      k := Pos('=', L[i]);
      lv := StrToIntDef(Trim(Copy(L[i], 1, k - 1)), -1);
      if (lv >= 1) and (lv <= High(cols)) then
        cols[lv] := Trim(Copy(L[i], k + 1, MaxInt));
    end;
  finally
    L.Free;
  end;
  for i := 1 to High(Swatches) do
    Swatches[i].Color := HexToColor(cols[i]);
end;

procedure TPermPanel.SwatchClick(Sender: TObject);
var
  dlg: TColorDialog;
  i: Integer;
begin
  dlg := TColorDialog.Create(Self);
  try
    dlg.Color := TPanel(Sender).Color;
    if not dlg.Execute then
      Exit;
    TPanel(Sender).Color := dlg.Color;
    FColors := '';
    for i := 1 to High(Swatches) do
      if not SameText(ColorToHex(Swatches[i].Color), DefaultLevelColors[i]) then
        FColors := FColors + IfThen(FColors <> '', ';') + IntToStr(i) + '=' + ColorToHex(Swatches[i].Color);
    if FMatrix <> nil then
    begin
      i := TPanel(Sender).Tag;
      FMatrix.Colors[i] := ColorToHex(dlg.Color);
      if FFull <> nil then
        FFull.Colors[i] := FMatrix.Colors[i];
      Grid.Invalidate;
    end;
    SaveOptions;
  finally
    dlg.Free;
  end;
end;

procedure TPermPanel.ColorsResetClick(Sender: TObject);
var
  i: Integer;
begin
  FColors := '';
  UpdateSwatches;
  if FMatrix <> nil then
  begin
    for i := 0 to MAX_LEVEL_COLORS - 1 do
      FMatrix.Colors[i] := DefaultLevelColors[i];
    if FFull <> nil then
      for i := 0 to MAX_LEVEL_COLORS - 1 do
        FFull.Colors[i] := DefaultLevelColors[i];
    Grid.Invalidate;
  end;
  SaveOptions;
end;

procedure TPermPanel.MapClick(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Title := _('File ánh xạ tài khoản → họ tên (CSV: tài khoản;họ tên;phòng ban)');
    dlg.Filter := _('CSV (*.csv;*.txt)|*.csv;*.txt|Tất cả|*.*');
    if dlg.Execute then
    begin
      EdUserMap.Text := dlg.FileName;
      SaveOptions;
    end;
  finally
    dlg.Free;
  end;
end;

procedure TPermPanel.MapClearClick(Sender: TObject);
begin
  EdUserMap.Text := '';
  SaveOptions;
end;

procedure TPermPanel.SaveOptions;
begin
  FSettings.PermDepth := SpDepth.Value;
  FSettings.PermDepthAt := Trim(EdDepthAt.Text);
  FSettings.PermUserMap := EdUserMap.Text;
  FSettings.PermColors := FColors;
  FSettings.PermLdap := ChkLdap.Checked;
  FSettings.PermAdmins := ChkAdmins.Checked;
  FSettings.PermHead.Clean := ChkClean.Checked;
  FSettings.PermSkipDirs := FSkipDirs;
  FSettings.PermSkipUsers := FSkipUsers;
  if not FLoading then
    PermProfileSave(FProfile, GatherOptions);
end;

procedure TPermPanel.HeadClick(Sender: TObject);
var
  h: TReportHead;
begin
  h := FSettings.PermHead;
  h.Clean := ChkClean.Checked;
  if not EditReportHead(Self, h, IfThen(FMatrix <> nil, FMatrix.Root, '')) then
    Exit;
  FSettings.PermHead := h;
  ChkClean.Checked := h.Clean;
  if FMatrix <> nil then
    FMatrix.Opt.Head := h;
  SaveOptions;
end;

function TPermPanel.GatherOptions: TPermOptions;
begin
  Result := FOpt;   // phần hiển thị (thứ tự, ẩn, phần không xuất)
  Result.Depth := SpDepth.Value;
  Result.DepthAt := Trim(EdDepthAt.Text);
  Result.UserMap := EdUserMap.Text;
  Result.Colors := FColors;
  Result.UseLdap := ChkLdap.Checked;
  Result.ShowAdmins := ChkAdmins.Checked;
  Result.SkipDirs := FSkipDirs;
  Result.SkipUsers := FSkipUsers;
  Result.Head := FSettings.PermHead;
  Result.Head.Clean := ChkClean.Checked;
end;

function TPermPanel.CurrentOptions: TPermOptions;
begin
  SaveOptions;
  Result := GatherOptions;
end;

procedure TPermPanel.RunClick(Sender: TObject);
begin
  Run;
end;

procedure TPermPanel.Run(SaveSnap: Boolean);
var
  root: string;
begin
  if FThread <> nil then
    Exit;
  EndEdit(True);
  if FOldThread <> nil then
  begin
    FOldThread.WaitFor;
    FreeAndNil(FOldThread);
  end;
  root := '';
  if Assigned(FGetRoot) then
    root := Trim(FGetRoot());
  if root = '' then
  begin
    LblStatus.Caption := _('Chưa chọn thư mục.');
    Exit;
  end;
  root := NormalizeScanPath(root);
  if not DirectoryExists(root) then
  begin
    LblStatus.Caption := _('Không có thư mục ') + root;
    Exit;
  end;
  if IsElevated then
    EnableBackupPrivilege;
  LblRoot.Caption := _('Thư mục: ') + root;
  LblStatus.Caption := _('Đang đọc danh sách quyền…');
  LblDetail.Caption := '';
  BtnRun.Enabled := False;
  BtnExport.Enabled := False;
  Screen.Cursor := crAppStart;
  FThread := TPermThread.Create(root, CurrentOptions);
  FThread.OnMsg := @ThreadMsg;
  FThread.History := FSettings.History;
  FThread.SaveSnap := SaveSnap;
  FThread.OnTerminate := @ThreadDone;
  FThread.Start;
end;

procedure TPermPanel.ThreadMsg(const S: string);
begin
  LblStatus.Caption := Trim(S);
end;

procedure TPermPanel.ThreadDone(Sender: TObject);
var
  t: TPermThread;
begin
  t := FThread;
  FThread := nil;
  Screen.Cursor := crDefault;
  BtnRun.Enabled := True;
  if t = nil then
    Exit;
  if t.Error <> '' then
  begin
    LblStatus.Caption := _('Lỗi: ') + t.Error;
    FreeAndNil(t.Matrix);
  end
  else
  begin
    FreeAndNil(FFull);
    FFull := t.Matrix;
    t.Matrix := nil;
    AttachSizes;
    ApplyEdits;
    RebuildView;
  end;
  FOldThread := t;
  if (FFull <> nil) and SameText(GetEnvironmentVariable('TFA_DEMO'), 'permexport') then   // ảnh chụp tài liệu
    ExportClick(nil);
end;

procedure TPermPanel.FillGrid;
var
  nStar, r, c, prot: Integer;
begin
  if FMatrix = nil then
    Exit;
  Grid.ColCount := FIXEDCOLS + Length(FMatrix.Folders);
  Grid.RowCount := Max(FMatrix.MaxLevel + 1, FMatrix.MaxLevel + Length(FMatrix.Rows));
  Grid.FixedCols := FIXEDCOLS;
  Grid.FixedRows := FMatrix.MaxLevel;
  UpdateHeadHeights;
  Grid.ColWidths[0] := S(150);
  Grid.ColWidths[1] := IfThen(PermHidesCol(FOpt, 'name'), 0, S(170));
  Grid.ColWidths[2] := IfThen(PermHidesCol(FOpt, 'dept'), 0, S(110));
  Empty.Visible := False;
  Grid.Visible := True;
  BtnExport.Enabled := True;
  nStar := 0;
  for r := 0 to High(FMatrix.Rows) do
    for c := 0 to High(FMatrix.Folders) do
      if (Pos('*', FMatrix.Rows[r].Cells[c].Code) > 0) or (Pos('✕', FMatrix.Rows[r].Cells[c].Code) > 0) then
        Inc(nStar);
  prot := 0;
  for c := 0 to High(FMatrix.Folders) do
    if FMatrix.Folders[c].Protected then
      Inc(prot);
  LblStatus.Caption := Format(_('%d thư mục · %d tài khoản · %d thư mục tắt kế thừa · %d ô quyền đặc biệt / từ chối (*, ✕) · %d không đọc được quyền · %s%s'),
    [Length(FMatrix.Folders), Length(FMatrix.Rows), prot, nStar, FMatrix.ErrCount, FmtDuration(FMatrix.ElapsedMs),
    IfThen(FMatrix.LdapUsed > 0, ' · ' + IntToStr(FMatrix.LdapUsed) + _(' truy vấn AD (chỉ đọc)'), '')]);
  LblDetail.Caption := _('Bấm vào một ô để xem chi tiết quyền.') + '  ·  ' + PermCodeLegendLine(FMatrix.Opt) +
    IfThen(FMatrix.CmpHas, _('  ·  So với ') + FmtDate(FMatrix.CmpTime) + ': ' + ChangeSummary(FMatrix) +
    _(' (viền vàng = mới cấp / đổi, tên tô vàng = tài khoản mới)'), '');
  BtnVRisk.Caption := _('Ngoại lệ & rủi ro (') + IntToStr(Length(FMatrix.Risks)) + ')';
  BtnVChg.Caption := _('@tab|Thay đổi') + IfThen(FMatrix.CmpHas, ' (' + IntToStr(Length(FMatrix.Changes)) + ')', '');
  if HiddenCount(FOpt) > 0 then
    LblStatus.Caption := LblStatus.Caption + Format(_(' · đang ẩn %d mục (Sắp xếp & ẩn › Hiện lại)'), [HiddenCount(FOpt)]);
  UpdateScopeButton;
  Grid.Invalidate;
  if GetEnvironmentVariable('TFA_PERMVIEW') <> '' then   // ảnh chụp giao diện tự động
    FView := StrToIntDef(GetEnvironmentVariable('TFA_PERMVIEW'), FView);
  SetView(FView);
end;

function TPermPanel.Ancestor(F, L: Integer): Integer;
begin
  Result := F;
  while (Result >= 0) and (FMatrix.Folders[Result].Level > L) do
    Result := FMatrix.Folders[Result].Parent;
  if (Result >= 0) and (FMatrix.Folders[Result].Level <> L) then
    Result := -1;
end;

procedure TPermPanel.GridDrawCell(Sender: TObject; aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
var
  cv: TCanvas;
  f, a, L, r, x, k, tw: Integer;
  cell: TPermCell;
  txt: string;
  bg: TColor;
  row: ^TPermRow;
begin
  cv := Grid.Canvas;
  cv.Font.Name := UIFontBody;
  cv.Font.Size := FS(9);
  cv.Font.Style := [];
  cv.Font.Color := ClrText;
  cv.Brush.Style := bsSolid;
  if FMatrix = nil then
  begin
    cv.Brush.Color := clWhite;
    cv.FillRect(aRect);
    Exit;
  end;
  // ---- vùng tiêu đề trên (dải level) ----
  if aRow < FMatrix.MaxLevel then
  begin
    L := aRow + 1;
    if aCol < FIXEDCOLS then
    begin
      cv.Brush.Color := clWhite;
      cv.FillRect(aRect);
      if aRow = FMatrix.MaxLevel - 1 then
      begin
        cv.Font.Name := UIFontHead;
        cv.Font.Style := [fsBold];
        cv.Font.Color := ClrMuted;
        case aCol of
          0: txt := _('TÀI KHOẢN');
          1: txt := _('HỌ TÊN');
        else
          txt := _('PHÒNG BAN');
        end;
        cv.TextOut(aRect.Left + S(6), aRect.Top + (aRect.Height - cv.TextHeight(txt)) div 2, txt);
      end;
      cv.Pen.Color := HexToColor('#CBD5E1');
      cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
      Exit;
    end;
    f := aCol - FIXEDCOLS;
    a := Ancestor(f, L);
    if a < 0 then
    begin
      // thư mục nông hơn level này (VD cột của chính thư mục gốc dưới dải level 2): kéo dài màu của nó xuống
      // – cột này là quyền tại chính thư mục đó; ghi tên ở hàng cuối nếu thư mục có thư mục con (dải trên trải rộng)
      cv.Brush.Color := LevelColor(FMatrix.Folders[f].Level);
      cv.FillRect(aRect);
      cv.Pen.Color := HexToColor('#94A3B8');
      cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
      if aRow = FMatrix.MaxLevel - 1 then
      begin
        cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
        if (f < High(FMatrix.Folders)) and (FMatrix.Folders[f + 1].Parent = f) then
        begin
          cv.Font.Name := UIFontHead;
          cv.Font.Style := [fsItalic];
          cv.Font.Color := ClrInk;
          txt := '↳ ' + FMatrix.Folders[f].Name;
          SymDraw(cv, aRect, aRect.Left + S(4), aRect.Top + (aRect.Height - cv.TextHeight('Ag')) div 2, txt, True, False);
        end;
      end;
      Exit;
    end;
    cv.Brush.Color := LevelColor(L);
    cv.FillRect(aRect);
    // chữ trải qua cả dải: vẽ từ cột đầu dải (thư mục a), cắt theo ô hiện tại
    x := aRect.Left;
    for k := f - 1 downto a do
      Dec(x, Grid.ColWidths[FIXEDCOLS + k]);
    cv.Font.Name := UIFontHead;
    cv.Font.Style := [fsBold];
    cv.Font.Color := ClrInk;
    txt := FMatrix.Folders[a].Name;
    if FMatrix.Folders[a].Protected then
      txt := txt + '  ⛔';
    if FMatrix.Folders[a].Err <> 0 then
      txt := txt + '  !';
    if FMatrix.Folders[a].HiddenCount > 0 then
      txt := txt + '  ▸' + IntToStr(FMatrix.Folders[a].HiddenCount);
    if FMatrix.SizeText(a) <> '' then
    begin
      // 2 dòng: tên thư mục + dung lượng cả nhánh
      k := cv.TextHeight('Ag');
      tw := aRect.Top + (aRect.Height - 2 * k - S(1)) div 2;
      SymDraw(cv, aRect, x + S(6), tw, txt, True, False);
      cv.Font.Style := [];
      cv.Font.Color := ClrMuted;
      cv.TextRect(aRect, x + S(6), tw + k + S(1), FMatrix.SizeText(a));
    end
    else
      SymDraw(cv, aRect, x + S(6), aRect.Top + (aRect.Height - cv.TextHeight('Ag')) div 2, txt, True, False);
    // đường ngăn: chỉ ở cuối dải
    cv.Pen.Color := HexToColor('#94A3B8');
    if (f = High(FMatrix.Folders)) or (Ancestor(f + 1, L) <> a) then
      cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
    cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
    Exit;
  end;
  // ---- hàng người dùng ----
  r := aRow - FMatrix.MaxLevel;
  if (r < 0) or (r > High(FMatrix.Rows)) then
  begin
    cv.Brush.Color := clWhite;
    cv.FillRect(aRect);
    Exit;
  end;
  row := @FMatrix.Rows[r];
  if aCol < FIXEDCOLS then
  begin
    if gdSelected in aState then
      bg := HexToColor('#E0E7FF')
    else if row^.Kind = rkImplicit then
      bg := HexToColor('#F1F5F9')
    else if row^.IsNew then
      bg := HexToColor('#FEF9C3')
    else
      bg := clWhite;
    cv.Brush.Color := bg;
    cv.FillRect(aRect);
    case aCol of
      0: txt := IfThen(row^.Info.Account <> '', row^.Info.Account, row^.Sid);
      1: txt := FMatrix.RowName(row^);
    else
      txt := row^.Info.Dept;
    end;
    if row^.Kind = rkImplicit then
      cv.Font.Style := [fsItalic];
    if row^.Kind = rkOrphan then
      cv.Font.Color := ClrDanger;
    if (aCol = 1) and row^.Info.Disabled then
      cv.Font.Color := ClrMuted;
    cv.TextRect(aRect, aRect.Left + S(6), aRect.Top + (aRect.Height - cv.TextHeight('Ag')) div 2, txt);
    cv.Pen.Color := HexToColor('#E2E8F0');
    cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
    cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
    Exit;
  end;
  f := aCol - FIXEDCOLS;
  cell := row^.Cells[f];
  if (cell.Code <> '') and (cell.Level >= 0) then
    bg := LevelColor(cell.Level)
  else if row^.Kind = rkImplicit then
    bg := HexToColor('#F8FAFC')
  else
    bg := clWhite;
  cv.Brush.Color := bg;
  cv.FillRect(aRect);
  if cell.Code <> '' then
  begin
    cv.Font.Name := UIFontHead;
    if cell.Direct then
    begin
      cv.Font.Style := [fsBold, fsUnderline];
      cv.Font.Color := ClrInk;
    end
    else
      cv.Font.Color := HexToColor('#475569');
    txt := PermShowCode(FMatrix.Opt, cell.Code);
    tw := SymDraw(cv, aRect, 0, 0, txt, False, True);   // chỉ đo (✕ vẽ bằng phông ký hiệu)
    if cell.Notes <> '' then
    begin
      cv.Font.Size := FS(7);
      k := cv.TextWidth(cell.Notes);
      cv.Font.Size := FS(9);
    end
    else
      k := 0;
    x := aRect.Left + (aRect.Width - tw - k) div 2;
    SymDraw(cv, aRect, x, aRect.Top + (aRect.Height - cv.TextHeight('Ag')) div 2, txt, False, False);
    if cell.Notes <> '' then
    begin
      cv.Font.Style := [];
      cv.Font.Size := FS(7);
      cv.Font.Color := ClrText;
      cv.TextOut(x + tw + 1, aRect.Top + S(2), cell.Notes);
    end;
  end;
  cv.Pen.Color := HexToColor('#E2E8F0');
  cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
  cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
  if cell.Change > 0 then
  begin
    cv.Pen.Color := HexToColor('#EAB308');
    cv.Pen.Width := 2;
    cv.Brush.Style := bsClear;
    cv.Rectangle(aRect.Left + 2, aRect.Top + 2, aRect.Right - 1, aRect.Bottom - 1);
    cv.Pen.Width := 1;
    cv.Brush.Style := bsSolid;
  end;
  if gdFocused in aState then
  begin
    cv.Pen.Color := ClrPrimary;
    cv.Pen.Width := 2;
    cv.Brush.Style := bsClear;
    cv.Rectangle(aRect.Left + 1, aRect.Top + 1, aRect.Right, aRect.Bottom);
    cv.Pen.Width := 1;
  end;
end;

procedure TPermPanel.GridSelectCell(Sender: TObject; aCol, aRow: Integer; var CanSelect: Boolean);
var
  r, f, g: Integer;
  cell: TPermCell;
  s, via: string;
begin
  if FMatrix = nil then
    Exit;
  r := aRow - FMatrix.MaxLevel;
  f := aCol - FIXEDCOLS;
  if (r < 0) or (r > High(FMatrix.Rows)) then
    Exit;
  s := FMatrix.RowName(FMatrix.Rows[r]) + ' (' + FMatrix.Rows[r].Info.Account + ')';
  if (f < 0) or (f > High(FMatrix.Folders)) then
  begin
    if FMatrix.Rows[r].Note <> '' then
      s := s + ' – ' + FMatrix.Rows[r].Note;
    if FMatrix.Rows[r].Groups.Count > 0 then
    begin
      via := '';
      for g := 0 to High(FMatrix.Groups) do
        if FMatrix.Rows[r].Groups.IndexOf(FMatrix.Groups[g].Sid) >= 0 then
          via := via + IfThen(via <> '', ', ') + FMatrix.Groups[g].Info.Account;
      s := s + _(' · thành viên: ') + via;
    end;
    LblDetail.Caption := s;
    Exit;
  end;
  cell := FMatrix.Rows[r].Cells[f];
  s := s + '  →  ' + FMatrix.Folders[f].Path + '  :  ';
  if cell.Code = '' then
    s := s + _('không có quyền')
  else
  begin
    if PermShowCode(FMatrix.Opt, cell.Code) <> cell.Code then
      s := s + PermShowCode(FMatrix.Opt, cell.Code) + ' (icacls ' + cell.Code + ') – ' + cell.Detail
    else
      s := s + cell.Code + ' – ' + cell.Detail;
    if cell.Level = 0 then
      s := s + _(' · kế thừa từ phía trên thư mục gốc')
    else if cell.Direct then
      s := s + _(' · đặt riêng tại đây (level ') + IntToStr(cell.Level) + ')'
    else if cell.Level > 0 then
      s := s + _(' · kế thừa từ level ') + IntToStr(cell.Level);
    if cell.Notes <> '' then
    begin
      via := '';
      for g := 0 to High(FMatrix.Groups) do
        if (FMatrix.Groups[g].Note > 0) and
          (Pos(',' + IntToStr(FMatrix.Groups[g].Note) + ',', ',' + cell.Notes + ',') > 0) then
          via := via + IfThen(via <> '', ', ') + FMatrix.Groups[g].Info.Account;
      s := s + _(' · qua nhóm ') + via;
    end;
    if cell.Change = 1 then
      s := s + _(' · MỚI CẤP so với ') + FmtDate(FMatrix.CmpTime)
    else if cell.Change = 2 then
      s := s + _(' · lần trước: ') + PermShowCode(FMatrix.Opt, cell.OldCode);
  end;
  LblDetail.Caption := s;
end;

procedure TPermPanel.GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  c, r, f, a: Integer;
  h: string;
begin
  if FMatrix = nil then
    Exit;
  Grid.MouseToCell(X, Y, c, r);
  h := '';
  f := c - FIXEDCOLS;
  if (f >= 0) and (f <= High(FMatrix.Folders)) and (r >= 0) then
  begin
    a := FolderAt(c, r);
    if a >= 0 then
    begin
      h := FMatrix.Folders[a].Path;
      if FMatrix.Folders[a].Protected then
        h := h + LineEnding + _('Tắt kế thừa – không nhận quyền từ thư mục cha');
      if FMatrix.Folders[a].Err <> 0 then
        h := h + LineEnding + _('Không đọc được danh sách quyền (mã ') + IntToStr(FMatrix.Folders[a].Err) + ')';
      if FMatrix.Folders[a].HiddenCount > 0 then
        h := h + LineEnding + _('Bao gồm ') + IntToStr(FMatrix.Folders[a].HiddenCount) + _(' thư mục con: ') +
          FMatrix.Folders[a].HiddenKids + LineEnding + _('Nhấp đúp để xem sâu thêm 1 level');
      if (r < FMatrix.MaxLevel) and (FMatrix.Folders[f].Level < r + 1) then
        h := h + LineEnding + _('Cột này = quyền tại chính thư mục này (các cột bên phải là thư mục con)');
      h := h + LineEnding + _('Chuột phải: xem sâu hơn / thu gọn nhánh, dời sang trái / phải, ẩn, đưa ra ngoài phạm vi kiểm tra');
    end;
  end;
  if h <> Grid.Hint then
  begin
    Grid.Hint := h;
    Application.CancelHint;
  end;
end;

{ ---------- thao tác trực quan trên ma trận ---------- }

const
  // Tag mục menu
  MI_DEEPER = 1; MI_COLLAPSE = 2; MI_RESETBRANCH = 3; MI_SKIPDIR = 4; MI_OPENDIR = 5;
  MI_EDITNAME = 11; MI_EDITDEPT = 12; MI_SKIPUSER = 13;
  MI_LEFT = 21; MI_RIGHT = 22; MI_FIRST = 23; MI_LAST = 24; MI_HIDEDIR = 25;
  MI_UP = 31; MI_DOWN = 32; MI_TOP = 33; MI_BOTTOM = 34; MI_HIDEUSER = 35;
  MI_SORTCOL = 41; MI_HIDECOL = 42;
  MI_RESTOREALL = 99;

{ thư mục ứng với ô: dải tiêu đề → thư mục của dải đó; hàng người dùng → thư mục của cột }
function TPermPanel.FolderAt(aCol, aRow: Integer): Integer;
var
  f: Integer;
begin
  Result := -1;
  if FMatrix = nil then
    Exit;
  f := aCol - FIXEDCOLS;
  if (f < 0) or (f > High(FMatrix.Folders)) or (aRow < 0) then
    Exit;
  if aRow < FMatrix.MaxLevel then
  begin
    Result := Ancestor(f, aRow + 1);
    if Result < 0 then
      Result := f;   // phần kéo dài của cột chính thư mục đó
  end
  else
    Result := f;
end;

function TPermPanel.RowKey(R: Integer): string;
begin
  Result := FMatrix.Rows[R].Info.Account;
  if Result = '' then
    Result := FMatrix.Rows[R].Sid;
end;

procedure TPermPanel.PopItem(Pop: TPopupMenu; const Cap: string; ATag: Integer; AEnabled: Boolean;
  Handler: TNotifyEvent; const AIcon: string; AColor: Char);
var
  mi: TMenuItem;
begin
  mi := TMenuItem.Create(Pop);
  mi.Caption := Cap;
  if (AIcon <> '') and (Pop.Images <> nil) then
    mi.ImageIndex := AddIconToList(Pop.Images, AIcon, AColor);
  mi.Tag := ATag;
  mi.Enabled := AEnabled;
  mi.OnClick := Handler;
  Pop.Items.Add(mi);
end;

function TPermPanel.BranchDepth(const Rel: string): Integer;
var
  L: TStringList;
  i, k: Integer;
begin
  Result := -1;
  L := SplitList(EdDepthAt.Text);
  try
    for i := 0 to L.Count - 1 do
    begin
      k := LastDelimiter('=', L[i]);
      if (k > 0) and SameText(NormRel(Copy(L[i], 1, k - 1)), NormRel(Rel)) then
        Result := StrToIntDef(Trim(Copy(L[i], k + 1, MaxInt)), -1);
    end;
  finally
    L.Free;
  end;
end;

{ đặt độ sâu riêng cho nhánh (D < 0 = bỏ) – cập nhật ô "Nhánh riêng" để người dùng thấy và sửa tiếp được }
procedure TPermPanel.SetBranchDepth(const Rel: string; D: Integer);
var
  L: TStringList;
  i, k: Integer;
  t: string;
begin
  L := SplitList(EdDepthAt.Text);
  try
    for i := L.Count - 1 downto 0 do
    begin
      k := LastDelimiter('=', L[i]);
      if (Trim(L[i]) = '') or ((k > 0) and SameText(NormRel(Copy(L[i], 1, k - 1)), NormRel(Rel))) then
        L.Delete(i);
    end;
    if D > 0 then
      L.Add(NormRel(Rel) + '=' + IntToStr(D));
    t := '';
    for i := 0 to L.Count - 1 do
      t := t + IfThen(t <> '', '; ') + Trim(L[i]);
    EdDepthAt.Text := t;
  finally
    L.Free;
  end;
end;

procedure TPermPanel.Rerun;
begin
  SaveOptions;
  Run(False);   // chỉ đổi cách xem – không lưu thêm ảnh chụp quyền
end;

procedure TPermPanel.GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  c, r, f, row: Integer;
  pt: TPoint;
  rel: string;
begin
  FMouseX := X;
  FMouseY := Y;
  if (FMatrix = nil) or (FThread <> nil) then
    Exit;
  Grid.MouseToCell(X, Y, c, r);
  // bấm tiêu đề cột Tài khoản / Họ tên / Phòng ban = sắp xếp theo cột đó
  if (Button = mbLeft) and (c >= 0) and (c < FIXEDCOLS) and (r >= 0) and (r < FMatrix.MaxLevel) then
  begin
    SortByCol(c);
    Exit;
  end;
  if Button <> mbRight then
    Exit;
  EndEdit(True);
  PopGrid.Items.Clear;
  PopGrid.Images.Clear;
  row := r - FMatrix.MaxLevel;
  f := FolderAt(c, r);
  if (c >= 0) and (c < FIXEDCOLS) and (r >= 0) and (r < FMatrix.MaxLevel) then
  begin
    FPopRow := c;
    PopItem(PopGrid, _('Sắp xếp theo cột này'), MI_SORTCOL, True, @RowMenuClick, 'arrow-up-down');
    PopItem(PopGrid, _('Ẩn cột này'), MI_HIDECOL, c > 0, @RowMenuClick, 'eye-off');
  end
  else if (c < FIXEDCOLS) and (row >= 0) and (row <= High(FMatrix.Rows)) then
  begin
    FPopRow := row;
    Grid.Col := c;
    Grid.Row := r;
    PopItem(PopGrid, _('Sửa họ tên…') + #9'F2', MI_EDITNAME, True, @RowMenuClick, 'pencil');
    PopItem(PopGrid, _('Sửa phòng ban…'), MI_EDITDEPT, True, @RowMenuClick, 'building-2');
    PopItem(PopGrid, '-', 0, True, nil);
    PopItem(PopGrid, _('Lên trên') + #9'Alt+↑', MI_UP, row > 0, @RowMenuClick, 'arrow-up');
    PopItem(PopGrid, _('Xuống dưới') + #9'Alt+↓', MI_DOWN, row < High(FMatrix.Rows), @RowMenuClick, 'arrow-down');
    PopItem(PopGrid, _('Lên đầu'), MI_TOP, row > 0, @RowMenuClick, 'arrow-up-to-line');
    PopItem(PopGrid, _('Xuống cuối'), MI_BOTTOM, row < High(FMatrix.Rows), @RowMenuClick, 'arrow-down-to-line');
    PopItem(PopGrid, '-', 0, True, nil);
    PopItem(PopGrid, _('Ẩn tài khoản này khỏi bảng (vẫn kiểm tra)'), MI_HIDEUSER, True, @RowMenuClick, 'eye-off');
    PopItem(PopGrid, _('Đưa tài khoản ra ngoài phạm vi kiểm tra: ') + RowKey(row), MI_SKIPUSER, True, @RowMenuClick, 'user-x');
  end
  else if f >= 0 then
  begin
    FPopFolder := f;
    rel := FMatrix.Folders[f].Rel;
    PopItem(PopGrid, Format(_('Xem sâu thêm 1 level ở nhánh "%s"'), [FMatrix.Folders[f].Name]), MI_DEEPER,
      FMatrix.Folders[f].HiddenCount > 0, @FolderMenuClick, 'list-tree');
    PopItem(PopGrid, _('Thu gọn nhánh này (ẩn thư mục con)'), MI_COLLAPSE,
      (rel <> '') and (f < High(FMatrix.Folders)) and (FMatrix.Folders[f + 1].Parent = f), @FolderMenuClick, 'chevrons-down-up');
    PopItem(PopGrid, _('Bỏ độ sâu riêng của nhánh (theo Độ sâu chung)'), MI_RESETBRANCH, BranchDepth(rel) > 0,
      @FolderMenuClick, 'undo-2');
    PopItem(PopGrid, '-', 0, True, nil);
    PopItem(PopGrid, _('Dời sang trái') + #9'Alt+←', MI_LEFT, rel <> '', @FolderMenuClick, 'arrow-left');
    PopItem(PopGrid, _('Dời sang phải') + #9'Alt+→', MI_RIGHT, rel <> '', @FolderMenuClick, 'arrow-right');
    PopItem(PopGrid, _('Dời lên đầu nhóm'), MI_FIRST, rel <> '', @FolderMenuClick, 'arrow-left-to-line');
    PopItem(PopGrid, _('Dời xuống cuối nhóm'), MI_LAST, rel <> '', @FolderMenuClick, 'arrow-right-to-line');
    PopItem(PopGrid, '-', 0, True, nil);
    PopItem(PopGrid, _('Ẩn thư mục khỏi bảng (cả nhánh con, vẫn kiểm tra)'), MI_HIDEDIR, rel <> '', @FolderMenuClick, 'eye-off');
    PopItem(PopGrid, _('Đưa thư mục ra ngoài phạm vi kiểm tra (cả nhánh con)'), MI_SKIPDIR, rel <> '', @FolderMenuClick, 'folder-x');
    PopItem(PopGrid, _('Mở thư mục'), MI_OPENDIR, True, @FolderMenuClick, 'folder-open');
  end
  else
    Exit;
  pt := Grid.ClientToScreen(Point(X, Y));
  PopGrid.PopUp(pt.X, pt.Y);
end;

{ báo cáo sạch là tính năng PRO (quy tắc chung tKit – tGKIT) }
procedure TPermPanel.CleanChange(Sender: TObject);
begin
  // chỉ khi người dùng bấm (nạp cấu hình cũ thì để nguyên – lúc ghi file ProClean vẫn chặn)
  if ChkClean.Checked and ChkClean.Focused and not ProAllowed(pfCleanReport) then
  begin
    ChkClean.Checked := False;
    ProLockedDlg(pfCleanReport);
  end;
end;

procedure TPermPanel.GridDblClick(Sender: TObject);
var
  c, r, f, row: Integer;
begin
  if (FMatrix = nil) or (FThread <> nil) then
    Exit;
  Grid.MouseToCell(FMouseX, FMouseY, c, r);
  row := r - FMatrix.MaxLevel;
  if (c in [1, 2]) and (row >= 0) and (row <= High(FMatrix.Rows)) then
  begin
    StartEdit(row, c);
    Exit;
  end;
  if r >= FMatrix.MaxLevel then
    Exit;   // ô quyền: chỉ xem chi tiết
  f := FolderAt(c, r);
  if (f >= 0) and (FMatrix.Folders[f].HiddenCount > 0) then
  begin
    SetBranchDepth(FMatrix.Folders[f].Rel, FMatrix.Folders[f].Level + 1);
    Rerun;
  end;
end;

procedure TPermPanel.GridKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  row: Integer;
begin
  if FMatrix = nil then
    Exit;
  row := Grid.Row - FMatrix.MaxLevel;
  if (ssAlt in Shift) and (Key in [VK_UP, VK_DOWN, VK_LEFT, VK_RIGHT]) then
  begin
    case Key of
      VK_UP: if row >= 0 then MoveRow(row, -1);
      VK_DOWN: if row >= 0 then MoveRow(row, 1);
      VK_LEFT: if Grid.Col >= FIXEDCOLS then MoveFolder(Grid.Col - FIXEDCOLS, -1);
      VK_RIGHT: if Grid.Col >= FIXEDCOLS then MoveFolder(Grid.Col - FIXEDCOLS, 1);
    end;
    Key := 0;
    Exit;
  end;
  if Key <> VK_F2 then
    Exit;
  if (row >= 0) and (row <= High(FMatrix.Rows)) then
  begin
    StartEdit(row, IfThen(Grid.Col = 2, 2, 1));
    Key := 0;
  end;
end;

procedure TPermPanel.FolderMenuClick(Sender: TObject);
var
  f: Integer;
  rel: string;
begin
  if (FMatrix = nil) or (FPopFolder < 0) or (FPopFolder > High(FMatrix.Folders)) then
    Exit;
  f := FPopFolder;
  rel := FMatrix.Folders[f].Rel;
  case TMenuItem(Sender).Tag of
    MI_DEEPER: SetBranchDepth(rel, FMatrix.Folders[f].Level + 1);
    MI_COLLAPSE: SetBranchDepth(rel, FMatrix.Folders[f].Level);
    MI_RESETBRANCH: SetBranchDepth(rel, -1);
    MI_SKIPDIR:
      begin
        if not SkipHasDir(FSkipDirs, rel) then
          FSkipDirs := FSkipDirs + IfThen(Trim(FSkipDirs) <> '', ';') + NormRel(rel);
      end;
    MI_OPENDIR:
      begin
        ShellOpen(FMatrix.Folders[f].Path);
        Exit;
      end;
    MI_LEFT, MI_RIGHT, MI_FIRST, MI_LAST:
      begin
        case TMenuItem(Sender).Tag of
          MI_LEFT: MoveFolder(f, -1);
          MI_RIGHT: MoveFolder(f, 1);
          MI_FIRST: MoveFolder(f, -MaxInt div 2);
        else
          MoveFolder(f, MaxInt div 2);
        end;
        Exit;
      end;
    MI_HIDEDIR:
      begin
        FOpt.HiddenDirs := ListAdd(FOpt.HiddenDirs, NormRel(rel));
        ViewChanged;
        Exit;
      end;
  end;
  Rerun;
end;

procedure TPermPanel.RowMenuClick(Sender: TObject);
var
  k: string;
begin
  if (FMatrix = nil) or (FPopRow < 0) then
    Exit;
  case TMenuItem(Sender).Tag of
    MI_SORTCOL: SortByCol(FPopRow);
    MI_HIDECOL: ToggleCol(IfThen(FPopRow = 1, 'name', 'dept'));
  end;
  if (TMenuItem(Sender).Tag in [MI_SORTCOL, MI_HIDECOL]) or (FPopRow > High(FMatrix.Rows)) then
    Exit;
  case TMenuItem(Sender).Tag of
    MI_UP: MoveRow(FPopRow, -1);
    MI_DOWN: MoveRow(FPopRow, 1);
    MI_TOP: MoveRow(FPopRow, -MaxInt div 2);
    MI_BOTTOM: MoveRow(FPopRow, MaxInt div 2);
    MI_HIDEUSER:
      begin
        FOpt.HiddenUsers := ListAdd(FOpt.HiddenUsers, RowKey(FPopRow));
        ViewChanged;
      end;
    MI_EDITNAME: StartEdit(FPopRow, 1);
    MI_EDITDEPT: StartEdit(FPopRow, 2);
    MI_SKIPUSER:
      begin
        k := RowKey(FPopRow);
        if not SkipHasUser(FSkipUsers, FMatrix.Rows[FPopRow].Sid, k) then
          FSkipUsers := FSkipUsers + IfThen(Trim(FSkipUsers) <> '', ';') + k;
        Rerun;
      end;
  end;
end;

procedure TPermPanel.UpdateScopeButton;
var
  n: Integer;
  L: TStringList;
begin
  n := 0;
  L := SplitList(FSkipDirs + ';' + FSkipUsers);
  try
    for n := L.Count - 1 downto 0 do
      if Trim(L[n]) = '' then
        L.Delete(n);
    n := L.Count;
  finally
    L.Free;
  end;
  BtnScope.Caption := _('Ngoài phạm vi (') + IntToStr(n) + ')';
  BtnScope.Visible := n > 0;
  if ViewBar.HandleAllocated then   // lúc tạo thẻ chưa có cửa sổ – bố cục sau (OnResize)
    LayoutViewBar(nil);
end;

procedure TPermPanel.ScopeClick(Sender: TObject);
var
  L: TStringList;
  i: Integer;
  pt: TPoint;
begin
  PopScope.Items.Clear;
  PopScope.Images.Clear;
  L := SplitList(FSkipDirs);
  try
    for i := 0 to L.Count - 1 do
      if Trim(L[i]) <> '' then
        PopItem(PopScope, _('Đưa lại thư mục: ') + Trim(L[i]), 1000 + i, True, @ScopeItemClick, 'folder-input');
  finally
    L.Free;
  end;
  L := SplitList(FSkipUsers);
  try
    for i := 0 to L.Count - 1 do
      if Trim(L[i]) <> '' then
        PopItem(PopScope, _('Đưa lại tài khoản: ') + Trim(L[i]), 2000 + i, True, @ScopeItemClick, 'user-check');
  finally
    L.Free;
  end;
  PopItem(PopScope, '-', 0, True, nil);
  PopItem(PopScope, _('Đưa lại tất cả'), MI_RESTOREALL, True, @ScopeItemClick, 'undo-2');
  pt := BtnScope.ClientToScreen(Point(0, BtnScope.Height));
  PopScope.PopUp(pt.X, pt.Y);
end;

procedure TPermPanel.ScopeItemClick(Sender: TObject);
var
  t: Integer;

  function Without(const List: string; Idx: Integer): string;
  var
    L: TStringList;
    i: Integer;
  begin
    Result := '';
    L := SplitList(List);
    try
      for i := 0 to L.Count - 1 do
        if (i <> Idx) and (Trim(L[i]) <> '') then
          Result := Result + IfThen(Result <> '', ';') + Trim(L[i]);
    finally
      L.Free;
    end;
  end;

begin
  t := TMenuItem(Sender).Tag;
  if t = MI_RESTOREALL then
  begin
    FSkipDirs := '';
    FSkipUsers := '';
  end
  else if t >= 2000 then
    FSkipUsers := Without(FSkipUsers, t - 2000)
  else if t >= 1000 then
    FSkipDirs := Without(FSkipDirs, t - 1000);
  UpdateScopeButton;
  if FMatrix <> nil then
    Rerun
  else
    SaveOptions;
end;

{ ---------- sửa họ tên / phòng ban tại chỗ ---------- }

procedure TPermPanel.StartEdit(R, C: Integer);
var
  rc: TRect;
begin
  if (FMatrix = nil) or (R < 0) or (R > High(FMatrix.Rows)) or not (C in [1, 2]) then
    Exit;
  EndEdit(True);
  FEditRow := R;
  FEditCol := C;
  Grid.Col := C;
  Grid.Row := R + FMatrix.MaxLevel;
  rc := Grid.CellRect(C, R + FMatrix.MaxLevel);
  InEdit.SetBounds(rc.Left, rc.Top, rc.Right - rc.Left, rc.Bottom - rc.Top);
  if C = 1 then
    InEdit.Text := FMatrix.Rows[R].Info.Display
  else
    InEdit.Text := FMatrix.Rows[R].Info.Dept;
  if (C = 1) and (InEdit.Text = '') then
    InEdit.Text := FMatrix.RowName(FMatrix.Rows[R]);
  InEdit.Visible := True;
  InEdit.SetFocus;
  InEdit.SelectAll;
  LblDetail.Caption := _('Enter = lưu · Esc = huỷ · Tab = sang ô phòng ban. Bấm "Lưu họ tên" để ghi vào file ánh xạ CSV.');
end;

procedure TPermPanel.EndEdit(Commit: Boolean);
var
  r, c: Integer;
  k, v, nm, dp: string;
begin
  if FEditRow < 0 then
    Exit;
  r := FEditRow;
  c := FEditCol;
  FEditRow := -1;
  InEdit.Visible := False;
  if (not Commit) or (FMatrix = nil) or (r > High(FMatrix.Rows)) then
    Exit;
  v := Trim(InEdit.Text);
  if c = 1 then
  begin
    if v = FMatrix.RowName(FMatrix.Rows[r]) then
      Exit;
    FMatrix.Rows[r].Info.Display := v;
  end
  else
  begin
    if v = FMatrix.Rows[r].Info.Dept then
      Exit;
    FMatrix.Rows[r].Info.Dept := v;
  end;
  k := RowKey(r);
  nm := FMatrix.Rows[r].Info.Display;
  dp := FMatrix.Rows[r].Info.Dept;
  FEdits.Values[k] := nm + #9 + dp;
  ApplyEdits;   // cả bản đầy đủ (dùng khi đổi cách hiển thị / xuất đầy đủ)
  BtnMapSave.Visible := True;
  BtnMapSave.Caption := _('Lưu họ tên') + ' (' + IntToStr(FEdits.Count) + ')';
  LayoutBar1(nil);
  Grid.Invalidate;
end;

procedure TPermPanel.InEditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  r: Integer;
begin
  case Key of
    VK_RETURN:
      begin
        EndEdit(True);
        Grid.SetFocus;
        Key := 0;
      end;
    VK_ESCAPE:
      begin
        EndEdit(False);
        Grid.SetFocus;
        Key := 0;
      end;
    VK_TAB:
      begin
        r := FEditRow;
        if FEditCol = 1 then
        begin
          EndEdit(True);
          StartEdit(r, 2);
        end
        else
        begin
          EndEdit(True);
          if r < High(FMatrix.Rows) then
            StartEdit(r + 1, 1);
        end;
        Key := 0;
      end;
  end;
end;

procedure TPermPanel.InEditExit(Sender: TObject);
begin
  EndEdit(True);
end;

{ áp lại phần đã sửa (chưa lưu) sau mỗi lần lập lại ma trận }
procedure TPermPanel.ApplyEdits;
var
  r, k: Integer;
  v: string;
begin
  if (FFull = nil) or (FEdits.Count = 0) then
    Exit;
  for r := 0 to High(FFull.Rows) do
  begin
    k := FEdits.IndexOfName(PermRowKey(FFull.Rows[r]));
    if k < 0 then
      Continue;
    v := FEdits.ValueFromIndex[k];
    FFull.Rows[r].Info.Display := Copy(v, 1, Pos(#9, v) - 1);
    FFull.Rows[r].Info.Dept := Copy(v, Pos(#9, v) + 1, MaxInt);
  end;
end;

{ ghi vào file ánh xạ CSV (tài khoản;họ tên;phòng ban): giữ các dòng cũ, cập nhật / thêm dòng đã sửa }
procedure TPermPanel.MapSaveClick(Sender: TObject);
var
  fn, ln, sep, acc: string;
  L, outL: TStringList;
  dlg: TSaveDialog;
  i, k: Integer;
  a: TStringArray;
  done: TStringList;

  function Q(const S: string): string;
  begin
    if (Pos(';', S) > 0) or (Pos('"', S) > 0) then
      Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
    else
      Result := S;
  end;

  function Line(const Acc, V: string): string;
  begin
    Result := Q(Acc) + ';' + Q(Copy(V, 1, Pos(#9, V) - 1)) + ';' + Q(Copy(V, Pos(#9, V) + 1, MaxInt));
  end;

begin
  EndEdit(True);
  if FEdits.Count = 0 then
    Exit;
  fn := EdUserMap.Text;
  if fn = '' then
  begin
    dlg := TSaveDialog.Create(Self);
    try
      dlg.Title := _('Lưu file ánh xạ tài khoản → họ tên, phòng ban');
      dlg.Filter := _('CSV (*.csv;*.txt)|*.csv;*.txt|Tất cả|*.*');
      dlg.DefaultExt := 'csv';
      dlg.InitialDir := ConfigDir;
      dlg.FileName := IfThen(IsVi, 'hoten', 'usermap') + '.csv';
      dlg.Options := dlg.Options + [ofOverwritePrompt];
      if not dlg.Execute then
        Exit;
      fn := dlg.FileName;
    finally
      dlg.Free;
    end;
  end;
  L := TStringList.Create;
  outL := TStringList.Create;
  done := TStringList.Create;
  try
    done.CaseSensitive := False;
    if FileExists(fn) then
      L.LoadFromFile(fn);
    outL.Add(_('tài khoản;họ tên;phòng ban'));
    for i := 0 to L.Count - 1 do
    begin
      ln := L[i];
      if (i = 0) and (Copy(ln, 1, 3) = #$EF#$BB#$BF) then
        Delete(ln, 1, 3);
      if Trim(ln) = '' then
        Continue;
      if Pos(';', ln) > 0 then sep := ';' else sep := ',';
      a := ln.Split([sep[1]], '"');
      if Length(a) = 0 then
        Continue;
      acc := Trim(AnsiDequotedStr(Trim(a[0]), '"'));
      if (i = 0) and (AnsiContainsText(acc, 'account') or AnsiContainsText(acc, 'tài khoản') {noi18n} or
        AnsiContainsText(acc, 'user')) then
        Continue;
      k := FEdits.IndexOfName(acc);
      if k >= 0 then
      begin
        outL.Add(Line(acc, FEdits.ValueFromIndex[k]));
        done.Add(acc);
      end
      else
        outL.Add(Line(acc, IfThen(Length(a) > 1, Trim(AnsiDequotedStr(Trim(a[1]), '"')), '') + #9 +
          IfThen(Length(a) > 2, Trim(AnsiDequotedStr(Trim(a[2]), '"')), '')));
    end;
    for i := 0 to FEdits.Count - 1 do
      if done.IndexOf(FEdits.Names[i]) < 0 then
        outL.Add(Line(FEdits.Names[i], FEdits.ValueFromIndex[i]));
    try
      outL.WriteBOM := True;
      outL.SaveToFile(fn);
    except
      on E: Exception do
      begin
        MessageDlg(_('Không ghi được file: ') + E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    L.Free;
    outL.Free;
    done.Free;
  end;
  FEdits.Clear;
  EdUserMap.Text := fn;
  SaveOptions;
  BtnMapSave.Visible := False;
  LayoutBar1(nil);
  LblDetail.Caption := _('Đã lưu ánh xạ họ tên: ') + fn;
end;

{ ---------- hồ sơ phân quyền ---------- }

procedure TPermPanel.FillProfiles;
var
  L: TStringList;
  i: Integer;
begin
  FLoading := True;
  L := TStringList.Create;
  try
    PermProfileNames(L);
    CbProfile.Items.Assign(L);
    CbProfile.ItemIndex := -1;
    for i := 0 to L.Count - 1 do
      if SameText(L[i], FProfile) then
        CbProfile.ItemIndex := i;
  finally
    L.Free;
    FLoading := False;
  end;
end;

procedure TPermPanel.LoadProfile(const AName: string);
var
  o: TPermOptions;
begin
  o := DefaultPermOptions;
  o.Head := FSettings.PermHead;
  PermProfileLoad(AName, o);
  FProfile := AName;
  FLoading := True;
  try
    FOpt := o;
    SpDepth.Value := EnsureRange(o.Depth, 1, 9);
    EdDepthAt.Text := o.DepthAt;
    EdUserMap.Text := o.UserMap;
    FColors := o.Colors;
    UpdateSwatches;
    ChkLdap.Checked := o.UseLdap;
    ChkAdmins.Checked := o.ShowAdmins;
    FSkipDirs := o.SkipDirs;
    FSkipUsers := o.SkipUsers;
    FSettings.PermHead := o.Head;
    ChkClean.Checked := o.Head.Clean;
  finally
    FLoading := False;
  end;
  FillProfiles;
  UpdateScopeButton;
  SaveOptions;
end;

procedure TPermPanel.ProfileChange(Sender: TObject);
begin
  if FLoading or (CbProfile.ItemIndex < 0) or SameText(CbProfile.Text, FProfile) then
    Exit;
  EndEdit(True);
  SaveOptions;   // lưu hồ sơ cũ
  PermProfileSetActive(CbProfile.Text);
  LoadProfile(CbProfile.Text);
  if FFull <> nil then
    Rerun;   // độ sâu, phạm vi… có thể khác → đọc lại (không lưu thêm ảnh chụp quyền)
end;

const
  MP_SAVEAS = 201; MP_RENAME = 202; MP_DELETE = 203; MP_RESETVIEW = 204;

procedure TPermPanel.ProfileBtnClick(Sender: TObject);
var
  pt: TPoint;
begin
  PopProfile.Items.Clear;
  PopProfile.Images.Clear;
  PopItem(PopProfile, _('Lưu thành hồ sơ mới…'), MP_SAVEAS, True, @ProfileMenuClick, 'save');
  PopItem(PopProfile, _('Đổi tên hồ sơ…'), MP_RENAME, True, @ProfileMenuClick, 'pencil');
  PopItem(PopProfile, _('Xoá hồ sơ "') + FProfile + '"', MP_DELETE, CbProfile.Items.Count > 1, @ProfileMenuClick, 'trash-2', 'R');
  PopItem(PopProfile, '-', 0, True, nil);
  PopItem(PopProfile, _('Đặt lại cách hiển thị (thứ tự, cột / mục ẩn)'), MP_RESETVIEW, True, @ProfileMenuClick, 'rotate-ccw');
  pt := BtnProfile.ClientToScreen(Point(0, BtnProfile.Height));
  PopProfile.PopUp(pt.X, pt.Y);
end;

procedure TPermPanel.ProfileMenuClick(Sender: TObject);
var
  nm: string;
begin
  case TMenuItem(Sender).Tag of
    MP_SAVEAS, MP_RENAME:
      begin
        nm := IfThen(TMenuItem(Sender).Tag = MP_RENAME, FProfile, '');
        if not InputQuery(_('Hồ sơ phân quyền'), _('Tên hồ sơ (VD: tên máy chủ / thư mục chia sẻ):'), nm) then
          Exit;
        nm := Trim(nm);
        if not PermProfileNameOk(nm) then
        begin
          MessageDlg(_('Tên hồ sơ không hợp lệ (không để trống, không chứa [ ] =).'), mtWarning, [mbOK], 0);
          Exit;
        end;
        if PermProfileExists(nm) and not SameText(nm, FProfile) then
        begin
          MessageDlg(_('Đã có hồ sơ tên "') + nm + '".', mtWarning, [mbOK], 0);
          Exit;
        end;
        SaveOptions;
        if TMenuItem(Sender).Tag = MP_RENAME then
          PermProfileRename(FProfile, nm)
        else
          PermProfileSave(nm, GatherOptions);
        FProfile := nm;
        PermProfileSetActive(nm);
        FillProfiles;
      end;
    MP_DELETE:
      begin
        if MessageDlg(_('Xoá hồ sơ "') + FProfile + '"?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
          Exit;
        PermProfileDelete(FProfile);
        FProfile := PermProfileEnsure(GatherOptions);
        LoadProfile(FProfile);
        if FFull <> nil then
          Rerun;
      end;
    MP_RESETVIEW:
      begin
        FOpt.UserSort := '';
        FOpt.UserOrder := '';
        FOpt.FolderSort := '';
        FOpt.FolderOrder := '';
        FOpt.HideCols := '';
        FOpt.HiddenUsers := '';
        FOpt.HiddenDirs := '';
        FOpt.OmitParts := '';
        ViewChanged;
      end;
  end;
end;

{ ---------- sắp xếp, dời vị trí, ẩn ---------- }

procedure TPermPanel.RebuildView;
var
  tr, lc, i: Integer;
begin
  if FFull = nil then
    Exit;
  tr := Grid.TopRow;
  lc := Grid.LeftCol;
  FreeAndNil(FMatrix);
  FMatrix := BuildPermView(FFull, GatherOptions, True);
  for i := 1 to High(Swatches) do
    if i < MAX_LEVEL_COLORS then
      FMatrix.Colors[i] := ColorToHex(Swatches[i].Color);
  FillGrid;
  if tr < Grid.RowCount then
    Grid.TopRow := Max(Grid.FixedRows, tr);
  if lc < Grid.ColCount then
    Grid.LeftCol := Max(Grid.FixedCols, lc);
end;

procedure TPermPanel.ViewChanged;
begin
  SaveOptions;
  RebuildView;
end;

procedure TPermPanel.MoveRow(R, Delta: Integer);
var
  L: TStringList;
  i, n: Integer;
  k: string;
begin
  if (FMatrix = nil) or (R < 0) or (R > High(FMatrix.Rows)) then
    Exit;
  n := EnsureRange(R + Delta, 0, High(FMatrix.Rows));
  if n = R then
    Exit;
  L := TStringList.Create;
  try
    for i := 0 to High(FMatrix.Rows) do
      L.Add(RowKey(i));
    k := L[R];
    L.Delete(R);
    L.Insert(n, k);
    FOpt.UserOrder := '';
    for i := 0 to L.Count - 1 do
      FOpt.UserOrder := FOpt.UserOrder + IfThen(i > 0, ';') + L[i];
  finally
    L.Free;
  end;
  ViewChanged;
  Grid.Row := FMatrix.MaxLevel + n;
  LblDetail.Caption := _('Đã dời tài khoản ') + k + _(' – thứ tự tự đặt, lưu vào hồ sơ "') + FProfile + '"';
end;

procedure TPermPanel.MoveFolder(F, Delta: Integer);
var
  p, i, pos0, n: Integer;
  kids: array of Integer;
  s, rel: string;
begin
  if (FMatrix = nil) or (F < 0) or (F > High(FMatrix.Folders)) then
    Exit;
  p := FMatrix.Folders[F].Parent;
  if p < 0 then
    Exit;
  pos0 := -1;
  for i := p + 1 to High(FMatrix.Folders) do
    if FMatrix.Folders[i].Parent = p then
    begin
      SetLength(kids, Length(kids) + 1);
      kids[High(kids)] := i;
      if i = F then
        pos0 := High(kids);
    end;
  if pos0 < 0 then
    Exit;
  n := EnsureRange(pos0 + Delta, 0, High(kids));
  if n = pos0 then
    Exit;
  i := kids[pos0];
  if n > pos0 then
    Move(kids[pos0 + 1], kids[pos0], (n - pos0) * SizeOf(Integer))
  else
    Move(kids[n], kids[n + 1], (pos0 - n) * SizeOf(Integer));
  kids[n] := i;
  s := '';
  for i := 0 to High(kids) do
    s := s + IfThen(i > 0, '|') + FMatrix.Folders[kids[i]].Name;
  rel := FMatrix.Folders[F].Rel;
  FOpt.FolderOrder := FolderOrderSet(FOpt.FolderOrder, FMatrix.Folders[p].Rel, s);
  ViewChanged;
  for i := 0 to High(FMatrix.Folders) do
    if SameText(FMatrix.Folders[i].Rel, rel) then
    begin
      Grid.Col := FIXEDCOLS + i;
      Break;
    end;
  LblDetail.Caption := _('Đã dời thư mục ') + rel + _(' – thứ tự tự đặt, lưu vào hồ sơ "') + FProfile + '"';
end;

procedure TPermPanel.SortByCol(C: Integer);
begin
  case C of
    0: FOpt.UserSort := 'account';
    1: FOpt.UserSort := 'name';
  else
    FOpt.UserSort := '';
  end;
  FOpt.UserOrder := '';
  ViewChanged;
  case C of
    0: LblDetail.Caption := _('Sắp xếp tài khoản theo tên tài khoản (nhóm chung vẫn ở đầu)');
    1: LblDetail.Caption := _('Sắp xếp tài khoản theo họ tên (nhóm chung vẫn ở đầu)');
  else
    LblDetail.Caption := _('Sắp xếp mặc định: nhóm chung → phòng ban → họ tên');
  end;
end;

{ ghép dung lượng từ lần quét dung lượng (cùng thư mục gốc) vào tiêu đề thư mục }
procedure TPermPanel.AttachSizes;
var
  tree: TDirNode;
  t: TDateTime;
begin
  if FFull = nil then
    Exit;
  tree := nil;
  t := 0;
  if Assigned(FGetTree) then
    tree := FGetTree(t);
  AttachPermSizes(FFull, tree, t);
end;

{ quét dung lượng xong / xoá kết quả: cập nhật dung lượng ở tiêu đề }
procedure TPermPanel.SizesChanged;
begin
  if (FFull = nil) or Busy then
    Exit;
  AttachSizes;
  RebuildView;
end;

{ dải tiêu đề cao hơn khi có dòng dung lượng (2 dòng: tên + dung lượng) }
procedure TPermPanel.UpdateHeadHeights;
var
  i: Integer;
begin
  if FMatrix = nil then
    Exit;
  for i := 0 to FMatrix.MaxLevel - 1 do
    if i < Grid.RowCount then
      Grid.RowHeights[i] := IfThen(FMatrix.ShowsSize, S(40), Grid.DefaultRowHeight);
end;

procedure TPermPanel.ToggleCol(const Key: string);
begin
  if ListHas(FOpt.HideCols, Key) then
    FOpt.HideCols := ListRemove(FOpt.HideCols, Key)
  else
    FOpt.HideCols := ListAdd(FOpt.HideCols, Key);
  ViewChanged;
end;

const
  MV_USORT0 = 101; MV_USORT1 = 102; MV_USORT2 = 103; MV_UCUSTOM = 104;
  MV_FSORT0 = 111; MV_FSORT1 = 112; MV_FSORT2 = 113; MV_FCLEAR = 114;
  MV_COLNAME = 121; MV_COLDEPT = 122; MV_COLSIZE = 123; MV_SHOWALL = 131;
  MV_CODESTD = 141; MV_CODECUSTOM = 142; MV_CODEEDIT = 143;
  MV_SHOWUSER = 2000; MV_SHOWDIR = 3000;

procedure TPermPanel.ViewBtnClick(Sender: TObject);
var
  pt: TPoint;
  L: TStringList;
  i: Integer;

  procedure Item(const Cap: string; ATag: Integer; AChecked: Boolean; AEnabled: Boolean = True);
  begin
    PopItem(PopView, Cap, ATag, AEnabled, @ViewMenuClick);
    PopView.Items[PopView.Items.Count - 1].Checked := AChecked;
  end;

  procedure Head(const Cap: string);
  begin
    PopItem(PopView, Cap, 0, False, nil);
  end;

begin
  PopView.Items.Clear;
  Head(_('— Sắp xếp tài khoản (hàng) —'));
  Item(_('Mặc định: nhóm chung → phòng ban → họ tên'), MV_USORT0, (FOpt.UserOrder = '') and (FOpt.UserSort = ''));
  Item(_('Theo tài khoản'), MV_USORT1, (FOpt.UserOrder = '') and SameText(FOpt.UserSort, 'account'));
  Item(_('Theo họ tên'), MV_USORT2, (FOpt.UserOrder = '') and SameText(FOpt.UserSort, 'name'));
  Item(_('Tự sắp xếp (đã dời vị trí: chuột phải tài khoản, Alt+↑/↓)'), MV_UCUSTOM, FOpt.UserOrder <> '', False);
  Head(_('— Sắp xếp thư mục (cột, trong cùng thư mục cha) —'));
  Item(_('Mặc định (thứ tự đọc được)'), MV_FSORT0, FOpt.FolderSort = '');
  Item(_('Tên A → Z'), MV_FSORT1, SameText(FOpt.FolderSort, 'az'));
  Item(_('Tên Z → A'), MV_FSORT2, SameText(FOpt.FolderSort, 'za'));
  Item(_('Bỏ thứ tự tự đặt của thư mục (đã dời: chuột phải tiêu đề, Alt+←/→)'), MV_FCLEAR, False, FOpt.FolderOrder <> '');
  Head(_('— Mã quyền —'));
  Item(_('Chuẩn icacls (F, M, RX, R, W)'), MV_CODESTD, not PermUsesAlias(FOpt));
  Item(_('Theo nhóm tự đặt') + IfThen(FOpt.CodeMap = '', _(' (chưa đặt nhóm)')), MV_CODECUSTOM, PermUsesAlias(FOpt),
    FOpt.CodeMap <> '');
  Item(_('Nhóm mã quyền tự đặt…'), MV_CODEEDIT, False);
  Head(_('— Cột —'));
  Item(_('Họ tên'), MV_COLNAME, not PermHidesCol(FOpt, 'name'));
  Item(_('Phòng ban'), MV_COLDEPT, not PermHidesCol(FOpt, 'dept'));
  Item(_('Dung lượng ở tiêu đề thư mục (từ lần quét dung lượng)'), MV_COLSIZE, not PermHidesCol(FOpt, 'size'),
    (FFull <> nil) and FFull.HasSize);
  if HiddenCount(FOpt) > 0 then
  begin
    Head(_('— Đang ẩn khỏi bảng (vẫn được kiểm tra) —'));
    L := SplitList(FOpt.HiddenUsers);
    try
      for i := 0 to L.Count - 1 do
        if Trim(L[i]) <> '' then
          Item(_('Hiện lại tài khoản: ') + Trim(L[i]), MV_SHOWUSER + i, False);
    finally
      L.Free;
    end;
    L := SplitList(FOpt.HiddenDirs);
    try
      for i := 0 to L.Count - 1 do
        if Trim(L[i]) <> '' then
          Item(_('Hiện lại thư mục: ') + Trim(L[i]), MV_SHOWDIR + i, False);
    finally
      L.Free;
    end;
    Item(_('Hiện lại tất cả'), MV_SHOWALL, False);
  end;
  pt := BtnView.ClientToScreen(Point(0, BtnView.Height));
  PopView.PopUp(pt.X, pt.Y);
end;

procedure TPermPanel.ViewMenuClick(Sender: TObject);

  function NthItem(const List: string; Idx: Integer): string;
  var
    L: TStringList;
  begin
    Result := '';
    L := SplitList(List);
    try
      if Idx < L.Count then
        Result := Trim(L[Idx]);
    finally
      L.Free;
    end;
  end;

var
  t: Integer;
begin
  t := TMenuItem(Sender).Tag;
  case t of
    MV_USORT0: SortByCol(2);
    MV_USORT1: SortByCol(0);
    MV_USORT2: SortByCol(1);
    MV_FSORT0, MV_FSORT1, MV_FSORT2:
      begin
        case t of
          MV_FSORT1: FOpt.FolderSort := 'az';
          MV_FSORT2: FOpt.FolderSort := 'za';
        else
          FOpt.FolderSort := '';
        end;
        FOpt.FolderOrder := '';
        ViewChanged;
      end;
    MV_FCLEAR:
      begin
        FOpt.FolderOrder := '';
        ViewChanged;
      end;
    MV_CODESTD, MV_CODECUSTOM:
      begin
        FOpt.CodeCustom := t = MV_CODECUSTOM;
        ViewChanged;
      end;
    MV_CODEEDIT:
      if EditCodeMap(Self, FOpt.CodeMap, FOpt.CodeCustom) then
        ViewChanged;
    MV_COLNAME: ToggleCol('name');
    MV_COLDEPT: ToggleCol('dept');
    MV_COLSIZE: ToggleCol('size');
    MV_SHOWALL:
      begin
        FOpt.HiddenUsers := '';
        FOpt.HiddenDirs := '';
        ViewChanged;
      end;
  else
    if (t >= MV_SHOWDIR) then
      FOpt.HiddenDirs := ListRemove(FOpt.HiddenDirs, NthItem(FOpt.HiddenDirs, t - MV_SHOWDIR))
    else if t >= MV_SHOWUSER then
      FOpt.HiddenUsers := ListRemove(FOpt.HiddenUsers, NthItem(FOpt.HiddenUsers, t - MV_SHOWUSER))
    else
      Exit;
    ViewChanged;
  end;
end;

procedure TPermPanel.ExportClick(Sender: TObject);
var
  dlg: TSaveDialog;
  fn, ext: string;
  o: TPermOptions;
  ordered, m: TPermMatrix;
  remember: Boolean;
  i: Integer;
begin
  if FFull = nil then
    Exit;
  EndEdit(True);
  SaveOptions;
  o := GatherOptions;
  // danh sách chọn theo đúng thứ tự đang hiển thị (gồm cả mục đang ẩn)
  ordered := BuildPermView(FFull, o, False);
  try
    for i := 1 to High(Swatches) do   // màu level đang chọn – cho bản xem trước
      if i < MAX_LEVEL_COLORS then
        ordered.Colors[i] := ColorToHex(Swatches[i].Color);
    if not PermExportDialog(Self, ordered, o, FExpFmt, remember) then
      Exit;
  finally
    ordered.Free;
  end;
  if remember then
  begin
    FOpt.HideCols := o.HideCols;
    FOpt.OmitParts := o.OmitParts;
    FOpt.CodeCustom := o.CodeCustom;
    FOpt.HiddenUsers := o.HiddenUsers;
    FOpt.HiddenDirs := o.HiddenDirs;
    ViewChanged;
  end;
  case FExpFmt of
    pefHtml: ext := '.html';
    pefCsv: ext := '.csv';
  else
    ext := '.xlsx';
  end;
  dlg := TSaveDialog.Create(Self);
  try
    dlg.Title := _('Xuất ma trận phân quyền');
    case FExpFmt of
      pefHtml: dlg.Filter := _('HTML – bảng ma trận (*.html)|*.html');
      pefCsv: dlg.Filter := _('CSV – dạng dọc để lọc, pivot (*.csv)|*.csv');
    else
      dlg.Filter := _('Excel – bảng ma trận có màu (*.xlsx)|*.xlsx');
    end;
    dlg.DefaultExt := Copy(ext, 2, 9);
    dlg.FileName := 'tFolderAudit_' + IfThen(IsVi, 'phanquyen', 'permissions') + '_' + SafeFileName(ExtractFileName(ExcludeTrailingPathDelimiter(FFull.Root))) +
      '_' + FormatDateTime('yyyy-mm-dd', Now);
    if FSettings.ExportDir <> '' then
      dlg.InitialDir := FSettings.ExportDir;
    dlg.Options := dlg.Options + [ofOverwritePrompt];
    if not dlg.Execute then
      Exit;
    fn := ChangeFileExt(dlg.FileName, ext);
    FSettings.ExportDir := ExtractFileDir(fn);
    m := BuildPermView(FFull, o, True);
    try
      for i := 1 to High(Swatches) do
        if i < MAX_LEVEL_COLORS then
          m.Colors[i] := ColorToHex(Swatches[i].Color);
      try
        case FExpFmt of
          pefHtml: WritePermHtml(m, fn);
          pefCsv: WritePermCsv(m, fn);
        else
          WritePermXlsx(m, fn);
        end;
        LblDetail.Caption := _('Đã xuất: ') + fn;
        ShellOpen(fn);
      except
        on E: Exception do
          MessageDlg(_('Không ghi được file: ') + E.Message, mtError, [mbOK], 0);
      end;
    finally
      m.Free;
    end;
  finally
    dlg.Free;
  end;
end;

end.
