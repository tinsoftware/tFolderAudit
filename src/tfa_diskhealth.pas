{ tFolderAudit – Sức khoẻ ổ cứng (S.M.A.R.T.): lớp của tFA trên lõi chung tkit_smart.
  • GĐ1 (miễn phí): đọc + đánh giá + kết luận bằng lời (thẻ Ổ đĩa & chia sẻ › Sức khoẻ ổ cứng, tfacli --disk-health).
  • GĐ2 (PRO pfDiskHealth): lịch sử mỗi lần đọc (ConfigDir/disk-health/<serial>.csv – ghi cả khi chưa PRO để có sẵn dữ liệu),
    xu hướng (TB ghi / tháng, tuổi thọ giảm / năm), dự báo ngày chạm TBW / hết tuổi thọ, lỗi mới phát sinh, mức ghi bảo hành
    tự nhập (disk-health.ini [tbw]), cảnh báo + email (akDiskHealth), báo cáo HTML / CSV, lịch "Sức khoẻ ổ cứng".
  Không LCL. }
unit tfa_diskhealth;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tkit_smart, tfa_alerts;

type
  TDiskTrend = record
    Ok: Boolean;               // ≥ 2 lần đọc cách nhau ≥ 1 ngày
    Points: Integer;
    SpanDays: Double;
    First: TDateTime;
    WritePerMonth: Double;     // byte / 30 ngày (-1 = không rõ)
    LifePerYear: Double;       // % tuổi thọ giảm / năm (-1 = không rõ)
    TbwDate: TDateTime;        // ngày dự báo chạm mức ghi bảo hành (0 = không dự báo)
    LifeDate: TDateTime;       // ngày dự báo hết tuổi thọ NAND (0 = không dự báo)
    NewRealloc, NewPending, NewUncorr, NewMedia: Int64;   // phát sinh so với lần đọc trước
    PrevTime: TDateTime;       // lần đọc trước (0 = chưa có)
    WriteSeries: array of record T: TDateTime; V: Int64; end;
  end;

{ nối hàm dịch / định dạng số của tFA vào tkit_smart }
procedure DiskHealthInit;
{ đọc mọi ổ (dữ liệu mẫu khi TFA_DEMO), áp mức ghi bảo hành tự nhập, ghi lịch sử (Record_ = True) }
function ReadDiskHealth(out Err: string; Record_: Boolean = True): TDiskHealthArray;
function DiskTbwUser(const D: TDiskHealth): Double;
procedure SetDiskTbwUser(const D: TDiskHealth; Tb: Double);
function DiskHistoryDir: string;
function DiskTrendOf(const D: TDiskHealth; At: TDateTime): TDiskTrend;
{ các dòng xu hướng / dự báo (tiếng người) – rỗng nếu chưa đủ dữ liệu }
function DiskTrendLines(const D: TDiskHealth; const T: TDiskTrend): TStringArray;
function DiskErrCount(const D: TDiskHealth): Int64;
{ cảnh báo: ổ Nguy hiểm (khẩn) / Cần chú ý, lỗi mới phát sinh, sắp chạm mức ghi bảo hành }
function DiskHealthAlerts(const A: TDiskHealthArray): TAlertArray;
function DiskHealthText(const A: TDiskHealthArray; const Err: string; Trends: Boolean): string;
procedure WriteDiskHealthHtml(const A: TDiskHealthArray; const Err: string; Trends: Boolean; const FileName: string);
procedure WriteDiskHealthCsv(const A: TDiskHealthArray; const FileName: string);
{ ổ cần chú ý / nguy hiểm }
function DiskProblemCount(const A: TDiskHealthArray): Integer;

implementation

uses
  IniFiles, Math, StrUtils, DateUtils, tfa_i18n, tfa_fmt, tfa_profiles, tfa_brand, tfa_sys, tfa_html, tfa_trend;

function Tr(const S: string): string;
begin
  Result := _(S);
end;

function Num(V: Double; Dec: Integer): string;
begin
  Result := FormatFloat(IfThen(Dec > 0, '#,##0.' + DupeString('0', Dec), '#,##0'), V, NumFmt);
end;

procedure DiskHealthInit;
begin
  SmartTranslate := @Tr;
  SmartFmtNum := @Num;
end;

function IniFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'disk-health.ini';
end;

function DiskHistoryDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'disk-health' + PathDelim;
end;

function DiskTbwUser(const D: TDiskHealth): Double;
var
  ini: TIniFile;
