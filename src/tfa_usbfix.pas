{ tFolderAudit – Khôi phục file bị ẩn (USB, thẻ nhớ): sửa hậu quả "virus shortcut".
  • Kiểm tra (chỉ đọc): thư mục / file bị bật thuộc tính Ẩn + Hệ thống (bỏ qua thư mục hệ thống thật), shortcut giả (.lnk trùng tên
    thư mục bị ẩn, hoặc đích chạy cmd / wscript / rundll32 / powershell / mshta / .vbs .js .bat), autorun.inf, file chạy được ở gốc ổ.
  • Khôi phục file bị ẩn: bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc (như attrib -h -s -r /s /d) – ghi thuộc tính cũ để hoàn tác.
  • Cách ly mục đã chọn: chuyển shortcut giả / autorun.inf / script vào <cấu hình>/usb-quarantine/<thời gian>/, thêm đuôi .quarantine
    (không chạy được) – hoàn tác trả về chỗ cũ. Không xoá thẳng.
  • KHÔNG phải phần mềm diệt virus – luôn khuyên quét bằng Windows Security. Không LCL. }
unit tfa_usbfix;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TUsbKind = (ukHiddenDir, ukHiddenFile, ukFakeLnk, ukAutorun, ukScript);

  TUsbFinding = record
    Kind: TUsbKind;
    Path: string;
    Attr: LongInt;        // thuộc tính hiện tại
    Size: Int64;
    Detail: string;
    Selected: Boolean;    // mặc định: shortcut giả / autorun / script ở gốc
  end;
  TUsbFindingArray = array of TUsbFinding;

  TUsbResult = record
    Root: string;
    Items: TUsbFindingArray;
    Hidden, Fake: Integer;
    Infected: Boolean;    // có dấu hiệu virus shortcut
  end;

function UsbKindName(K: TUsbKind): string;
function UsbCheck(const Root: string; MaxDepth: Integer = 8): TUsbResult;
{ bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc của mọi mục bị ẩn (thư mục & file) – trả số mục; LogFile để hoàn tác }
function UsbUnhide(const R: TUsbResult; out LogFile, Err: string): Integer;
{ cách ly các mục Selected (shortcut giả, autorun, script) }
function UsbQuarantine(const R: TUsbResult; out LogFile, Err: string): Integer;
{ hoàn tác theo nhật ký (khôi phục thuộc tính / trả file cách ly về chỗ cũ) }
function UsbUndo(const LogFile: string; out Err: string): Integer;
function UsbLogDir: string;
function UsbText(const R: TUsbResult): string;
function UsbJson(const R: TUsbResult): string;
{ ổ rời (USB, thẻ nhớ) đang cắm – Windows }
function UsbRemovableDrives: TStringArray;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, fpjson, tfa_i18n, tfa_fmt, tfa_profiles;

const
  SYS_NAMES: array[0..5] of string = ('System Volume Information', '$RECYCLE.BIN', 'RECYCLER', '$Recycle.Bin',
    'desktop.ini', 'thumbs.db');
  BAD_TARGETS: array[0..10] of string = ('cmd.exe', 'wscript', 'cscript', 'rundll32', 'powershell', 'mshta', '.vbs', '.js',
    '.bat', '.cmd', '.scr');
  SCRIPT_EXT: array[0..8] of string = ('.vbs', '.vbe', '.js', '.jse', '.bat', '.cmd', '.scr', '.pif', '.wsf');

function UsbKindName(K: TUsbKind): string;
begin
  case K of
    ukHiddenDir: Result := _('Thư mục bị ẩn');
    ukHiddenFile: Result := _('File bị ẩn');
    ukFakeLnk: Result := _('Shortcut giả');
    ukAutorun: Result := 'autorun.inf';
  else
    Result := _('Script / file chạy ở gốc ổ');
  end;
end;

function UsbLogDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'usb-fix' + PathDelim;
end;

function IsSysName(const N: string): Boolean;
var
  s: string;
begin
  for s in SYS_NAMES do
    if SameText(N, s) then
      Exit(True);
  Result := (Pos('tFolderAudit-', N) = 1);
end;

{ có từ T trong S mà ký tự ngay sau không phải chữ / số (".js" không khớp ".json", ".jsx") }
function HasToken(const S, T: string): Boolean;
var
  i, k: Integer;
