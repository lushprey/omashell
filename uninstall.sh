#!/bin/bash
#
# omashell uninstaller
# ====================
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

This removes the Omashell tree, commands, and configuration files.
It does NOT touch your ~/.config files.
======================================================================

EOF

if [[ -t 0 ]]; then
  read -rp "Continue with uninstallation? [y/N] " ans
  [[ ${ans,,} == "y" || ${ans,,} == "yes" ]] || fail "uninstallation cancelled"
else
  log "stdin is not a terminal; proceeding non-interactively"
fi

if command -v systemctl >/dev/null 2>&1 && systemctl --user --no-pager status >/dev/null 2>&1; then
  systemctl --user unset-environment OMARCHY_PATH 2>/dev/null || true
  log "unset OMARCHY_PATH in the current systemd user session"
fi

if [[ -f $MANIFEST ]]; then
  log "removing recorded files"
  while IFS= read -r f; do
    [[ -n $f ]] || continue
    case "$f" in
      "$OMARCHY_PATH"/*|"$BIN_DIR"/omarchy-*|"$UNINSTALL_CMD"|"$ETC_CONF"|"$PROFILE_D"|"$ENV_D")
        rm -f -- "$f" 2>/dev/null || true
        ;;
    esac
  done < "$MANIFEST"
fi

rm -rf -- "$OMARCHY_PATH"
rm -f -- "$UNINSTALL_CMD" "$ETC_CONF" "$PROFILE_D" "$ENV_D"
for command_path in "$BIN_DIR"/omarchy-*; do
  [[ -e $command_path ]] && rm -f -- "$command_path"
done
rm -rf -- /var/lib/omarshell

log "Omashell removed. User configuration in ~/.config was not touched."
