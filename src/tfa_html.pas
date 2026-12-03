{ tFolderAudit – báo cáo HTML một file (tự chứa: logo SVG, biểu đồ SVG, CSS; phông Chakra Petch + Exo 2
  lấy từ Google Fonts nếu có mạng, không có mạng thì dùng phông hệ thống). In ra PDF từ trình duyệt cũng đẹp. }
unit tfa_html;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_report;

procedure WriteHtmlReport(R: TReport; const FileName: string);
function ChartColor(I: Integer): string;
function ReportCss: string;

implementation

uses
  Math, base64, tfa_fmt, tfa_brand;

const
  Palette: array[0..11] of string = ('#2563EB', '#F59E0B', '#10B981', '#EF4444', '#8B5CF6', '#06B6D4',
    '#EC4899', '#84CC16', '#F97316', '#64748B', '#A855F7', '#14B8A6');

function ChartColor(I: Integer): string;
begin
  Result := Palette[I mod Length(Palette)];
end;

function F2(V: Double): string;
begin
  Result := FormatFloat('0.###', V, DefaultFormatSettings);
  Result := StringReplace(Result, ',', '.', []);
end;

function ImageDataUri(const FileName: string): string;
var
  fs: TFileStream;
  s, mime: string;
begin
  Result := '';
  if (FileName = '') or not FileExists(FileName) then
    Exit;
  try
    fs := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      SetLength(s, fs.Size);
      if fs.Size > 0 then
        fs.ReadBuffer(s[1], fs.Size);
    finally
      fs.Free;
    end;
    case LowerCase(ExtractFileExt(FileName)) of
      '.png': mime := 'image/png';
      '.svg': mime := 'image/svg+xml';
      '.gif': mime := 'image/gif';
      '.webp': mime := 'image/webp';
    else
      mime := 'image/jpeg';
    end;
    Result := 'data:' + mime + ';base64,' + EncodeStringBase64(s);
  except
    Result := '';
  end;
end;

function Bar(Pct: Double; const Color: string): string;
begin
  Result := '<div class="bar"><i style="width:' + F2(EnsureRange(Pct, 0, 100)) + '%;background:' + Color + '"></i></div>';
end;

function Donut(const Rows: TStatRowArray; MaxItems: Integer): string;
var
  i, n: Integer;
  off, rest: Double;
begin
  Result := '<svg viewBox="0 0 42 42" class="donut" role="img" aria-label="Biểu đồ tỷ trọng">' +
    '<circle cx="21" cy="21" r="15.915" fill="none" stroke="#E2E8F0" stroke-width="6"/>';
  off := 25;
  n := Min(Length(Rows), MaxItems);
  rest := 100;
  for i := 0 to n - 1 do
  begin
    if Rows[i].Pct <= 0 then
      Continue;
    Result := Result + Format('<circle cx="21" cy="21" r="15.915" fill="none" stroke="%s" stroke-width="6" ' +
      'stroke-dasharray="%s %s" stroke-dashoffset="%s"/>',
      [ChartColor(i), F2(Rows[i].Pct), F2(100 - Rows[i].Pct), F2(off)]);
    off := off - Rows[i].Pct;
    rest := rest - Rows[i].Pct;
  end;
  if (Length(Rows) > n) and (rest > 0.05) then
    Result := Result + Format('<circle cx="21" cy="21" r="15.915" fill="none" stroke="#CBD5E1" stroke-width="6" ' +
      'stroke-dasharray="%s %s" stroke-dashoffset="%s"/>', [F2(rest), F2(100 - rest), F2(off)]);
  Result := Result + '</svg>';
end;

