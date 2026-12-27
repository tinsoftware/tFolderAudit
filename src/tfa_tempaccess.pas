{ tFolderAudit – Quyền tạm thời (Temporary access / time-bound access): cấp quyền thư mục kèm ngày hết hạn, tự thu hồi đúng hạn.
  • Cấp: tfa_permfix.PermGrant (thêm đúng một mục quyền, giữ chuỗi mục quyền để thu hồi đúng mục đó, nhật ký perm-fix-log.csv).
  • Lưu <cấu hình>/temp-access.json; lịch "Thu hồi quyền tạm thời" (jkTempAccess, mỗi giờ, tự tạo khi cấp lần đầu) chạy
    tfacli --temp-access-due: thu hồi mục hết hạn, gửi email nhắc trước 1 ngày (nếu đã cài email). Mở thẻ cũng tự thu hồi mục quá hạn.
  • PRO (pfTempAccess). Không LCL. }
unit tfa_tempaccess;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_permfix;

type
  TTempState = (tsActive, tsRevoked, tsFailed);

  TTempGrant = record
    Id: string;
    Path, Account: string;
    Level: TGrantLevel;
    Ace: string;              // mục quyền đã thêm (thu hồi đúng mục này)
    GrantedBy, Reason: string;
    Start, Expires, Done: TDateTime;
    State: TTempState;
    Reminded: Boolean;
    Note: string;
  end;
  TTempGrantArray = array of TTempGrant;

function TempFile: string;
function TempLoad: TTempGrantArray;
procedure TempSave(const A: TTempGrantArray);
{ cấp quyền tạm thời + lưu + đảm bảo có lịch tự thu hồi }
function TempGrant(const Path, Account: string; Level: TGrantLevel; Expires: TDateTime; const Reason: string;
  out G: TTempGrant; out Err: string): Boolean;
{ thu hồi ngay một mục (theo Id) }
function TempRevoke(const Id: string; out Err: string): Boolean;
{ gia hạn thêm N ngày }
function TempExtend(const Id: string; Days: Integer): Boolean;
{ thu hồi các mục đã hết hạn; Log nhận từng dòng; Soon = mục hết hạn trong 24 giờ chưa nhắc (được đánh dấu đã nhắc) }
function TempRevokeDue(Log: TStrings; out Soon: TTempGrantArray): Integer;
{ tạo lịch "Thu hồi quyền tạm thời" (mỗi giờ) nếu chưa có }
function TempEnsureJob(out Err: string): Boolean;
function TempStateName(S: TTempState): string;
function TempText(const A: TTempGrantArray; All: Boolean): string;
function TempJson(const A: TTempGrantArray): string;

implementation

uses
  StrUtils, DateUtils, Math, fpjson, jsonparser, tfa_i18n, tfa_profiles, tfa_jobs, tfa_fmt;

function TempFile: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'temp-access.json';
end;

function TempStateName(S: TTempState): string;
begin
  case S of
    tsActive: Result := _('Đang hiệu lực');
    tsRevoked: Result := _('Đã thu hồi');
  else
    Result := _('Thu hồi lỗi');
  end;
end;

function Iso(D: TDateTime): string;
begin
  if D = 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', D);
end;

function FromIso(const S: string): TDateTime;
begin
  Result := 0;
  if Length(S) >= 19 then
    TryEncodeDateTime(StrToIntDef(Copy(S, 1, 4), 0), StrToIntDef(Copy(S, 6, 2), 0), StrToIntDef(Copy(S, 9, 2), 0),
      StrToIntDef(Copy(S, 12, 2), 0), StrToIntDef(Copy(S, 15, 2), 0), StrToIntDef(Copy(S, 18, 2), 0), 0, Result);
end;

var
  TempBroken: Boolean = False;   // tệp hỏng → không ghi đè (tránh xoá mất các quyền đang chờ thu hồi)
  TempLockF: TFileStream = nil;

{ khoá tệp: giao diện và lịch mỗi giờ không đọc – sửa – ghi chồng lên nhau }
procedure Lock;
var
  i: Integer;
