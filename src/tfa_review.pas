{ tFolderAudit – Phân quyền › Rà soát quyền định kỳ (Access review / User access review – ISO/IEC 27001 A.5.18, A.8.2).
  Mỗi đợt rà soát: lấy danh sách tài khoản / nhóm có quyền ở thư mục từng NHÓM DỮ LIỆU → gửi người phụ trách nhóm (Cài đặt ›
  Người nhận báo cáo) bảng CSV để điền GIỮ / THU HỒI → nhập lại file → thu hồi hàng loạt (tự sao lưu quyền trước) → biên bản.
  Chỉ gỡ quyền GHI TRỰC TIẾP ở thư mục nhóm; quyền kế thừa từ thư mục cha ghi rõ để IT xử lý ở nơi cấp.
  Lưu: <cấu hình>/access-review/<mã đợt>.json. Tạo đợt / xem / CSV / biên bản miễn phí; gửi email, thu hồi hàng loạt, lịch = PRO. }
unit tfa_review;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_access;

type
  TReviewDecision = (rdNone, rdKeep, rdRevoke);

  TReviewTarget = record
    Title, Path: string;
  end;
  TReviewTargetArray = array of TReviewTarget;

  TReviewItem = record
    Id: Integer;
    Group, Path: string;
    Sid, Account, Display, Dept: string;
    IsGroup, Disabled, Orphan: Boolean;
    Level: TAccessLevel;
    Deny, Explicit: Boolean;
    Decision: TReviewDecision;
    DecidedBy, Note: string;
    DecidedAt: TDateTime;
    Applied: string;           // '' chưa · 'ok' đã thu hồi · 'skip: …' · 'err: …'
    AppliedAt: TDateTime;
  end;
  TReviewItemArray = array of TReviewItem;

  TReviewCampaign = record
    Id: string;
    Root: string;
    Created, Deadline: TDateTime;
    CreatedBy: string;
    Items: TReviewItemArray;
    Sent: string;              // nhật ký gửi thư (người nhận theo nhóm)
  end;

function ReviewDir: string;
{ nhóm dữ liệu: Spec dạng cấu hình hồ sơ (A\*;B;C – tương đối so với Root); rỗng = mọi thư mục con cấp 1 }
function ReviewTargetsFromSpec(const Root, Spec: string): TReviewTargetArray;
{ lập đợt rà soát: đọc quyền thư mục từng nhóm (bỏ tài khoản quản trị / hệ thống trừ khi Admins) }
function ReviewBuild(const Root: string; const T: TReviewTargetArray; Days: Integer; Admins: Boolean;
  out C: TReviewCampaign; out Err: string): Boolean;
function ReviewSave(const C: TReviewCampaign; out Err: string): Boolean;
function ReviewLoad(const Id: string; out C: TReviewCampaign; out Err: string): Boolean;
{ mã các đợt, mới nhất trước }
function ReviewList: TStringArray;
function ReviewDecisionName(D: TReviewDecision): string;
function ReviewStats(const C: TReviewCampaign; out Keep, Revoke, Pending, Applied: Integer): Integer;
function ReviewGroups(const C: TReviewCampaign): TStringArray;
{ CSV cho người duyệt (Group '' = cả đợt): cột Quyết định điền GIỮ / THU HỒI }
procedure ReviewWriteCsv(const C: TReviewCampaign; const AGroup, FileName: string);
{ nhập lại CSV đã điền → cập nhật quyết định; Count = số dòng có quyết định }
function ReviewImportCsv(var C: TReviewCampaign; const FileName, Who: string; out Count: Integer; out Err: string): Boolean;
{ thu hồi các mục THU HỒI chưa làm (sao lưu quyền từng thư mục trước); Log nhận từng dòng }
function ReviewApply(var C: TReviewCampaign; Log: TStrings; out Ok, Fail: Integer): Boolean;
{ biên bản rà soát quyền (HTML in / lưu PDF) }
procedure ReviewWriteMinutes(const C: TReviewCampaign; const FileName: string);
{ gửi mỗi nhóm dữ liệu cho người nhận của nhóm (không có → người nhận chung) kèm CSV; Log từng dòng }
function ReviewSendMails(var C: TReviewCampaign; Log: TStrings; out Err: string): Integer;
{ đợt gần nhất cũ hơn Months tháng (hoặc chưa có đợt nào) }
function ReviewDue(Months: Integer): Boolean;
function ReviewText(const C: TReviewCampaign): string;

implementation

uses
  StrUtils, DateUtils, Math, fpjson, jsonparser, tfa_i18n, tfa_profiles, tfa_fmt, tfa_acl, tfa_sys, tfa_permfix,
  tfa_mail, tfa_alerts, tfa_brand;

function ReviewDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'access-review' + PathDelim;
end;

function JoinP(const A, B: string): string;
begin
  Result := IncludeTrailingPathDelimiter(A) + B;
end;

function ReviewTargetsFromSpec(const Root, Spec: string): TReviewTargetArray;
var
  parts: TStringArray;
  p, base: string;
  sr: TSearchRec;

  procedure Add(const Title, Path: string);
  begin
    if not DirectoryExists(Path) then
      Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Title := Title;
    Result[High(Result)].Path := NormDir(Path);
  end;

  procedure AddChildren(const Rel: string);
  var
    dir: string;
  begin
    dir := IfThen(Rel = '', Root, JoinP(Root, Rel));
    if FindFirst(JoinP(dir, '*'), faDirectory, sr) = 0 then
    try
      repeat
        if ((sr.Attr and faDirectory) <> 0) and (sr.Name <> '.') and (sr.Name <> '..') and (sr.Name[1] <> '$') and
          (sr.Name[1] <> '#') and (sr.Name[1] <> '@') then
          Add(IfThen(Rel = '', sr.Name, Rel + PathDelim + sr.Name), JoinP(dir, sr.Name));
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Result := nil;
  if Trim(Spec) = '' then
  begin
    AddChildren('');
    Exit;
  end;
  parts := Spec.Split([';']);
  for p in parts do
  begin
    base := Trim(StringReplace(p, '/', PathDelim, [rfReplaceAll]));
    if base = '' then
      Continue;
    if (base = '*') then
      AddChildren('')
    else if AnsiEndsStr(PathDelim + '*', base) then
      AddChildren(Copy(base, 1, Length(base) - 2))
    else
      Add(base, JoinP(Root, base));
  end;
end;

function ReviewDecisionName(D: TReviewDecision): string;
begin
  case D of
    rdKeep: Result := _('GIỮ');
    rdRevoke: Result := _('THU HỒI');
  else
    Result := '';
  end;
end;

function DecisionFromText(const S: string; out D: TReviewDecision): Boolean;
var
  t: string;
begin
  t := UpperCase(Trim(StringReplace(S, ' ', '', [rfReplaceAll])));
  t := StringReplace(t, 'Ữ', 'U', [rfReplaceAll]);   {noi18n}
  Result := True;
  if (t = '') then
    D := rdNone
  else if (t = 'GIỮ') or (t = 'GIU') or (t = 'G') or (t = 'KEEP') or (t = 'K') or (t = 'OK') or (t = 'YES') or (t = 'CÓ') then   {noi18n}
    D := rdKeep
  else if (Pos('THU', t) = 1) or (t = 'REVOKE') or (t = 'R') or (t = 'X') or (t = 'NO') or (t = 'BỎ') or (t = 'BO') or   {noi18n}
    (t = 'REMOVE') then
    D := rdRevoke
  else
    Result := False;
end;

function ReviewBuild(const Root: string; const T: TReviewTargetArray; Days: Integer; Admins: Boolean;
  out C: TReviewCampaign; out Err: string): Boolean;
var
  i, j, k, n: Integer;
  e: TAclEntryArray;
  own, server: string;
  prot: Boolean;
  er: LongWord;
  sids: TStringList;
  info: TPrincipalInfo;
  lv: TAccessLevel;
