{ tFolderAudit – Ngoại lệ & rủi ro phân quyền (chuẩn kiểm toán, xem docs/gd2-phan-quyen.md mục 5). CHỈ ĐỌC.
  Rà các thư mục trong ma trận (tới độ sâu đã chọn):
    Cao        nhóm chung (Everyone, Authenticated Users, Users, Domain Users, Guests, Anonymous) có quyền ghi
    Trung bình quyền cấp trực tiếp cho người dùng (không qua nhóm – trái chuẩn AGDLP) · Toàn quyền cho tài khoản thường ·
               SID mồ côi · tài khoản bị vô hiệu hoá vẫn còn quyền · danh sách quyền sai thứ tự chuẩn · không đọc được quyền
    Thấp       quyền Từ chối (Deny) · chủ sở hữu là tài khoản cá nhân
    Thông tin  thư mục tắt kế thừa
  Chỉ báo ở nơi quyền được ĐẶT (mục quyền đặt riêng, hoặc thư mục gốc với quyền kế thừa từ trên) để không lặp ở mọi thư mục con. }
unit tfa_permrisk;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_perm;

procedure ComputePermRisks(M: TPermMatrix);
function RiskLevelName(L: TPermRiskLevel): string;
function RiskLevelColor(L: TPermRiskLevel): string;
function RiskCount(M: TPermMatrix; L: TPermRiskLevel): Integer;

implementation

uses
  Math, StrUtils, tfa_acl, tfa_i18n;

const
  SID_GUESTS = 'S-1-5-32-546';
  SID_ANONYMOUS = 'S-1-5-7';

function RiskLevelName(L: TPermRiskLevel): string;
begin
  case L of
    rlHigh: Result := 'Cao';
    rlMedium: Result := _('Trung bình');
    rlLow: Result := _('Thấp');
  else
    Result := _('Thông tin');
  end;
end;

function RiskLevelColor(L: TPermRiskLevel): string;
begin
  case L of
    rlHigh: Result := '#DC2626';
    rlMedium: Result := '#D97706';
    rlLow: Result := '#2563EB';
  else
    Result := '#64748B';
  end;
end;

function RiskCount(M: TPermMatrix; L: TPermRiskLevel): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(M.Risks) do
    if M.Risks[i].Level = L then
      Inc(Result);
end;

procedure Add(M: TPermMatrix; L: Integer; const Code, Title, Folder, Account, Detail, Advice: string);
var
  n: Integer;
begin
  n := Length(M.Risks);
  SetLength(M.Risks, n + 1);
  M.Risks[n].Level := TPermRiskLevel(L);
  M.Risks[n].Code := Code;
  M.Risks[n].Title := Title;
  M.Risks[n].Folder := Folder;
  M.Risks[n].Account := Account;
  M.Risks[n].Detail := Detail;
  M.Risks[n].Advice := Advice;
end;

function AccName(M: TPermMatrix; const Sid: string): string;
var
  info: TPrincipalInfo;
begin
  if M.Principal(Sid, info) and info.Resolved then
  begin
    Result := IfThen(info.Account <> '', info.Account, info.Name);
    if (info.Display <> '') and (info.Display <> info.Name) then
      Result := Result + ' (' + info.Display + ')';
  end
  else
    Result := Sid;
end;

function IsBroadSid(const Sid: string): Boolean;
begin
  Result := IsImplicitAllUsersSid(Sid) or (Sid = SID_GUESTS) or (Sid = SID_ANONYMOUS);
end;

procedure AddTo(var S: string; const V: string);
begin
  if Pos(', ' + V + ', ', ', ' + S + ', ') = 0 then
    S := S + IfThen(S <> '', ', ') + V;
end;

procedure SortRisks(M: TPermMatrix);
var
  i, j: Integer;
  t: TPermRisk;
begin
  // ổn định: theo mức, giữ thứ tự thư mục
  for i := 1 to High(M.Risks) do
  begin
    t := M.Risks[i];
    j := i - 1;
    while (j >= 0) and (Ord(M.Risks[j].Level) > Ord(t.Level)) do
    begin
      M.Risks[j + 1] := M.Risks[j];
      Dec(j);
    end;
    M.Risks[j + 1] := t;
  end;
end;

procedure ComputePermRisks(M: TPermMatrix);
var
  f, j, r, n: Integer;
  e: TAclEntry;
  info: TPrincipalInfo;
  setHere, seenInherited, badOrder, seenAllow: Boolean;
  direct, full, orphan, deny, fl: string;
