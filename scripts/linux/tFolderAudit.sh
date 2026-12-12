#!/bin/sh
# tFolderAudit – khởi chạy giao diện trên Linux.
# Bản giao diện dùng GTK2 – Ubuntu 24.04+ và nhiều bản phân phối mới không cài sẵn. Kiểm tra trước khi chạy:
# thiếu thư viện thì hiện hộp thoại ghi lệnh cài (thay vì bấm chạy mà không thấy gì); mở trong Terminal thì hỏi cài luôn.
# tFolderAudit GUI needs GTK2 – this launcher checks it first and tells you how to install it.
D=$(dirname "$(readlink -f "$0")")
BIN="$D/tFolderAudit"
[ -x "$BIN" ] || BIN=/opt/tfolderaudit/tFolderAudit

miss=$(ldd "$BIN" 2>/dev/null | awk '/not found/ {print $1}' | tr '\n' ' ')
if [ -n "$miss" ]; then
  if command -v apt-get >/dev/null 2>&1; then
    pkg=libgtk2.0-0
    apt-cache show libgtk2.0-0t64 >/dev/null 2>&1 && pkg=libgtk2.0-0t64
    cmd="sudo apt install $pkg"
  elif command -v dnf >/dev/null 2>&1; then cmd="sudo dnf install gtk2"
  elif command -v pacman >/dev/null 2>&1; then cmd="sudo pacman -S gtk2"
  elif command -v zypper >/dev/null 2>&1; then cmd="sudo zypper install gtk2"
  else cmd="(cài gói GTK2 / install the GTK2 package)"; fi
  vi="tFolderAudit cần thư viện GTK2 (đang thiếu: $miss).

Mở Terminal và chạy:
    $cmd
rồi mở lại tFolderAudit."
  en="tFolderAudit needs the GTK2 library. Run the command above in a Terminal, then start tFolderAudit again."
  if [ -t 0 ]; then
    printf '%s\n\n%s\n\n' "$vi" "$en" >&2
    case "$cmd" in sudo*)
      printf 'Cài ngay / install now? [y/N] ' >&2
      read -r a
      case "$a" in y|Y|yes|co|c) $cmd && exec "$BIN" "$@" ;; esac ;;
    esac
  elif command -v zenity >/dev/null 2>&1; then
    zenity --error --title=tFolderAudit --no-wrap --text="$vi

$en" 2>/dev/null
  elif command -v kdialog >/dev/null 2>&1; then
    kdialog --title tFolderAudit --error "$vi

$en"
  elif command -v notify-send >/dev/null 2>&1; then
    notify-send -u critical tFolderAudit "$vi"
  fi
  exit 1
fi
exec "$BIN" "$@"
