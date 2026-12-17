{ tFolderAudit – lệnh chạy nhanh từ menu chuột phải Explorer (t F o l d e r A u d i t ▸), không mở cửa sổ chính:
  --copy-path <p>   sao chép đường dẫn            --copy-unc <p>   sao chép đường dẫn mạng \\máy chủ\chia sẻ\…
  --hash <file>     mã băm SHA-256 (so với mã dán vào)
  --attrs <p>       thuộc tính (Chỉ đọc / Ẩn / Hệ thống / Lưu trữ) & ngày giờ tạo / sửa / truy cập, áp cho cả thư mục con
  --remove-empty <thư mục>   xoá thư mục rỗng bên trong (hỏi lại, liệt kê trước)
  --terminal cmd|ps|wt [--admin] <thư mục>   mở Command Prompt / PowerShell (pwsh 7 nếu có) / Windows Terminal tại thư mục,
                    --admin = quyền quản trị (UAC); đường dẫn mạng \\máy\chia sẻ: cmd dùng pushd (tự gán ổ tạm)
  Gọi từ tfa.lpr sau Application.Initialize – trả True khi đã xử lý (thoát app). }
unit tfa_xtools;

{$mode objfpc}{$H+}

interface

function RunShellTool: Boolean;
{ đường dẫn mạng của một đường dẫn: ổ ánh xạ → UNC; thư mục nằm trong chia sẻ cục bộ → \\máy\chia sẻ\…; còn lại giữ nguyên }
function UncPathOf(const P: string): string;
procedure CopyTextToClipboard(const S: string);

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, Dialogs, Clipbrd, Math, StrUtils, DateUtils, Process,{$IFDEF WINDOWS} ShellApi,{$ENDIF}
  tfa_ui, tfa_i18n, tfa_profiles, tfa_brand, tfa_fmt, tfa_access, tkit_sha256, tfa_sys;

function HasArg(const Name: string): Boolean;
var
  i: Integer;
begin
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), Name) then
      Exit(True);
  Result := False;
end;