begin
  Result := False;
  Err := '';
  C := Default(TReviewCampaign);
  C.Id := FormatDateTime('yyyymmdd-hhnnss', Now);
  C.Root := NormDir(Root);
  C.Created := Now;
  C.Deadline := IncDay(Now, Max(1, Days));
  C.CreatedBy := CurrentUserName;
  if Length(T) = 0 then
  begin
    Err := _('Không có thư mục nào để rà soát (chưa có nhóm dữ liệu / thư mục con).');
    Exit;
  end;
  server := ServerOfPath(Root);
  n := 0;
  sids := TStringList.Create;
  try
    for i := 0 to High(T) do
    begin
      if not ReadAcl(T[i].Path, e, own, prot, er) then
        Continue;
      sids.Clear;
      // gom theo SID: quyền cao nhất được phép, có Từ chối không, có quyền ghi trực tiếp không
      for j := 0 to High(e) do
      begin
        if (e[j].Sid = '') or (e[j].Sid = 'S-1-3-0') or (e[j].Sid = 'S-1-5-18') then
          Continue;   // CREATOR OWNER, SYSTEM
        if not Admins and IsAdminLikeSid(e[j].Sid) then
          Continue;
        k := sids.IndexOf(e[j].Sid);
        if k < 0 then
        begin
          SetLength(C.Items, n + 1);
          C.Items[n] := Default(TReviewItem);
          C.Items[n].Id := n + 1;
          C.Items[n].Group := T[i].Title;
          C.Items[n].Path := T[i].Path;
          C.Items[n].Sid := e[j].Sid;
          info := ResolveSid(e[j].Sid, server);
          C.Items[n].Account := IfThen(info.Account <> '', info.Account, IfThen(info.Name <> '', info.Name, e[j].Sid));
          if (Copy(e[j].Sid, 1, 4) = 'gid:') and (C.Items[n].Account <> e[j].Sid) then
            C.Items[n].Account := '@' + C.Items[n].Account;   // nhóm Linux (cùng tên với người dùng)
          C.Items[n].Display := info.Display;
          C.Items[n].Dept := info.Dept;
          C.Items[n].IsGroup := info.Kind in [pkGroup, pkWellKnown];
          C.Items[n].Disabled := info.Disabled;
          C.Items[n].Orphan := not info.Resolved and (Copy(e[j].Sid, 1, 4) = 'S-1-');
          sids.AddObject(e[j].Sid, TObject(PtrInt(n)));
          k := n;
          Inc(n);
        end
        else
          k := PtrInt(sids.Objects[k]);
        if e[j].Allow then
        begin
          lv := AccessLevelOf(e[j].Mask);
          if lv > C.Items[k].Level then
            C.Items[k].Level := lv;
        end
        else
          C.Items[k].Deny := True;
        if (e[j].Flags and $10) = 0 then   // INHERITED_ACE không bật = ghi trực tiếp
          C.Items[k].Explicit := True;
      end;
    end;
  finally
    sids.Free;
  end;
  // tài khoản đã vô hiệu hoá / không xác định: gợi ý sẵn THU HỒI (người duyệt vẫn đổi được)
  for i := 0 to High(C.Items) do
    if C.Items[i].Orphan or C.Items[i].Disabled then
    begin
      C.Items[i].Decision := rdRevoke;
      C.Items[i].Note := IfThen(C.Items[i].Orphan, _('tài khoản không xác định (SID mồ côi)'), _('tài khoản đã vô hiệu hoá'));
      C.Items[i].DecidedBy := 'tFolderAudit';
      C.Items[i].DecidedAt := Now;
    end;
  if Length(C.Items) = 0 then
  begin
    Err := _('Không đọc được quyền của thư mục nào (cần quyền đọc ACL).');
    Exit;
  end;
  Result := True;
end;

{ ---------- lưu / đọc ---------- }

function DtStr(D: TDateTime): string;
begin
  if D = 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', D);
end;

function StrDt(const S: string): TDateTime;
var
  y, m, d, h, n, sec: Integer;
begin
  Result := 0;
  if Length(S) < 19 then
    Exit;
  y := StrToIntDef(Copy(S, 1, 4), 0);
  m := StrToIntDef(Copy(S, 6, 2), 0);
  d := StrToIntDef(Copy(S, 9, 2), 0);
  h := StrToIntDef(Copy(S, 12, 2), 0);
  n := StrToIntDef(Copy(S, 15, 2), 0);
  sec := StrToIntDef(Copy(S, 18, 2), 0);
  if not TryEncodeDateTime(y, m, d, h, n, sec, 0, Result) then
    Result := 0;
end;

function ReviewSave(const C: TReviewCampaign; out Err: string): Boolean;
var
  o, it: TJSONObject;
  a: TJSONArray;
  i: Integer;
  fn, tmp: string;
  sl: TStringList;
begin
  Result := False;
  Err := '';
  o := TJSONObject.Create;
  try
    o.Add('id', C.Id);
    o.Add('root', C.Root);
    o.Add('created', DtStr(C.Created));
    o.Add('deadline', DtStr(C.Deadline));
    o.Add('by', C.CreatedBy);
    o.Add('sent', C.Sent);
    a := TJSONArray.Create;
    for i := 0 to High(C.Items) do
      with C.Items[i] do
      begin
        it := TJSONObject.Create;
        it.Add('id', Id);
        it.Add('group', Group);
        it.Add('path', Path);
        it.Add('sid', Sid);
        it.Add('account', Account);
        it.Add('display', Display);
        it.Add('dept', Dept);
        it.Add('isGroup', IsGroup);
        it.Add('disabled', Disabled);
        it.Add('orphan', Orphan);
        it.Add('level', Ord(Level));
        it.Add('deny', Deny);
        it.Add('explicit', Explicit);
        it.Add('decision', Ord(Decision));
        it.Add('decidedBy', DecidedBy);
        it.Add('decidedAt', DtStr(DecidedAt));
        it.Add('note', Note);
        it.Add('applied', Applied);
        it.Add('appliedAt', DtStr(AppliedAt));
        a.Add(it);
      end;
    o.Add('items', a);
    fn := ReviewDir + C.Id + '.json';
    tmp := fn + '.tmp';
    sl := TStringList.Create;
    try
      sl.Text := o.FormatJSON;
      try
        ForceDirectories(ReviewDir);
        sl.SaveToFile(tmp);
        if FileExists(fn) then
          SysUtils.DeleteFile(fn);
        Result := SysUtils.RenameFile(tmp, fn);
        if not Result then
          Err := _('Không ghi được ') + fn;
      except
        on E: Exception do
          Err := E.Message;
      end;
    finally
      sl.Free;
    end;
  finally
    o.Free;
  end;
