{ tFolderAudit – Sắp xếp file theo quy tắc (lõi dùng chung GUI + dòng lệnh).
  Bộ quy tắc: các thư mục cần sắp xếp + danh sách quy tắc NẾU (điều kiện, VÀ / HOẶC) – THÌ (dời / chép / đổi tên /
  cách ly / Thùng rác / giữ nguyên). Mỗi file theo quy tắc khớp ĐẦU TIÊN. Lập kế hoạch trước (không đổi gì), chạy ghi nhật ký
  cùng định dạng với Sao chép & di chuyển → hoàn tác bằng UndoCopyRun. Theo dõi thư mục: TOrgWatcher (luồng nền). }
unit tfa_organize;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TOrgField = (ofName, ofExt, ofCategory, ofSize, ofModAge, ofCreAge, ofPath, ofAttr);
  TOrgOp = (ooIs, ooIsNot, ooContains, ooNotContains, ooStarts, ooEnds, ooGE, ooLT);
  TOrgOps = set of TOrgOp;
  TOrgAction = (oaMove, oaCopy, oaRename, oaQuarantine, oaRecycle, oaKeep);
  TOrgConflict = (ocSkip, ocRename, ocReplace);

  TOrgCond = record
    Field: TOrgField;
    Op: TOrgOp;
    Value: string;
  end;
  TOrgConds = array of TOrgCond;

  TOrgRule = record
    Name: string;
    Enabled: Boolean;
    MatchAll: Boolean;        // True = VÀ (mọi điều kiện), False = HOẶC (một điều kiện)
    Conds: TOrgConds;
    Action: TOrgAction;
    Target: string;           // dời / chép: thư mục (mẫu, tương đối = trong thư mục đang sắp xếp); đổi tên: mẫu tên
  end;
  TOrgRules = array of TOrgRule;

  TOrgSet = record
    Name: string;
    Folders: TStringArray;
    Recurse: Boolean;
    Conflict: TOrgConflict;
    RemoveEmpty: Boolean;     // dời xong thì xoá thư mục con rỗng (trong thư mục đang sắp xếp)
    Watch: Boolean;           // đang theo dõi (GUI tự bật lại khi mở app)
    Rules: TOrgRules;
  end;

  TOrgKind = (okDo, okRenamed, okReplace, okConflict, okKeep, okError);
  TOrgState = (osPending, osDone, osFailed, osSkippedRun);

  TOrgItem = record
    Rule: Integer;
    Action: TOrgAction;
    Kind: TOrgKind;
    Root: string;             // thư mục đang sắp xếp chứa file
    Src, Dst: string;
    Size: Int64;
    MTime: TDateTime;
    State: TOrgState;
    Note: string;
  end;

  TOrgPlan = class
  public
    OSet: TOrgSet;
    Items: array of TOrgItem;
    Count: Integer;
    Errors: TStringList;
    NFiles: Integer;          // số file đã xét
    NAction, NKeep, NConflict, NNoRule: Integer;
    Bytes: Int64;
    RuleHits: array of Integer;
    constructor Create;
    destructor Destroy; override;
    procedure Add(const It: TOrgItem);
  end;

  TOrgProgress = procedure(Done, Total: Integer; const Path: string; var Cancel: Boolean) of object;

  TOrgRunStats = record
    Done, Failed, Skipped: Integer;
    Bytes: Int64;
    ElapsedMs: Int64;
    LogFile, QuarDir: string;
    Cancelled: Boolean;
  end;

function DefaultOrgSet: TOrgSet;
function NewOrgRule: TOrgRule;
function OrgFieldName(F: TOrgField): string;
function OrgOpName(F: TOrgField; O: TOrgOp): string;
function OrgOpsFor(F: TOrgField): TOrgOps;
function OrgActionName(A: TOrgAction): string;
function OrgConflictName(C: TOrgConflict): string;
function OrgKindName(K: TOrgKind): string;
// mô tả dễ đọc: "NẾU đuôi là pdf VÀ … THÌ dời vào Tài liệu\{year}"
function OrgCondText(const C: TOrgCond): string;
function OrgRuleText(const R: TOrgRule): string;
{ kiểm tra; '' = hợp lệ }
function OrgRuleProblem(const R: TOrgRule): string;
function OrgSetProblem(const S: TOrgSet): string;
// mẫu đường dẫn / tên: {year} {month} {day} {date} {name} {ext} {category} {folder}
function OrgExpand(const Tpl, FilePath: string; MTime: TDateTime): string;
function OrgTokensHint: string;
{ lập kế hoạch – không thay đổi gì. StableSec > 0: bỏ qua file vừa sửa (đang ghi) trong StableSec giây }
function BuildOrgPlan(const S: TOrgSet; Progress: TOrgProgress = nil; StableSec: Integer = 0): TOrgPlan;
function RunOrgPlan(P: TOrgPlan; Progress: TOrgProgress = nil; OwnerWnd: THandle = 0): TOrgRunStats;
procedure WriteOrgPlanCsv(P: TOrgPlan; const FileName: string; Sep: Char = ';');
function OrgLogDir: string;

{ mẫu dựng sẵn }
function OrgPresetCount: Integer;
function OrgPresetName(I: Integer): string;
function OrgPresetRules(I: Integer): TOrgRules;

{ lưu / đọc bộ quy tắc (<thư mục cấu hình>\organize.ini) }
procedure ListOrgSets(Names: TStrings);
function LoadOrgSet(const Name: string; out S: TOrgSet): Boolean;
procedure SaveOrgSet(const S: TOrgSet);
procedure DeleteOrgSet(const Name: string);
procedure SetOrgWatch(const Name: string; On: Boolean);
function OrgSetsFile: string;
function OrgSetCommand(const Name: string): string;
function OrgSetTaskName(const Name: string): string;

type
  { theo dõi thư mục: có thay đổi → chờ lắng (Debounce giây) → lập kế hoạch + chạy (bỏ qua file vừa sửa < Stable giây) }
  TOrgBatchEvent = procedure(const SetName: string; const Stats: TOrgRunStats; NActions: Integer) of object;

  TOrgWatcher = class(TThread)
  private
    FSet: TOrgSet;
    FStats: TOrgRunStats;
    FN: Integer;
    procedure DoBatch;
  protected
    procedure Execute; override;
  public
    Debounce, Stable, PollSec: Integer;
    OnBatch: TOrgBatchEvent;
    SyncEvents: Boolean;      // GUI: Synchronize; dòng lệnh: gọi thẳng
    LastRun: TDateTime;
    TotalDone, TotalFailed: Integer;
    constructor Create(const S: TOrgSet);
    property OrgSet: TOrgSet read FSet;
  end;

