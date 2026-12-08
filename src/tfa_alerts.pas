{ tFolderAudit – cảnh báo theo ngưỡng (PRO) + soạn email báo cáo / cảnh báo.
  Kiểm tra sau mỗi lần quét (giao diện, dòng lệnh --alerts / --mail, lịch của bản máy chủ):
    • Ổ đĩa sắp đầy: đã dùng ≥ X% hoặc dự báo đầy trong ≤ N ngày (theo xu hướng dung lượng)
    • Tăng đột biến: tổng dung lượng tăng ≥ X% hoặc ≥ Y GB so với lần quét trước (cả bộ & từng nguồn)
    • Nhóm dữ liệu / thư mục vượt hạn mức: "Kế toán = 500 GB; Du an\2026 = 2 TB" – báo khi chạm X% hoặc vượt
    • Dấu hiệu mã độc tống tiền (kiểm tra nhanh của thẻ Bảo mật) – khẩn
  Cấu hình ở mail.ini, mục [alerts]. Không phụ thuộc LCL. }
unit tfa_alerts;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_report;

type
  TAlertCfg = record
    DiskOn: Boolean;
    DiskPct: Integer;      // % đã dùng
    FullDays: Integer;     // dự báo đầy trong ≤ N ngày (0 = không xét)
    GrowOn: Boolean;
    GrowPct: Integer;      // 0 = không xét
    GrowGB: Integer;       // 0 = không xét
    GrowMinMB: Integer;    // % chỉ tính khi tăng ít nhất ngần này MB (tránh báo thư mục nhỏ)
    QuotaOn: Boolean;
    Quotas: string;        // "tên / đường dẫn = 500 GB; …"
    QuotaWarnPct: Integer; // báo trước khi chạm X% hạn mức
    RansomOn: Boolean;
  end;

  TAlertKind = (akDisk, akFull, akGrow, akQuota, akRansom);
  TAlertLevel = (alCritical, alWarn);

  TAlert = record
    Kind: TAlertKind;
    Level: TAlertLevel;
    Title, Detail: string;
  end;
  TAlertArray = array of TAlert;

  { cách gửi email sau khi quét }
  TMailMode = (mmNever, mmAlways, mmAlert);

  TQuotaItem = record
    Key: string;
    Limit: Int64;
  end;
  TQuotaArray = array of TQuotaItem;

function DefaultAlertCfg: TAlertCfg;
function LoadAlertCfg: TAlertCfg;
procedure SaveAlertCfg(const C: TAlertCfg);
function ParseQuotas(const S: string; out Bad: string): TQuotaArray;
function AlertKindName(K: TAlertKind): string;
{ kiểm tra ngưỡng; Sources = thư mục gốc của từng nguồn (một nguồn: [Root.FullPath]); PrevSnap = ảnh chụp lần trước ('' nếu chưa có) }
function EvaluateAlerts(Root: TDirNode; const Units: TUnitRowArray; const Cfg: TAlertCfg; ScanEnd: TDateTime;
  const PrevSnap: string): TAlertArray;
function HasCritical(const A: TAlertArray): Boolean;
function AlertsText(const A: TAlertArray): string;
function MailModeFromText(const S: string; out M: TMailMode): Boolean;
function MailModeName(M: TMailMode): string;
{ soạn email sau lần quét }
procedure ComposeScanMail(const ScanPath: string; Root: TDirNode; ScanEnd: TDateTime; ScanMs: QWord;
  const A: TAlertArray; const Files: array of string; out Subject, TextBody, HtmlBody: string);

implementation

uses
  IniFiles, Math, StrUtils, tfa_fmt, tfa_i18n, tfa_brand, tfa_sys, tfa_trend, tfa_snapshot, tfa_sec, tfa_dup,
  tfa_mail;

function DefaultAlertCfg: TAlertCfg;
begin
  Result := Default(TAlertCfg);
  Result.DiskOn := True;
  Result.DiskPct := 90;
  Result.FullDays := 30;
  Result.GrowOn := True;
  Result.GrowPct := 20;
  Result.GrowGB := 50;
  Result.GrowMinMB := 100;
  Result.QuotaOn := True;
  Result.QuotaWarnPct := 90;
  Result.RansomOn := True;
end;

function LoadAlertCfg: TAlertCfg;
var
  ini: TIniFile;
