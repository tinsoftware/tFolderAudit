# Giai đoạn 2 – Kiểm toán phân quyền (Permission Audit)

> Trạng thái: **đã duyệt hướng (03/12/2026)** – xem mục 9 *Quyết định*. Ý tưởng gốc của người dùng (bảng Excel ma trận phân quyền phòng ban
> đang quản lý tay); Claude chuẩn hoá theo thuật ngữ & cách làm chuẩn của Windows / NTFS / Active Directory.
> Nguyên tắc: **chỉ đọc – không sửa quyền**. Mọi chữ trên giao diện / báo cáo chuẩn bị song ngữ VI / EN.

## 1. Bài toán (từ bảng Excel hiện tại)

Bảng tay đang làm: gốc `Phong ban\Ke hoach\Du an A` → hàng là **người dùng** (mã tài khoản + họ tên),
cột là **thư mục** chia theo **Level 1 / 2 / 3**, ô ghi **R** (chỉ đọc) / **RW** (đọc ghi), có ghi chú `RW*`, tên chưa rõ `?…`,
dòng tô vàng = người mới / thay đổi kèm ngày. Nhược điểm: gõ tay, dễ lệch với quyền thật trên máy chủ, không biết quyền
đến từ đâu (trực tiếp hay qua nhóm, cấp ở thư mục nào), không phát hiện quyền thừa.

tFolderAudit sẽ **đọc quyền thật** (ACL NTFS + quyền Share + nhóm AD) và **dựng lại đúng bảng đó tự động**, thêm màu
theo cấp cấp quyền, ngoại lệ và so sánh giữa các lần kiểm tra.

## 2. Thuật ngữ chuẩn (VI – EN)

| Tiếng Việt trên giao diện | Chuẩn EN | Giải thích ngắn |
|---|---|---|
| Danh sách quyền | ACL (Access Control List) | Danh sách quyền gắn với một thư mục |
| Mục quyền | ACE (Access Control Entry) | Một dòng: ai – cho phép / từ chối – quyền gì – áp dụng cho đâu |
| Đối tượng được cấp quyền | Trustee / Security principal | Người dùng, nhóm, máy, SID |
| Quyền đặt riêng | Explicit permission | Đặt ngay trên thư mục này (không kế thừa) |
| Quyền kế thừa | Inherited permission | Nhận từ thư mục cha |
| Nguồn cấp quyền | Inheritance source | Thư mục nơi quyền được đặt riêng |
| Tắt kế thừa | Inheritance disabled (protected ACL) | Thư mục không nhận quyền từ cha |
| Phạm vi áp dụng | Propagation / Applies to | Thư mục này / thư mục con / file |
| Quyền hiệu lực | Effective access | Quyền cuối cùng sau khi cộng mọi nhóm, trừ Từ chối, giao với quyền Share |
| Đường cấp quyền | Access path | VD: Người dùng → nhóm A → nhóm B → thư mục |
| Chủ sở hữu | Owner | |
| không xác định | Orphaned / Unresolved SID | Tài khoản đã xoá, còn sót trong ACL (bảng tay đang ghi `?…`) |
| Mã quyền | Permission code | Mã chuẩn icacls (F, M, RX, R, W) + nhóm mã tự đặt tuỳ chọn |
| Quyền NTFS chuẩn | Full control · Modify · Read & execute · List folder contents · Read · Write · Special | Tên đúng như tab Security của Windows |

## 3. Các bảng cấu hình (đi cùng hồ sơ báo cáo)

### 3.1 Bảng ánh xạ người dùng (User mapping)

| Tài khoản | SID | Họ tên hiển thị | Phòng ban | Chức danh | Trạng thái | Ghi chú |
|---|---|---|---|---|---|---|
| `ast02` | S-1-5-21-… | (họ tên) | Cung ứng | | Đang dùng | |
| `ast13` | | (họ tên) | Cung ứng | | Đang dùng | Vào làm 04/11/2023 |

- **Nguồn tự động:** Active Directory (`displayName`, `department`, `title`, `mail`, `whenCreated`, khoá/tắt tài khoản),
  tài khoản cục bộ (máy không vào domain).
- **Bổ sung tay / nhập CSV – Excel** (ghi đè hiển thị, thêm ghi chú như "vào làm 04/11/2023", "giống quyền người X").
- Báo cáo hiện **họ tên**, kèm mã tài khoản nhỏ bên cạnh; tài khoản không giải được tên → *không xác định* (đỏ).

### 3.2 Mã quyền (chuẩn icacls) & nhóm mã tự đặt

