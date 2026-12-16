{ tFolderAudit – xuất ma trận phân quyền ra Excel (.xlsx) có màu, cùng bố cục "bảng" như báo cáo HTML.
  Sheet: Ma trận (dải tiêu đề theo level tô màu, ô tô màu level nguồn, đậm gạch chân = đặt riêng, số chú thích nhóm
  dạng chỉ số trên, cố định tiêu đề, bộ lọc, in A3 ngang vừa trang) · Chú giải · Chi tiết (*) · Dữ liệu (dạng dọc để pivot). }
unit tfa_permxlsx;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_perm;

procedure WritePermXlsx(M: TPermMatrix; const FileName: string);

implementation

uses
  Math, StrUtils, tfa_xlsx, tfa_fmt, tfa_brand, tfa_permrisk, tfa_permsnap, tfa_rephead, tfa_i18n, tfa_pro;

const
  FOLDER_W = 11;
  C_TEXT = '#0F172A';
  C_MUTED = '#64748B';
  C_HEAD = '#F1F5F9';
  C_EMPTY = '#F8FAFC';

function LevelLabel(L: Integer): string;
begin
  if L = 0 then
    Result := _('Level 0 – kế thừa từ phía trên thư mục gốc')
  else if L = 1 then
    Result := _('Level 1 – thư mục gốc')
  else
    Result := 'Level ' + IntToStr(L);
end;

function AncestorAt(M: TPermMatrix; Idx, L: Integer): Integer;
begin
  Result := Idx;
  while (Result >= 0) and (M.Folders[Result].Level > L) do
    Result := M.Folders[Result].Parent;
  if (Result >= 0) and (M.Folders[Result].Level <> L) then
    Result := -1;
end;

function KindName(K: TPermRowKind): string;
begin
  case K of
    rkImplicit: Result := _('nhóm chung');
    rkGroup: Result := _('nhóm');
    rkOrphan: Result := _('không xác định');
  else
    Result := _('người dùng');
  end;
end;

function NoteGroups(M: TPermMatrix; const Notes: string): string;
var
  g: Integer;
begin
  Result := '';
  for g := 0 to High(M.Groups) do
    if (M.Groups[g].Note > 0) and (Pos(',' + IntToStr(M.Groups[g].Note) + ',', ',' + Notes + ',') > 0) then
      Result := Result + IfThen(Result <> '', ', ') + M.Groups[g].Info.Account;
end;

function IsOdd(const Code: string): Boolean;
begin
  Result := Pos('*', Code) + Pos('✕', Code) > 0;
end;

procedure WritePermXlsx(M: TPermMatrix; const FileName: string);
var
  bk: TXlsxBook;
  sh: TXlsxSheet;
  st: TXlsxStyle;
  sTitle, sMeta, sHead, sHeadL, sCell, sCellL, sNum, sMuted, sEmpty, sInc, sNote, sBold, sWarn: Integer;
  sBand, sLevel, sCellLv, sCellChg: array[0..MAX_LEVEL_COLORS - 1] of Integer;
  sImp, sImpL, sOrp, sNew, sChgPlain, sWarnB, sWrapL, sWrapM: Integer;
  sRisk: array[TPermRiskLevel] of Integer;
  lg: TStringArray;
  lv: TPermRiskLevel;
  i, L, c, c2, a, r, row, top, hdr, last, lines, nStar, k: Integer;
  FIXED, cName, cDept, cNote: Integer;   // cột cố định: #, tài khoản, [họ tên], [phòng ban], [ghi chú] (-1 = bỏ)
  anyHidden: Boolean;
  s: string;
  hd: TReportHead;
  cell: TPermCell;
  maxLines: array of Integer;

  function Mk(const Fill: string; Bold: Boolean; const HAl: string; Border: Boolean; const VAl: string = 'center';
    Wrap: Boolean = False; const FColor: string = ''; Size: Integer = 0; Italic: Boolean = False): Integer;
  begin
    st := XStyle(Fill, Bold, HAl, Border);
    st.VAlign := VAl;
    st.Wrap := Wrap;
    st.FontColor := FColor;
    st.Size := Size;
    st.Italic := Italic;
    Result := bk.AddStyle(st);
  end;

