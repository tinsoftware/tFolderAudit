(* tFolderAudit – chế độ dòng lệnh (không mở giao diện) cho Task Scheduler / Windows Server Core.

  tFolderAudit.exe --scan "D:\Data" [--profile "Chi tiết cho IT"] [--html "D:\BaoCao\{name}_{date}.html"]
                   [--pdf "...pdf"] [--csv "...csv"] [--threads 8] [--exclude "node_modules;.git"]
                   [--units "Kế toán;Kinh doanh\*;Dự án\*"]

  Mẫu trong tên file: {name} tên thư mục · {date} yyyy-mm-dd · {time} hhnn · {host} tên máy.
  Mã thoát: 0 = xong · 1 = lỗi khi quét / ghi báo cáo · 2 = sai tham số. *)
unit tfa_cli;

{$mode objfpc}{$H+}

interface

function IsCliMode: Boolean;
function RunCli: Integer;
function ExpandOutName(const Pattern, ScanPath: string): string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Classes, SysUtils, tfa_brand, tfa_fmt, tfa_model, tfa_scan, tfa_profiles, tfa_report, tfa_html, tfa_pdf, tfa_sys;

var
  HasConsole: Boolean = False;

{$IFDEF WINDOWS}
function XAttachConsole(dwProcessId: DWORD): BOOL; stdcall; external 'kernel32' name 'AttachConsole';
{$ENDIF}

procedure Say(const S: string);
begin
  if HasConsole then
  try
    WriteLn(S);
  except
  end;
end;

function ArgValue(const Name: string; out Value: string): Boolean;
var
  i: Integer;
  a: string;
begin
  Result := False;
  Value := '';
  for i := 1 to ParamCount do
  begin
    a := ParamStr(i);
    if SameText(a, Name) and (i < ParamCount) then
    begin
      Value := ParamStr(i + 1);
      Exit(True);
    end;
    if SameText(Copy(a, 1, Length(Name) + 1), Name + '=') then
    begin
      Value := Copy(a, Length(Name) + 2, MaxInt);
      Exit(True);
    end;
  end;
end;

function HasFlag(const Name: string): Boolean;
var
  i: Integer;
begin
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), Name) then
      Exit(True);
  Result := False;
end;

function IsCliMode: Boolean;
var
  v: string;
begin
  Result := ArgValue('--scan', v) or HasFlag('--help') or HasFlag('-h') or HasFlag('/?') or HasFlag('--version');
end;

function ExpandOutName(const Pattern, ScanPath: string): string;
var
  nm: string;
begin
  nm := ExtractFileName(ExcludeTrailingPathDelimiter(ScanPath));
  if (nm = '') or (Pos(':', nm) > 0) then
    nm := StringReplace(StringReplace(ScanPath, ':', '', [rfReplaceAll]), PathDelim, '', [rfReplaceAll]);
  Result := Pattern;
  Result := StringReplace(Result, '{name}', SafeFileName(nm), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '{date}', FormatDateTime('yyyy-mm-dd', Now), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '{time}', FormatDateTime('hhnn', Now), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '{host}', SafeFileName(MachineName), [rfReplaceAll, rfIgnoreCase]);
end;

procedure Usage;
begin
  Say(AppName + ' ' + AppVersion + ' – ' + AppTagline + ' (' + Developer + ')');
  Say('');
  Say('Cách dùng:');
  Say('  tFolderAudit.exe [thư mục]            mở giao diện và quét thư mục');
  Say('  tFolderAudit.exe --scan <thư mục> [tuỳ chọn]   quét và xuất báo cáo, không mở giao diện');
  Say('');
  Say('Tuỳ chọn:');
  Say('  --profile <tên>     hồ sơ báo cáo (mặc định: hồ sơ đầu tiên)');
  Say('  --html <file>       xuất HTML');
  Say('  --pdf <file>        xuất PDF');
  Say('  --csv <file>        xuất CSV (toàn bộ cây thư mục)');
  Say('  --threads <n>       số luồng quét (mặc định: ổ mạng 12, ổ cục bộ 4)');
  Say('  --exclude <mẫu>     bỏ qua thư mục, VD "node_modules;.git;$RECYCLE.BIN"');
  Say('  --units <danh sách> đơn vị báo cáo (phòng ban…), thư mục tương đối so với gốc, ngăn cách ";"');
  Say('                      * = mọi thư mục con. VD "Ke toan;Kinh doanh\*;Du an\2026\*"');
  Say('                      có --csv thì ghi thêm <tên>_units.csv');
  Say('  --list-profiles     liệt kê hồ sơ báo cáo');
  Say('');
  Say('Mẫu tên file: {name} {date} {time} {host}');
  Say('VD: tFolderAudit.exe --scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf"');
  Say('Mã thoát: 0 xong · 1 lỗi · 2 sai tham số');
  Say('Trong script / PowerShell nên dùng bản dòng lệnh tFolderAudit-cli.exe (chờ chạy xong, trả mã thoát).');
end;

function RunCli: Integer;
var
  path, prof, outHtml, outPdf, outCsv, v, units: string;
  opt: TScanOptions;
  job: TScanJob;
  profiles: TProfileList;
  p: TReportProfile;
  rep: TReport;
  info: TScanInfo;
  root: TDirNode;
  i: Integer;
  lastTick: QWord;
