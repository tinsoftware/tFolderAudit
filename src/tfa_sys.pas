{ tFolderAudit – hàm hệ điều hành: quyền quản trị (Admin), ổ đĩa, xoá vào Thùng rác, mở Explorer / CMD …
  Windows dùng Win32 API (chạy từ Windows 7 / Server 2008 R2 trở lên); macOS / Linux có phần thay thế tối thiểu. }
unit tfa_sys;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils
  {$IFDEF WINDOWS}, Windows, ShellApi{$ENDIF}
  {$IFDEF UNIX}, BaseUnix, Unix{$ENDIF};

type
  TDriveInfo = record
    Path: string;      // "C:\"
    Lbl: string;       // nhãn ổ
    Kind: string;      // Cục bộ / Mạng / USB / CD
    Total, Free: Int64;
  end;
  TDriveInfoArray = array of TDriveInfo;

function IsElevated: Boolean;
function EnableBackupPrivilege: Boolean;
{ SeSecurityPrivilege – đọc SACL (Auditing); chỉ bật được khi chạy quyền quản trị }
function EnableSecurityPrivilege: Boolean;
{ bật một quyền của tiến trình theo tên (VD SeTakeOwnershipPrivilege, SeRestorePrivilege) – chỉ Windows }
function EnablePrivilegeNamed(const Name: string): Boolean;
function RelaunchAsAdmin(const Params: string): Boolean;
function RelaunchSelf: Boolean;
function ListDrives: TDriveInfoArray;
function GetDiskSpace(const Path: string; out Total, Free: Int64): Boolean;
{ kích thước cụm (cluster / block) và tên hệ thống file của ổ chứa Path (VD 4096, 'NTFS') }
function GetVolumeFsInfo(const Path: string; out Cluster: Int64; out FsName: string): Boolean;
function PathRoot(const Path: string): string;
{ menu chuột phải Explorer: tfa_xmenu }
function IsNetworkPath(const Path: string): Boolean;
function MachineName: string;
function CurrentUserName: string;
function OSDescription: string;
function LongPath(const Path: string): UnicodeString;

{ Xoá: ToRecycle = True → Thùng rác (ổ mạng không có Thùng rác, Windows sẽ hỏi xoá vĩnh viễn;
  Linux: Thùng rác freedesktop – không chuyển được thì trả False, không xoá) }
function DeletePaths(const Paths: TStrings; ToRecycle: Boolean; OwnerWnd: THandle): Boolean;
function PathExists(const Path: string): Boolean;

