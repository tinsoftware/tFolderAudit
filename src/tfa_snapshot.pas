{ tFolderAudit – lịch sử quét & so sánh giữa các lần quét.
  Sau mỗi lần quét xong lưu một "ảnh chụp" (snapshot) gọn: tổng, các thư mục tới cấp 3, các nhóm dữ liệu.
  Lưu TRÊN MÁY NÀY trong thư mục cấu hình (history\<thư mục>\yyyymmdd-hhnnss.tfs), không gửi đi đâu.
  Báo cáo so sánh với lần quét trước: tổng thay đổi, thay đổi từng nhóm dữ liệu, thư mục tăng / giảm nhiều nhất. }
unit tfa_snapshot;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_report;

const
  SnapExt = '.tfs';
  SnapDepth = 3;         // lưu thư mục tới cấp 3
  SnapMaxDirs = 20000;
  SnapKeepDefault = 60;  // mặc định giữ 60 lần quét gần nhất cho mỗi thư mục (Cài đặt › Quét › Lịch sử quét)

var
  SnapKeep: Integer = SnapKeepDefault;   // đặt từ cài đặt hist.keep (giao diện & dòng lệnh)

type
  TSnapshot = class
  public
    Root: string;
    Time: TDateTime;
    Size, Files, Dirs: Int64;
    DirNames: TStringList;   // đường dẫn tương đối (không phân biệt hoa thường) → Objects = chỉ số
    DirSize, DirFiles: array of Int64;
    UnitNames: TStringList;
    UnitSize: array of Int64;
    constructor Create;
    destructor Destroy; override;
    function LoadFromFile(const FileName: string): Boolean;
  end;

function SnapshotDir(const RootPath: string): string;
{ lưu ảnh chụp lần quét này, trả về tên file ('' nếu lỗi) }
function SaveSnapshot(Root: TDirNode; const Units: TUnitRowArray; When: TDateTime): string;
{ danh sách ảnh chụp của thư mục, mới nhất trước }
function ListSnapshots(const RootPath: string; const Ext: string = SnapExt): TStringList;
{ ảnh chụp gần nhất TRƯỚC thời điểm Before ('' nếu chưa có) }
function FindPrevSnapshot(const RootPath: string; Before: TDateTime; const Ext: string = SnapExt): string;
function SnapshotTime(const FileName: string): TDateTime;
{ điền Delta cho từng nhóm dữ liệu theo ảnh chụp cũ (dùng cho thẻ Nhóm dữ liệu) }
function ApplyUnitDeltas(var U: TUnitRowArray; const PrevFile: string): Boolean;
{ so sánh báo cáo với ảnh chụp cũ: điền R.Cmp*, R.Units[].Delta, gom lại khối }
function AttachCompare(R: TReport; Root: TDirNode; const PrevFile: string): Boolean;

implementation

uses
  Math, StrUtils, DateUtils, tfa_profiles, tfa_fmt;

procedure AddChildren(Q: TList; D: TDirNode);
var
  i: Integer;
begin
  for i := 0 to D.DirCount - 1 do
    Q.Add(D.Dirs[i]);
end;

function PathHash(const S: string): string;
var
  h: LongWord;
  i: Integer;
  t: string;
begin
  // FNV-1a 32 bit trên đường dẫn viết thường – đủ để tách thư mục
  t := LowerCase(ExcludeTrailingPathDelimiter(S));
  h := 2166136261;
  for i := 1 to Length(t) do
  begin
    h := h xor Byte(t[i]);
    h := LongWord(QWord(h) * 16777619);
  end;
  Result := LowerCase(IntToHex(h, 8));
end;

function SnapshotDir(const RootPath: string): string;
var
  nm: string;
begin
  nm := ExtractFileName(ExcludeTrailingPathDelimiter(RootPath));
  if (nm = '') or (Pos(':', nm) > 0) then
    nm := StringReplace(ExcludeTrailingPathDelimiter(RootPath), ':', '', [rfReplaceAll]);
  nm := Copy(SafeFileName(nm), 1, 40);
  Result := ConfigDir + 'history' + PathDelim + nm + '_' + PathHash(RootPath) + PathDelim;
end;

function SnapshotTime(const FileName: string): TDateTime;
var
  b: string;
begin
  b := ChangeFileExt(ExtractFileName(FileName), '');
  Result := 0;
  if Length(b) = 15 then
    TryEncodeDateTime(StrToIntDef(Copy(b, 1, 4), 0), StrToIntDef(Copy(b, 5, 2), 0), StrToIntDef(Copy(b, 7, 2), 0),
      StrToIntDef(Copy(b, 10, 2), 0), StrToIntDef(Copy(b, 12, 2), 0), StrToIntDef(Copy(b, 14, 2), 0), 0, Result);
