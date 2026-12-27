{ tFolderAudit – kiểm tra & cài bản mới.
  - Kiểm tra: hỏi lần lượt 3 nguồn (nguồn trước lỗi / chưa có bản phát hành thì hỏi nguồn sau), chỉ gửi User-Agent,
    không gửi gì về máy / dữ liệu quét. Tự kiểm tra khi mở app, cách nhau ≥ 6 giờ, tắt được.
      1. GitHub tinsoftware/tFolderAudit-releases (public – chỉ chứa bản phát hành, không có mã nguồn)
      2. GitHub tinsoftware/tFolderAudit (repo mã nguồn – có thể để private)
      3. https://tinsoftware.net/tFolderAudit-update.json (Worker tinsoftware.net; cùng dạng JSON với GitHub)
  - Cài (bản Windows portable): tải tFolderAudit-win64.zip + tFolderAudit-win64.zip.sha256, so SHA-256,
    giải nén, đổi tên exe đang chạy thành *.old (Windows cho phép), chép file mới vào, chạy lại app.
    Lần mở sau tự xoá *.old. Lỗi giữa chừng → trả lại file cũ.
  - Linux (giao diện): bản tar.gz / ./install.sh (thư mục exe ghi được) → tải tFolderAudit-linux-x86_64.tar.gz + .sha256,
    so SHA-256, giải nén (tar), thay file như Windows (file đang chạy đổi tên *.old), chạy lại. Bản .deb (/opt/tfolderaudit,
    không ghi được) → tải tfolderaudit_<bản>_amd64.deb + .sha256, so SHA-256, cài bằng pkexec apt-get install (hộp mật khẩu
    quản trị của hệ thống), chạy lại. Không có pkexec → báo lệnh sudo apt install để chạy tay.
  - Bản máy chủ / NAS / Docker, macOS: chỉ báo có bản mới (cập nhật bằng gói / image mới). }
unit tfa_update;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  UpdRepo = 'tinsoftware/tFolderAudit-releases';
  UpdRepoSrc = 'tinsoftware/tFolderAudit';
  UpdApiUrl = 'https://api.github.com/repos/' + UpdRepo + '/releases/latest';
  UpdPageUrl = 'https://github.com/' + UpdRepo + '/releases/latest';
  { nguồn kiểm tra theo thứ tự ưu tiên – cùng dạng JSON releases/latest của GitHub }
  UpdSources: array[0..2] of string = (
    UpdApiUrl,
    'https://api.github.com/repos/' + UpdRepoSrc + '/releases/latest',
    'https://tinsoftware.net/tFolderAudit-update.json');
  UpdWinAsset = 'tFolderAudit-win64.zip';
  UpdLinuxAsset = 'tFolderAudit-linux-x86_64.tar.gz';

type
  TUpdInfo = record
    Ok: Boolean;
    Error: string;
    Tag: string;        // VD v1.0.1
    Version: string;    // VD 1.0.1
    Notes: string;      // nội dung Release (markdown)
    PageUrl: string;
    ZipUrl: string;     // tFolderAudit-win64.zip
    ShaUrl: string;     // tFolderAudit-win64.zip.sha256
    TarUrl, TarShaUrl: string;   // Linux: tFolderAudit-linux-x86_64.tar.gz (+ .sha256)
    DebUrl, DebShaUrl, DebName: string;   // Linux: tfolderaudit_<bản>_amd64.deb (+ .sha256)
    NoRelease: Boolean; // không nguồn nào có bản phát hành (HTTP 404)
    Source: string;     // nguồn đã trả lời
    Published: string;  // ngày phát hành yyyy-mm-dd (published_at) – nút phiên bản tô đỏ khi bản mới đã ra ≥ 30 ngày
  end;

{ so sánh phiên bản dạng 1.2.3 (bỏ chữ v đầu): <0 A cũ hơn B, 0 bằng, >0 A mới hơn }
function CompareVersions(const A, B: string): Integer;
{ tải URL vào luồng; False + Err khi lỗi mạng / mã HTTP khác 200 }
function HttpGet(const Url: string; Dest: TStream; out Err: string): Boolean;
{ hỏi bản mới nhất: lần lượt UpdSources, lấy nguồn đầu tiên trả lời được }
function FetchLatest: TUpdInfo;
{ hỏi một nguồn }
function FetchFrom(const Url: string): TUpdInfo;
{ đọc JSON của API releases/latest }
function ParseRelease(const Json: string): TUpdInfo;
{ tải, kiểm tra SHA-256, giải nén & thay file cạnh exe. Trả về '' nếu xong, ngược lại là thông báo lỗi. }
function DownloadAndInstall(const Info: TUpdInfo): string;
{ xoá *.old còn lại sau lần cập nhật trước }
procedure CleanupOldFiles;
{ chạy lại exe (sau khi cập nhật) }
function RestartApp: Boolean;