const
  Css =
    ':root{--ink:#0F172A;--tx:#334155;--mu:#64748B;--ln:#E2E8F0;--sf:#F8FAFC;--pr:#2563EB;--t:#F87171;--b:#3d9bff}' +
    '*{box-sizing:border-box}html{-webkit-print-color-adjust:exact;print-color-adjust:exact}' +
    'body{margin:0;background:#F1F5F9;color:var(--tx);font:14px/1.5 "Exo 2","Segoe UI",Roboto,Arial,sans-serif}' +
    '.page{max-width:1100px;margin:0 auto;padding:24px 16px 40px}' +
    '.hd{display:flex;align-items:center;gap:12px;background:#0F172A;color:#E2E8F0;border-radius:14px;padding:14px 18px}' +
    '.hd .nm{font:700 22px/1 "Chakra Petch","Exo 2",sans-serif;white-space:nowrap}.hd .nm b{color:#FDE047}.hd .nm span{color:var(--b)}' +
    '.hd .tg{font-size:12px;color:#94A3B8}.hd .org{margin-left:auto;text-align:right;font-size:13px;color:#CBD5E1}' +
    '.hd .org img{max-height:40px;max-width:160px;display:block;margin-left:auto;margin-bottom:4px;background:#fff;border-radius:6px;padding:2px}' +
    'h1{font:700 26px/1.2 "Chakra Petch","Exo 2",sans-serif;color:var(--ink);margin:22px 0 6px}' +
    'h2{font:600 18px/1.3 "Chakra Petch","Exo 2",sans-serif;color:var(--ink);margin:0 0 12px}' +
    '.meta{color:var(--mu);font-size:13px;display:flex;flex-wrap:wrap;gap:4px 18px;margin-bottom:16px}.meta b{color:var(--tx);font-weight:600}' +
    '.card{background:#fff;border:1px solid var(--ln);border-radius:12px;padding:16px 18px;margin:14px 0;break-inside:avoid-page}' +
    '.kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:12px;margin:14px 0}' +
    '.kpi{background:#fff;border:1px solid var(--ln);border-radius:12px;padding:12px 14px}' +
    '.kpi .v{font:700 22px/1.2 "Chakra Petch","Exo 2",sans-serif;color:var(--ink)}.kpi .l{font-size:12px;color:var(--mu)}' +
    '.bar{height:8px;background:#E2E8F0;border-radius:6px;overflow:hidden;min-width:60px}.bar i{display:block;height:100%;border-radius:6px}' +
    '.tw{overflow-x:auto;max-width:100%}table{width:100%;border-collapse:collapse;font-size:13px}th{font:600 12px "Chakra Petch","Exo 2",sans-serif;text-transform:uppercase;letter-spacing:.02em;color:var(--mu);text-align:left;border-bottom:2px solid var(--ln);padding:6px 8px}' +
    'td{border-bottom:1px solid var(--ln);padding:6px 8px;vertical-align:middle}tr:nth-child(even) td{background:#FAFBFD}' +
    'td.n,th.n{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums}td.p{word-break:break-all}' +
    'td.w{width:22%}.dn{color:#DC2626}.ind{display:inline-block}' +
    '.adv{margin:0;padding-left:18px}.adv li{margin:4px 0}.adv li.w{color:#B45309;font-weight:600}' +
    '.two{display:grid;grid-template-columns:220px minmax(0,1fr);gap:18px;align-items:center}.donut{width:200px;height:200px;transform:rotate(-90deg)}' +
    '.dot{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:6px;vertical-align:middle}' +
    '.drv{display:flex;gap:14px;align-items:center}.drv .bar{flex:1;height:14px}' +
    '.ft{margin-top:26px;color:var(--mu);font-size:12px;text-align:center;border-top:1px solid var(--ln);padding-top:12px}' +
    '.ft .tin{white-space:nowrap;font-weight:700;text-decoration:none}.ft .tin b{color:var(--t)}.ft .tin span{color:var(--b)}' +
    '@media(max-width:640px){.two{grid-template-columns:1fr}.hd{flex-wrap:wrap}.hd .org{margin-left:0;text-align:left}td.w{display:none}}' +
    '@media print{body{background:#fff}.page{padding:0;max-width:none}.card,.kpi{border-color:#CBD5E1}a{color:inherit}}';

function ReportCss: string;
begin
  Result := Css;
end;

