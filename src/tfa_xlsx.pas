{ tFolderAudit – ghi file Excel .xlsx (Office Open XML) tối giản, không cần thư viện ngoài.
  Hỗ trợ: nhiều sheet, chữ / số, chữ nhiều định dạng (đậm, gạch chân, chỉ số trên), tô nền, viền, căn lề,
  xuống dòng, gộp ô, độ rộng cột, chiều cao hàng, cố định hàng / cột, bộ lọc, in ngang A3 vừa trang. }
unit tfa_xlsx;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TXlsxStyle = record
    Fill, FontColor: string;  // '#RRGGBB' hoặc ''
    Bold, Italic, Underline, Wrap, Border: Boolean;
    Size: Integer;            // 0 = mặc định (10)
    HiBorder: string;         // '#RRGGBB' = viền đậm màu này (đánh dấu ô), '' = viền mảnh thường
    HAlign, VAlign: string;   // 'left' 'center' 'right' · 'top' 'center' 'bottom'
  end;

  TXlsxCellKind = (xkStr, xkNum, xkRich);

  TXlsxCell = record
    Col, Style: Integer;
    Kind: TXlsxCellKind;
    S: string;
    N: Double;
  end;

  TXlsxRow = record
    Height: Double;
    Cells: array of TXlsxCell;
  end;

  TXlsxBook = class;

  TXlsxSheet = class
  private
    FBook: TXlsxBook;
    FRows: array of TXlsxRow;
    FWidths: array of Double;
    FMerges: TStringList;
    FFreezeR, FFreezeC: Integer;
    FFilter, FFilterAbs: string;
    FLandscape: Boolean;
    FTitleR1, FTitleR2: Integer;
    procedure Put(R, C, Style: Integer; Kind: TXlsxCellKind; const S: string; N: Double);
    function XmlData: string;
  public
    Name: string;
    constructor Create(ABook: TXlsxBook);
    destructor Destroy; override;
    procedure Text(R, C: Integer; const S: string; Style: Integer = 0);
    procedure Num(R, C: Integer; N: Double; Style: Integer = 0);
    procedure Rich(R, C: Integer; const Runs: string; Style: Integer = 0);   // Runs = các XlsxRun(...)
    procedure Merge(R1, C1, R2, C2: Integer);
    procedure ColWidth(C: Integer; W: Double);
    procedure RowHeight(R: Integer; H: Double);
    procedure Freeze(R, C: Integer);         // cố định R hàng đầu, C cột đầu
    procedure AutoFilter(R1, C1, R2, C2: Integer);
    procedure PrintSetup(Landscape: Boolean; TitleRow1: Integer = -1; TitleRow2: Integer = -1);
  end;

  TXlsxBook = class
  private
    FSheets: TList;
    FStyleKeys, FFonts, FFills, FXfs, FBorders: TStringList;
    function FontId(const St: TXlsxStyle): Integer;
    function FillId(const St: TXlsxStyle): Integer;
    function StylesXml: string;
  public
    Creator, Title: string;
    constructor Create;
    destructor Destroy; override;
    function AddSheet(const AName: string): TXlsxSheet;
    function AddStyle(const St: TXlsxStyle): Integer;
    procedure SaveToFile(const FileName: string);
  end;

const
  XLSX_FONT = 'Calibri';

function XStyle(const Fill: string = ''; Bold: Boolean = False; const HAlign: string = ''; Border: Boolean = False): TXlsxStyle;
function XlsxRun(const S: string; Bold: Boolean = False; Underline: Boolean = False; Superscript: Boolean = False;
  Size: Integer = 10; const Color: string = ''): string;
function XmlEsc(const S: string): string;
function CellRef(R, C: Integer): string;

implementation

uses
  zipper, StrUtils, DateUtils;

function XStyle(const Fill: string; Bold: Boolean; const HAlign: string; Border: Boolean): TXlsxStyle;
begin
  Result := Default(TXlsxStyle);
  Result.Fill := Fill;
  Result.Bold := Bold;
  Result.HAlign := HAlign;
  Result.Border := Border;
end;

function XmlEsc(const S: string): string;
var
  i: Integer;
  ch: Char;
begin
  Result := '';
  for i := 1 to Length(S) do
  begin
    ch := S[i];
    case ch of
      '&': Result := Result + '&amp;';
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '"': Result := Result + '&quot;';
      #9, #10, #13: Result := Result + ch;
      #0..#8, #11, #12, #14..#31: ;   // ký tự điều khiển không hợp lệ trong XML
    else
      Result := Result + ch;
    end;
  end;
