{ tFolderAudit – Chuyển máy chủ file (File server migration): lõi các bước. Không LCL.
  1 Kiểm tra trước (pre-migration assessment): số file / dung lượng nguồn, chỗ trống đích, đường dẫn quá dài, tên lỗi, file liên kết,
    thư mục không đọc được, chia sẻ đang trỏ vào nguồn.
  2 Sao lưu quyền (tfa_permfix.PermBackup – dùng để khôi phục quyền ở đích nếu cần).
  3 Chép / 4 Chép bù (delta sync): Windows robocopy /E /COPY:DATSOU /DCOPY:DAT (giữ quyền, chủ sở hữu, thời gian), /MT, nhật ký;
    Linux rsync -aAXH. Lần sau chỉ chép phần thay đổi.
  5 Xác minh: so số file, dung lượng, thiếu / thừa / khác cỡ giữa nguồn và đích; so quyền đích với bản sao lưu quyền (PermDiff).
  6 Chuyển chia sẻ (cutover): lệnh tạo lại chia sẻ ở đích (New-SmbShare) – IT tự chạy, kèm lưu ý DFS / ánh xạ ổ.
  7 Biên bản: HTML in được. }
unit tfa_migrate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMigStep = (msCheck, msPermBackup, msCopy, msDelta, msVerify, msCutover, msReport);

  TMigItem = record
    Level: Integer;       // 0 ổn · 1 lưu ý · 2 chặn
    Text: string;
  end;
  TMigItemArray = array of TMigItem;

  TMigState = record
    Src, Dst: string;
    Done: array[TMigStep] of TDateTime;
    Result: array[TMigStep] of string;   // tóm tắt từng bước
    SrcFiles, DstFiles: Int64;
    SrcBytes, DstBytes: Int64;
    Missing, Extra, SizeDiff, PermDiffs: Integer;
    PermFile, LogFile: string;
    Checks: TMigItemArray;
    Diffs: TStringList;   // dòng khác biệt (tối đa 2000)
  end;

function MigStepName(S: TMigStep): string;
function MigPrecheck(var M: TMigState; Log: TStrings): Boolean;
function MigPermBackup(var M: TMigState; out Err: string): Boolean;
{ chép (Delta = lần chép bù); Line nhận từng dòng nhật ký công cụ chép; Cancel để dừng }
function MigCopy(var M: TMigState; Delta: Boolean; Line: TStrings; Cancel: PBoolean; out Err: string): Boolean;
function MigVerify(var M: TMigState; Cancel: PBoolean): Boolean;
{ lệnh tạo lại chia sẻ ở đích (PowerShell) cho các chia sẻ đang trỏ vào nguồn }
function MigCutoverScript(const M: TMigState): string;
function MigReportHtml(const M: TMigState; const FileName: string): Boolean;
function MigStateFile: string;
procedure MigSave(const M: TMigState);
function MigLoad(out M: TMigState): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, Math, Process, IniFiles, tfa_i18n, tfa_fmt, tfa_profiles, tfa_permfix, tfa_brand, tfa_vol, tfa_sys;

function MigStepName(S: TMigStep): string;
begin
  case S of
    msCheck: Result := _('Kiểm tra trước');
    msPermBackup: Result := _('Sao lưu quyền');
    msCopy: Result := _('Chép');
    msDelta: Result := _('Chép bù');
    msVerify: Result := _('Xác minh');
    msCutover: Result := _('Chuyển chia sẻ');
  else
    Result := _('Biên bản');
  end;
end;

function MigStateFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'migration.ini';
end;

procedure MigSave(const M: TMigState);
var
  ini: TIniFile;
  s: TMigStep;
begin
  ForceDirectories(ExtractFileDir(MigStateFile));
  ini := TIniFile.Create(MigStateFile);
  try
    ini.WriteString('m', 'src', M.Src);
    ini.WriteString('m', 'dst', M.Dst);
    ini.WriteString('m', 'perm', M.PermFile);
    ini.WriteString('m', 'log', M.LogFile);
    for s in TMigStep do
    begin
      ini.WriteFloat('done', IntToStr(Ord(s)), M.Done[s]);
      ini.WriteString('result', IntToStr(Ord(s)), M.Result[s]);
    end;
  finally
    ini.Free;
  end;
