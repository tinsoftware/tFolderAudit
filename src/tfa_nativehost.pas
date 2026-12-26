{ tFolderAudit – chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tkit_browser).
  Trình duyệt chạy tFolderAudit-cli với tham số chrome-extension://… (Firefox: <tệp khai báo> tkit@tinsoftware.net)
  → NativeHostRun. Lệnh tfa.* CHỈ mở bản giao diện với tham số có sẵn (skill tkit-link mục 5) – không quét, không đọc tệp ở đây.
  Hợp đồng: PROTOCOL.md (repo tinsoftware/tKit-extension) · quy tắc chung: skill tkit-link mục 7d. Không LCL. }
unit tfa_nativehost;

{$mode objfpc}{$H+}

interface

const
  { trang tfa.open nhận – quét thư mục rồi mở thẳng thẻ (`"<đường dẫn>" --page …`, skill tkit-link mục 5) }
  TFA_OPEN_PAGES: array[0..8] of string = ('tree', 'perm', 'files', 'types', 'ages', 'dup', 'security', 'volume', 'disk');
  { trang mở thẳng không cần quét (`--page …` không đường dẫn) – dùng cho tkit.open & DIRECT_PAGES của bản giao diện }
  TFA_DIRECT_PAGES: array[0..8] of string = ('access', 'growth', 'tempaccess', 'migrate', 'canary', 'review', 'openfiles',
    'permfix', 'copy');
  { trang của tfa.downloads: "dọn thư mục Tải về" = xem file lớn nhất trước (xoá / Thùng rác ngay trong danh sách) }
  TFA_DOWNLOADS_PAGE = 'files';

{ chạy vòng phục vụ tới khi trình duyệt đóng cổng nối }
procedure NativeHostRun;

{ "file:///C:/Th%C6%B0%20m%E1%BB%A5c" → "C:\Thư mục" · "file://srv/share/a" → "\\srv\share\a" (Win = True);
  Win = False: "file:///home/u/a%20b" → "/home/u/a b". Không phải URL file → '' }
function FileUrlToPath(const Url: string; Win: Boolean): string;
{ chữ extension gửi (đường dẫn Windows / UNC / URL file, có thể kèm ngoặc kép) → đường dẫn của máy này ('' = không phải đường dẫn) }
function ValueToPath(const V: string): string;
{ thư mục Tải về của người dùng (Windows: FOLDERID_Downloads · Linux: XDG_DOWNLOAD_DIR · ~/Downloads) }
function DownloadsDir: string;
{ tên trang (đã dịch) }
function TfaPageLabel(const Id: string): string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Classes, SysUtils, StrUtils, fpjson, tkit_link, tkit_browser, tfa_brand, tfa_i18n, tfa_profiles, tfa_kitlink, tfa_license,
  tfa_snapshot, tfa_fmt;

{$IFDEF WINDOWS}
const
  FOLDERID_Downloads: TGUID = '{374DE290-123F-4565-9164-39C4925E467B}';
  CREATE_BREAKAWAY_FROM_JOB_ = $01000000;

function SHGetKnownFolderPath(const rfid: TGUID; dwFlags: DWORD; hToken: THandle; out ppszPath: PWideChar): HRESULT;
  stdcall; external 'shell32.dll';
procedure CoTaskMemFree(pv: Pointer); stdcall; external 'ole32.dll';
function AllowSetForegroundWindow_(dwProcessId: DWORD): BOOL; stdcall; external 'user32.dll' name 'AllowSetForegroundWindow';
{$ENDIF}

{ ---------------------------------------------------------------- tiện ích }

{ chữ theo ngôn ngữ extension gửi (vi / en), không thì theo cài đặt app }
procedure UseLang;
var
  st: TAppSettings;
  l: string;
begin
  l := KitNativeLang;
  if (l <> 'vi') and (l <> 'en') then
  begin
    st := TAppSettings.Create;
    try
      st.Load;
      l := st.Lang;
    finally
      st.Free;
    end;
    if l = '' then
      l := 'auto';
  end;
  I18nInit(l);
end;

