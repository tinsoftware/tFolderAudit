{ tFolderAudit – xuất ma trận phân quyền ra HTML.
  Bố cục là "trình cắm": mỗi bố cục là một thủ tục đăng ký trong PermLayouts. Hiện có:
    bang – bảng ma trận như mẫu Excel: hàng = người dùng, cột = thư mục, dải tiêu đề theo level (tô màu level),
           ô tô màu theo level nguồn của quyền, chữ đậm gạch chân = quyền đặt riêng tại thư mục đó.
  Bố cục mới (VD theo phòng ban, theo thư mục dạng danh sách) chỉ cần thêm thủ tục + dòng đăng ký. }
unit tfa_permhtml;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_perm;

type
  TPermLayoutProc = procedure(M: TPermMatrix; H: TStrings);
  TPermLayoutInfo = record
    Key, Name: string;
    Proc: TPermLayoutProc;
  end;

function PermLayoutCount: Integer;
function PermLayout(I: Integer): TPermLayoutInfo;
function FindPermLayout(const Key: string): Integer;
procedure WritePermHtml(M: TPermMatrix; const FileName: string);

implementation

uses
  Math, StrUtils, tfa_fmt, tfa_brand, tfa_html, tfa_acl, tfa_permrisk, tfa_permsnap, tfa_permcode, tfa_rephead, tfa_i18n, tfa_pro;

const
  PermCss =
    '.page{max-width:none}.pm{border-collapse:separate;border-spacing:0;font-size:12px;width:auto}' +
    '.pm th,.pm td{border-right:1px solid #CBD5E1;border-bottom:1px solid #CBD5E1;padding:3px 6px;text-transform:none;letter-spacing:0}' +
    '.pm thead th{color:#0F172A;font:600 11px/1.25 "Chakra Petch","Exo 2",sans-serif;text-align:center;vertical-align:bottom}' +
    '.pm thead th.lv{font-weight:700}.pm thead th.e{background:#F8FAFC}.pm thead th.inc{font:400 10px/1.25 "Exo 2",sans-serif;color:#64748B;vertical-align:top;max-width:120px}' +
    '.pm thead th.own{font:italic 600 11px/1.25 "Chakra Petch","Exo 2",sans-serif;vertical-align:bottom;text-align:left}.pm thead th.prot{box-shadow:inset 0 -3px 0 #0F172A}' +
    '.pm .fx{position:sticky;left:0;z-index:2;background:#fff}.pm thead .fx{z-index:3}' +
    '.pm td.c{text-align:center;font:400 12px "Chakra Petch","Exo 2",sans-serif;color:#475569;min-width:34px;white-space:nowrap}' +
    '.pm td.c b{font-weight:700;color:#0F172A;text-decoration:underline;text-underline-offset:2px}.pm td.c sup{font:400 9px "Exo 2",sans-serif;color:#334155}' +
    '.pm td.u{white-space:nowrap}.pm td.nt{font-size:11px;color:#64748B;max-width:220px}' +
    '.pm thead th .sz{display:block;font:400 10.5px/1.3 "Exo 2",sans-serif;color:#334155;white-space:nowrap}' +
    '.pm tr.imp td{background:#F8FAFC;font-style:italic}.pm tr.orp td.u{color:#DC2626}' +
    '.pm tr:hover td{outline:1px solid #94A3B8}' +
    '.pm td.chg{box-shadow:inset 0 0 0 2px #EAB308}.pm tr.new td.u{background:#FEF9C3}' +
    '.rk{display:inline-block;min-width:74px;text-align:center;border-radius:10px;padding:1px 8px;color:#fff;font:600 11px "Exo 2",sans-serif}' +
    '.chips{display:flex;flex-wrap:wrap;gap:8px;margin:0 0 10px}.chips span{border-radius:12px;padding:2px 10px;font-size:12px;background:#F1F5F9}' +
    '.adv2{color:#475569;font-size:12px}td.fd{word-break:normal;overflow-wrap:anywhere;min-width:110px}' +
    '.lg{display:flex;flex-wrap:wrap;gap:6px 16px;font-size:12px;align-items:center}.lg i{display:inline-block;width:22px;height:14px;border-radius:3px;vertical-align:middle;margin-right:6px;border:1px solid #94A3B8}' +
    '.code{font:700 12px "Chakra Petch",sans-serif;display:inline-block;min-width:30px;text-align:center;background:#F1F5F9;border-radius:4px;padding:0 4px;margin-right:4px}' +
    '@media print{@page{size:A3 landscape;margin:8mm}.pm{font-size:9px}.pm .fx{position:static}}';

