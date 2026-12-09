# Cài tFolderAudit trên NAS

tFolderAudit bản máy chủ chạy ngay trên NAS. Bản này:

- quét thư mục chia sẻ theo lịch;
- lưu báo cáo trên NAS;
- cho xem báo cáo qua trình duyệt (giao diện web, có đăng nhập).

tFolderAudit **chỉ đọc** dữ liệu: không đổi tên, không xoá, không sửa quyền.

| NAS | Cách cài | File cần |
|---|---|---|
| Synology (DSM 7, x86_64) | Gói cài trực tiếp – Package Center | `tFolderAudit-x86_64-<phiên bản>.spk` |
| Synology (dòng ARM, có Container Manager) | Container Manager | `tfolderaudit-docker-x86_64.tar.gz` – chỉ máy x86_64 |
| QNAP (QTS / QuTS hero, x86_64) | Container Station | `tfolderaudit-docker-x86_64.tar.gz` + `deploy/qnap/docker-compose.yml` |
| TrueNAS SCALE 24.10 trở lên | Apps › Install via YAML | `tfolderaudit-docker-x86_64.tar.gz` + `deploy/truenas/docker-compose.yaml` |
| Unraid 6.12 / 7.x | Docker › mẫu (template) | `tfolderaudit-docker-x86_64.tar.gz` + `deploy/unraid/tfolderaudit.xml` |
| Máy Linux có Docker | `docker compose` | như QNAP / TrueNAS |

Yêu cầu chung:

- NAS chạy CPU **Intel / AMD (x86_64)**. Máy ARM chưa hỗ trợ.
- Mỗi lúc chỉ chạy một công việc quét (hàng đợi), không làm NAS nặng.
- TrueNAS CORE (FreeBSD) chưa hỗ trợ. Hãy cài bản Windows trên một máy trong mạng rồi quét thư mục chia sẻ qua SMB.

Sau khi cài, các bước dùng giống nhau ở mọi NAS – xem mục cuối **Sau khi cài**.

## Synology – gói SPK (khuyên dùng)

1. **Package Center › Manual Install** → chọn file `.spk`.
   - DSM sẽ báo "nhà phát hành không xác định". Chọn **Yes** để tiếp tục.
2. DSM 7 chạy gói bằng tài khoản riêng tên **tFolderAudit**. Cấp quyền đọc cho tài khoản này:
   - mở **Control Panel › Shared Folder** → chọn thư mục cần kiểm tra → **Edit › Permissions**;
   - chọn **System internal user** → tích **Read only** cho `tFolderAudit`;
   - làm lần lượt cho từng thư mục cần kiểm tra.
3. Mở `http://<NAS>:8090/`, hoặc bấm biểu tượng tFolderAudit trong menu chính.

Cấu hình và báo cáo nằm ở `/var/packages/tFolderAudit/var`.

## QNAP – Container Station

1. Cài **Container Station** từ App Center (nếu chưa có).
2. Nạp image:
   - mở **Container Station › Images › Import**;
   - chọn file `tfolderaudit-docker-x86_64.tar.gz`.
3. Tạo thư mục lưu báo cáo, ví dụ `Container/tfolderaudit/reports` và `Container/tfolderaudit/config`.
4. Mở **Applications › Create**, đặt tên `tfolderaudit`, rồi dán nội dung `deploy/qnap/docker-compose.yml`. Sửa:
   - dòng thư mục cần kiểm tra: `/share/CACHEDEV1_DATA/<thư mục chia sẻ>:/data/<tên>:ro`. Muốn kiểm tra nhiều thư mục thì thêm nhiều dòng.
     - Phải dùng **đường dẫn thật** `/share/CACHEDEV1_DATA/…`. Không dùng lối tắt `/share/<tên>`.
     - Ổ thứ hai là `CACHEDEV2_DATA`. Xem đúng đường dẫn ở File Station › Properties.
   - `TFA_PASSWORD`: mật khẩu quản trị ban đầu.
5. Bấm **Create**, rồi mở `http://<NAS>:8091/`.
   - Dùng cổng 8091 vì QTS đã chiếm cổng 8080 cho trang quản trị của NAS.

## TrueNAS SCALE – Apps

1. Tạo dataset lưu báo cáo, ví dụ `tank/apps/tfolderaudit`, trong đó có hai thư mục `reports` và `config`.
2. Chép file `tfolderaudit-docker-x86_64.tar.gz` lên NAS (qua SMB), rồi nạp image:
   - mở **System › Shell**;
   - chạy `sudo docker load -i /mnt/tank/<thư mục>/tfolderaudit-docker-x86_64.tar.gz`.
