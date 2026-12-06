---
type: component
source: /home/march/Projects/omarchy/shell/plugins/menu/
scope: Omarchy command menu plugin
studied: 2025-12-05
---

# plugin menu

## Purpose

The Omarchy command menu (`omarchy.menu`, kinds `menu` + `bar-widget`). A Quickshell-powered command menu summoned through the shell (`omarchy-shell shell summon omarchy.menu ...`), sharing the long-running `omarchy-shell` process instead of starting a second Quickshell instance. The menu definition lives outside the shell host code.

## Public surface

- `Menu.qml` (`Menu`): the menu UI (`menu` kind entry point)
- `BarWidget.qml` (`BarWidget`): the menu's bar button (`bar-widget` kind entry point)
- `MenuModel.js` (`MenuModel`): parsed menu model
- Menu definition (outside shell host):
  - defaults: `default/omarchy/omarchy-menu.jsonc`
  - user extensions: `~/.config/omarchy/extensions/omarchy-menu.jsonc`

## How it works

The shell parses both JSONC files at startup with `watchChanges: true` (edits take effect without restart), evaluates `when:`/`checked:` bash expressions in a single batched subprocess, and executes the selected `action:` string directly via `Quickshell.execDetached`. The parsed menu stays in memory in the long-running shell, so keypress → IPC → visible UI is ~30ms cold. Summoned via `shell.toggle("omarchy.menu", JSON.stringify({menu: entry.target}))` from global shortcuts (`menu` kind) or the bar button.

The bar widget (`menu/BarWidget.qml`) is registered in `BarWidgetRegistry`; because `omarchy.menu` is both a `menu` and a `bar-widget`, `isBarWidgetPanelPlugin` returns false for it (it has a loader kind `menu`), so summon/hide route through the panel Loader, not the bar.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`): `execDetached`
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.Util`): theming, helpers
- [[ui-kit]] (`Panel`, `Button`, `Dropdown`, `SearchableDropdown`, `TextField`, …): menu controls
- [[shell-host]]: panel Loader + `summon`/`hide`/`toggle`, `BarWidgetRegistry` for the bar button
- [[services-layer]] (`BarWidgetRegistry`, `AppLibrary`): widget catalogue + app library for menu entries
- bash: `when:`/`checked:` expression evaluation

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Full jsonc menu schema (read summary only)

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]], [[services-layer]]
- depended on by: [[shell-host]] (panel Loader + bar widget), global shortcuts (`menu` kind)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (menu files import only QtQuick/Commons/Ui and MenuModel.js)

## Maturity
- Tests: none found in `plugins/menu/`
- Docs: `docs/omarchy-shell.md` (Omarchy menu section), `manual/`
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: menu definition in JSONC; `when:`/`checked:` evaluated in bash subprocess

## Reuse notes
- `Menu.qml` + `MenuModel.js` is a reusable command-menu pattern, coupled to Omathy theming and `Quickshell.execDetached`