begin
  Result := 0;
  if not FileExists(IniFile) then
    Exit;
  ini := TIniFile.Create(IniFile);
  try
    Result := StrToFloatDef(StringReplace(ini.ReadString('tbw', SmartDiskKey(D), ''), ',', '.', []), 0,
      DefaultFormatSettings);
    if Result = 0 then
      Result := StrToFloatDef(ini.ReadString('tbw', SmartDiskKey(D), ''), 0);
  finally
    ini.Free;
  end;
end;

procedure SetDiskTbwUser(const D: TDiskHealth; Tb: Double);
var
  ini: TIniFile;
  fs: TFormatSettings;
begin
  ForceDirectories(ConfigDir);
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  ini := TIniFile.Create(IniFile);
  try
    if Tb > 0 then
      ini.WriteString('tbw', SmartDiskKey(D), FloatToStr(Tb, fs))
    else
      ini.DeleteKey('tbw', SmartDiskKey(D));
  finally
    ini.Free;
  end;
end;

function DiskErrCount(const D: TDiskHealth): Int64;
begin
  Result := Max(D.Realloc, 0) + Max(D.Pending, 0) + Max(D.Uncorr, 0) + Max(D.MediaErr, 0);
end;

{ ---------- lịch sử ---------- }

const
  HIST_HEAD = 'time;temp;power_on_hours;host_writes;host_reads;life_pct;reallocated;pending;uncorrectable;media_errors;crc;status';
  HIST_MAX = 3000;

type
  THistRow = record
    T: TDateTime;
    Temp: Integer;
    Poh, Wr, Rd: Int64;
    Life: Integer;
    Realloc, Pending, Uncorr, Media, Crc: Int64;
    Status: Integer;
  end;
  THistRows = array of THistRow;

function HistFile(const D: TDiskHealth): string;
begin
  Result := DiskHistoryDir + SmartDiskKey(D) + '.csv';
end;

function LoadHist(const D: TDiskHealth): THistRows;
var
  l: TStringList;
  i: Integer;
  p: TStringArray;
  r: THistRow;
  fs: TFormatSettings;
begin
  Result := nil;
  if not FileExists(HistFile(D)) then
    Exit;
  fs := DefaultFormatSettings;
  fs.DateSeparator := '-';
  fs.TimeSeparator := ':';
  fs.ShortDateFormat := 'yyyy-mm-dd';
  fs.LongTimeFormat := 'hh:nn:ss';
  l := TStringList.Create;
  try
    try
      l.LoadFromFile(HistFile(D));
    except
      Exit;
    end;
    for i := 1 to l.Count - 1 do
    begin
      p := l[i].Split([';']);
      if Length(p) < 12 then
        Continue;
      r := Default(THistRow);
      if not TryStrToDateTime(StringReplace(p[0], 'T', ' ', []), r.T, fs) then
        Continue;
      r.Temp := StrToIntDef(p[1], -1);
      r.Poh := StrToInt64Def(p[2], -1);
      r.Wr := StrToInt64Def(p[3], -1);
      r.Rd := StrToInt64Def(p[4], -1);
      r.Life := StrToIntDef(p[5], -1);
      r.Realloc := StrToInt64Def(p[6], -1);
      r.Pending := StrToInt64Def(p[7], -1);
      r.Uncorr := StrToInt64Def(p[8], -1);
      r.Media := StrToInt64Def(p[9], -1);
      r.Crc := StrToInt64Def(p[10], -1);
      r.Status := StrToIntDef(p[11], 0);
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := r;
    end;
  finally
    l.Free;
  end;
end;

procedure AppendHist(const D: TDiskHealth; At: TDateTime);
var
  h: THistRows;
  last: THistRow;
  l: TStringList;
  fn: string;
  changed: Boolean;
begin
  if not D.SmartOk then
    Exit;
  h := LoadHist(D);
  if Length(h) > 0 then
  begin
    last := h[High(h)];
    changed := (last.Realloc <> D.Realloc) or (last.Pending <> D.Pending) or (last.Uncorr <> D.Uncorr) or
      (last.Media <> D.MediaErr) or (last.Status <> Ord(D.Status)) or (last.Life <> D.LifePct);
    // không đổi gì: tối đa một dòng mỗi 6 giờ
    if not changed and (At - last.T < 6 / 24) then
      Exit;
  end;
  fn := HistFile(D);
  ForceDirectories(ExtractFileDir(fn));
  l := TStringList.Create;
  try
    if FileExists(fn) then
      try
        l.LoadFromFile(fn);
      except
        l.Clear;
      end;
    if (l.Count = 0) or (l[0] <> HIST_HEAD) then
    begin
      l.Clear;
      l.Add(HIST_HEAD);
    end;
    l.Add(FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', At) + ';' + IntToStr(D.TempC) + ';' + IntToStr(D.PowerOnHours) + ';' +
      IntToStr(D.HostWrites) + ';' + IntToStr(D.HostReads) + ';' + IntToStr(D.LifePct) + ';' + IntToStr(D.Realloc) + ';' +
      IntToStr(D.Pending) + ';' + IntToStr(D.Uncorr) + ';' + IntToStr(D.MediaErr) + ';' + IntToStr(D.Crc) + ';' +
      IntToStr(Ord(D.Status)));
    while l.Count > HIST_MAX + 1 do
      l.Delete(1);
    try
      l.SaveToFile(fn);
    except
    end;
  finally
    l.Free;
  end;
