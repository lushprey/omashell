#!/bin/bash
#
# omashell installer
# ==================
# Installs the Omashell shell runtime (a fan-made, unmodified extraction of the
# Omarchy shell) on Arch Linux.
#
#   curl -fsSL https://raw.githubusercontent.com/lushprey/omashell/dev/install.sh | sudo bash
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
TREE_URL_DEFAULT="https://github.com/lushprey/omashell/archive/refs/heads/dev.tar.gz"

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
log "checking runtime dependencies"
DEPS=(hyprland jq socat inotify-tools util-linux systemd polkit bash coreutils sudo)

# quickshell and quickshell-git conflict. Keep the user's installed variant.
if pacman -Qq quickshell-git >/dev/null 2>&1; then
  log "quickshell-git is already installed; preserving it and skipping quickshell"
elif pacman -Qq quickshell >/dev/null 2>&1; then
  log "quickshell is already installed"
else
  DEPS+=(quickshell)
fi

if (( DRY_RUN )); then
  note "[dry-run] pacman -S --needed ${DEPS[*]}"
else
  # Do not use -Sy by itself: on Arch this can create an unsupported partial upgrade.
  if [[ -t 0 ]]; then
    pacman -S --needed "${DEPS[@]}" || fail "dependency installation failed; no files were installed"
  else
    pacman --noconfirm -S --needed "${DEPS[@]}" || fail "dependency installation failed; no files were installed"
  fi
fi

# --------------------------------------------------------------------------- locate or download the shell tree
if [[ -z $TREE_DIR ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)"
  if [[ -d $SCRIPT_DIR/bin && -d $SCRIPT_DIR/shell ]]; then
    TREE_DIR="$SCRIPT_DIR"
  fi
fi

# A curl | sudo bash invocation has no useful script directory. Download the
# matching repository archive instead of assuming the tree is beside install.sh.
if [[ -z $TREE_DIR && ! $DRY_RUN ]]; then
  log "downloading Omashell source tree from $TREE_URL"
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "${tmp:-}"' EXIT
  command -v curl >/dev/null 2>&1 || fail "curl is required to download the Omashell tree"
  command -v tar >/dev/null 2>&1 || fail "tar is required to extract the Omashell tree"
  curl -fL --retry 3 "$TREE_URL" -o "$tmp/tree.tar.gz" ||
    fail "could not download the Omashell source archive"
  tar -xzf "$tmp/tree.tar.gz" -C "$tmp" ||
    fail "could not extract the Omashell source archive"

  # GitHub archives contain a versioned top-level directory.
  for candidate in "$tmp"/*; do
    if [[ -d $candidate/bin && -d $candidate/shell ]]; then
      TREE_DIR="$candidate"
      break
    fi
  done
fi

if [[ -z $TREE_DIR ]]; then
  if (( DRY_RUN )); then
    note "[dry-run] would download source tree from $TREE_URL"
  else
    fail "no valid Omashell tree found; pass --tree DIR or --url ARCHIVE_URL"
  fi
fi

if [[ -n $TREE_DIR && ( ! -d $TREE_DIR/bin || ! -d $TREE_DIR/shell ) ]]; then
  fail "invalid Omashell tree at '$TREE_DIR' (expected bin/ and shell/)"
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
