{ tFolderAudit – gửi email (SMTP) – dùng chung giao diện, dòng lệnh, bản máy chủ / NAS.
  - Cấu hình ở <thư mục cấu hình>/mail.ini, mục [smtp]. Mật khẩu:
      Windows: mã hoá DPAPI (phạm vi máy – lịch chạy bằng tài khoản khác trên cùng máy vẫn đọc được), "dpapi:<base64>";
      Linux / NAS: chỉ làm rối ("obf:<base64>") – nên đặt biến môi trường TFA_SMTP_PASSWORD; file mail.ini để quyền 600.
  - Gửi: dựng thư MIME (UTF-8, HTML + chữ thường, đính kèm) rồi gọi curl (có sẵn trong Windows 10 / Server 2019 trở lên,
    Linux / NAS). Mật khẩu chuyển qua file cấu hình tạm của curl (-K), không nằm trên dòng lệnh.
    Windows không có curl (Server 2016…): dùng PowerShell (System.Net.Mail – STARTTLS hoặc không mã hoá).
  - TFA_MAIL_DROP=<thư mục>: không gửi, ghi thư ra file .eml (kiểm thử / CI / demo). }
unit tfa_mail;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  MAIL_SEC_NONE = 0;
  MAIL_SEC_STARTTLS = 1;
  MAIL_SEC_SSL = 2;
  MAIL_VIA_SMTP = 0;
  MAIL_VIA_GRAPH = 1;   // Microsoft 365 qua Microsoft Graph (đăng nhập mã thiết bị, quyền Mail.Send) – thử nghiệm

type
  TMailCfg = record
    Host: string;
    Port: Integer;
    Security: Integer;     // MAIL_SEC_*
    User, Pass: string;    // Pass: đã giải mã (chỉ trong bộ nhớ)
    From, FromName: string;
    ToList: string;        // ngăn cách ; hoặc ,
    Prefix: string;        // tiền tố tiêu đề, VD [tFolderAudit]
    MaxAttachMB: Integer;  // tổng đính kèm vượt mức này thì chỉ ghi đường dẫn
    Via: Integer;          // MAIL_VIA_*
    GTenant, GClientId: string;  // Microsoft Graph: tenant (trống = organizations), Client ID ứng dụng Entra ID
    GRefresh: string;      // mã làm mới (đã giải mã)
    GAccount: string;      // hộp thư đã đăng nhập (gửi từ địa chỉ này)
  end;

  TMailPreset = record
    Name, Host: string;
    Port, Security: Integer;
  end;

const
  MAIL_PRESETS: array[0..3] of TMailPreset = (
    (Name: 'Microsoft 365 / Outlook.com'; Host: 'smtp.office365.com'; Port: 587; Security: MAIL_SEC_STARTTLS),
    (Name: 'Gmail / Google Workspace'; Host: 'smtp.gmail.com'; Port: 465; Security: MAIL_SEC_SSL),
    (Name: 'Zoho Mail'; Host: 'smtp.zoho.com'; Port: 465; Security: MAIL_SEC_SSL),
    (Name: 'Yahoo Mail'; Host: 'smtp.mail.yahoo.com'; Port: 465; Security: MAIL_SEC_SSL));

function DefaultMailCfg: TMailCfg;
function MailIniFile: string;
function LoadMailCfg: TMailCfg;
procedure SaveMailCfg(const C: TMailCfg);
{ đủ thông tin để gửi chưa ('' = đủ, ngược lại là lý do) }
function MailCfgProblem(const C: TMailCfg): string;
function MailSecName(S: Integer): string;
{ tách danh sách người nhận }
function SplitAddrs(const S: string): TStringArray;
{ gửi thư; Attach = đường dẫn file. Trả về True khi gửi xong; Err = lỗi (kèm mô tả của curl / PowerShell) }
function SendMail(const C: TMailCfg; const Subject, TextBody, HtmlBody: string; const Attach: array of string;
  out Err: string): Boolean;
{ mã hoá / giải mã mật khẩu để lưu trong file }
function ProtectSecret(const S: string): string;
function UnprotectSecret(const S: string): string;
{ chữ thường → HTML an toàn }
function HtmlEsc(const S: string): string;
{ curl dùng chung (email, nguồn quét FTP / SFTP / Microsoft Graph): '' = không có }
function CurlExe: string;
function CurlQuote(const S: string): string;
{ chạy chương trình, gom stdout + stderr }
function RunCapture(const Exe: string; const Args: array of string; out Output: string; out Code: Integer): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  IniFiles, base64, Process, DateUtils, Math, tfa_profiles, tfa_brand, tfa_i18n, tfa_remote;

