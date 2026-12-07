{ tFolderAudit – xu hướng dung lượng & dự báo đầy ổ.
  Đọc các ảnh chụp lịch sử quét (tfa_snapshot, lưu trên máy này) của cùng thư mục gốc, tính tốc độ tăng
  bằng hồi quy tuyến tính (bình phương tối thiểu) trên các lần quét trong TREND_WINDOW ngày gần nhất.
  Dự báo đầy ổ = dung lượng còn trống của ổ / tốc độ tăng – giả định chỉ thư mục này tăng, đúng nhịp như trước. }
unit tfa_trend;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  TREND_WINDOW = 180;     // ngày
  TREND_MIN_DAYS = 3;     // khoảng thời gian tối thiểu để tính tốc độ / dự báo
  TREND_TOP_UNITS = 6;    // số nhóm dữ liệu vẽ trên biểu đồ
  TREND_WARN_DAYS = 90;   // dự báo đầy ổ trong vòng ngần này ngày → cảnh báo

type
  TTrendPoint = record
    Time: TDateTime;
    Size: Int64;
  end;
  TTrendPoints = array of TTrendPoint;

  TTrendSeries = record
    Name: string;
    Pts: TTrendPoints;
    PerDay: Double;       // byte / ngày (hồi quy)
    First, Last: Int64;
  end;
  TTrendSeriesArray = array of TTrendSeries;

  TTrendInfo = record
    Has: Boolean;         // ≥ 2 lần quét
    CanRate: Boolean;     // đủ khoảng thời gian để tính tốc độ
    Count: Integer;       // số lần quét dùng
    SpanDays: Double;
    Total: TTrendSeries;
    Units: TTrendSeriesArray;   // nhóm dữ liệu lớn nhất (lần mới nhất), tối đa TREND_TOP_UNITS
    VolPath: string;
    VolTotal, VolFree: Int64;
    DaysToFull: Double;   // < 0: không dự báo (không tăng / thiếu dữ liệu / không rõ ổ)
    FullDate: TDateTime;
  end;

{ Đọc lịch sử của RootPath tới thời điểm Upto (gồm cả lần quét hiện tại: CurSize tại Upto nếu chưa có ảnh chụp). }
function LoadTrend(const RootPath: string; Upto: TDateTime; CurSize: Int64): TTrendInfo;
{ "+1,2 GB / tháng" }
function TrendRateText(PerDay: Double): string;
{ câu tóm tắt cho giao diện / báo cáo; '' nếu chưa có dữ liệu }
function TrendSummary(const T: TTrendInfo): string;
function TrendForecastText(const T: TTrendInfo): string;
{ trục dung lượng "đẹp" cho biểu đồ: Lo..Hi chia đều theo Step (bội 1/2/5 × KB/MB/GB…) }
procedure TrendAxis(MinV, MaxV: Int64; out Lo, Hi, Step: Double);
{ khoảng thời gian & giá trị lớn nhất / nhỏ nhất của nhiều chuỗi }
procedure TrendBounds(const S: array of TTrendSeries; out T0, T1: TDateTime; out VMin, VMax: Int64);

implementation

uses
  Math, tfa_snapshot, tfa_sys, tfa_fmt, tfa_i18n;

function Slope(const P: TTrendPoints): Double;
var
  i, n: Integer;
  t0, sx, sy, sxx, sxy, x, d: Double;
begin
  Result := 0;
  n := Length(P);
  if n < 2 then
    Exit;
  t0 := P[0].Time;
  sx := 0; sy := 0; sxx := 0; sxy := 0;
  for i := 0 to n - 1 do
  begin
    x := P[i].Time - t0;
    sx := sx + x;
    sy := sy + P[i].Size;
    sxx := sxx + x * x;
    sxy := sxy + x * P[i].Size;
  end;
  d := n * sxx - sx * sx;
  if Abs(d) < 1e-9 then
    Exit;
  Result := (n * sxy - sx * sy) / d;
end;

function LoadTrend(const RootPath: string; Upto: TDateTime; CurSize: Int64): TTrendInfo;
var
  files: TStringList;
  snaps: array of TSnapshot;
  sn: TSnapshot;
  i, j, k, n: Integer;
  lastT: TDateTime;
  latest: TSnapshot;
  order: array of Integer;
  tmp: Integer;
  t: TTrendSeries;
