#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
msg()  { echo -e "${BLUE}::${NC} $*"; }
ok()   { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${YELLOW}!${NC} $*"; }
die()  { echo -e "${RED}✗${NC} $*" >&2; exit 1; }

LY_DIR="/etc/ly"
RESTORE_GETTY=0
TTY_NUM=1

usage() {
  cat <<EOF
Usage: ./uninstall.sh [--restore-getty] [--tty N]

Removes ly-rain files from /etc/ly and restores the latest backups if present.

Options:
  --restore-getty  Unmask/enable getty@ttyN and disable ly@ttyN
  --tty N          TTY used with --restore-getty (default: 1)
  -h, --help       Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --restore-getty) RESTORE_GETTY=1; shift ;;
    --tty)           TTY_NUM="${2:?--tty needs a number}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown argument: $1" ;;
  esac
done

[[ $EUID -eq 0 ]] || exec sudo -E bash "$0" "$@"

restore_latest() {
  local name="$1" latest
  latest=$(ls -1t "$LY_DIR/$name".bak-* 2>/dev/null | head -n1 || true)
  if [[ -n "$latest" ]]; then
    cp -a "$latest" "$LY_DIR/$name"
    ok "Restored $name from $(basename "$latest")"
  else
    rm -f "$LY_DIR/$name"
    ok "Removed $LY_DIR/$name (no backup found)"
  fi
}

for f in config.ini startup.sh rain.dur generate-rain.py; do
  [[ -e "$LY_DIR/$f" || -n "$(ls -1 "$LY_DIR/$f".bak-* 2>/dev/null | head -n1 || true)" ]] || continue
  restore_latest "$f"
done

if [[ "$RESTORE_GETTY" -eq 1 ]]; then
  msg "Restoring getty@tty${TTY_NUM}..."
  systemctl disable "ly@tty${TTY_NUM}.service" 2>/dev/null || true
  systemctl unmask "getty@tty${TTY_NUM}.service" 2>/dev/null || true
  systemctl enable "getty@tty${TTY_NUM}.service" 2>/dev/null || true
  ok "getty@tty${TTY_NUM} restored (ly@tty${TTY_NUM} disabled)"
else
  msg "Service setup not changed (use --restore-getty to restore getty@tty${TTY_NUM})"
fi

ok "ly-rain uninstalled."
