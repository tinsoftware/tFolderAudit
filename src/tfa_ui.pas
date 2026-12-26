{ tFolderAudit – tiện ích giao diện: màu thương hiệu, co giãn theo DPI, phông nhúng (Chakra Petch + Exo 2),
  biểu tượng Lucide (PNG nhúng), nút / thanh đầu / thanh dung lượng vẽ theo nhận diện tinsoftware. }
unit tfa_ui;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, ExtCtrls, ImgList, Forms, LCLType, LCLIntf, Types, LazUTF8;

type
  TBtnKind = (bkPrimary, bkLight, bkDark, bkGhost, bkWarn, bkOk, bkErr);

  { TTfaButton }

  TTfaButton = class(TCustomControl)
  private
    FKind: TBtnKind;
    FIcon: string;
    FHover, FDown: Boolean;
    FUpper: Boolean;
    FIconOnly: Boolean;
    procedure SetKind(AValue: TBtnKind);
    procedure SetIcon(const AValue: string);
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure TextChanged; override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure FitWidth;
    property Kind: TBtnKind read FKind write SetKind;
    property Icon: string read FIcon write SetIcon;
    property Upper: Boolean read FUpper write FUpper;
    property IconOnly: Boolean read FIconOnly write FIconOnly;
    property Caption;
    property OnClick;
    property Hint;
    property ShowHint;
  end;

  { TTfaHeader – thanh đầu nền tối: logo + "tFolderAudit" (t vàng, phần còn lại xanh) }

  TTfaHeader = class(TCustomControl)
  private
    FSub: string;
    FLogoW: Integer;           // bề rộng vùng logo + tên + câu giới thiệu (tính lúc vẽ)
    FOnLogoClick: TNotifyEvent;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    property SubTitle: string read FSub write FSub;
    { tGKIT mục 5: bấm logo / tên app (góc trái) = mở Giới thiệu }
    property OnLogoClick: TNotifyEvent read FOnLogoClick write FOnLogoClick;
    property LogoWidth: Integer read FLogoW;
    property Hint;
    property ShowHint;
  end;

  { TTfaUsageBar – thanh dung lượng ổ đĩa }

  TTfaUsageBar = class(TCustomControl)
  private
    FPct: Double;
    FWarn: Integer;
    FText: string;
    FHasData: Boolean;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetData(APct: Double; const AText: string; AWarn: Integer);
    procedure ClearData(const AText: string);
  end;

  { TTfaCrumbs – đường dẫn dạng "breadcrumb": C:\ › Thư mục › Con – bấm một đoạn để nhảy tới }

  TCrumbClick = procedure(Index: Integer) of object;

  TTfaCrumbs = class(TCustomControl)
  private
    FItems: TStringArray;
    FRects: array of TRect;
    FFirst: Integer;      // đoạn đầu tiên được vẽ (bỏ bớt đoạn đầu khi hẹp)
    FHot: Integer;
    FOnClick: TCrumbClick;
    procedure Measure;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetItems(const A: TStringArray);
    property OnSegClick: TCrumbClick read FOnClick write FOnClick;
  end;

function S(V: Integer): Integer;
function FS(Pt: Integer): Integer;
function HexToColor(const Hex: string): TColor;
function IconRes(const Name: string; C: Char; Px: Integer): string;
function LoadIcon(const Name: string; C: Char; Px: Integer): TPortableNetworkGraphic;
procedure DrawIcon(Cv: TCanvas; const Name: string; C: Char; X, Y, Px: Integer);
function AddIconToList(IL: TCustomImageList; const Name: string; C: Char): Integer;
function MakeImageList(AOwner: TComponent; Px: Integer): TImageList;
procedure RegisterBrandFonts;
function BrandFontsOk: Boolean;
function UIFontBody: string;
function UIFontHead: string;

const
  UI_ZOOMS: array[0..6] of Integer = (90, 100, 110, 120, 135, 150, 175);
  UI_ZOOM_DEFAULT = 110;
  UI_FONT_PLUS = 1;

