(* tFolderAudit – Giai đoạn 5: BẢO MẬT & TUÂN THỦ (CHỈ ĐỌC – không sửa file, thuộc tính, quyền).

  Kiểm tra NHANH (từ kết quả quét, không đọc thêm đĩa):
    • Dấu hiệu mã độc tống tiền (ransomware): đuôi file của các họ mã độc đã biết, file "hướng dẫn chuộc dữ liệu",
      đuôi lạ hàng loạt kiểu "baocao.docx.abcd", nhiều file bị sửa trong cùng một giờ.
    • Mã hoá EFS (Encrypting File System), thư mục ngụy trang CLSID (tên kết thúc bằng .{GUID}),
      file chạy được bị ẩn, file ẩn + hệ thống trong vùng dữ liệu, liên kết (junction / symbolic link),
      nén NTFS / file thưa (sparse), file chỉ có trên mây, đường dẫn quá 260 ký tự, tên file / thư mục lỗi.
  Kiểm tra SÂU (đọc thêm đĩa – chạy nền, tuỳ chọn):
    • Luồng dữ liệu phụ (ADS – Alternate Data Streams) ngoài các luồng thông thường (Zone.Identifier…).
    • EFS: người dùng mở được file & tác nhân khôi phục (DRA – Data Recovery Agent).
    • desktop.ini có CLSID / UICLSID (ngụy trang thư mục trong Explorer).
    • Chủ sở hữu file (owner): dung lượng theo chủ sở hữu, chủ sở hữu là tài khoản đã xoá (SID mồ côi).
    • Kiểm toán truy cập (Auditing – SACL): mục kiểm toán ở thư mục gốc và mục đặt riêng ở thư mục con, đối chiếu chính sách
      "Audit File System" (Advanced Audit Policy) – có SACL mà chính sách tắt thì Windows không ghi nhật ký (sự kiện 4663). *)
unit tfa_sec;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model;

const
  // loại vấn đề (thứ tự = thứ tự hiển thị)
  SC_RANSOM = 0;
  SC_EFS = 1;
  SC_CLSID = 2;
  SC_ADS = 3;
  SC_OWNER = 4;
  SC_HIDDEN = 5;
  SC_LONG = 6;
  SC_NAME = 7;
  SC_LINK = 8;
  SC_COMPRESS = 9;
  SC_CLOUD = 10;
  SC_AUDIT = 11;
  SEC_CATS = 12;

  FA_HIDDEN = $2;
  FA_SYSTEM = $4;
  FA_DIRECTORY = $10;
  FA_SPARSE = $200;
  FA_REPARSE = $400;
  FA_COMPRESSED = $800;
  FA_OFFLINE = $1000;
  FA_ENCRYPTED = $4000;
  FA_RECALL_OPEN = $40000;
  FA_RECALL_ACCESS = $400000;

type
  TSecLevel = (slHigh, slMedium, slLow, slInfo);

  TSecFinding = record
    Cat: Integer;
    Level: TSecLevel;
    Rel: string;          // đường dẫn tương đối so với gốc ('' = thư mục gốc)
    IsDir: Boolean;
    Count: Int64;         // số file / mục gộp trong phát hiện này
    Size: Int64;
    Detail: string;
  end;
  TSecFindingArray = array of TSecFinding;

  TSecOwner = record
    Sid, Account: string;
    Files, Dirs, Size: Int64;
    Orphan: Boolean;
  end;

  TSecOptions = record
    Deep: Boolean;        // kiểm tra sâu (đọc thêm đĩa)
    Ads: Boolean;         // luồng dữ liệu phụ – mỗi file một lần gọi API
    Owners: Boolean;      // chủ sở hữu – mỗi file một lần gọi API
    MaxFindings: Integer;
  end;

  TSecProgress = procedure(Done, Total: Int64; const Path: string) of object;

  { TSecResult }

  TSecResult = class
  public
    Root: string;
    When: TDateTime;
    ElapsedMs: Int64;
    Opt: TSecOptions;
    DeepDone, Partial, Truncated: Boolean;
    Findings: TSecFindingArray;
    Owners: array of TSecOwner;
    AuditRead: Boolean;        // đọc được SACL (có SeSecurityPrivilege)
    AuditPolicy: Integer;      // Audit File System: -1 không rõ, 0 tắt, 1 thành công, 2 thất bại, 3 cả hai
    AuditDirs, AuditEntries: Integer;
    FilesSeen, DirsSeen: Int64;
    ZoneFiles: Int64;          // file có Zone.Identifier (tải từ Internet / email) – chỉ đếm
    AdsChecked, OwnerChecked, EfsChecked: Int64;
    Msgs: array of string;
    procedure Add(ACat: Integer; ALevel: TSecLevel; const ARel: string; AIsDir: Boolean; ACount, ASize: Int64;
      const ADetail: string);
    procedure Msg(const S: string);
    function CatCount(C: Integer): Integer;
    function LevelCount(L: TSecLevel): Integer;
    procedure SortFindings;
  end;

  { mục cần kiểm tra sâu – thu thập ở luồng giao diện (mô hình có thể đổi), xử lý ở luồng nền }
  TSecItem = record
    Path, Rel: string;
    Size: Int64;
    Attr: LongWord;
    IsDir: Boolean;
  end;
  TSecItemArray = array of TSecItem;

function DefaultSecOptions: TSecOptions;
function SecCatName(C: Integer): string;
function SecCatAdvice(C: Integer): string;
function SecLevelName(L: TSecLevel): string;
function SecLevelColor(L: TSecLevel): string;
{ Auditing: thao tác được kiểm toán · phạm vi áp dụng · thành công / thất bại }
function AuditMaskText(Mask: LongWord): string;
function AuditScopeText(Flags: Byte): string;
function AuditKindText(Flags: Byte): string;
function AuditPolicyText(P: Integer): string;
{ kiểm tra nhanh – chỉ từ mô hình }
function SecQuick(Root: TDirNode; const Opt: TSecOptions): TSecResult;
{ danh sách mục cho kiểm tra sâu }
function SecCollect(Root: TDirNode; const Opt: TSecOptions): TSecItemArray;
{ kiểm tra sâu – chạy được ở luồng nền; Cancel đặt True để dừng }
procedure SecDeep(R: TSecResult; const Items: TSecItemArray; Progress: TSecProgress; var Cancel: Boolean);
procedure WriteSecCsv(R: TSecResult; const FileName: string; Sep: Char = ';');
function IsRansomExt(const Ext: string): Boolean;
function IsRansomNote(const FileName: string): Boolean;

implementation

uses
  Math, StrUtils, DateUtils, tfa_fmt, tfa_i18n, tfa_sys, tfa_acl
  {$IFDEF WINDOWS}, Windows{$ENDIF};

function DefaultSecOptions: TSecOptions;
begin
  Result.Deep := False;
  Result.Ads := True;
  Result.Owners := True;
  Result.MaxFindings := 20000;
end;

function SecCatName(C: Integer): string;
begin
  case C of
    SC_RANSOM: Result := _('Dấu hiệu mã độc tống tiền');
    SC_EFS: Result := _('Mã hoá EFS');
    SC_CLSID: Result := _('Thư mục ngụy trang (CLSID)');
    SC_ADS: Result := _('Luồng dữ liệu phụ (ADS)');
    SC_OWNER: Result := _('Chủ sở hữu là tài khoản không xác định (SID mồ côi)');
    SC_HIDDEN: Result := _('File / thư mục ẩn');
    SC_LONG: Result := _('Đường dẫn quá dài');
    SC_NAME: Result := _('Tên file / thư mục lỗi');
    SC_LINK: Result := _('Liên kết (junction / symbolic link)');
    SC_COMPRESS: Result := _('Nén NTFS / file thưa');
    SC_CLOUD: Result := _('File chỉ có trên mây / offline');
    SC_AUDIT: Result := _('Kiểm toán truy cập (Auditing)');
  else
    Result := '?';
  end;
