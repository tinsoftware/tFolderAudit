{ tFolderAudit – lấy bảng "như đang hiển thị" từ danh sách / cây trên màn hình (TLazVirtualStringTree, TListView):
  chỉ cột đang hiện (theo thứ tự đang xếp), chỉ dòng đang hiện (đã lọc, nhánh đang mở), đúng chữ đang hiện. }
unit tfa_viewexp;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ComCtrls, laz.VirtualTrees, tfa_viewtable;

{ bảng nên xuất trong vùng Root: bảng đang được chọn (Focus) nếu nằm trong Root, không thì bảng hiện lớn nhất }
function FindTableIn(Root: TWinControl; Focus: TWinControl): TWinControl;
{ nil nếu không phải bảng }
function TableFromControl(C: TWinControl): TViewTable;
function IsTableControl(C: TControl): Boolean;

implementation

function IsTableControl(C: TControl): Boolean;
begin
  Result := (C is TLazVirtualStringTree) or (C is TListView);
end;

function Shown(C: TControl): Boolean;
begin
  Result := C.IsVisible and (C.Width > 40) and (C.Height > 40);
end;

procedure Collect(W: TWinControl; L: TFPList);
var
  i: Integer;
begin
  for i := 0 to W.ControlCount - 1 do
    if Shown(W.Controls[i]) then
    begin
      if IsTableControl(W.Controls[i]) then
        L.Add(W.Controls[i])
      else if W.Controls[i] is TWinControl then
        Collect(TWinControl(W.Controls[i]), L);
    end;
end;

function FindTableIn(Root: TWinControl; Focus: TWinControl): TWinControl;
var
  L: TFPList;
  i: Integer;
  best: Int64;
  c: TControl;
begin
  Result := nil;
  if Root = nil then
    Exit;
  L := TFPList.Create;
  try
    Collect(Root, L);
    // bảng đang được chọn (hoặc chứa ô đang sửa)
    c := Focus;
    while c <> nil do
    begin
      if L.IndexOf(c) >= 0 then
        Exit(TWinControl(c));
      c := c.Parent;
    end;
    best := -1;
    for i := 0 to L.Count - 1 do
    begin
      c := TControl(L[i]);
      if Int64(c.Width) * c.Height > best then
      begin
        best := Int64(c.Width) * c.Height;
        Result := TWinControl(c);
      end;
    end;
  finally
    L.Free;
  end;
end;

{ bỏ cột không có chữ (cột chỉ vẽ thanh / biểu tượng) }
procedure DropEmptyCols(T: TViewTable);
var
  keep: array of Boolean;
  i, j, k: Integer;
  r: TStringArray;
  caps: array of string;
  rights: array of Boolean;
  ws: array of Integer;
begin
  SetLength(keep, T.ColCount);
  for j := 0 to T.ColCount - 1 do
  begin
    keep[j] := Trim(T.Caps[j]) <> '';
    if not keep[j] then
      for i := 0 to T.RowCount - 1 do
        if (j <= High(T.Rows[i])) and (Trim(T.Rows[i][j]) <> '') then
        begin
          keep[j] := True;
          Break;
        end;
  end;
  caps := nil;
  rights := nil;
  ws := nil;
  for j := 0 to T.ColCount - 1 do
    if keep[j] then
    begin
      SetLength(caps, Length(caps) + 1);
      caps[High(caps)] := T.Caps[j];
      SetLength(rights, Length(caps));
      rights[High(rights)] := T.Rights[j];
      SetLength(ws, Length(caps));
      ws[High(ws)] := T.Widths[j];
    end;
  if Length(caps) = T.ColCount then
    Exit;
  for i := 0 to T.RowCount - 1 do
  begin
    SetLength(r, Length(caps));
    k := 0;
    for j := 0 to T.ColCount - 1 do
      if keep[j] then
      begin
        if j <= High(T.Rows[i]) then
          r[k] := T.Rows[i][j]
        else
          r[k] := '';
        Inc(k);
      end;
    T.Rows[i] := Copy(r);
  end;
  T.Caps := caps;
  T.Rights := rights;
  T.Widths := ws;
end;

function FromVst(V: TLazVirtualStringTree): TViewTable;
var
  cols: array of TColumnIndex;
  c: TColumnIndex;
  n: PVirtualNode;
  cells: TStringArray;
  j: Integer;
begin
  Result := TViewTable.Create;
  cols := nil;
  if V.Header.Columns.Count = 0 then
  begin
    Result.AddCol('', V.ClientWidth, False);
    SetLength(cols, 1);
    cols[0] := NoColumn;
  end
  else
  begin
    c := V.Header.Columns.GetFirstVisibleColumn;
    while c <> InvalidColumn do
    begin
      SetLength(cols, Length(cols) + 1);
      cols[High(cols)] := c;
      Result.AddCol(V.Header.Columns[c].Text, V.Header.Columns[c].Width,
        V.Header.Columns[c].Alignment = taRightJustify);
      c := V.Header.Columns.GetNextVisibleColumn(c);
    end;
  end;
  n := V.GetFirst;
  while n <> nil do
  begin
    if V.IsVisible[n] and not V.IsFiltered[n] and V.FullyVisible[n] then
    begin
      SetLength(cells, Length(cols));
      for j := 0 to High(cols) do
        cells[j] := V.Text[n, cols[j]];
      Result.AddRow(Copy(cells), V.GetNodeLevel(n));
      if V.GetNodeLevel(n) > 0 then
        Result.Tree := True;
    end;
    n := V.GetNextVisible(n);
  end;
  DropEmptyCols(Result);
end;

function FromListView(L: TListView): TViewTable;
var
  i, j: Integer;
  cells: TStringArray;
  it: TListItem;
begin
  Result := TViewTable.Create;
  for j := 0 to L.Columns.Count - 1 do
    Result.AddCol(L.Columns[j].Caption, L.Columns[j].Width, L.Columns[j].Alignment = taRightJustify);
  for i := 0 to L.Items.Count - 1 do
  begin
    it := L.Items[i];
    SetLength(cells, L.Columns.Count);
    for j := 0 to High(cells) do
      if j = 0 then
        cells[j] := it.Caption
      else if j - 1 < it.SubItems.Count then
        cells[j] := it.SubItems[j - 1]
      else
        cells[j] := '';
    Result.AddRow(Copy(cells), 0);
  end;
  DropEmptyCols(Result);
end;

function TableFromControl(C: TWinControl): TViewTable;
begin
  if C is TLazVirtualStringTree then
    Result := FromVst(TLazVirtualStringTree(C))
  else if C is TListView then
    Result := FromListView(TListView(C))
  else
    Result := nil;
end;

end.
