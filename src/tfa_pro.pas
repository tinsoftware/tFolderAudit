{ tFolderAudit – tính năng Pro.
  Giai đoạn thử nghiệm: mọi tính năng Pro mở cho tất cả, chỉ gắn nhãn "PRO · thử nghiệm".
  Cổng khoá để sẵn: khi bán chính thức đặt PRO_TRIAL_OPEN = False và kiểm tra mã kích hoạt trong ProUnlocked.
  Không phụ thuộc LCL (dùng chung giao diện, dòng lệnh, bản NAS). }
unit tfa_pro;

{$mode objfpc}{$H+}

interface

type
  TProFeat = (
    pfEmail,          // gửi báo cáo qua email + cảnh báo theo ngưỡng
    pfMultiSource,    // quét nhiều nguồn, báo cáo tổng
    pfManifest,       // danh mục file kèm mã băm SHA-256 + kiểm tra theo danh mục
    pfM365,           // nguồn quét OneDrive / SharePoint
    pfCopySchedule,   // sao chép hàng loạt: lập lịch
    pfCopyMirror,     // sao chép hàng loạt: đồng bộ một chiều
    pfCopyVerify,     // sao chép hàng loạt: xác minh SHA-256 sau khi chép
    pfOrgWatch,       // sắp xếp theo quy tắc: theo dõi thư mục
    pfOrgSchedule,    // sắp xếp theo quy tắc: theo lịch
    pfCmpContent,     // so sánh thư mục theo nội dung (SHA-256)
    pfCmpAcl          // so sánh quyền NTFS giữa hai thư mục
  );

const
  PRO_TRIAL_OPEN = True;   // thử nghiệm: mở cho tất cả

{ Được dùng tính năng F không (thử nghiệm: luôn đúng). }
function ProAllowed(F: TProFeat): Boolean;
{ Đã kích hoạt bản Pro (mã kích hoạt) – chưa dùng trong giai đoạn thử nghiệm. }
function ProUnlocked: Boolean;
{ Nhãn gắn cạnh tính năng Pro. }
function ProTag: string;
function ProFeatName(F: TProFeat): string;
{ Nhãn ngắn để ghép vào chữ: " · PRO" }
function ProSuffix: string;

implementation

uses
  tfa_i18n;

function ProUnlocked: Boolean;
begin
  Result := False;   // GĐ sau: đọc & kiểm tra mã kích hoạt
end;

function ProAllowed(F: TProFeat): Boolean;
begin
  Result := PRO_TRIAL_OPEN or ProUnlocked;
end;

function ProTag: string;
begin
  if ProUnlocked then
    Result := 'PRO'
  else
    Result := _('PRO · thử nghiệm');
end;

function ProSuffix: string;
begin
  Result := ' · PRO';
end;

function ProFeatName(F: TProFeat): string;
begin
  case F of
    pfEmail: Result := _('Gửi báo cáo qua email & cảnh báo theo ngưỡng');
    pfMultiSource: Result := _('Quét nhiều nguồn');
    pfManifest: Result := _('Danh mục file kèm mã băm SHA-256');
    pfM365: Result := _('Nguồn quét OneDrive / SharePoint');
    pfCopySchedule: Result := _('Lập lịch sao chép');
    pfCopyMirror: Result := _('Đồng bộ một chiều');
    pfCopyVerify: Result := _('Xác minh SHA-256 sau khi chép');
    pfOrgWatch: Result := _('Theo dõi thư mục');
    pfOrgSchedule: Result := _('Sắp xếp theo lịch');
    pfCmpContent: Result := _('So sánh theo nội dung (SHA-256)');
    pfCmpAcl: Result := _('So sánh quyền NTFS');
  else
    Result := '';
  end;
end;

end.