end;

function DiskTrendOf(const D: TDiskHealth; At: TDateTime): TDiskTrend;
var
  h: THistRows;
  i, n, iw0, il0: Integer;
  prev: THistRow;
  days, remain: Double;

  function Delta(Cur, Old: Int64): Int64;
  begin
    if (Cur >= 0) and (Old >= 0) and (Cur > Old) then
      Result := Cur - Old
    else
      Result := 0;
  end;

begin
  Result := Default(TDiskTrend);
  Result.WritePerMonth := -1;
  Result.LifePerYear := -1;
  h := LoadHist(D);
  // bỏ dòng của chính lần đọc này (ghi trong vòng 1 phút)
  n := Length(h);
  while (n > 0) and (Abs(At - h[n - 1].T) < 1 / 1440) do
    Dec(n);
  if n > 0 then
  begin
    prev := h[n - 1];
    Result.PrevTime := prev.T;
    Result.NewRealloc := Delta(D.Realloc, prev.Realloc);
    Result.NewPending := Delta(D.Pending, prev.Pending);
    Result.NewUncorr := Delta(D.Uncorr, prev.Uncorr);
    Result.NewMedia := Delta(D.MediaErr, prev.Media);
  end;
  Result.Points := n + 1;
  // chuỗi dữ liệu đã ghi (vẽ biểu đồ) – tối đa 400 điểm gần nhất + hiện tại
  for i := Max(0, n - 400) to n - 1 do
    if h[i].Wr >= 0 then
    begin
      SetLength(Result.WriteSeries, Length(Result.WriteSeries) + 1);
      Result.WriteSeries[High(Result.WriteSeries)].T := h[i].T;
      Result.WriteSeries[High(Result.WriteSeries)].V := h[i].Wr;
    end;
  if D.HostWrites >= 0 then
  begin
    SetLength(Result.WriteSeries, Length(Result.WriteSeries) + 1);
    Result.WriteSeries[High(Result.WriteSeries)].T := At;
    Result.WriteSeries[High(Result.WriteSeries)].V := D.HostWrites;
  end;
  if n = 0 then
    Exit;
  Result.First := h[0].T;
  Result.SpanDays := At - h[0].T;
  // tốc độ: điểm cũ nhất trong 365 ngày gần nhất
  iw0 := -1;
  il0 := -1;
  for i := 0 to n - 1 do
    if At - h[i].T <= 365 then
    begin
      if (iw0 < 0) and (h[i].Wr >= 0) then
        iw0 := i;
      if (il0 < 0) and (h[i].Life >= 0) then
        il0 := i;
    end;
  if iw0 >= 0 then
  begin
    Result.First := h[iw0].T;
    days := At - h[iw0].T;
    Result.SpanDays := days;
    if (days >= 1) and (D.HostWrites >= h[iw0].Wr) then
    begin
      Result.Ok := True;
      Result.WritePerMonth := (D.HostWrites - h[iw0].Wr) / days * 30;
      if (D.Tbw > 0) and (Result.WritePerMonth > 0) then
      begin
        remain := D.Tbw * 1e12 - D.HostWrites;
        if remain > 0 then
          Result.TbwDate := At + remain / (Result.WritePerMonth / 30)
        else
          Result.TbwDate := At;
      end;
    end;
  end;
  if (il0 >= 0) and (D.LifePct >= 0) then
  begin
    days := At - h[il0].T;
    if days >= 7 then
    begin
      Result.Ok := True;
      Result.LifePerYear := (h[il0].Life - D.LifePct) / days * 365;
      if Result.LifePerYear > 0.01 then
        Result.LifeDate := At + D.LifePct / Result.LifePerYear * 365
      else if Result.LifePerYear < 0 then
        Result.LifePerYear := 0;
    end;
  end;