type
  { cách tự cập nhật của bản đang chạy }
  TUpdMode = (umNone, umZip, umTar, umDeb);
{ umZip Windows portable · umTar Linux tar.gz / install.sh (thư mục ghi được) · umDeb Linux cài từ .deb (cần pkexec) }
function UpdModeOf(const Info: TUpdInfo): TUpdMode;
{ có tự cài được không (Info có gói đúng nền tảng) }
function UpdCanInstall(const Info: TUpdInfo): Boolean;
{ mô tả cách cài cho hộp thoại cập nhật }
function UpdHowText(const Info: TUpdInfo): string;

implementation

uses
  Math, StrUtils, fpjson, jsonparser, zipper, Process, {$IFDEF UNIX}BaseUnix,{$ENDIF} tkit_sha256, tfa_brand, tfa_i18n, tfa_sys
  {$IFDEF WINDOWS}, Windows, WinInet, ShellApi{$ELSE}, tfa_ssl3, fphttpclient, opensslsockets{$ENDIF};

function VerParts(const V: string): TStringArray;
var
  s: string;
begin
  s := Trim(V);
  if (s <> '') and (s[1] in ['v', 'V']) then
    Delete(s, 1, 1);
  if Pos('-', s) > 0 then
    s := Copy(s, 1, Pos('-', s) - 1);
  Result := s.Split(['.']);
end;

function CompareVersions(const A, B: string): Integer;
var
  pa, pb: TStringArray;
  i, x, y: Integer;
begin
  pa := VerParts(A);
  pb := VerParts(B);
  for i := 0 to Max(Length(pa), Length(pb)) - 1 do
  begin
    x := 0;
    y := 0;
    if i < Length(pa) then
      x := StrToIntDef(pa[i], 0);
    if i < Length(pb) then
      y := StrToIntDef(pb[i], 0);
    if x <> y then
      Exit(Ord(x > y) * 2 - 1);
  end;
  Result := 0;
end;

{$IFDEF WINDOWS}
{ chữ lỗi kèm mã: lỗi WinINet (12xxx) không có chữ trong bảng thông báo hệ thống }
function NetErrText(Code: DWORD): string;
begin
  case Code of
    12002: Result := _('hết thời gian chờ');
    12007: Result := _('không phân giải được tên miền (DNS)');
    12029, 12030: Result := _('không kết nối được máy chủ');
    12038, 12044, 12045, 12057, 12157, 12175: Result := _('lỗi chứng chỉ / TLS');
  else
    Result := Trim(SysErrorMessage(Code));
  end;
  if Result = '' then
    Result := 'WinINet';
  Result := Result + ' (' + IntToStr(Code) + ')';
end;

{ tải bằng WinINet; Direct = bỏ qua proxy của máy (cấu hình proxy tự động / WPAD lỗi hay trả 1168 "Element not found") }
function WinInetGet(const Url: string; Dest: TStream; Direct: Boolean; out Err: string): Boolean;
var
  hNet, hUrl: HINTERNET;
  buf: array[0..65535] of Byte;
  got, code, len, idx, access: DWORD;
  ua, hdr: UnicodeString;
