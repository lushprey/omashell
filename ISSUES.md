# Known Issues

This document lists known issues observed when running omashell from a source checkout on Arch Linux.
It records symptoms, possible causes, and important files. No fixes or workarounds are provided here yet.

## Issue: `git clone` fails because the README repository URL is a placeholder

**Symptom:** Cloning the repository URL shown in README prompts for GitHub credentials and fails:

```
Username for 'https://github.com': ^C
```

**Possible causes:**
- The repository URLs in README (`https://github.com/your-repo/omashell.git`) are placeholders, not a real remote.
- Users must substitute a valid fork or upstream repository before cloning succeeds.

**Important files:**
- `README.md` — clone command examples.

---

## Issue: `OMASHELL_PATH` must point to the nested inner package directory after cloning

**Symptom:** After `git clone` and `cd omashell`, running:

```bash
export OMASHELL_PATH="$PWD"
quickshell -n -p "$OMASHELL_PATH/shell"
```

fails to find `shell/` because the actual package tree lives in a nested `omashell/` subdirectory inside the clone root.

**Possible causes:**
- `git clone` produces `<clone-root>/omashell/` where the real package root (`shell/`, `bin/`, `config/`) is one level deeper at `<clone-root>/omashell/omashell/`.
- README examples use `$PWD` or `/path/to/omashell` without clarifying that the path must resolve to the directory containing `shell/`, `bin/`, and `config/`.

**Important files:**
- `README.md` — Development / Compile sections.
- Repository layout after clone (nested `omashell/omashell/`).

---

## Issue: Unrecognized QML pragma `OmarchyLoadPatch`

**Symptom:** At launch:

```
WARN: Unrecognized pragma "OmarchyLoadPatch"
```

**Possible causes:**
- QML source files contain a pragma directive (`#pragma` or similar) that the installed Quickshell/Qt version does not recognize.
- The pragma may be intended for a custom QML extension or build step that is not present.

**Important files:**
- `shell/shell.qml` — main shell entry point.
- Other `.qml` files under `shell/` that may use the same pragma.

---

## Issue: Missing `default/omarchy/shortcuts` file

**Symptom:**

```
WARN scene: QML FileView at @shell.qml[1837:3]: Read of /home/march/omashell/omashell/default/omarchy/shortcuts failed: File does not exist.
```

**Possible causes:**
- Code attempts to read a path under `default/omarchy/shortcuts`, but the repository ships configuration under `config/omarchy/shell.json` instead.
- The expected file or directory `default/omarchy/` does not exist in the package tree.

**Important files:**
- `shell/shell.qml` — referenced at line 1837 in the warning.
- `config/omarchy/shell.json` — existing fallback configuration.

---

## Issue: Repeated QLocalSocket `ServerNotFoundError` on the IPC socket

**Symptom:** Dozens of repeated warnings:

```
WARN quickshell.io.socket: Socket error for Socket_QML_54(...) QLocalSocket::ServerNotFoundError
```

**Possible causes:**
- omashell attempts to communicate over a local socket (IPC) with a server that is not running or not listening.
- The socket client connects before any server has bound the socket name, or the server process exited.

**Important files:**
- `shell/services/` — service implementations that may open sockets.
- `shell/plugins/` — plugins using quickshell.io.socket.
- `bin/omashell` — IPC client binary.

---

## Issue: Missing format arguments in `QString::arg` calls

**Symptom:** Repeated warnings such as:

```
WARN: QString::arg: Argument missing: "dock.noAppsMatch", ""
WARN: QString::arg: Argument missing: "common.uninstallConfirm", ""
WARN: QString::arg: Argument missing: "clock.monthYear", "December"
WARN: QString::arg: Argument missing: "clock.monthYear", "2026"
WARN: QString::arg: Argument missing: "clock.startWeeksOn", "Monday"
WARN: QString::arg: Argument missing: "common.noMatchesFor", ""
WARN: QString::arg: Argument missing: "imagePicker.deleteTheme", ""
```

