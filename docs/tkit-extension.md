# Extension trình duyệt **tKit tinsoftware** – phương án (bản nháp để duyệt)

> Một extension dùng chung cho mọi app tKit (tFolderAudit, tNetKit, tVideoAuto, tCleanKit, tMediaKit, tDesKit, tCamKit…):
> làm cầu nối giữa trình duyệt và app đã cài trên máy. Extension **không tự làm việc gì** – mọi việc do app trên máy làm,
> theo đúng quy tắc của app đó (phạm vi quét, nhật ký kiểm toán, Pro, không tự nâng quyền).
> Bản gốc: tài liệu này (tFolderAudit) – sửa ở đây rồi chép sang repo extension; hợp đồng từng app ghi thêm ở skill tkit-link mục 5.

## 1. Mục tiêu

| Người dùng muốn | Extension làm |
|---|---|
| Đang xem video trên web → tải bằng tVideoAuto | chuột phải link / video › **Tải bằng tVideoAuto** (chọn quy tắc tải) |
| Thấy IP / MAC / tên miền trên trang (router, email, ticket) → kiểm tra | chuột phải chữ đã chọn › **tNetKit: ping · quét cổng · tra MAC · WHOIS** |
| Mở trang quản trị router 192.168.x.x → biết đó là thiết bị nào | nút trên thanh trình duyệt hiện tên, ghi chú, cổng switch, lần sao lưu cấu hình gần nhất (từ Kho thiết bị) |
| Trang có chứng chỉ sắp hết hạn | **Theo dõi hạn dùng trong tNetKit** (một nút) |
| Bản web tnetkit.tinsoftware.net làm được việc trong mạng nội bộ | cầu nối: quét LAN, ping thiết bị nội bộ, Wake-on-LAN – **qua app trên máy**, hỏi phép lần đầu |
| Xem nhanh tình trạng | popup: app tKit đã cài (phiên bản, có bản mới), tNetKit: mạng ổn / có sự cố, số thiết bị, cảnh báo Uptime; tVideoAuto: hàng đợi tải |
| Mở đúng trang trong app | nút **Mở trong app** → `--page` như skill tkit-link mục 5 |

Không làm: đọc lịch sử duyệt web, theo dõi trang người dùng mở, tự chạy khi người dùng không bấm, chèn quảng cáo, gửi dữ liệu về tinsoftware.

## 2. Kiến trúc

```
Trình duyệt (Chrome · Edge · Firefox)          Máy tính
┌──────────────────────────────┐   Native Messaging    ┌─────────────────────────────────┐
│ extension tKit tinsoftware   │  (stdin / stdout JSON, │ tNetKit-cli --native-host        │
│  popup · menu chuột phải ·   │◄──── không mở cổng) ──►│ tVideoAuto-cli --native-host     │
│  trang tuỳ chọn · cầu nối web│                        │ tFolderAudit-cli --native-host … │
└──────────────────────────────┘                        └─────────────────────────────────┘
```

- **Native Messaging** (chuẩn của Chrome / Edge / Firefox): trình duyệt tự chạy chương trình nhận của app, nói chuyện qua stdin / stdout,
  mỗi tin = 4 byte độ dài (little-endian) + JSON UTF-8 (app → trình duyệt tối đa 1 MB / tin). **Không mở cổng mạng** → trang web lạ không gọi được;
  chỉ extension có ID nằm trong `allowed_origins` mới gọi được.
- **Mỗi app một chương trình nhận riêng**: tên `net.tinsoftware.<key>` theo `KIT_APPS` (`net.tinsoftware.tnk`, `net.tinsoftware.tva`…),
  chạy bản dòng lệnh của app với cờ `--native-host`. App nào chưa cài / chưa bật → extension gọi thất bại → coi như không có, hiện nút *Cài …*
  (mở `tinsoftware.net/app/<app>` – extension **không tự cài đặt** phần mềm).
- Không làm "máy trung gian chung" (broker): mỗi app phát hành, cập nhật độc lập; thêm app mới = thêm một dòng `KIT_APPS` ở extension.
- Không dùng `http://127.0.0.1` (bảng điều khiển `--serve` của tNetKit vẫn giữ cho việc khác): phải mở cổng, phải chống trang web khác dò vào.

## 3. Đăng ký chương trình nhận – unit chung `tkit_browser.pas` (bản gốc tFolderAudit, chép y nguyên)

- Cùng kiểu `tfa_mcpclients` (mục 7a skill tkit-link): `BrowserHostState`, `BrowserHostInstall`, `BrowserHostUninstall` cho từng trình duyệt.
- Ghi tệp khai báo `net.tinsoftware.<key>.json` (tên, mô tả, đường dẫn exe dòng lệnh, `type: stdio`, `allowed_origins` / `allowed_extensions`)
  vào thư mục dữ liệu app, rồi trỏ tới nó:

