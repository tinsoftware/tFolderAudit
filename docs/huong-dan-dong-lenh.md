# Hướng dẫn sử dụng dòng lệnh – tFolderAudit

Bản dòng lệnh làm được gần hết việc của giao diện: quét dung lượng, xuất báo cáo, kiểm tra phân quyền, bảo mật,
file trùng lặp, gửi email, và các công cụ thư mục. Dùng để **chạy theo lịch** (Task Scheduler, cron), chạy trên
**máy chủ / NAS không có màn hình**, hoặc gọi từ **script** (PowerShell, batch, bash).

Xem nhanh mọi tham số: `tFolderAudit-cli.exe --help`. Tài liệu này giải thích theo từng việc, kèm ví dụ.

## 1. Bắt đầu

### Chạy file nào

| Máy | Lệnh | Ghi chú |
|---|---|---|
| Windows | `tFolderAudit-cli.exe` | nằm cạnh `tFolderAudit.exe` trong gói portable – **nên dùng trong script**: chờ chạy xong và trả mã thoát |
| Windows | `tFolderAudit.exe --scan …` | cũng chạy được, nhưng là chương trình giao diện nên script không chờ / không đọc được mã thoát |
| Linux / NAS (gói SPK) | `tfolderaudit` | |
| Docker | `docker run --rm … tfolderaudit <tham số>` | xem mục 15 |

Trên Windows nên **chạy với quyền quản trị** (*Run as administrator*) khi quét ổ / chia sẻ của cả công ty: app bật quyền
sao lưu (*Backup privilege*) để đọc được cả thư mục bị chặn quyền – vẫn **chỉ đọc**, không đổi quyền.

### Quy tắc chung

- Đường dẫn có khoảng trắng phải đặt trong **ngoặc kép**: `--scan "D:\Du an"`.
- Chia sẻ mạng ghi dạng UNC: `"\\fs01\Data"` (không cần ánh xạ ổ đĩa).
- **Mẫu tên file** trong `--html`, `--pdf`, `--csv`…: `{name}` tên thư mục quét · `{date}` ngày (yyyy-mm-dd) · `{time}` giờ ·
  `{host}` tên máy. VD `--pdf "D:\BaoCao\{name}_{date}.pdf"` → `Data_2026-12-08.pdf`. Thư mục đích chưa có thì tự tạo.
- **Ngôn ngữ** báo cáo & thông báo: `--lang vi` · `--lang en` (hoặc biến môi trường `TFA_LANG`).
- **Hồ sơ báo cáo** tạo trong giao diện (nút *Hồ sơ báo cáo*) dùng được ở dòng lệnh: `--profile "<tên>"`.
  Liệt kê: `--list-profiles`. Tham số ghi trên dòng lệnh **ghi đè** hồ sơ.
- Cấu hình (hồ sơ, bộ nguồn, email, kết nối…) dùng chung với giao diện: bản portable (thư mục exe ghi được, không nằm
  trong Program Files) lưu ngay cạnh exe; bản cài lưu ở `%APPDATA%\tinsoftware\tFolderAudit` (Windows),
  `~/.config/tFolderAudit` (Linux). Đổi bằng biến môi trường `TFA_CONFIG=<thư mục>`.

### Mã thoát (dùng trong script)

| Mã | Ý nghĩa |
|---|---|
| 0 | xong |
| 1 | có lỗi (không đọc được thư mục, gửi email lỗi, có file chép lỗi…) |
| 2 | sai tham số / thiếu cấu hình / tính năng đang khoá |
| 3 | so sánh / kiểm tra danh mục: **có khác biệt** · chuỗi sao lưu (`--dup-mode series`): **có chuỗi cần chú ý** · `--type-real`: **có file đổi đuôi / giả dạng / không khớp** |
| 10 | `--check-update`: có bản mới |

PowerShell: `& .\tFolderAudit-cli.exe --scan … ; if ($LASTEXITCODE -ne 0) { … }` · batch: `if errorlevel 1 …` · bash: `$?`.

## 2. Quét dung lượng & xuất báo cáo

Lệnh cơ bản: `--scan <thư mục>` + ít nhất một kiểu xuất (`--html`, `--pdf`, `--csv`, `--tree-txt`, `--find`…).

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\BaoCao\{name}_{date}.pdf"
tFolderAudit-cli.exe --scan D:\ --html D:\BaoCao\o-D.html --csv D:\BaoCao\o-D.csv
tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf"
```

| Tham số | Tác dụng |
|---|---|
| `--html <file>` · `--pdf <file>` | báo cáo trình bày theo hồ sơ |
| `--csv <file>` | toàn bộ cây thư mục (mở bằng Excel); có nhóm dữ liệu thì thêm `<tên>_units.csv` |
| `--tree-txt <file>` | sơ đồ cây dạng chữ (như lệnh `tree /A`); `--tree-files` gồm cả file · `--tree-depth <n>` · `--tree-size` · `--tree-by-size` · `--tree-unicode` |
| `--threads <n>` | số luồng quét (mặc định: ổ mạng 12, ổ trên máy 4) |
| `--exclude "<mẫu;…>"` | bỏ qua thư mục, VD `"node_modules;.git;$RECYCLE.BIN"` (NAS Synology: `"#recycle;@eaDir;#snapshot"`) |
| `--compare last\|<file .tfs>\|none` | so với lần quét trước (mặc định `last`) |
| `--no-history` | không lưu lần quét này vào lịch sử |
| `--no-trend` | bỏ mục *Xu hướng dung lượng & dự báo đầy ổ* |
| `--owners` | thêm mục *Dung lượng theo chủ sở hữu* (đọc chủ sở hữu từng file – chậm) |
| `--with-perm` | thêm mục *Dung lượng & phân quyền* (chỉ đọc) · `--perm-depth <n>` · `--perm-profile <tên>` |
| `--manifest` | xuất kèm danh mục SHA-256 (`<tên>_sha256.csv` + `<tên>.sha256`) – đọc nội dung từng file, chậm · PRO |

### Nhóm dữ liệu (phòng ban, dự án…)

`--units` gom thư mục thành nhóm để báo cáo theo phòng ban. Đường dẫn tương đối so với thư mục quét, ngăn cách `;`:

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf D:\BaoCao\data.pdf ^
  --units "Ke toan = Phòng Kế toán | Khối Văn phòng; Kinh doanh\* ; Du an\2026\*"
```

- `*` = mỗi thư mục con là một nhóm; `= Tên hiển thị`; `| Khối` = gộp nhóm thành khối.
- Nhóm nằm trong nhóm khác: mặc định **trừ** dung lượng nhóm con khỏi nhóm cha (mỗi byte tính một lần);
  `--units-gross` = không trừ · `--units-net` = trừ.
- `--scope units` = báo cáo chỉ tính trên các nhóm dữ liệu · `--scope all` = toàn bộ thư mục.

### Tách báo cáo

| Tham số | Tác dụng |
|---|---|
| `--split unit` | mỗi nhóm dữ liệu một báo cáo (`{unit}` trong tên file), kèm báo cáo tổng |
| `--split group` | mỗi khối một báo cáo |
| `--split none` | không tách |
| `--no-summary` | khi tách: bỏ báo cáo tổng |
| `--one-file` | khi tách: gộp một file – tổng quan trước, từng nhóm ở các trang sau (`--separate-files` = nhiều file) |

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Theo phòng ban" --split unit --pdf "D:\BaoCao\{unit}_{date}.pdf"
```

### Trình bày & thông tin báo cáo

- Phông, khổ giấy: `--font "Exo 2"` (`--font-body` / `--font-head` riêng) · `--font-size 10` · `--paper A4|A3|A5|Letter` ·
  `--landscape` · `--margin 15` · `--color #2563EB`.
- Ô chữ: `--title`, `--subtitle`, `--doc-no "BC-{year}-01/CNTT"`, `--report-date`, `--date-style 0|1|2`, `--to`,
  `--classif "Nội bộ"`, `--org`, `--author`, `--footer`. Mẫu dùng được: `{name} {date} {day} {month} {quarter} {year} {host}`.
