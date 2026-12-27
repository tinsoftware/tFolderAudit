{ tFolderAudit – Công cụ › Sao chép & di chuyển hàng loạt (lõi dùng chung giao diện & dòng lệnh).
  1. Lập kế hoạch (= chạy thử): quét nguồn + đích, lọc theo điều kiện (cú pháp Tìm file), quy tắc trùng tên,
     đồng bộ một chiều → danh sách thao tác; CHƯA đụng tới file nào.
  2. Thực hiện kế hoạch: bộ chép tích hợp (mọi nền tảng; chép ra <tên>.tfa-part rồi mới đổi tên → không để lại file dở,
     chạy lại thì chép tiếp) hoặc robocopy (Windows – nhanh, đa luồng, giữ quyền NTFS chuẩn) khi tác vụ tương thích.
  An toàn: bản bị ghi đè được cất vào thư mục cách ly (hoàn tác được); file thừa ở đích (đồng bộ một chiều) chỉ dời vào
  cách ly / Thùng rác, không xoá hẳn; mọi thao tác ghi nhật ký <thư mục cấu hình>\copy-log\*.csv – hoàn tác theo nhật ký. }
unit tfa_copy;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_find;

type
  TCopyMode = (cmCopy, cmMove, cmMirror);
  TCopyConflict = (ccSkip, ccNewer, ccDiff, ccAlways, ccRename);
  TCopyExtras = (ceQuarantine, ceRecycle, ceKeep);
  TCopyEngine = (cnAuto, cnBuiltin, cnRobocopy);

  TCopyJob = record
    Name: string;
    Sources: TStringArray;     // thư mục nguồn
    Dest: string;              // thư mục đích
    SubPerSource: Boolean;     // tạo <đích>\<tên thư mục nguồn> (mặc định bật khi nhiều nguồn)
    Mode: TCopyMode;
    Conflict: TCopyConflict;
    Extras: TCopyExtras;       // đồng bộ một chiều: file thừa ở đích
    Filter: string;            // điều kiện file (cú pháp --find); '' = mọi file
    ExcludeDirs: string;       // mặt nạ tên thư mục bỏ qua, ngăn cách ";"
    CopyAcl: Boolean;          // giữ quyền NTFS (DACL)
    Verify: Boolean;           // Pro: xác minh SHA-256 sau khi chép
    BackupOld: Boolean;        // cất bản bị ghi đè vào thư mục cách ly (hoàn tác được)
    Engine: TCopyEngine;
    Files: TStringArray;       // chỉ các đường dẫn tương đối này (file hoặc thư mục) – VD từ So sánh thư mục; rỗng = tất cả
  end;

  TCopyKind = (ckDir, ckNew, ckOverwrite, ckRename, ckSame, ckSkip, ckExtra, ckExtraDir);
  TCopyState = (csPending, csDone, csFailed, csSkippedRun);

  TCopyItem = record
    Kind: TCopyKind;
    Src, Dst: string;          // đường dẫn đầy đủ (ckExtra: Src = '')
    Rel: string;               // tương đối với đích của cặp nguồn
    Size: Int64;
    SrcTime, DstTime: TDateTime;
    DstSize: Int64;
    State: TCopyState;
    Note: string;
  end;
  TCopyItemArray = array of TCopyItem;

  TCopyPair = record
    Src, Dst: string;
  end;

  TCopyPlan = class
  public
    Job: TCopyJob;
    Pairs: array of TCopyPair;
    Items: TCopyItemArray;
    Count: Integer;
    Built: TDateTime;
    Cancelled: Boolean;
    Errors: TStringList;       // nguồn không đọc được…
    NFiles, NSkip, NSame, NExtra, NDirs: Integer;
    BytesToCopy, BytesExtra: Int64;
    constructor Create;
    destructor Destroy; override;
    procedure Add(const It: TCopyItem);
    function ActionCount: Integer;   // số thao tác sẽ làm (không tính bỏ qua)
  end;

  TCopyProgress = procedure(DoneBytes, TotalBytes: Int64; DoneItems, TotalItems: Integer; const Path: string;
    var Cancel: Boolean) of object;

  TCopyRunStats = record
    Done, Failed, Skipped: Integer;
    Bytes: Int64;
    ElapsedMs: Int64;
    LogFile: string;
    QuarDir: string;
    EngineUsed: TCopyEngine;
    Cancelled: Boolean;
    RoboExit: Integer;
  end;

function DefaultCopyJob: TCopyJob;
function CopyModeName(M: TCopyMode): string;
function CopyConflictName(C: TCopyConflict): string;
function CopyExtrasName(E: TCopyExtras): string;
function CopyEngineName(E: TCopyEngine): string;
function CopyKindName(K: TCopyKind; Mode: TCopyMode): string;
{ tóm tắt tác vụ một dòng }
function CopyJobText(const J: TCopyJob): string;
{ kiểm tra tác vụ trước khi lập kế hoạch; '' = hợp lệ }
function CopyJobProblem(const J: TCopyJob): string;

{ lập kế hoạch (quét nguồn + đích) – không thay đổi gì }
function BuildCopyPlan(const AJob: TCopyJob; Progress: TCopyProgress = nil): TCopyPlan;
{ robocopy dùng được cho tác vụ này? Why = lý do nếu không }
function RobocopyCompatible(const J: TCopyJob; out Why: string): Boolean;
function RobocopyAvailable: Boolean;
{ thực hiện kế hoạch (chỉ các mục chưa làm) }
function RunCopyPlan(P: TCopyPlan; Progress: TCopyProgress; OwnerWnd: THandle = 0): TCopyRunStats;
{ hoàn tác một lần chạy theo nhật ký: xoá bản đã chép (chưa bị sửa), dời ngược file đã di chuyển,
  trả bản cũ / file thừa từ thư mục cách ly }
function UndoCopyRun(const LogFile: string; Errors: TStrings; out Restored: Integer): Boolean;
procedure WriteCopyPlanCsv(P: TCopyPlan; const FileName: string; Sep: Char = ';');

function CopyLogDir: string;
function CopyQuarBase(const Dest: string): string;

{ lưu / đọc tác vụ (<thư mục cấu hình>\copyjobs.ini) }
procedure ListCopyJobs(Names: TStrings);
function LoadCopyJob(const Name: string; out J: TCopyJob): Boolean;
procedure SaveCopyJob(const J: TCopyJob);
procedure DeleteCopyJob(const Name: string);
function CopyJobsFile: string;

{ dòng lệnh để chạy tác vụ đã lưu (cho Task Scheduler / cron) }
function CopyJobCommand(const Name: string): string;
{ lập lịch (Windows Task Scheduler): Freq 0 = tắt, 1 = hằng ngày, 2 = hằng tuần (Day 1–7 = T2–CN); Err khi lỗi }
function ScheduleCopyJob(const Name: string; Freq, Day: Integer; const AtTime: string; out Err: string): Boolean;
function CopyJobTaskName(const Name: string): string;
function CopyJobScheduled(const Name: string): Boolean;

{ dùng chung cho Sắp xếp theo quy tắc }
{ chép một file (file tạm rồi đổi tên, giữ ngày sửa / thuộc tính) }
function CopyFilePreserve(const Src, Dst: string; out Err: string): Boolean;
{ lịch Task Scheduler: Freq 0 = gỡ, 1 = hằng ngày, 2 = hằng tuần, 3 = mỗi N giờ (Day = N) }
function ScheduleTask(const TaskName, Command: string; Freq, Day: Integer; const AtTime: string; out Err: string): Boolean;
function TaskScheduled(const TaskName: string): Boolean;
function CliExe: string;
function SplitCsvLine(const S: string): TStringArray;
function IsUnder(const Child, Parent: string): Boolean;
function FileSizeOf(const P: string): Int64;
function FileTimeOf(const P: string): TDateTime;

implementation

uses
  Math, StrUtils, DateUtils, IniFiles, Process, tfa_scan, tfa_manifest, tfa_dupact, tfa_dup, tfa_fmt, tfa_sys,
  tfa_profiles, tfa_i18n
  {$IFDEF WINDOWS}, Windows{$ENDIF}
  {$IFDEF UNIX}, BaseUnix{$ENDIF};

const
  PART_EXT = '.tfa-part';
  CHUNK = 1024 * 1024;
  TIME_TOL = 2.0 / SecsPerDay;

{$IFDEF WINDOWS}
type
  TCopyProgRoutine = function(TotalFileSize, TotalBytesTransferred, StreamSize, StreamBytesTransferred: Int64;
    dwStreamNumber, dwCallbackReason: DWORD; hSourceFile, hDestinationFile: THandle; lpData: Pointer): DWORD; stdcall;

function XCopyFileExW(lpExistingFileName, lpNewFileName: PWideChar; lpProgressRoutine: TCopyProgRoutine;
  lpData: Pointer; pbCancel: PBOOL; dwCopyFlags: DWORD): BOOL; stdcall; external 'kernel32' name 'CopyFileExW';
function XGetNamedSecurityInfoW(pObjectName: PWideChar; ObjectType: DWORD; SecurityInfo: DWORD;
  ppsidOwner, ppsidGroup, ppDacl, ppSacl: PPointer; var ppSecurityDescriptor: Pointer): DWORD; stdcall;
  external 'advapi32' name 'GetNamedSecurityInfoW';
function XSetNamedSecurityInfoW(pObjectName: PWideChar; ObjectType: DWORD; SecurityInfo: DWORD;
  psidOwner, psidGroup, pDacl, pSacl: Pointer): DWORD; stdcall; external 'advapi32' name 'SetNamedSecurityInfoW';
function XGetSecurityDescriptorControl(pSD: Pointer; var Control: Word; var Revision: DWORD): BOOL; stdcall;
  external 'advapi32' name 'GetSecurityDescriptorControl';