begin
  ForceDirectories(ExtractFileDir(TempFile));
  for i := 1 to 100 do
  try
    TempLockF := TFileStream.Create(TempFile + '.lock', fmCreate or fmShareExclusive);
    Exit;
  except
    Sleep(100);
  end;
  // không lấy được khoá sau 10 giây: dừng hẳn – sửa không khoá có thể ghi đè mất quyền vừa cấp (không bao giờ thu hồi)
  raise Exception.Create(_('Tệp quyền tạm thời đang bị tiến trình khác giữ – thử lại sau.'));
end;

procedure Unlock;
begin
  FreeAndNil(TempLockF);
end;

function TempLoad: TTempGrantArray;
var
  d: TJSONData;
  a: TJSONArray;
  o: TJSONObject;
  i: Integer;
  sl: TStringList;
  g: TTempGrant;
begin
  Result := nil;
  TempBroken := False;
  if not FileExists(TempFile) then
    Exit;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(TempFile);
    try
      d := GetJSON(sl.Text);
    except
      TempBroken := True;
      Exit;
    end;
  finally
    sl.Free;
  end;
  try
    if not (d is TJSONArray) then
      Exit;
    a := TJSONArray(d);
    for i := 0 to a.Count - 1 do
      if a.Items[i] is TJSONObject then
      begin
        o := TJSONObject(a.Items[i]);
        g := Default(TTempGrant);
        g.Id := o.Get('id', '');
        g.Path := o.Get('path', '');
        g.Account := o.Get('account', '');
        g.Level := TGrantLevel(Max(0, Min(2, o.Get('level', 0))));
        g.Ace := o.Get('ace', '');
        g.GrantedBy := o.Get('by', '');
        g.Reason := o.Get('reason', '');
        g.Start := FromIso(o.Get('start', ''));
        g.Expires := FromIso(o.Get('until', ''));
        g.Done := FromIso(o.Get('done', ''));
        g.State := TTempState(Max(0, Min(2, o.Get('state', 0))));
        g.Reminded := o.Get('reminded', False);
        g.Note := o.Get('note', '');
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := g;
      end;
  finally
    d.Free;
  end;
end;

procedure TempSave(const A: TTempGrantArray);
var
  arr: TJSONArray;
  o: TJSONObject;
  g: TTempGrant;
  sl: TStringList;
begin
  if TempBroken then
    Exit;   // không ghi đè tệp hỏng
  arr := TJSONArray.Create;
  try
    for g in A do
    begin
      o := TJSONObject.Create;
      o.Add('id', g.Id);
      o.Add('path', g.Path);
      o.Add('account', g.Account);
      o.Add('level', Ord(g.Level));
      o.Add('ace', g.Ace);
      o.Add('by', g.GrantedBy);
      o.Add('reason', g.Reason);
      o.Add('start', Iso(g.Start));
      o.Add('until', Iso(g.Expires));
      o.Add('done', Iso(g.Done));
      o.Add('state', Ord(g.State));
      o.Add('reminded', g.Reminded);
      o.Add('note', g.Note);
      arr.Add(o);
    end;
    ForceDirectories(ExtractFileDir(TempFile));
    sl := TStringList.Create;
    try
      sl.Text := arr.FormatJSON;
      // ghi tệp tạm rồi đổi tên (không để tệp dở dang khi mất điện / chạy chồng)
      sl.SaveToFile(TempFile + '.tmp');
      SysUtils.DeleteFile(TempFile + '.bak');
      if FileExists(TempFile) then
        SysUtils.RenameFile(TempFile, TempFile + '.bak');
      if SysUtils.RenameFile(TempFile + '.tmp', TempFile) then
        SysUtils.DeleteFile(TempFile + '.bak');
    finally
      sl.Free;
    end;
  finally
    arr.Free;
  end;
end;

function Me: string;
begin
  {$IFDEF WINDOWS}
  Result := SysUtils.GetEnvironmentVariable('USERDOMAIN') + '\' + SysUtils.GetEnvironmentVariable('USERNAME');
  {$ELSE}
  Result := SysUtils.GetEnvironmentVariable('USER');
  {$ENDIF}
