{ tFolderAudit – mã quyền NTFS theo chuẩn icacls + nhóm mã tự đặt.
  Mã chuẩn (quyền cơ bản – simple rights của icacls), ghi trong ô ma trận và ảnh chụp lần kiểm tra:
    F  = Toàn quyền (Full control)        M  = Sửa (Modify)
    RX = Đọc & thực thi (Read & execute)  R  = Đọc (Read)          W = Ghi (Write)
    ghép như icacls khi có nhiều quyền cơ bản không lồng nhau: "RX,W" (đọc & thực thi + ghi, không có xoá)
    *  = có thêm quyền đặc biệt (Special permissions) ngoài quyền cơ bản – chi tiết ở cột / chú thích
    ✕  = bị từ chối (Deny)
  Nhóm mã tự đặt (chỉ đổi cách HIỂN THỊ, không đổi việc kiểm tra – lưu trong hồ sơ phân quyền, TPermOptions.CodeMap):
    "Tên=mã1/mã2/…:Ghi chú" ngăn cách ";" – VD người dùng tự đặt R1=R/RX:Chỉ đọc · RW=M/F:Đọc ghi.
    Tên nhóm không được trùng mã của icacls (N, F, M, RX, R, W, D và các quyền riêng lẻ RD, WD, AD…) để không nhầm. }
unit tfa_permcode;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TCodeAlias = record
    Name: string;
    Codes: TStringArray;   // mã icacls trong nhóm (VD 'R', 'RX', 'RX,W')
    Note: string;
  end;
  TCodeAliasArray = array of TCodeAlias;

{ mã icacls từ mặt nạ quyền hiệu lực; Extra = có bit ngoài quyền cơ bản (→ thêm '*') }
function IcaclsCode(Eff: LongWord; out Extra: Boolean): string;
{ đọc CodeMap; Err <> '' khi có dòng sai (dòng sai bị bỏ qua) }
function ParseCodeMap(const S: string; out Err: string): TCodeAliasArray;
{ mã hiển thị: nhóm tự đặt nếu khớp (giữ '*'), không thì mã icacls }
function ShowCode(const Map, Raw: string): string;
{ tên nhóm hợp lệ? (không trùng mã icacls, chỉ chữ / số / - _ . +, tối đa 8 ký tự) }
function AliasNameOk(const N: string): Boolean;
{ CodeMap ↔ các dòng "R1 = R / RX : Chỉ đọc" (hộp thoại) }
function CodeMapToLines(const Map: string): string;
function LinesToCodeMap(const Lines: string; out Err: string): string;
{ chú giải: mã chuẩn (luôn có) + nhóm tự đặt }
function StdCodeLegend: TStringArray;
function AliasLegend(const Map: string): TStringArray;
{ chú giải gọn một dòng (thanh trạng thái, dòng ghi chú) }
function CodeLegendLine(const Map: string): string;
{ là mã chuẩn icacls (phần tử đơn) }
function IsIcaclsToken(const S: string): Boolean;

const
  ICACLS_BASIC: array[0..4] of string = ('F', 'M', 'RX', 'R', 'W');

implementation

uses
  StrUtils, tfa_acl, tfa_i18n;

const
  // mọi chữ viết tắt quyền của icacls (quyền cơ bản + quyền riêng lẻ + quyền chung) – tên nhóm tự đặt không được trùng
  ICACLS_ALL: array[0..26] of string = ('N', 'F', 'M', 'RX', 'R', 'W', 'D', 'DE', 'RC', 'WDAC', 'WO', 'S', 'AS', 'MA',
    'GR', 'GW', 'GE', 'GA', 'RD', 'WD', 'AD', 'REA', 'WEA', 'X', 'DC', 'RA', 'WA');

function Has(Mask, Bits: LongWord): Boolean; inline;
begin
  Result := (Mask and Bits) = Bits;
end;

function IsIcaclsToken(const S: string): Boolean;
var
  t: string;
begin
  for t in ICACLS_ALL do
    if SameText(S, t) then
      Exit(True);
  Result := False;
end;

function IcaclsCode(Eff: LongWord; out Extra: Boolean): string;
var
  cov: LongWord;