var
  UiZoom: Integer = UI_ZOOM_DEFAULT;   // cỡ chữ & giao diện (%) – đặt trước khi dựng cửa sổ
  ClrNavy, ClrNavy2, ClrInk, ClrText, ClrMuted, ClrLine, ClrSoft, ClrPrimary, ClrWarn, ClrDanger, ClrOk,
  ClrTDark, ClrBlue, ClrBg, ClrAccentFile: TColor;


var
  UiSizeColors: Boolean = True; // Hiển thị › Tô màu dung lượng theo đơn vị

{ màu chữ theo đơn vị ở cuối chuỗi dung lượng: TB/PB đỏ đậm · GB đỏ · MB cam · KB xám · B nhạt }
function SizeUnitColor(const Txt: string; out C: TColor): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Math, tfa_brand, tfa_assets, tfa_i18n;

var
  GFontsOk: Boolean = False;
  GIconCache: TStringList = nil;
  GLogo: TPortableNetworkGraphic = nil;   // logo thanh đầu – giải mã PNG một lần
  GLogoTried: Boolean = False;

function S(V: Integer): Integer;
begin
  Result := MulDiv(V, Screen.PixelsPerInch * UiZoom, 9600);
end;

function FS(Pt: Integer): Integer;
begin
  // UI_FONT_PLUS: chữ mặc định lớn hơn 1 pt so với thiết kế gốc (dễ đọc hơn) – rồi nhân tỉ lệ cỡ chữ & giao diện
  Result := Max(6, Round((Pt + UI_FONT_PLUS) * UiZoom / 100));
end;

function HexToColor(const Hex: string): TColor;
var
  h: string;
  v: LongInt;
begin
  h := Hex;
  if (h <> '') and (h[1] = '#') then
    Delete(h, 1, 1);
  v := StrToIntDef('$' + h, 0);
  Result := RGBToColor((v shr 16) and $FF, (v shr 8) and $FF, v and $FF);
end;

function BestSize(Px: Integer): Integer;
const
  Sizes: array[0..4] of Integer = (16, 20, 24, 32, 40);
var
  i: Integer;
begin
  for i := 0 to High(Sizes) do
    if Sizes[i] >= Px then
      Exit(Sizes[i]);
  Result := 40;
end;

function IconRes(const Name: string; C: Char; Px: Integer): string;
begin
  Result := 'I_' + UpperCase(StringReplace(Name, '-', '_', [rfReplaceAll])) + '_' + UpCase(C) + '_' +
    IntToStr(BestSize(Px));
end;

function LoadIcon(const Name: string; C: Char; Px: Integer): TPortableNetworkGraphic;
var
  key: string;
  i: Integer;
  rs: TStream;
begin
  Result := nil;
  key := IconRes(Name, C, Px);
  if GIconCache = nil then
  begin
    GIconCache := TStringList.Create;
    GIconCache.Sorted := True;
    GIconCache.OwnsObjects := True;
  end;
  i := GIconCache.IndexOf(key);
  if i >= 0 then
    Exit(TPortableNetworkGraphic(GIconCache.Objects[i]));
  rs := ResStream(key);
  if rs = nil then
    Exit;
  try
    Result := TPortableNetworkGraphic.Create;
    try
      Result.LoadFromStream(rs);
    except
      FreeAndNil(Result);
    end;
  finally
    rs.Free;
  end;
  if Result <> nil then
    GIconCache.AddObject(key, Result);
end;

procedure DrawIcon(Cv: TCanvas; const Name: string; C: Char; X, Y, Px: Integer);
var
  png: TPortableNetworkGraphic;
begin
  png := LoadIcon(Name, C, Px);
  if png = nil then
    Exit;
  if png.Width = Px then
    Cv.Draw(X, Y, png)
  else
    Cv.StretchDraw(Types.Rect(X, Y, X + Px, Y + Px), png);
end;

function AddIconToList(IL: TCustomImageList; const Name: string; C: Char): Integer;
var
  png: TPortableNetworkGraphic;
  bmp: Graphics.TBitmap;
