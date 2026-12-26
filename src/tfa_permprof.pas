{ tFolderAudit – hồ sơ phân quyền: mỗi hồ sơ ghi nhớ toàn bộ thiết lập thẻ Phân quyền
  (độ sâu, nhánh riêng, ánh xạ họ tên, ngoài phạm vi kiểm tra, màu level, thông tin báo cáo)
  và cách hiển thị (thứ tự tài khoản / thư mục, cột / mục đang ẩn, phần không xuất).
  Lưu ở perm_profiles.ini cạnh cài đặt (portable – cạnh exe), mỗi hồ sơ một mục [p:<tên>]. }
unit tfa_permprof;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, IniFiles, tfa_perm;

function PermProfileFile: string;
procedure PermProfileNames(L: TStrings);
function PermProfileExists(const Name: string): Boolean;
{ đọc hồ sơ vào Opt (giữ giá trị trong Opt cho khoá chưa có) }
function PermProfileLoad(const Name: string; var Opt: TPermOptions): Boolean;
procedure PermProfileSave(const Name: string; const Opt: TPermOptions);
procedure PermProfileDelete(const Name: string);
procedure PermProfileRename(const OldName, NewName: string);
function PermProfileActive: string;
procedure PermProfileSetActive(const Name: string);
{ bảo đảm có ít nhất một hồ sơ (lần đầu: tạo hồ sơ "Mặc định" từ thiết lập cũ) – trả về tên hồ sơ đang dùng }
function PermProfileEnsure(const FromSettings: TPermOptions): string;
{ tên hồ sơ hợp lệ: không rỗng, không chứa [ ] = }
function PermProfileNameOk(const Name: string): Boolean;

implementation

uses
  tfa_profiles, tfa_rephead, tfa_i18n, tfa_fmt;

const
  SEC_PREFIX = 'p:';
  SEC_APP = 'tFolderAudit';

function PermProfileFile: string;
begin
  Result := ConfigDir + 'perm_profiles.ini';
end;

function PermProfileNameOk(const Name: string): Boolean;
begin
  Result := (Trim(Name) <> '') and (Pos('[', Name) = 0) and (Pos(']', Name) = 0) and (Pos('=', Name) = 0);
end;

procedure PermProfileNames(L: TStrings);
var
  ini: TMemIniFile;
  secs: TStringList;
  i: Integer;
begin
  L.Clear;
  ini := TMemIniFile.Create(PermProfileFile);
  secs := TStringList.Create;
  try
    ini.ReadSections(secs);
    for i := 0 to secs.Count - 1 do
      if Copy(secs[i], 1, Length(SEC_PREFIX)) = SEC_PREFIX then
        L.Add(Copy(secs[i], Length(SEC_PREFIX) + 1, MaxInt));
  finally
    secs.Free;
    ini.Free;
  end;
end;

function PermProfileExists(const Name: string): Boolean;
var
  L: TStringList;
  i: Integer;
begin
  Result := False;
  L := TStringList.Create;
  try
    PermProfileNames(L);
    for i := 0 to L.Count - 1 do
      if SameText(L[i], Name) then
        Exit(True);
  finally
    L.Free;
  end;
end;

function PermProfileLoad(const Name: string; var Opt: TPermOptions): Boolean;
var
  ini: TMemIniFile;
  s: string;
begin
  ini := TMemIniFile.Create(PermProfileFile);
  try
    s := SEC_PREFIX + Name;
    Result := ini.SectionExists(s);
    if not Result then
      Exit;
    Opt.Depth := ini.ReadInteger(s, 'Depth', Opt.Depth);
    Opt.DepthAt := ini.ReadString(s, 'DepthAt', Opt.DepthAt);
    Opt.UserMap := ini.ReadString(s, 'UserMap', Opt.UserMap);
    Opt.Colors := ini.ReadString(s, 'Colors', Opt.Colors);
    Opt.SkipDirs := ini.ReadString(s, 'SkipDirs', Opt.SkipDirs);
    Opt.SkipUsers := ini.ReadString(s, 'SkipUsers', Opt.SkipUsers);
    Opt.UseLdap := ini.ReadBool(s, 'Ldap', Opt.UseLdap);
    Opt.ShowAdmins := ini.ReadBool(s, 'ShowAdmins', Opt.ShowAdmins);
    Opt.UserSort := ini.ReadString(s, 'UserSort', Opt.UserSort);
    Opt.UserOrder := ini.ReadString(s, 'UserOrder', Opt.UserOrder);
    Opt.FolderSort := ini.ReadString(s, 'FolderSort', Opt.FolderSort);
    Opt.FolderOrder := ini.ReadString(s, 'FolderOrder', Opt.FolderOrder);
    Opt.HideCols := ini.ReadString(s, 'HideCols', Opt.HideCols);
    Opt.HiddenUsers := ini.ReadString(s, 'HiddenUsers', Opt.HiddenUsers);
    Opt.HiddenDirs := ini.ReadString(s, 'HiddenDirs', Opt.HiddenDirs);
    Opt.OmitParts := ini.ReadString(s, 'OmitParts', Opt.OmitParts);
    Opt.CodeMap := ini.ReadString(s, 'CodeMap', Opt.CodeMap);
    Opt.CodeCustom := ini.ReadBool(s, 'CodeCustom', Opt.CodeCustom);
    with Opt.Head do
    begin
      Clean := ini.ReadBool(s, 'Clean', Clean);
      Title := ini.ReadString(s, 'Title', Title);
      Subtitle := ini.ReadString(s, 'Subtitle', Subtitle);
      DocNo := ini.ReadString(s, 'DocNo', DocNo);
      DocDate := ini.ReadString(s, 'DocDate', DocDate);
      Recipient := ini.ReadString(s, 'Recipient', Recipient);
      Classif := ini.ReadString(s, 'Classif', Classif);
      Org := ini.ReadString(s, 'Org', Org);
      Author := ini.ReadString(s, 'Author', Author);
      Footer := ini.ReadString(s, 'Footer', Footer);
      DateFmt := ini.ReadInteger(s, 'DateFmt', DateFmt);
      HideTech := ini.ReadBool(s, 'HideTech', HideTech);
    end;
  finally
    ini.Free;
  end;