procedure ShellOpen(const Path: string);
procedure RevealInExplorer(const Path: string);
{ chuỗi nằm trong '…' của PowerShell: nhân đôi ' và cả ‘ ’ ‚ ‛ (PowerShell cũng coi là nháy đơn) }
function PsEsc(const S: string): string;
procedure OpenConsoleAt(const Dir: string; PowerShell: Boolean);
procedure ShowProperties(const Path: string; OwnerWnd: THandle);
function ExeDir: string;
{ Tham số dòng lệnh dạng UTF-8 (Windows: đọc Unicode – ParamStr của FPC đổi chữ có dấu thành "?") }
function ArgCount: Integer;
function ArgStr(I: Integer): string;
{ Đường dẫn tuyệt đối (giải ".", "..", đường dẫn tương đối) – Windows dùng GetFullPathNameW, giữ chữ có dấu }
function FullPathUtf8(const P: string): string;

implementation


uses
  tfa_i18n{$IFDEF WINDOWS}, Registry{$ENDIF};

function PsEsc(const S: string): string;
var
  q: string;
begin
  Result := S;
  for q in ['''', #$E2#$80#$98, #$E2#$80#$99, #$E2#$80#$9A, #$E2#$80#$9B] do  {noi18n}
    Result := StringReplace(Result, q, q + q, [rfReplaceAll]);
end;

function ExeDir: string;
begin
  Result := ExtractFilePath(ArgStr(0));
end;

function PathRoot(const Path: string): string;
var
  p, n: Integer;
begin
  Result := ExtractFileDrive(Path);
  if Result = '' then
  begin
    {$IFDEF UNIX}
    Result := '/';
    {$ENDIF}
    Exit;
  end;
  if Copy(Path, 1, 2) = '\\' then
  begin
    // \\server\share\
    n := 0;
    for p := 3 to Length(Path) do
      if Path[p] = '\' then
      begin
        Inc(n);
        if n = 2 then
          Exit(Copy(Path, 1, p));
      end;
    Result := IncludeTrailingPathDelimiter(Path);
  end
  else
    Result := IncludeTrailingPathDelimiter(Result);
end;

function IsNetworkPath(const Path: string): Boolean;
{$IFDEF WINDOWS}
var
  r: UnicodeString;
{$ENDIF}
begin
  Result := Copy(Path, 1, 2) = '\\';
  {$IFDEF WINDOWS}
  if not Result then
  begin
    r := UnicodeString(PathRoot(Path));
    Result := GetDriveTypeW(PWideChar(r)) = DRIVE_REMOTE;
  end;
  {$ENDIF}
end;

function LongPath(const Path: string): UnicodeString;
begin
  Result := UnicodeString(Path);
  {$IFDEF WINDOWS}
  if Copy(Result, 1, 4) = '\\?\' then
    Exit;
  if Copy(Result, 1, 2) = '\\' then
    Result := '\\?\UNC\' + Copy(Result, 3, MaxInt)
  else if (Length(Result) >= 2) and (Result[2] = ':') then
    Result := '\\?\' + Result;
  {$ENDIF}
end;

function PathExists(const Path: string): Boolean;
begin
  Result := FileExists(Path) or DirectoryExists(Path);
end;

{$IFDEF WINDOWS}

type
  TOKEN_ELEVATION = record
    TokenIsElevated: DWORD;
  end;

const
  TokenElevation = 20;

function IsElevated: Boolean;
var
  tok: THandle;
  el: TOKEN_ELEVATION;
  len: DWORD;
begin
  Result := False;
  if not OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, tok) then
    Exit;
  try
    len := 0;
    if GetTokenInformation(tok, TTokenInformationClass(TokenElevation), @el, SizeOf(el), len) then
      Result := el.TokenIsElevated <> 0;
  finally
    CloseHandle(tok);
  end;
end;

function EnablePriv(const Name: UnicodeString): Boolean;
var
  tok: THandle;
  tp, prev: TOKEN_PRIVILEGES;
  luid: TLargeInteger;
  ret: DWORD;
begin
  Result := False;
  if not OpenProcessToken(GetCurrentProcess, TOKEN_ADJUST_PRIVILEGES or TOKEN_QUERY, tok) then
    Exit;
  try
    if not LookupPrivilegeValueW(nil, PWideChar(Name), luid) then
      Exit;
    tp.PrivilegeCount := 1;
    tp.Privileges[0].Luid := luid;
    tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
    ret := 0;
    Result := AdjustTokenPrivileges(tok, False, tp, SizeOf(prev), prev, ret) and (GetLastError = ERROR_SUCCESS);
  finally
    CloseHandle(tok);
  end;
end;

function EnableSecurityPrivilege: Boolean;
begin
  Result := EnablePriv('SeSecurityPrivilege');
end;

function EnablePrivilegeNamed(const Name: string): Boolean;
begin
  Result := EnablePriv(UnicodeString(Name));
end;

function EnableBackupPrivilege: Boolean;
var
  tok: THandle;
  tp, prev: TOKEN_PRIVILEGES;
  luid: TLargeInteger;
  ret: DWORD;
begin
  Result := False;
  if not OpenProcessToken(GetCurrentProcess, TOKEN_ADJUST_PRIVILEGES or TOKEN_QUERY, tok) then
    Exit;
  try
    if not LookupPrivilegeValueW(nil, 'SeBackupPrivilege', luid) then
      Exit;
    tp.PrivilegeCount := 1;
    tp.Privileges[0].Luid := luid;
    tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
    ret := 0;
    Result := AdjustTokenPrivileges(tok, False, tp, SizeOf(prev), prev, ret) and (GetLastError = ERROR_SUCCESS);
  finally
    CloseHandle(tok);
  end;
end;

function RelaunchAsAdmin(const Params: string): Boolean;
var
  exe, par: UnicodeString;
begin
  exe := UnicodeString(ParamStr(0));
  par := UnicodeString(Params);
  Result := ShellExecuteW(0, 'runas', PWideChar(exe), PWideChar(par), nil, SW_SHOWNORMAL) > 32;
end;

function RelaunchSelf: Boolean;
var
  exe: UnicodeString;
begin
  exe := UnicodeString(ParamStr(0));
  Result := ShellExecuteW(0, 'open', PWideChar(exe), nil, nil, SW_SHOWNORMAL) > 32;
end;

function GetDiskSpace(const Path: string; out Total, Free: Int64): Boolean;
var
  r: UnicodeString;
  avail, tot, fr: QWord;
begin
  Total := 0;
  Free := 0;
  r := UnicodeString(PathRoot(Path));
  Result := GetDiskFreeSpaceExW(PWideChar(r), @avail, @tot, @fr);
  if Result then
  begin
    Total := tot;
    Free := fr;
  end;
end;

function GetVolumeFsInfo(const Path: string; out Cluster: Int64; out FsName: string): Boolean;
var
  r: UnicodeString;
  spc, bps, fc, tc, serial, maxLen, flags: DWORD;
  fsBuf: array[0..63] of WideChar;
begin
  Cluster := 0;
  FsName := '';
  r := UnicodeString(PathRoot(Path));
  if (r <> '') and (r[Length(r)] <> '\') then
    r := r + '\';
  Result := GetDiskFreeSpaceW(PWideChar(r), spc, bps, fc, tc);
  if Result then
    Cluster := Int64(spc) * bps;
  FillChar(fsBuf, SizeOf(fsBuf), 0);
  if GetVolumeInformationW(PWideChar(r), nil, 0, @serial, maxLen, flags, @fsBuf[0], Length(fsBuf)) then
    FsName := string(UnicodeString(PWideChar(@fsBuf[0])));
end;

function ListDrives: TDriveInfoArray;
var
  mask: DWORD;
  c: Char;
  root: UnicodeString;
  t: UINT;
  lbl: array[0..MAX_PATH] of WideChar;
  serial, maxlen, fsflags: DWORD;
  n: Integer;
  oldMode: UINT;
begin
  Result := nil;
  oldMode := SetErrorMode(SEM_FAILCRITICALERRORS);
  try
    mask := GetLogicalDrives;
    for c := 'A' to 'Z' do
      if (mask and (1 shl (Ord(c) - Ord('A')))) <> 0 then
      begin
        root := UnicodeString(c + ':\');
        t := GetDriveTypeW(PWideChar(root));
        if t in [DRIVE_UNKNOWN, DRIVE_NO_ROOT_DIR] then
          Continue;
        n := Length(Result);
        SetLength(Result, n + 1);
        Result[n].Path := string(root);
        case t of
          DRIVE_REMOVABLE: Result[n].Kind := _('USB / thẻ nhớ');
          DRIVE_FIXED: Result[n].Kind := _('Ổ cục bộ');
          DRIVE_REMOTE: Result[n].Kind := _('Ổ mạng');
          DRIVE_CDROM: Result[n].Kind := 'CD / DVD';
          DRIVE_RAMDISK: Result[n].Kind := 'RAM disk';
        else
          Result[n].Kind := '';
        end;
        FillChar(lbl, SizeOf(lbl), 0);
        if (t <> DRIVE_CDROM) and GetVolumeInformationW(PWideChar(root), lbl, MAX_PATH, @serial, maxlen, fsflags, nil, 0) then
          Result[n].Lbl := string(UnicodeString(PWideChar(@lbl[0])));
        if t <> DRIVE_CDROM then
          GetDiskSpace(string(root), Result[n].Total, Result[n].Free);
      end;
  finally
    SetErrorMode(oldMode);
  end;
end;

function MachineName: string;
var
  buf: array[0..255] of WideChar;
  n: DWORD;
begin
  n := Length(buf);
  if GetComputerNameW(buf, n) then
    Result := string(UnicodeString(PWideChar(@buf[0])))
  else
    Result := '';
end;

function CurrentUserName: string;
var
  buf: array[0..255] of WideChar;
  n: DWORD;
begin
  n := Length(buf);
  if GetUserNameW(buf, n) then
    Result := string(UnicodeString(PWideChar(@buf[0])))
  else
    Result := '';
end;

type
  TOSVersionInfoExW2 = record
    dwOSVersionInfoSize, dwMajorVersion, dwMinorVersion, dwBuildNumber, dwPlatformId: DWORD;
    szCSDVersion: array[0..127] of WideChar;
    wServicePackMajor, wServicePackMinor, wSuiteMask: Word;
    wProductType, wReserved: Byte;
  end;
  TRtlGetVersion = function(var info: TOSVersionInfoExW2): LongInt; stdcall;

function OSDescription: string;
var
  info: TOSVersionInfoExW2;
  f: TRtlGetVersion;
  isServer: Boolean;
begin
  Result := 'Windows';
  FillChar(info, SizeOf(info), 0);
  info.dwOSVersionInfoSize := SizeOf(info);
  Pointer(f) := GetProcAddress(GetModuleHandle('ntdll.dll'), 'RtlGetVersion');
  if (f = nil) or (f(info) <> 0) then
    Exit;
  isServer := info.wProductType <> 1; // VER_NT_WORKSTATION = 1
  if isServer then
  begin
    if info.dwBuildNumber >= 26100 then Result := 'Windows Server 2025'
    else if info.dwBuildNumber >= 20348 then Result := 'Windows Server 2022'
    else if info.dwBuildNumber >= 17763 then Result := 'Windows Server 2019'
    else if info.dwBuildNumber >= 14393 then Result := 'Windows Server 2016'
    else if (info.dwMajorVersion = 6) and (info.dwMinorVersion = 3) then Result := 'Windows Server 2012 R2'
    else if (info.dwMajorVersion = 6) and (info.dwMinorVersion = 2) then Result := 'Windows Server 2012'
    else Result := Format('Windows Server %d.%d', [info.dwMajorVersion, info.dwMinorVersion]);
  end
  else
  begin
    if (info.dwMajorVersion = 10) and (info.dwBuildNumber >= 22000) then Result := 'Windows 11'
    else if info.dwMajorVersion = 10 then Result := 'Windows 10'
    else if (info.dwMajorVersion = 6) and (info.dwMinorVersion = 3) then Result := 'Windows 8.1'
    else if (info.dwMajorVersion = 6) and (info.dwMinorVersion = 2) then Result := 'Windows 8'
    else if (info.dwMajorVersion = 6) and (info.dwMinorVersion = 1) then Result := 'Windows 7'
    else Result := Format('Windows %d.%d', [info.dwMajorVersion, info.dwMinorVersion]);
  end;
  Result := Result + Format(' (build %d)', [info.dwBuildNumber]);
end;

const
  FOF_WANTNUKEWARNING = $4000;

function DeletePaths(const Paths: TStrings; ToRecycle: Boolean; OwnerWnd: THandle): Boolean;
var
  op: TSHFileOpStructW;
  list: UnicodeString;
  i: Integer;
begin
  Result := False;
  if (Paths = nil) or (Paths.Count = 0) then
    Exit;
  list := '';
  for i := 0 to Paths.Count - 1 do
    list := list + UnicodeString(ExcludeTrailingPathDelimiter(Paths[i])) + #0;
  list := list + #0;
  FillChar(op, SizeOf(op), 0);
  op.Wnd := OwnerWnd;
  op.wFunc := FO_DELETE;
  op.pFrom := PWideChar(list);
  op.fFlags := FOF_NOCONFIRMATION;
  if ToRecycle then
    op.fFlags := op.fFlags or FOF_ALLOWUNDO or FOF_WANTNUKEWARNING;
  Result := (SHFileOperationW(@op) = 0) and not op.fAnyOperationsAborted;
end;

procedure ShellOpen(const Path: string);
var
  p: UnicodeString;
begin
  p := UnicodeString(Path);
  ShellExecuteW(0, 'open', PWideChar(p), nil, nil, SW_SHOWNORMAL);
end;

procedure RevealInExplorer(const Path: string);
var
  par: UnicodeString;
begin
  par := UnicodeString('/select,"' + ExcludeTrailingPathDelimiter(Path) + '"');
  ShellExecuteW(0, 'open', 'explorer.exe', PWideChar(par), nil, SW_SHOWNORMAL);
end;

procedure OpenConsoleAt(const Dir: string; PowerShell: Boolean);
var
  d, par: UnicodeString;
begin
  d := UnicodeString(ExcludeTrailingPathDelimiter(Dir));
  if Length(d) = 2 then
    d := d + '\';
  if PowerShell then
  begin
    par := '-NoExit -Command Set-Location -LiteralPath ''' + UnicodeString(PsEsc(string(d))) + '''';
    ShellExecuteW(0, 'open', 'powershell.exe', PWideChar(par), PWideChar(d), SW_SHOWNORMAL);
  end
  else
  begin
    // pushd hỗ trợ cả đường dẫn mạng \\server\share (tự gán ổ tạm)
    par := '/K pushd "' + d + '"';
    ShellExecuteW(0, 'open', 'cmd.exe', PWideChar(par), nil, SW_SHOWNORMAL);
  end;
end;

procedure ShowProperties(const Path: string; OwnerWnd: THandle);
var
  sei: TShellExecuteInfoW;
  p: UnicodeString;
begin
  p := UnicodeString(Path);
  FillChar(sei, SizeOf(sei), 0);
  sei.cbSize := SizeOf(sei);
  sei.fMask := SEE_MASK_INVOKEIDLIST;
  sei.Wnd := OwnerWnd;
  sei.lpVerb := 'properties';
  sei.lpFile := PWideChar(p);
  sei.nShow := SW_SHOWNORMAL;
  ShellExecuteExW(@sei);
end;

{$ELSE}

function IsElevated: Boolean;
begin
  {$IFDEF UNIX}
  Result := fpGetEUid = 0;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function EnableBackupPrivilege: Boolean;
begin
  Result := IsElevated;
end;

function EnableSecurityPrivilege: Boolean;
begin
  Result := False;
end;

function EnablePrivilegeNamed(const Name: string): Boolean;
begin
  Result := False;
end;

function RelaunchAsAdmin(const Params: string): Boolean;
begin
  Result := False;
end;

function RelaunchSelf: Boolean;
{$IFDEF UNIX}
var
  exe, q: string;
{$ENDIF}
begin
  {$IFDEF UNIX}
  // ParamStr(0) có thể chỉ là tên file (mở từ trình quản lý file) → lấy đường dẫn thật; chạy qua tFolderAudit.sh (cạnh exe)
  // nếu có. setsid + chờ 1 giây: tách khỏi tiến trình cũ, mở sau khi cửa sổ cũ đã đóng.
  exe := fpReadLink('/proc/self/exe');
  if exe = '' then
    exe := ExpandFileName(ParamStr(0));
  // vừa tự cập nhật: exe cũ đã bị thay / đổi tên → "/…/tFolderAudit (deleted)" hoặc "/…/tFolderAudit.old"
  if Copy(exe, Length(exe) - 9, 10) = ' (deleted)' then
    SetLength(exe, Length(exe) - 10);
  if Pos('.old', LowerCase(ExtractFileExt(exe))) = 1 then
    exe := ChangeFileExt(exe, '');
  if FileExists(ExtractFilePath(exe) + 'tFolderAudit.sh') then
    exe := ExtractFilePath(exe) + 'tFolderAudit.sh';
  q := '''' + StringReplace(exe, '''', '''\''''', [rfReplaceAll]) + '''';
  if FileExists('/usr/bin/setsid') or FileExists('/bin/setsid') then
    Result := fpSystem('setsid sh -c ''sleep 1; exec "$0"'' ' + q + ' >/dev/null 2>&1 </dev/null &') <> -1
  else
    Result := fpSystem('(sleep 1; exec ' + q + ') >/dev/null 2>&1 </dev/null &') <> -1;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function GetDiskSpace(const Path: string; out Total, Free: Int64): Boolean;
{$IFDEF UNIX}
var
  st: TStatFs;
{$ENDIF}
begin
  Total := 0;
  Free := 0;
  Result := False;
  {$IFDEF UNIX}
  if fpStatFS(PChar(Path), @st) = 0 then
  begin
    Total := Int64(st.blocks) * st.bsize;
    Free := Int64(st.bavail) * st.bsize;
    Result := True;
  end;
  {$ENDIF}
end;

function GetVolumeFsInfo(const Path: string; out Cluster: Int64; out FsName: string): Boolean;
{$IFDEF UNIX}
var
  st: TStatFs;
{$ENDIF}
begin
  Cluster := 0;
  FsName := '';
  Result := False;
  {$IFDEF UNIX}
  if fpStatFS(PChar(Path), @st) = 0 then
  begin
    Cluster := st.bsize;
    {$IFDEF DARWIN}
    FsName := StrPas(PChar(@st.fstypename[0]));   // macOS: tên hệ tệp dạng chữ (apfs, smbfs, nfs…)
    {$ELSE}
    case st.fstype of
      $EF53: FsName := 'ext4';
      $58465342: FsName := 'XFS';
      $9123683E: FsName := 'Btrfs';
      $2FC12FC1: FsName := 'ZFS';
      $6969: FsName := 'NFS';
      $FF534D42, $FE534D42: FsName := 'SMB';
      $01021994: FsName := 'tmpfs';
      $794C7630: FsName := 'overlay';
    end;
    {$ENDIF}
    Result := True;
  end;
  {$ENDIF}
end;

function ListDrives: TDriveInfoArray;
begin
  SetLength(Result, 1);
  Result[0].Path := '/';
  Result[0].Kind := _('Ổ hệ thống');
  Result[0].Lbl := '';
  GetDiskSpace('/', Result[0].Total, Result[0].Free);
end;

function MachineName: string;
begin
  {$IFDEF UNIX}
  Result := GetHostName;
  {$ELSE}
  Result := '';
  {$ENDIF}
end;

function CurrentUserName: string;
begin
  Result := GetEnvironmentVariable('USER');
end;

function OSDescription: string;
begin
  {$IFDEF DARWIN}
  Result := 'macOS';
  {$ELSE}
  Result := 'Linux';
  {$ENDIF}
end;

function DeleteTree(const Path: string): Boolean;
var
  sr: TSearchRec;
  p: string;
  {$IFDEF UNIX}
  st: Stat;
  {$ENDIF}
begin
  {$IFDEF UNIX}
  // liên kết tượng trưng (kể cả trỏ tới thư mục) / file: chỉ xoá chính nó – KHÔNG đi vào thư mục đích của liên kết
  if fpLStat(PChar(ExcludeTrailingPathDelimiter(Path)), st) = 0 then
    if fpS_ISLNK(st.st_mode) or not fpS_ISDIR(st.st_mode) then
      Exit(DeleteFile(ExcludeTrailingPathDelimiter(Path)));
  {$ENDIF}
  if FileExists(Path) and not DirectoryExists(Path) then
    Exit(DeleteFile(Path));
  p := IncludeTrailingPathDelimiter(Path);
  if FindFirst(p + '*', faAnyFile or faDirectory or faSymLink, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        DeleteTree(p + sr.Name)
      else
        DeleteFile(p + sr.Name);
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
  Result := RemoveDir(Path);
end;

{$IFDEF UNIX}
{ ---- Thùng rác chuẩn freedesktop (Trash spec 1.0): files/<tên> + info/<tên>.trashinfo ----
  Trước đây "Xoá vào Thùng rác" trên Linux xoá VĨNH VIỄN (cả xử lý bản trùng bậc 3, Sao chép › bản thừa, Sắp xếp › Thùng rác).
  Không chuyển được (ổ chỉ đọc, không tạo được Thùng rác của ổ) → báo lỗi, KHÔNG xoá. }

function TrashUrlEnc(const S: string): string;
const
  HEX = '0123456789ABCDEF';
var
  i: Integer;
  c: Char;
begin
  Result := '';
  for i := 1 to Length(S) do
  begin
    c := S[i];
    if c in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~', '/'] then
      Result := Result + c
    else
      Result := Result + '%' + HEX[Ord(c) shr 4 + 1] + HEX[Ord(c) and 15 + 1];
  end;
end;

{ thư mục Thùng rác dùng được (đã có files/ + info/, là thư mục thật – không phải liên kết) }
function TrashUsable(const Dir: string; Create: Boolean): Boolean;
var
  st: Stat;
begin
  if Create and (fpLStat(PChar(ExcludeTrailingPathDelimiter(Dir)), st) <> 0) then
  begin
    ForceDirectories(ExtractFileDir(ExcludeTrailingPathDelimiter(Dir)));
    fpMkdir(PChar(ExcludeTrailingPathDelimiter(Dir)), &700);
  end;
  Result := (fpLStat(PChar(ExcludeTrailingPathDelimiter(Dir)), st) = 0) and fpS_ISDIR(st.st_mode) and
    not fpS_ISLNK(st.st_mode);
  if not Result then
    Exit;
  if Create then
  begin
    fpMkdir(PChar(Dir + 'files'), &700);
    fpMkdir(PChar(Dir + 'info'), &700);
  end;
  Result := DirectoryExists(Dir + 'files') and DirectoryExists(Dir + 'info');
end;

function TrashOne(const Path: string): Boolean;
var
  p, home, trash, top, par, name, base, ext, rel, info, txt: string;
  st, st2: Stat;
  fd: cint;
  i: Integer;
begin
  Result := False;
  p := ExcludeTrailingPathDelimiter(ExpandFileName(Path));
  if (p = '') or (p = '/') or (fpLStat(PChar(p), st) <> 0) then
    Exit;
  home := GetEnvironmentVariable('XDG_DATA_HOME');
  if home = '' then
    home := IncludeTrailingPathDelimiter(GetEnvironmentVariable('HOME')) + '.local/share';
  trash := IncludeTrailingPathDelimiter(home) + 'Trash' + PathDelim;
  rel := p;
  ForceDirectories(home);
  if (fpStat(PChar(home), st2) = 0) and (st2.st_dev = st.st_dev) then
  begin
    if not TrashUsable(trash, True) then
      Exit;
  end
  else
  begin
    // khác ổ với thư mục nhà: Thùng rác của ổ ($topdir/.Trash/$uid hoặc $topdir/.Trash-$uid), đường dẫn tương đối với $topdir
    top := p;
    repeat
      par := ExtractFileDir(top);
      if (par = top) or (fpStat(PChar(par), st2) <> 0) or (st2.st_dev <> st.st_dev) then
        Break;
      top := par;
    until par = '/';
    top := IncludeTrailingPathDelimiter(top);
    trash := '';
    if (fpLStat(PChar(top + '.Trash'), st2) = 0) and fpS_ISDIR(st2.st_mode) and not fpS_ISLNK(st2.st_mode) and
      ((st2.st_mode and &1000) <> 0) and TrashUsable(top + '.Trash' + PathDelim + IntToStr(fpGetUID) + PathDelim, True) then
      trash := top + '.Trash' + PathDelim + IntToStr(fpGetUID) + PathDelim
    else if TrashUsable(top + '.Trash-' + IntToStr(fpGetUID) + PathDelim, True) then
      trash := top + '.Trash-' + IntToStr(fpGetUID) + PathDelim;
    if trash = '' then
      Exit;
    rel := Copy(p, Length(top) + 1, MaxInt);
  end;
  // giữ chỗ tên trong info/ bằng O_EXCL (không ghi đè mục đã có trong Thùng rác)
  name := ExtractFileName(p);
  ext := ExtractFileExt(name);
  base := Copy(name, 1, Length(name) - Length(ext));
  if base = '' then
  begin
    base := name;
    ext := '';
  end;
  fd := -1;
  for i := 1 to 10000 do
  begin
    if i > 1 then
      name := base + '.' + IntToStr(i) + ext;
    info := trash + 'info' + PathDelim + name + '.trashinfo';
    fd := fpOpen(PChar(info), O_WRONLY or O_CREAT or O_EXCL, &600);
    if (fd >= 0) or (fpGetErrno <> ESysEEXIST) then
      Break;
  end;
  if fd < 0 then
    Exit;
  txt := '[Trash Info]' + #10 + 'Path=' + TrashUrlEnc(rel) + #10 +
    'DeletionDate=' + FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now) + #10;
  i := fpWrite(fd, txt[1], Length(txt));
  fpClose(fd);
  if (i = Length(txt)) and (fpRename(PChar(p), PChar(trash + 'files' + PathDelim + name)) = 0) then
    Exit(True);
  DeleteFile(info);
end;
{$ENDIF}

function DeletePaths(const Paths: TStrings; ToRecycle: Boolean; OwnerWnd: THandle): Boolean;
var
  i: Integer;
begin
  Result := True;
  for i := 0 to Paths.Count - 1 do
    {$IFDEF UNIX}
    if ToRecycle then
    begin
      if not TrashOne(Paths[i]) then
        Result := False;
    end
    else
    {$ENDIF}
    if not DeleteTree(Paths[i]) then
      Result := False;
end;

procedure ShellOpen(const Path: string);
begin
  {$IFDEF DARWIN}
  fpSystem('open "' + Path + '"');
  {$ELSE}
  fpSystem('xdg-open "' + Path + '" >/dev/null 2>&1 &');
  {$ENDIF}
end;

procedure RevealInExplorer(const Path: string);
begin
  {$IFDEF DARWIN}
  fpSystem('open -R "' + Path + '"');
  {$ELSE}
  ShellOpen(ExtractFileDir(Path));
  {$ENDIF}
end;

procedure OpenConsoleAt(const Dir: string; PowerShell: Boolean);
begin
  {$IFDEF DARWIN}
  fpSystem('open -a Terminal "' + Dir + '"');
  {$ENDIF}
end;

procedure ShowProperties(const Path: string; OwnerWnd: THandle);
begin
end;

{$ENDIF}

var
  GArgs: array of string;
  GArgsLoaded: Boolean = False;

{$IFDEF WINDOWS}
function XCommandLineToArgvW(lpCmdLine: PWideChar; out pNumArgs: Integer): PPWideChar; stdcall;
  external 'shell32' name 'CommandLineToArgvW';
{$ENDIF}

procedure LoadArgs;
var
  i: Integer;
  {$IFDEF WINDOWS}
  argv: PPWideChar;
  n: Integer;
  ws: UnicodeString;
  {$ENDIF}
begin
  if GArgsLoaded then
    Exit;
  GArgsLoaded := True;
  {$IFDEF WINDOWS}
  argv := XCommandLineToArgvW(GetCommandLineW, n);
  if argv <> nil then
  begin
    SetLength(GArgs, n);
    for i := 0 to n - 1 do
      GArgs[i] := UTF8Encode(UnicodeString(argv[i]));
    LocalFree(HLOCAL(argv));
    // phần tử 0: đường dẫn exe đầy đủ (Unicode)
    SetLength(ws, 32768);
    n := GetModuleFileNameW(0, PWideChar(ws), Length(ws));
    if n > 0 then
    begin
      SetLength(ws, n);
      GArgs[0] := UTF8Encode(ws);
    end;
    Exit;
  end;
  {$ENDIF}
  SetLength(GArgs, ParamCount + 1);
  for i := 0 to ParamCount do
    GArgs[i] := ParamStr(i);
end;

function ArgCount: Integer;
begin
  LoadArgs;
  Result := Length(GArgs) - 1;
end;

function ArgStr(I: Integer): string;
begin
  LoadArgs;
  if (I >= 0) and (I < Length(GArgs)) then
    Result := GArgs[I]
  else
    Result := '';
end;

function FullPathUtf8(const P: string): string;
{$IFDEF WINDOWS}
var
  w, r: UnicodeString;
  n: DWORD;
  fp: PWideChar;
begin
  Result := P;
  if P = '' then
    Exit;
  w := UTF8Decode(P);
  SetLength(r, 32768);
  n := GetFullPathNameW(PWideChar(w), Length(r), PWideChar(r), fp);
  if (n > 0) and (n < DWORD(Length(r))) then
  begin
    SetLength(r, n);
    Result := UTF8Encode(r);
  end;
end;
{$ELSE}
begin
  Result := ExpandFileName(P);
end;
{$ENDIF}

initialization
  // chuỗi trong chương trình là UTF-8 (như LazUTF8 của bản giao diện): bản dòng lệnh không có LCL
  // nên phải tự đặt, nếu không đường dẫn có dấu bị đổi sang ANSI (mất chữ) khi mở / ghi file,
  // và chuỗi JSON (fpjson – mã kích hoạt, Microsoft Graph) bị đổi sai trên Linux / NAS
  DefaultSystemCodePage := CP_UTF8;
  SetMultiByteConversionCodePage(CP_UTF8);
  {$IFDEF WINDOWS}
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  {$ENDIF}

end.
