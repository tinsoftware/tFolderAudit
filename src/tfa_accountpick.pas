{ tFolderAudit – ô chọn tài khoản / nhóm dùng chung (gõ tay hoặc chọn từ danh sách).
  Danh sách: tài khoản vừa dùng · tài khoản / nhóm đang có trong quyền của thư mục đang nhập · nhóm có sẵn (Everyone, Authenticated
  Users, Users, Administrators, Domain Users) · người dùng & nhóm cục bộ của máy (hoặc máy chủ trong \\máy\…) · Active Directory khi gõ
  từ 2 ký tự (tìm theo họ tên, tên đăng nhập – chạy nền). Mỗi dòng: tài khoản · họ tên / mô tả (người / nhóm); chọn xong ô chỉ còn
  tài khoản. Dùng: Phân quyền › Kiểm tra truy cập, Quyền tạm thời. }
unit tfa_accountpick;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, StdCtrls, ExtCtrls, Forms, tfa_profiles;

type
  TPathFunc = function: string of object;

  TAdThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Text: string;
    Res: TStringArray;
  end;

  TAccountPicker = class(TComponent)
  private
    FCb: TComboBox;
    FSettings: TAppSettings;
    FGetPath: TPathFunc;
    FTmr: TTimer;
    FThread, FOld: TAdThread;
    FLastAd: string;
    FFilling: Boolean;
    FPrevChange: TNotifyEvent;
    procedure DropDown(Sender: TObject);
    procedure Changed(Sender: TObject);
    procedure Selected(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure AdDone(Sender: TObject);
    procedure Strip(Data: PtrInt);
    procedure AddLine(L: TStrings; Seen: TStringList; const Line: string);
  public
    constructor CreatePicker(AOwner: TComponent; ACombo: TComboBox; ASettings: TAppSettings; AGetPath: TPathFunc);
    destructor Destroy; override;
    { tài khoản đang nhập (bỏ phần họ tên / mô tả) }
    function Account: string;
    { ghi vào danh sách "vừa dùng" }
    procedure Remember(const Acc: string);
  end;

{ tạo ô chọn tài khoản (TComboBox gõ được) }
function MakeAccountCombo(AOwner: TComponent; AParent: TWinControl; X, Y, W: Integer; const Hint: string): TComboBox;
{ "MIỀN\tên   ·   họ tên (người)" → "MIỀN\tên" }
function AccountOfLine(const S: string): string;

implementation

uses
  StrUtils, tfa_i18n, tfa_ui, tfa_acl;

const
  SEP = '   ·   ';

var
  LocalCache: TStringList = nil;   // máy chủ → danh sách (dòng TAB)
  AclCache: TStringList = nil;     // khoá = thư mục (chữ thường); Objects = lúc đọc – đọc ACL + tra SID chậm
  AclCacheV: TStringList = nil;    // cùng chỉ số: các dòng "có quyền ở thư mục này" (tách bằng #1) – không dùng Name=Value vì đường dẫn có thể chứa '='

function AccountOfLine(const S: string): string;
var
  i: Integer;
begin
  i := Pos(SEP, S);
  if i > 0 then
    Result := Trim(Copy(S, 1, i - 1))
  else
    Result := Trim(S);
end;

function MakeAccountCombo(AOwner: TComponent; AParent: TWinControl; X, Y, W: Integer; const Hint: string): TComboBox;
begin
  Result := TComboBox.Create(AOwner);
  Result.Parent := AParent;
  Result.Style := csDropDown;
  Result.AutoComplete := False;
  Result.DropDownCount := 18;
  Result.TextHint := Hint;
  Result.Hint := _('Gõ tài khoản (MIỀN\tên, tên@miền, tên nhóm) hoặc bấm ▾ để chọn: vừa dùng, đang có quyền ở thư mục, nhóm có sẵn, tài khoản của máy; gõ từ 2 chữ để tìm trong Active Directory');
  Result.ShowHint := True;
  Result.SetBounds(X, Y, W, S(28));
end;

procedure TAdThread.Execute;
begin
  try
    Res := LdapSearchAccounts(Text, 40);
  except
    Res := nil;
  end;
end;

constructor TAccountPicker.CreatePicker(AOwner: TComponent; ACombo: TComboBox; ASettings: TAppSettings; AGetPath: TPathFunc);
begin
  inherited Create(AOwner);
  FCb := ACombo;
  FSettings := ASettings;
  FGetPath := AGetPath;
  FCb.OnDropDown := @DropDown;
  FPrevChange := FCb.OnChange;
  FCb.OnChange := @Changed;
  FCb.OnSelect := @Selected;
  FTmr := TTimer.Create(Self);
  FTmr.Enabled := False;
  FTmr.Interval := 600;
  FTmr.OnTimer := @Tick;
end;

destructor TAccountPicker.Destroy;
begin
  Application.RemoveAsyncCalls(Self);   // Strip đang chờ trong hàng đợi
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
  FOld.Free;
  inherited Destroy;
end;

function TAccountPicker.Account: string;
begin
  Result := AccountOfLine(FCb.Text);
end;

procedure TAccountPicker.Remember(const Acc: string);
var
  l: TStringList;
  i: Integer;
begin
  if (Trim(Acc) = '') or (FSettings = nil) then
    Exit;
  l := TStringList.Create;
  try
    l.Delimiter := '|';
    l.StrictDelimiter := True;
    l.DelimitedText := FSettings.VStr('acct.recent', '');
    for i := l.Count - 1 downto 0 do
      if SameText(l[i], Acc) or (Trim(l[i]) = '') then
        l.Delete(i);
    l.Insert(0, Acc);
    while l.Count > 15 do
      l.Delete(l.Count - 1);
    FSettings.SetV('acct.recent', l.DelimitedText);
  finally
    l.Free;
  end;
end;

{ dòng TAB "tài khoản<TAB>họ tên<TAB>u|g<TAB>phòng ban" → dòng hiển thị }
procedure TAccountPicker.AddLine(L: TStrings; Seen: TStringList; const Line: string);
var
  f: TStringArray;
  acc, info: string;
begin
  f := (Line + #9#9#9).Split([#9]);
  acc := Trim(f[0]);
  if (acc = '') or (Seen.IndexOf(LowerCase(acc)) >= 0) then
    Exit;
  Seen.Add(LowerCase(acc));
  info := Trim(f[1]);
  if Trim(f[3]) <> '' then
    info := info + IfThen(info <> '', ' · ', '') + Trim(f[3]);
  if f[2] = 'g' then
    info := info + IfThen(info <> '', ' ', '') + '(' + _('nhóm') + ')'
  else if f[2] = 'u' then
    info := info + IfThen(info <> '', ' ', '') + '(' + _('người') + ')';
  L.Add(acc + IfThen(info <> '', SEP + info, ''));
end;

function ServerOf(const P: string): string;
var
  s: string;
begin
  Result := '';
  if Copy(P, 1, 2) = '\\' then
  begin
    s := Copy(P, 3, MaxInt);
    if Pos('\', s) > 0 then
      Result := Copy(s, 1, Pos('\', s) - 1)
    else
      Result := s;
  end;
end;

procedure TAccountPicker.DropDown(Sender: TObject);
var
  items, seen, rec: TStringList;
  p, srv, own, keep, x, dom: string;
  e: TAclEntryArray;
  prot: Boolean;
  err: LongWord;
  a: TAclEntry;
  inf: TPrincipalInfo;
  i: Integer;
begin
  keep := FCb.Text;
  items := TStringList.Create;
  seen := TStringList.Create;
  rec := TStringList.Create;
  Screen.Cursor := crHourGlass;
  try
    seen.Sorted := True;
    // vừa dùng
    rec.Delimiter := '|';
    rec.StrictDelimiter := True;
    if FSettings <> nil then
      rec.DelimitedText := FSettings.VStr('acct.recent', '');
    for x in rec do
      AddLine(items, seen, x + #9 + _('vừa dùng'));
    // đang có trong quyền của thư mục
    p := '';
    if Assigned(FGetPath) then
      p := Trim(FGetPath());
    srv := ServerOf(p);
    if p <> '' then
    begin
      // nhớ đệm theo thư mục 2 phút – mở danh sách lần sau không phải đọc ACL / tra SID lại
      if AclCache = nil then
      begin
        AclCache := TStringList.Create;
        AclCacheV := TStringList.Create;
      end;
      i := AclCache.IndexOf(LowerCase(p));
      if (i >= 0) and (GetTickCount64 - QWord(PtrUInt(AclCache.Objects[i])) > 120000) then
      begin
        AclCache.Delete(i);
        AclCacheV.Delete(i);
        i := -1;
      end;
      if i < 0 then
      begin
        rec.Clear;
        if DirectoryExists(p) and ReadAcl(p, e, own, prot, err) then
          for a in e do
          begin
            inf := ResolveSid(a.Sid, srv);
            if inf.Account <> '' then
              rec.Add(inf.Account + #9 + IfThen(inf.Display <> '', inf.Display + ' · ', '') + _('có quyền ở thư mục này') + #9 +
                IfThen(inf.Kind = pkUser, 'u', 'g') + #9 + inf.Dept);
          end;
        i := AclCache.AddObject(LowerCase(p), TObject(PtrUInt(GetTickCount64)));
        AclCacheV.Add(StringReplace(rec.Text, LineEnding, #1, [rfReplaceAll]));
      end;
      for x in AclCacheV[i].Split([#1]) do
        if x <> '' then
          AddLine(items, seen, x);
    end;
    // nhóm có sẵn
    {$IFDEF WINDOWS}
    dom := SysUtils.GetEnvironmentVariable('USERDOMAIN');
    if (dom <> '') and not SameText(dom, SysUtils.GetEnvironmentVariable('COMPUTERNAME')) then
    begin
      AddLine(items, seen, dom + '\Domain Users' + #9 + _('mọi người dùng của domain') + #9'g');
      AddLine(items, seen, dom + '\Domain Admins' + #9#9'g');
    end;
    AddLine(items, seen, 'Everyone' + #9 + _('mọi người') + #9'g');
    AddLine(items, seen, 'NT AUTHORITY\Authenticated Users' + #9 + _('mọi tài khoản đã đăng nhập') + #9'g');
    {$ENDIF}
    // tài khoản của máy / máy chủ (nhớ đệm theo máy)
    if LocalCache = nil then
      LocalCache := TStringList.Create;
    i := LocalCache.IndexOfName(LowerCase(srv) + '?');
    if i < 0 then
    begin
      rec.Clear;
      for x in LocalAccountList(srv) do
        rec.Add(x);
      LocalCache.Add(LowerCase(srv) + '?=' + StringReplace(rec.Text, LineEnding, #1, [rfReplaceAll]));
      i := LocalCache.Count - 1;
    end;
    for x in LocalCache.ValueFromIndex[i].Split([#1]) do
      if x <> '' then
        AddLine(items, seen, x);
    FFilling := True;
    try
      FCb.Items.Assign(items);
      FCb.Text := keep;
    finally
      FFilling := False;
    end;
  finally
    Screen.Cursor := crDefault;
    items.Free;
    seen.Free;
    rec.Free;
  end;
end;

procedure TAccountPicker.Changed(Sender: TObject);
begin
  if Assigned(FPrevChange) then
    FPrevChange(Sender);
  if FFilling then
    Exit;
  FTmr.Enabled := False;
  if (Length(Trim(FCb.Text)) >= 2) and (Pos(SEP, FCb.Text) = 0) then
    FTmr.Enabled := True;
end;

procedure TAccountPicker.Tick(Sender: TObject);
var
  t: string;
begin
  FTmr.Enabled := False;
  t := Trim(FCb.Text);
  if (FThread <> nil) or (t = FLastAd) or (Pos('\', t) > 0) or (Pos(SEP, t) > 0) then
    Exit;
  {$IFNDEF WINDOWS}
  Exit;
  {$ENDIF}
  FLastAd := t;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TAdThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Text := t;
  FThread.OnTerminate := @AdDone;
  FThread.Start;
end;

procedure TAccountPicker.AdDone(Sender: TObject);
var
  x, keep: string;
  seen: TStringList;
begin
  FOld := FThread;
  FThread := nil;
  if Length(FOld.Res) = 0 then
    Exit;
  keep := FCb.Text;
  seen := TStringList.Create;
  try
    seen.Sorted := True;
    FFilling := True;
    FCb.Items.BeginUpdate;
    try
      FCb.Items.Clear;
      for x in FOld.Res do
        AddLine(FCb.Items, seen, x);
    finally
      FCb.Items.EndUpdate;
      FCb.Text := keep;
      FCb.SelStart := Length(keep);
      FFilling := False;
    end;
    if FCb.Focused then
      FCb.DroppedDown := True;
  finally
    seen.Free;
  end;
end;

procedure TAccountPicker.Selected(Sender: TObject);
begin
  Application.QueueAsyncCall(@Strip, 0);
end;

procedure TAccountPicker.Strip(Data: PtrInt);
begin
  FFilling := True;
  try
    FCb.Text := AccountOfLine(FCb.Text);
    FCb.SelStart := Length(FCb.Text);
  finally
    FFilling := False;
  end;
end;

finalization
  LocalCache.Free;
  AclCache.Free;
  AclCacheV.Free;
end.
