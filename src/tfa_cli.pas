(* tFolderAudit – chế độ dòng lệnh (không mở giao diện) cho Task Scheduler / Windows Server Core.

  tFolderAudit.exe --scan "D:\Data" [--profile "Chi tiết cho IT"] [--html "D:\BaoCao\{name}_{date}.html"]
                   [--pdf "...pdf"] [--csv "...csv"] [--threads 8] [--exclude "node_modules;.git"]
                   [--units "Kế toán;Kinh doanh\*;Dự án\*"]
  tFolderAudit.exe --perm "D:\Data" --html "...html" [--xlsx "...xlsx"] [--csv "...csv"] [--depth 3] [--depth-at "Phong A=4"]
                   [--usermap "users.csv"] [--colors "1=#FCA5A5;2=#93C5FD"] [--show-admins]
  tFolderAudit.exe --mkdirs "Năm mới theo phòng ban" --root "D:\Data" [--data "ds.csv"] [--dry-run] [--no-accent]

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
  Classes, SysUtils, tfa_brand, tfa_fmt, tfa_model, tfa_scan, tfa_profiles, tfa_report, tfa_html, tfa_pdf, tfa_sys, tfa_perm, tfa_permhtml, tfa_permxlsx, tfa_permrisk, tfa_permsnap, tfa_snapshot, tfa_rephead, tfa_permview, tfa_permprof, tfa_style, tfa_split, Math, tfa_i18n, tfa_dup, tfa_dupname, tfa_dupreport, tfa_combo, tfa_mkdir, tfa_sec, tfa_vol, tfa_server, tfa_update, tfa_permcode, tfa_treetxt, tfa_find, tfa_manifest, tfa_cmpdir, tfa_cmpdel, tfa_dupact, tfa_copy, tfa_organize, tfa_pro, tfa_sources, tfa_alerts, tfa_mail, tfa_remote, tfa_cliguide, tfa_userguide, tfa_license, tfa_jobs, tfa_ftype, tfa_mcp, tfa_kitlink, tkit_link, tkit_smart, tfa_diskhealth, tfa_mcpclients, tfa_recycle, tfa_usbfix, tfa_permfix, tfa_quickfind, tfa_access, tfa_tempaccess, tfa_growth, tfa_handover, tfa_migrate, tfa_cost, tfa_review, tfa_canary, tkit_license, tfa_xmenu, tkit_browser, IniFiles, StrUtils;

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

function ArgValue(const Name: string; out Value: string): Boolean; forward;

{ chỉ ghi đè khi có tham số – giữ giá trị của hồ sơ khi không truyền }
procedure ArgSet(const Name: string; var Target: string);
var
  v: string;
begin
  if ArgValue(Name, v) then
    Target := v;
end;

{ có tham số (dạng "--tên" hoặc "--tên=giá trị") }
function HasOpt(const Name: string): Boolean;
var
  i: Integer;
begin
  for i := 1 to ArgCount do
    if SameText(ArgStr(i), Name) or SameText(Copy(ArgStr(i), 1, Length(Name) + 1), Name + '=') then
      Exit(True);
  Result := False;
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
  Result := ArgValue('--scan', v) or ArgValue('--perm', v) or ArgValue('--mkdirs', v) or ArgValue('--compare-dirs', v) or ArgValue('--verify', v) or ArgValue('--copy', v) or ArgValue('--copy-job', v) or ArgValue('--undo-copy', v) or ArgValue('--undo-quarantine', v) or ArgValue('--organize', v) or ArgValue('--organize-folder', v) or ArgValue('--organize-watch', v) or ArgValue('--undo-organize', v) or ArgValue('--sources', v) or ArgValue('--import-sources', v) or HasFlag('--list-sources') or ArgValue('--job', v) or HasFlag('--list-jobs') or HasFlag('--mail-test') or HasFlag('--mail-login') or ArgValue('--mail-via', v) or HasFlag('--guide') or HasFlag('--user-guide') or HasFlag('--license') or HasFlag('--machine-id') or ArgValue('--activate', v) or HasFlag('--deactivate') or HasFlag('--remote-list') or ArgValue('--remote-save', v) or ArgValue('--remote-delete', v) or ArgValue('--remote-test', v) or HasFlag('--serve') or HasFlag('--mcp') or HasFlag('--mcp-config') or HasFlag('--mcp-clients') or ArgValue('--mcp-install', v) or ArgValue('--mcp-uninstall', v) or HasFlag('--capabilities') or ArgValue('--find-app', v) or HasOpt('--browser-status') or HasOpt('--browser-install') or HasOpt('--browser-uninstall') or HasFlag('--disk-health') or HasFlag('--recycle-bin') or HasFlag('--empty-recycle-bin') or ArgValue('--usb-check', v) or ArgValue('--usb-fix', v) or ArgValue('--usb-undo', v) or ArgValue('--perm-backup', v) or ArgValue('--perm-restore', v) or ArgValue('--perm-fix', v) or ArgValue('--quick-find', v) or ArgValue('--access-check', v) or ArgValue('--grant', v) or HasOpt('--temp-access-list') or ArgValue('--temp-access-revoke', v) or HasOpt('--temp-access-due') or ArgValue('--recent-growth', v) or ArgValue('--handover', v) or HasOpt('--migrate-check') or HasOpt('--migrate-verify') or HasOpt('--cost-set') or HasOpt('--access-review') or HasOpt('--access-review-list') or HasOpt('--access-review-import') or HasOpt('--access-review-apply') or HasOpt('--access-review-minutes') or HasOpt('--canary-place') or HasOpt('--canary-remove') or HasOpt('--canary-check') or HasOpt('--canary-watch') or HasOpt('--canary-list') or HasOpt('--canary-rearm') or HasOpt('--explorer-menu') or HasFlag('--help') or HasFlag('-h') or HasFlag('/?') or HasFlag('--version') or HasFlag('--check-update') or HasFlag('--update');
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
  Result := StringReplace(Result, '{host}', SafeFileName(MachineName), [rfReplaceAll, rfIgnoreCase]);  // đường dẫn đầy đủ: tên trần "f.csv" → thư mục hiện tại (ForceDirectories('') văng lỗi)
  if Result <> '' then
    Result := ExpandFileName(Result);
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
  begin
    H.Clean := ProAllowed(pfCleanReport);
    if not H.Clean then
      Say(ProLockedMsg(pfCleanReport));
  end;
end;

{ --with-size: quét dung lượng thư mục gốc rồi ghi dung lượng (cả nhánh) dưới tên từng thư mục của ma trận }
procedure PermAttachScan(M: TPermMatrix);
var
  job: TScanJob;
  sopt: TScanOptions;
  v: string;
begin
  sopt := DefaultScanOptions;
  if ArgValue('--threads', v) then
    sopt.Threads := StrToIntDef(v, 0);
  ArgSet('--exclude', sopt.Excludes);
  Say(_('Đang quét dung lượng ') + M.Root + ' …');
  job := TScanJob.Create(M.Root, sopt);
  try
    job.Start;
    while not job.Done do
      Sleep(100);
    if AttachPermSizes(M, job.Root, Now) then
      Say(_('Dung lượng: ') + FmtSize(job.Root.TotalSize) + ' · ' + FmtDuration(job.ElapsedMs));
    // M chỉ giữ số liệu – cây quét được giải phóng cùng job
  finally
    job.Free;
  end;
end;

{ ghi kết quả cho lần chạy theo lịch (--run-info): số cảnh báo, số cảnh báo cần báo, đã gửi thư, ghi chú }
procedure WriteRunInfo(Alerts, NewAlerts: Integer; Mailed: Boolean; const Note: string);
var
  f: string;
  ini: TIniFile;
begin
  if not ArgValue('--run-info', f) or (f = '') then
    Exit;
  ForceDirectories(ExtractFileDir(ExpandFileName(f)));
  ini := TIniFile.Create(f);
  try
    ini.WriteInteger('run', 'Alerts', Alerts);
    ini.WriteInteger('run', 'NewAlerts', NewAlerts);
    ini.WriteBool('run', 'Mailed', Mailed);
    if Note <> '' then
      ini.WriteString('run', 'Note', Note);
  finally
    ini.Free;
  end;
end;

{ cảnh báo phân quyền (lịch Kiểm tra quyền): rủi ro mức cao / trung bình + thay đổi so với lần kiểm tra trước;
  chống gửi lặp như cảnh báo dung lượng. Files = báo cáo đã ghi. }
procedure PermAlertsMail(M: TPermMatrix; const Root: string; const Files: array of string; var Code: Integer);
var
  ac: TAlertCfg;
  a: TAlertArray;
  mode: TMailMode;
  mc: TMailCfg;
  v, scope, subj, txt, err, f: string;
  i, nNotify: Integer;
  r: TPermRisk;
  resolved: TStringList;
  att: TStringArray;
  sent, linkOnly, noFiles, crit: Boolean;
  x: TAlert;
  lv: TAlertLevel;
begin
  mode := mmNever;
  if HasFlag('--mail') then
  begin
    ArgValue('--mail', v);
    if Copy(v, 1, 2) = '--' then
      v := '';
    if not MailModeFromText(v, mode) then
      mode := mmAlways;
  end;
  if (mode = mmNever) and not HasFlag('--alerts') then
    Exit;
  if not ProAllowed(pfEmail) then
  begin
    Say(ProLockedMsg(pfEmail));
    Code := 2;
    Exit;
  end;
  ac := LoadAlertCfg;
  a := nil;
  for i := 0 to High(M.Risks) do
  begin
    r := M.Risks[i];
    if not (r.Level in [rlHigh, rlMedium]) then
      Continue;
    if r.Level = rlHigh then lv := alCritical else lv := alWarn;
    AddAlert(a, akPerm, lv,
      'perm:' + r.Code + ':' + LowerCase(r.Folder) + ':' + LowerCase(r.Account), 1,
      r.Title + ' – ' + IfThen(r.Folder = '', Root, r.Folder) + IfThen(r.Account <> '', ' · ' + r.Account),
      Trim(r.Detail + IfThen(r.Advice <> '', LineEnding + r.Advice)));
  end;
  if (M.CmpTime > 0) and (Length(M.Changes) > 0) then
    AddAlert(a, akPerm, alWarn, 'grow:permchg:' + FormatDateTime('yyyymmddhhnn', M.CmpTime), Length(M.Changes),
      Format(_('Quyền thay đổi so với lần kiểm tra %s'), [FmtDate(M.CmpTime)]), ChangeSummary(M));
  if not ArgValue('--mail-scope', scope) or (scope = '') then
    scope := 'perm:' + LowerCase(Root);
  resolved := TStringList.Create;
  try
    nNotify := ApplyAlertState(scope, a, ac.RepeatDays, resolved);
    Say(Format(_('Cảnh báo phân quyền (%d, cần báo %d)'), [Length(a), nNotify]));
    sent := False;
    if (mode = mmAlways) or ((mode = mmAlert) and (nNotify > 0)) then
    begin
      mc := LoadMailCfg;
      ArgSet('--mail-to', mc.ToList);
      v := MailCfgProblem(mc);
      if v <> '' then
      begin
        Say(_('Lỗi: cấu hình email chưa đủ – ') + v);
        Code := 2;
        Exit;
      end;
      ArgValue('--mail-attach', v);
      linkOnly := SameText(v, 'link');
      noFiles := SameText(v, 'none');
      crit := False;
      for x in a do
        if (x.Level = alCritical) and (x.Status <> asOngoing) then
          crit := True;
      if crit then
        subj := Format(_('KHẨN – %d cảnh báo phân quyền – %s'), [nNotify, ExtractFileName(ExcludeTrailingPathDelimiter(Root))])
      else if nNotify > 0 then
        subj := Format(_('%d cảnh báo phân quyền – %s'), [nNotify, ExtractFileName(ExcludeTrailingPathDelimiter(Root))])
      else
        subj := Format(_('Báo cáo phân quyền – %s'), [ExtractFileName(ExcludeTrailingPathDelimiter(Root))]);
      subj := subj + ' (' + FormatDateTime('dd"/"mm"/"yyyy hh:nn', Now) + ')';
      txt := AppName + ' – ' + Root + LineEnding + Format(_('%d thư mục · %d tài khoản'), [Length(M.Folders),
        Length(M.Rows)]) + LineEnding + LineEnding;
      if Length(a) > 0 then
        txt := txt + _('Cảnh báo:') + LineEnding + AlertsText(a) + LineEnding
      else
        txt := txt + _('Không có rủi ro mức cao / trung bình, quyền không đổi.') + LineEnding + LineEnding;
      if resolved.Count > 0 then
      begin
        txt := txt + _('Đã hết (so với lần báo trước):') + LineEnding;
        for i := 0 to resolved.Count - 1 do
          txt := txt + '  ✓ ' + resolved[i] + LineEnding;
        txt := txt + LineEnding;
      end;
      att := nil;
      if not noFiles then
      begin
        txt := txt + IfThen(linkOnly, _('Báo cáo (đường dẫn):'), _('Báo cáo:')) + LineEnding;
        for f in Files do
          if FileExists(f) then
          begin
            txt := txt + '  ' + IfThen(linkOnly, f, ExtractFileName(f)) + LineEnding;
            if not linkOnly then
            begin
              SetLength(att, Length(att) + 1);
              att[High(att)] := f;
            end;
          end;
      end;
      txt := txt + LineEnding + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · tinsoftware.net';
      if crit and (ac.UrgentTo <> '') then
        mc.ToList := MergeAddrs(mc.ToList, ac.UrgentTo);
      sent := SendMail(mc, subj, txt, '', att, err);
      if sent then
        Say(_('Đã gửi email tới ') + mc.ToList)
      else
      begin
        Say(_('Không gửi được email: ') + err);
        Code := 1;
      end;
    end
    else if mode = mmAlert then
      Say(_('Không có cảnh báo mới – không gửi email.'));
    CommitAlertState(scope, a, sent);
    WriteRunInfo(Length(a), nNotify, sent, '');
  finally
    resolved.Free;
  end;
end;

function RunPerm(const Path: string): Integer;
var
  opt: TPermOptions;
  m, view: TPermMatrix;
  outHtml, outCsv, outXlsx, v, root, e: string;
  sayer: TCliSay;
begin
  Result := 0;
  ArgValue('--html', outHtml);
  ArgValue('--csv', outCsv);
  ArgValue('--xlsx', outXlsx);
  if (outHtml = '') and (outCsv = '') and (outXlsx = '') then
  begin
    Say(_('Lỗi: cần ít nhất một trong --html, --xlsx, --csv'));
    Exit(2);
  end;
  opt := DefaultPermOptions;
  // hồ sơ phân quyền (thiết lập & cách hiển thị đã lưu trong giao diện) – tham số dòng lệnh ghi đè lên
  if ArgValue('--perm-profile', v) then
  begin
    if not PermProfileLoad(v, opt) then
    begin
      Say(_('Lỗi: không có hồ sơ phân quyền "') + v + '"');
      Exit(2);
    end;
    Say(_('Hồ sơ phân quyền: ') + v);
  end;
  ArgSet('--hide-cols', opt.HideCols);
  ArgSet('--omit', opt.OmitParts);
  ArgSet('--hide-users', opt.HiddenUsers);
  ArgSet('--hide-dirs', opt.HiddenDirs);
  if ArgValue('--user-sort', v) then
  begin
    opt.UserSort := v;
    opt.UserOrder := '';
  end;
  if ArgValue('--folder-sort', v) then
  begin
    opt.FolderSort := v;
    opt.FolderOrder := '';
  end;
  if ArgValue('--depth', v) then
    opt.Depth := StrToIntDef(v, opt.Depth);
  ArgSet('--depth-at', opt.DepthAt);
  ArgSet('--usermap', opt.UserMap);
  ArgSet('--colors', opt.Colors);
  if ArgValue('--codes', v) then
  begin
    if SameText(v, 'icacls') then
      opt.CodeCustom := False
    else if SameText(v, 'custom') then
      opt.CodeCustom := opt.CodeMap <> ''
    else
    begin
      opt.CodeMap := LinesToCodeMap(v, e);
      if e <> '' then
        Say(_('Cảnh báo nhóm mã: ') + e);
      opt.CodeCustom := opt.CodeMap <> '';
    end;
  end;
  if ArgValue('--exclude', v) then
    opt.Excludes := v;
  ArgSet('--skip-dirs', opt.SkipDirs);
  ArgSet('--skip-users', opt.SkipUsers);
  if ArgValue('--layout', v) then
    opt.Layout := v;
  ApplyHeadArgs(opt.Head);
  if HasFlag('--show-admins') then
    opt.ShowAdmins := True;
  if HasFlag('--no-ldap') then
    opt.UseLdap := False;
  if (opt.UserMap <> '') and not FileExists(opt.UserMap) then
  begin
    Say(_('Lỗi: không có file ') + opt.UserMap);
    Exit(2);
  end;
  root := NormalizeScanPath(Path);
  if not DirectoryExists(root) then
  begin
    Say(_('Lỗi: không có thư mục ') + root);
    Exit(1);
  end;
  if IsElevated then
    EnableBackupPrivilege;
  Say(_('Ma trận phân quyền: ') + root + _(' (độ sâu ') + IntToStr(opt.Depth) + ')');
  sayer := TCliSay.Create;
  m := nil;
  view := nil;
  try
    try
      m := BuildPermMatrix(root, opt, @sayer.Msg);
      Say(Format(_('Xong: %d thư mục · %d tài khoản · %s'), [Length(m.Folders), Length(m.Rows), FmtDuration(m.ElapsedMs)]));
      Say(Format(_('Ngoại lệ & rủi ro: %d (cao %d · trung bình %d · thấp %d · thông tin %d)'), [Length(m.Risks),
        RiskCount(m, rlHigh), RiskCount(m, rlMedium), RiskCount(m, rlLow), RiskCount(m, rlInfo)]));
      // so sánh với lần kiểm tra trước: --compare last (mặc định) | <file .tps> | none
      if not ArgValue('--compare', v) then
        v := 'last';
      if SameText(v, 'last') then
        v := FindPrevPermSnapshot(m)
      else if SameText(v, 'none') then
        v := '';
      if (v <> '') and AttachPermCompare(m, v) then
        Say(_('So với ') + FmtDate(m.CmpTime) + ': ' + ChangeSummary(m));
      if not HasFlag('--no-history') then
        SavePermSnapshot(m);
      if HasFlag('--with-size') then
        PermAttachScan(m);
      // bản xuất: theo thứ tự đã đặt, bỏ tài khoản / thư mục đang ẩn
      view := BuildPermView(m, opt, True);
      FreeAndNil(m);
      m := view;
      view := nil;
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
      PermAlertsMail(m, root, [outHtml, outXlsx, outCsv], Result);
    except
      on E: Exception do
      begin
        Say(_('Lỗi: ') + E.Message);
        if HasConsole and (GetEnvironmentVariable('TFA_DEBUG') <> '') then
          DumpExceptionBackTrace(Output);
        Result := 1;
      end;
    end;
  finally
    m.Free;
    view.Free;
    sayer.Free;
  end;
end;

procedure Usage;
begin
  Say(AppName + ' ' + AppVersion + ' – ' + _(AppTagline) + ' (' + Developer + ')');
  Say('');
  Say(_('Cách dùng:'));
  Say(_('  tFolderAudit.exe [thư mục]            mở giao diện và quét thư mục'));
  Say(_('  tFolderAudit.exe --scan <thư mục> [tuỳ chọn]   quét và xuất báo cáo, không mở giao diện'));
  Say('');
  Say(_('Tuỳ chọn:'));
  Say(_('  --profile <tên>     hồ sơ báo cáo (mặc định: hồ sơ đầu tiên)'));
  Say(_('  --html <file>       xuất HTML'));
  Say(_('  --pdf <file>        xuất PDF'));
  Say(_('  --csv <file>        xuất CSV (toàn bộ cây thư mục)'));
  Say(_('  --tree-txt <file>   xuất sơ đồ cây thư mục dạng văn bản (như lệnh tree /A); kèm --tree-files (cả file),'));
  Say(_('                      --tree-depth <n>, --tree-size (ghi dung lượng), --tree-by-size, --tree-unicode (ký tự kẻ khung)'));
  Say(_('  --find "<điều kiện>" tìm file theo điều kiện, VD "ext=pst,ost; size>=1GB; age>=365" – in tóm tắt;'));
  Say(_('                      kèm --find-csv <file> để xuất danh sách. Điều kiện: name= notname= ext= path= size>= size<'));
  Say(_('                      age>= age<= (ngày) after= before= (yyyy-mm-dd) attr= noattr= (R H S A C E O L)'));
  Say(_('  --type-csv <file>   Tìm file › Theo loại: danh sách file theo nhóm, kèm --type <nhóm> (video, image, audio, doc, sheet,'));
  Say(_('                      slide, pdf, ebook, archive, disk, backup, email, db, exe, script, code, font, design, other – nhiều nhóm cách ",")'));
  Say(_('  --type-real         (PRO) nhận diện loại thật – đọc đầu file: đuôi sai, không đuôi, giả dạng, nội dung không khớp;'));
  Say(_('                      --type-issues chỉ ghi file có vấn đề; có vấn đề → mã thoát 3. Trong --find: "type=video,image"'));
  Say(_('  --threads <n>       số luồng quét (mặc định: ổ mạng 12, ổ cục bộ 4)'));
  Say(_('  --exclude <mẫu>     bỏ qua thư mục, VD "node_modules;.git;$RECYCLE.BIN"'));
  Say(_('  --units <danh sách> nhóm dữ liệu (phòng ban…), thư mục tương đối so với gốc, ngăn cách ";"'));
  Say(_('                      * = mọi thư mục con. VD "Ke toan;Kinh doanh\*;Du an\2026\*"'));
  Say(_('                      đặt tên & nhóm: "Ke toan = Phòng Kế toán | Khối Văn phòng"'));
  Say(_('                      có --csv thì ghi thêm <tên>_units.csv'));
  Say(_('  --with-perm         thêm mục "Dung lượng & phân quyền" (đọc quyền – chỉ đọc; mặc định theo hồ sơ)'));
  Say(_('  --owners            thêm mục "Dung lượng theo chủ sở hữu" (đọc chủ sở hữu từng file – chậm)'));
  Say(_('  --no-trend          bỏ mục "Xu hướng dung lượng" (mặc định theo hồ sơ)'));
  Say(_('  --manifest          xuất kèm danh mục SHA-256 (<tên>_sha256.csv + <tên>.sha256) – đọc nội dung từng file, chậm · PRO'));
  Say(_('  --import-sources <tệp> [--name <tên>]  lưu danh sách nguồn (mỗi dòng / cột đầu CSV một đường dẫn, VD tNetKit xuất) thành bộ nguồn'));
  Say(_('  --list-sources        liệt kê bộ nguồn quét đã lưu'));
  Say(_('  --sources <bộ nguồn>  quét nhiều nguồn đã lưu (nút Nguồn quét ▾ › Bộ nguồn quét…) thành một cây – thay cho --scan · PRO;'));
  Say(_('                      hoặc --scan "<nguồn 1>|<nguồn 2>|…" [--set-name <tên>]. Mặc định: báo cáo tổng + mỗi nguồn một báo cáo'));
  Say(_('                      (--split none = chỉ báo cáo tổng)'));
  Say(_('  --alerts            kiểm tra ngưỡng cảnh báo (ổ sắp đầy, tăng đột biến, vượt hạn mức, mã độc tống tiền) · PRO'));
  Say(_('  --mail [always|alert|never]  gửi email sau khi quét (mặc định always; alert = chỉ khi có cảnh báo), đính kèm báo cáo;'));
  Say(_('                      --mail-to <địa chỉ;…> thay người nhận · cấu hình SMTP & ngưỡng: Cài đặt › Email & cảnh báo · PRO'));
  Say(_('  --mail-test [--mail-to <địa chỉ>]  gửi thư thử theo cấu hình SMTP đã lưu'));
  Say(_('  --mail-login [--tenant <tenant>] [--client-id <id>]  gửi thư qua Microsoft 365 (Graph – thử nghiệm): đăng nhập mã thiết bị'));
  Say(_('  --mail-via smtp|graph  chọn cách gửi thư đã lưu'));
  Say(_('  --mail-attach link|none  không đính kèm: chỉ ghi đường dẫn báo cáo · không nhắc tới file'));
  Say(_('  --mail-units        gửi riêng báo cáo từng nhóm dữ liệu cho người nhận của nhóm (Cài đặt › Người nhận báo cáo) · PRO'));
  Say(_('  --mail-scope <khoá> khoá chống gửi lặp cảnh báo (mặc định theo thư mục; lịch dùng mã lịch)'));
  Say('');
  Say(_('Lịch & tác vụ (Cài đặt › Lịch & tác vụ – Task Scheduler / cron gọi):'));
  Say(_('  --list-jobs         liệt kê lịch: loại, lịch, lần chạy gần nhất'));
  Say(_('  --job <mã | tên>    chạy một lịch: mỗi lần một thư mục báo cáo + nhật ký, giữ N lần, không chạy chồng,'));
  Say(_('                      báo lịch lỗi / lịch trễ qua email · PRO'));
  Say(_('  Pro: dùng thử 30 ngày từ lần chạy đầu, sau đó cần mã kích hoạt.'));
  Say(_('  --license           tình trạng Pro + mã máy (mã thoát 2 khi Pro đang khoá) · --machine-id'));
  Say(_('  --activate <mã | file.lic>  kích hoạt: mã ngắn TFA-XXXX-XXXX-XXXX-XXXX (online, cần Internet) hoặc'));
  Say(_('                      mã dài TFA1-… / file .lic (offline) · biến môi trường TFA_LICENSE = mã hoặc đường dẫn file'));
  Say(_('  --deactivate        gỡ mã khỏi máy này (mã online: trả lại 1 chỗ máy)'));
  Say(_('  Nguồn từ xa (BẢN THỬ NGHIỆM – cần --experimental hoặc bật ở Cài đặt › Tính năng thử nghiệm):'));
  Say(_('                      --scan ftp://<kết nối hoặc máy>/<thư mục> · ftps:// · sftp:// · onedrive://<kết nối>/… ·'));
  Say(_('                      sharepoint://<kết nối>/… (OneDrive / SharePoint · PRO) – chỉ đọc danh sách, không tải nội dung file'));
  Say(_('  --remote-list       liệt kê kết nối đã lưu · --remote-test <đường dẫn | tên kết nối>  thử kết nối'));
  Say(_('  --remote-save <tên> --kind ftp|ftps|sftp|onedrive|sharepoint [--host <máy>] [--port <cổng>] [--user <tài khoản>]'));
  Say(_('                      [--password <mật khẩu>] [--root <thư mục>] [--insecure] [--hostkey <SHA256>] [--site <URL site>]'));
  Say(_('                      [--library <thư viện>] [--tenant <tenant>] [--client-id <Client ID>]  tạo / sửa kết nối'));
  Say(_('                      (mật khẩu nên đặt qua biến môi trường TFA_REMOTE_PASSWORD) · --remote-delete <tên>'));
  Say(_('  --compare-dirs <A> --against <B>  so sánh hai thư mục (tên + dung lượng + ngày sửa) – chỉ đọc; kèm --content'));
  Say(_('                      (so nội dung từng byte · PRO), --acl (so quyền NTFS · PRO), --list-same, --cmp-csv <file>,'));
  Say(_('                      --cmp-html <file>. --against là file danh mục (.csv / .sha256) = kiểm tra theo danh mục'));
  Say(_('                      --anywhere: tìm bản trùng nội dung ở bất kỳ đâu trong B (PRO). In kết luận ĐÃ ĐỦ / CHƯA ĐỦ'));
  Say(_('                      --delete-verified [quarantine|recycle|delete]: xoá ở A các file đã xác minh có ở B (PRO)'));
  Say(_('                      – chỉ khi ĐÃ ĐỦ (thêm --partial để xoá phần đã xác minh), --dry-run chạy thử, --yes chạy thật,'));
  Say(_('                      --quarantine-dir <thư mục>. Hoàn tác cách ly: --undo-quarantine <nhật ký | thư mục cách ly>'));
  Say(_('  --verify <danh mục> [--root <thư mục>]  kiểm tra thư mục theo danh mục SHA-256 (mặc định: thư mục chứa danh mục;'));
  Say(_('                      --quick = chỉ so dung lượng + ngày sửa) · PRO. Mã thoát: 0 giống / khớp, 3 có khác biệt'));
  Say(_('  --copy <nguồn>[|<nguồn 2>] --dest <đích>  sao chép hàng loạt: --move (di chuyển) · --mirror (đồng bộ một chiều · PRO;'));
  Say(_('                      file thừa ở đích chỉ dời đi khi kèm --confirm-extras, --extras quarantine|recycle|keep)'));
  Say(_('                      --conflict skip|newer|diff|always|rename (mặc định newer) · --filter "<điều kiện như --find>"'));
  Say(_('                      --exclude <thư mục> · --acl (giữ quyền NTFS) · --verify (SHA-256 · PRO) · --no-backup'));
  Say(_('                      --engine auto|builtin|robocopy · --dry-run (chỉ lập kế hoạch) · --plan-csv <file>'));
  Say(_('  --copy-job <tên>    chạy tác vụ sao chép đã lưu ở Công cụ › Sao chép & di chuyển (dùng cho lịch) · --dry-run'));
  Say(_('  --undo-copy <nhật ký .csv>  hoàn tác một lần sao chép / di chuyển theo nhật ký'));
  Say(_('  --organize <bộ quy tắc>  sắp xếp file theo bộ quy tắc đã lưu ở Công cụ › Sắp xếp theo quy tắc · --dry-run · --plan-csv <file>'));
  Say(_('  --organize-folder <thư mục> --preset bytype|photos|archive|cleanup [--recurse]  sắp xếp theo mẫu dựng sẵn'));
  Say(_('  --organize-watch <bộ quy tắc>  theo dõi thư mục, tự sắp xếp khi có file mới (chạy tới khi dừng – Ctrl+C) · PRO'));
  Say(_('  --undo-organize <nhật ký .csv>  hoàn tác một lần sắp xếp'));
  Say(_('  --split unit|group|none  mỗi nhóm dữ liệu / mỗi khối một báo cáo riêng (tên file: {unit} hoặc thêm _<nhóm dữ liệu>)'));
  Say(_('  --no-summary        khi tách: không xuất báo cáo tổng hợp'));
  Say(_('  --one-file          khi tách: một file – tổng quan trước, chi tiết từng nhóm dữ liệu ở các trang sau (--separate-files = nhiều file)'));
  Say(_('  --perm-depth <n>    số level đọc quyền cho mục đó (mặc định 2) · --perm-profile <tên> hồ sơ phân quyền'));
  Say(_('  --font <tên>        phông báo cáo (Exo 2, Chakra Petch, Arial, Calibri, Segoe UI, Tahoma, Verdana,'));
  Say(_('                      Times New Roman, Cambria) · --font-body / --font-head riêng · --font-size <pt>'));
  Say(_('  --paper A4|A3|A5|Letter · --landscape · --margin <mm> · --color #RRGGBB  (mặc định theo hồ sơ)'));
  Say(_('  --scope <x>         phạm vi báo cáo: all (toàn bộ thư mục đã quét) · units (chỉ các nhóm dữ liệu đã ánh xạ –'));
  Say(_('                      mọi mục tính trên thư mục nhóm dữ liệu, đường dẫn ghi theo tên hiển thị); mặc định theo hồ sơ'));
  Say(_('  --units-gross       nhóm dữ liệu nằm trong nhóm dữ liệu khác: KHÔNG trừ dung lượng nhóm con khỏi nhóm cha'));
  Say(_('                      (mặc định theo hồ sơ – thường là trừ, để mỗi byte chỉ tính cho một nhóm dữ liệu; --units-net)'));
  Say(_('  --compare <x>       so sánh với: last (lần quét trước – mặc định) · đường dẫn file .tfs · none'));
  Say(_('  --no-history        không lưu lần quét này vào lịch sử (dùng để so sánh lần sau)'));
  Say(_('  --list-profiles     liệt kê hồ sơ báo cáo'));
  Say(_('  --check-update      xem có bản mới không (mã thoát 10 = có bản mới); hỏi lần lượt GitHub tFolderAudit-releases,'));
  Say(_('                      GitHub tFolderAudit, tinsoftware.net – --source 1|2|3 chỉ hỏi một nguồn'));
  Say(_('  --update [--force]  (Windows) tải bản mới, kiểm tra SHA-256, thay file cạnh exe; --force = cài lại kể cả khi đã mới nhất'));
  Say('');
  Say(_('File trùng lặp – TrungLap (chỉ báo cáo; dòng lệnh không xoá / dời file):'));
  Say(_('  --dup-html <file>   báo cáo HTML file trùng · --dup-csv <file> danh sách đầy đủ (dùng cùng --scan)'));
  Say(_('  --dup-min <cỡ>      cỡ tối thiểu, VD 500KB (mặc định), 1MB'));
  Say(_('  --dup-types <ds>    loại file: video;image;audio;doc;email;archive;db;software;code;temp;font;other'));
  Say(_('  --dup-keep <x>      bản giữ lại: oldest (mặc định) · newest · shortest · <thư mục ưu tiên>'));
  Say(_('  --no-dup-cache      không dùng bộ nhớ đệm mã băm'));
  Say(_('  --dup-mode <x>      content (mặc định – giống từng byte) · name (trùng tên, khác thư mục) · similar (tên gần giống)'));
  Say(_('                      · series (chuỗi bản sao lưu / phiên bản) – name / similar / series là PRO, không đọc nội dung'));
  Say(_('  --dup-sim <%>       độ giống tên tối thiểu cho similar, 50–100 (mặc định 85)'));
  Say(_('  --dup-policy <x>    chính sách giữ của series: keep:7 (mặc định) · age:90,3 (trong 90 ngày, tối thiểu 3) · 7d,4w,12m,2y (GFS)'));
  Say(_('  --dup-across-dirs   series: gộp chuỗi cùng tên ở mọi thư mục (mặc định mỗi thư mục một chuỗi)'));
  Say(_('  --dup-sort <x>      thứ tự nhóm: waste (mặc định) · name · size · date · count · path'));
  Say(_('                      series có chuỗi cần chú ý (quá hạn, thiếu bản, bản nhỏ bất thường) → mã thoát 3; --mail gửi cảnh báo'));
  Say('');
  Say(_('Bảo mật & tuân thủ (chỉ đọc – dùng cùng --scan):'));
  Say(_('  --sec-html <file>   báo cáo HTML: dấu hiệu mã độc tống tiền, EFS, CLSID, file ẩn, đường dẫn dài, tên lỗi,'));
  Say(_('                      ổ đĩa (BitLocker, Shadow Copy, hạn mức) và chia sẻ SMB · --sec-csv <file> danh sách phát hiện'));
  Say(_('  --sec-deep          kiểm tra sâu: luồng dữ liệu phụ (ADS), người dùng & tác nhân khôi phục EFS, desktop.ini,'));
  Say(_('                      chủ sở hữu file (đọc thêm đĩa – chậm hơn)'));
  Say(_('  --no-volume         không kiểm tra ổ đĩa & chia sẻ'));
  Say(_('  --open-csv <file>   danh sách file đang mở trong thư mục (ai mở, chế độ đọc / ghi) – chỉ liệt kê, không đóng file'));
  Say('');
  Say(_('Bản máy chủ (NAS / Docker / Windows Server) – lịch quét & giao diện web:'));
  Say(_('  tFolderAudit-cli --serve [--port 8080] [--reports <thư mục báo cáo>] [--data <vùng dữ liệu;…>]'));
  Say('');
  Say(_('Trợ lý AI – máy chủ MCP (PRO; Claude Desktop / Claude Code, VS Code, Cursor…):'));
  Say(_('  --mcp               chạy máy chủ MCP qua stdio (trợ lý AI tự gọi – không chạy tay); mặc định chỉ đọc'));
  Say(_('  --mcp-roots <ds>    chỉ cho phép các thư mục này, ngăn cách ";" (mặc định: mọi thư mục)'));
  Say(_('  --mcp-allow-write   bật công cụ ghi (cách ly file trùng, sửa đuôi, hoàn tác) – luôn 2 bước có mã xác nhận'));
  Say(_('  --mcp-config        in đoạn cấu hình mcpServers để dán vào trợ lý AI'));
  Say(_('  --mcp-clients       liệt kê trợ lý AI trên máy (Claude Desktop, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio)'));
  Say(_('  --mcp-install <tên|all> [--mcp-roots <ds>] [--mcp-allow-write]   tự thêm tfolderaudit vào cấu hình (sao lưu tệp cũ)'));
  Say(_('  --mcp-uninstall <tên|all>  gỡ tfolderaudit khỏi cấu hình'));
  Say('');
  Say(_('Sức khoẻ ổ đĩa (S.M.A.R.T., chỉ đọc – Windows cần quyền quản trị, Linux / NAS cần smartctl + root):'));
  Say(_('  --disk-health       đọc mọi ổ: trạng thái, tuổi thọ, nhiệt độ, dữ liệu đã ghi, kết luận (mã thoát 3 = có ổ cần chú ý)'));
  Say(_('    --json            in JSON (cho script / giám sát)'));
  Say(_('    --html <file> · --csv <file> · --alerts · --mail [always|alert]   báo cáo, xu hướng & cảnh báo (PRO)'));
  Say('');
  Say(_('Thùng rác (Recycle Bin / Trash / #recycle của NAS):'));
  Say(_('  --recycle-bin [--json]          dung lượng, số mục, mục cũ nhất của Thùng rác từng ổ (của bạn)'));
  Say(_('  --empty-recycle-bin [--drive D:] [--yes]   làm trống – XOÁ VĨNH VIỄN; thiếu --yes chỉ chạy thử'));
  Say(_('    PRO: --all-users (mọi người dùng, cần quyền quản trị) · --others (liệt kê mục của người khác) ·'));
  Say(_('         --path "\\fs01\Data;/volume1/share" (máy chủ / NAS) · --older-than <ngày> · --alerts [--max-gb 50] [--max-pct 10] · --mail'));
  Say('');
  Say(_('Kiểm tra truy cập & quyền tạm thời:'));
  Say(_('  --access-check <thư mục> --user <tài khoản> [--json]   quyền hiệu lực (chia sẻ + NTFS + nhóm + Từ chối), chỗ đang chặn (mã thoát 3 = không vào được)'));
  Say(_('  --grant <thư mục> --user <tài khoản> --level read|modify [--days N --reason "…"] [--yes]   cấp quyền; có --days = quyền tạm thời, tự thu hồi (PRO)'));
  Say(_('  --temp-access-list [--all] [--json] · --temp-access-revoke <mã> · --temp-access-due (thu hồi mục hết hạn – lịch mỗi giờ gọi)'));
  Say('');
  Say(_('Rà soát quyền định kỳ (Access review – ISO 27001 A.5.18):'));
  Say(_('  --access-review <thư mục dữ liệu> [--units "A;B\*"] [--days 14] [--csv <file>] [--send] [--if-due 3]   lập đợt (mỗi thư mục con = một nhóm), gửi người phụ trách (PRO)'));
  Say(_('  --access-review-list · --access-review-import <file.csv> [--id <đợt>] · --access-review-apply [<đợt>] --yes (PRO) · --access-review-minutes [<đợt>] --out <file.html>'));
  Say('');
  Say(_('Menu chuột phải Explorer (Windows, tài khoản hiện tại):'));
  Say(_('  --explorer-menu on [--off "11hash,14empty"] · --explorer-menu off · --explorer-menu   (bật / gỡ / xem menu t F o l d e r A u d i t ▸)'));
  Say('');
  Say(_('Bẫy mã độc tống tiền (file mồi):'));
  Say(_('  --canary-place <thư mục> · --canary-remove <thư mục|all> · --canary-rearm · --canary-list [--json]'));
  Say(_('  --canary-check (mã thoát 3 = file mồi bị tác động) · --canary-watch <phút> (canh liên tục, kiểm tra mỗi 30 giây – PRO)'));
  Say('');
  Say(_('Tăng trưởng gần đây (ai vừa làm đầy ổ):'));
  Say(_('  --recent-growth <ổ|thư mục> [--hours 24] [--alert-gb 50] [--json] [--html <file>] [--mail always|alert]   mã thoát 3 = có người vượt ngưỡng'));
  Say('');
  Say(_('Hồ sơ, chuyển máy chủ, chi phí:'));
  Say(_('  --handover <thư mục gốc> --html <file>   tài liệu bàn giao máy chủ file: ổ, chia sẻ, hạn mức, thư mục chính, lịch, quyền tạm thời'));
  Say(_('  --migrate-check --src <nguồn> --dst <đích> · --migrate-verify --src … --dst …   kiểm tra trước / xác minh khi chuyển máy chủ file'));
  Say(_('  --cost-set <đơn giá / TB / tháng> [--copies 2] [--currency ₫]   chi phí lưu trữ ước tính hiện trong báo cáo (0 = tắt)'));
  Say('');
  Say(_('Tìm nhanh theo tên trên cả ổ (Windows NTFS + quyền quản trị: đọc MFT – vài giây; khác: duyệt thư mục):'));
  Say(_('  --quick-find "<câu tìm>" [--drive C:] [--limit 100] [--json]   VD: "hop dong ext:pdf", "*.bak size:>1gb", "path:KeToan folder:"'));
  Say('');
  Say(_('Khôi phục file bị ẩn (USB / thẻ nhớ bị virus shortcut – không phải diệt virus):'));
  Say(_('  --usb-check <ổ|thư mục> [--json]   chỉ đọc: thư mục / file bị ẩn, shortcut giả, autorun.inf, script ở gốc ổ (mã thoát 3 = có dấu hiệu)'));
  Say(_('  --usb-fix <ổ|thư mục> [--quarantine] [--yes]   hiện lại file bị ẩn (+ cách ly shortcut giả / autorun / script); thiếu --yes chỉ chạy thử'));
  Say(_('  --usb-undo <nhật ký>  hoàn tác lần sửa (nhật ký in ra sau --usb-fix)'));
  Say('');
  Say(_('Sao lưu & sửa quyền (NTFS; Linux: ACL POSIX qua getfacl / setfacl):'));
  Say(_('  --perm-backup <thư mục> --out <tệp.tfaacl> [--files] [--sacl]   sao lưu chủ sở hữu + quyền cả cây (kèm tệp .icacls)'));
  Say(_('  --perm-restore <tệp.tfaacl> [--root <thư mục khác>] [--owner] [--yes]   liệt kê mục khác bản sao lưu; --yes = khôi phục'));
  Say(_('  --perm-fix <thư mục> --op inherit|reset|orphans|takeown [--tree] [--yes]   sửa quyền (tự sao lưu trước); thiếu --yes chỉ chạy thử'));
  Say(_('    PRO: --tree (cả thư mục con), --op reset'));
  Say('');
  Say(_('Liên kết app tinsoftware (tKit Link):'));
  Say(_('  --capabilities      in JSON: phiên bản & các tham số tFolderAudit nhận khi app khác (tNetKit…) gọi sang'));
  Say(_('  --find-app <tfa|tnk|tva|tck>  tìm app tinsoftware khác trên máy (đường dẫn, phiên bản, nguồn tìm thấy)'));
  Say(_('  --browser-status    extension trình duyệt tKit tinsoftware: trình duyệt nào đã kết nối tFolderAudit'));
  Say(_('  --browser-install [chrome,edge,chromium,brave,coccoc,firefox]   kết nối (mặc định: mọi trình duyệt có trên máy)'));
  Say(_('  --browser-uninstall [ds]   gỡ kết nối'));
  Say(_('  (biến môi trường: TFA_PORT, TFA_REPORTS, TFA_DATA, TFA_CONFIG, TFA_PASSWORD – mật khẩu quản trị ban đầu)'));
  Say('');
  Say(_('Ma trận phân quyền (chỉ đọc, không thay đổi quyền):'));
  Say(_('  tFolderAudit.exe --perm <thư mục> --html <file> [--xlsx <file>] [--csv <file>] [tuỳ chọn]'));
  Say(_('  --xlsx <file>       Excel có màu: ma trận, chú giải, chi tiết, dữ liệu dạng dọc (lọc / pivot)'));
  Say(_('  --depth <n>         số level hiển thị, thư mục gốc = level 1 (mặc định 3)'));
  Say(_('  --depth-at <ds>     độ sâu riêng từng nhánh, VD "Ke toan=4;Du an\2026=5"'));
  Say(_('  --skip-dirs <ds>    thư mục ngoài phạm vi kiểm tra (cả nhánh con), VD "Backup;Du an\Luu tru"'));
  Say(_('  --skip-users <ds>   tài khoản ngoài phạm vi kiểm tra, VD "CONTOSO\svc_backup;ad1"'));
  Say(_('  --usermap <file>    CSV tài khoản;họ tên;phòng ban – thay tên hiển thị trên báo cáo'));
  Say(_('  --colors <ds>       màu level, VD "1=#FCA5A5;2=#93C5FD;3=#86EFAC"'));
  Say(_('  --codes <x>         mã quyền: icacls (mặc định – F, M, RX, R, W) · custom (nhóm tự đặt trong hồ sơ) ·'));
  Say(_('                      hoặc nhóm tự đặt, VD "R1=R/RX:Chỉ đọc;RW=M/F:Đọc ghi" (tên không trùng mã icacls)'));
  Say(_('  --show-admins       hiện cả SYSTEM, Administrators, CREATOR OWNER…'));
  Say(_('  --no-ldap           không tra Active Directory (chỉ tên tài khoản & nhóm cục bộ)'));
  Say(_('  --perm-profile <tên> dùng hồ sơ phân quyền đã lưu trong giao diện (tham số khác ghi đè lên)'));
  Say(_('  --with-size         quét dung lượng rồi ghi dung lượng (cả nhánh) dưới tên từng thư mục'));
  Say(_('  --user-sort <x>     sắp xếp tài khoản: account · name (mặc định: nhóm chung → phòng ban → họ tên)'));
  Say(_('  --folder-sort <x>   sắp xếp thư mục trong cùng thư mục cha: az · za'));
  Say(_('  --hide-cols <ds>    bỏ cột: name;dept;note'));
  Say(_('  --hide-users <ds>   bỏ tài khoản khỏi bảng (vẫn kiểm tra) · --hide-dirs <ds> bỏ thư mục (cả nhánh)'));
  Say(_('  --omit <ds>         bỏ phần: legend;includes;groups;changes;risks;details;data'));
  Say(_('  --compare <x>       so sánh với lần kiểm tra trước: last (mặc định) · file .tps · none'));
  Say(_('  --alerts · --mail [always|alert]  cảnh báo phân quyền (rủi ro cao / trung bình, quyền thay đổi), gửi email · PRO'));
  Say(_('  --no-history        không lưu ảnh chụp quyền lần này'));
  Say('');
  Say(_('Tạo thư mục hàng loạt – TaoThuMuc (chỉ tạo thư mục mới; không xoá / đổi tên / động tới file / phân quyền):'));
  Say(_('  tFolderAudit.exe --mkdirs <tên mẫu | file mẫu> --root <thư mục gốc> [tuỳ chọn]'));
  Say(_('  --data <file>       danh sách CSV / TXT (thay danh sách lưu trong mẫu)'));
  Say(_('  --dry-run           chạy thử: in danh sách thư mục sẽ tạo (+ mới · = đã có · X lỗi), không tạo'));
  Say(_('  --no-accent         bỏ dấu tiếng Việt trong tên thư mục · --no-header danh sách không có dòng tên cột'));
  Say('');
  Say(_('Thông tin báo cáo (cả --scan và --perm; --scan mặc định lấy theo hồ sơ):'));
  Say(_('  --title <chữ>       tiêu đề · --subtitle <chữ> phụ đề / kỳ báo cáo'));
  Say(_('  --doc-no <chữ>      số hiệu, VD "BC-{year}-01/CNTT"'));
  Say(_('  --report-date <chữ> ngày báo cáo tự nhập (mặc định: ngày quét)'));
  Say(_('  --date-style <n>    kiểu ngày: 0 dd/mm/yyyy hh:nn · 1 dd/mm/yyyy · 2 Ngày dd tháng mm năm yyyy'));
  Say(_('  --to <chữ>          kính gửi · --classif <chữ> mức độ mật (Nội bộ, Mật…)'));
  Say(_('  --org <chữ>         đơn vị · --author <chữ> người lập · --footer <chữ> chân trang'));
  Say(_('  --hide-tech         ẩn thông tin kỹ thuật (máy, tài khoản chạy, thời gian quét)'));
  Say(_('  --clean             báo cáo sạch: không ghi tên, logo, chân trang tFolderAudit (giữ logo & tên đơn vị)'));
  Say(_('  Mẫu trong các ô chữ: {name} {date} {day} {month} {quarter} {year} {host}'));
  Say('');
  Say(_('Ngôn ngữ: --lang vi|en|auto (mặc định: theo cài đặt, rồi theo ngôn ngữ Windows; biến môi trường TFA_LANG)'));
  Say(_('Mẫu tên file: {name} {date} {time} {host}'));
  Say(_('VD: tFolderAudit.exe --scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf"'));
  Say(_('Mã thoát: 0 xong · 1 lỗi · 2 sai tham số'));
  Say(_('Trong script / PowerShell nên dùng bản dòng lệnh tFolderAudit-cli.exe (chờ chạy xong, trả mã thoát).'));
  Say(_('Hướng dẫn đầy đủ kèm ví dụ (trang HTML): --guide [file.html] · trong app: nút ⓘ › Hướng dẫn dòng lệnh'));
  Say(_('Hướng dẫn sử dụng giao diện (trang HTML): --user-guide [file.html] · trong app: F1 hoặc ⓘ › Hướng dẫn sử dụng'));
end;

{ TaoThuMuc: tạo thư mục theo mẫu đã lưu (tên mẫu) hoặc file mẫu; --dry-run chỉ in kế hoạch }
function RunMkdirs(const Tpl: string): Integer;
var
  root, data, tp, dt, log: string;
  o: TMkOptions;
  plan: TMkPlan;
  i, n: Integer;
  dry: Boolean;
  lst: TStringList;
begin
  o := DefaultMkOptions;
  MkEnsureSamples;
  if not MkLoadTemplate(Tpl, tp, dt, o) then
  begin
    Say(_('Lỗi: không tìm thấy mẫu / file mẫu: ') + Tpl);
    lst := TStringList.Create;
    try
      MkListTemplates(lst);
      for i := 0 to lst.Count - 1 do
        Say('  ' + lst[i]);
    finally
      lst.Free;
    end;
    Exit(2);
  end;
  if not ArgValue('--root', root) or (root = '') then
  begin
    Say(_('Lỗi: thiếu --root <thư mục gốc>'));
    Exit(2);
  end;
  if ArgValue('--data', data) and (data <> '') then
  begin
    if not FileExists(data) then
    begin
      Say(_('Lỗi: không có file danh sách: ') + data);
      Exit(2);
    end;
    dt := MkReadDataFile(data);
  end;
  if HasFlag('--no-accent') then
    o.NoAccent := True;
  if HasFlag('--no-header') then
    o.HasHeader := False;
  dry := HasFlag('--dry-run');
  plan := MkBuildPlan(root, tp, dt, o);
  for i := 0 to High(plan.Msgs) do
    Say('! ' + plan.Msgs[i]);
  for i := 0 to High(plan.Items) do
    if dry or (plan.Items[i].Status = MK_ERROR) then
      Say(Format('%s  %s%s', [IfThen(plan.Items[i].Status = MK_NEW, '+', IfThen(plan.Items[i].Status = MK_EXISTS, '=', 'X')),
        plan.Items[i].Rel, IfThen(plan.Items[i].Note <> '', '   (' + plan.Items[i].Note + ')', '')]));
  Say(Format(_('Sẽ tạo %d · đã có %d · lỗi %d'), [plan.NewCount, plan.ExistCount, plan.ErrCount]));
  if (Length(plan.Msgs) > 0) and (Length(plan.Items) = 0) then
    Exit(1);
  if dry then
  begin
    Say(_('Chạy thử (--dry-run): chưa tạo thư mục nào.'));
    Exit(0);
  end;
  n := MkExecute(plan, log);
  Say(Format(_('Đã tạo %d thư mục.'), [n]));
  if log <> '' then
    Say(_('Nhật ký: ') + log);
  if n < plan.NewCount then
    Exit(1);
  Result := 0;
end;

{ Chuỗi sao lưu: cảnh báo sức khoẻ (bản mới nhất quá cũ, thiếu lần, bản nhỏ bất thường) – email theo --mail always|alert }
procedure BackupMail(R: TDupResult; const Files: array of string);
var
  mode: TMailMode;
  v, scope, subj, txt, err, f: string;
  a: TAlertArray;
  g, nNotify: Integer;
  ac: TAlertCfg;
  mc: TMailCfg;
  att: TStringArray;
  sent: Boolean;
begin
  mode := mmNever;
  if HasFlag('--mail') then
  begin
    ArgValue('--mail', v);
    if Copy(v, 1, 2) = '--' then
      v := '';
    if not MailModeFromText(v, mode) then
      mode := mmAlways;
  end;
  a := nil;
  for g := 0 to High(R.Groups) do
    if R.Groups[g].Health <> '' then
      AddAlert(a, akBackup, alWarn, 'backup:' + LowerCase(ExtractFileDir(R.Groups[g].Files[0].Path)) + '|' + LowerCase(R.Groups[g].Key), 1,
        Format(_('Chuỗi sao lưu %s: %s'), [R.Groups[g].Key, R.Groups[g].Health]), ExtractFileDir(R.Groups[g].Files[0].Path));
  if not ArgValue('--mail-scope', scope) or (scope = '') then
    scope := 'backup:' + LowerCase(R.Root);
  ac := LoadAlertCfg;
  nNotify := ApplyAlertState(scope, a, ac.RepeatDays, nil);
  sent := False;
  if ((mode = mmAlways) or ((mode = mmAlert) and (nNotify > 0))) and ProAllowed(pfEmail) then
  begin
    mc := LoadMailCfg;
    ArgSet('--mail-to', mc.ToList);
    if MailCfgProblem(mc) = '' then
    begin
      subj := IfThen(Length(a) > 0, Format(_('%d chuỗi sao lưu cần chú ý'), [Length(a)]), _('Sao lưu: ổn')) + ' – ' +
        ExtractFileName(ExcludeTrailingPathDelimiter(R.Root)) + ' (' + FormatDateTime('dd"/"mm"/"yyyy hh:nn', Now) + ')';
      txt := AppName + ' – ' + R.Root + LineEnding + _('Chính sách giữ: ') + SeriesPolicyText(R.Opt.Series) + LineEnding +
        Format(_('%d chuỗi · %d bản ngoài chính sách · giải phóng được %s'), [Length(R.Groups), R.ExtraFiles, FmtSize(R.Wasted)]) +
        LineEnding + LineEnding;
      if Length(a) > 0 then
        txt := txt + AlertsText(a) + LineEnding
      else
        txt := txt + _('Mọi chuỗi sao lưu đều đều đặn, không có bản bất thường.') + LineEnding + LineEnding;
      att := nil;
      for f in Files do
        if (f <> '') and FileExists(f) then
        begin
          SetLength(att, Length(att) + 1);
          att[High(att)] := f;
        end;
      txt := txt + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · tinsoftware.net';
      sent := SendMail(mc, subj, txt, '', att, err);
      if sent then
        Say(_('Đã gửi email tới ') + mc.ToList)
      else
        Say(_('Không gửi được email: ') + err);
    end;
  end;
  CommitAlertState(scope, a, sent);
  WriteRunInfo(Length(a), nNotify, sent, IfThen(Length(a) > 0, Format(_('%d chuỗi sao lưu cần chú ý'), [Length(a)]), ''));
end;

{ TrungLap: tìm file trùng (chỉ báo cáo – dòng lệnh không xoá / dời file) }
{ Tìm file › Theo loại – trả 3 khi nhận diện loại thật thấy file có vấn đề }
function RunTypeCli(Root: TDirNode; const Groups: string; AReal, OnlyIssues: Boolean; const CsvFile: string; Sep: Char): Integer;
var
  o: TFtOptions;
  items, outp: TFtItemArray;
  i, n, iss: Integer;
  sz: Int64;
begin
  Result := 0;
  o := Default(TFtOptions);
  o.Groups := Groups;
  o.Real := AReal;
  o.UseCache := True;
  items := FtCollect(Root, o);
  if AReal then
  begin
    Say(Format(_('Đang nhận diện loại thật %s file…'), [FmtInt(Length(items))]));
    FtDetectAll(items, o, nil, nil);
    FtFilterGroups(items, Groups);
  end;
  sz := 0;
  iss := 0;
  for i := 0 to High(items) do
  begin
    Inc(sz, items[i].Dir.Files[items[i].Idx].Size);
    if FtIsIssue(items[i].Status) then
      Inc(iss);
  end;
  Say(Format(_('Theo loại (%s): %s file · %s'), [IfThen(Groups = '', _('mọi nhóm'), Groups), FmtInt(Length(items)), FmtSize(sz)]));
  if Length(items) > 0 then
    Say('  ' + FtSummary(items));
  if AReal then
  begin
    Say(Format(_('  Loại thật: đuôi sai %s · không đuôi %s · giả dạng %s · nội dung không khớp %s'),
      [FmtInt(FtCountStatus(items, TS_WRONG)), FmtInt(FtCountStatus(items, TS_NOEXT)), FmtInt(FtCountStatus(items, TS_DISGUISE)),
       FmtInt(FtCountStatus(items, TS_MISMATCH))]));
    n := 0;
    for i := 0 to High(items) do
      if FtIsIssue(items[i].Status) and (n < 10) then
      begin
        Say('  ! ' + FtPath(items[i]) + ' – ' + FtStatusName(items[i].Status) + IfThen(items[i].Note <> '', ': ' + items[i].Note, ''));
        Inc(n);
      end;
    if iss > n then
      Say(Format(_('  … và %s file khác'), [FmtInt(iss - n)]));
    if iss > 0 then
      Result := 3;
  end;
  if OnlyIssues then
  begin
    outp := nil;
    SetLength(outp, iss);
    n := 0;
    for i := 0 to High(items) do
      if FtIsIssue(items[i].Status) then
      begin
        outp[n] := items[i];
        Inc(n);
      end;
  end
  else
    outp := items;
  ForceDirectories(ExtractFileDir(ExpandFileName(CsvFile)));
  FtWriteCsv(outp, CsvFile, Sep);
  Say('  → ' + CsvFile);
end;

function RunDupCli(Root: TDirNode; const UnitRows: TUnitRowArray; const OutHtml, OutCsv: string; Sayer: TCliSay): Integer;
var
  opt: TDupOptions;
  st: TAppSettings;
  v: string;
  r: TDupResult;
  i, sortBy, nWarn: Integer;
begin
  Result := 0;
  opt := Default(TDupOptions);
  st := TAppSettings.Create;
  try
    st.Load;
    opt.MinSize := st.DupMinSize;
    opt.Cats := st.DupCat;
    opt.Keep := st.DupKeep;
    opt.PreferDir := st.DupPreferDir;
    opt.UseCache := st.DupCache;
    opt.Mode := DM_CONTENT;   // dòng lệnh: mặc định trùng nội dung (như trước) – đổi bằng --dup-mode
    opt.MinSim := st.DupSim;
    opt.SeriesAcrossDirs := st.DupAcross;
    opt.Series := DefaultSeriesPolicy;
    ParseSeriesPolicy(st.DupPolicy, opt.Series);
    sortBy := st.DupSort;
  finally
    st.Free;
  end;
  if ArgValue('--dup-mode', v) then
  begin
    opt.Mode := DupModeOfKey(v);
    if opt.Mode < 0 then
    begin
      Say(_('Lỗi: --dup-mode phải là content, name, similar hoặc series'));
      Exit(2);
    end;
  end;
  if (opt.Mode <> DM_CONTENT) and not ProAllowed(pfDupName) then
  begin
    Say(ProLockedMsg(pfDupName));
    Exit(2);
  end;
  if ArgValue('--dup-min', v) then
  begin
    opt.MinSize := ParseSizeText(v, -1);
    if opt.MinSize < 0 then
    begin
      Say(_('Lỗi: --dup-min không hợp lệ, VD 500KB, 1MB, 2GB'));
      Exit(2);
    end;
  end
  else if opt.Mode <> DM_CONTENT then
    opt.MinSize := 0;   // tìm theo tên: mặc định xét mọi cỡ
  ArgSet('--dup-types', opt.Cats);
  if ArgValue('--dup-keep', v) then
  begin
    if SameText(v, 'newest') then opt.Keep := KEEP_NEWEST
    else if SameText(v, 'shortest') then opt.Keep := KEEP_SHORT
    else if SameText(v, 'oldest') then opt.Keep := KEEP_OLDEST
    else
    begin
      opt.Keep := KEEP_PREFER;
      opt.PreferDir := v;
    end;
  end;
  if ArgValue('--dup-sim', v) then
    opt.MinSim := EnsureRange(StrToIntDef(v, 85), 50, 100);
  if ArgValue('--dup-policy', v) and not ParseSeriesPolicy(v, opt.Series) then
  begin
    Say(_('Lỗi: --dup-policy không hợp lệ, VD keep:7 · age:90,3 · 7d,4w,12m,2y'));
    Exit(2);
  end;
  if HasFlag('--dup-across-dirs') then
    opt.SeriesAcrossDirs := True;
  if ArgValue('--dup-sort', v) then
    sortBy := Max(0, AnsiIndexText(v, ['waste', 'name', 'size', 'date', 'count', 'path']));
  if HasFlag('--no-dup-cache') then
    opt.UseCache := False;
  if opt.Mode = DM_CONTENT then
    Say(Format(_('Đang tìm file trùng (≥ %s)…'), [FmtSize(opt.MinSize)]))
  else
    Say(Format(_('Đang tìm: %s…'), [DupModeName(opt.Mode)]));
  r := DupRunAny(Root, opt, UnitRows, nil);
  try
    r.SortGroups(sortBy);
    if opt.Mode = DM_SERIES then
    begin
      nWarn := 0;
      for i := 0 to High(r.Groups) do
        if r.Groups[i].Health <> '' then
          Inc(nWarn);
      Say(Format(_('Chuỗi sao lưu: %s chuỗi · %s bản ngoài chính sách (%s) · giải phóng được %s · %s chuỗi cần chú ý'),
        [FmtInt(Length(r.Groups)), FmtInt(r.ExtraFiles), SeriesPolicyText(opt.Series), FmtSize(r.Wasted), FmtInt(nWarn)]));
      for i := 0 to High(r.Groups) do
        if r.Groups[i].Health <> '' then
          Say('  ! ' + r.Groups[i].Key + ' – ' + r.Groups[i].Health);
      if nWarn > 0 then
        Result := 3;   // giống kiểm tra danh mục: có chuỗi cần chú ý
    end
    else
      Say(Format(_('Trùng lặp: %s nhóm · %s bản thừa · lãng phí %s · đọc %s · %s'), [FmtInt(Length(r.Groups)),
        FmtInt(r.ExtraFiles), FmtSize(r.Wasted), FmtSize(r.BytesRead), FmtDuration(r.ElapsedMs)]));
    if r.Ignored > 0 then
      Say(Format(_('  %d nhóm đã đánh dấu "Không phải trùng" – không tính'), [r.Ignored]));
    if OutHtml <> '' then
    begin
      ForceDirectories(ExtractFileDir(ExpandFileName(OutHtml)));
      WriteDupHtml(r, OutHtml);
      Say('  → ' + OutHtml);
    end;
    if OutCsv <> '' then
    begin
      ForceDirectories(ExtractFileDir(ExpandFileName(OutCsv)));
      WriteDupCsv(r, OutCsv);
      Say('  → ' + OutCsv);
    end;
    i := r.ReadErrors;
    if i > 0 then
      Say(Format(_('  %d file không đọc được (đang khoá / không có quyền)'), [i]));
    if opt.Mode = DM_SERIES then
      BackupMail(r, [OutHtml, OutCsv]);
  finally
    r.Free;
  end;
end;

{ Bảo mật & tuân thủ (chỉ đọc) }
function RunSecCli(Root: TDirNode; const OutHtml, OutCsv: string): Integer;
var
  opt: TSecOptions;
  r: TSecResult;
  vr: TVolResult;
  items: TSecItemArray;
  cancel: Boolean;
  l: TSecLevel;
  l2: Integer;
  s: string;
begin
  Result := 0;
  opt := DefaultSecOptions;
  opt.Deep := HasFlag('--sec-deep');
  Say(_('Đang kiểm tra bảo mật…'));
  r := SecQuick(Root, opt);
  vr := nil;
  try
    if opt.Deep then
    begin
      items := SecCollect(Root, opt);
      Say(Format(_('Kiểm tra sâu %s mục…'), [FmtInt(Length(items))]));
      cancel := False;
      SecDeep(r, items, nil, cancel);
    end;
    if not HasFlag('--no-volume') then
    begin
      if GetEnvironmentVariable('TFA_DEMO_VOL') <> '' then
        vr := DemoVolumes(Root.Name)
      else
        vr := CheckVolumes(Root.Name, nil);
    end;
    s := '';
    for l := slHigh to slInfo do
      s := s + IfThen(s <> '', ' · ') + SecLevelName(l) + ' ' + IntToStr(r.LevelCount(l));
    Say(_('Bảo mật: ') + s + IfThen(vr <> nil, Format(_(' · ổ đĩa & chia sẻ: %d mục cần chú ý'), [Length(vr.Notes)])));
    if vr <> nil then
      for l2 := 0 to High(vr.Msgs) do
        Say('! ' + vr.Msgs[l2]);
    if OutHtml <> '' then
    begin
      ForceDirectories(ExtractFileDir(ExpandFileName(OutHtml)));
      WriteSecHtml(r, vr, OutHtml);
      Say('  → ' + OutHtml);
    end;
    if OutCsv <> '' then
    begin
      ForceDirectories(ExtractFileDir(ExpandFileName(OutCsv)));
      WriteSecCsv(r, OutCsv);
      Say('  → ' + OutCsv);
    end;
  finally
    vr.Free;
    r.Free;
  end;
end;

procedure RunOpenCli(const Root, OutCsv: string);
var
  vr: TVolResult;
begin
  Say(_('Đang đọc file đang mở…'));
  if GetEnvironmentVariable('TFA_DEMO_VOL') <> '' then
    vr := DemoVolumes(Root)
  else
    vr := CheckVolumes(Root, nil);
  try
    Say(Format(_('File đang mở: %d trong thư mục · %d phiên SMB'), [Length(vr.OpenFiles), Length(vr.Sessions)]));
    ForceDirectories(ExtractFileDir(ExpandFileName(OutCsv)));
    WriteOpenCsv(vr, OutCsv);
    Say('  → ' + OutCsv);
  finally
    vr.Free;
  end;
end;

{ --compare-dirs <A> --against <B | danh mục> · --verify <danh mục> [--root <thư mục>] – chỉ đọc }
type
  TCliCmp = class
    LastTick: QWord;
    procedure Prog(const Stage: string; Done, Total: Int64; var Cancel: Boolean);
  end;

procedure TCliCmp.Prog(const Stage: string; Done, Total: Int64; var Cancel: Boolean);
begin
  if (Total > 0) and (GetTickCount64 - LastTick >= 5000) then
  begin
    LastTick := GetTickCount64;
    Say('  ' + FmtSize(Done) + ' / ' + FmtSize(Total) + ' …');
  end;
end;

function CliScanTree(const Path: string): TDirNode;
var
  job: TScanJob;
  sopt: TScanOptions;
  v: string;
begin
  sopt := DefaultScanOptions;
  if ArgValue('--threads', v) then
    sopt.Threads := StrToIntDef(v, 0);
  ArgSet('--exclude', sopt.Excludes);
  Say(_('Đang quét ') + Path + ' …');
  job := TScanJob.Create(Path, sopt);
  try
    job.Start;
    while not job.Done do
      Sleep(50);
    Result := job.DetachRoot;
    Say(_('Xong: ') + FmtSize(Result.TotalSize) + ' · ' + FmtInt(Result.TotalFiles) + _(' file') + ' · ' +
      FmtDuration(job.ElapsedMs));
  finally
    job.Free;
  end;
end;

{ lịch Kiểm tra SHA-256: file bị sửa / thiếu / thêm so với danh mục → cảnh báo (chống gửi lặp) + email }
procedure VerifyMail(R: TCmpResult; const Dir, Manifest: string; const Files: array of string; var Code: Integer);
var
  mode: TMailMode;
  v, scope, subj, txt, err, f: string;
  a: TAlertArray;
  n, nNotify: Integer;
  ac: TAlertCfg;
  mc: TMailCfg;
  att: TStringArray;
  sent: Boolean;
begin
  mode := mmNever;
  if HasFlag('--mail') then
  begin
    ArgValue('--mail', v);
    if Copy(v, 1, 2) = '--' then
      v := '';
    if not MailModeFromText(v, mode) then
      mode := mmAlways;
  end;
  a := nil;
  n := R.NChanged + R.NOnlyA + R.NOnlyB;
  if R.NChanged > 0 then
    AddAlert(a, akVerify, alCritical, 'verify:' + LowerCase(Manifest), n,
      Format(_('%d file khác danh mục SHA-256 (%d bị sửa · %d thiếu · %d mới)'), [n, R.NChanged, R.NOnlyB, R.NOnlyA]),
      Dir + LineEnding + _('Danh mục: ') + Manifest)
  else if n > 0 then
    AddAlert(a, akVerify, alWarn, 'verify:' + LowerCase(Manifest), n,
      Format(_('%d file khác danh mục SHA-256 (%d thiếu · %d mới)'), [n, R.NOnlyB, R.NOnlyA]),
      Dir + LineEnding + _('Danh mục: ') + Manifest);
  if not ArgValue('--mail-scope', scope) or (scope = '') then
    scope := 'verify:' + LowerCase(Manifest);
  ac := LoadAlertCfg;
  nNotify := ApplyAlertState(scope, a, ac.RepeatDays, nil);
  sent := False;
  if ((mode = mmAlways) or ((mode = mmAlert) and (nNotify > 0))) and ProAllowed(pfEmail) then
  begin
    mc := LoadMailCfg;
    ArgSet('--mail-to', mc.ToList);
    if MailCfgProblem(mc) = '' then
    begin
      subj := IfThen(nNotify > 0, IfThen(R.NChanged > 0, _('KHẨN – '), '') + Format(_('%d file khác danh mục'), [n]),
        _('Kiểm tra SHA-256: khớp')) + ' – ' + ExtractFileName(ExcludeTrailingPathDelimiter(Dir)) + ' (' +
        FormatDateTime('dd"/"mm"/"yyyy hh:nn', Now) + ')';
      txt := AppName + ' – ' + Dir + LineEnding + _('Danh mục: ') + Manifest + LineEnding + LineEnding;
      if Length(a) > 0 then
        txt := txt + AlertsText(a) + LineEnding
      else
        txt := txt + _('Thư mục khớp hoàn toàn với danh mục.') + LineEnding + LineEnding;
      att := nil;
      for f in Files do
        if (f <> '') and FileExists(f) then
        begin
          SetLength(att, Length(att) + 1);
          att[High(att)] := f;
        end;
      txt := txt + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · tinsoftware.net';
      if (R.NChanged > 0) and (ac.UrgentTo <> '') then
        mc.ToList := MergeAddrs(mc.ToList, ac.UrgentTo);
      sent := SendMail(mc, subj, txt, '', att, err);
      if sent then
        Say(_('Đã gửi email tới ') + mc.ToList)
      else
        Say(_('Không gửi được email: ') + err);
    end;
  end;
  CommitAlertState(scope, a, sent);
  WriteRunInfo(Length(a), nNotify, sent, IfThen(n > 0, Format(_('%d file khác danh mục'), [n]), ''));
end;

{ Sức khoẻ ổ đĩa: đọc S.M.A.R.T. mọi ổ → in kết quả / JSON; PRO: báo cáo HTML / CSV, xu hướng, cảnh báo + email.
  Mã thoát: 0 mọi ổ tốt · 3 có ổ cần chú ý / nguy hiểm · 1 không đọc được ổ nào · 2 thiếu PRO cho tuỳ chọn đã chọn }
function RunDiskHealthCli: Integer;
var
  a: TDiskHealthArray;
  err, v, fHtml, fCsv, scope, subj, txt: string;
  pro, wantAlerts, sent: Boolean;
  mode: TMailMode;
  al: TAlertArray;
  ac: TAlertCfg;
  mc: TMailCfg;
  nNotify, nProb: Integer;
  att: TStringArray;
  e: string;
begin
  DiskHealthInit;
  a := ReadDiskHealth(err, True);
  pro := ProAllowed(pfDiskHealth);
  fHtml := '';
  fCsv := '';
  ArgValue('--html', fHtml);
  ArgValue('--csv', fCsv);
  mode := mmNever;
  if HasFlag('--mail') then
  begin
    ArgValue('--mail', v);
    if Copy(v, 1, 2) = '--' then
      v := '';
    if not MailModeFromText(v, mode) then
      mode := mmAlways;
  end;
  wantAlerts := HasFlag('--alerts') or (mode <> mmNever);
  if ((fHtml <> '') or (fCsv <> '') or wantAlerts) and not pro then
  begin
    Say(ProLockedMsg(pfDiskHealth));
    fHtml := '';
    fCsv := '';
    wantAlerts := False;
    mode := mmNever;
    Result := 2;
  end
  else
    Result := 0;
  if HasFlag('--json') then
    Say(SmartJson(a))
  else
    Say(DiskHealthText(a, err, pro));
  if fHtml <> '' then
  begin
    WriteDiskHealthHtml(a, err, True, fHtml);
    if not HasFlag('--json') then
      Say(_('Đã ghi báo cáo HTML: ') + fHtml);
  end;
  if fCsv <> '' then
  begin
    WriteDiskHealthCsv(a, fCsv);
    if not HasFlag('--json') then
      Say(_('Đã ghi CSV: ') + fCsv);
  end;
  nProb := DiskProblemCount(a);
  if wantAlerts then
  begin
    al := DiskHealthAlerts(a);
    if not ArgValue('--mail-scope', scope) or (scope = '') then
      scope := 'disk-health';
    ac := LoadAlertCfg;
    nNotify := ApplyAlertState(scope, al, ac.RepeatDays, nil);
    if not HasFlag('--json') and (Length(al) > 0) then
      Say(AlertsText(al));
    sent := False;
    if ((mode = mmAlways) or ((mode = mmAlert) and (nNotify > 0))) and ProAllowed(pfEmail) then
    begin
      mc := LoadMailCfg;
      ArgSet('--mail-to', mc.ToList);
      if MailCfgProblem(mc) = '' then
      begin
        subj := IfThen(HasCritical(al), _('KHẨN – '), '') + IfThen(nProb > 0,
          Format(_('%d ổ cứng cần chú ý'), [nProb]), _('Sức khoẻ ổ đĩa: tốt')) + ' – ' + MachineName + ' (' +
          FormatDateTime('dd"/"mm"/"yyyy hh:nn', Now) + ')';
        txt := '';
        if Length(al) > 0 then
          txt := AlertsText(al) + LineEnding;
        txt := txt + DiskHealthText(a, err, True) + LineEnding + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · tinsoftware.net';
        att := nil;
        if (fHtml <> '') and FileExists(fHtml) then
        begin
          SetLength(att, 1);
          att[0] := fHtml;
        end;
        if HasCritical(al) and (ac.UrgentTo <> '') then
          mc.ToList := MergeAddrs(mc.ToList, ac.UrgentTo);
        sent := SendMail(mc, subj, txt, '', att, e);
        if sent then
          Say(_('Đã gửi email tới ') + mc.ToList)
        else
          Say(_('Không gửi được email: ') + e);
      end
      else
        Say(_('Chưa cấu hình email: ') + MailCfgProblem(mc));
    end;
    CommitAlertState(scope, al, sent);
    WriteRunInfo(Length(al), nNotify, sent, IfThen(nProb > 0, Format(_('%d ổ cứng cần chú ý'), [nProb]), ''));
  end;
  if Length(a) = 0 then
    Exit(1);
  if (Result = 0) and (nProb > 0) then
    Result := 3;
end;

{ extension trình duyệt tKit tinsoftware (tkit_browser): --browser-status · --browser-install [ds] · --browser-uninstall [ds] }
function RunBrowserCli: Integer;
var
  b: TKitBrowser;
  st: TKitBrowserState;
  lst, m, exe, nm: string;
  c: Char;
  k: Integer;
  ok, any: Boolean;
begin
  Result := 0;
  any := False;
  // trình duyệt chạy bản dòng lệnh (tFolderAudit-cli) – gọi từ tFolderAudit.exe thì dùng bản dòng lệnh bên cạnh nếu có
  exe := FullPathUtf8(ArgStr(0));
  {$IFDEF WINDOWS}
  m := ExtractFilePath(exe) + 'tFolderAudit-cli.exe';
  {$ELSE}
  m := ExtractFilePath(exe) + 'tfolderaudit-cli';
  {$ENDIF}
  if FileExists(m) then
    exe := m;
  lst := '';
  if not ArgValue('--browser-install', lst) then
    ArgValue('--browser-uninstall', lst);
  lst := LowerCase(lst);
  if Copy(lst, 1, 1) = '-' then
    lst := '';
  for b := Low(TKitBrowser) to High(TKitBrowser) do
  begin
    st := KitBrowserState('tfa', b);
    if HasOpt('--browser-status') then
    begin
      // cột 16 ký tự (đếm ký tự UTF-8, không đếm byte – "Cốc Cốc")
      nm := KIT_BROWSER_NAMES[b];
      k := 0;
      for c in nm do
        if (Ord(c) and $C0) <> $80 then
          Inc(k);
      Say(Format('%s%s', [nm + StringOfChar(' ', Max(1, 16 - k)), IfThen(st.Registered, _('đã kết nối'), IfThen(not st.Present, _('không thấy trên máy'),
        _('chưa kết nối')))]));
      if st.Registered then
        Say('                ' + st.Detail);
      Continue;
    end;
    // không ghi danh sách → mọi trình duyệt có trên máy; có danh sách → đúng các trình duyệt đó (kể cả chưa thấy thư mục)
    nm := LowerCase(StringReplace(StringReplace(StringReplace(KIT_BROWSER_NAMES[b], 'Google ', '', []), 'Microsoft ', '', []),
      ' ', '', [rfReplaceAll]));
    if lst = '' then
    begin
      if HasOpt('--browser-install') and not st.Present then
        Continue;
      if not HasOpt('--browser-install') and not st.Registered then
        Continue;
    end
    else if (Pos(nm, lst) = 0) and not ((b = kbCocCoc) and (Pos('coccoc', lst) > 0)) then
      Continue;
    any := True;
    if HasOpt('--browser-install') then
      ok := KitBrowserInstall('tfa', exe, b, m)
    else
      ok := KitBrowserUninstall('tfa', b, m);
    Say(m);
    if not ok then
      Result := 1;
  end;
  if HasOpt('--browser-install') and not any then
  begin
    Say(_('Không thấy trình duyệt hỗ trợ trên máy này.'));
    Result := 1;
  end
  else if HasOpt('--browser-uninstall') and not any then
    Say(_('Chưa kết nối trình duyệt nào.'));
end;

function RunMcpClientsCli: Integer;
var
  v, msg, roots, exe: string;
  i: Integer;
  st: TMcpClientState;
  remove, ok, any: Boolean;
  extra: array of string;
begin
  Result := 0;
  exe := FullPathUtf8(ArgStr(0));
  if HasFlag('--mcp-clients') then
  begin
    for i := 0 to High(MCP_CLIENTS) do
    begin
      st := McpClientState(i);
      Say(Format('%-16s %-20s %s', [MCP_CLIENTS[i].Key, MCP_CLIENTS[i].Name,
        IfThen(st.Broken, _('cấu hình lỗi / đặt sai chỗ – chạy --mcp-install để sửa'), IfThen(st.Configured, _('đã thêm'),
        IfThen(st.Installed, _('có trên máy – chưa thêm'), _('không thấy trên máy'))))]));
      if st.Installed or st.Configured then
        for v in st.Files do
          Say('                 ' + v);
    end;
    Exit(0);
  end;
  remove := ArgValue('--mcp-uninstall', v);
  if not remove then
    ArgValue('--mcp-install', v);
  extra := nil;
  if ArgValue('--mcp-roots', roots) and (roots <> '') then
  begin
    SetLength(extra, 2);
    extra[0] := '--mcp-roots';
    extra[1] := roots;
  end;
  if HasFlag('--mcp-allow-write') then
  begin
    SetLength(extra, Length(extra) + 1);
    extra[High(extra)] := '--mcp-allow-write';
  end;
  any := False;
  for i := 0 to High(MCP_CLIENTS) do
  begin
    if SameText(v, 'all') then
    begin
      st := McpClientState(i);
      if not (st.Installed or (remove and st.Configured)) then
        Continue;
    end
    else if not SameText(v, MCP_CLIENTS[i].Key) then
      Continue;
    any := True;
    if remove then
      ok := McpClientUninstall(i, msg)
    else
      ok := McpClientInstall(i, exe, extra, msg);
    Say(MCP_CLIENTS[i].Name + ': ' + IfThen(ok, IfThen(remove, _('đã gỡ'), _('đã thêm')), _('lỗi')));
    if msg <> '' then
      Say('  ' + StringReplace(msg, LineEnding, LineEnding + '  ', [rfReplaceAll]));
    if not ok then
      Result := 1;
  end;
  if not any then
  begin
    Say(_('Lỗi: cần tên trợ lý AI hoặc all – xem --mcp-clients'));
    Exit(2);
  end;
  if not remove then
    Say(_('Thoát hẳn trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại để nhận máy chủ MCP.'));
  if not ProAllowed(pfMcp) then
    Say(ProLockedMsg(pfMcp));
end;

function IndexOfInt(const A: array of Integer; V: Integer): Integer;
var
  i: Integer;
begin
  for i := 0 to High(A) do
    if A[i] = V then
      Exit(i);
  Result := -1;
end;

{ giá trị tuỳ chọn có thể bỏ trống: "--x --yes" → '' (không lấy tham số khác làm giá trị) }
function OptArg(const Name: string): string;
begin
  if not ArgValue(Name, Result) or (Copy(Result, 1, 2) = '--') then
    Result := '';
end;

{ Rà soát quyền định kỳ & Bẫy mã độc tống tiền }
function RunReviewCanaryCli: Integer;
var
  v, f, err, id, units: string;
  c: TReviewCampaign;
  l: TStringArray;
  log: TStringList;
  i, n, ok, fail, months: Integer;
  hits: TCanaryHitArray;
  t0: QWord;
  mins: Integer;

  function LoadCamp(const AId: string): Boolean;
  var
    x: string;
  begin
    x := AId;
    if x = '' then
    begin
      l := ReviewList;
      if Length(l) = 0 then
      begin
        Say(_('Chưa có đợt rà soát nào.'));
        Exit(False);
      end;
      x := l[0];
    end;
    Result := ReviewLoad(x, c, err);
    if not Result then
      Say(err);
  end;

begin
  Result := 0;
  // ----- rà soát quyền -----
  if HasOpt('--access-review-list') then
  begin
    l := ReviewList;
    if Length(l) = 0 then
      Say(_('Chưa có đợt rà soát nào.'));
    for i := 0 to High(l) do
      if ReviewLoad(l[i], c, err) then
        Say(TrimRight(Copy(ReviewText(c), 1, Pos(LineEnding, ReviewText(c)) - 1)));
    Exit;
  end;
  if ArgValue('--access-review-import', v) then
  begin
    ArgValue('--id', id);
    if not LoadCamp(id) then
      Exit(1);
    if not ReviewImportCsv(c, v, ExtractFileName(v), n, err) then
    begin
      Say(err);
      Exit(1);
    end;
    if err <> '' then
      Say(err);
    ReviewSave(c, err);
    Say(Format(_('Đã nhập %d quyết định vào đợt %s.'), [n, c.Id]));
    Exit;
  end;
  if HasOpt('--access-review-apply') then
  begin
    id := OptArg('--access-review-apply');
    if not LoadCamp(id) then
      Exit(1);
    if not ProAllowed(pfAccessReview) then
    begin
      Say(ProLockedMsg(pfAccessReview));
      Exit(4);
    end;
    if not HasFlag('--yes') then
    begin
      Say(TrimRight(ReviewText(c)));
      Say(_('Chạy thử – thêm --yes để thu hồi các mục THU HỒI.'));
      Exit(2);
    end;
    log := TStringList.Create;
    try
      ReviewApply(c, log, ok, fail);
      ReviewSave(c, err);
      for i := 0 to log.Count - 1 do
        Say(log[i]);
      Say(Format(_('Đã thu hồi %d · không làm được %d'), [ok, fail]));
      if fail > 0 then
        Result := 1;
    finally
      log.Free;
    end;
    Exit;
  end;
  if HasOpt('--access-review-minutes') then
  begin
    id := OptArg('--access-review-minutes');
    if not LoadCamp(id) then
      Exit(1);
    if not ArgValue('--out', f) or (f = '') then
      f := 'BienBan_RaSoatQuyen_' + c.Id + '.html';
    ReviewWriteMinutes(c, f);
    Say(_('Đã ghi ') + f);
    Exit;
  end;
  if HasOpt('--access-review') then
  begin
    v := OptArg('--access-review');
    if v = '' then
    begin
      // không có thư mục: in đợt gần nhất
      if not LoadCamp('') then
        Exit(1);
      if HasFlag('--json') then
        Say(ReviewText(c))
      else
        Say(TrimRight(ReviewText(c)));
      Exit;
    end;
    if ArgValue('--if-due', f) then
    begin
      months := Max(1, StrToIntDef(f, 3));
      if not ReviewDue(months) then
      begin
        Say(Format(_('Đợt rà soát gần nhất chưa quá %d tháng – không lập đợt mới.'), [months]));
        Exit;
      end;
    end;
    ArgValue('--units', units);
    if not ArgValue('--days', f) then
      f := '14';
    if not ReviewBuild(NormDir(v), ReviewTargetsFromSpec(NormDir(v), units), StrToIntDef(f, 14), HasFlag('--admins'), c, err) then
    begin
      Say(err);
      Exit(1);
    end;
    if not ReviewSave(c, err) then
    begin
      Say(err);
      Exit(1);
    end;
    Say(TrimRight(ReviewText(c)));
    if ArgValue('--csv', f) and (f <> '') then
    begin
      ReviewWriteCsv(c, '', f);
      Say(_('Đã ghi ') + f);
    end;
    if HasFlag('--send') then
    begin
      if not ProAllowed(pfAccessReview) then
      begin
        Say(ProLockedMsg(pfAccessReview));
        Exit(4);
      end;
      log := TStringList.Create;
      try
        n := ReviewSendMails(c, log, err);
        ReviewSave(c, err);
        for i := 0 to log.Count - 1 do
          Say(log[i]);
        if err <> '' then
        begin
          Say(err);
          Result := 1;
        end;
      finally
        log.Free;
      end;
    end;
    Exit;
  end;
  // ----- bẫy mã độc tống tiền -----
  if ArgValue('--canary-place', v) then
  begin
    n := CanaryPlace(v, err);
    if err <> '' then
      Say(err);
    Say(Format(_('Đã đặt %d file mồi ở %s.'), [n, NormDir(v)]));
    if n = 0 then
      Result := 1;
    Exit;
  end;
  if HasOpt('--canary-remove') then
  begin
    v := OptArg('--canary-remove');
    if SameText(v, 'all') then
      v := '';
    Say(Format(_('Đã gỡ %d file mồi.'), [CanaryRemove(v)]));
    Exit;
  end;
  if HasOpt('--canary-rearm') then
  begin
    v := OptArg('--canary-rearm');
    Say(Format(_('Đã đặt lại %d file mồi.'), [CanaryRearm(v)]));
    Exit;
  end;
  if HasOpt('--canary-list') then
  begin
    if HasFlag('--json') then
      Say(CanaryJson(CanaryLoad))
    else
      Say(TrimRight(CanaryText(CanaryLoad)));
    Exit;
  end;
  if HasOpt('--canary-check') or HasOpt('--canary-watch') then
  begin
    mins := 0;
    if ArgValue('--canary-watch', v) then
    begin
      if not ProAllowed(pfCanary) then
      begin
        Say(ProLockedMsg(pfCanary));
        Exit(4);
      end;
      mins := EnsureRange(StrToIntDef(v, 59), 1, 1440);
    end;
    if Length(CanaryLoad) = 0 then
    begin
      Say(_('Chưa đặt file mồi nào.'));
      Exit;
    end;
    log := TStringList.Create;
    try
      t0 := GetTickCount64;
      repeat
        hits := CanaryCheck(ProAllowed(pfCanary), log);
        for i := 0 to log.Count - 1 do
          Say(log[i]);
        log.Clear;
        if Length(hits) > 0 then
          Result := 3;
        if mins = 0 then
          Break;
        Sleep(30000);
      until GetTickCount64 - t0 >= QWord(mins) * 60000;
      if Result = 0 then
        Say(Format(_('File mồi nguyên vẹn (%d file).'), [Length(CanaryLoad)]));
    finally
      log.Free;
    end;
    Exit;
  end;
end;

{ Kiểm tra truy cập, quyền tạm thời, tăng trưởng gần đây, hồ sơ, chuyển máy chủ, chi phí }
function RunAccessCli: Integer;
var
  v, u, f, err, ace, reason: string;
  r: TAccessResult;
  lvl: TGrantLevel;
  g: TTempGrant;
  a, soon: TTempGrantArray;
  days, n: Integer;
  log: TStringList;
  gr: TGrowthResult;
  over: TGrowthGroupArray;
  og: TGrowthGroup;
  hours: Integer;
  agb: Double;
  mode: TMailMode;
  mc: TMailCfg;
  m: TMigState;
  i: Integer;
  c: TCostCfg;
begin
  Result := 0;
  if ArgValue('--access-check', v) then
  begin
    if not ArgValue('--user', u) then
    begin
      Say(_('Cần --user <tài khoản>'));
      Exit(2);
    end;
    r := AccessCheck(u, v);
    if HasFlag('--json') then
      Say(AccessJson(r))
    else
      Say(TrimRight(AccessText(r)));
    if not r.Ok then
      Exit(1);
    if r.Level = lvNone then
      Result := 3;
    Exit;
  end;
  if ArgValue('--grant', v) then
  begin
    if not ArgValue('--user', u) or not ArgValue('--level', f) or not GrantLevelFromText(f, lvl) then
    begin
      Say(_('Cần --user <tài khoản> --level read|modify'));
      Exit(2);
    end;
    days := 0;
    if ArgValue('--days', f) then
      days := StrToIntDef(f, 0);
    reason := '';
    ArgValue('--reason', reason);
    if (days > 0) and not ProAllowed(pfTempAccess) then
    begin
      Say(ProLockedMsg(pfTempAccess));
      Exit(2);
    end;
    if not HasFlag('--yes') then
    begin
      Say(Format(_('Chạy thử: sẽ cấp quyền %s cho %s ở %s%s. Thêm --yes để thực hiện.'), [GrantLevelName(lvl), u, v,
        IfThen(days > 0, ' ' + Format(_('trong %d ngày (tự thu hồi)'), [days]), '')]));
      Exit;
    end;
    if days > 0 then
    begin
      if not TempGrant(NormDir(v), u, lvl, Now + days, reason, g, err) then
      begin
        Say(err);
        Exit(1);
      end;
      Say(Format(_('Đã cấp quyền %s cho %s đến %s (mã %s).'), [GrantLevelName(lvl), u, FmtDate(g.Expires), g.Id]));
      if err <> '' then
        Say(err);
    end
    else if PermGrant(NormDir(v), u, lvl, ace, err) then
      Say(Format(_('Đã cấp quyền %s cho %s ở %s.'), [GrantLevelName(lvl), u, v]))
    else
    begin
      Say(err);
      Exit(1);
    end;
    Exit;
  end;
  if HasOpt('--temp-access-list') then
  begin
    a := TempLoad;
    if HasFlag('--json') then
      Say(TempJson(a))
    else
      Say(TrimRight(TempText(a, HasFlag('--all'))));
    Exit;
  end;
  if ArgValue('--temp-access-revoke', v) then
  begin
    if TempRevoke(v, err) then
      Say(_('Đã thu hồi.') + IfThen(err <> '', ' ' + err, ''))
    else
    begin
      Say(err);
      Exit(1);
    end;
    Exit;
  end;
  if HasOpt('--temp-access-due') then
  begin
    log := TStringList.Create;
    try
      n := TempRevokeDue(log, soon);
      for i := 0 to log.Count - 1 do
        Say(log[i]);
      Say(Format(_('Đã thu hồi %d quyền tạm thời hết hạn.'), [n]));
      if (Length(soon) > 0) or (n > 0) then
      begin
        mc := LoadMailCfg;
        if ProAllowed(pfEmail) and (MailCfgProblem(mc) = '') then
        begin
          f := log.Text;
          for g in soon do
            f := f + Format(_('Sắp hết hạn: quyền %s của %s ở %s – hết hạn %s'), [GrantLevelName(g.Level), g.Account, g.Path,
              FmtDate(g.Expires)]) + LineEnding;
          SendMail(mc, AppName + ': ' + _('Quyền tạm thời'), f, '', [], err);
        end;
      end;
    finally
      log.Free;
    end;
    Exit;
  end;
  if ArgValue('--recent-growth', v) then
  begin
    hours := 24;
    if ArgValue('--hours', f) then
      hours := Max(1, StrToIntDef(f, 24));
    agb := 0;
    if ArgValue('--alert-gb', f) then
      agb := ParseNum(f, 0);
    gr := GrowthScan(v, hours);
    if gr.Err <> '' then
    begin
      Say(gr.Err);
      Exit(1);
    end;
    if HasFlag('--json') then
      Say(GrowthJson(gr))
    else
      Say(TrimRight(GrowthText(gr)));
    if ArgValue('--html', f) then
    begin
      if not ProAllowed(pfGrowth) then
        Say(ProLockedMsg(pfGrowth))
      else
        GrowthHtml(gr, f, agb);
    end;
    over := GrowthOver(gr, agb);
    for og in over do
      Say('! ' + Format(_('%s đã thêm %s (ngưỡng %s GB)'), [og.Name, FmtSize(og.Bytes), FloatToStr(agb)]));
    if Length(over) > 0 then
      Result := 3;
    if HasFlag('--mail') then
    begin
      f := '';
      ArgValue('--mail', f);
      if not MailModeFromText(f, mode) then
        mode := mmAlert;
      if ((mode = mmAlways) or (Length(over) > 0)) and ProAllowed(pfGrowth) and ProAllowed(pfEmail) then
      begin
        mc := LoadMailCfg;
        ArgSet('--mail-to', mc.ToList);
        if MailCfgProblem(mc) = '' then
        begin
          if SendMail(mc, AppName + ': ' + _('Tăng trưởng gần đây') + ' ' + gr.Root, GrowthText(gr), '', [], err) then
            Say(_('Đã gửi email tới ') + mc.ToList)
          else
            Say(_('Không gửi được email: ') + err);
        end;
      end;
    end;
    Exit;
  end;
  if ArgValue('--handover', v) then
  begin
    if not ArgValue('--html', f) then
      f := 'ho-so-he-thong-file.html';
    if HandoverHtml(NormDir(v), nil, f, err) then
      Say(_('Đã tạo ') + ExpandFileName(f))
    else
    begin
      Say(err);
      Exit(1);
    end;
    Exit;
  end;
  if HasOpt('--migrate-check') or HasOpt('--migrate-verify') then
  begin
    m := Default(TMigState);
    if not ArgValue('--src', m.Src) or not ArgValue('--dst', m.Dst) then
    begin
      Say(_('Cần --src <nguồn> --dst <đích>'));
      Exit(2);
    end;
    if HasOpt('--migrate-check') then
    begin
      if not MigPrecheck(m, nil) then
        Result := 3;
      for i := 0 to High(m.Checks) do
        Say(IfThen(m.Checks[i].Level = 2, '[X] ', IfThen(m.Checks[i].Level = 1, '[!] ', '[ok] ')) + m.Checks[i].Text);
    end
    else
    begin
      if not MigVerify(m, nil) then
        Result := 3;
      Say(m.Result[msVerify]);
      if m.Diffs <> nil then
      begin
        for i := 0 to Min(m.Diffs.Count - 1, 100) do
          Say('  ' + m.Diffs[i]);
        m.Diffs.Free;
      end;
    end;
    Exit;
  end;
  if HasOpt('--cost-set') then
  begin
    c := LoadCostCfg;
    ArgValue('--cost-set', f);
    c.PerTB := ParseNum(f, 0);
    if ArgValue('--copies', f) then
      c.Copies := Max(1, ParseNum(f, 2));
    if ArgValue('--currency', f) and (f <> '') then
      c.Currency := f;
    SaveCostCfg(c);
    if c.PerTB > 0 then
      Say(Format(_('Đã lưu. 1 TB ≈ %s/năm.'), [MoneyText(CostYear(Int64(1) shl 40), c.Currency)]))
    else
      Say(_('Đã tắt hiện chi phí.'));
    Exit;
  end;
  Result := 2;
end;

{ Tìm nhanh: --quick-find "<câu tìm>" [--drive C:|/path] [--limit N] [--json]. Mã thoát: 0 có kết quả · 1 không có }
function RunQuickFindCli: Integer;
var
  q, d, v, under: string;
  roots: TStringArray;
  idx: array of TQuickIndex;
  h: TQfHitArray;
  i, total, lim: Integer;
begin
  ArgValue('--quick-find', q);
  lim := 100;
  if ArgValue('--limit', v) then
    lim := Max(1, StrToIntDef(v, 100));
  under := '';
  if ArgValue('--drive', d) and (d <> '') then
  begin
    d := NormDir(d);
    SetLength(roots, 1);
    roots[0] := d;
    {$IFDEF WINDOWS}
    // thư mục trên ổ cục bộ: lập chỉ mục cả ổ (MFT) rồi chỉ lấy kết quả trong thư mục đó
    if (Length(d) > 3) and (d[2] = ':') then
    begin
      roots[0] := Copy(d, 1, 3);
      under := d;
    end;
    {$ENDIF}
  end
  else
    roots := QfDrives;
  SetLength(idx, Length(roots));
  try
    for i := 0 to High(roots) do
    begin
      idx[i] := TQuickIndex.Create(roots[i]);
      idx[i].Build;
      if not HasFlag('--json') then
        Say(Format(_('Chỉ mục %s: %s mục (%s, %s)'), [idx[i].Root, FmtInt(idx[i].Count), idx[i].Source,
          FmtDuration(Round(idx[i].Seconds * 1000))]) + IfThen(idx[i].Note <> '', ' – ' + idx[i].Note, ''));
    end;
    h := QfSearch(idx, q, lim, under, total);
    if HasFlag('--json') then
      Say(QfJson(h, total, q))
    else
    begin
      for i := 0 to High(h) do
        Say(h[i].Path + IfThen(h[i].IsDir, PathDelim, '') + IfThen(h[i].Size >= 0, #9 + FmtSize(h[i].Size), '') +
          IfThen(h[i].Modified > 0, #9 + FmtDate(h[i].Modified), ''));
      Say(Format(_('%s kết quả'), [FmtInt(total)]) + IfThen(total > Length(h), Format(_(' (hiện %d – thêm --limit)'), [Length(h)]), ''));
    end;
    Result := IfThen(total > 0, 0, 1);
  finally
    for i := 0 to High(idx) do
      idx[i].Free;
  end;
end;

{ Khôi phục file bị ẩn (USB): --usb-check (chỉ đọc) · --usb-fix [--quarantine] [--yes] · --usb-undo <nhật ký>.
  Mã thoát: 0 · 3 có dấu hiệu virus shortcut (--usb-check) · 1 lỗi }
function RunUsbCli: Integer;
var
  v, log, err: string;
  r: TUsbResult;
  n: Integer;
begin
  Result := 0;
  if ArgValue('--usb-undo', v) then
  begin
    n := UsbUndo(v, err);
    Say(Format(_('Đã hoàn tác %d mục.'), [n]) + IfThen(err <> '', ' ' + err, ''));
    Exit(IfThen(err <> '', 1, 0));
  end;
  if not ArgValue('--usb-check', v) then
    ArgValue('--usb-fix', v);
  if not DirectoryExists(v) then
  begin
    Say(Format(_('Không thấy thư mục %s'), [v]));
    Exit(1);
  end;
  r := UsbCheck(v);
  if HasOpt('--usb-check') then
  begin
    if HasFlag('--json') then
      Say(UsbJson(r))
    else
      Say(TrimRight(UsbText(r)));
    if r.Infected or (r.Fake > 0) then
      Result := 3;
    Exit;
  end;
  // --usb-fix
  Say(TrimRight(UsbText(r)));
  if not HasFlag('--yes') then
  begin
    Say('');
    Say(Format(_('Chạy thử: sẽ hiện lại %d mục bị ẩn%s. Thêm --yes để thực hiện.'), [r.Hidden,
      IfThen(HasFlag('--quarantine'), Format(_(', cách ly %d mục'), [r.Fake]), '')]));
    Exit;
  end;
  if r.Hidden > 0 then
  begin
    n := UsbUnhide(r, log, err);
    Say(Format(_('Đã hiện lại %d mục.'), [n]) + IfThen(err <> '', ' ' + err, ''));
    Say(_('Nhật ký (hoàn tác bằng --usb-undo): ') + log);
  end;
  if HasFlag('--quarantine') and (r.Fake > 0) then
  begin
    n := UsbQuarantine(r, log, err);
    Say(Format(_('Đã cách ly %d mục.'), [n]) + IfThen(err <> '', ' ' + err, ''));
    Say(_('Nhật ký (hoàn tác bằng --usb-undo): ') + log);
  end;
  if err <> '' then
    Result := 1;
end;

{ Sao lưu & sửa quyền: --perm-backup · --perm-restore [--yes] · --perm-fix --op … [--tree] [--yes].
  Mã thoát: 0 · 3 có mục khác bản sao lưu / cần sửa (chạy thử) · 1 lỗi · 2 thiếu PRO / tham số }
function RunPermFixCli: Integer;
var
  v, f, root, err, bak: string;
  n: Integer;
  ch: TPermChangeArray;
  x: tfa_permfix.TPermChange;
  op: TPermFixOp;
  tree, yes: Boolean;
begin
  Result := 0;
  yes := HasFlag('--yes');
  if ArgValue('--perm-backup', v) then
  begin
    if not ArgValue('--out', f) or (f = '') then
      f := PermBackupDir + FormatDateTime('yyyymmdd-hhnnss', Now) + '_' +
        SafeFileName(ExtractFileName(ExcludeTrailingPathDelimiter(v))) + '.tfaacl';
    if PermBackup(NormDir(v), f, HasFlag('--files'), HasFlag('--sacl'), n, err) then
    begin
      Say(Format(_('Đã sao lưu quyền của %d mục vào %s'), [n, f]));
      if err <> '' then
        Say(_('Bỏ qua: ') + err);
    end
    else
    begin
      Say(err);
      Result := 1;
    end;
    Exit;
  end;
  if ArgValue('--perm-restore', f) then
  begin
    root := '';
    ArgValue('--root', root);
    if not yes then
    begin
      if not PermDiff(f, root, HasFlag('--owner'), ch, err) then
      begin
        Say(err);
        Exit(1);
      end;
      for x in ch do
        Say('  ' + x.Path + IfThen(x.Before <> '', ': ' + x.Before + '  →  ' + x.After, '') + IfThen(x.Note <> '', '  (' + x.Note + ')', ''));
      Say(Format(_('%d mục khác bản sao lưu. Thêm --yes để khôi phục.'), [Length(ch)]));
      if Length(ch) > 0 then
        Result := 3;
      Exit;
    end;
    if PermRestore(f, root, HasFlag('--owner'), n, err) then
      Say(Format(_('Đã khôi phục quyền %d mục.'), [n]) + IfThen(err <> '', ' ' + err, ''))
    else
    begin
      Say(err);
      Result := 1;
    end;
    Exit;
  end;
  // --perm-fix
  ArgValue('--perm-fix', root);
  root := NormDir(root);
  if not ArgValue('--op', v) or not PermFixOpFromText(v, op) then
  begin
    Say(_('Cần --op inherit|reset|orphans|takeown'));
    Exit(2);
  end;
  tree := HasFlag('--tree');
  if (tree or (op = pfoReset)) and not ProAllowed(pfPermFix) then
  begin
    Say(ProLockedMsg(pfPermFix));
    Exit(2);
  end;
  if not PermFix(root, op, tree, not yes, ch, bak, err) then
  begin
    Say(err);
    Exit(1);
  end;
  for x in ch do
    Say('  ' + x.Path + IfThen(x.Before <> '', ': ' + x.Before, '') + IfThen(x.After <> '', '  →  ' + x.After, '') +
      IfThen(x.Note <> '', '  (' + x.Note + ')', ''));
  if not yes then
  begin
    Say(Format(_('Chạy thử – %s: %d mục sẽ thay đổi. Thêm --yes để sửa (tự sao lưu quyền trước).'), [PermFixOpName(op), Length(ch)]));
    if Length(ch) > 0 then
      Result := 3;
  end
  else
  begin
    Say(Format(_('Đã sửa %d mục.'), [Length(ch)]));
    if bak <> '' then
      Say(Format(_('Bản sao lưu trước khi sửa (hoàn tác: --perm-restore "%s" --owner --yes)'), [bak]));
  end;
end;

{ Thùng rác: --recycle-bin (xem) · --empty-recycle-bin (làm trống – thiếu --yes thì chỉ chạy thử).
  PRO: --all-users, --path (máy chủ / NAS), --older-than, --alerts / --mail. Mã thoát: 0 · 3 vượt ngưỡng cảnh báo · 2 thiếu PRO / lỗi tham số }
function RunRecycleCli: Integer;
var
  o: TRecycleOpt;
  r: TRecycleResult;
  v, scope, subj, txt, e, err: string;
  older, n, i, k, nNotify: Integer;
  freed, tot, fr, cnt, byVol: Int64;
  pro, doEmpty, yes, sent: Boolean;
  mode: TMailMode;
  al: TAlertArray;
  ac: TAlertCfg;
  mc: TMailCfg;
  maxGb, maxPct: Double;
  vols: TStringList;
  idx: array of Integer;
begin
  Result := 0;
  pro := ProAllowed(pfRecycle);
  o := DefaultRecycleOpt;
  o.AllUsers := HasFlag('--all-users');
  o.Others := HasFlag('--others');
  ArgValue('--path', o.Extra);
  doEmpty := HasFlag('--empty-recycle-bin');
  yes := HasFlag('--yes');
  older := 0;
  if ArgValue('--older-than', v) then
    older := StrToIntDef(v, 0);
  mode := mmNever;
  if HasFlag('--mail') then
  begin
    ArgValue('--mail', v);
    if Copy(v, 1, 2) = '--' then
      v := '';
    if not MailModeFromText(v, mode) then
      mode := mmAlways;
  end;
  if (o.AllUsers or (o.Extra <> '') or (older > 0) or HasFlag('--alerts') or (mode <> mmNever)) and not pro then
  begin
    Say(ProLockedMsg(pfRecycle));
    Exit(2);
  end;
  if doEmpty and o.AllUsers then
    o.Others := True;    // cần danh sách mục của người khác để xoá
  {$IFDEF WINDOWS}
  if o.AllUsers and not IsElevated then
    Say(_('Cảnh báo: chưa chạy bằng quyền quản trị – chỉ đọc được Thùng rác của tài khoản này.'));
  {$ENDIF}
  r := RecycleScan(o);
  if HasFlag('--json') and not doEmpty then
  begin
    Say(RecycleJson(r));
  end
  else
    Say(RecycleText(r));
  if doEmpty then
  begin
    // ổ cụ thể: --drive D:
    idx := nil;
    if ArgValue('--drive', v) and (v <> '') then
    begin
      for i := 0 to High(r.Bins) do
        if SameText(Copy(r.Bins[i].Volume, 1, Length(v)), v) then
        begin
          SetLength(idx, Length(idx) + 1);
          idx[High(idx)] := i;
        end;
      if Length(idx) = 0 then
      begin
        Say(Format(_('Không thấy Thùng rác của ổ %s'), [v]));
        Exit(2);
      end;
    end;
    // tính trước sẽ xoá bao nhiêu
    cnt := 0;
    tot := 0;
    for i := 0 to High(r.Items) do
      if ((Length(idx) = 0) or (IndexOfInt(idx, r.Items[i].Bin) >= 0)) and
        ((older <= 0) or ((r.Items[i].Deleted > 0) and (r.Items[i].Deleted < Now - older))) then
      begin
        Inc(cnt);
        Inc(tot, r.Items[i].Size);
      end;
    if older <= 0 then
    begin
      cnt := 0;
      tot := 0;
      for i := 0 to High(r.Bins) do
        if (Length(idx) = 0) or (IndexOfInt(idx, i) >= 0) then
        begin
          Inc(cnt, r.Bins[i].Count);
          Inc(tot, r.Bins[i].Size);
        end;
    end;
    if not yes then
    begin
      Say(Format(_('Chạy thử: sẽ xoá vĩnh viễn %s mục (%s)%s. Thêm --yes để làm thật.'), [FmtInt(cnt), FmtSize(tot),
        IfThen(older > 0, ' ' + Format(_('đã nằm trong Thùng rác hơn %d ngày'), [older]), '')]));
      Exit(0);
    end;
    n := RecycleEmpty(r, idx, older, freed, err);
    Say(Format(_('Đã làm trống Thùng rác: xoá vĩnh viễn %s mục, giải phóng %s.'), [FmtInt(n), FmtSize(freed)]));
    if err <> '' then
      Say(_('Bỏ qua: ') + err);
    Say(_('Nhật ký: ') + RecycleLogFile);
    if (mode = mmAlways) or ((mode = mmAlert) and (n > 0)) then
      if ProAllowed(pfEmail) then
      begin
        mc := LoadMailCfg;
        ArgSet('--mail-to', mc.ToList);
        if MailCfgProblem(mc) = '' then
        begin
          subj := Format(_('Đã làm trống Thùng rác: %s – %s'), [FmtSize(freed), MachineName]);
          txt := Format(_('Đã làm trống Thùng rác: xoá vĩnh viễn %s mục, giải phóng %s.'), [FmtInt(n), FmtSize(freed)]) + LineEnding +
            IfThen(older > 0, Format(_('Chỉ mục đã nằm trong Thùng rác hơn %d ngày.'), [older]) + LineEnding) + LineEnding +
            RecycleText(r) + LineEnding + '-- ' + LineEnding + AppName + ' ' + AppVersion;
          if SendMail(mc, subj, txt, '', [], e) then
            Say(_('Đã gửi email tới ') + mc.ToList)
          else
            Say(_('Không gửi được email: ') + e);
        end;
      end;
    WriteRunInfo(0, 0, False, Format(_('xoá %s mục, %s'), [FmtInt(n), FmtSize(freed)]));
    Exit(0);
  end;
  // cảnh báo: Thùng rác một ổ ≥ X GB hoặc ≥ Y% dung lượng ổ
  if HasFlag('--alerts') or (mode <> mmNever) then
  begin
    maxGb := 50;
    maxPct := 10;
    if ArgValue('--max-gb', v) then
      maxGb := ParseNum(v, maxGb);   // nhận cả "." và ",", không theo ngôn ngữ máy
    if ArgValue('--max-pct', v) then
      maxPct := ParseNum(v, maxPct);
    al := nil;
    vols := TStringList.Create;
    try
      for i := 0 to High(r.Bins) do
        if vols.IndexOf(r.Bins[i].Volume) < 0 then
          vols.Add(r.Bins[i].Volume);
      for k := 0 to vols.Count - 1 do
      begin
        byVol := 0;
        for i := 0 to High(r.Bins) do
          if r.Bins[i].Volume = vols[k] then
            Inc(byVol, r.Bins[i].Size);
        if not GetDiskSpace(vols[k], tot, fr) then
          tot := 0;
        if (byVol >= maxGb * 1073741824) or ((tot > 0) and (byVol * 100.0 / tot >= maxPct)) then
          AddAlert(al, akRecycle, alWarn, 'recycle:' + LowerCase(vols[k]), byVol / 1073741824,
            Format(_('Thùng rác ổ %s chiếm %s%s'), [vols[k], FmtSize(byVol), IfThen(tot > 0, ' (' + FmtPct(byVol * 100.0 / tot) + ')', '')]),
            _('Làm trống ở tFolderAudit › Ổ đĩa › Thùng rác, hoặc đặt lịch "Làm trống Thùng rác".'));
      end;
    finally
      vols.Free;
    end;
    if not ArgValue('--mail-scope', scope) or (scope = '') then
      scope := 'recycle';
    ac := LoadAlertCfg;
    nNotify := ApplyAlertState(scope, al, ac.RepeatDays, nil);
    if Length(al) > 0 then
    begin
      Say(AlertsText(al));
      Result := 3;
    end;
    sent := False;
    if ((mode = mmAlways) or ((mode = mmAlert) and (nNotify > 0))) and ProAllowed(pfEmail) then
    begin
      mc := LoadMailCfg;
      ArgSet('--mail-to', mc.ToList);
      if MailCfgProblem(mc) = '' then
      begin
        subj := IfThen(Length(al) > 0, _('Thùng rác lớn'), _('Thùng rác')) + ': ' + FmtSize(r.Total) + ' – ' + MachineName;
        txt := IfThen(Length(al) > 0, AlertsText(al) + LineEnding) + RecycleText(r) + LineEnding + '-- ' + LineEnding +
          AppName + ' ' + AppVersion;
        sent := SendMail(mc, subj, txt, '', [], e);
        if sent then
          Say(_('Đã gửi email tới ') + mc.ToList)
        else
          Say(_('Không gửi được email: ') + e);
      end;
    end;
    CommitAlertState(scope, al, sent);
    WriteRunInfo(Length(al), nNotify, sent, '');
  end;
end;

{ --undo-quarantine <nhật ký cách ly> – trả file về chỗ cũ (cách ly của Tìm trùng / So sánh thư mục) }
function RunUndoQuarantine(const LogFile: string): Integer;
var
  errs: TStringList;
  n, i: Integer;
  f: string;
begin
  f := LogFile;
  if DirectoryExists(f) then
    f := IncludeTrailingPathDelimiter(f) + QUAR_LOG;
  if not FileExists(f) then
  begin
    Say(_('Lỗi: không thấy nhật ký cách ly ') + f);
    Exit(2);
  end;
  errs := TStringList.Create;
  try
    UndoQuarantine(f, errs, n);
    Say(Format(_('Đã trả %s file về chỗ cũ.'), [FmtInt(n)]));
    for i := 0 to Min(errs.Count, 50) - 1 do
      Say('  ' + errs[i]);
    Result := IfThen(errs.Count > 0, 3, 0);
  finally
    errs.Free;
  end;
end;

function RunCompare: Integer;
var
  a, b, mf, outCsv, outHtml, e, how, vd, qdir: string;
  vok: Boolean;
  act, k: Integer;
  st: TCmpDelStats;
  skips: TStringList;
  ta, tb: TDirNode;
  m: TManifest;
  opt: TCmpOptions;
  r: TCmpResult;
  pr: TCliCmp;
begin
  Result := 1;
  a := '';
  b := '';
  mf := '';
  if ArgValue('--verify', mf) then
  begin
    if not ArgValue('--root', a) or (a = '') then
      a := ExtractFileDir(ExpandFileName(mf));
  end
  else
  begin
    ArgValue('--compare-dirs', a);
    ArgValue('--against', b);
    if b = '' then
    begin
      Say(_('Lỗi: thiếu --against <thư mục B hoặc file danh mục>'));
      Exit(2);
    end;
    if FileExists(b) and not DirectoryExists(b) then
    begin
      mf := b;
      b := '';
    end;
  end;
  if (a = '') or not DirectoryExists(a) then
  begin
    Say(_('Lỗi: không thấy thư mục ') + a);
    Exit(2);
  end;
  if (b <> '') and not DirectoryExists(b) then
  begin
    Say(_('Lỗi: không thấy thư mục ') + b);
    Exit(2);
  end;
  if (mf <> '') and not ProAllowed(pfManifest) then
  begin
    Say(ProLockedMsg(pfManifest));
    Exit(2);
  end;
  opt := DefaultCmpOptions;
  opt.Content := HasFlag('--content') or (mf <> '');
  opt.Acl := HasFlag('--acl');
  opt.ListSame := HasFlag('--list-same');
  // tìm ở bất kỳ đâu trong B theo nội dung (B đã sắp xếp lại thư mục) – bao hàm so nội dung
  opt.Anywhere := (mf = '') and HasFlag('--anywhere');
  if opt.Anywhere then
    opt.Content := True;
  // xoá ở A các file đã có ở B: luôn cần so nội dung để xác minh từng file
  how := '';
  if (mf = '') and HasOpt('--delete-verified') then
  begin
    if not ArgValue('--delete-verified', how) or (Copy(how, 1, 2) = '--') then
      how := 'quarantine';
    how := LowerCase(how);
    case how of
      'quarantine', 'cach-ly': act := DA_QUAR;
      'recycle', 'thung-rac': act := DA_RECYCLE;
      'delete', 'xoa': act := DA_DELETE;
    else
      begin
        Say(_('Lỗi: --delete-verified quarantine | recycle | delete'));
        Exit(2);
      end;
    end;
    if not ProAllowed(pfCmpDelete) then
    begin
      Say(ProLockedMsg(pfCmpDelete));
      Exit(2);
    end;
    opt.Content := True;
  end;
  if (mf = '') and opt.Content and not ProAllowed(pfCmpContent) then
  begin
    Say(ProLockedMsg(pfCmpContent) + ' ' + _('Bỏ qua.'));
    opt.Content := False;
    opt.Anywhere := False;
  end;
  if HasFlag('--quick') then
    opt.Content := False;
  if opt.Acl and not ProAllowed(pfCmpAcl) then
  begin
    Say(ProLockedMsg(pfCmpAcl) + ' ' + _('Bỏ qua.'));
    opt.Acl := False;
  end;
  ArgValue('--cmp-csv', outCsv);
  ArgValue('--cmp-html', outHtml);
  if outCsv <> '' then
    outCsv := ExpandOutName(outCsv, a);
  if outHtml <> '' then
    outHtml := ExpandOutName(outHtml, a);
  if IsElevated then
    EnableBackupPrivilege;
  ta := nil;
  tb := nil;
  m := nil;
  r := nil;
  pr := TCliCmp.Create;
  try
    try
      ta := CliScanTree(NormalizeScanPath(a));
      if mf <> '' then
      begin
        m := LoadManifest(mf, e);
        if (m = nil) or (e <> '') then
        begin
          Say(_('Lỗi: ') + e);
          Exit(2);
        end;
        Say(Format(_('Danh mục: %s file · %s'), [FmtInt(m.Count), mf]));
        r := CompareWithManifest(ta, m, mf, opt, @pr.Prog);
      end
      else
      begin
        tb := CliScanTree(NormalizeScanPath(b));
        r := CompareTrees(ta, tb, opt, @pr.Prog);
      end;
      Say(CmpStatusName(csSame, r.ManifestMode) + ': ' + FmtInt(r.NSame) + ' · ' +
        CmpStatusName(csChanged, r.ManifestMode) + ': ' + FmtInt(r.NChanged) + ' · ' +
        CmpStatusName(csOnlyA, r.ManifestMode) + ': ' + FmtInt(r.NOnlyA) + ' · ' +
        CmpStatusName(csOnlyB, r.ManifestMode) + ': ' + FmtInt(r.NOnlyB) +
        IfThen(opt.Acl, ' · ' + _('Thư mục khác quyền') + ': ' + FmtInt(r.NDirAcl), '') +
        IfThen(opt.Anywhere, ' · ' + CmpStatusName(csElsewhere, False) + ': ' + FmtInt(r.NElsewhere), '') +
        IfThen(r.NError > 0, ' · ' + _('Lỗi đọc') + ': ' + FmtInt(r.NError), ''));
      vd := CmpVerdict(r, vok);
      if vd <> '' then
        Say(vd);
      if outCsv <> '' then
      begin
        WriteCmpCsv(r, outCsv, ';');
        Say('CSV:  ' + outCsv);
      end;
      if outHtml <> '' then
      begin
        WriteCmpHtml(r, outHtml);
        Say('HTML: ' + outHtml);
      end;
      if r.Identical then
      begin
        Say(IfThen(r.ManifestMode, _('Thư mục khớp hoàn toàn với danh mục.'), _('Hai thư mục giống nhau.')));
        Result := 0;
      end
      else
        Result := 3;
      if mf <> '' then
        VerifyMail(r, a, mf, [outHtml, outCsv], Result);
      // ---- xoá ở A các file đã xác minh có ở B ----
      if how <> '' then
      begin
        e := CmpDeleteProblem(r, act);
        if e = '' then
          if not vok and not HasFlag('--partial') then
            e := _('A chưa lưu đủ ở B – không xoá. Thêm --partial để chỉ xoá các file đã xác minh.');
        if e <> '' then
        begin
          Say(_('Không xoá: ') + e);
          Exit(3);
        end;
        Say(Format(_('Sẽ xử lý %s file đã xác minh có ở B (%s) – %s.'), [FmtInt(r.VerCount), FmtSize(r.VerBytes),
          DupActionName(act)]));
        if not HasFlag('--dry-run') and not HasFlag('--yes') then
        begin
          Say(_('Chạy thử bằng --dry-run, chạy thật thêm --yes.'));
          Exit(2);
        end;
        qdir := '';
        ArgValue('--quarantine-dir', qdir);
        skips := TStringList.Create;
        try
          st := CmpDeleteVerified(r, act, qdir, 0, HasFlag('--dry-run'), nil, nil, skips);
          if st.Error <> '' then
          begin
            Say(_('Không xoá: ') + st.Error);
            Exit(3);
          end;
          for k := 0 to Min(skips.Count, 50) - 1 do
            Say('  ' + _('bỏ qua') + ': ' + skips[k]);
          if skips.Count > 50 then
            Say(Format(_('  … và %s file khác'), [FmtInt(skips.Count - 50)]));
          if HasFlag('--dry-run') then
            Say(Format(_('Chạy thử – sẽ xử lý %s file (%s), bỏ qua %s. Chưa thay đổi gì.'), [FmtInt(st.Done),
              FmtSize(st.Freed), FmtInt(st.Skipped)]))
          else
          begin
            Say(Format(_('Đã xử lý %s file (%s), bỏ qua %s, dọn %s thư mục rỗng.'), [FmtInt(st.Done), FmtSize(st.Freed),
              FmtInt(st.Skipped), FmtInt(st.Dirs)]));
            if (st.QuarDir <> '') and (st.Done > 0) then
              Say(_('Cách ly: ') + st.QuarDir + '  (' + _('hoàn tác') + ': --undo-quarantine "' + st.QuarDir + QUAR_LOG + '")');
            if st.LogFile <> '' then
              Say('Log: ' + st.LogFile);
          end;
          Result := IfThen(st.Skipped > 0, 3, 0);
        finally
          skips.Free;
        end;
      end;
    except
      on E: Exception do
      begin
        Say(_('Lỗi: ') + E.Message);
        Result := 1;
      end;
    end;
  finally
    r.Free;
    m.Free;
    ta.Free;
    tb.Free;
    pr.Free;
  end;
end;

{ --copy <nguồn>[|<nguồn 2>…] --dest <đích> · --copy-job <tên> · --undo-copy <nhật ký> }
type
  TCliCopy = class
    LastTick: QWord;
    procedure Prog(DoneBytes, TotalBytes: Int64; DoneItems, TotalItems: Integer; const Path: string; var Cancel: Boolean);
  end;

procedure TCliCopy.Prog(DoneBytes, TotalBytes: Int64; DoneItems, TotalItems: Integer; const Path: string;
  var Cancel: Boolean);
begin
  if GetTickCount64 - LastTick < 5000 then
    Exit;
  LastTick := GetTickCount64;
  if TotalItems > 0 then
    Say(Format('  %s / %s file · %s / %s', [FmtInt(DoneItems), FmtInt(TotalItems), FmtSize(DoneBytes), FmtSize(TotalBytes)]))
  else if DoneItems > 0 then
    Say(Format(_('  đang quét: %s file…'), [FmtInt(DoneItems)]));
end;

function RunCopy: Integer;
var
  j: TCopyJob;
  v, e, planCsv: string;
  p: TCopyPlan;
  r: TCopyRunStats;
  pr: TCliCopy;
  errs: TStringList;
  n, i: Integer;
begin
  Result := 2;
  if ArgValue('--undo-copy', v) then
  begin
    errs := TStringList.Create;
    try
      if not UndoCopyRun(v, errs, n) then
      begin
        Say(_('Lỗi: không đọc được nhật ký ') + v);
        Exit(2);
      end;
      Say(Format(_('Đã hoàn tác %d mục.'), [n]));
      for i := 0 to errs.Count - 1 do
        Say('  ' + errs[i]);
      Exit(IfThen(errs.Count > 0, 1, 0));
    finally
      errs.Free;
    end;
  end;
  if ArgValue('--copy-job', v) then
  begin
    if not LoadCopyJob(v, j) then
    begin
      Say(_('Lỗi: không có tác vụ sao chép tên ') + v);
      Exit(2);
    end;
  end
  else
  begin
    j := DefaultCopyJob;
    ArgValue('--copy', v);
    j.Sources := v.Split(['|'], TStringSplitOptions.ExcludeEmpty);
    ArgValue('--dest', j.Dest);
    if HasFlag('--move') then
      j.Mode := cmMove
    else if HasFlag('--mirror') then
      j.Mode := cmMirror;
    if ArgValue('--conflict', v) then
      case LowerCase(v) of
        'skip': j.Conflict := ccSkip;
        'newer': j.Conflict := ccNewer;
        'diff': j.Conflict := ccDiff;
        'always': j.Conflict := ccAlways;
        'rename': j.Conflict := ccRename;
      else
        begin
          Say(_('Lỗi: --conflict skip|newer|diff|always|rename'));
          Exit(2);
        end;
      end;
    if ArgValue('--extras', v) then
      case LowerCase(v) of
        'quarantine': j.Extras := ceQuarantine;
        'recycle': j.Extras := ceRecycle;
        'keep': j.Extras := ceKeep;
      end;
    // đồng bộ một chiều theo lệnh lẻ: file thừa chỉ được dời đi khi xác nhận rõ (nên chạy --dry-run trước)
    if (j.Mode = cmMirror) and not HasFlag('--confirm-extras') then
      j.Extras := ceKeep;
    ArgValue('--filter', j.Filter);
    ArgValue('--exclude', j.ExcludeDirs);
    j.CopyAcl := HasFlag('--acl');
    j.Verify := HasFlag('--verify');
    j.BackupOld := not HasFlag('--no-backup');
    j.SubPerSource := HasFlag('--subdir') or (Length(j.Sources) > 1);
    if ArgValue('--engine', v) then
      case LowerCase(v) of
        'builtin': j.Engine := cnBuiltin;
        'robocopy': j.Engine := cnRobocopy;
      end;
  end;
  if (j.Mode = cmMirror) and not ProAllowed(pfCopyMirror) then
  begin
    Say(ProLockedMsg(pfCopyMirror));
    Exit(2);
  end;
  if j.Verify and not ProAllowed(pfCopyVerify) then
    j.Verify := False;
  e := CopyJobProblem(j);
  if e <> '' then
  begin
    Say(_('Lỗi: ') + e);
    Exit(2);
  end;
  if IsElevated then
    EnableBackupPrivilege;
  pr := TCliCopy.Create;
  p := nil;
  try
    Say(CopyJobText(j));
    Say(_('Lập kế hoạch (quét nguồn + đích)…'));
    p := BuildCopyPlan(j, @pr.Prog);
    for i := 0 to p.Errors.Count - 1 do
      Say('  ' + p.Errors[i]);
    Say(Format(_('Kế hoạch: %s file cần chép (%s) · %s giống · %s bỏ qua · %s thư mục mới · %s thừa ở đích (%s)'),
      [FmtInt(p.NFiles), FmtSize(p.BytesToCopy), FmtInt(p.NSame), FmtInt(p.NSkip), FmtInt(p.NDirs), FmtInt(p.NExtra),
       FmtSize(p.BytesExtra)]));
    if (j.Mode = cmMirror) and (p.NExtra > 0) then
      Say(_('File thừa ở đích: ') + CopyExtrasName(j.Extras));
    if ArgValue('--plan-csv', planCsv) and (planCsv <> '') then
    begin
      WriteCopyPlanCsv(p, planCsv);
      Say('CSV:  ' + planCsv);
    end;
    if HasFlag('--dry-run') then
    begin
      Say(_('Chạy thử – chưa thay đổi gì.'));
      Exit(0);
    end;
    r := RunCopyPlan(p, @pr.Prog);
    Say(Format(_('Xong: %d làm xong · %d lỗi · %d bỏ qua · %s · %s (%s)'),
      [r.Done, r.Failed, r.Skipped, FmtSize(r.Bytes), FmtDuration(r.ElapsedMs), CopyEngineName(r.EngineUsed)]));
    for i := 0 to p.Count - 1 do
      if p.Items[i].State = csFailed then
        Say('  ' + _('Lỗi: ') + p.Items[i].Rel + ' – ' + p.Items[i].Note);
    Say(_('Nhật ký: ') + r.LogFile + IfThen(r.QuarDir <> '', LineEnding + _('Cách ly: ') + r.QuarDir, ''));
    Result := IfThen(r.Failed > 0, 1, 0);
  finally
    p.Free;
    pr.Free;
  end;
end;

{ --organize <bộ quy tắc> · --organize-folder <thư mục> --preset … · --organize-watch <bộ> · --undo-organize <nhật ký> }
type
  TCliOrg = class
    LastTick: QWord;
    procedure Prog(Done, Total: Integer; const Path: string; var Cancel: Boolean);
    procedure Batch(const ASetName: string; const Stats: TOrgRunStats; NActions: Integer);
  end;

procedure TCliOrg.Prog(Done, Total: Integer; const Path: string; var Cancel: Boolean);
begin
  if GetTickCount64 - LastTick < 5000 then
    Exit;
  LastTick := GetTickCount64;
  if Total > 0 then
    Say(Format('  %s / %s', [FmtInt(Done), FmtInt(Total)]))
  else
    Say(Format(_('  đang xét: %s file…'), [FmtInt(Done)]));
end;

procedure TCliOrg.Batch(const ASetName: string; const Stats: TOrgRunStats; NActions: Integer);
begin
  Say(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '  ' + Format(_('Đã sắp xếp %d file'), [Stats.Done]) +
    IfThen(Stats.Failed > 0, ' · ' + Format(_('%d lỗi'), [Stats.Failed]), '') + ' · ' + Stats.LogFile);
  Flush(Output);   // chạy lâu, có thể bị dừng ngang (Ctrl+C / dịch vụ) – ghi ngay
end;

function RunOrganize: Integer;
var
  s: TOrgSet;
  v, e, csv: string;
  p: TOrgPlan;
  r: TOrgRunStats;
  pr: TCliOrg;
  w: TOrgWatcher;
  errs: TStringList;
  i, n: Integer;
begin
  Result := 2;
  if ArgValue('--undo-organize', v) then
  begin
    errs := TStringList.Create;
    try
      if not UndoCopyRun(v, errs, n) then
      begin
        Say(_('Lỗi: không đọc được nhật ký ') + v);
        Exit(2);
      end;
      Say(Format(_('Đã hoàn tác %d mục.'), [n]));
      for i := 0 to errs.Count - 1 do
        Say('  ' + errs[i]);
      Exit(IfThen(errs.Count > 0, 1, 0));
    finally
      errs.Free;
    end;
  end;
  if ArgValue('--organize-folder', v) then
  begin
    s := DefaultOrgSet;
    s.Name := 'cli';
    s.Folders := [v];
    s.Recurse := HasFlag('--recurse');
    ArgValue('--preset', e);
    case LowerCase(e) of
      'bytype', '': s.Rules := OrgPresetRules(0);
      'photos': s.Rules := OrgPresetRules(1);
      'archive': s.Rules := OrgPresetRules(2);
      'cleanup': s.Rules := OrgPresetRules(3);
    else
      begin
        Say(_('Lỗi: --preset bytype|photos|archive|cleanup'));
        Exit(2);
      end;
    end;
  end
  else
  begin
    if not ArgValue('--organize', v) then
      ArgValue('--organize-watch', v);
    if not LoadOrgSet(v, s) then
    begin
      Say(_('Lỗi: không có bộ quy tắc tên ') + v + ' (' + OrgSetsFile + ')');
      Exit(2);
    end;
  end;
  e := OrgSetProblem(s);
  if e <> '' then
  begin
    Say(_('Lỗi: ') + e);
    Exit(2);
  end;
  pr := TCliOrg.Create;
  pr.LastTick := GetTickCount64;
  try
    if ArgValue('--organize-watch', v) then
    begin
      if not ProAllowed(pfOrgWatch) then
      begin
        Say(ProLockedMsg(pfOrgWatch));
        Exit(2);
      end;
      Say(Format(_('Theo dõi %s – Ctrl+C để dừng.'), [string.Join(', ', s.Folders)]));
      Flush(Output);
      w := TOrgWatcher.Create(s);
      w.SyncEvents := False;
      w.OnBatch := @pr.Batch;
      w.Start;
      w.WaitFor;     // chạy tới khi tiến trình bị dừng
      w.Free;
      Exit(0);
    end;
    for i := 0 to High(s.Rules) do
      if s.Rules[i].Enabled then
        Say(Format('%d. %s', [i + 1, OrgRuleText(s.Rules[i])]));
    p := BuildOrgPlan(s, @pr.Prog);
    try
      for i := 0 to p.Errors.Count - 1 do
        Say('  ' + p.Errors[i]);
      Say(Format(_('Kế hoạch: đã xét %s file · %s file sẽ sắp xếp (%s) · %s giữ nguyên · %s trùng tên bỏ qua · %s không khớp quy tắc nào'),
        [FmtInt(p.NFiles), FmtInt(p.NAction), FmtSize(p.Bytes), FmtInt(p.NKeep), FmtInt(p.NConflict), FmtInt(p.NNoRule)]));
      if ArgValue('--plan-csv', csv) and (csv <> '') then
      begin
        WriteOrgPlanCsv(p, csv);
        Say('CSV:  ' + csv);
      end;
      if HasFlag('--dry-run') then
      begin
        for i := 0 to Min(p.Count, 50) - 1 do
          Say('  ' + OrgActionName(p.Items[i].Action) + ': ' + p.Items[i].Src + IfThen(p.Items[i].Dst <> '',
            '  →  ' + p.Items[i].Dst, ''));
        Say(_('Chạy thử – chưa thay đổi gì.'));
        Exit(0);
      end;
      r := RunOrgPlan(p, @pr.Prog);
      Say(Format(_('Xong: %d file · %d lỗi · %d bỏ qua · %s'), [r.Done, r.Failed, r.Skipped, FmtDuration(r.ElapsedMs)]));
      for i := 0 to p.Count - 1 do
        if p.Items[i].State = osFailed then
          Say('  ' + _('Lỗi: ') + p.Items[i].Src + ' – ' + p.Items[i].Note);
      Say(_('Nhật ký: ') + r.LogFile + IfThen(r.QuarDir <> '', LineEnding + _('Cách ly: ') + r.QuarDir, ''));
      Result := IfThen(r.Failed > 0, 1, 0);
    finally
      p.Free;
    end;
  finally
    pr.Free;
  end;
end;

{ ---------------- Lịch & tác vụ: --job · --list-jobs ---------------- }

type
  TJobSay = class
    procedure Line(const S: string);
  end;

procedure TJobSay.Line(const S: string);
begin
  Say(S);
end;

{ ---------------- email sau lần quét: chống gửi lặp, KHẨN, tóm tắt, gửi riêng từng nhóm dữ liệu ---------------- }

procedure SendScanMail(const Path: string; Root: TDirNode; const Info: TScanInfo; const UnitRows: TUnitRowArray;
  Mode: TMailMode; const MC: TMailCfg; Done: TStrings; const Parts: TSplitParts; const XJ: TExportJob;
  const SecHtml, DupHtml, TreeTxt: string; var Code: Integer);
var
  ac: TAlertCfg;
  alerts, ua: TAlertArray;
  resolved, ur: TStringList;
  scope, v, prev, changes, subj, txt, htm, rcpt, err, f, when: string;
  nNotify, i, k, n: Integer;
  files, att, uf: TStringArray;
  linkOnly, noFiles, sent, crit: Boolean;
  mc2: TMailCfg;
  x: TAlert;

  procedure AddFile(var A: TStringArray; const F: string);
  begin
    if (F <> '') and FileExists(F) then
    begin
      SetLength(A, Length(A) + 1);
      A[High(A)] := F;
    end;
  end;

begin
  ac := LoadAlertCfg;
  prev := FindPrevSnapshot(Root.FullPath, Info.ScanEnd);
  alerts := EvaluateAlerts(Root, UnitRows, ac, Info.ScanEnd, prev);
  if not ArgValue('--mail-scope', scope) or (scope = '') then
    scope := 'path:' + LowerCase(Root.FullPath);
  resolved := TStringList.Create;
  ur := LoadUnitRecipients;
  try
    nNotify := ApplyAlertState(scope, alerts, ac.RepeatDays, resolved);
    if Length(alerts) = 0 then
      Say(_('Cảnh báo: không có mục nào vượt ngưỡng.'))
    else
    begin
      Say(Format(_('Cảnh báo (%d, cần báo %d):'), [Length(alerts), nNotify]));
      Say(TrimRight(AlertsText(alerts)));
    end;
    sent := False;
    ArgValue('--mail-attach', v);
    linkOnly := SameText(v, 'link');
    noFiles := SameText(v, 'none');
    if (Mode = mmAlways) or ((Mode = mmAlert) and (nNotify > 0)) then
    begin
      files := nil;
      for i := 0 to Done.Count - 1 do
        AddFile(files, Done[i]);
      AddFile(files, SecHtml);
      AddFile(files, DupHtml);
      AddFile(files, TreeTxt);
      if linkOnly or noFiles then
        att := nil
      else
        att := files;
      if noFiles then
        files := nil;
      changes := GrowthSummary(Root, prev);
      ComposeScanMailEx(Path, Root, Info.ScanEnd, Info.ScanMs, alerts, files, linkOnly, resolved, changes, subj, txt, htm);
      mc2 := MC;
      crit := False;
      for x in alerts do
        if (x.Level = alCritical) and (x.Status <> asOngoing) then
          crit := True;
      if crit and (ac.UrgentTo <> '') then
        mc2.ToList := MergeAddrs(mc2.ToList, ac.UrgentTo);
      sent := SendMail(mc2, subj, txt, htm, att, err);
      if sent then
        Say(_('Đã gửi email tới ') + mc2.ToList)
      else
      begin
        Say(_('Không gửi được email: ') + err);
        Code := 1;
      end;
    end
    else if Mode = mmAlert then
      Say(_('Không có cảnh báo mới – không gửi email.'));
    // gửi riêng báo cáo từng nhóm dữ liệu cho người nhận của nhóm (Cài đặt › Người nhận theo nhóm dữ liệu)
    when := FormatDateTime('dd"/"mm"/"yyyy', Info.ScanEnd);
    for i := 0 to High(Parts) do
    begin
      rcpt := UnitRecipientsOf(ur, Parts[i].Title);
      if rcpt = '' then
        Continue;
      ua := nil;
      n := 0;
      for x in alerts do
        if x.Key = 'quota:' + LowerCase(Parts[i].Title) then
        begin
          SetLength(ua, Length(ua) + 1);
          ua[High(ua)] := x;
          if x.Status <> asOngoing then
            Inc(n);
        end;
      if not ((Mode = mmAlways) or (n > 0)) then
        Continue;
      uf := nil;
      for f in [XJ.PdfFile, XJ.HtmlFile, XJ.CsvFile] do
        if f <> '' then
          AddFile(uf, SplitOutName(f, Parts[i].Title));
      subj := IfThen(n > 0, Format(_('%d cảnh báo – '), [n]), '') + Format(_('Báo cáo %s (%s)'), [Parts[i].Title, when]);
      txt := Format(_('Báo cáo định kỳ của nhóm dữ liệu %s (%s, quét lúc %s).'), [Parts[i].Title, Path,
        FormatDateTime('dd"/"mm"/"yyyy hh:nn', Info.ScanEnd)]) + LineEnding + LineEnding;
      for k := 0 to High(UnitRows) do
        if SameText(UnitRows[k].Title, Parts[i].Title) or SameText(UnitRows[k].Name, Parts[i].Title) then
        begin
          txt := txt + Format(_('Dung lượng: %s · %s file'), [FmtSize(UnitRows[k].Size), FmtInt(UnitRows[k].Files)]) +
            LineEnding + LineEnding;
          Break;
        end;
      if Length(ua) > 0 then
        txt := txt + _('Cảnh báo:') + LineEnding + AlertsText(ua) + LineEnding;
      if Length(uf) > 0 then
      begin
        txt := txt + IfThen(linkOnly, _('Báo cáo (đường dẫn):'), _('Báo cáo:')) + LineEnding;
        for f in uf do
          txt := txt + '  ' + IfThen(linkOnly, f, ExtractFileName(f)) + LineEnding;
      end;
      txt := txt + LineEnding + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · tinsoftware.net';
      mc2 := MC;
      mc2.ToList := rcpt;
      if linkOnly or noFiles then
        uf := nil;
      if SendMail(mc2, subj, txt, '', uf, err) then
        Say(Format(_('Đã gửi báo cáo %s tới %s'), [Parts[i].Title, rcpt]))
      else
      begin
        Say(Format(_('Không gửi được báo cáo %s: %s'), [Parts[i].Title, err]));
        Code := 1;
      end;
    end;
    CommitAlertState(scope, alerts, sent);
    WriteRunInfo(Length(alerts), nNotify, sent, '');
  finally
    ur.Free;
    resolved.Free;
  end;
end;

function TailOf(const F: string; N: Integer): string;
var
  l: TStringList;
  i: Integer;
begin
  Result := '';
  if not FileExists(F) then
    Exit;
  l := TStringList.Create;
  try
    l.LoadFromFile(F);
    for i := Max(0, l.Count - N) to l.Count - 1 do
      Result := Result + l[i] + LineEnding;
  finally
    l.Free;
  end;
end;

{ email báo lịch lỗi / lịch trễ (Cài đặt › Email & cảnh báo › Chống làm phiền) }
procedure MailJobProblem(const J: TJobDef; const Subject, Body: string);
var
  mc: TMailCfg;
  err: string;
begin
  mc := LoadMailCfg;
  if MailCfgProblem(mc) <> '' then
    Exit;
  if J.MailTo <> '' then
    mc.ToList := J.MailTo;
  if SendMail(mc, Subject, Body, '', [], err) then
    Say(_('Đã gửi email báo tới ') + mc.ToList)
  else
    Say(_('Không gửi được email: ') + err);
end;

{ các lịch khác không chạy quá 2 chu kỳ (máy tắt, mất quyền, tác vụ bị xoá…) – báo một lần, nhắc lại theo Cài đặt }
procedure CheckLateJobs(const Jobs: TJobArray; const Me: TJobDef; const ac: TAlertCfg);
var
  i, n: Integer;
  since: TDateTime;
  a: TAlertArray;
  body: string;
begin
  a := nil;
  for i := 0 to High(Jobs) do
    if (Jobs[i].Id <> Me.Id) and JobOverdue(Jobs[i], Now, since) then
      AddAlert(a, akJob, alWarn, 'late:' + Jobs[i].Id, 0, Format(_('Lịch "%s" không chạy từ %s'),
        [Jobs[i].Name, FormatDateTime('dd"/"mm"/"yyyy hh:nn', since)]), ScheduleText(Jobs[i].Schedule));
  n := ApplyAlertState('jobs', a, ac.RepeatDays, nil);
  if n > 0 then
  begin
    body := _('Các lịch sau không chạy đúng hẹn (máy tắt, tài khoản chạy đổi mật khẩu, tác vụ bị xoá / tắt trong Task Scheduler…):') +
      LineEnding + LineEnding + AlertsText(a) + LineEnding + _('Kiểm tra ở Cài đặt › Lịch & tác vụ.') + LineEnding +
      LineEnding + '-- ' + LineEnding + AppName + ' ' + AppVersion + ' · ' + MachineName;
    MailJobProblem(Me, Format(_('%d lịch không chạy đúng hẹn – %s'), [n, MachineName]), body);
  end;
  CommitAlertState('jobs', a, n > 0);
end;

function RunJobCli(const IdOrName: string): Integer;
var
  jobs: TJobArray;
  k: Integer;
  j: TJobDef;
  run: TJobRun;
  sayer: TJobSay;
  ac: TAlertCfg;
  tail: string;
begin
  jobs := LoadJobs;
  k := FindJob(jobs, IdOrName);
  if k < 0 then
  begin
    Say(_('Lỗi: không có lịch "') + IdOrName + _('". Dùng --list-jobs để xem danh sách.'));
    Exit(2);
  end;
  j := jobs[k];
  if not ProAllowed(pfEmail) then
  begin
    Say(ProLockedMsg(pfEmail));
    Exit(2);
  end;
  Say(_('Lịch: ') + j.Name + ' · ' + JobKindName(j.Kind) + ' · ' + ScheduleText(j.Schedule));
  sayer := TJobSay.Create;
  try
    if not AcquireJobLock(j.Id, JOB_WAIT_MIN, @sayer.Line) then
    begin
      run := Default(TJobRun);
      run.Start := Now;
      run.Finish := Now;
      run.Code := 75;
      run.Note := Format(_('Bỏ qua: lịch khác chạy quá %d phút'), [JOB_WAIT_MIN]);
      AppendJobRun(j.Id, run);
      Say(run.Note);
      Exit(1);
    end;
    try
      RunJobProcess(j, ArgStr(0), @sayer.Line, run);
      // kiểm tra SHA-256 trả mã 3 khi có file khác danh mục – là cảnh báo (đã báo theo email), không phải lịch lỗi
      if (j.Kind in [jkVerify, jkBackup, jkDisk]) and (run.Code = 3) then
        run.Code := 0;
      if (run.Code <> 0) and (run.Note = '') then
        run.Note := Trim(TailOf(IncludeTrailingPathDelimiter(run.Dir) + 'run.log', 1));
      AppendJobRun(j.Id, run);
      PruneJobRuns(j);
      Say(Format(_('Xong – mã thoát %d · %s'), [run.Code, run.Dir]));
      ac := LoadAlertCfg;
      if (run.Code <> 0) and ac.NotifyFail then
      begin
        tail := TailOf(IncludeTrailingPathDelimiter(run.Dir) + 'run.log', 40);
        MailJobProblem(j, Format(_('Lịch "%s" chạy lỗi – %s'), [j.Name, MachineName]),
          Format(_('Lịch "%s" (%s) chạy lúc %s trên máy %s kết thúc với mã %d.'), [j.Name, JobKindName(j.Kind),
          FormatDateTime('dd"/"mm"/"yyyy hh:nn', run.Start), MachineName, run.Code]) + LineEnding + LineEnding +
          _('Nhật ký (cuối):') + LineEnding + tail + LineEnding + _('Thư mục: ') + run.Dir + LineEnding + LineEnding +
          '-- ' + LineEnding + AppName + ' ' + AppVersion);
      end;
      if ac.NotifyLate then
        CheckLateJobs(jobs, j, ac);
      Result := run.Code;
    finally
      ReleaseJobLock;
    end;
  finally
    sayer.Free;
  end;
end;

function ListJobsCli: Integer;
var
  jobs: TJobArray;
  i: Integer;
  r: TJobRun;
begin
  jobs := LoadJobs;
  if Length(jobs) = 0 then
    Say(_('Chưa có lịch nào (giao diện: Cài đặt › Lịch & tác vụ).'));
  for i := 0 to High(jobs) do
    with jobs[i] do
    begin
      Say(Format('  %s  %s', [Id, Name]) + IfThen(not Enabled, ' [' + _('tạm dừng') + ']'));
      Say('      ' + JobKindName(Kind) + ' · ' + ScheduleText(Schedule) + ' · ' + IfThen(SetName <> '', SetName, Target));
      if LastJobRun(Id, r) then
        Say('      ' + _('lần chạy gần nhất: ') + FormatDateTime('dd"/"mm"/"yyyy hh:nn', r.Start) + ' · ' +
          IfThen(r.Code = 0, _('thành công'), _('lỗi ') + IntToStr(r.Code)));
    end;
  Result := 0;
end;

function RunCli: Integer;
var
  dupCode: Integer;
  kf: TKitFound;
  path, prof, outHtml, outPdf, outCsv, v, units, dupHtml, dupCsv, secHtml, secCsv, openCsv, treeTxt, findQ, findCsv,
  typeCsv, typeGroups: string;
  typeReal: Boolean;
  tto: TTreeTxtOptions;
  tsl: TStringList;
  fq: TFindQuery;
  fr: TFindResult;
  opt: TScanOptions;
  job: TScanJob;
  profiles: TProfileList;
  p: TReportProfile;
  hd: TReportHead;
  info: TScanInfo;
  xj: TExportJob;
  mailParts: TSplitParts;
  done: TStringList;
  unitRows: TUnitRowArray;
  sayer: TCliSay;
  root: TDirNode;
  upd: TUpdInfo;
  i, k: Integer;
  fsDot: TFormatSettings;
  lastTick: QWord;
  st: TAppSettings;
  srcSet, msubj, mtext, mhtml: string;
  srcs: TSourceSet;
  srcList, att: TStringArray;
  rl: TStringList;
  rp: TRemoteProfile;
  rk: TRemoteKind;
  rs: string;
  lic: TLicense;
  licErr, msgErr: string;
  ok: Boolean;
  isMulti, doMail, doAlerts: Boolean;
  mailMode: TMailMode;
  mc: TMailCfg;
  alerts: TAlertArray;
begin
  Result := 0;
  {$IF DEFINED(WINDOWS) AND NOT DEFINED(TFA_CONSOLE)}
  // bản giao diện (GUI): gắn vào cửa sổ dòng lệnh đã gọi nó để in tiến độ (nếu có) – MCP: stdout chỉ dành cho JSON
  if not HasFlag('--mcp') and XAttachConsole(DWORD(-1)) then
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
  // ngôn ngữ: --lang > TFA_LANG > cài đặt (app/Lang) > ngôn ngữ hệ điều hành
  st := TAppSettings.Create;
  try
    st.Load;
    v := st.Lang;
    SnapKeep := Max(2, Min(1000, st.VInt('hist.keep', SnapKeepDefault)));
  finally
    st.Free;
  end;
  if ArgValue('--lang', units) and (units <> '') then
    v := units;
  units := '';
  if (v = '') or SameText(v, 'auto') then
    v := 'auto';
  I18nInit(v);
  if HasFlag('--version') then
  begin
    Say(AppName + ' ' + AppVersion);
    Exit(0);
  end;
  if HasFlag('--update') or HasFlag('--check-update') then
  begin
    // --source 1|2|3: chỉ hỏi một nguồn (kiểm tra từng nguồn – CI)
    if ArgValue('--source', v) and (StrToIntDef(v, 0) in [1..Length(UpdSources)]) then
      upd := FetchFrom(UpdSources[StrToInt(v) - 1])
    else
      upd := FetchLatest;
    if upd.Ok then
      Say(_('Nguồn: ') + upd.Source);
  end;
  if HasFlag('--update') then
  begin
    if not upd.Ok then
    begin
      if upd.NoRelease then
      begin
        Say(Format(_('Đang dùng bản mới nhất (%s).'), [AppVersion]));
        Exit(0);
      end;
      Say(_('Không kiểm tra được bản mới: ') + upd.Error);
      Exit(1);
    end;
    if (CompareVersions(upd.Version, AppVersion) <= 0) and not HasFlag('--force') then
    begin
      Say(Format(_('Đang dùng bản mới nhất (%s).'), [AppVersion]));
      Exit(0);
    end;
    {$IFDEF WINDOWS}
    Say(Format(_('Đang tải và cài bản %s…'), [upd.Version]));
    v := DownloadAndInstall(upd);
    if v <> '' then
    begin
      Say(_('Không cập nhật được: ') + v);
      Exit(1);
    end;
    Say(Format(_('Đã cài bản %s cạnh %s – lần chạy sau dùng bản mới.'), [upd.Version, ExtractFileName(ArgStr(0))]));
    Exit(0);
    {$ELSE}
    Say(_('Chỉ bản Windows tự cập nhật được – máy chủ / NAS / Docker: cập nhật bằng gói / image mới.'));
    Exit(1);
    {$ENDIF}
  end;
  if HasFlag('--check-update') then
  begin
    if upd.Ok and (CompareVersions(upd.Version, AppVersion) > 0) then
    begin
      Say(Format(_('Có bản mới: %s (đang dùng %s) – %s'), [upd.Version, AppVersion, upd.PageUrl]));
      Exit(10);
    end;
    if upd.Ok or upd.NoRelease then
    begin
      Say(Format(_('Đang dùng bản mới nhất (%s).'), [AppVersion]));
      Exit(0);
    end;
    Say(_('Không kiểm tra được bản mới: ') + upd.Error);
    Exit(1);
  end;
  if HasFlag('--experimental') then
    EnableRemoteForSession;
  if HasFlag('--guide') then
  begin
    if not ArgValue('--guide', v) or (Copy(v, 1, 2) = '--') then
      v := '';
    v := WriteCliGuide(v);
    if v = '' then
    begin
      Say(_('Lỗi: không ghi được file hướng dẫn.'));
      Exit(1);
    end;
    Say(_('Hướng dẫn dòng lệnh: ') + v);
    Exit(0);
  end;
  if HasFlag('--user-guide') then
  begin
    if not ArgValue('--user-guide', v) or (Copy(v, 1, 2) = '--') then
      v := '';
    v := WriteUserGuide(v);
    if v = '' then
    begin
      Say(_('Lỗi: không ghi được file hướng dẫn.'));
      Exit(1);
    end;
    Say(_('Hướng dẫn sử dụng: ') + v);
    Exit(0);
  end;
  if (HasFlag('--license') or HasFlag('--machine-id')) and not HasFlag('--help') then
  begin
    Say(ProStatusText);
    if CurrentLicense(lic) then
    begin
      Say('  ' + _('Tổ chức:') + ' ' + lic.Org + ' · ' + Format(_('%d máy'), [lic.Seats]) + ' · ' + PlanName(lic.Plan) +
        ' · ' + _('số mã') + ' ' + lic.Id);
      if lic.Expires > 0 then
        Say('  ' + _('Hết hạn:') + ' ' + FormatDateTime('yyyy-mm-dd', lic.Expires));
      if lic.Updates > 0 then
        Say('  ' + _('Cập nhật tới:') + ' ' + FormatDateTime('yyyy-mm-dd', lic.Updates));
      Say('  ' + IfThen(lic.Mid <> '', _('Kích hoạt online, gắn máy này'), _('Mã offline (không gắn máy)')));
      Say('  ' + _('Áp dụng cho:') + ' ' + LicenseAppliesText);
    end;
    Say(_('Mã máy:') + ' ' + MachineId + '  (' + MachineName + ')' + ' · ' + _('mã máy tKit Trọn bộ:') + ' ' + KitSuiteMachineId);
    if ProState in [psLicensed, psTrial] then
      Exit(0);
    Exit(2);
  end;
  if ArgValue('--activate', v) and not HasFlag('--help') then
  begin
    if IsShortKey(v) then
      ok := ActivateOnline(v, lic, licErr)
    else
      ok := InstallLicense(v, lic, licErr);
    if not ok then
    begin
      Say(_('Lỗi:') + ' ' + licErr);
      Exit(1);
    end;
    Say(Format(_('Đã kích hoạt Pro cho %s. Cảm ơn bạn đã ủng hộ tinsoftware!'), [lic.Org]));
    Say(ProStatusText);
    Exit(0);
  end;
  if HasFlag('--deactivate') and not HasFlag('--help') then
  begin
    ok := RemoveLicense(licErr);
    if licErr <> '' then
      Say(licErr);
    Say(ProStatusText);
    if ok then
      Exit(0);
    Exit(1);
  end;
  if ArgValue('--job', v) and not HasFlag('--help') then
    Exit(RunJobCli(v));
  if HasFlag('--list-jobs') and not HasFlag('--help') then
    Exit(ListJobsCli);
  if HasFlag('--remote-list') and not HasFlag('--help') then
  begin
    rl := ListRemoteProfiles;
    try
      for i := 0 to rl.Count - 1 do
        if LoadRemoteProfile(rl[i], rp) then
          Say('  ' + ProfileUri(rp) + '   (' + RemoteKindName(rp.Kind) + IfThen(rp.Host <> '', ' · ' + rp.Host) +
            IfThen(rp.SiteUrl <> '', ' · ' + rp.SiteUrl) + ')');
      if rl.Count = 0 then
        Say(_('Chưa có kết nối nào (') + RemoteIniFile + ')');
    finally
      rl.Free;
    end;
    if not RemoteEnabled then
      Say(RemoteLockedMsg);
    Exit(0);
  end;
  if ArgValue('--remote-save', v) and not HasFlag('--help') then
  begin
    if (Trim(v) = '') or (Pos('/', v) > 0) or (Pos('|', v) > 0) or (Pos(':', v) > 0) then
    begin
      Say(_('Lỗi: tên kết nối không được trống hoặc chứa / | :'));
      Exit(2);
    end;
    if not LoadRemoteProfile(v, rp) then
      rp := DefaultRemoteProfile(rkFtp);
    rp.Name := Trim(v);
    if ArgValue('--kind', rs) then
    begin
      rk := rkFtp;
      if not RemoteKindOf(LowerCase(Trim(rs)) + '://x', rk) then
      begin
        Say(_('Lỗi: --kind phải là ftp, ftps, sftp, onedrive hoặc sharepoint'));
        Exit(2);
      end;
      rp.Kind := rk;
    end;
    ArgSet('--host', rp.Host);
    if ArgValue('--port', rs) then
      rp.Port := StrToIntDef(rs, 0);
    ArgSet('--user', rp.User);
    ArgSet('--password', rp.Pass);
    if SysUtils.GetEnvironmentVariable('TFA_REMOTE_PASSWORD') <> '' then
      rp.Pass := SysUtils.GetEnvironmentVariable('TFA_REMOTE_PASSWORD');
    ArgSet('--root', rp.Root);
    if HasFlag('--insecure') then
      rp.IgnoreCert := True;
    ArgSet('--hostkey', rp.HostKey);
    ArgSet('--site', rp.SiteUrl);
    ArgSet('--library', rp.DocLib);
    ArgSet('--tenant', rp.Tenant);
    if ArgValue('--client-id', rs) then
    begin
      rp.ClientId := Trim(rs);
      rp.AuthMode := 1;
    end;
    if not IsM365Kind(rp.Kind) and (Trim(rp.Host) = '') then
    begin
      Say(_('Lỗi: cần --host'));
      Exit(2);
    end;
    SaveRemoteProfile(rp);
    Say(_('Đã lưu kết nối ') + ProfileUri(rp));
    Exit(0);
  end;
  if ArgValue('--remote-delete', v) and not HasFlag('--help') then
  begin
    if not LoadRemoteProfile(v, rp) then
    begin
      Say(_('Lỗi: không có kết nối tên ') + v);
      Exit(2);
    end;
    DeleteRemoteProfile(rp.Name);
    Say(_('Đã xoá kết nối ') + rp.Name);
    Exit(0);
  end;
  if ArgValue('--remote-test', v) and not HasFlag('--help') then
  begin
    if not IsRemoteUri(v) and LoadRemoteProfile(v, rp) then
      v := ProfileUri(rp);
    if not IsRemoteUri(v) then
    begin
      Say(_('Lỗi: không có kết nối tên ') + v);
      Exit(2);
    end;
    if not RemoteEnabled then
    begin
      Say(RemoteLockedMsg);
      Exit(2);
    end;
    if TestRemote(v, outHtml) then
    begin
      Say(v + ': ' + outHtml);
      Exit(0);
    end;
    Say(_('Lỗi: ') + v + ': ' + outHtml);
    Exit(1);
  end;
  if ArgValue('--mail-via', v) and not HasFlag('--help') then
  begin
    mc := LoadMailCfg;
    if SameText(Trim(v), 'graph') then
      mc.Via := MAIL_VIA_GRAPH
    else if SameText(Trim(v), 'smtp') then
      mc.Via := MAIL_VIA_SMTP
    else
    begin
      Say(_('Lỗi: --mail-via phải là smtp hoặc graph'));
      Exit(2);
    end;
    SaveMailCfg(mc);
    Say(_('Cách gửi thư: ') + LowerCase(Trim(v)));
    Exit(0);
  end;
  if HasFlag('--mail-login') and not HasFlag('--help') then
  begin
    if not RemoteEnabled then
    begin
      Say(_('Gửi qua Microsoft 365 (Graph) là tính năng thử nghiệm – bật ở Cài đặt › Tính năng thử nghiệm (dòng lệnh: --experimental).'));
      Exit(2);
    end;
    if not ProAllowed(pfEmail) then
    begin
      Say(ProLockedMsg(pfEmail));
      Exit(2);
    end;
    mc := LoadMailCfg;
    ArgSet('--tenant', mc.GTenant);
    ArgSet('--client-id', mc.GClientId);
    SaveMailCfg(mc);
    if not MailGraphLoginStart(rs, outHtml, v, i, msgErr) then
    begin
      Say(_('Lỗi: ') + msgErr);
      Exit(1);
    end;
    Say(Format(_('Mở %s trên máy bất kỳ và nhập mã: %s (chờ tối đa 15 phút)…'), [outHtml, rs]));
    for k := 1 to (15 * 60) div Max(i, 2) do
    begin
      Sleep(Max(i, 2) * 1000);
      if MailGraphLoginPoll(v, ok, msgErr) then
      begin
        mc := LoadMailCfg;
        Say(_('Đã đăng nhập Microsoft 365 – gửi thư từ: ') + mc.GAccount);
        Exit(0);
      end;
      if not ok then
      begin
        Say(_('Lỗi: ') + msgErr);
        Exit(1);
      end;
    end;
    Say(_('Lỗi: hết thời gian chờ đăng nhập.'));
    Exit(1);
  end;
  if HasFlag('--mail-test') and not HasFlag('--help') then
  begin
    mc := LoadMailCfg;
    ArgSet('--mail-to', mc.ToList);
    if not SendMail(mc, _('Thư thử'), Format(_('Thư thử từ %s trên máy %s – cấu hình email đã dùng được.'),
      [AppName + ' ' + AppVersion, MachineName]), '', [], v) then
    begin
      Say(_('Không gửi được email: ') + v);
      Exit(1);
    end;
    Say(_('Đã gửi thư thử tới ') + mc.ToList);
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
    if ArgValue('--mkdirs', path) and not HasFlag('--help') then
      Exit(RunMkdirs(path));
    if (ArgValue('--compare-dirs', path) or ArgValue('--verify', path)) and not HasFlag('--help') then
      Exit(RunCompare);
    if ArgValue('--undo-quarantine', path) and not HasFlag('--help') then
      Exit(RunUndoQuarantine(path));
    if (ArgValue('--copy', path) or ArgValue('--copy-job', path) or ArgValue('--undo-copy', path)) and not HasFlag('--help') then
      Exit(RunCopy);
    if (ArgValue('--organize', path) or ArgValue('--organize-folder', path) or ArgValue('--organize-watch', path) or
      ArgValue('--undo-organize', path)) and not HasFlag('--help') then
      Exit(RunOrganize);
    // tKit Link: ghi danh (app khác tìm thấy tFA – cả bản máy chủ / Task Scheduler) + nối tải HTTP, SHA-256, dịch
    KitLinkInit;
    // tKit Link: app khác hỏi tFA nhận được tham số nào (JSON một dòng)
    if ArgValue('--find-app', v) then
    begin
      // chẩn đoán: tìm app tinsoftware khác trên máy (tfa · tnk · tva)
      kf := KitFind(v);
      if KitApp(v) < 0 then
      begin
        Say(_('Lỗi: --find-app cần tfa, tnk, tva hoặc tck'));
        Exit(2);
      end;
      if not kf.Ok then
      begin
        Say(Format(_('Chưa có %s trên máy này. Cài tự động sẽ vào: %s'), [KIT_APPS[KitApp(v)].Name, KitInstallDir(v)]));
        Exit(1);
      end;
      Say(KIT_APPS[KitApp(v)].Name + ': ' + kf.Path + IfThen(kf.Cli <> '', ' · ' + kf.Cli, ''));
      Say('  version=' + kf.Version + ' · caps=' + kf.Caps + ' · source=' + kf.Source);
      Exit(0);
    end;
    if (HasFlag('--recycle-bin') or HasFlag('--empty-recycle-bin')) and not HasFlag('--help') then
      Exit(RunRecycleCli);
    if HasFlag('--disk-health') and not HasFlag('--help') then
      Exit(RunDiskHealthCli);
    if (HasOpt('--access-check') or HasOpt('--grant') or HasOpt('--temp-access-list') or HasOpt('--temp-access-revoke') or
      HasOpt('--temp-access-due') or HasOpt('--recent-growth') or HasOpt('--handover') or HasOpt('--migrate-check') or
      HasOpt('--migrate-verify') or HasOpt('--cost-set')) and not HasFlag('--help') then
      Exit(RunAccessCli);
    if HasOpt('--explorer-menu') and not HasFlag('--help') then
    begin
      // menu "t F o l d e r A u d i t ▸" trong Explorer (HKCU) – triển khai hàng loạt bằng script / GPO đăng nhập
      v := OptArg('--explorer-menu');
      {$IFDEF WINDOWS}
      if SameText(v, 'off') then
        Exit(IfThen(XMenuRemove, 0, 1))
      else if SameText(v, 'on') then
      begin
        if XMenuInstall(OptArg('--off')) then
        begin
          Say(Format(_('Đã thêm menu "%s ▸" vào Explorer.'), [XMenuTitle]));
          Exit(0);
        end;
        Exit(1);
      end;
      // không tham số: chuyển mục cũ "Quét bằng tFolderAudit" / đường dẫn exe cũ sang menu mới (như khi mở app), rồi báo
      XMenuRefresh(OptArg('--off'));
      Say(IfThen(XMenuInstalled, _('Menu Explorer: đã bật'), _('Menu Explorer: chưa bật')));
      Exit(0);
      {$ELSE}
      Say(_('Menu chuột phải của Windows / Explorer chỉ có trên Windows.'));
      Exit(0);
      {$ENDIF}
    end;
    if (HasOpt('--access-review') or HasOpt('--access-review-list') or HasOpt('--access-review-import') or
      HasOpt('--access-review-apply') or HasOpt('--access-review-minutes') or HasOpt('--canary-place') or
      HasOpt('--canary-remove') or HasOpt('--canary-check') or HasOpt('--canary-watch') or HasOpt('--canary-list') or
      HasOpt('--canary-rearm')) and not HasFlag('--help') then
      Exit(RunReviewCanaryCli);
    if HasOpt('--quick-find') and not HasFlag('--help') then
      Exit(RunQuickFindCli);
    if (HasOpt('--usb-check') or HasOpt('--usb-fix') or HasOpt('--usb-undo')) and not HasFlag('--help') then
      Exit(RunUsbCli);
    if (HasOpt('--perm-backup') or HasOpt('--perm-restore') or HasOpt('--perm-fix')) and not HasFlag('--help') then
      Exit(RunPermFixCli);
    if (HasOpt('--browser-status') or HasOpt('--browser-install') or HasOpt('--browser-uninstall')) and not HasFlag('--help') then
      Exit(RunBrowserCli);
    if HasFlag('--capabilities') then
    begin
      Say(KitCapabilitiesJson('tfa', AppVersion, TFA_CAPS));
      Exit(0);
    end;
    // máy chủ MCP cho trợ lý AI (PRO): stdout chỉ chứa JSON-RPC – không in gì khác
    // tự thêm / gỡ tfolderaudit vào cấu hình các trợ lý AI (Claude Desktop, Claude Code, Cursor, Antigravity…)
    if HasFlag('--mcp-clients') or ArgValue('--mcp-install', v) or ArgValue('--mcp-uninstall', v) then
    begin
      Exit(RunMcpClientsCli);
    end;
    if HasFlag('--mcp-config') and not HasFlag('--help') then
    begin
      v := FullPathUtf8(ArgStr(0));
      Say(McpConfigSnippet(v));
      Say('');
      Say(_('Dán vào cấu hình MCP của trợ lý AI: Claude Desktop – claude_desktop_config.json (Settings › Developer › Edit Config);'));
      Say(_('Claude Code – lệnh: claude mcp add tfolderaudit -- "<đường dẫn cli>" --mcp; VS Code – .vscode/mcp.json ("servers").'));
      if not ProAllowed(pfMcp) then
        Say(ProLockedMsg(pfMcp));
      Exit(0);
    end;
    if HasFlag('--mcp') and not HasFlag('--help') then
    begin
      HasConsole := False;
      McpOpt.Roots := '';
      ArgValue('--mcp-roots', McpOpt.Roots);
      McpOpt.AllowWrite := HasFlag('--mcp-allow-write');
      Exit(McpRunStdio);
    end;
    if HasFlag('--serve') and not HasFlag('--help') then
    begin
      ArgValue('--port', v);
      ArgValue('--reports', outHtml);
      ArgValue('--data', outCsv);
      Exit(RunServer(v, outHtml, outCsv));
    end;
    // nhập danh sách nguồn (VD tNetKit xuất thư mục chia sẻ) thành bộ nguồn – không cần PRO để lưu, quét nhiều nguồn mới cần
    if ArgValue('--import-sources', v) and not HasFlag('--help') then
    begin
      if not FileExists(v) then
      begin
        Say(_('Lỗi: không mở được tệp danh sách nguồn: ') + v);
        Exit(2);
      end;
      srcs.Name := 'tNetKit';  {noi18n}
      ArgValue('--name', srcs.Name);
      srcs.Paths := ReadSourceList(v);
      if Length(srcs.Paths) = 0 then
      begin
        Say(_('Lỗi: tệp không có đường dẫn nào (\\máy\chia sẻ, ổ đĩa hoặc thư mục): ') + v);
        Exit(2);
      end;
      SaveSourceSet(srcs);
      Say(Format(_('Đã lưu bộ nguồn "%s" – %d nguồn (%s):'), [srcs.Name, Length(srcs.Paths), SourcesFile]));
      for i := 0 to High(srcs.Paths) do
        Say('  ' + srcs.Paths[i]);
      Exit(0);
    end;
    if HasFlag('--list-sources') and not HasFlag('--help') then
    begin
      tsl := ListSourceSets;
      try
        for i := 0 to tsl.Count - 1 do
          if LoadSourceSet(tsl[i], srcs) then
            Say(srcs.Name + #9 + JoinSources(srcs.Paths));
      finally
        tsl.Free;
      end;
      Exit(0);
    end;
    srcSet := '';
    if ArgValue('--sources', srcSet) and not HasFlag('--help') then
    begin
      if not LoadSourceSet(srcSet, srcs) then
      begin
        Say(_('Lỗi: không có bộ nguồn quét tên ') + srcSet + ' (' + SourcesFile + ')');
        Exit(2);
      end;
      if Length(srcs.Paths) = 0 then
      begin
        Say(_('Lỗi: bộ nguồn quét chưa có nguồn nào: ') + srcSet);
        Exit(2);
      end;
      path := JoinSources(srcs.Paths);
      srcSet := srcs.Name;
    end
    else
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
    ArgValue('--dup-html', dupHtml);
    ArgValue('--dup-csv', dupCsv);
    ArgValue('--sec-html', secHtml);
    ArgValue('--sec-csv', secCsv);
    ArgValue('--open-csv', openCsv);
    ArgValue('--tree-txt', treeTxt);
    ArgValue('--find', findQ);
    ArgValue('--find-csv', findCsv);
    // Tìm file › Theo loại
    typeCsv := '';
    typeGroups := '';
    ArgValue('--type-csv', typeCsv);
    ArgValue('--type', typeGroups);
    typeReal := HasFlag('--type-real');
    if typeGroups <> '' then
    begin
      FtParseGroups(typeGroups, v);
      if v <> '' then
      begin
        Say(_('Lỗi: --type không hiểu nhóm: ') + v + ' – ' + _('dùng video, image, audio, doc, sheet, slide, pdf, ebook, archive, disk, backup, email, db, exe, script, code, font, design, other'));
        Exit(2);
      end;
    end;
    if typeReal and not ProAllowed(pfTypeReal) then
    begin
      Say(ProLockedMsg(pfTypeReal));
      Exit(2);
    end;
    if findQ <> '' then
    begin
      fq := ParseFindQuery(findQ, v);
      if v <> '' then
      begin
        Say(_('Lỗi: điều kiện tìm không hiểu: ') + v);
        Exit(2);
      end;
    end;
    doMail := HasFlag('--mail');
    mailMode := mmNever;
    if doMail then
    begin
      ArgValue('--mail', v);
      if Copy(v, 1, 2) = '--' then
        v := '';
      if not MailModeFromText(v, mailMode) then
      begin
        Say(_('Lỗi: --mail phải là always, alert hoặc never'));
        Exit(2);
      end;
    end;
    doAlerts := HasFlag('--alerts') or (mailMode <> mmNever);
    if (doAlerts or (mailMode <> mmNever)) and not ProAllowed(pfEmail) then
    begin
      Say(ProLockedMsg(pfEmail));
      Exit(2);
    end;
    if mailMode <> mmNever then
    begin
      mc := LoadMailCfg;
      ArgSet('--mail-to', mc.ToList);
      v := MailCfgProblem(mc);
      if v <> '' then
      begin
        Say(_('Lỗi: cấu hình email chưa đủ – ') + v);
        Exit(2);
      end;
    end;
    isMulti := (srcSet <> '') or IsMultiSource(path);
    // nguồn từ xa: bản thử nghiệm (khoá) · OneDrive / SharePoint là PRO
    for rs in SplitSources(path) do
      if IsRemoteUri(rs) then
      begin
        if not RemoteEnabled then
        begin
          Say(RemoteLockedMsg);
          Exit(2);
        end;
        if RemoteKindOf(rs, rk) and IsM365Kind(rk) and not ProAllowed(pfM365) then
        begin
          Say(ProLockedMsg(pfM365));
          Exit(2);
        end;
      end;
    if isMulti and not ProAllowed(pfMultiSource) then
    begin
      Say(ProLockedMsg(pfMultiSource));
      Exit(2);
    end;
    if (outHtml = '') and (outPdf = '') and (outCsv = '') and (dupHtml = '') and (dupCsv = '') and (secHtml = '') and
      (secCsv = '') and (openCsv = '') and (treeTxt = '') and (findQ = '') and (typeCsv = '') and not doAlerts then
    begin
      Say(_('Lỗi: cần ít nhất một trong --html, --pdf, --csv, --tree-txt, --find, --type-csv, --dup-html, --dup-csv, --sec-html, --sec-csv, --open-csv'));
      Exit(2);
    end;
    if prof = '' then
      p := profiles[0]
    else
      p := profiles.Find(prof);
    if p = nil then
    begin
      Say(_('Lỗi: không có hồ sơ "') + prof + _('". Dùng --list-profiles để xem danh sách.'));
      Exit(2);
    end;
    if ArgValue('--units', units) then
    begin
      p.SecUnits := Trim(units) <> '';
      p.Units := units;
    end;
    if HasFlag('--with-perm') then
      p.SecPerm := True;
    if HasFlag('--owners') then
      p.SecOwners := True;
    if HasFlag('--manifest') then
      p.SecManifest := True;
    if HasFlag('--no-trend') then
      p.SecTrend := False;
    if ArgValue('--perm-depth', v) then
      p.PermDepth := StrToIntDef(v, p.PermDepth);
    ArgSet('--perm-profile', p.PermProfile);
    // trình bày
    fsDot := DefaultFormatSettings;
    fsDot.DecimalSeparator := '.';
    if ArgValue('--font', v) then
    begin
      p.Style.FontBody := v;
      p.Style.FontHead := v;
    end;
    ArgSet('--font-body', p.Style.FontBody);
    ArgSet('--font-head', p.Style.FontHead);
    if ArgValue('--font-size', v) then
      p.Style.BodyPt := EnsureRange(StrToFloatDef(StringReplace(v, ',', '.', []), p.Style.BodyPt, fsDot), 6, 20);
    if ArgValue('--paper', v) then
      for k := 0 to High(PAPER_NAMES) do
        if SameText(v, PAPER_NAMES[k]) then
          p.Style.Paper := k;
    if HasFlag('--landscape') then
      p.Landscape := True;
    if ArgValue('--margin', v) then
    begin
      p.Style.MarginT := EnsureRange(StrToIntDef(v, 14), 3, 60);
      p.Style.MarginB := p.Style.MarginT + 2;
      p.Style.MarginL := p.Style.MarginT;
      p.Style.MarginR := p.Style.MarginT;
    end;
    ArgSet('--color', p.Style.Primary);
    if ArgValue('--scope', v) then
      p.UnitScope := SameText(Trim(v), 'units');
    if HasFlag('--units-gross') then
      p.UnitsNet := False
    else if HasFlag('--units-net') then
      p.UnitsNet := True;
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
    ArgSet('--exclude', opt.Excludes);
    if IsElevated then
      EnableBackupPrivilege;
    if isMulti then
    begin
      srcList := SplitSources(path);
      if srcSet = '' then
        if not ArgValue('--set-name', srcSet) or (Trim(srcSet) = '') then
          srcSet := _('Nhiều nguồn');
      path := srcSet;
      Say(Format(_('Đang quét bộ nguồn "%s" (%d nguồn):'), [srcSet, Length(srcList)]));
      for i := 0 to High(srcList) do
        Say('  ' + srcList[i]);
      job := TScanJob.CreateMulti(srcSet, srcList, opt);
      // báo cáo: mỗi nguồn là một nhóm dữ liệu (khi hồ sơ chưa có) – báo cáo tổng + từng nguồn
      if not p.SecUnits or (Trim(p.Units) = '') or (Trim(p.Units) = '*') then
      begin
        // chỉ các nguồn mở được (nguồn thiếu không có báo cáo riêng – đã ghi trong báo cáo tổng)
        srcList := nil;
        for i := 0 to job.Root.DirCount - 1 do
          if IsRemoteUri(job.Root.Dirs[i].Name) or DirectoryExists(job.Root.Dirs[i].Name) then
          begin
            SetLength(srcList, Length(srcList) + 1);
            srcList[High(srcList)] := job.Root.Dirs[i].Name;
          end;
        p.Units := SourcesUnitSpec(srcList);
        p.SecUnits := True;
        if not ArgValue('--split', v) and (Length(srcList) > 1) then
        begin
          p.SplitBy := SPLIT_UNIT;
          p.SplitSummary := True;
        end;
      end;
    end
    else
    begin
      path := NormalizeScanPath(path);
      Say(_('Đang quét ') + path + ' …');
      job := TScanJob.Create(path, opt);
    end;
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
      if root.IsVirtual then
      begin
        for i := 0 to root.DirCount - 1 do
          if dfError in root.Dirs[i].Flags then
            Say(_('Cảnh báo: không đọc được nguồn ') + root.Dirs[i].Name + ' (' + ErrorText(root.Dirs[i].ErrorCode) + ')');
        if dfError in root.Flags then
        begin
          Say(_('Lỗi: không đọc được nguồn nào của bộ ') + path);
          if job.RemoteError <> '' then
            Say('  ' + job.RemoteError);
          Exit(1);
        end;
      end
      else if ((dfError in root.Flags) or (IsRemoteUri(path) and (dfDenied in root.Flags))) and (root.DirCount = 0) and
        (root.FileCount = 0) then
      begin
        Say(_('Lỗi: không đọc được ') + path + ' (' + ErrorText(root.ErrorCode) + ')');
        if job.RemoteError <> '' then
          Say('  ' + job.RemoteError);
        Exit(1);
      end;
      if job.RemoteError <> '' then
        Say(_('Cảnh báo: ') + job.RemoteError);
      info.Path := path;
      info.ScanMs := job.ElapsedMs;
      info.Partial := job.Cancelled;
      info.Elevated := IsElevated;
      info.ScanEnd := Now;
      Say(Format(_('Xong: %s · %s file · %s thư mục · %s'), [FmtSize(root.TotalSize), FmtInt(root.TotalFiles),
        FmtInt(root.TotalDirs), FmtDuration(info.ScanMs)]));
      // sơ đồ cây thư mục dạng văn bản (như tree /A /F)
      if treeTxt <> '' then
      begin
        tto := DefaultTreeTxtOptions;
        tto.Ascii := not HasFlag('--tree-unicode');
        tto.Files := HasFlag('--tree-files');
        tto.ShowSize := HasFlag('--tree-size');
        tto.BySize := HasFlag('--tree-by-size');
        if ArgValue('--tree-depth', v) then
          tto.MaxDepth := Max(0, StrToIntDef(v, 0));
        tsl := TStringList.Create;
        try
          BuildTreeText(root, tto, info.ScanEnd, tsl);
          v := ExpandOutName(treeTxt, path);
          ForceDirectories(ExtractFileDir(v));
          SaveTreeText(tsl, v);
          Say(_('Sơ đồ cây: ') + v);
        finally
          tsl.Free;
        end;
      end;
      // tìm file theo điều kiện
      if findQ <> '' then
      begin
        fr := RunFind(root, fq, info.ScanEnd);
        Say(Format(_('Tìm file (%s): %s file · %s'), [FindQueryText(fq), FmtInt(fr.Count), FmtSize(fr.Size)]));
        for i := 0 to Min(High(fr.Refs), 9) do
          Say('  ' + fr.Refs[i].Dir.FilePath(fr.Refs[i].Idx) + '  (' + FmtSize(fr.Refs[i].Dir.Files[fr.Refs[i].Idx].Size) + ')');
        if fr.Count > 10 then
          Say(Format(_('  … và %s file khác'), [FmtInt(fr.Count - 10)]));
        if findCsv <> '' then
        begin
          v := ExpandOutName(findCsv, path);
          ForceDirectories(ExtractFileDir(v));
          WriteFindCsv(root, fr.Refs, v, p.CsvSep);
          Say('CSV:  ' + v + IfThen(fr.Truncated, Format(_(' (giới hạn %s dòng)'), [FmtInt(FIND_MAX_DEFAULT)])));
        end;
      end;
      // Tìm file › Theo loại (+ nhận diện loại thật – PRO)
      if typeCsv <> '' then
        if RunTypeCli(root, typeGroups, typeReal, HasFlag('--type-issues'), ExpandOutName(typeCsv, path), p.CsvSep) = 3 then
          if Result = 0 then
            Result := 3;
      // so sánh với lần quét trước (lịch sử lưu trên máy)
      if not ArgValue('--compare', v) then
        v := 'last';
      xj := Default(TExportJob);
      if p.SecCompare and not SameText(v, 'none') then
      begin
        if SameText(v, 'last') then
          v := FindPrevSnapshot(root.FullPath, info.ScanEnd);
        xj.CmpFile := v;
      end;
      if outHtml <> '' then
        xj.HtmlFile := ExpandOutName(outHtml, path);
      if outPdf <> '' then
        xj.PdfFile := ExpandOutName(outPdf, path);
      if outCsv <> '' then
        xj.CsvFile := ExpandOutName(outCsv, path);
      xj.Split := p.SplitBy;
      xj.Summary := p.SplitSummary;
      xj.OneFile := p.SplitOneFile;
      if HasFlag('--one-file') then
        xj.OneFile := True
      else if HasFlag('--separate-files') then
        xj.OneFile := False;
      if ArgValue('--split', v) then
      begin
        if SameText(v, 'unit') or SameText(v, 'units') then
          xj.Split := SPLIT_UNIT
        else if SameText(v, 'group') or SameText(v, 'groups') then
          xj.Split := SPLIT_GROUP
        else if SameText(v, 'none') then
          xj.Split := SPLIT_NONE
        else
        begin
          Say(_('Lỗi: --split phải là unit, group hoặc none'));
          Exit(2);
        end;
      end;
      if HasFlag('--no-summary') then
        xj.Summary := False;
      // gửi riêng từng nhóm dữ liệu (--mail-units): luôn tách theo nhóm dữ liệu, nhiều file, kèm bản tổng hợp cho IT
      mailParts := nil;
      if HasFlag('--mail-units') and (mailMode <> mmNever) and (Trim(p.Units) <> '') then
      begin
        xj.Split := SPLIT_UNIT;
        xj.Summary := True;
        xj.OneFile := False;
        mailParts := SplitPartsFor(root, p, SPLIT_UNIT);
      end;
      if (xj.Split <> SPLIT_NONE) and (Trim(p.Units) = '') then
        Say(_('Lưu ý: hồ sơ chưa có nhóm dữ liệu (--units) – không tách được, xuất một báo cáo.'));
      done := TStringList.Create;
      try
        try
          sayer := TCliSay.Create;
          try
            if (xj.HtmlFile <> '') or (xj.PdfFile <> '') or (xj.CsvFile <> '') then
              RunExport(root, p, info, xj, done, unitRows, @sayer.Msg)
            else
              unitRows := ComputeUnits(root, p.Units, False, 0, p.UnitsNet);
            if dupHtml <> '' then
              dupHtml := ExpandOutName(dupHtml, path);
            if dupCsv <> '' then
              dupCsv := ExpandOutName(dupCsv, path);
            if (dupHtml <> '') or (dupCsv <> '') then
            begin
              dupCode := RunDupCli(root, unitRows, dupHtml, dupCsv, sayer);
              if dupCode = 3 then
              begin
                if Result = 0 then
                  Result := 3;   // chuỗi sao lưu cần chú ý (đã báo) – như kiểm tra SHA-256
              end
              else if dupCode <> 0 then
                Result := 2;
            end;
            if secHtml <> '' then
              secHtml := ExpandOutName(secHtml, path);
            if secCsv <> '' then
              secCsv := ExpandOutName(secCsv, path);
            if (secHtml <> '') or (secCsv <> '') then
              if RunSecCli(root, secHtml, secCsv) <> 0 then
                Result := 2;
            if openCsv <> '' then
              RunOpenCli(root.Name, ExpandOutName(openCsv, path));
          finally
            sayer.Free;
          end;
        except
          on E: Exception do
          begin
            Say(_('Lỗi khi ghi báo cáo: ') + E.Message);
            if HasConsole and (GetEnvironmentVariable('TFA_DEBUG') <> '') then
              DumpExceptionBackTrace(Output);
            Result := 1;
          end;
        end;
        // cảnh báo theo ngưỡng + email (trước khi lưu ảnh chụp lần này: so với lần trước)
        if doAlerts then
          SendScanMail(path, root, info, unitRows, mailMode, mc, done, mailParts, xj, secHtml, dupHtml,
            ExpandOutName(treeTxt, path), Result);
        if not HasFlag('--no-history') and not info.Partial then
          SaveSnapshot(root, unitRows, info.ScanEnd);
      finally
        done.Free;
      end;
    finally
      job.Free;
    end;
  finally
    profiles.Free;
  end;
end;

end.
