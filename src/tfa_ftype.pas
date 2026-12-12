{ tFolderAudit – Tìm file › Theo loại.
  Cơ bản (miễn phí): nhóm file theo đuôi (Video, Ảnh, Nhạc, Tài liệu…) – lấy từ kết quả quét, không đọc file.
  Nâng cao "Nhận diện loại thật" (PRO): đọc 64 KB đầu mỗi file, nhận diện theo chữ ký (magic bytes – kiểu lệnh `file`):
  phát hiện đuôi sai (file đã đổi đuôi), không đuôi, giả dạng (chương trình mang đuôi ảnh / tài liệu, tên hai đuôi, ký tự đảo
  chiều), nội dung không khớp đuôi (hỏng / có thể bị mã hoá); kèm thông tin ảnh (cỡ, ngày chụp, máy ảnh) & video (cỡ, thời lượng).
  Không phụ thuộc LCL (dùng chung giao diện, dòng lệnh, bản NAS). KHÔNG dùng UnicodeString (bản Linux không có widestring manager). }
unit tfa_ftype;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model;

const
  FT_HEAD = 65536;          // số byte đầu file đọc để nhận diện

  // trạng thái sau khi nhận diện
  TS_NONE = 0;              // chưa nhận diện (chế độ cơ bản)
  TS_OK = 1;                // đúng loại
  TS_WRONG = 2;             // đuôi sai (đã đổi đuôi)
  TS_NOEXT = 3;             // không có đuôi
  TS_DISGUISE = 4;          // giả dạng (chương trình mang đuôi ảnh / tài liệu…)
  TS_MISMATCH = 5;          // nội dung không khớp đuôi (hỏng / bị mã hoá?)
  TS_UNKNOWN = 6;           // không nhận diện được (đuôi không có chữ ký chắc chắn)
  TS_EMPTY = 7;             // 0 byte
  TS_SKIP = 8;              // không đọc (chỉ trên mây, đang khoá, lỗi)
  TS_LAST = 8;

  // lọc trạng thái (ô "Hiện")
  TF_ALL = 0; TF_ISSUES = 1; TF_WRONG = 2; TF_NOEXT = 3; TF_DISGUISE = 4; TF_MISMATCH = 5; TF_SKIP = 6;

  FF_DANGER = 1;            // chương trình / script / lối tắt
  FF_LENIENT = 2;           // định dạng hay mang đuôi riêng của phần mềm (SQLite, ZIP, gzip, văn bản…) – không báo đuôi lạ

type
  TFtGroupDef = record
    Key: string;            // khoá dòng lệnh: video, image…
    Name: string;           // tên (chưa dịch)
    Exts: string;           // ' mp4 mkv … ' (có khoảng trắng hai đầu)
  end;

  TFtRealDef = record
    Key: string;            // mã loại: jpg, mp4, docx, exe…
    Name: string;           // mô tả (chưa dịch)
    Group: string;          // khoá nhóm
    Exts: string;           // các đuôi hợp lệ, đuôi đầu là đuôi chuẩn (dùng khi sửa đuôi)
    Flags: Integer;
  end;

  TFtItem = record
    Dir: TDirNode;
    Idx: Integer;
    Ext: string;            // đuôi (chữ thường, không dấu chấm)
    ExtGroup: Integer;      // nhóm theo đuôi (-1 = Khác)
    Real: Integer;          // chỉ số FT_REAL (-1 = không nhận diện được)
    Status: Integer;        // TS_*
    Info: string;           // VD "4032×3024 · 12/05/2024 · Canon EOS R6"
    Note: string;           // giải thích trạng thái
  end;
  PFtItem = ^TFtItem;
  TFtItemArray = array of TFtItem;

  TFtOptions = record
    Groups: string;         // khoá nhóm ngăn cách "," hoặc ";" (rỗng = mọi nhóm)
    MinSize: Int64;
    Real: Boolean;          // nhận diện loại thật (PRO)
    UseCache: Boolean;
  end;

  TFtProgress = procedure(Done, Total, Bytes: Int64) of object;

