{ tFolderAudit – Chi phí lưu trữ (ước tính) – showback: quy dung lượng ra tiền theo đơn giá người dùng nhập
  (đơn giá / TB / tháng × số bản lưu: chính + sao lưu). Lưu <cấu hình>/cost.ini. Không LCL. Đơn giá 0 = tắt (không hiện tiền). }
unit tfa_cost;

{$mode objfpc}{$H+}

interface

type
  TCostCfg = record
    PerTB: Double;        // đơn giá / TB / tháng (0 = tắt)
    Copies: Double;       // số bản lưu (1 bản chính + N bản sao lưu)
    Currency: string;     // ₫ · USD · EUR…
  end;

function LoadCostCfg: TCostCfg;
procedure SaveCostCfg(const C: TCostCfg);
function CostEnabled: Boolean;
{ chi phí / năm của Bytes theo cấu hình (0 nếu tắt) }
function CostYear(Bytes: Int64): Double;
{ "≈ 18,2 triệu ₫/năm" – '' nếu tắt; Short = bỏ "/năm" }
function CostText(Bytes: Int64; Short: Boolean = False): string;
function MoneyText(V: Double; const Currency: string): string;
{ đọc số người dùng gõ, không phụ thuộc cài đặt vùng của Windows: "250.000" / "250,000" = 250000 · "23.5" / "23,5" = 23.5 ·
  "1.250.000,5" = 1250000.5 }
function ParseNum(const S: string; Def: Double): Double;

implementation

uses
  SysUtils, IniFiles, Math, tfa_profiles, tfa_fmt, tfa_i18n;

var
  Cache: TCostCfg;
  Loaded: Boolean = False;

function CostFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'cost.ini';
end;

function ParseNum(const S: string; Def: Double): Double;
var
  t, last: string;
  fs: TFormatSettings;
  hasDot, hasComma: Boolean;
  parts: TStringArray;
  i: Integer;
  thousands: Boolean;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  fs.ThousandSeparator := #0;
  t := StringReplace(Trim(S), ' ', '', [rfReplaceAll]);
  hasDot := Pos('.', t) > 0;
  hasComma := Pos(',', t) > 0;
  if hasDot and hasComma then
  begin
    // dấu xuất hiện sau cùng là dấu thập phân
    if LastDelimiter('.', t) > LastDelimiter(',', t) then
      t := StringReplace(t, ',', '', [rfReplaceAll])
    else
      t := StringReplace(StringReplace(t, '.', '', [rfReplaceAll]), ',', '.', []);
  end
  else if hasDot or hasComma then
  begin
    if hasComma then
      t := StringReplace(t, ',', '.', [rfReplaceAll]);
    parts := t.Split(['.']);
    // mọi nhóm sau dấu đều 3 chữ số và có ≥ 2 nhóm sau, hoặc 1 nhóm 3 chữ số sau phần nguyên ≥ 1 chữ số và không phải số nhỏ → hàng nghìn
    thousands := Length(parts) > 2;
    if Length(parts) = 2 then
      thousands := (Length(parts[1]) = 3) and (parts[0] <> '0');
    for i := 1 to High(parts) do
      if Length(parts[i]) <> 3 then
        thousands := False;
    if thousands then
      t := StringReplace(t, '.', '', [rfReplaceAll]);
  end;
  last := t;
  Result := StrToFloatDef(last, Def, fs);
end;

function LoadCostCfg: TCostCfg;
var
  ini: TIniFile;
begin
  Result.PerTB := 0;
  Result.Copies := 2;
  Result.Currency := '₫';
  if FileExists(CostFile) then
  begin
    ini := TIniFile.Create(CostFile);
    try
      Result.PerTB := ParseNum(ini.ReadString('cost', 'pertb', '0'), 0);
      Result.Copies := ParseNum(ini.ReadString('cost', 'copies', '2'), 2);
      Result.Currency := ini.ReadString('cost', 'currency', '₫');
    finally
      ini.Free;
    end;
  end;
  Cache := Result;
  Loaded := True;
end;

procedure SaveCostCfg(const C: TCostCfg);
var
  ini: TIniFile;
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  ForceDirectories(ExtractFileDir(CostFile));
  ini := TIniFile.Create(CostFile);
  try
    ini.WriteString('cost', 'pertb', FloatToStr(C.PerTB, fs));
    ini.WriteString('cost', 'copies', FloatToStr(C.Copies, fs));
    ini.WriteString('cost', 'currency', C.Currency);
  finally
    ini.Free;
  end;
  Cache := C;
  Loaded := True;
end;

function Cfg: TCostCfg;
begin
  if not Loaded then
    LoadCostCfg;
  Result := Cache;
end;

function CostEnabled: Boolean;
begin
  Result := Cfg.PerTB > 0;
end;

function CostYear(Bytes: Int64): Double;
var
  c: TCostCfg;
begin
  c := Cfg;
  if c.PerTB <= 0 then
    Exit(0);
  Result := Bytes / 1099511627776.0 * c.PerTB * 12 * Max(1, c.Copies);
end;

function MoneyText(V: Double; const Currency: string): string;
begin
  if (Currency = '₫') or SameText(Currency, 'VND') or SameText(Currency, 'đ') then   {noi18n}
  begin
    if V >= 1e9 then
      Result := Format(_('%s tỷ ₫'), [FmtPct(V / 1e9, 1)])
    else if V >= 1e6 then
      Result := Format(_('%s triệu ₫'), [FmtPct(V / 1e6, 1)])
    else
      Result := FmtInt(Round(V / 1000) * 1000) + ' ₫';
    Result := StringReplace(Result, '%', '', [rfReplaceAll]);
  end
  else
    Result := FmtInt(Round(V)) + ' ' + Currency;
end;

function CostText(Bytes: Int64; Short: Boolean): string;
var
  v: Double;
begin
  Result := '';
  if not CostEnabled or (Bytes <= 0) then
    Exit;
  v := CostYear(Bytes);
  Result := '≈ ' + MoneyText(v, Cfg.Currency);
  if not Short then
    Result := Result + _('/năm');
end;

end.
