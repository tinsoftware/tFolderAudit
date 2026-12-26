{ tFolderAudit – Tài liệu bàn giao máy chủ file (File server documentation / as-built, hồ sơ bàn giao IT): một trang HTML in được gồm
  ổ đĩa (dung lượng, BitLocker, Shadow Copy, hạn mức), chia sẻ & quyền chia sẻ, hạn mức FSRM, các thư mục chính (dung lượng,
  chủ sở hữu, quyền ghi trực tiếp, chặn kế thừa), lịch & tác vụ của tFolderAudit, quyền tạm thời đang hiệu lực, chi phí ước tính
  và phần ghi chú để người bàn giao điền tay. Không LCL – dùng chung giao diện (Xuất báo cáo) và dòng lệnh (--handover). }
unit tfa_handover;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model;

{ Node = kết quả quét của Root (nil = tự tính dung lượng các thư mục cấp 1, chậm hơn) }
function HandoverHtml(const Root: string; Node: TDirNode; const FileName: string; out Err: string): Boolean;

implementation

uses
  tfa_sys, StrUtils, Math, tfa_i18n, tfa_fmt, tfa_brand, tfa_vol, tfa_acl, tfa_perm, tfa_jobs, tfa_tempaccess, tfa_permfix,
  tfa_cost;

{ mẫu tìm "<thư mục>\*" – Windows dùng dạng \\?\ để không bỏ sót đường dẫn dài hơn MAX_PATH }
function LongPat(const Dir: string): string;
begin
  {$IFDEF WINDOWS}
  Result := string(LongPath(IncludeTrailingPathDelimiter(Dir))) + '*';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(Dir) + '*';
  {$ENDIF}
end;


function H(const S: string): string;
begin
  Result := HtmlEsc(S);
end;

function DirSize(const D: string; Depth: Integer): Int64;
var
  sr: TSearchRec;
begin
  Result := 0;
  if Depth > 48 then
    Exit;
  if SysUtils.FindFirst(LongPat(D), faAnyFile, sr) <> 0 then
    Exit;
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
      begin
        if (sr.Attr and faSymLink) = 0 then
          Inc(Result, DirSize(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1));
      end
      else
        Inc(Result, sr.Size);
    until SysUtils.FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

function AclText(const E: TAclEntryArray; Explicit: Boolean; V: TVolResult): string;
var
  x: TAclEntry;
  acc: string;
begin
  Result := '';
  for x in E do
  begin
    if Explicit and ((x.Flags and ACE_INHERITED) <> 0) then
      Continue;
    if (x.Flags and ACE_INHERIT_ONLY) <> 0 then
      Continue;
    if V <> nil then
      acc := V.Account(x.Sid)
    else
      acc := ResolveSid(x.Sid, '').Account;
    if acc = '' then
      acc := x.Sid;
    Result := Result + IfThen(Result <> '', '<br>', '') + H(acc) + ': ' + IfThen(x.Allow, '', '<b>' + H(_('TỪ CHỐI')) + '</b> ') +
      H(MaskName(x.Mask));
  end;
  if Result = '' then
    Result := '<span class="m">' + H(_('(chỉ quyền kế thừa)')) + '</span>';
end;

function HandoverHtml(const Root: string; Node: TDirNode; const FileName: string; out Err: string): Boolean;
var
  sb: TStringList;
  v: TVolResult;
  vi: TVolInfo;
  sh: TShareInfo;
  q: TFsrmQuota;
  i: Integer;
  sr: TSearchRec;
  dirs: TStringList;
  d, own, host, sched: string;
  e: TAclEntryArray;
  prot: Boolean;
  er: LongWord;
  sz, total: Int64;
  jobs: TJobArray;
  j: TJobDef;
  run: TJobRun;
  tg: TTempGrantArray;
  g: TTempGrant;
  child: TDirNode;

  procedure Sec(const T: string);
  begin
    sb.Add('<h2>' + H(T) + '</h2>');
  end;

