{ tFolderAudit – TrungLap: xử lý bản thừa (bậc 2–5). Bậc 1 = chỉ báo cáo (tfa_dupreport) là mặc định.
    2 Cách ly   – dời vào thư mục cách ly, giữ cấu trúc thư mục, có nhật ký để HOÀN TÁC
    3 Thùng rác – chỉ ổ trên máy (ổ mạng không có Thùng rác)
    4 Hard link – thay bản thừa bằng liên kết cứng tới bản giữ lại (cùng ổ NTFS) – KHÔNG khuyên dùng cho tài liệu
    5 Xoá hẳn   – không khôi phục được
  An toàn: ngay trước khi xử lý băm lại bản giữ lại + từng bản thừa (file đã đổi → bỏ qua), không đụng file hệ thống,
  thư mục Windows / Program Files, không vượt quyền (lỗi quyền → ghi "bỏ qua"). Mọi thao tác ghi nhật ký
  <thư mục cấu hình>\dup-log\*.csv. Chạy ở luồng giao diện (cập nhật mô hình cây sau khi xử lý). }
unit tfa_dupact;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_dup;

const
  DA_QUAR = 2;
  DA_RECYCLE = 3;
  DA_LINK = 4;
  DA_DELETE = 5;

type
  TDupActStats = record
    Done, Skipped, Groups: Integer;
    Freed: Int64;
    LogFile: string;
    QuarDir: string;      // thư mục cách ly của lần này
  end;

  TDupActProgress = procedure(Done, Total: Integer; const Path: string) of object;

function DupActionName(A: Integer): string;
function DupDefaultQuarDir(const Root: string): string;
function DupProtectedPath(const Path: string): Boolean;
{ số bản thừa đang được chọn + tổng dung lượng }
function DupCountMarked(R: TDupResult; out Bytes: Int64): Integer;
function RunDupAction(R: TDupResult; Action: Integer; const QuarBase: string; OwnerWnd: THandle;
  Progress: TDupActProgress; Cancel: PBoolean): TDupActStats;
{ hoàn tác một lần cách ly theo nhật ký trong thư mục cách ly }
type
  { kiểm tra đường dẫn được phép (MCP: trong thư mục gốc cho phép) – nil = không giới hạn }
  TDupPathCheck = function(const P: string): Boolean;

function UndoQuarantine(const LogFile: string; Errors: TStrings; out Restored: Integer;
  PathOk: TDupPathCheck = nil): Boolean;
function DupLogDir: string;
{ dời / xoá một file (đường dẫn dài Windows) – dùng chung với Sao chép hàng loạt }
function MoveOne(const Src, Dst: string; out Err: string): Boolean;
function DeleteOne(const Path: string; out Err: string): Boolean;
{ chuyển một file vào Thùng rác (chỉ ổ trên máy) }
function RecycleOne(const Path: string; OwnerWnd: THandle; out Err: string): Boolean;

const
  QUAR_LOG = '_tFolderAudit-cach-ly.csv';

implementation

uses
  StrUtils, tfa_fmt, tfa_i18n, tfa_sys, tfa_profiles
  {$IFDEF WINDOWS}, Windows{$ENDIF}
  {$IFDEF UNIX}, BaseUnix{$ENDIF};

{$IFDEF WINDOWS}
function CreateHardLinkW_(lpFileName, lpExistingFileName: PWideChar; lpSecurityAttributes: Pointer): BOOL; stdcall;
  external 'kernel32' name 'CreateHardLinkW';
{$ENDIF}

function DupActionName(A: Integer): string;
begin
  case A of
    DA_QUAR: Result := _('Dời vào thư mục cách ly');
    DA_RECYCLE: Result := _('Chuyển vào Thùng rác');
    DA_LINK: Result := _('Thay bằng hard link');
    DA_DELETE: Result := _('Xoá vĩnh viễn');
  else
    Result := _('Chỉ báo cáo');
  end;
end;

function DupLogDir: string;
begin
  Result := ConfigDir + 'dup-log' + PathDelim;