const
  COPY_FILE_RESTARTABLE_ = $2;
  SE_FILE_OBJECT_ = 1;
  DACL_SECURITY_INFORMATION_ = 4;
  PROTECTED_DACL_SECURITY_INFORMATION_ = $80000000;
  UNPROTECTED_DACL_SECURITY_INFORMATION_ = $20000000;
  SE_DACL_PROTECTED_ = $1000;
  INVALID_ATTR = DWORD($FFFFFFFF);
{$ENDIF}

{ ---------- tên ---------- }

function DefaultCopyJob: TCopyJob;
begin
  Result := Default(TCopyJob);
  Result.Conflict := ccNewer;
  Result.Extras := ceQuarantine;
  Result.BackupOld := True;
  Result.Engine := cnAuto;
end;

function CopyModeName(M: TCopyMode): string;
begin
  case M of
    cmCopy: Result := _('Sao chép');
    cmMove: Result := _('Di chuyển');
  else
    Result := _('Đồng bộ một chiều');
  end;
end;

function CopyConflictName(C: TCopyConflict): string;
begin
  case C of
    ccSkip: Result := _('Bỏ qua nếu đích đã có');
    ccNewer: Result := _('Ghi đè nếu nguồn mới hơn');
    ccDiff: Result := _('Ghi đè nếu khác (dung lượng / ngày sửa)');
    ccAlways: Result := _('Luôn ghi đè');
  else
    Result := _('Giữ cả hai (đổi tên bản mới)');
  end;
end;

function CopyExtrasName(E: TCopyExtras): string;
begin
  case E of
    ceQuarantine: Result := _('Dời vào thư mục cách ly (hoàn tác được)');
    ceRecycle: Result := _('Chuyển vào Thùng rác');
  else
    Result := _('Giữ nguyên, chỉ báo cáo');
  end;
end;

function CopyEngineName(E: TCopyEngine): string;
begin
  case E of
    cnAuto: Result := _('Tự chọn');
    cnBuiltin: Result := _('Bộ chép tích hợp');
  else
    Result := 'robocopy';
  end;
end;

function CopyKindName(K: TCopyKind; Mode: TCopyMode): string;
begin
  case K of
    ckDir: Result := _('Tạo thư mục');
    ckNew: Result := IfThen(Mode = cmMove, _('Dời (mới)'), _('Chép (mới)'));
    ckOverwrite: Result := IfThen(Mode = cmMove, _('Dời – ghi đè'), _('Ghi đè'));
    ckRename: Result := IfThen(Mode = cmMove, _('Dời – đổi tên'), _('Chép – đổi tên'));
    ckSame: Result := _('Giống – bỏ qua');
    ckSkip: Result := _('Bỏ qua');
    ckExtra: Result := _('File thừa ở đích');
  else
    Result := _('Thư mục thừa ở đích');
  end;
end;

function CopyJobText(const J: TCopyJob): string;
begin
  Result := CopyModeName(J.Mode) + ': ' + string.Join(' + ', J.Sources) + ' → ' + J.Dest + ' · ' +
    CopyConflictName(J.Conflict);
  if J.Filter <> '' then
    Result := Result + ' · ' + J.Filter;
end;

function SamePath(const A, B: string): Boolean;
begin
  Result := SameFileName(ExcludeTrailingPathDelimiter(ExpandFileName(A)), ExcludeTrailingPathDelimiter(ExpandFileName(B)));
end;

function IsUnder(const Child, Parent: string): Boolean;
var
  c, p: string;
begin
  c := IncludeTrailingPathDelimiter(ExpandFileName(Child));
  p := IncludeTrailingPathDelimiter(ExpandFileName(Parent));
  {$IFDEF WINDOWS}
  Result := SameText(Copy(c, 1, Length(p)), p);
  {$ELSE}
  Result := Copy(c, 1, Length(p)) = p;
  {$ENDIF}
end;

{ thư mục đích của nguồn thứ I }
function CopyTargetOf(const J: TCopyJob; I: Integer): string;
begin
  Result := ExcludeTrailingPathDelimiter(J.Dest);
  if J.SubPerSource then
    Result := IncludeTrailingPathDelimiter(Result) + ExtractFileName(ExcludeTrailingPathDelimiter(J.Sources[I]));
end;

function CopyJobProblem(const J: TCopyJob): string;
var
  i, k: Integer;
  e: string;
begin
  Result := '';
  if Length(J.Sources) = 0 then
    Exit(_('Chưa có thư mục nguồn.'));
  if Trim(J.Dest) = '' then
    Exit(_('Chưa chọn thư mục đích.'));
  for i := 0 to High(J.Sources) do
  begin
    if not DirectoryExists(J.Sources[i]) then
      Exit(_('Không thấy thư mục nguồn: ') + J.Sources[i]);
    if SamePath(J.Sources[i], J.Dest) then
      Exit(_('Nguồn và đích là cùng một thư mục: ') + J.Sources[i]);
    if IsUnder(J.Dest, J.Sources[i]) then
      Exit(_('Thư mục đích nằm trong thư mục nguồn – sẽ chép lặp vô hạn: ') + J.Sources[i]);
    if (J.Mode in [cmMove, cmMirror]) and IsUnder(J.Sources[i], J.Dest) then
      Exit(_('Thư mục nguồn nằm trong thư mục đích: ') + J.Sources[i]);
  end;
  // nhiều nguồn vào cùng một thư mục đích → file trùng tên ghi đè nhau: di chuyển / đồng bộ một chiều thì mất file
  // (chép thường: bản bị ghi đè đã được cất – giữ như cũ để các công việc gộp nhiều nguồn vẫn chạy)
  if J.Mode in [cmMove, cmMirror] then
  for i := 0 to High(J.Sources) do
    for k := i + 1 to High(J.Sources) do
      if SamePath(CopyTargetOf(J, i), CopyTargetOf(J, k)) or IsUnder(CopyTargetOf(J, i), CopyTargetOf(J, k)) or
        IsUnder(CopyTargetOf(J, k), CopyTargetOf(J, i)) then
        Exit(Format(_('Hai nguồn chép vào cùng một thư mục đích (%s) – bật "mỗi nguồn một thư mục con" hoặc đổi tên thư mục nguồn.'),
          [CopyTargetOf(J, i)]));
  // ổ mạng không có Thùng rác: Windows hỏi "xoá vĩnh viễn?" (lịch chạy nền không thấy hộp thoại)
  if (J.Mode = cmMirror) and (J.Extras = ceRecycle) and IsNetworkPath(J.Dest) then
    Exit(_('Thư mục đích là ổ mạng – không có Thùng rác. Chọn "Cách ly" cho file thừa.'));
  if Trim(J.Filter) <> '' then
  begin
    ParseFindQuery(J.Filter, e);
    if e <> '' then
      Exit(_('Điều kiện lọc không hiểu: ') + e);
  end;
end;

{ ---------- TCopyPlan ---------- }

constructor TCopyPlan.Create;
begin
  inherited Create;
  Errors := TStringList.Create;
  Built := Now;
end;

destructor TCopyPlan.Destroy;
begin
  Errors.Free;
  inherited Destroy;
end;

procedure TCopyPlan.Add(const It: TCopyItem);
begin
  if Count = Length(Items) then
    SetLength(Items, Max(256, Count * 2));
  Items[Count] := It;
  Inc(Count);
end;

function TCopyPlan.ActionCount: Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Count - 1 do
    if not (Items[i].Kind in [ckSame, ckSkip]) and not ((Items[i].Kind in [ckExtra, ckExtraDir]) and (Job.Extras = ceKeep)) then
      Inc(Result);
end;

{ ---------- lập kế hoạch ---------- }

function JoinRel(const Base, Name: string): string;
begin
  if Base = '' then
    Result := Name
  else
    Result := Base + PathDelim + Name;
end;

function NameList: TStringList;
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

function ScanTree(const Path, Excludes: string; var Cancel: Boolean; Progress: TCopyProgress): TDirNode;
var
  job: TScanJob;
  opt: TScanOptions;
  t: QWord;
begin
  Result := nil;
  opt := DefaultScanOptions;
  opt.Excludes := Excludes;
  job := TScanJob.Create(NormalizeScanPath(Path), opt);
  try
    job.Start;
    t := 0;
    while not job.Done do
    begin
      if Cancel then
        job.Cancel;
      Sleep(30);
      if Assigned(Progress) and (GetTickCount64 - t >= 200) then
      begin
        t := GetTickCount64;
        Progress(0, 0, job.FilesScanned, 0, Path, Cancel);
      end;
    end;
    if not Cancel then
      Result := job.DetachRoot;
  finally
    job.Free;
  end;
end;

function RenamedTarget(const Dst: string): string;
var
  dir, nm, ext: string;
  k: Integer;
begin
  dir := ExtractFilePath(Dst);
  ext := ExtractFileExt(Dst);
  nm := ChangeFileExt(ExtractFileName(Dst), '');
  k := 2;
  repeat
    Result := dir + nm + ' (' + IntToStr(k) + ')' + ext;
    Inc(k);
  until not PathExists(Result) or (k > 9999);
end;