begin
  Result := DefaultAlertCfg;
  if not FileExists(MailIniFile) then
    Exit;
  ini := TIniFile.Create(MailIniFile);
  try
    Result.DiskOn := ini.ReadBool('alerts', 'disk', Result.DiskOn);
    Result.DiskPct := EnsureRange(ini.ReadInteger('alerts', 'diskpct', Result.DiskPct), 1, 100);
    Result.FullDays := Max(0, ini.ReadInteger('alerts', 'fulldays', Result.FullDays));
    Result.GrowOn := ini.ReadBool('alerts', 'grow', Result.GrowOn);
    Result.GrowPct := Max(0, ini.ReadInteger('alerts', 'growpct', Result.GrowPct));
    Result.GrowGB := Max(0, ini.ReadInteger('alerts', 'growgb', Result.GrowGB));
    Result.GrowMinMB := Max(0, ini.ReadInteger('alerts', 'growminmb', Result.GrowMinMB));
    Result.QuotaOn := ini.ReadBool('alerts', 'quota', Result.QuotaOn);
    Result.Quotas := ini.ReadString('alerts', 'quotas', '');
    Result.QuotaWarnPct := EnsureRange(ini.ReadInteger('alerts', 'quotawarn', Result.QuotaWarnPct), 1, 100);
    Result.RansomOn := ini.ReadBool('alerts', 'ransom', Result.RansomOn);
  finally
    ini.Free;
  end;
end;

procedure SaveAlertCfg(const C: TAlertCfg);
var
  ini: TIniFile;
begin
  ForceDirectories(ExtractFileDir(MailIniFile));
  ini := TIniFile.Create(MailIniFile);
  try
    ini.WriteBool('alerts', 'disk', C.DiskOn);
    ini.WriteInteger('alerts', 'diskpct', C.DiskPct);
    ini.WriteInteger('alerts', 'fulldays', C.FullDays);
    ini.WriteBool('alerts', 'grow', C.GrowOn);
    ini.WriteInteger('alerts', 'growpct', C.GrowPct);
    ini.WriteInteger('alerts', 'growgb', C.GrowGB);
    ini.WriteInteger('alerts', 'growminmb', C.GrowMinMB);
    ini.WriteBool('alerts', 'quota', C.QuotaOn);
    ini.WriteString('alerts', 'quotas', C.Quotas);
    ini.WriteInteger('alerts', 'quotawarn', C.QuotaWarnPct);
    ini.WriteBool('alerts', 'ransom', C.RansomOn);
    ini.UpdateFile;
  finally
    ini.Free;
  end;
end;

function ParseQuotas(const S: string; out Bad: string): TQuotaArray;
var
  parts: TStringArray;
  p, k, v: string;
  q: Integer;
  lim: Int64;
