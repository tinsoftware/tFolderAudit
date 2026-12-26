{ tFolderAudit – tìm file theo điều kiện trên kết quả quét (không đọc lại ổ đĩa).
  Mọi điều kiện đã đặt phải cùng đúng (VÀ). Bộ điều kiện viết gọn thành chuỗi để lưu & dùng ở dòng lệnh (--find):
    name=*.pst,*.ost ; notname=~$* ; ext=mp4,mkv ; path=Kế toán ; size>=1GB ; size<10GB ;
    age>=365 (sửa cách đây ≥ 365 ngày) ; age<=7 ; after=2025-01-01 ; before=2026-01-01 ;
    attr=H,S (có đủ các thuộc tính) ; noattr=R
  Thuộc tính: R chỉ đọc · H ẩn · S hệ thống · A lưu trữ · C nén · E mã hoá · O chỉ lưu trên mạng (OneDrive…) · L liên kết.
  ext=- : file không có đuôi. Không phụ thuộc LCL (dùng chung giao diện, dòng lệnh, bản NAS). }
unit tfa_find;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_report;

const
  FIND_MAX_DEFAULT = 100000;

type
  TFindQuery = record
    Names, NotNames: TStringArray;   // mẫu tên (* ?), không phân biệt hoa thường
    Exts: TStringArray;              // không dấu chấm, chữ thường; '-' = không đuôi
    PathHas: string;                 // thư mục (tính từ gốc quét) chứa chuỗi này
    MinSize, MaxSize: Int64;         // -1 = không đặt; MinSize ≤ size < MaxSize
    OlderDays, NewerDays: Integer;   // -1 = không đặt; sửa cách đây ≥ OlderDays / ≤ NewerDays ngày
    After, Before: TDateTime;        // 0 = không đặt; After ≤ sửa < Before
    AttrAll, AttrNone: LongWord;     // FILE_ATTRIBUTE_* phải có đủ / không được có
  end;

  TFindResult = record
    Refs: TFileRefArray;
    Count: Int64;        // số file khớp (kể cả vượt giới hạn)
    Size: Int64;
    Truncated: Boolean;
  end;

function EmptyFindQuery: TFindQuery;
function FindQueryIsEmpty(const Q: TFindQuery): Boolean;
{ chuỗi → bộ điều kiện; Err <> '' nếu có phần không hiểu }
function ParseFindQuery(const S: string; out Err: string): TFindQuery;
function FindQueryToStr(const Q: TFindQuery): string;
{ mô tả dễ đọc: "tên *.pst · ≥ 1 GB · sửa cách đây ≥ 365 ngày" }
function FindQueryText(const Q: TFindQuery): string;
function FileMatchesQuery(const Q: TFindQuery; Dir: TDirNode; const F: TFileItem; const RelDir: string;
  RefDate: TDateTime): Boolean;
function RunFind(Root: TDirNode; const Q: TFindQuery; RefDate: TDateTime; MaxResults: Integer = FIND_MAX_DEFAULT): TFindResult;
procedure WriteFindCsv(Root: TDirNode; const Refs: TFileRefArray; const FileName: string; Sep: Char);
{ thuộc tính dạng chữ "RHSA" }
function AttrLetters(A: LongWord): string;
function ParseAttrLetters(const S: string; out Mask: LongWord): Boolean;

implementation

uses
  Math, StrUtils, DateUtils, tfa_scan, tfa_fmt, tfa_dup, tfa_i18n, tfa_ftype;

const
  ATTR_R = $1; ATTR_H = $2; ATTR_S = $4; ATTR_A = $20; ATTR_L = $400; ATTR_C = $800;
  ATTR_O = $1000; ATTR_E = $4000; ATTR_RECALL = $400000;
  ALetters: array[0..7] of Char = ('R', 'H', 'S', 'A', 'C', 'E', 'O', 'L');
  AMasks: array[0..7] of LongWord = (ATTR_R, ATTR_H, ATTR_S, ATTR_A, ATTR_C, ATTR_E, ATTR_O or ATTR_RECALL, ATTR_L);