function DefaultMailCfg: TMailCfg;
begin
  Result := Default(TMailCfg);
  Result.Port := 587;
  Result.Security := MAIL_SEC_STARTTLS;
  Result.Prefix := '[tFolderAudit]';
  Result.MaxAttachMB := 15;
end;

function MailIniFile: string;
begin
  Result := ConfigDir + 'mail.ini';
end;

function HtmlEsc(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

{ ---------- mật khẩu ---------- }

{$IFDEF WINDOWS}
type
  TDataBlob = record
    cbData: DWORD;
    pbData: PByte;
  end;
  PDataBlob = ^TDataBlob;

const
  CRYPTPROTECT_UI_FORBIDDEN = 1;
  CRYPTPROTECT_LOCAL_MACHINE = 4;
  ENTROPY = 'tFolderAudit-mail';

function CryptProtectData(pDataIn: PDataBlob; szDataDescr: PWideChar; pOptionalEntropy: PDataBlob; pvReserved: Pointer;
  pPromptStruct: Pointer; dwFlags: DWORD; pDataOut: PDataBlob): BOOL; stdcall; external 'crypt32.dll';
function CryptUnprotectData(pDataIn: PDataBlob; ppszDataDescr: PPWideChar; pOptionalEntropy: PDataBlob;
  pvReserved: Pointer; pPromptStruct: Pointer; dwFlags: DWORD; pDataOut: PDataBlob): BOOL; stdcall; external 'crypt32.dll';

function DpapiCall(const S: string; Encrypt: Boolean; out R: string): Boolean;
var
  inB, outB, ent: TDataBlob;
  e: string;
begin
  R := '';
  e := ENTROPY;
  inB.cbData := Length(S);
  inB.pbData := PByte(PChar(S));
  ent.cbData := Length(e);
  ent.pbData := PByte(PChar(e));
  outB := Default(TDataBlob);
  if Encrypt then
    Result := CryptProtectData(@inB, nil, @ent, nil, nil, CRYPTPROTECT_UI_FORBIDDEN or CRYPTPROTECT_LOCAL_MACHINE, @outB)
  else
    Result := CryptUnprotectData(@inB, nil, @ent, nil, nil, CRYPTPROTECT_UI_FORBIDDEN, @outB);
  if Result then
  begin
    SetString(R, PChar(outB.pbData), outB.cbData);
    LocalFree(HLOCAL(outB.pbData));
  end;
end;
{$ENDIF}

function Obf(const S: string): string;
const
  K = 'tFA#mail!2026';
var
  i: Integer;
begin
  Result := S;
  for i := 1 to Length(Result) do
    Result[i] := Chr(Ord(Result[i]) xor Ord(K[(i - 1) mod Length(K) + 1]));
end;

function ProtectSecret(const S: string): string;
{$IFDEF WINDOWS}
var
  r: string;
{$ENDIF}
begin
  if S = '' then
    Exit('');
  {$IFDEF WINDOWS}
  if DpapiCall(S, True, r) then
    Exit('dpapi:' + EncodeStringBase64(r));
  {$ENDIF}
  Result := 'obf:' + EncodeStringBase64(Obf(S));
end;

function UnprotectSecret(const S: string): string;
{$IFDEF WINDOWS}
var
  r: string;
{$ENDIF}
begin
  Result := '';
  if S = '' then
    Exit;
  if Copy(S, 1, 6) = 'dpapi:' then
  begin
    {$IFDEF WINDOWS}
    if DpapiCall(DecodeStringBase64(Copy(S, 7, MaxInt)), False, r) then
      Result := r;
    {$ENDIF}
  end
  else if Copy(S, 1, 4) = 'obf:' then
    Result := Obf(DecodeStringBase64(Copy(S, 5, MaxInt)))
  else
    Result := S;
end;

{ ---------- cấu hình ---------- }

function LoadMailCfg: TMailCfg;
var
  ini: TIniFile;
  e: string;
begin
  Result := DefaultMailCfg;
  if FileExists(MailIniFile) then
  begin
    ini := TIniFile.Create(MailIniFile);
    try
      Result.Host := ini.ReadString('smtp', 'host', '');
      Result.Port := ini.ReadInteger('smtp', 'port', Result.Port);
      Result.Security := ini.ReadInteger('smtp', 'security', Result.Security);
      Result.User := ini.ReadString('smtp', 'user', '');
      Result.Pass := UnprotectSecret(ini.ReadString('smtp', 'password', ''));
      Result.From := ini.ReadString('smtp', 'from', '');
      Result.FromName := ini.ReadString('smtp', 'fromname', '');
      Result.ToList := ini.ReadString('smtp', 'to', '');
      Result.Prefix := ini.ReadString('smtp', 'prefix', Result.Prefix);
      Result.MaxAttachMB := ini.ReadInteger('smtp', 'maxattachmb', Result.MaxAttachMB);
      Result.Via := ini.ReadInteger('smtp', 'via', MAIL_VIA_SMTP);
      Result.GTenant := ini.ReadString('graph', 'tenant', '');
      Result.GClientId := ini.ReadString('graph', 'clientid', '');
      Result.GRefresh := UnprotectSecret(ini.ReadString('graph', 'refresh', ''));
      Result.GAccount := ini.ReadString('graph', 'account', '');
    finally
      ini.Free;
    end;
  end;
  // biến môi trường (Docker / NAS) ghi đè
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_HOST');
  if e <> '' then Result.Host := e;
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_PORT');
  if e <> '' then Result.Port := StrToIntDef(e, Result.Port);
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_SECURITY');
  if e <> '' then
    if SameText(e, 'ssl') or SameText(e, 'tls') then
      Result.Security := MAIL_SEC_SSL
    else if SameText(e, 'starttls') then
      Result.Security := MAIL_SEC_STARTTLS
    else if SameText(e, 'none') then
      Result.Security := MAIL_SEC_NONE;
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_USER');
  if e <> '' then Result.User := e;
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_PASSWORD');
  if e <> '' then Result.Pass := e;
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_FROM');
  if e <> '' then Result.From := e;
  e := SysUtils.GetEnvironmentVariable('TFA_SMTP_TO');
  if e <> '' then Result.ToList := e;
  if (Result.Via = MAIL_VIA_GRAPH) and (Result.GAccount <> '') then
    Result.From := Result.GAccount;
  if Result.From = '' then
    Result.From := Result.User;
end;

procedure SaveMailCfg(const C: TMailCfg);
var
  ini: TIniFile;
begin
  ForceDirectories(ExtractFileDir(MailIniFile));
  ini := TIniFile.Create(MailIniFile);
  try
    ini.WriteString('smtp', 'host', C.Host);
    ini.WriteInteger('smtp', 'port', C.Port);
    ini.WriteInteger('smtp', 'security', C.Security);
    ini.WriteString('smtp', 'user', C.User);
    ini.WriteString('smtp', 'password', ProtectSecret(C.Pass));
    ini.WriteString('smtp', 'from', C.From);
    ini.WriteString('smtp', 'fromname', C.FromName);
    ini.WriteString('smtp', 'to', C.ToList);
    ini.WriteString('smtp', 'prefix', C.Prefix);
    ini.WriteInteger('smtp', 'maxattachmb', C.MaxAttachMB);
    ini.WriteInteger('smtp', 'via', C.Via);
    ini.WriteString('graph', 'tenant', C.GTenant);
    ini.WriteString('graph', 'clientid', C.GClientId);
    ini.WriteString('graph', 'refresh', ProtectSecret(C.GRefresh));
    ini.WriteString('graph', 'account', C.GAccount);
    ini.UpdateFile;
  finally
    ini.Free;
  end;
  {$IFDEF UNIX}
  FpChmod(MailIniFile, &600);
  {$ENDIF}
end;

function SplitAddrs(const S: string): TStringArray;
var
  parts: TStringArray;
  p: string;
begin
  Result := nil;
  parts := StringReplace(S, ',', ';', [rfReplaceAll]).Split([';']);
  for p in parts do
    if Trim(p) <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Trim(p);
    end;
end;

function MailCfgProblem(const C: TMailCfg): string;
begin
  Result := '';
  if SysUtils.GetEnvironmentVariable('TFA_MAIL_DROP') <> '' then
  begin
    if Length(SplitAddrs(C.ToList)) = 0 then
      Result := _('Chưa có người nhận.');
    Exit;
  end;
  if C.Via = MAIL_VIA_GRAPH then
  begin
    if not RemoteEnabled then
      Result := _('Gửi qua Microsoft 365 (Graph) là tính năng thử nghiệm – bật ở Cài đặt › Tính năng thử nghiệm (dòng lệnh: --experimental).')
    else if C.GRefresh = '' then
      Result := _('Chưa đăng nhập Microsoft 365 để gửi thư (Email & cảnh báo › Đăng nhập Microsoft…; dòng lệnh: --mail-login).')
    else if Length(SplitAddrs(C.ToList)) = 0 then
      Result := _('Chưa có người nhận.');
    Exit;
  end;
  if Trim(C.Host) = '' then
    Result := _('Chưa có máy chủ SMTP.')
  else if Trim(C.From) = '' then
    Result := _('Chưa có địa chỉ gửi.')
  else if Length(SplitAddrs(C.ToList)) = 0 then
    Result := _('Chưa có người nhận.');
end;

function MailSecName(S: Integer): string;
begin
  case S of
    MAIL_SEC_NONE: Result := _('Không mã hoá');
    MAIL_SEC_SSL: Result := 'SSL/TLS';
  else
    Result := 'STARTTLS';
  end;
end;

{ ---------- dựng thư MIME ---------- }

function B64Lines(const S: string): string;
var
  e: string;
  i: Integer;
begin
  e := EncodeStringBase64(S);
  Result := '';
  i := 1;
  while i <= Length(e) do
  begin
    Result := Result + Copy(e, i, 76) + #13#10;
    Inc(i, 76);
  end;
end;

function NeedsEnc(const S: string): Boolean;
var
  c: Char;
begin
  for c in S do
    if (Ord(c) > 126) or (Ord(c) < 32) then
      Exit(True);
  Result := False;
end;

function HdrEnc(const S: string): string;
begin
  if NeedsEnc(S) then
    Result := '=?UTF-8?B?' + EncodeStringBase64(S) + '?='
  else
    Result := S;
end;

function MimeOf(const F: string): string;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(F));
  if e = '.pdf' then Result := 'application/pdf'
  else if (e = '.html') or (e = '.htm') then Result := 'text/html'
  else if e = '.csv' then Result := 'text/csv'
  else if e = '.txt' then Result := 'text/plain'
  else if e = '.xlsx' then Result := 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  else if e = '.zip' then Result := 'application/zip'
  else Result := 'application/octet-stream';