const
  FT_GROUPS: array[0..17] of TFtGroupDef = (
    (Key: 'video'; Name: 'Video';
     Exts: ' mp4 m4v mov mkv webm avi wmv flv mpg mpeg m2v ts mts m2ts 3gp 3g2 vob rmvb rm ogv asf divx f4v mxf '),
    (Key: 'image'; Name: 'Ảnh';
     Exts: ' jpg jpeg jpe jfif png apng gif bmp dib tif tiff webp heic heif avif ico cur jxl svg emf wmf raw cr2 cr3 nef nrw arw srf sr2 dng orf rw2 raf pef srw x3f '),
    (Key: 'audio'; Name: 'Nhạc & âm thanh';
     Exts: ' mp3 mp2 wav flac aac m4a m4b ogg oga opus wma mid midi kar aif aiff aifc amr ape wv '),
    (Key: 'doc'; Name: 'Văn bản';
     Exts: ' doc docx docm dot dotx dotm odt ott rtf txt md wpd wps pages '),
    (Key: 'sheet'; Name: 'Bảng tính';
     Exts: ' xls xlsx xlsm xlsb xlt xltx xltm ods ots csv numbers '),
    (Key: 'slide'; Name: 'Trình chiếu';
     Exts: ' ppt pptx pptm pps ppsx pot potx odp otp key '),
    (Key: 'pdf'; Name: 'PDF & XPS';
     Exts: ' pdf xps oxps '),
    (Key: 'ebook'; Name: 'Sách điện tử';
     Exts: ' epub mobi azw azw3 djvu fb2 cbz cbr '),
    (Key: 'archive'; Name: 'Nén';
     Exts: ' zip zipx rar 7z tar gz tgz bz2 tbz2 tbz xz txz zst lz lzma cab arj '),
    (Key: 'disk'; Name: 'Đĩa ảo & ISO';
     Exts: ' iso img vhd vhdx avhdx vmdk qcow qcow2 vdi wim esd swm dmg ova '),
    (Key: 'backup'; Name: 'Bản sao lưu';
     Exts: ' bak bkf tib tibx vbk vib vrb bac backup old '),
    (Key: 'email'; Name: 'Email';
     Exts: ' pst ost eml msg mbox emlx '),
    (Key: 'db'; Name: 'Cơ sở dữ liệu';
     Exts: ' mdf ldf ndf db sqlite sqlite3 db3 mdb accdb dbf frm ibd myd myi fdb gdb sdf '),
    (Key: 'exe'; Name: 'Chương trình & cài đặt';
     Exts: ' exe msi msp msix msixbundle appx appxbundle dll sys ocx scr com cpl drv efi apk aab ipa jar deb rpm pkg '),
    (Key: 'script'; Name: 'Script & lối tắt';
     Exts: ' bat cmd ps1 psm1 vbs vbe js jse wsf wsh hta sh lnk url reg scf '),
    (Key: 'code'; Name: 'Mã nguồn & cấu hình';
     Exts: ' pas pp lpr lpi dfm lfm ts tsx jsx java c cpp cc h hpp cs go rs php py pl rb css scss less sql json xml yaml yml html htm ini cfg conf toml '),
    (Key: 'font'; Name: 'Font';
     Exts: ' ttf otf ttc woff woff2 fon '),
    (Key: 'design'; Name: 'Thiết kế & CAD';
     Exts: ' psd psb ai eps indd dwg dxf skp blend fig xd sketch cdr '));

  // loại thật nhận diện được (đuôi đầu = đuôi chuẩn khi sửa đuôi)
  FT_REAL: array[0..67] of TFtRealDef = (
    (Key: 'jpg'; Name: 'Ảnh JPEG'; Group: 'image'; Exts: ' jpg jpeg jpe jfif jif '; Flags: 0),
    (Key: 'png'; Name: 'Ảnh PNG'; Group: 'image'; Exts: ' png apng '; Flags: 0),
    (Key: 'gif'; Name: 'Ảnh GIF'; Group: 'image'; Exts: ' gif '; Flags: 0),
    (Key: 'bmp'; Name: 'Ảnh BMP'; Group: 'image'; Exts: ' bmp dib '; Flags: 0),
    (Key: 'tif'; Name: 'Ảnh TIFF / RAW'; Group: 'image'; Exts: ' tif tiff cr2 nef nrw arw srf sr2 dng orf rw2 pef srw raw 3fr erf kdc mos '; Flags: 0),
    (Key: 'webp'; Name: 'Ảnh WebP'; Group: 'image'; Exts: ' webp '; Flags: 0),
    (Key: 'heic'; Name: 'Ảnh HEIC (iPhone)'; Group: 'image'; Exts: ' heic heif hif '; Flags: 0),
    (Key: 'avif'; Name: 'Ảnh AVIF'; Group: 'image'; Exts: ' avif '; Flags: 0),
    (Key: 'cr3'; Name: 'Ảnh RAW Canon CR3'; Group: 'image'; Exts: ' cr3 '; Flags: 0),
    (Key: 'ico'; Name: 'Biểu tượng ICO'; Group: 'image'; Exts: ' ico cur '; Flags: 0),
    (Key: 'psd'; Name: 'Photoshop PSD'; Group: 'design'; Exts: ' psd psb '; Flags: 0),
    (Key: 'mp4'; Name: 'Video MP4'; Group: 'video'; Exts: ' mp4 m4v m4a m4b m4p f4v f4a mov 3gp 3g2 mj2 dash ismv '; Flags: 0),
    (Key: 'mov'; Name: 'Video QuickTime MOV'; Group: 'video'; Exts: ' mov qt mp4 m4v '; Flags: 0),
    (Key: 'm4a'; Name: 'Âm thanh M4A / AAC'; Group: 'audio'; Exts: ' m4a m4b m4p m4r mp4 aac '; Flags: 0),
    (Key: '3gp'; Name: 'Video 3GP'; Group: 'video'; Exts: ' 3gp 3g2 3gpp mp4 '; Flags: 0),
    (Key: 'mkv'; Name: 'Video Matroska MKV'; Group: 'video'; Exts: ' mkv mka mk3d webm '; Flags: 0),
    (Key: 'webm'; Name: 'Video WebM'; Group: 'video'; Exts: ' webm mkv weba '; Flags: 0),
    (Key: 'avi'; Name: 'Video AVI'; Group: 'video'; Exts: ' avi divx '; Flags: 0),
    (Key: 'wmv'; Name: 'Video / âm thanh Windows Media'; Group: 'video'; Exts: ' wmv wma asf dvr-ms '; Flags: 0),
    (Key: 'flv'; Name: 'Video Flash FLV'; Group: 'video'; Exts: ' flv '; Flags: 0),
    (Key: 'mpg'; Name: 'Video MPEG'; Group: 'video'; Exts: ' mpg mpeg vob mod m2v m1v mpe dat '; Flags: 0),
    (Key: 'ts'; Name: 'Video MPEG-TS'; Group: 'video'; Exts: ' ts mts m2ts m2t tsv tod '; Flags: 0),
    (Key: 'rmvb'; Name: 'Video RealMedia'; Group: 'video'; Exts: ' rmvb rm ra '; Flags: 0),
    (Key: 'wav'; Name: 'Âm thanh WAV'; Group: 'audio'; Exts: ' wav wave '; Flags: 0),
    (Key: 'mp3'; Name: 'Âm thanh MP3'; Group: 'audio'; Exts: ' mp3 mp2 mpga '; Flags: 0),
    (Key: 'aac'; Name: 'Âm thanh AAC'; Group: 'audio'; Exts: ' aac adts m4a '; Flags: 0),
    (Key: 'flac'; Name: 'Âm thanh FLAC'; Group: 'audio'; Exts: ' flac '; Flags: 0),
    (Key: 'ogg'; Name: 'Âm thanh / video Ogg'; Group: 'audio'; Exts: ' ogg oga ogv opus spx '; Flags: 0),
    (Key: 'mid'; Name: 'Nhạc MIDI'; Group: 'audio'; Exts: ' mid midi kar rmi '; Flags: 0),
    (Key: 'aiff'; Name: 'Âm thanh AIFF'; Group: 'audio'; Exts: ' aiff aif aifc '; Flags: 0),
    (Key: 'amr'; Name: 'Âm thanh AMR (ghi âm)'; Group: 'audio'; Exts: ' amr '; Flags: 0),
    (Key: 'pdf'; Name: 'Tài liệu PDF'; Group: 'pdf'; Exts: ' pdf ai '; Flags: 0),
    (Key: 'docx'; Name: 'Word (docx)'; Group: 'doc'; Exts: ' docx docm dotx dotm '; Flags: 0),
    (Key: 'xlsx'; Name: 'Excel (xlsx)'; Group: 'sheet'; Exts: ' xlsx xlsm xltx xltm xlsb xlam '; Flags: 0),
    (Key: 'pptx'; Name: 'PowerPoint (pptx)'; Group: 'slide'; Exts: ' pptx pptm ppsx ppsm potx potm '; Flags: 0),
    (Key: 'vsdx'; Name: 'Visio (vsdx)'; Group: 'design'; Exts: ' vsdx vsdm vstx '; Flags: 0),
    (Key: 'odt'; Name: 'OpenDocument văn bản'; Group: 'doc'; Exts: ' odt ott '; Flags: 0),
    (Key: 'ods'; Name: 'OpenDocument bảng tính'; Group: 'sheet'; Exts: ' ods ots '; Flags: 0),
    (Key: 'odp'; Name: 'OpenDocument trình chiếu'; Group: 'slide'; Exts: ' odp otp '; Flags: 0),
    (Key: 'epub'; Name: 'Sách EPUB'; Group: 'ebook'; Exts: ' epub '; Flags: 0),
    (Key: 'apk'; Name: 'Ứng dụng Android APK'; Group: 'exe'; Exts: ' apk aab xapk '; Flags: 0),
    (Key: 'jar'; Name: 'Java JAR'; Group: 'exe'; Exts: ' jar war ear '; Flags: 0),
    (Key: 'doc'; Name: 'Office 97–2003 (doc / xls / ppt / msg / msi…)'; Group: 'doc';
     Exts: ' doc dot xls xlt xla ppt pps pot msg vsd vss pub msi msp mst wps db mpp '; Flags: FF_LENIENT),
    (Key: 'rtf'; Name: 'Văn bản RTF'; Group: 'doc'; Exts: ' rtf doc '; Flags: 0),
    (Key: 'zip'; Name: 'Nén ZIP'; Group: 'archive';
     Exts: ' zip zipx docx docm dotx xlsx xlsm xltx pptx pptm ppsx odt ods odp odg epub apk aab jar war ipa vsdx xps oxps kmz 3mf cbz nupkg vsix whl xpi appx appxbundle msix msixbundle sketch fig '; Flags: FF_LENIENT),
    (Key: 'rar'; Name: 'Nén RAR'; Group: 'archive'; Exts: ' rar cbr '; Flags: 0),
    (Key: '7z'; Name: 'Nén 7-Zip'; Group: 'archive'; Exts: ' 7z '; Flags: 0),
    (Key: 'gz'; Name: 'Nén gzip'; Group: 'archive'; Exts: ' gz tgz gzip svgz '; Flags: FF_LENIENT),
    (Key: 'bz2'; Name: 'Nén bzip2'; Group: 'archive'; Exts: ' bz2 tbz2 tbz '; Flags: 0),
    (Key: 'xz'; Name: 'Nén xz'; Group: 'archive'; Exts: ' xz txz '; Flags: 0),
    (Key: 'zst'; Name: 'Nén Zstandard'; Group: 'archive'; Exts: ' zst tzst '; Flags: FF_LENIENT),
    (Key: 'cab'; Name: 'Nén CAB'; Group: 'archive'; Exts: ' cab msu '; Flags: 0),
    (Key: 'tar'; Name: 'Gói TAR'; Group: 'archive'; Exts: ' tar '; Flags: 0),
    (Key: 'iso'; Name: 'Ảnh đĩa ISO'; Group: 'disk'; Exts: ' iso img udf '; Flags: 0),
    (Key: 'vhdx'; Name: 'Đĩa ảo VHD / VHDX'; Group: 'disk'; Exts: ' vhdx avhdx vhd avhd '; Flags: 0),
    (Key: 'vmdk'; Name: 'Đĩa ảo VMware VMDK'; Group: 'disk'; Exts: ' vmdk '; Flags: 0),
    (Key: 'qcow2'; Name: 'Đĩa ảo QCOW2'; Group: 'disk'; Exts: ' qcow2 qcow img '; Flags: 0),
    (Key: 'wim'; Name: 'Ảnh Windows WIM'; Group: 'disk'; Exts: ' wim esd swm '; Flags: 0),
    (Key: 'pst'; Name: 'Hộp thư Outlook PST / OST'; Group: 'email'; Exts: ' pst ost '; Flags: 0),
    (Key: 'sqlite'; Name: 'Cơ sở dữ liệu SQLite'; Group: 'db'; Exts: ' sqlite sqlite3 db db3 s3db sdb '; Flags: FF_LENIENT),
    (Key: 'ttf'; Name: 'Font TrueType / OpenType'; Group: 'font'; Exts: ' ttf otf ttc woff woff2 '; Flags: 0),
    (Key: 'exe'; Name: 'Chương trình Windows (exe)'; Group: 'exe'; Exts: ' exe com scr cpl efi sfx '; Flags: FF_DANGER),
    (Key: 'dll'; Name: 'Thư viện Windows (dll)'; Group: 'exe'; Exts: ' dll ocx cpl sys drv ax mui ime tlb exe scr efi node '; Flags: FF_DANGER),
    (Key: 'elf'; Name: 'Chương trình Linux (ELF)'; Group: 'exe'; Exts: ' so ko o bin run elf out axf '; Flags: FF_DANGER or FF_LENIENT),
    (Key: 'macho'; Name: 'Chương trình macOS (Mach-O)'; Group: 'exe'; Exts: ' dylib bundle o '; Flags: FF_DANGER or FF_LENIENT),
    (Key: 'lnk'; Name: 'Lối tắt Windows (lnk)'; Group: 'script'; Exts: ' lnk '; Flags: FF_DANGER),
    (Key: 'sh'; Name: 'Script (#!)'; Group: 'script'; Exts: ' sh bash py pl rb php js cgi command ksh zsh '; Flags: FF_DANGER or FF_LENIENT),
    (Key: 'txt'; Name: 'Văn bản thuần (UTF-8 / ASCII)'; Group: 'code'; Exts: ''; Flags: FF_LENIENT));

  REAL_TXT = 67;

