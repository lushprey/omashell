---
type: component
source: /home/march/Projects/omarchy/shell/plugins/ (remaining first-party plugins)
scope: all other first-party plugins (grouped)
studied: 2025-12-05
---

# other plugins

## Purpose

All remaining first-party plugins in `shell/plugins/`, grouped by role. Each is a self-contained QML plugin with its own `manifest.json` (schemaVersion 1) and entry point(s), discovered and enabled by `PluginRegistry` and loaded by `shell.qml`. None depends on another plugin; all couple only to the host (`shell` injection), `Commons`, `Ui`, and the services layer (`BarWidgetRegistry`, `PluginRegistry`).

## Plugins by category

### Overlays (`omarchy.*`)
- **clipboard** (`omarchy.clipboard`, `Clipboard.qml` + `ClipboardHistory.js`): clipboard history manager overlay.
- **emojis** (`omarchy.emojis`, `Emojis.qml` + `EmojiSearch.js`): emoji picker overlay.
- **reminders** (`omarchy.reminders`, `ReminderFlow.qml` + `ReminderFlowModel.js`): reminders overlay.
- **image-picker** — see [[plugin-image-picker]].

### Panels (`omarchy.*`)
- **osd** — see [[plugin-osd]] (`omarchy.osd`, volume/brightness/status overlays).
- **fingerprint** (`omarchy.fingerprint`, `panels/fingerprint/Panel.qml` + `EnrollmentModel.js`/`Enrollment.qml`/`EnrollView.qml`): fingerprint setup, summoned by `omarchy-setup-security-fingerprint`; runs `omarchy-setup-security-fingerprint-enroll` through `pkexec`; validates enrollment lines; on failure opens `~/.local/state/omarchy/fingerprint.log` in a terminal.
- **panels/audio** (`omarchy.audio`, `Panel.qml` + `Model.js`): audio bar widget / panel.
- **panels/bluetooth** (`omarchy.bluetooth`, `Panel.qml` + `Model.js`): bluetooth bar widget / panel.
- **panels/network** (`omarchy.network`, `Panel.qml` + `Model.js`): network bar widget / panel.
- **panels/power** (`omarchy.power`, `Panel.qml` + `Model.js`): power bar widget / panel.
- **panels/monitor** (`omarchy.monitor`, `Panel.qml` + `Model.js`): monitor bar widget / panel.
- **panels/tailscale** (`omarchy.tailscale`, `Panel.qml` + `Model.js` + `Service.qml` + `TailscaleIcon.qml`): tailscale bar widget / panel.
- **panels/weather** (`omarchy.weather`, `BarWidget.qml` + `Model.js` + `Panel.qml`): weather bar widget / panel.
- **panels/elsewhen** (`omarchy.elsewhen`, `Panel.qml` + many files incl. `Globe.qml`/`GlobeModel.js`/`Model.js`/`Arc.js`/`Sun.js`): world clock panel (`elsewhen.md` in docs covers it).
- **panels/mv7plus** (`omarchy.mv7plus`, `Panel.qml`): Shure MV7+ panel.
- **panels/disk-speedtest** (`Panel.qml`): disk speed test panel.
- **panels/dropbox** (`DropboxIcon.qml` + `Model.js` + `Panel.qml` + `Service.qml`): dropbox panel.
- **panels/camera** (`Panel.qml`): camera panel.
- **panels/speedtest** (`Panel.qml`): speedtest panel.
- **panels/wifiqr** (`Model.js` + `Panel.qml`): wifi QR panel.
- **panels/clock** — see [[plugin-clock]] (`omarchy.clock`, clock bar widget + calendar).

