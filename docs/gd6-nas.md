# Giai đoạn 6 – Bản máy chủ (NAS · Docker · Windows Server)

tFolderAudit chạy như **một ứng dụng trên NAS** (Synology, QNAP, TrueNAS, Unraid, máy Linux bất kỳ có Docker)
hoặc như dịch vụ trên Windows Server: quét theo lịch, xem và tải báo cáo qua trình duyệt.

| | GĐ6a – lịch quét | GĐ6b – giao diện web | GĐ6c – quyền trên NAS |
|---|---|---|---|
| Trạng thái | **đã làm** | **đã làm** | dự kiến |
| Nội dung | `--serve`: công việc quét, lịch, giữ N lần, nhật ký | Tổng quan, Công việc, Báo cáo, Cài đặt, đăng nhập | ACL POSIX / NFSv4 / Synology ACL, xattr, gói SPK |

## Cách hoạt động

- **Công việc quét** (job) = thư mục cần quét + hồ sơ báo cáo + loại báo cáo (Dung lượng HTML / PDF / CSV, kèm phân quyền,
  Bảo mật, Bảo mật – kiểm tra sâu, File trùng lặp, File đang mở) + **lịch**: thủ công · mỗi giờ · hằng ngày · hằng tuần
  (chọn thứ) · hằng tháng (chọn ngày) + **giữ lại N lần chạy gần nhất**.
- Mỗi lần chạy, máy chủ gọi lại chính chương trình ở chế độ dòng lệnh (`--scan …`) như một **tiến trình con** – cùng lõi
  quét đã kiểm thử ở bản Windows. Báo cáo ghi vào `<reports>/<công việc>/<yyyy-mm-dd_hhnnss>/`:
  `report.html|pdf|csv`, `security.html|csv`, `duplicates.html|csv`, `open-files.csv`, `run.log` (toàn bộ đầu ra), `run.ini`
  (bắt đầu, kết thúc, mã thoát).
- Một công việc chạy một lúc (hàng đợi), không làm nặng NAS. Có nút **Dừng**.
- **Chỉ đọc vùng dữ liệu**: chương trình chỉ ghi vào thư mục báo cáo và cấu hình. Trong Docker nên gắn dữ liệu ở chế độ `:ro`.
- Chỉ chọn được thư mục trong **vùng dữ liệu** (`--data` / `TFA_DATA`, mặc định `/data` nếu có) – cây chọn thư mục trên web
  cũng chỉ duyệt trong vùng này.

## Bảo mật giao diện web

- Một tài khoản quản trị. Mật khẩu băm **PBKDF2-HMAC-SHA1** (20.000 vòng, salt ngẫu nhiên) lưu ở `server.ini`;
  lần đầu đặt qua trang **Thiết lập lần đầu** hoặc biến `TFA_PASSWORD`.
- Phiên đăng nhập: cookie `HttpOnly` + `SameSite=Strict`, hết hạn sau 12 giờ; mọi thao tác (POST) có mã chống giả mạo (CSRF).
- File báo cáo chỉ phục vụ trong thư mục báo cáo (chặn `..`), CSV tải về dạng file đính kèm.
- Máy chủ chạy **HTTP**; truy cập từ ngoài mạng nội bộ hãy đặt sau **reverse proxy HTTPS** của NAS
  (Synology: *Control Panel › Login Portal › Advanced › Reverse Proxy*).

## Cài trên Synology (Container Manager)

1. Tạo thư mục `docker/tfolderaudit` trên NAS, chép `Dockerfile`, `docker-compose.yml` và mã nguồn (hoặc dùng image đã build).
2. Sửa `docker-compose.yml`: dòng `volumes` trỏ tới thư mục chia sẻ cần kiểm tra (`/volume1/<chia sẻ>:/data/<tên>:ro`),
   đổi `TFA_PASSWORD`.
3. *Container Manager › Project › Create* → chọn thư mục trên → **Build**. Mở `http://<NAS>:8080/`.
4. Thêm công việc, chọn thư mục, lịch, loại báo cáo → **Lưu**; bấm **Chạy ngay** để thử.

Nên thêm vào ô *Tham số dòng lệnh thêm*: `--exclude "#recycle;@eaDir;#snapshot"` để bỏ thùng rác và thư mục hệ thống của Synology.

## Docker (máy Linux bất kỳ)

```bash
docker build -t tfolderaudit .
docker run -d --name tfolderaudit -p 8080:8080 -e TFA_PASSWORD=doi-mat-khau-nay \
  -v /srv/congty:/data/congty:ro -v ./reports:/reports -v ./config:/config tfolderaudit
```

## Chạy trực tiếp (Windows Server / Linux)

```
tFolderAudit-cli --serve --port 8080 --data "D:\Shares" --reports "E:\BaoCao"
```

Biến môi trường: `TFA_PORT`, `TFA_DATA` (nhiều vùng cách nhau `;`), `TFA_REPORTS`, `TFA_CONFIG` (thư mục cấu hình cố định),
`TFA_PASSWORD`, `TFA_LANG` (`vi` / `en`). Trên Windows Server chạy như dịch vụ bằng Task Scheduler (*At startup*) hoặc NSSM.

## Giới hạn trên NAS / Linux

Những phần chỉ có trên Windows sẽ ghi chú trong báo cáo: phân quyền NTFS & Active Directory, BitLocker, Shadow Copy,
FSRM, chia sẻ SMB và file đang mở (Windows API). Trên NAS, báo cáo dung lượng, nhóm dữ liệu, file trùng lặp và phần lớn
kiểm tra bảo mật (file nguy hiểm, đường dẫn dài, tên lỗi, thư mục trống…) hoạt động đầy đủ.

## GĐ6c – dự kiến

- Đọc **ACL POSIX** (`system.posix_acl_access`), **NFSv4 ACL** (`system.nfs4_acl`) và **Synology ACL** (`synoacltool -get`)
  → ma trận phân quyền như bản Windows.
- Thuộc tính mở rộng (xattr) trong kiểm tra bảo mật.
- Gói cài **SPK** cho Synology Package Center (không cần Docker).
