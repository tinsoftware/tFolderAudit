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
    // chống làm phiền (Cài đặt › Email & cảnh báo)
    RepeatDays: Integer;   // cảnh báo chưa xử lý: nhắc lại sau N ngày (0 = mỗi lần chạy)
    UrgentTo: string;      // cảnh báo KHẨN gửi thêm tới (ngăn cách ;)
    NotifyFail: Boolean;   // báo khi lịch chạy lỗi / không mở được nguồn
    NotifyLate: Boolean;   // báo khi lịch khác không chạy quá 2 chu kỳ
  end;

  TAlertKind = (akDisk, akFull, akGrow, akQuota, akRansom, akPerm, akVerify, akJob, akBackup, akDiskHealth, akRecycle);
  { trạng thái so với lần báo trước (chống gửi lặp) }
  TAlertStatus = (asNew, asWorse, asRepeat, asOngoing);
  TAlertLevel = (alCritical, alWarn);

  TAlert = record
    Kind: TAlertKind;
    Level: TAlertLevel;
    Title, Detail: string;
    Key: string;           // khoá ổn định (VD "disk:D:\") – để biết cảnh báo cũ / mới
    Value: Double;         // số đo (% đã dùng, số dấu hiệu…) – tăng rõ = nặng hơn
    Status: TAlertStatus;
    Recipients: string;    // người nhận riêng (VD trưởng nhóm dữ liệu vượt hạn mức) – thêm vào người nhận chung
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
function AlertStatusName(S: TAlertStatus): string;
procedure AddAlert(var A: TAlertArray; K: TAlertKind; L: TAlertLevel; const Key: string; Value: Double; const T, D: string);
{ chống gửi lặp: so với trạng thái đã lưu của Scope (mã lịch / thư mục) → đặt Status từng cảnh báo; trả về số cảnh báo
  cần báo (mới · nặng hơn · tới hạn nhắc lại). Resolved = cảnh báo lần trước nay không còn. Không ghi gì cho tới khi
  CommitAlertState (gọi sau khi đã gửi thư). }
function ApplyAlertState(const Scope: string; var A: TAlertArray; RepeatDays: Integer; Resolved: TStrings): Integer;
procedure CommitAlertState(const Scope: string; const A: TAlertArray; Notified: Boolean);
function AlertStateFile: string;
{ người nhận theo nhóm dữ liệu (mail.ini, mục [unit-mail]: tên nhóm dữ liệu = địa chỉ;…) – người gọi giải phóng }
function LoadUnitRecipients: TStringList;
procedure SaveUnitRecipients(L: TStrings);
function UnitRecipientsOf(L: TStrings; const UnitTitle: string): string;
{ gộp danh sách địa chỉ (ngăn cách ;), bỏ trùng }
function MergeAddrs(const A, B: string): string;
function MailModeFromText(const S: string; out M: TMailMode): Boolean;
function MailModeName(M: TMailMode): string;
{ soạn email sau lần quét }
procedure ComposeScanMail(const ScanPath: string; Root: TDirNode; ScanEnd: TDateTime; ScanMs: QWord;
  const A: TAlertArray; const Files: array of string; out Subject, TextBody, HtmlBody: string);
{ bản đầy đủ: LinkOnly = chỉ ghi đường dẫn báo cáo (không đính kèm) · Resolved = cảnh báo lần trước nay đã hết ·
  Changes = tóm tắt thay đổi so với lần quét trước (GrowthSummary) }
procedure ComposeScanMailEx(const ScanPath: string; Root: TDirNode; ScanEnd: TDateTime; ScanMs: QWord;
  const A: TAlertArray; const Files: array of string; LinkOnly: Boolean; Resolved: TStrings; const Changes: string;
  out Subject, TextBody, HtmlBody: string);
{ tóm tắt so với lần quét trước: tổng thay đổi + tối đa Top thư mục cấp 1 tăng nhiều nhất ('' nếu chưa có lần trước) }
function GrowthSummary(Root: TDirNode; const PrevSnap: string; Top: Integer = 5): string;

implementation

