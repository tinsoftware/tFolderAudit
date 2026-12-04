(* tFolderAudit – Giai đoạn 5b/5c: Ổ ĐĨA & CHIA SẺ (CHỈ ĐỌC).
  • BitLocker (WMI root\CIMV2\Security\MicrosoftVolumeEncryption – Win32_EncryptableVolume): trạng thái bảo vệ,
    tiến độ mã hoá, thuật toán, loại khoá bảo vệ. Cần chạy với quyền quản trị.
  • Shadow Copy / VSS (Win32_ShadowCopy, Win32_ShadowStorage): số bản, bản cũ nhất / mới nhất, vùng lưu.
  • Hạn mức: hạn mức đĩa NTFS (Win32_QuotaSetting, Win32_DiskQuota) và FSRM (root\Microsoft\Windows\FSRM – MSFT_FSRMQuota).
  • Chia sẻ SMB (NetShareEnum mức 502): đường dẫn, quyền chia sẻ; quyền THỰC TẾ = phần chung của quyền chia sẻ và
    quyền NTFS ở gốc chia sẻ (theo từng tài khoản / nhóm ghi trực tiếp trong ACL).
  Thư mục trên máy chủ khác (\\máy\chia sẻ\…) thì hỏi máy chủ đó (WMI từ xa + NetShareEnum) – cần quyền quản trị trên máy chủ. *)
unit tfa_vol;

{$mode objfpc}{$H+}{$modeswitch nestedprocvars}

interface

uses
  Classes, SysUtils, tfa_acl, tfa_sec;

type
  TVolInfo = record
    Name, DeviceId, VolLabel, FS: string;
    Size, Free: Int64;
    Relevant: Boolean;          // ổ chứa thư mục đang kiểm tra
    // BitLocker
    BlKnown: Boolean;
    BlProtection: Integer;      // 0 tắt, 1 bật, 2 không rõ (đang khoá)
    BlConversion: Integer;      // 0 chưa mã hoá, 1 đã mã hoá, 2 đang mã hoá, 3 đang giải mã, 4/5 tạm dừng
    BlPercent: Integer;
    BlMethod: string;
    BlProtectors: string;
    // Shadow Copy
    VssCount: Integer;
    VssOldest, VssNewest: TDateTime;
    VssUsed, VssMax: Int64;     // VssMax = -1: không giới hạn
    VssDiff: string;
    // hạn mức đĩa NTFS
    QuotaState: Integer;        // -1 không rõ, 0 tắt, 1 chỉ theo dõi, 2 áp dụng
    QuotaLimit, QuotaWarn: Int64;
    QuotaOver: Integer;         // số người dùng vượt / chạm ngưỡng cảnh báo
  end;

  TFsrmQuota = record
    Path, Template: string;
    Size, Usage: Int64;
    Soft, Disabled, Relevant: Boolean;
  end;

  TShareInfo = record
    Name, Path, Remark: string;
    Hidden, Special, Covers: Boolean;   // Covers: chia sẻ chứa thư mục đang kiểm tra
    HasAcl, NullDacl: Boolean;
    Acl: TAclEntryArray;
    Ntfs: TAclEntryArray;
    NtfsRead: Boolean;
    Users: Integer;                     // số phiên đang mở
  end;

  TEffRow = record
    Sid, Account, Share, Ntfs, Eff: string;
    EffMask: LongWord;
  end;
  TEffRowArray = array of TEffRow;

  TVolNote = record
    Level: TSecLevel;
    Area, Title, Detail, Advice: string;
  end;

  { TVolResult }

  TVolResult = class
  public
    Root, Server, LocalPath: string;   // LocalPath: đường dẫn trên máy chủ (theo chia sẻ) nếu suy ra được
    When: TDateTime;
    ElapsedMs: Int64;
    IsAdmin, WmiOk, BlOk, VssOk, FsrmOk, SharesOk, Demo: Boolean;
    Vols: array of TVolInfo;
    Fsrm: array of TFsrmQuota;
    Shares: array of TShareInfo;
    Notes: array of TVolNote;
    Msgs: array of string;
    procedure Msg(const S: string);
    procedure Note(L: TSecLevel; const AArea, ATitle, ADetail, AAdvice: string);
    function Account(const Sid: string): string;
    function Effective(ShareIdx: Integer): TEffRowArray;
    destructor Destroy; override;
  private
    FNames: TStringList;
  end;

  TVolProgress = procedure(const Msg: string) of object;

function CheckVolumes(const Root: string; Progress: TVolProgress = nil): TVolResult;
{ dữ liệu mẫu cho ảnh chụp / chạy thử trên Linux }
function DemoVolumes(const Root: string): TVolResult;
function BlConversionText(C, Pct: Integer): string;
function BlProtectionText(P: Integer): string;
function QuotaStateText(S: Integer): string;
procedure WriteVolHtml(R: TVolResult; const FileName: string);
procedure WriteVolCsv(R: TVolResult; const FileName: string; Sep: Char = ';');
procedure WriteSecHtml(R: TSecResult; V: TVolResult; const FileName: string);

implementation

uses
  Math, StrUtils, DateUtils, tfa_fmt, tfa_i18n, tfa_sys, tfa_perm, tfa_brand, tfa_html
  {$IFDEF WINDOWS}, Windows, ActiveX, ComObj, Variants{$ENDIF};

function BlConversionText(C, Pct: Integer): string;
begin
  case C of
    0: Result := _('Chưa mã hoá');
    1: Result := _('Đã mã hoá toàn bộ');
    2: Result := Format(_('Đang mã hoá (%d%%)'), [Pct]);
    3: Result := Format(_('Đang giải mã (%d%%)'), [Pct]);
    4: Result := Format(_('Tạm dừng mã hoá (%d%%)'), [Pct]);
    5: Result := Format(_('Tạm dừng giải mã (%d%%)'), [Pct]);
  else
    Result := _('Không rõ');
  end;
end;

function BlProtectionText(P: Integer): string;
begin
  case P of
    0: Result := _('Tắt bảo vệ');
    1: Result := _('Đang bảo vệ');
    2: Result := _('Đang khoá');
  else
    Result := _('Không rõ');
  end;
end;

function QuotaStateText(S: Integer): string;
begin
  case S of
    0: Result := _('Tắt');
    1: Result := _('Chỉ theo dõi');
    2: Result := _('Áp dụng (chặn khi vượt)');
  else
    Result := _('Không rõ');
  end;
end;

function BlMethodText(M: Integer): string;
begin
  case M of
    0: Result := _('chưa mã hoá');
    1: Result := 'AES-128 + Diffuser';
    2: Result := 'AES-256 + Diffuser';
    3: Result := 'AES-128';
    4: Result := 'AES-256';
    5: Result := _('mã hoá phần cứng (ổ tự mã hoá)');
    6: Result := 'XTS-AES-128';
    7: Result := 'XTS-AES-256';
  else
    Result := '?';
  end;
end;

function ProtectorText(T: Integer): string;
begin
  case T of
    1: Result := 'TPM';
    2: Result := _('khoá ngoài (USB)');
    3: Result := _('mật khẩu khôi phục 48 số');
    4: Result := 'TPM + PIN';
    5: Result := 'TPM + USB';
    6: Result := 'TPM + PIN + USB';
    7: Result := _('chứng chỉ công khai');
    8: Result := _('mật khẩu');
    9: Result := 'TPM + ' + _('chứng chỉ');
    10: Result := _('SID / AD (mở khoá mạng)');
  else
    Result := IntToStr(T);
  end;
end;

{ TVolResult }

procedure TVolResult.Msg(const S: string);
begin
  SetLength(Msgs, Length(Msgs) + 1);
  Msgs[High(Msgs)] := S;