Mã trong ô theo **chuẩn icacls** (Windows) – tính từ quyền hiệu lực (`src/tfa_permcode.pas`):

| Mã | Tên | Khớp khi (quyền hiệu lực) |
|---|---|---|
| `F` | Toàn quyền (Full control) | đủ mọi quyền, gồm đổi quyền & đổi chủ sở hữu |
| `M` | Sửa (Modify) | đọc, ghi, xoá |
| `RX` | Đọc & thực thi (Read & execute) | đọc, mở file, chạy chương trình, duyệt thư mục |
| `R` | Đọc (Read) | xem nội dung, thuộc tính, quyền |
| `W` | Ghi (Write) | tạo file / thư mục, ghi nội dung (không xoá) – ghép như icacls: `RX,W`, `R,W` |
| `*` | quyền đặc biệt (Special permissions) | có thêm quyền ngoài quyền cơ bản, hoặc chỉ áp dụng một phần – xem chi tiết |
| `✕` | bị từ chối (Deny) | có Deny làm mất quyền |

**Nhóm mã tự đặt** (Hiển thị › Nhóm mã quyền tự đặt…, CLI `--codes`): người dùng gom mã icacls thành tên dễ đọc,
VD `R1 = R / RX : Chỉ đọc`, `RW = M / F : Đọc ghi` (chỉ là ví dụ, không cài sẵn). Tên không trùng mã icacls, mỗi mã
thuộc một nhóm, `*` giữ nguyên. Chỉ đổi hiển thị – kiểm tra & lịch sử luôn dùng mã icacls. Khi xuất chọn **Chuẩn icacls**
hoặc **Nhóm tự đặt**; chú giải ghi rõ nhóm gồm mã icacls nào, CSV có cả hai cột.

> Phân tích ban đầu (đã thay, 06/12/2026): bảng tay dùng `R` = Read & execute / Read, `RW` = Modify / Full control,
> `RW*` = quyền đặc biệt. Ảnh chụp lịch sử cũ (`tps 1`) lần so đầu tiên chỉ báo cấp mới / thu hồi.

### 3.3 Cấp thư mục & màu cấp (Level)

- **Level** = cấp thư mục tính từ thư mục gốc của báo cáo (Level 1 = con trực tiếp của gốc …).
- Mỗi cấp một **màu** (mặc định: L1 đỏ, L2 xanh dương, L3 xanh lá, L4 tím… – sửa được), hiện ở **hàng tiêu đề nhóm cột**
  giống bảng tay (hàng LEVEL 1 / LEVEL 2 / LEVEL 3).
- **Ô ma trận tô màu theo *nguồn cấp quyền***: người dùng có quyền ở thư mục Level 3 nhưng quyền được đặt ở thư mục Level 1
  (kế thừa xuống) → ô màu đỏ của Level 1; quyền đặt riêng ở Level 2 → màu xanh Level 2. Nhìn là biết quyền
  "từ trên xuống" hay "cấp riêng".
- Thêm ký hiệu: **đậm** = quyền đặt riêng tại chính thư mục đó; *nghiêng* = nhận qua nhóm; di chuột xem *đường cấp quyền*.

### 3.4 Phạm vi xem (Scope) – chọn tới level nào tuỳ thư mục

- Độ sâu mặc định cho cả báo cáo (VD 2 cấp) + **ghi đè từng nhánh** (VD riêng `Du an A\4. Ho so` mở tới cấp 3).
- Chọn bằng cây thư mục có ô tích (giống bảng tay: cột Level 2 là thư mục chính, hàng Level 3 "Bao gồm" tự liệt kê
  thư mục con – tool sinh tự động từ tên thư mục con).
- Tuỳ chọn **chỉ hiện thư mục có quyền khác thư mục cha** (thư mục tắt kế thừa hoặc có quyền cấp thêm) – rút gọn ma trận lớn.
- Loại bỏ tài khoản hệ thống khỏi ma trận (SYSTEM, Administrators, CREATOR OWNER, Backup Operators) – bật / tắt.

## 4. Các góc nhìn (Views)

1. **Ma trận người dùng × thư mục** (đúng bảng tay) – hàng: người dùng (gom theo phòng ban / nhóm), cột: thư mục theo level,
   ô: kiểu quyền hiệu lực + màu nguồn cấp.
2. **Ma trận nhóm × thư mục** – ACL thô (nhóm AD / tài khoản được gán trực tiếp), mở rộng nhóm ra thành viên.
3. **Theo thư mục** – một thư mục: ai có quyền gì, từ đâu, kế thừa hay không, chủ sở hữu, quyền Share.
4. **Tra một người** – mọi thư mục người đó vào được và *tại sao* (đường cấp quyền); dùng khi nhân viên nghỉ / chuyển phòng.
5. **Ngoại lệ & rủi ro** – xem mục 5.
6. **So sánh** với lần kiểm tra trước – mục 6.