- `--hide-tech` ẩn thông tin kỹ thuật (máy, tài khoản, thời gian quét) · `--clean` báo cáo sạch (không ghi tên / logo app – PRO).

## 3. Tìm file theo điều kiện

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --find "ext=pst,ost; size>=1GB" --find-csv D:\BaoCao\pst.csv
tFolderAudit-cli.exe --scan D:\Data --find "age>=365; path=Luu tru" --find-csv D:\BaoCao\cu.csv
```

Điều kiện ngăn cách `;` (tất cả phải đúng): `name=` `notname=` (mặt nạ `*` `?`) · `ext=` (nhiều đuôi cách `,`) · `path=` ·
`size>=` `size<` (`500KB`, `1GB`) · `age>=` `age<=` (số ngày từ lần sửa cuối) · `after=` `before=` (`yyyy-mm-dd`) ·
`attr=` `noattr=` (`R H S A C E O L`). Không có `--find-csv` thì chỉ in tóm tắt.

### Theo loại – video, ảnh, nhạc… và nhận diện loại thật (PRO)

```bat
rem mọi video + ảnh (theo đuôi, miễn phí)
tFolderAudit-cli.exe --scan D:\Data --type video,image --type-csv D:\BaoCao\video-anh.csv
rem nhận diện loại thật: chỉ ghi file có vấn đề (đuôi sai, không đuôi, giả dạng, nội dung không khớp)
tFolderAudit-cli.exe --scan "\\fs01\Data" --type-real --type-issues --type-csv D:\BaoCao\loai-that.csv
```

`--type` = `video image audio doc sheet slide pdf ebook archive disk backup email db exe script code font design other` (nhiều nhóm cách `,`;
bỏ trống = mọi nhóm) · `--type-real` (PRO) đọc 64 KB đầu mỗi file · `--type-issues` chỉ ghi file có vấn đề · có vấn đề → mã thoát **3**.
Trong `--find` dùng được `type=video,image` (theo đuôi).

## 4. File trùng lặp

Chỉ **báo cáo** – dòng lệnh không xoá / dời file (xử lý trong giao diện, thẻ Tìm file › Trùng lặp).

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --dup-html D:\BaoCao\trung.html --dup-csv D:\BaoCao\trung.csv --dup-min 1MB
```

`--dup-min <cỡ>` (mặc định 500KB) · `--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other` ·
`--dup-keep oldest|newest|shortest|<thư mục ưu tiên>` (bản đề xuất giữ lại) · `--no-dup-cache`.

### Kiểu tìm – trùng tên, tên gần giống, chuỗi bản sao lưu (PRO)

```bat
rem trùng tên ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt)
tFolderAudit-cli.exe --scan D:\Data --dup-mode name --dup-html D:\BaoCao\trung-ten.html
rem tên gần giống: "Báo cáo Q3 (1).docx", "bao_cao_q3 - Copy.docx", "Bao cao Q3 final.docx"…
tFolderAudit-cli.exe --scan D:\Data --dup-mode similar --dup-sim 80 --dup-csv D:\BaoCao\gan-giong.csv
rem chuỗi bản sao lưu: giữ 7 bản mới nhất mỗi chuỗi, báo bản ngoài chính sách + sức khoẻ sao lưu
tFolderAudit-cli.exe --scan E:\Backup --dup-mode series --dup-policy 7d,4w,12m,2y --dup-html D:\BaoCao\saoluu.html --mail alert
```

| `--dup-mode` | Tìm gì | Đọc nội dung |
|---|---|---|
| `content` (mặc định) | giống từng byte | có (băm xxHash64) |
| `name` | cùng tên file ở **thư mục khác nhau**; ghi rõ cùng / khác cỡ | không |
| `similar` | tên gần giống sau khi bỏ dấu, hoa thường, ký tự ngăn cách, đuôi bản sao (`Copy`, `(1)`, `final`, `_v2`…) – cùng đuôi file | không |
| `series` | cùng gốc tên, khác **mốc thời gian** (`2026-12-01`, `20261201`, `01-12-2026_2300`…) hoặc **số phiên bản** (`_v2`, `(3)`, `.001`, `.bak`) | không |

- `--dup-sim <50–100>` (mặc định 85) – độ giống tên cho `similar`.
- `--dup-policy` – chính sách giữ của `series`: `keep:N` (N bản mới nhất) · `age:<ngày>,<tối thiểu>` · GFS `7d,4w,12m,2y`
  (bản mới nhất mỗi ngày / tuần / tháng / năm). Bản **ngoài chính sách** = bản có thể dọn; dung lượng giải phóng được = tổng cỡ.
- **Sức khoẻ sao lưu** (`series`): bản mới nhất quá cũ so với nhịp thường lệ (lịch sao lưu có thể đã ngừng), thiếu lần sao lưu,
  bản nhỏ bất thường (< 50% thường lệ – có thể hỏng) → mã thoát **3**, kèm `--mail` thì gửi cảnh báo *Sức khoẻ sao lưu*.
- `--dup-across-dirs` – gộp chuỗi cùng tên ở mọi thư mục (mặc định mỗi thư mục một chuỗi).
- `--dup-sort waste|name|size|date|count|path` – thứ tự nhóm trong báo cáo.
- Kiểu theo tên mặc định không giới hạn cỡ tối thiểu (`--dup-min` vẫn dùng được). Nhóm đánh dấu *Không phải trùng* trong giao diện
  (`dup-ignore.txt`) được bỏ qua cả ở dòng lệnh.
- Chạy định kỳ: **Cài đặt › Lịch & tác vụ › Lịch mới › Kiểm tra chuỗi sao lưu**.

## 5. Bảo mật & tuân thủ (chỉ đọc)

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --sec-html D:\BaoCao\baomat.html --sec-csv D:\BaoCao\baomat.csv
tFolderAudit-cli.exe --scan D:\Data --sec-html D:\BaoCao\baomat.html --sec-deep
tFolderAudit-cli.exe --scan "\\fs01\Data" --open-csv D:\BaoCao\dang-mo.csv
```

Kiểm tra: dấu hiệu mã độc tống tiền, file mã hoá EFS, CLSID, file ẩn, đường dẫn quá dài, tên lỗi; ổ đĩa (BitLocker,
Shadow Copy, hạn mức) và chia sẻ SMB. `--sec-deep` đọc thêm luồng dữ liệu phụ (ADS), người dùng EFS, `desktop.ini`,
chủ sở hữu – chậm hơn. `--no-volume` bỏ phần ổ đĩa & chia sẻ. `--open-csv` liệt kê file đang mở (ai mở, đọc / ghi) –
**không** đóng file.

### Sức khoẻ ổ đĩa (S.M.A.R.T.)

```bat
tFolderAudit-cli.exe --disk-health
tFolderAudit-cli.exe --disk-health --json
tFolderAudit-cli.exe --disk-health --html D:\BaoCao\o-cung.html --csv D:\BaoCao\o-cung.csv --mail alert
```

Đọc S.M.A.R.T. mọi ổ vật lý (HDD, SSD SATA, NVMe, ổ USB qua cầu SAT) – **chỉ đọc**, không self-test. Windows: chạy bằng quyền
quản trị. Linux / NAS / Docker: cần `smartctl` (smartmontools) và root (Docker: `--privileged` hoặc `--device /dev/sda`).
In trạng thái **Tốt / Cần chú ý / Nguy hiểm**, tuổi thọ, nhiệt độ, giờ chạy, dữ liệu đã ghi / TBW, các phát hiện và **kết luận bằng lời**.
`--json` cho script / giám sát. Mã thoát: `0` mọi ổ tốt · `3` có ổ cần chú ý / nguy hiểm · `1` không đọc được ổ nào.
PRO: `--html` / `--csv` báo cáo, xu hướng & dự báo (lịch sử ở `<thư mục cấu hình>/disk-health/`), `--alerts` / `--mail [always|alert]`
cảnh báo (ổ nguy hiểm = KHẨN, cần chú ý, lỗi mới phát sinh, đã ghi ≥ 90 % mức bảo hành hoặc dự báo chạm trong 90 ngày).
Mức ghi bảo hành tự nhập: `disk-health.ini`, mục `[tbw]`, `serial=TB`. Chạy định kỳ: **Lịch & tác vụ › Lịch mới › Sức khoẻ ổ đĩa**.

### Thùng rác

```bat
tFolderAudit-cli.exe --recycle-bin
tFolderAudit-cli.exe --recycle-bin --all-users --json
tFolderAudit-cli.exe --empty-recycle-bin --older-than 30
tFolderAudit-cli.exe --empty-recycle-bin --older-than 30 --all-users --yes --mail alert
tFolderAudit-cli.exe --recycle-bin --path "\\fs01\Data" --alerts --max-gb 50 --max-pct 10
```

`--recycle-bin` in dung lượng, số mục, mục cũ nhất của Thùng rác từng ổ (`--json` cho script). `--empty-recycle-bin` **xoá vĩnh viễn**
– thiếu `--yes` chỉ chạy thử (in sẽ xoá bao nhiêu); `--drive D:` chỉ một ổ. PRO: `--all-users` (mọi tài khoản – chạy bằng quyền quản
trị), `--others` (liệt kê tên mục của người khác), `--path` (máy chủ `\\srv\share` → Thùng rác cục bộ của máy chủ qua `\\srv\X$`;
NAS `#recycle` / `@Recycle` / `.recycle`), `--older-than <ngày>`, `--alerts` (mã thoát 3 khi Thùng rác một ổ ≥ `--max-gb` hoặc
≥ `--max-pct` % dung lượng ổ), `--mail`. Mọi lần làm trống ghi `recycle-log.csv`. Chạy định kỳ: **Lịch & tác vụ › Làm trống Thùng rác**.

