---
type: component
source: /home/march/Projects/omarchy/shell/Ui/
scope: Ui/ shared UI kit
studied: 2025-12-05
---

# ui kit

## Purpose

The shared QML UI component library (`qs.Ui` module) used by the shell host and by bar-widget/panel/overlay/menu plugins. It provides base items for popups, panels, overlays, buttons, dropdowns, text fields, toggles, sliders, and the `PanelController`/`Panel`/`OverlayWindow` primitives that plugin popups and overlays are built on.

## Public surface (per `Ui/qmldir`)

`BarIndicator`, `BarIconButton`, `BarIconContent`, `BarWidget`, `BackgroundMedia`, `BorderOverlay`, `BorderSurface`, `Button`, `ButtonGroup`, `ConfirmDialog`, `HeroButton`, `CursorSurface`, `Dropdown`, `EdgeMist`, `FilterInput`, `IconContentBounds`, `KeyboardPanel`, `MultiSelect`, `NumberField`, `OpticalGlyph`, `OverlayWindow`, `Panel`, `PanelActionButton`, `PanelController`, `PanelKeyCatcher`, `PanelHero`, `PanelSectionHeader`, `PanelSeparator`, `PanelSlider`, `PanelToolTip`, `PluginBarApi`, `PointerMoveGate`, `PopupCard`, `PopupMenuRow`, `SearchableDropdown`, `SizedImage`, `SpeedTestOverlay`, `TextField`, `Toggle`, `ToggleSwitch`, `WheelScroll`, `WidgetButton`.

Key contracts:
- `Panel` (`Panel.qml`): base item for plugin popup widgets — owns a `PanelController`, exposes `open()`/`close()`/`toggle()`, `opened`, a `setting(name, fallback)` reader for inline shell.json settings, and a `ShellIpc` (`open`/`close`/`show`/`hide`/`toggle`) answering the plugin's `ipcTarget`. Used by bar widgets that pair a button with a popup (e.g. clock calendar, audio, bluetooth, network, power).
- `OverlayWindow` (`OverlayWindow.qml`): maps a fresh `PanelWindow` fullscreen surface on each open, lets the compositor place it on the focused output, keeps first frames transparent until geometry/scale arrive (250 ms fallback), drives `shown`/`shownLayer`/`shownKeyboardFocus`.
- `BarWidget` (`BarWidget.qml`): base for bar widgets — receives `bar`, `moduleName`, `settings`, `ipcTarget`; declares `fixedEdge`.
- `PanelController`: shared open/close state for popups.

## How it works

`Ui` components are ordinary (non-singleton) QML items registered in `qmldir` under `qs.Ui`. Plugins `import qs.Ui` and instantiate them. `Panel` wires a `ShellIpc` whose `target` is `root.ipcTarget` when `manageIpc` is true, so a panel answers its own IPC target (`open`/`close`/`show`/`hide`/`toggle`) and defers to another panel's handler when `manageIpc` is false. `OverlayWindow` uses Quickshell's `PanelWindow`, `WlrLayer`, `WlrKeyboardFocus` and `Quickshell.screens`/`Hyprland.monitors` for output placement.

`BarWidget` and `Panel` expect the host-injected `bar`, `shell`, `manifest`, and `settings` properties; `setting()` reads a single value from the inline shell.json entry with a fallback, matching `BarWidget.setting()`.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Hyprland`, `Quickshell.Wayland`): `PanelWindow`, `WlrLayer`, `WlrKeyboardFocus`, `Quickshell.screens`, `Hyprland.monitors`
- [[commons-library]] (`Commons.Color`, `Commons.Style`, `Commons.Util`): palette, spacing/typography tokens, helpers
- Host-injected properties (`bar`, `shell`, `manifest`, `settings`, `ipcTarget`) — provided by [[shell-host]]

### Build / development
- none (QML is interpreted)
- `qmllint` for linting

### Unverified
- None significant

## Connections
- depends on: [[commons-library]] (Color, Style, Util), host-injected properties from [[shell-host]]
- depended on by: [[shell-host]] (Panel, OverlayWindow, Button, …), [[plugin-bar]] (BarWidget, Button, Dropdown, …), [[plugin-notifications]] (Toast, PopupCard, …), [[plugin-osd]], [[plugin-clock]] (Panel for calendar), [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]]
- independent of: none — it is a shared UI kit imported by nearly every plugin

## Maturity
- Tests: none found in `Ui/`
- Docs: `docs/omarchy-shell.md` (Interactive states, Spacing, Typography sections reference `Style`/`Color`, not Ui components directly); component docs are inline comments
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: visual plugins share the host's QML scene and can walk the parent hierarchy to ordinary host objects — facade isolation is not a sandbox

## Reuse notes
- `Panel`/`OverlayWindow`/`BarWidget`/`PanelController` are a reusable popup/overlay/bar-widget kit, but they assume host-injected properties and the Omathy theme tokens
- `Button`, `Dropdown`, `TextField`, `Toggle`, `NumberField`, `SearchableDropdown` are reusable themed controls