{ ---------- nhóm theo đuôi ---------- }
function FtExtOf(const FileName: string): string;
function FtGroupOfExt(const Ext: string): Integer;
function FtGroupIndex(const Key: string): Integer;
function FtGroupName(I: Integer): string;
{ "video,image" → [0,1]; khoá sai → Err }
function FtParseGroups(const S: string; out Err: string): TStringArray;

{ ---------- nhận diện ---------- }
{ chỉ số FT_REAL (-1 = không nhận diện) từ phần đầu file }
function FtDetect(const B: array of Byte; Len: Integer; FileSize: Int64): Integer;
function FtRealName(R: Integer): string;
function FtStatusName(S: Integer): string;
{ đánh giá trạng thái từ tên file + loại thật (+ entropy phần đầu cho nội dung không khớp) }
procedure FtJudge(var It: TFtItem; const FileName: string; Size: Int64; Entropy: Double);
{ đọc phần đầu file + nhận diện + thông tin ảnh / video; False = không đọc được }
function FtReadAndDetect(const Path: string; out Real: Integer; out Info: string; out Entropy: Double): Boolean;
function FtIsIssue(Status: Integer): Boolean;
function FtPassFilter(Status, Filter: Integer): Boolean;

{ ---------- chạy trên kết quả quét ---------- }
function FtCollect(Root: TDirNode; const Opt: TFtOptions): TFtItemArray;
procedure FtDetectAll(var Items: TFtItemArray; const Opt: TFtOptions; Cancel: PBoolean; Progress: TFtProgress);
{ sau khi nhận diện: chỉ giữ file thuộc nhóm đã chọn theo đuôi HOẶC theo loại thật (nhóm rỗng = giữ hết) }
procedure FtFilterGroups(var Items: TFtItemArray; const Groups: string);
function FtPath(const It: TFtItem): string;
{ tên mới khi sửa đuôi ('' = không sửa được / không nên sửa) }
function FtFixedName(const It: TFtItem): string;
procedure FtWriteCsv(const Items: TFtItemArray; const FileName: string; Sep: Char);
{ tóm tắt theo nhóm: dòng "Video: 120 file · 35 GB" }
function FtSummary(const Items: TFtItemArray): string;
function FtCountStatus(const Items: TFtItemArray; S: Integer): Integer;

implementation

uses
  Math, StrUtils, DateUtils, contnrs, tfa_i18n, tfa_fmt, tfa_dup, tfa_profiles;

const
  ATTR_OFFLINE = $1000; ATTR_RECALL_OPEN = $40000; ATTR_RECALL_DATA = $400000; ATTR_REPARSE = $400;

{ ---------- nhóm theo đuôi ---------- }

