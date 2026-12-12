{ tFolderAudit – TrungLap: báo cáo file trùng lặp (HTML, CSV). Chỉ đọc kết quả, không đụng tới file. }
unit tfa_dupreport;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_dup, tfa_dupname;

{ MaxGroups: số nhóm liệt kê chi tiết trong HTML (CSV luôn đủ) }
procedure WriteDupHtml(R: TDupResult; const FileName: string; MaxGroups: Integer = 1500);
procedure WriteDupCsv(R: TDupResult; const FileName: string; Sep: Char = ';');

implementation

uses
  Math, StrUtils, tfa_fmt, tfa_brand, tfa_html, tfa_i18n, tfa_sys;

function PctOf(V, Total: Int64): string;
begin
  if Total > 0 then
    Result := FmtPct(V * 100.0 / Total)
  else
    Result := '';
end;

procedure WriteDupHtml(R: TDupResult; const FileName: string; MaxGroups: Integer);
var
  h: TStringList;
  g, i, shown: Integer;
  st: TDupStatArray;
  wasted, w: Int64;
  s, cls: string;

  procedure A(const S: string);
  begin
    h.Add(S);
  end;

  procedure StatTable(const Title, Col: string; const Rows: TDupStatArray; const NoteHtml: string = '');
  var
    k: Integer;
  begin
    if Length(Rows) = 0 then
      Exit;
    A('<section class="card"><h2>' + Title + '</h2><div class="tw"><table><thead><tr><th>' + Col + '</th>' +
      _('<th class="n">Nhóm</th><th class="n">Bản thừa</th><th class="n">Lãng phí</th><th class="n">% lãng phí</th><th class="w"></th></tr></thead><tbody>'));
    for k := 0 to High(Rows) do
      A('<tr><td><b>' + HtmlEsc(Rows[k].Name) + '</b></td><td class="n">' + FmtInt(Rows[k].Groups) + '</td><td class="n">' +
        FmtInt(Rows[k].Files) + '</td><td class="n">' + FmtSize(Rows[k].Wasted) + '</td><td class="n">' +
        PctOf(Rows[k].Wasted, wasted) + '</td><td class="w"><div class="bar"><i style="width:' +
        StringReplace(FormatFloat('0.#', IfThen(wasted > 0, Rows[k].Wasted * 100.0 / wasted, 0)), ',', '.', []) +
        '%;background:#F59E0B"></i></div></td></tr>');
    A('</tbody></table></div>' + NoteHtml + '</section>');
  end;