end;

function Argb(const Hex: string): string;
var
  h: string;
begin
  h := UpperCase(StringReplace(Hex, '#', '', []));
  if Length(h) = 3 then
    h := h[1] + h[1] + h[2] + h[2] + h[3] + h[3];
  if Length(h) <> 6 then
    h := '000000';
  Result := 'FF' + h;
end;

function ColName(C: Integer): string;
begin
  Result := '';
  Inc(C);
  while C > 0 do
  begin
    Result := Chr(Ord('A') + (C - 1) mod 26) + Result;
    C := (C - 1) div 26;
  end;
end;

function CellRef(R, C: Integer): string;
begin
  Result := ColName(C) + IntToStr(R + 1);
end;

function XlsxRun(const S: string; Bold, Underline, Superscript: Boolean; Size: Integer; const Color: string): string;
begin
  Result := '<r><rPr>' + IfThen(Bold, '<b/>', '') + IfThen(Underline, '<u/>', '') +
    IfThen(Superscript, '<vertAlign val="superscript"/>', '') + '<sz val="' + IntToStr(Size) + '"/>' +
    IfThen(Color <> '', '<color rgb="' + Argb(Color) + '"/>', '') + '<rFont val="' + XLSX_FONT + '"/></rPr>' +
    '<t xml:space="preserve">' + XmlEsc(S) + '</t></r>';
end;

function FloatXml(N: Double): string;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  Result := FloatToStr(N, fs);
end;

{ ---------- sheet ---------- }

constructor TXlsxSheet.Create(ABook: TXlsxBook);
begin
  inherited Create;
  FBook := ABook;
  FMerges := TStringList.Create;
  FTitleR1 := -1;
  FTitleR2 := -1;
end;

destructor TXlsxSheet.Destroy;
begin
  FMerges.Free;
  inherited Destroy;
end;

procedure TXlsxSheet.Put(R, C, Style: Integer; Kind: TXlsxCellKind; const S: string; N: Double);
var
  i, k: Integer;
  cell: TXlsxCell;
begin
  if R >= Length(FRows) then
    SetLength(FRows, R + 1);
  cell.Col := C;
  cell.Style := Style;
  cell.Kind := Kind;
  cell.S := S;
  cell.N := N;
  // giữ thứ tự cột tăng dần (Excel yêu cầu)
  k := Length(FRows[R].Cells);
  for i := 0 to k - 1 do
    if FRows[R].Cells[i].Col = C then
    begin
      FRows[R].Cells[i] := cell;
      Exit;
    end;
  SetLength(FRows[R].Cells, k + 1);
  i := k;
  while (i > 0) and (FRows[R].Cells[i - 1].Col > C) do
  begin
    FRows[R].Cells[i] := FRows[R].Cells[i - 1];
    Dec(i);
  end;
  FRows[R].Cells[i] := cell;
end;

procedure TXlsxSheet.Text(R, C: Integer; const S: string; Style: Integer);
begin
  Put(R, C, Style, xkStr, S, 0);
end;

procedure TXlsxSheet.Num(R, C: Integer; N: Double; Style: Integer);
begin
  Put(R, C, Style, xkNum, '', N);
end;

procedure TXlsxSheet.Rich(R, C: Integer; const Runs: string; Style: Integer);
begin
  Put(R, C, Style, xkRich, Runs, 0);
end;

procedure TXlsxSheet.Merge(R1, C1, R2, C2: Integer);
begin
  if (R1 = R2) and (C1 = C2) then
    Exit;
  FMerges.Add(CellRef(R1, C1) + ':' + CellRef(R2, C2));
end;

procedure TXlsxSheet.ColWidth(C: Integer; W: Double);
begin
  if C >= Length(FWidths) then
    SetLength(FWidths, C + 1);
  FWidths[C] := W;
end;

procedure TXlsxSheet.RowHeight(R: Integer; H: Double);
begin
  if R >= Length(FRows) then
    SetLength(FRows, R + 1);
  FRows[R].Height := H;
end;

procedure TXlsxSheet.Freeze(R, C: Integer);
begin
  FFreezeR := R;
  FFreezeC := C;
end;

procedure TXlsxSheet.AutoFilter(R1, C1, R2, C2: Integer);
begin
  FFilter := CellRef(R1, C1) + ':' + CellRef(R2, C2);
  FFilterAbs := '$' + ColName(C1) + '$' + IntToStr(R1 + 1) + ':$' + ColName(C2) + '$' + IntToStr(R2 + 1);
end;