begin
  Result := False;
  k := 1;
  repeat
    i := PosEx(T, S, k);
    if i = 0 then
      Exit;
    if (i + Length(T) > Length(S)) or not (S[i + Length(T)] in ['a'..'z', '0'..'9', '_']) then
      Exit(True);
    k := i + 1;
  until False;
end;

function Min64(A, B: Int64): Int64;
begin
  if A < B then Result := A else Result := B;
end;

{ đọc chuỗi ASCII + UTF-16 trong .lnk (đường dẫn đích, tham số) – đủ để nhận ra shortcut chạy script }
function LnkStrings(const F: string): string;
var
  fs: TFileStream;
  b: array of Byte;
  i, n: Integer;
begin
  Result := '';
  try
    fs := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
  except
    Exit;
  end;
  try
    n := Min64(fs.Size, 65536);
    SetLength(b, n);
    if n > 0 then
      fs.ReadBuffer(b[0], n);
  finally
    fs.Free;
  end;
  // bỏ byte 0 (UTF-16 → ASCII thô), giữ ký tự in được
  for i := 0 to n - 1 do
    if b[i] in [32..126] then
      Result := Result + Chr(b[i])
    else if b[i] <> 0 then
      Result := Result + ' ';
  Result := LowerCase(Result);
end;

procedure Add(var R: TUsbResult; K: TUsbKind; const P: string; A: LongInt; Sz: Int64; const D: string; Sel: Boolean);
begin
  SetLength(R.Items, Length(R.Items) + 1);
  R.Items[High(R.Items)].Kind := K;
  R.Items[High(R.Items)].Path := P;
  R.Items[High(R.Items)].Attr := A;
  R.Items[High(R.Items)].Size := Sz;
  R.Items[High(R.Items)].Detail := D;
  R.Items[High(R.Items)].Selected := Sel;
end;

function UsbCheck(const Root: string; MaxDepth: Integer): TUsbResult;
var
  hiddenDirs, lnks: TStringList;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
    p, low, t, base: string;
    hid: Boolean;
    s: string;
  begin
    if FindFirst(D + '*', faAnyFile or faHidden or faSysFile or faDirectory, sr) <> 0 then
      Exit;
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or IsSysName(sr.Name) then
          Continue;
        p := D + sr.Name;
        hid := ((sr.Attr and faHidden) <> 0) and ((sr.Attr and faSysFile) <> 0);
        {$IFNDEF WINDOWS}
        hid := False;   // Linux / macOS không có thuộc tính Ẩn của FAT – chỉ phát hiện shortcut / autorun
        {$ENDIF}
        if (sr.Attr and faDirectory) <> 0 then
        begin
          if hid then
          begin
            Add(Result, ukHiddenDir, p, sr.Attr, 0, _('thuộc tính Ẩn + Hệ thống'), False);
            hiddenDirs.Add(LowerCase(p));
            Inc(Result.Hidden);
          end;
          if Depth < MaxDepth then
            Walk(IncludeTrailingPathDelimiter(p), Depth + 1);
          Continue;
        end;
        low := LowerCase(sr.Name);
        if hid then
        begin
          Add(Result, ukHiddenFile, p, sr.Attr, sr.Size, _('thuộc tính Ẩn + Hệ thống'), False);
          Inc(Result.Hidden);
        end;
        if (Depth = 0) and (low = 'autorun.inf') then
        begin
          Add(Result, ukAutorun, p, sr.Attr, sr.Size, _('tự chạy khi cắm USB (Windows cũ)'), True);
          Inc(Result.Fake);
        end
        else if ExtractFileExt(low) = '.lnk' then
        begin
          t := LnkStrings(p);
          base := '';
          // shortcut chạy script (.vbs .js .bat…) ở đâu cũng đáng ngờ; chạy cmd / powershell / wscript… chỉ đáng ngờ ở gốc ổ
          // (shortcut hợp lệ của người dùng hay nằm trong thư mục con)
          for s in BAD_TARGETS do
            if HasToken(t, s) and ((s[1] = '.') or (Depth = 0)) then
            begin
              base := s;
              Break;
            end;
          if base <> '' then
          begin
            Add(Result, ukFakeLnk, p, sr.Attr, sr.Size, Format(_('đích chạy %s'), [Trim(base)]), True);
            Inc(Result.Fake);
          end
          else
            lnks.AddObject(p, TObject(PtrInt(sr.Attr)));
        end
        else if (Depth = 0) and AnsiMatchText(ExtractFileExt(low), SCRIPT_EXT) then
        begin
          Add(Result, ukScript, p, sr.Attr, sr.Size, _('script ở gốc ổ – virus shortcut thường để ở đây'), hid);
          if hid then
            Inc(Result.Fake);
        end;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