end;

procedure TVolResult.Note(L: TSecLevel; const AArea, ATitle, ADetail, AAdvice: string);
var
  n: Integer;
begin
  n := Length(Notes);
  SetLength(Notes, n + 1);
  Notes[n].Level := L;
  Notes[n].Area := AArea;
  Notes[n].Title := ATitle;
  Notes[n].Detail := ADetail;
  Notes[n].Advice := AAdvice;
end;

function TVolResult.Account(const Sid: string): string;
var
  k: Integer;
  info: TPrincipalInfo;
begin
  if FNames = nil then
  begin
    FNames := TStringList.Create;
    FNames.Sorted := True;
  end;
  k := FNames.IndexOfName(Sid);
  if k >= 0 then
    Exit(FNames.ValueFromIndex[k]);
  if Demo then
  begin
    if Sid = SID_EVERYONE then
      Result := 'Everyone'
    else if Sid = SID_AUTH_USERS then
      Result := 'NT AUTHORITY\Authenticated Users'
    else if Sid = 'S-1-5-32-544' then
      Result := 'BUILTIN\Administrators'
    else if Sid = 'S-1-5-18' then
      Result := 'NT AUTHORITY\SYSTEM'
    else if Sid = 'S-1-5-32-546' then
      Result := 'BUILTIN\Guests'
    else
      Result := 'CONGTY\' + Sid;
  end
  else
  begin
    info := ResolveSid(Sid, Server);
    if info.Resolved and (info.Account <> '') then
      Result := info.Account
    else if info.Resolved then
      Result := info.Name
    else
      Result := Sid + _(' (SID mồ côi)');
  end;
  FNames.Add(Sid + '=' + Result);
end;

function AllowMask(const A: TAclEntryArray; const Sid: string; Here: Boolean): LongWord;
var
  i: Integer;
  deny: LongWord;
begin
  Result := 0;
  deny := 0;
  for i := 0 to High(A) do
    if (A[i].Sid = Sid) and (not Here or ((A[i].Flags and ACE_INHERIT_ONLY) = 0)) then
      if A[i].Allow then
        Result := Result or A[i].Mask
      else
        deny := deny or A[i].Mask;
  Result := Result and not deny;
end;

function TVolResult.Effective(ShareIdx: Integer): TEffRowArray;
var
  L: TStringList;
  i, n: Integer;
  sh: ^TShareInfo;
  sm, nm, everyone: LongWord;
  sid: string;
begin
  Result := nil;
  if (ShareIdx < 0) or (ShareIdx > High(Shares)) then
    Exit;
  sh := @Shares[ShareIdx];
  L := TStringList.Create;
  try
    L.Sorted := True;
    L.Duplicates := dupIgnore;
    for i := 0 to High(sh^.Acl) do
      L.Add(sh^.Acl[i].Sid);
    for i := 0 to High(sh^.Ntfs) do
      if (sh^.Ntfs[i].Flags and ACE_INHERIT_ONLY) = 0 then
        L.Add(sh^.Ntfs[i].Sid);
    if sh^.NullDacl then
      L.Add(SID_EVERYONE);
    everyone := AllowMask(sh^.Acl, SID_EVERYONE, False);
    if sh^.NullDacl then
      everyone := MASK_FULL;
    SetLength(Result, L.Count);
    n := 0;
    for i := 0 to L.Count - 1 do
    begin
      sid := L[i];
      // quyền chia sẻ: của chính tài khoản / nhóm + Everyone (Authenticated Users nếu không phải khách)
      sm := AllowMask(sh^.Acl, sid, False) or everyone;
      if (sid <> 'S-1-5-7') and (sid <> 'S-1-5-32-546') then
        sm := sm or AllowMask(sh^.Acl, SID_AUTH_USERS, False);
      nm := AllowMask(sh^.Ntfs, sid, True);
      Result[n].Sid := sid;
      Result[n].Account := Account(sid);
      Result[n].Share := MaskName(sm);
      Result[n].Ntfs := IfThen(sh^.NtfsRead, MaskName(nm), '?');
      if sh^.NtfsRead then
        Result[n].EffMask := sm and nm
      else
        Result[n].EffMask := sm;
      Result[n].Eff := MaskName(Result[n].EffMask);
      Inc(n);
    end;
    SetLength(Result, n);
  finally
    L.Free;
  end;
end;

destructor TVolResult.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

{ ---------- phân tích rủi ro chung (Windows & dữ liệu mẫu) ---------- }

function IsAdminShare(const N: string): Boolean;
var
  u: string;
begin
  u := UpperCase(N);
  Result := (u = 'ADMIN$') or (u = 'IPC$') or (u = 'PRINT$') or (u = 'FAX$') or
    ((Length(u) = 2) and (u[1] in ['A'..'Z']) and (u[2] = '$'));
end;

function UnderPath(const Child, Parent: string): Boolean;
var
  c, p: string;
begin
  c := IncludeTrailingPathDelimiter(LowerCase(Child));
  p := IncludeTrailingPathDelimiter(LowerCase(Parent));
  Result := (p <> PathDelim) and (Copy(c, 1, Length(p)) = p);
end;

procedure Analyze(R: TVolResult);
var
  i, k: Integer;
  e: TEffRowArray;
  anyBl, anyVss: Boolean;
  acc: string;