begin
  Result := False;
  Err := '';
  ua := UnicodeString(AppName + '/' + AppVersion);
  if Direct then
    access := INTERNET_OPEN_TYPE_DIRECT
  else
    access := INTERNET_OPEN_TYPE_PRECONFIG;
  hNet := InternetOpenW(PWideChar(ua), access, nil, nil, 0);
  if hNet = nil then
  begin
    Err := NetErrText(GetLastError);
    Exit;
  end;
  try
    hdr := 'Accept: application/vnd.github+json, application/octet-stream, */*'#13#10;
    hUrl := InternetOpenUrlW(hNet, PWideChar(UnicodeString(Url)), PWideChar(hdr), Length(hdr),
      INTERNET_FLAG_RELOAD or INTERNET_FLAG_NO_CACHE_WRITE or INTERNET_FLAG_NO_UI or INTERNET_FLAG_NO_COOKIES, 0);
    if hUrl = nil then
    begin
      Err := NetErrText(GetLastError);
      Exit;
    end;
    try
      code := 0;
      len := SizeOf(code);
      idx := 0;
      if HttpQueryInfoW(hUrl, HTTP_QUERY_STATUS_CODE or HTTP_QUERY_FLAG_NUMBER, @code, len, idx) and (code <> 200) then
      begin
        Err := 'HTTP ' + IntToStr(code);
        Exit;
      end;
      repeat
        got := 0;
        if not InternetReadFile(hUrl, @buf[0], SizeOf(buf), got) then
        begin
          Err := NetErrText(GetLastError);
          Exit;
        end;
        if got > 0 then
          Dest.WriteBuffer(buf[0], got);
      until got = 0;
      Result := True;
    finally
      InternetCloseHandle(hUrl);
    end;
  finally
    InternetCloseHandle(hNet);
  end;
end;

{ dự phòng: curl.exe có sẵn trong Windows 10 (1803) / 11 – tự dùng proxy, chứng chỉ của Windows (schannel) }
function CurlGet(const Url: string; Dest: TStream; out Err: string): Boolean;
var
  tmp, outp, curl: string;
  fs: TFileStream;
begin
  Result := False;
  Err := '';
  curl := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('SystemRoot')) + 'System32\curl.exe';
  if not FileExists(curl) then
  begin
    Err := 'curl.exe';
    Exit;
  end;
  tmp := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'tfa-dl-' + IntToStr(GetProcessID) + '-' + IntToStr(GetTickCount64) + '.tmp';
  try
    if not RunCommand(curl, ['-fsSL', '--max-time', '600', '--retry', '2', '-A', AppName + '/' + AppVersion,
      '-H', 'Accept: application/vnd.github+json, application/octet-stream, */*', '-o', tmp, Url], outp, [poNoConsole], swoHide) or
      not FileExists(tmp) then
    begin
      Err := 'curl' + IfThen(Trim(outp) <> '', ': ' + Trim(outp), '');
      Exit;
    end;
    fs := TFileStream.Create(tmp, fmOpenRead or fmShareDenyNone);
    try
      Dest.CopyFrom(fs, 0);
    finally
      fs.Free;
    end;
    Result := True;
  finally
    SysUtils.DeleteFile(tmp);
  end;
end;

var
  GNetWay: Integer = 0;   // cách tải đã chạy được lần trước trong phiên: 0 WinINet theo proxy · 1 WinINet đi thẳng · 2 curl

function HttpGet(const Url: string; Dest: TStream; out Err: string): Boolean;
var
  p0: Int64;
  w, k: Integer;
  e: string;
begin
  p0 := Dest.Position;
  Err := '';
  // thử cách đã chạy được trước, rồi lần lượt: WinINet theo cấu hình proxy của máy · WinINet đi thẳng · curl.exe của Windows
  for k := 0 to 2 do
  begin
    w := (GNetWay + k) mod 3;
    if k > 0 then
    begin
      // bỏ phần đã ghi dở của lần thử trước
      Dest.Size := p0;
      Dest.Position := p0;
    end;
    case w of
      0: Result := WinInetGet(Url, Dest, False, e);
      1: Result := WinInetGet(Url, Dest, True, e);
    else
      Result := CurlGet(Url, Dest, e);
    end;
    if Result then
    begin
      GNetWay := w;
      Err := '';
      Exit;
    end;
    if Err = '' then
      Err := e
    else if Pos(e, Err) = 0 then
      Err := Err + ' · ' + e;
    // máy chủ đã trả lời (HTTP 4xx/5xx) – đổi cách tải cũng vậy
    if Copy(e, 1, 5) = 'HTTP ' then
    begin
      Err := e;
      Exit;
    end;
  end;
  Dest.Size := p0;
  Dest.Position := p0;
end;
{$ELSE}
function HttpGet(const Url: string; Dest: TStream; out Err: string): Boolean;
var
  c: TFPHTTPClient;
begin
  Result := False;
  Err := '';
  c := TFPHTTPClient.Create(nil);
  try
    c.AllowRedirect := True;
    c.IOTimeout := 30000;
    c.AddHeader('User-Agent', AppName + '/' + AppVersion);
    c.AddHeader('Accept', 'application/vnd.github+json, application/octet-stream, */*');
    try
      c.HTTPMethod('GET', Url, Dest, [200]);
      Result := True;
    except
      on E: Exception do
        Err := E.Message;
    end;
  finally
    c.Free;
  end;
