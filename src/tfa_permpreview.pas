{ tFolderAudit – bản xem trước ma trận phân quyền (hộp thoại Xuất ma trận phân quyền).
  Dựng các lệnh vẽ (TPdfPreview) mô phỏng bảng ma trận như khi xuất: dải tiêu đề thư mục theo level, dòng "Bao gồm",
  cột cố định đã chọn, ô quyền tô màu level; các phần kèm theo liệt kê ở cuối. Chỉ để xem bố cục – không tạo file. }
unit tfa_permpreview;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_perm, tfa_pdf;

function BuildPermPreview(M: TPermMatrix): TPdfPreview;

implementation

uses
  Math, StrUtils, tfa_style, tfa_ui, tfa_permcode, tfa_i18n;

const
  PW = 297;          // A4 ngang (mm)
  PH = 210;
  MG = 10;           // lề
  RH = 5;            // cao hàng
  FSZ = 7;           // cỡ chữ bảng (pt)
  MAX_PAGES = 6;

type
  TBuilder = class
    P: TPdfPreview;
    Pg: Integer;
    procedure NewPage;
    procedure Op(const O: TPvOp);
    procedure Box(X, Y, W, H: Double; Color: LongWord);
    procedure Frame(X, Y, W, H: Double; Color: LongWord; LW: Double = 0.2);
    procedure Txt(X, Y: Double; const S: string; Size: Double; Font: Integer; Color: LongWord);
    procedure TxtIn(X, Y, W: Double; const S: string; Size: Double; Font: Integer; Color: LongWord; Center: Boolean = False);
  end;

{ bề rộng chữ ước lượng (mm) – đủ để cắt chữ cho vừa ô }
function EstW(const S: string; Size: Double): Double;
begin
  Result := Length(UnicodeString(UTF8Decode(S))) * Size * 0.3528 * 0.52;
end;

function Fit(const S: string; W, Size: Double): string;
var
  u: UnicodeString;
  n: Integer;
begin
  Result := S;
  if EstW(S, Size) <= W then
    Exit;
  u := UTF8Decode(S);
  n := Max(0, Trunc(W / (Size * 0.3528 * 0.52)) - 1);
  Result := UTF8Encode(Copy(u, 1, n)) + '…';
  if n = 0 then
    Result := '';
end;

procedure TBuilder.NewPage;
begin
  SetLength(P.Pages, Length(P.Pages) + 1);
  Pg := High(P.Pages);
end;

procedure TBuilder.Op(const O: TPvOp);
var
  n: Integer;
begin
  n := Length(P.Pages[Pg]);
  SetLength(P.Pages[Pg], n + 1);
  P.Pages[Pg][n] := O;
end;

procedure TBuilder.Box(X, Y, W, H: Double; Color: LongWord);
var
  o: TPvOp;
begin
  o := Default(TPvOp);
  o.Kind := pvBox;
  o.X := X; o.Y := Y; o.W := W; o.H := H;
  o.Color := Color;
  Op(o);
end;

procedure TBuilder.Frame(X, Y, W, H: Double; Color: LongWord; LW: Double);
var
  o: TPvOp;
begin
  o := Default(TPvOp);
  o.Kind := pvFrame;
  o.X := X; o.Y := Y; o.W := W; o.H := H;
  o.LineW := LW;
  o.Color := Color;
  Op(o);
end;

procedure TBuilder.Txt(X, Y: Double; const S: string; Size: Double; Font: Integer; Color: LongWord);
var
  o: TPvOp;
begin
  if S = '' then
    Exit;
  o := Default(TPvOp);
  o.Kind := pvText;
  o.X := X; o.Y := Y;
  o.S := S;
  o.Size := Size;
  o.Font := Font;
  o.Color := Color;
  Op(o);
end;

procedure TBuilder.TxtIn(X, Y, W: Double; const S: string; Size: Double; Font: Integer; Color: LongWord; Center: Boolean);
var
  t: string;
begin
  t := Fit(S, W - 1.2, Size);
  if Center then
    Txt(X + Max(0.6, (W - EstW(t, Size)) / 2), Y, t, Size, Font, Color)
  else
    Txt(X + 0.8, Y, t, Size, Font, Color);