var
  Layouts: array of TPermLayoutInfo;

procedure RegisterLayout(const Key, Name: string; Proc: TPermLayoutProc);
var
  n: Integer;
begin
  n := Length(Layouts);
  SetLength(Layouts, n + 1);
  Layouts[n].Key := Key;
  Layouts[n].Name := Name;
  Layouts[n].Proc := Proc;
end;

function PermLayoutCount: Integer;
begin
  Result := Length(Layouts);
end;

function PermLayout(I: Integer): TPermLayoutInfo;
begin
  Result := Layouts[I];
end;

function FindPermLayout(const Key: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Layouts) do
    if SameText(Layouts[i].Key, Key) then
      Exit(i);
  Result := -1;
end;

{ chú giải mã quyền: nhóm tự đặt (nếu bật – ghi rõ gồm mã icacls nào) + mã chuẩn icacls }
function HtmlCodeLegend(const Opt: TPermOptions): string;
var
  L: TStringArray;
  i, k: Integer;
  t: string;
begin
  Result := '';
  if PermUsesAlias(Opt) then
  begin
    Result := '<span style="flex-basis:100%;font-weight:600">' + HtmlEsc(_('Nhóm mã tự đặt (ánh xạ sang mã icacls):')) + '</span>';
    L := AliasLegend(Opt.CodeMap);
    for i := 0 to High(L) do
    begin
      k := Pos(' = ', L[i]);
      Result := Result + '<span><span class="code">' + HtmlEsc(Copy(L[i], 1, k - 1)) + '</span>' +
        HtmlEsc(Copy(L[i], k + 1, MaxInt)) + '</span>';
    end;
    Result := Result + '<span style="flex-basis:100%;font-weight:600">' + HtmlEsc(_('Mã chuẩn icacls (Windows):')) + '</span>';
  end;
  L := StdCodeLegend;
  for i := 0 to High(L) do
  begin
    k := Pos(' – ', L[i]);
    t := Copy(L[i], k + Length(' – '), MaxInt);
    Result := Result + '<span><span class="code">' + HtmlEsc(Copy(L[i], 1, k - 1)) + '</span>' + HtmlEsc(t) + '</span>';
  end;
end;

function LevelLabel(L: Integer): string;
begin
  if L = 0 then
    Result := _('Level 0 – kế thừa từ phía trên thư mục gốc')
  else if L = 1 then
    Result := _('Level 1 – thư mục gốc')
  else
    Result := 'Level ' + IntToStr(L);
end;

{ tổ tiên của thư mục Idx ở level L (-1 nếu thư mục nông hơn L) }
function AncestorAt(M: TPermMatrix; Idx, L: Integer): Integer;
begin
  Result := Idx;
  while (Result >= 0) and (M.Folders[Result].Level > L) do
    Result := M.Folders[Result].Parent;
  if (Result >= 0) and (M.Folders[Result].Level <> L) then
    Result := -1;
end;

function HasKids(M: TPermMatrix; F: Integer): Boolean;
begin
  Result := (F < High(M.Folders)) and (M.Folders[F + 1].Parent = F);
end;

procedure LayoutBang(M: TPermMatrix; H: TStrings);
var
  L, c, c2, span, a, r, i, FIXED: Integer;
  s, cls, st, tip: string;
  cell: TPermCell;
  cs: string;
  anyHidden, shName, shDept, shNote: Boolean;