begin
  anyBl := False;
  anyVss := False;
  for i := 0 to High(R.Vols) do
    with R.Vols[i] do
    begin
      if not Relevant then
        Continue;
      if BlKnown then
      begin
        anyBl := True;
        if (BlConversion = 0) or (BlProtection = 0) then
          R.Note(slMedium, 'BitLocker', Format(_('Ổ %s không được BitLocker bảo vệ'), [Name]),
            BlConversionText(BlConversion, BlPercent) + ' · ' + BlProtectionText(BlProtection),
            _('Ổ chứa dữ liệu bị lấy cắp (máy, ổ cứng, bản sao máy ảo) là đọc được ngay. Bật BitLocker và lưu mật khẩu khôi phục vào AD / Entra ID.'))
        else if BlConversion in [2..5] then
          R.Note(slLow, 'BitLocker', Format(_('Ổ %s chưa mã hoá xong'), [Name]), BlConversionText(BlConversion, BlPercent), '');
        if BlKnown and (BlConversion = 1) and (Pos(_('mật khẩu khôi phục 48 số'), BlProtectors) = 0) then
          R.Note(slMedium, 'BitLocker', Format(_('Ổ %s không có mật khẩu khôi phục'), [Name]), _('khoá bảo vệ: ') + BlProtectors,
            _('Hỏng TPM / thay bo mạch là mất dữ liệu. Thêm mật khẩu khôi phục (manage-bde -protectors -add) và sao lưu vào AD.'));
      end;
      if R.VssOk then
      begin
        anyVss := True;
        if VssCount = 0 then
          R.Note(slMedium, _('Shadow Copy'), Format(_('Ổ %s không có Shadow Copy'), [Name]), '',
            _('Không có bản chụp để khôi phục nhanh file bị xoá / bị mã hoá. Bật Shadow Copy (2 lần / ngày) – không thay được sao lưu ngoài máy.'))
        else if (VssNewest > 0) and (DaysBetween(Now, VssNewest) > 7) then
          R.Note(slLow, _('Shadow Copy'), Format(_('Shadow Copy của ổ %s đã cũ'), [Name]),
            _('bản mới nhất: ') + FmtDate(VssNewest), _('Lịch tạo Shadow Copy có thể đã dừng – kiểm tra Task Scheduler.'));
      end;
      if QuotaOver > 0 then
        R.Note(slLow, _('Hạn mức'), Format(_('%d người dùng chạm / vượt hạn mức trên ổ %s'), [QuotaOver, Name]), '', '');
    end;
  if R.WmiOk and not anyBl and not R.BlOk then
    R.Msg(_('Không đọc được trạng thái BitLocker (cần chạy với quyền quản trị, hoặc máy không có BitLocker).'));
  for i := 0 to High(R.Fsrm) do
    if R.Fsrm[i].Relevant and not R.Fsrm[i].Disabled and (R.Fsrm[i].Size > 0) and
      (R.Fsrm[i].Usage * 100 >= R.Fsrm[i].Size * 90) then
      R.Note(slLow, _('Hạn mức'), Format(_('Hạn mức FSRM gần đầy: %s'), [R.Fsrm[i].Path]),
        FmtSize(R.Fsrm[i].Usage) + ' / ' + FmtSize(R.Fsrm[i].Size), '');
  // chia sẻ
  for i := 0 to High(R.Shares) do
    with R.Shares[i] do
    begin
      if Special then
        Continue;
      if NullDacl then
        R.Note(slLow, _('Chia sẻ'), Format(_('Chia sẻ %s không có danh sách quyền (ai cũng toàn quyền ở mức chia sẻ)'), [Name]), Path,
          _('Bảo mật dựa hoàn toàn vào quyền NTFS – kiểm tra kỹ thẻ Phân quyền.'));
      for k := 0 to High(Acl) do
        if Acl[k].Allow and ((Acl[k].Sid = 'S-1-5-7') or (Acl[k].Sid = 'S-1-5-32-546') or
          ((Copy(Acl[k].Sid, 1, 9) = 'S-1-5-21-') and (RightStr(Acl[k].Sid, 4) = '-501'))) then
          R.Note(slHigh, _('Chia sẻ'), Format(_('Chia sẻ %s cho phép khách / người dùng ẩn danh'), [Name]),
            R.Account(Acl[k].Sid) + ': ' + MaskName(Acl[k].Mask), _('Gỡ Guests / ANONYMOUS LOGON khỏi quyền chia sẻ.'));
      if Hidden and not IsAdminShare(Name) then
        R.Note(slInfo, _('Chia sẻ'), Format(_('Chia sẻ ẩn %s'), [Name]), Path,
          _('Chia sẻ ẩn (tên kết thúc bằng $) không hiện khi duyệt mạng nhưng ai biết tên vẫn vào được nếu có quyền – không phải biện pháp bảo mật.'));
      e := R.Effective(i);
      for k := 0 to High(e) do
        if ((e[k].Sid = SID_EVERYONE) or (e[k].Sid = SID_AUTH_USERS) or (e[k].Sid = SID_BUILTIN_USERS) or
          ((Copy(e[k].Sid, 1, 9) = 'S-1-5-21-') and (RightStr(e[k].Sid, 4) = '-513'))) and
          ((e[k].EffMask and (FILE_DELETE_CHILD_ or DELETE_ or WRITE_DAC_)) <> 0) and NtfsRead then
        begin
          acc := e[k].Account;
          R.Note(slMedium, _('Quyền thực tế'), Format(_('Mọi người dùng sửa / xoá được ở gốc chia sẻ %s'), [Name]),
            acc + ': ' + e[k].Eff + _(' (chia sẻ: ') + e[k].Share + _(' · NTFS: ') + e[k].Ntfs + ')',
            _('Một máy nhiễm mã độc tống tiền là mã hoá được toàn bộ chia sẻ. Giới hạn quyền ghi cho nhóm phòng ban cần thiết.'));
        end;
    end;
  if not R.SharesOk and (R.Server <> '') then
    R.Msg(_('Không liệt kê được chia sẻ trên máy chủ (cần quyền quản trị trên máy chủ).'));
  if not anyVss and R.WmiOk and not R.VssOk then
    R.Msg(_('Không đọc được Shadow Copy (cần quyền quản trị).'));
end;

{$IFDEF WINDOWS}
{ ---------- WMI ---------- }

function VStr(const V: OleVariant): string;
begin
  if VarIsNull(V) or VarIsEmpty(V) then
    Result := ''
  else
    Result := UTF8Encode(WideString(V));
end;

function VInt(const V: OleVariant; Def: Int64 = 0): Int64;
begin
  try
    if VarIsNull(V) or VarIsEmpty(V) then
      Result := Def
    else if VarIsStr(V) then
      Result := StrToInt64Def(VStr(V), Def)
    else
      Result := V;
  except
    Result := Def;
  end;
end;

function CimDate(const S: string): TDateTime;
begin
  // yyyymmddhhnnss.ffffff+zzz (giờ địa phương của máy chủ)
  Result := 0;
  if Length(S) >= 14 then
    TryEncodeDateTime(StrToIntDef(Copy(S, 1, 4), 0), StrToIntDef(Copy(S, 5, 2), 0), StrToIntDef(Copy(S, 7, 2), 0),
      StrToIntDef(Copy(S, 9, 2), 0), StrToIntDef(Copy(S, 11, 2), 0), StrToIntDef(Copy(S, 13, 2), 0), 0, Result);
end;

type
  TWmiRow = procedure(const Item: OleVariant) is nested;

var
  WmiLastErr: string;   // lỗi lần truy vấn WMI gần nhất (ghi vào báo cáo để dễ chẩn đoán)

function WmiQuery(const Svc: OleVariant; const Q: string; Row: TWmiRow): Boolean;
var
  coll, item: OleVariant;
  en: IEnumVARIANT;
  fetched: LongWord;
begin
  Result := False;
  try
    coll := Svc.ExecQuery(WideString(Q));   // mặc định WQL, trả về ngay (bán đồng bộ)
    en := IUnknown(coll._NewEnum) as IEnumVARIANT;
    while en.Next(1, item, fetched) = S_OK do
    begin
      Row(item);
      item := Unassigned;
    end;
    Result := True;
  except
    on E: Exception do
    begin
      WmiLastErr := E.ClassName + ': ' + E.Message;
      Result := False;
    end;
  end;
end;

function WmiConnect(const Server, NS: string; out Svc: OleVariant): Boolean;
// Kết nối bằng moniker "winmgmts:" (như GetObject trong VBScript): mức xác thực packet privacy
// (bắt buộc với BitLocker) nằm sẵn trong chuỗi, không phải truyền nhiều tham số qua late binding.
var
  bc: IBindCtx;
  mk: IMoniker;
  eaten: LongWord;
  disp: IDispatch;
  name: WideString;
  hr: HRESULT;