uses
  IniFiles, Math, StrUtils, tfa_fmt, tfa_i18n, tfa_brand, tfa_sys, tfa_trend, tfa_snapshot, tfa_sec, tfa_dup,
  tfa_mail, tfa_profiles;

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
  Result.RepeatDays := 7;
  Result.NotifyFail := True;
  Result.NotifyLate := True;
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
    Result.RepeatDays := EnsureRange(ini.ReadInteger('alerts', 'repeatdays', Result.RepeatDays), 0, 365);
    Result.UrgentTo := ini.ReadString('alerts', 'urgentto', '');
    Result.NotifyFail := ini.ReadBool('alerts', 'notifyfail', Result.NotifyFail);
    Result.NotifyLate := ini.ReadBool('alerts', 'notifylate', Result.NotifyLate);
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
    ini.WriteInteger('alerts', 'repeatdays', C.RepeatDays);
    ini.WriteString('alerts', 'urgentto', C.UrgentTo);
    ini.WriteBool('alerts', 'notifyfail', C.NotifyFail);
    ini.WriteBool('alerts', 'notifylate', C.NotifyLate);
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
    akPerm: Result := _('Phân quyền');
    akVerify: Result := _('Kiểm tra SHA-256');
    akBackup: Result := _('Sức khoẻ sao lưu');
    akDiskHealth: Result := _('Sức khoẻ ổ đĩa');
    akRecycle: Result := _('Thùng rác');
    akJob: Result := _('Lịch & tác vụ');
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

procedure AddAlert(var A: TAlertArray; K: TAlertKind; L: TAlertLevel; const Key: string; Value: Double; const T, D: string);
begin
  SetLength(A, Length(A) + 1);
  A[High(A)] := Default(TAlert);
  A[High(A)].Kind := K;
  A[High(A)].Level := L;
  A[High(A)].Title := T;
  A[High(A)].Detail := D;
  A[High(A)].Key := Key;
  A[High(A)].Value := Value;
end;

