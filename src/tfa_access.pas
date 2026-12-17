{ tFolderAudit – Kiểm tra truy cập (Access check): "Vì sao người X không vào được thư mục Y?". Không LCL.
  • Windows: tài khoản → SID (LookupAccountName, cả tài khoản cục bộ của máy chủ trong \\máy\…) → nhóm (Authz – gồm nhóm AD lồng nhau,
    Everyone, Authenticated Users…, cùng cách tab Effective Access của Windows) → quyền NTFS hiệu lực (AuthzAccessCheck MAXIMUM_ALLOWED)
    + quyền chia sẻ SMB (NetShareGetInfo 502 – đường dẫn \\máy\chia sẻ, hoặc chia sẻ cục bộ chứa thư mục) → quyền hiệu lực = phần chung.
    Không dùng được Authz (máy không vào domain…) → tự tính theo thứ tự ACE (Deny trước, Allow sau) với SID của người + nhóm đọc được.
  • Giải thích: từng mục quyền khớp (cho phép / từ chối, của ai, kế thừa từ thư mục nào), cấp nào chặn (chia sẻ hay NTFS), thư mục cha
    chặn kế thừa, đề xuất sửa an toàn (cấp quyền Đọc / Sửa – tfa_permfix.PermGrant, tự sao lưu trước).
  • Linux / NAS: uid + các gid của tài khoản (lệnh id) so với ACL POSIX / quyền chủ – nhóm – người khác. }
unit tfa_access;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_acl;

type
  TAccessLevel = (lvNone, lvList, lvRead, lvWrite, lvModify, lvFull);

  TAccessCause = record
    Layer: string;        // 'share' | 'ntfs'
    Sid, Account: string;
    Allow: Boolean;
    Mask: LongWord;
    IsInherited: Boolean;
    FromPath: string;     // ACE kế thừa: thư mục gốc đặt ra quyền này
  end;
  TAccessCauseArray = array of TAccessCause;

  TAccessResult = record
    Ok: Boolean;
    Err: string;
    Account, UserSid, UserName: string;
    Groups: TStringArray;          // tên các nhóm (để hiện)
    Path: string;
    ShareUnc: string;              // \\máy\chia sẻ áp dụng ('' = truy cập cục bộ / không có chia sẻ)
    HasShare: Boolean;             // đọc được quyền chia sẻ
    ShareMask, NtfsMask, Effective: LongWord;
    Level, ShareLevel, NtfsLevel: TAccessLevel;
    BlockedBy: string;             // '' · 'share' · 'ntfs' · 'deny'
    DenyCause: Integer;            // chỉ số Causes của mục Từ chối gây chặn (-1)
    Causes: TAccessCauseArray;
    Protected: Boolean;            // thư mục chặn kế thừa
    Exact: Boolean;                // True = Authz (chính xác như Windows); False = tự tính
    Verdict, Advice: string;
    CanGrant: Boolean;             // có thể sửa bằng cách cấp quyền NTFS cho người này
    Notes: TStringArray;
  end;

