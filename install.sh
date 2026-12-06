#!/bin/bash
#
# omashell installer
# ==================
# Installs the Omashell shell runtime (a fan-made, unmodified extraction of the
# Omarchy shell) on Arch Linux.
#
#   curl -fsSL https://raw.githubusercontent.com/lushprey/omashell/main/install.sh | sh
#
# Fan-made project: not affiliated with or endorsed by the Omarchy project.
# Upstream Omarchy is bundled unmodified under its MIT license; see NOTICE.

set -euo pipefail

# --------------------------------------------------------------------------- install locations
OMARCHY_PATH="/usr/share/omarshell"
BIN_DIR="/usr/bin"
ETC_CONF="/etc/omarshell.conf"
PROFILE_D="/etc/profile.d/omarshell.sh"
ENV_D="/etc/environment.d/omarshell.conf"
MANIFEST_DIR="/var/lib/omarshell"
MANIFEST="$MANIFEST_DIR/install-manifest"
UNINSTALL_CMD="/usr/bin/omarshell-uninstall"
TREE_URL_DEFAULT="https://github.com/lushprey/omashell.git"

DRY_RUN=0
YES=0
TREE_DIR=""
TREE_URL="${OMASHELL_TREE_URL:-$TREE_URL_DEFAULT}"

log()   { printf '[omashell] %s\n' "$*"; }
err()   { printf '[omashell] error: %s\n' "$*" >&2; }
fail()  { err "$*"; exit 1; }
note()  { printf '     %s\n' "$*"; }
warn()  { printf '[omashell] warning: %s\n' "$*"; }

# --------------------------------------------------------------------------- parse args
while (( $# > 0 )); do
  case "$1" in
    --tree) TREE_DIR="${2:-}"; shift 2 ;;
    --url)  TREE_URL="${2:-}"; shift 2 ;;
    --yes)  YES=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help)
      cat <<EOF
Usage: $0 [--tree DIR] [--url URL] [--yes] [--dry-run]

  --tree DIR   install from a local omashell tree (default: auto-detect a
               tree next to this script)
  --url URL    download the shell tree tarball from URL instead
  --yes        skip confirmation prompts
  --dry-run    show what would be done without changing anything
EOF
      exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

if [[ $EUID -ne 0 ]]; then
  if (( DRY_RUN )); then
    log "warning: not running as root; dry-run only (a real install needs root)"
  else
    fail "this installer must run as root (try: curl -fsSL <url> | sudo sh)"
  fi
fi

run() {
  if (( DRY_RUN )); then note "[dry-run] $*"; else "$@"; fi
}

# write_file <dest> <mode>  — writes stdin to dest (honors DRY_RUN)
write_file() {
  local dest="$1" mode="$2"
  if (( DRY_RUN )); then
    note "[dry-run] write $dest (mode $mode)"
    return 0
  fi
  mkdir -p "$(dirname -- "$dest")"
  cat > "$dest"
  chmod "$mode" -- "$dest"
}

# --------------------------------------------------------------------------- disclosure
cat <<EOF

======================================================================
                         Omashell installer

Omashell is a fan-made, unofficial extraction of the Omarchy shell.
It is NOT affiliated with or endorsed by the Omarchy project.

This installer will, on this Arch Linux system:

  * install runtime dependencies with pacman
  * copy the Omarchy shell tree to $OMARCHY_PATH
  * install shell commands into $BIN_DIR
  * configure OMARCHY_PATH=$OMARCHY_PATH so the commands find the shell
  * write $ETC_CONF, $PROFILE_D and $ENV_D

It does NOT touch your ~/.config files, and it can be removed cleanly
with the included uninstaller (omarshell-uninstall).

Upstream Omarchy (MIT) is bundled unmodified; see NOTICE.
======================================================================

EOF

# Confirmation: skip when --yes is given, or when stdin is not a TTY
# (e.g. piped via curl | sh — the user explicitly chose to run it).
if (( !YES && !DRY_RUN )); then
  if [[ -t 0 ]]; then
    read -rp "Continue with installation? [y/N] " ans
    [[ ${ans,,} == "y" || ${ans,,} == "yes" ]] || fail "installation cancelled"
  else
    log "stdin is not a terminal; proceeding non-interactively"
  fi