end;

function MigLoad(out M: TMigState): Boolean;
var
  ini: TIniFile;
  s: TMigStep;
begin
  M := Default(TMigState);
  Result := FileExists(MigStateFile);
  if not Result then
    Exit;
  ini := TIniFile.Create(MigStateFile);
  try
    M.Src := ini.ReadString('m', 'src', '');
    M.Dst := ini.ReadString('m', 'dst', '');
    M.PermFile := ini.ReadString('m', 'perm', '');
    M.LogFile := ini.ReadString('m', 'log', '');
    for s in TMigStep do
    begin
      M.Done[s] := ini.ReadFloat('done', IntToStr(Ord(s)), 0);
      M.Result[s] := ini.ReadString('result', IntToStr(Ord(s)), '');
    end;
  finally
    ini.Free;
  end;
end;

procedure AddCheck(var M: TMigState; L: Integer; const T: string);
begin
  SetLength(M.Checks, Length(M.Checks) + 1);
  M.Checks[High(M.Checks)].Level := L;
  M.Checks[High(M.Checks)].Text := T;
end;

const
  BAD_NAMES: array[0..21] of string = ('CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8',
    'COM9', 'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9');

function MigPrecheck(var M: TMigState; Log: TStrings): Boolean;
var
  files, bytes, longp, badn, denied, links: Int64;
  free, total: Int64;
  v: TVolResult;
  sh: TShareInfo;
  ex, i: Integer;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
    p, b: string;
  begin
    if Depth > 64 then
      Exit;
    if SysUtils.FindFirst(D + '*', faAnyFile, sr) <> 0 then
    begin
      Inc(denied);
      Exit;
    end;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        p := D + sr.Name;
        if Length(UnicodeString(p)) - Length(UnicodeString(M.Src)) + Length(UnicodeString(M.Dst)) > 255 then
          Inc(longp);
        b := UpperCase(ChangeFileExt(sr.Name, ''));
        if AnsiMatchStr(b, BAD_NAMES) or (RightStr(sr.Name, 1) = ' ') or (RightStr(sr.Name, 1) = '.') then
          Inc(badn);
        if ((sr.Attr and faSymLink) <> 0) and ((sr.Attr and faDirectory) <> 0) then
        begin
          Inc(links);
          Continue;
        end;
        if (sr.Attr and faDirectory) <> 0 then
          Walk(p + PathDelim, Depth + 1)
        else
        begin
          Inc(files);
          Inc(bytes, sr.Size);
        end;
      until SysUtils.FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  M.Checks := nil;
  files := 0; bytes := 0; longp := 0; badn := 0; denied := 0; links := 0;
  M.Src := NormDir(M.Src);
  M.Dst := NormDir(M.Dst);
  if not DirectoryExists(M.Src) then
  begin
    AddCheck(M, 2, Format(_('Không thấy thư mục nguồn %s'), [M.Src]));
    Exit(False);
  end;
  if M.Dst = '' then
  begin
    AddCheck(M, 2, _('Chưa chọn thư mục đích'));
    Exit(False);
  end;
  if AnsiStartsText(IncludeTrailingPathDelimiter(M.Src), IncludeTrailingPathDelimiter(M.Dst)) then
  begin
    AddCheck(M, 2, _('Thư mục đích nằm bên trong thư mục nguồn'));
    Exit(False);
  end;
  if not DirectoryExists(M.Dst) and not ForceDirectories(M.Dst) then
  begin
    AddCheck(M, 2, Format(_('Không tạo được thư mục đích %s'), [M.Dst]));
    Exit(False);
  end;
  if Log <> nil then
    Log.Add(_('Đang đếm file nguồn…'));
  Walk(IncludeTrailingPathDelimiter(M.Src), 0);
  M.SrcFiles := files;
  M.SrcBytes := bytes;
  AddCheck(M, 0, Format(_('Nguồn: %s file, %s'), [FmtInt(files), FmtSize(bytes)]));
  total := 0;
  {$IFDEF WINDOWS}
  if not GetDiskFreeSpaceExW(PWideChar(UnicodeString(IncludeTrailingPathDelimiter(M.Dst))), free, total, nil) then
    free := -1;
  {$ELSE}
  free := -1;
  {$ENDIF}
  if free >= 0 then
  begin
    if free < bytes then
      AddCheck(M, 2, Format(_('Đích chỉ còn trống %s – cần ít nhất %s'), [FmtSize(free), FmtSize(bytes)]))
    else if free < bytes * 1.1 then
      AddCheck(M, 1, Format(_('Đích còn trống %s – sát với dung lượng cần chép (%s)'), [FmtSize(free), FmtSize(bytes)]))
    else
      AddCheck(M, 0, Format(_('Đích còn trống %s – đủ chỗ'), [FmtSize(free)]));
  end;
  if longp > 0 then
    AddCheck(M, 1, Format(_('%s mục có đường dẫn ở đích dài hơn 255 ký tự – robocopy chép được, nhưng nhiều ứng dụng mở không được; nên đặt thư mục đích ngắn'), [FmtInt(longp)]));
  if badn > 0 then
    AddCheck(M, 1, Format(_('%s tên file / thư mục không hợp lệ trên Windows (CON, NUL…, kết thúc bằng dấu cách / dấu chấm)'), [FmtInt(badn)]));
  if links > 0 then
    AddCheck(M, 1, Format(_('%s liên kết (junction / symlink) – không chép theo, cần tạo lại ở đích nếu dùng'), [FmtInt(links)]));
  if denied > 0 then
    AddCheck(M, 1, Format(_('%s thư mục không đọc được bằng tài khoản này – chạy bằng tài khoản quản trị (robocopy /B)'), [FmtInt(denied)]));
  // chia sẻ đang trỏ vào nguồn
  try
    v := CheckVolumes(M.Src);
    try
      ex := 0;
      for sh in v.Shares do
        if not sh.Special and (sh.Covers or AnsiStartsText(IncludeTrailingPathDelimiter(M.Src), IncludeTrailingPathDelimiter(sh.Path))) then
          Inc(ex);
      if ex > 0 then
        AddCheck(M, 0, Format(_('%d chia sẻ đang trỏ vào nguồn – bước Chuyển chia sẻ tạo lệnh dựng lại ở đích'), [ex]));
      if v.OpenOk and (Length(v.OpenFiles) > 0) then
        AddCheck(M, 1, Format(_('%d file đang được mở qua mạng – chép bù lần cuối ngoài giờ làm việc'), [Length(v.OpenFiles)]));
    finally
      v.Free;
    end;
  except
  end;
  M.Done[msCheck] := Now;
  ex := 0;
  for i := 0 to High(M.Checks) do
    if M.Checks[i].Level = 2 then
      Inc(ex);
  M.Result[msCheck] := Format(_('%s file, %s · %d lưu ý · %d chặn'), [FmtInt(M.SrcFiles), FmtSize(M.SrcBytes),
    Length(M.Checks) - ex - 1, ex]);
  Result := ex = 0;
