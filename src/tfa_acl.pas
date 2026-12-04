{ tFolderAudit – đọc phân quyền (CHỈ ĐỌC, không bao giờ sửa quyền).
  Windows: DACL + chủ sở hữu (GetNamedSecurityInfoW), tên tài khoản (LookupAccountSidW),
  thành viên nhóm cục bộ / BUILTIN (NetLocalGroupGetMembers), nhóm domain lồng nhau qua LDAP
  (LDAP_MATCHING_RULE_IN_CHAIN 1.2.840.113556.1.4.1941), thông tin người dùng AD (displayName, department…).
  Linux / macOS: quy đổi quyền POSIX (chủ / nhóm / người khác) thành mục quyền để chạy thử giao diện & báo cáo. }
unit tfa_acl;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  // quyền NTFS (access mask)
  FILE_READ_DATA_ = $0001;        // = liệt kê thư mục
  FILE_WRITE_DATA_ = $0002;       // = tạo file
  FILE_APPEND_DATA_ = $0004;      // = tạo thư mục con
  FILE_READ_EA_ = $0008;
  FILE_WRITE_EA_ = $0010;
  FILE_EXECUTE_ = $0020;          // = duyệt thư mục
  FILE_DELETE_CHILD_ = $0040;
  FILE_READ_ATTRIBUTES_ = $0080;
  FILE_WRITE_ATTRIBUTES_ = $0100;
  DELETE_ = $00010000;
  READ_CONTROL_ = $00020000;
  WRITE_DAC_ = $00040000;
  WRITE_OWNER_ = $00080000;
  SYNCHRONIZE_ = $00100000;
  GENERIC_ALL_ = $10000000;
  GENERIC_EXECUTE_ = $20000000;
  GENERIC_WRITE_ = $40000000;
  GENERIC_READ_ = LongWord($80000000);

  MASK_FULL = $001F01FF;
  MASK_MODIFY = $001301BF;
  MASK_READEXEC = $001200A9;
  MASK_READ = $00120089;
  MASK_WRITE = $00100116;
  MASK_ANYWRITE = FILE_WRITE_DATA_ or FILE_APPEND_DATA_ or FILE_WRITE_EA_ or FILE_DELETE_CHILD_ or
    FILE_WRITE_ATTRIBUTES_ or DELETE_ or WRITE_DAC_ or WRITE_OWNER_;

  // cờ kế thừa của mục quyền
  ACE_OBJECT_INHERIT = $01;       // áp dụng cho file con
  ACE_CONTAINER_INHERIT = $02;    // áp dụng cho thư mục con
  ACE_NO_PROPAGATE = $04;
  ACE_INHERIT_ONLY = $08;         // không áp dụng cho chính thư mục này
  ACE_INHERITED = $10;

  // SID đặc biệt
  SID_EVERYONE = 'S-1-1-0';
  SID_AUTH_USERS = 'S-1-5-11';
  SID_BUILTIN_USERS = 'S-1-5-32-545';

type
  TAclEntry = record
    Sid: string;
    Allow: Boolean;
    Mask: LongWord;      // đã quy đổi quyền chung (GENERIC_*) sang quyền file
    Flags: Byte;
  end;
  TAclEntryArray = array of TAclEntry;

  { mục kiểm toán (SACL – thẻ Auditing trong Advanced Security Settings) }
  TAuditEntry = record
    Sid: string;
    Mask: LongWord;
    Flags: Byte;         // ACE flags: $40 thành công, $80 thất bại, $10 kế thừa, 1/2/4/8 phạm vi áp dụng
  end;
  TAuditEntryArray = array of TAuditEntry;

  TPrincipalKind = (pkUnknown, pkUser, pkGroup, pkWellKnown, pkComputer);

  TPrincipalInfo = record
    Account: string;     // DOMAIN\tên
    Name: string;        // tên ngắn (sAMAccountName)
    Display: string;     // họ tên (AD displayName)
    Dept: string;        // phòng ban (AD department)
    Kind: TPrincipalKind;
    Disabled: Boolean;
    Resolved: Boolean;   // giải được tên (False = SID mồ côi)
  end;

  TMemberRec = record
    Sid: string;
    Info: TPrincipalInfo;
  end;
  TMemberArray = array of TMemberRec;

{ Đọc DACL + chủ sở hữu. Err = mã lỗi Win32 (0 = OK). }
function ReadAcl(const Path: string; out Entries: TAclEntryArray; out OwnerSid: string; out Protected: Boolean;
  out Err: LongWord): Boolean;
{ chỉ chủ sở hữu (nhanh hơn ReadAcl) – dùng cho thống kê dung lượng theo chủ sở hữu }
function ReadOwner(const Path: string; out OwnerSid: string): Boolean;
{ SACL (Auditing) – cần SeSecurityPrivilege (quyền Admin); Err = 1314 nếu thiếu quyền }
function ReadSacl(const Path: string; out Entries: TAuditEntryArray; out Err: LongWord): Boolean;
{ chính sách kiểm toán hệ thống "Audit File System": -1 không rõ, 0 tắt, bit 1 thành công, bit 2 thất bại }
function FileSystemAuditPolicy: Integer;
{ DACL trong một security descriptor tuyệt đối/tự tương đối (VD quyền chia sẻ SMB từ NetShareEnum mức 502) }
function AclFromSecurityDescriptor(SD: Pointer): TAclEntryArray;
{ SID nhị phân → chuỗi S-1-… ('' nếu lỗi / không phải Windows) }
function SidPtrToStr(Sid: Pointer): string;
function ResolveSid(const Sid, Server: string): TPrincipalInfo;
{ Thành viên TRỰC TIẾP (nhóm cục bộ) hoặc TẤT CẢ người dùng lồng nhau (nhóm domain qua LDAP).
  AllUsers = True nếu danh sách đã là người dùng cuối (không cần mở tiếp). }
