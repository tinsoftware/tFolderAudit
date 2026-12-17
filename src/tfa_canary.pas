{ tFolderAudit – Bảo mật › Bẫy mã độc tống tiền (ransomware canary files / honeyfiles).
  Đặt file mồi (2 file / thư mục: tên đứng ĐẦU và CUỐI danh sách – mã độc thường mã hoá theo thứ tự tên) vào thư mục chia sẻ,
  ghi lại SHA-256 + cỡ + giờ sửa. Kiểm tra (mỗi 15 giây khi app mở / lịch theo dõi liên tục): file mồi bị sửa, xoá hoặc đổi tên
  (thêm đuôi lạ) → BÁO ĐỘNG: ghi nhật ký, email khẩn (Cài đặt › Email & cảnh báo), tìm người đang mở file trên máy chủ
  (NetFileEnum – người nghi ngờ) và (tuỳ chọn) NGẮT PHIÊN SMB của người đó (NetSessionDel) để chặn mã hoá lan tiếp.
  Lưu: <cấu hình>/canary.json · nhật ký canary-log.csv. Đặt / kiểm tra tay miễn phí; theo dõi liên tục, email, ngắt phiên = PRO. }
unit tfa_canary;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TCanaryState = (csArmed, csTripped);

  TCanary = record
    Path: string;        // đường dẫn đầy đủ file mồi
    Folder: string;
    Hash: string;
    Size: Int64;
    MTime: TDateTime;
    Placed: TDateTime;
    State: TCanaryState;
    Event: string;       // mô tả sự kiện khi bị kích hoạt
    EventAt: TDateTime;
  end;
  TCanaryArray = array of TCanary;

  TCanaryCfg = record
    AutoBlock: Boolean;  // tự ngắt phiên SMB của người nghi ngờ (PRO)
    Mail: Boolean;       // gửi email khẩn (PRO)
  end;

  TCanaryHit = record
    Path, What: string;
    Suspects: string;    // người đang mở file trên máy chủ (nghi ngờ), ngăn cách ", "
    Blocked: string;     // người đã bị ngắt phiên
  end;
  TCanaryHitArray = array of TCanaryHit;

function CanaryFile: string;
function CanaryLogFile: string;
function CanaryLoad: TCanaryArray;
procedure CanarySave(const A: TCanaryArray);
function CanaryCfgLoad: TCanaryCfg;
procedure CanaryCfgSave(const C: TCanaryCfg);
{ đặt 2 file mồi vào Folder (đã có thì đặt lại); trả số file đã đặt }
function CanaryPlace(const Folder: string; out Err: string): Integer;
{ gỡ file mồi của Folder ('' = tất cả) }
function CanaryRemove(const Folder: string): Integer;
{ đặt lại (ghi lại mã băm) file mồi đã bị kích hoạt sau khi xử lý xong sự cố }
function CanaryRearm(const Folder: string): Integer;
{ kiểm tra mọi file mồi; trả các sự kiện MỚI (đã ghi nhật ký, đánh dấu Tripped). React = tìm người nghi ngờ + email + ngắt phiên
  theo cấu hình (PRO kiểm ở chỗ gọi) }
function CanaryCheck(React: Boolean; Log: TStrings): TCanaryHitArray;
function CanaryFolders(const A: TCanaryArray): TStringArray;
function CanaryStateText(const C: TCanary): string;
{ người đang mở file dưới Folder trên máy chủ chứa nó (Windows; xếp theo số file mở để ghi) }
function CanaryOpenUsers(const Folder: string; const FileName: string = ''): TStringArray;
{ ngắt mọi phiên SMB của User trên máy chủ chứa Folder (Windows, cần quyền quản trị máy chủ) }
function CanaryKickUser(const Folder, User: string; out Err: string): Boolean;
function CanaryText(const A: TCanaryArray): string;
function CanaryJson(const A: TCanaryArray): string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, DateUtils, Math, fpjson, jsonparser, IniFiles, tfa_i18n, tfa_profiles, tfa_fmt, tfa_sys, tkit_sha256, tfa_xlsx,
  tfa_acl, tfa_mail, tfa_alerts, tfa_brand;

const
  NAME_FIRST = '!!!_KiemSoat_AnNinh_KHONG_XOA';   {noi18n}
  NAME_LAST = 'zzz_KiemSoat_AnNinh_KHONG_XOA';    {noi18n}

function CanaryFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'canary.json';
end;

function CanaryLogFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'canary-log.csv';
end;

function DtStr(D: TDateTime): string;
begin
  if D = 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', D);
end;

function StrDt(const S: string): TDateTime;
var
  y, m, d, h, n, sec: Integer;
begin
  Result := 0;
  if Length(S) < 19 then
    Exit;
  y := StrToIntDef(Copy(S, 1, 4), 0);
  m := StrToIntDef(Copy(S, 6, 2), 0);
  d := StrToIntDef(Copy(S, 9, 2), 0);
  h := StrToIntDef(Copy(S, 12, 2), 0);
  n := StrToIntDef(Copy(S, 15, 2), 0);
  sec := StrToIntDef(Copy(S, 18, 2), 0);
  if not TryEncodeDateTime(y, m, d, h, n, sec, 0, Result) then
    Result := 0;
end;

function CanaryLoad: TCanaryArray;
var
  sl: TStringList;
  d: TJSONData;
  a: TJSONArray;
  o: TJSONObject;
  i: Integer;
begin
  Result := nil;
  if not FileExists(CanaryFile) then
    Exit;
  sl := TStringList.Create;
  d := nil;
  try
    try
      sl.LoadFromFile(CanaryFile);
      d := GetJSON(sl.Text);
    except
      Exit;
    end;
    if not (d is TJSONArray) then
      Exit;
    a := TJSONArray(d);
    SetLength(Result, a.Count);
    for i := 0 to a.Count - 1 do
    begin
      Result[i] := Default(TCanary);
      if not (a[i] is TJSONObject) then
        Continue;
      o := TJSONObject(a[i]);
      Result[i].Path := o.Get('path', '');
      Result[i].Folder := o.Get('folder', '');
      Result[i].Hash := o.Get('hash', '');
      Result[i].Size := o.Get('size', Int64(0));
      Result[i].MTime := StrDt(o.Get('mtime', ''));
      Result[i].Placed := StrDt(o.Get('placed', ''));
      Result[i].State := TCanaryState(EnsureRange(o.Get('state', 0), 0, 1));
      Result[i].Event := o.Get('event', '');
      Result[i].EventAt := StrDt(o.Get('eventAt', ''));
    end;
  finally
    d.Free;
    sl.Free;
  end;
end;

procedure CanarySave(const A: TCanaryArray);
var
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
  sl: TStringList;
  tmp: string;
begin
  arr := TJSONArray.Create;
  sl := TStringList.Create;
  try
    for i := 0 to High(A) do
    begin
      o := TJSONObject.Create;
      o.Add('path', A[i].Path);
      o.Add('folder', A[i].Folder);
      o.Add('hash', A[i].Hash);
      o.Add('size', A[i].Size);
      o.Add('mtime', DtStr(A[i].MTime));
      o.Add('placed', DtStr(A[i].Placed));
      o.Add('state', Ord(A[i].State));
      o.Add('event', A[i].Event);
      o.Add('eventAt', DtStr(A[i].EventAt));
      arr.Add(o);
    end;
    sl.Text := arr.FormatJSON;
    tmp := CanaryFile + '.tmp';
    try
      ForceDirectories(ExtractFileDir(CanaryFile));
      sl.SaveToFile(tmp);
      if FileExists(CanaryFile) then
        SysUtils.DeleteFile(CanaryFile);
      SysUtils.RenameFile(tmp, CanaryFile);
    except
    end;
  finally
    sl.Free;
    arr.Free;
  end;
end;

function CfgIni: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'canary.ini';
end;

function CanaryCfgLoad: TCanaryCfg;
var
  ini: TIniFile;
begin
  Result := Default(TCanaryCfg);
  Result.Mail := True;
  if not FileExists(CfgIni) then
    Exit;
  ini := TIniFile.Create(CfgIni);
  try
    Result.AutoBlock := ini.ReadBool('canary', 'AutoBlock', False);
    Result.Mail := ini.ReadBool('canary', 'Mail', True);
  finally
    ini.Free;
  end;
end;

procedure CanaryCfgSave(const C: TCanaryCfg);
var
  ini: TIniFile;
begin
  ForceDirectories(ConfigDir);
  ini := TIniFile.Create(CfgIni);
  try
    ini.WriteBool('canary', 'AutoBlock', C.AutoBlock);
    ini.WriteBool('canary', 'Mail', C.Mail);
  finally
    ini.Free;
  end;
