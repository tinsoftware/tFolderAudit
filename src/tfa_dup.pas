{ tFolderAudit – TrungLap: tìm file trùng lặp (trùng chính xác – cùng nội dung từng byte).
  Lọc 3 tầng để đọc đĩa ít nhất:
    1. cùng kích thước (lấy từ lần quét – chưa đọc gì),
    2. mã băm một phần (64 KB đầu + giữa + cuối),
    3. mã băm toàn bộ xxHash64 (có bộ nhớ đệm theo đường dẫn + kích thước + ngày sửa).
  Hard link (cùng File ID) là MỘT file – không tính trùng. File chỉ có trên mây (OneDrive / SharePoint chưa tải về –
  cờ offline / recall) bỏ qua để không kéo dữ liệu về. File hệ thống bỏ qua.
  Unit này CHỈ ĐỌC; xử lý file (cách ly, Thùng rác, hard link, xoá) ở tfa_dupact. }
unit tfa_dup;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$Q-}{$R-}

interface

uses
  Classes, SysUtils, contnrs, tfa_model, tfa_report;

const
  // quy tắc chọn bản giữ lại
  KEEP_OLDEST = 0;   // ngày sửa cũ nhất – thường là bản gốc
  KEEP_NEWEST = 1;
  KEEP_SHORT = 2;    // đường dẫn ngắn nhất
  KEEP_PREFER = 3;   // nằm trong thư mục ưu tiên (không có thì cũ nhất)

  // trạng thái từng file sau khi xử lý
  DS_NONE = 0;
  DS_QUAR = 1;       // đã dời vào thư mục cách ly
  DS_RECYCLE = 2;    // đã chuyển vào Thùng rác
  DS_LINK = 3;       // đã thay bằng hard link
  DS_DELETE = 4;     // đã xoá vĩnh viễn
  DS_GONE = 5;       // không còn (đã xoá / dời ở thẻ khác)
  DS_ERROR = 9;      // xử lý lỗi / bỏ qua (Note ghi lý do)

  FILE_ATTRIBUTE_SYSTEM_ = $4;
  FILE_ATTRIBUTE_REPARSE_ = $400;
  FILE_ATTRIBUTE_OFFLINE_ = $1000;
  FILE_ATTRIBUTE_RECALL_ON_OPEN_ = $40000;
  FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS_ = $400000;

  // kiểu tìm (tfa_dupname – theo tên, không đọc nội dung)
  DM_CONTENT = 0;    // trùng nội dung (xxHash64)
  DM_NAME = 1;       // trùng tên, khác thư mục
  DM_SIMILAR = 2;    // tên gần giống
  DM_SERIES = 3;     // chuỗi bản sao lưu / phiên bản

  // chính sách giữ lại chuỗi sao lưu
  RET_KEEPN = 0;     // N bản mới nhất
  RET_AGE = 1;       // bản trong N ngày (tối thiểu M bản)
  RET_GFS = 2;       // ông – cha – con: ngày / tuần / tháng / năm

  // sắp xếp nhóm
  DSORT_WASTE = 0; DSORT_NAME = 1; DSORT_SIZE = 2; DSORT_DATE = 3; DSORT_COUNT = 4; DSORT_PATH = 5;

type
  TSeriesPolicy = record
    Mode, KeepN, AgeDays, MinKeep, Daily, Weekly, Monthly, Yearly: Integer;
  end;

  TDupCatDef = record
    Key: string;     // khoá dòng lệnh / cài đặt
    Cat: string;     // tên loại trong tfa_report (FileCategory, chưa dịch)
  end;

const
  DUP_CATS: array[0..11] of TDupCatDef = (
    (Key: 'video'; Cat: 'Video'), (Key: 'image'; Cat: 'Ảnh'), (Key: 'audio'; Cat: 'Âm thanh'),
    (Key: 'doc'; Cat: 'Tài liệu'), (Key: 'email'; Cat: 'Email'), (Key: 'archive'; Cat: 'Nén & sao lưu'),
    (Key: 'db'; Cat: 'Cơ sở dữ liệu'), (Key: 'software'; Cat: 'Phần mềm'), (Key: 'code'; Cat: 'Mã nguồn'),
    (Key: 'temp'; Cat: 'Tạm & nhật ký'), (Key: 'font'; Cat: 'Font'), (Key: 'other'; Cat: 'Khác'));