function GroupMembers(const Sid: string; const Info: TPrincipalInfo; const Server: string;
  out AllUsers: Boolean): TMemberArray;
function MapGeneric(Mask: LongWord): LongWord;
function IsAdminLikeSid(const Sid: string): Boolean;
function IsImplicitAllUsersSid(const Sid: string): Boolean;
function ServerOfPath(const Path: string): string;
function LdapAvailable: Boolean;

var
  { False = không tra Active Directory (chỉ LookupAccountSid + nhóm cục bộ) – tuỳ chọn "Không tra AD" / --no-ldap }
  AclUseLdap: Boolean = True;
  { giới hạn để không tạo tải lớn lên máy chủ AD }
  AclLdapTimeoutSec: Integer = 15;
  AclLdapSizeLimit: Integer = 5000;
  AclLdapQueries: Integer = 0;     // đếm số truy vấn LDAP (ghi vào báo cáo)

implementation

{$IFDEF WINDOWS}
uses
  Windows, tfa_sys;
{$ELSE}
uses
  BaseUnix, tfa_sys;
{$ENDIF}

function MapGeneric(Mask: LongWord): LongWord;
begin
  Result := Mask and $0FFFFFFF;
  if (Mask and GENERIC_ALL_) <> 0 then
    Result := Result or MASK_FULL;
  if (Mask and GENERIC_READ_) <> 0 then
    Result := Result or MASK_READ;
  if (Mask and GENERIC_WRITE_) <> 0 then
    Result := Result or MASK_WRITE or READ_CONTROL_;
  if (Mask and GENERIC_EXECUTE_) <> 0 then
    Result := Result or $001200A0;
end;

function SidRid(const Sid: string): string;
var
  k: Integer;
begin
  k := LastDelimiter('-', Sid);
  Result := Copy(Sid, k + 1, MaxInt);
end;

function IsDomainSid(const Sid: string): Boolean;
begin
  Result := Copy(Sid, 1, 9) = 'S-1-5-21-';
end;

function IsAdminLikeSid(const Sid: string): Boolean;
var
  r: string;
begin
  if (Sid = 'S-1-5-18') or (Sid = 'S-1-5-19') or (Sid = 'S-1-5-20') or   // SYSTEM, LOCAL/NETWORK SERVICE
    (Sid = 'S-1-3-0') or (Sid = 'S-1-3-1') or                          // CREATOR OWNER / GROUP
    (Sid = 'S-1-5-32-544') or (Sid = 'S-1-5-32-551') or (Sid = 'S-1-5-32-549') or // Administrators, Backup, Server Operators
    (Copy(Sid, 1, 9) = 'S-1-5-80-') then                               // dịch vụ (TrustedInstaller…)
    Exit(True);
  if IsDomainSid(Sid) then
  begin
    r := SidRid(Sid);
    Result := (r = '500') or (r = '512') or (r = '518') or (r = '519'); // Administrator, Domain/Schema/Enterprise Admins
  end
  else
    Result := False;
end;

function IsImplicitAllUsersSid(const Sid: string): Boolean;
begin
  Result := (Sid = SID_EVERYONE) or (Sid = SID_AUTH_USERS) or (Sid = SID_BUILTIN_USERS) or
    (IsDomainSid(Sid) and (SidRid(Sid) = '513'));   // Domain Users (nhóm chính – LDAP memberOf không trả về)
end;

function ServerOfPath(const Path: string): string;
var
  p: string;
  k: Integer;