end;

{ thư mục tổ tiên (hoặc chính nó) ở level L; -1 khi thư mục nông hơn L }
function AncestorAt(M: TPermMatrix; C, L: Integer): Integer;
begin
  Result := C;
  while (Result >= 0) and (M.Folders[Result].Level > L) do
    Result := M.Folders[Result].Parent;
  if (Result >= 0) and (M.Folders[Result].Level <> L) then
    Result := -1;
end;

function HasKids(M: TPermMatrix; C: Integer): Boolean;
begin
  Result := (C < High(M.Folders)) and (M.Folders[C + 1].Parent = C);
end;

function BuildPermPreview(M: TPermMatrix): TPdfPreview;
const
  CText = $0F172A;
  CMuted = $64748B;
  CLine = $CBD5E1;
  CHead = $F1F5F9;
var
  b: TBuilder;
  shName, shDept, shNote, anyHidden: Boolean;
  fx: array of record Cap: string; W: Double; end;
  fixW, cw, x, y, yHead, tableTop: Double;
  nCols, nFit, i, c, r, rowsDone, nParts: Integer;
  cell: TPermCell;
  s: string;
  parts: TStringList;

  procedure AddFx(const Cap: string; W: Double);
  begin
    SetLength(fx, Length(fx) + 1);
    fx[High(fx)].Cap := Cap;
    fx[High(fx)].W := W;
  end;

  function ColX(Col: Integer): Double;
  begin
    Result := MG + fixW + Col * cw;
  end;

  procedure PageTitle(First: Boolean);
  begin
    if First then
    begin
      b.Txt(MG, MG, _('Ma trận phân quyền'), 14, 3, CText);
      b.Txt(MG, MG + 7, Fit(M.Root, PW - 2 * MG, 8), 8, 0, CMuted);
      y := MG + 13;
    end
    else
    begin
      b.Txt(MG, MG, _('Ma trận phân quyền') + ' – ' + _('tiếp theo'), 9, 3, CMuted);
      y := MG + 7;
    end;
  end;

  procedure Legend;
  var
    k: Integer;
    lx: Double;
  begin
    lx := MG;
    for k := 1 to Min(M.MaxLevel, MAX_LEVEL_COLORS - 1) do
    begin
      b.Box(lx, y + 0.6, 3.2, 3.2, HexToRgb(M.LevelColor(k), $E5E7EB));
      b.Txt(lx + 4, y, 'L' + IntToStr(k), 7, 0, CText);
      lx := lx + 11;
    end;
    b.Txt(lx + 2, y, Fit(CodeLegendLine('') + _(' · chữ đậm = quyền đặt riêng'), PW - MG - lx - 2, 7), 7, 0, CMuted);
    y := y + 4.5;
    if PermUsesAlias(M.Opt) then
    begin
      // nhóm tự đặt: ghi rõ ánh xạ sang mã icacls
      b.Txt(MG, y, Fit(_('Nhóm mã tự đặt: ') + string.Join(' · ', AliasLegend(M.Opt.CodeMap)), PW - 2 * MG, 7), 7, 1, CText);
      y := y + 4.5;
    end;
    y := y + 1.5;
  end;

  { dải tiêu đề + dòng "Bao gồm" + hàng tên cột }
  procedure TableHead;
  var
    k, L, c, c2, a: Integer;
    hx: Double;
  begin
    tableTop := y;
    yHead := y;
    // khối cột cố định
    b.Box(MG, y, fixW, RH * (M.MaxLevel + Ord(anyHidden)), CHead);
    b.TxtIn(MG, y + RH * (M.MaxLevel + Ord(anyHidden)) - RH + 0.6, fixW, _('Người dùng'), FSZ, 1, CText);
    b.TxtIn(MG, y + 0.6, fixW, _('Cột = thư mục · hàng = tài khoản'), 6, 0, CMuted);
    for L := 1 to M.MaxLevel do
    begin
      c := 0;
      while c < nFit do
      begin
        a := AncestorAt(M, c, L);
        if a < 0 then
        begin
          if L = M.Folders[c].Level + 1 then
          begin
            b.Box(ColX(c), y, cw, RH * (M.MaxLevel - M.Folders[c].Level), HexToRgb(M.LevelColor(M.Folders[c].Level), $E5E7EB));
            if HasKids(M, c) then
              b.TxtIn(ColX(c), y + 0.6, cw, '↳ ' + M.Folders[c].Name, 6, 0, CText);
          end;
          Inc(c);
          Continue;
        end;
        c2 := c + 1;
        while (c2 < nFit) and (AncestorAt(M, c2, L) = a) do
          Inc(c2);
        b.Box(ColX(c), y, (c2 - c) * cw, RH, HexToRgb(M.LevelColor(L), $E5E7EB));
        b.Frame(ColX(c), y, (c2 - c) * cw, RH, $FFFFFF, 0.3);
        b.TxtIn(ColX(c), y + 0.6, (c2 - c) * cw, M.Folders[a].Name + IfThen(M.Folders[a].Protected, ' ⛔') +
          IfThen((c2 - c > 1) and (M.SizeText(a) <> ''), ' · ' + M.SizeText(a)), 6.5, 1, CText, c2 - c > 1);
        c := c2;
      end;
      y := y + RH;
    end;
    if anyHidden then
    begin
      for k := 0 to nFit - 1 do
        if M.Folders[k].HiddenCount > 0 then
          b.TxtIn(ColX(k), y + 0.6, cw, _('Bao gồm: ') + M.Folders[k].HiddenKids, 5.5, 0, CMuted);
      y := y + RH;
    end;
    // hàng tên cột cố định
    hx := MG;
    b.Box(MG, y, fixW + nFit * cw, RH, CHead);
    for k := 0 to High(fx) do
    begin
      b.TxtIn(hx, y + 0.6, fx[k].W, fx[k].Cap, FSZ, 1, CText);
      hx := hx + fx[k].W;
    end;
    // dung lượng cả nhánh của từng cột (thư mục) – từ lần quét dung lượng
    for k := 0 to nFit - 1 do
      if M.SizeText(k) <> '' then
        b.TxtIn(ColX(k), y + 0.6, cw, M.SizeText(k), 5.5, 0, CText, True);
    y := y + RH;
  end;

  procedure TableBorder;
  begin
    b.Frame(MG, tableTop, fixW + nFit * cw, y - tableTop, CLine, 0.25);
  end;

