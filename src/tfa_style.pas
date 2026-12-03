{ tFolderAudit – trình bày báo cáo theo từng hồ sơ: phông chữ, cỡ chữ, khổ giấy, lề, giãn dòng, màu chủ đạo,
  kẻ sọc bảng, số trang. Dùng chung cho PDF, HTML và khung xem trước (không phụ thuộc LCL). }
unit tfa_style;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, IniFiles;

type
  TReportStyle = record
    FontHead, FontBody: string;      // '' = mặc định (Chakra Petch / Exo 2)
    BodyPt, HeadPt, TablePt: Double; // cỡ chữ (pt) nội dung / tiêu đề mục / bảng
    Paper: Integer;                  // 0 A4 · 1 A3 · 2 A5 · 3 Letter
    MarginT, MarginB, MarginL, MarginR: Integer; // lề (mm)
    LineSpacing: Integer;            // giãn dòng (%)
    Primary: string;                 // màu chủ đạo #RRGGBB
    Zebra: Boolean;                  // bảng kẻ sọc
    PageNum: Boolean;                // số trang "Trang x/y" (PDF)
  end;

  TStyleFont = record
    Family: string;    // tên phông (CSS / màn hình)
    Regular, Bold, SemiBold: string;   // file .ttf trên Windows (thư mục Fonts)
    LinuxRegular, LinuxBold: string;   // phông tương đương trên Linux (nếu có)
    Serif: Boolean;
    Bundled: Boolean;  // đi kèm tFolderAudit (nhúng trong exe)
  end;

const
  STYLE_FONTS: array[0..8] of TStyleFont = (
    (Family: 'Exo 2'; Regular: 'Exo2-Regular.ttf'; Bold: 'Exo2-Bold.ttf'; SemiBold: 'Exo2-Bold.ttf';
     LinuxRegular: ''; LinuxBold: ''; Serif: False; Bundled: True),
    (Family: 'Chakra Petch'; Regular: 'ChakraPetch-SemiBold.ttf'; Bold: 'ChakraPetch-Bold.ttf'; SemiBold: 'ChakraPetch-SemiBold.ttf';
     LinuxRegular: ''; LinuxBold: ''; Serif: False; Bundled: True),
    (Family: 'Arial'; Regular: 'arial.ttf'; Bold: 'arialbd.ttf'; SemiBold: 'arialbd.ttf';
     LinuxRegular: 'LiberationSans-Regular.ttf'; LinuxBold: 'LiberationSans-Bold.ttf'; Serif: False; Bundled: False),
    (Family: 'Calibri'; Regular: 'calibri.ttf'; Bold: 'calibrib.ttf'; SemiBold: 'calibrib.ttf';
     LinuxRegular: 'Carlito-Regular.ttf'; LinuxBold: 'Carlito-Bold.ttf'; Serif: False; Bundled: False),
    (Family: 'Segoe UI'; Regular: 'segoeui.ttf'; Bold: 'segoeuib.ttf'; SemiBold: 'seguisb.ttf';
     LinuxRegular: ''; LinuxBold: ''; Serif: False; Bundled: False),
    (Family: 'Tahoma'; Regular: 'tahoma.ttf'; Bold: 'tahomabd.ttf'; SemiBold: 'tahomabd.ttf';
     LinuxRegular: ''; LinuxBold: ''; Serif: False; Bundled: False),
    (Family: 'Verdana'; Regular: 'verdana.ttf'; Bold: 'verdanab.ttf'; SemiBold: 'verdanab.ttf';
     LinuxRegular: ''; LinuxBold: ''; Serif: False; Bundled: False),
    (Family: 'Times New Roman'; Regular: 'times.ttf'; Bold: 'timesbd.ttf'; SemiBold: 'timesbd.ttf';
     LinuxRegular: 'LiberationSerif-Regular.ttf'; LinuxBold: 'LiberationSerif-Bold.ttf'; Serif: True; Bundled: False),
    (Family: 'Cambria'; Regular: 'cambria.ttf'; Bold: 'cambriab.ttf'; SemiBold: 'cambriab.ttf';
     LinuxRegular: 'Caladea-Regular.ttf'; LinuxBold: 'Caladea-Bold.ttf'; Serif: True; Bundled: False));

  PAPER_NAMES: array[0..3] of string = ('A4', 'A3', 'A5', 'Letter');
  DEF_BODY_PT = 9.5;
  DEF_HEAD_PT = 12;
  DEF_TABLE_PT = 8.5;
  DEF_PRIMARY = '#2563EB';

