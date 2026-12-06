{ tFolderAudit – báo cáo kết hợp DUNG LƯỢNG × PHÂN QUYỀN (chỉ đọc quyền, không thay đổi gì).
  Đọc ma trận phân quyền tới độ sâu N (thêm các thư mục nhóm dữ liệu) rồi ghép với cây dung lượng đã quét:
    • mỗi thư mục: dung lượng, số tài khoản đọc được / ghi được, nhóm chung (Everyone…) có quyền gì, cấp trực tiếp cho người dùng,
      tắt kế thừa, số rủi ro;
    • mỗi nhóm dữ liệu (phòng ban): ai ghi được, ai đọc được;
    • "dữ liệu phơi nhiễm": bao nhiêu GB nhóm chung ghi / đọc được, bao nhiêu GB có cấp quyền trực tiếp cho người dùng.
  Dung lượng "riêng" của một thư mục trong bảng = dung lượng cả nhánh trừ các thư mục con cũng có trong bảng,
  nên cộng các phần riêng không bị trùng; thư mục sâu hơn độ sâu đã chọn được tính theo thư mục cha trong bảng
  (giả định cùng quyền – ghi rõ trên báo cáo). }
unit tfa_combo;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_perm;

type
  TComboRow = record
    Rel, Name, Path: string;
    Level: Integer;
    Found: Boolean;            // có trong cây dung lượng
    Size, Own, Files: Int64;   // Own = trừ các thư mục con có trong bảng
    Pct: Double;               // Size so với tổng
    Readers, Writers: Integer; // số tài khoản (đã mở nhóm) đọc được / ghi được – không tính nhóm chung
    Direct: Integer;           // tài khoản người dùng được cấp trực tiếp tại thư mục
    Broad: string;             // nhóm chung có quyền, VD "Everyone RX · Domain Users M"
    BroadR, BroadW: Boolean;
    Protected: Boolean;
    RiskHigh, RiskMed, RiskAll: Integer;
    Err: LongWord;
  end;

  TComboUnit = record
    Title, Rel: string;
    Found: Boolean;
    Size: Int64;               // điền từ bảng nhóm dữ liệu của báo cáo (theo chế độ trừ nhóm con)
    Pct: Double;
    Readers, Writers: Integer;
    WriterNames, ReaderNames: string;   // họ tên (tối đa vài người, "+N")
    Broad: string;
    BroadW: Boolean;
  end;

  TComboData = record
    Has: Boolean;
    Skipped: Boolean;          // bản xem trước: chưa đọc quyền (lập khi xuất)
    Err: string;
    Depth: Integer;
    Rows: array of TComboRow;
    Units: array of TComboUnit;
    Total: Int64;
    ExpBroadW, ExpBroadR, ExpDirect, ExpProtected: Int64;
    Accounts: Integer;
    RisksHigh, RisksTotal: Integer;
    ElapsedMs: Int64;
    ProfileName: string;
  end;

{ UnitRels / UnitTitles: thư mục nhóm dữ liệu (tương đối so với gốc) và tên hiển thị (có thể rỗng) }
function BuildCombo(Root: TDirNode; const RootPath: string; Depth: Integer; UnitRels, UnitTitles: TStrings;
  const Opt: TPermOptions): TComboData;
function ComboNamesShort(L: TStrings; MaxN: Integer): string;
{ ghép dung lượng (cả nhánh) từ cây đã quét vào tiêu đề thư mục của ma trận phân quyền – chỉ khi cùng thư mục gốc.
  Root = nil hoặc khác gốc → bỏ dung lượng (HasSize = False). Trả về True nếu đã ghép. }
function AttachPermSizes(M: TPermMatrix; Root: TDirNode; ScanTime: TDateTime): Boolean;

implementation

uses
  Math, StrUtils, tfa_permrisk, tfa_acl, tfa_i18n;

function FindNode(Root: TDirNode; const Rel: string): TDirNode;
var
  parts: TStringArray;
  i, k: Integer;
  n: TDirNode;
