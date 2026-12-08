{ tFolderAudit – tính số liệu báo cáo từ cây thư mục: top file, top thư mục, theo loại file,
  theo tuổi file, nhận xét & khuyến nghị. Dùng chung cho giao diện, HTML, PDF, CSV và dòng lệnh. }
unit tfa_report;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, tfa_model, tfa_profiles, tfa_combo, tfa_tmlayout, tfa_trend, tfa_owners, tfa_manifest;

{ đánh dấu nhận xét cần chú ý (tô màu cảnh báo): Advice.AddObject(chuỗi, ADVICE_WARN) }
function ADVICE_WARN: TObject;

type
  TFileRef = record
    Dir: TDirNode;
    Idx: Integer;
  end;
  TFileRefArray = array of TFileRef;
  PFileRefArray = ^TFileRefArray;

  TStatRow = record
    Key: string;        // đuôi file / mã nhóm
    Caption: string;    // tên hiển thị
    Category: string;
    Count: Int64;
    Size: Int64;
    Pct: Double;
  end;
  TStatRowArray = array of TStatRow;

  TTreeRow = record
    Depth: Integer;
    Name, Path: string;
    Size, Alloc: Int64;
    PctRoot, PctParent: Double;
    Files, Dirs: Int64;
    MTime: TDateTime;
    Denied: Boolean;
  end;
  TTreeRowArray = array of TTreeRow;

  TFileRow = record
    Name, Dir: string;
    Size, Alloc: Int64;
    MTime: TDateTime;
  end;
  TFileRowArray = array of TFileRow;

  { một nhóm dữ liệu (phòng ban…): thư mục chọn làm "khoá" của báo cáo }
  TUnitRow = record
    Name: string;       // đường dẫn tương đối so với gốc, VD A\A1 (dòng "Phần còn lại": rỗng)
    Path: string;
    Dir: TDirNode;      // nil nếu không tìm thấy / dòng còn lại
    Size, Alloc, Files, Dirs, Denied: Int64;
    OldCount, OldSize: Int64;
    Pct: Double;        // % so với tổng thư mục gốc
    MTime: TDateTime;
    Missing: Boolean;   // khai báo nhưng không có thư mục này
    IsRest: Boolean;    // dòng "Phần còn lại"
    Title: string;      // tên hiển thị (bảng ánh xạ) – rỗng thì dùng Name
    Group: string;      // nhóm (khối, phòng ban…) – gom báo cáo theo nhóm
    Nested: Boolean;    // nằm trong một nhóm dữ liệu khác (không cộng trùng khi gom nhóm)
    Net: Boolean;       // chế độ trừ nhóm con: Size… của nhóm cha đã trừ phần nhóm con nằm trong nó
    Gross: Int64;       // dung lượng cả thư mục (chưa trừ nhóm con) – dùng cho ảnh chụp / so sánh
    ParentDir: TDirNode; // nhóm cha gần nhất (nil = không lồng)
    ParentLabel: string; // tên nhóm cha (ghi chú "đã trừ khỏi …")
    NetExcl: string;    // các nhóm con đã trừ ra (ghi chú "không gồm …")
    Delta: Int64;       // thay đổi dung lượng so với lần quét trước
    HasDelta: Boolean;
  end;
  TUnitRowArray = array of TUnitRow;

  { một dòng bảng ánh xạ nhóm dữ liệu: thư mục (được dùng * ?) → tên hiển thị, nhóm }
  TUnitMapEntry = record
    Path, Title, Group: string;
  end;
  TUnitMapArray = array of TUnitMapEntry;

  { bảng chéo (phân tích nhiều chiều): hàng = nhóm dữ liệu / thư mục, cột = loại file hoặc nhóm tuổi; giá trị = dung lượng }
  TCrossTab = record
    Title, RowHead: string;
    Cols, Rows: array of string;
    Vals: array of array of Int64;
    RowTotals, ColTotals: array of Int64;
    Total: Int64;
  end;

  { so sánh với lần quét trước }
  TCmpStatus = (csChanged, csNew, csRemoved);
  TCompareRow = record
    Name, Path: string;
    Before, After: Int64;
    Status: TCmpStatus;
  end;
  TCompareRowArray = array of TCompareRow;

  TScanInfo = record
    Path: string;
    ScanMs: Int64;
    Partial: Boolean;
    Elevated: Boolean;
    ScanEnd: TDateTime;
  end;

  { TReport }

  TReport = class
  public
    P: TReportProfile;      // bản sao hồ sơ
    RootPath: string;
    Generated: TDateTime;
    Info: TScanInfo;
    Machine, UserName, OSName: string;
    HasDrive: Boolean;
    DriveRoot: string;
    DriveTotal, DriveFree: Int64;
    TotalSize, TotalAlloc, TotalFiles, TotalDirs, DeniedCount: Int64;
    Tree: TTreeRowArray;
    // bản đồ dung lượng: ô tính sẵn trong khung ảo TM_W × TM_H (tfa_tmlayout); tên / đường dẫn chép ra
    Tm: TTmBoxArray;
    TmNames, TmPaths: array of string;
    TopDirs: TTreeRowArray;
    TopFiles: TFileRowArray;
    Types: TStatRowArray;
    Cats: TStatRowArray;
    Ages: TStatRowArray;
    Denied: TStringList;
    Advice: TStringList;
    Units: TUnitRowArray;
    UnitGroups: TUnitRowArray;
    CrossCats, CrossAges: TCrossTab;
    // so sánh với lần quét trước (điền bởi tfa_snapshot.AttachCompare)
    CmpHas: Boolean;
    CmpTime: TDateTime;
    CmpFile: string;
    CmpSize, CmpFiles, CmpDirs: Int64;
    CmpRows: TCompareRowArray;
    OldCount, OldSize: Int64;
    Owners: TOwnerStats;    // dung lượng theo chủ sở hữu (P.SecOwners; toàn bộ thư mục đã quét)
    OwnersPending: Boolean; // xem trước: chưa đọc chủ sở hữu (chỉ đọc khi xuất)
    Manifest: TManifestSummary;   // danh mục SHA-256 đã ghi khi xuất (P.SecManifest – điền bởi tfa_split.RunExport)
    Trend: TTrendInfo;      // xu hướng dung lượng từ lịch sử quét (P.SecTrend; toàn bộ thư mục đã quét; báo cáo tách không có)
    Combo: TComboData;      // kết hợp dung lượng × phân quyền (P.SecPerm)
    PartTitle: string;      // báo cáo một nhóm dữ liệu / nhóm khi xuất tách (tên nhóm dữ liệu) – '' = báo cáo thường
    // phạm vi báo cáo = chỉ các nhóm dữ liệu đã ánh xạ (P.UnitScope): mọi số liệu tính trên thư mục của các nhóm dữ liệu
    ScopeOn: Boolean;
    ScopeCount: Integer;                 // số nhóm dữ liệu cấp ngoài cùng (không lồng) tạo nên phạm vi
    ScanSize, ScanFiles, ScanDirs: Int64; // toàn bộ thư mục đã quét (để đối chiếu)
    OutSize, OutFiles: Int64;            // ngoài phạm vi báo cáo
    ScopePaths, ScopeTitles: TStringList; // đường dẫn đầy đủ của nhóm dữ liệu → tên hiển thị (dài trước)
    constructor Create;
    destructor Destroy; override;
    function DriveUsedPct: Double;
    { đường dẫn hiển thị: .\a\b; khi phạm vi = nhóm dữ liệu: "Tên nhóm dữ liệu › a › b" }
    function RelPath(const Path: string): string;
    { đường dẫn nằm trong phạm vi báo cáo (luôn True khi phạm vi = toàn bộ) }
    function InScope(const Path: string): Boolean;
    { phạm vi chiếm bao nhiêu % dữ liệu đã quét }
    function ScopePct: Double;
    { tên hiển thị của đúng thư mục nhóm dữ liệu ('' nếu không phải nhóm dữ liệu) }
    function ScopeTitle(const Path: string): string;
  end;

const
  TM_W = 1000;
  TM_H = 540;
  AgeCaptions: array[0..5] of string = ('Dưới 30 ngày', '1 – 6 tháng', '6 – 12 tháng',
    '1 – 2 năm', '2 – 5 năm', 'Trên 5 năm');

function FileCategory(const Ext: string): string;
{ chỉ số loại file (0..CatCount-1; CatCount-1 = Khác) – dùng cho treemap tô màu theo loại }
function CatIndex(const Ext: string): Integer;
function CatCount: Integer;
function CatName(I: Integer): string;
function ExtOf(const FileName: string): string;
function CollectTopFiles(Root: TDirNode; N: Integer): TFileRefArray;
function CollectTopDirs(Root: TDirNode; N: Integer): TDirNodeArray;
function ComputeTypes(Root: TDirNode; out Cats: TStatRowArray): TStatRowArray;
function ComputeAges(Root: TDirNode; RefDate: TDateTime): TStatRowArray;
procedure CollectDenied(Root: TDirNode; L: TStrings; Max: Integer);
function ErrorText(Code: LongWord): string;
{ Nhóm dữ liệu: Spec = danh sách thư mục tương đối so với gốc, ngăn cách ";" hoặc xuống dòng,
  được dùng * ? – VD "Kế toán;Kinh doanh\*;Dự án\2026\*". "*" = mọi thư mục cấp 1.
  Thư mục nằm trong nhóm dữ liệu khác vẫn được liệt kê nhưng không tính trùng vào "Phần còn lại". }
