{ tFolderAudit – cách hiển thị ma trận phân quyền: sắp xếp / dời vị trí tài khoản (hàng) và thư mục (cột),
  ẩn tài khoản / thư mục / cột khỏi bảng. Chỉ đổi cách xem & xuất – không ảnh hưởng việc kiểm tra,
  ảnh chụp quyền hay so sánh (khác "ngoài phạm vi kiểm tra" – SkipDirs / SkipUsers).
  Thiết lập nằm trong TPermOptions (UserSort, UserOrder, FolderSort, FolderOrder, HideCols, HiddenUsers, HiddenDirs)
  và được ghi vào hồ sơ phân quyền (tfa_permprof). }
unit tfa_permview;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_perm;

const
  FOLDER_ORDER_SEP = '*';   // ngăn cách các nhóm trong FolderOrder (tên thư mục không chứa được * > |)

{ bản sao độc lập của ma trận (để vừa giữ bản đầy đủ vừa có bản đang hiển thị) }
function ClonePermMatrix(M: TPermMatrix): TPermMatrix;
{ bản để hiển thị / xuất: sắp xếp theo Opt; DropHidden = bỏ tài khoản, thư mục đang ẩn }
function BuildPermView(Full: TPermMatrix; const Opt: TPermOptions; DropHidden: Boolean): TPermMatrix;
{ khoá tài khoản (DOMAIN\tên, hoặc SID nếu không phân giải được) }
function PermRowKey(const R: TPermRow): string;
{ thứ tự tự đặt các thư mục con của thư mục cha ParentRel ('' = gốc) – rỗng nếu chưa đặt }
function FolderOrderGet(const Order, ParentRel: string): string;
function FolderOrderSet(const Order, ParentRel, Kids: string): string;
{ số mục đang ẩn (tài khoản + thư mục) }
function HiddenCount(const Opt: TPermOptions): Integer;
{ thêm / bớt một mục trong danh sách ngăn cách ";" (không phân biệt hoa thường) }
function ListAdd(const List, Item: string): string;
function ListRemove(const List, Item: string): string;
function ListHas(const List, Item: string): Boolean;

implementation

uses
  StrUtils;

function PermRowKey(const R: TPermRow): string;
begin
  Result := R.Info.Account;
  if Result = '' then
    Result := R.Sid;
end;

function ClonePermMatrix(M: TPermMatrix): TPermMatrix;
var
  i: Integer;
begin
  Result := TPermMatrix.Create;
  Result.Opt := M.Opt;
  Result.Root := M.Root;
  Result.Machine := M.Machine;
  Result.UserName := M.UserName;
  Result.StartTime := M.StartTime;
  Result.ElapsedMs := M.ElapsedMs;
  Result.Folders := Copy(M.Folders);
  Result.Rows := Copy(M.Rows);
  for i := 0 to High(Result.Rows) do
  begin
    Result.Rows[i].Groups := TStringList.Create;
    Result.Rows[i].Groups.Assign(M.Rows[i].Groups);
    Result.Rows[i].Cells := Copy(M.Rows[i].Cells);   // mảng riêng (sắp xếp cột không đụng bản gốc)
  end;
  Result.Groups := Copy(M.Groups);
  for i := 0 to High(M.Colors) do
    Result.Colors[i] := M.Colors[i];
  Result.MaxLevel := M.MaxLevel;
  Result.ErrCount := M.ErrCount;
  Result.ExpandedGroups := M.ExpandedGroups;
  Result.LdapUsed := M.LdapUsed;
  Result.PrinSids.Assign(M.PrinSids);
  Result.PrinInfos := Copy(M.PrinInfos);
  Result.Risks := Copy(M.Risks);
  Result.CmpHas := M.CmpHas;
  Result.CmpTime := M.CmpTime;
  Result.CmpFile := M.CmpFile;
  Result.Changes := Copy(M.Changes);
  Result.HasSize := M.HasSize;
  Result.SizeTime := M.SizeTime;
end;

{ ---------- danh sách ";" ---------- }

function ListHas(const List, Item: string): Boolean;
var
  L: TStringList;
  i: Integer;
begin
  Result := False;
  L := SplitList(List);
  try
    for i := 0 to L.Count - 1 do
      if SameText(Trim(L[i]), Trim(Item)) then
        Exit(True);
  finally
    L.Free;
  end;
end;

function ListAdd(const List, Item: string): string;
begin
  if (Trim(Item) = '') or ListHas(List, Item) then
    Exit(List);
  Result := Trim(List);
  if Result <> '' then
    Result := Result + ';';
  Result := Result + Trim(Item);
