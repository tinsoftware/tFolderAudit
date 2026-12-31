# tFolderAudit – quy ước khi phát triển

> Gọi tắt khi trao đổi với AI: **tfa**. Giao diện, báo cáo, commit, tài liệu luôn ghi tên thật **tFolderAudit**.
> Thương hiệu & quy tắc chung hệ sinh thái tinsoftware: skill **TS-SKILL** (`.claude/skills/ts-skill/SKILL.md`, bản gốc ở repo
> `tinsoftware/tVietCalendar` – sửa bên đó trước rồi chép sang), tóm tắt `docs/BRAND.md`, `docs/DESIGN.md`.
> **Giao diện app PC theo tGKIT** – `docs/tGKIT.md` (bộ giao diện chung mọi app máy tính tinsoftware; bản gốc ở tFolderAudit, sửa ở đó rồi chép sang): hộp thoại mới theo mẫu thanh đầu · nội dung cuộn · chân cố định, không ký hiệu ô vuông, thử ở 1400×1000 & 1280×620.

## Ghi nhớ – vai trò của Claude (người dùng dặn)

- **Quan trọng:** ý tưởng là của người dùng, nhưng Claude phải tư vấn và làm **đúng chuẩn, đúng thuật ngữ**.
- Ý tưởng người dùng đưa ra là **góc nhìn cá nhân**. Claude phải **tư vấn** để làm cho hợp lý và chuẩn: thuật ngữ đúng chuẩn
  ngành IT / quản trị hệ thống nhưng **thân thiện với người dùng**, bố cục & quy trình như các tool chuyên nghiệp (TreeSize,
  WizTree, SolarWinds Permissions Analyzer, Netwrix…), đề xuất cách tốt hơn khi thấy ý tưởng chưa ổn – không làm máy móc.
- Mục tiêu **ra thị trường quốc tế**: mọi chữ trên giao diện / báo cáo phải dịch được (chuẩn bị i18n – tiếng Việt + tiếng Anh
  trước), thuật ngữ tiếng Anh theo chuẩn Microsoft / NTFS (VD: *Data groups*, *Size on disk*, *Effective access*,
  *Inheritance*, *Owner*), định dạng số / ngày theo ngôn ngữ, tên file báo cáo không dấu khi cần, không cứng múi giờ.