end;
{$ENDIF}

function ParseRelease(const Json: string): TUpdInfo;
var
  js: TJSONData;
  o, a: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  nm: string;
begin
  Result := Default(TUpdInfo);
  try
    js := GetJSON(Json, False); // giữ nguyên byte UTF-8 (bản dòng lệnh Linux không có trình đổi mã Unicode)
  except
    on E: Exception do
    begin
      Result.Error := E.Message;
      Exit;
    end;
  end;
  try
    if not (js is TJSONObject) then
    begin
      Result.Error := 'JSON';
      Exit;
    end;
    o := TJSONObject(js);
    Result.Tag := o.Get('tag_name', '');
    Result.Version := Result.Tag;
    if (Result.Version <> '') and (Result.Version[1] in ['v', 'V']) then
      Delete(Result.Version, 1, 1);
    Result.Notes := o.Get('body', '');
    Result.Published := Copy(o.Get('published_at', ''), 1, 10);
    Result.PageUrl := o.Get('html_url', UpdPageUrl);
    if o.Find('assets', arr) then
      for i := 0 to arr.Count - 1 do
        if arr[i] is TJSONObject then
        begin
          a := TJSONObject(arr[i]);
          nm := a.Get('name', '');
          if SameText(nm, UpdWinAsset) then
            Result.ZipUrl := a.Get('browser_download_url', '')
          else if SameText(nm, UpdWinAsset + '.sha256') then
            Result.ShaUrl := a.Get('browser_download_url', '')
          else if SameText(nm, UpdLinuxAsset) then
            Result.TarUrl := a.Get('browser_download_url', '')
          else if SameText(nm, UpdLinuxAsset + '.sha256') then
            Result.TarShaUrl := a.Get('browser_download_url', '')
          else if (Pos('tfolderaudit_', LowerCase(nm)) = 1) and (Pos('_amd64.deb.sha256', LowerCase(nm)) > 0) then
            Result.DebShaUrl := a.Get('browser_download_url', '')
          else if (Pos('tfolderaudit_', LowerCase(nm)) = 1) and SameText(ExtractFileExt(nm), '.deb') then
          begin
            Result.DebUrl := a.Get('browser_download_url', '');
            Result.DebName := nm;
          end;
        end;
    Result.Ok := Result.Version <> '';
    if not Result.Ok then
      Result.Error := 'tag_name';
  finally
    js.Free;
  end;
end;

function FetchFrom(const Url: string): TUpdInfo;
var
  ms: TStringStream;
  err: string;
begin
  ms := TStringStream.Create('');
  try
    if not HttpGet(Url, ms, err) then
    begin
      Result := Default(TUpdInfo);
      Result.Error := err;
      Result.NoRelease := Pos('404', err) > 0;
    end
    else
      Result := ParseRelease(ms.DataString);
    Result.Source := Url;
  finally
    ms.Free;
  end;
end;

function FetchLatest: TUpdInfo;
var
  i: Integer;
  r: TUpdInfo;
  all404: Boolean;
begin
  Result := Default(TUpdInfo);
  all404 := True;
  for i := Low(UpdSources) to High(UpdSources) do
  begin
    r := FetchFrom(UpdSources[i]);
    if r.Ok then
      Exit(r);
    all404 := all404 and r.NoRelease;
    if Result.Error = '' then
      Result := r;   // giữ lỗi của nguồn chính để báo
  end;
  Result.NoRelease := all404;
end;

{ đường dẫn thật của exe đang chạy (Linux: /proc/self/exe – mở qua symlink /usr/bin/tfolderaudit vẫn ra /opt/…) }
function SelfExePath: string;
begin
  Result := ExpandFileName(ArgStr(0));
  {$IFDEF LINUX}
  Result := fpReadLink('/proc/self/exe');
  if Result = '' then
    Result := ExpandFileName(ArgStr(0));
  // sau khi thay file: "/…/tFolderAudit (deleted)" hoặc "/…/tFolderAudit.old"
  if Copy(Result, Length(Result) - 9, 10) = ' (deleted)' then
    SetLength(Result, Length(Result) - 10);
  if Pos('.old', LowerCase(ExtractFileExt(Result))) = 1 then
    Result := ChangeFileExt(Result, '');
  {$ENDIF}
end;

function ExeDirPath: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(SelfExePath));
end;

