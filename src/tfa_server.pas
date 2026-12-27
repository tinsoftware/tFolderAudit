(* tFolderAudit – Giai đoạn 6: BẢN MÁY CHỦ (NAS Synology / QNAP / TrueNAS, Docker, Windows Server).

  tFolderAudit-cli --serve [--port 8080] [--reports <thư mục>] [--data <vùng dữ liệu;…>]
  (biến môi trường: TFA_PORT, TFA_REPORTS, TFA_DATA, TFA_CONFIG, TFA_PASSWORD, TFA_LANG)

  • Công việc quét (job) = thư mục + hồ sơ báo cáo + loại báo cáo + lịch (thủ công / hằng giờ / ngày / tuần / tháng).
    Mỗi lần chạy gọi lại chính chương trình ở chế độ dòng lệnh (tiến trình con – cùng lõi đã kiểm thử) →
    báo cáo vào <reports>/<công việc>/<thời điểm>/ kèm nhật ký run.log; giữ N lần gần nhất.
  • Giao diện web: Tổng quan · Công việc (thêm / sửa / chạy ngay / dừng) · Báo cáo (lịch sử từng lần chạy, mở báo cáo) ·
    Cài đặt (ngôn ngữ, mật khẩu). Chọn thư mục bằng cây thư mục trong vùng dữ liệu.
  • Đăng nhập: một tài khoản quản trị, mật khẩu băm PBKDF2-HMAC-SHA1 (20.000 vòng, có salt); phiên bằng cookie
    HttpOnly + SameSite=Strict, biểu mẫu có mã chống giả mạo (CSRF). Dùng HTTPS qua reverse proxy của NAS.
  • CHỈ ĐỌC vùng dữ liệu: chỉ ghi vào thư mục báo cáo & cấu hình (Docker: gắn /data ở chế độ :ro). *)
unit tfa_server;

{$mode objfpc}{$H+}

interface

function RunServer(const APort, AReports, AData: string): Integer;

implementation

uses
  Classes, SysUtils, IniFiles, DateUtils, StrUtils, Math, SyncObjs, Process, fphttpserver, httpdefs, sha1, hmac,
  tfa_brand, tfa_fmt, tfa_i18n, tfa_profiles, tfa_sources, tfa_mail, tfa_alerts, tfa_pro, tfa_license, tfa_remote,
  tfa_jobs, tfa_mcp, tkit_sha256, tfa_recycle, tfa_growth, tfa_diskhealth, tfa_canary, tkit_smart;

type
  TJob = record
    Id, Name, Path, Profile, Schedule, Extra: string;
    Html, Pdf, Csv, SecOn, SecDeep, Dup, Perm, OpenF, Enabled: Boolean;
    Keep: Integer;
    Mail: Integer;      // gửi email sau khi chạy: 0 không · 1 luôn gửi báo cáo · 2 chỉ khi có cảnh báo (PRO)
    Created, LastRun, LastEnd: TDateTime;
    LastCode: Integer;
    LastDir: string;
  end;
  TJobArray = array of TJob;

  { TRunner – lịch & chạy công việc (một công việc một lúc) }
  TRunner = class(TThread)
  protected
    procedure Execute; override;
  end;

  { TWeb – xử lý yêu cầu HTTP }
  TWeb = class
  public
    procedure Handle(Sender: TObject; var ARequest: TFPHTTPConnectionRequest; var AResponse: TFPHTTPConnectionResponse);
  end;

var
  Lock: TCriticalSection;
  McpLock: TCriticalSection;   // máy chủ web chạy đa luồng – McpOpt / trạng thái tfa_mcp là biến chung → mỗi lần một yêu cầu MCP
  Jobs: TJobArray;
  CfgFile, StateFile, ReportsDir: string;
  DataRoots: TStringList;
  PwdHash, PwdSalt, SrvLang: string;
  // trợ lý AI (MCP, PRO): mã băm SHA-256 của token (token chỉ hiện một lần lúc tạo) · bật công cụ ghi
  McpTokHash: string;
  McpWrite: Boolean;
  Sessions: TStringList;          // sid=hạn (số ngày TDateTime)
  RunQueue: TStringList;             // id công việc chờ chạy
  RunningId, RunLine, RunDir: string;
  RunStart: TDateTime;
  StopReq: Boolean;
  StartedAt: TDateTime;
  // OneDrive / SharePoint đang đăng nhập bằng mã thiết bị (Cài đặt › Nguồn quét từ xa)
  M365Name, M365Dev, M365Code, M365Url: string;
  M365Until: TDateTime;

{ ---------- tiện ích ---------- }

procedure SrvLog(const S: string);
begin
  WriteLn(S);
  Flush(Output);
end;


{$IFDEF WINDOWS}
{ RtlGenRandom – bộ sinh số ngẫu nhiên mật mã của Windows (XP / Server 2003 trở lên) }
function RtlGenRandom(RandomBuffer: Pointer; RandomBufferLength: LongWord): ByteBool; stdcall;
  external 'advapi32.dll' name 'SystemFunction036';
{$ENDIF}

{ so sánh chuỗi bí mật trong thời gian không đổi (không lộ độ dài khớp qua thời gian trả lời) }
function CtEq(const A, B: string): Boolean;
var
  i: Integer;
  d: Byte;
begin
  Result := False;
  if (A = '') or (Length(A) <> Length(B)) then
    Exit;
  d := 0;
  for i := 1 to Length(A) do
    d := d or (Byte(A[i]) xor Byte(B[i]));
  Result := d = 0;
end;

function RandomHex(Bytes: Integer): string;
var
  f: TFileStream;
  b: array of Byte;
  i: Integer;
  d: TSHA1Digest;
  seed: string;
begin
  SetLength(b, Bytes);
  {$IFDEF UNIX}
  if FileExists('/dev/urandom') then
  begin
    f := TFileStream.Create('/dev/urandom', fmOpenRead or fmShareDenyNone);
    try
      f.ReadBuffer(b[0], Bytes);
    finally
      f.Free;
    end;
  end
  else
  {$ENDIF}
  {$IFDEF WINDOWS}
  if RtlGenRandom(@b[0], Bytes) then
  else
  {$ENDIF}
  begin
    seed := FloatToStr(Now) + IntToStr(GetTickCount64) + IntToStr(Random(MaxInt)) + IntToStr(GetProcessID);
    for i := 0 to Bytes - 1 do
    begin
      if i mod 20 = 0 then
      begin
        seed := seed + IntToStr(Random(MaxInt)) + IntToStr(i);
        d := SHA1String(seed);
      end;
      b[i] := d[i mod 20] xor Byte(Random(256));
    end;
  end;
  Result := '';
  for i := 0 to Bytes - 1 do
    Result := Result + IntToHex(b[i], 2);
  Result := LowerCase(Result);
end;

function DigestStr(const D: THMACSHA1Digest): string;
begin
  SetLength(Result, SizeOf(D));
  Move(D[0], Result[1], SizeOf(D));
end;

{ PBKDF2-HMAC-SHA1, một khối (20 byte) – đủ cho băm mật khẩu }
function Pbkdf2(const Pwd, Salt: string; Iter: Integer): string;
var
  u, t: THMACSHA1Digest;
  i, k: Integer;
