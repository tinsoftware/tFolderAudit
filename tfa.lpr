{ tFolderAudit – kiểm kê dung lượng & phân quyền thư mục (tinsoftware). Bản giao diện.
  Có tham số --scan … thì chạy chế độ dòng lệnh (không mở cửa sổ). }
program tfa;

{$mode objfpc}{$H+}
{$R assets/tfa_assets.res}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils,
  tfa_brand, tfa_cli, tfa_ui, tfa_main;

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

begin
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
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