begin
  Result := 0;
  {$IF DEFINED(WINDOWS) AND NOT DEFINED(TFA_CONSOLE)}
  // bản giao diện (GUI): gắn vào cửa sổ dòng lệnh đã gọi nó để in tiến độ (nếu có)
  if XAttachConsole(DWORD(-1)) then
  begin
    StdOutputHandle := GetStdHandle(STD_OUTPUT_HANDLE);
    AssignFile(Output, '');
    Rewrite(Output);
    HasConsole := True;
    Say('');
  end;
  SetConsoleOutputCP(65001);
  {$ELSEIF DEFINED(WINDOWS)}
  SetConsoleOutputCP(65001);
  HasConsole := True;
  {$ELSE}
  HasConsole := True;
  {$ENDIF}
  if HasFlag('--version') then
  begin
    Say(AppName + ' ' + AppVersion);
    Exit(0);
  end;
  profiles := TProfileList.Create;
  try
    profiles.LoadAll;
    if HasFlag('--list-profiles') then
    begin
      for i := 0 to profiles.Count - 1 do
        Say('  ' + profiles[i].Name);
      Exit(0);
    end;
    if not ArgValue('--scan', path) or HasFlag('--help') or HasFlag('-h') or HasFlag('/?') then
    begin
      Usage;
      if HasFlag('--help') or HasFlag('-h') or HasFlag('/?') then
        Exit(0);
      Exit(2);
    end;
    ArgValue('--profile', prof);
    ArgValue('--html', outHtml);
    ArgValue('--pdf', outPdf);
    ArgValue('--csv', outCsv);
    if (outHtml = '') and (outPdf = '') and (outCsv = '') then
    begin
      Say('Lỗi: cần ít nhất một trong --html, --pdf, --csv');
      Exit(2);
    end;
    if prof = '' then
      p := profiles[0]
    else
      p := profiles.Find(prof);
    if p = nil then
    begin
      Say('Lỗi: không có hồ sơ "' + prof + '". Dùng --list-profiles để xem danh sách.');
      Exit(2);
    end;
    if ArgValue('--units', units) then
    begin
      p.SecUnits := Trim(units) <> '';
      p.Units := units;
    end;
    opt := DefaultScanOptions;
    if ArgValue('--threads', v) then
      opt.Threads := StrToIntDef(v, 0);
    ArgValue('--exclude', opt.Excludes);
    if IsElevated then
      EnableBackupPrivilege;
    path := NormalizeScanPath(path);
    Say('Đang quét ' + path + ' …');
    job := TScanJob.Create(path, opt);
    try
      job.Start;
      lastTick := GetTickCount64;
      while not job.Done do
      begin
        Sleep(100);
        if GetTickCount64 - lastTick >= 5000 then
        begin
          lastTick := GetTickCount64;
          Say(Format('  %s file · %s · %s', [FmtInt(job.FilesScanned), FmtSize(job.BytesScanned),
            FmtDuration(job.ElapsedMs)]));
        end;
      end;
      root := job.Root;
      if (dfError in root.Flags) and (root.DirCount = 0) and (root.FileCount = 0) then
      begin
        Say('Lỗi: không đọc được ' + path + ' (' + ErrorText(root.ErrorCode) + ')');
        Exit(1);
      end;
      info.Path := path;
      info.ScanMs := job.ElapsedMs;
      info.Partial := job.Cancelled;
      info.Elevated := IsElevated;
      info.ScanEnd := Now;
      Say(Format('Xong: %s · %s file · %s thư mục · %s', [FmtSize(root.TotalSize), FmtInt(root.TotalFiles),
        FmtInt(root.TotalDirs), FmtDuration(info.ScanMs)]));
      rep := BuildReport(root, p, info);
      try
        try
          if outHtml <> '' then
          begin
            outHtml := ExpandOutName(outHtml, path);
            ForceDirectories(ExtractFileDir(ExpandFileName(outHtml)));
            WriteHtmlReport(rep, outHtml);
            Say('HTML: ' + outHtml);
          end;
          if outPdf <> '' then
          begin
            outPdf := ExpandOutName(outPdf, path);
            ForceDirectories(ExtractFileDir(ExpandFileName(outPdf)));
            WritePdfReport(rep, outPdf);
            Say('PDF:  ' + outPdf);
          end;
          if outCsv <> '' then
          begin
            outCsv := ExpandOutName(outCsv, path);
            ForceDirectories(ExtractFileDir(ExpandFileName(outCsv)));
            WriteCsv(root, outCsv, p.CsvSep);
            Say('CSV:  ' + outCsv);
            if Length(rep.Units) > 0 then
            begin
              v := ChangeFileExt(outCsv, '') + '_units.csv';
              WriteUnitsCsv(rep.Units, v, p.CsvSep);
              Say('CSV:  ' + v);
            end;
          end;
        except
          on E: Exception do
          begin
            Say('Lỗi khi ghi báo cáo: ' + E.Message);
            if HasConsole and (GetEnvironmentVariable('TFA_DEBUG') <> '') then
              DumpExceptionBackTrace(Output);
            Result := 1;
          end;
        end;
      finally
        rep.Free;
      end;
    finally
      job.Free;
    end;
  finally
    profiles.Free;
  end;
end;

end.