begin
  bk := TXlsxBook.Create;
  try
    if not ProClean(M.Opt.Head.Clean) then
      bk.Creator := AppName + ' ' + AppVersion;
    hd := M.Opt.Head;
    bk.Title := HeadExpand(hd.Title, M.Root, M.StartTime);
    if hd.Author <> '' then
      bk.Creator := hd.Author;
    sTitle := Mk('', True, 'left', False, 'center', False, C_TEXT, 14);
    sMeta := Mk('', False, 'left', False, 'center', False, C_MUTED, 9);
    sHead := Mk(C_HEAD, True, 'center', True, 'center', True, C_TEXT);
    sHeadL := Mk(C_HEAD, True, 'left', True, 'bottom', True, C_TEXT);
    sCell := Mk('', False, 'center', True);
    sCellL := Mk('', False, 'left', True);
    sNum := Mk('', False, 'right', True, 'center', False, C_MUTED);
    sMuted := Mk('', False, 'left', False, 'top', True, C_MUTED, 9);
    sEmpty := Mk(C_EMPTY, False, 'center', True);
    sInc := Mk(C_EMPTY, False, 'left', True, 'top', True, C_MUTED, 8);
    sNote := Mk('', False, 'left', True, 'center', False, C_MUTED, 9);
    sBold := Mk('', True, 'left', False, 'center', False, C_TEXT, 11);
    sWarn := Mk('', False, 'left', True, 'center', True, '#DC2626');
    sImp := Mk(C_EMPTY, False, 'right', True, 'center', False, C_MUTED, 0, True);
    sImpL := Mk(C_EMPTY, False, 'left', True, 'center', False, '', 0, True);
    sOrp := Mk('', False, 'left', True, 'center', False, '#DC2626');
    sWarnB := Mk('', True, 'left', True, 'top', True, C_TEXT);
    sWrapL := Mk('', False, 'left', True, 'top', True);
    sWrapM := Mk('', False, 'left', True, 'top', True, C_MUTED, 9);
    sNew := Mk('#FEF9C3', False, 'left', True);
    st := XStyle('', False, 'center', True);
    st.VAlign := 'center';
    st.HiBorder := '#EAB308';
    sChgPlain := bk.AddStyle(st);
    for lv := Low(TPermRiskLevel) to High(TPermRiskLevel) do
      sRisk[lv] := Mk(RiskLevelColor(lv), True, 'center', True, 'center', False, '#FFFFFF');
    for i := 0 to MAX_LEVEL_COLORS - 1 do
    begin
      st := XStyle(M.Colors[i], False, 'center', True);
      st.VAlign := 'center';
      st.FontColor := '#334155';
      st.HiBorder := '#EAB308';
      sCellChg[i] := bk.AddStyle(st);
      sBand[i] := Mk(M.Colors[i], True, 'center', True, 'center', True, C_TEXT);
      sLevel[i] := Mk(M.Colors[i], False, 'left', True, 'center', False, C_TEXT);
      sCellLv[i] := Mk(M.Colors[i], False, 'center', True, 'center', False, '#334155');
    end;

    nStar := 0;
    for r := 0 to High(M.Rows) do
      for c := 0 to High(M.Folders) do
        if IsOdd(M.Rows[r].Cells[c].Code) then
          Inc(nStar);
    anyHidden := False;
    for c := 0 to High(M.Folders) do
      if M.Folders[c].HiddenCount > 0 then
        anyHidden := True;
    if PermOmits(M.Opt, 'includes') then   // tuỳ chọn xuất: bỏ dòng "Bao gồm"
      anyHidden := False;
    FIXED := 2;
    cName := -1;
    cDept := -1;
    cNote := -1;
    if not PermHidesCol(M.Opt, 'name') then
    begin
      cName := FIXED;
      Inc(FIXED);
    end;
    if not PermHidesCol(M.Opt, 'dept') then
    begin
      cDept := FIXED;
      Inc(FIXED);
    end;
    if not PermHidesCol(M.Opt, 'note') then
    begin
      cNote := FIXED;
      Inc(FIXED);
    end;
    last := FIXED + Length(M.Folders) - 1;

    // ================= Ma trận =================
    sh := bk.AddSheet(_('Ma trận'));
    s := HeadExpand(hd.Title, M.Root, M.StartTime);
    if Trim(hd.Subtitle) <> '' then
      s := s + ' – ' + HeadExpand(hd.Subtitle, M.Root, M.StartTime);
    if Trim(hd.Classif) <> '' then
      s := s + '   [' + Trim(hd.Classif) + ']';
    sh.Text(0, 0, s, sTitle);
    sh.RowHeight(0, 22);
    s := IfThen(Trim(hd.DocNo) <> '', _('Số: ') + HeadExpand(hd.DocNo, M.Root, M.StartTime) + '   ·   ') +
      _('Ngày báo cáo: ') + HeadDate(hd, M.Root, M.StartTime) +
      IfThen(Trim(hd.Recipient) <> '', _('   ·   Kính gửi: ') + HeadExpand(hd.Recipient, M.Root, M.StartTime)) +
      IfThen(hd.Org <> '', _('   ·   Đơn vị: ') + hd.Org) + IfThen(hd.Author <> '', _('   ·   Người lập: ') + hd.Author) +
      _('   ·   Thư mục: ') + M.Root;
    if not hd.HideTech then
      s := s + _('   ·   Máy: ') + M.Machine + _('   ·   Thời điểm: ') + FmtDate(M.StartTime) +
      _('   ·   Tài khoản chạy: ') + M.UserName + '   ·   Active Directory: ' +
      IfThen(not M.Opt.UseLdap, _('không tra'), IfThen(M.LdapUsed > 0, IntToStr(M.LdapUsed) + _(' truy vấn chỉ đọc'), _('không dùng')));
    sh.Text(1, 0, s + '   ·   ' + IntToStr(Length(M.Folders)) + _(' thư mục, ') + IntToStr(Length(M.Rows)) + _(' tài khoản') +
      IfThen(ScopeNote(M.Opt) <> '', '   ·   ' + ScopeNote(M.Opt)) +
      IfThen(M.ShowsSize, _('   ·   Dung lượng (cả nhánh, dưới tên thư mục): theo lần quét ') + FmtDate(M.SizeTime)), sMeta);
    // chú giải nhanh: màu level + mã
    sh.Text(2, 0, _('Màu ô = level nơi quyền được đặt · ') + PermCodeLegendLine(M.Opt) + _(' (chú giải: sheet Chú giải) · ') +
      _('chữ đậm gạch chân = quyền đặt riêng · số nhỏ = qua nhóm (sheet Chú giải) · ⛔ tắt kế thừa') +
      IfThen(M.CmpHas, _(' · viền vàng = mới cấp / đổi, tên tô vàng = tài khoản mới (so với ') + FmtDate(M.CmpTime) + ')'), sMeta);
    for i := 0 to Min(M.MaxLevel, MAX_LEVEL_COLORS - 1) do
      if FIXED + i <= Max(last, FIXED + 9) then
        sh.Text(3, FIXED + i, 'Level ' + IntToStr(i), sLevel[i]);
    sh.Text(3, FIXED - 1, _('Màu level:'), Mk('', False, 'right', False, 'center', False, C_MUTED, 9));

    top := 5;
    hdr := top + M.MaxLevel + Ord(anyHidden);   // hàng tiêu đề cột
    // khối cột cố định
    sh.Rich(top, 0, XlsxRun(_('Cột = thư mục · hàng = tài khoản'), False, False, False, 9, C_MUTED) + XlsxRun(_(#10'Người dùng'), True), sHeadL);
    for L := top to hdr - 1 do
      for c := 0 to FIXED - 1 do
        if (L <> top) or (c <> 0) then
          sh.Text(L, c, '', sHeadL);
    sh.Merge(top, 0, hdr - 1, FIXED - 1);

    SetLength(maxLines, M.MaxLevel + 1);
    for L := 1 to M.MaxLevel do
    begin
      maxLines[L] := 1;
      c := 0;
      while c <= High(M.Folders) do
      begin
        a := AncestorAt(M, c, L);
        row := top + L - 1;
        if a < 0 then
        begin
          // thư mục nông hơn level này: gộp ô dọc tới hết dải, cùng màu level của thư mục (cột = quyền tại chính nó)
          if L = M.Folders[c].Level + 1 then
          begin
            sh.Text(row, FIXED + c, IfThen((c < High(M.Folders)) and (M.Folders[c + 1].Parent = c), '↳ ' + M.Folders[c].Name),
              sBand[Min(M.Folders[c].Level, MAX_LEVEL_COLORS - 1)]);
            for k := row + 1 to top + M.MaxLevel - 1 do
              sh.Text(k, FIXED + c, '', sBand[Min(M.Folders[c].Level, MAX_LEVEL_COLORS - 1)]);
            if M.MaxLevel - M.Folders[c].Level > 1 then
              sh.Merge(row, FIXED + c, top + M.MaxLevel - 1, FIXED + c);
          end;
          Inc(c);
          Continue;
        end;
        c2 := c + 1;
        while (c2 <= High(M.Folders)) and (AncestorAt(M, c2, L) = a) do
          Inc(c2);
        begin
          s := M.Folders[a].Name;
          if M.Folders[a].Protected then
            s := s + ' ⛔';
          if M.Folders[a].Err <> 0 then
            s := s + ' (!)';
          if M.SizeText(a) <> '' then
            sh.Rich(row, FIXED + c, XlsxRun(s, True) + XlsxRun(#10 + M.SizeText(a), False, False, False, 9, '#334155'),
              sBand[Min(L, MAX_LEVEL_COLORS - 1)])
          else
            sh.Text(row, FIXED + c, s, sBand[Min(L, MAX_LEVEL_COLORS - 1)]);
          for k := c + 1 to c2 - 1 do
            sh.Text(row, FIXED + k, '', sBand[Min(L, MAX_LEVEL_COLORS - 1)]);
          sh.Merge(row, FIXED + c, row, FIXED + c2 - 1);
          lines := (Length(UTF8Decode(s)) div Max(1, (c2 - c) * (FOLDER_W - 1))) + 1;
          if M.SizeText(a) <> '' then
            Inc(lines);
          if lines > maxLines[L] then
            maxLines[L] := lines;
        end;
        c := c2;
      end;
      sh.RowHeight(top + L - 1, Min(15 * maxLines[L], 75));
    end;
    if anyHidden then
    begin
      row := top + M.MaxLevel;
      lines := 1;
      for c := 0 to High(M.Folders) do
        if M.Folders[c].HiddenCount > 0 then
        begin
          s := _('Bao gồm: ') + M.Folders[c].HiddenKids;
          sh.Text(row, FIXED + c, s, sInc);
          lines := Max(lines, Length(UTF8Decode(s)) div (FOLDER_W + 2) + 1);
        end
        else
          sh.Text(row, FIXED + c, '', sInc);
      sh.RowHeight(row, Min(11 * lines + 2, 90));
    end;
    sh.Text(hdr, 0, '#', sHead);
    sh.Text(hdr, 1, _('Tài khoản'), sHead);
    if cName >= 0 then
      sh.Text(hdr, cName, _('Họ tên'), sHead);
    if cDept >= 0 then
      sh.Text(hdr, cDept, _('Phòng ban'), sHead);
    if cNote >= 0 then
      sh.Text(hdr, cNote, _('Ghi chú'), sHead);
    for c := 0 to High(M.Folders) do
      sh.Text(hdr, FIXED + c, 'L' + IntToStr(M.Folders[c].Level), sHead);

    for r := 0 to High(M.Rows) do
    begin
      row := hdr + 1 + r;
      if M.Rows[r].Kind = rkImplicit then
      begin
        sh.Num(row, 0, r + 1, sImp);
        sh.Text(row, 1, M.Rows[r].Info.Account, sImpL);
        if cName >= 0 then
          sh.Text(row, cName, M.RowName(M.Rows[r]), sImpL);
        if cDept >= 0 then
          sh.Text(row, cDept, M.Rows[r].Info.Dept, sImpL);
        if cNote >= 0 then
          sh.Text(row, cNote, M.Rows[r].Note, sImpL);
      end
      else
      begin
        sh.Num(row, 0, r + 1, sNum);
        sh.Text(row, 1, IfThen(M.Rows[r].Info.Account <> '', M.Rows[r].Info.Account, M.Rows[r].Sid),
          IfThen(M.Rows[r].Kind = rkOrphan, sOrp, IfThen(M.Rows[r].IsNew, sNew, sCellL)));
        if cName >= 0 then
          sh.Text(row, cName, M.RowName(M.Rows[r]), IfThen(M.Rows[r].IsNew, sNew, sCellL));
        if cDept >= 0 then
          sh.Text(row, cDept, M.Rows[r].Info.Dept, IfThen(M.Rows[r].IsNew, sNew, sCellL));
        if cNote >= 0 then
          sh.Text(row, cNote, M.Rows[r].Note, sNote);
      end;
      for c := 0 to High(M.Folders) do
      begin
        cell := M.Rows[r].Cells[c];
        if cell.Code = '' then
        begin
          sh.Text(row, FIXED + c, '', IfThen(M.Rows[r].Kind = rkImplicit, sEmpty, sCell));
          Continue;
        end;
        if cell.Level >= 0 then
          k := IfThen(cell.Change > 0, sCellChg[Min(cell.Level, MAX_LEVEL_COLORS - 1)], sCellLv[Min(cell.Level, MAX_LEVEL_COLORS - 1)])
        else
          k := IfThen(cell.Change > 0, sChgPlain, sCell);
        if cell.Direct or (cell.Notes <> '') then
          sh.Rich(row, FIXED + c, XlsxRun(PermShowCode(M.Opt, cell.Code), cell.Direct, cell.Direct, False, 10, IfThen(cell.Direct, C_TEXT, '#334155')) +
            IfThen(cell.Notes <> '', XlsxRun(cell.Notes, False, False, True, 9, '#334155')), k)
        else
          sh.Text(row, FIXED + c, PermShowCode(M.Opt, cell.Code), k);
      end;
    end;
    sh.ColWidth(0, 5);
    sh.ColWidth(1, 22);
    if cName >= 0 then
      sh.ColWidth(cName, 24);
    if cDept >= 0 then
      sh.ColWidth(cDept, 18);
    if cNote >= 0 then
      sh.ColWidth(cNote, 22);
    for c := 0 to High(M.Folders) do
      sh.ColWidth(FIXED + c, FOLDER_W);
    sh.Freeze(hdr + 1, FIXED);
    if Length(M.Rows) > 0 then
      sh.AutoFilter(hdr, 0, hdr + Length(M.Rows), last);
    sh.PrintSetup(True, top, hdr);

    // ================= Chú giải =================
    if not (PermOmits(M.Opt, 'legend') and PermOmits(M.Opt, 'groups')) then
    begin
    sh := bk.AddSheet(_('Chú giải'));
    sh.ColWidth(0, 10);
    sh.ColWidth(1, 70);
    sh.ColWidth(2, 14);
    sh.Text(0, 0, _('Chú giải'), sTitle);
    sh.RowHeight(0, 22);
    row := 2;
    if not PermOmits(M.Opt, 'legend') then
    begin
    sh.Text(row, 0, _('Màu level'), sBold);
    Inc(row);
    for i := 0 to Min(M.MaxLevel, MAX_LEVEL_COLORS - 1) do
    begin
      sh.Text(row, 0, 'L' + IntToStr(i), sCellLv[i]);
      sh.Text(row, 1, LevelLabel(i), sCellL);
      Inc(row);
    end;
    sh.Text(row, 1, _('Màu ô = level của thư mục nơi quyền được đặt (level nguồn).'), sMuted);
    Inc(row, 2);
    sh.Text(row, 0, _('Mã quyền'), sBold);
    Inc(row);
    lg := PermCodeLegend(M.Opt);
    for i := 0 to High(lg) do
    begin
      k := Pos(' – ', lg[i]);
      if Pos(' = ', lg[i]) > 0 then
        k := Pos(' = ', lg[i]);
      if k = 0 then
        sh.Text(row, 1, lg[i], sBold)   // dòng tiêu đề "Mã chuẩn icacls"
      else
      begin
        sh.Text(row, 0, Copy(lg[i], 1, k - 1), sCell);
        if Pos(' = ', lg[i]) > 0 then
          sh.Text(row, 1, Trim(Copy(lg[i], k + 1, MaxInt)), sCellL)        // "= R + RX – ghi chú (nhóm tự đặt)"
        else
          sh.Text(row, 1, Copy(lg[i], k + Length(' – '), MaxInt), sCellL);
      end;
      Inc(row);
    end;
    sh.Rich(row, 0, XlsxRun('M', True, True), sCell);
    sh.Text(row, 1, _('chữ đậm gạch chân = quyền đặt riêng tại thư mục'), sCellL);
    Inc(row);
    sh.Text(row, 0, '⛔', sCell);
    sh.Text(row, 1, _('tắt kế thừa (không nhận quyền từ thư mục cha)'), sCellL);
    Inc(row);
    sh.Text(row, 1, _('Quyền hiệu lực = gộp quyền của tài khoản và các nhóm chứa nó, trừ quyền bị từ chối. Nhóm chung ') +
      _('(Everyone, Authenticated Users, Users, Domain Users) để riêng ở các hàng đầu. Ẩn tài khoản quản trị / hệ thống') +
      IfThen(M.Opt.ShowAdmins, _(' – đang hiện'), '') + '.', sMuted);
    sh.RowHeight(row, 40);
    Inc(row, 2);
    end;
    k := 0;
    for i := 0 to High(M.Groups) do
      if M.Groups[i].Note > 0 then
        Inc(k);
    if (k > 0) and not PermOmits(M.Opt, 'groups') then
    begin
      sh.Text(row, 0, _('Chú thích nhóm (số nhỏ trong ô)'), sBold);
      Inc(row);
      sh.Text(row, 0, _('Số'), sHead);
      sh.Text(row, 1, _('Nhóm'), sHead);
      sh.Text(row, 2, _('Thành viên'), sHead);
      Inc(row);
      for i := 0 to High(M.Groups) do
        if M.Groups[i].Note > 0 then
        begin
          sh.Num(row, 0, M.Groups[i].Note, sCell);
          sh.Text(row, 1, M.Groups[i].Info.Account + IfThen(M.Groups[i].Info.Display <> '', ' – ' + M.Groups[i].Info.Display), sCellL);
          sh.Num(row, 2, M.Groups[i].MemberCount, sNum);
          Inc(row);
        end;
    end;
    Inc(row);
    s := HeadFooterText(hd, M.Root, M.StartTime);
    if s <> '' then
    begin
      sh.Text(row, 0, s, sMeta);
      Inc(row);
    end;
    if hd.Clean then
    begin
      if s = '' then
        sh.Text(row, 0, _('Lập lúc ') + FmtDate(Now), sMeta);
    end
    else
      sh.Text(row, 0, _('Tạo bởi ') + AppName + ' ' + AppVersion + _(' lúc ') + FmtDate(Now) + _(' – chỉ đọc, không thay đổi quyền · ') +
        Developer, sMeta);
    end;

    // ================= Rủi ro =================
    if not PermOmits(M.Opt, 'risks') then
    begin
    sh := bk.AddSheet(_('Rủi ro'));
    sh.Text(0, 0, _('Ngoại lệ & rủi ro'), sTitle);
    sh.RowHeight(0, 22);
    s := '';
    for lv := Low(TPermRiskLevel) to High(TPermRiskLevel) do
      if RiskCount(M, lv) > 0 then
        s := s + IfThen(s <> '', ' · ') + RiskLevelName(lv) + ': ' + IntToStr(RiskCount(M, lv));
    sh.Text(1, 0, IfThen(s <> '', s, _('Không phát hiện ngoại lệ trong các thư mục đã kiểm tra')) +
      _('   (chỉ báo ở thư mục nơi quyền được đặt; phạm vi: các thư mục trong ma trận)'), sMeta);
    row := 3;
    sh.Text(row, 0, _('Mức'), sHead);
    sh.Text(row, 1, _('Vấn đề'), sHead);
    sh.Text(row, 2, _('Thư mục'), sHead);
    sh.Text(row, 3, _('Tài khoản'), sHead);
    sh.Text(row, 4, _('Chi tiết'), sHead);
    sh.Text(row, 5, _('Khuyến nghị'), sHead);
    k := row;
    for i := 0 to High(M.Risks) do
    begin
      Inc(row);
      sh.Text(row, 0, RiskLevelName(M.Risks[i].Level), sRisk[M.Risks[i].Level]);
      sh.Text(row, 1, M.Risks[i].Title, sWarnB);
      sh.Text(row, 2, M.Risks[i].Folder, sWrapL);
      sh.Text(row, 3, M.Risks[i].Account, sWrapL);
      sh.Text(row, 4, M.Risks[i].Detail, sWrapL);
      sh.Text(row, 5, M.Risks[i].Advice, sWrapM);
    end;
    if row > k then
    begin
      sh.AutoFilter(k, 0, row, 5);
      sh.Freeze(k + 1, 0);
    end;
    sh.ColWidth(0, 12);
    sh.ColWidth(1, 30);
    sh.ColWidth(2, 32);
    sh.ColWidth(3, 28);
    sh.ColWidth(4, 30);
    sh.ColWidth(5, 70);
    sh.PrintSetup(True, k, k);

    end;

    // ================= Thay đổi =================
    if M.CmpHas and not PermOmits(M.Opt, 'changes') then
    begin
      sh := bk.AddSheet(_('@tab|Thay đổi'));
      sh.Text(0, 0, _('Thay đổi so với lần kiểm tra trước'), sTitle);
      sh.RowHeight(0, 22);
      sh.Text(1, 0, _('Lần trước: ') + FmtDate(M.CmpTime) + '   ·   ' + ChangeSummary(M), sMeta);
      row := 3;
      sh.Text(row, 0, _('Thay đổi'), sHead);
      sh.Text(row, 1, _('Tài khoản'), sHead);
      sh.Text(row, 2, _('Họ tên'), sHead);
      sh.Text(row, 3, _('Thư mục'), sHead);
      sh.Text(row, 4, _('Trước'), sHead);
      sh.Text(row, 5, _('Nay'), sHead);
      k := row;
      for i := 0 to High(M.Changes) do
      begin
        Inc(row);
        sh.Text(row, 0, ChangeKindName(M.Changes[i].Kind), sCellL);
        sh.Text(row, 1, M.Changes[i].Account, sCellL);
        sh.Text(row, 2, M.Changes[i].Name, sCellL);
        sh.Text(row, 3, M.Changes[i].Folder, sCellL);
        sh.Text(row, 4, PermShowCode(M.Opt, M.Changes[i].OldCode), sCell);
        sh.Text(row, 5, PermShowCode(M.Opt, M.Changes[i].NewCode), IfThen(M.Changes[i].Kind in [pcGranted, pcChanged, pcNewAccount], sChgPlain, sCell));
      end;
      if row > k then
      begin
        sh.AutoFilter(k, 0, row, 5);
        sh.Freeze(k + 1, 0);
      end;
      sh.ColWidth(0, 26);
      sh.ColWidth(1, 24);
      sh.ColWidth(2, 26);
      sh.ColWidth(3, 40);
      sh.ColWidth(4, 10);
      sh.ColWidth(5, 12);
      sh.PrintSetup(True, k, k);
    end;

    // ================= Chi tiết (*) =================
    if ((nStar > 0) or (M.ErrCount > 0)) and not PermOmits(M.Opt, 'details') then
    begin
      sh := bk.AddSheet(_('Chi tiết'));
      sh.Text(0, 0, _('Chi tiết quyền đặc biệt (*) và bị từ chối (✕)'), sTitle);
      sh.RowHeight(0, 22);
      row := 2;
      sh.Text(row, 0, _('Tài khoản'), sHead);
      sh.Text(row, 1, _('Họ tên'), sHead);
      sh.Text(row, 2, _('Thư mục'), sHead);
      sh.Text(row, 3, _('Mã'), sHead);
      sh.Text(row, 4, _('Chi tiết'), sHead);
      sh.Text(row, 5, _('Level nguồn'), sHead);
      k := row;
      for r := 0 to High(M.Rows) do
        for c := 0 to High(M.Folders) do
        begin
          cell := M.Rows[r].Cells[c];
          if not IsOdd(cell.Code) then
            Continue;
          Inc(row);
          sh.Text(row, 0, M.Rows[r].Info.Account, sCellL);
          sh.Text(row, 1, M.RowName(M.Rows[r]), sCellL);
          sh.Text(row, 2, M.Folders[c].Path, sCellL);
          sh.Text(row, 3, PermShowCode(M.Opt, cell.Code), sCell);
          sh.Text(row, 4, IfThen(PermShowCode(M.Opt, cell.Code) <> cell.Code, 'icacls ' + cell.Code + ' · ') + cell.Detail, sCellL);
          if cell.Level >= 0 then
            sh.Num(row, 5, cell.Level, sCellLv[Min(cell.Level, MAX_LEVEL_COLORS - 1)])
          else
            sh.Text(row, 5, '', sCell);
        end;
      if row > k then
      begin
        sh.AutoFilter(k, 0, row, 5);
        sh.Freeze(k + 1, 0);
      end;
      if M.ErrCount > 0 then
      begin
        Inc(row, 2);
        sh.Text(row, 0, _('Không đọc được danh sách quyền – chạy với quyền quản trị để đọc được nhiều hơn'), sBold);
        for i := 0 to High(M.Folders) do
          if M.Folders[i].Err <> 0 then
          begin
            Inc(row);
            sh.Text(row, 2, M.Folders[i].Path, sWarn);
            sh.Text(row, 4, _('mã lỗi ') + IntToStr(M.Folders[i].Err), sWarn);
          end;
      end;
      sh.ColWidth(0, 22);
      sh.ColWidth(1, 24);
      sh.ColWidth(2, 50);
      sh.ColWidth(3, 7);
      sh.ColWidth(4, 60);
      sh.ColWidth(5, 12);
      sh.PrintSetup(True, 2, 2);
    end;

    // ================= Dữ liệu (dạng dọc) =================
    if not PermOmits(M.Opt, 'data') then
    begin
    sh := bk.AddSheet(_('Dữ liệu'));
    sh.Text(0, 0, _('Thư mục'), sHead);
    sh.Text(0, 1, 'Level', sHead);
    sh.Text(0, 2, _('Tài khoản'), sHead);
    sh.Text(0, 3, _('Họ tên'), sHead);
    sh.Text(0, 4, _('Phòng ban'), sHead);
    sh.Text(0, 5, _('Loại'), sHead);
    sh.Text(0, 6, _('Mã quyền'), sHead);
    sh.Text(0, 7, _('Chi tiết'), sHead);
    sh.Text(0, 8, _('Level nguồn'), sHead);
    sh.Text(0, 9, _('Đặt riêng'), sHead);
    sh.Text(0, 10, _('Qua nhóm'), sHead);
    sh.Text(0, 11, _('Ghi chú'), sHead);
    row := 0;
    for r := 0 to High(M.Rows) do
      for c := 0 to High(M.Folders) do
      begin
        cell := M.Rows[r].Cells[c];
        if cell.Code = '' then
          Continue;
        Inc(row);
        sh.Text(row, 0, M.Folders[c].Path, sCellL);
        sh.Num(row, 1, M.Folders[c].Level, sCell);
        sh.Text(row, 2, M.Rows[r].Info.Account, sCellL);
        sh.Text(row, 3, M.RowName(M.Rows[r]), sCellL);
        sh.Text(row, 4, M.Rows[r].Info.Dept, sCellL);
        sh.Text(row, 5, KindName(M.Rows[r].Kind), sCellL);
        if cell.Level >= 0 then
          sh.Text(row, 6, PermShowCode(M.Opt, cell.Code), sCellLv[Min(cell.Level, MAX_LEVEL_COLORS - 1)])
        else
          sh.Text(row, 6, PermShowCode(M.Opt, cell.Code), sCell);
        sh.Text(row, 7, IfThen(PermShowCode(M.Opt, cell.Code) <> cell.Code, 'icacls ' + cell.Code + ' · ') + cell.Detail, sCellL);
        if cell.Level >= 0 then
          sh.Num(row, 8, cell.Level, sCell)
        else
          sh.Text(row, 8, '', sCell);
        sh.Text(row, 9, IfThen(cell.Direct, _('có'), ''), sCell);
        sh.Text(row, 10, NoteGroups(M, cell.Notes), sCellL);
        sh.Text(row, 11, M.Rows[r].Note, sCellL);
      end;
    sh.ColWidth(0, 50);
    sh.ColWidth(1, 7);
    sh.ColWidth(2, 22);
    sh.ColWidth(3, 24);
    sh.ColWidth(4, 18);
    sh.ColWidth(5, 12);
    sh.ColWidth(6, 10);
    sh.ColWidth(7, 40);
    sh.ColWidth(8, 12);
    sh.ColWidth(9, 10);
    sh.ColWidth(10, 30);
    sh.ColWidth(11, 24);
    sh.Freeze(1, 0);
    sh.AutoFilter(0, 0, Max(row, 1), 11);
    sh.PrintSetup(True, 0, 0);
    end;

    bk.SaveToFile(FileName);
  finally
    bk.Free;
  end;
end;

end.