begin
  Result := '';
  cov := 0;
  if Has(Eff, MASK_FULL) then
  begin
    Result := 'F';
    cov := MASK_FULL;
  end
  else if Has(Eff, MASK_MODIFY) then
  begin
    Result := 'M';
    cov := MASK_MODIFY;
  end
  else
  begin
    if Has(Eff, MASK_READEXEC) then
    begin
      Result := 'RX';
      cov := MASK_READEXEC;
    end
    else if Has(Eff, MASK_READ) then
    begin
      Result := 'R';
      cov := MASK_READ;
    end;
    if Has(Eff, MASK_WRITE) then
    begin
      Result := Result + IfThen(Result <> '', ',') + 'W';
      cov := cov or MASK_WRITE;
    end;
  end;
  // SYNCHRONIZE / READ_CONTROL đi kèm mọi quyền cơ bản – không tính là quyền đặc biệt
  Extra := (Eff and not cov and not (SYNCHRONIZE_ or READ_CONTROL_)) <> 0;
  if (Result = '') and (Eff <> 0) then
    Extra := True;
end;

function AliasNameOk(const N: string): Boolean;
var
  c: Char;
begin
  Result := (N <> '') and (Length(N) <= 8) and not IsIcaclsToken(N);
  if Result then
    for c in N do
      if not (c in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '+']) then
        Exit(False);
end;

function NormCode(const S: string): string;
var
  p: TStringArray;
  i: Integer;
begin
  // "rx, w" → "RX,W"
  p := UpperCase(StringReplace(S, ' ', '', [rfReplaceAll])).Split([',']);
  Result := '';
  for i := 0 to High(p) do
    if p[i] <> '' then
      Result := Result + IfThen(Result <> '', ',') + p[i];
end;

function CodeOk(const C: string): Boolean;
var
  p: TStringArray;
  i: Integer;
  ok: Boolean;
  t: string;
begin
  p := C.Split([',']);
  Result := Length(p) > 0;
  for i := 0 to High(p) do
  begin
    ok := False;
    for t in ICACLS_BASIC do
      if p[i] = t then
        ok := True;
    if not ok then
      Exit(False);
  end;
end;

function ParseOne(const Item: string; out A: TCodeAlias; out Err: string): Boolean;
var
  k, j: Integer;
  rest: string;
  parts: TStringArray;
  c: string;
begin
  Result := False;
  Err := '';
  A := Default(TCodeAlias);
  k := Pos('=', Item);
  if k = 0 then
  begin
    Err := Format(_('"%s": thiếu dấu = (VD R1 = R / RX : Chỉ đọc)'), [Trim(Item)]);
    Exit;
  end;
  A.Name := Trim(Copy(Item, 1, k - 1));
  rest := Copy(Item, k + 1, MaxInt);
  j := Pos(':', rest);
  if j > 0 then
  begin
    A.Note := Trim(Copy(rest, j + 1, MaxInt));
    rest := Copy(rest, 1, j - 1);
  end;
  if IsIcaclsToken(A.Name) then
  begin
    Err := Format(_('"%s": trùng mã của icacls – đặt tên khác (VD R1, RW, DOC)'), [A.Name]);
    Exit;
  end;
  if not AliasNameOk(A.Name) then
  begin
    Err := Format(_('"%s": tên nhóm chỉ gồm chữ, số, - _ . + (tối đa 8 ký tự)'), [A.Name]);
    Exit;
  end;
  parts := rest.Split(['/']);
  for j := 0 to High(parts) do
  begin
    c := NormCode(parts[j]);
    if c = '' then
      Continue;
    if not CodeOk(c) then
    begin
      Err := Format(_('"%s": mã "%s" không phải quyền cơ bản của icacls (F, M, RX, R, W hoặc ghép như RX,W)'),
        [A.Name, Trim(parts[j])]);
      Exit;
    end;
    SetLength(A.Codes, Length(A.Codes) + 1);
    A.Codes[High(A.Codes)] := c;
  end;
  if Length(A.Codes) = 0 then
  begin
    Err := Format(_('"%s": chưa có mã icacls nào trong nhóm'), [A.Name]);
    Exit;
  end;
  Result := True;
end;

function ParseCodeMap(const S: string; out Err: string): TCodeAliasArray;
var
  items: TStringArray;
  i, j, k: Integer;
  a: TCodeAlias;
  e: string;
  dup: Boolean;
