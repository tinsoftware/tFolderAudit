{ tFolderAudit – Công cụ › So sánh thư mục: so A với B (VD bản gốc với bản sao lưu / bản chép sang máy chủ mới)
  hoặc so một thư mục với danh mục SHA-256 đã xuất trước đó (kiểm tra theo danh mục).
  Chỉ ĐỌC: không chép, không xoá, không sửa gì ở cả hai bên.
  - Miễn phí: khớp theo tên (không phân biệt hoa thường trên Windows), so dung lượng + ngày sửa (lệch ≤ 2 giây coi như bằng).
  - Pro: so nội dung từng byte (file cùng dung lượng), so quyền NTFS tường minh của các thư mục khớp nhau.
  - Danh mục: khớp / đã sửa / thiếu / mới; có bật "nội dung" thì đọc lại SHA-256 từng file. }
unit tfa_cmpdir;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_manifest;

type
  { csElsewhere: file của A có ở B nhưng ở đường dẫn khác (tìm theo nội dung – tuỳ chọn Anywhere) }
  TCmpStatus = (csSame, csChanged, csOnlyA, csOnlyB, csError, csElsewhere);
  TCmpDiff = (cdSize, cdTime, cdContent, cdAcl);
  TCmpDiffs = set of TCmpDiff;

  TCmpRow = record
    Rel: string;           // đường dẫn tương đối (thư mục gốc = '.')
    IsDir: Boolean;
    Status: TCmpStatus;
    Diffs: TCmpDiffs;
    SizeA, SizeB: Int64;   // thư mục chỉ có một bên: dung lượng cả nhánh
    TimeA, TimeB: TDateTime;
    Files: Int64;          // thư mục chỉ có một bên: số file trong nhánh
    Note: string;          // chi tiết khác quyền / lỗi đọc
    AltRel: string;        // csElsewhere: đường dẫn tương đối của bản trùng nội dung ở B
  end;
  TCmpRowArray = array of TCmpRow;

  TCmpOptions = record
    Content: Boolean;      // Pro: so nội dung (A↔B: từng byte; danh mục: SHA-256)
    Acl: Boolean;          // Pro: so quyền NTFS tường minh của thư mục
    ListSame: Boolean;     // liệt kê cả file giống nhau
    TimeTolSec: Integer;   // sai lệch giờ cho phép (mặc định 2 giây – FAT / NAS)
    Anywhere: Boolean;     // Pro: file chỉ có ở A / khác nhau → tìm bản trùng nội dung ở bất kỳ đâu trong B (bao hàm Content)
  end;

  { file của A đã xác minh có bản trùng nội dung ở B (dùng cho "Xoá ở A các file đã có ở B") }
  TCmpVerified = record
    RelA, RelB: string;
    Size: Int64;
  end;

  { Stage: chữ mô tả bước; Done/Total: số byte (bước so nội dung) hoặc 0 }
  TCmpProgress = procedure(const Stage: string; Done, Total: Int64; var Cancel: Boolean) of object;

  TCmpResult = class
  public
    Rows: TCmpRowArray;
    Count: Integer;
    RootA, RootB: string;     // B: đường dẫn file danh mục khi ManifestMode
    ManifestMode: Boolean;
    Opt: TCmpOptions;
    When: TDateTime;
    ElapsedMs: Int64;
    Cancelled: Boolean;
    // số file theo trạng thái (thư mục chỉ có một bên: tính mọi file trong nhánh)
    NSame, NChanged, NOnlyA, NOnlyB, NError: Int64;
    BytesChanged, BytesOnlyA, BytesOnlyB: Int64;
    NDirAcl: Int64;           // số thư mục khác quyền
    ContentChecked: Int64;    // số file đã so nội dung
    NElsewhere, BytesElsewhere: Int64;   // có ở B nhưng chỗ khác
    Verified: array of TCmpVerified;     // chỉ khi so nội dung: file A ↔ bản trùng từng byte ở B
    VerCount: Integer;
    VerBytes: Int64;
    procedure Add(const R: TCmpRow);
    procedure AddVerified(const RelA, RelB: string; Size: Int64);
    function Identical: Boolean;
  end;

function DefaultCmpOptions: TCmpOptions;
{ so hai cây đã quét }
function CompareTrees(A, B: TDirNode; const Opt: TCmpOptions; Progress: TCmpProgress = nil): TCmpResult;
{ so cây đã quét với danh mục (đường dẫn trong danh mục tương đối với gốc A) }
function CompareWithManifest(A: TDirNode; M: TManifest; const ManifestFile: string; const Opt: TCmpOptions;
  Progress: TCmpProgress = nil): TCmpResult;
{ hai file có cùng nội dung? (đọc từng khối, dừng ở chỗ khác đầu tiên); Err = không đọc được }
function SameContent(const PathA, PathB: string; out Err: Boolean; Cancel: PBoolean = nil;
  Progress: TCmpProgress = nil; BaseDone: Int64 = 0; Total: Int64 = 0): Boolean;

function CmpStatusName(S: TCmpStatus; ManifestMode: Boolean): string;
function CmpDiffText(const R: TCmpRow; ManifestMode: Boolean = False): string;
function CmpSideName(Side: Integer; ManifestMode: Boolean): string;   // 0 = A, 1 = B
{ kết luận "A đã lưu đủ ở B chưa" (rỗng khi so với danh mục); Ok = đủ }
function CmpVerdict(R: TCmpResult; out Ok: Boolean): string;

procedure WriteCmpCsv(R: TCmpResult; const FileName: string; Sep: Char = ';');
procedure WriteCmpHtml(R: TCmpResult; const FileName: string; MaxRows: Integer = 20000);

implementation

uses
  Math, StrUtils, DateUtils, tfa_acl, tfa_perm, tfa_dup, tfa_fmt, tfa_brand, tfa_html, tfa_i18n, tfa_sys;

const
  CHUNK = 1024 * 1024;

function DefaultCmpOptions: TCmpOptions;
begin
  Result := Default(TCmpOptions);
  Result.TimeTolSec := 2;
end;

{ ---------- TCmpResult ---------- }

procedure TCmpResult.Add(const R: TCmpRow);
begin
  if Count = Length(Rows) then
    SetLength(Rows, Max(256, Count * 2));
  Rows[Count] := R;
  Inc(Count);
end;

procedure TCmpResult.AddVerified(const RelA, RelB: string; Size: Int64);
begin
  if VerCount = Length(Verified) then
    SetLength(Verified, Max(256, VerCount * 2));
  Verified[VerCount].RelA := RelA;
  Verified[VerCount].RelB := RelB;
  Verified[VerCount].Size := Size;
  Inc(VerCount);
  Inc(VerBytes, Size);
end;