- Kết hợp các skill thương hiệu tinsoftware để có **bản sắc riêng**: chữ **t** đỏ `#F87171` (nền sáng) / vàng `#FDE047`
  (nền tối) + phần còn lại xanh `#3d9bff`; phông Chakra Petch (tiêu đề, số) + Exo 2 (nội dung); biểu tượng Lucide;
  nút chính viết HOA; nhà phát triển "tinsoftware" (https://tinsoftware.net · tinsoftware89@gmail.com).
- Tên miền ngắn **`F.tinsoftware.net`** → **bản web** `tfolderaudit.tinsoftware.net` (`SHORT_DOMAINS` bên tVietCalendar, chuyển hướng 301 giữ đường dẫn – `F.tinsoftware.net/en` = bản tiếng Anh). Trang giới thiệu & tải bản máy tính vẫn là `https://tinsoftware.net/app/tfolderaudit` – trong app máy tính luôn dùng link đầy đủ này. In ấn, video viết HOA chữ đầu: `F.tinsoftware.net`.
- Tool desktop **portable** cho IT hệ thống: Windows 7 / Server 2008 R2 trở lên (kể cả Server Core qua dòng lệnh), Mac sau.
  Lazarus / Free Pascal, một file exe, không runtime.
- **GĐ1 – Dung lượng** (đã làm): quét đa luồng (SeBackupPrivilege khi chạy Admin), cây kiểu TreeSize, xoá (Thùng rác /
  vĩnh viễn), menu chuột phải riêng + menu Explorer thật (`IContextMenu`), **nhóm dữ liệu** (thư mục làm "khoá" của báo cáo,
  VD từng phòng ban: `Kế toán = Phòng Kế toán | Khối Văn phòng;Kinh doanh\*` – lưới ánh xạ thư mục → tên → nhóm trong hồ sơ),
  phân tích nhiều chiều (nhóm dữ liệu × loại / tuổi file), so sánh giữa các lần quét (`tfa_snapshot.pas`, `history\*.tfs`), bộ hồ sơ báo cáo, xuất HTML / PDF / CSV, bản dòng lệnh.
- **GĐ2 – Phân quyền** (đang làm – đã có ma trận: thẻ Phân quyền + `--perm`): **`docs/gd2-phan-quyen.md`** – ma trận người dùng / nhóm × thư mục theo Level,
  ô tô màu theo *nguồn cấp quyền* (level nơi quyền được đặt), bảng ánh xạ người dùng (tài khoản → họ tên), mã quyền **chuẩn icacls**
  (F / M / RX / R / W, ghép `RX,W`, `*` quyền đặc biệt, ✕ Deny – `tfa_permcode`) + **nhóm mã tự đặt** chỉ để hiển thị
  (`TPermOptions.CodeMap` / `CodeCustom`, tên không trùng mã icacls, chú giải ghi rõ ánh xạ; ảnh chụp lần kiểm tra lưu mã icacls – `tps 2`), phạm vi xem theo từng nhánh, ngoại lệ & rủi ro, so sánh giữa các lần kiểm tra.
  **Chỉ đọc – không sửa quyền.** Ảnh / dữ liệu thật của người dùng (tên nhân viên) không đưa vào repo.
  Đã có: Excel có màu, ngoại lệ & rủi ro (`tfa_permrisk`), ảnh chụp quyền & so sánh (`tfa_permsnap`, `history\*.tps`),
  thao tác trực quan (nhấp đúp ▸ xem sâu, chuột phải thu gọn / ngoài phạm vi, sửa họ tên tại chỗ + lưu CSV),
  ngoài phạm vi kiểm tra (`SkipDirs` / `SkipUsers`, luôn ghi vào báo cáo).
  Hồ sơ phân quyền (`tfa_permprof`, `perm_profiles.ini`) ghi nhớ cả cách xem; cách xem = lớp riêng trên ma trận đầy đủ
  (`tfa_permview`: sắp xếp / đổi vị trí / tạm ẩn – không đụng ảnh chụp quyền), hộp thoại tuỳ chỉnh xuất (`tfa_permexport`),
  báo cáo kết hợp dung lượng × phân quyền (`tfa_combo`, hồ sơ báo cáo `SecPerm`, `--with-perm`).
- **Phạm vi báo cáo ≠ nhóm dữ liệu**: `UnitScope` (hồ sơ báo cáo, `--scope units`) = báo cáo chỉ tính trên thư mục các nhóm dữ liệu
  (gốc ảo `MakeScopeRoot` trong `tfa_report`, `TReport.RelPath` đổi đường dẫn sang tên hiển thị, `OutSize/OutFiles` = dòng đối chiếu
  "Ngoài phạm vi"); luôn ghi rõ phạm vi trên báo cáo. Lập lại chỉ vì đổi cách xem → không lưu ảnh chụp.
  AD: chỉ API đọc, LDAP ký & mã hoá, giới hạn thời gian / số kết quả, tắt được (`--no-ldap`) – giữ nguyên nguyên tắc này.
- **Trình bày theo hồ sơ** (`tfa_style`: `TReportStyle` trong `TReportProfile.Style`, ini lưu pt × 10): PDF (`tfa_pdf`) dùng hệ số
  `KBody/KHead/KTab`, khổ giấy & lề tuỳ biến (`ptCustom`), phông hệ thống tìm file .ttf (Windows: `%WINDIR%\Fonts`; Linux: Liberation /
  Carlito / Caladea); HTML thêm `StyleCss`. **Xem trước** = cùng mã `TPdfOut` ở chế độ ghi lệnh vẽ (`BuildPdfPreview` → `TPdfPreview`,
  không tạo file) → `TPdfPreviewView` vẽ lại (Windows nạp phông riêng `AddFontResourceEx FR_PRIVATE`; GTK: tên phông tận cùng là số
  phải thêm `,`). Sửa bố cục PDF thì xem trước tự đúng theo. Ma trận phân quyền: `tfa_permpreview` dựng lệnh vẽ riêng.
- **Tách báo cáo theo nhóm dữ liệu** (`tfa_split`: `RunExport` – mọi lần xuất báo cáo dung lượng của giao diện & dòng lệnh đi qua đây):
  mỗi phần = hồ sơ sao chép với bảng ánh xạ chỉ gồm nhóm dữ liệu đó (+ nhóm con) và `UnitScope` (`PartProfile`); quyền đọc một lần
  nhờ bộ nhớ đệm `ComboCacheBegin/End` trong `tfa_report` (báo cáo đầy đủ dựng trước, các phần lọc lại bằng `ScopeCombo`).
  Hồ sơ lưu `SplitBy` / `SplitSummary` / `SplitOneFile`; tên file `{unit}`. Một file: `WritePdfReportBook` (`TPdfOut.Parts`,
  `Build` = `BuildBody` tổng quan + mục lục, rồi `BuildBody` từng phần sang trang mới, số trang điền ngược) · `WriteHtmlReportBook` (`GenHtml` theo phần).
- **Ô giới thiệu app tinsoftware** (góc phải thanh trạng thái – quy ước chung app PC trong TS-SKILL): `tfa_promo` (`TPromoSlot`, `Lines` 1 dòng – tFolderAudit dùng – hoặc 2 dòng như tVideoAuto,
  danh sách `SISTER_APPS`: khoá logo, tên thật, câu giới thiệu VI/EN, link). Logo `assets/brand/apps/<khoá>.svg` → tài nguyên
  `APP_<KHOÁ>_<cỡ>` (`scripts/build-assets.sh`). Không tự giới thiệu chính mình; nhiều app thì xoay vòng 30 giây;
  chuột phải thanh trạng thái ẩn / hiện (`[app] ShowPromo`). Chỉ mở link khi bấm – không gửi dữ liệu.
- **So sánh thư mục – đối chiếu trước khi xoá bản gốc** (Công cụ › So sánh thư mục, `tfa_cmpdir` + `tfa_cmppanel`): kết luận
  `CmpVerdict` ĐÃ ĐỦ / CHƯA ĐỦ (A đã lưu đủ ở B chưa – file chỉ có ở B không tính), `Opt.Anywhere` (PRO) tìm bản trùng từng byte ở
  bất kỳ đâu trong B (trạng thái `csElsewhere`, `AltRel`), `TCmpResult.Verified` = file A đã xác minh nội dung. **Xoá ở A các file đã
  có ở B** (PRO `pfCmpDelete`, `tfa_cmpdel`): chỉ file trong `Verified`, đọc lại + so từng byte ngay trước khi xoá, cách ly (nhật ký
  `QUAR_LOG` – hoàn tác chung với Tìm trùng) / Thùng rác / xoá vĩnh viễn qua `ConfirmDupAction(…, ForCmp)`, từ chối A/B lồng nhau,
  dọn thư mục rỗng chỉ trên đường dẫn đã xử lý, nhật ký `cmp-log\`. Dòng lệnh `--anywhere`, `--delete-verified [quarantine|recycle|delete]`
  (chỉ khi ĐÃ ĐỦ, `--partial`, `--dry-run`, `--yes`), `--undo-quarantine`. B không bao giờ bị đụng tới – giữ nguyên tắc này.
- **TrungLap – file trùng lặp** (thẻ Trùng lặp): lõi `tfa_dup` (CHỈ ĐỌC – `DupCollect` ở luồng giao diện lấy ứng viên từ mô hình,
  `DupFind` ở luồng nền: cùng cỡ → băm 64 KB đầu/giữa/cuối → xxHash64 toàn bộ; File ID để bỏ hard link; bỏ file offline/recall
  (chỉ trên mây) & file hệ thống; bộ nhớ đệm `dupcache.tsv`), báo cáo `tfa_dupreport` (HTML/CSV), thẻ `tfa_duppanel`.
  Xử lý bản thừa `tfa_dupact` – bậc 1 chỉ báo cáo (mặc định, không tích sẵn bản nào); bậc 2 cách ly (hoàn tác bằng nhật ký) ·
  3 Thùng rác · 4 hard link · 5 xoá – luôn qua `tfa_dupwarn` (cảnh báo nghiêm trọng, tích xác nhận; bậc 4–5 gõ số file),
  băm lại trước khi làm, bỏ qua file đổi / hệ thống / Windows, ghi `dup-log\*.csv`, cập nhật mô hình (`MarkFileDeleted`).
  Mô hình đổi cấu trúc (quét mới, quét lại nhánh, xoá thư mục) → `DupPanel.Reset`. Dòng lệnh chỉ báo cáo (`--dup-html/--dup-csv`).
  **Kiểu tìm theo tên (PRO `pfDupName`)** – lõi `tfa_dupname` (không LCL, không đọc nội dung; KHÔNG dùng UnicodeString / WideLowerCase
  – bản Linux không có widestring manager, tự giải mã UTF-8; TRegExpr không có lookbehind/lookahead): `DM_NAME` trùng tên khác thư mục ·
  `DM_SIMILAR` tên gần giống (`NormName` bỏ dấu, `StripCopyMarks` bỏ Copy/(1)/final/_v2, Levenshtein trong cùng đuôi + 2 chữ đầu,
  hai tên có mốc thời gian khác nhau không gộp) · `DM_SERIES` chuỗi sao lưu (`SplitStamp` yyyy-mm-dd / dd-mm-yyyy / số phiên bản,
  `SplitNameExt` .bak/.old/.NNN; mặc định mỗi thư mục một chuỗi) + chính sách giữ `TSeriesPolicy` (keep:N · age:N,M · GFS 7d,4w,12m,2y –
  `ApplySeriesPolicy`) + sức khoẻ `SeriesHealth` (quá hạn so với nhịp trung vị, thiếu lần, bản < 50% → CLI mã thoát 3, cảnh báo
  `akBackup`, lịch `jkBackup`). Nhóm theo tên chỉ cho Cách ly / Thùng rác, `tfa_dupact` kiểm lại cỡ + ngày sửa (`SameOnDisk`).
  "Không phải trùng" → `dup-ignore.txt` (`DupApplyIgnore`). Cài đặt `[dup]` trong ini (Mode, Sim, Policy, Across, Sort).
  Giai đoạn sau: ảnh / video / âm thanh gần giống (pHash, ffmpeg, Chromaprint).
- **Tìm file › Theo loại** (thẻ con `TsType`, panel `tfa_typepanel`, lõi `tfa_ftype` – không LCL): 18 nhóm `FT_GROUPS` (video, image,
  audio, doc, sheet, slide, pdf, ebook, archive, disk, backup, email, db, exe, script, code, font, design + other). **Cơ bản (miễn phí)** theo
  đuôi từ kết quả quét. **Nhận diện loại thật (PRO `pfTypeReal`)**: đọc 64 KB đầu (`FtDetect` – chữ ký kiểu libmagic, bảng `FT_REAL`; ZIP
  phân biệt docx/xlsx/pptx/odt/epub/apk/jar qua tên mục; ftyp → mp4/mov/m4a/heic/avif/cr3) → `FtJudge`: Đuôi sai · Không đuôi · **Giả dạng**
  (chương trình mang đuôi nội dung, tên hai đuôi, U+202E) · **Nội dung không khớp** (đuôi có chữ ký chắc `SIG_EXTS` mà nội dung khác; entropy
  ≥ 7,6 → nghi bị mã hoá). Cờ `FF_LENIENT` (SQLite, ZIP, gzip, OLE, văn bản, ELF…) = định dạng hay mang đuôi riêng → không báo đuôi lạ.
  Thông tin: ảnh cỡ + EXIF (ngày chụp, máy), MP4/MOV (tìm hộp moov ở cấp ngoài) / AVI / WAV cỡ & thời lượng. Bộ nhớ đệm `typecache.tsv`.
  **Sửa đuôi** (`FtFixedName`, không bao giờ đổi thành đuôi chương trình, không sửa file giả dạng) ghi `type-log\*.tsv`, hoàn tác lần gần nhất.
  Dòng lệnh `--type-csv` `--type` `--type-real` `--type-issues` (có vấn đề → mã thoát 3), `--find "type=video"`. Định dạng mới → thêm vào
  `FT_REAL` (+ đuôi vào `SIG_EXTS` nếu chữ ký chắc chắn).
- **TaoThuMuc – tạo thư mục hàng loạt** (thẻ Tạo thư mục): lõi `tfa_mkdir` (không LCL – dùng cả `--mkdirs`): mẫu cấu trúc
  (thụt lề = con, `\`/`/` = nhiều cấp, `{biến:định dạng}`, `[lặp:]` `[nếu:]` `[sắp:]` – từ khoá Việt/Anh) + danh sách (tab/;/,,
  dòng tên cột → khoá `MkNormKey`) → `MkBuildPlan` (CHỈ ĐỌC: đã có / lỗi / sẽ tạo, chuẩn hoá tên Windows, gộp trùng, tối đa 20.000)
  → `MkExecute` (chỉ `CreateDirectoryW`, cha trước con, nhật ký `mkdir-log\*_tao-thu-muc.csv`) → `MkUndo` (chỉ xoá thư mục do lần
  đó tạo **và vẫn rỗng**, con trước cha). Giữ dấu mặc định. KHÔNG xoá / đổi tên / động file / sửa ACL. Mẫu `mkdir\*.txt`
  (`@mau` / `@danh_sach` / tuỳ chọn); 3 mẫu ví dụ tạo lần đầu (`MkEnsureSamples`, theo ngôn ngữ lúc đó). Thẻ `tfa_mkpanel`
  (xem trước tự động, hỏi lại, >500 phải gõ số). GĐ sau: nguồn AD (OU/nhóm), sao chép cấu trúc từ thư mục mẫu, đọc .xlsx.
- **GĐ5 – Bảo mật & tuân thủ (CHỈ ĐỌC)**: lõi `tfa_sec` (không LCL): `SecQuick` từ mô hình (thuộc tính Windows thô trong
  `Attr`: ransomware – đuôi `RANSOM_EXTS`, tên ghi chú `IsRansomNote`, đuôi lạ hàng loạt sau đuôi tài liệu, giờ sửa dồn; EFS;
  tên `.{GUID}`; file chạy được bị ẩn; >260 ký tự UTF-16; tên lỗi; liên kết / nén / mây gộp theo thư mục cấp 1) → `SecCollect`
  (luồng giao diện) → `SecDeep` (luồng nền: ADS `FindFirstStreamW` + danh sách luồng vô hại, EFS user/DRA, desktop.ini CLSID,
  `ReadOwner` → dung lượng theo chủ sở hữu, không xác định). `tfa_vol`: WMI qua COM (BitLocker `MicrosoftVolumeEncryption`,
  `Win32_ShadowCopy/ShadowStorage`, `Win32_QuotaSetting/DiskQuota`, FSRM `MSFT_FSRMQuota`), `NetShareEnum` 502 → quyền chia sẻ
  (`AclFromSecurityDescriptor`, null DACL = Flags $FF) × NTFS gốc → `Effective` (theo SID ghi trực tiếp, không mở nhóm);
  `DemoVolumes` = dữ liệu mẫu (Linux / ảnh chụp). Thẻ `tfa_secpanel` (TSecPanel, TVolPanel) – luồng xong KHÔNG giải phóng trong
  OnTerminate (giữ `FOld`, giải phóng lần sau – tránh treo). Không làm "khoá thư mục bằng mật khẩu" / "đổi CLSID" (bảo mật giả, sửa dữ liệu).
- **GĐ6 – Bản máy chủ** (`tfa_server`, `--serve`; **`docs/gd6-nas.md`**): TFPHttpServer (fcl-web) + luồng `TRunner` lịch
  (`daily HH:MM` / `weekly mon,thu HH:MM` / `monthly N HH:MM` / `hourly` / '' thủ công); mỗi lần chạy = tiến trình con chính nó
  `--scan …` → `<reports>/<tên>_<id>/<yyyy-mm-dd_hhnnss>/` + run.log/run.ini, giữ `Keep` lần. Cấu hình `ConfigDir/server.ini`
  (+ `server-state.ini`), `TFA_CONFIG` cố định thư mục cấu hình. Web: đăng nhập PBKDF2-HMAC-SHA1, cookie HttpOnly SameSite=Strict,
  CSRF, chỉ phục vụ file trong thư mục báo cáo, cây chọn thư mục chỉ trong vùng dữ liệu (`TFA_DATA`). `Dockerfile` (fpc bookworm,
  2 tầng) + `docker-compose.yml` (dữ liệu `:ro`). GĐ6c: `tfa_acl` (Unix) ReadAcl = Synology ACL (`synoacltool`) → NFSv4
  (`system.nfs4_acl`, XDR) → POSIX ACL (`system.posix_acl_access`) → mode; chủ thể `uid:`/`gid:`/`un:`/`gn:`. `tfa_sec` ListStreams
  Unix = xattr `user.DosStream.*` (Samba). Gói SPK: `scripts/spk/build.sh` (x86_64, DSM 7 run-as package, cổng 8090). CI job `linux`.
- **Thứ tự thẻ (chuẩn, từ 1.0.21)**: Cây thư mục · Nhóm dữ liệu · Phân loại file (Theo loại file · Theo tuổi file · **Theo chủ sở hữu**)
  · Tìm file (Tìm nhanh · Theo điều kiện · **Theo định dạng** · File lớn nhất · Trùng lặp) · Phân quyền (Ma trận quyền · Kiểm tra truy cập ·
  Quyền tạm thời · **Rà soát quyền định kỳ** · Sao lưu & sửa quyền · **Bị từ chối khi quét**) · Bảo mật (**Dấu hiệu bất thường** · **Bẫy mã
  độc tống tiền**) · **Ổ đĩa** (Tổng quan ổ đĩa · Tăng trưởng gần đây · Sức khoẻ ổ đĩa · Thùng rác) · **Thư mục chia sẻ** (như Computer
  Management › Shared Folders: Chia sẻ & quyền hiệu lực · Phiên SMB · File đang mở · Tiến trình khoá file – `TVolPanel` vpShares dùng chung
  kết quả / luồng với panel Ổ đĩa qua `FMaster`) · Công cụ · Cài đặt (Email & cảnh báo có 2 thẻ: Máy chủ thư & cảnh báo · Người nhận theo
  nhóm dữ liệu – `MailPages`). Trang chỉ có trên Windows: nhãn **Windows** ở thẻ con / tên thẻ trên Linux / macOS.
- **Thuật ngữ chuẩn (đã chốt 1.0.21)**: *quyền hiệu lực* (Effective access – không dùng "quyền thực tế") · *tài khoản không xác định (SID
  mồ côi)* (Orphaned SID) · *Bị từ chối khi quét* (Denied during scan) · *Tiến trình khoá file* (File locks) · *Tài liệu bàn giao máy chủ
  file* (File server handover document – "Hồ sơ" chỉ dùng cho Hồ sơ báo cáo) · *Sức khoẻ ổ đĩa* (Disk health – cả SSD / NVMe) ·
  *Lịch & tác vụ* (EN Scheduled jobs).
- **Thẻ Cài đặt & Lịch & tác vụ** (thay hộp thoại Cài đặt cố định chiều cao – bị mất phần dưới khi phóng to chữ): thẻ cuối
  `TsSet` + `NavSet` (cột trái, mỗi trang `TScrollBox`): Hiển thị · Quét (thư mục bỏ qua, **lịch sử quét** `hist.keep` → `SnapKeep`) ·
  Email & cảnh báo (`CreateMailPane` – khung trong `tfa_mailform`, thêm **Chống làm phiền**) · **Lịch & tác vụ** (`tfa_jobsform`:
  `TJobsPane` + hộp thoại `TJobDlg` theo tGKIT) · **Người nhận báo cáo** (`CreateUnitMailPane`, mail.ini `[unit-mail]`) · Menu chuột
  phải · Bản quyền & cập nhật. Khung dựng sẵn lúc mở app (dựng khi trang đang hiện → GTK đặt sai vị trí nhãn).
  Lõi lịch `tfa_jobs` (không LCL, dùng chung với bản máy chủ – `ParseSchedule`/`NextRun`/`ScheduleText`): sổ `jobs.ini`, loại
  scan/perm/scanperm/verify/copy/organize; Task Scheduler (XML, `StartWhenAvailable`, `IgnoreNew`, tài khoản chạy) chỉ gọi
  `--job <mã>`; mỗi lần chạy một thư mục `yyyy-mm-dd_hhnnss` + `run.log`/`run.ini`, nhật ký `job-log\<mã>.csv` (`;`), giữ N lần,
  khoá `job-run.lock` (không chạy chồng). Cảnh báo chống gửi lặp `ApplyAlertState`/`CommitAlertState` (`alert_state.ini`,
  khoá ổn định từng cảnh báo: mới · nặng hơn · nhắc lại · vẫn còn · đã hết), KHẨN gửi thêm `urgentto`, báo lịch lỗi / lịch trễ,
  thư tóm tắt `GrowthSummary`, `--mail-units` (gửi riêng từng nhóm dữ liệu), `--mail-attach`, `--mail-scope`, `--run-info`;
  `--perm` / `--verify` cũng có `--alerts` / `--mail`. Nút Lịch ở Sao chép / Sắp xếp → `JobScheduleHook`.
- **Tích hợp tNetKit** (app quét mạng tinsoftware): tNetKit gọi bản giao diện `tFolderAudit.exe "<\\máy\chia sẻ>" --page perm|files|…`
  (`FAutoPage` → `OpenAutoPage` sau `ScanFinished`) hoặc `--source-file <csv> --name <tên>` (`ImportSourceFile` → `ReadSourceList` trong
  `tfa_sources`, lưu bộ nguồn rồi quét) / `--source-set <tên>`; dòng lệnh `--import-sources <tệp> [--name]`, `--list-sources`.
  Tên tham số GUI **không** được trùng cờ của `IsCliMode` (VD `--sources` là chế độ dòng lệnh). Đổi các tham số này thì sửa cả `tnk_tfa` bên tNetKit.
- **Báo cáo sạch = PRO** (`pfCleanReport`, quy tắc chung tKit – tGKIT mục 11): mọi bộ ghi dùng `ProClean(…Clean)` (tfa_html, tfa_pdf,
  tfa_permhtml, tfa_permxlsx, WriteTableHtml); ô Báo cáo sạch (hồ sơ báo cáo, thẻ Phân quyền) có ` · PRO`; `--clean` chưa Pro thì báo & bỏ qua.
- **Tự thêm MCP vào trợ lý AI** – `tfa_mcpclients` (không LCL): `MCP_CLIENTS` (claude-desktop, claude-code, cursor, windsurf, antigravity,
  gemini-cli, vscode, cline, codex, lmstudio) – `Locate` tìm mọi tệp cấu hình (Claude Desktop MSIX: `%LOCALAPPDATA%\Packages\Claude_*\LocalCache\
  Roaming\Claude\` + `%APPDATA%\Claude\` + `%LOCALAPPDATA%\Claude-Data\*`), ghi `mcpServers.tfolderaudit` (VS Code `servers` + type stdio, Codex
  TOML `[mcp_servers.tfolderaudit]`, Claude Code qua `claude mcp add --scope user`, không có lệnh thì `~/.claude.json`); sao lưu `.bak-tfa-…`,
  gộp nhiều khối `{ }` (`McpRepairJson` – fpjson chỉ đọc khối đầu, bỏ phần sau!), bỏ `preferences.mcpServers` đặt nhầm, tự ghi JSON (số thực
  giữ dạng thập phân). Giao diện: Cài đặt › Trợ lý AI › Thêm nhanh (`McpCliClick`, `McpCliRefresh`); dòng lệnh `--mcp-clients`,
  `--mcp-install <tên|all>`, `--mcp-uninstall`; CI thử với HOME giả.
- **Thùng rác** – lõi `tfa_recycle` (không LCL): Windows `X:\$Recycle.Bin\<SID>\` (cặp `$I` bản ghi v1/v2: cỡ, giờ xoá FILETIME,
  đường dẫn gốc + `$R` dữ liệu; của mình `SHQueryRecycleBin` / `SHEmptyRecycleBin`; mọi người dùng cần quyền quản trị + Backup; máy chủ
  `\\srv\share` → `NetShareGetInfo` → `\\srv\X$\$Recycle.Bin`), Linux freedesktop Trash (`~/.local/share/Trash` + `.Trash-<uid>`,
  `.Trash/<uid>` từng ổ), NAS `#recycle` / `@Recycle` / `.recycle` (giờ = mtime). Mặc định không liệt kê tên mục của người khác (riêng tư).
  `RecycleEmpty` (theo Thùng rác / tuổi), `RecycleDeleteItems`, `RecycleRestore` (trùng tên → "(khôi phục N)"), nhật ký `recycle-log.csv`.
  Giao diện `tfa_recyclepanel` = thẻ con **Ổ đĩa › Thùng rác** (`TsRecycle`, demo `TFA_DEMO=recycle`, `--page recycle`); thanh
  thông tin ổ hiện "Thùng rác X" (`RecycleSizeOfVolume`); cây thư mục hiện "Thùng rác (…)" (`IsRecycleDirName`). Dòng lệnh `--recycle-bin`,
  `--empty-recycle-bin` (thiếu `--yes` = chạy thử), lịch `jkRecycle` ('recycle', Profile = "<ngày>[ all]"), cảnh báo `akRecycle`, MCP
  `recycle_bin` + `empty_recycle_bin` (ghi, 2 bước). PRO `pfRecycle`: mọi người dùng, máy chủ / NAS, theo tuổi, lịch, cảnh báo.
- **Phân quyền** có 4 thẻ con (`NavPerm`): Ma trận quyền `TsPermMx` (PermPanel) · Kiểm tra truy cập `TsAccess` · Quyền tạm thời `TsTemp` ·
  Sao lưu & sửa quyền `TsPermFix` (chuyển từ Công cụ). **Kiểm tra truy cập** – lõi `tfa_access` (không LCL): `AccountToSid`
  (LookupAccountName, cả máy chủ trong UNC) → Authz (`AuthzInitializeContextFromSid` – nhóm lồng nhau; `AuthzAccessCheck` MAXIMUM_ALLOWED
  trên SD NTFS và SD chia sẻ `NetShareGetInfo` 502 / chia sẻ cục bộ chứa thư mục); không Authz → tự tính `EvalAcl` (Deny trước Allow);
  Linux `id -u/-G` + `EvalPosix`. Kết quả: mức (`TAccessLevel`), `BlockedBy` share / deny / ntfs, `Causes` (mục khớp, kế thừa từ – `OriginOf`),
  lời khuyên. Sửa nhanh `PermGrant` / `PermRevoke` (`tfa_permfix`: thêm đúng một ACE `(A;OICI;mask;;;SID)`, so SDDL trước / sau lấy chuỗi
  ACE đã thêm; Linux `setfacl -R -m u:x:rX,d:…`). **Quyền tạm thời** – `tfa_tempaccess`: `temp-access.json`, `TempGrant` (tạo lịch
  `jkTempAccess` 'tempaccess' mỗi giờ → `--temp-access-due`), `TempRevokeDue` (thu hồi + nhắc trước 1 ngày), PRO `pfTempAccess`.
- **Tăng trưởng gần đây** – `tfa_growth` (không LCL): Windows NTFS + quản trị: `FSCTL_READ_USN_JOURNAL` từ FirstUsn, lọc TimeStamp ≥ mốc &
  lý do tạo / ghi → `OpenFileById` + `GetFinalPathNameByHandleW`; khác: duyệt theo mtime; gom theo chủ sở hữu (`ReadOwner`) & thư mục 2 cấp.
  Thẻ `TsGrowth` (Ổ đĩa), demo `GrowthDemo`, lịch `jkGrowth` ('growth', Profile "<giờ> <GB>"), PRO `pfGrowth` (lịch, email, HTML).
- **Chi phí lưu trữ (ước tính)** – `tfa_cost`: `cost.ini` (đơn giá / TB / tháng, số bản, tiền tệ), `CostText`; hiện ở thanh tổng, cột
  Nhóm dữ liệu (cột 9), Trùng lặp, Tăng trưởng, Hồ sơ; Cài đặt › Chi phí lưu trữ (`PgSetCost`), `--cost-set`.
- **Tài liệu bàn giao máy chủ file** – `tfa_handover.HandoverHtml` (ổ / BitLocker / VSS / hạn mức từ `CheckVolumes`, chia sẻ, FSRM, thư mục cấp 1,
  lịch, quyền tạm thời, ghi chú bàn giao) – Xuất báo cáo ▸ (tag 11) và `--handover`.
- **Chuyển máy chủ file** – `tfa_migrate` (7 bước, trạng thái `migration.ini`, robocopy `/E /COPY:DATSOU /DCOPY:DAT /MT:16 /XJ /B` – mã < 8
  là thành công; Linux rsync -aAXH) + thẻ `TsMigrate` (Công cụ; nhật ký `TSafeLines` có khoá), PRO `pfMigrate` từ bước 2; `--migrate-check`,
  `--migrate-verify`. tKit Link: `--page access|growth|tempaccess|migrate` mở thẳng thẻ không quét (`--user` cho access), caps
  `access-check`, `recent-growth`.
- **Liên kết tCleanKit** (`tck`, kho phát hành `tinsoftware/tCleanKit-releases`): `CleanKitPageFor` / `OpenCleanKit` (`tfa_kitlink`) – Thùng rác › Dọn rác khác…
  (`--page clean`), menu chuột phải thư mục rác / cache trong cây (`cmCleanKit`: `clean` / `ai` / `apps`); ô giới thiệu `SISTER_APPS`
  (logo `assets/brand/apps/tcleankit.svg`). tFA chỉ chỉ chỗ, không tự xoá thay tCleanKit.
- **Tìm nhanh** (kiểu Everything) – lõi `tfa_quickfind` (không LCL): Windows NTFS + quyền quản trị → `\\.\X:` + `FSCTL_ENUM_USN_DATA`
  (USN_RECORD_V2: FRN / FRN cha 48 bit, tên) → bảng FRN sắp xếp + tìm nhị phân; gốc = FRN của `X:\` (`GetFileInformationByHandle`);
  cập nhật `Refresh` = `FSCTL_READ_USN_JOURNAL` (tạo / đổi tên / xoá); khác → duyệt thư mục (`BuildWalk`). Mỗi mục giữ `Key` = tên viết
  thường bỏ dấu (`QfFold` – `MkStripAccents`). Cú pháp `QfParse`: từ (AND) · "cụm" · `* ?` · `ext:` · `path:` · `folder:`/`file:` ·
  `size:>` · `modified:>` · `!từ`; dung lượng / ngày chỉ đọc cho kết quả (lọc theo size tối đa 300.000 mục). Giao diện `tfa_quickpanel`
  = thẻ con đầu **Tìm file › Tìm nhanh** (`TsQuick`, Ctrl+Shift+F, danh sách ảo OwnerData, demo `TFA_DEMO=quick` + `TFA_FIND`).
  Dòng lệnh `--quick-find`, MCP `quick_find` (chỉ mục giữ trong phiên). Miễn phí.
- **Khôi phục file ẩn (USB)** – lõi `tfa_usbfix` (không LCL): `UsbCheck` (Ẩn + Hệ thống – bỏ `SYS_NAMES`; .lnk đọc chuỗi in được tìm
  `BAD_TARGETS` hoặc trùng tên thư mục bị ẩn; `autorun.inf`; script ở gốc), `UsbUnhide` / `UsbQuarantine` (vào `<config>/usb-fix/
  quarantine-<giờ>/`, đuôi `.quarantine`, khác ổ thì chép rồi xoá) / `UsbUndo` theo nhật ký TAB `hành động·đường dẫn·thuộc tính·đích`.
  Giao diện `tfa_usbfixpanel` = **Công cụ › Khôi phục file ẩn (USB)** (`TsUsbFix`, demo `usbfix` dùng `UsbDemo`). Dòng lệnh `--usb-check`
  (mã 3), `--usb-fix [--quarantine] [--yes]`, `--usb-undo`; MCP `usb_check`, `usb_fix` (ghi, 2 bước). Miễn phí. Không phải diệt virus.
- **Sao lưu & sửa quyền** – lõi `tfa_permfix` (không LCL): `.tfaacl` (UTF-8: `#tFolderAudit-acl 1`, `#root`, `#machine`, dòng
  `tương đối TAB SDDL`) + `.icacls` (UTF-16LE không BOM, tên tương đối so với thư mục cha của gốc, dòng `D:` SDDL – `icacls /restore`
  đọc được); `PermDiff` / `PermRestore` (chỉ mục khác, bỏ ACE kế thừa, cờ P → PROTECTED); `PermFix` inherit / reset (`D:AI` mọi mục con
  kể cả file) / orphans (ACE `S-1-5-21-` không phân giải được) / takeown (`S-1-5-32-544` + `(A;OICI;FA;;;BA)`) – luôn tự sao lưu vào
  `<config>/perm-backups/` trước, chặn thư mục hệ thống & gốc ổ (`PermProtectedPath`), nhật ký `perm-fix-log.csv`. Linux: `getfacl -R`
  / `setfacl --restore` (sửa chỉ Windows). Giao diện `tfa_permfixpanel` = **Công cụ › Sao lưu & sửa quyền** (3 thẻ con). Dòng lệnh
  `--perm-backup`, `--perm-restore [--yes]`, `--perm-fix --op … [--tree] [--yes]`; lịch `jkPermBackup` ('permbackup', Profile `dirs`
  / `files`); MCP `perm_backup`, `perm_fix` (ghi, 2 bước). PRO `pfPermFix`: cả cây, reset, lịch, MCP sửa.