end;

procedure LogEvent(const Path, What, Suspects, Blocked: string);
var
  f: TextFile;
  fn: string;
begin
  fn := CanaryLogFile;
  try
    ForceDirectories(ExtractFileDir(fn));
    AssignFile(f, fn);
    if FileExists(fn) then
      Append(f)
    else
    begin
      Rewrite(f);
      WriteLn(f, 'time;machine;path;event;suspects;blocked');
    end;
    WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ';' + CsvField(MachineName, ';') + ';' + CsvField(Path, ';') + ';' +
      CsvField(What, ';') + ';' + CsvField(Suspects, ';') + ';' + CsvField(Blocked, ';'));
    CloseFile(f);
  except
  end;
end;

function FileInfo(const P: string; out Size: Int64; out MTime: TDateTime): Boolean;
var
  sr: TSearchRec;
begin
  Result := FindFirst(P, faAnyFile, sr) = 0;
  if Result then
  begin
    Size := sr.Size;
    MTime := sr.TimeStamp;
    SysUtils.FindClose(sr);
  end
  else
  begin
    Size := 0;
    MTime := 0;
  end;
end;

procedure WriteDecoyXlsx(const FileName: string);
var
  b: TXlsxBook;
  sh: TXlsxSheet;
  i: Integer;
begin
  b := TXlsxBook.Create;
  try
    sh := b.AddSheet('Data');
    sh.Text(0, 0, _('File kiểm soát an ninh của bộ phận IT – vui lòng KHÔNG mở, sửa, đổi tên hay xoá.'));
    sh.Text(1, 0, _('File này giúp phát hiện sớm mã độc tống tiền (ransomware). Mọi thay đổi sẽ được báo cho quản trị hệ thống.'));
    for i := 3 to 40 do
    begin
      sh.Text(i, 0, 'NV' + Format('%.4d', [1000 + i * 7]));
      sh.Num(i, 1, 8500000 + i * 123457 mod 9000000);
      sh.Num(i, 2, 300000 + i * 4111 mod 900000);
    end;
    b.SaveToFile(FileName);
  finally
    b.Free;
  end;
end;

procedure WriteDecoyTxt(const FileName: string);
var
  sl: TStringList;
  i: Integer;
begin
  sl := TStringList.Create;
  try
    sl.Add(_('File kiểm soát an ninh của bộ phận IT – vui lòng KHÔNG mở, sửa, đổi tên hay xoá.'));
    sl.Add(_('File này giúp phát hiện sớm mã độc tống tiền (ransomware). Mọi thay đổi sẽ được báo cho quản trị hệ thống.'));
    sl.Add('');
    for i := 1 to 60 do
      sl.Add(Format('%.3d  %s  %d', [i, StringOfChar(Chr(65 + i mod 26), 24), (i * 7919) mod 100000]));
    sl.SaveToFile(FileName);
  finally
    sl.Free;
  end;
end;

function CanaryPlace(const Folder: string; out Err: string): Integer;
var
  A: TCanaryArray;
  dir, p: string;
  names: array[0..1] of string;
  i, k: Integer;
  c: TCanary;
begin
  Result := 0;
  Err := '';
  dir := NormDir(Folder);
  if not DirectoryExists(dir) then
  begin
    Err := _('Không có thư mục ') + dir;
    Exit;
  end;
  A := CanaryLoad;
  names[0] := IncludeTrailingPathDelimiter(dir) + NAME_FIRST + '.xlsx';
  names[1] := IncludeTrailingPathDelimiter(dir) + NAME_LAST + '.txt';
  for i := 0 to 1 do
  begin
    p := names[i];
    try
      if FileExists(p) then
      begin
        FileSetAttr(p, 0);
        SysUtils.DeleteFile(p);
      end;
      if i = 0 then
        WriteDecoyXlsx(p)
      else
        WriteDecoyTxt(p);
    except
      on E: Exception do
      begin
        Err := p + ': ' + E.Message;
        Continue;
      end;
    end;
    c := Default(TCanary);
    c.Path := p;
    c.Folder := dir;
    c.Hash := Sha256File(p);
    FileInfo(p, c.Size, c.MTime);
    c.Placed := Now;
    c.State := csArmed;
    k := High(A);
    while (k >= 0) and not SameFileName(A[k].Path, p) do
      Dec(k);
    if k >= 0 then
      A[k] := c
    else
    begin
      SetLength(A, Length(A) + 1);
      A[High(A)] := c;
    end;
    Inc(Result);
  end;
  CanarySave(A);
  if Result > 0 then
    LogEvent(dir, 'placed', '', '');
