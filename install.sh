#!/usr/bin/env bash
set -euo pipefail

# ly-rain — Catppuccin Mocha theme + animated rain for the Ly display manager.
# Installs to /etc/ly. Designed for Arch Linux; works anywhere Ly uses /etc/ly.

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
msg()  { echo -e "${BLUE}::${NC} $*"; }
ok()   { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${YELLOW}!${NC} $*"; }
die()  { echo -e "${RED}✗${NC} $*" >&2; exit 1; }

need() { command -v "$1" >/dev/null 2>&1; }

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LY_DIR="/etc/ly"
BACKUP_SUFFIX="$(date +%Y%m%d-%H%M%S)"
ENABLE=0
TTY_NUM=1

usage() {
  cat <<EOF
Usage: ./install.sh [--enable] [--tty N]

Installs the ly-rain Catppuccin Mocha theme and rain animation to /etc/ly.

Options:
  --enable    Enable ly@ttyN.service and disable/mask getty@ttyN.service
  --tty N     TTY to use with --enable (default: 1)
  -h, --help  Show this help

Without --enable, files are installed but your display manager/service setup
is not changed.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --enable) ENABLE=1; shift ;;
    --tty)    TTY_NUM="${2:?--tty needs a number}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown argument: $1 (use --help)" ;;
  esac
done

[[ $EUID -eq 0 ]] || exec sudo -E bash "$0" "$@"

echo -e "${BLUE}ly-rain${NC} — Catppuccin Mocha + rain animation for Ly"
echo

# ── deps ─────────────────────────────────────────────────────────────────────
if need pacman; then
  msg "Installing dependencies (ly, python)..."
  pacman -S --needed --noconfirm ly python >/dev/null
  ok "Dependencies installed"
else
  warn "pacman not found; skipping package install."
  need ly || warn "ly is not installed (install it with your package manager)."
  need python3 || warn "python3 is not installed (needed to generate rain.dur)."
fi

# ── backup ───────────────────────────────────────────────────────────────────
mkdir -p "$LY_DIR"
for f in config.ini startup.sh rain.dur generate-rain.py; do
  if [[ -e "$LY_DIR/$f" ]]; then
    cp -a "$LY_DIR/$f" "$LY_DIR/$f.bak-$BACKUP_SUFFIX"
    ok "Backed up $LY_DIR/$f -> $LY_DIR/$f.bak-$BACKUP_SUFFIX"
  fi
done

# ── install files ────────────────────────────────────────────────────────────
install -m 0644 "$SCRIPT_DIR/config.ini"       "$LY_DIR/config.ini"
install -m 0755 "$SCRIPT_DIR/startup.sh"       "$LY_DIR/startup.sh"
install -m 0755 "$SCRIPT_DIR/generate-rain.py" "$LY_DIR/generate-rain.py"
install -m 0644 "$SCRIPT_DIR/rain.dur"          "$LY_DIR/rain.dur"
ok "Installed theme files to $LY_DIR"

# ── generate rain for the actual console size ───────────────────────────────
pick_size() {
  local best_rows="" best_cols="" best_area=0 rows cols area size tty
  for tty in /dev/tty1 /dev/tty /dev/tty2 /dev/console; do
    [[ -c "$tty" ]] || continue
    size=$(stty size < "$tty" 2>/dev/null || true)
    [[ -n "$size" ]] || continue
    rows=${size%% *}; cols=${size##* }
    [[ "$rows" =~ ^[0-9]+$ && "$cols" =~ ^[0-9]+$ ]] || continue
    (( rows > 0 && cols > 0 )) || continue
    area=$((rows * cols))
    if (( area > best_area )); then
      best_rows=$rows; best_cols=$cols; best_area=$area
    fi
  done
  [[ -n "$best_rows" ]] && printf '%s %s\n' "$best_rows" "$best_cols"
}

if need python3; then
  size=$(pick_size || true)
  if [[ -n "$size" ]]; then
    rows=${size%% *}; cols=${size##* }
    if python3 "$LY_DIR/generate-rain.py" "$LY_DIR/rain.dur" "$cols" "$rows" >/dev/null; then
      ok "Generated rain.dur for ${cols}x${rows}"
    else
      warn "Rain generation failed; keeping bundled rain.dur"
    fi
  else
    warn "Could not detect console size; keeping bundled rain.dur (regenerates on Ly start)"
  fi
else
  warn "python3 not found; keeping bundled rain.dur"
fi

# ── optional service setup ────────────────────────────────────────────────────
if [[ "$ENABLE" -eq 1 ]]; then
  msg "Enabling ly@tty${TTY_NUM}.service..."
  systemctl enable "ly@tty${TTY_NUM}.service" || die "Could not enable ly@tty${TTY_NUM}.service"
  systemctl disable "getty@tty${TTY_NUM}.service" 2>/dev/null || true
  systemctl mask "getty@tty${TTY_NUM}.service" 2>/dev/null || true
  ok "Ly enabled on tty${TTY_NUM} (getty@tty${TTY_NUM} disabled/masked)"
  warn "Reboot or switch to tty${TTY_NUM} to see it. To undo: ./uninstall.sh --restore-getty --tty ${TTY_NUM}"
else
  msg "Service setup not changed (run with --enable to enable ly@tty${TTY_NUM})"
fi

echo
ok "ly-rain installed."
echo "  Config:  $LY_DIR/config.ini"
echo "  Startup: $LY_DIR/startup.sh"
echo "  Rain:    $LY_DIR/rain.dur"
echo "  Logs:    journalctl -t cozy-ly -b"