end;

procedure PermProfileSave(const Name: string; const Opt: TPermOptions);
var
  ini: TMemIniFile;
  s: string;
begin
  if not PermProfileNameOk(Name) then
    Exit;
  try
    ini := TMemIniFile.Create(PermProfileFile);
    try
      s := SEC_PREFIX + Trim(Name);
      ini.WriteInteger(s, 'Depth', Opt.Depth);
      ini.WriteString(s, 'DepthAt', Opt.DepthAt);
      ini.WriteString(s, 'UserMap', Opt.UserMap);
      ini.WriteString(s, 'Colors', Opt.Colors);
      ini.WriteString(s, 'SkipDirs', Opt.SkipDirs);
      ini.WriteString(s, 'SkipUsers', Opt.SkipUsers);
      ini.WriteBool(s, 'Ldap', Opt.UseLdap);
      ini.WriteBool(s, 'ShowAdmins', Opt.ShowAdmins);
      ini.WriteString(s, 'UserSort', Opt.UserSort);
      ini.WriteString(s, 'UserOrder', Opt.UserOrder);
      ini.WriteString(s, 'FolderSort', Opt.FolderSort);
      ini.WriteString(s, 'FolderOrder', Opt.FolderOrder);
      ini.WriteString(s, 'HideCols', Opt.HideCols);
      ini.WriteString(s, 'HiddenUsers', Opt.HiddenUsers);
      ini.WriteString(s, 'HiddenDirs', Opt.HiddenDirs);
      ini.WriteString(s, 'OmitParts', Opt.OmitParts);
      ini.WriteString(s, 'CodeMap', Opt.CodeMap);
      ini.WriteBool(s, 'CodeCustom', Opt.CodeCustom);
      with Opt.Head do
      begin
        ini.WriteBool(s, 'Clean', Clean);
        ini.WriteString(s, 'Title', Title);
        ini.WriteString(s, 'Subtitle', Subtitle);
        ini.WriteString(s, 'DocNo', DocNo);
        ini.WriteString(s, 'DocDate', DocDate);
        ini.WriteString(s, 'Recipient', Recipient);
        ini.WriteString(s, 'Classif', Classif);
        ini.WriteString(s, 'Org', Org);
        ini.WriteString(s, 'Author', Author);
        ini.WriteString(s, 'Footer', Footer);
        ini.WriteInteger(s, 'DateFmt', DateFmt);
        ini.WriteBool(s, 'HideTech', HideTech);
      end;
      IniSaveAtomic(ini);
    finally
      ini.Free;
    end;
  except
    // thư mục chỉ đọc – bỏ qua
  end;
end;

procedure PermProfileDelete(const Name: string);
var
  ini: TMemIniFile;
begin
  try
    ini := TMemIniFile.Create(PermProfileFile);
    try
      ini.EraseSection(SEC_PREFIX + Name);
      IniSaveAtomic(ini);
    finally
      ini.Free;
    end;
  except
  end;
end;

procedure PermProfileRename(const OldName, NewName: string);
var
  o: TPermOptions;
begin
  if SameText(OldName, NewName) and (OldName = NewName) then
    Exit;
  o := DefaultPermOptions;
  if not PermProfileLoad(OldName, o) then
    Exit;
  PermProfileDelete(OldName);
  PermProfileSave(NewName, o);
  if SameText(PermProfileActive, OldName) then
    PermProfileSetActive(NewName);
end;

function PermProfileActive: string;
var
  ini: TMemIniFile;
begin
  ini := TMemIniFile.Create(PermProfileFile);
  try
    Result := ini.ReadString(SEC_APP, 'Active', '');
  finally
    ini.Free;
  end;
end;

procedure PermProfileSetActive(const Name: string);
var
  ini: TMemIniFile;
begin
  try
    ini := TMemIniFile.Create(PermProfileFile);
    try
      ini.WriteString(SEC_APP, 'Active', Name);
      IniSaveAtomic(ini);
    finally
      ini.Free;
    end;
  except
  end;
end;

function PermProfileEnsure(const FromSettings: TPermOptions): string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    PermProfileNames(L);
    if L.Count = 0 then
    begin
      Result := _('Mặc định');
      PermProfileSave(Result, FromSettings);
      PermProfileSetActive(Result);
      Exit;
    end;
    Result := PermProfileActive;
    if L.IndexOf(Result) < 0 then
    begin
      Result := L[0];
      PermProfileSetActive(Result);
    end;
  finally
    L.Free;
  end;
end;

end.