begin
  shName := not PermHidesCol(M.Opt, 'name');
  shDept := not PermHidesCol(M.Opt, 'dept');
  shNote := not PermHidesCol(M.Opt, 'note');
  FIXED := 2 + Ord(shName) + Ord(shDept) + Ord(shNote);   // #, tài khoản, [họ tên], [phòng ban], [ghi chú]
  anyHidden := False;
  for c := 0 to High(M.Folders) do
    if M.Folders[c].HiddenCount > 0 then
      anyHidden := True;
  if PermOmits(M.Opt, 'includes') then   // tuỳ chọn xuất: bỏ dòng "Bao gồm"
    anyHidden := False;
  H.Add(_('<section class="card"><h2>Ma trận phân quyền</h2><div class="tw"><table class="pm"><thead>'));
  // dải tiêu đề theo level: mỗi thư mục trải ngang qua các cột con cháu
  for L := 1 to M.MaxLevel do
  begin
    s := '<tr>';
    if L = 1 then
      s := s + '<th class="fx" rowspan="' + IntToStr(M.MaxLevel + Ord(anyHidden)) + '" colspan="' + IntToStr(FIXED) +
        '" style="text-align:left;vertical-align:bottom">' +
        _('<div style="font-weight:400;color:#64748B">Cột = thư mục · hàng = tài khoản</div>Người dùng</th>');
    c := 0;
    while c <= High(M.Folders) do
    begin
      a := AncestorAt(M, c, L);
      if a < 0 then
      begin
        // thư mục nông hơn level này: ô của chính nó kéo dài xuống tới hết dải (cột = quyền tại chính thư mục đó)
        if L = M.Folders[c].Level + 1 then
          s := s + '<th class="lv own" rowspan="' + IntToStr(M.MaxLevel - M.Folders[c].Level) + '" style="background:' +
            M.LevelColor(M.Folders[c].Level) + '" title="' + HtmlEsc(M.Folders[c].Path) + _(' – quyền tại chính thư mục này') + '">' +
            IfThen(HasKids(M, c), '↳ ' + HtmlEsc(M.Folders[c].Name)) + '</th>';
        Inc(c);
        Continue;
      end;
      c2 := c + 1;
      while (c2 <= High(M.Folders)) and (AncestorAt(M, c2, L) = a) do
        Inc(c2);
      span := c2 - c;
      begin
        cls := 'lv';
        if M.Folders[a].Protected then
          cls := cls + ' prot';
        tip := M.Folders[a].Path;
        if M.Folders[a].Protected then
          tip := tip + _(' – tắt kế thừa');
        if M.Folders[a].Err <> 0 then
          tip := tip + _(' – không đọc được danh sách quyền');
        s := s + '<th class="' + cls + '"' + IfThen(span > 1, ' colspan="' + IntToStr(span) + '"') +
          ' style="background:' + M.LevelColor(L) + '" title="' + HtmlEsc(tip) + '">' + HtmlEsc(M.Folders[a].Name) +
          IfThen(M.Folders[a].Protected, _(' <span title="tắt kế thừa">⛔</span>')) +
          IfThen(M.Folders[a].Err <> 0, ' <span class="dn">!</span>') +
          IfThen(M.SizeText(a) <> '', '<span class="sz">' + M.SizeText(a) + '</span>') + '</th>';
      end;
      c := c2;
    end;
    H.Add(s + '</tr>');
  end;
  // dòng "Bao gồm": thư mục con không hiển thị (vượt độ sâu đã chọn)
  s := '<tr>';
  for c := 0 to High(M.Folders) do
    if M.Folders[c].HiddenCount > 0 then
      s := s + '<th class="inc" title="' + IntToStr(M.Folders[c].HiddenCount) + _(' thư mục con">Bao gồm: ') +
        HtmlEsc(M.Folders[c].HiddenKids) + '</th>'
    else
      s := s + '<th class="inc"></th>';
  if anyHidden then
    H.Add(s + '</tr>');
  H.Add('<tr><th class="fx">#</th><th>' + _('Tài khoản') + '</th>' + IfThen(shName, '<th>' + _('Họ tên') + '</th>') +
    IfThen(shDept, '<th>' + _('Phòng ban') + '</th>') + IfThen(shNote, '<th>' + _('Ghi chú') + '</th>') +
    DupeString('<th class="e"></th>', Length(M.Folders)) + '</tr></thead><tbody>');
  for r := 0 to High(M.Rows) do
  begin
    case M.Rows[r].Kind of
      rkImplicit: cls := ' class="imp"';
      rkOrphan: cls := ' class="orp"';
    else
      cls := IfThen(M.Rows[r].IsNew, ' class="new"', '');
    end;
    s := '<tr' + cls + '><td class="fx n">' + IntToStr(r + 1) + '</td><td class="u">' +
      HtmlEsc(IfThen(M.Rows[r].Info.Account <> '', M.Rows[r].Info.Account, M.Rows[r].Sid)) + '</td>' +
      IfThen(shName, '<td class="u">' + HtmlEsc(M.RowName(M.Rows[r])) + '</td>') +
      IfThen(shDept, '<td class="u">' + HtmlEsc(M.Rows[r].Info.Dept) + '</td>') +
      IfThen(shNote, '<td class="nt">' + HtmlEsc(M.Rows[r].Note) + '</td>');
    for c := 0 to High(M.Folders) do
    begin
      cell := M.Rows[r].Cells[c];
      if cell.Code = '' then
      begin
        s := s + '<td class="c"></td>';
        Continue;
      end;
      st := '';
      if cell.Level >= 0 then
        st := ' style="background:' + M.LevelColor(cell.Level) + '"';
      tip := M.Folders[c].Rel;
      if tip = '' then
        tip := M.Folders[c].Name;
      tip := tip + ': ' + cell.Detail;
      if cell.Level >= 0 then
        tip := tip + ' · ' + LevelLabel(cell.Level);
      if cell.Direct then
        tip := tip + _(' · quyền đặt riêng');
      if cell.Change = 1 then
        tip := tip + _(' · MỚI CẤP so với lần trước')
      else if cell.Change = 2 then
        tip := tip + _(' · lần trước: ') + PermShowCode(M.Opt, cell.OldCode);
      cs := PermShowCode(M.Opt, cell.Code);
      if cs <> cell.Code then
        tip := tip + ' · icacls ' + cell.Code;
      s := s + '<td class="c' + IfThen(cell.Change > 0, ' chg') + '"' + st + ' title="' + HtmlEsc(tip) + '">' +
        IfThen(cell.Direct, '<b>' + HtmlEsc(cs) + '</b>', HtmlEsc(cs)) +
        IfThen(cell.Notes <> '', '<sup>' + cell.Notes + '</sup>') + '</td>';
    end;
    H.Add(s + '</tr>');
  end;
  H.Add('</tbody></table></div></section>');

  // ---- chú thích nhóm ----
  s := '';
  for i := 0 to High(M.Groups) do
    if M.Groups[i].Note > 0 then
      s := s + '<li><b>(' + IntToStr(M.Groups[i].Note) + _(')</b> qua nhóm <b>') + HtmlEsc(M.Groups[i].Info.Account) +
        '</b>' + IfThen(M.Groups[i].Info.Display <> '', ' – ' + HtmlEsc(M.Groups[i].Info.Display)) + ' · ' +
        IntToStr(M.Groups[i].MemberCount) + _(' thành viên</li>');
  if (s <> '') and not PermOmits(M.Opt, 'groups') then
    H.Add(_('<section class="card"><h2>Chú thích nhóm</h2><p style="margin:0 0 8px;color:#64748B;font-size:13px">') +
      _('Số nhỏ trong ô = người dùng có quyền đó vì là thành viên nhóm (đã tự mở nhóm, kể cả nhóm lồng nhau).</p>') +
      '<ol style="list-style:none;padding:0;margin:0;columns:2 320px">' + s + '</ol></section>');