begin
  Result := False;
  Err := '';
  if not DirectoryExists(Root) then
  begin
    Err := Format(_('Không thấy thư mục %s'), [Root]);
    Exit;
  end;
  host := {$IFDEF WINDOWS}SysUtils.GetEnvironmentVariable('COMPUTERNAME'){$ELSE}SysUtils.GetEnvironmentVariable('HOSTNAME'){$ENDIF};
  sb := TStringList.Create;
  dirs := TStringList.Create;
  v := nil;
  try
    try
      v := CheckVolumes(Root);
    except
      v := nil;
    end;
    sb.Add('<!doctype html><html><head><meta charset="utf-8"><title>' + H(_('Tài liệu bàn giao máy chủ file')) + '</title>');
    sb.Add('<style>@page{size:A4;margin:14mm}body{font-family:"Exo 2",Segoe UI,Arial,sans-serif;color:#1e293b;margin:24px;font-size:13px}' +
      'h1,h2{font-family:"Chakra Petch",Segoe UI,sans-serif;color:#0f172a}h1{font-size:24px;margin-bottom:4px}h2{font-size:17px;margin-top:26px;border-bottom:2px solid #3d9bff;padding-bottom:4px}' +
      'table{border-collapse:collapse;width:100%;margin:6px 0 10px}td,th{border:1px solid #e2e8f0;padding:5px 7px;text-align:left;vertical-align:top}' +
      'th{background:#f1f5f9}.r{text-align:right}.m{color:#64748b}.fill{border-bottom:1px dotted #94a3b8;height:26px}</style></head><body>');
    sb.Add('<h1>' + H(_('Tài liệu bàn giao máy chủ file')) + '</h1>');
    sb.Add('<p class="m">' + H(Format(_('Máy: %s · Thư mục gốc: %s · Lập lúc %s'), [host, Root, FormatDateTime('dd/mm/yyyy hh:nn', Now)])) + '</p>');

    // ổ đĩa
    if (v <> nil) and (Length(v.Vols) > 0) then
    begin
      Sec(_('Ổ đĩa'));
      sb.Add('<table><tr><th>' + H(_('Ổ')) + '</th><th>' + H(_('Nhãn')) + '</th><th>' + H(_('Hệ tệp')) + '</th><th class="r">' +
        H(_('Dung lượng')) + '</th><th class="r">' + H(_('Còn trống')) + '</th><th>BitLocker</th><th>Shadow Copy</th><th>' + H(_('Hạn mức')) + '</th></tr>');
      for vi in v.Vols do
        sb.Add('<tr><td>' + H(vi.Name) + '</td><td>' + H(vi.VolLabel) + '</td><td>' + H(vi.FS) + '</td><td class="r">' +
          FmtSize(vi.Size) + '</td><td class="r">' + FmtSize(vi.Free) + IfThen(vi.Size > 0, ' (' + FmtPct(vi.Free * 100.0 / vi.Size, 0) + ')', '') +
          '</td><td>' + IfThen(vi.BlKnown, H(BlProtectionText(vi.BlProtection)), '–') + '</td><td>' +
          IfThen(vi.VssCount > 0, H(Format(_('%d bản, cũ nhất %s'), [vi.VssCount, FmtDateOnly(vi.VssOldest)])), H(_('không có'))) +
          '</td><td>' + H(QuotaStateText(vi.QuotaState)) + '</td></tr>');
      sb.Add('</table>');
    end;

    // chia sẻ
    if (v <> nil) and (Length(v.Shares) > 0) then
    begin
      Sec(_('Chia sẻ & quyền chia sẻ'));
      sb.Add('<table><tr><th>' + H(_('Chia sẻ')) + '</th><th>' + H(_('Đường dẫn')) + '</th><th>' + H(_('Quyền chia sẻ')) + '</th><th>' +
        H(_('Mô tả')) + '</th></tr>');
      for sh in v.Shares do
        if not sh.Special then
          sb.Add('<tr><td>\\' + H(IfThen(v.Server <> '', v.Server, host)) + '\' + H(sh.Name) + '</td><td>' + H(sh.Path) + '</td><td>' +
            IfThen(sh.NullDacl, H(_('Everyone: Toàn quyền')), IfThen(sh.HasAcl, AclText(sh.Acl, False, v), '–')) + '</td><td>' +
            H(sh.Remark) + '</td></tr>');
      sb.Add('</table>');
    end;

    // FSRM
    if (v <> nil) and (Length(v.Fsrm) > 0) then
    begin
      Sec(_('Hạn mức thư mục (FSRM)'));
      sb.Add('<table><tr><th>' + H(_('Thư mục')) + '</th><th class="r">' + H(_('Hạn mức')) + '</th><th class="r">' + H(_('Đã dùng')) +
        '</th><th>' + H(_('Kiểu')) + '</th></tr>');
      for q in v.Fsrm do
        sb.Add('<tr><td>' + H(q.Path) + '</td><td class="r">' + FmtSize(q.Size) + '</td><td class="r">' + FmtSize(q.Usage) +
          '</td><td>' + H(IfThen(q.Soft, _('cảnh báo (mềm)'), _('chặn (cứng)'))) + '</td></tr>');
      sb.Add('</table>');
    end;

    // thư mục chính
    Sec(_('Thư mục chính'));
    if SysUtils.FindFirst(LongPat(Root), faDirectory, sr) = 0 then
    begin
      repeat
        if ((sr.Attr and faDirectory) <> 0) and (sr.Name <> '.') and (sr.Name <> '..') and (sr.Name[1] <> '$') and
          not SameText(sr.Name, 'System Volume Information') then
          dirs.Add(sr.Name);
      until SysUtils.FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
    dirs.Sort;
    sb.Add('<table><tr><th>' + H(_('Thư mục')) + '</th><th class="r">' + H(_('Dung lượng')) + '</th><th>' + H(_('Chủ sở hữu')) +
      '</th><th>' + H(_('Quyền ghi trực tiếp')) + '</th><th>' + H(_('Người phụ trách')) + '</th></tr>');
    total := 0;
    for i := 0 to Min(dirs.Count - 1, 199) do
    begin
      d := IncludeTrailingPathDelimiter(Root) + dirs[i];
      sz := -1;
      if Node <> nil then
        for child in Node.Dirs do
          if (child <> nil) and SameText(child.Name, dirs[i]) then
            sz := child.TotalSize;
      if sz < 0 then
        sz := DirSize(d, 0);
      Inc(total, sz);
      own := '';
      e := nil;
      prot := False;
      if ReadAcl(d, e, own, prot, er) then
        own := IfThen(v <> nil, v.Account(own), ResolveSid(own, '').Account);
      sb.Add('<tr><td>' + H(dirs[i]) + IfThen(prot, ' <span class="m">(' + H(_('chặn kế thừa')) + ')</span>', '') +
        '</td><td class="r">' + FmtSize(sz) + IfThen(CostEnabled, '<br><span class="m">' + H(CostText(sz)) + '</span>', '') +
        '</td><td>' + H(own) + '</td><td>' + AclText(e, True, v) + '</td><td class="fill"></td></tr>');
    end;
    sb.Add('</table>');
    if CostEnabled then
      sb.Add('<p>' + H(Format(_('Chi phí lưu trữ ước tính của các thư mục trên: %s'), [CostText(total)])) + '</p>');

    // lịch & tác vụ
    jobs := LoadJobs;
    if Length(jobs) > 0 then
    begin
      Sec(_('Lịch & tác vụ tự động (tFolderAudit)'));
      sb.Add('<table><tr><th>' + H(_('Tên')) + '</th><th>' + H(_('Loại')) + '</th><th>' + H(_('Lịch')) + '</th><th>' + H(_('Đích')) +
        '</th><th>' + H(_('Lần chạy gần nhất')) + '</th></tr>');
      for j in jobs do
      begin
        sched := ScheduleText(j.Schedule) + IfThen(not j.Enabled, ' (' + _('tắt') + ')', '');
        sb.Add('<tr><td>' + H(j.Name) + '</td><td>' + H(JobKindName(j.Kind)) + '</td><td>' + H(sched) + '</td><td>' + H(j.Target) +
          '</td><td>' + IfThen(LastJobRun(j.Id, run), FmtDate(run.Start), '–') + '</td></tr>');
      end;
      sb.Add('</table>');
    end;

    // quyền tạm thời
    tg := TempLoad;
    d := '';
    for g in tg do
      if g.State = tsActive then
        d := d + '<tr><td>' + H(g.Path) + '</td><td>' + H(g.Account) + '</td><td>' + H(GrantLevelName(g.Level)) + '</td><td>' +
          FmtDate(g.Expires) + '</td><td>' + H(g.Reason) + '</td></tr>';
    if d <> '' then
    begin
      Sec(_('Quyền tạm thời đang hiệu lực'));
      sb.Add('<table><tr><th>' + H(_('Thư mục')) + '</th><th>' + H(_('Tài khoản')) + '</th><th>' + H(_('Quyền')) + '</th><th>' +
        H(_('Hết hạn')) + '</th><th>' + H(_('Lý do')) + '</th></tr>' + d + '</table>');
    end;

    // ghi chú bàn giao
    Sec(_('Ghi chú bàn giao (điền tay)'));
    sb.Add('<table>');
    for d in [_('Tài khoản quản trị máy chủ (không ghi mật khẩu – chỉ nơi lưu)'), _('Sao lưu: phần mềm, nơi lưu, lịch, lần thử khôi phục gần nhất'),
      _('Nhóm AD theo phòng ban & người duyệt cấp quyền'), _('Việc đang dở / lưu ý'), _('Người bàn giao · Người nhận · Ngày')] do
      sb.Add('<tr><th style="width:38%">' + H(d) + '</th><td class="fill"></td></tr>');
    sb.Add('</table>');
    sb.Add('<p class="m">' + H(Format(_('Lập bằng %s %s – dữ liệu đọc trực tiếp trên máy, không gửi đi đâu.'), [AppName, AppVersion])) + '</p>');
    sb.Add('</body></html>');
    ForceDirectories(ExtractFileDir(ExpandFileName(FileName)));
    sb.SaveToFile(FileName);
    Result := True;
  finally
    v.Free;
    dirs.Free;
    sb.Free;
  end;
end;

end.
