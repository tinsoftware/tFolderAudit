# Giai đoạn 7 – Mở rộng: xu hướng, tìm file, công cụ thư mục, nguồn quét, Pro

Người dùng chốt ngày 07/12/2026. Làm theo thứ tự 7a → 7g; mỗi phần commit + CI riêng, chỉ phát hành khi được yêu cầu.

## Pro
- 7a–7g: giai đoạn thử nghiệm mọi người dùng được. Từ **7h1**: **dùng thử 30 ngày** từ lần chạy đầu, sau đó cần mã kích hoạt
  (`src/tfa_pro.pas` `ProAllowed` → `src/tfa_license.pas` `ProState`).
- Thuộc Pro: gửi báo cáo qua email + cảnh báo ngưỡng · quét nhiều nguồn · danh mục SHA-256 (+ kiểm tra theo danh mục) ·
  nguồn OneDrive / SharePoint · Sao chép: lập lịch, đồng bộ một chiều, xác minh SHA-256 · Sắp xếp: theo dõi thư mục, theo lịch ·
  So sánh: theo nội dung, so quyền NTFS.
- Miễn phí: xu hướng dung lượng + dự báo đầy ổ · tìm file theo điều kiện · dung lượng theo chủ sở hữu · FTP / SFTP ·
  sao chép / sắp xếp / so sánh chạy tay cơ bản · sơ đồ cây thư mục.

## Bố cục thẻ (đã làm ở 7a)
Cây thư mục · Nhóm dữ liệu · **Phân loại file** (Theo loại · Theo tuổi · Không đọc được) · **Tìm file** (Theo điều kiện ·
File lớn nhất · Trùng lặp) · Phân quyền · Bảo mật · Ổ đĩa & chia sẻ · **Công cụ** (thẻ con dọc: Tạo thư mục · Sao chép &
di chuyển hàng loạt · Sắp xếp file theo quy tắc · So sánh thư mục). Thẻ con: `src/tfa_subnav.pas`.
Các thẻ kiểm kê **chỉ đọc**; chỉ thẻ Công cụ thay đổi dữ liệu – luôn có chạy thử, hỏi lại, nhật ký, hoàn tác khi có thể.