| Nơi | Windows (HKCU – không cần quyền quản trị) | Linux | macOS |
|---|---|---|---|
| Chrome | `Software\Google\Chrome\NativeMessagingHosts\net.tinsoftware.<key>` | `~/.config/google-chrome/NativeMessagingHosts/` | `~/Library/Application Support/Google/Chrome/NativeMessagingHosts/` |
| Edge | `Software\Microsoft\Edge\NativeMessagingHosts\…` | `~/.config/microsoft-edge/NativeMessagingHosts/` | `~/Library/Application Support/Microsoft Edge/NativeMessagingHosts/` |
| Chromium / Brave / Cốc Cốc | khoá Chrome dùng chung (đa số đọc khoá Chrome) | `~/.config/chromium/…`, `~/.config/BraveSoftware/…` | tương tự |
| Firefox | `Software\Mozilla\NativeMessagingHosts\…` | `~/.mozilla/native-messaging-hosts/` | `~/Library/Application Support/Mozilla/NativeMessagingHosts/` |

- Giao diện: Cài đặt › **Ứng dụng liên kết** thêm khối **Trình duyệt (extension tKit tinsoftware)** – trạng thái từng trình duyệt
  (đã kết nối / chưa), nút **Kết nối trình duyệt** · **Gỡ** · **Tải extension** (mở trang cửa hàng). Giống hệt ở mọi app (tGKIT).
- Tự sửa khi app được **Di chuyển…** (mục 6c): `KitHandleMoved` ghi lại đường dẫn trong tệp khai báo – như trợ lý AI.
- Bản MSI / portable: không tự đăng ký khi cài; người dùng bấm (cùng nguyên tắc MCP). GPO / quản trị viên có thể đăng ký hàng loạt bằng dòng lệnh
  `--browser-install [chrome,edge,firefox]`.

## 4. Giao thức (phiên bản 1)

Tin nhắn: `{"id":7,"method":"tnk.ping","params":{"host":"192.168.1.1","count":4}}` → `{"id":7,"result":{…}}` hoặc `{"id":7,"error":{"code":"scope","message":"…"}}`.
Việc lâu (quét, tải) trả `{"id":7,"progress":{…}}` nhiều lần rồi `result`. Trình duyệt tắt cổng nối → app dừng việc đang làm (trừ việc đã giao cho app chính như tải video).

**Chung mọi app (`tkit.*`)**

| Lệnh | Việc |
|---|---|
| `tkit.hello` | `{app, key, version, protocol:1, caps:[…], actions:[…], pages:[…], pro, update}` – từ `KitCapabilitiesJson` + danh sách hành động cho extension dựng menu |
| `tkit.open` | mở app chính ở trang `--page <trang>` (chỉ trang có trong `pages`) |
| `tkit.status` | trạng thái ngắn cho popup (mỗi app tự định nghĩa vài dòng) |

**Riêng từng app** (đợt đầu – thêm dần, ghi vào skill tkit-link mục 5 cột *Extension*)

| App | Lệnh | Ghi chú |
|---|---|---|
| tNetKit | `tnk.ping`, `tnk.ports`, `tnk.vendor`, `tnk.whois`, `tnk.dns`, `tnk.tls` | chỉ đọc; `ports` theo `CheckScope`, ghi `audit.log` như dòng lệnh |
| tNetKit | `tnk.device {ip}` | thông tin từ Kho thiết bị (tên, nhóm, ghi chú, cổng switch, sao lưu cấu hình gần nhất) |
| tNetKit | `tnk.scan {target}` | **chỉ dải nội bộ** + `CheckScope`, hỏi xác nhận trong extension; ghi `audit.log` |
| tNetKit | `tnk.wol {mac}` · `tnk.watchExpiry {host}` | hành động – chỉ khi người dùng bấm |
| tVideoAuto | `tva.download {url, rule?}` · `tva.queue` | giao link cho app chính (đang chạy thì thêm vào hàng đợi, chưa chạy thì mở app); `queue` = đang tải gì |
| tFolderAudit | `tfa.open {value, page}` · `tfa.downloads` | **đã làm** (`tfa_nativehost`): `value` = đường dẫn `C:\…` / UNC / `file:///…`, `page` tree (mặc định) · perm · files · types · ages · dup · security · volume · disk → `tFolderAudit.exe "<thư mục>" --page …` (thư mục không có → `not_found`); `tfa.downloads` (nút popup) = thư mục Tải về, `--page files`. Chỉ mở app – không quét / đọc tệp trong chương trình nhận |
| tCleanKit / tMediaKit / tDesKit / tCamKit | `tkit.open` + vài lệnh sau | tMediaKit: mở tệp vừa tải bằng chế độ phù hợp; tDesKit: `--connect <IP>`; tCamKit: mở camera theo IP |

**An toàn**
- Mỗi lệnh có mức: *đọc* (thông tin) · *hành động* (quét, tải, WoL, mở app). Hành động chỉ chạy khi có thao tác người dùng (bấm menu / nút);
  extension không gọi hành động từ nền.
- App giữ nguyên luật của mình: `CheckScope`, `audit.log`, Pro (`ProLockedMsg` → extension hiện nút *Kích hoạt Pro* mở app), không tự nâng quyền,
  không trả mật khẩu / khoá (Wi-Fi, SNMP, token) qua extension.
