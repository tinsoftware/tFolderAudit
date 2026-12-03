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
  RegisterBrandFonts;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