type
  TDupOptions = record
    MinSize: Int64;
    Cats: string;        // khoá loại file ngăn cách ";" (rỗng = tất cả)
    Keep: Integer;
    PreferDir: string;
    UseCache: Boolean;
    Mode: Integer;            // DM_*
    MinSim: Integer;          // DM_SIMILAR: % giống tối thiểu (mặc định 85)
    Series: TSeriesPolicy;    // DM_SERIES
    SeriesAcrossDirs: Boolean; // gộp chuỗi ở nhiều thư mục (mặc định: mỗi thư mục một chuỗi)
  end;

  TDupFile = record
    Dir: TDirNode;       // để cập nhật mô hình sau khi xử lý (nil ở dòng lệnh không cần)
    Idx: Integer;
    Path: string;
    Size: Int64;
    MTime: TDateTime;
    Attr: LongWord;
    UnitIdx: Integer;    // chỉ số trong TDupResult.Units, -1 = không thuộc nhóm dữ liệu nào
    Keep: Boolean;       // bản giữ lại
    Mark: Boolean;       // chọn để xử lý (bản thừa)
    Status: Integer;     // DS_*
    Note: string;
    Stamp: TDateTime;    // DM_SERIES: mốc thời gian (trong tên, không có thì ngày sửa)
    StampFromName: Boolean;
    Ver: Int64;          // DM_SERIES: số phiên bản trong tên (-1 = không có)
  end;
  TDupFileArray = array of TDupFile;

  TDupGroup = record
    Hash: QWord;
    Size: Int64;
    Cat: string;
    Files: TDupFileArray;
    Reparse: Boolean;    // có file reparse (ổ bật Data Deduplication…) – dung lượng thật có thể đã được khử
    CrossUnit: Boolean;  // nằm ở nhiều nhóm dữ liệu
    Kind: Integer;       // DM_* – nhóm theo tên (Kind > 0) không chắc trùng nội dung
    Key: string;         // tên chung / tên chuẩn hoá / gốc chuỗi
    Score: Integer;      // DM_SIMILAR: % giống thấp nhất trong nhóm
    SameSize: Boolean;   // mọi file cùng cỡ (nhóm theo tên – dấu hiệu trùng thật)
    Health: string;      // DM_SERIES: cảnh báo sức khoẻ chuỗi ('' = ổn)
  end;
  TDupGroupArray = array of TDupGroup;

  TDupStat = record
    Name: string;
    Groups, Files: Integer;
    Wasted: Int64;
  end;
  TDupStatArray = array of TDupStat;

  TDupProgress = procedure(Stage: Integer; Done, Total, Bytes: Int64) of object;

  { TDupResult }

  TDupResult = class
  public
    Root: string;
    Opt: TDupOptions;
    Units: array of string;      // tên hiển thị nhóm dữ liệu
    Groups: TDupGroupArray;
    Considered: Int64;           // số file ≥ cỡ tối thiểu, đúng loại
    ConsideredBytes: Int64;
    Candidates: Int64;           // số file có cùng kích thước với file khác
    BytesRead: Int64;
    SkipCloud, SkipSystem, HardLinks, ReadErrors, CacheHits: Integer;
    Ignored: Integer;            // nhóm đã đánh dấu "Không phải trùng" – không hiện
    Partial: Boolean;
    ElapsedMs: Int64;
    When: TDateTime;
    RootSize: Int64;
    function Wasted: Int64;
    function ExtraFiles: Integer;
    function GroupWasted(G: Integer): Int64;
    function GroupPresent(G: Integer): Integer;
    procedure ApplyKeep(Rule: Integer; const PreferDir: string);
    procedure SetKeep(G, F: Integer);
    procedure SortGroups(By: Integer = DSORT_WASTE);
    function ByUnit: TDupStatArray;
    function ByCat: TDupStatArray;
  end;

  { TXXH64 – xxHash64 dạng luồng }
  TXXH64 = record
    V1, V2, V3, V4, Seed: QWord;
    Total: QWord;
    Mem: array[0..31] of Byte;
    MemSize: Integer;
    procedure Init(ASeed: QWord);
    procedure Update(const Data; Len: Integer);
    function Digest: QWord;
  end;

function XXH64Buf(const Data; Len: Integer; Seed: QWord): QWord;
function HashHex(H: QWord): string;

{ thu thập file ứng viên từ mô hình (gọi ở luồng giao diện – nhanh, không đọc đĩa) }
function DupCollect(Root: TDirNode; const Opt: TDupOptions; const UnitRows: TUnitRowArray; R: TDupResult): TDupFileArray;
{ tìm trùng (đọc đĩa – chạy ở luồng nền được); Cancel: con trỏ cờ dừng (nil = không dừng) }
procedure DupFind(var Cands: TDupFileArray; R: TDupResult; Cancel: PBoolean; Progress: TDupProgress);
{ tiện: thu thập + tìm, dùng cho dòng lệnh }
function DupRun(Root: TDirNode; const Opt: TDupOptions; const UnitRows: TUnitRowArray; Progress: TDupProgress): TDupResult;

function DupCatKeyOf(const Ext: string): string;
function DupCatTitle(const Key: string): string;
function LooksLikeCopy(const Name: string): Boolean;
function KeepRuleName(Rule: Integer): string;
function DupStatusText(St: Integer): string;
function DupModeName(Mode: Integer): string;
{ lý do vào nhóm (báo cáo, giao diện) }
function GroupReason(const G: TDupGroup): string;
{ vai trò của file trong nhóm: Giữ lại / Bản thừa / Ngoài chính sách }
function FileRole(const G: TDupGroup; const F: TDupFile): string;
function DupModeKey(Mode: Integer): string;
function DupModeOfKey(const Key: string): Integer;
function DefaultSeriesPolicy: TSeriesPolicy;
function GroupNewest(const G: TDupGroup): TDateTime;
function ParseSizeText(const S: string; Def: Int64): Int64;
{ băm toàn bộ một file – dùng lại khi kiểm tra trước khi xử lý }
function HashWholeFile(const Path: string; out H: QWord; out Ident: string; Cancel: PBoolean): Boolean;
function FileIdentity(const Path: string): string;
{ mở file để đọc (Windows: đường dẫn dài, chia sẻ đọc/ghi/xoá); Ident = mã định danh file trên ổ }
function OpenForRead(const Path: string; out H: THandle; out Ident: string): Boolean;
procedure CloseFile_(H: THandle);

implementation

uses
  Math, tfa_i18n, tfa_sys, tfa_profiles
  {$IFDEF WINDOWS}, Windows{$ENDIF}
  {$IFDEF UNIX}, BaseUnix{$ENDIF};

const
  P1: QWord = QWord($9E3779B185EBCA87);
  P2: QWord = QWord($C2B2AE3D27D4EB4F);
  P3: QWord = QWord($165667B19E3779F9);
  P4: QWord = QWord($85EBCA77C2B2AE63);
  P5: QWord = QWord($27D4EB2F165667C5);
  PART_SZ = 64 * 1024;
  CHUNK = 1024 * 1024;

{ ---------- xxHash64 ---------- }

function Rotl(X: QWord; R: Integer): QWord; inline;
begin
  Result := (X shl R) or (X shr (64 - R));
end;

function Round64(Acc, Input: QWord): QWord; inline;
begin
  Acc := Acc + Input * P2;
  Acc := Rotl(Acc, 31);
  Result := Acc * P1;
end;

function Merge64(Acc, Val: QWord): QWord; inline;
begin
  Val := Round64(0, Val);
  Acc := Acc xor Val;
  Result := Acc * P1 + P4;
end;

procedure TXXH64.Init(ASeed: QWord);
begin
  Seed := ASeed;
  V1 := ASeed + P1 + P2;
  V2 := ASeed + P2;
  V3 := ASeed;
  V4 := ASeed - P1;
  Total := 0;
  MemSize := 0;
end;

procedure TXXH64.Update(const Data; Len: Integer);
var
  p, e: PByte;
  n: Integer;