begin
  Result := TPdfPreview.Create;
  Result.PW := PW;
  Result.PH := PH;
  for i := 0 to 3 do
  begin
    Result.FontFamily[i] := IfThen(i >= 2, UIFontHead, UIFontBody);
    Result.FontBold[i] := Odd(i);
  end;
  b := TBuilder.Create;
  parts := TStringList.Create;
  try
    b.P := Result;
    shName := not PermHidesCol(M.Opt, 'name');
    shDept := not PermHidesCol(M.Opt, 'dept');
    shNote := not PermHidesCol(M.Opt, 'note');
    anyHidden := False;
    for c := 0 to High(M.Folders) do
      if M.Folders[c].HiddenCount > 0 then
        anyHidden := True;
    if PermOmits(M.Opt, 'includes') then
      anyHidden := False;
    AddFx('#', 7);
    AddFx(_('Tài khoản'), 32);
    if shName then
      AddFx(_('Họ tên'), 32);
    if shDept then
      AddFx(_('Phòng ban'), 24);
    if shNote then
      AddFx(_('Ghi chú'), 24);
    fixW := 0;
    for i := 0 to High(fx) do
      fixW := fixW + fx[i].W;
    nCols := Length(M.Folders);
    cw := 12;
    if nCols > 0 then
      cw := EnsureRange((PW - 2 * MG - fixW) / nCols, 7, 16);
    nFit := Min(nCols, Trunc((PW - 2 * MG - fixW) / cw));

    b.NewPage;
    PageTitle(True);
    if not PermOmits(M.Opt, 'legend') then
      Legend;
    TableHead;
    rowsDone := 0;
    for r := 0 to High(M.Rows) do
    begin
      if y + RH > PH - MG - 8 then
      begin
        TableBorder;
        if Length(Result.Pages) >= MAX_PAGES then
          Break;
        b.NewPage;
        PageTitle(False);
        TableHead;
      end;
      if Odd(r) then
        b.Box(MG, y, fixW + nFit * cw, RH, $F8FAFC);
      x := MG;
      for i := 0 to High(fx) do
      begin
        case i of
          0: s := IntToStr(r + 1);
          1: s := IfThen(M.Rows[r].Info.Account <> '', M.Rows[r].Info.Account, M.Rows[r].Sid);
        else
          if fx[i].Cap = _('Họ tên') then
            s := M.RowName(M.Rows[r])
          else if fx[i].Cap = _('Phòng ban') then
            s := M.Rows[r].Info.Dept
          else
            s := M.Rows[r].Note;
        end;
        b.TxtIn(x, y + 0.6, fx[i].W, s, FSZ, Ord(M.Rows[r].Kind = rkGroup), IfThen(i = 0, CMuted, CText));
        x := x + fx[i].W;
      end;
      for c := 0 to nFit - 1 do
      begin
        cell := M.Rows[r].Cells[c];
        if cell.Code = '' then
          Continue;
        if cell.Level >= 0 then
          b.Box(ColX(c) + 0.3, y + 0.3, cw - 0.6, RH - 0.6, HexToRgb(M.LevelColor(cell.Level), $E5E7EB));
        if cell.Change > 0 then
          b.Frame(ColX(c) + 0.3, y + 0.3, cw - 0.6, RH - 0.6, $F97316, 0.5);
        s := PermShowCode(M.Opt, cell.Code);
        if cell.Notes <> '' then
          s := s + ' ' + cell.Notes;
        b.TxtIn(ColX(c), y + 0.6, cw, s, FSZ, Ord(cell.Direct), CText, True);
      end;
      y := y + RH;
      Inc(rowsDone);
    end;
    if rowsDone = Length(M.Rows) then
      TableBorder;

    // ghi chú cuối: cột / hàng không vừa bản xem trước, các phần kèm theo
    y := y + 3;
    if (nFit < nCols) or (rowsDone < Length(M.Rows)) then
    begin
      if y > PH - MG - 6 then
      begin
        b.NewPage;
        y := MG;
      end;
      s := _('Bản xem trước rút gọn:');
      if nFit < nCols then
        s := s + Format(_(' còn %d cột thư mục'), [nCols - nFit]);
      if rowsDone < Length(M.Rows) then
        s := s + Format(_(' còn %d tài khoản'), [Length(M.Rows) - rowsDone]);
      b.Txt(MG, y, s + _(' – file xuất có đủ.'), 7, 0, CMuted);
      y := y + 5;
    end;
    nParts := 0;
    for i := 0 to High(M.Groups) do
      if M.Groups[i].Note > 0 then
        Inc(nParts);
    if (nParts > 0) and not PermOmits(M.Opt, 'groups') then
      parts.Add(Format(_('Chú thích nhóm (%d)'), [nParts]));
    if M.CmpHas and not PermOmits(M.Opt, 'changes') then
      parts.Add(Format(_('Thay đổi so với lần kiểm tra trước (%d)'), [Length(M.Changes)]));
    if (Length(M.Risks) > 0) and not PermOmits(M.Opt, 'risks') then
      parts.Add(Format(_('Ngoại lệ & rủi ro (%d)'), [Length(M.Risks)]));
    if not PermOmits(M.Opt, 'details') then
      parts.Add(_('Chi tiết quyền đặc biệt / bị từ chối (*, ✕)'));
    if parts.Count > 0 then
    begin
      if y > PH - MG - 6 then
      begin
        b.NewPage;
        y := MG;
      end;
      s := parts[0];
      for i := 1 to parts.Count - 1 do
        s := s + ' · ' + parts[i];
      b.Txt(MG, y, Fit(_('Kèm theo: ') + s, PW - 2 * MG, 7.5), 7.5, 1, CText);
    end;
  finally
    parts.Free;
    b.Free;
  end;
end;

end.
