{ tFolderAudit – bản đồ dung lượng (treemap): tính bố cục, không phụ thuộc giao diện
  (dùng chung cho khung treemap trong app, báo cáo HTML/SVG và PDF).
  Thuật toán "squarified" (Bruls, Huijsen, van Wijk 2000): ô gần vuông nhất có thể.
  Mỗi thư mục là một ô lồng các ô con; file nằm trực tiếp trong thư mục gom thành một ô "[N file]";
  các mục quá nhỏ để vẽ gom thành một ô "còn lại" (vẽ chấm). }
unit tfa_tmlayout;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, tfa_model;

type
  TTmKind = (tkDir, tkFiles, tkRest);

  TTmBox = record
    X, Y, W, H: Double;
    Dir: TDirNode;       // thư mục (khối file / còn lại: thư mục chứa)
    Kind: TTmKind;
    Size: Int64;
    Count: Int64;        // khối file: số file; còn lại: số mục gộp
    Depth: Integer;      // 0 = gốc của bản đồ
    Head: Boolean;       // có dải tên ở trên
    Leaf: Boolean;       // không vẽ ô con bên trong
    Cat: Integer;        // loại file chiếm nhiều nhất (-1 = chưa tính)
  end;
  TTmBoxArray = array of TTmBox;

  TTmOptions = record
    MaxDepth: Integer;   // số cấp lồng nhau (gốc = 0)
    HeadH: Double;       // chiều cao dải tên
    Pad: Double;         // lề trong mỗi ô
    MinSide: Double;     // ô nhỏ hơn thì không chia tiếp
    MinArea: Double;     // mục nhỏ hơn diện tích này gộp vào "còn lại"
    MaxBoxes: Integer;
    WantCats: Boolean;   // tính loại file chiếm nhiều nhất cho ô lá
  end;

function TmDefaultOptions: TTmOptions;
function LayoutTreemap(Root: TDirNode; W, H: Double; const O: TTmOptions): TTmBoxArray;
{ bản đồ phẳng cho danh sách (nhóm dữ liệu, loại file, tuổi file, file lớn nhất): mỗi phần tử một ô,
  Count của ô = chỉ số phần tử trong Sizes; phần tử ≤ 0 bỏ qua }
function LayoutFlat(const Sizes: array of Int64; W, H: Double; MaxBoxes: Integer = 2000): TTmBoxArray;

{ loại file chiếm nhiều dung lượng nhất: OwnOnly = chỉ file nằm trực tiếp trong thư mục }
function DirMainCat(D: TDirNode; OwnOnly: Boolean): Integer;

{ màu ($RRGGBB) }
function TmLevelColor(Depth: Integer): LongWord;
function TmCatColor(Cat: Integer): LongWord;
function TmFrameColor(Depth: Integer): LongWord;   // khung thư mục khi tô theo loại file
function TmIsDark(Clr: LongWord): Boolean;
function TmHex(Clr: LongWord): string;
function TmMix(Clr, Other: LongWord; T: Double): LongWord;

implementation

uses
  tfa_report;

const
  LevelPal: array[0..8] of LongWord = ($1D4ED8, $2563EB, $3B82F6, $60A5FA, $7DB4FB, $93C5FD, $B4D5FE, $CFE3FE,
    $E0EDFF);
  FramePal: array[0..5] of LongWord = ($334155, $475569, $64748B, $94A3B8, $CBD5E1, $E2E8F0);
  // Video · Ảnh · Âm thanh · Tài liệu · Email · Nén & sao lưu · CSDL · Phần mềm · Mã nguồn · Tạm · Font · Khác
  CatPal: array[0..11] of LongWord = ($DC2626, $F59E0B, $EC4899, $2563EB, $0EA5E9, $8B5CF6, $14B8A6, $475569,
    $22C55E, $A8A29E, $A16207, $94A3B8);

function TmDefaultOptions: TTmOptions;
begin
  Result.MaxDepth := 4;
  Result.HeadH := 18;
  Result.Pad := 3;
  Result.MinSide := 14;
  Result.MinArea := 30;
  Result.MaxBoxes := 25000;
  Result.WantCats := False;