end;

function MonthText(D: TDateTime): string;
begin
  Result := FormatDateTime('mm"/"yyyy', D);
end;

function DiskTrendLines(const D: TDiskHealth; const T: TDiskTrend): TStringArray;

  procedure Add(const S: string);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := S;
  end;

var
  n: Int64;
begin
  Result := nil;
  n := T.NewRealloc + T.NewPending + T.NewUncorr + T.NewMedia;
  if (n > 0) and (T.PrevTime > 0) then
    Add(Format(_('Lỗi MỚI phát sinh từ lần đọc %s: %s'), [FmtDate(T.PrevTime),
      Trim(IfThen(T.NewRealloc > 0, Format(_('+%d sector thay thế '), [T.NewRealloc])) +
      IfThen(T.NewPending > 0, Format(_('+%d sector chờ thay '), [T.NewPending])) +
      IfThen(T.NewUncorr > 0, Format(_('+%d lỗi không sửa được '), [T.NewUncorr])) +
      IfThen(T.NewMedia > 0, Format(_('+%d lỗi media'), [T.NewMedia])))]));
  if not T.Ok then
  begin
    if T.Points <= 1 then
      Add(_('Xu hướng: cần thêm lần đọc (tFolderAudit ghi lại mỗi lần đọc – đặt lịch "Sức khoẻ ổ cứng" để theo dõi).'))
    else if T.SpanDays < 1 then
      Add(Format(_('Xu hướng: mới có %d lần đọc trong %s ngày – cần cách nhau ít nhất 1 ngày.'), [T.Points,
        Num(T.SpanDays, 1)]))
    else
      Add(Format(_('Theo dõi từ %s (%d lần đọc)'), [FmtDateOnly(T.First), T.Points]));
    Exit;
  end;
  if T.WritePerMonth >= 0 then
    Add(Format(_('Ghi trung bình %s / tháng (theo dõi từ %s)'), [SmartFmtBytes(Round(T.WritePerMonth)), FmtDateOnly(T.First)]));
  if T.TbwDate > 0 then
  begin
    if T.TbwDate <= Now + 1 then
      Add(Format(_('Đã chạm mức ghi bảo hành %s TBW'), [Num(D.Tbw, 0)]))
    else
      Add(Format(_('Dự báo chạm mức ghi bảo hành %s TBW: khoảng %s (%s ngày nữa)'), [Num(D.Tbw, 0), MonthText(T.TbwDate),
        Num(T.TbwDate - Now, 0)]));
  end
  else if (D.Kind in [dkSsd, dkNvme]) and (D.Tbw <= 0) then
    Add(_('Chưa rõ mức ghi bảo hành (TBW) của model này – nhập ở nút "Mức ghi bảo hành…" để dự báo.'));
  if T.LifePerYear >= 0 then
  begin
    if T.LifeDate > 0 then
      Add(Format(_('Tuổi thọ NAND giảm %s%% / năm – dự báo hết khoảng %s'), [Num(T.LifePerYear, 1), MonthText(T.LifeDate)]))
    else
      Add(_('Tuổi thọ NAND chưa giảm trong thời gian theo dõi'));
  end;
end;

{ ---------- đọc ---------- }

function ReadDiskHealth(out Err: string; Record_: Boolean): TDiskHealthArray;
var
  i: Integer;
  tb: Double;
  at: TDateTime;
begin
  if (GetEnvironmentVariable('TFA_DEMO') <> '') and (GetEnvironmentVariable('TKIT_SMARTCTL_JSON') = '') then
  begin
    Result := SmartDemo;
    Err := '';
  end
  else
    Result := SmartReadAll(Err);
  at := Now;
  for i := 0 to High(Result) do
  begin
    tb := DiskTbwUser(Result[i]);
    if tb > 0 then
    begin
      Result[i].Tbw := tb;
      Result[i].TbwUser := True;
      SmartEvaluate(Result[i]);
    end;
    if Record_ then
      AppendHist(Result[i], at);
  end;
end;

function DiskProblemCount(const A: TDiskHealthArray): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(A) do
    if A[i].Status in [dsCaution, dsBad] then
      Inc(Result);
end;

function DiskTitle(const D: TDiskHealth): string;
begin
  Result := D.Model;
  if D.Letters <> '' then
    Result := Result + ' (' + D.Letters + ')';
end;

function DiskHealthAlerts(const A: TDiskHealthArray): TAlertArray;
var
  i, j: Integer;
  t: TDiskTrend;
  det, k: string;
  lines: TStringArray;
  used: Double;