begin
  u := HMACSHA1Digest(Pwd, Salt + #0#0#0#1);
  t := u;
  for i := 2 to Iter do
  begin
    u := HMACSHA1Digest(Pwd, DigestStr(u));
    for k := 0 to High(t) do
      t[k] := t[k] xor u[k];
  end;
  Result := LowerCase(HMACSHA1Print(t));
end;

function SafeName(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if S[i] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.'] then
      Result := Result + S[i]
    else if (S[i] = ' ') or (S[i] = '\') or (S[i] = '/') then
      Result := Result + '_'
    else if Ord(S[i]) >= 128 then
      Result := Result + S[i];   // giữ chữ có dấu (UTF-8)
  Result := Trim(Result);
  while (Result <> '') and (Result[1] = '.') do
    Delete(Result, 1, 1);
  if Result = '' then
    Result := 'job';
end;

function UrlEnc(const S: string): string;
const
  OK = ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~'];
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if S[i] in OK then
      Result := Result + S[i]
    else
      Result := Result + '%' + IntToHex(Ord(S[i]), 2);
end;

function JsonStr(const S: string): string;
var
  i: Integer;
begin
  Result := '"';
  for i := 1 to Length(S) do
    case S[i] of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #10: Result := Result + '\n';
      #13: Result := Result + '\r';
      #9: Result := Result + '\t';
      #0..#8, #11, #12, #14..#31: Result := Result + '\u' + IntToHex(Ord(S[i]), 4);
    else
      Result := Result + S[i];
    end;
  Result := Result + '"';
end;

function H(const S: string): string; inline;
begin
  Result := HtmlEsc(S);
end;

function IsoTime(T: TDateTime): string;
begin
  if T <= 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy-mm-dd hh:nn', T);
end;

function DurStr(Sec: Int64): string;
begin
  if Sec < 60 then
    Result := Format(_('%d giây'), [Sec])
  else if Sec < 3600 then
    Result := Format(_('%d phút %d giây'), [Sec div 60, Sec mod 60])
  else
    Result := Format(_('%d giờ %d phút'), [Sec div 3600, (Sec mod 3600) div 60]);
end;

{ ---------- lịch: ParseSchedule / NextRun / ScheduleText / DayName dùng chung (tfa_jobs) ---------- }

{ ---------- cấu hình & trạng thái ---------- }

function JobIdx(const Id: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Jobs) do
    if Jobs[i].Id = Id then
      Exit(i);
  Result := -1;
end;

procedure SaveConfig;
var
  ini: TMemIniFile;
  i: Integer;
  sec: string;
  l: TStringList;
begin
  ini := TMemIniFile.Create(CfgFile);
  try
    l := TStringList.Create;
    try
      ini.ReadSections(l);
      for i := 0 to l.Count - 1 do
        if Copy(l[i], 1, 4) = 'job.' then
          ini.EraseSection(l[i]);
    finally
      l.Free;
    end;
    ini.WriteString('server', 'PasswordHash', PwdHash);
    ini.WriteString('server', 'PasswordSalt', PwdSalt);
    ini.WriteString('server', 'Lang', SrvLang);
    ini.WriteString('server', 'McpTokenHash', McpTokHash);
    ini.WriteBool('server', 'McpWrite', McpWrite);
    for i := 0 to High(Jobs) do
      with Jobs[i] do
      begin
        sec := 'job.' + Id;
        ini.WriteInteger(sec, 'Order', i);
        ini.WriteString(sec, 'Name', Name);
        ini.WriteString(sec, 'Path', Path);
        ini.WriteString(sec, 'Profile', Profile);
        ini.WriteString(sec, 'Schedule', Schedule);
        ini.WriteString(sec, 'Extra', Extra);
        ini.WriteBool(sec, 'Html', Html);
        ini.WriteBool(sec, 'Pdf', Pdf);
        ini.WriteBool(sec, 'Csv', Csv);
        ini.WriteBool(sec, 'Security', SecOn);
        ini.WriteBool(sec, 'SecurityDeep', SecDeep);
        ini.WriteBool(sec, 'Duplicates', Dup);
        ini.WriteBool(sec, 'Permissions', Perm);
        ini.WriteBool(sec, 'OpenFiles', OpenF);
        ini.WriteBool(sec, 'Enabled', Enabled);
        ini.WriteInteger(sec, 'Keep', Keep);
        ini.WriteInteger(sec, 'Mail', Mail);
        ini.WriteFloat(sec, 'Created', Created);
      end;
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

procedure SaveState;
var
  ini: TMemIniFile;
  i: Integer;
begin
  ini := TMemIniFile.Create(StateFile);
  try
    ini.Clear;
    for i := 0 to High(Jobs) do
      with Jobs[i] do
      begin
        ini.WriteFloat(Id, 'LastRun', LastRun);
        ini.WriteFloat(Id, 'LastEnd', LastEnd);
        ini.WriteInteger(Id, 'LastCode', LastCode);
        ini.WriteString(Id, 'LastDir', LastDir);
      end;
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

procedure LoadConfig;
var
  ini, st: TMemIniFile;
  l: TStringList;
  i, n, k: Integer;
  sec: string;
  j: TJob;
  ordv: array of Integer;
begin
  Jobs := nil;
  ini := TMemIniFile.Create(CfgFile);
  st := TMemIniFile.Create(StateFile);
  l := TStringList.Create;
  try
    PwdHash := ini.ReadString('server', 'PasswordHash', '');
    PwdSalt := ini.ReadString('server', 'PasswordSalt', '');
    SrvLang := ini.ReadString('server', 'Lang', '');
    McpTokHash := ini.ReadString('server', 'McpTokenHash', '');
    McpWrite := ini.ReadBool('server', 'McpWrite', False);
    ini.ReadSections(l);
    ordv := nil;
    for i := 0 to l.Count - 1 do
    begin
      sec := l[i];
      if Copy(sec, 1, 4) <> 'job.' then
        Continue;
      j := Default(TJob);
      j.Id := Copy(sec, 5, MaxInt);
      j.Name := ini.ReadString(sec, 'Name', j.Id);
      j.Path := ini.ReadString(sec, 'Path', '');
      j.Profile := ini.ReadString(sec, 'Profile', '');
      j.Schedule := ini.ReadString(sec, 'Schedule', '');
      j.Extra := ini.ReadString(sec, 'Extra', '');
      j.Html := ini.ReadBool(sec, 'Html', True);
      j.Pdf := ini.ReadBool(sec, 'Pdf', False);
      j.Csv := ini.ReadBool(sec, 'Csv', False);
      j.SecOn := ini.ReadBool(sec, 'Security', False);
      j.SecDeep := ini.ReadBool(sec, 'SecurityDeep', False);
      j.Dup := ini.ReadBool(sec, 'Duplicates', False);
      j.Perm := ini.ReadBool(sec, 'Permissions', False);
      j.OpenF := ini.ReadBool(sec, 'OpenFiles', False);
      j.Enabled := ini.ReadBool(sec, 'Enabled', True);
      j.Keep := ini.ReadInteger(sec, 'Keep', 30);
      j.Mail := EnsureRange(ini.ReadInteger(sec, 'Mail', 0), 0, 2);
      j.Created := ini.ReadFloat(sec, 'Created', Now);
      j.LastRun := st.ReadFloat(j.Id, 'LastRun', 0);
      j.LastEnd := st.ReadFloat(j.Id, 'LastEnd', 0);
      j.LastCode := st.ReadInteger(j.Id, 'LastCode', -1);
      j.LastDir := st.ReadString(j.Id, 'LastDir', '');
      n := Length(Jobs);
      SetLength(Jobs, n + 1);
      SetLength(ordv, n + 1);
      Jobs[n] := j;
      ordv[n] := ini.ReadInteger(sec, 'Order', n);
    end;
    // theo thứ tự đã lưu (sắp xếp chèn)
    for i := 1 to High(Jobs) do
    begin
      j := Jobs[i];
      n := ordv[i];
      k := i - 1;
      while (k >= 0) and (ordv[k] > n) do
      begin
        Jobs[k + 1] := Jobs[k];
        ordv[k + 1] := ordv[k];
        Dec(k);
      end;
      Jobs[k + 1] := j;
      ordv[k + 1] := n;
    end;
  finally
    l.Free;
    st.Free;
    ini.Free;
  end;
end;

{ ---------- vùng dữ liệu ---------- }

function NormDir(const P: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(P));
  if Result = '' then
    Result := PathDelim;
end;

function UnderDir(const Child, Parent: string): Boolean;
var
  c, p: string;
begin
  c := IncludeTrailingPathDelimiter(NormDir(Child));
  p := IncludeTrailingPathDelimiter(NormDir(Parent));
  {$IFDEF WINDOWS}
  c := LowerCase(c);
  p := LowerCase(p);
  {$ENDIF}
  Result := Copy(c, 1, Length(p)) = p;
end;

function PathAllowed(const P: string): Boolean;
var
  i: Integer;
begin
  if Trim(P) = '' then
    Exit(False);
  if DataRoots.Count = 0 then
    Exit(True);
  for i := 0 to DataRoots.Count - 1 do
    if UnderDir(P, DataRoots[i]) then
      Exit(True);
  Result := False;
end;

{ ---------- chạy công việc ---------- }

procedure DeleteTree(const Dir: string);
var
  sr: TSearchRec;
begin
  // chỉ xoá trong thư mục báo cáo của chính tFolderAudit
  if not UnderDir(Dir, ReportsDir) or (NormDir(Dir) = NormDir(ReportsDir)) then
    Exit;
  // faSymLink: Unix đọc lstat; liên kết / junction chỉ xoá chính nó, KHÔNG đi vào thư mục đích (có thể ở ngoài thư mục báo cáo)
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile or faSymLink, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faSymLink) <> 0 then
      begin
        if not DeleteFile(IncludeTrailingPathDelimiter(Dir) + sr.Name) then
          RemoveDir(IncludeTrailingPathDelimiter(Dir) + sr.Name);
      end
      else if (sr.Attr and faDirectory) <> 0 then
        DeleteTree(IncludeTrailingPathDelimiter(Dir) + sr.Name)
      else
        DeleteFile(IncludeTrailingPathDelimiter(Dir) + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  RemoveDir(Dir);
end;

function JobDir(const J: TJob): string;
begin
  Result := IncludeTrailingPathDelimiter(ReportsDir) + SafeName(J.Name) + '_' + J.Id;
end;

function ListRuns(const J: TJob): TStringList;
var
  sr: TSearchRec;
  d: string;
begin
  Result := TStringList.Create;
  d := JobDir(J);
  if FindFirst(IncludeTrailingPathDelimiter(d) + '*', faDirectory, sr) = 0 then
  try
    repeat
      if (sr.Name <> '.') and (sr.Name <> '..') and ((sr.Attr and faDirectory) <> 0) then
        Result.Add(sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  Result.Sort;
end;

procedure Prune(const J: TJob);
var
  l: TStringList;
  i: Integer;
begin
  if J.Keep <= 0 then
    Exit;
  l := ListRuns(J);
  try
    // chỉ thư mục lần chạy do máy chủ tạo (yyyy-mm-dd_hhnnss + run.log) – không xoá thư mục khác người dùng đặt vào
    for i := l.Count - 1 downto 0 do
      if (Length(l[i]) <> 17) or (l[i][5] <> '-') or (l[i][11] <> '_') or (StrToIntDef(Copy(l[i], 1, 4), 0) < 2000) or
        not FileExists(IncludeTrailingPathDelimiter(JobDir(J)) + l[i] + PathDelim + 'run.log') then
        l.Delete(i);
    for i := 0 to l.Count - 1 - J.Keep do
      DeleteTree(IncludeTrailingPathDelimiter(JobDir(J)) + l[i]);
  finally
    l.Free;
  end;
end;

procedure RunJob(const Id: string);
var
  j: TJob;
  k, code: Integer;
  dir, line, chunk: string;
  p: TProcess;
  log: TFileStream;
  buf: array[0..4095] of Byte;
  n: Integer;
  t0: TDateTime;
  ini: TIniFile;
  extra: TStringList;

  procedure Arg(const A: string);
  begin
    p.Parameters.Add(A);
  end;

  procedure TakeOutput;
  var
    q: Integer;
  begin
    while p.Output.NumBytesAvailable > 0 do
    begin
      n := p.Output.Read(buf[0], Min(SizeOf(buf), p.Output.NumBytesAvailable));
      if n <= 0 then
        Break;
      log.WriteBuffer(buf[0], n);
      SetString(chunk, PChar(@buf[0]), n);
      line := line + chunk;
      q := RPos(#10, line);
      if q > 0 then
      begin
        Lock.Acquire;
        try
          RunLine := Trim(Copy(line, RPosEx(#10, line, Max(1, q - 1)) + 1, q - RPosEx(#10, line, Max(1, q - 1))));
          if RunLine = '' then
            RunLine := Trim(Copy(line, 1, q));
        finally
          Lock.Release;
        end;
        line := Copy(line, q + 1, MaxInt);
      end;
    end;
  end;

begin
  Lock.Acquire;
  try
    k := JobIdx(Id);
    if k < 0 then
      Exit;
    j := Jobs[k];
    t0 := Now;
    dir := IncludeTrailingPathDelimiter(JobDir(j)) + FormatDateTime('yyyy-mm-dd_hhnnss', t0);
    RunningId := Id;
    RunStart := t0;
    RunLine := _('Đang bắt đầu…');
    RunDir := dir;
    StopReq := False;
    Jobs[k].LastRun := t0;
  finally
    Lock.Release;
  end;
  ForceDirectories(dir);
  SrvLog(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + _('Chạy công việc') + ' "' + j.Name + '" → ' + dir);
  code := -1;
  log := TFileStream.Create(IncludeTrailingPathDelimiter(dir) + 'run.log', fmCreate);
  p := TProcess.Create(nil);
  extra := TStringList.Create;
  try
    p.Executable := ParamStr(0);
    p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    Arg('--lang');
    Arg(CurLang);
    Arg('--scan');
    Arg(j.Path);
    if j.Profile <> '' then
    begin
      Arg('--profile');
      Arg(j.Profile);
    end;
    dir := IncludeTrailingPathDelimiter(dir);
    if j.Html then
    begin
      Arg('--html');
      Arg(dir + 'report.html');
    end;
    if j.Pdf then
    begin
      Arg('--pdf');
      Arg(dir + 'report.pdf');
    end;
    if j.Csv then
    begin
      Arg('--csv');
      Arg(dir + 'report.csv');
    end;
    if j.Perm then
      Arg('--with-perm');
    if j.SecOn then
    begin
      Arg('--sec-html');
      Arg(dir + 'security.html');
      Arg('--sec-csv');
      Arg(dir + 'security.csv');
      if j.SecDeep then
        Arg('--sec-deep');
    end;
    if j.Dup then
    begin
      Arg('--dup-html');
      Arg(dir + 'duplicates.html');
      Arg('--dup-csv');
      Arg(dir + 'duplicates.csv');
    end;
    if j.OpenF then
    begin
      Arg('--open-csv');
      Arg(dir + 'open-files.csv');
    end;
    if not (j.Html or j.Pdf or j.Csv or j.SecOn or j.Dup or j.OpenF) then
    begin
      Arg('--html');
      Arg(dir + 'report.html');
    end;
    if IsMultiSource(j.Path) then
    begin
      Arg('--set-name');
      Arg(j.Name);
    end;
    if j.Mail > 0 then
    begin
      Arg('--mail');
      if j.Mail = 2 then Arg('alert') else Arg('always');
    end;
    // chống gửi lặp cảnh báo theo từng công việc
    Arg('--mail-scope');
    Arg('srv-' + j.Id);
    if Trim(j.Extra) <> '' then
    begin
      CommandToList(j.Extra, extra);
      for k := 0 to extra.Count - 1 do
        Arg(extra[k]);
    end;
    line := '';
    try
      p.Execute;
      while p.Running do
      begin
        TakeOutput;
        if StopReq then
        begin
          p.Terminate(9);
          Break;
        end;
        Sleep(200);
      end;
      TakeOutput;
      p.WaitOnExit;
      code := p.ExitCode;
      if StopReq then
        code := 130;
    except
      on E: Exception do
      begin
        chunk := E.Message + LineEnding;
        log.WriteBuffer(chunk[1], Length(chunk));
        code := 1;
      end;
    end;
  finally
    extra.Free;
    p.Free;
    log.Free;
  end;
  ini := TIniFile.Create(dir + 'run.ini');
  try
    ini.WriteString('run', 'Job', j.Name);
    ini.WriteString('run', 'Path', j.Path);
    ini.WriteString('run', 'Profile', j.Profile);
    ini.WriteString('run', 'Start', FormatDateTime('yyyy-mm-dd hh:nn:ss', t0));
    ini.WriteString('run', 'End', FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
    ini.WriteInteger('run', 'Seconds', SecondsBetween(Now, t0));
    ini.WriteInteger('run', 'Code', code);
  finally
    ini.Free;
  end;
  Lock.Acquire;
  try
    k := JobIdx(Id);
    if k >= 0 then
    begin
      Jobs[k].LastEnd := Now;
      Jobs[k].LastCode := code;
      Jobs[k].LastDir := ExtractFileName(ExcludeTrailingPathDelimiter(dir));
      SaveState;
      j := Jobs[k];
    end;
    RunningId := '';
    RunLine := '';
    RunDir := '';
  finally
    Lock.Release;
  end;
  SrvLog(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + _('Xong') + ' "' + j.Name + '" – ' + _('mã thoát') + ' ' + IntToStr(code));
  Prune(j);
end;

{ TRunner }

procedure TRunner.Execute;
var
  tick, i: Integer;
  id: string;
  base, nr: TDateTime;
begin
  tick := 0;
  while not Terminated do
  begin
    if tick mod 20 = 0 then
    begin
      Lock.Acquire;
      try
        for i := 0 to High(Jobs) do
          with Jobs[i] do
            if Enabled and (Schedule <> '') and (RunningId <> Id) and (RunQueue.IndexOf(Id) < 0) then
            begin
              base := Max(LastRun, Max(Created, StartedAt));
              nr := NextRun(Schedule, base);
              if (nr > 0) and (nr <= Now) then
                RunQueue.Add(Id);
            end;
      finally
        Lock.Release;
      end;
    end;
    Inc(tick);
    id := '';
    Lock.Acquire;
    try
      if (RunningId = '') and (RunQueue.Count > 0) then
      begin
        id := RunQueue[0];
        RunQueue.Delete(0);
      end;
    finally
      Lock.Release;
    end;
    if id <> '' then
    begin
      // lỗi một lần chạy (VD không tạo được thư mục / run.log – ổ đầy, mất quyền) không được làm chết luồng lịch
      try
        RunJob(id);
      except
        on E: Exception do
        begin
          SrvLog(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + _('Lỗi: ') + E.Message);
          Lock.Acquire;
          try
            RunningId := '';
            RunLine := '';
            RunDir := '';
          finally
            Lock.Release;
          end;
          Sleep(1000);
        end;
      end;
    end
    else
      Sleep(1000);
  end;
end;

{ ---------- phiên đăng nhập ---------- }

function NewSession: string;
var
  i: Integer;
begin
  Result := RandomHex(24);
  Lock.Acquire;
  try
    // dọn phiên đã hết hạn (phiên không quay lại thì trước đây ở mãi trong bộ nhớ)
    for i := Sessions.Count - 1 downto 0 do
      if StrToFloatDef(Sessions.ValueFromIndex[i], 0) <= Now then
        Sessions.Delete(i);
    Sessions.Values[Result] := FloatToStr(Now + 12 / 24);
  finally
    Lock.Release;
  end;
end;

function ValidSession(const Sid: string): Boolean;
var
  v: string;
begin
  Result := False;
  if (Length(Sid) <> 48) then
    Exit;
  Lock.Acquire;
  try
    v := Sessions.Values[Sid];
    if v <> '' then
    begin
      Result := StrToFloatDef(v, 0) > Now;
      if not Result then
        Sessions.Values[Sid] := '';
    end;
  finally
    Lock.Release;
  end;
end;

function CsrfOf(const Sid: string): string;
begin
  Result := Copy(LowerCase(SHA1Print(SHA1String('csrf:' + Sid))), 1, 32);
end;

procedure SetPassword(const Pwd: string);
begin
  PwdSalt := RandomHex(16);
  PwdHash := Pbkdf2(Pwd, PwdSalt, 20000);
end;

function CheckPassword(const Pwd: string): Boolean;
begin
  Result := (PwdHash <> '') and (Pbkdf2(Pwd, PwdSalt, 20000) = PwdHash);
end;

{ ---------- HTML ---------- }

const
  CSS =
    ':root{--ink:#0F172A;--tx:#334155;--mu:#64748B;--ln:#E2E8F0;--sf:#F1F5F9;--pr:#2563EB;--ok:#15803D;--wn:#D97706;--dg:#DC2626}' +
    '*{box-sizing:border-box}body{margin:0;background:#F8FAFC;color:var(--tx);font:15px/1.5 "Exo 2",system-ui,Segoe UI,Roboto,sans-serif}' +
    'a{color:var(--pr);text-decoration:none}a:hover{text-decoration:underline}' +
    'header{background:#0F172A;color:#fff;padding:10px 20px;display:flex;align-items:center;gap:14px;flex-wrap:wrap}' +
    'header svg{width:38px;height:38px}.nm{font:700 22px "Chakra Petch",sans-serif}.nm b{color:#FDE047}.nm span{color:#3d9bff}' +
    '.tg{font-size:12px;color:#94A3B8}nav{display:flex;gap:4px;margin-left:auto;flex-wrap:wrap}' +
    'nav a{color:#CBD5E1;padding:6px 12px;border-radius:8px;font-weight:600}nav a.on,nav a:hover{background:#1E293B;color:#fff;text-decoration:none}' +
    'main{max-width:1180px;margin:0 auto;padding:18px 16px 40px}h1{font:700 24px "Chakra Petch",sans-serif;color:var(--ink);margin:6px 0 14px}' +
    'h2{font:700 18px "Chakra Petch",sans-serif;color:var(--ink);margin:0 0 10px}' +
    '.card{background:#fff;border:1px solid var(--ln);border-radius:12px;padding:16px;margin-bottom:16px}' +
    '.kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:12px;margin-bottom:16px}' +
    '.kpi{background:#fff;border:1px solid var(--ln);border-radius:12px;padding:12px 14px}.kpi .v{font:700 22px "Chakra Petch",sans-serif;color:var(--ink)}.kpi .l{font-size:12.5px;color:var(--mu)}' +
    '.tw{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:14px}th{background:var(--sf);text-align:left;font-weight:700;color:var(--ink)}' +
    'th,td{padding:7px 9px;border-bottom:1px solid var(--ln);vertical-align:top}td.n,th.n{text-align:right}' +
    '.btn{display:inline-flex;align-items:center;gap:6px;border:1px solid var(--ln);background:#fff;color:var(--ink);border-radius:8px;padding:6px 12px;font:600 14px "Exo 2",sans-serif;cursor:pointer}' +
    '.btn:hover{background:var(--sf);text-decoration:none}.btn.pr{background:var(--pr);border-color:var(--pr);color:#fff}.btn.pr:hover{background:#1D4ED8}' +
    '.btn.dg{color:var(--dg)}form.in{display:inline}' +
    '.st{display:inline-block;font-size:12px;font-weight:700;padding:1px 8px;border-radius:9px;color:#fff;white-space:nowrap}' +
    '.st.ok{background:var(--ok)}.st.er{background:var(--dg)}.st.run{background:var(--pr)}.st.no{background:#94A3B8}.st.wn{background:var(--wn)}' +
    'label{display:block;font-weight:600;color:var(--ink);margin:12px 0 4px}input[type=text],input[type=password],input[type=number],input[type=time],select,textarea' +
    '{width:100%;height:42px;padding:8px 12px;border:1px solid #CBD5E1;border-radius:10px;font:15px "Exo 2",sans-serif;color:var(--ink);' +
    'background:#fff;box-shadow:0 1px 2px rgba(15,23,42,.05);transition:border-color .15s,box-shadow .15s}' +
    'textarea{height:auto}input:hover,select:hover,textarea:hover{border-color:#94A3B8}' +
    'input:focus,select:focus,textarea:focus{outline:none;border-color:var(--pr);box-shadow:0 0 0 3px rgba(37,99,235,.18)}' +
    // ô chọn xổ xuống: bỏ kiểu mặc định của trình duyệt, mũi tên chevron mảnh cùng tông màu
    'select{-webkit-appearance:none;-moz-appearance:none;appearance:none;cursor:pointer;padding-right:38px;' +
    'background:#fff url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 width=%2716%27 height=%2716%27 viewBox=%270 0 24 24%27 ' +
    'fill=%27none%27 stroke=%27%2364748B%27 stroke-width=%272.2%27 stroke-linecap=%27round%27 stroke-linejoin=%27round%27%3E%3Cpath d=%27m6 9 6 6 6-6%27/%3E%3C/svg%3E")' +
    ' no-repeat right 12px center}select:focus{background-image:url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 width=%2716%27 ' +
    'height=%2716%27 viewBox=%270 0 24 24%27 fill=%27none%27 stroke=%27%232563EB%27 stroke-width=%272.2%27 stroke-linecap=%27round%27 ' +
    'stroke-linejoin=%27round%27%3E%3Cpath d=%27m18 15-6-6-6 6%27/%3E%3C/svg%3E")}select::-ms-expand{display:none}' +
    'option{font:15px "Exo 2",sans-serif;color:var(--ink)}input[type=time]::-webkit-calendar-picker-indicator{opacity:.55;cursor:pointer}' +
    'input[type=checkbox]{width:17px;height:17px;accent-color:var(--pr);cursor:pointer;margin:0}' +
    // Chrome / Edge 135+: tự vẽ cả danh sách xổ xuống (trình duyệt khác giữ danh sách của hệ điều hành)
    '@supports (appearance:base-select){select,::picker(select){appearance:base-select}select::picker-icon{display:none}' +
    '::picker(select){border:1px solid var(--ln);border-radius:12px;padding:6px;margin-top:6px;background:#fff;' +
    'box-shadow:0 12px 32px rgba(15,23,42,.16);max-height:320px}' +
    'select option{padding:8px 12px;border-radius:8px;cursor:pointer;color:var(--ink)}' +
    'select option:hover,select option:focus-visible{background:var(--sf);outline:none}' +
    'select option:checked{background:#EFF6FF;color:var(--pr);font-weight:600}select option::checkmark{display:none}' +
    'select{display:flex;align-items:center}select selectedcontent{display:block;flex:1;line-height:24px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}}' +
    '.row .btn{height:42px}' +
    '.row{display:flex;gap:12px;flex-wrap:wrap}.row>div{flex:1 1 220px}.chk{display:flex;gap:16px;flex-wrap:wrap;margin-top:6px}' +
    '.chk label{display:flex;align-items:center;gap:6px;font-weight:400;margin:0}.note{color:var(--mu);font-size:13px}' +
    '.err{background:#FEF2F2;border:1px solid #FECACA;color:#991B1B;border-radius:8px;padding:8px 12px;margin-bottom:12px}' +
    '.msg{background:#EFF6FF;border:1px solid #BFDBFE;color:#1E3A8A;border-radius:8px;padding:8px 12px;margin-bottom:12px}' +
    '#pick{border:1px solid var(--ln);border-radius:8px;max-height:260px;overflow:auto;margin-top:6px;display:none}' +
    '#pick div{padding:5px 10px;cursor:pointer;border-bottom:1px solid var(--sf)}#pick div:hover{background:var(--sf)}' +
    'pre{background:#0F172A;color:#E2E8F0;padding:12px;border-radius:8px;overflow:auto;max-height:460px;font-size:12.5px}' +
    'footer{text-align:center;color:var(--mu);font-size:12.5px;padding:10px}footer b{color:#F87171}footer span{color:#3d9bff}' +
    '.login{max-width:380px;margin:60px auto}@media(max-width:640px){nav{margin-left:0}th,td{padding:6px}}';

function Page(const Title, Active, Body, Sid: string; Refresh: Integer = 0): string;

  function Nav(const Href, Key, Cap: string): string;
  begin
    Result := '<a href="' + Href + '"' + IfThen(Active = Key, ' class="on"') + '>' + H(Cap) + '</a>';
  end;

begin
  Result := '<!doctype html><html lang="' + CurLang + '"><head><meta charset="utf-8">' +
    '<meta name="viewport" content="width=device-width,initial-scale=1">' +
    IfThen(Refresh > 0, '<meta http-equiv="refresh" content="' + IntToStr(Refresh) + '">') +
    '<title>' + H(Title) + ' – ' + AppName + '</title>' +
    '<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>' +
    '<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">' +
    '<style>' + CSS + '</style></head><body><header>' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
    '</span></div><div class="tg">' + H(_('Bản máy chủ · lịch quét & báo cáo qua web')) + '</div></div>';
  if Sid <> '' then
    Result := Result + '<nav>' + Nav('/', 'home', _('Tổng quan')) + Nav('/jobs', 'jobs', _('Công việc')) +
      Nav('/reports', 'reports', _('Báo cáo')) + Nav('/tools', 'tools', _('Công cụ')) + Nav('/settings', 'settings', _('Cài đặt')) +
      '<a href="/logout">' + H(_('Đăng xuất')) + '</a></nav>';
  Result := Result + '</header><main>' + Body + '</main><footer>' + AppName + ' ' + AppVersion +
    _(' · Nhà phát triển ') + '<a href="' + DeveloperUrl + '"><b>tin</b><span>software</span></a> · ' +
    H(_('Chỉ đọc vùng dữ liệu – không sửa, xoá hay đổi quyền file.')) + '</footer></body></html>';
end;

function StatusTag(Code: Integer; Running: Boolean): string;
begin
  if Running then
    Result := '<span class="st run">' + H(_('đang chạy')) + '</span>'
  else if Code = 0 then
    Result := '<span class="st ok">' + H(_('xong')) + '</span>'
  else if Code = 130 then
    Result := '<span class="st wn">' + H(_('đã dừng')) + '</span>'
  else if Code < 0 then
    Result := '<span class="st no">' + H(_('chưa chạy')) + '</span>'
  else
    Result := '<span class="st er">' + Format(H(_('lỗi (mã %d)')), [Code]) + '</span>';
end;

function PostBtn(const Action, Cap, Csrf: string; Cls: string = ''; const Confirm: string = ''): string;
begin
  Result := '<form class="in" method="post" action="' + Action + '"' +
    IfThen(Confirm <> '', ' onsubmit="return confirm(''' + H(Confirm) + ''')"') + '><input type="hidden" name="csrf" value="' +
    Csrf + '"><button class="btn ' + Cls + '">' + H(Cap) + '</button></form>';
end;

function ReportLinks(const J: TJob; const RunName: string): string;
const
  FILES: array[0..8] of string = ('report.html', 'report.pdf', 'report.csv', 'security.html', 'security.csv',
    'duplicates.html', 'duplicates.csv', 'open-files.csv', 'run.log');
var
  i: Integer;
  d, cap: string;
begin
  Result := '';
  d := IncludeTrailingPathDelimiter(JobDir(J)) + RunName + PathDelim;
  for i := 0 to High(FILES) do
    if FileExists(d + FILES[i]) then
    begin
      case i of
        0: cap := _('Báo cáo');
        1: cap := 'PDF';
        2: cap := 'CSV';
        3: cap := _('Bảo mật');
        4: cap := _('Bảo mật CSV');
        5: cap := _('Trùng lặp');
        6: cap := _('Trùng lặp CSV');
        7: cap := _('File đang mở');
      else
        cap := _('Nhật ký');
      end;
      Result := Result + IfThen(Result <> '', ' · ') + '<a href="/files/' + UrlEnc(ExtractFileName(JobDir(J))) + '/' +
        UrlEnc(RunName) + '/' + FILES[i] + '" target="_blank">' + H(cap) + '</a>';
    end;
end;

{ ---------- TWeb ---------- }

procedure SendHtml(var R: TFPHTTPConnectionResponse; const S: string; Code: Integer = 200);
begin
  R.Code := Code;
  R.ContentType := 'text/html; charset=utf-8';
  R.SetCustomHeader('Cache-Control', 'no-store');
  R.SetCustomHeader('X-Frame-Options', 'SAMEORIGIN');
  R.SetCustomHeader('X-Content-Type-Options', 'nosniff');
  R.Content := S;
end;

procedure Redirect(var R: TFPHTTPConnectionResponse; const Url: string);
begin
  R.Code := 303;
  R.SetCustomHeader('Location', Url);
  R.Content := '';
end;

function MimeOf(const F: string): string;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(F));
  if (e = '.html') or (e = '.htm') then
    Result := 'text/html; charset=utf-8'
  else if e = '.pdf' then
    Result := 'application/pdf'
  else if e = '.csv' then
    Result := 'text/csv; charset=utf-8'
  else if (e = '.log') or (e = '.ini') or (e = '.txt') then
    Result := 'text/plain; charset=utf-8'
  else if e = '.xlsx' then
    Result := 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  else
    Result := 'application/octet-stream';
end;

function RecycleOptFor(const Paths: string): TRecycleOpt;
begin
  Result := DefaultRecycleOpt;
  Result.Extra := Paths;
  Result.Others := True;
end;

procedure TWeb.Handle(Sender: TObject; var ARequest: TFPHTTPConnectionRequest; var AResponse: TFPHTTPConnectionResponse);
var
  path, sid, csrf, m, body, s, id, msg: string;
  i, k: Integer;
  j: TJob;
  l: TStringList;
  prof: TProfileList;
  running, lok: Boolean;
  lic: TLicense;
  nr: TDateTime;
  ini: TIniFile;
  fs: TFileStream;
  a: TStringArray;
  mc: TMailCfg;
  ac: TAlertCfg;
  rp: TRemoteProfile;
  rk: TRemoteKind;

  function F(const N: string): string;
  begin
    Result := ARequest.ContentFields.Values[N];
  end;

  function Q(const N: string): string;
  begin
    Result := ARequest.QueryFields.Values[N];
  end;

  function PostOk: Boolean;
  begin
    Result := (m = 'POST') and CtEq(F('csrf'), csrf);
  end;

  procedure LoginPage(const Err: string);
  begin
    SendHtml(AResponse, Page(_('Đăng nhập'), '', '<div class="card login"><h1>' + H(_('Đăng nhập')) + '</h1>' +
      IfThen(Err <> '', '<div class="err">' + H(Err) + '</div>') +
      '<form method="post" action="/login"><label>' + H(_('Mật khẩu quản trị')) +
      '</label><input type="password" name="password" autofocus required>' +
      '<p><button class="btn pr">' + H(_('Đăng nhập')) + '</button></p></form></div>', ''));
  end;

  { Cài đặt › Email & cảnh báo (PRO) – dùng chung mail.ini với dòng lệnh }
  { POST /mcp – MCP Streamable HTTP (chỉ trả JSON, không mở luồng SSE). Xác thực: Authorization: Bearer <token>
    (Cài đặt › Trợ lý AI hoặc biến môi trường TFA_MCP_TOKEN). Phạm vi = vùng dữ liệu của máy chủ. }
  procedure McpHttp;
  var
    auth, tok, envTok, origin, host, resp: string;
    okAuth: Boolean;
  begin
    AResponse.ContentType := 'application/json; charset=utf-8';
    envTok := Trim(GetEnvironmentVariable('TFA_MCP_TOKEN'));
    if (McpTokHash = '') and (envTok = '') then
    begin
      AResponse.Code := 403;
      AResponse.Content := '{"error":"MCP is not enabled on this server – create a token in Settings › AI assistant (MCP)"}';
      Exit;
    end;
    // chống DNS rebinding: Origin (nếu có) phải cùng máy chủ
    origin := ARequest.GetFieldByName('Origin');
    host := ARequest.Host;
    if (origin <> '') and (host <> '') and not EndsText('//' + host, origin) then
    begin
      AResponse.Code := 403;
      AResponse.Content := '{"error":"origin not allowed"}';
      Exit;
    end;
    auth := ARequest.Authorization;
    tok := '';
    if SameText(Copy(auth, 1, 7), 'Bearer ') then
      tok := Trim(Copy(auth, 8, MaxInt));
    okAuth := (tok <> '') and (((envTok <> '') and CtEq(tok, envTok)) or ((McpTokHash <> '') and CtEq(Sha256String(tok), McpTokHash)));
    if not okAuth then
    begin
      Sleep(500);
      AResponse.Code := 401;
      AResponse.SetCustomHeader('WWW-Authenticate', 'Bearer realm="tFolderAudit MCP"');
      AResponse.Content := '{"error":"invalid or missing bearer token"}';
      Exit;
    end;
    if m <> 'POST' then
    begin
      AResponse.Code := 405;
      AResponse.SetCustomHeader('Allow', 'POST');
      AResponse.Content := '{"error":"only POST is supported (no SSE stream)"}';
      Exit;
    end;
    McpLock.Acquire;
    try
      McpOpt.Transport := 'http';
      McpOpt.AllowWrite := McpWrite;
      McpOpt.Roots := StringReplace(Trim(DataRoots.Text), LineEnding, ';', [rfReplaceAll]);
      McpNotify := nil;
      resp := McpHandle(ARequest.Content);
    finally
      McpLock.Release;
    end;
    if resp = '' then
    begin
      AResponse.Code := 202;
      AResponse.Content := '';
    end
    else
      AResponse.Content := resp;
  end;

  function McpForm(const NewToken: string): string;
  var
    url, on: string;
  begin
    url := 'http://' + IfThen(ARequest.Host <> '', ARequest.Host, _('<máy-chủ>:8080')) + '/mcp';
    on := IfThen((McpTokHash <> '') or (Trim(GetEnvironmentVariable('TFA_MCP_TOKEN')) <> ''), _('đang bật'), _('đang tắt'));
    Result := '<div class="card" id="mcp"><h2>' + H(_('Trợ lý AI (MCP)')) + ' <small class="note">PRO</small></h2>' +
      '<p>' + H(_('Cho trợ lý AI (Claude, VS Code, Cursor…) hỏi trực tiếp dữ liệu của máy chủ này: dung lượng, file lớn, file trùng, loại file, phân quyền, bảo mật, xu hướng – trong phạm vi vùng dữ liệu.')) + '</p>' +
      '<table><tbody><tr><th>' + H(_('Trạng thái')) + '</th><td>' + H(on) + '</td></tr>' +
      '<tr><th>' + H(_('Địa chỉ')) + '</th><td><code>' + H(url) + '</code></td></tr></tbody></table>';
    if NewToken <> '' then
      Result := Result + '<div class="msg">' + H(_('Token mới (chỉ hiện một lần – sao chép ngay):')) + '<br><code style="word-break:break-all">' +
        H(NewToken) + '</code></div><p class="note">' + H(_('Claude Code:')) + ' <code>claude mcp add --transport http tfolderaudit ' + H(url) +
        ' --header "Authorization: Bearer ' + H(NewToken) + '"</code></p>';
    Result := Result + '<form method="post" action="/settings/mcp"><input type="hidden" name="csrf" value="' + csrf + '">' +
      '<label><input type="checkbox" name="write" value="1"' + IfThen(McpWrite, ' checked') + '> ' +
      H(_('Cho phép công cụ ghi (cách ly file trùng, sửa đuôi, hoàn tác) – luôn 2 bước có mã xác nhận')) + '</label>' +
      '<p><button class="btn pr" name="act" value="gen">' + H(IfThen(McpTokHash <> '', _('Tạo token mới (token cũ hết hiệu lực)'), _('Bật & tạo token'))) +
      '</button> <button class="btn" name="act" value="save">' + H(_('Lưu')) + '</button>' +
      IfThen(McpTokHash <> '', ' <button class="btn" name="act" value="off">' + H(_('Tắt MCP')) + '</button>') + '</p></form>' +
      '<p class="note">' + H(_('Dữ liệu trả cho trợ lý AI sẽ được gửi tới nhà cung cấp AI đó. Mỗi lần gọi được ghi vào mcp-log.csv (thư mục cấu hình).')) +
      IfThen(not ProAllowed(pfMcp), ' ' + H(ProLockedMsg(pfMcp)), '') + '</p></div>';
  end;

  function ProForm: string;
  var
    L: TLicense;
    st: string;
  begin
    st := ProStatusText;
    Result := '<div class="card" id="pro"><h2>' + H(_('Kích hoạt Pro')) + '</h2><p style="font-weight:600;color:' +
      IfThen(ProState = psLicensed, '#15803D', IfThen(ProState = psTrial, '#2563EB', '#DC2626')) + '">' + H(st) + '</p>';
    if CurrentLicense(L) then
      Result := Result + '<p class="note">' + H(Format(_('Số mã %s · cấp ngày %s · %s'), [L.Id,
        FormatDateTime('dd"/"mm"/"yyyy', L.Issued), PlanName(L.Plan)])) + '</p>';
    Result := Result + '<p class="note">' + H(_('Mã máy này:') + ' ' + MachineId + ' (' + MachineName + ')') + '</p>' +
      '<form method="post" action="/settings/license"><input type="hidden" name="csrf" value="' + csrf + '">' +
      '<label>' + H(_('Mã ngắn TFA- / TKS-XXXX-XXXX-XXXX-XXXX (online) hoặc mã dài TFA1- / TKS1-… (offline) – TKS = tKit Trọn bộ, mở Pro mọi app tKit')) + '</label>' +
      '<textarea name="lic" rows="3" style="width:100%;font-family:monospace"></textarea>' +
      '<p><button class="btn pr">' + H(_('Kích hoạt')) + '</button></p></form>';
    if CurrentLicense(L) and (Trim(GetEnvironmentVariable('TFA_LICENSE')) = '') then
      Result := Result + '<form method="post" action="/settings/unlicense" onsubmit="return confirm(''' +
        H(_('Gỡ mã kích hoạt Pro khỏi máy này?')) + ''')"><input type="hidden" name="csrf" value="' + csrf + '">' +
        '<button class="btn">' + H(_('Gỡ mã khỏi máy này')) + '</button></form>';
    Result := Result + '<p class="note">' + H(_('Docker / NAS: có thể đặt mã qua biến môi trường TFA_LICENSE (mã dài hoặc đường dẫn file .lic).')) +
      '</p></div>';
  end;

  { Cài đặt › Nguồn quét từ xa (thử nghiệm) – dùng chung remote.ini với app & dòng lệnh }
  function RemoteForm: string;
  var
    sl: TStringList;
    rp: TRemoteProfile;
    qi: Integer;
    rk: TRemoteKind;
    ed: string;

    function Inp(const N, Cap, V: string; const Typ: string = 'text'; const Ph: string = ''): string;
    begin
      Result := '<div><label>' + H(Cap) + '</label><input type="' + Typ + '" name="' + N + '" value="' + H(V) + '"' +
        IfThen(Ph <> '', ' placeholder="' + H(Ph) + '"') + '></div>';
    end;

    function Btn(const Act, Name, Cap: string; const Cls: string = ''; const Conf: string = ''): string;
    begin
      Result := '<form method="post" action="' + Act + '?name=' + UrlEnc(Name) + '" style="display:inline"' +
        IfThen(Conf <> '', ' onsubmit="return confirm(''' + H(Conf) + ''')"') + '><input type="hidden" name="csrf" value="' +
        csrf + '"><button class="btn ' + Cls + '">' + H(Cap) + '</button></form> ';
    end;

  begin
    Result := '<div class="card" id="remote"><h2>' + H(_('Nguồn quét từ xa')) + ' <span class="note">' + H(_('thử nghiệm')) +
      '</span></h2><p class="note">' + H(_('FTP / FTPS / SFTP, OneDrive / SharePoint (PRO) – chỉ đọc danh sách thư mục & file, không tải nội dung, không sửa gì trên máy chủ. Công việc quét dùng đường dẫn <loại>://<tên kết nối>/<thư mục>, VD sftp://NAS01/data.')) + '</p>' +
      '<form method="post" action="/settings/remoteon"><input type="hidden" name="csrf" value="' + csrf + '">' +
      '<label><input type="checkbox" name="on" value="1"' + IfThen(RemoteEnabled, ' checked') + ' onchange="this.form.submit()"> ' +
      H(_('Bật nguồn quét từ xa (bản thử nghiệm, chưa kiểm thử đầy đủ)')) + '</label></form>';
    if not RemoteEnabled then
      Exit(Result + '</div>');
    // đang đăng nhập OneDrive / SharePoint
    if (M365Name <> '') and (M365Name <> '#mail') and (Now < M365Until) then
      Result := Result + '<div class="msg">' + H(Format(_('Đăng nhập %s: mở %s và nhập mã %s, đăng nhập xong bấm "Đã đăng nhập".'),
        [M365Name, M365Url, M365Code])) + ' ' + Btn('/settings/remotepoll', M365Name, _('Đã đăng nhập'), 'pr') + '</div>';
    sl := ListRemoteProfiles;
    try
      if sl.Count > 0 then
      begin
        Result := Result + '<table><thead><tr><th>' + H(_('Tên')) + '</th><th>' + H(_('Đường dẫn quét')) + '</th><th>' +
          H(_('Máy chủ / tài khoản')) + '</th><th></th></tr></thead><tbody>';
        for qi := 0 to sl.Count - 1 do
          if LoadRemoteProfile(sl[qi], rp) then
            Result := Result + '<tr><td><a href="/settings?remote=' + UrlEnc(rp.Name) + '#remote">' + H(rp.Name) + '</a></td><td><code>' +
              H(ProfileUri(rp)) + '</code></td><td>' + H(IfThen(IsM365Kind(rp.Kind), IfThen(rp.Account <> '', rp.Account,
              _('chưa đăng nhập')), rp.User + IfThen(rp.User <> '', '@') + rp.Host + IfThen(rp.Port > 0, ':' + IntToStr(rp.Port)))) +
              '</td><td style="white-space:nowrap">' + Btn('/settings/remotetest', rp.Name, _('Thử')) +
              IfThen(IsM365Kind(rp.Kind), Btn('/settings/remotelogin', rp.Name, _('Đăng nhập'))) +
              Btn('/settings/remotedel', rp.Name, _('Xoá'), 'dg', _('Xoá kết nối này?')) + '</td></tr>';
        Result := Result + '</tbody></table>';
      end;
    finally
      sl.Free;
    end;
    // thêm / sửa kết nối
    ed := Q('remote');
    if (ed = '') or not LoadRemoteProfile(ed, rp) then
    begin
      rp := DefaultRemoteProfile(rkSftp);
      ed := '';
    end;
    Result := Result + '<form method="post" action="/settings/remotesave" style="margin-top:14px"><input type="hidden" name="csrf" value="' +
      csrf + '"><h3>' + H(IfThen(ed = '', _('Thêm kết nối'), _('Sửa kết nối ') + ed)) + '</h3><div class="row">' +
      Inp('name', _('Tên kết nối'), rp.Name, 'text', 'NAS01') + '<div><label>' + H(_('Loại')) + '</label><select name="kind">';
    for rk := Low(TRemoteKind) to High(TRemoteKind) do
      Result := Result + '<option value="' + REMOTE_SCHEMES[rk] + '"' + IfThen(rk = rp.Kind, ' selected') + '>' +
        H(RemoteKindName(rk)) + '</option>';
    Result := Result + '</select></div>' + Inp('host', _('Máy chủ'), rp.Host, 'text', '10.0.0.5') +
      Inp('port', _('Cổng (0 = mặc định)'), IntToStr(rp.Port), 'number') + '</div><div class="row">' +
      Inp('user', _('Tài khoản'), rp.User) + '<div><label>' + H(_('Mật khẩu')) + '</label><input type="password" name="pass" placeholder="' +
      H(IfThen(rp.Pass <> '', _('đã lưu – để trống nếu không đổi'), '')) + '"></div>' +
      Inp('root', _('Thư mục gốc (tuỳ chọn)'), rp.Root, 'text', '/volume1/data') + '</div><div class="row">' +
      Inp('hostkey', _('SFTP: vân tay SHA256 khoá máy chủ'), rp.HostKey, 'text', 'SHA256:…') +
      '<div><label>&nbsp;</label><label><input type="checkbox" name="insecure" value="1"' + IfThen(rp.IgnoreCert, ' checked') + '> ' +
      H(_('FTPS: chấp nhận chứng chỉ tự ký')) + '</label></div></div>' +
      '<details' + IfThen(IsM365Kind(rp.Kind), ' open') + '><summary>' + H(_('OneDrive / SharePoint (PRO)')) + '</summary><div class="row">' +
      Inp('site', _('Địa chỉ site SharePoint'), rp.SiteUrl, 'text', 'https://contoso.sharepoint.com/sites/KeToan') +
      Inp('library', _('Thư viện tài liệu'), rp.DocLib) + '</div><div class="row">' +
      Inp('tenant', _('Tenant (tuỳ chọn)'), rp.Tenant, 'text', 'contoso.onmicrosoft.com') +
      Inp('clientid', _('Client ID (Microsoft Entra ID)'), rp.ClientId) + '</div></details>' +
      '<p class="note">' + H(_('Vân tay khoá SSH: chạy ssh-keyscan <máy> | ssh-keygen -lf - trên máy tin cậy (dạng SHA256:…). Để trống = không kiểm tra khoá máy chủ (không an toàn).')) + '</p>' +
      '<p><button class="btn pr">' + H(_('Lưu kết nối')) + '</button>' + IfThen(ed <> '', ' <a class="btn" href="/settings#remote">' +
      H(_('Thêm kết nối khác')) + '</a>') + '</p></form></div>';
  end;

  function MailForm: string;
  var
    c: TMailCfg;
    al: TAlertCfg;
    q: Integer;

    function Inp(const N, Cap, V: string; const Typ: string = 'text'; const Ph: string = ''): string;
    begin
      Result := '<div><label>' + H(Cap) + '</label><input type="' + Typ + '" name="' + N + '" value="' + H(V) + '"' +
        IfThen(Ph <> '', ' placeholder="' + H(Ph) + '"') + '></div>';
    end;

    function Ck(const N, Cap: string; V: Boolean): string;
    begin
      Result := '<label><input type="checkbox" name="' + N + '" value="1"' + IfThen(V, ' checked') + '> ' + H(Cap) + '</label>';
    end;

  begin
    c := LoadMailCfg;
    al := LoadAlertCfg;
    Result := '<form method="post" action="/settings/mail" class="card" id="mail"><input type="hidden" name="csrf" value="' + csrf + '">' +
      '<h2>' + H(_('Email & cảnh báo')) + ' <span class="note">PRO</span></h2>' +
      '<p class="note">' + H(_('Gửi báo cáo / cảnh báo sau mỗi lần chạy theo lựa chọn của từng công việc. Biến môi trường TFA_SMTP_* ghi đè các ô này.')) + '</p>' +
      IfThen(RemoteEnabled or (c.Via = MAIL_VIA_GRAPH), '<div class="row"><div><label>' + H(_('Cách gửi')) + '</label><select name="via">' +
      '<option value="0">SMTP</option><option value="1"' + IfThen(c.Via = MAIL_VIA_GRAPH, ' selected') + '>' +
      H(_('Microsoft 365 – Microsoft Graph (thử nghiệm)')) + '</option></select></div>' +
      Inp('gclientid', _('Graph: Client ID (Microsoft Entra ID)'), c.GClientId) + Inp('gtenant', _('Graph: tenant (tuỳ chọn)'), c.GTenant, 'text', 'organizations') +
      '</div><p class="note">' + H(IfThen(c.GAccount <> '', _('Đã đăng nhập Microsoft 365: ') + c.GAccount,
      _('Graph: lưu rồi bấm "Đăng nhập Microsoft 365" ở cuối thẻ (mã thiết bị, quyền Mail.Send) – không cần máy chủ SMTP / mật khẩu.'))) + '</p>') +
      '<div class="row">' + Inp('host', _('Máy chủ SMTP'), c.Host, 'text', 'smtp.office365.com') +
      Inp('port', _('Cổng'), IntToStr(c.Port), 'number') +
      '<div><label>' + H(_('Bảo mật')) + '</label><select name="security">';
    for q := 0 to 2 do
      Result := Result + '<option value="' + IntToStr(q) + '"' + IfThen(c.Security = q, ' selected') + '>' + H(MailSecName(q)) + '</option>';
    Result := Result + '</select></div></div><div class="row">' + Inp('user', _('Tài khoản'), c.User) +
      '<div><label>' + H(_('Mật khẩu / mật khẩu ứng dụng')) + '</label><input type="password" name="pass" placeholder="' +
      H(IfThen(c.Pass <> '', _('đã lưu – để trống nếu không đổi'), '')) + '"></div></div>' +
      '<div class="chk">' + Ck('clearpass', _('Xoá mật khẩu đã lưu'), False) + '</div>' +
      '<div class="row">' + Inp('from', _('Địa chỉ gửi'), c.From, 'email') + Inp('fromname', _('Tên người gửi'), c.FromName, 'text', AppName) + '</div>' +
      '<div class="row">' + Inp('to', _('Người nhận (ngăn cách ;)'), c.ToList) + Inp('prefix', _('Tiền tố tiêu đề'), c.Prefix) +
      Inp('maxmb', _('Đính kèm tối đa (MB)'), IntToStr(c.MaxAttachMB), 'number') + '</div>' +
      '<h2 style="margin-top:18px">' + H(_('Ngưỡng cảnh báo')) + '</h2>' +
      '<div class="chk">' + Ck('a_disk', _('Ổ đĩa sắp đầy'), al.DiskOn) + '</div><div class="row">' +
      Inp('a_diskpct', _('Đã dùng ≥ (%)'), IntToStr(al.DiskPct), 'number') +
      Inp('a_fulldays', _('Dự báo đầy trong ≤ (ngày, 0 = tắt)'), IntToStr(al.FullDays), 'number') + '</div>' +
      '<div class="chk">' + Ck('a_grow', _('Tăng đột biến so với lần quét trước'), al.GrowOn) + '</div><div class="row">' +
      Inp('a_growpct', _('Tăng ≥ (%)'), IntToStr(al.GrowPct), 'number') + Inp('a_growmin', _('và ít nhất (MB)'), IntToStr(al.GrowMinMB), 'number') +
      Inp('a_growgb', _('hoặc tăng ≥ (GB)'), IntToStr(al.GrowGB), 'number') + '</div>' +
      '<div class="chk">' + Ck('a_quota', _('Nhóm dữ liệu / thư mục vượt hạn mức'), al.QuotaOn) + '</div>' +
      '<label>' + H(_('Hạn mức (mỗi dòng: tên nhóm dữ liệu hoặc thư mục = dung lượng)')) + '</label>' +
      '<textarea name="a_quotas" rows="3" style="width:100%" placeholder="' + H('Kế toán = 500 GB' + #10 + 'Du an6 = 2 TB') + '">' + {noi18n}
      H(StringReplace(al.Quotas, ';', #10, [rfReplaceAll])) + '</textarea><div class="row">' +
      Inp('a_quotawarn', _('Báo trước khi chạm (%)'), IntToStr(al.QuotaWarnPct), 'number') + '</div>' +
      '<div class="chk">' + Ck('a_ransom', _('Dấu hiệu mã độc tống tiền (gửi ngay, đánh dấu KHẨN)'), al.RansomOn) + '</div>' +
      '<p><button class="btn pr">' + H(_('Lưu')) + '</button> <button class="btn" formaction="/settings/mailtest">' +
      H(_('Lưu & gửi thư thử')) + '</button>' + IfThen(c.Via = MAIL_VIA_GRAPH, ' <button class="btn" formaction="/settings/remotemaillogin">' +
      H(_('Đăng nhập Microsoft 365')) + '</button>') + '</p>' +
      IfThen((M365Name = '#mail') and (Now < M365Until), '<div class="msg">' + H(Format(_('Mở %s và nhập mã %s, đăng nhập xong bấm "Đã đăng nhập".'),
      [M365Url, M365Code])) + ' <button class="btn pr" formaction="/settings/remotemailpoll">' + H(_('Đã đăng nhập')) + '</button></div>') +
      '</form>';
  end;

  procedure SetupPage(const Err: string);
  begin
    SendHtml(AResponse, Page(_('Thiết lập lần đầu'), '', '<div class="card login"><h1>' + H(_('Thiết lập lần đầu')) + '</h1>' +
      '<p class="note">' + H(_('Đặt mật khẩu quản trị cho giao diện web (ít nhất 8 ký tự). Có thể đặt sẵn bằng biến môi trường TFA_PASSWORD.')) + '</p>' +
      IfThen(Err <> '', '<div class="err">' + H(Err) + '</div>') +
      '<form method="post" action="/setup"><label>' + H(_('Mật khẩu')) + '</label><input type="password" name="p1" required>' +
      '<label>' + H(_('Nhập lại mật khẩu')) + '</label><input type="password" name="p2" required>' +
      '<p><button class="btn pr">' + H(_('Lưu')) + '</button></p></form></div>', ''));
  end;

  procedure StartSession;
  begin
    sid := NewSession;
    AResponse.SetCustomHeader('Set-Cookie', 'tfa_sid=' + sid + '; Path=/; HttpOnly; SameSite=Strict');
  end;

  function JobForm(const J: TJob; IsNew: Boolean; const Err: string): string;
  var
    kind, days, opts, roots: string;
    hh, mm, md, d, p: Integer;

    function Chk(const N, Cap: string; V: Boolean): string;
    begin
      Result := '<label><input type="checkbox" name="' + N + '" value="1"' + IfThen(V, ' checked') + '> ' + H(Cap) + '</label>';
    end;

    function Opt(const V, Cap, Cur: string): string;
    begin
      Result := '<option value="' + H(V) + '"' + IfThen(V = Cur, ' selected') + '>' + H(Cap) + '</option>';
    end;

  begin
    ParseSchedule(J.Schedule, kind, hh, mm, md, days);
    opts := Opt('', _('(mặc định)'), J.Profile);
    prof := TProfileList.Create;
    try
      prof.LoadAll;
      for p := 0 to prof.Count - 1 do
        opts := opts + Opt(prof[p].Name, prof[p].Name, J.Profile);
    finally
      prof.Free;
    end;
    roots := '';
    for p := 0 to DataRoots.Count - 1 do
      roots := roots + IfThen(roots <> '', ', ') + DataRoots[p];
    Result := '<h1>' + H(IfThen(IsNew, _('Thêm công việc quét'), _('Sửa công việc'))) + '</h1>' +
      IfThen(Err <> '', '<div class="err">' + H(Err) + '</div>') +
      '<form method="post" action="/job/save" class="card"><input type="hidden" name="csrf" value="' + csrf + '">' +
      '<input type="hidden" name="id" value="' + H(J.Id) + '">' +
      '<div class="row"><div><label>' + H(_('Tên công việc')) + '</label><input type="text" name="name" required value="' +
      H(J.Name) + '"></div><div><label>' + H(_('Hồ sơ báo cáo')) + '</label><select name="profile">' + opts + '</select></div></div>' +
      '<label>' + H(_('Thư mục cần quét')) + ' <span class="note">' + H(_('nhiều nguồn (PRO): ngăn cách bằng |')) +
      '</span></label><div class="row"><div style="flex:4 1 300px"><input type="text" id="path" name="path" required value="' +
      H(J.Path) + '"></div><div style="flex:0 0 auto"><button type="button" class="btn" onclick="pick(document.getElementById(''path'').value)">' +
      H(_('Chọn…')) + '</button></div></div><div id="pick"></div>' +
      IfThen(roots <> '', '<p class="note">' + H(_('Vùng dữ liệu được phép: ')) + H(roots) + '</p>') +
      '<label>' + H(_('Báo cáo cần tạo')) + '</label><div class="chk">' +
      Chk('html', _('Dung lượng HTML'), J.Html) + Chk('pdf', 'PDF', J.Pdf) + Chk('csv', 'CSV', J.Csv) +
      Chk('perm', _('kèm phân quyền'), J.Perm) + Chk('sec', _('Bảo mật'), J.SecOn) + Chk('secdeep', _('Bảo mật – kiểm tra sâu'), J.SecDeep) +
      Chk('dup', _('File trùng lặp'), J.Dup) + Chk('openf', _('File đang mở'), J.OpenF) + '</div>' +
      '<label>' + H(_('Gửi email sau khi chạy')) + ' <span class="note">PRO</span></label><select name="mail">' +
      Opt('0', MailModeName(mmNever), IntToStr(J.Mail)) + Opt('1', MailModeName(mmAlways), IntToStr(J.Mail)) +
      Opt('2', MailModeName(mmAlert), IntToStr(J.Mail)) + '</select>' +
      '<p class="note">' + H(_('Máy chủ SMTP, người nhận & ngưỡng cảnh báo: Cài đặt › Email & cảnh báo.')) + '</p>' +
      '<div class="row"><div><label>' + H(_('Lịch chạy')) + '</label><select name="kind">' +
      Opt('', _('Thủ công (bấm Chạy ngay)'), kind) + Opt('hourly', _('Mỗi giờ'), kind) + Opt('daily', _('Hằng ngày'), kind) +
      Opt('weekly', _('Hằng tuần'), kind) + Opt('monthly', _('Hằng tháng'), kind) + '</select></div>' +
      '<div><label>' + H(_('Giờ chạy')) + '</label><input type="time" name="time" value="' + Format('%.2d:%.2d', [hh, mm]) + '"></div>' +
      '<div><label>' + H(_('Ngày trong tháng (hằng tháng)')) + '</label><input type="number" min="1" max="31" name="mday" value="' +
      IntToStr(md) + '"></div></div><label>' + H(_('Thứ trong tuần (hằng tuần)')) + '</label><div class="chk">';
    for d := 1 to 7 do
      Result := Result + Chk('d_' + DAY_KEYS[d], DayName(d), Pos(DAY_KEYS[d], days) > 0);
    Result := Result + '</div><div class="row"><div><label>' + H(_('Giữ lại (số lần chạy gần nhất)')) +
      '</label><input type="number" min="1" max="1000" name="keep" value="' + IntToStr(Max(1, J.Keep)) + '"></div>' +
      '<div><label>' + H(_('Tham số dòng lệnh thêm (tuỳ chọn)')) + '</label><input type="text" name="extra" value="' + H(J.Extra) +
      '" placeholder="--units &quot;KeToan;KinhDoanh\*&quot; --exclude &quot;#recycle;@eaDir&quot;"></div></div>' +
      '<div class="chk" style="margin-top:12px">' + Chk('enabled', _('Bật lịch chạy'), J.Enabled) + '</div>' +
      '<p style="margin-top:16px"><button class="btn pr">' + H(_('Lưu')) + '</button> <a class="btn" href="/jobs">' + H(_('Huỷ')) +
      '</a></p></form>' +
      '<script>function pick(p){var b=document.getElementById("pick");fetch("/api/dirs?p="+encodeURIComponent(p||"")).then(r=>r.json()).then(d=>{' +
      'b.style.display="block";b.innerHTML="";if(d.parent!==null){var u=document.createElement("div");u.textContent="⬆ "+(d.parent||"' +
      H(_('(vùng dữ liệu)')) + '");u.onclick=()=>pick(d.parent);b.appendChild(u)}' +
      'd.dirs.forEach(x=>{var e=document.createElement("div");e.textContent="📁 "+x.name;e.onclick=()=>{document.getElementById("path").value=x.path;pick(x.path)};b.appendChild(e)});' +
      'if(d.error){var e=document.createElement("div");e.textContent=d.error;b.appendChild(e)}})}</script>';
  end;

  procedure DirsApi;
  var
    p, par: string;
    sr: TSearchRec;
    out: string;
    ok: Boolean;
    n: Integer;
  begin
    p := Q('p');
    out := '';
    par := 'null';
    AResponse.ContentType := 'application/json; charset=utf-8';
    if (p = '') or not PathAllowed(p) or not DirectoryExists(p) then
    begin
      if DataRoots.Count > 0 then
      begin
        for n := 0 to DataRoots.Count - 1 do
          out := out + IfThen(out <> '', ',') + '{"name":' + JsonStr(DataRoots[n]) + ',"path":' + JsonStr(DataRoots[n]) + '}';
        AResponse.Content := '{"parent":null,"dirs":[' + out + ']}';
        Exit;
      end;
      if p = '' then
        p := {$IFDEF WINDOWS}'C:\'{$ELSE}'/'{$ENDIF};
      if not DirectoryExists(p) then
      begin
        AResponse.Content := '{"parent":null,"dirs":[],"error":' + JsonStr(_('Không có thư mục này')) + '}';
        Exit;
      end;
    end;
    p := NormDir(p);
    ok := False;
    for n := 0 to DataRoots.Count - 1 do
      if NormDir(DataRoots[n]) = p then
        ok := True;
    if ok then
      par := '""'
    else if ExtractFileDir(p) <> p then
      par := JsonStr(ExtractFileDir(p));
    n := 0;
    if FindFirst(IncludeTrailingPathDelimiter(p) + '*', faDirectory, sr) = 0 then
    try
      repeat
        if (sr.Name <> '.') and (sr.Name <> '..') and ((sr.Attr and faDirectory) <> 0) and (n < 500) then
        begin
          out := out + IfThen(out <> '', ',') + '{"name":' + JsonStr(sr.Name) + ',"path":' +
            JsonStr(IncludeTrailingPathDelimiter(p) + sr.Name) + '}';
          Inc(n);
        end;
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
    AResponse.Content := '{"parent":' + par + ',"dirs":[' + out + ']}';
  end;

  procedure ServeFile;
  var
    rest, fn, base: string;
    x: Integer;
  begin
    // /files/<thư mục công việc>/<lần chạy>/<file>
    rest := Copy(path, Length('/files/') + 1, MaxInt);
    a := rest.Split(['/']);
    if (Length(a) <> 3) then
    begin
      SendHtml(AResponse, 'Not found', 404);
      Exit;
    end;
    for x := 0 to 2 do
    begin
      a[x] := HTTPDecode(a[x]);
      if (a[x] = '') or (a[x] = '.') or (a[x] = '..') or (Pos('/', a[x]) > 0) or (Pos('\', a[x]) > 0) then
      begin
        SendHtml(AResponse, 'Not found', 404);
        Exit;
      end;
    end;
    base := IncludeTrailingPathDelimiter(ReportsDir);
    fn := base + a[0] + PathDelim + a[1] + PathDelim + a[2];
    if not UnderDir(fn, ReportsDir) or not FileExists(fn) then
    begin
      SendHtml(AResponse, 'Not found', 404);
      Exit;
    end;
    AResponse.Code := 200;
    AResponse.ContentType := MimeOf(fn);
    AResponse.SetCustomHeader('X-Content-Type-Options', 'nosniff');
    if SameText(ExtractFileExt(fn), '.csv') then
      AResponse.SetCustomHeader('Content-Disposition', 'attachment; filename="' + a[2] + '"');
    fs := TFileStream.Create(fn, fmOpenRead or fmShareDenyNone);
    AResponse.ContentStream := fs;
    AResponse.FreeContentStream := True;
    AResponse.ContentLength := fs.Size;
  end;

begin
  try
    m := UpperCase(ARequest.Method);
    path := ARequest.URI;
    k := Pos('?', path);
    if k > 0 then
      path := Copy(path, 1, k - 1);
    if path = '' then
      path := '/';
    sid := ARequest.CookieFields.Values['tfa_sid'];
    // lần đầu: đặt mật khẩu
    if PwdHash = '' then
    begin
      if (path = '/setup') and (m = 'POST') then
      begin
        if Length(F('p1')) < 8 then
          SetupPage(_('Mật khẩu cần ít nhất 8 ký tự.'))
        else if F('p1') <> F('p2') then
          SetupPage(_('Hai lần nhập không khớp.'))
        else
        begin
          Lock.Acquire;
          try
            SetPassword(F('p1'));
            SaveConfig;
          finally
            Lock.Release;
          end;
          StartSession;
          Redirect(AResponse, '/');
        end;
      end
      else
        SetupPage('');
      Exit;
    end;
    if path = '/mcp' then
    begin
      McpHttp;
      Exit;
    end;
    if path = '/login' then
    begin
      if m = 'POST' then
      begin
        if CheckPassword(F('password')) then
        begin
          StartSession;
          Redirect(AResponse, '/');
        end
        else
        begin
          Sleep(700);
          LoginPage(_('Sai mật khẩu.'));
        end;
      end
      else
        LoginPage('');
      Exit;
    end;
    if not ValidSession(sid) then
    begin
      if Copy(path, 1, 5) = '/api/' then
      begin
        AResponse.Code := 401;
        AResponse.Content := '{"error":"login"}';
      end
      else
        Redirect(AResponse, '/login');
      Exit;
    end;
    csrf := CsrfOf(sid);
    if path = '/logout' then
    begin
      Lock.Acquire;
      try
        Sessions.Values[sid] := '';
      finally
        Lock.Release;
      end;
      AResponse.SetCustomHeader('Set-Cookie', 'tfa_sid=; Path=/; HttpOnly; SameSite=Strict; Max-Age=0');
      Redirect(AResponse, '/login');
      Exit;
    end;
    if Copy(path, 1, 7) = '/files/' then
    begin
      ServeFile;
      Exit;
    end;
    if path = '/api/dirs' then
    begin
      DirsApi;
      Exit;
    end;
    if path = '/api/status' then
    begin
      Lock.Acquire;
      try
        s := '{"version":' + JsonStr(AppVersion) + ',"running":' + JsonStr(RunningId) + ',"line":' + JsonStr(RunLine) +
          ',"queue":' + IntToStr(RunQueue.Count) + ',"jobs":[';
        for i := 0 to High(Jobs) do
          s := s + IfThen(i > 0, ',') + '{"id":' + JsonStr(Jobs[i].Id) + ',"name":' + JsonStr(Jobs[i].Name) +
            ',"lastRun":' + JsonStr(IsoTime(Jobs[i].LastRun)) + ',"lastCode":' + IntToStr(Jobs[i].LastCode) + '}';
      finally
        Lock.Release;
      end;
      AResponse.ContentType := 'application/json; charset=utf-8';
      AResponse.Content := s + ']}';
      Exit;
    end;
    // ----- thao tác (POST) -----
    if (path = '/run') or (path = '/stop') or (path = '/job/delete') or (path = '/job/save') or (path = '/settings/save') or
      (path = '/settings/mail') or (path = '/settings/mailtest') or (path = '/settings/license') or
      (path = '/settings/unlicense') or (path = '/settings/mcp') or (Copy(path, 1, 16) = '/settings/remote') or
      (path = '/tools/canary') then
    begin
      if not PostOk then
      begin
        SendHtml(AResponse, Page(_('Lỗi'), '', '<div class="err">' + H(_('Yêu cầu không hợp lệ (hết phiên?) – tải lại trang.')) +
          '</div>', sid), 400);
        Exit;
      end;
      id := F('id');
      if id = '' then
        id := Q('id');
      if path = '/tools/canary' then
      begin
        // đặt / gỡ / đặt lại file mồi (cần vùng dữ liệu gắn có quyền ghi – compose mặc định :ro)
        msg := '';
        s := Trim(F('path'));
        if F('act') = 'place' then
        begin
          if not PathAllowed(s) then
            msg := _('Thư mục phải nằm trong vùng dữ liệu.')
          else if CanaryPlace(s, msg) = 0 then
            msg := msg + ' ' + _('(vùng dữ liệu đang gắn chỉ đọc? bỏ :ro cho thư mục cần canh)');
        end
        else if F('act') = 'remove' then
          CanaryRemove(s)
        else if F('act') = 'rearm' then
          CanaryRearm('');
        Redirect(AResponse, '/tools?t=canary' + IfThen(msg <> '', '&err=' + UrlEnc(msg)));
        Exit;
      end;
      if path = '/run' then
      begin
        Lock.Acquire;
        try
          if (JobIdx(id) >= 0) and (RunQueue.IndexOf(id) < 0) and (RunningId <> id) then
            RunQueue.Add(id);
        finally
          Lock.Release;
        end;
        Redirect(AResponse, '/');
      end
      else if path = '/stop' then
      begin
        StopReq := True;
        Redirect(AResponse, '/');
      end
      else if path = '/job/delete' then
      begin
        Lock.Acquire;
        try
          k := JobIdx(id);
          if (k >= 0) and (RunningId <> id) then
          begin
            for i := k to High(Jobs) - 1 do
              Jobs[i] := Jobs[i + 1];
            SetLength(Jobs, Length(Jobs) - 1);
            SaveConfig;
            SaveState;
          end;
        finally
          Lock.Release;
        end;
        Redirect(AResponse, '/jobs');
      end
      else if path = '/job/save' then
      begin
        j := Default(TJob);
        j.Id := id;
        j.Name := Trim(F('name'));
        j.Path := Trim(F('path'));
        j.Profile := F('profile');
        j.Html := F('html') = '1';
        j.Pdf := F('pdf') = '1';
        j.Csv := F('csv') = '1';
        j.Perm := F('perm') = '1';
        j.SecOn := F('sec') = '1';
        j.SecDeep := F('secdeep') = '1';
        j.Dup := F('dup') = '1';
        j.OpenF := F('openf') = '1';
        j.Enabled := F('enabled') = '1';
        j.Keep := EnsureRange(StrToIntDef(F('keep'), 30), 1, 1000);
        j.Mail := EnsureRange(StrToIntDef(F('mail'), 0), 0, 2);
        j.Extra := Trim(F('extra'));
        s := F('kind');
        if s = 'hourly' then
          j.Schedule := 'hourly'
        else if s = 'daily' then
          j.Schedule := 'daily ' + F('time')
        else if s = 'weekly' then
        begin
          msg := '';
          for i := 1 to 7 do
            if F('d_' + DAY_KEYS[i]) = '1' then
              msg := msg + IfThen(msg <> '', ',') + DAY_KEYS[i];
          if msg = '' then
            msg := 'mon';
          j.Schedule := 'weekly ' + msg + ' ' + F('time');
        end
        else if s = 'monthly' then
          j.Schedule := 'monthly ' + IntToStr(EnsureRange(StrToIntDef(F('mday'), 1), 1, 31)) + ' ' + F('time')
        else
          j.Schedule := '';
        msg := '';
        if j.Name = '' then
          msg := _('Cần đặt tên công việc.')
        else if IsMultiSource(j.Path) and not ProAllowed(pfMultiSource) then
          msg := ProLockedMsg(pfMultiSource)
        else if (j.Mail > 0) and not ProAllowed(pfEmail) then
          msg := ProLockedMsg(pfEmail)
        else
          for s in SplitSources(j.Path) do
            if msg <> '' then
              Break
            else if IsRemoteUri(s) then
            begin
              // nguồn từ xa: không thuộc vùng dữ liệu trên máy – chỉ cần đã bật & kết nối hợp lệ (bấm Thử ở Cài đặt)
              if not RemoteEnabled then
                msg := RemoteLockedMsg;
            end
            else if not PathAllowed(s) then
              msg := _('Thư mục phải nằm trong vùng dữ liệu được phép.')
            else if not DirectoryExists(s) then
              msg := _('Không tìm thấy thư mục: ') + s;
        if (msg = '') and (Length(SplitSources(j.Path)) = 0) then
          msg := _('Không tìm thấy thư mục: ') + j.Path;
        if msg <> '' then
        begin
          SendHtml(AResponse, Page(_('Công việc'), 'jobs', JobForm(j, id = '', msg), sid));
          Exit;
        end;
        Lock.Acquire;
        try
          k := JobIdx(id);
          if k < 0 then
          begin
            j.Id := Copy(RandomHex(4), 1, 8);
            j.Created := Now;
            j.LastCode := -1;
            k := Length(Jobs);
            SetLength(Jobs, k + 1);
          end
          else
          begin
            j.Created := Jobs[k].Created;
            j.LastRun := Jobs[k].LastRun;
            j.LastEnd := Jobs[k].LastEnd;
            j.LastCode := Jobs[k].LastCode;
            j.LastDir := Jobs[k].LastDir;
            if Jobs[k].Schedule <> j.Schedule then
              j.Created := Now;   // lịch mới tính từ lúc đổi
          end;
          Jobs[k] := j;
          SaveConfig;
        finally
          Lock.Release;
        end;
        Redirect(AResponse, '/jobs');
      end
      else if (path = '/settings/mail') or (path = '/settings/mailtest') then
      begin
        mc := LoadMailCfg;
        mc.Host := Trim(F('host'));
        mc.Port := EnsureRange(StrToIntDef(F('port'), 587), 1, 65535);
        mc.Security := EnsureRange(StrToIntDef(F('security'), 1), 0, 2);
        mc.User := Trim(F('user'));
        if F('pass') <> '' then
          mc.Pass := F('pass');
        if F('clearpass') = '1' then
          mc.Pass := '';
        mc.From := Trim(F('from'));
        mc.FromName := Trim(F('fromname'));
        mc.ToList := Trim(F('to'));
        mc.Prefix := Trim(F('prefix'));
        mc.MaxAttachMB := EnsureRange(StrToIntDef(F('maxmb'), 15), 0, 100);
        mc.Via := EnsureRange(StrToIntDef(F('via'), 0), 0, 1);
        if F('via') <> '' then
        begin
          mc.GTenant := Trim(F('gtenant'));
          mc.GClientId := Trim(F('gclientid'));
        end;
        ac := LoadAlertCfg;
        ac.DiskOn := F('a_disk') = '1';
        ac.DiskPct := EnsureRange(StrToIntDef(F('a_diskpct'), 90), 1, 100);
        ac.FullDays := EnsureRange(StrToIntDef(F('a_fulldays'), 30), 0, 3650);
        ac.GrowOn := F('a_grow') = '1';
        ac.GrowPct := EnsureRange(StrToIntDef(F('a_growpct'), 20), 0, 10000);
        ac.GrowGB := EnsureRange(StrToIntDef(F('a_growgb'), 50), 0, 1000000);
        ac.GrowMinMB := EnsureRange(StrToIntDef(F('a_growmin'), 100), 0, 10000000);
        ac.QuotaOn := F('a_quota') = '1';
        ac.Quotas := StringReplace(StringReplace(Trim(F('a_quotas')), #13, '', [rfReplaceAll]), #10, '; ', [rfReplaceAll]);
        ac.QuotaWarnPct := EnsureRange(StrToIntDef(F('a_quotawarn'), 90), 1, 100);
        ac.RansomOn := F('a_ransom') = '1';
        msg := '';
        ParseQuotas(ac.Quotas, s);
        if s <> '' then
          msg := _('Hạn mức không hiểu: ') + s;
        if msg = '' then
        begin
          SaveMailCfg(mc);
          SaveAlertCfg(ac);
          if path = '/settings/mailtest' then
            if not SendMail(mc, _('Thư thử'), Format(_('Thư thử từ %s (bản máy chủ) – cấu hình email đã dùng được.'),
              [AppName + ' ' + AppVersion]), '', [], s) then
              msg := _('Không gửi được email: ') + s;
        end;
        if msg <> '' then
          Redirect(AResponse, '/settings?err=' + UrlEnc(msg) + '#mail')
        else if path = '/settings/mailtest' then
          Redirect(AResponse, '/settings?mailok=1#mail')
        else
          Redirect(AResponse, '/settings?ok=1#mail');
      end
      else if path = '/settings/mcp' then
      begin
        msg := '';
        Lock.Acquire;
        try
          McpWrite := F('write') = '1';
          if F('act') = 'gen' then
          begin
            msg := 'tfa_' + LowerCase(RandomHex(24));
            McpTokHash := Sha256String(msg);
          end
          else if F('act') = 'off' then
            McpTokHash := '';
          SaveConfig;
        finally
          Lock.Release;
        end;
        if msg <> '' then
          // token chỉ hiện ngay trong trang trả về (không đưa vào URL / chuyển hướng)
          SendHtml(AResponse, Page(_('Cài đặt'), 'settings', '<h1>' + H(_('Cài đặt')) + '</h1>' + McpForm(msg), sid))
        else
          Redirect(AResponse, '/settings?ok=1#mcp');
      end
      else if (path = '/settings/license') or (path = '/settings/unlicense') then
      begin
        Lock.Acquire;
        try
          if path = '/settings/unlicense' then
          begin
            RemoveLicense(msg);
            lok := True;
          end
          else if IsShortKey(F('lic')) then
            lok := ActivateOnline(F('lic'), lic, msg)
          else
            lok := InstallLicense(F('lic'), lic, msg);
        finally
          Lock.Release;
        end;
        if not lok then
          Redirect(AResponse, '/settings?err=' + UrlEnc(msg) + '#pro')
        else
          Redirect(AResponse, '/settings?ok=1#pro');
      end
      else if Copy(path, 1, 16) = '/settings/remote' then
      begin
        msg := '';
        s := '';
        Lock.Acquire;
        try
          if path = '/settings/remoteon' then
            SetRemoteEnabled(F('on') = '1')
          else if path = '/settings/remotesave' then
          begin
            if not LoadRemoteProfile(Trim(F('name')), rp) then
              rp := DefaultRemoteProfile(rkSftp);
            rp.Name := Trim(F('name'));
            if not RemoteKindOf(F('kind') + '://x', rk) then
              rk := rkSftp;
            rp.Kind := rk;
            rp.Host := Trim(F('host'));
            rp.Port := EnsureRange(StrToIntDef(F('port'), 0), 0, 65535);
            rp.User := Trim(F('user'));
            if F('pass') <> '' then
              rp.Pass := F('pass');
            rp.Root := Trim(F('root'));
            rp.HostKey := Trim(F('hostkey'));
            rp.IgnoreCert := F('insecure') = '1';
            rp.SiteUrl := Trim(F('site'));
            rp.DocLib := Trim(F('library'));
            rp.Tenant := Trim(F('tenant'));
            if Trim(F('clientid')) <> rp.ClientId then
            begin
              rp.ClientId := Trim(F('clientid'));
              rp.AuthMode := IfThen(rp.ClientId <> '', 1, 0);
            end;
            if (rp.Name = '') or (Pos('/', rp.Name) > 0) or (Pos('|', rp.Name) > 0) or (Pos(':', rp.Name) > 0) then
              msg := _('Lỗi: tên kết nối không được trống hoặc chứa / | :')
            else if not IsM365Kind(rp.Kind) and (rp.Host = '') then
              msg := _('Cần nhập máy chủ.')
            else
            begin
              SaveRemoteProfile(rp);
              s := _('Đã lưu kết nối ') + ProfileUri(rp);
            end;
          end
          else if path = '/settings/remotemaillogin' then
          begin
            // nút nằm trong thẻ Email: lưu luôn Client ID / tenant đang nhập
            mc := LoadMailCfg;
            mc.Via := MAIL_VIA_GRAPH;
            if F('via') <> '' then
            begin
              mc.GTenant := Trim(F('gtenant'));
              mc.GClientId := Trim(F('gclientid'));
            end;
            SaveMailCfg(mc);
            if not ProAllowed(pfEmail) then
              msg := ProLockedMsg(pfEmail)
            else if MailGraphLoginStart(M365Code, M365Url, M365Dev, i, msg) then
            begin
              M365Name := '#mail';
              M365Until := Now + 14 / MinsPerDay;
            end;
            s := '#mail';
          end
          else if path = '/settings/remotemailpoll' then
          begin
            if (M365Name <> '#mail') or (Now > M365Until) then
              msg := _('Mã đăng nhập đã hết hạn – bấm Đăng nhập lại.')
            else if MailGraphLoginPoll(M365Dev, lok, msg) then
            begin
              M365Name := '';
              s := _('Đã đăng nhập Microsoft 365 – gửi thư từ: ') + LoadMailCfg.GAccount;
            end
            else if lok then
              msg := _('Chưa đăng nhập xong – hoàn tất trên trình duyệt rồi bấm lại.');
          end
          else if path = '/settings/remotedel' then
          begin
            if LoadRemoteProfile(Q('name'), rp) then
              DeleteRemoteProfile(rp.Name);
          end
          else if not LoadRemoteProfile(Q('name'), rp) then
            msg := _('Lỗi: không có kết nối tên ') + Q('name')
          else if path = '/settings/remotetest' then
          begin
            if TestRemote(ProfileUri(rp), msg) then
            begin
              s := ProfileUri(rp) + ': ' + msg;
              msg := '';
            end
            else
              msg := ProfileUri(rp) + ': ' + msg;
          end
          else if path = '/settings/remotelogin' then
          begin
            if not ProAllowed(pfM365) then
              msg := ProLockedMsg(pfM365)
            else if M365DeviceStart(rp, M365Code, M365Url, M365Dev, i, msg) then
            begin
              M365Name := rp.Name;
              M365Until := Now + 14 / MinsPerDay;
            end;
          end
          else if path = '/settings/remotepoll' then
          begin
            if (M365Name <> rp.Name) or (Now > M365Until) then
              msg := _('Mã đăng nhập đã hết hạn – bấm Đăng nhập lại.')
            else if M365DevicePoll(rp, M365Dev, lok, msg) then
            begin
              SaveRemoteProfile(rp);
              M365Name := '';
              s := _('Đã đăng nhập: ') + rp.Account;
            end
            else if lok then
              msg := _('Chưa đăng nhập xong – hoàn tất trên trình duyệt rồi bấm lại.');
          end;
        finally
          Lock.Release;
        end;
        if Pos('/settings/remotemail', path) = 1 then
        begin
          if msg <> '' then
            Redirect(AResponse, '/settings?err=' + UrlEnc(msg) + '#mail')
          else if (s <> '') and (s <> '#mail') then
            Redirect(AResponse, '/settings?okmsg=' + UrlEnc(s) + '#mail')
          else
            Redirect(AResponse, '/settings#mail');
        end
        else if msg <> '' then
          Redirect(AResponse, '/settings?err=' + UrlEnc(msg) + '#remote')
        else if s <> '' then
          Redirect(AResponse, '/settings?okmsg=' + UrlEnc(s) + '#remote')
        else
          Redirect(AResponse, '/settings?ok=1#remote');
      end
      else if path = '/settings/save' then
      begin
        msg := '';
        if F('lang') <> '' then
        begin
          Lock.Acquire;
          try
            SrvLang := F('lang');
            SaveConfig;
          finally
            Lock.Release;
          end;
          I18nInit(SrvLang);
        end;
        if F('p1') <> '' then
        begin
          if not CheckPassword(F('old')) then
            msg := _('Mật khẩu hiện tại không đúng.')
          else if Length(F('p1')) < 8 then
            msg := _('Mật khẩu cần ít nhất 8 ký tự.')
          else if F('p1') <> F('p2') then
            msg := _('Hai lần nhập không khớp.')
          else
          begin
            Lock.Acquire;
            try
              SetPassword(F('p1'));
              SaveConfig;
            finally
              Lock.Release;
            end;
          end;
        end;
        if msg <> '' then
          Redirect(AResponse, '/settings?err=' + UrlEnc(msg))
        else
          Redirect(AResponse, '/settings?ok=1');
      end;
      Exit;
    end;
    // ----- trang -----
    if path = '/' then
    begin
      Lock.Acquire;
      try
        running := RunningId <> '';
        body := '<h1>' + H(_('Tổng quan')) + '</h1><div class="kpis">' +
          '<div class="kpi"><div class="v">' + IntToStr(Length(Jobs)) + '</div><div class="l">' + H(_('công việc quét')) + '</div></div>' +
          '<div class="kpi"><div class="v">' + IfThen(running, H(_('đang chạy')), H(_('rảnh'))) + '</div><div class="l">' +
          H(_('trạng thái')) + IfThen(RunQueue.Count > 0, ' · ' + Format(H(_('%d chờ')), [RunQueue.Count])) + '</div></div>' +
          '<div class="kpi"><div class="v">' + FormatDateTime('hh:nn', Now) + '</div><div class="l">' + H(_('giờ máy chủ')) + ' · ' +
          FormatDateTime('dd/mm/yyyy', Now) + '</div></div></div>';
        if running then
        begin
          k := JobIdx(RunningId);
          body := body + '<div class="card"><h2>' + H(_('Đang chạy: ')) + H(IfThen(k >= 0, Jobs[k].Name, RunningId)) + '</h2><p>' +
            H(RunLine) + '</p><p class="note">' + H(_('Bắt đầu ')) + IsoTime(RunStart) + ' · ' + DurStr(SecondsBetween(Now, RunStart)) +
            '</p>' + PostBtn('/stop', _('Dừng'), csrf, 'dg', _('Dừng công việc đang chạy?')) + '</div>';
        end;
        body := body + '<div class="card"><h2>' + H(_('Công việc')) + '</h2>';
        if Length(Jobs) = 0 then
          body := body + '<p>' + H(_('Chưa có công việc nào.')) + ' <a class="btn pr" href="/job">' + H(_('Thêm công việc')) + '</a></p>'
        else
        begin
          body := body + '<div class="tw"><table><thead><tr><th>' + H(_('Công việc')) + '</th><th>' + H(_('Lịch')) + '</th><th>' +
            H(_('Lần chạy gần nhất')) + '</th><th>' + H(_('Lần tới')) + '</th><th>' + H(_('Báo cáo')) + '</th><th></th></tr></thead><tbody>';
          for i := 0 to High(Jobs) do
            with Jobs[i] do
            begin
              nr := 0;
              if Enabled and (Schedule <> '') then
                nr := NextRun(Schedule, Max(LastRun, Max(Created, StartedAt)));
              body := body + '<tr><td><b>' + H(Name) + '</b><div class="note">' + H(Path) + '</div></td><td>' +
                H(IfThen(Enabled, ScheduleText(Schedule), _('lịch đang tắt'))) + '</td><td>' + StatusTag(LastCode, RunningId = Id) +
                ' ' + IsoTime(LastRun) + '</td><td>' + IfThen(RunQueue.IndexOf(Id) >= 0, H(_('đang chờ')), IsoTime(nr)) + '</td><td>' +
                IfThen(LastDir <> '', ReportLinks(Jobs[i], LastDir)) + '</td><td>' +
                IfThen(RunningId <> Id, PostBtn('/run?id=' + UrlEnc(Id), _('Chạy ngay'), csrf, 'pr')) + '</td></tr>';
            end;
          body := body + '</tbody></table></div>';
        end;
        body := body + '</div>';
      finally
        Lock.Release;
      end;
      SendHtml(AResponse, Page(_('Tổng quan'), 'home', body, sid, IfThen(running, 5, 0)));
      Exit;
    end;
    if path = '/jobs' then
    begin
      Lock.Acquire;
      try
        body := '<h1>' + H(_('Công việc quét')) + '</h1><p><a class="btn pr" href="/job">+ ' + H(_('Thêm công việc')) + '</a></p>';
        body := body + '<div class="card tw"><table><thead><tr><th>' + H(_('Công việc')) + '</th><th>' + H(_('Thư mục')) + '</th><th>' +
          H(_('Báo cáo')) + '</th><th>' + H(_('Lịch')) + '</th><th class="n">' + H(_('Giữ')) + '</th><th></th></tr></thead><tbody>';
        for i := 0 to High(Jobs) do
          with Jobs[i] do
          begin
            s := '';
            if Html then s := s + IfThen(s <> '', ', ') + 'HTML';
            if Pdf then s := s + IfThen(s <> '', ', ') + 'PDF';
            if Csv then s := s + IfThen(s <> '', ', ') + 'CSV';
            if Perm then s := s + IfThen(s <> '', ', ') + _('phân quyền');
            if SecOn then s := s + IfThen(s <> '', ', ') + _('bảo mật') + IfThen(SecDeep, _(' (sâu)'));
            if Dup then s := s + IfThen(s <> '', ', ') + _('trùng lặp');
            if OpenF then s := s + IfThen(s <> '', ', ') + _('file đang mở');
            body := body + '<tr><td><b>' + H(Name) + '</b><div class="note">' + H(IfThen(Profile <> '', Profile, _('(hồ sơ mặc định)'))) +
              '</div></td><td>' + H(Path) + '</td><td>' + H(s) + '</td><td>' + H(IfThen(Enabled, ScheduleText(Schedule), _('lịch đang tắt'))) +
              '</td><td class="n">' + IntToStr(Keep) + '</td><td style="white-space:nowrap"><a class="btn" href="/job?id=' + UrlEnc(Id) + '">' +
              H(_('@edit|Sửa')) + '</a> <a class="btn" href="/reports?id=' + UrlEnc(Id) + '">' + H(_('Lịch sử')) + '</a> ' +
              PostBtn('/job/delete?id=' + UrlEnc(Id), _('Xoá'), csrf, 'dg', _('Xoá công việc này? (báo cáo đã tạo vẫn giữ)')) + '</td></tr>';
          end;
        if Length(Jobs) = 0 then
          body := body + '<tr><td colspan="6">' + H(_('Chưa có công việc nào.')) + '</td></tr>';
        body := body + '</tbody></table></div>';
      finally
        Lock.Release;
      end;
      SendHtml(AResponse, Page(_('Công việc'), 'jobs', body, sid));
      Exit;
    end;
    if path = '/job' then
    begin
      id := Q('id');
      Lock.Acquire;
      try
        k := JobIdx(id);
        if k >= 0 then
          j := Jobs[k]
        else
        begin
          j := Default(TJob);
          j.Html := True;
          j.Csv := True;
          j.Enabled := True;
          j.Keep := 30;
          j.Schedule := 'weekly mon 02:00';
          if DataRoots.Count > 0 then
            j.Path := DataRoots[0];
        end;
      finally
        Lock.Release;
      end;
      SendHtml(AResponse, Page(_('Công việc'), 'jobs', JobForm(j, k < 0, ''), sid));
      Exit;
    end;
    if path = '/reports' then
    begin
      id := Q('id');
      body := '<h1>' + H(_('Báo cáo')) + '</h1>';
      Lock.Acquire;
      try
        for i := 0 to High(Jobs) do
        begin
          if (id <> '') and (Jobs[i].Id <> id) then
            Continue;
          j := Jobs[i];
          body := body + '<div class="card"><h2>' + H(j.Name) + '</h2><p class="note">' + H(j.Path) + '</p>';
          l := ListRuns(j);
          try
            if l.Count = 0 then
              body := body + '<p>' + H(_('Chưa có lần chạy nào.')) + '</p>'
            else
            begin
              body := body + '<div class="tw"><table><thead><tr><th>' + H(_('Lần chạy')) + '</th><th>' + H(_('Kết quả')) + '</th><th class="n">' +
                H(_('Thời gian')) + '</th><th>' + H(_('File')) + '</th></tr></thead><tbody>';
              for k := l.Count - 1 downto Max(0, l.Count - IfThen(id <> '', 1000, 10)) do
              begin
                ini := TIniFile.Create(IncludeTrailingPathDelimiter(JobDir(j)) + l[k] + PathDelim + 'run.ini');
                try
                  running := (RunningId = j.Id) and (ExtractFileName(ExcludeTrailingPathDelimiter(RunDir)) = l[k]);
                  body := body + '<tr><td>' + H(ini.ReadString('run', 'Start', l[k])) + '</td><td>' +
                    StatusTag(ini.ReadInteger('run', 'Code', -1), running) + '</td><td class="n">' +
                    IfThen(ini.ValueExists('run', 'Seconds'), DurStr(ini.ReadInteger('run', 'Seconds', 0))) + '</td><td>' +
                    ReportLinks(j, l[k]) + '</td></tr>';
                finally
                  ini.Free;
                end;
              end;
              body := body + '</tbody></table></div>';
              if (id = '') and (l.Count > 10) then
                body := body + '<p><a href="/reports?id=' + UrlEnc(j.Id) + '">' + Format(H(_('Xem cả %d lần chạy')), [l.Count]) + '</a></p>';
            end;
          finally
            l.Free;
          end;
          body := body + '</div>';
        end;
        if Length(Jobs) = 0 then
          body := body + '<div class="card">' + H(_('Chưa có công việc nào.')) + '</div>';
      finally
        Lock.Release;
      end;
      SendHtml(AResponse, Page(_('Báo cáo'), 'reports', body, sid));
      Exit;
    end;
    if path = '/tools' then
    begin
      // Công cụ của bản máy chủ / NAS: Thùng rác (#recycle), Tăng trưởng gần đây, Sức khoẻ ổ đĩa, Bẫy mã độc tống tiền – chạy khi bấm
      id := Q('t');
      body := '<h1>' + H(_('Công cụ')) + '</h1><div class="card"><p>' +
        '<a class="btn' + IfThen(id = 'recycle', ' pr') + '" href="/tools?t=recycle">' + H(_('Thùng rác (#recycle)')) + '</a> ' +
        '<a class="btn' + IfThen(id = 'growth', ' pr') + '" href="/tools?t=growth">' + H(_('Tăng trưởng gần đây')) + '</a> ' +
        '<a class="btn' + IfThen(id = 'disk', ' pr') + '" href="/tools?t=disk">' + H(_('Sức khoẻ ổ đĩa')) + '</a> ' +
        '<a class="btn' + IfThen(id = 'canary', ' pr') + '" href="/tools?t=canary">' + H(_('Bẫy mã độc tống tiền')) + '</a></p>' +
        IfThen(Q('err') <> '', '<div class="err">' + H(Q('err')) + '</div>') + '</div>';
      if id = 'recycle' then
      begin
        s := '';
        for i := 0 to DataRoots.Count - 1 do
          s := s + IfThen(s <> '', ';') + DataRoots[i];
        body := body + '<div class="card"><h2>' + H(_('Thùng rác của các thư mục chia sẻ (#recycle, .Trash)')) + '</h2><pre>' +
          H(RecycleText(RecycleScan(RecycleOptFor(s)))) + '</pre><p class="note">' +
          H(_('Làm trống / khôi phục: tfacli --empty-recycle-bin --path … (PRO) hoặc lịch Làm trống Thùng rác.')) + '</p></div>';
      end
      else if id = 'growth' then
      begin
        s := Q('path');
        if (s = '') and (DataRoots.Count > 0) then
          s := DataRoots[0];
        k := EnsureRange(StrToIntDef(Q('hours'), 24), 1, 24 * 31);
        body := body + '<div class="card"><form method="get" action="/tools"><input type="hidden" name="t" value="growth">' +
          '<label>' + H(_('Thư mục')) + '</label><input type="text" name="path" value="' + H(s) + '"><label>' + H(_('Số giờ qua')) +
          '</label><input type="text" name="hours" value="' + IntToStr(k) + '"><p><button class="btn pr">' + H(_('Xem')) + '</button></p></form>';
        if (Q('path') <> '') then
        begin
          if not PathAllowed(s) then
            body := body + '<div class="err">' + H(_('Thư mục phải nằm trong vùng dữ liệu.')) + '</div>'
          else
            body := body + '<pre>' + H(GrowthText(GrowthScan(s, k), 30)) + '</pre>';
        end;
        body := body + '</div>';
      end
      else if id = 'disk' then
      begin
        a := nil;
        body := body + '<div class="card"><h2>' + H(_('Sức khoẻ ổ đĩa (S.M.A.R.T.)')) + '</h2><pre>' +
          H(DiskHealthText(ReadDiskHealth(msg, True), msg, True)) + '</pre><p class="note">' +
          H(_('Trong Docker cần smartctl và quyền đọc ổ (--privileged hoặc --device /dev/sdX); trên Synology dùng gói SPK.')) + '</p></div>';
      end
      else if id = 'canary' then
      begin
        CanaryCheck(ProAllowed(pfCanary), nil);
        body := body + '<div class="card"><h2>' + H(_('Bẫy mã độc tống tiền')) + '</h2><pre>' + H(CanaryText(CanaryLoad)) + '</pre>' +
          '<form method="post" action="/tools/canary"><input type="hidden" name="csrf" value="' + csrf + '">' +
          '<label>' + H(_('Thư mục chia sẻ cần canh')) + '</label><input type="text" name="path" placeholder="/data/share/KeToan">' +
          '<p><button class="btn pr" name="act" value="place">' + H(_('Đặt file mồi')) + '</button> ' +
          '<button class="btn" name="act" value="remove">' + H(_('Gỡ')) + '</button> ' +
          '<button class="btn" name="act" value="rearm">' + H(_('Đặt lại')) + '</button></p></form><p class="note">' +
          H(_('Theo dõi liên tục: đặt lịch chạy "tfacli --canary-watch 59" mỗi giờ (PRO). Cần gắn thư mục có quyền ghi để đặt file mồi.')) +
          '</p></div>';
      end;
      SendHtml(AResponse, Page(_('Công cụ'), 'tools', body, sid));
      Exit;
    end;
    if path = '/settings' then
    begin
      s := '';
      for i := 0 to DataRoots.Count - 1 do
        s := s + '<li>' + H(DataRoots[i]) + '</li>';
      body := '<h1>' + H(_('Cài đặt')) + '</h1>' +
        IfThen(Q('ok') = '1', '<div class="msg">' + H(_('Đã lưu.')) + '</div>') +
        IfThen(Q('err') <> '', '<div class="err">' + H(Q('err')) + '</div>') +
        IfThen(Q('mailok') = '1', '<div class="msg">' + H(_('Đã gửi thư thử.')) + '</div>') +
        IfThen(Q('okmsg') <> '', '<div class="msg">' + H(Q('okmsg')) + '</div>') +
        '<form method="post" action="/settings/save" class="card"><input type="hidden" name="csrf" value="' + csrf + '">' +
        '<h2>' + H(_('Ngôn ngữ')) + '</h2><select name="lang"><option value="vi"' + IfThen(CurLang = 'vi', ' selected') +
        '>Tiếng Việt</option><option value="en"' + IfThen(CurLang = 'en', ' selected') + '>English</option></select>' + {noi18n}
        '<h2 style="margin-top:18px">' + H(_('Đổi mật khẩu')) + '</h2><div class="row"><div><label>' + H(_('Mật khẩu hiện tại')) +
        '</label><input type="password" name="old"></div><div><label>' + H(_('Mật khẩu mới')) +
        '</label><input type="password" name="p1"></div><div><label>' + H(_('Nhập lại')) + '</label><input type="password" name="p2"></div></div>' +
        '<p><button class="btn pr">' + H(_('Lưu')) + '</button></p></form>' + ProForm + McpForm('') + MailForm + RemoteForm +
        '<div class="card"><h2>' + H(_('Máy chủ')) + '</h2><table><tbody>' +
        '<tr><th>' + H(_('Phiên bản')) + '</th><td>' + AppName + ' ' + AppVersion + '</td></tr>' +
        '<tr><th>' + H(_('Vùng dữ liệu (chỉ đọc)')) + '</th><td>' + IfThen(s <> '', '<ul style="margin:0;padding-left:18px">' + s + '</ul>',
        H(_('không giới hạn'))) + '</td></tr>' +
        '<tr><th>' + H(_('Thư mục báo cáo')) + '</th><td>' + H(ReportsDir) + '</td></tr>' +
        '<tr><th>' + H(_('Cấu hình')) + '</th><td>' + H(CfgFile) + '</td></tr>' +
        '<tr><th>' + H(_('Chạy từ')) + '</th><td>' + IsoTime(StartedAt) + '</td></tr></tbody></table>' +
        '<p class="note">' + H(_('Truy cập từ Internet: đặt sau reverse proxy HTTPS của NAS (Synology: Control Panel › Login Portal › Advanced › Reverse Proxy).')) +
        '</p></div>';
      SendHtml(AResponse, Page(_('Cài đặt'), 'settings', body, sid));
      Exit;
    end;
    SendHtml(AResponse, Page('404', '', '<div class="card">' + H(_('Không có trang này.')) + ' <a href="/">' + H(_('Về Tổng quan')) +
      '</a></div>', sid), 404);
  except
    on E: Exception do
    begin
      AResponse.Code := 500;
      AResponse.ContentType := 'text/plain; charset=utf-8';
      AResponse.Content := 'Error: ' + E.Message;
    end;
  end;
end;

{ ---------- khởi động ---------- }

function RunServer(const APort, AReports, AData: string): Integer;
var
  srv: TFPHttpServer;
  web: TWeb;
  runner: TRunner;
  port, i: Integer;
  data: string;
  a: TStringArray;
begin
  Result := 0;
  Randomize;
  StartedAt := Now;
  Lock := TCriticalSection.Create;
  McpLock := TCriticalSection.Create;
  DataRoots := TStringList.Create;
  Sessions := TStringList.Create;
  RunQueue := TStringList.Create;
  CfgFile := ConfigDir + 'server.ini';
  StateFile := ConfigDir + 'server-state.ini';
  ReportsDir := AReports;
  if ReportsDir = '' then
    ReportsDir := GetEnvironmentVariable('TFA_REPORTS');
  if ReportsDir = '' then
    ReportsDir := ConfigDir + 'reports';
  ReportsDir := NormDir(ReportsDir);
  ForceDirectories(ReportsDir);
  data := AData;
  if data = '' then
    data := GetEnvironmentVariable('TFA_DATA');
  {$IFDEF UNIX}
  if (data = '') and DirectoryExists('/data') then
    data := '/data';
  {$ENDIF}
  a := data.Split([';'], TStringSplitOptions.ExcludeEmpty);
  for i := 0 to High(a) do
    if Trim(a[i]) <> '' then
      DataRoots.Add(NormDir(Trim(a[i])));
  port := StrToIntDef(APort, 0);
  if port = 0 then
    port := StrToIntDef(GetEnvironmentVariable('TFA_PORT'), 8080);
  LoadConfig;
  if SrvLang <> '' then
    I18nInit(SrvLang);
  if (PwdHash = '') and (GetEnvironmentVariable('TFA_PASSWORD') <> '') then
  begin
    SetPassword(GetEnvironmentVariable('TFA_PASSWORD'));
    SaveConfig;
  end;
  SrvLog(AppName + ' ' + AppVersion + ' – ' + _('bản máy chủ'));
  SrvLog('  ' + _('Giao diện web') + ': http://<' + _('máy chủ') + '>:' + IntToStr(port) + '/');
  SrvLog('  ' + _('Vùng dữ liệu') + ': ' + IfThen(DataRoots.Count > 0, DataRoots.CommaText, _('không giới hạn')));
  SrvLog('  ' + _('Thư mục báo cáo') + ': ' + ReportsDir);
  SrvLog('  ' + _('Cấu hình') + ': ' + CfgFile);
  if PwdHash = '' then
    SrvLog('  ' + _('Chưa có mật khẩu – mở giao diện web để đặt (hoặc đặt biến TFA_PASSWORD).'));
  runner := TRunner.Create(False);
  web := TWeb.Create;
  srv := TFPHttpServer.Create(nil);
  try
    srv.Port := port;
    srv.Threaded := True;
    srv.QueueSize := 32;
    srv.OnRequest := @web.Handle;
    try
      srv.Active := True;   // chạy đến khi dừng tiến trình
    except
      on E: Exception do
      begin
        SrvLog(_('Lỗi máy chủ web: ') + E.Message);
        Result := 1;
      end;
    end;
  finally
    runner.Terminate;
    StopReq := True;
    runner.WaitFor;
    runner.Free;
    srv.Free;
    web.Free;
  end;
end;

end.