implementation

uses
  Math, StrUtils, DateUtils, IniFiles, tfa_copy, tfa_dupact, tfa_dup, tfa_find, tfa_report, tfa_fmt, tfa_sys,
  tfa_scan, tfa_profiles, tfa_i18n
  {$IFDEF WINDOWS}, Windows{$ENDIF};

{ ---------- tên ---------- }

function DefaultOrgSet: TOrgSet;
begin
  Result := Default(TOrgSet);
  Result.Recurse := False;
  Result.Conflict := ocRename;
  Result.RemoveEmpty := False;
end;

function NewOrgRule: TOrgRule;
begin
  Result := Default(TOrgRule);
  Result.Enabled := True;
  Result.MatchAll := True;
  Result.Action := oaMove;
  SetLength(Result.Conds, 1);
  Result.Conds[0].Field := ofExt;
  Result.Conds[0].Op := ooIs;
end;

function OrgFieldName(F: TOrgField): string;
begin
  case F of
    ofName: Result := _('Tên file');
    ofExt: Result := _('Đuôi file');
    ofCategory: Result := _('Loại file');
    ofSize: Result := _('Dung lượng');
    ofModAge: Result := _('Ngày sửa');
    ofCreAge: Result := _('Ngày tạo');
    ofPath: Result := _('Thư mục chứa');
  else
    Result := _('Thuộc tính');
  end;
end;

function OrgOpsFor(F: TOrgField): TOrgOps;
begin
  case F of
    ofName, ofPath: Result := [ooIs, ooIsNot, ooContains, ooNotContains, ooStarts, ooEnds];
    ofExt, ofCategory, ofAttr: Result := [ooIs, ooIsNot];
  else
    Result := [ooGE, ooLT];
  end;
end;

function OrgOpName(F: TOrgField; O: TOrgOp): string;
begin
  case O of
    ooIs:
      if F = ofAttr then Result := _('có') else if F = ofName then Result := _('khớp mẫu') else Result := _('là');
    ooIsNot:
      if F = ofAttr then Result := _('không có') else if F = ofName then Result := _('không khớp mẫu') else Result := _('không là');
    ooContains: Result := _('chứa');
    ooNotContains: Result := _('không chứa');
    ooStarts: Result := _('bắt đầu bằng');
    ooEnds: Result := _('kết thúc bằng');
    ooGE:
      if F in [ofModAge, ofCreAge] then Result := _('cũ hơn (ngày)') else Result := _('từ (≥)');
  else
    if F in [ofModAge, ofCreAge] then Result := _('trong vòng (ngày)') else Result := _('dưới (<)');
  end;
end;

function OrgActionName(A: TOrgAction): string;
begin
  case A of
    oaMove: Result := _('Dời vào thư mục');
    oaCopy: Result := _('Chép vào thư mục');
    oaRename: Result := _('Đổi tên');
    oaQuarantine: Result := _('Dời vào cách ly');
    oaRecycle: Result := _('Chuyển vào Thùng rác');
  else
    Result := _('Giữ nguyên (ngoại lệ)');
  end;
end;

function OrgConflictName(C: TOrgConflict): string;
begin
  case C of
    ocSkip: Result := _('Bỏ qua, để nguyên file');
    ocRename: Result := _('Đổi tên – thêm (2), (3)…');
  else
    Result := _('Thay bản ở đích (cất bản cũ vào cách ly)');
  end;
end;

function OrgKindName(K: TOrgKind): string;
begin
  case K of
    okDo: Result := '';
    okRenamed: Result := _('trùng tên → đổi tên');
    okReplace: Result := _('trùng tên → thay bản cũ');
    okConflict: Result := _('trùng tên → bỏ qua');
    okKeep: Result := _('giữ nguyên');
  else
    Result := _('lỗi');
  end;
end;

function CatValueName(const V: string): string;
begin
  Result := CatName(EnsureRange(StrToIntDef(V, 0), 0, CatCount - 1));
end;

function OrgCondText(const C: TOrgCond): string;
var
  v: string;
begin
  v := C.Value;
  if C.Field = ofCategory then
    v := CatValueName(v);
  if C.Field in [ofModAge, ofCreAge] then
    Result := OrgFieldName(C.Field) + ' ' + IfThen(C.Op = ooGE, _('cách đây ≥ %s ngày'), _('cách đây < %s ngày'))
  else
    Result := OrgFieldName(C.Field) + ' ' + OrgOpName(C.Field, C.Op) + ' ' + v;
  if C.Field in [ofModAge, ofCreAge] then
    Result := Format(Result, [Trim(v)]);
end;

function OrgRuleText(const R: TOrgRule): string;
var
  i: Integer;
begin
  Result := _('NẾU') + ' ';
  if Length(R.Conds) = 0 then
    Result := Result + _('mọi file')
  else
    for i := 0 to High(R.Conds) do
    begin
      if i > 0 then
        Result := Result + ' ' + IfThen(R.MatchAll, _('VÀ'), _('HOẶC')) + ' ';
      Result := Result + OrgCondText(R.Conds[i]);
    end;
  Result := Result + ' ' + _('THÌ') + ' ' + LowerCase(OrgActionName(R.Action));
  if R.Action in [oaMove, oaCopy, oaRename] then
    Result := Result + ' ' + R.Target;
end;

function OrgRuleProblem(const R: TOrgRule): string;
var
  i: Integer;
  m: LongWord;