begin
  Result := -1;
  png := LoadIcon(Name, C, IL.Width);
  if png = nil then
    Exit;
  if png.Width = IL.Width then
    Result := IL.Add(png, nil)
  else
  begin
    bmp := Graphics.TBitmap.Create;
    try
      bmp.PixelFormat := pf32bit;
      bmp.SetSize(IL.Width, IL.Height);
      bmp.Transparent := True;
      bmp.Canvas.Brush.Color := clFuchsia;
      bmp.Canvas.FillRect(0, 0, IL.Width, IL.Height);
      bmp.Canvas.StretchDraw(Types.Rect(0, 0, IL.Width, IL.Height), png);
      Result := IL.AddMasked(bmp, clFuchsia);
    finally
      bmp.Free;
    end;
  end;
end;

function MakeImageList(AOwner: TComponent; Px: Integer): TImageList;
begin
  Result := TImageList.Create(AOwner);
  Result.Width := BestSize(Px);
  Result.Height := BestSize(Px);
end;

procedure RegisterBrandFonts;
{$IFDEF WINDOWS}
type
  TAddFontMemResourceEx = function(pbFont: Pointer; cbFont: DWORD; pdv: Pointer; pcFonts: PDWORD): THandle; stdcall;
const
  Names: array[0..3] of string = (ResFontBody, ResFontBodyBold, ResFontHead, ResFontHeadBold);
var
  i: Integer;
  hr: HRSRC;
  hg: HGLOBAL;
  p: Pointer;
  sz, cnt: DWORD;
  f: TAddFontMemResourceEx;
  ok: Integer;
begin
  Pointer(f) := GetProcAddress(GetModuleHandle('gdi32.dll'), 'AddFontMemResourceEx');
  if f = nil then
    Exit;
  ok := 0;
  for i := 0 to High(Names) do
  begin
    hr := FindResource(HInstance, PChar(Names[i]), PChar(10));
    if hr = 0 then
      Continue;
    hg := LoadResource(HInstance, hr);
    p := LockResource(hg);
    sz := SizeofResource(HInstance, hr);
    cnt := 0;
    if (p <> nil) and (f(p, sz, nil, @cnt) <> 0) and (cnt > 0) then
      Inc(ok);
  end;
  GFontsOk := ok = Length(Names);
end;
{$ELSE}
begin
  GFontsOk := (Screen.Fonts.IndexOf(FontBody) >= 0) and (Screen.Fonts.IndexOf(FontHead) >= 0);
end;
{$ENDIF}

function BrandFontsOk: Boolean;
begin
  Result := GFontsOk;
end;

function UIFontBody: string;
begin
  if GFontsOk then
    {$IFDEF LCLGTK2}
    Result := FontBody + ',' // Pango đọc "Exo 2" thành phông "Exo" cỡ 2 – thêm dấu phẩy để giữ nguyên tên
    {$ELSE}
    Result := FontBody
    {$ENDIF}
  else
    Result := 'default';
end;

function UIFontHead: string;
begin
  if GFontsOk then
    Result := FontHead
  else
    Result := 'default';
end;

{ TTfaButton }

constructor TTfaButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csClickEvents, csCaptureMouse] - [csDoubleClicks];
  FKind := bkLight;
  Height := S(34);
  Width := S(100);
  TabStop := False;
  Cursor := crHandPoint;
  DoubleBuffered := True;
end;

procedure TTfaButton.SetKind(AValue: TBtnKind);
begin
  FKind := AValue;
  Invalidate;
end;

procedure TTfaButton.SetIcon(const AValue: string);
begin
  FIcon := AValue;
  Invalidate;
end;

procedure TTfaButton.TextChanged;
begin
  inherited TextChanged;
  Invalidate;
end;

procedure TTfaButton.EnabledChanged;
begin
  inherited EnabledChanged;
  Invalidate;
end;

