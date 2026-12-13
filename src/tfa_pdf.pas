{ tFolderAudit – báo cáo PDF (fcl-pdf, nhúng phông Exo 2 + Chakra Petch có đủ dấu tiếng Việt).
  Không cần trình duyệt hay máy in ảo – chạy được cả trên Windows Server Core qua dòng lệnh. }
unit tfa_pdf;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_report, tfa_profiles, tfa_viewtable;

type
  { bản xem trước: các lệnh vẽ của từng trang (đơn vị mm, gốc trên-trái) – khung xem trước vẽ lại lên màn hình }
  TPvKind = (pvText, pvBox, pvFrame, pvLine, pvImage);
  TPvOp = record
    Kind: TPvKind;
    X, Y, W, H: Double;      // pvText: Y = đỉnh dòng chữ; pvLine: (X,Y)-(W,H) là hai đầu mút
    Radius, LineW: Double;
    S: string;
    Font: Integer;           // 0 nội dung · 1 nội dung đậm · 2 tiêu đề · 3 tiêu đề đậm
    Size: Double;            // pt (đã làm tròn như PDF)
    Color: LongWord;         // $RRGGBB
    Img: Integer;            // 0 logo tFolderAudit · 1 logo đơn vị
  end;
  TPvPage = array of TPvOp;

  TPdfPreview = class
  public
    PW, PH: Double;          // khổ trang (mm)
    Pages: array of TPvPage;
    FontFamily: array[0..3] of string;   // tên phông (màn hình)
    FontFile: array[0..3] of string;     // file .ttf đã dùng
    FontBold: array[0..3] of Boolean;
    ImgFile: array[0..1] of string;
    function PageCount: Integer;
  end;

procedure WritePdfReport(R: TReport; const FileName: string);
{ một file: tổng quan trước, rồi chi tiết từng phần – mỗi phần bắt đầu ở trang mới, mục lục ghi số trang }
procedure WritePdfReportBook(Main: TReport; const Parts: array of TReport; const FileName: string);
function BuildPdfPreviewBook(Main: TReport; const Parts: array of TReport): TPdfPreview;
{ dựng báo cáo như khi xuất PDF nhưng chỉ ghi lại lệnh vẽ (không tạo file) }
function BuildPdfPreview(R: TReport): TPdfPreview;
{ bảng "như đang hiển thị" của một thẻ → PDF (trình bày theo hồ sơ P) }
procedure WritePdfTable(T: TViewTable; P: TReportProfile; const FileName: string);

implementation

uses
  Math, StrUtils, fpPDF, fpTTF, FPImage, FPReadPNG, FPReadJPEG, tfa_fmt, tfa_brand, tfa_assets, tfa_rephead, tfa_combo, tfa_style, tfa_i18n, tfa_tmlayout, tfa_trend, tfa_owners, tfa_pro;

type
  TFontKind = (fkBody, fkBold, fkHead, fkHeadBold);
  TAlign = (alLeft, alRight);

  TCol = record
    Cap: string;
    W: Double;
    Al: TAlign;
  end;
  TCols = array of TCol;

  { TPdfOut }

  TPdfOut = class
  private
    Doc: TPDFDocument;
    Sec: TPDFSection;
    Page: TPDFPage;
    Pages: TList;
    FontIdx: array[TFontKind] of Integer;
    FontMeas: array[TFontKind] of TFPFontCacheItem;
    PW, PH, ML, MR, MT, MB: Double;
    Y: Double;
    R: TReport;
    LogoIdx, OrgLogoIdx: Integer;
    OrgLogoW, OrgLogoH: Integer;
    CurCols: TCols;
    CurTableTitle: string;
    // trình bày theo hồ sơ (tfa_style)
    St: TReportStyle;
    CPrimary: LongWord;
    KBody, KHead, KTab, CurK, LS: Double;   // hệ số cỡ chữ, giãn dòng
    // xem trước: ghi lệnh vẽ thay vì tạo PDF
    Prev: TPdfPreview;
    PvPage: Integer;
    LogoFile, OrgLogoFile: string;
    NoContHead: Boolean;     // trang mới của phần tiếp theo: không vẽ đầu trang phụ
    procedure BuildBody;
    procedure Banner;
    procedure AddOp(const Op: TPvOp);
    procedure Img(X, YTop, W, H: Double; Which: Integer);
  public
    constructor Create(AR: TReport; APreview: TPdfPreview = nil);
    destructor Destroy; override;
    function CW: Double; // chiều rộng vùng nội dung
    procedure NewPage;
    procedure Ensure(H: Double);
    function TW(const S: string; F: TFontKind; Size: Double): Double;
    function Fit(const S: string; F: TFontKind; Size, MaxW: Double): string;
    procedure Txt(X, YTop: Double; const S: string; F: TFontKind; Size: Double; Color: LongWord);
    procedure TxtR(XRight, YTop: Double; const S: string; F: TFontKind; Size: Double; Color: LongWord);
    procedure Box(X, YTop, W, H: Double; Color: LongWord; Radius: Double = 0);
    procedure Frame(X, YTop, W, H: Double; Color: LongWord; LineW: Double = 0.3; Radius: Double = 0);
    procedure HLine(X1, X2, YY: Double; Color: LongWord; LineW: Double = 0.2);
    function Wrap(const S: string; F: TFontKind; Size, MaxW: Double): TStringArray;
    procedure Heading(const S: string);
    procedure Para(const S: string; Color: LongWord; Bullet: Boolean = False);
    procedure TableHead(const Cols: TCols);
    procedure TableRow(const Cols: TCols; const Cells: array of string; Zebra: Boolean;
      BarCol: Integer = -1; BarPct: Double = 0; BarColor: LongWord = 0; RowColor: LongWord = $334155);
    procedure Footers;
  public
    Parts: array of TReport;  // chi tiết từng nhóm dữ liệu (một file)
    procedure Build;
    procedure Save(const FileName: string);
  end;

const
  CInk = $0F172A;
  CText = $334155;
  CMuted = $64748B;
  CLine = $E2E8F0;
  CSoft = $F1F5F9;
  CZebra = $F8FAFC;
  CNavy = $0F172A;
  CYellow = $FDE047;
  CRed = $F87171;
  CBlue = $3D9BFF;
  CWarn = $D97706;
  CDanger = $DC2626;
  CGreen = $10B981;
  PdfPalette: array[0..11] of LongWord = ($2563EB, $F59E0B, $10B981, $EF4444, $8B5CF6, $06B6D4,
    $EC4899, $84CC16, $F97316, $64748B, $A855F7, $14B8A6);
  PtToMm = 0.352778;

function RowClr(Denied: Boolean; Depth: Integer): LongWord;
begin
  if Denied then
    Result := CDanger
  else if Depth = 0 then
    Result := CInk
  else
    Result := CText;
end;

function AgeClr(I: Integer): LongWord;
begin
  if I >= 4 then
    Result := CWarn
  else
    Result := CGreen;
end;

{ TPdfOut }

function BundledRes(const FileName: string): string;
begin
  if SameText(FileName, 'Exo2-Bold.ttf') then
    Result := AssetFile(ResFontBodyBold, FileName)
  else if SameText(FileName, 'ChakraPetch-SemiBold.ttf') then
    Result := AssetFile(ResFontHead, FileName)
  else if SameText(FileName, 'ChakraPetch-Bold.ttf') then
    Result := AssetFile(ResFontHeadBold, FileName)
  else
    Result := AssetFile(ResFontBody, 'Exo2-Regular.ttf');
end;

{ file phông cho từng loại chữ theo kiểu trình bày; không có trên máy → phông mặc định đi kèm }
procedure ResolveFonts(const St: TReportStyle; out Files, Families: array of string; out Bold: array of Boolean);
var
  k: Integer;
  fam, fn: string;
  bundled: Boolean;
begin
  for k := 0 to 3 do
  begin
    if k < 2 then
      fam := St.FontBody
    else
      fam := St.FontHead;
    fn := '';
    bundled := False;
    if StyleFontIndex(fam) >= 0 then
      fn := StyleFontFile(fam, k in [1, 3], k = 2, bundled);
    if fn = '' then
    begin
      // mặc định: nội dung Exo 2, tiêu đề Chakra Petch
      if k < 2 then
        fam := 'Exo 2'
      else
        fam := 'Chakra Petch';
      fn := StyleFontFile(fam, k in [1, 3], k = 2, bundled);
    end;
    if bundled then
      fn := BundledRes(fn);
    Files[k] := fn;
    Families[k] := fam;
    Bold[k] := k in [1, 3];
  end;
end;

procedure ImageSize(const FileName: string; out W, H: Integer);
var
  im: TFPMemoryImage;
begin
  W := 0;
  H := 0;
  im := TFPMemoryImage.Create(0, 0);
  try
    try
      im.LoadFromFile(FileName);
      W := im.Width;
      H := im.Height;
    except
    end;
  finally
    im.Free;
  end;
end;

function TPdfPreview.PageCount: Integer;
begin
  Result := Length(Pages);
end;

