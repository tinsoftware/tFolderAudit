# tFolderAudit – Bảng thuật ngữ Việt ↔ Anh (Glossary)

Chuẩn dịch cho mọi ngôn ngữ (`lang/*.po`). Thuật ngữ quyền NTFS / Active Directory lấy theo **tên chính thức trong
Windows (Security tab, Advanced Security Settings) và tài liệu Microsoft Learn**, để người làm IT đối chiếu được ngay.
Người dịch ngôn ngữ khác: dùng đúng tên hiển thị của Windows bản ngôn ngữ đó (VD tiếng Nhật フル コントロール).

## Quyền NTFS (permissions)

| Tiếng Việt (nguồn) | English (chuẩn Windows) | Ghi chú |
|---|---|---|
| Toàn quyền | Full control | |
| Sửa | Modify | |
| Đọc & thực thi | Read & execute | (trước đây ghi "Đọc & chạy") |
| Xem danh sách thư mục | List folder contents | |
| Đọc | Read | |
| Ghi | Write | |
| Đặc biệt | Special permissions | |
| Đọc + Ghi (không xoá) | Read + Write (no Delete) | Read + Write nhưng thiếu Delete |
| ghi một phần | partial write | |
| Cho phép / Từ chối | Allow / Deny | |
| quyền / danh sách quyền | permission / access control list (ACL) | ACE = access control entry (mục quyền) |
| quyền đặt riêng / mục quyền đặt riêng | explicit permission / explicit ACE | đặt ngay tại thư mục, không kế thừa. **Không** gọi "trực tiếp" (dành cho *cấp trực tiếp cho người dùng*) |
| kế thừa / quyền kế thừa | inheritance / inherited permission | |
| tắt kế thừa | inheritance disabled | Windows: "Disable inheritance" (ACL protected) |
| bật lại kế thừa | inheritance re-enabled | |
| chủ sở hữu | owner | |
| quyền hiệu lực | effective access | Windows: "Effective Access" |
| quyền hiệu lực qua mạng | effective network access | phần giao (mức chặt hơn) giữa quyền chia sẻ và quyền NTFS. Không dùng "quyền hiệu lực" |
| sai thứ tự chuẩn | non-canonical ACL order | Windows: "permissions are incorrectly ordered" |
| không xác định | orphaned SID | SID không phân giải được (tài khoản đã xoá) |
| tài khoản bị vô hiệu hoá | disabled account | UF_ACCOUNTDISABLE. **Không** gọi "bị khoá" – *bị khoá (locked out)* là khoá tạm do nhập sai mật khẩu, khác hẳn |
| (file) đang khoá | locked (file) | file đang bị chương trình khác mở / khoá |
| nhóm chung | broad group | Everyone, Authenticated Users, Users, Domain Users |
| nhóm lồng nhau | nested group | |
| cấp quyền trực tiếp cho người dùng | permission assigned directly to a user | trái AGDLP |
| AGDLP | AGDLP (Account → Global → Domain Local → Permission) | giữ nguyên |
| Chỉ đọc (tool) | read-only | tool không thay đổi quyền |
| ma trận phân quyền | permission matrix | |
| ảnh chụp quyền | permission snapshot | |
| lần kiểm tra quyền | permission audit (run) | |
| ngoài phạm vi kiểm tra / đưa lại | excluded from audit scope / include again | |
| độ sâu / nhánh riêng | depth / branch depth | |
| Ngoại lệ & rủi ro | Exceptions & risks | |
| Mức: Cao / Trung bình / Thấp / Thông tin | High / Medium / Low / Info | |
| mới cấp quyền / bị thu hồi | granted / revoked | |
| quyền quản trị (Admin) | administrator rights | "Run as administrator" |
| quyền quản trị (Admin) | administrator rights / Run as administrator | lần đầu ghi "quyền quản trị (Admin)", sau đó "quyền quản trị"; không dùng "Quyền Admin" |

## Dung lượng (storage)

| Tiếng Việt | English | Ghi chú |
|---|---|---|
| dung lượng | size | |
| dung lượng trên đĩa | size on disk | Windows Properties: "Size on disk" |
| quét | scan | |
| thư mục / thư mục con / thư mục gốc | folder / subfolder / root folder | dùng *folder* (thuật ngữ Windows), không dùng *directory* trên giao diện |
| cây thư mục | folder tree | |
| ổ đĩa / ổ mạng / ổ cục bộ | drive / network drive / local drive | |
| đuôi file | file extension | |
| nhóm file / loại file | file category / file type | |
| tuổi file (lần sửa cuối) | file age (last modified) | |
| tỷ trọng | share (%) | |
| không đọc được | inaccessible / access denied | |
| Thùng rác | Recycle Bin | |
| kho lưu trữ | archive storage | |
| file tạm & nhật ký | temporary & log files | |
| nén & sao lưu | archives & backups | |
| phần còn lại | remainder | dữ liệu ngoài các nhóm dữ liệu |
| nhóm dữ liệu lồng nhau / trừ nhóm con khỏi nhóm cha | nested data group / exclude nested groups from parent | |
| kích thước cụm (cụm) | cluster size | NTFS allocation unit |
| bản đồ dung lượng | storage map (treemap) | |
| trùng lặp / nhóm trùng / bản thừa / bản giữ lại | duplicates / duplicate group / extra copy / kept copy | |

## Báo cáo