function SplitUnitSpec(const Spec: string): TStringList;
{ Bảng ánh xạ: mỗi mục "thư mục = Tên hiển thị | Nhóm" (tên & nhóm không bắt buộc) }
function CleanUnitPath(const P: string): string;
function ParseUnitSpec(const Spec: string): TUnitMapArray;
function BuildUnitSpec(const Map: TUnitMapArray): string;
function UnitLabel(const U: TUnitRow): string;
{ gom các nhóm dữ liệu cùng nhóm (không cộng trùng nhóm dữ liệu lồng nhau); rỗng nếu không nhóm dữ liệu nào có nhóm }
function ComputeUnitGroups(const U: TUnitRowArray; RootSize: Int64): TUnitRowArray;
{ NetNested: nhóm dữ liệu chứa nhóm dữ liệu khác (VD Kế toán và Kế toán\Hoá đơn) thì trừ phần nhóm con khỏi nhóm cha →
  mỗi byte chỉ tính cho một nhóm dữ liệu, tổng các dòng (kèm "Phần còn lại") = 100% }
function ComputeUnits(Root: TDirNode; const Spec: string; AddRest: Boolean; OldCutoff: TDateTime;
  NetNested: Boolean = True): TUnitRowArray;
{ có nhóm dữ liệu nằm trong nhóm dữ liệu khác không (để hiện tuỳ chọn trừ nhóm con) }
function HasNestedUnits(const U: TUnitRowArray): Boolean;
procedure WriteUnitsCsv(const U: TUnitRowArray; const FileName: string; Sep: Char);
function BuildReport(Root: TDirNode; Prof: TReportProfile; const AInfo: TScanInfo): TReport;
{ True khi dựng báo cáo để xem trước – bỏ qua phần chậm (đọc chủ sở hữu từng file) }
var
  ReportPreviewMode: Boolean = False;

{ xuất nhiều báo cáo từ một lần quét (tách theo nhóm dữ liệu): đọc quyền một lần cho mọi báo cáo kết hợp.
  Begin trước báo cáo đầy đủ (đủ mọi nhóm dữ liệu) – các báo cáo sau dùng lại, chỉ lọc theo phạm vi của mình. }
procedure ComboCacheBegin;
procedure ComboCacheEnd;
{ phân tích nhiều chiều: hàng = nhóm dữ liệu (nếu có) hoặc thư mục cấp 1 }
procedure ComputeCross(Root: TDirNode; const Units: TUnitRowArray; RefDate: TDateTime; MaxCols: Integer;
  out Cats, Ages: TCrossTab);
procedure WriteCsv(Root: TDirNode; const FileName: string; Sep: Char);

implementation

uses
  StrUtils, tfa_fmt, tfa_sys, tfa_scan, tfa_perm, tfa_permprof, tfa_i18n;

function ADVICE_WARN: TObject;
begin
  Result := TObject(PtrInt(1));
end;


{ ---------- loại file ---------- }

type
  TCatDef = record
    Name: string;
    Exts: string;
  end;

const
  CatDefs: array[0..10] of TCatDef = (
    (Name: 'Video'; Exts: ' mp4 mkv avi mov wmv flv webm m4v mpg mpeg ts mts m2ts 3gp vob rmvb '),
    (Name: 'Ảnh'; Exts: ' jpg jpeg png gif bmp tif tiff webp heic heif raw cr2 cr3 nef arw dng psd ai svg ico '),
    (Name: 'Âm thanh'; Exts: ' mp3 wav flac aac m4a ogg wma opus mid midi aiff '),
    (Name: 'Tài liệu'; Exts: ' doc docx xls xlsx xlsm ppt pptx pdf txt rtf odt ods odp csv md xml json html htm epub one vsd vsdx '),
    (Name: 'Email'; Exts: ' pst ost eml msg mbox '),
    (Name: 'Nén & sao lưu'; Exts: ' zip rar 7z tar gz tgz bz2 xz zst cab bak bkf tib vbk vib iso img wim esd vhd vhdx vmdk ova '),
    (Name: 'Cơ sở dữ liệu'; Exts: ' mdf ldf ndf db sqlite sqlite3 mdb accdb dbf frm ibd myd myi fdb gdb '),
    (Name: 'Phần mềm'; Exts: ' exe msi msix dll sys ocx apk aab dmg pkg appx jar cpl drv '),
    (Name: 'Mã nguồn'; Exts: ' pas pp lpr lpi dfm lfm js ts tsx jsx py java c cpp h hpp cs go rs php rb css scss sql sh ps1 bat cmd vbs '),
    (Name: 'Tạm & nhật ký'; Exts: ' tmp temp log cache dmp mdmp etl old chk '),
    (Name: 'Font'; Exts: ' ttf otf woff woff2 fon '));

function FileCategory(const Ext: string): string;
var
  e: string;
  i: Integer;
begin
  e := ' ' + LowerCase(Ext) + ' ';
  if e = '  ' then
    Exit(_('Khác'));
  for i := 0 to High(CatDefs) do
    if Pos(e, CatDefs[i].Exts) > 0 then
      Exit(_(CatDefs[i].Name));
  Result := _('Khác');
end;

