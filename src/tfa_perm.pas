{ tFolderAudit – giai đoạn 2: ma trận phân quyền (người dùng × thư mục). CHỈ ĐỌC.

  Thuật ngữ (theo Microsoft):
    ACL / DACL = danh sách quyền · ACE = mục quyền · Explicit = quyền đặt riêng · Inherited = kế thừa
    Protected = tắt kế thừa · Effective access = quyền hiệu lực.
  Level: thư mục gốc báo cáo = level 1, thư mục con = level 2… Level 0 = kế thừa từ phía trên thư mục gốc.
  "Level nguồn" của một quyền = level của thư mục nơi quyền đó được đặt riêng (tô màu ô theo level này).

  Mã quyền: chuẩn icacls (tfa_permcode) – F Toàn quyền · M Sửa · RX Đọc & thực thi · R Đọc · W Ghi (ghép "RX,W")
    dấu * = có quyền đặc biệt (Special permissions), bị từ chối một phần, không áp dụng cho file / thư mục con… – xem chi tiết
    ✕ = bị từ chối (Deny) toàn bộ. Nhóm mã tự đặt (VD R1 = R + RX) chỉ đổi cách hiển thị – TPermOptions.CodeMap. }
unit tfa_perm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_acl, tfa_rephead;

const
  MAX_LEVEL_COLORS = 10;
  DefaultLevelColors: array[0..MAX_LEVEL_COLORS - 1] of string = (
    '#E5E7EB',   // 0 – phía trên thư mục gốc
    '#FCA5A5',   // 1 – thư mục gốc (đỏ)
    '#93C5FD',   // 2 (xanh dương)
    '#86EFAC',   // 3 (xanh lá)
    '#FDE68A',   // 4 (vàng)
    '#C4B5FD',   // 5 (tím)
    '#FDBA74',   // 6 (cam)
    '#F9A8D4',   // 7 (hồng)
    '#5EEAD4',   // 8 (ngọc)
    '#CBD5E1');  // 9+

type
  TPermOptions = record
    Depth: Integer;          // số level hiển thị (1 = chỉ thư mục gốc)
    DepthAt: string;         // độ sâu riêng từng nhánh: "Phong A=3;Du an\2026=4"
    ShowAdmins: Boolean;     // hiện SYSTEM, Administrators, CREATOR OWNER…
    UserMap: string;         // file CSV: tài khoản;họ tên;phòng ban
    Colors: string;          // màu level tuỳ chỉnh: "1=#FCA5A5;2=#93C5FD"
    Excludes: string;        // thư mục bỏ qua (tên), ngăn cách ";"
    SkipDirs: string;        // ngoài phạm vi kiểm tra: thư mục (tương đối so với gốc, cả nhánh con), ngăn cách ";"
    SkipUsers: string;       // ngoài phạm vi kiểm tra: tài khoản (DOMAIN\tên, tên ngắn hoặc SID), ngăn cách ";"
    Layout: string;          // bố cục: 'bang' (mặc định – bảng ma trận như mẫu Excel)
    UseLdap: Boolean;        // tra Active Directory (họ tên, phòng ban, nhóm lồng nhau) – chỉ đọc
    Head: TReportHead;       // tiêu đề, phụ đề, số hiệu, ngày, kính gửi, chân trang, báo cáo sạch…
    // cách hiển thị (chỉ đổi cách xem / xuất, không ảnh hưởng việc kiểm tra) – tfa_permview
    UserSort: string;        // '' mặc định (nhóm chung → phòng ban → họ tên) · account · name
    UserOrder: string;       // thứ tự tự đặt: tài khoản ngăn cách ";" (rỗng = theo UserSort)
    FolderSort: string;      // '' mặc định (thứ tự đọc được) · az (A→Z) · za (Z→A)
    FolderOrder: string;     // thứ tự tự đặt theo thư mục cha: "cha>con1|con2*cha2>…" (gốc = cha rỗng)
    HideCols: string;        // cột ẩn: name;dept;note
    HiddenUsers: string;     // tài khoản ẩn khỏi bảng, ngăn cách ";"
    HiddenDirs: string;      // thư mục ẩn khỏi bảng (cả nhánh), ngăn cách ";"
    OmitParts: string;       // phần không xuất: legend;includes;groups;changes;risks;details;data
    CodeMap: string;         // nhóm mã tự đặt "R1=R/RX:Chỉ đọc;RW=M/F:Đọc ghi" (tfa_permcode)
    CodeCustom: Boolean;     // hiển thị / xuất theo nhóm tự đặt (False = mã chuẩn icacls)
  end;

  TPermFolder = record
    Path, Rel, Name: string;
    Level, Parent: Integer;
    Protected: Boolean;
    Err: LongWord;
    Owner: string;
    Entries: TAclEntryArray;
    Src: array of Integer;   // level nguồn của từng mục quyền
    HiddenKids: string;      // tên thư mục con không hiển thị (vượt độ sâu)
    HiddenCount: Integer;
    Size, Files: Int64;      // dung lượng cả nhánh (từ lần quét dung lượng cùng thư mục gốc) – -1 = chưa biết
  end;

  TPermRowKind = (rkUser, rkImplicit, rkGroup, rkOrphan);

  TPermCell = record
    Code: string;            // mã icacls: '', 'F', 'M', 'RX', 'R', 'W', 'RX,W'… (+ '*'), '*', '✕' – hiển thị qua ShowCode
    Mask: LongWord;          // mặt nạ quyền hiệu lực (0 = không có quyền)
    Detail: string;
    Level: Integer;          // level nguồn (-1 = không có quyền)
    Direct: Boolean;         // quyền đặt riêng tại thư mục này
    Notes: string;           // số chú thích nhóm "1,3"
    Change: Byte;            // so với lần kiểm tra trước: 0 = như cũ · 1 = mới cấp · 2 = đổi kiểu quyền
    OldCode: string;         // mã quyền lần trước (khi Change = 2)
  end;

  TPermRow = record
    Sid: string;
    Info: TPrincipalInfo;
    Kind: TPermRowKind;
    Note: string;
    Groups: TStringList;     // SID nhóm (trong ACE) mà người dùng là thành viên
    Cells: array of TPermCell;
    IsNew: Boolean;          // tài khoản mới xuất hiện so với lần kiểm tra trước
  end;

  TPermRiskLevel = (rlHigh, rlMedium, rlLow, rlInfo);

  { một phát hiện trong mục "Ngoại lệ & rủi ro" }
  TPermRisk = record
    Level: TPermRiskLevel;
    Code: string;            // mã loại: broad-write, direct-user, full-control…
    Title: string;           // tên vấn đề
    Folder: string;          // đường dẫn tương đối ('' = thư mục gốc)
    Account: string;         // tài khoản liên quan (có thể nhiều, ngăn cách ", ")
    Detail: string;
    Advice: string;
  end;

  TPermChangeKind = (pcGranted, pcRevoked, pcChanged, pcNewAccount, pcGoneAccount, pcProtectOn, pcProtectOff,
    pcNewFolder, pcGoneFolder);

  { một thay đổi so với lần kiểm tra trước }
  TPermChange = record
    Kind: TPermChangeKind;
    Account, Name, Folder, OldCode, NewCode: string;
  end;

  TPermGroup = record
    Sid: string;
    Info: TPrincipalInfo;
    MemberCount: Integer;
    Note: Integer;           // số chú thích
  end;

  TPermMatrix = class
  public
    Opt: TPermOptions;
    Root, Machine, UserName: string;
    StartTime: TDateTime;
    ElapsedMs: Int64;
    Folders: array of TPermFolder;
    Rows: array of TPermRow;
    Groups: array of TPermGroup;
    Colors: array[0..MAX_LEVEL_COLORS - 1] of string;
    MaxLevel, ErrCount, ExpandedGroups, LdapUsed: Integer;
    // tên mọi SID gặp trong danh sách quyền (kể cả tài khoản hệ thống bị ẩn khỏi ma trận)
    PrinSids: TStringList;
    PrinInfos: array of TPrincipalInfo;
    Risks: array of TPermRisk;
    // so sánh với lần kiểm tra trước
    CmpHas: Boolean;
    CmpTime: TDateTime;
    CmpFile: string;
    Changes: array of TPermChange;
    // dung lượng ghép từ lần quét dung lượng (AttachPermSizes – tfa_combo); chỉ để hiển thị ở tiêu đề thư mục
    HasSize: Boolean;
    SizeTime: TDateTime;
    constructor Create;
    destructor Destroy; override;
    function Principal(const Sid: string; out Info: TPrincipalInfo): Boolean;
    function FolderLabel(I: Integer): string;
    function LevelColor(L: Integer): string;
    function GroupNote(const Sid: string): Integer;
    function RowName(const R: TPermRow): string;
    { dung lượng thư mục F để ghi ở tiêu đề ('' = không hiện: chưa quét dung lượng, hoặc ẩn cột 'size') }
    function SizeText(F: Integer): string;
    function ShowsSize: Boolean;
  end;

  TPermProgress = procedure(const Msg: string) of object;

