#!/bin/sh
# Đóng gói tFolderAudit cho Synology Package Center (DSM 7) – gói .spk (chạy trực tiếp trên NAS, không cần Docker).
#   sh scripts/spk/build.sh [đường dẫn tfacli đã build cho Linux x86_64]  →  pkg/tFolderAudit-x86_64-<phiên bản>.spk
# Cài: Package Center › Manual Install › chọn file .spk (gói chưa ký – DSM hỏi xác nhận "nhà phát hành không xác định").
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
BIN=${1:-$ROOT/bin/tfacli}
VER=$(sed -n "s/^ *AppVersion *= *'\([^']*\)'.*/\1/p" "$ROOT/src/tfa_brand.pas")
ARCH=x86_64
OUT=$ROOT/pkg
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
[ -x "$BIN" ] || { echo "Không thấy $BIN – build trước: fpc -dTFA_CONSOLE -Fusrc -FUlib/cli -FEbin tfacli.lpr"; exit 1; }

mkdir -p "$W/pkgroot/bin" "$W/spk/scripts" "$W/spk/conf" "$OUT"
cp "$BIN" "$W/pkgroot/bin/tfolderaudit"
strip "$W/pkgroot/bin/tfolderaudit" 2>/dev/null || true
cp "$ROOT/README.md" "$W/pkgroot/"
cp "$ROOT/docs/gd6-nas.md" "$W/pkgroot/"
tar -C "$W/pkgroot" -czf "$W/spk/package.tgz" .

cat > "$W/spk/INFO" <<INFO
package="tFolderAudit"
version="$VER-0001"
os_min_ver="7.0-40000"
arch="x86_64"
displayname="tFolderAudit"
description="Kiểm kê dung lượng, nhóm dữ liệu, file trùng lặp và bảo mật thư mục chia sẻ theo lịch – xem báo cáo qua web. Chỉ đọc dữ liệu."
description_enu="Scheduled storage inventory, data groups, duplicate files and security checks for shared folders – reports in the browser. Read-only on data."
maintainer="tinsoftware"
maintainer_url="https://tinsoftware.net"
distributor="tinsoftware"
distributor_url="https://tinsoftware.net"
support_url="https://github.com/tinsoftware/tFolderAudit"
beta="yes"
startable="yes"
thirdparty="yes"
adminprotocol="http"
adminport="8090"
adminurl="/"
dsmuidir=""
checkport="yes"
INFO

# DSM 7: gói chạy bằng tài khoản riêng (không phải root) – quản trị cấp quyền ĐỌC thư mục chia sẻ cho tài khoản này
cat > "$W/spk/conf/privilege" <<'PRIV'
{ "defaults": { "run-as": "package" } }
PRIV
cat > "$W/spk/conf/resource" <<'RES'
{ "port-config": { "protocol-file": "tFolderAudit.sc" } }
RES
cat > "$W/pkgroot.sc" <<'SC'
[tFolderAudit]
title="tFolderAudit"
desc="tFolderAudit web"
port_forward="yes"
dst.ports="8090/tcp"
SC
# protocol-file nằm trong package.tgz
mkdir -p "$W/pkg2" && tar -C "$W/pkg2" -xzf "$W/spk/package.tgz" && cp "$W/pkgroot.sc" "$W/pkg2/tFolderAudit.sc" \
  && tar -C "$W/pkg2" -czf "$W/spk/package.tgz" .

cat > "$W/spk/scripts/start-stop-status" <<'SSS'
#!/bin/sh
# SYNOPKG_PKGDEST = thư mục chương trình · SYNOPKG_PKGVAR = dữ liệu của gói (cấu hình, báo cáo, nhật ký)
VAR=${SYNOPKG_PKGVAR:-/var/packages/tFolderAudit/var}
PID=$VAR/tfolderaudit.pid
LOG=$VAR/tfolderaudit.log
DATA=""
for v in /volume[0-9]*; do [ -d "$v" ] && DATA="$DATA${DATA:+;}$v"; done
case "$1" in
  start)
    mkdir -p "$VAR/reports"
    TFA_CONFIG="$VAR" TFA_REPORTS="$VAR/reports" TFA_DATA="$DATA" TFA_PORT=8090 \
      nohup "$SYNOPKG_PKGDEST/bin/tfolderaudit" --serve >> "$LOG" 2>&1 &
    echo $! > "$PID"
    exit 0 ;;
  stop)
    [ -f "$PID" ] && kill "$(cat "$PID")" 2>/dev/null
    rm -f "$PID"
    exit 0 ;;
  status)
    [ -f "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null && exit 0
    exit 3 ;;
  log)
    echo "$LOG"
    exit 0 ;;
esac
exit 0
SSS
for s in preinst postinst preuninst postuninst preupgrade postupgrade; do printf '#!/bin/sh\nexit 0\n' > "$W/spk/scripts/$s"; done
chmod 755 "$W/spk/scripts/"*

# biểu tượng 64 / 256 px (dựng sẵn từ assets/brand/tfa-logo.svg)
cp "$ROOT/assets/brand/spk-icon-64.png" "$W/spk/PACKAGE_ICON.PNG"
cp "$ROOT/assets/brand/spk-icon-256.png" "$W/spk/PACKAGE_ICON_256.PNG"

F="$OUT/tFolderAudit-$ARCH-$VER.spk"
tar -C "$W/spk" -cf "$F" INFO package.tgz scripts conf PACKAGE_ICON.PNG PACKAGE_ICON_256.PNG
echo "→ $F"