var
  i: Integer;
begin
  Result := Default(TUsbResult);
  Result.Root := IncludeTrailingPathDelimiter(Root);
  hiddenDirs := TStringList.Create;
  lnks := TStringList.Create;
  try
    Walk(Result.Root, 0);
    // shortcut trùng tên thư mục bị ẩn cạnh nó = dấu hiệu rõ nhất của virus shortcut (kể cả khi chưa nhận ra đích)
    for i := 0 to lnks.Count - 1 do
      if hiddenDirs.IndexOf(LowerCase(ChangeFileExt(lnks[i], ''))) >= 0 then
      begin
        Add(Result, ukFakeLnk, lnks[i], LongInt(PtrInt(lnks.Objects[i])), 0, _('trùng tên thư mục bị ẩn bên cạnh'), True);
        Inc(Result.Fake);
      end;
  finally
    lnks.Free;
    hiddenDirs.Free;
  end;
  Result.Infected := (Result.Fake > 0) and (Result.Hidden > 0);
end;

{ ---------- nhật ký: action;path;attr;dest ---------- }

function NewLog(const Kind: string): string;
begin
  ForceDirectories(UsbLogDir);
  Result := UsbLogDir + Kind + '-' + FormatDateTime('yyyymmdd-hhnnss', Now) + '.csv';
end;

