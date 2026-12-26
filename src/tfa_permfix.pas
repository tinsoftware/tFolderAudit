{ tFolderAudit – Sao lưu, khôi phục & sửa quyền (NTFS; Linux: ACL POSIX qua getfacl / setfacl). Không LCL.
  • Sao lưu: duyệt cây (thư mục; tuỳ chọn cả file) → SDDL (chủ sở hữu, nhóm, DACL; SACL nếu chọn) vào <tệp>.tfaacl (UTF-8, đường dẫn
    tương đối so với gốc) + <tệp>.icacls (UTF-16, cùng định dạng icacls /save – khôi phục được bằng icacls kể cả máy không có tFA:
    icacls "<thư mục cha của gốc>" /restore "<tệp>.icacls").
  • Khôi phục: so bản sao lưu với hiện tại → chỉ các mục khác (DACL, tuỳ chọn chủ sở hữu); áp cha trước con; có thể khôi phục sang gốc khác.
  • Sửa quyền: bật kế thừa · đặt lại quyền mọi mục con theo thư mục đang chọn (như icacls /reset /t) · xoá tài khoản không xác định
    (SID mồ côi – chỉ ACE ghi trực tiếp) · nhận quyền sở hữu (Administrators / tài khoản này, kèm cấp Toàn quyền cho Administrators).
  • An toàn: chạy thử (Plan) trước; luôn tự sao lưu trước khi sửa (<cấu hình>/perm-backups/) → hoàn tác = khôi phục bản đó;
    chặn thư mục hệ thống (Windows, Program Files, ProgramData) và gốc ổ khi sửa cả cây; nhật ký perm-fix-log.csv. }
unit tfa_permfix;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TPermFixOp = (pfoInherit, pfoReset, pfoOrphans, pfoTakeOwn);

  TPermEntry = record
    Rel: string;          // '' = gốc
    Sddl: string;
  end;
  TPermEntryArray = array of TPermEntry;

  TPermChange = record
    Path: string;
    Before, After: string;   // SDDL (tóm tắt)
    Note: string;
  end;
  TPermChangeArray = array of TPermChange;

  TPermProgress = procedure(Done: Integer; const Path: string) of object;

{ sao lưu quyền của Root (và mọi thư mục con; Files = cả file; Sacl = kèm SACL – cần quyền quản trị) vào OutFile (.tfaacl).
  Trả số mục; Err = lỗi đầu tiên (mục không đọc được vẫn bỏ qua) }
function PermBackup(const Root, OutFile: string; Files, Sacl: Boolean; out Count: Integer; out Err: string;
  Prog: TPermProgress = nil): Boolean;
function PermLoadBackup(const F: string; out Root: string; out E: TPermEntryArray; out Err: string): Boolean;
{ so bản sao lưu với hiện tại (TargetRoot '' = gốc trong bản sao lưu) → danh sách khác }
function PermDiff(const F, TargetRoot: string; Owner: Boolean; out Changes: TPermChangeArray; out Err: string): Boolean;
function PermRestore(const F, TargetRoot: string; Owner: Boolean; out Done: Integer; out Err: string): Boolean;
{ sửa quyền: Plan = chỉ liệt kê; Tree = cả cây con; trả danh sách thay đổi; BackupFile = bản tự sao lưu trước khi sửa }
function PermFix(const Root: string; Op: TPermFixOp; Tree, Plan: Boolean; out Changes: TPermChangeArray;
  out BackupFile, Err: string): Boolean;
{ cấp quyền cho người / nhóm ở thư mục (áp dụng xuống thư mục con & file). Ace = mục quyền đã thêm – giữ lại để thu hồi đúng mục đó }
type
  TGrantLevel = (glRead, glModify, glFull);
function PermGrant(const Path, Account: string; Level: TGrantLevel; out Ace, Err: string): Boolean;
function PermRevoke(const Path, Ace: string; out Err: string): Boolean;
{ thu hồi MỌI quyền ghi trực tiếp (không kế thừa) của một SID ở thư mục (Rà soát quyền định kỳ). Removed = số mục đã gỡ;
  Linux: setfacl -x u:/g: (quyền cơ bản chủ sở hữu / nhóm / mọi người không gỡ được – Err) }
function PermRevokeSid(const Path, Sid: string; out Removed: Integer; out Err: string): Boolean;
function GrantLevelName(L: TGrantLevel): string;
function GrantLevelFromText(const S: string; out L: TGrantLevel): Boolean;
function PermFixOpName(Op: TPermFixOp): string;
function PermFixOpFromText(const S: string; out Op: TPermFixOp): Boolean;
{ thư mục hệ thống / gốc ổ – không cho sửa cả cây }
function PermProtectedPath(const P: string; Tree: Boolean): string;
function PermBackupDir: string;
function PermLogFile: string;
{ SDDL → chữ dễ đọc ngắn (số ACE, kế thừa bật / tắt, chủ sở hữu) }
function SddlSummary(const S: string): string;
function SddlRemoveInherited(const D: string): string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, Process, tfa_i18n, tfa_fmt, tfa_profiles, tfa_sys, tfa_acl, tfa_access;

function PermBackupDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'perm-backups' + PathDelim;
end;

function PermLogFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'perm-fix-log.csv';
end;

procedure LogFix(const Op, Path, Before, After: string);
var
  f: TextFile;
  fn: string;