end;

function ReviewLoad(const Id: string; out C: TReviewCampaign; out Err: string): Boolean;
var
  d: TJSONData;
  o, it: TJSONObject;
  a: TJSONArray;
  i: Integer;
  sl: TStringList;
  fn: string;
begin
  Result := False;
  Err := '';
  C := Default(TReviewCampaign);
  fn := ReviewDir + Id + '.json';
  if not FileExists(fn) then
  begin
    Err := _('Không có đợt rà soát ') + Id;
    Exit;
  end;
  sl := TStringList.Create;
  d := nil;
  try
    try
      sl.LoadFromFile(fn);
      d := GetJSON(sl.Text);
    except
      on E: Exception do
      begin
        Err := E.Message;
        Exit;
      end;
    end;
    if not (d is TJSONObject) then
    begin
      Err := _('File đợt rà soát hỏng: ') + fn;
      Exit;
    end;
    o := TJSONObject(d);
    C.Id := o.Get('id', Id);
    C.Root := o.Get('root', '');
    C.Created := StrDt(o.Get('created', ''));
    C.Deadline := StrDt(o.Get('deadline', ''));
    C.CreatedBy := o.Get('by', '');
    C.Sent := o.Get('sent', '');
    a := o.Get('items', TJSONArray(nil));
    if a <> nil then
    begin
      SetLength(C.Items, a.Count);
      for i := 0 to a.Count - 1 do
      begin
        C.Items[i] := Default(TReviewItem);
        if not (a[i] is TJSONObject) then
          Continue;
        it := TJSONObject(a[i]);
        with C.Items[i] do
        begin
          Id := it.Get('id', i + 1);
          Group := it.Get('group', '');
          Path := it.Get('path', '');
          Sid := it.Get('sid', '');
          Account := it.Get('account', '');
          Display := it.Get('display', '');
          Dept := it.Get('dept', '');
          IsGroup := it.Get('isGroup', False);
          Disabled := it.Get('disabled', False);
          Orphan := it.Get('orphan', False);
          Level := TAccessLevel(EnsureRange(it.Get('level', 0), Ord(Low(TAccessLevel)), Ord(High(TAccessLevel))));
          Deny := it.Get('deny', False);
          Explicit := it.Get('explicit', False);
          Decision := TReviewDecision(EnsureRange(it.Get('decision', 0), 0, 2));
          DecidedBy := it.Get('decidedBy', '');
          DecidedAt := StrDt(it.Get('decidedAt', ''));
          Note := it.Get('note', '');
          Applied := it.Get('applied', '');
          AppliedAt := StrDt(it.Get('appliedAt', ''));
        end;
      end;
    end;
    Result := True;
  finally
    d.Free;
    sl.Free;
  end;
end;

function ReviewList: TStringArray;
var
  sr: TSearchRec;
  l: TStringList;
  i: Integer;
begin
  Result := nil;
  l := TStringList.Create;
  try
    if FindFirst(ReviewDir + '*.json', faAnyFile, sr) = 0 then
    try
      repeat
        l.Add(ChangeFileExt(sr.Name, ''));
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
    l.Sort;
    SetLength(Result, l.Count);
    for i := 0 to l.Count - 1 do
      Result[i] := l[l.Count - 1 - i];
  finally
    l.Free;
  end;
end;

function ReviewStats(const C: TReviewCampaign; out Keep, Revoke, Pending, Applied: Integer): Integer;
var
  i: Integer;
begin
  Keep := 0;
  Revoke := 0;
  Pending := 0;
  Applied := 0;
  for i := 0 to High(C.Items) do
  begin
    case C.Items[i].Decision of
      rdKeep: Inc(Keep);
      rdRevoke: Inc(Revoke);
    else
      Inc(Pending);
    end;
    if C.Items[i].Applied = 'ok' then
      Inc(Applied);
  end;
  Result := Length(C.Items);
end;

function ReviewGroups(const C: TReviewCampaign): TStringArray;
var
  l: TStringList;
  i: Integer;
