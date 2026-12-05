{ tFolderAudit – khung bản đồ dung lượng (treemap) cạnh cây thư mục.
  Vẽ sẵn vào ảnh đệm, chỉ vẽ lại khi đổi gốc / cỡ / tuỳ chọn; viền ô chọn & ô đang trỏ vẽ chồng lên.
  Bấm = chọn thư mục trong cây · bấm đúp = phóng vào thư mục · chuột phải = menu như ở cây. }
unit tfa_treemap;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Forms, Types, Math, tfa_model, tfa_tmlayout;

type
  TTmPickEvent = procedure(D: TDirNode; Zoom: Boolean) of object;
  TTmContextEvent = procedure(D: TDirNode; const ScreenPt: TPoint) of object;

  TTmColorMode = (tcmLevel, tcmType);

  { TTreemapView }

  TTreemapView = class(TCustomControl)
  private
    FRoot: TDirNode;
    FBoxes: TTmBoxArray;
    FBmp: TBitmap;
    FDirty: Boolean;
    FDepth: Integer;
    FMode: TTmColorMode;
    FSel: TDirNode;
    FHot: Integer;
    FOnPick: TTmPickEvent;
    FOnContext: TTmContextEvent;
    FLegendH: Integer;
    procedure SetRoot(AValue: TDirNode);
    procedure SetDepth(AValue: Integer);
    procedure SetMode(AValue: TTmColorMode);
    procedure SetSel(AValue: TDirNode);
    procedure Rebuild;
    procedure DrawBox(Cv: TCanvas; const B: TTmBox);
    procedure DrawLegend(Cv: TCanvas);
    function MapRect: TRect;
    function BoxRect(I: Integer): TRect;
    function BoxColor(const B: TTmBox): LongWord;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    procedure MouseLeave; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { dữ liệu đổi (xoá / quét lại) → tính lại }
    procedure ModelChanged;
    function HitTest(X, Y: Integer): Integer;
    property Root: TDirNode read FRoot write SetRoot;
    property Depth: Integer read FDepth write SetDepth;
    property Mode: TTmColorMode read FMode write SetMode;
    property Selected: TDirNode read FSel write SetSel;
    property OnPick: TTmPickEvent read FOnPick write FOnPick;
    property OnContext: TTmContextEvent read FOnContext write FOnContext;
  end;

implementation

uses
  tfa_ui, tfa_fmt, tfa_report, tfa_i18n;

function C2(Clr: LongWord): TColor; inline;
begin
  // $RRGGBB → TColor ($BBGGRR)
  Result := TColor(((Clr and $FF) shl 16) or (Clr and $FF00) or ((Clr shr 16) and $FF));
end;

function Mix(Clr, Other: LongWord; T: Double): LongWord;
var
  r, g, b: Integer;
begin
  r := Round(((Clr shr 16) and $FF) * (1 - T) + ((Other shr 16) and $FF) * T);
  g := Round(((Clr shr 8) and $FF) * (1 - T) + ((Other shr 8) and $FF) * T);
  b := Round((Clr and $FF) * (1 - T) + (Other and $FF) * T);
  Result := (r shl 16) or (g shl 8) or b;
end;

{ TTreemapView }

constructor TTreemapView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  FBmp := TBitmap.Create;
  FDepth := 4;
  FHot := -1;
  FDirty := True;
  FLegendH := S(26);
  ShowHint := True;
  Color := clWhite;
  DoubleBuffered := True;
end;

destructor TTreemapView.Destroy;
begin
  FBmp.Free;
  inherited Destroy;
end;

procedure TTreemapView.SetRoot(AValue: TDirNode);
begin
  if FRoot = AValue then
    Exit;
  FRoot := AValue;
  FDirty := True;
  FHot := -1;
  Invalidate;
end;

procedure TTreemapView.SetDepth(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 1, 12);
  if FDepth = AValue then
    Exit;
  FDepth := AValue;
  FDirty := True;
  Invalidate;
end;

procedure TTreemapView.SetMode(AValue: TTmColorMode);
begin
  if FMode = AValue then
    Exit;
  FMode := AValue;
  FDirty := True;
  Invalidate;
end;

procedure TTreemapView.SetSel(AValue: TDirNode);
begin
  if FSel = AValue then
    Exit;
  FSel := AValue;
  Invalidate;
end;

procedure TTreemapView.ModelChanged;
begin
  FDirty := True;
  FHot := -1;
  FBoxes := nil;
  Invalidate;
end;

procedure TTreemapView.Resize;
begin
  inherited Resize;
  FDirty := True;
  Invalidate;
end;

function TTreemapView.MapRect: TRect;
begin
  Result := Rect(0, 0, ClientWidth, Max(0, ClientHeight - FLegendH));
end;

function TTreemapView.BoxRect(I: Integer): TRect;
begin
  with FBoxes[I] do
    Result := Rect(Round(X), Round(Y), Round(X + W), Round(Y + H));
end;