end;

function CanaryRemove(const Folder: string): Integer;
var
  A, B: TCanaryArray;
  i: Integer;
  dir: string;
begin
  Result := 0;
  dir := NormDir(Folder);
  A := CanaryLoad;
  B := nil;
  for i := 0 to High(A) do
    if (Folder = '') or SameFileName(A[i].Folder, dir) then
    begin
      if FileExists(A[i].Path) then
      begin
        FileSetAttr(A[i].Path, 0);
        SysUtils.DeleteFile(A[i].Path);
      end;
      Inc(Result);
    end
    else
    begin
      SetLength(B, Length(B) + 1);
      B[High(B)] := A[i];
    end;
  CanarySave(B);
  if Result > 0 then
    LogEvent(IfThen(Folder = '', '*', dir), 'removed', '', '');
end;

function CanaryRearm(const Folder: string): Integer;
var
  A: TCanaryArray;
  i: Integer;
  f: TStringList;
  e: string;
begin
  Result := 0;
  A := CanaryLoad;
  f := TStringList.Create;
  try
    f.Sorted := True;
    f.Duplicates := dupIgnore;
    for i := 0 to High(A) do
      if ((Folder = '') or SameFileName(A[i].Folder, NormDir(Folder))) and
        ((A[i].State = csTripped) or not FileExists(A[i].Path)) then
        f.Add(A[i].Folder);
    for i := 0 to f.Count - 1 do
      Inc(Result, CanaryPlace(f[i], e));
  finally
    f.Free;
  end;
end;

function CanaryFolders(const A: TCanaryArray): TStringArray;
var
  l: TStringList;
  i: Integer;
begin
  l := TStringList.Create;
  try
    l.Sorted := True;
    l.Duplicates := dupIgnore;
    for i := 0 to High(A) do
      l.Add(A[i].Folder);
    SetLength(Result, l.Count);
    for i := 0 to l.Count - 1 do
      Result[i] := l[i];
  finally
    l.Free;
  end;
end;

function CanaryStateText(const C: TCanary): string;
begin
  if C.State = csTripped then
    Result := _('ĐÃ KÍCH HOẠT') + ' · ' + C.Event + ' · ' + FmtDate(C.EventAt)
  else
    Result := _('đang canh');
end;

{ ---------- máy chủ: người đang mở file, ngắt phiên ---------- }

{$IFDEF WINDOWS}
type
  TFileInfo3 = record
    id, permissions, num_locks: DWORD;
    pathname, username: PWideChar;
  end;
  PFileInfo3 = ^TFileInfo3;

function XNetFileEnum(servername, basepath, username: PWideChar; level: DWORD; var bufptr: Pointer; prefmaxlen: DWORD;
  var entriesread, totalentries: DWORD; resume_handle: PPtrUInt): DWORD; stdcall; external 'netapi32' name 'NetFileEnum';
function XNetSessionDel(servername, UncClientName, username: PWideChar): DWORD; stdcall;
  external 'netapi32' name 'NetSessionDel';
function XNetApiBufferFree(Buffer: Pointer): DWORD; stdcall; external 'netapi32' name 'NetApiBufferFree';
{$ENDIF}