- **Sức khoẻ ổ đĩa (S.M.A.R.T.)** – lõi CHUNG `src/tkit_smart.pas` (không LCL; sau này tNetKit dùng lại – chép nguyên văn): Windows
  `\\.\PhysicalDriveN` (IOCTL_STORAGE_QUERY_PROPERTY tên / serial / bus / SSD-HDD; SATA `SMART_RCV_DRIVE_DATA` → dự phòng
  `IOCTL_ATA_PASS_THROUGH`; USB lệnh SAT qua `IOCTL_SCSI_PASS_THROUGH` ATA16/12; NVMe log 02h qua StorageDeviceProtocolSpecificProperty;
  ổ logic `IOCTL_VOLUME_GET_VOLUME_DISK_EXTENTS`) – cần quyền quản trị; Linux / macOS / NAS `smartctl --scan -j` + `-a -j`
  (`SmartFromSmartctlJson`; không có smartctl → chỉ liệt kê /sys/block). Tên thuộc tính theo hãng (`VendorOf`: wd, samsung, crucial,
  kingston, intel, seagate…), dữ liệu đã ghi theo đơn vị của hãng (GiB / LBA / 32 MiB), tuổi thọ (WD E6 raw, Samsung B1, Crucial CA,
  Intel E9, E7), bảng TBW `TBW_TABLE` (model + dung lượng); `SmartEvaluate` → Tốt / Cần chú ý / Nguy hiểm + phát hiện + câu kết luận.
  Kiểm thử không cần ổ thật: `TKIT_SMART_DEMO=1` · `TKIT_SMARTCTL_JSON=<tệp;…>` (mẫu `tests/smart/*.json`); `TFA_DEMO` → `SmartDemo`.
  Lớp tFA `tfa_diskhealth`: lịch sử `<config>/disk-health/<serial>.csv` (ghi cả bản miễn phí, ≤ 1 dòng / 6 giờ nếu không đổi), xu hướng
  & dự báo (`DiskTrendOf`, `DiskTrendLines`), TBW tự nhập `disk-health.ini [tbw]`, cảnh báo `akDiskHealth` (`DiskHealthAlerts`, khoá
  `smart:<serial>` / `smart-tbw:<serial>`), HTML / CSV. Giao diện `tfa_diskpanel` = thẻ con **Ổ đĩa › Sức khoẻ ổ đĩa**
  (`NavVol`: `TsVolMain` · `TsDisk`; demo `TFA_DEMO=disk`; `--page disk`). Dòng lệnh `--disk-health [--json] [--html] [--csv] [--alerts]
  [--mail]` (mã thoát 3 = có ổ cần chú ý), lịch `jkDisk` ('disk'), MCP `disk_health`. PRO `pfDiskHealth`: xu hướng, dự báo, cảnh báo,
  email, lịch, xuất báo cáo; đọc + kết luận miễn phí. CHỈ ĐỌC – không self-test.