end;

function SecCatAdvice(C: Integer): string;
begin
  case C of
    SC_RANSOM: Result := _('Kiểm tra ngay: mở thử vài file, xem ngày sửa, cách ly máy nghi nhiễm, đối chiếu bản sao lưu / Shadow Copy. Danh sách đuôi & tên chỉ là dấu hiệu – có thể báo nhầm.');
    SC_EFS: Result := _('EFS gắn với chứng chỉ của người mã hoá: người đó nghỉ việc / mất hồ sơ thì mất file. Trên máy chủ dữ liệu nên dùng BitLocker + phân quyền NTFS; nếu buộc dùng EFS phải có tác nhân khôi phục (DRA) và sao lưu chứng chỉ.');
    SC_CLSID: Result := _('Tên thư mục kết thúc bằng .{GUID} hoặc desktop.ini có CLSID làm Explorer hiện thư mục thành thứ khác (Control Panel, thùng rác…) – cách giấu nội dung hay gặp ở mã độc. Xem nội dung bằng dòng lệnh (dir) và xác minh với người tạo.');
    SC_ADS: Result := _('Luồng dữ liệu phụ không hiện trong Explorer và không tính vào dung lượng file – có thể dùng để giấu dữ liệu. Xem bằng "dir /r" hoặc PowerShell Get-Item -Stream *.');
    SC_OWNER: Result := _('File thuộc về tài khoản đã bị xoá: không ai chịu trách nhiệm, hạn mức (quota) tính sai. Chuyển chủ sở hữu cho nhóm quản trị / chủ dữ liệu (takeown, icacls /setowner) theo quy trình.');
    SC_HIDDEN: Result := _('File chạy được bị ẩn trong thư mục dữ liệu là dấu hiệu thường gặp của mã độc lây qua USB / ổ mạng. File ẩn + hệ thống khác cũng nên xem lại.');
    SC_LONG: Result := _('Đường dẫn quá 260 ký tự: nhiều phần mềm sao lưu, Explorer cũ, Office không mở / sao chép được. Rút gọn tên thư mục hoặc chia lại cấu trúc.');
    SC_NAME: Result := _('Tên kết thúc bằng dấu chấm / khoảng trắng hoặc trùng tên thiết bị (CON, NUL…) – Explorer không xoá / đổi tên được, sao lưu dễ lỗi.');
    SC_LINK: Result := _('Liên kết trỏ sang nơi khác: dữ liệu thật nằm ngoài thư mục đang kiểm tra (không được quét), sao lưu có thể chép trùng hoặc bỏ sót.');
    SC_COMPRESS: Result := _('Chỉ để biết: nén NTFS làm chậm truy cập file lớn; file thưa (sparse) thường là ổ đĩa ảo / cơ sở dữ liệu. Nén để tiết kiệm chỗ an toàn hơn (WOF / Compact OS): tCleanKit › Dung lượng › Nén.');
    SC_CLOUD: Result := _('Chỉ để biết: file chưa tải về máy (OneDrive / SharePoint / lưu trữ phân cấp) – tFolderAudit không đọc để tránh kéo dữ liệu về.');
    SC_AUDIT: Result := _('Auditing (SACL) + chính sách "Audit File System" giúp truy được ai xoá / sửa / đổi quyền file (Event Viewer › Security, sự kiện 4663, 4660, 4670). Nên kiểm toán thao tác Xoá, Đổi quyền, Đổi chủ sở hữu cho Everyone ở thư mục dữ liệu quan trọng – tránh kiểm toán Đọc vì nhật ký phình rất nhanh.');
  else
    Result := '';
  end;
end;

function SecLevelName(L: TSecLevel): string;
begin
  case L of
    slHigh: Result := _('Cao');
    slMedium: Result := _('Trung bình');
    slLow: Result := _('Thấp');
  else
    Result := _('Thông tin');
  end;
end;

function SecLevelColor(L: TSecLevel): string;
begin
  case L of
    slHigh: Result := '#DC2626';
    slMedium: Result := '#D97706';
    slLow: Result := '#2563EB';
  else
    Result := '#64748B';
  end;
end;

function AuditMaskText(Mask: LongWord): string;

  procedure Add(Bits: LongWord; const T: string);
  begin
    if (Mask and Bits) = Bits then
      Result := Result + IfThen(Result <> '', ', ') + T;
  end;

begin
  Result := '';
  if (Mask and MASK_FULL) = MASK_FULL then
    Exit(_('mọi thao tác (Toàn quyền)'));
  Add(DELETE_, _('xoá'));
  Add(FILE_DELETE_CHILD_, _('xoá thư mục con & file'));
  Add(FILE_WRITE_DATA_, _('tạo file / ghi dữ liệu'));
  Add(FILE_APPEND_DATA_, _('tạo thư mục / nối dữ liệu'));
  Add(FILE_WRITE_ATTRIBUTES_, _('ghi thuộc tính'));
  Add(WRITE_DAC_, _('đổi quyền'));
  Add(WRITE_OWNER_, _('đổi chủ sở hữu'));
  Add(FILE_READ_DATA_, _('liệt kê / đọc dữ liệu'));
  Add(FILE_EXECUTE_, _('duyệt / chạy'));
  Add(READ_CONTROL_, _('đọc quyền'));
  if Result = '' then
    Result := '0x' + IntToHex(Mask, 6);
end;

function AuditScopeText(Flags: Byte): string;
begin
  case Flags and $0B of     // OI=1, CI=2, IO=8 (bỏ NP=4)
    3: Result := _('thư mục này, thư mục con và file');
    2: Result := _('thư mục này và thư mục con');
    1: Result := _('thư mục này và file');
    11: Result := _('chỉ thư mục con và file');
    10: Result := _('chỉ thư mục con');
    9: Result := _('chỉ file');
  else
    Result := _('chỉ thư mục này');
  end;
  if (Flags and 4) <> 0 then
    Result := Result + _(' (chỉ một cấp)');
end;

function AuditKindText(Flags: Byte): string;
begin
  if (Flags and $C0) = $C0 then
    Result := _('thành công & thất bại')
  else if (Flags and $40) <> 0 then
    Result := _('thành công')
  else if (Flags and $80) <> 0 then
    Result := _('thất bại')
  else
    Result := '?';
end;

function AuditPolicyText(P: Integer): string;
begin
  case P of
    0: Result := _('tắt');
    1: Result := _('bật – thành công');
    2: Result := _('bật – thất bại');
    3: Result := _('bật – thành công & thất bại');
  else
    Result := _('không rõ');
  end;
end;

{ TSecResult }

procedure TSecResult.Add(ACat: Integer; ALevel: TSecLevel; const ARel: string; AIsDir: Boolean; ACount, ASize: Int64;
  const ADetail: string);
var
  n: Integer;
begin
  n := Length(Findings);
  if n >= Max(100, Opt.MaxFindings) then
  begin
    Truncated := True;
    Exit;
  end;
  SetLength(Findings, n + 1);
  Findings[n].Cat := ACat;
  Findings[n].Level := ALevel;
  Findings[n].Rel := ARel;
  Findings[n].IsDir := AIsDir;
  Findings[n].Count := ACount;
  Findings[n].Size := ASize;
  Findings[n].Detail := ADetail;
end;

procedure TSecResult.Msg(const S: string);
begin
  SetLength(Msgs, Length(Msgs) + 1);
  Msgs[High(Msgs)] := S;
end;

function TSecResult.CatCount(C: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Findings) do
    if Findings[i].Cat = C then
      Inc(Result);