end;

function ReadAll(const F: string): string;
var
  fs: TFileStream;
begin
  Result := '';
  fs := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(Result[1], fs.Size);
  finally
    fs.Free;
  end;
end;

function UtcOffsetText: string;
var
  m: Integer;
begin
  m := -GetLocalTimeOffset;   // phút, dương = phía đông UTC
  if m >= 0 then Result := '+' else Result := '-';
  m := Abs(m);
  Result := Result + Format('%.2d%.2d', [m div 60, m mod 60]);
end;

function BuildMime(const C: TMailCfg; const Subject, TextBody, HtmlBody: string; const Attach: array of string): string;
const
  DOW: array[1..7] of string = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');
  MON: array[1..12] of string = ('Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec');
var
  b1, b2, s, fn, dom: string;
  t: TDateTime;
  i: Integer;
  tos: TStringArray;
begin
  Randomize;
  b1 := 'tfa-mix-' + IntToHex(Random(MaxInt), 8) + IntToHex(Random(MaxInt), 8);
  b2 := 'tfa-alt-' + IntToHex(Random(MaxInt), 8) + IntToHex(Random(MaxInt), 8);
  t := Now;
  dom := Copy(C.From, Pos('@', C.From) + 1, MaxInt);
  if dom = '' then dom := 'localhost';
  if C.FromName <> '' then
    s := 'From: ' + HdrEnc(C.FromName) + ' <' + C.From + '>'#13#10
  else
    s := 'From: ' + AppName + ' <' + C.From + '>'#13#10;
  tos := SplitAddrs(C.ToList);
  s := s + 'To: ' + string.Join(', ', tos) + #13#10;
  s := s + 'Subject: ' + HdrEnc(Subject) + #13#10;
  s := s + 'Date: ' + DOW[DayOfWeek(t)] + ', ' + IntToStr(DayOf(t)) + ' ' + MON[MonthOf(t)] + ' ' +
    FormatDateTime('yyyy hh:nn:ss', t) + ' ' + UtcOffsetText + #13#10;
  s := s + 'Message-ID: <' + FormatDateTime('yyyymmddhhnnsszzz', t) + '.' + IntToHex(Random(MaxInt), 8) + '@' + dom + '>'#13#10;
  s := s + 'X-Mailer: ' + AppName + ' ' + AppVersion + #13#10;
  s := s + 'MIME-Version: 1.0'#13#10;
  s := s + 'Content-Type: multipart/mixed; boundary="' + b1 + '"'#13#10#13#10;
  s := s + '--' + b1 + #13#10 + 'Content-Type: multipart/alternative; boundary="' + b2 + '"'#13#10#13#10;
  s := s + '--' + b2 + #13#10 + 'Content-Type: text/plain; charset=utf-8'#13#10 +
    'Content-Transfer-Encoding: base64'#13#10#13#10 + B64Lines(TextBody);
  if HtmlBody <> '' then
    s := s + '--' + b2 + #13#10 + 'Content-Type: text/html; charset=utf-8'#13#10 +
      'Content-Transfer-Encoding: base64'#13#10#13#10 + B64Lines(HtmlBody);
  s := s + '--' + b2 + '--'#13#10;
  for i := 0 to High(Attach) do
    if FileExists(Attach[i]) then
    begin
      fn := ExtractFileName(Attach[i]);
      s := s + '--' + b1 + #13#10 + 'Content-Type: ' + MimeOf(fn) + '; name="' + HdrEnc(fn) + '"'#13#10 +
        'Content-Transfer-Encoding: base64'#13#10 + 'Content-Disposition: attachment; filename="' + HdrEnc(fn) +
        '"'#13#10#13#10 + B64Lines(ReadAll(Attach[i]));
    end;
  s := s + '--' + b1 + '--'#13#10;
  Result := s;
