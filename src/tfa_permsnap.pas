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


function Esc(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(S, #9, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]), #13, '',
    [rfReplaceAll]);
end;

{ khoá so sánh: qua Esc như lúc lưu để thư mục có ký tự TAB / xuống dòng vẫn khớp }
function RelKey(const Rel: string): string;
begin
  Result := LowerCase(StringReplace(Esc(Rel), '/', '\', [rfReplaceAll]));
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

type
  { danh sách khoá đã sắp xếp (tìm nhị phân) + giá trị theo chỉ số lưu ở Objects }
  TKeyVals = class
    Keys: TStringList;
    Vals: array of string;
    NVal: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure Put(const N, V: string);
    function Find(const N: string): Integer;
    function Val(i: Integer): string;
    function Get(const N: string): string;
  end;

constructor TKeyVals.Create;
begin
  inherited Create;
  Keys := TStringList.Create;
  Keys.Sorted := True;
  Keys.Duplicates := dupIgnore;
end;

destructor TKeyVals.Destroy;
begin
  Keys.Free;
  inherited Destroy;
end;

{ trùng khoá (VD "A" và "a" trên Linux/NAS phân biệt hoa thường nhưng khoá so sánh không phân biệt) thì giữ dòng đầu }
procedure TKeyVals.Put(const N, V: string);
var
  i: Integer;
begin
  if Keys.Find(N, i) then
    Exit;
  if NVal >= Length(Vals) then
    SetLength(Vals, NVal * 2 + 16);
  Vals[NVal] := V;
  Keys.AddObject(N, TObject(PtrInt(NVal)));
  Inc(NVal);
end;

function TKeyVals.Find(const N: string): Integer;
begin
  if not Keys.Find(N, Result) then
    Result := -1;
end;

function TKeyVals.Val(i: Integer): string;
begin
  Result := Vals[PtrInt(Keys.Objects[i])];
end;

function TKeyVals.Get(const N: string): string;
var
  i: Integer;
begin
  i := Find(N);
  if i < 0 then
    Result := ''
  else
    Result := Val(i);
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
  // giữ SnapKeep lần gần nhất
  old := ListSnapshots(M.Root, PermSnapExt);
  try
    for r := SnapKeep to old.Count - 1 do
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


function AttachPermCompare(M: TPermMatrix; const PrevFile: string): Boolean;
var
  L: TStringList;
  pf, pa, pc: TKeyVals;   // pf: rel → prot · pa: sid → "acc\tname" · pc: "sid\trel" → code
  a: TStringArray;
  i, r, f, k: Integer;
  key, oldc, newc, acc, nm: string;
  legacy: Boolean;
  curF, curA, par: TStringList;   // curF: khoá → chỉ số thư mục · par: thư mục có con trong ảnh chụp cũ
begin
  Result := False;
  M.Changes := nil;
  M.CmpHas := False;
  if (PrevFile = '') or not FileExists(PrevFile) then
    Exit;
  L := TStringList.Create;
  pf := TKeyVals.Create;
  pa := TKeyVals.Create;
  pc := TKeyVals.Create;
  curF := TStringList.Create;
  curA := TStringList.Create;
  par := TStringList.Create;
  try
    L.LoadFromFile(PrevFile);
    if (L.Count = 0) or (Copy(L[0], 1, 3) <> 'tps') then
      Exit;
    // ảnh chụp cũ ghi mã R / RW (trước khi đổi sang mã icacls): chỉ so cấp / thu hồi, không so đổi kiểu quyền
    legacy := Trim(Copy(L[0], 5, MaxInt)) = '1';
    curF.Sorted := True;
    curA.Sorted := True;
    par.Sorted := True;
    par.Duplicates := dupIgnore;
    for i := 0 to L.Count - 1 do
    begin
      a := L[i].Split([#9]);
      if Length(a) < 2 then
        Continue;
      case a[0] of
        'F': if Length(a) >= 3 then pf.Put(RelKey(a[1]), a[2]);
        'A': if Length(a) >= 4 then pa.Put(a[1], a[2] + #9 + a[3]);
        'C': if Length(a) >= 4 then pc.Put(a[1] + #9 + RelKey(a[2]), a[3]);
      end;
    end;
    // thư mục nào có con trực tiếp (lần đó đã mở nhánh) – dựng một lần
    for i := 0 to pf.Keys.Count - 1 do
      if pf.Keys[i] <> '' then
        par.Add(ParentKey(pf.Keys[i]));
    M.CmpHas := True;
    M.CmpTime := SnapshotTime(PrevFile);
    M.CmpFile := PrevFile;
    Result := True;
    // thư mục
    for f := 0 to High(M.Folders) do
    begin
      key := RelKey(M.Folders[f].Rel);
      k := curF.IndexOf(key);
      if k < 0 then
        curF.AddObject(key, TObject(PtrInt(f)))
      else
        curF.Objects[k] := TObject(PtrInt(f));
      k := pf.Find(key);
      if k < 0 then
      begin
        // chỉ báo "thư mục mới" khi lần trước đã xem tới cấp này (đổi độ sâu / nhánh riêng không tính là thay đổi)
        if (key <> '') and (pf.Find(ParentKey(key)) >= 0) and (par.IndexOf(ParentKey(key)) >= 0) then
          AddChange(M, pcNewFolder, '', '', M.FolderLabel(f), '', '');
      end
      else if (pf.Val(k) = '1') <> M.Folders[f].Protected then
      begin
        if M.Folders[f].Protected then
          AddChange(M, pcProtectOn, '', '', M.FolderLabel(f), '', '')
        else
          AddChange(M, pcProtectOff, '', '', M.FolderLabel(f), '', '');
      end;
    end;
    for i := 0 to pf.Keys.Count - 1 do
    begin
      key := pf.Keys[i];
      k := curF.IndexOf(ParentKey(key));
      if (curF.IndexOf(key) < 0) and (k >= 0) and not SkipHasDir(M.Opt.SkipDirs, key) then
      begin
        // thư mục cha lần này không mở nhánh (độ sâu nhỏ hơn) → không phải "không còn"
        f := PtrInt(curF.Objects[k]);
        if (M.Folders[f].HiddenCount > 0) and not HasChildInFolders(M, f) then
          Continue;
        AddChange(M, pcGoneFolder, '', '', key, '', '');
      end;
    end;
    // tài khoản & ô quyền
    for r := 0 to High(M.Rows) do
    begin
      curA.Add(M.Rows[r].Sid);
      acc := IfThen(M.Rows[r].Info.Account <> '', M.Rows[r].Info.Account, M.Rows[r].Sid);
      nm := M.RowName(M.Rows[r]);
      if pa.Find(M.Rows[r].Sid) < 0 then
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
        if pf.Find(RelKey(M.Folders[f].Rel)) < 0 then
          Continue;   // thư mục mới – đã báo ở trên
        newc := M.Rows[r].Cells[f].Code;
        oldc := pc.Get(M.Rows[r].Sid + #9 + RelKey(M.Folders[f].Rel));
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
    for i := 0 to pa.Keys.Count - 1 do
      if curA.IndexOf(pa.Keys[i]) < 0 then
      begin
        a := pa.Val(i).Split([#9]);
        if SkipHasUser(M.Opt.SkipUsers, pa.Keys[i], IfThen(Length(a) > 0, a[0], '')) then
          Continue;   // tài khoản đang đặt ngoài phạm vi kiểm tra – không phải "mất quyền"
        AddChange(M, pcGoneAccount, IfThen((Length(a) > 0) and (a[0] <> ''), a[0], pa.Keys[i]),
          IfThen(Length(a) > 1, a[1], ''), '', '', '');
      end;
  finally
    L.Free;
    pf.Free;
    pa.Free;
    pc.Free;
    curF.Free;
    curA.Free;
    par.Free;
  end;
end;

end.