constructor TPdfOut.Create(AR: TReport; APreview: TPdfPreview);
var
  k: TFontKind;
  fn, fam: array[0..3] of string;
  bd: array[0..3] of Boolean;
begin
  inherited Create;
  R := AR;
  Prev := APreview;
  Pages := TList.Create;
  St := R.P.Style;
  CPrimary := HexToRgb(St.Primary, $2563EB);
  KBody := St.BodyPt / DEF_BODY_PT;
  KHead := St.HeadPt / DEF_HEAD_PT;
  KTab := St.TablePt / DEF_TABLE_PT;
  LS := St.LineSpacing / 100;
  CurK := KBody;
  ResolveFonts(St, fn, fam, bd);
  for k := Low(TFontKind) to High(TFontKind) do
    if fn[Ord(k)] = '' then
      raise Exception.Create(_('Thiếu phông chữ nhúng cho PDF (') + IntToStr(Ord(k)) + ')');
  LogoFile := AssetFile(ResLogo64, 'tfa-logo-64.png');
  OrgLogoFile := '';
  if (R.P.LogoFile <> '') and FileExists(R.P.LogoFile) and
    (Pos(LowerCase(ExtractFileExt(R.P.LogoFile)), '.png.jpg.jpeg') > 0) then
    OrgLogoFile := R.P.LogoFile;
  LogoIdx := -1;
  OrgLogoIdx := -1;
  if Prev <> nil then
  begin
    // xem trước: không tạo tài liệu PDF, chỉ đo chữ bằng đúng phông sẽ nhúng
    for k := Low(TFontKind) to High(TFontKind) do
    begin
      FontMeas[k] := TFPFontCacheItem.Create(fn[Ord(k)]);
      Prev.FontFile[Ord(k)] := fn[Ord(k)];
      // tên họ phông lấy từ chính file .ttf (VD Arial trên Linux → Liberation Sans)
      Prev.FontFamily[Ord(k)] := FontMeas[k].FamilyName;
      if Prev.FontFamily[Ord(k)] = '' then
        Prev.FontFamily[Ord(k)] := fam[Ord(k)];
      Prev.FontBold[Ord(k)] := bd[Ord(k)] and not (Pos('semibold', LowerCase(fn[Ord(k)])) > 0) and
        (FontMeas[k].IsBold or (Pos('bold', LowerCase(ExtractFileName(fn[Ord(k)]))) > 0));
    end;
    Prev.ImgFile[0] := LogoFile;
    Prev.ImgFile[1] := OrgLogoFile;
    if LogoFile <> '' then
      LogoIdx := 0;
    if OrgLogoFile <> '' then
    begin
      ImageSize(OrgLogoFile, OrgLogoW, OrgLogoH);
      if OrgLogoW > 0 then
        OrgLogoIdx := 1;
    end;
    Exit;
  end;
  Doc := TPDFDocument.Create(nil);
  Doc.Infos.Title := HeadExpand(R.P.Title, R.RootPath, R.Info.ScanEnd) + ' – ' + R.RootPath;
  if R.P.Author <> '' then
    Doc.Infos.Author := R.P.Author
  else
    Doc.Infos.Author := R.UserName;
  if ProClean(R.P.Clean) then
  begin
    Doc.Infos.Producer := R.P.Org;
    Doc.Infos.ApplicationName := R.P.Org;
  end
  else
  begin
    Doc.Infos.Producer := AppName + ' ' + AppVersion + ' (' + Developer + ')';
    Doc.Infos.ApplicationName := AppName;
  end;
  Doc.Infos.CreationDate := Now;
  Doc.Options := [poPageOriginAtTop, poCompressFonts, poCompressText, poCompressImages,
    poUseImageTransparency];
  Doc.FontDirectory := AssetDir;
  Doc.StartDocument; // Reset bên trong xoá phông/ảnh – gọi trước khi thêm
  Sec := Doc.Sections.AddSection;
  for k := Low(TFontKind) to High(TFontKind) do
  begin
    FontIdx[k] := Doc.AddFont(fn[Ord(k)], 'F' + IntToStr(Ord(k)));
    FontMeas[k] := TFPFontCacheItem.Create(fn[Ord(k)]);
  end;
  if LogoFile <> '' then
    LogoIdx := Doc.Images.AddFromFile(LogoFile, False);
  if OrgLogoFile <> '' then
  try
    OrgLogoIdx := Doc.Images.AddFromFile(OrgLogoFile, False);
    OrgLogoW := Doc.Images[OrgLogoIdx].Width;
    OrgLogoH := Doc.Images[OrgLogoIdx].Height;
  except
    OrgLogoIdx := -1;
  end;
end;

procedure TPdfOut.AddOp(const Op: TPvOp);
var
  n: Integer;
begin
  n := Length(Prev.Pages[PvPage]);
  SetLength(Prev.Pages[PvPage], n + 1);
  Prev.Pages[PvPage][n] := Op;
end;

procedure TPdfOut.Img(X, YTop, W, H: Double; Which: Integer);
var
  op: TPvOp;
begin
  if Prev <> nil then
  begin
    op := Default(TPvOp);
    op.Kind := pvImage;
    op.X := X;
    op.Y := YTop;
    op.W := W;
    op.H := H;
    op.Img := Which;
    AddOp(op);
  end
  else if Which = 0 then
    Page.DrawImage(X, YTop + H, W, H, LogoIdx)
  else
    Page.DrawImage(X, YTop + H, W, H, OrgLogoIdx);
end;

destructor TPdfOut.Destroy;
var
  k: TFontKind;
begin
  for k := Low(TFontKind) to High(TFontKind) do
    FontMeas[k].Free;
  Doc.Free;
  Pages.Free;
  inherited Destroy;
end;

function TPdfOut.CW: Double;
begin
  Result := PW - ML - MR;
end;

procedure TPdfOut.NewPage;
var
  pp: TPDFPaper;
  k: Double;
begin
  PaperSizeMm(St.Paper, R.P.Landscape, PW, PH);
  if Prev <> nil then
  begin
    SetLength(Prev.Pages, Length(Prev.Pages) + 1);
    PvPage := High(Prev.Pages);
    Prev.PW := PW;
    Prev.PH := PH;
    Pages.Add(nil);
  end
  else
  begin
    Page := Doc.Pages.AddPage;
    // khổ giấy tuỳ chọn (điểm = 1/72 inch), đã xoay theo hướng
    pp := Default(TPDFPaper);
    pp.W := Round(PW / 25.4 * 72);
    pp.H := Round(PH / 25.4 * 72);
    pp.Printable.R := pp.W;
    pp.Printable.B := pp.H;
    Page.Paper := pp;
    Page.PaperType := ptCustom;
    Page.UnitOfMeasure := uomMillimeters;
    Sec.AddPage(Page);
    Pages.Add(Page);
  end;
  ML := St.MarginL;
  MR := St.MarginR;
  MT := St.MarginT;
  MB := St.MarginB;
  Y := MT;
  k := CurK;
  CurK := 1;
  if (Pages.Count > 1) and not NoContHead then
  begin
    // đầu trang phụ: tên app (báo cáo sạch: tên đơn vị) + thư mục
    if ProClean(R.P.Clean) then
      Txt(ML, Y, Fit(R.P.Org, fkHeadBold, 9, 70), fkHeadBold, 9, CInk)
    else
    begin
      Txt(ML, Y, 't', fkHeadBold, 9, CRed);
      Txt(ML + TW('t', fkHeadBold, 9), Y, AppNameRest, fkHeadBold, 9, CBlue);
    end;
    if Trim(R.P.Classif) <> '' then
      TxtR(PW - MR, Y, Trim(R.P.Classif), fkBold, 8, $DC2626)
    else
      TxtR(PW - MR, Y, Fit(R.RootPath, fkBody, 8, CW - 40), fkBody, 8, CMuted);
    HLine(ML, PW - MR, Y + 5, CLine);
    Y := Y + 8;
    if Length(CurCols) > 0 then
    begin
      if CurTableTitle <> '' then
      begin
        Txt(ML, Y, CurTableTitle + _(' (tiếp)'), fkHead, 10, CMuted);
        Y := Y + 6;
      end;
      TableHead(CurCols);
    end;
  end;
  NoContHead := False;
  CurK := k;
end;

procedure TPdfOut.Ensure(H: Double);
begin
  if Y + H > PH - MB then
    NewPage;
end;

function TPdfOut.TW(const S: string; F: TFontKind; Size: Double): Double;
begin
  if S = '' then
    Exit(0);
  // TextWidth(…, 0) trả về đơn vị font (không cần danh sách phông chung) → đổi sang mm
  // PDF chỉ nhận cỡ chữ nguyên (SetFont làm tròn) → đo theo đúng cỡ đó
  Result := FontMeas[F].TextWidth(S, 0) * Max(1, Round(Size * CurK)) / FontMeas[F].FontData.Head.UnitsPerEm * PtToMm;
end;

function TPdfOut.Fit(const S: string; F: TFontKind; Size, MaxW: Double): string;
var
  u: UnicodeString;
  lo, hi, mid: Integer;