function TfaPageLabel(const Id: string): string;
begin
  case Id of
    'tree': Result := _('Cây thư mục');
    'perm': Result := _('Ma trận quyền');
    'files': Result := _('File lớn nhất');
    'types': Result := _('Theo loại file');
    'ages': Result := _('Theo tuổi file');
    'dup': Result := _('Trùng lặp');
    'security': Result := _('Dấu hiệu bất thường');
    'volume': Result := _('Tổng quan ổ đĩa');
    'disk': Result := _('Sức khoẻ ổ đĩa');
    'access': Result := _('Kiểm tra truy cập');
    'growth': Result := _('Tăng trưởng gần đây');
    'tempaccess': Result := _('Quyền tạm thời');
    'migrate': Result := _('Chuyển máy chủ file');
    'canary': Result := _('Bẫy mã độc tống tiền');
    'review': Result := _('Rà soát quyền định kỳ');
    'openfiles': Result := _('File đang mở');
    'permfix': Result := _('Sao lưu & sửa quyền');
    'copy': Result := _('Sao chép & di chuyển');
  else
    Result := Id;
  end;
end;

function HexVal(C: Char): Integer;
begin
  case C of
    '0'..'9': Result := Ord(C) - Ord('0');
    'a'..'f': Result := Ord(C) - Ord('a') + 10;
    'A'..'F': Result := Ord(C) - Ord('A') + 10;
  else
    Result := -1;
  end;
end;

{ %XX → byte (UTF-8 giữ nguyên dạng byte); "+" không đổi (URL file) }
function PercentDecode(const S: string): string;
var
  i, h, l: Integer;
begin
  Result := '';
  i := 1;
  while i <= Length(S) do
  begin
    if (S[i] = '%') and (i + 2 <= Length(S)) then
    begin
      h := HexVal(S[i + 1]);
      l := HexVal(S[i + 2]);
      if (h >= 0) and (l >= 0) then
      begin
        Result := Result + Chr(h * 16 + l);
        Inc(i, 3);
        Continue;
      end;
    end;
    Result := Result + S[i];
    Inc(i);
  end;
end;

function FileUrlToPath(const Url: string; Win: Boolean): string;
var
  s, host: string;
  p: Integer;
