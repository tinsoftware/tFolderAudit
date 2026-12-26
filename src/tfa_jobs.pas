{ tFolderAudit – LỊCH & TÁC VỤ: lõi dùng chung cho giao diện (Cài đặt › Lịch & tác vụ), dòng lệnh (--job, --list-jobs)
  và bản máy chủ (cách viết lịch, tính lần chạy kế tiếp). Không phụ thuộc LCL.

  • Sổ lịch jobs.ini (thư mục cấu hình) – mỗi lịch một mục [job.<mã>]: loại (quét / kiểm tra quyền / dung lượng + phân quyền /
    kiểm tra SHA-256 / sao chép / sắp xếp), nguồn, hồ sơ, lịch, đầu ra, email, giữ N lần chạy.
  • Windows: Task Scheduler chỉ chạy "tFolderAudit-cli --job <mã>" – sửa lịch không phải tạo lại lệnh; tác vụ tạo bằng XML để
    có "chạy bù khi lỡ giờ" (StartWhenAvailable), không chạy chồng (IgnoreNew), giới hạn 12 giờ, tuỳ chọn chạy cả khi không
    đăng nhập (tài khoản + mật khẩu – mật khẩu chỉ đưa cho Windows, không lưu). Linux / NAS: dòng crontab tương ứng.
  • Mỗi lần chạy: thư mục <đầu ra>\<yyyy-mm-dd_hhnnss>\ (báo cáo + run.log), nhật ký job-log\<mã>.csv, giữ N lần gần nhất.
  • Khoá: một lịch chỉ chạy một bản; các lịch chờ nhau (không quét chồng) tối đa JOB_WAIT_MIN phút. }
unit tfa_jobs;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  DAY_KEYS: array[1..7] of string = ('mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun');
  JOB_WAIT_MIN = 90;      // chờ lịch khác chạy xong tối đa (phút)
  JOB_LOG_KEEP = 200;     // số dòng nhật ký giữ cho mỗi lịch

type
  TJobKind = (jkScan, jkPerm, jkScanPerm, jkVerify, jkCopy, jkOrganize, jkBackup, jkDisk, jkRecycle, jkPermBackup, jkTempAccess, jkGrowth, jkReview, jkCanary);

  TJobDef = record
    Id, Name: string;
    Kind: TJobKind;
    Target: string;      // quét: thư mục hoặc "nguồn 1|nguồn 2" · quyền: thư mục · SHA-256: file danh mục · sao chép: tên tác vụ ·
                         // sắp xếp: tên bộ quy tắc
    SetName: string;     // tên bộ nguồn quét ('' = một nguồn)
    Root: string;        // kiểm tra SHA-256: thư mục cần kiểm tra ('' = thư mục chứa danh mục)
    Profile: string;     // hồ sơ báo cáo (quét) / hồ sơ phân quyền (kiểm tra quyền)
    Schedule: string;    // "daily 07:00" · "weekly mon,thu 07:00" · "monthly 1 07:00" · "monthly last 07:00" ·
                         // "hourly 6 07:00" (mỗi 6 giờ từ 07:00) · '' = chỉ chạy tay
    Enabled: Boolean;
    OutDir: string;      // thư mục lưu báo cáo (mỗi lần chạy một thư mục con theo thời điểm)
    Pdf, Html, Csv, Xlsx, Sec: Boolean;
    Keep: Integer;       // giữ N lần chạy gần nhất (0 = giữ hết)
    Mail: Integer;       // 0 không gửi · 1 luôn gửi · 2 chỉ khi có cảnh báo mới
    MailTo: string;      // người nhận riêng của lịch ('' = theo Cài đặt › Email)
    MailUnits: Boolean;  // gửi riêng báo cáo từng nhóm dữ liệu cho người nhận của nhóm
    Attach: Integer;     // 0 đính kèm (quá cỡ → chỉ ghi đường dẫn) · 1 chỉ ghi đường dẫn · 2 không nhắc tới file
    RunAs: string;       // Windows: tài khoản chạy khi không đăng nhập ('' = người đang dùng, chỉ khi đăng nhập)
    TaskName: string;    // tên tác vụ đã đăng ký trong Task Scheduler (để gỡ khi đổi tên)
    Extra: string;       // tham số dòng lệnh thêm
    Created: TDateTime;
  end;
  TJobArray = array of TJobDef;

  TJobRun = record
    Start, Finish: TDateTime;
    Code: Integer;       // mã thoát (0 = thành công, -1 = đang chạy / chưa rõ)
    Alerts, NewAlerts: Integer;
    Mailed: Boolean;
    Dir, Note: string;
  end;
  TJobRunArray = array of TJobRun;

  TJobLine = procedure(const S: string) of object;

  { trạng thái tác vụ trong Task Scheduler }
  TTaskInfo = record
    Exists, Enabled, Running: Boolean;
    NextRun, LastRun: string;
    LastResult: string;
  end;

function JobsFile: string;
function LoadJobs(const AFile: string = ''): TJobArray;
procedure SaveJobs(const J: TJobArray; const AFile: string = '');
function NewJob(AKind: TJobKind): TJobDef;
function NewJobId: string;
function FindJob(const J: TJobArray; const IdOrName: string): Integer;
function JobKindName(K: TJobKind): string;
function JobKindKey(K: TJobKind): string;
function JobKindFromKey(const S: string): TJobKind;
function JobSafeName(const S: string): string;

{ lịch }
procedure ParseSchedule(const S: string; out Kind: string; out HH, MM, MonthDay: Integer; out Days: string);
function MakeSchedule(const Kind: string; HH, MM, MonthDay: Integer; const Days: string): string;
function NextRun(const Sched: string; After: TDateTime): TDateTime;
function ScheduleText(const Sched: string): string;
function DayName(D: Integer): string;
{ chu kỳ gần đúng (ngày) – để biết lịch bị trễ (không chạy quá 2 chu kỳ) }
function SchedulePeriodDays(const Sched: string): Double;

{ chạy }
function JobRunsDir(const J: TJobDef): string;
procedure BuildJobArgs(const J: TJobDef; const RunDir, InfoFile: string; Args: TStrings);
function JobCommandLine(const J: TJobDef): string;    // lệnh Task Scheduler / cron gọi: <cli> --job <mã>
function RunJobProcess(const J: TJobDef; const Exe: string; OnLine: TJobLine; out Run: TJobRun): Boolean;
procedure PruneJobRuns(const J: TJobDef);

{ nhật ký }
function JobLogFile(const Id: string): string;
procedure AppendJobRun(const Id: string; const R: TJobRun);
function LoadJobRuns(const Id: string; MaxCount: Integer = 50): TJobRunArray;
function LastJobRun(const Id: string; out R: TJobRun): Boolean;
function JobOverdue(const J: TJobDef; Now0: TDateTime; out Since: TDateTime): Boolean;

