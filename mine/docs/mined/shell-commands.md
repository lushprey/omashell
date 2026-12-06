---
type: component
source: /home/march/Projects/omarchy/bin/
scope: shell management commands in bin/ (start, restart, IPC, bar, plugin enable/disable)
studied: 2025-12-05
---

# shell management commands

## Purpose

A set of bash commands in `bin/` that start, supervise, restart, and talk to the long-running Omarchy shell (`shell/shell.qml`) over its IPC socket. They are the CLI face of the shell host: `omarchy-shell` is the IPC client, `omarchy-launch-shell` starts and supervises the shell process, `omarchy-restart-shell` restarts it safely (preserving the lock screen), `omarchy-bar` configures the bar/layout via IPC, and `omarchy-plugin-enable`/`disable` flip plugins on/off via IPC. Each carries extra security and session logic beyond a thin IPC wrapper.

## Commands

### `omarchy-shell` — IPC client to the running shell

`bin/omarchy-shell [-q] <target> <method> [args...]`

Forwards an IPC call to the running Omarchy shell. Does not start the shell.

**Security / session logic:**
- Requires `OMARCHY_PATH` and `$OMARCHY_PATH/shell/shell.qml` to exist.
- Recovers the Wayland display from the compositor socket when `WAYLAND_DISPLAY` is unset or its socket is gone (e.g. a caller from ssh/TTY after `omarchy-restart-shell`), so calls still reach the shell running on this display.
- Tries the shell's own Unix socket first (`$XDG_RUNTIME_DIR/omarchy-shell-<md5>.sock`, derived from `OMARCHY_PATH/shell` + `WAYLAND_DISPLAY`), sending unit-separator / record-separator frames via `socat` (~5ms vs ~45ms for a qs ipc client). The shell replies `OK<us><output><rs>` or `SKIP<rs>`.
- Falls back to `qs ipc -n -p "$OMARCHY_PATH/shell" call -- "$@"` when the shell socket is absent or returned `SKIP`.
- Bounds the call with `timeout --kill-after=1s "${OMARCHY_SHELL_IPC_TIMEOUT:-2s}`; timeouts are reported, not retried ("the call may already have run").
- Quiet mode (`-q`) suppresses output and returns success on failure (best-effort).
- Special case: when qs ipc exits 255 with "No running instances for", and the caller matches `/etc/omarchy.conf` and the session's real `OMARCHY_PATH` (from systemd user environment) differs and still has `shell/shell.qml`, it re-execs itself against the session path — so dev-link / channel-switch callers don't silently fail against a stale path.
- `summon`/`toggle` with exactly 3 args auto-appends `"{}"` as the payload.
- Errors: "not running", "not ready", target/method/argument failures are surfaced via `fail()`.

### `omarchy-launch-shell` — start and supervise the shell

`bin/omarchy-launch-shell` (hidden)

Launches Quickshell (`quickshell -n -p "$OMARCHY_PATH/shell"`) under `systemd-cat -t omarchy-shell` so logs persist in the journal across reboots (Quickshell only logs to its tmpfs runtime dir). Supervises the shell: on signal death it relaunches (up to 5 attempts in 60s); a clean exit is a deliberate stop. Checks `hyprctl -j monitors` to confirm the compositor is alive before relaunching.

**Extra logic:**
- Sets a constrained `MALLOC_CONF` (`narenas:2,tcache_max:4096,background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,thp:never`) to keep idle RSS tight; `Util.execDetached`/`execArgv` in the shell scrub `MALLOC_CONF` so launched apps don't inherit it.
- Disables Quickshell's file watcher, reload popup, and crash handler (`QS_DISABLE_FILE_WATCHER=1 QS_NO_RELOAD_POPUP=1 QS_DISABLE_CRASH_HANDLER=1`) — Omarchy restarts the shell deliberately and `omarchy-crash-watch`/systemd-coredump report crashes instead.
- Starts a startup cover (`shell/startup-cover.qml`) on first login of a session that fades out when the shell reports `desktopReady`, so the bar/wallpaper never visibly leave.
- Handles a setup-cover picture left by first-boot provisioning.

### `omarchy-restart-shell` — restart the shell safely

`bin/omarchy-restart-shell`

Restarts the shell while preserving session state. Refuses to restart while the session is locked (checks `omarchy-hyprland-session-locked`, then polls `lock status` via IPC; only proceeds if the lock reports not-secure).