begin
  Result := '';
  s := Trim(Url);
  if not AnsiStartsText('file:', s) then
    Exit;
  Delete(s, 1, 5);
  p := Pos('#', s);
  if p > 0 then
    s := Copy(s, 1, p - 1);
  p := Pos('?', s);
  if p > 0 then
    s := Copy(s, 1, p - 1);
  if Copy(s, 1, 2) = '//' then
  begin
    Delete(s, 1, 2);
    p := Pos('/', s);
    if p = 0 then
    begin
      host := s;
      s := '/';
    end
    else
    begin
      host := Copy(s, 1, p - 1);
      s := Copy(s, p, MaxInt);
    end;
    if (host <> '') and not SameText(host, 'localhost') then
      s := '//' + host + s;   // file://máy/chia sẻ/… = đường dẫn UNC
  end;
  s := PercentDecode(s);
  // "/C:/…" hoặc "/C|/…" (kiểu cũ) → "C:/…"
  if (Length(s) >= 3) and (s[1] = '/') and (s[2] in ['A'..'Z', 'a'..'z']) and (s[3] in [':', '|']) then
  begin
    Delete(s, 1, 1);
    s[2] := ':';
  end;
  if Win then
  begin
    s := StringReplace(s, '/', '\', [rfReplaceAll]);
    if (Length(s) = 2) and (s[2] = ':') then
      s := s + '\';
  end;
  Result := s;
end;

function ValueToPath(const V: string): string;
var
  s: string;
begin
  Result := '';
  s := Trim(V);
  // chữ chọn trên trang hay có ngoặc kép / ngoặc nhọn quanh đường dẫn
  while (Length(s) >= 2) and (((s[1] = '"') and (s[Length(s)] = '"')) or ((s[1] = '''') and (s[Length(s)] = '''')) or
    ((s[1] = '<') and (s[Length(s)] = '>'))) do
    s := Trim(Copy(s, 2, Length(s) - 2));
  if s = '' then
    Exit;
  if AnsiStartsText('file:', s) then
    Exit(FileUrlToPath(s, {$IFDEF WINDOWS}True{$ELSE}False{$ENDIF}));
  if Pos('://', s) > 0 then
    Exit;   // http(s)://… – không phải đường dẫn trên máy
  {$IFDEF WINDOWS}
  if (Length(s) = 2) and (s[2] = ':') then
    s := s + '\';   // "E:" = thư mục hiện hành của ổ E – phải là gốc ổ "E:\"
  if (Length(s) >= 3) and (s[2] = ':') then
    s := StringReplace(s, '/', '\', [rfReplaceAll]);
  {$ENDIF}
  Result := s;
end;

function HomeDir: string;
begin
  {$IFDEF WINDOWS}
  Result := GetEnvironmentVariable('USERPROFILE');
  {$ELSE}
  Result := GetEnvironmentVariable('HOME');
  {$ENDIF}
  Result := ExcludeTrailingPathDelimiter(Result);
end;

{$IFNDEF WINDOWS}
{ XDG_DOWNLOAD_DIR="$HOME/Tải về" trong ~/.config/user-dirs.dirs }
function XdgDownloadDir: string;
var
  sl: TStringList;
  f, s, cfg: string;
  i, p: Integer;
begin
  Result := GetEnvironmentVariable('XDG_DOWNLOAD_DIR');
  if Result <> '' then
    Exit;
  cfg := GetEnvironmentVariable('XDG_CONFIG_HOME');
  if cfg = '' then
    cfg := HomeDir + '/.config';
  f := IncludeTrailingPathDelimiter(cfg) + 'user-dirs.dirs';
  if not FileExists(f) then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(f);
    except
      Exit;
    end;
    for i := 0 to sl.Count - 1 do
    begin
      s := Trim(sl[i]);
      if not AnsiStartsStr('XDG_DOWNLOAD_DIR=', s) then
        Continue;
      Delete(s, 1, Length('XDG_DOWNLOAD_DIR='));
      s := Trim(s);
      if (s <> '') and (s[1] = '"') then
      begin
        Delete(s, 1, 1);
        p := Pos('"', s);
        if p > 0 then
          s := Copy(s, 1, p - 1);
      end;
      s := StringReplace(s, '$HOME', HomeDir, []);
      Result := ExcludeTrailingPathDelimiter(s);
    end;
  finally
    sl.Free;
  end;
end;
{$ENDIF}

function DownloadsDir: string;
{$IFDEF WINDOWS}
var
  p: PWideChar;
{$ENDIF}
begin
  Result := '';
  {$IFDEF WINDOWS}
  // thư mục Tải về thật (người dùng có thể đã chuyển sang ổ D: qua Properties › Location)
  p := nil;
  try
    if Succeeded(SHGetKnownFolderPath(FOLDERID_Downloads, 0, 0, p)) and (p <> nil) then
      Result := UTF8Encode(UnicodeString(p));
  except
    Result := '';
  end;
  if p <> nil then
    CoTaskMemFree(p);
  if (Result = '') or not DirectoryExists(Result) then
    Result := HomeDir + '\Downloads';
  {$ELSE}
  Result := XdgDownloadDir;
  // XDG trỏ về chính thư mục home (đã tắt thư mục riêng) → quét cả home quá nặng, dùng ~/Downloads nếu có
  if (Result = '') or (Result = HomeDir) or not DirectoryExists(Result) then
    Result := HomeDir + '/Downloads';
  {$ENDIF}
end;

{ mở bản giao diện tFolderAudit với tham số (đã KitQuote) }
function LaunchGui(const Args: array of string; out ErrCode, ErrMsg: string): Boolean;
var
  f: TKitFound;
  {$IFDEF WINDOWS}
  cmd, a: string;
  wc, wd: UnicodeString;
  si: TStartupInfoW;
  pi: TProcessInformation;
  {$ENDIF}
begin
  Result := False;
  f := KitFind('tfa');
  {$IFDEF TFA_CONSOLE}
  // bản dòng lệnh không mở được thẻ giao diện – thiếu tFolderAudit.exe bên cạnh thì báo
  if f.Ok and SameText(ExpandFileName(f.Path), ExpandFileName(ParamStr(0))) then
    f.Ok := False;
  {$ENDIF}
  if not f.Ok then
  begin
    ErrCode := 'not_found';
    ErrMsg := _('Không thấy bản giao diện tFolderAudit trên máy này (tFolderAudit.exe cạnh tFolderAudit-cli.exe).');
    Exit;
  end;
  {$IFDEF WINDOWS}
  // trình duyệt có thể chạy chương trình nhận trong một Job – tạo tiến trình tách khỏi Job để cửa sổ tFA không bị đóng theo khi
  // cổng nối đóng; Job không cho tách (CreateProcess lỗi) → dự phòng KitLaunch (ShellExecute)
  cmd := KitQuote(f.Path);
  for a in Args do
    cmd := cmd + ' ' + a;
  wc := UnicodeString(cmd);
  wd := UnicodeString(ExtractFileDir(f.Path));
  FillChar(si, SizeOf(si), 0);
  si.cb := SizeOf(si);
  si.dwFlags := STARTF_USESHOWWINDOW;
  si.wShowWindow := SW_SHOWNORMAL;
  FillChar(pi, SizeOf(pi), 0);
  AllowSetForegroundWindow_(DWORD(-1));   // ASFW_ANY: cho cửa sổ tFA lên trước
  if CreateProcessW(nil, PWideChar(wc), nil, nil, False, CREATE_BREAKAWAY_FROM_JOB_ or CREATE_NEW_PROCESS_GROUP, nil,
    PWideChar(wd), si, pi) then
  begin
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    Exit(True);
  end;
  {$ENDIF}
  Result := KitLaunch(f, Args);
  if not Result then
  begin
    ErrCode := 'internal';
    ErrMsg := _('Không mở được tFolderAudit.');
  end;
end;

{ ---------------------------------------------------------------- lệnh }

{ mở tFolderAudit quét Dir rồi vào thẻ Page; thêm các dòng chung vào kết quả }
function OpenIn(const Dir, Page, Title: string; out ErrCode, ErrMsg: string): TJSONObject;
begin
  Result := nil;
  if not LaunchGui([KitQuote(Dir), '--page', Page], ErrCode, ErrMsg) then
    Exit;
  Result := KitResult(Title, _('Đã mở trong tFolderAudit'), 'ok');
  KitResultRow(Result, _('Thư mục'), Dir);
  KitResultRow(Result, _('Trang'), TfaPageLabel(Page));
  KitResultText(Result, _('tFolderAudit quét thư mục rồi mở thẳng trang này – thư mục đã quét thì chỉ chuyển tới, không quét lại. Mọi thao tác xoá / dọn làm trong cửa sổ tFolderAudit.'));
end;

function DoOpen(P: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
var
  v, path, page: string;
begin
  Result := nil;
  v := P.Get('value', '');
  path := ValueToPath(v);
  if path = '' then
  begin
    ErrCode := 'bad_params';
    if Trim(v) = '' then
      ErrMsg := _('Chưa có đường dẫn thư mục.')
    else
      ErrMsg := Format(_('"%s" không phải đường dẫn thư mục (C:\…, \\máy\chia sẻ\… hoặc file:///…).'), [Trim(v)]);
    Exit;
  end;
  page := LowerCase(Trim(P.Get('page', '')));
  if page = '' then
    page := 'tree';
  if not AnsiMatchStr(page, TFA_OPEN_PAGES) then
  begin
    ErrCode := 'bad_params';
    ErrMsg := 'page: ' + page;
    Exit;
  end;
  // link tới một file → mở thư mục chứa file đó
  if not DirectoryExists(path) and FileExists(path) then
    path := ExtractFileDir(path);
  if not DirectoryExists(path) then
  begin
    ErrCode := 'not_found';
    ErrMsg := Format(_('Không thấy thư mục %s (đã xoá, ổ / máy chủ chưa kết nối hoặc không có quyền).'), [path]);
    Exit;
  end;
  Result := OpenIn(path, page, 'tFolderAudit – ' + ExtractFileName(ExcludeTrailingPathDelimiter(path)), ErrCode, ErrMsg);
end;

function DoDownloads(out ErrCode, ErrMsg: string): TJSONData;
var
  d: string;
  r: TJSONObject;
begin
  Result := nil;
  d := DownloadsDir;
  if not DirectoryExists(d) then
  begin
    ErrCode := 'not_found';
    ErrMsg := Format(_('Không thấy thư mục Tải về (%s).'), [d]);
    Exit;
  end;
  r := OpenIn(d, TFA_DOWNLOADS_PAGE, _('Dọn thư mục Tải về'), ErrCode, ErrMsg);
  if r = nil then
    Exit;
  KitResultButton(r, TfaPageLabel('ages'), 'tfa.open', TJSONObject.Create(['value', d, 'page', 'ages']));
  KitResultButton(r, TfaPageLabel('dup'), 'tfa.open', TJSONObject.Create(['value', d, 'page', 'dup']));
  Result := r;
end;

{ popup: lần quét gần nhất (đường dẫn vừa quét + giờ của ảnh chụp lịch sử – chỉ đọc tên tệp, không mở) }
function DoStatus: TJSONData;
var
  lines: TJSONArray;
  st: TAppSettings;
  last, txt: string;
  snaps: TStringList;
  t: TDateTime;
begin
  lines := TJSONArray.Create;
  last := '';
  st := TAppSettings.Create;
  try
    st.Load;
    if st.Recent.Count > 0 then
      last := st.Recent[0]
    else
      last := st.LastPath;
  finally
    st.Free;
  end;
  if last <> '' then
  begin
    t := 0;
    snaps := ListSnapshots(last);
    try
      if snaps.Count > 0 then
        t := SnapshotTime(snaps[0]);
    finally
      snaps.Free;
    end;
    if t > 0 then
      txt := Format(_('Lần quét gần nhất: %s · %s'), [last, FmtDate(t)])
    else
      txt := Format(_('Thư mục vừa mở: %s'), [last]);
    lines.Add(TJSONObject.Create(['icon', 'folder-search', 'level', 'info', 'text', txt]));
  end
  else
    lines.Add(TJSONObject.Create(['icon', 'folder-search', 'level', 'info', 'text', _('Chưa quét thư mục nào.')]));
  Result := TJSONObject.Create(['lines', lines, 'badge', '']);
end;

procedure Hello(H: TJSONObject);
var
  pg, ac: TJSONArray;
  i: Integer;
  st: TAppSettings;
  latest: string;
begin
  UseLang;
  pg := TJSONArray.Create;
  for i := 0 to High(TFA_DIRECT_PAGES) do
    pg.Add(TJSONObject.Create(['id', TFA_DIRECT_PAGES[i], 'label', TfaPageLabel(TFA_DIRECT_PAGES[i])]));
  H.Add('pages', pg);
  ac := TJSONArray.Create;
  ac.Add(KitAction('tfa.open', _('Mở trong tFolderAudit'), 'folder-search', 'selection,link,page', 'path', 'action'));
  ac.Add(KitAction('tfa.downloads', _('Dọn thư mục Tải về'), 'download', 'popup', 'any', 'action'));
  H.Add('actions', ac);
  H.Add('pro', ProState in [psTrial, psLicensed]);
  st := TAppSettings.Create;
  try
    st.Load;
    latest := st.VStr('upd.latest', '');
  finally
    st.Free;
  end;
  H.Add('update', IfThen(KitCompareVersions(latest, AppVersion) > 0, latest, ''));
  H.Add('page', 'https://tinsoftware.net/app/tfolderaudit');
end;

function Handler(const Method: string; Params: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
begin
  UseLang;
  ErrCode := '';
  ErrMsg := '';
  if Method = 'tfa.open' then
    Result := DoOpen(Params, ErrCode, ErrMsg)
  else if Method = 'tfa.downloads' then
    Result := DoDownloads(ErrCode, ErrMsg)
  else if Method = 'tkit.status' then
    Result := DoStatus
  else
  begin
    Result := nil;
    ErrCode := 'unknown_method';
  end;
end;

procedure NativeHostRun;
begin
  UseLang;
  KitLinkInit;   // nối dịch / ghi danh – tkit.open & tfa.* cần KitFind('tfa')
  KitNativeHostRun('tfa', AppVersion, TFA_CAPS, TFA_DIRECT_PAGES, @Hello, @Handler);
end;

end.
