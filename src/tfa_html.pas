{ tFolderAudit – báo cáo HTML một file (tự chứa: logo SVG, biểu đồ SVG, CSS; phông Chakra Petch + Exo 2
  lấy từ Google Fonts nếu có mạng, không có mạng thì dùng phông hệ thống). In ra PDF từ trình duyệt cũng đẹp. }
unit tfa_html;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_report, tfa_combo, tfa_trend, tfa_owners;

procedure WriteHtmlReport(R: TReport; const FileName: string);
{ một file: báo cáo tổng quan trước, rồi chi tiết từng phần (mỗi phần sang trang mới khi in), có mục lục }
procedure WriteHtmlReportBook(Main: TReport; const Parts: array of TReport; const FileName: string);
function ChartColor(I: Integer): string;
function ReportCss: string;
{ biểu đồ đường SVG cho xu hướng dung lượng (màu theo ChartColor, chuỗi 0 đậm hơn khi First0Bold) }
function TrendSvg(const S: array of TTrendSeries; First0Bold: Boolean): string;

implementation

uses
  Math, StrUtils, base64, tfa_fmt, tfa_brand, tfa_rephead, tfa_style, tfa_i18n, tfa_tmlayout, tfa_pro;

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
  Result := _('<svg viewBox="0 0 42 42" class="donut" role="img" aria-label="Biểu đồ tỷ trọng">') +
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
    '.hd.cl{background:#fff;border:1px solid #E2E8F0}.hd.cl .org{margin-left:0;text-align:left;color:#0F172A;font-weight:600;font-size:15px}' +
    '.hd .org img{max-height:40px;max-width:160px;display:block;margin-left:auto;margin-bottom:4px;background:#fff;border-radius:6px;padding:2px}' +
    'h1{font:700 26px/1.2 "Chakra Petch","Exo 2",sans-serif;color:var(--ink);margin:22px 0 6px}' +
    'h2{font:600 18px/1.3 "Chakra Petch","Exo 2",sans-serif;color:var(--ink);margin:0 0 12px}' +
    '.meta{color:var(--mu);font-size:13px;display:flex;flex-wrap:wrap;gap:4px 18px;margin-bottom:16px}.meta b{color:var(--tx);font-weight:600}' +
    'svg.tm{width:100%;height:auto;display:block;border-radius:6px}.card{background:#fff;border:1px solid var(--ln);border-radius:12px;padding:16px 18px;margin:14px 0;break-inside:avoid-page}' +
    '.kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:12px;margin:14px 0}' +
    '.kpi{background:#fff;border:1px solid var(--ln);border-radius:12px;padding:12px 14px}' +
    '.kpi .v{font:700 22px/1.2 "Chakra Petch","Exo 2",sans-serif;color:var(--ink)}.kpi .l{font-size:12px;color:var(--mu)}' +
    '.bar{height:8px;background:#E2E8F0;border-radius:6px;overflow:hidden;min-width:60px}.bar i{display:block;height:100%;border-radius:6px}' +
    '.tw{overflow-x:auto;max-width:100%}table{width:100%;border-collapse:collapse;font-size:13px}th{font:600 12px "Chakra Petch","Exo 2",sans-serif;text-transform:uppercase;letter-spacing:.02em;color:var(--mu);text-align:left;border-bottom:2px solid var(--ln);padding:6px 8px}' +
    'td{border-bottom:1px solid var(--ln);padding:6px 8px;vertical-align:middle}tr:nth-child(even) td{background:#FAFBFD}' +
    'td.n,th.n{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums}td.p{word-break:break-all}' +
    'td.w{width:22%}.dn{color:#DC2626}.ind{display:inline-block}' +
    '.up{color:#B45309;font-weight:600}.down{color:#15803D;font-weight:600}.mu{color:#94A3B8}' +
    '.sub{font-size:11px;color:#64748B;font-weight:400}.note{margin:-6px 0 10px;color:#64748B;font-size:12px}' +
    '.tag{display:inline-block;font-size:11px;padding:0 6px;border-radius:8px;background:#DBEAFE;color:#1E40AF}.tag.dn{background:#FEE2E2;color:#B91C1C}' +
    'td.u{min-width:170px}.xt td.n{min-width:78px}.xt tr.tot td{border-top:2px solid var(--ln);background:#F8FAFC}' +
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
  Result := Css + HeadCss;
end;