end;

function TempEnsureJob(out Err: string): Boolean;
var
  jobs: TJobArray;
  j: TJobDef;
  i: Integer;
begin
  Err := '';
  jobs := LoadJobs;
  for i := 0 to High(jobs) do
    if jobs[i].Kind = jkTempAccess then
      Exit(True);
  j := NewJob(jkTempAccess);
  j.Name := _('Thu hồi quyền tạm thời');
  Result := RegisterJobTask(j, '', '', Err);
  if not Result then
    Exit;   // chưa đăng ký được lịch → không lưu (lần cấp sau thử lại & cảnh báo tiếp)
  SetLength(jobs, Length(jobs) + 1);
  jobs[High(jobs)] := j;
  SaveJobs(jobs);
end;

function RevokeOne(var G: TTempGrant; out Err: string): Boolean; forward;

function TempGrant(const Path, Account: string; Level: TGrantLevel; Expires: TDateTime; const Reason: string;
  out G: TTempGrant; out Err: string): Boolean;
var
  a: TTempGrantArray;
  e, e2: string;
  i: Integer;
begin
  G := Default(TTempGrant);
  Err := '';
  Result := False;
  if Expires <= Now then
  begin
    Err := _('Ngày hết hạn phải sau thời điểm hiện tại.');
    Exit;
  end;
  Lock;
  try
    a := TempLoad;
    if TempBroken then
    begin
      Err := Format(_('Tệp %s bị hỏng – sửa hoặc xoá tệp này rồi thử lại (tFolderAudit không ghi đè để khỏi mất các quyền đang chờ thu hồi).'), [TempFile]);
      Exit;
    end;
    // đã có quyền tạm thời đang hiệu lực cùng thư mục + tài khoản + mức → gia hạn thay vì thêm mục trùng
    for i := 0 to High(a) do
      if (a[i].State = tsActive) and SameText(NormDir(a[i].Path), NormDir(Path)) and SameText(a[i].Account, Account) and
        (a[i].Level = Level) then
      begin
        if Expires > a[i].Expires then
          a[i].Expires := Expires;
        a[i].Reminded := False;
        if Reason <> '' then
          a[i].Reason := Trim(a[i].Reason + ' · ' + Reason);
        TempSave(a);
        G := a[i];
        Err := Format(_('Đã có quyền tạm thời này – gia hạn đến %s.'), [FmtDate(G.Expires)]);
        Exit(True);
      end;
  finally
    Unlock;
  end;
  if not PermGrant(Path, Account, Level, G.Ace, Err) then
    Exit;
  G.Id := FormatDateTime('yymmddhhnnsszzz', Now);
  G.Path := Path;
  G.Account := Account;
  G.Level := Level;
  G.GrantedBy := Me;
  G.Reason := Reason;
  G.Start := Now;
  G.Expires := Expires;
  G.State := tsActive;
  if G.Ace = '' then
    G.Note := _('tài khoản đã có đúng quyền này từ trước – khi hết hạn không gỡ gì');
  try
    Lock;
  except
    on E: Exception do
    begin
      // không ghi được vào danh sách → gỡ ngay quyền vừa cấp (không để quyền "tạm thời" thành vĩnh viễn)
      if RevokeOne(G, e2) then
        Err := E.Message
      else
        Err := E.Message + ' – ' + _('CHƯA gỡ được quyền vừa cấp, hãy gỡ tay: ') + e2;
      Exit(False);
    end;
  end;
  try
    a := TempLoad;
    SetLength(a, Length(a) + 1);
    a[High(a)] := G;
    TempSave(a);
  finally
    Unlock;
  end;
  if not TempEnsureJob(e) and (e <> '') then
    Err := _('Đã cấp quyền, nhưng chưa tạo được lịch tự thu hồi: ') + e;
  Result := True;
end;