begin
  Result := nil;
  for i := 0 to High(A) do
  begin
    if not A[i].SmartOk then
      Continue;
    k := SmartDiskKey(A[i]);
    t := DiskTrendOf(A[i], Now);
    det := A[i].Verdict + LineEnding;
    for j := 0 to High(A[i].Findings) do
      if A[i].Findings[j].Level in [dsCaution, dsBad] then
        det := det + '• ' + A[i].Findings[j].Text + LineEnding;
    lines := DiskTrendLines(A[i], t);
    for j := 0 to High(lines) do
      det := det + '• ' + lines[j] + LineEnding;
    det := det + Format(_('Máy: %s · %s · serial %s'), [MachineName, A[i].Device, A[i].Serial]);
    if A[i].Status = dsBad then
      AddAlert(Result, akDiskHealth, alCritical, 'smart:' + k, 1000 + DiskErrCount(A[i]),
        Format(_('Ổ cứng %s: NGUY HIỂM – sao lưu ngay'), [DiskTitle(A[i])]), det)
    else if A[i].Status = dsCaution then
      AddAlert(Result, akDiskHealth, alWarn, 'smart:' + k, 100 + DiskErrCount(A[i]),
        Format(_('Ổ cứng %s: cần chú ý'), [DiskTitle(A[i])]), det)
    else if t.NewRealloc + t.NewPending + t.NewUncorr + t.NewMedia > 0 then
      AddAlert(Result, akDiskHealth, alWarn, 'smart:' + k, 100 + DiskErrCount(A[i]),
        Format(_('Ổ cứng %s: phát sinh lỗi mới'), [DiskTitle(A[i])]), det);
    // mức ghi bảo hành
    if (A[i].Tbw > 0) and (A[i].HostWrites > 0) then
    begin
      used := A[i].HostWrites / (A[i].Tbw * 1e12) * 100;
      if (used >= 90) or ((t.TbwDate > 0) and (t.TbwDate - Now <= 90)) then
        AddAlert(Result, akDiskHealth, alWarn, 'smart-tbw:' + k, Round(used),
          Format(_('Ổ cứng %s: đã ghi %s%% mức ghi bảo hành'), [DiskTitle(A[i]), Num(used, 0)]),
          Format(_('Đã ghi %s / %s TBW.'), [SmartFmtBytes(A[i].HostWrites), Num(A[i].Tbw, 0)]) +
          IfThen(t.TbwDate > Now + 1, ' ' + Format(_('Dự báo chạm mức bảo hành khoảng %s.'), [MonthText(t.TbwDate)])) +
          LineEnding + _('Nên lên kế hoạch thay ổ.'));
    end;
  end;
end;

{ ---------- văn bản (dòng lệnh) ---------- }

function DiskHealthText(const A: TDiskHealthArray; const Err: string; Trends: Boolean): string;
var
  i, j: Integer;
  sb: TStringList;
  t: TDiskTrend;
  lines: TStringArray;
  s: string;
begin
  sb := TStringList.Create;
  try
    sb.Add(Format(_('Sức khoẻ ổ cứng – %s – %s'), [MachineName, FmtDate(Now)]));
    if Err <> '' then
      sb.Add('! ' + Err);
    for i := 0 to High(A) do
    begin
      sb.Add('');
      s := Format('[%s] %s', [SmartStatusName(A[i].Status), A[i].Model]);
      if A[i].Letters <> '' then
        s := s + ' (' + A[i].Letters + ')';
      sb.Add(s);
      sb.Add('    ' + SmartKindName(A[i]) + ' · ' + SmartFmtBytes(A[i].Size) + ' · ' + A[i].Device +
        IfThen(A[i].Serial <> '', ' · serial ' + A[i].Serial) + IfThen(A[i].Firmware <> '', ' · fw ' + A[i].Firmware));
      if A[i].SmartOk then
      begin
        s := '';
        if A[i].LifePct >= 0 then
          s := s + ' · ' + Format(_('Tuổi thọ %d%%'), [A[i].LifePct]);
        if A[i].TempC >= 0 then
          s := s + ' · ' + IntToStr(A[i].TempC) + ' °C';
        if A[i].PowerOnHours >= 0 then
          s := s + ' · ' + SmartFmtHours(A[i].PowerOnHours);
        if A[i].HostWrites >= 0 then
          s := s + ' · ' + _('đã ghi ') + SmartFmtBytes(A[i].HostWrites) + IfThen(A[i].Tbw > 0, ' / ' + Num(A[i].Tbw, 0) + ' TBW');
        if s <> '' then
          sb.Add('    ' + Copy(s, Length(' · ') + 1, MaxInt));
      end;
      sb.Add('    => ' + A[i].Verdict);
      for j := 0 to High(A[i].Findings) do
        sb.Add('       ' + IfThen(A[i].Findings[j].Level in [dsCaution, dsBad], '! ', '- ') + A[i].Findings[j].Text);
      if Trends and A[i].SmartOk then
      begin
        t := DiskTrendOf(A[i], Now);
        lines := DiskTrendLines(A[i], t);
        for j := 0 to High(lines) do
          sb.Add('       ~ ' + lines[j]);
      end;
    end;
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

