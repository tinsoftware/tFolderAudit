{ tFolderAudit-cli – bản dòng lệnh (console) cho script, PowerShell, Task Scheduler, Windows Server Core.
  Cùng lõi quét & báo cáo với tFolderAudit.exe (bản giao diện). }
program tfacli;

{$mode objfpc}{$H+}
{$APPTYPE CONSOLE}
{$DEFINE TFA_CONSOLE}
{$R assets/tfa_assets.res}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, tfa_cli;

begin
  ExitCode := RunCli;
end.