**Possible causes:**
- QML or C++ code calls `QString::arg()` with format placeholders but supplies fewer arguments than expected, or empty strings where values are required.
- Missing translation keys, configuration values, or runtime state that should populate the arguments.

**Important files:**
- `shell/Ui/` — UI components (bar, dock, clock, etc.).
- `shell/plugins/` — plugins such as image-picker, clock.
- QML files using `qsTr()` or `.arg()` formatting.

---

## Issue: Notification server registration conflict

**Symptom:**

```
WARN quickshell.service.notifications: Could not register notification server at org.freedesktop.Notifications, presumably because one is already registered.
WARN quickshell.service.notifications: Registration will be attempted again if the active service is unregistered.
```

**Possible causes:**
- omashell attempts to register a D-Bus notification server (`org.freedesktop.Notifications`) while another notification daemon already owns the name.
- No fallback or graceful degradation when the name is already taken.

**Important files:**
- `shell/services/notifications/` — notification service implementation.

---

## Issue: Polkit listener registration conflict

**Symptom:**

```
WARN quickshell.service.polkit.listener: failed to register listener: GDBus.Error:org.freedesktop.PolicyKit1.Error.Failed: An authentication agent already exists for the given subject
WARN quickshell.service.polkit: failed to register listener on path "/org/omarchy/PolkitAgent"
```

**Possible causes:**
- omashell attempts to register a Polkit authentication agent on a D-Bus path already owned by another agent.
- No handling for the case where an authentication agent already exists for the subject.

**Important files:**
- `shell/services/polkit/` — Polkit service/listener implementation.

---

## Issue: Repeated `screensaver-inhibit` process exits with code 2

**Symptom:** Repeated debug messages:

```
DEBUG qml: omarchy idle ... process-exit: screensaver-inhibit exitCode=2 status=0
```

**Possible causes:**
- A helper process (`screensaver-inhibit`) is spawned repeatedly and exits immediately with code 2.
- The binary may be missing, misconfigured, or failing to initialize.

**Important files:**
- `shell/services/` — idle or power-management services that spawn inhibit processes.

---

## Issue: Missing theme state file at `~/.local/state/omarchy/current/theme.name`

**Symptom:**

```
WARN scene: QML FileView at file:///home/march/omashell/omashell/shell/plugins/image-picker/ImagePicker.qml[573:3]: Read of /home/march/.local/state/omarchy/current/theme.name failed: File does not exist.
```

**Possible causes:**
- The image-picker plugin reads a theme name from a state file that has not been created yet.
- No default theme or fallback is provided when the file is absent.

**Important files:**
- `shell/plugins/image-picker/ImagePicker.qml` — referenced at line 573.
- `~/.local/state/omarchy/current/theme.name` — expected runtime state file (not in repo).

---

## Issue: Hyprland IPC dispatch fails with nil global `o`

**Symptom:**

```
WARN quickshell.hyprland.ipc: Dispatch request "o.workspaces.focus(2, \"eDP-1\")" failed with error "error: [string \"return hl.dispatch(o.workspaces.focus(2, \"eDP...\"]:1: attempt to index a nil value (global 'o')"
```

**Possible causes:**
- A Hyprland IPC dispatch script references a global Lua variable `o` that is nil at execution time.
- The Hyprland IPC bridge or Lua environment is not properly initialized before dispatch.

**Important files:**
- `shell/services/` — Hyprland IPC service implementation.
- QML or Lua code issuing `o.workspaces.focus(...)` calls.

---

## Issue: Missing external binary `/bin/omarchy-launch-versions`

**Symptom:**

```
WARN: Process failed to start, likely because the binary could not be found. Command: QList("/bin/omarchy-launch-versions")
```

**Possible causes:**
- omashell attempts to execute `/bin/omarchy-launch-versions`, but that binary is not present on the system or not included in the package.
- The binary is expected from an external Omarchy installation or another package.

**Important files:**
- Code paths spawning `/bin/omarchy-launch-versions` (likely under `shell/services/` or `shell/plugins/`).
- `bin/` — omashell wrapper scripts do not include this helper.
