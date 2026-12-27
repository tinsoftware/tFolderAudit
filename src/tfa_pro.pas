{ tFolderAudit – tính năng Pro.
  Mở khi: đã kích hoạt mã Pro còn hạn (tfa_license), hoặc đang trong 30 ngày dùng thử tính từ lần chạy đầu.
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
    pfCmpAcl,         // so sánh quyền NTFS giữa hai thư mục
    pfDupName,        // tìm trùng theo tên: trùng tên, tên gần giống, chuỗi bản sao lưu (giữ lại theo chính sách, sức khoẻ sao lưu)
    pfTypeReal,       // Tìm file › Theo loại: nhận diện loại thật (đổi đuôi, giả dạng, nội dung không khớp) + sửa đuôi
    pfMcp,            // máy chủ MCP cho trợ lý AI (--mcp, /mcp của bản máy chủ)
    pfCleanReport,    // báo cáo sạch (white-label): bỏ tên, logo, chân trang tFolderAudit – giữ logo & tên đơn vị (quy tắc chung tKit – tGKIT)
    pfRecycle,        // Thùng rác nâng cao: mọi người dùng, máy chủ / NAS, xoá theo tuổi, lịch, cảnh báo, MCP
    pfDiskHealth,     // sức khoẻ ổ đĩa: xu hướng & dự báo, cảnh báo / email, lịch, báo cáo (đọc S.M.A.R.T. thì miễn phí)
    pfPermFix,        // sửa quyền cả cây thư mục (đặt lại, kế thừa, SID mồ côi, nhận sở hữu), lịch sao lưu quyền, MCP sửa quyền
    pfTempAccess,     // quyền tạm thời (tự thu hồi khi hết hạn)
    pfGrowth,         // tăng trưởng gần đây: cảnh báo / email / lịch / báo cáo (xem thì miễn phí)
    pfMigrate,        // chuyển máy chủ file (trợ lý từng bước, biên bản)
    pfAccessReview,   // rà soát quyền định kỳ: gửi người phụ trách, thu hồi hàng loạt, lịch
    pfCanary,         // bẫy mã độc tống tiền: theo dõi liên tục / lịch, email, ngắt phiên SMB
    pfCmpDelete       // so sánh thư mục: xoá ở A các file đã có ở B (đã xác minh nội dung)
  );

{ Được dùng tính năng F không (đã kích hoạt, hoặc còn dùng thử). }
function ProAllowed(F: TProFeat): Boolean;
{ báo cáo sạch chỉ có hiệu lực khi được dùng PRO (chưa có thì vẫn ghi tên, logo, chân trang app) }
function ProClean(B: Boolean): Boolean;
{ Đã kích hoạt bản Pro (mã kích hoạt còn hạn). }
function ProUnlocked: Boolean;
{ Thông báo khi tính năng PRO bị khoá: "<tên> là tính năng PRO. <tình trạng>. Kích hoạt: …" }
function ProLockedMsg(F: TProFeat): string;
{ Nhãn gắn cạnh tính năng Pro. }
function ProTag: string;
function ProFeatName(F: TProFeat): string;
{ Nhãn ngắn để ghép vào chữ: " · PRO" }
function ProSuffix: string;

implementation

uses
  SysUtils, tfa_license, tfa_i18n;

function ProUnlocked: Boolean;
begin
  Result := ProState = psLicensed;
end;

function ProAllowed(F: TProFeat): Boolean;
begin
  Result := ProState in [psLicensed, psTrial];
end;

function ProClean(B: Boolean): Boolean;
begin
  Result := B and ProAllowed(pfCleanReport);
end;

function ProTag: string;
begin
  if ProState = psTrial then
    Result := _('PRO · dùng thử')
  else
    Result := 'PRO';
end;

function ProLockedMsg(F: TProFeat): string;
begin
  Result := Format(_('%s là tính năng PRO.'), [ProFeatName(F)]) + ' ' + ProUnlockHint;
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
    pfDupName: Result := _('Tìm trùng theo tên & chuỗi bản sao lưu');
    pfTypeReal: Result := _('Nhận diện loại thật của file (phát hiện đổi đuôi, giả dạng)');
    pfMcp: Result := _('Kết nối trợ lý AI (MCP)');
    pfCleanReport: Result := _('Báo cáo sạch (không ghi tên, logo, chân trang tFolderAudit)');
    pfRecycle: Result := _('Thùng rác nâng cao: mọi người dùng, máy chủ / NAS, xoá theo tuổi, lịch, cảnh báo');
    pfDiskHealth: Result := _('Theo dõi sức khoẻ ổ đĩa: xu hướng, dự báo, cảnh báo, báo cáo');
    pfPermFix: Result := _('Sửa quyền cả cây thư mục, sao lưu quyền theo lịch');
    pfTempAccess: Result := _('Quyền tạm thời – tự thu hồi khi hết hạn');
    pfGrowth: Result := _('Cảnh báo & báo cáo tăng trưởng gần đây');
    pfMigrate: Result := _('Trợ lý chuyển máy chủ file');
    pfAccessReview: Result := _('Rà soát quyền định kỳ: gửi người phụ trách, thu hồi hàng loạt, lịch');
    pfCanary: Result := _('Bẫy mã độc tống tiền: theo dõi, cảnh báo email, ngắt phiên SMB');
    pfCmpDelete: Result := _('Xoá ở thư mục gốc các file đã lưu đủ ở nơi khác (đã xác minh nội dung)');
  else
    Result := '';
  end;
end;

end.