begin
  Result := Default(TTrendInfo);
  Result.DaysToFull := -1;
  snaps := nil;
  files := ListSnapshots(RootPath);   // mới nhất trước
  try
    for i := files.Count - 1 downto 0 do   // cũ → mới
    begin
      sn := TSnapshot.Create;
      if sn.LoadFromFile(files[i]) and (sn.Time <= Upto + 1 / 1440) and (sn.Time >= Upto - TREND_WINDOW) then
      begin
        SetLength(snaps, Length(snaps) + 1);
        snaps[High(snaps)] := sn;
      end
      else
        sn.Free;
    end;
  finally
    files.Free;
  end;
  try
    // điểm tổng
    lastT := 0;
    for i := 0 to High(snaps) do
    begin
      n := Length(Result.Total.Pts);
      SetLength(Result.Total.Pts, n + 1);
      Result.Total.Pts[n].Time := snaps[i].Time;
      Result.Total.Pts[n].Size := snaps[i].Size;
      lastT := snaps[i].Time;
    end;
    // lần quét hiện tại chưa lưu ảnh chụp (VD --no-history) → thêm điểm hiện tại
    if (CurSize >= 0) and ((Length(snaps) = 0) or (Abs(Upto - lastT) > 2 / 86400)) then
    begin
      n := Length(Result.Total.Pts);
      SetLength(Result.Total.Pts, n + 1);
      Result.Total.Pts[n].Time := Upto;
      Result.Total.Pts[n].Size := CurSize;
    end;
    Result.Count := Length(Result.Total.Pts);
    Result.Has := Result.Count >= 2;
    if not Result.Has then
      Exit;
    Result.Total.Name := _('Tổng');
    Result.Total.First := Result.Total.Pts[0].Size;
    Result.Total.Last := Result.Total.Pts[High(Result.Total.Pts)].Size;
    Result.SpanDays := Result.Total.Pts[High(Result.Total.Pts)].Time - Result.Total.Pts[0].Time;
    Result.CanRate := Result.SpanDays >= TREND_MIN_DAYS;
    if Result.CanRate then
      Result.Total.PerDay := Slope(Result.Total.Pts);
    // nhóm dữ liệu: lấy theo ảnh chụp mới nhất, lớn trước
    latest := nil;
    for i := High(snaps) downto 0 do
      if snaps[i].UnitNames.Count > 0 then
      begin
        latest := snaps[i];
        Break;
      end;
    if latest <> nil then
    begin
      SetLength(order, latest.UnitNames.Count);
      for i := 0 to High(order) do
        order[i] := i;
      for i := 1 to High(order) do
      begin
        tmp := order[i];
        j := i - 1;
        while (j >= 0) and (latest.UnitSize[order[j]] < latest.UnitSize[tmp]) do
        begin
          order[j + 1] := order[j];
          Dec(j);
        end;
        order[j + 1] := tmp;
      end;
      for i := 0 to High(order) do
      begin
        if Length(Result.Units) >= TREND_TOP_UNITS then
          Break;
        if latest.UnitNames[order[i]] = '*rest*' then
          Continue;
        t := Default(TTrendSeries);
        t.Name := latest.UnitNames[order[i]];
        for j := 0 to High(snaps) do
        begin
          k := snaps[j].UnitNames.IndexOf(t.Name);
          if k < 0 then
            Continue;
          n := Length(t.Pts);
          SetLength(t.Pts, n + 1);
          t.Pts[n].Time := snaps[j].Time;
          t.Pts[n].Size := snaps[j].UnitSize[k];
        end;
        if Length(t.Pts) < 2 then
          Continue;
        t.First := t.Pts[0].Size;
        t.Last := t.Pts[High(t.Pts)].Size;
        if (t.Pts[High(t.Pts)].Time - t.Pts[0].Time) >= TREND_MIN_DAYS then
          t.PerDay := Slope(t.Pts);
        SetLength(Result.Units, Length(Result.Units) + 1);
        Result.Units[High(Result.Units)] := t;
      end;
    end;
    // dự báo đầy ổ (ổ chứa thư mục, dung lượng còn trống lúc này)
    Result.VolPath := PathRoot(RootPath);
    if GetDiskSpace(RootPath, Result.VolTotal, Result.VolFree) and Result.CanRate and
      (Result.Total.PerDay > 1024 * 1024) then   // tăng < 1 MB/ngày coi như đứng yên
    begin
      Result.DaysToFull := Result.VolFree / Result.Total.PerDay;
      Result.FullDate := Upto + Result.DaysToFull;
    end;
  finally
    for i := 0 to High(snaps) do
      snaps[i].Free;
  end;
