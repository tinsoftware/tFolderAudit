# tFolderAudit – Dung lượng & phân quyền thư mục

Công cụ **portable** cho IT hệ thống (Windows 7 / Server 2008 R2 trở lên, kể cả Windows Server Core qua dòng lệnh),
viết bằng **Lazarus / Free Pascal** – một file exe, không cần cài, không cần .NET / runtime.
Phát triển bởi **tinsoftware** · https://tinsoftware.net · tinsoftware89@gmail.com

> Gọi tắt khi trao đổi với AI: **tfa**. Giao diện, báo cáo, commit luôn ghi tên thật **tFolderAudit**.

## Giai đoạn 1 – Kiểm kê dung lượng (đã làm)

- **Quét ổ đĩa / thư mục / ổ mạng (`\\maychu\share`)** nhiều luồng (ổ cục bộ 4, ổ mạng 12 luồng), đường dẫn dài (`\\?\`),
  lấy cả *dung lượng trên đĩa*; không đi vào junction / symlink. Chạy **quyền Admin** → bật `SeBackupPrivilege`,
  đọc được cả thư mục bị chặn quyền (nút *Chạy quyền Admin* mở lại app bằng UAC).
- **Cây thư mục** kiểu TreeSize: sắp xếp theo mọi cột, thanh % so với thư mục cha, tuỳ chọn hiện file;
  thẻ **File lớn nhất** (1.000), **Theo loại file**, **Theo tuổi file**, **Không đọc được**.
- **Xoá**: Del = vào Thùng rác, Shift+Del = xoá vĩnh viễn (có hỏi lại, kết quả tự cập nhật không cần quét lại).
- **Menu chuột phải**: mục riêng của tFolderAudit (Mở, Hiện trong Explorer, Sao chép đường dẫn, Quét thư mục này,
  Quét lại nhánh, Xuất báo cáo thư mục này, CMD / PowerShell tại đây, Xoá…) **+ chính menu chuột phải của Windows Explorer**
  (Mở bằng, Gửi tới, 7-Zip, quét virus, Thuộc tính…). Shift + chuột phải: thêm lệnh mở rộng như Explorer.
- **Đơn vị báo cáo** (phòng ban, dự án…): chọn thư mục ở bất kỳ cấp nào làm "khoá" của báo cáo – VD thư mục gốc có
  `A` (`A1`, `A2`, `A3`), `B`, `C` thì khai `A\*;B;C` → báo cáo 5 đơn vị A1, A2, A3, B, C (+ dòng *Phần còn lại* để tổng = 100%).
  Chuột phải thư mục › *Đặt làm đơn vị báo cáo* / *Đặt các thư mục con làm đơn vị*; xem trước ở thẻ **Đơn vị báo cáo**.
- **Báo cáo theo bộ hồ sơ tuỳ chỉnh** (*Chi tiết cho IT*, *Tóm tắt cho lãnh đạo*, *Dọn dẹp & lưu trữ*, *Theo phòng ban* + tự tạo):
  chọn phần báo cáo, số cấp cây, top N, ngưỡng file cũ, ngưỡng cảnh báo ổ đầy, tên đơn vị, người lập, logo, khổ PDF.
- **Xuất HTML / PDF / CSV** – PDF tạo trực tiếp (nhúng phông Chakra Petch + Exo 2 đủ dấu tiếng Việt),
  không cần trình duyệt hay máy in ảo.

## Giai đoạn 2 – Phân quyền (đang làm – đã có ma trận qua dòng lệnh)

**Ma trận phân quyền** người dùng × thư mục (chỉ đọc – không bao giờ sửa quyền), kế hoạch ở `docs/gd2-phan-quyen.md`:

- Đọc danh sách quyền NTFS (DACL), biết quyền **đặt trực tiếp** hay **kế thừa**, thư mục **chặn kế thừa**.
- **Level**: thư mục gốc = level 1, con = level 2…; ô tô màu theo **level nguồn** (nơi quyền được đặt), màu tuỳ chỉnh được.
  Chọn độ sâu chung và **độ sâu riêng từng nhánh**; thư mục con bị ẩn hiện ở dòng "Bao gồm".
- Mã quyền **R** (chỉ đọc) / **RW** (đọc & ghi), thêm **`*`** khi khác quyền chuẩn (quyền đặc biệt, Deny một phần,
  không áp dụng cho file…) kèm bảng chi tiết; **✕** = bị từ chối.
- **Theo người dùng**: tự mở nhóm thành thành viên (nhóm cục bộ / BUILTIN, nhóm Active Directory lồng nhau qua LDAP),
  ô có quyền qua nhóm hiện số chú thích. Everyone / Authenticated Users / Users / Domain Users để riêng ở hàng đầu.
  Ẩn tài khoản quản trị / hệ thống (bật lại bằng `--show-admins`). SID mồ côi, tài khoản đã khoá được ghi chú.
- **Ánh xạ họ tên**: lấy displayName / department từ AD, hoặc file CSV `tài khoản;họ tên;phòng ban` (ưu tiên CSV).
- Xuất HTML (bố cục "bảng" như mẫu Excel – bố cục là trình cắm, sẽ thêm kiểu khác) và CSV dạng dọc để lọc / pivot.

Sắp tới: thẻ Phân quyền trong giao diện, Excel có màu, PDF, ngoại lệ & rủi ro, so sánh giữa các lần kiểm tra.

## Phím tắt

F5 quét (đang chọn thư mục con → quét lại nhánh) · Esc dừng · Del / Shift+Del xoá · Enter mở · Ctrl+C sao chép đường dẫn ·
Ctrl+E xuất báo cáo · phím Menu / Shift+F10 menu chuột phải.

## Dòng lệnh (Task Scheduler, Server Core)

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf"
tFolderAudit-cli.exe --scan D:\ --html "D:\BaoCao\{host}_{name}_{date}.html" --csv "D:\BaoCao\{name}.csv" --exclude "node_modules;.git"
tFolderAudit-cli.exe --scan "\\fs01\Data" --units "Ke toan;Kinh doanh\*;Du an\2026\*" --pdf "D:\BaoCao\{name}_phongban.pdf" --csv "D:\BaoCao\{name}.csv"
tFolderAudit-cli.exe --list-profiles
tFolderAudit-cli.exe --perm "\\fs01\Data" --depth 3 --depth-at "Ke toan=4" --usermap users.csv --html "D:\BaoCao\phanquyen_{name}_{date}.html" --csv "D:\BaoCao\phanquyen.csv"
```

Ma trận phân quyền: `--perm` `--depth` `--depth-at` `--usermap` `--colors "1=#FCA5A5;2=#93C5FD"` `--show-admins` `--title` `--html` `--csv`.

Tuỳ chọn quét dung lượng: `--profile` `--html` `--pdf` `--csv` `--units` `--threads` `--exclude` `--list-profiles` `--help` `--version`.
Có đơn vị báo cáo và `--csv` thì ghi thêm `<tên>_units.csv`.
Mẫu tên file `{name}` `{date}` `{time}` `{host}`. Mã thoát: 0 xong · 1 lỗi · 2 sai tham số.
`tFolderAudit.exe --scan …` (bản giao diện) cũng chạy được, nhưng trong CMD phải dùng `start /wait` mới chờ xong –
trong script nên dùng `tFolderAudit-cli.exe`.

## Portable & dữ liệu

- Nếu thư mục chứa exe ghi được (và không nằm trong Program Files): cài đặt `tFolderAudit.ini` + hồ sơ `profiles\*.ini`
  lưu **ngay cạnh exe** (mang theo USB được). Ngược lại lưu ở `%APPDATA%\tinsoftware\tFolderAudit`.
- Quét hoàn toàn trên máy, **không gửi** tên file, đường dẫn hay báo cáo lên mạng. Báo cáo HTML chỉ tải phông từ Google Fonts
  khi mở (không có mạng thì dùng phông hệ thống).

## Build

Cần Lazarus 3.x (kèm FPC 3.2.2, gói `laz.virtualtreeview_package` có sẵn trong Lazarus).

```bash
lazbuild tfa.lpi                                    # bin/tFolderAudit(.exe) – bản giao diện
fpc -O2 -dTFA_CONSOLE -Fusrc -FUlib/cli -FEbin tfacli.lpr   # bản dòng lệnh → bin/tfacli(.exe), đổi tên thành tFolderAudit-cli.exe
```

- Build chéo Windows từ Linux: `lazbuild --os=win64 --cpu=x86_64 --ws=win32 tfa.lpi` (cần FPC RTL / packages cho win64).
- GitHub Actions `.github/workflows/build.yml` build trên Windows thật, chạy thử dòng lệnh, chụp ảnh giao diện,
  tải `tFolderAudit-win64.zip` ở mục Artifacts.
- Tài nguyên (biểu tượng Lucide, logo, phông) đóng gói sẵn trong `assets/tfa_assets.res`; dựng lại bằng
  `scripts/build-assets.sh` (cần python3 + cairosvg + pillow, npm, lazres).
- Ảnh giao diện tự động: biến môi trường `TFA_DEMO=units|files|types|ages|denied|perm|export|profiles|about` – quét xong tự mở thẻ / hộp thoại.

## Cấu trúc

| File | Nội dung |
|---|---|
| `tfa.lpr`, `tfa.lpi` | Bản giao diện (có `--scan` thì chạy dòng lệnh) |
| `tfacli.lpr` | Bản dòng lệnh console |
| `src/tfa_scan.pas` | Quét nhiều luồng (Win32: `GetFileInformationByHandleEx`, fallback `FindFirstFileExW`) |
| `src/tfa_model.pas` | Cây thư mục, tổng cộng, xoá / quét lại nhánh |
| `src/tfa_report.pas` | Số liệu báo cáo, nhận xét & khuyến nghị, CSV |
| `src/tfa_html.pas`, `src/tfa_pdf.pas` | Báo cáo HTML / PDF |
| `src/tfa_profiles.pas` | Hồ sơ báo cáo, cài đặt, chế độ portable |
| `src/tfa_main.pas` | Cửa sổ chính |
| `src/tfa_shellmenu.pas` | Menu chuột phải (mục riêng + menu Windows qua `IContextMenu`) |
| `src/tfa_exportform.pas`, `src/tfa_profileform.pas`, `src/tfa_aboutform.pas` | Hộp thoại |
| `src/tfa_ui.pas`, `src/tfa_brand.pas` | Thương hiệu tinsoftware: màu, phông, biểu tượng Lucide, nút, thanh đầu |
| `src/tfa_sys.pas` | Quyền Admin, ổ đĩa, Thùng rác, Explorer / CMD |
| `src/tfa_cli.pas` | Chế độ dòng lệnh |
| `src/tfa_acl.pas` | Đọc quyền (chỉ đọc): DACL, tên tài khoản, thành viên nhóm cục bộ, LDAP Active Directory; POSIX trên Linux / macOS |
| `src/tfa_perm.pas` | Ma trận phân quyền: level nguồn, quyền hiệu lực, mã R / RW / `*`, ánh xạ họ tên, CSV |
| `src/tfa_permhtml.pas` | Xuất HTML ma trận – bố cục đăng ký được (hiện có: `bang`) |

Phông Chakra Petch, Exo 2 – SIL Open Font License (`assets/fonts/OFL-*.txt`) · biểu tượng Lucide – ISC.
