{ tFolderAudit – kiểm kê dung lượng & phân quyền thư mục (tinsoftware). Bản giao diện.
  Có tham số --scan … thì chạy chế độ dòng lệnh (không mở cửa sổ). }
program tfa;

{$mode objfpc}{$H+}
{$R assets/tfa_assets.res}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils,
  tfa_brand, tfa_cli, tfa_ui, tfa_main, tfa_xtools, tfa_single, tfa_profiles, tkit_browser, tfa_nativehost;

{$R *.res}

function HasTrayArg: Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), '--tray') then
      Exit(True);
end;

function NewWindowPref: Boolean;
var
  st: TAppSettings;
begin
  st := TAppSettings.Create;
  try
    st.Load;
    Result := st.VBool('xmenu.newwin', False);
  finally
    st.Free;
  end;
end;

begin
  // trình duyệt gọi bản giao diện làm chương trình nhận (máy chỉ có tFolderAudit.exe – đăng ký trỏ vào exe này): phục vụ rồi thoát
  if KitIsNativeHostLaunch then
  begin
    NativeHostRun;
    Halt(0);
  end;
  if IsCliMode then
  begin
    ExitCode := RunCli;
    Halt(ExitCode);
  end;
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Title := AppName;
  Application.Initialize;
  // khởi động cùng Windows để theo dõi thư mục: chỉ hiện biểu tượng khay
  if HasTrayArg then
    Application.ShowMainForm := False;
  RegisterBrandFonts;
  // lệnh nhanh từ menu Explorer (sao chép đường dẫn, SHA-256, thuộc tính, xoá thư mục rỗng) – không mở cửa sổ chính
  if RunShellTool then
    Exit;
  // một cửa sổ: đã có tFolderAudit đang chạy (cùng người dùng, cùng mức quyền) → chuyển lệnh sang đó rồi thoát
  if SingleForward(NewWindowPref) then
    Exit;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
