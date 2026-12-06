#!/bin/bash
#
# omashell installer
# ==================
# Installs the Omashell shell runtime (a fan-made, unmodified extraction of the
# Omarchy shell) on Arch Linux.

if [ -z "${BASH_VERSION:-}" ]; then
  exec bash -s -- "$@"
fi

set -euo pipefail

OMARCHY_PATH="/usr/share/omarshell"
BIN_DIR="/usr/bin"
ETC_CONF="/etc/omarshell.conf"
PROFILE_D="/etc/profile.d/omarshell.sh"
ENV_D="/etc/environment.d/omarshell.conf"
MANIFEST_DIR="/var/lib/omarshell"
MANIFEST="$MANIFEST_DIR/install-manifest"
UNINSTALL_CMD="/usr/bin/omarshell-uninstall"
TREE_URL_DEFAULT="https://github.com/lushprey/omashell/archive/refs/heads/master.tar.gz"

DRY_RUN=0
YES=0
TREE_DIR=""
TREE_URL="${OMASHELL_TREE_URL:-$TREE_URL_DEFAULT}"
TMP_DIR=""

log()   { printf '[omashell] %s\n' "$*"; }
err()   { printf '[omashell] error: %s\n' "$*" >&2; }
fail()  { err "$*"; exit 1; }
note()  { printf '     %s\n' "$*"; }
warn()  { printf '[omashell] warning: %s\n' "$*"; }

cleanup() {
  [[ -n $TMP_DIR && -d $TMP_DIR ]] && rm -rf -- "$TMP_DIR"
}
trap cleanup EXIT