end;

function TSecResult.LevelCount(L: TSecLevel): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Findings) do
    if Findings[i].Level = L then
      Inc(Result);
end;

procedure TSecResult.SortFindings;
var
  i, j, k: Integer;
  t: TSecFinding;

  function Before(const A, B: TSecFinding): Boolean;
  begin
    if A.Level <> B.Level then
      Exit(Ord(A.Level) < Ord(B.Level));
    if A.Cat <> B.Cat then
      Exit(A.Cat < B.Cat);
    Result := CompareText(A.Rel, B.Rel) < 0;
  end;

begin
  // sắp xếp chèn theo khối (ổn định) – số phát hiện thường nhỏ; danh sách lớn dùng ShellSort
  if Length(Findings) > 3000 then
  begin
    j := Length(Findings) div 2;
    while j > 0 do
    begin
      for i := j to High(Findings) do
      begin
        t := Findings[i];
        k := i;
        while (k >= j) and Before(t, Findings[k - j]) do
        begin
          Findings[k] := Findings[k - j];
          Dec(k, j);
        end;
        Findings[k] := t;
      end;
      j := j div 2;
    end;
    Exit;
  end;
  for i := 1 to High(Findings) do
  begin
    t := Findings[i];
    j := i - 1;
    while (j >= 0) and Before(t, Findings[j]) do
    begin
      Findings[j + 1] := Findings[j];
      Dec(j);
    end;
    Findings[j + 1] := t;
  end;
end;

{ ---------- dấu hiệu ransomware ---------- }

const
  // đuôi file do các họ mã độc tống tiền phổ biến thêm vào (danh sách tham khảo – có thể báo nhầm)
  RANSOM_EXTS: array[0..71] of string = (
    'locky', 'zepto', 'odin', 'thor', 'aesir', 'osiris', 'cerber', 'cerber2', 'cerber3', 'crypt', 'crypted', 'cryptolocker',
    'encrypted', 'locked', 'wncry', 'wnry', 'wcry', 'wncryt', 'crysis', 'dharma', 'wallet', 'arena', 'phobos', 'makop',
    'djvu', 'djvuu', 'lockbit', 'lockbit3', 'conti', 'ryk', 'ryuk', 'sodinokibi', 'revil', 'maze', 'basta', 'hive',
    'royal', 'akira', 'medusa', 'rhysida', 'clop', 'cl0p', 'babyk', 'babuk', 'ragnar', 'egregor', 'darkside', 'netwalker',
    'gandcrab', 'krab', 'xtbl', 'vvv', 'ccc', 'ecc', 'ezz', 'exx', 'zzz', 'micro', 'ttt', 'aaa', 'abc', 'xyz', 'cry',
    'crinf', 'coded', 'aes256', 'stopdjvu', 'nochance', 'deadbolt', 'blackcat', 'alphv', '8base');

  // đuôi thường gặp – không coi là đuôi lạ khi đứng sau một đuôi tài liệu (baocao.docx.bak…)
  COMMON_EXTS = ' bak old tmp temp orig backup copy sav part crdownload download lnk url zip rar 7z gz txt pdf ' +
    'log xml json csv html htm jpg png gif md5 sha1 sig p7s asc tsv ini cfg 1 2 3 4 5 v1 v2 docx doc xlsx xls pptx ppt ';
  DOC_EXTS = ' doc docx xls xlsx xlsm ppt pptx pdf txt rtf odt ods csv jpg jpeg png gif bmp tif tiff psd ai dwg dxf ' +
    'zip rar 7z mp4 mov avi mp3 wav sql mdb accdb bak pst ost eml msg vsd vsdx xml json html ';

function IsRansomExt(const Ext: string): Boolean;
var
  e: string;
  i: Integer;
begin
  e := LowerCase(Ext);
  if (e <> '') and (e[1] = '.') then
    Delete(e, 1, 1);
  for i := 0 to High(RANSOM_EXTS) do
    if e = RANSOM_EXTS[i] then
      Exit(True);
  Result := False;
end;

function IsRansomNote(const FileName: string): Boolean;
var
  n, e: string;
begin
  n := LowerCase(FileName);
  e := LowerCase(ExtractFileExt(n));
  if Pos(' ' + Copy(e, 2, 9) + ' ', ' txt html htm hta url rtf png bmp jpg ') = 0 then
    Exit(False);
  n := ChangeFileExt(n, '');
  n := StringReplace(StringReplace(StringReplace(n, '-', '_', [rfReplaceAll]), ' ', '_', [rfReplaceAll]), '!', '', [rfReplaceAll]);
  Result := (Pos('decrypt', n) > 0) or (Pos('ransom', n) > 0) or (Pos('restore_my_files', n) > 0) or
    (Pos('recover_files', n) > 0) or (Pos('restore_files', n) > 0) or (Pos('how_to_recover', n) > 0) or
    (Pos('how_to_restore', n) > 0) or (Pos('your_files', n) > 0) or (Pos('files_encrypted', n) > 0) or
    (Pos('read_me_now', n) > 0) or (Pos('help_restore', n) > 0) or (Pos('help_your_files', n) > 0) or
    (n = '_readme') or (n = '#readme') or (n = 'readme_warning') or (Pos('readme_for_', n) > 0) or
    (Pos('_unlock_', n) > 0) or (Pos('unlock_files', n) > 0);
end;

{ ---------- kiểm tra nhanh ---------- }

type
  TQuick = class
    R: TSecResult;
    Opt: TSecOptions;
    Exts: TStringList;           // đuôi lạ hàng loạt: đuôi → số file (Objects) ; ví dụ trong Values
    ExtSample: TStringList;
    Hours: TStringList;          // giờ sửa (yyyymmddhh) → số file
    TopAgg: array[SC_LINK..SC_CLOUD] of TStringList;   // gộp theo thư mục cấp 1: rel → (count,size) trong mảng
    AggCnt, AggSize: array[SC_LINK..SC_CLOUD] of array of Int64;
    procedure AggTop(Cat: Integer; const Rel: string; Size: Int64);
    procedure Walk(N: TDirNode; const Rel, Full: string; FullLen: Integer);
  end;

function JoinRel(const A, B: string): string;
begin
  if A = '' then
    Result := B
  else
    Result := A + PathDelim + B;
end;

function TopOf(const Rel: string): string;
begin
  if Pos(PathDelim, Rel) > 0 then
    Result := Copy(Rel, 1, Pos(PathDelim, Rel) - 1)
  else
    Result := Rel;
end;

procedure TQuick.AggTop(Cat: Integer; const Rel: string; Size: Int64);
var
  k: Integer;
  t: string;
begin
  t := TopOf(Rel);
  k := TopAgg[Cat].IndexOf(t);
  if k < 0 then
  begin
    k := TopAgg[Cat].Add(t);
    SetLength(AggCnt[Cat], k + 1);
    SetLength(AggSize[Cat], k + 1);
    AggCnt[Cat][k] := 0;
    AggSize[Cat][k] := 0;
  end;
  Inc(AggCnt[Cat][k]);
  Inc(AggSize[Cat][k], Size);
end;

function BadName(const Name: string): string;
const
  DEV: array[0..21] of string = ('CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7',
    'COM8', 'COM9', 'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9');
var
  b: string;
  i: Integer;
begin
  Result := '';
  if Name = '' then
    Exit;
  if Name[Length(Name)] = '.' then
    Exit(_('kết thúc bằng dấu chấm'));
  if Name[Length(Name)] = ' ' then
    Exit(_('kết thúc bằng khoảng trắng'));
  if Name[1] = ' ' then
    Exit(_('bắt đầu bằng khoảng trắng'));
  for i := 1 to Length(Name) do
    if Ord(Name[i]) < 32 then
      Exit(_('có ký tự điều khiển'));
  b := UpperCase(Name);
  if Pos('.', b) > 0 then
    b := Copy(b, 1, Pos('.', b) - 1);
  for i := 0 to High(DEV) do
    if b = DEV[i] then
      Exit(_('trùng tên thiết bị của Windows'));
