{ tFolderAudit – tính số liệu báo cáo từ cây thư mục: top file, top thư mục, theo loại file,
  theo tuổi file, nhận xét & khuyến nghị. Dùng chung cho giao diện, HTML, PDF, CSV và dòng lệnh. }
unit tfa_report;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, tfa_model, tfa_profiles;

type
  TFileRef = record
    Dir: TDirNode;
    Idx: Integer;
  end;
  TFileRefArray = array of TFileRef;
  TDirNodeArray = array of TDirNode;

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

  { một đơn vị báo cáo (phòng ban…): thư mục chọn làm "khoá" của báo cáo }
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
  end;
  TUnitRowArray = array of TUnitRow;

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
    TopDirs: TTreeRowArray;
    TopFiles: TFileRowArray;
    Types: TStatRowArray;
    Cats: TStatRowArray;
    Ages: TStatRowArray;
    Denied: TStringList;
    Advice: TStringList;
    Units: TUnitRowArray;
    OldCount, OldSize: Int64;
    constructor Create;
    destructor Destroy; override;
    function DriveUsedPct: Double;
    { đường dẫn tương đối so với thư mục gốc: .\a\b }
    function RelPath(const Path: string): string;
  end;

const
  AgeCaptions: array[0..5] of string = ('Dưới 30 ngày', '1 – 6 tháng', '6 – 12 tháng',
    '1 – 2 năm', '2 – 5 năm', 'Trên 5 năm');

function FileCategory(const Ext: string): string;
function CollectTopFiles(Root: TDirNode; N: Integer): TFileRefArray;
function CollectTopDirs(Root: TDirNode; N: Integer): TDirNodeArray;
function ComputeTypes(Root: TDirNode; out Cats: TStatRowArray): TStatRowArray;
function ComputeAges(Root: TDirNode; RefDate: TDateTime): TStatRowArray;
procedure CollectDenied(Root: TDirNode; L: TStrings; Max: Integer);
function ErrorText(Code: LongWord): string;
{ Đơn vị báo cáo: Spec = danh sách thư mục tương đối so với gốc, ngăn cách ";" hoặc xuống dòng,
  được dùng * ? – VD "Kế toán;Kinh doanh\*;Dự án\2026\*". "*" = mọi thư mục cấp 1.
  Thư mục nằm trong đơn vị khác vẫn được liệt kê nhưng không tính trùng vào "Phần còn lại". }
function SplitUnitSpec(const Spec: string): TStringList;
function ComputeUnits(Root: TDirNode; const Spec: string; AddRest: Boolean; OldCutoff: TDateTime): TUnitRowArray;
procedure WriteUnitsCsv(const U: TUnitRowArray; const FileName: string; Sep: Char);
function BuildReport(Root: TDirNode; Prof: TReportProfile; const AInfo: TScanInfo): TReport;
procedure WriteCsv(Root: TDirNode; const FileName: string; Sep: Char);

implementation

uses
  tfa_fmt, tfa_sys, tfa_scan;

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
    Exit('Khác');
  for i := 0 to High(CatDefs) do
    if Pos(e, CatDefs[i].Exts) > 0 then
      Exit(CatDefs[i].Name);
  Result := 'Khác';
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
          Caption := '(không có đuôi)'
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
    ctx.Rows[i].Caption := AgeCaptions[i];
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
    2, 3: Result := 'Không tìm thấy';
    5: Result := 'Không có quyền truy cập';
    32: Result := 'Đang bị chương trình khác dùng';
    53, 64, 67: Result := 'Không kết nối được máy chủ / ổ mạng';
    1920, 1921: Result := 'Liên kết không truy cập được';
  else
    Result := 'Lỗi ' + IntToStr(Code);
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
end;

destructor TReport.Destroy;
begin
  P.Free;
  Denied.Free;
  Advice.Free;
  inherited Destroy;
end;

function TReport.DriveUsedPct: Double;
begin
  if HasDrive and (DriveTotal > 0) then
    Result := (DriveTotal - DriveFree) * 100.0 / DriveTotal
  else
    Result := 0;
end;

function TReport.RelPath(const Path: string): string;
var
  base: string;
begin
  base := IncludeTrailingPathDelimiter(RootPath);
  if SameText(Path, RootPath) or SameText(IncludeTrailingPathDelimiter(Path), base) then
    Result := '.' + PathDelim
  else if SameText(Copy(Path, 1, Length(base)), base) then
    Result := '.' + PathDelim + Copy(Path, Length(base) + 1, MaxInt)
  else
    Result := Path;
end;

{ ---------- đơn vị báo cáo ---------- }

function SplitUnitSpec(const Spec: string): TStringList;
var
  s, t: string;
  i: Integer;