end;

function MigPermBackup(var M: TMigState; out Err: string): Boolean;
var
  n: Integer;
begin
  M.PermFile := PermBackupDir + 'migration_' + FormatDateTime('yyyymmdd-hhnnss', Now) + '_' +
    SafeFileName(ExtractFileName(M.Src)) + '.tfaacl';
  Result := PermBackup(M.Src, M.PermFile, False, False, n, Err);
  if Result then
  begin
    M.Done[msPermBackup] := Now;
    M.Result[msPermBackup] := Format(_('%d thư mục · %s'), [n, M.PermFile]);
  end;
end;

function MigCopy(var M: TMigState; Delta: Boolean; Line: TStrings; Cancel: PBoolean; out Err: string): Boolean;
var
  p: TProcess;
  buf: array[0..4095] of Byte;
  n: Integer;
  part, s: string;
  code: Integer;
  st: TMigStep;
begin
  Result := False;
  Err := '';
  if Delta then st := msDelta else st := msCopy;
  ForceDirectories(IncludeTrailingPathDelimiter(ConfigDir) + 'migration');
  M.LogFile := IncludeTrailingPathDelimiter(ConfigDir) + 'migration' + PathDelim + FormatDateTime('yyyymmdd-hhnnss', Now) +
    IfThen(Delta, '_delta', '_copy') + '.log';
  p := TProcess.Create(nil);
  try
    {$IFDEF WINDOWS}
    p.Executable := 'robocopy.exe';
    p.Parameters.Add(M.Src);
    p.Parameters.Add(M.Dst);
    p.Parameters.Add('/E');
    // quyền quản trị: chép cả thuộc tính kiểm toán (U) và chế độ sao lưu (/B – đọc được cả thư mục bị chặn quyền)
    if IsElevated then
      p.Parameters.Add('/COPY:DATSOU')
    else
      p.Parameters.Add('/COPY:DATSO');
    p.Parameters.Add('/DCOPY:DAT');
    p.Parameters.Add('/R:1');
    p.Parameters.Add('/W:1');
    p.Parameters.Add('/MT:16');
    p.Parameters.Add('/XJ');
    if IsElevated then
      p.Parameters.Add('/B');
    p.Parameters.Add('/NP');
    p.Parameters.Add('/NDL');
    p.Parameters.Add('/TEE');
    p.Parameters.Add('/UNILOG+:' + M.LogFile);
    {$ELSE}
    p.Executable := 'rsync';
    p.Parameters.Add('-aAXH');
    p.Parameters.Add('--info=stats1');
    p.Parameters.Add('--log-file=' + M.LogFile);
    p.Parameters.Add(IncludeTrailingPathDelimiter(M.Src));
    p.Parameters.Add(IncludeTrailingPathDelimiter(M.Dst));
    {$ENDIF}
    p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    try
      p.Execute;
    except
      on E: Exception do
      begin
        Err := Format(_('Không chạy được %s: %s'), [p.Executable, E.Message]);
        Exit;
      end;
    end;
    part := '';
    while p.Running or (p.Output.NumBytesAvailable > 0) do
    begin
      if (Cancel <> nil) and Cancel^ then
      begin
        p.Terminate(1);
        Err := _('Đã dừng');
        Exit;
      end;
      if p.Output.NumBytesAvailable > 0 then
      begin
        n := p.Output.Read(buf, SizeOf(buf));
        SetString(s, PChar(@buf[0]), n);
        part := part + s;
        while Pos(#10, part) > 0 do
        begin
          s := TrimRight(Copy(part, 1, Pos(#10, part) - 1));
          Delete(part, 1, Pos(#10, part));
          if (Line <> nil) and (Trim(s) <> '') then
            Line.Add(s);
        end;
      end
      else
        Sleep(50);
    end;
    code := p.ExitStatus;
  finally
    p.Free;
  end;
  {$IFDEF WINDOWS}
  // robocopy: 0–7 thành công (1 có chép, 2 thừa ở đích, 4 khác…), ≥ 8 có lỗi
  Result := code < 8;
  {$ELSE}
  Result := code = 0;
  {$ENDIF}
  if not Result then
    Err := Format(_('Công cụ chép trả mã %d – xem nhật ký %s'), [code, M.LogFile]);
  M.Done[st] := Now;
  M.Result[st] := IfThen(Result, _('xong'), _('có lỗi')) + ' · ' + _('nhật ký ') + M.LogFile;
end;

procedure ListTree(const Root: string; L: TStringList; out Files, Bytes: Int64; Cancel: PBoolean);
var
  rl: Integer;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if (Depth > 64) or ((Cancel <> nil) and Cancel^) then
      Exit;
    if SysUtils.FindFirst(D + '*', faAnyFile, sr) <> 0 then
      Exit;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or (((sr.Attr and faSymLink) <> 0) and ((sr.Attr and faDirectory) <> 0)) then
          Continue;   // chỉ bỏ junction / symlink thư mục; file có reparse (Dedup, OneDrive) vẫn đếm
        if (sr.Attr and faDirectory) <> 0 then
          Walk(D + sr.Name + PathDelim, Depth + 1)
        else
        begin
          Inc(Files);
          Inc(Bytes, sr.Size);
          L.AddObject(LowerCase(Copy(D + sr.Name, rl + 1, MaxInt)), TObject(PtrInt(sr.Size)));
        end;
      until SysUtils.FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Files := 0;
  Bytes := 0;
  rl := Length(IncludeTrailingPathDelimiter(Root));
  Walk(IncludeTrailingPathDelimiter(Root), 0);
end;

function MigVerify(var M: TMigState; Cancel: PBoolean): Boolean;
var
  a, b: TStringList;
  i, j: Integer;
  ch: TPermChangeArray;
  e: string;
begin
  if M.Diffs = nil then
    M.Diffs := TStringList.Create;
  M.Diffs.Clear;
  M.Missing := 0;
  M.Extra := 0;
  M.SizeDiff := 0;
  a := TStringList.Create;
  b := TStringList.Create;
  try
    a.Sorted := True;
    a.Duplicates := dupIgnore;
    b.Sorted := True;
    b.Duplicates := dupIgnore;
    ListTree(M.Src, a, M.SrcFiles, M.SrcBytes, Cancel);
    ListTree(M.Dst, b, M.DstFiles, M.DstBytes, Cancel);
    // hai danh sách đã sắp xếp → tra nhị phân (Find), không dò tuần tự
    for i := 0 to a.Count - 1 do
    begin
      if not b.Find(a[i], j) then
      begin
        Inc(M.Missing);
        if M.Diffs.Count < 2000 then
          M.Diffs.Add(_('THIẾU ở đích: ') + a[i]);
      end
      else if b.Objects[j] <> a.Objects[i] then
      begin
        Inc(M.SizeDiff);
        if M.Diffs.Count < 2000 then
          M.Diffs.Add(_('KHÁC dung lượng: ') + a[i]);
      end;
    end;
    for i := 0 to b.Count - 1 do
      if not a.Find(b[i], j) then
        Inc(M.Extra);
  finally
    a.Free;
    b.Free;
  end;
  M.PermDiffs := -1;
  {$IFDEF WINDOWS}
  if (M.PermFile <> '') and FileExists(M.PermFile) and PermDiff(M.PermFile, M.Dst, False, ch, e) then
  begin
    M.PermDiffs := Length(ch);
    for i := 0 to Min(High(ch), 200) do
      M.Diffs.Add(_('QUYỀN khác: ') + ch[i].Path + IfThen(ch[i].Note <> '', ' – ' + ch[i].Note, ''));
  end;
  {$ENDIF}
  M.Done[msVerify] := Now;
  M.Result[msVerify] := Format(_('Nguồn %s file / %s · Đích %s file / %s · thiếu %d · khác cỡ %d · thừa ở đích %d%s'),
    [FmtInt(M.SrcFiles), FmtSize(M.SrcBytes), FmtInt(M.DstFiles), FmtSize(M.DstBytes), M.Missing, M.SizeDiff, M.Extra,
    IfThen(M.PermDiffs >= 0, ' · ' + Format(_('quyền khác %d'), [M.PermDiffs]), '')]);
  Result := (M.Missing = 0) and (M.SizeDiff = 0) and (M.PermDiffs <= 0);
end;

function MigCutoverScript(const M: TMigState): string;
var
  v: TVolResult;
  sh: TShareInfo;
  sb: TStringList;
  np: string;
begin
  sb := TStringList.Create;
  try
    sb.Add('# ' + _('Chạy trên máy chủ ĐÍCH bằng PowerShell (quản trị). Kiểm tra lại tên & quyền chia sẻ trước khi chạy.'));
    try
      v := CheckVolumes(M.Src);
      try
        for sh in v.Shares do
          if not sh.Special and AnsiStartsText(IncludeTrailingPathDelimiter(M.Src), IncludeTrailingPathDelimiter(sh.Path)) then
          begin
            np := IncludeTrailingPathDelimiter(M.Dst) + Copy(ExcludeTrailingPathDelimiter(sh.Path), Length(IncludeTrailingPathDelimiter(M.Src)) + 1, MaxInt);
            np := NormDir(np);
            sb.Add(Format('New-SmbShare -Name "%s" -Path "%s" -FullAccess "Everyone" -FolderEnumerationMode AccessBased', [sh.Name, np]));
          end;
      finally
        v.Free;
      end;
    except
    end;
    sb.Add('# ' + _('Sau đó: tắt chia sẻ cũ (Remove-SmbShare trên máy nguồn), cập nhật DFS Namespace / ánh xạ ổ (GPO Drive Maps) trỏ sang máy mới.'));
    sb.Add('# ' + _('Quyền NTFS đã chép kèm (robocopy /COPY:DATSOU); quyền chia sẻ để Everyone và phân quyền chi tiết bằng NTFS.'));
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function MigReportHtml(const M: TMigState; const FileName: string): Boolean;
var
  sb: TStringList;
  s: TMigStep;
  c: TMigItem;
  i: Integer;
begin
  sb := TStringList.Create;
  try
    sb.Add('<!doctype html><html><head><meta charset="utf-8"><title>' + HtmlEsc(_('Biên bản chuyển máy chủ file')) + '</title>');
    sb.Add('<style>body{font-family:"Exo 2",Segoe UI,Arial,sans-serif;margin:24px;color:#1e293b;font-size:13px}h1,h2{font-family:"Chakra Petch",Segoe UI,sans-serif}' +
      'table{border-collapse:collapse;width:100%}td,th{border:1px solid #e2e8f0;padding:5px 7px;text-align:left;vertical-align:top}th{background:#f1f5f9}' +
      '.w{color:#b45309}.e{color:#b91c1c}.m{color:#64748b}.sig td{height:60px}</style></head><body>');
    sb.Add('<h1>' + HtmlEsc(_('Biên bản chuyển máy chủ file')) + '</h1>');
    sb.Add('<p>' + HtmlEsc(_('Nguồn: ')) + '<b>' + HtmlEsc(M.Src) + '</b> → ' + HtmlEsc(_('Đích: ')) + '<b>' + HtmlEsc(M.Dst) + '</b></p>');
    sb.Add('<h2>' + HtmlEsc(_('Các bước')) + '</h2><table><tr><th>#</th><th>' + HtmlEsc(_('Bước')) + '</th><th>' + HtmlEsc(_('Lúc')) +
      '</th><th>' + HtmlEsc(_('Kết quả')) + '</th></tr>');
    for s in TMigStep do
      if s <> msReport then
        sb.Add('<tr><td>' + IntToStr(Ord(s) + 1) + '</td><td>' + HtmlEsc(MigStepName(s)) + '</td><td>' +
          IfThen(M.Done[s] > 0, FmtDate(M.Done[s]), '<span class="m">' + HtmlEsc(_('chưa làm')) + '</span>') + '</td><td>' +
          HtmlEsc(M.Result[s]) + '</td></tr>');
    sb.Add('</table>');
    if Length(M.Checks) > 0 then
    begin
      sb.Add('<h2>' + HtmlEsc(_('Kiểm tra trước')) + '</h2><ul>');
      for c in M.Checks do
        sb.Add('<li class="' + IfThen(c.Level = 2, 'e', IfThen(c.Level = 1, 'w', '')) + '">' + HtmlEsc(c.Text) + '</li>');
      sb.Add('</ul>');
    end;
    if (M.Diffs <> nil) and (M.Diffs.Count > 0) then
    begin
      sb.Add('<h2>' + HtmlEsc(_('Khác biệt khi xác minh')) + '</h2><ul>');
      for i := 0 to Min(M.Diffs.Count - 1, 500) do
        sb.Add('<li>' + HtmlEsc(M.Diffs[i]) + '</li>');
      sb.Add('</ul>');
    end;
    sb.Add('<h2>' + HtmlEsc(_('Xác nhận')) + '</h2><table class="sig"><tr><th>' + HtmlEsc(_('Người thực hiện')) + '</th><th>' +
      HtmlEsc(_('Người kiểm tra / nhận bàn giao')) + '</th></tr><tr><td></td><td></td></tr></table>');
    sb.Add('<p class="m">' + HtmlEsc(Format(_('Lập bằng %s %s lúc %s'), [AppName, AppVersion, FormatDateTime('dd/mm/yyyy hh:nn', Now)])) + '</p></body></html>');
    ForceDirectories(ExtractFileDir(ExpandFileName(FileName)));
    sb.SaveToFile(FileName);
    Result := True;
  finally
    sb.Free;
  end;
end;

end.