fi

# --------------------------------------------------------------------------- distro check
if ! command -v pacman >/dev/null 2>&1; then
  fail "omashell currently supports Arch Linux (pacman is required)"
fi
if [[ -r /etc/os-release ]]; then
  # shellcheck disable=1091
  . /etc/os-release
  if [[ ${ID:-} != "arch" && ${ID_LIKE:-} != *arch* ]]; then
    log "warning: /etc/os-release ID is '${ID:-}'; Omashell targets Arch Linux"
  fi
fi

# --------------------------------------------------------------------------- dependencies
log "installing runtime dependencies"
DEPS=(quickshell hyprland jq socat inotify-tools util-linux systemd polkit bash coreutils sudo)

if (( DRY_RUN )); then
  note "[dry-run] pacman -Sy --needed ${DEPS[*]}"
elif [[ -t 0 ]]; then
  # Interactive terminal: let pacman prompt so the user can resolve a conflict.
  # Capture the result and keep going on failure instead of hard-exiting —
  # a package conflict should skip the offending dependency, not abort the install.
  set +e
  pacman_output=$(pacman -Sy --needed "${DEPS[@]}" 2>&1)
  pacman_status=$?
  set -e

  if (( pacman_status != 0 )); then
    printf '%s\n' "$pacman_output"
    if printf '%s\n' "$pacman_output" | grep -q "are in conflict"; then
      warn "Package conflict detected (e.g. quickshell vs quickshell-git)."
      warn "Skipping the conflicting dependency and continuing — the shell may"
      warn "still work if the conflicting package is already installed."
      warn "Resolve the conflict manually and re-run the installer if needed."
    else
      warn "Dependency installation reported an error (see output above)."
      warn "Continuing anyway — some omashell features may be unavailable."
    fi
  fi
else
  # Non-interactive (piped via curl | sh): pacman cannot prompt about conflicts.
  # --noconfirm so it never blocks waiting for input on a non-TTY.
  set +e
  pacman_output=$(pacman -Sy --needed --noconfirm "${DEPS[@]}" 2>&1)
  pacman_status=$?
  set -e

  if (( pacman_status != 0 )); then
    printf '%s\n' "$pacman_output"
    if printf '%s\n' "$pacman_output" | grep -q "are in conflict"; then
      warn "Package conflict detected (e.g. quickshell vs quickshell-git)."
      warn "Skipping the conflicting dependency and continuing — the shell may"
      warn "still work if the conflicting package is already installed."
      warn "Resolve the conflict manually and re-run the installer if needed."
    else
      warn "Dependency installation reported an error (see output above)."
      warn "Continuing anyway — some omashell features may be unavailable."
    fi
  fi
fi

