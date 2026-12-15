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
      Result.PerTB := StrToFloatDef(ini.ReadString('cost', 'pertb', '0'), 0, DefaultFormatSettings);
      Result.Copies := StrToFloatDef(ini.ReadString('cost', 'copies', '2'), 2, DefaultFormatSettings);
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