function RevokeOne(var G: TTempGrant; out Err: string): Boolean;
begin
  Err := '';
  if G.Ace = '' then
    Result := True
  else
    Result := PermRevoke(G.Path, G.Ace, Err);
  G.Done := Now;
  if Result then
  begin
    G.State := tsRevoked;
    if Err <> '' then
      G.Note := Err;
  end
  else
  begin
    G.State := tsFailed;
    G.Note := Err;
  end;
end;

function TempRevoke(const Id: string; out Err: string): Boolean;
var
  a: TTempGrantArray;
  i: Integer;
begin
  Lock;
  try
    Result := False;
    Err := _('Không thấy mục quyền tạm thời này');
    a := TempLoad;
    for i := 0 to High(a) do
      if (a[i].Id = Id) and (a[i].State <> tsRevoked) then
      begin
        Result := RevokeOne(a[i], Err);
        TempSave(a);
        Exit;
      end;
  finally
    Unlock;
  end;
end;

function TempExtend(const Id: string; Days: Integer): Boolean;
var
  a: TTempGrantArray;
  i: Integer;
begin
  Lock;
  try
    Result := False;
    a := TempLoad;
    for i := 0 to High(a) do
      if (a[i].Id = Id) and (a[i].State = tsActive) then
      begin
        a[i].Expires := Max(a[i].Expires, Now) + Days;
        a[i].Reminded := False;
        TempSave(a);
        Exit(True);
      end;
  finally
    Unlock;
  end;
end;

function TempRevokeDue(Log: TStrings; out Soon: TTempGrantArray): Integer;
var
  a: TTempGrantArray;
  i: Integer;
  e: string;
  changed: Boolean;
begin
  Lock;
  try
    Result := 0;
    Soon := nil;
    changed := False;
    a := TempLoad;
    for i := 0 to High(a) do
    begin
      if a[i].State <> tsActive then
        Continue;
      if a[i].Expires <= Now then
      begin
        if RevokeOne(a[i], e) then
        begin
          Inc(Result);
          if Log <> nil then
            Log.Add(Format(_('Đã thu hồi quyền %s của %s ở %s (hết hạn %s)'), [GrantLevelName(a[i].Level), a[i].Account,
              a[i].Path, FmtDate(a[i].Expires)]));
        end
        else if Log <> nil then
          Log.Add(Format(_('LỖI thu hồi quyền của %s ở %s: %s'), [a[i].Account, a[i].Path, e]));
        changed := True;
      end
      else if (a[i].Expires - Now <= 1) and not a[i].Reminded then
      begin
        a[i].Reminded := True;
        SetLength(Soon, Length(Soon) + 1);
        Soon[High(Soon)] := a[i];
        changed := True;
      end;
    end;
    if changed then
      TempSave(a);
  finally
    Unlock;
  end;
end;

function TempText(const A: TTempGrantArray; All: Boolean): string;
var
  sb: TStringList;
  g: TTempGrant;
begin
  sb := TStringList.Create;
  try
    for g in A do
      if All or (g.State = tsActive) then
        sb.Add(Format('%s  %s  %s  %s → %s  [%s]%s', [g.Id, g.Account, GrantLevelName(g.Level), g.Path, FmtDate(g.Expires),
          TempStateName(g.State), IfThen(g.Reason <> '', '  ' + g.Reason, '')]));
    if sb.Count = 0 then
      sb.Add(_('Không có quyền tạm thời nào đang hiệu lực.'));
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function TempJson(const A: TTempGrantArray): string;
var
  arr: TJSONArray;
  o: TJSONObject;
  g: TTempGrant;
begin
  arr := TJSONArray.Create;
  try
    for g in A do
    begin
      o := TJSONObject.Create;
      o.Add('id', g.Id);
      o.Add('path', g.Path);
      o.Add('account', g.Account);
      o.Add('access', GrantLevelName(g.Level));
      o.Add('from', Iso(g.Start));
      o.Add('until', Iso(g.Expires));
      o.Add('state', TempStateName(g.State));
      o.Add('granted_by', g.GrantedBy);
      o.Add('reason', g.Reason);
      arr.Add(o);
    end;
    Result := arr.FormatJSON([foSingleLineObject]);
  finally
    arr.Free;
  end;
end;

end.