function DefaultPermOptions: TPermOptions;
{ mã hiển thị trong ô: theo nhóm tự đặt (nếu bật) hoặc mã chuẩn icacls }
function PermShowCode(const Opt: TPermOptions; const Raw: string): string;
function PermUsesAlias(const Opt: TPermOptions): Boolean;
{ chú giải mã quyền: nhóm tự đặt (nếu bật) + mã chuẩn icacls }
function PermCodeLegend(const Opt: TPermOptions): TStringArray;
function PermCodeLegendLine(const Opt: TPermOptions): string;
function BuildPermMatrix(const Root: string; const Opt: TPermOptions; Progress: TPermProgress = nil): TPermMatrix;
function MaskName(Mask: LongWord): string;
{ tài khoản có nằm trong danh sách ngoài phạm vi (DOMAIN\tên, tên ngắn hoặc SID) }
function SkipHasUser(const List, Sid, Account: string): Boolean;
{ thư mục (tương đối) có nằm trong / dưới một thư mục ngoài phạm vi }
function SkipHasDir(const List, Rel: string): Boolean;
function NormRel(const S: string): string;
function SplitList(const S: string): TStringList;
{ "Ngoài phạm vi kiểm tra: thư mục …; tài khoản …" – ghi vào báo cáo để người đọc biết phạm vi ('' = không loại gì) }
function ScopeNote(const Opt: TPermOptions): string;
procedure WritePermCsv(M: TPermMatrix; const FileName: string; Sep: Char = ';');
procedure FilterRisksForUsers(M: TPermMatrix; const Users: string);
{ cột ẩn (name / dept / note) và phần không xuất (legend, groups, changes, risks, details, data) }
function PermHidesCol(const Opt: TPermOptions; const Col: string): Boolean;
function PermOmits(const Opt: TPermOptions; const Part: string): Boolean;

implementation

uses
  Math, StrUtils, tfa_sys, tfa_fmt, tfa_permrisk, tfa_permcode, tfa_i18n;

{ mẫu tìm "<thư mục>\*" – Windows dùng dạng \\?\ để không bỏ sót đường dẫn dài hơn MAX_PATH }
function LongPat(const Dir: string): string;
begin
  {$IFDEF WINDOWS}
  Result := string(LongPath(IncludeTrailingPathDelimiter(Dir))) + '*';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(Dir) + '*';
  {$ENDIF}
end;

function DefaultPermOptions: TPermOptions;
begin
  Result.Depth := 3;
  Result.DepthAt := '';
  Result.ShowAdmins := False;
  Result.UserMap := '';
  Result.SkipDirs := '';
  Result.SkipUsers := '';
  Result.Colors := '';
  Result.Excludes := '$RECYCLE.BIN;System Volume Information';
  Result.Layout := 'bang';
  Result.Head := DefaultReportHead;
  Result.Head.Title := _('Ma trận phân quyền thư mục');
  Result.UseLdap := True;
  Result.CodeMap := '';
  Result.CodeCustom := False;
end;

function PermUsesAlias(const Opt: TPermOptions): Boolean;
begin
  Result := Opt.CodeCustom and (Opt.CodeMap <> '');
end;

function PermShowCode(const Opt: TPermOptions; const Raw: string): string;
begin
  if PermUsesAlias(Opt) then
    Result := ShowCode(Opt.CodeMap, Raw)
  else
    Result := Raw;
end;

function PermCodeLegend(const Opt: TPermOptions): TStringArray;
var
  a, b: TStringArray;
  i: Integer;
begin
  b := StdCodeLegend;
  if PermUsesAlias(Opt) then
  begin
    a := AliasLegend(Opt.CodeMap);
    Result := nil;
    SetLength(Result, Length(a) + 1 + Length(b));
    for i := 0 to High(a) do
      Result[i] := a[i];
    Result[Length(a)] := _('Mã chuẩn icacls (Windows):');
    for i := 0 to High(b) do
      Result[Length(a) + 1 + i] := b[i];
  end
  else
    Result := b;
end;

function PermCodeLegendLine(const Opt: TPermOptions): string;
begin
  if PermUsesAlias(Opt) then
    Result := CodeLegendLine(Opt.CodeMap)
  else
    Result := CodeLegendLine('');
