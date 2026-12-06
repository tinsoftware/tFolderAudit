{ tFolderAudit – ảnh chụp quyền (permission snapshot) & so sánh giữa các lần kiểm tra phân quyền.
  Mỗi lần lập ma trận lưu một file nhỏ TRÊN MÁY NÀY: history\<thư mục>\yyyymmdd-hhnnss.tps (không gửi đi đâu).
  Nội dung: thư mục (đường dẫn tương đối, tắt kế thừa), tài khoản (SID, tên, họ tên), ô quyền (SID × thư mục → mã).
  So sánh: quyền mới cấp / bị thu hồi / đổi kiểu quyền, tài khoản mới / không còn, thư mục mới / mất, bật / tắt kế thừa. }
unit tfa_permsnap;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_perm;

const
  PermSnapExt = '.tps';

{ lưu ảnh chụp quyền của ma trận, trả về tên file ('' nếu lỗi) }
function SavePermSnapshot(M: TPermMatrix): string;
{ ảnh chụp quyền gần nhất trước lần kiểm tra này ('' nếu chưa có) }
function FindPrevPermSnapshot(M: TPermMatrix): string;
{ so sánh với ảnh chụp cũ: điền M.Changes, M.Rows[].IsNew, M.Rows[].Cells[].Change }
function AttachPermCompare(M: TPermMatrix; const PrevFile: string): Boolean;
function ChangeKindName(K: TPermChangeKind): string;
function ChangeCount(M: TPermMatrix; K: TPermChangeKind): Integer;
function ChangeSummary(M: TPermMatrix): string;

implementation

uses
  StrUtils, DateUtils, tfa_snapshot, tfa_fmt, tfa_i18n;

const
  KEEP = 60;