# --------------------------------------------------------------------------- locate the shell tree
if [[ -z $TREE_DIR ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)"
  if [[ -d $SCRIPT_DIR/bin && -d $SCRIPT_DIR/shell ]]; then
    TREE_DIR="$SCRIPT_DIR"
  fi
fi
if [[ -z $TREE_DIR && -n $TREE_URL && $TREE_URL != "$TREE_URL_DEFAULT" && ! $DRY_RUN ]]; then
  log "no local tree found; downloading from $TREE_URL"
  tmp="$(mktemp -d)"
  run curl -fsSL "$TREE_URL" -o "$tmp/tree.tar.gz"
  run tar -xzf "$tmp/tree.tar.gz" -C "$tmp"
  if [[ -d $tmp/bin && -d $tmp/shell ]]; then
    TREE_DIR="$tmp"
  elif [[ -d $tmp/omashell/bin && -d $tmp/omashell/shell ]]; then
    TREE_DIR="$tmp/omashell"
  else
    fail "downloaded tree does not contain bin/ and shell/"
  fi
fi
if [[ -z $TREE_DIR ]]; then
  if (( DRY_RUN )); then
    note "[dry-run] would use shell tree: ${TREE_DIR:-<auto-detect or --tree>}"
  else
    fail "no omashell tree found (pass --tree DIR or set OMASHELL_TREE_URL)"
  fi
fi
log "using shell tree: $TREE_DIR"

# --------------------------------------------------------------------------- deploy the tree
log "deploying shell tree to $OMARCHY_PATH"
run rm -rf "$OMARCHY_PATH"
run mkdir -p "$OMARCHY_PATH"
for part in bin default shell config icons themes; do
  [[ -d $TREE_DIR/$part ]] || continue
  run cp -a "$TREE_DIR/$part" "$OMARCHY_PATH/"
done
# keep the uninstaller inside the tree so a remote (curl) install still has it
[[ -f $TREE_DIR/uninstall.sh ]] && run cp -a "$TREE_DIR/uninstall.sh" "$OMARCHY_PATH/uninstall.sh"

# --------------------------------------------------------------------------- install shell commands
log "installing shell commands into $BIN_DIR"
run mkdir -p "$BIN_DIR"
installed_commands=()
for cmd in "$OMARCHY_PATH"/bin/omarchy-*; do
  [[ -f $cmd && -x $cmd ]] || continue
  name="${cmd##*/}"
  run cp -a "$cmd" "$BIN_DIR/$name"
  run chmod 755 "$BIN_DIR/$name"
  installed_commands+=("$BIN_DIR/$name")
done

# convenience uninstall command
run cp -a "$OMARCHY_PATH/uninstall.sh" "$UNINSTALL_CMD"
run chmod 755 "$UNINSTALL_CMD"

# --------------------------------------------------------------------------- environment configuration
log "writing environment configuration"
write_file "$ETC_CONF" 644 <<EOF
# Omashell environment (sourced by /etc/profile.d/omarshell.sh)
# The shell commands expect OMARCHY_PATH to point at the Omashell tree.
OMARCHY_PATH="$OMARCHY_PATH"
EOF

write_file "$PROFILE_D" 644 <<'EOF'
# Omashell: OMARCHY_PATH + PATH for login and interactive shells
[ -r /etc/omarshell.conf ] && . /etc/omarshell.conf
export OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarshell}"
case ":$PATH:" in
  *":${OMARCHY_PATH}/bin:"*) ;;
  *) PATH="${OMARCHY_PATH}/bin${PATH:+:$PATH}" ;;
esac
export PATH
EOF

write_file "$ENV_D" 644 <<EOF
OMARCHY_PATH=$OMARCHY_PATH
EOF

# --------------------------------------------------------------------------- install manifest (for clean uninstall)
if (( DRY_RUN )); then
  note "[dry-run] write manifest $MANIFEST"
else
  run mkdir -p "$MANIFEST_DIR"
  : > "$MANIFEST"
  find "$OMARCHY_PATH" -type f -o -type l 2>/dev/null | sort >> "$MANIFEST" || true
  for c in "${installed_commands[@]:-}"; do printf '%s\n' "$c" >> "$MANIFEST"; done
  [[ -e $UNINSTALL_CMD ]] && printf '%s\n' "$UNINSTALL_CMD" >> "$MANIFEST"
  printf '%s\n' "$ETC_CONF" "$PROFILE_D" "$ENV_D" >> "$MANIFEST"
fi

# --------------------------------------------------------------------------- expose to current session
if command -v systemctl >/dev/null 2>&1 && systemctl --user --no-pager status >/dev/null 2>&1; then
  run systemctl --user set-environment OMARCHY_PATH="$OMARCHY_PATH" || true
  log "set OMARCHY_PATH in the current systemd user session"
fi

# --------------------------------------------------------------------------- done
cat <<EOF

======================================================================
                         Installation complete

Omashell tree      : $OMARCHY_PATH
Shell commands     : $BIN_DIR (omarchy-*)
OMARCHY_PATH       : $OMARCHY_PATH
Uninstaller        : $UNINSTALL_CMD

Open a new login shell (or run:  source /etc/profile.d/omarshell.sh)
then test that the shell answers:

  omarchy-shell shell ping

To start the shell inside Hyprland:

  omarchy-launch-shell

To remove Omashell completely:

  omarshell-uninstall

Upstream Omarchy (MIT) is bundled unmodified; see NOTICE.
Omashell is fan-made and not endorsed by Omarchy.
======================================================================

EOF