- Giới hạn: tin > 1 MB cắt bớt (danh sách dài trả trang / đường dẫn tệp kết quả), tối đa vài việc cùng lúc mỗi app.

## 5. Extension (repo riêng `tinsoftware/tKit-extension` – Manifest V3)

- **Quyền xin**: `nativeMessaging`, `contextMenus`, `storage`, `activeTab` (chỉ khi người dùng bấm vào trang hiện tại). **Không** `<all_urls>`,
  không `history`, không `webRequest`. Cầu nối bản web: `externally_connectable` chỉ `https://*.tinsoftware.net/*`, lần đầu mỗi trang hỏi phép.
- **Popup**: hàng app đã cài (logo lục giác, tên đúng thương hiệu – chữ **t** vàng / đỏ + phần còn lại xanh, phiên bản, chấm có bản mới) → bấm mở
  khung riêng của app. Chưa có app nào: giới thiệu tKit + link tải.
- **Menu chuột phải** dựng từ `actions` của `tkit.hello`: trên link / video (tVideoAuto), chữ đã chọn là IP / MAC / tên miền (tNetKit), trang hiện tại
  (tNetKit: kiểm tra chứng chỉ, theo dõi hạn dùng).
- **Trang tuỳ chọn**: ngôn ngữ Tiếng Việt / English (`_locales/vi`, `en`), bật / tắt từng app, xoá quyền đã cấp cho bản web.
- Giao diện theo tGKIT / TS-SKILL: Chakra Petch + Exo 2 (đóng gói trong extension, không tải mạng), biểu tượng Lucide, nút chính viết HOA, sáng / tối.
- Mã: TypeScript nhỏ, không framework; build bằng esbuild → `dist/chrome/` (dùng cho cả Edge) và `dist/firefox/` (`browser_specific_settings.gecko.id = tkit@tinsoftware.net`).

## 6. ID extension, phát hành, chính sách

- `allowed_origins` cần ID cố định: Chrome Web Store và Edge Add-ons cấp **hai ID khác nhau** → tệp khai báo ghi cả hai (+ ID bản dev cố định bằng khoá
  `key` trong manifest). Firefox dùng `tkit@tinsoftware.net`.
- **Việc anh / chị tự làm** (tài khoản & cửa hàng): tạo repo `tinsoftware/tKit-extension`, tài khoản Chrome Web Store (phí 5 USD một lần), Edge Add-ons,
  Firefox Add-ons (miễn phí); nộp bản đầu ở chế độ *không công khai* để lấy ID rồi mới phát hành. Claude chuẩn bị gói, mô tả vi / en, ảnh chụp,
  biểu tượng, văn bản giải trình quyền (`nativeMessaging`).
- **Chính sách quyền riêng tư**: thêm mục *Extension tKit tinsoftware* vào `/privacy` (tinsoftware.net) – không thu thập dữ liệu, chỉ truyền nội dung
  người dùng chọn tới app trên chính máy đó.
- Extension **miễn phí**, không có Pro riêng; tính năng Pro vẫn do app quyết định.
- Cửa hàng ứng dụng của Microsoft / Apple (bản app qua store): ẩn nút liên kết mua ngoài như quy tắc `storeApp`.

## 7. Lộ trình

| Đợt | Việc | Kiểm tra |
|---|---|---|
| 0 | Anh / chị: tạo repo, tài khoản cửa hàng; chốt tên hiển thị **tKit tinsoftware** | – |
| 1 | `tkit_browser.pas` (đăng ký + khung giao thức) ở tFolderAudit; tNetKit `--native-host` (`tkit.*` + `tnk.ping/ports/vendor/whois/device`); extension: popup, menu chuột phải, trang tuỳ chọn; khối *Trình duyệt* ở Ứng dụng liên kết | test khung tin (đưa JSON vào stdin `--native-host`) trong CI từng app; Playwright Chromium nạp extension (`--load-extension`) + chương trình nhận thật trên Linux |
| 2 | tVideoAuto `tva.download/queue`; tFolderAudit `tfa.open`; cầu nối bản web tNetKit (quét LAN qua app, hỏi phép); Firefox | e2e tải thử một video mẫu cục bộ; bản web gọi qua extension |
| 3 | tCleanKit, tMediaKit, tDesKit, tCamKit; nộp 3 cửa hàng; ghi bảng *Extension* vào skill tkit-link mục 5 + tGKIT (khối Trình duyệt) | ảnh popup 400px / sáng tối / vi-en |

## 8. Cần anh / chị chốt
1. Tên hiển thị trên cửa hàng: **tKit tinsoftware** (hay *tKit by tinsoftware*).
2. Repo riêng `tinsoftware/tKit-extension` (đề xuất) hay để trong một repo app.
3. Đợt 2 ưu tiên app nào trước tNetKit / tVideoAuto.
4. Có hỗ trợ Cốc Cốc / Brave ngay đợt 1 không (dùng chung cách của Chrome, chỉ cần thử).