begin
  wasted := R.Wasted;
  h := TStringList.Create;
  try
    A('<!doctype html>');
    A('<html lang="' + CurLang + '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
    A('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
    A(_('<title>Báo cáo file trùng lặp – ') + HtmlEsc(R.Root) + '</title>');
    A('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
    A('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
    A('<style>' + ReportCss +
      '.grp{border:1px solid var(--ln);border-radius:10px;margin:10px 0;break-inside:avoid-page}' +
      '.grp .gh{display:flex;flex-wrap:wrap;gap:4px 14px;padding:8px 12px;background:#F8FAFC;border-bottom:1px solid var(--ln);border-radius:10px 10px 0 0;font-size:13px}' +
      '.grp .gh b{color:var(--ink)}.grp table td{font-size:12.5px}.keep td{background:#ECFDF5!important}' +
      '.k{display:inline-block;font-size:11px;padding:0 6px;border-radius:8px;background:#D1FAE5;color:#065F46;font-weight:600}' +
      '.x{display:inline-block;font-size:11px;padding:0 6px;border-radius:8px;background:#FEF3C7;color:#92400E}' +
      '.done{display:inline-block;font-size:11px;padding:0 6px;border-radius:8px;background:#E2E8F0;color:#334155}' +
      '.warn{background:#FFFBEB;border-color:#FCD34D}</style></head><body><div class="page">');
    A('<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
      '</span></div><div class="tg">' + _(AppTagline) + '</div></div></header>');
    if R.Opt.Mode = DM_SERIES then
      A(_('<h1>Báo cáo chuỗi bản sao lưu / phiên bản</h1>'))
    else if R.Opt.Mode <> DM_CONTENT then
      A('<h1>' + _('Báo cáo file trùng lặp') + ' – ' + HtmlEsc(DupModeName(R.Opt.Mode)) + '</h1>')
    else
      A(_('<h1>Báo cáo file trùng lặp</h1>'));
    s := '<div class="meta">' + _('<span>Thư mục: <b>') + HtmlEsc(R.Root) + '</b></span>' +
      _('<span>Máy: <b>') + HtmlEsc(MachineName) + '</b></span>' +
      _('<span>Thời điểm tìm: <b>') + FmtDate(R.When) + '</b></span>' +
      _('<span>Thời gian: <b>') + FmtDuration(R.ElapsedMs) + '</b></span>' +
      _('<span>Cỡ tối thiểu: <b>') + FmtSize(R.Opt.MinSize) + '</b></span>' +
      _('<span>Loại file: <b>') + HtmlEsc(IfThen(Trim(R.Opt.Cats) = '', _('Tất cả loại file'), R.Opt.Cats)) + '</b></span>' +
      _('<span>Kiểu tìm: <b>') + HtmlEsc(DupModeName(R.Opt.Mode)) + '</b></span>' +
      IfThen(R.Opt.Mode = DM_SERIES, _('<span>Chính sách giữ: <b>') + HtmlEsc(SeriesPolicyText(R.Opt.Series)) + '</b></span>',
        _('<span>Giữ lại bản: <b>') + HtmlEsc(KeepRuleName(R.Opt.Keep)) + '</b></span>') +
      IfThen(R.Opt.Mode = DM_SIMILAR, _('<span>Giống tối thiểu: <b>') + IntToStr(R.Opt.MinSim) + '%</b></span>') +
      IfThen(R.Ignored > 0, _('<span>Đã bỏ qua: <b>') + FmtInt(R.Ignored) + _(' nhóm "Không phải trùng"</b></span>')) + '</div>';
    A(s);
    if R.Partial then
      A(_('<section class="card warn"><b>Kết quả chưa đầy đủ</b> – đã dừng giữa chừng.</section>'));
    if R.Opt.Mode = DM_SERIES then
    begin
      i := 0;
      for g := 0 to High(R.Groups) do
        if R.Groups[g].Health <> '' then
          Inc(i);
      A('<div class="kpis">' +
        '<div class="kpi"><div class="v dn">' + FmtSize(wasted) + _('</div><div class="l">Giải phóng được (bản ngoài chính sách)</div></div>') +
        '<div class="kpi"><div class="v">' + FmtInt(Length(R.Groups)) + _('</div><div class="l">Chuỗi sao lưu / phiên bản</div></div>') +
        '<div class="kpi"><div class="v">' + FmtInt(R.ExtraFiles) + _('</div><div class="l">Bản ngoài chính sách</div></div>') +
        '<div class="kpi"><div class="v' + IfThen(i > 0, ' dn') + '">' + FmtInt(i) + _('</div><div class="l">Chuỗi cần chú ý</div></div></div>'));
    end
    else
    A('<div class="kpis">' +
      '<div class="kpi"><div class="v dn">' + FmtSize(wasted) + _('</div><div class="l">Dung lượng lãng phí') +
      IfThen(R.RootSize > 0, ' · ' + PctOf(wasted, R.RootSize) + _(' thư mục')) + '</div></div>' +
      '<div class="kpi"><div class="v">' + FmtInt(Length(R.Groups)) + _('</div><div class="l">Nhóm trùng</div></div>') +
      '<div class="kpi"><div class="v">' + FmtInt(R.ExtraFiles) + _('</div><div class="l">Bản thừa (ngoài bản giữ lại)</div></div>') +
      '<div class="kpi"><div class="v">' + FmtInt(R.Considered) + _('</div><div class="l">File đã xét (') + FmtSize(R.ConsideredBytes) +
      ')</div></div></div>');
    if R.Opt.Mode <> DM_CONTENT then
    begin
      A(_('<section class="card"><h2>Cách tính</h2><ul class="adv">') +
        IfThen(R.Opt.Mode = DM_NAME, _('<li><b>Trùng tên</b>: cùng tên file (không phân biệt hoa thường, dấu tiếng Việt) nằm ở thư mục khác nhau. Không đọc nội dung – cùng cỡ thì nhiều khả năng trùng thật.</li>')) +
        IfThen(R.Opt.Mode = DM_SIMILAR, _('<li><b>Tên gần giống</b>: bỏ dấu, hoa thường, ký tự ngăn cách và đuôi kiểu bản sao ("Copy", "(1)", "final", "_v2"…), rồi so độ giống tên trong cùng đuôi file. Không đọc nội dung.</li>')) +
        IfThen(R.Opt.Mode = DM_SERIES, _('<li><b>Chuỗi sao lưu / phiên bản</b>: cùng gốc tên, khác mốc thời gian (2026-12-01, 20261201, 01-12-2026…) hoặc số phiên bản (_v2, (3), .001). Mốc lấy từ tên, không có thì ngày sửa.</li>') +
          _('<li><b>Ngoài chính sách</b> = các bản không cần giữ theo chính sách đã chọn; dung lượng giải phóng được = tổng cỡ các bản này.</li>') +
          _('<li><b>Sức khoẻ chuỗi</b>: bản mới nhất quá cũ so với nhịp thường lệ, thiếu lần sao lưu, bản nhỏ bất thường (có thể hỏng).</li>')) +
        IfThen(R.Opt.Mode <> DM_SERIES, _('<li><b>Dung lượng thừa</b> = tổng cỡ các bản không giữ lại. Nhóm theo tên không chắc trùng nội dung – chỉ cho Cách ly / Thùng rác, kiểm tra lại cỡ & ngày trước khi xử lý.</li>')) +
        '</ul></section>');
    end
    else
    A(_('<section class="card"><h2>Cách tính</h2><ul class="adv">') +
      _('<li><b>Trùng chính xác</b>: nội dung giống nhau từng byte (mã băm xxHash64 toàn bộ file), không xét tên hay ngày sửa.</li>') +
      _('<li><b>Dung lượng lãng phí</b> của một nhóm = (số bản − 1) × kích thước. Bản giữ lại chọn theo quy tắc ở trên; tên kiểu "Copy", "(1)", "Bản sao" không được ưu tiên giữ.</li>') +
      _('<li>Hard link (cùng một file trên đĩa) không tính là trùng') + IfThen(R.HardLinks > 0, ' – ' + FmtInt(R.HardLinks)) + '.</li>' +
      IfThen(R.SkipCloud > 0, _('<li>Bỏ qua ') + FmtInt(R.SkipCloud) + _(' file chỉ có trên mây (OneDrive / SharePoint chưa tải về máy).</li>')) +
      IfThen(R.SkipSystem > 0, _('<li>Bỏ qua ') + FmtInt(R.SkipSystem) + _(' file hệ thống.</li>')) +
      IfThen(R.ReadErrors > 0, '<li class="w">' + FmtInt(R.ReadErrors) + _(' file không đọc được (đang khoá / không có quyền).</li>')) +
      '</ul></section>');
    if Length(R.Units) > 0 then
    begin
      i := 0;
      for g := 0 to High(R.Groups) do
        if R.Groups[g].CrossUnit then
          Inc(i);
      StatTable(_('Theo nhóm dữ liệu'), _('Nhóm dữ liệu'), R.ByUnit,
        _('<p class="note" style="margin:8px 0 0">Lãng phí tính cho nhóm dữ liệu chứa bản thừa (bản giữ lại không tính). Nhóm nằm ở nhiều nhóm dữ liệu: ') +
        FmtInt(i) + '</p>');
    end;
    st := R.ByCat;
    StatTable(_('Theo loại file'), _('Loại'), st);
    // danh sách nhóm
    if R.Opt.Mode = DM_SERIES then
      A(_('<section class="card"><h2>Các chuỗi (mới → cũ trong mỗi chuỗi)</h2>'))
    else
      A(_('<section class="card"><h2>Các nhóm trùng (lãng phí nhiều nhất trước)</h2>'));
    shown := 0;
    for g := 0 to High(R.Groups) do
    begin
      if shown >= MaxGroups then
      begin
        A(_('<p class="note">… còn ') + FmtInt(Length(R.Groups) - shown) + _(' nhóm – xem đủ trong file CSV.</p>'));
        Break;
      end;
      Inc(shown);
      w := R.GroupWasted(g);
      if R.Groups[g].Kind = DM_CONTENT then
        s := FmtInt(Length(R.Groups[g].Files)) + _(' bản × ') + FmtSize(R.Groups[g].Size)
      else
        s := '<b>' + HtmlEsc(R.Groups[g].Key) + '</b> · ' + FmtInt(Length(R.Groups[g].Files)) + _(' bản');
      A('<div class="grp' + IfThen(R.Groups[g].Health <> '', ' warn') + '"><div class="gh"><b>#' + IntToStr(g + 1) + '</b><span>' + s +
        '</span><span>' + HtmlEsc(R.Groups[g].Cat) + '</span><span>' +
        IfThen(R.Groups[g].Kind = DM_SERIES, _('giải phóng được <b>'), _('lãng phí <b>')) + FmtSize(w) + '</b></span>' +
        IfThen(R.Groups[g].CrossUnit, _('<span class="tag">nhiều nhóm dữ liệu</span>')) +
        IfThen(R.Groups[g].Reparse, _('<span class="tag">có file reparse – có thể đã được Windows khử trùng</span>')) +
        IfThen(R.Groups[g].Health <> '', '<span class="tag" style="background:#FEF3C7;color:#92400E">⚠ ' + HtmlEsc(R.Groups[g].Health) + '</span>') +
        '<span class="mu">' + HtmlEsc(GroupReason(R.Groups[g])) + '</span></div><div class="tw"><table><tbody>');
      for i := 0 to High(R.Groups[g].Files) do
        with R.Groups[g].Files[i] do
        begin
          if Keep then
          begin
            cls := ' class="keep"';
            s := _('<span class="k">Giữ lại</span>');
          end
          else
          begin
            cls := '';
            if Status <> DS_NONE then
              s := '<span class="done">' + HtmlEsc(DupStatusText(Status)) + '</span>'
            else
              s := '<span class="x">' + HtmlEsc(FileRole(R.Groups[g], R.Groups[g].Files[i])) + '</span>';
          end;
          A('<tr' + cls + '><td style="width:110px">' + s + '</td><td class="p">' + HtmlEsc(Path) + '</td>' +
            IfThen(R.Groups[g].Kind <> DM_CONTENT, '<td class="n">' + FmtSize(Size) + '</td>') + '<td class="n">' +
            IfThen(StampFromName, FmtDate(Stamp) + _(' <small>(trong tên)</small>'), FmtDate(MTime)) + '</td><td>' + HtmlEsc(IfThen((UnitIdx >= 0) and (UnitIdx < Length(R.Units)), R.Units[UnitIdx], '')) +
            '</td></tr>');
        end;
      A('</tbody></table></div></div>');
    end;
    if Length(R.Groups) = 0 then
      A(IfThen(R.Opt.Mode = DM_SERIES, _('<p>Không tìm thấy chuỗi bản sao lưu / phiên bản nào.</p>'),
        _('<p>Không tìm thấy file trùng lặp với điều kiện đã chọn.</p>')));
    A('</section>');
    A('<footer class="ft">' + _('Tạo bởi <b>') + AppName + ' ' + AppVersion + _('</b> lúc ') + FmtDate(Now) +
      _(' · Nhà phát triển <a class="tin" href="') + DeveloperUrl + '"><b>tin</b><span>software</span></a><br>' +
      HtmlEsc(_(PrivacyNote)) + '</footer>');
    A('</div></body></html>');
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

procedure WriteDupCsv(R: TDupResult; const FileName: string; Sep: Char);
var
  h: TStringList;
  g, i: Integer;
  role: string;
begin
  h := TStringList.Create;
  try
    h.Add(CsvField(_('Nhóm'), Sep) + Sep + CsvField(_('Vai trò'), Sep) + Sep + CsvField(_('Đường dẫn'), Sep) + Sep +
      CsvField(_('Dung lượng (byte)'), Sep) + Sep + CsvField(_('Ngày sửa'), Sep) + Sep + CsvField(_('Loại'), Sep) + Sep +
      CsvField(_('Nhóm dữ liệu'), Sep) + Sep + CsvField(_('Số bản trong nhóm'), Sep) + Sep +
      CsvField(_('Lãng phí của nhóm (byte)'), Sep) + Sep + 'xxh64' + Sep + CsvField(_('Trạng thái'), Sep) + Sep +
      CsvField(_('Kiểu tìm'), Sep) + Sep + CsvField(_('Lý do vào nhóm'), Sep) + Sep + CsvField(_('Tên chung / gốc chuỗi'), Sep) + Sep +
      CsvField(_('Mốc trong tên'), Sep) + Sep + CsvField(_('Cảnh báo chuỗi'), Sep));
    for g := 0 to High(R.Groups) do
      for i := 0 to High(R.Groups[g].Files) do
        with R.Groups[g].Files[i] do
        begin
          role := FileRole(R.Groups[g], R.Groups[g].Files[i]);
          h.Add(IntToStr(g + 1) + Sep + CsvField(role, Sep) + Sep + CsvField(Path, Sep) + Sep + IntToStr(Size) + Sep +
            FormatDateTime('yyyy-mm-dd hh:nn:ss', MTime) + Sep + CsvField(R.Groups[g].Cat, Sep) + Sep +
            CsvField(IfThen((UnitIdx >= 0) and (UnitIdx < Length(R.Units)), R.Units[UnitIdx], ''), Sep) + Sep +
            IntToStr(Length(R.Groups[g].Files)) + Sep + IntToStr(R.GroupWasted(g)) + Sep +
            IfThen(R.Groups[g].Kind = DM_CONTENT, HashHex(R.Groups[g].Hash), '') + Sep +
            CsvField(DupStatusText(Status) + IfThen(Note <> '', ' – ' + Note), Sep) + Sep +
            DupModeKey(R.Groups[g].Kind) + Sep + CsvField(GroupReason(R.Groups[g]), Sep) + Sep + CsvField(R.Groups[g].Key, Sep) + Sep +
            IfThen(StampFromName, FormatDateTime('yyyy-mm-dd hh:nn', Stamp), IfThen(Ver >= 0, 'v' + IntToStr(Ver), '')) + Sep +
            CsvField(R.Groups[g].Health, Sep));
        end;
    h[0] := #$EF#$BB#$BF + h[0];   // BOM để Excel đọc đúng tiếng Việt
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

end.