begin
  if Len <= 0 then
    Exit;
  p := @Data;
  e := p + Len;
  Inc(Total, Len);
  if MemSize + Len < 32 then
  begin
    Move(p^, Mem[MemSize], Len);
    Inc(MemSize, Len);
    Exit;
  end;
  if MemSize > 0 then
  begin
    n := 32 - MemSize;
    Move(p^, Mem[MemSize], n);
    V1 := Round64(V1, PQWord(@Mem[0])^);
    V2 := Round64(V2, PQWord(@Mem[8])^);
    V3 := Round64(V3, PQWord(@Mem[16])^);
    V4 := Round64(V4, PQWord(@Mem[24])^);
    Inc(p, n);
    MemSize := 0;
  end;
  while p + 32 <= e do
  begin
    V1 := Round64(V1, PQWord(p)^);
    V2 := Round64(V2, PQWord(p + 8)^);
    V3 := Round64(V3, PQWord(p + 16)^);
    V4 := Round64(V4, PQWord(p + 24)^);
    Inc(p, 32);
  end;
  if p < e then
  begin
    MemSize := e - p;
    Move(p^, Mem[0], MemSize);
  end;
end;

function TXXH64.Digest: QWord;
var
  h: QWord;
  p, e: PByte;
begin
  if Total >= 32 then
  begin
    h := Rotl(V1, 1) + Rotl(V2, 7) + Rotl(V3, 12) + Rotl(V4, 18);
    h := Merge64(h, V1);
    h := Merge64(h, V2);
    h := Merge64(h, V3);
    h := Merge64(h, V4);
  end
  else
    h := Seed + P5;
  h := h + Total;
  p := @Mem[0];
  e := p + MemSize;
  while p + 8 <= e do
  begin
    h := h xor Round64(0, PQWord(p)^);
    h := Rotl(h, 27) * P1 + P4;
    Inc(p, 8);
  end;
  if p + 4 <= e then
  begin
    h := h xor (QWord(PLongWord(p)^) * P1);
    h := Rotl(h, 23) * P2 + P3;
    Inc(p, 4);
  end;
  while p < e do
  begin
    h := h xor (QWord(p^) * P5);
    h := Rotl(h, 11) * P1;
    Inc(p);
  end;
  h := h xor (h shr 33);
  h := h * P2;
  h := h xor (h shr 29);
  h := h * P3;
  h := h xor (h shr 32);
  Result := h;
end;

function XXH64Buf(const Data; Len: Integer; Seed: QWord): QWord;
var
  x: TXXH64;
begin
  x.Init(Seed);
  x.Update(Data, Len);
  Result := x.Digest;
end;

function HashHex(H: QWord): string;
begin
  Result := LowerCase(IntToHex(H, 16));
end;

{ ---------- đọc file ---------- }

function OpenForRead(const Path: string; out H: THandle; out Ident: string): Boolean;
{$IFDEF WINDOWS}
var
  info: BY_HANDLE_FILE_INFORMATION;
begin
  Ident := '';
  H := CreateFileW(PWideChar(LongPath(Path)), GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
    nil, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS or FILE_FLAG_SEQUENTIAL_SCAN, 0);
  Result := H <> INVALID_HANDLE_VALUE;
  if Result and GetFileInformationByHandle(H, info) then
    Ident := IntToHex(info.dwVolumeSerialNumber, 8) + ':' + IntToHex(info.nFileIndexHigh, 8) +
      IntToHex(info.nFileIndexLow, 8);
end;
{$ELSE}
var
  st: Stat;
begin
  Ident := '';
  H := FileOpen(Path, fmOpenRead or fmShareDenyNone);
  Result := H <> THandle(-1);
  if Result and (fpFStat(H, st) = 0) then
    Ident := IntToStr(st.st_dev) + ':' + IntToStr(st.st_ino);
end;
{$ENDIF}

procedure CloseFile_(H: THandle);
begin
  {$IFDEF WINDOWS}
  CloseHandle(H);
  {$ELSE}
  FileClose(H);
  {$ENDIF}
end;

function ReadAt(H: THandle; Off: Int64; var Buf; N: Integer): Integer;
begin
  if FileSeek(H, Off, fsFromBeginning) <> Off then
    Exit(-1);
  Result := FileRead(H, Buf, N);
end;

function FileIdentity(const Path: string): string;
var
  h: THandle;
begin
  Result := '';
  if OpenForRead(Path, h, Result) then
    CloseFile_(h);
end;

function HashWholeFile(const Path: string; out H: QWord; out Ident: string; Cancel: PBoolean): Boolean;
var
  fh: THandle;
  buf: array of Byte;
  n, bs: Integer;
  x: TXXH64;
begin
  H := 0;
  Result := OpenForRead(Path, fh, Ident);
  if not Result then
    Exit;
  try
    // bộ đệm vừa đủ cỡ file (≤ 1 MB) – nhiều file nhỏ không tốn cấp phát 1 MB mỗi file
    bs := FileSeek(fh, Int64(0), fsFromEnd);
    if bs < 0 then
      Exit(False);
    bs := Min(Int64(CHUNK), bs + 1);
    SetLength(buf, bs);
    x.Init(0);
    if FileSeek(fh, Int64(0), fsFromBeginning) <> 0 then
      Exit(False);
    repeat
      if (Cancel <> nil) and Cancel^ then
        Exit(False);
      n := FileRead(fh, buf[0], bs);
      if n < 0 then
        Exit(False);
      if n > 0 then
        x.Update(buf[0], n);
    until n < bs;
    H := x.Digest;
  finally
    CloseFile_(fh);
  end;
end;

{ ---------- loại file, quy tắc ---------- }

function ExtNoDot(const FileName: string): string;
begin
  Result := ExtractFileExt(FileName);
  if Result <> '' then
    Delete(Result, 1, 1);
end;

function DupCatKeyOf(const Ext: string): string;
var
  c: string;
  i: Integer;
begin
  c := FileCategory(Ext);
  for i := 0 to High(DUP_CATS) do
    if c = _(DUP_CATS[i].Cat) then
      Exit(DUP_CATS[i].Key);
  Result := 'other';
end;

function DupCatTitle(const Key: string): string;
var
  i: Integer;