- **tKit Link** (liên kết app máy tính tinsoftware – skill chung `.claude/skills/tkit-link/SKILL.md`, **bản gốc ở repo này**): unit chung
  `src/tkit_link.pas` (không LCL – chép nguyên văn sang tNetKit / tVideoAuto; sửa ở đây trước rồi chép) – ghi danh
  `HKCU\Software\tinsoftware\Apps\<app>` / `~/.config/tinsoftware/apps.ini` (Path, Cli, Version, Caps, LastRun, ManualPath; kiểm thử
  `TKIT_APPS_INI`), `KitFind` (tự chọn → ghi danh → bên cạnh → chỗ cài quen), `KitInstall` (Release chính thức, SHA-256 bắt buộc,
  `%LOCALAPPDATA%\tinsoftware\<app>`). Phía tFA `tfa_kitlink` (`KitLinkInit` – nối HttpGet / Sha256File / `_`, `TFA_CAPS`; hộp thoại
  chưa cài 4 nút `KitOpenApp`), Cài đặt › **Ứng dụng liên kết**, thẻ Ổ đĩa › *Tìm thư mục chia sẻ… bằng tNetKit* (`--page shares --for tfa`),
  dòng lệnh `--capabilities` / `--find-app`. Thêm tham số GUI mới → thêm vào `TFA_CAPS` + bảng mục 5 của skill.