{ khoá chống chạy chồng }
function AcquireJobLock(const Id: string; WaitMin: Integer; OnLine: TJobLine): Boolean;
procedure ReleaseJobLock;

{ Task Scheduler (Windows) / crontab (Linux) }
function JobTaskName(const J: TJobDef): string;
function RegisterJobTask(var J: TJobDef; const User, Pass: string; out Err: string): Boolean;
function UnregisterJobTask(const J: TJobDef; out Err: string): Boolean;
function SetJobTaskEnabled(const J: TJobDef; On: Boolean; out Err: string): Boolean;
function QueryJobTask(const J: TJobDef): TTaskInfo;
function CronLine(const J: TJobDef): string;
{ chạy ngay ở tiến trình riêng (không chờ) }
function StartJobDetached(const J: TJobDef; out Err: string): Boolean;

implementation

uses
  IniFiles, DateUtils, StrUtils, Math, Process, tfa_profiles, tfa_i18n, tfa_fmt, tfa_sys, tfa_copy, tfa_mail;

const
  KIND_KEYS: array[TJobKind] of string = ('scan', 'perm', 'scanperm', 'verify', 'copy', 'organize', 'backup', 'disk', 'recycle', 'permbackup', 'tempaccess', 'growth', 'review', 'canary');

function JobsFile: string;
begin
  Result := ConfigDir + 'jobs.ini';
end;

function JobKindKey(K: TJobKind): string;
begin
  Result := KIND_KEYS[K];
end;

function JobKindFromKey(const S: string): TJobKind;
var
  k: TJobKind;
begin
  for k := Low(TJobKind) to High(TJobKind) do
    if SameText(KIND_KEYS[k], Trim(S)) then
      Exit(k);
  Result := jkScan;
end;

function JobKindName(K: TJobKind): string;
begin
  case K of
    jkScan: Result := _('Quét dung lượng');
    jkPerm: Result := _('Kiểm tra quyền');
    jkScanPerm: Result := _('Dung lượng + phân quyền');
    jkVerify: Result := _('Kiểm tra SHA-256');
    jkCopy: Result := _('Sao chép & di chuyển');
    jkBackup: Result := _('Kiểm tra chuỗi sao lưu');
    jkDisk: Result := _('Sức khoẻ ổ đĩa');
    jkRecycle: Result := _('Làm trống Thùng rác');
    jkPermBackup: Result := _('Sao lưu quyền');
    jkTempAccess: Result := _('Thu hồi quyền tạm thời');
    jkGrowth: Result := _('Tăng trưởng gần đây');
    jkReview: Result := _('Rà soát quyền định kỳ');
    jkCanary: Result := _('Bẫy mã độc tống tiền');
  else
    Result := _('Sắp xếp theo quy tắc');
  end;
end;