begin
  for i := 0 to High(DUP_CATS) do
    if SameText(Key, DUP_CATS[i].Key) then
      Exit(_(DUP_CATS[i].Cat));
  Result := _('Tất cả loại file');
end;

function LooksLikeCopy(const Name: string): Boolean;
var
  b: string;
  i, j: Integer;
begin
  b := LowerCase(ChangeFileExt(ExtractFileName(Name), ''));
  if (Pos(' - copy', b) > 0) or (Pos('copy of ', b) > 0) or (Pos(' - sao chép', b) > 0) or (Pos('bản sao', b) > 0) or {noi18n}
    (Pos('_copy', b) > 0) or (Pos(' copy', b) > 0) or (Pos('- copy', b) > 0) or (Pos('(copy)', b) > 0) then
    Exit(True);
  // "Tên (1)", "Tên (2)"…
  i := Length(b);
  if (i >= 3) and (b[i] = ')') then
  begin
    j := i - 1;
    while (j > 0) and (b[j] in ['0'..'9']) do
      Dec(j);
    if (j < i - 1) and (j > 1) and (b[j] = '(') and (b[j - 1] = ' ') then
      Exit(True);
  end;
  Result := False;
end;

function KeepRuleName(Rule: Integer): string;
begin
  case Rule of
    KEEP_NEWEST: Result := _('Mới nhất');
    KEEP_SHORT: Result := _('Đường dẫn ngắn nhất');
    KEEP_PREFER: Result := _('Trong thư mục ưu tiên');
  else
    Result := _('Cũ nhất (bản gốc)');
  end;
end;

function DupStatusText(St: Integer): string;
begin
  case St of
    DS_QUAR: Result := _('Đã cách ly');
    DS_RECYCLE: Result := _('Đã vào Thùng rác');
    DS_LINK: Result := _('Đã thay bằng hard link');
    DS_DELETE: Result := _('Đã xoá vĩnh viễn');
    DS_GONE: Result := _('Không còn (đã xoá ở thẻ khác)');
    DS_ERROR: Result := _('Bỏ qua');
  else
    Result := '';
  end;
end;

function DupModeName(Mode: Integer): string;
begin
  case Mode of
    DM_NAME: Result := _('Trùng tên (khác thư mục)');
    DM_SIMILAR: Result := _('Tên gần giống');
    DM_SERIES: Result := _('Chuỗi bản sao lưu / phiên bản');
  else
    Result := _('Trùng nội dung (giống từng byte)');
  end;
end;

function GroupReason(const G: TDupGroup): string;
begin
  case G.Kind of
    DM_NAME:
      if G.SameSize then
        Result := _('Cùng tên · cùng cỡ (nhiều khả năng trùng)')
      else
        Result := _('Cùng tên · khác cỡ (nội dung khác nhau)');
    DM_SIMILAR:
      begin
        Result := Format(_('Tên giống %d%%'), [G.Score]);
        if G.SameSize then
          Result := Result + _(' · cùng cỡ');
      end;
    DM_SERIES: Result := _('Chuỗi sao lưu / phiên bản');
  else
    Result := _('Cùng nội dung') + ' · xxh64 ' + HashHex(G.Hash);
  end;
end;

function FileRole(const G: TDupGroup; const F: TDupFile): string;
begin
  if F.Keep then
    Result := _('Giữ lại')
  else if G.Kind = DM_SERIES then
    Result := _('Ngoài chính sách')
  else
    Result := _('Bản thừa');
end;

function DupModeKey(Mode: Integer): string;
begin
  case Mode of
    DM_NAME: Result := 'name';
    DM_SIMILAR: Result := 'similar';
    DM_SERIES: Result := 'series';
  else
    Result := 'content';
  end;
end;

function DupModeOfKey(const Key: string): Integer;
begin
  for Result := DM_CONTENT to DM_SERIES do
    if SameText(Key, DupModeKey(Result)) then
      Exit;
  Result := -1;
end;

function DefaultSeriesPolicy: TSeriesPolicy;
begin
  Result := Default(TSeriesPolicy);
  Result.Mode := RET_KEEPN;
  Result.KeepN := 7;
  Result.AgeDays := 90;
  Result.MinKeep := 3;
  Result.Daily := 7;
  Result.Weekly := 4;
  Result.Monthly := 12;
  Result.Yearly := 2;
end;

function ParseSizeText(const S: string; Def: Int64): Int64;
var
  t, num, u: string;
  i: Integer;
  v: Double;
  fs: TFormatSettings;
begin
  t := UpperCase(StringReplace(Trim(S), ' ', '', [rfReplaceAll]));
  t := StringReplace(t, ',', '.', [rfReplaceAll]);
  i := 1;
  while (i <= Length(t)) and (t[i] in ['0'..'9', '.']) do
    Inc(i);
  num := Copy(t, 1, i - 1);
  u := Copy(t, i, MaxInt);
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  v := StrToFloatDef(num, -1, fs);
  if v < 0 then
    Exit(Def);
  if (u = '') or (u = 'B') then
    Result := Round(v)
  else if (u = 'K') or (u = 'KB') then
    Result := Round(v * 1024)
  else if (u = 'M') or (u = 'MB') then
    Result := Round(v * 1024 * 1024)
  else if (u = 'G') or (u = 'GB') then
    Result := Round(v * 1024 * 1024 * 1024)
  else
    Result := Def;
end;

{ ---------- TDupResult ---------- }

function TDupResult.GroupPresent(G: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Groups[G].Files) do
    if Groups[G].Files[i].Status in [DS_NONE, DS_ERROR] then
      Inc(Result);
end;

function TDupResult.GroupWasted(G: Integer): Int64;
var
  n: Integer;
begin
  n := GroupPresent(G);
  if n <= 1 then
    Exit(0);
  if Groups[G].Kind = DM_CONTENT then
    Exit(Int64(n - 1) * Groups[G].Size);
  // nhóm theo tên: dung lượng các bản KHÔNG giữ lại (còn trên đĩa)
  Result := 0;
  for n := 0 to High(Groups[G].Files) do
    with Groups[G].Files[n] do
      if not Keep and (Status in [DS_NONE, DS_ERROR]) then
        Inc(Result, Size);
end;

function TDupResult.Wasted: Int64;
var
  g: Integer;
