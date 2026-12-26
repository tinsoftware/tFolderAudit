{ tFolderAudit – mã kích hoạt Pro.
  Mã = "TFA1-" + base64url(nội dung JSON) + "." + base64url(chữ ký Ed25519 của nội dung).
  App chỉ giữ KHOÁ CÔNG KHAI để xác minh – không cần mạng (máy chủ nội bộ không ra Internet vẫn dùng được).
  Hai cách nhận mã:
    - offline: dán mã dài / mở file .lic do tinsoftware cấp (gắn tên tổ chức + số máy, không gắn máy cụ thể);
    - online : nhập mã ngắn TFA-XXXX-XXXX-XXXX-XXXX → máy chủ đếm số máy, trả về mã dài gắn mã máy này.
  Hạn dùng: vĩnh viễn (dùng mãi các bản phát hành trước hạn cập nhật "upd") hoặc theo năm (hết "exp" thì khoá Pro).
  Chưa có mã: dùng thử Pro 30 ngày tính từ lần chạy đầu (ghi ở nhiều nơi, sửa tay = hết hạn dùng thử).
  Không phụ thuộc LCL (dùng chung giao diện, dòng lệnh, bản NAS). }
unit tfa_license;

{$mode objfpc}{$H+}

interface

const
  TRIAL_DAYS = 30;
  { máy chủ kích hoạt chung tKit (tBox – tbox.tinsoftware.net, bản quyền chung mọi app máy tính tinsoftware);
    đổi bằng biến môi trường TFA_LICENSE_API }
  LICENSE_API_DEFAULT = 'https://tbox.tinsoftware.net/api/tkit';
  { mã app trong hệ bản quyền chung tKit – mã của app khác (tiền tố khác) không mở được app này }
  KIT_APP = 'tfa';
  LICENSE_BUY_URL = 'https://tinsoftware.net/app/tfolderaudit#mua';   // khung Mua bản quyền Pro (gói, giá → trang thanh toán tBox)

type
  TLicPlan = (lpPerpetual, lpAnnual);

  TLicense = record
    Id: string;           // số mã (L-000123)
    Key: string;          // mã ngắn (kích hoạt online) – nếu có
    Org: string;          // tên tổ chức (hiện trên báo cáo & Giới thiệu)
    Seats: Integer;       // số máy được dùng
    Plan: TLicPlan;
    Issued: TDateTime;
    Expires: TDateTime;   // theo năm: hết hạn dùng Pro; 0 = không hạn
    Updates: TDateTime;   // được dùng các bản phát hành tới ngày này; 0 = không giới hạn
    Mid: string;          // mã máy (kích hoạt online); '' = không gắn máy
    Raw: string;          // nguyên văn mã dài
    Suite: Boolean;       // mã trọn bộ tKit (TKS – mở mọi app tKit)
    Apps: string;         // trọn bộ: "*" hoặc mã app ngăn cách ","
    Shared: Boolean;      // lấy từ kho chung tkit.lic của máy (kích hoạt ở app tKit khác)
  end;

  TProState = (
    psTrial,         // đang dùng thử
    psTrialExpired,  // hết dùng thử, chưa có mã
    psLicensed,      // đã kích hoạt, còn hạn
    psLicExpired,    // mã theo năm đã hết hạn
    psLicTooNew      // mã vĩnh viễn – bản app này phát hành sau hạn cập nhật
  );

{ Xác minh mã dài (chữ ký, đúng máy). Err = lý do khi sai. }
function ParseLicense(const Text: string; out L: TLicense; out Err: string): Boolean;
{ Mã đang dùng (file license.lic trong thư mục cấu hình, hoặc biến môi trường TFA_LICENSE = mã / đường dẫn file). }
function CurrentLicense(out L: TLicense): Boolean;
{ Cài mã dài (dán / file .lic). }
function InstallLicense(const TextOrFile: string; out L: TLicense; out Err: string): Boolean;
{ Kích hoạt online bằng mã ngắn (hoặc mã dài đã có, để gắn máy). }
function ActivateOnline(const Key: string; out L: TLicense; out Err: string): Boolean;
{ Gỡ mã khỏi máy này (online: trả lại 1 chỗ máy cho máy chủ). }
function RemoveLicense(out Msg: string): Boolean;
function LicenseFile: string;
function IsShortKey(const S: string): Boolean;
function IsLongLicense(const S: string): Boolean;

