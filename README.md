# tFolderAudit – Dung lượng & phân quyền thư mục

Công cụ **portable** cho IT hệ thống (Windows 7 / Server 2008 R2 trở lên, kể cả Windows Server Core qua dòng lệnh),
viết bằng **Lazarus / Free Pascal** – một file exe, không cần cài, không cần .NET / runtime.
Phát triển bởi **tinsoftware** · https://tinsoftware.net · tinsoftware89@gmail.com
Trang giới thiệu: https://tinsoftware.net/app/tfolderaudit (link ngắn `F.tinsoftware.net`) · bản web (quét dung lượng ngay trên trình duyệt, thư mục `web/`): https://tfolderaudit.tinsoftware.net – chưa công khai

## Tải về & chạy

1. Tải bản phát hành mới nhất (link cố định, không cần đăng nhập):
   **https://github.com/tinsoftware/tFolderAudit-releases/releases/latest/download/tFolderAudit-win64.zip**
   (trang phát hành: https://github.com/tinsoftware/tFolderAudit-releases/releases/latest – repo công khai chỉ chứa bản phát hành).
2. Bản thử nghiệm theo từng lần đẩy mã: tab **Actions** → lần chạy có dấu ✓ → mục **Artifacts** → **tFolderAudit-win64**
   (cần đăng nhập GitHub; giữ 90 ngày).
3. Giải nén vào một thư mục bất kỳ (VD `D:\Tools\tFolderAudit` hoặc USB) → chạy **`tFolderAudit.exe`**. Không cần cài.
   Windows SmartScreen có thể hỏi vì file chưa ký số: *More info* → *Run anyway*.
4. **Tự cập nhật** (Windows, Linux): khi mở app (cách lần trước ≥ 6 giờ) app hỏi có bản mới không (chỉ số phiên bản, không gửi dữ liệu) – lần lượt 3 nguồn:
   GitHub *tFolderAudit-releases* → GitHub *tFolderAudit* → `tinsoftware.net/tFolderAudit-update.json` →
   **tự tải ở nền** (kiểm tra SHA-256, thay file cạnh exe; cài đặt & hồ sơ giữ nguyên) → chờ quét xong →
   hộp đếm ngược 10 giây rồi **tự khởi động lại** (*Khởi động lại ngay* / *Để sau* = dùng bản mới từ lần mở sau).
   Tải lỗi thì hiện hộp thoại ghi chú phát hành (*Mở trang tải* · *Bỏ qua bản này* · *Để sau*). Tắt tự cập nhật ở hộp thoại đó;
   kiểm tra tay ở **Giới thiệu › Kiểm tra bản mới**; dòng lệnh `tFolderAudit-cli.exe --check-update` (mã thoát 10 = có bản mới), `--update` tự tải & thay file (máy chủ Windows, Task Scheduler).
   **Linux** (giao diện): bản `.tar.gz` / `./install.sh` tự tải & thay file ở nền như Windows; bản `.deb` (`/opt/tfolderaudit`)
   hỏi trước rồi cài bằng `pkexec apt-get install` (hệ thống hiện hộp mật khẩu quản trị) và mở lại app.
   Máy chủ / NAS / Docker, macOS chỉ báo, cập nhật bằng gói / image mới.
4. Trên máy chủ / Server Core / Task Scheduler dùng **`tFolderAudit-cli.exe`** (xem *Dòng lệnh*).
5. **Linux (Ubuntu / Debian)** – giao diện dùng **GTK2**, Ubuntu 24.04+ không cài sẵn:
   - Gói **`tfolderaudit_<phiên bản>_amd64.deb`** (khuyên dùng): `sudo apt install ./tfolderaudit_1.0.10_amd64.deb` – apt tự cài GTK2,
     có biểu tượng trong menu ứng dụng, lệnh `tfolderaudit` / `tfolderaudit-cli`.
   - Gói **`tFolderAudit-linux-x86_64.tar.gz`** (chạy tại chỗ): giải nén → `./tFolderAudit.sh` (thiếu GTK2 thì báo lệnh cài,
     mở trong Terminal thì hỏi cài luôn) hoặc `./install.sh` (cài cho người dùng hiện tại vào menu, không cần sudo).
     Cài GTK2 bằng tay: `sudo apt install libgtk2.0-0t64` (Ubuntu 22.04 trở về trước: `libgtk2.0-0`) · Fedora `gtk2` · Arch `gtk2`.
   - Đóng gói: `sh scripts/linux/build.sh <phiên bản> <thư mục ra>` (cần `bin/tFolderAudit` GTK2 + `bin/tfacli`). Phát hành lại riêng
     bản Linux: Actions › Run workflow, thẻ `v<phiên bản>` + tích **linux_only**.

Kiểm tra phân quyền: chạy trên **máy trong domain** bằng tài khoản có quyền đọc thư mục (Run as administrator để đọc được
cả thư mục bị chặn). Có thể chạy từ máy trạm trỏ tới `\\maychu\share`, không bắt buộc chạy trên máy chủ file / máy AD.

> Gọi tắt khi trao đổi với AI: **tfa**. Giao diện, báo cáo, commit luôn ghi tên thật **tFolderAudit**.

## Giai đoạn 1 – Kiểm kê dung lượng (đã làm)

- **Quét ổ đĩa / thư mục / ổ mạng (`\\maychu\share`)** nhiều luồng (ổ cục bộ 4, ổ mạng 12 luồng), đường dẫn dài (`\\?\`),
  lấy cả *dung lượng trên đĩa*; không đi vào junction / symlink. Chạy **quyền quản trị (Admin)** → bật `SeBackupPrivilege`,
  đọc được cả thư mục bị chặn quyền (nút *Chạy quyền quản trị* mở lại app bằng UAC).
- **Cây thư mục** kiểu TreeSize: sắp xếp theo mọi cột, thanh % so với thư mục cha, tuỳ chọn hiện file;
  thẻ **File lớn nhất** (1.000), **Theo loại file**, **Theo tuổi file**, **Không đọc được**.
- **Cài đặt** (nút bánh răng trên thanh tiêu đề, Ctrl+,): mọi tuỳ chọn ở một bảng, đổi là áp dụng ngay – hiển thị cây
  & danh sách, bản đồ dung lượng, % / đơn vị / số thập phân, menu chuột phải (gọn / mở rộng, menu Windows, Explorer),
  thư mục luôn bỏ qua khi quét, tự cập nhật. Menu **Hiển thị** của từng thẻ vẫn giữ các tuỳ chọn nhanh.
- **Xuất từng thẻ như đang hiển thị** (nút *Xuất báo cáo* ▸, Ctrl+Shift+E, hoặc chuột phải tiêu đề cột): PDF / HTML / CSV
  (Excel) đúng các cột đang hiện, thứ tự cột, sắp xếp, bộ lọc và các nhánh cây đang mở; PDF trình bày theo hồ sơ báo cáo.
  Báo cáo đầy đủ theo hồ sơ vẫn là Ctrl+E.
- **Xuất sơ đồ cây thư mục** (chuột phải thư mục › *Xuất sơ đồ cây thư mục…*, hoặc *Xuất báo cáo* ▸ *Sơ đồ cây thư mục*):
  văn bản như lệnh `tree` của Windows – ký tự ASCII (`tree /A`) hoặc ký tự kẻ khung, gồm cả file (`tree /F`), giới hạn số cấp,
  ghi dung lượng, sắp theo tên / lớn trước; xem trước, sao chép, lưu `.txt` (UTF-8). Dòng lệnh: `--tree-txt <file>`
  (`--tree-files`, `--tree-depth <n>`, `--tree-size`, `--tree-by-size`, `--tree-unicode`).
- **Xoá**: Del = vào Thùng rác, Shift+Del = xoá vĩnh viễn (có hỏi lại, kết quả tự cập nhật không cần quét lại).
- **Menu chuột phải**: mục riêng của tFolderAudit (Mở, Hiện trong Explorer, Sao chép đường dẫn, Quét thư mục này,
  Quét lại nhánh, Xuất báo cáo thư mục này, CMD / PowerShell tại đây, Xoá…) **+ chính menu chuột phải của Windows Explorer**
  (Mở bằng, Gửi tới, 7-Zip, quét virus, Thuộc tính…). Shift + chuột phải: thêm lệnh mở rộng như Explorer.
- **Nhóm dữ liệu** (phòng ban, dự án…): chọn thư mục ở bất kỳ cấp nào làm "khoá" của báo cáo – VD thư mục gốc có
  `A` (`A1`, `A2`, `A3`), `B`, `C` thì khai `A\*;B;C` → báo cáo 5 nhóm dữ liệu A1, A2, A3, B, C (+ dòng *Phần còn lại* để tổng = 100%).
  Chuột phải thư mục › *Đặt làm nhóm dữ liệu* / *Đặt các thư mục con làm nhóm dữ liệu*; xem trước ở thẻ **Nhóm dữ liệu**.
  **Nhóm dữ liệu lồng nhau** (VD chọn cả `Ke toan` và `Ke toan\Hoa don`): tự nhận diện, mặc định **trừ dung lượng nhóm con
  khỏi nhóm cha** – mỗi byte chỉ tính cho một nhóm dữ liệu, tổng các dòng = 100% (ghi chú "không gồm / đã trừ khỏi" trên báo cáo,
  nhóm, bảng chéo, so sánh đều nhất quán). Bỏ chọn *Trừ nhóm con khỏi nhóm cha* (thẻ Nhóm dữ liệu / hồ sơ, `--units-gross`)
  để nhóm cha tính cả thư mục như Properties của Windows.
  Hồ sơ báo cáo có **lưới ánh xạ** *Thư mục → Tên hiển thị → Nhóm* (chọn thư mục bằng nút **…** trong ô hoặc
  **Chọn thư mục…** – chọn nhiều từ cây; tên hiển thị tự lấy theo tên thư mục) (VD `Ke toan` → *Phòng Kế toán* → *Khối Văn phòng*);
  các nhóm dữ liệu cùng nhóm được gom thêm một bảng. Dòng lệnh: `Ke toan = Phòng Kế toán | Khối Văn phòng;Kinh doanh\*`.
- **Phân tích nhiều chiều**: bảng chéo nhóm dữ liệu (hoặc thư mục cấp 1) × nhóm loại file và × tuổi file, tô màu theo mức.
- **Cỡ chữ** chỉnh được (nút **Aa** trên thanh đầu, 90–175 %, mặc định 110 %).
- **So sánh giữa các lần quét**: mỗi lần quét xong lưu một bản tóm tắt nhỏ (`history\`, giữ 60 lần / thư mục) →
  thẻ Nhóm dữ liệu có cột *So với lần trước*, báo cáo có phần tăng / giảm, thư mục mới / mất. Tắt lưu: `--no-history`.
- **Báo cáo theo bộ hồ sơ tuỳ chỉnh** (*Chi tiết cho IT*, *Tóm tắt cho lãnh đạo*, *Dọn dẹp & lưu trữ*, *Theo phòng ban* + tự tạo):
  chọn phần báo cáo, số cấp cây, top N, ngưỡng file cũ, ngưỡng cảnh báo ổ đầy, tên đơn vị, người lập, logo, khổ PDF.
- **Thông tin báo cáo** (hồ sơ báo cáo › *Số hiệu, ngày…*; thẻ Phân quyền › *Thông tin báo cáo…*; dòng lệnh `--subtitle`,
  `--doc-no`, `--report-date`, `--date-style`, `--to`, `--classif`, `--org`, `--author`, `--footer`, `--hide-tech`) –
  tiêu đề, phụ đề / kỳ báo cáo, số hiệu, ngày báo cáo (tự nhập hoặc theo ngày quét, 3 kiểu: `03/12/2026 07:36`,
  `03/12/2026`, `Ngày 03 tháng 12 năm 2026`), kính gửi, mức độ mật (Nội bộ / Hạn chế / Mật – ghi ở đầu mỗi trang PDF),
  đơn vị, người lập, chân trang; tuỳ chọn ẩn thông tin kỹ thuật (máy, tài khoản chạy, thời gian quét).
  Mẫu trong các ô chữ: `{name}` tên thư mục, `{date}`, `{day}`, `{month}`, `{quarter}`, `{year}`, `{host}` –
  VD tiêu đề "Báo cáo dung lượng tháng {month}/{year}", số hiệu "BC-{year}-01/CNTT" tự đổi theo lần quét.
- **Báo cáo sạch** (PRO; hồ sơ báo cáo › *Báo cáo sạch*; thẻ Phân quyền › ô *Báo cáo sạch*; dòng lệnh `--clean`) –
  file xuất không ghi tên, logo, khẩu hiệu, chân trang, metadata của tFolderAudit; vẫn giữ logo & tên đơn vị của bạn,
  chân trang chỉ còn "Lập lúc …". Dùng khi nộp báo cáo cho lãnh đạo / khách hàng như tài liệu của nhóm dữ liệu.
- **Xuất HTML / PDF / CSV** – PDF tạo trực tiếp (nhúng phông Chakra Petch + Exo 2 đủ dấu tiếng Việt),
  không cần trình duyệt hay máy in ảo.

## Giai đoạn 2 – Phân quyền (đang làm – đã có thẻ Phân quyền & dòng lệnh)

**Ma trận phân quyền** người dùng × thư mục (chỉ đọc – không bao giờ sửa quyền), kế hoạch ở `docs/gd2-phan-quyen.md`:

- Đọc danh sách quyền NTFS (DACL), biết quyền **đặt riêng** (explicit) hay **kế thừa**, thư mục **tắt kế thừa**.
- **Level**: thư mục gốc = level 1, con = level 2…; ô tô màu theo **level nguồn** (nơi quyền được đặt), màu tuỳ chỉnh được.
  Chọn độ sâu chung và **độ sâu riêng từng nhánh**; thư mục con bị ẩn hiện ở dòng "Bao gồm".
- Mã quyền **theo chuẩn icacls**: **F** Toàn quyền (Full control) · **M** Sửa (Modify) · **RX** Đọc & thực thi (Read & execute) ·
  **R** Đọc (Read) · **W** Ghi (Write), ghép như icacls (`RX,W`); thêm **`*`** khi có quyền đặc biệt (Special permissions),
  Deny một phần, không áp dụng cho file… kèm bảng chi tiết; **✕** = bị từ chối (Deny).
- **Nhóm mã tự đặt** (Hiển thị › *Nhóm mã quyền tự đặt…*, lưu theo hồ sơ phân quyền; dòng lệnh `--codes`): gom mã icacls cho
  dễ đọc, VD `R1 = R / RX : Chỉ đọc` · `RW = M / F : Đọc ghi`. Tên nhóm **không được trùng mã icacls** (N, F, M, RX, R, W, D, RD,
  WD…); mỗi mã chỉ thuộc một nhóm. Chỉ đổi cách hiển thị – kiểm tra và lịch sử luôn dùng mã icacls. Khi xuất chọn **Chuẩn icacls**
  hoặc **Nhóm tự đặt**; báo cáo theo nhóm tự đặt luôn ghi rõ mỗi nhóm gồm mã icacls nào (CSV thêm cột mã icacls).
- **Theo người dùng**: tự mở nhóm thành thành viên (nhóm cục bộ / BUILTIN, nhóm Active Directory lồng nhau qua LDAP),
  ô có quyền qua nhóm hiện số chú thích. Everyone / Authenticated Users / Users / Domain Users để riêng ở hàng đầu.
  Ẩn tài khoản quản trị / hệ thống (bật lại bằng `--show-admins`). SID mồ côi, tài khoản bị vô hiệu hoá (disabled) được ghi chú.
- **Ánh xạ họ tên**: lấy displayName / department từ AD, hoặc file CSV `tài khoản;họ tên;phòng ban` (ưu tiên CSV).
- **Thẻ Phân quyền** trong giao diện: 3 chế độ xem *Ma trận* · *Ngoại lệ & rủi ro* · *Thay đổi*; lưới ma trận tô màu level, chọn độ sâu / nhánh riêng, CSV họ tên, đổi màu, xem chi tiết ô.
- **Thao tác trực quan trên ma trận**: tiêu đề thư mục có **▸N** = còn N thư mục con chưa hiện → **nhấp đúp** để xem sâu
  thêm 1 level; **chuột phải** tiêu đề: thu gọn nhánh, bỏ độ sâu riêng, đưa thư mục ra ngoài phạm vi, mở thư mục (ô
  *Nhánh riêng* tự cập nhật – vẫn gõ tay được, VD `Kế toán=4`). Nhấp đúp ô **họ tên / phòng ban** để sửa tại chỗ
  (Tab sang ô kế, Enter xong) → **Lưu họ tên** ghi vào file ánh xạ CSV (giữ các dòng cũ; mỗi bộ phận / máy chủ có thể dùng
  file riêng). Chuột phải tài khoản › **ngoài phạm vi kiểm tra** (VD tài khoản dịch vụ sao lưu).
- **Ngoài phạm vi kiểm tra** (thư mục cả nhánh con / tài khoản): không đưa vào ma trận, rủi ro, so sánh; báo cáo HTML /
  Excel luôn ghi rõ dòng *"Ngoài phạm vi kiểm tra: …"* để người đọc biết phạm vi (chuẩn kiểm toán). Nút **Ngoài phạm vi (N)**
  để đưa trở lại. Dòng lệnh `--skip-dirs` / `--skip-users`. Đổi độ sâu / phạm vi không bị báo nhầm là "thay đổi".
- **Hồ sơ phân quyền** (ô *Hồ sơ* đầu thanh công cụ, nút ⋯: lưu thành / đổi tên / xoá / đặt lại cách xem): mỗi hồ sơ ghi nhớ
  độ sâu, nhánh riêng, ánh xạ họ tên, ngoài phạm vi, màu, thông tin báo cáo **và cách hiển thị** – lưu ở `perm_profiles.ini`
  cạnh exe (portable). Mỗi bộ phận / máy chủ có thể dùng một hồ sơ riêng.
- **Sắp xếp, đổi vị trí, tạm ẩn** (chỉ thay đổi cách xem, không ảnh hưởng ảnh chụp quyền / so sánh):
  - Tài khoản: chuột phải › lên / xuống / lên đầu / xuống cuối (**Alt+↑/↓**), tạm ẩn; nhấp tiêu đề cột *Tài khoản* / *Họ tên*
    để sắp xếp. Thứ tự tự đặt được ưu tiên, nhóm chung vẫn ở đầu khi chưa tự đặt.
  - Thư mục: chuột phải tiêu đề › sang trái / phải / đầu / cuối trong cùng thư mục cha (**Alt+←/→**), tạm ẩn cả nhánh;
    nút **Sắp xếp & ẩn** › A→Z / Z→A, hiện lại mục đã ẩn, ẩn / hiện cột *Họ tên*, *Phòng ban*, *Ghi chú*.
  - Mục tạm ẩn khác *ngoài phạm vi kiểm tra*: vẫn được kiểm tra, chỉ không hiển thị / không xuất; thanh trạng thái ghi số mục đang ẩn.
- **Ô cột "chính thư mục"**: cột của thư mục cha (VD gốc `D`) không có thư mục cấp dưới ở dải tiêu đề → ô dải được tô màu level
  của chính nó và ghi `↳ D` (cột này là quyền trên **chính thư mục** đó, không phải thư mục con).
- **Tuỳ chỉnh khi xuất** (HTML / Excel / CSV): *Như đang hiển thị* hoặc *Đầy đủ*; chọn cột, từng tài khoản, từng thư mục
  (chọn / bỏ cả nhánh), phần đi kèm (chú giải, ghi chú nhóm, thay đổi, rủi ro, chi tiết, dữ liệu); *Ghi nhớ vào hồ sơ phân quyền*.
- **Ngoại lệ & rủi ro** (chuẩn kiểm toán, có khuyến nghị): nhóm chung (Everyone, Users, Domain Users…) có quyền ghi ·
  cấp quyền trực tiếp cho người dùng (trái chuẩn AGDLP) · Toàn quyền cho tài khoản thường · SID mồ côi · tài khoản bị vô hiệu hoá
  vẫn còn quyền · Deny · danh sách quyền sai thứ tự · chủ sở hữu là tài khoản cá nhân · tắt kế thừa · không đọc được quyền.
- **So sánh giữa các lần kiểm tra**: mỗi lần lập ma trận lưu ảnh chụp quyền trên máy (`history\*.tps`) → quyền mới cấp
  (viền vàng), bị thu hồi, đổi kiểu quyền, tài khoản mới (tô vàng như bảng tay) / không còn, thư mục mới tắt kế thừa.
- Họ tên tài khoản cục bộ (máy chủ file không vào domain / không tra AD) lấy qua `NetUserGetInfo` – chỉ đọc.
- **Xuất Excel (.xlsx) có màu**: sheet *Ma trận* (giống bảng HTML, cố định tiêu đề, bộ lọc theo cột, in A3 ngang vừa trang),
  *Chú giải*, *Rủi ro*, *Thay đổi*, *Chi tiết* (ô `*` / ✕, lỗi đọc quyền), *Dữ liệu* dạng dọc để lọc / PivotTable.
- Xuất HTML (bố cục "bảng" như mẫu Excel – bố cục là trình cắm, sẽ thêm kiểu khác) và CSV dạng dọc để lọc / pivot.
- **Ma trận phân quyền kèm dung lượng**: quét dung lượng **cùng thư mục gốc** (nút QUÉT) rồi LẬP MA TRẬN (thứ tự nào cũng được)
  → dưới tên từng thư mục ở tiêu đề ghi **dung lượng cả nhánh**; xuất HTML / Excel / CSV giữ nguyên (CSV thêm cột dung lượng byte,
  HTML thêm ô *Dung lượng thư mục gốc*). Bật/tắt ở *Sắp xếp & ẩn › Cột* và hộp Xuất…; dòng lệnh `--perm <thư mục> --with-size`.

### Phạm vi báo cáo & nhóm dữ liệu

- **Nhóm dữ liệu** (bảng ánh xạ trong hồ sơ báo cáo): thư mục → **tên hiển thị** → nhóm – cách gom & gọi tên dữ liệu.
- **Phạm vi báo cáo** (hồ sơ báo cáo, dòng lệnh `--scope all|units`):
  - *Toàn bộ thư mục đã quét* – như bản quét, có thể thêm dòng "Phần còn lại" để bảng nhóm dữ liệu cộng đủ 100%.
  - *Chỉ các nhóm dữ liệu đã ánh xạ* – mọi mục (tóm tắt, cây thư mục, thư mục / file lớn, loại / tuổi file, nhận xét, so sánh,
    dung lượng & phân quyền) chỉ tính trên thư mục các nhóm dữ liệu; đường dẫn ghi theo tên hiển thị (`Phòng Kế toán › Hợp đồng`);
    mục **Phạm vi báo cáo** ghi rõ số nhóm dữ liệu và **dòng đối chiếu** *"Ngoài phạm vi báo cáo: … – không phân tích"* (chuẩn kiểm toán:
    nêu rõ phạm vi & phần loại trừ); bảng nhóm dữ liệu → thư mục thật ẩn khi bật *Ẩn chi tiết kỹ thuật*.
  - Mặc định: *Theo phòng ban*, *Tóm tắt cho lãnh đạo* = chỉ các nhóm dữ liệu; *Chi tiết cho IT*, *Dọn dẹp & lưu trữ* = toàn bộ.
  - Chỉ áp cho báo cáo xuất ra – màn hình sau khi quét vẫn hiện đầy đủ.

### Trình bày báo cáo & xem trước

- Mỗi hồ sơ báo cáo có nút **Trình bày…** (trong *Hồ sơ báo cáo* và *Xuất báo cáo*): phông tiêu đề / nội dung (Chakra Petch,
  Exo 2 có sẵn; Arial, Calibri, Segoe UI, Tahoma, Verdana, Times New Roman, Cambria lấy trên máy), cỡ chữ nội dung / tiêu đề mục /
  bảng, giãn dòng, khổ giấy A4 / A3 / A5 / Letter, dọc / ngang, lề, màu chủ đạo, bảng kẻ sọc, số trang. PDF nhúng phông –
  người nhận không cần cài. HTML dùng cùng phông, cỡ chữ, màu và khổ in (`@page`).
- **Xem trước trực tiếp** bên phải hộp thoại *Trình bày* và *Xuất báo cáo* (dựng đúng như PDF, đổi hồ sơ / thiết lập là
  cập nhật; phóng to / Vừa khung; *Mở trên trình duyệt* = bản HTML). Phần phân quyền của báo cáo kết hợp chỉ lập khi xuất.
- *Xuất ma trận phân quyền* cũng có xem trước bên phải: bảng ma trận theo cột / hàng / thư mục / các phần đang chọn
  (bản rút gọn nếu quá nhiều cột) + *Mở trên trình duyệt*.

### Tách báo cáo theo nhóm dữ liệu (gửi riêng từng phòng ban)

*Xuất báo cáo* › **Tách theo nhóm dữ liệu** (dòng lệnh `--split unit|group`): một lần quét xuất ra
**mỗi nhóm dữ liệu (hoặc mỗi khối) một báo cáo riêng** – phạm vi chỉ gồm thư mục của nhóm dữ liệu đó (kèm các nhóm con nằm
bên trong), đủ các mục của hồ sơ: dung lượng, cây thư mục, loại / tuổi file, so sánh, **dung lượng & phân quyền của riêng
nhóm dữ liệu** – cộng **báo cáo tổng hợp** (bỏ được: *Kèm báo cáo tổng hợp* / `--no-summary`).
- Tên file: `{unit}` trong mẫu tên (VD `BaoCao_{unit}_{date}` → `BaoCao_Phòng Kế toán_2026-12-04.pdf`); không có thì thêm `_<tên nhóm dữ liệu>`.
- Theo nhóm: các nhóm dữ liệu cùng nhóm (cột *Nhóm* của bảng ánh xạ) vào chung một báo cáo; nhóm dữ liệu chưa gán nhóm đứng riêng.
- Quyền chỉ đọc **một lần** rồi dùng cho mọi báo cáo – không đọc lại quyền cho từng nhóm dữ liệu.
- **Cách xuất khi tách**: *mỗi nhóm dữ liệu một file riêng*, hoặc **một file: tổng quan trước, chi tiết từng nhóm dữ liệu ở các trang sau**
  (phần tổng quan có bảng *Chi tiết từng nhóm dữ liệu* kèm số trang; mỗi nhóm dữ liệu bắt đầu ở trang mới – in / gửi riêng từng phần được;
  bản HTML có liên kết tới từng phần). Dòng lệnh `--one-file` (`--separate-files` = nhiều file).
- Đặt trong *Sửa hồ sơ…* (Tách báo cáo · Cách xuất khi tách · Kèm báo cáo tổng hợp) hoặc ngay trong *Xuất báo cáo* (ghi nhớ vào hồ sơ).
- *Xem trước* chọn được báo cáo tổng hợp hoặc từng báo cáo riêng (một file: xem cả file).

### Báo cáo kết hợp dung lượng × phân quyền

> Cần **bảng ma trận** (hàng = tài khoản, cột = thư mục) có dung lượng ở tiêu đề thư mục → dùng thẻ **Phân quyền › Xuất…**
> (mục trên). Phần dưới đây là bản **tóm tắt** nằm trong báo cáo dung lượng.

Xuất báo cáo › ô **Kèm phân quyền** (lưu vào hồ sơ đang chọn; cũng có ở Hồ sơ báo cáo › **Dung lượng & phân quyền**, chỉnh độ sâu 2–6) hoặc dòng lệnh `--with-perm`: báo cáo dung lượng (HTML / PDF)
có thêm phần ghép hai chiều – mỗi nhóm dữ liệu: dung lượng, **ai ghi được / ai đọc được**; mỗi thư mục: dung lượng riêng,
số tài khoản đọc / ghi, nhóm chung có quyền, cấp trực tiếp cho người dùng, tắt kế thừa, rủi ro; **dữ liệu phơi nhiễm** = bao nhiêu GB
nhóm chung (Everyone, Domain Users…) ghi / đọc được, bao nhiêu GB có cấp quyền trực tiếp cho người dùng. Dung lượng riêng
không cộng trùng; thư mục sâu hơn độ sâu đã chọn tính theo thư mục cha (giả định cùng quyền – ghi rõ trên báo cáo).
Dùng thiết lập của hồ sơ phân quyền (để trống = hồ sơ đang dùng). Chỉ đọc quyền.

Sắp tới: PDF, quyền Share (`NetShareGetInfo`), tra một người, nhiều bố cục khác.

### Chạy trên Active Directory có ảnh hưởng hệ thống không?

- **Chỉ đọc**: chỉ gọi API đọc (`GetNamedSecurityInfo`, `LookupAccountSid`, `NetLocalGroupGetMembers`, LDAP *search*) –
  không có lệnh nào sửa quyền, sửa AD hay ghi lên máy chủ. Dùng quyền Windows của người đang chạy, không lưu mật khẩu.
- LDAP **ký & mã hoá** (Kerberos/Negotiate), giới hạn 15 giây và 5.000 kết quả mỗi truy vấn, đếm số truy vấn ghi trên báo cáo.
- Lưu ý: quét thư mục lớn đọc nhiều ACL (tải đọc lên máy chủ file); hệ thống giám sát (VD Microsoft Defender for Identity,
  SIEM) có thể cảnh báo việc **liệt kê nhóm / thành viên** – nên báo trước bộ phận an ninh. Chạy thử trên thư mục nhỏ / ngoài giờ trước.
- Tắt tra AD: bỏ chọn *Tra Active Directory* (giao diện) hoặc `--no-ldap` – khi đó chỉ mở nhóm cục bộ.


## Giai đoạn 3 – File trùng lặp (TrungLap)

Thẻ **Trùng lặp**: tìm file **trùng chính xác** – nội dung giống nhau từng byte, không xét tên hay ngày sửa – trong kết quả quét.

- **Cách tìm** (đọc đĩa ít nhất): cùng kích thước (lấy từ lần quét, chưa đọc gì) → mã băm 64 KB đầu + giữa + cuối →
  mã băm **xxHash64** toàn bộ file. Có **bộ nhớ đệm mã băm** (đường dẫn + kích thước + ngày sửa) – lần sau chỉ băm file đã đổi.
- **Không tính nhầm**: hard link (cùng File ID – một file trên đĩa) không là trùng; file **chỉ có trên mây**
  (OneDrive / SharePoint chưa tải về) bỏ qua để không kéo dữ liệu về; file hệ thống bỏ qua; ổ bật *Data Deduplication*
  được ghi chú.
- Mặc định bỏ file **< 500 KB** (đổi được), lọc theo loại file (video, ảnh, âm thanh, tài liệu, nén & sao lưu…).
- **Dung lượng lãng phí** của nhóm = (số bản − 1) × kích thước, xem **theo nhóm dữ liệu** (phòng nào giữ bản thừa)
  và theo loại file; đánh dấu nhóm nằm ở nhiều nhóm dữ liệu.
- **Bản giữ lại** theo quy tắc: cũ nhất (bản gốc – mặc định) · mới nhất · đường dẫn ngắn nhất · trong thư mục ưu tiên;
  tên kiểu "Copy", "(1)", "Bản sao" luôn bị ưu tiên thấp. Chuột phải › *Giữ lại bản này* để chọn tay.
- **Xuất báo cáo**: HTML (in / lưu PDF từ trình duyệt) và CSV đủ mọi nhóm. Dòng lệnh: `--dup-html`, `--dup-csv`.

**Xử lý bản thừa** – mặc định **chỉ báo cáo** (bậc 1), không đụng tới file. Nút *Xử lý…* (chỉ các bản thừa đã tích chọn –
mặc định không tích sẵn bản nào), mỗi bậc có hộp thoại **cảnh báo nghiêm trọng** ghi rõ hậu quả, phải tích xác nhận:

| Bậc | Thao tác | Ghi chú |
|---|---|---|
| 2 | Dời vào **thư mục cách ly** | giữ cấu trúc thư mục, **hoàn tác được** bằng nhật ký `_tFolderAudit-cach-ly.csv`; nên đặt cùng ổ (giữ quyền NTFS) |
| 3 | Chuyển vào **Thùng rác** | chỉ ổ trên máy – ổ mạng không có Thùng rác |
| 4 | Thay bằng **hard link** | cùng ổ NTFS; sửa một nơi là đổi mọi nơi, quyền NTFS thành một – **không khuyên dùng** cho tài liệu; phải gõ số file để xác nhận |
| 5 | **Xoá vĩnh viễn** | không khôi phục được; phải gõ số file để xác nhận |

Ngay trước khi xử lý, tFolderAudit **băm lại** bản giữ lại và từng bản thừa: file đã đổi, đang khoá, file hệ thống,
thư mục Windows / Program Files được bỏ qua; bản giữ lại không bao giờ bị đụng tới; không vượt quyền (thiếu quyền → bỏ qua).
Mọi thao tác ghi nhật ký CSV ở `dup-log\` (cạnh cài đặt). Dòng lệnh **không** xoá / dời file.
Giai đoạn sau: ảnh / video / âm thanh **gần giống** (khác cỡ, khác chất lượng nén).

## Giai đoạn 4 – Tạo thư mục hàng loạt (TaoThuMuc)

Thẻ **Tạo thư mục**: dựng cả cây thư mục cho nhiều phòng ban / nhân viên / dự án / năm theo **mẫu cấu trúc** + **danh sách**
(dán từ Excel, mở CSV hoặc lấy từ nhóm dữ liệu), có **biến**, **vòng lặp**, **điều kiện**, **sắp xếp** – xem trước rồi mới tạo.

```text
{ten}                                   ← mỗi dòng của danh sách một thư mục (cột đầu tiên)
  {yyyy}                                ← năm hiện tại
    {t:00}_{t:thang}   [lặp: t = 1..12] ← 01_Tháng 1 … 12_Tháng 12
    Chung
  Kho   [nếu: kho = có]                 ← chỉ phòng có cột Kho = "có"
Hồ sơ nhân sự
  {stt:000}_{ho_ten}   [sắp: ho_ten]    ← 001_, 002_… theo họ tên A→Z
Báo cáo\{yyyy}                          ← "\" hoặc "/" trong một dòng = nhiều cấp
```

- **Mỗi dòng một thư mục, thụt lề = thư mục con**; `#` là ghi chú. Dòng dùng biến của danh sách sẽ lặp qua từng dòng
  (thư mục con dùng lại dòng đó). Cột "Họ tên" → `{ho_ten}` (không phân biệt hoa thường, dấu); `{ten}` = cột đầu tiên.
- Biến có sẵn `{yyyy} {yy} {mm} {dd} {quy} {ngay} {stt}`; định dạng `{tên:00}` thêm số 0 · `hoa` · `thuong` · `khongdau` ·
  `thang` (Tháng 5) · `quy` (Quý 2). Cuối dòng: `[lặp: t = 1..12]` / `[lặp: x = A|B|C]` · `[nếu: …]` (`= != > < >= <= ~ ^=`,
  nối "và" / "hoặc", so số theo giá trị) · `[sắp: cột]` (`-cột` = Z→A). Từ khoá tiếng Anh `loop` / `if` / `sort` cũng được.
- **Giữ dấu tiếng Việt** mặc định (tuỳ chọn bỏ dấu cho phần mềm cũ). Ký tự Windows không cho (`\ / : * ? " < > |`) được thay
  (mặc định `_`), bỏ dấu chấm / khoảng trắng cuối tên, tên dành riêng (CON, NUL, COM1…) được thêm ký tự thay; trùng tên thì gộp;
  đường dẫn quá 247 ký tự được cảnh báo.
- **Xem trước**: xanh = sẽ tạo · xám = đã có (bỏ qua) · đỏ = lỗi (đã có FILE trùng tên, biến sai…). Tạo hơn 500 thư mục phải gõ số
  lượng để xác nhận; thư mục mạng được nhắc là mọi người có quyền ở thư mục cha sẽ thấy ngay.
- **An toàn**: chỉ **tạo** thư mục mới – không xoá, không đổi tên, không động tới file, **không sửa phân quyền** (thư mục mới
  kế thừa quyền thư mục cha). Nhật ký `mkdir-log\*.csv`; **Hoàn tác** lần tạo gần nhất = xoá các thư mục do lần đó tạo ra
  **nếu vẫn rỗng** (đã có nội dung thì giữ).
- **Mẫu đã lưu** (mẫu + danh sách + tuỳ chọn) ở `mkdir\*.txt` cạnh cài đặt; có sẵn 3 mẫu ví dụ: Năm mới theo phòng ban ·
  Hồ sơ nhân sự · Dự án. Dòng lệnh: `--mkdirs <tên mẫu | file> --root <thư mục> [--data ds.csv] [--dry-run]`.
- Giai đoạn sau: lấy danh sách từ Active Directory (OU / nhóm), sao chép cấu trúc từ một thư mục mẫu có sẵn, đọc .xlsx.

## Giai đoạn 5 – Bảo mật & tuân thủ (chỉ đọc)

tFolderAudit **chỉ đọc**: không đổi tên, không xoá, không đổi thuộc tính, không sửa quyền / ACL / AD. Không có chức năng
"khoá thư mục bằng mật khẩu" hay "đổi CLSID thư mục" – đó là bảo mật giả (ai có quyền NTFS vẫn đọc được, phần mềm diệt virus
hay chặn) và phải sửa dữ liệu; thay vào đó tFolderAudit **phát hiện** thư mục bị ngụy trang. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm.

**Thẻ Bảo mật** – kiểm tra nhanh tự chạy từ kết quả quét (không đọc thêm đĩa); **Kiểm tra sâu** chạy nền:

| Nhóm | Mức | Cách phát hiện |
|---|---|---|
| Dấu hiệu mã độc tống tiền (ransomware) | Cao / TB / Thấp | đuôi của các họ mã độc đã biết (`.lockbit`, `.wncry`, `.djvu`…) · tên file "hướng dẫn chuộc dữ liệu" (`HOW_TO_RECOVER_FILES.txt`, `_readme.txt`…) · ≥ 20 tài liệu cùng bị thêm một đuôi lạ (`baocao.docx.abcd`) · ≥ 1.000 file và ≥ 30% bị sửa trong cùng một giờ |
| Mã hoá EFS | TB · **Cao nếu không có tác nhân khôi phục (DRA)** | thuộc tính Encrypted; sâu: `QueryUsersOnEncryptedFile` / `QueryRecoveryAgentsOnEncryptedFile` |
| Thư mục ngụy trang (CLSID) | Cao | tên kết thúc bằng `.{GUID}`; sâu: `desktop.ini` có `CLSID` / `CLSID2` / `UICLSID` |
| Luồng dữ liệu phụ (ADS) | TB · Cao nếu ≥ 1 MB | sâu: `FindFirstStreamW`, bỏ qua luồng thường gặp (`Zone.Identifier` – chỉ đếm, SmartScreen, Dropbox, macOS…) |
| Chủ sở hữu (owner) | TB nếu SID mồ côi | sâu: dung lượng theo chủ sở hữu, chủ sở hữu là tài khoản đã xoá |
| File / thư mục ẩn | TB / Thấp | file chạy được bị ẩn; file / thư mục ẩn + hệ thống (trừ `desktop.ini`, `thumbs.db`) |
| Đường dẫn quá dài · tên lỗi | TB · Thấp | > 260 ký tự (UTF-16); tên kết thúc bằng dấu chấm / khoảng trắng, trùng tên thiết bị (`CON`, `NUL`, `COM1`…) |
| Liên kết · nén / thưa · file trên mây | Thông tin | reparse point, NTFS compressed / sparse, offline / recall (OneDrive) – gộp theo thư mục cấp 1 |
| Kiểm toán truy cập (Auditing – SACL) | Thông tin · TB · Thấp | sâu, cần Admin (`SeSecurityPrivilege`): mục kiểm toán ở thư mục gốc (như thẻ *Auditing* của Advanced Security Settings) và mục đặt riêng ở thư mục con – tài khoản, thao tác (xoá, đổi quyền…), thành công / thất bại, phạm vi; đối chiếu chính sách **Audit File System** (`AuditQuerySystemPolicy`): có SACL mà chính sách tắt → TB (không ghi nhật ký), chưa đặt Auditing → Thấp |

**Thẻ Ổ đĩa & chia sẻ** (ổ / máy chủ chứa thư mục đang chọn; thư mục `\\máy\chia sẻ` thì hỏi máy chủ đó – cần quyền quản trị):
**BitLocker** (WMI `Win32_EncryptableVolume`: trạng thái bảo vệ, tiến độ, thuật toán, khoá bảo vệ – cảnh báo ổ dữ liệu không mã hoá,
không có mật khẩu khôi phục) · **Shadow Copy / VSS** (số bản, cũ nhất / mới nhất, vùng lưu) · **hạn mức** NTFS và **FSRM** ·
**chia sẻ SMB** (`NetShareEnum` mức 502) và **quyền hiệu lực qua mạng = chặt hơn giữa quyền chia sẻ và quyền NTFS** ở gốc chia sẻ
(cảnh báo Guests / Anonymous, chia sẻ không có DACL, mọi người dùng sửa / xoá được ở gốc chia sẻ, chia sẻ ẩn `$`).

**File đang mở** (thẻ con của Ổ đĩa & chia sẻ – chỉ liệt kê, **không đóng file, không ngắt phiên**):
- **File đang mở qua mạng** (`NetFileEnum` mức 3 – cùng nguồn với *Computer Management › Shared Folders › Open Files*):
  file nào trong thư mục đang kiểm tra đang mở, ai mở, chế độ đọc / ghi / tạo, số khoá; gom **theo thư mục**
  (chọn thư mục để lọc danh sách file). Thư mục `\\máy\chia sẻ` thì hỏi máy chủ đó; file ngoài phạm vi chỉ đếm.
- **Phiên SMB** (`NetSessionEnum` mức 502 / 10): máy, người dùng, số file mở, thời gian kết nối / không hoạt động –
  cảnh báo phiên Guest và phiên rảnh ≥ 8 giờ nhưng còn giữ file.
- **Ứng dụng trên máy đang giữ file** (Restart Manager `RmGetList`, tối đa 5.000 file đầu của thư mục): Word, Excel,
  dịch vụ… đang giữ file – chỉ với thư mục trên chính máy đang chạy.
- Cần quyền quản trị trên máy chủ (Administrators / Server Operators). Dòng lệnh: `--open-csv <file>`.

Xuất HTML (in / lưu PDF từ trình duyệt) và CSV. Dòng lệnh: `--scan <thư mục> --sec-html <file> [--sec-csv <file>] [--sec-deep] [--no-volume] [--open-csv <file>]`.

## Giai đoạn 6 – Bản máy chủ: NAS · Docker · web (đã làm)

`tFolderAudit-cli --serve` chạy như một ứng dụng trên **Synology / QNAP / TrueNAS / Docker** hoặc Windows Server:
quét theo lịch (mỗi giờ / ngày / tuần / tháng), giữ N lần gần nhất, xem & tải báo cáo qua **giao diện web** có đăng nhập.
Chỉ đọc vùng dữ liệu (Docker gắn `/data` ở chế độ `:ro`). Có sẵn `Dockerfile`, `docker-compose.yml` và gói **Synology SPK**.
Phân quyền trên NAS: Synology ACL, NFSv4 ACL, POSIX ACL; ADS của Samba (xattr) trong kiểm tra sâu.
Chi tiết, bảo mật: [docs/gd6-nas.md](docs/gd6-nas.md) · **Cài trên NAS** (Synology, QNAP, TrueNAS SCALE, Unraid – từng bước): [docs/cai-tren-nas.md](docs/cai-tren-nas.md) (EN [docs/nas-install.md](docs/nas-install.md)), file cài sẵn ở `deploy/`.

## Giai đoạn 7 – Mở rộng (đang làm)

Quyết định & thứ tự: [docs/gd7-mo-rong.md](docs/gd7-mo-rong.md). Tính năng **PRO**: dùng thử 30 ngày, sau đó cần mã kích hoạt (ⓘ › Kích hoạt Pro).

- **Xu hướng dung lượng & dự báo đầy ổ** (miễn phí): từ lịch sử quét trên máy (tối đa 180 ngày) – biểu đồ tổng dung lượng
  và các nhóm dữ liệu lớn nhất ở cuối thẻ *Nhóm dữ liệu* (bấm tiêu đề để thu gọn), tốc độ tăng / tháng (hồi quy tuyến tính),
  ngày ổ đĩa dự kiến đầy; báo cáo có mục *Xu hướng dung lượng* (tắt ở hồ sơ hoặc `--no-trend`), dự báo đầy trong 90 ngày → cảnh báo.
- **Tìm file › Theo điều kiện** (miễn phí): tên / trừ tên (mẫu `* ?`), đuôi, thư mục chứa, dung lượng, ngày sửa, thuộc tính
  (ẩn, hệ thống, chỉ đọc, chỉ lưu trên mạng…) – mọi điều kiện cùng đúng; 10 bộ có sẵn (Outlook .pst, video lớn, file cũ…),
  lưu bộ điều kiện riêng; dùng chung menu chuột phải với *File lớn nhất*; xuất PDF / HTML / CSV.
  Dòng lệnh: `--find "ext=pst,ost; size>=1GB; age>=365" [--find-csv <file>]`.
- **Dung lượng theo chủ sở hữu** (miễn phí, mặc định tắt): ô *Kèm dung lượng theo chủ sở hữu (chậm)* khi xuất báo cáo
  (hoặc trong hồ sơ, `--owners`) – đọc chủ sở hữu từng file, bảng chủ sở hữu · số file · dung lượng · tài khoản đã bị xoá.
  Xem trước không đọc (chỉ đọc khi xuất).
- **Danh mục SHA-256** (PRO): ô *Kèm danh mục SHA-256 (rất chậm)* khi xuất báo cáo (hoặc trong hồ sơ, `--manifest`) – ghi
  `<tên>_sha256.csv` + `<tên>.sha256` (định dạng `sha256sum`, kiểm tra được bằng `sha256sum -c`) cạnh báo cáo, báo cáo có mục
  tóm tắt kèm *mã niêm phong* (SHA-256 của file `.sha256`). Dùng khi bàn giao, lưu trữ, kiểm toán.
- **Công cụ › So sánh thư mục** (chỉ đọc): A ↔ B theo tên + dung lượng + ngày sửa (miễn phí; lệch ≤ 2 giây coi như bằng),
  theo nội dung từng byte (PRO), so quyền NTFS tường minh + chặn kế thừa của từng thư mục (PRO); hoặc **kiểm tra theo danh mục
  SHA-256**: khớp / đã sửa / thiếu / mới, đọc lại mã băm (PRO). Lọc theo trạng thái, sắp xếp theo cột, xuất HTML / CSV.
  *Chép phần thiếu…* mở Sao chép & di chuyển với đúng các mục chỉ có ở A (lập kế hoạch ngay).
  Dòng lệnh: `--compare-dirs <A> --against <B | danh mục> [--content] [--acl] [--list-same] [--cmp-csv <file>] [--cmp-html <file>]`
  · `--verify <danh mục> [--root <thư mục>] [--quick]` – mã thoát 0 giống / khớp, 3 có khác biệt.
- **Công cụ › Sao chép & di chuyển** (THAY ĐỔI dữ liệu – luôn chạy thử trước): nhiều nguồn → một đích; **Sao chép**,
  **Di chuyển** (chép đủ rồi mới xoá nguồn; cùng ổ thì đổi chỗ) hoặc **Đồng bộ một chiều** (PRO – file thừa ở đích dời vào
  cách ly / Thùng rác / giữ nguyên, không xoá hẳn). Trùng tên: bỏ qua · ghi đè nếu nguồn mới hơn · nếu khác · luôn ghi đè ·
  giữ cả hai (đổi tên). Lọc file theo cú pháp Tìm file, bỏ qua thư mục, giữ quyền NTFS, xác minh SHA-256 (PRO), cất bản bị
  ghi đè. **Chạy thử** = kế hoạch chi tiết (chưa đổi gì); **Chạy…** hỏi lại kèm tóm tắt. Bộ chép tích hợp chép ra file tạm
  rồi mới đổi tên, chạy lại thì chép tiếp; trên Windows dùng **robocopy** khi tác vụ cho phép (đa luồng, `/B` khi chạy quyền
  quản trị). Mọi thao tác ghi nhật ký CSV (`copy-log`) – **Hoàn tác…** trả lại theo nhật ký. Tác vụ lưu lại được; chọn nhiều
  tác vụ = hàng đợi; **Lịch…** (PRO) đặt Task Scheduler chạy bản dòng lệnh.
- **Công cụ › Sắp xếp theo quy tắc** (THAY ĐỔI dữ liệu – luôn chạy thử trước): bộ quy tắc **NẾU – VÀ / HOẶC – THÌ** cho một
  hay nhiều thư mục. Điều kiện: tên, đuôi, loại file, dung lượng, ngày sửa / ngày tạo (cách đây bao nhiêu ngày), đường dẫn,
  thuộc tính. Hành động: dời vào thư mục · chép vào thư mục · đổi tên · dời vào cách ly · Thùng rác · giữ nguyên (ngoại lệ);
  đích / tên mới dùng mẫu `{year} {month} {day} {date} {name} {ext} {category} {folder}`. Mỗi file theo quy tắc khớp đầu
  tiên; trùng tên: bỏ qua · đổi tên (2) · thay bản cũ (cất vào cách ly). Mẫu dựng sẵn: xếp theo loại (Downloads), ảnh & video
  theo năm/tháng, file cũ hơn 1 năm → Lưu trữ, file tạm cũ → Thùng rác. Chạy tay (miễn phí), **Lịch…** (PRO) hoặc **Theo dõi
  thư mục** (PRO): chạy nền, đóng cửa sổ thì xuống khay hệ thống, tuỳ chọn khởi động cùng Windows (`--tray`). Mọi lần chạy
  (kể cả theo dõi / lịch) ghi nhật ký `organize-log` và **Hoàn tác…** được.
- **Quét nhiều nguồn** (PRO – nút **Nguồn quét ▾ › Bộ nguồn quét…**): gom nhiều ổ đĩa / thư mục / chia sẻ mạng
  (`\\fs01\Data`, `\\fs02\Projects`…) thành một bộ có tên, quét chung thành **một cây** – mỗi nguồn một nhánh cấp 1, mọi thẻ
  xem cả bộ. Báo cáo: tổng hợp cả bộ + mỗi nguồn một báo cáo riêng. Nguồn không mở được thì vẫn quét các nguồn còn lại và ghi
  chú. Xu hướng & so sánh lần quét theo tên bộ. Ô đường dẫn cũng nhận `nguồn 1|nguồn 2`.
- **Email & cảnh báo theo ngưỡng** (PRO – Cài đặt › Email & cảnh báo): máy chủ SMTP (mẫu Microsoft 365, Gmail, Zoho, Yahoo
  hoặc tự nhập; mật khẩu mã hoá DPAPI), người nhận, tiền tố tiêu đề, giới hạn đính kèm. Ngưỡng kiểm tra sau mỗi lần quét:
  **ổ sắp đầy** (≥ X% hoặc dự báo đầy trong ≤ N ngày) · **tăng đột biến** so với lần trước (≥ X% hoặc ≥ Y GB, cả bộ và từng
  nguồn) · **nhóm dữ liệu vượt hạn mức** (`Kế toán = 500 GB`, báo trước khi chạm 90%) · **dấu hiệu mã độc tống tiền** (KHẨN).
  **Xuất báo cáo › Lịch quét & gửi báo cáo qua email…** đặt lịch Task Scheduler chạy bản dòng lệnh, mỗi lịch chọn **Luôn gửi
  báo cáo · Chỉ gửi khi có cảnh báo · Không gửi**; thư có cảnh báo ở đầu, báo cáo đính kèm (quá lớn thì chỉ ghi đường dẫn).
  Bản máy chủ: chọn ở từng công việc, cấu hình ở trang Cài đặt.
- **Pro – dùng thử 30 ngày, kích hoạt bằng mã**: nút **ⓘ › Kích hoạt Pro**. Mã ngắn `TFA-XXXX-XXXX-XXXX-XXXX` kích hoạt online
  (máy chủ tinsoftware đếm số máy); máy không ra Internet dùng mã dài `TFA1-…` / file `.lic`. Gói vĩnh viễn (được cập nhật
  tới hạn cập nhật) hoặc theo năm. Hết dùng thử: tính năng PRO khoá, phần miễn phí vẫn dùng bình thường.
- **Nguồn quét từ xa – FTP / FTPS / SFTP, OneDrive / SharePoint (BẢN THỬ NGHIỆM, khoá mặc định)**: nút **Nguồn quét ▾ ›
  FTP / SFTP · OneDrive / SharePoint…** để lưu kết nối; bật ở **Cài đặt › Tính năng thử nghiệm**. Quét bằng đường dẫn
  `ftp://<kết nối>/<thư mục>` (cũng dùng được trong bộ nguồn quét). Chỉ đọc danh sách thư mục & file – không tải nội dung,
  không sửa gì trên máy chủ. SFTP trên Windows dùng `curl\curl.exe` đi kèm gói portable (thư viện SSH libssh2). Bản máy chủ:
  thêm kết nối ở trang Cài đặt, công việc quét dùng đường dẫn `sftp://<kết nối>/…`. OneDrive / SharePoint (PRO) đăng nhập
  bằng mã thiết bị, hiện cần Client ID riêng (Microsoft Entra ID) và chưa thử với tài khoản thật. Email có thể gửi qua
  **Microsoft 365 (Microsoft Graph, thử nghiệm)** – không cần mật khẩu SMTP.

## Hướng dẫn sử dụng

**F1** mở cửa sổ hướng dẫn **ngay trong app** đúng mục của thẻ đang xem (hoặc **ⓘ › Hướng dẫn sử dụng / dòng lệnh**): mục lục
bên trái nhấp để nhảy tới mục, tìm trong trang, nút Sao chép ở khối lệnh, màu & phông tinsoftware; từng thẻ, kèm ảnh chụp màn hình,
tiếng Việt / tiếng Anh (mặc định theo ngôn ngữ giao diện, đổi được trong cửa sổ). Gói portable có sẵn `Huong-dan-su-dung.html`, `User-guide.html` và thư mục ảnh
`guide\vi\`, `guide\en\` (CI chụp trên Windows). Nguồn: [`docs/huong-dan-su-dung.md`](docs/huong-dan-su-dung.md),
[`docs/user-guide.md`](docs/user-guide.md); dòng lệnh `tFolderAudit-cli.exe --user-guide [file.html]`.

## Phím tắt

F1 hướng dẫn sử dụng · F5 quét lại cả gốc · Shift+F5 quét lại nhánh đang chọn · Esc dừng · Del / Shift+Del xoá · Enter mở · Ctrl+C sao chép đường dẫn ·
Ctrl+E báo cáo đầy đủ · Ctrl+Shift+E xuất thẻ đang xem như hiển thị · Ctrl+, cài đặt · phím Menu / Shift+F10 menu chuột phải.

## Sức khoẻ ổ cứng (S.M.A.R.T.)

Thẻ **Ổ đĩa & chia sẻ › Sức khoẻ ổ cứng** (và `tFolderAudit-cli --disk-health`) đọc S.M.A.R.T. mọi ổ – HDD, SSD SATA, NVMe, ổ USB – chỉ
đọc: trạng thái **Tốt / Cần chú ý / Nguy hiểm**, tuổi thọ còn lại, nhiệt độ, giờ chạy, dữ liệu đã ghi so với mức ghi bảo hành (TBW), các
phát hiện và **kết luận bằng lời** (VD "nên lên kế hoạch thay trong 6–12 tháng tới"). Windows cần quyền quản trị; Linux / NAS cần
`smartctl`. PRO: xu hướng & dự báo ngày chạm mức bảo hành, lỗi mới phát sinh, cảnh báo email, lịch "Sức khoẻ ổ cứng", báo cáo HTML / CSV,
công cụ MCP `disk_health`.

## Trợ lý AI – máy chủ MCP (PRO)

Cho Claude Desktop / Claude Code, VS Code Copilot, Cursor… gọi tFolderAudit qua **MCP** và trả lời bằng số liệu thật (dung lượng,
file lớn, file trùng, loại file, phân quyền, bảo mật, xu hướng). Trên máy: `tFolderAudit-cli --mcp` (lấy đoạn cấu hình ở **Cài đặt ›
Trợ lý AI (MCP)** hoặc `--mcp-config`); máy chủ / NAS: `POST /mcp` của bản `--serve` với token. Mặc định chỉ đọc; công cụ ghi (cách ly
file trùng, sửa đuôi) chỉ khi bật và luôn 2 bước có mã xác nhận. Chi tiết: hướng dẫn dòng lệnh mục 14.

## Dòng lệnh (Task Scheduler, Server Core)

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf"
tFolderAudit-cli.exe --scan D:\ --html "D:\BaoCao\{host}_{name}_{date}.html" --csv "D:\BaoCao\{name}.csv" --exclude "node_modules;.git"
tFolderAudit-cli.exe --scan "\\fs01\Data" --units "Ke toan;Kinh doanh\*;Du an\2026\*" --pdf "D:\BaoCao\{name}_phongban.pdf" --csv "D:\BaoCao\{name}.csv"
tFolderAudit-cli.exe --scan "\\fs01\Data" --units "Ke toan;Kinh doanh" --dup-html "D:\BaoCao\TrungLap_{name}_{date}.html" --dup-csv "D:\BaoCao\TrungLap_{name}.csv"
tFolderAudit-cli.exe --list-profiles
tFolderAudit-cli.exe --mkdirs "Năm mới theo phòng ban" --root "\\fs01\Data" --dry-run
tFolderAudit-cli.exe --scan "\\fs01\Data" --sec-html "D:\BaoCao\BaoMat_{name}_{date}.html" --sec-csv "D:\BaoCao\BaoMat_{name}.csv" --sec-deep
tFolderAudit-cli.exe --perm "\\fs01\Data" --depth 3 --depth-at "Ke toan=4" --usermap users.csv --html "D:\BaoCao\phanquyen_{name}_{date}.html" --xlsx "D:\BaoCao\phanquyen_{name}_{date}.xlsx" --csv "D:\BaoCao\phanquyen.csv"
```

Ma trận phân quyền: `--perm` `--depth` `--depth-at` `--skip-dirs` `--skip-users` `--usermap` `--colors "1=#FCA5A5;2=#93C5FD"` `--show-admins` `--no-ldap` `--title` `--html` `--xlsx` `--csv` `--compare last|<file .tps>|none` `--no-history`.
Cách xem / hồ sơ: `--perm-profile <tên>` `--user-sort account|name` `--folder-sort az|za` `--hide-cols name;dept;note`
`--hide-users` `--hide-dirs` `--omit legend;includes;groups;changes;risks;details;data`.
Báo cáo kết hợp: `--scan <thư mục> --units "…" --with-perm [--perm-depth 2] [--perm-profile <tên>]`.
File trùng lặp (chỉ báo cáo): `--dup-html <file>` `--dup-csv <file>` `--dup-min 500KB` `--dup-types video;image;audio;doc;archive…`
`--dup-keep oldest|newest|shortest|<thư mục ưu tiên>` `--no-dup-cache` – dùng cùng `--scan`, có thể không cần `--html` / `--pdf`.
Tạo thư mục (TaoThuMuc – chỉ tạo mới): `--mkdirs <tên mẫu | file mẫu>` `--root <thư mục gốc>` `--data <csv>` `--dry-run`
`--no-accent` `--no-header` – thiếu mẫu thì in danh sách mẫu đã lưu.
Bảo mật & tuân thủ (chỉ đọc): `--sec-html <file>` `--sec-csv <file>` `--sec-deep` (ADS, EFS, desktop.ini, chủ sở hữu) `--no-volume` · `--open-csv <file>` (file đang mở).
So sánh thư mục (chỉ đọc): `--compare-dirs <A> --against <B | danh mục>` `--content` `--acl` `--list-same` `--cmp-csv` `--cmp-html` ·
`--verify <danh mục> [--root <thư mục>] [--quick]` – mã thoát 0 giống / khớp · 3 có khác biệt.
Sao chép & di chuyển: `--copy <nguồn>[|<nguồn 2>] --dest <đích>` `--move` · `--mirror` (+ `--confirm-extras`, `--extras quarantine|recycle|keep`)
`--conflict skip|newer|diff|always|rename` `--filter` `--exclude` `--acl` `--verify` `--no-backup` `--subdir` `--engine auto|builtin|robocopy`
`--dry-run` `--plan-csv <file>` · `--copy-job <tên>` (tác vụ đã lưu) · `--undo-copy <nhật ký.csv>` – mã thoát 0 xong · 1 có lỗi · 2 sai tham số.
Sắp xếp theo quy tắc: `--organize <bộ quy tắc>` · `--organize-folder <thư mục> --preset bytype|photos|archive|cleanup [--recurse]`
· `--organize-watch <bộ quy tắc>` (PRO, chạy tới khi dừng) · `--dry-run` `--plan-csv <file>` · `--undo-organize <nhật ký.csv>`.
Pro: `--license` (tình trạng + mã máy) · `--activate <mã ngắn | mã dài | file.lic>` · `--deactivate` · biến `TFA_LICENSE`.
Nguồn từ xa (thử nghiệm): `--experimental --scan ftp://<kết nối>/<thư mục>` · `--remote-list` · `--remote-test <kết nối>` ·
`--remote-save <tên> --kind ftp|ftps|sftp|onedrive|sharepoint …` · `--remote-delete <tên>`.
**Hướng dẫn dòng lệnh đầy đủ (theo việc, kèm ví dụ):** [`docs/huong-dan-dong-lenh.md`](docs/huong-dan-dong-lenh.md) – trong app:
nút ⓘ › Hướng dẫn dòng lệnh, hoặc `tFolderAudit-cli.exe --guide [file.html]`; gói portable có sẵn `Huong-dan-dong-lenh.html` (tiếng Việt) và `CLI-guide.html` (tiếng Anh – app tự chọn theo ngôn ngữ giao diện; nguồn `docs/cli-guide.md`).
Nhiều nguồn (PRO): `--sources <bộ nguồn>` · `--scan "<nguồn 1>|<nguồn 2>" --set-name <tên>` (mặc định báo cáo tổng + mỗi nguồn;
`--split none` = chỉ tổng). Cảnh báo & email (PRO): `--alerts` · `--mail always|alert|never` `--mail-to <địa chỉ;…>` · `--mail-test`
· Microsoft 365 (thử nghiệm): `--experimental --mail-login --client-id <id> [--tenant <tenant>]` · `--mail-via smtp|graph`
· biến môi trường `TFA_SMTP_HOST/PORT/SECURITY/USER/PASSWORD/FROM/TO` ghi đè cấu hình (Docker).
Tách theo nhóm dữ liệu: `--split unit|group|none` `--no-summary` `--one-file` (VD `--split unit --pdf "D:\BaoCao\{unit}_{date}.pdf"`).
Phạm vi & trình bày (ghi đè hồ sơ): `--scope units|all` `--font <tên>` (`--font-body` / `--font-head` riêng) `--font-size <pt>`
`--paper A4|A3|A5|Letter` `--landscape` `--margin <mm>` `--color #RRGGBB`.

Tuỳ chọn quét dung lượng: `--profile` `--html` `--pdf` `--csv` `--units` `--find` `--find-csv` `--owners` `--no-trend` `--manifest` `--compare last|<file .tfs>|none` `--no-history` `--threads` `--exclude` `--list-profiles` `--help` `--version`.
Có nhóm dữ liệu và `--csv` thì ghi thêm `<tên>_units.csv`.
Mẫu tên file `{name}` `{date}` `{time}` `{host}`. Mã thoát: 0 xong · 1 lỗi · 2 sai tham số.
`tFolderAudit.exe --scan …` (bản giao diện) cũng chạy được, nhưng trong CMD phải dùng `start /wait` mới chờ xong –
trong script nên dùng `tFolderAudit-cli.exe`.

## Ngôn ngữ (Tiếng Việt · English)

- Giao diện **và** báo cáo (HTML / PDF / CSV / Excel) theo ngôn ngữ đang chọn – nút ngôn ngữ trên thanh tiêu đề
  (Tự động = theo ngôn ngữ hiển thị của Windows, không phải tiếng Việt thì dùng tiếng Anh). Dòng lệnh: `--lang vi|en|auto`
  hoặc biến môi trường `TFA_LANG`.
- Tiếng Anh dùng **đúng tên quyền của Windows** (Full control, Modify, Read & execute, List folder contents, Special
  permissions…), số `1,234.56`, ngày ISO `2026-12-03`. Bảng thuật ngữ: [`docs/thuat-ngu.md`](docs/thuat-ngu.md).
- Hồ sơ mặc định tạo theo ngôn ngữ lần chạy đầu (Detailed for IT, Executive summary…); hồ sơ đã có giữ nguyên tên.

**Thêm ngôn ngữ mới** (VD tiếng Nhật `ja`):

1. Chép `lang/tfa.pot` thành `lang/ja.po`, dịch bằng [Poedit](https://poedit.net) hoặc trình soạn thảo bất kỳ (UTF-8).
   Quyền NTFS dịch theo tên hiển thị của Windows bản ngôn ngữ đó. msgid dạng `@ngữ cảnh|chữ`: chỉ dịch phần sau `|`.
2. Thử ngay không cần build: đặt `ja.po` cạnh `tFolderAudit.exe` (hoặc trong `lang\`) → chọn ở nút ngôn ngữ.
3. Đóng gói vào exe: `python3 scripts/i18n.py` (cập nhật `.pot`, gộp chuỗi mới vào mọi `.po`, sinh
   `src/tfa_lang_data.inc`) rồi build. `python3 scripts/i18n.py --todo ja` liệt kê chuỗi chưa dịch.

Người phát triển: mọi chuỗi tiếng Việt trong mã viết `_('…')`; CI chạy `scripts/i18n.py --check` (báo lỗi khi có chuỗi chưa
bọc, chưa dịch hoặc quên sinh lại file).

## Portable & dữ liệu

- Nếu thư mục chứa exe ghi được (và không nằm trong Program Files): cài đặt `tFolderAudit.ini` + hồ sơ `profiles\*.ini`
  lưu **ngay cạnh exe** (mang theo USB được). Ngược lại lưu ở `%APPDATA%\tinsoftware\tFolderAudit`.
- Thẻ Trùng lặp lưu **bộ nhớ đệm mã băm** `dupcache.tsv` (đường dẫn, kích thước, ngày sửa, mã băm) và **nhật ký xử lý**
  `dup-log\*.csv` cùng chỗ với cài đặt – chỉ trên máy; xoá được bất cứ lúc nào (tắt bộ nhớ đệm: `[dup] Cache=0` hoặc `--no-dup-cache`).
- Thẻ Tạo thư mục lưu **mẫu** `mkdir\*.txt` (mẫu đang soạn: `_dang-soan.txt`) và **nhật ký tạo** `mkdir-log\*.csv`
  (đã hoàn tác: đuôi `-da-hoan-tac`) cùng chỗ với cài đặt.
- Quét hoàn toàn trên máy, **không gửi** tên file, đường dẫn hay báo cáo lên mạng. Báo cáo HTML chỉ tải phông từ Google Fonts
  khi mở (không có mạng thì dùng phông hệ thống).

## Ứng dụng khác của tinsoftware

Góc phải thanh trạng thái có ô nhỏ giới thiệu app khác của tinsoftware (hiện là **tVideoAuto** – tải video HD & tự ghi livestream).
Bấm để mở trang giới thiệu trên trình duyệt; tFolderAudit không gửi dữ liệu gì. Không muốn thấy: chuột phải ô (hoặc thanh trạng thái)
› *Ẩn ô giới thiệu app* – bật lại cũng bằng chuột phải thanh trạng thái.

## Build

Cần Lazarus 3.x (kèm FPC 3.2.2, gói `laz.virtualtreeview_package` có sẵn trong Lazarus).

```bash
lazbuild tfa.lpi                                    # bin/tFolderAudit(.exe) – bản giao diện
fpc -O2 -dTFA_CONSOLE -Fusrc -FUlib/cli -FEbin tfacli.lpr   # bản dòng lệnh → bin/tfacli(.exe), đổi tên thành tFolderAudit-cli.exe
```

- Build chéo Windows từ Linux: `lazbuild --os=win64 --cpu=x86_64 --ws=win32 tfa.lpi` (cần FPC RTL / packages cho win64).
- GitHub Actions `.github/workflows/build.yml` build trên Windows thật, chạy thử dòng lệnh, chụp ảnh giao diện,
  tải `tFolderAudit-win64.zip` ở mục Artifacts.
- **Phát hành**: đổi `AppVersion` trong `src/tfa_brand.pas` (CI dừng nếu thẻ khác `v` + AppVersion – app tự cập nhật so theo số này), rồi tab **Actions** › *tFolderAudit* › **Run workflow** › nhập
  thẻ (VD `v1.2.3`) – hoặc `git tag v1.2.3 && git push origin v1.2.3` → Actions build, chạy thử và tạo GitHub Release kèm
  `tFolderAudit-win64.zip` + `tFolderAudit-win64.zip.sha256` (link `releases/latest/download/…` luôn trỏ bản mới nhất)
  ở **2 nơi**: repo công khai `tinsoftware/tFolderAudit-releases` (cần secret `TFA_GH_TOKEN` – fine-grained token chỉ repo đó (không đặt hạn),
  *Contents: Read and write*; thiếu thì chỉ cảnh báo) và repo này. Nguồn thứ 3
  `https://tinsoftware.net/tFolderAudit-update.json` do Worker tinsoftware.net tự lấy từ 2 repo trên (cùng dạng JSON GitHub).
  Ghi chú phát hành (Release notes) hiện trong hộp thoại cập nhật của app – viết ở `docs/release-notes/<thẻ>.md` (bước phát hành tự dùng; sửa sau: Actions › *Release notes* › Run workflow). Release mặc định **chỉ gồm bản Windows**; tích *all_platforms* thêm
  Linux (.tar.gz + .deb), macOS, NAS; tích *linux_only* chỉ phát hành lại bản Linux (không đụng Windows / macOS / NAS).
- Tài nguyên (biểu tượng Lucide, logo, phông) đóng gói sẵn trong `assets/tfa_assets.res`; dựng lại bằng
  `scripts/build-assets.sh` (cần python3 + cairosvg + pillow, npm, lazres).
- Ảnh giao diện tự động: biến môi trường `TFA_DEMO=units|files|types|ages|denied|dup|perm|security|securitydeep|volume|volopen|mkdir|export|profiles|about` – quét xong tự mở thẻ / hộp thoại.

## Cấu trúc

| File | Nội dung |
|---|---|
| `tfa.lpr`, `tfa.lpi` | Bản giao diện (có `--scan` thì chạy dòng lệnh) |
| `tfacli.lpr` | Bản dòng lệnh console |
| `src/tfa_scan.pas` | Quét nhiều luồng (Win32: `GetFileInformationByHandleEx`, fallback `FindFirstFileExW`) |
| `src/tfa_model.pas` | Cây thư mục, tổng cộng, xoá / quét lại nhánh |
| `src/tfa_report.pas` | Số liệu báo cáo, nhận xét & khuyến nghị, CSV |
| `src/tfa_html.pas`, `src/tfa_pdf.pas` | Báo cáo HTML / PDF |
| `src/tfa_split.pas` | Xuất báo cáo (dùng chung giao diện & dòng lệnh), tách theo nhóm dữ liệu / khối |
| `src/tfa_style.pas`, `src/tfa_styleform.pas` | Trình bày theo hồ sơ (phông, cỡ chữ, khổ giấy, lề, màu) & hộp thoại |
| `src/tfa_pdfview.pas`, `src/tfa_permpreview.pas` | Khung xem trước (vẽ lại lệnh vẽ PDF) · xem trước ma trận phân quyền |
| `src/tfa_rephead.pas`, `src/tfa_headform.pas` | Thông tin đầu / cuối báo cáo (số hiệu, ngày, kính gửi…) & hộp thoại |
| `src/tfa_profiles.pas` | Hồ sơ báo cáo, cài đặt, chế độ portable |
| `src/tfa_main.pas` | Cửa sổ chính |
| `src/tfa_shellmenu.pas` | Menu chuột phải (mục riêng + menu Windows qua `IContextMenu`) |
| `src/tfa_exportform.pas`, `src/tfa_profileform.pas`, `src/tfa_aboutform.pas` | Hộp thoại |
| `src/tfa_dup.pas`, `src/tfa_dupreport.pas` | TrungLap: tìm file trùng (xxHash64, lọc 3 tầng, hard link, bộ nhớ đệm) · báo cáo HTML / CSV |
| `src/tfa_dupact.pas`, `src/tfa_dupwarn.pas`, `src/tfa_duppanel.pas` | Xử lý bản thừa (cách ly + hoàn tác, Thùng rác, hard link, xoá; nhật ký) · hộp thoại cảnh báo nghiêm trọng · thẻ Trùng lặp |
| `src/tfa_mkdir.pas`, `src/tfa_mkpanel.pas` | TaoThuMuc: mẫu cấu trúc + danh sách → kế hoạch (biến, lặp, điều kiện, sắp xếp, chuẩn hoá tên Windows), tạo, nhật ký, hoàn tác · thẻ Tạo thư mục |
| `src/tfa_sec.pas` | Bảo mật (chỉ đọc): kiểm tra nhanh từ mô hình (ransomware, EFS, CLSID, ẩn, đường dẫn dài, tên lỗi, liên kết, nén, mây) · kiểm tra sâu (ADS, EFS user/DRA, desktop.ini, chủ sở hữu) · CSV |
| `src/tfa_trend.pas`, `tfa_trendview.pas` | Xu hướng dung lượng từ lịch sử quét (hồi quy, dự báo đầy ổ) – lõi dùng chung; khung biểu đồ ở thẻ Nhóm dữ liệu |
| `src/tfa_find.pas`, `tfa_findbar.pas` | Tìm file theo điều kiện (cú pháp `--find`, chạy trên kết quả quét) – lõi dùng chung; khung điều kiện ở thẻ Tìm file |
| `src/tfa_owners.pas` | Dung lượng theo chủ sở hữu file (đọc chủ sở hữu từng file, có lưu tạm theo lần quét) |
| `src/tkit_sha256.pas`, `tfa_manifest.pas` | SHA-256 (thuần Pascal) · danh mục file kèm mã băm: dựng, ghi CSV / `.sha256`, đọc lại (CSV của tFolderAudit hoặc `sha256sum`) |
| `src/tfa_copy.pas`, `tfa_copypanel.pas` | Sao chép / di chuyển / đồng bộ một chiều: kế hoạch, bộ chép tích hợp + robocopy, nhật ký & hoàn tác, tác vụ đã lưu, lịch Task Scheduler – lõi dùng chung (GUI + `--copy`); thẻ Công cụ › Sao chép & di chuyển |
| `src/tfa_organize.pas`, `tfa_orgpanel.pas` | Sắp xếp file theo quy tắc: điều kiện / hành động, kế hoạch, chạy + nhật ký & hoàn tác, bộ quy tắc `organize.ini`, mẫu dựng sẵn, theo dõi thư mục (luồng nền) – lõi dùng chung (GUI + `--organize`); thẻ Công cụ › Sắp xếp theo quy tắc, khay hệ thống |
| `src/tfa_cmpdir.pas`, `tfa_cmppanel.pas` | So sánh thư mục A ↔ B / theo danh mục (tên, dung lượng, ngày, nội dung, quyền NTFS) · báo cáo HTML / CSV – lõi dùng chung; thẻ Công cụ › So sánh thư mục |
| `src/tfa_sources.pas` | Bộ nguồn quét (`sources.ini`), tên ngắn từng nguồn, nhóm dữ liệu theo nguồn – quét nhiều nguồn thành một cây |
| `src/tfa_mail.pas`, `tfa_alerts.pas`, `tfa_mailform.pas` | Gửi email SMTP (curl / PowerShell, MIME, mật khẩu DPAPI) hoặc Microsoft Graph (thử nghiệm) · ngưỡng cảnh báo & soạn thư sau khi quét (`mail.ini`) · hộp thoại Email & cảnh báo, Bộ nguồn quét, Lịch quét & gửi báo cáo |
| `src/tfa_license.pas`, `tkit_ed25519.pas`, `tfa_proform.pas` | Kích hoạt Pro: mã ký số Ed25519 (xác minh offline), kích hoạt online, dùng thử 30 ngày · hộp thoại Kích hoạt Pro |
| `scripts/license/tkit_license.py` | Công cụ cấp mã offline – bản quyền chung tKit (chỉ chạy ở máy tinsoftware – cần khoá bí mật) |
| `curl\` (trong gói portable) | curl bản chính thức curl.se (win64, libssh2) – chỉ dùng cho nguồn quét SFTP; kèm giấy phép |
| `scripts/test_ftpd.py`, `test_sftpd.py`, `test_m365.py` | Máy chủ thử cho CI: FTP, SFTP (paramiko), Microsoft 365 giả lập (đăng nhập mã thiết bị + gửi thư Graph) |
| `src/tfa_remote.pas`, `tfa_remoteform.pas` | Nguồn quét từ xa (thử nghiệm): kết nối `remote.ini`, đọc danh sách FTP / FTPS / SFTP qua curl, Microsoft Graph (OneDrive / SharePoint, mã thiết bị), khoá thử nghiệm · hộp thoại kết nối |
| `src/tfa_cliguide.pas`, `tfa_cliguide.inc`, `scripts/gen_cliguide.py` | Hướng dẫn dòng lệnh nhúng trong app (sinh từ `docs/huong-dan-dong-lenh.md`, `docs/cli-guide.md`) |
| `src/tfa_userguide.pas`, `tfa_userguide.inc` | Hướng dẫn sử dụng giao diện (F1) – sinh từ `docs/huong-dan-su-dung.md`, `docs/user-guide.md`; ảnh ở `guide\<vi\|en>\` cạnh exe |
| `src/tfa_guideform.pas` | Cửa sổ hướng dẫn trong app (F1, ⓘ): mục lục trái, tìm, khối lệnh có nút Sao chép, bảng, ảnh – tự vẽ bằng màu & phông tinsoftware |
| `src/tfa_pro.pas`, `tfa_subnav.pas` | Cổng tính năng Pro (thử nghiệm) · thanh thẻ con ngang / dọc |
| `src/tfa_treetxt.pas`, `tfa_treetxtform.pas` | Sơ đồ cây thư mục dạng văn bản (như `tree /A /F`) – lõi dùng chung giao diện & dòng lệnh, hộp thoại xem trước / sao chép / lưu |
| `src/tfa_vol.pas` | Ổ đĩa & chia sẻ: BitLocker, Shadow Copy, hạn mức NTFS / FSRM (WMI), chia sẻ SMB, quyền hiệu lực qua mạng (chia sẻ × NTFS), file đang mở / phiên SMB / Restart Manager · báo cáo HTML / CSV |
| `src/tfa_secpanel.pas` | Thẻ Bảo mật · thẻ Ổ đĩa & chia sẻ |
| `src/tfa_promo.pas` | Ô giới thiệu app khác của tinsoftware (góc phải thanh trạng thái; logo ở `assets/brand/apps/`) |
| `src/tfa_ui.pas`, `src/tfa_brand.pas` | Thương hiệu tinsoftware: màu, phông, biểu tượng Lucide, nút, thanh đầu |
| `src/tfa_sys.pas` | Quyền quản trị (Admin), ổ đĩa, Thùng rác, Explorer / CMD |
| `src/tfa_cli.pas` | Chế độ dòng lệnh |
| `src/tfa_acl.pas` | Đọc quyền (chỉ đọc): DACL, tên tài khoản, thành viên nhóm cục bộ, LDAP Active Directory; POSIX trên Linux / macOS |
| `src/tfa_perm.pas` | Ma trận phân quyền: level nguồn, quyền hiệu lực, mã icacls F / M / RX / R / W / `*`, ánh xạ họ tên, CSV |
| `src/tfa_permcode.pas` | Mã quyền icacls từ mặt nạ quyền, nhóm mã tự đặt (`CodeMap`), chú giải · hộp thoại `tfa_permcodeform` |
| `src/tfa_permhtml.pas` | Xuất HTML ma trận – bố cục đăng ký được (hiện có: `bang`) |
| `src/tfa_xlsx.pas`, `src/tfa_permxlsx.pas` | Ghi .xlsx tối giản (không thư viện ngoài) · xuất ma trận ra Excel |
| `src/tfa_permrisk.pas`, `src/tfa_permsnap.pas` | Ngoại lệ & rủi ro · ảnh chụp quyền & so sánh giữa các lần kiểm tra |
| `src/tfa_folderpick.pas` | Hộp thoại chọn thư mục nhóm dữ liệu (cây, chọn nhiều) |
| `src/tfa_permpanel.pas` | Thẻ Phân quyền (lưới ma trận, luồng nền) |
| `src/tfa_snapshot.pas` | Lịch sử quét (`history\*.tfs`), so sánh giữa các lần quét |

Phông Chakra Petch, Exo 2 – SIL Open Font License (`assets/fonts/OFL-*.txt`) · biểu tượng Lucide – ISC.