begin
  Result := 0;
  for g := 0 to High(Groups) do
    Inc(Result, GroupWasted(g));
end;

function TDupResult.ExtraFiles: Integer;
var
  g, n: Integer;
begin
  Result := 0;
  for g := 0 to High(Groups) do
    if Groups[g].Kind = DM_SERIES then
    begin
      for n := 0 to High(Groups[g].Files) do
        if not Groups[g].Files[n].Keep and (Groups[g].Files[n].Status in [DS_NONE, DS_ERROR]) then
          Inc(Result);
    end
    else
    begin
      n := GroupPresent(g);
      if n > 1 then
        Inc(Result, n - 1);
    end;
end;

procedure TDupResult.SetKeep(G, F: Integer);
var
  i: Integer;
begin
  for i := 0 to High(Groups[G].Files) do
    with Groups[G].Files[i] do
    begin
      Keep := i = F;
      if Keep then
        Mark := False;   // mặc định KHÔNG chọn bản thừa nào để xử lý – người dùng tự tích
    end;
end;

procedure TDupResult.ApplyKeep(Rule: Integer; const PreferDir: string);
var
  g, i, best: Integer;
  pd: string;
  t: TDupFile;

  function Better(A, B: Integer): Boolean;   // A tốt hơn B?
  var
    fa, fb: ^TDupFile;
    ca, cb, ia, ib: Boolean;
  begin
    fa := @Groups[g].Files[A];
    fb := @Groups[g].Files[B];
    if Rule = KEEP_PREFER then
    begin
      ia := (pd <> '') and (Pos(pd, LowerCase(IncludeTrailingPathDelimiter(ExtractFileDir(fa^.Path)))) = 1);
      ib := (pd <> '') and (Pos(pd, LowerCase(IncludeTrailingPathDelimiter(ExtractFileDir(fb^.Path)))) = 1);
      if ia <> ib then
        Exit(ia);
    end;
    // tên kiểu "bản sao", "(1)" không được ưu tiên giữ
    ca := LooksLikeCopy(fa^.Path);
    cb := LooksLikeCopy(fb^.Path);
    if ca <> cb then
      Exit(cb);
    case Rule of
      KEEP_NEWEST:
        if fa^.MTime <> fb^.MTime then
          Exit(fa^.MTime > fb^.MTime);
      KEEP_SHORT:
        if Length(fa^.Path) <> Length(fb^.Path) then
          Exit(Length(fa^.Path) < Length(fb^.Path));
    end;
    if fa^.MTime <> fb^.MTime then
      Exit(fa^.MTime < fb^.MTime);
    if Length(fa^.Path) <> Length(fb^.Path) then
      Exit(Length(fa^.Path) < Length(fb^.Path));
    Result := CompareText(fa^.Path, fb^.Path) < 0;
  end;

begin
  pd := '';
  if Trim(PreferDir) <> '' then
    pd := LowerCase(IncludeTrailingPathDelimiter(Trim(PreferDir)));
  for g := 0 to High(Groups) do
  begin
    if Groups[g].Kind = DM_SERIES then
      Continue;   // chuỗi sao lưu: chính sách giữ lại riêng (tfa_dupname.ApplySeriesPolicy)
    best := -1;
    for i := 0 to High(Groups[g].Files) do
      if Groups[g].Files[i].Status = DS_NONE then
        if (best < 0) or Better(i, best) then
          best := i;
    if best >= 0 then
    begin
      SetKeep(g, best);
      if best > 0 then
      begin
        // bản giữ lại lên đầu nhóm
        t := Groups[g].Files[best];
        for i := best downto 1 do
          Groups[g].Files[i] := Groups[g].Files[i - 1];
        Groups[g].Files[0] := t;
      end;
    end;
  end;
end;

function GroupNewest(const G: TDupGroup): TDateTime;
var
  i: Integer;
  t: TDateTime;
begin
  Result := 0;
  for i := 0 to High(G.Files) do
  begin
    if G.Files[i].StampFromName then
      t := G.Files[i].Stamp
    else
      t := G.Files[i].MTime;
    if t > Result then
      Result := t;   // không dùng Max: trên Windows unit Windows che mất bản Double
  end;
end;

procedure TDupResult.SortGroups(By: Integer);
var
  vals: array of Int64;
  keys: array of string;
  idx: array of Integer;
  tmp: TDupGroupArray;
  i, j: Integer;

  function Before(A, B: Integer): Boolean;
  begin
    case By of
      DSORT_NAME, DSORT_PATH:
        if keys[A] <> keys[B] then
          Exit(keys[A] < keys[B]);
    else
      if vals[A] <> vals[B] then
        Exit(vals[A] > vals[B]);
    end;
    Result := A < B;
  end;

  procedure QS(L, R: Integer);
  var
    i, j, p, x: Integer;
  begin
    repeat
      i := L;
      j := R;
      p := idx[(L + R) shr 1];
      repeat
        while Before(idx[i], p) do Inc(i);
        while Before(p, idx[j]) do Dec(j);
        if i <= j then
        begin
          x := idx[i]; idx[i] := idx[j]; idx[j] := x;
          Inc(i); Dec(j);
        end;
      until i > j;
      if L < j then QS(L, j);
      L := i;
    until i >= R;
  end;

begin
  if Length(Groups) < 2 then
    Exit;
  SetLength(vals, Length(Groups));
  SetLength(keys, Length(Groups));
  SetLength(idx, Length(Groups));
  for i := 0 to High(Groups) do
  begin
    idx[i] := i;
    case By of
      DSORT_NAME:
        if Groups[i].Key <> '' then
          keys[i] := LowerCase(Groups[i].Key)
        else
          keys[i] := LowerCase(ExtractFileName(Groups[i].Files[0].Path));
      DSORT_PATH: keys[i] := LowerCase(Groups[i].Files[0].Path);
      DSORT_SIZE:
        begin
          vals[i] := 0;
          for j := 0 to High(Groups[i].Files) do
            vals[i] := Max(vals[i], Groups[i].Files[j].Size);
        end;
      DSORT_DATE: vals[i] := Round(GroupNewest(Groups[i]) * 86400);
      DSORT_COUNT: vals[i] := Length(Groups[i].Files);
    else
      vals[i] := GroupWasted(i);
    end;
  end;
  QS(0, High(idx));
  SetLength(tmp, Length(Groups));
  for i := 0 to High(idx) do
    tmp[i] := Groups[idx[i]];
  Groups := tmp;