- **Extension trình duyệt tKit tinsoftware** (skill tkit-link mục 7d; unit chung `src/tkit_browser.pas` – BẢN GỐC ở đây, chép y nguyên; hợp đồng
  `PROTOCOL.md` repo `tinsoftware/tKit-extension`): chương trình nhận `tfa_nativehost` (không LCL) – `tfacli.lpr` (và `tfa.lpr`, khi máy chỉ có exe
  giao diện) gọi `NativeHostRun` khi `KitIsNativeHostLaunch`, TRƯỚC mọi xử lý khác (stdout chỉ dành cho khung tin). Lệnh: `tfa.open {value, page}`
  (đường dẫn Windows / UNC / `file:///` → `FileUrlToPath`; link tới file → thư mục chứa; không có → `not_found`; trang `TFA_OPEN_PAGES`) và
  `tfa.downloads` (nút popup – `DownloadsDir`: `FOLDERID_Downloads` / `XDG_DOWNLOAD_DIR` / `~/Downloads`, trang `files`) CHỈ mở bản giao diện
  `"<thư mục>" --page …` (`LaunchGui`: Windows `CreateProcessW` + `CREATE_BREAKAWAY_FROM_JOB`) – không quét, không đọc tệp; `tkit.open` chỉ
  `TFA_DIRECT_PAGES` (dùng chung với `ExternalOpen` / `FormShowHandler` – cửa sổ đang mở nhận `--page` mở thẳng cả khi không có đường dẫn);
  `tkit.status` = lần quét gần nhất (`Recent[0]` + tên ảnh chụp lịch sử). Cài đặt › Ứng dụng liên kết › khối *Trình duyệt* (`RefreshBrowser`,
  `BrowserConnectClick`, `BrowserRemoveClick`), `TfaAfterMove` gọi `KitBrowserRefresh`; dòng lệnh `--browser-status` / `--browser-install [ds]` /
  `--browser-uninstall [ds]` (`RunBrowserCli`). Kiểm thử `scripts/test_nativehost.py` (CI job linux: khung tin + GUI giả qua `TKIT_APPS_INI`
  ManualPath) + `--browser-install` vào HOME giả. Thêm lệnh `tfa.*` → `Hello` (`KitAction`) + `Handler` + test + skill mục 5 + hướng dẫn.
- Đề xuất sau: thư mục rỗng. Đã có: i18n Tiếng Việt / English.