function BuildCopyPlan(const AJob: TCopyJob; Progress: TCopyProgress): TCopyPlan;
var
  J: TCopyJob;
  q: TFindQuery;
  hasQ: Boolean;
  sel: TStringList;
  cancel: Boolean;
  i: Integer;
  ts, td: TDirNode;
  e, tgt: string;
  refDate: TDateTime;

  function Selected(const Rel: string; IsDir: Boolean): Boolean;
  var
    p: string;
    k: Integer;
  begin
    if sel = nil then
      Exit(True);
    p := Rel;
    while p <> '' do
    begin
      if sel.Find(p, k) then
        Exit(True);
      p := ExtractFileDir(p);
      if (p = '.') or (p = PathDelim) then
        Break;
    end;
    Result := False;
  end;

  // thư mục Rel có chứa mục được chọn ở dưới (khi chép theo danh sách)?
  function HasSelectedBelow(const Rel: string): Boolean;
  var
    k: Integer;
    pre: string;
  begin
    if sel = nil then
      Exit(True);
    pre := IncludeTrailingPathDelimiter(Rel);
    sel.Find(pre, k);
    Result := (k < sel.Count) and SameFileName(Copy(sel[k], 1, Length(pre)), pre);
  end;

  procedure AddDirOnce(const Dst, Rel: string; var Made: Boolean);
  var
    it: TCopyItem;
  begin
    if Made then
      Exit;
    Made := True;
    if DirectoryExists(Dst) then
      Exit;
    it := Default(TCopyItem);
    it.Kind := ckDir;
    it.Dst := Dst;
    it.Rel := IfThen(Rel = '', '.', Rel);
    Result.Add(it);
    Inc(Result.NDirs);
  end;

  procedure ExtraDir(D: TDirNode; const DstDir, Rel: string);
  var
    it: TCopyItem;
  begin
    it := Default(TCopyItem);
    it.Kind := ckExtraDir;
    it.Dst := DstDir;
    it.Rel := Rel;
    it.Size := D.TotalSize;
    it.DstSize := D.TotalSize;
    it.DstTime := D.MTime;
    it.Note := Format(_('%s file'), [FmtInt(D.TotalFiles)]);
    Result.Add(it);
    Inc(Result.NExtra);
    Inc(Result.BytesExtra, D.TotalSize);
  end;

  procedure ExtraFile(DT: TDirNode; k: Integer; const DstDir, Rel: string);
  var
    it: TCopyItem;
  begin
    it := Default(TCopyItem);
    it.Kind := ckExtra;
    it.Dst := IncludeTrailingPathDelimiter(DstDir) + DT.Files[k].Name;
    it.Rel := JoinRel(Rel, DT.Files[k].Name);
    it.Size := DT.Files[k].Size;
    it.DstSize := DT.Files[k].Size;
    it.DstTime := DT.Files[k].MTime;
    Result.Add(it);
    Inc(Result.NExtra);
    Inc(Result.BytesExtra, DT.Files[k].Size);
  end;

  // file thừa trong nhánh chỉ có ở đích (có lọc → xét từng file)
  procedure ExtrasIn(DT: TDirNode; const DstDir, Rel: string);
  var
    k: Integer;
  begin
    // thư mục hệ thống / thư mục cách ly của tFolderAudit ở đích không bao giờ là "file thừa"
    if SameText(DT.Name, 'tFolderAudit-CachLy') or SameText(DT.Name, '$RECYCLE.BIN') or
      SameText(DT.Name, 'System Volume Information') or SameText(DT.Name, '#recycle') then
      Exit;
    if not hasQ and (sel = nil) then
    begin
      ExtraDir(DT, DstDir, Rel);
      Exit;
    end;
    for k := 0 to DT.FileCount - 1 do
      if not DT.Files[k].Deleted and (not hasQ or FileMatchesQuery(q, DT, DT.Files[k], Rel, refDate)) and
        Selected(JoinRel(Rel, DT.Files[k].Name), False) then
        ExtraFile(DT, k, DstDir, Rel);
    for k := 0 to DT.DirCount - 1 do
      ExtrasIn(DT.Dirs[k], IncludeTrailingPathDelimiter(DstDir) + DT.Dirs[k].Name, JoinRel(Rel, DT.Dirs[k].Name));
  end;

  procedure Walk(DS, DT: TDirNode; const SrcDir, DstDir, Rel: string);
  var
    lt: TStringList;
    usedF, usedD: array of Boolean;
    k, n, m: Integer;
    f: TFileItem;
    it: TCopyItem;
    made, same, newer: Boolean;
    rf: string;
  begin
    if cancel then
      Exit;
    made := DT <> nil;
    if dfDenied in DS.Flags then
      Result.Errors.Add(_('Không đọc được thư mục nguồn: ') + SrcDir);
    // thư mục rỗng ở nguồn: vẫn tạo (khi không lọc)
    if (DT = nil) and (DS.FileCount = 0) and (DS.DirCount = 0) and not hasQ and Selected(Rel, True) and (Rel <> '') then
      AddDirOnce(DstDir, Rel, made);
    // file
    lt := NameList;
    try
      if DT <> nil then
        for k := 0 to DT.FileCount - 1 do
          if not DT.Files[k].Deleted then
            lt.AddObject(DT.Files[k].Name, TObject(PtrInt(k)));
      if DT <> nil then
        SetLength(usedF, DT.FileCount)
      else
        usedF := nil;
      for k := 0 to DS.FileCount - 1 do
      begin
        f := DS.Files[k];
        if f.Deleted then
          Continue;
        rf := JoinRel(Rel, f.Name);
        if hasQ and not FileMatchesQuery(q, DS, f, Rel, refDate) then
          Continue;
        if not Selected(rf, False) then
          Continue;
        it := Default(TCopyItem);
        it.Src := IncludeTrailingPathDelimiter(SrcDir) + f.Name;
        it.Dst := IncludeTrailingPathDelimiter(DstDir) + f.Name;
        it.Rel := rf;
        it.Size := f.Size;
        it.SrcTime := f.MTime;
        it.DstSize := -1;
        if lt.Find(f.Name, n) then
        begin
          m := PtrInt(lt.Objects[n]);
          usedF[m] := True;
          it.DstSize := DT.Files[m].Size;
          it.DstTime := DT.Files[m].MTime;
          same := (it.DstSize = f.Size) and (Abs(it.DstTime - f.MTime) <= TIME_TOL);
          newer := f.MTime > it.DstTime + TIME_TOL;
          if same and (J.Conflict <> ccAlways) then
            it.Kind := ckSame
          else
            case J.Conflict of
              ccSkip: it.Kind := ckSkip;
              ccNewer: if newer then it.Kind := ckOverwrite else it.Kind := ckSkip;
              ccDiff, ccAlways: it.Kind := ckOverwrite;
              ccRename:
                begin
                  it.Kind := ckRename;
                  it.Dst := RenamedTarget(it.Dst);
                end;
            end;
          if it.Kind = ckSkip then
            it.Note := IfThen(J.Conflict = ccNewer, _('bản ở đích mới hơn hoặc bằng'), _('đích đã có'));
        end
        else
          it.Kind := ckNew;
        if it.Kind in [ckSame] then
          Inc(Result.NSame)
        else if it.Kind = ckSkip then
          Inc(Result.NSkip)
        else
        begin
          AddDirOnce(DstDir, Rel, made);
          Inc(Result.NFiles);
          Inc(Result.BytesToCopy, f.Size);
        end;
        Result.Add(it);
      end;
      // file thừa ở đích
      if (J.Mode = cmMirror) and (DT <> nil) then
        for k := 0 to DT.FileCount - 1 do
          if not DT.Files[k].Deleted and not usedF[k] and
            (not hasQ or FileMatchesQuery(q, DT, DT.Files[k], Rel, refDate)) and
            Selected(JoinRel(Rel, DT.Files[k].Name), False) then
            ExtraFile(DT, k, DstDir, Rel);
    finally
      lt.Free;
    end;
    // thư mục con
    lt := NameList;
    try
      if DT <> nil then
      begin
        for k := 0 to DT.DirCount - 1 do
          lt.AddObject(DT.Dirs[k].Name, TObject(PtrInt(k)));
        SetLength(usedD, DT.DirCount);
      end
      else
        usedD := nil;
      for k := 0 to DS.DirCount - 1 do
      begin
        rf := JoinRel(Rel, DS.Dirs[k].Name);
        if not Selected(rf, True) and not HasSelectedBelow(rf) then
          Continue;
        if (DT <> nil) and lt.Find(DS.Dirs[k].Name, n) then
        begin
          m := PtrInt(lt.Objects[n]);
          usedD[m] := True;
          Walk(DS.Dirs[k], DT.Dirs[m], IncludeTrailingPathDelimiter(SrcDir) + DS.Dirs[k].Name,
            IncludeTrailingPathDelimiter(DstDir) + DT.Dirs[m].Name, rf);
        end
        else
          Walk(DS.Dirs[k], nil, IncludeTrailingPathDelimiter(SrcDir) + DS.Dirs[k].Name,
            IncludeTrailingPathDelimiter(DstDir) + DS.Dirs[k].Name, rf);
      end;
      if (J.Mode = cmMirror) and (DT <> nil) then
        for k := 0 to DT.DirCount - 1 do
          if not usedD[k] then
          begin
            rf := JoinRel(Rel, DT.Dirs[k].Name);
            if Selected(rf, True) or HasSelectedBelow(rf) then
              ExtrasIn(DT.Dirs[k], IncludeTrailingPathDelimiter(DstDir) + DT.Dirs[k].Name, rf);
          end;
    finally
      lt.Free;
    end;
  end;