end;

function ListRemove(const List, Item: string): string;
var
  L: TStringList;
  i: Integer;
begin
  Result := '';
  L := SplitList(List);
  try
    for i := 0 to L.Count - 1 do
      if (Trim(L[i]) <> '') and not SameText(Trim(L[i]), Trim(Item)) then
        Result := Result + IfThen(Result <> '', ';') + Trim(L[i]);
  finally
    L.Free;
  end;
end;

function HiddenCount(const Opt: TPermOptions): Integer;
var
  L: TStringList;
  i: Integer;
begin
  Result := 0;
  L := SplitList(Opt.HiddenUsers + ';' + Opt.HiddenDirs);
  try
    for i := 0 to L.Count - 1 do
      if Trim(L[i]) <> '' then
        Inc(Result);
  finally
    L.Free;
  end;
end;

{ ---------- thứ tự thư mục ---------- }

function FolderOrderGet(const Order, ParentRel: string): string;
var
  a: TStringArray;
  i, k: Integer;
begin
  Result := '';
  if Order = '' then
    Exit;
  a := Order.Split([FOLDER_ORDER_SEP]);
  for i := 0 to High(a) do
  begin
    k := Pos('>', a[i]);
    if (k > 0) and SameText(NormRel(Copy(a[i], 1, k - 1)), NormRel(ParentRel)) then
      Exit(Copy(a[i], k + 1, MaxInt));
  end;
end;

function FolderOrderSet(const Order, ParentRel, Kids: string): string;
var
  a: TStringArray;
  i, k: Integer;
begin
  Result := '';
  a := Order.Split([FOLDER_ORDER_SEP]);
  for i := 0 to High(a) do
  begin
    k := Pos('>', a[i]);
    if (k = 0) or SameText(NormRel(Copy(a[i], 1, k - 1)), NormRel(ParentRel)) then
      Continue;
    Result := Result + IfThen(Result <> '', FOLDER_ORDER_SEP) + a[i];
  end;
  if Kids <> '' then
    Result := Result + IfThen(Result <> '', FOLDER_ORDER_SEP) + NormRel(ParentRel) + '>' + Kids;
end;

function CmpText(const A, B: string): Integer;
begin
  {$IFDEF WINDOWS}
  Result := UnicodeCompareText(UTF8Decode(A), UTF8Decode(B));   // theo ngôn ngữ Windows (tiếng Việt có dấu đúng thứ tự)
  {$ELSE}
  Result := CompareText(A, B);
  {$ENDIF}
end;

{ vị trí của Key trong danh sách tự đặt (-1 = không có) }
function PosIn(L: TStrings; const Key: string): Integer;
var
  i: Integer;
begin
  for i := 0 to L.Count - 1 do
    if SameText(L[i], Key) then
      Exit(i);
  Result := -1;
end;

{ ---------- sắp xếp hàng ---------- }

procedure OrderRows(M: TPermMatrix; const Opt: TPermOptions);
var
  n, i, j, t: Integer;
  idx: array of Integer;
  rpos: array of Integer;
  custom: TStringList;
  nr: array of TPermRow;

  function Before(a, b: Integer): Boolean;   // hàng a đứng trước hàng b?
  var
    c: Integer;
  begin
    if custom.Count > 0 then
    begin
      if (rpos[a] >= 0) and (rpos[b] >= 0) then
        Exit(rpos[a] < rpos[b]);
      if (rpos[a] >= 0) <> (rpos[b] >= 0) then
        Exit(rpos[a] >= 0);   // tài khoản đã xếp đứng trước tài khoản mới xuất hiện
    end;
    // nhóm chung (Everyone…) luôn ở các hàng đầu
    if (M.Rows[a].Kind = rkImplicit) <> (M.Rows[b].Kind = rkImplicit) then
      Exit(M.Rows[a].Kind = rkImplicit);
    c := 0;
    if SameText(Opt.UserSort, 'account') then
      c := CmpText(PermRowKey(M.Rows[a]), PermRowKey(M.Rows[b]))
    else if SameText(Opt.UserSort, 'name') then
      c := CmpText(M.RowName(M.Rows[a]), M.RowName(M.Rows[b]));
    if c <> 0 then
      Exit(c < 0);
    Result := a < b;   // giữ thứ tự mặc định
  end;

