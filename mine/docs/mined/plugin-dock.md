---
type: component
source: /home/march/Projects/omarchy/shell/plugins/dock/
scope: dock service plugin
studied: 2025-12-05
---

# plugin dock

## Purpose

The app dock (`omarchy.dock`, kind `service`). Shown on floating workspaces, hidden on tiled workspaces and behind fullscreen windows. Reads each workspace's layout mode through `omarchy-hyprland-workspace-layout-current`, caches it, and re-reads on `omarchy-shell omarchy.dock refresh` (triggered by layout commands). `omarchy-shell omarchy.dock apps` toggles its grid of every app.

## Public surface

- `Dock.qml` (`Dock`): the dock root; service entry point
- `DockModel.js` (`DockModel`): app grid model
- `AppGrid.qml`, `DockMovePreview.qml`, `DockWindow.qml`: dock UI pieces
- Settings: `dock:` subtree of `shell.json` — `position` (`top`/`bottom`/`left`/`right`) and `pinned` (desktop ids); set via `omarchy dock`

## How it works

A first-party `service` plugin loaded at startup via `_syncServices()`/`ensureService()`. It reads workspace layout mode from `omarchy-hyprland-workspace-layout-current` (an external command) and caches it; layout commands trigger `omarchy-shell omarchy.dock refresh` to re-read. Since floating is not a Hyprland layout, the dock cannot query Hyprland directly for "is this workspace floating" — it relies on the layout command's output. `apps` toggles the full app grid.

Settings live in `shell.json`'s `dock:` subtree; a shell.json without pins uses defaults.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Hyprland`): monitors, workspaces
- `omarchy-hyprland-workspace-layout-current` (external command): workspace layout mode
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.Util`): theming, `execArgv`
- [[shell-host]]: service lifecycle + injection (`shell`, `manifest`)
- [[services-layer]] (`PluginRegistry`): manifest discovery/enable

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Full DockModel / grid behavior (read directory listing only)

## Connections
- depends on: [[shell-host]], [[commons-library]], [[services-layer]]
- depended on by: [[shell-host]] (`_services["omarchy.dock"]`)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (dock files import only QtQuick/Quickshell/Commons and DockModel.js)

## Maturity
- Tests: none found in `plugins/dock/`
- Docs: `docs/omarchy-shell.md` (Dock section)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: floating-workspace detection relies on an external layout command rather than a Hyprland API

## Reuse notes
- `Dock`/`DockModel` is a reusable app-dock pattern but coupled to Quickshell surfaces and the external `omarchy-hyprland-workspace-layout-current` command