begin
  Result := TCopyPlan.Create;
  // đường dẫn tuyệt đối (đích tương đối → thư mục cách ly nằm sai chỗ)
  J := AJob;
  J.Sources := Copy(AJob.Sources);
  for i := 0 to High(J.Sources) do
    J.Sources[i] := ExpandFileName(J.Sources[i]);
  if J.Dest <> '' then
    J.Dest := ExpandFileName(J.Dest);
  Result.Job := J;
  cancel := False;
  refDate := Now;
  hasQ := Trim(J.Filter) <> '';
  if hasQ then
    q := ParseFindQuery(J.Filter, e)
  else
    q := EmptyFindQuery;
  sel := nil;
  if Length(J.Files) > 0 then
  begin
    sel := NameList;
    for i := 0 to High(J.Files) do
      sel.Add(NormRel(J.Files[i]));
  end;
  try
    SetLength(Result.Pairs, Length(J.Sources));
    for i := 0 to High(J.Sources) do
    begin
      if cancel then
        Break;
      tgt := ExcludeTrailingPathDelimiter(J.Dest);
      if J.SubPerSource then
        tgt := IncludeTrailingPathDelimiter(tgt) + ExtractFileName(ExcludeTrailingPathDelimiter(J.Sources[i]));
      Result.Pairs[i].Src := ExcludeTrailingPathDelimiter(J.Sources[i]);
      Result.Pairs[i].Dst := tgt;
      ts := ScanTree(J.Sources[i], J.ExcludeDirs, cancel, Progress);
      td := nil;
      try
        if (ts <> nil) and DirectoryExists(tgt) then
          td := ScanTree(tgt, J.ExcludeDirs, cancel, Progress);
        if ts <> nil then
          Walk(ts, td, Result.Pairs[i].Src, tgt, '');
      finally
        ts.Free;
        td.Free;
      end;
    end;
  finally
    sel.Free;
  end;
  Result.Cancelled := cancel;
  SetLength(Result.Items, Result.Count);
end;

{ ---------- robocopy ---------- }

function RobocopyAvailable: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := FileExists(SysUtils.GetEnvironmentVariable('SystemRoot') + '\System32\robocopy.exe');
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function RobocopyCompatible(const J: TCopyJob; out Why: string): Boolean;
var
  q: TFindQuery;
  e: string;
begin
  Why := '';
  if not RobocopyAvailable then
    Why := _('chỉ có trên Windows')
  else if Length(J.Files) > 0 then
    Why := _('chép theo danh sách file')
  else if J.Conflict = ccRename then
    Why := _('robocopy không đổi tên bản trùng')
  else if Trim(J.Filter) <> '' then
  begin
    q := ParseFindQuery(J.Filter, e);
    if (q.PathHas <> '') or (q.After <> 0) or (q.Before <> 0) or (q.AttrAll <> 0) or (q.AttrNone <> 0) then
      Why := _('điều kiện lọc có thư mục chứa / khoảng ngày / thuộc tính')
    else if (Length(q.Names) > 0) and (Length(q.Exts) > 0) then
      Why := _('điều kiện lọc có cả tên và đuôi')
    else if AnsiIndexStr('-', q.Exts) >= 0 then
      Why := _('điều kiện lọc có file không đuôi');
  end;
  Result := Why = '';
end;