end;

procedure TrendAxis(MinV, MaxV: Int64; out Lo, Hi, Step: Double);
var
  u, raw, m: Double;
begin
  if MaxV < MinV then
    MaxV := MinV;
  raw := (MaxV - MinV) / 4;
  if raw < 1 then
    raw := Max(1, MaxV / 20);
  u := 1;
  while raw / u >= 100 do
    u := u * 1024;
  m := raw / u;
  // 1, 2, 5 × 10^k
  Step := Power(10, Floor(Log10(m)));
  if m / Step > 5 then
    Step := Step * 10
  else if m / Step > 2 then
    Step := Step * 5
  else if m / Step > 1 then
    Step := Step * 2;
  if Step >= 1000 then   // 1000 MB → 1 GB
  begin
    Step := 1;
    u := u * 1024;
  end;
  Step := Step * u;
  Lo := Floor(MinV / Step) * Step;
  Hi := Ceil(MaxV / Step) * Step;
  if Hi <= Lo then
    Hi := Lo + Step;
end;

procedure TrendBounds(const S: array of TTrendSeries; out T0, T1: TDateTime; out VMin, VMax: Int64);
var
  i, j: Integer;
  first: Boolean;
begin
  first := True;
  T0 := 0; T1 := 0; VMin := 0; VMax := 0;
  for i := 0 to High(S) do
    for j := 0 to High(S[i].Pts) do
    begin
      if first or (S[i].Pts[j].Time < T0) then T0 := S[i].Pts[j].Time;
      if first or (S[i].Pts[j].Time > T1) then T1 := S[i].Pts[j].Time;
      if first or (S[i].Pts[j].Size < VMin) then VMin := S[i].Pts[j].Size;
      if first or (S[i].Pts[j].Size > VMax) then VMax := S[i].Pts[j].Size;
      first := False;
    end;
end;

function TrendRateText(PerDay: Double): string;
var
  m: Int64;
begin
  m := Round(PerDay * 30);
  if m >= 0 then
    Result := '+' + FmtSize(m)
  else
    Result := '−' + FmtSize(-m);
  Result := Result + _(' / tháng');
end;

function TrendSummary(const T: TTrendInfo): string;
begin
  Result := '';
  if not T.Has then
    Exit;
  Result := Format(_('%d lần quét từ %s: %s → %s'), [T.Count, FmtDateOnly(T.Total.Pts[0].Time), FmtSize(T.Total.First),
    FmtSize(T.Total.Last)]);
  if T.CanRate then
    Result := Result + ' · ' + _('trung bình ') + TrendRateText(T.Total.PerDay)
  else
    Result := Result + ' · ' + Format(_('cần các lần quét cách nhau ≥ %d ngày để tính tốc độ tăng'), [TREND_MIN_DAYS]);
end;

function TrendForecastText(const T: TTrendInfo): string;
begin
  Result := '';
  if not (T.Has and T.CanRate) then
    Exit;
  if T.DaysToFull >= 0 then
  begin
    if T.DaysToFull > 3650 then
      Result := Format(_('Ổ %s còn trống %s – theo tốc độ này còn trên 10 năm mới đầy.'), [T.VolPath, FmtSize(T.VolFree)])
    else
      Result := Format(_('Ổ %s còn trống %s – theo tốc độ này dự kiến đầy sau khoảng %s ngày (%s).'),
        [T.VolPath, FmtSize(T.VolFree), FmtInt(Round(T.DaysToFull)), FormatDateTime('dd"/"mm"/"yyyy', T.FullDate)]);
  end
  else if T.Total.PerDay <= 1024 * 1024 then
    Result := _('Dung lượng không tăng đáng kể – chưa cần dự báo đầy ổ.');
end;

end.
