{ tFolderAudit – nguồn quét từ xa (GĐ7g – BẢN THỬ NGHIỆM, mặc định khoá).
  FTP / FTPS / SFTP: đọc danh sách thư mục bằng curl (miễn phí).
  OneDrive / SharePoint: Microsoft Graph, chỉ đọc, đăng nhập bằng mã thiết bị (PRO) – khung sườn, chưa thử với tài khoản thật.
  Đường dẫn nguồn: <loại>://<tên kết nối đã lưu hoặc máy chủ>/<thư mục>, VD ftp://NAS01/data · sftp://user@10.0.0.5/srv ·
  onedrive://CongTy/Documents · sharepoint://KeToan/Shared Documents.
  Kết nối lưu ở <thư mục cấu hình>/remote.ini, mục [conn:<tên>]; mật khẩu / mã làm mới mã hoá như mật khẩu email.
  Chỉ ĐỌC danh sách (tên, dung lượng, ngày sửa) – không tải nội dung file, không sửa gì trên máy chủ. Không phụ thuộc LCL. }
unit tfa_remote;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, tfa_mail;

type
  TRemoteKind = (rkFtp, rkFtps, rkSftp, rkOneDrive, rkSharePoint);

  TRemoteProfile = record
    Name: string;
    Kind: TRemoteKind;
    Host: string;          // FTP / SFTP
    Port: Integer;         // 0 = mặc định
    User, Pass: string;    // Pass: chữ thường (đã giải mã)
    Root: string;          // thư mục gốc trên máy chủ / trong thư viện
    IgnoreCert: Boolean;   // FTPS: chấp nhận chứng chỉ tự ký (NAS)
    HostKey: string;       // SFTP: vân tay SHA256 khoá máy chủ (base64) – trống = không kiểm tra (cảnh báo)
    AuthMode: Integer;     // M365: 0 = ứng dụng dùng chung của tinsoftware · 1 = Client ID riêng của khách
    Tenant, ClientId: string;
    SiteUrl, DocLib: string;  // SharePoint: https://<tên>.sharepoint.com/sites/<site> · thư viện (trống = mặc định)
    Refresh: string;       // M365: mã làm mới (chữ thường)
    Account: string;       // M365: tài khoản đã đăng nhập (hiển thị)
  end;

  TRemoteEntry = record
    Name: string;
    IsDir: Boolean;
    Size: Int64;
    MTime: TDateTime;      // giờ địa phương
  end;
  TRemoteEntries = array of TRemoteEntry;

  { đọc danh sách một thư mục (Rel = đường dẫn tương đối so với gốc nguồn, ngăn cách /) – dùng được từ nhiều luồng }
  TRemoteLister = class
  protected
    FProf: TRemoteProfile;
    FBase: string;
  public
    constructor Create(const P: TRemoteProfile; const ABase: string);
    function List(const Rel: string; out E: TRemoteEntries; out Denied: Boolean; out Err: string): Boolean; virtual; abstract;
    property Profile: TRemoteProfile read FProf;
  end;

const
  REMOTE_SCHEMES: array[TRemoteKind] of string = ('ftp', 'ftps', 'sftp', 'onedrive', 'sharepoint');
  { ứng dụng Microsoft 365 dùng chung của tinsoftware – CHƯA đăng ký (để trống: chỉ dùng được Client ID riêng) }
  M365_SHARED_CLIENT_ID = '';
  M365_SCOPES = 'offline_access User.Read Files.Read.All Sites.Read.All';
  { gửi email qua Microsoft Graph (Cài đặt › Email & cảnh báo › Microsoft 365) }
  M365_MAIL_SCOPES = 'offline_access User.Read Mail.Send';

{ ---- khoá thử nghiệm ---- }
{ nguồn quét từ xa đã bật chưa: Cài đặt › Tính năng thử nghiệm · --experimental · TFA_EXPERIMENTAL=1 }
function RemoteEnabled: Boolean;
procedure SetRemoteEnabled(V: Boolean);
{ chỉ bật cho lần chạy này (dòng lệnh --experimental) }
procedure EnableRemoteForSession;
function RemoteLockedMsg: string;

{ ---- đường dẫn ---- }
function IsRemoteUri(const S: string): Boolean;
function RemoteKindOf(const Uri: string; out K: TRemoteKind): Boolean;
function RemoteKindName(K: TRemoteKind): string;
function IsM365Kind(K: TRemoteKind): Boolean;
{ chuẩn hoá: bỏ khoảng trắng, ngoặc kép, / cuối }
function NormalizeRemoteUri(const S: string): string;

{ ---- kết nối đã lưu ---- }
function RemoteIniFile: string;
function ListRemoteProfiles: TStringList;
function LoadRemoteProfile(const AName: string; out P: TRemoteProfile): Boolean;
procedure SaveRemoteProfile(const P: TRemoteProfile);
procedure DeleteRemoteProfile(const AName: string);
function DefaultRemoteProfile(K: TRemoteKind): TRemoteProfile;
{ đường dẫn quét của kết nối (gốc) }
function ProfileUri(const P: TRemoteProfile): string;

{ ---- mở / kiểm tra ---- }
function OpenRemote(const Uri: string; out L: TRemoteLister; out Err: string): Boolean;
{ đọc thử thư mục gốc; Msg = "n thư mục · m file" hoặc lỗi }
function TestRemote(const Uri: string; out Msg: string): Boolean;

{ ---- Microsoft 365: đăng nhập bằng mã thiết bị ---- }
function M365ClientId(const P: TRemoteProfile): string;
{ bước 1: lấy mã – người dùng mở VerifyUrl, nhập UserCode }
function M365DeviceStart(const P: TRemoteProfile; out UserCode, VerifyUrl, DeviceCode: string; out Interval: Integer;
  out Err: string; const Scope: string = ''): Boolean;
{ bước 2: hỏi lại; True = đã đăng nhập (lưu mã làm mới vào kết nối); Pending = người dùng chưa xong }
function M365DevicePoll(var P: TRemoteProfile; const DeviceCode: string; out Pending: Boolean; out Err: string): Boolean;
{ mã truy cập từ mã làm mới (P.Refresh đổi khi Microsoft cấp mã làm mới mới – người gọi tự lưu) }
function M365AccessToken(var P: TRemoteProfile; const Scope: string; out Access, Err: string): Boolean;
{ gọi Microsoft Graph: Method GET/POST, BodyFile = file nội dung ('' = không có), trả về mã HTTP + nội dung }
function GraphCall(const Access, Method, Url, ContentType, BodyFile: string; out Status: Integer; out Body, Err: string): Boolean;

