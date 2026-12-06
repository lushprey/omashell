---
type: component
source: /home/march/Projects/omarchy/shell/plugins/osd/
scope: osd panel plugin
studied: 2025-12-05
---

# plugin osd

## Purpose

The on-screen display panel (`omarchy.osd`, kind `panel`, `keepLoaded: true`). Quickshell volume, brightness, and status overlays — a compact card with icon, message, and optional progress bar, summoned by volume/brightness/media keys and dismissed after a duration.

## Public surface

- `Osd.qml` (`root`): the panel root; properties `opened`, `icon`, `message`, `iconKey`, `value`, `maxValue`, `hasProgress`, `duration`; functions `show(iconName, message, value, max, progressText, duration)`, `open(payloadJson)`, `close()`
- `OsdModel.js` (`OsdModel`): `iconFor(name, percent)`, `stateForShow(...)` — computes icon key, max value, progress flag, value/message/duration from a show call

## How it works

A `keepLoaded` panel, so it stays mounted between summons and a plugin hot-reload doesn't destroy it. `shell.qml` creates one `Loader` per panel entry (`Instantiator` over `panelEntryModel`); `summon("omarchy.osd", payloadJson)` sets `openPanelIds["omarchy.osd"]`, stashes the payload, and the Loader delivers it via `open()`. `open()` parses the JSON payload (`icon`, `message`, `value`, `max`, `progressText`, `duration`) and delegates to `OsdModel.stateForShow`, then sets `opened = true` and (if `duration > 0`) restarts `hideTimer` which sets `opened = false` after `duration` ms.

The card is built out of measured columns (`TextMetrics` for icon/message/value advance widths and tight bounding rects) so it keeps a fixed `pad` between border and content on every side regardless of glyph/message; the icon column is ink-measured (Nerd Font glyphs draw outside their cell) and the value column is as wide as the longest percentage so digits don't jitter. Progress OSDs pin the icon width to the widest glyph the model can return so the bar doesn't shift when volume crosses an icon threshold.

Media OSDs are detected by `iconKey` starting with `media`/`player`.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Wayland`): surfaces, screens
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.I18n`): spacing/typography tokens, palette, number formatting
- [[ui-kit]] (`Panel`, `OverlayWindow`, `BorderSurface`, …): popup surface
- [[shell-host]]: panel Loader + `summon`/`hide`/`open`/`close` lifecycle, `keepLoaded` retention
- [[services-layer]] (`PluginRegistry`): manifest discovery/enable

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- None significant

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]], [[services-layer]]
- depended on by: [[shell-host]] (panel Loader), bar/media/audio plugins that summon it via `omarchy-shell shell summon omarchy.osd`
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (osd files import only QtQuick/Quickshell/Commons/Ui and OsdModel.js)

## Maturity
- Tests: none found in `plugins/osd/`
- Docs: `docs/omarchy-shell.md` (summon/hide/toggle IPC; keymap shortcuts)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: `keepLoaded` means the panel survives code changes only until a shell restart

## Reuse notes
- `OsdQml` + `OsdModel.js` is a small, separable measured-column overlay card, but tied to Quickshell surfaces and Omathy theming