## Từng mục
| Mục | Đặt ở | Ghi chú |
|---|---|---|
| Xu hướng dung lượng + dự báo đầy ổ | thẻ Nhóm dữ liệu + phần báo cáo | từ lịch sử quét (`history\`) |
| Tìm file theo điều kiện | Tìm file › Theo điều kiện | dung lượng, tuổi, đuôi, tên, đường dẫn, thuộc tính; lưu bộ điều kiện; xuất; `--find` |
| Dung lượng theo chủ sở hữu | phần chọn thêm khi xuất báo cáo dung lượng | đọc chủ sở hữu từng file – cảnh báo chậm, mặc định tắt |
| Danh mục SHA-256 (Pro) | phần chọn thêm khi xuất báo cáo; *kiểm tra theo danh mục* ở Công cụ › So sánh thư mục | cảnh báo chậm; CSV + `.sha256` + trang tóm tắt PDF |
| Email + cảnh báo ngưỡng (Pro) | Cài đặt › Email; `--mail` | SMTP, mật khẩu DPAPI; M365 gửi qua Graph khi đã kết nối |
| Quét nhiều nguồn (Pro) | nút Nguồn quét ▾ › Bộ nguồn quét…; `--sources` | báo cáo tổng + từng nguồn |
| FTP / SFTP | nút Nguồn quét ▾ | 7g thử nghiệm: curl (FTP/FTPS mọi máy; SFTP Linux/NAS). Bản chính thức: SFTP trên Windows cần thư viện SSH riêng |
| OneDrive / SharePoint (Pro) | nút Nguồn quét ▾ | Microsoft Graph, chỉ đọc; đăng nhập **2 cách**: app dùng chung của tinsoftware + Client ID riêng của khách (phát hành trước cách Client ID riêng) |
| Sao chép & di chuyển hàng loạt | Công cụ | hàng đợi, chép / dời / đồng bộ một chiều (file thừa → Thùng rác / cách ly, chỉ sau chạy thử), trùng tên, lọc, giữ thuộc tính / ACL, xác minh, tiếp tục khi ngắt, lưu tác vụ, lập lịch; Windows dùng robocopy |
| Sắp xếp file theo quy tắc | Công cụ | NẾU – VÀ / HOẶC – THÌ; chạy tay / theo lịch / theo dõi thư mục (chạy nền ở khay hệ thống, tuỳ chọn khởi động cùng Windows) |
| So sánh thư mục | Công cụ | A ↔ B theo tên + dung lượng + ngày / nội dung; so quyền NTFS; so với danh mục SHA-256; chép phần thiếu |

## Tiến độ
- **7a** (xong): hạ tầng Pro, gom thẻ Phân loại file / Tìm file, thẻ Công cụ với thẻ con dọc.
- **7b** (xong): xu hướng dung lượng + dự báo đầy ổ (`src/tfa_trend.pas`, khung `tfa_trendview.pas`, mục báo cáo, `--no-trend`) ·
  Tìm file › Theo điều kiện (`src/tfa_find.pas`, `tfa_findbar.pas`, `--find`, `--find-csv`; bộ điều kiện lưu ở `[view] find.q.N`) ·
  dung lượng theo chủ sở hữu (`src/tfa_owners.pas`, ô ở hộp thoại Xuất báo cáo / hồ sơ `SecOwners`, `--owners`; xem trước bỏ qua).
- **7c** (xong): danh mục SHA-256 (`src/tfa_manifest.pas`, `tkit_sha256.pas`; ô ở Xuất báo cáo / hồ sơ `SecManifest`, `--manifest`;
  không chạy khi xem trước / quét dở) · Công cụ › So sánh thư mục (`src/tfa_cmpdir.pas`, `tfa_cmppanel.pas`; `--compare-dirs`,
  `--verify`); *Chép phần thiếu* chuyển sang Sao chép & di chuyển (7d).
- **7d** (xong): Công cụ › Sao chép & di chuyển (`src/tfa_copy.pas` lõi dùng chung, `tfa_copypanel.pas`): sao chép / di chuyển /
  đồng bộ một chiều (PRO), trùng tên 5 cách, lọc như Tìm file, bỏ qua thư mục, giữ quyền NTFS, xác minh SHA-256 (PRO), cất bản bị
  ghi đè, chép tiếp khi chạy lại (file tạm `.tfa-part`), robocopy khi dùng được; tác vụ lưu ở `copyjobs.ini`, chọn nhiều = hàng
  đợi, lịch Task Scheduler (PRO) chạy `--copy-job`; nhật ký `copy-log\*.csv` + hoàn tác (`--undo-copy`). Dòng lệnh `--copy`.
- **7e** (xong): Công cụ › Sắp xếp theo quy tắc (`src/tfa_organize.pas` lõi dùng chung, `tfa_orgpanel.pas`): bộ quy tắc
  NẾU – VÀ / HOẶC – THÌ (8 trường, 6 hành động, mẫu đích `{year}`…`{folder}`), quy tắc khớp đầu tiên, trùng tên bỏ qua / đổi
  tên / thay bản cũ, 4 mẫu dựng sẵn; bộ quy tắc lưu ở `organize.ini`; chạy tay (miễn phí), lịch Task Scheduler (PRO
  `pfOrgSchedule`, `--organize`), theo dõi thư mục (PRO `pfOrgWatch`, luồng nền chờ file ghi xong, khay hệ thống, khởi động
  cùng Windows `--tray`, `--organize-watch`); nhật ký `organize-log\*.csv` + hoàn tác (`--undo-organize`). Công cụ xếp lại:
  Tạo thư mục · Sao chép & di chuyển · Sắp xếp theo quy tắc · So sánh thư mục.
- **7f** (xong): **Quét nhiều nguồn** (PRO `pfMultiSource`, `src/tfa_sources.pas`): bộ nguồn lưu ở `sources.ini`, quét gộp
  MỘT cây (gốc ảo = tên bộ, mỗi nguồn một nhánh cấp 1), mọi thẻ xem cả bộ; báo cáo tổng + mỗi nguồn một báo cáo (nguồn tự thành
  nhóm dữ liệu khi hồ sơ chưa có); nguồn không mở được vẫn quét phần còn lại và ghi chú; xu hướng / so sánh theo tên bộ.
  **Email & cảnh báo ngưỡng** (PRO `pfEmail`, `src/tfa_mail.pas`, `tfa_alerts.pas`, `tfa_mailform.pas`): SMTP qua curl (Windows
  `System32\curl.exe`, dự phòng PowerShell), mật khẩu DPAPI máy (Windows) / làm rối (Linux), 4 mẫu M365 / Gmail / Zoho / Yahoo;
  4 loại cảnh báo: ổ sắp đầy (% hoặc dự báo đầy ≤ N ngày), tăng đột biến (% hoặc GB, cả bộ và từng nguồn), nhóm dữ liệu vượt
  hạn mức, dấu hiệu mã độc tống tiền (KHẨN); thư: cảnh báo đầu thư + báo cáo đính kèm (quá lớn thì chỉ ghi đường dẫn). Mỗi lịch
  tự chọn Luôn gửi · Chỉ khi có cảnh báo · Không gửi: Xuất báo cáo › Lịch quét & gửi báo cáo (Task Scheduler), bản máy chủ
  theo từng công việc. Dòng lệnh `--sources`, `--scan "a|b" --set-name`, `--alerts`, `--mail`, `--mail-to`, `--mail-test`.
  Gửi qua Microsoft Graph (không cần mật khẩu SMTP) làm cùng 7g khi đã kết nối M365.
- **7g** (khung sườn – **BẢN THỬ NGHIỆM, khoá mặc định**; chưa có tài khoản Microsoft 365 để thử): nguồn quét từ xa
  (`src/tfa_remote.pas`, hộp thoại `tfa_remoteform.pas`). Đường dẫn `ftp:// ftps:// sftp:// onedrive:// sharepoint://`
  `<kết nối đã lưu | máy>/<thư mục>` dùng chung bộ máy quét (gốc nguồn = URI, nhánh nối bằng `/`, 4 luồng), dùng được trong
  bộ nguồn quét, báo cáo, cảnh báo. Kết nối lưu `remote.ini` (mật khẩu / mã làm mới mã hoá như mật khẩu email).
  Khoá: Cài đặt › Tính năng thử nghiệm · `--experimental` · `TFA_EXPERIMENTAL=1`; chưa bật thì lưu kết nối được nhưng không
  kiểm tra / quét được (dòng lệnh trả mã 2). FTP / FTPS / SFTP đọc danh sách bằng curl (LIST kiểu Unix và Windows/IIS) –
  **đã thử với máy chủ FTP thật trong CI** (Linux + Windows). OneDrive / SharePoint (PRO `pfM365`): Microsoft Graph chỉ đọc,
  đăng nhập mã thiết bị, làm mới mã tự động, phân trang, chờ khi bị giới hạn tốc độ – **viết sẵn, CHƯA thử với tài khoản
  thật**; ứng dụng dùng chung của tinsoftware chưa đăng ký (`M365_SHARED_CLIENT_ID` trống) nên hiện chỉ dùng Client ID riêng.
  Dòng lệnh `--remote-list`, `--remote-test`, `--remote-save`, `--remote-delete`.
  **Còn lại khi mở chính thức:** đăng ký ứng dụng Microsoft 365 dùng chung (quyền `Files.Read.All`, `Sites.Read.All`,
  `offline_access`) → điền `M365_SHARED_CLIENT_ID`; thử OneDrive / SharePoint với tài khoản thật; các thao tác xoá / mở file không
  áp dụng cho nguồn từ xa. (SFTP trên Windows, gửi email qua Graph, nguồn từ xa trên web: xong ở 7h2.)
- **7h1 – Kích hoạt Pro** (người dùng chốt 08/12/2026: kiểm tra *cả online lẫn offline*, gắn *tên tổ chức + số máy*, gói
  *vĩnh viễn và theo năm*, *đóng – dùng thử 30 ngày*):
  - Mã dài `TFA1-<base64url JSON>.<chữ ký Ed25519>` – app chỉ giữ khoá công khai (`PUB_KEYS` trong `src/tfa_license.pas`,
    thêm khoá mới vào cuối khi đổi khoá), xác minh thuần Pascal (`src/tkit_ed25519.pas` – Ed25519 + SHA-512, khớp RFC 8032).
    Nội dung: số mã, tên tổ chức, số máy, gói, ngày cấp, `exp` (theo năm – hết thì khoá Pro), `upd` (vĩnh viễn – bản phát hành
    sau ngày này khoá Pro, bản cũ dùng mãi), `mid` (mã máy, chỉ có khi kích hoạt online).
  - **Bản quyền chung tKit** – tBox quản lý & phân phối bản quyền cho mọi app tinsoftware (web: coupon; app máy tính: mã ký số).
    Mọi app tKit dùng **một khoá ký chung**, mỗi app một tiền tố (`TFA` tFolderAudit, `TVA` tVideoAuto…) và app chỉ nhận mã
    có `"app"` của mình (`KIT_APP` trong `src/tfa_license.pas`) → mã app này không mở được app kia.
  - **Online**: mã ngắn `TFA-XXXX-XXXX-XXXX-XXXX` → `POST https://tbox.tinsoftware.net/api/tkit/activate` `{app, key, mid…}`
    (Worker tVietCalendar/tBox, `worker/kitlic.ts`; bản ≤ 1.0.5 gọi `/api/tfa/activate` – vẫn chạy) đếm số máy, trả mã dài gắn
    mã máy; gỡ mã → `/api/tkit/deactivate` trả chỗ. Quản trị cấp mã ở Quản trị › tBox › Coupon & bản quyền (chọn app).
    Khoá bí mật = secret Worker `TKIT_LICENSE_KEY` (không ở repo nào).
  - **Offline**: mã dài / file `.lic` không gắn máy (số máy dựa vào điều khoản) – công cụ `scripts/license/tkit_license.py --app tfa`
    (chạy ở máy tinsoftware, cần khoá bí mật) hoặc nút *Mã dài* ở trang quản trị.
  - Mã máy = SHA-256 của MachineGuid (Windows) / machine-id (Linux) / UUID (macOS), 16 hex.
  - Dùng thử: dấu ngày bắt đầu kèm mã kiểm tra ghi 3 nơi (`pro.ini`, `%LOCALAPPDATA%\tinsoftware\.tfa` hoặc
    `~/.local/share/tinsoftware/.tfa`, registry HKCU trên Windows) – lấy ngày sớm nhất; sửa tay = hết dùng thử.
  - Giao diện: ⓘ › Kích hoạt Pro (tình trạng, mã máy, nhập / dán mã, mở .lic, gỡ mã, Mua / gia hạn); tính năng PRO bị khoá
    hiện hộp thoại có nút *Kích hoạt Pro…*. Web (Docker / NAS): Cài đặt › Kích hoạt Pro; biến `TFA_LICENSE`.
    Dòng lệnh: `--license`, `--activate`, `--deactivate`.
  - CI: mã mẫu `tests/license/*.lic` (ký thật nhưng không mở Pro: hết hạn, hạn cập nhật cũ, gắn máy không có thật).
  - **Còn lại:** mua online (thanh toán) – hiện quản trị cấp tay; trang giá trên tinsoftware.net/app/tfolderaudit.
- **Hướng dẫn dòng lệnh**: `docs/huong-dan-dong-lenh.md` (theo việc, kèm ví dụ Windows / Linux / Docker, mã thoát, biến môi
  trường, lịch). Nhúng vào app thành trang HTML (`scripts/gen_cliguide.py` → `src/tfa_cliguide.inc`): Giới thiệu › Hướng dẫn
  dòng lệnh, liên kết ở Lịch quét & gửi báo cáo, `--guide [file.html]`, và có sẵn `Huong-dan-dong-lenh.html` trong gói portable.
- **7h4 – Hướng dẫn sử dụng giao diện**: `docs/huong-dan-su-dung.md` / `docs/user-guide.md` – từng thẻ, F1 mở đúng mục của thẻ
  đang xem, ⓘ › Hướng dẫn sử dụng, `--user-guide`; CI chụp ảnh từng thẻ trên Windows (VI + EN) vào `guide\` của gói portable.
  Mở trong **cửa sổ của app** (`src/tfa_guideform.pas`, không qua trình duyệt): mục lục trái nhảy mục & tự đánh dấu mục đang
  đọc, tìm (bỏ dấu), khối lệnh nền tối có nút Sao chép, bảng, ảnh thu nhỏ mịn; hai hướng dẫn (sử dụng / dòng lệnh) × hai ngôn
  ngữ chuyển ngay trong cửa sổ. Nội dung lấy từ hằng `*_DOC_VI/EN` do `gen_cliguide.py` sinh cùng bản HTML (bản HTML vẫn
  dùng cho *Mở trong trình duyệt* để in, `--guide`, `--user-guide` và gói portable).
- **7h2 – Hoàn thiện nguồn từ xa** (vẫn BẢN THỬ NGHIỆM):
  - SFTP trên Windows: gói portable kèm `curl\curl.exe` bản chính thức của curl.se (win64, liên kết tĩnh libssh2 – CI kiểm
    tra SHA-256 khi tải); app ưu tiên curl đi kèm cho SFTP, FTP / FTPS vẫn dùng curl của Windows. Vân tay `SHA256:…` chuẩn
    hoá sang base64 có `=` như `--hostpubsha256` cần. CI Windows thử SFTP thật (máy chủ paramiko `scripts/test_sftpd.py`):
    quét đúng dung lượng, sai vân tay thì từ chối.
  - Bản máy chủ (web): thẻ *Nguồn quét từ xa* ở trang Cài đặt – bật thử nghiệm, thêm / sửa / xoá / thử kết nối, đăng nhập
    Microsoft 365 (mã thiết bị); công việc quét nhận đường dẫn `sftp://…`, `onedrive://…`.
  - Email qua Microsoft Graph (`/me/sendMail`, quyền ủy quyền `Mail.Send`, đăng nhập mã thiết bị, mã làm mới lưu mã hoá trong
    `mail.ini` `[graph]`): giao diện (mẫu *Microsoft 365 – gửi qua Microsoft Graph*), web, dòng lệnh `--mail-login`,
    `--mail-via`. CI Linux thử với máy chủ giả lập `scripts/test_m365.py`. **Chưa thử với tài khoản Microsoft 365 thật.**
- **7h3 – Hướng dẫn dòng lệnh tiếng Anh**: `docs/cli-guide.md` → `CLI-guide.html`; app mở bản theo ngôn ngữ giao diện (tiếng Việt / còn lại tiếng Anh).