begin
  Result := '';
  p := Path;
  if Copy(p, 1, 8) = '\\?\UNC\' then
    p := '\\' + Copy(p, 9, MaxInt);
  if (Copy(p, 1, 2) = '\\') and (Copy(p, 1, 4) <> '\\?\') then
  begin
    p := Copy(p, 3, MaxInt);
    k := Pos('\', p);
    if k > 0 then
      Result := Copy(p, 1, k - 1)
    else
      Result := p;
  end;
end;

{$IFDEF WINDOWS}

type
  PSID_ = Pointer;
  TAceHeader = packed record
    AceType: Byte;
    AceFlags: Byte;
    AceSize: Word;
  end;
  PAceHeader = ^TAceHeader;
  TAclHeader = packed record
    AclRevision: Byte;
    Sbz1: Byte;
    AclSize: Word;
    AceCount: Word;
    Sbz2: Word;
  end;
  PAclHeader = ^TAclHeader;
  TLocalGroupMembersInfo2 = record
    lgrmi2_sid: PSID_;
    lgrmi2_sidusage: DWORD;
    lgrmi2_domainandname: PWideChar;
  end;
  PLocalGroupMembersInfo2 = ^TLocalGroupMembersInfo2;

function XGetNamedSecurityInfoW(pObjectName: PWideChar; ObjectType: DWORD; SecurityInfo: DWORD;
  ppsidOwner, ppsidGroup: PPointer; ppDacl, ppSacl: PPointer; var ppSecurityDescriptor: Pointer): DWORD; stdcall;
  external 'advapi32' name 'GetNamedSecurityInfoW';
function XGetSecurityDescriptorControl(pSD: Pointer; var Control: Word; var Revision: DWORD): BOOL; stdcall;
  external 'advapi32' name 'GetSecurityDescriptorControl';
function XConvertSidToStringSidW(Sid: Pointer; var StringSid: PWideChar): BOOL; stdcall;
  external 'advapi32' name 'ConvertSidToStringSidW';
function XConvertStringSidToSidW(StringSid: PWideChar; var Sid: Pointer): BOOL; stdcall;
  external 'advapi32' name 'ConvertStringSidToSidW';
function XLookupAccountSidW(lpSystemName: PWideChar; Sid: Pointer; Name: PWideChar; var cchName: DWORD;
  ReferencedDomainName: PWideChar; var cchReferencedDomainName: DWORD; var peUse: DWORD): BOOL; stdcall;
  external 'advapi32' name 'LookupAccountSidW';
function XGetLengthSid(Sid: Pointer): DWORD; stdcall; external 'advapi32' name 'GetLengthSid';
function XNetLocalGroupGetMembers(servername, localgroupname: PWideChar; level: DWORD; var bufptr: Pointer;
  prefmaxlen: DWORD; var entriesread, totalentries: DWORD; resumehandle: PDWORD): DWORD; stdcall;
  external 'netapi32' name 'NetLocalGroupGetMembers';
function XNetApiBufferFree(Buffer: Pointer): DWORD; stdcall; external 'netapi32' name 'NetApiBufferFree';
function XNetUserGetInfo(servername, username: PWideChar; level: DWORD; var bufptr: Pointer): DWORD; stdcall;
  external 'netapi32' name 'NetUserGetInfo';

type
  TUserInfo20 = record
    usri20_name, usri20_full_name, usri20_comment: PWideChar;
    usri20_flags, usri20_user_id: DWORD;
  end;
  PUserInfo20 = ^TUserInfo20;

const
  SE_FILE_OBJECT = 1;
  OWNER_SECURITY_INFORMATION = 1;
  DACL_SECURITY_INFORMATION = 4;
  SE_DACL_PROTECTED = $1000;
  SidTypeUser = 1;
  SidTypeGroup = 2;
  SidTypeDomain = 3;
  SidTypeAlias = 4;
  SidTypeWellKnownGroup = 5;
  SidTypeDeletedAccount = 6;
  SidTypeComputer = 9;

function SidToStr(Sid: Pointer): string;
var
  p: PWideChar;
begin
  Result := '';
  p := nil;
  if (Sid <> nil) and XConvertSidToStringSidW(Sid, p) then
  begin
    Result := UTF8Encode(UnicodeString(p));
    LocalFree(HLOCAL(p));
  end;
end;

function ParseDacl(Dacl: Pointer): TAclEntryArray;
var
  hdr: PAclHeader;
  ace: PAceHeader;
  i, n: Integer;
begin
  Result := nil;
  if Dacl = nil then
    Exit;
  hdr := PAclHeader(Dacl);
  ace := PAceHeader(PByte(Dacl) + SizeOf(TAclHeader));
  n := 0;
  SetLength(Result, hdr^.AceCount);
  for i := 0 to hdr^.AceCount - 1 do
  begin
    // 0 = ACCESS_ALLOWED_ACE, 1 = ACCESS_DENIED_ACE (loại object ACE 5/6 không dùng cho file)
    if ace^.AceType in [0, 1] then
    begin
      Result[n].Allow := ace^.AceType = 0;
      Result[n].Flags := ace^.AceFlags;
      Result[n].Mask := MapGeneric(PDWORD(PByte(ace) + 4)^);
      Result[n].Sid := SidToStr(PByte(ace) + 8);
      Inc(n);
    end;
    ace := PAceHeader(PByte(ace) + ace^.AceSize);
  end;
  SetLength(Result, n);
end;

function XGetSecurityDescriptorDacl(pSD: Pointer; var bPresent: BOOL; var pDacl: Pointer; var bDefaulted: BOOL): BOOL;
  stdcall; external 'advapi32' name 'GetSecurityDescriptorDacl';

function SidPtrToStr(Sid: Pointer): string;
begin
  Result := SidToStr(Sid);
end;

function AclFromSecurityDescriptor(SD: Pointer): TAclEntryArray;
var
  present, def: BOOL;
  dacl: Pointer;
begin
  Result := nil;
  if SD = nil then
    Exit;
  present := False;
  def := False;
  dacl := nil;
  if not XGetSecurityDescriptorDacl(SD, present, dacl, def) then
    Exit;
  if not present or (dacl = nil) then
  begin
    SetLength(Result, 1);   // không có DACL = mọi người toàn quyền
    Result[0].Sid := SID_EVERYONE;
    Result[0].Allow := True;
    Result[0].Mask := MASK_FULL;
    Result[0].Flags := $FF;   // dấu hiệu "không có DACL" (null DACL)
    Exit;
  end;
  Result := ParseDacl(dacl);
end;

function ReadOwner(const Path: string; out OwnerSid: string): Boolean;
var
  sd, owner: Pointer;
  w: UnicodeString;
begin
  OwnerSid := '';
  sd := nil;
  owner := nil;
  w := LongPath(Path);
  Result := XGetNamedSecurityInfoW(PWideChar(w), SE_FILE_OBJECT, OWNER_SECURITY_INFORMATION, @owner, nil, nil, nil, sd) = 0;
  if Result then
  try
    OwnerSid := SidToStr(owner);
  finally
    LocalFree(HLOCAL(sd));
  end;
end;

function ReadAcl(const Path: string; out Entries: TAclEntryArray; out OwnerSid: string; out Protected: Boolean;
  out Err: LongWord): Boolean;
var
  sd, dacl, owner: Pointer;
  w: UnicodeString;
  ctl: Word;
  rev: DWORD;
begin
  Entries := nil;
  OwnerSid := '';
  Protected := False;
  sd := nil;
  dacl := nil;
  owner := nil;
  w := LongPath(Path);
  Err := XGetNamedSecurityInfoW(PWideChar(w), SE_FILE_OBJECT, OWNER_SECURITY_INFORMATION or DACL_SECURITY_INFORMATION,
    @owner, nil, @dacl, nil, sd);
  Result := Err = 0;
  if not Result then
    Exit;
  try
    OwnerSid := SidToStr(owner);
    ctl := 0;
    rev := 0;
    if XGetSecurityDescriptorControl(sd, ctl, rev) then
      Protected := (ctl and SE_DACL_PROTECTED) <> 0;
    if dacl = nil then
    begin
      // DACL rỗng (NULL) = mọi người toàn quyền
      SetLength(Entries, 1);
      Entries[0].Sid := SID_EVERYONE;
      Entries[0].Allow := True;
      Entries[0].Mask := MASK_FULL;
      Entries[0].Flags := ACE_OBJECT_INHERIT or ACE_CONTAINER_INHERIT;
      Exit;
    end;
    Entries := ParseDacl(dacl);
  finally
    LocalFree(HLOCAL(sd));
  end;
end;

function ReadSacl(const Path: string; out Entries: TAuditEntryArray; out Err: LongWord): Boolean;
const
  SACL_SECURITY_INFORMATION_ = 8;
var
  sd, sacl: Pointer;
  w: UnicodeString;
  hdr: PAclHeader;
  ace: PAceHeader;
  i, n: Integer;
begin
  Entries := nil;
  sd := nil;
  sacl := nil;
  w := LongPath(Path);
  Err := XGetNamedSecurityInfoW(PWideChar(w), SE_FILE_OBJECT, SACL_SECURITY_INFORMATION_, nil, nil, nil, @sacl, sd);
  Result := Err = 0;
  if not Result then
    Exit;
  try
    if sacl = nil then
      Exit;
    hdr := PAclHeader(sacl);
    ace := PAceHeader(PByte(sacl) + SizeOf(TAclHeader));
    n := 0;
    SetLength(Entries, hdr^.AceCount);
    for i := 0 to hdr^.AceCount - 1 do
    begin
      if ace^.AceType = 2 then   // SYSTEM_AUDIT_ACE
      begin
        Entries[n].Flags := ace^.AceFlags;
        Entries[n].Mask := MapGeneric(PDWORD(PByte(ace) + 4)^);
        Entries[n].Sid := SidToStr(PByte(ace) + 8);
        Inc(n);
      end;
      ace := PAceHeader(PByte(ace) + ace^.AceSize);
    end;
    SetLength(Entries, n);
  finally
    LocalFree(HLOCAL(sd));
  end;
end;

type
  TAuditPolicyInformation = record
    AuditSubCategoryGuid: TGUID;
    AuditingInformation: ULONG;
    AuditCategoryGuid: TGUID;
  end;
  PAuditPolicyInformation = ^TAuditPolicyInformation;

function XAuditQuerySystemPolicy(pSubCategoryGuids: PGUID; dwPolicyCount: ULONG;
  var ppAuditPolicy: PAuditPolicyInformation): BOOLEAN; stdcall; external 'advapi32' name 'AuditQuerySystemPolicy';
procedure XAuditFree(Buffer: Pointer); stdcall; external 'advapi32' name 'AuditFree';

function FileSystemAuditPolicy: Integer;
const
  // Object Access › File System
  GUID_FILE_SYSTEM: TGUID = '{0CCE921D-69AE-11D9-BED3-505054503030}';
var
  g: TGUID;
  p: PAuditPolicyInformation;
begin
  Result := -1;
  g := GUID_FILE_SYSTEM;
  p := nil;
  try
    if XAuditQuerySystemPolicy(@g, 1, p) and (p <> nil) then
    begin
      Result := Integer(p^.AuditingInformation and 3);
      XAuditFree(p);
    end;
  except
    Result := -1;
  end;
end;

function LookupSid(Sid: Pointer; const Server: string; out Account, Short: string; out Use: DWORD): Boolean;
var
  nm, dm: array[0..511] of WideChar;
  cn, cd: DWORD;
  srv: UnicodeString;
  ps: PWideChar;
begin
  cn := Length(nm);
  cd := Length(dm);
  Use := 0;
  srv := UTF8Decode(Server);
  if srv = '' then ps := nil else ps := PWideChar(srv);
  Result := XLookupAccountSidW(ps, Sid, @nm[0], cn, @dm[0], cd, Use);
  if (not Result) and (ps <> nil) then
  begin
    cn := Length(nm);
    cd := Length(dm);
    Result := XLookupAccountSidW(nil, Sid, @nm[0], cn, @dm[0], cd, Use);
  end;
  if Result then
  begin
    Short := UTF8Encode(UnicodeString(PWideChar(@nm[0])));
    if dm[0] <> #0 then
      Account := UTF8Encode(UnicodeString(PWideChar(@dm[0]))) + '\' + Short
    else
      Account := Short;
  end;
end;

{ ---------- LDAP (wldap32) ---------- }

type
  PLDAP = Pointer;
  PLDAPMessage = Pointer;
  TBerVal = record
    bv_len: ULONG;
    bv_val: PAnsiChar;
  end;
  PBerVal = ^TBerVal;
  PPBerVal = ^PBerVal;

function ldap_initW(HostName: PWideChar; PortNumber: ULONG): PLDAP; cdecl; external 'wldap32' name 'ldap_initW';
function ldap_set_optionW(ld: PLDAP; option: Integer; invalue: Pointer): ULONG; cdecl; external 'wldap32' name 'ldap_set_optionW';
function ldap_bind_sW(ld: PLDAP; dn, cred: PWideChar; method: ULONG): ULONG; cdecl; external 'wldap32' name 'ldap_bind_sW';
function ldap_search_sW(ld: PLDAP; base: PWideChar; scope: ULONG; filter: PWideChar; attrs: PPWideChar;
  attrsonly: ULONG; var res: PLDAPMessage): ULONG; cdecl; external 'wldap32' name 'ldap_search_sW';
function ldap_first_entry(ld: PLDAP; res: PLDAPMessage): PLDAPMessage; cdecl; external 'wldap32' name 'ldap_first_entry';
function ldap_next_entry(ld: PLDAP; entry: PLDAPMessage): PLDAPMessage; cdecl; external 'wldap32' name 'ldap_next_entry';
function ldap_get_valuesW(ld: PLDAP; entry: PLDAPMessage; attr: PWideChar): PPWideChar; cdecl; external 'wldap32' name 'ldap_get_valuesW';
function ldap_get_values_lenW(ld: PLDAP; msg: PLDAPMessage; attr: PWideChar): PPBerVal; cdecl; external 'wldap32' name 'ldap_get_values_lenW';
function ldap_value_freeW(vals: PPWideChar): ULONG; cdecl; external 'wldap32' name 'ldap_value_freeW';
function ldap_value_free_len(vals: PPBerVal): ULONG; cdecl; external 'wldap32' name 'ldap_value_free_len';
function ldap_msgfree(res: PLDAPMessage): ULONG; cdecl; external 'wldap32' name 'ldap_msgfree';
function ldap_unbind(ld: PLDAP): ULONG; cdecl; external 'wldap32' name 'ldap_unbind';
type
  TLdapTimeval = record
    tv_sec, tv_usec: LongInt;
  end;
  PLdapTimeval = ^TLdapTimeval;
function ldap_connect(ld: PLDAP; timeout: PLdapTimeval): ULONG; cdecl; external 'wldap32' name 'ldap_connect';

const
  LDAP_PORT = 389;
  LDAP_SCOPE_BASE = 0;
  LDAP_SCOPE_SUBTREE = 2;
  LDAP_AUTH_NEGOTIATE = $486;
  LDAP_OPT_REFERRALS = $08;
  LDAP_OPT_SIZELIMIT = $03;
  LDAP_OPT_TIMELIMIT = $04;
  LDAP_OPT_PROTOCOL_VERSION = $11;
  LDAP_OPT_SIGN = $95;
  LDAP_OPT_ENCRYPT = $96;
  LDAP_SIZELIMIT_EXCEEDED = $04;
  LDAP_TIMELIMIT_EXCEEDED = $03;

var
  GLd: PLDAP = nil;
  GLdTried: Boolean = False;
  GBaseDN: UnicodeString = '';

function LdapFirstValue(Ld: PLDAP; E: PLDAPMessage; const Attr: UnicodeString): string;
var
  v: PPWideChar;
begin
  Result := '';
  v := ldap_get_valuesW(Ld, E, PWideChar(Attr));
  if v <> nil then
  begin
    if v^ <> nil then
      Result := UTF8Encode(UnicodeString(v^));
    ldap_value_freeW(v);
  end;
end;

function LdapConnect: Boolean;
var
  res, e: PLDAPMessage;
  attrs: array[0..1] of PWideChar;
  off, lim, ver: ULONG;
  tv: TLdapTimeval;
begin
  if not AclUseLdap then
    Exit(False);
  if GLdTried then
    Exit(GLd <> nil);
  GLdTried := True;
  try
    { CHỈ ĐỌC: kết nối bằng chính tài khoản Windows đang chạy (Kerberos / Negotiate – không dùng, không lưu mật khẩu),
      bật ký số + mã hoá phiên LDAP, giới hạn thời gian & số kết quả để không gây tải lên máy chủ AD.
      Chương trình không gọi bất kỳ hàm ghi nào (ldap_modify / ldap_add / ldap_delete). }
    GLd := ldap_initW(nil, LDAP_PORT);   // máy chủ AD mặc định của domain đang đăng nhập
    if GLd = nil then
      Exit(False);
    ver := 3;
    ldap_set_optionW(GLd, LDAP_OPT_PROTOCOL_VERSION, @ver);
    off := 0;
    ldap_set_optionW(GLd, LDAP_OPT_REFERRALS, @off);
    lim := AclLdapSizeLimit;
    ldap_set_optionW(GLd, LDAP_OPT_SIZELIMIT, @lim);
    lim := AclLdapTimeoutSec;
    ldap_set_optionW(GLd, LDAP_OPT_TIMELIMIT, @lim);
    ldap_set_optionW(GLd, LDAP_OPT_SIGN, Pointer(1));
    ldap_set_optionW(GLd, LDAP_OPT_ENCRYPT, Pointer(1));
    tv.tv_sec := AclLdapTimeoutSec;
    tv.tv_usec := 0;
    if ldap_connect(GLd, @tv) <> 0 then
    begin
      ldap_unbind(GLd);
      GLd := nil;
      Exit(False);
    end;
    if ldap_bind_sW(GLd, nil, nil, LDAP_AUTH_NEGOTIATE) <> 0 then
    begin
      ldap_unbind(GLd);
      GLd := nil;
      Exit(False);
    end;
    attrs[0] := 'defaultNamingContext';
    attrs[1] := nil;
    res := nil;
    if ldap_search_sW(GLd, '', LDAP_SCOPE_BASE, '(objectClass=*)', @attrs[0], 0, res) = 0 then
    begin
      e := ldap_first_entry(GLd, res);
      if e <> nil then
        GBaseDN := UTF8Decode(LdapFirstValue(GLd, e, 'defaultNamingContext'));
    end;
    if res <> nil then
      ldap_msgfree(res);
    Result := GBaseDN <> '';
    if not Result then
    begin
      ldap_unbind(GLd);
      GLd := nil;
    end;
  except
    GLd := nil;
    Result := False;
  end;
end;

function LdapAvailable: Boolean;
begin
  Result := LdapConnect;
end;

{ SID dạng chuỗi → bộ lọc LDAP nhị phân \01\05\00… }
function SidFilter(const Sid: string): UnicodeString;
var
  bin: Pointer;
  w: UnicodeString;
  i, n: Integer;
  p: PByte;
begin
  Result := '';
  bin := nil;
  w := UTF8Decode(Sid);
  if not XConvertStringSidToSidW(PWideChar(w), bin) then
    Exit;
  try
    n := XGetLengthSid(bin);
    p := bin;
    for i := 0 to n - 1 do
      Result := Result + '\' + UnicodeString(LowerCase(IntToHex(p[i], 2)));
  finally
    LocalFree(HLOCAL(bin));
  end;
end;

procedure FillUserFromEntry(Ld: PLDAP; E: PLDAPMessage; var Info: TPrincipalInfo);
var
  uac: Integer;
begin
  Info.Display := LdapFirstValue(Ld, E, 'displayName');
  Info.Dept := LdapFirstValue(Ld, E, 'department');
  if Info.Name = '' then
    Info.Name := LdapFirstValue(Ld, E, 'sAMAccountName');
  uac := StrToIntDef(LdapFirstValue(Ld, E, 'userAccountControl'), 0);
  Info.Disabled := (uac and 2) <> 0;
end;

function LdapFindBySid(const Sid: string; out DN: UnicodeString; var Info: TPrincipalInfo): Boolean;
var
  res, e: PLDAPMessage;
  f: UnicodeString;
  attrs: array[0..6] of PWideChar;
begin
  Result := False;
  DN := '';
  if not LdapConnect then
    Exit;
  f := SidFilter(Sid);
  if f = '' then
    Exit;
  f := '(objectSid=' + f + ')';
  attrs[0] := 'distinguishedName';
  attrs[1] := 'displayName';
  attrs[2] := 'department';
  attrs[3] := 'sAMAccountName';
  attrs[4] := 'userAccountControl';
  attrs[5] := 'objectClass';
  attrs[6] := nil;
  res := nil;
  Inc(AclLdapQueries);
  if ldap_search_sW(GLd, PWideChar(GBaseDN), LDAP_SCOPE_SUBTREE, PWideChar(f), @attrs[0], 0, res) in
    [0, LDAP_SIZELIMIT_EXCEEDED, LDAP_TIMELIMIT_EXCEEDED] then
  begin
    e := ldap_first_entry(GLd, res);
    if e <> nil then
    begin
      DN := UTF8Decode(LdapFirstValue(GLd, e, 'distinguishedName'));
      FillUserFromEntry(GLd, e, Info);
      Result := True;
    end;
  end;
  if res <> nil then
    ldap_msgfree(res);
end;

function LdapEscape(const S: UnicodeString): UnicodeString;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    case S[i] of
      '*': Result := Result + '\2a';
      '(': Result := Result + '\28';
      ')': Result := Result + '\29';
      '\': Result := Result + '\5c';
    else
      Result := Result + S[i];
    end;
end;

function LdapNestedUsers(const GroupDN: UnicodeString): TMemberArray;
var
  res, e: PLDAPMessage;
  f: UnicodeString;
  attrs: array[0..5] of PWideChar;
  v: PPBerVal;
  n: Integer;
begin
  Result := nil;
  if (GroupDN = '') or not LdapConnect then
    Exit;
  f := '(&(objectCategory=person)(objectClass=user)(memberOf:1.2.840.113556.1.4.1941:=' + LdapEscape(GroupDN) + '))';
  attrs[0] := 'objectSid';
  attrs[1] := 'sAMAccountName';
  attrs[2] := 'displayName';
  attrs[3] := 'department';
  attrs[4] := 'userAccountControl';
  attrs[5] := nil;
  res := nil;
  Inc(AclLdapQueries);
  if ldap_search_sW(GLd, PWideChar(GBaseDN), LDAP_SCOPE_SUBTREE, PWideChar(f), @attrs[0], 0, res) in
    [0, LDAP_SIZELIMIT_EXCEEDED, LDAP_TIMELIMIT_EXCEEDED] then
  begin
    n := 0;
    e := ldap_first_entry(GLd, res);
    while e <> nil do
    begin
      SetLength(Result, n + 1);
      FillChar(Result[n].Info, SizeOf(TPrincipalInfo), 0);
      Result[n].Sid := '';
      v := ldap_get_values_lenW(GLd, e, 'objectSid');
      if (v <> nil) and (v^ <> nil) then
        Result[n].Sid := SidToStr(v^^.bv_val);
      if v <> nil then
        ldap_value_free_len(v);
      Result[n].Info.Kind := pkUser;
      Result[n].Info.Resolved := True;
      FillUserFromEntry(GLd, e, Result[n].Info);
      Result[n].Info.Account := Result[n].Info.Name;
      if Result[n].Sid <> '' then
        Inc(n);
      e := ldap_next_entry(GLd, e);
    end;
    SetLength(Result, n);
  end;
  if res <> nil then
    ldap_msgfree(res);
end;

procedure LocalUserInfo(const Server: string; var Info: TPrincipalInfo);
const
  UF_ACCOUNTDISABLE = 2;
var
  buf: Pointer;
  srv, nm: UnicodeString;
  ps: PWideChar;
  u: PUserInfo20;
begin
  nm := UTF8Decode(Info.Name);
  if nm = '' then
    Exit;
  ps := nil;
  if Server <> '' then
  begin
    srv := UTF8Decode(Server);
    ps := PWideChar(srv);
  end;
  buf := nil;
  if XNetUserGetInfo(ps, PWideChar(nm), 20, buf) <> 0 then
    Exit;
  try
    u := PUserInfo20(buf);
    if (u^.usri20_full_name <> nil) and (u^.usri20_full_name^ <> #0) then
      Info.Display := UTF8Encode(UnicodeString(u^.usri20_full_name));
    if (u^.usri20_flags and UF_ACCOUNTDISABLE) <> 0 then
      Info.Disabled := True;
  finally
    XNetApiBufferFree(buf);
  end;
end;

function ResolveSid(const Sid, Server: string): TPrincipalInfo;
var
  bin: Pointer;
  w: UnicodeString;
  use: DWORD;
  dn: UnicodeString;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Kind := pkUnknown;
  bin := nil;
  w := UTF8Decode(Sid);
  if Copy(Sid, 1, 2) <> 'S-' then
    Exit;
  if not XConvertStringSidToSidW(PWideChar(w), bin) then
    Exit;
  try
    if LookupSid(bin, Server, Result.Account, Result.Name, use) and (use <> SidTypeDeletedAccount) then
    begin
      Result.Resolved := True;
      case use of
        SidTypeUser: Result.Kind := pkUser;
        SidTypeGroup, SidTypeAlias: Result.Kind := pkGroup;
        SidTypeWellKnownGroup: Result.Kind := pkWellKnown;
        SidTypeComputer: Result.Kind := pkComputer;
      else
        Result.Kind := pkUnknown;
      end;
    end;
  finally
    LocalFree(HLOCAL(bin));
  end;
  // người dùng / nhóm domain: lấy họ tên, phòng ban, trạng thái từ AD
  if Result.Resolved and (Result.Kind in [pkUser, pkGroup]) and IsDomainSid(Sid) then
    LdapFindBySid(Sid, dn, Result);
  // tài khoản cục bộ (máy chủ file / máy không vào domain) hoặc không tra AD: họ tên & trạng thái khoá
  // qua NetUserGetInfo mức 20 – chỉ đọc
  if Result.Resolved and (Result.Kind = pkUser) and (Result.Display = '') then
    LocalUserInfo(Server, Result);
end;

function GroupMembers(const Sid: string; const Info: TPrincipalInfo; const Server: string;
  out AllUsers: Boolean): TMemberArray;
var
  buf: Pointer;
  rd, tot: DWORD;
  srv, grp: UnicodeString;
  ps: PWideChar;
  rec: PLocalGroupMembersInfo2;
  i, n: Integer;
  dn: UnicodeString;
  tmp: TPrincipalInfo;
begin
  Result := nil;
  AllUsers := False;
  if Info.Kind <> pkGroup then
    Exit;
  // 1) nhóm domain → LDAP lấy luôn mọi người dùng lồng nhau
  if IsDomainSid(Sid) and LdapConnect then
  begin
    tmp := Info;
    if LdapFindBySid(Sid, dn, tmp) and (dn <> '') then
    begin
      Result := LdapNestedUsers(dn);
      AllUsers := True;
      Exit;
    end;
  end;
  // 2) nhóm cục bộ / BUILTIN trên máy chủ chứa thư mục
  srv := UTF8Decode(Server);
  if srv = '' then ps := nil else ps := PWideChar(srv);
  grp := UTF8Decode(Info.Name);
  buf := nil;
  rd := 0;
  tot := 0;
  if XNetLocalGroupGetMembers(ps, PWideChar(grp), 2, buf, DWORD(-1), rd, tot, nil) = 0 then
  try
    rec := PLocalGroupMembersInfo2(buf);
    n := 0;
    SetLength(Result, rd);
    for i := 0 to Integer(rd) - 1 do
    begin
      Result[n].Sid := SidToStr(rec^.lgrmi2_sid);
      FillChar(Result[n].Info, SizeOf(TPrincipalInfo), 0);
      Result[n].Info.Account := UTF8Encode(UnicodeString(rec^.lgrmi2_domainandname));
      Result[n].Info.Name := Result[n].Info.Account;
      if Pos('\', Result[n].Info.Name) > 0 then
        Result[n].Info.Name := Copy(Result[n].Info.Name, Pos('\', Result[n].Info.Name) + 1, MaxInt);
      Result[n].Info.Resolved := rec^.lgrmi2_sidusage <> SidTypeDeletedAccount;
      case rec^.lgrmi2_sidusage of
        SidTypeUser: Result[n].Info.Kind := pkUser;
        SidTypeGroup, SidTypeAlias: Result[n].Info.Kind := pkGroup;
        SidTypeWellKnownGroup: Result[n].Info.Kind := pkWellKnown;
      else
        Result[n].Info.Kind := pkUnknown;
      end;
      if Result[n].Sid <> '' then
        Inc(n);
      Inc(rec);
    end;
    SetLength(Result, n);
  finally
    XNetApiBufferFree(buf);
  end;
end;

{$ELSE}

function ReadSacl(const Path: string; out Entries: TAuditEntryArray; out Err: LongWord): Boolean;
begin
  Entries := nil;
  Err := 50;   // ERROR_NOT_SUPPORTED
  Result := False;
end;

function FileSystemAuditPolicy: Integer;
begin
  Result := -1;
end;

{ ---------- POSIX: chủ / nhóm / người khác ---------- }

var
  GPasswd, GGroup: TStringList;

procedure LoadDb;
begin
  if GPasswd <> nil then
    Exit;
  GPasswd := TStringList.Create;
  GGroup := TStringList.Create;
  try
    if FileExists('/etc/passwd') then
      GPasswd.LoadFromFile('/etc/passwd');
    if FileExists('/etc/group') then
      GGroup.LoadFromFile('/etc/group');
  except
  end;
end;

function Field(const Line: string; Idx: Integer): string;
var
  a: TStringArray;
begin
  a := Line.Split([':']);
  if Idx < Length(a) then
    Result := a[Idx]
  else
    Result := '';
end;

function FindLine(L: TStrings; IdIdx: Integer; const Id: string): string;
var
  i: Integer;
begin
  for i := 0 to L.Count - 1 do
    if Field(L[i], IdIdx) = Id then
      Exit(L[i]);
  Result := '';
end;

function PosixBits(Mode, Shift: Cardinal): LongWord;
begin
  Result := 0;
  if (Mode shr Shift) and 4 <> 0 then
    Result := Result or MASK_READEXEC;
  if (Mode shr Shift) and 2 <> 0 then
    Result := Result or MASK_MODIFY;
end;

function ReadOwner(const Path: string; out OwnerSid: string): Boolean;
var
  st: Stat;
begin
  OwnerSid := '';
  Result := fpLStat(PChar(Path), st) = 0;
  if Result then
    OwnerSid := 'uid:' + IntToStr(st.st_uid);
end;

function SidPtrToStr(Sid: Pointer): string;
begin
  Result := '';
end;

function AclFromSecurityDescriptor(SD: Pointer): TAclEntryArray;
begin
  Result := nil;
end;

function ReadAcl(const Path: string; out Entries: TAclEntryArray; out OwnerSid: string; out Protected: Boolean;
  out Err: LongWord): Boolean;
var
  st: Stat;
  m: LongWord;
  n: Integer;
begin
  Entries := nil;
  OwnerSid := '';
  Protected := False;
  Err := 0;
  Result := fpStat(PChar(Path), st) = 0;
  if not Result then
  begin
    Err := fpGetErrno;
    Exit;
  end;
  OwnerSid := 'uid:' + IntToStr(st.st_uid);
  n := 0;
  SetLength(Entries, 3);
  m := PosixBits(st.st_mode, 6);
  if m <> 0 then
  begin
    Entries[n].Sid := 'uid:' + IntToStr(st.st_uid);
    Entries[n].Allow := True;
    Entries[n].Mask := m;
    Entries[n].Flags := ACE_OBJECT_INHERIT or ACE_CONTAINER_INHERIT;
    Inc(n);
  end;
  m := PosixBits(st.st_mode, 3);
  if m <> 0 then
  begin
    Entries[n].Sid := 'gid:' + IntToStr(st.st_gid);
    Entries[n].Allow := True;
    Entries[n].Mask := m;
    Entries[n].Flags := ACE_OBJECT_INHERIT or ACE_CONTAINER_INHERIT;
    Inc(n);
  end;
  m := PosixBits(st.st_mode, 0);
  if m <> 0 then
  begin
    Entries[n].Sid := SID_EVERYONE;
    Entries[n].Allow := True;
    Entries[n].Mask := m;
    Entries[n].Flags := ACE_OBJECT_INHERIT or ACE_CONTAINER_INHERIT;
    Inc(n);
  end;
  SetLength(Entries, n);
end;

function ResolveSid(const Sid, Server: string): TPrincipalInfo;
var
  ln: string;
begin
  FillChar(Result, SizeOf(Result), 0);
  LoadDb;
  if Sid = SID_EVERYONE then
  begin
    Result.Account := 'Everyone';
    Result.Name := 'Everyone';
    Result.Kind := pkWellKnown;
    Result.Resolved := True;
  end
  else if Copy(Sid, 1, 4) = 'uid:' then
  begin
    ln := FindLine(GPasswd, 2, Copy(Sid, 5, MaxInt));
    Result.Kind := pkUser;
    Result.Resolved := ln <> '';
    Result.Name := Field(ln, 0);
    Result.Account := Result.Name;
    Result.Display := Field(Field(ln, 4) + ',', 0);
    if Result.Display = '' then
      Result.Display := Field(ln + ',', 4);
    Result.Display := Copy(Result.Display, 1, Pos(',', Result.Display + ',') - 1);
  end
  else if Copy(Sid, 1, 4) = 'gid:' then
  begin
    ln := FindLine(GGroup, 2, Copy(Sid, 5, MaxInt));
    Result.Kind := pkGroup;
    Result.Resolved := ln <> '';
    Result.Name := Field(ln, 0);
    Result.Account := Result.Name;
  end;
end;

function GroupMembers(const Sid: string; const Info: TPrincipalInfo; const Server: string;
  out AllUsers: Boolean): TMemberArray;
var
  ln, gid, nm: string;
  names: TStringArray;
  i, n: Integer;
  pl: string;
begin
  Result := nil;
  AllUsers := True;
  if Copy(Sid, 1, 4) <> 'gid:' then
    Exit;
  LoadDb;
  gid := Copy(Sid, 5, MaxInt);
  ln := FindLine(GGroup, 2, gid);
  n := 0;
  // thành viên phụ (cột 4 /etc/group) + người dùng có nhóm chính là nhóm này
  names := Field(ln, 3).Split([',']);
  for i := 0 to High(names) do
  begin
    nm := Trim(names[i]);
    if nm = '' then
      Continue;
    pl := FindLine(GPasswd, 0, nm);
    if pl = '' then
      Continue;
    SetLength(Result, n + 1);
    Result[n].Sid := 'uid:' + Field(pl, 2);
    Result[n].Info := ResolveSid(Result[n].Sid, Server);
    Inc(n);
  end;
  for i := 0 to GPasswd.Count - 1 do
    if Field(GPasswd[i], 3) = gid then
    begin
      SetLength(Result, n + 1);
      Result[n].Sid := 'uid:' + Field(GPasswd[i], 2);
      Result[n].Info := ResolveSid(Result[n].Sid, Server);
      Inc(n);
    end;
end;

function LdapAvailable: Boolean;
begin
  Result := False;
end;

{$ENDIF}

end.
