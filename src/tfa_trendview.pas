{ tFolderAudit – khung "Xu hướng dung lượng" ở thẻ Nhóm dữ liệu: dòng tóm tắt + dự báo đầy ổ,
  biểu đồ đường của tổng dung lượng và các nhóm dữ liệu lớn nhất qua các lần quét (lịch sử trên máy này).
  Bấm dòng tiêu đề để thu gọn / mở rộng. }
unit tfa_trendview;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, tfa_trend;

type
  TTrendView = class(TCustomControl)
  private
    FInfo: TTrendInfo;
    FCollapsed: Boolean;
    FNote: string;
    FOnToggle: TNotifyEvent;
    procedure DrawChart(const R: TRect; const S: array of TTrendSeries; Bold0: Boolean; const Title: string);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetInfo(const T: TTrendInfo; const Note: string = '');
    function WantedHeight: Integer;
    property Info: TTrendInfo read FInfo;
    property Collapsed: Boolean read FCollapsed write FCollapsed;
    property OnToggle: TNotifyEvent read FOnToggle write FOnToggle;
  end;

implementation

uses
  Math, StrUtils, tfa_ui, tfa_fmt, tfa_html, tfa_i18n;

const
  HEAD_H = 26;

constructor TTrendView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := clWhite;
  FInfo.DaysToFull := -1;
  Cursor := crDefault;
end;

procedure TTrendView.SetInfo(const T: TTrendInfo; const Note: string);
begin
  FInfo := T;
  FNote := Note;
  Invalidate;
end;

function TTrendView.WantedHeight: Integer;
begin
  if FCollapsed or not FInfo.Has then
    Result := S(HEAD_H) + 2
  else
    Result := S(HEAD_H) + S(22) + S(170);
end;

procedure TTrendView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and (Y < S(HEAD_H)) and FInfo.Has then
  begin
    FCollapsed := not FCollapsed;
    if Assigned(FOnToggle) then
      FOnToggle(Self);
    Invalidate;
  end;
end;

procedure TTrendView.DrawChart(const R: TRect; const S: array of TTrendSeries; Bold0: Boolean; const Title: string);
var
  t0, t1: TDateTime;
  vmin, vmax: Int64;
  lo, hi, st, v: Double;
  L, T, W, H, i, j, x, y, lw, tw: Integer;
  txt: string;

  function PX(Tm: TDateTime): Integer;
  begin
    if t1 > t0 then
      Result := L + Round((Tm - t0) / (t1 - t0) * W)
    else
      Result := L + W div 2;
  end;

  function PY(V: Double): Integer;
  begin
    Result := T + Round((1 - (V - lo) / (hi - lo)) * H);
  end;

begin
  if Length(S) = 0 then
    Exit;
  TrendBounds(S, t0, t1, vmin, vmax);
  TrendAxis(vmin, vmax, lo, hi, st);
  Canvas.Font.Size := FS(8);
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := ClrInk;
  Canvas.TextOut(R.Left, R.Top, Title);
  Canvas.Font.Style := [];
  // trục
  lw := Canvas.TextWidth(FmtSize(Round(hi))) + Tfa_ui.S(8);
  L := R.Left + lw;
  T := R.Top + Canvas.TextHeight('Ag') + Tfa_ui.S(6);
  W := R.Right - L - Tfa_ui.S(6);
  H := R.Bottom - T - Canvas.TextHeight('Ag') - Tfa_ui.S(6);
  if (W < 40) or (H < 30) then
    Exit;
  Canvas.Font.Color := ClrMuted;
  v := lo;
  while v <= hi + st / 2 do
  begin
    y := PY(v);
    Canvas.Pen.Color := ClrLine;
    Canvas.Pen.Width := 1;
    Canvas.Line(L, y, L + W, y);
    txt := FmtSize(Round(v));
    Canvas.TextOut(L - Tfa_ui.S(4) - Canvas.TextWidth(txt), y - Canvas.TextHeight(txt) div 2, txt);
    v := v + st;
  end;
  y := T + H + Tfa_ui.S(3);
  Canvas.TextOut(L, y, FmtDateOnly(t0));
  if t1 > t0 then
  begin
    txt := FmtDateOnly(t1);
    tw := Canvas.TextWidth(txt);
    Canvas.TextOut(L + W - tw, y, txt);
  end;
  // đường
  for i := High(S) downto 0 do
  begin
    Canvas.Pen.Color := HexToColor(ChartColor(i));
    if Bold0 and (i = 0) then
      Canvas.Pen.Width := Tfa_ui.S(3)
    else
      Canvas.Pen.Width := Tfa_ui.S(2);
    Canvas.Brush.Color := Canvas.Pen.Color;
    for j := 0 to High(S[i].Pts) do
    begin
      x := PX(S[i].Pts[j].Time);
      y := PY(S[i].Pts[j].Size);
      if j = 0 then
        Canvas.MoveTo(x, y)
      else
        Canvas.LineTo(x, y);
    end;
    Canvas.Pen.Width := 1;
    for j := 0 to High(S[i].Pts) do
    begin
      x := PX(S[i].Pts[j].Time);
      y := PY(S[i].Pts[j].Size);
      Canvas.Ellipse(x - Tfa_ui.S(3), y - Tfa_ui.S(3), x + Tfa_ui.S(3), y + Tfa_ui.S(3));
    end;
  end;
  Canvas.Brush.Color := clWhite;