begin
  Result := False;
  Svc := Unassigned;
  name := WideString('winmgmts:{impersonationLevel=impersonate,authenticationLevel=pktPrivacy}!\\' +
    IfThen(Server = '', '.', Server) + '\' + NS);
  try
    hr := CreateBindCtx(0, bc);
    if Succeeded(hr) then
      hr := MkParseDisplayName(bc, PWideChar(name), eaten, mk);
    if Succeeded(hr) then
      hr := mk.BindToObject(bc, nil, IDispatch, disp);
    if Failed(hr) or (disp = nil) then
    begin
      WmiLastErr := Format('HRESULT $%.8x – %s', [LongWord(hr), SysErrorMessage(hr)]);
      Exit;
    end;
    Svc := disp;
    Result := True;
  except
    on E: Exception do
      WmiLastErr := E.ClassName + ': ' + E.Message;
  end;
end;

{ ---------- chia sẻ SMB ---------- }

type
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
  TShareInfo1 = record
    netname: PWideChar;
    stype: DWORD;
    remark: PWideChar;
  end;
  PShareInfo1 = ^TShareInfo1;

function XNetShareEnum(servername: PWideChar; level: DWORD; var bufptr: Pointer; prefmaxlen: DWORD;
  var entriesread, totalentries: DWORD; resume_handle: PDWORD): DWORD; stdcall; external 'netapi32' name 'NetShareEnum';
function XNetApiBufferFree(Buffer: Pointer): DWORD; stdcall; external 'netapi32' name 'NetApiBufferFree';
function XGetVolumePathNameW(lpszFileName: PWideChar; lpszVolumePathName: PWideChar; cchBufferLength: DWORD): BOOL;
  stdcall; external 'kernel32' name 'GetVolumePathNameW';

procedure ReadShares(R: TVolResult; const ShareName: string; var LocalOfShare: string);
var
  buf: Pointer;
  rd, tot: DWORD;
  i, n: Integer;
  p5: PShareInfo502;
  p1: PShareInfo1;
  ws: UnicodeString;
  sp: PWideChar;
  sh: TShareInfo;
  rc: DWORD;
  own: string;
  prot: Boolean;
  err: LongWord;
begin
  buf := nil;
  ws := UnicodeString(R.Server);
  if R.Server <> '' then
    sp := PWideChar(ws)
  else
    sp := nil;
  rc := XNetShareEnum(sp, 502, buf, DWORD(-1), rd, tot, nil);
  if (rc = 0) and (buf <> nil) then
  begin
    R.SharesOk := True;
    p5 := buf;
    for i := 0 to Integer(rd) - 1 do
    begin
      sh := Default(TShareInfo);
      sh.Name := UTF8Encode(UnicodeString(p5^.netname));
      sh.Path := UTF8Encode(UnicodeString(p5^.path));
      sh.Remark := UTF8Encode(UnicodeString(p5^.remark));
      sh.Users := p5^.current_uses;
      sh.Special := ((p5^.stype and $FF) <> 0) or ((p5^.stype and $80000000) <> 0) or IsAdminShare(sh.Name);
      sh.Hidden := RightStr(sh.Name, 1) = '$';
      if (p5^.stype and $FF) = 0 then
      begin
        if p5^.sd <> nil then
        begin
          sh.HasAcl := True;
          sh.Acl := AclFromSecurityDescriptor(p5^.sd);
          sh.NullDacl := (Length(sh.Acl) = 1) and (sh.Acl[0].Sid = SID_EVERYONE) and (sh.Acl[0].Mask = MASK_FULL) and
            (sh.Acl[0].Flags = $FF);
          if sh.NullDacl then
            sh.Acl := nil;
        end;
        if SameText(sh.Name, ShareName) then
          LocalOfShare := sh.Path;
        n := Length(R.Shares);
        SetLength(R.Shares, n + 1);
        R.Shares[n] := sh;
      end;
      Inc(p5);
    end;
    XNetApiBufferFree(buf);
  end
  else
  begin
    if buf <> nil then
      XNetApiBufferFree(buf);
    buf := nil;
    rc := XNetShareEnum(sp, 1, buf, DWORD(-1), rd, tot, nil);
    if (rc = 0) and (buf <> nil) then
    begin
      p1 := buf;
      for i := 0 to Integer(rd) - 1 do
      begin
        if (p1^.stype and $FF) = 0 then
        begin
          sh := Default(TShareInfo);
          sh.Name := UTF8Encode(UnicodeString(p1^.netname));
          sh.Remark := UTF8Encode(UnicodeString(p1^.remark));
          sh.Special := ((p1^.stype and $80000000) <> 0) or IsAdminShare(sh.Name);
          sh.Hidden := RightStr(sh.Name, 1) = '$';
          n := Length(R.Shares);
          SetLength(R.Shares, n + 1);
          R.Shares[n] := sh;
        end;
        Inc(p1);
      end;
      XNetApiBufferFree(buf);
      R.Msg(_('Chỉ đọc được tên chia sẻ – cần quyền quản trị để xem đường dẫn và quyền chia sẻ.'));
    end;
  end;
  // quyền NTFS ở gốc từng chia sẻ (qua đường dẫn mạng nếu là máy chủ khác)
  for i := 0 to High(R.Shares) do
    if not R.Shares[i].Special and (R.Shares[i].Path <> '') then
    begin
      if R.Server <> '' then
        own := '\\' + R.Server + '\' + R.Shares[i].Name
      else
        own := R.Shares[i].Path;
      R.Shares[i].NtfsRead := ReadAcl(own, R.Shares[i].Ntfs, own, prot, err);
    end;
end;
{$ENDIF}

function CheckVolumes(const Root: string; Progress: TVolProgress): TVolResult;
{$IFDEF WINDOWS}
var
  V: TVolResult;
  t0: QWord;
  svc: OleVariant;
  shareName, rest, drive, s: string;
  p, i: Integer;
  vp: array[0..MAX_PATH] of WideChar;
  coInit: Boolean;
  volMap: TStringList;

  function VolIdx(const NameOrId: string): Integer;
  var
    j: Integer;
  begin
    for j := 0 to High(V.Vols) do
      if SameText(V.Vols[j].Name, NameOrId) or SameText(V.Vols[j].DeviceId, NameOrId) or
        SameText(ExcludeTrailingPathDelimiter(V.Vols[j].Name), NameOrId) then
        Exit(j);
    Result := -1;
  end;

  procedure Prog(const M: string);
  begin
    if Assigned(Progress) then
      Progress(M);
  end;

  procedure RowVol(const It: OleVariant);
  var
    n: Integer;
  begin
    if VStr(It.DriveLetter) = '' then
      Exit;   // bỏ phân vùng hệ thống / khôi phục không có ký tự ổ
    n := Length(V.Vols);
    SetLength(V.Vols, n + 1);
    V.Vols[n] := Default(TVolInfo);
    with V.Vols[n] do
    begin
      Name := IncludeTrailingPathDelimiter(VStr(It.DriveLetter));
      DeviceId := VStr(It.DeviceID);
      try
        VolLabel := VStr(It.Properties_.Item('Label').Value);
      except
        VolLabel := '';
      end;
      FS := VStr(It.FileSystem);
      Size := VInt(It.Capacity);
      Free := VInt(It.FreeSpace);
      Relevant := SameText(Copy(Name, 1, 2), drive);
      BlProtection := -1;
      BlConversion := -1;
      QuotaState := -1;
      VssMax := 0;
    end;
  end;

  procedure RowBl(const It: OleVariant);
  var
    n: Integer;
    outp, ids, inp: OleVariant;
    j: Integer;
  begin
    n := VolIdx(VStr(It.DriveLetter));
    if n < 0 then
      Exit;
    V.BlOk := True;
    with V.Vols[n] do
    begin
      BlKnown := True;
      BlProtection := VInt(It.ProtectionStatus, -1);
      BlConversion := VInt(It.ConversionStatus, -1);
      BlMethod := BlMethodText(VInt(It.EncryptionMethod, -1));
      try
        outp := It.ExecMethod_('GetConversionStatus');
        BlConversion := VInt(outp.ConversionStatus, BlConversion);
        BlPercent := VInt(outp.EncryptionPercentage, 0);
      except
      end;
      try
        outp := It.ExecMethod_('GetKeyProtectors');
        ids := outp.VolumeKeyProtectorID;
        if VarIsArray(ids) then
          for j := VarArrayLowBound(ids, 1) to VarArrayHighBound(ids, 1) do
          begin
            inp := It.Methods_.Item('GetKeyProtectorType').InParameters.SpawnInstance_;
            inp.VolumeKeyProtectorID := ids[j];
            outp := It.ExecMethod_('GetKeyProtectorType', inp);
            BlProtectors := BlProtectors + IfThen(BlProtectors <> '', ', ') + ProtectorText(VInt(outp.KeyProtectorType));
          end;
      except
      end;
    end;
  end;

  procedure RowShadow(const It: OleVariant);
  var
    n: Integer;
    d: TDateTime;
  begin
    n := VolIdx(VStr(It.VolumeName));
    if n < 0 then
      Exit;
    d := CimDate(VStr(It.InstallDate));
    with V.Vols[n] do
    begin
      Inc(VssCount);
      if (d > 0) and ((VssOldest = 0) or (d < VssOldest)) then
        VssOldest := d;
      if d > VssNewest then
        VssNewest := d;
    end;
  end;

  function RefId(const Ref: string): string;
  var
    a, b: Integer;
  begin
    // Win32_Volume.DeviceID="\\\\?\\Volume{…}\\" → \\?\Volume{…}\
    a := Pos('"', Ref);
    b := RPos('"', Ref);
    Result := StringReplace(Copy(Ref, a + 1, b - a - 1), '\\', '\', [rfReplaceAll]);
  end;

  procedure RowStorage(const It: OleVariant);
  var
    n, d: Integer;
  begin
    n := VolIdx(RefId(VStr(It.Volume)));
    if n < 0 then
      Exit;
    d := VolIdx(RefId(VStr(It.DiffVolume)));
    with V.Vols[n] do
    begin
      VssUsed := VInt(It.UsedSpace);
      VssMax := VInt(It.MaxSpace);
      if VssMax >= High(Int64) div 2 then
        VssMax := -1;
      if d >= 0 then
        VssDiff := V.Vols[d].Name;
    end;
  end;

  procedure RowQuota(const It: OleVariant);
  var
    n: Integer;
  begin
    n := VolIdx(VStr(It.VolumePath));
    if n < 0 then
      Exit;
    V.Vols[n].QuotaState := VInt(It.State, -1);
    V.Vols[n].QuotaLimit := VInt(It.DefaultLimit, -1);
    V.Vols[n].QuotaWarn := VInt(It.DefaultWarningLimit, -1);
  end;

  procedure RowDiskQuota(const It: OleVariant);
  var
    n: Integer;
    qv: string;
  begin
    if VInt(It.Status) = 0 then
      Exit;
    qv := VStr(It.QuotaVolume);   // Win32_LogicalDisk.DeviceID="C:"
    n := VolIdx(Copy(qv, Pos('"', qv) + 1, 2));
    if n >= 0 then
      Inc(V.Vols[n].QuotaOver);
  end;

  procedure RowFsrm(const It: OleVariant);
  var
    n: Integer;
  begin
    n := Length(V.Fsrm);
    SetLength(V.Fsrm, n + 1);
    with V.Fsrm[n] do
    begin
      Path := VStr(It.Path);
      Template := VStr(It.Template);
      Size := VInt(It.Size);
      Usage := VInt(It.Usage);
      Soft := VInt(It.SoftLimit) <> 0;
      Disabled := VInt(It.Disabled) <> 0;
      s := IfThen(V.LocalPath <> '', V.LocalPath, V.Root);
      Relevant := UnderPath(s, Path) or UnderPath(Path, s);
    end;
  end;

begin
  t0 := GetTickCount64;
  V := TVolResult.Create;
  Result := V;
  V.Root := Root;
  V.When := Now;
  V.IsAdmin := IsElevated;
  V.Server := ServerOfPath(Root);
  drive := '';
  shareName := '';
  if V.Server <> '' then
  begin
    // \\máy\chia_sẻ\phần_còn_lại
    rest := Copy(Root, 3, MaxInt);
    p := Pos('\', rest);
    rest := Copy(rest, p + 1, MaxInt);
    p := Pos('\', rest + '\');
    shareName := Copy(rest, 1, p - 1);
    rest := Copy(rest, p + 1, MaxInt);
  end
  else
  begin
    FillChar(vp, SizeOf(vp), 0);
    if XGetVolumePathNameW(PWideChar(LongPath(Root)), @vp[0], MAX_PATH) then
    begin
      drive := UTF8Encode(UnicodeString(PWideChar(@vp[0])));
      if Copy(drive, 1, 4) = '\\?\' then
        Delete(drive, 1, 4);
      drive := Copy(drive, 1, 2);
    end
    else
      drive := Copy(Root, 1, 2);
  end;
  coInit := Succeeded(CoInitializeEx(nil, COINIT_MULTITHREADED));
  volMap := TStringList.Create;
  try
    Prog(_('Đang đọc danh sách chia sẻ…'));
    s := '';
    ReadShares(Result, shareName, s);
    if (V.Server <> '') and (s <> '') then
    begin
      V.LocalPath := IncludeTrailingPathDelimiter(s) + rest;
      drive := Copy(s, 1, 2);
    end;
    for i := 0 to High(V.Shares) do
      with V.Shares[i] do
        if V.Server <> '' then
          Covers := SameText(Name, shareName) or ((Path <> '') and (V.LocalPath <> '') and UnderPath(V.LocalPath, Path))
        else
          Covers := (Path <> '') and UnderPath(Root, Path);
    Prog(_('Đang đọc ổ đĩa (WMI)…'));
    if WmiConnect(V.Server, 'root\cimv2', svc) then
    begin
      V.WmiOk := True;
      if not WmiQuery(svc, 'SELECT DeviceID, DriveLetter, Label, FileSystem, Capacity, FreeSpace FROM Win32_Volume', @RowVol) then
        V.Msg(_('Không đọc được danh sách ổ đĩa (WMI Win32_Volume): ') + WmiLastErr);
      Prog(_('Đang đọc Shadow Copy…'));
      V.VssOk := WmiQuery(svc, 'SELECT VolumeName, InstallDate FROM Win32_ShadowCopy', @RowShadow);
      if V.VssOk then
        WmiQuery(svc, 'SELECT Volume, DiffVolume, UsedSpace, MaxSpace FROM Win32_ShadowStorage', @RowStorage);
      Prog(_('Đang đọc hạn mức đĩa…'));
      WmiQuery(svc, 'SELECT VolumePath, State, DefaultLimit, DefaultWarningLimit FROM Win32_QuotaSetting', @RowQuota);
      WmiQuery(svc, 'SELECT QuotaVolume, Status FROM Win32_DiskQuota WHERE Status > 0', @RowDiskQuota);
      svc := Unassigned;
    end
    else
      V.Msg(_('Không kết nối được WMI') + IfThen(V.Server <> '', ' (' + V.Server + ')') + ': ' + WmiLastErr);
    Prog('BitLocker…');
    if WmiConnect(V.Server, 'root\CIMV2\Security\MicrosoftVolumeEncryption', svc) then
    begin
      WmiQuery(svc, 'SELECT * FROM Win32_EncryptableVolume', @RowBl);
      svc := Unassigned;
    end;
    Prog('FSRM…');
    if WmiConnect(V.Server, 'root\Microsoft\Windows\FSRM', svc) then
    begin
      V.FsrmOk := WmiQuery(svc, 'SELECT Path, Template, Size, Usage, SoftLimit, Disabled FROM MSFT_FSRMQuota', @RowFsrm);
      svc := Unassigned;
    end;
    if not V.IsAdmin and (V.Server = '') then
      V.Msg(_('tFolderAudit không chạy với quyền quản trị – BitLocker, Shadow Copy, quyền chia sẻ có thể không đọc được.'));
    Analyze(Result);
  finally
    volMap.Free;
    if coInit then
      CoUninitialize;
  end;
  V.ElapsedMs := GetTickCount64 - t0;
end;
{$ELSE}
begin
  Result := TVolResult.Create;
  Result.Root := Root;
  Result.When := Now;
  Result.Server := ServerOfPath(Root);
  Result.Msg(_('BitLocker, Shadow Copy, hạn mức và chia sẻ SMB chỉ kiểm tra được trên Windows.'));
  Analyze(Result);
end;
{$ENDIF}

function DemoVolumes(const Root: string): TVolResult;
var
  i: Integer;

  procedure Ace(var A: TAclEntryArray; const Sid: string; Mask: LongWord; Flags: Byte = 0);
  begin
    SetLength(A, Length(A) + 1);
    A[High(A)].Sid := Sid;
    A[High(A)].Allow := True;
    A[High(A)].Mask := Mask;
    A[High(A)].Flags := Flags;
  end;

begin
  Result := TVolResult.Create;
  Result.Demo := True;
  Result.Root := Root;
  Result.Server := 'FS01';
  Result.LocalPath := 'D:\Data';
  Result.When := Now;
  Result.IsAdmin := True;
  Result.WmiOk := True;
  Result.BlOk := True;
  Result.VssOk := True;
  Result.FsrmOk := True;
  Result.SharesOk := True;
  SetLength(Result.Vols, 3);
  for i := 0 to 2 do
    Result.Vols[i] := Default(TVolInfo);
  with Result.Vols[0] do
  begin
    Name := 'C:\'; VolLabel := 'System'; FS := 'NTFS'; Size := 127 * Int64(1 shl 30); Free := 48 * Int64(1 shl 30);
    BlKnown := True; BlProtection := 1; BlConversion := 1; BlPercent := 100; BlMethod := 'XTS-AES-128';
    BlProtectors := 'TPM, ' + _('mật khẩu khôi phục 48 số');
    VssCount := 0; QuotaState := 0;
  end;
  with Result.Vols[1] do
  begin
    Name := 'D:\'; VolLabel := 'Data'; FS := 'NTFS'; Size := 2048 * Int64(1 shl 30); Free := 612 * Int64(1 shl 30);
    Relevant := True;
    BlKnown := True; BlProtection := 0; BlConversion := 0; BlMethod := _('chưa mã hoá');
    VssCount := 14; VssOldest := Now - 13.6; VssNewest := Now - 0.3; VssUsed := 86 * Int64(1 shl 30);
    VssMax := 200 * Int64(1 shl 30); VssDiff := 'D:\';
    QuotaState := 1; QuotaLimit := -1; QuotaWarn := -1;
  end;
  with Result.Vols[2] do
  begin
    Name := 'E:\'; VolLabel := 'Backup'; FS := 'ReFS'; Size := 4096 * Int64(1 shl 30); Free := 1830 * Int64(1 shl 30);
    BlKnown := True; BlProtection := 1; BlConversion := 1; BlPercent := 100; BlMethod := 'XTS-AES-256';
    BlProtectors := 'TPM'; QuotaState := -1;
  end;
  SetLength(Result.Fsrm, 2);
  with Result.Fsrm[0] do
  begin
    Path := 'D:\Data\KeToan'; Template := '50 GB Limit'; Size := 50 * Int64(1 shl 30); Usage := 47 * Int64(1 shl 30);
    Relevant := True;
  end;
  with Result.Fsrm[1] do
  begin
    Path := 'D:\Data\Chung'; Template := ''; Size := 200 * Int64(1 shl 30); Usage := 61 * Int64(1 shl 30); Soft := True;
    Relevant := True;
  end;
  SetLength(Result.Shares, 4);
  for i := 0 to 3 do
    Result.Shares[i] := Default(TShareInfo);
  with Result.Shares[0] do
  begin
    Name := 'Data'; Path := 'D:\Data'; Covers := True; HasAcl := True; NtfsRead := True; Users := 37;
    Ace(Acl, SID_EVERYONE, MASK_FULL);
    Ace(Ntfs, 'S-1-5-32-544', MASK_FULL, 3);
    Ace(Ntfs, 'S-1-5-18', MASK_FULL, 3);
    Ace(Ntfs, SID_AUTH_USERS, MASK_MODIFY, 3);
  end;
  with Result.Shares[1] do
  begin
    Name := 'KeToan$'; Path := 'D:\Data\KeToan'; Hidden := True; HasAcl := True; NtfsRead := True; Users := 4;
    Ace(Acl, SID_AUTH_USERS, MASK_MODIFY);
    Ace(Ntfs, 'S-1-5-32-544', MASK_FULL, 3);
    Ace(Ntfs, 'KeToan-RW', MASK_MODIFY, 3);
    Ace(Ntfs, SID_AUTH_USERS, MASK_READEXEC, 3);
  end;
  with Result.Shares[2] do
  begin
    Name := 'Scan'; Path := 'D:\Scan'; HasAcl := True; NtfsRead := True;
    Ace(Acl, 'S-1-5-32-546', MASK_READEXEC);
    Ace(Acl, SID_EVERYONE, MASK_MODIFY);
    Ace(Ntfs, SID_EVERYONE, MASK_MODIFY, 3);
  end;
  with Result.Shares[3] do
  begin
    Name := 'D$'; Path := 'D:\'; Special := True; Hidden := True; Remark := 'Default share';
  end;
  Analyze(Result);
end;

{ ---------- báo cáo ---------- }

function Pct(A, B: Int64): string;
begin
  if B > 0 then
    Result := FmtPct(A * 100.0 / B)
  else
    Result := '';
end;

function LevelTag(L: TSecLevel): string;
begin
  Result := '<span class="lv" style="background:' + SecLevelColor(L) + '">' + HtmlEsc(SecLevelName(L)) + '</span>';
end;

const
  SEC_CSS = '.lv{display:inline-block;color:#fff;font-size:11px;font-weight:700;padding:1px 7px;border-radius:8px;white-space:nowrap}' +
    '.adv2{color:#475569;font-size:12.5px;margin-top:2px}.ok{color:#15803D;font-weight:700}.bad{color:#DC2626;font-weight:700}' +
    '.cv td{background:#EFF6FF!important}.small{font-size:12px;color:#64748B}';

procedure HtmlHead(h: TStrings; const Title, Root: string);
begin
  h.Add('<!doctype html>');
  h.Add('<html lang="' + CurLang + '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
  h.Add('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
  h.Add('<title>' + HtmlEsc(Title) + ' – ' + HtmlEsc(Root) + '</title>');
  h.Add('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
  h.Add('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
  h.Add('<style>' + ReportCss + SEC_CSS + '</style></head><body><div class="page">');
  h.Add('<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
    '</span></div><div class="tg">' + _(AppTagline) + '</div></div></header>');
  h.Add('<h1>' + HtmlEsc(Title) + '</h1>');
end;

procedure HtmlFoot(h: TStrings);
begin
  h.Add('<footer class="ft">' + _('Tạo bởi <b>') + AppName + ' ' + AppVersion + _('</b> lúc ') + FmtDate(Now) +
    _(' · Nhà phát triển <a class="tin" href="') + DeveloperUrl + '"><b>tin</b><span>software</span></a><br>' +
    HtmlEsc(_(PrivacyNote)) + '</footer>');
  h.Add('</div></body></html>');
end;

procedure VolSections(h: TStrings; V: TVolResult);
var
  i, k: Integer;
  e: TEffRowArray;
  s: string;
begin
  if V = nil then
    Exit;
  if Length(V.Notes) > 0 then
  begin
    h.Add(_('<section class="card"><h2>Ổ đĩa & chia sẻ – cần chú ý</h2><div class="tw"><table><thead><tr><th>Mức</th><th>Mục</th><th>Phát hiện</th></tr></thead><tbody>'));
    for i := 0 to High(V.Notes) do
      with V.Notes[i] do
        h.Add('<tr><td>' + LevelTag(Level) + '</td><td>' + HtmlEsc(Area) + '</td><td><b>' + HtmlEsc(Title) + '</b>' +
          IfThen(Detail <> '', '<div class="small">' + HtmlEsc(Detail) + '</div>') +
          IfThen(Advice <> '', '<div class="adv2">' + HtmlEsc(Advice) + '</div>') + '</td></tr>');
    h.Add('</tbody></table></div></section>');
  end;
  if Length(V.Vols) > 0 then
  begin
    h.Add(_('<section class="card"><h2>Ổ đĩa: BitLocker · Shadow Copy · hạn mức</h2><div class="tw"><table><thead><tr>') +
      _('<th>Ổ</th><th class="n">Dung lượng</th><th class="n">Còn trống</th><th>BitLocker</th><th>Shadow Copy</th><th>Hạn mức NTFS</th></tr></thead><tbody>'));
    for i := 0 to High(V.Vols) do
      with V.Vols[i] do
      begin
        if BlKnown then
          s := '<span class="' + IfThen((BlConversion = 1) and (BlProtection = 1), 'ok', 'bad') + '">' +
            HtmlEsc(BlConversionText(BlConversion, BlPercent)) + '</span><div class="small">' + HtmlEsc(BlProtectionText(BlProtection)) +
            IfThen(BlConversion <> 0, ' · ' + HtmlEsc(BlMethod)) + IfThen(BlProtectors <> '', '<br>' + _('khoá: ') +
            HtmlEsc(BlProtectors)) + '</div>'
        else
          s := '<span class="small">' + _('không rõ') + '</span>';
        h.Add('<tr' + IfThen(Relevant, ' class="cv"') + '><td><b>' + HtmlEsc(Name) + '</b> ' + HtmlEsc(VolLabel) +
          '<div class="small">' + HtmlEsc(FS) + IfThen(Relevant, _(' · chứa thư mục đang kiểm tra')) + '</div></td><td class="n">' +
          FmtSize(Size) + '</td><td class="n">' + FmtSize(Free) + ' (' + Pct(Free, Size) + ')</td><td>' + s + '</td><td>' +
          IfThen(not V.VssOk, '<span class="small">' + _('không rõ') + '</span>',
          IfThen(VssCount = 0, '<span class="bad">' + _('không có') + '</span>',
          '<b>' + IntToStr(VssCount) + _(' bản</b><div class="small">') + FmtDate(VssOldest) + ' → ' + FmtDate(VssNewest) +
          '<br>' + _('vùng lưu: ') + FmtSize(VssUsed) + ' / ' + IfThen(VssMax < 0, _('không giới hạn'), FmtSize(VssMax)) +
          IfThen(VssDiff <> '', _(' trên ') + HtmlEsc(VssDiff)) + '</div>')) + '</td><td>' +
          HtmlEsc(QuotaStateText(QuotaState)) + IfThen(QuotaOver > 0, '<div class="bad">' + IntToStr(QuotaOver) +
          _(' người dùng chạm / vượt') + '</div>') + '</td></tr>');
      end;
    h.Add('</tbody></table></div></section>');
  end;
  if Length(V.Fsrm) > 0 then
  begin
    h.Add(_('<section class="card"><h2>Hạn mức FSRM</h2><div class="tw"><table><thead><tr><th>Thư mục</th><th>Loại</th><th class="n">Hạn mức</th><th class="n">Đã dùng</th><th class="n">%</th><th>Mẫu</th></tr></thead><tbody>'));
    for i := 0 to High(V.Fsrm) do
      with V.Fsrm[i] do
        h.Add('<tr' + IfThen(Relevant, ' class="cv"') + '><td class="p">' + HtmlEsc(Path) + '</td><td>' +
          IfThen(Disabled, _('tắt'), IfThen(Soft, _('mềm (chỉ cảnh báo)'), _('cứng (chặn)'))) + '</td><td class="n">' +
          FmtSize(Size) + '</td><td class="n">' + FmtSize(Usage) + '</td><td class="n">' + Pct(Usage, Size) + '</td><td>' +
          HtmlEsc(Template) + '</td></tr>');
    h.Add('</tbody></table></div></section>');
  end;
  if Length(V.Shares) > 0 then
  begin
    h.Add(_('<section class="card"><h2>Chia sẻ SMB & quyền thực tế</h2>') +
      _('<p class="note">Quyền thực tế khi truy cập qua mạng = phần chung của quyền chia sẻ và quyền NTFS (lấy mức chặt hơn). ') +
      _('Bảng tính theo tài khoản / nhóm ghi trực tiếp trong ACL ở gốc chia sẻ (Everyone & Authenticated Users của quyền chia sẻ áp cho mọi người) – chưa mở rộng thành viên nhóm; xem thẻ Phân quyền để có đủ từng người dùng.</p>'));
    for i := 0 to High(V.Shares) do
      with V.Shares[i] do
      begin
        if Special then
          Continue;
        h.Add('<h3>' + HtmlEsc(IfThen(V.Server <> '', '\\' + V.Server + '\', '') + Name) + ' <span class="small">→ ' +
          HtmlEsc(Path) + IfThen(Covers, _(' · chứa thư mục đang kiểm tra')) + IfThen(Users > 0, ' · ' + IntToStr(Users) +
          _(' phiên đang mở')) + '</span></h3>');
        e := V.Effective(i);
        if Length(e) = 0 then
        begin
          h.Add('<p class="small">' + _('không đọc được quyền chia sẻ') + '</p>');
          Continue;
        end;
        h.Add(_('<div class="tw"><table><thead><tr><th>Tài khoản / nhóm</th><th>Quyền chia sẻ</th><th>Quyền NTFS (gốc)</th><th>Quyền thực tế</th></tr></thead><tbody>'));
        for k := 0 to High(e) do
          h.Add('<tr><td>' + HtmlEsc(e[k].Account) + '</td><td>' + HtmlEsc(e[k].Share) + '</td><td>' + HtmlEsc(e[k].Ntfs) +
            '</td><td><b>' + HtmlEsc(e[k].Eff) + '</b></td></tr>');
        h.Add('</tbody></table></div>');
      end;
    h.Add('</section>');
  end;
  if Length(V.Msgs) > 0 then
  begin
    h.Add('<section class="card warn"><ul class="adv">');
    for i := 0 to High(V.Msgs) do
      h.Add('<li>' + HtmlEsc(V.Msgs[i]) + '</li>');
    h.Add('</ul></section>');
  end;
end;

procedure WriteVolHtml(R: TVolResult; const FileName: string);
var
  h: TStringList;
begin
  h := TStringList.Create;
  try
    HtmlHead(h, _('Báo cáo ổ đĩa & chia sẻ'), R.Root);
    h.Add('<div class="meta">' + _('<span>Thư mục: <b>') + HtmlEsc(R.Root) + '</b></span>' +
      IfThen(R.Server <> '', _('<span>Máy chủ: <b>') + HtmlEsc(R.Server) + '</b></span>') +
      IfThen(R.LocalPath <> '', _('<span>Trên máy chủ: <b>') + HtmlEsc(R.LocalPath) + '</b></span>') +
      _('<span>Máy: <b>') + HtmlEsc(MachineName) + '</b></span>' +
      _('<span>Thời điểm: <b>') + FmtDate(R.When) + '</b></span></div>');
    VolSections(h, R);
    HtmlFoot(h);
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

procedure WriteVolCsv(R: TVolResult; const FileName: string; Sep: Char);
var
  h: TStringList;
  i, k: Integer;
  e: TEffRowArray;
begin
  h := TStringList.Create;
  try
    h.Add(CsvField(_('Phần'), Sep) + Sep + CsvField(_('Tên'), Sep) + Sep + CsvField(_('Mục'), Sep) + Sep + CsvField(_('Giá trị'), Sep));
    for i := 0 to High(R.Vols) do
      with R.Vols[i] do
      begin
        h.Add(CsvField(_('Ổ đĩa'), Sep) + Sep + CsvField(Name, Sep) + Sep + 'BitLocker' + Sep +
          CsvField(IfThen(BlKnown, BlConversionText(BlConversion, BlPercent) + ' · ' + BlProtectionText(BlProtection) + ' · ' +
          BlMethod + ' · ' + BlProtectors, _('không rõ')), Sep));
        h.Add(CsvField(_('Ổ đĩa'), Sep) + Sep + CsvField(Name, Sep) + Sep + 'Shadow Copy' + Sep +
          CsvField(IntToStr(VssCount) + IfThen(VssCount > 0, ' · ' + FmtDate(VssOldest) + ' → ' + FmtDate(VssNewest)), Sep));
        h.Add(CsvField(_('Ổ đĩa'), Sep) + Sep + CsvField(Name, Sep) + Sep + CsvField(_('Hạn mức NTFS'), Sep) + Sep +
          CsvField(QuotaStateText(QuotaState), Sep));
      end;
    for i := 0 to High(R.Fsrm) do
      h.Add('FSRM' + Sep + CsvField(R.Fsrm[i].Path, Sep) + Sep + CsvField(_('Đã dùng / hạn mức (byte)'), Sep) + Sep +
        IntToStr(R.Fsrm[i].Usage) + ' / ' + IntToStr(R.Fsrm[i].Size));
    for i := 0 to High(R.Shares) do
    begin
      if R.Shares[i].Special then
        Continue;
      e := R.Effective(i);
      for k := 0 to High(e) do
        h.Add(CsvField(_('Chia sẻ'), Sep) + Sep + CsvField(R.Shares[i].Name, Sep) + Sep + CsvField(e[k].Account, Sep) + Sep +
          CsvField(_('chia sẻ: ') + e[k].Share + ' · NTFS: ' + e[k].Ntfs + _(' · thực tế: ') + e[k].Eff, Sep));
    end;
    for i := 0 to High(R.Notes) do
      h.Add(CsvField(_('Cần chú ý'), Sep) + Sep + CsvField(SecLevelName(R.Notes[i].Level), Sep) + Sep +
        CsvField(R.Notes[i].Title, Sep) + Sep + CsvField(R.Notes[i].Detail, Sep));
    h[0] := #$EF#$BB#$BF + h[0];
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

function OwnersTotal(R: TSecResult): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(R.Owners) do
    Inc(Result, R.Owners[i].Size);
end;

procedure WriteSecHtml(R: TSecResult; V: TVolResult; const FileName: string);
var
  h: TStringList;
  i, c, shown: Integer;
  l: TSecLevel;
  s: string;
begin
  h := TStringList.Create;
  try
    HtmlHead(h, _('Báo cáo bảo mật & tuân thủ'), R.Root);
    h.Add('<div class="meta">' + _('<span>Thư mục: <b>') + HtmlEsc(R.Root) + '</b></span>' +
      _('<span>Máy: <b>') + HtmlEsc(MachineName) + '</b></span>' +
      _('<span>Thời điểm: <b>') + FmtDate(R.When) + '</b></span>' +
      _('<span>Kiểm tra: <b>') + IfThen(R.DeepDone, _('nhanh + sâu'), IfThen(R.Partial, _('sâu (dừng giữa chừng)'), _('nhanh'))) +
      '</b></span>' + _('<span>File đã xét: <b>') + FmtInt(R.FilesSeen) + '</b></span></div>');
    s := '<div class="kpis">';
    for l := slHigh to slInfo do
      s := s + '<div class="kpi"><div class="v" style="color:' + SecLevelColor(l) + '">' + FmtInt(R.LevelCount(l)) +
        '</div><div class="l">' + HtmlEsc(SecLevelName(l)) + '</div></div>';
    h.Add(s + '</div>');
    h.Add(_('<section class="card"><h2>Tóm tắt theo nhóm</h2><div class="tw"><table><thead><tr><th>Nhóm</th><th class="n">Phát hiện</th><th>Ý nghĩa & khuyến nghị</th></tr></thead><tbody>'));
    for c := 0 to SEC_CATS - 1 do
      if R.CatCount(c) > 0 then
        h.Add('<tr><td><b>' + HtmlEsc(SecCatName(c)) + '</b></td><td class="n">' + FmtInt(R.CatCount(c)) + '</td><td class="adv2">' +
          HtmlEsc(SecCatAdvice(c)) + '</td></tr>');
    if Length(R.Findings) = 0 then
      h.Add(_('<tr><td colspan="3">Không có phát hiện nào.</td></tr>'));
    h.Add('</tbody></table></div>');
    if not R.DeepDone then
      h.Add(_('<p class="note">Chưa kiểm tra sâu: luồng dữ liệu phụ (ADS), người dùng & tác nhân khôi phục EFS, desktop.ini, chủ sở hữu file.</p>'));
    h.Add('</section>');
    if Length(R.Findings) > 0 then
    begin
      h.Add(_('<section class="card"><h2>Chi tiết (mức cao trước)</h2><div class="tw"><table><thead><tr><th>Mức</th><th>Nhóm</th><th>Đường dẫn</th><th class="n">Số mục</th><th class="n">Dung lượng</th><th>Chi tiết</th></tr></thead><tbody>'));
      shown := 0;
      for i := 0 to High(R.Findings) do
      begin
        if shown >= 3000 then
        begin
          h.Add('<tr><td colspan="6">' + _('… còn ') + FmtInt(Length(R.Findings) - shown) + _(' dòng – xem đủ trong file CSV.') + '</td></tr>');
          Break;
        end;
        Inc(shown);
        with R.Findings[i] do
          h.Add('<tr><td>' + LevelTag(Level) + '</td><td>' + HtmlEsc(SecCatName(Cat)) + '</td><td class="p">' +
            HtmlEsc(IfThen(Rel = '', R.Root, Rel)) + '</td><td class="n">' + IfThen(Count > 0, FmtInt(Count)) + '</td><td class="n">' +
            IfThen(Size > 0, FmtSize(Size)) + '</td><td>' + HtmlEsc(Detail) + '</td></tr>');
      end;
      h.Add('</tbody></table></div>' + IfThen(R.Truncated, _('<p class="note">Quá nhiều phát hiện – chỉ giữ phần đầu.</p>')) + '</section>');
    end;
    if Length(R.Owners) > 0 then
    begin
      h.Add(_('<section class="card"><h2>Dung lượng theo chủ sở hữu</h2><div class="tw"><table><thead><tr><th>Chủ sở hữu</th><th class="n">File</th><th class="n">Thư mục</th><th class="n">Dung lượng</th><th class="n">%</th></tr></thead><tbody>'));
      for i := 0 to Min(High(R.Owners), 199) do
        with R.Owners[i] do
          h.Add('<tr><td>' + IfThen(Orphan, '<span class="bad">') + HtmlEsc(Account) + IfThen(Orphan, _(' – SID mồ côi</span>')) +
            '</td><td class="n">' + FmtInt(Files) + '</td><td class="n">' + FmtInt(Dirs) + '</td><td class="n">' + FmtSize(Size) +
            '</td><td class="n">' + Pct(Size, OwnersTotal(R)) + '</td></tr>');
      h.Add('</tbody></table></div></section>');
    end;
    VolSections(h, V);
    if Length(R.Msgs) > 0 then
    begin
      h.Add('<section class="card warn"><ul class="adv">');
      for i := 0 to High(R.Msgs) do
        h.Add('<li>' + HtmlEsc(R.Msgs[i]) + '</li>');
      h.Add('</ul></section>');
    end;
    h.Add(_('<p class="note">tFolderAudit chỉ đọc: không đổi tên, không xoá, không đổi thuộc tính hay quyền. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm.</p>'));
    HtmlFoot(h);
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

end.
