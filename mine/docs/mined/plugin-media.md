---
type: component
source: /home/march/Projects/omarchy/shell/plugins/services/media/
scope: media service plugin
studied: 2025-12-05
---

# plugin media

## Purpose

The media player service (`omarchy.media`, kinds `service` + `bar-widget`). Provides media player control (play/pause, next/previous, select player) plus a bar widget for media OSD/indicator. First-party service loaded at startup.

## Public surface

- `Service.qml` (`Service`): the media service; methods `runAction(action, showFeedback, targetKey)`, `selectPlayer(playerKey)`, `playerKey(player)`, `refresh()`, properties `stayAwake`, `enabled`, `doNotDisturb`, `active`, `activePlayer`, `sourcePlayers`, `peers`
- `MediaModel.js` (`MediaModel`): player/model state
- `BarWidget.qml` (`BarWidget`): media bar widget
- IPC: via `call` targeting `omarchy.media`; exposed through `PluginFirstPartyServiceApi` facade for `omarchy.media`

## How it works

A first-party `service` (+ `bar-widget`) plugin loaded at startup via `_syncServices()`/`ensureService()`, parented to `serviceHost`, receiving the full host `shell`. It manages media players (source players, active player) and exposes actions through the scoped first-party service facade (`runAction`, `selectPlayer`, `playerKey`, `refresh`, `stayAwake`, `enabled`, `doNotDisturb`, `active`, `activePlayer`, `sourcePlayers`, `peers`). Global shortcuts (`media.next`, etc.) run `service.runShortcut(method)` or `IpcRegistry.call("omarchy.media", ...)`.

The bar widget is registered in `BarWidgetRegistry`; as a `media` plugin it's both a service and a bar widget.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`): media player integration
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.Util`): theming, helpers
- [[ui-kit]] (`BarWidget`): media bar widget
- [[shell-host]]: service lifecycle + injection, first-party service facade
- [[services-layer]] (`BarWidgetRegistry`): widget registration

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Media player backend (MPRIS/mplayerctl etc.) — not determined from the files read

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]], [[services-layer]]
- depended on by: [[shell-host]] (`_services["omarchy.media"]`, first-party service facade), global shortcuts (`media` kind)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-agents]], [[other-plugins]] (media files import only QtQuick/Quickshell/Commons/Ui and MediaModel.js)

## Maturity
- Tests: none found in `plugins/services/media/`
- Docs: `docs/omarchy-shell.md` (media IPC shortcuts)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: media player backend not determined from files read

## Reuse notes
- `Service.qml` + `MediaModel.js` is a reusable media-service pattern, coupled to Quickshell media integration and Omathy theming