function TTreemapView.BoxColor(const B: TTmBox): LongWord;
begin
  if FMode = tcmLevel then
  begin
    Result := TmLevelColor(B.Depth);
    if B.Kind = tkFiles then
      Result := Mix(Result, $FFFFFF, 0.35)
    else if B.Kind = tkRest then
      Result := Mix(Result, $FFFFFF, 0.55);
  end
  else
  begin
    if (B.Kind = tkDir) and not B.Leaf then
      Result := TmFrameColor(B.Depth)
    else if B.Kind = tkRest then
      Result := $E2E8F0
    else
      Result := TmCatColor(B.Cat);
  end;
end;

procedure TTreemapView.DrawBox(Cv: TCanvas; const B: TTmBox);
var
  r, tr: TRect;
  clr: LongWord;
  txt: string;
  x, y: Integer;
begin
  r := Rect(Round(B.X), Round(B.Y), Round(B.X + B.W), Round(B.Y + B.H));
  if (r.Right - r.Left < 1) or (r.Bottom - r.Top < 1) then
    Exit;
  clr := BoxColor(B);
  Cv.Brush.Style := bsSolid;
  Cv.Brush.Color := C2(clr);
  Cv.Pen.Color := C2(Mix(clr, $0F172A, 0.28));
  Cv.Rectangle(r);
  // còn lại: chấm nhỏ (như vùng quá nhỏ để vẽ riêng)
  if B.Kind = tkRest then
  begin
    y := r.Top + 2;
    while y < r.Bottom - 1 do
    begin
      x := r.Left + 2 + (y div 3) mod 2;
      while x < r.Right - 1 do
      begin
        Cv.Pixels[x, y] := C2(Mix(clr, $0F172A, 0.35));
        Inc(x, 3);
      end;
      Inc(y, 3);
    end;
  end;
  // chữ
  if (r.Right - r.Left < S(30)) or (r.Bottom - r.Top < S(14)) then
    Exit;
  case B.Kind of
    tkDir:
      if B.Depth = 0 then
        txt := B.Dir.FullPath
      else
        txt := B.Dir.Name;
    tkFiles: txt := Format(_('[%s file]'), [FmtInt(B.Count)]);
  else
    txt := Format(_('[%s mục nhỏ]'), [FmtInt(B.Count)]);
  end;
  txt := txt + ' (' + FmtSize(B.Size) + ')';
  if TmIsDark(clr) then
    Cv.Font.Color := clWhite
  else
    Cv.Font.Color := C2($0F172A);
  Cv.Brush.Style := bsClear;
  tr := r;
  InflateRect(tr, -S(3), 0);
  if (B.Kind = tkDir) and not B.Leaf then
  begin
    if not B.Head then
      Exit;
    tr.Bottom := tr.Top + Min(r.Bottom - r.Top, S(18));
  end
  else
    tr.Bottom := tr.Top + Min(r.Bottom - r.Top, S(18));
  Cv.TextRect(tr, tr.Left, tr.Top + (tr.Bottom - tr.Top - Cv.TextHeight('Ag')) div 2, txt);
end;

procedure TTreemapView.DrawLegend(Cv: TCanvas);
var
  r: TRect;
  x, i, w, n: Integer;
  txt: string;
  clr: LongWord;
begin
  r := Rect(0, ClientHeight - FLegendH, ClientWidth, ClientHeight);
  Cv.Brush.Style := bsSolid;
  Cv.Brush.Color := clWhite;
  Cv.FillRect(r);
  x := S(4);
  if FMode = tcmLevel then
    n := FDepth + 1
  else
    n := CatCount;
  for i := 0 to n - 1 do
  begin
    if FMode = tcmLevel then
    begin
      txt := Format(_('Cấp %d'), [i]);
      clr := TmLevelColor(i);
    end
    else
    begin
      txt := CatName(i);
      clr := TmCatColor(i);
    end;
    w := Cv.TextWidth(txt) + S(16);
    if x + w > r.Right then
      Break;
    Cv.Brush.Style := bsSolid;
    Cv.Brush.Color := C2(clr);
    Cv.Pen.Color := C2(Mix(clr, $0F172A, 0.28));
    Cv.RoundRect(x, r.Top + S(4), x + w, r.Bottom - S(4), S(6), S(6));
    Cv.Brush.Style := bsClear;
    if TmIsDark(clr) then
      Cv.Font.Color := clWhite
    else
      Cv.Font.Color := C2($0F172A);
    Cv.TextOut(x + S(8), r.Top + (FLegendH - Cv.TextHeight('Ag')) div 2, txt);
    Inc(x, w + S(4));
  end;
end;

procedure TTreemapView.Rebuild;
var
  o: TTmOptions;
  i: Integer;
  mr: TRect;