end;

function TmLevelColor(Depth: Integer): LongWord;
begin
  Result := LevelPal[EnsureRange(Depth, 0, High(LevelPal))];
end;

function TmFrameColor(Depth: Integer): LongWord;
begin
  Result := FramePal[EnsureRange(Depth, 0, High(FramePal))];
end;

function TmCatColor(Cat: Integer): LongWord;
begin
  if (Cat < 0) or (Cat > High(CatPal)) then
    Result := CatPal[High(CatPal)]
  else
    Result := CatPal[Cat];
end;

function TmIsDark(Clr: LongWord): Boolean;
var
  r, g, b: Integer;
begin
  r := (Clr shr 16) and $FF;
  g := (Clr shr 8) and $FF;
  b := Clr and $FF;
  Result := (r * 299 + g * 587 + b * 114) div 1000 < 150;
end;

function TmMix(Clr, Other: LongWord; T: Double): LongWord;
var
  r, g, b: Integer;
begin
  r := Round(((Clr shr 16) and $FF) * (1 - T) + ((Other shr 16) and $FF) * T);
  g := Round(((Clr shr 8) and $FF) * (1 - T) + ((Other shr 8) and $FF) * T);
  b := Round((Clr and $FF) * (1 - T) + (Other and $FF) * T);
  Result := (LongWord(r) shl 16) or (LongWord(g) shl 8) or LongWord(b);
end;

function TmHex(Clr: LongWord): string;
begin
  Result := '#' + IntToHex(Clr and $FFFFFF, 6);
end;

{ ---------- loại file chính ---------- }

type
  TCatSum = array of Int64;
  PCatSum = ^TCatSum;

procedure AddOwn(D: TDirNode; var Sum: TCatSum);
var
  i: Integer;
begin
  for i := 0 to D.FileCount - 1 do
    with D.Files[i] do
      if not Deleted then
        Inc(Sum[CatIndex(ExtOf(Name))], Size);
end;

procedure VisitCat(Node: TDirNode; Data: Pointer);
begin
  AddOwn(Node, PCatSum(Data)^);
end;

function DirMainCat(D: TDirNode; OwnOnly: Boolean): Integer;
var
  sum: TCatSum;
  i: Integer;
  best: Int64;
begin
  SetLength(sum, CatCount);
  if OwnOnly then
    AddOwn(D, sum)
  else
    WalkDirs(D, @VisitCat, @sum);
  Result := CatCount - 1;
  best := -1;
  for i := 0 to High(sum) do
    if sum[i] > best then
    begin
      best := sum[i];
      Result := i;
    end;
end;

{ ---------- bố cục ---------- }

type
  TItem = record
    Size: Int64;
    Dir: TDirNode;
    Kind: TTmKind;
    Count: Int64;
    Area: Double;
  end;
  TItemArray = array of TItem;

  TLayoutCtx = record
    Boxes: TTmBoxArray;
    N: Integer;
    O: TTmOptions;
  end;

function AddBox(var C: TLayoutCtx; X, Y, W, H: Double; D: TDirNode; K: TTmKind; ASize, ACount: Int64;
  ADepth: Integer): Integer;
begin
  if C.N = Length(C.Boxes) then
    SetLength(C.Boxes, Max(64, C.N * 2));
  C.Boxes[C.N].X := X;
  C.Boxes[C.N].Y := Y;
  C.Boxes[C.N].W := W;
  C.Boxes[C.N].H := H;
  C.Boxes[C.N].Dir := D;
  C.Boxes[C.N].Kind := K;
  C.Boxes[C.N].Size := ASize;
  C.Boxes[C.N].Count := ACount;
  C.Boxes[C.N].Depth := ADepth;
  C.Boxes[C.N].Head := False;
  C.Boxes[C.N].Leaf := True;
  C.Boxes[C.N].Cat := -1;
  Result := C.N;
  Inc(C.N);
end;

procedure SortItems(var A: TItemArray);
var
  i, j, k: Integer;
  t: TItem;
