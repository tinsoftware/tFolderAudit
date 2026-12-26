{ tFolderAudit – Tăng trưởng gần đây (Recent growth): "ai vừa làm đầy ổ?" – file mới / to lên trong N giờ qua,
  gom theo chủ sở hữu và thư mục, không cần quét lại cả ổ. Không LCL.
  • Windows + NTFS + Quyền quản trị (ổ cục bộ): đọc nhật ký thay đổi USN (FSCTL_READ_USN_JOURNAL – tạo / ghi thêm / ghi đè / đổi tên)
    lấy các file đổi sau mốc thời gian → mở file theo mã (OpenFileById) lấy đường dẫn, dung lượng, ngày tạo, chủ sở hữu.
  • Khác (chia sẻ mạng, không quyền quản trị, Linux / NAS): duyệt thư mục, lấy file có ngày sửa sau mốc.
  • Dung lượng tính theo cỡ hiện tại của file (file to lên: tính cả file). Chủ sở hữu = người tạo file trong đa số trường hợp. }
unit tfa_growth;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TGrowthFile = record
    Path: string;
    Size: Int64;
    Modified: TDateTime;
    IsNew: Boolean;       // tạo mới trong khoảng thời gian (không chỉ ghi thêm)
    Owner: string;
  end;
  TGrowthFileArray = array of TGrowthFile;

  TGrowthGroup = record
    Name: string;
    Bytes: Int64;
    Files: Integer;
  end;
  TGrowthGroupArray = array of TGrowthGroup;

  TGrowthResult = record
    Root: string;
    Hours: Integer;
    Since: TDateTime;
    Source: string;       // 'usn' | 'walk'
    Files: TGrowthFileArray;     // sắp theo dung lượng giảm dần (tối đa 5000)
    Owners, Folders: TGrowthGroupArray;
    TotalBytes: Int64;
    TotalFiles: Integer;
    Seconds: Double;
    Note, Err: string;
  end;

function GrowthScan(const Root: string; Hours: Integer; Cancel: PBoolean = nil): TGrowthResult;
{ chủ sở hữu thêm ≥ AlertGB trong khoảng thời gian }
function GrowthOver(const R: TGrowthResult; AlertGB: Double): TGrowthGroupArray;
function GrowthText(const R: TGrowthResult; Top: Integer = 20): string;
function GrowthJson(const R: TGrowthResult; Top: Integer = 100): string;
procedure GrowthHtml(const R: TGrowthResult; const FileName: string; AlertGB: Double);

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, Math, DateUtils, fpjson, tfa_i18n, tfa_fmt, tfa_acl;

const
  MAX_FILES = 300000;
  KEEP_FILES = 5000;

var
  OwnerCache: TStringList = nil;

function OwnerName(const Sid: string): string;
var
  i: Integer;
  inf: TPrincipalInfo;
begin
  if Sid = '' then
    Exit(_('(không rõ)'));
  if OwnerCache = nil then
  begin
    OwnerCache := TStringList.Create;
    OwnerCache.Sorted := True;
  end;
  i := OwnerCache.IndexOfName(Sid);
  if i >= 0 then
    Exit(OwnerCache.ValueFromIndex[i]);
  inf := ResolveSid(Sid, '');
  Result := IfThen(inf.Account <> '', inf.Account, Sid);
  OwnerCache.Add(Sid + '=' + Result);
end;

procedure AddTo(var G: TGrowthGroupArray; const Name: string; Bytes: Int64);
var
  i: Integer;
begin
  for i := 0 to High(G) do
    if SameText(G[i].Name, Name) then
    begin
      Inc(G[i].Bytes, Bytes);
      Inc(G[i].Files);
      Exit;
    end;
  SetLength(G, Length(G) + 1);
  G[High(G)].Name := Name;
  G[High(G)].Bytes := Bytes;
  G[High(G)].Files := 1;
end;

procedure SortGroups(var G: TGrowthGroupArray);
var
  i, j: Integer;
  t: TGrowthGroup;