### Tìm nhanh theo tên

```bat
tFolderAudit-cli.exe --quick-find "hop dong ext:pdf"
tFolderAudit-cli.exe --quick-find "*.bak size:>1gb" --drive D: --limit 500 --json
tFolderAudit-cli.exe --quick-find "path:KeToan folder: 2026"
```

Tìm file / thư mục theo tên trên cả ổ, không cần quét. Windows + NTFS + chạy bằng quyền quản trị: đọc MFT qua nhật ký USN (vài giây cho
cả triệu file); khác: duyệt thư mục. Mặc định mọi ổ cố định; `--drive` một ổ / thư mục. Cú pháp: các từ (phải có đủ, không phân biệt hoa
thường, gõ không dấu được) · `"cả cụm"` · `*.bak` · `ext:pdf,docx` · `path:<chữ>` · `folder:` / `file:` · `size:>1gb` / `size:<10kb` ·
`modified:>2026-01-01` · `!từ` (loại trừ). Mã thoát `0` có kết quả · `1` không có.

### Khôi phục file bị ẩn (USB bị virus shortcut)

```bat
tFolderAudit-cli.exe --usb-check E:\
tFolderAudit-cli.exe --usb-fix E:\ --quarantine
tFolderAudit-cli.exe --usb-fix E:\ --quarantine --yes
tFolderAudit-cli.exe --usb-undo "%APPDATA%\tFolderAudit\usb-fix\unhide-20261215-101500.csv"
```

`--usb-check` (chỉ đọc, `--json`): thư mục / file bị bật Ẩn + Hệ thống, shortcut giả (trùng tên thư mục bị ẩn hoặc chạy cmd / wscript /
rundll32 / powershell / script), `autorun.inf`, script ở gốc ổ – mã thoát `3` khi có. `--usb-fix` bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc,
`--quarantine` cách ly thêm shortcut giả / autorun / script (không xoá thẳng); thiếu `--yes` chỉ chạy thử. Mỗi lần sửa in tệp nhật ký –
`--usb-undo <nhật ký>` hoàn tác. Không phải phần mềm diệt virus: quét lại USB bằng Windows Security.

### Sao lưu, khôi phục & sửa quyền

```bat
tFolderAudit-cli.exe --perm-backup "D:\Data" --out "E:\Backup\data-acl.tfaacl"
tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl"
tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl" --root "F:\Data" --owner --yes
tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op inherit
tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op orphans --tree --yes
```

`--perm-backup` lưu chủ sở hữu + quyền (ACL) cả cây (`--files` cả file, `--sacl` nhật ký kiểm soát – quyền quản trị) vào `.tfaacl` kèm
tệp `.icacls` – khôi phục được bằng lệnh có sẵn `icacls "<thư mục cha>" /restore <tệp>.icacls` không cần tFolderAudit (Linux: ACL POSIX
qua `getfacl` / `setfacl`). `--perm-restore` liệt kê mục khác bản sao lưu (mã thoát `3`); `--yes` khôi phục đúng các mục đó (`--root`
sang thư mục khác, `--owner` cả chủ sở hữu). `--perm-fix --op inherit | reset | orphans | takeown` (Windows): bật kế thừa · đặt lại mục
con chỉ nhận quyền kế thừa (như `icacls /reset /t`) · xoá tài khoản không xác định · nhận quyền sở hữu cho Administrators; thiếu `--yes`
chỉ chạy thử; có `--yes` thì **tự sao lưu** quyền hiện tại trước (in lệnh hoàn tác). PRO: `--tree`, `--op reset`. Chạy định kỳ:
**Lịch & tác vụ › Sao lưu quyền** (PRO). Mọi thay đổi ghi `perm-fix-log.csv`.

### Kiểm tra truy cập & quyền tạm thời

```bat
tFolderAudit-cli.exe --access-check "\\fs01\Data\Ke toan" --user CONGTY\lan.nguyen
tFolderAudit-cli.exe --grant "\\fs01\Data\Kiem toan 2026" --user CONGTY\kiemtoan --level read --days 7 --reason "Kiểm toán 2026" --yes
tFolderAudit-cli.exe --temp-access-list
tFolderAudit-cli.exe --temp-access-revoke 261215101530123
```

`--access-check` in quyền hiệu lực (chia sẻ + NTFS + mọi nhóm + Từ chối + kế thừa), chỗ đang chặn và các mục quyền khớp (`--json`; mã thoát
`3` = không vào được). `--grant … --level read|modify` thêm một mục quyền (ghi nhật ký); thiếu `--yes` chỉ chạy thử; có `--days N` là
**quyền tạm thời** (PRO) – lịch *Thu hồi quyền tạm thời* (`--temp-access-due`, mỗi giờ) tự thu hồi, email nhắc trước 1 ngày.

### Rà soát quyền định kỳ (Access review)

```bat
tFolderAudit-cli.exe --access-review "\\fs01\Data" --days 14 --send
tFolderAudit-cli.exe --access-review-list
tFolderAudit-cli.exe --access-review-import RaSoatQuyen_KeToan.csv
tFolderAudit-cli.exe --access-review-apply --yes
tFolderAudit-cli.exe --access-review-minutes --out bien-ban.html
```

`--access-review <thư mục>` lập một đợt: mỗi thư mục con (hoặc `--units "A;B\*"`) là một nhóm, liệt kê tài khoản / nhóm có quyền.
`--send` (PRO) gửi mỗi nhóm cho người nhận của nhóm kèm CSV để điền **GIỮ / THU HỒI**; `--if-due 3` chỉ lập đợt mới khi đợt gần nhất đã
quá 3 tháng (lịch *Rà soát quyền định kỳ* dùng). `--access-review-apply` (PRO) thu hồi các mục THU HỒI – tự sao lưu quyền trước; thiếu
`--yes` chỉ chạy thử (mã thoát 2). `--access-review-minutes` ghi biên bản HTML. Không ghi mã đợt = đợt gần nhất.

### Bẫy mã độc tống tiền (file mồi)

```bat
tFolderAudit-cli.exe --canary-place "\\fs01\Data\Ke toan"
tFolderAudit-cli.exe --canary-check
tFolderAudit-cli.exe --canary-watch 59
tFolderAudit-cli.exe --canary-list --json
tFolderAudit-cli.exe --canary-rearm
```