begin
  // chèn – số con mỗi thư mục thường nhỏ; với thư mục rất nhiều con dùng sắp xếp nhanh
  if Length(A) > 64 then
  begin
    // shell sort
    j := Length(A) div 2;
    while j > 0 do
    begin
      for i := j to High(A) do
      begin
        t := A[i];
        k := i;
        while (k >= j) and (A[k - j].Size < t.Size) do
        begin
          A[k] := A[k - j];
          Dec(k, j);
        end;
        A[k] := t;
      end;
      j := j div 2;
    end;
    Exit;
  end;
  for i := 1 to High(A) do
  begin
    t := A[i];
    j := i - 1;
    while (j >= 0) and (A[j].Size < t.Size) do
    begin
      A[j + 1] := A[j];
      Dec(j);
    end;
    A[j + 1] := t;
  end;
end;

procedure LayoutDir(var C: TLayoutCtx; BoxIdx: Integer; D: TDirNode; X, Y, W, H: Double; Depth: Integer); forward;

procedure Squarify(var C: TLayoutCtx; const Items: TItemArray; X, Y, W, H: Double; Depth: Integer);
var
  i, j, k, n: Integer;
  side, rowSum, s2, worst, best, thick, pos, len: Double;
  b: Integer;

  function Worst2(RowS, MaxA, MinA, Side: Double): Double;
  var
    s2_, w2: Double;
  begin
    s2_ := RowS * RowS;
    w2 := Side * Side;
    if (MinA <= 0) or (s2_ <= 0) then
      Exit(1e30);
    Result := Max(w2 * MaxA / s2_, s2_ / (w2 * MinA));
  end;

begin
  n := Length(Items);
  i := 0;
  while (i < n) and (W > 0.5) and (H > 0.5) do
  begin
    side := Min(W, H);
    j := i;
    rowSum := 0;
    best := 1e30;
    while j < n do
    begin
      s2 := rowSum + Items[j].Area;
      worst := Worst2(s2, Items[i].Area, Items[j].Area, side);
      if (j > i) and (worst > best) then
        Break;
      best := worst;
      rowSum := s2;
      Inc(j);
    end;
    if rowSum <= 0 then
      Break;
    thick := rowSum / side;
    pos := 0;
    for k := i to j - 1 do
    begin
      len := Items[k].Area / thick;
      if C.N >= C.O.MaxBoxes then
        Exit;
      if W >= H then
        b := AddBox(C, X, Y + pos, thick, len, Items[k].Dir, Items[k].Kind, Items[k].Size, Items[k].Count, Depth)
      else
        b := AddBox(C, X + pos, Y, len, thick, Items[k].Dir, Items[k].Kind, Items[k].Size, Items[k].Count, Depth);
      pos := pos + len;
      if Items[k].Kind = tkDir then
        LayoutDir(C, b, Items[k].Dir, C.Boxes[b].X, C.Boxes[b].Y, C.Boxes[b].W, C.Boxes[b].H, Depth);
    end;
    if W >= H then
    begin
      X := X + thick;
      W := W - thick;
    end
    else
    begin
      Y := Y + thick;
      H := H - thick;
    end;
    i := j;
  end;
end;

function LayoutFlat(const Sizes: array of Int64; W, H: Double; MaxBoxes: Integer): TTmBoxArray;
var
  c: TLayoutCtx;
  items: TItemArray;
  i, n: Integer;
  total: Int64;
  scale: Double;
begin
  Result := nil;
  SetLength(items, Length(Sizes));
  n := 0;
  total := 0;
  for i := 0 to High(Sizes) do
    if Sizes[i] > 0 then
    begin
      items[n].Size := Sizes[i];
      items[n].Dir := nil;
      items[n].Kind := tkFiles;
      items[n].Count := i;
      Inc(total, Sizes[i]);
      Inc(n);
    end;
  SetLength(items, n);
  if (n = 0) or (W < 2) or (H < 2) then
    Exit;
  SortItems(items);
  scale := W * H / total;
  for i := 0 to n - 1 do
    items[i].Area := items[i].Size * scale;
  c.Boxes := nil;
  c.N := 0;
  c.O := TmDefaultOptions;
  c.O.MaxBoxes := MaxBoxes;
  c.O.MaxDepth := 1;
  Squarify(c, items, 0, 0, W, H, 0);
  SetLength(c.Boxes, c.N);
  Result := c.Boxes;
