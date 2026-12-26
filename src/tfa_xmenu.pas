{ tFolderAudit – menu chuột phải của Explorer (Windows, HKCU – không cần quyền quản trị, không DLL shell extension).
  Một menu con "t F o l d e r A u d i t ▸" (tên app viết cách chữ – quy tắc chung tKit, KitMenuTitle) trên thư mục, ổ đĩa,
  nền thư mục đang mở và file. Mỗi lệnh là một mục tĩnh (MUIVerb + command) dưới <khoá>\shell\NN_tên – Windows 7 → 11
  (Windows 11: trong "Hiện thêm tuỳ chọn"). Mục tắt được trong Cài đặt › Menu chuột phải (danh sách tắt "xmenu.off").
  Bản cũ (≤ 1.0.22) chỉ có 1 mục "Quét bằng tFolderAudit" – XMenuRefresh tự chuyển sang menu mới khi mở app. }
unit tfa_xmenu;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  TXScope = (xsDir, xsFile);
  TXScopes = set of TXScope;

  TXMenuSub = record
    Key, Caption, Args: string;
    Shield, SepBefore: Boolean;   // Shield = biểu tượng khiên (chạy quyền quản trị)
  end;
  TXMenuSubArray = array of TXMenuSub;

  TXMenuItem = record
    Key: string;       // khoá con (thứ tự theo tên): 01scan…
    Caption: string;
    Args: string;      // tham số sau exe: %P = đường dẫn được chọn ('' = menu con Subs)
    Scopes: TXScopes;
    SepBefore: Boolean;
    Subs: TXMenuSubArray;
  end;
  TXMenuItemArray = array of TXMenuItem;

function XMenuItems: TXMenuItemArray;
function XMenuTitle: string;
{ đã cài (menu mới hoặc mục cũ) }
function XMenuInstalled: Boolean;
{ ghi menu; Off = khoá các mục tắt, ngăn cách "," }
function XMenuInstall(const Off: string): Boolean;
function XMenuRemove: Boolean;
{ mở app: đã cài thì ghi lại (đổi đường dẫn exe của bản portable, chuyển mục cũ "Quét bằng tFolderAudit" sang menu mới) }
procedure XMenuRefresh(const Off: string);

implementation

uses
  {$IFDEF WINDOWS}Windows, Registry,{$ENDIF}
  StrUtils, tfa_brand, tfa_i18n, tkit_link;