function Esc(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(S, #9, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]), #13, '',
    [rfReplaceAll]);
end;

function RelKey(const Rel: string): string;
begin
  Result := LowerCase(StringReplace(Rel, '/', '\', [rfReplaceAll]));
end;

function ParentKey(const Key: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := Length(Key) downto 1 do
    if Key[i] = '\' then
      Exit(Copy(Key, 1, i - 1));
end;

function HasChildInFolders(M: TPermMatrix; F: Integer): Boolean;
var
  i: Integer;
begin
  for i := 0 to High(M.Folders) do
    if M.Folders[i].Parent = F then
      Exit(True);
  Result := False;
end;

{ có thư mục nào trong danh sách là con trực tiếp của Key (tức lần đó đã mở nhánh Key) }
function HasChildIn(L: TStringList; const Key: string): Boolean;
var
  i: Integer;
begin
  for i := 0 to L.Count - 1 do
    if (L.Names[i] <> Key) and (ParentKey(L.Names[i]) = Key) then
      Exit(True);
  Result := False;
end;

function ChangeKindName(K: TPermChangeKind): string;
begin
  case K of
    pcGranted: Result := _('Mới cấp quyền');
    pcRevoked: Result := _('Bị thu hồi quyền');
    pcChanged: Result := _('Đổi kiểu quyền');
    pcNewAccount: Result := _('Tài khoản mới có quyền');
    pcGoneAccount: Result := _('Tài khoản không còn quyền');
    pcProtectOn: Result := _('Thư mục mới tắt kế thừa');
    pcProtectOff: Result := _('Thư mục bật lại kế thừa');
    pcNewFolder: Result := _('Thư mục mới');
  else
    Result := _('Thư mục không còn');
  end;
end;

function ChangeCount(M: TPermMatrix; K: TPermChangeKind): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(M.Changes) do
    if M.Changes[i].Kind = K then
      Inc(Result);
end;

function ChangeSummary(M: TPermMatrix): string;

  procedure Part(K: TPermChangeKind; const Lbl: string);
  var
    n: Integer;
  begin
    n := ChangeCount(M, K);
    if n > 0 then
      Result := Result + IfThen(Result <> '', ' · ') + IntToStr(n) + ' ' + Lbl;
  end;

begin
  Result := '';
  if not M.CmpHas then
    Exit;
  Part(pcNewAccount, _('tài khoản mới'));
  Part(pcGoneAccount, _('tài khoản không còn'));
  Part(pcGranted, _('quyền mới cấp'));
  Part(pcRevoked, _('quyền bị thu hồi'));
  Part(pcChanged, _('đổi kiểu quyền'));
  Part(pcProtectOn, _('thư mục mới tắt kế thừa'));
  Part(pcProtectOff, _('thư mục bật lại kế thừa'));
  Part(pcNewFolder, _('thư mục mới'));
  Part(pcGoneFolder, _('thư mục không còn'));
  if Result = '' then
    Result := _('không có thay đổi');
end;

function SavePermSnapshot(M: TPermMatrix): string;
var
  L, old: TStringList;
  dir: string;
  r, f: Integer;
begin
  Result := '';
  dir := SnapshotDir(M.Root);
  L := TStringList.Create;
  try
    L.Add('tps'#9'2');   // 2 = mã quyền icacls (1 = mã cũ R / RW)
    L.Add('root'#9 + Esc(M.Root));
    L.Add('time'#9 + FormatDateTime('yyyy-mm-dd hh:nn:ss', M.StartTime));
    L.Add('depth'#9 + IntToStr(M.Opt.Depth));
    for f := 0 to High(M.Folders) do
      L.Add('F'#9 + Esc(M.Folders[f].Rel) + #9 + IfThen(M.Folders[f].Protected, '1', '0'));
    for r := 0 to High(M.Rows) do
    begin
      L.Add('A'#9 + M.Rows[r].Sid + #9 + Esc(M.Rows[r].Info.Account) + #9 + Esc(M.RowName(M.Rows[r])));
      for f := 0 to High(M.Folders) do
        if M.Rows[r].Cells[f].Code <> '' then
          L.Add('C'#9 + M.Rows[r].Sid + #9 + Esc(M.Folders[f].Rel) + #9 + M.Rows[r].Cells[f].Code + #9 +
            IntToStr(M.Rows[r].Cells[f].Level));
    end;
    try
      ForceDirectories(dir);
      Result := dir + FormatDateTime('yyyymmdd-hhnnss', M.StartTime) + PermSnapExt;
      L.SaveToFile(Result);
    except
      Result := '';
    end;
  finally
    L.Free;
  end;
  // giữ KEEP lần gần nhất
  old := ListSnapshots(M.Root, PermSnapExt);
  try
    for r := KEEP to old.Count - 1 do
      DeleteFile(old[r]);
  finally
    old.Free;
  end;
end;

function FindPrevPermSnapshot(M: TPermMatrix): string;
begin
  Result := FindPrevSnapshot(M.Root, M.StartTime, PermSnapExt);
end;

procedure AddChange(M: TPermMatrix; K: TPermChangeKind; const Acc, Name, Folder, OldC, NewC: string);
var
  n: Integer;
begin
  n := Length(M.Changes);
  SetLength(M.Changes, n + 1);
  M.Changes[n].Kind := K;
  M.Changes[n].Account := Acc;
  M.Changes[n].Name := Name;
  M.Changes[n].Folder := Folder;
  M.Changes[n].OldCode := OldC;
  M.Changes[n].NewCode := NewC;
end;

{ Thêm "tên #1 giá trị" vào danh sách đã sắp xếp; trùng tên (VD "A" và "a" trên Linux/NAS phân biệt hoa thường
  nhưng khoá so sánh không phân biệt) thì giữ dòng đầu – gán .Values trên danh sách đã sắp xếp sẽ lỗi. }
procedure PutVal(L: TStringList; const N, V: string);
begin
  if L.IndexOfName(N) < 0 then
    L.Add(N + L.NameValueSeparator + V);
end;

function AttachPermCompare(M: TPermMatrix; const PrevFile: string): Boolean;
var
  L, pf, pa, pc: TStringList;   // pf: rel → prot · pa: sid → "acc\tname" · pc: "sid\trel" → code
  a: TStringArray;
  i, r, f, k: Integer;
  key, oldc, newc, acc, nm: string;
  legacy: Boolean;
  curF, curA: TStringList;
begin
  Result := False;
  M.Changes := nil;
  M.CmpHas := False;
  if (PrevFile = '') or not FileExists(PrevFile) then
    Exit;
  L := TStringList.Create;
  pf := TStringList.Create;
  pa := TStringList.Create;
  pc := TStringList.Create;
  curF := TStringList.Create;
  curA := TStringList.Create;
  try
    L.LoadFromFile(PrevFile);
    if (L.Count = 0) or (Copy(L[0], 1, 3) <> 'tps') then
      Exit;
    // ảnh chụp cũ ghi mã R / RW (trước khi đổi sang mã icacls): chỉ so cấp / thu hồi, không so đổi kiểu quyền
    legacy := Trim(Copy(L[0], 5, MaxInt)) = '1';
    // tên thư mục có thể chứa "=" → dùng ký tự #1 làm dấu tách tên / giá trị
    pf.NameValueSeparator := #1;
    pa.NameValueSeparator := #1;
    pc.NameValueSeparator := #1;
    pf.Sorted := True;
    pa.Sorted := True;
    pc.Sorted := True;
    curF.Sorted := True;
    curA.Sorted := True;
    for i := 0 to L.Count - 1 do
    begin
      a := L[i].Split([#9]);
      if Length(a) < 2 then
        Continue;
      case a[0] of
        'F': if Length(a) >= 3 then PutVal(pf, RelKey(a[1]), a[2]);
        'A': if Length(a) >= 4 then PutVal(pa, a[1], a[2] + #9 + a[3]);
        'C': if Length(a) >= 4 then PutVal(pc, a[1] + #9 + RelKey(a[2]), a[3]);
      end;
    end;
    M.CmpHas := True;
    M.CmpTime := SnapshotTime(PrevFile);
    M.CmpFile := PrevFile;
    Result := True;
    // thư mục
    for f := 0 to High(M.Folders) do
    begin
      key := RelKey(M.Folders[f].Rel);
      curF.Add(key);
      k := pf.IndexOfName(key);
      if k < 0 then
      begin
        // chỉ báo "thư mục mới" khi lần trước đã xem tới cấp này (đổi độ sâu / nhánh riêng không tính là thay đổi)
        if (key <> '') and (pf.IndexOfName(ParentKey(key)) >= 0) and HasChildIn(pf, ParentKey(key)) then
          AddChange(M, pcNewFolder, '', '', M.FolderLabel(f), '', '');
      end
      else if (pf.ValueFromIndex[k] = '1') <> M.Folders[f].Protected then
      begin
        if M.Folders[f].Protected then
          AddChange(M, pcProtectOn, '', '', M.FolderLabel(f), '', '')
        else
          AddChange(M, pcProtectOff, '', '', M.FolderLabel(f), '', '');
      end;
    end;
    for i := 0 to pf.Count - 1 do
      if (curF.IndexOf(pf.Names[i]) < 0) and (curF.IndexOf(ParentKey(pf.Names[i])) >= 0) and
        not SkipHasDir(M.Opt.SkipDirs, pf.Names[i]) then
      begin
        // thư mục cha lần này không mở nhánh (độ sâu nhỏ hơn) → không phải "không còn"
        f := -1;
        for k := 0 to High(M.Folders) do
          if RelKey(M.Folders[k].Rel) = ParentKey(pf.Names[i]) then
            f := k;
        if (f >= 0) and (M.Folders[f].HiddenCount > 0) and not HasChildInFolders(M, f) then
          Continue;
        AddChange(M, pcGoneFolder, '', '', pf.Names[i], '', '');
      end;
    // tài khoản & ô quyền
    for r := 0 to High(M.Rows) do
    begin
      curA.Add(M.Rows[r].Sid);
      acc := IfThen(M.Rows[r].Info.Account <> '', M.Rows[r].Info.Account, M.Rows[r].Sid);
      nm := M.RowName(M.Rows[r]);
      if pa.IndexOfName(M.Rows[r].Sid) < 0 then
      begin
        M.Rows[r].IsNew := True;
        k := 0;
        for f := 0 to High(M.Folders) do
          if M.Rows[r].Cells[f].Code <> '' then
          begin
            M.Rows[r].Cells[f].Change := 1;
            Inc(k);
          end;
        AddChange(M, pcNewAccount, acc, nm, '', '', IntToStr(k) + _(' thư mục'));
        Continue;
      end;
      for f := 0 to High(M.Folders) do
      begin
        if pf.IndexOfName(RelKey(M.Folders[f].Rel)) < 0 then
          Continue;   // thư mục mới – đã báo ở trên
        newc := M.Rows[r].Cells[f].Code;
        oldc := pc.Values[M.Rows[r].Sid + #9 + RelKey(M.Folders[f].Rel)];
        if oldc = newc then
          Continue;
        if oldc = '' then
        begin
          M.Rows[r].Cells[f].Change := 1;
          AddChange(M, pcGranted, acc, nm, M.FolderLabel(f), '', newc);
        end
        else if newc = '' then
          AddChange(M, pcRevoked, acc, nm, M.FolderLabel(f), oldc, '')
        else if legacy then
          Continue
        else
        begin
          M.Rows[r].Cells[f].Change := 2;
          M.Rows[r].Cells[f].OldCode := oldc;
          AddChange(M, pcChanged, acc, nm, M.FolderLabel(f), oldc, newc);
        end;
      end;
    end;
    for i := 0 to pa.Count - 1 do
      if curA.IndexOf(pa.Names[i]) < 0 then
      begin
        a := pa.ValueFromIndex[i].Split([#9]);
        if SkipHasUser(M.Opt.SkipUsers, pa.Names[i], IfThen(Length(a) > 0, a[0], '')) then
          Continue;   // tài khoản đang đặt ngoài phạm vi kiểm tra – không phải "mất quyền"
        AddChange(M, pcGoneAccount, IfThen((Length(a) > 0) and (a[0] <> ''), a[0], pa.Names[i]),
          IfThen(Length(a) > 1, a[1], ''), '', '', '');
      end;
  finally
    L.Free;
    pf.Free;
    pa.Free;
    pc.Free;
    curF.Free;
    curA.Free;
  end;
end;

end.
