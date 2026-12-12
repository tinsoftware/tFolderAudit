{ tFolderAudit – kiểm tra & cài bản mới.
  - Kiểm tra: hỏi lần lượt 3 nguồn (nguồn trước lỗi / chưa có bản phát hành thì hỏi nguồn sau), chỉ gửi User-Agent,
    không gửi gì về máy / dữ liệu quét. Tự kiểm tra khi mở app, cách nhau ≥ 6 giờ, tắt được.
      1. GitHub tinsoftware/tFolderAudit-releases (public – chỉ chứa bản phát hành, không có mã nguồn)
      2. GitHub tinsoftware/tFolderAudit (repo mã nguồn – có thể để private)
      3. https://tinsoftware.net/tFolderAudit-update.json (Worker tinsoftware.net; cùng dạng JSON với GitHub)
  - Cài (bản Windows portable): tải tFolderAudit-win64.zip + tFolderAudit-win64.zip.sha256, so SHA-256,
    giải nén, đổi tên exe đang chạy thành *.old (Windows cho phép), chép file mới vào, chạy lại app.
    Lần mở sau tự xoá *.old. Lỗi giữa chừng → trả lại file cũ.
  - Bản máy chủ / NAS / Docker: chỉ báo có bản mới (cập nhật bằng gói / image mới). }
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
    NoRelease: Boolean; // không nguồn nào có bản phát hành (HTTP 404)
    Source: string;     // nguồn đã trả lời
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

implementation

uses
  Math, fpjson, jsonparser, zipper, tfa_sha256, tfa_brand, tfa_i18n, tfa_sys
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
function HttpGet(const Url: string; Dest: TStream; out Err: string): Boolean;
var
  hNet, hUrl: HINTERNET;
  buf: array[0..65535] of Byte;
  got, code, len, idx: DWORD;
  ua, hdr: UnicodeString;
begin
  Result := False;
  Err := '';
  ua := UnicodeString(AppName + '/' + AppVersion);
  hNet := InternetOpenW(PWideChar(ua), INTERNET_OPEN_TYPE_PRECONFIG, nil, nil, 0);
  if hNet = nil then
  begin
    Err := SysErrorMessage(GetLastError);
    Exit;
  end;
  try
    hdr := 'Accept: application/vnd.github+json, application/octet-stream, */*'#13#10;
    hUrl := InternetOpenUrlW(hNet, PWideChar(UnicodeString(Url)), PWideChar(hdr), Length(hdr),
      INTERNET_FLAG_RELOAD or INTERNET_FLAG_NO_CACHE_WRITE or INTERNET_FLAG_NO_UI or INTERNET_FLAG_NO_COOKIES, 0);
    if hUrl = nil then
    begin
      Err := SysErrorMessage(GetLastError);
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
          Err := SysErrorMessage(GetLastError);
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
            Result.ShaUrl := a.Get('browser_download_url', '');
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

function ExeDirPath: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
end;

procedure CleanupOldFiles;
var
  sr: TSearchRec;
  d: string;
begin
  d := ExeDirPath;
  if FindFirst(d + '*.old', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        SysUtils.DeleteFile(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

{ thư mục tạm chỉ cho lần cập nhật này }
function TempDir: string;
begin
  Result := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'tFolderAudit-update' + PathDelim;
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

function DownloadAndInstall(const Info: TUpdInfo): string;
var
  tmp, zipFile, want, got, dir, src, dst, err: string;
  fs: TFileStream;
  shaText: TStringStream;
  uz: TUnZipper;
  files, done: TStringList;
  sr: TSearchRec;
  i: Integer;
begin
  Result := '';
  if (Info.ZipUrl = '') or (Info.ShaUrl = '') then
    Exit(Format(_('Bản phát hành thiếu %s hoặc file .sha256'), [UpdWinAsset]));
  dir := ExeDirPath;
  tmp := TempDir;
  WipeDir(tmp);
  ForceDirectories(tmp);
  zipFile := tmp + UpdWinAsset;
  // 1) mã băm công bố kèm Release
  shaText := TStringStream.Create('');
  try
    if not HttpGet(Info.ShaUrl, shaText, err) then
      Exit('SHA-256: ' + err);
    want := LowerCase(Trim(shaText.DataString));
    if Pos(' ', want) > 0 then
      want := Copy(want, 1, Pos(' ', want) - 1); // định dạng "hash  tên-file"
  finally
    shaText.Free;
  end;
  if Length(want) <> 64 then
    Exit(_('File .sha256 không hợp lệ'));
  // 2) gói zip
  fs := TFileStream.Create(zipFile, fmCreate);
  try
    if not HttpGet(Info.ZipUrl, fs, err) then
      Exit(err);
  finally
    fs.Free;
  end;
  got := Sha256File(zipFile);
  if got <> want then
    Exit(_('SHA-256 không khớp – gói tải về bị hỏng hoặc bị sửa, đã huỷ cập nhật.'));
  // 3) giải nén
  ForceDirectories(tmp + 'x');
  uz := TUnZipper.Create;
  try
    uz.FileName := zipFile;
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
  // 4) chỉ thay các file nằm ở gốc gói (exe, tài liệu…); giữ nguyên cấu hình portable cạnh exe
  files := TStringList.Create;
  done := TStringList.Create;
  try
    if FindFirst(tmp + 'x' + PathDelim + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Attr and faDirectory) = 0 then
          files.Add(sr.Name);
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
    if files.IndexOf(ExtractFileName(ParamStr(0))) < 0 then
      Exit(_('Gói cập nhật không có ') + ExtractFileName(ParamStr(0)));
    for i := 0 to files.Count - 1 do
    begin
      src := tmp + 'x' + PathDelim + files[i];
      dst := dir + files[i];
      if FileExists(dst) then
      begin
        SysUtils.DeleteFile(dst + '.old');
        if not SysUtils.RenameFile(dst, dst + '.old') then
        begin
          Result := Format(_('Không ghi được vào %s (thư mục chỉ đọc hoặc file đang mở).'), [dir]);
          Break;
        end;
      end;
      {$IFDEF WINDOWS}
      if not MoveFileExW(PWideChar(UnicodeString(src)), PWideChar(UnicodeString(dst)),
        MOVEFILE_COPY_ALLOWED or MOVEFILE_REPLACE_EXISTING) then
      {$ELSE}
      if not SysUtils.RenameFile(src, dst) then
      {$ENDIF}
      begin
        if FileExists(dst + '.old') then
          SysUtils.RenameFile(dst + '.old', dst);
        Result := _('Không chép được ') + files[i];
        Break;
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
          SysUtils.RenameFile(dst + '.old', dst);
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
  Result := ShellExecuteW(0, 'open', PWideChar(UnicodeString(ParamStr(0))), nil,
    PWideChar(UnicodeString(ExtractFilePath(ParamStr(0)))), SW_SHOWNORMAL) > 32;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

end.