function CanWriteDirQuick(const Dir: string): Boolean;
var
  h: THandle;
begin
  h := FileCreate(Dir + '.tfa-write-test');
  Result := h <> THandle(-1);
  if Result then
  begin
    FileClose(h);
    SysUtils.DeleteFile(Dir + '.tfa-write-test');
  end;
end;

function HasPkexec: Boolean;
begin
  Result := FileExists('/usr/bin/pkexec') or FileExists('/bin/pkexec');
end;

function HasApt: Boolean;
begin
  Result := FileExists('/usr/bin/apt-get') or FileExists('/usr/bin/dpkg');
end;

function UpdModeOf(const Info: TUpdInfo): TUpdMode;
begin
  Result := umNone;
  {$IFDEF WINDOWS}
  if (Info.ZipUrl <> '') and (Info.ShaUrl <> '') then
    Result := umZip;
  {$ENDIF}
  {$IFDEF LINUX}
  if FileExists('/.dockerenv') or (GetEnvironmentVariable('TFA_SERVER') <> '') then
    Exit;
  // cài từ .deb: exe ở /opt/tfolderaudit (gói quản lý) – cập nhật qua apt
  if Pos('/opt/tfolderaudit/', ExeDirPath) = 1 then
  begin
    if (Info.DebUrl <> '') and (Info.DebShaUrl <> '') and HasPkexec and HasApt then
      Result := umDeb;
    Exit;
  end;
  if (Info.TarUrl <> '') and (Info.TarShaUrl <> '') and (FileExists('/bin/tar') or FileExists('/usr/bin/tar')) and
    CanWriteDirQuick(ExeDirPath) then
    Result := umTar;
  {$ENDIF}
end;

function UpdCanInstall(const Info: TUpdInfo): Boolean;
begin
  Result := UpdModeOf(Info) <> umNone;
end;

function UpdHowText(const Info: TUpdInfo): string;
begin
  case UpdModeOf(Info) of
    umZip: Result := _('Tải gói từ GitHub, kiểm tra mã SHA-256 rồi thay file cạnh tFolderAudit.exe. ') +
      _('Cài đặt & hồ sơ giữ nguyên.');
    umTar: Result := Format(_('Tải gói Linux từ GitHub, kiểm tra mã SHA-256 rồi thay file trong %s. Cài đặt & hồ sơ giữ nguyên.'),
      [ExcludeTrailingPathDelimiter(ExeDirPath)]);
    umDeb: Result := _('Tải gói .deb từ GitHub, kiểm tra mã SHA-256 rồi cài bằng apt – hệ thống sẽ hỏi mật khẩu quản trị.');
  else
    {$IFDEF LINUX}
    if Pos('/opt/tfolderaudit/', ExeDirPath) = 1 then
      Result := Format(_('Bản cài từ gói .deb – tải gói mới ở trang tải rồi chạy: sudo apt install ./%s'),
        [IfThen(Info.DebName <> '', Info.DebName, 'tfolderaudit_<' + _('bản') + '>_amd64.deb')])
    else if not CanWriteDirQuick(ExeDirPath) then
      Result := Format(_('Không ghi được vào %s – mở trang tải để lấy gói mới, hoặc chép tFolderAudit sang thư mục có quyền ghi.'),
        [ExcludeTrailingPathDelimiter(ExeDirPath)])
    else
    {$ENDIF}
      Result := _('Bản này không tự cài được – mở trang tải để lấy gói mới (máy chủ / NAS: cập nhật gói hoặc image).');
  end;
end;

{ xoá *.old, *.old1… (bản cũ sau khi cập nhật) trong một thư mục }
procedure CleanDir(const D: string);
var
  sr: TSearchRec;
begin
  if FindFirst(D + '*.old*', faAnyFile, sr) = 0 then
  try
    repeat
      if ((sr.Attr and faDirectory) = 0) and (Pos('.old', LowerCase(ExtractFileExt(sr.Name))) = 1) then
      begin
        FileSetAttr(D + sr.Name, 0);
        SysUtils.DeleteFile(D + sr.Name);
      end;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

procedure CleanupOldFiles;
var
  sr: TSearchRec;
  d: string;
begin
  d := ExeDirPath;
  CleanDir(d);
  // thư mục con của gói (curl\, guide\…)
  if FindFirst(d + '*', faDirectory, sr) = 0 then
  try
    repeat
      if ((sr.Attr and faDirectory) <> 0) and (sr.Name <> '.') and (sr.Name <> '..') then
        CleanDir(d + sr.Name + PathDelim);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