end;

procedure SortStats(var A: TDupStatArray);
var
  i, j: Integer;
  t: TDupStat;
begin
  for i := 1 to High(A) do
  begin
    t := A[i];
    j := i - 1;
    while (j >= 0) and (A[j].Wasted < t.Wasted) do
    begin
      A[j + 1] := A[j];
      Dec(j);
    end;
    A[j + 1] := t;
  end;
end;

function TDupResult.ByUnit: TDupStatArray;
var
  g, i, k, n: Integer;
  seen: array of Integer;
begin
  // mỗi nhóm dữ liệu: lãng phí = tổng dung lượng các bản thừa (không phải bản giữ lại) nằm trong nhóm dữ liệu
  n := Length(Units) + 1;   // phần tử cuối: ngoài các nhóm dữ liệu
  Result := nil;
  SetLength(Result, n);
  for i := 0 to n - 1 do
  begin
    Result[i] := Default(TDupStat);
    if i < Length(Units) then
      Result[i].Name := Units[i]
    else
      Result[i].Name := _('Ngoài các nhóm dữ liệu');
  end;
  SetLength(seen, n);
  for g := 0 to High(Groups) do
  begin
    for i := 0 to n - 1 do
      seen[i] := 0;
    for i := 0 to High(Groups[g].Files) do
      with Groups[g].Files[i] do
        if (Status in [DS_NONE, DS_ERROR]) and not Keep then
        begin
          k := UnitIdx;
          if (k < 0) or (k >= Length(Units)) then
            k := n - 1;
          Inc(Result[k].Files);
          Inc(Result[k].Wasted, Size);
          seen[k] := 1;
        end;
    for i := 0 to n - 1 do
      Inc(Result[i].Groups, seen[i]);
  end;
  // bỏ dòng trống
  k := 0;
  for i := 0 to n - 1 do
    if Result[i].Files > 0 then
    begin
      Result[k] := Result[i];
      Inc(k);
    end;
  SetLength(Result, k);
  SortStats(Result);
end;

function TDupResult.ByCat: TDupStatArray;
var
  g, i, k: Integer;
  w: Int64;
begin
  Result := nil;
  for g := 0 to High(Groups) do
  begin
    w := GroupWasted(g);
    if w = 0 then
      Continue;
    k := -1;
    for i := 0 to High(Result) do
      if Result[i].Name = Groups[g].Cat then
      begin
        k := i;
        Break;
      end;
    if k < 0 then
    begin
      k := Length(Result);
      SetLength(Result, k + 1);
      Result[k] := Default(TDupStat);
      Result[k].Name := Groups[g].Cat;
    end;
    Inc(Result[k].Groups);
    for i := 0 to High(Groups[g].Files) do
      if not Groups[g].Files[i].Keep and (Groups[g].Files[i].Status in [DS_NONE, DS_ERROR]) then
        Inc(Result[k].Files);
    Inc(Result[k].Wasted, w);
  end;
  SortStats(Result);
end;

{ ---------- thu thập ---------- }

type
  TCollectCtx = record
    Opt: TDupOptions;
    Cats: TStringList;
    UnitDirs: array of TDirNode;
    R: TDupResult;
    Out_: TDupFileArray;
    N: Integer;
  end;
  PCollectCtx = ^TCollectCtx;

function UnitOf(const C: TCollectCtx; D: TDirNode): Integer;
var
  i: Integer;
begin
  // nhóm dữ liệu trong cùng (gần nhất) chứa thư mục D
  while D <> nil do
  begin
    for i := 0 to High(C.UnitDirs) do
      if C.UnitDirs[i] = D then
        Exit(i);
    D := D.Parent;
  end;
  Result := -1;
end;

procedure VisitCollect(Node: TDirNode; Data: Pointer);
var
  c: PCollectCtx;
  i, u: Integer;
  dirPath: string;
  a: LongWord;
begin
  c := PCollectCtx(Data);
  dirPath := '';
  u := -2;
  for i := 0 to Node.FileCount - 1 do
    with Node.Files[i] do
    begin
      if Deleted or (Size < c^.Opt.MinSize) or (Size <= 0) then
        Continue;
      if (c^.Cats.Count > 0) and (c^.Cats.IndexOf(DupCatKeyOf(ExtNoDot(Name))) < 0) then
        Continue;
      Inc(c^.R.Considered);
      Inc(c^.R.ConsideredBytes, Size);
      a := Attr;
      if (a and (FILE_ATTRIBUTE_OFFLINE_ or FILE_ATTRIBUTE_RECALL_ON_OPEN_ or FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS_)) <> 0 then
      begin
        Inc(c^.R.SkipCloud);
        Continue;
      end;
      if (a and FILE_ATTRIBUTE_SYSTEM_) <> 0 then
      begin
        Inc(c^.R.SkipSystem);
        Continue;
      end;
      if dirPath = '' then
        dirPath := IncludeTrailingPathDelimiter(Node.FullPath);
      if u = -2 then
        u := UnitOf(c^, Node);
      if c^.N = Length(c^.Out_) then
        SetLength(c^.Out_, Max(1024, c^.N * 2));
      c^.Out_[c^.N] := Default(TDupFile);
      c^.Out_[c^.N].Dir := Node;
      c^.Out_[c^.N].Idx := i;
      c^.Out_[c^.N].Path := dirPath + Name;
      c^.Out_[c^.N].Size := Size;
      c^.Out_[c^.N].MTime := MTime;
      c^.Out_[c^.N].Attr := a;
      c^.Out_[c^.N].UnitIdx := u;
      Inc(c^.N);
    end;
end;

function DupCollect(Root: TDirNode; const Opt: TDupOptions; const UnitRows: TUnitRowArray; R: TDupResult): TDupFileArray;
var
  c: TCollectCtx;
  i, k: Integer;