function EmptyFindQuery: TFindQuery;
begin
  Result := Default(TFindQuery);
  Result.MinSize := -1;
  Result.MaxSize := -1;
  Result.OlderDays := -1;
  Result.NewerDays := -1;
end;

function FindQueryIsEmpty(const Q: TFindQuery): Boolean;
begin
  Result := (Length(Q.Names) = 0) and (Length(Q.NotNames) = 0) and (Length(Q.Exts) = 0) and (Q.PathHas = '') and
    (Q.MinSize < 0) and (Q.MaxSize < 0) and (Q.OlderDays < 0) and (Q.NewerDays < 0) and (Q.After = 0) and
    (Q.Before = 0) and (Q.AttrAll = 0) and (Q.AttrNone = 0);
end;

function AttrLetters(A: LongWord): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(ALetters) do
    if (A and AMasks[i]) <> 0 then
      Result := Result + ALetters[i];
end;

function ParseAttrLetters(const S: string; out Mask: LongWord): Boolean;
var
  i, k: Integer;
  c: Char;
  ok: Boolean;
begin
  Mask := 0;
  Result := True;
  for i := 1 to Length(S) do
  begin
    c := UpCase(S[i]);
    if c in [',', ' ', ';', '+'] then
      Continue;
    ok := False;
    for k := 0 to High(ALetters) do
      if ALetters[k] = c then
      begin
        Mask := Mask or AMasks[k];
        ok := True;
      end;
    if not ok then
      Result := False;
  end;
end;

function SplitList(const S: string): TStringArray;
var
  parts: TStringArray;
  i: Integer;
  t: string;
begin
  Result := nil;
  parts := S.Split([',', '|']);
  for i := 0 to High(parts) do
  begin
    t := Trim(parts[i]);
    if t <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := t;
    end;
  end;
end;

function JoinList(const A: TStringArray): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(A) do
    Result := Result + IfThen(i > 0, ',') + A[i];
end;

function ParseDate(const S: string; out D: TDateTime): Boolean;
var
  y, m, dd: Integer;
  p: TStringArray;
begin
  // yyyy-mm-dd hoặc dd/mm/yyyy
  Result := False;
  D := 0;
  if Pos('-', S) > 0 then
  begin
    p := S.Split(['-']);
    if Length(p) <> 3 then
      Exit;
    y := StrToIntDef(p[0], 0); m := StrToIntDef(p[1], 0); dd := StrToIntDef(p[2], 0);
  end
  else
  begin
    p := S.Split(['/']);
    if Length(p) <> 3 then
      Exit;
    dd := StrToIntDef(p[0], 0); m := StrToIntDef(p[1], 0); y := StrToIntDef(p[2], 0);
  end;
  Result := IsValidDate(y, m, dd);
  if Result then
    D := EncodeDate(y, m, dd);
end;

function ParseFindQuery(const S: string; out Err: string): TFindQuery;
var
  cl: TStringArray;
  i, k: Integer;
  c, key, op, val, gerr, g, e: string;
  grp: TStringArray;
  v: Int64;
  d: TDateTime;
  m: LongWord;

  procedure Bad;
  begin
    Err := Err + IfThen(Err <> '', '; ') + c;
  end;

