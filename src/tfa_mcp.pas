{ tFolderAudit – máy chủ MCP (Model Context Protocol) cho trợ lý AI (Claude Desktop / Claude Code, VS Code, Cursor…). PRO.
  Một bộ xử lý JSON-RPC 2.0 dùng chung 2 đường truyền:
    • stdio: tFolderAudit-cli --mcp (mỗi dòng một thông điệp JSON; mọi chữ khác ghi ra stderr)
    • HTTP:  bản máy chủ (--serve) – POST /mcp, Authorization: Bearer <token> (tfa_server)
  Công cụ mặc định CHỈ ĐỌC (quét dung lượng, tìm file, trùng lặp, loại file, phân quyền, bảo mật, lịch sử, xuất báo cáo).
  Thao tác ghi (cách ly file trùng, sửa đuôi, hoàn tác) chỉ khi bật --mcp-allow-write và luôn 2 bước: gọi lần 1 nhận kế hoạch +
  mã xác nhận, gọi lần 2 kèm mã mới làm; mọi thao tác đều hoàn tác được và ghi nhật ký.
  Giới hạn: --mcp-roots (thư mục được phép), kết quả chia trang (tối đa MCP_MAX dòng), nhật ký mcp-log.csv.
  Mô tả công cụ viết tiếng Anh (cho mô hình AI); dữ liệu trả về là JSON. Không phụ thuộc LCL. }
unit tfa_mcp;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  MCP_MAX = 500;            // số dòng tối đa mỗi lần trả
  MCP_DEF = 50;             // mặc định

type
  TMcpOptions = record
    Roots: string;          // thư mục được phép, ngăn cách ";" ('' = mọi nơi)
    AllowWrite: Boolean;    // bật công cụ ghi (luôn 2 bước xác nhận)
    Transport: string;      // stdio · http (ghi nhật ký)
  end;

  TMcpNotify = procedure(const Json: string) of object;

var
  McpOpt: TMcpOptions;
  { stdio: gửi thông báo (tiến độ) ngay trong lúc xử lý; HTTP: nil }
  McpNotify: TMcpNotify = nil;

{ xử lý một thông điệp JSON-RPC (hoặc lô) → chuỗi trả lời ('' với thông báo / không cần trả) }
function McpHandle(const Body: string): string;
{ vòng lặp stdio – trả mã thoát }
function McpRunStdio: Integer;
{ đoạn cấu hình cho Claude Desktop / VS Code (mcpServers) }
function McpConfigSnippet(const Exe: string): string;
{ giải phóng các lần quét đang giữ }
procedure McpReset;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Math, StrUtils, DateUtils, SyncObjs, fpjson, jsonparser,
  tkit_smart, tfa_diskhealth, tfa_recycle, tfa_usbfix, tfa_permfix, tfa_quickfind, tfa_access, tfa_tempaccess, tfa_growth, tfa_review, tfa_canary, tfa_model, tfa_scan, tfa_report, tfa_profiles, tfa_fmt, tfa_brand, tfa_pro, tfa_i18n, tfa_find, tfa_ftype,
  tfa_dup, tfa_dupname, tfa_dupact, tfa_perm, tfa_permrisk, tfa_sec, tfa_snapshot, tfa_trend, tfa_split, tfa_sys;

const
  PROTO_VERSIONS: array[0..2] of string = ('2025-06-18', '2025-03-26', '2024-11-05');

type
  TMcpScan = class
    Path: string;
    Root: TDirNode;
    Info: TScanInfo;
    Dup: TDupResult;          // lần tìm trùng gần nhất (cho cách ly)
    Types: TFtItemArray;      // lần nhận diện loại thật gần nhất (cho sửa đuôi)
    TypesReal: Boolean;
    destructor Destroy; override;
  end;

  { số thực in gọn "66.6" (fpjson 3.2.2 in "6.66E+001") }
  TPlainFloat = class(TJSONFloatNumber)
  protected
    function GetAsString: TJSONStringType; override;
  end;

  EMcpError = class(Exception)
    Code: Integer;
    constructor CreateCode(ACode: Integer; const Msg: string);
  end;

  TMcpServer = class
    Scans: TStringList;       // đường dẫn (chuẩn hoá, chữ thường) → TMcpScan
    Pending: TStringList;     // mã xác nhận → "tool|path|extra"
    ProgressToken: TJSONData;
    LastProgress: QWord;
    constructor Create;
    destructor Destroy; override;
    procedure Progress(Done, Total: Int64; const Msg: string);
    function Dispatch(Req: TJSONObject): TJSONData;   // nil = không trả lời
  end;

var
  Srv: TMcpServer = nil;
  SrvLock: TCriticalSection = nil;

destructor TMcpScan.Destroy;
begin
  FreeAndNil(Dup);
  FreeAndNil(Root);
  inherited Destroy;
end;

function TPlainFloat.GetAsString: TJSONStringType;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  Result := FormatFloat('0.##', AsFloat, fs);
end;

function Num(V: Double): TPlainFloat;
begin
  Result := TPlainFloat.Create(RoundTo(V, -2));
end;

constructor EMcpError.CreateCode(ACode: Integer; const Msg: string);
begin
  inherited Create(Msg);
  Code := ACode;
end;

constructor TMcpServer.Create;
begin
  Scans := TStringList.Create;
  Scans.OwnsObjects := True;
  Pending := TStringList.Create;
end;

destructor TMcpServer.Destroy;
begin
  Scans.Free;
  Pending.Free;
  inherited Destroy;
end;

{ ---------- tiện ích ---------- }

function Bad(const Msg: string): EMcpError;
begin
  Result := EMcpError.CreateCode(-32602, Msg);
end;

function JStr(O: TJSONObject; const K: string; const Def: string = ''): string;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if (d <> nil) and (d.JSONType in [jtString, jtNumber, jtBoolean]) then
    Result := d.AsString;
end;

function JInt(O: TJSONObject; const K: string; Def: Int64): Int64;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d = nil then
    Exit;
  if d.JSONType = jtNumber then
    Result := d.AsInt64
  else if d.JSONType = jtString then
    Result := StrToInt64Def(d.AsString, Def);
end;

function JBool(O: TJSONObject; const K: string; Def: Boolean): Boolean;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d = nil then
    Exit;
  if d.JSONType = jtBoolean then
    Result := d.AsBoolean
  else if d.JSONType = jtString then
    Result := SameText(d.AsString, 'true') or (d.AsString = '1');
end;

function Iso(T: TDateTime): string;
begin
  if T <= 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', T);
end;

function SizeObj(O: TJSONObject; const K: string; V: Int64): TJSONObject;
begin
  O.Add(K, V);
  O.Add(K + '_text', FmtSize(V));
  Result := O;
end;