begin
  Result := S;
  if TW(S, F, Size) <= MaxW then
    Exit;
  u := UTF8Decode(S);
  lo := 0;
  hi := Length(u);
  // tìm độ dài lớn nhất còn vừa (cắt giữa – giữ đầu và đuôi đường dẫn)
  while lo < hi do
  begin
    mid := (lo + hi + 1) div 2;
    if TW(UTF8Encode(Copy(u, 1, mid div 2)) + '…' + UTF8Encode(Copy(u, Length(u) - (mid - mid div 2) + 1, MaxInt)),
      F, Size) <= MaxW then
      lo := mid
    else
      hi := mid - 1;
  end;
  Result := UTF8Encode(Copy(u, 1, lo div 2)) + '…' + UTF8Encode(Copy(u, Length(u) - (lo - lo div 2) + 1, MaxInt));
end;

procedure TPdfOut.Txt(X, YTop: Double; const S: string; F: TFontKind; Size: Double; Color: LongWord);
var
  sz: Integer;
  op: TPvOp;
begin
  if S = '' then
    Exit;
  sz := Max(1, Round(Size * CurK));   // PDF chỉ nhận cỡ chữ nguyên
  if Prev <> nil then
  begin
    op := Default(TPvOp);
    op.Kind := pvText;
    op.X := X;
    op.Y := YTop;
    op.S := S;
    op.Font := Ord(F);
    op.Size := sz;
    op.Color := Color;
    AddOp(op);
    Exit;
  end;
  Page.SetFont(FontIdx[F], sz);
  Page.SetColor(Color, False);
  Page.WriteText(X, YTop + sz * PtToMm * 0.82, S);
end;

procedure TPdfOut.TxtR(XRight, YTop: Double; const S: string; F: TFontKind; Size: Double; Color: LongWord);
begin
  Txt(XRight - TW(S, F, Size), YTop, S, F, Size, Color);
end;

procedure TPdfOut.Box(X, YTop, W, H: Double; Color: LongWord; Radius: Double);
var
  op: TPvOp;
begin
  if (W <= 0) or (H <= 0) then
    Exit;
  if Prev <> nil then
  begin
    op := Default(TPvOp);
    op.Kind := pvBox;
    op.X := X;
    op.Y := YTop;
    op.W := W;
    op.H := H;
    op.Radius := Radius;
    op.Color := Color;
    AddOp(op);
    Exit;
  end;
  Page.SetColor(Color, False);
  Page.SetColor(Color, True);
  if Radius > 0 then
    Page.DrawRoundedRect(X, YTop + H, W, H, Radius, 0.1, True, False)
  else
    Page.DrawRect(X, YTop + H, W, H, 0.1, True, False);
end;

procedure TPdfOut.Frame(X, YTop, W, H: Double; Color: LongWord; LineW: Double; Radius: Double);
var
  op: TPvOp;
begin
  if Prev <> nil then
  begin
    op := Default(TPvOp);
    op.Kind := pvFrame;
    op.X := X;
    op.Y := YTop;
    op.W := W;
    op.H := H;
    op.Radius := Radius;
    op.LineW := LineW;
    op.Color := Color;
    AddOp(op);
    Exit;
  end;
  Page.SetColor(Color, True);
  if Radius > 0 then
    Page.DrawRoundedRect(X, YTop + H, W, H, Radius, LineW, False, True)
  else
    Page.DrawRect(X, YTop + H, W, H, LineW, False, True);
end;

procedure TPdfOut.HLine(X1, X2, YY: Double; Color: LongWord; LineW: Double);
var
  op: TPvOp;
begin
  if Prev <> nil then
  begin
    op := Default(TPvOp);
    op.Kind := pvLine;
    op.X := X1;
    op.Y := YY;
    op.W := X2;
    op.H := YY;
    op.LineW := LineW;
    op.Color := Color;
    AddOp(op);
    Exit;
  end;
  Page.SetColor(Color, True);
  Page.DrawLine(X1, YY, X2, YY, LineW, True);
end;

function TPdfOut.Wrap(const S: string; F: TFontKind; Size, MaxW: Double): TStringArray;
var
  words: TStringArray;
  line, cand: string;
  i, n, k: Integer;
  u: UnicodeString;

  procedure Emit(const L: string);
  begin
    SetLength(Result, n + 1);
    Result[n] := L;
    Inc(n);
  end;

begin
  Result := nil;
  n := 0;
  words := S.Split([' ']);
  line := '';
  for i := 0 to High(words) do
  begin
    if line = '' then
      cand := words[i]
    else
      cand := line + ' ' + words[i];
    if TW(cand, F, Size) <= MaxW then
    begin
      line := cand;
      Continue;
    end;
    if line <> '' then
      Emit(line);
    line := words[i];
    // từ dài hơn cả dòng (VD đường dẫn) → cắt theo ký tự
    while TW(line, F, Size) > MaxW do
    begin
      u := UTF8Decode(line);
      k := Length(u);
      while (k > 1) and (TW(UTF8Encode(Copy(u, 1, k)), F, Size) > MaxW) do
        Dec(k);
      Emit(UTF8Encode(Copy(u, 1, k)));
      line := UTF8Encode(Copy(u, k + 1, MaxInt));
    end;
  end;
  if line <> '' then
    Emit(line);
end;

procedure TPdfOut.Heading(const S: string);
var
  k: Double;
begin
  CurCols := nil;
  Ensure(30 * KHead);   // giữ tiêu đề mục cùng trang với nội dung đầu tiên
  Y := Y + 4;
  k := CurK;
  CurK := KHead;
  Box(ML, Y + 0.6 * KHead, 1.2, 4.6 * KHead, CPrimary);
  Txt(ML + 3, Y, S, fkHead, 12, CInk);
  CurK := k;
  Y := Y + 8 * KHead;
end;

procedure TPdfOut.Para(const S: string; Color: LongWord; Bullet: Boolean);
var
  lines: TStringArray;
  i: Integer;
  x: Double;
begin
  x := ML;
  if Bullet then
    x := ML + 4;
  lines := Wrap(S, fkBody, 9.5, PW - MR - x);
  for i := 0 to High(lines) do
  begin
    Ensure(5 * KBody * LS);
    if Bullet and (i = 0) then
      Box(ML + 1, Y + 1.6 * KBody, 1.4, 1.4, Color, 0.7);
    Txt(x, Y, lines[i], fkBody, 9.5, Color);
    Y := Y + 4.6 * KBody * LS;
  end;
  Y := Y + 0.8;
end;

procedure TPdfOut.TableHead(const Cols: TCols);
var
  i: Integer;
  x, k: Double;
begin
  CurCols := Cols;
  x := ML;
  k := CurK;
  CurK := KTab;
  Box(ML, Y, CW, 6.4 * KTab, CSoft);
  for i := 0 to High(Cols) do
  begin
    if Cols[i].Al = alRight then
      TxtR(x + Cols[i].W - 1.5, Y + 1.6 * KTab, Fit(Cols[i].Cap, fkHead, 8, Cols[i].W - 2), fkHead, 8, CMuted)
    else
      Txt(x + 1.5, Y + 1.6 * KTab, Fit(Cols[i].Cap, fkHead, 8, Cols[i].W - 2), fkHead, 8, CMuted);
    x := x + Cols[i].W;
  end;
  CurK := k;
  Y := Y + 6.4 * KTab;
end;

procedure TPdfOut.TableRow(const Cols: TCols; const Cells: array of string; Zebra: Boolean;
  BarCol: Integer; BarPct: Double; BarColor: LongWord; RowColor: LongWord);
var
  i: Integer;
  x, w, RH, k: Double;
  s: string;
begin
  RH := 5.6 * KTab;
  Ensure(RH);
  k := CurK;
  CurK := KTab;
  if Zebra and St.Zebra then
    Box(ML, Y, CW, RH, CZebra);
  x := ML;
  for i := 0 to High(Cols) do
  begin
    if i = BarCol then
    begin
      w := Cols[i].W - 3;
      Box(x + 1.5, Y + (RH - 1.8) / 2, w, 1.8, CLine, 0.9);
      Box(x + 1.5, Y + (RH - 1.8) / 2, w * EnsureRange(BarPct, 0, 100) / 100, 1.8, BarColor, 0.9);
    end
    else if i <= High(Cells) then
    begin
      s := Fit(Cells[i], fkBody, 8.5, Cols[i].W - 3);
      if Cols[i].Al = alRight then
        TxtR(x + Cols[i].W - 1.5, Y + 1.3 * KTab, s, fkBody, 8.5, RowColor)
      else
        Txt(x + 1.5, Y + 1.3 * KTab, s, fkBody, 8.5, RowColor);
    end;
    x := x + Cols[i].W;
  end;
  CurK := k;
  HLine(ML, ML + CW, Y + RH, CLine, 0.15);
  Y := Y + RH;
end;

function MkCols(const Caps: array of string; const Ws: array of Double; const Rights: array of Boolean;
  Total: Double): TCols;