begin
  c := Default(TCollectCtx);
  c.Opt := Opt;
  c.R := R;
  c.Cats := TStringList.Create;
  try
    c.Cats.CaseSensitive := False;
    c.Cats.Delimiter := ';';
    c.Cats.StrictDelimiter := True;
    c.Cats.DelimitedText := LowerCase(StringReplace(Opt.Cats, ',', ';', [rfReplaceAll]));
    for i := c.Cats.Count - 1 downto 0 do
      if Trim(c.Cats[i]) = '' then
        c.Cats.Delete(i)
      else
        c.Cats[i] := Trim(c.Cats[i]);
    R.Root := Root.FullPath;
    R.RootSize := Root.TotalSize;
    R.Opt := Opt;
    k := 0;
    SetLength(R.Units, Length(UnitRows));
    SetLength(c.UnitDirs, Length(UnitRows));
    for i := 0 to High(UnitRows) do
      if (UnitRows[i].Dir <> nil) and not UnitRows[i].IsRest then
      begin
        R.Units[k] := UnitLabel(UnitRows[i]);
        c.UnitDirs[k] := UnitRows[i].Dir;
        Inc(k);
      end;
    SetLength(R.Units, k);
    SetLength(c.UnitDirs, k);
    WalkDirs(Root, @VisitCollect, @c);
    SetLength(c.Out_, c.N);
    Result := c.Out_;
  finally
    c.Cats.Free;
  end;
end;

{ ---------- bộ nhớ đệm mã băm ---------- }

function CacheFile: string;
begin
  Result := ConfigDir + 'dupcache.tsv';
end;

function CacheKey(const F: TDupFile): string;
begin
  Result := F.Path + #9 + IntToStr(F.Size) + #9 + IntToStr(Round(F.MTime * 86400));
end;

procedure LoadCache(H: TFPStringHashTable);
var
  sl: TStringList;
  i, p: Integer;
  s: string;