function TCmpResult.Identical: Boolean;
begin
  Result := (NChanged = 0) and (NOnlyA = 0) and (NOnlyB = 0) and (NError = 0) and (NDirAcl = 0) and (NElsewhere = 0) and
    not Cancelled;
end;

{ ---------- tiện ích ---------- }

function JoinRel(const Base, Name: string): string;
begin
  if (Base = '') or (Base = '.') then
    Result := Name
  else
    Result := Base + PathDelim + Name;
end;

function NewList: TStringList;
begin
  Result := TStringList.Create;
  {$IFDEF WINDOWS}
  Result.CaseSensitive := False;
  {$ELSE}
  Result.CaseSensitive := True;
  {$ENDIF}
  Result.Sorted := True;
  Result.Duplicates := dupAccept;
end;

function TimesEqual(A, B: TDateTime; TolSec: Integer): Boolean;
begin
  if (A = 0) or (B = 0) then
    Exit(True);   // không có giờ để so (VD danh mục dạng sha256sum)
  Result := Abs(A - B) * SecsPerDay <= Max(0, TolSec) + 0.001;
end;

function ReadBlock(H: THandle; var Buf; N: Integer): Integer;
var
  got, k: Integer;
  p: PByte;
begin
  got := 0;
  p := @Buf;
  while got < N do
  begin
    k := FileRead(H, p[got], N - got);
    if k <= 0 then
      Break;
    Inc(got, k);
  end;
  Result := got;
end;

function SameContent(const PathA, PathB: string; out Err: Boolean; Cancel: PBoolean; Progress: TCmpProgress;
  BaseDone, Total: Int64): Boolean;
var
  ha, hb: THandle;
  ida, idb: string;
  ba, bb: array of Byte;
  na, nb, bs: Integer;
  done: Int64;
  stop: Boolean;
  lastTick: QWord;
begin
  Result := False;
  Err := True;
  if not OpenForRead(PathA, ha, ida) then
    Exit;
  try
    if not OpenForRead(PathB, hb, idb) then
      Exit;
    try
      if (ida <> '') and (ida = idb) then
      begin
        Err := False;
        Exit(True);   // cùng một file (liên kết cứng / cùng đường dẫn)
      end;
      // bộ đệm vừa đủ cỡ file (≤ 1 MB): hàng trăm nghìn file nhỏ không phải cấp phát + xoá trắng 2 MB mỗi file
      bs := FileSeek(ha, Int64(0), fsFromEnd);
      if (bs < 0) or (FileSeek(ha, Int64(0), fsFromBeginning) <> 0) then
        Exit;
      bs := Min(Int64(CHUNK), bs + 1);
      SetLength(ba, bs);
      SetLength(bb, bs);
      done := 0;
      lastTick := GetTickCount64;
      repeat
        if (Cancel <> nil) and Cancel^ then
          Exit;
        na := ReadBlock(ha, ba[0], bs);
        nb := ReadBlock(hb, bb[0], bs);
        if (na < 0) or (nb < 0) then
          Exit;
        if na <> nb then
        begin
          Err := False;
          Exit(False);
        end;
        if (na > 0) and not CompareMem(@ba[0], @bb[0], na) then
        begin
          Err := False;
          Exit(False);
        end;
        Inc(done, na);
        if Assigned(Progress) and (GetTickCount64 - lastTick >= 200) then
        begin
          lastTick := GetTickCount64;
          stop := False;
          Progress(PathA, BaseDone + done, Total, stop);
          if stop and (Cancel <> nil) then
            Cancel^ := True;
        end;
      until na < bs;
      Err := False;
      Result := True;
    finally
      CloseFile_(hb);
    end;
  finally
    CloseFile_(ha);
  end;
end;

{ chữ ký quyền tường minh (không tính quyền kế thừa) + trạng thái chặn kế thừa }
function AclSig(const Path: string; out Ok: Boolean; Explicit: TStringList): Boolean;
var
  e: TAclEntryArray;
  owner: string;
  prot: Boolean;
  err: LongWord;
  i: Integer;
begin
  Explicit.Clear;
  Ok := ReadAcl(Path, e, owner, prot, err);
  Result := prot;
  if not Ok then
    Exit;
  for i := 0 to High(e) do
    if (e[i].Flags and $10) = 0 then
      Explicit.Add(e[i].Sid + '|' + IfThen(e[i].Allow, '+', '-') + '|' + IntToHex(e[i].Mask, 8) + '|' +
        IntToHex(e[i].Flags and $0F, 2));
end;

function AceText(const Sig, Server: string): string;
var
  p: TStringArray;
  info: TPrincipalInfo;
  nm: string;
begin
  p := Sig.Split('|');
  if Length(p) < 3 then
    Exit(Sig);
  info := ResolveSid(p[0], Server);
  if info.Resolved then
    nm := IfThen(info.Account <> '', info.Account, info.Name)
  else
    nm := p[0];
  Result := nm + ' ' + IfThen(p[1] = '-', _('Từ chối') + ' ', '') + MaskName(StrToIntDef('$' + p[2], 0));
end;

{ so quyền thư mục A và B; trả về mô tả khác biệt ('' = giống) }
function AclDiff(const PathA, PathB: string; out Err: Boolean): string;
var
  la, lb: TStringList;
  okA, okB, pa, pb: Boolean;
  i, j: Integer;
  onlyA, onlyB: string;
begin
  Result := '';
  Err := False;
  la := TStringList.Create;
  lb := TStringList.Create;
  try
    la.Sorted := True;
    lb.Sorted := True;
    la.Duplicates := dupIgnore;
    lb.Duplicates := dupIgnore;
    pa := AclSig(PathA, okA, la);
    pb := AclSig(PathB, okB, lb);
    if not (okA and okB) then
    begin
      Err := True;
      Exit(_('không đọc được quyền'));
    end;
    onlyA := '';
    onlyB := '';
    for i := 0 to la.Count - 1 do
      if not lb.Find(la[i], j) then
        onlyA := onlyA + IfThen(onlyA <> '', ', ', '') + AceText(la[i], ServerOfPath(PathA));
    for i := 0 to lb.Count - 1 do
      if not la.Find(lb[i], j) then
        onlyB := onlyB + IfThen(onlyB <> '', ', ', '') + AceText(lb[i], ServerOfPath(PathB));
    if pa <> pb then
      Result := IfThen(pa, _('A chặn kế thừa, B không'), _('B chặn kế thừa, A không'));
    if onlyA <> '' then
      Result := Result + IfThen(Result <> '', ' · ', '') + _('chỉ A có: ') + onlyA;
    if onlyB <> '' then
      Result := Result + IfThen(Result <> '', ' · ', '') + _('chỉ B có: ') + onlyB;
  finally
    la.Free;
    lb.Free;
  end;
end;