begin
  FDirty := False;
  FBmp.SetSize(Max(1, ClientWidth), Max(1, ClientHeight));
  FBmp.Canvas.Font.Assign(Font);
  FBmp.Canvas.Font.Size := Max(7, Font.Size - 1);
  FBmp.Canvas.Brush.Color := clWhite;
  FBmp.Canvas.FillRect(0, 0, FBmp.Width, FBmp.Height);
  mr := MapRect;
  o := TmDefaultOptions;
  o.MaxDepth := FDepth;
  o.HeadH := S(18);
  o.Pad := S(3);
  o.MinSide := S(10);
  o.MinArea := S(6) * S(6);
  o.WantCats := FMode = tcmType;
  FBoxes := LayoutTreemap(FRoot, mr.Right - mr.Left, mr.Bottom - mr.Top, o);
  for i := 0 to High(FBoxes) do
    DrawBox(FBmp.Canvas, FBoxes[i]);
  if FRoot = nil then
  begin
    FBmp.Canvas.Font.Color := ClrMuted;
    FBmp.Canvas.TextOut(S(12), S(12), _('Quét một ổ đĩa / thư mục để xem bản đồ dung lượng.'));
  end;
  DrawLegend(FBmp.Canvas);
end;

procedure TTreemapView.Paint;
var
  i: Integer;
  r: TRect;
begin
  if FDirty or (FBmp.Width <> ClientWidth) or (FBmp.Height <> ClientHeight) then
    Rebuild;
  Canvas.Draw(0, 0, FBmp);
  Canvas.Brush.Style := bsClear;
  // ô đang chọn
  if FSel <> nil then
    for i := 0 to High(FBoxes) do
      if (FBoxes[i].Dir = FSel) and (FBoxes[i].Kind = tkDir) then
      begin
        r := BoxRect(i);
        Canvas.Pen.Color := C2($F59E0B);
        Canvas.Pen.Width := S(3);
        Canvas.Rectangle(r.Left + 1, r.Top + 1, r.Right, r.Bottom);
        Canvas.Pen.Width := 1;
        Break;
      end;
  if (FHot >= 0) and (FHot <= High(FBoxes)) then
  begin
    r := BoxRect(FHot);
    Canvas.Pen.Color := clWhite;
    Canvas.Pen.Width := S(2);
    Canvas.Rectangle(r);
    Canvas.Pen.Width := 1;
  end;
end;

function TTreemapView.HitTest(X, Y: Integer): Integer;
var
  i: Integer;
begin
  for i := High(FBoxes) downto 0 do
    if (X >= FBoxes[i].X) and (X < FBoxes[i].X + FBoxes[i].W) and (Y >= FBoxes[i].Y) and
      (Y < FBoxes[i].Y + FBoxes[i].H) then
      Exit(i);
  Result := -1;
end;

procedure TTreemapView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
  txt: string;
  base: Int64;
begin
  inherited MouseMove(Shift, X, Y);
  i := HitTest(X, Y);
  if i = FHot then
    Exit;
  FHot := i;
  if i >= 0 then
  begin
    with FBoxes[i] do
    begin
      case Kind of
        tkDir: txt := Dir.FullPath;
        tkFiles: txt := Format(_('%s file nằm trực tiếp trong %s'), [FmtInt(Count), Dir.FullPath]);
      else
        txt := Format(_('%s mục nhỏ trong %s'), [FmtInt(Count), Dir.FullPath]);
      end;
      txt := txt + LineEnding + FmtSize(Size);
      if (FRoot <> nil) and (FRoot.TotalSize > 0) then
        txt := txt + '  ·  ' + FmtPct(Size * 100.0 / FRoot.TotalSize) + _(' của ') + FRoot.Name;
      if Kind = tkDir then
      begin
        txt := txt + LineEnding + Format(_('%s file · %s thư mục'), [FmtInt(Dir.TotalFiles), FmtInt(Dir.TotalDirs)]);
        if (Dir.Parent <> nil) and (Dir.Parent.TotalSize > 0) then
          base := Dir.Parent.TotalSize
        else
          base := 0;
        if base > 0 then
          txt := txt + '  ·  ' + FmtPct(Size * 100.0 / base) + _(' thư mục cha');
      end;
      if (FMode = tcmType) and (Cat >= 0) then
        txt := txt + LineEnding + _('Chủ yếu: ') + CatName(Cat);
    end;
    Hint := txt;
    Cursor := crHandPoint;
  end
  else
  begin
    Hint := '';
    Cursor := crDefault;
  end;
  Application.CancelHint;
  Invalidate;
end;

procedure TTreemapView.MouseLeave;
begin
  inherited MouseLeave;
  if FHot >= 0 then
  begin
    FHot := -1;
    Invalidate;
  end;
end;

procedure TTreemapView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if CanFocus then
    SetFocus;
  i := HitTest(X, Y);
  if i < 0 then
    Exit;
  if (Button = mbLeft) and Assigned(FOnPick) and not (ssDouble in Shift) then
    FOnPick(FBoxes[i].Dir, False)
  else if (Button = mbRight) and Assigned(FOnContext) then
    FOnContext(FBoxes[i].Dir, ClientToScreen(Point(X, Y)));
end;

procedure TTreemapView.DblClick;
var
  p: TPoint;
  i: Integer;
begin
  inherited DblClick;
  p := ScreenToClient(Mouse.CursorPos);
  i := HitTest(p.X, p.Y);
  if (i >= 0) and Assigned(FOnPick) then
    FOnPick(FBoxes[i].Dir, True);
end;

end.
