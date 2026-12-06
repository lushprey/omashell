---
type: component
source: /home/march/Projects/omarchy/shell/shell.qml
scope: shell host (shell.qml)
studied: 2025-12-05
---

# shell host

## Purpose

The single long-running Quickshell process (`ShellRoot` in `shell/shell.qml`) that runs the Omarchy desktop. It loads `shell.json`, scans and enables plugins, mounts services, summons/hides panels and overlays, owns the bar, exposes the IPC socket that `omarchy-shell` talks to, and runs global shortcuts — all inside one Quickshell instance so a keypress → IPC → visible UI path costs ~30ms cold.

## Public surface

- `ShellRoot` (the root object in `shell/shell.qml`): the host instance. Plugins receive it as the injected `shell` property.
- `shell.pluginRegistry` (`PluginRegistry`): scans manifests, owns enable/disable/placement.
- `shell.barWidgetRegistry` (`BarWidgetRegistry`): the bar widget catalogue.
- `shell.appLibrary` (`AppLibrary`): .desktop entries for the menu.
- `shell.services` (map `pluginId → service instance`): loaded `kind: "service"` plugins; authentication services (lock, polkit) are kept out of this map in `AuthServiceStore`.
- `shell.summon(id, payloadJson)` / `shell.hide(id)` / `shell.toggle(id, payloadJson)`: load/open/close a panel-overlay-menu plugin.
- `shell.callIfLoaded(id, method, arg)`: call a method on a loaded plugin (used by the `call` IPC method).
- IPC `target: "shell"` (`ShellIpc` block at the bottom of `shell/shell.qml`): `ping`, `desktopReady`, `summon`, `hide`, `toggle`, `togglePanelAt`, `call`, `rescanPlugins`, `reloadConfig`, `applyTheme`, `toggleBarTransparency`, `cycleInput`, `setPluginEnabled`, `enablePlugin`, `putBarWidget`, `moveBarWidget`, `setBarWidget`, `listPlugins`, `listShellConfig`, `debugBarGeometry`, `debugBarWidgetSpans`, `themeIntro*`/`switchBackground`/`selectedBackground`/`showShutdownCover`/`hideShutdownCover`, plus background/theme-intro helpers.
- IPC `target: "image-selector"` (`ShellIpc`): `open`, `preload`, `cancel`, `ping` for the image-picker overlay.
- Global shortcuts (`Quickshell.GlobalShortcut` driven by `default/omarchy/shortcuts`): menu, panel, panelAt, audio, brightness, ipc kinds.

## How it works

`shell.qml` is one `ShellRoot` object (~2000 lines). At `Component.onCompleted` it wires `pluginRegistry.shellConfigProvider`/`shellConfigMutator`, calls `pluginRegistry.rescan()` (which shells out to a bash `find` + `inotifywait` scan of first-party and third-party plugin dirs), then `_syncServices()`.

Config: `applyShellConfig()` reads the user `~/.config/omarchy/shell.json` (watched via `FileView`); a valid `version: 1` object overrides `builtinShellConfig` entirely — no deep merge. `persistShellConfig()` writes changes back.

Services (`_syncServices`, `ensureService`): every enabled plugin declaring `kind: "service"` gets instantiated via `Qt.createComponent(url)`. Authentication services (detected via `AuthServiceStore.isTrusted` / `__hostCapabilities` containing `"authentication"`) are stored in `AuthServiceStore` and deliberately **not** added to the public `_services` map or QML object tree, so plugins can't traverse to credential-bearing objects. `keepLoaded === true` services (lock, idle, polkit) survive plugin hot-reload.

Panels/overlays/menus: an `Instantiator` over a `ListModel` creates one `Loader` per enabled plugin declaring `panel`/`overlay`/`menu`. `summon()` sets `openPanelIds[id] = true`, stashes the payload in `pendingPayloads`, and the Loader's `onLoaded` delivers it via `open()`. `hide()` calls `close()` and removes the id. `keepLoaded` panels stay mounted between summons.

Bar: `defaultBarLoader` (built-in `omarchy.bar`) or `pluginBarLoader` (third-party bar) loads a `Bar`; `shell.configureBar()` injects `omarchyPath`, a scoped `shell`, `manifest`, registries, and `barConfig`. Bar widgets are compiled on demand by `syncPluginWidgets()` and registered in `BarWidgetRegistry`; the bar creates one instance per layout entry and moves it between sections on drag/config.

IPC: a `SocketServer` at `$XDG_RUNTIME_DIR/omarchy-shell-<md5>.sock` parses unit-separator / record-separator frames and dispatches via `IpcRegistry.call(target, method, args)`. `IpcRegistry` is the first live enabled `IpcHandler` for a target (per-monitor bar widgets each register; only the first leads).

Reload: `reloadPlugins()` unloads panels/services/widgets, clears the QML component cache, and rescans. A live file edit sets `localPluginNeedsReload` and a 150ms timer triggers the reload.

## Dependencies

### Use / runtime
- Quickshell (QtQuick, QtQml.Models, Quickshell, Quickshell.Hyprland, Quickshell.Io, Quickshell.Wayland, Quickshell.GlobalShortcut): the host and its Qt object tree
- Qt 6 (QML engine): runs the QML/JS
- Hyprland compositor: `Hyprland.focusedMonitor`, `Hyprland.monitors`, workspace layout
- bash + inotifywait: the plugin-rescan script and the local-plugin file watcher
- `OMARCHY_PATH`, `WAYLAND_DISPLAY`, `XDG_RUNTING_DIR` env vars: paths and IPC socket name

### Build / development
- none (QML is interpreted; no compile step). `qmllint` is available for linting (`.qmllint.ini`)

### Unverified
- Exact minimum Quickshell/Qt versions
- Whether a test suite exists for the host itself

## Connections
- depends on: [[commons-library]] (IpcRegistry, ShellIpc, Util, Style, Color, I18n), [[services-layer]] (PluginRegistry, BarWidgetRegistry, AppLibrary, AuthServiceStore), [[ui-kit]] (Panel, OverlayWindow, …), [[plugin-bar]] (Bar.qml), [[plugin-lock]] (auth services via AuthServiceStore)
- depended on by: every plugin note ([[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]]) — all receive `shell` injection
- independent of: none within scope (it is the hub)

## Maturity
- Tests: none found in `shell/` for the host itself; `oligarchy-tests/` exists at repo root but is outside scope
- Docs: `docs/omarchy-shell.md`, `manual/32-shell-plugins.md`, `agents/skills/shell-dev.md` in the repo
- Activity: actively developed (first-party Omarchy desktop shell)
- License: MIT (`LICENSE` at repo root)
- Known limitations: plugins run unsandboxed inside `omarchy-shell` with the same user-level file/process access as the shell; facade isolation is a boundary, not a sandbox

## Reuse notes
- The host is tightly coupled to Quickshell and to Omarchy's plugin manifest contract; not liftable as-is
- `Commons.Util`, `Commons.Style`, `Commons.Color` are the most reusable pieces (pure helpers, see [[commons-library]])
- The scoped-facade pattern (`pluginShellFor`, `createScopedPluginShell`) is a reusable model for capability-limited plugin APIs