begin
  l := TStringList.Create;
  try
    for i := 0 to High(C.Items) do
      if l.IndexOf(C.Items[i].Group) < 0 then
        l.Add(C.Items[i].Group);
    SetLength(Result, l.Count);
    for i := 0 to l.Count - 1 do
      Result[i] := l[i];
  finally
    l.Free;
  end;
end;

function SourceText(const It: TReviewItem): string;
begin
  if It.Explicit then
    Result := _('cấp trực tiếp')
  else
    Result := _('kế thừa từ thư mục cha');
  if It.Deny then
    Result := Result + ' · ' + _('có Từ chối');
end;

function KindText(const It: TReviewItem): string;
begin
  if It.Orphan then
    Result := _('không xác định')
  else if It.IsGroup then
    Result := _('nhóm')
  else if It.Disabled then
    Result := _('người dùng (đã vô hiệu hoá)')
  else
    Result := _('người dùng');
end;

procedure ReviewWriteCsv(const C: TReviewCampaign; const AGroup, FileName: string);
var
  sl: TStringList;
  i: Integer;
  ln: string;

  function F(const S: string): string;
  begin
    Result := CsvField(S, ';');
  end;

begin
  sl := TStringList.Create;
  try
    sl.Add(#$EF#$BB#$BF + 'ID;' + F(_('Nhóm dữ liệu')) + ';' + F(_('Thư mục')) + ';' + F(_('Tài khoản')) + ';' +
      F(_('Họ tên')) + ';' + F(_('Loại')) + ';' + F(_('Quyền')) + ';' + F(_('Nguồn quyền')) + ';' +
      F(_('Quyết định (GIỮ / THU HỒI)')) + ';' + F(_('Ghi chú')));
    for i := 0 to High(C.Items) do
      with C.Items[i] do
      begin
        if (AGroup <> '') and (AGroup <> Group) then
          Continue;
        ln := IntToStr(Id) + ';' + F(C.Items[i].Group) + ';' + F(Path) + ';' + F(Account) + ';' + F(Display) + ';' +
          F(KindText(C.Items[i])) + ';' + F(AccessLevelName(Level)) + ';' + F(SourceText(C.Items[i])) + ';' +
          F(ReviewDecisionName(Decision)) + ';' + F(Note);
        sl.Add(ln);
      end;
    sl.SaveToFile(FileName);
  finally
    sl.Free;
  end;
end;

{ tách một dòng CSV (dấu ; hoặc , hoặc tab; ngoặc kép) }
function SplitCsv(const L: string; Sep: Char): TStringArray;
var
  i: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  cur := '';
  q := False;
  i := 1;
  while i <= Length(L) do
  begin
    if q then
    begin
      if L[i] = '"' then
      begin
        if (i < Length(L)) and (L[i + 1] = '"') then
        begin
          cur := cur + '"';
          Inc(i);
        end
        else
          q := False;
      end
      else
        cur := cur + L[i];
    end
    else if L[i] = '"' then
      q := True
    else if L[i] = Sep then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := cur;
      cur := '';
    end
    else
      cur := cur + L[i];
    Inc(i);
  end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := cur;
end;

function ReviewImportCsv(var C: TReviewCampaign; const FileName, Who: string; out Count: Integer; out Err: string): Boolean;
var
  sl: TStringList;
  i, k, id, cDec, cNote: Integer;
  f, hdr: TStringArray;
  sep: Char;
  d: TReviewDecision;
  h: string;