procedure TTfaButton.MouseEnter;
begin
  inherited MouseEnter;
  FHover := True;
  Invalidate;
end;

procedure TTfaButton.MouseLeave;
begin
  inherited MouseLeave;
  FHover := False;
  FDown := False;
  Invalidate;
end;

procedure TTfaButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then
  begin
    FDown := True;
    Invalidate;
  end;
end;

procedure TTfaButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDown := False;
  Invalidate;
  inherited MouseUp(Button, Shift, X, Y);
end;

{ viết HOA có dấu tiếng Việt: UTF8UpperCase chưa đổi khối U+1EA0–U+1EF9 (ạ ả ấ … ỹ – chữ thường là mã lẻ) }
function VnUpper(const S: string): string;
var
  u: UnicodeString;
  i: Integer;
begin
  u := UTF8Decode(UTF8UpperCase(S));
  for i := 1 to Length(u) do
    if (Ord(u[i]) >= $1EA1) and (Ord(u[i]) <= $1EF9) and Odd(Ord(u[i])) then
      u[i] := WideChar(Ord(u[i]) - 1);
  Result := UTF8Encode(u);
end;

function BtnText(B: TTfaButton): string;
begin
  if B.Upper then
    Result := VnUpper(B.Caption)
  else
    Result := B.Caption;
end;

procedure SetBtnFont(B: TTfaButton; Cv: TCanvas);
begin
  if B.Kind = bkPrimary then
  begin
    Cv.Font.Name := UIFontHead;
    Cv.Font.Style := [fsBold];
  end
  else
  begin
    Cv.Font.Name := UIFontBody;
    Cv.Font.Style := [];
    if B.Kind in [bkWarn, bkOk, bkErr, bkGhost] then
      Cv.Font.Style := [fsBold];
  end;
  Cv.Font.Size := FS(9);
end;

procedure TTfaButton.FitWidth;
var
  w, ip: Integer;
begin
  Canvas.Font.Assign(Font);
  SetBtnFont(Self, Canvas);
  ip := S(18);
  if FIconOnly then
    Width := Height
  else
  begin
    w := Canvas.TextWidth(BtnText(Self)) + S(28);
    if FIcon <> '' then
      w := w + ip + S(8);
    Width := w;
  end;
end;

procedure TTfaButton.Paint;
var
  bg, fg, br: TColor;
  ic: Char;
  r: TRect;
  txt: string;
  ip, tw, x, y: Integer;