begin
  for i := 1 to High(G) do
  begin
    t := G[i];
    j := i - 1;
    while (j >= 0) and (G[j].Bytes < t.Bytes) do
    begin
      G[j + 1] := G[j];
      Dec(j);
    end;
    G[j + 1] := t;
  end;
end;

procedure SortFiles(var F: TGrowthFileArray; L, R: Integer);
var
  i, j: Integer;
  p: Int64;
  t: TGrowthFile;
begin
  repeat
    i := L;
    j := R;
    p := F[(L + R) shr 1].Size;
    repeat
      while F[i].Size > p do Inc(i);
      while F[j].Size < p do Dec(j);
      if i <= j then
      begin
        t := F[i]; F[i] := F[j]; F[j] := t;
        Inc(i);
        Dec(j);
      end;
    until i > j;
    if L < j then SortFiles(F, L, j);
    L := i;
  until i >= R;
end;

{ thư mục nhóm: 2 cấp dưới gốc }
function FolderKey(const Root, Path: string): string;
var
  rel: string;
  p: TStringArray;
begin
  rel := Copy(Path, Length(IncludeTrailingPathDelimiter(Root)) + 1, MaxInt);
  p := rel.Split([PathDelim]);
  if Length(p) <= 1 then
    Result := IncludeTrailingPathDelimiter(Root)
  else if Length(p) = 2 then
    Result := IncludeTrailingPathDelimiter(Root) + p[0]
  else
    Result := IncludeTrailingPathDelimiter(Root) + p[0] + PathDelim + p[1];
end;

procedure AddFile(var R: TGrowthResult; const F: TGrowthFile);
begin
  if R.TotalFiles >= MAX_FILES then
    Exit;
  Inc(R.TotalFiles);
  Inc(R.TotalBytes, F.Size);
  AddTo(R.Owners, F.Owner, F.Size);
  AddTo(R.Folders, FolderKey(R.Root, F.Path), F.Size);
  SetLength(R.Files, Length(R.Files) + 1);
  R.Files[High(R.Files)] := F;
end;

{$IFDEF WINDOWS}
function FileTimeToDT(T: Int64): TDateTime; forward;
{$ENDIF}

{ ---------- duyệt thư mục (mọi nền tảng) ---------- }
procedure WalkScan(var R: TGrowthResult; Cancel: PBoolean);

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
    f: TGrowthFile;
    sid: string;
    t: TDateTime;
  begin
    if (Depth > 64) or ((Cancel <> nil) and Cancel^) or (R.TotalFiles >= MAX_FILES) then
      Exit;
    if SysUtils.FindFirst(D + '*', faAnyFile, sr) <> 0 then
      Exit;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
        begin
          if (sr.Attr and faSymLink) = 0 then
            Walk(D + sr.Name + PathDelim, Depth + 1);
          Continue;
        end;
        t := FileDateToDateTime(sr.Time);
        if t < R.Since then
          Continue;
        f := Default(TGrowthFile);
        f.Path := D + sr.Name;
        f.Size := sr.Size;
        f.Modified := t;
        {$IFDEF WINDOWS}
        f.IsNew := FileTimeToDT((Int64(sr.FindData.ftCreationTime.dwHighDateTime) shl 32) or sr.FindData.ftCreationTime.dwLowDateTime) >= R.Since;
        {$ELSE}
        f.IsNew := True;
        {$ENDIF}
        sid := '';
        ReadOwner(f.Path, sid);
        f.Owner := OwnerName(sid);
        AddFile(R, f);
      until SysUtils.FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  R.Source := 'walk';
  Walk(IncludeTrailingPathDelimiter(R.Root), 0);
end;