{ trạng thái → thứ tự hiển thị: khác nhau, chỉ A, chỉ B, lỗi, giống }
function StatusRank(S: TCmpStatus): Integer;
begin
  case S of
    csChanged: Result := 0;
    csOnlyA: Result := 1;
    csOnlyB: Result := 2;
    csError: Result := 3;
    csElsewhere: Result := 4;
  else
    Result := 5;
  end;
end;

function RowLess(const X, Y: TCmpRow): Boolean;
var
  c: Integer;
begin
  c := StatusRank(X.Status) - StatusRank(Y.Status);
  if c = 0 then
  begin
    {$IFDEF WINDOWS}
    c := CompareText(X.Rel, Y.Rel);
    {$ELSE}
    c := CompareStr(X.Rel, Y.Rel);
    {$ENDIF}
  end;
  Result := c < 0;
end;

procedure SortRows(R: TCmpResult);

  procedure Q(L, H: Integer);
  var
    i, j: Integer;
    p, t: TCmpRow;
  begin
    repeat
      i := L;
      j := H;
      p := R.Rows[(L + H) div 2];
      repeat
        while RowLess(R.Rows[i], p) do Inc(i);
        while RowLess(p, R.Rows[j]) do Dec(j);
        if i <= j then
        begin
          t := R.Rows[i];
          R.Rows[i] := R.Rows[j];
          R.Rows[j] := t;
          Inc(i);
          Dec(j);
        end;
      until i > j;
      if L < j then
        Q(L, j);
      L := i;
    until i >= H;
  end;

begin
  if R.Count > 1 then
    Q(0, R.Count - 1);
end;

{ đếm file theo trạng thái (file đã so); bỏ dòng giống nhau nếu không cần liệt kê; sắp xếp }
procedure FinishCounts(R: TCmpResult; Cancelled: Boolean);
var
  i: Integer;
begin
  for i := 0 to R.Count - 1 do
    with R.Rows[i] do
      if not IsDir then
        case Status of
          csSame: Inc(R.NSame);
          csChanged:
            begin
              Inc(R.NChanged);
              Inc(R.BytesChanged, Max(SizeA, SizeB));
            end;
          csError: Inc(R.NError);
          csElsewhere:
            begin
              Inc(R.NElsewhere);
              Inc(R.BytesElsewhere, SizeA);
            end;
        end;
  SetLength(R.Verified, R.VerCount);
  if not R.Opt.ListSame then
  begin
    i := 0;
    while i < R.Count do
      if R.Rows[i].Status = csSame then
      begin
        R.Rows[i] := R.Rows[R.Count - 1];
        Dec(R.Count);
      end
      else
        Inc(i);
  end;
  SetLength(R.Rows, R.Count);
  SortRows(R);
  R.Cancelled := Cancelled;
end;

{ ---------- so hai cây ---------- }