{ Email qua Microsoft 365 (Graph): đăng nhập mã thiết bị bằng tenant / Client ID trong mail.ini; xong thì lưu mã làm mới
  + hộp thư vào mail.ini. Gửi: thư MIME (base64) → POST /me/sendMail. }
function MailGraphLoginStart(out UserCode, VerifyUrl, DeviceCode: string; out Interval: Integer; out Err: string): Boolean;
function MailGraphLoginPoll(const DeviceCode: string; out Pending: Boolean; out Err: string): Boolean;
function SendViaGraph(const C: TMailCfg; const Mime: string; out Err: string): Boolean;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  IniFiles, DateUtils, StrUtils, Math, base64, fpjson, jsonparser, tfa_profiles, tfa_i18n, tfa_sys;

var
  GSession: Boolean = False;
  GTmpLock: TCriticalSection;
  GTmpSeq: Integer = 0;

{ ================= khoá thử nghiệm ================= }

function RemoteIniFile: string;
begin
  Result := ConfigDir + 'remote.ini';
end;

function RemoteEnabled: Boolean;
var
  ini: TIniFile;
begin
  Result := GSession or (SysUtils.GetEnvironmentVariable('TFA_EXPERIMENTAL') = '1');
  if Result or not FileExists(RemoteIniFile) then
    Exit;
  ini := TIniFile.Create(RemoteIniFile);
  try
    Result := ini.ReadBool('general', 'experimental', False);
  finally
    ini.Free;
  end;
end;

procedure SetRemoteEnabled(V: Boolean);
var
  ini: TIniFile;
begin
  ForceDirectories(ExtractFileDir(RemoteIniFile));
  ini := TIniFile.Create(RemoteIniFile);
  try
    ini.WriteBool('general', 'experimental', V);
    ini.UpdateFile;
  finally
    ini.Free;
  end;
end;

procedure EnableRemoteForSession;
begin
  GSession := True;
end;

function RemoteLockedMsg: string;
begin
  Result := _('Nguồn quét FTP / SFTP / OneDrive / SharePoint đang là bản thử nghiệm (chưa mở) – bật ở Cài đặt › Tính năng thử nghiệm; dòng lệnh: --experimental.');
end;

{ ================= đường dẫn ================= }

function RemoteKindOf(const Uri: string; out K: TRemoteKind): Boolean;
var
  k2: TRemoteKind;
  s: string;
begin
  s := LowerCase(Trim(Uri));
  for k2 := Low(TRemoteKind) to High(TRemoteKind) do
    if Copy(s, 1, Length(REMOTE_SCHEMES[k2]) + 3) = REMOTE_SCHEMES[k2] + '://' then
    begin
      K := k2;
      Exit(True);
    end;
  K := rkFtp;
  Result := False;
end;

function IsRemoteUri(const S: string): Boolean;
var
  k: TRemoteKind;
begin
  Result := RemoteKindOf(S, k);
end;

function IsM365Kind(K: TRemoteKind): Boolean;
begin
  Result := K in [rkOneDrive, rkSharePoint];
end;

function RemoteKindName(K: TRemoteKind): string;
begin
  case K of
    rkFtp: Result := 'FTP';
    rkFtps: Result := 'FTPS (FTP + TLS)';
    rkSftp: Result := 'SFTP (SSH)';
    rkOneDrive: Result := 'OneDrive';
    rkSharePoint: Result := 'SharePoint';
  else
    Result := '';
  end;
end;

