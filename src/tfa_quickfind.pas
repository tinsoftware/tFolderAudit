{ tFolderAudit – Tìm nhanh theo tên trên cả ổ (kiểu "Everything"). Không LCL.
  • Windows + NTFS + Quyền quản trị: đọc bảng MFT qua nhật ký thay đổi USN (FSCTL_ENUM_USN_DATA) – vài giây cho cả triệu file,
    không duyệt thư mục. Lần sau chỉ đọc phần thay đổi (FSCTL_READ_USN_JOURNAL) nên cập nhật gần như tức thì.
  • Không phải NTFS / không có quyền / Linux, NAS: duyệt thư mục (chậm hơn) rồi giữ chỉ mục trong bộ nhớ.
  • Cú pháp: chữ thường = tên chứa (không phân biệt hoa thường, bỏ dấu tiếng Việt; nhiều từ = phải có đủ) · * ? = mẫu tên ·
    ext:pdf,docx · path:<chữ trong đường dẫn> · folder: / file: · size:>100mb · size:<1kb · modified:>2026-01-01 · "cụm có dấu cách" ·
    !từ = loại trừ. Chỉ đọc tên – dung lượng / ngày sửa chỉ lấy cho kết quả hiện ra. }
unit tfa_quickfind;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TQfEntry = record
    Name: string;
    Key: string;          // tên viết thường, bỏ dấu (để so)
    Parent: Integer;      // chỉ số thư mục cha (-1 = gốc)
    IsDir: Boolean;
  end;

  TQuickIndex = class
  private
    FRefs: array of QWord;          // FRN (USN) của mục i
    FUsnHandle: THandle;
    FJournalId: QWord;
    FNextUsn: Int64;
    FRootFrn: QWord;
    FFrnMap: array of record F: QWord; I: Integer; end;
    function BuildUsn(out Err: string): Boolean;
    procedure BuildWalk;
    function IndexOfFrn(F: QWord): Integer;
  public
    Root: string;          // ổ hoặc thư mục đã lập chỉ mục
    Entries: array of TQfEntry;
    Count: Integer;
    Source: string;        // 'usn' | 'walk'
    Built: TDateTime;
    Seconds: Double;
    Note: string;
    Cancel: Boolean;
    constructor Create(const ARoot: string);
    destructor Destroy; override;
    procedure Build;
    { cập nhật theo nhật ký USN (chỉ khi Source = 'usn'); trả số thay đổi, -1 = cần lập lại }
    function Refresh: Integer;
    function PathOf(I: Integer): string;
  end;

  TQfHit = record
    Path: string;
    IsDir: Boolean;
    Size: Int64;          // -1 = chưa biết
    Modified: TDateTime;
  end;
  TQfHitArray = array of TQfHit;

  TQfQuery = record
    Words, NotWords, Masks, Exts, PathWords: TStringArray;
    DirsOnly, FilesOnly: Boolean;
    MinSize, MaxSize: Int64;
    After, Before: TDateTime;
    Valid: Boolean;
  end;

function QfParse(const Q: string): TQfQuery;
{ tìm trong một hoặc nhiều chỉ mục; Under = chỉ trong thư mục này ('' = cả chỉ mục); Total = số mục khớp (có thể > Limit) }
function QfSearch(const Idx: array of TQuickIndex; const Q: string; Limit: Integer; const Under: string;
  out Total: Integer): TQfHitArray;
function QfFold(const S: string): string;
{ ổ cố định của máy (Windows: C:\ D:\ …; Linux: /) }
function QfDrives: TStringArray;
function QfJson(const H: TQfHitArray; Total: Integer; const Q: string): string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  tfa_sys, StrUtils, Math, DateUtils, fpjson, tfa_mkdir, tfa_scan, tfa_fmt, tfa_i18n;

{ mẫu tìm "<thư mục>\*" – Windows dùng dạng \\?\ để không bỏ sót đường dẫn dài hơn MAX_PATH }
function LongPat(const Dir: string): string;
begin
  {$IFDEF WINDOWS}
  Result := string(LongPath(IncludeTrailingPathDelimiter(Dir))) + '*';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(Dir) + '*';
  {$ENDIF}
end;

function QfFold(const S: string): string;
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
    Result := LowerCase(MkStripAccents(S));
end;

{ ── chỉ mục ─────────────────────────────────────────────────────────── }