`--canary-place` đặt 2 file mồi (tên đứng đầu / cuối danh sách); `--canary-check` kiểm tra một lần – mã thoát `3` = file mồi bị sửa / xoá /
đổi tên (ghi nhật ký `canary-log.csv`); `--canary-watch <phút>` (PRO) canh liên tục, kiểm tra mỗi 30 giây, gửi email khẩn và (nếu bật)
ngắt phiên SMB người nghi ngờ – lịch *Bẫy mã độc tống tiền* chạy mỗi giờ. `--canary-rearm` đặt lại sau sự cố; `--canary-remove <thư mục|all>`.

### Tăng trưởng gần đây (ai vừa làm đầy ổ?)

```bat
tFolderAudit-cli.exe --recent-growth D:\ --hours 24
tFolderAudit-cli.exe --recent-growth "\\fs01\Data" --hours 168 --alert-gb 100 --html tang-truong.html --mail alert
```

File mới / to lên trong N giờ qua theo chủ sở hữu và thư mục + file lớn nhất. Windows NTFS + quyền quản trị: nhật ký USN (vài giây); khác:
duyệt theo ngày sửa. `--alert-gb N`: mã thoát `3` khi một người thêm ≥ N GB. PRO: `--html`, `--mail`, lịch *Tăng trưởng gần đây*.

### Tài liệu bàn giao máy chủ file, chuyển máy chủ, chi phí lưu trữ

```bat
tFolderAudit-cli.exe --handover D:\Data --html ho-so.html
tFolderAudit-cli.exe --migrate-check --src D:\Data --dst "\\fs-moi\E$\Data"
tFolderAudit-cli.exe --migrate-verify --src D:\Data --dst "\\fs-moi\E$\Data"
tFolderAudit-cli.exe --cost-set 250000 --copies 3 --currency ₫
```

`--handover` tạo tài liệu bàn giao máy chủ file (ổ, chia sẻ & quyền chia sẻ, hạn mức, thư mục chính, lịch, quyền tạm thời, ghi chú bàn giao).
`--migrate-check` / `--migrate-verify` chạy bước kiểm tra trước / xác minh của trợ lý chuyển máy chủ (mã thoát `3` = có chặn / khác biệt).
`--cost-set` lưu đơn giá / TB / tháng để tính chi phí ước tính trong báo cáo (0 = tắt).

## 6. Ma trận phân quyền (chỉ đọc)

```bat
tFolderAudit-cli.exe --perm "\\fs01\Data" --depth 3 --html D:\BaoCao\quyen.html --xlsx D:\BaoCao\quyen.xlsx
tFolderAudit-cli.exe --perm "\\fs01\Data" --perm-profile "Kiểm tra quý" --html "D:\BaoCao\quyen_{date}.html"
```

| Tham số | Tác dụng |
|---|---|
| `--depth <n>` | số level (thư mục gốc = 1, mặc định 3) · `--depth-at "Ke toan=4;Du an\2026=5"` sâu riêng từng nhánh |
| `--skip-dirs` · `--skip-users` | loại thư mục (cả nhánh) / tài khoản khỏi phạm vi kiểm tra |
| `--hide-dirs` · `--hide-users` | ẩn khỏi bảng (vẫn kiểm tra) · `--hide-cols name;dept;note` |
| `--usermap <file.csv>` | `tài khoản;họ tên;phòng ban` – thay tên hiển thị |
| `--codes icacls\|custom\|"R1=R/RX:Chỉ đọc;RW=M/F:Đọc ghi"` | mã quyền trên bảng |
| `--show-admins` | hiện cả SYSTEM, Administrators, CREATOR OWNER… |
| `--no-ldap` | không tra Active Directory |
| `--with-size` | ghi dung lượng dưới tên từng thư mục |
| `--user-sort account\|name` · `--folder-sort az\|za` | sắp xếp |
| `--omit legend;includes;groups;changes;risks;details;data` | bỏ phần trong báo cáo |
| `--compare last\|<file .tps>\|none` · `--no-history` | so với lần kiểm tra trước |

## 7. Quét nhiều nguồn (PRO)

Gộp nhiều ổ / thư mục / chia sẻ thành **một cây** – mỗi nguồn một nhánh. Mặc định xuất báo cáo tổng + mỗi nguồn một báo cáo.

```bat
rem bộ nguồn đã lưu trong giao diện (nút Nguồn quét ▾ › Bộ nguồn quét…)
tFolderAudit-cli.exe --sources "Máy chủ file" --pdf "D:\BaoCao\{unit}_{date}.pdf"

rem hoặc ghi thẳng, ngăn cách |
tFolderAudit-cli.exe --scan "\\fs01\Data|\\fs02\Projects|E:\Archive" --set-name "Máy chủ file" --html D:\BaoCao\tong.html
```

`--split none` = chỉ báo cáo tổng. Nguồn không mở được thì vẫn quét các nguồn còn lại và ghi cảnh báo.
Xu hướng & so sánh lần quét theo tên bộ (`--set-name`).

**Nhập danh sách nguồn** (VD tNetKit › *Xuất chia sẻ cho tFolderAudit*, hoặc tự gõ): mỗi dòng một đường dẫn, hoặc CSV lấy
cột đầu (`;` `,` tab); dòng tiêu đề, dòng `#` và đường dẫn trùng tự bỏ. Lưu bộ nguồn không cần PRO – quét nhiều nguồn mới cần.

```bat
tFolderAudit-cli.exe --import-sources D:\chia-se.csv --name "Chia sẻ LAN"
tFolderAudit-cli.exe --list-sources
tFolderAudit-cli.exe --sources "Chia sẻ LAN" --html D:\BaoCao\chia-se.html --with-perm
```

Bản giao diện mở thẳng: `tFolderAudit.exe --source-file D:\chia-se.csv --name "Chia sẻ LAN"` (lưu rồi quét) hoặc
`tFolderAudit.exe --source-set "Chia sẻ LAN"`; thêm `--page perm|files|tree|types|ages|units|dup|security|volume` để
quét xong mở thẻ đó (VD `tFolderAudit.exe "\\NAS01\Public" --page files`).

## 8. Email & cảnh báo theo ngưỡng (PRO)

Cấu hình máy chủ SMTP, người nhận và ngưỡng một lần ở giao diện: **Cài đặt › Email & cảnh báo** (bản máy chủ: trang Cài đặt).

```bat
rem thử cấu hình email
tFolderAudit-cli.exe --mail-test --mail-to it@congty.vn

rem quét, luôn gửi báo cáo (đính kèm PDF)
tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\BaoCao\{name}_{date}.pdf" --mail always

rem chỉ gửi khi có cảnh báo (ổ sắp đầy, tăng đột biến, vượt hạn mức, mã độc tống tiền)
tFolderAudit-cli.exe --sources "Máy chủ file" --pdf "D:\BaoCao\{unit}_{date}.pdf" --mail alert --mail-to "it@congty.vn;sep@congty.vn"

rem chỉ kiểm tra ngưỡng, in ra màn hình
tFolderAudit-cli.exe --scan "\\fs01\Data" --alerts
```

`--mail always|alert|never` · `--mail-to "<địa chỉ;…>"` thay người nhận đã lưu. Thư có cảnh báo ở đầu, tóm tắt thay đổi so với
lần quét trước (5 thư mục tăng nhiều nhất), báo cáo đính kèm (quá giới hạn dung lượng thì chỉ ghi đường dẫn). Dấu hiệu mã độc
tống tiền được đánh dấu **KHẨN** ở tiêu đề và gửi thêm danh sách *Cảnh báo KHẨN gửi thêm tới*.

- **Chống gửi lặp**: `--mail alert` chỉ gửi khi có cảnh báo **mới**, **nặng hơn** hoặc tới hạn **nhắc lại** (Cài đặt › Email &
  cảnh báo › Chống làm phiền); cảnh báo đã hết được ghi "đã hết". Khoá theo thư mục quét, đổi bằng `--mail-scope <khoá>`.
- `--mail-attach link` chỉ ghi đường dẫn báo cáo (không đính kèm) · `--mail-attach none` không nhắc tới file.
- `--mail-units`: tách báo cáo theo nhóm dữ liệu và gửi mỗi nhóm cho người nhận của nhóm (Cài đặt › Người nhận báo cáo);
  người nhận chung vẫn nhận bản tổng hợp.
