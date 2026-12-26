{ tFolderAudit – một cửa sổ cho mỗi người dùng (Windows): lệnh mở thẻ từ menu Explorer / tKit Link / mở app lần nữa được chuyển
  sang cửa sổ đang chạy (WM_COPYDATA) thay vì mở thêm cửa sổ – giữ kết quả quét, khay, bẫy mã độc ở một nơi.
  Ngoại lệ (vẫn mở cửa sổ mới): --new-window, --tray, giữ Shift khi bấm, Cài đặt "luôn mở cửa sổ mới" (xmenu.newwin), khác quyền
  (quản trị / thường – khoá riêng theo mức quyền), phiên Windows khác (khoá Local\), TFA_DEMO.
  Lệnh nhanh (sao chép đường dẫn, SHA-256, thuộc tính, xoá thư mục rỗng, mở dòng lệnh) không qua đây – luôn chạy riêng rồi thoát. }
unit tfa_single;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSingleArgsEvent = procedure(const Args: TStringArray) of object;

{ có cửa sổ đang chạy → gửi tham số sang rồi trả True (app này thoát) }
function SingleForward(NewWindowPref: Boolean): Boolean;
{ cửa sổ chính đã có Handle: nhận tham số từ lần mở sau }
procedure SingleRegister(Handle: THandle; OnArgs: TSingleArgsEvent);

implementation

{$IFDEF WINDOWS}
uses
  Windows, Forms, tfa_sys;

const
  TAG = $54464131;   // 'TFA1'

function AllowSetForegroundWindow(dwProcessId: DWORD): BOOL; stdcall; external 'user32.dll';

type
  THandlerHolder = class
    OnArgs: TSingleArgsEvent;
    procedure Deliver(Data: PtrInt);
  end;

var
  GMutex: THandle = 0;
  GMap: THandle = 0;
  GOldProc: LONG_PTR = 0;
  GHolder: THandlerHolder = nil;

function BaseName: string;
begin
  // theo người dùng (Local\ = phiên Windows hiện tại) và mức quyền – quản trị / thường không gửi nhau được (UIPI)
  if IsElevated then
    Result := 'Local\tFolderAudit.ui.adm'   {noi18n}
  else
    Result := 'Local\tFolderAudit.ui.usr';  {noi18n}
end;

function ArgsText: string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to ParamCount do
    Result := Result + ParamStr(i) + #10;
end;

function SingleForward(NewWindowPref: Boolean): Boolean;
var
  i: Integer;
  m: THandle;
  p: PHandle;
  h: HWND;
  cd: COPYDATASTRUCT;
  u: UTF8String;
  pid: DWORD;
  res: DWORD_PTR;
begin
  Result := False;
  if NewWindowPref or (GetKeyState(VK_SHIFT) < 0) or (SysUtils.GetEnvironmentVariable('TFA_DEMO') <> '') then
    Exit;
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), '--new-window') or SameText(ParamStr(i), '--tray') then
      Exit;
  m := OpenFileMappingW(FILE_MAP_READ, False, PWideChar(UnicodeString(BaseName + '.hwnd')));
  if m = 0 then
    Exit;
  h := 0;
  p := MapViewOfFile(m, FILE_MAP_READ, 0, 0, SizeOf(THandle));
  if p <> nil then
  begin
    h := HWND(p^);
    UnmapViewOfFile(p);
  end;
  CloseHandle(m);
  if (h = 0) or not IsWindow(h) then
    Exit;
  pid := 0;
  GetWindowThreadProcessId(h, @pid);
  if pid <> 0 then
    AllowSetForegroundWindow(pid);
  u := UTF8String(ArgsText);
  cd.dwData := TAG;
  cd.cbData := Length(u) + 1;
  cd.lpData := PChar(u);
  res := 0;
  // trả 1 = cửa sổ kia đã nhận; treo / không trả lời trong 5 giây → tự mở cửa sổ mới
  Result := (SendMessageTimeoutW(h, WM_COPYDATA, 0, LPARAM(@cd), SMTO_ABORTIFHUNG, 5000, @res) <> 0) and (res = 1);
end;

procedure THandlerHolder.Deliver(Data: PtrInt);
var
  s: PString;
  a: TStringArray;
begin
  s := PString(Data);
  try
    a := s^.Split([#10], TStringSplitOptions.ExcludeEmpty);
    if Assigned(OnArgs) then
      OnArgs(a);
  finally
    Dispose(s);
  end;
end;

function SingleWndProc(Wnd: HWND; Msg: UINT; WP: WPARAM; LP: LPARAM): LRESULT; stdcall;
var
  cd: PCOPYDATASTRUCT;
  s: PString;
begin
  if (Msg = WM_COPYDATA) and (LP <> 0) then
  begin
    cd := PCOPYDATASTRUCT(LP);
    if (cd^.dwData = TAG) and (GHolder <> nil) then
    begin
      New(s);
      // chỉ đọc đúng cbData byte – bên gửi có thể không kết thúc bằng #0
      if (cd^.lpData <> nil) and (cd^.cbData > 0) then
        SetString(s^, PChar(cd^.lpData), cd^.cbData)
      else
        s^ := '';
      while (s^ <> '') and (s^[Length(s^)] = #0) do
        SetLength(s^, Length(s^) - 1);
      Application.QueueAsyncCall(@GHolder.Deliver, PtrInt(s));   // trả lời ngay, xử lý sau trên luồng giao diện
      Exit(1);
    end;
  end;
  Result := CallWindowProcW(WNDPROC(GOldProc), Wnd, Msg, WP, LP);
end;

procedure SingleRegister(Handle: THandle; OnArgs: TSingleArgsEvent);
var
  p: PHandle;
begin
  if GHolder <> nil then
    Exit;
  GHolder := THandlerHolder.Create;
  GHolder.OnArgs := OnArgs;
  GMutex := CreateMutexW(nil, False, PWideChar(UnicodeString(BaseName + '.lock')));
  if GetLastError = ERROR_ALREADY_EXISTS then
    Exit;   // đã có cửa sổ khác giữ (mở bằng --new-window / Shift) – cửa sổ này không nhận lệnh chuyển sang
  GMap := CreateFileMappingW(INVALID_HANDLE_VALUE, nil, PAGE_READWRITE, 0, SizeOf(THandle),
    PWideChar(UnicodeString(BaseName + '.hwnd')));
  if GMap = 0 then
    Exit;
  p := MapViewOfFile(GMap, FILE_MAP_WRITE, 0, 0, SizeOf(THandle));
  if p <> nil then
  begin
    p^ := Handle;
    UnmapViewOfFile(p);
  end;
  GOldProc := SetWindowLongPtrW(Handle, GWLP_WNDPROC, LONG_PTR(@SingleWndProc));
end;
{$ELSE}
function SingleForward(NewWindowPref: Boolean): Boolean;
begin
  Result := False;
end;

procedure SingleRegister(Handle: THandle; OnArgs: TSingleArgsEvent);
begin
end;
{$ENDIF}

end.