end;

procedure WritePermHtml(M: TPermMatrix; const FileName: string);
var
  h: TStringList;
  s: string;
  i, r, c, k, nStar: Integer;
  cell: TPermCell;
begin
  h := TStringList.Create;
  try
    h.Add('<!doctype html>');
    h.Add('<html lang="' + CurLang + '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">');
    if not ProClean(M.Opt.Head.Clean) then
      h.Add('<meta name="generator" content="' + AppName + ' ' + AppVersion + ' – ' + Developer + '">');
    h.Add('<title>' + HtmlEsc(HeadExpand(M.Opt.Head.Title, M.Root, M.StartTime)) + ' – ' + HtmlEsc(M.Root) + '</title>');
    h.Add('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>');
    h.Add('<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Exo+2:wght@400;600;700&display=swap" rel="stylesheet">');
    h.Add('<style>' + ReportCss + PermCss + '</style></head><body><div class="page">');
    if not ProClean(M.Opt.Head.Clean) then
      h.Add('<header class="hd">' + LogoSvg + '<div><div class="nm"><b>t</b><span>' + AppNameRest +
      '</span></div><div class="tg">' + _(AppTagline) + '</div></div></header>')
    else if M.Opt.Head.Org <> '' then
      h.Add('<header class="hd cl"><div class="org">' + HtmlEsc(M.Opt.Head.Org) + '</div></header>');
    h.Add(HeadHtmlTop(M.Opt.Head, M.Root, M.StartTime));
    s := '<div class="meta">' + HeadHtmlMeta(M.Opt.Head, M.Root, M.StartTime) +
      IfThen(M.Opt.Head.Org <> '', _('<span>Đơn vị: <b>') + HtmlEsc(M.Opt.Head.Org) + '</b></span>') +
      _('<span>Thư mục: <b>') + HtmlEsc(M.Root) + '</b></span>';
    if not M.Opt.Head.HideTech then
      s := s + _('<span>Máy: <b>') + HtmlEsc(M.Machine) +
      _('</b></span><span>Thời điểm: <b>') + FmtDate(M.StartTime) + _('</b></span><span>Thời gian đọc: <b>') +
      FmtDuration(M.ElapsedMs) + _('</b></span><span>Tài khoản chạy: <b>') + HtmlEsc(M.UserName) + '</b></span>' +
      '<span>Active Directory: <b>' + IfThen(not M.Opt.UseLdap, _('không tra'), IfThen(M.LdapUsed > 0,
      IntToStr(M.LdapUsed) + _(' truy vấn chỉ đọc'), _('không dùng'))) + '</b></span>';
    h.Add(s + _('<span>Độ sâu: <b>') + IntToStr(M.Opt.Depth) + _(' level</b>') + IfThen(M.Opt.DepthAt <> '', _(' (có nhánh riêng)')) +
      '</span>' + IfThen(ScopeNote(M.Opt) <> '', '<span><b>' + HtmlEsc(ScopeNote(M.Opt)) + '</b></span>') +
      IfThen(M.ShowsSize, _('<span>Dung lượng: <b>theo lần quét ') + FmtDate(M.SizeTime) + _('</b> (cả nhánh, ghi dưới tên thư mục)</span>')) +
      '</div>');

    nStar := 0;
    for r := 0 to High(M.Rows) do
      for c := 0 to High(M.Folders) do
        if Pos('*', M.Rows[r].Cells[c].Code) + Pos('✕', M.Rows[r].Cells[c].Code) > 0 then
          Inc(nStar);
    k := 0;
    for i := 0 to High(M.Folders) do
      if M.Folders[i].Protected then
        Inc(k);
    h.Add('<div class="kpis"><div class="kpi"><div class="v">' + FmtInt(Length(M.Folders)) +
      _('</div><div class="l">Thư mục</div></div><div class="kpi"><div class="v">') + FmtInt(Length(M.Rows)) +
      _('</div><div class="l">Tài khoản (hàng)</div></div><div class="kpi"><div class="v">') + FmtInt(k) +
      _('</div><div class="l">Thư mục tắt kế thừa</div></div><div class="kpi"><div class="v') + IfThen(nStar > 0, ' dn') + '">' +
      FmtInt(nStar) + _('</div><div class="l">Ô quyền đặc biệt / từ chối (*, ✕)</div></div>') +
      IfThen(M.ErrCount > 0, '<div class="kpi"><div class="v dn">' + FmtInt(M.ErrCount) +
      _('</div><div class="l">Không đọc được quyền</div></div>')) +
      '<div class="kpi"><div class="v' + IfThen(RiskCount(M, rlHigh) > 0, ' dn') + '">' + FmtInt(RiskCount(M, rlHigh)) +
      ' / ' + FmtInt(Length(M.Risks)) + _('</div><div class="l">Rủi ro cao / tổng phát hiện</div></div>') +
      IfThen(M.SizeText(0) <> '', '<div class="kpi"><div class="v">' + M.SizeText(0) +
      _('</div><div class="l">Dung lượng thư mục gốc</div></div>')) +
      IfThen(M.CmpHas, '<div class="kpi"><div class="v">' + FmtInt(Length(M.Changes)) +
      _('</div><div class="l">Thay đổi so với ') + FmtDate(M.CmpTime) + '</div></div>') + '</div>');

    // ---- chú giải ----
    if not PermOmits(M.Opt, 'legend') then
    begin
    s := _('<section class="card"><h2>Chú giải</h2><div class="lg">');
    for i := 0 to Min(M.MaxLevel, MAX_LEVEL_COLORS - 1) do
      s := s + '<span><i style="background:' + M.LevelColor(i) + '"></i>' + LevelLabel(i) + '</span>';
    s := s + '</div><div class="lg" style="margin-top:10px">' +
      HtmlCodeLegend(M.Opt) + '</div><div class="lg" style="margin-top:10px">' +
      _('<span><span class="code"><b style="text-decoration:underline">M</b></span>chữ đậm gạch chân = quyền đặt riêng tại thư mục</span>') +
      _('<span>⛔ tắt kế thừa (không nhận quyền từ thư mục cha)</span>') +
      IfThen(M.CmpHas, _('<span><span class="code" style="box-shadow:inset 0 0 0 2px #EAB308">M</span>mới cấp / đổi so với lần trước</span>') +
      _('<span><span class="code" style="background:#FEF9C3">tên</span>tài khoản mới</span>')) + '</div>' +
      _('<p style="margin:10px 0 0;color:#64748B;font-size:12px">Màu ô = level của thư mục nơi quyền được đặt (level nguồn). ') +
      _('Quyền hiệu lực = gộp quyền của tài khoản và các nhóm chứa nó, trừ quyền bị từ chối; nhóm chung (Everyone, ') +
      _('Authenticated Users, Users, Domain Users) để riêng ở các hàng đầu. Ẩn tài khoản quản trị / hệ thống') +
      IfThen(M.Opt.ShowAdmins, _(' – đang hiện'), '') + '.</p></section>';
    h.Add(s);
    end;

    k := FindPermLayout(M.Opt.Layout);
    if k < 0 then
      k := 0;
    Layouts[k].Proc(M, h);

    // ---- thay đổi so với lần kiểm tra trước ----
    if M.CmpHas and not PermOmits(M.Opt, 'changes') then
    begin
      h.Add(_('<section class="card"><h2>Thay đổi so với lần kiểm tra trước</h2><p class="adv2">Lần trước: <b>') +
        FmtDate(M.CmpTime) + '</b> · ' + HtmlEsc(ChangeSummary(M)) + '</p>');
      if Length(M.Changes) > 0 then
      begin
        h.Add(_('<div class="tw"><table><thead><tr><th>Thay đổi</th><th>Tài khoản</th><th>Họ tên</th><th>Thư mục</th>') +
          _('<th>Trước</th><th>Nay</th></tr></thead><tbody>'));
        for i := 0 to High(M.Changes) do
          h.Add('<tr><td>' + HtmlEsc(ChangeKindName(M.Changes[i].Kind)) + '</td><td>' + HtmlEsc(M.Changes[i].Account) +
            '</td><td>' + HtmlEsc(M.Changes[i].Name) + '</td><td class="fd">' + HtmlEsc(M.Changes[i].Folder) +
            '</td><td>' + IfThen(M.Changes[i].OldCode <> '', '<span class="code">' + HtmlEsc(PermShowCode(M.Opt, M.Changes[i].OldCode)) + '</span>') +
            '</td><td>' + IfThen(M.Changes[i].NewCode <> '', '<span class="code">' + HtmlEsc(PermShowCode(M.Opt, M.Changes[i].NewCode)) + '</span>') +
            '</td></tr>');
        h.Add('</tbody></table></div>');
      end;
      h.Add('</section>');
    end;

    // ---- ngoại lệ & rủi ro ----
    if not PermOmits(M.Opt, 'risks') then
    begin
    h.Add(_('<section class="card"><h2>Ngoại lệ &amp; rủi ro</h2>'));
    if Length(M.Risks) = 0 then
      h.Add(_('<p class="adv2">Không phát hiện ngoại lệ trong các thư mục đã kiểm tra (tới độ sâu ') + IntToStr(M.Opt.Depth) + _(' level).</p>'))
    else
    begin
      s := '<div class="chips">';
      for k := Ord(rlHigh) to Ord(rlInfo) do
        if RiskCount(M, TPermRiskLevel(k)) > 0 then
          s := s + '<span><b style="color:' + RiskLevelColor(TPermRiskLevel(k)) + '">' + RiskLevelName(TPermRiskLevel(k)) +
            '</b>: ' + IntToStr(RiskCount(M, TPermRiskLevel(k))) + '</span>';
      h.Add(s + _('</div><div class="tw"><table><thead><tr><th>Mức</th><th>Vấn đề</th><th>Thư mục</th><th>Tài khoản</th>') +
        _('<th>Chi tiết</th><th>Khuyến nghị</th></tr></thead><tbody>'));
      for i := 0 to High(M.Risks) do
        h.Add('<tr><td><span class="rk" style="background:' + RiskLevelColor(M.Risks[i].Level) + '">' +
          RiskLevelName(M.Risks[i].Level) + '</span></td><td><b>' + HtmlEsc(M.Risks[i].Title) + '</b></td><td class="fd">' +
          HtmlEsc(M.Risks[i].Folder) + '</td><td>' + HtmlEsc(M.Risks[i].Account) + '</td><td>' + HtmlEsc(M.Risks[i].Detail) +
          '</td><td class="adv2">' + HtmlEsc(M.Risks[i].Advice) + '</td></tr>');
      h.Add(_('</tbody></table></div><p class="adv2">Chỉ báo ở thư mục nơi quyền được đặt (không lặp ở thư mục con kế thừa); ') +
        _('phạm vi: các thư mục trong ma trận.</p>'));
    end;
    h.Add('</section>');
    end;

    // ---- chi tiết ô * ----
    if (nStar > 0) and not PermOmits(M.Opt, 'details') then
    begin
      h.Add(_('<section class="card"><h2>Chi tiết quyền đặc biệt / bị từ chối (*, ✕)</h2><div class="tw"><table><thead><tr>') +
        _('<th>Tài khoản</th><th>Họ tên</th><th>Thư mục</th><th>Mã</th><th>Chi tiết</th><th class="n">Level nguồn</th></tr></thead><tbody>'));
      for r := 0 to High(M.Rows) do
        for c := 0 to High(M.Folders) do
        begin
          cell := M.Rows[r].Cells[c];
          if Pos('*', cell.Code) + Pos('✕', cell.Code) = 0 then
            Continue;
          h.Add('<tr><td>' + HtmlEsc(M.Rows[r].Info.Account) + '</td><td>' + HtmlEsc(M.RowName(M.Rows[r])) +
            '</td><td class="p">' + HtmlEsc(M.Folders[c].Path) + '</td><td><span class="code">' + HtmlEsc(PermShowCode(M.Opt, cell.Code)) +
            '</span></td><td>' + HtmlEsc(cell.Detail) + '</td><td class="n">' +
            IfThen(cell.Level >= 0, IntToStr(cell.Level)) + '</td></tr>');
        end;
      h.Add('</tbody></table></div></section>');
    end;

    // ---- lỗi đọc quyền ----
    if M.ErrCount > 0 then
    begin
      h.Add(_('<section class="card"><h2>Không đọc được danh sách quyền</h2><ul class="adv">'));
      for i := 0 to High(M.Folders) do
        if M.Folders[i].Err <> 0 then
          h.Add('<li class="w">' + HtmlEsc(M.Folders[i].Path) + _(' – mã lỗi ') + IntToStr(M.Folders[i].Err) + '</li>');
      h.Add(_('</ul><p style="color:#64748B;font-size:12px">Chạy với quyền quản trị (Run as administrator) để đọc được nhiều hơn.</p></section>'));
    end;

    s := HeadFooterText(M.Opt.Head, M.Root, M.StartTime);
    if ProClean(M.Opt.Head.Clean) then
      h.Add('<footer class="ft">' + IfThen(s <> '', HtmlEsc(s), _('Lập lúc ') + FmtDate(Now) +
        IfThen(M.Opt.Head.Author <> '', ' · ' + HtmlEsc(M.Opt.Head.Author)) +
        IfThen(M.Opt.Head.Org <> '', ' · ' + HtmlEsc(M.Opt.Head.Org))) + '</footer>')
    else
      h.Add('<footer class="ft">' + IfThen(s <> '', HtmlEsc(s) + '<br>') + _('Tạo bởi <b>') + AppName + ' ' + AppVersion + _('</b> lúc ') + FmtDate(Now) +
        _(' – chỉ đọc, không thay đổi quyền · Nhà phát triển <a class="tin" href="') + DeveloperUrl +
        '"><b>tin</b><span>software</span></a><br>' + HtmlEsc(_(PrivacyNote)) + '</footer>');
    h.Add('</div></body></html>');
    h.WriteBOM := False;
    h.SaveToFile(FileName);
  finally
    h.Free;
  end;
end;

initialization
  RegisterLayout('bang', _('Bảng ma trận (như mẫu Excel)'), @LayoutBang);

end.