begin
  r := ClientRect;
  case FKind of
    bkPrimary: begin bg := ClrPrimary; fg := clWhite; br := bg; ic := 'W'; end;
    bkDark: begin bg := ClrNavy2; fg := clWhite; br := HexToColor('#334155'); ic := 'W'; end;
    bkGhost: begin bg := ClrNavy2; fg := HexToColor('#E2E8F0'); br := HexToColor('#475569'); ic := 'W'; end;
    bkWarn: begin bg := HexToColor('#B45309'); fg := clWhite; br := bg; ic := 'W'; end;
    bkOk: begin bg := HexToColor('#166534'); fg := clWhite; br := bg; ic := 'W'; end;
    bkErr: begin bg := HexToColor('#B91C1C'); fg := clWhite; br := bg; ic := 'W'; end;
  else
    begin bg := clWhite; fg := ClrText; br := HexToColor('#CBD5E1'); ic := 'D'; end;
  end;
  if not Enabled then
  begin
    if FKind = bkLight then
    begin
      bg := ClrSoft;
      fg := HexToColor('#94A3B8');
    end
    else
    begin
      bg := HexToColor('#94A3B8');
      br := bg;
    end;
  end
  else if FDown then
  begin
    if FKind = bkLight then bg := HexToColor('#E2E8F0')
    else bg := HexToColor('#1E3A8A');
  end
  else if FHover then
  begin
    case FKind of
      bkPrimary: bg := HexToColor('#1D4ED8');
      bkLight: begin bg := HexToColor('#F1F5F9'); br := HexToColor('#94A3B8'); end;
      bkDark, bkGhost: bg := HexToColor('#334155');
      bkWarn: bg := HexToColor('#92400E');
      bkOk: bg := HexToColor('#14532D');
      bkErr: bg := HexToColor('#991B1B');
    end;
  end;
  // nền cha (bo góc)
  Canvas.Brush.Color := Parent.Color;
  if Parent is TTfaHeader then
    Canvas.Brush.Color := ClrNavy;
  Canvas.FillRect(r);
  Canvas.Brush.Color := bg;
  Canvas.Pen.Color := br;
  Canvas.RoundRect(r.Left, r.Top, r.Right, r.Bottom, S(8), S(8));
  // chữ + biểu tượng
  Canvas.Font.Assign(Font);
  SetBtnFont(Self, Canvas);
  Canvas.Font.Color := fg;
  Canvas.Brush.Style := bsClear;
  ip := S(18);
  if FIconOnly then
  begin
    DrawIcon(Canvas, FIcon, ic, (Width - ip) div 2, (Height - ip) div 2, ip);
  end
  else
  begin
    txt := BtnText(Self);
    tw := Canvas.TextWidth(txt);
    if FIcon <> '' then
      x := (Width - (tw + ip + S(8))) div 2
    else
      x := (Width - tw) div 2;
    if FIcon <> '' then
    begin
      DrawIcon(Canvas, FIcon, ic, x, (Height - ip) div 2, ip);
      x := x + ip + S(8);
    end;
    y := (Height - Canvas.TextHeight('Ag')) div 2;
    Canvas.TextOut(x, y, txt);
  end;
  Canvas.Brush.Style := bsSolid;
  if Focused then
  begin
    Canvas.Pen.Color := HexToColor('#93C5FD');
    Canvas.Brush.Style := bsClear;
    Canvas.RoundRect(r.Left + 1, r.Top + 1, r.Right - 1, r.Bottom - 1, S(8), S(8));
    Canvas.Brush.Style := bsSolid;
  end;
end;

{ TTfaCrumbs }

constructor TTfaCrumbs.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHot := -1;
  Color := clWhite;
  DoubleBuffered := True;
  ShowHint := True;
end;

procedure TTfaCrumbs.SetItems(const A: TStringArray);
begin
  FItems := Copy(A);
  FHot := -1;
  Measure;
  Invalidate;
end;

procedure TTfaCrumbs.Measure;
var
  i, x, w, sep, total, ell: Integer;
  ws: array of Integer;
begin
  SetLength(FRects, Length(FItems));
  if Length(FItems) = 0 then
    Exit;
  Canvas.Font.Assign(Font);
  sep := Canvas.TextWidth(' › ');
  ell := Canvas.TextWidth('… › ');
  SetLength(ws, Length(FItems));
  total := 0;
  for i := 0 to High(FItems) do
  begin
    ws[i] := Canvas.TextWidth(FItems[i]) + S(8);
    Inc(total, ws[i] + sep);
  end;
  // bỏ đoạn đầu (trừ gốc) cho tới khi vừa
  FFirst := 0;
  while (total > ClientWidth) and (FFirst < High(FItems)) do
  begin
    Inc(FFirst);
    Dec(total, ws[FFirst - 1] + sep);
    if FFirst = 1 then
      Inc(total, ell);
  end;
  x := 0;
  for i := 0 to High(FItems) do
  begin
    if i < FFirst then
    begin
      FRects[i] := Types.Rect(0, 0, 0, 0);
      Continue;
    end;
    if (i = FFirst) and (FFirst > 0) then
      Inc(x, ell);
    w := ws[i];
    FRects[i] := Types.Rect(x, 0, Min(x + w, ClientWidth), ClientHeight);
    Inc(x, w + sep);
  end;
end;

procedure TTfaCrumbs.Resize;
begin
  inherited Resize;
  Measure;
end;

procedure TTfaCrumbs.Paint;
var
  i, ty: Integer;
  r: TRect;