end;

function ListSnapshots(const RootPath: string; const Ext: string): TStringList;
var
  sr: TSearchRec;
  dir: string;
  i: Integer;
begin
  Result := TStringList.Create;
  dir := SnapshotDir(RootPath);
  if FindFirst(dir + '*' + Ext, faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        Result.Add(dir + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  Result.Sort;
  // mới nhất trước
  for i := 0 to Result.Count div 2 - 1 do
    Result.Exchange(i, Result.Count - 1 - i);
end;

function FindPrevSnapshot(const RootPath: string; Before: TDateTime; const Ext: string): string;
var
  L: TStringList;
  i: Integer;
begin
  Result := '';
  L := ListSnapshots(RootPath, Ext);
  try
    for i := 0 to L.Count - 1 do
      if SnapshotTime(L[i]) < Before - (1 / SecsPerDay) then
        Exit(L[i]);
  finally
    L.Free;
  end;
end;

{ TAB / xuống dòng (cả #13 – LoadFromFile tách dòng ở CR) đổi thành dấu cách; khi so sánh cũng qua Esc để khớp }
function Esc(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(S, #9, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]), #13, ' ',
    [rfReplaceAll]);
end;

function SaveSnapshot(Root: TDirNode; const Units: TUnitRowArray; When: TDateTime): string;
var
  L, old: TStringList;
  dir: string;
  q: TList;
  i, n: Integer;
  d: TDirNode;
  rel: string;

  function RelOf(X: TDirNode): string;
  begin
    Result := '';
    while (X <> nil) and (X <> Root) do
    begin
      if Result = '' then
        Result := X.Name
      else
        Result := X.Name + '\' + Result;
      X := X.Parent;
    end;
  end;

begin
  Result := '';
  if Root = nil then
    Exit;
  L := TStringList.Create;
  q := TList.Create;
  try
    try
      L.Add('#tFolderAudit snapshot 1');
      L.Add('root'#9 + Esc(Root.FullPath));
      L.Add('time'#9 + FormatDateTime('yyyy-mm-dd hh:nn:ss', When));
      L.Add('total'#9 + IntToStr(Root.TotalSize) + #9 + IntToStr(Root.TotalFiles) + #9 + IntToStr(Root.TotalDirs));
      // theo chiều rộng: cấp 1 trước, tới cấp SnapDepth
      for i := 0 to Root.DirCount - 1 do
        q.Add(Root.Dirs[i]);
      n := 0;
      i := 0;
      while (i < q.Count) and (n < SnapMaxDirs) do
      begin
        d := TDirNode(q[i]);
        Inc(i);
        rel := RelOf(d);
        L.Add('D'#9 + Esc(rel) + #9 + IntToStr(d.TotalSize) + #9 + IntToStr(d.TotalFiles));
        Inc(n);
        if d.Depth - Root.Depth < SnapDepth then
          AddChildren(q, d);
      end;
      for i := 0 to High(Units) do
        if not Units[i].Missing then
          L.Add('U'#9 + Esc(IfThen(Units[i].IsRest, '*rest*', Units[i].Name)) + #9 +
            IntToStr(IfThen(Units[i].IsRest, Units[i].Size, Units[i].Gross)) + #9 +
            IntToStr(Units[i].Files));
      dir := SnapshotDir(Root.FullPath);
      ForceDirectories(dir);
      Result := dir + FormatDateTime('yyyymmdd-hhnnss', When) + SnapExt;
      L.WriteBOM := False;
      L.SaveToFile(Result);
      // dọn bớt ảnh chụp cũ của chính tFolderAudit
      old := ListSnapshots(Root.FullPath);
      try
        for i := SnapKeep to old.Count - 1 do
          DeleteFile(old[i]);
      finally
        old.Free;
      end;
    except
      Result := '';
    end;
  finally
    q.Free;
    L.Free;
  end;
end;

{ ---------- TSnapshot ---------- }

constructor TSnapshot.Create;
begin
  DirNames := TStringList.Create;
  DirNames.CaseSensitive := False;
  UnitNames := TStringList.Create;
  UnitNames.CaseSensitive := False;
end;

destructor TSnapshot.Destroy;
begin
  DirNames.Free;
  UnitNames.Free;
  inherited Destroy;
end;

function TSnapshot.LoadFromFile(const FileName: string): Boolean;
var
  L: TStringList;
  i, n: Integer;
  a: TStringArray;
begin
  Result := False;
  if not FileExists(FileName) then
    Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(FileName);
    except
      Exit;
    end;
    if (L.Count = 0) or (Copy(L[0], 1, 21) <> '#tFolderAudit snapsho') then
      Exit;
    Time := SnapshotTime(FileName);
    for i := 1 to L.Count - 1 do
    begin
      a := L[i].Split([#9]);
      if Length(a) < 2 then
        Continue;
      if a[0] = 'root' then
        Root := a[1]
      else if (a[0] = 'total') and (Length(a) >= 4) then
      begin
        Size := StrToInt64Def(a[1], 0);
        Files := StrToInt64Def(a[2], 0);
        Dirs := StrToInt64Def(a[3], 0);
      end
      else if (a[0] = 'D') and (Length(a) >= 4) then
      begin
        n := DirNames.Count;
        DirNames.AddObject(a[1], TObject(PtrInt(n)));
        SetLength(DirSize, n + 1);
        SetLength(DirFiles, n + 1);
        DirSize[n] := StrToInt64Def(a[2], 0);
        DirFiles[n] := StrToInt64Def(a[3], 0);
      end
      else if (a[0] = 'U') and (Length(a) >= 3) then
      begin
        n := UnitNames.Count;
        UnitNames.Add(a[1]);
        SetLength(UnitSize, n + 1);
        UnitSize[n] := StrToInt64Def(a[2], 0);
      end;
    end;
    DirNames.Sorted := True;
    Result := True;
  finally
    L.Free;
  end;
end;

{ ---------- so sánh ---------- }

procedure UnitDeltas(var U: TUnitRowArray; Snap: TSnapshot);
var
  i, k: Integer;
  g: TUnitRowArray;
begin
  // ảnh chụp lưu dung lượng cả thư mục (Gross) → so sánh Gross, rồi trừ phần nhóm con nếu đang ở chế độ trừ
  for i := 0 to High(U) do
  begin
    U[i].HasDelta := False;
    U[i].Delta := 0;
    if U[i].IsRest then
      k := Snap.UnitNames.IndexOf('*rest*')
    else
      k := Snap.UnitNames.IndexOf(Esc(U[i].Name));
    if k >= 0 then
    begin
      U[i].Delta := IfThen(U[i].IsRest, U[i].Size, U[i].Gross) - Snap.UnitSize[k];
      U[i].HasDelta := True;
    end
    else if not U[i].Missing and not U[i].IsRest then
    begin
      // nhóm dữ liệu mới khai báo: lấy theo thư mục cùng tên trong ảnh chụp (nếu có)
      k := Snap.DirNames.IndexOf(Esc(U[i].Name));
      if k >= 0 then
      begin
        U[i].Delta := U[i].Gross - Snap.DirSize[PtrInt(Snap.DirNames.Objects[k])];
        U[i].HasDelta := True;
      end;
    end;
  end;
  // chế độ trừ nhóm con: thay đổi của nhóm cha = thay đổi cả thư mục − thay đổi của nhóm con
  g := Copy(U);
  for i := 0 to High(U) do
    if U[i].Net and (U[i].ParentDir <> nil) then
      for k := 0 to High(U) do
        if (U[k].Dir = U[i].ParentDir) and not U[k].Missing then
        begin
          if g[i].HasDelta then
            Dec(U[k].Delta, g[i].Delta)
          else
            U[k].HasDelta := False;
        end;
end;

function ApplyUnitDeltas(var U: TUnitRowArray; const PrevFile: string): Boolean;
var
  snap: TSnapshot;
begin
  Result := False;
  if PrevFile = '' then
    Exit;
  snap := TSnapshot.Create;
  try
    Result := snap.LoadFromFile(PrevFile);
    if Result then
      UnitDeltas(U, snap);
  finally
    snap.Free;
  end;
end;

function AttachCompare(R: TReport; Root: TDirNode; const PrevFile: string): Boolean;
var
  snap: TSnapshot;
  i, k, n: Integer;
  cur: TStringList;
  q: TList;
  d: TDirNode;
  rel: string;
  delta, minDelta: Int64;
  rows: TCompareRowArray;
  tmp: TCompareRow;

  function RelOf(X: TDirNode): string;
  begin
    Result := '';
    while (X <> nil) and (X <> Root) do
    begin
      if Result = '' then
        Result := X.Name
      else
        Result := X.Name + '\' + Result;
      X := X.Parent;
    end;
  end;

  procedure AddRow(const AName, APath: string; ABefore, AAfter: Int64; AStatus: TCmpStatus);
  begin
    SetLength(rows, Length(rows) + 1);
    rows[High(rows)].Name := AName;
    rows[High(rows)].Path := APath;
    rows[High(rows)].Before := ABefore;
    rows[High(rows)].After := AAfter;
    rows[High(rows)].Status := AStatus;
  end;

begin
  Result := False;
  R.CmpHas := False;
  if (PrevFile = '') or (Root = nil) then
    Exit;
  snap := TSnapshot.Create;
  cur := TStringList.Create;
  cur.CaseSensitive := False;
  cur.Sorted := True;
  q := TList.Create;
  try
    if not snap.LoadFromFile(PrevFile) then
      Exit;
    R.CmpHas := True;
    R.CmpFile := PrevFile;
    R.CmpTime := snap.Time;
    R.CmpSize := snap.Size;
    R.CmpFiles := snap.Files;
    R.CmpDirs := snap.Dirs;
    if R.ScopeOn then
    begin
      // phạm vi = các nhóm dữ liệu: lần trước cũng chỉ tính các nhóm dữ liệu ngoài cùng
      R.CmpSize := 0;
      R.CmpFiles := 0;
      R.CmpDirs := -1;    // ảnh chụp không lưu số thư mục từng nhánh
      for i := 0 to High(R.Units) do
        with R.Units[i] do
          if not (IsRest or Missing or Nested) and (Dir <> nil) then
          begin
            k := snap.DirNames.IndexOf(Esc(Name));
            if k >= 0 then
            begin
              n := PtrInt(snap.DirNames.Objects[k]);
              Inc(R.CmpSize, snap.DirSize[n]);
              if R.CmpFiles >= 0 then
                Inc(R.CmpFiles, snap.DirFiles[n]);
            end
            else
            begin
              R.CmpFiles := -1;
              k := snap.UnitNames.IndexOf(Esc(Name));
              if k >= 0 then
                Inc(R.CmpSize, snap.UnitSize[k]);
            end;
          end;
    end;
    UnitDeltas(R.Units, snap);
    if Length(R.UnitGroups) > 0 then
      R.UnitGroups := ComputeUnitGroups(R.Units, R.TotalSize);
    // thư mục tới cấp SnapDepth: hiện có
    rows := nil;
    for i := 0 to Root.DirCount - 1 do
      q.Add(Root.Dirs[i]);
    i := 0;
    while i < q.Count do
    begin
      d := TDirNode(q[i]);
      Inc(i);
      rel := RelOf(d);
      cur.Add(Esc(rel));
      k := snap.DirNames.IndexOf(Esc(rel));
      if k >= 0 then
      begin
        delta := d.TotalSize - snap.DirSize[PtrInt(snap.DirNames.Objects[k])];
        if delta <> 0 then
          AddRow(rel, d.FullPath, snap.DirSize[PtrInt(snap.DirNames.Objects[k])], d.TotalSize, csChanged);
      end
      else if snap.DirNames.Count > 0 then
        AddRow(rel, d.FullPath, 0, d.TotalSize, csNew);
      if d.Depth - Root.Depth < SnapDepth then
        AddChildren(q, d);
    end;
    // đã xoá
    for i := 0 to snap.DirNames.Count - 1 do
      if cur.IndexOf(snap.DirNames[i]) < 0 then
        AddRow(snap.DirNames[i], IncludeTrailingPathDelimiter(Root.FullPath) + snap.DirNames[i],
          snap.DirSize[PtrInt(snap.DirNames.Objects[i])], 0, csRemoved);
    // chỉ giữ thay đổi đáng kể, lớn nhất trước
    if R.ScopeOn then
    begin
      n := 0;
      for i := 0 to High(rows) do
        if R.InScope(rows[i].Path) then
        begin
          rows[n] := rows[i];
          rows[n].Name := R.RelPath(rows[i].Path);
          Inc(n);
        end;
      SetLength(rows, n);
    end;
    minDelta := Max(Int64(1024) * 1024, Max(R.TotalSize, R.CmpSize) div 1000);
    n := 0;
    for i := 0 to High(rows) do
      if Abs(rows[i].After - rows[i].Before) >= minDelta then
      begin
        rows[n] := rows[i];
        Inc(n);
      end;
    SetLength(rows, n);
    for i := 1 to n - 1 do
    begin
      tmp := rows[i];
      k := i - 1;
      while (k >= 0) and (Abs(rows[k].After - rows[k].Before) < Abs(tmp.After - tmp.Before)) do
      begin
        rows[k + 1] := rows[k];
        Dec(k);
      end;
      rows[k + 1] := tmp;
    end;
    if Length(rows) > 25 then
      SetLength(rows, 25);
    R.CmpRows := rows;
    Result := True;
  finally
    q.Free;
    cur.Free;
    snap.Free;
  end;
end;

end.
