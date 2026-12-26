{ tFolderAudit – quét cây thư mục nhiều luồng.
  Windows: mở thư mục bằng CreateFileW(FILE_FLAG_BACKUP_SEMANTICS) rồi đọc theo lô bằng
  GetFileInformationByHandleEx(FileFullDirectoryInfo) – lấy luôn dung lượng trên đĩa (AllocationSize).
  Khi chạy quyền quản trị và bật SeBackupPrivilege, cách mở này đọc được cả thư mục bị chặn quyền.
  Không đi vào junction / symlink (tránh đếm hai lần, tránh vòng lặp). }
unit tfa_scan;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, SyncObjs, tfa_model
  {$IFDEF WINDOWS}, Windows{$ENDIF}
  {$IFDEF UNIX}, BaseUnix, Unix{$ENDIF}, tfa_remote;

type
  TScanOptions = record
    Threads: Integer;      // 0 = tự chọn (ổ mạng 12, ổ cục bộ 4)
    Excludes: string;      // mặt nạ tên thư mục bỏ qua, ngăn cách bằng ";" – VD: node_modules;.git
    MaxDepth: Integer;     // 0 = không giới hạn; N = chỉ đọc nội dung thư mục tới cấp N (cấp N+1 chỉ có tên)
  end;

  TScanJob = class;

  TScanWorker = class(TThread)
  private
    FJob: TScanJob;
  protected
    procedure Execute; override;
  public
    constructor Create(AJob: TScanJob);
  end;

  { TScanJob }

  TScanJob = class
  private
    FRoot: TDirNode;
    FPath: string;
    FQueue: array of TDirNode;
    FQCount: Integer;
    FLock: SyncObjs.TCriticalSection;
    FEvent: PRTLEvent;
    FActive: Integer;
    FRunning: LongInt;
    FWorkers: array of TScanWorker;
    FCancel: Boolean;
    FDone: LongInt;
    FFiles, FDirs, FBytes, FDenied: Int64;
    FCurrent: TDirNode;
    FStartTick, FElapsed: QWord;
    FOpt: TScanOptions;
    FExcl: TStringList;
    FUtcOffset: Double;
    FOwnsRoot: Boolean;
    FHasRemote: Boolean;
    FListers: TStringList;   // nguồn từ xa: đường dẫn gốc → TRemoteLister
    FRemoteErr: string;      // lỗi đầu tiên khi đọc nguồn từ xa (hiện cho người dùng)
    function Pop: TDirNode;
    function SourceOf(N: TDirNode): TDirNode;
    function ListerFor(Src: TDirNode; out Err: string): TRemoteLister;
    procedure ScanRemote(N: TDirNode);
    procedure PushMany(const Nodes: array of TDirNode; Count: Integer);
    procedure FinishOne;
    procedure WorkerDone;
    procedure ScanDir(N: TDirNode);
    procedure ScanAny(N: TDirNode);
    function Excluded(const DirName: string): Boolean;
    {$IFDEF WINDOWS}
    function ScanDirFind(N: TDirNode): Boolean;
    {$ENDIF}
  public
    constructor Create(const APath: string; const AOpt: TScanOptions);
    { quét nhiều nguồn: gốc ảo tên ASetName, mỗi nguồn là một nhánh cấp 1 (quét song song chung một hàng đợi) }
    constructor CreateMulti(const ASetName: string; const APaths: array of string; const AOpt: TScanOptions);
    destructor Destroy; override;
    procedure Start;
    procedure Cancel;
    procedure WaitFor;
    function Done: Boolean;
    function DetachRoot: TDirNode;
    function CurrentPath: string;
    function ElapsedMs: QWord;
    property Root: TDirNode read FRoot;
    property Path: string read FPath;
    property Cancelled: Boolean read FCancel;
    property FilesScanned: Int64 read FFiles;
    property DirsScanned: Int64 read FDirs;
    property BytesScanned: Int64 read FBytes;
    property DeniedDirs: Int64 read FDenied;
    { lỗi đầu tiên khi đọc nguồn từ xa ('' = không có) }
    function RemoteError: string;
  end;