begin
  Result := False;
  Count := 0;
  Err := '';
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(FileName);
    except
      on E: Exception do
      begin
        Err := E.Message;
        Exit;
      end;
    end;
    if sl.Count < 2 then
    begin
      Err := _('File không có dòng nào.');
      Exit;
    end;
    h := sl[0];
    if Copy(h, 1, 3) = #$EF#$BB#$BF then
      h := Copy(h, 4, MaxInt);
    if Pos(';', h) > 0 then
      sep := ';'
    else if Pos(#9, h) > 0 then
      sep := #9
    else
      sep := ',';
    hdr := SplitCsv(h, sep);
    cDec := -1;
    cNote := -1;
    for i := 0 to High(hdr) do
    begin
      if (Pos('GIỮ', UpperCase(hdr[i])) > 0) or (Pos('Quyết định', hdr[i]) > 0) or (Pos('Decision', hdr[i]) > 0) or   {noi18n}
        (Pos('KEEP', UpperCase(hdr[i])) > 0) then
        cDec := i;
      if (hdr[i] = _('Ghi chú')) or SameText(hdr[i], 'Note') or SameText(hdr[i], 'Ghi chú') then   {noi18n}
        cNote := i;
    end;
    if cDec < 0 then
      cDec := 8;
    if cNote < 0 then
      cNote := 9;
    for i := 1 to sl.Count - 1 do
    begin
      if Trim(sl[i]) = '' then
        Continue;
      f := SplitCsv(sl[i], sep);
      if Length(f) <= cDec then
        Continue;
      id := StrToIntDef(Trim(f[0]), -1);
      if id < 0 then
        Continue;
      if not DecisionFromText(f[cDec], d) then
      begin
        if Err = '' then
          Err := Format(_('Dòng %d: không hiểu quyết định "%s" (dùng GIỮ hoặc THU HỒI)'), [i + 1, f[cDec]]);
        Continue;
      end;
      for k := 0 to High(C.Items) do
        if C.Items[k].Id = id then
        begin
          if (d <> rdNone) and (C.Items[k].Applied <> 'ok') then
          begin
            C.Items[k].Decision := d;
            C.Items[k].DecidedBy := Who;
            C.Items[k].DecidedAt := Now;
            Inc(Count);
          end;
          if (cNote < Length(f)) and (Trim(f[cNote]) <> '') then
            C.Items[k].Note := CsvUnFormula(Trim(f[cNote]));   // bỏ ' chống công thức do app thêm khi xuất
          Break;
        end;
    end;
    Result := True;
  finally
    sl.Free;
  end;
end;

function ReviewApply(var C: TReviewCampaign; Log: TStrings; out Ok, Fail: Integer): Boolean;
var
  i, n, k: Integer;
  bok: Boolean;
  backed: TStringList;
  bf, err: string;
  cnt: Integer;
begin
  Ok := 0;
  Fail := 0;
  backed := TStringList.Create;
  try
    for i := 0 to High(C.Items) do
      with C.Items[i] do
      begin
        if (Decision <> rdRevoke) or (Applied = 'ok') then
          Continue;
        if not Explicit then
        begin
          Applied := 'skip: ' + _('quyền kế thừa – thu hồi ở thư mục cha (nơi cấp quyền)');
          Log.Add(Account + ' @ ' + Path + ': ' + Copy(Applied, 7, MaxInt));
          Inc(Fail);
          Continue;
        end;
        // sao lưu quyền thư mục nhóm một lần trước khi gỡ (khôi phục ở Phân quyền › Sao lưu & sửa quyền)
        k := backed.IndexOf(Path);
        if k < 0 then
        begin
          // số thứ tự trong tên: hai thư mục cùng tên (\\fs\A\2024, \\fs\B\2024) không ghi đè bản sao lưu của nhau
          bf := PermBackupDir + 'review-' + C.Id + '-' + IntToStr(backed.Count + 1) + '-' +
            SafeFileName(ExtractFileName(ExcludeTrailingPathDelimiter(Path))) + '.tfaacl';
          ForceDirectories(PermBackupDir);
          bok := PermBackup(Path, bf, False, False, cnt, err);
          if bok then
            Log.Add(Format(_('Đã sao lưu quyền %s → %s'), [Path, bf]))
          else
            Log.Add(Format(_('Không sao lưu được quyền %s: %s'), [Path, err]));
          k := backed.AddObject(Path, TObject(PtrInt(Ord(bok))));
        end;
        // luôn sao lưu trước khi sửa: sao lưu lỗi thì chưa gỡ quyền
        if PtrInt(backed.Objects[k]) = 0 then
        begin
          Applied := 'err: ' + _('không sao lưu được quyền – chưa thu hồi');
          Log.Add(Account + ' @ ' + Path + ': ' + Copy(Applied, 6, MaxInt));
          Inc(Fail);
          Continue;
        end;
        if PermRevokeSid(Path, Sid, n, err) then
        begin
          Applied := 'ok';
          AppliedAt := Now;
          Inc(Ok);
          Log.Add(Format(_('Đã thu hồi %s ở %s (%d mục quyền)'), [Account, Path, n]));
        end
        else
        begin
          Applied := 'err: ' + err;
          Inc(Fail);
          Log.Add(Format(_('Không thu hồi được %s ở %s: %s'), [Account, Path, err]));
        end;
      end;
  finally
    backed.Free;
  end;
  Result := Fail = 0;
end;

function AppliedText(const It: TReviewItem): string;
begin
  if It.Applied = 'ok' then
    Result := _('đã thu hồi') + ' ' + FmtDate(It.AppliedAt)
  else if Copy(It.Applied, 1, 5) = 'skip:' then
    Result := Trim(Copy(It.Applied, 6, MaxInt))
  else if Copy(It.Applied, 1, 4) = 'err:' then
    Result := _('lỗi: ') + Trim(Copy(It.Applied, 5, MaxInt))
  else if It.Decision = rdRevoke then
    Result := _('chờ thu hồi')
  else
    Result := '';
end;

procedure ReviewWriteMinutes(const C: TReviewCampaign; const FileName: string);
var
  sl: TStringList;
  g: TStringArray;
  i, j, keep, rev, pend, appl: Integer;

  function H(const S: string): string;
  begin
    Result := tfa_fmt.HtmlEsc(S);
  end;

begin
  ReviewStats(C, keep, rev, pend, appl);
  g := ReviewGroups(C);
  sl := TStringList.Create;
  try
    sl.Add('<!DOCTYPE html><html lang="' + IfThen(CurLang = 'en', 'en', 'vi') + '"><head><meta charset="utf-8"><title>' +
      H(_('Biên bản rà soát quyền truy cập')) + '</title><style>' +
      'body{font-family:"Exo 2","Segoe UI",Arial,sans-serif;color:#1e293b;margin:28px;font-size:13px}' +
      'h1{font-family:"Chakra Petch","Segoe UI",sans-serif;font-size:22px;margin:0 0 4px}h2{font-size:15px;margin:22px 0 6px;color:#0f766e}' +
      'table{border-collapse:collapse;width:100%;margin-top:4px}th,td{border:1px solid #cbd5e1;padding:4px 6px;text-align:left;vertical-align:top}' +
      'th{background:#f1f5f9}.k{color:#15803d;font-weight:600}.r{color:#dc2626;font-weight:600}.m{color:#64748b}' +
      '.sum{display:flex;gap:18px;margin:10px 0}.sum div{border:1px solid #e2e8f0;border-radius:8px;padding:6px 12px}' +
      '.sig{display:flex;gap:60px;margin-top:36px}.sig div{width:240px;text-align:center}@media print{body{margin:10mm}}' +
      '</style></head><body>');
    sl.Add('<h1>' + H(_('BIÊN BẢN RÀ SOÁT QUYỀN TRUY CẬP')) + '</h1>');
    sl.Add('<div class="m">' + H(Format(_('Đợt %s · thư mục %s · lập %s bởi %s · hạn %s'), [C.Id, C.Root, FmtDate(C.Created),
      C.CreatedBy, FmtDateOnly(C.Deadline)])) + '</div>');
    sl.Add('<div class="sum"><div>' + H(_('Tổng')) + ': <b>' + IntToStr(Length(C.Items)) + '</b></div><div class="k">' +
      H(_('Giữ')) + ': ' + IntToStr(keep) + '</div><div class="r">' + H(_('Thu hồi')) + ': ' + IntToStr(rev) + ' (' +
      H(_('đã làm')) + ' ' + IntToStr(appl) + ')</div><div>' + H(_('Chưa quyết định')) + ': ' + IntToStr(pend) + '</div></div>');
    for i := 0 to High(g) do
    begin
      sl.Add('<h2>' + H(g[i]) + '</h2><table><tr><th>' + H(_('Tài khoản')) + '</th><th>' + H(_('Họ tên')) + '</th><th>' +
        H(_('Quyền')) + '</th><th>' + H(_('Nguồn quyền')) + '</th><th>' + H(_('Quyết định')) + '</th><th>' +
        H(_('Người quyết định')) + '</th><th>' + H(_('Thực hiện')) + '</th><th>' + H(_('Ghi chú')) + '</th></tr>');
      for j := 0 to High(C.Items) do
        with C.Items[j] do
          if Group = g[i] then
            sl.Add('<tr><td>' + H(Account) + '</td><td>' + H(Display) + '</td><td>' + H(AccessLevelName(Level)) + '</td><td>' +
              H(SourceText(C.Items[j])) + '</td><td class="' + IfThen(Decision = rdKeep, 'k', IfThen(Decision = rdRevoke, 'r', 'm')) +
              '">' + H(IfThen(Decision = rdNone, _('chưa'), ReviewDecisionName(Decision))) + '</td><td>' + H(DecidedBy +
              IfThen(DecidedAt > 0, ' · ' + FmtDate(DecidedAt))) + '</td><td>' + H(AppliedText(C.Items[j])) + '</td><td>' +
              H(Note) + '</td></tr>');
      sl.Add('</table>');
    end;
    sl.Add('<p class="m">' + H(_('Căn cứ: rà soát quyền truy cập định kỳ (ISO/IEC 27001:2022 A.5.18). Quyền bị thu hồi đã được sao lưu trước khi gỡ (Phân quyền › Sao lưu & sửa quyền).')) + '</p>');
    sl.Add('<div class="sig"><div>' + H(_('Người lập')) + '<br><br><br><br>' + H(C.CreatedBy) + '</div><div>' +
      H(_('Trưởng bộ phận / người phê duyệt')) + '</div></div>');
    sl.Add('<p class="m" style="margin-top:30px">' + H(AppName + ' ' + AppVersion) + '</p>');
    sl.Add('</body></html>');
    sl.SaveToFile(FileName);
  finally
    sl.Free;
  end;
end;

function ReviewSendMails(var C: TReviewCampaign; Log: TStrings; out Err: string): Integer;
var
  mc, m2: TMailCfg;
  g: TStringArray;
  ur: TStringList;
  i, j, n: Integer;
  rcpt, csv, body, html, e, gp: string;
begin
  Result := 0;
  Err := '';
  mc := LoadMailCfg;
  Err := MailCfgProblem(mc);
  if Err <> '' then
    Exit;
  g := ReviewGroups(C);
  ur := LoadUnitRecipients;
  try
    for i := 0 to High(g) do
    begin
      rcpt := UnitRecipientsOf(ur, g[i]);
      if rcpt = '' then
        rcpt := mc.ToList;
      csv := GetTempDir + 'RaSoatQuyen_' + SafeFileName(g[i]) + '_' + C.Id + '.csv';
      ReviewWriteCsv(C, g[i], csv);
      n := 0;
      html := '<table style="border-collapse:collapse" border="1" cellpadding="4"><tr><th>ID</th><th>' +
        tfa_fmt.HtmlEsc(_('Tài khoản')) + '</th><th>' + tfa_fmt.HtmlEsc(_('Họ tên')) + '</th><th>' +
        tfa_fmt.HtmlEsc(_('Quyền')) + '</th></tr>';
      for j := 0 to High(C.Items) do
        if C.Items[j].Group = g[i] then
        begin
          Inc(n);
          html := html + '<tr><td>' + IntToStr(C.Items[j].Id) + '</td><td>' + tfa_fmt.HtmlEsc(C.Items[j].Account) + '</td><td>' +
            tfa_fmt.HtmlEsc(C.Items[j].Display) + '</td><td>' + tfa_fmt.HtmlEsc(AccessLevelName(C.Items[j].Level)) + '</td></tr>';
        end;
      html := html + '</table>';
      gp := '';
      for j := 0 to High(C.Items) do
        if C.Items[j].Group = g[i] then
        begin
          gp := C.Items[j].Path;
          Break;
        end;
      body := Format(_('Kính gửi anh/chị phụ trách "%s",'), [g[i]]) + LineEnding + LineEnding +
        Format(_('Đây là danh sách %d tài khoản / nhóm đang có quyền vào thư mục %s.'), [n, gp]) + LineEnding + LineEnding +
        Format(_('Vui lòng mở file CSV đính kèm, điền cột "Quyết định" GIỮ hoặc THU HỒI cho từng dòng và gửi lại cho bộ phận IT trước ngày %s.'),
        [FmtDateOnly(C.Deadline)]);
      m2 := mc;
      m2.ToList := rcpt;
      if SendMail(m2, Format(_('[Rà soát quyền] %s – hạn %s'), [g[i], FmtDateOnly(C.Deadline)]), body,
        '<p>' + StringReplace(tfa_fmt.HtmlEsc(body), LineEnding, '<br>', [rfReplaceAll]) + '</p>' + html, [csv], e) then
      begin
        Inc(Result);
        Log.Add(Format(_('Đã gửi "%s" tới %s'), [g[i], rcpt]));
        C.Sent := C.Sent + FormatDateTime('yyyy-mm-dd hh:nn', Now) + ' ' + g[i] + ' → ' + rcpt + LineEnding;
      end
      else
        Log.Add(Format(_('Không gửi được "%s": %s'), [g[i], e]));
      SysUtils.DeleteFile(csv);
    end;
  finally
    ur.Free;
  end;
end;

function ReviewDue(Months: Integer): Boolean;
var
  l: TStringArray;
  c: TReviewCampaign;
  e: string;
begin
  l := ReviewList;
  if Length(l) = 0 then
    Exit(True);
  if not ReviewLoad(l[0], c, e) then
    Exit(True);
  Result := IncMonth(c.Created, Max(1, Months)) <= Now + 0.5;
end;

function ReviewText(const C: TReviewCampaign): string;
var
  i, keep, rev, pend, appl: Integer;
begin
  ReviewStats(C, keep, rev, pend, appl);
  Result := Format(_('Đợt rà soát %s · %s · %d mục: giữ %d, thu hồi %d (đã làm %d), chưa quyết định %d'),
    [C.Id, C.Root, Length(C.Items), keep, rev, appl, pend]) + LineEnding;
  for i := 0 to High(C.Items) do
    with C.Items[i] do
      Result := Result + Format('%4d  %-20s %-34s %-12s %-10s %s', [Id, Group, Account, AccessLevelName(Level),
        ReviewDecisionName(Decision), AppliedText(C.Items[i])]) + LineEnding;
end;

end.