function AccessCheck(const Account, Path: string): TAccessResult;
{ tên tài khoản → SID (Windows; Server = máy chủ của \\máy\… để tìm cả tài khoản cục bộ của máy đó) / uid (Linux) }
function AccountToSid(const Account, Server: string; out Sid: string): Boolean;
function AccessLevelOf(Mask: LongWord): TAccessLevel;
function AccessLevelName(L: TAccessLevel): string;
function AccessText(const R: TAccessResult): string;
function AccessJson(const R: TAccessResult): string;
{ ổ mạng ánh xạ (Z:\…) → \\máy chủ\chia sẻ\…; không phải ổ ánh xạ thì giữ nguyên }
function MappedToUnc(const P: string): string;
{ chia sẻ SMB cục bộ chứa thư mục: Name = tên chia sẻ, Local = đường dẫn gốc của chia sẻ }
function LocalShareOf(const Path: string; out Name, Local: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, Process, fpjson, tfa_i18n, tfa_perm, tfa_fmt;

const
  FS_NAME = {$IFDEF WINDOWS}'NTFS'{$ELSE}'ACL'{$ENDIF};   {noi18n}

function AccessLevelOf(Mask: LongWord): TAccessLevel;
  function Has(B: LongWord): Boolean;
  begin
    Result := (Mask and B) = B;
  end;
begin
  if Has(MASK_FULL) then Result := lvFull
  else if Has(MASK_MODIFY) then Result := lvModify
  else if Has(MASK_READ) and ((Mask and (FILE_WRITE_DATA_ or FILE_APPEND_DATA_)) <> 0) then Result := lvWrite
  else if Has(MASK_READ) then Result := lvRead
  else if (Mask and (FILE_READ_DATA_ or FILE_EXECUTE_)) <> 0 then Result := lvList
  else Result := lvNone;
end;

function AccessLevelName(L: TAccessLevel): string;
begin
  case L of
    lvFull: Result := _('Toàn quyền');
    lvModify: Result := _('Sửa (đọc, ghi, xoá)');
    lvWrite: Result := _('Đọc + Ghi (không xoá)');
    lvRead: Result := _('Chỉ đọc');
    lvList: Result := _('Chỉ xem danh sách');
  else
    Result := _('Không vào được');
  end;
end;

procedure Note(var R: TAccessResult; const S: string);
begin
  SetLength(R.Notes, Length(R.Notes) + 1);
  R.Notes[High(R.Notes)] := S;
end;

procedure AddCause(var R: TAccessResult; const Layer: string; const E: TAclEntry; const Acc, From: string);
var
  c: TAccessCause;
begin
  c.Layer := Layer;
  c.Sid := E.Sid;
  c.Account := Acc;
  c.Allow := E.Allow;
  c.Mask := E.Mask;
  c.IsInherited := (E.Flags and ACE_INHERITED) <> 0;
  c.FromPath := From;
  SetLength(R.Causes, Length(R.Causes) + 1);
  R.Causes[High(R.Causes)] := c;
end;

function InList(const S: string; const L: TStringArray): Boolean;
var
  x: string;
begin
  for x in L do
    if SameText(x, S) then
      Exit(True);
  Result := False;
end;

{ đánh giá DACL theo thứ tự (Windows): Deny chặn các bit chưa được cho, Allow cho các bit chưa bị chặn }
function EvalAcl(const E: TAclEntryArray; const Ids: TStringArray; out Denied: LongWord): LongWord;
var
  x: TAclEntry;
begin
  Result := 0;
  Denied := 0;
  for x in E do
  begin
    if (x.Flags and ACE_INHERIT_ONLY) <> 0 then
      Continue;
    if not InList(x.Sid, Ids) then
      Continue;
    if x.Allow then
      Result := Result or (x.Mask and not Denied)
    else
      Denied := Denied or (x.Mask and not Result);
  end;
end;

{ POSIX: chủ → chỉ mục chủ; nếu không: hợp các nhóm / người có tên khớp; không có thì "người khác" (Everyone) }
function EvalPosix(const E: TAclEntryArray; const Ids: TStringArray): LongWord;
var
  x: TAclEntry;
  hit: Boolean;
begin
  for x in E do
    if (Pos('uid:', x.Sid) = 1) and InList(x.Sid, Ids) then
      Exit(x.Mask);
  Result := 0;
  hit := False;
  for x in E do
    if (Pos('gid:', x.Sid) = 1) and InList(x.Sid, Ids) then
    begin
      Result := Result or x.Mask;
      hit := True;
    end;
  if hit then
    Exit;
  for x in E do
    if x.Sid = SID_EVERYONE then
      Result := Result or x.Mask;
end;

{ thư mục cha gần nhất đặt quyền (ACE không kế thừa) cho Sid – để chỉ "kế thừa từ …" }
{ thư mục cha (gốc ổ giữ dấu \ – "E:" là thư mục hiện hành của ổ E, không phải gốc) }
function ParentDir(const P: string): string;
var
  x: string;
begin
  x := ExcludeTrailingPathDelimiter(P);
  // \\máy\chia sẻ là gốc – không đi lên "\\máy" / "\"
  if (Copy(x, 1, 2) = '\\') and (Length(x.Split(['\'], TStringSplitOptions.ExcludeEmpty)) <= 2) then
    Exit('');
  Result := ExtractFileDir(x);
  if (Length(Result) = 2) and (Result[2] = ':') then
    Result := Result + PathDelim;
  if (Result = '\') or (Result = '\\') then
    Result := '';
end;

{ thư mục cha gần nhất đặt quyền (ACE không kế thừa) cho Sid – để chỉ "kế thừa từ …" }
function OriginOf(const Path, Sid: string; Allow: Boolean): string;
var
  p, prev, own: string;
  e: TAclEntryArray;
  prot: Boolean;
  err: LongWord;
  x: TAclEntry;
  n: Integer;
begin
  Result := '';
  p := ParentDir(Path);
  prev := '';
  n := 0;
  while (p <> '') and (p <> prev) and (n < 64) do
  begin
    Inc(n);
    if ReadAcl(p, e, own, prot, err) then
    begin
      for x in e do
        if SameText(x.Sid, Sid) and (x.Allow = Allow) and ((x.Flags and ACE_INHERITED) = 0) then
          Exit(p);
      if prot then
        Exit(p);
    end;
    prev := p;
    p := ParentDir(p);
  end;
end;

{$IFDEF WINDOWS}
{$PACKRECORDS C}
type
  TAuthzRequest = record
    DesiredAccess: DWORD;
    PrincipalSelfSid: Pointer;
    ObjectTypeList: Pointer;
    ObjectTypeListLength: DWORD;
    OptionalArguments: Pointer;
  end;
  TAuthzReply = record
    ResultListLength: DWORD;
    GrantedAccessMask: PDWORD;
    SaclEvaluationResults: PDWORD;
    Error: PDWORD;
  end;
  TShareInfo502 = record
    netname: PWideChar;
    stype: DWORD;
    remark: PWideChar;
    permissions, max_uses, current_uses: DWORD;
    path, passwd: PWideChar;
    reserved: DWORD;
    sd: Pointer;
  end;
  PShareInfo502 = ^TShareInfo502;
{$PACKRECORDS DEFAULT}

const
  AUTHZ_RM_FLAG_NO_AUDIT = 1;
  AuthzContextInfoGroupsSids = 2;
  MAXIMUM_ALLOWED_ = $02000000;
  SE_FILE_OBJECT_ = 1;
  OWNER_SI = 1;
  GROUP_SI = 2;
  DACL_SI = 4;

function AuthzInitializeResourceManager(Flags: DWORD; pfnAccessCheck, pfnComputeDynamicGroups, pfnFreeDynamicGroups: Pointer;
  Name: PWideChar; var hRM: THandle): BOOL; stdcall; external 'authz.dll';
function AuthzInitializeContextFromSid(Flags: DWORD; UserSid: Pointer; hRM: THandle; pExpirationTime: Pointer;
  Identifier: Int64; DynamicGroupArgs: Pointer; var hCtx: THandle): BOOL; stdcall; external 'authz.dll';
function AuthzAccessCheck(Flags: DWORD; hCtx: THandle; Request: Pointer; hAuditEvent: THandle; SD: Pointer;
  OptSDs: Pointer; OptCount: DWORD; Reply: Pointer; phResults: Pointer): BOOL; stdcall; external 'authz.dll';
function AuthzGetInformationFromContext(hCtx: THandle; InfoClass: DWORD; BufferSize: DWORD; var SizeRequired: DWORD;
  Buffer: Pointer): BOOL; stdcall; external 'authz.dll';
function AuthzFreeContext(hCtx: THandle): BOOL; stdcall; external 'authz.dll';
function AuthzFreeResourceManager(hRM: THandle): BOOL; stdcall; external 'authz.dll';
function XGetNamedSecurityInfoW(Name: PWideChar; ObjType: DWORD; Info: DWORD; Owner, Group, Dacl, Sacl: PPointer;
  var SD: Pointer): DWORD; stdcall; external 'advapi32' name 'GetNamedSecurityInfoW';
function XConvertStringSidToSidW(S: PWideChar; var Sid: Pointer): BOOL; stdcall; external 'advapi32' name 'ConvertStringSidToSidW';
function XLookupAccountNameW(System, Account: PWideChar; Sid: Pointer; var cbSid: DWORD; Domain: PWideChar;
  var cchDomain: DWORD; var Use: DWORD): BOOL; stdcall; external 'advapi32' name 'LookupAccountNameW';
function XNetShareGetInfo(Server, Net: PWideChar; Level: DWORD; var Buf: Pointer): DWORD; stdcall;
  external 'netapi32' name 'NetShareGetInfo';
function XNetShareEnum(Server: PWideChar; Level: DWORD; var Buf: Pointer; PrefMax: DWORD; var Read, Total: DWORD;
  Resume: PDWORD): DWORD; stdcall; external 'netapi32' name 'NetShareEnum';
function XNetApiBufferFree(Buf: Pointer): DWORD; stdcall; external 'netapi32' name 'NetApiBufferFree';

function XWNetGetConnectionW(Local, Remote: PWideChar; var Len: DWORD): DWORD; stdcall;
  external 'mpr' name 'WNetGetConnectionW';

function MappedToUnc(const P: string): string;
var
  buf: array[0..1023] of WideChar;
  n: DWORD;
begin
  Result := P;
  if (Length(P) < 2) or (P[2] <> ':') then
    Exit;
  n := Length(buf);
  if XWNetGetConnectionW(PWideChar(UnicodeString(Copy(P, 1, 2))), @buf[0], n) = 0 then
    Result := NormDir(UTF8Encode(UnicodeString(PWideChar(@buf[0]))) + Copy(P, 3, MaxInt));
end;

function NameToSid(const Account, Server: string; out Sid: string): Boolean;
var
  buf: array[0..255] of Byte;
  dom: array[0..255] of WideChar;
  cb, cd, use: DWORD;
  srv: UnicodeString;
  ps: PWideChar;
begin
  Result := False;
  Sid := '';
  if Pos('S-1-', UpperCase(Account)) = 1 then
  begin
    Sid := UpperCase(Account);
    Exit(True);
  end;
  srv := UnicodeString(Server);
  ps := nil;
  if srv <> '' then
    ps := PWideChar(srv);
  cb := SizeOf(buf);
  cd := Length(dom);
  if not XLookupAccountNameW(ps, PWideChar(UnicodeString(Account)), @buf[0], cb, @dom[0], cd, use) then
  begin
    if ps = nil then
      Exit;
    cb := SizeOf(buf);
    cd := Length(dom);
    if not XLookupAccountNameW(nil, PWideChar(UnicodeString(Account)), @buf[0], cb, @dom[0], cd, use) then
      Exit;
  end;
  Sid := SidPtrToStr(@buf[0]);
  Result := Sid <> '';
end;

{ \\máy\chia sẻ\… → máy, chia sẻ, phần còn lại }
function SplitUnc(const P: string; out Srv, Share: string): Boolean;
var
  s: string;
  i: Integer;
begin
  Result := False;
  Srv := '';
  Share := '';
  if Copy(P, 1, 2) <> '\\' then
    Exit;
  s := Copy(P, 3, MaxInt);
  i := Pos('\', s);
  if i = 0 then
    Exit;
  Srv := Copy(s, 1, i - 1);
  s := Copy(s, i + 1, MaxInt);
  i := Pos('\', s);
  if i = 0 then
    Share := s
  else
    Share := Copy(s, 1, i - 1);
  Result := (Srv <> '') and (Share <> '') and (Srv <> '?') and (Srv <> '.');
end;

{ SD của chia sẻ: trả nil nếu không có / không đọc được (Buf phải giải phóng bằng NetApiBufferFree) }
function ShareSd(const Srv, Share: string; out Buf: Pointer): Pointer;
var
  ws: UnicodeString;
  ps: PWideChar;
begin
  Result := nil;
  Buf := nil;
  ws := UnicodeString(Srv);
  ps := nil;
  if ws <> '' then
    ps := PWideChar(ws);
  if XNetShareGetInfo(ps, PWideChar(UnicodeString(Share)), 502, Buf) = 0 then
    Result := PShareInfo502(Buf)^.sd;
end;

{ chia sẻ cục bộ chứa thư mục (đường dẫn dài nhất) }
function LocalShareOf(const Path: string; out Name, Local: string): Boolean;
var
  buf: Pointer;
  rd, tot: DWORD;
  p: PShareInfo502;
  i: Integer;
  sp, best: string;
begin
  Result := False;
  Name := '';
  Local := '';
  best := '';
  buf := nil;
  if XNetShareEnum(nil, 502, buf, DWORD(-1), rd, tot, nil) <> 0 then
  begin
    if buf <> nil then
      XNetApiBufferFree(buf);
    Exit;
  end;
  try
    p := buf;
    for i := 0 to Integer(rd) - 1 do
    begin
      if ((p^.stype and $FF) = 0) and (p^.path <> nil) then
      begin
        sp := ExcludeTrailingPathDelimiter(UTF8Encode(UnicodeString(p^.path)));
        if (sp <> '') and ((SameText(sp, ExcludeTrailingPathDelimiter(Path))) or
          AnsiStartsText(IncludeTrailingPathDelimiter(sp), IncludeTrailingPathDelimiter(Path))) and
          (Length(sp) > Length(best)) and (RightStr(UTF8Encode(UnicodeString(p^.netname)), 1) <> '$') then
        begin
          best := sp;
          Name := UTF8Encode(UnicodeString(p^.netname));
          Local := sp;
        end;
      end;
      Inc(p);
    end;
  finally
    XNetApiBufferFree(buf);
  end;
  Result := Name <> '';
end;

function AuthzMask(hCtx: THandle; SD: Pointer; out Mask: LongWord): Boolean;
var
  req: TAuthzRequest;
  rep: TAuthzReply;
  granted, sacl, e: DWORD;
begin
  FillChar(req, SizeOf(req), 0);
  req.DesiredAccess := MAXIMUM_ALLOWED_;
  FillChar(rep, SizeOf(rep), 0);
  granted := 0;
  sacl := 0;
  e := 0;
  rep.ResultListLength := 1;
  rep.GrantedAccessMask := @granted;
  rep.SaclEvaluationResults := @sacl;
  rep.Error := @e;
  Result := AuthzAccessCheck(0, hCtx, @req, 0, SD, nil, 0, @rep, nil);
  Mask := granted;
end;
{$ENDIF}

function AccountToSid(const Account, Server: string; out Sid: string): Boolean;
{$IFDEF UNIX}
var
  o: string;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  Result := NameToSid(Account, Server, Sid);
  {$ELSE}
  Sid := '';
  o := '';
  try
    Result := RunCommand('id', ['-u', Account], o, [poNoConsole]) and (StrToIntDef(Trim(o), -1) >= 0);
  except
    Result := False;
  end;
  if Result then
    Sid := 'uid:' + Trim(o);
  {$ENDIF}
end;

{$IFDEF UNIX}
function RunOut(const Exe: string; const Args: array of string; out S: string): Boolean;
begin
  S := '';
  try
    Result := RunCommand(Exe, Args, S, [poNoConsole]);
  except
    Result := False;
  end;
  S := Trim(S);
end;
{$ENDIF}

function AccessCheck(const Account, Path: string): TAccessResult;
var
  ids: TStringArray;
  e: TAclEntryArray;
  own: string;
  err: LongWord;
  x: TAclEntry;
  denied: LongWord;
  i: Integer;
  info: TPrincipalInfo;
  srv, share, acc: string;
  {$IFDEF WINDOWS}
  hRM, hCtx: THandle;
  psid: Pointer;
  need: DWORD;
  gbuf: array of Byte;
  cnt: DWORD;
  ent: PByte;
  sd, sbuf: Pointer;
  m: LongWord;
  locName, locPath: string;
  shareAcl: TAclEntryArray;
  {$ENDIF}
  {$IFDEF UNIX}
  s, g: string;
  {$ENDIF}

  procedure AddId(const S: string);
  begin
    if (S <> '') and not InList(S, ids) then
    begin
      SetLength(ids, Length(ids) + 1);
      ids[High(ids)] := S;
    end;
  end;

begin
  Result := Default(TAccessResult);
  Result.DenyCause := -1;
  Result.Account := Trim(Account);
  Result.Path := ExcludeTrailingPathDelimiter(Trim(Path));
  if (Length(Result.Path) = 2) and (Result.Path[2] = ':') then
    Result.Path := Result.Path + PathDelim;
  ids := nil;
  if Result.Account = '' then
  begin
    Result.Err := _('Nhập tài khoản cần kiểm tra (VD CONGTY\lan.nguyen, lan.nguyen hoặc tên nhóm).');
    Exit;
  end;
  if not DirectoryExists(Result.Path) and not FileExists(Result.Path) then
  begin
    Result.Err := Format(_('Không thấy thư mục %s'), [Result.Path]);
    Exit;
  end;
  srv := '';
  share := '';
  {$IFDEF WINDOWS}
  // ổ mạng ánh xạ (Z:) → \\máy\chia sẻ để tính cả quyền chia sẻ
  Result.Path := MappedToUnc(Result.Path);
  SplitUnc(Result.Path, srv, share);
  if srv <> '' then
    Note(Result, _('Thư mục trên máy chủ khác: nhóm của tài khoản được đọc từ máy này (domain) – nhóm cục bộ của máy chủ có thể chưa tính đủ.'));
  if not NameToSid(Result.Account, srv, Result.UserSid) then
  begin
    Result.Err := Format(_('Không tìm thấy tài khoản "%s" (thử dạng MIEN\tên, tên@mien hoặc tên nhóm).'), [Result.Account]);
    Exit;
  end;
  info := ResolveSid(Result.UserSid, srv);
  Result.UserName := IfThen(info.Display <> '', info.Display + ' (' + info.Account + ')', IfThen(info.Account <> '', info.Account, Result.Account));
  AddId(Result.UserSid);
  // nhóm: Authz (nhóm AD lồng nhau, Everyone, Authenticated Users…)
  hRM := 0;
  hCtx := 0;
  psid := nil;
  if AuthzInitializeResourceManager(AUTHZ_RM_FLAG_NO_AUDIT, nil, nil, nil, nil, hRM) and
    XConvertStringSidToSidW(PWideChar(UnicodeString(Result.UserSid)), psid) and
    AuthzInitializeContextFromSid(0, psid, hRM, nil, 0, nil, hCtx) then
  begin
    Result.Exact := True;
    need := 0;
    AuthzGetInformationFromContext(hCtx, AuthzContextInfoGroupsSids, 0, need, nil);
    if need > 0 then
    begin
      SetLength(gbuf, need);
      if AuthzGetInformationFromContext(hCtx, AuthzContextInfoGroupsSids, need, need, @gbuf[0]) then
      begin
        cnt := PDWORD(@gbuf[0])^;
        ent := @gbuf[SizeOf(Pointer)];
        for i := 0 to Integer(cnt) - 1 do
        begin
          AddId(SidPtrToStr(PPointer(ent)^));
          Inc(ent, 2 * SizeOf(Pointer));
        end;
      end;
    end;
  end
  else
  begin
    // dự phòng: người + nhóm chung
    AddId(SID_EVERYONE);
    AddId(SID_AUTH_USERS);
    AddId(SID_BUILTIN_USERS);
    Note(Result, _('Không lấy được danh sách nhóm đầy đủ (máy không liên lạc được với domain?) – kết quả tính theo người dùng, Everyone, Authenticated Users, Users.'));
  end;
  // NTFS
  sd := nil;
  if XGetNamedSecurityInfoW(PWideChar(UnicodeString(Result.Path)), SE_FILE_OBJECT_, OWNER_SI or GROUP_SI or DACL_SI,
    nil, nil, nil, nil, sd) = 0 then
  begin
    if Result.Exact and AuthzMask(hCtx, sd, m) then
      Result.NtfsMask := m
    else
      Result.Exact := False;
    LocalFree(HLOCAL(sd));
  end
  else
    Note(Result, _('Không đọc được quyền NTFS của thư mục bằng tài khoản đang chạy tFolderAudit.'));
  // chia sẻ
  sbuf := nil;
  if share <> '' then
    sd := ShareSd(srv, share, sbuf)
  else if LocalShareOf(Result.Path, locName, locPath) then
  begin
    share := locName;
    sd := ShareSd('', share, sbuf);
  end
  else
    sd := nil;
  if share <> '' then
    Result.ShareUnc := '\\' + IfThen(srv <> '', srv, SysUtils.GetEnvironmentVariable('COMPUTERNAME')) + '\' + share;
  if sd <> nil then
  begin
    Result.HasShare := True;
    if not (Result.Exact and AuthzMask(hCtx, sd, Result.ShareMask)) then
      Result.ShareMask := EvalAcl(AclFromSecurityDescriptor(sd), ids, denied);
    shareAcl := AclFromSecurityDescriptor(sd);
    for x in shareAcl do
      if InList(x.Sid, ids) then
        AddCause(Result, 'share', x, ResolveSid(x.Sid, srv).Account, '');
  end
  else if share <> '' then
    Note(Result, Format(_('Không đọc được quyền chia sẻ %s (cần quyền quản trị trên máy chủ) – chỉ tính quyền NTFS.'), [share]));
  if sbuf <> nil then
    XNetApiBufferFree(sbuf);
  if hCtx <> 0 then
    AuthzFreeContext(hCtx);
  if hRM <> 0 then
    AuthzFreeResourceManager(hRM);
  if psid <> nil then
    LocalFree(HLOCAL(psid));
  {$ENDIF}
  {$IFDEF UNIX}
  acc := Result.Account;
  if Pos('\', acc) > 0 then
    acc := Copy(acc, Pos('\', acc) + 1, MaxInt);
  if not RunOut('id', ['-u', acc], s) or (StrToIntDef(s, -1) < 0) then
  begin
    Result.Err := Format(_('Không tìm thấy tài khoản "%s" (thử dạng MIEN\tên, tên@mien hoặc tên nhóm).'), [Result.Account]);
    Exit;
  end;
  Result.UserSid := 'uid:' + s;
  Result.UserName := acc;
  AddId(Result.UserSid);
  if RunOut('id', ['-G', acc], s) then
    for g in s.Split([' ']) do
      if g <> '' then
        AddId('gid:' + g);
  AddId(SID_EVERYONE);
  Result.Exact := True;
  {$ENDIF}
  // giải thích: các mục quyền NTFS khớp người / nhóm
  if ReadAcl(Result.Path, e, own, Result.Protected, err) then
  begin
    {$IFDEF UNIX}
    Result.NtfsMask := EvalPosix(e, ids);
    {$ELSE}
    if not Result.Exact then
      Result.NtfsMask := EvalAcl(e, ids, denied);
    {$ENDIF}
    for x in e do
      if InList(x.Sid, ids) and ((x.Flags and ACE_INHERIT_ONLY) = 0) then
        AddCause(Result, 'ntfs', x, ResolveSid(x.Sid, srv).Account,
          IfThen((x.Flags and ACE_INHERITED) <> 0, OriginOf(Result.Path, x.Sid, x.Allow), ''));
  end;
  // nhóm (để hiện)
  for i := 0 to High(ids) do
    if (ids[i] <> Result.UserSid) and (Length(Result.Groups) < 60) then
    begin
      SetLength(Result.Groups, Length(Result.Groups) + 1);
      Result.Groups[High(Result.Groups)] := ResolveSid(ids[i], srv).Account;
      if Result.Groups[High(Result.Groups)] = '' then
        Result.Groups[High(Result.Groups)] := ids[i];
    end;
  // kết luận
  Result.NtfsLevel := AccessLevelOf(Result.NtfsMask);
  if Result.HasShare then
  begin
    Result.ShareLevel := AccessLevelOf(Result.ShareMask);
    Result.Effective := Result.NtfsMask and Result.ShareMask;
  end
  else
    Result.Effective := Result.NtfsMask;
  Result.Level := AccessLevelOf(Result.Effective);
  // mục Từ chối đang chặn
  // mục Từ chối chỉ tính là "đang chặn" khi các quyền nó chặn thật sự thiếu trong kết quả
  for i := 0 to High(Result.Causes) do
    if not Result.Causes[i].Allow and (Result.Level < lvFull) and
      ((Result.Causes[i].Mask and (FILE_READ_DATA_ or FILE_WRITE_DATA_ or DELETE_) and not Result.Effective) <> 0) then
    begin
      Result.DenyCause := i;
      Break;
    end;
  if Result.HasShare and (Result.ShareLevel < Result.NtfsLevel) then
    Result.BlockedBy := 'share'
  else if Result.DenyCause >= 0 then
    Result.BlockedBy := 'deny'
  else if Result.Level < lvModify then
    Result.BlockedBy := 'ntfs';
  acc := IfThen(Result.UserName <> '', Result.UserName, Result.Account);
  Result.Verdict := Format(_('%s: %s'), [acc, AccessLevelName(Result.Level)]) +
    IfThen(Result.ShareUnc <> '', ' ' + Format(_('(qua chia sẻ %s)'), [Result.ShareUnc]), '');
  if Result.BlockedBy = 'share' then
    Result.Advice := Format(_('Bị giới hạn ở QUYỀN CHIA SẺ: chia sẻ chỉ cho "%s", còn NTFS cho "%s". Sửa ở quyền chia sẻ (Computer Management › Shared Folders › %s › Share Permissions, hoặc Grant-SmbShareAccess) – thường đặt Everyone / Authenticated Users = Full Control ở chia sẻ và phân quyền chi tiết bằng NTFS.'),
      [AccessLevelName(Result.ShareLevel), AccessLevelName(Result.NtfsLevel), share])
  else if Result.BlockedBy = 'deny' then
    with Result.Causes[Result.DenyCause] do
      Result.Advice := Format(_('Bị chặn bởi quyền TỪ CHỐI (Deny) "%s" của %s%s. Quyền Từ chối thắng mọi quyền cho phép – bỏ mục Từ chối này, hoặc đưa người dùng ra khỏi nhóm %s.'),
        [MaskName(Mask), Account, IfThen(IsInherited and (FromPath <> ''), ' ' + Format(_('(kế thừa từ %s)'), [FromPath]), ''), Account])
  else if Result.Level = lvNone then
  begin
    Result.Advice := _('Không có mục quyền nào cho người này hoặc nhóm của họ ở thư mục này. Cấp quyền cho NHÓM phòng ban (khuyên dùng) hoặc cấp riêng cho người này bằng nút bên dưới.');
    Result.CanGrant := True;
  end
  else if Result.Level < lvModify then
  begin
    Result.Advice := Format(_('Người này chỉ có "%s". Cần sửa / ghi: cấp quyền Sửa cho nhóm phù hợp hoặc riêng người này.'), [AccessLevelName(Result.Level)]);
    Result.CanGrant := True;
  end
  else
    Result.Advice := _('Người này vào được. Nếu vẫn báo "Access denied": đăng xuất / đăng nhập lại (nhóm mới chỉ có hiệu lực ở phiên đăng nhập mới), hoặc kiểm tra file đang bị khoá / thuộc tính Chỉ đọc.');
  if Result.Protected then
    Note(Result, _('Thư mục này đang CHẶN KẾ THỪA – quyền thêm ở thư mục cha không áp dụng xuống đây.'));
  if not Result.Exact then
    Note(Result, _('Kết quả tự tính theo thứ tự mục quyền (không dùng được Windows Authz).'));
  Result.Ok := True;
end;

function AccessText(const R: TAccessResult): string;
var
  sb: TStringList;
  c: TAccessCause;
  s, g: string;
begin
  sb := TStringList.Create;
  try
    if not R.Ok then
    begin
      sb.Add(R.Err);
      Exit(sb.Text);
    end;
    sb.Add(R.Path);
    sb.Add(R.Verdict);
    if R.HasShare then
      sb.Add(Format(_('  Quyền chia sẻ: %s · Quyền %s: %s · Thực tế: %s'), [AccessLevelName(R.ShareLevel), FS_NAME,
        AccessLevelName(R.NtfsLevel), AccessLevelName(R.Level)]))
    else
      sb.Add(Format(_('  Quyền %s: %s'), [FS_NAME, AccessLevelName(R.NtfsLevel)]));
    sb.Add('  ' + R.Advice);
    for c in R.Causes do
      sb.Add(Format('  [%s] %s %s – %s%s', [IfThen(c.Layer = 'share', _('chia sẻ'), FS_NAME),
        IfThen(c.Allow, _('Cho phép'), _('TỪ CHỐI')), MaskName(c.Mask), c.Account,
        IfThen(c.IsInherited, ' · ' + _('kế thừa') + IfThen(c.FromPath <> '', ' ' + c.FromPath, ''), '')]));
    if Length(R.Groups) > 0 then
    begin
      s := '';
      for g in R.Groups do
        s := s + IfThen(s <> '', ', ', '') + g;
      sb.Add('  ' + _('Nhóm: ') + s);
    end;
    for s in R.Notes do
      sb.Add('  ! ' + s);
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function AccessJson(const R: TAccessResult): string;
var
  o, x: TJSONObject;
  a: TJSONArray;
  c: TAccessCause;
  s: string;
begin
  o := TJSONObject.Create;
  try
    o.Add('ok', R.Ok);
    if not R.Ok then
    begin
      o.Add('error', R.Err);
      Exit(o.AsJSON);
    end;
    o.Add('path', R.Path);
    o.Add('account', R.Account);
    o.Add('sid', R.UserSid);
    o.Add('name', R.UserName);
    o.Add('access', AccessLevelName(R.Level));
    o.Add('ntfs', AccessLevelName(R.NtfsLevel));
    if R.HasShare then
      o.Add('share', AccessLevelName(R.ShareLevel));
    if R.ShareUnc <> '' then
      o.Add('share_path', R.ShareUnc);
    o.Add('blocked_by', R.BlockedBy);
    o.Add('verdict', R.Verdict);
    o.Add('advice', R.Advice);
    o.Add('exact', R.Exact);
    o.Add('inheritance_blocked', R.Protected);
    a := TJSONArray.Create;
    o.Add('entries', a);
    for c in R.Causes do
    begin
      x := TJSONObject.Create;
      x.Add('layer', c.Layer);
      x.Add('account', c.Account);
      x.Add('allow', c.Allow);
      x.Add('rights', MaskName(c.Mask));
      x.Add('inherited', c.IsInherited);
      if c.FromPath <> '' then
        x.Add('from', c.FromPath);
      a.Add(x);
    end;
    a := TJSONArray.Create;
    o.Add('groups', a);
    for s in R.Groups do
      a.Add(s);
    a := TJSONArray.Create;
    o.Add('notes', a);
    for s in R.Notes do
      a.Add(s);
    Result := o.FormatJSON([foSingleLineArray], 1);
  finally
    o.Free;
  end;
end;

{$IFNDEF WINDOWS}
function MappedToUnc(const P: string): string;
begin
  Result := P;
end;

function LocalShareOf(const Path: string; out Name, Local: string): Boolean;
begin
  Name := '';
  Local := '';
  Result := False;
end;
{$ENDIF}

end.