begin
  Result := Root;
  if Rel = '' then
    Exit;
  parts := StringReplace(Rel, '/', '\', [rfReplaceAll]).Split(['\']);
  n := Root;
  for i := 0 to High(parts) do
  begin
    if parts[i] = '' then
      Continue;
    Result := nil;
    for k := 0 to n.DirCount - 1 do
      if SameText(n.Dirs[k].Name, parts[i]) then
      begin
        Result := n.Dirs[k];
        Break;
      end;
    if Result = nil then
      Exit;
    n := Result;
  end;
end;

function ComboNamesShort(L: TStrings; MaxN: Integer): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to Min(L.Count, MaxN) - 1 do
    Result := Result + IfThen(Result <> '', ', ') + L[i];
  if L.Count > MaxN then
    Result := Result + Format(_(' và %d người khác'), [L.Count - MaxN]);
end;

function SameRootPath(const A, B: string): Boolean;
begin
  Result := SameText(ExcludeTrailingPathDelimiter(StringReplace(Trim(A), '/', PathDelim, [rfReplaceAll])),
    ExcludeTrailingPathDelimiter(StringReplace(Trim(B), '/', PathDelim, [rfReplaceAll])));
end;

function AttachPermSizes(M: TPermMatrix; Root: TDirNode; ScanTime: TDateTime): Boolean;
var
  f: Integer;
  node: TDirNode;
begin
  Result := False;
  if M = nil then
    Exit;
  M.HasSize := False;
  for f := 0 to High(M.Folders) do
  begin
    M.Folders[f].Size := -1;
    M.Folders[f].Files := -1;
  end;
  if (Root = nil) or not SameRootPath(M.Root, Root.FullPath) then
    Exit;
  for f := 0 to High(M.Folders) do
  begin
    node := FindNode(Root, M.Folders[f].Rel);
    if node <> nil then
    begin
      M.Folders[f].Size := node.TotalSize;
      M.Folders[f].Files := node.TotalFiles;
    end;
  end;
  M.HasSize := True;
  M.SizeTime := ScanTime;
  Result := True;
end;

{ có quyền ghi / xoá / đổi quyền (F, M, W, hoặc quyền đặc biệt có bit ghi) – theo mặt nạ quyền hiệu lực }
function IsWrite(const C: TPermCell): Boolean;
begin
  Result := (C.Mask and MASK_ANYWRITE) <> 0;
end;

function IsRead(const Code: string): Boolean; overload;
begin
  Result := (Code <> '') and (Code <> '✕');
end;

function BuildCombo(Root: TDirNode; const RootPath: string; Depth: Integer; UnitRels, UnitTitles: TStrings;
  const Opt: TPermOptions): TComboData;
var
  o: TPermOptions;
  m: TPermMatrix;
  i, r, f, k, p: Integer;
  node: TDirNode;
  nmR, nmW: TStringList;
  code, pre: string;
  parts: TStringArray;
  t0: QWord;
begin
  Result := Default(TComboData);
  Result.Depth := Max(2, Depth);   // ít nhất thư mục gốc + cấp 1
  t0 := GetTickCount64;
  o := Opt;
  o.Depth := Result.Depth;
  // các thư mục nhóm dữ liệu phải có trong ma trận: thêm độ sâu riêng cho từng nhánh
  // (nhánh cha của nhóm dữ liệu ở level k được mở tới level k+1; độ sâu riêng người dùng đặt trước vẫn được ưu tiên)
  if UnitRels <> nil then
    for i := 0 to UnitRels.Count - 1 do
      if (Trim(UnitRels[i]) <> '') and (Pos('*', UnitRels[i]) + Pos('?', UnitRels[i]) = 0) then
      begin
        parts := NormRel(UnitRels[i]).Split([PathDelim]);
        pre := '';
        for k := 0 to High(parts) - 1 do
        begin
          pre := pre + IfThen(pre <> '', PathDelim) + parts[k];
          if k + 3 > Result.Depth then
            o.DepthAt := o.DepthAt + IfThen(Trim(o.DepthAt) <> '', ';') + pre + '=' + IntToStr(k + 3);
        end;
      end;
  // cách hiển thị không áp dụng: báo cáo dung lượng cần đủ tài khoản / thư mục
  o.HiddenUsers := '';
  o.HiddenDirs := '';
  m := nil;
  try
    try
      m := BuildPermMatrix(RootPath, o, nil);
    except
      on E: Exception do
      begin
        Result.Err := E.Message;
        Exit;
      end;
    end;
    Result.Has := True;
    Result.Total := Root.TotalSize;
    Result.Accounts := 0;
    for r := 0 to High(m.Rows) do
      if m.Rows[r].Kind <> rkImplicit then
        Inc(Result.Accounts);
    Result.RisksTotal := Length(m.Risks);
    Result.RisksHigh := RiskCount(m, rlHigh);
    SetLength(Result.Rows, Length(m.Folders));
    for f := 0 to High(m.Folders) do
      with Result.Rows[f] do
      begin
        Rel := m.Folders[f].Rel;
        Name := m.Folders[f].Name;
        Path := m.Folders[f].Path;
        Level := m.Folders[f].Level;
        Protected := m.Folders[f].Protected;
        Err := m.Folders[f].Err;
        node := FindNode(Root, Rel);
        Found := node <> nil;
        if Found then
        begin
          Size := node.TotalSize;
          Files := node.TotalFiles;
          if Root.TotalSize > 0 then
            Pct := Size * 100.0 / Root.TotalSize;
        end;
        Own := Size;
        for r := 0 to High(m.Rows) do
        begin
          code := m.Rows[r].Cells[f].Code;
          if code = '' then
            Continue;
          if m.Rows[r].Kind = rkImplicit then
          begin
            if not IsRead(code) then
              Continue;
            Broad := Broad + IfThen(Broad <> '', ' · ') + m.RowName(m.Rows[r]) + ' ' + PermShowCode(m.Opt, code);
            BroadR := True;
            if IsWrite(m.Rows[r].Cells[f]) then
              BroadW := True;
            Continue;
          end;
          if IsRead(code) then
            Inc(Readers);
          if IsWrite(m.Rows[r].Cells[f]) then
            Inc(Writers);
          if m.Rows[r].Cells[f].Direct and (m.Rows[r].Kind <> rkGroup) then
            Inc(Direct);
        end;
        for k := 0 to High(m.Risks) do
          if SameText(m.Risks[k].Folder, Rel) or ((Rel = '') and SameText(m.Risks[k].Folder, m.FolderLabel(f))) then
          begin
            Inc(RiskAll);
            case m.Risks[k].Level of
              rlHigh: Inc(RiskHigh);
              rlMedium: Inc(RiskMed);
            end;
          end;
      end;
    // dung lượng riêng: trừ thư mục con có trong bảng
    for f := 0 to High(m.Folders) do
    begin
      p := m.Folders[f].Parent;
      if (p >= 0) and Result.Rows[f].Found then
        Dec(Result.Rows[p].Own, Result.Rows[f].Size);
    end;
    for f := 0 to High(Result.Rows) do
      with Result.Rows[f] do
      begin
        if Own < 0 then
          Own := 0;
        if BroadW then
          Inc(Result.ExpBroadW, Own);
        if BroadR then
          Inc(Result.ExpBroadR, Own);
        if Direct > 0 then
          Inc(Result.ExpDirect, Own);
        if Protected then
          Inc(Result.ExpProtected, Size);
      end;
    // nhóm dữ liệu
    if UnitRels <> nil then
    begin
      SetLength(Result.Units, UnitRels.Count);
      nmR := TStringList.Create;
      nmW := TStringList.Create;
      try
        for i := 0 to UnitRels.Count - 1 do
          with Result.Units[i] do
          begin
            Rel := NormRel(UnitRels[i]);
            if (UnitTitles <> nil) and (i < UnitTitles.Count) then
              Title := UnitTitles[i];
            if Title = '' then
              Title := Rel;
            f := -1;
            for k := 0 to High(m.Folders) do
              if SameText(m.Folders[k].Rel, Rel) then
              begin
                f := k;
                Break;
              end;
            Found := f >= 0;
            if not Found then
              Continue;
            Broad := Result.Rows[f].Broad;
            BroadW := Result.Rows[f].BroadW;
            nmR.Clear;
            nmW.Clear;
            for r := 0 to High(m.Rows) do
            begin
              if m.Rows[r].Kind = rkImplicit then
                Continue;
              code := m.Rows[r].Cells[f].Code;
              if IsWrite(m.Rows[r].Cells[f]) then
                nmW.Add(m.RowName(m.Rows[r]))
              else if IsRead(code) then
                nmR.Add(m.RowName(m.Rows[r]));
            end;
            Writers := nmW.Count;
            Readers := nmW.Count + nmR.Count;
            WriterNames := ComboNamesShort(nmW, 12);
            ReaderNames := ComboNamesShort(nmR, 12);
          end;
      finally
        nmR.Free;
        nmW.Free;
      end;
    end;
  finally
    m.Free;
  end;
  Result.ElapsedMs := GetTickCount64 - t0;
end;

end.