begin
  Result := nil;
  Err := '';
  items := S.Split([';', #10, #13]);
  for i := 0 to High(items) do
  begin
    if Trim(items[i]) = '' then
      Continue;
    if not ParseOne(items[i], a, e) then
    begin
      Err := Err + IfThen(Err <> '', LineEnding) + e;
      Continue;
    end;
    dup := False;
    for j := 0 to High(Result) do
    begin
      if SameText(Result[j].Name, a.Name) then
      begin
        Err := Err + IfThen(Err <> '', LineEnding) + Format(_('"%s": tên nhóm bị trùng'), [a.Name]);
        dup := True;
      end;
      for k := 0 to High(a.Codes) do
        if AnsiIndexStr(a.Codes[k], Result[j].Codes) >= 0 then
        begin
          Err := Err + IfThen(Err <> '', LineEnding) +
            Format(_('"%s": mã %s đã thuộc nhóm %s'), [a.Name, a.Codes[k], Result[j].Name]);
          dup := True;
        end;
    end;
    if dup then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := a;
  end;
end;

var
  CacheKey: string = #0;
  CacheMap: TCodeAliasArray;

function Cached(const Map: string): TCodeAliasArray;
var
  e: string;
begin
  if Map <> CacheKey then
  begin
    CacheMap := ParseCodeMap(Map, e);
    CacheKey := Map;
  end;
  Result := CacheMap;
end;

function ShowCode(const Map, Raw: string): string;
var
  base, star: string;
  a: TCodeAliasArray;
  i: Integer;
begin
  Result := Raw;
  if (Map = '') or (Raw = '') or (Raw = '✕') then
    Exit;
  base := Raw;
  star := '';
  if (base <> '') and (base[Length(base)] = '*') then
  begin
    SetLength(base, Length(base) - 1);
    star := '*';
  end;
  if base = '' then
    Exit;
  a := Cached(Map);
  for i := 0 to High(a) do
    if AnsiIndexStr(base, a[i].Codes) >= 0 then
      Exit(a[i].Name + star);
end;

function CodeMapToLines(const Map: string): string;
var
  a: TCodeAliasArray;
  e: string;
  i: Integer;
begin
  a := ParseCodeMap(Map, e);
  Result := '';
  for i := 0 to High(a) do
    Result := Result + a[i].Name + ' = ' + string.Join(' / ', a[i].Codes) +
      IfThen(a[i].Note <> '', ' : ' + a[i].Note) + LineEnding;
end;

function LinesToCodeMap(const Lines: string; out Err: string): string;
var
  a: TCodeAliasArray;
  i: Integer;
begin
  a := ParseCodeMap(Lines, Err);
  Result := '';
  for i := 0 to High(a) do
    Result := Result + IfThen(Result <> '', ';') + a[i].Name + '=' + string.Join('/', a[i].Codes) +
      IfThen(a[i].Note <> '', ':' + StringReplace(a[i].Note, ';', ',', [rfReplaceAll]));
end;

function StdCodeLegend: TStringArray;
begin
  Result := nil;
  SetLength(Result, 7);
  Result[0] := _('F – Toàn quyền (Full control): đọc, ghi, xoá, đổi quyền, đổi chủ sở hữu');
  Result[1] := _('M – Sửa (Modify): đọc, ghi, xoá');
  Result[2] := _('RX – Đọc & thực thi (Read & execute): mở file, chạy chương trình, duyệt thư mục');
  Result[3] := _('R – Đọc (Read): xem nội dung, thuộc tính, quyền');
  Result[4] := _('W – Ghi (Write): tạo file / thư mục, ghi nội dung (không xoá) · ghép kiểu icacls: RX,W = đọc & thực thi + ghi');
  Result[5] := _('* – có thêm quyền đặc biệt (Special permissions) ngoài quyền cơ bản, hoặc chỉ áp dụng một phần – xem chi tiết');
  Result[6] := _('✕ – bị từ chối (Deny)');
end;

function AliasLegend(const Map: string): TStringArray;
var
  a: TCodeAliasArray;
  i: Integer;
begin
  a := Cached(Map);
  Result := nil;
  SetLength(Result, Length(a));
  for i := 0 to High(a) do
    Result[i] := a[i].Name + ' = ' + string.Join(' + ', a[i].Codes) + IfThen(a[i].Note <> '', ' – ' + a[i].Note) +
      _(' (nhóm tự đặt)');
end;

function CodeLegendLine(const Map: string): string;
var
  a: TCodeAliasArray;
  i: Integer;
begin
  a := Cached(Map);
  Result := '';
  for i := 0 to High(a) do
    Result := Result + a[i].Name + ' = ' + string.Join('+', a[i].Codes) + IfThen(a[i].Note <> '', ' (' + a[i].Note + ')') + ' · ';
  Result := Result + _('F Toàn quyền · M Sửa · RX Đọc & thực thi · R Đọc · W Ghi · * quyền đặc biệt · ✕ bị từ chối');
end;

end.