| Tiếng Việt | English | Ghi chú |
|---|---|---|
| hồ sơ báo cáo | report profile | |
| nhóm dữ liệu | data group | thư mục làm "khoá" của báo cáo (phòng ban, dự án…); trước đây gọi "đơn vị báo cáo" – không dùng nữa |
| phòng ban | department |
| khối | division | gom nhiều nhóm dữ liệu (VD Khối Văn phòng); cột "Khối" trong bảng ánh xạ |
| phân tích nhiều chiều / bảng chéo | cross-tab analysis / cross-tab |
| nhận xét & khuyến nghị | findings & recommendations |
| so sánh với lần quét trước | comparison with previous scan |
| báo cáo sạch | unbranded report |
| thông tin báo cáo | report details |
| tiêu đề / phụ đề / kỳ báo cáo | title / subtitle / reporting period |
| số hiệu | document no. |
| ngày báo cáo | report date |
| kính gửi | to (attention) |
| mức độ mật: Nội bộ / Hạn chế / Mật | classification: Internal / Restricted / Confidential |
| đơn vị (tổ chức, ghi trên báo cáo) | organization | ngữ cảnh `@org` – "đơn vị" chỉ còn nghĩa *tổ chức* và *đơn vị đo* |
| người lập | prepared by |
| chân trang | footer |
| ẩn thông tin kỹ thuật | hide technical details |
| lập lúc | generated |

## Định dạng

- Tiếng Việt: `1.234,56 GB`, `03/12/2026 10:04`.
- Tiếng Anh: `1,234.56 GB`, ngày **ISO 8601** `2026-12-03 10:04` (không nhầm tháng/ngày giữa Mỹ và Anh); kiểu ngày
  đầy đủ `December 3, 2026`.
- Đơn vị dung lượng: B, KB, MB, GB, TB (cơ số 1024, như Windows Explorer).

## Chữ ngắn nhiều nghĩa – dùng ngữ cảnh

Bộ dịch tra theo nguyên chữ nguồn, nên một chữ ngắn dùng ở hai nghĩa sẽ ra **cùng một** bản dịch. Khi đó viết
`_('@ngữcảnh|Chữ')` (kiểu `pgettext`; chưa dịch thì tự bỏ tiền tố) để dịch riêng:

| Nguồn | Ngữ cảnh | English |
|---|---|---|
| Nhóm | (không) – nhóm tài khoản / nhóm trùng | Group |
| Nhóm | `@cat` – nhóm file | Category |
| Sửa | (không) – quyền NTFS | Modify |
| Sửa | `@edit` – nút sửa | Edit |
| Đơn vị | `@org` – tổ chức | Organization |
| Ổ đĩa | `@row` – một dòng / một ổ | Drive |
| Thay đổi | `@tab` – tên thẻ / sheet | Changes |

## Mã quyền (chuẩn icacls)

| Mã | Tiếng Việt | English | Gồm |
|---|---|---|---|
| F | Toàn quyền | Full control | M + đổi quyền (WRITE_DAC) + đổi chủ sở hữu (WRITE_OWNER) + xoá file con |
| M | Sửa | Modify | RX + W + xoá |
| RX | Đọc & thực thi | Read & execute | R + chạy file / duyệt thư mục |
| R | Đọc | Read | đọc dữ liệu, thuộc tính, quyền |
| W | Ghi | Write | tạo file / thư mục, ghi dữ liệu, thuộc tính (không xoá) |
| RX,W | (ghép kiểu icacls) | | nhiều quyền cơ bản không lồng nhau |
| * | quyền đặc biệt | special permissions | bit ngoài quyền cơ bản, Deny một phần, chỉ áp dụng một phần |
| ✕ | bị từ chối | Deny | |

**Nhóm mã tự đặt** (custom code group): người dùng gom mã cho dễ đọc, VD `R1 = R / RX`. Tên nhóm **không được trùng** mã icacls
(N, F, M, RX, R, W, D, DE, RC, WDAC, WO, S, AS, MA, GR, GW, GE, GA, RD, WD, AD, REA, WEA, X, DC, RA, WA). Không gọi là "mã quyền"
mà gọi "nhóm mã tự đặt" để không lẫn với mã chuẩn.

## Quy ước đã chốt (12/2026)

- **Level** (giữ nguyên chữ) = cấp thư mục trong ma trận **phân quyền** (Level 1 = con của gốc; *Level nguồn*).
  Ở cây dung lượng và các chỗ khác dùng **cấp** (VD "mở rộng 3 cấp"). "Cấp" còn có nghĩa *grant* (cấp quyền) – đọc theo ngữ cảnh.
- **quyền hiệu lực** (effective access); share × NTFS = **quyền hiệu lực qua mạng** (effective network access).
- **tắt kế thừa** (inheritance disabled) – khớp nút *Disable inheritance* của Windows; không dùng "chặn kế thừa".
- **quyền đặt riêng** = explicit (đặt ngay tại thư mục); **cấp trực tiếp cho người dùng** = gán cho tài khoản, không qua nhóm (trái AGDLP).
- Kết quả rà bảo mật xếp theo **loại vấn đề** (finding type), không gọi "nhóm phát hiện".
- **quyền quản trị (Admin)** lần đầu, sau đó **quyền quản trị**; nút: *Chạy quyền quản trị* / *Quyền quản trị*.
- **tài khoản bị vô hiệu hoá** (disabled) ≠ **bị khoá** (locked out).