procedure Add(var A: TAlertArray; K: TAlertKind; L: TAlertLevel; const Key: string; Value: Double; const T, D: string);
begin
  AddAlert(A, K, L, Key, Value, T, D);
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
            Add(Result, akDisk, lv, 'disk:' + LowerCase(vr), pct,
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
        Add(Result, akFull, alWarn, 'full:' + LowerCase(tr.VolPath), Cfg.FullDays - tr.DaysToFull, Format(_('Ổ %s dự báo đầy trong %s ngày'), [tr.VolPath, FmtInt(Round(tr.DaysToFull))]),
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
          Add(Result, akGrow, alWarn, 'grow:' + LowerCase(Root.Name) + ':' + FormatDateTime('yyyymmddhhnn', snap.Time), d,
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
              Add(Result, akGrow, alWarn, 'grow:' + LowerCase(n.Name) + ':' + FormatDateTime('yyyymmddhhnn', snap.Time), d,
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
      Add(Result, akQuota, alWarn, 'quota-bad', 0, _('Hạn mức không hiểu'), bad);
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
        Add(Result, akQuota, alCritical, 'quota:' + LowerCase(qs[i].Key), pct, Format(_('%s vượt hạn mức: %s / %s (%.0f%%)'), [nm, FmtSize(sz),
          FmtSize(qs[i].Limit), pct]), '')
      else if pct >= Cfg.QuotaWarnPct then
        Add(Result, akQuota, alWarn, 'quota:' + LowerCase(qs[i].Key), pct, Format(_('%s chạm %.0f%% hạn mức: %s / %s'), [nm, pct, FmtSize(sz),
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
        Add(Result, akRansom, alCritical, 'ransom:' + LowerCase(Root.FullPath), hits, Format(_('Phát hiện %s dấu hiệu mã độc tống tiền'), [FmtInt(hits)]),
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

function AlertStatusName(S: TAlertStatus): string;
begin
  case S of
    asNew: Result := _('mới');
    asWorse: Result := _('nặng hơn');
    asRepeat: Result := _('nhắc lại – chưa xử lý');
  else
    Result := _('vẫn còn');
  end;
end;

function AlertStateFile: string;
begin
  Result := ConfigDir + 'alert_state.ini';
end;

{ mức nặng: đo theo loại – % ổ / hạn mức tăng ≥ 3 điểm, số dấu hiệu / rủi ro tăng, chuyển sang KHẨN }
function Worse(K: TAlertKind; OldLevel, NewLevel: TAlertLevel; OldV, NewV: Double): Boolean;
begin
  if (OldLevel = alWarn) and (NewLevel = alCritical) then
    Exit(True);
  case K of
    akDisk, akQuota: Result := NewV >= OldV + 3;
    akFull: Result := NewV >= OldV + 7;
  else
    Result := NewV > OldV;
  end;
end;

{ số thực trong alert_state.ini: luôn ghi dấu chấm thập phân (không theo ngôn ngữ máy) }
function InvFS: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
  Result.ThousandSeparator := ',';
end;

function IniFloat(X: Double): string;
begin
  Result := FloatToStr(X, InvFS);
end;

{ đọc nhận cả "." lẫn "," (file cũ ghi theo ngôn ngữ máy) }
function IniToFloat(const S: string): Double;
begin
  Result := StrToFloatDef(StringReplace(Trim(S), ',', '.', [rfReplaceAll]), 0, InvFS);
end;

{ khoá INI không được chứa "=" – mã hoá "%" và "=" }
function IniKey(const K: string): string;
begin
  Result := StringReplace(StringReplace(K, '%', '%25', [rfReplaceAll]), '=', '%3D', [rfReplaceAll]);
end;

{ đọc theo khoá đã mã hoá, chưa có thì thử khoá cũ (chưa mã hoá) }
function ReadAlertVal(Ini: TMemIniFile; const Sec, K: string): string;
begin
  Result := Ini.ReadString(Sec, IniKey(K), '');
  if (Result = '') and (IniKey(K) <> K) and (Pos('=', K) = 0) then
    Result := Ini.ReadString(Sec, K, '');
end;

function ApplyAlertState(const Scope: string; var A: TAlertArray; RepeatDays: Integer; Resolved: TStrings): Integer;
var
  ini: TMemIniFile;
  i, k: Integer;
  v: string;
  p: TStringArray;
  lv: TAlertLevel;
  oldV, lastSent: Double;
  keys: TStringList;
  sec: string;
begin
  Result := 0;
  sec := LowerCase(Scope);
  ini := TMemIniFile.Create(AlertStateFile);
  keys := TStringList.Create;
  try
    ini.ReadSection(sec, keys);
    for i := 0 to High(A) do
    begin
      v := ReadAlertVal(ini, sec, A[i].Key);
      if (v = '') or (Copy(A[i].Key, 1, 5) = 'grow:') then
        A[i].Status := asNew
      else
      begin
        // "mức|số đo|lần đầu|lần báo gần nhất|tiêu đề"
        p := v.Split(['|']);
        if Length(p) >= 4 then
        begin
          if p[0] = 'c' then lv := alCritical else lv := alWarn;
          oldV := IniToFloat(p[1]);
          lastSent := IniToFloat(p[3]);
          if Worse(A[i].Kind, lv, A[i].Level, oldV, A[i].Value) then
            A[i].Status := asWorse
          else if (lastSent > 0) and (Now - lastSent >= Max(0, RepeatDays)) then
            A[i].Status := asRepeat
          else if lastSent <= 0 then
            A[i].Status := asNew
          else
            A[i].Status := asOngoing;
        end
        else
          A[i].Status := asNew;
      end;
      if A[i].Status <> asOngoing then
        Inc(Result);
      k := keys.IndexOf(IniKey(A[i].Key));
      if k >= 0 then
        keys.Delete(k);
      k := keys.IndexOf(A[i].Key);   // khoá cũ chưa mã hoá
      if k >= 0 then
        keys.Delete(k);
    end;
    // còn trong trạng thái mà lần này không thấy = đã hết (đã xử lý)
    if Resolved <> nil then
      for i := 0 to keys.Count - 1 do
      begin
        p := ini.ReadString(sec, keys[i], '').Split(['|']);
        if (Length(p) >= 5) and (Copy(keys[i], 1, 5) <> 'grow:') then
          Resolved.Add(p[4]);
      end;
  finally
    keys.Free;
    ini.Free;
  end;
end;

procedure CommitAlertState(const Scope: string; const A: TAlertArray; Notified: Boolean);
var
  ini: TMemIniFile;
  i, k: Integer;
  keys: TStringList;
  found: Boolean;
  v, sec, first, sent: string;
  p: TStringArray;
begin
  sec := LowerCase(Scope);
  ForceDirectories(ExtractFileDir(AlertStateFile));
  ini := TMemIniFile.Create(AlertStateFile);
  try
    v := '';
    first := IniFloat(Now);
    for i := 0 to High(A) do
    begin
      if Copy(A[i].Key, 1, 5) = 'grow:' then
        Continue;
      p := ReadAlertVal(ini, sec, A[i].Key).Split(['|']);
      if Length(p) >= 4 then
      begin
        first := p[2];
        sent := p[3];
      end
      else
      begin
        first := IniFloat(Now);
        sent := '0';
      end;
      // chỉ cập nhật số đo khi đã báo (để "nặng hơn" so với lần đã báo, không trôi dần)
      if Notified and (A[i].Status <> asOngoing) then
        sent := IniFloat(Now);
      if (A[i].Status = asOngoing) and (Length(p) >= 2) then
        v := p[0] + '|' + p[1]
      else
        v := IfThen(A[i].Level = alCritical, 'c', 'w') + '|' + IniFloat(A[i].Value);
      ini.WriteString(sec, IniKey(A[i].Key), v + '|' + first + '|' + sent + '|' +
        StringReplace(A[i].Title, '|', '/', [rfReplaceAll]));
    end;
    // xoá cảnh báo đã hết (lần này không còn)
    keys := TStringList.Create;
    try
      ini.ReadSection(sec, keys);
      for i := 0 to keys.Count - 1 do
      begin
        found := False;
        for k := 0 to High(A) do
          if IniKey(A[k].Key) = keys[i] then   // khoá cũ chưa mã hoá (có "%") bị xoá – đã ghi lại theo khoá mới
          begin
            found := True;
            Break;
          end;
        if not found then
          ini.DeleteKey(sec, keys[i]);
      end;
    finally
      keys.Free;
    end;
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;


function LoadUnitRecipients: TStringList;
var
  ini: TMemIniFile;
  keys: TStringList;
  i: Integer;
begin
  Result := TStringList.Create;
  if not FileExists(MailIniFile) then
    Exit;
  ini := TMemIniFile.Create(MailIniFile);
  keys := TStringList.Create;
  try
    ini.ReadSection('unit-mail', keys);
    for i := 0 to keys.Count - 1 do
      if Trim(ini.ReadString('unit-mail', keys[i], '')) <> '' then
        Result.Values[keys[i]] := Trim(ini.ReadString('unit-mail', keys[i], ''));
  finally
    keys.Free;
    ini.Free;
  end;
end;

procedure SaveUnitRecipients(L: TStrings);
var
  ini: TMemIniFile;
  i: Integer;
begin
  ForceDirectories(ExtractFileDir(MailIniFile));
  ini := TMemIniFile.Create(MailIniFile);
  try
    ini.EraseSection('unit-mail');
    for i := 0 to L.Count - 1 do
      if (Trim(L.Names[i]) <> '') and (Trim(L.ValueFromIndex[i]) <> '') then
        ini.WriteString('unit-mail', Trim(L.Names[i]), Trim(L.ValueFromIndex[i]));
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

function UnitRecipientsOf(L: TStrings; const UnitTitle: string): string;
var
  i: Integer;
begin
  Result := '';
  if L = nil then
    Exit;
  for i := 0 to L.Count - 1 do
    if SameText(Trim(L.Names[i]), Trim(UnitTitle)) then
      Exit(Trim(L.ValueFromIndex[i]));
end;

function MergeAddrs(const A, B: string): string;
var
  l: TStringList;
  s: string;
begin
  l := TStringList.Create;
  try
    l.CaseSensitive := False;
    for s in SplitAddrs(A + ';' + B) do
      if (Trim(s) <> '') and (l.IndexOf(Trim(s)) < 0) then
        l.Add(Trim(s));
    l.Delimiter := ';';
    l.StrictDelimiter := True;
    Result := StringReplace(l.DelimitedText, ';', '; ', [rfReplaceAll]);
  finally
    l.Free;
  end;
end;

function AlertsText(const A: TAlertArray): string;
var
  x: TAlert;
begin
  Result := '';
  for x in A do
  begin
    Result := Result + IfThen(x.Level = alCritical, '[!!] ', '[!] ') + AlertKindName(x.Kind) + ': ' + x.Title +
      IfThen(x.Status <> asNew, ' (' + AlertStatusName(x.Status) + ')') + LineEnding;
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

type
  TGrowItem = record
    Name: string;
    D: Int64;
  end;

function GrowthSummary(Root: TDirNode; const PrevSnap: string; Top: Integer): string;
var
  snap: TSnapshot;
  i, k, n: Integer;
  d: Int64;
  names: TStringList;
  best: array of TGrowItem;
  tmp: TGrowItem;
begin
  Result := '';
  if (PrevSnap = '') or not FileExists(PrevSnap) then
    Exit;
  snap := TSnapshot.Create;
  names := TStringList.Create;
  try
    if not snap.LoadFromFile(PrevSnap) then
      Exit;
    d := Root.TotalSize - snap.Size;
    Result := Format(_('So với lần quét %s: %s → %s (%s%s).'), [FormatDateTime('dd"/"mm"/"yyyy', snap.Time),
      FmtSize(snap.Size), FmtSize(Root.TotalSize), IfThen(d >= 0, '+', '-'), FmtSize(Abs(d))]);
    best := nil;
    for i := 0 to Root.DirCount - 1 do
    begin
      k := snap.DirNames.IndexOf(Root.Dirs[i].Name);
      if k >= 0 then
        d := Root.Dirs[i].TotalSize - snap.DirSize[PtrInt(snap.DirNames.Objects[k])]
      else
        d := Root.Dirs[i].TotalSize;   // thư mục mới
      if d <= 0 then
        Continue;
      n := Length(best);
      SetLength(best, n + 1);
      best[n].Name := Root.Dirs[i].Name + IfThen(k < 0, ' (' + _('mới') + ')');
      best[n].D := d;
    end;
    // xếp giảm dần (ít phần tử – chọn đơn giản), giữ Top
    for i := 0 to High(best) - 1 do
      for k := i + 1 to High(best) do
        if best[k].D > best[i].D then
        begin
          tmp := best[i];
          best[i] := best[k];
          best[k] := tmp;
        end;
    if Length(best) > Top then
      SetLength(best, Top);
    if Length(best) > 0 then
    begin
      Result := Result + LineEnding + _('Tăng nhiều nhất:');
      for i := 0 to High(best) do
        Result := Result + LineEnding + '  +' + FmtSize(best[i].D) + '  ' + best[i].Name;
    end;
  finally
    names.Free;
    snap.Free;
  end;
end;

procedure ComposeScanMail(const ScanPath: string; Root: TDirNode; ScanEnd: TDateTime; ScanMs: QWord;
  const A: TAlertArray; const Files: array of string; out Subject, TextBody, HtmlBody: string);
begin
  ComposeScanMailEx(ScanPath, Root, ScanEnd, ScanMs, A, Files, False, nil, '', Subject, TextBody, HtmlBody);
end;

procedure ComposeScanMailEx(const ScanPath: string; Root: TDirNode; ScanEnd: TDateTime; ScanMs: QWord;
  const A: TAlertArray; const Files: array of string; LinkOnly: Boolean; Resolved: TStrings; const Changes: string;
  out Subject, TextBody, HtmlBody: string);
var
  x: TAlert;
  f, when, sum, clr, tag: string;
  i, nNew: Integer;
  crit: Boolean;
begin
  when := FormatDateTime('dd"/"mm"/"yyyy hh:nn', ScanEnd);
  nNew := 0;
  crit := False;
  for x in A do
    if x.Status <> asOngoing then
    begin
      Inc(nNew);
      if x.Level = alCritical then
        crit := True;
    end;
  if crit then
    Subject := Format(_('KHẨN – %d cảnh báo – %s'), [nNew, Root.Name])
  else if nNew > 0 then
    Subject := Format(_('%d cảnh báo – %s'), [nNew, Root.Name])
  else if Length(A) > 0 then
    Subject := Format(_('Báo cáo – %s (%d cảnh báo chưa xử lý)'), [Root.Name, Length(A)])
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
  if (Resolved <> nil) and (Resolved.Count > 0) then
  begin
    TextBody := TextBody + _('Đã hết (so với lần báo trước):') + LineEnding;
    for i := 0 to Resolved.Count - 1 do
      TextBody := TextBody + '  ✓ ' + Resolved[i] + LineEnding;
    TextBody := TextBody + LineEnding;
  end;
  if Changes <> '' then
    TextBody := TextBody + Changes + LineEnding + LineEnding;
  if Length(Files) > 0 then
  begin
    TextBody := TextBody + IfThen(LinkOnly, _('Báo cáo (đường dẫn):'), _('Báo cáo:')) + LineEnding;
    for f in Files do
      TextBody := TextBody + '  ' + IfThen(LinkOnly, f, ExtractFileName(f)) + LineEnding;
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
      if x.Status = asOngoing then clr := '#9ca3af';
      tag := '';
      if x.Status <> asNew then
        tag := ' <span style="font-size:12px;color:#6b7280">(' + HtmlEsc(AlertStatusName(x.Status)) + ')</span>';
      HtmlBody := HtmlBody + '<tr><td style="border-left:4px solid ' + clr + ';background:#fafafa;vertical-align:top">' +
        '<b style="color:' + clr + '">' + HtmlEsc(AlertKindName(x.Kind)) + '</b>' + tag + '<br>' + HtmlEsc(x.Title);
      if x.Detail <> '' then
        HtmlBody := HtmlBody + '<div style="color:#4b5563;white-space:pre-wrap">' + HtmlEsc(x.Detail) + '</div>';
      HtmlBody := HtmlBody + '</td></tr><tr><td style="height:4px"></td></tr>';
    end;
    HtmlBody := HtmlBody + '</table>';
  end
  else
    HtmlBody := HtmlBody + '<p style="color:#047857">' + HtmlEsc(_('Không có cảnh báo nào vượt ngưỡng.')) + '</p>';
  if (Resolved <> nil) and (Resolved.Count > 0) then
  begin
    HtmlBody := HtmlBody + '<p><b>' + HtmlEsc(_('Đã hết (so với lần báo trước):')) + '</b></p><ul style="color:#047857">';
    for i := 0 to Resolved.Count - 1 do
      HtmlBody := HtmlBody + '<li>' + HtmlEsc(Resolved[i]) + '</li>';
    HtmlBody := HtmlBody + '</ul>';
  end;
  if Changes <> '' then
    HtmlBody := HtmlBody + '<div style="white-space:pre-wrap;background:#f3f4f6;padding:8px 12px;border-radius:6px">' +
      HtmlEsc(Changes) + '</div>';
  if Length(Files) > 0 then
  begin
    HtmlBody := HtmlBody + '<p><b>' + HtmlEsc(IfThen(LinkOnly, _('Báo cáo (đường dẫn):'), _('Báo cáo:'))) + '</b></p><ul>';
    for i := 0 to High(Files) do
      HtmlBody := HtmlBody + '<li>' + HtmlEsc(IfThen(LinkOnly, Files[i], ExtractFileName(Files[i]))) + '</li>';
    HtmlBody := HtmlBody + '</ul>';
  end;
  HtmlBody := HtmlBody + '<p style="color:#9ca3af;font-size:12px">' + HtmlEsc(AppName + ' ' + AppVersion) +
    ' · tinsoftware.net</p></body></html>';
end;

end.