function ExtOf(const FileName: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := Length(FileName) downto 1 do
    if FileName[i] = '.' then
    begin
      if i = 1 then
        Exit('');
      Result := LowerCase(Copy(FileName, i + 1, MaxInt));
      if Length(Result) > 12 then
        Result := '';
      Exit;
    end;
end;

{ ---------- top file (min-heap) ---------- }

type
  TTopFilesCtx = record
    Heap: TFileRefArray;
    Count, Cap: Integer;
  end;
  PTopFilesCtx = ^TTopFilesCtx;

function RefSize(const R: TFileRef): Int64; inline;
begin
  Result := R.Dir.Files[R.Idx].Size;
end;

procedure HeapDown(var H: TFileRefArray; N, I: Integer);
var
  l, r, m: Integer;
  t: TFileRef;
begin
  while True do
  begin
    l := 2 * I + 1;
    r := l + 1;
    m := I;
    if (l < N) and (RefSize(H[l]) < RefSize(H[m])) then
      m := l;
    if (r < N) and (RefSize(H[r]) < RefSize(H[m])) then
      m := r;
    if m = I then
      Exit;
    t := H[I];
    H[I] := H[m];
    H[m] := t;
    I := m;
  end;
end;

procedure HeapUp(var H: TFileRefArray; I: Integer);
var
  p: Integer;
  t: TFileRef;
begin
  while I > 0 do
  begin
    p := (I - 1) div 2;
    if RefSize(H[I]) >= RefSize(H[p]) then
      Exit;
    t := H[I];
    H[I] := H[p];
    H[p] := t;
    I := p;
  end;
end;

procedure VisitTopFiles(Node: TDirNode; Data: Pointer);
var
  c: PTopFilesCtx;
  i: Integer;
  r: TFileRef;
begin
  c := PTopFilesCtx(Data);
  for i := 0 to Node.FileCount - 1 do
  begin
    if Node.Files[i].Deleted then
      Continue;
    r.Dir := Node;
    r.Idx := i;
    if c^.Count < c^.Cap then
    begin
      c^.Heap[c^.Count] := r;
      Inc(c^.Count);
      HeapUp(c^.Heap, c^.Count - 1);
    end
    else if Node.Files[i].Size > RefSize(c^.Heap[0]) then
    begin
      c^.Heap[0] := r;
      HeapDown(c^.Heap, c^.Count, 0);
    end;
  end;
end;

function CollectTopFiles(Root: TDirNode; N: Integer): TFileRefArray;
var
  ctx: TTopFilesCtx;
  i, n2: Integer;
  t: TFileRef;
begin
  Result := nil;
  if (Root = nil) or (N <= 0) then
    Exit;
  SetLength(ctx.Heap, N);
  ctx.Count := 0;
  ctx.Cap := N;
  WalkDirs(Root, @VisitTopFiles, @ctx);
  // heap-sort giảm dần
  n2 := ctx.Count;
  while n2 > 1 do
  begin
    t := ctx.Heap[0];
    ctx.Heap[0] := ctx.Heap[n2 - 1];
    ctx.Heap[n2 - 1] := t;
    Dec(n2);
    HeapDown(ctx.Heap, n2, 0);
  end;
  SetLength(Result, ctx.Count);
  for i := 0 to ctx.Count - 1 do
    Result[i] := ctx.Heap[i];
end;

{ ---------- thư mục chứa nhiều dữ liệu (file trực tiếp) ---------- }

type
  TDirListCtx = record
    L: TList;
  end;
  PDirListCtx = ^TDirListCtx;

procedure VisitAllDirs(Node: TDirNode; Data: Pointer);
begin
  if Node.OwnSize > 0 then
    PDirListCtx(Data)^.L.Add(Node);
end;

function CmpOwnSize(A, B: Pointer): Integer;
begin
  Result := CompareValue(TDirNode(B).OwnSize, TDirNode(A).OwnSize);
end;

function CollectTopDirs(Root: TDirNode; N: Integer): TDirNodeArray;
var
  ctx: TDirListCtx;
  i: Integer;
begin
  Result := nil;
  if (Root = nil) or (N <= 0) then
    Exit;
  ctx.L := TList.Create;
  try
    WalkDirs(Root, @VisitAllDirs, @ctx);
    ctx.L.Sort(@CmpOwnSize);
    SetLength(Result, Min(N, ctx.L.Count));
    for i := 0 to High(Result) do
      Result[i] := TDirNode(ctx.L[i]);
  finally
    ctx.L.Free;
  end;
end;

{ ---------- theo loại file ---------- }

type
  TTypeCtx = record
    Map: TStringList;   // ext → index trong Rows
    Rows: TStatRowArray;
    N: Integer;
  end;
  PTypeCtx = ^TTypeCtx;

procedure VisitTypes(Node: TDirNode; Data: Pointer);
var
  c: PTypeCtx;
  i, k: Integer;
  e: string;
begin
  c := PTypeCtx(Data);
  for i := 0 to Node.FileCount - 1 do
    with Node.Files[i] do
    begin
      if Deleted then
        Continue;
      e := ExtOf(Name);
      k := c^.Map.IndexOf(e);
      if k < 0 then
      begin
        if c^.N = Length(c^.Rows) then
          SetLength(c^.Rows, c^.N * 2 + 32);
        c^.Rows[c^.N].Key := e;
        c^.Rows[c^.N].Count := 0;
        c^.Rows[c^.N].Size := 0;
        k := c^.N;
        c^.Map.AddObject(e, TObject(PtrInt(k)));
        Inc(c^.N);
      end
      else
        k := PtrInt(c^.Map.Objects[k]);
      Inc(c^.Rows[k].Count);
      Inc(c^.Rows[k].Size, Size);
    end;
end;

procedure SortStatRows(var R: TStatRowArray);
var
  i, j: Integer;
  t: TStatRow;
begin
  // chèn – số dòng nhỏ (vài trăm đuôi file)
  for i := 1 to High(R) do
  begin
    t := R[i];
    j := i - 1;
    while (j >= 0) and (R[j].Size < t.Size) do
    begin
      R[j + 1] := R[j];
      Dec(j);
    end;
    R[j + 1] := t;
  end;
end;

function ComputeTypes(Root: TDirNode; out Cats: TStatRowArray): TStatRowArray;
var
  ctx: TTypeCtx;
  i, k: Integer;
  total: Int64;
  cmap: TStringList;
begin
  Result := nil;
  Cats := nil;
  if Root = nil then
    Exit;
  ctx.Map := TStringList.Create;
  ctx.Map.Sorted := True;
  ctx.Map.CaseSensitive := True;
  ctx.Rows := nil;
  ctx.N := 0;
  cmap := TStringList.Create;
  try
    WalkDirs(Root, @VisitTypes, @ctx);
    SetLength(ctx.Rows, ctx.N);
    total := Root.TotalSize;
    for i := 0 to ctx.N - 1 do
      with ctx.Rows[i] do
      begin
        Category := FileCategory(Key);
        if Key = '' then
          Caption := _('(không có đuôi)')
        else
          Caption := '.' + Key;
        if total > 0 then
          Pct := Size * 100.0 / total
        else
          Pct := 0;
        k := cmap.IndexOf(Category);
        if k < 0 then
        begin
          SetLength(Cats, Length(Cats) + 1);
          k := High(Cats);
          Cats[k].Key := Category;
          Cats[k].Caption := Category;
          Cats[k].Category := Category;
          Cats[k].Count := 0;
          Cats[k].Size := 0;
          cmap.AddObject(Category, TObject(PtrInt(k)));
        end
        else
          k := PtrInt(cmap.Objects[k]);
        Inc(Cats[k].Count, Count);
        Inc(Cats[k].Size, Size);
      end;
    for i := 0 to High(Cats) do
      if total > 0 then
        Cats[i].Pct := Cats[i].Size * 100.0 / total
      else
        Cats[i].Pct := 0;
    Result := ctx.Rows;
    SortStatRows(Result);
    SortStatRows(Cats);
  finally
    ctx.Map.Free;
    cmap.Free;
  end;
end;

{ ---------- theo tuổi file ---------- }

type
  TAgeCtx = record
    Ref: TDateTime;
    Rows: TStatRowArray;
  end;
  PAgeCtx = ^TAgeCtx;

function AgeBucket(Days: Double): Integer; inline;
begin
  if Days <= 30 then Result := 0
  else if Days <= 182 then Result := 1
  else if Days <= 365 then Result := 2
  else if Days <= 730 then Result := 3
  else if Days <= 1826 then Result := 4
  else Result := 5;
end;

procedure VisitAges(Node: TDirNode; Data: Pointer);
var
  c: PAgeCtx;
  i, b: Integer;
begin
  c := PAgeCtx(Data);
  for i := 0 to Node.FileCount - 1 do
    with Node.Files[i] do
    begin
      if Deleted then
        Continue;
      if MTime <= 1 then
        b := 5
      else
        b := AgeBucket(c^.Ref - MTime);
      Inc(c^.Rows[b].Count);
      Inc(c^.Rows[b].Size, Size);
    end;
end;

function ComputeAges(Root: TDirNode; RefDate: TDateTime): TStatRowArray;
var
  ctx: TAgeCtx;
  i: Integer;
begin
  SetLength(ctx.Rows, 6);
  for i := 0 to 5 do
  begin
    ctx.Rows[i].Key := IntToStr(i);
    ctx.Rows[i].Caption := _(AgeCaptions[i]);
    ctx.Rows[i].Count := 0;
    ctx.Rows[i].Size := 0;
  end;
  ctx.Ref := RefDate;
  if Root <> nil then
  begin
    WalkDirs(Root, @VisitAges, @ctx);
    for i := 0 to 5 do
      if Root.TotalSize > 0 then
        ctx.Rows[i].Pct := ctx.Rows[i].Size * 100.0 / Root.TotalSize;
  end;
  Result := ctx.Rows;
end;

{ ---------- thư mục không đọc được ---------- }

type
  TDeniedCtx = record
    L: TStrings;
    Max: Integer;
  end;
  PDeniedCtx = ^TDeniedCtx;

function ErrorText(Code: LongWord): string;
begin
  case Code of
    0: Result := '';
    2, 3: Result := _('Không tìm thấy');
    5: Result := _('Không có quyền truy cập');
    32: Result := _('Đang bị chương trình khác dùng');
    53, 64, 67: Result := _('Không kết nối được máy chủ / ổ mạng');
    1920, 1921: Result := _('Liên kết không truy cập được');
  else
    Result := _('Lỗi ') + IntToStr(Code);
  end;
end;

procedure VisitDenied(Node: TDirNode; Data: Pointer);
var
  c: PDeniedCtx;
begin
  c := PDeniedCtx(Data);
  if ((dfDenied in Node.Flags) or (dfError in Node.Flags)) and (c^.L.Count < c^.Max) then
    c^.L.AddObject(Node.FullPath + #9 + ErrorText(Node.ErrorCode), Node);
end;

procedure CollectDenied(Root: TDirNode; L: TStrings; Max: Integer);
var
  ctx: TDeniedCtx;
begin
  ctx.L := L;
  ctx.Max := Max;
  WalkDirs(Root, @VisitDenied, @ctx);
end;

{ ---------- cây cho báo cáo ---------- }

procedure SortDirsBySize(var A: TDirNodeArray);
var
  i, j: Integer;
  t: TDirNode;
begin
  for i := 1 to High(A) do
  begin
    t := A[i];
    j := i - 1;
    while (j >= 0) and (A[j].TotalSize < t.TotalSize) do
    begin
      A[j + 1] := A[j];
      Dec(j);
    end;
    A[j + 1] := t;
  end;
end;

procedure AddTreeRows(Rep: TReport; Node: TDirNode; Depth, MaxDepth: Integer; RootSize: Int64);
var
  r: TTreeRow;
  kids: TDirNodeArray;
  i: Integer;
begin
  r.Depth := Depth;
  if Depth = 0 then
    r.Name := Node.FullPath
  else
    r.Name := Node.Name;
  r.Path := Node.FullPath;
  r.Size := Node.TotalSize;
  r.Alloc := Node.TotalAlloc;
  r.Files := Node.TotalFiles;
  r.Dirs := Node.TotalDirs;
  r.MTime := Node.NewestMTime;
  r.Denied := (dfDenied in Node.Flags);
  if RootSize > 0 then
    r.PctRoot := Node.TotalSize * 100.0 / RootSize
  else
    r.PctRoot := 0;
  if (Node.Parent <> nil) and (Node.Parent.TotalSize > 0) then
    r.PctParent := Node.TotalSize * 100.0 / Node.Parent.TotalSize
  else
    r.PctParent := 100;
  SetLength(Rep.Tree, Length(Rep.Tree) + 1);
  Rep.Tree[High(Rep.Tree)] := r;
  if Depth >= MaxDepth then
    Exit;
  SetLength(kids, Node.DirCount);
  for i := 0 to Node.DirCount - 1 do
    kids[i] := Node.Dirs[i];
  SortDirsBySize(kids);
  for i := 0 to High(kids) do
  begin
    if (RootSize > 0) and (kids[i].TotalSize * 100.0 / RootSize < Rep.P.TreeMinPct) then
      Break;
    if Length(Rep.Tree) >= 2000 then
      Break;
    AddTreeRows(Rep, kids[i], Depth + 1, MaxDepth, RootSize);
  end;
end;

type
  TOldCtx = record
    Cutoff: TDateTime;
    Count, Size: Int64;
  end;
  POldCtx = ^TOldCtx;

procedure VisitOld(Node: TDirNode; Data: Pointer);
var
  i: Integer;
begin
  with POldCtx(Data)^ do
    for i := 0 to Node.FileCount - 1 do
      if (not Node.Files[i].Deleted) and (Node.Files[i].MTime > 1) and (Node.Files[i].MTime < Cutoff) then
      begin
        Inc(Count);
        Inc(Size, Node.Files[i].Size);
      end;
end;

{ TReport }

constructor TReport.Create;
begin
  inherited Create;
  P := TReportProfile.Create;
  Denied := TStringList.Create;
  Advice := TStringList.Create;
  ScopePaths := TStringList.Create;
  ScopeTitles := TStringList.Create;
end;

destructor TReport.Destroy;
begin
  P.Free;
  Denied.Free;
  Advice.Free;
  ScopePaths.Free;
  ScopeTitles.Free;
  inherited Destroy;
end;

function TReport.DriveUsedPct: Double;
begin
  if HasDrive and (DriveTotal > 0) then
    Result := (DriveTotal - DriveFree) * 100.0 / DriveTotal
  else
    Result := 0;
end;

function UnderPath(const Path, Base: string): Boolean;
begin
  Result := SameText(Path, Base) or SameText(Copy(Path, 1, Length(Base) + 1), IncludeTrailingPathDelimiter(Base));
end;

function TReport.ScopePct: Double;
begin
  if ScanSize > 0 then
    Result := TotalSize * 100.0 / ScanSize
  else
    Result := 100;
end;

function TReport.InScope(const Path: string): Boolean;
var
  i: Integer;
begin
  if not ScopeOn then
    Exit(True);
  for i := 0 to ScopePaths.Count - 1 do
    if UnderPath(Path, ScopePaths[i]) then
      Exit(True);
  Result := False;
end;

function TReport.ScopeTitle(const Path: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to ScopePaths.Count - 1 do
    if SameText(ExcludeTrailingPathDelimiter(Path), ScopePaths[i]) then
      Exit(ScopeTitles[i]);
end;

function TReport.RelPath(const Path: string): string;
var
  base: string;
  i: Integer;
begin
  if ScopeOn then
    for i := 0 to ScopePaths.Count - 1 do   // dài trước → nhóm dữ liệu lồng bên trong được ưu tiên
      if UnderPath(Path, ScopePaths[i]) then
      begin
        Result := ScopeTitles[i] + StringReplace(Copy(ExcludeTrailingPathDelimiter(Path), Length(ScopePaths[i]) + 1, MaxInt),
          PathDelim, ' › ', [rfReplaceAll]);
        Exit;
      end;
  base := IncludeTrailingPathDelimiter(RootPath);
  if SameText(Path, RootPath) or SameText(IncludeTrailingPathDelimiter(Path), base) then
    Result := '.' + PathDelim
  else if SameText(Copy(Path, 1, Length(base)), base) then
    Result := '.' + PathDelim + Copy(Path, Length(base) + 1, MaxInt)
  else
    Result := Path;
end;

{ ---------- nhóm dữ liệu ---------- }

function CleanUnitPath(const P: string): string;
begin
  Result := Trim(StringReplace(P, '/', '\', [rfReplaceAll]));
  while (Result <> '') and (Result[1] in ['\', '.']) and not ((Length(Result) > 1) and (Result[1] = '.') and (Result[2] = '.')) do
    Delete(Result, 1, 1);
  while (Result <> '') and (Result[Length(Result)] = '\') do
    SetLength(Result, Length(Result) - 1);
end;

function ParseUnitSpec(const Spec: string): TUnitMapArray;
var
  s, t, path, title, grp: string;
  k, i, n: Integer;
  dup: Boolean;
begin
  Result := nil;
  n := 0;
  s := StringReplace(Spec, #13, '', [rfReplaceAll]);
  s := StringReplace(s, #10, ';', [rfReplaceAll]);
  for t in s.Split([';']) do
  begin
    path := Trim(t);
    title := '';
    grp := '';
    k := Pos('|', path);
    if k > 0 then
    begin
      grp := Trim(Copy(path, k + 1, MaxInt));
      path := Copy(path, 1, k - 1);
    end;
    k := Pos('=', path);
    if k > 0 then
    begin
      title := Trim(Copy(path, k + 1, MaxInt));
      path := Copy(path, 1, k - 1);
    end;
    path := CleanUnitPath(path);
    if path = '' then
      Continue;
    dup := False;
    for i := 0 to n - 1 do
      if SameText(Result[i].Path, path) then
        dup := True;
    if dup then
      Continue;
    SetLength(Result, n + 1);
    Result[n].Path := path;
    Result[n].Title := title;
    Result[n].Group := grp;
    Inc(n);
  end;
end;

function BuildUnitSpec(const Map: TUnitMapArray): string;
var
  i: Integer;
  e: string;
begin
  Result := '';
  for i := 0 to High(Map) do
  begin
    e := CleanUnitPath(Map[i].Path);
    if e = '' then
      Continue;
    if Trim(Map[i].Title) <> '' then
      e := e + ' = ' + Trim(Map[i].Title);
    if Trim(Map[i].Group) <> '' then
      e := e + ' | ' + Trim(Map[i].Group);
    if Result <> '' then
      Result := Result + ';';
    Result := Result + e;
  end;
end;

function SplitUnitSpec(const Spec: string): TStringList;
var
  m: TUnitMapArray;
  i: Integer;
begin
  Result := TStringList.Create;
  m := ParseUnitSpec(Spec);
  for i := 0 to High(m) do
    Result.Add(m[i].Path);
end;

function UnitLabel(const U: TUnitRow): string;
begin
  if U.IsRest then
    Result := _('Phần còn lại')
  else if U.Title <> '' then
    Result := U.Title
  else
    Result := U.Name;
end;

function ComputeUnitGroups(const U: TUnitRowArray; RootSize: Int64): TUnitRowArray;
var
  i, j, n: Integer;
  any: Boolean;
  g: string;
  tmp: TUnitRow;
begin
  Result := nil;
  any := False;
  for i := 0 to High(U) do
    if U[i].Group <> '' then
      any := True;
  if not any then
    Exit;
  n := 0;
  for i := 0 to High(U) do
  begin
    if U[i].Missing or (U[i].Nested and not U[i].Net) then
      Continue;
    if U[i].IsRest then
      g := _('Phần còn lại')
    else if U[i].Group <> '' then
      g := U[i].Group
    else
      g := _('(chưa xếp nhóm)');
    j := 0;
    while (j < n) and (Result[j].Title <> g) do
      Inc(j);
    if j = n then
    begin
      SetLength(Result, n + 1);
      FillChar(Result[n], SizeOf(TUnitRow), 0);
      Result[n].Title := g;
      Result[n].Group := g;
      Result[n].IsRest := U[i].IsRest;
      Result[n].HasDelta := True;
      Inc(n);
    end;
    Inc(Result[j].Size, U[i].Size);
    Inc(Result[j].Alloc, U[i].Alloc);
    Inc(Result[j].Files, U[i].Files);
    Inc(Result[j].Dirs, U[i].Dirs);
    Inc(Result[j].OldSize, U[i].OldSize);
    Inc(Result[j].OldCount, U[i].OldCount);
    Inc(Result[j].Denied, U[i].Denied);
    Inc(Result[j].Delta, U[i].Delta);
    Result[j].HasDelta := Result[j].HasDelta and U[i].HasDelta;
    if U[i].MTime > Result[j].MTime then
      Result[j].MTime := U[i].MTime;
    Inc(Result[j].Dirs, 0);
    Result[j].Name := Result[j].Name + IfThen(Result[j].Name <> '', ', ') + UnitLabel(U[i]);
  end;
  for i := 0 to n - 1 do
    if RootSize > 0 then
      Result[i].Pct := Result[i].Size * 100.0 / RootSize;
  // lớn → nhỏ, "Phần còn lại" cuối
  for i := 1 to n - 1 do
  begin
    tmp := Result[i];
    j := i - 1;
    while (j >= 0) and ((Result[j].IsRest and not tmp.IsRest) or
      ((Result[j].IsRest = tmp.IsRest) and (Result[j].Size < tmp.Size))) do
    begin
      Result[j + 1] := Result[j];
      Dec(j);
    end;
    Result[j + 1] := tmp;
  end;
end;

function HasWild(const S: string): Boolean;
begin
  Result := (Pos('*', S) > 0) or (Pos('?', S) > 0);
end;


type
  TUnitOld = record
    Cutoff: TDateTime;
    Count, Size: Int64;
  end;
  PUnitOld = ^TUnitOld;

procedure VisitOldCount(Node: TDirNode; Data: Pointer);
var
  i: Integer;
begin
  with PUnitOld(Data)^ do
    for i := 0 to Node.FileCount - 1 do
      if (not Node.Files[i].Deleted) and (Node.Files[i].MTime > 1) and (Node.Files[i].MTime < Cutoff) then
      begin
        Inc(Count);
        Inc(Size, Node.Files[i].Size);
      end;
end;

function HasNestedUnits(const U: TUnitRowArray): Boolean;
var
  i: Integer;
begin
  for i := 0 to High(U) do
    if U[i].Nested then
      Exit(True);
  Result := False;
end;

function ComputeUnits(Root: TDirNode; const Spec: string; AddRest: Boolean; OldCutoff: TDateTime;
  NetNested: Boolean): TUnitRowArray;
var
  gross: TUnitRowArray;
  pidx: Integer;
  pats: TStringList;
  map: TUnitMapArray;
  found: TDirNodeArray;
  foundEntry: array of Integer;
  cur, nxt: TDirNodeArray;
  segs: TStringArray;
  i, j, k, n, si: Integer;
  d: TDirNode;
  rel: string;
  isTop: Boolean;
  restSize, restAlloc, restFiles, restDirs: Int64;
  oc: TUnitOld;
  missing: TStringList;
  tmp: TUnitRow;

  function InFound(X: TDirNode): Boolean;
  var
    q: Integer;
  begin
    for q := 0 to High(found) do
      if found[q] = X then
        Exit(True);
    Result := False;
  end;

  function RelOf(X: TDirNode): string;
  begin
    Result := '';
    while (X <> nil) and (X <> Root) do
    begin
      if Result = '' then
        Result := X.Name
      else
        Result := X.Name + '\' + Result;
      X := X.Parent;
    end;
  end;

begin
  Result := nil;
  found := nil;
  missing := TStringList.Create;
  pats := SplitUnitSpec(Spec);
  map := ParseUnitSpec(Spec);
  foundEntry := nil;
  try
    for i := 0 to pats.Count - 1 do
    begin
      segs := pats[i].Split(['\']);
      SetLength(cur, 1);
      cur[0] := Root;
      // quét nhiều nguồn: nhánh cấp 1 mang đường dẫn đầy đủ – mẫu bắt đầu bằng đường dẫn một nguồn thì đi từ nguồn đó
      if Root.Virtual then
        for k := 0 to Root.DirCount - 1 do
        begin
          rel := CleanUnitPath(Root.Dirs[k].Name);   // cùng cách chuẩn hoá với mẫu (\\máy\chia sẻ → máy\chia sẻ)
          if SameText(pats[i], rel) or SameText(Copy(pats[i], 1, Length(rel) + 1), rel + '\') then
          begin
            cur[0] := Root.Dirs[k];
            segs := Copy(pats[i], Length(rel) + 2, MaxInt).Split(['\']);
            if (Length(segs) = 1) and (segs[0] = '') then
              segs := nil;
            Break;
          end;
        end;
      for si := 0 to High(segs) do
      begin
        nxt := nil;
        for j := 0 to High(cur) do
          for k := 0 to cur[j].DirCount - 1 do
            if WildMatch(segs[si], cur[j].Dirs[k].Name) then
            begin
              SetLength(nxt, Length(nxt) + 1);
              nxt[High(nxt)] := cur[j].Dirs[k];
            end;
        cur := nxt;
        if Length(cur) = 0 then
          Break;
      end;
      if (Length(cur) = 0) and not HasWild(pats[i]) then
        missing.AddObject(pats[i], TObject(PtrInt(i)));
      for j := 0 to High(cur) do
        if not InFound(cur[j]) then
        begin
          SetLength(found, Length(found) + 1);
          found[High(found)] := cur[j];
          SetLength(foundEntry, Length(found));
          foundEntry[High(found)] := i;
        end;
    end;

    n := Length(found);
    SetLength(Result, n);
    restSize := Root.TotalSize;
    restAlloc := Root.TotalAlloc;
    restFiles := Root.TotalFiles;
    restDirs := Root.TotalDirs;
    for i := 0 to n - 1 do
    begin
      d := found[i];
      FillChar(Result[i], SizeOf(TUnitRow), 0);
      Result[i].Name := RelOf(d);
      if not HasWild(map[foundEntry[i]].Path) then
        Result[i].Title := map[foundEntry[i]].Title;
      Result[i].Group := map[foundEntry[i]].Group;
      Result[i].Path := d.FullPath;
      Result[i].Dir := d;
      Result[i].Size := d.TotalSize;
      Result[i].Alloc := d.TotalAlloc;
      Result[i].Files := d.TotalFiles;
      Result[i].Dirs := d.TotalDirs;
      Result[i].Denied := d.DeniedCount;
      Result[i].MTime := d.NewestMTime;
      if Root.TotalSize > 0 then
        Result[i].Pct := d.TotalSize * 100.0 / Root.TotalSize;
      oc.Cutoff := OldCutoff;
      oc.Count := 0;
      oc.Size := 0;
      WalkDirs(d, @VisitOldCount, @oc);
      Result[i].OldCount := oc.Count;
      Result[i].OldSize := oc.Size;
      // chỉ trừ vào "phần còn lại" nếu không nằm trong một nhóm dữ liệu khác
      isTop := True;
      rel := '';
      d := d.Parent;
      while (d <> nil) and isTop do
      begin
        if InFound(d) then
          isTop := False;
        d := d.Parent;
      end;
      Result[i].Nested := not isTop;
      Result[i].Net := NetNested;
      Result[i].Gross := Result[i].Size;
      // nhóm cha gần nhất
      d := found[i].Parent;
      while (d <> nil) and not InFound(d) do
        d := d.Parent;
      Result[i].ParentDir := d;
      if isTop then
      begin
        Dec(restSize, Result[i].Size);
        Dec(restAlloc, Result[i].Alloc);
        Dec(restFiles, Result[i].Files);
        Dec(restDirs, Result[i].Dirs + 1);
      end;
    end;
    // trừ nhóm con khỏi nhóm cha (dùng số liệu cả thư mục của nhóm con)
    if NetNested then
    begin
      gross := Copy(Result, 0, n);
      for i := 0 to n - 1 do
        if Result[i].ParentDir <> nil then
          for pidx := 0 to n - 1 do
            if found[pidx] = Result[i].ParentDir then
            begin
              Dec(Result[pidx].Size, gross[i].Size);
              Dec(Result[pidx].Alloc, gross[i].Alloc);
              Dec(Result[pidx].Files, gross[i].Files);
              Dec(Result[pidx].Dirs, gross[i].Dirs + 1);
              Dec(Result[pidx].Denied, gross[i].Denied);
              Dec(Result[pidx].OldCount, gross[i].OldCount);
              Dec(Result[pidx].OldSize, gross[i].OldSize);
              Result[pidx].NetExcl := Result[pidx].NetExcl + IfThen(Result[pidx].NetExcl <> '', ', ') + UnitLabel(gross[i]);
              Result[i].ParentLabel := UnitLabel(gross[pidx]);
            end;
      for i := 0 to n - 1 do
      begin
        Result[i].Size := Max(0, Result[i].Size);
        Result[i].Alloc := Max(0, Result[i].Alloc);
        Result[i].Pct := 0;
        if Root.TotalSize > 0 then
          Result[i].Pct := Result[i].Size * 100.0 / Root.TotalSize;
      end;
    end
    else
      for i := 0 to n - 1 do
        if Result[i].ParentDir <> nil then
          for pidx := 0 to n - 1 do
            if found[pidx] = Result[i].ParentDir then
              Result[i].ParentLabel := UnitLabel(Result[pidx]);
    // lớn → nhỏ
    for i := 1 to n - 1 do
    begin
      tmp := Result[i];
      j := i - 1;
      while (j >= 0) and (Result[j].Size < tmp.Size) do
      begin
        Result[j + 1] := Result[j];
        Dec(j);
      end;
      Result[j + 1] := tmp;
    end;
    for i := 0 to missing.Count - 1 do
    begin
      SetLength(Result, Length(Result) + 1);
      FillChar(Result[High(Result)], SizeOf(TUnitRow), 0);
      Result[High(Result)].Name := missing[i];
      Result[High(Result)].Title := map[PtrInt(missing.Objects[i])].Title;
      Result[High(Result)].Group := map[PtrInt(missing.Objects[i])].Group;
      Result[High(Result)].Path := IncludeTrailingPathDelimiter(Root.FullPath) + missing[i];
      Result[High(Result)].Missing := True;
    end;
    if AddRest and (n > 0) and (restSize > 0) then
    begin
      SetLength(Result, Length(Result) + 1);
      FillChar(Result[High(Result)], SizeOf(TUnitRow), 0);
      with Result[High(Result)] do
      begin
        IsRest := True;
        Path := Root.FullPath;
        Size := restSize;
        Alloc := restAlloc;
        Files := restFiles;
        Dirs := Max(0, restDirs);
        if Root.TotalSize > 0 then
          Pct := restSize * 100.0 / Root.TotalSize;
      end;
    end;
  finally
    pats.Free;
    missing.Free;
  end;
end;

procedure WriteUnitsCsv(const U: TUnitRowArray; const FileName: string; Sep: Char);
var
  f: TFileStream;
  i: Integer;
  nm, line, note: string;

  procedure W(const T: string);
  begin
    if T <> '' then
      f.WriteBuffer(T[1], Length(T));
  end;

begin
  f := TFileStream.Create(FileName, fmCreate);
  try
    W(#$EF#$BB#$BF);
    W(_('Nhóm dữ liệu') + Sep + _('Tên hiển thị') + Sep + _('Khối') + Sep + _('Đường dẫn') + Sep + _('Dung lượng (byte)') + Sep + _('Trên đĩa (byte)') + Sep + _('Dung lượng') + Sep +
      _('% tổng') + Sep + _('Số file') + Sep + _('Số thư mục') + Sep + _('Sửa gần nhất') + Sep + _('File cũ (byte)') + Sep +
      _('Thư mục không đọc được') + Sep + _('Ghi chú') + Sep + _('So với lần trước (byte)') + #13#10);
    for i := 0 to High(U) do
    begin
      nm := U[i].Name;
      note := '';
      if U[i].IsRest then
      begin
        nm := _('Phần còn lại');
        note := _('Dữ liệu không thuộc nhóm dữ liệu nào');
      end;
      if U[i].Missing then
        note := _('Không tìm thấy thư mục');
      if U[i].Net and (U[i].NetExcl <> '') then
        note := _('Không gồm nhóm con: ') + U[i].NetExcl
      else if U[i].Nested and U[i].Net then
        note := _('Đã trừ khỏi ') + U[i].ParentLabel
      else if U[i].Nested then
        note := _('Nằm trong ') + U[i].ParentLabel;
      line := CsvField(nm, Sep) + Sep + CsvField(IfThen(U[i].IsRest, '', U[i].Title), Sep) + Sep +
        CsvField(U[i].Group, Sep) + Sep + CsvField(U[i].Path, Sep) + Sep + IntToStr(U[i].Size) + Sep +
        IntToStr(U[i].Alloc) + Sep + CsvField(FmtSize(U[i].Size), Sep) + Sep + CsvField(FmtPct(U[i].Pct, 2), Sep) + Sep +
        IntToStr(U[i].Files) + Sep + IntToStr(U[i].Dirs) + Sep + FmtDate(U[i].MTime) + Sep + IntToStr(U[i].OldSize) + Sep +
        IntToStr(U[i].Denied) + Sep + CsvField(note, Sep) + Sep + IfThen(U[i].HasDelta, IntToStr(U[i].Delta), '');
      W(line + #13#10);
    end;
  finally
    f.Free;
  end;
end;

type
  TCrossCtx = record
    Ref: TDateTime;
    Cat, Age: array[0..High(CatDefs) + 1] of Int64;
  end;
  PCrossCtx = ^TCrossCtx;

function CatIndex(const Ext: string): Integer;
var
  e: string;
  i: Integer;
begin
  e := ' ' + LowerCase(Ext) + ' ';
  if e <> '  ' then
    for i := 0 to High(CatDefs) do
      if Pos(e, CatDefs[i].Exts) > 0 then
        Exit(i);
  Result := High(CatDefs) + 1;   // Khác
end;

function CatCount: Integer;
begin
  Result := Length(CatDefs) + 1;
end;

function CatName(I: Integer): string;
begin
  if (I >= 0) and (I <= High(CatDefs)) then
    Result := _(CatDefs[I].Name)
  else
    Result := _('Khác');
end;

procedure VisitCross(Node: TDirNode; Data: Pointer);
var
  i: Integer;
begin
  with PCrossCtx(Data)^ do
    for i := 0 to Node.FileCount - 1 do
      if not Node.Files[i].Deleted then
      begin
        Inc(Cat[CatIndex(ExtOf(Node.Files[i].Name))], Node.Files[i].Size);
        if Node.Files[i].MTime > 1 then
          Inc(Age[AgeBucket(Ref - Node.Files[i].MTime)], Node.Files[i].Size);
      end;
end;

procedure ComputeCross(Root: TDirNode; const Units: TUnitRowArray; RefDate: TDateTime; MaxCols: Integer;
  out Cats, Ages: TCrossTab);
var
  dirs: TDirNodeArray;
  names: array of string;
  i, j, k, n, nc: Integer;
  ctx: TCrossCtx;
  catVals: array of array[0..High(CatDefs) + 1] of Int64;
  ageVals: array of array[0..5] of Int64;
  tot: array[0..High(CatDefs) + 1] of Int64;
  order: array[0..High(CatDefs) + 1] of Integer;
  useUnits: Boolean;
  t, p: Integer;
  parents: array of TDirNode;
  gCat: array of array[0..High(CatDefs) + 1] of Int64;
  gAge: array of array[0..5] of Int64;
begin
  Cats := Default(TCrossTab);
  parents := nil;
  Ages := Default(TCrossTab);
  dirs := nil;
  names := nil;
  useUnits := False;
  for i := 0 to High(Units) do
    if (Units[i].Dir <> nil) and not Units[i].Missing and not (Units[i].Nested and not Units[i].Net) and
      not Units[i].IsRest then
    begin
      SetLength(dirs, Length(dirs) + 1);
      dirs[High(dirs)] := Units[i].Dir;
      SetLength(parents, Length(dirs));
      parents[High(parents)] := nil;
      if Units[i].Net then
        parents[High(parents)] := Units[i].ParentDir;
      SetLength(names, Length(dirs));
      names[High(names)] := UnitLabel(Units[i]);
      useUnits := True;
    end;
  if not useUnits then
  begin
    for i := 0 to Root.DirCount - 1 do
    begin
      SetLength(dirs, Length(dirs) + 1);
      dirs[High(dirs)] := Root.Dirs[i];
    end;
    SortDirsBySize(dirs);
    if Length(dirs) > 20 then
      SetLength(dirs, 20);
    SetLength(names, Length(dirs));
    for i := 0 to High(dirs) do
      names[i] := dirs[i].Name;
  end;
  n := Length(dirs);
  if n = 0 then
    Exit;
  SetLength(catVals, n);
  SetLength(ageVals, n);
  FillChar(tot, SizeOf(tot), 0);
  for i := 0 to n - 1 do
  begin
    FillChar(ctx, SizeOf(ctx), 0);
    ctx.Ref := RefDate;
    WalkDirs(dirs[i], @VisitCross, @ctx);
    for k := 0 to High(CatDefs) + 1 do
    begin
      catVals[i][k] := ctx.Cat[k];
      Inc(tot[k], ctx.Cat[k]);
    end;
    for k := 0 to 5 do
      ageVals[i][k] := ctx.Age[k];
  end;
  // chế độ trừ nhóm con: hàng của nhóm cha trừ phần của nhóm con
  if useUnits then
  begin
    gCat := Copy(catVals);
    gAge := Copy(ageVals);
    for i := 0 to n - 1 do
      if parents[i] <> nil then
        for p := 0 to n - 1 do
          if dirs[p] = parents[i] then
          begin
            for k := 0 to High(CatDefs) + 1 do
            begin
              Dec(catVals[p][k], gCat[i][k]);
              Dec(tot[k], gCat[i][k]);
            end;
            for k := 0 to 5 do
              Dec(ageVals[p][k], gAge[i][k]);
          end;
  end;
  // cột loại file: các nhóm lớn nhất, phần còn lại gộp vào "Khác"
  for k := 0 to High(order) do
    order[k] := k;
  for k := 1 to High(order) do
  begin
    t := order[k];
    j := k - 1;
    while (j >= 0) and (tot[order[j]] < tot[t]) do
    begin
      order[j + 1] := order[j];
      Dec(j);
    end;
    order[j + 1] := t;
  end;
  nc := 0;
  for k := 0 to High(order) do
    if (tot[order[k]] > 0) and (order[k] <= High(CatDefs)) and (nc < Max(2, MaxCols) - 1) then
      Inc(nc);
  Cats.Title := _('Dung lượng theo ') + IfThen(useUnits, _('nhóm dữ liệu'), _('thư mục')) + _(' × loại file');
  Cats.RowHead := IfThen(useUnits, _('Nhóm dữ liệu'), _('Thư mục'));
  SetLength(Cats.Cols, nc + 1);
  j := 0;
  for k := 0 to High(order) do
    if (tot[order[k]] > 0) and (order[k] <= High(CatDefs)) and (j < nc) then
    begin
      Cats.Cols[j] := _(CatDefs[order[k]].Name);
      Inc(j);
    end;
  Cats.Cols[nc] := _('Khác');
  SetLength(Cats.Rows, n);
  SetLength(Cats.Vals, n, nc + 1);
  SetLength(Cats.RowTotals, n);
  SetLength(Cats.ColTotals, nc + 1);
  for i := 0 to n - 1 do
  begin
    Cats.Rows[i] := names[i];
    for k := 0 to High(CatDefs) + 1 do
    begin
      t := nc;   // mặc định gộp vào "Khác"
      if k <= High(CatDefs) then
        for j := 0 to nc - 1 do
          if Cats.Cols[j] = _(CatDefs[k].Name) then
            t := j;
      Inc(Cats.Vals[i][t], catVals[i][k]);
      Inc(Cats.RowTotals[i], catVals[i][k]);
      Inc(Cats.ColTotals[t], catVals[i][k]);
      Inc(Cats.Total, catVals[i][k]);
    end;
  end;
  // tuổi file
  Ages.Title := _('Dung lượng theo ') + IfThen(useUnits, _('nhóm dữ liệu'), _('thư mục')) + _(' × tuổi file (lần sửa cuối)');
  Ages.RowHead := Cats.RowHead;
  SetLength(Ages.Cols, 6);
  for k := 0 to 5 do
    Ages.Cols[k] := _(AgeCaptions[k]);
  SetLength(Ages.Rows, n);
  SetLength(Ages.Vals, n, 6);
  SetLength(Ages.RowTotals, n);
  SetLength(Ages.ColTotals, 6);
  for i := 0 to n - 1 do
  begin
    Ages.Rows[i] := names[i];
    for k := 0 to 5 do
    begin
      Ages.Vals[i][k] := ageVals[i][k];
      Inc(Ages.RowTotals[i], ageVals[i][k]);
      Inc(Ages.ColTotals[k], ageVals[i][k]);
      Inc(Ages.Total, ageVals[i][k]);
    end;
  end;
end;

{ kết hợp dung lượng × phân quyền: đọc quyền (chỉ đọc) theo hồ sơ phân quyền, ghép với cây dung lượng & nhóm dữ liệu }
{ phạm vi = nhóm dữ liệu: chỉ giữ thư mục thuộc các nhóm dữ liệu, level tính lại từ thư mục nhóm dữ liệu, tên theo tên hiển thị,
  số liệu phơi nhiễm / rủi ro tính lại trên phần còn giữ }
procedure ScopeCombo(R: TReport);
var
  c: TComboData;
  i, n, k, base: Integer;
  t, best: string;
begin
  c := R.Combo;
  n := 0;
  c.ExpBroadW := 0;
  c.ExpBroadR := 0;
  c.ExpDirect := 0;
  c.ExpProtected := 0;
  c.RisksHigh := 0;
  c.RisksTotal := 0;
  for i := 0 to High(c.Rows) do
  begin
    if (c.Rows[i].Rel = '') or not R.InScope(c.Rows[i].Path) then
      Continue;
    // thư mục nhóm dữ liệu ngoài cùng chứa dòng này → level tương đối
    best := '';
    for k := 0 to R.ScopePaths.Count - 1 do
      if UnderPath(c.Rows[i].Path, R.ScopePaths[k]) and ((best = '') or (Length(R.ScopePaths[k]) < Length(best))) then
        best := R.ScopePaths[k];
    base := 0;
    for k := 1 to Length(best) do
      if best[k] = PathDelim then
        Inc(base);
    for k := 1 to Length(ExcludeTrailingPathDelimiter(R.RootPath)) do
      if R.RootPath[k] = PathDelim then
        Dec(base);
    c.Rows[n] := c.Rows[i];
    with c.Rows[n] do
    begin
      Level := Max(1, Level - base);
      t := R.ScopeTitle(Path);
      if t <> '' then
        Name := t;
      if BroadW then
        Inc(c.ExpBroadW, Own);
      if BroadR then
        Inc(c.ExpBroadR, Own);
      if Direct > 0 then
        Inc(c.ExpDirect, Own);
      if Protected then
        Inc(c.ExpProtected, Size);
      if Found and (Size > 0) and (R.TotalSize > 0) then
        Pct := Size * 100.0 / R.TotalSize;
      Inc(c.RisksHigh, RiskHigh);
      Inc(c.RisksTotal, RiskAll);
    end;
    Inc(n);
  end;
  SetLength(c.Rows, n);
  c.Total := R.TotalSize;
  R.Combo := c;
end;

var
  GCacheOn, GCacheHas: Boolean;
  GCache: TComboData;

procedure ComboCacheBegin;
begin
  GCacheOn := True;
  GCacheHas := False;
  GCache := Default(TComboData);
end;

procedure ComboCacheEnd;
begin
  GCacheOn := False;
  GCacheHas := False;
  GCache := Default(TComboData);
end;

{ bản sao từ bộ nhớ đệm: chỉ giữ nhóm dữ liệu của báo cáo này (theo thứ tự bảng nhóm dữ liệu) }
function ComboFromCache(R: TReport): TComboData;
var
  i, k, n: Integer;
begin
  Result := GCache;
  Result.Rows := Copy(GCache.Rows, 0, Length(GCache.Rows));
  Result.Units := nil;
  SetLength(Result.Units, Length(GCache.Units));
  n := 0;
  for i := 0 to High(R.Units) do
    if (not R.Units[i].IsRest) and (not R.Units[i].Missing) and (R.Units[i].Dir <> nil) then
      for k := 0 to High(GCache.Units) do
        if SameText(GCache.Units[k].Rel, NormRel(R.Units[i].Name)) then
        begin
          Result.Units[n] := GCache.Units[k];
          Inc(n);
          Break;
        end;
  SetLength(Result.Units, n);
end;

procedure ComputeComboFor(R: TReport; Root: TDirNode; Prof: TReportProfile);
var
  opt: TPermOptions;
  rels, titles: TStringList;
  i, k: Integer;
  nm: string;
begin
  opt := DefaultPermOptions;
  nm := Prof.PermProfile;
  if nm = '' then
    nm := PermProfileActive;
  if (nm <> '') and PermProfileLoad(nm, opt) then
    R.Combo.ProfileName := nm
  else
    nm := '';
  rels := TStringList.Create;
  titles := TStringList.Create;
  try
    for i := 0 to High(R.Units) do
      if (not R.Units[i].IsRest) and (not R.Units[i].Missing) and (R.Units[i].Dir <> nil) then
      begin
        rels.Add(R.Units[i].Name);
        titles.Add(UnitLabel(R.Units[i]));
      end;
    if GCacheOn and GCacheHas then
      R.Combo := ComboFromCache(R)
    else
    begin
      R.Combo := BuildCombo(Root, Root.Name, Prof.PermDepth, rels, titles, opt);
      if GCacheOn and R.Combo.Has then
      begin
        GCache := R.Combo;   // bản gốc (chưa lọc phạm vi) – mảng được sao khi dùng lại
        GCache.Rows := Copy(R.Combo.Rows, 0, Length(R.Combo.Rows));
        GCache.Units := Copy(R.Combo.Units, 0, Length(R.Combo.Units));
        GCacheHas := True;
      end;
    end;
    R.Combo.ProfileName := nm;
    // dung lượng nhóm dữ liệu lấy đúng như bảng nhóm dữ liệu (đã trừ nhóm con nếu bật)
    k := 0;
    for i := 0 to High(R.Units) do
      if (not R.Units[i].IsRest) and (not R.Units[i].Missing) and (R.Units[i].Dir <> nil) then
      begin
        if k <= High(R.Combo.Units) then
        begin
          R.Combo.Units[k].Size := R.Units[i].Size;
          R.Combo.Units[k].Pct := R.Units[i].Pct;
        end;
        Inc(k);
      end;
    if R.ScopeOn and R.Combo.Has then
      ScopeCombo(R);
  finally
    rels.Free;
    titles.Free;
  end;
end;

{ nút gốc ảo của phạm vi báo cáo: con = thư mục các nhóm dữ liệu ngoài cùng (dùng chung, không sở hữu) }
function MakeScopeRoot(Root: TDirNode; R: TReport): TDirNode;
var
  i, j, n: Integer;
  d: TDirNode;
  t: string;
  dup: Boolean;
begin
  Result := TDirNode.Create(Root.FullPath, nil);
  Result.MTime := Root.MTime;
  n := 0;
  for i := 0 to High(R.Units) do
    with R.Units[i] do
    begin
      if IsRest or Missing or (Dir = nil) then
        Continue;
      // tên hiển thị cho mọi nhóm dữ liệu (kể cả lồng nhau) – dùng ở đường dẫn
      R.ScopePaths.Add(ExcludeTrailingPathDelimiter(Dir.FullPath));
      R.ScopeTitles.Add(UnitLabel(R.Units[i]));
      if Nested or (Dir = Root) then
        Continue;
      dup := False;
      for j := 0 to n - 1 do
        if Result.Dirs[j] = Dir then
          dup := True;
      if dup then
        Continue;
      if n = Length(Result.Dirs) then
        SetLength(Result.Dirs, n * 2 + 4);
      Result.Dirs[n] := Dir;
      Inc(n);
    end;
  Result.DirCount := n;
  SetLength(Result.Dirs, n);
  for i := 0 to n - 1 do
  begin
    d := Result.Dirs[i];
    Inc(Result.TotalSize, d.TotalSize);
    Inc(Result.TotalAlloc, d.TotalAlloc);
    Inc(Result.TotalFiles, d.TotalFiles);
    Inc(Result.TotalDirs, d.TotalDirs + 1);
    Inc(Result.DeniedCount, d.DeniedCount);
    if d.NewestMTime > Result.NewestMTime then
      Result.NewestMTime := d.NewestMTime;
  end;
  // đường dẫn dài trước: nhóm dữ liệu lồng bên trong được nhận trước nhóm cha
  for i := 1 to R.ScopePaths.Count - 1 do
  begin
    j := i;
    while (j > 0) and (Length(R.ScopePaths[j - 1]) < Length(R.ScopePaths[j])) do
    begin
      t := R.ScopePaths[j - 1];
      R.ScopePaths[j - 1] := R.ScopePaths[j];
      R.ScopePaths[j] := t;
      t := R.ScopeTitles[j - 1];
      R.ScopeTitles[j - 1] := R.ScopeTitles[j];
      R.ScopeTitles[j] := t;
      Dec(j);
    end;
  end;
end;

procedure FreeScopeRoot(var X: TDirNode);
begin
  if X = nil then
    Exit;
  X.DirCount := 0;    // con thuộc cây thật – không giải phóng
  X.Dirs := nil;
  FreeAndNil(X);
end;

procedure BuildReportTreemap(R: TReport; Src: TDirNode);
var
  o: TTmOptions;
  i: Integer;
  t: string;
begin
  o := TmDefaultOptions;
  o.MaxDepth := 3;
  o.HeadH := 17;
  o.Pad := 3;
  o.MinSide := 12;
  o.MinArea := 120;
  o.MaxBoxes := 3000;
  R.Tm := LayoutTreemap(Src, TM_W, TM_H, o);
  SetLength(R.TmNames, Length(R.Tm));
  SetLength(R.TmPaths, Length(R.Tm));
  for i := 0 to High(R.Tm) do
    with R.Tm[i] do
    begin
      R.TmPaths[i] := Dir.FullPath;
      case Kind of
        tkDir:
          begin
            if Depth = 0 then
            begin
              if R.ScopeOn then
                t := Format(_('Phạm vi báo cáo (%d nhóm dữ liệu)'), [R.ScopeCount])
              else
                t := Dir.FullPath;
            end
            else
            begin
              t := '';
              if R.ScopeOn then
                t := R.ScopeTitle(Dir.FullPath);
              if t = '' then
                t := Dir.Name;
            end;
          end;
        tkFiles: t := Format(_('[%s file]'), [FmtInt(Count)]);
      else
        t := Format(_('[%s mục nhỏ]'), [FmtInt(Count)]);
      end;
      R.TmNames[i] := t;
      Dir := nil;   // thư mục gốc phạm vi có thể bị giải phóng sau khi lập báo cáo
    end;
end;

function BuildReport(Root: TDirNode; Prof: TReportProfile; const AInfo: TScanInfo): TReport;
var
  refs: TFileRefArray;
  tops: TDirNodeArray;
  i, j: Integer;
  r: TReport;
  biggest, src, sr: TDirNode;
  catTmp: TStatRowArray;
  oc: TOldCtx;
  s, t: string;
begin
  r := TReport.Create;
  Result := r;
  r.P.Assign(Prof);
  r.RootPath := Root.FullPath;
  r.Generated := Now;
  r.Info := AInfo;
  r.Machine := MachineName;
  r.UserName := CurrentUserName;
  r.OSName := OSDescription;
  r.ScanSize := Root.TotalSize;
  r.ScanFiles := Root.TotalFiles;
  r.ScanDirs := Root.TotalDirs;
  r.DriveRoot := PathRoot(r.RootPath);
  r.HasDrive := GetDiskSpace(r.RootPath, r.DriveTotal, r.DriveFree);
  oc.Cutoff := r.Generated - Max(1, Prof.OldYears) * 365.25;

  // nhóm dữ liệu – tính trước vì phạm vi báo cáo có thể là "chỉ các nhóm dữ liệu"
  if (Prof.SecUnits or Prof.UnitScope) and (Trim(Prof.Units) <> '') then
    r.Units := ComputeUnits(Root, Prof.Units, Prof.UnitsRest and not Prof.UnitScope, oc.Cutoff, Prof.UnitsNet);
  sr := nil;
  src := Root;
  if Prof.UnitScope and (Length(r.Units) > 0) then
  begin
    sr := MakeScopeRoot(Root, r);
    if sr.DirCount > 0 then
    begin
      src := sr;
      r.ScopeOn := True;
      r.ScopeCount := sr.DirCount;
      r.OutSize := Max(0, Root.TotalSize - sr.TotalSize);
      r.OutFiles := Max(0, Root.TotalFiles - sr.TotalFiles);
      // % của từng nhóm dữ liệu tính trên phạm vi báo cáo
      for i := 0 to High(r.Units) do
        if sr.TotalSize > 0 then
          r.Units[i].Pct := r.Units[i].Size * 100.0 / sr.TotalSize
        else
          r.Units[i].Pct := 0;
    end
    else
    begin
      FreeScopeRoot(sr);
      r.ScopePaths.Clear;
      r.ScopeTitles.Clear;
    end;
  end;
  try
    r.TotalSize := src.TotalSize;
    r.TotalAlloc := src.TotalAlloc;
    r.TotalFiles := src.TotalFiles;
    r.TotalDirs := src.TotalDirs;
    r.DeniedCount := src.DeniedCount;
    if Length(r.Units) > 0 then
      r.UnitGroups := ComputeUnitGroups(r.Units, src.TotalSize);

    AddTreeRows(r, src, 0, Max(0, Prof.TreeDepth), src.TotalSize);
    if r.ScopeOn then
      for i := 0 to High(r.Tree) do
        with r.Tree[i] do
          if Depth = 0 then
            Name := Format(_('Phạm vi báo cáo (%d nhóm dữ liệu)'), [r.ScopeCount])
          else
          begin
            t := r.ScopeTitle(Path);
            if t <> '' then
              Name := t;
            if Depth = 1 then
              PctParent := PctRoot;
          end;

    if Prof.SecTreemap then
      BuildReportTreemap(r, src);

    tops := CollectTopDirs(src, Max(Prof.TopDirs, 1));
    SetLength(r.TopDirs, Length(tops));
    for i := 0 to High(tops) do
    begin
      r.TopDirs[i].Depth := tops[i].Depth;
      r.TopDirs[i].Name := tops[i].Name;
      r.TopDirs[i].Path := tops[i].FullPath;
      r.TopDirs[i].Size := tops[i].OwnSize;
      r.TopDirs[i].Alloc := tops[i].OwnAlloc;
      r.TopDirs[i].Files := tops[i].OwnFiles;
      r.TopDirs[i].Dirs := tops[i].DirCount;
      r.TopDirs[i].MTime := tops[i].NewestMTime;
      r.TopDirs[i].PctParent := 0;
      if src.TotalSize > 0 then
        r.TopDirs[i].PctRoot := tops[i].OwnSize * 100.0 / src.TotalSize
      else
        r.TopDirs[i].PctRoot := 0;
      r.TopDirs[i].Denied := False;
    end;

    refs := CollectTopFiles(src, Max(Prof.TopFiles, 1));
    SetLength(r.TopFiles, Length(refs));
    for i := 0 to High(refs) do
    begin
      r.TopFiles[i].Name := refs[i].Dir.Files[refs[i].Idx].Name;
      r.TopFiles[i].Dir := refs[i].Dir.FullPath;
      r.TopFiles[i].Size := refs[i].Dir.Files[refs[i].Idx].Size;
      r.TopFiles[i].Alloc := refs[i].Dir.Files[refs[i].Idx].Alloc;
      r.TopFiles[i].MTime := refs[i].Dir.Files[refs[i].Idx].MTime;
    end;

    r.Types := ComputeTypes(src, catTmp);
    r.Cats := catTmp;
    r.Ages := ComputeAges(src, r.Generated);
    CollectDenied(src, r.Denied, 500);
    if r.ScopeOn then
      for i := 0 to r.Denied.Count - 1 do
      begin
        s := r.Denied[i];
        j := Pos(#9, s);
        if j > 0 then
          r.Denied[i] := r.RelPath(Copy(s, 1, j - 1)) + Copy(s, j, MaxInt);
      end;

    // file cũ hơn N năm
    oc.Count := 0;
    oc.Size := 0;
    WalkDirs(src, @VisitOld, @oc);
    r.OldCount := oc.Count;
    r.OldSize := oc.Size;

    if Prof.SecCross then
      ComputeCross(src, r.Units, r.Generated, 8, r.CrossCats, r.CrossAges);
    if Prof.SecPerm then
      ComputeComboFor(r, Root, Prof);

    if Prof.SecTrend and not AInfo.Partial then   // luôn tính trên toàn bộ thư mục đã quét (ảnh chụp lưu tổng thư mục gốc)
      r.Trend := LoadTrend(Root.FullPath, AInfo.ScanEnd, Root.TotalSize);
    if Prof.SecOwners then
    begin
      if ReportPreviewMode then
        r.OwnersPending := True
      else
        r.Owners := ComputeOwners(Root);
    end;

    // ---- nhận xét & khuyến nghị ----
    if r.Trend.Has and (r.Trend.DaysToFull >= 0) and (r.Trend.DaysToFull < TREND_WARN_DAYS) then
      r.Advice.AddObject(TrendForecastText(r.Trend), ADVICE_WARN);
    if AInfo.Partial then
      r.Advice.AddObject(_('Quét bị dừng giữa chừng – số liệu trong báo cáo chưa đầy đủ.'), ADVICE_WARN);
    if r.HasDrive and (r.DriveTotal > 0) then
    begin
      if r.DriveUsedPct >= Prof.WarnUsedPct then
        r.Advice.AddObject(Format(_('Ổ %s đã dùng %s dung lượng (ngưỡng cảnh báo %d%%), chỉ còn trống %s – cần dọn dẹp hoặc mở rộng.'),
          [r.DriveRoot, FmtPct(r.DriveUsedPct, 0), Prof.WarnUsedPct, FmtSize(r.DriveFree)]), ADVICE_WARN)
      else
        r.Advice.Add(Format(_('Ổ %s đã dùng %s, còn trống %s – trong ngưỡng an toàn (dưới %d%%).'),
          [r.DriveRoot, FmtPct(r.DriveUsedPct, 0), FmtSize(r.DriveFree), Prof.WarnUsedPct]));
    end;
    biggest := nil;
    for i := 0 to src.DirCount - 1 do
      if (biggest = nil) or (src.Dirs[i].TotalSize > biggest.TotalSize) then
        biggest := src.Dirs[i];
    if (biggest <> nil) and (src.TotalSize > 0) and (biggest.TotalSize * 100.0 / src.TotalSize >= 25) then
    begin
      t := biggest.Name;
      if r.ScopeOn then
        t := r.RelPath(biggest.FullPath);
      r.Advice.Add(Format(_('Thư mục "%s" chiếm %s tổng dung lượng (%s) – nên xem kỹ nhánh này trước.'),
        [t, FmtPct(biggest.TotalSize * 100.0 / src.TotalSize, 0), FmtSize(biggest.TotalSize)]));
    end;
    if (Length(r.Cats) > 0) and (r.Cats[0].Pct >= 40) then
      r.Advice.Add(Format(_('Nhóm "%s" chiếm %s dung lượng (%s, %s file).'),
        [r.Cats[0].Caption, FmtPct(r.Cats[0].Pct, 0), FmtSize(r.Cats[0].Size), FmtInt(r.Cats[0].Count)]));
    if (r.OldSize > 0) and (src.TotalSize > 0) then
      r.Advice.Add(Format(_('%s file (%s, %s) không thay đổi hơn %d năm – cân nhắc chuyển sang kho lưu trữ.'),
        [FmtInt(r.OldCount), FmtSize(r.OldSize), FmtPct(r.OldSize * 100.0 / src.TotalSize, 0), Max(1, Prof.OldYears)]));
    for i := 0 to High(r.Cats) do
      if (r.Cats[i].Key = _('Tạm & nhật ký')) and (r.Cats[i].Size >= 1024 * 1024 * 1024) then
        r.Advice.Add(Format(_('File tạm & nhật ký chiếm %s (%s file) – thường dọn được.'),
          [FmtSize(r.Cats[i].Size), FmtInt(r.Cats[i].Count)]));
    if (r.TotalSize - r.TotalAlloc) > Max(Int64(1024) * 1024 * 1024, r.TotalSize div 10) then
      r.Advice.Add(Format(_('Dung lượng trên đĩa ít hơn dung lượng thật %s (file nén NTFS, file chỉ lưu trên mạng như OneDrive, hoặc sparse).'),
        [FmtSize(r.TotalSize - r.TotalAlloc)]));
    if r.DeniedCount > 0 then
    begin
      if AInfo.Elevated then
        r.Advice.AddObject(Format(_('%s thư mục không đọc được dù đã chạy quyền quản trị – kiểm tra phân quyền hoặc kết nối mạng.'),
          [FmtInt(r.DeniedCount)]), ADVICE_WARN)
      else
        r.Advice.AddObject(Format(_('%s thư mục không đọc được – chạy lại với quyền quản trị (Admin) để có số liệu đầy đủ.'),
          [FmtInt(r.DeniedCount)]), ADVICE_WARN);
    end;
  finally
    FreeScopeRoot(sr);
  end;
end;

procedure WriteCsv(Root: TDirNode; const FileName: string; Sep: Char);
var
  f: TFileStream;
  line: string;

  procedure W(const S: string);
  begin
    if S <> '' then
      f.WriteBuffer(S[1], Length(S));
  end;

  procedure Dump(N: TDirNode; Depth: Integer);
  var
    i: Integer;
    pct: Double;
  begin
    if (N.Parent <> nil) and (N.Parent.TotalSize > 0) then
      pct := N.TotalSize * 100.0 / N.Parent.TotalSize
    else
      pct := 100;
    line := CsvField(N.FullPath, Sep) + Sep + IntToStr(Depth) + Sep + IntToStr(N.TotalSize) + Sep +
      IntToStr(N.TotalAlloc) + Sep + CsvField(FmtSize(N.TotalSize), Sep) + Sep +
      CsvField(FmtPct(pct, 2), Sep) + Sep + IntToStr(N.TotalFiles) + Sep + IntToStr(N.TotalDirs) + Sep +
      FmtDate(N.NewestMTime) + Sep;
    if dfDenied in N.Flags then
      line := line + _('Không có quyền truy cập')
    else if dfError in N.Flags then
      line := line + CsvField(ErrorText(N.ErrorCode), Sep);
    W(line + #13#10);
    for i := 0 to N.DirCount - 1 do
      Dump(N.Dirs[i], Depth + 1);
  end;

begin
  f := TFileStream.Create(FileName, fmCreate);
  try
    W(#$EF#$BB#$BF); // BOM để Excel đọc đúng tiếng Việt
    W(_('Đường dẫn') + Sep + _('Cấp') + Sep + _('Dung lượng (byte)') + Sep + _('Trên đĩa (byte)') + Sep + _('Dung lượng') + Sep +
      _('% thư mục cha') + Sep + _('Số file') + Sep + _('Số thư mục con') + Sep + _('Sửa lần cuối') + Sep + _('Ghi chú') + #13#10);
    Dump(Root, 0);
  finally
    f.Free;
  end;
end;

end.
