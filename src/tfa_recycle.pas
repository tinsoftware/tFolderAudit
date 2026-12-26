{ tFolderAudit – Thùng rác (Recycle Bin / Trash): đọc dung lượng & danh sách mục, khôi phục, làm trống. Không LCL.
  • Windows: X:\$Recycle.Bin\<SID>\ – mỗi mục là cặp $I… (bản ghi: cỡ, giờ xoá, đường dẫn gốc – v1 Vista–8.1, v2 Win10+)
    + $R… (dữ liệu, có thể là thư mục). Người đang dùng: SHQueryRecycleBin / SHEmptyRecycleBin. Mọi người dùng: cần quyền
    quản trị (quyền Backup để đọc thư mục của người khác). Máy chủ \\srv\share: Thùng rác cục bộ của máy chủ qua \\srv\X$
    (xoá qua mạng SMB KHÔNG vào Thùng rác).
  • Linux / macOS: chuẩn freedesktop – ~/.local/share/Trash (files/ + info/*.trashinfo), <ổ>/.Trash-<uid>, <ổ>/.Trash/<uid>.
  • NAS: Thùng rác của thư mục chia sẻ – Synology #recycle, QNAP @Recycle, Samba .recycle (cấu trúc = đường dẫn tương đối gốc).
  • Mặc định không liệt kê TÊN mục trong Thùng rác của người khác (riêng tư) – chỉ số mục & dung lượng; bật Others để xem.
  • Mọi lần làm trống / khôi phục ghi <config>/recycle-log.csv. Xoá vĩnh viễn – không hoàn tác. }
unit tfa_recycle;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TRecycleKind = (rkWindows, rkTrash, rkNas);

  TRecycleItem = record
    Bin: Integer;           // chỉ số Thùng rác chứa mục
    Name: string;           // tên gốc
    OrigPath: string;       // đường dẫn gốc
    Size: Int64;
    Deleted: TDateTime;     // 0 = không rõ
    IsDir: Boolean;
    DataPath, MetaPath: string;   // $R… / files/x / tệp NAS · $I… / info/x.trashinfo
  end;
  TRecycleItemArray = array of TRecycleItem;

  TRecycleBin = record
    Kind: TRecycleKind;
    Volume: string;         // C:\ · / · \\fs01\share
    Path: string;           // thư mục Thùng rác
    Sid, Owner: string;     // chủ (Windows: SID + tên tài khoản)
    Mine: Boolean;          // của người đang dùng
    Count: Integer;
    Size: Int64;
    Oldest: TDateTime;      // 0 = không rõ
    Listed: Boolean;        // đã liệt kê mục
    Err: string;
  end;
  TRecycleBinArray = array of TRecycleBin;

  TRecycleOpt = record
    AllUsers: Boolean;      // cả Thùng rác của người khác (cần quyền quản trị) – PRO
    Others: Boolean;        // liệt kê tên mục của người khác
    Extra: string;          // đường dẫn thêm (máy chủ / NAS), ngăn cách ; – PRO
    NoLocal: Boolean;       // chỉ xét Extra
  end;

  TRecycleResult = record
    Bins: TRecycleBinArray;
    Items: TRecycleItemArray;
    Total: Int64;
    Count: Integer;
    Note: string;
  end;

function DefaultRecycleOpt: TRecycleOpt;
function RecycleScan(const Opt: TRecycleOpt): TRecycleResult;
{ tổng dung lượng Thùng rác của người đang dùng trên ổ chứa Path (nhanh; -1 = không rõ) }
function RecycleSizeOfVolume(const Path: string; out Count: Int64): Int64;
{ làm trống: Bins = chỉ số Thùng rác (rỗng = tất cả trong R); OlderDays > 0 = chỉ mục xoá trước N ngày.
  Trả về số mục / byte đã xoá; Err = lỗi gặp (vẫn xoá tiếp các mục khác) }
function RecycleEmpty(var R: TRecycleResult; const Bins: array of Integer; OlderDays: Integer; out Freed: Int64;
  out Err: string): Integer;
{ xoá vĩnh viễn một số mục (chỉ số trong R.Items) }
function RecycleDeleteItems(var R: TRecycleResult; const Idx: array of Integer; out Freed: Int64; out Err: string): Integer;
{ khôi phục về chỗ cũ (trùng tên → thêm " (khôi phục N)"); NewPath = nơi đã trả về }
function RecycleRestore(const R: TRecycleResult; I: Integer; out NewPath, Err: string): Boolean;
function RecycleKindName(K: TRecycleKind): string;
function RecycleLogFile: string;
function RecycleJson(const R: TRecycleResult): string;
function RecycleText(const R: TRecycleResult): string;
{ thư mục Thùng rác (để hiện tên "Thùng rác" trong cây thư mục) }
function IsRecycleDirName(const Name: string): Boolean;
function RecycleDisplayName(const Name: string): string;
{ dữ liệu mẫu (TFA_DEMO / Linux chụp ảnh) }
function RecycleDemo: TRecycleResult;
var
  k: Integer;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  Math, StrUtils, DateUtils, fpjson, tfa_i18n, tfa_fmt, tfa_profiles, tfa_sys, tfa_acl;

function DefaultRecycleOpt: TRecycleOpt;
begin
  Result := Default(TRecycleOpt);
end;

function RecycleKindName(K: TRecycleKind): string;
begin
  case K of
    rkWindows: Result := _('Thùng rác Windows');
    rkTrash: Result := _('Thùng rác (Trash)');
  else
    Result := _('Thùng rác của thư mục chia sẻ');
  end;
end;

function IsRecycleDirName(const Name: string): Boolean;
begin
  Result := SameText(Name, '$Recycle.Bin') or SameText(Name, 'RECYCLER') or SameText(Name, '#recycle') or
    SameText(Name, '@Recycle') or SameText(Name, '.recycle') or SameText(Name, '.Trash') or
    (Pos('.Trash-', Name) = 1);
end;

function RecycleDisplayName(const Name: string): string;
begin
  Result := _('Thùng rác') + ' (' + Name + ')';
end;

function RecycleLogFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'recycle-log.csv';
end;

procedure LogOp(const Op, Path: string; Size: Int64; const Note: string);
var
  f: TextFile;
  fn: string;
begin
  fn := RecycleLogFile;
  try
    ForceDirectories(ExtractFileDir(fn));
    AssignFile(f, fn);
    if FileExists(fn) then
      Append(f)
    else
    begin
      Rewrite(f);
      WriteLn(f, 'time;user;machine;action;path;bytes;note');
    end;
    WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ';' + CsvField(CurrentUserName, ';') + ';' +
      CsvField(MachineName, ';') + ';' + Op + ';' + CsvField(Path, ';') + ';' + IntToStr(Size) + ';' + CsvField(Note, ';'));
    CloseFile(f);
  except
  end;
end;

{ ---------- tiện ích file ---------- }

function TreeSize(const P: string; out Oldest: TDateTime): Int64;
var
  sr: TSearchRec;
  t: TDateTime;
begin
  Result := 0;
  Oldest := 0;
  if FileExists(P) and not DirectoryExists(P) then
  begin
    if FindFirst(P, faAnyFile, sr) = 0 then
    begin
      Result := sr.Size;
      Oldest := FileDateToDateTime(sr.Time);
      SysUtils.FindClose(sr);
    end;
    Exit;
  end;
  if FindFirst(IncludeTrailingPathDelimiter(P) + '*', faAnyFile or faHidden or faSysFile or faDirectory, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
      begin
        // junction / liên kết thư mục (faSymLink = điểm reparse, cả Windows) – không đi theo
        if (sr.Attr and faSymLink) <> 0 then
          Continue;
        Inc(Result, TreeSize(IncludeTrailingPathDelimiter(P) + sr.Name, t));
      end
      else
        Inc(Result, sr.Size);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

function KillTree(const P: string): Boolean;
var
  sr: TSearchRec;
  f: string;
begin
  Result := True;
  if not DirectoryExists(P) then
  begin
    FileSetAttr(P, 0);
    Exit(SysUtils.DeleteFile(P) or not FileExists(P));
  end;
  if FindFirst(IncludeTrailingPathDelimiter(P) + '*', faAnyFile or faHidden or faSysFile or faDirectory, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      f := IncludeTrailingPathDelimiter(P) + sr.Name;
      // junction / liên kết thư mục: chỉ gỡ liên kết, KHÔNG xoá nội dung nơi nó trỏ tới
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        Result := KillTree(f) and Result
      else
      begin
        FileSetAttr(f, 0);
        {$IFDEF WINDOWS}
        if (sr.Attr and faDirectory) <> 0 then
          Result := RemoveDir(f) and Result
        else
        {$ENDIF}
          Result := SysUtils.DeleteFile(f) and Result;
      end;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  FileSetAttr(P, faDirectory);
  Result := RemoveDir(P) and Result;
end;

procedure AddBin(var R: TRecycleResult; const B: TRecycleBin);
begin
  SetLength(R.Bins, Length(R.Bins) + 1);
  R.Bins[High(R.Bins)] := B;
end;

procedure AddItem(var R: TRecycleResult; const It: TRecycleItem);
begin
  SetLength(R.Items, Length(R.Items) + 1);
  R.Items[High(R.Items)] := It;
end;

{ ---------- Windows ---------- }

{$IFDEF WINDOWS}
type
  TSHQueryRBInfo = packed record
    cbSize: DWORD;
    {$IFDEF CPU64}pad: DWORD;{$ENDIF}
    i64Size: Int64;
    i64NumItems: Int64;
  end;

function SHQueryRecycleBinW(pszRootPath: PWideChar; var pSHQueryRBInfo: TSHQueryRBInfo): HRESULT; stdcall;
  external 'shell32.dll' name 'SHQueryRecycleBinW';
function SHEmptyRecycleBinW(hwnd: HWND; pszRootPath: PWideChar; dwFlags: DWORD): HRESULT; stdcall;
  external 'shell32.dll' name 'SHEmptyRecycleBinW';

const
  SHERB_NOCONFIRMATION = 1;
  SHERB_NOPROGRESSUI = 2;
  SHERB_NOSOUND = 4;

function SelfSid: string;
var
  tok: THandle;
  buf: array[0..511] of Byte;
  len: DWORD;
begin
  Result := '';
  if not OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, tok) then
    Exit;
  try
    if GetTokenInformation(tok, TokenUser, @buf, SizeOf(buf), len) then
      Result := SidPtrToStr(PSIDAndAttributes(@buf)^.Sid);
  finally
    CloseHandle(tok);
  end;
end;

function FileTimeToDT(Ft: Int64): TDateTime;
begin
  if Ft <= 0 then
    Exit(0);
  // FILETIME (100 ns từ 1601-01-01, UTC) → giờ máy
  Result := UniversalTimeToLocal(EncodeDate(1601, 1, 1) + Ft / 864000000000.0);
end;

{ đọc bản ghi $I }
function ReadIFile(const F: string; out Size: Int64; out Del: TDateTime; out Orig: string): Boolean;
var
  fs: TFileStream;
  ver, ft: Int64;
  n: DWORD;
  w: UnicodeString;
begin
  Result := False;
  Size := 0;
  Del := 0;
  Orig := '';
  try
    fs := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
  except
    Exit;
  end;
  try
  try
    if fs.Size < 24 then
      Exit;
    fs.ReadBuffer(ver, 8);
    fs.ReadBuffer(Size, 8);
    fs.ReadBuffer(ft, 8);
    Del := FileTimeToDT(ft);
    if ver = 2 then
    begin
      fs.ReadBuffer(n, 4);
      if (n = 0) or (n > 32768) then
        Exit;
      // tệp $I hỏng / cắt cụt: bỏ qua mục này, không làm hỏng cả danh sách
      if fs.Size < 28 + Int64(n) * 2 then
        Exit;
      SetLength(w, n);
      fs.ReadBuffer(w[1], n * 2);
    end
    else
    begin
      // v1: đường dẫn cố định 260 ký tự – thiếu thì bỏ (không để đường dẫn rác làm nơi khôi phục)
      if fs.Size < 24 + 520 then
        Exit;
      SetLength(w, 260);
      fs.ReadBuffer(w[1], 520);
    end;
    w := PWideChar(w);   // cắt ở ký tự #0
    Orig := string(UTF8Encode(w));
    Result := True;
  except
    Result := False;
  end;
  finally
    fs.Free;
  end;
end;

procedure ScanSidDir(var R: TRecycleResult; BinIdx: Integer; const Dir: string; WithItems: Boolean);
var
  sr: TSearchRec;
  it: TRecycleItem;
  sz: Int64;
  del, old: TDateTime;
  orig, rf: string;
begin
  if FindFirst(Dir + '$I*', faAnyFile or faHidden or faSysFile, sr) <> 0 then
    Exit;
  try
    repeat
      if not ReadIFile(Dir + sr.Name, sz, del, orig) then
        Continue;
      rf := Dir + '$R' + Copy(sr.Name, 3, MaxInt);
      if not FileExists(rf) and not DirectoryExists(rf) then
        Continue;   // bản ghi mồ côi
      if sz <= 0 then
        sz := TreeSize(rf, old);
      Inc(R.Bins[BinIdx].Count);
      Inc(R.Bins[BinIdx].Size, sz);
      if (del > 0) and ((R.Bins[BinIdx].Oldest = 0) or (del < R.Bins[BinIdx].Oldest)) then
        R.Bins[BinIdx].Oldest := del;
      if WithItems then
      begin
        it := Default(TRecycleItem);
        it.Bin := BinIdx;
        it.OrigPath := orig;
        it.Name := ExtractFileName(orig);
        it.Size := sz;
        it.Deleted := del;
        it.IsDir := DirectoryExists(rf);
        it.DataPath := rf;
        it.MetaPath := Dir + sr.Name;
        AddItem(R, it);
      end;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  R.Bins[BinIdx].Listed := WithItems;
end;

procedure ScanWinRoot(var R: TRecycleResult; const Volume, BinRoot: string; const Opt: TRecycleOpt; const Me: string;
  const Server: string);
var
  sr: TSearchRec;
  b: TRecycleBin;
  info: TPrincipalInfo;
  mine: Boolean;
  q: TSHQueryRBInfo;
begin
  if not DirectoryExists(BinRoot) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(BinRoot) + 'S-1-*', faDirectory or faHidden or faSysFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        Continue;
      mine := (Server = '') and SameText(sr.Name, Me);
      if not mine and not Opt.AllUsers then
        Continue;
      b := Default(TRecycleBin);
      b.Kind := rkWindows;
      b.Volume := Volume;
      b.Path := IncludeTrailingPathDelimiter(BinRoot) + sr.Name + PathDelim;
      b.Sid := sr.Name;
      b.Mine := mine;
      info := ResolveSid(sr.Name, Server);
      if info.Resolved then
        b.Owner := info.Account
      else
        b.Owner := sr.Name;
      AddBin(R, b);
      ScanSidDir(R, High(R.Bins), b.Path, mine or Opt.Others);
      if (R.Bins[High(R.Bins)].Count = 0) and not DirectoryExists(b.Path) then
        R.Bins[High(R.Bins)].Err := _('không đọc được – cần Quyền quản trị');
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  // không đọc được thư mục của mình (VD ổ USB FAT) → hỏi shell
  if (Server = '') then
  begin
    mine := False;
    for b in R.Bins do
      if b.Mine and SameText(b.Volume, Volume) then
        mine := True;
    if not mine then
    begin
      q := Default(TSHQueryRBInfo);
      q.cbSize := SizeOf(q);
      if (SHQueryRecycleBinW(PWideChar(UnicodeString(Volume)), q) = S_OK) and (q.i64NumItems > 0) then
      begin
        b := Default(TRecycleBin);
        b.Kind := rkWindows;
        b.Volume := Volume;
        b.Path := IncludeTrailingPathDelimiter(BinRoot);
        b.Sid := Me;
        b.Mine := True;
        b.Owner := CurrentUserName;
        b.Count := q.i64NumItems;
        b.Size := q.i64Size;
        AddBin(R, b);
      end;
    end;
  end;
end;

procedure ScanWindows(var R: TRecycleResult; const Opt: TRecycleOpt);
var
  c: Char;
  t: UINT;
  me: string;
begin
  me := SelfSid;
  if Opt.AllUsers then
    EnableBackupPrivilege;
  for c := 'A' to 'Z' do
  begin
    t := GetDriveTypeW(PWideChar(UnicodeString(c + ':\')));
    if not (t in [DRIVE_FIXED, DRIVE_REMOVABLE]) then
      Continue;
    if DirectoryExists(c + ':\$Recycle.Bin') then
      ScanWinRoot(R, c + ':\', c + ':\$Recycle.Bin', Opt, me, '');
  end;
end;

{ \\srv\share → Thùng rác cục bộ của máy chủ: \\srv\X$\$Recycle.Bin (NetShareGetInfo lấy đường dẫn trên máy chủ) }
type
  TShareInfo2 = record
    shi2_netname: PWideChar;
    shi2_type: DWORD;
    shi2_remark: PWideChar;
    shi2_permissions: DWORD;
    shi2_max_uses: DWORD;
    shi2_current_uses: DWORD;
    shi2_path: PWideChar;
    shi2_passwd: PWideChar;
  end;
  PShareInfo2 = ^TShareInfo2;

function NetShareGetInfo(servername, netname: PWideChar; level: DWORD; var bufptr: Pointer): DWORD; stdcall;
  external 'netapi32.dll' name 'NetShareGetInfo';
function NetApiBufferFree(Buffer: Pointer): DWORD; stdcall; external 'netapi32.dll' name 'NetApiBufferFree';

function ServerBinOf(const Unc: string; out Server, Volume: string): string;
var
  p: TStringArray;
  buf: Pointer;
  lp: string;
begin
  Result := '';
  Server := '';
  Volume := '';
  if Copy(Unc, 1, 2) <> '\\' then
    Exit;
  p := Copy(Unc, 3, MaxInt).Split(['\']);
  if Length(p) < 2 then
    Exit;
  Server := p[0];
  buf := nil;
  if NetShareGetInfo(PWideChar(UnicodeString(p[0])), PWideChar(UnicodeString(p[1])), 2, buf) <> 0 then
    Exit;
  try
    lp := string(UnicodeString(PShareInfo2(buf)^.shi2_path));
  finally
    NetApiBufferFree(buf);
  end;
  if (Length(lp) < 2) or (lp[2] <> ':') then
    Exit;
  Volume := '\\' + p[0] + '\' + lp[1] + '$\';
  Result := Volume + '$Recycle.Bin';
end;
{$ENDIF}

{ ---------- Linux / macOS: freedesktop Trash ---------- }

{$IFNDEF WINDOWS}
function UrlDecode(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  i := 1;
  while i <= Length(S) do
  begin
    if (S[i] = '%') and (i + 2 <= Length(S)) then
    begin
      Result := Result + Chr(StrToIntDef('$' + Copy(S, i + 1, 2), 63));
      Inc(i, 3);
    end
    else
    begin
      Result := Result + S[i];
      Inc(i);
    end;
  end;
end;

procedure ScanTrashDir(var R: TRecycleResult; const Volume, Dir: string; Mine, WithItems: Boolean);
var
  sr: TSearchRec;
  b: TRecycleBin;
  it: TRecycleItem;
  l: TStringList;
  i: Integer;
  pth, ds, data: string;
  del, old: TDateTime;
  sz: Int64;
  fs: TFormatSettings;
begin
  if not DirectoryExists(Dir + 'info') then
    Exit;
  b := Default(TRecycleBin);
  b.Kind := rkTrash;
  b.Volume := Volume;
  b.Path := Dir;
  b.Mine := Mine;
  b.Owner := CurrentUserName;
  if b.Owner = '' then
    b.Owner := GetEnvironmentVariable('LOGNAME');
  if b.Owner = '' then
    b.Owner := 'uid ' + IntToStr(fpGetUID);
  AddBin(R, b);
  fs := DefaultFormatSettings;
  fs.DateSeparator := '-';
  fs.TimeSeparator := ':';
  fs.ShortDateFormat := 'yyyy-mm-dd';
  l := TStringList.Create;
  try
    if FindFirst(Dir + 'info' + PathDelim + '*.trashinfo', faAnyFile, sr) = 0 then
    try
      repeat
        l.Clear;
        try
          l.LoadFromFile(Dir + 'info' + PathDelim + sr.Name);
        except
          Continue;
        end;
        pth := '';
        ds := '';
        for i := 0 to l.Count - 1 do
          if Pos('Path=', l[i]) = 1 then
            pth := UrlDecode(Copy(l[i], 6, MaxInt))
          else if Pos('DeletionDate=', l[i]) = 1 then
            ds := Copy(l[i], 14, MaxInt);
        data := Dir + 'files' + PathDelim + ChangeFileExt(sr.Name, '');
        if not FileExists(data) and not DirectoryExists(data) then
          Continue;
        if (pth <> '') and (pth[1] <> '/') then
          pth := IncludeTrailingPathDelimiter(Volume) + pth;   // Thùng rác của ổ: đường dẫn tương đối
        if not TryStrToDateTime(StringReplace(ds, 'T', ' ', []), del, fs) then
          del := 0;
        sz := TreeSize(data, old);
        with R.Bins[High(R.Bins)] do
        begin
          Inc(Count);
          Inc(Size, sz);
          if (del > 0) and ((Oldest = 0) or (del < Oldest)) then
            Oldest := del;
        end;
        if WithItems then
        begin
          it := Default(TRecycleItem);
          it.Bin := High(R.Bins);
          it.OrigPath := pth;
          it.Name := ExtractFileName(pth);
          it.Size := sz;
          it.Deleted := del;
          it.IsDir := DirectoryExists(data);
          it.DataPath := data;
          it.MetaPath := Dir + 'info' + PathDelim + sr.Name;
          AddItem(R, it);
        end;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  finally
    l.Free;
  end;
  R.Bins[High(R.Bins)].Listed := WithItems;
end;

procedure ScanUnix(var R: TRecycleResult; const Opt: TRecycleOpt);
var
  home, d, uid: string;
  l: TStringList;
  i: Integer;
  parts: TStringArray;
begin
  d := GetEnvironmentVariable('XDG_DATA_HOME');
  home := GetEnvironmentVariable('HOME');
  if d = '' then
    d := IncludeTrailingPathDelimiter(home) + '.local/share';
  ScanTrashDir(R, home, IncludeTrailingPathDelimiter(d) + 'Trash' + PathDelim, True, True);
  {$IFDEF DARWIN}
  // macOS ~/.Trash: không có bản ghi chuẩn – tính như Thùng rác của thư mục (tuổi theo giờ sửa)
  {$ENDIF}
  uid := IntToStr(fpGetUID);
  if not FileExists('/proc/mounts') then
    Exit;
  l := TStringList.Create;
  try
    try
      l.LoadFromFile('/proc/mounts');
    except
      Exit;
    end;
    for i := 0 to l.Count - 1 do
    begin
      parts := l[i].Split([' ']);
      if (Length(parts) < 3) or (Pos('/dev/', parts[0]) <> 1) then
        Continue;
      d := IncludeTrailingPathDelimiter(StringReplace(parts[1], '\040', ' ', [rfReplaceAll]));
      ScanTrashDir(R, d, d + '.Trash-' + uid + PathDelim, True, True);
      ScanTrashDir(R, d, d + '.Trash' + PathDelim + uid + PathDelim, True, True);
    end;
  finally
    l.Free;
  end;
end;
{$ENDIF}

{ ---------- NAS: #recycle / @Recycle / .recycle ---------- }

procedure ScanNasDir(var R: TRecycleResult; const Volume, Dir: string; WithItems: Boolean);
var
  b: TRecycleBin;

  procedure Walk(const D, Rel: string; Depth: Integer);
  var
    sr: TSearchRec;
    it: TRecycleItem;
    sz: Int64;
    t, old: TDateTime;
  begin
    if FindFirst(D + '*', faAnyFile or faHidden or faDirectory, sr) <> 0 then
      Exit;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        t := FileDateToDateTime(sr.Time);
        // thư mục chỉ là khung đường dẫn – tính từng file (tối đa 6 cấp; sâu hơn gộp cả thư mục)
        if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) and (Depth < 6) then
        begin
          Walk(D + sr.Name + PathDelim, Rel + sr.Name + PathDelim, Depth + 1);
          Continue;
        end;
        if (sr.Attr and faDirectory) <> 0 then
          sz := TreeSize(D + sr.Name, old)
        else
          sz := sr.Size;
        with R.Bins[High(R.Bins)] do
        begin
          Inc(Count);
          Inc(Size, sz);
          if (Oldest = 0) or (t < Oldest) then
            Oldest := t;
        end;
        if WithItems then
        begin
          it := Default(TRecycleItem);
          it.Bin := High(R.Bins);
          it.Name := sr.Name;
          it.OrigPath := IncludeTrailingPathDelimiter(Volume) + Rel + sr.Name;
          it.Size := sz;
          it.Deleted := t;    // NAS không ghi giờ xoá – dùng giờ sửa cuối
          it.IsDir := (sr.Attr and faDirectory) <> 0;
          it.DataPath := D + sr.Name;
          AddItem(R, it);
        end;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  if not DirectoryExists(Dir) then
    Exit;
  b := Default(TRecycleBin);
  b.Kind := rkNas;
  b.Volume := Volume;
  b.Path := IncludeTrailingPathDelimiter(Dir);
  b.Owner := _('(mọi người dùng thư mục chia sẻ)');
  AddBin(R, b);
  Walk(IncludeTrailingPathDelimiter(Dir), '', 0);
  R.Bins[High(R.Bins)].Listed := WithItems;
end;

procedure ScanExtra(var R: TRecycleResult; const P: string; const Opt: TRecycleOpt);
var
  root: string;
  n: string;
  {$IFDEF WINDOWS}
  srv, vol, bin: string;
  {$ENDIF}
begin
  root := IncludeTrailingPathDelimiter(Trim(P));
  if Trim(P) = '' then
    Exit;
  for n in ['#recycle', '@Recycle', '.recycle'] do
    if DirectoryExists(root + n) then
      ScanNasDir(R, ExcludeTrailingPathDelimiter(root), root + n, True);
  {$IFDEF WINDOWS}
  bin := ServerBinOf(ExcludeTrailingPathDelimiter(root), srv, vol);
  if (bin <> '') and DirectoryExists(bin) then
    ScanWinRoot(R, vol, bin, Opt, '', srv);
  {$ENDIF}
end;

function RecycleScan(const Opt: TRecycleOpt): TRecycleResult;
var
  parts: TStringArray;
  i: Integer;
begin
  Result := Default(TRecycleResult);
  if not Opt.NoLocal then
  begin
    {$IFDEF WINDOWS}
    ScanWindows(Result, Opt);
    {$ELSE}
    ScanUnix(Result, Opt);
    {$ENDIF}
  end;
  parts := Opt.Extra.Split([';']);
  for i := 0 to High(parts) do
    ScanExtra(Result, parts[i], Opt);
  for i := 0 to High(Result.Bins) do
  begin
    Inc(Result.Total, Result.Bins[i].Size);
    Inc(Result.Count, Result.Bins[i].Count);
  end;
  {$IFDEF WINDOWS}
  if not Opt.AllUsers then
    Result.Note := _('Chỉ Thùng rác của bạn – bật "Mọi người dùng" (cần Quyền quản trị) để xem của cả máy.');
  {$ENDIF}
end;

function RecycleSizeOfVolume(const Path: string; out Count: Int64): Int64;
{$IFDEF WINDOWS}
var
  q: TSHQueryRBInfo;
  root: string;
{$ENDIF}
begin
  Result := -1;
  Count := 0;
  {$IFDEF WINDOWS}
  root := ExtractFileDrive(ExpandFileName(Path));
  if (root = '') or (Copy(root, 1, 2) = '\\') then
    Exit;
  q := Default(TSHQueryRBInfo);
  q.cbSize := SizeOf(q);
  if SHQueryRecycleBinW(PWideChar(UnicodeString(root + '\')), q) = S_OK then
  begin
    Result := q.i64Size;
    Count := q.i64NumItems;
  end;
  {$ENDIF}
end;

{ ---------- làm trống / xoá / khôi phục ---------- }

{ Thùng rác NAS: sau khi xoá file, bỏ các thư mục khung đường dẫn đã rỗng }
procedure PruneEmpty(const D: string; IsRoot: Boolean);
var
  sr: TSearchRec;
  any: Boolean;
begin
  any := False;
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faHidden or faDirectory, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        PruneEmpty(IncludeTrailingPathDelimiter(D) + sr.Name, False);
      any := True;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  if not IsRoot then
    RemoveDir(D);   // chỉ xoá được khi rỗng
end;

function DeleteOne(const It: TRecycleItem; out Err: string): Boolean;
begin
  Err := '';
  Result := KillTree(It.DataPath);
  if Result and (It.MetaPath <> '') then
  begin
    FileSetAttr(It.MetaPath, 0);
    SysUtils.DeleteFile(It.MetaPath);
  end;
  if not Result then
    Err := Format(_('không xoá được %s (đang mở / thiếu quyền)'), [It.OrigPath]);
end;

function RecycleDeleteItems(var R: TRecycleResult; const Idx: array of Integer; out Freed: Int64; out Err: string): Integer;
var
  i: Integer;
  e: string;
begin
  Result := 0;
  Freed := 0;
  Err := '';
  for i in Idx do
  begin
    if (i < 0) or (i > High(R.Items)) then
      Continue;
    if DeleteOne(R.Items[i], e) then
    begin
      Inc(Result);
      Inc(Freed, R.Items[i].Size);
      LogOp('delete', R.Items[i].OrigPath, R.Items[i].Size, R.Bins[R.Items[i].Bin].Owner);
    end
    else if Err = '' then
      Err := e;
  end;
end;

function RecycleEmpty(var R: TRecycleResult; const Bins: array of Integer; OlderDays: Integer; out Freed: Int64;
  out Err: string): Integer;
var
  sel: array of Boolean;
  i, b: Integer;
  e: string;
  cut: TDateTime;
  sh: Boolean;
  shDone: array of Boolean;
begin
  Result := 0;
  Freed := 0;
  Err := '';
  SetLength(sel, Length(R.Bins));
  SetLength(shDone, Length(R.Bins));
  for i := 0 to High(sel) do
    sel[i] := Length(Bins) = 0;
  for b in Bins do
    if (b >= 0) and (b <= High(sel)) then
      sel[b] := True;
  cut := Now - Max(OlderDays, 0);
  // Thùng rác của mình, làm trống hết: dùng shell (như Windows tự làm) – nhanh, cập nhật biểu tượng Thùng rác
  {$IFDEF WINDOWS}
  if OlderDays <= 0 then
    for i := 0 to High(R.Bins) do
      if sel[i] and R.Bins[i].Mine and (R.Bins[i].Kind = rkWindows) and (Copy(R.Bins[i].Volume, 1, 2) <> '\\') then
      begin
        sh := SHEmptyRecycleBinW(0, PWideChar(UnicodeString(R.Bins[i].Volume)),
          SHERB_NOCONFIRMATION or SHERB_NOPROGRESSUI or SHERB_NOSOUND) = S_OK;
        if sh then
        begin
          shDone[i] := True;
          Inc(Result, R.Bins[i].Count);
          Inc(Freed, R.Bins[i].Size);
          LogOp('empty', R.Bins[i].Volume, R.Bins[i].Size, R.Bins[i].Owner + ' · ' + IntToStr(R.Bins[i].Count));
        end;
      end;
  {$ENDIF}
  // còn lại: xoá từng mục (cần đã liệt kê – Thùng rác của người khác chưa liệt kê thì quét lại có mục)
  for i := 0 to High(R.Items) do
  begin
    b := R.Items[i].Bin;
    if not sel[b] or shDone[b] then
      Continue;
    if (OlderDays > 0) and ((R.Items[i].Deleted = 0) or (R.Items[i].Deleted > cut)) then
      Continue;
    if DeleteOne(R.Items[i], e) then
    begin
      Inc(Result);
      Inc(Freed, R.Items[i].Size);
      LogOp(IfThen(OlderDays > 0, 'empty-older-' + IntToStr(OlderDays), 'empty'), R.Items[i].OrigPath, R.Items[i].Size,
        R.Bins[b].Owner);
    end
    else if Err = '' then
      Err := e;
  end;
  for i := 0 to High(R.Bins) do
    if sel[i] and (R.Bins[i].Kind = rkNas) then
      PruneEmpty(R.Bins[i].Path, True);
end;

function RecycleRestore(const R: TRecycleResult; I: Integer; out NewPath, Err: string): Boolean;
var
  it: TRecycleItem;
  base, ext: string;
  n: Integer;
begin
  Result := False;
  NewPath := '';
  Err := '';
  if (I < 0) or (I > High(R.Items)) then
    Exit;
  it := R.Items[I];
  if it.OrigPath = '' then
  begin
    Err := _('không rõ chỗ cũ');
    Exit;
  end;
  NewPath := it.OrigPath;
  if FileExists(NewPath) or DirectoryExists(NewPath) then
  begin
    ext := ExtractFileExt(it.OrigPath);
    base := Copy(it.OrigPath, 1, Length(it.OrigPath) - Length(ext));
    if it.IsDir then
    begin
      base := it.OrigPath;
      ext := '';
    end;
    n := 1;
    repeat
      NewPath := Format('%s (%s %d)%s', [base, _('khôi phục'), n, ext]);
      Inc(n);
    until not FileExists(NewPath) and not DirectoryExists(NewPath);
  end;
  ForceDirectories(ExtractFileDir(NewPath));
  {$IFDEF WINDOWS}
  Result := MoveFileExW(PWideChar(UnicodeString(it.DataPath)), PWideChar(UnicodeString(NewPath)), MOVEFILE_COPY_ALLOWED);
  {$ELSE}
  Result := SysUtils.RenameFile(it.DataPath, NewPath);
  {$ENDIF}
  if not Result then
  begin
    Err := Format(_('không chuyển được về %s'), [NewPath]);
    Exit;
  end;
  if it.MetaPath <> '' then
  begin
    FileSetAttr(it.MetaPath, 0);
    SysUtils.DeleteFile(it.MetaPath);
  end;
  LogOp('restore', NewPath, it.Size, R.Bins[it.Bin].Owner);
end;

{ ---------- xuất ---------- }

function RecycleText(const R: TRecycleResult): string;
var
  sb: TStringList;
  b: TRecycleBin;
begin
  sb := TStringList.Create;
  try
    sb.Add(Format(_('Thùng rác – %s: %s trong %s mục'), [MachineName, FmtSize(R.Total), FmtInt(R.Count)]));
    for b in R.Bins do
      sb.Add(Format('  %-14s %-28s %10s  %6s %s%s', [b.Volume, b.Owner, FmtSize(b.Size), FmtInt(b.Count), _('mục'),
        IfThen(b.Oldest > 0, ' · ' + _('cũ nhất') + ' ' + FmtDateOnly(b.Oldest), '') +
        IfThen(b.Err <> '', ' · ' + b.Err, '')]));
    if R.Note <> '' then
      sb.Add(R.Note);
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function RecycleJson(const R: TRecycleResult): string;
var
  root, o: TJSONObject;
  arr, ia: TJSONArray;
  b: TRecycleBin;
  it: TRecycleItem;
  k: Integer;
begin
  root := TJSONObject.Create;
  try
    root.Add('machine', MachineName);
    root.Add('total_bytes', R.Total);
    root.Add('items', R.Count);
    arr := TJSONArray.Create;
    root.Add('bins', arr);
    for k := 0 to High(R.Bins) do
    begin
      b := R.Bins[k];
      o := TJSONObject.Create;
      o.Add('volume', b.Volume);
      case b.Kind of
        rkWindows: o.Add('kind', 'windows');
        rkTrash: o.Add('kind', 'trash');
      else
        o.Add('kind', 'nas');
      end;
      o.Add('owner', b.Owner);
      if b.Sid <> '' then
        o.Add('sid', b.Sid);
      o.Add('mine', b.Mine);
      o.Add('path', b.Path);
      o.Add('items', b.Count);
      o.Add('bytes', b.Size);
      if b.Oldest > 0 then
        o.Add('oldest', FormatDateTime('yyyy-mm-dd hh:nn', b.Oldest));
      if b.Err <> '' then
        o.Add('error', b.Err);
      arr.Add(o);
    end;
    ia := TJSONArray.Create;
    root.Add('list', ia);
    for it in R.Items do
    begin
      o := TJSONObject.Create;
      o.Add('name', it.Name);
      o.Add('original_path', it.OrigPath);
      o.Add('bytes', it.Size);
      if it.Deleted > 0 then
        o.Add('deleted', FormatDateTime('yyyy-mm-dd hh:nn', it.Deleted));
      o.Add('folder', it.IsDir);
      o.Add('bin', it.Bin);
      ia.Add(o);
      if ia.Count >= 500 then
        Break;
    end;
    Result := root.FormatJSON([foSingleLineArray], 1);
  finally
    root.Free;
  end;
end;

function RecycleDemo: TRecycleResult;

  procedure B(const Vol, Owner: string; Mine: Boolean; Cnt: Integer; Sz: Int64; Days: Integer);
  var
    x: TRecycleBin;
  begin
    x := Default(TRecycleBin);
    x.Kind := rkWindows;
    x.Volume := Vol;
    x.Owner := Owner;
    x.Mine := Mine;
    x.Count := Cnt;
    x.Size := Sz;
    x.Oldest := Now - Days;
    x.Listed := Mine;
    x.Path := Vol + '$Recycle.Bin\S-1-5-21-…\';
    SetLength(Result.Bins, Length(Result.Bins) + 1);
    Result.Bins[High(Result.Bins)] := x;
  end;

  procedure I(const P: string; Sz: Int64; Days: Integer; Dir: Boolean);
  var
    x: TRecycleItem;
  begin
    x := Default(TRecycleItem);
    x.Bin := 0;
    x.OrigPath := P;
    x.Name := ExtractFileName(P);
    x.Size := Sz;
    x.Deleted := Now - Days;
    x.IsDir := Dir;
    SetLength(Result.Items, Length(Result.Items) + 1);
    Result.Items[High(Result.Items)] := x;
  end;

begin
  Result := Default(TRecycleResult);
  B('D:\', 'CONGTY\tin', True, 6, Int64(14) * 1024 * 1024 * 1024 + 300 * 1024 * 1024, 92);
  B('C:\', 'CONGTY\tin', True, 41, Int64(820) * 1024 * 1024, 12);
  B('D:\', 'CONGTY\ketoan01', False, 118, Int64(37) * 1024 * 1024 * 1024, 210);
  B('D:\', 'CONGTY\thietke02', False, 9, Int64(5) * 1024 * 1024 * 1024, 40);
  I('D:\Data\Video\Hop tong ket 2025.mp4', Int64(8) * 1024 * 1024 * 1024, 92, False);
  I('D:\Data\Backup\SQL_2026-09-01.bak', Int64(4) * 1024 * 1024 * 1024 + 600 * 1024 * 1024, 75, False);
  I('D:\Data\KeToan\BaoCao2024', Int64(900) * 1024 * 1024, 31, True);
  I('D:\Data\Anh\IMG_2031.JPG', 6 * 1024 * 1024, 3, False);
  I('D:\Data\Tai lieu\Hop dong mau.docx', 220 * 1024, 1, False);
  I('D:\Data\Tam\setup.zip', 380 * 1024 * 1024, 15, False);
  for k := 0 to High(Result.Bins) do
  begin
    Inc(Result.Total, Result.Bins[k].Size);
    Inc(Result.Count, Result.Bins[k].Count);
  end;
end;

end.