begin
  Canvas.Brush.Color := Color;
  Canvas.FillRect(ClientRect);
  if Length(FItems) = 0 then
    Exit;
  Canvas.Font.Assign(Font);
  ty := (ClientHeight - Canvas.TextHeight('Ag')) div 2;
  Canvas.Brush.Style := bsClear;
  if FFirst > 0 then
  begin
    Canvas.Font.Color := ClrMuted;
    Canvas.TextOut(0, ty, '… ›');
  end;
  for i := FFirst to High(FItems) do
  begin
    r := FRects[i];
    if i = FHot then
    begin
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := ClrSoft;
      Canvas.Pen.Color := ClrLine;
      Canvas.RoundRect(r.Left, r.Top + S(3), r.Right, r.Bottom - S(3), S(6), S(6));
      Canvas.Brush.Style := bsClear;
    end;
    if i = High(FItems) then
    begin
      Canvas.Font.Color := ClrInk;
      Canvas.Font.Style := [fsBold];
    end
    else
    begin
      Canvas.Font.Color := ClrPrimary;
      Canvas.Font.Style := [];
    end;
    Canvas.TextRect(r, r.Left + S(4), ty, FItems[i]);
    if i < High(FItems) then
    begin
      Canvas.Font.Color := ClrMuted;
      Canvas.Font.Style := [];
      Canvas.TextOut(r.Right, ty, ' › ');
    end;
  end;
  Canvas.Brush.Style := bsSolid;
end;

procedure TTfaCrumbs.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  i, h: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  h := -1;
  for i := FFirst to High(FItems) do
    if (X >= FRects[i].Left) and (X < FRects[i].Right) then
      h := i;
  if h <> FHot then
  begin
    FHot := h;
    if h >= 0 then
      Cursor := crHandPoint
    else
      Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TTfaCrumbs.MouseLeave;
begin
  inherited MouseLeave;
  if FHot >= 0 then
  begin
    FHot := -1;
    Invalidate;
  end;
end;

procedure TTfaCrumbs.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button = mbLeft) and (FHot >= 0) and Assigned(FOnClick) then
    FOnClick(FHot);
end;

{ TTfaHeader }

constructor TTfaHeader.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csAcceptsControls];
  Color := ClrNavy;
  Height := S(60);
  DoubleBuffered := True;
  FSub := _(AppTagline);
end;

procedure TTfaHeader.Paint;
var
  rs: TStream;
  x, lg, ty: Integer;
begin
  Canvas.Brush.Color := ClrNavy;
  Canvas.FillRect(ClientRect);
  lg := S(40);
  x := S(14);
  if not GLogoTried then
  begin
    GLogoTried := True;
    rs := ResStream(ResLogo64);
    if rs <> nil then
    try
      GLogo := TPortableNetworkGraphic.Create;
      try
        GLogo.LoadFromStream(rs);
      except
        FreeAndNil(GLogo);
      end;
    finally
      rs.Free;
    end;
  end;
  if GLogo <> nil then
    Canvas.StretchDraw(Types.Rect(x, (Height - lg) div 2, x + lg, (Height - lg) div 2 + lg), GLogo);
  x := x + lg + S(12);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(15);
  ty := S(8);
  Canvas.Font.Color := ClrTDark;
  Canvas.TextOut(x, ty, 't');
  x := x + Canvas.TextWidth('t');
  Canvas.Font.Color := ClrBlue;
  Canvas.TextOut(x, ty, AppNameRest);
  FLogoW := x + Canvas.TextWidth(AppNameRest) + S(8);
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Size := FS(8);
  Canvas.Font.Color := HexToColor('#94A3B8');
  Canvas.TextOut(S(66), ty + S(27), FSub);
  FLogoW := Max(FLogoW, S(66) + Canvas.TextWidth(FSub) + S(8));
  Canvas.Brush.Style := bsSolid;
end;

procedure TTfaHeader.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if Assigned(FOnLogoClick) and (X < FLogoW) then
    Cursor := crHandPoint
  else
    Cursor := crDefault;
end;