{$IFDEF WINDOWS}
{$PACKRECORDS C}
type
  TReadUsn = record
    StartUsn: Int64;
    ReasonMask: DWORD;
    ReturnOnlyOnClose: DWORD;
    Timeout: QWord;
    BytesToWaitFor: QWord;
    UsnJournalID: QWord;
  end;
  TUsnJournalData = record
    UsnJournalID: QWord;
    FirstUsn, NextUsn, LowestValidUsn, MaxUsn: Int64;
    MaximumSize, AllocationDelta: QWord;
  end;
  PUsnRec = ^TUsnRec;
  TUsnRec = packed record
    RecordLength: DWORD;
    MajorVersion, MinorVersion: Word;
    FileReferenceNumber, ParentFileReferenceNumber: QWord;
    Usn: Int64;
    TimeStamp: Int64;
    Reason, SourceInfo, SecurityId, FileAttributes: DWORD;
    FileNameLength, FileNameOffset: Word;
  end;
  TFileIdDescriptor = record
    dwSize: DWORD;
    IdType: DWORD;
    FileId: Int64;
    Pad: Int64;           // phần còn lại của union (ObjectId 16 byte)
  end;
{$PACKRECORDS DEFAULT}

const
  FSCTL_QUERY_USN_JOURNAL = $000900F4;
  FSCTL_READ_USN_JOURNAL = $000900BB;
  R_DATA_OVERWRITE = $1;
  R_DATA_EXTEND = $2;
  R_FILE_CREATE = $100;
  R_RENAME_NEW = $2000;
  R_CLOSE = $80000000;

function XOpenFileById(hVolumeHint: THandle; var Id: TFileIdDescriptor; Access, Share: DWORD; Sec: Pointer;
  Flags: DWORD): THandle; stdcall; external 'kernel32' name 'OpenFileById';
function XGetFinalPathNameByHandleW(h: THandle; Buf: PWideChar; cch: DWORD; Flags: DWORD): DWORD; stdcall;
  external 'kernel32' name 'GetFinalPathNameByHandleW';

function FileTimeToDT(T: Int64): TDateTime;
var
  ft: TFileTime;
  st: TSystemTime;
  lt: TFileTime;
begin
  ft.dwLowDateTime := DWORD(T and $FFFFFFFF);
  ft.dwHighDateTime := DWORD(T shr 32);
  FileTimeToLocalFileTime(ft, lt);
  FileTimeToSystemTime(lt, st);
  Result := SystemTimeToDateTime(st);
end;

function UsnScan(var R: TGrowthResult; Cancel: PBoolean): Boolean;
var
  drv: string;
  h, hRoot, hf: THandle;
  jd: TUsnJournalData;
  rd: TReadUsn;
  buf: array of Byte;
  got: DWORD;
  p: PByte;
  rec: PUsnRec;
  seen: TStringList;
  ids: array of Int64;
  sinceFt: Int64;
  st: TSystemTime;
  ft, uft: TFileTime;
  i: Integer;
  fid: TFileIdDescriptor;
  path: array[0..1023] of WideChar;
  n: DWORD;
  bhi: BY_HANDLE_FILE_INFORMATION;
  f: TGrowthFile;
  s, sid, rootN: string;
  v2, cut: Boolean;