function FtExtOf(const FileName: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := Length(FileName) downto 1 do
    if FileName[i] = '.' then
    begin
      if i > 1 then
        Result := LowerCase(Copy(FileName, i + 1, MaxInt));
      Exit;
    end
    else if FileName[i] in ['/', '\'] then
      Exit;
  if Pos(' ', Result) > 0 then
    Result := '';
end;

function FtGroupOfExt(const Ext: string): Integer;
var
  i: Integer;
  e: string;
begin
  Result := -1;
  if Ext = '' then
    Exit;
  e := ' ' + Ext + ' ';
  for i := 0 to High(FT_GROUPS) do
    if Pos(e, FT_GROUPS[i].Exts) > 0 then
      Exit(i);
end;

function FtGroupIndex(const Key: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FT_GROUPS) do
    if SameText(FT_GROUPS[i].Key, Key) then
      Exit(i);
  Result := -1;
end;

function FtGroupName(I: Integer): string;
begin
  if (I >= 0) and (I <= High(FT_GROUPS)) then
    Result := _(FT_GROUPS[I].Name)
  else
    Result := _('Khác');
end;

function FtParseGroups(const S: string; out Err: string): TStringArray;
var
  parts: TStringArray;
  p: string;
  n: Integer;
begin
  Err := '';
  Result := nil;
  parts := S.Split([',', ';', ' '], TStringSplitOptions.ExcludeEmpty);
  n := 0;
  SetLength(Result, Length(parts));
  for p in parts do
    if (FtGroupIndex(Trim(p)) >= 0) or SameText(Trim(p), 'other') then
    begin
      Result[n] := LowerCase(Trim(p));
      Inc(n);
    end
    else
      Err := Trim(p);
  SetLength(Result, n);
end;

{ ---------- nhận diện ---------- }

function RealIdx(const Key: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FT_REAL) do
    if FT_REAL[i].Key = Key then
      Exit(i);
  Result := -1;
end;

function FtRealName(R: Integer): string;
begin
  if (R >= 0) and (R <= High(FT_REAL)) then
    Result := _(FT_REAL[R].Name)
  else
    Result := '';
end;

function FtStatusName(S: Integer): string;
begin
  case S of
    TS_OK: Result := _('Đúng loại');
    TS_WRONG: Result := _('Đuôi sai');
    TS_NOEXT: Result := _('Không có đuôi');
    TS_DISGUISE: Result := _('Giả dạng – nguy hiểm');
    TS_MISMATCH: Result := _('Nội dung không khớp đuôi');
    TS_UNKNOWN: Result := _('Không nhận diện được');
    TS_EMPTY: Result := _('File rỗng (0 byte)');
    TS_SKIP: Result := _('Không đọc được');
  else
    Result := '';
  end;
end;

function FtIsIssue(Status: Integer): Boolean;
begin
  Result := Status in [TS_WRONG, TS_NOEXT, TS_DISGUISE, TS_MISMATCH];
end;

function FtPassFilter(Status, Filter: Integer): Boolean;
begin
  case Filter of
    TF_ISSUES: Result := FtIsIssue(Status);
    TF_WRONG: Result := Status = TS_WRONG;
    TF_NOEXT: Result := Status = TS_NOEXT;
    TF_DISGUISE: Result := Status = TS_DISGUISE;
    TF_MISMATCH: Result := Status = TS_MISMATCH;
    TF_SKIP: Result := Status in [TS_SKIP, TS_EMPTY, TS_UNKNOWN];
  else
    Result := True;
  end;
end;

function At(const B: array of Byte; Len, Off: Integer; const S: string): Boolean;
var
  i: Integer;
begin
  Result := (Off >= 0) and (Off + Length(S) <= Len);
  if Result then
    for i := 1 to Length(S) do
      if B[Off + i - 1] <> Ord(S[i]) then
        Exit(False);
end;

{ tìm chuỗi trong Max byte đầu }
function Has(const B: array of Byte; Len: Integer; const S: string; Max: Integer = MaxInt): Boolean;
var
  i, n: Integer;
begin
  n := Min(Len, Max) - Length(S);
  for i := 0 to n do
    if (B[i] = Ord(S[1])) and At(B, Len, i, S) then
      Exit(True);
  Result := False;
end;

{ chuỗi UTF-16LE (tên mục trong file OLE) }
function HasW(const B: array of Byte; Len: Integer; const S: string): Boolean;
var
  w: string;
  i: Integer;
begin
  w := '';
  for i := 1 to Length(S) do
    w := w + S[i] + #0;
  Result := Has(B, Len, w);
end;

function LE16(const B: array of Byte; O: Integer): Integer; inline;
begin
  Result := B[O] or (B[O + 1] shl 8);
end;

function LE32(const B: array of Byte; O: Integer): LongWord; inline;
begin
  Result := LongWord(B[O]) or (LongWord(B[O + 1]) shl 8) or (LongWord(B[O + 2]) shl 16) or (LongWord(B[O + 3]) shl 24);
end;

function BE16(const B: array of Byte; O: Integer): Integer; inline;
begin
  Result := (B[O] shl 8) or B[O + 1];
end;

function BE32(const B: array of Byte; O: Integer): LongWord; inline;
begin
  Result := (LongWord(B[O]) shl 24) or (LongWord(B[O + 1]) shl 16) or (LongWord(B[O + 2]) shl 8) or LongWord(B[O + 3]);
end;

function LooksText(const B: array of Byte; Len: Integer): Boolean;
var
  i, bad, n, k: Integer;
  c: Byte;
begin
  Result := False;
  n := Min(Len, 8192);
  if n = 0 then
    Exit;
  bad := 0;
  i := 0;
  // bỏ BOM UTF-8
  if At(B, Len, 0, #$EF#$BB#$BF) then
    i := 3;
  while i < n do
  begin
    c := B[i];
    if c = 0 then
      Exit(False)
    else if c < 32 then
    begin
      if not (c in [9, 10, 12, 13, 27]) then
        Inc(bad);
      Inc(i);
    end
    else if c < $80 then
      Inc(i)
    else
    begin
      // UTF-8 hợp lệ?
      if (c and $E0) = $C0 then k := 1
      else if (c and $F0) = $E0 then k := 2
      else if (c and $F8) = $F0 then k := 3
      else begin Inc(bad); Inc(i); Continue; end;
      if i + k >= n then
        Break;
      while k > 0 do
      begin
        Inc(i);
        if (B[i] and $C0) <> $80 then
        begin
          Inc(bad);
          Break;
        end;
        Dec(k);
      end;
      Inc(i);
    end;
  end;
  Result := bad * 100 <= n;   // ≤ 1% ký tự lạ (mã Windows-1258 / TCVN vẫn coi là chữ nếu ít)
end;

function FtDetect(const B: array of Byte; Len: Integer; FileSize: Int64): Integer;
var
  brand: string;
  o: LongWord;
  i: Integer;
begin
  Result := -1;
  if Len < 4 then
  begin
    if (Len > 0) and LooksText(B, Len) then
      Result := REAL_TXT;
    Exit;
  end;
  // ảnh
  if (B[0] = $FF) and (B[1] = $D8) and (B[2] = $FF) then Exit(RealIdx('jpg'));
  if At(B, Len, 0, #$89'PNG'#13#10#$1A#10) then Exit(RealIdx('png'));
  if At(B, Len, 0, 'GIF87a') or At(B, Len, 0, 'GIF89a') then Exit(RealIdx('gif'));
  if At(B, Len, 0, 'II*'#0) or At(B, Len, 0, 'MM'#0'*') then Exit(RealIdx('tif'));
  if At(B, Len, 0, 'RIFF') and (Len >= 12) then
  begin
    if At(B, Len, 8, 'WEBP') then Exit(RealIdx('webp'));
    if At(B, Len, 8, 'AVI ') then Exit(RealIdx('avi'));
    if At(B, Len, 8, 'WAVE') then Exit(RealIdx('wav'));
  end;
  if At(B, Len, 0, '8BPS') then Exit(RealIdx('psd'));
  if (Len >= 26) and At(B, Len, 0, 'BM') and (LE32(B, 2) = FileSize) and (LE32(B, 14) in [12, 40, 52, 56, 64, 108, 124]) then
    Exit(RealIdx('bmp'));
  if (Len >= 6) and (B[0] = 0) and (B[1] = 0) and (B[2] in [1, 2]) and (B[3] = 0) and (LE16(B, 4) in [1..64]) then
    if (Len >= 22) and ((B[9] = 0) or (B[9] = 255)) then
      Exit(RealIdx('ico'));
  // ISO BMFF (mp4, mov, heic, avif, cr3, 3gp, m4a)
  if (Len >= 12) and At(B, Len, 4, 'ftyp') then
  begin
    brand := Chr(B[8]) + Chr(B[9]) + Chr(B[10]) + Chr(B[11]);
    if brand = 'qt  ' then Exit(RealIdx('mov'));
    if (brand = 'M4A ') or (brand = 'M4B ') or (brand = 'M4P ') or (brand = 'F4A ') then Exit(RealIdx('m4a'));
    if Copy(brand, 1, 3) = '3gp' then Exit(RealIdx('3gp'));
    if Copy(brand, 1, 3) = '3g2' then Exit(RealIdx('3gp'));
    if brand = 'crx ' then Exit(RealIdx('cr3'));
    if (brand = 'avif') or (brand = 'avis') then Exit(RealIdx('avif'));
    if (brand = 'heic') or (brand = 'heix') or (brand = 'hevc') or (brand = 'hevx') or (brand = 'heim') or
       (brand = 'heis') or (brand = 'mif1') or (brand = 'msf1') then
    begin
      if Has(B, Len, 'avif', 64) then
        Exit(RealIdx('avif'));
      Exit(RealIdx('heic'));
    end;
    Exit(RealIdx('mp4'));
  end;
  if (Len >= 8) and (At(B, Len, 4, 'moov') or At(B, Len, 4, 'mdat') or At(B, Len, 4, 'wide') or At(B, Len, 4, 'free')) then
    Exit(RealIdx('mov'));
  if At(B, Len, 0, #$1A#$45#$DF#$A3) then
  begin
    if Has(B, Len, 'webm', 64) then Exit(RealIdx('webm'));
    Exit(RealIdx('mkv'));
  end;
  if At(B, Len, 0, #$30#$26#$B2#$75#$8E#$66#$CF#$11) then Exit(RealIdx('wmv'));
  if At(B, Len, 0, 'FLV'#1) then Exit(RealIdx('flv'));
  if At(B, Len, 0, '.RMF') then Exit(RealIdx('rmvb'));
  if At(B, Len, 0, #0#0#1#$BA) or At(B, Len, 0, #0#0#1#$B3) then Exit(RealIdx('mpg'));
  if (Len > 376) and (B[0] = $47) and (B[188] = $47) and (B[376] = $47) then Exit(RealIdx('ts'));
  if (Len > 392) and (B[4] = $47) and (B[196] = $47) and (B[388] = $47) then Exit(RealIdx('ts'));
  // âm thanh
  if At(B, Len, 0, 'fLaC') then Exit(RealIdx('flac'));
  if At(B, Len, 0, 'OggS') then Exit(RealIdx('ogg'));
  if At(B, Len, 0, 'MThd') then Exit(RealIdx('mid'));
  if At(B, Len, 0, 'FORM') and (At(B, Len, 8, 'AIFF') or At(B, Len, 8, 'AIFC')) then Exit(RealIdx('aiff'));
  if At(B, Len, 0, '#!AMR') then Exit(RealIdx('amr'));
  if At(B, Len, 0, 'ID3') then Exit(RealIdx('mp3'));
  if (B[0] = $FF) and ((B[1] and $F6) = $F0) then Exit(RealIdx('aac'));   // ADTS
  if (B[0] = $FF) and ((B[1] and $E0) = $E0) and ((B[1] and $06) <> 0) and ((B[2] and $F0) <> $F0) then
    Exit(RealIdx('mp3'));
  // tài liệu
  if Has(B, Len, '%PDF-', 1024) then Exit(RealIdx('pdf'));
  if At(B, Len, 0, '{\rtf') then Exit(RealIdx('rtf'));
  if At(B, Len, 0, #$D0#$CF#$11#$E0#$A1#$B1#$1A#$E1) then  {noi18n}
    Exit(RealIdx('doc'));   // OLE: doc / xls / ppt / msg / msi – không phân biệt chắc chắn từ phần đầu
  if At(B, Len, 0, 'PK'#3#4) or At(B, Len, 0, 'PK'#5#6) or At(B, Len, 0, 'PK'#7#8) then
  begin
    if Has(B, Len, 'mimetypeapplication/epub+zip', 200) then Exit(RealIdx('epub'));
    if Has(B, Len, 'mimetypeapplication/vnd.oasis.opendocument.text', 200) then Exit(RealIdx('odt'));
    if Has(B, Len, 'mimetypeapplication/vnd.oasis.opendocument.spreadsheet', 200) then Exit(RealIdx('ods'));
    if Has(B, Len, 'mimetypeapplication/vnd.oasis.opendocument.presentation', 200) then Exit(RealIdx('odp'));
    if Has(B, Len, 'word/') then Exit(RealIdx('docx'));
    if Has(B, Len, 'xl/') then Exit(RealIdx('xlsx'));
    if Has(B, Len, 'ppt/') then Exit(RealIdx('pptx'));
    if Has(B, Len, 'visio/') then Exit(RealIdx('vsdx'));
    if Has(B, Len, 'AndroidManifest.xml') or Has(B, Len, 'classes.dex') then Exit(RealIdx('apk'));
    if Has(B, Len, 'META-INF/MANIFEST.MF') and not Has(B, Len, 'META-INF/container.xml') then Exit(RealIdx('jar'));
    Exit(RealIdx('zip'));
  end;
  // nén, đĩa ảo
  if At(B, Len, 0, 'Rar!'#$1A#7) then Exit(RealIdx('rar'));
  if At(B, Len, 0, '7z'#$BC#$AF#$27#$1C) then Exit(RealIdx('7z'));
  if (B[0] = $1F) and (B[1] = $8B) and (B[2] = 8) then Exit(RealIdx('gz'));
  if At(B, Len, 0, 'BZh') and (B[3] in [Ord('1')..Ord('9')]) then Exit(RealIdx('bz2'));
  if At(B, Len, 0, #$FD'7zXZ'#0) then Exit(RealIdx('xz'));  {noi18n}
  if At(B, Len, 0, #$28#$B5#$2F#$FD) then Exit(RealIdx('zst'));  {noi18n}
  if At(B, Len, 0, 'MSCF'#0#0#0#0) then Exit(RealIdx('cab'));
  if At(B, Len, 257, 'ustar') then Exit(RealIdx('tar'));
  if At(B, Len, 0, 'vhdxfile') or At(B, Len, 0, 'conectix') then Exit(RealIdx('vhdx'));
  if At(B, Len, 0, 'KDMV') or At(B, Len, 0, '# Disk DescriptorFile') then Exit(RealIdx('vmdk'));
  if At(B, Len, 0, 'QFI'#$FB) then Exit(RealIdx('qcow2'));
  if At(B, Len, 0, 'MSWIM'#0#0#0) then Exit(RealIdx('wim'));
  if At(B, Len, 32769, 'CD001') or At(B, Len, 34817, 'CD001') or At(B, Len, 32769, 'BEA01') then Exit(RealIdx('iso'));
  // email, csdl, font
  if At(B, Len, 0, '!BDN') then Exit(RealIdx('pst'));
  if At(B, Len, 0, 'SQLite format 3'#0) then Exit(RealIdx('sqlite'));
  if At(B, Len, 0, #0#1#0#0#0) or At(B, Len, 0, 'OTTO') or At(B, Len, 0, 'wOFF') or At(B, Len, 0, 'wOF2') or
     At(B, Len, 0, 'ttcf') or At(B, Len, 0, 'true') then
    Exit(RealIdx('ttf'));
  // chương trình
  if At(B, Len, 0, 'MZ') then
  begin
    o := 0;
    if Len >= 64 then
      o := LE32(B, $3C);
    if (o > 0) and (o + 24 <= LongWord(Len)) and At(B, Len, o, 'PE'#0#0) then
    begin
      if (LE16(B, o + 22) and $2000) <> 0 then
        Exit(RealIdx('dll'));
      Exit(RealIdx('exe'));
    end;
    if (o = 0) or (o > LongWord(Len)) then
      Exit(RealIdx('exe'));
  end;
  if At(B, Len, 0, #$7F'ELF') then Exit(RealIdx('elf'));
  if At(B, Len, 0, #$FE#$ED#$FA#$CE) or At(B, Len, 0, #$FE#$ED#$FA#$CF) or At(B, Len, 0, #$CE#$FA#$ED#$FE) or  {noi18n}
     At(B, Len, 0, #$CF#$FA#$ED#$FE) then  {noi18n}
    Exit(RealIdx('macho'));
  if At(B, Len, 0, 'L'#0#0#0#1#$14#2#0) then Exit(RealIdx('lnk'));
  if At(B, Len, 0, '#!') then Exit(RealIdx('sh'));
  if LooksText(B, Len) then
    Exit(REAL_TXT);
  i := 0;   // không nhận diện được
  Result := -1 + i;
end;

{ đuôi có chữ ký chắc chắn – file mang đuôi này mà không nhận diện được = nội dung không khớp }
const
  SIG_EXTS = ' jpg jpeg jfif png gif bmp tif tiff webp heic heif avif psd mp4 m4v mov 3gp mkv webm avi wmv asf flv wav flac ' +
    'ogg opus mid midi aiff pdf docx docm xlsx xlsm pptx pptm odt ods odp epub zip rar 7z gz bz2 xz cab exe dll msi doc xls ' +
    'ppt msg pst ost sqlite sqlite3 vhdx wim jar apk ttf otf woff woff2 rtf ';
  // nhóm "nội dung" – chương trình mang đuôi thuộc các nhóm này là giả dạng
  CONTENT_GROUPS = ' video image audio doc sheet slide pdf ebook archive font design ';

function InList(const Ext, List: string): Boolean;
begin
  Result := (Ext <> '') and (Pos(' ' + Ext + ' ', List) > 0);
end;

function FtFmtRealExts(R: Integer): string;
var
  a: TStringArray;
  i: Integer;
begin
  a := Trim(FT_REAL[R].Exts).Split([' ']);
  Result := '';
  for i := 0 to Min(2, High(a)) do
    Result := Result + IfThen(Result <> '', ' ', '') + a[i];
  Result := StringReplace(Result, ' ', ', .', [rfReplaceAll]);
  if Result <> '' then
    Result := '.' + Result;
end;

procedure FtJudge(var It: TFtItem; const FileName: string; Size: Int64; Entropy: Double);
var
  r: Integer;
  ext, inner, gk: string;
  danger, contentExt: Boolean;
begin
  It.Note := '';
  ext := It.Ext;
  r := It.Real;
  if It.Status = TS_SKIP then
    Exit;
  if Size = 0 then
  begin
    It.Status := TS_EMPTY;
    Exit;
  end;
  gk := '';
  if It.ExtGroup >= 0 then
    gk := FT_GROUPS[It.ExtGroup].Key;
  contentExt := InList(gk, CONTENT_GROUPS) or (ext = 'txt');
  // ký tự đảo chiều (U+202E) trong tên – kiểu "hoadon‮fdp.exe" hiện thành "hoadonexe.pdf"
  if Pos(#$E2#$80#$AE, FileName) > 0 then  {noi18n}
  begin
    It.Status := TS_DISGUISE;
    It.Note := _('tên có ký tự đảo chiều (U+202E) – đuôi hiển thị khác đuôi thật');
    Exit;
  end;
  danger := (r >= 0) and ((FT_REAL[r].Flags and FF_DANGER) <> 0);
  // tên hai đuôi: "hoadon.pdf.exe", "anh.jpg   .scr"
  if (gk = 'exe') or (gk = 'script') or danger then
  begin
    inner := FtExtOf(Trim(ChangeFileExt(FileName, '')));
    if InList(FT_GROUPS[Max(0, FtGroupOfExt(inner))].Key, CONTENT_GROUPS) and (FtGroupOfExt(inner) >= 0) and
       (InList(ext, FT_GROUPS[FtGroupIndex('exe')].Exts) or InList(ext, FT_GROUPS[FtGroupIndex('script')].Exts)) then
    begin
      It.Status := TS_DISGUISE;
      It.Note := Format(_('tên hai đuôi ".%s.%s" – trông như %s nhưng là chương trình / script'), [inner, ext, FtGroupName(FtGroupOfExt(inner))]);
      Exit;
    end;
  end;
  if r < 0 then
  begin
    if InList(ext, SIG_EXTS) then
    begin
      It.Status := TS_MISMATCH;
      if Entropy >= 7.6 then
        It.Note := Format(_('đuôi .%s nhưng nội dung không phải %s – dữ liệu ngẫu nhiên, có thể bị mã hoá (mã độc tống tiền) hoặc hỏng'), [ext, ext])
      else
        It.Note := Format(_('đuôi .%s nhưng nội dung không phải %s – có thể hỏng'), [ext, ext]);
    end
    else
      It.Status := TS_UNKNOWN;
    Exit;
  end;
  if r = REAL_TXT then
  begin
    if InList(ext, SIG_EXTS) then
    begin
      It.Status := TS_MISMATCH;
      It.Note := Format(_('đuôi .%s nhưng nội dung là văn bản thuần'), [ext]);
    end
    else
      It.Status := TS_OK;
    Exit;
  end;
  if InList(ext, FT_REAL[r].Exts) then
  begin
    It.Status := TS_OK;
    Exit;
  end;
  if danger then
  begin
    if ext = '' then
    begin
      It.Status := IfThen((FT_REAL[r].Flags and FF_LENIENT) <> 0, TS_OK, TS_NOEXT);
      if It.Status = TS_NOEXT then
        It.Note := Format(_('là %s nhưng không có đuôi'), [FtRealName(r)]);
    end
    else if contentExt then
    begin
      It.Status := TS_DISGUISE;
      It.Note := Format(_('mang đuôi .%s (%s) nhưng thật ra là %s – không mở, kiểm tra bằng phần mềm diệt virus'),
        [ext, FtGroupName(It.ExtGroup), FtRealName(r)]);
    end
    else
      It.Status := TS_OK;   // chương trình mang đuôi riêng (.tmp của bộ cài, .bin…) – không báo; giả dạng đã xét ở trên
    Exit;
  end;
  if ext = '' then
  begin
    It.Status := IfThen((FT_REAL[r].Flags and FF_LENIENT) <> 0, TS_OK, TS_NOEXT);
    if It.Status = TS_NOEXT then
      It.Note := Format(_('là %s nhưng không có đuôi – đuôi đúng: .%s'), [FtRealName(r), Trim(Copy(FT_REAL[r].Exts, 2, Pos(' ', Copy(FT_REAL[r].Exts, 2, MaxInt))))]);
    Exit;
  end;
  // đuôi lạ (không thuộc nhóm nào) + định dạng hay mang đuôi riêng của phần mềm → coi là đúng
  if (It.ExtGroup < 0) and ((FT_REAL[r].Flags and FF_LENIENT) <> 0) then
  begin
    It.Status := TS_OK;
    Exit;
  end;
  // đuôi của định dạng "khoan dung" mà nội dung là định dạng nền của nó (VD .db là SQLite / OLE)
  if ((FT_REAL[r].Flags and FF_LENIENT) <> 0) and not InList(ext, SIG_EXTS) and (gk <> FT_REAL[r].Group) and
     not InList(gk, CONTENT_GROUPS) then
  begin
    It.Status := TS_OK;
    Exit;
  end;
  It.Status := TS_WRONG;
  It.Note := Format(_('là %s nhưng mang đuôi .%s – đuôi đúng: %s'), [FtRealName(r), ext, FtFmtRealExts(r)]);
end;

{ ---------- thông tin ảnh / video ---------- }

function DateFromExif(const S: string): string;
begin
  // "2024:05:12 08:30:00" → "12/05/2024 08:30"
  if (Length(S) >= 16) and (S[5] = ':') and (S[8] = ':') then
    Result := Copy(S, 9, 2) + '/' + Copy(S, 6, 2) + '/' + Copy(S, 1, 4) + ' ' + Copy(S, 12, 5)
  else
    Result := '';
end;

{ đọc IFD TIFF trong khối EXIF: Model (0x0110), DateTimeOriginal (0x9003, trong Exif IFD 0x8769) }
procedure ParseExif(const B: array of Byte; Len, T: Integer; out Model, Taken: string);
var
  le: Boolean;
  ifd, n, i, e, tag, cnt, voff, sub: Integer;

  function R16(O: Integer): Integer;
  begin
    if (O < 0) or (O + 2 > Len) then Exit(0);
    if le then Result := LE16(B, O) else Result := BE16(B, O);
  end;

  function R32(O: Integer): Integer;
  begin
    if (O < 0) or (O + 4 > Len) then Exit(0);
    if le then Result := Integer(LE32(B, O)) else Result := Integer(BE32(B, O));
  end;

  function Str(O, N: Integer): string;
  var
    k: Integer;
  begin
    Result := '';
    for k := 0 to N - 1 do
    begin
      if (O + k >= Len) or (B[O + k] = 0) then
        Break;
      if B[O + k] in [32..126] then
        Result := Result + Chr(B[O + k]);
    end;
    Result := Trim(Result);
  end;

  procedure Walk(Off: Integer; Depth: Integer);
  var
    j: Integer;
  begin
    if (Off <= 0) or (T + Off + 2 > Len) or (Depth > 2) then
      Exit;
    n := R16(T + Off);
    if n > 200 then
      Exit;
    for j := 0 to n - 1 do
    begin
      e := T + Off + 2 + j * 12;
      if e + 12 > Len then
        Break;
      tag := R16(e);
      cnt := R32(e + 4);
      if cnt <= 4 then voff := e + 8 else voff := T + R32(e + 8);
      case tag of
        $0110: if Model = '' then Model := Str(voff, Min(cnt, 64));
        $9003: if Taken = '' then Taken := DateFromExif(Str(voff, 20));
        $0132: if Taken = '' then Taken := DateFromExif(Str(voff, 20));
        $8769:
          begin
            sub := R32(e + 8);
            Walk(sub, Depth + 1);
          end;
      end;
    end;
  end;

begin
  Model := '';
  Taken := '';
  if T + 8 > Len then
    Exit;
  le := (B[T] = Ord('I'));
  ifd := R32(T + 4);
  i := 0;
  Walk(ifd, i);
end;

function ImageInfo(const B: array of Byte; Len, R: Integer): string;
var
  w, h, p, segLen, m: Integer;
  model, taken: string;
begin
  Result := '';
  w := 0;
  h := 0;
  model := '';
  taken := '';
  case FT_REAL[R].Key of
    'png':
      if Len >= 24 then
      begin
        w := BE32(B, 16);
        h := BE32(B, 20);
      end;
    'gif':
      if Len >= 10 then
      begin
        w := LE16(B, 6);
        h := LE16(B, 8);
      end;
    'bmp':
      if Len >= 26 then
      begin
        w := Integer(LE32(B, 18));
        h := Abs(Integer(LE32(B, 22)));
      end;
    'webp':
      if Len >= 30 then
      begin
        if At(B, Len, 12, 'VP8X') then
        begin
          w := 1 + (B[24] or (B[25] shl 8) or (B[26] shl 16));
          h := 1 + (B[27] or (B[28] shl 8) or (B[29] shl 16));
        end
        else if At(B, Len, 12, 'VP8 ') and (Len >= 30) then
        begin
          w := LE16(B, 26) and $3FFF;
          h := LE16(B, 28) and $3FFF;
        end
        else if At(B, Len, 12, 'VP8L') and (Len >= 25) then
        begin
          w := 1 + (((B[22] and $3F) shl 8) or B[21]);
          h := 1 + (((B[24] and $0F) shl 10) or (B[23] shl 2) or ((B[22] and $C0) shr 6));
        end;
      end;
    'jpg':
      begin
        p := 2;
        while p + 4 <= Len do
        begin
          if B[p] <> $FF then
            Break;
          m := B[p + 1];
          if m = $FF then
          begin
            Inc(p);
            Continue;
          end;
          segLen := BE16(B, p + 2);
          if (m = $E1) and At(B, Len, p + 4, 'Exif'#0#0) then
            ParseExif(B, Len, p + 10, model, taken);
          if (m in [$C0..$C3, $C5..$C7, $C9..$CB, $CD..$CF]) and (p + 9 <= Len) then
          begin
            h := BE16(B, p + 5);
            w := BE16(B, p + 7);
            Break;
          end;
          if (m = $DA) or (segLen < 2) then
            Break;
          p := p + 2 + segLen;
        end;
      end;
    'tif':
      ParseExif(B, Len, 0, model, taken);
  end;
  if (w > 0) and (h > 0) then
    Result := Format('%d×%d', [w, h]);
  if taken <> '' then
    Result := IfThen(Result <> '', Result + ' · ', '') + taken;
  if model <> '' then
    Result := IfThen(Result <> '', Result + ' · ', '') + model;
end;

function FmtDur(Sec: Double): string;
var
  s: Int64;
begin
  if Sec <= 0 then
    Exit('');
  s := Round(Sec);
  if s >= 3600 then
    Result := Format('%d:%.2d:%.2d', [s div 3600, (s div 60) mod 60, s mod 60])
  else
    Result := Format('%d:%.2d', [s div 60, s mod 60]);
end;

function ReadAt(H: THandle; Off: Int64; var Buf; N: Integer): Integer;
begin
  Result := 0;
  if FileSeek(H, Off, fsFromBeginning) <> Off then
    Exit;
  Result := FileRead(H, Buf, N);
end;

{ MP4 / MOV: tìm hộp moov ở cấp ngoài (thường ở đầu hoặc cuối file), đọc mvhd (thời lượng) + tkhd (cỡ khung hình) }
function Mp4Info(H: THandle; FileSize: Int64): string;
var
  off, sz: Int64;
  hdr: array[0..15] of Byte;
  mv: array of Byte;
  n, p, ver, w, ht, ww, hh, guard: Integer;
  dur: Double;
  ts: LongWord;
  d: Int64;
begin
  Result := '';
  off := 0;
  guard := 0;
  mv := nil;
  while (off + 8 <= FileSize) and (guard < 64) do
  begin
    Inc(guard);
    if ReadAt(H, off, hdr, 16) < 8 then
      Exit;
    sz := BE32(hdr, 0);
    if sz = 1 then
      sz := (Int64(BE32(hdr, 8)) shl 32) or BE32(hdr, 12)
    else if sz = 0 then
      sz := FileSize - off;
    if sz < 8 then
      Exit;
    if At(hdr, 16, 4, 'moov') then
    begin
      n := Min(sz, 4 * 1024 * 1024);
      SetLength(mv, n);
      n := ReadAt(H, off, mv[0], n);
      Break;
    end;
    off := off + sz;
  end;
  if mv = nil then
    Exit;
  dur := 0;
  w := 0;
  ht := 0;
  p := 8;
  while p + 32 < n do
  begin
    if At(mv, n, p, 'mvhd') and (dur = 0) then
    begin
      ver := mv[p + 4];
      if ver = 1 then
      begin
        ts := BE32(mv, p + 24);
        d := (Int64(BE32(mv, p + 28)) shl 32) or BE32(mv, p + 32);
      end
      else
      begin
        ts := BE32(mv, p + 16);
        d := BE32(mv, p + 20);
      end;
      if ts > 0 then
        dur := d / ts;
    end
    else if At(mv, n, p, 'tkhd') and (p + 88 < n) then
    begin
      ver := mv[p + 4];
      if ver = 1 then
      begin
        ww := BE32(mv, p + 4 + 88) shr 16;
        hh := BE32(mv, p + 4 + 92) shr 16;
      end
      else
      begin
        ww := BE32(mv, p + 4 + 76) shr 16;
        hh := BE32(mv, p + 4 + 80) shr 16;
      end;
      if (ww > w) and (ww < 20000) and (hh < 20000) then
      begin
        w := ww;
        ht := hh;
      end;
    end;
    Inc(p);
  end;
  if (w > 0) and (ht > 0) then
    Result := Format('%d×%d', [w, ht]);
  if dur > 0 then
    Result := IfThen(Result <> '', Result + ' · ', '') + FmtDur(dur);
end;

function AviWavInfo(const B: array of Byte; Len: Integer; const Key: string; FileSize: Int64): string;
var
  p: Integer;
  us, frames, w, h, rate: LongWord;
begin
  Result := '';
  if Key = 'avi' then
  begin
    p := 0;
    while p + 56 < Len do
    begin
      if At(B, Len, p, 'avih') then
      begin
        us := LE32(B, p + 8);
        frames := LE32(B, p + 24);
        w := LE32(B, p + 40);
        h := LE32(B, p + 44);
        if (w > 0) and (h > 0) and (w < 20000) then
          Result := Format('%d×%d', [w, h]);
        if (us > 0) and (frames > 0) then
          Result := IfThen(Result <> '', Result + ' · ', '') + FmtDur(frames * (us / 1000000));
        Exit;
      end;
      Inc(p);
    end;
  end
  else if (Key = 'wav') and At(B, Len, 12, 'fmt ') and (Len >= 36) then
  begin
    rate := LE32(B, 28);   // byte / giây
    if rate > 0 then
      Result := FmtDur((FileSize - 44) / rate);
  end;
end;

function Entropy(const B: array of Byte; Len: Integer): Double;
var
  cnt: array[0..255] of Integer;
  i: Integer;
  p: Double;
begin
  Result := 0;
  if Len <= 0 then
    Exit;
  FillChar(cnt, SizeOf(cnt), 0);
  for i := 0 to Len - 1 do
    Inc(cnt[B[i]]);
  for i := 0 to 255 do
    if cnt[i] > 0 then
    begin
      p := cnt[i] / Len;
      Result := Result - p * Log2(p);
    end;
end;

function FtReadAndDetect(const Path: string; out Real: Integer; out Info: string; out Entropy: Double): Boolean;
var
  h: THandle;
  id: string;
  buf: array of Byte;
  n: Integer;
  sz: Int64;
begin
  Real := -1;
  Info := '';
  Entropy := 0;
  Result := OpenForRead(Path, h, id);
  if not Result then
    Exit;
  try
    SetLength(buf, FT_HEAD);
    sz := FileSeek(h, Int64(0), fsFromEnd);
    FileSeek(h, Int64(0), fsFromBeginning);
    n := FileRead(h, buf[0], FT_HEAD);
    if n < 0 then
      Exit(False);
    Real := FtDetect(buf, n, sz);
    Entropy := tfa_ftype.Entropy(buf, Min(n, 16384));
    if Real >= 0 then
      case FT_REAL[Real].Group of
        'image': Info := ImageInfo(buf, n, Real);
        'video', 'audio':
          case FT_REAL[Real].Key of
            'mp4', 'mov', 'm4a', '3gp': Info := Mp4Info(h, sz);
            'avi', 'wav': Info := AviWavInfo(buf, n, FT_REAL[Real].Key, sz);
          end;
      end;
  finally
    CloseFile_(h);
  end;
end;

{ ---------- chạy trên kết quả quét ---------- }

function FtPath(const It: TFtItem): string;
begin
  Result := It.Dir.FilePath(It.Idx);
end;

function GroupSet(const Groups: string): string;
var
  err: string;
  a: TStringArray;
  s: string;
begin
  Result := '';
  a := FtParseGroups(Groups, err);
  for s in a do
    Result := Result + ' ' + s + ' ';
end;

function GroupKey(I: Integer): string;
begin
  if I < 0 then
    Result := 'other'
  else
    Result := FT_GROUPS[I].Key;
end;

function FtCollect(Root: TDirNode; const Opt: TFtOptions): TFtItemArray;
var
  n: Integer;
  gs: string;

  procedure Walk(D: TDirNode);
  var
    i, g: Integer;
    e: string;
  begin
    for i := 0 to D.FileCount - 1 do
      with D.Files[i] do
      begin
        if Deleted or (Size < Opt.MinSize) then
          Continue;
        e := FtExtOf(Name);
        g := FtGroupOfExt(e);
        // nhận diện thật: xét mọi file (file đổi đuôi không nằm trong nhóm theo đuôi) – lọc nhóm sau khi nhận diện
        if (gs <> '') and not Opt.Real and (Pos(' ' + GroupKey(g) + ' ', gs) = 0) then
          Continue;
        if n >= Length(Result) then
          SetLength(Result, Max(1024, n * 2));
        Result[n] := Default(TFtItem);
        Result[n].Dir := D;
        Result[n].Idx := i;
        Result[n].Ext := e;
        Result[n].ExtGroup := g;
        Result[n].Real := -1;
        Result[n].Status := TS_NONE;
        if Opt.Real and ((Attr and (ATTR_OFFLINE or ATTR_RECALL_OPEN or ATTR_RECALL_DATA)) <> 0) then
        begin
          Result[n].Status := TS_SKIP;
          Result[n].Note := _('chỉ có trên mây (OneDrive…) – không tải về để đọc');
        end;
        Inc(n);
      end;
    for i := 0 to D.DirCount - 1 do
      Walk(D.Dirs[i]);
  end;

begin
  Result := nil;
  n := 0;
  gs := GroupSet(Opt.Groups);
  if Root <> nil then
    Walk(Root);
  SetLength(Result, n);
end;

{ bộ nhớ đệm nhận diện: đường dẫn|cỡ|ngày sửa → loại|thông tin|entropy }
var
  Cache: TFPStringHashTable = nil;
  CacheDirty: Boolean = False;

function CacheFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'typecache.tsv';
end;

procedure CacheLoad;
var
  sl: TStringList;
  i, t: Integer;
begin
  if Cache <> nil then
    Exit;
  Cache := TFPStringHashTable.Create;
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
      t := Pos(#9, sl[i]);
      if t > 0 then
        Cache[Copy(sl[i], 1, t - 1)] := Copy(sl[i], t + 1, MaxInt);
    end;
  finally
    sl.Free;
  end;
end;

type
  TCacheSaver = class
    SL: TStringList;
    procedure Each(Item: String; const Key: string; var Continue: Boolean);
  end;

procedure TCacheSaver.Each(Item: String; const Key: string; var Continue: Boolean);
begin
  SL.Add(Key + #9 + Item);
  Continue := SL.Count < 500000;
end;

procedure CacheSave;
var
  s: TCacheSaver;
begin
  if (Cache = nil) or not CacheDirty then
    Exit;
  s := TCacheSaver.Create;
  s.SL := TStringList.Create;
  try
    Cache.Iterate(@s.Each);
    try
      ForceDirectories(ConfigDir);
      s.SL.SaveToFile(CacheFile);
    except
      // không ghi được cũng không sao
    end;
    CacheDirty := False;
  finally
    s.SL.Free;
    s.Free;
  end;
end;

procedure FtDetectAll(var Items: TFtItemArray; const Opt: TFtOptions; Cancel: PBoolean; Progress: TFtProgress);
var
  i, r: Integer;
  p, info, key, v: string;
  ent: Double;
  bytes: Int64;
  f: PFileItem;
  parts: TStringArray;
begin
  if Opt.UseCache then
    CacheLoad;
  bytes := 0;
  for i := 0 to High(Items) do
  begin
    if (Cancel <> nil) and Cancel^ then
      Break;
    if Assigned(Progress) and ((i and 63) = 0) then
      Progress(i, Length(Items), bytes);
    if Items[i].Status = TS_SKIP then
      Continue;
    f := @Items[i].Dir.Files[Items[i].Idx];
    p := FtPath(Items[i]);
    if f^.Size = 0 then
    begin
      Items[i].Status := TS_EMPTY;
      Continue;
    end;
    key := p + '|' + IntToStr(f^.Size) + '|' + FloatToStr(f^.MTime);
    v := '';
    if Opt.UseCache and (Cache <> nil) then
      v := Cache[key];
    if v <> '' then
    begin
      parts := v.Split([#9]);
      r := RealIdx(parts[0]);
      if parts[0] = '?' then
        r := -1;
      info := '';
      ent := 0;
      if Length(parts) > 1 then
        info := parts[1];
      if Length(parts) > 2 then
        ent := StrToFloatDef(parts[2], 0, DefaultFormatSettings);
    end
    else if FtReadAndDetect(p, r, info, ent) then
    begin
      Inc(bytes, Min(f^.Size, FT_HEAD));
      if Opt.UseCache and (Cache <> nil) then
      begin
        Cache[key] := IfThen(r >= 0, FT_REAL[Max(0, r)].Key, '?') + #9 + info + #9 + FloatToStrF(ent, ffFixed, 6, 2, DefaultFormatSettings);
        CacheDirty := True;
      end;
    end
    else
    begin
      Items[i].Status := TS_SKIP;
      Items[i].Note := _('không mở được (đang khoá / thiếu quyền)');
      Continue;
    end;
    Items[i].Real := r;
    Items[i].Info := info;
    FtJudge(Items[i], f^.Name, f^.Size, ent);
  end;
  if Assigned(Progress) then
    Progress(Length(Items), Length(Items), bytes);
  if Opt.UseCache then
    CacheSave;
end;

procedure FtFilterGroups(var Items: TFtItemArray; const Groups: string);
var
  gs: string;
  i, n: Integer;
  keep: Boolean;
begin
  gs := GroupSet(Groups);
  if gs = '' then
    Exit;
  n := 0;
  for i := 0 to High(Items) do
  begin
    keep := Pos(' ' + GroupKey(Items[i].ExtGroup) + ' ', gs) > 0;
    if not keep and (Items[i].Real >= 0) and (Items[i].Real <> REAL_TXT) then
      keep := Pos(' ' + FT_REAL[Items[i].Real].Group + ' ', gs) > 0;
    if keep then
    begin
      Items[n] := Items[i];
      Inc(n);
    end;
  end;
  SetLength(Items, n);
end;

function FtFixedName(const It: TFtItem): string;
var
  name, std: string;
begin
  Result := '';
  if (It.Real < 0) or (It.Real = REAL_TXT) or not (It.Status in [TS_WRONG, TS_NOEXT]) then
    Exit;
  if (FT_REAL[It.Real].Flags and FF_DANGER) <> 0 then
    Exit;   // không bao giờ đổi file thành đuôi chương trình
  std := Trim(FT_REAL[It.Real].Exts);
  if Pos(' ', std) > 0 then
    std := Copy(std, 1, Pos(' ', std) - 1);
  if std = '' then
    Exit;
  name := It.Dir.Files[It.Idx].Name;
  if It.Ext = '' then
    Result := name + '.' + std
  else
    Result := Copy(name, 1, Length(name) - Length(It.Ext)) + std;
end;

function CsvCell(const S: string; Sep: Char): string;
begin
  if (Pos(Sep, S) > 0) or (Pos('"', S) > 0) or (Pos(#10, S) > 0) then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

procedure FtWriteCsv(const Items: TFtItemArray; const FileName: string; Sep: Char);
var
  sl: TStringList;
  i: Integer;
  f: PFileItem;
  rg: string;

  function Row(const A: array of string): string;
  var
    k: Integer;
  begin
    Result := '';
    for k := 0 to High(A) do
    begin
      if k > 0 then
        Result := Result + Sep;
      Result := Result + CsvCell(A[k], Sep);
    end;
  end;

begin
  sl := TStringList.Create;
  try
    sl.Add(Row([_('File'), _('Thư mục'), _('Đuôi'), _('Nhóm theo đuôi'), _('Loại thật'), _('Nhóm thật'), _('Trạng thái'),
      _('Ghi chú'), _('Thông tin'), _('Dung lượng (byte)'), _('Sửa lần cuối')]));
    for i := 0 to High(Items) do
    begin
      f := @Items[i].Dir.Files[Items[i].Idx];
      rg := '';
      if (Items[i].Real >= 0) then
        rg := FtGroupName(FtGroupIndex(FT_REAL[Items[i].Real].Group));
      sl.Add(Row([f^.Name, Items[i].Dir.FullPath, Items[i].Ext, FtGroupName(Items[i].ExtGroup), FtRealName(Items[i].Real), rg,
        FtStatusName(Items[i].Status), Items[i].Note, Items[i].Info, IntToStr(f^.Size),
        FormatDateTime('yyyy-mm-dd hh:nn', f^.MTime)]));
    end;
    sl.WriteBOM := True;
    sl.SaveToFile(FileName, TEncoding.UTF8);
  finally
    sl.Free;
  end;
end;

function FtCountStatus(const Items: TFtItemArray; S: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Items) do
    if Items[i].Status = S then
      Inc(Result);
end;

function FtSummary(const Items: TFtItemArray): string;
var
  cnt, sz: array[-1..High(FT_GROUPS)] of Int64;
  i, g: Integer;
begin
  FillChar(cnt, SizeOf(cnt), 0);
  FillChar(sz, SizeOf(sz), 0);
  for i := 0 to High(Items) do
  begin
    g := Items[i].ExtGroup;
    if (Items[i].Real >= 0) and (Items[i].Real <> REAL_TXT) then
      g := FtGroupIndex(FT_REAL[Items[i].Real].Group);
    Inc(cnt[g]);
    Inc(sz[g], Items[i].Dir.Files[Items[i].Idx].Size);
  end;
  Result := '';
  for g := 0 to High(FT_GROUPS) do
    if cnt[g] > 0 then
      Result := Result + IfThen(Result <> '', ' · ', '') + Format('%s %s (%s)', [FtGroupName(g), FmtInt(cnt[g]), FmtSize(sz[g])]);
  if cnt[-1] > 0 then
    Result := Result + IfThen(Result <> '', ' · ', '') + Format('%s %s (%s)', [_('Khác'), FmtInt(cnt[-1]), FmtSize(sz[-1])]);
end;

finalization
  FreeAndNil(Cache);
end.