procedure TTfaHeader.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button = mbLeft) and Assigned(FOnLogoClick) and (X < FLogoW) then
    FOnLogoClick(Self);
end;

{ TTfaUsageBar }

constructor TTfaUsageBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Height := S(36);
  DoubleBuffered := True;
  FWarn := 85;
end;

procedure TTfaUsageBar.SetData(APct: Double; const AText: string; AWarn: Integer);
begin
  FPct := APct;
  FText := AText;
  FWarn := AWarn;
  FHasData := True;
  Invalidate;
end;

procedure TTfaUsageBar.ClearData(const AText: string);
begin
  FHasData := False;
  FText := AText;
  Invalidate;
end;

procedure TTfaUsageBar.Paint;
var
  r, b: TRect;
  col: TColor;
  pct: string;
begin
  r := ClientRect;
  Canvas.Brush.Color := Color;
  Canvas.FillRect(r);
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Size := FS(8);
  Canvas.Font.Style := [];
  Canvas.Font.Color := ClrMuted;
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(0, 0, FText);
  Canvas.Brush.Style := bsSolid;
  if not FHasData then
    Exit;
  if FPct >= FWarn then
    col := ClrDanger
  else if FPct >= FWarn - 10 then
    col := ClrWarn
  else
    col := ClrPrimary;
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(9);
  pct := FormatFloat('0', FPct) + '%';
  b := Types.Rect(0, r.Bottom - S(12), r.Right - Canvas.TextWidth('100%') - S(8), r.Bottom - S(4));
  Canvas.Pen.Color := ClrLine;
  Canvas.Brush.Color := ClrLine;
  Canvas.RoundRect(b.Left, b.Top, b.Right, b.Bottom, S(8), S(8));
  Canvas.Brush.Color := col;
  Canvas.Pen.Color := col;
  Canvas.RoundRect(b.Left, b.Top, b.Left + Round((b.Right - b.Left) * EnsureRange(FPct, 0, 100) / 100), b.Bottom, S(8), S(8));
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Color := col;
  Canvas.TextOut(r.Right - Canvas.TextWidth(pct), b.Top - S(5), pct);
  Canvas.Brush.Style := bsSolid;
end;

function SizeUnitColor(const Txt: string; out C: TColor): Boolean;
var
  n: Integer;
  u: string;
begin
  Result := False;
  C := clDefault;
  n := Length(Txt);
  if (n < 3) or not UiSizeColors then
    Exit;
  if Txt[n] <> 'B' then
    Exit;
  if Txt[n - 1] = ' ' then
    u := 'B'
  else if (n >= 4) and (Txt[n - 2] = ' ') then
    u := Copy(Txt, n - 1, 2)
  else
    Exit;
  if (u = 'TB') or (u = 'PB') then
    C := $1D1D7F       // #7F1D1D
  else if u = 'GB' then
    C := $2626DC       // #DC2626
  else if u = 'MB' then
    C := $0953B4       // #B45309
  else if u = 'KB' then
    C := $69554B       // #4B5569
  else if u = 'B' then
    C := $B8A394       // #94A3B8
  else
    Exit;
  Result := True;
end;

initialization
  ClrNavy := HexToColor(HexNavy);
  ClrNavy2 := HexToColor(HexNavy2);
  ClrInk := HexToColor(HexInk);
  ClrText := HexToColor(HexText);
  ClrMuted := HexToColor(HexMuted);
  ClrLine := HexToColor(HexLine);
  ClrSoft := HexToColor(HexSoft);
  ClrPrimary := HexToColor(HexPrimary);
  ClrWarn := HexToColor(HexWarn);
  ClrDanger := HexToColor(HexDanger);
  ClrOk := HexToColor(HexOk);
  ClrTDark := HexToColor(HexTDark);
  ClrBlue := HexToColor(HexBlue);
  ClrBg := HexToColor('#F8FAFC');
  ClrAccentFile := HexToColor('#64748B');

finalization
  GIconCache.Free;
  GLogo.Free;
end.