begin
  Result := False;
  v2 := False;
  cut := False;
  drv := ExtractFileDrive(ExpandFileName(R.Root));
  if (Length(drv) <> 2) or (drv[2] <> ':') then
    Exit;
  h := CreateFileW(PWideChar(UnicodeString('\\.\' + drv)), GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE, nil,
    OPEN_EXISTING, 0, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  hRoot := INVALID_HANDLE_VALUE;
  seen := TStringList.Create;
  try
    if not DeviceIoControl(h, FSCTL_QUERY_USN_JOURNAL, nil, 0, @jd, SizeOf(jd), got, nil) then
      Exit;
    hRoot := CreateFileW(PWideChar(UnicodeString(drv + '\')), 0, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil,
      OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
    if hRoot = INVALID_HANDLE_VALUE then
      Exit;
    // mốc thời gian → FILETIME UTC
    DateTimeToSystemTime(LocalTimeToUniversal(R.Since), st);
    SystemTimeToFileTime(st, ft);
    sinceFt := (Int64(ft.dwHighDateTime) shl 32) or ft.dwLowDateTime;
    SetLength(buf, 1024 * 1024);
    seen.Sorted := True;
    seen.Duplicates := dupIgnore;
    FillChar(rd, SizeOf(rd), 0);
    rd.StartUsn := jd.FirstUsn;
    rd.ReasonMask := R_DATA_OVERWRITE or R_DATA_EXTEND or R_FILE_CREATE or R_RENAME_NEW or R_CLOSE;
    rd.UsnJournalID := jd.UsnJournalID;
    ids := nil;
    while (Cancel = nil) or not Cancel^ do
    begin
      if not DeviceIoControl(h, FSCTL_READ_USN_JOURNAL, @rd, SizeOf(rd), @buf[0], Length(buf), got, nil) then
        Break;
      if got <= 8 then
        Break;
      p := @buf[8];
      while PtrUInt(p) < PtrUInt(@buf[0]) + got do
      begin
        rec := PUsnRec(p);
        if rec^.RecordLength = 0 then
          Break;
        if rec^.MajorVersion = 2 then
          v2 := True;
        if (rec^.MajorVersion = 2) and (rec^.TimeStamp >= sinceFt) and
          ((rec^.FileAttributes and FILE_ATTRIBUTE_DIRECTORY) = 0) and
          ((rec^.Reason and (R_DATA_OVERWRITE or R_DATA_EXTEND or R_FILE_CREATE or R_RENAME_NEW)) <> 0) then
        begin
          s := IntToHex(rec^.FileReferenceNumber, 16);
          if seen.IndexOf(s) < 0 then
          begin
            seen.Add(s);
            SetLength(ids, Length(ids) + 1);
            ids[High(ids)] := Int64(rec^.FileReferenceNumber);
          end;
        end;
        Inc(p, rec^.RecordLength);
      end;
      rd.StartUsn := PInt64(@buf[0])^;
      if Length(ids) >= MAX_FILES then
      begin
        cut := True;
        Break;
      end;
    end;
    // ReFS (bản ghi USN v3, mã file 128 bit) – chưa đọc được → duyệt thư mục
    if not v2 and (Length(ids) = 0) then
      Exit;
    // mã file → đường dẫn, cỡ, ngày tạo, chủ sở hữu
    // chữ thường Unicode (LowerCase chỉ đổi ASCII – "KẾ TOÁN" ≠ "kế toán")
    rootN := UTF8Encode(WideLowerCase(UTF8Decode(IncludeTrailingPathDelimiter(ExpandFileName(R.Root)))));
    for i := 0 to High(ids) do
    begin
      if (Cancel <> nil) and Cancel^ then
        Break;
      FillChar(fid, SizeOf(fid), 0);
      fid.dwSize := SizeOf(fid);
      fid.IdType := 0;
      fid.FileId := ids[i];
      hf := XOpenFileById(hRoot, fid, FILE_READ_ATTRIBUTES or $00020000, FILE_SHARE_READ or FILE_SHARE_WRITE or
        FILE_SHARE_DELETE, nil, FILE_FLAG_BACKUP_SEMANTICS);
      if hf = INVALID_HANDLE_VALUE then
        Continue;   // đã xoá
      try
        n := XGetFinalPathNameByHandleW(hf, @path[0], Length(path), 0);
        if (n = 0) or (n >= Length(path)) then
          Continue;
        s := UTF8Encode(UnicodeString(PWideChar(@path[0])));
        if Copy(s, 1, 4) = '\\?\' then
          Delete(s, 1, 4);
        if Pos(rootN, UTF8Encode(WideLowerCase(UTF8Decode(s))) + PathDelim) <> 1 then
          Continue;
        if not GetFileInformationByHandle(hf, bhi) then
          Continue;
        f := Default(TGrowthFile);
        f.Path := s;
        f.Size := (Int64(bhi.nFileSizeHigh) shl 32) or bhi.nFileSizeLow;
        uft := bhi.ftLastWriteTime;
        f.Modified := FileTimeToDT((Int64(uft.dwHighDateTime) shl 32) or uft.dwLowDateTime);
        uft := bhi.ftCreationTime;
        f.IsNew := ((Int64(uft.dwHighDateTime) shl 32) or uft.dwLowDateTime) >= sinceFt;
      finally
        CloseHandle(hf);
      end;
      sid := '';
      ReadOwner(f.Path, sid);
      f.Owner := OwnerName(sid);
      AddFile(R, f);
    end;
    R.Source := 'usn';
    if cut then
      R.Note := Format(_('Cả ổ có hơn %s file thay đổi trong khoảng này – chỉ đọc %s file đầu tiên; chọn khoảng thời gian ngắn hơn.'),
        [FmtInt(MAX_FILES), FmtInt(MAX_FILES)])
    else if jd.FirstUsn > 0 then
      R.Note := _('Nhật ký USN chỉ giữ thay đổi gần đây (theo dung lượng nhật ký) – khoảng thời gian dài có thể thiếu phần cũ nhất.');
    Result := True;
  finally
    seen.Free;
    if hRoot <> INVALID_HANDLE_VALUE then
      CloseHandle(hRoot);
    CloseHandle(h);
  end;
end;
{$ENDIF}

function GrowthScan(const Root: string; Hours: Integer; Cancel: PBoolean): TGrowthResult;
var
  t0: QWord;
begin
  Result := Default(TGrowthResult);
  t0 := GetTickCount64;
  Result.Root := ExcludeTrailingPathDelimiter(Root);
  if (Length(Result.Root) = 2) and (Result.Root[2] = ':') then
    Result.Root := Result.Root + PathDelim;
  if Result.Root = '' then
    Result.Root := PathDelim;
  Result.Hours := Max(1, Hours);
  Result.Since := Now - Result.Hours / 24;
  if not DirectoryExists(Result.Root) then
  begin
    Result.Err := Format(_('Không thấy thư mục %s'), [Result.Root]);
    Exit;
  end;
  {$IFDEF WINDOWS}
  if not UsnScan(Result, Cancel) then
  begin
    Result.Files := nil;
    Result.Owners := nil;
    Result.Folders := nil;
    Result.TotalBytes := 0;
    Result.TotalFiles := 0;
    WalkScan(Result, Cancel);
    if Copy(Result.Root, 1, 2) <> '\\' then
      Result.Note := _('Đã duyệt thư mục (chạy bằng Quyền quản trị trên ổ NTFS để đọc nhật ký USN – nhanh hơn nhiều).');
  end;
  {$ELSE}
  WalkScan(Result, Cancel);
  {$ENDIF}
  if Length(Result.Files) > 1 then
    SortFiles(Result.Files, 0, High(Result.Files));
  if Length(Result.Files) > KEEP_FILES then
    SetLength(Result.Files, KEEP_FILES);
  SortGroups(Result.Owners);
  SortGroups(Result.Folders);
  Result.Seconds := (GetTickCount64 - t0) / 1000;
end;

function GrowthOver(const R: TGrowthResult; AlertGB: Double): TGrowthGroupArray;
var
  g: TGrowthGroup;
begin
  Result := nil;
  if AlertGB <= 0 then
    Exit;
  for g in R.Owners do
    if g.Bytes >= AlertGB * 1024 * 1024 * 1024 then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := g;
    end;
end;

function PeriodText(H: Integer): string;
begin
  if (H mod 24 = 0) and (H >= 48) then
    Result := Format(_('%d ngày qua'), [H div 24])
  else
    Result := Format(_('%d giờ qua'), [H]);
end;

function GrowthText(const R: TGrowthResult; Top: Integer): string;
var
  sb: TStringList;
  g: TGrowthGroup;
  i: Integer;
begin
  sb := TStringList.Create;
  try
    if R.Err <> '' then
      Exit(R.Err);
    sb.Add(Format(_('%s – %s: %s file mới / thay đổi, %s (%s, %s)'), [R.Root, PeriodText(R.Hours), FmtInt(R.TotalFiles),
      FmtSize(R.TotalBytes), IfThen(R.Source = 'usn', _('nhật ký USN'), _('duyệt thư mục')), FmtDuration(Round(R.Seconds * 1000))]));
    sb.Add(_('Theo chủ sở hữu:'));
    for i := 0 to Min(High(R.Owners), Top - 1) do
    begin
      g := R.Owners[i];
      sb.Add(Format('  %-40s %12s  %s file', [g.Name, FmtSize(g.Bytes), FmtInt(g.Files)]));
    end;
    sb.Add(_('Theo thư mục:'));
    for i := 0 to Min(High(R.Folders), Top - 1) do
    begin
      g := R.Folders[i];
      sb.Add(Format('  %-60s %12s  %s file', [g.Name, FmtSize(g.Bytes), FmtInt(g.Files)]));
    end;
    sb.Add(_('File lớn nhất:'));
    for i := 0 to Min(High(R.Files), Top - 1) do
      sb.Add(Format('  %12s  %s  %s  %s%s', [FmtSize(R.Files[i].Size), FmtDate(R.Files[i].Modified), R.Files[i].Owner,
        R.Files[i].Path, IfThen(R.Files[i].IsNew, '  [' + _('mới') + ']', '')]));
    if R.Note <> '' then
      sb.Add('! ' + R.Note);
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function GrowthJson(const R: TGrowthResult; Top: Integer): string;
var
  o, x: TJSONObject;
  a: TJSONArray;
  i: Integer;
begin
  o := TJSONObject.Create;
  try
    if R.Err <> '' then
    begin
      o.Add('error', R.Err);
      Exit(o.AsJSON);
    end;
    o.Add('root', R.Root);
    o.Add('hours', R.Hours);
    o.Add('since', FormatDateTime('yyyy-mm-dd hh:nn', R.Since));
    o.Add('source', R.Source);
    o.Add('files', R.TotalFiles);
    o.Add('bytes', R.TotalBytes);
    o.Add('size', FmtSize(R.TotalBytes));
    a := TJSONArray.Create;
    o.Add('by_owner', a);
    for i := 0 to Min(High(R.Owners), Top - 1) do
    begin
      x := TJSONObject.Create;
      x.Add('owner', R.Owners[i].Name);
      x.Add('bytes', R.Owners[i].Bytes);
      x.Add('size', FmtSize(R.Owners[i].Bytes));
      x.Add('files', R.Owners[i].Files);
      a.Add(x);
    end;
    a := TJSONArray.Create;
    o.Add('by_folder', a);
    for i := 0 to Min(High(R.Folders), Top - 1) do
    begin
      x := TJSONObject.Create;
      x.Add('folder', R.Folders[i].Name);
      x.Add('bytes', R.Folders[i].Bytes);
      x.Add('size', FmtSize(R.Folders[i].Bytes));
      x.Add('files', R.Folders[i].Files);
      a.Add(x);
    end;
    a := TJSONArray.Create;
    o.Add('largest', a);
    for i := 0 to Min(High(R.Files), Top - 1) do
    begin
      x := TJSONObject.Create;
      x.Add('path', R.Files[i].Path);
      x.Add('bytes', R.Files[i].Size);
      x.Add('modified', FormatDateTime('yyyy-mm-dd hh:nn', R.Files[i].Modified));
      x.Add('new', R.Files[i].IsNew);
      x.Add('owner', R.Files[i].Owner);
      a.Add(x);
    end;
    if R.Note <> '' then
      o.Add('note', R.Note);
    Result := o.FormatJSON([foSingleLineArray, foSingleLineObject], 1);
  finally
    o.Free;
  end;
end;

function H(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(S, '&', '&amp;', [rfReplaceAll]), '<', '&lt;', [rfReplaceAll]),
    '>', '&gt;', [rfReplaceAll]);
end;

procedure GrowthHtml(const R: TGrowthResult; const FileName: string; AlertGB: Double);
var
  sb: TStringList;
  i: Integer;
  over: TGrowthGroupArray;
  g: TGrowthGroup;
begin
  sb := TStringList.Create;
  try
    sb.Add('<!doctype html><html><head><meta charset="utf-8"><title>' + H(_('Tăng trưởng gần đây')) + '</title>');
    sb.Add('<style>body{font-family:"Exo 2",Segoe UI,Arial,sans-serif;margin:24px;color:#1e293b}h1,h2{font-family:"Chakra Petch",Segoe UI,sans-serif;color:#0f172a}' +
      'table{border-collapse:collapse;width:100%;margin:8px 0 20px}td,th{border-bottom:1px solid #e2e8f0;padding:5px 8px;text-align:left;font-size:13px}' +
      'th{background:#f1f5f9}.r{text-align:right}.warn{color:#b91c1c;font-weight:bold}.muted{color:#64748b}</style></head><body>');
    sb.Add('<h1>' + H(_('Tăng trưởng gần đây')) + ' – ' + H(R.Root) + '</h1>');
    sb.Add('<p>' + H(Format(_('%s: %s file mới / thay đổi, %s'), [PeriodText(R.Hours), FmtInt(R.TotalFiles), FmtSize(R.TotalBytes)])) +
      ' <span class="muted">(' + H(FormatDateTime('dd/mm/yyyy hh:nn', R.Since)) + ' → ' + H(FormatDateTime('dd/mm/yyyy hh:nn', Now)) + ')</span></p>');
    over := GrowthOver(R, AlertGB);
    for g in over do
      sb.Add('<p class="warn">' + H(Format(_('⚠ %s đã thêm %s (ngưỡng %s GB)'), [g.Name, FmtSize(g.Bytes), FloatToStr(AlertGB)])) + '</p>');
    sb.Add('<h2>' + H(_('Theo chủ sở hữu')) + '</h2><table><tr><th>' + H(_('Chủ sở hữu')) + '</th><th class="r">' + H(_('Dung lượng')) +
      '</th><th class="r">' + H(_('Số file')) + '</th></tr>');
    for i := 0 to Min(High(R.Owners), 49) do
      sb.Add('<tr><td>' + H(R.Owners[i].Name) + '</td><td class="r">' + FmtSize(R.Owners[i].Bytes) + '</td><td class="r">' +
        FmtInt(R.Owners[i].Files) + '</td></tr>');
    sb.Add('</table><h2>' + H(_('Theo thư mục')) + '</h2><table><tr><th>' + H(_('Thư mục')) + '</th><th class="r">' + H(_('Dung lượng')) +
      '</th><th class="r">' + H(_('Số file')) + '</th></tr>');
    for i := 0 to Min(High(R.Folders), 49) do
      sb.Add('<tr><td>' + H(R.Folders[i].Name) + '</td><td class="r">' + FmtSize(R.Folders[i].Bytes) + '</td><td class="r">' +
        FmtInt(R.Folders[i].Files) + '</td></tr>');
    sb.Add('</table><h2>' + H(_('File lớn nhất')) + '</h2><table><tr><th>' + H(_('File')) + '</th><th class="r">' + H(_('Dung lượng')) +
      '</th><th>' + H(_('Sửa lúc')) + '</th><th>' + H(_('Chủ sở hữu')) + '</th></tr>');
    for i := 0 to Min(High(R.Files), 199) do
      sb.Add('<tr><td>' + H(R.Files[i].Path) + IfThen(R.Files[i].IsNew, ' <span class="muted">(' + H(_('mới')) + ')</span>', '') +
        '</td><td class="r">' + FmtSize(R.Files[i].Size) + '</td><td>' + FmtDate(R.Files[i].Modified) + '</td><td>' +
        H(R.Files[i].Owner) + '</td></tr>');
    sb.Add('</table>');
    if R.Note <> '' then
      sb.Add('<p class="muted">' + H(R.Note) + '</p>');
    sb.Add('<p class="muted">tFolderAudit</p></body></html>');
    ForceDirectories(ExtractFileDir(ExpandFileName(FileName)));
    sb.SaveToFile(FileName);
  finally
    sb.Free;
  end;
end;

finalization
  OwnerCache.Free;
end.