begin
  if not FileExists(CacheFile) then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(CacheFile);
    except
      Exit;
    end;
    for i := 0 to sl.Count - 1 do
    begin
      s := sl[i];
      p := LastDelimiter(#9, s);
      if (p > 1) and (Length(s) - p = 16) then
        if H.Find(Copy(s, 1, p - 1)) = nil then
          H.Add(Copy(s, 1, p - 1), Copy(s, p + 1, 16));
    end;
  finally
    sl.Free;
  end;
end;

type
  TCacheWriter = class
    L: TStringList;
    procedure Each(Item: string; const Key: string; var Continue: Boolean);
  end;

procedure TCacheWriter.Each(Item: string; const Key: string; var Continue: Boolean);
begin
  L.Add(Key + #9 + Item);
  Continue := L.Count < 400000;   // giới hạn ~400 nghìn file
end;

procedure SaveCache(H: TFPStringHashTable);
var
  w: TCacheWriter;
begin
  w := TCacheWriter.Create;
  w.L := TStringList.Create;
  try
    H.Iterate(@w.Each);
    try
      w.L.SaveToFile(CacheFile);
    except
      // không ghi được (thư mục chỉ đọc…) – bỏ qua, lần sau băm lại
    end;
  finally
    w.L.Free;
    w.Free;
  end;
end;

{ ---------- tìm trùng ---------- }

procedure SortBySize(var A: TDupFileArray);

  procedure QS(L, R: Integer);
  var
    i, j: Integer;
    p: Int64;
    t: TDupFile;
  begin
    repeat
      i := L;
      j := R;
      p := A[(L + R) shr 1].Size;
      repeat
        while A[i].Size < p do
          Inc(i);
        while A[j].Size > p do
          Dec(j);
        if i <= j then
        begin
          t := A[i];
          A[i] := A[j];
          A[j] := t;
          Inc(i);
          Dec(j);
        end;
      until i > j;
      if L < j then
        QS(L, j);
      L := i;
    until i >= R;
  end;

begin
  if Length(A) > 1 then
    QS(0, High(A));
end;

procedure DupFind(var Cands: TDupFileArray; R: TDupResult; Cancel: PBoolean; Progress: TDupProgress);
var
  t0: QWord;
  cache: TFPStringHashTable;
  i, j, k, q2, total, doneN: Integer;
  ph: array of QWord;            // mã băm một phần
  full: array of QWord;
  ok: array of Boolean;
  ident: array of string;
  buf: array of Byte;
  fh: THandle;
  n, m: Integer;
  x: TXXH64;
  s: string;
  hv: QWord;
  cacheHit: Boolean;
  candBytes, doneBytes: Int64;

  function Stop: Boolean;
  begin
    Result := (Cancel <> nil) and Cancel^;
  end;

  procedure Report(Stage: Integer);
  begin
    if Assigned(Progress) then
      Progress(Stage, doneN, total, R.BytesRead);
  end;

  procedure AddGroup(const Idxs: array of Integer; Hash: QWord);
  var
    g, q: Integer;
    us: Integer;
  begin
    g := Length(R.Groups);
    SetLength(R.Groups, g + 1);
    R.Groups[g] := Default(TDupGroup);
    R.Groups[g].Hash := Hash;
    R.Groups[g].Size := Cands[Idxs[0]].Size;
    R.Groups[g].Cat := FileCategory(ExtNoDot(Cands[Idxs[0]].Path));
    SetLength(R.Groups[g].Files, Length(Idxs));
    us := -2;
    for q := 0 to High(Idxs) do
    begin
      R.Groups[g].Files[q] := Cands[Idxs[q]];
      if (Cands[Idxs[q]].Attr and FILE_ATTRIBUTE_REPARSE_) <> 0 then
        R.Groups[g].Reparse := True;
      if us = -2 then
        us := Cands[Idxs[q]].UnitIdx
      else if us <> Cands[Idxs[q]].UnitIdx then
        R.Groups[g].CrossUnit := True;
    end;
  end;

  { trong đoạn [a..b] cùng kích thước: băm một phần, rồi băm toàn bộ, lập nhóm }
  procedure DoRange(a, b: Integer);  // a..b: chỉ số trong Cands
  var
    p, q, cnt: Integer;
    used: array of Boolean;
    idxs: array of Integer;
    sz: Int64;
  begin
    sz := Cands[a].Size;
    // tầng 2: mở file (lấy File ID để bỏ hard link) + băm một phần
    for p := a to b do
    begin
      if Stop then
        Exit;
      ok[p] := False;
      if not OpenForRead(Cands[p].Path, fh, s) then
      begin
        Inc(R.ReadErrors);
        Inc(doneN);
        Continue;
      end;
      try
        ident[p] := s;
        // hard link: cùng File ID với một file trước đó trong nhóm → là cùng một file
        cnt := 0;
        if s <> '' then
          for q := a to p - 1 do
            if ok[q] and (ident[q] = s) then
            begin
              cnt := 1;
              Break;
            end;
        if cnt > 0 then
        begin
          Inc(R.HardLinks);
          Inc(doneN);
          Continue;
        end;
        if sz <= 3 * PART_SZ then
        begin
          // file nhỏ: đọc hết luôn = băm toàn bộ
          n := ReadAt(fh, 0, buf[0], sz);
          if n <> sz then
          begin
            Inc(R.ReadErrors);
            Inc(doneN);
            Continue;
          end;
          Inc(R.BytesRead, n);
          ph[p] := XXH64Buf(buf[0], n, 0);
          full[p] := ph[p];
        end
        else
        begin
          x.Init(QWord(sz));
          n := ReadAt(fh, 0, buf[0], PART_SZ);
          m := n;
          if n = PART_SZ then
          begin
            x.Update(buf[0], n);
            n := ReadAt(fh, (sz div 2) - (PART_SZ div 2), buf[0], PART_SZ);
            m := m + n;
            if n = PART_SZ then
            begin
              x.Update(buf[0], n);
              n := ReadAt(fh, sz - PART_SZ, buf[0], PART_SZ);
              m := m + n;
              if n = PART_SZ then
                x.Update(buf[0], n);
            end;
          end;
          Inc(R.BytesRead, Max(0, m));
          if n <> PART_SZ then
          begin
            Inc(R.ReadErrors);
            Inc(doneN);
            Continue;
          end;
          ph[p] := x.Digest;
          full[p] := 0;
        end;
        ok[p] := True;
      finally
        CloseFile_(fh);
      end;
      Inc(doneN);
      if (doneN and 63) = 0 then
        Report(2);
    end;
    // tầng 3: các file trùng mã băm một phần → băm toàn bộ (file nhỏ đã có)
    SetLength(used, b - a + 1);
    for p := a to b do
    begin
      if Stop then
        Exit;
      if not ok[p] or (sz <= 3 * PART_SZ) then
        Continue;
      cnt := 0;
      for q := a to b do
        if (q <> p) and ok[q] and (ph[q] = ph[p]) then
        begin
          cnt := 1;
          Break;
        end;
      if cnt = 0 then
        Continue;
      cacheHit := False;
      if cache <> nil then
      begin
        s := cache.Items[CacheKey(Cands[p])];
        if s <> '' then
        begin
          full[p] := StrToQWordDef('$' + s, 0);
          cacheHit := full[p] <> 0;
        end;
      end;
      if cacheHit then
        Inc(R.CacheHits)
      else
      begin
        if not HashWholeFile(Cands[p].Path, hv, s, Cancel) then
        begin
          if Stop then
            Exit;
          Inc(R.ReadErrors);
          ok[p] := False;
          Continue;
        end;
        full[p] := hv;
        Inc(R.BytesRead, sz);
        if cache <> nil then
          cache.Items[CacheKey(Cands[p])] := HashHex(hv);
      end;
      Inc(doneBytes, sz);
      if Assigned(Progress) then
        Progress(3, doneBytes, candBytes, R.BytesRead);
    end;
    // lập nhóm theo mã băm toàn bộ
    for p := a to b do
      used[p - a] := not ok[p] or ((sz > 3 * PART_SZ) and (full[p] = 0));
    for p := a to b do
    begin
      if used[p - a] then
        Continue;
      SetLength(idxs, 1);
      idxs[0] := p;
      used[p - a] := True;
      for q := p + 1 to b do
        if not used[q - a] and (full[q] = full[p]) then
        begin
          SetLength(idxs, Length(idxs) + 1);
          idxs[High(idxs)] := q;
          used[q - a] := True;
        end;
      if Length(idxs) > 1 then
        AddGroup(idxs, full[p]);
    end;
  end;

begin
  t0 := GetTickCount64;
  R.When := Now;
  cache := nil;
  if R.Opt.UseCache then
  begin
    cache := TFPStringHashTable.Create;
    LoadCache(cache);
  end;
  try
    // tầng 1: cùng kích thước
    SortBySize(Cands);
    k := 0;
    i := 0;
    while i <= High(Cands) do
    begin
      j := i;
      while (j < High(Cands)) and (Cands[j + 1].Size = Cands[i].Size) do
        Inc(j);
      if j > i then
        for q2 := i to j do
        begin
          Cands[k] := Cands[q2];
          Inc(k);
        end;
      i := j + 1;
    end;
    SetLength(Cands, k);
    R.Candidates := k;
    total := k;
    doneN := 0;
    candBytes := 0;
    for i := 0 to k - 1 do
      Inc(candBytes, Cands[i].Size);
    doneBytes := 0;
    Report(1);
    SetLength(ph, k);
    SetLength(full, k);
    SetLength(ok, k);
    SetLength(ident, k);
    SetLength(buf, Max(CHUNK, 3 * PART_SZ));
    i := 0;
    while i < k do
    begin
      if Stop then
        Break;
      j := i;
      while (j < k - 1) and (Cands[j + 1].Size = Cands[i].Size) do
        Inc(j);
      DoRange(i, j);
      i := j + 1;
    end;
    R.Partial := Stop;
    R.ApplyKeep(R.Opt.Keep, R.Opt.PreferDir);
    R.SortGroups;
    if cache <> nil then
      SaveCache(cache);
  finally
    cache.Free;
  end;
  R.ElapsedMs := GetTickCount64 - t0;
  Report(4);
end;

function DupRun(Root: TDirNode; const Opt: TDupOptions; const UnitRows: TUnitRowArray; Progress: TDupProgress): TDupResult;
var
  c: TDupFileArray;
begin
  Result := TDupResult.Create;
  c := DupCollect(Root, Opt, UnitRows, Result);
  DupFind(c, Result, nil, Progress);
end;

end.