begin
  fn := PermLogFile;
  try
    ForceDirectories(ExtractFileDir(fn));
    AssignFile(f, fn);
    if FileExists(fn) then
      Append(f)
    else
    begin
      Rewrite(f);
      WriteLn(f, 'time;user;machine;action;path;before;after');
    end;
    WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ';' + CsvField(CurrentUserName, ';') + ';' + CsvField(MachineName, ';') +
      ';' + Op + ';' + CsvField(Path, ';') + ';' + CsvField(Before, ';') + ';' + CsvField(After, ';'));
    CloseFile(f);
  except
  end;
end;

function PermFixOpName(Op: TPermFixOp): string;
begin
  case Op of
    pfoInherit: Result := _('Bật kế thừa');
    pfoReset: Result := _('Đặt lại quyền mọi mục con theo thư mục cha');
    pfoOrphans: Result := _('Xoá tài khoản không xác định (SID mồ côi)');
  else
    Result := _('Nhận quyền sở hữu');
  end;
end;

function PermFixOpFromText(const S: string; out Op: TPermFixOp): Boolean;
begin
  Result := True;
  case LowerCase(Trim(S)) of
    'inherit': Op := pfoInherit;
    'reset': Op := pfoReset;
    'orphans': Op := pfoOrphans;
    'takeown': Op := pfoTakeOwn;
  else
    Result := False;
  end;
end;

function PermProtectedPath(const P: string; Tree: Boolean): string;
var
  x, e{$IFDEF WINDOWS}, u{$ENDIF}: string;