procedure LogLine(L: TStrings; const Act, P: string; A: LongInt; const Dest: string);
begin
  L.Add(Act + #9 + P + #9 + IntToStr(A) + #9 + Dest);
end;

function UsbUnhide(const R: TUsbResult; out LogFile, Err: string): Integer;
var
  l: TStringList;
  it: TUsbFinding;
  na: LongInt;
begin
  Result := 0;
  Err := '';
  LogFile := NewLog('unhide');
  l := TStringList.Create;
  try
    l.Add('# tFolderAudit – ' + _('khôi phục file bị ẩn') + ' ' + R.Root);
    for it in R.Items do
      if it.Kind in [ukHiddenDir, ukHiddenFile] then
      begin
        na := it.Attr and not (faHidden or faSysFile or faReadOnly);
        if FileSetAttr(it.Path, na) = 0 then
        begin
          LogLine(l, 'attr', it.Path, it.Attr, '');
          Inc(Result);
        end
        else if Err = '' then
          Err := Format(_('không đổi được thuộc tính %s'), [it.Path]);
      end;
    l.SaveToFile(LogFile);
  finally
    l.Free;
  end;
end;

function UsbQuarantine(const R: TUsbResult; out LogFile, Err: string): Integer;
var
  l: TStringList;
  it: TUsbFinding;
  qdir, dst: string;
  n: Integer;
  ok: Boolean;
  a, b: TFileStream;
begin
  Result := 0;
  Err := '';
  LogFile := NewLog('quarantine');
  qdir := UsbLogDir + 'quarantine-' + FormatDateTime('yyyymmdd-hhnnss', Now) + PathDelim;
  ForceDirectories(qdir);
  l := TStringList.Create;
  try
    l.Add('# tFolderAudit – ' + _('cách ly') + ' ' + R.Root);
    n := 0;
    for it in R.Items do
      if it.Selected and (it.Kind in [ukFakeLnk, ukAutorun, ukScript]) then
      begin
        Inc(n);
        dst := qdir + IntToStr(n) + '_' + ExtractFileName(it.Path) + '.quarantine';
        FileSetAttr(it.Path, 0);
        // khác ổ (USB → máy): chép rồi xoá
        ok := SysUtils.RenameFile(it.Path, dst);
        if not ok then
        try
          a := TFileStream.Create(it.Path, fmOpenRead or fmShareDenyNone);
          try
            b := TFileStream.Create(dst, fmCreate);
            try
              b.CopyFrom(a, 0);
            finally
              b.Free;
            end;
          finally
            a.Free;
          end;
          ok := SysUtils.DeleteFile(it.Path);
          if not ok then
            SysUtils.DeleteFile(dst);
        except
          ok := False;
        end;
        if ok then
        begin
          LogLine(l, 'move', it.Path, it.Attr, dst);
          Inc(Result);
        end
        else
        begin
          FileSetAttr(it.Path, it.Attr);   // trả lại thuộc tính cũ
          if Err = '' then
            Err := Format(_('không cách ly được %s (đang mở / chỉ đọc)'), [it.Path]);
        end;
      end;
    l.SaveToFile(LogFile);
  finally
    l.Free;
  end;
end;

function UsbUndo(const LogFile: string; out Err: string): Integer;
var
  l: TStringList;
  i: Integer;
  p: TStringArray;
  a, b: TFileStream;
begin
  Result := 0;
  Err := '';
  if not FileExists(LogFile) then
  begin
    Err := _('không thấy nhật ký');
    Exit;
  end;
  l := TStringList.Create;
  try
    l.LoadFromFile(LogFile);
    for i := l.Count - 1 downto 0 do
    begin
      if (l[i] = '') or (l[i][1] = '#') then
        Continue;
      p := l[i].Split([#9]);
      if Length(p) < 4 then
        Continue;
      if p[0] = 'attr' then
      begin
        if FileSetAttr(p[1], StrToIntDef(p[2], 0)) = 0 then
          Inc(Result);
      end
      else if (p[0] = 'move') and FileExists(p[3]) then
      begin
        if FileExists(p[1]) then
        begin
          // chỗ cũ đã có file khác – không ghi đè
          if Err = '' then
            Err := Format(_('đã có file ở %s – giữ bản cách ly'), [p[1]]);
          Continue;
        end;
        if not SysUtils.RenameFile(p[3], p[1]) then
        try
          a := TFileStream.Create(p[3], fmOpenRead);
          try
            b := TFileStream.Create(p[1], fmCreate);
            try
              b.CopyFrom(a, 0);
            finally
              b.Free;
            end;
          finally
            a.Free;
          end;
          SysUtils.DeleteFile(p[3]);
        except
          if Err = '' then
            Err := Format(_('không trả được %s'), [p[1]]);
          Continue;
        end;
        FileSetAttr(p[1], StrToIntDef(p[2], 0));
        Inc(Result);
      end;
    end;
  finally
    l.Free;
  end;
end;

function UsbText(const R: TUsbResult): string;
var
  sb: TStringList;
  it: TUsbFinding;
begin
  sb := TStringList.Create;
  try
    sb.Add(Format(_('Kiểm tra %s: %d mục bị ẩn · %d shortcut giả / autorun / script'), [R.Root, R.Hidden, R.Fake]));
    if R.Infected then
      sb.Add('! ' + _('Có dấu hiệu virus shortcut – khôi phục file bị ẩn, cách ly shortcut giả, rồi quét USB bằng Windows Security.'));
    for it in R.Items do
      sb.Add(Format('  [%s] %s – %s', [UsbKindName(it.Kind), it.Path, it.Detail]));
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function UsbJson(const R: TUsbResult): string;
var
  o, x: TJSONObject;
  a: TJSONArray;
  it: TUsbFinding;
begin
  o := TJSONObject.Create;
  try
    o.Add('root', R.Root);
    o.Add('hidden', R.Hidden);
    o.Add('suspicious', R.Fake);
    o.Add('shortcut_virus_signs', R.Infected);
    a := TJSONArray.Create;
    o.Add('items', a);
    for it in R.Items do
    begin
      x := TJSONObject.Create;
      case it.Kind of
        ukHiddenDir: x.Add('kind', 'hidden_folder');
        ukHiddenFile: x.Add('kind', 'hidden_file');
        ukFakeLnk: x.Add('kind', 'fake_shortcut');
        ukAutorun: x.Add('kind', 'autorun');
      else
        x.Add('kind', 'script');
      end;
      x.Add('path', it.Path);
      x.Add('detail', it.Detail);
      a.Add(x);
      if a.Count >= 500 then
        Break;
    end;
    Result := o.FormatJSON([foSingleLineArray], 1);
  finally
    o.Free;
  end;
end;

function UsbRemovableDrives: TStringArray;
{$IFDEF WINDOWS}
var
  c: Char;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  for c := 'A' to 'Z' do
    if GetDriveTypeW(PWideChar(UnicodeString(c + ':\'))) = DRIVE_REMOVABLE then
      if DirectoryExists(c + ':\') then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := c + ':\';
      end;
  {$ENDIF}
end;

end.
