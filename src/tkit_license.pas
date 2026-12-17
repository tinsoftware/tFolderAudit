{ tKit – lõi bản quyền CHUNG mọi app máy tính tinsoftware (bản gốc ở tFolderAudit – chép Y NGUYÊN sang mọi app tKit, như
  tkit_link / tkit_sha256 / tkit_ed25519; sửa ở bản gốc rồi chép lại). Không phụ thuộc LCL.

  • Mã lẻ: "<TT>-XXXX-XXXX-XXXX-XXXX" (mã ngắn, kích hoạt online) / "<TT>1-<base64url(JSON)>.<base64url(chữ ký)>" (mã dài),
    nội dung ký v:1 có "app" = mã app (tfa, tva, tnk, tck…). Mã máy riêng từng app (AppMid – app tự tính như trước).
  • Mã trọn bộ tKit Suite ("tKit Trọn bộ"): tiền tố TKS – "TKS-…" / "TKS1-…", nội dung ký v:2, "apps": ["*"] (hoặc danh sách
    mã app); mở Pro MỌI app tKit, cả app ra sau. Số máy đếm theo MÁY: mã máy chung KitSuiteMachineId (giống nhau ở mọi app trên
    cùng máy). Kho chung trên máy: %APPDATA%\tinsoftware\tkit.lic (Windows) · ~/.config/tinsoftware/tkit.lic (Linux / macOS) –
    kích hoạt ở một app, app khác tự nhận "Đã có tKit Pro trên máy này". Bản portable vẫn giữ license.lic riêng của app.
  • App chỉ XÁC MINH chữ ký Ed25519 bằng khoá công khai chung (KIT_PUB_KEYS) – không bao giờ giữ khoá bí mật.
  Dùng: KitLicInit(mã app, tiền tố, tên app, mã máy của app) một lần khi mở app; KitTranslate để dịch chữ (bọc _()). }
unit tkit_license;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

const
  KIT_SUITE_PREFIX = 'TKS';
  KIT_SUITE_KEY = 'tks';
  KIT_SUITE_NAME = 'tKit Suite';
  KIT_SUITE_NAME_VI = 'tKit Trọn bộ';
  { khoá công khai Ed25519 chung của tinsoftware (hex). Thêm khoá mới vào cuối khi đổi khoá – mã cũ vẫn hợp lệ. }
  KIT_PUB_KEYS: array[0..0] of string = (
    'd75814c9c598559de4ac8a774168132bb63bf55f3bbbe8642f220f740d91d981');

type
  TKitLicTranslate = function(const S: string): string;
  TKitLicPlan = (klpPerpetual, klpAnnual);

  TKitLic = record
    Id: string;           // số mã (L-…)
    Key: string;          // mã ngắn (kích hoạt online) – nếu có
    Org: string;          // tên tổ chức
    Seats: Integer;       // số máy
    Plan: TKitLicPlan;
    Issued, Expires, Updates: TDateTime;   // Expires: gói năm; Updates: gói vĩnh viễn được cập nhật tới (0 = không hạn)
    Mid: string;          // mã máy gắn (online); '' = không gắn máy
    Raw: string;          // nguyên văn mã dài
    Suite: Boolean;       // mã trọn bộ TKS
    Apps: string;         // trọn bộ: "*" hoặc danh sách mã app ngăn cách ","
    Shared: Boolean;      // đọc từ kho chung tkit.lic của máy (không phải license.lic của app)
  end;

var
  KitLicTranslate: TKitLicTranslate = nil;

{ gọi một lần khi mở app: AppKey 'tfa', Prefix 'TFA', AppName 'tFolderAudit', AppMid = mã máy riêng của app (mã lẻ cũ gắn mã này) }
procedure KitLicInit(const AppKey, Prefix, AppName, AppMid: string);
function KitAppKey: string;
function KitPrefix: string;

{ mã máy chung mọi app tKit trên máy này (16 hex, nhóm 4) – dùng cho mã trọn bộ TKS }
function KitSuiteMachineId: string;
function KitRawMachineId: string;
function KitMachineName: string;

