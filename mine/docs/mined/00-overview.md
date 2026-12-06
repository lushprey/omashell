# Omarchy shell — mined notes index

**Source studied:** `/home/march/Projects/omarchy/shell/` (the `shell/` subtree of the omarchy repo)
**Scope:** the Omarchy shell — the single long-running Quickshell process (`shell/shell.qml`) that hosts the bar, panels, overlays, menus, and services as plugins.
**Output location:** `~/Projects/omashell/docs/mined/` (outside the studied repo, per the repo-miner read-only rule)

## Notes

| Note | Component | Role |
|------|-----------|------|
| [[shell-host]] | `shell/shell.qml` | Long-running Quickshell host (ShellRoot) |
| [[commons-library]] | `shell/Commons/` | Shared QML/JS library singletons |
| [[ui-kit]] | `shell/Ui/` | Shared QML UI components |
| [[services-layer]] | `shell/services/` | Shell-level services (plugin registry, bar widget registry, app library, …) |
| [[plugin-bar]] | `shell/plugins/bar/` | Built-in status bar + bar widgets |
| [[plugin-notifications]] | `shell/plugins/notifications/` | Notification daemon service |
| [[plugin-osd]] | `shell/plugins/osd/` | On-screen display panel |
| [[plugin-clock]] | `shell/plugins/panels/clock/` | Clock bar widget + calendar panel |
| [[plugin-lock]] | `shell/plugins/lock/` | Lock screen service (PAM + session lock) |
| [[plugin-dock]] | `shell/plugins/dock/` | App dock service |
| [[plugin-menu]] | `shell/plugins/menu/` | Omarchy command menu |
| [[plugin-image-picker]] | `shell/plugins/image-picker/` | Image-grid selector overlay |
| [[plugin-media]] | `shell/plugins/services/media/` | Media player service + bar widget |
| [[plugin-agents]] | `shell/plugins/agents/` | AI agent panel |
| [[other-plugins]] | `shell/plugins/` (remaining) | All other first-party plugins grouped |
| [[shell-commands]] | `bin/` | Shell management commands: launch, restart, refresh, IPC client, bar config, plugin enable/disable |

## Graph summary

- **Central hub:** [[shell-host]] (`shell.qml`). It owns the `PluginRegistry`, `BarWidgetRegistry`, `AppLibrary`, loads every service/panel/bar-widget plugin, exposes the IPC socket (`target: "shell"`) and the `image-selector` target, runs global shortcuts, and injects scoped `shell` facades into plugins.
- **Shared libraries:** [[commons-library]] and [[ui-kit]] are leaf-ish utilities imported by the host and by every plugin. [[commons-library]] is depended on by [[shell-host]] and by [[services-layer]] and all plugin notes. [[ui-kit]] is depended on by [[shell-host]] (Panel, OverlayWindow) and by bar/panel/overlay plugins.
- **Services layer:** [[services-layer]] sits between the host and plugins. `PluginRegistry` scans manifests and owns enable/disable/placement; `BarWidgetRegistry` owns the widget catalogue; `AppLibrary` owns .desktop entries.
- **Plugins:** every plugin note depends on [[shell-host]] (property injection: `omarchyPath`, `shell`, `manifest`, registries) and on [[commons-library]] (Style/Color/Util/I18n). Bar-widget plugins additionally depend on [[services-layer]] (`BarWidgetRegistry`) and the [[plugin-bar]] host surface. No plugin depends on another plugin directly — coupling is always via the host registries.
- **Shell management ([[shell-commands]]):** bash wrappers in `bin/` that drive the host over IPC — `omarchy-launch-shell` starts/supervises the Quickshell process, `omarchy-shell` is the IPC client (socket-first with qs ipc fallback), `omarchy-restart-shell` restarts safely (lock preservation, restart cover, notification restoration), `omarchy-bar` configures the bar/layout via IPC, `omarchy-plugin-enable`/`disable` flip plugins, `omarchy-shell-config` is the shared shell.json edit library. They depend on [[shell-host]] only (via its IPC targets `shell`, `lock`, `omarchy.bar`).
- **Independence:** [[commons-library]] `Util`, `Color`, `Style`, `WatchedFile`, `Translations`, `I18n` are pure/stateful singletons with no dependency on any plugin or on `shell.qml` itself (verified by reading their imports — they import only `QtQuick`/`Quickshell` and each other within Commons). `IpcRegistry` and `ShellIpc` depend on each other only (`ShellIpc` calls `IpcRegistry.leads`/`touch`). `ShellIpc` is independent of all plugins.
- **No circular dependencies** were found within scope.

## Convention used

Each note's `Connections` section uses:
- `depends on:` components this one needs
- `depended on by:` components within scope that need it
- `independent of:` components checked and confirmed unrelated

Link names match note file names exactly (kebab-case).