function CompareTrees(A, B: TDirNode; const Opt: TCmpOptions; Progress: TCmpProgress): TCmpResult;
var
  t0, lastTick: QWord;
  cancel: Boolean;
  total, done: Int64;
  i: Integer;
  err, same: Boolean;
  pa, pb: string;

  procedure Tick(const Stage: string);
  begin
    if Assigned(Progress) and (GetTickCount64 - lastTick >= 200) then
    begin
      lastTick := GetTickCount64;
      Progress(Stage, 0, 0, cancel);
    end;
  end;

  function Row(const Rel: string; IsDir: Boolean; St: TCmpStatus): TCmpRow;
  begin
    Result := Default(TCmpRow);
    Result.Rel := Rel;
    Result.IsDir := IsDir;
    Result.Status := St;
  end;

  { tìm ở bất kỳ đâu trong B: thư mục chỉ có ở A tách thành từng file để tìm bản trùng }
  procedure ExpandOnlyA(D: TDirNode; const Rel: string);
  var
    j: Integer;
    r: TCmpRow;
  begin
    if dfDenied in D.Flags then
    begin
      r := Row(IfThen(Rel = '', '.', Rel), True, csError);
      r.Note := _('A: không đọc được thư mục');
      Inc(Result.NError);
      Result.Add(r);
    end;
    for j := 0 to D.FileCount - 1 do
      if not D.Files[j].Deleted then
      begin
        r := Row(JoinRel(Rel, D.Files[j].Name), False, csOnlyA);
        r.SizeA := D.Files[j].Size;
        r.TimeA := D.Files[j].MTime;
        r.Files := 1;
        Inc(Result.NOnlyA);
        Inc(Result.BytesOnlyA, r.SizeA);
        Result.Add(r);
      end;
    for j := 0 to D.DirCount - 1 do
      ExpandOnlyA(D.Dirs[j], JoinRel(Rel, D.Dirs[j].Name));
  end;

  { thư mục chỉ có ở A mà có nhánh không đọc được → dòng lỗi (kết luận không được báo ĐÃ ĐỦ) }
  procedure DeniedInA(D: TDirNode; const Rel: string);
  var
    j: Integer;
    r: TCmpRow;
  begin
    if dfDenied in D.Flags then
    begin
      r := Row(IfThen(Rel = '', '.', Rel), True, csError);
      r.Note := _('A: không đọc được thư mục');
      Inc(Result.NError);
      Result.Add(r);
    end;
    for j := 0 to D.DirCount - 1 do
      DeniedInA(D.Dirs[j], JoinRel(Rel, D.Dirs[j].Name));
  end;

  procedure OneSideDir(D: TDirNode; const Rel: string; SideA: Boolean);
  var
    r: TCmpRow;
  begin
    if SideA and Opt.Anywhere then
    begin
      ExpandOnlyA(D, Rel);
      Exit;
    end;
    if SideA then
      DeniedInA(D, Rel);
    if SideA then
      r := Row(Rel, True, csOnlyA)
    else
      r := Row(Rel, True, csOnlyB);
    r.Files := D.TotalFiles;
    if SideA then
    begin
      r.SizeA := D.TotalSize;
      r.TimeA := D.MTime;
      Inc(Result.NOnlyA, D.TotalFiles);
      Inc(Result.BytesOnlyA, D.TotalSize);
    end
    else
    begin
      r.SizeB := D.TotalSize;
      r.TimeB := D.MTime;
      Inc(Result.NOnlyB, D.TotalFiles);
      Inc(Result.BytesOnlyB, D.TotalSize);
    end;
    Result.Add(r);
  end;

  procedure Walk(DA, DB: TDirNode; const Rel: string);
  var
    lb: TStringList;
    used: array of Boolean;
    j, k, n: Integer;
    r: TCmpRow;
    f: TFileItem;
    note: string;
    aerr: Boolean;
  begin
    if cancel then
      Exit;
    Tick(JoinRel(Result.RootA, Rel));
    // quyền thư mục
    if Opt.Acl then
    begin
      note := AclDiff(DA.FullPath, DB.FullPath, aerr);
      if note <> '' then
      begin
        r := Row(IfThen(Rel = '', '.', Rel), True, csChanged);
        if aerr then
        begin
          r.Status := csError;
          Inc(Result.NError);
        end
        else
        begin
          r.Diffs := [cdAcl];
          Inc(Result.NDirAcl);
        end;
        r.Note := note;
        r.TimeA := DA.MTime;
        r.TimeB := DB.MTime;
        Result.Add(r);
      end;
    end;
    if (dfDenied in DA.Flags) or (dfDenied in DB.Flags) then
    begin
      r := Row(IfThen(Rel = '', '.', Rel), True, csError);
      r.Note := IfThen(dfDenied in DA.Flags, _('A: không đọc được thư mục'), _('B: không đọc được thư mục'));
      Inc(Result.NError);
      Result.Add(r);
    end;
    // file
    lb := NewList;
    try
      for j := 0 to DB.FileCount - 1 do
        if not DB.Files[j].Deleted then
          lb.AddObject(DB.Files[j].Name, TObject(PtrInt(j)));
      SetLength(used, DB.FileCount);
      for j := 0 to DA.FileCount - 1 do
      begin
        f := DA.Files[j];
        if f.Deleted then
          Continue;
        if lb.Find(f.Name, n) then
        begin
          k := PtrInt(lb.Objects[n]);
          used[k] := True;
          r := Row(JoinRel(Rel, f.Name), False, csSame);
          r.SizeA := f.Size;
          r.SizeB := DB.Files[k].Size;
          r.TimeA := f.MTime;
          r.TimeB := DB.Files[k].MTime;
          if r.SizeA <> r.SizeB then
            Include(r.Diffs, cdSize);
          if not TimesEqual(r.TimeA, r.TimeB, Opt.TimeTolSec) then
            Include(r.Diffs, cdTime);
          if r.Diffs <> [] then
            r.Status := csChanged;
          // so nội dung để sau (cần tổng số byte cho tiến độ); giữ cả dòng giống nhau
          Result.Add(r);
        end
        else
        begin
          r := Row(JoinRel(Rel, f.Name), False, csOnlyA);
          r.SizeA := f.Size;
          r.TimeA := f.MTime;
          r.Files := 1;
          Inc(Result.NOnlyA);
          Inc(Result.BytesOnlyA, f.Size);
          Result.Add(r);
        end;
      end;
      for j := 0 to DB.FileCount - 1 do
        if not DB.Files[j].Deleted and not used[j] then
        begin
          r := Row(JoinRel(Rel, DB.Files[j].Name), False, csOnlyB);
          r.SizeB := DB.Files[j].Size;
          r.TimeB := DB.Files[j].MTime;
          r.Files := 1;
          Inc(Result.NOnlyB);
          Inc(Result.BytesOnlyB, DB.Files[j].Size);
          Result.Add(r);
        end;
    finally
      lb.Free;
    end;
    // thư mục con
    lb := NewList;
    try
      for j := 0 to DB.DirCount - 1 do
        lb.AddObject(DB.Dirs[j].Name, TObject(PtrInt(j)));
      SetLength(used, DB.DirCount);
      for j := 0 to High(used) do
        used[j] := False;
      for j := 0 to DA.DirCount - 1 do
      begin
        if cancel then
          Exit;
        if lb.Find(DA.Dirs[j].Name, n) then
        begin
          k := PtrInt(lb.Objects[n]);
          used[k] := True;
          Walk(DA.Dirs[j], DB.Dirs[k], JoinRel(Rel, DA.Dirs[j].Name));
        end
        else
          OneSideDir(DA.Dirs[j], JoinRel(Rel, DA.Dirs[j].Name), True);
      end;
      for j := 0 to DB.DirCount - 1 do
        if not used[j] then
          OneSideDir(DB.Dirs[j], JoinRel(Rel, DB.Dirs[j].Name), False);
    finally
      lb.Free;
    end;
  end;

  { file chỉ có ở A / khác nhau → tìm bản trùng từng byte ở bất kỳ đâu trong B (cùng dung lượng trước, rồi so nội dung) }
  procedure FindElsewhere;
  var
    bn: array of TDirNode;
    bi: array of Integer;
    bsz: array of Int64;
    bh: array of QWord;          // mã băm nội dung file B – mỗi file chỉ đọc một lần
    bst: array of ShortInt;      // 0 chưa băm · 1 đã băm · -1 lỗi đọc
    ha: QWord;
    haSt: ShortInt;
    ident, idA: string;
    nb, lo, hi, mid, c, k, zi: Integer;
    zl: TStringList;             // tên các file rỗng của B → chỉ số (file rỗng ghép theo tên)
    tot, dn: Int64;
    fp, pb2, rootB: string;

    procedure Collect(D: TDirNode);
    var
      j: Integer;
    begin
      for j := 0 to D.FileCount - 1 do
        if not D.Files[j].Deleted then
        begin
          if nb = Length(bn) then
          begin
            SetLength(bn, Max(1024, nb * 2));
            SetLength(bi, Length(bn));
            SetLength(bsz, Length(bn));
          end;
          bn[nb] := D;
          bi[nb] := j;
          bsz[nb] := D.Files[j].Size;
          Inc(nb);
        end;
      for j := 0 to D.DirCount - 1 do
        Collect(D.Dirs[j]);
    end;

    procedure SortBySize(L, H: Integer);
    var
      x, y: Integer;
      p, ts: Int64;
      tn: TDirNode;
      ti: Integer;
    begin
      repeat
        x := L;
        y := H;
        p := bsz[(L + H) div 2];
        repeat
          while bsz[x] < p do Inc(x);
          while bsz[y] > p do Dec(y);
          if x <= y then
          begin
            ts := bsz[x]; bsz[x] := bsz[y]; bsz[y] := ts;
            tn := bn[x]; bn[x] := bn[y]; bn[y] := tn;
            ti := bi[x]; bi[x] := bi[y]; bi[y] := ti;
            Inc(x);
            Dec(y);
          end;
        until x > y;
        if L < y then
          SortBySize(L, y);
        L := x;
      until x >= H;
    end;

  begin
    nb := 0;
    Collect(B);
    if nb = 0 then
      Exit;
    SortBySize(0, nb - 1);
    SetLength(bh, nb);
    SetLength(bst, nb);
    rootB := IncludeTrailingPathDelimiter(Result.RootB);
    zl := NewList;
    try
    for c := 0 to nb - 1 do
      if bsz[c] = 0 then
        zl.AddObject(bn[c].Files[bi[c]].Name, TObject(PtrInt(c)))
      else
        Break;   // đã sắp theo dung lượng – file rỗng đứng đầu
    tot := 0;
    for k := 0 to Result.Count - 1 do
      with Result.Rows[k] do
        if not IsDir and (Status in [csOnlyA, csChanged]) and not (cdAcl in Diffs) then
          Inc(tot, SizeA);
    dn := 0;
    for k := 0 to Result.Count - 1 do
    begin
      if cancel then
        Break;
      with Result.Rows[k] do
      begin
        if IsDir or not (Status in [csOnlyA, csChanged]) or (cdAcl in Diffs) then
          Continue;
        pa := IncludeTrailingPathDelimiter(Result.RootA) + Rel;
        // file rỗng: tra theo tên (không duyệt hết mọi file rỗng của B)
        if SizeA = 0 then
        begin
          idA := '';
          if zl.Find(ExtractFileName(pa), zi) then
            while (zi < zl.Count) and
              {$IFDEF WINDOWS}SameText(zl[zi], ExtractFileName(pa)){$ELSE}(zl[zi] = ExtractFileName(pa)){$ENDIF} do
            begin
              c := PtrInt(zl.Objects[zi]);
              Inc(zi);
              pb2 := IncludeTrailingPathDelimiter(bn[c].FullPath) + bn[c].Files[bi[c]].Name;
              {$IFDEF WINDOWS}
              if SameText(pb2, rootB + Rel) or SameText(pb2, pa) then
              {$ELSE}
              if (pb2 = rootB + Rel) or (pb2 = pa) then
              {$ENDIF}
                Continue;
              if idA = '' then
                idA := FileIdentity(pa) + '#';   // '#': đã đọc (kể cả khi không có mã)
              if (idA <> '#') and (idA = FileIdentity(pb2) + '#') then
                Continue;
              fp := Copy(pb2, Length(rootB) + 1, MaxInt);
              if Status = csOnlyA then
                Dec(Result.NOnlyA);
              Status := csElsewhere;
              Diffs := [];
              AltRel := fp;
              SizeB := 0;
              TimeB := bn[c].Files[bi[c]].MTime;
              Inc(Result.ContentChecked);
              Result.AddVerified(Rel, fp, 0);
              Break;
            end;
          Continue;
        end;
        // tìm nhị phân vị trí đầu tiên có cùng dung lượng
        lo := 0;
        hi := nb;
        while lo < hi do
        begin
          mid := (lo + hi) div 2;
          if bsz[mid] < SizeA then
            lo := mid + 1
          else
            hi := mid;
        end;
        c := lo;
        haSt := 0;
        while (c < nb) and (bsz[c] = SizeA) and not cancel do
        begin
          pb2 := IncludeTrailingPathDelimiter(bn[c].FullPath) + bn[c].Files[bi[c]].Name;
          Inc(c);
          // bỏ chính đường dẫn cùng tên (đã biết là khác) và chính file A (hai thư mục lồng nhau)
          {$IFDEF WINDOWS}
          if SameText(pb2, rootB + Rel) or SameText(pb2, pa) then
          {$ELSE}
          if (pb2 = rootB + Rel) or (pb2 = pa) then
          {$ENDIF}
            Continue;
          if SizeA > 0 then
          begin
            // so mã băm trước (A băm một lần, mỗi file B băm một lần cho cả lần so) – trùng mã mới so từng byte
            if haSt = 0 then
              haSt := IfThen(HashWholeFile(pa, ha, idA, @cancel), 1, -1);
            if haSt < 0 then
              Break;
            if bst[c - 1] = 0 then
              if HashWholeFile(pb2, bh[c - 1], ident, @cancel) then
                bst[c - 1] := 1
              else
                bst[c - 1] := -1;
            if (bst[c - 1] < 0) or (bh[c - 1] <> ha) then
              Continue;
            // cùng MỘT file thật (hard link, đường dẫn khác tới cùng chỗ) – không tính là "đã lưu ở B"
            if (idA <> '') and (FileIdentity(pb2) = idA) then
              Continue;
            same := SameContent(pa, pb2, err, @cancel, Progress, dn, tot);
          end
          else
          begin
            // file rỗng (.gitkeep, cờ đánh dấu…): chỉ tính khi cùng tên – không ghép với file rỗng bất kỳ
            {$IFDEF WINDOWS}
            same := SameText(ExtractFileName(pb2), ExtractFileName(pa));
            {$ELSE}
            same := ExtractFileName(pb2) = ExtractFileName(pa);
            {$ENDIF}
            if same and (FileIdentity(pa) <> '') and (FileIdentity(pa) = FileIdentity(pb2)) then
              same := False;
            err := False;
          end;
          if cancel then
            Break;
          if err or not same then
            Continue;
          fp := Copy(pb2, Length(rootB) + 1, MaxInt);
          if Status = csOnlyA then
          begin
            Dec(Result.NOnlyA);
            Dec(Result.BytesOnlyA, SizeA);
          end;
          Status := csElsewhere;
          Diffs := [];
          AltRel := fp;
          SizeB := bn[c - 1].Files[bi[c - 1]].Size;
          TimeB := bn[c - 1].Files[bi[c - 1]].MTime;
          Inc(Result.ContentChecked);
          Result.AddVerified(Rel, fp, SizeA);
          Break;
        end;
        Inc(dn, SizeA);
        if Assigned(Progress) then
          Progress(pa, dn, tot, cancel);
      end;
    end;
    finally
      zl.Free;
    end;
  end;