end;

function IsClsidName(const Name: string): Boolean;
var
  p: Integer;
  g: string;
  i: Integer;
begin
  Result := False;
  p := RPos('.{', Name);
  if (p = 0) or (Name[Length(Name)] <> '}') then
    Exit;
  g := Copy(Name, p + 2, Length(Name) - p - 2);
  if Length(g) <> 36 then
    Exit;
  for i := 1 to 36 do
    if i in [9, 14, 19, 24] then
    begin
      if g[i] <> '-' then
        Exit;
    end
    else if not (g[i] in ['0'..'9', 'a'..'f', 'A'..'F']) then
      Exit;
  Result := True;
end;

function IsExecExt(const E: string): Boolean;
begin
  Result := Pos(' ' + LowerCase(Copy(E, 2, 9)) + ' ', ' exe dll scr com pif vbs vbe js jse wsf wsh hta ps1 bat cmd lnk msi jar cpl ') > 0;
end;

function UniLen(const S: string): Integer;
var
  i: Integer;
begin
  // số ký tự UTF-16 (giới hạn MAX_PATH tính theo đơn vị mã UTF-16) – đếm byte không phải byte nối tiếp
  Result := 0;
  for i := 1 to Length(S) do
    if (Ord(S[i]) and $C0) <> $80 then
    begin
      Inc(Result);
      if Ord(S[i]) >= $F0 then
        Inc(Result);   // ký tự ngoài BMP = 2 đơn vị mã UTF-16
    end;
end;

procedure TQuick.Walk(N: TDirNode; const Rel, Full: string; FullLen: Integer);
var
  i, k: Integer;
  f: PFileItem;
  e, e2, base, nm, why, cr, fr: string;
  efsN, hidN, exeN, sysN: Int64;
  efsS, hidS: Int64;
  exeNames, sysNames: string;
  h: string;
  ln: Integer;
  dirLong: Boolean;
begin
  Inc(R.DirsSeen);
  dirLong := FullLen > 247;   // thư mục > 247 ký tự (CreateDirectory giới hạn 248) – báo ở thư mục, không báo từng file
  efsN := 0; efsS := 0; hidN := 0; hidS := 0; exeN := 0; sysN := 0;
  exeNames := ''; sysNames := '';
  for i := 0 to N.FileCount - 1 do
  begin
    f := @N.Files[i];
    if f^.Deleted then
      Continue;
    Inc(R.FilesSeen);
    nm := f^.Name;
    fr := JoinRel(Rel, nm);
    e := LowerCase(ExtractFileExt(nm));
    // 5d – ransomware
    if (e <> '') and IsRansomExt(e) then
    begin
      k := Exts.IndexOf('!' + e);
      if k < 0 then
        k := Exts.AddObject('!' + e, TObject(PtrInt(0)));
      Exts.Objects[k] := TObject(PtrInt(Exts.Objects[k]) + 1);
      if ExtSample.Values['!' + e] = '' then
        ExtSample.Values['!' + e] := fr;
    end
    else if e <> '' then
    begin
      base := ChangeFileExt(nm, '');
      e2 := LowerCase(ExtractFileExt(base));
      if (e2 <> '') and (Pos(' ' + Copy(e2, 2, 9) + ' ', DOC_EXTS) > 0) and (Pos(' ' + Copy(e, 2, 20) + ' ', COMMON_EXTS) = 0) and
        (Pos(' ' + Copy(e, 2, 20) + ' ', DOC_EXTS) = 0) and (Length(e) >= 3) and (Length(e) <= 16) then
      begin
        k := Exts.IndexOf(e);
        if k < 0 then
          k := Exts.AddObject(e, TObject(PtrInt(0)));
        Exts.Objects[k] := TObject(PtrInt(Exts.Objects[k]) + 1);
        if ExtSample.Values[e] = '' then
          ExtSample.Values[e] := fr;
      end;
    end;
    if IsRansomNote(nm) then
      R.Add(SC_RANSOM, slHigh, fr, False, 1, f^.Size, _('tên giống file "hướng dẫn chuộc dữ liệu" của mã độc tống tiền'));
    if f^.MTime > 0 then
    begin
      h := FormatDateTime('yyyymmddhh', f^.MTime);
      k := Hours.IndexOf(h);
      if k < 0 then
        k := Hours.AddObject(h, TObject(PtrInt(0)));
      Hours.Objects[k] := TObject(PtrInt(Hours.Objects[k]) + 1);
    end;
    // 5a – thuộc tính
    if (f^.Attr and FA_ENCRYPTED) <> 0 then
    begin
      Inc(efsN);
      Inc(efsS, f^.Size);
    end;
    if (f^.Attr and FA_HIDDEN) <> 0 then
    begin
      if IsExecExt(e) then
      begin
        Inc(exeN);
        if Length(exeNames) < 200 then
          exeNames := exeNames + IfThen(exeNames <> '', ', ') + nm;
      end
      else if ((f^.Attr and FA_SYSTEM) <> 0) and (Pos(' ' + LowerCase(nm) + ' ', ' desktop.ini thumbs.db ehthumbs.db ehthumbs_vista.db iconcache.db ') = 0) then
      begin
        Inc(sysN);
        if Length(sysNames) < 200 then
          sysNames := sysNames + IfThen(sysNames <> '', ', ') + nm;
      end;
      Inc(hidN);
      Inc(hidS, f^.Size);
    end;
    if (f^.Attr and (FA_OFFLINE or FA_RECALL_OPEN or FA_RECALL_ACCESS)) <> 0 then
      AggTop(SC_CLOUD, Rel, f^.Size)
    else if (f^.Attr and FA_REPARSE) <> 0 then
      AggTop(SC_LINK, Rel, f^.Size);
    if (f^.Attr and (FA_COMPRESSED or FA_SPARSE)) <> 0 then
      AggTop(SC_COMPRESS, Rel, f^.Size);
    why := BadName(nm);
    if why <> '' then
      R.Add(SC_NAME, slLow, fr, False, 1, f^.Size, why);
    if not dirLong then
    begin
      ln := FullLen + 1 + UniLen(nm);
      if ln > 259 then
        R.Add(SC_LONG, slMedium, fr, False, 1, f^.Size, Format(_('%d ký tự'), [ln]));
    end;
  end;
  if efsN > 0 then
    R.Add(SC_EFS, slMedium, Rel, True, efsN, efsS, Format(_('%d file mã hoá EFS trong thư mục này'), [efsN]));
  if exeN > 0 then
    R.Add(SC_HIDDEN, slMedium, Rel, True, exeN, 0, _('file chạy được bị ẩn: ') + exeNames);
  if sysN > 0 then
    R.Add(SC_HIDDEN, slLow, Rel, True, sysN, 0, _('file ẩn + hệ thống: ') + sysNames);
  if dirLong then
    R.Add(SC_LONG, slMedium, Rel, True, N.TotalFiles, N.TotalSize,
      Format(_('thư mục dài %d ký tự – cả nhánh (%s file) vượt giới hạn 260'), [FullLen, FmtInt(N.TotalFiles)]));
  // thư mục con
  for i := 0 to N.DirCount - 1 do
  begin
    nm := N.Dirs[i].Name;
    cr := JoinRel(Rel, nm);
    if IsClsidName(nm) then
      R.Add(SC_CLSID, slHigh, cr, True, N.Dirs[i].TotalFiles, N.Dirs[i].TotalSize,
        _('tên thư mục kết thúc bằng CLSID – Explorer hiện thành đối tượng khác, nội dung bị che'));
    if (N.Dirs[i].Attr and FA_ENCRYPTED) <> 0 then
      R.Add(SC_EFS, slLow, cr, True, 0, 0, _('thư mục bật mã hoá EFS – file mới tạo trong đây sẽ bị mã hoá'));
    if (dfReparse in N.Dirs[i].Flags) or ((N.Dirs[i].Attr and FA_REPARSE) <> 0) then
      R.Add(SC_LINK, slLow, cr, True, 0, 0, _('thư mục là liên kết (junction / symbolic link) – không quét bên trong'))
    else if ((N.Dirs[i].Attr and FA_HIDDEN) <> 0) and ((N.Dirs[i].Attr and FA_SYSTEM) <> 0) and not IsClsidName(nm) then
      R.Add(SC_HIDDEN, slLow, cr, True, N.Dirs[i].TotalFiles, N.Dirs[i].TotalSize, _('thư mục ẩn + hệ thống'));
    why := BadName(nm);
    if why <> '' then
      R.Add(SC_NAME, slLow, cr, True, N.Dirs[i].TotalFiles, N.Dirs[i].TotalSize, why);
    if N.Virtual then   // quét nhiều nguồn: nhánh cấp 1 mang đường dẫn đầy đủ của nguồn
      Walk(N.Dirs[i], cr, ExcludeTrailingPathDelimiter(nm), UniLen(ExcludeTrailingPathDelimiter(nm)))
    else if not dirLong then
      Walk(N.Dirs[i], cr, IncludeTrailingPathDelimiter(Full) + nm, FullLen + 1 + UniLen(nm));
  end;