begin
  M.Risks := nil;
  for f := 0 to High(M.Folders) do
  begin
    fl := M.FolderLabel(f);
    if M.Folders[f].Err <> 0 then
    begin
      Add(M, Ord(rlMedium), 'unreadable', _('Không đọc được danh sách quyền'), fl, '', _('mã lỗi ') + IntToStr(M.Folders[f].Err),
        _('Chạy với quyền quản trị (Run as administrator) hoặc tài khoản có quyền đọc quyền (Read permissions).'));
      Continue;
    end;
    direct := '';
    full := '';
    orphan := '';
    deny := '';
    seenInherited := False;
    seenAllow := False;
    badOrder := False;
    for j := 0 to High(M.Folders[f].Entries) do
    begin
      e := M.Folders[f].Entries[j];
      // thứ tự chuẩn: đặt riêng trước kế thừa; trong phần đặt riêng: Deny trước Allow
      if (e.Flags and ACE_INHERITED) <> 0 then
        seenInherited := True
      else
      begin
        if seenInherited then
          badOrder := True;
        if e.Allow then
          seenAllow := True
        else if seenAllow then
          badOrder := True;
      end;
      // chỉ báo nơi quyền được đặt: mục đặt riêng, hoặc thư mục gốc (kế thừa từ phía trên)
      setHere := (M.Folders[f].Src[j] = M.Folders[f].Level) or (M.Folders[f].Parent < 0);
      if not setHere then
        Continue;
      M.Principal(e.Sid, info);
      if e.Allow and IsBroadSid(e.Sid) and ((e.Mask and MASK_ANYWRITE) <> 0) then
        Add(M, IfThen((e.Mask and MASK_MODIFY) = MASK_MODIFY, Ord(rlHigh), Ord(rlMedium)) , 'broad-write',
          IfThen((e.Mask and MASK_MODIFY) = MASK_MODIFY, _('Nhóm chung có quyền ghi'), _('Nhóm chung có quyền ghi một phần')),
          fl, AccName(M, e.Sid),
          MaskName(e.Mask) + IfThen(M.Folders[f].Src[j] <> M.Folders[f].Level, _(' (kế thừa từ phía trên thư mục gốc)')),
          _('Mọi tài khoản đăng nhập đều sửa / xoá được dữ liệu. Thay bằng nhóm phòng ban cụ thể; nhóm chung chỉ nên Đọc hoặc không có quyền.'));
      if IsAdminLikeSid(e.Sid) or IsBroadSid(e.Sid) then
        Continue;
      if not info.Resolved then
      begin
        if Copy(e.Sid, 1, 2) = 'S-' then
          AddTo(orphan, e.Sid);
        Continue;
      end;
      if not e.Allow then
      begin
        AddTo(deny, AccName(M, e.Sid));
        Continue;
      end;
      if (info.Kind = pkUser) and ((M.Folders[f].Src[j] = M.Folders[f].Level)) then
        AddTo(direct, AccName(M, e.Sid));
      if (e.Mask and MASK_FULL) = MASK_FULL then
        AddTo(full, AccName(M, e.Sid));
    end;
    if direct <> '' then
      Add(M, Ord(rlMedium), 'direct-user', _('Cấp quyền trực tiếp cho người dùng'), fl, direct, _('không qua nhóm'),
        _('Theo chuẩn AGDLP nên cấp quyền cho nhóm rồi thêm người dùng vào nhóm – dễ quản lý khi chuyển phòng / nghỉ việc.'));
    if full <> '' then
      Add(M, Ord(rlMedium), 'full-control', _('Toàn quyền cho tài khoản / nhóm thường'), fl, full, 'Full control',
        _('Toàn quyền cho phép đổi quyền và chiếm quyền sở hữu. Người dùng thường chỉ cần Sửa (Modify).'));
    if orphan <> '' then
      Add(M, Ord(rlMedium), 'orphan-sid', _('Tài khoản không xác định (SID mồ côi) trong danh sách quyền'), fl, orphan, _('tài khoản / nhóm đã bị xoá'),
        _('Gỡ các SID này khỏi danh sách quyền (Security › Advanced) cho gọn và tránh nhầm khi khôi phục tài khoản.'));
    if deny <> '' then
      Add(M, Ord(rlLow), 'deny', _('Có quyền Từ chối (Deny)'), fl, deny, '',
        _('Deny khó theo dõi và dễ chặn nhầm (Deny thắng mọi Allow). Nên thiết kế lại bằng nhóm chỉ cấp quyền Cho phép.'));
    {$IFNDEF WINDOWS}
    badOrder := False;   // POSIX: không có thứ tự mục quyền
    {$ENDIF}
    if badOrder then
      Add(M, Ord(rlMedium), 'acl-order', _('Danh sách quyền sai thứ tự chuẩn'), fl, '', _('mục quyền không theo thứ tự chuẩn của Windows'),
        _('Mở Security › Advanced trên Windows, Windows sẽ đề nghị sắp xếp lại. Quyền hiệu lực có thể khác bảng này.'));
    if M.Folders[f].Protected and (M.Folders[f].Parent >= 0) then
      Add(M, Ord(rlInfo), 'protected', _('Thư mục tắt kế thừa'), fl, '', _('không nhận quyền từ thư mục cha'),
        _('Kiểm tra thư mục này có thật cần quyền riêng không và ghi lại lý do; quyền đổi ở thư mục cha sẽ không áp dụng xuống đây.'));
    if (Copy(M.Folders[f].Owner, 1, 2) = 'S-') and not IsAdminLikeSid(M.Folders[f].Owner) and
      M.Principal(M.Folders[f].Owner, info) and info.Resolved and (info.Kind = pkUser) then
      Add(M, Ord(rlLow), 'personal-owner', _('Chủ sở hữu là tài khoản cá nhân'), fl, AccName(M, M.Folders[f].Owner), '',
        _('Chủ sở hữu luôn đổi được quyền của thư mục. Nên đặt chủ sở hữu là Administrators hoặc nhóm quản trị.'));
  end;
  // tài khoản bị vô hiệu hoá vẫn còn quyền
  for r := 0 to High(M.Rows) do
    if (M.Rows[r].Kind = rkUser) and M.Rows[r].Info.Disabled then
    begin
      n := 0;
      for f := 0 to High(M.Folders) do
        if M.Rows[r].Cells[f].Code <> '' then
          Inc(n);
      if n > 0 then
        Add(M, Ord(rlMedium), 'disabled-user', _('Tài khoản bị vô hiệu hoá vẫn còn quyền'), '',
          IfThen(M.Rows[r].Info.Account <> '', M.Rows[r].Info.Account, M.Rows[r].Sid) +
          IfThen(M.Rows[r].Info.Display <> '', ' (' + M.Rows[r].Info.Display + ')'), IntToStr(n) + _(' thư mục'),
          _('Gỡ tài khoản khỏi nhóm / danh sách quyền khi nhân viên nghỉ việc (quy trình offboarding).'));
    end;
  SortRisks(M);
end;

end.