var
  i: Integer;
  sum: Double;
begin
  SetLength(Result, Length(Caps));
  sum := 0;
  for i := 0 to High(Ws) do
    sum := sum + Ws[i];
  for i := 0 to High(Caps) do
  begin
    Result[i].Cap := Caps[i];
    Result[i].W := Ws[i] * Total / sum;
    if Rights[i] then
      Result[i].Al := alRight
    else
      Result[i].Al := alLeft;
  end;
end;

procedure TPdfOut.Footers;
var
  i: Integer;
  s: string;
  x: Double;
begin
  CurK := 1;
  for i := 0 to Pages.Count - 1 do
  begin
    if Prev <> nil then
      PvPage := i
    else
      Page := TPDFPage(Pages[i]);
    HLine(ML, PW - MR, PH - 11, CLine);
    x := ML;
    s := HeadFooterText(R.P.Head, R.RootPath, R.Info.ScanEnd);
    if ProClean(R.P.Clean) then
      Txt(x, PH - 9.5, Fit(IfThen(s <> '', s, _('Lập lúc ') + FmtDate(R.Generated) + IfThen(R.P.Org <> '', ' · ' + R.P.Org)),
        fkBody, 7.5, CW - 25), fkBody, 7.5, CMuted)
    else
    begin
      if s <> '' then
        s := Fit(s, fkBody, 7.5, CW - 110) + ' · ';
      s := s + _('Tạo bởi ') + AppName + ' ' + AppVersion + ' · ' + FmtDate(R.Generated) + ' · ';
      Txt(x, PH - 9.5, s, fkBody, 7.5, CMuted);
      x := x + TW(s, fkBody, 7.5);
      Txt(x, PH - 9.5, 'tin', fkBold, 7.5, CRed);
      x := x + TW('tin', fkBold, 7.5);
      Txt(x, PH - 9.5, 'software', fkBold, 7.5, CBlue);
    end;
    if St.PageNum then
      TxtR(PW - MR, PH - 9.5, Format(_('Trang %d/%d'), [i + 1, Pages.Count]), fkBody, 7.5, CMuted);
  end;
end;

procedure TPdfOut.Build;
var
  main: TReport;
  i: Integer;
  cols: TCols;
  tocPg, startPg: array of Integer;
  tocY: array of Double;
begin
  main := R;
  BuildBody;
  if Length(Parts) > 0 then
  begin
    // mục lục: chi tiết từng nhóm dữ liệu ở các trang sau (số trang điền sau khi dựng xong)
    Ensure(40);
    Heading(_('Chi tiết từng nhóm dữ liệu'));
    Para(_('Mỗi nhóm dữ liệu có phần riêng, bắt đầu ở trang mới (in / gửi riêng được).'), CMuted);
    cols := MkCols(['#', _('Nhóm dữ liệu'), _('Dung lượng'), _('Số file'), _('Trang')], [6, 52, 16, 14, 12],
      [True, False, True, True, True], CW);
    CurTableTitle := _('Chi tiết từng nhóm dữ liệu');
    TableHead(cols);
    SetLength(tocPg, Length(Parts));
    SetLength(tocY, Length(Parts));
    SetLength(startPg, Length(Parts));
    for i := 0 to High(Parts) do
    begin
      Ensure(5.6 * KTab);
      tocPg[i] := Pages.Count - 1;
      tocY[i] := Y;
      TableRow(cols, [IntToStr(i + 1), Parts[i].PartTitle, FmtSize(Parts[i].TotalSize), FmtInt(Parts[i].TotalFiles), ''],
        Odd(i), -1, 0, 0, CText);
    end;
    CurCols := nil;
    CurTableTitle := '';
    for i := 0 to High(Parts) do
    begin
      R := Parts[i];
      NoContHead := True;
      startPg[i] := Pages.Count + 1;
      BuildBody;
      CurCols := nil;
      CurTableTitle := '';
    end;
    R := main;
    // điền số trang vào mục lục
    CurK := KTab;
    for i := 0 to High(Parts) do
    begin
      if Prev <> nil then
        PvPage := tocPg[i]
      else
        Page := TPDFPage(Pages[tocPg[i]]);
      TxtR(ML + CW - 1.5, tocY[i] + 1.3 * KTab, IntToStr(startPg[i]), fkBold, 8.5, CPrimary);
    end;
    if Prev <> nil then
      PvPage := Pages.Count - 1
    else
      Page := TPDFPage(Pages[Pages.Count - 1]);
    CurK := KBody;
  end;
  if not ProClean(main.P.Clean) then
  begin
    Ensure(12);
    Y := Y + 4;
    Para(_(PrivacyNote), CMuted);
  end;
  Footers;
end;

procedure TPdfOut.Banner;
var
  x, w, h: Double;
begin
  if ProClean(R.P.Clean) then
  begin
    // ---- báo cáo sạch: chỉ logo & tên đơn vị (nếu có), không có thương hiệu tFolderAudit ----
    x := ML;
    if OrgLogoIdx >= 0 then
    begin
      h := 14;
      w := h * OrgLogoW / Max(1, OrgLogoH);
      if w > 50 then
      begin
        w := 50;
        h := w * OrgLogoH / Max(1, OrgLogoW);
      end;
      Img(x, Y, w, h, 1);
      x := x + w + 4;
    end;
    if R.P.Org <> '' then
      Txt(x, Y + 4, Fit(R.P.Org, fkHeadBold, 13, CW - (x - ML)), fkHeadBold, 13, CInk);
    if (OrgLogoIdx >= 0) or (R.P.Org <> '') then
    begin
      HLine(ML, PW - MR, Y + 17, CLine);
      Y := Y + 22;
    end;
  end
  else
  begin
  // ---- băng thương hiệu (cỡ cố định) ----
  CurK := 1;
  Box(ML, Y, CW, 18, CNavy, 3);
  if LogoIdx >= 0 then
    Img(ML + 3, Y + 2, 14, 14, 0);
  Txt(ML + 20, Y + 3.2, 't', fkHeadBold, 17, CYellow);
  Txt(ML + 20 + TW('t', fkHeadBold, 17), Y + 3.2, AppNameRest, fkHeadBold, 17, CBlue);
  Txt(ML + 20, Y + 11.2, _(AppTagline), fkBody, 8.5, $94A3B8);
  x := PW - MR - 3;
  if OrgLogoIdx >= 0 then
  begin
    h := 11;
    w := h * OrgLogoW / Max(1, OrgLogoH);
    if w > 40 then
    begin
      w := 40;
      h := w * OrgLogoH / Max(1, OrgLogoW);
    end;
    Box(x - w - 1, Y + 2, w + 2, h + 2, $FFFFFF, 1);
    Img(x - w, Y + 3, w, h, 1);
    if R.P.Org <> '' then
      TxtR(x - w - 4, Y + 7, Fit(R.P.Org, fkBold, 9, 70), fkBold, 9, $E2E8F0);
  end
  else if R.P.Org <> '' then
    TxtR(x, Y + 7, Fit(R.P.Org, fkBold, 10, 90), fkBold, 10, $E2E8F0);
  Y := Y + 24;
  end;
end;