procedure WriteHtmlReport(R: TReport; const FileName: string);
var
  h: TStringList;
  i, j: Integer;
  s, logo, col: string;
  used: Double;

  procedure A(const S: string);
  begin
    h.Add(S);
  end;

  function Th(const Cap: string; Num: Boolean = False): string;
  begin
    if Num then
      Result := '<th class="n">' + Cap + '</th>'
    else
      Result := '<th>' + Cap + '</th>';
  end;

begin
  h := TStringList.Create;
  try
    A('<!doctype html>');
    A('<html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
    A('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
    A('<title>' + HtmlEsc(R.P.Title) + ' – ' + HtmlEsc(R.RootPath) + '</title>');
    A('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
    A('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
    A('<style>' + Css + '</style></head><body><div class="page">');

    // ---- đầu trang ----
    logo := ImageDataUri(R.P.LogoFile);
    s := '<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
      '</span></div><div class="tg">' + AppTagline + '</div></div>';
    if (logo <> '') or (R.P.Org <> '') then
    begin
      s := s + '<div class="org">';
      if logo <> '' then
        s := s + '<img src="' + logo + '" alt="">';
      s := s + HtmlEsc(R.P.Org) + '</div>';
    end;
    A(s + '</header>');

    A('<h1>' + HtmlEsc(R.P.Title) + '</h1>');
    s := '<div class="meta"><span>Thư mục: <b>' + HtmlEsc(R.RootPath) + '</b></span>' +
      '<span>Máy: <b>' + HtmlEsc(R.Machine) + '</b> (' + HtmlEsc(R.OSName) + ')</span>' +
      '<span>Thời điểm quét: <b>' + FmtDate(R.Info.ScanEnd) + '</b></span>' +
      '<span>Thời gian quét: <b>' + FmtDuration(R.Info.ScanMs) + '</b></span>';
    if R.P.Author <> '' then
      s := s + '<span>Người lập: <b>' + HtmlEsc(R.P.Author) + '</b></span>'
    else if R.UserName <> '' then
      s := s + '<span>Tài khoản: <b>' + HtmlEsc(R.UserName) + '</b></span>';
    if R.Info.Elevated then
      s := s + '<span>Quyền: <b>Admin</b></span>'
    else
      s := s + '<span>Quyền: <b>thường</b></span>';
    A(s + '<span>Hồ sơ: <b>' + HtmlEsc(R.P.Name) + '</b></span></div>');

    // ---- tóm tắt ----
    if R.P.SecSummary then
    begin
      A('<div class="kpis">');
      A('<div class="kpi"><div class="v">' + FmtSize(R.TotalSize) + '</div><div class="l">Tổng dung lượng</div></div>');
      if R.P.ShowAlloc then
        A('<div class="kpi"><div class="v">' + FmtSize(R.TotalAlloc) + '</div><div class="l">Chiếm trên đĩa</div></div>');
      A('<div class="kpi"><div class="v">' + FmtInt(R.TotalFiles) + '</div><div class="l">File</div></div>');
      A('<div class="kpi"><div class="v">' + FmtInt(R.TotalDirs) + '</div><div class="l">Thư mục</div></div>');
      if R.DeniedCount > 0 then
        A('<div class="kpi"><div class="v dn">' + FmtInt(R.DeniedCount) + '</div><div class="l">Thư mục không đọc được</div></div>');
      A('</div>');
    end;

    // ---- ổ đĩa ----
    if R.P.SecDrive and R.HasDrive and (R.DriveTotal > 0) then
    begin
      used := R.DriveUsedPct;
      if used >= R.P.WarnUsedPct then
        col := HexDanger
      else if used >= R.P.WarnUsedPct - 10 then
        col := HexWarn
      else
        col := HexPrimary;
      A('<section class="card"><h2>Ổ đĩa ' + HtmlEsc(R.DriveRoot) + '</h2><div class="drv">' + Bar(used, col) +
        '<b>' + FmtPct(used, 0) + '</b></div><div class="meta" style="margin:8px 0 0">' +
        '<span>Dung lượng ổ: <b>' + FmtSize(R.DriveTotal) + '</b></span><span>Đã dùng: <b>' +
        FmtSize(R.DriveTotal - R.DriveFree) + '</b></span><span>Còn trống: <b>' + FmtSize(R.DriveFree) +
        '</b></span><span>Thư mục này: <b>' + FmtPct(R.TotalAlloc * 100.0 / R.DriveTotal, 1) + '</b> dung lượng ổ</span></div></section>');
    end;

    // ---- nhận xét ----
    if R.P.SecAdvice and (R.Advice.Count > 0) then
    begin
      A('<section class="card"><h2>Nhận xét & khuyến nghị</h2><ul class="adv">');
      for i := 0 to R.Advice.Count - 1 do
        if (Pos('cần', R.Advice[i]) > 0) or (Pos('không đọc được', R.Advice[i]) > 0) or (Pos('dừng', R.Advice[i]) > 0) then
          A('<li class="w">' + HtmlEsc(R.Advice[i]) + '</li>')
        else
          A('<li>' + HtmlEsc(R.Advice[i]) + '</li>');
      A('</ul></section>');
    end;

    // ---- theo đơn vị báo cáo (phòng ban…) ----
    if R.P.SecUnits and (Length(R.Units) > 0) then
    begin
      A('<section class="card"><h2>Theo đơn vị báo cáo (' + IntToStr(Length(R.Units)) +
        ')</h2><div class="tw"><table><thead><tr>' + Th('#', True) + Th('Đơn vị') + Th('Dung lượng', True));
      if R.P.ShowAlloc then
        A(Th('Trên đĩa', True));
      A(Th('% tổng', True) + '<th class="w"></th>' + Th('File', True) + Th('Thư mục', True) +
        Th('File cũ hơn ' + IntToStr(Max(1, R.P.OldYears)) + ' năm', True) + Th('Sửa gần nhất', True) + '</tr></thead><tbody>');
      for i := 0 to High(R.Units) do
        with R.Units[i] do
        begin
          if IsRest then
            s := '<tr><td class="n"></td><td class="p"><i>Phần còn lại (không thuộc đơn vị nào)</i></td>'
          else if Missing then
            s := '<tr><td class="n">' + IntToStr(i + 1) + '</td><td class="p"><span class="dn">' + HtmlEsc(Name) +
              ' (không tìm thấy)</span></td>'
          else
          begin
            s := '<tr><td class="n">' + IntToStr(i + 1) + '</td><td class="p"><b>' + HtmlEsc(Name) + '</b>';
            if Denied > 0 then
              s := s + ' <span class="dn">(' + FmtInt(Denied) + ' thư mục không đọc được)</span>';
            s := s + '</td>';
          end;
          s := s + '<td class="n">' + FmtSize(Size) + '</td>';
          if R.P.ShowAlloc then
            s := s + '<td class="n">' + FmtSize(Alloc) + '</td>';
          s := s + '<td class="n">' + FmtPct(Pct) + '</td><td class="w">';
          if IsRest then
            s := s + Bar(Pct, '#94A3B8')
          else
            s := s + Bar(Pct, ChartColor(i));
          s := s + '</td><td class="n">' + FmtInt(Files) + '</td><td class="n">' + FmtInt(Dirs) + '</td><td class="n">';
          if (OldSize > 0) and (Size > 0) then
            s := s + FmtSize(OldSize) + ' (' + FmtPct(OldSize * 100.0 / Size, 0) + ')';
          s := s + '</td><td class="n">' + FmtDateOnly(MTime) + '</td></tr>';
          A(s);
        end;
      A('</tbody></table></div></section>');
    end;

    // ---- cây thư mục ----
    if R.P.SecTree and (Length(R.Tree) > 0) then
    begin
      A('<section class="card"><h2>Cây thư mục (' + IntToStr(R.P.TreeDepth) + ' cấp, từ ' +
        FormatFloat('0.##', R.P.TreeMinPct, VNFmt) + '% tổng trở lên)</h2><div class="tw"><table><thead><tr>' + Th('Thư mục') +
        Th('Dung lượng', True));
      if R.P.ShowAlloc then
        A(Th('Trên đĩa', True));
      A(Th('% tổng', True) + '<th class="w"></th>' + Th('File', True) + Th('Thư mục', True) + Th('Sửa gần nhất', True) +
        '</tr></thead><tbody>');
      for i := 0 to High(R.Tree) do
        with R.Tree[i] do
        begin
          s := '<tr><td class="p"><span class="ind" style="width:' + IntToStr(Depth * 16) + 'px"></span>';
          if Depth > 0 then
            s := s + '└ ';
          if Denied then
            s := s + '<span class="dn">' + HtmlEsc(Name) + ' (không đọc được)</span>'
          else if Depth = 0 then
            s := s + '<b>' + HtmlEsc(Name) + '</b>'
          else
            s := s + HtmlEsc(Name);
          s := s + '</td><td class="n">' + FmtSize(Size) + '</td>';
          if R.P.ShowAlloc then
            s := s + '<td class="n">' + FmtSize(Alloc) + '</td>';
          s := s + '<td class="n">' + FmtPct(PctRoot) + '</td><td class="w">' + Bar(PctRoot, ChartColor(Min(Depth, 3))) +
            '</td><td class="n">' + FmtInt(Files) + '</td><td class="n">' + FmtInt(Dirs) + '</td><td class="n">' +
            FmtDateOnly(MTime) + '</td></tr>';
          A(s);
        end;
      A('</tbody></table></div></section>');
    end;

    // ---- loại file ----
    if R.P.SecTypes and (Length(R.Cats) > 0) then
    begin
      A('<section class="card"><h2>Theo nhóm & loại file</h2><div class="two">' + Donut(R.Cats, 10) +
        '<div class="tw"><table><thead><tr>' + Th('Nhóm') + Th('Số file', True) + Th('Dung lượng', True) + Th('Tỷ trọng', True) +
        '</tr></thead><tbody>');
      for i := 0 to Min(High(R.Cats), 9) do
        A('<tr><td><span class="dot" style="background:' + ChartColor(i) + '"></span>' + HtmlEsc(R.Cats[i].Caption) +
          '</td><td class="n">' + FmtInt(R.Cats[i].Count) + '</td><td class="n">' + FmtSize(R.Cats[i].Size) +
          '</td><td class="n">' + FmtPct(R.Cats[i].Pct) + '</td></tr>');
      A('</tbody></table></div></div>');
      A('<h2 style="margin-top:18px">Đuôi file chiếm nhiều nhất</h2><div class="tw"><table><thead><tr>' + Th('Đuôi') + Th('Nhóm') +
        Th('Số file', True) + Th('Dung lượng', True) + Th('Tỷ trọng', True) + '<th class="w"></th></tr></thead><tbody>');
      for i := 0 to Min(High(R.Types), Max(1, R.P.TopTypes) - 1) do
        A('<tr><td>' + HtmlEsc(R.Types[i].Caption) + '</td><td>' + HtmlEsc(R.Types[i].Category) + '</td><td class="n">' +
          FmtInt(R.Types[i].Count) + '</td><td class="n">' + FmtSize(R.Types[i].Size) + '</td><td class="n">' +
          FmtPct(R.Types[i].Pct) + '</td><td class="w">' + Bar(R.Types[i].Pct, HexPrimary) + '</td></tr>');
      A('</tbody></table></div></section>');
    end;

    // ---- tuổi file ----
    if R.P.SecAge and (Length(R.Ages) > 0) then
    begin
      A('<section class="card"><h2>Theo tuổi file (lần sửa cuối)</h2><div class="tw"><table><thead><tr>' + Th('Khoảng thời gian') +
        Th('Số file', True) + Th('Dung lượng', True) + Th('Tỷ trọng', True) + '<th class="w"></th></tr></thead><tbody>');
      for i := 0 to High(R.Ages) do
      begin
        if i >= 4 then
          col := HexWarn
        else
          col := '#10B981';
        A('<tr><td>' + R.Ages[i].Caption + '</td><td class="n">' + FmtInt(R.Ages[i].Count) + '</td><td class="n">' +
          FmtSize(R.Ages[i].Size) + '</td><td class="n">' + FmtPct(R.Ages[i].Pct) + '</td><td class="w">' +
          Bar(R.Ages[i].Pct, col) + '</td></tr>');
      end;
      A('</tbody></table></div></section>');
    end;

    // ---- thư mục chứa nhiều dữ liệu ----
    if R.P.SecTopDirs and (Length(R.TopDirs) > 0) then
    begin
      A('<section class="card"><h2>' + IntToStr(Length(R.TopDirs)) +
        ' thư mục chứa nhiều dữ liệu nhất (tính file nằm trực tiếp trong thư mục)</h2><div class="tw"><table><thead><tr>' + Th('#', True) +
        Th('Đường dẫn') + Th('Dung lượng', True) + Th('Số file', True) + Th('Tỷ trọng', True) + Th('Sửa gần nhất', True) +
        '</tr></thead><tbody>');
      for i := 0 to High(R.TopDirs) do
        A('<tr><td class="n">' + IntToStr(i + 1) + '</td><td class="p">' + HtmlEsc(R.RelPath(R.TopDirs[i].Path)) + '</td><td class="n">' +
          FmtSize(R.TopDirs[i].Size) + '</td><td class="n">' + FmtInt(R.TopDirs[i].Files) + '</td><td class="n">' +
          FmtPct(R.TopDirs[i].PctRoot) + '</td><td class="n">' + FmtDateOnly(R.TopDirs[i].MTime) + '</td></tr>');
      A('</tbody></table></div></section>');
    end;

    // ---- file lớn nhất ----
    if R.P.SecTopFiles and (Length(R.TopFiles) > 0) then
    begin
      A('<section class="card"><h2>' + IntToStr(Length(R.TopFiles)) + ' file lớn nhất</h2><div class="tw"><table><thead><tr>' +
        Th('#', True) + Th('Tên file') + Th('Thư mục') + Th('Dung lượng', True) + Th('Sửa lần cuối', True) +
        '</tr></thead><tbody>');
      for i := 0 to High(R.TopFiles) do
        A('<tr><td class="n">' + IntToStr(i + 1) + '</td><td class="p">' + HtmlEsc(R.TopFiles[i].Name) + '</td><td class="p">' +
          HtmlEsc(R.RelPath(R.TopFiles[i].Dir)) + '</td><td class="n">' + FmtSize(R.TopFiles[i].Size) + '</td><td class="n">' +
          FmtDateOnly(R.TopFiles[i].MTime) + '</td></tr>');
      A('</tbody></table></div></section>');
    end;

    // ---- không đọc được ----
    if R.P.SecDenied and (R.Denied.Count > 0) then
    begin
      A('<section class="card"><h2>Thư mục không đọc được (' + FmtInt(R.DeniedCount) + ')</h2><div class="tw"><table><thead><tr>' +
        Th('Đường dẫn') + Th('Lý do') + '</tr></thead><tbody>');
      for i := 0 to R.Denied.Count - 1 do
      begin
        s := R.Denied[i];
        j := Pos(#9, s);
        A('<tr><td class="p">' + HtmlEsc(Copy(s, 1, j - 1)) + '</td><td class="dn">' + HtmlEsc(Copy(s, j + 1, MaxInt)) +
          '</td></tr>');
      end;
      A('</tbody></table></div></section>');
    end;

    if Trim(R.P.Notes) <> '' then
      A('<section class="card"><h2>Ghi chú</h2><p>' + StringReplace(HtmlEsc(R.P.Notes), LineEnding, '<br>', [rfReplaceAll]) +
        '</p></section>');

    A('<footer class="ft">Tạo bởi <b>' + AppName + ' ' + AppVersion + '</b> lúc ' + FmtDate(R.Generated) +
      ' · Nhà phát triển <a class="tin" href="' + DeveloperUrl + '"><b>tin</b><span>software</span></a><br>' +
      HtmlEsc(PrivacyNote) + '</footer>');
    A('</div></body></html>');
    h.WriteBOM := False;
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

end.