procedure TXlsxSheet.PrintSetup(Landscape: Boolean; TitleRow1: Integer; TitleRow2: Integer);
begin
  FLandscape := Landscape;
  FTitleR1 := TitleRow1;
  FTitleR2 := TitleRow2;
end;

function TXlsxSheet.XmlData: string;
var
  sb: TStringList;
  r, i: Integer;
  s, ref: string;
  c: TXlsxCell;
begin
  sb := TStringList.Create;
  try
    sb.LineBreak := '';
    sb.Add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    sb.Add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" ' +
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">');
    sb.Add('<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>');
    sb.Add('<sheetViews><sheetView workbookViewId="0"' + IfThen(FBook.FSheets.IndexOf(Self) = 0, ' tabSelected="1"', '') + '>');
    if (FFreezeR > 0) or (FFreezeC > 0) then
      sb.Add('<pane' + IfThen(FFreezeC > 0, ' xSplit="' + IntToStr(FFreezeC) + '"', '') +
        IfThen(FFreezeR > 0, ' ySplit="' + IntToStr(FFreezeR) + '"', '') + ' topLeftCell="' + CellRef(FFreezeR, FFreezeC) +
        '" activePane="' + IfThen(FFreezeR > 0, IfThen(FFreezeC > 0, 'bottomRight', 'bottomLeft'), 'topRight') +
        '" state="frozen"/>');
    sb.Add('</sheetView></sheetViews><sheetFormatPr defaultRowHeight="15"/>');
    if Length(FWidths) > 0 then
    begin
      sb.Add('<cols>');
      for i := 0 to High(FWidths) do
        if FWidths[i] > 0 then
          sb.Add('<col min="' + IntToStr(i + 1) + '" max="' + IntToStr(i + 1) + '" width="' + FloatXml(FWidths[i]) +
            '" customWidth="1"/>');
      sb.Add('</cols>');
    end;
    sb.Add('<sheetData>');
    for r := 0 to High(FRows) do
    begin
      if (Length(FRows[r].Cells) = 0) and (FRows[r].Height <= 0) then
        Continue;
      s := '<row r="' + IntToStr(r + 1) + '"';
      if FRows[r].Height > 0 then
        s := s + ' ht="' + FloatXml(FRows[r].Height) + '" customHeight="1"';
      sb.Add(s + '>');
      for i := 0 to High(FRows[r].Cells) do
      begin
        c := FRows[r].Cells[i];
        ref := CellRef(r, c.Col);
        s := '<c r="' + ref + '"' + IfThen(c.Style > 0, ' s="' + IntToStr(c.Style) + '"', '');
        case c.Kind of
          xkNum: s := s + '><v>' + FloatXml(c.N) + '</v></c>';
          xkRich: s := s + ' t="inlineStr"><is>' + c.S + '</is></c>';
        else
          if c.S = '' then
            s := s + '/>'
          else
            s := s + ' t="inlineStr"><is><t xml:space="preserve">' + XmlEsc(c.S) + '</t></is></c>';
        end;
        sb.Add(s);
      end;
      sb.Add('</row>');
    end;
    sb.Add('</sheetData>');
    if FFilter <> '' then
      sb.Add('<autoFilter ref="' + FFilter + '"/>');
    if FMerges.Count > 0 then
    begin
      sb.Add('<mergeCells count="' + IntToStr(FMerges.Count) + '">');
      for i := 0 to FMerges.Count - 1 do
        sb.Add('<mergeCell ref="' + FMerges[i] + '"/>');
      sb.Add('</mergeCells>');
    end;
    sb.Add('<pageMargins left="0.3" right="0.3" top="0.4" bottom="0.4" header="0.2" footer="0.2"/>');
    sb.Add('<pageSetup paperSize="' + IfThen(FLandscape, '8', '9') + '" orientation="' +
      IfThen(FLandscape, 'landscape', 'portrait') + '" fitToWidth="1" fitToHeight="0"/>');
    sb.Add('</worksheet>');
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

{ ---------- workbook ---------- }

constructor TXlsxBook.Create;
var
  st: TXlsxStyle;
begin
  inherited Create;
  FSheets := TList.Create;
  FStyleKeys := TStringList.Create;
  FFonts := TStringList.Create;
  FFills := TStringList.Create;
  FXfs := TStringList.Create;
  FBorders := TStringList.Create;
  FBorders.Add('<border><left/><right/><top/><bottom/><diagonal/></border>');
  FBorders.Add('<border><left style="thin"><color rgb="FFCBD5E1"/></left><right style="thin"><color rgb="FFCBD5E1"/></right>' +
    '<top style="thin"><color rgb="FFCBD5E1"/></top><bottom style="thin"><color rgb="FFCBD5E1"/></bottom><diagonal/></border>');
  FFills.Add('<fill><patternFill patternType="none"/></fill>');
  FFills.Add('<fill><patternFill patternType="gray125"/></fill>');
  st := Default(TXlsxStyle);
  AddStyle(st);   // kiểu 0 = mặc định
