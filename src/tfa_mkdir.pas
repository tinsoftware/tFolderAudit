(* tFolderAudit – TaoThuMuc: tạo thư mục hàng loạt theo MẪU CẤU TRÚC (thụt lề = thư mục con), DANH SÁCH (bảng dán từ
  Excel / CSV), BIẾN, VÒNG LẶP, ĐIỀU KIỆN.

  An toàn: chỉ TẠO thư mục mới – không xoá, không đổi tên, không ghi đè, không động tới file, không sửa phân quyền
  (thư mục mới kế thừa quyền của thư mục cha). Luôn lập KẾ HOẠCH (xem trước / chạy thử) trước; nhật ký CSV từng
  thư mục đã tạo; hoàn tác lần tạo gần nhất = xoá các thư mục do lần đó tạo ra và vẫn còn rỗng.

  Cú pháp mẫu (mỗi dòng một thư mục, thụt lề bằng dấu cách / tab = thư mục con):
    {phong}                         – biến lấy từ cột "phong" của danh sách → lặp qua từng dòng
      {yyyy}                        – biến có sẵn: {yyyy} {yy} {mm} {dd} {quy} {ngay}
        {t:00}_{t:thang}  [lặp: t = 1..12]      → 01_Tháng 1 … 12_Tháng 12
      Kho               [nếu: kho = có]          → chỉ tạo khi cột "kho" = "có"
    {stt:000}_{ho_ten}  [sắp: ho_ten]            → đánh số 001_, 002_… theo thứ tự A→Z
    Báo cáo\{yyyy}                               → "\" hoặc "/" trong một dòng = nhiều cấp
  Định dạng biến {tên:kiểu}: 00 / 000 (thêm số 0), hoa, thuong, khongdau, thang (Tháng N), quy (Quý N) – nhiều kiểu
  ngăn cách bằng dấu phẩy. Điều kiện: = != > < >= <= ~ (chứa) ^= (bắt đầu bằng), nối bằng "và" / "hoặc".
  Dòng bắt đầu bằng # là ghi chú. Tên biến không phân biệt hoa thường và dấu: cột "Họ tên" = {ho_ten}. *)
unit tfa_mkdir;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  MK_NEW = 0;      // sẽ tạo
  MK_EXISTS = 1;   // đã có – bỏ qua
  MK_ERROR = 2;    // lỗi – không tạo
  MK_DONE = 3;     // đã tạo (sau khi chạy)
  MK_FAIL = 4;     // tạo không được (sau khi chạy)
  MK_MAX_ITEMS = 20000;

type
  TMkOptions = record
    HasHeader: Boolean;   // dòng đầu danh sách là tên cột
    NoAccent: Boolean;    // bỏ dấu tiếng Việt trong tên thư mục
    Repl: string;         // thay ký tự cấm bằng (mặc định "_")
    Now: TDateTime;       // ngày gốc cho {yyyy} {mm}…
    MaxItems: Integer;
  end;

  TMkItem = record
    Path, Rel, Name: string;
    Level, LineNo, Status: Integer;
    Note: string;
  end;
  TMkItemArray = array of TMkItem;

  TMkPlan = record
    Root: string;
    Items: TMkItemArray;
    Msgs: array of string;      // lỗi / cảnh báo của mẫu & danh sách
    NewCount, ExistCount, ErrCount, DupCount: Integer;
    Columns: string;            // biến từ danh sách: "{phong} {kho}"
    Rows: Integer;
    Truncated: Boolean;
  end;

  TMkProgress = procedure(Done, Total: Integer; const Path: string) of object;

function DefaultMkOptions: TMkOptions;
{ lập kế hoạch: đọc mẫu + danh sách, sinh danh sách thư mục, kiểm tra trên ổ (đã có / lỗi) – KHÔNG ghi gì }
function MkBuildPlan(const Root, Template, Data: string; const Opt: TMkOptions): TMkPlan;
{ tạo các thư mục MK_NEW theo thứ tự (cha trước con); ghi nhật ký; trả về số thư mục đã tạo }
function MkExecute(var Plan: TMkPlan; out LogFile: string; Progress: TMkProgress = nil): Integer;
{ hoàn tác lần tạo gần nhất (chưa hoàn tác): xoá thư mục do lần đó tạo ra nếu vẫn rỗng (con trước cha) }
function MkLastLog(out When: TDateTime; out Created: Integer): string;
function MkUndo(const LogFile: string; out Kept: Integer): Integer;
function MkLogDir: string;

{ mẫu đã lưu: ConfigDir\mkdir\<tên>.txt (mẫu + danh sách + tuỳ chọn) }
function MkTemplateDir: string;
procedure MkListTemplates(L: TStrings);
function MkSaveTemplate(const AName, Template, Data: string; const Opt: TMkOptions): Boolean;
function MkLoadTemplate(const NameOrFile: string; out Template, Data: string; var Opt: TMkOptions): Boolean;
function MkDeleteTemplate(const AName: string): Boolean;
procedure MkEnsureSamples;
function MkReadDataFile(const FileName: string): string;

{ tiện ích chữ tiếng Việt (không phụ thuộc thư viện ngoài – dùng được cả bản dòng lệnh) }
function MkStripAccents(const S: string): string;
function MkUpper(const S: string): string;
function MkLower(const S: string): string;
function MkNormKey(const S: string): string;
function MkSanitize(const S: string; const Opt: TMkOptions; out Note: string): string;
function MkStatusText(St: Integer): string;
function MkSyntaxHelp: string;

implementation

uses
  StrUtils, Math, DateUtils, tfa_profiles, tfa_sys, tfa_i18n
  {$IFDEF WINDOWS}, Windows{$ENDIF};

const
  VN_LO = 'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ'; {noi18n}
  VN_UP = 'ÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴĐ'; {noi18n}
  VN_BASE = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
  LOG_UNDONE = '-da-hoan-tac';

var
  GLo, GUp: UnicodeString;

procedure InitTables;
begin
  if GLo = '' then
  begin
    GLo := UTF8Decode(VN_LO);
    GUp := UTF8Decode(VN_UP);
  end;
end;

function MkStripAccents(const S: string): string;
var
  u, r: UnicodeString;
  i, k: Integer;
  c: WideChar;
begin
  InitTables;
  u := UTF8Decode(S);
  r := '';
  for i := 1 to Length(u) do
  begin
    c := u[i];
    if (Ord(c) >= $300) and (Ord(c) <= $36F) then   // dấu tổ hợp (chữ dựng sẵn kiểu tổ hợp)
      Continue;
    k := Pos(c, GLo);
    if k > 0 then
      c := WideChar(VN_BASE[k])
    else
    begin
      k := Pos(c, GUp);
      if k > 0 then
        c := WideChar(UpCase(VN_BASE[k]));
    end;
    r := r + c;
  end;
  Result := UTF8Encode(r);
end;

function CaseMap(const S: string; Up: Boolean): string;
var
  u: UnicodeString;
  i, k: Integer;
begin
  InitTables;
  u := UTF8Decode(S);
  for i := 1 to Length(u) do
    if Up then
    begin
      k := Pos(u[i], GLo);
      if k > 0 then
        u[i] := GUp[k]
      else if (u[i] >= 'a') and (u[i] <= 'z') then
        u[i] := WideChar(Ord(u[i]) - 32);
    end
    else
    begin
      k := Pos(u[i], GUp);
      if k > 0 then
        u[i] := GLo[k]
      else if (u[i] >= 'A') and (u[i] <= 'Z') then
        u[i] := WideChar(Ord(u[i]) + 32);
    end;
  Result := UTF8Encode(u);
end;

function MkUpper(const S: string): string;
begin
  Result := CaseMap(S, True);
end;

function MkLower(const S: string): string;
begin
  Result := CaseMap(S, False);
end;

{ "Họ tên" → "ho_ten" }
function MkNormKey(const S: string): string;
var
  i: Integer;
  t: string;
begin
  t := LowerCase(MkStripAccents(Trim(S)));
  Result := '';
  for i := 1 to Length(t) do
    if t[i] in ['a'..'z', '0'..'9'] then
      Result := Result + t[i]
    else if (Result <> '') and (Result[Length(Result)] <> '_') then
      Result := Result + '_';
  while (Result <> '') and (Result[Length(Result)] = '_') do
    SetLength(Result, Length(Result) - 1);
end;

{ so sánh không phân biệt hoa thường & dấu }
function Fold(const S: string): string;
begin
  Result := LowerCase(MkStripAccents(Trim(S)));
end;

function DefaultMkOptions: TMkOptions;
begin
  Result.HasHeader := True;
  Result.NoAccent := False;
  Result.Repl := '_';
  Result.Now := SysUtils.Now;
  Result.MaxItems := MK_MAX_ITEMS;
end;

function MkStatusText(St: Integer): string;
begin
  case St of
    MK_NEW: Result := _('Sẽ tạo');
    MK_EXISTS: Result := _('Đã có');
    MK_DONE: Result := _('Đã tạo');
    MK_FAIL: Result := _('Không tạo được');
  else
    Result := _('Lỗi');
  end;
end;

{ ---------- chuẩn hoá tên thư mục (Windows) ---------- }

function MkSanitize(const S: string; const Opt: TMkOptions; out Note: string): string;
const
  RESERVED: array[0..21] of string = ('CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6',
    'COM7', 'COM8', 'COM9', 'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9');
var
  i: Integer;
  t, base: string;
  changed: Boolean;
  u: UnicodeString;
begin
  Note := '';
  t := S;
  if Opt.NoAccent then
    t := MkStripAccents(t);
  changed := False;
  Result := '';
  for i := 1 to Length(t) do
    if (t[i] in ['\', '/', ':', '*', '?', '"', '<', '>', '|']) or (Ord(t[i]) < 32) then
    begin
      Result := Result + Opt.Repl;
      changed := True;
    end
    else
      Result := Result + t[i];
  // gộp khoảng trắng, bỏ khoảng trắng / dấu chấm ở cuối (Windows không cho)
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
  Result := Trim(Result);
  while (Result <> '') and (Result[Length(Result)] in ['.', ' ']) do
  begin
    SetLength(Result, Length(Result) - 1);
    changed := True;
  end;
  if changed then
    Note := _('đã thay ký tự không hợp lệ');
  base := UpperCase(Result);
  if Pos('.', base) > 0 then
    base := Copy(base, 1, Pos('.', base) - 1);
  for i := 0 to High(RESERVED) do
    if base = RESERVED[i] then
    begin
      Result := Result + Opt.Repl;
      Note := _('tên dành riêng của Windows – đã thêm ') + Opt.Repl;
    end;
  u := UTF8Decode(Result);
  if Length(u) > 255 then
  begin
    Result := UTF8Encode(Copy(u, 1, 255));
    Note := _('tên quá 255 ký tự – đã cắt bớt');
  end;
end;

{ ---------- danh sách (bảng) ---------- }

type
  TMkTable = record
    Keys, Heads: array of string;
    Rows: array of array of string;
  end;

function SplitRow(const Line: string; Sep: Char): TStringArray;
var
  i, n: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  n := 0;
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
    else if (Line[i] = '"') and (Trim(cur) = '') then
    begin
      cur := '';
      q := True;
    end
    else if Line[i] = Sep then
    begin
      SetLength(Result, n + 1);
      Result[n] := Trim(cur);
      Inc(n);
      cur := '';
    end
    else
      cur := cur + Line[i];
    Inc(i);
  end;
  SetLength(Result, n + 1);
  Result[n] := Trim(cur);
end;

function ParseTable(const Text: string; HasHeader: Boolean): TMkTable;
var
  L: TStringList;
  i, k, n, first: Integer;
  sep: Char;
  cells: TStringArray;
  s: string;
begin
  Result := Default(TMkTable);
  L := TStringList.Create;
  try
    L.Text := Text;
    for i := L.Count - 1 downto 0 do
      if Trim(L[i]) = '' then
        L.Delete(i);
    if L.Count = 0 then
      Exit;
    s := L[0];
    if Copy(s, 1, 3) = #$EF#$BB#$BF then
    begin
      s := Copy(s, 4, MaxInt);
      L[0] := s;
    end;
    // tab (dán từ Excel) › ; › ,
    if Pos(#9, s) > 0 then
      sep := #9
    else if Pos(';', s) > 0 then
      sep := ';'
    else if Pos(',', s) > 0 then
      sep := ','
    else
      sep := #9;
    cells := SplitRow(s, sep);
    n := Length(cells);
    SetLength(Result.Keys, n);
    SetLength(Result.Heads, n);
    first := 0;
    for k := 0 to n - 1 do
      if HasHeader then
      begin
        Result.Heads[k] := cells[k];
        Result.Keys[k] := MkNormKey(cells[k]);
        if Result.Keys[k] = '' then
          Result.Keys[k] := 'cot' + IntToStr(k + 1);
      end
      else
      begin
        Result.Heads[k] := 'cot' + IntToStr(k + 1);
        Result.Keys[k] := 'cot' + IntToStr(k + 1);
      end;
    if HasHeader then
      first := 1;
    SetLength(Result.Rows, L.Count - first);
    for i := first to L.Count - 1 do
    begin
      cells := SplitRow(L[i], sep);
      SetLength(Result.Rows[i - first], n);
      for k := 0 to n - 1 do
        if k <= High(cells) then
          Result.Rows[i - first][k] := cells[k]
        else
          Result.Rows[i - first][k] := '';
    end;
  finally
    L.Free;
  end;
end;

function TableCol(const T: TMkTable; const Key: string): Integer;
var
  k: Integer;
begin
  for k := 0 to High(T.Keys) do
    if T.Keys[k] = Key then
      Exit(k);
  // {ten} = cột đầu tiên khi danh sách không có cột "ten"
  if (Key = 'ten') and (Length(T.Keys) > 0) then
    Exit(0);
  Result := -1;
end;

{ ---------- mẫu ---------- }

type
  TMkLine = record
    LineNo, Indent, Parent: Integer;
    Segs: array of string;     // tên theo từng cấp ("A\B" = 2 cấp)
    Cond, LoopVar, LoopSpec, SortKey: string;
    SortDesc: Boolean;
    Kids: array of Integer;
  end;

  TMkCtx = record
    Row: Integer;
    Names, Values: array of string;
  end;

  TMkBuilder = class
    Opt: TMkOptions;
    T: TMkTable;
    Lines: array of TMkLine;
    Plan: TMkPlan;
    Index: TStringList;     // đường dẫn đã có trong kế hoạch (không trùng)
    Stop: Boolean;
    procedure Msg(const S: string);
    function Lookup(const Ctx: TMkCtx; const Key: string; out V: string): Boolean;
    function Expand(const Ctx: TMkCtx; const Pat: string; LineNo: Integer; out Err: string): string;
    function EvalCond(const Ctx: TMkCtx; const C: string; LineNo: Integer; out Err: string): Boolean;
    function UsesTable(const Ctx: TMkCtx; const L: TMkLine): Boolean;
    procedure AddItem(const ParentPath, ParentRel: string; ParentLevel: Integer; const Name: string;
      LineNo: Integer; const Note: string; Err: Boolean; out Path, Rel: string);
    procedure Walk(LineIdx: Integer; const Ctx: TMkCtx; const ParentPath, ParentRel: string; ParentLevel: Integer;
      ParentErr: Boolean);
    procedure EmitLine(LineIdx: Integer; const Ctx: TMkCtx; const ParentPath, ParentRel: string; ParentLevel: Integer;
      ParentErr: Boolean);
  end;

function OptKey(const S: string): string;
begin
  Result := MkNormKey(S);
  if (Result = 'neu') or (Result = 'if') or (Result = 'dieu_kien') then
    Result := 'if'
  else if (Result = 'lap') or (Result = 'loop') or (Result = 'for') then
    Result := 'loop'
  else if (Result = 'sap') or (Result = 'sort') or (Result = 'sap_xep') then
    Result := 'sort'
  else
    Result := '';
end;

{ tách [nếu: …] [lặp: …] [sắp: …] ở cuối dòng }
procedure SplitOptions(var S: string; var L: TMkLine; out Err: string);
var
  e, b, c: Integer;
  inner, key, val: string;
begin
  Err := '';
  S := TrimRight(S);
  while (S <> '') and (S[Length(S)] = ']') do
  begin
    e := Length(S);
    b := RPos('[', S);
    if b = 0 then
      Exit;
    inner := Copy(S, b + 1, e - b - 1);
    c := Pos(':', inner);
    if c = 0 then
      Exit;
    key := OptKey(Copy(inner, 1, c - 1));
    if key = '' then
      Exit;   // [..] bình thường trong tên thư mục
    val := Trim(Copy(inner, c + 1, MaxInt));
    if key = 'if' then
    begin
      if L.Cond <> '' then
        L.Cond := '(' + L.Cond + ') và ' + val {noi18n}
      else
        L.Cond := val;
    end
    else if key = 'loop' then
    begin
      c := Pos('=', val);
      if c = 0 then
      begin
        Err := _('[lặp: …] cần dạng "biến = 1..12" hoặc "biến = A|B|C"');
        Exit;
      end;
      L.LoopVar := MkNormKey(Copy(val, 1, c - 1));
      L.LoopSpec := Trim(Copy(val, c + 1, MaxInt));
      if L.LoopVar = '' then
        Err := _('[lặp: …] thiếu tên biến');
    end
    else if key = 'sort' then
    begin
      L.SortDesc := (val <> '') and (val[1] = '-');
      if L.SortDesc then
        val := Copy(val, 2, MaxInt);
      L.SortKey := MkNormKey(val);
    end;
    S := TrimRight(Copy(S, 1, b - 1));
  end;
end;

// "A\{x}/B" → ["A", "{x}", "B"] – dấu \ / trong cặp ngoặc nhọn không tính
function SplitSegs(const S: string): TStringArray;
var
  i, n, depth: Integer;
  cur: string;
begin
  Result := nil;
  n := 0;
  cur := '';
  depth := 0;
  for i := 1 to Length(S) do
  begin
    if S[i] = '{' then
      Inc(depth)
    else if (S[i] = '}') and (depth > 0) then
      Dec(depth);
    if (depth = 0) and (S[i] in ['\', '/']) then
    begin
      if Trim(cur) <> '' then
      begin
        SetLength(Result, n + 1);
        Result[n] := Trim(cur);
        Inc(n);
      end;
      cur := '';
    end
    else
      cur := cur + S[i];
  end;
  if Trim(cur) <> '' then
  begin
    SetLength(Result, n + 1);
    Result[n] := Trim(cur);
  end;
end;

procedure TMkBuilder.Msg(const S: string);
begin
  SetLength(Plan.Msgs, Length(Plan.Msgs) + 1);
  Plan.Msgs[High(Plan.Msgs)] := S;
end;

function TMkBuilder.Lookup(const Ctx: TMkCtx; const Key: string; out V: string): Boolean;
var
  i, c: Integer;
  y, m, d: Word;
begin
  Result := True;
  for i := High(Ctx.Names) downto 0 do
    if Ctx.Names[i] = Key then
    begin
      V := Ctx.Values[i];
      Exit;
    end;
  c := TableCol(T, Key);
  if (c >= 0) and (Ctx.Row >= 0) then
  begin
    V := T.Rows[Ctx.Row][c];
    Exit;
  end;
  DecodeDate(Opt.Now, y, m, d);
  if (Key = 'quarter') or (Key = 'q') then
    Exit(Lookup(Ctx, 'quy', V));
  if Key = 'date' then
    Exit(Lookup(Ctx, 'ngay', V));
  if (Key = 'no') or (Key = 'index') then
    Exit(Lookup(Ctx, 'stt', V));
  if Key = 'yyyy' then V := IntToStr(y)
  else if Key = 'yy' then V := Format('%.2d', [y mod 100])
  else if Key = 'mm' then V := Format('%.2d', [m])
  else if Key = 'dd' then V := Format('%.2d', [d])
  else if Key = 'quy' then V := IntToStr((m - 1) div 3 + 1)
  else if Key = 'ngay' then V := Format('%.4d-%.2d-%.2d', [y, m, d])
  else if Key = 'stt' then V := '1'
  else
    Result := False;
end;

function ApplyFmt(const V, Fmts: string): string;
var
  parts: TStringArray;
  i, n: Integer;
  f: string;
begin
  Result := V;
  parts := Fmts.Split([',']);
  for i := 0 to High(parts) do
  begin
    f := Trim(parts[i]);
    if f = '' then
      Continue;
    if (f = StringOfChar('0', Length(f))) and TryStrToInt(Trim(Result), n) then
      Result := Format('%.*d', [Length(f), n])
    else
      case MkNormKey(f) of
        'hoa', 'upper', 'in_hoa': Result := MkUpper(Result);
        'thuong', 'lower', 'in_thuong': Result := MkLower(Result);
        'khongdau', 'khong_dau', 'ascii': Result := MkStripAccents(Result);
        'thang', 'month': Result := _('Tháng ') + IntToStr(StrToIntDef(Trim(Result), 0));
        'quy', 'quarter': Result := _('Quý ') + IntToStr(StrToIntDef(Trim(Result), 0));
      end;
  end;
end;

function TMkBuilder.Expand(const Ctx: TMkCtx; const Pat: string; LineNo: Integer; out Err: string): string;
var
  i, e: Integer;
  tok, key, fmt, v: string;
begin
  Err := '';
  Result := '';
  i := 1;
  while i <= Length(Pat) do
  begin
    if (Pat[i] = '{') and (i < Length(Pat)) and (Pat[i + 1] = '{') then
    begin
      Result := Result + '{';
      Inc(i, 2);
      Continue;
    end;
    if (Pat[i] = '}') and (i < Length(Pat)) and (Pat[i + 1] = '}') then
    begin
      Result := Result + '}';
      Inc(i, 2);
      Continue;
    end;
    if Pat[i] = '{' then
    begin
      e := PosEx('}', Pat, i + 1);
      if e = 0 then
      begin
        Err := _('thiếu dấu }');
        Result := Result + Copy(Pat, i, MaxInt);
        Exit;
      end;
      tok := Copy(Pat, i + 1, e - i - 1);
      fmt := '';
      if Pos(':', tok) > 0 then
      begin
        fmt := Copy(tok, Pos(':', tok) + 1, MaxInt);
        tok := Copy(tok, 1, Pos(':', tok) - 1);
      end;
      key := MkNormKey(tok);
      if not Lookup(Ctx, key, v) then
      begin
        if (TableCol(T, key) >= 0) then
          Err := Format(_('biến {%s} lấy từ danh sách nhưng chưa ở trong vòng lặp danh sách'), [tok])
        else
          Err := Format(_('không có biến {%s}'), [tok]);
        v := '';
      end;
      Result := Result + ApplyFmt(v, fmt);
      i := e + 1;
      Continue;
    end;
    Result := Result + Pat[i];
    Inc(i);
  end;
end;

function TMkBuilder.UsesTable(const Ctx: TMkCtx; const L: TMkLine): Boolean;
var
  all, key: string;
  i, e, k: Integer;
  bound: Boolean;
begin
  Result := False;
  if (Ctx.Row >= 0) or (Length(T.Keys) = 0) then
    Exit;
  all := L.Cond;
  for i := 0 to High(L.Segs) do
    all := all + ' ' + L.Segs[i];
  // biến trong {…}
  i := Pos('{', all);
  while i > 0 do
  begin
    e := PosEx('}', all, i + 1);
    if e = 0 then
      Break;
    key := Copy(all, i + 1, e - i - 1);
    if Pos(':', key) > 0 then
      key := Copy(key, 1, Pos(':', key) - 1);
    key := MkNormKey(key);
    bound := key = L.LoopVar;
    for k := 0 to High(Ctx.Names) do
      if Ctx.Names[k] = key then
        bound := True;
    if not bound and (TableCol(T, key) >= 0) then
      Exit(True);
    i := PosEx('{', all, e + 1);
  end;
  // tên cột viết trần trong điều kiện ([nếu: kho = có])
  if L.Cond <> '' then
    for k := 0 to High(T.Keys) do
      if Pos('_' + T.Keys[k] + '_', '_' + MkNormKey(L.Cond) + '_') > 0 then
        Exit(True);
end;

function NumOf(const S: string; out D: Double): Boolean;
var
  t: string;
  fs: TFormatSettings;
begin
  t := StringReplace(Trim(S), ',', '.', [rfReplaceAll]);
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  Result := (t <> '') and TryStrToFloat(t, D, fs);
end;

function TMkBuilder.EvalCond(const Ctx: TMkCtx; const C: string; LineNo: Integer; out Err: string): Boolean;
const
  OPS: array[0..9] of string = ('>=', '<=', '!=', '<>', '≠', '^=', '=', '>', '<', '~');
var
  ors, ands: TStringArray;
  i, j, k, p: Integer;
  term, left, right, op, lv, rv, e2: string;
  ok, part: Boolean;
  a, b: Double;

  { tách theo từ nối ("và", "hoặc"…) – theo từng từ cách nhau dấu cách }
  function SplitWord(const S: string; const Words: array of string): TStringArray;
  var
    toks: TStringArray;
    x, w, n: Integer;
    cur: string;
    hit: Boolean;
  begin
    Result := nil;
    n := 0;
    cur := '';
    toks := S.Split([' ', #9]);
    for x := 0 to High(toks) do
    begin
      if toks[x] = '' then
        Continue;
      hit := False;
      for w := 0 to High(Words) do
        if Fold(toks[x]) = Words[w] then
          hit := True;
      if hit then
      begin
        SetLength(Result, n + 1);
        Result[n] := cur;
        Inc(n);
        cur := '';
      end
      else
        cur := cur + IfThen(cur <> '', ' ') + toks[x];
    end;
    SetLength(Result, n + 1);
    Result[n] := cur;
  end;

  // một vế: "chữ" = nguyên văn · {biến} = thay biến · tên cột / biến = giá trị · còn lại = nguyên văn
  function Val(const S: string): string;
  var
    t, er, v: string;
  begin
    t := Trim(S);
    if (Length(t) >= 2) and (t[1] = '"') and (t[Length(t)] = '"') then
      Exit(Copy(t, 2, Length(t) - 2));
    if Pos('{', t) > 0 then
    begin
      Result := Expand(Ctx, t, LineNo, er);
      if er <> '' then
        e2 := er;
      Exit;
    end;
    if (MkNormKey(t) <> '') and Lookup(Ctx, MkNormKey(t), v) then
      Exit(v);
    Result := t;
  end;

begin
  Err := '';
  e2 := '';
  Result := False;
  ors := SplitWord(C, ['hoac', 'or', '||']);
  for i := 0 to High(ors) do
  begin
    ands := SplitWord(ors[i], ['va', 'and', '&&']);
    ok := True;
    for j := 0 to High(ands) do
    begin
      term := Trim(ands[j]);
      while (Length(term) >= 2) and (term[1] = '(') and (term[Length(term)] = ')') do
        term := Trim(Copy(term, 2, Length(term) - 2));
      op := '';
      p := 0;
      for k := 0 to High(OPS) do
      begin
        p := Pos(OPS[k], term);
        if p > 0 then
        begin
          op := OPS[k];
          Break;
        end;
      end;
      if op = '' then
      begin
        // chỉ tên cột: đúng khi không rỗng
        lv := Val(term);
        part := Trim(lv) <> '';
      end
      else
      begin
        left := Copy(term, 1, p - 1);
        right := Copy(term, p + Length(op), MaxInt);
        lv := Val(left);
        rv := Val(right);
        if (op = '>') or (op = '<') or (op = '>=') or (op = '<=') then
        begin
          if NumOf(lv, a) and NumOf(rv, b) then
            k := CompareValue(a, b)
          else
            k := CompareStr(Fold(lv), Fold(rv));
          if op = '>' then part := k > 0
          else if op = '<' then part := k < 0
          else if op = '>=' then part := k >= 0
          else part := k <= 0;
        end
        else if op = '~' then
          part := Pos(Fold(rv), Fold(lv)) > 0
        else if op = '^=' then
          part := Copy(Fold(lv), 1, Length(Fold(rv))) = Fold(rv)
        else
        begin
          if NumOf(lv, a) and NumOf(rv, b) then
            part := SameValue(a, b)
          else
            part := Fold(lv) = Fold(rv);
          if op <> '=' then
            part := not part;
        end;
      end;
      if not part then
        ok := False;
    end;
    if ok then
      Result := True;
  end;
  Err := e2;
end;

procedure TMkBuilder.AddItem(const ParentPath, ParentRel: string; ParentLevel: Integer; const Name: string;
  LineNo: Integer; const Note: string; Err: Boolean; out Path, Rel: string);
var
  k, n: Integer;
  ex, fl: Boolean;
begin
  Path := IncludeTrailingPathDelimiter(ParentPath) + Name;
  Rel := IfThen(ParentRel <> '', ParentRel + PathDelim) + Name;
  if Index.Find(Fold(Rel), k) then
  begin
    if Plan.Items[PtrInt(Index.Objects[k])].LineNo <> LineNo then
      Inc(Plan.DupCount);   // dòng khác của mẫu sinh ra cùng thư mục
    Exit;   // đã có trong kế hoạch (dòng khác sinh ra cùng thư mục) – thư mục con vẫn gắn vào đây
  end;
  n := Length(Plan.Items);
  if n >= Opt.MaxItems then
  begin
    if not Plan.Truncated then
      Msg(Format(_('Quá %d thư mục – dừng lập kế hoạch (kiểm tra lại vòng lặp / danh sách)'), [Opt.MaxItems]));
    Plan.Truncated := True;
    Stop := True;
    Exit;
  end;
  Index.AddObject(Fold(Rel), TObject(PtrInt(n)));
  SetLength(Plan.Items, n + 1);
  Plan.Items[n].Path := Path;
  Plan.Items[n].Rel := Rel;
  Plan.Items[n].Name := Name;
  Plan.Items[n].Level := ParentLevel + 1;
  Plan.Items[n].LineNo := LineNo;
  Plan.Items[n].Note := Note;
  if Err then
    Plan.Items[n].Status := MK_ERROR
  else
  begin
    ex := DirectoryExists(LongPath(Path));
    fl := (not ex) and FileExists(LongPath(Path));
    if ex then
      Plan.Items[n].Status := MK_EXISTS
    else if fl then
    begin
      Plan.Items[n].Status := MK_ERROR;
      Plan.Items[n].Note := _('đã có một FILE trùng tên');
    end
    else
      Plan.Items[n].Status := MK_NEW;
    if Length(UTF8Decode(Path)) > 247 then
      Plan.Items[n].Note := Trim(Plan.Items[n].Note + IfThen(Plan.Items[n].Note <> '', ' · ') +
        Format(_('đường dẫn dài %d ký tự – vẫn tạo được, nhưng một số phần mềm sẽ không mở được'), [Length(UTF8Decode(Path))]));
  end;
end;

procedure TMkBuilder.EmitLine(LineIdx: Integer; const Ctx: TMkCtx; const ParentPath, ParentRel: string;
  ParentLevel: Integer; ParentErr: Boolean);
var
  L: TMkLine;
  s, err, note, nm, pp, pr, p2, r2: string;
  i, k, lv: Integer;
  bad: Boolean;
begin
  L := Lines[LineIdx];
  pp := ParentPath;
  pr := ParentRel;
  lv := ParentLevel;
  bad := ParentErr;
  for i := 0 to High(L.Segs) do
  begin
    s := Expand(Ctx, L.Segs[i], L.LineNo, err);
    note := '';
    if err <> '' then
    begin
      nm := Trim(s);
      if nm = '' then
        nm := L.Segs[i];
      AddItem(pp, pr, lv, nm, L.LineNo, Format(_('dòng %d: %s'), [L.LineNo, err]), True, p2, r2);
      bad := True;
    end
    else
    begin
      nm := MkSanitize(s, Opt, note);
      if nm = '' then
      begin
        AddItem(pp, pr, lv, '(' + _('trống') + ')', L.LineNo, Format(_('dòng %d: tên thư mục rỗng'), [L.LineNo]), True, p2, r2);
        bad := True;
      end
      else
        AddItem(pp, pr, lv, nm, L.LineNo, IfThen(bad, _('thư mục cha lỗi'), note), bad, p2, r2);
    end;
    if Stop then
      Exit;
    pp := p2;
    pr := r2;
    Inc(lv);
  end;
  for k := 0 to High(L.Kids) do
  begin
    Walk(L.Kids[k], Ctx, pp, pr, lv, bad);
    if Stop then
      Exit;
  end;
end;

procedure TMkBuilder.Walk(LineIdx: Integer; const Ctx: TMkCtx; const ParentPath, ParentRel: string;
  ParentLevel: Integer; ParentErr: Boolean);
var
  L: TMkLine;
  c2: TMkCtx;
  vals: TStringArray;
  order: array of Integer;
  i, j, k, a, b, st, n, sc: Integer;
  spec, err: string;
  rowsMode: Boolean;
  da, db: Double;

  procedure SetVar(var Cx: TMkCtx; const K, V: string);
  var
    m: Integer;
  begin
    m := Length(Cx.Names);
    SetLength(Cx.Names, m + 1);
    SetLength(Cx.Values, m + 1);
    Cx.Names[m] := K;
    Cx.Values[m] := V;
  end;

  function Pass(const Cx: TMkCtx): Boolean;
  var
    e: string;
  begin
    if L.Cond = '' then
      Exit(True);
    Result := EvalCond(Cx, L.Cond, L.LineNo, e);
    if e <> '' then
      Msg(Format(_('Dòng %d – điều kiện: %s'), [L.LineNo, e]));
  end;

  function CopyCtx(const Cx: TMkCtx): TMkCtx;
  begin
    Result.Row := Cx.Row;
    Result.Names := Copy(Cx.Names);
    Result.Values := Copy(Cx.Values);
  end;

begin
  L := Lines[LineIdx];
  // 1) dòng có biến của danh sách mà chưa ở trong vòng lặp danh sách → lặp qua từng dòng
  rowsMode := UsesTable(Ctx, L);
  if rowsMode then
  begin
    SetLength(order, Length(T.Rows));
    for i := 0 to High(order) do
      order[i] := i;
    if L.SortKey <> '' then
    begin
      k := TableCol(T, L.SortKey);
      if k < 0 then
        Msg(Format(_('Dòng %d – [sắp]: danh sách không có cột "%s"'), [L.LineNo, L.SortKey]))
      else
        for i := 1 to High(order) do   // sắp xếp chèn (ổn định)
        begin
          a := order[i];
          j := i - 1;
          while j >= 0 do
          begin
            b := order[j];
            if NumOf(T.Rows[a][k], da) and NumOf(T.Rows[b][k], db) then
              n := CompareValue(da, db)
            else
              n := CompareStr(Fold(T.Rows[a][k]), Fold(T.Rows[b][k]));
            if L.SortDesc then
              n := -n;
            if n >= 0 then
              Break;
            order[j + 1] := order[j];
            Dec(j);
          end;
          order[j + 1] := a;
        end;
    end;
    if Length(T.Rows) = 0 then
      Msg(Format(_('Dòng %d dùng biến của danh sách nhưng danh sách trống'), [L.LineNo]));
    sc := 0;
    for i := 0 to High(order) do
    begin
      c2 := CopyCtx(Ctx);
      c2.Row := order[i];
      SetVar(c2, 'stt', IntToStr(sc + 1));
      if L.LoopVar <> '' then
        Walk(LineIdx, c2, ParentPath, ParentRel, ParentLevel, ParentErr)   // dòng có cả [lặp]: lặp trong từng dòng
      else
      begin
        if not Pass(c2) then
          Continue;
        Inc(sc);
        EmitLine(LineIdx, c2, ParentPath, ParentRel, ParentLevel, ParentErr);
      end;
      if Stop then
        Exit;
    end;
    Exit;
  end;
  // 2) vòng lặp [lặp: x = 1..12] / [lặp: x = A|B|C]
  if L.LoopVar <> '' then
  begin
    spec := Expand(Ctx, L.LoopSpec, L.LineNo, err);
    if err <> '' then
    begin
      Msg(Format(_('Dòng %d – [lặp]: %s'), [L.LineNo, err]));
      Exit;
    end;
    vals := nil;
    if (Pos('..', spec) > 0) and (Pos('|', spec) = 0) then
    begin
      st := 1;
      if Pos('/', spec) > 0 then
      begin
        st := StrToIntDef(Trim(Copy(spec, Pos('/', spec) + 1, MaxInt)), 1);
        spec := Copy(spec, 1, Pos('/', spec) - 1);
      end;
      if not TryStrToInt(Trim(Copy(spec, 1, Pos('..', spec) - 1)), a) or
        not TryStrToInt(Trim(Copy(spec, Pos('..', spec) + 2, MaxInt)), b) then
      begin
        Msg(Format(_('Dòng %d – [lặp]: "%s" không phải dãy số (VD 1..12, 2026..2030, 0..100/10)'), [L.LineNo, spec]));
        Exit;
      end;
      st := Max(1, Abs(st));
      if Abs(b - a) div st + 1 > Opt.MaxItems then
      begin
        Msg(Format(_('Dòng %d – [lặp]: dãy quá dài'), [L.LineNo]));
        Exit;
      end;
      n := 0;
      i := a;
      while ((a <= b) and (i <= b)) or ((a > b) and (i >= b)) do
      begin
        SetLength(vals, n + 1);
        vals[n] := IntToStr(i);
        Inc(n);
        if a <= b then Inc(i, st) else Dec(i, st);
      end;
    end
    else
    begin
      vals := spec.Split(['|']);
      for i := 0 to High(vals) do
        vals[i] := Trim(vals[i]);
    end;
    sc := 0;
    for i := 0 to High(vals) do
    begin
      c2 := CopyCtx(Ctx);
      SetVar(c2, L.LoopVar, vals[i]);
      SetVar(c2, 'stt', IntToStr(sc + 1));
      if not Pass(c2) then
        Continue;
      Inc(sc);
      EmitLine(LineIdx, c2, ParentPath, ParentRel, ParentLevel, ParentErr);
      if Stop then
        Exit;
    end;
    Exit;
  end;
  // 3) dòng thường
  if Pass(Ctx) then
    EmitLine(LineIdx, Ctx, ParentPath, ParentRel, ParentLevel, ParentErr);
end;

function MkBuildPlan(const Root, Template, Data: string; const Opt: TMkOptions): TMkPlan;
var
  b: TMkBuilder;
  src: TStringList;
  i, n, ind, k, p: Integer;
  s, raw, err: string;
  stack: array of Integer;
  ctx: TMkCtx;
  tops: array of Integer;
begin
  b := TMkBuilder.Create;
  src := TStringList.Create;
  try
    b.Opt := Opt;
    if b.Opt.Repl = '' then
      b.Opt.Repl := '_';
    if b.Opt.MaxItems <= 0 then
      b.Opt.MaxItems := MK_MAX_ITEMS;
    b.Plan.Root := ExcludeTrailingPathDelimiter(Trim(Root));
    b.T := ParseTable(Data, Opt.HasHeader);
    b.Plan.Rows := Length(b.T.Rows);
    for i := 0 to High(b.T.Keys) do
      b.Plan.Columns := b.Plan.Columns + IfThen(b.Plan.Columns <> '', ' ') + '{' + b.T.Keys[i] + '}';
    b.Index := TStringList.Create;
    b.Index.Sorted := True;
    b.Index.CaseSensitive := True;
    // đọc mẫu: thụt lề → cây
    src.Text := Template;
    stack := nil;
    tops := nil;
    for i := 0 to src.Count - 1 do
    begin
      raw := src[i];
      if Copy(raw, 1, 3) = #$EF#$BB#$BF then
        raw := Copy(raw, 4, MaxInt);
      s := Trim(raw);
      if (s = '') or (s[1] = '#') or (Copy(s, 1, 2) = '//') then
        Continue;
      ind := 0;
      for k := 1 to Length(raw) do
        if raw[k] = ' ' then
          Inc(ind)
        else if raw[k] = #9 then
          Inc(ind, 4)
        else
          Break;
      n := Length(b.Lines);
      SetLength(b.Lines, n + 1);
      b.Lines[n].LineNo := i + 1;
      b.Lines[n].Indent := ind;
      SplitOptions(s, b.Lines[n], err);
      if err <> '' then
        b.Msg(Format(_('Dòng %d: %s'), [i + 1, err]));
      b.Lines[n].Segs := SplitSegs(s);
      if Length(b.Lines[n].Segs) = 0 then
      begin
        b.Msg(Format(_('Dòng %d: không có tên thư mục'), [i + 1]));
        SetLength(b.Lines, n);
        Continue;
      end;
      while (Length(stack) > 0) and (b.Lines[stack[High(stack)]].Indent >= ind) do
        SetLength(stack, Length(stack) - 1);
      if Length(stack) > 0 then
      begin
        p := stack[High(stack)];
        b.Lines[n].Parent := p;
        SetLength(b.Lines[p].Kids, Length(b.Lines[p].Kids) + 1);
        b.Lines[p].Kids[High(b.Lines[p].Kids)] := n;
      end
      else
      begin
        b.Lines[n].Parent := -1;
        SetLength(tops, Length(tops) + 1);
        tops[High(tops)] := n;
      end;
      SetLength(stack, Length(stack) + 1);
      stack[High(stack)] := n;
    end;
    if Length(b.Lines) = 0 then
      b.Msg(_('Mẫu trống – mỗi dòng một thư mục, thụt lề = thư mục con'));
    if b.Plan.Root = '' then
      b.Msg(_('Chưa chọn thư mục gốc'))
    else if not DirectoryExists(LongPath(b.Plan.Root)) then
      b.Msg(_('Thư mục gốc không tồn tại: ') + b.Plan.Root)
    else
    begin
      ctx.Row := -1;
      ctx.Names := nil;
      ctx.Values := nil;
      for i := 0 to High(tops) do
      begin
        b.Walk(tops[i], ctx, b.Plan.Root, '', 0, False);
        if b.Stop then
          Break;
      end;
    end;
    for i := 0 to High(b.Plan.Items) do
      case b.Plan.Items[i].Status of
        MK_NEW: Inc(b.Plan.NewCount);
        MK_EXISTS: Inc(b.Plan.ExistCount);
      else
        Inc(b.Plan.ErrCount);
      end;
    Result := b.Plan;
  finally
    b.Index.Free;
    b.Free;
    src.Free;
  end;
end;

{ ---------- tạo / nhật ký / hoàn tác ---------- }

function MkLogDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'mkdir-log' + PathDelim;
end;

function CsvQ(const S: string): string;
begin
  if (Pos(';', S) > 0) or (Pos('"', S) > 0) then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

function MakeDir(const Path: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := CreateDirectoryW(PWideChar(LongPath(Path)), nil);
  {$ELSE}
  Result := CreateDir(Path);
  {$ENDIF}
end;

function RemoveEmptyDir(const Path: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := RemoveDirectoryW(PWideChar(LongPath(Path)));
  {$ELSE}
  Result := RemoveDir(Path);
  {$ENDIF}
end;

function DirIsEmpty(const Path: string): Boolean;
var
  sr: TUnicodeSearchRec;
begin
  Result := True;
  if FindFirst(LongPath(IncludeTrailingPathDelimiter(Path)) + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name <> '.') and (sr.Name <> '..') then
        Exit(False);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

function MkExecute(var Plan: TMkPlan; out LogFile: string; Progress: TMkProgress): Integer;
var
  i, j, n, total, done: Integer;
  L: TStringList;
  failed: TStringList;
  s, code: string;
  fs: TFileStream;
begin
  Result := 0;
  LogFile := '';
  total := Plan.NewCount;
  done := 0;
  L := TStringList.Create;
  failed := TStringList.Create;
  failed.Sorted := True;
  try
    L.Add('# tFolderAudit – TaoThuMuc;' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ';' + CsvQ(Plan.Root));
    L.Add(_('Mã;Thư mục;Ghi chú'));
    for i := 0 to High(Plan.Items) do
    begin
      if Plan.Items[i].Status <> MK_NEW then
        Continue;
      // thư mục cha tạo không được → con cũng không
      j := failed.Count;
      s := Plan.Items[i].Rel;
      while Pos(PathDelim, s) > 0 do
      begin
        s := Copy(s, 1, RPos(PathDelim, s) - 1);
        if failed.IndexOf(s) >= 0 then
        begin
          j := -1;
          Break;
        end;
      end;
      if j >= 0 then
      begin
        if MakeDir(Plan.Items[i].Path) then
        begin
          Plan.Items[i].Status := MK_DONE;
          Inc(Result);
          code := 'TAO';
        end
        else if DirectoryExists(LongPath(Plan.Items[i].Path)) then
        begin
          Plan.Items[i].Status := MK_EXISTS;   // vừa có người tạo
          code := 'CO_SAN';
        end
        else
        begin
          Plan.Items[i].Status := MK_FAIL;
          Plan.Items[i].Note := SysErrorMessage(GetLastOSError);
          failed.Add(Plan.Items[i].Rel);
          code := 'LOI';
        end;
      end
      else
      begin
        Plan.Items[i].Status := MK_FAIL;
        Plan.Items[i].Note := _('thư mục cha không tạo được');
        failed.Add(Plan.Items[i].Rel);
        code := 'LOI';
      end;
      L.Add(code + ';' + CsvQ(Plan.Items[i].Path) + ';' + CsvQ(Plan.Items[i].Note));
      Inc(done);
      if Assigned(Progress) and ((done mod 20 = 0) or (done = total)) then
        Progress(done, total, Plan.Items[i].Path);
    end;
    if done > 0 then
    begin
      ForceDirectories(MkLogDir);
      LogFile := MkLogDir + FormatDateTime('yyyymmdd_hhnnss', Now) + '_tao-thu-muc.csv';
      // hai lần tạo trong cùng một giây: thêm số – không ghi đè nhật ký hoàn tác của lần trước
      n := 2;
      while FileExists(LogFile) do
      begin
        LogFile := MkLogDir + FormatDateTime('yyyymmdd_hhnnss', Now) + '_tao-thu-muc-' + IntToStr(n) + '.csv';
        Inc(n);
      end;
      fs := TFileStream.Create(LogFile, fmCreate);
      try
        s := #$EF#$BB#$BF + L.Text;
        fs.WriteBuffer(s[1], Length(s));
      finally
        fs.Free;
      end;
    end;
  finally
    L.Free;
    failed.Free;
  end;
end;

function MkLastLog(out When: TDateTime; out Created: Integer): string;
var
  sr: TSearchRec;
  L: TStringList;
  best: string;
  i: Integer;
begin
  Result := '';
  When := 0;
  Created := 0;
  best := '';
  if FindFirst(MkLogDir + '*_tao-thu-muc.csv', faAnyFile, sr) = 0 then
  try
    repeat
      if sr.Name > best then
        best := sr.Name;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  if best = '' then
    Exit;
  Result := MkLogDir + best;
  When := FileDateToDateTime(FileAge(Result));
  L := TStringList.Create;
  try
    L.LoadFromFile(Result);
    for i := 0 to L.Count - 1 do
      if Copy(L[i], 1, 4) = 'TAO;' then
        Inc(Created);
  finally
    L.Free;
  end;
end;

function MkUndo(const LogFile: string; out Kept: Integer): Integer;
var
  L, paths: TStringList;
  i: Integer;
  s, p: string;
begin
  Result := 0;
  Kept := 0;
  L := TStringList.Create;
  paths := TStringList.Create;
  try
    L.LoadFromFile(LogFile);
    for i := 0 to L.Count - 1 do
    begin
      s := L[i];
      if Copy(s, 1, 3) = #$EF#$BB#$BF then
        s := Copy(s, 4, MaxInt);
      if Copy(s, 1, 4) <> 'TAO;' then
        Continue;
      s := Copy(s, 5, MaxInt);
      if (s <> '') and (s[1] = '"') then
      begin
        p := Copy(s, 2, MaxInt);
        p := Copy(p, 1, Pos('";', p + '";') - 1);
        p := StringReplace(p, '""', '"', [rfReplaceAll]);
      end
      else
        p := Copy(s, 1, Pos(';', s + ';') - 1);
      paths.Add(p);
    end;
    // con trước cha: đi ngược thứ tự tạo
    for i := paths.Count - 1 downto 0 do
    begin
      p := paths[i];
      if not DirectoryExists(LongPath(p)) then
        Continue;
      if DirIsEmpty(p) and RemoveEmptyDir(p) then
        Inc(Result)
      else
        Inc(Kept);
    end;
  finally
    L.Free;
    paths.Free;
  end;
  RenameFile(LogFile, ChangeFileExt(LogFile, '') + LOG_UNDONE + '.csv');
end;

{ ---------- mẫu đã lưu ---------- }

function MkTemplateDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'mkdir' + PathDelim;
end;

function TplFile(const AName: string): string;
var
  o: TMkOptions;
  n: string;
begin
  o := DefaultMkOptions;
  Result := MkTemplateDir + MkSanitize(AName, o, n) + '.txt';
end;

procedure MkListTemplates(L: TStrings);
var
  sr: TSearchRec;
  T: TStringList;
begin
  L.Clear;
  T := TStringList.Create;
  try
    T.Sorted := True;
    if FindFirst(MkTemplateDir + '*.txt', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Name <> '') and (sr.Name[1] <> '_') then
          T.Add(ChangeFileExt(sr.Name, ''));
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
    L.Assign(T);
  finally
    T.Free;
  end;
end;

function MkSaveTemplate(const AName, Template, Data: string; const Opt: TMkOptions): Boolean;
var
  L: TStringList;
begin
  Result := False;
  if Trim(AName) = '' then
    Exit;
  ForceDirectories(MkTemplateDir);
  L := TStringList.Create;
  try
    L.Add('# tFolderAudit – ' + _('mẫu TaoThuMuc (tạo thư mục)'));
    L.Add('@dong_dau_la_ten_cot=' + IntToStr(Ord(Opt.HasHeader)));
    L.Add('@bo_dau=' + IntToStr(Ord(Opt.NoAccent)));
    L.Add('@thay_ky_tu=' + Opt.Repl);
    L.Add('@mau');
    L.Add(TrimRight(Template));
    L.Add('@danh_sach');
    L.Add(TrimRight(Data));
    try
      L.SaveToFile(TplFile(AName));
      Result := True;
    except
      Result := False;
    end;
  finally
    L.Free;
  end;
end;

function MkLoadTemplate(const NameOrFile: string; out Template, Data: string; var Opt: TMkOptions): Boolean;
var
  L, tp, dt: TStringList;
  fn, s, k: string;
  i, mode: Integer;
begin
  Template := '';
  Data := '';
  fn := NameOrFile;
  if not FileExists(fn) then
    fn := TplFile(NameOrFile);
  Result := FileExists(fn);
  if not Result then
    Exit;
  L := TStringList.Create;
  tp := TStringList.Create;
  dt := TStringList.Create;
  try
    L.LoadFromFile(fn);
    mode := 0;
    for i := 0 to L.Count - 1 do
    begin
      s := L[i];
      if (i = 0) and (Copy(s, 1, 3) = #$EF#$BB#$BF) then
        s := Copy(s, 4, MaxInt);
      if (Copy(s, 1, 1) = '@') and (mode <> 2) or (Trim(s) = '@danh_sach') then
      begin
        k := LowerCase(Trim(s));
        if k = '@mau' then mode := 1
        else if k = '@danh_sach' then mode := 2
        else if Copy(k, 1, 21) = '@dong_dau_la_ten_cot=' then Opt.HasHeader := Copy(k, 22, 1) = '1'
        else if Copy(k, 1, 8) = '@bo_dau=' then Opt.NoAccent := Copy(k, 9, 1) = '1'
        else if Copy(k, 1, 12) = '@thay_ky_tu=' then Opt.Repl := Copy(Trim(s), 13, 3);
        Continue;
      end;
      if (mode = 0) and (Copy(Trim(s), 1, 1) = '#') then
        Continue;
      if mode = 2 then
        dt.Add(s)
      else
        tp.Add(s);   // tệp chỉ có mẫu (không có @mau) vẫn đọc được
    end;
    Template := TrimRight(tp.Text);
    Data := TrimRight(dt.Text);
    if Opt.Repl = '' then
      Opt.Repl := '_';
  finally
    L.Free;
    tp.Free;
    dt.Free;
  end;
end;

function MkDeleteTemplate(const AName: string): Boolean;
begin
  Result := SysUtils.DeleteFile(TplFile(AName));
end;

function MkReadDataFile(const FileName: string): string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.LoadFromFile(FileName);
    Result := L.Text;
    if Copy(Result, 1, 3) = #$EF#$BB#$BF then
      Result := Copy(Result, 4, MaxInt);
  finally
    L.Free;
  end;
end;

procedure MkEnsureSamples;
var
  o: TMkOptions;
begin
  if DirectoryExists(MkTemplateDir) then
    Exit;   // chỉ tạo mẫu ví dụ lần đầu (người dùng xoá thì thôi)
  o := DefaultMkOptions;
  MkSaveTemplate(_('Năm mới theo phòng ban'),
    _('# Mỗi phòng ban: thư mục năm hiện tại, 12 tháng, thư mục Chung; phòng có kho thì thêm thư mục Kho') + LineEnding +
    '{ten}' + LineEnding +
    '  {yyyy}' + LineEnding +
    _('    {t:00}_{t:thang}   [lặp: t = 1..12]') + LineEnding +
    '    ' + _('Chung') + LineEnding +
    '  ' + _('Kho') + _('   [nếu: kho = có]'),
    _('Tên;Kho') + LineEnding + _('Kế toán;có') + LineEnding + _('Nhân sự;') + LineEnding + _('Kinh doanh;có') +
    LineEnding + _('Kỹ thuật;'), o);
  MkSaveTemplate(_('Hồ sơ nhân sự'),
    _('# Đánh số 001_, 002_… theo họ tên A→Z, mỗi người 3 thư mục con') + LineEnding +
    _('Hồ sơ nhân sự') + LineEnding +
    _('  {stt:000}_{ho_ten}   [sắp: ho_ten]') + LineEnding +
    '    ' + _('Hợp đồng') + LineEnding + '    ' + _('Bảo hiểm') + LineEnding + '    ' + _('Đánh giá'),
    _('Họ tên;Phòng ban') + LineEnding + _('Trần Thị Bình;Kế toán') + LineEnding + _('Nguyễn Văn An;Kinh doanh') +
    LineEnding + _('Lê Minh Châu;Nhân sự'), o);
  MkSaveTemplate(_('Dự án'),
    _('# Mã_Tên dự án; dự án xây dựng thêm thư mục Bản vẽ; báo cáo theo năm') + LineEnding +
    _('{ma}_{ten}') + LineEnding +
    '  ' + _('Hồ sơ pháp lý') + LineEnding +
    '  ' + _('Bản vẽ') + _('   [nếu: loai = ') + _('Xây dựng') + ']' + LineEnding +
    '  ' + _('Báo cáo') + '\{yyyy}',
    _('Mã;Tên;Loại') + LineEnding + _('DA001;Nhà xưởng B;Xây dựng') + LineEnding + _('DA002;Phần mềm kho;Phần mềm'), o);
end;

function MkSyntaxHelp: string;
begin
  Result :=
    _('MẪU CẤU TRÚC – mỗi dòng một thư mục, thụt lề (dấu cách / tab) = thư mục con:') + LineEnding +
    '  {phong}' + LineEnding + '    {yyyy}' + LineEnding + _('      {t:00}_{t:thang}   [lặp: t = 1..12]') + LineEnding +
    '    ' + _('Kho') + _('   [nếu: kho = có]') + LineEnding + LineEnding +
    _('BIẾN {…}') + LineEnding +
    _('  • Cột của danh sách: cột "Họ tên" → {ho_ten} (không phân biệt hoa thường, dấu); {ten} = cột đầu tiên.') + LineEnding +
    _('    Dòng có biến của danh sách sẽ lặp qua từng dòng của danh sách; thư mục con dùng lại dòng đó.') + LineEnding +
    _('  • Có sẵn: {yyyy} năm · {yy} · {mm} tháng · {dd} ngày · {quy} quý · {ngay} 2026-12-04 · {stt} số thứ tự') + LineEnding +
    _('  • Định dạng {tên:kiểu}: 00 / 000 thêm số 0 · hoa · thuong · khongdau · thang (Tháng 5) · quy (Quý 2) – nhiều kiểu cách nhau dấu phẩy') + LineEnding + LineEnding +
    _('TUỲ CHỌN CUỐI DÒNG') + LineEnding +
    _('  [lặp: t = 1..12]   dãy số (bước: 0..100/10) · [lặp: x = Hợp đồng|Bảo hiểm] danh sách giá trị') + LineEnding +
    _('  [nếu: kho = có]    điều kiện: = != > < >= <= ~ (chứa) ^= (bắt đầu bằng); nối bằng "và" / "hoặc"') + LineEnding +
    _('                     VD [nếu: so_nv >= 10 và loai != Kho] · [nếu: t >= {mm}] (chỉ từ tháng hiện tại)') + LineEnding +
    _('  [sắp: ho_ten]      thứ tự A→Z theo cột (-ho_ten = Z→A); {stt} đánh số theo thứ tự này') + LineEnding + LineEnding +
    _('KHÁC') + LineEnding +
    _('  • "Báo cáo\{yyyy}" – dấu \ hoặc / trong một dòng = nhiều cấp.  • Dòng bắt đầu bằng # là ghi chú.') + LineEnding +
    _('  • Ký tự Windows không cho (\ / : * ? " < > |) được thay; tên dành riêng (CON, NUL…) được thêm ký tự thay.') + LineEnding +
    _('  • Chỉ TẠO thư mục mới: không xoá, không đổi tên, không động tới file, không sửa phân quyền (kế thừa từ thư mục cha).');
end;

end.
