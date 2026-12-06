---
type: component
source: /home/march/Projects/omarchy/shell/plugins/bar/
scope: bar plugin (bar/Bar.qml + bar widgets)
studied: 2025-12-05
---

# plugin bar

## Purpose

The built-in status bar and default full-bar option (`omarchy.bar`). It renders the bar surface(s) — one per monitor — lays out widgets into the sections `left`, `centerBegin`, `center`, `centerEnd`, `right`, `tray`, handles drag-to-rearrange, shows the tray drawer, cycles background (clear/glassy/opaque), and owns per-widget instances that survive moves between sections.

## Public surface

- `plugins/bar/Bar.qml` (`Bar`): the bar component; loaded by `shell.qml` via `defaultBarLoader`/`pluginBarLoader` and configured by `shell.configureBar()` (receives `omarchyPath`, `barWidgetRegistry`, `barConfig`, `shell`, `manifest`).
- `bar/widgets/*`: individual bar widgets, each a `BarWidget` with a manifest (`*.manifest.json`) next to its QML:
  - `Workspaces.qml`, `ActiveWindow.qml`, `KeyboardLayout.qml`, `Microphone.qml`, `SystemUpdate.qml`, `Tray.qml`, `Spacer.qml`, `Indicators.qml`
- `bar/indicators/*`: status indicators (`Dnd.qml`, `NightLight.qml`, `PasswordlessLogin.qml`, `PasswordlessSudo.qml`, `Reminder.qml`, `RemoteSession.qml`, `ScreenRecording.qml`, `StayAwake.qml`)
- `bar/BarModel.js`: the bar's data model
- `bar/widgets/TrayModel.js`, `bar/widgets/KeyboardLayoutModel.js`: widget models

Bar widgets expose `open()`/`close()`/`opened()`/`toggle()` (shape contract so `Bar.findPanelWidget` can route `summon`/`hide`/`toggle` to a widget's paired panel), `setting(name, fallback)` for inline shell.json settings, and `fixedEdge` (which edge stays put when the widget grows: `"start"`/`"end"`/`"center"`).

## How it works

`Bar.qml` creates one `BarSurface` per screen; each surface holds one widget instance per layout entry. On drag, the dragged instance moves and other widgets make room; the center box shows as an outline/line when empty. `fixedEdge` determines growth direction. A widget keeps its instance when moved between sections (dragged or config-written); identical entries may trade instances. A widget is rebuilt only when added to the layout, when its component changes (plugin reloaded/swapped), when the bar turns horizontal↔vertical, or (custom modules) when its entry changes.

Custom modules (`{id, type: "command", exec, interval, tooltip, onClick}` or `{id, type: "qml"}`) run in `~/.config/omarchy/bar/`; command modules parse waybar-style JSON from the last output line (`Util.parseModuleJson`). QML modules receive `bar`, `moduleName`, `settings` and `bar.run(cmd)`/`showTooltip`/`hideTooltip`/`requestPopout`/`releasePopout`.

The bar answers IPC via its own `ShellIpc` target (per-widget targets such as `omarchy.clock`, `omarchy.power`); only the first live copy per target leads. `barSizeFor(screenName)` and `barSizes` map give detached per-screen thickness; `barSize` stays the configured size widgets are drawn at.

Notifications clear the bar as thick as it is on their screen. A top bar waits for a screen mode if a display cutout names the connector; after 2s without a mode it appears without a floor.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Hyprland`, `Quickshell.Wayland`, `Quickshell.Io`): screens, monitors, layers, exec
- [[commons-library]] (`Commons.Color`, `Commons.Style`, `Commons.Util`): palette, spacing/typography/bar-dimension tokens, `shellQuote`, `parseModuleJson`
- [[ui-kit]] (`BarWidget`, `Button`, `Dropdown`, `Panel`, `PopupCard`, `PopupMenuRow`, `SearchableDropdown`, `Toggle`, `TextField`, `WidgetButton`, …)
- [[services-layer]] (`BarWidgetRegistry`): widget catalogue
- [[shell-host]]: injects `bar`, `barConfig`, `shell`, `manifest`, `barWidgetRegistry`; `summon`/`hide`/`toggle` route to the live bar instance
- Hyprland: bar position, gaps, monitor config
- bash + wayland tools for command modules (`execArgv`)

### Build / development
- none (QML interpreted); `qmllint` for linting

### Unverified
- Exact widget count / full widget catalogue (read bar widgets + indicators only)

## Connections
- depends on: [[shell-host]] (bar host surface + injection), [[commons-library]], [[ui-kit]], [[services-layer]] (BarWidgetRegistry)
- depended on by: [[shell-host]] (defaultBarLoader/pluginBarLoader load Bar; configureBar injects), bar-widget plugins ([[plugin-clock]], [[plugin-notifications]]? no — notifications is a service; bar widgets in [[other-plugins]]: audio/bluetooth/network/power/monitor/tailscale/weather/elsewhen/mv7plus/clock) that register in BarWidgetRegistry
- independent of: [[plugin-notifications]], [[plugin-osd]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]] (bar files import only QtQuick/Quickshell/Commons/Ui, never other plugins)

## Maturity
- Tests: none found in `plugins/bar/`
- Docs: `docs/omarchy-shell.md` (shell.json bar layout, custom bar modules), `shell/plugins/bar/README.md` (widget catalogue)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: a replacement (third-party) bar gives widgets a service-less entry facade; service-backed widgets keep full integration only under the trusted built-in bar

## Reuse notes
- `Bar`/`BarSurface` are tightly coupled to Omathy's section layout and Hyprland; not easily liftable
- `BarWidget` base + `fixedEdge`/`setting()` contract is a reusable bar-widget pattern