begin
  Result := TCmpResult.Create;
  Result.Opt := Opt;
  Result.When := Now;
  t0 := GetTickCount64;
  lastTick := 0;
  cancel := False;
  if (A = nil) or (B = nil) then
    Exit;
  Result.RootA := A.FullPath;
  Result.RootB := B.FullPath;
  Walk(A, B, '');
  // so nội dung các file cùng dung lượng (tìm ở bất kỳ đâu trong B luôn so nội dung)
  if (Opt.Content or Opt.Anywhere) and not cancel then
  begin
    total := 0;
    for i := 0 to Result.Count - 1 do
      with Result.Rows[i] do
        if not IsDir and ((Status = csSame) or ((Status = csChanged) and (Diffs = [cdTime]))) then
          Inc(total, SizeA);
    done := 0;
    for i := 0 to Result.Count - 1 do
    begin
      if cancel then
        Break;
      with Result.Rows[i] do
        // so cả file cùng dung lượng chỉ khác ngày sửa (bản chép không giữ ngày sửa) – nội dung là căn cứ
        if not IsDir and ((Status = csSame) or ((Status = csChanged) and (Diffs = [cdTime]))) then
        begin
          pa := IncludeTrailingPathDelimiter(Result.RootA) + Rel;
          pb := IncludeTrailingPathDelimiter(Result.RootB) + Rel;
          same := SameContent(pa, pb, err, @cancel, Progress, done, total);
          if cancel then
            Break;
          if err then
          begin
            Status := csError;
            Note := _('không đọc được nội dung');
          end
          else
          begin
            Inc(Result.ContentChecked);
            if not same then
            begin
              Status := csChanged;
              Include(Diffs, cdContent);
            end
            else
            begin
              if Diffs = [cdTime] then
              begin
                Status := csSame;
                Diffs := [];
                Note := _('cùng nội dung – chỉ khác ngày sửa');
              end;
              Result.AddVerified(Rel, Rel, SizeA);
            end;
          end;
          Inc(done, SizeA);
          if Assigned(Progress) then
            Progress(pa, done, total, cancel);
        end;
    end;
  end;
  if Opt.Anywhere and not cancel then
    FindElsewhere;
  FinishCounts(Result, cancel);
  Result.ElapsedMs := GetTickCount64 - t0;