const
  XKEY = 'tFolderAudit';   {noi18n}
  {$IFDEF WINDOWS}
  BASES: array[0..3] of string = ('Software\Classes\Directory\shell\', 'Software\Classes\Drive\shell\',
    'Software\Classes\Directory\Background\shell\', 'Software\Classes\*\shell\');
  BASE_SCOPE: array[0..3] of TXScope = (xsDir, xsDir, xsDir, xsFile);
  ECF_SEPARATORBEFORE = $20;
  MENU_REV = 3;   // 3: thoát dấu & trong MUIVerb · tăng khi đổi thứ tự / cấu trúc menu → máy đã cài tự ghi lại khi mở app
  {$ENDIF}

function XMenuTitle: string;
begin
  Result := KitMenuTitle(AppName);
end;

procedure S2(var A: TXMenuSubArray; const K, C, Args: string; Shield, Sep: Boolean);
begin
  SetLength(A, Length(A) + 1);
  A[High(A)].Key := K;
  A[High(A)].Caption := C;
  A[High(A)].Args := Args;
  A[High(A)].Shield := Shield;
  A[High(A)].SepBefore := Sep;
end;

function XMenuItems: TXMenuItemArray;

  procedure A(const K, C, Args: string; Sc: TXScopes; Sep: Boolean = False);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Key := K;
    Result[High(Result)].Caption := C;
    Result[High(Result)].Args := Args;
    Result[High(Result)].Scopes := Sc;
    Result[High(Result)].SepBefore := Sep;
    Result[High(Result)].Subs := nil;
  end;

begin
  Result := nil;
  // thứ tự (đã chốt): xem / phân tích → ai đang mở → phân quyền → đường dẫn & dòng lệnh → thao tác ghi → thiết lập ít dùng.
  // Key giữ cố định (danh sách tắt xmenu.off, --off); thứ tự trong Explorer = thứ tự ở đây (XRegName)
  A('01scan', _('Quét dung lượng'), '"%P"', [xsDir]);
  A('02dup', _('Tìm file trùng lặp'), '"%P" --page dup', [xsDir]);
  A('03growth', _('Tăng trưởng gần đây'), '"%P" --page growth', [xsDir]);
  A('07open', _('Ai đang mở thư mục này'), '"%P" --page openfiles', [xsDir], True);
  A('04access', _('Kiểm tra truy cập…'), '"%P" --page access', [xsDir, xsFile], True);
  A('05perm', _('Ma trận quyền'), '"%P" --page perm', [xsDir]);
  A('06permfix', _('Sao lưu & sửa quyền…'), '"%P" --page permfix', [xsDir]);
  A('09path', _('Sao chép đường dẫn'), '--copy-path "%P"', [xsDir, xsFile], True);
  A('10unc', _('Sao chép đường dẫn mạng (UNC)'), '--copy-unc "%P"', [xsDir, xsFile]);
  A('11hash', _('Mã băm SHA-256…'), '--hash "%P"', [xsFile]);
  // Mở dòng lệnh tại đây ▸ – cmd / PowerShell (pwsh 7 nếu có) / Windows Terminal, thường & quyền quản trị; UNC dùng pushd
  A('15term', _('Mở dòng lệnh tại đây'), '', [xsDir]);
  with Result[High(Result)] do
  begin
    S2(Subs, '1cmd', 'Command Prompt', '--terminal cmd "%P"', False, False);
    S2(Subs, '2ps', 'PowerShell', '--terminal ps "%P"', False, False);
    S2(Subs, '3wt', 'Windows Terminal', '--terminal wt "%P"', False, False);
    S2(Subs, '4cmda', 'Command Prompt (' + _('quản trị') + ')', '--terminal cmd --admin "%P"', True, True);
    S2(Subs, '5psa', 'PowerShell (' + _('quản trị') + ')', '--terminal ps --admin "%P"', True, False);
    S2(Subs, '6wta', 'Windows Terminal (' + _('quản trị') + ')', '--terminal wt --admin "%P"', True, False);
  end;
  A('12attrs', _('Thuộc tính & ngày giờ…'), '--attrs "%P"', [xsDir, xsFile], True);
  A('13copy', _('Sao chép / di chuyển tới…'), '"%P" --page copy', [xsDir]);
  A('14empty', _('Xoá thư mục rỗng…'), '--remove-empty "%P"', [xsDir]);
  A('08canary', _('Đặt file mồi chống mã độc tống tiền…'), '"%P" --page canary', [xsDir], True);
end;

{ tên khoá trong registry: số thứ tự hiện + mã (Explorer xếp mục con theo tên khoá) – VD 04open }
function XRegName(I: Integer; const Key: string): string;
var
  k: string;
begin
  k := Key;
  while (k <> '') and (k[1] in ['0'..'9']) do
    Delete(k, 1, 1);
  Result := Format('%.2d', [I + 1]) + k;
end;

{$IFDEF WINDOWS}
function XSHDeleteKeyW(hkey: HKEY; pszSubKey: PWideChar): LONG; stdcall; external 'shlwapi.dll' name 'SHDeleteKeyW';

procedure DelTree(const Sub: string);
begin
  XSHDeleteKeyW(HKEY_CURRENT_USER, PWideChar(UnicodeString(Sub)));
end;

function ExePath: string;
var
  g: string;
begin
  Result := ParamStr(0);
  // gọi từ bản dòng lệnh (tFolderAudit-cli.exe --explorer-menu on) → menu trỏ tới bản giao diện cạnh đó
  if Pos('-cli', LowerCase(ExtractFileName(Result))) > 0 then
  begin
    g := ExtractFilePath(Result) + 'tFolderAudit.exe';   {noi18n}
    if FileExists(g) then
      Result := g;
  end;
end;

{ MUIVerb: & là phím tắt → chữ & thật phải viết && }
function MuiText(const S: string): string;
begin
  Result := StringReplace(S, '&', '&&', [rfReplaceAll]);
end;

function XMenuInstalled: Boolean;
var
  r: TRegistry;
begin
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    Result := r.KeyExists(BASES[0] + XKEY);
  finally
    r.Free;
  end;
end;

function XMenuRemove: Boolean;
var
  i: Integer;
begin
  for i := 0 to High(BASES) do
    DelTree(BASES[i] + XKEY);
  Result := not XMenuInstalled;
end;

function XMenuInstall(const Off: string): Boolean;
var
  r: TRegistry;
  it: TXMenuItemArray;
  b, i, k: Integer;
  offs, arg, rk: string;
  shown: Boolean;
begin
  Result := True;
  XMenuRemove;   // ghi lại từ đầu – bỏ mục cũ / mục đã tắt
  it := XMenuItems;
  offs := ',' + LowerCase(Off) + ',';
  r := TRegistry.Create(KEY_ALL_ACCESS);
  try
    r.RootKey := HKEY_CURRENT_USER;
    for b := 0 to High(BASES) do
      try
        if not r.OpenKey(BASES[b] + XKEY, True) then
        begin
          Result := False;
          Continue;
        end;
        r.WriteString('MUIVerb', MuiText(XMenuTitle));
        r.WriteString('Icon', '"' + ExePath + '",0');
        r.WriteString('SubCommands', '');
        r.WriteInteger('tfaMenuRev', MENU_REV);
        r.CloseKey;
        shown := False;
        for i := 0 to High(it) do
        begin
          if not (BASE_SCOPE[b] in it[i].Scopes) or (Pos(',' + LowerCase(it[i].Key) + ',', offs) > 0) then
            Continue;
          rk := XRegName(i, it[i].Key);
          if not r.OpenKey(BASES[b] + XKEY + '\shell\' + rk, True) then
            Continue;
          r.WriteString('MUIVerb', MuiText(it[i].Caption));
          // vạch ngăn chỉ khi phía trên đã có mục (menu file ít mục hơn menu thư mục)
          if it[i].SepBefore and shown then
            r.WriteInteger('CommandFlags', ECF_SEPARATORBEFORE);
          shown := True;
          if Length(it[i].Subs) > 0 then
          begin
            // menu con lồng: SubCommands = "" + shell\<lệnh con>
            r.WriteString('SubCommands', '');
            r.CloseKey;
            for k := 0 to High(it[i].Subs) do
            begin
              if not r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\shell\' + it[i].Subs[k].Key, True) then
                Continue;
              r.WriteString('MUIVerb', MuiText(it[i].Subs[k].Caption));
              if it[i].Subs[k].Shield then
                r.WriteString('HasLUAShield', '');
              if it[i].Subs[k].SepBefore then
                r.WriteInteger('CommandFlags', ECF_SEPARATORBEFORE);
              r.CloseKey;
              arg := StringReplace(it[i].Subs[k].Args, '%P', IfThen(b = 2, '%V', '%1'), [rfReplaceAll]);
              if r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\shell\' + it[i].Subs[k].Key + '\command', True) then
              begin
                r.WriteString('', '"' + ExePath + '" ' + arg);
                r.CloseKey;
              end;
            end;
            Continue;
          end;
          r.CloseKey;
          // nền thư mục đang mở: %V · thư mục / ổ / file: %1
          arg := StringReplace(it[i].Args, '%P', IfThen(b = 2, '%V', '%1'), [rfReplaceAll]);
          if r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\command', True) then
          begin
            r.WriteString('', '"' + ExePath + '" ' + arg);
            r.CloseKey;
          end;
        end;
      except
        Result := False;
      end;
  finally
    r.Free;
  end;
end;

procedure XMenuRefresh(const Off: string);
var
  r: TRegistry;
  old, cur, want: string;
  newStyle: Boolean;
begin
  if not XMenuInstalled then
    Exit;
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    old := '';
    cur := '';
    newStyle := False;
    if r.OpenKeyReadOnly(BASES[0] + XKEY) then
    begin
      newStyle := r.ValueExists('SubCommands') and r.ValueExists('tfaMenuRev') and (r.ReadInteger('tfaMenuRev') = MENU_REV);
      cur := r.ReadString('MUIVerb');
      r.CloseKey;
    end;
    if r.OpenKeyReadOnly(BASES[0] + XKEY + '\shell\01scan\command') then
    begin
      old := r.ReadString('');
      r.CloseKey;
    end;
  finally
    r.Free;
  end;
  want := '"' + ExePath + '" "%1"';
  // bản cũ (1 mục "Quét bằng tFolderAudit"), exe dời chỗ, đổi ngôn ngữ / tên menu → ghi lại menu mới
  if not newStyle or (cur <> MuiText(XMenuTitle)) or ((old <> '') and (old <> want)) then
    XMenuInstall(Off);
end;
{$ELSE}
function XMenuInstalled: Boolean;
begin
  Result := False;
end;

function XMenuInstall(const Off: string): Boolean;
begin
  Result := False;
end;

function XMenuRemove: Boolean;
begin
  Result := True;
end;

procedure XMenuRefresh(const Off: string);
begin
end;
{$ENDIF}

end.