end;

destructor TXlsxBook.Destroy;
var
  i: Integer;
begin
  for i := 0 to FSheets.Count - 1 do
    TXlsxSheet(FSheets[i]).Free;
  FSheets.Free;
  FStyleKeys.Free;
  FFonts.Free;
  FFills.Free;
  FXfs.Free;
  FBorders.Free;
  inherited Destroy;
end;

function TXlsxBook.AddSheet(const AName: string): TXlsxSheet;
begin
  Result := TXlsxSheet.Create(Self);
  Result.Name := AName;
  FSheets.Add(Result);
end;

function TXlsxBook.FontId(const St: TXlsxStyle): Integer;
var
  x: string;
  sz: Integer;
begin
  sz := St.Size;
  if sz <= 0 then
    sz := 10;
  x := '<font>' + IfThen(St.Bold, '<b/>', '') + IfThen(St.Italic, '<i/>', '') + IfThen(St.Underline, '<u/>', '') +
    '<sz val="' + IntToStr(sz) + '"/>' + IfThen(St.FontColor <> '', '<color rgb="' + Argb(St.FontColor) + '"/>', '') +
    '<name val="' + XLSX_FONT + '"/><family val="2"/></font>';
  Result := FFonts.IndexOf(x);
  if Result < 0 then
    Result := FFonts.Add(x);
end;

function TXlsxBook.FillId(const St: TXlsxStyle): Integer;
var
  x: string;
begin
  if St.Fill = '' then
    Exit(0);
  x := '<fill><patternFill patternType="solid"><fgColor rgb="' + Argb(St.Fill) + '"/><bgColor indexed="64"/></patternFill></fill>';
  Result := FFills.IndexOf(x);
  if Result < 0 then
    Result := FFills.Add(x);
end;

function TXlsxBook.AddStyle(const St: TXlsxStyle): Integer;
var
  key, al, bx: string;
  bid: Integer;
begin
  key := St.Fill + '|' + St.FontColor + '|' + BoolToStr(St.Bold, '1', '0') + BoolToStr(St.Italic, '1', '0') +
    BoolToStr(St.Underline, '1', '0') + BoolToStr(St.Wrap, '1', '0') + BoolToStr(St.Border, '1', '0') + '|' +
    IntToStr(St.Size) + '|' + St.HAlign + '|' + St.VAlign + '|' + St.HiBorder;
  Result := FStyleKeys.IndexOf(key);
  if Result >= 0 then
    Exit;
  al := '';
  if (St.HAlign <> '') or (St.VAlign <> '') or St.Wrap then
    al := '<alignment' + IfThen(St.HAlign <> '', ' horizontal="' + St.HAlign + '"', '') +
      IfThen(St.VAlign <> '', ' vertical="' + St.VAlign + '"', '') + IfThen(St.Wrap, ' wrapText="1"', '') + '/>';
  bid := Ord(St.Border);
  if St.HiBorder <> '' then
  begin
    bx := '<border><left style="medium"><color rgb="' + Argb(St.HiBorder) + '"/></left><right style="medium"><color rgb="' +
      Argb(St.HiBorder) + '"/></right><top style="medium"><color rgb="' + Argb(St.HiBorder) + '"/></top>' +
      '<bottom style="medium"><color rgb="' + Argb(St.HiBorder) + '"/></bottom><diagonal/></border>';
    bid := FBorders.IndexOf(bx);
    if bid < 0 then
      bid := FBorders.Add(bx);
  end;
  FXfs.Add('<xf numFmtId="0" fontId="' + IntToStr(FontId(St)) + '" fillId="' + IntToStr(FillId(St)) + '" borderId="' +
    IntToStr(bid) + '" xfId="0"' + IfThen(St.Fill <> '', ' applyFill="1"', '') + ' applyFont="1"' +
    IfThen(bid > 0, ' applyBorder="1"', '') + IfThen(al <> '', ' applyAlignment="1">' + al + '</xf>', '/>'));
  Result := FStyleKeys.Add(key);
end;