begin
  Result := '';
  x := IncludeTrailingPathDelimiter(ExpandFileName(P));
  {$IFDEF WINDOWS}
  if Copy(x, 1, 4) = '\\?\' then
    x := Copy(x, 5, MaxInt);
  x := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(x));
  for e in ['SystemRoot', 'ProgramFiles', 'ProgramFiles(x86)', 'ProgramData'] do
    if (SysUtils.GetEnvironmentVariable(e) <> '') and
      SameText(Copy(x, 1, Length(IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable(e)))),
      IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable(e))) then
      Exit(Format(_('%s là thư mục hệ thống – tFolderAudit không sửa quyền ở đây'), [P]));
  if Tree and (Length(ExcludeTrailingPathDelimiter(x)) <= 2) then
    Exit(Format(_('%s là gốc ổ – chọn một thư mục bên trong để sửa cả cây'), [P]));
  // thư mục hồ sơ người dùng: đặt lại cả cây ở C:\Users hay C:\Users\<tên> làm mọi người đọc được hồ sơ của nhau
  u := SysUtils.GetEnvironmentVariable('SystemDrive');
  if u <> '' then
  begin
    u := IncludeTrailingPathDelimiter(u) + 'Users\';
    if Tree and (SameText(x, u) or (SameText(Copy(x, 1, Length(u)), u) and
      (Pos('\', Copy(x, Length(u) + 1, Length(x) - Length(u) - 1)) = 0))) then
      Exit(Format(_('%s là thư mục hồ sơ người dùng – không sửa quyền cả cây ở đây'), [P]));
  end;
  {$ELSE}
  for e in ['/bin', '/boot', '/dev', '/etc', '/lib', '/proc', '/sys', '/usr', '/var/lib'] do
    if (Copy(x, 1, Length(e) + 1) = e + '/') then
      Exit(Format(_('%s là thư mục hệ thống – tFolderAudit không sửa quyền ở đây'), [P]));
  if Tree and (x = '/') then
    Exit(_('Không sửa quyền cả cây từ gốc /'));
  {$ENDIF}
end;

{ ---------- SDDL tiện ích (dùng chung mọi nền tảng để kiểm thử) ---------- }

{ tách phần D:… (DACL) của SDDL }
function SddlPart(const S, Tag: string): string;
var
  i, j: Integer;
begin
  Result := '';
  i := Pos(Tag + ':', S);
  if i = 0 then
    Exit;
  j := i + 2;
  // tới thẻ tiếp theo O: G: D: S: không nằm trong ngoặc
  while j <= Length(S) do
  begin
    if (S[j] = '(') then
    begin
      while (j <= Length(S)) and (S[j] <> ')') do
        Inc(j);
    end
    else if (j < Length(S)) and (S[j + 1] = ':') and (S[j] in ['O', 'G', 'D', 'S']) and (j > i + 2) then
      Break;
    Inc(j);
  end;
  Result := Copy(S, i, j - i);
end;

{ các ACE "(…)" trong phần D: }
function AceList(const D: string): TStringArray;
var
  i, j: Integer;
begin
  Result := nil;
  i := 1;
  while i <= Length(D) do
  begin
    if D[i] = '(' then
    begin
      j := i;
      while (j <= Length(D)) and (D[j] <> ')') do
        Inc(j);
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Copy(D, i, j - i + 1);
      i := j;
    end;
    Inc(i);
  end;
end;

{ cờ của DACL: "D:PAI(…)" → "PAI" }
function DaclFlags(const D: string): string;
var
  i: Integer;
begin
  Result := '';
  i := 3;
  while (i <= Length(D)) and (D[i] <> '(') do
  begin
    Result := Result + D[i];
    Inc(i);
  end;
end;

function AceIsInherited(const Ace: string): Boolean;
var
  p: TStringArray;
begin
  p := Copy(Ace, 2, Length(Ace) - 2).Split([';']);
  Result := (Length(p) > 1) and (Pos('ID', p[1]) > 0);
end;

function AceSid(const Ace: string): string;
var
  p: TStringArray;
begin
  p := Copy(Ace, 2, Length(Ace) - 2).Split([';']);
  if Length(p) >= 6 then
    Result := p[5]
  else
    Result := '';
end;

function SddlRemoveInherited(const D: string): string;
var
  a: string;
begin
  Result := 'D:' + DaclFlags(D);
  for a in AceList(D) do
    if not AceIsInherited(a) then
      Result := Result + a;
end;

function SddlSummary(const S: string): string;
var
  d: string;
  acl: TStringArray;
  a: string;
  ex, inh: Integer;
begin
  d := SddlPart(S, 'D');
  acl := AceList(d);
  ex := 0;
  inh := 0;
  for a in acl do
    if AceIsInherited(a) then
      Inc(inh)
    else
      Inc(ex);
  Result := Format(_('%d quyền ghi trực tiếp · %d kế thừa · kế thừa %s'), [ex, inh,
    IfThen(Pos('P', DaclFlags(d)) > 0, _('TẮT'), _('bật'))]);
  if SddlPart(S, 'O') <> '' then
    Result := Result + ' · ' + _('chủ') + ' ' + Copy(SddlPart(S, 'O'), 3, 60);
end;

{ ---------- đọc / ghi SDDL ---------- }

{$IFDEF WINDOWS}
const
  SE_FILE_OBJECT = 1;
  OWNER_SECURITY_INFORMATION = $00000001;
  GROUP_SECURITY_INFORMATION = $00000002;
  DACL_SECURITY_INFORMATION = $00000004;
  SACL_SECURITY_INFORMATION = $00000008;
  PROTECTED_DACL_SECURITY_INFORMATION = $80000000;
  UNPROTECTED_DACL_SECURITY_INFORMATION = $20000000;
  SDDL_REVISION_1 = 1;

function XGetNamedSecurityInfoW(pObjectName: PWideChar; ObjectType: DWORD; SecurityInfo: DWORD; ppsidOwner, ppsidGroup,
  ppDacl, ppSacl: PPointer; var ppSecurityDescriptor: Pointer): DWORD; stdcall; external 'advapi32' name 'GetNamedSecurityInfoW';
function XSetNamedSecurityInfoW(pObjectName: PWideChar; ObjectType: DWORD; SecurityInfo: DWORD; psidOwner, psidGroup,
  pDacl, pSacl: Pointer): DWORD; stdcall; external 'advapi32' name 'SetNamedSecurityInfoW';
function XSdToString(SD: Pointer; Rev: DWORD; Info: DWORD; var Str: PWideChar; Len: PDWORD): BOOL; stdcall;
  external 'advapi32' name 'ConvertSecurityDescriptorToStringSecurityDescriptorW';
function XStringToSd(Str: PWideChar; Rev: DWORD; var SD: Pointer; Size: PDWORD): BOOL; stdcall;
  external 'advapi32' name 'ConvertStringSecurityDescriptorToSecurityDescriptorW';
function XGetSdDacl(SD: Pointer; var Present: BOOL; var Dacl: Pointer; var Defaulted: BOOL): BOOL; stdcall;
  external 'advapi32' name 'GetSecurityDescriptorDacl';
function XGetSdOwner(SD: Pointer; var Owner: Pointer; var Defaulted: BOOL): BOOL; stdcall;
  external 'advapi32' name 'GetSecurityDescriptorOwner';
function XStrToSid(Str: PWideChar; var Sid: Pointer): BOOL; stdcall; external 'advapi32' name 'ConvertStringSidToSidW';

function GetSddl(const P: string; Info: DWORD; out S, Err: string): Boolean;
var
  sd: Pointer;
  w: PWideChar;
  r: DWORD;
begin
  Result := False;
  S := '';
  sd := nil;
  r := XGetNamedSecurityInfoW(PWideChar(UnicodeString(P)), SE_FILE_OBJECT, Info, nil, nil, nil, nil, sd);
  if r <> 0 then
  begin
    Err := SysErrorMessage(r);
    Exit;
  end;
  try
    w := nil;
    if XSdToString(sd, SDDL_REVISION_1, Info, w, nil) then
    begin
      S := string(UTF8Encode(UnicodeString(w)));
      LocalFree(HLOCAL(w));
      Result := True;
    end
    else
      Err := SysErrorMessage(GetLastError);
  finally
    LocalFree(HLOCAL(sd));
  end;
end;

{ đặt DACL (và chủ sở hữu nếu có O:) từ SDDL }
function SetSddl(const P, S: string; WithOwner: Boolean; out Err: string): Boolean;
var
  d, o: string;
  sd: Pointer;
  dacl, own: Pointer;
  pres, def: BOOL;
  info, r: DWORD;
begin
  Result := False;
  Err := '';
  d := SddlRemoveInherited(SddlPart(S, 'D'));
  o := SddlPart(S, 'O');
  if not WithOwner then
    o := '';
  sd := nil;
  if not XStringToSd(PWideChar(UnicodeString(o + d)), SDDL_REVISION_1, sd, nil) then
  begin
    Err := 'SDDL: ' + SysErrorMessage(GetLastError);
    Exit;
  end;
  try
    dacl := nil;
    pres := False;
    def := False;
    XGetSdDacl(sd, pres, dacl, def);
    own := nil;
    if o <> '' then
      XGetSdOwner(sd, own, def);
    info := DACL_SECURITY_INFORMATION;
    if Pos('P', DaclFlags(d)) > 0 then
      info := info or PROTECTED_DACL_SECURITY_INFORMATION
    else
      info := info or UNPROTECTED_DACL_SECURITY_INFORMATION;
    if own <> nil then
      info := info or OWNER_SECURITY_INFORMATION;
    r := XSetNamedSecurityInfoW(PWideChar(UnicodeString(P)), SE_FILE_OBJECT, info, own, nil, dacl, nil);
    if r <> 0 then
      Err := SysErrorMessage(r)
    else
      Result := True;
  finally
    LocalFree(HLOCAL(sd));
  end;
end;

function SetOwnerSid(const P, Sid: string; out Err: string): Boolean;
var
  s: Pointer;
  r: DWORD;
begin
  Result := False;
  s := nil;
  if not XStrToSid(PWideChar(UnicodeString(Sid)), s) then
  begin
    Err := SysErrorMessage(GetLastError);
    Exit;
  end;
  try
    r := XSetNamedSecurityInfoW(PWideChar(UnicodeString(P)), SE_FILE_OBJECT, OWNER_SECURITY_INFORMATION, s, nil, nil, nil);
    Result := r = 0;
    if not Result then
      Err := SysErrorMessage(r);
  finally
    LocalFree(HLOCAL(s));
  end;
end;
{$ENDIF}

procedure ListTree(const Root: string; Files: Boolean; L: TStrings);

  procedure Walk(const D, Rel: string);
  var
    sr: TSearchRec;
  begin
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faHidden or faSysFile or faDirectory, sr) <> 0 then
      Exit;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        {$IFDEF WINDOWS}
        if (sr.Attr and $400) <> 0 then   // FILE_ATTRIBUTE_REPARSE_POINT – liên kết, bỏ qua
          Continue;
        {$ELSE}
        if (sr.Attr and faSymLink) <> 0 then
          Continue;
        {$ENDIF}
        if (sr.Attr and faDirectory) <> 0 then
        begin
          L.Add(Rel + sr.Name);
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Rel + sr.Name + PathDelim);
        end
        else if Files then
          L.Add(Rel + sr.Name);
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  L.Add('');
  Walk(Root, '');
end;

function FullOf(const Root, Rel: string): string;
begin
  if Rel = '' then
    Result := NormDir(Root)
  else
    Result := IncludeTrailingPathDelimiter(Root) + Rel;
end;

{ ---------- Linux: getfacl / setfacl ---------- }

{$IFNDEF WINDOWS}
function Tool(const N: string): string;
var
  c: string;
begin
  for c in ['/usr/bin/', '/bin/', '/usr/local/bin/'] do
    if FileExists(c + N) then
      Exit(c + N);
  Result := '';
end;
{$ENDIF}

function PermBackup(const Root, OutFile: string; Files, Sacl: Boolean; out Count: Integer; out Err: string;
  Prog: TPermProgress): Boolean;
var
  l, outl: TStringList;
  i: Integer;
  s, e, base: string;
  {$IFDEF WINDOWS}
  info: DWORD;
  ms: TMemoryStream;
  u: UnicodeString;
  {$ELSE}
  code: Integer;
  {$ENDIF}
begin
  Result := False;
  Count := 0;
  Err := '';
  if not DirectoryExists(Root) then
  begin
    Err := Format(_('Không thấy thư mục %s'), [Root]);
    Exit;
  end;
  ForceDirectories(ExtractFileDir(ExpandFileName(OutFile)));
  {$IFNDEF WINDOWS}
  if Tool('getfacl') = '' then
  begin
    Err := _('Cần getfacl (gói acl) để sao lưu quyền trên Linux');
    Exit;
  end;
  code := -1;
  try
    RunCommandInDir(ExcludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(Root))), Tool('getfacl'),
      ['-R', '-p', ExtractFileName(ExcludeTrailingPathDelimiter(Root))], s, code, [poNoConsole]);
  except
    on X: Exception do
      Err := X.Message;
  end;
  l := TStringList.Create;
  try
    l.Text := s;
    l.Insert(0, '# tFolderAudit-acl posix root=' + ExcludeTrailingPathDelimiter(ExpandFileName(Root)));
    l.SaveToFile(OutFile);
    for i := 0 to l.Count - 1 do
      if Pos('# file:', l[i]) = 1 then
        Inc(Count);
  finally
    l.Free;
  end;
  Result := (Count > 0);
  if not Result and (Err = '') then
    Err := _('getfacl không trả dữ liệu');
  {$ELSE}
  EnableBackupPrivilege;
  info := OWNER_SECURITY_INFORMATION or GROUP_SECURITY_INFORMATION or DACL_SECURITY_INFORMATION;
  if Sacl then
  begin
    EnableSecurityPrivilege;
    info := info or SACL_SECURITY_INFORMATION;
  end;
  l := TStringList.Create;
  outl := TStringList.Create;
  try
    ListTree(Root, Files, l);
    outl.Add('#tFolderAudit-acl 1');
    outl.Add('#root ' + ExcludeTrailingPathDelimiter(ExpandFileName(Root)));
    outl.Add('#machine ' + MachineName + ' · ' + FormatDateTime('yyyy-mm-dd hh:nn', Now));
    // tệp icacls: tên tương đối so với thư mục cha của gốc, rồi dòng SDDL (chỉ DACL) – UTF-16LE
    ms := TMemoryStream.Create;
    try
    base := ExtractFileName(ExcludeTrailingPathDelimiter(Root));
    for i := 0 to l.Count - 1 do
    begin
      if Assigned(Prog) and (i mod 200 = 0) then
        Prog(i, l[i]);
      if not GetSddl(FullOf(Root, l[i]), info, s, e) then
      begin
        if Err = '' then
          Err := FullOf(Root, l[i]) + ': ' + e;
        Continue;
      end;
      outl.Add(l[i] + #9 + s);
      // ghi thẳng vào luồng (không cộng dồn chuỗi – cây hàng trăm nghìn mục)
      u := UnicodeString(IfThen(l[i] = '', base, base + '\' + l[i])) + #13#10 +
        UnicodeString(SddlPart(s, 'D')) + #13#10;
      ms.WriteBuffer(u[1], Length(u) * 2);
      Inc(Count);
    end;
    outl.SaveToFile(OutFile);
    ms.SaveToFile(ChangeFileExt(OutFile, '.icacls'));
    finally
      ms.Free;
    end;
    Result := Count > 0;
  finally
    outl.Free;
    l.Free;
  end;
  {$ENDIF}
  if Result then
    LogFix('backup', Root, IntToStr(Count), OutFile);
end;

function PermLoadBackup(const F: string; out Root: string; out E: TPermEntryArray; out Err: string): Boolean;
var
  l: TStringList;
  i, t: Integer;
begin
  Result := False;
  Root := '';
  E := nil;
  Err := '';
  if not FileExists(F) then
  begin
    Err := Format(_('Không thấy tệp %s'), [F]);
    Exit;
  end;
  l := TStringList.Create;
  try
    l.LoadFromFile(F);
    if (l.Count = 0) or (Pos('#tFolderAudit-acl', l[0]) <> 1) and (Pos('# tFolderAudit-acl posix', l[0]) <> 1) then
    begin
      Err := _('Không phải tệp sao lưu quyền của tFolderAudit (.tfaacl)');
      Exit;
    end;
    if Pos('posix', l[0]) > 0 then
    begin
      Root := Copy(l[0], Pos('root=', l[0]) + 5, MaxInt);
      Exit(True);
    end;
    for i := 1 to l.Count - 1 do
    begin
      if Pos('#root ', l[i]) = 1 then
        Root := Copy(l[i], 7, MaxInt)
      else if (l[i] <> '') and (l[i][1] <> '#') then
      begin
        t := Pos(#9, l[i]);
        if t = 0 then
          Continue;
        SetLength(E, Length(E) + 1);
        E[High(E)].Rel := Copy(l[i], 1, t - 1);
        E[High(E)].Sddl := Copy(l[i], t + 1, MaxInt);
      end;
    end;
    Result := True;
  finally
    l.Free;
  end;
end;

function PermDiff(const F, TargetRoot: string; Owner: Boolean; out Changes: TPermChangeArray; out Err: string): Boolean;
var
  root, cur, e: string;
  ent: TPermEntryArray;
  i: Integer;
  same: Boolean;
begin
  Changes := nil;
  Result := PermLoadBackup(F, root, ent, Err);
  if not Result then
    Exit;
  if TargetRoot <> '' then
    root := NormDir(TargetRoot);
  {$IFDEF WINDOWS}
  EnableBackupPrivilege;
  for i := 0 to High(ent) do
  begin
    if not GetSddl(FullOf(root, ent[i].Rel), OWNER_SECURITY_INFORMATION or DACL_SECURITY_INFORMATION, cur, e) then
    begin
      SetLength(Changes, Length(Changes) + 1);
      Changes[High(Changes)].Path := FullOf(root, ent[i].Rel);
      Changes[High(Changes)].Note := e;
      Continue;
    end;
    same := SddlRemoveInherited(SddlPart(cur, 'D')) = SddlRemoveInherited(SddlPart(ent[i].Sddl, 'D'));
    if Owner then
      same := same and (SddlPart(cur, 'O') = SddlPart(ent[i].Sddl, 'O'));
    if not same then
    begin
      SetLength(Changes, Length(Changes) + 1);
      Changes[High(Changes)].Path := FullOf(root, ent[i].Rel);
      Changes[High(Changes)].Before := SddlSummary(cur);
      Changes[High(Changes)].After := SddlSummary(ent[i].Sddl);
    end;
  end;
  {$ELSE}
  if Length(ent) = 0 then
  begin
    SetLength(Changes, 1);
    Changes[0].Path := root;
    Changes[0].Note := _('Linux: khôi phục toàn bộ bằng setfacl --restore');
  end;
  {$ENDIF}
end;

function PermRestore(const F, TargetRoot: string; Owner: Boolean; out Done: Integer; out Err: string): Boolean;
var
  root, e: string;
  ent: TPermEntryArray;
  ch: TPermChangeArray;
  i, k: Integer;
  want: TStringList;
  {$IFNDEF WINDOWS}
  outs: string;
  code: Integer;
  {$ENDIF}
begin
  Done := 0;
  Err := '';
  Result := PermLoadBackup(F, root, ent, Err);
  if not Result then
    Exit;
  {$IFNDEF WINDOWS}
  if (TargetRoot <> '') and not SameText(NormDir(TargetRoot), NormDir(root)) then
  begin
    Err := _('Linux: chỉ khôi phục được vào đúng thư mục trong bản sao lưu (setfacl --restore).');
    Exit(False);
  end;
  if Tool('setfacl') = '' then
  begin
    Err := _('Cần setfacl (gói acl) để khôi phục quyền trên Linux');
    Exit(False);
  end;
  code := -1;
  RunCommandInDir(ExtractFileDir(root), Tool('setfacl'), ['--restore=' + F], outs, code, [poNoConsole]);
  Result := code = 0;
  if not Result then
    Err := Trim(outs)
  else
    Done := 1;
  {$ELSE}
  if TargetRoot <> '' then
    root := NormDir(TargetRoot);
  EnableBackupPrivilege;
  EnablePrivilegeNamed('SeRestorePrivilege');
  EnablePrivilegeNamed('SeTakeOwnershipPrivilege');
  // chỉ các mục khác hiện tại
  if not PermDiff(F, TargetRoot, Owner, ch, e) then
  begin
    Err := e;
    Exit(False);
  end;
  want := TStringList.Create;
  try
    want.Sorted := True;   // IndexOf tìm nhị phân – cây lớn không bị O(n²)
    want.Duplicates := dupIgnore;
    for k := 0 to High(ch) do
      want.Add(LowerCase(ch[k].Path));
    for i := 0 to High(ent) do
      if want.IndexOf(LowerCase(FullOf(root, ent[i].Rel))) >= 0 then
        if SetSddl(FullOf(root, ent[i].Rel), ent[i].Sddl, Owner, e) then
        begin
          Inc(Done);
          LogFix('restore', FullOf(root, ent[i].Rel), '', F);
        end
        else if Err = '' then
          Err := FullOf(root, ent[i].Rel) + ': ' + e;
  finally
    want.Free;
  end;
  {$ENDIF}
end;

function GrantLevelName(L: TGrantLevel): string;
begin
  case L of
    glRead: Result := _('Đọc');
    glModify: Result := _('Sửa');
  else
    Result := _('Toàn quyền');
  end;
end;

function GrantLevelFromText(const S: string; out L: TGrantLevel): Boolean;
begin
  Result := True;
  case LowerCase(Trim(S)) of
    'read', 'r', 'doc', 'đọc': L := glRead;   {noi18n}
    'modify', 'm', 'change', 'sua', 'sửa': L := glModify;   {noi18n}
    'full', 'f', 'fullcontrol': L := glFull;
  else
    Result := False;
  end;
end;

function PermGrant(const Path, Account: string; Level: TGrantLevel; out Ace, Err: string): Boolean;
{$IFDEF WINDOWS}
const
  MASKS: array[TGrantLevel] of string = ('0x1200a9', '0x1301bf', 'FA');
var
  sid, before, after, e, a, srv, rest: string;
  old: TStringArray;
  i: Integer;
{$ELSE}
const
  PERMS: array[TGrantLevel] of string = ('rX', 'rwX', 'rwX');
var
  who, outs: string;
  code: Integer;
{$ENDIF}
begin
  Result := False;
  Ace := '';
  Err := '';
  {$IFDEF WINDOWS}
  srv := '';
  if Copy(Path, 1, 2) = '\\' then
  begin
    rest := Copy(Path, 3, MaxInt);
    if Pos('\', rest) > 0 then
      srv := Copy(rest, 1, Pos('\', rest) - 1);
  end;
  if not AccountToSid(Account, srv, sid) then
  begin
    Err := Format(_('Không tìm thấy tài khoản "%s"'), [Account]);
    Exit;
  end;
  if not GetSddl(Path, DACL_SECURITY_INFORMATION, before, e) then
  begin
    Err := e;
    Exit;
  end;
  old := AceList(SddlRemoveInherited(SddlPart(before, 'D')));
  if not SetSddl(Path, SddlRemoveInherited(SddlPart(before, 'D')) + '(A;OICI;' + MASKS[Level] + ';;;' + sid + ')', False, e) then
  begin
    Err := e;
    Exit;
  end;
  GetSddl(Path, DACL_SECURITY_INFORMATION, after, e);
  for a in AceList(SddlRemoveInherited(SddlPart(after, 'D'))) do
  begin
    Ace := a;
    for i := 0 to High(old) do
      if SameText(old[i], a) then
      begin
        Ace := '';
        Break;
      end;
    if Ace <> '' then
      Break;
  end;
  LogFix('grant', Path, SddlPart(before, 'D'), Account + ' ' + GrantLevelName(Level) + ' ' + Ace);
  Result := True;
  {$ELSE}
  who := Account;
  if Pos('\', who) > 0 then
    who := Copy(who, Pos('\', who) + 1, MaxInt);
  if Copy(who, 1, 1) = '@' then
    who := 'g:' + Copy(who, 2, MaxInt)
  else if Copy(who, 1, 2) <> 'g:' then
    who := 'u:' + who;
  if Tool('setfacl') = '' then
  begin
    Err := _('Cần setfacl (gói acl) để khôi phục quyền trên Linux');
    Exit;
  end;
  code := -1;
  RunCommandInDir('', Tool('setfacl'), ['-R', '-m', who + ':' + PERMS[Level] + ',d:' + who + ':' + PERMS[Level], Path],
    outs, code, [poNoConsole, poStderrToOutPut]);
  if code <> 0 then
  begin
    Err := Trim(outs);
    Exit;
  end;
  Ace := 'posix:' + who;
  LogFix('grant', Path, '', Account + ' ' + GrantLevelName(Level));
  Result := True;
  {$ENDIF}
end;

function PermRevoke(const Path, Ace: string; out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  cur, e, d, a: string;
  found: Boolean;
{$ELSE}
var
  who, outs: string;
  code: Integer;
{$ENDIF}
begin
  Result := False;
  Err := '';
  {$IFDEF WINDOWS}
  if not GetSddl(Path, DACL_SECURITY_INFORMATION, cur, e) then
  begin
    Err := e;
    Exit;
  end;
  d := 'D:' + DaclFlags(SddlPart(cur, 'D'));
  found := False;
  for a in AceList(SddlRemoveInherited(SddlPart(cur, 'D'))) do
    if not found and SameText(a, Ace) then
      found := True
    else
      d := d + a;
  if not found then
  begin
    Result := True;   // đã bị gỡ tay – coi như xong
    Err := _('mục quyền đã cấp không còn (đã gỡ tay?)');
    Exit;
  end;
  if not SetSddl(Path, d, False, e) then
  begin
    Err := e;
    Exit;
  end;
  LogFix('revoke', Path, SddlPart(cur, 'D'), Ace);
  Result := True;
  {$ELSE}
  who := Copy(Ace, 7, MaxInt);   // posix:u:tên
  code := -1;
  RunCommandInDir('', Tool('setfacl'), ['-R', '-x', who + ',d:' + who, Path], outs, code, [poNoConsole, poStderrToOutPut]);
  Result := code = 0;
  if not Result then
    Err := Trim(outs)
  else
    LogFix('revoke', Path, '', Ace);
  {$ENDIF}
end;

function PermRevokeSid(const Path, Sid: string; out Removed: Integer; out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  cur, e, d, a, s1: string;

  function Norm(const X: string): string;
  var
    p: Pointer;
  begin
    Result := X;
    if (X = '') or (Copy(X, 1, 2) = 'S-') then
      Exit;
    p := nil;
    if XStrToSid(PWideChar(UnicodeString(X)), p) then
    begin
      Result := SidPtrToStr(p);
      LocalFree(HLOCAL(p));
    end;
  end;
{$ELSE}
var
  who, outs: string;
  code: Integer;
{$ENDIF}
begin
  Result := False;
  Removed := 0;
  Err := '';
  {$IFDEF WINDOWS}
  if not GetSddl(Path, DACL_SECURITY_INFORMATION, cur, e) then
  begin
    Err := e;
    Exit;
  end;
  s1 := Norm(Sid);
  d := 'D:' + DaclFlags(SddlPart(cur, 'D'));
  for a in AceList(SddlPart(cur, 'D')) do
    if AceIsInherited(a) then
      Continue   // phần kế thừa: SetNamedSecurityInfo tự dựng lại từ thư mục cha
    else if SameText(Norm(AceSid(a)), s1) then
      Inc(Removed)
    else
      d := d + a;
  if Removed = 0 then
  begin
    Err := _('không có quyền ghi trực tiếp ở thư mục này – quyền đến từ thư mục cha (kế thừa)');
    Exit;
  end;
  if not SetSddl(Path, d, False, e) then
  begin
    Err := e;
    Removed := 0;
    Exit;
  end;
  LogFix('review-revoke', Path, SddlPart(cur, 'D'), Sid);
  Result := True;
  {$ELSE}
  if Copy(Sid, 1, 4) = 'uid:' then
    who := 'u:' + Copy(Sid, 5, MaxInt)
  else if Copy(Sid, 1, 4) = 'gid:' then
    who := 'g:' + Copy(Sid, 5, MaxInt)
  else
  begin
    Err := _('không gỡ được tài khoản này bằng setfacl');
    Exit;
  end;
  if Tool('setfacl') = '' then
  begin
    Err := _('thiếu lệnh setfacl (gói acl)');
    Exit;
  end;
  code := -1;
  RunCommandInDir('', Tool('setfacl'), ['-R', '-x', who + ',d:' + who, Path], outs, code, [poNoConsole, poStderrToOutPut]);
  Result := code = 0;
  if not Result then
    Err := Trim(outs) + ' ' + _('(quyền cơ bản chủ sở hữu / nhóm / mọi người đổi bằng chmod / chown)')
  else
  begin
    Removed := 1;
    LogFix('review-revoke', Path, '', who);
  end;
  {$ENDIF}
end;

function PermFix(const Root: string; Op: TPermFixOp; Tree, Plan: Boolean; out Changes: TPermChangeArray;
  out BackupFile, Err: string): Boolean;
{$IFDEF WINDOWS}
var
  l: TStringList;
  i, cnt: Integer;
  p, cur, nw, d, a, e, sid: string;
  aces: TStringArray;
  info: TPrincipalInfo;
  changed: Boolean;

  procedure Note(const Path, B, A, N: string);
  begin
    SetLength(Changes, Length(Changes) + 1);
    Changes[High(Changes)].Path := Path;
    Changes[High(Changes)].Before := B;
    Changes[High(Changes)].After := A;
    Changes[High(Changes)].Note := N;
  end;
{$ENDIF}
begin
  Result := False;
  Changes := nil;
  BackupFile := '';
  Err := PermProtectedPath(Root, Tree or (Op = pfoReset));
  if Err <> '' then
    Exit;
  {$IFNDEF WINDOWS}
  Err := _('Sửa quyền chỉ có trên Windows (NTFS). Linux: dùng sao lưu / khôi phục (getfacl / setfacl).');
  {$ELSE}
  EnableBackupPrivilege;
  EnablePrivilegeNamed('SeRestorePrivilege');
  EnablePrivilegeNamed('SeTakeOwnershipPrivilege');
  l := TStringList.Create;
  try
    if Tree or (Op = pfoReset) then
      ListTree(Root, Op = pfoReset, l)
    else
      l.Add('');
    // luôn sao lưu trước khi sửa
    if not Plan then
    begin
      BackupFile := PermBackupDir + FormatDateTime('yyyymmdd-hhnnss', Now) + '_' +
        SafeFileName(ExtractFileName(ExcludeTrailingPathDelimiter(Root))) + '_' + IntToStr(Ord(Op)) + '.tfaacl';
      if not PermBackup(Root, BackupFile, Op = pfoReset, False, cnt, e) and (Op <> pfoTakeOwn) then
      begin
        Err := _('Không sao lưu được quyền trước khi sửa – đã dừng: ') + e;
        Exit;
      end;
    end;
    for i := 0 to l.Count - 1 do
    begin
      p := FullOf(Root, l[i]);
      cur := '';
      GetSddl(p, OWNER_SECURITY_INFORMATION or DACL_SECURITY_INFORMATION, cur, e);
      d := SddlPart(cur, 'D');
      changed := False;
      case Op of
        pfoInherit:
          if Pos('P', DaclFlags(d)) > 0 then
          begin
            nw := 'D:' + StringReplace(DaclFlags(d), 'P', '', []) + Copy(SddlRemoveInherited(d), 3 + Length(DaclFlags(d)), MaxInt);
            changed := True;
            if not Plan and not SetSddl(p, nw, False, e) then
              Note(p, '', '', e)
            else
              Note(p, SddlSummary(cur), _('kế thừa bật'), '');
          end;
        pfoReset:
          if l[i] <> '' then
          begin
            // bỏ mọi quyền ghi trực tiếp + bật kế thừa → chỉ còn quyền kế thừa từ thư mục cha
            if (SddlRemoveInherited(d) <> 'D:' + DaclFlags(d)) or (Pos('P', DaclFlags(d)) > 0) then
            begin
              changed := True;
              if not Plan and not SetSddl(p, 'D:AI', False, e) then
                Note(p, '', '', e)
              else
                Note(p, SddlSummary(cur), _('chỉ quyền kế thừa'), '');
            end;
          end;
        pfoOrphans:
          begin
            aces := AceList(d);
            nw := 'D:' + DaclFlags(d);
            a := '';
            for sid in aces do
            begin
              if not AceIsInherited(sid) and (Pos('S-1-5-21-', AceSid(sid)) = 1) then
                case SidOrphanState(AceSid(sid), ServerOfPath(p)) of
                  1:
                    begin
                      a := a + AceSid(sid) + ' ';
                      Continue;
                    end;
                  -1:
                    begin
                      // không xác định được (mất kết nối domain…) – dừng, không xoá nhầm quyền đang dùng
                      Err := Format(_('Không xác định được tài khoản %s (máy chủ domain / máy chủ file không trả lời) – đã dừng, không xoá gì.'), [AceSid(sid)]);
                      Exit;
                    end;
                end;
              if not AceIsInherited(sid) then
                nw := nw + sid;
            end;
            if a <> '' then
            begin
              changed := True;
              if not Plan and not SetSddl(p, nw, False, e) then
                Note(p, '', '', e)
              else
                Note(p, SddlSummary(cur), _('bỏ ') + Trim(a), '');
            end;
          end;
        pfoTakeOwn:
          begin
            changed := True;
            if Plan then
              Note(p, Copy(SddlPart(cur, 'O'), 3, 80), 'Administrators', '')
            else if not SetOwnerSid(p, 'S-1-5-32-544', e) then
              Note(p, '', '', e)
            else
            begin
              // chủ sở hữu mới đọc / ghi được DACL → cấp Toàn quyền cho Administrators (kế thừa xuống)
              if GetSddl(p, DACL_SECURITY_INFORMATION, cur, e) then
                SetSddl(p, SddlRemoveInherited(SddlPart(cur, 'D')) + '(A;OICI;FA;;;BA)', False, e);
              Note(p, '', 'Administrators', '');
            end;
          end;
      end;
      if changed and not Plan then
        LogFix(IntToStr(Ord(Op)), p, d, '');
    end;
    Result := True;
  finally
    l.Free;
  end;
  {$ENDIF}
end;

end.