{ Mã máy (16 hex, nhóm 4) – từ MachineGuid (Windows) / machine-id (Linux) / IOPlatformUUID (macOS). }
function MachineId: string;
function MachineName: string;
function BuildDate: TDateTime;

function ProState: TProState;
procedure ResetProState;
function TrialDaysLeft: Integer;
{ Một dòng tình trạng: "Pro – Công ty X · 5 máy · hạn 31/12/2027" / "Dùng thử Pro: còn 12 ngày" … }
function ProStatusText: string;
{ Gợi ý cách mở khoá (cho thông báo "… là tính năng PRO"). }
function ProUnlockHint: string;
function PlanName(P: TLicPlan): string;
function LicenseApi: string;
{ "tFolderAudit" / "tKit Trọn bộ – mọi app tKit…" (dòng Áp dụng cho) }
function LicenseAppliesText: string;

implementation

uses
  {$IFDEF WINDOWS}Registry,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  Classes, SysUtils, DateUtils, IniFiles, StrUtils, fpjson, jsonparser,
  tkit_sha256, tkit_license, tfa_profiles, tfa_mail, tfa_brand, tfa_i18n;

const
  TRIAL_SALT = 'tFolderAudit|trial|v1|';   {noi18n}

var
  GStateDone: Boolean = False;
  GProLock: TRTLCriticalSection;   // bản máy chủ gọi ProState từ nhiều luồng HTTP
  GState: TProState;
  GLic: TLicense;
  GHasLic: Boolean;
  GTrialStart: TDateTime;
  GMid: string = '';

{ ---------------- tiện ích ---------------- }