end;

function SecQuick(Root: TDirNode; const Opt: TSecOptions): TSecResult;
var
  q: TQuick;
  t0: QWord;
  i, c, n: Integer;
  total, hot: Int64;
  e: string;
begin
  t0 := GetTickCount64;
  Result := TSecResult.Create;
  Result.AuditPolicy := -1;
  Result.Opt := Opt;
  Result.When := Now;
  if Root = nil then
    Exit;
  Result.Root := Root.Name;
  q := TQuick.Create;
  try
    q.R := Result;
    q.Opt := Opt;
    q.Exts := TStringList.Create;
    q.Exts.Sorted := True;
    q.ExtSample := TStringList.Create;
    q.Hours := TStringList.Create;
    q.Hours.Sorted := True;
    for c := SC_LINK to SC_CLOUD do
    begin
      q.TopAgg[c] := TStringList.Create;
      q.TopAgg[c].CaseSensitive := True;
    end;
    q.Walk(Root, '', ExcludeTrailingPathDelimiter(Root.Name), UniLen(ExcludeTrailingPathDelimiter(Root.Name)));
    // đuôi của mã độc tống tiền đã biết / đuôi lạ hàng loạt
    for i := 0 to q.Exts.Count - 1 do
    begin
      n := PtrInt(q.Exts.Objects[i]);
      e := q.Exts[i];
      if e[1] <> '!' then
        Continue;
      Delete(e, 1, 1);
      Result.Add(SC_RANSOM, TSecLevel(IfThen(n >= 5, Ord(slHigh), Ord(slMedium))), q.ExtSample.Values['!' + e], False, n, 0,
        Format(_('%d file đuôi %s – đuôi của một họ mã độc tống tiền đã biết'), [n, e]));
    end;
    for i := 0 to q.Exts.Count - 1 do
    begin
      e := q.Exts[i];
      n := PtrInt(q.Exts.Objects[i]);
      if (e[1] <> '!') and (n >= 20) then
        Result.Add(SC_RANSOM, TSecLevel(IfThen(n >= 100, Ord(slHigh), Ord(slMedium))), q.ExtSample.Values[e], False, n, 0,
          Format(_('%d file tài liệu bị thêm cùng đuôi lạ %s (kiểu baocao.docx%s) – dấu hiệu bị mã hoá hàng loạt'), [n, e, e]));
    end;
    // nhiều file bị sửa trong cùng một giờ
    total := Result.FilesSeen;
    for i := 0 to q.Hours.Count - 1 do
    begin
      hot := PtrInt(q.Hours.Objects[i]);
      if (hot >= 1000) and (hot * 100 >= total * 30) then
        Result.Add(SC_RANSOM, slLow, '', True, hot, 0,
          Format(_('%s file (%s%%) bị sửa trong cùng một giờ (%s:00 ngày %s/%s/%s) – có thể do sao chép / khôi phục hàng loạt, hoặc bị mã hoá'),
          [FmtInt(hot), IntToStr(hot * 100 div Max(1, total)), Copy(q.Hours[i], 9, 2), Copy(q.Hours[i], 7, 2),
           Copy(q.Hours[i], 5, 2), Copy(q.Hours[i], 1, 4)]));
    end;
    // gộp theo thư mục cấp 1: liên kết file, nén / thưa, file trên mây
    for c := SC_LINK to SC_CLOUD do
      for i := 0 to q.TopAgg[c].Count - 1 do
        case c of
          SC_LINK: Result.Add(c, slInfo, q.TopAgg[c][i], True, q.AggCnt[c][i], q.AggSize[c][i],
            Format(_('%s file là liên kết / reparse point'), [FmtInt(q.AggCnt[c][i])]));
          SC_COMPRESS: Result.Add(c, slInfo, q.TopAgg[c][i], True, q.AggCnt[c][i], q.AggSize[c][i],
            Format(_('%s file nén NTFS / file thưa'), [FmtInt(q.AggCnt[c][i])]));
          SC_CLOUD: Result.Add(c, slInfo, q.TopAgg[c][i], True, q.AggCnt[c][i], q.AggSize[c][i],
            Format(_('%s file chỉ có trên mây / offline'), [FmtInt(q.AggCnt[c][i])]));
        end;
  finally
    q.Exts.Free;
    q.ExtSample.Free;
    q.Hours.Free;
    for c := SC_LINK to SC_CLOUD do
      q.TopAgg[c].Free;
    q.Free;
  end;
  Result.SortFindings;
  Result.ElapsedMs := GetTickCount64 - t0;
end;

{ ---------- thu thập cho kiểm tra sâu ---------- }

function SecCollect(Root: TDirNode; const Opt: TSecOptions): TSecItemArray;
var
  n: Integer;

  procedure Put(const P, R: string; S: Int64; A: LongWord; D: Boolean);
  begin
    if n = Length(Result) then
      SetLength(Result, Max(1024, n * 2));
    Result[n].Path := P;
    Result[n].Rel := R;
    Result[n].Size := S;
    Result[n].Attr := A;
    Result[n].IsDir := D;
    Inc(n);
  end;

  procedure Walk(N: TDirNode; const Full, Rel: string);
  var
    i: Integer;
    all: Boolean;
  begin
    all := Opt.Ads or Opt.Owners;
    if all and (Rel <> '') then
      Put(Full, Rel, 0, N.Attr, True);
    for i := 0 to N.FileCount - 1 do
      if not N.Files[i].Deleted then
        if all or ((N.Files[i].Attr and FA_ENCRYPTED) <> 0) or SameText(N.Files[i].Name, 'desktop.ini') then
          if (N.Files[i].Attr and (FA_OFFLINE or FA_RECALL_OPEN or FA_RECALL_ACCESS)) = 0 then
            Put(IncludeTrailingPathDelimiter(Full) + N.Files[i].Name, JoinRel(Rel, N.Files[i].Name), N.Files[i].Size,
              N.Files[i].Attr, False);
    for i := 0 to N.DirCount - 1 do
      if not (dfReparse in N.Dirs[i].Flags) then
        if N.Virtual then
          Walk(N.Dirs[i], ExcludeTrailingPathDelimiter(N.Dirs[i].Name), JoinRel(Rel, N.Dirs[i].Name))
        else
          Walk(N.Dirs[i], IncludeTrailingPathDelimiter(Full) + N.Dirs[i].Name, JoinRel(Rel, N.Dirs[i].Name));
  end;