end;

function DupDefaultQuarDir(const Root: string): string;
begin
  Result := IncludeTrailingPathDelimiter(PathRoot(Root)) + 'tFolderAudit-CachLy';
end;

function DupProtectedPath(const Path: string): Boolean;
var
  p: string;
  i: Integer;
begin
  p := LowerCase(StringReplace(Path, '/', '\', [rfReplaceAll]));
  // chuẩn hoá để không lọt: \\?\C:\… · \\?\UNC\máy\C$\… · \\máy\C$\… → C:\…
  if Copy(p, 1, 8) = '\\?\unc\' then
    p := '\\' + Copy(p, 9, MaxInt)
  else if Copy(p, 1, 4) = '\\?\' then
    p := Copy(p, 5, MaxInt);
  if Copy(p, 1, 2) = '\\' then
  begin
    i := PosEx('\', p, 3);
    if (i > 0) and (Length(p) >= i + 3) and (p[i + 1] in ['a'..'z']) and (p[i + 2] = '$') and (p[i + 3] = '\') then
      p := p[i + 1] + ':' + Copy(p, i + 3, MaxInt);
  end;
  Result := (Pos(':\windows\', p) = 2) or (Pos(':\program files', p) = 2) or (Pos(':\programdata\microsoft\', p) = 2) or
    (Pos('\$recycle.bin\', p) > 0) or (Pos('\system volume information\', p) > 0) or
    (ExtractFileName(p) = 'pagefile.sys') or (ExtractFileName(p) = 'hiberfil.sys') or (ExtractFileName(p) = 'swapfile.sys');
end;

function DupCountMarked(R: TDupResult; out Bytes: Int64): Integer;
var
  g, i: Integer;
begin
  Result := 0;
  Bytes := 0;
  if R = nil then
    Exit;
  for g := 0 to High(R.Groups) do
    for i := 0 to High(R.Groups[g].Files) do
      with R.Groups[g].Files[i] do
        if Mark and not Keep and (Status = DS_NONE) then
        begin
          Inc(Result);
          Inc(Bytes, Size);
        end;
end;

function VolOf(const Ident: string): string;
begin
  Result := Copy(Ident, 1, Pos(':', Ident));
end;

function RelUnder(const Root, Path: string): string;
var
  r: string;
begin
  r := IncludeTrailingPathDelimiter(Root);
  if SameText(Copy(Path, 1, Length(r)), r) then
    Result := Copy(Path, Length(r) + 1, MaxInt)
  else
  begin
    // ngoài gốc: bỏ phần ổ / máy chủ
    Result := Path;
    if (Length(Result) > 2) and (Result[2] = ':') then
      Result := Copy(Result, 4, MaxInt)
    else
      while (Result <> '') and (Result[1] in ['\', '/']) do
        Delete(Result, 1, 1);
  end;
end;

function MoveOne(const Src, Dst: string; out Err: string): Boolean;
begin
  Err := '';
  ForceDirectories(ExtractFileDir(Dst));
  {$IFDEF WINDOWS}
  Result := MoveFileExW(PWideChar(LongPath(Src)), PWideChar(LongPath(Dst)), MOVEFILE_COPY_ALLOWED or $8 {MOVEFILE_WRITE_THROUGH});
  if not Result then
    Err := SysErrorMessage(GetLastError);
  {$ELSE}
  Result := RenameFile(Src, Dst);
  if not Result then
    Err := SysErrorMessage(GetLastOSError);
  {$ENDIF}
end;

function DeleteOne(const Path: string; out Err: string): Boolean;
begin
  Err := '';
  {$IFDEF WINDOWS}
  Result := DeleteFileW(PWideChar(LongPath(Path)));
  if not Result then
    Err := SysErrorMessage(GetLastError);
  {$ELSE}
  Result := DeleteFile(Path);
  if not Result then
    Err := SysErrorMessage(GetLastOSError);
  {$ENDIF}
end;

function LinkOne(const Path, Keep: string; out Err: string): Boolean;
var
  tmp, e2: string;
begin
  Err := '';
  tmp := Path + '.tfa-tmp';
  if not MoveOne(Path, tmp, Err) then
    Exit(False);
  {$IFDEF WINDOWS}
  Result := CreateHardLinkW_(PWideChar(LongPath(Path)), PWideChar(LongPath(Keep)), nil);
  if not Result then
    Err := SysErrorMessage(GetLastError);
  {$ELSE}
  Result := fpLink(Keep, Path) = 0;
  if not Result then
    Err := SysErrorMessage(GetLastOSError);
  {$ENDIF}
  if Result then
    DeleteOne(tmp, e2)
  else
    MoveOne(tmp, Path, e2);   // trả lại như cũ
end;

function RecycleOne(const Path: string; OwnerWnd: THandle; out Err: string): Boolean;
var
  l: TStringList;
begin
  Err := '';
  l := TStringList.Create;
  try
    l.Add(Path);
    Result := DeletePaths(l, True, OwnerWnd) and not PathExists(Path);
    if not Result then
      Err := _('Windows không chuyển được vào Thùng rác');
  finally
    l.Free;
  end;
end;

{ file còn nguyên như lúc quét (cùng cỡ, ngày sửa lệch ≤ 2 giây) }
function SameOnDisk(const Path: string; Size: Int64; MTime: TDateTime): Boolean;
var
  sr: TSearchRec;
begin
  Result := False;
  if FindFirst(Path, faAnyFile, sr) = 0 then
  try
    Result := (sr.Size = Size) and (Abs(FileDateToDateTime(sr.Time) - MTime) <= 2 / 86400);
  finally
    SysUtils.FindClose(sr);
  end;
end;

function RunDupAction(R: TDupResult; Action: Integer; const QuarBase: string; OwnerWnd: THandle;
  Progress: TDupActProgress; Cancel: PBoolean): TDupActStats;
var
  g, i, k, total, doneN: Integer;
  lg: TStringList;
  stamp, keepPath, keepIdent, ident, err, dst, actKey: string;
  hv: QWord;
  ok, byName: Boolean;
  f: ^TDupFile;

  procedure AddLog(const Path: string; Size: Int64; const Dest, Res: string);
  begin
    lg.Add(CsvField(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ';') + ';' + actKey + ';' + CsvField(Path, ';') + ';' +
      IntToStr(Size) + ';' + HashHex(R.Groups[g].Hash) + ';' + CsvField(keepPath, ';') + ';' + CsvField(Dest, ';') + ';' +
      CsvField(Res, ';'));
  end;

  procedure Skip(var F: TDupFile; const Why: string);
  begin
    F.Status := DS_ERROR;
    F.Note := Why;
    F.Mark := False;
    Inc(Result.Skipped);
    AddLog(F.Path, F.Size, '', _('BỎ QUA: ') + Why);
  end;

begin
  Result := Default(TDupActStats);
  case Action of
    DA_QUAR: actKey := 'quarantine';
    DA_RECYCLE: actKey := 'recycle';
    DA_LINK: actKey := 'hardlink';
    DA_DELETE: actKey := 'delete';
  else
    Exit;
  end;
  stamp := FormatDateTime('yyyymmdd-hhnnss', Now);
  if Action = DA_QUAR then
    Result.QuarDir := IncludeTrailingPathDelimiter(QuarBase) + stamp + PathDelim;
  lg := TStringList.Create;
  try
  try
    lg.Add(#$EF#$BB#$BF + 'time;action;path;size;xxh64;keep;dest;result');
    total := DupCountMarked(R, Result.Freed);
    Result.Freed := 0;
    doneN := 0;
    for g := 0 to High(R.Groups) do
    begin
      if (Cancel <> nil) and Cancel^ then
        Break;
      // nhóm có bản cần xử lý?
      k := -1;
      keepPath := '';
      for i := 0 to High(R.Groups[g].Files) do
        with R.Groups[g].Files[i] do
          if Keep then
            keepPath := Path
          else if Mark and (Status = DS_NONE) then
            k := i;
      if k < 0 then
        Continue;
      Inc(Result.Groups);
      // 1. bản giữ lại phải còn nguyên (cùng nội dung) – nhóm theo tên: chỉ cần còn trên đĩa
      byName := R.Groups[g].Kind <> DM_CONTENT;
      if byName then
      begin
        ok := (keepPath <> '') and FileExists(keepPath);
        keepIdent := '';
      end
      else
        ok := (keepPath <> '') and HashWholeFile(keepPath, hv, keepIdent, Cancel) and (hv = R.Groups[g].Hash);
      for i := 0 to High(R.Groups[g].Files) do
      begin
        f := @R.Groups[g].Files[i];
        if f^.Keep or not f^.Mark or (f^.Status <> DS_NONE) then
          Continue;
        if (Cancel <> nil) and Cancel^ then
          Break;
        Inc(doneN);
        if Assigned(Progress) then
          Progress(doneN, total, f^.Path);
        if not ok then
        begin
          Skip(f^, _('bản giữ lại đã thay đổi / không đọc được – không xử lý nhóm này'));
          Continue;
        end;
        if DupProtectedPath(f^.Path) or ((f^.Attr and FILE_ATTRIBUTE_SYSTEM_) <> 0) then
        begin
          Skip(f^, _('file hệ thống / thư mục Windows – không xử lý'));
          Continue;
        end;
        // nhóm theo tên KHÔNG chắc trùng nội dung: chỉ cho Cách ly / Thùng rác (lấy lại được), kiểm tra cỡ + ngày sửa
        if byName then
        begin
          if (Action = DA_LINK) or (Action = DA_DELETE) then
          begin
            Skip(f^, _('nhóm theo tên không chắc cùng nội dung – chỉ Cách ly hoặc Thùng rác'));
            Continue;
          end;
          if not SameOnDisk(f^.Path, f^.Size, f^.MTime) then
          begin
            Skip(f^, _('file đã thay đổi / không còn từ lúc tìm'));
            Continue;
          end;
          ident := '';
        end
        // 2. bản thừa vẫn đúng nội dung đã tìm thấy
        else if not HashWholeFile(f^.Path, hv, ident, Cancel) then
        begin
          Skip(f^, _('không đọc được (đã xoá, đang khoá hoặc không có quyền)'));
          Continue;
        end;
        if not byName and (hv <> R.Groups[g].Hash) then
        begin
          Skip(f^, _('nội dung đã thay đổi từ lúc tìm'));
          Continue;
        end;
        if (ident <> '') and (ident = keepIdent) then
        begin
          Skip(f^, _('đã là hard link của bản giữ lại'));
          Continue;
        end;
        err := '';
        dst := '';
        case Action of
          DA_QUAR:
            begin
              dst := Result.QuarDir + RelUnder(R.Root, f^.Path);
              ok := MoveOne(f^.Path, dst, err);
              if ok then
                f^.Status := DS_QUAR;
            end;
          DA_RECYCLE:
            if IsNetworkPath(f^.Path) then
              err := _('ổ mạng không có Thùng rác – dùng Cách ly')
            else
            begin
              ok := RecycleOne(f^.Path, OwnerWnd, err);
              if ok then
                f^.Status := DS_RECYCLE;
            end;
          DA_LINK:
            if VolOf(ident) <> VolOf(keepIdent) then
              err := _('khác ổ đĩa với bản giữ lại – hard link chỉ làm được trên cùng ổ')
            else
            begin
              ok := LinkOne(f^.Path, keepPath, err);
              if ok then
                f^.Status := DS_LINK;
            end;
          DA_DELETE:
            begin
              ok := DeleteOne(f^.Path, err);
              if ok then
                f^.Status := DS_DELETE;
            end;
        end;
        if (err <> '') or (f^.Status = DS_NONE) then
        begin
          if err = '' then
            err := _('không thực hiện được');
          Skip(f^, err);
          ok := True;   // nhóm vẫn hợp lệ cho các bản khác
          Continue;
        end;
        ok := True;
        f^.Mark := False;
        f^.Note := dst;
        Inc(Result.Done);
        Inc(Result.Freed, f^.Size);
        AddLog(f^.Path, f^.Size, dst, 'OK');
        // ghi nhật ký cách ly định kỳ – dừng giữa chừng / mất điện vẫn hoàn tác được phần đã dời
        if (Action = DA_QUAR) and (Result.Done mod 100 = 0) then
          try
            lg.SaveToFile(Result.QuarDir + QUAR_LOG);
          except
          end;
        // cập nhật mô hình cây (file không còn ở chỗ cũ)
        if (f^.Status in [DS_QUAR, DS_RECYCLE, DS_DELETE]) and (f^.Dir <> nil) then
          f^.Dir.MarkFileDeleted(f^.Idx);
      end;
    end;
    // nhật ký
    try
      ForceDirectories(DupLogDir);
      Result.LogFile := DupLogDir + stamp + '_' + actKey + '.csv';
      lg.SaveToFile(Result.LogFile);
      if (Action = DA_QUAR) and (Result.Done > 0) then
        lg.SaveToFile(Result.QuarDir + QUAR_LOG);
    except
      on E: Exception do
        Result.LogFile := '';
    end;
  except
    // lỗi giữa chừng: vẫn lưu nhật ký cách ly cho phần đã dời rồi báo lỗi tiếp
    if (Action = DA_QUAR) and (Result.Done > 0) then
      try
        lg.SaveToFile(Result.QuarDir + QUAR_LOG);
      except
      end;
    raise;
  end;
  finally
    lg.Free;
  end;
end;

function SplitCsv(const S: string): TStringArray;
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

function UndoQuarantine(const LogFile: string; Errors: TStrings; out Restored: Integer;
  PathOk: TDupPathCheck): Boolean;
var
  sl, outLog: TStringList;
  i: Integer;
  f: TStringArray;
  err: string;
begin
  Restored := 0;
  Result := False;
  if not FileExists(LogFile) then
    Exit;
  sl := TStringList.Create;
  outLog := TStringList.Create;
  try
    sl.LoadFromFile(LogFile);
    outLog.Add(#$EF#$BB#$BF + 'time;action;path;size;xxh64;keep;dest;result');
    for i := 1 to sl.Count - 1 do
    begin
      f := SplitCsv(sl[i]);
      if (Length(f) < 8) or (f[1] <> 'quarantine') or (f[7] <> 'OK') or (f[6] = '') then
        Continue;
      // nhật ký đã là nhật ký tin cậy (dup-log): chỉ cần chỗ trả về nằm trong phạm vi cho phép
      if Assigned(PathOk) and not PathOk(f[2]) then
      begin
        Errors.Add(f[2] + ' – ' + _('nằm ngoài phạm vi cho phép, bỏ qua'));
        Continue;
      end;
      if PathExists(f[2]) then
      begin
        Errors.Add(f[2] + ' – ' + _('đã có file khác ở vị trí cũ, không ghi đè'));
        Continue;
      end;
      if not PathExists(f[6]) then
      begin
        Errors.Add(f[6] + ' – ' + _('không còn trong thư mục cách ly'));
        Continue;
      end;
      if MoveOne(f[6], f[2], err) then
      begin
        Inc(Restored);
        outLog.Add(CsvField(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ';') + ';restore;' + CsvField(f[2], ';') + ';' +
          f[3] + ';' + f[4] + ';;' + CsvField(f[6], ';') + ';OK');
      end
      else
        Errors.Add(f[2] + ' – ' + err);
    end;
    try
      ForceDirectories(DupLogDir);
      outLog.SaveToFile(DupLogDir + FormatDateTime('yyyymmdd-hhnnss', Now) + '_restore.csv');
    except
    end;
    Result := True;
  finally
    outLog.Free;
    sl.Free;
  end;
end;

end.