{ tham số cuối (đường dẫn) – bỏ dấu " thừa khi Explorer truyền "C:\" }
function LastPathArg: string;
begin
  Result := ParamStr(ParamCount);
  while (Result <> '') and (Result[Length(Result)] = '"') do
    SetLength(Result, Length(Result) - 1);
end;

function ArgOf(const Name: string; out V: string): Boolean;
var
  i: Integer;
begin
  for i := 1 to ParamCount - 1 do
    if SameText(ParamStr(i), Name) then
    begin
      V := ParamStr(i + 1);
      // "C:\" từ Explorer → C:" – bỏ dấu ngoặc kép thừa
      while (V <> '') and (V[Length(V)] = '"') do
        SetLength(V, Length(V) - 1);
      Exit(True);
    end;
  V := '';
  Result := False;
end;

procedure CopyTextToClipboard(const S: string);
{$IFDEF WINDOWS}
var
  u: UnicodeString;
  h: HGLOBAL;
  p: Pointer;
  n: SizeInt;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  // trực tiếp WinAPI: dữ liệu ở lại clipboard sau khi app thoát
  u := UnicodeString(S);
  n := (Length(u) + 1) * SizeOf(WideChar);
  if not OpenClipboard(0) then
    Exit;
  try
    EmptyClipboard;
    h := GlobalAlloc(GMEM_MOVEABLE, n);
    if h = 0 then
      Exit;
    p := GlobalLock(h);
    Move(PWideChar(u)^, p^, n);
    GlobalUnlock(h);
    SetClipboardData(CF_UNICODETEXT, h);
  finally
    CloseClipboard;
  end;
  {$ELSE}
  Clipboard.AsText := S;
  {$ENDIF}
end;

function UncPathOf(const P: string): string;
var
  nm, loc, rest: string;
begin
  Result := MappedToUnc(P);
  if (Result <> P) or (Copy(P, 1, 2) = '\\') then
    Exit;
  if LocalShareOf(P, nm, loc) then
  begin
    rest := Copy(ExcludeTrailingPathDelimiter(P), Length(ExcludeTrailingPathDelimiter(loc)) + 1, MaxInt);
    Result := '\\' + MachineName + '\' + nm + rest;
  end;
end;

{ ---------- SHA-256 ---------- }

type
  THashThread = class(TThread)
  protected
    procedure Execute; override;
  public
    FileName, Hash: string;
  end;

  THashForm = class(TForm)
  private
    FThread: THashThread;
    EdHash, EdCmp: TEdit;
    LblCmp, LblInfo: TLabel;
    Timer: TTimer;
    procedure CmpChange(Sender: TObject);
    procedure CopyClick(Sender: TObject);
    procedure Tick(Sender: TObject);
  public
    constructor CreateFor(const FN: string);
    destructor Destroy; override;
  end;

procedure THashThread.Execute;
begin
  try
    Hash := LowerCase(Sha256File(FileName));
  except
    on E: Exception do
      Hash := '!' + E.Message;
  end;
end;

function Lbl(F: TWinControl; const Cap: string; X, Y, W: Integer): TLabel;
begin
  Result := TLabel.Create(F);
  Result.Parent := F;
  Result.Caption := Cap;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.SetBounds(X, Y, W, S(22));
end;

function Btn(F: TWinControl; const Cap, Icon: string; K: TBtnKind; X, Y: Integer; Click: TNotifyEvent): TTfaButton;
begin
  Result := TTfaButton.Create(F);
  Result.Parent := F;
  Result.Kind := K;
  Result.Caption := Cap;
  Result.Icon := Icon;
  Result.OnClick := Click;
  Result.FitWidth;
  Result.SetBounds(X, Y, Result.Width, S(30));
end;

constructor THashForm.CreateFor(const FN: string);
var
  x, y, w: Integer;
  sz: Int64;
  sr: TSearchRec;
begin
  inherited CreateNew(nil);
  Caption := AppName + ' – SHA-256';
  Position := poScreenCenter;
  BorderStyle := bsDialog;
  Color := clWhite;
  x := S(16);
  w := S(620);
  ClientWidth := w + 2 * x;
  y := S(14);
  sz := 0;
  if FindFirst(FN, faAnyFile, sr) = 0 then
  begin
    sz := sr.Size;
    SysUtils.FindClose(sr);
  end;
  with Lbl(Self, ExtractFileName(FN), x, y, w) do
    Font.Style := [fsBold];
  Inc(y, S(22));
  LblInfo := Lbl(Self, ExtractFileDir(FN) + '  ·  ' + FmtSize(sz), x, y, w);
  LblInfo.Font.Color := ClrMuted;
  Inc(y, S(30));
  Lbl(Self, 'SHA-256', x, y, w);
  Inc(y, S(22));
  EdHash := TEdit.Create(Self);
  EdHash.Parent := Self;
  EdHash.ReadOnly := True;
  EdHash.Font.Name := 'Consolas';
  EdHash.Text := _('Đang tính…');
  EdHash.SetBounds(x, y, w - S(110), S(28));
  Btn(Self, _('Sao chép'), 'copy', bkLight, x + w - S(100), y - S(1), @CopyClick);
  Inc(y, S(40));
  Lbl(Self, _('So với mã băm (dán mã nhà cung cấp đưa vào đây)'), x, y, w);
  Inc(y, S(22));
  EdCmp := TEdit.Create(Self);
  EdCmp.Parent := Self;
  EdCmp.Font.Name := 'Consolas';
  EdCmp.SetBounds(x, y, w, S(28));
  EdCmp.OnChange := @CmpChange;
  Inc(y, S(34));
  LblCmp := Lbl(Self, '', x, y, w);
  LblCmp.Font.Style := [fsBold];
  Inc(y, S(30));
  ClientHeight := y + S(6);
  FThread := THashThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.FileName := FN;
  FThread.Start;
  Timer := TTimer.Create(Self);
  Timer.Interval := 200;
  Timer.OnTimer := @Tick;
end;

destructor THashForm.Destroy;
begin
  if FThread <> nil then
  begin
    FThread.WaitFor;
    FThread.Free;
  end;
  inherited Destroy;
end;

procedure THashForm.Tick(Sender: TObject);
begin
  if (FThread = nil) or not FThread.Finished then
    Exit;
  Timer.Enabled := False;
  if Copy(FThread.Hash, 1, 1) = '!' then
    EdHash.Text := _('Không đọc được file: ') + Copy(FThread.Hash, 2, MaxInt)
  else
    EdHash.Text := FThread.Hash;
  CmpChange(nil);
end;

procedure THashForm.CmpChange(Sender: TObject);
var
  c: string;
begin
  c := LowerCase(Trim(StringReplace(EdCmp.Text, ' ', '', [rfReplaceAll])));
  if c = '' then
    LblCmp.Caption := ''
  else if not FThread.Finished then
    LblCmp.Caption := _('Đang tính…')
  else if c = EdHash.Text then
  begin
    LblCmp.Caption := _('✓ KHỚP – file nguyên vẹn');
    LblCmp.Font.Color := ClrOk;
  end
  else
  begin
    LblCmp.Caption := _('✗ KHÔNG KHỚP – file khác với mã đã cho (tải lỗi, bị sửa hoặc sai phiên bản)');
    LblCmp.Font.Color := ClrDanger;
  end;
end;

procedure THashForm.CopyClick(Sender: TObject);
begin
  if (FThread <> nil) and FThread.Finished then
    CopyTextToClipboard(EdHash.Text);
end;

{ ---------- thuộc tính & ngày giờ ---------- }

type
  TAttrForm = class(TForm)
  private
    FPath: string;
    FDir: Boolean;
    ChkR, ChkH, ChkS, ChkA, ChkTree: TCheckBox;
    EdC, EdM, EdA: TEdit;
    LblMsg: TLabel;
    FR0, FH0, FS0, FA0: Boolean;      // trạng thái ban đầu – chỉ đổi mục người dùng sửa
    FC0, FM0, FAc0: string;
    procedure ApplyClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
  public
    constructor CreateFor(const P: string);
  end;

function DtText(D: TDateTime): string;
begin
  if D <= 0 then
    Result := ''
  else
    Result := FormatDateTime('dd"/"mm"/"yyyy hh":"nn":"ss', D);
end;

function TextDt(const S: string; out D: TDateTime): Boolean;
var
  a: TStringArray;
  dd, mm, yy, h, n, sec: Integer;
begin
  D := 0;
  a := Trim(S).Replace('/', ' ').Replace(':', ' ').Replace('-', ' ').Split([' '], TStringSplitOptions.ExcludeEmpty);
  Result := False;
  if Length(a) < 3 then
    Exit;
  dd := StrToIntDef(a[0], 0);
  mm := StrToIntDef(a[1], 0);
  yy := StrToIntDef(a[2], 0);
  h := 0;
  n := 0;
  sec := 0;
  if Length(a) > 3 then h := StrToIntDef(a[3], 0);
  if Length(a) > 4 then n := StrToIntDef(a[4], 0);
  if Length(a) > 5 then sec := StrToIntDef(a[5], 0);
  Result := TryEncodeDateTime(yy, mm, dd, h, n, sec, 0, D);
end;

{$IFDEF WINDOWS}
function FtToDt(const F: TFileTime): TDateTime;
var
  st: TSystemTime;
  lf: TFileTime;
begin
  Result := 0;
  if FileTimeToLocalFileTime(F, lf) and FileTimeToSystemTime(lf, st) then
    Result := SystemTimeToDateTime(st);
end;

function DtToFt(D: TDateTime; out F: TFileTime): Boolean;
var
  st: TSystemTime;
  lf: TFileTime;
begin
  DateTimeToSystemTime(D, st);
  Result := SystemTimeToFileTime(st, lf) and LocalFileTimeToFileTime(lf, F);
end;

function GetTimes(const P: string; out C, M, A: TDateTime): Boolean;
var
  d: WIN32_FILE_ATTRIBUTE_DATA;
begin
  C := 0;
  M := 0;
  A := 0;
  Result := GetFileAttributesExW(PWideChar(UnicodeString(P)), GetFileExInfoStandard, @d);
  if Result then
  begin
    C := FtToDt(d.ftCreationTime);
    M := FtToDt(d.ftLastWriteTime);
    A := FtToDt(d.ftLastAccessTime);
  end;
end;

function SetTimes(const P: string; C, M, A: TDateTime): Boolean;
var
  h: THandle;
  fc, fm, fa: TFileTime;
  pc, pm, pa: PFileTime;
begin
  h := CreateFileW(PWideChar(UnicodeString(P)), FILE_WRITE_ATTRIBUTES, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
    nil, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit(False);
  pc := nil;
  pm := nil;
  pa := nil;
  if (C > 0) and DtToFt(C, fc) then pc := @fc;
  if (M > 0) and DtToFt(M, fm) then pm := @fm;
  if (A > 0) and DtToFt(A, fa) then pa := @fa;
  Result := SetFileTime(h, pc, pa, pm);
  CloseHandle(h);
end;
{$ELSE}
function GetTimes(const P: string; out C, M, A: TDateTime): Boolean;
var
  sr: TSearchRec;
begin
  C := 0;
  A := 0;
  M := 0;
  Result := FindFirst(ExcludeTrailingPathDelimiter(P), faAnyFile or faDirectory, sr) = 0;
  if Result then
  begin
    M := sr.TimeStamp;
    SysUtils.FindClose(sr);
  end;
end;

function SetTimes(const P: string; C, M, A: TDateTime): Boolean;
begin
  Result := (M <= 0) or (FileSetDate(P, DateTimeToFileDate(M)) = 0);
end;
{$ENDIF}

constructor TAttrForm.CreateFor(const P: string);
var
  x, y, w, at: Integer;
  c, m, a: TDateTime;

  function Chk(const Cap: string; X0: Integer; On: Boolean): TCheckBox;
  begin
    Result := TCheckBox.Create(Self);
    Result.Parent := Self;
    Result.Caption := Cap;
    Result.Checked := On;
    Result.SetBounds(X0, y, S(150), S(24));
  end;

  function Ed(const Cap: string; D: TDateTime): TEdit;
  begin
    Lbl(Self, Cap, x, y + S(4), S(170));
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.Text := DtText(D);
    Result.TextHint := 'dd/mm/yyyy hh:nn:ss';
    Result.SetBounds(x + S(175), y, S(220), S(28));
    Inc(y, S(34));
  end;

begin
  inherited CreateNew(nil);
  FPath := ExcludeTrailingPathDelimiter(P);
  if (Length(FPath) = 2) and (FPath[2] = ':') then
    FPath := FPath + '\';
  FDir := DirectoryExists(FPath);
  Caption := AppName + ' – ' + _('Thuộc tính & ngày giờ');
  Position := poScreenCenter;
  BorderStyle := bsDialog;
  Color := clWhite;
  x := S(16);
  w := S(520);
  ClientWidth := w + 2 * x;
  y := S(14);
  with Lbl(Self, FPath, x, y, w) do
    Font.Style := [fsBold];
  Inc(y, S(32));
  {$IFDEF WINDOWS}
  at := Integer(GetFileAttributesW(PWideChar(UnicodeString(FPath))));
  if at = -1 then
    at := 0;
  {$ELSE}
  at := 0;
  {$ENDIF}
  Lbl(Self, _('Thuộc tính'), x, y, w).Font.Style := [fsBold];
  Inc(y, S(24));
  ChkR := Chk(_('Chỉ đọc'), x, (at and faReadOnly) <> 0);
  ChkH := Chk(_('Ẩn'), x + S(130), (at and faHidden) <> 0);
  ChkS := Chk(_('Hệ thống'), x + S(230), (at and faSysFile) <> 0);
  ChkA := Chk(_('Lưu trữ'), x + S(360), (at and faArchive) <> 0);
  {$IFNDEF WINDOWS}
  ChkR.Enabled := False; ChkH.Enabled := False; ChkS.Enabled := False; ChkA.Enabled := False;
  {$ENDIF}
  Inc(y, S(36));
  Lbl(Self, _('Ngày giờ (để trống = giữ nguyên)'), x, y, w).Font.Style := [fsBold];
  Inc(y, S(26));
  GetTimes(FPath, c, m, a);
  EdC := Ed(_('Tạo lúc'), c);
  EdM := Ed(_('Sửa lúc'), m);
  EdA := Ed(_('Truy cập lúc'), a);
  FR0 := ChkR.Checked;
  FH0 := ChkH.Checked;
  FS0 := ChkS.Checked;
  FA0 := ChkA.Checked;
  FC0 := EdC.Text;
  FM0 := EdM.Text;
  FAc0 := EdA.Text;
  {$IFNDEF WINDOWS}
  EdC.Enabled := False; EdA.Enabled := False;
  {$ENDIF}
  ChkTree := TCheckBox.Create(Self);
  ChkTree.Parent := Self;
  ChkTree.Caption := _('Áp dụng cho mọi thư mục con và file bên trong');
  ChkTree.Visible := FDir;
  ChkTree.SetBounds(x, y, w, S(24));
  if FDir then
    Inc(y, S(32));
  LblMsg := Lbl(Self, '', x, y, w);
  LblMsg.Height := S(40);
  Inc(y, S(44));
  Btn(Self, _('Áp dụng'), 'check', bkPrimary, x, y, @ApplyClick);
  Btn(Self, _('Đóng'), 'x', bkLight, x + S(130), y, @CloseClick);
  ClientHeight := y + S(44);
end;

procedure TAttrForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TAttrForm.ApplyClick(Sender: TObject);
var
  c, m, a: TDateTime;
  ok, fail: Integer;
  {$IFDEF WINDOWS}
  setA, clrA: DWORD;
  {$ENDIF}

  function ParseOr(E: TEdit; const Orig: string; out D: TDateTime): Boolean;
  begin
    D := 0;
    // không sửa ô (giữ giá trị đọc lúc mở) = giữ nguyên ngày giờ của từng mục
    Result := (Trim(E.Text) = '') or (E.Text = Orig) or TextDt(E.Text, D);
    if not Result then
      E.SetFocus;
  end;

  procedure One(const P: string);
  {$IFDEF WINDOWS}
  var
    cur: DWORD;
  {$ENDIF}
  begin
    {$IFDEF WINDOWS}
    cur := GetFileAttributesW(PWideChar(UnicodeString(P)));
    if cur <> INVALID_FILE_ATTRIBUTES then
      cur := (cur and not clrA) or setA;
    if (cur = INVALID_FILE_ATTRIBUTES) or (((setA or clrA) <> 0) and not SetFileAttributesW(PWideChar(UnicodeString(P)), cur)) then
    begin
      Inc(fail);
      Exit;
    end;
    {$ENDIF}
    if ((c = 0) and (m = 0) and (a = 0)) or SetTimes(P, c, m, a) then
      Inc(ok)
    else
      Inc(fail);
  end;

  procedure Walk(const D: string);
  var
    sr: TSearchRec;
  begin
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        One(IncludeTrailingPathDelimiter(D) + sr.Name);
        if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name);
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  if not ParseOr(EdC, FC0, c) or not ParseOr(EdM, FM0, m) or not ParseOr(EdA, FAc0, a) then
  begin
    LblMsg.Caption := _('Ngày giờ không đúng dạng dd/mm/yyyy hh:nn:ss.');
    LblMsg.Font.Color := ClrDanger;
    Exit;
  end;
  {$IFDEF WINDOWS}
  // chỉ bật / tắt thuộc tính người dùng đổi so với lúc mở – thuộc tính khác của từng mục giữ nguyên
  setA := 0;
  clrA := 0;
  if ChkR.Checked <> FR0 then
    if ChkR.Checked then setA := setA or FILE_ATTRIBUTE_READONLY else clrA := clrA or FILE_ATTRIBUTE_READONLY;
  if ChkH.Checked <> FH0 then
    if ChkH.Checked then setA := setA or FILE_ATTRIBUTE_HIDDEN else clrA := clrA or FILE_ATTRIBUTE_HIDDEN;
  if ChkS.Checked <> FS0 then
    if ChkS.Checked then setA := setA or FILE_ATTRIBUTE_SYSTEM else clrA := clrA or FILE_ATTRIBUTE_SYSTEM;
  if ChkA.Checked <> FA0 then
    if ChkA.Checked then setA := setA or FILE_ATTRIBUTE_ARCHIVE else clrA := clrA or FILE_ATTRIBUTE_ARCHIVE;
  {$ENDIF}
  ok := 0;
  fail := 0;
  Screen.Cursor := crHourGlass;
  try
    One(FPath);
    if FDir and ChkTree.Checked then
      Walk(FPath);
  finally
    Screen.Cursor := crDefault;
  end;
  LblMsg.Caption := Format(_('Đã áp dụng cho %s mục'), [FmtInt(ok)]) +
    IfThen(fail > 0, ' · ' + Format(_('%s mục không đổi được (thiếu quyền / đang mở)'), [FmtInt(fail)]), '');
  if fail > 0 then
    LblMsg.Font.Color := ClrWarn
  else
    LblMsg.Font.Color := ClrOk;
end;

{ ---------- xoá thư mục rỗng ---------- }

procedure RemoveEmpty(const Root: string);
var
  list: TStringList;
  i, done: Integer;
  r, msg: string;

  { True = thư mục rỗng hẳn (chỉ chứa thư mục rỗng) – thêm vào list theo thứ tự con trước cha }
  function Scan(const D: string; IsRoot: Boolean): Boolean;
  var
    sr: TSearchRec;
    empty: Boolean;
  begin
    empty := True;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        begin
          if not Scan(IncludeTrailingPathDelimiter(D) + sr.Name, False) then
            empty := False;
        end
        else
          empty := False;   // file (kể cả desktop.ini, Thumbs.db) hoặc liên kết → giữ
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
    if empty and not IsRoot then
      list.Add(D);
    Result := empty;
  end;

begin
  r := ExcludeTrailingPathDelimiter(Root);
  if (Length(r) = 2) and (r[2] = ':') then
    r := r + '\';
  list := TStringList.Create;
  try
    Scan(r, True);
    if list.Count = 0 then
    begin
      MessageDlg(AppName, Format(_('Không có thư mục rỗng nào trong %s.'), [r]), mtInformation, [mbOK], 0);
      Exit;
    end;
    msg := '';
    for i := 0 to Min(list.Count - 1, 14) do
      msg := msg + '• ' + Copy(list[i], Length(IncludeTrailingPathDelimiter(r)) + 1, MaxInt) + LineEnding;
    if list.Count > 15 then
      msg := msg + Format(_('… và %d thư mục khác'), [list.Count - 15]) + LineEnding;
    if MessageDlg(AppName, Format(_('Xoá %d thư mục rỗng trong %s?'), [list.Count, r]) + LineEnding + LineEnding + msg +
      LineEnding + _('Chỉ xoá thư mục không chứa file nào (thư mục có desktop.ini / Thumbs.db được giữ).'),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    done := 0;
    for i := 0 to list.Count - 1 do   // con trước cha
      if RemoveDir(list[i]) then
        Inc(done);
    MessageDlg(AppName, Format(_('Đã xoá %d / %d thư mục rỗng.'), [done, list.Count]), mtInformation, [mbOK], 0);
  finally
    list.Free;
  end;
end;

{ ---------- mở dòng lệnh tại thư mục ---------- }

function FindExe(const N: string): string;
begin
  Result := ExeSearch(N, SysUtils.GetEnvironmentVariable('PATH'));
  {$IFDEF WINDOWS}
  if (Result = '') and (N = 'wt.exe') then
  begin
    // Windows Terminal là app execution alias trong %LOCALAPPDATA%\Microsoft\WindowsApps
    Result := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('LOCALAPPDATA')) + 'Microsoft\WindowsApps\wt.exe';
    if not FileExists(Result) then
      Result := '';
  end;
  {$ENDIF}
end;

procedure OpenTerminal(const Kind, Dir: string; Admin: Boolean);
var
  d, exe, prm: string;
  k: string;
  {$IFDEF WINDOWS}
  r: HINST;
  {$ENDIF}
begin
  d := ExcludeTrailingPathDelimiter(Dir);
  if (Length(d) = 2) and (d[2] = ':') then
    d := d + '\';
  if not DirectoryExists(d) then
    d := ExtractFileDir(d);
  k := LowerCase(Kind);
  {$IFDEF WINDOWS}
  if (k = 'wt') and (FindExe('wt.exe') = '') then
    k := 'ps';   // chưa có Windows Terminal → PowerShell
  if k = 'cmd' then
  begin
    exe := 'cmd.exe';
    // pushd: đường dẫn mạng \\máy\chia sẻ cũng vào được (cmd tự gán một ổ tạm); /d đổi cả ổ
    prm := '/k pushd "' + d + '"';
  end
  else if k = 'wt' then
  begin
    exe := FindExe('wt.exe');
    // "C:\" → "C:\." (dấu \" cuối bị hiểu là ngoặc kép)
    prm := '-d "' + IfThen(d[Length(d)] = '\', d + '.', d) + '"';
  end
  else
  begin
    exe := FindExe('pwsh.exe');
    if exe = '' then
      exe := 'powershell.exe';
    prm := '-NoExit -NoLogo -Command "Set-Location -LiteralPath ''' + StringReplace(d, '''', '''''', [rfReplaceAll]) + '''"';
  end;
  r := ShellExecuteW(0, PWideChar(UnicodeString(IfThen(Admin, 'runas', 'open'))), PWideChar(UnicodeString(exe)),
    PWideChar(UnicodeString(prm)), PWideChar(UnicodeString(IfThen(Copy(d, 1, 2) = '\\', '', d))), SW_SHOWNORMAL);
  if (r <= 32) and (r <> 1223 {ERROR_CANCELLED – người dùng bấm Không ở UAC}) then
    MessageDlg(AppName, Format(_('Không mở được %s (mã %d).'), [exe, PtrInt(r)]), mtError, [mbOK], 0);
  {$ELSE}
  exe := FindExe('x-terminal-emulator');
  if exe = '' then
    exe := FindExe('gnome-terminal');
  if exe = '' then
  begin
    MessageDlg(AppName, _('Không tìm thấy chương trình dòng lệnh (terminal) trên máy này.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  with TProcess.Create(nil) do
  try
    Executable := exe;
    CurrentDirectory := d;
    Options := [];
    Execute;
  finally
    Free;
  end;
  {$ENDIF}
end;

{ ---------- vào ---------- }

function RunShellTool: Boolean;
var
  v: string;
  st: TAppSettings;
  f: TForm;
begin
  Result := False;
  if not (ArgOf('--copy-path', v) or ArgOf('--copy-unc', v) or ArgOf('--hash', v) or ArgOf('--attrs', v) or
    ArgOf('--remove-empty', v) or ArgOf('--terminal', v)) then
    Exit;
  Result := True;
  st := TAppSettings.Create;
  try
    st.Load;
    UiZoom := st.UiZoom;
    I18nInit(st.Lang);
  finally
    st.Free;
  end;
  if ArgOf('--copy-path', v) then
    CopyTextToClipboard(ExcludeTrailingPathDelimiter(v))
  else if ArgOf('--copy-unc', v) then
    CopyTextToClipboard(UncPathOf(ExcludeTrailingPathDelimiter(v)))
  else if ArgOf('--hash', v) then
  begin
    if DirectoryExists(v) then
    begin
      MessageDlg(AppName, _('Mã băm SHA-256 chỉ tính cho file – với thư mục dùng So sánh thư mục / danh mục SHA-256.'),
        mtInformation, [mbOK], 0);
      Exit;
    end;
    f := THashForm.CreateFor(v);
    try
      f.ShowModal;
    finally
      f.Free;
    end;
  end
  else if ArgOf('--attrs', v) then
  begin
    f := TAttrForm.CreateFor(v);
    try
      f.ShowModal;
    finally
      f.Free;
    end;
  end
  else if ArgOf('--remove-empty', v) then
    RemoveEmpty(v)
  else if ArgOf('--terminal', v) then
    OpenTerminal(v, LastPathArg, HasArg('--admin'));
end;

end.
