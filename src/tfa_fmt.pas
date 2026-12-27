{ tFolderAudit – định dạng số, dung lượng, ngày giờ theo ngôn ngữ giao diện:
  tiếng Việt 1.234,56 GB · 03/12/2026 10:04 – tiếng Anh / khác 1,234.56 GB · 2026-12-03 10:04 (ISO 8601). }
unit tfa_fmt;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, IniFiles;

var
  VNFmt, ENFmt: TFormatSettings;

{ định dạng số theo ngôn ngữ đang dùng }
function NumFmt: TFormatSettings;

function FmtSize(Bytes: Int64): string;
{ dung lượng hiển thị trong app: theo tuỳ chọn Hiển thị › Đơn vị (UiSizeUnit 0 tự động · 1 KB · 2 MB · 3 GB · 4 TB)
  và số lẻ (UiSizeDec −1 tự động · 0..3). Báo cáo vẫn dùng FmtSize. }
function FmtSizeUi(Bytes: Int64): string;
{ thay đổi dung lượng có dấu: +1,2 GB / −300 MB / 0 B }
function FmtSizeDelta(D: Int64): string;

var
  UiSizeUnit: Integer = 0;
  UiSizeDec: Integer = -1;
function FmtInt(N: Int64): string;
function FmtPct(P: Double; Decimals: Integer = 1): string;
function FmtDate(D: TDateTime): string;
function FmtDateOnly(D: TDateTime): string;
function FmtDuration(Ms: Int64): string;
function HtmlEsc(const S: string): string;
function CsvField(const S: string; Sep: Char): string;
{ như CsvField nhưng KHÔNG thêm ' chống công thức – cho dữ liệu máy đọc lại (đường dẫn trong danh mục SHA-256…) }
function CsvFieldRaw(const S: string; Sep: Char): string;
{ chống chèn công thức (CSV injection): ô bắt đầu bằng = + - @ TAB CR mà không phải số thường → thêm ' ở đầu }
function CsvNoFormula(const S: string): string;
{ ngược lại CsvNoFormula – dùng khi đọc lại CSV do app ghi (VD đường dẫn trong danh mục SHA-256) }
function CsvUnFormula(const S: string): string;
function SafeFileName(const S: string): string;
{ bỏ dấu \ / cuối nhưng GIỮ gốc ổ "E:\" ("E:" là thư mục hiện hành của ổ E) và "/" }
function NormDir(const P: string): string;
{ ghi tệp cấu hình an toàn: ghi ra <tệp>.tmp rồi đổi tên thay tệp cũ – mất điện / ổ đầy giữa chừng không làm mất cấu hình cũ.
  Không thay được (VD tệp đang bị khoá) thì ghi thẳng như UpdateFile. }
procedure IniSaveAtomic(Ini: TMemIniFile);
{ đổi tên Src → Dst, thay Dst nếu đã có (Windows: MoveFileEx REPLACE_EXISTING; Unix: rename vốn thay nguyên tử) }
function ReplaceFile(const Src, Dst: string): Boolean;

implementation


uses
  StrUtils, tfa_i18n;

{$IFDEF WINDOWS}
// khai báo riêng (không dùng unit Windows – tránh che tên hàm SysUtils trong unit này)
function XMoveFileExW(lpExistingFileName, lpNewFileName: PWideChar; dwFlags: LongWord): LongBool; stdcall;
  external 'kernel32' name 'MoveFileExW';
{$ENDIF}

function ReplaceFile(const Src, Dst: string): Boolean;
const
  MOVEFILE_REPLACE_EXISTING = 1;
  MOVEFILE_WRITE_THROUGH = 8;
begin
  {$IFDEF WINDOWS}
  Result := XMoveFileExW(PWideChar(UnicodeString(Src)), PWideChar(UnicodeString(Dst)),
    MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH);
  {$ELSE}
  Result := SysUtils.RenameFile(Src, Dst);
  {$ENDIF}
end;

procedure IniSaveAtomic(Ini: TMemIniFile);
var
  fn, tmp: string;
begin
  fn := Ini.FileName;
  if fn = '' then
  begin
    Ini.UpdateFile;
    Exit;
  end;
  tmp := fn + '.' + IntToStr(GetProcessID) + '.tmp';   // mỗi tiến trình một tệp tạm (lịch chạy song song với giao diện)
  Ini.Rename(tmp, False);
  try
    Ini.UpdateFile;
  finally
    Ini.Rename(fn, False);
  end;
  if not ReplaceFile(tmp, fn) then
  begin
    SysUtils.DeleteFile(tmp);
    Ini.UpdateFile;
  end;
end;

function NumFmt: TFormatSettings;
begin
  if IsVi then
    Result := VNFmt
  else
    Result := ENFmt;
end;

function FmtSize(Bytes: Int64): string;
const
  Units: array[0..5] of string = ('B', 'KB', 'MB', 'GB', 'TB', 'PB');
var
  v: Double;
  i: Integer;
begin
  if Bytes < 1024 then
    Exit(IntToStr(Bytes) + ' B');
  v := Bytes;
  i := 0;
  while (v >= 1024) and (i < High(Units)) do
  begin
    v := v / 1024;
    Inc(i);
  end;
  if v >= 100 then
    Result := FormatFloat('#,##0.0', v, NumFmt)
  else
    Result := FormatFloat('#,##0.00', v, NumFmt);
  Result := Result + ' ' + Units[i];
end;

function FmtSizeUi(Bytes: Int64): string;
const
  Units: array[0..5] of string = ('B', 'KB', 'MB', 'GB', 'TB', 'PB');
var
  v: Double;
  i, dec: Integer;
begin
  if (UiSizeUnit <= 0) and (UiSizeDec < 0) then
    Exit(FmtSize(Bytes));
  v := Bytes;
  i := 0;
  if UiSizeUnit > 0 then
    while i < UiSizeUnit do
    begin
      v := v / 1024;
      Inc(i);
    end
  else
    while (v >= 1024) and (i < High(Units)) do
    begin
      v := v / 1024;
      Inc(i);
    end;
  dec := UiSizeDec;
  if dec < 0 then
    if i = 0 then
      dec := 0
    else if v >= 100 then
      dec := 1
    else
      dec := 2;
  if dec = 0 then
    Result := FormatFloat('#,##0', v, NumFmt)
  else
    Result := FormatFloat('#,##0.' + StringOfChar('0', dec), v, NumFmt);
  Result := Result + ' ' + Units[i];
end;

function FmtSizeDelta(D: Int64): string;
begin
  if D > 0 then
    Result := '+' + FmtSize(D)
  else if D < 0 then
    Result := '−' + FmtSize(-D)
  else
    Result := '0 B';
end;

function FmtInt(N: Int64): string;
begin
  Result := FormatFloat('#,##0', N, NumFmt);
end;

function FmtPct(P: Double; Decimals: Integer): string;
begin
  if Decimals <= 0 then
    Result := FormatFloat('0', P, NumFmt)
  else
    Result := FormatFloat('0.' + StringOfChar('0', Decimals), P, NumFmt);
  Result := Result + '%';
end;

function FmtDate(D: TDateTime): string;
begin
  if (D <= 1) or (D > 2958465) then
    Exit('');
  Result := FormatDateTime(IfThen(IsVi, 'dd/mm/yyyy hh:nn', 'yyyy-mm-dd hh:nn'), D, NumFmt);
end;

function FmtDateOnly(D: TDateTime): string;
begin
  if (D <= 1) or (D > 2958465) then
    Exit('');
  Result := FormatDateTime(IfThen(IsVi, 'dd/mm/yyyy', 'yyyy-mm-dd'), D, NumFmt);
end;

function FmtDuration(Ms: Int64): string;
var
  s: Int64;
begin
  if Ms < 60000 then
    Exit(FormatFloat('0.0', Ms / 1000, NumFmt) + _(' giây'));
  s := Ms div 1000;
  if s < 3600 then
    Result := Format(_('%d phút %d giây'), [s div 60, s mod 60])
  else
    Result := Format(_('%d giờ %d phút'), [s div 3600, (s mod 3600) div 60]);
end;

function HtmlEsc(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    case S[i] of
      '&': Result := Result + '&amp;';
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '"': Result := Result + '&quot;';
      '''': Result := Result + '&#39;';
    else
      Result := Result + S[i];
    end;
end;

function CsvNoFormula(const S: string): string;
var
  i: Integer;
  num: Boolean;
begin
  Result := S;
  if S = '' then
    Exit;
  // đã bắt đầu bằng ' + ký tự công thức → thêm ' nữa để đọc lại (CsvUnFormula) không mất chữ
  if (S[1] = '''') and (Length(S) > 1) and (S[2] in ['=', '+', '-', '@', #9, #13, '''']) then
    Exit('''' + S);
  if not (S[1] in ['=', '+', '-', '@', #9, #13]) then
    Exit;
  // số âm / có dấu (VD -5, -1.234,5, +3%) giữ nguyên
  num := (S[1] in ['+', '-']) and (Length(S) > 1) and (S[2] in ['0'..'9', '.', ',']);
  if num then
    for i := 2 to Length(S) do
      if not (S[i] in ['0'..'9', '.', ',', '%']) then
      begin
        num := False;
        Break;
      end;
  if not num then
    Result := '''' + S;
end;

function CsvUnFormula(const S: string): string;
begin
  if (Length(S) > 1) and (S[1] = '''') and (S[2] in ['=', '+', '-', '@', #9, #13, '''']) then
    Result := Copy(S, 2, MaxInt)
  else
    Result := S;
end;

function CsvField(const S: string; Sep: Char): string;
var
  v: string;
begin
  v := CsvNoFormula(S);
  if (Pos(Sep, v) > 0) or (Pos('"', v) > 0) or (Pos(#10, v) > 0) or (Pos(#13, v) > 0) then
    Result := '"' + StringReplace(v, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := v;
end;

function CsvFieldRaw(const S: string; Sep: Char): string;
begin
  if (Pos(Sep, S) > 0) or (Pos('"', S) > 0) or (Pos(#10, S) > 0) or (Pos(#13, S) > 0) then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

function NormDir(const P: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(Trim(P));
  if (Length(Result) = 2) and (Result[2] = ':') then
    Result := Result + PathDelim
  else if (Result = '') and (Trim(P) <> '') then
    Result := PathDelim;
end;

function SafeFileName(const S: string): string;
var
  i: Integer;
begin
  Result := S;
  for i := 1 to Length(Result) do
    if Result[i] in ['\', '/', ':', '*', '?', '"', '<', '>', '|'] then
      Result[i] := '_';
  Result := Trim(Result);
  if Result = '' then
    Result := IfThen(IsVi, 'baocao', 'report');
end;

initialization
  VNFmt := DefaultFormatSettings;
  VNFmt.DecimalSeparator := ',';
  VNFmt.ThousandSeparator := '.';
  VNFmt.DateSeparator := '/';
  VNFmt.TimeSeparator := ':';
  ENFmt := DefaultFormatSettings;
  ENFmt.DecimalSeparator := '.';
  ENFmt.ThousandSeparator := ',';
  ENFmt.DateSeparator := '-';
  ENFmt.TimeSeparator := ':';
end.
