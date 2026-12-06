---
type: component
source: /home/march/Projects/omarchy/shell/plugins/notifications/
scope: notifications service plugin
studied: 2025-12-05
---

# plugin notifications

## Purpose

The notification daemon (`omarchy.notifications`, kind `service`, `keepLoaded: true`). It owns Quickshell's `NotificationServer` (`org.freedesktop.Notifications`), renders grouped toasts/stacks, supports inline actions, Do Not Disturb, history, per-display decks, and quiet/fullscreen handling. Started at shell startup as a first-party service.

## Public surface

- `Service.qml` (`service`): the service root; injected with `shell`, `manifest`, `omarchyPath`, registries
- `Store.js` (`Store`): notification store (history, counts)
- `Delivery.js` (`Delivery`): deck display/margins logic (`deckMargins`, `barThickness`)
- `Layout.js` (`Layout`): toast layout
- `Markup.js` (`Markup`): markup rendering
- `Security.js` (`Security`): security/sanitization
- IPC: via the shell's `call` method targeting `omarchy.notifications` (service methods such as `setDoNotDisturb`, `runAction`, `selectPlayer`, `playerKey`, `refresh`, `stayAwake`, `enabled`, `doNotDisturb`, `active`, `sourcePlayers`, `activePlayer`, `peers` — exposed through the `PluginFirstPartyServiceApi` facade for `omarchy.media`/`omarchy.notifications` etc.)

## How it works

Loaded by `shell.qml`'s `_syncServices()`/`ensureService()` because it declares `kind: "service"` and `keepLoaded: true`. It is parented to `serviceHost` (first-party, non-authentication) and receives `shell` = `shell.pluginShellFor(manifest)` (the full host for first-party services). It uses `Quickshell.Services.Notifications.NotificationServer` to listen for `org.freedesktop.Notifications`, `Quickshell.Hyprland` for focused monitor, `Quickshell.Wayland` for outputs.

The deck lands on the focused output and stays until it empties; `pinDeckDisplay()` resets to the focused display when empty. `marginsFor(screenName)` computes deck margins from bar position/thickness (`Delivery.barThickness`) and `Style.gapsOut`, so the deck clears a top/right bar. Under fullscreen windows it steps aside (Hyprland refuses direct scanout while an overlay-layer surface exists); quiet notifications are silenced there.

DND is persisted (`saveQuiet`/`saveSoon("quiet")`) so a reload doesn't lift it. Toasts render via `Store`, `Layout`, `Markup`, `Delivery`.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Wayland`, `Quickshell.Hyprland`, `Quickshell.Services.Notifications`): `NotificationServer`, screens, monitors
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.Util`, `Commons.I18n`): spacing, palette, helpers, number formatting
- [[ui-kit]] (`Toast`, `PopupCard`, …): toast UI
- [[shell-host]]: service injection (`shell`, `manifest`), `keepLoaded` retention
- Hyprland: focused monitor, fullscreen state

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Full IPC method surface of the notifications service (read Service.qml header only)

## Connections
- depends on: [[shell-host]] (service lifecycle + injection), [[commons-library]], [[ui-kit]]
- depended on by: [[shell-host]] (`_services["omarchy.notifications"]`, first-party service facade), bar/widgets that summon notifications (via shell)
- independent of: [[plugin-bar]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (notifications files import only QtQuick/Quickshell/Commons/Ui and its own JS modules, never other plugins)

## Maturity
- Tests: none found in `plugins/notifications/`
- Docs: `docs/notifications.md` (referenced in Service.qml header), `docs/omarchy-shell.md` (kept service, image-selector)
- Activity: actively developed
- License: MIT (repo root); engine began as Omapager (MIT, Neil Jagdish Patel)
- Known limitations: keepLoaded service survives plugin hot-reload; an idle canvas makes fullscreen games composite each frame

## Reuse notes
- The notification store/delivery/layout split (`Store.js`/`Delivery.js`/`Layout.js`/`Markup.js`/`Security.js`) is somewhat separable, but coupled to Quickshell's `NotificationServer` and Omathy theming