- Kiểm tra quyền (`--perm`) và kiểm tra SHA-256 (`--verify`) cũng nhận `--alerts` / `--mail`: rủi ro mức cao / trung bình,
  quyền thay đổi so với lần trước · file bị sửa / thiếu / mới so với danh mục.
Biến môi trường ghi đè cấu hình (tiện cho Docker): `TFA_SMTP_HOST`, `TFA_SMTP_PORT`, `TFA_SMTP_SECURITY` (0 không mã hoá ·
1 STARTTLS · 2 SSL), `TFA_SMTP_USER`, `TFA_SMTP_PASSWORD`, `TFA_SMTP_FROM`, `TFA_SMTP_TO`.

**Gửi qua Microsoft 365 (Microsoft Graph – BẢN THỬ NGHIỆM, cần `--experimental`):** không cần máy chủ SMTP / mật khẩu – đăng
nhập một lần bằng mã thiết bị (quyền `Mail.Send`), thư gửi từ hộp thư của tài khoản đó. Cần Client ID ứng dụng đăng ký trong
Microsoft Entra ID (quyền ủy quyền `Mail.Send`, bật *Allow public client flows*). Thư qua Graph tối đa 4 MB nên đính kèm
giới hạn 2 MB.

```bat
tFolderAudit-cli.exe --experimental --mail-login --client-id <Client ID> --tenant congty.onmicrosoft.com
tFolderAudit-cli.exe --experimental --mail-test --mail-to it@congty.vn
rem quay lại SMTP
tFolderAudit-cli.exe --mail-via smtp
```

## 9. Nguồn quét từ xa – FTP / SFTP / OneDrive / SharePoint (BẢN THỬ NGHIỆM)

Đang **khoá** mặc định. Bật cho một lần chạy bằng `--experimental`, hoặc bật hẳn ở **Cài đặt › Tính năng thử nghiệm**
(hay biến môi trường `TFA_EXPERIMENTAL=1`). Chỉ đọc danh sách thư mục & file (tên, dung lượng, ngày sửa) – không tải nội
dung file, không sửa gì trên máy chủ. OneDrive / SharePoint là PRO.

```bat
rem tạo kết nối (mật khẩu qua biến môi trường để không lộ trên dòng lệnh)
set TFA_REMOTE_PASSWORD=mat-khau
tFolderAudit-cli.exe --remote-save NAS01 --kind ftps --host nas01.congty.local --user baocao --root /data --insecure
set TFA_REMOTE_PASSWORD=

tFolderAudit-cli.exe --remote-list
tFolderAudit-cli.exe --experimental --remote-test NAS01
tFolderAudit-cli.exe --experimental --scan "ftp://NAS01/Ke toan" --html D:\BaoCao\nas01.html
tFolderAudit-cli.exe --experimental --scan "sftp://baocao@10.0.0.5/srv/data" --csv D:\BaoCao\srv.csv
```

- Đường dẫn: `<loại>://<tên kết nối hoặc máy>/<thư mục>` – loại: `ftp`, `ftps`, `sftp`, `onedrive`, `sharepoint`.
  Ghi thẳng máy chủ (không tạo kết nối) thì không có mật khẩu: FTP ẩn danh, SFTP dùng khoá SSH của máy.
- `--remote-save <tên> --kind …` tạo / sửa: `--host`, `--port`, `--user`, `--password` (nên dùng `TFA_REMOTE_PASSWORD`),
  `--root`, `--insecure` (FTPS chứng chỉ tự ký), `--hostkey <SHA256>` (SFTP), `--site`, `--library`, `--tenant`,
  `--client-id` (OneDrive / SharePoint). Xoá: `--remote-delete <tên>`.
- OneDrive / SharePoint đăng nhập bằng **mã thiết bị** trong giao diện (nút *Đăng nhập Microsoft…* ở hộp thoại kết nối);
  cần Client ID ứng dụng đăng ký trong Microsoft Entra ID (ứng dụng dùng chung của tinsoftware sẽ có sau).
- SFTP trên Windows dùng `curl\curl.exe` có sẵn trong gói portable (thư viện SSH libssh2) – giải nén đủ cả thư mục `curl`
  cạnh `tFolderAudit.exe`. Nên ghi vân tay khoá máy chủ `--hostkey SHA256:…` (lấy bằng
  `ssh-keyscan <máy> | ssh-keygen -lf -` trên máy tin cậy); để trống thì không kiểm tra khoá máy chủ.
- Dùng được trong bộ nguồn quét: `--scan "\\fs01\Data|ftp://NAS01/data" --set-name "Tất cả" --experimental`.

## 10. Công cụ thay đổi dữ liệu – luôn chạy thử trước

Các lệnh dưới đây **có thay đổi dữ liệu**. Luôn chạy với `--dry-run` (chỉ lập kế hoạch, kèm `--plan-csv <file>` để xem
danh sách) trước khi chạy thật. Mọi lần chạy thật ghi **nhật ký CSV** và hoàn tác được.

### Tạo thư mục hàng loạt

```bat
tFolderAudit-cli.exe --mkdirs "Phòng ban" --root "\\fs01\Data" --data D:\ds-phong-ban.csv --dry-run
tFolderAudit-cli.exe --mkdirs "Phòng ban" --root "\\fs01\Data" --data D:\ds-phong-ban.csv
```

Chỉ tạo thư mục mới – không xoá, đổi tên hay động tới file / phân quyền. `--no-accent` bỏ dấu · `--no-header`.

### Sao chép & di chuyển hàng loạt

```bat
tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --dry-run --plan-csv D:\kehoach.csv
tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --acl --verify
tFolderAudit-cli.exe --copy "D:\Scan" --dest "\\fs01\Data\Scan" --move --filter "ext=pdf; age>=1"
tFolderAudit-cli.exe --copy-job "Sao lưu tối"
tFolderAudit-cli.exe --undo-copy "<nhật ký .csv in ra ở dòng Log:>"
```

`--move` di chuyển · `--mirror` đồng bộ một chiều (PRO – file thừa ở đích chỉ dời đi khi thêm `--confirm-extras`;
`--extras quarantine|recycle|keep`) · `--conflict skip|newer|diff|always|rename` · `--filter "<điều kiện như --find>"` ·
`--exclude` · `--acl` giữ quyền NTFS · `--verify` xác minh SHA-256 (PRO) · `--no-backup` · `--subdir` ·
`--engine auto|builtin|robocopy`.

### Sắp xếp file theo quy tắc

```bat
tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype --dry-run
tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype
tFolderAudit-cli.exe --organize "Dọn thư mục Scan" --plan-csv D:\kehoach.csv --dry-run
tFolderAudit-cli.exe --undo-organize "<nhật ký .csv in ra ở dòng Log:>"
```

Mẫu dựng sẵn: `bytype` (xếp theo loại) · `photos` (ảnh & video theo năm/tháng) · `archive` (file cũ → Lưu trữ) ·
`cleanup` (file tạm cũ → Thùng rác); `--recurse` gồm thư mục con. `--organize-watch <bộ quy tắc>` theo dõi thư mục,
tự sắp xếp khi có file mới (PRO, chạy tới khi bấm Ctrl+C).

### So sánh thư mục (chỉ đọc)

```bat
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --cmp-html D:\BaoCao\so-sanh.html
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --content --cmp-csv D:\BaoCao\khac.csv
tFolderAudit-cli.exe --verify "E:\Archive\danhmuc_sha256.csv"
```

`--content` so nội dung (PRO) · `--acl` so quyền NTFS (PRO) · `--list-same` · `--against <danh mục .csv/.sha256>` =
kiểm tra theo danh mục · `--verify <danh mục> [--root <thư mục>] [--quick]` (PRO). Mã thoát **3** = có khác biệt.
Luôn in **kết luận** `ĐÃ ĐỦ` / `CHƯA ĐỦ` (A đã lưu đủ ở B chưa). `--anywhere` (PRO): tìm bản trùng nội dung ở bất kỳ đâu trong B.

**Xoá ở A các file đã có ở B** (PRO – chỉ file đã xác minh trùng từng byte, đọc lại cả hai bên ngay trước khi xoá, B không bị đụng tới):