end;

{ ---------- so với danh mục ---------- }

function CompareWithManifest(A: TDirNode; M: TManifest; const ManifestFile: string; const Opt: TCmpOptions;
  Progress: TCmpProgress): TCmpResult;
var
  t0, lastTick: QWord;
  cancel: Boolean;
  seen: array of Boolean;
  hashes: array of string;
  total, done: Int64;
  i: Integer;
  h, pa, base: string;
  r: TCmpRow;
  own: array of string;

  function IsOwnFile(const P: string): Boolean;
  var
    k: Integer;
  begin
    Result := False;
    for k := 0 to High(own) do
      if SameFileName(P, own[k]) then
        Exit(True);
  end;

  procedure Walk(D: TDirNode; const Rel: string);
  var
    j, k: Integer;
    rr: TCmpRow;
    f: TFileItem;
  begin
    if cancel then
      Exit;
    if Assigned(Progress) and (GetTickCount64 - lastTick >= 200) then
    begin
      lastTick := GetTickCount64;
      Progress(D.FullPath, 0, 0, cancel);
    end;
    if dfDenied in D.Flags then
    begin
      rr := Default(TCmpRow);
      rr.Rel := IfThen(Rel = '', '.', Rel);
      rr.IsDir := True;
      rr.Status := csError;
      rr.Note := _('không đọc được thư mục');
      Inc(Result.NError);
      Result.Add(rr);
    end;
    for j := 0 to D.FileCount - 1 do
    begin
      f := D.Files[j];
      if f.Deleted then
        Continue;
      if IsOwnFile(IncludeTrailingPathDelimiter(D.FullPath) + f.Name) then
        Continue;   // chính file danh mục nằm trong thư mục kiểm tra
      rr := Default(TCmpRow);
      rr.Rel := JoinRel(Rel, f.Name);
      rr.SizeA := f.Size;
      rr.TimeA := f.MTime;
      k := M.IndexOf(rr.Rel);
      if k < 0 then
      begin
        rr.Status := csOnlyA;
        rr.Files := 1;
        Inc(Result.NOnlyA);
        Inc(Result.BytesOnlyA, f.Size);
        Result.Add(rr);
        Continue;
      end;
      seen[k] := True;
      rr.SizeB := M.Entries[k].Size;
      rr.TimeB := M.Entries[k].MTime;
      if (rr.SizeB >= 0) and (rr.SizeA <> rr.SizeB) then
        Include(rr.Diffs, cdSize);
      if not TimesEqual(rr.TimeA, rr.TimeB, Opt.TimeTolSec) then
        Include(rr.Diffs, cdTime);
      if rr.Diffs <> [] then
        rr.Status := csChanged
      else
        rr.Status := csSame;
      Result.Add(rr);
      if Length(hashes) < Result.Count then
        SetLength(hashes, Length(Result.Rows));
      hashes[Result.Count - 1] := M.Entries[k].Hash;
    end;
    for j := 0 to D.DirCount - 1 do
      Walk(D.Dirs[j], JoinRel(Rel, D.Dirs[j].Name));
  end;

begin
  Result := TCmpResult.Create;
  Result.Opt := Opt;
  Result.Opt.Acl := False;
  Result.ManifestMode := True;
  Result.When := Now;
  Result.RootB := ManifestFile;
  t0 := GetTickCount64;
  lastTick := 0;
  cancel := False;
  if (A = nil) or (M = nil) then
    Exit;
  Result.RootA := A.FullPath;
  // file danh mục và file đi kèm (<tên>_sha256.csv ↔ <tên>.sha256)
  base := ExpandFileName(ManifestFile);
  if AnsiEndsText('_sha256.csv', base) then
    base := Copy(base, 1, Length(base) - Length('_sha256.csv'))
  else
    base := ChangeFileExt(base, '');
  own := [ExpandFileName(ManifestFile), base + '_sha256.csv', base + '.sha256'];
  M.Sort;
  SetLength(seen, M.Count);
  hashes := nil;
  Walk(A, '');
  SetLength(hashes, Length(Result.Rows));
  // file trong danh mục nhưng không còn trên đĩa
  if not cancel then
    for i := 0 to M.Count - 1 do
      if not seen[i] then
      begin
        r := Default(TCmpRow);
        r.Rel := M.Entries[i].Rel;
        r.Status := csOnlyB;
        r.SizeB := M.Entries[i].Size;
        r.TimeB := M.Entries[i].MTime;
        r.Files := 1;
        Inc(Result.NOnlyB);
        Inc(Result.BytesOnlyB, Max(0, r.SizeB));
        Result.Add(r);
      end;
  // đọc lại SHA-256 (cả file đã khác giờ sửa – nội dung có thể vẫn giữ nguyên)
  if Opt.Content and not cancel then
  begin
    total := 0;
    for i := 0 to Result.Count - 1 do
      with Result.Rows[i] do
        if not IsDir and (Status in [csSame, csChanged]) and not (cdSize in Diffs) and (i < Length(hashes)) and
          (hashes[i] <> '') then
          Inc(total, SizeA);
    done := 0;
    for i := 0 to Result.Count - 1 do
    begin
      if cancel then
        Break;
      with Result.Rows[i] do
        if not IsDir and (Status in [csSame, csChanged]) and not (cdSize in Diffs) and (i < Length(hashes)) and
          (hashes[i] <> '') then
        begin
          pa := IncludeTrailingPathDelimiter(Result.RootA) + Rel;
          h := HashFileSha256(pa, @cancel, nil, done, total);
          if cancel then
            Break;
          if h = '' then
          begin
            Status := csError;
            Note := _('không đọc được nội dung');
          end
          else
          begin
            Inc(Result.ContentChecked);
            if not SameText(h, hashes[i]) then
            begin
              Include(Diffs, cdContent);
              Status := csChanged;
            end
            else if Diffs = [cdTime] then
            begin
              // chỉ khác giờ sửa, nội dung y nguyên → coi như khớp
              Diffs := [];
              Status := csSame;
            end;
          end;
          Inc(done, SizeA);
          if Assigned(Progress) then
            Progress(pa, done, total, cancel);
        end;
    end;
  end;
  FinishCounts(Result, cancel);
  Result.ElapsedMs := GetTickCount64 - t0;
