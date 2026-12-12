#!/bin/sh
# tFolderAudit – cài cho người dùng hiện tại (không cần sudo): chép vào ~/.local/opt/tfolderaudit, thêm biểu tượng vào menu
# ứng dụng và lệnh tfolderaudit / tfolderaudit-cli vào ~/.local/bin. Gỡ: ./install.sh --remove
# Per-user install (no sudo): menu entry + commands in ~/.local/bin. Uninstall: ./install.sh --remove
set -e
SRC=$(dirname "$(readlink -f "$0")")
DEST="$HOME/.local/opt/tfolderaudit"
APPS="$HOME/.local/share/applications"
ICONS="$HOME/.local/share/icons/hicolor/256x256/apps"
BIN="$HOME/.local/bin"
if [ "$1" = "--remove" ]; then
  rm -rf "$DEST" "$APPS/tfolderaudit.desktop" "$ICONS/tfolderaudit.png" "$BIN/tfolderaudit" "$BIN/tfolderaudit-cli"
  echo "Đã gỡ tFolderAudit / removed."
  exit 0
fi
mkdir -p "$DEST" "$APPS" "$ICONS" "$BIN"
cp -f "$SRC"/tFolderAudit "$SRC"/tfolderaudit-cli "$SRC"/tFolderAudit.sh "$DEST"/
cp -f "$SRC"/*.md "$SRC"/*.txt "$DEST"/ 2>/dev/null || true
chmod +x "$DEST"/tFolderAudit "$DEST"/tfolderaudit-cli "$DEST"/tFolderAudit.sh
cp -f "$SRC"/tfolderaudit.png "$ICONS"/tfolderaudit.png
sed -e "s#^Exec=.*#Exec=$DEST/tFolderAudit.sh %F#" -e "s#^Icon=.*#Icon=tfolderaudit#" "$SRC"/tfolderaudit.desktop > "$APPS"/tfolderaudit.desktop
ln -sf "$DEST"/tFolderAudit.sh "$BIN"/tfolderaudit
ln -sf "$DEST"/tfolderaudit-cli "$BIN"/tfolderaudit-cli
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" 2>/dev/null || true
echo "Đã cài tFolderAudit vào $DEST – mở từ menu ứng dụng (tìm \"tFolderAudit\") hoặc lệnh: tfolderaudit"
echo "Installed to $DEST – open it from the app menu or run: tfolderaudit"
# kiểm tra GTK2 ngay (thiếu thì hỏi cài)
if ldd "$DEST/tFolderAudit" 2>/dev/null | grep -q "not found"; then
  "$DEST"/tFolderAudit.sh --help >/dev/null 2>&1 </dev/tty || true
fi