begin
  Result := TStringList.Create;
  s := StringReplace(Spec, #13, '', [rfReplaceAll]);
  s := StringReplace(s, #10, ';', [rfReplaceAll]);
  s := StringReplace(s, '/', '\', [rfReplaceAll]);
  for t in s.Split([';']) do
  begin
    s := Trim(t);
    while (s <> '') and (s[1] in ['\', '.']) and not ((Length(s) > 1) and (s[1] = '.') and (s[2] = '.')) do
      Delete(s, 1, 1);
    while (s <> '') and (s[Length(s)] = '\') do
      SetLength(s, Length(s) - 1);
    if s = '' then
      Continue;
    i := Result.IndexOf(s);
    if i < 0 then
      Result.Add(s);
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

function ComputeUnits(Root: TDirNode; const Spec: string; AddRest: Boolean; OldCutoff: TDateTime): TUnitRowArray;
var
  pats: TStringList;
  found: TDirNodeArray;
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
  try
    for i := 0 to pats.Count - 1 do
    begin
      segs := pats[i].Split(['\']);
      SetLength(cur, 1);
      cur[0] := Root;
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
        missing.Add(pats[i]);
      for j := 0 to High(cur) do
        if not InFound(cur[j]) then
        begin
          SetLength(found, Length(found) + 1);
          found[High(found)] := cur[j];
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
      // chỉ trừ vào "phần còn lại" nếu không nằm trong một đơn vị khác
      isTop := True;
      rel := '';
      d := d.Parent;
      while (d <> nil) and isTop do
      begin
        if InFound(d) then
          isTop := False;
        d := d.Parent;
      end;
      if isTop then
      begin
        Dec(restSize, Result[i].Size);
        Dec(restAlloc, Result[i].Alloc);
        Dec(restFiles, Result[i].Files);
        Dec(restDirs, Result[i].Dirs + 1);
      end;
    end;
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
    W('Đơn vị' + Sep + 'Đường dẫn' + Sep + 'Dung lượng (byte)' + Sep + 'Trên đĩa (byte)' + Sep + 'Dung lượng' + Sep +
      '% tổng' + Sep + 'Số file' + Sep + 'Số thư mục' + Sep + 'Sửa gần nhất' + Sep + 'File cũ (byte)' + Sep +
      'Thư mục không đọc được' + Sep + 'Ghi chú' + #13#10);
    for i := 0 to High(U) do
    begin
      nm := U[i].Name;
      note := '';
      if U[i].IsRest then
      begin
        nm := 'Phần còn lại';
        note := 'Dữ liệu không thuộc đơn vị nào';
      end;
      if U[i].Missing then
        note := 'Không tìm thấy thư mục';
      line := CsvField(nm, Sep) + Sep + CsvField(U[i].Path, Sep) + Sep + IntToStr(U[i].Size) + Sep +
        IntToStr(U[i].Alloc) + Sep + CsvField(FmtSize(U[i].Size), Sep) + Sep + CsvField(FmtPct(U[i].Pct, 2), Sep) + Sep +
        IntToStr(U[i].Files) + Sep + IntToStr(U[i].Dirs) + Sep + FmtDate(U[i].MTime) + Sep + IntToStr(U[i].OldSize) + Sep +
        IntToStr(U[i].Denied) + Sep + CsvField(note, Sep);
      W(line + #13#10);
    end;
  finally
    f.Free;
  end;
end;

function BuildReport(Root: TDirNode; Prof: TReportProfile; const AInfo: TScanInfo): TReport;
var
  refs: TFileRefArray;
  tops: TDirNodeArray;
  i: Integer;
  r: TReport;
  biggest: TDirNode;
  catTmp: TStatRowArray;
  oc: TOldCtx;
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
  r.TotalSize := Root.TotalSize;
  r.TotalAlloc := Root.TotalAlloc;
  r.TotalFiles := Root.TotalFiles;
  r.TotalDirs := Root.TotalDirs;
  r.DeniedCount := Root.DeniedCount;
  r.DriveRoot := PathRoot(r.RootPath);
  r.HasDrive := GetDiskSpace(r.RootPath, r.DriveTotal, r.DriveFree);

  AddTreeRows(r, Root, 0, Max(0, Prof.TreeDepth), Root.TotalSize);

  tops := CollectTopDirs(Root, Max(Prof.TopDirs, 1));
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
    if Root.TotalSize > 0 then
      r.TopDirs[i].PctRoot := tops[i].OwnSize * 100.0 / Root.TotalSize
    else
      r.TopDirs[i].PctRoot := 0;
    r.TopDirs[i].Denied := False;
  end;

  refs := CollectTopFiles(Root, Max(Prof.TopFiles, 1));
  SetLength(r.TopFiles, Length(refs));
  for i := 0 to High(refs) do
  begin
    r.TopFiles[i].Name := refs[i].Dir.Files[refs[i].Idx].Name;
    r.TopFiles[i].Dir := refs[i].Dir.FullPath;
    r.TopFiles[i].Size := refs[i].Dir.Files[refs[i].Idx].Size;
    r.TopFiles[i].Alloc := refs[i].Dir.Files[refs[i].Idx].Alloc;
    r.TopFiles[i].MTime := refs[i].Dir.Files[refs[i].Idx].MTime;
  end;

  r.Types := ComputeTypes(Root, catTmp);
  r.Cats := catTmp;
  r.Ages := ComputeAges(Root, r.Generated);
  CollectDenied(Root, r.Denied, 500);

  // file cũ hơn N năm
  oc.Cutoff := r.Generated - Max(1, Prof.OldYears) * 365.25;
  oc.Count := 0;
  oc.Size := 0;
  WalkDirs(Root, @VisitOld, @oc);
  r.OldCount := oc.Count;
  r.OldSize := oc.Size;

  if Prof.SecUnits and (Trim(Prof.Units) <> '') then
    r.Units := ComputeUnits(Root, Prof.Units, Prof.UnitsRest, oc.Cutoff);

  // ---- nhận xét & khuyến nghị ----
  if AInfo.Partial then
    r.Advice.Add('Quét bị dừng giữa chừng – số liệu trong báo cáo chưa đầy đủ.');
  if r.HasDrive and (r.DriveTotal > 0) then
  begin
    if r.DriveUsedPct >= Prof.WarnUsedPct then
      r.Advice.Add(Format('Ổ %s đã dùng %s dung lượng (ngưỡng cảnh báo %d%%), chỉ còn trống %s – cần dọn dẹp hoặc mở rộng.',
        [r.DriveRoot, FmtPct(r.DriveUsedPct, 0), Prof.WarnUsedPct, FmtSize(r.DriveFree)]))
    else
      r.Advice.Add(Format('Ổ %s đã dùng %s, còn trống %s – trong ngưỡng an toàn (dưới %d%%).',
        [r.DriveRoot, FmtPct(r.DriveUsedPct, 0), FmtSize(r.DriveFree), Prof.WarnUsedPct]));
  end;
  biggest := nil;
  for i := 0 to Root.DirCount - 1 do
    if (biggest = nil) or (Root.Dirs[i].TotalSize > biggest.TotalSize) then
      biggest := Root.Dirs[i];
  if (biggest <> nil) and (Root.TotalSize > 0) and (biggest.TotalSize * 100.0 / Root.TotalSize >= 25) then
    r.Advice.Add(Format('Thư mục "%s" chiếm %s tổng dung lượng (%s) – nên xem kỹ nhánh này trước.',
      [biggest.Name, FmtPct(biggest.TotalSize * 100.0 / Root.TotalSize, 0), FmtSize(biggest.TotalSize)]));
  if (Length(r.Cats) > 0) and (r.Cats[0].Pct >= 40) then
    r.Advice.Add(Format('Nhóm "%s" chiếm %s dung lượng (%s, %s file).',
      [r.Cats[0].Caption, FmtPct(r.Cats[0].Pct, 0), FmtSize(r.Cats[0].Size), FmtInt(r.Cats[0].Count)]));
  if (r.OldSize > 0) and (Root.TotalSize > 0) then
    r.Advice.Add(Format('%s file (%s, %s) không thay đổi hơn %d năm – cân nhắc chuyển sang kho lưu trữ.',
      [FmtInt(r.OldCount), FmtSize(r.OldSize), FmtPct(r.OldSize * 100.0 / Root.TotalSize, 0), Max(1, Prof.OldYears)]));
  for i := 0 to High(r.Cats) do
    if (r.Cats[i].Key = 'Tạm & nhật ký') and (r.Cats[i].Size >= 1024 * 1024 * 1024) then
      r.Advice.Add(Format('File tạm & nhật ký chiếm %s (%s file) – thường dọn được.',
        [FmtSize(r.Cats[i].Size), FmtInt(r.Cats[i].Count)]));
  if (r.TotalSize - r.TotalAlloc) > Max(Int64(1024) * 1024 * 1024, r.TotalSize div 10) then
    r.Advice.Add(Format('Dung lượng trên đĩa ít hơn dung lượng thật %s (file nén NTFS, file chỉ lưu trên mạng như OneDrive, hoặc sparse).',
      [FmtSize(r.TotalSize - r.TotalAlloc)]));
  if r.DeniedCount > 0 then
  begin
    if AInfo.Elevated then
      r.Advice.Add(Format('%s thư mục không đọc được dù đã chạy quyền Admin – kiểm tra phân quyền hoặc kết nối mạng.',
        [FmtInt(r.DeniedCount)]))
    else
      r.Advice.Add(Format('%s thư mục không đọc được – chạy lại tFolderAudit với quyền Admin để có số liệu đầy đủ.',
        [FmtInt(r.DeniedCount)]));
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
      line := line + 'Không có quyền truy cập'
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
    W('Đường dẫn' + Sep + 'Cấp' + Sep + 'Dung lượng (byte)' + Sep + 'Trên đĩa (byte)' + Sep + 'Dung lượng' + Sep +
      '% thư mục cha' + Sep + 'Số file' + Sep + 'Số thư mục con' + Sep + 'Sửa lần cuối' + Sep + 'Ghi chú' + #13#10);
    Dump(Root, 0);
  finally
    f.Free;
  end;
end;

end.