end;

{ ---------- chữ ---------- }

function CmpSideName(Side: Integer; ManifestMode: Boolean): string;
begin
  if Side = 0 then
    Result := IfThen(ManifestMode, _('Thư mục'), 'A')
  else
    Result := IfThen(ManifestMode, _('Danh mục'), 'B');
end;

function CmpVerdict(R: TCmpResult; out Ok: Boolean): string;
var
  bad, tot: Int64;
  parts: string;

  procedure Part(N: Int64; const Fmt: string);
  begin
    if N <= 0 then
      Exit;
    if parts <> '' then
      parts := parts + ' · ';
    parts := parts + Format(Fmt, [FmtInt(N)]);
  end;

begin
  Ok := False;
  Result := '';
  if (R = nil) or R.ManifestMode then
    Exit;
  if R.Cancelled then
    Exit(_('Chưa so xong – chưa kết luận được A đã lưu đủ ở B chưa.'));
  bad := R.NOnlyA + R.NChanged + R.NError;
  tot := R.NSame + R.NElsewhere + R.NOnlyA + R.NChanged;
  if bad = 0 then
  begin
    Ok := True;
    if tot = 0 then
      Exit(_('A không có file nào.'));
    Result := Format(_('ĐÃ ĐỦ – %s file của A đều có ở B'), [FmtInt(tot)]);
    if R.NElsewhere > 0 then
      Result := Result + Format(_(' (%s file ở chỗ khác trong B)'), [FmtInt(R.NElsewhere)]);
    if R.Opt.Content or R.Opt.Anywhere then
      Result := Result + _(', khớp nội dung từng byte.')
    else
      Result := Result + _(' – mới khớp tên, dung lượng, ngày sửa: bật "So nội dung" để chắc chắn trước khi xoá A.');
  end
  else
  begin
    parts := '';
    Part(R.NOnlyA, _('%s file chỉ có ở A'));
    Part(R.NChanged, _('%s file khác nhau'));
    Part(R.NError, _('%s lỗi đọc'));
    Result := _('CHƯA ĐỦ – ') + parts + _(' – chép phần thiếu / kiểm tra trước khi xoá A.');
    if not R.Opt.Anywhere and (R.NOnlyA > 0) then
      Result := Result + ' ' + _('Nếu ở B đã sắp xếp lại thư mục, bật "Tìm ở bất kỳ đâu trong B".');
  end;
end;

function CmpStatusName(S: TCmpStatus; ManifestMode: Boolean): string;
begin
  if ManifestMode then
    case S of
      csSame: Result := _('Khớp');
      csChanged: Result := _('Đã sửa');
      csOnlyA: Result := _('Mới');
      csOnlyB: Result := _('Thiếu');
    else
      Result := _('Lỗi đọc');
    end
  else
    case S of
      csSame: Result := _('Giống nhau');
      csChanged: Result := _('Khác nhau');
      csOnlyA: Result := _('Chỉ có ở A');
      csOnlyB: Result := _('Chỉ có ở B');
      csElsewhere: Result := _('Có ở B (chỗ khác)');
    else
      Result := _('Lỗi đọc');
    end;
end;

function CmpDiffText(const R: TCmpRow; ManifestMode: Boolean): string;

  procedure Add(const S: string);
  begin
    if Result <> '' then
      Result := Result + ' · ';
    Result := Result + S;
  end;

begin
  Result := '';
  if cdSize in R.Diffs then
    Add(_('dung lượng') + ' ' + FmtSizeDelta(R.SizeA - R.SizeB));
  if cdTime in R.Diffs then
  begin
    if ManifestMode then
    begin
      if R.TimeA > R.TimeB then
        Add(_('sửa sau khi lập danh mục'))
      else
        Add(_('ngày sửa cũ hơn danh mục'));
    end
    else if R.TimeA > R.TimeB then
      Add(_('A mới hơn'))
    else
      Add(_('B mới hơn'));
  end;
  if cdContent in R.Diffs then
    Add(_('nội dung khác'));
  if cdAcl in R.Diffs then
    Add(_('quyền khác'));
  if R.AltRel <> '' then
    Add(Format(_('ở B: %s'), [R.AltRel]));
  if R.Note <> '' then
    Add(R.Note);
  if R.IsDir and (R.Status in [csOnlyA, csOnlyB]) then
    Add(Format(_('thư mục · %s file'), [FmtInt(R.Files)]));
end;

{ ---------- xuất ---------- }

procedure WriteCmpCsv(R: TCmpResult; const FileName: string; Sep: Char);
var
  h: TStringList;
  i: Integer;

  function T(D: TDateTime): string;
  begin
    if D = 0 then
      Result := ''
    else
      Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', D);
  end;

  function Sz(V: Int64; Has: Boolean): string;
  begin
    if Has then
      Result := IntToStr(V)
    else
      Result := '';
  end;

begin
  h := TStringList.Create;
  try
    h.Add(_('Trạng thái') + Sep + _('Loại') + Sep + _('Đường dẫn (tương đối)') + Sep +
      CmpSideName(0, R.ManifestMode) + ' ' + _('dung lượng (byte)') + Sep + CmpSideName(1, R.ManifestMode) + ' ' +
      _('dung lượng (byte)') + Sep + CmpSideName(0, R.ManifestMode) + ' ' + _('sửa lần cuối') + Sep +
      CmpSideName(1, R.ManifestMode) + ' ' + _('sửa lần cuối') + Sep + _('Khác biệt'));
    for i := 0 to R.Count - 1 do
      with R.Rows[i] do
        h.Add(CsvField(CmpStatusName(Status, R.ManifestMode), Sep) + Sep + IfThen(IsDir, _('Thư mục'), 'File') + Sep +
          CsvField(Rel, Sep) + Sep + Sz(SizeA, Status <> csOnlyB) + Sep + Sz(SizeB, Status <> csOnlyA) + Sep +
          T(TimeA) + Sep + T(TimeB) + Sep + CsvField(CmpDiffText(R.Rows[i], R.ManifestMode), Sep));
    h.WriteBOM := True;
    h.TextLineBreakStyle := tlbsCRLF;
    h.SaveToFile(FileName, TEncoding.UTF8);
  finally
    h.Free;
  end;
end;

procedure WriteCmpHtml(R: TCmpResult; const FileName: string; MaxRows: Integer);
var
  h: TStringList;
  i, n: Integer;
  s, cls, vd: string;
  vok: Boolean;

  procedure A(const S: string);
  begin
    h.Add(S);
  end;

  function Kpi(const V, L, Cls: string): string;
  begin
    Result := '<div class="kpi"><div class="v ' + Cls + '">' + V + '</div><div class="l">' + L + '</div></div>';
  end;

  function OptText: string;
  begin
    Result := IfThen(R.ManifestMode, _('dung lượng + ngày sửa'), _('tên + dung lượng + ngày sửa'));
    if R.Opt.Content then
      Result := Result + IfThen(R.ManifestMode, _(' + SHA-256'), _(' + nội dung từng byte'));
    if R.Opt.Acl then
      Result := Result + _(' + quyền NTFS');
    if R.Opt.Anywhere then
      Result := Result + _(' + tìm ở bất kỳ đâu trong B');
  end;

