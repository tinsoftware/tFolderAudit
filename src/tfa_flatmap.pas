{ tFolderAudit – bản đồ dung lượng phẳng cạnh các danh sách (nhóm dữ liệu, loại file, tuổi file, file lớn nhất):
  mỗi dòng một ô, diện tích theo dung lượng. Bấm ô = chọn dòng tương ứng; dòng đang chọn được viền vàng. }
unit tfa_flatmap;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Types, Math, tfa_tmlayout;

type
  TFlatPickEvent = procedure(Sender: TObject; Index: Integer) of object;

  TFlatMapView = class(TCustomControl)
  private
    FCaps: array of string;
    FSizes: array of Int64;
    FColors: array of TColor;
    FBoxes: TTmBoxArray;
    FBmp: TBitmap;
    FDirty: Boolean;
    FSel, FHot: Integer;
    FOnPick: TFlatPickEvent;
    procedure Rebuild;
    procedure SetSel(AValue: Integer);
    function BoxRect(I: Integer): TRect;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Clear;
    { Count phần tử; màu theo từng phần tử (clNone = màu xanh mặc định theo thứ hạng) }
    procedure SetData(const Caps: array of string; const Sizes: array of Int64; const Colors: array of TColor);
    function HitTest(X, Y: Integer): Integer;   // chỉ số phần tử, -1 = không có
    property Selected: Integer read FSel write SetSel;
    property OnPick: TFlatPickEvent read FOnPick write FOnPick;
  end;

implementation

uses
  tfa_ui, tfa_fmt;

constructor TFlatMapView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBmp := TBitmap.Create;
  FSel := -1;
  FHot := -1;
  DoubleBuffered := True;
  ShowHint := True;
  Color := clWhite;
end;

destructor TFlatMapView.Destroy;
begin
  FBmp.Free;
  inherited Destroy;
end;

procedure TFlatMapView.Clear;
begin
  SetData([], [], []);
end;

procedure TFlatMapView.SetData(const Caps: array of string; const Sizes: array of Int64;
  const Colors: array of TColor);
var
  i: Integer;
begin
  SetLength(FCaps, Length(Sizes));
  SetLength(FSizes, Length(Sizes));
  SetLength(FColors, Length(Sizes));
  for i := 0 to High(Sizes) do
  begin
    FSizes[i] := Sizes[i];
    if i <= High(Caps) then
      FCaps[i] := Caps[i]
    else
      FCaps[i] := '';
    if i <= High(Colors) then
      FColors[i] := Colors[i]
    else
      FColors[i] := clNone;
  end;
  FSel := -1;
  FHot := -1;
  FDirty := True;
  Invalidate;
end;

procedure TFlatMapView.SetSel(AValue: Integer);
begin
  if FSel = AValue then
    Exit;
  FSel := AValue;
  Invalidate;
end;

function TFlatMapView.BoxRect(I: Integer): TRect;
begin
  Result := Rect(Round(FBoxes[I].X), Round(FBoxes[I].Y), Round(FBoxes[I].X + FBoxes[I].W),
    Round(FBoxes[I].Y + FBoxes[I].H));
end;

function Lum(C: TColor): Integer;
var
  rgb: LongInt;
begin
  rgb := ColorToRGB(C);
  Result := (Red(rgb) * 299 + Green(rgb) * 587 + Blue(rgb) * 114) div 1000;
end;

procedure TFlatMapView.Rebuild;
var
  i, k, pad, tw: Integer;
  r: TRect;
  c: TColor;
  txt: string;