## 5. Ngoại lệ & rủi ro (chuẩn kiểm toán)

- *Everyone*, *Authenticated Users*, *Domain Users* có quyền ghi.
- Gán quyền **trực tiếp cho người dùng** thay vì nhóm (khuyến nghị chuẩn Microsoft **AGDLP**: tài khoản → nhóm toàn cục →
  nhóm cục bộ miền → quyền).
- Thư mục **tắt kế thừa**; quyền **Từ chối (Deny)**; **không xác định**; **tài khoản bị vô hiệu hoá / nghỉ việc** vẫn còn quyền;
  quá nhiều người có *Toàn quyền*; chủ sở hữu là tài khoản cá nhân.
- Quyền Share rộng hơn / hẹp hơn NTFS (quyền hiệu lực qua mạng = phần giao).

Mỗi mục có lời khuyên ngắn, thân thiện (giống phần "Nhận xét & khuyến nghị" của báo cáo dung lượng).

## 6. So sánh & lịch sử

- Lưu **ảnh chụp quyền** (snapshot) mỗi lần kiểm tra.
- Báo cáo thay đổi: quyền **mới cấp** (tô vàng – như bảng tay), **bị thu hồi**, **thay đổi kiểu quyền**, người dùng mới /
  nghỉ, thư mục mới tắt kế thừa. Ghi ngày phát hiện thay cho ghi chú tay "26/08/2025".

## 7. Kỹ thuật (Windows)