begin
  h := TStringList.Create;
  try
    A('<!doctype html>');
    A('<html lang="' + CurLang + '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
    A('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
    A('<title>' + IfThen(R.ManifestMode, _('Kiểm tra theo danh mục'), _('So sánh thư mục')) + ' – ' +
      HtmlEsc(R.RootA) + '</title>');
    A('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
    A('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
    A('<style>' + ReportCss +
      '.st{display:inline-block;font-size:11px;padding:0 6px;border-radius:8px;white-space:nowrap}' +
      '.s0{background:#D1FAE5;color:#065F46}.s1{background:#FEF3C7;color:#92400E}.s2{background:#DBEAFE;color:#1E40AF}' +
      '.s3{background:#FCE7F3;color:#9D174D}.s4{background:#FEE2E2;color:#B91C1C}.s5{background:#CCFBF1;color:#115E59}.ok{color:#15803D}.dn{color:#DC2626}' +
      '.warn{background:#FFFBEB;border-color:#FCD34D}</style></head><body><div class="page">');
    A('<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
      '</span></div><div class="tg">' + _(AppTagline) + '</div></div></header>');
    A('<h1>' + IfThen(R.ManifestMode, _('Kiểm tra theo danh mục SHA-256'), _('So sánh thư mục')) + '</h1>');
    s := '<div class="meta"><span>' + CmpSideName(0, R.ManifestMode) + ': <b>' + HtmlEsc(R.RootA) + '</b></span>' +
      '<span>' + CmpSideName(1, R.ManifestMode) + ': <b>' + HtmlEsc(R.RootB) + '</b></span>' +
      _('<span>Máy: <b>') + HtmlEsc(MachineName) + '</b></span>' +
      _('<span>Thời điểm: <b>') + FmtDate(R.When) + '</b></span>' +
      _('<span>Thời gian: <b>') + FmtDuration(R.ElapsedMs) + '</b></span>' +
      _('<span>So theo: <b>') + HtmlEsc(OptText) + '</b></span></div>';
    A(s);
    if R.Cancelled then
      A(_('<section class="card warn"><b>Kết quả chưa đầy đủ</b> – đã dừng giữa chừng.</section>'));
    // kết luận "A đã lưu đủ ở B chưa" – biên bản đối chiếu trước khi xoá bản gốc
    vd := CmpVerdict(R, vok);
    if vd <> '' then
      A('<section class="card' + IfThen(vok, '', ' warn') + '"><b class="' + IfThen(vok, 'ok', 'dn') + '">' + HtmlEsc(vd) +
        '</b></section>');
    if R.Identical then
      A('<section class="card"><b class="ok">' + IfThen(R.ManifestMode, _('Thư mục khớp hoàn toàn với danh mục.'),
        _('Hai thư mục giống nhau.')) + '</b> ' + Format(_('%s file đã so.'), [FmtInt(R.NSame)]) + '</section>');
    A('<div class="kpis">' +
      Kpi(FmtInt(R.NSame), CmpStatusName(csSame, R.ManifestMode), 'ok') +
      Kpi(FmtInt(R.NChanged), CmpStatusName(csChanged, R.ManifestMode) + ' · ' + FmtSize(R.BytesChanged), IfThen(R.NChanged > 0, 'dn', '')) +
      Kpi(FmtInt(R.NOnlyA), CmpStatusName(csOnlyA, R.ManifestMode) + ' · ' + FmtSize(R.BytesOnlyA), '') +
      Kpi(FmtInt(R.NOnlyB), CmpStatusName(csOnlyB, R.ManifestMode) + ' · ' + FmtSize(R.BytesOnlyB), IfThen(R.ManifestMode and (R.NOnlyB > 0), 'dn', '')) +
      IfThen(R.Opt.Anywhere, Kpi(FmtInt(R.NElsewhere), CmpStatusName(csElsewhere, False) + ' · ' + FmtSize(R.BytesElsewhere), 'ok'), '') +
      IfThen(R.Opt.Acl, Kpi(FmtInt(R.NDirAcl), _('Thư mục khác quyền'), IfThen(R.NDirAcl > 0, 'dn', '')), '') +
      IfThen(R.NError > 0, Kpi(FmtInt(R.NError), _('Lỗi đọc'), 'dn'), '') + '</div>');
    A('<section class="card"><h2>' + _('Chi tiết') + '</h2>');
    if R.Count = 0 then
      A('<p>' + _('Không có khác biệt.') + '</p>')
    else
    begin
      n := Min(R.Count, MaxRows);
      if n < R.Count then
        A('<p class="note">' + Format(_('Hiện %s / %s dòng đầu – xem đủ trong file CSV.'), [FmtInt(n), FmtInt(R.Count)]) + '</p>');
      A('<div class="tw"><table><thead><tr><th>' + _('Trạng thái') + '</th><th>' + _('Đường dẫn') + '</th><th class="n">' +
        CmpSideName(0, R.ManifestMode) + '</th><th class="n">' + CmpSideName(1, R.ManifestMode) + '</th><th>' +
        _('Khác biệt') + '</th></tr></thead><tbody>');
      for i := 0 to n - 1 do
        with R.Rows[i] do
        begin
          cls := 's' + IntToStr(Ord(Status));
          A('<tr><td><span class="st ' + cls + '">' + HtmlEsc(CmpStatusName(Status, R.ManifestMode)) + '</span></td>' +
            '<td class="p">' + HtmlEsc(Rel) + IfThen(IsDir, PathDelim, '') + '</td>' +
            '<td class="n">' + IfThen(Status = csOnlyB, '', FmtSize(SizeA)) + '</td>' +
            '<td class="n">' + IfThen(Status = csOnlyA, '', FmtSize(SizeB)) + '</td>' +
            '<td>' + HtmlEsc(CmpDiffText(R.Rows[i], R.ManifestMode)) + '</td></tr>');
        end;
      A('</tbody></table></div>');
    end;
    A('</section>');
    A('<footer class="ft">' + _('Tạo bởi <b>') + AppName + ' ' + AppVersion + _('</b> lúc ') + FmtDate(Now) +
      _(' · Nhà phát triển <a class="tin" href="') + DeveloperUrl + '"><b>tin</b><span>software</span></a><br>' +
      HtmlEsc(_(PrivacyNote)) + '</footer>');
    A('</div></body></html>');
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

end.
