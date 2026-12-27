{ tFolderAudit – danh mục file kèm mã băm SHA-256 (PRO · thử nghiệm) và kiểm tra theo danh mục.
  Danh mục: CSV (đường dẫn tương đối, dung lượng, ngày sửa, SHA-256) + file .sha256 cùng định dạng lệnh
  sha256sum / Get-FileHash (kiểm tra được bằng công cụ khác). Mã băm của chính file .sha256 ghi vào báo cáo
  để phát hiện danh mục bị sửa sau này. Đọc toàn bộ nội dung từng file – chậm với dữ liệu lớn. }
unit tfa_manifest;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model;

type
  TManifestEntry = record
    Rel: string;          // đường dẫn tương đối so với thư mục gốc (dấu \ trên Windows, / nơi khác)
    Size: Int64;
    MTime: TDateTime;
    Hash: string;         // 64 ký tự hex thường; '' = không đọc được
  end;
  TManifestEntryArray = array of TManifestEntry;

  { tiến độ: Done / Total byte, đường dẫn đang đọc; Cancel := True để dừng }
  TManifestProgress = procedure(DoneBytes, TotalBytes: Int64; const Path: string; var Cancel: Boolean) of object;

  TManifestSummary = record
    Has: Boolean;
    Partial: Boolean;      // bị dừng giữa chừng
    Count, Failed: Int64;
    Bytes: Int64;
    ElapsedMs: Int64;
    CsvFile, SumFile: string;
    SumDigest: string;     // SHA-256 của file .sha256 (niêm phong danh mục)
  end;

  TManifest = class
  public
    Root: string;
    Created: TDateTime;
    Entries: TManifestEntryArray;
    Count: Integer;
    Failed: TStringList;   // đường dẫn tương đối không đọc được
    Partial: Boolean;
    Bytes: Int64;
    ElapsedMs: Int64;
    constructor Create;
    destructor Destroy; override;
    procedure Add(const ARel: string; ASize: Int64; AMTime: TDateTime; const AHash: string);
    function IndexOf(const ARel: string): Integer;   // tìm (không phân biệt hoa thường trên Windows)
    procedure Sort;
  end;

{ SHA-256 của một file (Windows: đường dẫn dài, mở chia sẻ); '' nếu lỗi / dừng }
function HashFileSha256(const Path: string; Cancel: PBoolean = nil; Progress: TManifestProgress = nil;
  BaseDone: Int64 = 0; Total: Int64 = 0): string;
{ dựng danh mục từ cây đã quét (đọc nội dung từng file) }
function BuildManifest(Root: TDirNode; Progress: TManifestProgress = nil): TManifest;
procedure WriteManifestCsv(M: TManifest; const FileName: string; Sep: Char);
procedure WriteManifestSums(M: TManifest; const FileName: string);
{ đọc danh mục: CSV của tFolderAudit hoặc file kiểu sha256sum ("<hash>  <đường dẫn>" / "<hash> *<đường dẫn>") }
function LoadManifest(const FileName: string; out Err: string): TManifest;
{ ghi CSV + .sha256 cạnh BaseName (không đuôi) – trả về tóm tắt cho báo cáo }
function ExportManifest(Root: TDirNode; const BaseName: string; Sep: Char; Progress: TManifestProgress = nil): TManifestSummary;
function NormRel(const S: string): string;

implementation

uses
  Math, StrUtils, DateUtils, tkit_sha256, tfa_dup, tfa_fmt, tfa_i18n;

const
  CHUNK = 1024 * 1024;