procedure TPdfOut.BuildBody;
var
  i, j, n: Integer;
  x, w, h, kw, used: Double;
  cols: TCols;
  col: LongWord;
  s, meta: string;
  hd: TReportHead;
  T0: TDateTime;
  kpis: array of array[0..1] of string;
  tl: TStringArray;

  procedure AddKpi(const V, L: string);
  begin
    SetLength(kpis, Length(kpis) + 1);
    kpis[High(kpis)][0] := V;
    kpis[High(kpis)][1] := L;
  end;


  function BarC(Rest: Boolean; K: Integer): LongWord;
  begin
    if Rest then Result := $94A3B8 else Result := PdfPalette[K mod Length(PdfPalette)];
  end;

  function TextC(Miss: Boolean): LongWord;
  begin
    if Miss then Result := CDanger else Result := CText;
  end;

  procedure PdfUnits(const U: TUnitRowArray; const Title: string; IsGroup: Boolean);
  var
    k: Integer;
    hasDelta: Boolean;
    nm, netNote: string;
  begin
    hasDelta := False;
    netNote := '';
    for k := 0 to High(U) do
      if U[k].HasDelta then
        hasDelta := True;
    Ensure(34);
    Heading(Title);
    CurTableTitle := Title;
    if hasDelta then
      cols := MkCols(['#', IfThen(IsGroup, _('Khối'), _('Nhóm dữ liệu')), _('Dung lượng'), _('Lần trước'), _('% tổng'), '', _('Số file'), _('File cũ')],
        [5, 33, 12, 12, 8, 11, 9, 10], [True, False, True, True, True, False, True, True], CW)
    else
      cols := MkCols(['#', IfThen(IsGroup, _('Khối'), _('Nhóm dữ liệu')), _('Dung lượng'), _('% tổng'), '', _('Số file'), _('File cũ'), _('Sửa gần nhất')],
        [5, 34, 12, 8, 12, 9, 10, 12], [True, False, True, True, False, True, True, True], CW);
    Ensure(14);
    TableHead(cols);
    for k := 0 to High(U) do
      with U[k] do
      begin
        if IsRest and not IsGroup then
          nm := _('Phần còn lại (không thuộc nhóm dữ liệu nào)')
        else if Missing then
          nm := UnitLabel(U[k]) + _(' (không tìm thấy)')
        else
        begin
          nm := UnitLabel(U[k]);
          if (not IsGroup) and (Group <> '') then
            nm := nm + ' · ' + Group;
          if Denied > 0 then
            nm := nm + Format(_(' (%s thư mục không đọc được)'), [FmtInt(Denied)]);
          if (not IsGroup) and Net and (NetExcl <> '') then
          begin
            nm := nm + ' *';
            netNote := netNote + IfThen(netNote <> '', '; ') + UnitLabel(U[k]) + ' − ' + NetExcl;
          end;
        end;
        if hasDelta then
          TableRow(cols, [IfThen(IsRest, '', IntToStr(k + 1)), nm, FmtSize(Size),
            IfThen(HasDelta, FmtSizeDelta(Delta), _('mới')), FmtPct(Pct), '', FmtInt(Files), FmtSize(OldSize)], Odd(k), 5, Pct,
            BarC(IsRest, k), TextC(Missing))
        else
          TableRow(cols, [IfThen(IsRest, '', IntToStr(k + 1)), nm, FmtSize(Size), FmtPct(Pct), '', FmtInt(Files),
            FmtSize(OldSize), FmtDateOnly(MTime)], Odd(k), 4, Pct,
            BarC(IsRest, k), TextC(Missing));
      end;
    CurCols := nil;
    if netNote <> '' then
    begin
      Ensure(10);
      Para(_('* Đã trừ dung lượng nhóm con khỏi nhóm cha (mỗi byte chỉ tính một lần): ') + netNote, CMuted);
    end;
  end;

  procedure PdfCombo;
  var
    k: Integer;
    c: TComboData;
    pct: string;
  begin
    c := R.Combo;
    Ensure(34);
    Heading(_('Dung lượng & phân quyền'));
    if c.Skipped then
    begin
      Para(_('Bản xem trước không đọc danh sách quyền – phần này được lập khi xuất báo cáo.'), CMuted);
      Exit;
    end;
    if not c.Has then
    begin
      Para(_('Không đọc được danh sách quyền: ') + c.Err, CWarn);
      Exit;
    end;
    Para(_('Đọc quyền tới ') + IntToStr(c.Depth) + _(' level (chỉ đọc – không thay đổi quyền)') +
      IfThen(c.ProfileName <> '', _(' · hồ sơ phân quyền: ') + c.ProfileName) + ' · ' + FmtInt(c.Accounts) +
      _(' tài khoản (đã mở nhóm)'), CMuted);
    if c.Total > 0 then
      pct := ' (' + FmtPct(c.ExpBroadW * 100.0 / c.Total) + ')'
    else
      pct := '';
    Para(_('Nhóm chung (Everyone…) GHI được: ') + FmtSize(c.ExpBroadW) + pct, IfThen(c.ExpBroadW > 0, CWarn, CText), True);
    Para(_('Nhóm chung đọc được: ') + FmtSize(c.ExpBroadR), CText, True);
    Para(_('Có cấp quyền trực tiếp cho người dùng: ') + FmtSize(c.ExpDirect), CText, True);
    Para(_('Rủi ro cao / tổng phát hiện: ') + FmtInt(c.RisksHigh) + ' / ' + FmtInt(c.RisksTotal),
      IfThen(c.RisksHigh > 0, CWarn, CText), True);
    if Length(c.Units) > 0 then
    begin
      CurTableTitle := _('Theo nhóm dữ liệu – ai ghi được, ai chỉ đọc');
      Ensure(24);
      Para(CurTableTitle, CInk);
      cols := MkCols([_('Nhóm dữ liệu'), _('Dung lượng'), _('% tổng'), _('Ghi'), _('Người ghi được'), _('Đọc'), _('Nhóm chung')],
        [20, 11, 8, 6, 31, 6, 18], [False, True, True, True, False, True, False], CW);
      Ensure(14);
      TableHead(cols);
      for k := 0 to High(c.Units) do
        with c.Units[k] do
          if Found then
            TableRow(cols, [Title, FmtSize(Size), FmtPct(Pct), IntToStr(Writers), WriterNames, IntToStr(Readers - Writers), Broad],
              Odd(k), -1, 0, 0, IfThen(BroadW, CWarn, CText));
      CurCols := nil;
    end;
    CurTableTitle := _('Theo thư mục');
    Ensure(24);
    Para(CurTableTitle, CInk);
    cols := MkCols([_('Thư mục'), _('Dung lượng'), _('% tổng'), _('Đọc'), _('Ghi'), _('Cấp trực tiếp'), _('Nhóm chung'), _('Rủi ro')],
      [34, 12, 8, 6, 6, 8, 18, 8], [False, True, True, True, True, True, False, True], CW);
    Ensure(14);
    TableHead(cols);
    for k := 0 to High(c.Rows) do
      with c.Rows[k] do
        TableRow(cols, [DupeString('   ', Level - 1) + Name + IfThen(Protected, ' ⛔'), IfThen(Found, FmtSize(Size), '–'),
          IfThen(Found, FmtPct(Pct)), IntToStr(Readers), IntToStr(Writers), IfThen(Direct > 0, IntToStr(Direct)), Broad,
          IfThen(RiskHigh + RiskMed > 0, IntToStr(RiskHigh + RiskMed))], Odd(k), -1, 0, 0, IfThen(BroadW, CWarn, CText));
    CurCols := nil;
    Ensure(10);
    Para(_('Đọc / Ghi = số tài khoản (đã mở nhóm, không tính nhóm chung) có quyền hiệu lực. Dung lượng phơi nhiễm tính theo ') +
      _('phần riêng của từng thư mục trong bảng (không cộng trùng); thư mục sâu hơn tính theo thư mục cha gần nhất trong bảng.'), CMuted);
  end;

  procedure PdfCross(const X: TCrossTab);
  var
    r, c: Integer;
    caps: array of string;
    ws: array of Double;
    rights: array of Boolean;
    vals: array of string;
  begin
    if (Length(X.Rows) = 0) or (X.Total = 0) then
      Exit;
    Ensure(34);
    Heading(X.Title);
    CurTableTitle := X.Title;
    SetLength(caps, Length(X.Cols) + 2);
    SetLength(ws, Length(caps));
    SetLength(rights, Length(caps));
    caps[0] := X.RowHead;
    ws[0] := 22;
    rights[0] := False;
    for c := 0 to High(X.Cols) do
    begin
      caps[c + 1] := X.Cols[c];
      ws[c + 1] := 66 / Length(X.Cols);
      rights[c + 1] := True;
    end;
    caps[High(caps)] := _('Tổng');
    ws[High(ws)] := 12;
    rights[High(rights)] := True;
    cols := MkCols(caps, ws, rights, CW);
    Ensure(14);
    TableHead(cols);
    SetLength(vals, Length(caps));
    for r := 0 to High(X.Rows) do
    begin
      vals[0] := X.Rows[r];
      for c := 0 to High(X.Cols) do
        if X.Vals[r][c] = 0 then
          vals[c + 1] := '–'
        else
          vals[c + 1] := FmtSize(X.Vals[r][c]);
      vals[High(vals)] := FmtSize(X.RowTotals[r]);
      TableRow(cols, vals, Odd(r));
    end;
    vals[0] := _('Tổng');
    for c := 0 to High(X.Cols) do
      vals[c + 1] := FmtSize(X.ColTotals[c]);
    vals[High(vals)] := FmtSize(X.Total);
    TableRow(cols, vals, True, -1, 0, 0, CInk);
    CurCols := nil;
  end;

  procedure PdfTreemap;
  var
    i: Integer;
    k, th, y0, bx, by, bw, bh: Double;
    clr: LongWord;
    t: string;
    b: TTmBox;
  begin
    th := CW * TM_H / TM_W;
    Ensure(th + 14);
    Heading(_('Bản đồ dung lượng'));
    k := CW / TM_W;
    y0 := Y;
    for i := 0 to High(R.Tm) do
    begin
      b := R.Tm[i];
      bx := ML + b.X * k;
      by := y0 + b.Y * k;
      bw := b.W * k;
      bh := b.H * k;
      clr := TmLevelColor(b.Depth);
      if b.Kind = tkFiles then
        clr := TmMix(clr, $FFFFFF, 0.35)
      else if b.Kind = tkRest then
        clr := TmMix(clr, $FFFFFF, 0.55);
      Box(bx, by, bw, bh, clr);
      Frame(bx, by, bw, bh, TmMix(clr, $0F172A, 0.28), 0.12);
      if ((b.Kind = tkDir) and not b.Leaf and not b.Head) or (bw < 7) or (bh < 2.8) then
        Continue;
      t := R.TmNames[i] + ' (' + FmtSize(b.Size) + ')';
      if TW(t, fkBody, 6) > bw - 1.2 then
        t := Fit(R.TmNames[i], fkBody, 6, bw - 1.2);
      if t <> '' then
        if TmIsDark(clr) then
          Txt(bx + 0.6, by + 0.4, t, fkBody, 6, $FFFFFF)
        else
          Txt(bx + 0.6, by + 0.4, t, fkBody, 6, CInk);
    end;
    Y := y0 + th + 2;
    Txt(ML, Y, _('Mỗi ô là một thư mục, diện tích tỉ lệ với dung lượng (3 cấp). [N file] = file nằm trực tiếp trong thư mục; ô nhạt = các mục nhỏ gộp lại.'), fkBody, 7, CMuted);
    Y := Y + 6;
  end;