function NormalizeRemoteUri(const S: string): string;
begin
  Result := Trim(S);
  if (Length(Result) >= 2) and (Result[1] = '"') and (Result[Length(Result)] = '"') then
    Result := Copy(Result, 2, Length(Result) - 2);
  Result := StringReplace(Result, '\', '/', [rfReplaceAll]);
  while (Length(Result) > 1) and (Result[Length(Result)] = '/') and (Copy(Result, Length(Result) - 2, 3) <> '://') do
    SetLength(Result, Length(Result) - 1);
end;

{ "ftp://auth/a/b" → auth, "a/b" }
procedure SplitUri(const Uri: string; out Auth, Path: string);
var
  s: string;
  i: Integer;
begin
  s := NormalizeRemoteUri(Uri);
  i := Pos('://', s);
  s := Copy(s, i + 3, MaxInt);
  i := Pos('/', s);
  if i = 0 then
  begin
    Auth := s;
    Path := '';
  end
  else
  begin
    Auth := Copy(s, 1, i - 1);
    Path := Copy(s, i + 1, MaxInt);
  end;
end;

function JoinRel(const A, B: string): string;
var
  x, y: string;
begin
  x := A;
  y := B;
  while (x <> '') and (x[Length(x)] = '/') do
    SetLength(x, Length(x) - 1);
  while (y <> '') and (y[1] = '/') do
    Delete(y, 1, 1);
  if x = '' then
    Result := y
  else if y = '' then
    Result := x
  else
    Result := x + '/' + y;
end;

{ mã hoá từng đoạn đường dẫn cho URL (giữ /) }
function UrlPath(const S: string): string;
var
  i: Integer;
  c: Char;
begin
  Result := '';
  for i := 1 to Length(S) do
  begin
    c := S[i];
    if c in ['A'..'Z', 'a'..'z', '0'..'9', '-', '.', '_', '~', '/'] then
      Result := Result + c
    else
      Result := Result + '%' + IntToHex(Ord(c), 2);
  end;
end;

{ ================= kết nối đã lưu ================= }

function DefaultRemoteProfile(K: TRemoteKind): TRemoteProfile;
begin
  Result := Default(TRemoteProfile);
  Result.Kind := K;
  Result.Tenant := 'organizations';
  if M365_SHARED_CLIENT_ID = '' then
    Result.AuthMode := 1;
end;

function ListRemoteProfiles: TStringList;
var
  ini: TIniFile;
  secs: TStringList;
  i: Integer;
begin
  Result := TStringList.Create;
  if not FileExists(RemoteIniFile) then
    Exit;
  ini := TIniFile.Create(RemoteIniFile);
  secs := TStringList.Create;
  try
    ini.ReadSections(secs);
    for i := 0 to secs.Count - 1 do
      if Copy(secs[i], 1, 5) = 'conn:' then
        Result.Add(Copy(secs[i], 6, MaxInt));
  finally
    secs.Free;
    ini.Free;
  end;
  Result.Sort;
end;

function LoadRemoteProfile(const AName: string; out P: TRemoteProfile): Boolean;
var
  ini: TIniFile;
  l: TStringList;
  i: Integer;
  sec, k: string;
  kk: TRemoteKind;
begin
  P := DefaultRemoteProfile(rkFtp);
  Result := False;
  if not FileExists(RemoteIniFile) then
    Exit;
  l := ListRemoteProfiles;
  ini := TIniFile.Create(RemoteIniFile);
  try
    for i := 0 to l.Count - 1 do
      if SameText(l[i], AName) then
      begin
        sec := 'conn:' + l[i];
        P.Name := l[i];
        k := LowerCase(ini.ReadString(sec, 'kind', 'ftp'));
        for kk := Low(TRemoteKind) to High(TRemoteKind) do
          if k = REMOTE_SCHEMES[kk] then
            P.Kind := kk;
        P.Host := ini.ReadString(sec, 'host', '');
        P.Port := ini.ReadInteger(sec, 'port', 0);
        P.User := ini.ReadString(sec, 'user', '');
        P.Pass := UnprotectSecret(ini.ReadString(sec, 'password', ''));
        P.Root := ini.ReadString(sec, 'root', '');
        P.IgnoreCert := ini.ReadBool(sec, 'ignorecert', False);
        P.HostKey := ini.ReadString(sec, 'hostkey', '');
        P.AuthMode := ini.ReadInteger(sec, 'auth', P.AuthMode);
        P.Tenant := ini.ReadString(sec, 'tenant', 'organizations');
        P.ClientId := ini.ReadString(sec, 'clientid', '');
        P.SiteUrl := ini.ReadString(sec, 'site', '');
        P.DocLib := ini.ReadString(sec, 'library', '');
        P.Refresh := UnprotectSecret(ini.ReadString(sec, 'refresh', ''));
        P.Account := ini.ReadString(sec, 'account', '');
        Result := True;
        Break;
      end;
  finally
    ini.Free;
    l.Free;
  end;
end;

procedure SaveRemoteProfile(const P: TRemoteProfile);
var
  ini: TIniFile;
  sec: string;
begin
  ForceDirectories(ExtractFileDir(RemoteIniFile));
  ini := TIniFile.Create(RemoteIniFile);
  try
    sec := 'conn:' + P.Name;
    ini.WriteString(sec, 'kind', REMOTE_SCHEMES[P.Kind]);
    ini.WriteString(sec, 'host', P.Host);
    ini.WriteInteger(sec, 'port', P.Port);
    ini.WriteString(sec, 'user', P.User);
    ini.WriteString(sec, 'password', ProtectSecret(P.Pass));
    ini.WriteString(sec, 'root', P.Root);
    ini.WriteBool(sec, 'ignorecert', P.IgnoreCert);
    ini.WriteString(sec, 'hostkey', P.HostKey);
    ini.WriteInteger(sec, 'auth', P.AuthMode);
    ini.WriteString(sec, 'tenant', P.Tenant);
    ini.WriteString(sec, 'clientid', P.ClientId);
    ini.WriteString(sec, 'site', P.SiteUrl);
    ini.WriteString(sec, 'library', P.DocLib);
    ini.WriteString(sec, 'refresh', ProtectSecret(P.Refresh));
    ini.WriteString(sec, 'account', P.Account);
    ini.UpdateFile;
  finally
    ini.Free;
  end;
  {$IFDEF UNIX}
  fpChmod(RemoteIniFile, &600);
  {$ENDIF}
end;

procedure DeleteRemoteProfile(const AName: string);
var
  ini: TIniFile;
begin
  if not FileExists(RemoteIniFile) then
    Exit;
  ini := TIniFile.Create(RemoteIniFile);
  try
    ini.EraseSection('conn:' + AName);
    ini.UpdateFile;
  finally
    ini.Free;
  end;
end;

function ProfileUri(const P: TRemoteProfile): string;
begin
  Result := REMOTE_SCHEMES[P.Kind] + '://' + P.Name;
end;

{ ================= tiện ích curl ================= }

function TmpFile(const Ext: string): string;
var
  d: string;
  n: Integer;
begin
  d := ConfigDir + 'tmp' + PathDelim;
  ForceDirectories(d);
  GTmpLock.Acquire;
  try
    Inc(GTmpSeq);
    n := GTmpSeq;
  finally
    GTmpLock.Release;
  end;
  Result := d + 'remote-' + IntToStr(GetProcessID) + '-' + IntToStr(n) + '-' + IntToHex(Random($FFFF), 4) + Ext;
end;

procedure WriteSecretFile(const F: string; L: TStrings);
begin
  L.SaveToFile(F);
  {$IFDEF UNIX}
  fpChmod(F, &600);
  {$ENDIF}
end;

var
  GCurlProto: array[Boolean] of string = ('', '');

{ curl đóng kèm gói portable (curl\curl.exe – bản chính thức curl.se, có sẵn thư viện SSH libssh2) – dùng cho SFTP vì
  curl.exe của Windows không có SFTP. Không có thì dùng curl của hệ thống. }
function BundledCurl: string;
begin
  Result := ExeDir + 'curl' + PathDelim + 'curl' {$IFDEF WINDOWS} + '.exe' {$ENDIF};
  if not FileExists(Result) then
    Result := '';
end;

{ curl trên máy này hỗ trợ giao thức không (Bundled = bản đóng kèm) }
function CurlHasIn(const Exe: string; Bundled: Boolean; const Proto: string): Boolean;
var
  o: string;
  c: Integer;
begin
  if Exe = '' then
    Exit(False);
  if GCurlProto[Bundled] = '' then
  begin
    if RunCapture(Exe, ['-V'], o, c) then
      GCurlProto[Bundled] := ' ' + LowerCase(Copy(o, Pos('Protocols:', o) + 10, MaxInt)) + ' '
    else
      GCurlProto[Bundled] := ' ';
  end;
  Result := Pos(' ' + LowerCase(Proto) + ' ', StringReplace(GCurlProto[Bundled], #10, ' ', [rfReplaceAll])) > 0;
end;

{ curl dùng cho SFTP: bản đóng kèm nếu có SFTP, rồi curl của hệ thống; '' = không có curl nào hỗ trợ SFTP }
function SftpCurlExe: string;
begin
  Result := BundledCurl;
  if (Result <> '') and CurlHasIn(Result, True, 'sftp') then
    Exit;
  Result := CurlExe;
  if not CurlHasIn(Result, False, 'sftp') then
    Result := '';
end;

{ ================= FTP / FTPS / SFTP qua curl ================= }

type
  TCurlLister = class(TRemoteLister)
  private
    FCfg: string;     // file cấu hình curl (tài khoản) – xoá khi huỷ
    FExe: string;     // curl chạy (SFTP: bản đóng kèm có libssh2)
    FUrlBase: string; // ftp://máy:cổng/
  public
    constructor Create(const P: TRemoteProfile; const ABase: string);
    destructor Destroy; override;
    function List(const Rel: string; out E: TRemoteEntries; out Denied: Boolean; out Err: string): Boolean; override;
  end;

const
  MONTHS: array[1..12] of string = ('jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec');

{ tách từ, ghi vị trí bắt đầu từng từ }
procedure Tokens(const L: string; out T: TStringArray; out Pos0: array of Integer; out N: Integer);
var
  i, st: Integer;
begin
  T := nil;
  N := 0;
  i := 1;
  while (i <= Length(L)) and (N <= High(Pos0)) do
  begin
    while (i <= Length(L)) and (L[i] in [' ', #9]) do
      Inc(i);
    if i > Length(L) then
      Break;
    st := i;
    while (i <= Length(L)) and not (L[i] in [' ', #9]) do
      Inc(i);
    SetLength(T, N + 1);
    T[N] := Copy(L, st, i - st);
    Pos0[N] := st;
    Inc(N);
  end;
end;

{ một dòng LIST: kiểu Unix (drwxr-xr-x 2 u g 4096 Jan 01 12:00 tên) hoặc kiểu Windows / IIS (01-31-24 09:15AM <DIR> tên) }
function ParseListLine(const L: string; out E: TRemoteEntry): Boolean;
var
  t: TStringArray;
  ps: array[0..8] of Integer;
  n, mo, d, y, hh, mi, k: Integer;
  s: string;
  pm: Boolean;
begin
  Result := False;
  E := Default(TRemoteEntry);
  Tokens(L, t, ps, n);
  if n < 4 then
    Exit;
  // kiểu Windows / IIS
  if (Length(t[0]) >= 8) and (t[0][3] = '-') and (t[0][6] = '-') then
  begin
    mo := StrToIntDef(Copy(t[0], 1, 2), 1);
    d := StrToIntDef(Copy(t[0], 4, 2), 1);
    y := StrToIntDef(Copy(t[0], 7, 4), 2000);
    if y < 100 then
      if y < 70 then Inc(y, 2000) else Inc(y, 1900);
    s := UpperCase(t[1]);
    hh := StrToIntDef(Copy(s, 1, Pos(':', s) - 1), 0);
    mi := StrToIntDef(Copy(s, Pos(':', s) + 1, 2), 0);
    pm := Pos('PM', s) > 0;
    if pm and (hh < 12) then Inc(hh, 12);
    if (Pos('AM', s) > 0) and (hh = 12) then hh := 0;
    E.IsDir := UpperCase(t[2]) = '<DIR>';
    if not E.IsDir then
      E.Size := StrToInt64Def(t[2], 0);
    E.Name := Copy(L, ps[3], MaxInt);
    if not TryEncodeDateTime(y, EnsureRange(mo, 1, 12), EnsureRange(d, 1, 31), EnsureRange(hh, 0, 23), EnsureRange(mi, 0, 59), 0, 0, E.MTime) then
      E.MTime := 0;
    Exit(E.Name <> '');
  end;
  // kiểu Unix
  if (n < 9) or not (t[0][1] in ['d', '-', 'l']) or (Length(t[0]) < 10) then
    Exit;
  if t[0][1] = 'l' then
    Exit;  // liên kết: bỏ qua như khi quét trên máy
  E.IsDir := t[0][1] = 'd';
  E.Size := StrToInt64Def(t[4], 0);
  mo := 0;
  for k := 1 to 12 do
    if LowerCase(Copy(t[5], 1, 3)) = MONTHS[k] then
      mo := k;
  d := StrToIntDef(t[6], 1);
  if Pos(':', t[7]) > 0 then
  begin
    y := YearOf(Now);
    hh := StrToIntDef(Copy(t[7], 1, Pos(':', t[7]) - 1), 0);
    mi := StrToIntDef(Copy(t[7], Pos(':', t[7]) + 1, 2), 0);
  end
  else
  begin
    y := StrToIntDef(t[7], 1970);
    hh := 0;
    mi := 0;
  end;
  if (mo > 0) and TryEncodeDateTime(y, mo, EnsureRange(d, 1, 31), EnsureRange(hh, 0, 23), EnsureRange(mi, 0, 59), 0, 0, E.MTime) then
  begin
    if E.MTime > Now + 2 then
      E.MTime := IncYear(E.MTime, -1);
  end
  else
    E.MTime := 0;
  E.Name := Copy(L, ps[8], MaxInt);
  Result := (E.Name <> '') and (E.Name <> '.') and (E.Name <> '..');
end;

{ vân tay khoá SSH như ssh-keygen -lf / ssh-keyscan in ra ("SHA256:abc…" không có "=") → dạng curl --hostpubsha256
  (base64 đủ "=") }
function NormHostKey(const S: string): string;
begin
  Result := Trim(S);
  if SameText(Copy(Result, 1, 7), 'SHA256:') then
    Delete(Result, 1, 7);
  while (Result <> '') and (Length(Result) mod 4 <> 0) do
    Result := Result + '=';
end;

constructor TCurlLister.Create(const P: TRemoteProfile; const ABase: string);
var
  sl: TStringList;
  port: string;
begin
  inherited Create(P, ABase);
  if P.Port > 0 then
    port := ':' + IntToStr(P.Port)
  else
    port := '';
  if P.Kind = rkSftp then
  begin
    FUrlBase := 'sftp://' + P.Host + port + '/';
    FExe := SftpCurlExe;
  end
  else
  begin
    FUrlBase := 'ftp://' + P.Host + port + '/';
    FExe := CurlExe;
  end;
  sl := TStringList.Create;
  try
    sl.Add('silent');
    sl.Add('show-error');
    sl.Add('connect-timeout = 20');
    sl.Add('max-time = 600');
    if P.User <> '' then
      sl.Add('user = ' + CurlQuote(P.User + ':' + P.Pass));
    if P.Kind = rkFtps then
    begin
      sl.Add('ssl-reqd');
      if P.IgnoreCert then
        sl.Add('insecure');
    end;
    if P.Kind = rkSftp then
      if P.HostKey <> '' then
        sl.Add('hostpubsha256 = ' + CurlQuote(NormHostKey(P.HostKey)))
      else
        sl.Add('insecure');
    FCfg := TmpFile('.curl');
    WriteSecretFile(FCfg, sl);
  finally
    sl.Free;
  end;
end;

destructor TCurlLister.Destroy;
begin
  if FCfg <> '' then
    SysUtils.DeleteFile(FCfg);
  inherited Destroy;
end;

function TCurlLister.List(const Rel: string; out E: TRemoteEntries; out Denied: Boolean; out Err: string): Boolean;
var
  path, url, o: string;
  code, i, n: Integer;
  lines: TStringArray;
  x: TRemoteEntry;
begin
  E := nil;
  Denied := False;
  Err := '';
  path := JoinRel(FBase, Rel);
  url := FUrlBase + UrlPath(path);
  if (path <> '') then
    url := url + '/';
  if not RunCapture(FExe, ['-K', FCfg, url], o, code) then
  begin
    Err := _('Không chạy được curl: ') + o;
    Exit(False);
  end;
  if code <> 0 then
  begin
    // 9 FTP từ chối truy cập · 67 sai tài khoản · 78 không có thư mục
    Denied := code in [9, 67];
    Err := Format(_('curl báo lỗi %d: %s'), [code, Trim(o)]);
    Exit(False);
  end;
  lines := StringReplace(o, #13, '', [rfReplaceAll]).Split([#10]);
  n := 0;
  SetLength(E, Length(lines));
  for i := 0 to High(lines) do
    if ParseListLine(lines[i], x) then
    begin
      E[n] := x;
      Inc(n);
    end;
  SetLength(E, n);
  Result := True;
end;

{ ================= Microsoft Graph (OneDrive / SharePoint) – khung sườn ================= }

type
  TGraphLister = class(TRemoteLister)
  private
    FLock: TCriticalSection;
    FToken: string;
    FTokenExp: TDateTime;
    FDrive: string;     // https://graph.microsoft.com/v1.0/me/drive · …/drives/<id>
    function Token(out Err: string): string;
    function Get(const Url: string; out Body: string; out Status: Integer; out Err: string): Boolean;
    function ResolveDrive(out Err: string): Boolean;
  public
    constructor Create(const P: TRemoteProfile; const ABase: string);
    destructor Destroy; override;
    function List(const Rel: string; out E: TRemoteEntries; out Denied: Boolean; out Err: string): Boolean; override;
  end;

{ địa chỉ Microsoft Graph / máy chủ đăng nhập – biến môi trường TFA_GRAPH_URL / TFA_LOGIN_URL để kiểm thử với máy chủ giả lập }
function GRAPH: string;
begin
  Result := SysUtils.GetEnvironmentVariable('TFA_GRAPH_URL');
  if Result = '' then
    Result := 'https://graph.microsoft.com/v1.0';
end;

function LOGIN_MS: string;
begin
  Result := SysUtils.GetEnvironmentVariable('TFA_LOGIN_URL');
  if Result = '' then
    Result := 'https://login.microsoftonline.com/';
end;

function M365ClientId(const P: TRemoteProfile): string;
begin
  if P.AuthMode = 0 then
    Result := M365_SHARED_CLIENT_ID
  else
    Result := Trim(P.ClientId);
end;

function TenantOf(const P: TRemoteProfile): string;
begin
  Result := Trim(P.Tenant);
  if Result = '' then
    Result := 'organizations';
end;

{ POST biểu mẫu tới máy chủ đăng nhập Microsoft; dữ liệu nằm trong file cấu hình curl (không lộ trên dòng lệnh) }
function PostForm(const Url: string; const Fields: array of string; out Body: string; out Err: string): Boolean;
var
  sl: TStringList;
  f, o: string;
  code, i: Integer;
begin
  Result := False;
  Body := '';
  Err := '';
  if CurlExe = '' then
  begin
    Err := _('Không tìm thấy curl.');
    Exit;
  end;
  sl := TStringList.Create;
  f := TmpFile('.curl');
  try
    sl.Add('silent');
    sl.Add('show-error');
    sl.Add('connect-timeout = 20');
    sl.Add('max-time = 60');
    sl.Add('url = ' + CurlQuote(Url));
    for i := 0 to High(Fields) do
      sl.Add('data-urlencode = ' + CurlQuote(Fields[i]));
    WriteSecretFile(f, sl);
    if not RunCapture(CurlExe, ['-K', f], o, code) then
      Err := _('Không chạy được curl: ') + o
    else if code <> 0 then
      Err := Format(_('curl báo lỗi %d: %s'), [code, Trim(o)])
    else
    begin
      Body := o;
      Result := True;
    end;
  finally
    SysUtils.DeleteFile(f);
    sl.Free;
  end;
end;

function JStr(O: TJSONObject; const K: string): string;
var
  d: TJSONData;
begin
  d := O.Find(K);
  if (d <> nil) and not d.IsNull then
    Result := d.AsString
  else
    Result := '';
end;

function ParseObj(const S: string): TJSONObject;
var
  d: TJSONData;
begin
  Result := nil;
  try
    d := GetJSON(S);
  except
    Exit;
  end;
  if d is TJSONObject then
    Result := TJSONObject(d)
  else
    d.Free;
end;

function M365DeviceStart(const P: TRemoteProfile; out UserCode, VerifyUrl, DeviceCode: string; out Interval: Integer;
  out Err: string; const Scope: string): Boolean;
var
  body: string;
  o: TJSONObject;
begin
  Result := False;
  UserCode := '';
  VerifyUrl := '';
  DeviceCode := '';
  Interval := 5;
  if M365ClientId(P) = '' then
  begin
    if P.AuthMode = 0 then
      Err := _('Ứng dụng Microsoft 365 dùng chung của tinsoftware chưa có – chọn "Client ID riêng" (đăng ký ứng dụng trong Microsoft Entra ID).')
    else
      Err := _('Chưa nhập Client ID.');
    Exit;
  end;
  if not PostForm(LOGIN_MS + TenantOf(P) + '/oauth2/v2.0/devicecode',
    ['client_id=' + M365ClientId(P), 'scope=' + IfThen(Scope <> '', Scope, M365_SCOPES)], body, Err) then
    Exit;
  o := ParseObj(body);
  if o = nil then
  begin
    Err := Trim(body);
    Exit;
  end;
  try
    UserCode := JStr(o, 'user_code');
    VerifyUrl := JStr(o, 'verification_uri');
    DeviceCode := JStr(o, 'device_code');
    Interval := StrToIntDef(JStr(o, 'interval'), 5);
    Result := DeviceCode <> '';
    if not Result then
      Err := JStr(o, 'error_description');
  finally
    o.Free;
  end;
end;

function M365DevicePoll(var P: TRemoteProfile; const DeviceCode: string; out Pending: Boolean; out Err: string): Boolean;
var
  body, e: string;
  o: TJSONObject;
begin
  Result := False;
  Pending := False;
  if not PostForm(LOGIN_MS + TenantOf(P) + '/oauth2/v2.0/token',
    ['grant_type=urn:ietf:params:oauth:grant-type:device_code', 'client_id=' + M365ClientId(P),
     'device_code=' + DeviceCode], body, Err) then
    Exit;
  o := ParseObj(body);
  if o = nil then
  begin
    Err := Trim(body);
    Exit;
  end;
  try
    e := JStr(o, 'error');
    if (e = 'authorization_pending') or (e = 'slow_down') then
    begin
      Pending := True;
      Exit;
    end;
    if e <> '' then
    begin
      Err := JStr(o, 'error_description');
      Exit;
    end;
    P.Refresh := JStr(o, 'refresh_token');
    Result := P.Refresh <> '';
    if P.Name <> '' then
      SaveRemoteProfile(P);
  finally
    o.Free;
  end;
end;

function M365AccessToken(var P: TRemoteProfile; const Scope: string; out Access, Err: string): Boolean;
var
  body: string;
  o: TJSONObject;
begin
  Result := False;
  Access := '';
  if P.Refresh = '' then
  begin
    Err := _('Chưa đăng nhập Microsoft 365.');
    Exit;
  end;
  if not PostForm(LOGIN_MS + TenantOf(P) + '/oauth2/v2.0/token',
    ['grant_type=refresh_token', 'client_id=' + M365ClientId(P), 'refresh_token=' + P.Refresh, 'scope=' + Scope], body, Err) then
    Exit;
  o := ParseObj(body);
  if o = nil then
  begin
    Err := Trim(body);
    Exit;
  end;
  try
    Access := JStr(o, 'access_token');
    if Access = '' then
    begin
      Err := JStr(o, 'error_description');
      Exit;
    end;
    if JStr(o, 'refresh_token') <> '' then
      P.Refresh := JStr(o, 'refresh_token');
    Result := True;
  finally
    o.Free;
  end;
end;

function GraphCall(const Access, Method, Url, ContentType, BodyFile: string; out Status: Integer; out Body, Err: string): Boolean;
var
  sl: TStringList;
  f, o: string;
  code, k: Integer;
begin
  Result := False;
  Status := 0;
  Body := '';
  Err := '';
  if CurlExe = '' then
  begin
    Err := _('Không tìm thấy curl.');
    Exit;
  end;
  sl := TStringList.Create;
  f := TmpFile('.curl');
  try
    sl.Add('silent');
    sl.Add('show-error');
    sl.Add('connect-timeout = 20');
    sl.Add('max-time = 300');
    sl.Add('request = ' + Method);
    sl.Add('header = ' + CurlQuote('Authorization: Bearer ' + Access));
    if ContentType <> '' then
      sl.Add('header = ' + CurlQuote('Content-Type: ' + ContentType));
    if BodyFile <> '' then
      sl.Add('data-binary = ' + CurlQuote('@' + BodyFile));
    sl.Add('write-out = "\n%{http_code}"');
    sl.Add('url = ' + CurlQuote(Url));
    WriteSecretFile(f, sl);
    if not RunCapture(CurlExe, ['-K', f], o, code) then
      Err := _('Không chạy được curl: ') + o
    else if code <> 0 then
      Err := Format(_('curl báo lỗi %d: %s'), [code, Trim(o)])
    else
    begin
      k := RPos(#10, o);
      Status := StrToIntDef(Trim(Copy(o, k + 1, MaxInt)), 0);
      Body := Copy(o, 1, k - 1);
      Result := True;
    end;
  finally
    SysUtils.DeleteFile(f);
    sl.Free;
  end;
end;

function MailGraphProfile(const C: TMailCfg): TRemoteProfile;
begin
  Result := DefaultRemoteProfile(rkOneDrive);
  Result.Tenant := C.GTenant;
  Result.ClientId := C.GClientId;
  Result.AuthMode := IfThen(Trim(C.GClientId) <> '', 1, 0);
  Result.Refresh := C.GRefresh;
end;

function MailGraphLoginStart(out UserCode, VerifyUrl, DeviceCode: string; out Interval: Integer; out Err: string): Boolean;
begin
  Result := M365DeviceStart(MailGraphProfile(LoadMailCfg), UserCode, VerifyUrl, DeviceCode, Interval, Err, M365_MAIL_SCOPES);
end;

function MailGraphLoginPoll(const DeviceCode: string; out Pending: Boolean; out Err: string): Boolean;
var
  c: TMailCfg;
  p: TRemoteProfile;
  tok, body, f: string;
  st: Integer;
  o: TJSONObject;
begin
  c := LoadMailCfg;
  p := MailGraphProfile(c);
  Result := M365DevicePoll(p, DeviceCode, Pending, Err);
  if not Result then
    Exit;
  c.GRefresh := p.Refresh;
  c.Via := MAIL_VIA_GRAPH;
  // hộp thư đã đăng nhập = địa chỉ gửi
  if M365AccessToken(p, M365_MAIL_SCOPES, tok, f) and GraphCall(tok, 'GET', GRAPH + '/me?$select=mail,userPrincipalName', '', '', st, body, f)
    and (st = 200) then
  begin
    o := ParseObj(body);
    if o <> nil then
    try
      c.GAccount := JStr(o, 'mail');
      if c.GAccount = '' then
        c.GAccount := JStr(o, 'userPrincipalName');
    finally
      o.Free;
    end;
    c.GRefresh := p.Refresh;
  end;
  if c.GAccount <> '' then
    c.From := c.GAccount;
  SaveMailCfg(c);
end;

function SendViaGraph(const C: TMailCfg; const Mime: string; out Err: string): Boolean;
var
  p: TRemoteProfile;
  c2: TMailCfg;
  tok, body, f, b64: string;
  st: Integer;
  fs: TFileStream;
begin
  Result := False;
  p := MailGraphProfile(C);
  if not M365AccessToken(p, M365_MAIL_SCOPES, tok, Err) then
  begin
    Err := _('Microsoft 365: ') + Err;
    Exit;
  end;
  // Microsoft có thể cấp mã làm mới mới – lưu lại để lần sau không phải đăng nhập lại
  if p.Refresh <> C.GRefresh then
  begin
    c2 := LoadMailCfg;
    c2.GRefresh := p.Refresh;
    SaveMailCfg(c2);
  end;
  b64 := EncodeStringBase64(Mime);
  if Length(b64) > 4000000 then
  begin
    Err := _('Thư quá lớn để gửi qua Microsoft Graph (tối đa 4 MB) – giảm "Đính kèm tối đa".');
    Exit;
  end;
  f := TmpFile('.b64');
  try
    fs := TFileStream.Create(f, fmCreate);
    try
      fs.WriteBuffer(b64[1], Length(b64));
    finally
      fs.Free;
    end;
    if not GraphCall(tok, 'POST', GRAPH + '/me/sendMail', 'text/plain', f, st, body, Err) then
      Exit;
    if st = 202 then
      Exit(True);
    Err := Format(_('Microsoft Graph trả về %d: %s'), [st, Trim(body)]);
  finally
    SysUtils.DeleteFile(f);
  end;
end;

constructor TGraphLister.Create(const P: TRemoteProfile; const ABase: string);
begin
  inherited Create(P, ABase);
  FLock := TCriticalSection.Create;
end;

destructor TGraphLister.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

{ mã truy cập (làm mới khi hết hạn; mã làm mới mới được lưu lại) }
function TGraphLister.Token(out Err: string): string;
var
  body: string;
  o: TJSONObject;
begin
  Err := '';
  FLock.Acquire;
  try
    if (FToken <> '') and (Now < FTokenExp) then
      Exit(FToken);
    Result := '';
    if FProf.Refresh = '' then
    begin
      Err := _('Chưa đăng nhập Microsoft 365 – bấm Đăng nhập Microsoft… ở kết nối này.');
      Exit;
    end;
    if not PostForm(LOGIN_MS + TenantOf(FProf) + '/oauth2/v2.0/token',
      ['grant_type=refresh_token', 'client_id=' + M365ClientId(FProf), 'refresh_token=' + FProf.Refresh,
       'scope=' + M365_SCOPES], body, Err) then
      Exit;
    o := ParseObj(body);
    if o = nil then
    begin
      Err := Trim(body);
      Exit;
    end;
    try
      FToken := JStr(o, 'access_token');
      if FToken = '' then
      begin
        Err := JStr(o, 'error_description');
        Exit;
      end;
      FTokenExp := Now + (StrToIntDef(JStr(o, 'expires_in'), 3600) - 120) / SecsPerDay;
      if (JStr(o, 'refresh_token') <> '') and (FProf.Name <> '') then
      begin
        FProf.Refresh := JStr(o, 'refresh_token');
        SaveRemoteProfile(FProf);
      end;
      Result := FToken;
    finally
      o.Free;
    end;
  finally
    FLock.Release;
  end;
end;

function TGraphLister.Get(const Url: string; out Body: string; out Status: Integer; out Err: string): Boolean;
var
  sl: TStringList;
  f, o, tok: string;
  code, k, tries: Integer;
begin
  Result := False;
  Body := '';
  Status := 0;
  tok := Token(Err);
  if tok = '' then
    Exit;
  for tries := 1 to 4 do
  begin
    sl := TStringList.Create;
    f := TmpFile('.curl');
    try
      sl.Add('silent');
      sl.Add('show-error');
      sl.Add('connect-timeout = 20');
      sl.Add('max-time = 120');
      sl.Add('header = ' + CurlQuote('Authorization: Bearer ' + tok));
      sl.Add('write-out = "\n%{http_code}"');
      sl.Add('url = ' + CurlQuote(Url));
      WriteSecretFile(f, sl);
      if not RunCapture(CurlExe, ['-K', f], o, code) then
      begin
        Err := _('Không chạy được curl: ') + o;
        Exit;
      end;
    finally
      SysUtils.DeleteFile(f);
      sl.Free;
    end;
    if code <> 0 then
    begin
      Err := Format(_('curl báo lỗi %d: %s'), [code, Trim(o)]);
      Exit;
    end;
    k := RPos(#10, o);
    Status := StrToIntDef(Trim(Copy(o, k + 1, MaxInt)), 0);
    Body := Copy(o, 1, k - 1);
    if (Status = 429) or (Status = 503) then
    begin
      Sleep(3000 * tries);   // Microsoft giới hạn tốc độ – chờ rồi thử lại
      Continue;
    end;
    Break;
  end;
  Result := Status = 200;
  if not Result then
    Err := 'HTTP ' + IntToStr(Status) + ': ' + Copy(Trim(Body), 1, 300);
end;

function TGraphLister.ResolveDrive(out Err: string): Boolean;
var
  body, host, path, sid: string;
  st, i: Integer;
  o: TJSONObject;
  arr: TJSONArray;
begin
  Err := '';
  if FDrive <> '' then
    Exit(True);
  Result := False;
  if FProf.Kind = rkOneDrive then
  begin
    FDrive := GRAPH + '/me/drive';
    Exit(True);
  end;
  // SharePoint: https://<tên>.sharepoint.com/sites/<site> → mã site → thư viện
  path := Trim(FProf.SiteUrl);
  if Pos('://', path) > 0 then
    path := Copy(path, Pos('://', path) + 3, MaxInt);
  i := Pos('/', path);
  if i = 0 then
  begin
    host := path;
    path := '';
  end
  else
  begin
    host := Copy(path, 1, i - 1);
    path := Copy(path, i, MaxInt);
  end;
  if host = '' then
  begin
    Err := _('Chưa nhập địa chỉ site SharePoint.');
    Exit;
  end;
  if path = '' then
    sid := GRAPH + '/sites/' + host + '?$select=id'
  else
    sid := GRAPH + '/sites/' + host + ':' + UrlPath(path) + '?$select=id';
  if not Get(sid, body, st, Err) then
    Exit;
  o := ParseObj(body);
  if o = nil then
    Exit;
  try
    sid := JStr(o, 'id');
  finally
    o.Free;
  end;
  if Trim(FProf.DocLib) = '' then
  begin
    FDrive := GRAPH + '/sites/' + sid + '/drive';
    Exit(True);
  end;
  if not Get(GRAPH + '/sites/' + sid + '/drives?$select=id,name', body, st, Err) then
    Exit;
  o := ParseObj(body);
  if o = nil then
    Exit;
  try
    if o.Find('value') is TJSONArray then
    begin
      arr := TJSONArray(o.Find('value'));
      for i := 0 to arr.Count - 1 do
        if (arr[i] is TJSONObject) and SameText(JStr(TJSONObject(arr[i]), 'name'), Trim(FProf.DocLib)) then
          FDrive := GRAPH + '/drives/' + JStr(TJSONObject(arr[i]), 'id');
    end;
  finally
    o.Free;
  end;
  Result := FDrive <> '';
  if not Result then
    Err := _('Không thấy thư viện tài liệu: ') + FProf.DocLib;
end;

function IsoToLocal(const S: string): TDateTime;
var
  y, mo, d, h, mi, se: Integer;
begin
  Result := 0;
  if Length(S) < 19 then
    Exit;
  y := StrToIntDef(Copy(S, 1, 4), 0);
  mo := StrToIntDef(Copy(S, 6, 2), 0);
  d := StrToIntDef(Copy(S, 9, 2), 0);
  h := StrToIntDef(Copy(S, 12, 2), 0);
  mi := StrToIntDef(Copy(S, 15, 2), 0);
  se := StrToIntDef(Copy(S, 18, 2), 0);
  if TryEncodeDateTime(y, mo, d, h, mi, se, 0, Result) then
    Result := Result - GetLocalTimeOffset / 1440.0
  else
    Result := 0;
end;

function TGraphLister.List(const Rel: string; out E: TRemoteEntries; out Denied: Boolean; out Err: string): Boolean;
var
  path, url, body: string;
  st, i, n: Integer;
  o, it: TJSONObject;
  arr: TJSONArray;
begin
  E := nil;
  Denied := False;
  Result := False;
  if not ResolveDrive(Err) then
    Exit;
  path := JoinRel(FBase, Rel);
  if path = '' then
    url := FDrive + '/root/children'
  else
    url := FDrive + '/root:/' + UrlPath(path) + ':/children';
  url := url + '?$select=name,size,lastModifiedDateTime,folder,file&$top=999';
  n := 0;
  while url <> '' do
  begin
    if not Get(url, body, st, Err) then
    begin
      Denied := st = 403;
      Exit;
    end;
    o := ParseObj(body);
    if o = nil then
    begin
      Err := _('Phản hồi không đọc được từ Microsoft Graph.');
      Exit;
    end;
    try
      url := JStr(o, '@odata.nextLink');
      if o.Find('value') is TJSONArray then
      begin
        arr := TJSONArray(o.Find('value'));
        SetLength(E, n + arr.Count);
        for i := 0 to arr.Count - 1 do
          if arr[i] is TJSONObject then
          begin
            it := TJSONObject(arr[i]);
            E[n].Name := JStr(it, 'name');
            E[n].IsDir := it.Find('folder') <> nil;
            E[n].Size := StrToInt64Def(JStr(it, 'size'), 0);
            E[n].MTime := IsoToLocal(JStr(it, 'lastModifiedDateTime'));
            if E[n].IsDir then
              E[n].Size := 0;   // dung lượng thư mục do cây tự cộng
            Inc(n);
          end;
      end;
    finally
      o.Free;
    end;
  end;
  SetLength(E, n);
  Result := True;
end;

{ ================= mở nguồn ================= }

constructor TRemoteLister.Create(const P: TRemoteProfile; const ABase: string);
begin
  inherited Create;
  FProf := P;
  FBase := ABase;
end;

function OpenRemote(const Uri: string; out L: TRemoteLister; out Err: string): Boolean;
var
  k: TRemoteKind;
  auth, path, hp: string;
  p: TRemoteProfile;
  i: Integer;
begin
  L := nil;
  Err := '';
  Result := False;
  if not RemoteKindOf(Uri, k) then
  begin
    Err := _('Đường dẫn không phải nguồn từ xa: ') + Uri;
    Exit;
  end;
  if not RemoteEnabled then
  begin
    Err := RemoteLockedMsg;
    Exit;
  end;
  SplitUri(Uri, auth, path);
  if LoadRemoteProfile(auth, p) then
  begin
    // kết nối đã lưu: loại trong đường dẫn phải khớp (sftp://<kết nối FTP> là nhầm)
    if (p.Kind <> k) and not ((k = rkFtp) and (p.Kind = rkFtps)) then
    begin
      Err := Format(_('Kết nối "%s" là %s, không phải %s.'), [p.Name, RemoteKindName(p.Kind), RemoteKindName(k)]);
      Exit;
    end;
    path := JoinRel(p.Root, path);
  end
  else
  begin
    if IsM365Kind(k) then
    begin
      Err := Format(_('Chưa có kết nối tên "%s" – tạo ở nút Nguồn quét ▾ › OneDrive / SharePoint….'), [auth]);
      Exit;
    end;
    // máy chủ ghi thẳng: [tài khoản@]máy[:cổng] – không mật khẩu (FTP ẩn danh / SFTP dùng khoá SSH của máy)
    p := DefaultRemoteProfile(k);
    p.Name := '';
    hp := auth;
    i := RPos('@', hp);
    if i > 0 then
    begin
      p.User := Copy(hp, 1, i - 1);
      hp := Copy(hp, i + 1, MaxInt);
    end;
    i := RPos(':', hp);
    if (i > 0) and (Pos(']', hp) < i) then
    begin
      p.Port := StrToIntDef(Copy(hp, i + 1, MaxInt), 0);
      hp := Copy(hp, 1, i - 1);
    end;
    p.Host := hp;
    if p.Host = '' then
    begin
      Err := _('Thiếu tên máy chủ trong đường dẫn: ') + Uri;
      Exit;
    end;
  end;
  if IsM365Kind(p.Kind) then
  begin
    if CurlExe = '' then
    begin
      Err := _('Không tìm thấy curl.');
      Exit;
    end;
    L := TGraphLister.Create(p, path);
  end
  else
  begin
    if (p.Kind = rkSftp) and (SftpCurlExe = '') then
    begin
      Err := _('Không có curl hỗ trợ SFTP: gói portable có sẵn curl\curl.exe (thư viện SSH libssh2) – hãy giải nén đủ cả thư mục curl cạnh tFolderAudit.exe.');
      Exit;
    end;
    if (p.Kind <> rkSftp) and (CurlExe = '') then
    begin
      Err := _('Không tìm thấy curl.');
      Exit;
    end;
    L := TCurlLister.Create(p, path);
  end;
  Result := True;
end;

function TestRemote(const Uri: string; out Msg: string): Boolean;
var
  l: TRemoteLister;
  e: TRemoteEntries;
  den: Boolean;
  i, nd, nf: Integer;
begin
  Result := False;
  if not OpenRemote(Uri, l, Msg) then
    Exit;
  try
    if not l.List('', e, den, Msg) then
      Exit;
    nd := 0;
    nf := 0;
    for i := 0 to High(e) do
      if e[i].IsDir then
        Inc(nd)
      else
        Inc(nf);
    Msg := Format(_('Kết nối được: %d thư mục · %d file ở thư mục gốc.'), [nd, nf]);
    Result := True;
  finally
    l.Free;
  end;
end;

initialization
  GTmpLock := TCriticalSection.Create;
  Randomize;

finalization
  GTmpLock.Free;

end.