begin
  Result := nil;
  n := 0;
  if Root <> nil then
    Walk(Root, ExcludeTrailingPathDelimiter(Root.Name), '');
  SetLength(Result, n);
end;

{ ---------- kiểm tra sâu ---------- }

{$IFDEF WINDOWS}
type
  TWin32FindStreamData = record
    StreamSize: Int64;
    cStreamName: array[0..MAX_PATH + 36 - 1] of WideChar;
  end;
  TEncCertHash = record
    cbTotalLength: DWORD;
    pUserSid: Pointer;
    pCertBlob: Pointer;
    lpDisplayInformation: PWideChar;
  end;
  PEncCertHash = ^TEncCertHash;
  TEncCertHashList = record
    nCert_Hash: DWORD;
    pUsers: ^PEncCertHash;
  end;
  PEncCertHashList = ^TEncCertHashList;

function XFindFirstStreamW(lpFileName: PWideChar; InfoLevel: Integer; lpFindStreamData: Pointer; dwFlags: DWORD): THandle;
  stdcall; external 'kernel32' name 'FindFirstStreamW';
function XFindNextStreamW(hFindStream: THandle; lpFindStreamData: Pointer): BOOL; stdcall;
  external 'kernel32' name 'FindNextStreamW';
function XQueryUsersOnEncryptedFile(lpFileName: PWideChar; var pUsers: PEncCertHashList): DWORD; stdcall;
  external 'advapi32' name 'QueryUsersOnEncryptedFile';
function XQueryRecoveryAgentsOnEncryptedFile(lpFileName: PWideChar; var pAgents: PEncCertHashList): DWORD; stdcall;
  external 'advapi32' name 'QueryRecoveryAgentsOnEncryptedFile';
procedure XFreeEncryptionCertificateHashList(pHashes: PEncCertHashList); stdcall;
  external 'advapi32' name 'FreeEncryptionCertificateHashList';

{ luồng phụ ngoài luồng chính; Benign = các luồng thường gặp vô hại }
function ListStreams(const Path: string; out Names: string; out Bytes: Int64; out Zone: Boolean): Integer;
var
  h: THandle;
  d: TWin32FindStreamData;
  w: UnicodeString;
  s, l: string;