begin
  Result := '';
  for i := 0 to High(R.Conds) do
    with R.Conds[i] do
    begin
      if not (Op in OrgOpsFor(Field)) then
        Exit(_('Phép so không hợp với trường: ') + OrgFieldName(Field));
      if (Trim(Value) = '') and (Field <> ofCategory) then
        Exit(_('Điều kiện chưa có giá trị: ') + OrgFieldName(Field));
      case Field of
        ofSize:
          if ParseSizeText(Value, -1) < 0 then
            Exit(_('Dung lượng không hiểu (VD 500 KB, 10 MB, 2 GB): ') + Value);
        ofModAge, ofCreAge:
          if StrToIntDef(Trim(Value), -1) < 0 then
            Exit(_('Số ngày không hợp lệ: ') + Value);
        ofAttr:
          if not ParseAttrLetters(Value, m) then
            Exit(_('Thuộc tính không hiểu (R H S A …): ') + Value);
      end;
    end;
  if (R.Action in [oaMove, oaCopy, oaRename]) and (Trim(R.Target) = '') then
    Exit(IfThen(R.Action = oaRename, _('Chưa có mẫu tên mới.'), _('Chưa có thư mục đích.')));
  if (R.Action = oaRename) and ((Pos('\', R.Target) > 0) or (Pos('/', R.Target) > 0)) then
    Exit(_('Mẫu tên mới không được chứa \ hoặc / – muốn đổi chỗ thì dùng Dời vào thư mục.'));
end;

function OrgSetProblem(const S: TOrgSet): string;
var
  i, n: Integer;
  e: string;
begin
  if Length(S.Folders) = 0 then
    Exit(_('Chưa có thư mục cần sắp xếp.'));
  for i := 0 to High(S.Folders) do
    if not DirectoryExists(S.Folders[i]) then
      Exit(_('Không thấy thư mục: ') + S.Folders[i]);
  n := 0;
  for i := 0 to High(S.Rules) do
    if S.Rules[i].Enabled then
    begin
      Inc(n);
      e := OrgRuleProblem(S.Rules[i]);
      if e <> '' then
        Exit(Format(_('Quy tắc %d: '), [i + 1]) + e);
    end;
  if n = 0 then
    Exit(_('Chưa có quy tắc nào đang bật.'));
  Result := '';
end;

{ ---------- mẫu ---------- }

function OrgTokensHint: string;
begin
  Result := _('Mẫu: {year} năm · {month} tháng · {day} ngày · {date} yyyy-mm-dd (theo ngày sửa) · {name} tên không đuôi · ') +
    _('{ext} đuôi · {category} loại file · {folder} thư mục đang chứa file');
end;

function OrgExpand(const Tpl, FilePath: string; MTime: TDateTime): string;
var
  e: string;

  procedure R(const Tok, V: string);
  begin
    Result := StringReplace(Result, Tok, V, [rfReplaceAll, rfIgnoreCase]);
  end;

begin
  Result := Tpl;
  e := ExtOf(FilePath);
  R('{year}', FormatDateTime('yyyy', MTime));
  R('{month}', FormatDateTime('mm', MTime));
  R('{day}', FormatDateTime('dd', MTime));
  R('{date}', FormatDateTime('yyyy-mm-dd', MTime));
  R('{name}', ChangeFileExt(ExtractFileName(FilePath), ''));
  R('{ext}', IfThen(e <> '', LowerCase(e), _('khong-duoi')));
  R('{category}', SafeFileName(FileCategory(e)));
  R('{folder}', ExtractFileName(ExtractFileDir(FilePath)));
end;

{ ---------- khớp điều kiện ---------- }

{$IFDEF WINDOWS}
function FileTimeToDT(const FT: TFileTime): TDateTime;
var
  lt: TFileTime;
  st: TSystemTime;
begin
  Result := 0;
  if FileTimeToLocalFileTime(FT, lt) and FileTimeToSystemTime(lt, st) then
    Result := SystemTimeToDateTime(st);
end;
{$ENDIF}

type
  TOrgFile = record
    Path, Name, RelDir: string;
    Size: Int64;
    MTime, CTime: TDateTime;
    Attr: LongWord;
  end;

function SplitVals(const V: string): TStringArray;
var
  p: TStringArray;
  i: Integer;
  x: string;
begin
  Result := nil;
  p := V.Split([';', ',']);
  for i := 0 to High(p) do
  begin
    x := Trim(p[i]);
    if (x <> '') and (x[1] = '.') then
      Delete(x, 1, 1);
    if x <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := LowerCase(x);
    end;
  end;
end;

function CondMatch(const C: TOrgCond; const F: TOrgFile; RefDate: TDateTime): Boolean;
var
  s, v: string;
  vals: TStringArray;
  i: Integer;
  n: Int64;
  m: LongWord;
  d: Double;
begin
  Result := False;
  case C.Field of
    ofName, ofPath:
      begin
        if C.Field = ofName then
          s := LowerCase(F.Name)
        else
          s := LowerCase(F.RelDir);
        v := LowerCase(Trim(C.Value));
        case C.Op of
          ooIs, ooIsNot:
            begin
              vals := SplitVals(C.Value);
              for i := 0 to High(vals) do
                if WildMatch(vals[i], s) then
                begin
                  Result := True;
                  Break;
                end;
              if C.Op = ooIsNot then
                Result := not Result;
            end;
          ooContains: Result := Pos(v, s) > 0;
          ooNotContains: Result := Pos(v, s) = 0;
          ooStarts: Result := AnsiStartsStr(v, s);
          ooEnds: Result := AnsiEndsStr(v, s);
        end;
      end;
    ofExt:
      begin
        s := LowerCase(ExtOf(F.Name));
        vals := SplitVals(C.Value);
        for i := 0 to High(vals) do
          if (vals[i] = s) or ((vals[i] = '-') and (s = '')) or WildMatch(vals[i], s) then
          begin
            Result := True;
            Break;
          end;
        if C.Op = ooIsNot then
          Result := not Result;
      end;
    ofCategory:
      begin
        Result := CatIndex(ExtOf(F.Name)) = StrToIntDef(C.Value, -1);
        if C.Op = ooIsNot then
          Result := not Result;
      end;
    ofSize:
      begin
        n := ParseSizeText(C.Value, 0);
        if C.Op = ooGE then
          Result := F.Size >= n
        else
          Result := F.Size < n;
      end;
    ofModAge, ofCreAge:
      begin
        if C.Field = ofModAge then
          d := RefDate - F.MTime
        else
          d := RefDate - F.CTime;
        n := StrToIntDef(Trim(C.Value), 0);
        if C.Op = ooGE then
          Result := d >= n
        else
          Result := d < n;
      end;
    ofAttr:
      begin
        if ParseAttrLetters(C.Value, m) then
          Result := (F.Attr and m) = m;
        if C.Op = ooIsNot then
          Result := not Result;
      end;
  end;
end;

function RuleMatch(const R: TOrgRule; const F: TOrgFile; RefDate: TDateTime): Boolean;
var
  i: Integer;
begin
  if Length(R.Conds) = 0 then
    Exit(True);
  for i := 0 to High(R.Conds) do
    if CondMatch(R.Conds[i], F, RefDate) then
    begin
      if not R.MatchAll then
        Exit(True);
    end
    else if R.MatchAll then
      Exit(False);
  Result := R.MatchAll;
end;

{ ---------- kế hoạch ---------- }

constructor TOrgPlan.Create;
begin
  inherited Create;
  Errors := TStringList.Create;
end;

destructor TOrgPlan.Destroy;
begin
  Errors.Free;
  inherited Destroy;
end;

procedure TOrgPlan.Add(const It: TOrgItem);
begin
  if Count >= Length(Items) then
    SetLength(Items, Max(64, Count * 2));
  Items[Count] := It;
  Inc(Count);
end;

function SameP(const A, B: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := SameText(ExcludeTrailingPathDelimiter(A), ExcludeTrailingPathDelimiter(B));
  {$ELSE}
  Result := ExcludeTrailingPathDelimiter(A) = ExcludeTrailingPathDelimiter(B);
  {$ENDIF}
end;

function NextFreeName(const Dst: string; Taken: TStringList): string;
var
  n: Integer;
  base, ext: string;
begin
  ext := ExtractFileExt(Dst);
  base := Copy(Dst, 1, Length(Dst) - Length(ext));
  n := 2;
  repeat
    Result := base + ' (' + IntToStr(n) + ')' + ext;
    Inc(n);
  until not PathExists(Result) and (Taken.IndexOf(Result) < 0);
end;

function BuildOrgPlan(const S: TOrgSet; Progress: TOrgProgress; StableSec: Integer): TOrgPlan;
var
  refDate: TDateTime;
  cancel: Boolean;
  taken: TStringList;     // đích đã dùng trong kế hoạch (tránh 2 file cùng về một tên)
  quarBase: string;
  fi: Integer;
  root: string;

  procedure Consider(const F: TOrgFile);
  var
    r: Integer;
    it: TOrgItem;
    rule: TOrgRule;
    tgt: string;
  begin
    Inc(Result.NFiles);
    if Assigned(Progress) and (Result.NFiles mod 200 = 0) then
      Progress(Result.NFiles, 0, F.Path, cancel);
    for r := 0 to High(S.Rules) do
    begin
      rule := S.Rules[r];
      if not rule.Enabled or not RuleMatch(rule, F, refDate) then
        Continue;
      Inc(Result.RuleHits[r]);
      it := Default(TOrgItem);
      it.Rule := r;
      it.Action := rule.Action;
      it.Root := root;
      it.Src := F.Path;
      it.Size := F.Size;
      it.MTime := F.MTime;
      it.Kind := okDo;
      case rule.Action of
        oaKeep:
          begin
            Inc(Result.NKeep);
            Exit;    // ngoại lệ: không ghi vào kế hoạch cho gọn
          end;
        oaMove, oaCopy:
          begin
            tgt := Trim(OrgExpand(rule.Target, F.Path, F.MTime));
            tgt := SetDirSeparators(tgt);
            if not ((Length(tgt) > 1) and ((tgt[1] = PathDelim) or (tgt[2] = ':'))) then
              tgt := IncludeTrailingPathDelimiter(root) + tgt;
            tgt := ExpandFileName(tgt);
            it.Dst := IncludeTrailingPathDelimiter(tgt) + F.Name;
          end;
        oaRename:
          begin
            tgt := Trim(OrgExpand(rule.Target, F.Path, F.MTime));
            if ExtOf(F.Name) <> '' then
              if not AnsiEndsText('.' + ExtOf(F.Name), tgt) then
                tgt := tgt + '.' + ExtOf(F.Name);
            it.Dst := IncludeTrailingPathDelimiter(ExtractFileDir(F.Path)) + SafeFileName(tgt);
          end;
        oaQuarantine:
          it.Dst := IncludeTrailingPathDelimiter(quarBase) + '…' + PathDelim +
            Copy(F.Path, Length(IncludeTrailingPathDelimiter(root)) + 1, MaxInt);
        oaRecycle:
          it.Dst := '';
      end;
      // đã đúng chỗ (VD chạy lại sau khi đã sắp xếp) → không làm gì
      if (rule.Action in [oaMove, oaCopy, oaRename]) and SameP(it.Dst, F.Path) then
        Exit;
      if (rule.Action in [oaMove, oaCopy, oaRename]) and
        ((not SameText(it.Dst, F.Path) and PathExists(it.Dst)) or (taken.IndexOf(it.Dst) >= 0)) then
      begin
        // chép lại file giống hệt (cùng dung lượng + ngày sửa) → bỏ qua
        if (rule.Action = oaCopy) and FileExists(it.Dst) and (FileSizeOf(it.Dst) = F.Size) and
          (Abs(FileTimeOf(it.Dst) - F.MTime) < 2 / SecsPerDay) then
          Exit;
        case S.Conflict of
          ocSkip:
            begin
              it.Kind := okConflict;
              Inc(Result.NConflict);
            end;
          ocRename:
            begin
              it.Dst := NextFreeName(it.Dst, taken);
              it.Kind := okRenamed;
            end;
          ocReplace:
            if taken.IndexOf(it.Dst) >= 0 then
            begin
              it.Dst := NextFreeName(it.Dst, taken);
              it.Kind := okRenamed;
            end
            else
              it.Kind := okReplace;
        end;
      end;
      if it.Kind <> okConflict then
      begin
        Inc(Result.NAction);
        Inc(Result.Bytes, F.Size);
        if it.Dst <> '' then
          taken.Add(it.Dst);
      end;
      Result.Add(it);
      Exit;
    end;
    Inc(Result.NNoRule);
  end;

  procedure Walk(const Dir, RelDir: string);
  var
    sr: TSearchRec;
    f: TOrgFile;
    subs: TStringList;
    i: Integer;
  begin
    if cancel then
      Exit;
    subs := TStringList.Create;
    try
      if FindFirst(IncludeTrailingPathDelimiter(Dir) + AllFilesMask, faAnyFile, sr) = 0 then
      try
        repeat
          if (sr.Name = '.') or (sr.Name = '..') then
            Continue;
          if (sr.Attr and faDirectory) <> 0 then
          begin
            // bỏ qua liên kết thư mục / reparse point và thư mục cách ly của tFolderAudit
            if ((sr.Attr and faSymLink) = 0) and not SameText(sr.Name, 'tFolderAudit-CachLy') then
              subs.Add(sr.Name);
            Continue;
          end;
          if AnsiEndsText('.tfa-part', sr.Name) then
            Continue;
          f.Path := IncludeTrailingPathDelimiter(Dir) + sr.Name;
          f.Name := sr.Name;
          f.RelDir := RelDir;
          f.Size := sr.Size;
          f.MTime := sr.TimeStamp;
          f.CTime := f.MTime;
          f.Attr := LongWord(sr.Attr);
          {$IFDEF WINDOWS}
          f.CTime := FileTimeToDT(sr.FindData.ftCreationTime);
          f.Attr := sr.FindData.dwFileAttributes;
          {$ENDIF}
          if (StableSec > 0) and ((refDate - f.MTime) * SecsPerDay < StableSec) then
            Continue;
          Consider(f);
        until cancel or (FindNext(sr) <> 0);
      finally
        SysUtils.FindClose(sr);
      end
      else if not DirectoryExists(Dir) then
        Result.Errors.Add(_('Không đọc được thư mục: ') + Dir);
      if S.Recurse then
        for i := 0 to subs.Count - 1 do
          Walk(IncludeTrailingPathDelimiter(Dir) + subs[i], IfThen(RelDir <> '', RelDir + PathDelim, '') + subs[i]);
    finally
      subs.Free;
    end;
  end;

begin
  Result := TOrgPlan.Create;
  Result.OSet := S;
  Result.OSet.Folders := Copy(S.Folders);
  for fi := 0 to High(Result.OSet.Folders) do
    Result.OSet.Folders[fi] := ExcludeTrailingPathDelimiter(ExpandFileName(Result.OSet.Folders[fi]));
  SetLength(Result.RuleHits, Length(S.Rules));
  refDate := Now;
  cancel := False;
  taken := TStringList.Create;
  {$IFDEF WINDOWS}
  taken.CaseSensitive := False;
  {$ELSE}
  taken.CaseSensitive := True;
  {$ENDIF}
  taken.Sorted := True;
  taken.Duplicates := dupIgnore;
  try
    for fi := 0 to High(Result.OSet.Folders) do
    begin
      root := Result.OSet.Folders[fi];
      quarBase := CopyQuarBase(root);
      Walk(root, '');
    end;
  finally
    taken.Free;
  end;
  SetLength(Result.Items, Result.Count);
  if Assigned(Progress) then
    Progress(Result.NFiles, Result.NFiles, '', cancel);
end;

{ ---------- chạy ---------- }

function OrgLogDir: string;
begin
  Result := ConfigDir + 'organize-log' + PathDelim;
end;

function RunOrgPlan(P: TOrgPlan; Progress: TOrgProgress; OwnerWnd: THandle): TOrgRunStats;
var
  lg: TStringList;
  t0: QWord;
  cancel: Boolean;
  i, total: Integer;
  stamp, quarDir, quarRoot: string;
  srcDirs: TStringList;

  procedure Log(const Act, Src, Dst: string; Size: Int64; MTime: TDateTime; const Res, Note: string);
  begin
    lg.Add(CsvField(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ';') + ';' + Act + ';' + CsvField(Src, ';') + ';' +
      CsvField(Dst, ';') + ';' + IntToStr(Size) + ';' + IfThen(MTime > 0, FormatDateTime('yyyy-mm-dd hh:nn:ss', MTime), '') +
      ';;' + Res + ';' + CsvField(Note, ';'));
  end;

  function QuarOf(const Root, Path: string): string;
  begin
    if quarDir = '' then
    begin
      quarRoot := Root;
      quarDir := IncludeTrailingPathDelimiter(CopyQuarBase(Root)) + stamp + '_' +
        SafeFileName(IfThen(P.OSet.Name <> '', P.OSet.Name, 'organize')) + PathDelim;
    end;
    Result := quarDir + IfThen(SameP(Root, quarRoot), '', SafeFileName(ExtractFileName(Root)) + PathDelim) +
      Copy(Path, Length(IncludeTrailingPathDelimiter(Root)) + 1, MaxInt);
  end;

  procedure EnsureDir(const D: string);
  var
    parent: string;
  begin
    if (D = '') or DirectoryExists(D) then
      Exit;
    parent := ExtractFileDir(ExcludeTrailingPathDelimiter(D));
    if (parent <> '') and (parent <> D) then
      EnsureDir(parent);
    if CreateDir(D) then
      Log('mkdir', '', D, 0, 0, 'OK', '');
  end;

  procedure Fail(var It: TOrgItem; const E: string);
  begin
    It.State := osFailed;
    It.Note := E;
    Inc(Result.Failed);
  end;

  function MoveFile(const Src, Dst: string; out E: string): Boolean;
  var
    e2: string;
  begin
    Result := MoveOne(Src, Dst, E);
    {$IFNDEF WINDOWS}
    // khác ổ / khác điểm gắn: chép rồi xoá nguồn
    if not Result and CopyFilePreserve(Src, Dst, e2) then
    begin
      if (FileSizeOf(Dst) = FileSizeOf(Src)) and DeleteOne(Src, e2) then
      begin
        E := '';
        Exit(True);
      end;
      DeleteOne(Dst, e2);
    end;
    {$ENDIF}
  end;

  procedure DoItem(var It: TOrgItem);
  var
    e, q: string;
    l: TStringList;
  begin
    if It.Kind = okConflict then
    begin
      It.State := osSkippedRun;
      Inc(Result.Skipped);
      Exit;
    end;
    if not FileExists(It.Src) then
    begin
      Fail(It, _('file không còn ở chỗ cũ'));
      Exit;
    end;
    // đích đã có file (mới xuất hiện sau khi lập kế hoạch) mà không phải "thay bản cũ" → đổi tên cho an toàn
    if (It.Dst <> '') and (It.Action in [oaMove, oaCopy, oaRename]) and PathExists(It.Dst) and (It.Kind <> okReplace) then
    begin
      if P.OSet.Conflict = ocSkip then
      begin
        It.State := osSkippedRun;
        It.Note := _('đích đã có');
        Inc(Result.Skipped);
        Exit;
      end;
      l := TStringList.Create;
      try
        It.Dst := NextFreeName(It.Dst, l);
      finally
        l.Free;
      end;
    end;
    case It.Action of
      oaMove, oaCopy, oaRename:
        begin
          EnsureDir(ExtractFileDir(It.Dst));
          if (It.Kind = okReplace) and PathExists(It.Dst) then
          begin
            q := QuarOf(It.Root, It.Dst);
            if not IsUnder(It.Dst, It.Root) then
              q := quarDir + '_' + PathDelim + ExtractFileName(It.Dst);
            if MoveOne(It.Dst, q, e) then
              Log('backup', It.Dst, q, FileSizeOf(q), 0, 'OK', '')
            else
            begin
              Log('backup', It.Dst, q, 0, 0, 'ERR', e);
              Fail(It, _('không cất được bản cũ: ') + e);
              Exit;
            end;
          end;
          if It.Action = oaCopy then
          begin
            if CopyFilePreserve(It.Src, It.Dst, e) then
            begin
              Log('copy', It.Src, It.Dst, It.Size, It.MTime, 'OK', '');
              It.State := osDone;
            end
            else
            begin
              Log('copy', It.Src, It.Dst, It.Size, It.MTime, 'ERR', e);
              Fail(It, e);
            end;
          end
          else if MoveFile(It.Src, It.Dst, e) then
          begin
            Log('move', It.Src, It.Dst, It.Size, It.MTime, 'OK', '');
            It.State := osDone;
            srcDirs.Add(ExtractFileDir(It.Src) + #1 + It.Root);
          end
          else
          begin
            Log('move', It.Src, It.Dst, It.Size, It.MTime, 'ERR', e);
            Fail(It, e);
          end;
        end;
      oaQuarantine:
        begin
          q := QuarOf(It.Root, It.Src);
          It.Dst := q;
          if MoveOne(It.Src, q, e) then
          begin
            Log('quarantine', It.Src, q, It.Size, It.MTime, 'OK', '');
            It.State := osDone;
            srcDirs.Add(ExtractFileDir(It.Src) + #1 + It.Root);
          end
          else
          begin
            Log('quarantine', It.Src, q, It.Size, It.MTime, 'ERR', e);
            Fail(It, e);
          end;
        end;
      oaRecycle:
        begin
          l := TStringList.Create;
          try
            l.Add(It.Src);
            if DeletePaths(l, True, OwnerWnd) and not FileExists(It.Src) then
            begin
              Log('recycle', It.Src, '', It.Size, It.MTime, 'OK', '');
              It.State := osDone;
              srcDirs.Add(ExtractFileDir(It.Src) + #1 + It.Root);
            end
            else
            begin
              Log('recycle', It.Src, '', It.Size, It.MTime, 'ERR', '');
              Fail(It, _('không chuyển được vào Thùng rác'));
            end;
          finally
            l.Free;
          end;
        end;
    end;
    if It.State = osDone then
    begin
      Inc(Result.Done);
      Inc(Result.Bytes, It.Size);
    end;
  end;

  // xoá thư mục con đã rỗng (không xoá thư mục gốc đang sắp xếp)
  procedure RemoveEmpty;
  var
    k: Integer;
    d, root: string;
    parts: TStringArray;
  begin
    srcDirs.Sorted := True;
    srcDirs.Duplicates := dupIgnore;
    for k := srcDirs.Count - 1 downto 0 do
    begin
      parts := srcDirs[k].Split([#1]);
      if Length(parts) < 2 then
        Continue;
      d := parts[0];
      root := parts[1];
      while IsUnder(d, root) and not SameP(d, root) do
      begin
        if not RemoveDir(d) then
          Break;
        Log('rmdir', d, '', 0, 0, 'OK', '');
        d := ExtractFileDir(d);
      end;
    end;
  end;

begin
  Result := Default(TOrgRunStats);
  t0 := GetTickCount64;
  cancel := False;
  quarDir := '';
  stamp := FormatDateTime('yyyymmdd-hhnnss', Now);
  ForceDirectories(OrgLogDir);
  Result.LogFile := OrgLogDir + stamp + '_' + SafeFileName(IfThen(P.OSet.Name <> '', P.OSet.Name, 'organize')) + '.csv';
  i := 2;
  while FileExists(Result.LogFile) do
  begin
    Result.LogFile := OrgLogDir + stamp + '-' + IntToStr(i) + '_' +
      SafeFileName(IfThen(P.OSet.Name <> '', P.OSet.Name, 'organize')) + '.csv';
    Inc(i);
  end;
  lg := TStringList.Create;
  srcDirs := TStringList.Create;
  try
    lg.Add(#$EF#$BB#$BF + 'time;action;src;dst;size;mtime;sha256;result;note');
    Log('start', string.Join(' | ', P.OSet.Folders), '', 0, 0, 'OK', P.OSet.Name);
    total := P.Count;
    for i := 0 to P.Count - 1 do
    begin
      if P.Items[i].State <> osPending then
        Continue;
      if Assigned(Progress) then
        Progress(i, total, P.Items[i].Src, cancel);
      if cancel then
        Break;
      DoItem(P.Items[i]);
      if (i mod 100 = 99) then
        try
          lg.SaveToFile(Result.LogFile);
        except
        end;
    end;
    if P.OSet.RemoveEmpty and not cancel then
      RemoveEmpty;
    Result.Cancelled := cancel;
    Result.QuarDir := quarDir;
    Result.ElapsedMs := GetTickCount64 - t0;
    Log('end', '', '', Result.Bytes, 0, IfThen(cancel, 'CANCEL', IfThen(Result.Failed > 0, 'ERR', 'OK')),
      Format('%d / %d / %d', [Result.Done, Result.Failed, Result.Skipped]));
    try
      lg.SaveToFile(Result.LogFile);
    except
    end;
  finally
    srcDirs.Free;
    lg.Free;
  end;
  if Assigned(Progress) then
    Progress(total, total, '', cancel);
end;

procedure WriteOrgPlanCsv(P: TOrgPlan; const FileName: string; Sep: Char);
var
  h: TStringList;
  i: Integer;
begin
  h := TStringList.Create;
  try
    h.Add(#$EF#$BB#$BF + CsvField(_('Quy tắc'), Sep) + Sep + CsvField(_('Thao tác'), Sep) + Sep + CsvField(_('File'), Sep) +
      Sep + CsvField(_('Đến'), Sep) + Sep + CsvField(_('Dung lượng (byte)'), Sep) + Sep + CsvField(_('Ngày sửa'), Sep) + Sep +
      CsvField(_('Ghi chú'), Sep));
    for i := 0 to P.Count - 1 do
      with P.Items[i] do
        h.Add(IntToStr(Rule + 1) + Sep + CsvField(OrgActionName(Action), Sep) + Sep + CsvField(Src, Sep) + Sep +
          CsvField(Dst, Sep) + Sep + IntToStr(Size) + Sep + FormatDateTime('yyyy-mm-dd hh:nn', MTime) + Sep +
          CsvField(Trim(OrgKindName(Kind) + ' ' + Note), Sep));
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

{ ---------- mẫu dựng sẵn ---------- }

function OrgPresetCount: Integer;
begin
  Result := 4;
end;

function OrgPresetName(I: Integer): string;
begin
  case I of
    0: Result := _('Xếp theo loại file (Tài liệu, Hình ảnh, Video…) – hợp cho Downloads');
    1: Result := _('Ảnh & video theo năm / tháng');
    2: Result := _('File cũ hơn 1 năm → Lưu trữ\năm');
  else
    Result := _('File tạm, nhật ký cũ hơn 30 ngày → Thùng rác');
  end;
end;

function Cond(F: TOrgField; O: TOrgOp; const V: string): TOrgCond;
begin
  Result.Field := F;
  Result.Op := O;
  Result.Value := V;
end;

function Rule(const N: string; All: Boolean; const C: array of TOrgCond; A: TOrgAction; const T: string): TOrgRule;
var
  i: Integer;
begin
  Result := NewOrgRule;
  Result.Name := N;
  Result.MatchAll := All;
  SetLength(Result.Conds, Length(C));
  for i := 0 to High(C) do
    Result.Conds[i] := C[i];
  Result.Action := A;
  Result.Target := T;
end;

function OrgPresetRules(I: Integer): TOrgRules;
var
  k: Integer;
  ci: Integer;
begin
  Result := nil;
  case I of
    0:
      begin
        // ngoại lệ: file đang tải dở
        SetLength(Result, 1);
        Result[0] := Rule(_('File đang tải dở'), False, [Cond(ofExt, ooIs, 'crdownload;part;partial;tmp;download')],
          oaKeep, '');
        for k := 0 to CatCount - 2 do
        begin
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)] := Rule(CatName(k), True, [Cond(ofCategory, ooIs, IntToStr(k))], oaMove, '{category}');
        end;
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := Rule(_('Khác'), True, [Cond(ofCategory, ooIs, IntToStr(CatCount - 1))], oaMove, '{category}');
      end;
    1:
      begin
        ci := -1;
        for k := 0 to CatCount - 1 do
          if CatIndex('jpg') = k then
            ci := k;
        SetLength(Result, 2);
        Result[0] := Rule(_('Ảnh'), False, [Cond(ofCategory, ooIs, IntToStr(ci)), Cond(ofExt, ooIs, 'heic;raw;cr2;nef;arw;dng')],
          oaMove, IncludeTrailingPathDelimiter(_('Ảnh')) + '{year}' + PathDelim + '{month}');
        Result[1] := Rule(_('Video'), True, [Cond(ofCategory, ooIs, IntToStr(CatIndex('mp4')))],
          oaMove, IncludeTrailingPathDelimiter(_('Video')) + '{year}' + PathDelim + '{month}');
      end;
    2:
      begin
        SetLength(Result, 1);
        Result[0] := Rule(_('Cũ hơn 1 năm'), True, [Cond(ofModAge, ooGE, '365')], oaMove,
          IncludeTrailingPathDelimiter(_('Lưu trữ')) + '{year}');
      end;
  else
    SetLength(Result, 1);
    Result[0] := Rule(_('Tạm & nhật ký cũ'), True, [Cond(ofExt, ooIs, 'tmp;temp;log;bak;old;dmp'), Cond(ofModAge, ooGE, '30')],
      oaRecycle, '');
  end;
end;

{ ---------- lưu / đọc ---------- }

function OrgSetsFile: string;
begin
  Result := ConfigDir + 'organize.ini';
end;

function Esc(const S: string): string;
begin
  Result := StringReplace(S, '%', '%25', [rfReplaceAll]);
  Result := StringReplace(Result, '|', '%7C', [rfReplaceAll]);
  Result := StringReplace(Result, #9, '%09', [rfReplaceAll]);
  Result := StringReplace(Result, #13, '', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
end;

function Unesc(const S: string): string;
begin
  Result := StringReplace(S, '%09', #9, [rfReplaceAll]);
  Result := StringReplace(Result, '%7C', '|', [rfReplaceAll]);
  Result := StringReplace(Result, '%25', '%', [rfReplaceAll]);
end;

procedure ListOrgSets(Names: TStrings);
var
  ini: TMemIniFile;
  secs: TStringList;
  i: Integer;
begin
  Names.Clear;
  if not FileExists(OrgSetsFile) then
    Exit;
  ini := TMemIniFile.Create(OrgSetsFile);
  secs := TStringList.Create;
  try
    ini.ReadSections(secs);
    for i := 0 to secs.Count - 1 do
      if AnsiStartsStr('set:', secs[i]) then
        Names.Add(Copy(secs[i], 5, MaxInt));
  finally
    secs.Free;
    ini.Free;
  end;
end;

function LoadOrgSet(const Name: string; out S: TOrgSet): Boolean;
var
  ini: TMemIniFile;
  sec, v: string;
  n, i, k: Integer;
  parts, cp: TStringArray;
begin
  S := DefaultOrgSet;
  Result := False;
  if not FileExists(OrgSetsFile) then
    Exit;
  ini := TMemIniFile.Create(OrgSetsFile);
  try
    sec := 'set:' + Name;
    if not ini.SectionExists(sec) then
      Exit;
    S.Name := Name;
    parts := ini.ReadString(sec, 'folders', '').Split(['|']);
    S.Folders := nil;
    for i := 0 to High(parts) do
      if Trim(parts[i]) <> '' then
      begin
        SetLength(S.Folders, Length(S.Folders) + 1);
        S.Folders[High(S.Folders)] := Trim(Unesc(parts[i]));
      end;
    S.Recurse := ini.ReadBool(sec, 'recurse', False);
    S.Conflict := TOrgConflict(EnsureRange(ini.ReadInteger(sec, 'conflict', 1), 0, Ord(High(TOrgConflict))));
    S.RemoveEmpty := ini.ReadBool(sec, 'removeempty', False);
    S.Watch := ini.ReadBool(sec, 'watch', False);
    n := ini.ReadInteger(sec, 'rules', 0);
    SetLength(S.Rules, n);
    for i := 0 to n - 1 do
      with S.Rules[i] do
      begin
        v := 'rule' + IntToStr(i + 1) + '.';
        Name := Unesc(ini.ReadString(sec, v + 'name', ''));
        Enabled := ini.ReadBool(sec, v + 'on', True);
        MatchAll := ini.ReadBool(sec, v + 'all', True);
        Action := TOrgAction(EnsureRange(ini.ReadInteger(sec, v + 'action', 0), 0, Ord(High(TOrgAction))));
        Target := Unesc(ini.ReadString(sec, v + 'target', ''));
        parts := ini.ReadString(sec, v + 'conds', '').Split(['|']);
        Conds := nil;
        for k := 0 to High(parts) do
        begin
          cp := parts[k].Split([#9]);
          if Length(cp) < 2 then
            Continue;
          SetLength(Conds, Length(Conds) + 1);
          Conds[High(Conds)].Field := TOrgField(EnsureRange(StrToIntDef(cp[0], 0), 0, Ord(High(TOrgField))));
          Conds[High(Conds)].Op := TOrgOp(EnsureRange(StrToIntDef(cp[1], 0), 0, Ord(High(TOrgOp))));
          if Length(cp) > 2 then
            Conds[High(Conds)].Value := Unesc(cp[2]);
        end;
      end;
    Result := True;
  finally
    ini.Free;
  end;
end;

procedure SaveOrgSet(const S: TOrgSet);
var
  ini: TMemIniFile;
  sec, v, c: string;
  i, k: Integer;
  f: TStringArray;
begin
  ForceDirectories(ConfigDir);
  ini := TMemIniFile.Create(OrgSetsFile);
  try
    sec := 'set:' + S.Name;
    ini.EraseSection(sec);
    SetLength(f, Length(S.Folders));
    for i := 0 to High(S.Folders) do
      f[i] := Esc(S.Folders[i]);
    ini.WriteString(sec, 'folders', string.Join('|', f));
    ini.WriteBool(sec, 'recurse', S.Recurse);
    ini.WriteInteger(sec, 'conflict', Ord(S.Conflict));
    ini.WriteBool(sec, 'removeempty', S.RemoveEmpty);
    ini.WriteBool(sec, 'watch', S.Watch);
    ini.WriteInteger(sec, 'rules', Length(S.Rules));
    for i := 0 to High(S.Rules) do
      with S.Rules[i] do
      begin
        v := 'rule' + IntToStr(i + 1) + '.';
        ini.WriteString(sec, v + 'name', Esc(Name));
        ini.WriteBool(sec, v + 'on', Enabled);
        ini.WriteBool(sec, v + 'all', MatchAll);
        ini.WriteInteger(sec, v + 'action', Ord(Action));
        ini.WriteString(sec, v + 'target', Esc(Target));
        c := '';
        for k := 0 to High(Conds) do
          c := c + IfThen(k > 0, '|', '') + IntToStr(Ord(Conds[k].Field)) + #9 + IntToStr(Ord(Conds[k].Op)) + #9 +
            Esc(Conds[k].Value);
        ini.WriteString(sec, v + 'conds', c);
      end;
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

procedure DeleteOrgSet(const Name: string);
var
  ini: TMemIniFile;
begin
  if not FileExists(OrgSetsFile) then
    Exit;
  ini := TMemIniFile.Create(OrgSetsFile);
  try
    ini.EraseSection('set:' + Name);
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

procedure SetOrgWatch(const Name: string; On: Boolean);
var
  ini: TMemIniFile;
begin
  ini := TMemIniFile.Create(OrgSetsFile);
  try
    if ini.SectionExists('set:' + Name) then
    begin
      ini.WriteBool('set:' + Name, 'watch', On);
      IniSaveAtomic(ini);
    end;
  finally
    ini.Free;
  end;
end;

function OrgSetCommand(const Name: string): string;
begin
  Result := '"' + CliExe + '" --organize "' + Name + '"';
end;

function OrgSetTaskName(const Name: string): string;
begin
  Result := 'tFolderAudit\' + _('Sắp xếp') + ' - ' + StringReplace(Name, '\', '-', [rfReplaceAll]);
end;

{ ---------- theo dõi thư mục ---------- }

constructor TOrgWatcher.Create(const S: TOrgSet);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FSet := S;
  FSet.Folders := Copy(S.Folders);
  FSet.Rules := Copy(S.Rules);
  Debounce := 3;
  Stable := 10;
  PollSec := 30;
end;

procedure TOrgWatcher.DoBatch;
begin
  if Assigned(OnBatch) then
    OnBatch(FSet.Name, FStats, FN);
end;

procedure TOrgWatcher.Execute;
var
  dirty: Boolean;
  lastChange, lastFull: QWord;
  p: TOrgPlan;
  i, waitMs: Integer;
  pending: Boolean;
  {$IFDEF WINDOWS}
  hs: array of THandle;
  r: DWORD;
  {$ENDIF}

  procedure RunOnce;
  begin
    p := BuildOrgPlan(FSet, nil, Stable);
    try
      // còn file vừa sửa (đang ghi) → hẹn xét lại sau Stable giây
      FN := p.NAction;
      pending := False;
      if p.NAction > 0 then
      begin
        FStats := RunOrgPlan(p, nil, 0);
        Inc(TotalDone, FStats.Done);
        Inc(TotalFailed, FStats.Failed);
        LastRun := Now;
        if SyncEvents then
          Synchronize(@DoBatch)
        else
          DoBatch;
      end;
    finally
      p.Free;
    end;
  end;

begin
  dirty := True;   // chạy một lần khi bắt đầu
  lastChange := 0;
  lastFull := GetTickCount64;
  pending := False;
  {$IFDEF WINDOWS}
  SetLength(hs, 0);
  for i := 0 to High(FSet.Folders) do
  begin
    SetLength(hs, Length(hs) + 1);
    hs[High(hs)] := FindFirstChangeNotificationW(PWideChar(UnicodeString(FSet.Folders[i])), FSet.Recurse,
      FILE_NOTIFY_CHANGE_FILE_NAME or FILE_NOTIFY_CHANGE_SIZE or FILE_NOTIFY_CHANGE_LAST_WRITE);
  end;
  try
  {$ENDIF}
    while not Terminated do
    begin
      waitMs := 1000;
      {$IFDEF WINDOWS}
      if (Length(hs) > 0) and (hs[0] <> INVALID_HANDLE_VALUE) then
      begin
        r := WaitForMultipleObjects(Length(hs), @hs[0], False, waitMs);
        if (r >= WAIT_OBJECT_0) and (r < WAIT_OBJECT_0 + DWORD(Length(hs))) then
        begin
          dirty := True;
          lastChange := GetTickCount64;
          FindNextChangeNotification(hs[r - WAIT_OBJECT_0]);
          Continue;
        end;
      end
      else
        Sleep(waitMs);
      {$ELSE}
      Sleep(waitMs);
      {$ENDIF}
      if Terminated then
        Break;
      // lưới an toàn: quét lại định kỳ (mạng / NAS có thể không báo thay đổi; file vừa đủ "lắng")
      if GetTickCount64 - lastFull >= QWord(PollSec) * 1000 then
      begin
        dirty := True;
        lastFull := GetTickCount64;
      end;
      if dirty and (GetTickCount64 - lastChange >= QWord(Debounce) * 1000) then
      begin
        dirty := False;
        try
          RunOnce;
        except
        end;
        lastFull := GetTickCount64;
      end;
    end;
  {$IFDEF WINDOWS}
  finally
    for i := 0 to High(hs) do
      if hs[i] <> INVALID_HANDLE_VALUE then
        FindCloseChangeNotification(hs[i]);
  end;
  {$ENDIF}
end;

end.