end;

procedure TTrendView.Paint;
var
  r, rl, rr: TRect;
  x, i, lx, ly, mid, ty: Integer;
  tx, f: string;
  warn: Boolean;
begin
  r := ClientRect;
  Canvas.Brush.Color := clWhite;
  Canvas.FillRect(r);
  Canvas.Pen.Color := ClrLine;
  Canvas.Pen.Width := 1;
  Canvas.Line(0, 0, r.Right, 0);
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Size := FS(9);
  // dòng tiêu đề
  x := S(8);
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := ClrInk;
  if FInfo.Has then
  begin
    // tam giác mở / gọn tự vẽ (phông Chakra Petch không có ▸ ▾ – hiện ô vuông)
    Canvas.Brush.Color := ClrInk;
    Canvas.Pen.Color := ClrInk;
    ty := S(5) + Canvas.TextHeight('Ag') div 2;  {noi18n}
    if FCollapsed then
      Canvas.Polygon([Point(x, ty - S(4)), Point(x + S(5), ty), Point(x, ty + S(4))])
    else
      Canvas.Polygon([Point(x - S(1), ty - S(3)), Point(x + S(7), ty - S(3)), Point(x + S(3), ty + S(2))]);
    Canvas.Brush.Color := clWhite;
    Inc(x, S(12));
  end;
  tx := _('Xu hướng dung lượng');
  Canvas.TextOut(x, S(5), tx);
  Inc(x, Canvas.TextWidth(tx) + S(12));
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Color := ClrMuted;
  if FInfo.Has then
    tx := TrendSummary(FInfo)
  else if FNote <> '' then
    tx := FNote
  else
    tx := _('cần ít nhất 2 lần quét thư mục này (lịch sử lưu trên máy này) – quét lại sau vài ngày để xem tốc độ tăng và dự báo đầy ổ.');
  Canvas.TextOut(x, S(5), tx);
  if not FInfo.Has or FCollapsed then
    Exit;
  // dự báo
  f := TrendForecastText(FInfo);
  warn := (FInfo.DaysToFull >= 0) and (FInfo.DaysToFull < TREND_WARN_DAYS);
  if f <> '' then
  begin
    if warn then
    begin
      Canvas.Font.Color := ClrWarn;
      Canvas.Font.Style := [fsBold];
    end;
    Canvas.TextOut(S(8), S(HEAD_H), f);
    Canvas.Font.Style := [];
  end;
  // biểu đồ: tổng | nhóm dữ liệu lớn nhất
  rl := Rect(S(8), S(HEAD_H) + S(24), r.Right - S(8), r.Bottom - S(6));
  if Length(FInfo.Units) > 0 then
  begin
    mid := (rl.Left + rl.Right) div 2;
    rr := Rect(mid + S(12), rl.Top, rl.Right, rl.Bottom - S(18));
    rl.Right := mid - S(12);
    DrawChart(rl, [FInfo.Total], True, _('Tổng'));
    DrawChart(rr, FInfo.Units, False, _('Nhóm dữ liệu lớn nhất'));
    // chú giải
    Canvas.Font.Size := FS(8);
    lx := rr.Left;
    ly := rr.Bottom + S(4);
    for i := 0 to High(FInfo.Units) do
    begin
      tx := FInfo.Units[i].Name;
      if FInfo.Units[i].PerDay <> 0 then
        tx := tx + ' (' + TrendRateText(FInfo.Units[i].PerDay) + ')';
      if lx + S(14) + Canvas.TextWidth(tx) > rr.Right then
        Break;
      Canvas.Brush.Color := HexToColor(ChartColor(i));
      Canvas.Pen.Color := Canvas.Brush.Color;
      Canvas.Rectangle(lx, ly + S(3), lx + S(10), ly + S(13));
      Canvas.Brush.Color := clWhite;
      Canvas.Font.Color := ClrText;
      Canvas.TextOut(lx + S(14), ly, tx);
      Inc(lx, S(14) + Canvas.TextWidth(tx) + S(14));
    end;
  end
  else
    DrawChart(rl, [FInfo.Total], True, _('Tổng'));
end;

end.