```bat
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\LuuTru\Data" --anywhere --delete-verified --dry-run
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\LuuTru\Data" --anywhere --delete-verified quarantine --yes
tFolderAudit-cli.exe --undo-quarantine "D:\tFolderAudit-CachLy\20261227-090000"
```

`--delete-verified quarantine|recycle|delete` (mặc định `quarantine`) · chỉ chạy khi kết luận **ĐÃ ĐỦ** – thêm `--partial` để chỉ
xử lý phần đã xác minh · `--dry-run` chạy thử · `--yes` chạy thật · `--quarantine-dir <thư mục>` · từ chối khi A và B lồng nhau.
`--undo-quarantine <nhật ký | thư mục cách ly>` trả file về chỗ cũ (dùng cả cho cách ly của Tìm trùng). Mã thoát **3** = có file bỏ qua.

## 11. Chạy theo lịch

### Lịch & tác vụ (khuyên dùng)

Tạo lịch trong giao diện: **Cài đặt › Lịch & tác vụ › Lịch mới** – quét dung lượng, kiểm tra quyền, dung lượng + phân quyền,
kiểm tra SHA-256, sao chép, sắp xếp. Lịch lưu ở `jobs.ini` (thư mục cấu hình); Task Scheduler chỉ gọi:

```bat
tFolderAudit-cli.exe --list-jobs
tFolderAudit-cli.exe --job <mã lịch | tên lịch>
```

Mỗi lần chạy: thư mục `<thư mục lưu>\<yyyy-mm-dd_hhnnss>\` (báo cáo + `run.log`), nhật ký `job-log\<mã>.csv`, giữ N lần gần
nhất; không chạy chồng (lịch khác đang chạy thì chờ tới 90 phút); lịch lỗi / lịch khác không chạy đúng hẹn → email (Cài đặt ›
Email & cảnh báo). Tác vụ Windows tạo bằng XML: **chạy bù khi lỡ giờ** (máy tắt), không chạy chồng, giới hạn 12 giờ; chọn
*Tài khoản khác* để chạy cả khi không đăng nhập (mật khẩu chỉ đưa cho Windows, không lưu).

### Windows – Task Scheduler (tự tạo)

Tự tạo bằng `schtasks` (chạy cửa sổ lệnh với quyền quản trị):

```bat
schtasks /Create /TN "tFolderAudit\Quét Data" /SC WEEKLY /D MON /ST 07:00 /RL HIGHEST /F ^
  /TR "\"C:\Tools\tFolderAudit\tFolderAudit-cli.exe\" --scan \"\\fs01\Data\" --pdf \"D:\BaoCao\{name}_{date}.pdf\" --mail alert"
```

Tài khoản chạy lịch phải đọc được chia sẻ mạng (thường dùng tài khoản dịch vụ, chọn *Run whether user is logged on or not*).

### Linux / NAS – cron

```bash
# 7:00 thứ Hai hằng tuần
0 7 * * 1 /usr/local/bin/tfolderaudit --scan /volume1/data --pdf "/volume1/baocao/{name}_{date}.pdf" --mail alert
```

### Bản máy chủ có giao diện web (NAS / Docker / Windows Server)

```bat
tFolderAudit-cli.exe --serve --port 8080 --data "D:\Shares" --reports "E:\BaoCao"
```

Đặt lịch, chọn thư mục, email trên trình duyệt. Biến môi trường: `TFA_PORT`, `TFA_DATA` (nhiều vùng cách `;`),
`TFA_REPORTS`, `TFA_CONFIG`, `TFA_PASSWORD` (mật khẩu quản trị ban đầu). Chi tiết: `docs/gd6-nas.md`.

## 12. Kích hoạt Pro

Các tính năng **PRO** (email & cảnh báo, quét nhiều nguồn, danh mục SHA-256, OneDrive / SharePoint, lập lịch / đồng bộ /
xác minh khi sao chép, theo dõi thư mục, so sánh theo nội dung / quyền / tìm ở bất kỳ đâu trong B, xoá ở A các file đã có ở B) được **dùng thử 30 ngày** từ lần chạy đầu. Sau đó
cần mã kích hoạt; phần miễn phí vẫn dùng bình thường. Khi tính năng PRO đang khoá, lệnh trả mã thoát **2**.

```bat
rem xem tình trạng + mã máy (mã thoát 0 = Pro đang mở, 2 = đang khoá)
tFolderAudit-cli.exe --license

rem kích hoạt online bằng mã ngắn (cần Internet – máy chủ đếm số máy)
tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR

rem máy không ra Internet: xem mã máy, lấy mã dài cho đúng máy này ở tbox.tinsoftware.net/activate/tfolderaudit
rem (bằng điện thoại / máy khác – nhập mã ngắn + mã máy), rồi kích hoạt bằng mã dài / file .lic
tFolderAudit-cli.exe --machine-id
tFolderAudit-cli.exe --activate "D:\tFolderAudit.lic"