begin
  n := Length(M.Rows);
  if n < 2 then
    Exit;
  custom := SplitList(Opt.UserOrder);
  try
    for i := custom.Count - 1 downto 0 do
      if Trim(custom[i]) = '' then
        custom.Delete(i)
      else
        custom[i] := Trim(custom[i]);
    if (custom.Count = 0) and (Opt.UserSort = '') then
      Exit;
    SetLength(idx, n);
    SetLength(rpos, n);
    for i := 0 to n - 1 do
    begin
      idx[i] := i;
      rpos[i] := PosIn(custom, PermRowKey(M.Rows[i]));
    end;
    // sắp xếp chèn (ổn định; số hàng nhỏ)
    for i := 1 to n - 1 do
    begin
      t := idx[i];
      j := i - 1;
      while (j >= 0) and Before(t, idx[j]) do
      begin
        idx[j + 1] := idx[j];
        Dec(j);
      end;
      idx[j + 1] := t;
    end;
    SetLength(nr, n);
    for i := 0 to n - 1 do
      nr[i] := M.Rows[idx[i]];
    M.Rows := nr;
  finally
    custom.Free;
  end;
end;

{ ---------- sắp xếp cột (thư mục): đổi thứ tự anh em, giữ nhánh liền nhau ---------- }

procedure OrderFolders(M: TPermMatrix; const Opt: TPermOptions);
var
  n, i, k, r: Integer;
  ord: array of Integer;
  newIdx: array of Integer;
  nf: array of TPermFolder;
  cells: array of TPermCell;
  cnt: Integer;

  procedure Visit(P: Integer);
  var
    kids: array of Integer;
    custom: TStringList;
    i2, j2, t2, nk: Integer;

    function Before(a, b: Integer): Boolean;
    var
      pa, pb, c: Integer;
    begin
      if custom.Count > 0 then
      begin
        pa := PosIn(custom, M.Folders[a].Name);
        pb := PosIn(custom, M.Folders[b].Name);
        if (pa >= 0) and (pb >= 0) then
          Exit(pa < pb);
        if (pa >= 0) <> (pb >= 0) then
          Exit(pa >= 0);
      end;
      if SameText(Opt.FolderSort, 'az') or SameText(Opt.FolderSort, 'za') then
      begin
        c := CmpText(M.Folders[a].Name, M.Folders[b].Name);
        if c <> 0 then
          Exit((c < 0) = SameText(Opt.FolderSort, 'az'));
      end;
      Result := a < b;
    end;

  begin
    ord[cnt] := P;
    Inc(cnt);
    nk := 0;
    for i2 := P + 1 to n - 1 do
      if M.Folders[i2].Parent = P then
      begin
        SetLength(kids, nk + 1);
        kids[nk] := i2;
        Inc(nk);
      end;
    if nk = 0 then
      Exit;
    custom := TStringList.Create;
    try
      custom.Delimiter := '|';
      custom.StrictDelimiter := True;
      custom.DelimitedText := FolderOrderGet(Opt.FolderOrder, M.Folders[P].Rel);
      for i2 := custom.Count - 1 downto 0 do
        if custom[i2] = '' then
          custom.Delete(i2);
      for i2 := 1 to nk - 1 do
      begin
        t2 := kids[i2];
        j2 := i2 - 1;
        while (j2 >= 0) and Before(t2, kids[j2]) do
        begin
          kids[j2 + 1] := kids[j2];
          Dec(j2);
        end;
        kids[j2 + 1] := t2;
      end;
    finally
      custom.Free;
    end;
    for i2 := 0 to nk - 1 do
      Visit(kids[i2]);
  end;

begin
  n := Length(M.Folders);
  if (n < 3) or ((Opt.FolderOrder = '') and (Opt.FolderSort = '')) then
    Exit;
  SetLength(ord, n);
  cnt := 0;
  for i := 0 to n - 1 do
    if M.Folders[i].Parent < 0 then
      Visit(i);
  if cnt <> n then
    Exit;   // cấu trúc lạ – giữ nguyên
  SetLength(newIdx, n);
  for i := 0 to n - 1 do
    newIdx[ord[i]] := i;
  SetLength(nf, n);
  for i := 0 to n - 1 do
  begin
    nf[i] := M.Folders[ord[i]];
    if nf[i].Parent >= 0 then
      nf[i].Parent := newIdx[nf[i].Parent];
  end;
  M.Folders := nf;
  for r := 0 to High(M.Rows) do
  begin
    SetLength(cells, 0);
    SetLength(cells, n);
    for k := 0 to n - 1 do
      cells[k] := M.Rows[r].Cells[ord[k]];
    M.Rows[r].Cells := cells;
  end;
end;

{ ---------- bỏ mục đang ẩn ---------- }