function CanaryOpenUsers(const Folder: string; const FileName: string): TStringArray;
{$IFDEF WINDOWS}
var
  server, leaf, p, u: string;
  sp: PWideChar;
  buf: Pointer;
  rd, tot: DWORD;
  resume: PtrUInt;
  rc: DWORD;
  i, k: Integer;
  fi: PFileInfo3;
  users: TStringList;
  hit: Boolean;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  server := ServerOfPath(Folder);
  leaf := LowerCase(ExtractFileName(ExcludeTrailingPathDelimiter(Folder)));
  sp := nil;
  if server <> '' then
    sp := PWideChar(UnicodeString('\\' + server));
  users := TStringList.Create;
  try
    resume := 0;
    repeat
      buf := nil;
      rc := XNetFileEnum(sp, nil, nil, 3, buf, 64 * 1024, rd, tot, @resume);
      if (rc <> 0) and (rc <> ERROR_MORE_DATA) then
        Break;
      if buf <> nil then
      begin
        fi := PFileInfo3(buf);
        for i := 0 to Integer(rd) - 1 do
        begin
          p := LowerCase(UTF8Encode(UnicodeString(fi^.pathname)));
          u := UTF8Encode(UnicodeString(fi^.username));
          // đường dẫn trên máy chủ là đường dẫn cục bộ của máy chủ – so theo tên file mồi / tên thư mục
          if FileName <> '' then
            hit := Pos(LowerCase(FileName), p) > 0
          else
            hit := (leaf = '') or (Pos('\' + leaf + '\', p + '\') > 0);
          if hit and (u <> '') then
          begin
            k := users.IndexOf(u);
            if k < 0 then
              users.AddObject(u, TObject(PtrInt(0)));
            k := users.IndexOf(u);
            if (fi^.permissions and 2) <> 0 then   // PERM_FILE_WRITE
              users.Objects[k] := TObject(PtrInt(users.Objects[k]) + 1);
          end;
          Inc(fi);
        end;
        XNetApiBufferFree(buf);
      end;
    until rc <> ERROR_MORE_DATA;
    // xếp theo số file đang mở để ghi (nhiều nhất trước)
    for i := 0 to users.Count - 2 do
      for k := i + 1 to users.Count - 1 do
        if PtrInt(users.Objects[k]) > PtrInt(users.Objects[i]) then
          users.Exchange(i, k);
    SetLength(Result, users.Count);
    for i := 0 to users.Count - 1 do
      Result[i] := users[i];
  finally
    users.Free;
  end;
  {$ENDIF}
end;

function CanaryKickUser(const Folder, User: string; out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  server, u: string;
  sp: PWideChar;
  rc: DWORD;
{$ENDIF}
begin
  Result := False;
  Err := '';
  {$IFDEF WINDOWS}
  server := ServerOfPath(Folder);
  sp := nil;
  if server <> '' then
    sp := PWideChar(UnicodeString('\\' + server));
  u := User;
  if Pos('\', u) > 0 then
    u := Copy(u, Pos('\', u) + 1, MaxInt);
  rc := XNetSessionDel(sp, nil, PWideChar(UnicodeString(u)));
  Result := rc = 0;
  if not Result then
    Err := Format(_('NetSessionDel lỗi %d (cần quyền quản trị trên máy chủ)'), [rc]);
  {$ELSE}
  Err := _('Ngắt phiên SMB chỉ có trên Windows.');
  {$ENDIF}
end;

function CanaryCheck(React: Boolean; Log: TStrings): TCanaryHitArray;
var
  A: TCanaryArray;
  i, k: Integer;
  sz: Int64;
  mt: TDateTime;
  what, base, e: string;
  sr: TSearchRec;
  changed: Boolean;
  cfg: TCanaryCfg;
  sus: TStringArray;
  h: TCanaryHit;
  mc: TMailCfg;
  ac: TAlertCfg;
  body: string;
begin
  Result := nil;
  A := CanaryLoad;
  if Length(A) = 0 then
    Exit;
  changed := False;
  for i := 0 to High(A) do
  begin
    if A[i].State = csTripped then
      Continue;
    what := '';
    if not FileExists(A[i].Path) then
    begin
      // đổi tên thêm đuôi lạ (VD .xlsx.locked) = dấu hiệu mã hoá điển hình
      base := ExtractFileName(A[i].Path);
      if FindFirst(IncludeTrailingPathDelimiter(A[i].Folder) + base + '.*', faAnyFile, sr) = 0 then
      begin
        what := Format(_('bị đổi tên thành %s (dấu hiệu mã hoá)'), [sr.Name]);
        SysUtils.FindClose(sr);
      end
      else if not DirectoryExists(A[i].Folder) then
        Continue   // thư mục / ổ mạng tạm không truy cập được – không báo nhầm
      else
        what := _('bị xoá hoặc đổi tên');
    end
    else if FileInfo(A[i].Path, sz, mt) and ((sz <> A[i].Size) or (Abs(mt - A[i].MTime) > 2 / 86400)) then
    begin
      if Sha256File(A[i].Path) <> A[i].Hash then
        what := _('nội dung bị thay đổi (có thể đã bị mã hoá)');
    end;
    if what = '' then
      Continue;
    A[i].State := csTripped;
    A[i].Event := what;
    A[i].EventAt := Now;
    changed := True;
    h := Default(TCanaryHit);
    h.Path := A[i].Path;
    h.What := what;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := h;
  end;
  if not changed then
    Exit;
  CanarySave(A);
  cfg := CanaryCfgLoad;
  for k := 0 to High(Result) do
  begin
    if React then
    begin
      sus := CanaryOpenUsers(ExtractFileDir(Result[k].Path), ExtractFileName(Result[k].Path));
      if Length(sus) = 0 then
        sus := CanaryOpenUsers(ExtractFileDir(Result[k].Path));
      Result[k].Suspects := string.Join(', ', sus);
      if cfg.AutoBlock and (Length(sus) > 0) then
      begin
        if CanaryKickUser(Result[k].Path, sus[0], e) then
          Result[k].Blocked := sus[0]
        else if Log <> nil then
          Log.Add(e);
      end;
    end;
    LogEvent(Result[k].Path, Result[k].What, Result[k].Suspects, Result[k].Blocked);
    if Log <> nil then
      Log.Add(Format(_('BÁO ĐỘNG mã độc tống tiền: %s – %s'), [Result[k].Path, Result[k].What]) +
        IfThen(Result[k].Suspects <> '', ' · ' + _('nghi ngờ: ') + Result[k].Suspects) +
        IfThen(Result[k].Blocked <> '', ' · ' + _('đã ngắt phiên: ') + Result[k].Blocked));
  end;
  if React and cfg.Mail then
  begin
    mc := LoadMailCfg;
    if MailCfgProblem(mc) = '' then
    begin
      ac := LoadAlertCfg;
      if ac.UrgentTo <> '' then
        mc.ToList := MergeAddrs(mc.ToList, ac.UrgentTo);
      body := _('File mồi phát hiện mã độc tống tiền vừa bị tác động:') + LineEnding + LineEnding;
      for k := 0 to High(Result) do
        body := body + '• ' + Result[k].Path + ' – ' + Result[k].What +
          IfThen(Result[k].Suspects <> '', LineEnding + '  ' + _('Người đang mở file trên máy chủ: ') + Result[k].Suspects) +
          IfThen(Result[k].Blocked <> '', LineEnding + '  ' + _('Đã ngắt phiên SMB của: ') + Result[k].Blocked) + LineEnding;
      body := body + LineEnding + _('Việc cần làm ngay: ngắt mạng máy nghi nhiễm, tạm dừng chia sẻ, kiểm tra Shadow Copy / bản sao lưu.') + ' ' +
        _('Sau khi xử lý, đặt lại file mồi ở tFolderAudit › Bảo mật › Bẫy mã độc tống tiền.') + LineEnding + LineEnding +
        MachineName + ' · ' + AppName + ' ' + AppVersion;
      if not SendMail(mc, '[' + _('KHẨN') + '] ' + Format(_('Bẫy mã độc tống tiền bị kích hoạt – %s'), [MachineName]), body,
        '<pre style="font-family:Segoe UI,Arial,sans-serif;white-space:pre-wrap">' + tfa_fmt.HtmlEsc(body) + '</pre>', [], e) and
        (Log <> nil) then
        Log.Add(_('Không gửi được email: ') + e);
    end;
  end;
end;

function CanaryText(const A: TCanaryArray): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(A) do
    Result := Result + Format('%-14s %s', [IfThen(A[i].State = csTripped, 'TRIPPED', 'armed'), A[i].Path]) +
      IfThen(A[i].State = csTripped, '  – ' + A[i].Event + ' ' + FmtDate(A[i].EventAt)) + LineEnding;
  if Result = '' then
    Result := _('Chưa đặt file mồi nào.') + LineEnding;
end;

function CanaryJson(const A: TCanaryArray): string;
var
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
begin
  arr := TJSONArray.Create;
  try
    for i := 0 to High(A) do
    begin
      o := TJSONObject.Create;
      o.Add('path', A[i].Path);
      o.Add('folder', A[i].Folder);
      o.Add('state', IfThen(A[i].State = csTripped, 'tripped', 'armed'));
      o.Add('event', A[i].Event);
      o.Add('eventAt', DtStr(A[i].EventAt));
      o.Add('placed', DtStr(A[i].Placed));
      arr.Add(o);
    end;
    Result := arr.AsJSON;
  finally
    arr.Free;
  end;
end;

end.