### Services (`omarchy.*`, headless, loaded at startup)
- **services/battery** (`omarchy.battery`, `Service.qml` + `BatteryModel.js`): battery service.
- **services/idle** (`omarchy.idle`, `Service.qml` + `IdleModel.js`): idle service (drives `idle.screensaver`/`idle.lock` seconds).
- **services/nightlight** (`omarchy.nightlight`, `Service.qml` + `NightlightModel.js`): night light service.
- **services/remote-session** (`omarchy.remote-session`, `Service.qml` + `RemoteSessionModel.js`): remote session service.
- **media** — see [[plugin-media]] (`omarchy.media`, service + bar widget).
- **notifications** — see [[plugin-notifications]] (`omarchy.notifications`, service).
- **lock** — see [[plugin-lock]] (`omarchy.lock`, auth service).
- **polkit** (`omarchy.polkit`, `PolkitAgent.qml` + `PolkitModel.js`): polkit authentication agent (Quickshell `PolkitAgent` backend), replaces `polkit-gnome-authentication-agent-1`.
- **dock** — see [[plugin-dock]] (`omarchy.dock`, service).

### Bar (full-bar option)
- **bar** — see [[plugin-bar]] (`omarchy.bar`, `bar/Bar.qml` + widgets in `bar/widgets/` and `bar/indicators/`).

### Agents
- **agents** — see [[plugin-agents]] (`omarchy.agents`, AI agent panel).

### Other
- **background** (`plugins/background/Background.qml`): background plugin.
- **dev-gallery** (`plugins/dev-gallery/GalleryPanel.qml`): developer gallery panel.

## How they work (common pattern)

Each plugin directory contains a `manifest.json` (`schemaVersion`, `id`, `name`, `version`, `kinds`, `entryPoints`, optional `barWidget`/`keepLoaded`). `PluginRegistry.rescan()` reads first-party manifests from `shell/plugins/` (mindepth 2–maxdepth 3, `manifest.json` or `*.manifest.json`) and third-party manifests from `~/.config/omarchy/plugins/*/manifest.json`. Enabled plugins are instantiated by `shell.qml`:
- `kind: "service"` → `_syncServices()`/`ensureService()`, parented to `serviceHost` (first-party non-auth) or `null` (auth → `AuthServiceStore`); `keepLoaded: true` survives reload.
- `kind: "panel"/"overlay"/"menu"` → one `Loader` per entry via `Instantiator` over `panelEntryModel`; `summon`/`hide`/`toggle` drive `open()`/`close()`.
- `kind: "bar-widget"` → `syncPluginWidgets()` compiles the `barWidget` entry point into `BarWidgetRegistry`; the bar creates one instance per layout entry.

Plugins receive injected properties: `omarchyPath`, `shell` (scoped facade for third-party, full host for first-party), `manifest` (public copy with trust markers stripped), `barWidgetRegistry`, `pluginRegistry`. Bar widgets additionally get `barConfig`.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Wayland`, `Quickshell.Hyprland`, `Quickshell.Io`): surfaces, screens, monitors, exec
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.Util`, `Commons.I18n`): theming, helpers
- [[ui-kit]] (`BarWidget`, `Panel`, `OverlayWindow`, `Button`, `Dropdown`, `TextField`, `Toggle`, `SearchableDropdown`, `PopupCard`, `Toast`, …)
- [[shell-host]]: plugin lifecycle + property injection
- [[services-layer]] (`PluginRegistry`, `BarWidgetRegistry`, `AppLibrary`)
- External per-plugin: `pkexec` (fingerprint enrollment), various CLI tools (audio/bluetooth/network/power/weather/tailscale backends)

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Per-plugin backends and full IPC surfaces (not all files read; this note is based on directory listing + README + representative reads)

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]], [[services-layer]]
- depended on by: [[shell-host]] (loads all of them), bar widgets depend on [[plugin-bar]] (`BarWidgetRegistry`)
- independent of: each other — no plugin imports another plugin (checked imports of representative files; all import only QtQuick/Quickshell/Commons/Ui and their own JS modules)

## Maturity
- Tests: none found in `plugins/`
- Docs: `docs/omarchy-shell.md` (per-plugin summaries), `docs/elsewhen.md`, `manual/32-shell-plugins.md`
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: plugins run unsandboxed; third-party plugins get capability-scoped facades, not raw host objects

## Reuse notes
- Each plugin is a standalone QML component; the most reusable pieces are the small JS models (`EmojiSearch.js`, `ReminderFlowModel.js`, `IdleModel.js`, `NightlightModel.js`, `BatteryModel.js`) and the `BarWidget`+`Panel` popup pattern. All are coupled to Omathy theming and Quickshell.