- **Đổi ngôn ngữ / cỡ chữ áp dụng ngay, không mở lại app** (quy tắc chung tGKIT mục 10 – bản gốc ở đây; mẫu tNetKit #61):
  `LangItemClick` / `ZoomItemClick` → `QueueRelive` → `ReliveAsync` (`I18nInit` dựng bảng mới rồi thay, giữ bảng cũ một lượt) →
  `RebuildUI` trong CÙNG cửa sổ: chụp trạng thái (`tfa_uistate.TUiSnap` – thẻ, thẻ con, ô chọn / nhập / số / đánh dấu, danh sách;
  nhánh đang mở & dòng đang chọn trong cây) → `DestroyUi` (huỷ mọi component trừ đồng hồ giữ việc `Timer`, `CheckTimer`, `UpdTimer`,
  `MovedTimer`, `FBatchTimer`, `FPendTimer`, `FOrgStartTmr`, `FReliveTimer` và khay + menu khay) → `BuildUI` (không đặt lại vị trí khi
  `FBuilt`) → nạp lại từ trường của form (`FRoot`, `FJob` / `FRescanJob` đang quét, `RestoreDerived` dùng lại file lớn nhất / loại /
  tuổi, không duyệt lại mô hình) → khôi phục. **Trường giao diện của `TMainForm` CHỈ khai báo giữa `FUiFirst` … `FUiLast`** và chỉ kiểu
  component (mảng tĩnh được); mảng động component (`FSetChk`, `LblLink`, `LblMcpCli`…) để ngoài khối và thêm vào chỗ xoá trong
  `RebuildUI`; đối tượng không phải component tạo trong `BuildUI` phải `if X = nil then` (VD `FHist`, `FFilterHits`). Sự kiện form chạy
  lúc huỷ thoát sớm khi `SvcRebuilding`. **Panel có luồng / dữ liệu chỉ trong bộ nhớ** cất qua `tfa_services` (`TSvcThreadPark`:
  `Hold` / `Release`, `SvcPark` / `SvcTake` / `SvcDropAll`): destructor `if SvcRebuilding` gói lại, constructor gọi `TakeParked` –
  Phân quyền (luồng đọc quyền, ma trận, họ tên sửa tại chỗ, cách xem), Trùng lặp, Theo định dạng, So sánh, Sao chép & di chuyển (kế hoạch,
  lần chạy, chạy thật đang chờ hỏi), Sắp xếp (kế hoạch, bộ quy tắc đang soạn, **luồng theo dõi thư mục**), Chuyển máy chủ file, Dấu hiệu bất
  thường, Ổ đĩa / Thư mục chia sẻ (panel chính), Rà soát quyền, Sao lưu & sửa quyền, Chủ sở hữu, Tăng trưởng, Tìm nhanh (chỉ mục),
  Kiểm tra truy cập, S.M.A.R.T., Thùng rác, USB, Bẫy mã độc (lần phát hiện), Tạo thư mục (mẫu đang soạn). **Panel mới có luồng → làm
  y như vậy.** Máy chủ web / MCP / lịch quét chạy ở tiến trình khác (`--serve`, `--mcp`, lịch hệ điều hành) – không liên quan. Dự phòng:
  đang xử lý bản trùng / xoá ở A (vòng `ProcessMessages`) hoặc đang mở hộp thoại modal (Xuất báo cáo, Hồ sơ, chọn thư mục, hỏi xác nhận…)
  → hoãn (`FRelivePending`, `FReliveTimer` 500 ms thử lại), thanh trạng thái báo lý do, tự áp dụng khi hết vướng – không hỏi mở lại app
  (Cài đặt là thẻ, không phải hộp modal – đổi ở đó áp dụng ngay); lỗi giữa chừng → báo rồi mở lại app.
  Chạy thử: `TFA_RELANG=en,vi,…` · `TFA_REZOOM=125,110,…` · `TFA_RELIVE_EVERY=<ms>` (mặc định 2000) · `TFA_RELIVE_LOG=<tệp>` (mỗi lượt:
  ms, RSS, `busy=` việc đang chạy, `watch=` số thư mục đang theo dõi, `parked`, `comps`, `uifields=ok`; hoãn → `pending … reason=modal|busy`,
  áp dụng sau đó → `applied-after-pending`) · `TFA_RELIVE_QUIT=<ms>` · `TFA_RELIVE_DLG=<ms>` (mở hộp thoại modal thử ngay trước lượt đầu,
  tự đóng sau <ms>);
  kèm `TFA_DEMO=dup|perm|copy|cmp…`, `TFA_COPY_RUN=1` (Sao chép demo: chạy thật ngay sau chạy thử, không hỏi).

## Quy ước mã

- Giao diện dựng bằng code (không .lfm); DPI: `S()`; màu / phông / biểu tượng: `src/tfa_ui.pas`, hằng thương hiệu `src/tfa_brand.pas`.
- Biểu tượng Lucide đóng gói sẵn trong `assets/tfa_assets.res` – **dùng biểu tượng mới phải thêm tên vào `ICONS`
  trong `scripts/gen_assets.py` rồi chạy `scripts/build-assets.sh`** (commit cả `.res`).
- Lõi (quét, báo cáo, HTML/PDF/CSV, CLI) không phụ thuộc LCL để bản `tFolderAudit-cli.exe` gọn và chạy Server Core.
- TLabel hiển thị đường dẫn / chữ có `&` → `ShowAccelChar := False`; caption có `&` viết `&&`.
- Unit dùng `Windows` ở phần implementation thì gọi `Types.Rect`, `Graphics.TBitmap` (tránh trùng tên).
- **Đa ngôn ngữ (i18n):** chuỗi hiển thị viết tiếng Việt trong `_('…')` (`src/tfa_i18n.pas`); sửa chuỗi xong chạy
  `python3 scripts/i18n.py` rồi **dịch mục mới trong `lang/en.po`** theo `docs/thuat-ngu.md` (commit `.pot`, `.po`,
  `src/tfa_lang_data.inc`). Chữ không dấu (VD `'File'`, `'Nay'`) script không tự phát hiện – vẫn phải bọc `_()`.
  Cùng chữ nguồn khác nghĩa → `_('@ngữcảnh|chữ')`. Số / ngày dùng `NumFmt`, `FmtDate` (không cứng `dd/mm/yyyy`).
  Chuỗi kỹ thuật không dịch: thêm chú thích `{noi18n}` cuối dòng.
- Thêm mục vào hồ sơ báo cáo: sửa `TReportProfile` (Create / Assign / Load / Save), trình sửa `tfa_profileform.pas`,
  HTML + PDF + (CSV nếu có), tuỳ chọn CLI.

## Kiểm tra

- **Trợ lý AI – máy chủ MCP (PRO `pfMcp`)** – lõi `tfa_mcp` (không LCL): JSON-RPC 2.0 MCP (protocol 2025-06-18 / 03-26 / 2024-11-05),
  một bộ xử lý `McpHandle` cho 2 đường: **stdio** `tfacli --mcp` (stdout CHỈ JSON – `HasConsole := False`; bản GUI Windows cũng chạy được)
  và **HTTP** `POST /mcp` của `--serve` (`McpHttp` trong `tfa_server`: Bearer token – Cài đặt web tạo token, lưu `McpTokenHash` SHA-256,
  hoặc `TFA_MCP_TOKEN`; chặn Origin lạ; phạm vi = `DataRoots`; không SSE, thông báo → 202). Công cụ chỉ đọc: scan (giữ ≤ 4 lần quét trong
  phiên), top_folders, largest_files, find_files, files_by_type, duplicates, permissions, permission_risks, security_scan, disk_health, compare_previous,
  growth_trend, export_report; ghi (chỉ `--mcp-allow-write` / `McpWrite`): quarantine_duplicates, undo_quarantine, fix_extensions,
  undo_fix_extensions – luôn 2 bước (lần 1 trả kế hoạch + `confirm_code`, lần 2 kèm mã), có `destructiveHint`. Kèm resources
  (`tfa://session`, `tfa://guide/cli`, `tfa://scan/<n>`) & prompts (storage_audit, permission_review, cleanup_plan, backup_health,
  security_check). `--mcp-roots`, kết quả ≤ 500 dòng / lần, nhật ký `mcp-log.csv`, tiến độ quét qua notifications/progress (stdio).
  Mô tả công cụ tiếng Anh (cho mô hình). Cài đặt › **Trợ lý AI (MCP)** trong app: đoạn cấu hình Claude Desktop / Claude Code / VS Code
  (`--mcp-config` in ra). Kiểm thử `scripts/test_mcp.py` (CI: stdio, stdio --write, HTTP). Công cụ mới → thêm vào `ToolsList` + `CallTool`
  + test + tài liệu (mục 14 hướng dẫn dòng lệnh).
- **Bản Linux**: giao diện GTK2 (Ubuntu 24.04+ không có sẵn → `scripts/linux/tFolderAudit.sh` kiểm tra & báo lệnh cài; `.deb`
  `Depends: libgtk2.0-0t64 | libgtk2.0-0`; `install.sh` cài cho người dùng). Đóng gói `scripts/linux/build.sh`. HTTPS: FPC 3.2.2 không biết
  `libssl.so.3` → `tfa_ssl3` chèn ".3" vào `DLLVersions` (dùng trước `opensslsockets`). Quét bỏ hệ thống file ảo (`/proc`, `/sys`…) và
  file không thường (socket, FIFO, thiết bị). `RelaunchSelf` (dự phòng khi không đổi ngôn ngữ / cỡ chữ ngay được) lấy đường dẫn thật `/proc/self/exe`, `setsid` + chờ 1 giây.
- **Ghi chú phát hành**: thay đổi người dùng thấy được mà chưa phát hành → ghi dồn vào `docs/release-notes/next.md` ngay khi làm; mỗi lần đổi AppVersion đổi tên / gộp next.md thành `docs/release-notes/v<phiên bản>.md` (Có gì mới VI + EN, mục Tải về) – **GỘP mọi thay đổi kể từ
  bản đã PHÁT HÀNH gần nhất** (đổi phiên bản nhiều lần mà chưa build thì gộp hết; người dùng nhảy nhiều bản thấy đủ) – bước phát hành dùng làm ghi chú Release (hiện trong hộp thoại cập nhật của app); quên thì CI tự
  soạn: next.md → tiêu đề commit chạm mã app kể từ bản đã phát hành gần nhất (tra danh sách Release), qua bộ lọc chung `scripts/tkit-notes-filter.sh` (**bản gốc ở đây**, chép y nguyên sang mọi app tKit). **Chỉ ghi tính năng / sửa lỗi** – không CI, bản dịch, tài nguyên, CLAUDE.md, tên unit / tệp, thông tin cá nhân (tGKIT mục 11). Sửa ghi chú bản đã phát hành: Actions › *Release notes* (token `TFA_GH_TOKEN` –
  phiên Claude không ghi trực tiếp được repo tFolderAudit-releases).
- **Trước khi đẩy, biên dịch chéo bản Windows** (unit `Windows` che `Max`/`Min`/`FindClose`… của RTL – bản Linux không thấy lỗi):
  `lazbuild --os=win64 --cpu=x86_64 --ws=win32 tfa.lpi` và `mkdir -p lib/cliw && fpc -Twin64 -Px86_64 -O2 -dTFA_CONSOLE -Fu/opt/lazarus/components/lazutils/lib/x86_64-win64 -Fusrc -FUlib/cliw -FE<thư mục tạm> tfacli.lpr`.
- Linux: `lazbuild --ws=gtk2 tfa.lpi`; chạy thử giao diện `xvfb-run` + `TFA_DEMO=units|files|types|ages|dup|ftype|ftypereal|perm|security|securitydeep|volume|volopen|mkdir|export|profiles|about`
  (quét xong tự mở thẻ / hộp thoại để chụp ảnh).
- Windows (build chéo): `lazbuild --os=win64 --cpu=x86_64 --ws=win32 tfa.lpi`; bản dòng lệnh
  `fpc -Twin64 -O2 -dTFA_CONSOLE -Fusrc -FUlib/cli -FEbin tfacli.lpr`.
- CI `.github/workflows/build.yml`: build trên Windows thật, chạy thử dòng lệnh, chụp ảnh giao diện, đóng gói zip portable.
- **Cài đặt & xuất như hiển thị**: bảng Cài đặt (`ShowSettings` trong `tfa_main`, nút bánh răng, Ctrl+,) dùng chung mã thẻ với
  menu Hiển thị (`DoViewTag` / `ViewState`) – tuỳ chọn mới thêm vào cả hai. Xuất thẻ đang xem: `tfa_viewexp` lấy bảng từ
  TLazVirtualStringTree / TListView (cột đang hiện, dòng đang hiện) → `tfa_viewtable` (CSV, HTML) / `WritePdfTable` (`tfa_pdf`).
  Bảng mới trong thẻ tự xuất được, không cần mã riêng.
- **Phiên bản & tự cập nhật**: `AppVersion` (`src/tfa_brand.pas`) **giữ nguyên cho tới khi người dùng yêu cầu đổi** – không tự tăng. Release chỉ đăng bản Windows (zip + .sha256); Linux / SPK chỉ ở Artifacts. **Ngoại lệ do người dùng yêu cầu từng lần**: Run workflow tích `all_platforms` → lần đó kèm Linux (GTK2), macOS (.app chưa ký), NAS (SPK, image Docker, `tFolderAudit-nas-deploy.zip`) – lần sau mặc định lại chỉ Windows (v1.0.6 đã làm một lần).
  CI dừng nếu thẻ phát hành ≠ `v` + AppVersion. App (`tfa_update`, `tfa_updateform`) hỏi `releases/latest` khi mở app, cách lần trước ≥ 6 giờ,
  lần lượt 3 nguồn `UpdSources` (nguồn trước lỗi / 404 thì hỏi nguồn sau; `--check-update --source N` thử từng nguồn):
  1. `tinsoftware/tFolderAudit-releases` (public – chỉ bản phát hành, CI đẩy bằng secret `TFA_GH_TOKEN`) ·
  2. `tinsoftware/tFolderAudit` (repo mã nguồn – có thể private) · 3. `https://tinsoftware.net/tFolderAudit-update.json`
  (Worker repo `tinsoftware/tinsoftware.net` lấy từ 1 → 2, giữ bản tốt cuối cùng). Mục tiêu: ẩn mã nguồn mà app vẫn luôn cập nhật được
  (`[view] upd.auto / upd.last / upd.skip`), tải `tFolderAudit-win64.zip` + `.sha256`, so SHA-256 (`tkit_sha256`), đổi exe cũ thành `*.old`
  (lần mở sau tự xoá), chép file mới. Tự kiểm tra: tải ở nền (`TInstallThread`), chờ hết quét (`UpdTimerTick`),
  đếm ngược 10 giây (`ShowRestartCountdown`) rồi `RestartApp`. `TFA_NO_UPDATE=1` hoặc `TFA_DEMO` tắt tự kiểm tra.
- **Giai đoạn 7 (mở rộng, Pro thử nghiệm)**: quyết định & thứ tự làm ở `docs/gd7-mo-rong.md`. Pro: `src/tfa_pro.pas` (`ProAllowed`, nhãn *PRO · thử nghiệm*). Thẻ con: `src/tfa_subnav.pas` (Phân loại file, Tìm file, Công cụ – dọc); mở thẻ bằng `ShowPage`, kiểm tra bằng `IsShown`, thẻ đang xem `CurPage` / `CurPageCaption` (tfa_main).

- **Thanh đầu & thư mục cài (quy tắc chung tKit 12/2026 – tGKIT mục 5, skill tkit-link mục 6c):** bấm logo = Giới thiệu (`TTfaHeader.OnLogoClick`); **nút phiên bản** `BtnVer` (`RefreshVerBtn` / `BtnVerClick`; trạng thái `UpdState` trong `tfa_updateform` từ `upd.latest`, `upd.pub` – `RememberLatest` sau mỗi lần hỏi; xanh `bkOk` · cam `bkWarn` (có bản mới / đang tải / chờ khởi động lại `FUpdReady`) · đỏ `bkErr` (bản mới đã ra ≥ 30 ngày hoặc cách ≥ 2 bản) · tối chưa kiểm tra; thiếu chỗ thì thu còn số phiên bản – `LayoutHeader` → `LayoutHeaderOnce` 2 lần); Ứng dụng liên kết cài vào thư mục chọn (`KitPickDir`) + **Di chuyển…**; Cài đặt › Bản quyền & cập nhật › **Thư mục cài** (Mở thư mục · Di chuyển… chính app – `SetMoveSelfClick`, bản mới xử lý ở `MovedTick` → `KitHandleMoved` → `TfaAfterMove`). Thử trạng thái nút: `TFA_CONFIG=<thư mục>` với `[view] upd.latest=… upd.pub=yyyy-mm-dd`.

## Bản web (`web/`)

Cùng khuôn bản web tVideoAuto (`web/` bên repo tVideoAuto): Cloudflare Worker **`tfolderaudit`**, tên miền `tfolderaudit.tinsoftware.net`, JS thuần,
không bước build. Trang sản phẩm tinsoftware.net `/app/tfolderaudit` có dòng **Web** (mục Nền tảng) trỏ về đây.

- `web/src/worker.js` (định tuyến: `/` vi · `/en` en dựng sẵn, `/robots.txt`, `/sitemap.xml` (vi + en, hreflang), `/ads.txt`, `/llms.txt`,
  `/api/v1/status`, `/privacy` `/terms` → trang tinsoftware.net; file chính chỉ `export default` – Workers không cho xuất hằng số, hằng số để
  ở `page.js`), `page.js` (chữ trang + **Hỏi đáp** `T[lang].faq` + chữ app `T[lang].app` truyền qua `<script type="application/json" id="cfg">`;
  SEO: title / description / keywords, og (ảnh `public/og-vi.jpg`, `og-en.jpg` 1200×630), canonical + hreflang, JSON-LD WebApplication + FAQPage +
  BreadcrumbList), `icons.js` → `public/icons.js` (Lucide).
- **Quản trị** = tVietCalendar › Quản trị › **tFolderAudit › Thiết lập** (`cfg.sites.tfa`): SEO (tiêu đề, mô tả, từ khoá – chỉ trang tiếng Việt;
  ảnh chia sẻ), index (noindex, Disallow), sơ đồ trang (bỏ / thêm), ads.txt (trống = ads.txt chung tinsoftware.net), **mã chèn** head / đầu body /
  cuối body (AdSense, Analytics…), **khu vực chèn** top (dưới phần giới thiệu) · mid (giữa ô quét và khối bản máy tính) · foot (trước chân trang).
  Worker đọc `GET https://tvietcalendar.tinsoftware.net/api/site?id=tfa` (nhớ đệm 60 giây; lỗi mạng → bản đang có / mặc định = cho index).
  Có mã chèn → CSP thêm `'unsafe-inline'` + đúng host trong mã (AdSense thêm host phụ – `cspFor`), không có thì `script-src 'self'`.
- **Quét chạy hết trên trình duyệt** – Worker không nhận file / tên file: `public/app.js` (chọn thư mục bằng File System Access API, trình duyệt
  khác `<input webkitdirectory>`; tổng quan, cây thư mục, bản đồ dung lượng, 200 file lớn, loại & tuổi, tìm file, file trùng SHA-256 – file
  > 512 MB so 16 đoạn mẫu – và **kiểu tìm theo tên** `nameGroups` (trùng tên · tên gần giống · chuỗi sao lưu N bản mới nhất + sức khoẻ;
  cùng quy tắc với `tfa_dupname` bản máy tính – sửa một bên thì sửa cả hai), so sánh lần quét – tóm tắt thư mục tới 4 cấp lưu `localStorage` `tfa-web.snaps` 20 lần, CSV, báo cáo in / PDF),
  `public/dirscan.js` (lõi thuần, dùng chung kiểm thử), `app.css`, `theme.js` (sáng / tối `tfa-theme`).
- Chưa có Pro / đăng nhập ở bản web (mọi tính năng miễn phí). Phần trình duyệt không đọc được ghi ở khối *Cần nhiều hơn? Dùng bản máy tính* + nút
  **TẢI BẢN MÁY TÍNH** → `/app/tfolderaudit` + dòng *Có trên: Windows · macOS · Linux · Web*.
- Triển khai: Cloudflare Workers Builds nối repo (đã nối), thư mục gốc `web/`, `npx wrangler deploy` – đẩy lên main là tự lên. Chạy thử:
  `cd web && npx wrangler dev`. Kiểm thử: `cd web && node --test test/*.test.js` (cấu hình quản trị giả qua `env.TFA_BASIC`); CI chạy ở job Linux.
- Link ngắn `f.` → bản web (đã chuyển 12/12/2026).
- **Blog (SEO)** – cùng kiểu đường dẫn blog tinsoftware.net: `/blog` · `/blog/<slug>` · `/blog/cat/<chủ đề>` – EN `/en/blog` · `/en/blog/<slug>` ·
  `/en/blog/cat/<topic>` (`cat` – chữ viết tắt chung mọi site tinsoftware, TS-SKILL; slug riêng từng ngôn ngữ; slug ngôn ngữ kia → 301; đường dẫn cũ `/bai-viet…`, `/en/guides…`, `/chuyen-muc/…`, `/category/…` → 301).
  Nội dung `web/src/articles.js` (`TOPICS` 5 chuyên mục – `id` khoá nội bộ + `slug` vi / en, `ARTICLES` – mỗi bài: `id` cố định, `topic`, `web` = làm được ở bản web, `rel`, vi / en:
  slug, name, title, desc ≤ 170, lead, `s` các phần, `faq`, `cta`), trang dựng ở `web/src/artpage.js` (khung chung `shell()` của `page.js`; JSON-LD
  TechArticle + FAQPage + BreadcrumbList, trang Blog / chuyên mục CollectionPage + ItemList), `public/nav.js` (nút sáng / tối khi không nạp app.js). Trang chính có
  khối *Bài viết hướng dẫn*; sơ đồ trang + `/llms.txt` tự liệt kê bài. **Chỉ viết tính năng có thật** (đối chiếu `docs/huong-dan-su-dung.md`, tên thẻ bản
  web theo `T[lang].app.tabs`), ghi rõ bản web hay bản máy tính / Pro; ví dụ dùng dữ liệu giả (`\\fs01\Data`, `CONGTY\lan.nguyen`). Đổi tính năng / tên
  thẻ → sửa bài liên quan. Thêm bài: một mục `ARTICLES` (kiểm thử kiểm tra trường, slug, rel, độ dài).

- **Ô chọn tài khoản / nhóm** – `tfa_accountpick` (`MakeAccountCombo` + `TAccountPicker`: gõ hoặc ▾; vừa dùng `acct.recent`, ACL của thư
  mục, nhóm có sẵn, `LocalAccountList` (NetUserEnum / NetLocalGroupEnum; Linux /etc/passwd, /etc/group), AD `LdapSearchAccounts` (anr=,
  luồng nền, gõ ≥ 2 chữ); `AccountOfLine` bỏ phần mô tả). Dùng ở Kiểm tra truy cập, Quyền tạm thời, Tài khoản chạy của lịch.
- **Đường dẫn gốc ổ**: luôn chuẩn hoá bằng `NormDir` (tfa_fmt) – "E:\" giữ dấu \ ("E:" = thư mục hiện hành của ổ E!).
- **Rà soát quyền định kỳ (Access review – ISO 27001 A.5.18)** – `tfa_review` (lõi: `ReviewBuild` đọc ACL thư mục từng nhóm dữ liệu,
  `ReviewTargetsFromSpec` (A\*;B), lưu `<cấu hình>/access-review/<mã đợt>.json`, CSV cột Quyết định GIỮ / THU HỒI (nhận cả KEEP / REVOKE),
  `ReviewImportCsv`, `ReviewApply` → `PermBackup` thư mục rồi `PermRevokeSid` (tfa_permfix – chỉ gỡ ACE ghi trực tiếp; kế thừa → "thu hồi ở
  thư mục cha"), `ReviewWriteMinutes` biên bản HTML, `ReviewSendMails` theo Người nhận theo nhóm dữ liệu) + `tfa_reviewpanel`. Lịch
  `jkReview` ('review', Profile "<tháng>[ send]" → `--access-review <gốc> --if-due N --send`). PRO `pfAccessReview` (gửi, thu hồi, lịch).
  CLI `--access-review[-list|-import|-apply|-minutes]`, MCP `access_review`.
- **Bẫy mã độc tống tiền (canary files)** – `tfa_canary` (2 file mồi / thư mục: `!!!_KiemSoat_AnNinh_KHONG_XOA.xlsx` đầu danh sách +
  `zzz_…txt` cuối; lưu `canary.json` SHA-256 + cỡ + giờ sửa; `CanaryCheck`: sửa / xoá / đổi tên thêm đuôi → Tripped + `canary-log.csv`;
  React = `CanaryOpenUsers` (NetFileEnum 3) + email khẩn (UrgentTo) + `CanaryKickUser` (NetSessionDel, tuỳ chọn AutoBlock); thư mục / ổ
  mạng tạm mất thì KHÔNG báo) + `tfa_canarypanel` (đồng hồ 15 giây khi app mở – cả khi ở thẻ khác, `OnAlarm` → cửa sổ báo động). Lịch
  `jkCanary` ('canary', mỗi giờ → `--canary-watch 59`: kiểm tra mỗi 30 giây). PRO `pfCanary` (email, ngắt phiên, theo dõi khi app đóng);
  phát hiện + báo trên màn hình miễn phí. CLI `--canary-place|remove|rearm|list|check|watch` (check: mã 3 = bị tác động), MCP
  `ransomware_canaries`, cap tKit `canary`.
- **Theo chủ sở hữu** – `tfa_ownerpanel` (Phân loại file): `ComputeOwners` (tfa_owners, chạy nền, dùng chung đệm với báo cáo), nút sang
  Sao lưu & sửa quyền cho tài khoản không xác định.
- **Web quản trị bản máy chủ › Công cụ** (`/tools?t=recycle|growth|disk|canary`, POST `/tools/canary`): Thùng rác #recycle của vùng dữ
  liệu, Tăng trưởng gần đây (thư mục trong vùng dữ liệu), Sức khoẻ ổ đĩa (smartctl), Bẫy mã độc (đặt cần gắn thư mục có quyền ghi).
- **Mã tKit Trọn bộ TKS (lõi chung `tkit_license.pas` – BẢN GỐC ở đây, chép y nguyên sang mọi app tKit cùng `tkit_sha256.pas`,
  `tkit_ed25519.pas`)**: `KitLicInit(app, tiền tố, tên, mã máy riêng)`; `KitParseLicense` nhận `<TT>1-` (v:1, `app` = app mình) và `TKS1-`
  (v:2, `apps` chứa app mình / `*`); mã máy chung `KitSuiteMachineId` (SHA-256 "tKit|mid|" + MachineGuid / machine-id – giống nhau mọi
  app) dùng cho mã TKS, mã lẻ vẫn gắn mã máy riêng app (`KitMidForKey`); kho chung `KitSuiteFile` = `%APPDATA%\tinsoftware\tkit.lic` /
  `$XDG_CONFIG_HOME` hoặc `~/.config/tinsoftware/tkit.lic` (thử nghiệm: `TKIT_SUITE_FILE` hoặc `TKIT_SUITE_LIC`) – kích hoạt TKS ghi cả `license.lic` lẫn kho chung; app không có
  mã riêng tự đọc kho chung ("Đã có tKit Pro trên máy này"); gỡ mã TKS xoá cả kho chung. `KitLicTranslate` nối hàm dịch. tfa_license
  chỉ còn phần riêng tFA (dùng thử, trạng thái, online). Mã thử: `tests/license/suite-expired.lic`, `suite-tnk.lic`.
  Cùng tệp còn **cách gọi mức thấp** mà tNetKit / tVideoAuto / tCleanKit dùng (`KitDecode`, `KitIsLong` / `KitIsShort`, `KitSuiteLoad: string`,
  `KitAppliesText(Suite, AppName)`) – sửa phần nào cũng giữ cả hai, chép **y nguyên** sang 3 app kia (4 bản phải giống hệt từng byte).
- **Menu chuột phải Explorer "t F o l d e r A u d i t ▸"** (quy tắc chung tKit – skill tkit-link mục 7c, `KitMenuTitle` trong
  `tkit_link.pas`: tên app viết cách chữ) – `tfa_xmenu` (HKCU tĩnh: thư mục / ổ / nền thư mục `%V` / file `*`; `XMenuItems` 14 lệnh, tắt
  từng lệnh `xmenu.off`; `XMenuRefresh` khi mở app chuyển mục cũ "Quét bằng tFolderAudit" ≤ 1.0.22 & đổi đường dẫn exe; CLI
  `--explorer-menu on|off`) + `tfa_xtools` (`--copy-path`, `--copy-unc` – `UncPathOf`: ổ ánh xạ / chia sẻ cục bộ, `--hash` SHA-256 so mã,
  `--attrs` thuộc tính & ngày giờ – chỉ đổi mục người dùng sửa, `--remove-empty`; chạy từ tfa.lpr `RunShellTool` trước cửa sổ chính).
  `--page openfiles|permfix|copy` mở thẳng không quét.
- **Một cửa sổ** – `tfa_single` (Windows: mutex `Local\tFolderAudit.ui.<adm|usr>.lock`, vùng nhớ chung `.hwnd`, `WM_COPYDATA` qua
  cửa sổ con-thay-WndProc; tfa.lpr `SingleForward` trước khi tạo cửa sổ; ngoại lệ `--new-window`, `--tray`, Shift, `xmenu.newwin`,
  TFA_DEMO). Cửa sổ nhận: `ExternalOpen` → `TFA_DIRECT_PAGES` mở thẳng (`RunDirectPage`), còn lại gom `FBatch` 0,7 giây → `OpenScanTarget`
  (trong cây đã quét → `RevealDir` + `OpenAutoPage`; đang quét → hỏi Dừng & quét / Cửa sổ mới / Huỷ, chờ bằng `FPendingPath`).
  Lệnh nhanh `tfa_xtools` (gồm `--terminal cmd|ps|wt [--admin]`) không qua đây. Menu "Mở dòng lệnh tại đây ▸" = mục 15term có menu con.
  Thứ tự hiện = thứ tự trong XMenuItems (khoá registry = số thứ tự + mã, `XRegName` – VD `04open`, `11term`); Key giữ cố định cho `xmenu.off`/`--off`. Đổi thứ tự/cấu trúc → tăng `MENU_REV` để máy đã cài tự ghi lại. Thứ tự đã chốt: xem/phân tích → ai đang mở → phân quyền → đường dẫn & dòng lệnh → thao tác ghi → bẫy mã độc.