while (( $# > 0 )); do
  case "$1" in
    --tree)
      [[ $# -ge 2 ]] || fail "--tree requires a directory"
      TREE_DIR="$2"
      shift 2
      ;;
    --url)
      [[ $# -ge 2 ]] || fail "--url requires a URL"
      TREE_URL="$2"
      shift 2
      ;;
    --yes) YES=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help)
      cat <<EOF
Usage: $0 [--tree DIR] [--url URL] [--yes] [--dry-run]

  --tree DIR   install from a local omashell tree
  --url URL    download the shell tree tarball from URL
  --yes        skip confirmation prompts
  --dry-run    show what would be done without changing anything
EOF
      exit 0
      ;;
    *) fail "unknown argument: $1" ;;
  esac
done

if [[ $EUID -ne 0 ]]; then
  if (( DRY_RUN)); then
    log "warning: not running as root; dry-run only"
  else
    fail "this installer must run as root (try: curl -fsSL <url> | sudo bash -s)"
  fi
fi

run() {
  if (( DRY_RUN)); then
    note "[dry-run] $*"
  else
    "$@"
  fi
}

write_file() {
  local dest="$1" mode="$2"
  if (( DRY_RUN)); then
    note "[dry-run] write $dest (mode $mode)"
    return 0
  fi
  mkdir -p "$(dirname -- "$dest")"
  cat > "$dest"
  chmod "$mode" -- "$dest"
}

cat <<EOF

======================================================================
                         Omashell installer

Omashell is a fan-made, unofficial extraction of the Omarchy shell.
It is NOT affiliated with or endorsed by the Omarchy project.

This installer will, on this Arch Linux system:

  * install runtime dependencies with pacman
  * copy the Omarchy shell tree to $OMARCHY_PATH
  * install shell commands into $BIN_DIR
  * configure OMARCHY_PATH=$OMARCHY_PATH
  * write $ETC_CONF, $PROFILE_D and $ENV_D
======================================================================

EOF

if (( !YES && !DRY_RUN)); then
  if [[ -t 0 ]]; then
    read -rp "Continue with installation? [y/N] " ans
    [[ ${ans,,} == "y" || ${ans,,} == "yes" ]] || fail "installation cancelled"
  else
    log "stdin is not a terminal; proceeding non-interactively"
  fi
fi

if ! command -v pacman >/dev/null 2>&1; then
  fail "omashell currently supports Arch Linux (pacman is required)"
fi

for tool in curl tar find; do
  command -v "$tool" >/dev/null 2>&1 || fail "required command not found: $tool"
done

if [[ -r /etc/os-release ]]; then
  # shellcheck disable=1091
  . /etc/os-release
  if [[ ${ID:-} != "arch" && ${ID_LIKE:-} != *arch* ]]; then
    log "warning: /etc/os-release ID is '${ID:-}'; Omashell targets Arch Linux"
  fi
fi

log "checking runtime dependencies"
DEPS=(quickshell hyprland jq socat inotify-tools util-linux systemd polkit bash coreutils sudo)

if (( DRY_RUN)); then
  for dep in "${DEPS[@]}"; do
    note "[dry-run] pacman -S --needed --noconfirm $dep"
  done
else
  for dep in "${DEPS[@]}"; do
    log "checking dependency: $dep"

    set +e
    pacman_output=$(pacman -S --needed --noconfirm "$dep" 2>&1)
    pacman_status=$?
    set -e

    if (( pacman_status == 0)); then
      continue
    fi

    printf '%s\n' "$pacman_output"
    if printf '%s\n' "$pacman_output" | grep -Eiq 'conflict|conflicting packages|are in conflict|conflicts with'; then
      warn "Skipping '$dep' because pacman reported a package conflict."
    else
      fail "could not install dependency '$dep' (see pacman output above)"
    fi
  done
fi

if [[ -n $TREE_DIR && ! -d $TREE_DIR ]]; then
  fail "--tree directory does not exist: $TREE_DIR"
fi

if [[ -z $TREE_DIR ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)"
  if [[ -d $SCRIPT_DIR/bin && -d $SCRIPT_DIR/shell ]]; then
    TREE_DIR="$SCRIPT_DIR"
  fi
fi

if [[ -z $TREE_DIR ]]; then
  [[ -n $TREE_URL ]] || fail "no omashell tree URL configured"
  if (( DRY_RUN)); then
    note "[dry-run] would download $TREE_URL"
  else
    log "no local tree found; downloading from $TREE_URL"
    TMP_DIR="$(mktemp -d)"
    curl -fsSL "$TREE_URL" -o "$TMP_DIR/tree.tar.gz"
    tar -xzf "$TMP_DIR/tree.tar.gz" -C "$TMP_DIR"

    if [[ -d $TMP_DIR/bin && -d $TMP_DIR/shell ]]; then
      TREE_DIR="$TMP_DIR"
    else
      while IFS= read -r -d '' candidate; do
        if [[ -d $candidate/bin && -d $candidate/shell ]]; then
          TREE_DIR="$candidate"
          break
        fi
      done < <(find "$TMP_DIR" -mindepth 1 -maxdepth 2 -type d -print0)
      [[ -n $TREE_DIR ]] || fail "downloaded tree does not contain bin/ and shell/"
    fi
  fi
fi

if [[ -z $TREE_DIR ]]; then
  if (( DRY_RUN)); then
    note "[dry-run] would use an auto-detected shell tree"
  else
    fail "no omashell tree found (pass --tree DIR or set OMASHELL_TREE_URL)"
  fi
else
  [[ -d $TREE_DIR/bin && -d $TREE_DIR/shell ]] || fail "shell tree is missing bin/ or shell/: $TREE_DIR"
  log "using shell tree: $TREE_DIR"
fi

if (( !DRY_RUN)); then
  if [[ ! -f $TREE_DIR/uninstall.sh ]]; then
    fail "shell tree is missing uninstall.sh: $TREE_DIR"
  fi
fi

log "deploying shell tree to $OMARCHY_PATH"
run rm -rf -- "$OMARCHY_PATH.new"
run mkdir -p -- "$OMARCHY_PATH.new"
for part in bin default shell config icons themes; do
  [[ -d $TREE_DIR/$part ]] || continue
  run cp -a -- "$TREE_DIR/$part" "$OMARCHY_PATH.new/"
done
[[ -f $TREE_DIR/uninstall.sh ]] && run cp -a -- "$TREE_DIR/uninstall.sh" "$OMARCHY_PATH.new/uninstall.sh"

run rm -rf -- "$OMARCHY_PATH"
run mv -- "$OMARCHY_PATH.new" "$OMARCHY_PATH"

log "installing shell commands into $BIN_DIR"
run mkdir -p -- "$BIN_DIR"
installed_commands=()
if (( DRY_RUN)); then
  for cmd in "$OMARCHY_PATH/bin/omarchy-"*; do
    [[ -f $cmd && -x $cmd ]] || continue
    name="${cmd##*/}"
    note "[dry-run] install $cmd to $BIN_DIR/$name"
  done
else
  for cmd in "$OMARCHY_PATH/bin/omarchy-"*; do
    [[ -f $cmd && -x $cmd ]] || continue
    name="${cmd##*/}"
    cp -a -- "$cmd" "$BIN_DIR/$name"
    chmod 755 -- "$BIN_DIR/$name"
    installed_commands+=("$BIN_DIR/$name")
  done
fi

run cp -a -- "$OMARCHY_PATH/uninstall.sh" "$UNINSTALL_CMD"
run chmod 755 -- "$UNINSTALL_CMD"

log "writing environment configuration"
write_file "$ETC_CONF" 644 <<EOF
# Omashell environment (sourced by /etc/profile.d/omarshell.sh)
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

if (( DRY_RUN)); then
  note "[dry-run] write manifest $MANIFEST"
else
  mkdir -p -- "$MANIFEST_DIR"
  : > "$MANIFEST"
  find "$OMARCHY_PATH" \( -type f -o -type l \) -print 2>/dev/null | sort >> "$MANIFEST"
  for c in "${installed_commands[@]:-}"; do printf '%s\n' "$c" >> "$MANIFEST"; done
  [[ -e $UNINSTALL_CMD ]] && printf '%s\n' "$UNINSTALL_CMD" >> "$MANIFEST"
  printf '%s\n' "$ETC_CONF" "$PROFILE_D" "$ENV_D" >> "$MANIFEST"
fi

if command -v systemctl >/dev/null 2>&1 && systemctl --user --no-pager status >/dev/null 2>&1; then
  run systemctl --user set-environment OMARCHY_PATH="$OMARCHY_PATH" || true
  log "set OMARCHY_PATH in the current systemd user session"
fi

cat <<EOF

======================================================================
                         Installation complete

Omashell tree      : $OMARCHY_PATH
Shell commands     : $BIN_DIR (omarchy-*)
OMARCHY_PATH       : $OMARCHY_PATH
Uninstaller        : $UNINSTALL_CMD
======================================================================

EOF