begin
  Result := nil;
  Bad := '';
  parts := StringReplace(StringReplace(S, #13, '', [rfReplaceAll]), #10, ';', [rfReplaceAll]).Split([';']);
  for p in parts do
  begin
    if Trim(p) = '' then
      Continue;
    q := RPos('=', p);
    if q = 0 then
    begin
      Bad := Trim(p);
      Exit(nil);
    end;
    k := Trim(Copy(p, 1, q - 1));
    v := Trim(Copy(p, q + 1, MaxInt));
    lim := ParseSizeText(v, -1);
    if (k = '') or (lim <= 0) then
    begin
      Bad := Trim(p);
      Exit(nil);
    end;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Key := k;
    Result[High(Result)].Limit := lim;
  end;
end;

function AlertKindName(K: TAlertKind): string;
begin
  case K of
    akDisk: Result := _('Ổ đĩa sắp đầy');
    akFull: Result := _('Dự báo đầy ổ');
    akGrow: Result := _('Tăng đột biến');
    akQuota: Result := _('Vượt hạn mức');
    akRansom: Result := _('Dấu hiệu mã độc tống tiền');
  else
    Result := '';
  end;
end;

function PctText(D, Old: Int64): string;
begin
  if Old <= 0 then
    Result := '+∞'
  else if D * 100.0 / Old >= 1000 then
    Result := '×' + FormatFloat('0.#', (Old + D) / Old)
  else
    Result := FormatFloat('+0.0', D * 100.0 / Old) + '%';
end;

procedure Add(var A: TAlertArray; K: TAlertKind; L: TAlertLevel; const T, D: string);
begin
  SetLength(A, Length(A) + 1);
  A[High(A)].Kind := K;
  A[High(A)].Level := L;
  A[High(A)].Title := T;
  A[High(A)].Detail := D;
end;

{ tìm thư mục theo đường dẫn tương đối (\ hoặc /) }
function FindRel(Root: TDirNode; const Rel: string): TDirNode;
var
  segs: TStringArray;
  s: string;
  i: Integer;
  found: Boolean;
begin
  Result := Root;
  segs := StringReplace(Rel, '/', '\', [rfReplaceAll]).Split(['\']);
  for s in segs do
  begin
    if Trim(s) = '' then
      Continue;
    found := False;
    for i := 0 to Result.DirCount - 1 do
      if SameText(Result.Dirs[i].Name, Trim(s)) then
      begin
        Result := Result.Dirs[i];
        found := True;
        Break;
      end;
    if not found then
      Exit(nil);
  end;
  if Result = Root then
    Result := nil;
end;

{ thư mục gốc của các nguồn: nguồn ảo (quét nhiều nguồn) = các nhánh cấp 1 }
function SourceNodes(Root: TDirNode): TDirNodeArray;
var
  i: Integer;
begin
  Result := nil;
  if Root.IsVirtual then
  begin
    SetLength(Result, Root.DirCount);
    for i := 0 to Root.DirCount - 1 do
      Result[i] := Root.Dirs[i];
  end
  else
  begin
    SetLength(Result, 1);
    Result[0] := Root;
  end;
end;

function EvaluateAlerts(Root: TDirNode; const Units: TUnitRowArray; const Cfg: TAlertCfg; ScanEnd: TDateTime;
  const PrevSnap: string): TAlertArray;
var
  srcs: TDirNodeArray;
  n: TDirNode;
  tot, fr, d, old: Int64;
  vols: TStringList;
  vr: string;
  pct: Double;
  tr: TTrendInfo;
  snap: TSnapshot;
  qs: TQuotaArray;
  bad, nm: string;
  i, k, j: Integer;
  sz: Int64;
  sec: TSecResult;
  so: TSecOptions;
  hits: Int64;
  lst: string;
  lv: TAlertLevel;
begin
  Result := nil;
  srcs := SourceNodes(Root);
  // ổ đĩa
  if Cfg.DiskOn then
  begin
    vols := TStringList.Create;
    try
      vols.Sorted := True;
      vols.Duplicates := dupIgnore;
      for n in srcs do
      begin
        vr := PathRoot(n.FullPath);
        if vols.IndexOf(vr) >= 0 then
          Continue;
        vols.Add(vr);
        if GetDiskSpace(n.FullPath, tot, fr) and (tot > 0) then
        begin
          pct := (tot - fr) * 100.0 / tot;
          if pct >= 97 then lv := alCritical else lv := alWarn;
          if pct >= Cfg.DiskPct then
            Add(Result, akDisk, lv,
              Format(_('Ổ %s đã dùng %.0f%%'), [vr, pct]),
              Format(_('Còn trống %s / %s (ngưỡng %d%%).'), [FmtSize(fr), FmtSize(tot), Cfg.DiskPct]));
        end;
      end;
    finally
      vols.Free;
    end;
    if Cfg.FullDays > 0 then
    begin
      tr := LoadTrend(Root.FullPath, ScanEnd, Root.TotalSize);
      if (tr.DaysToFull >= 0) and (tr.DaysToFull <= Cfg.FullDays) then
        Add(Result, akFull, alWarn, Format(_('Ổ %s dự báo đầy trong %s ngày'), [tr.VolPath, FmtInt(Round(tr.DaysToFull))]),
          TrendForecastText(tr));
    end;
  end;
  // tăng đột biến so với lần quét trước
  if Cfg.GrowOn and (PrevSnap <> '') and FileExists(PrevSnap) then
  begin
    snap := TSnapshot.Create;
    try
      if snap.LoadFromFile(PrevSnap) then
      begin
        d := Root.TotalSize - snap.Size;
        old := snap.Size;
        if (d > 0) and (((Cfg.GrowPct > 0) and (old > 0) and (d * 100.0 / old >= Cfg.GrowPct) and
          (d >= Int64(Cfg.GrowMinMB) * 1024 * 1024)) or
          ((Cfg.GrowGB > 0) and (d >= Int64(Cfg.GrowGB) * 1024 * 1024 * 1024))) then
          Add(Result, akGrow, alWarn,
            Format(_('%s tăng %s (%s) so với lần quét trước'), [Root.Name, FmtSize(d),
              PctText(d, old)]),
            Format(_('Lần trước %s (%s) → nay %s.'), [FmtSize(old), FormatDateTime('dd"/"mm"/"yyyy hh:nn', snap.Time),
              FmtSize(Root.TotalSize)]));
        // từng nguồn (quét nhiều nguồn): so với thư mục cấp 1 trong ảnh chụp
        if Root.IsVirtual then
          for n in srcs do
          begin
            k := snap.DirNames.IndexOf(n.Name);
            if k < 0 then
              Continue;
            old := snap.DirSize[PtrInt(snap.DirNames.Objects[k])];
            d := n.TotalSize - old;
            if (d > 0) and (((Cfg.GrowPct > 0) and (old > 0) and (d * 100.0 / old >= Cfg.GrowPct) and
          (d >= Int64(Cfg.GrowMinMB) * 1024 * 1024)) or
              ((Cfg.GrowGB > 0) and (d >= Int64(Cfg.GrowGB) * 1024 * 1024 * 1024))) then
              Add(Result, akGrow, alWarn,
                Format(_('%s tăng %s (%s) so với lần quét trước'), [n.Name, FmtSize(d),
                  PctText(d, old)]),
                Format(_('Lần trước %s → nay %s.'), [FmtSize(old), FmtSize(n.TotalSize)]));
          end;
      end;
    finally
      snap.Free;
    end;
  end;
  // hạn mức
  if Cfg.QuotaOn and (Trim(Cfg.Quotas) <> '') then
  begin
    qs := ParseQuotas(Cfg.Quotas, bad);
    if bad <> '' then
      Add(Result, akQuota, alWarn, _('Hạn mức không hiểu'), bad);
    for i := 0 to High(qs) do
    begin
      sz := -1;
      nm := qs[i].Key;
      for k := 0 to High(Units) do
        if not Units[k].IsRest and not Units[k].Missing and (SameText(Units[k].Title, qs[i].Key) or
          SameText(Units[k].Name, qs[i].Key)) then
        begin
          sz := Units[k].Size;
          if Units[k].Title <> '' then
            nm := Units[k].Title;
          Break;
        end;
      if sz < 0 then
      begin
        n := FindRel(Root, qs[i].Key);
        if n = nil then
          for j := 0 to High(srcs) do
            if SameText(ExcludeTrailingPathDelimiter(srcs[j].FullPath), ExcludeTrailingPathDelimiter(qs[i].Key)) then
              n := srcs[j];
        if n <> nil then
          sz := n.TotalSize;
      end;
      if sz < 0 then
        Continue;
      pct := sz * 100.0 / qs[i].Limit;
      if pct >= 100 then
        Add(Result, akQuota, alCritical, Format(_('%s vượt hạn mức: %s / %s (%.0f%%)'), [nm, FmtSize(sz),
          FmtSize(qs[i].Limit), pct]), '')
      else if pct >= Cfg.QuotaWarnPct then
        Add(Result, akQuota, alWarn, Format(_('%s chạm %.0f%% hạn mức: %s / %s'), [nm, pct, FmtSize(sz),
          FmtSize(qs[i].Limit)]), '');
    end;
  end;
  // mã độc tống tiền
  if Cfg.RansomOn then
  begin
    so := DefaultSecOptions;
    sec := SecQuick(Root, so);
    try
      hits := 0;
      lst := '';
      k := 0;
      for i := 0 to High(sec.Findings) do
        if sec.Findings[i].Cat = SC_RANSOM then
        begin
          Inc(hits, Max(1, sec.Findings[i].Count));
          if k < 10 then
          begin
            lst := lst + LineEnding + '  ' + IfThen(sec.Findings[i].Rel = '', Root.FullPath, sec.Findings[i].Rel) +
              IfThen(sec.Findings[i].Detail <> '', ' – ' + sec.Findings[i].Detail);
            Inc(k);
          end;
        end;
      if hits > 0 then
        Add(Result, akRansom, alCritical, Format(_('Phát hiện %s dấu hiệu mã độc tống tiền'), [FmtInt(hits)]),
          _('Kiểm tra ngay, ngắt máy nghi nhiễm khỏi mạng, KHÔNG trả tiền chuộc; đối chiếu bản sao lưu.') + lst);
    finally
      sec.Free;
    end;
  end;
end;

function HasCritical(const A: TAlertArray): Boolean;
var
  x: TAlert;
begin
  for x in A do
    if x.Level = alCritical then
      Exit(True);
  Result := False;
end;

function AlertsText(const A: TAlertArray): string;
var
  x: TAlert;
begin
  Result := '';
  for x in A do
  begin
    Result := Result + IfThen(x.Level = alCritical, '[!!] ', '[!] ') + AlertKindName(x.Kind) + ': ' + x.Title + LineEnding;
    if x.Detail <> '' then
      Result := Result + '     ' + StringReplace(x.Detail, LineEnding, LineEnding + '     ', [rfReplaceAll]) + LineEnding;
  end;
end;

function MailModeFromText(const S: string; out M: TMailMode): Boolean;
begin
  Result := True;
  if SameText(S, 'always') or (S = '') then
    M := mmAlways
  else if SameText(S, 'alert') or SameText(S, 'alerts') then
    M := mmAlert
  else if SameText(S, 'never') or SameText(S, 'none') then
    M := mmNever
  else
  begin
    M := mmNever;
    Result := False;
  end;
end;

function MailModeName(M: TMailMode): string;
begin
  case M of
    mmAlways: Result := _('Luôn gửi báo cáo');
    mmAlert: Result := _('Chỉ gửi khi có cảnh báo');
  else
    Result := _('Không gửi');
  end;
end;

procedure ComposeScanMail(const ScanPath: string; Root: TDirNode; ScanEnd: TDateTime; ScanMs: QWord;
  const A: TAlertArray; const Files: array of string; out Subject, TextBody, HtmlBody: string);
var
  x: TAlert;
  f, when, sum, clr: string;
  i: Integer;
begin
  when := FormatDateTime('dd"/"mm"/"yyyy hh:nn', ScanEnd);
  if HasCritical(A) then
    Subject := Format(_('KHẨN – %d cảnh báo – %s'), [Length(A), Root.Name])
  else if Length(A) > 0 then
    Subject := Format(_('%d cảnh báo – %s'), [Length(A), Root.Name])
  else
    Subject := Format(_('Báo cáo dung lượng – %s'), [Root.Name]);
  Subject := Subject + ' (' + when + ')';
  sum := Format(_('%s · %s file · %s thư mục · quét %s'), [FmtSize(Root.TotalSize), FmtInt(Root.TotalFiles),
    FmtInt(Root.TotalDirs), FmtDuration(ScanMs)]);
  TextBody := AppName + ' – ' + ScanPath + LineEnding + when + ' · ' + sum + LineEnding + LineEnding;
  if Length(A) > 0 then
    TextBody := TextBody + _('Cảnh báo:') + LineEnding + AlertsText(A) + LineEnding
  else
    TextBody := TextBody + _('Không có cảnh báo nào vượt ngưỡng.') + LineEnding + LineEnding;
  if Length(Files) > 0 then
  begin
    TextBody := TextBody + _('Báo cáo:') + LineEnding;
    for f in Files do
      TextBody := TextBody + '  ' + ExtractFileName(f) + LineEnding;
  end;
  TextBody := TextBody + LineEnding + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · tinsoftware.net';
  HtmlBody := '<!DOCTYPE html><html><body style="font-family:Segoe UI,Arial,sans-serif;font-size:14px;color:#1f2937">' +
    '<div style="border-left:4px solid #0f766e;padding:4px 12px;margin-bottom:12px"><div style="font-size:18px;' +
    'font-weight:bold">' + HtmlEsc(Root.Name) + '</div><div style="color:#6b7280">' + HtmlEsc(ScanPath) + ' · ' +
    HtmlEsc(when) + '</div><div>' + HtmlEsc(sum) + '</div></div>';
  if Length(A) > 0 then
  begin
    HtmlBody := HtmlBody + '<table cellpadding="6" cellspacing="0" style="border-collapse:collapse;width:100%">';
    for x in A do
    begin
      if x.Level = alCritical then clr := '#b91c1c' else clr := '#b45309';
      HtmlBody := HtmlBody + '<tr><td style="border-left:4px solid ' + clr + ';background:#fafafa;vertical-align:top">' +
        '<b style="color:' + clr + '">' + HtmlEsc(AlertKindName(x.Kind)) + '</b><br>' + HtmlEsc(x.Title);
      if x.Detail <> '' then
        HtmlBody := HtmlBody + '<div style="color:#4b5563;white-space:pre-wrap">' + HtmlEsc(x.Detail) + '</div>';
      HtmlBody := HtmlBody + '</td></tr><tr><td style="height:4px"></td></tr>';
    end;
    HtmlBody := HtmlBody + '</table>';
  end
  else
    HtmlBody := HtmlBody + '<p style="color:#047857">' + HtmlEsc(_('Không có cảnh báo nào vượt ngưỡng.')) + '</p>';
  if Length(Files) > 0 then
  begin
    HtmlBody := HtmlBody + '<p><b>' + HtmlEsc(_('Báo cáo:')) + '</b></p><ul>';
    for i := 0 to High(Files) do
      HtmlBody := HtmlBody + '<li>' + HtmlEsc(ExtractFileName(Files[i])) + '</li>';
    HtmlBody := HtmlBody + '</ul>';
  end;
  HtmlBody := HtmlBody + '<p style="color:#9ca3af;font-size:12px">' + HtmlEsc(AppName + ' ' + AppVersion) +
    ' · tinsoftware.net</p></body></html>';
end;

end.
