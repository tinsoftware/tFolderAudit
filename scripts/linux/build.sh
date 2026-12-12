#!/bin/sh
# tFolderAudit – đóng gói bản Linux x86_64 từ bin/tFolderAudit (GTK2) + bin/tfacli:
#   <out>/tFolderAudit-linux-x86_64.tar.gz  – chạy tại chỗ (tFolderAudit.sh kiểm tra GTK2) hoặc ./install.sh (cài cho người dùng)
#   <out>/tfolderaudit_<ver>_amd64.deb       – sudo apt install ./tfolderaudit_<ver>_amd64.deb (apt tự cài GTK2)
# Dùng: sh scripts/linux/build.sh <phiên bản> <thư mục ra>
set -e
V=$1; OUT=$2
[ -n "$V" ] && [ -n "$OUT" ] || { echo "dùng: build.sh <phiên bản> <thư mục ra>"; exit 2; }
cd "$(dirname "$0")/../.."
L=scripts/linux
mkdir -p "$OUT"
OUT=$(readlink -f "$OUT")
T=$(mktemp -d)

# ---- .tar.gz ----
D=$T/tFolderAudit-linux-x86_64; mkdir -p "$D"
cp bin/tFolderAudit "$D"/tFolderAudit; cp bin/tfacli "$D"/tfolderaudit-cli; strip "$D"/tFolderAudit "$D"/tfolderaudit-cli || true
cp $L/tFolderAudit.sh $L/install.sh $L/tfolderaudit.desktop "$D"/
cp assets/brand/spk-icon-256.png "$D"/tfolderaudit.png
cp README.md docs/huong-dan-su-dung.md docs/user-guide.md docs/huong-dan-dong-lenh.md docs/cli-guide.md assets/fonts/OFL-*.txt "$D"/
cat > "$D"/CAI-DAT-INSTALL.txt <<TXT
tFolderAudit $V – Linux x86_64

Chạy ngay / Run:        ./tFolderAudit.sh   (hoặc chuột phải › Run as a Program)
Cài vào menu / Install: ./install.sh        (cho người dùng hiện tại, không cần sudo – gỡ: ./install.sh --remove)
Dòng lệnh / CLI:        ./tfolderaudit-cli --help

Giao diện cần thư viện GTK2 – Ubuntu 24.04+ chưa có sẵn / the GUI needs GTK2:
  Ubuntu / Debian:  sudo apt install libgtk2.0-0t64    (Ubuntu 22.04 trở về trước: libgtk2.0-0)
  Fedora:           sudo dnf install gtk2
  Arch:             sudo pacman -S gtk2
tFolderAudit.sh tự kiểm tra và báo nếu thiếu. Gói .deb (tfolderaudit_${V}_amd64.deb) tự cài GTK2: sudo apt install ./tfolderaudit_${V}_amd64.deb
TXT
chmod 755 "$D"/tFolderAudit "$D"/tfolderaudit-cli "$D"/tFolderAudit.sh "$D"/install.sh
tar -C "$T" -czf "$OUT"/tFolderAudit-linux-x86_64.tar.gz tFolderAudit-linux-x86_64

# ---- .deb ----
P=$T/deb
mkdir -p "$P"/DEBIAN "$P"/opt/tfolderaudit "$P"/usr/bin "$P"/usr/share/applications "$P"/usr/share/icons/hicolor/256x256/apps \
  "$P"/usr/share/doc/tfolderaudit
cp "$D"/tFolderAudit "$D"/tfolderaudit-cli "$D"/tFolderAudit.sh "$P"/opt/tfolderaudit/
cp $L/tfolderaudit.desktop "$P"/usr/share/applications/
cp "$D"/tfolderaudit.png "$P"/usr/share/icons/hicolor/256x256/apps/
cp "$D"/*.md "$D"/OFL-*.txt "$P"/usr/share/doc/tfolderaudit/
ln -s /opt/tfolderaudit/tFolderAudit.sh "$P"/usr/bin/tfolderaudit
ln -s /opt/tfolderaudit/tfolderaudit-cli "$P"/usr/bin/tfolderaudit-cli
SIZE=$(du -sk "$P"/opt "$P"/usr | awk '{s+=$1} END {print s}')
cat > "$P"/DEBIAN/control <<CTL
Package: tfolderaudit
Version: $V
Architecture: amd64
Maintainer: tinsoftware <https://tinsoftware.net>
Installed-Size: $SIZE
Depends: libgtk2.0-0t64 | libgtk2.0-0, libc6
Section: utils
Priority: optional
Homepage: https://tinsoftware.net/app/tfolderaudit
Description: Folder size & permission audit (tFolderAudit)
 Analyse folder sizes, find large / duplicate files, list files by type
 (detects renamed and disguised files), audit permissions and export
 HTML / PDF / CSV reports. GUI (GTK2) + tfolderaudit-cli command line.
CTL
cat > "$P"/DEBIAN/postinst <<'PI'
#!/bin/sh
set -e
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q /usr/share/applications || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
exit 0
PI
cp "$P"/DEBIAN/postinst "$P"/DEBIAN/postrm
chmod 755 "$P"/DEBIAN/postinst "$P"/DEBIAN/postrm "$P"/opt/tfolderaudit/*
find "$P" -type d -exec chmod 755 {} +
dpkg-deb --root-owner-group --build "$P" "$OUT"/tfolderaudit_${V}_amd64.deb >/dev/null
rm -rf "$T"
ls -la "$OUT"