{ đường dẫn cho tham số robocopy: không để dấu \ cuối (\" làm hỏng trích dẫn); gốc ổ "D:" → "D:\." }
function Quote(const S: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(S);
  if (Result <> '') and (Result[Length(Result)] = ':') then
    Result := Result + '\.';
end;

procedure RoboArgs(const J: TCopyJob; const Src, Dst: string; A: TStrings);
var
  q: TFindQuery;
  e: string;
  i: Integer;
  masks: TStringList;
  ex: TStringArray;
begin
  A.Add(Quote(Src));
  A.Add(Quote(Dst));
  masks := TStringList.Create;
  try
    if Trim(J.Filter) <> '' then
    begin
      q := ParseFindQuery(J.Filter, e);
      for i := 0 to High(q.Names) do
        masks.Add(q.Names[i]);
      if masks.Count = 0 then
        for i := 0 to High(q.Exts) do
          masks.Add('*.' + q.Exts[i]);
    end
    else
      q := EmptyFindQuery;
    if masks.Count = 0 then
      A.Add('*.*')
    else
      A.AddStrings(masks);
  finally
    masks.Free;
  end;
  A.Add('/E');
  if J.Mode = cmMove then
    A.Add('/MOV');
  if J.CopyAcl then
    A.Add('/COPY:DATS')
  else
    A.Add('/COPY:DAT');
  A.Add('/DCOPY:DAT');
  case J.Conflict of
    ccSkip: begin A.Add('/XC'); A.Add('/XN'); A.Add('/XO'); end;
    ccNewer: begin A.Add('/XO'); A.Add('/XC'); end;
    ccAlways: begin A.Add('/IS'); A.Add('/IT'); end;
  end;
  if Length(q.NotNames) > 0 then
  begin
    A.Add('/XF');
    for i := 0 to High(q.NotNames) do
      A.Add(q.NotNames[i]);
  end;
  if Trim(J.ExcludeDirs) <> '' then
  begin
    ex := J.ExcludeDirs.Split([';']);
    A.Add('/XD');
    for i := 0 to High(ex) do
      if Trim(ex[i]) <> '' then
        A.Add(Trim(ex[i]));
  end;
  if q.MinSize >= 0 then
    A.Add('/MIN:' + IntToStr(q.MinSize));
  if q.MaxSize >= 0 then
    A.Add('/MAX:' + IntToStr(Max(0, q.MaxSize - 1)));
  if q.OlderDays >= 0 then
    A.Add('/MINAGE:' + IntToStr(q.OlderDays));
  if q.NewerDays >= 0 then
    A.Add('/MAXAGE:' + IntToStr(q.NewerDays));
  A.Add('/XJ');
  A.Add('/R:2');
  A.Add('/W:5');
  A.Add('/MT:8');
  A.Add('/NP');
  A.Add('/NDL');
  A.Add('/NJH');
  A.Add('/NJS');
  A.Add('/BYTES');
  A.Add('/FP');
  if IsElevated then
    A.Add('/B');
end;

{ ---------- thực hiện ---------- }

function CopyLogDir: string;
begin
  Result := ConfigDir + 'copy-log' + PathDelim;
end;

function CopyQuarBase(const Dest: string): string;
var
  d: string;
begin
  d := ExpandFileName(Dest);
  {$IFDEF WINDOWS}
  Result := DupDefaultQuarDir(d);   // <ổ đích>:\tFolderAudit-CachLy – cùng ổ nên dời nhanh
  {$ELSE}
  // Linux / NAS: cạnh thư mục đích (gốc "/" thường không ghi được)
  Result := IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(d))) + 'tFolderAudit-CachLy';
  {$ENDIF}
end;

{$IFDEF WINDOWS}
type
  PCopyCtx = ^TCopyCtx;
  TCopyCtx = record
    Base, Total: Int64;
    Items, TotalItems: Integer;
    Path: string;
    Progress: TCopyProgress;
    Cancel: PBoolean;
    Tick: QWord;
  end;

function CopyProg(TotalFileSize, TotalBytesTransferred, StreamSize, StreamBytesTransferred: Int64;
  dwStreamNumber, dwCallbackReason: DWORD; hSourceFile, hDestinationFile: THandle; lpData: Pointer): DWORD; stdcall;
var
  c: PCopyCtx;
begin
  Result := 0;  // PROGRESS_CONTINUE
  c := PCopyCtx(lpData);
  if c^.Cancel^ then
    Exit(1);    // PROGRESS_CANCEL
  if Assigned(c^.Progress) and (GetTickCount64 - c^.Tick >= 200) then
  begin
    c^.Tick := GetTickCount64;
    c^.Progress(c^.Base + TotalBytesTransferred, c^.Total, c^.Items, c^.TotalItems, c^.Path, c^.Cancel^);
    if c^.Cancel^ then
      Exit(1);
  end;
end;

function CopyAclWin(const Src, Dst: string; out Err: string): Boolean;
var
  sd, dacl: Pointer;
  ctl: Word;
  rev, info, r: DWORD;
begin
  Err := '';
  sd := nil;
  dacl := nil;
  r := XGetNamedSecurityInfoW(PWideChar(LongPath(Src)), SE_FILE_OBJECT_, DACL_SECURITY_INFORMATION_, nil, nil, @dacl,
    nil, sd);
  if r <> 0 then
  begin
    Err := SysErrorMessage(r);
    Exit(False);
  end;
  try
    ctl := 0;
    rev := 0;
    info := DACL_SECURITY_INFORMATION_;
    if XGetSecurityDescriptorControl(sd, ctl, rev) and ((ctl and SE_DACL_PROTECTED_) <> 0) then
      info := info or PROTECTED_DACL_SECURITY_INFORMATION_
    else
      info := info or UNPROTECTED_DACL_SECURITY_INFORMATION_;
    r := XSetNamedSecurityInfoW(PWideChar(LongPath(Dst)), SE_FILE_OBJECT_, info, nil, nil, dacl, nil);
    Result := r = 0;
    if not Result then
      Err := SysErrorMessage(r);
  finally
    LocalFree(HLOCAL(sd));
  end;
end;
{$ENDIF}

{ chép một file ra Dst qua file tạm .tfa-part (chạy lại thì chép tiếp phần còn thiếu) }
function CopyOne(const Src, Dst: string; Size: Int64; Base, Total: Int64; Items, TotalItems: Integer;
  Progress: TCopyProgress; Cancel: PBoolean; out Err: string): Boolean;
var
  part: string;
{$IFDEF WINDOWS}
  ctx: TCopyCtx;
  cb: BOOL;
  flags: DWORD;
  ft1, ft2, ft3: TFileTime;
  h: THandle;
  attr: DWORD;
{$ELSE}
  hs, hd: THandle;
  buf: array of Byte;
  n, w: Integer;
  off: Int64;
  st: Stat;
  t: QWord;
{$ENDIF}
begin
  Err := '';
  Result := False;
  part := Dst + PART_EXT;
  ForceDirectories(ExtractFileDir(Dst));
  {$IFDEF WINDOWS}
  ctx.Base := Base;
  ctx.Total := Total;
  ctx.Items := Items;
  ctx.TotalItems := TotalItems;
  ctx.Path := Src;
  ctx.Progress := Progress;
  ctx.Cancel := Cancel;
  ctx.Tick := 0;
  cb := False;
  flags := 0;
  if Size >= 64 * 1024 * 1024 then
    flags := COPY_FILE_RESTARTABLE_;   // chạy lại sau khi ngắt → chép tiếp
  attr := GetFileAttributesW(PWideChar(LongPath(part)));
  if (attr <> INVALID_ATTR) and ((attr and FILE_ATTRIBUTE_READONLY) <> 0) then
    SetFileAttributesW(PWideChar(LongPath(part)), attr and not FILE_ATTRIBUTE_READONLY);
  if not XCopyFileExW(PWideChar(LongPath(Src)), PWideChar(LongPath(part)), @CopyProg, @ctx, @cb, flags) then
  begin
    if Cancel^ then
      Err := _('đã dừng')
    else
      Err := SysErrorMessage(GetLastError);
    Exit;
  end;
  // giữ giờ tạo (CopyFileEx đã giữ giờ sửa + thuộc tính)
  h := CreateFileW(PWideChar(LongPath(Src)), GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil,
    OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h <> INVALID_HANDLE_VALUE then
  begin
    if GetFileTime(h, @ft1, @ft2, @ft3) then
    begin
      CloseHandle(h);
      attr := GetFileAttributesW(PWideChar(LongPath(part)));
      if (attr <> INVALID_ATTR) and ((attr and FILE_ATTRIBUTE_READONLY) <> 0) then
        SetFileAttributesW(PWideChar(LongPath(part)), attr and not FILE_ATTRIBUTE_READONLY);
      h := CreateFileW(PWideChar(LongPath(part)), FILE_WRITE_ATTRIBUTES, FILE_SHARE_READ, nil, OPEN_EXISTING,
        FILE_FLAG_BACKUP_SEMANTICS, 0);
      if h <> INVALID_HANDLE_VALUE then
      begin
        SetFileTime(h, @ft1, @ft2, @ft3);
        CloseHandle(h);
      end;
      if (attr <> INVALID_ATTR) and ((attr and FILE_ATTRIBUTE_READONLY) <> 0) then
        SetFileAttributesW(PWideChar(LongPath(part)), attr);
    end
    else
      CloseHandle(h);
  end;
  // đổi tên vào chỗ (đích có file cũ → đã cất / ghi đè)
  attr := GetFileAttributesW(PWideChar(LongPath(Dst)));
  if (attr <> INVALID_ATTR) and ((attr and FILE_ATTRIBUTE_READONLY) <> 0) then
    SetFileAttributesW(PWideChar(LongPath(Dst)), attr and not FILE_ATTRIBUTE_READONLY);
  Result := MoveFileExW(PWideChar(LongPath(part)), PWideChar(LongPath(Dst)), MOVEFILE_REPLACE_EXISTING or $8);
  if not Result then
    Err := SysErrorMessage(GetLastError);
  {$ELSE}
  hs := FileOpen(Src, fmOpenRead or fmShareDenyNone);
  if hs = THandle(-1) then
  begin
    Err := SysErrorMessage(GetLastOSError);
    Exit;
  end;
  try
    off := 0;
    // file nguồn sửa sau lần chép dở → phần đã chép là bản cũ: chép lại từ đầu (không ghép cũ + mới)
    if FileExists(part) and (FileAge(part) < FileAge(Src)) then
      SysUtils.DeleteFile(part);
    if FileExists(part) then
    begin
      hd := FileOpen(part, fmOpenReadWrite);
      if hd <> THandle(-1) then
      begin
        off := FileSeek(hd, 0, fsFromEnd);
        if (off < 0) or (off > Size) then
        begin
          FileClose(hd);
          hd := FileCreate(part);
          off := 0;
        end;
      end;
    end
    else
      hd := FileCreate(part);
    if hd = THandle(-1) then
    begin
      Err := SysErrorMessage(GetLastOSError);
      Exit;
    end;
    try
      if off > 0 then
        FileSeek(hs, off, fsFromBeginning);
      SetLength(buf, CHUNK);
      t := 0;
      repeat
        if Cancel^ then
        begin
          Err := _('đã dừng');
          Exit;
        end;
        n := FileRead(hs, buf[0], CHUNK);
        if n < 0 then
        begin
          Err := SysErrorMessage(GetLastOSError);
          Exit;
        end;
        if n > 0 then
        begin
          w := FileWrite(hd, buf[0], n);
          if w <> n then
          begin
            Err := SysErrorMessage(GetLastOSError);
            Exit;
          end;
          Inc(off, n);
        end;
        if Assigned(Progress) and (GetTickCount64 - t >= 200) then
        begin
          t := GetTickCount64;
          Progress(Base + off, Total, Items, TotalItems, Src, Cancel^);
        end;
      until n = 0;
    finally
      FileClose(hd);
    end;
    if fpStat(Src, st) = 0 then
    begin
      fpChmod(part, st.st_mode and $FFF);
      FileSetDate(part, FileAge(Src));
    end;
  finally
    FileClose(hs);
  end;
  Result := fpRename(part, Dst) = 0;
  if not Result then
    Err := SysErrorMessage(GetLastOSError);
  {$ENDIF}
end;

function SameVolume(const A, B: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := SameText(PathRoot(A), PathRoot(B));
  {$ELSE}
  Result := False;   // không chắc cùng hệ thống file → chép rồi xoá
  {$ENDIF}
end;

function FileSizeOf(const P: string): Int64;
var
  sr: TSearchRec;
begin
  Result := -1;
  if FindFirst(P, faAnyFile, sr) = 0 then
  begin
    Result := sr.Size;
    SysUtils.FindClose(sr);
  end;
end;

function FileTimeOf(const P: string): TDateTime;
var
  sr: TSearchRec;
begin
  Result := 0;
  if FindFirst(P, faAnyFile, sr) = 0 then
  begin
    Result := sr.TimeStamp;
    SysUtils.FindClose(sr);
  end;
end;

function SplitCsvLine(const S: string): TStringArray;
var
  i, n: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  cur := '';
  q := False;
  i := 1;
  n := Length(S);
  while i <= n do
  begin
    if q then
    begin
      if S[i] = '"' then
      begin
        if (i < n) and (S[i + 1] = '"') then
        begin
          cur := cur + '"';
          Inc(i);
        end
        else
          q := False;
      end
      else
        cur := cur + S[i];
    end
    else if S[i] = '"' then
      q := True
    else if S[i] = ';' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := cur;
      cur := '';
    end
    else
      cur := cur + S[i];
    Inc(i);
  end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := cur;
end;

function RunCopyPlan(P: TCopyPlan; Progress: TCopyProgress; OwnerWnd: THandle): TCopyRunStats;
var
  lg: TStringList;
  t0: QWord;
  cancel: Boolean;
  i, k, total, doneN: Integer;
  bytesTotal, bytesDone: Int64;
  stamp, err, q, h1, h2, why, quarDir: string;
  useRobo, ok: Boolean;

  procedure Log(const Act, Src, Dst: string; Size: Int64; MTime: TDateTime; const Hash, Res, Note: string);
  begin
    lg.Add(CsvField(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ';') + ';' + Act + ';' + CsvField(Src, ';') + ';' +
      CsvField(Dst, ';') + ';' + IntToStr(Size) + ';' + IfThen(MTime > 0, FormatDateTime('yyyy-mm-dd hh:nn:ss', MTime), '') +
      ';' + Hash + ';' + Res + ';' + CsvField(Note, ';'));
  end;

  procedure SaveLog;
  begin
    try
      ForceDirectories(CopyLogDir);
      lg.SaveToFile(Result.LogFile);
    except
    end;
  end;

  function QuarPath(const Dst: string): string;
  var
    pi: Integer;
    rel: string;
  begin
    // Result ở đây là đường dẫn – thư mục cách ly của lần chạy giữ ở quarDir
    rel := '';
    for pi := 0 to High(P.Pairs) do
      if IsUnder(Dst, P.Pairs[pi].Dst) then
      begin
        rel := Copy(Dst, Length(IncludeTrailingPathDelimiter(P.Pairs[pi].Dst)) + 1, MaxInt);
        if pi > 0 then
          rel := IntToStr(pi + 1) + PathDelim + rel;
        Break;
      end;
    if rel = '' then
      rel := ExtractFileName(Dst);
    if quarDir = '' then
      quarDir := IncludeTrailingPathDelimiter(CopyQuarBase(P.Job.Dest)) + stamp + '_' +
        SafeFileName(IfThen(P.Job.Name <> '', P.Job.Name, 'copy')) + PathDelim;
    Result := quarDir + rel;
  end;

  procedure Tell(const Path: string);
  begin
    if Assigned(Progress) then
      Progress(bytesDone, bytesTotal, doneN, total, Path, cancel);
  end;

  function DoBackup(var It: TCopyItem): Boolean;
  var
    qp, e: string;
  begin
    Result := True;
    if not P.Job.BackupOld or not PathExists(It.Dst) then
      Exit;
    qp := QuarPath(It.Dst);
    Result := MoveOne(It.Dst, qp, e);
    if Result then
      Log('backup', It.Dst, qp, It.DstSize, It.DstTime, '', 'OK', '')
    else
    begin
      It.Note := _('không cất được bản cũ: ') + e;
      Log('backup', It.Dst, qp, It.DstSize, It.DstTime, '', 'ERR', e);
    end;
  end;

  procedure Fail(var It: TCopyItem; const E: string);
  begin
    It.State := csFailed;
    It.Note := E;
    Inc(Result.Failed);
  end;

  procedure DoExtra(var It: TCopyItem);
  var
    e, qp: string;
    l: TStringList;
  begin
    if P.Job.Extras = ceKeep then
    begin
      It.State := csSkippedRun;
      Exit;
    end;
    if P.Job.Extras = ceQuarantine then
    begin
      qp := QuarPath(It.Dst);
      if MoveOne(It.Dst, qp, e) then
      begin
        It.State := csDone;
        Inc(Result.Done);
        Log('extra-quarantine', It.Dst, qp, It.Size, It.DstTime, '', 'OK', '');
      end
      else
      begin
        Fail(It, e);
        Log('extra-quarantine', It.Dst, qp, It.Size, It.DstTime, '', 'ERR', e);
      end;
    end
    else
    begin
      l := TStringList.Create;
      try
        l.Add(It.Dst);
        if DeletePaths(l, True, OwnerWnd) and not PathExists(It.Dst) then
        begin
          It.State := csDone;
          Inc(Result.Done);
          Log('extra-recycle', It.Dst, '', It.Size, It.DstTime, '', 'OK', '');
        end
        else
        begin
          Fail(It, _('không chuyển được vào Thùng rác'));
          Log('extra-recycle', It.Dst, '', It.Size, It.DstTime, '', 'ERR', It.Note);
        end;
      finally
        l.Free;
      end;
    end;
  end;

  procedure DoFile(var It: TCopyItem);
  var
    e, act: string;
    moved: Boolean;
  begin
    moved := False;
    act := IfThen(P.Job.Mode = cmMove, 'move', 'copy');
    // lúc lập kế hoạch đích chưa có – nay đã có (bị tạo giữa chừng): không ghi đè
    if (It.Kind in [ckNew, ckRename]) and PathExists(It.Dst) then
    begin
      Fail(It, _('đích vừa xuất hiện file cùng tên – bỏ qua, không ghi đè'));
      Log(act, It.Src, It.Dst, It.Size, It.SrcTime, '', 'ERR', It.Note);
      Exit;
    end;
    if It.Kind = ckOverwrite then
      if not DoBackup(It) then
      begin
        Fail(It, It.Note);
        Exit;
      end;
    // di chuyển cùng ổ: đổi tên (nhanh, giữ nguyên quyền / thuộc tính)
    if (P.Job.Mode = cmMove) and SameVolume(It.Src, It.Dst) and not PathExists(It.Dst) and not P.Job.Verify then
    begin
      moved := MoveOne(It.Src, It.Dst, e);
      if not moved then
      begin
        Fail(It, e);
        Log(act, It.Src, It.Dst, It.Size, It.SrcTime, '', 'ERR', e);
        Exit;
      end;
    end
    else if not CopyOne(It.Src, It.Dst, It.Size, bytesDone, bytesTotal, doneN, total, Progress, @cancel, e) then
    begin
      if cancel then
        Exit;
      Fail(It, e);
      Log(act, It.Src, It.Dst, It.Size, It.SrcTime, '', 'ERR', e);
      Exit;
    end;
    h1 := '';
    {$IFDEF WINDOWS}
    if P.Job.CopyAcl and not moved then
      if not CopyAclWin(It.Src, It.Dst, e) then
        It.Note := _('chép xong nhưng không chép được quyền: ') + e;
    {$ENDIF}
    if P.Job.Verify then
    begin
      h1 := HashFileSha256(It.Src, @cancel);
      h2 := HashFileSha256(It.Dst, @cancel);
      if cancel then
        Exit;
      if (h1 = '') or not SameText(h1, h2) then
      begin
        Fail(It, _('xác minh SHA-256 KHÔNG khớp – bản ở đích có thể hỏng'));
        Log(act, It.Src, It.Dst, It.Size, It.SrcTime, h2, 'ERR', It.Note);
        Exit;
      end;
    end;
    if (P.Job.Mode = cmMove) and not moved then
    begin
      // chỉ xoá nguồn khi bản ở đích đủ dung lượng
      if FileSizeOf(It.Dst) <> It.Size then
      begin
        Fail(It, _('bản ở đích không đủ dung lượng – giữ nguyên nguồn'));
        Log(act, It.Src, It.Dst, It.Size, It.SrcTime, h1, 'ERR', It.Note);
        Exit;
      end;
      if not DeleteOne(It.Src, e) then
        It.Note := _('đã chép nhưng không xoá được nguồn: ') + e;
    end;
    It.State := csDone;
    Inc(Result.Done);
    Inc(Result.Bytes, It.Size);
    Log(act, It.Src, It.Dst, It.Size, It.SrcTime, h1, 'OK', It.Note);
  end;

  procedure RunRobocopy;
  var
    pr: TProcess;
    a: TStringList;
    pi, n: Integer;
    buf: array[0..4095] of Byte;
    line, rest: string;
    lt: QWord;
    v: Int64;
    parts: TStringArray;
    badPair: array of Boolean;

    procedure Feed(const S: string);
    var
      j: Integer;
    begin
      // dòng file: "  New File   12345  D:\…" – lấy số byte đầu tiên để tính tiến độ
      parts := Trim(S).Split([#9, ' '], TStringSplitOptions.ExcludeEmpty);
      for j := 0 to High(parts) do
        if TryStrToInt64(parts[j], v) then
        begin
          Inc(bytesDone, v);
          Inc(doneN);
          Break;
        end;
    end;

  begin
    // cất bản sẽ bị ghi đè + tạo sẵn thư mục rỗng trước
    SetLength(badPair, Length(P.Pairs));
    for pi := 0 to P.Count - 1 do
      if P.Items[pi].Kind = ckOverwrite then
        if not DoBackup(P.Items[pi]) then
        begin
          Fail(P.Items[pi], P.Items[pi].Note);
          // robocopy chép cả cặp – sẽ ghi đè file chưa cất được: bỏ cả cặp này
          for n := 0 to High(P.Pairs) do
            if IsUnder(P.Items[pi].Dst, P.Pairs[n].Dst) then
              badPair[n] := True;
        end;
    for pi := 0 to High(P.Pairs) do
    begin
      if cancel then
        Break;
      if badPair[pi] then
      begin
        Log('robocopy', P.Pairs[pi].Src, P.Pairs[pi].Dst, 0, 0, '', 'ERR',
          _('không cất được bản cũ của file sẽ bị ghi đè – không chép cặp này'));
        for n := 0 to P.Count - 1 do
          if (P.Items[n].State = csPending) and IsUnder(P.Items[n].Dst, P.Pairs[pi].Dst) then
            Fail(P.Items[n], _('không chép – có file trong cặp này không cất được bản cũ'));
        Continue;
      end;
      a := TStringList.Create;
      pr := TProcess.Create(nil);
      try
        RoboArgs(P.Job, P.Pairs[pi].Src, P.Pairs[pi].Dst, a);
        pr.Executable := SysUtils.GetEnvironmentVariable('SystemRoot') + '\System32\robocopy.exe';
        pr.Parameters.Assign(a);
        pr.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
        line := '';
        for n := 0 to a.Count - 1 do
          line := line + ' ' + a[n];
        Log('robocopy', P.Pairs[pi].Src, P.Pairs[pi].Dst, 0, 0, '', 'START', Trim(line));
        pr.Execute;
        rest := '';
        lt := 0;
        while pr.Running or (pr.Output.NumBytesAvailable > 0) do
        begin
          if cancel then
          begin
            pr.Terminate(1);
            Break;
          end;
          if pr.Output.NumBytesAvailable > 0 then
          begin
            n := pr.Output.Read(buf, SizeOf(buf));
            SetString(line, PAnsiChar(@buf[0]), n);
            rest := rest + line;
            while Pos(#10, rest) > 0 do
            begin
              Feed(Copy(rest, 1, Pos(#10, rest) - 1));
              Delete(rest, 1, Pos(#10, rest));
            end;
          end
          else
            Sleep(50);
          if Assigned(Progress) and (GetTickCount64 - lt >= 200) then
          begin
            lt := GetTickCount64;
            Progress(Min(bytesDone, bytesTotal), bytesTotal, Min(doneN, total), total, P.Pairs[pi].Src, cancel);
          end;
        end;
        if rest <> '' then
          Feed(rest);
        pr.WaitOnExit;
        Result.RoboExit := Max(Result.RoboExit, pr.ExitStatus);
        Log('robocopy', P.Pairs[pi].Src, P.Pairs[pi].Dst, 0, 0, '', IfThen(pr.ExitStatus < 8, 'OK', 'ERR'),
          'exit ' + IntToStr(pr.ExitStatus));
      finally
        pr.Free;
        a.Free;
      end;
    end;
    // kiểm lại từng mục theo kế hoạch: bản ở đích đúng dung lượng + giờ sửa
    bytesDone := 0;
    doneN := 0;
    for pi := 0 to P.Count - 1 do
      with P.Items[pi] do
      begin
        if (State <> csPending) or not (Kind in [ckNew, ckOverwrite, ckDir]) then
          Continue;
        if Kind = ckDir then
        begin
          if DirectoryExists(Dst) then
          begin
            State := csDone;
            Log('mkdir', '', Dst, 0, 0, '', 'OK', '');
          end
          else
            State := csSkippedRun;
          Continue;
        end;
        if (FileSizeOf(Dst) = Size) and (Abs(FileTimeOf(Dst) - SrcTime) <= TIME_TOL) then
        begin
          if P.Job.Verify and (P.Job.Mode <> cmMove) then
          begin
            h1 := HashFileSha256(Src, @cancel);
            h2 := HashFileSha256(Dst, @cancel);
            if (h1 = '') or not SameText(h1, h2) then
            begin
              Fail(P.Items[pi], _('xác minh SHA-256 KHÔNG khớp – bản ở đích có thể hỏng'));
              Log('copy', Src, Dst, Size, SrcTime, h2, 'ERR', P.Items[pi].Note);
              Continue;
            end;
          end;
          State := csDone;
          Inc(Result.Done);
          Inc(Result.Bytes, Size);
          Log(IfThen(P.Job.Mode = cmMove, 'move', 'copy'), Src, Dst, Size, SrcTime, '', 'OK', 'robocopy');
        end
        else
        begin
          Fail(P.Items[pi], _('robocopy không chép file này (xem mã thoát / quyền)'));
          Log(IfThen(P.Job.Mode = cmMove, 'move', 'copy'), Src, Dst, Size, SrcTime, '', 'ERR', P.Items[pi].Note);
        end;
      end;
  end;

  procedure RemoveEmptySourceDirs;
  var
    pi: Integer;

    function Clean(const D: string; IsRoot: Boolean): Boolean;
    var
      sr: TSearchRec;
      empty: Boolean;
    begin
      empty := True;
      if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory, sr) = 0 then
      try
        repeat
          if (sr.Name = '.') or (sr.Name = '..') then
            Continue;
          // junction / liên kết thư mục: không đi theo (tránh xoá thư mục rỗng ngoài cây nguồn), coi như còn dữ liệu
          if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
          begin
            if not Clean(IncludeTrailingPathDelimiter(D) + sr.Name, False) then
              empty := False;
          end
          else
            empty := False;
        until FindNext(sr) <> 0;
      finally
        SysUtils.FindClose(sr);
      end;
      Result := empty and not IsRoot and RemoveDir(D);
    end;

  begin
    for pi := 0 to High(P.Pairs) do
      if DirectoryExists(P.Pairs[pi].Src) then
        Clean(P.Pairs[pi].Src, True);   // chỉ xoá thư mục con đã rỗng – giữ thư mục nguồn gốc
  end;

begin
  Result := Default(TCopyRunStats);
  t0 := GetTickCount64;
  cancel := False;
  quarDir := '';
  stamp := FormatDateTime('yyyymmdd-hhnnss', Now);
  Result.LogFile := CopyLogDir + stamp + '_' + SafeFileName(IfThen(P.Job.Name <> '', P.Job.Name, 'copy')) + '.csv';
  k := 2;
  while FileExists(Result.LogFile) do
  begin
    Result.LogFile := CopyLogDir + stamp + '-' + IntToStr(k) + '_' +
      SafeFileName(IfThen(P.Job.Name <> '', P.Job.Name, 'copy')) + '.csv';
    Inc(k);
  end;
  lg := TStringList.Create;
  try
    lg.Add(#$EF#$BB#$BF + 'time;action;src;dst;size;mtime;sha256;result;note');
    total := 0;
    bytesTotal := 0;
    for i := 0 to P.Count - 1 do
      if (P.Items[i].State = csPending) and (P.Items[i].Kind in [ckNew, ckOverwrite, ckRename]) then
      begin
        Inc(total);
        Inc(bytesTotal, P.Items[i].Size);
      end;
    bytesDone := 0;
    doneN := 0;
    useRobo := False;
    case P.Job.Engine of
      cnRobocopy: useRobo := RobocopyCompatible(P.Job, why);
      cnAuto: useRobo := RobocopyCompatible(P.Job, why) and (total > 0);
    end;
    if useRobo then
      Result.EngineUsed := cnRobocopy
    else
      Result.EngineUsed := cnBuiltin;
    Log('start', string.Join(' + ', P.Job.Sources), P.Job.Dest, bytesTotal, 0, '', CopyModeName(P.Job.Mode),
      CopyJobText(P.Job) + ' · ' + CopyEngineName(Result.EngineUsed));
    SaveLog;
    if useRobo then
      RunRobocopy
    else
      for i := 0 to P.Count - 1 do
      begin
        if cancel then
          Break;
        if P.Items[i].State <> csPending then
          Continue;
        case P.Items[i].Kind of
          ckDir:
            begin
              if ForceDirectories(P.Items[i].Dst) then
              begin
                P.Items[i].State := csDone;
                Log('mkdir', '', P.Items[i].Dst, 0, 0, '', 'OK', '');
                {$IFDEF WINDOWS}
                for k := 0 to High(P.Pairs) do
                  if P.Job.CopyAcl and (P.Items[i].Rel <> '.') and IsUnder(P.Items[i].Dst, P.Pairs[k].Dst) then
                  begin
                    q := IncludeTrailingPathDelimiter(P.Pairs[k].Src) + P.Items[i].Rel;
                    if DirectoryExists(q) then
                      CopyAclWin(q, P.Items[i].Dst, err);
                    Break;
                  end;
                {$ENDIF}
              end
              else
                Fail(P.Items[i], _('không tạo được thư mục'));
            end;
          ckNew, ckOverwrite, ckRename:
            begin
              Tell(P.Items[i].Src);
              DoFile(P.Items[i]);
              Inc(doneN);
              Inc(bytesDone, P.Items[i].Size);
              if (doneN mod 200) = 0 then
                SaveLog;
            end;
        end;
      end;
    // file thừa (đồng bộ một chiều) – sau khi chép xong
    if not cancel and (P.Job.Mode = cmMirror) then
      for i := 0 to P.Count - 1 do
        if (P.Items[i].State = csPending) and (P.Items[i].Kind in [ckExtra, ckExtraDir]) then
          DoExtra(P.Items[i]);
    if not cancel and (P.Job.Mode = cmMove) and (Result.Failed = 0) then
      RemoveEmptySourceDirs;
    for i := 0 to P.Count - 1 do
      if P.Items[i].Kind in [ckSame, ckSkip] then
        Inc(Result.Skipped);
    Result.Cancelled := cancel;
    Result.QuarDir := quarDir;
    Result.ElapsedMs := GetTickCount64 - t0;
    Log('end', '', '', Result.Bytes, 0, '', IfThen(cancel, 'CANCEL', IfThen(Result.Failed > 0, 'ERR', 'OK')),
      Format('%d / %d / %d', [Result.Done, Result.Failed, Result.Skipped]));
    SaveLog;
  finally
    lg.Free;
  end;
  if Assigned(Progress) then
    Progress(bytesTotal, bytesTotal, total, total, '', cancel);
end;

{ ---------- hoàn tác ---------- }

{ 'yyyy-mm-dd hh:nn:ss' → TDateTime; lỗi = ngày rất xa (coi như khác) }
function ScanDateTimeDef(const S: string): TDateTime;
begin
  try
    Result := ScanDateTime('yyyy-mm-dd hh:nn:ss', S);
  except
    Result := 0;
  end;
end;

function UndoCopyRun(const LogFile: string; Errors: TStrings; out Restored: Integer): Boolean;
var
  sl, outLog: TStringList;
  i: Integer;
  f: TStringArray;
  err: string;
  sz: Int64;

  procedure Add(const Act, A, B, Res: string);
  begin
    outLog.Add(CsvField(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ';') + ';' + Act + ';' + CsvField(A, ';') + ';' +
      CsvField(B, ';') + ';;;;' + Res + ';');
  end;

begin
  Restored := 0;
  Result := False;
  if not FileExists(LogFile) then
    Exit;
  sl := TStringList.Create;
  outLog := TStringList.Create;
  try
    sl.LoadFromFile(LogFile);
    outLog.Add(#$EF#$BB#$BF + 'time;action;src;dst;size;mtime;sha256;result;note');
    // ngược thứ tự: bản mới bị gỡ trước rồi mới trả bản cũ về
    for i := sl.Count - 1 downto 1 do
    begin
      f := SplitCsvLine(sl[i]);
      if (Length(f) < 8) or (f[7] <> 'OK') then
        Continue;
      sz := StrToInt64Def(f[4], -1);
      if f[1] = 'copy' then
      begin
        // bỏ bản đã chép – chỉ khi chưa bị sửa (cùng dung lượng)
        if not PathExists(f[3]) then
          Continue;
        // cùng dung lượng chưa đủ (sửa tại chỗ giữ nguyên cỡ): so cả ngày sửa (bộ chép giữ ngày sửa của nguồn)
        if (FileSizeOf(f[3]) <> sz) or ((f[5] <> '') and (FileAge(f[3]) <> -1) and
          (Abs(FileDateToDateTime(FileAge(f[3])) - ScanDateTimeDef(f[5])) > 3 / 86400)) then
        begin
          Errors.Add(f[3] + ' – ' + _('đã bị sửa sau khi chép, giữ nguyên'));
          Continue;
        end;
        if DeleteOne(f[3], err) then
        begin
          Inc(Restored);
          Add('undo-copy', f[2], f[3], 'OK');
        end
        else
          Errors.Add(f[3] + ' – ' + err);
      end
      else if f[1] = 'move' then
      begin
        if PathExists(f[2]) then
        begin
          Errors.Add(f[2] + ' – ' + _('đã có file khác ở vị trí cũ, không ghi đè'));
          Continue;
        end;
        if not PathExists(f[3]) then
        begin
          Errors.Add(f[3] + ' – ' + _('không còn ở đích'));
          Continue;
        end;
        if MoveOne(f[3], f[2], err) then
        begin
          Inc(Restored);
          Add('undo-move', f[3], f[2], 'OK');
        end
        else
          Errors.Add(f[3] + ' – ' + err);
      end
      else if (f[1] = 'backup') or (f[1] = 'extra-quarantine') or (f[1] = 'quarantine') then
      begin
        if PathExists(f[2]) then
        begin
          Errors.Add(f[2] + ' – ' + _('đã có file khác ở vị trí cũ, không ghi đè'));
          Continue;
        end;
        if not PathExists(f[3]) then
        begin
          Errors.Add(f[3] + ' – ' + _('không còn trong thư mục cách ly'));
          Continue;
        end;
        if MoveOne(f[3], f[2], err) then
        begin
          Inc(Restored);
          Add('undo-' + f[1], f[3], f[2], 'OK');
        end
        else
          Errors.Add(f[2] + ' – ' + err);
      end
      else if f[1] = 'mkdir' then
        RemoveDir(f[3])    // chỉ xoá được khi đã rỗng
      else if f[1] = 'rmdir' then
      begin
        if ForceDirectories(f[2]) then
          Add('undo-rmdir', f[2], '', 'OK');
      end;
    end;
    try
      outLog.SaveToFile(ChangeFileExt(LogFile, '') + '_undo.csv');
    except
    end;
    Result := True;
  finally
    outLog.Free;
    sl.Free;
  end;
end;

procedure WriteCopyPlanCsv(P: TCopyPlan; const FileName: string; Sep: Char);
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

begin
  h := TStringList.Create;
  try
    h.Add(_('Thao tác') + Sep + _('Nguồn') + Sep + _('Đích') + Sep + _('Dung lượng (byte)') + Sep + _('Nguồn sửa lần cuối') +
      Sep + _('Đích sửa lần cuối') + Sep + _('Kết quả') + Sep + _('Ghi chú'));
    for i := 0 to P.Count - 1 do
      with P.Items[i] do
        h.Add(CsvField(CopyKindName(Kind, P.Job.Mode), Sep) + Sep + CsvField(Src, Sep) + Sep + CsvField(Dst, Sep) + Sep +
          IntToStr(Size) + Sep + T(SrcTime) + Sep + T(DstTime) + Sep +
          CsvField(IfThen(State = csDone, 'OK', IfThen(State = csFailed, _('lỗi'), '')), Sep) + Sep + CsvField(Note, Sep));
    h.WriteBOM := True;
    h.TextLineBreakStyle := tlbsCRLF;
    h.SaveToFile(FileName, TEncoding.UTF8);
  finally
    h.Free;
  end;
end;

{ ---------- lưu tác vụ ---------- }

function CopyJobsFile: string;
begin
  Result := ConfigDir + 'copyjobs.ini';
end;

procedure ListCopyJobs(Names: TStrings);
var
  ini: TMemIniFile;
  secs: TStringList;
  i: Integer;
begin
  Names.Clear;
  if not FileExists(CopyJobsFile) then
    Exit;
  ini := TMemIniFile.Create(CopyJobsFile);
  secs := TStringList.Create;
  try
    ini.ReadSections(secs);
    for i := 0 to secs.Count - 1 do
      if Copy(secs[i], 1, 4) = 'job:' then
        Names.Add(Copy(secs[i], 5, MaxInt));
  finally
    secs.Free;
    ini.Free;
  end;
end;

function LoadCopyJob(const Name: string; out J: TCopyJob): Boolean;
var
  ini: TMemIniFile;
  s: string;
begin
  J := DefaultCopyJob;
  Result := False;
  if not FileExists(CopyJobsFile) then
    Exit;
  ini := TMemIniFile.Create(CopyJobsFile);
  try
    s := 'job:' + Name;
    if not ini.SectionExists(s) then
      Exit;
    J.Name := Name;
    J.Sources := ini.ReadString(s, 'sources', '').Split(['|'], TStringSplitOptions.ExcludeEmpty);
    J.Dest := ini.ReadString(s, 'dest', '');
    J.SubPerSource := ini.ReadBool(s, 'subdir', False);
    J.Mode := TCopyMode(EnsureRange(ini.ReadInteger(s, 'mode', 0), 0, Ord(High(TCopyMode))));
    J.Conflict := TCopyConflict(EnsureRange(ini.ReadInteger(s, 'conflict', Ord(ccNewer)), 0, Ord(High(TCopyConflict))));
    J.Extras := TCopyExtras(EnsureRange(ini.ReadInteger(s, 'extras', 0), 0, Ord(High(TCopyExtras))));
    J.Filter := ini.ReadString(s, 'filter', '');
    J.ExcludeDirs := ini.ReadString(s, 'exclude', '');
    J.CopyAcl := ini.ReadBool(s, 'acl', False);
    J.Verify := ini.ReadBool(s, 'verify', False);
    J.BackupOld := ini.ReadBool(s, 'backup', True);
    J.Engine := TCopyEngine(EnsureRange(ini.ReadInteger(s, 'engine', 0), 0, Ord(High(TCopyEngine))));
    Result := True;
  finally
    ini.Free;
  end;
end;

procedure SaveCopyJob(const J: TCopyJob);
var
  ini: TMemIniFile;
  s: string;
begin
  ini := TMemIniFile.Create(CopyJobsFile);
  try
    s := 'job:' + J.Name;
    ini.EraseSection(s);
    ini.WriteString(s, 'sources', string.Join('|', J.Sources));
    ini.WriteString(s, 'dest', J.Dest);
    ini.WriteBool(s, 'subdir', J.SubPerSource);
    ini.WriteInteger(s, 'mode', Ord(J.Mode));
    ini.WriteInteger(s, 'conflict', Ord(J.Conflict));
    ini.WriteInteger(s, 'extras', Ord(J.Extras));
    ini.WriteString(s, 'filter', J.Filter);
    ini.WriteString(s, 'exclude', J.ExcludeDirs);
    ini.WriteBool(s, 'acl', J.CopyAcl);
    ini.WriteBool(s, 'verify', J.Verify);
    ini.WriteBool(s, 'backup', J.BackupOld);
    ini.WriteInteger(s, 'engine', Ord(J.Engine));
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

procedure DeleteCopyJob(const Name: string);
var
  ini: TMemIniFile;
begin
  if not FileExists(CopyJobsFile) then
    Exit;
  ini := TMemIniFile.Create(CopyJobsFile);
  try
    ini.EraseSection('job:' + Name);
    IniSaveAtomic(ini);
  finally
    ini.Free;
  end;
end;

{ ---------- lập lịch ---------- }

function CliExe: string;
begin
  Result := ExeDir + {$IFDEF WINDOWS}'tFolderAudit-cli.exe'{$ELSE}'tFolderAudit-cli'{$ENDIF};
  if not FileExists(Result) then
    Result := ParamStr(0);
end;

function CopyJobCommand(const Name: string): string;
begin
  Result := '"' + CliExe + '" --copy-job "' + Name + '"';
end;

function CopyJobTaskName(const Name: string): string;
begin
  Result := 'tFolderAudit\' + _('Sao chép') + ' - ' + StringReplace(Name, '\', '-', [rfReplaceAll]);
end;

function RunSchtasks(const Args: array of string; out OutText: string): Integer;
var
  pr: TProcess;
  i: Integer;
  sl: TStringList;
begin
  Result := -1;
  OutText := '';
  pr := TProcess.Create(nil);
  sl := TStringList.Create;
  try
    pr.Executable := 'schtasks.exe';
    for i := 0 to High(Args) do
      pr.Parameters.Add(Args[i]);
    pr.Options := [poUsePipes, poStderrToOutPut, poNoConsole, poWaitOnExit];
    try
      pr.Execute;
      sl.LoadFromStream(pr.Output);
      OutText := Trim(sl.Text);
      Result := pr.ExitStatus;
    except
      on E: Exception do
        OutText := E.Message;
    end;
  finally
    sl.Free;
    pr.Free;
  end;
end;

function TaskScheduled(const TaskName: string): Boolean;
var
  o: string;
begin
  {$IFDEF WINDOWS}
  Result := RunSchtasks(['/Query', '/TN', TaskName], o) = 0;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function CopyJobScheduled(const Name: string): Boolean;
begin
  Result := TaskScheduled(CopyJobTaskName(Name));
end;

function ScheduleTask(const TaskName, Command: string; Freq, Day: Integer; const AtTime: string; out Err: string): Boolean;
const
  DAYS: array[1..7] of string = ('MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN');
var
  o: string;
  r: Integer;
begin
  Err := '';
  {$IFDEF WINDOWS}
  if Freq = 0 then
  begin
    r := RunSchtasks(['/Delete', '/TN', TaskName, '/F'], o);
    Result := (r = 0) or not TaskScheduled(TaskName);
    if not Result then
      Err := o;
    Exit;
  end;
  case Freq of
    1: r := RunSchtasks(['/Create', '/F', '/TN', TaskName, '/TR', Command, '/SC', 'DAILY', '/ST', AtTime, '/RL', 'HIGHEST'], o);
    2: r := RunSchtasks(['/Create', '/F', '/TN', TaskName, '/TR', Command, '/SC', 'WEEKLY',
         '/D', DAYS[EnsureRange(Day, 1, 7)], '/ST', AtTime, '/RL', 'HIGHEST'], o);
  else
    r := RunSchtasks(['/Create', '/F', '/TN', TaskName, '/TR', Command, '/SC', 'HOURLY',
      '/MO', IntToStr(EnsureRange(Day, 1, 23)), '/ST', AtTime, '/RL', 'HIGHEST'], o);
  end;
  Result := r = 0;
  if not Result then
    Err := o;
  {$ELSE}
  if Freq = 0 then
    Exit(True);
  Err := _('Trên Linux / NAS: thêm dòng sau vào crontab (crontab -e):') + LineEnding;
  case Freq of
    1: Err := Err + Copy(AtTime, 4, 2) + ' ' + Copy(AtTime, 1, 2) + ' * * *';
    2: Err := Err + Copy(AtTime, 4, 2) + ' ' + Copy(AtTime, 1, 2) + ' * * ' + IntToStr(Day mod 7);
  else
    Err := Err + Copy(AtTime, 4, 2) + ' */' + IntToStr(EnsureRange(Day, 1, 23)) + ' * * *';
  end;
  Err := Err + ' ' + Command;
  Result := False;
  {$ENDIF}
end;

function ScheduleCopyJob(const Name: string; Freq, Day: Integer; const AtTime: string; out Err: string): Boolean;
begin
  Result := ScheduleTask(CopyJobTaskName(Name), CopyJobCommand(Name), Freq, Day, AtTime, Err);
end;

function CopyFilePreserve(const Src, Dst: string; out Err: string): Boolean;
begin
  ForceDirectories(ExtractFileDir(Dst));
  Result := CopyOne(Src, Dst, FileSizeOf(Src), 0, 0, 0, 0, nil, nil, Err);
end;

end.
