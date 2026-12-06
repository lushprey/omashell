---
type: component
source: /home/march/Projects/omarchy/shell/plugins/lock/
scope: lock screen service plugin
studied: 2025-12-05
---

# plugin lock

## Purpose

The lock screen service (`omarchy.lock`, kind `service`, `keepLoaded: true`). A session-lock surface using Quickshell's native `WlSessionLock` and two PAM services (`omarchy-lock-password` for password auth, `omarchy-lock-fingerprint` when fingerprints are enrolled). Mirrors the previous lock screen's field dimensions, colors, blurred wallpaper, placeholder, and Hyprland-driven corners. `keepLoaded: true` so a plugin hot-reload does not destroy the lock client while Hyprland still holds the session lock.

## Public surface

- `Service.qml` (`Service`): the lock client; injected with `shell`, `manifest`, `omarchyPath`
- `FingerprintModel.js`: validation of fingerprint-enrollment output lines (used by the fingerprint panel, not the lock client itself)
- IPC/publish: `publishSessionLocked(locked)` — when the lock is `omarchy.lock` (or a clone `clonedFrom: omarchy.lock`), the host sets `_sessionLockPublisherId` and `sessionLocked`; consumed by `pluginShellFor` (`sessionLocked` binding) and bar indicators
- Authentication service: kept in `AuthServiceStore`, **not** in the host's public `_services` map or QML object tree, so no traversable path leads to credential-bearing objects

## How it works

Loaded as a first-party `keepLoaded` service at startup. `shell.qml`'s `ensureService()` detects it as an authentication service (`AuthServiceStore.isTrusted("omarchy.lock")` or `__hostCapabilities` contains `"authentication"`) and stores it in `AuthServiceStore` keyed by id, parented to `null`. The `publishSessionLocked` callback lets the service publish lock state; `sessionLocked` drives the scoped shell `sessionLocked` binding for bar widgets and the restart-cover flow. `_syncServices()` reconciles: if the lock loses its authentication capability it can move back to the ordinary service map only after the isolated copy dies (`AuthServiceStore.destroy`).

The unlock UI mirrors previous dimensions/colors/blurred wallpaper and uses Hyprland-driven corners; PAM services `omarchy-lock-password` and `omarchy-lock-fingerprint` handle auth.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Wayland`): `WlSessionLock`, surfaces
- PAM (`omarchy-lock-password`, `omarchy-lock-fingerprint`): password and fingerprint authentication
- [[commons-library]] (`Commons.Style`, `Commons.Color`): theming
- [[shell-host]]: service lifecycle, `AuthServiceStore` isolation, `keepLoaded` retention, `sessionLocked` publication
- Hyprland: session lock, corners

### Build / development
- none (QML interpreted); `qmllint` for linting

### Unverified
- Exact PAM service configuration files

## Connections
- depends on: [[shell-host]] (AuthServiceStore, service lifecycle, keepLoaded), [[commons-library]]
- depended on by: [[shell-host]] (auth service, `_sessionLockPublisherId`/`sessionLocked`)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (lock files import only QtQuick/Quickshell/Commons and FingerprintModel.js)

## Maturity
- Tests: none found in `plugins/lock/`
- Docs: `docs/omarchy-shell.md` (Lock screen section)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: destroying `omarchy.lock` drops the `ext-session-lock` client while Hyprland holds the lock (crashed-lockscreen fallback) — hence `keepLoaded: true`

## Reuse notes
- The `AuthServiceStore` isolation pattern + `publishSessionLocked` callback is a reusable model for credential-bearing services, but coupled to Quickshell `WlSessionLock` and PAM