{ thư mục tạm chỉ cho lần cập nhật này }
function TempDir: string;
begin
  // tên riêng cho mỗi lần (PID + thời điểm) – không dùng thư mục cố định trong /tmp dùng chung
  Result := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'tFolderAudit-update-' + IntToStr(GetProcessID) + '-' +
    IntToStr(GetTickCount64) + PathDelim;
end;

{ tạo thư mục tạm mới – thư mục đã có sẵn (có thể của người khác) thì từ chối }
function MakeFreshDir(const D: string): Boolean;
begin
  {$IFDEF UNIX}
  Result := fpMkdir(ExcludeTrailingPathDelimiter(D), &700) = 0;
  {$ELSE}
  Result := (not DirectoryExists(D)) and CreateDir(ExcludeTrailingPathDelimiter(D));
  {$ENDIF}
end;

procedure WipeDir(const D: string);
var
  sr: TSearchRec;
begin
  if not DirectoryExists(D) then
    Exit;
  if FindFirst(D + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
      begin
        WipeDir(D + sr.Name + PathDelim);
        RemoveDir(D + sr.Name);
      end
      else
        SysUtils.DeleteFile(D + sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

{$IFNDEF WINDOWS}
{ chép file, giữ quyền (bit chạy được của exe) }
function CopyKeepMode(const Src, Dst: string): Boolean;
var
  a, b: TFileStream;
  st: Stat;
begin
  Result := False;
  try
    a := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
    try
      b := TFileStream.Create(Dst, fmCreate);
      try
        b.CopyFrom(a, 0);
      finally
        b.Free;
      end;
    finally
      a.Free;
    end;
    if fpStat(Src, st) = 0 then
      fpChmod(Dst, st.st_mode and &7777);
    Result := True;
  except
    Result := False;
  end;
end;
{$ENDIF}

{ đổi tên / dời, ghi đè đích nếu có }
function MoveReplace(const Src, Dst: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := MoveFileExW(PWideChar(UnicodeString(Src)), PWideChar(UnicodeString(Dst)),
    MOVEFILE_COPY_ALLOWED or MOVEFILE_REPLACE_EXISTING);
  {$ELSE}
  Result := SysUtils.RenameFile(Src, Dst);
  if not Result and FileExists(Src) then
    Result := CopyKeepMode(Src, Dst) and SysUtils.DeleteFile(Src);   // khác ổ / phân vùng (VD /tmp → ~/.local)
  {$ENDIF}
end;

function LastErr: string;
begin
  {$IFDEF WINDOWS}
  Result := SysErrorMessage(GetLastError);
  {$ELSE}
  Result := SysErrorMessage(GetLastOSError);
  {$ENDIF}
end;

{ xoá được thì xoá (bỏ thuộc tính chỉ đọc trước) }
function KillFile(const F: string): Boolean;
begin
  if not FileExists(F) then
    Exit(True);
  FileSetAttr(F, 0);
  Result := SysUtils.DeleteFile(F);
end;

{ exe là bắt buộc; tài liệu, curl… thì không }
function IsEssential(const Rel: string): Boolean;
begin
  Result := (Pos(PathDelim, Rel) = 0) and SameText(ExtractFileExt(Rel), '.exe');
end;

{ thay một file: dst cũ → .old (hoặc .old1… nếu .old đang bị khoá), chép file mới; lỗi → trả lại bản cũ }
function ReplaceOne(const Src, Dst: string; out Err: string): Boolean;
var
  bak: string;
  n: Integer;
begin
  Err := '';
  bak := '';
  if FileExists(Dst) then
  begin
    bak := Dst + '.old';
    n := 0;
    while not KillFile(bak) and (n < 9) do
    begin
      Inc(n);
      bak := Dst + '.old' + IntToStr(n);
    end;
    FileSetAttr(Dst, 0);
    if not MoveReplace(Dst, bak) then
    begin
      Err := LastErr;
      Exit(False);
    end;
  end;
  Result := MoveReplace(Src, Dst);
  if not Result then
  begin
    Err := LastErr;
    if bak <> '' then
      MoveReplace(bak, Dst);
  end;
end;

{ có ghi được vào thư mục không (tạo rồi xoá một file thử) }
function CanWriteDir(const Dir: string; out Err: string): Boolean;
var
  f: string;
  h: THandle;
begin
  f := Dir + '.tfa-write-test';
  h := FileCreate(f);
  Result := h <> THandle(-1);
  if Result then
  begin
    FileClose(h);
    SysUtils.DeleteFile(f);
    Err := '';
  end
  else
    Err := LastErr;
end;

{ liệt kê file (đường dẫn tương đối) trong thư mục và thư mục con }
procedure ListFilesRec(const Base, Rel: string; L: TStrings);
var
  sr: TSearchRec;
begin
  if FindFirst(Base + Rel + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
        ListFilesRec(Base, Rel + sr.Name + PathDelim, L)
      else
        L.Add(Rel + sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

{ tải Url vào Dest, so SHA-256 với file .sha256 công bố kèm Release }
function FetchVerified(const Url, ShaUrl, Dest: string; out Err: string): Boolean;
var
  want: string;
  fs: TFileStream;
  shaText: TStringStream;
begin
  Result := False;
  shaText := TStringStream.Create('');
  try
    if not HttpGet(ShaUrl, shaText, Err) then
    begin
      Err := 'SHA-256: ' + Err;
      Exit;
    end;
    want := LowerCase(Trim(shaText.DataString));
    if Pos(' ', want) > 0 then
      want := Copy(want, 1, Pos(' ', want) - 1); // định dạng "hash  tên-file"
  finally
    shaText.Free;
  end;
  if Length(want) <> 64 then
  begin
    Err := _('File .sha256 không hợp lệ');
    Exit;
  end;
  fs := TFileStream.Create(Dest, fmCreate);
  try
    if not HttpGet(Url, fs, Err) then
      Exit;
  finally
    fs.Free;
  end;
  if LowerCase(Sha256File(Dest)) <> want then
  begin
    Err := _('SHA-256 không khớp – gói tải về bị hỏng hoặc bị sửa, đã huỷ cập nhật.');
    Exit;
  end;
  Err := '';
  Result := True;
end;

{ Linux .deb: cài bằng pkexec apt-get install (hệ thống hiện hộp mật khẩu quản trị) }
function InstallDeb(const Deb: string): string;
var
  outs: string;
  code: Integer;
begin
  Result := '';
  {$IFDEF UNIX}
  fpChmod(Deb, &644);
  fpChmod(ExtractFileDir(Deb), &755);
  {$ENDIF}
  code := -1;
  try
    if FileExists('/usr/bin/apt-get') then
      RunCommandInDir('/', '/usr/bin/pkexec', ['/usr/bin/apt-get', 'install', '-y', '--allow-downgrades', Deb], outs, code, [poNoConsole])
    else
      RunCommandInDir('/', '/usr/bin/pkexec', ['/usr/bin/dpkg', '-i', Deb], outs, code, [poNoConsole]);
  except
    on E: Exception do
      Exit(E.Message);
  end;
  if code = 0 then
    Exit('');
  if code in [126, 127] then
    Result := _('Chưa cài: bạn đã huỷ hộp mật khẩu quản trị (hoặc tài khoản không có quyền sudo).')
  else
    Result := Format(_('apt báo lỗi (mã %d): %s'), [code, Trim(Copy(outs, Max(1, Length(outs) - 400), 400))]);
  Result := Result + ' ' + Format(_('Cài tay: sudo apt install %s'), [Deb]);
end;

function DownloadAndInstall(const Info: TUpdInfo): string;
var
  tmp, pkg, dir, xdir, src, dst, err, exeName, outs: string;
  uz: TUnZipper;
  files, done: TStringList;
  i, code: Integer;
  mode: TUpdMode;
begin
  Result := '';
  mode := UpdModeOf(Info);
  if mode = umNone then
    Exit(UpdHowText(Info));
  dir := ExeDirPath;
  tmp := TempDir;
  if not MakeFreshDir(tmp) then
    Exit(Format(_('Không tạo được thư mục tạm: %s'), [tmp]));
  // ---- Linux .deb: tải, kiểm tra, cài bằng apt ----
  if mode = umDeb then
  begin
    pkg := tmp + Info.DebName;
    if not FetchVerified(Info.DebUrl, Info.DebShaUrl, pkg, err) then
      Exit(err);
    Result := InstallDeb(pkg);
    if Result = '' then
    begin
      WipeDir(tmp);
      RemoveDir(tmp);
    end;
    Exit;
  end;
  // ---- gói nén: Windows .zip · Linux .tar.gz ----
  if mode = umZip then
  begin
    pkg := tmp + UpdWinAsset;
    if not FetchVerified(Info.ZipUrl, Info.ShaUrl, pkg, err) then
      Exit(err);
  end
  else
  begin
    pkg := tmp + UpdLinuxAsset;
    if not FetchVerified(Info.TarUrl, Info.TarShaUrl, pkg, err) then
      Exit(err);
  end;
  ForceDirectories(tmp + 'x');
  if mode = umZip then
  begin
    uz := TUnZipper.Create;
    try
      uz.FileName := pkg;
      uz.OutputPath := tmp + 'x';
      try
        uz.UnZipAllFiles;
      except
        on E: Exception do
          Exit(_('Giải nén: ') + E.Message);
      end;
    finally
      uz.Free;
    end;
  end
  else
  begin
    code := -1;
    try
      RunCommandInDir(tmp, IfThen(FileExists('/bin/tar'), '/bin/tar', '/usr/bin/tar'), ['--no-same-owner', '-xzf', pkg, '-C', tmp + 'x'], outs, code,
        [poNoConsole]);
    except
      on E: Exception do
        outs := E.Message;
    end;
    if code <> 0 then
      Exit(_('Giải nén: ') + Trim(outs));
  end;
  xdir := tmp + 'x' + PathDelim;
  // gói Linux có thư mục gốc tFolderAudit-linux-x86_64/
  if DirectoryExists(xdir + 'tFolderAudit-linux-x86_64') then
    xdir := xdir + 'tFolderAudit-linux-x86_64' + PathDelim;
  exeName := ExtractFileName(SelfExePath);
  // 4) thay mọi file trong gói (cả thư mục con curl\, guide\…); giữ nguyên cấu hình portable cạnh exe.
  //    File đang chạy: đổi tên thành *.old (Windows cho phép; Linux đổi tên được file đang chạy) rồi chép file mới.
  //    Chỉ exe là bắt buộc – file tài liệu đang mở / bị khoá thì bỏ qua, không làm hỏng cả lần cập nhật.
  files := TStringList.Create;
  done := TStringList.Create;
  try
    ListFilesRec(xdir, '', files);
    if files.IndexOf(exeName) < 0 then
      Exit(_('Gói cập nhật không có ') + exeName);
    // thử quyền ghi trước khi đụng file nào
    if not CanWriteDir(dir, err) then
      Exit(Format(_('Không ghi được vào %s: %s – chạy tFolderAudit bằng quyền quản trị (chuột phải › Run as administrator) hoặc chép thư mục sang nơi có quyền ghi.'), [dir, err]));
    for i := 0 to files.Count - 1 do
    begin
      src := xdir + files[i];
      dst := dir + files[i];
      ForceDirectories(ExtractFileDir(dst));
      if not ReplaceOne(src, dst, err) then
      begin
        if IsEssential(files[i]) then
        begin
          if SameText(ExtractFileName(files[i]), 'tFolderAudit-cli.exe') then
            err := err + ' – ' + _('tFolderAudit-cli.exe có thể đang chạy (lịch quét trong Task Scheduler, trợ lý AI…): đợi chạy xong hoặc đóng rồi thử lại.');
          Result := Format(_('Không thay được %s: %s'), [files[i], err]);
          Break;
        end;
        Continue;   // tài liệu đang mở: giữ bản cũ
      end;
      done.Add(files[i]);
    end;
    // lỗi giữa chừng → trả lại các file đã thay
    if Result <> '' then
      for i := 0 to done.Count - 1 do
      begin
        dst := dir + done[i];
        if FileExists(dst + '.old') then
        begin
          SysUtils.DeleteFile(dst);
          MoveReplace(dst + '.old', dst);
        end;
      end;
  finally
    done.Free;
    files.Free;
  end;
  WipeDir(tmp);
  RemoveDir(tmp);
end;

function RestartApp: Boolean;
begin
  {$IFDEF WINDOWS}
  // ArgStr(0): ParamStr của FPC làm hỏng đường dẫn có dấu tiếng Việt
  Result := ShellExecuteW(0, 'open', PWideChar(UnicodeString(ArgStr(0))), nil,
    PWideChar(UnicodeString(ExtractFilePath(ArgStr(0)))), SW_SHOWNORMAL) > 32;
  {$ELSE}
  Result := RelaunchSelf;   // tfa_sys: qua tFolderAudit.sh nếu có, bỏ đuôi " (deleted)" / ".old" của exe cũ
  {$ENDIF}
end;

end.
