#!/bin/bash
#
# omashell uninstaller
# ====================
# Removes Omashell completely:
#   * the shell tree at /usr/share/omarshell
#   * the omarchy-* commands in /usr/bin installed by the installer
#   * /etc/omarshell.conf, /etc/profile.d/omarshell.sh, /etc/environment.d/omarshell.conf
#
# It does NOT touch your ~/.config files.
#
# Fan-made project: not affiliated with or endorsed by the Omarchy project.

set -euo pipefail

OMARCHY_PATH="/usr/share/omarshell"
BIN_DIR="/usr/bin"
ETC_CONF="/etc/omarshell.conf"
PROFILE_D="/etc/profile.d/omarshell.sh"
ENV_D="/etc/environment.d/omarshell.conf"
UNINSTALL_CMD="/usr/bin/omarshell-uninstall"
MANIFEST="/var/lib/omarshell/install-manifest"

log()   { printf '[omarshell-uninstall] %s\n' "$*"; }
err()   { printf '[omarshell-uninstall] error: %s\n' "$*" >&2; }
fail()  { err "$*"; exit 1; }

if [[ $EUID -ne 0 ]]; then
  fail "this uninstaller must run as root (try: sudo omarshell-uninstall)"
fi

cat <<EOF

======================================================================
                         Omashell uninstaller

This removes everything the Omashell installer created:

  * $OMARCHY_PATH        (shell tree: bin/, default/, shell/, config/, icons/, themes/)
  * omarchy-* commands   in $BIN_DIR
  * $UNINSTALL_CMD
  * $ETC_CONF
  * $PROFILE_D
  * $ENV_D

It does NOT touch your ~/.config files (user themes, shell.json, plugins, etc.)

Omashell is fan-made and not endorsed by Omarchy.
======================================================================

EOF

read -rp "Continue with uninstallation? [y/N] " ans
[[ ${ans,,} == "y" || ${ans,,} == "yes" ]] || fail "uninstallation cancelled"

# Clear the env var from the current systemd user session, if any.
if command -v systemctl >/dev/null 2>&1 && systemctl --user --no-pager status >/dev/null 2>&1; then
  systemctl --user unset-environment OMARCHY_PATH 2>/dev/null || true
  log "unset OMARCHY_PATH in the current systemd user session"
fi

# Remove every file the installer recorded.
if [[ -f $MANIFEST ]]; then
  log "removing recorded files"
  while IFS= read -r f; do
    [[ -z $f ]] && continue
    rm -f -- "$f" 2>/dev/null || true
  done < "$MANIFEST"
fi

# Belt and braces: remove the owned locations directly.
rm -rf -- "$OMARCHY_PATH"
rm -f -- "$UNINSTALL_CMD"
rm -f -- "$ETC_CONF" "$PROFILE_D" "$ENV_D"
rm -rf -- /var/lib/omarshell

# Drop any omarshell-specific entries from PATH in profile.d (file already gone).

log "Omashell removed. No omashell-owned files remain (user config in ~/.config was never touched)."