end;

constructor TPermMatrix.Create;
begin
  inherited Create;
  PrinSids := TStringList.Create;
  PrinSids.Sorted := True;
  PrinSids.Duplicates := dupIgnore;
end;

function TPermMatrix.Principal(const Sid: string; out Info: TPrincipalInfo): Boolean;
var
  k: Integer;
begin
  k := PrinSids.IndexOf(Sid);
  Result := k >= 0;
  if Result then
    Info := PrinInfos[PtrInt(PrinSids.Objects[k])]
  else
    FillChar(Info, SizeOf(Info), 0);
end;

{ tên thư mục để hiện trong bảng rủi ro / thay đổi: đường dẫn tương đối, gốc = tên thư mục gốc }
function TPermMatrix.FolderLabel(I: Integer): string;
begin
  if Folders[I].Rel = '' then
    Result := Folders[I].Name + _(' (gốc)')
  else
    Result := Folders[I].Rel;
end;

destructor TPermMatrix.Destroy;
var
  i: Integer;
begin
  PrinSids.Free;
  for i := 0 to High(Rows) do
    Rows[i].Groups.Free;
  inherited Destroy;
end;

function TPermMatrix.LevelColor(L: Integer): string;
begin
  Result := Colors[EnsureRange(L, 0, MAX_LEVEL_COLORS - 1)];
end;

function TPermMatrix.GroupNote(const Sid: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Groups) do
    if Groups[i].Sid = Sid then
      Exit(Groups[i].Note);
  Result := 0;
end;

function TPermMatrix.RowName(const R: TPermRow): string;
begin
  if R.Info.Display <> '' then
    Result := R.Info.Display
  else if R.Info.Name <> '' then
    Result := R.Info.Name
  else
    Result := R.Sid;
end;

function IsDomainSid(const Sid: string): Boolean;
begin
  Result := Copy(Sid, 1, 9) = 'S-1-5-21-';
end;

{ ---------- quyền ---------- }

function Has(Mask, Bits: LongWord): Boolean; inline;
begin
  Result := (Mask and Bits) = Bits;
end;

function MaskName(Mask: LongWord): string;
begin
  if Mask = 0 then
    Result := _('không có quyền')
  else if Has(Mask, MASK_FULL) then
    Result := _('Toàn quyền')
  else if Has(Mask, MASK_MODIFY) then
    Result := _('Sửa')
  else if Has(Mask, MASK_READEXEC) then
  begin
    if Has(Mask, MASK_WRITE) then
      Result := _('Đọc & thực thi + Ghi (không xoá)')
    else if (Mask and MASK_ANYWRITE) <> 0 then
      Result := _('Đọc & thực thi + ghi một phần')
    else
      Result := _('Đọc & thực thi');
  end
  else if Has(Mask, MASK_READ) then
  begin
    if Has(Mask, MASK_WRITE) then
      Result := _('Đọc + Ghi (không xoá)')
    else if (Mask and MASK_ANYWRITE) <> 0 then
      Result := _('Đọc + ghi một phần')
    else
      Result := _('Đọc');
  end
  else if Has(Mask, MASK_WRITE) then
    Result := _('Ghi (không đọc)')
  else if Has(Mask, FILE_READ_DATA_ or FILE_EXECUTE_ or FILE_READ_ATTRIBUTES_) then
    Result := _('Xem danh sách thư mục')
  else
    Result := _('Đặc biệt');
  if (Mask <> 0) and not (Has(Mask, MASK_FULL) or Has(Mask, MASK_MODIFY) or Has(Mask, MASK_READEXEC) or
    (Mask = MASK_READ)) then
    Result := Result + ' (0x' + IntToHex(Mask, 6) + ')';
end;

{ 2 = có quyền ghi, 1 = có quyền đọc, 0 = khác }
function Rank(Mask: LongWord): Integer;
begin
  if (Mask and MASK_ANYWRITE) <> 0 then
    Result := 2
  else if (Mask and (FILE_READ_DATA_ or FILE_EXECUTE_)) <> 0 then
    Result := 1
  else
    Result := 0;
end;

function AppliesHere(const E: TAclEntry): Boolean; inline;
begin
  Result := (E.Flags and ACE_INHERIT_ONLY) = 0;
end;

{ ---------- duyệt thư mục ---------- }