{ "TFA-…" / "TKS-…" (đúng dạng) }
function KitIsShortKey(const S: string): Boolean;
{ "TFA1-…" / "TKS1-…" }
function KitIsLongLicense(const S: string): Boolean;
function KitIsSuiteKey(const S: string): Boolean;
{ xác minh mã dài: chữ ký, app (v:1 app = app mình · v:2 apps chứa app mình / *), đúng máy }
function KitParseLicense(const Text: string; out L: TKitLic; out Err: string): Boolean;
{ mã máy dùng khi kích hoạt online bằng mã ngắn này (TKS → mã máy chung) }
function KitMidForKey(const Key: string): string;

{ kho chung mã trọn bộ trên máy }
function KitSuiteFile: string;
function KitSuiteLoad(out L: TKitLic): Boolean;
function KitSuiteSave(const Raw: string; out Err: string): Boolean;
function KitSuiteRemove: Boolean;

{ "tKit Trọn bộ · mọi app tKit" / "tFolderAudit" – dòng Áp dụng cho }
function KitAppliesText(const L: TKitLic): string;
function KitParseIsoDate(const S: string): TDateTime;
function KitStripSpaces(const S: string): string;

implementation

uses
  {$IFDEF WINDOWS}Registry,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  Classes, base64, fpjson, jsonparser, tkit_ed25519, tkit_sha256;

var
  GAppKey: string = '';
  GPrefix: string = '';
  GAppName: string = '';
  GAppMid: string = '';
  GSuiteMid: string = '';

function _(const S: string): string;
begin
  if Assigned(KitLicTranslate) then
    Result := KitLicTranslate(S)
  else
    Result := S;
end;

function IfThen(B: Boolean; const T, F: string): string;
begin
  if B then
    Result := T
  else
    Result := F;
end;

procedure KitLicInit(const AppKey, Prefix, AppName, AppMid: string);
begin
  GAppKey := LowerCase(AppKey);
  GPrefix := UpperCase(Prefix);
  GAppName := AppName;
  GAppMid := AppMid;
end;

function KitAppKey: string;
begin
  Result := GAppKey;
end;

function KitPrefix: string;
begin
  Result := GPrefix;
end;

{ ---------- tiện ích ---------- }

