(* tFolderAudit – chế độ dòng lệnh (không mở giao diện) cho Task Scheduler / Windows Server Core.

  tFolderAudit.exe --scan "D:\Data" [--profile "Chi tiết cho IT"] [--html "D:\BaoCao\{name}_{date}.html"]
                   [--pdf "...pdf"] [--csv "...csv"] [--threads 8] [--exclude "node_modules;.git"]
                   [--units "Kế toán;Kinh doanh\*;Dự án\*"]
  tFolderAudit.exe --perm "D:\Data" --html "...html" [--xlsx "...xlsx"] [--csv "...csv"] [--depth 3] [--depth-at "Phong A=4"]
                   [--usermap "users.csv"] [--colors "1=#FCA5A5;2=#93C5FD"] [--show-admins]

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
  Classes, SysUtils, tfa_brand, tfa_fmt, tfa_model, tfa_scan, tfa_profiles, tfa_report, tfa_html, tfa_pdf, tfa_sys, tfa_perm, tfa_permhtml, tfa_permxlsx, tfa_permrisk, tfa_permsnap, tfa_snapshot, tfa_rephead;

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
  for i := 1 to ArgCount do
  begin
    a := ArgStr(i);
    if SameText(a, Name) and (i < ArgCount) then
    begin
      Value := ArgStr(i + 1);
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
  for i := 1 to ArgCount do
    if SameText(ArgStr(i), Name) then
      Exit(True);
  Result := False;
end;

function IsCliMode: Boolean;
var
  v: string;
begin
  Result := ArgValue('--scan', v) or ArgValue('--perm', v) or HasFlag('--help') or HasFlag('-h') or HasFlag('/?') or HasFlag('--version');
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

type
  TCliSay = class
    procedure Msg(const S: string);
  end;

procedure TCliSay.Msg(const S: string);
begin
  Say(S);
end;

{ thông tin đầu / cuối báo cáo từ tham số (giữ nguyên giá trị cũ nếu không có tham số) }
procedure ApplyHeadArgs(var H: TReportHead);
var
  v: string;
begin
  if ArgValue('--title', v) and (v <> '') then
    H.Title := v;
  ArgValue('--subtitle', H.Subtitle);
  ArgValue('--doc-no', H.DocNo);
  ArgValue('--report-date', H.DocDate);
  if ArgValue('--date-style', v) then
    H.DateFmt := StrToIntDef(v, H.DateFmt) mod 3;
  ArgValue('--to', H.Recipient);
  ArgValue('--classif', H.Classif);
  ArgValue('--org', H.Org);
  ArgValue('--author', H.Author);
  ArgValue('--footer', H.Footer);
  if HasFlag('--hide-tech') then
    H.HideTech := True;
  if HasFlag('--clean') then
    H.Clean := True;
end;

function RunPerm(const Path: string): Integer;
var
  opt: TPermOptions;
  m: TPermMatrix;
  outHtml, outCsv, outXlsx, v, root: string;
  sayer: TCliSay;
begin
  Result := 0;
  ArgValue('--html', outHtml);
  ArgValue('--csv', outCsv);
  ArgValue('--xlsx', outXlsx);
  if (outHtml = '') and (outCsv = '') and (outXlsx = '') then
  begin
    Say('Lỗi: cần ít nhất một trong --html, --xlsx, --csv');
    Exit(2);
  end;
  opt := DefaultPermOptions;
  if ArgValue('--depth', v) then
    opt.Depth := StrToIntDef(v, opt.Depth);
  ArgValue('--depth-at', opt.DepthAt);
  ArgValue('--usermap', opt.UserMap);
  ArgValue('--colors', opt.Colors);
  if ArgValue('--exclude', v) then
    opt.Excludes := v;
  if ArgValue('--layout', v) then
    opt.Layout := v;
  ApplyHeadArgs(opt.Head);
  opt.ShowAdmins := HasFlag('--show-admins');
  opt.UseLdap := not HasFlag('--no-ldap');
  if (opt.UserMap <> '') and not FileExists(opt.UserMap) then
  begin
    Say('Lỗi: không có file ' + opt.UserMap);
    Exit(2);
  end;
  root := NormalizeScanPath(Path);
  if not DirectoryExists(root) then
  begin
    Say('Lỗi: không có thư mục ' + root);
    Exit(1);
  end;
  if IsElevated then
    EnableBackupPrivilege;
  Say('Ma trận phân quyền: ' + root + ' (độ sâu ' + IntToStr(opt.Depth) + ')');
  sayer := TCliSay.Create;
  m := nil;
  try
    try
      m := BuildPermMatrix(root, opt, @sayer.Msg);
      Say(Format('Xong: %d thư mục · %d tài khoản · %s', [Length(m.Folders), Length(m.Rows), FmtDuration(m.ElapsedMs)]));
      Say(Format('Ngoại lệ & rủi ro: %d (cao %d · trung bình %d · thấp %d · thông tin %d)', [Length(m.Risks),
        RiskCount(m, rlHigh), RiskCount(m, rlMedium), RiskCount(m, rlLow), RiskCount(m, rlInfo)]));
      // so sánh với lần kiểm tra trước: --compare last (mặc định) | <file .tps> | none
      if not ArgValue('--compare', v) then
        v := 'last';
      if SameText(v, 'last') then
        v := FindPrevPermSnapshot(m)
      else if SameText(v, 'none') then
        v := '';
      if (v <> '') and AttachPermCompare(m, v) then
        Say('So với ' + FmtDate(m.CmpTime) + ': ' + ChangeSummary(m));
      if not HasFlag('--no-history') then
        SavePermSnapshot(m);
      if outHtml <> '' then
      begin
        outHtml := ExpandOutName(outHtml, root);
        ForceDirectories(ExtractFileDir(ExpandFileName(outHtml)));
        WritePermHtml(m, outHtml);
        Say('HTML: ' + outHtml);
      end;
      if outCsv <> '' then
      begin
        outCsv := ExpandOutName(outCsv, root);
        ForceDirectories(ExtractFileDir(ExpandFileName(outCsv)));
        WritePermCsv(m, outCsv);
        Say('CSV:  ' + outCsv);
      end;
      if outXlsx <> '' then
      begin
        outXlsx := ExpandOutName(outXlsx, root);
        ForceDirectories(ExtractFileDir(ExpandFileName(outXlsx)));
        WritePermXlsx(m, outXlsx);
        Say('Excel: ' + outXlsx);
      end;
    except
      on E: Exception do
      begin
        Say('Lỗi: ' + E.Message);
        if HasConsole and (GetEnvironmentVariable('TFA_DEBUG') <> '') then
          DumpExceptionBackTrace(Output);
        Result := 1;
      end;
    end;
  finally
    m.Free;
    sayer.Free;
  end;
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
  Say('                      đặt tên & nhóm: "Ke toan = Phòng Kế toán | Khối Văn phòng"');
  Say('                      có --csv thì ghi thêm <tên>_units.csv');
  Say('  --compare <x>       so sánh với: last (lần quét trước – mặc định) · đường dẫn file .tfs · none');
  Say('  --no-history        không lưu lần quét này vào lịch sử (dùng để so sánh lần sau)');
  Say('  --list-profiles     liệt kê hồ sơ báo cáo');
  Say('');
  Say('Ma trận phân quyền (chỉ đọc, không thay đổi quyền):');
  Say('  tFolderAudit.exe --perm <thư mục> --html <file> [--xlsx <file>] [--csv <file>] [tuỳ chọn]');
  Say('  --xlsx <file>       Excel có màu: ma trận, chú giải, chi tiết, dữ liệu dạng dọc (lọc / pivot)');
  Say('  --depth <n>         số level hiển thị, thư mục gốc = level 1 (mặc định 3)');
  Say('  --depth-at <ds>     độ sâu riêng từng nhánh, VD "Ke toan=4;Du an\2026=5"');
  Say('  --usermap <file>    CSV tài khoản;họ tên;phòng ban – thay tên hiển thị trên báo cáo');
  Say('  --colors <ds>       màu level, VD "1=#FCA5A5;2=#93C5FD;3=#86EFAC"');
  Say('  --show-admins       hiện cả SYSTEM, Administrators, CREATOR OWNER…');
  Say('  --no-ldap           không tra Active Directory (chỉ tên tài khoản & nhóm cục bộ)');
  Say('  --compare <x>       so sánh với lần kiểm tra trước: last (mặc định) · file .tps · none');
  Say('  --no-history        không lưu ảnh chụp quyền lần này');
  Say('');
  Say('Thông tin báo cáo (cả --scan và --perm; --scan mặc định lấy theo hồ sơ):');
  Say('  --title <chữ>       tiêu đề · --subtitle <chữ> phụ đề / kỳ báo cáo');
  Say('  --doc-no <chữ>      số hiệu, VD "BC-{year}-01/CNTT"');
  Say('  --report-date <chữ> ngày báo cáo tự nhập (mặc định: ngày quét)');
  Say('  --date-style <n>    kiểu ngày: 0 dd/mm/yyyy hh:nn · 1 dd/mm/yyyy · 2 Ngày dd tháng mm năm yyyy');
  Say('  --to <chữ>          kính gửi · --classif <chữ> mức độ mật (Nội bộ, Mật…)');
  Say('  --org <chữ>         đơn vị · --author <chữ> người lập · --footer <chữ> chân trang');
  Say('  --hide-tech         ẩn thông tin kỹ thuật (máy, tài khoản chạy, thời gian quét)');
  Say('  --clean             báo cáo sạch: không ghi tên, logo, chân trang tFolderAudit (giữ logo & tên đơn vị)');
  Say('  Mẫu trong các ô chữ: {name} {date} {day} {month} {quarter} {year} {host}');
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
  hd: TReportHead;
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
    if ArgValue('--perm', path) and not HasFlag('--help') then
      Exit(RunPerm(path));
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
    hd := p.Head;
    ApplyHeadArgs(hd);
    p.Title := hd.Title;
    p.Subtitle := hd.Subtitle;
    p.DocNo := hd.DocNo;
    p.DocDate := hd.DocDate;
    p.DateFmt := hd.DateFmt;
    p.Recipient := hd.Recipient;
    p.Classif := hd.Classif;
    p.Org := hd.Org;
    p.Author := hd.Author;
    p.Footer := hd.Footer;
    p.HideTech := hd.HideTech;
    p.Clean := hd.Clean;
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
      // so sánh với lần quét trước (lịch sử lưu trên máy), rồi lưu lần quét này
      if not ArgValue('--compare', v) then
        v := 'last';
      if p.SecCompare and not SameText(v, 'none') then
      begin
        if SameText(v, 'last') then
          v := FindPrevSnapshot(root.FullPath, info.ScanEnd);
        if (v <> '') and AttachCompare(rep, root, v) then
          Say('So với ' + FmtDate(rep.CmpTime) + ': ' + FmtSizeDelta(rep.TotalSize - rep.CmpSize));
      end;
      if not HasFlag('--no-history') and not info.Partial then
        SaveSnapshot(root, rep.Units, info.ScanEnd);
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