function SameP(const A, B: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := SameText(A, B);
  {$ELSE}
  Result := A = B;
  {$ENDIF}
end;

function UnderRoot(const P, R: string): Boolean;
var
  rr: string;
begin
  rr := ExcludeTrailingPathDelimiter(NormalizeScanPath(R));
  if rr = '' then
    Exit(False);
  Result := SameP(P, rr) or SameP(Copy(P, 1, Length(rr) + 1), IncludeTrailingPathDelimiter(rr)) or
    ((rr = '/') and (Copy(P, 1, 1) = '/'));
end;

function CheckPath(const Raw: string): string;
var
  roots: TStringArray;
  r: string;
  ok: Boolean;
begin
  if Trim(Raw) = '' then
    raise Bad('path is required');
  Result := NormDir(NormalizeScanPath(Trim(Raw)));
  if Result = '' then
    Result := NormalizeScanPath(Trim(Raw));
  if McpOpt.Roots = '' then
    Exit;
  // đường dẫn UNC (\\máy\chia sẻ\..) và URI từ xa không được chuẩn hoá ".." → "\\srv\được-phép\..\khác" lọt qua so khớp tiền tố
  for r in Result.Split(['\', '/']) do
    if r = '..' then
      raise EMcpError.CreateCode(-32001, 'path must not contain ".." when allowed roots are set');
  ok := False;
  roots := McpOpt.Roots.Split([';', #10, #13], TStringSplitOptions.ExcludeEmpty);
  for r in roots do
    if UnderRoot(Result, Trim(r)) then
      ok := True;
  if not ok then
    raise EMcpError.CreateCode(-32001, 'path is outside the allowed roots (' + McpOpt.Roots + ')');
end;

procedure McpLog(const Tool, Args, Status: string);
var
  f: TextFile;
  fn, a: string;
begin
  try
    fn := IncludeTrailingPathDelimiter(ConfigDir) + 'mcp-log.csv';
    ForceDirectories(ConfigDir);
    AssignFile(f, fn);
    if FileExists(fn) then
      Append(f)
    else
    begin
      Rewrite(f);
      WriteLn(f, 'time;transport;tool;arguments;result');
    end;
    a := StringReplace(StringReplace(Copy(Args, 1, 300), ';', ',', [rfReplaceAll]), LineEnding, ' ', [rfReplaceAll]);
    WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ';' + McpOpt.Transport + ';' + Tool + ';' + a + ';' + Status);
    CloseFile(f);
  except
    // nhật ký lỗi không chặn công cụ
  end;
end;

procedure TMcpServer.Progress(Done, Total: Int64; const Msg: string);
var
  o, p: TJSONObject;
begin
  if (ProgressToken = nil) or not Assigned(McpNotify) then
    Exit;
  if GetTickCount64 - LastProgress < 1000 then
    Exit;
  LastProgress := GetTickCount64;
  p := TJSONObject.Create;
  p.Add('progressToken', ProgressToken.Clone);
  p.Add('progress', Done);
  if Total > 0 then
    p.Add('total', Total);
  p.Add('message', Msg);
  o := TJSONObject.Create(['jsonrpc', '2.0', 'method', 'notifications/progress']);
  o.Add('params', p);
  try
    McpNotify(o.AsJSON);
  finally
    o.Free;
  end;
end;

{ ---------- quét & bộ nhớ đệm ---------- }

function DoScan(const Path, Excludes: string): TMcpScan;
var
  job: TScanJob;
  sopt: TScanOptions;
begin
  if (Pos('://', Path) = 0) and not DirectoryExists(Path) then
    raise EMcpError.CreateCode(-32002, 'folder not found or not accessible: ' + Path);
  sopt := DefaultScanOptions;
  if Excludes <> '' then
    sopt.Excludes := Excludes;
  job := TScanJob.Create(Path, sopt);
  try
    job.Start;
    while not job.Done do
    begin
      Sleep(100);
      Srv.Progress(job.FilesScanned, 0, Format('scanning: %d files, %s', [job.FilesScanned, FmtSize(job.BytesScanned)]));
    end;
    Result := TMcpScan.Create;
    Result.Path := Path;
    Result.Root := job.DetachRoot;
    Result.Info := Default(TScanInfo);
    Result.Info.Path := Path;
    Result.Info.ScanMs := job.ElapsedMs;
    Result.Info.Partial := job.Cancelled;
    Result.Info.ScanEnd := Now;
  finally
    job.Free;
  end;
end;

function GetScan(Args: TJSONObject; ForceRescan: Boolean = False): TMcpScan;
var
  p, k: string;
  i: Integer;
begin
  p := CheckPath(JStr(Args, 'path'));
  k := LowerCase(p);
  i := Srv.Scans.IndexOf(k);
  if (i >= 0) and not ForceRescan and not JBool(Args, 'refresh', False) then
    Exit(TMcpScan(Srv.Scans.Objects[i]));
  if i >= 0 then
    Srv.Scans.Delete(i);
  // giữ tối đa 4 lần quét trong bộ nhớ
  while Srv.Scans.Count >= 4 do
    Srv.Scans.Delete(0);
  Result := DoScan(p, JStr(Args, 'exclude'));
  Srv.Scans.AddObject(k, Result);
end;

function SubNode(Root: TDirNode; const Rel: string): TDirNode;
var
  parts: TStringArray;
  s: string;
  i: Integer;
  found: Boolean;
begin
  Result := Root;
  parts := Rel.Split(['/', '\'], TStringSplitOptions.ExcludeEmpty);
  for s in parts do
  begin
    found := False;
    for i := 0 to Result.DirCount - 1 do
      if SameText(Result.Dirs[i].Name, s) then
      begin
        Result := Result.Dirs[i];
        found := True;
        Break;
      end;
    if not found then
      raise Bad('folder not found in scan: ' + Rel);
  end;
end;

function RelOf(Root, N: TDirNode): string;
begin
  Result := '';
  while (N <> nil) and (N <> Root) do
  begin
    if Result = '' then
      Result := N.Name
    else
      Result := N.Name + '\' + Result;
    N := N.Parent;
  end;
end;

function Limit(Args: TJSONObject): Integer;
begin
  Result := EnsureRange(JInt(Args, 'limit', MCP_DEF), 1, MCP_MAX);
end;

function NodeObj(Root, N: TDirNode; ParentSize: Int64): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('folder', RelOf(Root, N));
  SizeObj(Result, 'size', N.TotalSize);
  Result.Add('size_on_disk', N.TotalAlloc);
  if ParentSize > 0 then
    Result.Add('percent_of_parent', Num(N.TotalSize * 100 / ParentSize));
  Result.Add('files', N.TotalFiles);
  Result.Add('subfolders', N.TotalDirs);
  Result.Add('newest_modified', Iso(N.NewestMTime));
  if dfDenied in N.Flags then
    Result.Add('access_denied', True);
end;

function FileObj(Root: TDirNode; D: TDirNode; Idx: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('file', D.Files[Idx].Name);
  Result.Add('folder', RelOf(Root, D));
  Result.Add('path', D.FilePath(Idx));
  SizeObj(Result, 'size', D.Files[Idx].Size);
  Result.Add('modified', Iso(D.Files[Idx].MTime));
end;

{ ---------- công cụ ---------- }

function ToolScan(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  i: Integer;
  kids: TJSONArray;
  r: TDirNode;
  order: array of TDirNode;
  j: Integer;
  t: TDirNode;
begin
  s := GetScan(Args, JBool(Args, 'refresh', False));
  r := s.Root;
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('scanned_at', Iso(s.Info.ScanEnd));
  Result.Add('scan_seconds', Num(s.Info.ScanMs / 1000));
  SizeObj(Result, 'total_size', r.TotalSize);
  SizeObj(Result, 'size_on_disk', r.TotalAlloc);
  Result.Add('files', r.TotalFiles);
  Result.Add('folders', r.TotalDirs);
  Result.Add('unreadable_folders', r.DeniedCount);
  Result.Add('partial', s.Info.Partial);
  // 10 thư mục cấp 1 lớn nhất
  SetLength(order, r.DirCount);
  for i := 0 to r.DirCount - 1 do
    order[i] := r.Dirs[i];
  for i := 1 to High(order) do
  begin
    t := order[i];
    j := i - 1;
    while (j >= 0) and (order[j].TotalSize < t.TotalSize) do
    begin
      order[j + 1] := order[j];
      Dec(j);
    end;
    order[j + 1] := t;
  end;
  kids := TJSONArray.Create;
  for i := 0 to Min(9, High(order)) do
    kids.Add(NodeObj(r, order[i], r.TotalSize));
  Result.Add('largest_top_folders', kids);
  Result.Add('hint', 'Scan is cached for this session – other tools reuse it. Pass refresh=true to rescan.');
end;

function ToolTopFolders(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  base: TDirNode;
  depth, lim: Integer;
  all: array of TDirNode;
  n, i, j: Integer;
  arr: TJSONArray;
  t: TDirNode;

  procedure Walk(D: TDirNode; Lv: Integer);
  var
    k: Integer;
  begin
    for k := 0 to D.DirCount - 1 do
    begin
      if n >= Length(all) then
        SetLength(all, n * 2 + 64);
      all[n] := D.Dirs[k];
      Inc(n);
      if Lv < depth then
        Walk(D.Dirs[k], Lv + 1);
    end;
  end;

begin
  s := GetScan(Args);
  base := SubNode(s.Root, JStr(Args, 'folder'));
  depth := EnsureRange(JInt(Args, 'depth', 1), 1, 4);
  lim := Limit(Args);
  all := nil;
  n := 0;
  Walk(base, 1);
  for i := 1 to n - 1 do
  begin
    t := all[i];
    j := i - 1;
    while (j >= 0) and (all[j].TotalSize < t.TotalSize) do
    begin
      all[j + 1] := all[j];
      Dec(j);
    end;
    all[j + 1] := t;
  end;
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('folder', RelOf(s.Root, base));
  SizeObj(Result, 'folder_size', base.TotalSize);
  arr := TJSONArray.Create;
  for i := 0 to Min(lim, n) - 1 do
    arr.Add(NodeObj(s.Root, all[i], all[i].Parent.TotalSize));
  Result.Add('folders', arr);
  Result.Add('total_folders_considered', n);
end;

function ToolLargestFiles(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  base: TDirNode;
  refs: TFileRefArray;
  arr: TJSONArray;
  i: Integer;
begin
  s := GetScan(Args);
  base := SubNode(s.Root, JStr(Args, 'folder'));
  refs := CollectTopFiles(base, Limit(Args));
  arr := TJSONArray.Create;
  for i := 0 to High(refs) do
    arr.Add(FileObj(s.Root, refs[i].Dir, refs[i].Idx));
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('folder', RelOf(s.Root, base));
  Result.Add('files', arr);
end;

function ToolFind(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  q: TFindQuery;
  err: string;
  r: TFindResult;
  arr: TJSONArray;
  i, off, lim: Integer;
begin
  s := GetScan(Args);
  q := ParseFindQuery(JStr(Args, 'query'), err);
  if err <> '' then
    raise Bad('query not understood: ' + err + ' – syntax: name=*.pst; ext=mp4,mkv; type=video; path=Sales; size>=1GB; age>=365; after=2025-01-01; attr=H');
  off := Max(0, JInt(Args, 'offset', 0));
  lim := Limit(Args);
  r := RunFind(s.Root, q, s.Info.ScanEnd, off + lim);
  arr := TJSONArray.Create;
  for i := off to High(r.Refs) do
    arr.Add(FileObj(s.Root, r.Refs[i].Dir, r.Refs[i].Idx));
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('query', FindQueryToStr(q));
  Result.Add('description', FindQueryText(q));
  Result.Add('matches', r.Count);
  SizeObj(Result, 'matches_size', r.Size);
  Result.Add('offset', off);
  Result.Add('files', arr);
  if r.Count > off + lim then
    Result.Add('next_offset', off + lim);
end;

function ToolByType(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  o: TFtOptions;
  items: TFtItemArray;
  arr, grp: TJSONArray;
  i, n, lim, g: Integer;
  issuesOnly: Boolean;
  it: TJSONObject;
  cnt, sz: array[-1..High(FT_GROUPS)] of Int64;
  err: string;
begin
  s := GetScan(Args);
  o := Default(TFtOptions);
  o.Groups := JStr(Args, 'groups');
  FtParseGroups(o.Groups, err);
  if err <> '' then
    raise Bad('unknown group: ' + err);
  o.MinSize := ParseSizeText(JStr(Args, 'min_size', '0'), 0);
  o.Real := JBool(Args, 'real_type', False);
  o.UseCache := True;
  issuesOnly := JBool(Args, 'issues_only', o.Real);
  items := FtCollect(s.Root, o);
  if o.Real then
  begin
    FtDetectAll(items, o, nil, nil);
    FtFilterGroups(items, o.Groups);
    s.Types := items;
    s.TypesReal := True;
  end;
  FillChar(cnt, SizeOf(cnt), 0);
  FillChar(sz, SizeOf(sz), 0);
  for i := 0 to High(items) do
  begin
    g := items[i].ExtGroup;
    if (items[i].Real >= 0) and (items[i].Real <> REAL_TXT) then
      g := FtGroupIndex(FT_REAL[items[i].Real].Group);
    Inc(cnt[g]);
    Inc(sz[g], items[i].Dir.Files[items[i].Idx].Size);
  end;
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('real_type_detection', o.Real);
  grp := TJSONArray.Create;
  for g := -1 to High(FT_GROUPS) do
    if cnt[g] > 0 then
    begin
      it := TJSONObject.Create;
      if g < 0 then it.Add('group', 'other') else it.Add('group', FT_GROUPS[g].Key);
      it.Add('name', FtGroupName(g));
      it.Add('files', cnt[g]);
      SizeObj(it, 'size', sz[g]);
      grp.Add(it);
    end;
  Result.Add('groups', grp);
  if o.Real then
  begin
    Result.Add('wrong_extension', FtCountStatus(items, TS_WRONG));
    Result.Add('no_extension', FtCountStatus(items, TS_NOEXT));
    Result.Add('disguised_dangerous', FtCountStatus(items, TS_DISGUISE));
    Result.Add('content_mismatch', FtCountStatus(items, TS_MISMATCH));
  end;
  lim := Limit(Args);
  arr := TJSONArray.Create;
  n := 0;
  for i := 0 to High(items) do
  begin
    if issuesOnly and not FtIsIssue(items[i].Status) then
      Continue;
    if n >= lim then
      Break;
    it := FileObj(s.Root, items[i].Dir, items[i].Idx);
    it.Add('group_by_extension', FtGroupName(items[i].ExtGroup));
    if o.Real then
    begin
      it.Add('real_type', FtRealName(items[i].Real));
      it.Add('status', FtStatusName(items[i].Status));
      if items[i].Note <> '' then
        it.Add('note', items[i].Note);
      if FtFixedName(items[i]) <> '' then
        it.Add('fixed_name', FtFixedName(items[i]));
    end;
    if items[i].Info <> '' then
      it.Add('info', items[i].Info);
    arr.Add(it);
    Inc(n);
  end;
  Result.Add(IfThen(issuesOnly, 'issues', 'files'), arr);
  Result.Add('total_files', Length(items));
end;

function ToolDuplicates(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  opt: TDupOptions;
  r: TDupResult;
  arr, fl: TJSONArray;
  g, i, lim: Integer;
  go, fo: TJSONObject;
  pol: string;
begin
  s := GetScan(Args);
  opt := Default(TDupOptions);
  opt.Mode := DupModeOfKey(JStr(Args, 'mode', 'content'));
  if opt.Mode < 0 then
    raise Bad('mode must be content, name, similar or series');
  opt.MinSize := ParseSizeText(JStr(Args, 'min_size', IfThen(opt.Mode = DM_CONTENT, '1MB', '0')), 0);
  opt.Cats := JStr(Args, 'types');
  opt.Keep := KEEP_OLDEST;
  opt.UseCache := True;
  opt.MinSim := EnsureRange(JInt(Args, 'similarity', 85), 50, 100);
  opt.Series := DefaultSeriesPolicy;
  pol := JStr(Args, 'policy');
  if (pol <> '') and not ParseSeriesPolicy(pol, opt.Series) then
    raise Bad('policy not understood – e.g. keep:7, age:90,3, 7d,4w,12m,2y');
  opt.SeriesAcrossDirs := JBool(Args, 'across_folders', False);
  r := DupRunAny(s.Root, opt, nil, nil);
  r.SortGroups(DSORT_WASTE);
  FreeAndNil(s.Dup);
  s.Dup := r;
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('mode', DupModeKey(opt.Mode));
  Result.Add('groups_found', Length(r.Groups));
  Result.Add('extra_copies', r.ExtraFiles);
  SizeObj(Result, 'wasted', r.Wasted);
  if opt.Mode = DM_SERIES then
    Result.Add('retention_policy', SeriesPolicyText(opt.Series));
  if opt.Mode <> DM_CONTENT then
    Result.Add('note', 'Name-based groups are not guaranteed to have identical content.');
  lim := Limit(Args);
  arr := TJSONArray.Create;
  for g := 0 to Min(lim, Length(r.Groups)) - 1 do
  begin
    go := TJSONObject.Create;
    go.Add('group', g + 1);
    if r.Groups[g].Key <> '' then
      go.Add('name', r.Groups[g].Key);
    go.Add('reason', GroupReason(r.Groups[g]));
    SizeObj(go, 'wasted', r.GroupWasted(g));
    if r.Groups[g].Health <> '' then
      go.Add('health_warning', r.Groups[g].Health);
    fl := TJSONArray.Create;
    for i := 0 to High(r.Groups[g].Files) do
    begin
      fo := TJSONObject.Create;
      fo.Add('path', r.Groups[g].Files[i].Path);
      SizeObj(fo, 'size', r.Groups[g].Files[i].Size);
      fo.Add('modified', Iso(r.Groups[g].Files[i].MTime));
      fo.Add('role', FileRole(r.Groups[g], r.Groups[g].Files[i]));
      fl.Add(fo);
    end;
    go.Add('files', fl);
    arr.Add(go);
  end;
  Result.Add('groups', arr);
end;

function ToolPermissions(Args: TJSONObject; RisksOnly: Boolean): TJSONObject;
var
  p, acct: string;
  opt: TPermOptions;
  m: TPermMatrix;
  fa, ra, rk: TJSONArray;
  fo, ro, rights: TJSONObject;
  i, f, lim: Integer;
begin
  p := CheckPath(JStr(Args, 'path'));
  opt := DefaultPermOptions;
  opt.Depth := EnsureRange(JInt(Args, 'depth', 2), 1, 6);
  opt.ShowAdmins := JBool(Args, 'include_admins', False);
  opt.UseLdap := JBool(Args, 'active_directory', True);
  acct := LowerCase(JStr(Args, 'account'));
  m := BuildPermMatrix(p, opt, nil);
  try
    ComputePermRisks(m);
    Result := TJSONObject.Create;
    Result.Add('path', p);
    Result.Add('depth', opt.Depth);
    Result.Add('folders_checked', Length(m.Folders));
    Result.Add('errors', m.ErrCount);
    Result.Add('legend', 'F full control · M modify · RX read & execute · R read · W write · * special / partial deny · ✕ denied');
    rk := TJSONArray.Create;
    for i := 0 to High(m.Risks) do
    begin
      ro := TJSONObject.Create;
      ro.Add('level', RiskLevelName(m.Risks[i].Level));
      ro.Add('issue', m.Risks[i].Title);
      ro.Add('folder', m.Risks[i].Folder);
      ro.Add('account', m.Risks[i].Account);
      if m.Risks[i].Detail <> '' then
        ro.Add('detail', m.Risks[i].Detail);
      if m.Risks[i].Advice <> '' then
        ro.Add('advice', m.Risks[i].Advice);
      rk.Add(ro);
    end;
    Result.Add('risks', rk);
    if RisksOnly then
      Exit;
    fa := TJSONArray.Create;
    for f := 0 to High(m.Folders) do
    begin
      fo := TJSONObject.Create;
      fo.Add('folder', m.Folders[f].Rel);
      fo.Add('level', m.Folders[f].Level);
      if m.Folders[f].Protected then
        fo.Add('inheritance_disabled', True);
      if m.Folders[f].Owner <> '' then
        fo.Add('owner', m.Folders[f].Owner);
      fa.Add(fo);
    end;
    Result.Add('folders', fa);
    lim := Limit(Args);
    ra := TJSONArray.Create;
    for i := 0 to High(m.Rows) do
    begin
      if (acct <> '') and (Pos(acct, LowerCase(m.RowName(m.Rows[i]) + ' ' + m.Rows[i].Info.Account)) = 0) then
        Continue;
      if ra.Count >= lim then
        Break;
      ro := TJSONObject.Create;
      ro.Add('account', m.Rows[i].Info.Account);
      ro.Add('name', m.RowName(m.Rows[i]));
      if m.Rows[i].Info.Dept <> '' then
        ro.Add('department', m.Rows[i].Info.Dept);
      rights := TJSONObject.Create;
      for f := 0 to High(m.Rows[i].Cells) do
        if (f <= High(m.Folders)) and (m.Rows[i].Cells[f].Code <> '') then
          rights.Add(IfThen(m.Folders[f].Rel = '', '.', m.Folders[f].Rel), m.Rows[i].Cells[f].Code);
      ro.Add('rights', rights);
      ra.Add(ro);
    end;
    Result.Add('accounts', ra);
  finally
    m.Free;
  end;
end;

function ToolSecurity(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  o: TSecOptions;
  r: TSecResult;
  arr: TJSONArray;
  it: TJSONObject;
  i, lim: Integer;
begin
  s := GetScan(Args);
  o := DefaultSecOptions;
  r := SecQuick(s.Root, o);
  try
    r.SortFindings;
    Result := TJSONObject.Create;
    Result.Add('path', s.Path);
    Result.Add('high', r.LevelCount(slHigh));
    Result.Add('medium', r.LevelCount(slMedium));
    Result.Add('low', r.LevelCount(slLow));
    lim := Limit(Args);
    arr := TJSONArray.Create;
    for i := 0 to Min(lim, Length(r.Findings)) - 1 do
    begin
      it := TJSONObject.Create;
      it.Add('level', SecLevelName(r.Findings[i].Level));
      it.Add('category', SecCatName(r.Findings[i].Cat));
      it.Add('path', r.Findings[i].Rel);
      if r.Findings[i].Count > 1 then
        it.Add('count', r.Findings[i].Count);
      if r.Findings[i].Size > 0 then
        SizeObj(it, 'size', r.Findings[i].Size);
      if r.Findings[i].Detail <> '' then
        it.Add('detail', r.Findings[i].Detail);
      it.Add('advice', SecCatAdvice(r.Findings[i].Cat));
      arr.Add(it);
    end;
    Result.Add('findings', arr);
  finally
    r.Free;
  end;
end;

{ sức khoẻ ổ đĩa (S.M.A.R.T.) của máy chạy tFolderAudit – không cần quét thư mục }
function ToolDiskHealth(Args: TJSONObject): TJSONObject;
var
  a: TDiskHealthArray;
  err: string;
  d: TJSONData;
  arr: TJSONArray;
  tl: TJSONArray;
  lines: TStringArray;
  i, j: Integer;
begin
  DiskHealthInit;
  a := ReadDiskHealth(err, True);
  d := GetJSON(SmartJson(a));
  if not (d is TJSONObject) then
  begin
    d.Free;
    raise EMcpError.CreateCode(-32603, 'disk health: bad JSON');
  end;
  Result := TJSONObject(d);
  Result.Add('machine', MachineName);
  if err <> '' then
    Result.Add('note', err);
  arr := Result.Arrays['disks'];
  for i := 0 to Min(High(a), arr.Count - 1) do
  begin
    if not a[i].SmartOk then
      Continue;
    tl := TJSONArray.Create;
    lines := DiskTrendLines(a[i], DiskTrendOf(a[i], Now));
    for j := 0 to High(lines) do
      tl.Add(lines[j]);
    TJSONObject(arr.Items[i]).Add('trend', tl);
  end;
  Result.Add('problem_disks', DiskProblemCount(a));
end;

function ToolCompare(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  prev: string;
  sn: TSnapshot;
  arr: TJSONArray;
  it: TJSONObject;
  i, k, lim, n: Integer;
  oldv: Int64;
  rows: array of record Rel: string; Old, Cur: Int64; end;
  t: Integer;

  procedure AddNode(D: TDirNode);
  var
    r: string;
    j: Integer;
  begin
    r := RelOf(s.Root, D);
    j := sn.DirNames.IndexOf(r);
    if j >= 0 then
      oldv := sn.DirSize[PtrInt(sn.DirNames.Objects[j])]
    else
      oldv := -1;
    if oldv = D.TotalSize then
      Exit;
    if n >= Length(rows) then
      SetLength(rows, n * 2 + 32);
    rows[n].Rel := r;
    rows[n].Old := oldv;
    rows[n].Cur := D.TotalSize;
    Inc(n);
  end;

begin
  s := GetScan(Args);
  prev := FindPrevSnapshot(s.Root.FullPath, s.Info.ScanEnd);
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  if prev = '' then
  begin
    Result.Add('previous_scan', TJSONNull.Create);
    Result.Add('note', 'No earlier scan of this folder is saved yet (history is saved by the desktop app, scheduled jobs and the CLI).');
    Exit;
  end;
  sn := TSnapshot.Create;
  try
    if not sn.LoadFromFile(prev) then
      raise EMcpError.CreateCode(-32003, 'cannot read previous scan');
    Result.Add('previous_scan', Iso(sn.Time));
    SizeObj(Result, 'previous_size', sn.Size);
    SizeObj(Result, 'current_size', s.Root.TotalSize);
    SizeObj(Result, 'change', s.Root.TotalSize - sn.Size);
    n := 0;
    rows := nil;
    for i := 0 to s.Root.DirCount - 1 do
    begin
      AddNode(s.Root.Dirs[i]);
      for k := 0 to s.Root.Dirs[i].DirCount - 1 do
        AddNode(s.Root.Dirs[i].Dirs[k]);
    end;
    // sắp theo |thay đổi|
    for i := 1 to n - 1 do
    begin
      t := i;
      while (t > 0) and (Abs(rows[t].Cur - Max(0, rows[t].Old)) > Abs(rows[t - 1].Cur - Max(0, rows[t - 1].Old))) do
      begin
        rows[n] := rows[t]; rows[t] := rows[t - 1]; rows[t - 1] := rows[n];
        Dec(t);
      end;
    end;
    lim := Limit(Args);
    arr := TJSONArray.Create;
    for i := 0 to Min(lim, n) - 1 do
    begin
      it := TJSONObject.Create;
      it.Add('folder', rows[i].Rel);
      if rows[i].Old < 0 then
        it.Add('status', 'new')
      else
        SizeObj(it, 'before', rows[i].Old);
      SizeObj(it, 'now', rows[i].Cur);
      SizeObj(it, 'change', rows[i].Cur - Max(0, rows[i].Old));
      arr.Add(it);
    end;
    Result.Add('changed_folders', arr);
  finally
    sn.Free;
  end;
end;

function ToolTrend(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  t: TTrendInfo;
  arr: TJSONArray;
  i: Integer;
  it: TJSONObject;
begin
  s := GetScan(Args);
  t := LoadTrend(s.Root.FullPath, s.Info.ScanEnd, s.Root.TotalSize);
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('scans_used', t.Count);
  Result.Add('days_covered', Num(t.SpanDays));
  if not t.Has then
  begin
    Result.Add('note', 'Need at least 2 saved scans of this folder to compute a trend.');
    Exit;
  end;
  if t.CanRate then
  begin
    Result.Add('growth_per_day_bytes', Round(t.Total.PerDay));
    Result.Add('growth', TrendRateText(t.Total.PerDay));
  end;
  Result.Add('summary', TrendSummary(t));
  if t.DaysToFull >= 0 then
  begin
    Result.Add('days_until_disk_full', Round(t.DaysToFull));
    Result.Add('disk_full_date', FormatDateTime('yyyy-mm-dd', t.FullDate));
    Result.Add('forecast', TrendForecastText(t));
  end;
  arr := TJSONArray.Create;
  for i := 0 to High(t.Total.Pts) do
  begin
    it := TJSONObject.Create;
    it.Add('time', Iso(t.Total.Pts[i].Time));
    SizeObj(it, 'size', t.Total.Pts[i].Size);
    arr.Add(it);
  end;
  Result.Add('history', arr);
end;

function ReportDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'mcp-reports';
end;

function ToolExport(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  fmt, fn, base: string;
  job: TExportJob;
  done: TStringList;
  units: TUnitRowArray;
  prof: TReportProfile;
  arr: TJSONArray;
  i: Integer;
begin
  s := GetScan(Args);
  fmt := LowerCase(JStr(Args, 'format', 'html'));
  if (fmt <> 'html') and (fmt <> 'pdf') and (fmt <> 'csv') then
    raise Bad('format must be html, pdf or csv');
  fn := JStr(Args, 'file');
  base := ExtractFileName(ExcludeTrailingPathDelimiter(s.Path));
  if (base = '') or (Pos(':', base) > 0) then
    base := 'scan';
  if fn = '' then
    fn := IncludeTrailingPathDelimiter(ReportDir) + 'tFolderAudit_' + base + '_' + FormatDateTime('yyyy-mm-dd_hhnn', Now) + '.' + fmt
  else if not McpOpt.AllowWrite then
    // không bật ghi: chỉ ghi báo cáo vào thư mục báo cáo MCP
    fn := IncludeTrailingPathDelimiter(ReportDir) + ExtractFileName(fn)
  else
    // bật ghi: thư mục đích vẫn phải nằm trong thư mục gốc cho phép
    if ExtractFileDir(fn) = '' then
      fn := IncludeTrailingPathDelimiter(ReportDir) + fn   // chỉ tên file → thư mục báo cáo MCP
    else
      fn := IncludeTrailingPathDelimiter(CheckPath(ExtractFileDir(fn))) + ExtractFileName(fn);
  ForceDirectories(ExtractFileDir(fn));
  job := Default(TExportJob);
  case fmt of
    'html': job.HtmlFile := fn;
    'pdf': job.PdfFile := fn;
    'csv': job.CsvFile := fn;
  end;
  job.CmpFile := FindPrevSnapshot(s.Root.FullPath, s.Info.ScanEnd);
  done := TStringList.Create;
  prof := DefaultProfile;
  try
    RunExport(s.Root, prof, s.Info, job, done, units);
    Result := TJSONObject.Create;
    Result.Add('path', s.Path);
    arr := TJSONArray.Create;
    for i := 0 to done.Count - 1 do
      arr.Add(done[i]);
    Result.Add('written', arr);
  finally
    prof.Free;
    done.Free;
  end;
end;

{ ---------- công cụ ghi (2 bước) ---------- }

function NewCode: string;
const
  A = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
var
  i: Integer;
begin
  Result := '';
  for i := 1 to 6 do
    Result := Result + A[1 + Random(Length(A))];
end;

function NeedWrite(const Tool: string): Boolean;
begin
  Result := McpOpt.AllowWrite;
  if not Result then
    raise EMcpError.CreateCode(-32004, Tool + ' is disabled: start the server with --mcp-allow-write to enable actions that change files.');
end;

{ lần 1 (không confirm): trả kế hoạch + mã; lần 2: mã phải khớp đúng công cụ + đường dẫn }
function Confirmed(Args: TJSONObject; const Tool, Path: string; out Code: string): Boolean;
var
  c: string;
  i: Integer;
begin
  c := UpperCase(Trim(JStr(Args, 'confirm')));
  Code := '';
  if c = '' then
  begin
    Code := NewCode;
    Srv.Pending.Values[Code] := Tool + '|' + LowerCase(Path);
    Exit(False);
  end;
  i := Srv.Pending.IndexOfName(c);
  if (i < 0) or (Srv.Pending.ValueFromIndex[i] <> Tool + '|' + LowerCase(Path)) then
    raise Bad('confirmation code is invalid or expired – call ' + Tool + ' again without "confirm" to get a new plan');
  Srv.Pending.Delete(i);
  Result := True;
end;

function RecycleOptOf(Args: TJSONObject): TRecycleOpt;
var
  v: string;
begin
  Result := DefaultRecycleOpt;
  Result.AllUsers := JBool(Args, 'all_users', False);
  Result.Extra := JStr(Args, 'path');
  Result.Others := JBool(Args, 'list_other_users', False);
  if (Result.AllUsers or (Result.Extra <> '')) and not ProAllowed(pfRecycle) then
    raise Bad(ProLockedMsg(pfRecycle));
  if Result.Extra <> '' then
    for v in Result.Extra.Split([';']) do
      if Trim(v) <> '' then
        CheckPath(v);
end;

{ Thùng rác: dung lượng / số mục / mục cũ nhất theo ổ & người dùng, danh sách mục của mình (chỉ đọc) }
function ToolRecycleBin(Args: TJSONObject): TJSONObject;
var
  r: TRecycleResult;
  d: TJSONData;
begin
  r := RecycleScan(RecycleOptOf(Args));
  d := GetJSON(RecycleJson(r));
  Result := TJSONObject(d);
  if r.Note <> '' then
    Result.Add('note', r.Note);
  Result.Add('how_to_empty', 'empty_recycle_bin (needs --mcp-allow-write; 2 steps with a confirm code; permanent – cannot be undone)');
end;

function ToolEmptyRecycleBin(Args: TJSONObject): TJSONObject;
var
  o: TRecycleOpt;
  r: TRecycleResult;
  older, i, n, cnt: Integer;
  drive, code, err: string;
  tot, freed: Int64;
  idx: array of Integer;
begin
  NeedWrite('empty_recycle_bin');
  o := RecycleOptOf(Args);
  if o.AllUsers then
    o.Others := True;
  older := JInt(Args, 'older_than_days', 0);
  if (older > 0) and not ProAllowed(pfRecycle) then
    raise Bad(ProLockedMsg(pfRecycle));
  drive := JStr(Args, 'drive');
  r := RecycleScan(o);
  idx := nil;
  for i := 0 to High(r.Bins) do
    if (drive = '') or SameText(Copy(r.Bins[i].Volume, 1, Length(drive)), drive) then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := i;
    end;
  cnt := 0;
  tot := 0;
  if older > 0 then
  begin
    for i := 0 to High(r.Items) do
      if (r.Items[i].Deleted > 0) and (r.Items[i].Deleted < Now - older) then
      begin
        Inc(cnt);
        Inc(tot, r.Items[i].Size);
      end;
  end
  else
    for i in idx do
    begin
      Inc(cnt, r.Bins[i].Count);
      Inc(tot, r.Bins[i].Size);
    end;
  Result := TJSONObject.Create;
  Result.Add('items', cnt);
  SizeObj(Result, 'size', tot);
  if not Confirmed(Args, 'empty_recycle_bin', drive + '|' + IntToStr(older) + '|' + BoolToStr(o.AllUsers, True), code) then
  begin
    Result.Add('plan', Format('PERMANENTLY delete %d items (%s) from the Recycle Bin%s%s%s. This cannot be undone.',
      [cnt, FmtSize(tot), IfThen(drive <> '', ' of ' + drive, ''), IfThen(older > 0, Format(' that were deleted more than %d days ago', [older]), ''),
      IfThen(o.AllUsers, ' – ALL users of this computer', ' – only the current account')]));
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Show this plan to the user. Only if the user explicitly agrees, call empty_recycle_bin again with the same arguments and confirm="' + code + '".');
    Exit;
  end;
  if drive = '' then
    idx := nil;
  n := RecycleEmpty(r, idx, older, freed, err);
  Result.Add('deleted', n);
  SizeObj(Result, 'freed', freed);
  if err <> '' then
    Result.Add('skipped', err);
  Result.Add('log_file', RecycleLogFile);
end;

{ Kiểm tra truy cập: quyền hiệu lực của một tài khoản ở thư mục + chỗ đang chặn (chỉ đọc) }
function ToolAccessCheck(Args: TJSONObject): TJSONObject;
var
  r: TAccessResult;
begin
  r := AccessCheck(JStr(Args, 'account'), CheckPath(JStr(Args, 'path')));
  if not r.Ok then
    raise Bad(r.Err);
  Result := TJSONObject(GetJSON(AccessJson(r)));
end;

function ToolRecentGrowth(Args: TJSONObject): TJSONObject;
var
  r: TGrowthResult;
begin
  r := GrowthScan(CheckPath(JStr(Args, 'path')), Max(1, JInt(Args, 'hours', 24)));
  if r.Err <> '' then
    raise Bad(r.Err);
  Result := TJSONObject(GetJSON(GrowthJson(r, Max(1, Min(500, JInt(Args, 'limit', 50))))));
end;

function ToolTempAccessList(Args: TJSONObject): TJSONObject;
var
  a: TTempGrantArray;
begin
  a := TempLoad;
  Result := TJSONObject.Create;
  Result.Add('grants', GetJSON(TempJson(a)));
end;

{ rà soát quyền định kỳ: đợt gần nhất (hoặc theo mã) – chỉ đọc }
function ToolAccessReview(Args: TJSONObject): TJSONObject;
var
  l: TStringArray;
  c: TReviewCampaign;
  id, err: string;
  a: TJSONArray;
  o: TJSONObject;
  i, keep, rev, pend, appl: Integer;
begin
  Result := TJSONObject.Create;
  l := ReviewList;
  a := TJSONArray.Create;
  for i := 0 to High(l) do
    a.Add(l[i]);
  Result.Add('campaigns', a);
  id := JStr(Args, 'id');
  if (id = '') and (Length(l) > 0) then
    id := l[0];
  if (id = '') or not ReviewLoad(id, c, err) then
    Exit;
  ReviewStats(c, keep, rev, pend, appl);
  o := TJSONObject.Create;
  o.Add('id', c.Id);
  o.Add('root', c.Root);
  o.Add('created', FormatDateTime('yyyy-mm-dd hh:nn', c.Created));
  o.Add('deadline', FormatDateTime('yyyy-mm-dd', c.Deadline));
  o.Add('items', Length(c.Items));
  o.Add('keep', keep);
  o.Add('revoke', rev);
  o.Add('revoked', appl);
  o.Add('pending', pend);
  a := TJSONArray.Create;
  for i := 0 to Min(High(c.Items), MCP_MAX - 1) do
    with c.Items[i] do
      a.Add(TJSONObject.Create(['id', Id, 'group', Group, 'path', Path, 'account', Account, 'name', Display,
        'access', AccessLevelName(Level), 'explicit', Explicit, 'orphan', Orphan, 'disabled', Disabled,
        'decision', IfThen(Decision = rdKeep, 'keep', IfThen(Decision = rdRevoke, 'revoke', '')), 'applied', Applied]));
  o.Add('rows', a);
  Result.Add('campaign', o);
end;

{ bẫy mã độc tống tiền: trạng thái file mồi (+ kiểm tra ngay nếu check=true) – chỉ đọc file mồi }
function ToolCanary(Args: TJSONObject): TJSONObject;
var
  h: TCanaryHitArray;
  a: TJSONArray;
  i: Integer;
begin
  Result := TJSONObject.Create;
  if JBool(Args, 'check', True) then
  begin
    h := CanaryCheck(False, nil);
    a := TJSONArray.Create;
    for i := 0 to High(h) do
      a.Add(TJSONObject.Create(['path', h[i].Path, 'event', h[i].What]));
    Result.Add('new_alarms', a);
  end;
  Result.Add('canaries', GetJSON(CanaryJson(CanaryLoad)));
end;

{ cấp quyền (days > 0 = quyền tạm thời, tự thu hồi – PRO) – 2 bước có mã xác nhận }
function ToolGrantAccess(Args: TJSONObject): TJSONObject;
var
  p, acc, code, ace, err: string;
  lvl: TGrantLevel;
  days: Integer;
  g: TTempGrant;
begin
  NeedWrite('grant_access');
  p := ExcludeTrailingPathDelimiter(CheckPath(JStr(Args, 'path')));
  acc := JStr(Args, 'account');
  if acc = '' then
    raise Bad('account is required');
  if not GrantLevelFromText(JStr(Args, 'access'), lvl) or (lvl = glFull) then
    raise Bad('access must be read or modify');
  days := JInt(Args, 'days', 0);
  if (days > 0) and not ProAllowed(pfTempAccess) then
    raise Bad(ProLockedMsg(pfTempAccess));
  Result := TJSONObject.Create;
  if not Confirmed(Args, 'grant_access', p + '|' + acc + '|' + IntToStr(Ord(lvl)) + '|' + IntToStr(days), code) then
  begin
    Result.Add('plan', Format('Grant %s access to %s on %s (applies to all subfolders and files)%s. Logged; %s',
      [IfThen(lvl = glRead, 'READ', 'MODIFY'), acc, p, IfThen(days > 0, Format(', automatically revoked after %d days', [days]), ''),
      IfThen(days > 0, 'revoked automatically.', 'remove it later with Repair permissions or icacls.')]));
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Show this plan to the user. Only if the user explicitly agrees, call grant_access again with the same arguments and confirm="' + code + '".');
    Exit;
  end;
  if days > 0 then
  begin
    if not TempGrant(p, acc, lvl, Now + days, JStr(Args, 'reason'), g, err) then
      raise Bad(err);
    Result.Add('granted', True);
    Result.Add('temporary_id', g.Id);
    Result.Add('expires', FormatDateTime('yyyy-mm-dd hh:nn', g.Expires));
    if err <> '' then
      Result.Add('warning', err);
  end
  else
  begin
    if not PermGrant(p, acc, lvl, ace, err) then
      raise Bad(err);
    Result.Add('granted', True);
  end;
end;

{ Tìm nhanh theo tên trên cả ổ – chỉ mục giữ trong bộ nhớ của phiên MCP, khoá theo gốc chỉ mục (Windows: ổ cục bộ → cả ổ qua
  MFT / USN; UNC, Linux: chính thư mục). Có --mcp-roots thì chỉ tìm trong các gốc đó. }
var
  McpQf: array of TQuickIndex;
  McpQfKeys: TStringList = nil;

function QfIndexRoot(const P: string): string;
begin
  {$IFDEF WINDOWS}
  if (Length(P) >= 2) and (P[2] = ':') then
    Exit(Copy(P, 1, 2) + '\');
  {$ENDIF}
  Result := P;
end;

function QfGetIndex(const Root: string): TQuickIndex;
var
  i: Integer;
begin
  if McpQfKeys = nil then
    McpQfKeys := TStringList.Create;
  i := McpQfKeys.IndexOf(LowerCase(Root));
  if i >= 0 then
  begin
    Result := McpQf[i];
    if Result.Source = 'usn' then
    begin
      if Result.Refresh < 0 then
        Result.Build;    // nhật ký USN đã quay vòng / bị xoá → đọc lại
    end
    else if Now - Result.Built > 10 / 1440 then
      Result.Build;      // duyệt thư mục: làm mới sau 10 phút
    Exit;
  end;
  Result := TQuickIndex.Create(Root);
  Result.Build;
  SetLength(McpQf, Length(McpQf) + 1);
  McpQf[High(McpQf)] := Result;
  McpQfKeys.Add(LowerCase(Root));
end;

function ToolQuickFind(Args: TJSONObject): TJSONObject;
var
  q, d, u, r: string;
  targets, unders: TStringList;
  i, total, t, lim: Integer;
  h, all: TQfHitArray;
  x: TQuickIndex;
  roots: TStringArray;
begin
  q := JStr(Args, 'query');
  if Trim(q) = '' then
    raise Bad('query is required');
  lim := Max(1, Min(1000, JInt(Args, 'limit', 100)));
  targets := TStringList.Create;
  unders := TStringList.Create;
  try
    d := JStr(Args, 'drive');
    u := JStr(Args, 'under');
    if u <> '' then
      u := CheckPath(u);
    if d <> '' then
    begin
      d := CheckPath(d);
      targets.Add(QfIndexRoot(d));
      unders.Add(IfThen(u <> '', u, IfThen(SameText(QfIndexRoot(d), d), '', d)));
    end
    else if McpOpt.Roots <> '' then
    begin
      roots := McpOpt.Roots.Split([';', #10, #13], TStringSplitOptions.ExcludeEmpty);
      for r in roots do
        if Trim(r) <> '' then
        begin
          targets.Add(QfIndexRoot(NormDir(Trim(r))));
          unders.Add(IfThen(u <> '', u, NormDir(Trim(r))));
        end;
    end
    else
      for r in QfDrives do
      begin
        targets.Add(r);
        unders.Add(u);
      end;
    all := nil;
    total := 0;
    for i := 0 to targets.Count - 1 do
    begin
      x := QfGetIndex(targets[i]);
      h := QfSearch([x], q, lim, unders[i], t);
      Inc(total, t);
      for t := 0 to High(h) do
        if Length(all) < lim then
        begin
          SetLength(all, Length(all) + 1);
          all[High(all)] := h[t];
        end;
    end;
    Result := TJSONObject(GetJSON(QfJson(all, total, q)));
    for i := 0 to targets.Count - 1 do
    begin
      x := QfGetIndex(targets[i]);
      Result.Add('index_' + IntToStr(i), x.Root + ' · ' + IntToStr(x.Count) + ' entries · ' + x.Source +
        IfThen(x.Note <> '', ' · ' + x.Note, ''));
    end;
  finally
    targets.Free;
    unders.Free;
  end;
end;

{ USB / thẻ nhớ bị virus shortcut: kiểm tra (chỉ đọc) }
function ToolUsbCheck(Args: TJSONObject): TJSONObject;
var
  r: TUsbResult;
begin
  r := UsbCheck(CheckPath(JStr(Args, 'path')));
  Result := TJSONObject(GetJSON(UsbJson(r)));
  Result.Add('note', 'tFolderAudit is not an antivirus: after fixing, advise the user to scan the drive with Windows Security.');
  Result.Add('how_to_fix', 'usb_fix (needs --mcp-allow-write; 2 steps with a confirm code; reversible – every change is logged)');
end;

function ToolUsbFix(Args: TJSONObject): TJSONObject;
var
  r: TUsbResult;
  p, code, log, err, err2: string;
  quar: Boolean;
  n: Integer;
begin
  NeedWrite('usb_fix');
  p := CheckPath(JStr(Args, 'path'));
  quar := JBool(Args, 'quarantine', True);
  r := UsbCheck(p);
  Result := TJSONObject.Create;
  if not Confirmed(Args, 'usb_fix', p + '|' + BoolToStr(quar, True), code) then
  begin
    Result.Add('plan', Format('Unhide %d hidden folders / files (remove Hidden, System, Read-only attributes)%s on %s. Reversible (log + undo).',
      [r.Hidden, IfThen(quar and (r.Fake > 0), Format(' and move %d fake shortcuts / autorun.inf / scripts into quarantine (not deleted)', [r.Fake]), ''), p]));
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Show this plan to the user. Only if the user explicitly agrees, call usb_fix again with the same arguments and confirm="' + code + '".');
    Exit;
  end;
  n := 0;
  err := '';
  if r.Hidden > 0 then
  begin
    n := UsbUnhide(r, log, err);
    Result.Add('unhidden', n);
    Result.Add('unhide_log', log);
  end;
  if quar and (r.Fake > 0) then
  begin
    n := UsbQuarantine(r, log, err2);
    Result.Add('quarantined', n);
    Result.Add('quarantine_log', log);
    if err = '' then
      err := err2;
  end;
  if err <> '' then
    Result.Add('error', err);
  Result.Add('undo', 'tFolderAudit app › Tools › Recover hidden files (USB) › Undo, or: tfacli --usb-undo <log>');
end;

{ sao lưu quyền (không đổi gì trên thư mục – chỉ ghi tệp sao lưu vào thư mục của tFolderAudit) }
function ToolPermBackup(Args: TJSONObject): TJSONObject;
var
  p, f, err: string;
  n: Integer;
begin
  p := ExcludeTrailingPathDelimiter(CheckPath(JStr(Args, 'path')));
  f := PermBackupDir + FormatDateTime('yyyymmdd-hhnnss', Now) + '_' + SafeFileName(ExtractFileName(p)) + '.tfaacl';
  Result := TJSONObject.Create;
  if not PermBackup(p, f, JBool(Args, 'files', False), False, n, err) then
    raise Bad(err);
  Result.Add('entries', n);
  Result.Add('backup_file', f);
  if err <> '' then
    Result.Add('skipped', err);
end;

function ToolPermFix(Args: TJSONObject): TJSONObject;
var
  p, code, bak, err: string;
  op: TPermFixOp;
  tree: Boolean;
  ch: TPermChangeArray;
  x: tfa_permfix.TPermChange;
  a: TJSONArray;
  o: TJSONObject;
begin
  NeedWrite('perm_fix');
  if not ProAllowed(pfPermFix) then
    raise Bad(ProLockedMsg(pfPermFix));
  p := ExcludeTrailingPathDelimiter(CheckPath(JStr(Args, 'path')));
  if not PermFixOpFromText(JStr(Args, 'operation'), op) then
    raise Bad('operation must be inherit, reset, orphans or takeown');
  tree := JBool(Args, 'tree', False);
  Result := TJSONObject.Create;
  if not Confirmed(Args, 'perm_fix', p + '|' + IntToStr(Ord(op)) + '|' + BoolToStr(tree, True), code) then
  begin
    if not PermFix(p, op, tree, True, ch, bak, err) then
      raise Bad(err);
    a := TJSONArray.Create;
    for x in ch do
    begin
      o := TJSONObject.Create;
      o.Add('path', x.Path);
      o.Add('before', x.Before);
      o.Add('after', x.After);
      a.Add(o);
      if a.Count >= 200 then
        Break;
    end;
    Result.Add('changes', a);
    Result.Add('plan', Format('%s on %s%s: %d items will change. Current permissions are backed up first (undo = restore that backup).',
      [PermFixOpName(op), p, IfThen(tree or (op = pfoReset), ' and all subfolders', ''), Length(ch)]));
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Show this plan to the user. Only if the user explicitly agrees, call perm_fix again with the same arguments and confirm="' + code + '".');
    Exit;
  end;
  if not PermFix(p, op, tree, False, ch, bak, err) then
    raise Bad(err);
  Result.Add('changed', Length(ch));
  Result.Add('backup_file', bak);
  Result.Add('undo', 'tfacli --perm-restore "' + bak + '" --owner --yes');
end;

function ToolQuarantine(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  code, qdir: string;
  g, i, n: Integer;
  bytes: Int64;
  st: TDupActStats;
  arr: TJSONArray;
begin
  NeedWrite('quarantine_duplicates');
  s := GetScan(Args);
  if (s.Dup = nil) or (s.Dup.Opt.Mode <> DM_CONTENT) then
    raise Bad('run the duplicates tool with mode=content on this path first (only byte-identical duplicates can be quarantined)');
  qdir := JStr(Args, 'quarantine_folder');
  if qdir <> '' then
    qdir := CheckPath(qdir)
  else
    // cạnh thư mục đang quét (cùng ổ – dời nhanh; gốc ổ thường không ghi được trên Linux / NAS)
    qdir := IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(s.Path))) + 'tFolderAudit-CachLy';
  // chọn mọi bản thừa (không phải bản giữ lại)
  n := 0;
  bytes := 0;
  arr := TJSONArray.Create;
  for g := 0 to High(s.Dup.Groups) do
    for i := 0 to High(s.Dup.Groups[g].Files) do
      with s.Dup.Groups[g].Files[i] do
      begin
        Mark := (not Keep) and (Status = DS_NONE);
        if Mark then
        begin
          Inc(n);
          Inc(bytes, Size);
          if arr.Count < 20 then
            arr.Add(Path);
        end;
      end;
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('files', n);
  SizeObj(Result, 'size', bytes);
  Result.Add('quarantine_folder', qdir);
  if not Confirmed(Args, 'quarantine_duplicates', s.Path + '|' + LowerCase(qdir), code) then
  begin
    Result.Add('plan', Format('Move %d extra copies (%s) into the quarantine folder. The kept copy of each group stays. ' +
      'Files are re-hashed right before moving; changed or locked files are skipped. Can be undone with undo_quarantine.',
      [n, FmtSize(bytes)]));
    Result.Add('examples', arr);
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Show this plan to the user. Only if the user agrees, call quarantine_duplicates again with the same path and confirm="' + code + '".');
    Exit;
  end;
  arr.Free;
  Result.Delete('examples');
  st := RunDupAction(s.Dup, DA_QUAR, qdir, 0, nil, nil);
  Result.Add('moved', st.Done);
  Result.Add('skipped', st.Skipped);
  SizeObj(Result, 'freed', st.Freed);
  Result.Add('quarantine_folder_used', st.QuarDir);
  Result.Add('log_file', st.LogFile);
  Result.Add('undo', 'call undo_quarantine with log_file="' + st.LogFile + '"');
end;

{ đường dẫn trong nhật ký cách ly phải nằm trong thư mục gốc cho phép (nhật ký có thể bị sửa) }
function McpPathOk(const P: string): Boolean;
begin
  try
    CheckPath(ExtractFileDir(P));
    Result := True;
  except
    Result := False;
  end;
end;

function ToolUndoQuarantine(Args: TJSONObject): TJSONObject;
var
  lf, code: string;
  errs: TStringList;
  n: Integer;
begin
  NeedWrite('undo_quarantine');
  lf := JStr(Args, 'log_file');
  // nhật ký quyết định file nào được chuyển đi đâu → chỉ nhận nhật ký do chính tFolderAudit ghi (dup-log),
  // không nhận tệp bất kỳ (trước đây: tệp trong vùng cho phép – vừa lỏng, vừa chặn nhầm nhật ký thật khi có --mcp-roots)
  if (lf = '') or not FileExists(lf) or not SameP(ExtractFileDir(lf), ExcludeTrailingPathDelimiter(DupLogDir)) then
    raise Bad('log_file must be a file in ' + DupLogDir);
  Result := TJSONObject.Create;
  Result.Add('log_file', lf);
  if not Confirmed(Args, 'undo_quarantine', lf, code) then
  begin
    Result.Add('plan', 'Move every file of this quarantine run back to its original place.');
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Ask the user; if they agree call undo_quarantine again with confirm="' + code + '".');
    Exit;
  end;
  errs := TStringList.Create;
  try
    UndoQuarantine(lf, errs, n, @McpPathOk);
    Result.Add('restored', n);
    if errs.Count > 0 then
      Result.Add('errors', errs.Text);
  finally
    errs.Free;
  end;
end;

function TypeLogDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'type-log';
end;

function ToolFixExt(Args: TJSONObject): TJSONObject;
var
  s: TMcpScan;
  code, nn, src, dst, err, logf: string;
  i, n, ok, fail: Integer;
  arr: TJSONArray;
  it: TJSONObject;
  log: TStringList;
begin
  NeedWrite('fix_extensions');
  s := GetScan(Args);
  if not s.TypesReal then
    raise Bad('run files_by_type with real_type=true on this path first');
  n := 0;
  arr := TJSONArray.Create;
  for i := 0 to High(s.Types) do
    if FtFixedName(s.Types[i]) <> '' then
    begin
      Inc(n);
      if arr.Count < 30 then
      begin
        it := TJSONObject.Create;
        it.Add('from', FtPath(s.Types[i]));
        it.Add('to', FtFixedName(s.Types[i]));
        arr.Add(it);
      end;
    end;
  Result := TJSONObject.Create;
  Result.Add('path', s.Path);
  Result.Add('files', n);
  if not Confirmed(Args, 'fix_extensions', s.Path, code) then
  begin
    Result.Add('plan', Format('Rename %d files to the extension of their real type (rename only, content untouched; ' +
      'disguised programs are never renamed). Logged and reversible with undo_fix_extensions.', [n]));
    Result.Add('renames', arr);
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Show the renames to the user. Only if they agree call fix_extensions again with confirm="' + code + '".');
    Exit;
  end;
  arr.Free;
  ok := 0;
  fail := 0;
  log := TStringList.Create;
  try
    for i := 0 to High(s.Types) do
    begin
      nn := FtFixedName(s.Types[i]);
      if nn = '' then
        Continue;
      src := FtPath(s.Types[i]);
      dst := IncludeTrailingPathDelimiter(s.Types[i].Dir.FullPath) + nn;
      if FileExists(dst) or not MoveOne(src, dst, err) then
      begin
        Inc(fail);
        Continue;
      end;
      log.Add(src + #9 + dst);
      s.Types[i].Dir.Files[s.Types[i].Idx].Name := nn;
      s.Types[i].Ext := FtExtOf(nn);
      s.Types[i].ExtGroup := FtGroupOfExt(s.Types[i].Ext);
      FtJudge(s.Types[i], nn, s.Types[i].Dir.Files[s.Types[i].Idx].Size, 0);
      Inc(ok);
    end;
    logf := '';
    if log.Count > 0 then
    begin
      ForceDirectories(TypeLogDir);
      logf := IncludeTrailingPathDelimiter(TypeLogDir) + FormatDateTime('yyyy-mm-dd_hhnnss', Now) + '.tsv';
      log.SaveToFile(logf);
    end;
  finally
    log.Free;
  end;
  Result.Add('renamed', ok);
  Result.Add('skipped', fail);
  if logf <> '' then
  begin
    Result.Add('log_file', logf);
    Result.Add('undo', 'call undo_fix_extensions with log_file="' + logf + '"');
  end;
end;

function ToolUndoFixExt(Args: TJSONObject): TJSONObject;
var
  lf, code, a, b, err: string;
  log: TStringList;
  i, t, n: Integer;
begin
  NeedWrite('undo_fix_extensions');
  lf := JStr(Args, 'log_file');
  if (lf = '') or not FileExists(lf) or not SameP(ExtractFileDir(lf), ExcludeTrailingPathDelimiter(TypeLogDir)) then
    raise Bad('log_file must be a file in ' + TypeLogDir);
  Result := TJSONObject.Create;
  Result.Add('log_file', lf);
  if not Confirmed(Args, 'undo_fix_extensions', lf, code) then
  begin
    Result.Add('plan', 'Rename every file of this run back to its previous name.');
    Result.Add('confirm_code', code);
    Result.Add('next_step', 'Ask the user; if they agree call undo_fix_extensions again with confirm="' + code + '".');
    Exit;
  end;
  log := TStringList.Create;
  try
    log.LoadFromFile(lf);
    n := 0;
    for i := log.Count - 1 downto 0 do
    begin
      t := Pos(#9, log[i]);
      if t = 0 then
        Continue;
      a := Copy(log[i], 1, t - 1);
      b := Copy(log[i], t + 1, MaxInt);
      if FileExists(b) and not FileExists(a) and MoveOne(b, a, err) then
        Inc(n);
    end;
    RenameFile(lf, ChangeFileExt(lf, '.undone'));
  finally
    log.Free;
  end;
  Result.Add('restored', n);
  McpReset;   // tên file trong lần quét đang giữ đã cũ
end;

{ ---------- danh mục công cụ ---------- }

function Prop(const Typ, Desc: string): TJSONObject;
begin
  Result := TJSONObject.Create(['type', Typ, 'description', Desc]);
end;

function Schema(const Props: array of TJSONObject; const Names: array of string; const Required: array of string): TJSONObject;
var
  p: TJSONObject;
  ra: TJSONArray;
  i: Integer;
begin
  p := TJSONObject.Create;
  for i := 0 to High(Props) do
    p.Add(Names[i], Props[i]);
  Result := TJSONObject.Create(['type', 'object']);
  Result.Add('properties', p);
  ra := TJSONArray.Create;
  for i := 0 to High(Required) do
    ra.Add(Required[i]);
  Result.Add('required', ra);
end;

function PathP: TJSONObject;
begin
  Result := Prop('string', 'Folder to analyse: local path (D:\Data, /srv/share), UNC share (\\server\share) or a configured remote source (ftp://NAME). Scans are cached per session.');
end;

function LimitP: TJSONObject;
begin
  Result := Prop('integer', 'Max rows to return (default 50, max 500).');
end;

function Tool(const Name, Title, Desc: string; Sch: TJSONObject; ReadOnly, Destructive: Boolean): TJSONObject;
var
  ann: TJSONObject;
begin
  Result := TJSONObject.Create(['name', Name, 'title', Title, 'description', Desc]);
  Result.Add('inputSchema', Sch);
  ann := TJSONObject.Create(['title', Title]);
  ann.Add('readOnlyHint', ReadOnly);
  ann.Add('destructiveHint', Destructive);
  ann.Add('idempotentHint', ReadOnly);
  ann.Add('openWorldHint', False);
  Result.Add('annotations', ann);
end;

function ToolsList: TJSONArray;
begin
  Result := TJSONArray.Create;
  Result.Add(Tool('scan', 'Scan folder size',
    'Scan a folder tree (read-only) and return total size, size on disk, file / folder counts and the 10 largest top-level folders. ' +
    'Other tools reuse the cached scan of the same path.',
    Schema([PathP, Prop('string', 'Folder names to skip, separated by ";" (e.g. node_modules;.git)'), Prop('boolean', 'Rescan even if cached')],
      ['path', 'exclude', 'refresh'], ['path']), True, False));
  Result.Add(Tool('top_folders', 'Largest folders',
    'Largest folders under the scanned path (optionally inside a sub-folder), with % of parent, file counts and last modified date.',
    Schema([PathP, Prop('string', 'Sub-folder relative to path (e.g. "Sales\\2025"); empty = path itself'),
      Prop('integer', 'How many levels below the folder to include (1-4, default 1)'), LimitP],
      ['path', 'folder', 'depth', 'limit'], ['path']), True, False));
  Result.Add(Tool('largest_files', 'Largest files', 'Largest files in the scanned path or one of its sub-folders.',
    Schema([PathP, Prop('string', 'Sub-folder relative to path'), LimitP], ['path', 'folder', 'limit'], ['path']), True, False));
  Result.Add(Tool('find_files', 'Find files by criteria',
    'Find files in the scan by criteria (all must match), separated by ";": name=*.pst,*.ost · notname=~$* · ext=mp4,mkv · ' +
    'type=video,image (groups) · path=Sales · size>=1GB · size<10GB · age>=365 (days since modified) · age<=7 · after=2025-01-01 · ' +
    'before=2026-01-01 · attr=H,S · noattr=R (R H S A C E O L). Paged with offset.',
    Schema([PathP, Prop('string', 'Criteria, e.g. "ext=pst,ost; size>=1GB; age>=365"'), LimitP, Prop('integer', 'Skip this many results (paging)')],
      ['path', 'query', 'limit', 'offset'], ['path', 'query']), True, False));
  Result.Add(Tool('files_by_type', 'Files by type',
    'Group files by type: video, image, audio, doc, sheet, slide, pdf, ebook, archive, disk, backup, email, db, exe, script, code, font, design, other. ' +
    'With real_type=true it reads the first 64 KB of each file to detect the real type by content signature and flags renamed files ' +
    '(wrong / no extension), disguised programs (exe named .jpg, double extensions) and content that does not match the extension ' +
    '(damaged or possibly ransomware-encrypted). Also returns image size / date taken / camera and video size / duration.',
    Schema([PathP, Prop('string', 'Groups to include, comma separated (empty = all)'), Prop('boolean', 'Detect the real type by content (slower – reads file headers)'),
      Prop('boolean', 'Only list files with issues (default true when real_type)'), Prop('string', 'Skip files smaller than this, e.g. 1MB'), LimitP],
      ['path', 'groups', 'real_type', 'issues_only', 'min_size', 'limit'], ['path']), True, False));
  Result.Add(Tool('duplicates', 'Find duplicate files',
    'Find duplicates. mode=content: byte-identical files (hash, reads files); mode=name: same name in different folders; ' +
    'mode=similar: similar names ("Report (1)", "report - Copy", "Report final"); mode=series: backup / version series ' +
    '(db_2026-12-01.bak…) with a retention policy and backup health warnings. Returns groups sorted by wasted space.',
    Schema([PathP, Prop('string', 'content (default) · name · similar · series'), Prop('string', 'Minimum file size (default 1MB for content, 0 otherwise)'),
      Prop('string', 'File categories to include: video;image;audio;doc;email;archive;db;software;code;temp;font;other'),
      Prop('integer', 'similar: minimum name similarity 50-100 (default 85)'), Prop('string', 'series: retention policy keep:7 · age:90,3 · 7d,4w,12m,2y'),
      Prop('boolean', 'series: merge series across folders'), LimitP],
      ['path', 'mode', 'min_size', 'types', 'similarity', 'policy', 'across_folders', 'limit'], ['path']), True, False));
  Result.Add(Tool('permissions', 'Folder permissions',
    'Read the permission matrix (NTFS ACL on Windows, POSIX / NFSv4 on Linux) of a folder tree: accounts × folders with rights codes ' +
    '(F, M, RX, R, W), owners, inheritance, nested group members and Active Directory names, plus detected risks.',
    Schema([PathP, Prop('integer', 'Folder levels to read (1-6, default 2)'), Prop('string', 'Only rows whose account / name contains this text'),
      Prop('boolean', 'Include SYSTEM, Administrators, CREATOR OWNER'), Prop('boolean', 'Query Active Directory for names / nested groups (default true)'), LimitP],
      ['path', 'depth', 'account', 'include_admins', 'active_directory', 'limit'], ['path']), True, False));
  Result.Add(Tool('permission_risks', 'Permission risks',
    'Only the risks of the permission matrix: broad groups with write access, direct user permissions, full control for normal accounts, ' +
    'orphaned SIDs, disabled accounts, deny entries, inheritance turned off… with advice.',
    Schema([PathP, Prop('integer', 'Folder levels to read (1-6, default 2)')], ['path', 'depth'], ['path']), True, False));
  Result.Add(Tool('security_scan', 'Security & compliance check',
    'Read-only security check of the scanned tree: ransomware indicators, EFS-encrypted files, CLSID folders, hidden / system files, ' +
    'over-long paths, invalid names, with advice.', Schema([PathP, LimitP], ['path', 'limit'], ['path']), True, False));
  Result.Add(Tool('disk_health', 'Disk health (S.M.A.R.T.)',
    'Read S.M.A.R.T. of every physical disk of this machine (HDD, SATA SSD, NVMe; read-only): status good / caution / bad, ' +
    'a plain-language verdict, findings (reallocated / pending sectors, uncorrectable errors, NVMe critical warnings, temperature), ' +
    'life left %, power-on hours, data written vs. warranty TBW, trend & forecast from history, all attributes. ' +
    'Windows needs administrator rights; Linux / NAS needs smartctl and root.', Schema([], [], []), True, False));
  Result.Add(Tool('recycle_bin', 'Recycle Bin',
    'How much data sits in the Recycle Bin / Trash: size, item count and oldest item per drive and per user, plus the list of the ' +
    'current user''s items (name, original path, deletion date, size). all_users = every account (administrator, PRO); path = a ' +
    'server share (\\srv\share – reads the server''s local Recycle Bin) or a NAS share (#recycle, @Recycle, .recycle – PRO).',
    Schema([Prop('boolean', 'Include the Recycle Bins of all users (needs administrator rights, PRO)'),
      Prop('string', 'Server / NAS share paths, separated by ;'), Prop('boolean', 'Also list item names of other users (privacy – default false)')],
      ['all_users', 'path', 'list_other_users'], []), True, False));
  Result.Add(Tool('empty_recycle_bin', 'Empty Recycle Bin',
    'Permanently delete Recycle Bin items (2 steps: the first call returns a plan + confirm code – ask the user; the second call with ' +
    'confirm deletes). older_than_days (PRO) keeps recently deleted items. Cannot be undone; every deletion is logged. Needs --mcp-allow-write.',
    Schema([Prop('integer', 'Only items deleted more than N days ago (0 = all, PRO for > 0)'), Prop('string', 'Only this drive, e.g. D:'),
      Prop('boolean', 'All users (administrator, PRO)'), Prop('string', 'Server / NAS share paths, separated by ;'),
      Prop('string', 'Confirm code from the first call')], ['older_than_days', 'drive', 'all_users', 'path', 'confirm'], []), False, True));
  Result.Add(Tool('access_check', 'Access check (why is access denied?)',
    'Effective access of an account (user or group) on a folder: share permissions + NTFS + all nested AD groups + Deny entries + ' +
    'inheritance, which layer blocks it, which entries cause it (and where they are inherited from), and advice. Read-only.',
    Schema([PathP, Prop('string', 'Account: DOMAIN\user, user@domain, user or group name')], ['path', 'account'], ['path', 'account']), True, False));
  Result.Add(Tool('recent_growth', 'Recent growth (who filled the drive?)',
    'Files created / grown in the last N hours on a drive or folder, grouped by owner and folder, plus the largest files. Windows NTFS + ' +
    'administrator reads the USN change journal (seconds, no rescan); otherwise walks folders by modified time.',
    Schema([PathP, Prop('integer', 'Hours back (default 24; 168 = 7 days)'), LimitP], ['path', 'hours', 'limit'], ['path']), True, False));
  Result.Add(Tool('temp_access_list', 'Temporary access list',
    'Time-limited permissions granted with tFolderAudit: folder, account, access, expiry, state, who granted it and why.',
    Schema([], [], []), True, False));
  Result.Add(Tool('access_review', 'Access review campaigns',
    'Periodic user access review (ISO 27001 A.5.18): who has access to each data group folder, the reviewer decision (keep / revoke) ' +
    'and whether revocation was applied. Lists campaign ids; returns the latest campaign or the one given by id.',
    Schema([Prop('string', 'Campaign id (default: latest)')], ['id'], []), True, False));
  Result.Add(Tool('ransomware_canaries', 'Ransomware canary files',
    'Decoy files placed in shared folders to detect ransomware early: state of each canary (armed / tripped, event, time). ' +
    'check=true (default) verifies them now and reports newly tripped ones.',
    Schema([Prop('boolean', 'Verify the canary files now (default true)')], ['check'], []), True, False));
  Result.Add(Tool('grant_access', 'Grant folder access',
    'Grant READ or MODIFY permission on a folder to an account (user or group). days > 0 = temporary access, revoked automatically when ' +
    'it expires (PRO). 2 steps: the first call returns a plan + confirm code – ask the user. Needs --mcp-allow-write.',
    Schema([PathP, Prop('string', 'Account (user or group)'), Prop('string', 'read · modify'), Prop('integer', 'Days until automatic revoke (0 = permanent)'),
      Prop('string', 'Reason (logged)'), Prop('string', 'Confirm code from the first call')],
      ['path', 'account', 'access', 'days', 'reason', 'confirm'], ['path', 'account', 'access']), False, True));
  Result.Add(Tool('quick_find', 'Quick file search by name',
    'Find files / folders by name on whole drives in milliseconds, without a scan (Windows NTFS + administrator: reads the MFT / USN ' +
    'journal; otherwise walks folders once and keeps an in-memory index). Query syntax: words (all must match, case- and accent-' +
    'insensitive) · "exact phrase" · *.bak (wildcards) · ext:pdf,docx · path:Accounting · folder: / file: · size:>1gb · ' +
    'modified:>2026-01-01 · !word (exclude). Returns path, size, modified time.',
    Schema([Prop('string', 'Search query, e.g. "contract ext:pdf" or "*.bak size:>1gb"'), Prop('string', 'Only this drive / folder to index, e.g. D: (default: all fixed drives)'),
      Prop('string', 'Only results under this folder'), LimitP], ['query', 'drive', 'under', 'limit'], ['query']), True, False));
  Result.Add(Tool('usb_check', 'Check USB for hidden files / shortcut virus',
    'Read-only check of a USB stick / memory card / folder for the "shortcut virus" damage: folders and files set Hidden + System, ' +
    'fake shortcuts (.lnk named like a hidden folder or running cmd / wscript / rundll32 / powershell / scripts), autorun.inf, ' +
    'scripts at the drive root. Not an antivirus.', Schema([PathP], ['path'], ['path']), True, False));
  Result.Add(Tool('usb_fix', 'Recover hidden files on USB',
    'Unhide hidden folders / files (remove Hidden, System, Read-only) and move fake shortcuts / autorun.inf / scripts into quarantine ' +
    '(never deleted; reversible – logged). 2 steps: the first call returns a plan + confirm code – ask the user. Needs --mcp-allow-write.',
    Schema([PathP, Prop('boolean', 'Also quarantine fake shortcuts / autorun.inf / scripts (default true)'),
      Prop('string', 'Confirm code from the first call')], ['path', 'quarantine', 'confirm'], ['path']), False, True));
  Result.Add(Tool('perm_backup', 'Back up folder permissions (ACL)',
    'Save owner + permissions (NTFS ACL / POSIX ACL) of a folder tree into a backup file in tFolderAudit''s folder ' +
    '(.tfaacl + .icacls – restorable with icacls). Does not change anything on the folder.',
    Schema([PathP, Prop('boolean', 'Include files too (slower; folders are usually enough)')], ['path', 'files'], ['path']), False, False));
  Result.Add(Tool('perm_fix', 'Repair folder permissions (NTFS)',
    'Windows: inherit = re-enable inheritance · reset = subfolders & files keep only inherited permissions (icacls /reset /t) · ' +
    'orphans = remove unknown (deleted) accounts · takeown = owner Administrators + Full control for Administrators. Always backs up first. ' +
    '2 steps: the first call returns the planned changes + confirm code – ask the user. PRO; needs --mcp-allow-write.',
    Schema([PathP, Prop('string', 'inherit · reset · orphans · takeown'), Prop('boolean', 'Whole tree (all subfolders)'),
      Prop('string', 'Confirm code from the first call')], ['path', 'operation', 'tree', 'confirm'], ['path', 'operation']), False, True));
  Result.Add(Tool('compare_previous', 'Compare with previous scan',
    'Compare the current scan with the last saved scan of the same folder: total change and the folders that grew / shrank most.',
    Schema([PathP, LimitP], ['path', 'limit'], ['path']), True, False));
  Result.Add(Tool('growth_trend', 'Growth trend & disk-full forecast',
    'Growth rate per day / month from saved scan history and a forecast of when the disk will be full.',
    Schema([PathP], ['path'], ['path']), True, False));
  Result.Add(Tool('export_report', 'Export report',
    'Write the standard tFolderAudit report (HTML, PDF or CSV) of the scanned path. Default location: the MCP reports folder of tFolderAudit.',
    Schema([PathP, Prop('string', 'html (default) · pdf · csv'), Prop('string', 'Output file name (written into the MCP reports folder unless --mcp-allow-write)')],
      ['path', 'format', 'file'], ['path']), False, False));
  if McpOpt.AllowWrite then
  begin
    Result.Add(Tool('quarantine_duplicates', 'Quarantine duplicate copies',
      'Move the extra copies found by duplicates(mode=content) into a quarantine folder (reversible). Two steps: call without "confirm" ' +
      'to get the plan and a confirmation code, show it to the user, and only after the user agrees call again with confirm=<code>.',
      Schema([PathP, Prop('string', 'Quarantine folder (default: next to the scanned folder)'), Prop('string', 'Confirmation code from the first call')],
        ['path', 'quarantine_folder', 'confirm'], ['path']), False, True));
    Result.Add(Tool('undo_quarantine', 'Undo a quarantine',
      'Move files of one quarantine run back (log_file from quarantine_duplicates). Two steps with confirm like quarantine_duplicates.',
      Schema([Prop('string', 'Quarantine log file'), Prop('string', 'Confirmation code from the first call')], ['log_file', 'confirm'], ['log_file']), False, True));
    Result.Add(Tool('fix_extensions', 'Fix wrong file extensions',
      'Rename files flagged "wrong extension" / "no extension" by files_by_type(real_type=true) to the extension of their real type ' +
      '(never to a program extension). Two steps with confirm. Reversible with undo_fix_extensions.',
      Schema([PathP, Prop('string', 'Confirmation code from the first call')], ['path', 'confirm'], ['path']), False, True));
    Result.Add(Tool('undo_fix_extensions', 'Undo extension fixes',
      'Rename the files of one fix_extensions run back (log_file). Two steps with confirm.',
      Schema([Prop('string', 'Log file returned by fix_extensions'), Prop('string', 'Confirmation code from the first call')], ['log_file', 'confirm'], ['log_file']), False, True));
  end;
end;

function CallTool(const Name: string; Args: TJSONObject): TJSONObject;
begin
  case Name of
    'scan': Result := ToolScan(Args);
    'top_folders': Result := ToolTopFolders(Args);
    'largest_files': Result := ToolLargestFiles(Args);
    'find_files': Result := ToolFind(Args);
    'files_by_type': Result := ToolByType(Args);
    'duplicates': Result := ToolDuplicates(Args);
    'permissions': Result := ToolPermissions(Args, False);
    'permission_risks': Result := ToolPermissions(Args, True);
    'security_scan': Result := ToolSecurity(Args);
    'disk_health': Result := ToolDiskHealth(Args);
    'recycle_bin': Result := ToolRecycleBin(Args);
    'empty_recycle_bin': Result := ToolEmptyRecycleBin(Args);
    'quick_find': Result := ToolQuickFind(Args);
    'access_check': Result := ToolAccessCheck(Args);
    'recent_growth': Result := ToolRecentGrowth(Args);
    'temp_access_list': Result := ToolTempAccessList(Args);
    'access_review': Result := ToolAccessReview(Args);
    'ransomware_canaries': Result := ToolCanary(Args);
    'grant_access': Result := ToolGrantAccess(Args);
    'usb_check': Result := ToolUsbCheck(Args);
    'usb_fix': Result := ToolUsbFix(Args);
    'perm_backup': Result := ToolPermBackup(Args);
    'perm_fix': Result := ToolPermFix(Args);
    'compare_previous': Result := ToolCompare(Args);
    'growth_trend': Result := ToolTrend(Args);
    'export_report': Result := ToolExport(Args);
    'quarantine_duplicates': Result := ToolQuarantine(Args);
    'undo_quarantine': Result := ToolUndoQuarantine(Args);
    'fix_extensions': Result := ToolFixExt(Args);
    'undo_fix_extensions': Result := ToolUndoFixExt(Args);
  else
    raise EMcpError.CreateCode(-32602, 'unknown tool: ' + Name);
  end;
end;

{ ---------- tài nguyên & mẫu lệnh ---------- }

function ResourcesList: TJSONArray;
var
  i: Integer;
  s: TMcpScan;
begin
  Result := TJSONArray.Create;
  Result.Add(TJSONObject.Create(['uri', 'tfa://session', 'name', 'session', 'title', 'Folders scanned in this session',
    'mimeType', 'application/json']));
  Result.Add(TJSONObject.Create(['uri', 'tfa://guide/cli', 'name', 'cli-guide', 'title', 'tFolderAudit command-line guide',
    'mimeType', 'text/markdown']));
  Result.Add(TJSONObject.Create(['uri', 'tfa://guide/query', 'name', 'find-syntax', 'title', 'find_files criteria syntax',
    'mimeType', 'text/plain']));
  for i := 0 to Srv.Scans.Count - 1 do
  begin
    s := TMcpScan(Srv.Scans.Objects[i]);
    Result.Add(TJSONObject.Create(['uri', 'tfa://scan/' + IntToStr(i), 'name', 'scan-' + IntToStr(i), 'title', 'Scan: ' + s.Path,
      'mimeType', 'application/json']));
  end;
end;

function GuideText(const Name: string): string;
var
  dirs: array[0..2] of string;
  d: string;
begin
  Result := '';
  dirs[0] := ExtractFilePath(ParamStr(0));
  dirs[1] := ExtractFilePath(ParamStr(0)) + '..' + PathDelim + 'docs' + PathDelim;
  dirs[2] := '/usr/share/doc/tfolderaudit/';
  for d in dirs do
    if FileExists(d + Name) then
      with TStringList.Create do
      try
        LoadFromFile(d + Name);
        Exit(Text);
      finally
        Free;
      end;
  Result := 'Guide not found next to the program. Online: https://tinsoftware.net/app/tfolderaudit';
end;

function ReadResource(const Uri: string): TJSONObject;
var
  txt, mime: string;
  arr: TJSONArray;
  i: Integer;
  s: TMcpScan;
  o, a: TJSONObject;
  c: TJSONArray;
begin
  mime := 'application/json';
  if Uri = 'tfa://session' then
  begin
    arr := TJSONArray.Create;
    for i := 0 to Srv.Scans.Count - 1 do
    begin
      s := TMcpScan(Srv.Scans.Objects[i]);
      o := TJSONObject.Create(['path', s.Path, 'scanned_at', Iso(s.Info.ScanEnd)]);
      SizeObj(o, 'size', s.Root.TotalSize);
      o.Add('files', s.Root.TotalFiles);
      arr.Add(o);
    end;
    txt := arr.AsJSON;
    arr.Free;
  end
  else if Uri = 'tfa://guide/cli' then
  begin
    txt := GuideText('cli-guide.md');
    mime := 'text/markdown';
  end
  else if Uri = 'tfa://guide/query' then
  begin
    txt := 'name=*.pst,*.ost ; notname=~$* ; ext=mp4,mkv ; type=video,image ; path=Sales ; size>=1GB ; size<10GB ; ' +
      'age>=365 ; age<=7 ; after=2025-01-01 ; before=2026-01-01 ; attr=H,S ; noattr=R (R H S A C E O L) – all must match.';
    mime := 'text/plain';
  end
  else if Copy(Uri, 1, 11) = 'tfa://scan/' then
  begin
    i := StrToIntDef(Copy(Uri, 12, 9), -1);
    if (i < 0) or (i >= Srv.Scans.Count) then
      raise EMcpError.CreateCode(-32002, 'resource not found');
    s := TMcpScan(Srv.Scans.Objects[i]);
    a := TJSONObject.Create(['path', s.Path]);
    try
      o := ToolScan(a);
    finally
      a.Free;
    end;
    txt := o.AsJSON;
    o.Free;
  end
  else
    raise EMcpError.CreateCode(-32002, 'resource not found: ' + Uri);
  Result := TJSONObject.Create;
  c := TJSONArray.Create;
  c.Add(TJSONObject.Create(['uri', Uri, 'mimeType', mime, 'text', txt]));
  Result.Add('contents', c);
end;

function PromptsList: TJSONArray;

  function P(const Name, Title, Desc: string): TJSONObject;
  var
    a: TJSONArray;
  begin
    Result := TJSONObject.Create(['name', Name, 'title', Title, 'description', Desc]);
    a := TJSONArray.Create;
    a.Add(TJSONObject.Create(['name', 'path', 'description', 'Folder / share to audit', 'required', True]));
    a.Add(TJSONObject.Create(['name', 'language', 'description', 'Report language (default: Vietnamese)', 'required', False]));
    Result.Add('arguments', a);
  end;

begin
  Result := TJSONArray.Create;
  Result.Add(P('storage_audit', 'Storage audit report', 'Where the space goes, what can be cleaned up, growth and forecast – as a report for management.'));
  Result.Add(P('permission_review', 'Permission review', 'Who can access what, risky permissions and recommended fixes before an audit.'));
  Result.Add(P('cleanup_plan', 'Clean-up plan', 'Duplicates, old / large files, backup series beyond policy – a safe step-by-step clean-up plan.'));
  Result.Add(P('backup_health', 'Backup health check', 'Check backup / version series: stale backups, missing copies, unusually small copies.'));
  Result.Add(P('security_check', 'Security check', 'Disguised / renamed files, ransomware indicators, risky permissions.'));
end;

function GetPrompt(const Name: string; Args: TJSONObject): TJSONObject;
var
  path, lang, txt: string;
  msgs: TJSONArray;
  m: TJSONObject;
begin
  path := JStr(Args, 'path');
  lang := JStr(Args, 'language', 'Vietnamese');
  if path = '' then
    raise Bad('argument "path" is required');
  case Name of
    'storage_audit':
      txt := 'Audit the storage of "' + path + '" with the tFolderAudit tools: scan, top_folders (depth 2), largest_files, ' +
        'files_by_type, duplicates (mode=content), compare_previous and growth_trend. Then write a concise report for management: ' +
        'total / used space, biggest folders and why, what can be cleaned up and how much space that frees, growth and when the disk ' +
        'will be full, and 3-5 prioritised recommendations. Offer to export_report as PDF.';
    'permission_review':
      txt := 'Review the permissions of "' + path + '" with the tFolderAudit tools permissions (depth 2-3) and permission_risks. ' +
        'Summarise who has write / full control where, list every high and medium risk with the affected folder and account, ' +
        'and give concrete fixes (group-based access, remove direct user grants, least privilege). Do not change anything.';
    'cleanup_plan':
      txt := 'Build a safe clean-up plan for "' + path + '": use scan, duplicates (mode=content, then mode=series), ' +
        'find_files ("age>=730; size>=100MB") and files_by_type. Group candidates by risk, estimate the space each step frees, ' +
        'and mark what needs an owner''s approval. Never delete anything; if write tools are available, only propose them.';
    'backup_health':
      txt := 'Check the backups in "' + path + '" with duplicates(mode=series, policy=7d,4w,12m,2y). Report each series: newest copy, ' +
        'interval, health warnings (stopped, missing, unusually small), copies outside the policy and space that can be freed.';
    'security_check':
      txt := 'Run a security check of "' + path + '": security_scan, files_by_type(real_type=true, issues_only=true) and ' +
        'permission_risks. Highlight disguised programs, content mismatches that may indicate ransomware, and risky permissions, ' +
        'with the next steps for an IT admin.';
  else
    raise EMcpError.CreateCode(-32602, 'unknown prompt: ' + Name);
  end;
  txt := txt + ' Answer in ' + lang + '.';
  Result := TJSONObject.Create(['description', Name]);
  msgs := TJSONArray.Create;
  m := TJSONObject.Create(['role', 'user']);
  m.Add('content', TJSONObject.Create(['type', 'text', 'text', txt]));
  msgs.Add(m);
  Result.Add('messages', msgs);
end;

{ ---------- JSON-RPC ---------- }

function ErrObj(Id: TJSONData; Code: Integer; const Msg: string): TJSONObject;
begin
  Result := TJSONObject.Create(['jsonrpc', '2.0']);
  if Id <> nil then
    Result.Add('id', Id.Clone)
  else
    Result.Add('id', TJSONNull.Create);
  Result.Add('error', TJSONObject.Create(['code', Code, 'message', Msg]));
end;

function TMcpServer.Dispatch(Req: TJSONObject): TJSONData;
var
  id, prm: TJSONData;
  method, ver, name, argsTxt: string;
  params, args, res, sc, meta: TJSONObject;
  content: TJSONArray;
  out1: TJSONObject;
begin
  Result := nil;
  id := Req.Find('id');
  method := JStr(Req, 'method');
  prm := Req.Find('params');
  params := nil;
  if (prm <> nil) and (prm.JSONType = jtObject) then
    params := TJSONObject(prm);
  if id = nil then
    Exit;   // thông báo (notifications/initialized, cancelled…) – không trả lời
  res := nil;
  try
    case method of
      'initialize':
        begin
          ver := JStr(params, 'protocolVersion');
          if AnsiIndexStr(ver, PROTO_VERSIONS) < 0 then
            ver := PROTO_VERSIONS[0];
          res := TJSONObject.Create(['protocolVersion', ver]);
          res.Add('capabilities', TJSONObject.Create(['tools', TJSONObject.Create(['listChanged', False]),
            'resources', TJSONObject.Create(['listChanged', False, 'subscribe', False]),
            'prompts', TJSONObject.Create(['listChanged', False]), 'logging', TJSONObject.Create]));
          res.Add('serverInfo', TJSONObject.Create(['name', 'tfolderaudit', 'title', 'tFolderAudit', 'version', AppVersion]));
          res.Add('instructions', 'tFolderAudit: folder size, files, duplicates, file types, permissions and security of Windows / Linux ' +
            'folders and shares. Start with scan (cached per session), then use the other tools on the same path. Tools are read-only' +
            IfThen(McpOpt.AllowWrite, '; write tools always need a confirmation code that the user must approve.', '.') +
            IfThen(ProAllowed(pfMcp), '', ' NOTE: MCP is a tFolderAudit PRO feature and is currently locked – tools will return an activation message.'));
        end;
      'ping':
        res := TJSONObject.Create;
      'tools/list':
        begin
          res := TJSONObject.Create;
          res.Add('tools', ToolsList);
        end;
      'tools/call':
        begin
          name := JStr(params, 'name');
          args := nil;
          if (params <> nil) and (params.Find('arguments') is TJSONObject) then
            args := TJSONObject(params.Find('arguments'));
          argsTxt := '';
          if args <> nil then
            argsTxt := args.AsJSON;
          ProgressToken := nil;
          if (params <> nil) and (params.Find('_meta') is TJSONObject) then
          begin
            meta := TJSONObject(params.Find('_meta'));
            ProgressToken := meta.Find('progressToken');
          end;
          res := TJSONObject.Create;
          content := TJSONArray.Create;
          if not ProAllowed(pfMcp) then
          begin
            content.Add(TJSONObject.Create(['type', 'text', 'text', ProLockedMsg(pfMcp)]));
            res.Add('content', content);
            res.Add('isError', True);
            McpLog(name, argsTxt, 'locked');
          end
          else
            try
              if args = nil then
                args := TJSONObject.Create
              else
                args := TJSONObject(args.Clone);
              try
                sc := CallTool(name, args);
              finally
                args.Free;
              end;
              content.Add(TJSONObject.Create(['type', 'text', 'text', sc.AsJSON]));
              res.Add('content', content);
              res.Add('structuredContent', sc);
              res.Add('isError', False);
              McpLog(name, argsTxt, 'ok');
            except
              on E: EMcpError do
              begin
                // lỗi đầu vào / phạm vi: trả như kết quả lỗi để AI tự sửa tham số
                content.Add(TJSONObject.Create(['type', 'text', 'text', E.Message]));
                res.Add('content', content);
                res.Add('isError', True);
                McpLog(name, argsTxt, 'error: ' + E.Message);
              end;
              on E: Exception do
              begin
                content.Add(TJSONObject.Create(['type', 'text', 'text', 'tFolderAudit error: ' + E.Message]));
                res.Add('content', content);
                res.Add('isError', True);
                McpLog(name, argsTxt, 'error: ' + E.Message);
              end;
            end;
          ProgressToken := nil;
        end;
      'resources/list':
        begin
          res := TJSONObject.Create;
          res.Add('resources', ResourcesList);
        end;
      'resources/templates/list':
        begin
          res := TJSONObject.Create;
          res.Add('resourceTemplates', TJSONArray.Create);
        end;
      'resources/read':
        res := ReadResource(JStr(params, 'uri'));
      'prompts/list':
        begin
          res := TJSONObject.Create;
          res.Add('prompts', PromptsList);
        end;
      'prompts/get':
        begin
          args := nil;
          if (params <> nil) and (params.Find('arguments') is TJSONObject) then
            args := TJSONObject(params.Find('arguments'));
          res := GetPrompt(JStr(params, 'name'), args);
        end;
      'logging/setLevel', 'completion/complete':
        res := TJSONObject.Create;
    else
      Exit(ErrObj(id, -32601, 'method not found: ' + method));
    end;
  except
    on E: EMcpError do
    begin
      FreeAndNil(res);
      Exit(ErrObj(id, E.Code, E.Message));
    end;
    on E: Exception do
    begin
      FreeAndNil(res);
      Exit(ErrObj(id, -32603, E.Message));
    end;
  end;
  out1 := TJSONObject.Create(['jsonrpc', '2.0']);
  out1.Add('id', id.Clone);
  out1.Add('result', res);
  Result := out1;
end;

function McpHandle(const Body: string): string;
var
  d, r: TJSONData;
  arr: TJSONArray;
  i: Integer;
begin
  Result := '';
  if Trim(Body) = '' then
    Exit;
  SrvLock.Acquire;
  try
    if Srv = nil then
    begin
      Srv := TMcpServer.Create;
      Randomize;
    end;
    try
      d := GetJSON(Body);
    except
      on E: Exception do
      begin
        r := ErrObj(nil, -32700, 'parse error: ' + E.Message);
        Result := r.AsJSON;
        r.Free;
        Exit;
      end;
    end;
    try
      if d is TJSONArray then
      begin
        arr := TJSONArray.Create;
        try
          for i := 0 to TJSONArray(d).Count - 1 do
            if TJSONArray(d).Items[i] is TJSONObject then
            begin
              r := Srv.Dispatch(TJSONObject(TJSONArray(d).Items[i]));
              if r <> nil then
                arr.Add(r);
            end;
          if arr.Count > 0 then
            Result := arr.AsJSON;
        finally
          arr.Free;
        end;
      end
      else if d is TJSONObject then
      begin
        r := Srv.Dispatch(TJSONObject(d));
        if r <> nil then
        begin
          Result := r.AsJSON;
          r.Free;
        end;
      end
      else
      begin
        r := ErrObj(nil, -32600, 'invalid request');
        Result := r.AsJSON;
        r.Free;
      end;
    finally
      d.Free;
    end;
  finally
    SrvLock.Release;
  end;
end;

procedure McpReset;
begin
  if SrvLock = nil then
    Exit;
  SrvLock.Acquire;
  try
    if Srv <> nil then
      Srv.Scans.Clear;
  finally
    SrvLock.Release;
  end;
end;

{ ---------- stdio ---------- }

type
  TStdio = class
    Outp: THandleStream;
    procedure Send(const Json: string);
  end;

procedure TStdio.Send(const Json: string);
var
  s: RawByteString;
begin
  s := Json + #10;
  Outp.WriteBuffer(s[1], Length(s));
end;

function McpRunStdio: Integer;
var
  inp: THandleStream;
  io: TStdio;
  buf: array[0..65535] of Byte;
  pending: RawByteString;
  n, p: Integer;
  line, resp: string;
begin
  Result := 0;
  McpOpt.Transport := 'stdio';
  {$IFDEF WINDOWS}
  // bản giao diện (tFolderAudit.exe --mcp) cũng chạy được: lấy thẳng ống stdin / stdout do trợ lý AI mở
  StdInputHandle := GetStdHandle(STD_INPUT_HANDLE);
  StdOutputHandle := GetStdHandle(STD_OUTPUT_HANDLE);
  {$ENDIF}
  inp := THandleStream.Create(StdInputHandle);
  io := TStdio.Create;
  io.Outp := THandleStream.Create(StdOutputHandle);
  McpNotify := @io.Send;
  pending := '';
  try
    repeat
      n := inp.Read(buf, SizeOf(buf));
      if n <= 0 then
        Break;
      SetLength(line, n);
      Move(buf[0], line[1], n);
      pending := pending + line;
      repeat
        p := Pos(#10, pending);
        if p = 0 then
          Break;
        line := TrimRight(Copy(pending, 1, p - 1));
        Delete(pending, 1, p);
        if line = '' then
          Continue;
        resp := McpHandle(line);
        if resp <> '' then
          io.Send(resp);
      until False;
    until False;
    if Trim(pending) <> '' then
    begin
      resp := McpHandle(pending);
      if resp <> '' then
        io.Send(resp);
    end;
  finally
    McpNotify := nil;
    io.Outp.Free;
    io.Free;
    inp.Free;
  end;
end;

function McpConfigSnippet(const Exe: string): string;
var
  o, s, srv: TJSONObject;
  a: TJSONArray;
begin
  a := TJSONArray.Create;
  a.Add('--mcp');
  srv := TJSONObject.Create(['command', Exe]);
  srv.Add('args', a);
  s := TJSONObject.Create;
  s.Add('tfolderaudit', srv);
  o := TJSONObject.Create;
  o.Add('mcpServers', s);
  try
    Result := o.FormatJSON;
  finally
    o.Free;
  end;
end;

initialization
  SrvLock := TCriticalSection.Create;
  McpOpt.Transport := 'stdio';

finalization
  FreeAndNil(Srv);
  FreeAndNil(SrvLock);
end.