function DefaultScanOptions: TScanOptions;
function WildMatch(const Mask, S: string): Boolean;
function NormalizeScanPath(const P: string): string;

implementation

uses
  tfa_sys;

{ nguồn có mở được không (nguồn từ xa: kiểm tra khi quét) }
function SourceAvailable(const P: string): Boolean;
begin
  Result := IsRemoteUri(P) or DirectoryExists(P);
end;

function DefaultScanOptions: TScanOptions;
begin
  Result.Threads := 0;
  Result.Excludes := '';
  Result.MaxDepth := 0;
end;

function NormalizeScanPath(const P: string): string;
begin
  if IsRemoteUri(P) then
    Exit(NormalizeRemoteUri(P));
  Result := Trim(P);
  if (Length(Result) >= 2) and (Result[1] = '"') and (Result[Length(Result)] = '"') then
    Result := Copy(Result, 2, Length(Result) - 2);
  {$IFDEF WINDOWS}
  Result := StringReplace(Result, '/', '\', [rfReplaceAll]);
  if (Length(Result) = 2) and (Result[2] = ':') then
    Result := Result + '\'
  else if (Result <> '') and (Copy(Result, 1, 2) <> '\\') then
    Result := FullPathUtf8(Result);  // đường dẫn tương đối / có "..": \\?\ chỉ nhận đường dẫn tuyệt đối
  if (Length(Result) > 3) then
    Result := ExcludeTrailingPathDelimiter(Result);
  {$ELSE}
  if Result <> '' then
    Result := FullPathUtf8(Result);
  if (Length(Result) > 1) then
    Result := ExcludeTrailingPathDelimiter(Result);
  {$ENDIF}
end;

{ So khớp mặt nạ * ? không phân biệt hoa thường }
function WildMatch(const Mask, S: string): Boolean;

  function M(mi, si: Integer): Boolean;
  begin
    while mi <= Length(Mask) do
    begin
      case Mask[mi] of
        '*':
          begin
            while (mi <= Length(Mask)) and (Mask[mi] = '*') do
              Inc(mi);
            if mi > Length(Mask) then
              Exit(True);
            while si <= Length(S) do
            begin
              if M(mi, si) then
                Exit(True);
              Inc(si);
            end;
            Exit(False);
          end;
        '?':
          begin
            if si > Length(S) then
              Exit(False);
            Inc(mi);
            Inc(si);
          end;
      else
        if (si > Length(S)) or (UpCase(Mask[mi]) <> UpCase(S[si])) then
          Exit(False);
        Inc(mi);
        Inc(si);
      end;
    end;
    Result := si > Length(S);
  end;

begin
  Result := M(1, 1);
end;

{ TScanWorker }

constructor TScanWorker.Create(AJob: TScanJob);
begin
  inherited Create(True);
  FJob := AJob;
  FreeOnTerminate := False;
end;

procedure TScanWorker.Execute;
var
  n: TDirNode;
begin
  try
    while True do
    begin
      n := FJob.Pop;
      if n = nil then
        Break;
      try
        FJob.ScanAny(n);
      except
        Include(n.Flags, dfError);
      end;
      FJob.FinishOne;
    end;
  finally
    FJob.WorkerDone;
  end;
end;

{ TScanJob }

constructor TScanJob.Create(const APath: string; const AOpt: TScanOptions);
var
  i: Integer;
  age: LongInt;
  parts: TStringArray;
begin
  inherited Create;
  FPath := NormalizeScanPath(APath);
  FOpt := AOpt;
  FLock := SyncObjs.TCriticalSection.Create;
  FEvent := RTLEventCreate;
  FRoot := TDirNode.Create(FPath, nil);
  FOwnsRoot := True;
  FExcl := TStringList.Create;
  parts := AOpt.Excludes.Split([';', ',', '|']);
  for i := 0 to High(parts) do
    if Trim(parts[i]) <> '' then
      FExcl.Add(Trim(parts[i]));
  FUtcOffset := -GetLocalTimeOffset / 1440.0;
  FListers := TStringList.Create;
  FListers.OwnsObjects := True;
  FHasRemote := IsRemoteUri(FPath);
  if FHasRemote then
    Exit;
  // FileAge trả -1 với thư mục trên Windows → không đổi được ngày, bỏ qua
  try
    age := FileAge(FPath);
    if age <> -1 then
      FRoot.MTime := FileDateToDateTime(age);
  except
    FRoot.MTime := 0;
  end;
end;

constructor TScanJob.CreateMulti(const ASetName: string; const APaths: array of string; const AOpt: TScanOptions);
var
  i, k: Integer;
  parts: TStringArray;
  p: string;
  n: TDirNode;
  dup: Boolean;
begin
  inherited Create;
  FPath := ASetName;
  FOpt := AOpt;
  FLock := SyncObjs.TCriticalSection.Create;
  FEvent := RTLEventCreate;
  FRoot := TDirNode.Create(ASetName, nil);
  FRoot.Virtual := True;
  FOwnsRoot := True;
  FExcl := TStringList.Create;
  parts := AOpt.Excludes.Split([';', ',', '|']);
  for i := 0 to High(parts) do
    if Trim(parts[i]) <> '' then
      FExcl.Add(Trim(parts[i]));
  FUtcOffset := -GetLocalTimeOffset / 1440.0;
  FListers := TStringList.Create;
  FListers.OwnsObjects := True;
  for i := 0 to High(APaths) do
  begin
    if Trim(APaths[i]) = '' then
      Continue;
    p := NormalizeScanPath(Trim(APaths[i]));
    dup := False;
    for k := 0 to FRoot.DirCount - 1 do
      if SameText(FRoot.Dirs[k].Name, p) then
        dup := True;
    if dup then
      Continue;
    n := FRoot.AddDir(p);
    if IsRemoteUri(p) then
    begin
      FHasRemote := True;
      Continue;
    end;
    try
      if FileAge(p) <> -1 then
        n.MTime := FileDateToDateTime(FileAge(p));
    except
      n.MTime := 0;
    end;
  end;
end;

destructor TScanJob.Destroy;
var
  i: Integer;
begin
  Cancel;
  for i := 0 to High(FWorkers) do
  begin
    FWorkers[i].WaitFor;
    FWorkers[i].Free;
  end;
  if FOwnsRoot then
    FRoot.Free;
  FExcl.Free;
  FListers.Free;
  RTLEventDestroy(FEvent);
  FLock.Free;
  inherited Destroy;
end;

function TScanJob.Excluded(const DirName: string): Boolean;
var
  i: Integer;
begin
  for i := 0 to FExcl.Count - 1 do
    if WildMatch(FExcl[i], DirName) then
      Exit(True);
  Result := False;
end;

procedure TScanJob.Start;
var
  n, i: Integer;
begin
  FStartTick := GetTickCount64;
  n := FOpt.Threads;
  if n <= 0 then
    if IsNetworkPath(FPath) then
      n := 12
    else
      n := 4;
  if FRoot.Virtual then
  begin
    // quét nhiều nguồn: có ổ mạng thì dùng nhiều luồng hơn; nguồn không có → đánh dấu lỗi, quét các nguồn còn lại
    if FOpt.Threads <= 0 then
      for i := 0 to FRoot.DirCount - 1 do
        if IsNetworkPath(FRoot.Dirs[i].Name) then
          n := 12;
    if n > 32 then
      n := 32;
    SetLength(FQueue, 256 + FRoot.DirCount * 2);
    FQCount := 0;
    for i := 0 to FRoot.DirCount - 1 do
      if SourceAvailable(FRoot.Dirs[i].Name) then
      begin
        FQueue[FQCount] := FRoot.Dirs[i];
        Inc(FQCount);
      end
      else
      begin
        Include(FRoot.Dirs[i].Flags, dfError);
        FRoot.Dirs[i].ErrorCode := 3;
      end;
    if FQCount = 0 then
    begin
      Include(FRoot.Flags, dfError);
      FRoot.ErrorCode := 3;
      FRoot.Aggregate;
      FElapsed := 0;
      FDone := 1;
      Exit;
    end;
    SetLength(FWorkers, n);
    FRunning := n;
    for i := 0 to n - 1 do
      FWorkers[i] := TScanWorker.Create(Self);
    for i := 0 to n - 1 do
      FWorkers[i].Start;
    Exit;
  end;
  if FHasRemote and (FOpt.Threads <= 0) then
    n := 4;   // máy chủ FTP / Microsoft Graph giới hạn số kết nối
  if n > 32 then
    n := 32;
  if not SourceAvailable(FPath) then
  begin
    Include(FRoot.Flags, dfError);
    FRoot.ErrorCode := 3; // ERROR_PATH_NOT_FOUND
    FElapsed := 0;
    FDone := 1;
    Exit;
  end;
  SetLength(FQueue, 256);
  FQueue[0] := FRoot;
  FQCount := 1;
  SetLength(FWorkers, n);
  FRunning := n;
  for i := 0 to n - 1 do
    FWorkers[i] := TScanWorker.Create(Self);
  for i := 0 to n - 1 do
    FWorkers[i].Start;
end;

procedure TScanJob.Cancel;
begin
  FCancel := True;
  RTLEventSetEvent(FEvent);
end;

procedure TScanJob.WaitFor;
var
  i: Integer;
begin
  for i := 0 to High(FWorkers) do
    FWorkers[i].WaitFor;
end;

function TScanJob.Done: Boolean;
begin
  Result := InterlockedCompareExchange(FDone, 0, 0) <> 0;
end;

function TScanJob.DetachRoot: TDirNode;
begin
  Result := FRoot;
  FOwnsRoot := False;
end;

function TScanJob.CurrentPath: string;
var
  n: TDirNode;
begin
  n := FCurrent;
  if n = nil then
    Result := FPath
  else
    Result := n.FullPath;
end;

function TScanJob.ElapsedMs: QWord;
begin
  if Done then
    Result := FElapsed
  else if FStartTick = 0 then
    Result := 0
  else
    Result := GetTickCount64 - FStartTick;
end;

function TScanJob.SourceOf(N: TDirNode): TDirNode;
begin
  Result := N;
  while not Result.IsSourceRoot and (Result.Parent <> nil) do
    Result := Result.Parent;
end;

function TScanJob.ListerFor(Src: TDirNode; out Err: string): TRemoteLister;
var
  i: Integer;
begin
  Err := '';
  FLock.Acquire;
  try
    i := FListers.IndexOf(Src.Name);
    if i >= 0 then
      Exit(TRemoteLister(FListers.Objects[i]));
    if OpenRemote(Src.Name, Result, Err) then
      FListers.AddObject(Src.Name, Result)
    else
      Result := nil;
  finally
    FLock.Release;
  end;
end;

function TScanJob.RemoteError: string;
begin
  FLock.Acquire;
  try
    Result := FRemoteErr;
  finally
    FLock.Release;
  end;
end;

procedure TScanJob.ScanAny(N: TDirNode);
begin
  if FHasRemote and IsRemoteUri(SourceOf(N).Name) then
    ScanRemote(N)
  else
    ScanDir(N);
end;

{ nguồn từ xa (bản thử nghiệm): đọc danh sách qua curl / Microsoft Graph – chỉ đọc }
procedure TScanJob.ScanRemote(N: TDirNode);
var
  src, p: TDirNode;
  rel, err: string;
  l: TRemoteLister;
  e: TRemoteEntries;
  den: Boolean;
  i, np: Integer;
  child: TDirNode;
  pend: array of TDirNode;
  nf, nb: Int64;
begin
  FCurrent := N;
  src := SourceOf(N);
  rel := '';
  p := N;
  while p <> src do
  begin
    if rel = '' then
      rel := p.Name
    else
      rel := p.Name + '/' + rel;
    p := p.Parent;
  end;
  den := False;
  l := ListerFor(src, err);
  if (l = nil) or not l.List(rel, e, den, err) then
  begin
    FLock.Acquire;
    try
      if FRemoteErr = '' then
        FRemoteErr := N.FullPath + ': ' + err;
    finally
      FLock.Release;
    end;
    if den then
    begin
      Include(N.Flags, dfDenied);
      N.ErrorCode := 5;
      InterlockedIncrement64(FDenied);
    end
    else
    begin
      Include(N.Flags, dfError);
      N.ErrorCode := 3;
    end;
    Exit;
  end;
  pend := nil;
  np := 0;
  nf := 0;
  nb := 0;
  for i := 0 to High(e) do
  begin
    if FCancel then
      Break;
    if e[i].IsDir then
    begin
      if Excluded(e[i].Name) then
        Continue;
      child := N.AddDir(e[i].Name);
      child.MTime := e[i].MTime;
      InterlockedIncrement64(FDirs);
      if np = Length(pend) then
        SetLength(pend, np * 2 + 16);
      pend[np] := child;
      Inc(np);
    end
    else
    begin
      N.AddFile(e[i].Name, e[i].Size, e[i].Size, e[i].MTime, 0);
      Inc(nf);
      Inc(nb, e[i].Size);
    end;
  end;
  InterlockedExchangeAdd64(FFiles, nf);
  InterlockedExchangeAdd64(FBytes, nb);
  PushMany(pend, np);
end;

function TScanJob.Pop: TDirNode;
begin
  while True do
  begin
    FLock.Enter;
    try
      if FCancel then
        Exit(nil);
      if FQCount > 0 then
      begin
        Dec(FQCount);
        Result := FQueue[FQCount];
        FQueue[FQCount] := nil;
        Inc(FActive);
        Exit;
      end;
      if FActive = 0 then
      begin
        RTLEventSetEvent(FEvent);
        Exit(nil);
      end;
    finally
      FLock.Leave;
    end;
    RTLEventWaitFor(FEvent, 30);
  end;
end;

procedure TScanJob.PushMany(const Nodes: array of TDirNode; Count: Integer);
var
  i: Integer;
begin
  if Count = 0 then
    Exit;
  FLock.Enter;
  try
    if FQCount + Count > Length(FQueue) then
      SetLength(FQueue, (FQCount + Count) * 2);
    for i := 0 to Count - 1 do
    begin
      // giới hạn độ sâu: thư mục sâu hơn chỉ giữ tên, không đọc nội dung
      // (gốc ảo nhiều nguồn: mỗi nguồn ở cấp 1 = cấp 0 khi quét một thư mục → cộng thêm 1)
      if (FOpt.MaxDepth > 0) and (Nodes[i].Depth > FOpt.MaxDepth + Ord(FRoot.Virtual)) then
      begin
        Include(Nodes[i].Flags, dfPartial);
        Continue;
      end;
      FQueue[FQCount] := Nodes[i];
      Inc(FQCount);
    end;
  finally
    FLock.Leave;
  end;
  RTLEventSetEvent(FEvent);
end;

procedure TScanJob.FinishOne;
begin
  FLock.Enter;
  try
    Dec(FActive);
  finally
    FLock.Leave;
  end;
  RTLEventSetEvent(FEvent);
end;

procedure TScanJob.WorkerDone;
begin
  if InterlockedDecrement(FRunning) = 0 then
  begin
    // luồng cuối cùng tính tổng cả cây (không chặn giao diện)
    if FCancel then
      Include(FRoot.Flags, dfPartial);
    FRoot.Aggregate;
    FElapsed := GetTickCount64 - FStartTick;
    InterlockedExchange(FDone, 1);
  end;
end;

{$IFDEF WINDOWS}

type
  TFileFullDirInfo = record
    NextEntryOffset: DWORD;
    FileIndex: DWORD;
    CreationTime: Int64;
    LastAccessTime: Int64;
    LastWriteTime: Int64;
    ChangeTime: Int64;
    EndOfFile: Int64;
    AllocationSize: Int64;
    FileAttributes: DWORD;
    FileNameLength: DWORD;
    EaSize: DWORD;
    FileName: array[0..0] of WideChar;
  end;
  PFileFullDirInfo = ^TFileFullDirInfo;

  TWin32FindDataW2 = record
    dwFileAttributes: DWORD;
    ftCreationTime, ftLastAccessTime, ftLastWriteTime: Int64;
    nFileSizeHigh, nFileSizeLow: DWORD;
    dwReserved0, dwReserved1: DWORD;
    cFileName: array[0..MAX_PATH - 1] of WideChar;
    cAlternateFileName: array[0..13] of WideChar;
  end;

const
  FileFullDirectoryInfo = 14;
  FILE_LIST_DIRECTORY_ = $0001;
  FILE_ATTRIBUTE_REPARSE_POINT_ = $400;
  FindExInfoBasic = 1;
  FindExSearchNameMatch = 0;
  FIND_FIRST_EX_LARGE_FETCH = 2;

function XGetFileInfoByHandleEx(hFile: THandle; InfoClass: DWORD; lpFileInformation: Pointer;
  dwBufferSize: DWORD): BOOL; stdcall; external 'kernel32' name 'GetFileInformationByHandleEx';
function XFindFirstFileExW(lpFileName: PWideChar; fInfoLevelId: DWORD; lpFindFileData: Pointer;
  fSearchOp: DWORD; lpSearchFilter: Pointer; dwAdditionalFlags: DWORD): THandle; stdcall;
  external 'kernel32' name 'FindFirstFileExW';
function XFindNextFileW(hFindFile: THandle; lpFindFileData: Pointer): BOOL; stdcall;
  external 'kernel32' name 'FindNextFileW';

function FTToDate(FT: Int64; Offset: Double): TDateTime; inline;
begin
  if FT <= 0 then
    Result := 0
  else
  begin
    Result := FT / 864000000000.0 - 109205.0 + Offset;
    if (Result < 1) or (Result > 2958465) then // ngoài năm 1900–9999: dấu thời gian hỏng
      Result := 0;
  end;
end;

procedure TScanJob.ScanDir(N: TDirNode);
var
  h: THandle;
  buf: array[0..8191] of Int64; // 64 KB, căn 8 byte
  e: PFileFullDirInfo;
  p: PByte;
  ws: UnicodeString;
  name: string;
  err: DWORD;
  first: Boolean;
  child: TDirNode;
  pend: array of TDirNode;
  np: Integer;
  nf, nb: Int64;
begin
  FCurrent := N;
  h := CreateFileW(PWideChar(LongPath(N.FullPath)), FILE_LIST_DIRECTORY_,
    FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil, OPEN_EXISTING,
    FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h = INVALID_HANDLE_VALUE then
  begin
    err := GetLastError;
    N.ErrorCode := err;
    if err = ERROR_ACCESS_DENIED then
    begin
      Include(N.Flags, dfDenied);
      InterlockedIncrement64(FDenied);
    end
    else
      Include(N.Flags, dfError);
    Exit;
  end;
  pend := nil;
  np := 0;
  nf := 0;
  nb := 0;
  try
    first := True;
    while not FCancel do
    begin
      if not XGetFileInfoByHandleEx(h, FileFullDirectoryInfo, @buf[0], SizeOf(buf)) then
      begin
        err := GetLastError;
        if err = ERROR_NO_MORE_FILES then
          Break;
        if first and (err <> ERROR_ACCESS_DENIED) then
        begin
          // hệ thống file / máy chủ không hỗ trợ → dùng FindFirstFileEx
          CloseHandle(h);
          h := INVALID_HANDLE_VALUE;
          ScanDirFind(N);
          Exit;
        end;
        N.ErrorCode := err;
        if err = ERROR_ACCESS_DENIED then
        begin
          Include(N.Flags, dfDenied);
          InterlockedIncrement64(FDenied);
        end
        else
          Include(N.Flags, dfError);
        Break;
      end;
      first := False;
      p := @buf[0];
      repeat
        e := PFileFullDirInfo(p);
        SetString(ws, PWideChar(@e^.FileName[0]), e^.FileNameLength div 2);
        if (ws <> '.') and (ws <> '..') then
        begin
          name := UTF8Encode(ws);
          if (e^.FileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
          begin
            if not Excluded(name) then
            begin
              child := N.AddDir(name);
              child.MTime := FTToDate(e^.LastWriteTime, FUtcOffset);
              child.Attr := e^.FileAttributes;
              InterlockedIncrement64(FDirs);
              if (e^.FileAttributes and FILE_ATTRIBUTE_REPARSE_POINT_) <> 0 then
                Include(child.Flags, dfReparse)
              else
              begin
                if np = Length(pend) then
                  SetLength(pend, np * 2 + 16);
                pend[np] := child;
                Inc(np);
              end;
            end;
          end
          else
          begin
            N.AddFile(name, e^.EndOfFile, e^.AllocationSize,
              FTToDate(e^.LastWriteTime, FUtcOffset), e^.FileAttributes);
            Inc(nf);
            Inc(nb, e^.EndOfFile);
          end;
        end;
        if e^.NextEntryOffset = 0 then
          Break;
        Inc(p, e^.NextEntryOffset);
      until False;
    end;
  finally
    if h <> INVALID_HANDLE_VALUE then
      CloseHandle(h);
    InterlockedExchangeAdd64(FFiles, nf);
    InterlockedExchangeAdd64(FBytes, nb);
  end;
  PushMany(pend, np);
end;

function TScanJob.ScanDirFind(N: TDirNode): Boolean;
var
  h: THandle;
  fd: TWin32FindDataW2;
  name: string;
  ws: UnicodeString;
  child: TDirNode;
  pend: array of TDirNode;
  np: Integer;
  sz: Int64;
begin
  Result := False;
  ws := LongPath(N.FullPath);
  if (ws <> '') and (ws[Length(ws)] <> '\') then
    ws := ws + '\';
  ws := ws + '*';
  h := XFindFirstFileExW(PWideChar(ws), FindExInfoBasic, @fd, FindExSearchNameMatch, nil,
    FIND_FIRST_EX_LARGE_FETCH);
  if h = INVALID_HANDLE_VALUE then
  begin
    N.ErrorCode := GetLastError;
    if N.ErrorCode = ERROR_ACCESS_DENIED then
    begin
      Include(N.Flags, dfDenied);
      InterlockedIncrement64(FDenied);
    end
    else if N.ErrorCode <> ERROR_FILE_NOT_FOUND then
      Include(N.Flags, dfError);
    Exit;
  end;
  pend := nil;
  np := 0;
  try
    repeat
      ws := UnicodeString(PWideChar(@fd.cFileName[0]));
      if (ws = '.') or (ws = '..') then
        Continue;
      name := UTF8Encode(ws);
      if (fd.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
      begin
        if Excluded(name) then
          Continue;
        child := N.AddDir(name);
        child.MTime := FTToDate(fd.ftLastWriteTime, FUtcOffset);
        child.Attr := fd.dwFileAttributes;
        InterlockedIncrement64(FDirs);
        if (fd.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT_) <> 0 then
          Include(child.Flags, dfReparse)
        else
        begin
          if np = Length(pend) then
            SetLength(pend, np * 2 + 16);
          pend[np] := child;
          Inc(np);
        end;
      end
      else
      begin
        sz := (Int64(fd.nFileSizeHigh) shl 32) or fd.nFileSizeLow;
        N.AddFile(name, sz, sz, FTToDate(fd.ftLastWriteTime, FUtcOffset), fd.dwFileAttributes);
        InterlockedIncrement64(FFiles);
        InterlockedExchangeAdd64(FBytes, sz);
      end;
    until FCancel or not XFindNextFileW(h, @fd);
    Result := True;
  finally
    Windows.FindClose(h);
  end;
  PushMany(pend, np);
end;

{$ELSE}

procedure TScanJob.ScanDir(N: TDirNode);
var
  d: pDir;
  ent: pDirent;
  base, name, full: string;
  st: Stat;
  child: TDirNode;
  pend: array of TDirNode;
  np: Integer;
  nf, nb: Int64;
  pst: Stat;
  pdev: QWord;

  { hệ thống file ảo của nhân Linux (/proc có kcore 128 TB, /sys, /dev/pts, cgroup…) – không phải dữ liệu, bỏ qua }
  function PseudoFs(const Path: string): Boolean;
  var
    fs: TStatFs;
  begin
    Result := False;
    {$IFDEF LINUX}
    if fpStatFS(PChar(Path), @fs) = 0 then
      case LongWord(fs.fstype) of
        $9FA0,        // proc
        $62656572,    // sysfs
        $1CD1,        // devpts
        $27E0EB,      // cgroup
        $63677270,    // cgroup2
        $64626720,    // debugfs
        $74726163,    // tracefs
        $73636673,    // securityfs
        $6165676C,    // pstore
        $CAFE4A11,    // bpf
        $62656570,    // configfs
        $65735543,    // fusectl
        $42494E4D,    // binfmt_misc
        $19800202,    // mqueue
        $958458F6,    // hugetlbfs
        $67596969,    // rpc_pipefs
        $1373:        // devfs
          Result := True;
      end;
    {$ENDIF}
  end;

begin
  FCurrent := N;
  base := IncludeTrailingPathDelimiter(N.FullPath);
  pdev := 0;
  if fpStat(PChar(N.FullPath), pst) = 0 then
    pdev := pst.st_dev;
  d := fpOpenDir(PChar(N.FullPath));
  if d = nil then
  begin
    N.ErrorCode := fpGetErrno;
    if (N.ErrorCode = ESysEACCES) or (N.ErrorCode = ESysEPERM) then
    begin
      Include(N.Flags, dfDenied);
      InterlockedIncrement64(FDenied);
    end
    else
      Include(N.Flags, dfError);
    Exit;
  end;
  pend := nil;
  np := 0;
  nf := 0;
  nb := 0;
  try
    repeat
      ent := fpReadDir(d^);
      if ent = nil then
        Break;
      name := StrPas(PChar(@ent^.d_name[0]));
      if (name = '.') or (name = '..') then
        Continue;
      full := base + name;
      if fpLStat(PChar(full), st) <> 0 then
        Continue;
      if fpS_ISDIR(st.st_mode) then
      begin
        if Excluded(name) then
          Continue;
        // điểm gắn kết (khác thiết bị với thư mục cha) là hệ thống file ảo → bỏ qua
        if (pdev <> 0) and (QWord(st.st_dev) <> pdev) and PseudoFs(full) then
          Continue;
        child := N.AddDir(name);
        child.MTime := UnixToDateTime(st.st_mtime) + FUtcOffset;
        InterlockedIncrement64(FDirs);
        if np = Length(pend) then
          SetLength(pend, np * 2 + 16);
        pend[np] := child;
        Inc(np);
      end
      else if not fpS_ISREG(st.st_mode) then
        Continue   // liên kết tượng trưng, socket, FIFO, thiết bị – không phải file dữ liệu
      else
      begin
        N.AddFile(name, st.st_size, Int64(st.st_blocks) * 512,
          UnixToDateTime(st.st_mtime) + FUtcOffset, 0);
        Inc(nf);
        Inc(nb, st.st_size);
      end;
    until FCancel;
  finally
    fpCloseDir(d^);
    InterlockedExchangeAdd64(FFiles, nf);
    InterlockedExchangeAdd64(FBytes, nb);
  end;
  PushMany(pend, np);
end;

{$ENDIF}

end.