3. Mở **Apps › Discover Apps › ⋮ › Install via YAML**, đặt tên `tfolderaudit`, rồi dán nội dung `deploy/truenas/docker-compose.yaml`. Sửa:
   - dataset cần kiểm tra: `/mnt/<pool>/<dataset>:/data/<tên>:ro`;
   - đường dẫn `reports` / `config`;
   - `TFA_PASSWORD`.
4. Bấm **Save**, rồi mở `http://<NAS>:8080/`.

ACL NFSv4 của TrueNAS được đọc đầy đủ ở thẻ **Phân quyền**, gồm cả allow / deny và kế thừa.

## Unraid – Docker

1. Nạp image:
   - chép file `tfolderaudit-docker-x86_64.tar.gz` vào một thư mục chia sẻ;
   - mở **Terminal** (biểu tượng `>_`) và chạy `docker load -i /mnt/user/<thư mục>/tfolderaudit-docker-x86_64.tar.gz`.
2. Chép file mẫu `deploy/unraid/tfolderaudit.xml` vào `/boot/config/plugins/dockerMan/templates-user/my-tFolderAudit.xml`.
   - Cách dễ: mở thư mục chia sẻ `flash` từ máy tính, vào `config/plugins/dockerMan/templates-user/`.
3. Mở **Docker › Add Container › Template** → chọn **tFolderAudit**. Kiểm tra lại:
   - **Dữ liệu cần kiểm tra**: mặc định là `/mnt/user` (mọi thư mục chia sẻ), gắn chỉ đọc. Có thể thu hẹp, ví dụ `/mnt/user/CongTy`;
   - **Mật khẩu quản trị ban đầu**.
4. Bấm **Apply**. Sau đó bấm biểu tượng container › **WebUI**, hoặc mở `http://<NAS>:8080/`.

## Sau khi cài (mọi NAS)

1. **Đăng nhập** bằng mật khẩu ban đầu. Vào **Cài đặt** đổi mật khẩu, rồi xoá biến `TFA_PASSWORD` khỏi cấu hình container.
2. Vào **Công việc › Thêm**, chọn:
   - thư mục (chỉ duyệt được trong vùng dữ liệu đã gắn);
   - loại báo cáo: dung lượng, phân quyền, bảo mật, file trùng lặp…;
   - lịch: mỗi giờ / ngày / tuần / tháng;
   - số lần chạy giữ lại.

   Bấm **Chạy ngay** để chạy thử.
3. Báo cáo HTML / PDF / CSV xem và tải ở **Báo cáo**. Có thể bật gửi email trong **Cài đặt**.
4. **Pro**: dán mã kích hoạt ở **Cài đặt**. Với Docker còn có thể đặt biến `TFA_LICENSE` = mã dài `TFA1-…` hoặc đường dẫn file `.lic` (VD `/config/license.lic`).
5. Truy cập từ ngoài mạng nội bộ: đặt tFolderAudit sau **reverse proxy HTTPS** của NAS. Không mở cổng thẳng ra Internet.

### Cập nhật lên bản mới

- **Gói SPK**: Package Center › Manual Install với file `.spk` mới. Cấu hình và báo cáo được giữ nguyên.
- **Docker** (QNAP / TrueNAS / Unraid):
  1. nạp image mới bằng `docker load`, hoặc Import;
  2. tạo lại container: QNAP **Recreate** · TrueNAS **Update / Redeploy** · Unraid **Force update** hoặc **Apply**.

  Cấu hình và báo cáo nằm trong `/config` và `/reports` nên vẫn còn.

### Lưu ý

- Gắn dữ liệu ở chế độ **chỉ đọc** (`:ro`). tFolderAudit chỉ ghi vào thư mục báo cáo và cấu hình.
- **Tên người dùng ở thẻ Phân quyền**: các file mẫu đã gắn sẵn `/etc/passwd` và `/etc/group` của NAS. Nhờ đó báo cáo hiện tên thay cho mã số (uid / gid).
- Trên NAS **không có**: Active Directory, Auditing (SACL), BitLocker, Shadow Copy, FSRM, file đang mở. Đây là các tính năng riêng của Windows Server. Báo cáo sẽ ghi chú rõ phần nào không có.
- Thư mục hệ thống của NAS nên loại trừ khi quét: Synology `#recycle;@eaDir;#snapshot` · QNAP `@Recycle;.@__thumb;@Recently-Snapshot` · TrueNAS `.zfs` · Unraid `appdata;system` (nếu quét cả `/mnt/user`).