function KitStripSpaces(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if not (S[i] in [' ', #9, #10, #13]) then
      Result := Result + S[i];
end;

function B64UrlDecode(const S: string): RawByteString;
var
  t: string;
begin
  t := StringReplace(StringReplace(S, '-', '+', [rfReplaceAll]), '_', '/', [rfReplaceAll]);
  while (Length(t) mod 4) <> 0 do
    t := t + '=';
  try
    Result := DecodeStringBase64(t);
  except
    Result := '';
  end;
end;

function KitParseIsoDate(const S: string): TDateTime;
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

function ReadText(const FN: string): string;
var
  sl: TStringList;
begin
  Result := '';
  if not FileExists(FN) then
    Exit;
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

function HexToBytes(const H: string; var Buf; N: Integer): Boolean;
var
  i, v: Integer;
  p: PByte;
begin
  Result := Length(H) = N * 2;
  if not Result then
    Exit;
  p := @Buf;
  for i := 0 to N - 1 do
  begin
    v := StrToIntDef('$' + Copy(H, i * 2 + 1, 2), -1);
    if v < 0 then
      Exit(False);
    p[i] := v;
  end;
end;

{ ---------- mã máy ---------- }

function KitMachineName: string;
begin
  {$IFDEF WINDOWS}
  Result := SysUtils.GetEnvironmentVariable('COMPUTERNAME');
  {$ELSE}
  Result := Trim(ReadText('/etc/hostname'));
  if Result = '' then
    Result := SysUtils.GetEnvironmentVariable('HOSTNAME');
  {$ENDIF}
end;

function KitRawMachineId: string;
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
  Result := Trim(ReadText('/etc/machine-id'));
  if Result = '' then
    Result := Trim(ReadText('/var/lib/dbus/machine-id'));
  {$IFDEF DARWIN}
  if Result = '' then
    Result := Trim(ReadText('/Library/Preferences/SystemConfiguration/com.apple.computer.uuid'));
  {$ENDIF}
  {$ENDIF}
  if Result = '' then
    Result := KitMachineName;
end;

function KitSuiteMachineId: string;
var
  h: string;
begin
  if GSuiteMid = '' then
  begin
    h := UpperCase(Copy(Sha256String('tKit|mid|' + LowerCase(KitRawMachineId)), 1, 16));   {noi18n}
    GSuiteMid := Copy(h, 1, 4) + '-' + Copy(h, 5, 4) + '-' + Copy(h, 9, 4) + '-' + Copy(h, 13, 4);
  end;
  Result := GSuiteMid;
end;

{ ---------- nhận dạng mã ---------- }

function ShortOk(const T, P: string): Boolean;
var
  i: Integer;
begin
  Result := (P <> '') and (Length(T) = Length(P) + 20) and (Copy(T, 1, Length(P) + 1) = P + '-');
  if Result then
    for i := Length(P) + 2 to Length(T) do
      if not (T[i] in ['0'..'9', 'A'..'Z', '-']) then
        Exit(False);
end;

function KitIsShortKey(const S: string): Boolean;
var
  t: string;
begin
  t := UpperCase(KitStripSpaces(S));
  Result := ShortOk(t, GPrefix) or ShortOk(t, KIT_SUITE_PREFIX);
end;

function KitIsLongLicense(const S: string): Boolean;
var
  t: string;
begin
  t := KitStripSpaces(S);
  Result := ((GPrefix <> '') and (Pos(GPrefix + '1-', t) = 1)) or (Pos(KIT_SUITE_PREFIX + '1-', t) = 1);
end;

function KitIsSuiteKey(const S: string): Boolean;
var
  t: string;
begin
  t := UpperCase(KitStripSpaces(S));
  Result := (Pos(KIT_SUITE_PREFIX + '-', t) = 1) or (Pos(KIT_SUITE_PREFIX + '1-', t) = 1);
end;

function KitMidForKey(const Key: string): string;
begin
  if KitIsSuiteKey(Key) then
    Result := KitSuiteMachineId
  else
    Result := GAppMid;
end;

{ ---------- xác minh ---------- }

function KitParseLicense(const Text: string; out L: TKitLic; out Err: string): Boolean;
var
  t, payload, pre: string;
  sig: RawByteString;
  sg: TBytes64;
  pk: TBytes32;
  i, dot: Integer;
  ok: Boolean;
  js: TJSONData;
  o: TJSONObject;
  a: TJSONArray;
begin
  Result := False;
  Err := '';
  L := Default(TKitLic);
  t := KitStripSpaces(Text);
  if Pos(KIT_SUITE_PREFIX + '1-', t) = 1 then
    pre := KIT_SUITE_PREFIX + '1-'
  else if (GPrefix <> '') and (Pos(GPrefix + '1-', t) = 1) then
    pre := GPrefix + '1-'
  else
  begin
    Err := Format(_('Không phải mã kích hoạt %s (phải bắt đầu bằng %s1- hoặc TKS1-).'), [GAppName, GPrefix]);
    Exit;
  end;
  Delete(t, 1, Length(pre));
  dot := Pos('.', t);
  if dot = 0 then
  begin
    Err := _('Mã kích hoạt không đầy đủ – hãy dán lại toàn bộ mã.');
    Exit;
  end;
  payload := B64UrlDecode(Copy(t, 1, dot - 1));
  sig := B64UrlDecode(Copy(t, dot + 1, MaxInt));
  if (payload = '') or (Length(sig) <> 64) then
  begin
    Err := _('Mã kích hoạt không đầy đủ – hãy dán lại toàn bộ mã.');
    Exit;
  end;
  Move(sig[1], sg[0], 64);
  ok := False;
  for i := 0 to High(KIT_PUB_KEYS) do
    if HexToBytes(KIT_PUB_KEYS[i], pk, 32) and Ed25519Verify(payload, sg, pk) then
    begin
      ok := True;
      Break;
    end;
  if not ok then
  begin
    Err := _('Mã kích hoạt không hợp lệ (chữ ký không khớp) – mã bị sửa hoặc không phải do tinsoftware cấp.');
    Exit;
  end;
  js := nil;
  try
    try
      js := GetJSON(payload);
    except
      js := nil;
    end;
    if not (js is TJSONObject) then
    begin
      Err := _('Mã kích hoạt không đọc được.');
      Exit;
    end;
    o := TJSONObject(js);
    case o.Get('v', 0) of
      1:
        ok := (o.Get('app', '') = GAppKey) and (pre <> KIT_SUITE_PREFIX + '1-');
      2:
        begin
          ok := False;
          L.Suite := True;
          a := o.Get('apps', TJSONArray(nil));
          if a <> nil then
            for i := 0 to a.Count - 1 do
            begin
              L.Apps := L.Apps + IfThen(L.Apps <> '', ',', '') + a.Strings[i];
              if (a.Strings[i] = '*') or SameText(a.Strings[i], GAppKey) then
                ok := True;
            end;
        end;
    else
      ok := False;
    end;
    if not ok then
    begin
      Err := Format(_('Mã kích hoạt không dành cho %s (hoặc cần bản %s mới hơn).'), [GAppName, GAppName]);
      Exit;
    end;
    L.Id := o.Get('id', '');
    L.Key := o.Get('key', '');
    L.Org := o.Get('org', '');
    L.Seats := o.Get('seats', 1);
    if o.Get('plan', '') = 'annual' then
      L.Plan := klpAnnual
    else
      L.Plan := klpPerpetual;
    L.Issued := KitParseIsoDate(o.Get('iss', ''));
    L.Expires := KitParseIsoDate(o.Get('exp', ''));
    L.Updates := KitParseIsoDate(o.Get('upd', ''));
    L.Mid := o.Get('mid', '');
    L.Raw := pre + t;
  finally
    js.Free;
  end;
  if (L.Mid <> '') and not SameText(L.Mid, KitMidForKey(L.Raw)) then
  begin
    Err := Format(_('Mã này đã kích hoạt cho máy khác (mã máy %s). Máy này: %s – hãy kích hoạt lại bằng mã ngắn.'),
      [L.Mid, KitMidForKey(L.Raw)]);
    Exit;
  end;
  Result := True;
end;

{ ---------- kho chung trên máy ---------- }

function KitSuiteFile: string;
begin
  {$IFDEF WINDOWS}
  Result := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('APPDATA')) + 'tinsoftware' + PathDelim + 'tkit.lic';
  {$ELSE}
  Result := SysUtils.GetEnvironmentVariable('XDG_CONFIG_HOME');
  if Result = '' then
    Result := IncludeTrailingPathDelimiter(GetUserDir) + '.config';
  Result := IncludeTrailingPathDelimiter(Result) + 'tinsoftware' + PathDelim + 'tkit.lic';
  {$ENDIF}
  if SysUtils.GetEnvironmentVariable('TKIT_SUITE_FILE') <> '' then
    Result := SysUtils.GetEnvironmentVariable('TKIT_SUITE_FILE');
end;

function KitSuiteLoad(out L: TKitLic): Boolean;
var
  e: string;
begin
  L := Default(TKitLic);
  Result := FileExists(KitSuiteFile) and KitParseLicense(ReadText(KitSuiteFile), L, e) and L.Suite;
  if Result then
    L.Shared := True;
end;

function KitSuiteSave(const Raw: string; out Err: string): Boolean;
var
  sl: TStringList;
begin
  Err := '';
  sl := TStringList.Create;
  try
    try
      ForceDirectories(ExtractFileDir(KitSuiteFile));
      sl.Text := Trim(Raw);
      sl.SaveToFile(KitSuiteFile);
      {$IFDEF UNIX}
      FpChmod(KitSuiteFile, &600);
      {$ENDIF}
      Result := True;
    except
      on E: Exception do
      begin
        Err := E.Message;
        Result := False;
      end;
    end;
  finally
    sl.Free;
  end;
end;

function KitSuiteRemove: Boolean;
begin
  Result := not FileExists(KitSuiteFile) or SysUtils.DeleteFile(KitSuiteFile);
end;

function KitAppliesText(const L: TKitLic): string;
begin
  if not L.Suite then
    Result := GAppName
  else if (L.Apps = '') or (Pos('*', L.Apps) > 0) then
    Result := _(KIT_SUITE_NAME_VI) + ' – ' + _('mọi app tKit (tFolderAudit, tNetKit, tCleanKit, tVideoAuto…), cả app ra sau')
  else
    Result := _(KIT_SUITE_NAME_VI) + ' – ' + L.Apps;
end;

end.