**Extra logic:**
- Exits immediately on Tiny systems (`$XDG_RUNTIME_DIR/omarchy-tiny` marker) — Tiny runs no shell.
- Resolves the session's real `OMARCHY_PATH` from the systemd user environment (falling back to `$OMARCHY_PATH`) so callers from ssh/TTY after dev-link don't target the wrong tree.
- Shows a restart cover (`shell/restart-cover.qml`) — a still of each screen held over the desktop while the shell is swapped, fading out once `desktopReady` is true, so windows don't resize around a missing bar.
- Kills all Quickshell instances whose config path ends in `/shell/shell.qml` (including other checkouts/worktrees whose shell would otherwise keep the notification server and polkit agent from the fresh shell), waiting up to 30s each.
- Spawns the replacement via `hyprctl dispatch 'hl.dsp.exec_cmd("omarchy-launch-shell")'` so it inherits the canonical session environment.
- Waits up to 60s for `shell ping` to answer, then up to 3s for `shell desktopReady`.
- If the session was locked, re-acquires the lock (`lock lock`, polling `lock status` until `secure`) so a user stranded behind Hyprland's failsafe can authenticate back in.
- Restores the notification service (waits for `org.freedesktop.Notifications` on the user bus) and restarts `omarchy-*-invitation.service` units so one-time toasts (Voxtype/fingerprint setup) reappear on the new shell.
- Exits failure if the shell doesn't become ready or the lock isn't re-secured.

### `omarchy-refresh-shell` — reset shell.json to defaults and restart

`bin/omarchy-refresh-shell`

Runs `omarchy-refresh-config omarchy/shell.json` (resets `~/.config/omarchy/shell.json` to the packaged defaults), then `omarchy-bar defaults` (restores default bar/service widgets), then `omarchy-restart-shell`.

### `omarchy-bar` — configure the bar and widget layout via IPC

`bin/omarchy-bar <command> [args...]`

Commands: `use <id>`, `reset`, `defaults`, `position [top|bottom|left|right]`, `background [opaque|glassy|none|cycle]`, `put <id> [placement]`, `move <id> [placement]`, `set <id> <key> <value> [--json] [placement]`, `get <id> <key>`.