function NormRel(const S: string): string;
begin
  Result := StringReplace(S, '/', PathDelim, [rfReplaceAll]);
  Result := StringReplace(Result, '\', PathDelim, [rfReplaceAll]);
  while (Result <> '') and (Result[1] = PathDelim) do
    Delete(Result, 1, 1);
  if Copy(Result, 1, 2) = '.' + PathDelim then
    Delete(Result, 1, 2);
end;

{ ---------- TManifest ---------- }

constructor TManifest.Create;
begin
  inherited Create;
  Failed := TStringList.Create;
  Created := Now;
end;

destructor TManifest.Destroy;
begin
  Failed.Free;
  inherited Destroy;
end;

procedure TManifest.Add(const ARel: string; ASize: Int64; AMTime: TDateTime; const AHash: string);
begin
  if Count = Length(Entries) then
    SetLength(Entries, Max(256, Count * 2));
  Entries[Count].Rel := ARel;
  Entries[Count].Size := ASize;
  Entries[Count].MTime := AMTime;
  Entries[Count].Hash := AHash;
  Inc(Count);
  if ASize > 0 then
    Inc(Bytes, ASize);
end;

function CmpRel(const A, B: string): Integer;
begin
  {$IFDEF WINDOWS}
  Result := CompareText(A, B);
  {$ELSE}
  Result := CompareStr(A, B);
  {$ENDIF}
end;

procedure TManifest.Sort;

  procedure Q(L, R: Integer);
  var
    i, j: Integer;
    p: string;
    t: TManifestEntry;
  begin
    repeat
      i := L;
      j := R;
      p := Entries[(L + R) div 2].Rel;
      repeat
        while CmpRel(Entries[i].Rel, p) < 0 do Inc(i);
        while CmpRel(Entries[j].Rel, p) > 0 do Dec(j);
        if i <= j then
        begin
          t := Entries[i];
          Entries[i] := Entries[j];
          Entries[j] := t;
          Inc(i);
          Dec(j);
        end;
      until i > j;
      if L < j then Q(L, j);
      L := i;
    until i >= R;
  end;

begin
  SetLength(Entries, Count);
  if Count > 1 then
    Q(0, Count - 1);
end;

function TManifest.IndexOf(const ARel: string): Integer;
var
  lo, hi, c: Integer;
begin
  // Entries đã Sort
  lo := 0;
  hi := Count - 1;
  while lo <= hi do
  begin
    Result := (lo + hi) div 2;
    c := CmpRel(Entries[Result].Rel, ARel);
    if c = 0 then
      Exit;
    if c < 0 then
      lo := Result + 1
    else
      hi := Result - 1;
  end;
  Result := -1;
end;

{ ---------- băm ---------- }

function HashFileSha256(const Path: string; Cancel: PBoolean; Progress: TManifestProgress; BaseDone: Int64;
  Total: Int64): string;
var
  fh: THandle;
  ident: string;
  buf: array of Byte;
  n: Integer;
  ctx: TSha256Ctx;
  done: Int64;
  last: QWord;
  stop: Boolean;
begin
  Result := '';
  if not OpenForRead(Path, fh, ident) then
    Exit;
  try
    SetLength(buf, CHUNK);
    ctx.Init;
    done := 0;
    last := GetTickCount64;
    repeat
      if (Cancel <> nil) and Cancel^ then
        Exit('');
      n := FileRead(fh, buf[0], CHUNK);
      if n < 0 then
        Exit('');
      if n > 0 then
      begin
        ctx.Update(buf[0], n);
        Inc(done, n);
        if Assigned(Progress) and (GetTickCount64 - last > 250) then
        begin
          last := GetTickCount64;
          stop := False;
          Progress(BaseDone + done, Total, Path, stop);
          if stop and (Cancel <> nil) then
            Cancel^ := True;
        end;
      end;
    until n < CHUNK;
    Result := ctx.Final;
  finally
    CloseFile_(fh);
  end;
end;

function BuildManifest(Root: TDirNode; Progress: TManifestProgress): TManifest;
var
  m: TManifest;
  total, done: Int64;
  cancel: Boolean;
  t0, last: QWord;

  procedure Walk(D: TDirNode; const Rel: string);
  var
    i: Integer;
    r, h, base: string;
  begin
    base := IncludeTrailingPathDelimiter(D.FullPath);
    for i := 0 to D.FileCount - 1 do
    begin
      if cancel then
        Exit;
      if D.Files[i].Deleted then
        Continue;
      if Rel = '' then
        r := D.Files[i].Name
      else
        r := Rel + PathDelim + D.Files[i].Name;
      if Assigned(Progress) and (GetTickCount64 - last > 250) then
      begin
        last := GetTickCount64;
        Progress(done, total, base + D.Files[i].Name, cancel);
        if cancel then
          Exit;
      end;
      h := HashFileSha256(base + D.Files[i].Name, @cancel, Progress, done, total);
      if cancel then
        Exit;
      if h = '' then
        m.Failed.Add(r);
      m.Add(r, D.Files[i].Size, D.Files[i].MTime, h);
      Inc(done, D.Files[i].Size);
    end;
    for i := 0 to D.DirCount - 1 do
    begin
      if cancel then
        Exit;
      if Rel = '' then
        Walk(D.Dirs[i], D.Dirs[i].Name)
      else
        Walk(D.Dirs[i], Rel + PathDelim + D.Dirs[i].Name);
    end;
  end;

begin
  m := TManifest.Create;
  Result := m;
  if Root = nil then
    Exit;
  m.Root := Root.FullPath;
  total := Root.TotalSize;
  done := 0;
  cancel := False;
  t0 := GetTickCount64;
  last := 0;
  Walk(Root, '');
  m.Partial := cancel;
  m.Sort;
  m.ElapsedMs := GetTickCount64 - t0;
end;

{ ---------- ghi / đọc ---------- }

procedure WriteManifestCsv(M: TManifest; const FileName: string; Sep: Char);
var
  L: TStringList;
  i: Integer;
begin
  L := TStringList.Create;
  try
    L.Add(_('Đường dẫn (tương đối)') + Sep + _('Dung lượng (byte)') + Sep + _('Sửa lần cuối') + Sep + 'SHA-256');
    for i := 0 to M.Count - 1 do
      with M.Entries[i] do
        // đường dẫn ghi nguyên văn (không thêm ' chống công thức): bản cũ / công cụ khác đọc danh mục vẫn khớp (@eaDir, -backup…)
        L.Add(CsvFieldRaw(Rel, Sep) + Sep + IntToStr(Size) + Sep + FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', MTime) + Sep +
          IfThen(Hash <> '', Hash, _('(không đọc được)')));
    L.WriteBOM := True;
    L.TextLineBreakStyle := tlbsCRLF;
    L.SaveToFile(FileName, TEncoding.UTF8);
  finally
    L.Free;
  end;
end;

procedure WriteManifestSums(M: TManifest; const FileName: string);
var
  L: TStringList;
  i: Integer;
begin
  // định dạng sha256sum (chế độ nhị phân "*"): đọc được bằng sha256sum -c, 7-Zip, PowerShell
  L := TStringList.Create;
  try
    for i := 0 to M.Count - 1 do
      if M.Entries[i].Hash <> '' then
        L.Add(M.Entries[i].Hash + ' *' + M.Entries[i].Rel);
    L.WriteBOM := False;
    L.TextLineBreakStyle := tlbsLF;
    L.SaveToFile(FileName, TEncoding.UTF8);
  finally
    L.Free;
  end;
end;

function IsHex64(const S: string): Boolean;
var
  i: Integer;
begin
  Result := Length(S) = 64;
  if Result then
    for i := 1 to 64 do
      if not (S[i] in ['0'..'9', 'a'..'f', 'A'..'F']) then
        Exit(False);
end;

function SplitCsv(const Line: string; Sep: Char): TStringArray;
var
  i, n: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  cur := '';
  q := False;
  i := 1;
  while i <= Length(Line) do
  begin
    if q then
    begin
      if Line[i] = '"' then
      begin
        if (i < Length(Line)) and (Line[i + 1] = '"') then
        begin
          cur := cur + '"';
          Inc(i);
        end
        else
          q := False;
      end
      else
        cur := cur + Line[i];
    end
    else if Line[i] = '"' then
      q := True
    else if Line[i] = Sep then
    begin
      n := Length(Result);
      SetLength(Result, n + 1);
      Result[n] := cur;
      cur := '';
    end
    else
      cur := cur + Line[i];
    Inc(i);
  end;
  n := Length(Result);
  SetLength(Result, n + 1);
  Result[n] := cur;
end;

function LoadManifest(const FileName: string; out Err: string): TManifest;
var
  L: TStringList;
  i, k: Integer;
  ln, h, p: string;
  sep: Char;
  a: TStringArray;
  d: TDateTime;
  fs: TFormatSettings;
begin
  Err := '';
  Result := TManifest.Create;
  Result.Root := ExtractFileDir(FileName);
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(FileName, TEncoding.UTF8);
    except
      on E: Exception do
      begin
        Err := E.Message;
        Exit;
      end;
    end;
    if L.Count = 0 then
    begin
      Err := _('File danh mục trống');
      Exit;
    end;
    ln := L[0];
    if (Length(ln) >= 3) and (ln[1] = #$EF) then
      Delete(ln, 1, 3);
    fs := DefaultFormatSettings;
    fs.DateSeparator := '-';
    fs.TimeSeparator := ':';
    fs.ShortDateFormat := 'yyyy-mm-dd';
    if (Pos('SHA-256', ln) > 0) and ((Pos(';', ln) > 0) or (Pos(',', ln) > 0) or (Pos(#9, ln) > 0)) then
    begin
      // CSV của tFolderAudit: đường dẫn;dung lượng;ngày;hash
      if Pos(';', ln) > 0 then sep := ';' else if Pos(#9, ln) > 0 then sep := #9 else sep := ',';
      for i := 1 to L.Count - 1 do
      begin
        a := SplitCsv(L[i], sep);
        if Length(a) < 4 then
          Continue;
        if not TryStrToDateTime(a[2], d, fs) then
          d := 0;
        h := LowerCase(Trim(a[3]));
        if not IsHex64(h) then
          h := '';
        Result.Add(NormRel(CsvUnFormula(a[0])), StrToInt64Def(a[1], -1), d, h);
      end;
    end
    else
    begin
      // sha256sum: "<hash>  <path>" hoặc "<hash> *<path>"; Get-FileHash dạng bảng không hỗ trợ
      for i := 0 to L.Count - 1 do
      begin
        ln := Trim(L[i]);
        if (i = 0) and (Length(ln) >= 3) and (ln[1] = #$EF) then
          Delete(ln, 1, 3);
        if (ln = '') or (ln[1] = '#') then
          Continue;
        h := Copy(ln, 1, 64);
        if not IsHex64(h) then
          Continue;
        p := Copy(ln, 65, MaxInt);
        k := 1;
        while (k <= Length(p)) and (p[k] in [' ', '*']) do
          Inc(k);
        p := Copy(p, k, MaxInt);
        if p <> '' then
          Result.Add(NormRel(p), -1, 0, LowerCase(h));
      end;
    end;
    if Result.Count = 0 then
      Err := _('Không đọc được dòng nào – cần CSV danh mục của tFolderAudit hoặc file .sha256 (định dạng sha256sum).');
    Result.Sort;
  finally
    L.Free;
  end;
end;

function ExportManifest(Root: TDirNode; const BaseName: string; Sep: Char; Progress: TManifestProgress): TManifestSummary;
var
  m: TManifest;
begin
  Result := Default(TManifestSummary);
  m := BuildManifest(Root, Progress);
  try
    Result.CsvFile := BaseName + '_sha256.csv';
    Result.SumFile := BaseName + '.sha256';
    WriteManifestCsv(m, Result.CsvFile, Sep);
    WriteManifestSums(m, Result.SumFile);
    Result.SumDigest := Sha256File(Result.SumFile);
    Result.Has := True;
    Result.Partial := m.Partial;
    Result.Count := m.Count;
    Result.Failed := m.Failed.Count;
    Result.Bytes := m.Bytes;
    Result.ElapsedMs := m.ElapsedMs;
  finally
    m.Free;
  end;
end;

end.