{ ---------- CSV ---------- }

procedure WriteDiskHealthCsv(const A: TDiskHealthArray; const FileName: string);
var
  l: TStringList;
  i: Integer;
  sep: Char;

  function C(const S: string): string;
  begin
    Result := CsvField(S, sep);
  end;

  function N(V: Int64): string;
  begin
    if V < 0 then
      Result := ''
    else
      Result := IntToStr(V);
  end;

begin
  sep := ';';
  l := TStringList.Create;
  try
    l.Add(_('Máy;Thiết bị;Ổ;Model;Serial;Firmware;Loại;Dung lượng (byte);Trạng thái;Kết luận;Tuổi thọ (%);Nhiệt độ (°C);Giờ chạy;Số lần bật;Đã ghi (byte);Đã đọc (byte);TBW (TB);Sector thay thế;Sector chờ thay;Lỗi không sửa được;Lỗi media;Lỗi cáp CRC;Mất điện đột ngột'));
    for i := 0 to High(A) do
      l.Add(C(MachineName) + sep + C(A[i].Device) + sep + C(A[i].Letters) + sep + C(A[i].Model) + sep + C(A[i].Serial) + sep +
        C(A[i].Firmware) + sep + C(SmartKindName(A[i])) + sep + IntToStr(A[i].Size) + sep + C(SmartStatusName(A[i].Status)) + sep +
        C(A[i].Verdict) + sep + N(A[i].LifePct) + sep + N(A[i].TempC) + sep + N(A[i].PowerOnHours) + sep + N(A[i].PowerCycles) + sep +
        N(A[i].HostWrites) + sep + N(A[i].HostReads) + sep + IfThen(A[i].Tbw > 0, IntToStr(Round(A[i].Tbw)), '') + sep +
        N(A[i].Realloc) + sep + N(A[i].Pending) + sep + N(A[i].Uncorr) + sep + N(A[i].MediaErr) + sep + N(A[i].Crc) + sep +
        N(A[i].Unsafe));
    l.WriteBOM := True;
    l.SaveToFile(FileName, TEncoding.UTF8);
  finally
    l.Free;
  end;
end;

{ ---------- HTML ---------- }

function StatusColor(S: TDiskStatus): string;
begin
  case S of
    dsGood: Result := '#15803D';
    dsCaution: Result := '#B45309';
    dsBad: Result := '#DC2626';
  else
    Result := '#64748B';
  end;
end;

procedure WriteDiskHealthHtml(const A: TDiskHealthArray; const Err: string; Trends: Boolean; const FileName: string);
var
  h: TStringList;
  i, j, nBad, nWarn: Integer;
  t: TDiskTrend;
  lines: TStringArray;
  ser: array of TTrendSeries;

  procedure W(const S: string);
  begin
    h.Add(S);
  end;

  function Kpi(const V, L: string; const Cls: string = ''): string;
  begin
    Result := '<div class="kpi"><div class="v' + IfThen(Cls <> '', ' ' + Cls) + '">' + V + '</div><div class="l">' + L + '</div></div>';
  end;