end;

procedure LayoutDir(var C: TLayoutCtx; BoxIdx: Integer; D: TDirNode; X, Y, W, H: Double; Depth: Integer);
var
  head: Boolean;
  ix, iy, iw, ih, scale, restA: Double;
  items: TItemArray;
  n, i, m: Integer;
  total, restS, restC: Int64;
begin
  if (Depth >= C.O.MaxDepth) or (W < C.O.MinSide * 2) or (H < C.O.MinSide * 2) then
    Exit;
  head := (W >= C.O.HeadH * 3) and (H >= C.O.HeadH * 2.5);
  ix := X + C.O.Pad;
  iy := Y + C.O.Pad;
  iw := W - 2 * C.O.Pad;
  ih := H - 2 * C.O.Pad;
  if head then
  begin
    iy := Y + C.O.HeadH;
    ih := H - C.O.HeadH - C.O.Pad;
  end;
  if (iw < C.O.MinSide) or (ih < C.O.MinSide) then
    Exit;
  // các con: thư mục (dung lượng > 0) + khối file trực tiếp
  n := 0;
  SetLength(items, D.DirCount + 1);
  for i := 0 to D.DirCount - 1 do
    if D.Dirs[i].TotalSize > 0 then
    begin
      items[n].Size := D.Dirs[i].TotalSize;
      items[n].Dir := D.Dirs[i];
      items[n].Kind := tkDir;
      items[n].Count := 1;
      Inc(n);
    end;
  if D.OwnSize > 0 then
  begin
    items[n].Size := D.OwnSize;
    items[n].Dir := D;
    items[n].Kind := tkFiles;
    items[n].Count := D.OwnFiles;
    Inc(n);
  end;
  SetLength(items, n);
  if n = 0 then
    Exit;
  total := 0;
  for i := 0 to n - 1 do
    Inc(total, items[i].Size);
  if total <= 0 then
    Exit;
  SortItems(items);
  scale := iw * ih / total;
  // mục quá nhỏ → gộp vào ô "còn lại"
  m := n;
  for i := 0 to n - 1 do
  begin
    items[i].Area := items[i].Size * scale;
    if (items[i].Area < C.O.MinArea) and (m = n) then
      m := i;
  end;
  if m < n then
  begin
    restS := 0;
    restC := 0;
    for i := m to n - 1 do
    begin
      Inc(restS, items[i].Size);
      Inc(restC);
    end;
    restA := restS * scale;
    if (m < n - 1) or (restA >= C.O.MinArea) then
    begin
      SetLength(items, m + 1);
      items[m].Size := restS;
      items[m].Dir := D;
      items[m].Kind := tkRest;
      items[m].Count := restC;
      items[m].Area := restA;
      SortItems(items);
    end;
  end;
  C.Boxes[BoxIdx].Head := head;
  C.Boxes[BoxIdx].Leaf := False;
  Squarify(C, items, ix, iy, iw, ih, Depth + 1);
end;

function LayoutTreemap(Root: TDirNode; W, H: Double; const O: TTmOptions): TTmBoxArray;
var
  C: TLayoutCtx;
  i, b: Integer;
begin
  Result := nil;
  if (Root = nil) or (W < 4) or (H < 4) then
    Exit;
  C.Boxes := nil;
  C.N := 0;
  C.O := O;
  b := AddBox(C, 0, 0, W, H, Root, tkDir, Root.TotalSize, 1, 0);
  if Root.TotalSize > 0 then
    LayoutDir(C, b, Root, 0, 0, W, H, 0);
  SetLength(C.Boxes, C.N);
  if O.WantCats then
    for i := 0 to C.N - 1 do
      with C.Boxes[i] do
        if Kind = tkFiles then
          Cat := DirMainCat(Dir, True)
        else if (Kind = tkDir) and Leaf then
          Cat := DirMainCat(Dir, False);
  Result := C.Boxes;
end;

end.