begin
  Result := 0;
  Names := '';
  Bytes := 0;
  Zone := False;
  w := LongPath(Path);
  h := XFindFirstStreamW(PWideChar(w), 0, @d, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  try
    repeat
      s := UTF8Encode(UnicodeString(PWideChar(@d.cStreamName[0])));
      if (s = '::$DATA') or (s = '') then
        Continue;
      if Copy(s, 1, 1) = ':' then
        Delete(s, 1, 1);
      if RightStr(s, 6) = ':$DATA' then
        SetLength(s, Length(s) - 6);
      l := LowerCase(s);
      if l = 'zone.identifier' then
      begin
        Zone := True;
        Continue;
      end;
      if (l = 'smartscreen') or (Copy(l, 1, 12) = 'com.dropbox.') or (l = 'ms-properties') or (l = 'oecustomproperty') or
        (l = 'afp_afpinfo') or (l = 'afp_resource') or (l = 'encryptable') or (l = 'favicon') or (Copy(l, 1, 10) = 'win32app_') or
        (l = '{4c8cc155-6c1e-11d1-8e41-00c04fb9386d}') or (Copy(l, 1, 6) = 'ms-mot') or (l = 'ms-bgi') or
        (Copy(l, 1, 1) = #5) then
        Continue;   // luồng thông thường của Windows / Office / Dropbox / macOS
      Inc(Result);
      Inc(Bytes, d.StreamSize);
      if Length(Names) < 200 then
        Names := Names + IfThen(Names <> '', ', ') + s + ' (' + FmtSize(d.StreamSize) + ')';
    until not XFindNextStreamW(h, @d);
  finally
    Windows.FindClose(h);
  end;
end;

function CertList(L: PEncCertHashList; const Server: string; out NoName: Integer): string;
var
  i: Integer;
  p: PEncCertHash;
  nm: string;
  info: TPrincipalInfo;
  sid: string;
begin
  Result := '';
  NoName := 0;
  if L = nil then
    Exit;
  for i := 0 to Integer(L^.nCert_Hash) - 1 do
  begin
    p := PEncCertHash(PPointer(PByte(L^.pUsers) + i * SizeOf(Pointer))^);
    nm := '';
    if (p <> nil) and (p^.pUserSid <> nil) then
    begin
      sid := SidPtrToStr(p^.pUserSid);
      if sid <> '' then
      begin
        info := ResolveSid(sid, Server);
        if info.Resolved then
          nm := info.Account
        else
          Inc(NoName);
      end;
    end;
    if (nm = '') and (p <> nil) and (p^.lpDisplayInformation <> nil) then
      nm := UTF8Encode(UnicodeString(p^.lpDisplayInformation));
    if nm <> '' then
      Result := Result + IfThen(Result <> '', ', ') + nm;
  end;
end;
{$ELSE}

{$IFDEF DARWIN}
{ macOS: getxattr / listxattr có thêm vị trí & tuỳ chọn; XATTR_NOFOLLOW = 1 (như lgetxattr / llistxattr của Linux) }
function XGetxattrMac(Path, Name: PChar; Value: Pointer; Size: PtrUInt; Position: Cardinal; Options: Integer): PtrInt; cdecl; external 'c' name 'getxattr';
function XLGetXattr(Path, Name: PChar; Value: Pointer; Size: PtrUInt): PtrInt;
begin
  Result := XGetxattrMac(Path, Name, Value, Size, 0, 1);
end;
function XListxattrMac(Path: PChar; List: PChar; Size: PtrUInt; Options: Integer): PtrInt; cdecl; external 'c' name 'listxattr';
function XLListXattr(Path: PChar; List: PChar; Size: PtrUInt): PtrInt;
begin
  Result := XListxattrMac(Path, List, Size, 1);
end;
{$ELSE}
function XLListXattr(Path: PChar; List: PChar; Size: PtrUInt): PtrInt; cdecl; external 'c' name 'llistxattr';
function XLGetXattr(Path, Name: PChar; Value: Pointer; Size: PtrUInt): PtrInt; cdecl; external 'c' name 'lgetxattr';
{$ENDIF}

{ Linux / NAS: luồng phụ Windows lưu thành thuộc tính mở rộng (xattr) khi chia sẻ qua Samba (vfs_streams_xattr:
  "user.DosStream.<tên>:$DATA") + các xattr "user.*" khác ngoài loại thông thường (DOSATTRIB, macOS, Synology…) }
function ListStreams(const Path: string; out Names: string; out Bytes: Int64; out Zone: Boolean): Integer;
var
  buf: array of Char;
  n, sz: PtrInt;
  p: PChar;
  s, l, shown: string;
begin
  Result := 0;
  Names := '';
  Bytes := 0;
  Zone := False;
  n := XLListXattr(PChar(Path), nil, 0);
  if n <= 0 then
    Exit;
  SetLength(buf, n + 1);
  n := XLListXattr(PChar(Path), @buf[0], n);
  if n <= 0 then
    Exit;
  buf[n] := #0;
  p := @buf[0];
  while p < @buf[n] do
  begin
    s := StrPas(p);
    Inc(p, Length(s) + 1);
    if Copy(s, 1, 5) <> 'user.' then
      Continue;            // system.* / security.* / trusted.* = ACL, SELinux… – không phải dữ liệu
    l := LowerCase(s);
    if Copy(l, 1, 15) = 'user.dosstream.' then
    begin
      shown := Copy(s, 16, MaxInt);
      if RightStr(shown, 6) = ':$DATA' then
        SetLength(shown, Length(shown) - 6);
      l := LowerCase(shown);
      if l = 'zone.identifier' then
      begin
        Zone := True;
        Continue;
      end;
      if (l = 'smartscreen') or (Copy(l, 1, 12) = 'com.dropbox.') or (l = 'afp_afpinfo') or (l = 'afp_resource') or
        (l = 'ms-properties') or (l = 'encryptable') or (l = 'favicon') then
        Continue;
    end
    else
    begin
      if (l = 'user.dosattrib') or (Copy(l, 1, 14) = 'user.com.apple') or (Copy(l, 1, 9) = 'user.xdg.') or
        (Copy(l, 1, 9) = 'user.syno') or (l = 'user.mime_type') or (Copy(l, 1, 13) = 'user.org.netatalk') or
        (Copy(l, 1, 13) = 'user.baloo.') or (l = 'user.checksum') then
        Continue;
      shown := 'xattr ' + Copy(s, 6, MaxInt);
    end;
    sz := XLGetXattr(PChar(Path), PChar(s), nil, 0);
    Inc(Result);
    if sz > 0 then
      Inc(Bytes, sz);
    if Length(Names) < 200 then
      Names := Names + IfThen(Names <> '', ', ') + shown + ' (' + FmtSize(Max(0, sz)) + ')';
  end;
end;

{$ENDIF}

function ReadDesktopIniClsid(const Path: string): string;
var
  h: THandle;
  n: Int64;
  b: RawByteString;
  u: UnicodeString;
  L: TStringList;
  i: Integer;
  k, s: string;
begin
  Result := '';
  {$IFDEF WINDOWS}
  h := CreateFileW(PWideChar(LongPath(Path)), GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
    nil, OPEN_EXISTING, 0, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  {$ELSE}
  h := FileOpen(Path, fmOpenRead or fmShareDenyNone);
  if h = THandle(-1) then
    Exit;
  {$ENDIF}
  try
    n := FileSeek(h, Int64(0), fsFromEnd);
    if (n <= 0) or (n > 65536) then
      Exit;
    FileSeek(h, Int64(0), fsFromBeginning);
    SetLength(b, n);
    if FileRead(h, b[1], n) <> n then
      Exit;
  finally
    {$IFDEF WINDOWS}
    CloseHandle(h);
    {$ELSE}
    FileClose(h);
    {$ENDIF}
  end;
  if (Length(b) >= 2) and (b[1] = #$FF) and (b[2] = #$FE) then
  begin
    SetLength(u, (Length(b) - 2) div 2);
    if Length(u) > 0 then
      Move(b[3], u[1], Length(u) * 2);
    s := UTF8Encode(u);
  end
  else
    s := string(b);
  L := TStringList.Create;
  try
    L.Text := s;
    for i := 0 to L.Count - 1 do
    begin
      k := LowerCase(Trim(Copy(L[i], 1, Pos('=', L[i] + '=') - 1)));
      if (k = 'clsid') or (k = 'clsid2') or (k = 'uiclsid') then
        Result := Result + IfThen(Result <> '', '; ') + Trim(L[i]);
    end;
  finally
    L.Free;
  end;
end;

procedure SecDeep(R: TSecResult; const Items: TSecItemArray; Progress: TSecProgress; var Cancel: Boolean);
var
  i, k: Integer;
  t0, last: QWord;
  own: TStringList;
  sid, server, s: string;
  info: TPrincipalInfo;
  tmp: TSecOwner;
  names: string;
  bytes: Int64;
  zone: Boolean;
  cnt: Integer;
  {$IFDEF WINDOWS}
  users, agents: string;
  noName: Integer;
  pl: PEncCertHashList;
  w: UnicodeString;
  efsDirs: TStringList;
  {$ENDIF}
  aud: TAuditEntryArray;
  audErr: LongWord;
  audNames: TStringList;
  audDenied: Boolean;
  audTried: Integer;

  function AudAccount(const ASid: string): string;
  var
    j: Integer;
    pi: TPrincipalInfo;
  begin
    j := audNames.IndexOfName(ASid);
    if j >= 0 then
      Exit(audNames.ValueFromIndex[j]);
    pi := ResolveSid(ASid, server);
    if pi.Resolved then
      Result := IfThen(pi.Account <> '', pi.Account, pi.Name)
    else
      Result := ASid;
    audNames.Add(ASid + '=' + Result);
  end;

  { đọc SACL một thư mục; OnlyExplicit = bỏ mục kế thừa (thư mục con) }
  procedure AudDir(const Path, Rel: string; OnlyExplicit: Boolean);
  var
    j, cnt: Integer;
    d: string;
  begin
    if audDenied then
      Exit;
    Inc(audTried);
    if not ReadSacl(Path, aud, audErr) then
    begin
      if (audErr = 1314) or (audErr = 5) then   // ERROR_PRIVILEGE_NOT_HELD / ACCESS_DENIED
      begin
        audDenied := True;
        R.Msg(_('Không đọc được Auditing (SACL) – cần chạy quyền quản trị (SeSecurityPrivilege).'));
      end;
      Exit;
    end;
    R.AuditRead := True;
    cnt := 0;
    for j := 0 to High(aud) do
    begin
      if OnlyExplicit and ((aud[j].Flags and $10) <> 0) then
        Continue;
      Inc(cnt);
      Inc(R.AuditEntries);
      d := AudAccount(aud[j].Sid) + ': ' + AuditMaskText(aud[j].Mask) + ' – ' + AuditKindText(aud[j].Flags) + ' – ' +
        AuditScopeText(aud[j].Flags) + IfThen((aud[j].Flags and $10) <> 0, _(' (kế thừa)'));
      R.Add(SC_AUDIT, slInfo, Rel, True, 1, 0, d);
    end;
    if cnt > 0 then
      Inc(R.AuditDirs);
  end;

  procedure OwnAdd(const ASid: string; const It: TSecItem);
  var
    j: Integer;
  begin
    // own: SID → chỉ số trong R.Owners (Objects) – danh sách sắp xếp để tìm nhanh
    j := own.IndexOf(ASid);
    if j < 0 then
    begin
      SetLength(R.Owners, Length(R.Owners) + 1);
      R.Owners[High(R.Owners)].Sid := ASid;
      own.AddObject(ASid, TObject(PtrInt(High(R.Owners))));
      j := High(R.Owners);
    end
    else
      j := PtrInt(own.Objects[j]);
    if It.IsDir then
      Inc(R.Owners[j].Dirs)
    else
    begin
      Inc(R.Owners[j].Files);
      Inc(R.Owners[j].Size, It.Size);
    end;
  end;

begin
  t0 := GetTickCount64;
  last := 0;
  server := ServerOfPath(R.Root);
  own := TStringList.Create;
  own.Sorted := True;
  {$IFDEF WINDOWS}
  efsDirs := TStringList.Create;
  {$ENDIF}
  audNames := TStringList.Create;
  audDenied := False;
  audTried := 0;
  try
    R.Owners := nil;
    R.AuditDirs := 0;
    R.AuditEntries := 0;
    EnableSecurityPrivilege;
    AudDir(R.Root, '', False);     // thư mục gốc: cả mục kế thừa (như thẻ Auditing)
    for i := 0 to High(Items) do
    begin
      if Cancel then
      begin
        R.Partial := True;
        Break;
      end;
      if Assigned(Progress) and (GetTickCount64 - last > 200) then
      begin
        last := GetTickCount64;
        Progress(i, Length(Items), Items[i].Path);
      end;
      // ADS (Windows: luồng NTFS · Linux / NAS: xattr của Samba)
      if R.Opt.Ads then
      begin
        Inc(R.AdsChecked);
        cnt := ListStreams(Items[i].Path, names, bytes, zone);
        if zone then
          Inc(R.ZoneFiles);
        if cnt > 0 then
          R.Add(SC_ADS, TSecLevel(IfThen(bytes >= 1024 * 1024, Ord(slHigh), Ord(slMedium))), Items[i].Rel, Items[i].IsDir,
            cnt, bytes, _('luồng phụ: ') + names);
      end;
      {$IFDEF WINDOWS}
      // EFS: người mở được & tác nhân khôi phục
      if (not Items[i].IsDir) and ((Items[i].Attr and FA_ENCRYPTED) <> 0) and (R.EfsChecked < 5000) then
      begin
        Inc(R.EfsChecked);
        w := LongPath(Items[i].Path);
        users := '';
        agents := '';
        pl := nil;
        if XQueryUsersOnEncryptedFile(PWideChar(w), pl) = 0 then
        begin
          users := CertList(pl, server, noName);
          XFreeEncryptionCertificateHashList(pl);
        end;
        pl := nil;
        if XQueryRecoveryAgentsOnEncryptedFile(PWideChar(w), pl) = 0 then
        begin
          if pl <> nil then
          begin
            agents := CertList(pl, server, noName);
            if (agents = '') and (pl^.nCert_Hash > 0) then
              agents := IntToStr(pl^.nCert_Hash);
            XFreeEncryptionCertificateHashList(pl);
          end;
        end;
        s := ExtractFileDir(Items[i].Rel);
        k := efsDirs.IndexOf(s);
        if k < 0 then
        begin
          efsDirs.Add(s);
          if agents = '' then
            R.Add(SC_EFS, slHigh, Items[i].Rel, False, 1, Items[i].Size,
              _('KHÔNG có tác nhân khôi phục (DRA) – mất chứng chỉ của người mã hoá là mất file') +
              IfThen(users <> '', _(' · người mở được: ') + users))
          else
            R.Add(SC_EFS, slInfo, Items[i].Rel, False, 1, Items[i].Size,
              _('người mở được: ') + IfThen(users <> '', users, '?') + _(' · tác nhân khôi phục: ') + agents);
        end;
      end;
      {$ENDIF}
      // desktop.ini có CLSID
      if (not Items[i].IsDir) and SameText(ExtractFileName(Items[i].Path), 'desktop.ini') then
      begin
        s := ReadDesktopIniClsid(Items[i].Path);
        if s <> '' then
          R.Add(SC_CLSID, slHigh, ExtractFileDir(Items[i].Rel), True, 0, 0,
            _('desktop.ini đổi cách Explorer hiển thị thư mục: ') + s);
      end;
      // Auditing đặt riêng ở thư mục con (tối đa 5.000 thư mục)
      if Items[i].IsDir and (audTried < 5000) then
        AudDir(Items[i].Path, Items[i].Rel, True);
      // chủ sở hữu
      if R.Opt.Owners then
        if ReadOwner(Items[i].Path, sid) and (sid <> '') then
        begin
          Inc(R.OwnerChecked);
          OwnAdd(sid, Items[i]);
        end;
    end;
    // Auditing: đối chiếu chính sách "Audit File System"
    R.AuditPolicy := FileSystemAuditPolicy;
    if R.AuditRead then
    begin
      if (R.AuditEntries > 0) and (R.AuditPolicy = 0) then
        R.Add(SC_AUDIT, slMedium, '', True, R.AuditEntries, 0,
          _('Có đặt Auditing nhưng chính sách "Audit File System" đang TẮT – Windows không ghi nhật ký. Bật bằng auditpol /set /subcategory:"File System" /success:enable /failure:enable hoặc Group Policy › Advanced Audit Policy › Object Access.'))
      else if R.AuditEntries = 0 then
        R.Add(SC_AUDIT, slLow, '', True, 0, 0,
          _('Chưa đặt Auditing cho thư mục – không truy được ai đã xoá / sửa / đổi quyền file') +
          IfThen(R.AuditPolicy >= 0, _(' · chính sách Audit File System: ') + AuditPolicyText(R.AuditPolicy)));
    end;
    // tên chủ sở hữu, SID mồ côi
    for k := 0 to High(R.Owners) do
    begin
      if Cancel then
        Break;
      info := ResolveSid(R.Owners[k].Sid, server);
      R.Owners[k].Orphan := not info.Resolved and (Copy(R.Owners[k].Sid, 1, 4) = 'S-1-');
      if info.Resolved then
        R.Owners[k].Account := IfThen(info.Account <> '', info.Account, info.Name)
      else
        R.Owners[k].Account := R.Owners[k].Sid;
      if (info.Display <> '') and (info.Display <> info.Name) then
        R.Owners[k].Account := R.Owners[k].Account + ' (' + info.Display + ')';
      if R.Owners[k].Orphan then
        R.Add(SC_OWNER, slMedium, '', True, R.Owners[k].Files + R.Owners[k].Dirs, R.Owners[k].Size,
          Format(_('%s là chủ sở hữu của %s file, %s thư mục – tài khoản đã bị xoá'),
          [R.Owners[k].Sid, FmtInt(R.Owners[k].Files), FmtInt(R.Owners[k].Dirs)]));
    end;
    // chủ sở hữu: nhiều dung lượng trước
    for i := 1 to High(R.Owners) do
    begin
      tmp := R.Owners[i];
      k := i - 1;
      while (k >= 0) and (R.Owners[k].Size < tmp.Size) do
      begin
        R.Owners[k + 1] := R.Owners[k];
        Dec(k);
      end;
      R.Owners[k + 1] := tmp;
    end;
  finally
    own.Free;
    audNames.Free;
    {$IFDEF WINDOWS}
    efsDirs.Free;
    {$ENDIF}
  end;
  R.DeepDone := not R.Partial;
  R.SortFindings;
  R.ElapsedMs := R.ElapsedMs + Int64(GetTickCount64 - t0);
end;

procedure WriteSecCsv(R: TSecResult; const FileName: string; Sep: Char);
var
  L: TStringList;
  i: Integer;
  fs: TFileStream;
  s: string;

  function Q(const V: string): string;
  begin
    if (Pos(Sep, V) > 0) or (Pos('"', V) > 0) or (Pos(#10, V) > 0) then
      Result := '"' + StringReplace(V, '"', '""', [rfReplaceAll]) + '"'
    else
      Result := V;
  end;

begin
  L := TStringList.Create;
  try
    L.Add(Q(_('Mức')) + Sep + Q(_('Loại vấn đề')) + Sep + Q(_('Đường dẫn')) + Sep + Q(_('Số mục')) + Sep + Q(_('Dung lượng (byte)')) +
      Sep + Q(_('Chi tiết')));
    for i := 0 to High(R.Findings) do
      with R.Findings[i] do
        L.Add(Q(SecLevelName(Level)) + Sep + Q(SecCatName(Cat)) + Sep +
          Q(IfThen(Rel = '', R.Root, IncludeTrailingPathDelimiter(R.Root) + Rel)) + Sep + IntToStr(Count) + Sep +
          IntToStr(Size) + Sep + Q(Detail));
    s := #$EF#$BB#$BF + L.Text;
    fs := TFileStream.Create(FileName, fmCreate);
    try
      fs.WriteBuffer(s[1], Length(s));
    finally
      fs.Free;
    end;
  finally
    L.Free;
  end;
end;

end.