function TXlsxBook.StylesXml: string;
begin
  Result := '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">' +
    '<fonts count="' + IntToStr(FFonts.Count) + '">' + StringReplace(FFonts.Text, LineEnding, '', [rfReplaceAll]) + '</fonts>' +
    '<fills count="' + IntToStr(FFills.Count) + '">' + StringReplace(FFills.Text, LineEnding, '', [rfReplaceAll]) + '</fills>' +
    '<borders count="' + IntToStr(FBorders.Count) + '">' + StringReplace(FBorders.Text, LineEnding, '', [rfReplaceAll]) + '</borders>' +
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>' +
    '<cellXfs count="' + IntToStr(FXfs.Count) + '">' + StringReplace(FXfs.Text, LineEnding, '', [rfReplaceAll]) + '</cellXfs>' +
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>';
end;

function SheetNameSafe(const S: string): string;
var
  i: Integer;
begin
  Result := S;
  for i := 1 to Length(Result) do
    if Result[i] in ['\', '/', '?', '*', '[', ']', ':'] then
      Result[i] := '-';
  if Result = '' then
    Result := 'Sheet';
end;

procedure TXlsxBook.SaveToFile(const FileName: string);
var
  z: TZipper;
  streams: TList;
  i: Integer;
  ct, wb, rels, names, nm: string;
  sh: TXlsxSheet;

  procedure AddEntry(const Name, Data: string);
  var
    ss: TStringStream;
  begin
    ss := TStringStream.Create(Data);
    streams.Add(ss);
    z.Entries.AddFileEntry(ss, Name);
  end;

begin
  z := TZipper.Create;
  streams := TList.Create;
  try
    z.FileName := FileName;
    ct := '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">' +
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>' +
      '<Default Extension="xml" ContentType="application/xml"/>' +
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>' +
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>' +
      '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>';
    wb := '';
    rels := '';
    names := '';
    for i := 0 to FSheets.Count - 1 do
    begin
      sh := TXlsxSheet(FSheets[i]);
      nm := XmlEsc(Copy(SheetNameSafe(sh.Name), 1, 31));
      ct := ct + '<Override PartName="/xl/worksheets/sheet' + IntToStr(i + 1) +
        '.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>';
      wb := wb + '<sheet name="' + nm + '" sheetId="' + IntToStr(i + 1) + '" r:id="rId' + IntToStr(i + 1) + '"/>';
      rels := rels + '<Relationship Id="rId' + IntToStr(i + 1) +
        '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet' +
        IntToStr(i + 1) + '.xml"/>';
      if sh.FFilter <> '' then
        names := names + '<definedName name="_xlnm._FilterDatabase" localSheetId="' + IntToStr(i) + '" hidden="1">''' +
          StringReplace(nm, '''', '''''', [rfReplaceAll]) + '''!' + sh.FFilterAbs + '</definedName>';
      if sh.FTitleR1 >= 0 then
        names := names + '<definedName name="_xlnm.Print_Titles" localSheetId="' + IntToStr(i) + '">''' +
          StringReplace(nm, '''', '''''', [rfReplaceAll]) + '''!$' + IntToStr(sh.FTitleR1 + 1) + ':$' +
          IntToStr(sh.FTitleR2 + 1) + '</definedName>';
      AddEntry('xl/worksheets/sheet' + IntToStr(i + 1) + '.xml', sh.XmlData);
    end;
    ct := ct + '</Types>';
    AddEntry('[Content_Types].xml', ct);
    AddEntry('_rels/.rels', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">' +
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>' +
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>' +
      '</Relationships>');
    AddEntry('docProps/core.xml', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
      '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" ' +
      'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" ' +
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><dc:title>' + XmlEsc(Title) + '</dc:title><dc:creator>' +
      XmlEsc(Creator) + '</dc:creator><dcterms:created xsi:type="dcterms:W3CDTF">' +
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss"Z"', LocalTimeToUniversal(Now)) + '</dcterms:created></cp:coreProperties>');
    AddEntry('xl/workbook.xml', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" ' +
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><bookViews><workbookView/></bookViews>' +
      '<sheets>' + wb + '</sheets>' + IfThen(names <> '', '<definedNames>' + names + '</definedNames>', '') + '</workbook>');
    AddEntry('xl/_rels/workbook.xml.rels', '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">' + rels +
      '<Relationship Id="rId' + IntToStr(FSheets.Count + 1) +
      '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>');
    AddEntry('xl/styles.xml', StylesXml);
    z.ZipAllFiles;
  finally
    for i := 0 to streams.Count - 1 do
      TObject(streams[i]).Free;
    streams.Free;
    z.Free;
  end;
end;

end.