end;

{ ---------- gửi ---------- }

procedure WriteText(const F, S: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(F, fmCreate);
  try
    if S <> '' then
      fs.WriteBuffer(S[1], Length(S));
  finally
    fs.Free;
  end;
  {$IFDEF UNIX}
  FpChmod(F, &600);
  {$ENDIF}
end;

function TempBase: string;
begin
  Result := ConfigDir + 'tmp' + PathDelim;
  ForceDirectories(Result);
  Result := Result + 'mail-' + FormatDateTime('yyyymmddhhnnsszzz', Now) + '-' + IntToHex(Random($FFFF), 4);
end;

function CurlExe: string;
{$IFDEF WINDOWS}
var
  sr: string;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  sr := SysUtils.GetEnvironmentVariable('SystemRoot');
  if sr = '' then sr := 'C:\Windows';
  Result := IncludeTrailingPathDelimiter(sr) + 'System32\curl.exe';
  if not FileExists(Result) then
    Result := '';
  {$ELSE}
  Result := ExeSearch('curl', SysUtils.GetEnvironmentVariable('PATH'));
  {$ENDIF}
end;

function CurlQuote(const S: string): string;
begin
  // tệp cấu hình curl (-K) đọc theo dòng: xuống dòng trong giá trị phải thoát, nếu không phần sau thành tuỳ chọn mới
  Result := StringReplace(StringReplace(S, '\', '\\', [rfReplaceAll]), '"', '\"', [rfReplaceAll]);
  Result := StringReplace(Result, #13, '\r', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '\n', [rfReplaceAll]);
  Result := StringReplace(Result, #9, '\t', [rfReplaceAll]);
  Result := '"' + Result + '"';
end;

function RunCapture(const Exe: string; const Args: array of string; out Output: string; out Code: Integer): Boolean;
var
  p: TProcess;
  i: Integer;
  buf: array[0..4095] of Byte;
  n: Integer;
  chunk: string;
begin
  Output := '';
  Code := -1;
  p := TProcess.Create(nil);
  try
    p.Executable := Exe;
    for i := 0 to High(Args) do
      p.Parameters.Add(Args[i]);
    p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    try
      p.Execute;
    except
      on E: Exception do
      begin
        Output := E.Message;
        Exit(False);
      end;
    end;
    repeat
      while p.Output.NumBytesAvailable > 0 do
      begin
        n := p.Output.Read(buf[0], SizeOf(buf));
        if n <= 0 then Break;
        SetString(chunk, PChar(@buf[0]), n);
        Output := Output + chunk;
      end;
      if p.Running then
        Sleep(50);
    until not p.Running and (p.Output.NumBytesAvailable = 0);
    p.WaitOnExit;
    Code := p.ExitCode;
    Result := True;
  finally
    p.Free;
  end;
end;

{ Gmail / Google Workspace: mật khẩu ứng dụng hiện dạng "abcd efgh ijkl mnop" – người dùng hay dán cả dấu cách → bỏ dấu cách
  khi bỏ xong còn đúng 16 chữ cái (mật khẩu ứng dụng không bao giờ có dấu cách) }
function SmtpPass(const C: TMailCfg): string;
var
  t: string;
begin
  Result := C.Pass;
  if (Pos('gmail.com', LowerCase(C.Host)) > 0) or (Pos('googlemail.com', LowerCase(C.Host)) > 0) then
  begin
    t := StringReplace(StringReplace(Trim(C.Pass), ' ', '', [rfReplaceAll]), #$C2#$A0, '', [rfReplaceAll]);   {noi18n}
    if (Length(t) = 16) and (t <> C.Pass) then
      Result := t;
  end;
end;

{ curl 67 = máy chủ từ chối đăng nhập: nói rõ cách sửa theo dịch vụ }
function LoginHint(const C: TMailCfg): string;
var
  h: string;
begin
  h := LowerCase(C.Host);
  if (Pos('gmail', h) > 0) or (Pos('google', h) > 0) then
    Result := _('Gmail / Google Workspace từ chối đăng nhập: dùng Mật khẩu ứng dụng 16 ký tự (myaccount.google.com › Bảo mật › Xác minh 2 bước › Mật khẩu ứng dụng), không dùng mật khẩu Google thường; tài khoản tổ chức: quản trị Google Workspace phải cho phép mật khẩu ứng dụng / SMTP. Tài khoản = địa chỉ Gmail đầy đủ.')
  else if (Pos('office365', h) > 0) or (Pos('outlook', h) > 0) then
    Result := _('Microsoft 365 từ chối đăng nhập: quản trị phải bật "Authenticated SMTP" cho hộp thư (nhiều tenant tắt sẵn) – hoặc chọn Microsoft 365 – gửi qua Microsoft Graph (không cần mật khẩu SMTP).')
  else
    Result := _('Máy chủ từ chối đăng nhập: kiểm tra tài khoản / mật khẩu (dịch vụ bật xác minh 2 bước thì dùng mật khẩu ứng dụng).');
end;

function SendCurl(const C: TMailCfg; const Mime: string; out Err: string): Boolean;
var
  base, eml, cfg, url, outp: string;
  sl: TStringList;
  code: Integer;
  a: string;
begin
  Result := False;
  base := TempBase;
  eml := base + '.eml';
  cfg := base + '.curl';
  WriteText(eml, Mime);
  sl := TStringList.Create;
  try
    if C.Security = MAIL_SEC_SSL then
      url := 'smtps://'
    else
      url := 'smtp://';
    url := url + C.Host + ':' + IntToStr(C.Port);
    sl.Add('url = ' + CurlQuote(url));
    if C.Security = MAIL_SEC_STARTTLS then
      sl.Add('ssl-reqd');
    if C.User <> '' then
      sl.Add('user = ' + CurlQuote(C.User + ':' + SmtpPass(C)));
    sl.Add('mail-from = ' + CurlQuote(C.From));
    for a in SplitAddrs(C.ToList) do
      sl.Add('mail-rcpt = ' + CurlQuote(a));
    sl.Add('upload-file = ' + CurlQuote(eml));
    sl.Add('connect-timeout = 30');
    sl.Add('max-time = 600');
    sl.Add('silent');
    sl.Add('show-error');
    WriteText(cfg, sl.Text);
  finally
    sl.Free;
  end;
  try
    if not RunCapture(CurlExe, ['-K', cfg], outp, code) then
      Err := _('Không chạy được curl: ') + outp
    else if code = 67 then
      Err := LoginHint(C) + ' (curl 67: ' + Trim(outp) + ')'
    else if code <> 0 then
      Err := Format(_('curl báo lỗi %d: %s'), [code, Trim(outp)])
    else
      Result := True;
  finally
    SysUtils.DeleteFile(cfg);
    SysUtils.DeleteFile(eml);
  end;
end;

{$IFDEF WINDOWS}
function PsQuote(const S: string): string;
begin
  Result := StringReplace(S, '''', '''''', [rfReplaceAll]);
  // PowerShell coi cả ‘ ’ ‚ ‛ là dấu nháy đơn – nhân đôi hết để chuỗi không bị cắt
  Result := StringReplace(Result, #$E2#$80#$98, #$E2#$80#$98#$E2#$80#$98, [rfReplaceAll]);  {noi18n}
  Result := StringReplace(Result, #$E2#$80#$99, #$E2#$80#$99#$E2#$80#$99, [rfReplaceAll]);  {noi18n}
  Result := StringReplace(Result, #$E2#$80#$9A, #$E2#$80#$9A#$E2#$80#$9A, [rfReplaceAll]);  {noi18n}
  Result := StringReplace(Result, #$E2#$80#$9B, #$E2#$80#$9B#$E2#$80#$9B, [rfReplaceAll]);  {noi18n}
  Result := '''' + Result + '''';
end;

function SendPowerShell(const C: TMailCfg; const Subject, TextBody, HtmlBody: string; const Attach: array of string;
  out Err: string): Boolean;
var
  base, ps1, outp, a, body: string;
  sl: TStringList;
  code, i: Integer;
begin
  Result := False;
  if C.Security = MAIL_SEC_SSL then
  begin
    Err := _('Máy này không có curl – PowerShell chỉ gửi được qua STARTTLS (cổng 587) hoặc không mã hoá.');
    Exit;
  end;
  base := TempBase;
  ps1 := base + '.ps1';
  body := HtmlBody;
  if body = '' then
    body := '<pre>' + HtmlEsc(TextBody) + '</pre>';
  sl := TStringList.Create;
  try
    sl.Add('$ErrorActionPreference = ''Stop''');
    sl.Add('[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12');
    sl.Add('$m = New-Object System.Net.Mail.MailMessage');
    sl.Add('$m.From = New-Object System.Net.Mail.MailAddress(' + PsQuote(C.From) + ', ' + PsQuote(C.FromName) + ')');
    for a in SplitAddrs(C.ToList) do
      sl.Add('$m.To.Add(' + PsQuote(a) + ')');
    sl.Add('$m.Subject = ' + PsQuote(Subject));
    sl.Add('$m.SubjectEncoding = [Text.Encoding]::UTF8');
    sl.Add('$m.BodyEncoding = [Text.Encoding]::UTF8');
    sl.Add('$m.IsBodyHtml = $true');
    sl.Add('$m.Body = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(''' + EncodeStringBase64(body) + '''))');
    for i := 0 to High(Attach) do
      if FileExists(Attach[i]) then
        sl.Add('$m.Attachments.Add((New-Object System.Net.Mail.Attachment(' + PsQuote(Attach[i]) + ')))');
    sl.Add('$c = New-Object System.Net.Mail.SmtpClient(' + PsQuote(C.Host) + ', ' + IntToStr(C.Port) + ')');
    if C.Security = MAIL_SEC_STARTTLS then
      sl.Add('$c.EnableSsl = $true');
    if C.User <> '' then
      sl.Add('$c.Credentials = New-Object System.Net.NetworkCredential(' + PsQuote(C.User) +
        ', $env:TFA_SMTP_PW_RUN)');
    sl.Add('$c.Timeout = 120000');
    sl.Add('$c.Send($m)');
    sl.Add('$m.Dispose()');
    // UTF-8 có BOM để PowerShell 5 đọc đúng tiếng Việt
    WriteText(ps1, #$EF#$BB#$BF + sl.Text);
  finally
    sl.Free;
  end;
  SetEnvironmentVariableW('TFA_SMTP_PW_RUN', PWideChar(UnicodeString(SmtpPass(C))));
  try
    if not RunCapture('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', ps1],
      outp, code) then
      Err := _('Không chạy được PowerShell: ') + outp
    else if code <> 0 then
      Err := Format(_('PowerShell báo lỗi %d: %s'), [code, Trim(outp)])
    else
      Result := True;
  finally
    SetEnvironmentVariableW('TFA_SMTP_PW_RUN', nil);
    SysUtils.DeleteFile(ps1);
  end;
end;
{$ENDIF}

function FileLen(const F: string): Int64;
var
  sr: TSearchRec;
begin
  Result := 0;
  if FindFirst(F, faAnyFile, sr) = 0 then
  begin
    Result := sr.Size;
    SysUtils.FindClose(sr);
  end;
end;

function SendMail(const C: TMailCfg; const Subject, TextBody, HtmlBody: string; const Attach: array of string;
  out Err: string): Boolean;
var
  mime, drop, f, subj: string;
  total: Int64;
  att: array of string;
  i, maxmb: Integer;
  txt, htm: string;
begin
  Result := False;
  Err := MailCfgProblem(C);
  if Err <> '' then
    Exit;
  // tổng đính kèm quá lớn → chỉ ghi đường dẫn
  total := 0;
  att := nil;
  for i := 0 to High(Attach) do
    if FileExists(Attach[i]) then
    begin
      SetLength(att, Length(att) + 1);
      att[High(att)] := Attach[i];
      Inc(total, FileLen(Attach[i]));
    end;
  txt := TextBody;
  htm := HtmlBody;
  // Microsoft Graph nhận cả thư tối đa 4 MB (sau mã hoá base64) → đính kèm tối đa 2 MB
  maxmb := C.MaxAttachMB;
  if C.Via = MAIL_VIA_GRAPH then
    maxmb := IfThen(maxmb > 0, Min(maxmb, 2), 2);
  if (maxmb > 0) and (total > Int64(maxmb) * 1024 * 1024) then
  begin
    txt := txt + LineEnding + LineEnding + Format(_('Báo cáo lớn hơn %d MB nên không đính kèm – xem tại:'), [maxmb]) + LineEnding;
    if htm <> '' then
      htm := htm + '<p>' + HtmlEsc(Format(_('Báo cáo lớn hơn %d MB nên không đính kèm – xem tại:'), [maxmb])) + '</p><ul>';
    for f in att do
    begin
      txt := txt + '  ' + f + LineEnding;
      if htm <> '' then
        htm := htm + '<li>' + HtmlEsc(f) + '</li>';
    end;
    if htm <> '' then
      htm := htm + '</ul>';
    att := nil;
  end;
  subj := Subject;
  if (C.Prefix <> '') and (Pos(C.Prefix, Subject) <> 1) then
    subj := C.Prefix + ' ' + Subject;
  mime := BuildMime(C, subj, txt, htm, att);
  drop := SysUtils.GetEnvironmentVariable('TFA_MAIL_DROP');
  if drop <> '' then
  begin
    ForceDirectories(drop);
    WriteText(IncludeTrailingPathDelimiter(drop) + 'mail-' + FormatDateTime('yyyymmdd-hhnnsszzz', Now) + '.eml', mime);
    Exit(True);
  end;
  if C.Via = MAIL_VIA_GRAPH then
    Result := SendViaGraph(C, mime, Err)
  else if CurlExe <> '' then
    Result := SendCurl(C, mime, Err)
  else
  begin
    {$IFDEF WINDOWS}
    Result := SendPowerShell(C, subj, txt, htm, att, Err);
    {$ELSE}
    Err := _('Không tìm thấy curl – cài gói curl để gửi email.');
    {$ENDIF}
  end;
end;

end.