constructor TQuickIndex.Create(const ARoot: string);
begin
  inherited Create;
  Root := ARoot;
  FUsnHandle := THandle(-1);
end;

destructor TQuickIndex.Destroy;
begin
  {$IFDEF WINDOWS}
  if FUsnHandle <> THandle(-1) then
    CloseHandle(FUsnHandle);
  {$ENDIF}
  inherited Destroy;
end;

procedure TQuickIndex.Build;
var
  t0: QWord;
  err: string;
begin
  t0 := GetTickCount64;
  Count := 0;
  Entries := nil;
  FRefs := nil;
  Note := '';
  Source := '';
  if not BuildUsn(err) then
  begin
    Count := 0;
    Entries := nil;
    BuildWalk;
    Source := 'walk';
    if err <> '' then
      Note := err;
  end
  else
    Source := 'usn';
  SetLength(Entries, Count);
  Built := Now;
  Seconds := (GetTickCount64 - t0) / 1000;
end;

procedure AddEntry(X: TQuickIndex; const N: string; P: Integer; D: Boolean);
begin
  if X.Count >= Length(X.Entries) then
    SetLength(X.Entries, Max(4096, Length(X.Entries) * 2));
  X.Entries[X.Count].Name := N;
  X.Entries[X.Count].Key := QfFold(N);
  X.Entries[X.Count].Parent := P;
  X.Entries[X.Count].IsDir := D;
  Inc(X.Count);
end;

procedure TQuickIndex.BuildWalk;

  procedure Walk(const D: string; Me: Integer; Depth: Integer);
  var
    sr: TSearchRec;
    k: Integer;
  begin
    if Cancel or (Depth > 64) then
      Exit;
    if SysUtils.FindFirst(LongPat(D), faAnyFile, sr) <> 0 then
      Exit;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        {$IFDEF UNIX}
        if (Depth = 0) and AnsiMatchText(D + sr.Name, ['/proc', '/sys', '/dev', '/run']) then
          Continue;
        {$ENDIF}
        AddEntry(Self, sr.Name, Me, (sr.Attr and faDirectory) <> 0);
        k := Count - 1;
        if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
          Walk(D + sr.Name + PathDelim, k, Depth + 1);
      until SysUtils.FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Walk(IncludeTrailingPathDelimiter(Root), -1, 0);
end;

function TQuickIndex.IndexOfFrn(F: QWord): Integer;
var
  lo, hi, m: Integer;
begin
  lo := 0;
  hi := High(FFrnMap);
  while lo <= hi do
  begin
    m := (lo + hi) shr 1;
    if FFrnMap[m].F = F then
      Exit(FFrnMap[m].I)
    else if FFrnMap[m].F < F then
      lo := m + 1
    else
      hi := m - 1;
  end;
  Result := -1;
end;

{$IFDEF WINDOWS}
const
  FSCTL_ENUM_USN_DATA = $000900B3;
  FSCTL_QUERY_USN_JOURNAL = $000900F4;
  FSCTL_READ_USN_JOURNAL = $000900BB;
  FRN_MASK = QWord($0000FFFFFFFFFFFF);
  USN_REASON_FILE_CREATE = $00000100;
  USN_REASON_FILE_DELETE = $00000200;
  USN_REASON_RENAME_NEW_NAME = $00002000;
  USN_REASON_RENAME_OLD_NAME = $00001000;

type
  TUsnJournalData = packed record
    UsnJournalID: QWord;
    FirstUsn, NextUsn, LowestValidUsn, MaxUsn: Int64;
    MaximumSize, AllocationDelta: QWord;
  end;
  TMftEnumData = packed record
    StartFileReferenceNumber: QWord;
    LowUsn, HighUsn: Int64;
  end;
  TReadUsnJournalData = packed record
    StartUsn: Int64;
    ReasonMask: DWORD;
    ReturnOnlyOnClose: DWORD;
    Timeout: QWord;
    BytesToWaitFor: QWord;
    UsnJournalID: QWord;
  end;
  PUsnRecord = ^TUsnRecord;
  TUsnRecord = packed record
    RecordLength: DWORD;
    MajorVersion, MinorVersion: Word;
    FileReferenceNumber, ParentFileReferenceNumber: QWord;
    Usn: Int64;
    TimeStamp: Int64;
    Reason, SourceInfo, SecurityId, FileAttributes: DWORD;
    FileNameLength, FileNameOffset: Word;
  end;
{$ENDIF}