function XEsc(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

{ số ký tự UTF-8 / cắt theo ký tự (không dùng LazUTF8 – bản dòng lệnh build bằng fpc thuần) }
function U8Len(const S: string): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 1 to Length(S) do
    if (Ord(S[i]) and $C0) <> $80 then
      Inc(Result);
end;

function U8Copy(const S: string; N: Integer): string;
var
  i, c: Integer;
begin
  c := 0;
  for i := 1 to Length(S) do
    if (Ord(S[i]) and $C0) <> $80 then
    begin
      Inc(c);
      if c > N then
        Exit(Copy(S, 1, i - 1));
    end;
  Result := S;
end;

{ bản đồ dung lượng → SVG (co giãn theo bề rộng trang) }
function TreemapSvg(R: TReport): string;
var
  i, maxCh: Integer;
  clr: LongWord;
  t: string;
  sb: TStringList;
  fs: TFormatSettings;

  function F(V: Double): string;
  begin
    Result := FormatFloat('0.#', V, fs);
  end;

begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  fs.ThousandSeparator := #0;
  sb := TStringList.Create;
  try
    sb.Add('<svg class="tm" viewBox="0 0 ' + IntToStr(TM_W) + ' ' + IntToStr(TM_H) +
      '" xmlns="http://www.w3.org/2000/svg" font-family="Exo 2,Segoe UI,sans-serif" font-size="11">');
    for i := 0 to High(R.Tm) do
      with R.Tm[i] do
      begin
        clr := TmLevelColor(Depth);
        if Kind = tkFiles then
          clr := TmMix(clr, $FFFFFF, 0.35)
        else if Kind = tkRest then
          clr := TmMix(clr, $FFFFFF, 0.55);
        t := '<rect x="' + F(X) + '" y="' + F(Y) + '" width="' + F(W) + '" height="' + F(H) + '" fill="' + TmHex(clr) +
          '" stroke="' + TmHex(TmMix(clr, $0F172A, 0.28)) + '" stroke-width="0.8"><title>' + XEsc(R.TmPaths[i]) + ' – ' +
          XEsc(R.TmNames[i]) + ' – ' + FmtSize(Size) + '</title></rect>';
        sb.Add(t);
        if ((Kind = tkDir) and not Leaf and not Head) or (W < 34) or (H < 15) then
          Continue;
        maxCh := Trunc((W - 6) / 6.2);
        t := R.TmNames[i] + ' (' + FmtSize(Size) + ')';
        if U8Len(t) > maxCh then
        begin
          t := R.TmNames[i];
          if U8Len(t) > maxCh then
            t := U8Copy(t, Max(1, maxCh - 1)) + '…';
        end;
        sb.Add('<text x="' + F(X + 4) + '" y="' + F(Y + 12.5) + '" fill="' + IfThen(TmIsDark(clr), '#fff', '#0F172A') +
          '" pointer-events="none">' + XEsc(t) + '</text>');
      end;
    sb.Add('</svg>');
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function TrendSvg(const S: array of TTrendSeries; First0Bold: Boolean): string;
const
  W = 760; H = 230; L = 78; RM = 16; T = 12; B = 30;
var
  sb: TStringList;
  fs: TFormatSettings;
  t0, t1: TDateTime;
  vmin, vmax: Int64;
  lo, hi, st, v: Double;
  i, j: Integer;
  pts, col: string;

  function F(V: Double): string;
  begin
    Result := FormatFloat('0.#', V, fs);
  end;

  function X(Tm: TDateTime): Double;
  begin
    if t1 > t0 then
      Result := L + (Tm - t0) / (t1 - t0) * (W - L - RM)
    else
      Result := L + (W - L - RM) / 2;
  end;

  function Y(V: Double): Double;
  begin
    Result := T + (1 - (V - lo) / (hi - lo)) * (H - T - B);
  end;

begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  fs.ThousandSeparator := #0;
  TrendBounds(S, t0, t1, vmin, vmax);
  TrendAxis(vmin, vmax, lo, hi, st);
  sb := TStringList.Create;
  try
    sb.Add('<svg class="trend" viewBox="0 0 ' + IntToStr(W) + ' ' + IntToStr(H) +
      '" xmlns="http://www.w3.org/2000/svg" font-family="Exo 2,Segoe UI,sans-serif" font-size="11" style="width:100%;max-width:' +
      IntToStr(W) + 'px;height:auto">');
    v := lo;
    while v <= hi + st / 2 do
    begin
      sb.Add('<line x1="' + IntToStr(L) + '" x2="' + IntToStr(W - RM) + '" y1="' + F(Y(v)) + '" y2="' + F(Y(v)) +
        '" stroke="#E2E8F0" stroke-width="1"/><text x="' + IntToStr(L - 6) + '" y="' + F(Y(v) + 4) +
        '" text-anchor="end" fill="#64748B">' + XEsc(FmtSize(Round(v))) + '</text>');
      v := v + st;
    end;
    sb.Add('<text x="' + IntToStr(L) + '" y="' + IntToStr(H - 8) + '" fill="#64748B">' + FmtDateOnly(t0) + '</text>');
    if t1 > t0 then
      sb.Add('<text x="' + IntToStr(W - RM) + '" y="' + IntToStr(H - 8) + '" text-anchor="end" fill="#64748B">' + FmtDateOnly(t1) + '</text>');
    if (t1 - t0) >= 4 then
      sb.Add('<text x="' + F(X((t0 + t1) / 2)) + '" y="' + IntToStr(H - 8) + '" text-anchor="middle" fill="#64748B">' +
        FmtDateOnly((t0 + t1) / 2) + '</text>');
    for i := High(S) downto 0 do
    begin
      col := ChartColor(i);
      pts := '';
      for j := 0 to High(S[i].Pts) do
        pts := pts + F(X(S[i].Pts[j].Time)) + ',' + F(Y(S[i].Pts[j].Size)) + ' ';
      sb.Add('<polyline fill="none" stroke="' + col + '" stroke-width="' + IfThen(First0Bold and (i = 0), '3', '2') +
        '" stroke-linejoin="round" points="' + Trim(pts) + '"/>');
      for j := 0 to High(S[i].Pts) do
        sb.Add('<circle cx="' + F(X(S[i].Pts[j].Time)) + '" cy="' + F(Y(S[i].Pts[j].Size)) + '" r="3" fill="' + col +
          '"><title>' + XEsc(S[i].Name) + ' – ' + FmtDate(S[i].Pts[j].Time) + ' – ' + FmtSize(S[i].Pts[j].Size) +
          '</title></circle>');
    end;
    sb.Add('</svg>');
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

{ Mode: 0 trọn file · 1 phần đầu của file nhiều phần (không đóng thẻ) · 2 phần sau (chỉ thân, sang trang mới) }
procedure GenHtml(R: TReport; h: TStringList; Mode: Integer; const Anchor, Toc: string);
var
  i, j: Integer;
  s, logo, col: string;
  hd: TReportHead;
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

  function DeltaHtml(D: Int64): string;
  begin
    if D > 0 then
      Result := '<span class="up">' + FmtSizeDelta(D) + '</span>'
    else if D < 0 then
      Result := '<span class="down">' + FmtSizeDelta(D) + '</span>'
    else
      Result := '<span class="mu">0 B</span>';
  end;

  function PctChange(Before, After: Int64): string;
  begin
    if Before > 0 then
      Result := ', ' + IfThen(After >= Before, '+', '−') + FmtPct(Abs(After - Before) * 100.0 / Before)
    else
      Result := '';
  end;

  function PctOf(V: Int64): string;
  begin
    if R.Combo.Total > 0 then
      Result := FmtPct(V * 100.0 / R.Combo.Total)
    else
      Result := '';
  end;

  procedure ComboSection;
  var
    k: Integer;
    c: TComboData;
  begin
    c := R.Combo;
    A(_('<section class="card"><h2>Dung lượng &amp; phân quyền</h2>'));
    if not c.Has then
    begin
      A(_('<p class="note">Không đọc được danh sách quyền: ') + HtmlEsc(c.Err) + '</p></section>');
      Exit;
    end;
    A(_('<p class="note">Đọc quyền tới ') + IntToStr(c.Depth) + _(' level (chỉ đọc – không thay đổi quyền)') +
      IfThen(c.ProfileName <> '', _(' · hồ sơ phân quyền: ') + HtmlEsc(c.ProfileName)) + ' · ' + FmtInt(c.Accounts) +
      _(' tài khoản (đã mở nhóm)') + ' · ' + FmtDuration(c.ElapsedMs) + '</p>');
    A('<div class="kpis">' +
      '<div class="kpi"><div class="v' + IfThen(c.ExpBroadW > 0, ' dn') + '">' + FmtSize(c.ExpBroadW) +
      _('</div><div class="l">Nhóm chung (Everyone…) GHI được') + IfThen(c.ExpBroadW > 0, ' · ' + PctOf(c.ExpBroadW)) + '</div></div>' +
      '<div class="kpi"><div class="v">' + FmtSize(c.ExpBroadR) + _('</div><div class="l">Nhóm chung đọc được') +
      IfThen(c.ExpBroadR > 0, ' · ' + PctOf(c.ExpBroadR)) + '</div></div>' +
      '<div class="kpi"><div class="v">' + FmtSize(c.ExpDirect) + _('</div><div class="l">Có cấp quyền trực tiếp cho người dùng</div></div>') +
      '<div class="kpi"><div class="v' + IfThen(c.RisksHigh > 0, ' dn') + '">' + FmtInt(c.RisksHigh) + ' / ' + FmtInt(c.RisksTotal) +
      _('</div><div class="l">Rủi ro cao / tổng phát hiện</div></div></div>'));
    if Length(c.Units) > 0 then
    begin
      A(_('<h3>Theo nhóm dữ liệu – ai ghi được, ai chỉ đọc</h3><div class="tw"><table><thead><tr>') + Th(_('Nhóm dữ liệu')) +
        Th(_('Dung lượng'), True) + Th(_('% tổng'), True) + Th(_('Ghi được'), True) + Th(_('Người ghi được')) +
        Th(_('Chỉ đọc'), True) + Th(_('Người chỉ đọc')) + Th(_('Nhóm chung')) + '</tr></thead><tbody>');
      for k := 0 to High(c.Units) do
        with c.Units[k] do
        begin
          if not Found then
            Continue;
          A('<tr><td><b>' + HtmlEsc(Title) + '</b></td><td class="n">' + FmtSize(Size) + '</td><td class="n">' + FmtPct(Pct) +
            '</td><td class="n">' + IntToStr(Writers) + '</td><td>' + HtmlEsc(WriterNames) + '</td><td class="n">' +
            IntToStr(Readers - Writers) + '</td><td>' + HtmlEsc(ReaderNames) + '</td><td' + IfThen(BroadW, ' class="dn"') + '>' +
            HtmlEsc(Broad) + '</td></tr>');
        end;
      A('</tbody></table></div>');
    end;
    A(_('<h3>Theo thư mục</h3><div class="tw"><table><thead><tr>') + Th(_('Thư mục')) + Th(_('Dung lượng'), True) +
      Th(_('% tổng'), True) + Th(_('Số file'), True) + Th(_('Đọc được'), True) + Th(_('Ghi được'), True) +
      Th(_('Cấp trực tiếp'), True) + Th(_('Nhóm chung')) + Th(_('Rủi ro'), True) + '</tr></thead><tbody>');
    for k := 0 to High(c.Rows) do
      with c.Rows[k] do
        A('<tr><td style="padding-left:' + IntToStr(8 + 16 * (Level - 1)) + 'px" title="' + HtmlEsc(Path) + '">' +
          IfThen(Level = 1, '<b>' + HtmlEsc(Name) + '</b>', HtmlEsc(Name)) +
          IfThen(Protected, _(' <span title="tắt kế thừa">⛔</span>')) + IfThen(Err <> 0, ' <span class="dn">!</span>') +
          '</td><td class="n">' + IfThen(Found, FmtSize(Size), '–') + '</td><td class="n">' + IfThen(Found, FmtPct(Pct)) +
          '</td><td class="n">' + IfThen(Found, FmtInt(Files)) + '</td><td class="n">' + IntToStr(Readers) + '</td><td class="n">' +
          IntToStr(Writers) + '</td><td class="n">' + IfThen(Direct > 0, IntToStr(Direct)) + '</td><td' +
          IfThen(BroadW, ' class="dn"') + '>' + HtmlEsc(Broad) + '</td><td class="n' + IfThen(RiskHigh > 0, ' dn') + '">' +
          IfThen(RiskHigh + RiskMed > 0, IntToStr(RiskHigh + RiskMed)) + '</td></tr>');
    A(_('</tbody></table></div><p class="note">Đọc / Ghi được = số tài khoản (đã mở nhóm, không tính nhóm chung) có quyền hiệu lực. ') +
      _('Dung lượng "nhóm chung ghi / đọc được", "cấp trực tiếp" tính theo phần riêng của từng thư mục trong bảng (không cộng trùng); ') +
      _('thư mục sâu hơn được tính theo thư mục cha gần nhất trong bảng. Chi tiết từng ô quyền: xuất ma trận ở thẻ Phân quyền.</p></section>'));
  end;

  procedure UnitsTable(const U: TUnitRowArray; const Title: string; IsGroup: Boolean);
  var
    k: Integer;
    hasGrp, hasDelta: Boolean;
    t: string;
  begin
    hasGrp := False;
    hasDelta := False;
    for k := 0 to High(U) do
    begin
      if (U[k].Group <> '') and not IsGroup then
        hasGrp := True;
      if U[k].HasDelta then
        hasDelta := True;
    end;
    A('<section class="card"><h2>' + HtmlEsc(Title) + '</h2><div class="tw"><table><thead><tr>' + Th('#', True) +
      Th(IfThen(IsGroup, _('Khối'), _('Nhóm dữ liệu'))) + IfThen(hasGrp, Th(_('Khối'))) + Th(_('Dung lượng'), True));
    if R.P.ShowAlloc then
      A(Th(_('Trên đĩa'), True));
    if hasDelta then
      A(Th(_('So với lần trước'), True));
    A(Th(_('% tổng'), True) + '<th class="w"></th>' + Th(_('Số file'), True) + Th(_('Số thư mục'), True) +
      Th(_('File cũ hơn ') + IntToStr(Max(1, R.P.OldYears)) + _(' năm'), True) + Th(_('Sửa gần nhất'), True) + '</tr></thead><tbody>');
    for k := 0 to High(U) do
      with U[k] do
      begin
        if IsRest and not IsGroup then
          t := _('<tr><td class="n"></td><td class="u"><i>Phần còn lại (không thuộc nhóm dữ liệu nào)</i></td>')
        else if IsRest then
          t := _('<tr><td class="n"></td><td class="u"><i>Phần còn lại</i></td>')
        else if Missing then
          t := '<tr><td class="n">' + IntToStr(k + 1) + '</td><td class="u"><span class="dn">' + HtmlEsc(UnitLabel(U[k])) +
            _(' (không tìm thấy ') + HtmlEsc(Name) + ')</span></td>'
        else
        begin
          t := '<tr><td class="n">' + IntToStr(k + 1) + '</td><td class="u"><b>' + HtmlEsc(UnitLabel(U[k])) + '</b>';
          if IsGroup then
            t := t + '<div class="sub">' + HtmlEsc(Name) + '</div>'
          else if Title <> '' then
            t := t + '<div class="sub">' + HtmlEsc(Name) + '</div>';
          if Net and (NetExcl <> '') and not IsGroup then
            t := t + _('<div class="sub">không gồm nhóm con: ') + HtmlEsc(NetExcl) + '</div>';
          if Nested and Net and not IsGroup then
            t := t + _('<div class="sub">đã trừ khỏi ') + HtmlEsc(ParentLabel) + '</div>'
          else if Nested and not IsGroup then
            t := t + _('<div class="sub">nằm trong nhóm dữ liệu khác – không cộng trùng khi gom nhóm</div>');
          if Denied > 0 then
            t := t + ' <span class="dn">(' + FmtInt(Denied) + _(' thư mục không đọc được)</span>');
          t := t + '</td>';
        end;
        if hasGrp then
          t := t + '<td>' + HtmlEsc(Group) + '</td>';
        t := t + '<td class="n">' + FmtSize(Size) + '</td>';
        if R.P.ShowAlloc then
          t := t + '<td class="n">' + FmtSize(Alloc) + '</td>';
        if hasDelta then
          t := t + '<td class="n">' + IfThen(HasDelta, DeltaHtml(Delta), _('<span class="mu">mới</span>')) + '</td>';
        t := t + '<td class="n">' + FmtPct(Pct) + '</td><td class="w">';
        if IsRest then
          t := t + Bar(Pct, '#94A3B8')
        else
          t := t + Bar(Pct, ChartColor(k));
        t := t + '</td><td class="n">' + FmtInt(Files) + '</td><td class="n">' + FmtInt(Dirs) + '</td><td class="n">';
        if (OldSize > 0) and (Size > 0) then
          t := t + FmtSize(OldSize) + ' (' + FmtPct(OldSize * 100.0 / Size, 0) + ')';
        t := t + '</td><td class="n">' + FmtDateOnly(MTime) + '</td></tr>';
        A(t);
      end;
    A('</tbody></table></div></section>');
  end;

  { bảng chéo: ô tô đậm nhạt theo tỷ trọng trong hàng (bản đồ nhiệt) }
  procedure CrossTable(const X: TCrossTab);
  var
    r, c: Integer;
    t: string;
    p: Double;
  begin
    if (Length(X.Rows) = 0) or (X.Total = 0) then
      Exit;
    t := '<section class="card"><h2>' + HtmlEsc(X.Title) + _('</h2><p class="note">Ô càng đậm = chiếm tỷ trọng càng lớn ') +
      _('trong dung lượng của hàng đó.</p><div class="tw"><table class="xt"><thead><tr>') + Th(HtmlEsc(X.RowHead));
    for c := 0 to High(X.Cols) do
      t := t + Th(HtmlEsc(X.Cols[c]), True);
    A(t + Th(_('Tổng'), True) + '</tr></thead><tbody>');
    for r := 0 to High(X.Rows) do
    begin
      t := '<tr><td class="p"><b>' + HtmlEsc(X.Rows[r]) + '</b></td>';
      for c := 0 to High(X.Cols) do
      begin
        if X.RowTotals[r] > 0 then
          p := X.Vals[r][c] / X.RowTotals[r]
        else
          p := 0;
        if X.Vals[r][c] = 0 then
          t := t + '<td class="n mu">–</td>'
        else
          t := t + '<td class="n" style="background:rgba(37,99,235,' + F2(0.06 + p * 0.6) + ')' +
            IfThen(p > 0.55, ';color:#fff', '') + '" title="' + FmtPct(p * 100) + _(' của hàng">') + FmtSize(X.Vals[r][c]) + '</td>';
      end;
      A(t + '<td class="n"><b>' + FmtSize(X.RowTotals[r]) + '</b></td></tr>');
    end;
    t := _('<tr class="tot"><td><b>Tổng</b></td>');
    for c := 0 to High(X.Cols) do
      t := t + '<td class="n"><b>' + FmtSize(X.ColTotals[c]) + '</b><div class="sub">' +
        FmtPct(X.ColTotals[c] * 100.0 / X.Total, 0) + '</div></td>';
    A(t + '<td class="n"><b>' + FmtSize(X.Total) + '</b></td></tr></tbody></table></div></section>');
  end;

begin
  hd := R.P.Head;
  if Mode = 2 then
    A('<div class="page part" id="' + Anchor + '">')
  else
  begin
    A('<!doctype html>');
    A('<html lang="' + CurLang + '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
    if not ProClean(R.P.Clean) then
      A('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
    A('<title>' + HtmlEsc(HeadExpand(R.P.Title, R.RootPath, R.Info.ScanEnd)) + ' – ' + HtmlEsc(R.RootPath) + '</title>');
    if StyleUsesBundled(R.P.Style) then
    begin
      A('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
      A('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
    end;
    A('<style>' + ReportCss + StyleCss(R.P.Style, R.P.Landscape) +
      '.part{break-before:page;page-break-before:always;border-top:3px dashed #CBD5E1;margin-top:28px}' +
      '@media print{.part{border-top:0;margin-top:0}}</style></head><body><div class="page"' +
      IfThen(Anchor <> '', ' id="' + Anchor + '"') + '>');
  end;
  begin

    // ---- đầu trang ----
    logo := ImageDataUri(R.P.LogoFile);
    if ProClean(R.P.Clean) then
      s := '<header class="hd cl">'   // báo cáo sạch: chỉ logo & tên đơn vị
    else
      s := '<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
        '</span></div><div class="tg">' + _(AppTagline) + '</div></div>';
    if (logo <> '') or (R.P.Org <> '') then
    begin
      s := s + '<div class="org">';
      if logo <> '' then
        s := s + '<img src="' + logo + '" alt="">';
      s := s + HtmlEsc(R.P.Org) + '</div>';
    end;
    if (not ProClean(R.P.Clean)) or (logo <> '') or (R.P.Org <> '') then
      A(s + '</header>');

    A(HeadHtmlTop(hd, R.RootPath, R.Info.ScanEnd));
    s := '<div class="meta">' + HeadHtmlMeta(hd, R.RootPath, R.Info.ScanEnd) +
      _('<span>Thư mục: <b>') + HtmlEsc(R.RootPath) + '</b></span>' +
      IfThen(R.ScopeOn, _('<span>Phạm vi: <b>') + Format(_('%d nhóm dữ liệu'), [R.ScopeCount]) + '</b></span>');
    if not hd.HideTech then
    begin
      s := s + _('<span>Máy: <b>') + HtmlEsc(R.Machine) + '</b> (' + HtmlEsc(R.OSName) + ')</span>' +
        _('<span>Thời điểm quét: <b>') + FmtDate(R.Info.ScanEnd) + '</b></span>' +
        _('<span>Thời gian quét: <b>') + FmtDuration(R.Info.ScanMs) + '</b></span>';
      if R.UserName <> '' then
        s := s + _('<span>Tài khoản chạy: <b>') + HtmlEsc(R.UserName) + '</b></span>';
      if R.Info.Elevated then
        s := s + _('<span>Quyền: <b>Admin</b></span>')
      else
        s := s + _('<span>Quyền: <b>thường</b></span>');
      s := s + _('<span>Hồ sơ: <b>') + HtmlEsc(R.P.Name) + '</b></span>';
    end;
    A(s + '</div>');

    // ---- tóm tắt ----
    if R.P.SecSummary then
    begin
      A('<div class="kpis">');
      A('<div class="kpi"><div class="v">' + FmtSize(R.TotalSize) + _('</div><div class="l">Tổng dung lượng</div></div>'));
      if R.P.ShowAlloc then
        A('<div class="kpi"><div class="v">' + FmtSize(R.TotalAlloc) + _('</div><div class="l">Chiếm trên đĩa</div></div>'));
      A('<div class="kpi"><div class="v">' + FmtInt(R.TotalFiles) + _('</div><div class="l">Số file</div></div>'));
      A('<div class="kpi"><div class="v">' + FmtInt(R.TotalDirs) + _('</div><div class="l">Thư mục</div></div>'));
      if R.DeniedCount > 0 then
        A('<div class="kpi"><div class="v dn">' + FmtInt(R.DeniedCount) + _('</div><div class="l">Thư mục không đọc được</div></div>'));
      A('</div>');
    end;

    // ---- phạm vi báo cáo (chỉ các nhóm dữ liệu) + dòng đối chiếu ----
    if R.ScopeOn then
    begin
      A(_('<section class="card"><h2>Phạm vi báo cáo</h2>') + '<p style="margin:0 0 6px">' +
        HtmlEsc(Format(_('Báo cáo chỉ gồm %d nhóm dữ liệu đã ánh xạ: %s, %s file (%s dữ liệu đã quét).'),
        [R.ScopeCount, FmtSize(R.TotalSize), FmtInt(R.TotalFiles), FmtPct(R.ScopePct, 0)])) + '</p>');
      if (R.OutSize > 0) or (R.OutFiles > 0) then
        A('<p style="margin:0 0 6px;color:#64748B">' + HtmlEsc(Format(_('Ngoài phạm vi báo cáo: %s, %s file – không phân tích trong báo cáo này.'),
          [FmtSize(R.OutSize), FmtInt(R.OutFiles)])) + '</p>');
      if not hd.HideTech then
      begin
        A('<div class="tw"><table><thead><tr>' + Th(_('Nhóm dữ liệu')) + Th(_('Thư mục')) + Th(_('Dung lượng'), True) + '</tr></thead><tbody>');
        for i := 0 to High(R.Units) do
          with R.Units[i] do
            if not IsRest then
              A('<tr><td class="u">' + HtmlEsc(UnitLabel(R.Units[i])) + '</td><td class="p">' +
                IfThen(Missing, '<span class="dn">' + HtmlEsc(Name) + _(' (không tìm thấy)') + '</span>', HtmlEsc('.' + PathDelim + Name)) +
                '</td><td class="n">' + IfThen(Missing, '–', FmtSize(Size)) + '</td></tr>');
        A('</tbody></table></div>');
      end;
      A('</section>');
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
        col := R.P.Style.Primary;
      A(_('<section class="card"><h2>Ổ đĩa ') + HtmlEsc(R.DriveRoot) + '</h2><div class="drv">' + Bar(used, col) +
        '<b>' + FmtPct(used, 0) + '</b></div><div class="meta" style="margin:8px 0 0">' +
        _('<span>Dung lượng ổ: <b>') + FmtSize(R.DriveTotal) + _('</b></span><span>Đã dùng: <b>') +
        FmtSize(R.DriveTotal - R.DriveFree) + _('</b></span><span>Còn trống: <b>') + FmtSize(R.DriveFree) +
        IfThen(R.ScopeOn, _('</b></span><span>Phạm vi báo cáo: <b>'), _('</b></span><span>Thư mục này: <b>')) +
        FmtPct(R.TotalAlloc * 100.0 / R.DriveTotal, 1) + _('</b> dung lượng ổ</span></div></section>'));
    end;

    // ---- nhận xét ----
    if R.P.SecAdvice and (R.Advice.Count > 0) then
    begin
      A(_('<section class="card"><h2>Nhận xét & khuyến nghị</h2><ul class="adv">'));
      for i := 0 to R.Advice.Count - 1 do
        if R.Advice.Objects[i] <> nil then
          A('<li class="w">' + HtmlEsc(R.Advice[i]) + '</li>')
        else
          A('<li>' + HtmlEsc(R.Advice[i]) + '</li>');
      A('</ul></section>');
    end;

    // ---- so sánh với lần quét trước ----
    if R.P.SecCompare and R.CmpHas then
    begin
      A(_('<section class="card"><h2>So sánh với lần quét trước</h2><div class="meta" style="margin:0 0 10px">') +
        _('<span>Lần trước: <b>') + FmtDate(R.CmpTime) + _('</b></span><span>Dung lượng: <b>') + FmtSize(R.CmpSize) + ' → ' +
        FmtSize(R.TotalSize) + '</b> (' + DeltaHtml(R.TotalSize - R.CmpSize) + PctChange(R.CmpSize, R.TotalSize) +
        ')</span>' + IfThen(R.CmpFiles >= 0, _('<span>Số file: <b>') + FmtInt(R.CmpFiles) + ' → ' + FmtInt(R.TotalFiles) + '</b></span>') +
        IfThen(R.CmpDirs >= 0, _('<span>Thư mục: <b>') + FmtInt(R.CmpDirs) + ' → ' + FmtInt(R.TotalDirs) + '</b></span>') + '</div>');
      if Length(R.CmpRows) > 0 then
      begin
        A('<div class="tw"><table><thead><tr>' + Th(_('Thư mục (tới cấp 3)')) + Th(_('Trước'), True) + Th(_('Nay'), True) +
          Th(_('Thay đổi'), True) + Th('', False) + '</tr></thead><tbody>');
        for i := 0 to High(R.CmpRows) do
          with R.CmpRows[i] do
          begin
            case Status of
              csNew: col := _('<span class="tag">mới</span>');
              csRemoved: col := _('<span class="tag dn">đã xoá</span>');
            else
              col := '';
            end;
            A('<tr><td class="p">' + HtmlEsc(Name) + '</td><td class="n">' + FmtSize(Before) + '</td><td class="n">' +
              FmtSize(After) + '</td><td class="n">' + DeltaHtml(After - Before) + '</td><td>' + col + '</td></tr>');
          end;
        A('</tbody></table></div>');
      end
      else
        A(_('<p style="margin:0;color:#64748B">Không có thư mục nào thay đổi đáng kể.</p>'));
      A('</section>');
    end;

    // ---- xu hướng dung lượng ----
    if R.P.SecTrend and R.Trend.Has then
    begin
      A(_('<section class="card"><h2>Xu hướng dung lượng</h2>') + '<p style="margin:0 0 8px">' + HtmlEsc(TrendSummary(R.Trend)) +
        IfThen(R.ScopeOn, ' ' + HtmlEsc(_('(toàn bộ thư mục đã quét, không chỉ phạm vi báo cáo)'))) + '</p>');
      s := TrendForecastText(R.Trend);
      if s <> '' then
        A('<p style="margin:0 0 10px"' + IfThen((R.Trend.DaysToFull >= 0) and (R.Trend.DaysToFull < TREND_WARN_DAYS),
          ' class="up"', '') + '>' + HtmlEsc(s) + '</p>');
      A(TrendSvg([R.Trend.Total], True));
      if Length(R.Trend.Units) > 0 then
      begin
        A(_('<h3 style="margin:14px 0 4px">Nhóm dữ liệu lớn nhất</h3>'));
        A(TrendSvg(R.Trend.Units, False));
        s := '';
        for i := 0 to High(R.Trend.Units) do
          s := s + '<span><i style="display:inline-block;width:10px;height:10px;border-radius:2px;background:' + ChartColor(i) +
            '"></i> ' + HtmlEsc(R.Trend.Units[i].Name) + '</span>';
        A('<div class="meta" style="margin:6px 0 10px">' + s + '</div>');
        A('<div class="tw"><table><thead><tr>' + Th(_('Nhóm dữ liệu')) + Th(_('Lần đầu'), True) + Th(_('Nay'), True) +
          Th(_('Thay đổi'), True) + Th(_('Tốc độ'), True) + '</tr></thead><tbody>');
        for i := 0 to High(R.Trend.Units) do
          with R.Trend.Units[i] do
            A('<tr><td>' + HtmlEsc(Name) + '</td><td class="n">' + FmtSize(First) + '</td><td class="n">' + FmtSize(Last) +
              '</td><td class="n">' + DeltaHtml(Last - First) + '</td><td class="n">' +
              IfThen(PerDay <> 0, TrendRateText(PerDay), '–') + '</td></tr>');
        A('</tbody></table></div>');
      end;
      A(_('<p style="margin:8px 0 0;color:#64748B;font-size:12px">Từ lịch sử quét lưu trên máy này (tối đa 180 ngày). Dự báo giả định dung lượng tiếp tục tăng như trước và chỉ thư mục này dùng thêm ổ đĩa.</p>'));
      A('</section>');
    end;

    // ---- dung lượng theo chủ sở hữu ----
    if R.P.SecOwners and (R.Owners.Has or R.OwnersPending) then
    begin
      A(_('<section class="card"><h2>Dung lượng theo chủ sở hữu</h2>'));
      if R.OwnersPending then
        A(_('<p style="margin:0;color:#64748B">Xem trước: phần này được tính khi xuất báo cáo (đọc chủ sở hữu từng file – có thể lâu với thư mục lớn).</p>'))
      else
      begin
        A('<p style="margin:0 0 10px;color:#64748B">' + HtmlEsc(Format(_('Đọc chủ sở hữu %s file trong %s'),
          [FmtInt(R.Owners.Checked), FmtDuration(R.Owners.ElapsedMs)]) +
          IfThen(R.Owners.Failed > 0, Format(_(' · %s file không đọc được'), [FmtInt(R.Owners.Failed)])) +
          IfThen(R.ScopeOn, ' · ' + _('toàn bộ thư mục đã quét, không chỉ phạm vi báo cáo'))) + '</p>');
        A('<div class="tw"><table><thead><tr>' + Th(_('Chủ sở hữu')) + Th(_('Số file'), True) + Th(_('Dung lượng'), True) +
          Th(_('% tổng'), True) + Th('', False) + '</tr></thead><tbody>');
        for i := 0 to High(R.Owners.Rows) do
          with R.Owners.Rows[i] do
          begin
            if R.Owners.TotalSize > 0 then
              used := Size * 100.0 / R.Owners.TotalSize
            else
              used := 0;
            A('<tr><td>' + HtmlEsc(Account) + '</td><td class="n">' + FmtInt(Files) + '</td><td class="n">' + FmtSize(Size) +
              '</td><td class="n">' + Bar(used, R.P.Style.Primary) + ' ' + FmtPct(used) + '</td><td>' +
              IfThen(Orphan, _('<span class="tag dn">tài khoản đã xoá</span>'), '') + '</td></tr>');
          end;
        A('</tbody></table></div>');
      end;
      A('</section>');
    end;

    // ---- danh mục SHA-256 ----
    if R.Manifest.Has then
    begin
      A(_('<section class="card"><h2>Danh mục SHA-256</h2>') + '<div class="meta" style="margin:0 0 8px">' +
        '<span>' + _('Số file: ') + '<b>' + FmtInt(R.Manifest.Count) + '</b></span><span>' + _('Dung lượng: ') + '<b>' +
        FmtSize(R.Manifest.Bytes) + '</b></span><span>' + _('Thời gian: ') + '<b>' + FmtDuration(R.Manifest.ElapsedMs) +
        '</b></span>' + IfThen(R.Manifest.Failed > 0, '<span class="up">' + Format(_('%s file không đọc được'),
        [FmtInt(R.Manifest.Failed)]) + '</span>') + '</div>');
      if R.Manifest.Partial then
        A(_('<p class="up" style="margin:0 0 8px">Đã dừng giữa chừng – danh mục chưa đủ mọi file.</p>'));
      A('<p style="margin:0 0 4px">' + _('Danh mục: ') + '<b>' + HtmlEsc(ExtractFileName(R.Manifest.CsvFile)) + '</b> · <b>' +
        HtmlEsc(ExtractFileName(R.Manifest.SumFile)) + '</b></p>');
      A('<p style="margin:0 0 4px">' + _('Mã niêm phong (SHA-256 của file .sha256): ') + '<code>' + R.Manifest.SumDigest + '</code></p>');
      A(_('<p style="margin:0;color:#64748B;font-size:12px">Kiểm tra lại sau này: tFolderAudit › Công cụ › So sánh thư mục › So với danh mục, hoặc lệnh sha256sum -c. Mã niêm phong khác đi nghĩa là file danh mục đã bị sửa.</p>'));
      A('</section>');
    end;

    // ---- theo nhóm dữ liệu (phòng ban…) ----
    if R.P.SecUnits and (Length(R.UnitGroups) > 0) then
      UnitsTable(R.UnitGroups, _('Theo khối (') + IntToStr(Length(R.UnitGroups)) + ')', True);
    if R.P.SecUnits and (Length(R.Units) > 0) then
      UnitsTable(R.Units, _('Theo nhóm dữ liệu (') + IntToStr(Length(R.Units)) + ')', False);

    // ---- phân tích nhiều chiều ----
    if R.P.SecCross then
    begin
      CrossTable(R.CrossCats);
      CrossTable(R.CrossAges);
    end;

    // ---- dung lượng × phân quyền ----
    if R.P.SecPerm then
      ComboSection;

    // ---- bản đồ dung lượng ----
    if R.P.SecTreemap and (Length(R.Tm) > 1) then
    begin
      A(_('<section class="card"><h2>Bản đồ dung lượng</h2>'));
      A('<p class="mu">' + _('Mỗi ô là một thư mục, diện tích tỉ lệ với dung lượng, ô lồng theo cấp (3 cấp). [N file] = file nằm trực tiếp trong thư mục; ô chấm = các mục quá nhỏ gộp lại. Rê chuột lên ô để xem đường dẫn.') + '</p>');
      A(TreemapSvg(R));
      A('</section>');
    end;

    // ---- cây thư mục ----
    if R.P.SecTree and (Length(R.Tree) > 0) then
    begin
      A(_('<section class="card"><h2>Cây thư mục (') + IntToStr(R.P.TreeDepth) + _(' cấp, từ ') +
        FormatFloat('0.##', R.P.TreeMinPct, NumFmt) + _('% tổng trở lên)</h2><div class="tw"><table><thead><tr>') + Th(_('Thư mục')) +
        Th(_('Dung lượng'), True));
      if R.P.ShowAlloc then
        A(Th(_('Trên đĩa'), True));
      A(Th(_('% tổng'), True) + '<th class="w"></th>' + Th(_('Số file'), True) + Th(_('Số thư mục'), True) + Th(_('Sửa gần nhất'), True) +
        '</tr></thead><tbody>');
      for i := 0 to High(R.Tree) do
        with R.Tree[i] do
        begin
          s := '<tr><td class="p"><span class="ind" style="width:' + IntToStr(Depth * 16) + 'px"></span>';
          if Depth > 0 then
            s := s + '└ ';
          if Denied then
            s := s + '<span class="dn">' + HtmlEsc(Name) + _(' (không đọc được)</span>')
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
      A(_('<section class="card"><h2>Theo nhóm & loại file</h2><div class="two">') + Donut(R.Cats, 10) +
        '<div class="tw"><table><thead><tr>' + Th(_('@cat|Nhóm')) + Th(_('Số file'), True) + Th(_('Dung lượng'), True) + Th(_('Tỷ trọng'), True) +
        '</tr></thead><tbody>');
      for i := 0 to Min(High(R.Cats), 9) do
        A('<tr><td><span class="dot" style="background:' + ChartColor(i) + '"></span>' + HtmlEsc(R.Cats[i].Caption) +
          '</td><td class="n">' + FmtInt(R.Cats[i].Count) + '</td><td class="n">' + FmtSize(R.Cats[i].Size) +
          '</td><td class="n">' + FmtPct(R.Cats[i].Pct) + '</td></tr>');
      A('</tbody></table></div></div>');
      A(_('<h2 style="margin-top:18px">Đuôi file chiếm nhiều nhất</h2><div class="tw"><table><thead><tr>') + Th(_('Đuôi')) + Th(_('@cat|Nhóm')) +
        Th(_('Số file'), True) + Th(_('Dung lượng'), True) + Th(_('Tỷ trọng'), True) + '<th class="w"></th></tr></thead><tbody>');
      for i := 0 to Min(High(R.Types), Max(1, R.P.TopTypes) - 1) do
        A('<tr><td>' + HtmlEsc(R.Types[i].Caption) + '</td><td>' + HtmlEsc(R.Types[i].Category) + '</td><td class="n">' +
          FmtInt(R.Types[i].Count) + '</td><td class="n">' + FmtSize(R.Types[i].Size) + '</td><td class="n">' +
          FmtPct(R.Types[i].Pct) + '</td><td class="w">' + Bar(R.Types[i].Pct, R.P.Style.Primary) + '</td></tr>');
      A('</tbody></table></div></section>');
    end;

    // ---- tuổi file ----
    if R.P.SecAge and (Length(R.Ages) > 0) then
    begin
      A(_('<section class="card"><h2>Theo tuổi file (lần sửa cuối)</h2><div class="tw"><table><thead><tr>') + Th(_('Khoảng thời gian')) +
        Th(_('Số file'), True) + Th(_('Dung lượng'), True) + Th(_('Tỷ trọng'), True) + '<th class="w"></th></tr></thead><tbody>');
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
        _(' thư mục chứa nhiều dữ liệu nhất (tính file nằm trực tiếp trong thư mục)</h2><div class="tw"><table><thead><tr>') + Th('#', True) +
        Th(_('Đường dẫn')) + Th(_('Dung lượng'), True) + Th(_('Số file'), True) + Th(_('Tỷ trọng'), True) + Th(_('Sửa gần nhất'), True) +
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
      A('<section class="card"><h2>' + IntToStr(Length(R.TopFiles)) + _(' file lớn nhất</h2><div class="tw"><table><thead><tr>') +
        Th('#', True) + Th(_('Tên file')) + Th(_('Thư mục')) + Th(_('Dung lượng'), True) + Th(_('Sửa lần cuối'), True) +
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
      A(_('<section class="card"><h2>Thư mục không đọc được (') + FmtInt(R.DeniedCount) + ')</h2><div class="tw"><table><thead><tr>' +
        Th(_('Đường dẫn')) + Th(_('Lý do')) + '</tr></thead><tbody>');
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
      A(_('<section class="card"><h2>Ghi chú</h2><p>') + StringReplace(HtmlEsc(R.P.Notes), LineEnding, '<br>', [rfReplaceAll]) +
        '</p></section>');

    if Toc <> '' then
      A(Toc);
    s := HeadFooterText(hd, R.RootPath, R.Info.ScanEnd);
    if ProClean(R.P.Clean) then
      A('<footer class="ft">' + IfThen(s <> '', HtmlEsc(s), _('Lập lúc ') + FmtDate(R.Generated) +
        IfThen(R.P.Author <> '', ' · ' + HtmlEsc(R.P.Author)) + IfThen(R.P.Org <> '', ' · ' + HtmlEsc(R.P.Org))) + '</footer>')
    else
      A('<footer class="ft">' + IfThen(s <> '', HtmlEsc(s) + '<br>') + _('Tạo bởi <b>') + AppName + ' ' + AppVersion + _('</b> lúc ') + FmtDate(R.Generated) +
        _(' · Nhà phát triển <a class="tin" href="') + DeveloperUrl + '"><b>tin</b><span>software</span></a><br>' +
        HtmlEsc(_(PrivacyNote)) + '</footer>');
    A('</div>');
    if Mode = 0 then
      A('</body></html>');
  end;
end;

procedure WriteHtmlReport(R: TReport; const FileName: string);
var
  h: TStringList;
begin
  h := TStringList.Create;
  try
    GenHtml(R, h, 0, '', '');
    h.WriteBOM := False;
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

procedure WriteHtmlReportBook(Main: TReport; const Parts: array of TReport; const FileName: string);
var
  h: TStringList;
  toc: string;
  i: Integer;
begin
  if Length(Parts) = 0 then
  begin
    WriteHtmlReport(Main, FileName);
    Exit;
  end;
  toc := _('<section class="card"><h2>Chi tiết từng nhóm dữ liệu</h2><p style="margin:0 0 8px;color:#64748B;font-size:13px">') +
    _('Mỗi nhóm dữ liệu có phần riêng ở các trang sau (khi in, mỗi phần bắt đầu ở trang mới).</p>') +
    '<div class="tw"><table><thead><tr><th class="n">#</th><th>' + _('Nhóm dữ liệu') + '</th><th class="n">' + _('Dung lượng') +
    '</th><th class="n">' + _('Số file') + '</th></tr></thead><tbody>';
  for i := 0 to High(Parts) do
    toc := toc + '<tr><td class="n">' + IntToStr(i + 1) + '</td><td><a href="#u' + IntToStr(i + 1) + '">' +
      HtmlEsc(Parts[i].PartTitle) + '</a></td><td class="n">' + FmtSize(Parts[i].TotalSize) + '</td><td class="n">' +
      FmtInt(Parts[i].TotalFiles) + '</td></tr>';
  toc := toc + '</tbody></table></div></section>';
  h := TStringList.Create;
  try
    GenHtml(Main, h, 1, 'tong-quan', toc);
    for i := 0 to High(Parts) do
      GenHtml(Parts[i], h, 2, 'u' + IntToStr(i + 1), '');
    h.Add('</body></html>');
    h.WriteBOM := False;
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

end.