**Extra logic:**
- Sources `omarchy-shell-config` for `commit()` / `NORMALIZE` jq helpers and `source_file()`.
- `use`/`reset` mutate shell.json's `bar.id` via `commit()` then `refresh_shell_config` (which calls `omarchy-shell shell reloadConfig`, falling back to `rescanPlugins`).
- `put` uses `omarchy-shell shell putBarWidget` — asks the shell (which owns the in-memory config) rather than editing the file behind it. Retries on "not ready" / IPC timeouts / "not running" (up to `OMARCHY_SHELL_READY_ATTEMPTS`=50, `OMARCHY_SHELL_TIMEOUT_ATTEMPTS`=5, `OMARCHY_SHELL_ABSENT_ATTEMPTS`=30), carrying on like an absent shell if no definitive answer is ever received (so updates don't wedge on a shell that keeps timing out — omacom/omarchy#13301). If the target widget isn't found, retries without the neighbour.
- `move`/`set` call `omarchy-shell shell moveBarWidget` / `setBarWidget` directly.
- `get` reads the source file with jq (no IPC).
- `background cycle`/`sync-glass` toggles Hyprland's `bar-glassy.lua` blur flag under `$XDG_STATE_HOME/omarchy/toggles/hypr/` and restarts Hyprctl only when it changes.
- `defaults` inserts optional widgets (dropbox, tailscale when `omarchy-runs-<service>`) at their anchor sections in one `commit()` mutation so it works headlessly and can't race the shell's in-memory config.

### `omarchy-shell-config` — shared helpers for editing shell.json

`bin/omarchy-shell-config` (hidden; source this, don't run it)

Defines `CONFIG_FILE="$HOME/.config/omarchy/shell.json"`, `DEFAULTS_FILE="$OMARCHY_PATH/config/omarchy/shell.json"`, and:
- `refresh_shell_config()` — calls `omarchy-shell shell reloadConfig`, falling back to `omarchy-shell -q shell rescanPlugins`.
- `source_file()` — the user config if present and non-empty, else the packaged defaults.
- `NORMALIZE` — a jq pipeline that normalizes shell.json into a well-shaped object (`version=1`, `plugins` array, `bar.layout.{left,centerBegin,center,centerEnd,right}` arrays when a bar exists).
- `commit()` — applies a jq program to the source file and atomically writes it (via `mktemp` + `mv`) to the target (respecting symlinked/dotfiles-linked configs), then calls `refresh_shell_config`. Cleans up the temp file on EXIT via trap.

### `omarchy-toggle-bar` — toggle bar visibility

`bin/omarchy-toggle-bar [toggle|on|off]`

Delegates to `omarchy-toggle bar-off "${1:-toggle}}"` (a bar visibility toggle file under `$XDG_STATE_HOME/omarchy/toggles/`), then nudges the bar to re-read the flag via `omarchy-shell -q omarchy.bar syncHidden` (quiet best-effort — works when the shell is not up).

### `omarchy-system-lock` — lock the session

`bin/omarchy-system-lock`

On Tiny, logs out (Tiny has no lock screen). Otherwise calls `omarchy-shell lock lock` (IPC to the lock service), resets the keyboard layout to the first layout, locks 1Password if running, and kills the screensaver.

### `omarchy-hyprland-session-locked` — session lock probe

`bin/omarchy-hyprland-session-locked` (hidden)

Returns 0 if the compositor holds a session lock (Hyprland's `solitaryBlockedBy` contains "LOCK" on a readable monitor), 1 if unlocked, 2 if undetermined. Used by `omarchy-restart-shell` to decide whether to refuse a restart.

### `omarchy-plugin-enable` / `omarchy-plugin-disable` — enable/disable plugins via IPC

`bin/omarchy-plugin-enable <id> [placement]` / `bin/omarchy-plugin-disable <id>`

- `enable`: rejects bar options (they replace the bar in use), validates placement (`--section`/`--index`/`--before`/`--after`), builds a placement JSON, calls `omarchy-shell shell enablePlugin "$id" "$placement"`, and fails on `unknown` or any non-`ok` result.
- `disable`: calls `omarchy-shell shell setPluginEnabled "$id" false` and fails unless `ok`.

## IPC targets used by these commands

| Target | Methods used | Commands |
|--------|-------------|----------|
| `shell` | `ping`, `desktopReady`, `reloadConfig`, `rescanPlugins`, `enablePlugin`, `setPluginEnabled`, `putBarWidget`, `moveBarWidget`, `setBarWidget` | omarchy-shell, omarchy-restart-shell, omarchy-refresh-shell, omarchy-bar, omarchy-plugin-enable/disable, omarchy-shell-config |
| `lock` | `lock`, `status` | omarchy-system-lock, omarchy-restart-shell |
| `omarchy.bar` | `syncHidden` | omarchy-toggle-bar |

## Runtime dependencies

- `bash`, `jq`, `socat`, `timeout`, `pidwait`, `flock`
- `quickshell` (Quickshell CLI: `quickshell -n -p`, `quickshell kill`, `quickshell list`)
- `hyprctl` (Hyprland CLI)
- `busctl`, `systemctl --user` (user bus / systemd user units)
- `systemd-cat` (journal logging)
- `md5sum` (socket name derivation)
- `OMARCHY_PATH`, `XDG_RUNTIME_DIR`, `WAYLAND_DISPLAY`, `HYPRLAND_INSTANCE_SIGNATURE` env vars
- `OMARCHY_SHELL_IPC_TIMEOUT` (default 2s), `OMARCHY_SHELL_READY_ATTEMPTS`, `OMARCHY_SHELL_TIMEOUT_ATTEMPTS`, `OMARCHY_SHELL_ABSENT_ATTEMPTS`

## Connections

- depends on: [[shell-host]] (the running Quickshell instance and its IPC socket / `shell` / `lock` / `omarchy.bar` targets), [[services-layer]] (PluginRegistry `enablePlugin`/`setPluginEnabled`/`putBarWidget`/`moveBarWidget`/`setBarWidget` are implemented in the host)
- depended on by: keybindings (Hyprland Lua), updates/migrations, setup scripts, user dotfiles — everything that starts, restarts, or reconfigures the shell
- independent of: [[commons-library]], [[ui-kit]], [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (these are bash wrappers around IPC; they import no QML)

## Maturity
- Tests: none found for the bin/ shell commands
- Docs: inline `omarchy:summary`/`omarchy:args`/`omarchy:examples` headers (used by command discovery); `docs/omarchy-shell.md` covers IPC and shell.json
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: `omarchy-restart-shell` refuses while locked; `omarchy-bar put` carries on without a definitive answer when the shell is unresponsive (the widget may or may not have landed)

## Reuse notes
- `omarchy-shell` is a reusable IPC-client pattern: socket-first with qs ipc fallback, timeout bounding, session-path recovery, quiet best-effort mode
- `omarchy-shell-config` `commit()`/`NORMALIZE` is a reusable atomic shell.json edit pattern
- All are tightly coupled to Omarchy's directory layout (`OMARCHY_PATH/shell/shell.qml`) and IPC protocol