rem gỡ mã khỏi máy này (mã online: trả lại 1 chỗ máy để dùng ở máy khác)
tFolderAudit-cli.exe --deactivate
```

- Mã **vĩnh viễn**: dùng mãi; được cập nhật bản mới tới *hạn cập nhật* – bản phát hành sau hạn đó khoá PRO (bản cũ vẫn dùng).
- Mã **theo năm**: hết hạn thì tính năng PRO khoá lại cho tới khi gia hạn.
- Docker / NAS: đặt `TFA_LICENSE` = mã dài hoặc đường dẫn file `.lic` (gắn file vào container), hoặc nhập ở giao diện web
  › Cài đặt › Kích hoạt Pro.
- Kích hoạt online gửi lên máy chủ tinsoftware: mã ngắn, **mã máy** (mã băm, không lộ thông tin phần cứng), tên máy, số
  phiên bản – không gửi gì về dữ liệu đã quét.

## 13. Cập nhật

```bat
tFolderAudit-cli.exe --check-update
tFolderAudit-cli.exe --update
```

`--check-update` trả mã thoát **10** khi có bản mới · `--update` (Windows) tải, kiểm tra SHA-256 và thay file cạnh exe ·
`--force` cài lại · `--source 1|2|3` chỉ hỏi một nguồn.

## 14. Trợ lý AI – máy chủ MCP (PRO)

Cho trợ lý AI (Claude Desktop / Claude Code, VS Code Copilot – chế độ Agent, Cursor…) gọi tFolderAudit qua **MCP (Model Context
Protocol)** để trả lời bằng số liệu thật: "ổ D đầy vì đâu?", "ai ghi được thư mục Kế toán?", "dọn được bao nhiêu?", "bản sao lưu
SQL có đều không?". Trợ lý AI tự chạy chương trình – người dùng không gõ lệnh.

**Cách nhanh nhất – tự thêm** (khuyên dùng): app › **Cài đặt › Trợ lý AI (MCP)** › *Thêm vào mọi trợ lý AI có trên máy* (hoặc
*Thêm / sửa* từng dòng), hoặc dòng lệnh:

```bat
tFolderAudit-cli.exe --mcp-clients
tFolderAudit-cli.exe --mcp-install all
tFolderAudit-cli.exe --mcp-install claude-desktop --mcp-roots "D:\Data;\\fs01\share"
tFolderAudit-cli.exe --mcp-uninstall cursor
```

Hỗ trợ: `claude-desktop` (cả bản Microsoft Store – app đọc tệp trong `%LOCALAPPDATA%\Packages\Claude_…\LocalCache\Roaming\Claude\`,
không phải `%APPDATA%\Claude\`; tFolderAudit ghi vào mọi bản tìm thấy) · `claude-code` (qua `claude mcp add --scope user`) · `cursor` ·
`windsurf` · `antigravity` (`~/.gemini/config/mcp_config.json`) · `gemini-cli` · `vscode` (`mcp.json` cấp người dùng) · `cline` ·
`codex` (`~/.codex/config.toml`) · `lmstudio`. Mỗi lần ghi: sao lưu `<tệp>.bak-tfa-<thời gian>`, giữ nguyên mọi mục khác, tự sửa tệp
lỗi do dán thêm khối `{ }` hoặc dán `mcpServers` nhầm vào trong `"preferences"`. Xong: thoát hẳn trợ lý AI rồi mở lại.

**Trên máy (stdio) – từng bước**

Cần: tFolderAudit đã giải nén (VD `D:\tFolderAudit\`), bản quyền PRO hoặc đang dùng thử. Lấy đoạn cấu hình đúng đường dẫn máy bạn ở
app › **Cài đặt › Trợ lý AI (MCP)** (nút Sao chép) hoặc `tFolderAudit-cli.exe --mcp-config`.

*Claude Desktop* (app Claude trên máy tính – gói Free cũng dùng được):

1. Mở Claude Desktop › **Settings › Developer › Edit Config** – mở đúng tệp `claude_desktop_config.json` mà Claude đang dùng
   (đừng tự tìm tệp trong thư mục AppData – có thể có nhiều bản).
2. **Tệp trống / chỉ có `{}`**: thay toàn bộ bằng
   ```json
   {
     "mcpServers": {
       "tfolderaudit": {
         "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe",
         "args": ["--mcp"]
       }
     }
   }
   ```
3. **Tệp đã có nội dung** (thường có `"preferences": { … }`): **KHÔNG** dán thêm một khối `{ … }` thứ hai ở cuối – tệp JSON chỉ có
   **một** cặp `{ }` ngoài cùng. Thêm `"mcpServers"` vào **bên trong** cặp ngoài cùng đó, **trước dấu `}` cuối tệp**, và thêm **dấu phẩy**
   sau mục đứng trước:
   ```json
   {
     "preferences": {
       …giữ nguyên…
     },
     "mcpServers": {
       "tfolderaudit": {
         "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe",
         "args": ["--mcp"]
       }
     }
   }
   ```
   Đã có `"mcpServers"` (server khác) thì chỉ thêm khối `"tfolderaudit": { … }` vào trong đó (cách server trước bằng dấu phẩy).
   Đường dẫn trong JSON viết `\\` (hai gạch chéo).
4. Lưu, **thoát hẳn** Claude (chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại.
5. Kiểm tra: **Settings › Developer** thấy `tfolderaudit` · *running*. Báo *Couldn't load app settings … Unexpected non-whitespace
   character after JSON* = tệp có hai khối `{ }` (làm lại bước 3); *Expected ',' or '}'* = thiếu / thừa dấu phẩy. Server báo lỗi:
   **Open Logs Folder** › `mcp-server-tfolderaudit.log`; chạy thử `"D:\tFolderAudit\tFolderAudit-cli.exe" --mcp` trong cmd – in một
   dòng JSON rồi chờ là đúng (Ctrl+C thoát).

*Claude Code* (dòng lệnh – cấu hình riêng, KHÔNG dùng chung với Claude Desktop):

```bat
claude mcp add --scope user tfolderaudit -- "D:\tFolderAudit\tFolderAudit-cli.exe" --mcp
claude mcp list
```

`claude mcp list` hiện `tfolderaudit … ✓ Connected` là được (`--scope user` = dùng ở mọi thư mục; bỏ đi = chỉ dự án hiện tại).
Trong phiên Claude Code gõ `/mcp` để xem công cụ. Gỡ: `claude mcp remove tfolderaudit`.

*VS Code (Copilot – chế độ Agent) / Cursor*: tạo `.vscode/mcp.json` (Cursor: `.cursor/mcp.json`) theo đoạn mẫu ở trang Cài đặt.

`--mcp-roots "D:\Data;\\fs01\share"` (thêm vào `args`) chỉ cho phép các thư mục này · `--mcp-allow-write` bật công cụ ghi (xem dưới).

**Kết nối xong dùng thế nào** – cứ hỏi bằng lời trong khung chat, **nêu rõ thư mục / ổ**; trợ lý AI tự gọi tFolderAudit (lần đầu
Claude hỏi quyền chạy công cụ – chọn *Allow* / *Always allow*). Lần đầu với một thư mục, trợ lý chạy `scan` (thư mục lớn mất vài phút),
các câu sau dùng lại kết quả trong phiên. Ví dụ:

- *"Dùng tfolderaudit quét D:\Data – thư mục nào chiếm nhiều nhất, file nào lớn nhất?"*
- *"Trong \\fs01\KeToan có file trùng không, dọn được bao nhiêu GB? Lập kế hoạch dọn an toàn."*
- *"Video, file nén cũ hơn 1 năm trong D:\Data – liệt kê 20 file lớn nhất."*
- *"Ai ghi / xoá được thư mục D:\Data\KeToan? Có rủi ro phân quyền nào không?"*
- *"Ổ D tăng nhanh thế nào, bao giờ đầy?"* · *"Kiểm tra bảo mật D:\Data (dấu hiệu mã độc tống tiền)."*
- *"Sức khoẻ ổ đĩa máy này thế nào, ổ nào sắp phải thay?"* (công cụ `disk_health` – cần chạy Claude bằng quyền quản trị)
- *"Xuất báo cáo dung lượng D:\Data ra HTML."* · Mẫu lệnh sẵn: trong khung chat bấm **+** › chọn mẫu của tfolderaudit
  (`storage_audit`, `cleanup_plan`, `permission_review`, `backup_health`, `security_check`).

**Máy chủ / NAS (HTTP)** – bản `--serve`: trang web **Cài đặt › Trợ lý AI (MCP)** › *Bật & tạo token* (token chỉ hiện một lần; lưu
dạng mã băm), hoặc biến môi trường `TFA_MCP_TOKEN` (Docker). Địa chỉ `http://<máy-chủ>:8080/mcp` (POST, `Authorization: Bearer <token>`),
phạm vi = vùng dữ liệu `--data`. Truy cập từ Internet: đặt sau reverse proxy HTTPS.

```bash
claude mcp add --transport http tfolderaudit http://nas:8080/mcp --header "Authorization: Bearer tfa_…"
```

| Công cụ | Làm gì (mặc định **chỉ đọc**) |
|---|---|
| `scan` | quét thư mục (giữ trong phiên – các công cụ khác dùng lại), tổng dung lượng, 10 thư mục lớn nhất |
| `top_folders` · `largest_files` | thư mục / file lớn nhất (theo thư mục con, nhiều cấp) |
| `find_files` | tìm theo điều kiện như `--find` (`type=video; size>=1GB; age>=365`…), chia trang |
| `files_by_type` | theo nhóm loại file; `real_type` = nhận diện loại thật (đổi đuôi, giả dạng, không khớp) |
| `duplicates` | trùng nội dung / tên / tên gần giống / chuỗi sao lưu (chính sách giữ, sức khoẻ) |
| `permissions` · `permission_risks` | ma trận phân quyền (NTFS / POSIX, AD) · ngoại lệ & rủi ro kèm khuyến nghị |
| `security_scan` | dấu hiệu mã độc tống tiền, EFS, đường dẫn dài, tên lỗi… |
| `recycle_bin` · `empty_recycle_bin` | Thùng rác từng ổ / người dùng · làm trống (công cụ ghi – 2 bước, không hoàn tác) |
| `access_check` · `grant_access` | Quyền hiệu lực của một tài khoản ở thư mục và chỗ đang chặn · cấp quyền đọc / sửa (công cụ ghi – 2 bước; days > 0 = tạm thời, PRO) |
| `temp_access_list` | Danh sách quyền tạm thời (thư mục, tài khoản, hết hạn, trạng thái) |
| `access_review` | Các đợt rà soát quyền định kỳ: ai có quyền ở từng nhóm, quyết định GIỮ / THU HỒI, đã thu hồi chưa |
| `ransomware_canaries` | Bẫy mã độc tống tiền: trạng thái file mồi, kiểm tra ngay (chỉ đọc) |
| `recent_growth` | File mới / to lên trong N giờ qua theo chủ sở hữu & thư mục (ai vừa làm đầy ổ) |
| `quick_find` | Tìm nhanh theo tên trên cả ổ (NTFS: chỉ mục MFT / USN giữ trong bộ nhớ, tự cập nhật) |
| `usb_check` · `usb_fix` | USB bị virus shortcut: tìm file bị ẩn / shortcut giả · hiện lại + cách ly (công cụ ghi – 2 bước, hoàn tác được) |
| `perm_backup` · `perm_fix` | Sao lưu quyền thư mục (ACL) · sửa quyền (công cụ ghi – 2 bước, tự sao lưu trước, PRO) |
| `disk_health` | sức khoẻ ổ đĩa (S.M.A.R.T.) của máy: trạng thái, kết luận, tuổi thọ, TBW, xu hướng & dự báo |
| `compare_previous` · `growth_trend` | so với lần quét trước · tốc độ tăng, dự báo đầy ổ |
| `export_report` | xuất báo cáo HTML / PDF / CSV chuẩn (thư mục `mcp-reports` trong thư mục cấu hình) |