- Đọc ACL: `GetNamedSecurityInfoW` / `GetSecurityInfo` (DACL + Owner), bật `SeBackupPrivilege` (đã có) để đọc cả thư mục
  bị chặn; `\\?\` đường dẫn dài. Chỉ đọc (`READ_CONTROL`).
- Nguồn kế thừa: `GetInheritanceSourceW` (đúng cách Windows tìm thư mục cha nơi đặt quyền) → ra **level nguồn** để tô màu.
- Quyền hiệu lực: **AuthZ API** (`AuthzInitializeContextFromSid` + `AuthzAccessCheck`) – cùng cơ chế tab *Effective Access*
  của Windows, tính đúng nhóm lồng nhau, Deny, thứ tự ACE.
- Nhóm & người dùng AD: LDAP / ADSI (`tokenGroups` cho nhóm lồng nhau), bộ đệm SID → tên (`LookupAccountSidW`).
  Máy không vào domain: nhóm cục bộ (`NetLocalGroupGetMembers`).
- Quyền Share: `NetShareGetInfo` (level 502) khi quét `\\máy\share`.
- Quét ACL dùng lại bộ quét đa luồng hiện có; chỉ đọc ACL tới độ sâu đã chọn (nhanh hơn quét dung lượng).
- Xuất: HTML / PDF như hiện tại + **Excel .xlsx có màu** (giữ thói quen bảng tay; dùng thư viện fpspreadsheet) + CSV.

## 8. Lộ trình đề xuất

| Bước | Nội dung | Kết quả |
|---|---|---|
| **2a** | Đọc ACL + chủ sở hữu + nguồn kế thừa, bảng kiểu quyền, level & màu, phạm vi theo nhánh | Ma trận **nhóm × thư mục**, thẻ Phân quyền trong app, HTML / PDF |
| **2b** | Bảng ánh xạ người dùng, mở nhóm AD lồng nhau, quyền hiệu lực (AuthZ), quyền Share | Ma trận **người dùng × thư mục** (đúng bảng tay), tra một người |
| **2c** | Ngoại lệ & rủi ro + khuyến nghị; xuất **Excel có màu** | Báo cáo kiểm toán |
| **2d** | Ảnh chụp & so sánh, lịch kiểm tra định kỳ qua dòng lệnh | Báo cáo thay đổi quyền |

## 9. Quyết định (người dùng chốt 03/12/2026)

1. ~~**Kiểu quyền mặc định: R / RW**~~ → thay bằng mã chuẩn icacls + nhóm tự đặt (06/12/2026, xem §3.2).
   Ban đầu: **Kiểu quyền mặc định: R / RW** (R = Read & execute / Read; RW = Modify / Full control).
   Quyền **ngoài hai quyền chuẩn** đó → thêm dấu **`*`** (VD `R*`, `RW*`, hoặc mã quyền gốc kèm `*`)
   và **ghi chi tiết** quyền NTFS thật ở chú thích cuối bảng (giống `RW*` của bảng tay). Bảng kiểu quyền vẫn tuỳ chỉnh được.
2. **Ma trận hiện theo người dùng.** Ô có quyền nhận **qua nhóm** → tool **tự ánh xạ nhóm → thành viên** (kể cả nhóm lồng nhau)
   và hiện **chú thích** (ký hiệu nhỏ ở ô + danh sách "qua nhóm X" ở chú thích / di chuột). Quyền gán trực tiếp không có chú thích.
3. **Màu theo level**, có bảng màu mặc định và **tuỳ chỉnh được** (từng level; về sau có thể đặt màu riêng cho thư mục).
4. **Bố cục: theo bảng hiện tại** (hàng LEVEL 1 / LEVEL 2 / LEVEL 3 "Bao gồm", cột USER + NAME, ô R / RW) cho HTML / PDF / Excel.
   Thiết kế phần dựng báo cáo theo kiểu **bố cục có thể thêm** (layout) để sau này phát triển nhiều kiểu bố cục khác
   (theo thư mục, theo nhóm, theo phòng ban, chỉ thay đổi…).

### Lộ trình sau khi chốt

- **2a + 2b gộp**: đọc ACL + nguồn kế thừa → level & màu; giải nhóm (AD + nhóm cục bộ) → ma trận **người dùng × thư mục**
  có chú thích "qua nhóm"; bảng kiểu quyền R / RW / `*`; bảng ánh xạ người dùng; bố cục "bảng hiện tại"; xuất HTML / PDF / CSV.
- Sau đó: Excel có màu, ngoại lệ & rủi ro, so sánh giữa các lần kiểm tra, thêm bố cục.

### Đã làm (03/12/2026)

- `src/tfa_acl.pas`, `src/tfa_perm.pas`, `src/tfa_permhtml.pas`; dòng lệnh `--perm`.
- Quyền hiệu lực = OR quyền Allow của tài khoản + các nhóm chứa nó, trừ quyền Deny (đơn giản hoá thứ tự DACL chuẩn –
  đúng với DACL sắp xếp chuẩn; DACL sai thứ tự sẽ đưa vào mục ngoại lệ & rủi ro).
- Nhóm chung (Everyone, Authenticated Users, Users, Domain Users) **không** cộng vào từng người (nếu cộng thì ô nào cũng có R),
  mà để thành hàng riêng ở đầu bảng. Có thể thêm tuỳ chọn "cộng nhóm chung" nếu cần.
- Level nguồn của quyền kế thừa = level nguồn của mục quyền cùng tài khoản ở thư mục cha; thư mục gốc kế thừa = level 0.
  Ô có quyền từ nhiều nơi: lấy mục quyền có bậc cao nhất (ghi > đọc), cùng bậc thì lấy level cao nhất trong cây (số nhỏ nhất).
- Thử trên Windows CI: người dùng + nhóm cục bộ, `icacls` (kế thừa, Deny một phần, tắt kế thừa). Nhánh Active Directory (LDAP)
  đã viết và biên dịch nhưng **chưa chạy thử được** (máy CI không có domain) – cần thử ở máy chủ thật.

### Đã làm (03/12/2026 – đợt 2: bước 2c + 2d)

- **Excel có màu** (`src/tfa_xlsx.pas` tự ghi .xlsx – không dùng fpspreadsheet để giữ một file exe, không phụ thuộc gói ngoài):
  Ma trận · Chú giải · Rủi ro · Thay đổi · Chi tiết · Dữ liệu.
- **Ngoại lệ & rủi ro** (`src/tfa_permrisk.pas`) – theo mục 5, có mức (Cao / Trung bình / Thấp / Thông tin) và khuyến nghị;
  chỉ báo ở nơi quyền được đặt. Chưa có: quyền Share (cần `NetShareGetInfo`), "quá nhiều người có Toàn quyền" theo ngưỡng.
- **Ảnh chụp quyền & so sánh** (`src/tfa_permsnap.pas`) – theo mục 6: `history\<thư mục>\*.tps`, giữ 60 lần;
  ô mới cấp / đổi viền vàng, tài khoản mới tô vàng, bảng thay đổi có ngày lần trước. Dòng lệnh `--compare`, `--no-history`.
- Họ tên + trạng thái khoá của tài khoản cục bộ qua `NetUserGetInfo` mức 20.
- Còn lại: quyền Share, tra một người, ma trận nhóm × thư mục, PDF, quyền hiệu lực bằng AuthZ (hiện gộp Allow − Deny).