begin
  FDirty := False;
  FBmp.SetSize(Max(1, ClientWidth), Max(1, ClientHeight));
  FBmp.Canvas.Brush.Color := clWhite;
  FBmp.Canvas.FillRect(0, 0, FBmp.Width, FBmp.Height);
  FBoxes := LayoutFlat(FSizes, ClientWidth, ClientHeight);
  FBmp.Canvas.Font.Assign(Font);
  pad := S(4);
  for i := 0 to High(FBoxes) do
  begin
    k := FBoxes[i].Count;
    r := BoxRect(i);
    c := FColors[k];
    if c = clNone then
      c := TColor(HexToColor('#3B82F6'));
    FBmp.Canvas.Brush.Color := c;
    FBmp.Canvas.Pen.Color := clWhite;
    FBmp.Canvas.Rectangle(r);
    if (r.Width > S(36)) and (r.Height > S(18)) then
    begin
      if Lum(c) < 150 then
        FBmp.Canvas.Font.Color := clWhite
      else
        FBmp.Canvas.Font.Color := HexToColor('#0F172A');
      FBmp.Canvas.Brush.Style := bsClear;
      txt := FCaps[k];
      tw := r.Width - 2 * pad;
      while (txt <> '') and (FBmp.Canvas.TextWidth(txt) > tw) do
        SetLength(txt, Length(txt) - 1);
      FBmp.Canvas.TextOut(r.Left + pad, r.Top + S(2), txt);
      if r.Height > S(36) then
      begin
        txt := FmtSizeUi(FSizes[k]);
        if FBmp.Canvas.TextWidth(txt) <= tw then
          FBmp.Canvas.TextOut(r.Left + pad, r.Top + S(2) + FBmp.Canvas.TextHeight('Ag'), txt);
      end;
      FBmp.Canvas.Brush.Style := bsSolid;
    end;
  end;
end;

procedure TFlatMapView.Paint;
var
  i: Integer;
  r: TRect;
begin
  if FDirty or (FBmp.Width <> Max(1, ClientWidth)) or (FBmp.Height <> Max(1, ClientHeight)) then
    Rebuild;
  Canvas.Draw(0, 0, FBmp);
  Canvas.Brush.Style := bsClear;
  for i := 0 to High(FBoxes) do
    if (FBoxes[i].Count = FSel) or (i = FHot) then
    begin
      r := BoxRect(i);
      if FBoxes[i].Count = FSel then
      begin
        Canvas.Pen.Color := HexToColor('#F59E0B');
        Canvas.Pen.Width := S(3);
      end
      else
      begin
        Canvas.Pen.Color := HexToColor('#0F172A');
        Canvas.Pen.Width := 1;
      end;
      Canvas.Rectangle(r.Left + 1, r.Top + 1, r.Right - 1, r.Bottom - 1);
    end;
  Canvas.Pen.Width := 1;
  Canvas.Brush.Style := bsSolid;
  if Length(FBoxes) = 0 then
  begin
    Canvas.Font.Color := ClrMuted;
    Canvas.TextOut(S(12), S(12), '–');
  end;
end;

procedure TFlatMapView.Resize;
begin
  inherited Resize;
  FDirty := True;
  Invalidate;
end;

function TFlatMapView.HitTest(X, Y: Integer): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FBoxes) do
    if PtInRect(BoxRect(i), Point(X, Y)) then
      Exit(i);
  Result := -1;
end;

procedure TFlatMapView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  h, k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  h := HitTest(X, Y);
  if h = FHot then
    Exit;
  FHot := h;
  if h >= 0 then
  begin
    k := FBoxes[h].Count;
    Hint := FCaps[k] + ' · ' + FmtSizeUi(FSizes[k]);
  end
  else
    Hint := '';
  Invalidate;
end;

procedure TFlatMapView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  h: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  h := HitTest(X, Y);
  if h < 0 then
    Exit;
  FSel := FBoxes[h].Count;
  Invalidate;
  if Assigned(FOnPick) then
    FOnPick(Self, FSel);
end;

procedure TFlatMapView.MouseLeave;
begin
  inherited MouseLeave;
  if FHot >= 0 then
  begin
    FHot := -1;
    Invalidate;
  end;
end;

end.