procedure DropHiddenItems(M: TPermMatrix; const Opt: TPermOptions);
var
  n, i, k, r, cnt: Integer;
  keep: array of Boolean;
  newIdx: array of Integer;
  nf: array of TPermFolder;
  cells: array of TPermCell;
  nr: array of TPermRow;
  nc: array of TPermChange;
  nk: array of TPermRisk;
begin
  // thư mục (cả nhánh) – thư mục gốc không ẩn được
  if Trim(Opt.HiddenDirs) <> '' then
  begin
    n := Length(M.Folders);
    SetLength(keep, n);
    SetLength(newIdx, n);
    cnt := 0;
    for i := 0 to n - 1 do
    begin
      keep[i] := not SkipHasDir(Opt.HiddenDirs, M.Folders[i].Rel);
      if keep[i] then
      begin
        newIdx[i] := cnt;
        Inc(cnt);
      end
      else
        newIdx[i] := -1;
    end;
    if cnt < n then
    begin
      SetLength(nf, cnt);
      k := 0;
      M.MaxLevel := 1;
      for i := 0 to n - 1 do
        if keep[i] then
        begin
          nf[k] := M.Folders[i];
          if nf[k].Parent >= 0 then
            nf[k].Parent := newIdx[nf[k].Parent];
          if nf[k].Level > M.MaxLevel then
            M.MaxLevel := nf[k].Level;
          Inc(k);
        end;
      M.Folders := nf;
      for r := 0 to High(M.Rows) do
      begin
        SetLength(cells, 0);
        SetLength(cells, cnt);
        k := 0;
        for i := 0 to n - 1 do
          if keep[i] then
          begin
            cells[k] := M.Rows[r].Cells[i];
            Inc(k);
          end;
        M.Rows[r].Cells := cells;
      end;
      // phát hiện / thay đổi ở thư mục đã ẩn
      SetLength(nk, 0);
      for i := 0 to High(M.Risks) do
        if not SkipHasDir(Opt.HiddenDirs, M.Risks[i].Folder) then
        begin
          SetLength(nk, Length(nk) + 1);
          nk[High(nk)] := M.Risks[i];
        end;
      M.Risks := nk;
      SetLength(nc, 0);
      for i := 0 to High(M.Changes) do
        if not SkipHasDir(Opt.HiddenDirs, M.Changes[i].Folder) then
        begin
          SetLength(nc, Length(nc) + 1);
          nc[High(nc)] := M.Changes[i];
        end;
      M.Changes := nc;
    end;
  end;
  // tài khoản
  if Trim(Opt.HiddenUsers) <> '' then
  begin
    SetLength(nr, 0);
    for r := 0 to High(M.Rows) do
      if SkipHasUser(Opt.HiddenUsers, M.Rows[r].Sid, PermRowKey(M.Rows[r])) then
        FreeAndNil(M.Rows[r].Groups)
      else
      begin
        SetLength(nr, Length(nr) + 1);
        nr[High(nr)] := M.Rows[r];
      end;
    M.Rows := nr;
    FilterRisksForUsers(M, Opt.HiddenUsers);
    SetLength(nc, 0);
    for i := 0 to High(M.Changes) do
      if not SkipHasUser(Opt.HiddenUsers, M.Changes[i].Account, M.Changes[i].Account) then
      begin
        SetLength(nc, Length(nc) + 1);
        nc[High(nc)] := M.Changes[i];
      end;
    M.Changes := nc;
  end;
end;

function BuildPermView(Full: TPermMatrix; const Opt: TPermOptions; DropHidden: Boolean): TPermMatrix;
var
  keep: TPermOptions;
begin
  Result := ClonePermMatrix(Full);
  // giữ thông số kiểm tra của lần đọc, chỉ nhận phần hiển thị & thông tin báo cáo mới
  keep := Result.Opt;
  keep.UserSort := Opt.UserSort;
  keep.UserOrder := Opt.UserOrder;
  keep.FolderSort := Opt.FolderSort;
  keep.FolderOrder := Opt.FolderOrder;
  keep.HideCols := Opt.HideCols;
  keep.HiddenUsers := Opt.HiddenUsers;
  keep.HiddenDirs := Opt.HiddenDirs;
  keep.OmitParts := Opt.OmitParts;
  keep.Head := Opt.Head;
  Result.Opt := keep;
  OrderRows(Result, Opt);
  OrderFolders(Result, Opt);
  if DropHidden then
    DropHiddenItems(Result, Opt)
  else
  begin
    Result.Opt.HiddenUsers := '';
    Result.Opt.HiddenDirs := '';
  end;
end;

end.