begin
  Result := EmptyFindQuery;
  Err := '';
  cl := S.Split([';', #10, #13]);
  for i := 0 to High(cl) do
  begin
    c := Trim(cl[i]);
    if c = '' then
      Continue;
    k := 1;
    while (k <= Length(c)) and (c[k] in ['a'..'z', 'A'..'Z']) do
      Inc(k);
    key := LowerCase(Copy(c, 1, k - 1));
    op := '';
    while (k <= Length(c)) and (c[k] in ['<', '>', '=', ' ']) do
    begin
      if c[k] <> ' ' then
        op := op + c[k];
      Inc(k);
    end;
    val := Trim(Copy(c, k, MaxInt));
    if (key = '') or (op = '') then
    begin
      Bad;
      Continue;
    end;
    if (key = 'name') and (op = '=') then
      Result.Names := SplitList(val)
    else if (key = 'notname') and (op = '=') then
      Result.NotNames := SplitList(val)
    else if (key = 'ext') and (op = '=') then
    begin
      Result.Exts := SplitList(LowerCase(val));
      for k := 0 to High(Result.Exts) do
        if (Result.Exts[k] <> '') and (Result.Exts[k][1] = '.') then
          Result.Exts[k] := Copy(Result.Exts[k], 2, MaxInt)
        else if Copy(Result.Exts[k], 1, 2) = '*.' then
          Result.Exts[k] := Copy(Result.Exts[k], 3, MaxInt);
    end
    else if (key = 'type') and (op = '=') then
    begin
      // nhóm loại file (Tìm file › Theo loại): video, image, audio, doc… → danh sách đuôi
      grp := FtParseGroups(val, gerr);
      if (gerr <> '') or (Length(grp) = 0) then
        Bad
      else
        for g in grp do
          if FtGroupIndex(g) >= 0 then
            for e in Trim(FT_GROUPS[FtGroupIndex(g)].Exts).Split([' ']) do
            begin
              k := Length(Result.Exts);
              SetLength(Result.Exts, k + 1);
              Result.Exts[k] := e;
            end;
    end
    else if (key = 'path') and (op = '=') then
      Result.PathHas := val
    else if key = 'size' then
    begin
      v := ParseSizeText(val, -1);
      if v < 0 then
        Bad
      else if (op = '>=') or (op = '>') or (op = '=>') then
        Result.MinSize := v + IfThen(op = '>', 1, 0)
      else if (op = '<') or (op = '<=') or (op = '=<') then
        Result.MaxSize := v + IfThen(op <> '<', 1, 0)
      else
        Bad;
    end
    else if key = 'age' then
    begin
      v := StrToIntDef(val, -1);
      if v < 0 then
        Bad
      else if (op = '>=') or (op = '>') then
        Result.OlderDays := v + IfThen(op = '>', 1, 0)
      else if (op = '<=') or (op = '<') then
        Result.NewerDays := Max(0, v - IfThen(op = '<', 1, 0))
      else
        Bad;
    end
    else if (key = 'after') and (op = '=') and ParseDate(val, d) then
      Result.After := d
    else if (key = 'before') and (op = '=') and ParseDate(val, d) then
      Result.Before := d
    else if (key = 'attr') and (op = '=') and ParseAttrLetters(val, m) then
      Result.AttrAll := m
    else if (key = 'noattr') and (op = '=') and ParseAttrLetters(val, m) then
      Result.AttrNone := m
    else
      Bad;
  end;
end;

function FindQueryToStr(const Q: TFindQuery): string;

  procedure Add(const S: string);
  begin
    Result := Result + IfThen(Result <> '', '; ') + S;
  end;

begin
  Result := '';
  if Length(Q.Names) > 0 then Add('name=' + JoinList(Q.Names));
  if Length(Q.NotNames) > 0 then Add('notname=' + JoinList(Q.NotNames));
  if Length(Q.Exts) > 0 then Add('ext=' + JoinList(Q.Exts));
  if Q.PathHas <> '' then Add('path=' + Q.PathHas);
  if Q.MinSize >= 0 then Add('size>=' + IntToStr(Q.MinSize));
  if Q.MaxSize >= 0 then Add('size<' + IntToStr(Q.MaxSize));
  if Q.OlderDays >= 0 then Add('age>=' + IntToStr(Q.OlderDays));
  if Q.NewerDays >= 0 then Add('age<=' + IntToStr(Q.NewerDays));
  if Q.After > 0 then Add('after=' + FormatDateTime('yyyy"-"mm"-"dd', Q.After));
  if Q.Before > 0 then Add('before=' + FormatDateTime('yyyy"-"mm"-"dd', Q.Before));
  if Q.AttrAll <> 0 then Add('attr=' + AttrLetters(Q.AttrAll));
  if Q.AttrNone <> 0 then Add('noattr=' + AttrLetters(Q.AttrNone));
end;

function FindQueryText(const Q: TFindQuery): string;

  procedure Add(const S: string);
  begin
    Result := Result + IfThen(Result <> '', ' · ') + S;
  end;

begin
  Result := '';
  if Length(Q.Names) > 0 then Add(_('tên ') + JoinList(Q.Names));
  if Length(Q.NotNames) > 0 then Add(_('trừ tên ') + JoinList(Q.NotNames));
  if Length(Q.Exts) > 0 then Add(_('đuôi ') + JoinList(Q.Exts));
  if Q.PathHas <> '' then Add(_('thư mục có "') + Q.PathHas + '"');
  if Q.MinSize >= 0 then Add('≥ ' + FmtSize(Q.MinSize));
  if Q.MaxSize >= 0 then Add('< ' + FmtSize(Q.MaxSize));
  if Q.OlderDays >= 0 then Add(Format(_('sửa cách đây ≥ %d ngày'), [Q.OlderDays]));
  if Q.NewerDays >= 0 then Add(Format(_('sửa trong %d ngày gần đây'), [Q.NewerDays]));
  if Q.After > 0 then Add(_('sửa từ ') + FmtDateOnly(Q.After));
  if Q.Before > 0 then Add(_('sửa trước ') + FmtDateOnly(Q.Before));
  if Q.AttrAll <> 0 then Add(_('có thuộc tính ') + AttrLetters(Q.AttrAll));
  if Q.AttrNone <> 0 then Add(_('không có thuộc tính ') + AttrLetters(Q.AttrNone));
  if Result = '' then
    Result := _('mọi file');
end;

function FileMatchesQuery(const Q: TFindQuery; Dir: TDirNode; const F: TFileItem; const RelDir: string;
  RefDate: TDateTime): Boolean;
var
  i: Integer;
  ok: Boolean;
  e: string;
begin
  Result := False;
  if F.Deleted then
    Exit;
  if (Q.MinSize >= 0) and (F.Size < Q.MinSize) then Exit;
  if (Q.MaxSize >= 0) and (F.Size >= Q.MaxSize) then Exit;
  if (Q.OlderDays >= 0) and (F.MTime > RefDate - Q.OlderDays) then Exit;
  if (Q.NewerDays >= 0) and (F.MTime < RefDate - Q.NewerDays) then Exit;
  if (Q.After > 0) and (F.MTime < Q.After) then Exit;
  if (Q.Before > 0) and (F.MTime >= Q.Before) then Exit;
  if (Q.AttrAll <> 0) then
    for i := 0 to High(AMasks) do
      if ((Q.AttrAll and AMasks[i]) <> 0) and ((F.Attr and AMasks[i]) = 0) then
        Exit;
  if (Q.AttrNone <> 0) and ((F.Attr and Q.AttrNone) <> 0) then Exit;
  if Length(Q.Exts) > 0 then
  begin
    e := ExtOf(F.Name);
    ok := False;
    for i := 0 to High(Q.Exts) do
      if ((Q.Exts[i] = '-') and (e = '')) or (Q.Exts[i] = e) then
      begin
        ok := True;
        Break;
      end;
    if not ok then Exit;
  end;
  if Length(Q.Names) > 0 then
  begin
    ok := False;
    for i := 0 to High(Q.Names) do
      if WildMatch(Q.Names[i], F.Name) or ((Pos('*', Q.Names[i]) = 0) and (Pos('?', Q.Names[i]) = 0) and
        (Pos(LowerCase(Q.Names[i]), LowerCase(F.Name)) > 0)) then
      begin
        ok := True;
        Break;
      end;
    if not ok then Exit;
  end;
  for i := 0 to High(Q.NotNames) do
    if WildMatch(Q.NotNames[i], F.Name) then
      Exit;
  if (Q.PathHas <> '') and (Pos(LowerCase(Q.PathHas), LowerCase(RelDir)) = 0) then
    Exit;
  Result := True;
end;

function RunFind(Root: TDirNode; const Q: TFindQuery; RefDate: TDateTime; MaxResults: Integer): TFindResult;
var
  n: Integer;

  function SzOf(const R: TFileRef): Int64;
  begin
    Result := R.Dir.Files[R.Idx].Size;
  end;

  { đống nhỏ nhất (min-heap) theo dung lượng: giữ MaxResults file lớn nhất }
  procedure HeapUp(k: Integer);
  var
    p: Integer;
    t: TFileRef;
  begin
    while k > 0 do
    begin
      p := (k - 1) div 2;
      if SzOf(Result.Refs[p]) <= SzOf(Result.Refs[k]) then
        Break;
      t := Result.Refs[p];
      Result.Refs[p] := Result.Refs[k];
      Result.Refs[k] := t;
      k := p;
    end;
  end;

  procedure HeapDown(k: Integer);
  var
    c: Integer;
    t: TFileRef;
  begin
    repeat
      c := 2 * k + 1;
      if c >= n then
        Break;
      if (c + 1 < n) and (SzOf(Result.Refs[c + 1]) < SzOf(Result.Refs[c])) then
        Inc(c);
      if SzOf(Result.Refs[k]) <= SzOf(Result.Refs[c]) then
        Break;
      t := Result.Refs[c];
      Result.Refs[c] := Result.Refs[k];
      Result.Refs[k] := t;
      k := c;
    until False;
  end;

  procedure Walk(D: TDirNode; const Rel: string);
  var
    i: Integer;
    r: string;
  begin
    for i := 0 to D.FileCount - 1 do
      if FileMatchesQuery(Q, D, D.Files[i], Rel, RefDate) then
      begin
        Inc(Result.Count);
        Inc(Result.Size, D.Files[i].Size);
        if n < MaxResults then
        begin
          if n = Length(Result.Refs) then
            SetLength(Result.Refs, Max(64, n * 2));
          Result.Refs[n].Dir := D;
          Result.Refs[n].Idx := i;
          Inc(n);
          HeapUp(n - 1);
        end
        else
        begin
          Result.Truncated := True;
          // lớn hơn file nhỏ nhất đang giữ → thay vào
          if (n > 0) and (D.Files[i].Size > SzOf(Result.Refs[0])) then
          begin
            Result.Refs[0].Dir := D;
            Result.Refs[0].Idx := i;
            HeapDown(0);
          end;
        end;
      end;
    for i := 0 to D.DirCount - 1 do
    begin
      if Rel = '' then
        r := D.Dirs[i].Name
      else
        r := Rel + PathDelim + D.Dirs[i].Name;
      Walk(D.Dirs[i], r);
    end;
  end;

  procedure Sort(L, R: Integer);   // lớn trước
  var
    i, j: Integer;
    p: Int64;
    t: TFileRef;
  begin
    repeat
      i := L;
      j := R;
      p := Result.Refs[(L + R) div 2].Dir.Files[Result.Refs[(L + R) div 2].Idx].Size;
      repeat
        while Result.Refs[i].Dir.Files[Result.Refs[i].Idx].Size > p do Inc(i);
        while Result.Refs[j].Dir.Files[Result.Refs[j].Idx].Size < p do Dec(j);
        if i <= j then
        begin
          t := Result.Refs[i];
          Result.Refs[i] := Result.Refs[j];
          Result.Refs[j] := t;
          Inc(i);
          Dec(j);
        end;
      until i > j;
      if L < j then Sort(L, j);
      L := i;
    until i >= R;
  end;

begin
  Result := Default(TFindResult);
  n := 0;
  if Root = nil then
    Exit;
  Walk(Root, '');
  SetLength(Result.Refs, n);
  if n > 1 then
    Sort(0, n - 1);
end;

procedure WriteFindCsv(Root: TDirNode; const Refs: TFileRefArray; const FileName: string; Sep: Char);
var
  L: TStringList;
  i: Integer;
begin
  L := TStringList.Create;
  try
    L.Add(_('Tên file') + Sep + _('Thư mục') + Sep + _('Dung lượng (byte)') + Sep + _('Dung lượng') + Sep +
      _('Sửa lần cuối') + Sep + _('Thuộc tính'));
    for i := 0 to High(Refs) do
      with Refs[i].Dir.Files[Refs[i].Idx] do
        L.Add(CsvField(Name, Sep) + Sep + CsvField(Refs[i].Dir.FullPath, Sep) + Sep + IntToStr(Size) + Sep +
          CsvField(FmtSize(Size), Sep) + Sep + FmtDate(MTime) + Sep + AttrLetters(Attr));
    L.WriteBOM := True;
    L.TextLineBreakStyle := tlbsCRLF;
    L.SaveToFile(FileName, TEncoding.UTF8);
  finally
    L.Free;
  end;
end;

end.