Kèm **tài nguyên** (`tfa://session`, hướng dẫn dòng lệnh, cú pháp tìm) và **mẫu lệnh**: `storage_audit`, `permission_review`,
`cleanup_plan`, `backup_health`, `security_check`.

**Công cụ ghi** (chỉ khi `--mcp-allow-write` / tích ở trang Cài đặt của máy chủ): `quarantine_duplicates` (dời bản thừa vào thư mục
cách ly), `fix_extensions` (sửa đuôi về đúng loại), `undo_quarantine`, `undo_fix_extensions`. Luôn **2 bước**: gọi lần 1 nhận kế
hoạch + **mã xác nhận** (trợ lý AI phải hỏi người dùng), gọi lần 2 kèm mã mới làm; mọi thao tác hoàn tác được và ghi nhật ký.
Không có công cụ xoá vĩnh viễn.

- Mỗi lần gọi ghi `mcp-log.csv` (thư mục cấu hình). Kết quả trả cho trợ lý AI (tên thư mục, file, tài khoản, dung lượng) **được gửi
  tới nhà cung cấp AI** đó – cân nhắc với dữ liệu nhạy cảm, dùng `--mcp-roots` để giới hạn.
- Kết quả chia trang (`limit` ≤ 500, `offset`). Kiểm thử: `npx @modelcontextprotocol/inspector tFolderAudit-cli.exe --mcp`.
- Tính năng PRO: khi chưa kích hoạt / hết dùng thử, công cụ trả thông báo kích hoạt.

### Liên kết app tinsoftware (tKit Link)

Các app máy tính của tinsoftware (tFolderAudit, tNetKit, tVideoAuto) tự ghi danh khi mở (`HKCU\Software\tinsoftware\Apps\<app>`;
Linux / macOS `~/.config/tinsoftware/apps.ini`) để tìm thấy nhau – VD tNetKit gửi danh sách thư mục chia sẻ sang
`tFolderAudit.exe --source-file <csv> --name <tên>`.

- `tFolderAudit-cli --capabilities` – in JSON một dòng: phiên bản, các tham số tFolderAudit nhận (`page`, `source-file`,
  `source-set`, `import-sources`, `list-sources`, `mcp`), đường dẫn exe.
- `tFolderAudit-cli --find-app tnk` (`tfa` / `tnk` / `tva`) – app đó ở đâu, phiên bản, tìm thấy từ đâu (`manual` · `registry` ·
  `sibling` · `installed` · `known`); chưa có → mã thoát 1 và thư mục sẽ cài tự động.

**Extension trình duyệt tKit tinsoftware** (Native Messaging – trình duyệt tự chạy `tFolderAudit-cli`, không mở cổng mạng):

```bat
tFolderAudit-cli.exe --browser-status
tFolderAudit-cli.exe --browser-install
tFolderAudit-cli.exe --browser-install chrome,edge
tFolderAudit-cli.exe --browser-uninstall
```

- `--browser-install [ds]` đăng ký `net.tinsoftware.tfa` cho mọi trình duyệt có trên máy (hoặc đúng danh sách `chrome`, `edge`,
  `chromium`, `brave`, `coccoc`, `firefox`) – chỉ tài khoản đang dùng (HKCU / thư mục home), không cần quyền quản trị; mã thoát 1 khi
  không thấy trình duyệt nào. `--browser-uninstall [ds]` gỡ (không danh sách = mọi trình duyệt đã kết nối).
- Lệnh extension gọi: `tfa.open` (đường dẫn `C:\…` / `\\máy\chia sẻ\…` / `file:///…` + trang `tree|perm|files|types|ages|dup|security|volume|disk`
  → mở `tFolderAudit.exe "<thư mục>" --page <trang>`; thư mục không có → lỗi `not_found`) · `tfa.downloads` (thư mục Tải về,
  trang `files`) · `tkit.open` (trang mở thẳng không quét: `access`, `growth`, `tempaccess`, `migrate`, `canary`, `review`,
  `openfiles`, `permfix`, `copy`) · `tkit.status` (lần quét gần nhất). Chương trình nhận chỉ mở app – không quét, không đọc tệp.

## 15. Docker

```bash
# một lần quét, báo cáo ghi vào ./reports
docker run --rm -v /srv/congty:/data:ro -v ./reports:/reports -v ./config:/config tfolderaudit \
  --scan /data --html /reports/data.html --csv /reports/data.csv

# gửi email kèm báo cáo (cấu hình SMTP bằng biến môi trường)
docker run --rm -v /srv/congty:/data:ro -v ./reports:/reports \
  -e TFA_SMTP_HOST=smtp.office365.com -e TFA_SMTP_PORT=587 -e TFA_SMTP_SECURITY=1 \
  -e TFA_SMTP_USER=baocao@congty.vn -e TFA_SMTP_PASSWORD=... -e TFA_SMTP_TO=it@congty.vn \
  tfolderaudit --scan /data --pdf /reports/data.pdf --mail always
```

Gắn thư mục dữ liệu ở chế độ chỉ đọc (`:ro`) khi chỉ kiểm kê.

## 16. Biến môi trường

| Biến | Tác dụng |
|---|---|
| `TFA_LANG` | `vi` / `en` |
| `TFA_CONFIG` | thư mục cấu hình cố định |
| `TFA_PORT`, `TFA_DATA`, `TFA_REPORTS`, `TFA_PASSWORD` | bản máy chủ |
| `TFA_MCP_TOKEN` | token MCP của bản máy chủ (trợ lý AI – mục 14) |
| `TFA_SMTP_HOST` … `TFA_SMTP_TO` | ghi đè cấu hình email (mục 8) |
| `TFA_EXPERIMENTAL=1` | bật tính năng thử nghiệm (nguồn quét từ xa) |
| `TFA_REMOTE_PASSWORD` | mật khẩu cho `--remote-save` |
| `TFA_LICENSE` | mã kích hoạt Pro (mã dài hoặc đường dẫn file `.lic`) – tiện cho Docker / NAS |

## 17. Công thức hay dùng

| Việc | Lệnh |
|---|---|
| Báo cáo dung lượng hằng tuần cho lãnh đạo, gửi email | `--scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf" --mail always` |
| Mỗi phòng ban một báo cáo | `--scan "\\fs01\Data" --units "*" --split unit --pdf "D:\BaoCao\{unit}_{date}.pdf"` |
| Tìm file Outlook (.pst) lớn | `--scan "\\fs01\Users" --find "ext=pst; size>=2GB" --find-csv D:\BaoCao\pst.csv` |
| File không ai sửa hơn 3 năm | `--scan "\\fs01\Data" --find "age>=1095" --find-csv D:\BaoCao\cu.csv` |
| Cảnh báo mã độc tống tiền mỗi giờ | lịch mỗi giờ: `--scan "\\fs01\Data" --alerts --mail alert --no-history` |
| Kiểm tra quyền thư mục mỗi quý | `--perm "\\fs01\Data" --perm-profile "Kiểm tra quý" --xlsx "D:\BaoCao\quyen_{date}.xlsx"` |
| Kiểm tra bản sao lưu còn nguyên | `--verify "E:\Backup\danhmuc_sha256.csv"` (mã 3 = có khác biệt) |
| Sơ đồ thư mục dán vào tài liệu | `--scan "\\fs01\Data" --tree-txt D:\cay.txt --tree-depth 3 --tree-unicode` |