function DefaultReportStyle: TReportStyle;
procedure StyleLoad(Ini: TCustomIniFile; const Sec: string; var St: TReportStyle);
procedure StyleSave(Ini: TCustomIniFile; const Sec: string; const St: TReportStyle);
{ chỉ số trong STYLE_FONTS (-1 = không có / mặc định) }
function StyleFontIndex(const Family: string): Integer;
{ đường dẫn file .ttf của phông hệ thống ('' nếu không có trên máy – dùng phông mặc định) }
function SystemFontFile(const FileName: string): string;
{ file phông cho PDF: Bold / SemiBold; '' = không tìm thấy (phông đi kèm: trả tên file, nơi gọi tự lấy từ tài nguyên) }
function StyleFontFile(const Family: string; Bold, SemiBold: Boolean; out Bundled: Boolean): string;
{ khổ giấy (mm, đã xoay theo hướng) }
procedure PaperSizeMm(Paper: Integer; Landscape: Boolean; out W, H: Double);
function PaperName(Paper: Integer): string;
{ #RRGGBB → $RRGGBB (dạng màu của PDF) }
function HexToRgb(const S: string; Def: LongWord): LongWord;
{ chuỗi CSS font-family }
function CssFontStack(const Family: string; Head: Boolean): string;
{ CSS ghi đè theo kiểu trình bày (đặt sau CSS gốc của báo cáo); Landscape = khổ ngang khi in }
function StyleCss(const St: TReportStyle; Landscape: Boolean): string;
{ phông mặc định (Google Fonts) còn được dùng không – để quyết định có tải phông từ mạng }
function StyleUsesBundled(const St: TReportStyle): Boolean;
{ mô tả ngắn: "Exo 2 9,5 pt · A4 dọc · lề 14 mm" }
function StyleSummary(const St: TReportStyle; Landscape: Boolean): string;

implementation

uses
  Math, StrUtils, tfa_i18n;

function DefaultReportStyle: TReportStyle;
begin
  Result := Default(TReportStyle);
  Result.BodyPt := DEF_BODY_PT;
  Result.HeadPt := DEF_HEAD_PT;
  Result.TablePt := DEF_TABLE_PT;
  Result.Paper := 0;
  Result.MarginT := 14;
  Result.MarginB := 16;
  Result.MarginL := 14;
  Result.MarginR := 14;
  Result.LineSpacing := 100;
  Result.Primary := DEF_PRIMARY;
  Result.Zebra := True;
  Result.PageNum := True;
end;

function ReadPt(Ini: TCustomIniFile; const Sec, Key: string; Def: Double): Double;
begin
  // lưu theo phần mười pt (số nguyên) – không phụ thuộc dấu thập phân của máy
  Result := EnsureRange(Ini.ReadInteger(Sec, Key, Round(Def * 10)), 50, 300) / 10;
end;

procedure StyleLoad(Ini: TCustomIniFile; const Sec: string; var St: TReportStyle);
begin
  St.FontHead := Ini.ReadString(Sec, 'FontHead', St.FontHead);
  St.FontBody := Ini.ReadString(Sec, 'FontBody', St.FontBody);
  St.BodyPt := ReadPt(Ini, Sec, 'BodyPt10', St.BodyPt);
  St.HeadPt := ReadPt(Ini, Sec, 'HeadPt10', St.HeadPt);
  St.TablePt := ReadPt(Ini, Sec, 'TablePt10', St.TablePt);
  St.Paper := EnsureRange(Ini.ReadInteger(Sec, 'Paper', St.Paper), 0, High(PAPER_NAMES));
  St.MarginT := EnsureRange(Ini.ReadInteger(Sec, 'MarginT', St.MarginT), 3, 60);
  St.MarginB := EnsureRange(Ini.ReadInteger(Sec, 'MarginB', St.MarginB), 3, 60);
  St.MarginL := EnsureRange(Ini.ReadInteger(Sec, 'MarginL', St.MarginL), 3, 60);
  St.MarginR := EnsureRange(Ini.ReadInteger(Sec, 'MarginR', St.MarginR), 3, 60);
  St.LineSpacing := EnsureRange(Ini.ReadInteger(Sec, 'LineSpacing', St.LineSpacing), 80, 200);
  St.Primary := Ini.ReadString(Sec, 'Primary', St.Primary);
  St.Zebra := Ini.ReadBool(Sec, 'Zebra', St.Zebra);
  St.PageNum := Ini.ReadBool(Sec, 'PageNum', St.PageNum);
end;

procedure StyleSave(Ini: TCustomIniFile; const Sec: string; const St: TReportStyle);
begin
  Ini.WriteString(Sec, 'FontHead', St.FontHead);
  Ini.WriteString(Sec, 'FontBody', St.FontBody);
  Ini.WriteInteger(Sec, 'BodyPt10', Round(St.BodyPt * 10));
  Ini.WriteInteger(Sec, 'HeadPt10', Round(St.HeadPt * 10));
  Ini.WriteInteger(Sec, 'TablePt10', Round(St.TablePt * 10));
  Ini.WriteInteger(Sec, 'Paper', St.Paper);
  Ini.WriteInteger(Sec, 'MarginT', St.MarginT);
  Ini.WriteInteger(Sec, 'MarginB', St.MarginB);
  Ini.WriteInteger(Sec, 'MarginL', St.MarginL);
  Ini.WriteInteger(Sec, 'MarginR', St.MarginR);
  Ini.WriteInteger(Sec, 'LineSpacing', St.LineSpacing);
  Ini.WriteString(Sec, 'Primary', St.Primary);
  Ini.WriteBool(Sec, 'Zebra', St.Zebra);
  Ini.WriteBool(Sec, 'PageNum', St.PageNum);
end;

function StyleFontIndex(const Family: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(STYLE_FONTS) do
    if SameText(STYLE_FONTS[i].Family, Family) then
      Exit(i);
  Result := -1;
end;

function FindIn(const Dir, FileName: string; Depth: Integer): string;
var
  sr: TSearchRec;
begin
  Result := '';
  if (Dir = '') or not DirectoryExists(Dir) then
    Exit;
  if FileExists(IncludeTrailingPathDelimiter(Dir) + FileName) then
    Exit(IncludeTrailingPathDelimiter(Dir) + FileName);
  if Depth <= 0 then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faDirectory, sr) = 0 then
  try
    repeat
      if ((sr.Attr and faDirectory) <> 0) and (sr.Name <> '.') and (sr.Name <> '..') then
      begin
        Result := FindIn(IncludeTrailingPathDelimiter(Dir) + sr.Name, FileName, Depth - 1);
        if Result <> '' then
          Exit;
      end;
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

function SystemFontFile(const FileName: string): string;
begin
  Result := '';
  if FileName = '' then
    Exit;
  {$IFDEF WINDOWS}
  Result := FindIn(IncludeTrailingPathDelimiter(GetEnvironmentVariable('WINDIR')) + 'Fonts', FileName, 0);
  if Result = '' then   // phông cài cho riêng người dùng
    Result := FindIn(IncludeTrailingPathDelimiter(GetEnvironmentVariable('LOCALAPPDATA')) + 'Microsoft\Windows\Fonts', FileName, 0);
  {$ELSE}
  Result := FindIn('/usr/share/fonts', FileName, 3);
  if Result = '' then
    Result := FindIn(IncludeTrailingPathDelimiter(GetUserDir) + '.local/share/fonts', FileName, 2);
  {$ENDIF}
end;

function StyleFontFile(const Family: string; Bold, SemiBold: Boolean; out Bundled: Boolean): string;
var
  i: Integer;
  f: TStyleFont;
  nm: string;
begin
  Result := '';
  Bundled := False;
  i := StyleFontIndex(Family);
  if i < 0 then
    Exit;
  f := STYLE_FONTS[i];
  if SemiBold then
    nm := f.SemiBold
  else if Bold then
    nm := f.Bold
  else
    nm := f.Regular;
  if f.Bundled then
  begin
    Bundled := True;
    Exit(nm);
  end;
  Result := SystemFontFile(nm);
  if (Result = '') and SemiBold then
    Result := SystemFontFile(f.Bold);
  {$IFNDEF WINDOWS}
  if Result = '' then
    Result := SystemFontFile(IfThen(Bold or SemiBold, f.LinuxBold, f.LinuxRegular));
  {$ENDIF}
end;

procedure PaperSizeMm(Paper: Integer; Landscape: Boolean; out W, H: Double);
var
  t: Double;
begin
  case Paper of
    1: begin W := 297; H := 420; end;
    2: begin W := 148; H := 210; end;
    3: begin W := 215.9; H := 279.4; end;
  else
    W := 210;
    H := 297;
  end;
  if Landscape then
  begin
    t := W;
    W := H;
    H := t;
  end;
end;

function PaperName(Paper: Integer): string;
begin
  if (Paper >= 0) and (Paper <= High(PAPER_NAMES)) then
    Result := PAPER_NAMES[Paper]
  else
    Result := PAPER_NAMES[0];
end;

function HexToRgb(const S: string; Def: LongWord): LongWord;
var
  t: string;
  v: LongInt;
begin
  t := Trim(S);
  if (t <> '') and (t[1] = '#') then
    Delete(t, 1, 1);
  if (Length(t) = 6) and TryStrToInt('$' + t, v) then
    Result := LongWord(v)
  else
    Result := Def;
end;

function CssFontStack(const Family: string; Head: Boolean): string;
var
  i: Integer;
begin
  i := StyleFontIndex(Family);
  if i < 0 then
  begin
    if Head then
      Result := '"Chakra Petch","Exo 2",sans-serif'
    else
      Result := '"Exo 2","Segoe UI",Roboto,Arial,sans-serif';
    Exit;
  end;
  Result := '"' + STYLE_FONTS[i].Family + '"';
  if STYLE_FONTS[i].Serif then
    Result := Result + ',"Times New Roman",serif'
  else
    Result := Result + ',"Segoe UI",Arial,sans-serif';
end;

function StyleUsesBundled(const St: TReportStyle): Boolean;
var
  ih, ib: Integer;
begin
  ih := StyleFontIndex(St.FontHead);
  ib := StyleFontIndex(St.FontBody);
  Result := (ih < 0) or (ib < 0) or STYLE_FONTS[ih].Bundled or STYLE_FONTS[ib].Bundled;
end;

function Px(V: Double): string;
begin
  Result := StringReplace(FormatFloat('0.##', V), ',', '.', []) + 'px';
end;

function StyleCss(const St: TReportStyle; Landscape: Boolean): string;
var
  kb, kh, kt: Double;
  fh, fb: string;
  w, h: Double;
begin
  kb := St.BodyPt / DEF_BODY_PT;
  kh := St.HeadPt / DEF_HEAD_PT;
  kt := St.TablePt / DEF_TABLE_PT;
  fh := CssFontStack(St.FontHead, True);
  fb := CssFontStack(St.FontBody, False);
  PaperSizeMm(St.Paper, Landscape, w, h);
  Result :=
    ':root{--pr:' + St.Primary + '}' +
    'body{font-family:' + fb + ';font-size:' + Px(14 * kb) + ';line-height:' +
      StringReplace(FormatFloat('0.##', 1.5 * St.LineSpacing / 100), ',', '.', []) + '}' +
    'h1,h2,.kpi .v,th,.hd .nm{font-family:' + fh + '}' +
    'h1{font-size:' + Px(26 * kh) + '}h2{font-size:' + Px(18 * kh) + '}' +
    'table{font-size:' + Px(13 * kt) + '}th{font-size:' + Px(12 * kt) + '}' +
    '.meta{font-size:' + Px(13 * kb) + '}.kpi .v{font-size:' + Px(22 * kb) + '}.kpi .l{font-size:' + Px(12 * kb) + '}' +
    IfThen(not St.Zebra, 'tr:nth-child(even) td{background:none}') +
    '@page{size:' + StringReplace(FormatFloat('0.#', w), ',', '.', []) + 'mm ' +
      StringReplace(FormatFloat('0.#', h), ',', '.', []) + 'mm;margin:' + IntToStr(St.MarginT) + 'mm ' + IntToStr(St.MarginR) +
      'mm ' + IntToStr(St.MarginB) + 'mm ' + IntToStr(St.MarginL) + 'mm}';
end;

function StyleSummary(const St: TReportStyle; Landscape: Boolean): string;
var
  fb: string;
begin
  fb := St.FontBody;
  if fb = '' then
    fb := 'Exo 2';
  Result := fb + ' ' + FormatFloat('0.#', St.BodyPt) + ' pt · ' + PaperName(St.Paper) + ' ' +
    IfThen(Landscape, _('ngang'), _('dọc')) + Format(_(' · lề %d mm'), [St.MarginL]);
end;

end.