function StripSpaces(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if not (S[i] in [' ', #9, #10, #13]) then
      Result := Result + S[i];
end;

function ParseIsoDate(const S: string): TDateTime;
var
  y, m, d: Integer;
begin
  Result := 0;
  if Length(S) < 10 then
    Exit;
  y := StrToIntDef(Copy(S, 1, 4), 0);
  m := StrToIntDef(Copy(S, 6, 2), 0);
  d := StrToIntDef(Copy(S, 9, 2), 0);
  if not TryEncodeDate(y, m, d, Result) then
    Result := 0;
end;

function BuildDate: TDateTime;
const
  BD = {$I %DATE%};   // yyyy/mm/dd lúc biên dịch
begin
  Result := ParseIsoDate(BD);
  if Result = 0 then
    Result := Date;
end;

function ReadTextFile(const FN: string): string;
var
  sl: TStringList;
begin
  Result := '';
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(FN);
      Result := sl.Text;
    except
      Result := '';
    end;
  finally
    sl.Free;
  end;
end;

procedure WriteTextFile(const FN, S: string);
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Text := S;
    sl.SaveToFile(FN);
  finally
    sl.Free;
  end;
end;

procedure EnsureKit;
begin
  if KitAppKey = '' then
    KitLicInit(KIT_APP, 'TFA', AppName, MachineId);   {noi18n}
end;

function IsLongLicense(const S: string): Boolean;
begin
  EnsureKit;
  Result := KitIsLongLicense(S);
end;

function IsShortKey(const S: string): Boolean;
begin
  EnsureKit;
  Result := KitIsShortKey(S);
end;

function PlanName(P: TLicPlan): string;
begin
  if P = lpAnnual then
    Result := _('theo năm')
  else
    Result := _('vĩnh viễn');
end;

function LicenseApi: string;
begin
  Result := Trim(SysUtils.GetEnvironmentVariable('TFA_LICENSE_API'));
  if Result = '' then
    Result := LICENSE_API_DEFAULT;
  while (Result <> '') and (Result[Length(Result)] = '/') do
    Delete(Result, Length(Result), 1);
end;

{ ---------------- mã máy ---------------- }

function RawMachineId: string;
{$IFDEF WINDOWS}
var
  r: TRegistry;
{$ENDIF}
begin
  Result := '';
  {$IFDEF WINDOWS}
  r := TRegistry.Create(KEY_READ or KEY_WOW64_64KEY);
  try
    r.RootKey := HKEY_LOCAL_MACHINE;
    if r.OpenKeyReadOnly('SOFTWARE\Microsoft\Cryptography') then
      Result := r.ReadString('MachineGuid');
  except
    Result := '';
  end;
  r.Free;
  {$ELSE}
  Result := Trim(ReadTextFile('/etc/machine-id'));
  if Result = '' then
    Result := Trim(ReadTextFile('/var/lib/dbus/machine-id'));
  {$IFDEF DARWIN}
  if Result = '' then
    Result := Trim(ReadTextFile('/Library/Preferences/SystemConfiguration/com.apple.computer.uuid'));
  {$ENDIF}
  {$ENDIF}
  if Result = '' then
    Result := MachineName;
end;

function MachineName: string;
begin
  {$IFDEF WINDOWS}
  Result := SysUtils.GetEnvironmentVariable('COMPUTERNAME');
  {$ELSE}
  Result := Trim(ReadTextFile('/etc/hostname'));
  if Result = '' then
    Result := SysUtils.GetEnvironmentVariable('HOSTNAME');
  {$ENDIF}
end;

function MachineId: string;
var
  h: string;
begin
  if GMid = '' then
  begin
    h := UpperCase(Copy(Sha256String('tFolderAudit|mid|' + LowerCase(RawMachineId)), 1, 16));   {noi18n}
    GMid := Copy(h, 1, 4) + '-' + Copy(h, 5, 4) + '-' + Copy(h, 9, 4) + '-' + Copy(h, 13, 4);
  end;
  Result := GMid;
end;

{ ---------------- xác minh mã ---------------- }

function ParseLicense(const Text: string; out L: TLicense; out Err: string): Boolean;
var
  k: TKitLic;
begin
  EnsureKit;
  L := Default(TLicense);
  Result := KitParseLicense(Text, k, Err);
  if not Result then
    Exit;
  L.Id := k.Id;
  L.Key := k.Key;
  L.Org := k.Org;
  L.Seats := k.Seats;
  if k.Plan = klpAnnual then
    L.Plan := lpAnnual
  else
    L.Plan := lpPerpetual;
  L.Issued := k.Issued;
  L.Expires := k.Expires;
  L.Updates := k.Updates;
  L.Mid := k.Mid;
  L.Raw := k.Raw;
  L.Suite := k.Suite;
  L.Apps := k.Apps;
end;

function LicenseFile: string;
begin
  Result := ConfigDir + 'license.lic';
end;

function LoadLicenseText: string;
var
  e: string;
begin
  e := Trim(SysUtils.GetEnvironmentVariable('TFA_LICENSE'));
  if e <> '' then
  begin
    if FileExists(e) then
      Exit(ReadTextFile(e));
    Exit(e);
  end;
  if FileExists(LicenseFile) then
    Result := ReadTextFile(LicenseFile)
  else
    Result := '';
end;

function CurrentLicense(out L: TLicense): Boolean;
begin
  ProState;
  L := GLic;
  Result := GHasLic;
end;

procedure SaveLicense(const L: TLicense);
var
  e: string;
begin
  WriteTextFile(LicenseFile, L.Raw);
  {$IFDEF UNIX}
  FpChmod(LicenseFile, &600);
  {$ENDIF}
  // mã trọn bộ: ghi thêm vào kho chung của máy – các app tKit khác tự nhận
  if L.Suite then
    KitSuiteSave(L.Raw, e);
  ResetProState;
end;

function InstallLicense(const TextOrFile: string; out L: TLicense; out Err: string): Boolean;
var
  t: string;
begin
  t := Trim(TextOrFile);
  if (t <> '') and not IsLongLicense(t) and FileExists(t) then
    t := ReadTextFile(t);
  Result := ParseLicense(t, L, Err);
  if not Result then
    Exit;
  if (L.Plan = lpAnnual) and (L.Expires > 0) and (Date > L.Expires) then
  begin
    Err := Format(_('Mã kích hoạt đã hết hạn ngày %s.'), [FormatDateTime('dd"/"mm"/"yyyy', L.Expires)]);
    Exit(False);
  end;
  try
    SaveLicense(L);
  except
    on E: Exception do
    begin
      Err := Format(_('Không ghi được file mã kích hoạt: %s'), [E.Message]);
      Exit(False);
    end;
  end;
end;

{ ---------------- online ---------------- }

function JsonEsc(const S: string): string;
begin
  Result := '"' + StringToJSONString(S) + '"';
end;

function PostJson(const Path, Body: string; out Resp: TJSONObject; out Err: string): Boolean;
var
  dir, req, outf, o, http: string;
  code: Integer;
  js: TJSONData;
begin
  Result := False;
  Resp := nil;
  Err := '';
  if CurlExe = '' then
  begin
    Err := _('Máy này không có curl – không kích hoạt online được. Hãy xin mã kích hoạt offline (mã dài / file .lic).');
    Exit;
  end;
  dir := ConfigDir + 'tmp' + PathDelim;
  ForceDirectories(dir);
  // tên riêng mỗi tiến trình – giao diện, dòng lệnh, lịch chạy cùng lúc không ghi đè nhau
  req := dir + 'lic_req_' + IntToStr(GetProcessID) + '_' + IntToStr(GetTickCount64) + '.json';
  outf := ChangeFileExt(req, '.resp.json');
  WriteTextFile(req, Body);
  SysUtils.DeleteFile(outf);
  try
    if not RunCapture(CurlExe, ['-sS', '-m', '30', '-X', 'POST', '-H', 'Content-Type: application/json',
      '--data-binary', '@' + req, '-o', outf, '-w', '%{http_code}', LicenseApi + Path], o, code) or (code <> 0) then
    begin
      Err := Format(_('Không kết nối được máy chủ kích hoạt (%s). Máy không ra Internet thì dùng mã offline.'),
        [Trim(o)]);
      Exit;
    end;
    http := Trim(o);
    js := nil;
    try
      js := GetJSON(ReadTextFile(outf));
    except
      js := nil;
    end;
    if not (js is TJSONObject) then
    begin
      js.Free;
      Err := Format(_('Máy chủ kích hoạt trả lời không hợp lệ (HTTP %s).'), [http]);
      Exit;
    end;
    Resp := TJSONObject(js);
    if Resp.Get('error', '') <> '' then
    begin
      Err := Resp.Get('error', '');
      FreeAndNil(Resp);
      Exit;
    end;
    Result := True;
  finally
    SysUtils.DeleteFile(req);
    SysUtils.DeleteFile(outf);
  end;
end;

function ActivateOnline(const Key: string; out L: TLicense; out Err: string): Boolean;
var
  k, body: string;
  r: TJSONObject;
begin
  Result := False;
  L := Default(TLicense);
  k := UpperCase(StripSpaces(Key));
  if IsLongLicense(Key) then
  begin
    // mã dài có số mã → xin máy chủ gắn máy (đếm chỗ)
    if not ParseLicense(Key, L, Err) then
      Exit;
    if L.Key = '' then
      Exit(InstallLicense(Key, L, Err));
    k := L.Key;
  end;
  if not IsShortKey(k) then
  begin
    Err := _('Mã ngắn có dạng TFA-XXXX-XXXX-XXXX-XXXX (mã trọn bộ tKit: TKS-XXXX-XXXX-XXXX-XXXX).');
    Exit;
  end;
  body := '{"app":"' + KIT_APP + '","key":' + JsonEsc(k) + ',"mid":' + JsonEsc(KitMidForKey(k)) + ',"host":' + JsonEsc(MachineName) +
    ',"ver":' + JsonEsc(AppVersion) + '}';
  if not PostJson('/activate', body, r, Err) then
    Exit;
  try
    Result := InstallLicense(r.Get('lic', ''), L, Err);
  finally
    r.Free;
  end;
end;

function RemoveLicense(out Msg: string): Boolean;
var
  L: TLicense;
  r: TJSONObject;
  e: string;
begin
  Msg := '';
  Result := True;
  if CurrentLicense(L) and (L.Mid <> '') and (L.Key <> '') then
  begin
    if PostJson('/deactivate', '{"app":"' + KIT_APP + '","key":' + JsonEsc(L.Key) + ',"mid":' + JsonEsc(KitMidForKey(L.Raw)) + '}', r, e) then
    begin
      r.Free;
      if L.Suite then
        Msg := _('Đã gỡ tFolderAudit khỏi mã trọn bộ trên máy này (máy chỉ trả chỗ khi không còn app tKit nào dùng mã).')
      else
        Msg := _('Đã trả lại 1 chỗ máy cho mã này – có thể kích hoạt trên máy khác.');
    end
    else
      Msg := Format(_('Chưa báo được máy chủ (%s) – chỗ máy này vẫn tính cho tới khi tinsoftware gỡ giúp.'), [e]);
  end;
  if FileExists(LicenseFile) and not SysUtils.DeleteFile(LicenseFile) then
  begin
    Msg := _('Không xoá được file mã kích hoạt.');
    Result := False;
  end;
  // mã trọn bộ: gỡ cả kho chung của máy (không thì tFolderAudit tự nhận lại); app tKit khác cần kích hoạt lại
  if L.Suite and FileExists(KitSuiteFile) then
  begin
    KitSuiteRemove;
    Msg := Trim(Msg + ' ' + _('Đã gỡ mã tKit Trọn bộ khỏi máy này – các app tKit khác cần kích hoạt lại.'));
  end;
  ResetProState;
end;

{ ---------------- dùng thử ---------------- }

function TrialStamp(D: TDateTime): string;
var
  s: string;
begin
  s := FormatDateTime('yyyymmdd', D);
  Result := s + '-' + Copy(Sha256String(TRIAL_SALT + s + '|' + MachineId), 1, 10);
end;

{ đọc dấu: 0 = không có; -1 = bị sửa; còn lại = ngày bắt đầu }
function ParseStamp(const S: string): TDateTime;
var
  d: TDateTime;
  t: string;
begin
  t := Trim(S);
  if t = '' then
    Exit(0);
  d := ParseIsoDate(Copy(t, 1, 4) + '-' + Copy(t, 5, 2) + '-' + Copy(t, 7, 2));
  if (d = 0) or (TrialStamp(d) <> t) or (d > Date + 1) then
    Exit(-1);
  Result := d;
end;

function HomeStampFile: string;
begin
  {$IFDEF WINDOWS}
  Result := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('LOCALAPPDATA')) + 'tinsoftware' +
    PathDelim + '.tfa';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(GetUserDir) + '.local' + PathDelim + 'share' + PathDelim + 'tinsoftware' +
    PathDelim + '.tfa';
  {$ENDIF}
end;

function ReadStamps(out Stamps: array of string): Integer;
var
  ini: TIniFile;
  {$IFDEF WINDOWS}
  r: TRegistry;
  {$ENDIF}
begin
  Stamps[0] := '';
  Stamps[1] := '';
  Stamps[2] := '';
  try
    ini := TIniFile.Create(ConfigDir + 'pro.ini');
    try
      Stamps[0] := ini.ReadString('trial', 't', '');
    finally
      ini.Free;
    end;
  except
  end;
  Stamps[1] := Trim(ReadTextFile(HomeStampFile));
  {$IFDEF WINDOWS}
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKeyReadOnly('Software\tinsoftware\tFolderAudit') and r.ValueExists('t') then
      Stamps[2] := r.ReadString('t');
  except
  end;
  r.Free;
  {$ENDIF}
  Result := 3;
end;

procedure WriteStamps(const S: string);
var
  ini: TIniFile;
  {$IFDEF WINDOWS}
  r: TRegistry;
  {$ENDIF}
begin
  try
    ini := TIniFile.Create(ConfigDir + 'pro.ini');
    try
      if ini.ReadString('trial', 't', '') = '' then
        ini.WriteString('trial', 't', S);
    finally
      ini.Free;
    end;
  except
  end;
  try
    if not FileExists(HomeStampFile) then
    begin
      ForceDirectories(ExtractFileDir(HomeStampFile));
      WriteTextFile(HomeStampFile, S);
    end;
  except
  end;
  {$IFDEF WINDOWS}
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey('Software\tinsoftware\tFolderAudit', True) and not r.ValueExists('t') then
      r.WriteString('t', S);
  except
  end;
  r.Free;
  {$ENDIF}
end;

function ComputeTrialStart: TDateTime;
var
  st: array[0..2] of string;
  i: Integer;
  d: TDateTime;
begin
  ReadStamps(st);
  Result := 0;
  for i := 0 to 2 do
  begin
    d := ParseStamp(st[i]);
    if d < 0 then
      Exit(Date - 10 * TRIAL_DAYS);   // dấu bị sửa → coi như hết dùng thử
    if (d > 0) and ((Result = 0) or (d < Result)) then
      Result := d;
  end;
  if Result = 0 then
    Result := Date;
  WriteStamps(TrialStamp(Result));
end;

function TrialDaysLeft: Integer;
begin
  ProState;
  if GTrialStart = 0 then
    Exit(0);
  Result := TRIAL_DAYS - Trunc(Date - GTrialStart);
  if Result < 0 then
    Result := 0;
  if Result > TRIAL_DAYS then
    Result := TRIAL_DAYS;
end;

{ ---------------- tình trạng ---------------- }

{ chưa có mã riêng: dùng mã trọn bộ tKit đã kích hoạt ở app tKit khác trên máy này (kho chung tkit.lic) }
function SharedSuite(out L: TLicense): Boolean;
var
  k: TKitLic;
  e: string;
begin
  EnsureKit;
  L := Default(TLicense);
  Result := (SysUtils.GetEnvironmentVariable('TFA_LICENSE') = '') and KitSuiteLoad(k);
  if not Result then
    Exit;
  Result := ParseLicense(k.Raw, L, e);
  L.Shared := Result;
end;

procedure ResetProState;
begin
  EnterCriticalSection(GProLock);
  try
    GStateDone := False;
  finally
    LeaveCriticalSection(GProLock);
  end;
end;

function ProState: TProState;
var
  t, e: string;
begin
  EnterCriticalSection(GProLock);
  try
  if not GStateDone then
  begin
    GHasLic := False;
    GLic := Default(TLicense);
    GTrialStart := 0;
    t := LoadLicenseText;
    if ((t <> '') and ParseLicense(t, GLic, e)) or SharedSuite(GLic) then
    begin
      GHasLic := True;
      if (GLic.Plan = lpAnnual) and (GLic.Expires > 0) and (Date > GLic.Expires) then
        GState := psLicExpired
      else if (GLic.Updates > 0) and (BuildDate > GLic.Updates) then
        GState := psLicTooNew
      else
        GState := psLicensed;
    end
    else
    begin
      GTrialStart := ComputeTrialStart;
      if Date - GTrialStart < TRIAL_DAYS then
        GState := psTrial
      else
        GState := psTrialExpired;
    end;
    GStateDone := True;
  end;
  Result := GState;
  finally
    LeaveCriticalSection(GProLock);
  end;
end;

function ProStatusText: string;
var
  s: string;
begin
  case ProState of
    psTrial:
      Result := Format(_('Dùng thử Pro: còn %d ngày'), [TrialDaysLeft]);
    psTrialExpired:
      Result := _('Đã hết 30 ngày dùng thử Pro – nhập mã kích hoạt để dùng tiếp các tính năng PRO');
    psLicensed:
      begin
        s := 'Pro – ' + IfThen(GLic.Suite, _(KIT_SUITE_NAME_VI) + ' · ', '') + GLic.Org;
        if GLic.Seats > 0 then
          s := s + ' · ' + Format(_('%d máy'), [GLic.Seats]);
        if (GLic.Plan = lpAnnual) and (GLic.Expires > 0) then
          s := s + ' · ' + Format(_('hạn %s'), [FormatDateTime('dd"/"mm"/"yyyy', GLic.Expires)])
        else
          s := s + ' · ' + PlanName(lpPerpetual);
        if GLic.Shared then
          s := s + ' · ' + _('Đã có tKit Pro trên máy này');
        Result := s;
      end;
    psLicExpired:
      Result := Format(_('Mã Pro (theo năm) đã hết hạn ngày %s – gia hạn để dùng tiếp các tính năng PRO'),
        [FormatDateTime('dd"/"mm"/"yyyy', GLic.Expires)]);
    psLicTooNew:
      Result := Format(_('Mã Pro vĩnh viễn được cập nhật tới %s – bản này phát hành %s. Dùng bản cũ hơn hoặc gia hạn cập nhật.'),
        [FormatDateTime('dd"/"mm"/"yyyy', GLic.Updates), FormatDateTime('dd"/"mm"/"yyyy', BuildDate)]);
  end;
end;

function LicenseAppliesText: string;
var
  k: TKitLic;
begin
  ProState;
  EnsureKit;
  k := Default(TKitLic);
  k.Suite := GHasLic and GLic.Suite;
  k.Apps := GLic.Apps;
  Result := KitAppliesText(k);
end;

function ProUnlockHint: string;
begin
  Result := ProStatusText;
  if (Result <> '') and (Result[Length(Result)] <> '.') then
    Result := Result + '.';
  Result := Result + ' ' + _('Kích hoạt: nút ⓘ › Kích hoạt Pro, hoặc dòng lệnh --activate <mã>.');
end;

initialization
  InitCriticalSection(GProLock);
  KitLicTranslate := @_;
finalization
  DoneCriticalSection(GProLock);

end.
