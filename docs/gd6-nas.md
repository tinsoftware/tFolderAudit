# Giai đoạn 6 – Bản máy chủ (NAS · Docker · Windows Server)

tFolderAudit chạy như **một ứng dụng trên NAS** (Synology, QNAP, TrueNAS, Unraid, máy Linux bất kỳ có Docker)
hoặc như dịch vụ trên Windows Server: quét theo lịch, xem và tải báo cáo qua trình duyệt.

| | GĐ6a – lịch quét | GĐ6b – giao diện web | GĐ6c – quyền trên NAS |
|---|---|---|---|
| Trạng thái | **đã làm** | **đã làm** | **đã làm** (gói SPK x86_64) |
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

## Hướng dẫn cài cho người dùng

Từng bước theo NAS – Synology (SPK / Container Manager), **QNAP** (Container Station), **TrueNAS SCALE** (Install via YAML),
**Unraid** (mẫu Docker): `docs/cai-tren-nas.md` (EN `docs/nas-install.md`). File cài sẵn từng nền tảng ở `deploy/`
(`qnap/docker-compose.yml`, `truenas/docker-compose.yaml`, `unraid/tfolderaudit.xml`); image nạp sẵn
`tfolderaudit-docker-x86_64.tar.gz` (`docker load` / Import) – CI build cùng gói SPK (Artifacts *tFolderAudit-linux-nas*,
CI chạy thử đúng file TrueNAS). Gói gốc QNAP (QPKG) chưa làm – cần bộ công cụ QDK của QNAP.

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

## Phân quyền trên NAS / Linux (GĐ6c – chỉ đọc)

Ma trận phân quyền (`--perm`, thẻ Phân quyền) đọc quyền theo thứ tự:

| Nguồn | Ở đâu | Cách đọc |
|---|---|---|
| **Synology ACL** (kiểu Windows) | DSM – chạy bằng gói SPK trên NAS | `synoacltool -get` (r w x p d D a A R W c C o · cờ f d i n · level > 0 = kế thừa) |
| **NFSv4 ACL** | TrueNAS / ZFS, NFS 4 | xattr `system.nfs4_acl` – mặt nạ quyền NFSv4 trùng mã quyền NTFS, có allow / deny, kế thừa |
| **POSIX ACL** | ext4 / XFS / btrfs (`setfacl`) | xattr `system.posix_acl_access` – có tính `mask` |
| Chủ / nhóm / người khác | mọi hệ thống | `stat` (rwx) |

Tên người dùng & nhóm lấy từ `/etc/passwd`, `/etc/group` (thành viên nhóm phụ + nhóm chính). Tên từ NFSv4 / Synology ACL
không có trên máy quét (người dùng miền, LDAP của NAS) vẫn hiện đúng tên. Trong Docker, mã số người dùng (uid) của NAS
thường không có tên – nên chạy bằng gói SPK hoặc gắn `/etc/passwd:/etc/passwd:ro`, `/etc/group:/etc/group:ro` của NAS.

**Luồng dữ liệu phụ (ADS) trên NAS**: khi Windows ghi ADS vào thư mục chia sẻ Samba (`vfs_streams_xattr`), dữ liệu nằm trong
xattr `user.DosStream.<tên>:$DATA` – kiểm tra sâu (Bảo mật) phát hiện như trên Windows; các xattr `user.*` lạ khác cũng được liệt kê
(bỏ qua loại thông thường: DOSATTRIB, macOS, Synology, xdg).

## Gói Synology (SPK)

`sh scripts/spk/build.sh` → `pkg/tFolderAudit-x86_64-<phiên bản>.spk` (CI tự build, tải ở Artifacts *tFolderAudit-linux-nas*; Release mặc định chỉ bản Windows – Run workflow tích **all_platforms** thì lần đó kèm Linux, macOS, NAS).

1. *Package Center › Manual Install* → chọn file `.spk` (gói chưa ký – DSM hỏi xác nhận).
2. DSM 7 chạy gói bằng tài khoản riêng **tFolderAudit** (không phải root): vào *Control Panel › Shared Folder › Edit ›
   Permissions*, chọn *System internal user* → cấp **Read only** cho `tFolderAudit` ở các thư mục cần kiểm tra.
3. Mở `http://<NAS>:8090/` (hoặc biểu tượng trong menu chính), đặt mật khẩu quản trị, thêm công việc quét.

Vùng dữ liệu = các `/volume*`; cấu hình, báo cáo, nhật ký ở `/var/packages/tFolderAudit/var`.
Bản ARM (aarch64 – dòng j/play) dự kiến sau; hiện dùng Docker trên các NAS hỗ trợ Container Manager.

## Giới hạn trên NAS / Linux

Những phần chỉ có trên Windows sẽ ghi chú trong báo cáo: Active Directory, Auditing (SACL), BitLocker, Shadow Copy,
FSRM, chia sẻ SMB và file đang mở (Windows API). Trên NAS, báo cáo dung lượng, nhóm dữ liệu, file trùng lặp và phần lớn
kiểm tra bảo mật (file nguy hiểm, đường dẫn dài, tên lỗi, thư mục trống…) hoạt động đầy đủ.