begin
  nBad := 0;
  nWarn := 0;
  for i := 0 to High(A) do
    if A[i].Status = dsBad then
      Inc(nBad)
    else if A[i].Status = dsCaution then
      Inc(nWarn);
  h := TStringList.Create;
  try
    W('<!doctype html>');
    W('<html lang="' + CurLang + '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
    W('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
    W('<title>' + HtmlEsc(_('Báo cáo sức khoẻ ổ cứng') + ' – ' + MachineName) + '</title>');
    W('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
    W('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
    W('<style>' + ReportCss +
      '.disk{border:1px solid var(--ln);border-radius:12px;margin:14px 0;break-inside:avoid-page;overflow:hidden}' +
      '.disk .dh{display:flex;flex-wrap:wrap;align-items:center;gap:6px 14px;padding:10px 14px;background:#F8FAFC;border-bottom:1px solid var(--ln)}' +
      '.disk .dh b{font:700 16px "Chakra Petch","Exo 2",sans-serif;color:var(--ink)}.disk .bd{padding:10px 14px}' +
      '.st{display:inline-block;padding:2px 10px;border-radius:10px;color:#fff;font-weight:700;font-size:12.5px}' +
      '.vd{font-size:14.5px;font-weight:600;margin:4px 0 8px}.fd{margin:0 0 8px 18px;padding:0}.fd li{margin:2px 0}' +
      '.fd li.w{color:#B45309;font-weight:600}.fd li.b{color:#DC2626;font-weight:700}.tr{color:#1D4ED8}' +
      '.facts{display:flex;flex-wrap:wrap;gap:4px 18px;font-size:13px;color:var(--mu);margin-bottom:8px}.facts b{color:var(--ink)}' +
      'td.fail{color:#DC2626;font-weight:700}.err{background:#FFFBEB;border:1px solid #FCD34D}</style></head><body><div class="page">');
    W('<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
      '</span></div><div class="tg">' + _(AppTagline) + '</div></div></header>');
    W('<h1>' + _('Báo cáo sức khoẻ ổ cứng (S.M.A.R.T.)') + '</h1>');
    W('<div class="meta"><span>' + _('Máy:') + ' <b>' + HtmlEsc(MachineName) + '</b></span><span>' + _('Thời điểm đọc:') + ' <b>' +
      FmtDate(Now) + '</b></span><span>' + _('Số ổ:') + ' <b>' + IntToStr(Length(A)) + '</b></span></div>');
    W('<div class="kpis">' + Kpi(IntToStr(Length(A) - nBad - nWarn), _('Ổ khoẻ / chưa rõ')) +
      Kpi(IntToStr(nWarn), _('Cần chú ý'), IfThen(nWarn > 0, 'up')) + Kpi(IntToStr(nBad), _('Nguy hiểm'), IfThen(nBad > 0, 'dn')) + '</div>');
    if Err <> '' then
      W('<section class="card err">' + HtmlEsc(Err) + '</section>');
    for i := 0 to High(A) do
    begin
      W('<section class="disk"><div class="dh"><span class="st" style="background:' + StatusColor(A[i].Status) + '">' +
        HtmlEsc(SmartStatusName(A[i].Status)) + '</span><b>' + HtmlEsc(A[i].Model) + '</b><span>' + HtmlEsc(A[i].Letters) +
        '</span><span class="mu">' + HtmlEsc(SmartKindName(A[i])) + ' · ' + SmartFmtBytes(A[i].Size) + '</span></div><div class="bd">');
      W('<div class="vd" style="color:' + StatusColor(A[i].Status) + '">' + HtmlEsc(A[i].Verdict) + '</div>');
      W('<div class="facts"><span>' + _('Thiết bị') + ' <b>' + HtmlEsc(A[i].Device) + '</b></span>' +
        IfThen(A[i].Serial <> '', '<span>Serial <b>' + HtmlEsc(A[i].Serial) + '</b></span>') +
        IfThen(A[i].Firmware <> '', '<span>Firmware <b>' + HtmlEsc(A[i].Firmware) + '</b></span>') +
        IfThen(A[i].LifePct >= 0, '<span>' + _('Tuổi thọ') + ' <b>' + IntToStr(A[i].LifePct) + '%</b></span>') +
        IfThen(A[i].TempC >= 0, '<span>' + _('Nhiệt độ') + ' <b>' + IntToStr(A[i].TempC) + ' °C</b></span>') +
        IfThen(A[i].PowerOnHours >= 0, '<span>' + _('Đã chạy') + ' <b>' + HtmlEsc(SmartFmtHours(A[i].PowerOnHours)) + '</b></span>') +
        IfThen(A[i].HostWrites >= 0, '<span>' + _('Đã ghi') + ' <b>' + SmartFmtBytes(A[i].HostWrites) +
        IfThen(A[i].Tbw > 0, ' / ' + Num(A[i].Tbw, 0) + ' TBW') + '</b></span>') +
        IfThen(A[i].HostReads >= 0, '<span>' + _('Đã đọc') + ' <b>' + SmartFmtBytes(A[i].HostReads) + '</b></span>') + '</div>');
      W('<ul class="fd">');
      for j := 0 to High(A[i].Findings) do
        W('<li' + IfThen(A[i].Findings[j].Level = dsBad, ' class="b"', IfThen(A[i].Findings[j].Level = dsCaution, ' class="w"')) + '>' +
          HtmlEsc(A[i].Findings[j].Text) + '</li>');
      if Trends and A[i].SmartOk then
      begin
        t := DiskTrendOf(A[i], Now);
        lines := DiskTrendLines(A[i], t);
        for j := 0 to High(lines) do
          W('<li class="tr">' + HtmlEsc(lines[j]) + '</li>');
      end;
      W('</ul>');
      if Trends and A[i].SmartOk and (Length(t.WriteSeries) >= 3) then
      begin
        SetLength(ser, 1);
        ser[0] := Default(TTrendSeries);
        ser[0].Name := _('Dữ liệu đã ghi');
        SetLength(ser[0].Pts, Length(t.WriteSeries));
        for j := 0 to High(t.WriteSeries) do
        begin
          ser[0].Pts[j].Time := t.WriteSeries[j].T;
          ser[0].Pts[j].Size := t.WriteSeries[j].V;
        end;
        W('<h3>' + _('Dữ liệu đã ghi theo thời gian') + '</h3>' + TrendSvg(ser, True));
      end;
      if Length(A[i].Attrs) > 0 then
      begin
        W('<details><summary>' + _('Bảng thuộc tính S.M.A.R.T.') + '</summary><div class="tw"><table><thead><tr>' +
          IfThen(A[i].Attrs[0].Id > 0, '<th>ID</th>') + '<th>' + _('Thuộc tính') + '</th>' +
          IfThen(A[i].Attrs[0].Id > 0, '<th class="n">' + _('Hiện tại') + '</th><th class="n">' + _('Tệ nhất') + '</th><th class="n">' +
          _('Ngưỡng') + '</th><th class="n">Raw</th>') + '<th class="n">' + _('Giá trị') + '</th><th>' + _('Ý nghĩa') + '</th></tr></thead><tbody>');
        for j := 0 to High(A[i].Attrs) do
          with A[i].Attrs[j] do
            if Id > 0 then
              W('<tr><td>' + IntToHex(Id, 2) + '</td><td' + IfThen(Failing, ' class="fail"') + '>' + HtmlEsc(Name) + '</td><td class="n">' +
                IntToStr(Cur) + '</td><td class="n">' + IntToStr(Worst) + '</td><td class="n">' + IfThen(Thresh >= 0, IntToStr(Thresh), '–') +
                '</td><td class="n">' + IntToHex(Raw, 12) + '</td><td class="n">' + HtmlEsc(Value) + '</td><td class="mu">' +
                HtmlEsc(SmartAttrHelp(Id, A[i].Vendor)) + '</td></tr>')
            else
              W('<tr><td>' + HtmlEsc(Name) + '</td><td class="n">' + HtmlEsc(Value) + '</td><td></td></tr>');
        W('</tbody></table></div></details>');
      end;
      if A[i].Err <> '' then
        W('<p class="mu">' + HtmlEsc(A[i].Err) + '</p>');
      W('</div></section>');
    end;
    W('<section class="card"><h2>' + _('Đọc kết quả thế nào?') + '</h2><ul class="adv">' +
      '<li>' + _('<b>Tốt</b>: chưa có lỗi. Ổ đã ghi gần mức bảo hành (TBW) hoặc chạy trên 5 năm thì vẫn nên lên kế hoạch thay.') + '</li>' +
      '<li>' + _('<b>Cần chú ý</b>: đã có sector / khối hỏng, lỗi đọc, quá nóng hoặc tuổi thọ thấp – sao lưu và theo dõi, lỗi còn tăng thì thay.') + '</li>' +
      '<li>' + _('<b>Nguy hiểm</b>: ổ tự báo vượt ngưỡng hỏng, sector chờ thay nhiều, NVMe báo nghiêm trọng – sao lưu ngay và thay ổ.') + '</li>' +
      '<li>' + _('Chỉ đọc S.M.A.R.T. – tFolderAudit không chạy self-test, không ghi gì lên ổ. Ổ sau RAID cứng / hộp USB không hỗ trợ thì không đọc được.') + '</li>' +
      '<li>' + _('Mức ghi bảo hành (TBW) lấy theo thông số công bố của hãng (tham khảo) hoặc do bạn nhập.') + '</li></ul></section>');
    W('<footer class="ft">' + HtmlEsc(AppName + ' ' + AppVersion) + ' · tinsoftware.net</footer></div></body></html>');
    h.SaveToFile(FileName, TEncoding.UTF8);
  finally
    h.Free;
  end;
end;

end.