function SplitList(const S: string): TStringList;
begin
  Result := TStringList.Create;
  Result.StrictDelimiter := True;
  Result.Delimiter := ';';
  Result.DelimitedText := StringReplace(S, #13#10, ';', [rfReplaceAll]);
end;

function NormRel(const S: string): string;
begin
  Result := Trim(S);
  Result := StringReplace(Result, '/', PathDelim, [rfReplaceAll]);
  Result := StringReplace(Result, '\', PathDelim, [rfReplaceAll]);
  while (Result <> '') and (Result[Length(Result)] = PathDelim) do
    Delete(Result, Length(Result), 1);
  while (Result <> '') and (Result[1] = PathDelim) do
    Delete(Result, 1, 1);
end;

function SkipHasUser(const List, Sid, Account: string): Boolean;
var
  L: TStringList;
  i: Integer;
  t, short: string;
begin
  Result := False;
  if Trim(List) = '' then
    Exit;
  short := Account;
  if Pos('\', short) > 0 then
    short := Copy(short, Pos('\', short) + 1, MaxInt);
  L := SplitList(List);
  try
    for i := 0 to L.Count - 1 do
    begin
      t := Trim(L[i]);
      if (t <> '') and (SameText(t, Sid) or SameText(t, Account) or ((Pos('\', t) = 0) and SameText(t, short))) then
        Exit(True);
    end;
  finally
    L.Free;
  end;
end;

function SkipHasDir(const List, Rel: string): Boolean;
var
  L: TStringList;
  i: Integer;
  t, r: string;
begin
  Result := False;
  r := LowerCase(NormRel(Rel));
  if (Trim(List) = '') or (r = '') then
    Exit;
  L := SplitList(List);
  try
    for i := 0 to L.Count - 1 do
    begin
      t := LowerCase(NormRel(L[i]));
      if (t <> '') and ((r = t) or (Copy(r, 1, Length(t) + 1) = t + PathDelim)) then
        Exit(True);
    end;
  finally
    L.Free;
  end;
end;

function ScopeNote(const Opt: TPermOptions): string;

  function Items(const List: string): string;
  var
    L: TStringList;
    i: Integer;
  begin
    Result := '';
    L := SplitList(List);
    try
      for i := 0 to L.Count - 1 do
        if Trim(L[i]) <> '' then
          Result := Result + IfThen(Result <> '', ', ') + Trim(L[i]);
    finally
      L.Free;
    end;
  end;

var
  d, u: string;
begin
  d := Items(Opt.SkipDirs);
  u := Items(Opt.SkipUsers);
  Result := '';
  if (d = '') and (u = '') then
    Exit;
  Result := _('Ngoài phạm vi kiểm tra: ');
  if d <> '' then
    Result := Result + _('thư mục ') + d;
  if u <> '' then
    Result := Result + IfThen(d <> '', '; ') + _('tài khoản ') + u;
end;

type
  TBuilder = class
    M: TPermMatrix;
    DepthAt: TStringList;    // name=value, rel → độ sâu
    Excl: TStringList;
    Server: string;
    Progress: TPermProgress;
    LastTick: QWord;
    // bộ nhớ tạm tên tài khoản
    PSids: TStringList;
    PInfos: array of TPrincipalInfo;
    constructor Create;
    destructor Destroy; override;
    function DepthFor(Idx: Integer): Integer;
    procedure Walk;
    function Resolve(const Sid: string): TPrincipalInfo;
    procedure ComputeSources;
    function RowIndex(const Sid: string): Integer;
    function AddRow(const Sid: string; const Info: TPrincipalInfo; Kind: TPermRowKind): Integer;
    procedure ExpandGroup(const GSid: string; const GInfo: TPrincipalInfo; Depth: Integer; Users: TStrings;
      Seen: TStrings);
    procedure BuildRows;
    procedure ApplyUserMap;
    procedure SortRows;
    procedure ComputeCells;
    procedure Say(const S: string);
  end;

constructor TBuilder.Create;
begin
  DepthAt := TStringList.Create;
  Excl := TStringList.Create;
  Excl.CaseSensitive := False;
  PSids := TStringList.Create;
  PSids.Sorted := True;
  PSids.Duplicates := dupIgnore;
end;

destructor TBuilder.Destroy;
begin
  DepthAt.Free;
  Excl.Free;
  PSids.Free;
  inherited Destroy;
end;

procedure TBuilder.Say(const S: string);
begin
  if Assigned(Progress) then
    Progress(S);
end;

function TBuilder.DepthFor(Idx: Integer): Integer;
var
  i, k: Integer;
begin
  i := Idx;
  while i >= 0 do
  begin
    k := DepthAt.IndexOfName(LowerCase(M.Folders[i].Rel));
    if k >= 0 then
      Exit(StrToIntDef(DepthAt.ValueFromIndex[k], M.Opt.Depth));
    i := M.Folders[i].Parent;
  end;
  Result := M.Opt.Depth;
end;

procedure MarkSameAsParent(var F: TPermFolder; const P: TPermFolder);
var
  i, j: Integer;
begin
  for i := 0 to High(F.Entries) do
    for j := 0 to High(P.Entries) do
      if (F.Entries[i].Sid = P.Entries[j].Sid) and (F.Entries[i].Allow = P.Entries[j].Allow) and
        (F.Entries[i].Mask = P.Entries[j].Mask) then
      begin
        F.Entries[i].Flags := F.Entries[i].Flags or ACE_INHERITED;
        Break;
      end;
end;

procedure TBuilder.Walk;

  function AddFolder(const Path, Rel, Name: string; Level, Parent: Integer): Integer;
  begin
    Result := Length(M.Folders);
    SetLength(M.Folders, Result + 1);
    M.Folders[Result].Path := Path;
    M.Folders[Result].Rel := Rel;
    M.Folders[Result].Name := Name;
    M.Folders[Result].Level := Level;
    M.Folders[Result].Parent := Parent;
    M.Folders[Result].HiddenKids := '';
    M.Folders[Result].HiddenCount := 0;
    M.Folders[Result].Size := -1;
    M.Folders[Result].Files := -1;
    if not ReadAcl(Path, M.Folders[Result].Entries, M.Folders[Result].Owner, M.Folders[Result].Protected,
      M.Folders[Result].Err) then
      Inc(M.ErrCount);
    {$IFNDEF WINDOWS}
    // POSIX không có kế thừa: quyền giống hệt thư mục cha coi như kế thừa (để báo cáo đọc giống Windows)
    if Parent >= 0 then
      MarkSameAsParent(M.Folders[Result], M.Folders[Parent]);
    {$ENDIF}
    M.MaxLevel := Max(M.MaxLevel, Level);
    if GetTickCount64 - LastTick > 2000 then
    begin
      LastTick := GetTickCount64;
      Say(Format(_('  %d thư mục…'), [Length(M.Folders)]));
    end;
  end;

  procedure Visit(Idx: Integer);
  var
    sr: TSearchRec;
    kids: TStringList;
    i, lim, c: Integer;
    base, rel: string;
  begin
    lim := DepthFor(Idx);
    kids := TStringList.Create;
    try
      base := IncludeTrailingPathDelimiter(M.Folders[Idx].Path);
      if FindFirst(LongPat(base), faAnyFile or faDirectory, sr) = 0 then
      try
        repeat
          if ((sr.Attr and faDirectory) <> 0) and (sr.Name <> '.') and (sr.Name <> '..') and
            ((sr.Attr and faSymLink) = 0) and (Excl.IndexOf(sr.Name) < 0) and
            not SkipHasDir(M.Opt.SkipDirs, IfThen(M.Folders[Idx].Rel = '', '', M.Folders[Idx].Rel + PathDelim) + sr.Name) then
            kids.Add(sr.Name);
        until FindNext(sr) <> 0;
      finally
        FindClose(sr);
      end;
      kids.Sort;
      if M.Folders[Idx].Level >= lim then
      begin
        M.Folders[Idx].HiddenCount := kids.Count;
        for i := 0 to Min(kids.Count, 6) - 1 do
          M.Folders[Idx].HiddenKids := M.Folders[Idx].HiddenKids + IfThen(i > 0, ', ') + kids[i];
        if kids.Count > 6 then
          M.Folders[Idx].HiddenKids := M.Folders[Idx].HiddenKids + '…';
        Exit;
      end;
      for i := 0 to kids.Count - 1 do
      begin
        if M.Folders[Idx].Rel = '' then
          rel := kids[i]
        else
          rel := M.Folders[Idx].Rel + PathDelim + kids[i];
        c := AddFolder(base + kids[i], rel, kids[i], M.Folders[Idx].Level + 1, Idx);
        Visit(c);
      end;
    finally
      kids.Free;
    end;
  end;

var
  nm: string;
begin
  nm := ExtractFileName(ExcludeTrailingPathDelimiter(M.Root));
  if nm = '' then
    nm := M.Root;
  AddFolder(ExcludeTrailingPathDelimiter(M.Root), '', nm, 1, -1);
  if (Length(M.Root) <= 3) and (Pos(':', M.Root) > 0) then
    M.Folders[0].Path := IncludeTrailingPathDelimiter(M.Root);   // ổ đĩa "D:\"
  Visit(0);
end;

function TBuilder.Resolve(const Sid: string): TPrincipalInfo;
var
  k: Integer;
begin
  k := PSids.IndexOf(Sid);
  if k >= 0 then
    Exit(PInfos[PtrInt(PSids.Objects[k])]);
  Result := ResolveSid(Sid, Server);
  k := Length(PInfos);
  SetLength(PInfos, k + 1);
  PInfos[k] := Result;
  PSids.AddObject(Sid, TObject(PtrInt(k)));
end;

{ level nguồn: mục quyền đặt riêng = level thư mục; kế thừa = level nguồn của mục tương ứng ở thư mục cha
  (cùng SID, cùng Allow/Deny); thư mục gốc kế thừa = 0 (phía trên gốc). }
procedure TBuilder.ComputeSources;
var
  i, j, k, p, best: Integer;
  f: ^TPermFolder;
begin
  for i := 0 to High(M.Folders) do
  begin
    f := @M.Folders[i];
    SetLength(f^.Src, Length(f^.Entries));
    for j := 0 to High(f^.Entries) do
    begin
      if (f^.Entries[j].Flags and ACE_INHERITED) = 0 then
      begin
        f^.Src[j] := f^.Level;
        Continue;
      end;
      p := f^.Parent;
      if p < 0 then
      begin
        f^.Src[j] := 0;
        Continue;
      end;
      best := -1;
      for k := 0 to High(M.Folders[p].Entries) do
        if (M.Folders[p].Entries[k].Sid = f^.Entries[j].Sid) and
          (M.Folders[p].Entries[k].Allow = f^.Entries[j].Allow) and
          ((M.Folders[p].Entries[k].Flags and ACE_CONTAINER_INHERIT) <> 0) then
        begin
          if (best < 0) or (M.Folders[p].Src[k] < best) then
            best := M.Folders[p].Src[k];
        end;
      if best < 0 then
        best := M.Folders[p].Level;   // không khớp được (VD CREATOR OWNER): coi như từ thư mục cha
      f^.Src[j] := best;
    end;
  end;
end;

function TBuilder.RowIndex(const Sid: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(M.Rows) do
    if M.Rows[i].Sid = Sid then
      Exit(i);
  Result := -1;
end;

function TBuilder.AddRow(const Sid: string; const Info: TPrincipalInfo; Kind: TPermRowKind): Integer;
begin
  Result := RowIndex(Sid);
  if Result >= 0 then
    Exit;
  Result := Length(M.Rows);
  SetLength(M.Rows, Result + 1);
  M.Rows[Result].Sid := Sid;
  M.Rows[Result].Info := Info;
  M.Rows[Result].Kind := Kind;
  M.Rows[Result].Note := '';
  M.Rows[Result].Groups := TStringList.Create;
  M.Rows[Result].Groups.Sorted := True;
  M.Rows[Result].Groups.Duplicates := dupIgnore;
end;

{ Mở nhóm thành danh sách người dùng (Users: Sid → Objects = chỉ số PInfos) }
procedure TBuilder.ExpandGroup(const GSid: string; const GInfo: TPrincipalInfo; Depth: Integer; Users: TStrings;
  Seen: TStrings);
var
  mem: TMemberArray;
  all: Boolean;
  i, k: Integer;
begin
  if (Depth > 6) or (Seen.IndexOf(GSid) >= 0) then
    Exit;
  Seen.Add(GSid);
  mem := GroupMembers(GSid, GInfo, Server, all);
  for i := 0 to High(mem) do
  begin
    if mem[i].Sid = '' then
      Continue;
    // ghi vào bộ nhớ tạm (thông tin từ LDAP đầy đủ hơn LookupAccountSid)
    if PSids.IndexOf(mem[i].Sid) < 0 then
    begin
      k := Length(PInfos);
      SetLength(PInfos, k + 1);
      PInfos[k] := mem[i].Info;
      PSids.AddObject(mem[i].Sid, TObject(PtrInt(k)));
    end;
    case mem[i].Info.Kind of
      pkUser, pkComputer, pkUnknown:
        if Users.IndexOf(mem[i].Sid) < 0 then
          Users.Add(mem[i].Sid);
      pkGroup:
        if not all then
          ExpandGroup(mem[i].Sid, Resolve(mem[i].Sid), Depth + 1, Users, Seen);
    end;
  end;
end;

procedure TBuilder.BuildRows;
var
  sids: TStringList;
  users, seen: TStringList;
  i, j, r, g: Integer;
  info, ui: TPrincipalInfo;
begin
  sids := TStringList.Create;
  sids.Sorted := True;
  sids.Duplicates := dupIgnore;
  users := TStringList.Create;
  seen := TStringList.Create;
  try
    for i := 0 to High(M.Folders) do
      for j := 0 to High(M.Folders[i].Entries) do
        sids.Add(M.Folders[i].Entries[j].Sid);
    Say(Format(_('  %d tài khoản / nhóm trong danh sách quyền'), [sids.Count]));
    for i := 0 to sids.Count - 1 do
    begin
      if (not M.Opt.ShowAdmins) and IsAdminLikeSid(sids[i]) then
        Continue;
      info := Resolve(sids[i]);
      if SkipHasUser(M.Opt.SkipUsers, sids[i], info.Account) then
        Continue;
      if IsImplicitAllUsersSid(sids[i]) or (info.Kind = pkWellKnown) then
      begin
        r := AddRow(sids[i], info, rkImplicit);
        M.Rows[r].Note := _('áp dụng cho mọi tài khoản đăng nhập – không tính vào từng người');
        Continue;
      end;
      if not info.Resolved then
      begin
        r := AddRow(sids[i], info, rkOrphan);
        M.Rows[r].Note := _('Tài khoản không xác định – SID mồ côi (tài khoản / nhóm đã xoá) – nên gỡ khỏi danh sách quyền');
        Continue;
      end;
      if info.Kind = pkGroup then
      begin
        users.Clear;
        seen.Clear;
        ExpandGroup(sids[i], info, 0, users, seen);
        g := Length(M.Groups);
        SetLength(M.Groups, g + 1);
        M.Groups[g].Sid := sids[i];
        M.Groups[g].Info := info;
        M.Groups[g].MemberCount := users.Count;
        M.Groups[g].Note := 0;
        Inc(M.ExpandedGroups);
        if users.Count = 0 then
        begin
          r := AddRow(sids[i], info, rkGroup);
          M.Rows[r].Note := _('nhóm – không đọc được thành viên hoặc nhóm rỗng');
          Continue;
        end;
        for j := 0 to users.Count - 1 do
        begin
          if (not M.Opt.ShowAdmins) and IsAdminLikeSid(users[j]) then
            Continue;
          ui := Resolve(users[j]);
          if SkipHasUser(M.Opt.SkipUsers, users[j], ui.Account) then
            Continue;
          r := AddRow(users[j], ui, rkUser);
          M.Rows[r].Groups.Add(sids[i]);
        end;
        Continue;
      end;
      r := AddRow(sids[i], info, rkUser);
      if info.Kind = pkComputer then
        M.Rows[r].Note := _('tài khoản máy tính');
    end;
    for i := 0 to High(M.Rows) do
      if (M.Rows[i].Kind = rkUser) and M.Rows[i].Info.Disabled then
        M.Rows[i].Note := Trim(M.Rows[i].Note + _(' bị vô hiệu hoá (disabled) – vẫn còn quyền'));
  finally
    sids.Free;
    users.Free;
    seen.Free;
  end;
end;

{ CSV: tài khoản;họ tên;phòng ban (dấu ; hoặc , – dòng đầu là tiêu đề thì bỏ qua) }
procedure TBuilder.ApplyUserMap;
var
  L: TStringList;
  i, k: Integer;
  ln, sep, acc, short: string;
  a: TStringArray;
  map: TStringList;
begin
  if (M.Opt.UserMap = '') or not FileExists(M.Opt.UserMap) then
    Exit;
  L := TStringList.Create;
  map := TStringList.Create;
  try
    L.LoadFromFile(M.Opt.UserMap);
    map.CaseSensitive := False;
    for i := 0 to L.Count - 1 do
    begin
      ln := L[i];
      if (i = 0) and (Copy(ln, 1, 3) = #$EF#$BB#$BF) then
        Delete(ln, 1, 3);
      if Trim(ln) = '' then
        Continue;
      if Pos(';', ln) > 0 then sep := ';' else sep := ',';
      a := ln.Split([sep[1]], '"');
      if Length(a) < 2 then
        Continue;
      acc := Trim(AnsiDequotedStr(Trim(a[0]), '"'));
      if (i = 0) and (AnsiContainsText(acc, 'account') or AnsiContainsText(acc, _('tài khoản')) or
        AnsiContainsText(acc, 'user')) then
        Continue;
      map.Add(acc + '=' + Trim(AnsiDequotedStr(Trim(a[1]), '"')) + #9 +
        IfThen(Length(a) > 2, Trim(AnsiDequotedStr(Trim(a[2]), '"')), ''));
    end;
    for i := 0 to High(M.Rows) do
    begin
      k := map.IndexOfName(M.Rows[i].Info.Account);
      if k < 0 then
        k := map.IndexOfName(M.Rows[i].Info.Name);
      if k < 0 then
      begin
        short := M.Rows[i].Info.Account;
        if Pos('\', short) > 0 then
          short := Copy(short, Pos('\', short) + 1, MaxInt);
        k := map.IndexOfName(short);
      end;
      if k < 0 then
        k := map.IndexOfName(M.Rows[i].Sid);
      if k >= 0 then
      begin
        ln := map.ValueFromIndex[k];
        if Copy(ln, 1, Pos(#9, ln) - 1) <> '' then
          M.Rows[i].Info.Display := Copy(ln, 1, Pos(#9, ln) - 1);
        if Copy(ln, Pos(#9, ln) + 1, MaxInt) <> '' then
          M.Rows[i].Info.Dept := Copy(ln, Pos(#9, ln) + 1, MaxInt);
      end;
    end;
  finally
    L.Free;
    map.Free;
  end;
end;

procedure TBuilder.SortRows;

  function Key(const R: TPermRow): string;
  begin
    // nhóm chung (Everyone…) lên đầu, rồi theo phòng ban, họ tên
    Result := IntToStr(Ord(R.Kind <> rkImplicit)) + '|' + LowerCase(R.Info.Dept) + '|' + LowerCase(M.RowName(R));
  end;

var
  i, j: Integer;
  t: TPermRow;
begin
  for i := 1 to High(M.Rows) do
  begin
    t := M.Rows[i];
    j := i - 1;
    while (j >= 0) and (Key(M.Rows[j]) > Key(t)) do
    begin
      M.Rows[j + 1] := M.Rows[j];
      Dec(j);
    end;
    M.Rows[j + 1] := t;
  end;
end;

procedure TBuilder.ComputeCells;
var
  r, f, j, n, bestRank, bestLevel, rk: Integer;
  allow, deny, eff: LongWord;
  e: TAclEntry;
  mine, direct, noFiles, noDirs: Boolean;
  notes, via, code, det: string;
  std, extra: Boolean;
  usedGroups: TStringList;
begin
  usedGroups := TStringList.Create;
  usedGroups.Sorted := True;
  usedGroups.Duplicates := dupIgnore;
  try
    for r := 0 to High(M.Rows) do
    begin
      SetLength(M.Rows[r].Cells, Length(M.Folders));
      for f := 0 to High(M.Folders) do
      begin
        allow := 0;
        deny := 0;
        bestRank := -1;
        bestLevel := MaxInt;
        notes := '';
        via := '';
        noFiles := False;
        noDirs := False;
        // lượt 1: gộp mặt nạ quyền
        for j := 0 to High(M.Folders[f].Entries) do
        begin
          e := M.Folders[f].Entries[j];
          if not AppliesHere(e) then
            Continue;
          mine := (e.Sid = M.Rows[r].Sid) or (M.Rows[r].Groups.IndexOf(e.Sid) >= 0);
          if not mine then
            Continue;
          if e.Allow then
            allow := allow or e.Mask
          else
            deny := deny or e.Mask;
        end;
        eff := allow and not deny;
        // lượt 2: mục quyền quyết định (bậc cao nhất) → level nguồn, nhóm trung gian, phạm vi áp dụng
        if eff <> 0 then
        begin
          for j := 0 to High(M.Folders[f].Entries) do
          begin
            e := M.Folders[f].Entries[j];
            if (not AppliesHere(e)) or (not e.Allow) then
              Continue;
            if not ((e.Sid = M.Rows[r].Sid) or (M.Rows[r].Groups.IndexOf(e.Sid) >= 0)) then
              Continue;
            rk := Rank(e.Mask and not deny);
            if rk > bestRank then
            begin
              bestRank := rk;
              bestLevel := M.Folders[f].Src[j];
            end
            else if (rk = bestRank) and (M.Folders[f].Src[j] < bestLevel) then
              bestLevel := M.Folders[f].Src[j];
          end;
          for j := 0 to High(M.Folders[f].Entries) do
          begin
            e := M.Folders[f].Entries[j];
            if (not AppliesHere(e)) or (not e.Allow) or (e.Sid = M.Rows[r].Sid) or
              (M.Rows[r].Groups.IndexOf(e.Sid) < 0) then
              Continue;
            if Rank(e.Mask and not deny) = bestRank then
            begin
              usedGroups.Add(e.Sid);
              if Pos(e.Sid + ',', via + ',') = 0 then
                via := via + IfThen(via <> '', ',') + e.Sid;
            end;
            if Rank(e.Mask and not deny) = bestRank then
            begin
              if (e.Flags and ACE_OBJECT_INHERIT) = 0 then noFiles := True;
              if (e.Flags and ACE_CONTAINER_INHERIT) = 0 then noDirs := True;
            end;
          end;
          for j := 0 to High(M.Folders[f].Entries) do
          begin
            e := M.Folders[f].Entries[j];
            if AppliesHere(e) and e.Allow and (e.Sid = M.Rows[r].Sid) and (Rank(e.Mask and not deny) = bestRank) then
            begin
              if (e.Flags and ACE_OBJECT_INHERIT) = 0 then noFiles := True;
              if (e.Flags and ACE_CONTAINER_INHERIT) = 0 then noDirs := True;
            end;
          end;
        end;
        direct := (eff <> 0) and (bestLevel = M.Folders[f].Level);
        // mã quyền theo icacls (F, M, RX, R, W, ghép "RX,W"); bit ngoài quyền cơ bản → '*'
        std := True;
        if eff <> 0 then
        begin
          code := IcaclsCode(eff, extra);
          if extra then
            std := False;
        end
        else if (deny <> 0) and (allow <> 0) then
          code := '✕'
        else
          code := '';
        det := '';
        if eff <> 0 then
        begin
          det := MaskName(eff);
          if (deny and allow) <> 0 then
          begin
            std := False;
            det := det + _('; bị từ chối một phần: ') + MaskName(deny and allow);
          end;
          if noFiles and noDirs then
            det := det + _('; chỉ áp dụng cho chính thư mục này')
          else if noFiles then
            det := det + _('; không áp dụng cho file')
          else if noDirs then
            det := det + _('; không áp dụng cho thư mục con');
          if (noFiles or noDirs) and (M.Folders[f].Level < M.MaxLevel) then
            std := False;
        end
        else if code = '✕' then
          det := _('bị từ chối (Deny): ') + MaskName(deny);
        if not std then
          code := code + '*';
        M.Rows[r].Cells[f].Code := code;
        M.Rows[r].Cells[f].Mask := eff;
        M.Rows[r].Cells[f].Detail := det;
        if eff <> 0 then
          M.Rows[r].Cells[f].Level := bestLevel
        else
          M.Rows[r].Cells[f].Level := -1;
        M.Rows[r].Cells[f].Direct := direct;
        M.Rows[r].Cells[f].Notes := via;   // tạm lưu SID nhóm, đổi sang số chú thích bên dưới
      end;
    end;
    // đánh số chú thích theo thứ tự tên nhóm
    n := 0;
    for j := 0 to High(M.Groups) do
      if usedGroups.IndexOf(M.Groups[j].Sid) >= 0 then
      begin
        Inc(n);
        M.Groups[j].Note := n;
      end;
    for r := 0 to High(M.Rows) do
      for f := 0 to High(M.Folders) do
        if M.Rows[r].Cells[f].Notes <> '' then
        begin
          notes := '';
          for via in M.Rows[r].Cells[f].Notes.Split([',']) do
            if M.GroupNote(via) > 0 then
              notes := notes + IfThen(notes <> '', ',') + IntToStr(M.GroupNote(via));
          M.Rows[r].Cells[f].Notes := notes;
        end;
  finally
    usedGroups.Free;
  end;
end;

{ bỏ phát hiện chỉ liên quan tới tài khoản ngoài phạm vi kiểm tra }
procedure FilterSkippedRisks(M: TPermMatrix);
begin
  FilterRisksForUsers(M, M.Opt.SkipUsers);
end;

function BuildPermMatrix(const Root: string; const Opt: TPermOptions; Progress: TPermProgress): TPermMatrix;
var
  b: TBuilder;
  L: TStringList;
  i, k, lv: Integer;
  t0: QWord;
begin
  t0 := GetTickCount64;
  AclUseLdap := Opt.UseLdap;
  AclLdapQueries := 0;
  AclLdapTruncated := 0;
  Result := TPermMatrix.Create;
  Result.Opt := Opt;
  if Result.Opt.Depth < 1 then
    Result.Opt.Depth := 1;
  Result.Root := Root;
  Result.Machine := MachineName;
  Result.UserName := CurrentUserName;
  Result.StartTime := Now;
  for i := 0 to MAX_LEVEL_COLORS - 1 do
    Result.Colors[i] := DefaultLevelColors[i];
  L := SplitList(Opt.Colors);
  try
    for i := 0 to L.Count - 1 do
    begin
      k := Pos('=', L[i]);
      lv := StrToIntDef(Trim(Copy(L[i], 1, k - 1)), -1);
      if (k > 0) and (lv >= 0) and (lv < MAX_LEVEL_COLORS) and (Copy(Trim(Copy(L[i], k + 1, MaxInt)), 1, 1) = '#') then
        Result.Colors[lv] := Trim(Copy(L[i], k + 1, MaxInt));
    end;
  finally
    L.Free;
  end;
  b := TBuilder.Create;
  try
    b.M := Result;
    b.Progress := Progress;
    b.Server := ServerOfPath(Root);
    L := SplitList(Opt.DepthAt);
    try
      for i := 0 to L.Count - 1 do
      begin
        k := LastDelimiter('=', L[i]);
        if k > 0 then
          b.DepthAt.Add(LowerCase(NormRel(Copy(L[i], 1, k - 1))) + '=' + Trim(Copy(L[i], k + 1, MaxInt)));
      end;
    finally
      L.Free;
    end;
    L := SplitList(Opt.Excludes);
    try
      for i := 0 to L.Count - 1 do
        if Trim(L[i]) <> '' then
          b.Excl.Add(Trim(L[i]));
    finally
      L.Free;
    end;
    b.Say(_('Đọc danh sách quyền…'));
    b.Walk;
    b.ComputeSources;
    b.Say(Format(_('  %d thư mục, %d không đọc được quyền'), [Length(Result.Folders), Result.ErrCount]));
    b.Say(_('Giải tên tài khoản & thành viên nhóm…'));
    b.BuildRows;
    b.ApplyUserMap;
    b.SortRows;
    b.ComputeCells;
    // lưu bảng tên SID cho phần rủi ro / so sánh
    for i := 0 to b.PSids.Count - 1 do
    begin
      k := Length(Result.PrinInfos);
      SetLength(Result.PrinInfos, k + 1);
      Result.PrinInfos[k] := b.PInfos[PtrInt(b.PSids.Objects[i])];
      Result.PrinSids.AddObject(b.PSids[i], TObject(PtrInt(k)));
    end;
    b.Say(_('Rà soát ngoại lệ & rủi ro…'));
    ComputePermRisks(Result);
    FilterSkippedRisks(Result);
    if AclLdapTruncated > 0 then
      b.Say(Format(_('Cảnh báo: %d truy vấn Active Directory chạm giới hạn %d kết quả / %d giây – danh sách thành viên nhóm có thể chưa đủ'),
        [AclLdapTruncated, AclLdapSizeLimit, AclLdapTimeoutSec]));
  finally
    b.Free;
  end;
  Result.ElapsedMs := GetTickCount64 - t0;
  Result.LdapUsed := AclLdapQueries;
end;

{ bỏ khỏi các phát hiện những tài khoản trong danh sách (phát hiện chỉ còn tài khoản bị bỏ thì bỏ cả dòng) }
procedure FilterRisksForUsers(M: TPermMatrix; const Users: string);
var
  i, j, n: Integer;
  a: TStringArray;
  keep: string;
begin
  if Trim(Users) = '' then
    Exit;
  n := 0;
  for i := 0 to High(M.Risks) do
  begin
    if M.Risks[i].Account <> '' then
    begin
      a := M.Risks[i].Account.Split([', ']);
      keep := '';
      for j := 0 to High(a) do
        if not SkipHasUser(Users, Trim(a[j]), Trim(Copy(a[j], 1, IfThen(Pos(' (', a[j]) > 0, Pos(' (', a[j]) - 1, MaxInt)))) then
          keep := keep + IfThen(keep <> '', ', ') + a[j];
      if keep = '' then
        Continue;
      M.Risks[i].Account := keep;
    end;
    M.Risks[n] := M.Risks[i];
    Inc(n);
  end;
  SetLength(M.Risks, n);
end;

function PermHidesCol(const Opt: TPermOptions; const Col: string): Boolean;
begin
  Result := Pos(';' + LowerCase(Col) + ';', ';' + LowerCase(StringReplace(Opt.HideCols, ' ', '', [rfReplaceAll])) + ';') > 0;
end;

function PermOmits(const Opt: TPermOptions; const Part: string): Boolean;
begin
  Result := Pos(';' + LowerCase(Part) + ';', ';' + LowerCase(StringReplace(Opt.OmitParts, ' ', '', [rfReplaceAll])) + ';') > 0;
end;

{ CSV dạng dọc (mỗi dòng = 1 người × 1 thư mục có quyền) – dễ lọc / pivot trong Excel }
function TPermMatrix.ShowsSize: Boolean;
begin
  Result := HasSize and not PermHidesCol(Opt, 'size');
end;

function TPermMatrix.SizeText(F: Integer): string;
begin
  Result := '';
  if ShowsSize and (F >= 0) and (F <= High(Folders)) and (Folders[F].Size >= 0) then
    Result := FmtSize(Folders[F].Size);
end;

procedure WritePermCsv(M: TPermMatrix; const FileName: string; Sep: Char);
var
  L: TStringList;
  r, f, g: Integer;
  c: TPermCell;
  fs: TFileStream;
  s: string;

  function Q(const S: string): string;
  begin
    Result := CsvField(S, Sep);
  end;

begin
  L := TStringList.Create;
  try
    L.Add(Q(_('Thư mục')) + Sep + Q('Level') + Sep + Q(_('Tài khoản')) + Sep + Q(_('Họ tên')) + Sep + Q(_('Phòng ban')) + Sep +
      Q(_('Loại')) + Sep + IfThen(PermUsesAlias(M.Opt), Q(_('Mã quyền (nhóm tự đặt)')) + Sep) + Q(_('Mã quyền (icacls)')) +
      Sep + Q(_('Chi tiết')) + Sep + Q(_('Level nguồn')) + Sep + Q(_('Đặt riêng')) + Sep +
      Q(_('Qua nhóm')) + Sep + Q(_('Ghi chú')) + IfThen(M.ShowsSize, Sep + Q(_('Dung lượng thư mục (byte)'))));
    for r := 0 to High(M.Rows) do
      for f := 0 to High(M.Folders) do
      begin
        c := M.Rows[r].Cells[f];
        if c.Code = '' then
          Continue;
        s := '';
        for g := 0 to High(M.Groups) do
          if (M.Groups[g].Note > 0) and (Pos(',' + IntToStr(M.Groups[g].Note) + ',', ',' + c.Notes + ',') > 0) then
            s := s + IfThen(s <> '', ', ') + M.Groups[g].Info.Account;
        L.Add(Q(M.Folders[f].Path) + Sep + IntToStr(M.Folders[f].Level) + Sep + Q(M.Rows[r].Info.Account) + Sep +
          Q(M.RowName(M.Rows[r])) + Sep + Q(M.Rows[r].Info.Dept) + Sep +
          Q(IfThen(M.Rows[r].Kind = rkImplicit, _('nhóm chung'), IfThen(M.Rows[r].Kind = rkGroup, _('nhóm'),
          IfThen(M.Rows[r].Kind = rkOrphan, _('không xác định'), _('người dùng'))))) + Sep +
          IfThen(PermUsesAlias(M.Opt), Q(PermShowCode(M.Opt, c.Code)) + Sep) + Q(c.Code) + Sep + Q(c.Detail) + Sep + IfThen(c.Level >= 0, IntToStr(c.Level), '') + Sep +
          IfThen(c.Direct, _('có'), '') + Sep + Q(s) + Sep + Q(M.Rows[r].Note) +
          IfThen(M.ShowsSize, Sep + IfThen(M.Folders[f].Size >= 0, IntToStr(M.Folders[f].Size), '')));
      end;
    fs := TFileStream.Create(FileName, fmCreate);
    try
      s := #$EF#$BB#$BF + L.Text;
      fs.WriteBuffer(s[1], Length(s));
    finally
      fs.Free;
    end;
  finally
    L.Free;
  end;
end;

end.