function JobSafeName(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if S[i] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', ' ', '(', ')'] then
      Result := Result + S[i]
    else if S[i] in ['\', '/', ':', '*', '?', '"', '<', '>', '|'] then
      Result := Result + '-'
    else if Ord(S[i]) >= 128 then
      Result := Result + S[i];   // giữ chữ có dấu (UTF-8)
  Result := Trim(Result);
  while (Result <> '') and (Result[1] = '.') do
    Delete(Result, 1, 1);
  if Result = '' then
    Result := 'job';
end;

function NewJobId: string;
begin
  Result := FormatDateTime('yymmddhhnnss', Now) + IntToHex(Random($10000), 4);
end;

function NewJob(AKind: TJobKind): TJobDef;
begin
  Result := Default(TJobDef);
  Result.Id := NewJobId;
  Result.Kind := AKind;
  Result.Schedule := 'weekly mon 07:00';
  Result.Enabled := True;
  Result.Pdf := AKind in [jkScan, jkScanPerm];
  Result.Xlsx := AKind = jkPerm;
  Result.Html := AKind in [jkPerm, jkVerify, jkBackup, jkDisk];
  if AKind = jkDisk then
    Result.Schedule := 'daily 08:00';
  if AKind = jkRecycle then
  begin
    Result.Profile := '30';     // số ngày: chỉ xoá mục đã nằm trong Thùng rác lâu hơn
    Result.Html := False;
    Result.Schedule := 'weekly sun 22:00';
  end;
  if AKind = jkBackup then
    Result.Profile := 'keep:7';
  if AKind = jkPermBackup then
  begin
    Result.Schedule := 'daily 21:00';
    Result.Mail := 0;
  end;
  if AKind = jkTempAccess then
    Result.Schedule := 'hourly 1 00:05';
  if AKind = jkGrowth then
  begin
    Result.Schedule := 'daily 07:30';
    Result.Profile := '24 50';   // giờ · ngưỡng GB mỗi người
  end;
  if AKind = jkReview then
  begin
    Result.Schedule := 'monthly 1 08:00';
    Result.Profile := '3 send';   // số tháng giữa hai đợt · send = gửi người phụ trách
  end;
  if AKind = jkCanary then
    Result.Schedule := 'hourly 1 00:00';   // mỗi lần chạy canh 59 phút (kiểm tra mỗi 30 giây) → theo dõi liên tục
  Result.Keep := 12;
  if AKind in [jkReview, jkCanary] then
  begin
    Result.Mail := 0;   // tự gửi thư riêng (người phụ trách / email khẩn)
    Result.Keep := 30;
  end
  else if not (AKind in [jkPermBackup, jkTempAccess]) then
    Result.Mail := 2
  else
    Result.Keep := 30;
  Result.Created := Now;
end;

function FindJob(const J: TJobArray; const IdOrName: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(J) do
    if SameText(J[i].Id, IdOrName) then
      Exit(i);
  for i := 0 to High(J) do
    if SameText(J[i].Name, IdOrName) then
      Exit(i);
  Result := -1;
end;

function LoadJobs(const AFile: string): TJobArray;
var
  ini: TMemIniFile;
  l: TStringList;
  i, n, k: Integer;
  sn: string;
  j: TJobDef;
  ordv: array of Integer;
begin
  Result := nil;
  if AFile = '' then
    ini := TMemIniFile.Create(JobsFile)
  else
    ini := TMemIniFile.Create(AFile);
  l := TStringList.Create;
  try
    ini.ReadSections(l);
    ordv := nil;
    for i := 0 to l.Count - 1 do
    begin
      sn := l[i];
      if Copy(sn, 1, 4) <> 'job.' then
        Continue;
      j := Default(TJobDef);
      j.Id := Copy(sn, 5, MaxInt);
      j.Name := ini.ReadString(sn, 'Name', j.Id);
      j.Kind := JobKindFromKey(ini.ReadString(sn, 'Kind', 'scan'));
      j.Target := ini.ReadString(sn, 'Target', ini.ReadString(sn, 'Path', ''));
      j.SetName := ini.ReadString(sn, 'SetName', '');
      j.Root := ini.ReadString(sn, 'Root', '');
      j.Profile := ini.ReadString(sn, 'Profile', '');
      j.Schedule := ini.ReadString(sn, 'Schedule', '');
      j.Enabled := ini.ReadBool(sn, 'Enabled', True);
      j.OutDir := ini.ReadString(sn, 'OutDir', '');
      j.Pdf := ini.ReadBool(sn, 'Pdf', False);
      j.Html := ini.ReadBool(sn, 'Html', False);
      j.Csv := ini.ReadBool(sn, 'Csv', False);
      j.Xlsx := ini.ReadBool(sn, 'Xlsx', False);
      j.Sec := ini.ReadBool(sn, 'Security', False);
      j.Keep := ini.ReadInteger(sn, 'Keep', 12);
      j.Mail := EnsureRange(ini.ReadInteger(sn, 'Mail', 0), 0, 2);
      j.MailTo := ini.ReadString(sn, 'MailTo', '');
      j.MailUnits := ini.ReadBool(sn, 'MailUnits', False);
      j.Attach := EnsureRange(ini.ReadInteger(sn, 'Attach', 0), 0, 2);
      j.RunAs := ini.ReadString(sn, 'RunAs', '');
      j.TaskName := ini.ReadString(sn, 'TaskName', '');
      j.Extra := ini.ReadString(sn, 'Extra', '');
      j.Created := ini.ReadFloat(sn, 'Created', Now);
      n := Length(Result);
      SetLength(Result, n + 1);
      SetLength(ordv, n + 1);
      Result[n] := j;
      ordv[n] := ini.ReadInteger(sn, 'Order', n);
    end;
    for i := 1 to High(Result) do
    begin
      j := Result[i];
      n := ordv[i];
      k := i - 1;
      while (k >= 0) and (ordv[k] > n) do
      begin
        Result[k + 1] := Result[k];
        ordv[k + 1] := ordv[k];
        Dec(k);
      end;
      Result[k + 1] := j;
      ordv[k + 1] := n;
    end;
  finally
    l.Free;
    ini.Free;
  end;
end;

procedure SaveJobs(const J: TJobArray; const AFile: string);
var
  ini: TMemIniFile;
  l: TStringList;
  i: Integer;
  sn: string;
begin
  if AFile = '' then
    ini := TMemIniFile.Create(JobsFile)
  else
    ini := TMemIniFile.Create(AFile);
  l := TStringList.Create;
  try
    ini.ReadSections(l);
    for i := 0 to l.Count - 1 do
      if Copy(l[i], 1, 4) = 'job.' then
        ini.EraseSection(l[i]);
    for i := 0 to High(J) do
      with J[i] do
      begin
        sn := 'job.' + Id;
        ini.WriteInteger(sn, 'Order', i);
        ini.WriteString(sn, 'Name', Name);
        ini.WriteString(sn, 'Kind', KIND_KEYS[Kind]);
        ini.WriteString(sn, 'Target', Target);
        ini.WriteString(sn, 'SetName', SetName);
        ini.WriteString(sn, 'Root', Root);
        ini.WriteString(sn, 'Profile', Profile);
        ini.WriteString(sn, 'Schedule', Schedule);
        ini.WriteBool(sn, 'Enabled', Enabled);
        ini.WriteString(sn, 'OutDir', OutDir);
        ini.WriteBool(sn, 'Pdf', Pdf);
        ini.WriteBool(sn, 'Html', Html);
        ini.WriteBool(sn, 'Csv', Csv);
        ini.WriteBool(sn, 'Xlsx', Xlsx);
        ini.WriteBool(sn, 'Security', Sec);
        ini.WriteInteger(sn, 'Keep', Keep);
        ini.WriteInteger(sn, 'Mail', Mail);
        ini.WriteString(sn, 'MailTo', MailTo);
        ini.WriteBool(sn, 'MailUnits', MailUnits);
        ini.WriteInteger(sn, 'Attach', Attach);
        ini.WriteString(sn, 'RunAs', RunAs);
        ini.WriteString(sn, 'TaskName', TaskName);
        ini.WriteString(sn, 'Extra', Extra);
        ini.WriteFloat(sn, 'Created', Created);
      end;
    IniSaveAtomic(ini);
  finally
    l.Free;
    ini.Free;
  end;
end;

{ ---------------- lịch ---------------- }

function DayName(D: Integer): string;
begin
  case D of
    1: Result := _('Thứ Hai');
    2: Result := _('Thứ Ba');
    3: Result := _('Thứ Tư');
    4: Result := _('Thứ Năm');
    5: Result := _('Thứ Sáu');
    6: Result := _('Thứ Bảy');
  else
    Result := _('Chủ Nhật');
  end;
end;

{ "daily 02:00" · "weekly mon,thu 02:00" · "monthly 1 02:00" · "monthly last 02:00" · "hourly" · "hourly 6 02:00" ·
  '' (thủ công). MonthDay = 0 nghĩa là ngày cuối tháng; với hourly MonthDay = số giờ mỗi lần. }
procedure ParseSchedule(const S: string; out Kind: string; out HH, MM, MonthDay: Integer; out Days: string);
var
  a: TStringArray;
  t: string;
  p: Integer;
begin
  Kind := '';
  HH := 2;
  MM := 0;
  MonthDay := 1;
  Days := '';
  a := LowerCase(Trim(S)).Split([' '], TStringSplitOptions.ExcludeEmpty);
  if Length(a) = 0 then
    Exit;
  Kind := a[0];
  t := '';
  if (Kind = 'daily') and (Length(a) >= 2) then
    t := a[1]
  else if (Kind = 'weekly') and (Length(a) >= 3) then
  begin
    Days := a[1];
    t := a[2];
  end
  else if (Kind = 'monthly') and (Length(a) >= 3) then
  begin
    if a[1] = 'last' then
      MonthDay := 0
    else
      MonthDay := EnsureRange(StrToIntDef(a[1], 1), 1, 31);
    t := a[2];
  end
  else if Kind = 'hourly' then
  begin
    MonthDay := 1;
    HH := 0;
    if Length(a) >= 2 then
      MonthDay := EnsureRange(StrToIntDef(a[1], 1), 1, 23);
    if Length(a) >= 3 then
      t := a[2];
  end;
  p := Pos(':', t);
  if p > 0 then
  begin
    HH := EnsureRange(StrToIntDef(Copy(t, 1, p - 1), 2), 0, 23);
    MM := EnsureRange(StrToIntDef(Copy(t, p + 1, 2), 0), 0, 59);
  end;
end;

function MakeSchedule(const Kind: string; HH, MM, MonthDay: Integer; const Days: string): string;
var
  t: string;
begin
  t := Format('%.2d:%.2d', [EnsureRange(HH, 0, 23), EnsureRange(MM, 0, 59)]);
  if Kind = 'daily' then
    Result := 'daily ' + t
  else if Kind = 'weekly' then
    Result := 'weekly ' + IfThen(Days = '', 'mon', Days) + ' ' + t
  else if Kind = 'monthly' then
    Result := 'monthly ' + IfThen(MonthDay <= 0, 'last', IntToStr(EnsureRange(MonthDay, 1, 31))) + ' ' + t
  else if Kind = 'hourly' then
    Result := 'hourly ' + IntToStr(EnsureRange(MonthDay, 1, 23)) + ' ' + t
  else
    Result := '';
end;

function NextRun(const Sched: string; After: TDateTime): TDateTime;
var
  kind, days: string;
  hh, mm, md, d, k, y, m, dd: Integer;
  t, day: TDateTime;
  yy, mo, dx: Word;
begin
  Result := 0;
  ParseSchedule(Sched, kind, hh, mm, md, days);
  t := EncodeTime(hh, mm, 0, 0);
  if kind = 'hourly' then
  begin
    // mỗi md giờ, mốc từ hh:mm hằng ngày
    day := DateOf(After) + t;
    while day > After do
      day := day - md / 24;
    while day <= After do
      day := day + md / 24;
    Result := day;
  end
  else if kind = 'daily' then
  begin
    Result := DateOf(After) + t;
    if Result <= After then
      Result := Result + 1;
  end
  else if kind = 'weekly' then
  begin
    if days = '' then
      Exit;
    for d := 0 to 7 do
    begin
      day := DateOf(After) + d;
      if (Pos(DAY_KEYS[DayOfTheWeek(day)], days) > 0) and (day + t > After) then
        Exit(day + t);
    end;
  end
  else if kind = 'monthly' then
  begin
    DecodeDate(After, yy, mo, dx);
    for k := 0 to 13 do
    begin
      y := yy;
      m := mo + k;
      while m > 12 do
      begin
        Dec(m, 12);
        Inc(y);
      end;
      if md <= 0 then
        dd := DaysInAMonth(y, m)
      else
        dd := Min(md, DaysInAMonth(y, m));
      Result := EncodeDate(y, m, dd) + t;
      if Result > After then
        Exit;
    end;
    Result := 0;
  end;
end;

function ScheduleText(const Sched: string): string;
var
  kind, days, s: string;
  hh, mm, md, d: Integer;
begin
  ParseSchedule(Sched, kind, hh, mm, md, days);
  if kind = 'hourly' then
  begin
    if md <= 1 then
      Result := _('mỗi giờ')
    else
      Result := Format(_('mỗi %d giờ (từ %.2d:%.2d)'), [md, hh, mm]);
  end
  else if kind = 'daily' then
    Result := Format(_('hằng ngày lúc %.2d:%.2d'), [hh, mm])
  else if kind = 'weekly' then
  begin
    s := '';
    for d := 1 to 7 do
      if Pos(DAY_KEYS[d], days) > 0 then
        s := s + IfThen(s <> '', ', ') + DayName(d);
    Result := Format(_('hằng tuần (%s) lúc %.2d:%.2d'), [s, hh, mm]);
  end
  else if kind = 'monthly' then
  begin
    if md <= 0 then
      Result := Format(_('ngày cuối tháng lúc %.2d:%.2d'), [hh, mm])
    else
      Result := Format(_('ngày %d hằng tháng lúc %.2d:%.2d'), [md, hh, mm]);
  end
  else
    Result := _('chạy thủ công');
end;

function SchedulePeriodDays(const Sched: string): Double;
var
  kind, days: string;
  hh, mm, md, n, d: Integer;
begin
  ParseSchedule(Sched, kind, hh, mm, md, days);
  if kind = 'hourly' then
    Result := Max(1, md) / 24
  else if kind = 'daily' then
    Result := 1
  else if kind = 'weekly' then
  begin
    n := 0;
    for d := 1 to 7 do
      if Pos(DAY_KEYS[d], days) > 0 then
        Inc(n);
    Result := 7 / Max(1, n);
  end
  else if kind = 'monthly' then
    Result := 31
  else
    Result := 0;
end;

{ ---------------- chạy ---------------- }

function JobRunsDir(const J: TJobDef): string;
var
  d: string;
begin
  d := Trim(J.OutDir);
  if d = '' then
    d := ConfigDir + 'reports' + PathDelim + JobSafeName(J.Name);
  Result := IncludeTrailingPathDelimiter(d);
end;

procedure BuildJobArgs(const J: TJobDef; const RunDir, InfoFile: string; Args: TStrings);
var
  gp: TStringArray;
  base: string;
  extra: TStringList;
  i: Integer;

  procedure A(const S: string);
  begin
    Args.Add(S);
  end;

  procedure A2(const S1, S2: string);
  begin
    Args.Add(S1);
    Args.Add(S2);
  end;

begin
  Args.Clear;
  A2('--lang', CurLang);
  base := IncludeTrailingPathDelimiter(RunDir) + JobSafeName(J.Name) + '_{date}';
  case J.Kind of
    jkScan, jkScanPerm:
      begin
        if J.SetName <> '' then
          A2('--sources', J.SetName)
        else
          A2('--scan', J.Target);
        if J.Profile <> '' then
          A2('--profile', J.Profile);
        if J.Pdf then A2('--pdf', base + '.pdf');
        if J.Html then A2('--html', base + '.html');
        if J.Csv then A2('--csv', base + '.csv');
        if not (J.Pdf or J.Html or J.Csv) then
          A2('--pdf', base + '.pdf');
        if J.Kind = jkScanPerm then
          A('--with-perm');
        if J.Sec then
          A2('--sec-html', base + '_security.html');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        else
          A('--alerts');
        end;
        if J.MailUnits then
          A('--mail-units');
      end;
    jkPerm:
      begin
        A2('--perm', J.Target);
        if J.Profile <> '' then
          A2('--perm-profile', J.Profile);
        if J.Html then A2('--html', base + '.html');
        if J.Xlsx then A2('--xlsx', base + '.xlsx');
        if J.Csv then A2('--csv', base + '.csv');
        if not (J.Html or J.Xlsx or J.Csv) then
          A2('--xlsx', base + '.xlsx');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        else
          A('--alerts');
        end;
      end;
    jkVerify:
      begin
        A2('--verify', J.Target);
        if J.Root <> '' then
          A2('--root', J.Root);
        A2('--cmp-html', base + '.html');
        if J.Csv then A2('--cmp-csv', base + '.csv');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        end;
      end;
    jkBackup:
      begin
        // kiểm tra sức khoẻ chuỗi sao lưu (tìm trùng kiểu chuỗi – PRO); Profile = chính sách giữ (keep:7 · age:90,3 · 7d,4w,12m,2y)
        A2('--scan', J.Target);
        A2('--dup-mode', 'series');
        if Trim(J.Profile) <> '' then
          A2('--dup-policy', Trim(Copy(J.Profile + ' ', 1, Pos(' ', J.Profile + ' ') - 1)));
        A2('--dup-html', base + '.html');
        if J.Csv then A2('--dup-csv', base + '.csv');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        end;
      end;
    jkDisk:
      begin
        // đọc S.M.A.R.T. mọi ổ của máy, ghi lịch sử (xu hướng), cảnh báo khi ổ cần chú ý / nguy hiểm / lỗi mới / gần TBW
        A('--disk-health');
        if J.Html or not J.Csv then A2('--html', base + '.html');
        if J.Csv then A2('--csv', base + '.csv');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        else
          A('--alerts');
        end;
      end;
    jkRecycle:
      begin
        // Profile = "<số ngày>[ all]" – all = mọi người dùng (cần chạy bằng quyền quản trị); Target = đường dẫn máy chủ / NAS (tuỳ chọn)
        A('--empty-recycle-bin');
        A2('--older-than', IntToStr(StrToIntDef(Trim(Copy(J.Profile + ' ', 1, Pos(' ', J.Profile + ' ') - 1)), 30)));
        if SameText(Copy(Trim(J.Profile) + '  ', Pos(' ', Trim(J.Profile) + ' ') + 1, 3), 'all') then
          A('--all-users');
        if Trim(J.Target) <> '' then
          A2('--path', J.Target);
        A('--yes');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        end;
      end;
    jkTempAccess:
      // thu hồi quyền tạm thời đã hết hạn + email nhắc trước 1 ngày
      A('--temp-access-due');
    jkReview:
      begin
        // Profile = "<số tháng>[ send]": lập đợt mới khi đợt gần nhất đã cũ hơn N tháng, gửi người phụ trách
        A2('--access-review', J.Target);
        A2('--if-due', IntToStr(StrToIntDef(Trim(Copy(J.Profile + ' ', 1, Pos(' ', J.Profile + ' ') - 1)), 3)));
        if (Pos('send', J.Profile) > 0) or (J.Profile = '') then
          A('--send');
      end;
    jkCanary:
      // canh file mồi 59 phút (lịch mỗi giờ → liên tục), báo động email / ngắt phiên theo cấu hình
      A2('--canary-watch', '59');
    jkGrowth:
      begin
        // Profile = "<giờ> <ngưỡng GB mỗi người>"; Target = ổ / thư mục
        A2('--recent-growth', J.Target);
        gp := (Trim(J.Profile) + ' 24 50').Split([' '], TStringSplitOptions.ExcludeEmpty);
        A2('--hours', IntToStr(StrToIntDef(gp[0], 24)));
        A2('--alert-gb', IntToStr(StrToIntDef(gp[1], 50)));
        A2('--html', base + '.html');
        case J.Mail of
          1: A2('--mail', 'always');
          2: A2('--mail', 'alert');
        end;
      end;
    jkPermBackup:
      begin
        // sao lưu quyền (ACL) cả cây vào thư mục lần chạy; Profile 'files' = cả file
        A2('--perm-backup', J.Target);
        A2('--out', base + '.tfaacl');
        if Pos('files', J.Profile) > 0 then
          A('--files');
      end;
    jkCopy:
      A2('--copy-job', J.Target);
    jkOrganize:
      A2('--organize', J.Target);
  end;
  if (J.Mail > 0) and (J.MailTo <> '') then
    A2('--mail-to', J.MailTo);
  if (J.Mail > 0) and (J.Attach > 0) then
    A2('--mail-attach', IfThen(J.Attach = 1, 'link', 'none'));
  if (J.Mail > 0) or (J.Kind in [jkScan, jkScanPerm, jkPerm, jkBackup, jkDisk]) then
    A2('--mail-scope', J.Id);   // khoá chống gửi lặp cảnh báo riêng cho lịch này
  if InfoFile <> '' then
    A2('--run-info', InfoFile);
  if Trim(J.Extra) <> '' then
  begin
    extra := TStringList.Create;
    try
      CommandToList(J.Extra, extra);
      for i := 0 to extra.Count - 1 do
        A(extra[i]);
    finally
      extra.Free;
    end;
  end;
end;

function Quote(const S: string): string;
begin
  if (Pos(' ', S) > 0) or (Pos('"', S) > 0) or (S = '') then
    Result := '"' + StringReplace(S, '"', '\"', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

function JobCommandLine(const J: TJobDef): string;
begin
  Result := Quote(CliExe) + ' --job ' + J.Id;
end;

function RunJobProcess(const J: TJobDef; const Exe: string; OnLine: TJobLine; out Run: TJobRun): Boolean;
var
  p: TProcess;
  args: TStringList;
  log: TFileStream;
  buf: array[0..4095] of Byte;
  n, q, i: Integer;
  chunk, line, dir, info: string;
  ini: TIniFile;
begin
  Run := Default(TJobRun);
  Run.Start := Now;
  Run.Code := -1;
  dir := JobRunsDir(J) + FormatDateTime('yyyy-mm-dd_hhnnss', Run.Start);
  ForceDirectories(dir);
  Run.Dir := dir;
  info := IncludeTrailingPathDelimiter(dir) + 'run.ini';
  args := TStringList.Create;
  p := TProcess.Create(nil);
  log := TFileStream.Create(IncludeTrailingPathDelimiter(dir) + 'run.log', fmCreate);
  try
    BuildJobArgs(J, dir, info, args);
    p.Executable := Exe;
    for i := 0 to args.Count - 1 do
      p.Parameters.Add(args[i]);
    p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    p.Environment.Clear;
    for i := 0 to GetEnvironmentVariableCount - 1 do
      p.Environment.Add(GetEnvironmentString(i));
    p.Environment.Add('TFA_JOB=' + J.Id);
    line := '';
    try
      p.Execute;
      repeat
        while p.Output.NumBytesAvailable > 0 do
        begin
          n := p.Output.Read(buf[0], Min(SizeOf(buf), p.Output.NumBytesAvailable));
          if n <= 0 then
            Break;
          log.WriteBuffer(buf[0], n);
          SetString(chunk, PChar(@buf[0]), n);
          line := line + chunk;
          q := Pos(#10, line);
          while q > 0 do
          begin
            if Assigned(OnLine) then
              OnLine(TrimRight(Copy(line, 1, q - 1)));
            Delete(line, 1, q);
            q := Pos(#10, line);
          end;
        end;
        if p.Running then
          Sleep(150);
      until not p.Running and (p.Output.NumBytesAvailable = 0);
      if (line <> '') and Assigned(OnLine) then
        OnLine(TrimRight(line));
      p.WaitOnExit;
      Run.Code := p.ExitCode;
    except
      on E: Exception do
      begin
        chunk := E.Message + LineEnding;
        log.WriteBuffer(chunk[1], Length(chunk));
        Run.Code := 1;
        Run.Note := E.Message;
      end;
    end;
  finally
    log.Free;
    p.Free;
    args.Free;
  end;
  Run.Finish := Now;
  if FileExists(info) then
  begin
    ini := TIniFile.Create(info);
    try
      Run.Alerts := ini.ReadInteger('run', 'Alerts', 0);
      Run.NewAlerts := ini.ReadInteger('run', 'NewAlerts', 0);
      Run.Mailed := ini.ReadBool('run', 'Mailed', False);
      if Run.Note = '' then
        Run.Note := ini.ReadString('run', 'Note', '');
    finally
      ini.Free;
    end;
  end;
  ini := TIniFile.Create(info);
  try
    ini.WriteString('run', 'Job', J.Name);
    ini.WriteString('run', 'Start', FormatDateTime('yyyy-mm-dd hh:nn:ss', Run.Start));
    ini.WriteString('run', 'End', FormatDateTime('yyyy-mm-dd hh:nn:ss', Run.Finish));
    ini.WriteInteger('run', 'Code', Run.Code);
  finally
    ini.Free;
  end;
  Result := Run.Code = 0;
end;

procedure DeleteTree(const Dir: string);
var
  sr: TSearchRec;
  p: string;
begin
  p := IncludeTrailingPathDelimiter(Dir);
  // faSymLink: Unix đọc lstat; liên kết / junction chỉ xoá chính nó, KHÔNG đi vào thư mục đích
  if FindFirst(p + '*', faAnyFile or faSymLink, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faSymLink) <> 0 then
      begin
        if not DeleteFile(p + sr.Name) then
          RemoveDir(p + sr.Name);
      end
      else if (sr.Attr and faDirectory) <> 0 then
        DeleteTree(p + sr.Name)
      else
        DeleteFile(p + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  RemoveDir(Dir);
end;

{ chỉ xoá thư mục con có tên dạng thời điểm (yyyy-mm-dd_hhnnss) và có run.log – không đụng file khác của người dùng }
procedure PruneJobRuns(const J: TJobDef);
var
  sr: TSearchRec;
  l: TStringList;
  d: string;
  i: Integer;

  function IsRunName(const S: string): Boolean;
  begin
    Result := (Length(S) = 17) and (S[5] = '-') and (S[8] = '-') and (S[11] = '_') and
      (StrToIntDef(Copy(S, 1, 4), 0) > 2000);
  end;

begin
  if J.Keep <= 0 then
    Exit;
  d := JobRunsDir(J);
  l := TStringList.Create;
  try
    if FindFirst(d + '*', faDirectory, sr) = 0 then
    try
      repeat
        if ((sr.Attr and faDirectory) <> 0) and IsRunName(sr.Name) and FileExists(d + sr.Name + PathDelim + 'run.log') then
          l.Add(sr.Name);
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
    l.Sort;
    for i := 0 to l.Count - 1 - J.Keep do
      DeleteTree(d + l[i]);
  finally
    l.Free;
  end;
end;

{ ---------------- nhật ký ---------------- }

function JobLogFile(const Id: string): string;
begin
  Result := ConfigDir + 'job-log' + PathDelim + Id + '.csv';
end;

function CsvCell(const S: string): string;
begin
  Result := '"' + StringReplace(StringReplace(StringReplace(S, '"', '""', [rfReplaceAll]), #13, ' ', [rfReplaceAll]),
    #10, ' ', [rfReplaceAll]) + '"';
end;

procedure AppendJobRun(const Id: string; const R: TJobRun);
var
  l: TStringList;
  f: string;
begin
  f := JobLogFile(Id);
  ForceDirectories(ExtractFileDir(f));
  l := TStringList.Create;
  try
    if FileExists(f) then
      l.LoadFromFile(f);
    if l.Count = 0 then
      l.Add('start;end;code;alerts;new_alerts;mailed;dir;note');   {noi18n}
    l.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', R.Start) + ';' + FormatDateTime('yyyy-mm-dd hh:nn:ss', R.Finish) + ';' +
      IntToStr(R.Code) + ';' + IntToStr(R.Alerts) + ';' + IntToStr(R.NewAlerts) + ';' + IfThen(R.Mailed, '1', '0') + ';' +
      CsvCell(R.Dir) + ';' + CsvCell(R.Note));
    while l.Count > JOB_LOG_KEEP + 1 do
      l.Delete(1);
    l.SaveToFile(f);
  finally
    l.Free;
  end;
end;

function ParseStamp(const S: string): TDateTime;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DateSeparator := '-';
  fs.TimeSeparator := ':';
  fs.ShortDateFormat := 'yyyy-mm-dd';
  fs.LongTimeFormat := 'hh:nn:ss';
  if not TryStrToDateTime(S, Result, fs) then
    Result := 0;
end;

function LoadJobRuns(const Id: string; MaxCount: Integer): TJobRunArray;
var
  l: TStringList;
  i: Integer;
  c: TStringArray;
  r: TJobRun;
begin
  Result := nil;
  if not FileExists(JobLogFile(Id)) then
    Exit;
  l := TStringList.Create;
  try
    l.LoadFromFile(JobLogFile(Id));
    for i := l.Count - 1 downto 1 do
    begin
      c := SplitCsvLine(l[i]);
      if Length(c) < 8 then
        Continue;
      r := Default(TJobRun);
      r.Start := ParseStamp(c[0]);
      r.Finish := ParseStamp(c[1]);
      r.Code := StrToIntDef(c[2], -1);
      r.Alerts := StrToIntDef(c[3], 0);
      r.NewAlerts := StrToIntDef(c[4], 0);
      r.Mailed := c[5] = '1';
      r.Dir := c[6];
      r.Note := c[7];
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := r;
      if Length(Result) >= MaxCount then
        Break;
    end;
  finally
    l.Free;
  end;
end;

function LastJobRun(const Id: string; out R: TJobRun): Boolean;
var
  a: TJobRunArray;
begin
  a := LoadJobRuns(Id, 1);
  Result := Length(a) > 0;
  if Result then
    R := a[0]
  else
    R := Default(TJobRun);
end;

{ trễ lịch: đang bật, có lịch, đã quá 2 chu kỳ (tối thiểu 1 ngày) mà không có lần chạy nào }
function JobOverdue(const J: TJobDef; Now0: TDateTime; out Since: TDateTime): Boolean;
var
  r: TJobRun;
  per: Double;
begin
  Since := 0;
  Result := False;
  if not J.Enabled or (J.Schedule = '') then
    Exit;
  per := SchedulePeriodDays(J.Schedule);
  if per <= 0 then
    Exit;
  if LastJobRun(J.Id, r) then
    Since := r.Start
  else
    Since := J.Created;
  Result := (Since > 0) and (Now0 - Since > Max(1, 2 * per) + 1 / 24);
end;

{ ---------------- khoá ---------------- }

var
  GLockFile: string = '';
  GLockStream: TFileStream = nil;

function LockPath: string;
begin
  Result := ConfigDir + 'job-run.lock';
end;

function AcquireJobLock(const Id: string; WaitMin: Integer; OnLine: TJobLine): Boolean;
var
  t0: TDateTime;
  told: Boolean;
  s: string;
begin
  Result := False;
  t0 := Now;
  told := False;
  ForceDirectories(ConfigDir);
  repeat
    try
      // mở độc quyền: tiến trình khác đang giữ → ngoại lệ; tiến trình chết thì hệ điều hành tự nhả
      GLockStream := TFileStream.Create(LockPath, fmCreate or fmShareExclusive);
      s := Id + ' ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + LineEnding;
      GLockStream.WriteBuffer(s[1], Length(s));
      GLockFile := LockPath;
      Exit(True);
    except
      GLockStream := nil;
    end;
    if not told and Assigned(OnLine) then
    begin
      OnLine(_('Đang có lịch khác chạy – chờ tới lượt (không quét chồng)…'));
      told := True;
    end;
    Sleep(5000);
  until MinutesBetween(Now, t0) >= WaitMin;
end;

procedure ReleaseJobLock;
begin
  FreeAndNil(GLockStream);
  {$IFDEF WINDOWS}
  if GLockFile <> '' then
    DeleteFile(GLockFile);
  {$ENDIF}
  // Unix: khoá là flock trên inode – xoá tệp sau khi nhả thì tiến trình đang chờ khoá inode cũ còn tiến trình mới tạo
  // inode mới → hai lịch chạy chồng. Giữ tệp lại (lần sau mở lại đúng inode đó).
  GLockFile := '';
end;

{ ---------------- Task Scheduler / crontab ---------------- }

function JobTaskName(const J: TJobDef): string;
begin
  Result := 'tFolderAudit\' + JobSafeName(J.Name) + ' (' + Copy(J.Id, Length(J.Id) - 3, 4) + ')';
end;

function Schtasks(const Args: array of string; out Output: string): Integer;
begin
  Output := '';
  Result := -1;
  {$IFDEF WINDOWS}
  if not RunCapture('schtasks.exe', Args, Output, Result) then
    Result := -1;
  {$ENDIF}
end;

function XmlEsc(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(StringReplace(S, '&', '&amp;', [rfReplaceAll]), '<', '&lt;',
    [rfReplaceAll]), '>', '&gt;', [rfReplaceAll]), '"', '&quot;', [rfReplaceAll]);
end;

function TaskXml(const J: TJobDef; const User: string): string;
const
  WD: array[1..7] of string = ('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday');
  MN: array[1..12] of string = ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September',
    'October', 'November', 'December');
var
  kind, days, trig, start, prin: string;
  hh, mm, md, d: Integer;
begin
  ParseSchedule(J.Schedule, kind, hh, mm, md, days);
  start := FormatDateTime('yyyy-mm-dd', Date) + 'T' + Format('%.2d:%.2d:00', [hh, mm]);
  trig := '<CalendarTrigger><StartBoundary>' + start + '</StartBoundary><Enabled>true</Enabled>';
  if kind = 'weekly' then
  begin
    trig := trig + '<ScheduleByWeek><DaysOfWeek>';
    for d := 1 to 7 do
      if Pos(DAY_KEYS[d], days) > 0 then
        trig := trig + '<' + WD[d] + ' />';
    trig := trig + '</DaysOfWeek><WeeksInterval>1</WeeksInterval></ScheduleByWeek>';
  end
  else if kind = 'monthly' then
  begin
    trig := trig + '<ScheduleByMonth><DaysOfMonth><Day>' + IfThen(md <= 0, 'Last', IntToStr(md)) + '</Day></DaysOfMonth><Months>';
    for d := 1 to 12 do
      trig := trig + '<' + MN[d] + ' />';
    trig := trig + '</Months></ScheduleByMonth>';
  end
  else if kind = 'hourly' then
    trig := '<CalendarTrigger><Repetition><Interval>PT' + IntToStr(Max(1, md)) + 'H</Interval><Duration>P1D</Duration><StopAtDurationEnd>false</StopAtDurationEnd></Repetition><StartBoundary>' + start +
      '</StartBoundary><Enabled>true</Enabled><ScheduleByDay><DaysInterval>1</DaysInterval></ScheduleByDay>'
  else
    trig := trig + '<ScheduleByDay><DaysInterval>1</DaysInterval></ScheduleByDay>';
  trig := trig + '</CalendarTrigger>';
  if User <> '' then
    prin := '<Principal id="Author"><UserId>' + XmlEsc(User) + '</UserId><LogonType>Password</LogonType><RunLevel>HighestAvailable</RunLevel></Principal>'
  else
    prin := '<Principal id="Author"><LogonType>InteractiveToken</LogonType><RunLevel>HighestAvailable</RunLevel></Principal>';
  Result := '<?xml version="1.0" encoding="UTF-16"?>' + LineEnding +
    '<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task"><RegistrationInfo><Author>tFolderAudit</Author><Description>' + XmlEsc(J.Name + ' – ' + JobKindName(J.Kind)) +
    '</Description></RegistrationInfo><Triggers>' + trig + '</Triggers><Principals>' + prin + '</Principals><Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries><StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><StartWhenAvailable>true</StartWhenAvailable><RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable><ExecutionTimeLimit>PT12H</ExecutionTimeLimit><Enabled>' + IfThen(J.Enabled, 'true', 'false') + '</Enabled><Priority>7</Priority></Settings><Actions Context="Author"><Exec><Command>' + XmlEsc(CliExe) + '</Command><Arguments>--job ' + XmlEsc(J.Id) + '</Arguments><WorkingDirectory>' + XmlEsc(ExcludeTrailingPathDelimiter(ExeDir)) +
    '</WorkingDirectory></Exec></Actions></Task>';
end;

procedure WriteUtf16(const F, S: string);
var
  w: UnicodeString;
  fs: TFileStream;
  bom: Word;
begin
  w := UTF8Decode(S);
  fs := TFileStream.Create(F, fmCreate);
  try
    bom := $FEFF;
    fs.WriteBuffer(bom, 2);
    if Length(w) > 0 then
      fs.WriteBuffer(w[1], Length(w) * 2);
  finally
    fs.Free;
  end;
end;

function RegisterJobTask(var J: TJobDef; const User, Pass: string; out Err: string): Boolean;
var
  o, f, e2: string;
  r: Integer;
begin
  Err := '';
  {$IFDEF WINDOWS}
  // đổi tên lịch → gỡ tác vụ cũ
  if (J.TaskName <> '') and (J.TaskName <> JobTaskName(J)) then
    Schtasks(['/Delete', '/TN', J.TaskName, '/F'], e2);
  if J.Schedule = '' then
  begin
    if J.TaskName <> '' then
      Schtasks(['/Delete', '/TN', J.TaskName, '/F'], e2);
    J.TaskName := '';
    Exit(True);
  end;
  f := GetTempDir + 'tfa_task_' + J.Id + '.xml';
  WriteUtf16(f, TaskXml(J, User));
  try
    if User <> '' then
      r := Schtasks(['/Create', '/F', '/TN', JobTaskName(J), '/XML', f, '/RU', User, '/RP', Pass], o)
    else
      r := Schtasks(['/Create', '/F', '/TN', JobTaskName(J), '/XML', f], o);
  finally
    DeleteFile(f);
  end;
  Result := r = 0;
  if Result then
  begin
    J.TaskName := JobTaskName(J);
    J.RunAs := User;
  end
  else
    Err := Trim(o);
  {$ELSE}
  Err := CronLine(J);
  Result := False;
  {$ENDIF}
end;

function UnregisterJobTask(const J: TJobDef; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  Result := True;
  {$IFDEF WINDOWS}
  if J.TaskName = '' then
    Exit;
  if Schtasks(['/Delete', '/TN', J.TaskName, '/F'], o) <> 0 then
  begin
    Result := not QueryJobTask(J).Exists;
    if not Result then
      Err := Trim(o);
  end;
  {$ENDIF}
end;

function SetJobTaskEnabled(const J: TJobDef; On: Boolean; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  Result := True;
  {$IFDEF WINDOWS}
  if J.TaskName = '' then
    Exit;
  Result := Schtasks(['/Change', '/TN', J.TaskName, IfThen(On, '/ENABLE', '/DISABLE')], o) = 0;
  if not Result then
    Err := Trim(o);
  {$ENDIF}
end;

function QueryJobTask(const J: TJobDef): TTaskInfo;
var
  o: string;
  l: TStringList;
  i: Integer;
  k, v: string;
begin
  Result := Default(TTaskInfo);
  {$IFDEF WINDOWS}
  if J.TaskName = '' then
    Exit;
  // /FO LIST /V: "Khoá:   giá trị" – tên khoá theo ngôn ngữ Windows nên đọc theo vị trí quen thuộc + vài khoá tiếng Anh
  if Schtasks(['/Query', '/TN', J.TaskName, '/FO', 'CSV', '/V', '/NH'], o) <> 0 then
    Exit;
  Result.Exists := True;
  l := TStringList.Create;
  try
    l.Text := o;
    for i := 0 to l.Count - 1 do
    begin
      if Trim(l[i]) = '' then
        Continue;
      // cột CSV (schtasks /V): 0 máy · 1 tên · 2 lần chạy kế tiếp · 3 trạng thái · 4 chế độ đăng nhập · 5 lần chạy trước ·
      // 6 kết quả lần trước · …
      with TStringList.Create do
      try
        StrictDelimiter := True;
        Delimiter := ',';
        QuoteChar := '"';
        DelimitedText := l[i];
        if Count > 6 then
        begin
          Result.NextRun := Strings[2];
          v := Strings[3];
          Result.Running := (Pos('Running', v) > 0) or (Pos('Đang chạy', v) > 0);   {noi18n}
          Result.Enabled := not ((Pos('Disabled', v) > 0) or (Pos('Vô hiệu', v) > 0) or (Pos('Đã tắt', v) > 0));   {noi18n}
          Result.LastRun := Strings[5];
          Result.LastResult := Strings[6];
        end;
      finally
        Free;
      end;
      Break;
    end;
  finally
    l.Free;
  end;
  k := '';
  {$ENDIF}
end;

function CronLine(const J: TJobDef): string;
var
  kind, days, dow: string;
  hh, mm, md, d: Integer;
begin
  ParseSchedule(J.Schedule, kind, hh, mm, md, days);
  if kind = 'hourly' then
    Result := Format('%d %d-23/%d * * *', [mm, hh, Max(1, md)])
  else if kind = 'daily' then
    Result := Format('%d %d * * *', [mm, hh])
  else if kind = 'weekly' then
  begin
    dow := '';
    for d := 1 to 7 do
      if Pos(DAY_KEYS[d], days) > 0 then
        dow := dow + IfThen(dow <> '', ',') + IntToStr(d mod 7);
    Result := Format('%d %d * * %s', [mm, hh, dow]);
  end
  else if kind = 'monthly' then
  begin
    if md <= 0 then
      Result := Format('%d %d 28-31 * * [ "$(date -d tomorrow +\%%d)" = "01" ] &&', [mm, hh])
    else
      Result := Format('%d %d %d * *', [mm, hh, md]);
  end
  else
    Exit('');
  Result := Result + ' ' + JobCommandLine(J);
end;

function StartJobDetached(const J: TJobDef; out Err: string): Boolean;
var
  p: TProcess;
begin
  Err := '';
  p := TProcess.Create(nil);
  try
    p.Executable := CliExe;
    p.Parameters.Add('--job');
    p.Parameters.Add(J.Id);
    p.Options := [poNoConsole];
    p.InheritHandles := False;
    try
      p.Execute;
      Result := True;
    except
      on E: Exception do
      begin
        Err := E.Message;
        Result := False;
      end;
    end;
  finally
    p.Free;
  end;
end;

initialization
  Randomize;

end.