begin
  NewPage;
  Banner;

  // ---- tiêu đề & thông tin ----
  CurK := KHead;
  hd := R.P.Head;
  T0 := R.Info.ScanEnd;
  // số hiệu (trái) · mức độ mật (phải)
  if (Trim(hd.DocNo) <> '') or (Trim(hd.Classif) <> '') then
  begin
    if Trim(hd.DocNo) <> '' then
      Txt(ML, Y, _('Số: ') + Fit(HeadExpand(hd.DocNo, R.RootPath, T0), fkBold, 9, CW - 50), fkBold, 9, CText);
    if Trim(hd.Classif) <> '' then
      TxtR(PW - MR, Y, Trim(hd.Classif), fkBold, 10, $DC2626);
    Y := Y + 7 * KHead;
  end;
  // tiêu đề dài (khổ nhỏ, chữ lớn) → xuống dòng, tối đa 3 dòng
  tl := Wrap(HeadExpand(hd.Title, R.RootPath, T0), fkHeadBold, 17, CW);
  for i := 0 to Min(2, High(tl)) do
  begin
    if (i = 2) and (High(tl) > 2) then
      tl[i] := Fit(tl[i] + ' ' + tl[3], fkHeadBold, 17, CW);
    Txt(ML, Y, tl[i], fkHeadBold, 17, CInk);
    Y := Y + 7.5 * KHead;
  end;
  Y := Y + 1.5 * KHead;
  if Trim(hd.Subtitle) <> '' then
  begin
    Txt(ML, Y, Fit(HeadExpand(hd.Subtitle, R.RootPath, T0), fkBold, 11, CW), fkBold, 11, CText);
    Y := Y + 7 * KHead;
  end;
  CurK := KBody;
  if Trim(hd.Recipient) <> '' then
    Para(_('Kính gửi: ') + HeadExpand(hd.Recipient, R.RootPath, T0), CText);
  meta := _('Ngày báo cáo: ') + HeadDate(hd, R.RootPath, T0) + IfThen(hd.Author <> '', _(' · Người lập: ') + hd.Author);
  Para(meta, CText);
  meta := _('Thư mục: ') + R.RootPath + IfThen(R.ScopeOn, _(' · Phạm vi: ') + Format(_('%d nhóm dữ liệu'), [R.ScopeCount]));
  Para(meta, CText);
  if not hd.HideTech then
  begin
    meta := _('Máy: ') + R.Machine + ' (' + R.OSName + _(') · Thời điểm quét: ') + FmtDate(R.Info.ScanEnd) +
      _(' · Thời gian quét: ') + FmtDuration(R.Info.ScanMs);
    if R.Info.Elevated then
      meta := meta + _(' · Quyền quản trị')
    else
      meta := meta + _(' · Quyền thường');
    Para(meta, CMuted);
    if R.UserName <> '' then
      meta := _('Tài khoản chạy: ') + R.UserName + _(' · Hồ sơ: ') + R.P.Name
    else
      meta := _('Hồ sơ: ') + R.P.Name;
    Para(meta, CMuted);
  end;
  Y := Y + 2;

  // ---- KPI ----
  if R.P.SecSummary then
  begin
    kpis := nil;
    AddKpi(FmtSize(R.TotalSize), _('Tổng dung lượng'));
    if R.P.ShowAlloc then
      AddKpi(FmtSize(R.TotalAlloc), _('Chiếm trên đĩa'));
    AddKpi(FmtInt(R.TotalFiles), _('Số file'));
    AddKpi(FmtInt(R.TotalDirs), _('Số thư mục'));
    if R.DeniedCount > 0 then
      AddKpi(FmtInt(R.DeniedCount), _('Không đọc được'));
    n := Length(kpis);
    kw := (CW - (n - 1) * 3) / n;
    Ensure(18);
    for i := 0 to n - 1 do
    begin
      x := ML + i * (kw + 3);
      Frame(x, Y, kw, 16, CLine, 0.3, 2);
      if (i = n - 1) and (R.DeniedCount > 0) then
        col := CDanger
      else
        col := CInk;
      Txt(x + 3, Y + 2.5, kpis[i][0], fkHeadBold, 13, col);
      Txt(x + 3, Y + 10, kpis[i][1], fkBody, 8, CMuted);
    end;
    Y := Y + 20;
  end;

  // ---- phạm vi báo cáo (chỉ các nhóm dữ liệu) + dòng đối chiếu ----
  if R.ScopeOn then
  begin
    Heading(_('Phạm vi báo cáo'));
    Para(Format(_('Báo cáo chỉ gồm %d nhóm dữ liệu đã ánh xạ: %s, %s file (%s dữ liệu đã quét).'),
      [R.ScopeCount, FmtSize(R.TotalSize), FmtInt(R.TotalFiles), FmtPct(R.ScopePct, 0)]), CText);
    if (R.OutSize > 0) or (R.OutFiles > 0) then
      Para(Format(_('Ngoài phạm vi báo cáo: %s, %s file – không phân tích trong báo cáo này.'),
        [FmtSize(R.OutSize), FmtInt(R.OutFiles)]), CMuted);
    if not hd.HideTech then
    begin
      CurTableTitle := _('Phạm vi báo cáo');
      cols := MkCols([_('Nhóm dữ liệu'), _('Thư mục'), _('Dung lượng')], [34, 50, 16], [False, False, True], CW);
      Ensure(14);
      TableHead(cols);
      n := 0;
      for i := 0 to High(R.Units) do
        with R.Units[i] do
          if not IsRest then
          begin
            if Missing then
              TableRow(cols, [UnitLabel(R.Units[i]), Name + _(' (không tìm thấy)'), '–'], Odd(n), -1, 0, 0, CDanger)
            else
              TableRow(cols, [UnitLabel(R.Units[i]), '.' + PathDelim + Name, FmtSize(Size)], Odd(n));
            Inc(n);
          end;
      CurCols := nil;
    end;
  end;

  // ---- ổ đĩa ----
  if R.P.SecDrive and R.HasDrive and (R.DriveTotal > 0) then
  begin
    Heading(_('Ổ đĩa ') + R.DriveRoot);
    used := R.DriveUsedPct;
    if used >= R.P.WarnUsedPct then
      col := CDanger
    else if used >= R.P.WarnUsedPct - 10 then
      col := CWarn
    else
      col := CPrimary;
    Ensure(16);
    Box(ML, Y, CW - 18, 4, CLine, 2);
    Box(ML, Y, (CW - 18) * EnsureRange(used, 0, 100) / 100, 4, col, 2);
    TxtR(PW - MR, Y - 0.8, FmtPct(used, 0), fkHeadBold, 11, col);
    Y := Y + 7;
    Para(Format(IfThen(R.ScopeOn, _('Dung lượng ổ %s · Đã dùng %s · Còn trống %s · Phạm vi báo cáo chiếm %s dung lượng ổ'),
      _('Dung lượng ổ %s · Đã dùng %s · Còn trống %s · Thư mục này chiếm %s dung lượng ổ')),
      [FmtSize(R.DriveTotal), FmtSize(R.DriveTotal - R.DriveFree), FmtSize(R.DriveFree),
      FmtPct(R.TotalAlloc * 100.0 / R.DriveTotal, 1)]), CMuted);
  end;

  // ---- nhận xét ----
  if R.P.SecAdvice and (R.Advice.Count > 0) then
  begin
    Heading(_('Nhận xét & khuyến nghị'));
    for i := 0 to R.Advice.Count - 1 do
    begin
      s := R.Advice[i];
      if R.Advice.Objects[i] <> nil then
        Para(s, $B45309, True)
      else
        Para(s, CText, True);
    end;
  end;

  // ---- so sánh với lần quét trước ----
  if R.P.SecCompare and R.CmpHas then
  begin
    Heading(_('So sánh với lần quét trước'));
    s := Format(_('Lần trước %s: %s, nay %s (%s)'), [FmtDate(R.CmpTime), FmtSize(R.CmpSize), FmtSize(R.TotalSize),
      FmtSizeDelta(R.TotalSize - R.CmpSize)]);
    if R.CmpFiles >= 0 then
      s := s + Format(_(' · file: trước %s, nay %s'), [FmtInt(R.CmpFiles), FmtInt(R.TotalFiles)]);
    if R.CmpDirs >= 0 then
      s := s + Format(_(' · thư mục: trước %s, nay %s'), [FmtInt(R.CmpDirs), FmtInt(R.TotalDirs)]);
    Para(s, CText);
    if Length(R.CmpRows) > 0 then
    begin
      CurTableTitle := _('So sánh với lần quét trước');
      cols := MkCols([_('Thư mục (tới cấp 3)'), _('Trước'), _('Nay'), _('Thay đổi'), ''], [50, 14, 14, 14, 8],
        [False, True, True, True, False], CW);
      Ensure(14);
      TableHead(cols);
      for i := 0 to High(R.CmpRows) do
        with R.CmpRows[i] do
        begin
          case Status of
            csNew: s := _('mới');
            csRemoved: s := _('đã xoá');
          else
            s := '';
          end;
          if After >= Before then
            TableRow(cols, [Name, FmtSize(Before), FmtSize(After), FmtSizeDelta(After - Before), s], Odd(i), -1, 0, 0, CWarn)
          else
            TableRow(cols, [Name, FmtSize(Before), FmtSize(After), FmtSizeDelta(After - Before), s], Odd(i), -1, 0, 0, CGreen);
        end;
      CurCols := nil;
    end;
  end;

  // ---- xu hướng dung lượng ----
  if R.P.SecTrend and R.Trend.Has then
  begin
    Heading(_('Xu hướng dung lượng'));
    Para(TrendSummary(R.Trend), CText);
    s := TrendForecastText(R.Trend);
    if s <> '' then
    begin
      if (R.Trend.DaysToFull >= 0) and (R.Trend.DaysToFull < TREND_WARN_DAYS) then
        Para(s, $B45309, True)
      else
        Para(s, CText);
    end;
    if Length(R.Trend.Units) > 0 then
    begin
      CurTableTitle := _('Xu hướng dung lượng');
      cols := MkCols([_('Nhóm dữ liệu'), _('Lần đầu'), _('Nay'), _('Thay đổi'), _('Tốc độ')], [40, 14, 14, 14, 18],
        [False, True, True, True, True], CW);
      Ensure(14);
      TableHead(cols);
      for i := 0 to High(R.Trend.Units) do
        with R.Trend.Units[i] do
        begin
          if PerDay <> 0 then
            s := TrendRateText(PerDay)
          else
            s := '–';
          TableRow(cols, [Name, FmtSize(First), FmtSize(Last), FmtSizeDelta(Last - First), s], Odd(i), -1, 0, 0,
            IfThen(Last >= First, CWarn, CGreen));
        end;
      CurCols := nil;
    end;
  end;

  // ---- dung lượng theo chủ sở hữu ----
  if R.P.SecOwners and R.OwnersPending then
  begin
    Heading(_('Dung lượng theo chủ sở hữu'));
    Para(_('Xem trước: phần này được tính khi xuất báo cáo (đọc chủ sở hữu từng file – có thể lâu với thư mục lớn).'), CMuted);
  end;
  if R.P.SecOwners and R.Owners.Has then
  begin
    Heading(_('Dung lượng theo chủ sở hữu'));
    Para(Format(_('Đọc chủ sở hữu %s file trong %s'), [FmtInt(R.Owners.Checked), FmtDuration(R.Owners.ElapsedMs)]) +
      IfThen(R.Owners.Failed > 0, Format(_(' · %s file không đọc được'), [FmtInt(R.Owners.Failed)]), ''), CText);
    CurTableTitle := _('Dung lượng theo chủ sở hữu');
    cols := MkCols([_('Chủ sở hữu'), _('Số file'), _('Dung lượng'), _('% tổng'), ''], [46, 12, 14, 12, 16],
      [False, True, True, True, False], CW);
    Ensure(14);
    TableHead(cols);
    for i := 0 to High(R.Owners.Rows) do
      with R.Owners.Rows[i] do
      begin
        if Orphan then
          s := _('tài khoản đã xoá')
        else
          s := '';
        TableRow(cols, [Account, FmtInt(Files), FmtSize(Size), FmtPct(IfThen(R.Owners.TotalSize > 0,
          Size * 100.0 / R.Owners.TotalSize, 0.0)), s], Odd(i), -1, 0, 0, IfThen(Orphan, CWarn, CText));
      end;
    CurCols := nil;
  end;

  // ---- danh mục SHA-256 ----
  if R.Manifest.Has then
  begin
    Heading(_('Danh mục SHA-256'));
    Para(Format(_('%s file · %s · đọc trong %s'), [FmtInt(R.Manifest.Count), FmtSize(R.Manifest.Bytes),
      FmtDuration(R.Manifest.ElapsedMs)]) + IfThen(R.Manifest.Failed > 0, ' · ' + Format(_('%s file không đọc được'),
      [FmtInt(R.Manifest.Failed)]), ''), CText);
    if R.Manifest.Partial then
      Para(_('Đã dừng giữa chừng – danh mục chưa đủ mọi file.'), CWarn, True);
    Para(_('Danh mục: ') + ExtractFileName(R.Manifest.CsvFile) + ' · ' + ExtractFileName(R.Manifest.SumFile), CText);
    Para(_('Mã niêm phong (SHA-256 của file .sha256): ') + R.Manifest.SumDigest, CText);
    Para(_('Kiểm tra lại sau này: tFolderAudit › Công cụ › So sánh thư mục › So với danh mục, hoặc lệnh sha256sum -c. Mã niêm phong khác đi nghĩa là file danh mục đã bị sửa.'), CMuted);
  end;

  // ---- theo khối & nhóm dữ liệu ----
  if R.P.SecUnits and (Length(R.UnitGroups) > 0) then
    PdfUnits(R.UnitGroups, Format(_('Theo khối (%d)'), [Length(R.UnitGroups)]), True);
  if R.P.SecUnits and (Length(R.Units) > 0) then
    PdfUnits(R.Units, Format(_('Theo nhóm dữ liệu (%d)'), [Length(R.Units)]), False);

  // ---- phân tích nhiều chiều ----
  if R.P.SecCross then
  begin
    PdfCross(R.CrossCats);
    PdfCross(R.CrossAges);
  end;

  // ---- dung lượng × phân quyền ----
  if R.P.SecPerm then
    PdfCombo;

  // ---- bản đồ dung lượng ----
  if R.P.SecTreemap and (Length(R.Tm) > 1) then
    PdfTreemap;

  // ---- cây thư mục ----
  if R.P.SecTree and (Length(R.Tree) > 0) then
  begin
    Heading(Format(_('Cây thư mục (%d cấp, từ %s%% tổng trở lên)'), [R.P.TreeDepth, FormatFloat('0.##', R.P.TreeMinPct, NumFmt)]));
    CurTableTitle := _('Cây thư mục');
    if R.P.ShowAlloc then
      cols := MkCols([_('Thư mục'), _('Dung lượng'), _('Trên đĩa'), _('% tổng'), '', _('Số file'), _('Sửa gần nhất')],
        [40, 13, 13, 9, 13, 11, 13], [False, True, True, True, False, True, True], CW)
    else
      cols := MkCols([_('Thư mục'), _('Dung lượng'), _('% tổng'), '', _('Số file'), _('Số thư mục'), _('Sửa gần nhất')],
        [42, 13, 9, 14, 11, 10, 13], [False, True, True, False, True, True, True], CW);
    Ensure(14);
    TableHead(cols);
    for i := 0 to High(R.Tree) do
      with R.Tree[i] do
      begin
        s := StringOfChar(' ', Depth * 3);
        if Depth > 0 then
          s := s + '› ';
        s := s + Name;
        if Denied then
          s := s + _(' (không đọc được)');
        if R.P.ShowAlloc then
          TableRow(cols, [s, FmtSize(Size), FmtSize(Alloc), FmtPct(PctRoot), '', FmtInt(Files), FmtDateOnly(MTime)],
            Odd(i), 4, PctRoot, PdfPalette[Min(Depth, 3)], RowClr(Denied, Depth))
        else
          TableRow(cols, [s, FmtSize(Size), FmtPct(PctRoot), '', FmtInt(Files), FmtInt(Dirs), FmtDateOnly(MTime)],
            Odd(i), 3, PctRoot, PdfPalette[Min(Depth, 3)], RowClr(Denied, Depth));
      end;
    CurCols := nil;
  end;

  // ---- loại file ----
  if R.P.SecTypes and (Length(R.Cats) > 0) then
  begin
    Heading(_('Theo nhóm file'));
    // thanh xếp chồng tỷ trọng
    Ensure(10);
    x := ML;
    for i := 0 to Min(High(R.Cats), 9) do
    begin
      w := CW * R.Cats[i].Pct / 100;
      Box(x, Y, w, 5, PdfPalette[i]);
      x := x + w;
    end;
    if x < ML + CW then
      Box(x, Y, ML + CW - x, 5, $CBD5E1);
    Y := Y + 8;
    CurTableTitle := _('Theo nhóm file');
    cols := MkCols([_('@cat|Nhóm'), _('Số file'), _('Dung lượng'), _('Tỷ trọng'), ''], [30, 14, 16, 12, 28],
      [False, True, True, True, False], CW);
    TableHead(cols);
    for i := 0 to Min(High(R.Cats), 9) do
      TableRow(cols, [R.Cats[i].Caption, FmtInt(R.Cats[i].Count), FmtSize(R.Cats[i].Size),
        FmtPct(R.Cats[i].Pct), ''], Odd(i), 4, R.Cats[i].Pct, PdfPalette[i]);
    Heading(_('Đuôi file chiếm nhiều nhất'));
    CurTableTitle := _('Đuôi file');
    cols := MkCols([_('Đuôi'), _('@cat|Nhóm'), _('Số file'), _('Dung lượng'), _('Tỷ trọng'), ''], [16, 22, 14, 16, 12, 22],
      [False, False, True, True, True, False], CW);
    TableHead(cols);
    for i := 0 to Min(High(R.Types), Max(1, R.P.TopTypes) - 1) do
      TableRow(cols, [R.Types[i].Caption, R.Types[i].Category, FmtInt(R.Types[i].Count), FmtSize(R.Types[i].Size),
        FmtPct(R.Types[i].Pct), ''], Odd(i), 5, R.Types[i].Pct, CPrimary);
    CurCols := nil;
  end;

  // ---- tuổi file ----
  if R.P.SecAge and (Length(R.Ages) > 0) then
  begin
    Heading(_('Theo tuổi file (lần sửa cuối)'));
    CurTableTitle := _('Theo tuổi file');
    cols := MkCols([_('Khoảng thời gian'), _('Số file'), _('Dung lượng'), _('Tỷ trọng'), ''], [26, 14, 16, 12, 32],
      [False, True, True, True, False], CW);
    TableHead(cols);
    for i := 0 to High(R.Ages) do
      TableRow(cols, [R.Ages[i].Caption, FmtInt(R.Ages[i].Count), FmtSize(R.Ages[i].Size), FmtPct(R.Ages[i].Pct), ''],
        Odd(i), 4, R.Ages[i].Pct, AgeClr(i));
    CurCols := nil;
  end;

  // ---- thư mục chứa nhiều dữ liệu ----
  if R.P.SecTopDirs and (Length(R.TopDirs) > 0) then
  begin
    Heading(Format(_('%d thư mục chứa nhiều dữ liệu nhất (file trực tiếp)'), [Length(R.TopDirs)]));
    CurTableTitle := _('Thư mục chứa nhiều dữ liệu');
    cols := MkCols(['#', _('Đường dẫn'), _('Dung lượng'), _('Số file'), _('Tỷ trọng'), _('Sửa gần nhất')], [5, 55, 13, 9, 9, 13],
      [True, False, True, True, True, True], CW);
    TableHead(cols);
    for i := 0 to High(R.TopDirs) do
      TableRow(cols, [IntToStr(i + 1), R.RelPath(R.TopDirs[i].Path), FmtSize(R.TopDirs[i].Size), FmtInt(R.TopDirs[i].Files),
        FmtPct(R.TopDirs[i].PctRoot), FmtDateOnly(R.TopDirs[i].MTime)], Odd(i));
    CurCols := nil;
  end;

  // ---- file lớn nhất ----
  if R.P.SecTopFiles and (Length(R.TopFiles) > 0) then
  begin
    Heading(Format(_('%d file lớn nhất'), [Length(R.TopFiles)]));
    CurTableTitle := _('File lớn nhất');
    cols := MkCols(['#', _('Tên file'), _('Thư mục'), _('Dung lượng'), _('Sửa lần cuối')], [5, 38, 36, 12, 13],
      [True, False, False, True, True], CW);
    TableHead(cols);
    for i := 0 to High(R.TopFiles) do
      TableRow(cols, [IntToStr(i + 1), R.TopFiles[i].Name, R.RelPath(R.TopFiles[i].Dir), FmtSize(R.TopFiles[i].Size),
        FmtDateOnly(R.TopFiles[i].MTime)], Odd(i));
    CurCols := nil;
  end;

  // ---- không đọc được ----
  if R.P.SecDenied and (R.Denied.Count > 0) then
  begin
    Heading(Format(_('Thư mục không đọc được (%s)'), [FmtInt(R.DeniedCount)]));
    CurTableTitle := _('Thư mục không đọc được');
    cols := MkCols([_('Đường dẫn'), _('Lý do')], [72, 28], [False, False], CW);
    TableHead(cols);
    for i := 0 to R.Denied.Count - 1 do
    begin
      s := R.Denied[i];
      j := Pos(#9, s);
      TableRow(cols, [Copy(s, 1, j - 1), Copy(s, j + 1, MaxInt)], Odd(i), -1, 0, 0, CDanger);
    end;
    CurCols := nil;
  end;

  if Trim(R.P.Notes) <> '' then
  begin
    Heading(_('Ghi chú'));
    for s in R.P.Notes.Split([#10]) do
      Para(Trim(s), CText);
  end;

end;

procedure TPdfOut.Save(const FileName: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(FileName, fmCreate);
  try
    Doc.SaveToStream(fs);
  finally
    fs.Free;
  end;
end;

procedure WritePdfReport(R: TReport; const FileName: string);
var
  o: TPdfOut;
begin
  o := TPdfOut.Create(R);
  try
    o.Build;
    o.Save(FileName);
  finally
    o.Free;
  end;
end;

procedure WritePdfReportBook(Main: TReport; const Parts: array of TReport; const FileName: string);
var
  o: TPdfOut;
  i: Integer;
begin
  o := TPdfOut.Create(Main);
  try
    SetLength(o.Parts, Length(Parts));
    for i := 0 to High(Parts) do
      o.Parts[i] := Parts[i];
    o.Build;
    o.Save(FileName);
  finally
    o.Free;
  end;
end;

function BuildPdfPreviewBook(Main: TReport; const Parts: array of TReport): TPdfPreview;
var
  o: TPdfOut;
  i: Integer;
begin
  Result := TPdfPreview.Create;
  try
    o := TPdfOut.Create(Main, Result);
    try
      SetLength(o.Parts, Length(Parts));
      for i := 0 to High(Parts) do
        o.Parts[i] := Parts[i];
      o.Build;
    finally
      o.Free;
    end;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

function BuildPdfPreview(R: TReport): TPdfPreview;
var
  o: TPdfOut;
begin
  Result := TPdfPreview.Create;
  try
    o := TPdfOut.Create(R, Result);
    try
      o.Build;
    finally
      o.Free;
    end;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure WritePdfTable(T: TViewTable; P: TReportProfile; const FileName: string);
var
  r: TReport;
  o: TPdfOut;
  cols: TCols;
  ws: array of Double;
  cells: array of string;
  i, j, tot: Integer;
  tl: TStringArray;
begin
  r := TReport.Create;
  try
    r.P.Assign(P);
    r.RootPath := T.RootPath;
    r.Generated := Now;
    r.Info.ScanEnd := Now;
    // bảng rộng (nhiều cột) → khổ ngang
    tot := 0;
    for j := 0 to High(T.Widths) do
      Inc(tot, T.Widths[j]);
    if (Length(T.Caps) > 5) or (tot > 900) then
      r.P.Landscape := True;
    o := TPdfOut.Create(r);
    try
      o.NewPage;
      o.Banner;
      o.CurK := o.KHead;
      tl := o.Wrap(T.Title, fkHeadBold, 17, o.CW);
      for i := 0 to Min(1, High(tl)) do
      begin
        o.Txt(o.ML, o.Y, tl[i], fkHeadBold, 17, CInk);
        o.Y := o.Y + 7.5 * o.KHead;
      end;
      o.Y := o.Y + 1.5 * o.KHead;
      o.CurK := o.KBody;
      for i := 0 to T.Notes.Count - 1 do
        o.Para(T.Notes[i], CMuted);
      o.Y := o.Y + 2;
      SetLength(ws, Length(T.Caps));
      for j := 0 to High(ws) do
        ws[j] := Max(20, T.Widths[j]);
      cols := MkCols(T.Caps, ws, T.Rights, o.CW);
      o.CurTableTitle := T.Title;
      o.TableHead(cols);
      SetLength(cells, Length(T.Caps));
      for i := 0 to T.RowCount - 1 do
      begin
        for j := 0 to High(cells) do
          if j <= High(T.Rows[i]) then
            cells[j] := T.Rows[i][j]
          else
            cells[j] := '';
        if T.Tree and (Length(cells) > 0) and (T.Depth[i] > 0) then
          cells[0] := StringOfChar(' ', 3 * T.Depth[i]) + cells[0];
        o.TableRow(cols, cells, Odd(i), -1, 0, 0, CText);
      end;
      o.CurCols := nil;
      o.CurTableTitle := '';
      o.Y := o.Y + 3;
      o.Para(Format(_('%s dòng'), [FmtInt(T.RowCount)]), CMuted);
      o.Footers;
      o.Save(FileName);
    finally
      o.Free;
    end;
  finally
    r.Free;
  end;
end;

end.