function TQuickIndex.BuildUsn(out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  drv, fs: UnicodeString;
  h: THandle;
  jd: TUsnJournalData;
  med: TMftEnumData;
  buf: array of Byte;
  got: DWORD;
  p: PByte;
  rec: PUsnRecord;
  nm: UnicodeString;
  fsName: array[0..31] of WideChar;
  flags, mcl, ser: DWORD;
  parents: array of QWord;
  i: Integer;
  rootFrn: QWord;
  fi: BY_HANDLE_FILE_INFORMATION;
  hr: THandle;

  procedure QSort(L, R: Integer);
  var
    i, j: Integer;
    pv: QWord;
    t: QWord;
    ti: Integer;
  begin
    repeat
      i := L;
      j := R;
      pv := FFrnMap[(L + R) shr 1].F;
      repeat
        while FFrnMap[i].F < pv do Inc(i);
        while FFrnMap[j].F > pv do Dec(j);
        if i <= j then
        begin
          t := FFrnMap[i].F; FFrnMap[i].F := FFrnMap[j].F; FFrnMap[j].F := t;
          ti := FFrnMap[i].I; FFrnMap[i].I := FFrnMap[j].I; FFrnMap[j].I := ti;
          Inc(i);
          Dec(j);
        end;
      until i > j;
      if L < j then QSort(L, j);
      L := i;
    until i >= R;
  end;
{$ENDIF}
begin
  Result := False;
  Err := '';
  {$IFDEF WINDOWS}
  // chỉ lập chỉ mục cả ổ: X:\
  drv := UnicodeString(ExtractFileDrive(ExpandFileName(Root)));
  if (Length(drv) <> 2) or (drv[2] <> ':') then
    Exit;
  FillChar(fsName, SizeOf(fsName), 0);
  if not GetVolumeInformationW(PWideChar(drv + '\'), nil, 0, @ser, mcl, flags, fsName, Length(fsName)) then
    Exit;
  fs := fsName;
  if not SameText(string(fs), 'NTFS') then
  begin
    Err := Format(_('%s là %s – đọc bằng cách duyệt thư mục (chỉ NTFS mới đọc nhanh được qua MFT)'), [string(drv), string(fs)]);
    Exit;
  end;
  h := CreateFileW(PWideChar('\\.\' + drv), GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
  if h = INVALID_HANDLE_VALUE then
  begin
    Err := _('Cần Quyền quản trị để đọc nhanh qua MFT – đang duyệt thư mục (chậm hơn)');
    Exit;
  end;
  if not DeviceIoControl(h, FSCTL_QUERY_USN_JOURNAL, nil, 0, @jd, SizeOf(jd), got, nil) then
  begin
    CloseHandle(h);
    Err := _('Ổ chưa bật nhật ký USN – đang duyệt thư mục');
    Exit;
  end;
  // FRN của thư mục gốc
  rootFrn := 5;
  hr := CreateFileW(PWideChar(drv + '\'), 0, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil, OPEN_EXISTING,
    FILE_FLAG_BACKUP_SEMANTICS, 0);
  if hr <> INVALID_HANDLE_VALUE then
  begin
    if GetFileInformationByHandle(hr, fi) then
      rootFrn := ((QWord(fi.nFileIndexHigh) shl 32) or fi.nFileIndexLow) and FRN_MASK;
    CloseHandle(hr);
  end;
  SetLength(buf, 1024 * 1024);
  med.StartFileReferenceNumber := 0;
  med.LowUsn := 0;
  med.HighUsn := jd.NextUsn;
  parents := nil;
  SetLength(FRefs, 0);
  while not Cancel do
  begin
    if not DeviceIoControl(h, FSCTL_ENUM_USN_DATA, @med, SizeOf(med), @buf[0], Length(buf), got, nil) then
      Break;   // ERROR_HANDLE_EOF = hết
    if got <= 8 then
      Break;
    p := @buf[8];
    while PtrUInt(p) < PtrUInt(@buf[0]) + got do
    begin
      rec := PUsnRecord(p);
      if rec^.RecordLength = 0 then
        Break;
      if rec^.MajorVersion = 2 then
      begin
        SetLength(nm, rec^.FileNameLength div 2);
        if Length(nm) > 0 then
          Move((p + rec^.FileNameOffset)^, nm[1], rec^.FileNameLength);
        AddEntry(Self, UTF8Encode(nm), -1, (rec^.FileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0);
        if Count > Length(FRefs) then
        begin
          SetLength(FRefs, Length(Entries));
          SetLength(parents, Length(Entries));
        end;
        FRefs[Count - 1] := rec^.FileReferenceNumber and FRN_MASK;
        parents[Count - 1] := rec^.ParentFileReferenceNumber and FRN_MASK;
      end;
      Inc(p, rec^.RecordLength);
    end;
    med.StartFileReferenceNumber := PQWord(@buf[0])^;
  end;
  // FRN → chỉ số
  SetLength(FFrnMap, Count);
  for i := 0 to Count - 1 do
  begin
    FFrnMap[i].F := FRefs[i];
    FFrnMap[i].I := i;
  end;
  if Count > 1 then
    QSort(0, Count - 1);
  for i := 0 to Count - 1 do
    if parents[i] = rootFrn then
      Entries[i].Parent := -1
    else
    begin
      Entries[i].Parent := IndexOfFrn(parents[i]);
      if Entries[i].Parent < 0 then
        Entries[i].Parent := -2;   // cha không thấy (mục hệ thống $Extend…) – bỏ qua khi tìm
    end;
  FRootFrn := rootFrn;
  FUsnHandle := h;
  FJournalId := jd.UsnJournalID;
  FNextUsn := jd.NextUsn;
  Root := string(drv) + '\';
  Result := not Cancel;
  {$ENDIF}
end;

function TQuickIndex.Refresh: Integer;
{$IFDEF WINDOWS}
var
  rd: TReadUsnJournalData;
  buf: array of Byte;
  got: DWORD;
  p: PByte;
  rec: PUsnRecord;
  nm: UnicodeString;
  k: Integer;
  frn, par: QWord;
  pF: array of QWord;     // FRN mới trong lần làm mới này (đã sắp xếp) – gộp vào FFrnMap một lần
  pI: array of Integer;
  np: Integer;

  { gộp các FRN mới vào bảng tra (trộn từ cuối, O(n + m)) }
  procedure MergePend;
  var
    a, b, w: Integer;
  begin
    if np = 0 then
      Exit;
    a := High(FFrnMap);
    b := np - 1;
    SetLength(FFrnMap, Length(FFrnMap) + np);
    w := High(FFrnMap);
    while b >= 0 do
    begin
      if (a >= 0) and (FFrnMap[a].F > pF[b]) then
      begin
        FFrnMap[w] := FFrnMap[a];
        Dec(a);
      end
      else
      begin
        FFrnMap[w].F := pF[b];
        FFrnMap[w].I := pI[b];
        Dec(b);
      end;
      Dec(w);
    end;
    np := 0;
  end;

  function PendPos(F: QWord): Integer;   // vị trí chèn trong danh sách chờ
  var
    lo, hi, m: Integer;
  begin
    lo := 0;
    hi := np;
    while lo < hi do
    begin
      m := (lo + hi) shr 1;
      if pF[m] < F then
        lo := m + 1
      else
        hi := m;
    end;
    Result := lo;
  end;

  function Look(F: QWord): Integer;
  var
    j: Integer;
  begin
    Result := IndexOfFrn(F);
    if (Result < 0) and (np > 0) then
    begin
      j := PendPos(F);
      if (j < np) and (pF[j] = F) then
        Result := pI[j];
    end;
  end;

  procedure AddPend(F: QWord; Idx: Integer);
  var
    j: Integer;
  begin
    if np >= 1024 then
      MergePend;   // danh sách chờ không quá dài – chèn vẫn rẻ
    if np = Length(pF) then
    begin
      SetLength(pF, np * 2 + 64);
      SetLength(pI, np * 2 + 64);
    end;
    j := PendPos(F);
    if j < np then
    begin
      Move(pF[j], pF[j + 1], (np - j) * SizeOf(QWord));
      Move(pI[j], pI[j + 1], (np - j) * SizeOf(Integer));
    end;
    pF[j] := F;
    pI[j] := Idx;
    Inc(np);
  end;

{$ENDIF}
begin
  Result := -1;
  {$IFDEF WINDOWS}
  if (Source <> 'usn') or (FUsnHandle = THandle(-1)) then
    Exit;
  pF := nil;
  pI := nil;
  np := 0;
  SetLength(buf, 256 * 1024);
  Result := 0;
  repeat
    FillChar(rd, SizeOf(rd), 0);
    rd.StartUsn := FNextUsn;
    rd.ReasonMask := USN_REASON_FILE_CREATE or USN_REASON_FILE_DELETE or USN_REASON_RENAME_NEW_NAME or USN_REASON_RENAME_OLD_NAME;
    rd.UsnJournalID := FJournalId;
    if not DeviceIoControl(FUsnHandle, FSCTL_READ_USN_JOURNAL, @rd, SizeOf(rd), @buf[0], Length(buf), got, nil) then
    begin
      MergePend;
      Exit(-1);   // nhật ký bị xoá / quay vòng → lập lại
    end;
    if got <= 8 then
      Break;
    FNextUsn := PInt64(@buf[0])^;
    p := @buf[8];
    while PtrUInt(p) < PtrUInt(@buf[0]) + got do
    begin
      rec := PUsnRecord(p);
      if rec^.RecordLength = 0 then
        Break;
      if rec^.MajorVersion = 2 then
      begin
        frn := rec^.FileReferenceNumber and FRN_MASK;
        par := rec^.ParentFileReferenceNumber and FRN_MASK;
        SetLength(nm, rec^.FileNameLength div 2);
        if Length(nm) > 0 then
          Move((p + rec^.FileNameOffset)^, nm[1], rec^.FileNameLength);
        k := Look(frn);
        if (rec^.Reason and USN_REASON_FILE_DELETE) <> 0 then
        begin
          if k >= 0 then
            Entries[k].Parent := -2;      // đánh dấu đã xoá
          Inc(Result);
        end
        else if (rec^.Reason and (USN_REASON_FILE_CREATE or USN_REASON_RENAME_NEW_NAME)) <> 0 then
        begin
          if k < 0 then
          begin
            AddEntry(Self, UTF8Encode(nm), -1, (rec^.FileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0);
            k := Count - 1;
            if Count > Length(FRefs) then
              SetLength(FRefs, Length(Entries));
            FRefs[k] := frn;
            // thêm vào danh sách chờ, cuối lần làm mới gộp một lần vào bảng tra FRN
            AddPend(frn, k);
          end
          else
          begin
            Entries[k].Name := UTF8Encode(nm);
            Entries[k].Key := QfFold(Entries[k].Name);
          end;
          if par = FRootFrn then
            Entries[k].Parent := -1
          else
          begin
            Entries[k].Parent := Look(par);
            if Entries[k].Parent < 0 then
              Entries[k].Parent := -2;
          end;
          Inc(Result);
        end;
      end;
      Inc(p, rec^.RecordLength);
    end;
  until got <= 8;
  MergePend;
  SetLength(Entries, Count);
  Built := Now;
  {$ENDIF}
end;

function TQuickIndex.PathOf(I: Integer): string;
var
  n: Integer;
begin
  Result := '';
  n := 0;
  while (I >= 0) and (n < 256) do
  begin
    if Result = '' then
      Result := Entries[I].Name
    else
      Result := Entries[I].Name + PathDelim + Result;
    I := Entries[I].Parent;
    Inc(n);
  end;
  if I = -2 then
    Exit('');   // đã xoá / ngoài cây
  Result := IncludeTrailingPathDelimiter(Root) + Result;
end;

{ ── truy vấn ───────────────────────────────────────────────────────── }

function ParseSize(S: string): Int64;
var
  m: Int64;
  d: Double;
  fs: TFormatSettings;
begin
  S := LowerCase(Trim(S));
  m := 1;
  if AnsiEndsStr('kb', S) or AnsiEndsStr('k', S) then m := 1024
  else if AnsiEndsStr('mb', S) or AnsiEndsStr('m', S) then m := 1024 * 1024
  else if AnsiEndsStr('gb', S) or AnsiEndsStr('g', S) then m := Int64(1024) * 1024 * 1024
  else if AnsiEndsStr('tb', S) or AnsiEndsStr('t', S) then m := Int64(1024) * 1024 * 1024 * 1024;
  while (S <> '') and not (S[Length(S)] in ['0'..'9']) do
    Delete(S, Length(S), 1);
  S := StringReplace(S, ',', '.', []);
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  d := StrToFloatDef(S, -1, fs);
  if d < 0 then
    Exit(-1);
  Result := Round(d * m);
end;

procedure Push(var A: TStringArray; const S: string);
begin
  if S = '' then
    Exit;
  SetLength(A, Length(A) + 1);
  A[High(A)] := S;
end;

function TryISOStrToDate(const S: string; out D: TDateTime): Boolean;
var
  y, m, dd: Integer;
begin
  Result := (Length(S) >= 10) and (S[5] = '-') and TryStrToInt(Copy(S, 1, 4), y) and TryStrToInt(Copy(S, 6, 2), m) and
    TryStrToInt(Copy(S, 9, 2), dd) and TryEncodeDate(y, m, dd, D);
end;

function QfParse(const Q: string): TQfQuery;
var
  toks: TStringList;
  i, k: Integer;
  t, v, cur: string;
  inq: Boolean;
  e: string;
  d: TDateTime;
begin
  Result := Default(TQfQuery);
  Result.MinSize := -1;
  Result.MaxSize := -1;
  toks := TStringList.Create;
  try
    // tách theo dấu cách, giữ "cụm có dấu cách"
    cur := '';
    inq := False;
    for i := 1 to Length(Q) do
      if Q[i] = '"' then
        inq := not inq
      else if (Q[i] = ' ') and not inq then
      begin
        if cur <> '' then toks.Add(cur);
        cur := '';
      end
      else
        cur := cur + Q[i];
    if cur <> '' then
      toks.Add(cur);
    for t in toks do
    begin
      k := Pos(':', t);
      v := '';
      if k > 1 then
        v := Copy(t, k + 1, MaxInt);
      if AnsiStartsText('ext:', t) then
      begin
        for e in v.Split([',', ';', '|']) do
          Push(Result.Exts, LowerCase(Trim(TrimLeftSet(e, ['.', '*']))));
      end
      else if AnsiStartsText('path:', t) then
        Push(Result.PathWords, QfFold(v))
      else if SameText(t, 'folder:') or SameText(t, 'dir:') or SameText(t, 'thumuc:') then
        Result.DirsOnly := True
      else if SameText(t, 'file:') then
        Result.FilesOnly := True
      else if AnsiStartsText('size:', t) then
      begin
        if (v <> '') and (v[1] = '>') then
          Result.MinSize := ParseSize(Copy(v, 2, MaxInt))
        else if (v <> '') and (v[1] = '<') then
          Result.MaxSize := ParseSize(Copy(v, 2, MaxInt))
        else
          Result.MinSize := ParseSize(v);
      end
      else if AnsiStartsText('modified:', t) or AnsiStartsText('dm:', t) then
      begin
        e := TrimLeftSet(v, ['<', '>', '=']);
        if TryISOStrToDate(e, d) or TryStrToDate(e, d) then
        begin
          if (v <> '') and (v[1] = '<') then
            Result.Before := d
          else
            Result.After := d;
        end;
      end
      else if (t <> '') and (t[1] = '!') then
        Push(Result.NotWords, QfFold(Copy(t, 2, MaxInt)))
      else if (Pos('*', t) > 0) or (Pos('?', t) > 0) then
        Push(Result.Masks, QfFold(t))
      else
        Push(Result.Words, QfFold(t));
    end;
  finally
    toks.Free;
  end;
  Result.Valid := (Length(Result.Words) + Length(Result.Masks) + Length(Result.Exts) + Length(Result.PathWords) > 0) or
    Result.DirsOnly or (Result.MinSize >= 0) or (Result.MaxSize >= 0);
end;

function NameOk(const E: TQfEntry; const Q: TQfQuery): Boolean;
var
  w, x: string;
begin
  if Q.DirsOnly and not E.IsDir then Exit(False);
  if Q.FilesOnly and E.IsDir then Exit(False);
  for w in Q.Words do
    if Pos(w, E.Key) = 0 then
      Exit(False);
  for w in Q.NotWords do
    if Pos(w, E.Key) > 0 then
      Exit(False);
  for w in Q.Masks do
    if not WildMatch(w, E.Key) then
      Exit(False);
  if Length(Q.Exts) > 0 then
  begin
    if E.IsDir then
      Exit(False);
    x := LowerCase(Copy(ExtractFileExt(E.Key), 2, MaxInt));
    Result := False;
    for w in Q.Exts do
      if w = x then
        Exit(True);
    Exit(False);
  end;
  Result := True;
end;

function QfSearch(const Idx: array of TQuickIndex; const Q: string; Limit: Integer; const Under: string;
  out Total: Integer): TQfHitArray;
const
  STAT_CAP = 300000;  // lọc theo dung lượng / ngày: tối đa số mục kiểm tra
var
  qq: TQfQuery;
  x: TQuickIndex;
  i, n, statted: Integer;
  p, und, fp: string;
  ok, needStat: Boolean;
  sr: TSearchRec;
  w: string;
  h: TQfHit;
begin
  Result := nil;
  Total := 0;
  qq := QfParse(Q);
  if not qq.Valid then
    Exit;
  needStat := (qq.MinSize >= 0) or (qq.MaxSize >= 0) or (qq.After > 0) or (qq.Before > 0);
  und := '';
  if Under <> '' then
    und := QfFold(IncludeTrailingPathDelimiter(Under));
  statted := 0;
  for x in Idx do
  begin
    if x = nil then
      Continue;
    for i := 0 to x.Count - 1 do
    begin
      if (x.Entries[i].Parent = -2) or not NameOk(x.Entries[i], qq) then
        Continue;
      p := '';
      if (Length(qq.PathWords) > 0) or (und <> '') then
      begin
        p := x.PathOf(i);
        if p = '' then
          Continue;
        fp := QfFold(p);
        if (und <> '') and (Pos(und, fp) <> 1) then
          Continue;
        ok := True;
        for w in qq.PathWords do
          if Pos(w, fp) = 0 then
          begin
            ok := False;
            Break;
          end;
        if not ok then
          Continue;
      end;
      h.IsDir := x.Entries[i].IsDir;
      h.Size := -1;
      h.Modified := 0;
      if needStat then
      begin
        if statted >= STAT_CAP then
          Continue;
        Inc(statted);
        if p = '' then
          p := x.PathOf(i);
        if (p = '') or (SysUtils.FindFirst(p, faAnyFile, sr) <> 0) then
          Continue;
        h.Size := sr.Size;
        h.Modified := FileDateToDateTime(sr.Time);
        SysUtils.FindClose(sr);
        if (qq.MinSize >= 0) and (h.IsDir or (h.Size < qq.MinSize)) then Continue;
        if (qq.MaxSize >= 0) and (h.IsDir or (h.Size > qq.MaxSize)) then Continue;
        if (qq.After > 0) and (h.Modified < qq.After) then Continue;
        if (qq.Before > 0) and (h.Modified >= qq.Before) then Continue;
      end;
      Inc(Total);
      if Length(Result) < Limit then
      begin
        if p = '' then
          p := x.PathOf(i);
        if p = '' then
        begin
          Dec(Total);
          Continue;
        end;
        h.Path := p;
        n := Length(Result);
        SetLength(Result, n + 1);
        Result[n] := h;
      end;
    end;
  end;
  // dung lượng / ngày sửa cho kết quả hiện ra
  for i := 0 to High(Result) do
    if (Result[i].Size < 0) and (SysUtils.FindFirst(Result[i].Path, faAnyFile, sr) = 0) then
    begin
      Result[i].Size := IfThen(Result[i].IsDir, -1, sr.Size);
      Result[i].Modified := FileDateToDateTime(sr.Time);
      SysUtils.FindClose(sr);
    end;
end;

function QfDrives: TStringArray;
{$IFDEF WINDOWS}
var
  c: Char;
  t: UINT;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  for c := 'C' to 'Z' do
  begin
    t := GetDriveTypeW(PWideChar(UnicodeString(c + ':\')));
    if (t = DRIVE_FIXED) and DirectoryExists(c + ':\') then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := c + ':\';
    end;
  end;
  {$ELSE}
  SetLength(Result, 1);
  Result[0] := '/';
  {$ENDIF}
end;

function QfJson(const H: TQfHitArray; Total: Integer; const Q: string): string;
var
  o, x: TJSONObject;
  a: TJSONArray;
  it: TQfHit;
begin
  o := TJSONObject.Create;
  try
    o.Add('query', Q);
    o.Add('total', Total);
    a := TJSONArray.Create;
    o.Add('results', a);
    for it in H do
    begin
      x := TJSONObject.Create;
      x.Add('path', it.Path);
      x.Add('folder', it.IsDir);
      if it.Size >= 0 then
        x.Add('size', it.Size);
      if it.Modified > 0 then
        x.Add('modified', FormatDateTime('yyyy-mm-dd hh:nn', it.Modified));
      a.Add(x);
    end;
    Result := o.FormatJSON([foSingleLineArray, foSingleLineObject], 1);
  finally
    o.Free;
  end;
end;

end.
