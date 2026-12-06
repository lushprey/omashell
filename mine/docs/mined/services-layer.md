---
type: component
source: /home/march/Projects/omarchy/shell/services/
scope: services/ shell-level services
studied: 2025-12-05
---

# services layer

## Purpose

The shell-level service objects instantiated and injected by `shell.qml`: `PluginRegistry` (manifest scanning, enable/disable/placement), `BarWidgetRegistry` (bar widget catalogue), `AppLibrary` (.desktop entries for the menu), `BrightnessKeys`, `BackgroundIntro`/`BackgroundSwitch`, `ShutdownCover`, and the `Plugin*Api` capability facades (`PluginShellApi`, `PluginRegistryApi`, `PluginBarWidgetRegistryApi`, `PluginAppLibraryApi`, `PluginBarStateApi`, `PluginFirstPartyServiceApi`) plus `AuthServiceStore` (isolated store for authentication services). These sit between the host and the plugins, providing registration, discovery, and scoped capability surfaces.

## Public surface (per file)

- `services/PluginRegistry.qml` (`PluginRegistry`, instance not singleton):
  - `installedPlugins` (`{pluginId: manifest}`), `registryRevision`, `scanning`, `lastEnableError`
  - signals: `pluginsChanged()`, `scanFinished()`, `pluginLoadFailed(id, error)`, `localPluginChanged(id)`
  - `isEnabled(id)`: a plugin is enabled if referenced in shell.json (active bar `bar.id`, a `bar.layout.*` entry, or `plugins[]`); `omarchy.bar` is active when `bar.id` is missing/`omarchy.bar`; first-party non-bar plugins are enabled unless in `disabledPlugins[]`
  - `resolveEnabledId(id)`: routes a built-in id to its active clone (`clonedFrom` metadata)
  - `inBar(id)`: whether a widget is placed on the bar
  - `setEnabled(id, value, placement)`: flip enabled bit, mutating shell.json via `shellConfigMutator`; handles bar options, bar widgets (default section centerEnd, `before`/`after`/`index` anchors, tray rules), plugins[], first-party `disabledPlugins[]`, clone source restore
  - `putBarWidget(id, placement)` / `moveBarWidget(id, placement)` / `setBarWidget(id, key, value, selector)`: unattended placement verbs
  - `entryPointUrl(manifest, kind)`: `file://` URL of an entry point, validated to stay inside the plugin's `sourceDir`
  - `validateManifest(manifest, sourcePath)`: schemaVersion 1, required fields, safe entry points (no absolute/`..`/control chars)
  - `rescan()`: shells out to a bash script that walks first-party dirs (`-mindepth 2 -maxdepth 3`, `manifest.json` or `*.manifest.json`) and third-party dirs (`*/manifest.json`), framing each manifest by exact line count so untrusted content can't inject headers
  - local-plugin watcher: `inotifywait -m -r -q -e close_write,create,delete,move` on `~/.config/omarchy/plugins`; edits to an already-running plugin trigger a reload via `localPluginNeedsReload`
- `services/BarWidgetRegistry.qml` (`BarWidgetRegistry`, instance): `widgets` (`{widgetId: {component, metadata}}`), `revision`, `register`/`unregister`/`metadataFor`/`availableIds`/`has`, `changed()` signal. Instance (not singleton) so the host sees what the bar registered.
- `services/AppLibrary.qml` (`AppLibrary`): .desktop entry catalog with `sortedEntries(query)`, `entryName`, `entrySubtext`, `iconSource`, `refreshIcons`, `launch(desktopId, name)`, `remove(desktopId, name)`; signals `appsChanged()`, `removalNeedsTerminal()`.
- `services/AuthServiceStore.js` (`AuthServiceStore`): isolated JS store for authentication services (lock, polkit) — `put(id, inst)`, `get(id)`, `has(id)`, `destroy(id)`, `ids()`, `isTrusted(key)`, `updateManifest`. Keeps credential-bearing QML out of the host object tree.
- `services/PluginShellApi.qml`, `PluginRegistryApi.qml`, `PluginBarWidgetRegistryApi.qml`, `PluginAppLibraryApi.qml`, `PluginBarStateApi.qml`, `PluginFirstPartyServiceApi.qml`: the scoped facades injected into third-party plugins (see [[shell-host]] `createScopedPluginShell`).
- `services/BrightnessKeys.qml`, `BackgroundIntro.qml`, `BackgroundSwitch.qml`, `ShutdownCover.qml`: host-owned services wired into `shell.qml`.

## How it works

`PluginRegistry` is created by `shell.qml` and wired with `shellConfigProvider`/`shellConfigMutator`. On `Component.onCompleted` it calls `rescan()` (if `firstPartyDir` set) and `ensureUserDir()` (`mkdir -p ~/.config/omarchy/plugins`). The rescan runs a bash script emitting `===firstparty::N::dir===` / `===thirdparty::N::dir===` frames followed by the manifest's exact lines and `=== EOM ===`, which `parseScanOutput()` parses and validates. First-party and third-party manifests are merged, but third-party plugins can never shadow a first-party id or any `omarchy.*` id. `stampHostCapabilities()` stamps `__hostCapabilities` (first-party declared capabilities; third-party inherits from its `clonedFrom` source).

When `shellConfig` changes, `shell.qml` calls `pluginRegistry.pluginsChanged()` and `_syncServices()`, which reconciles enabled services (instantiating via `ensureService`, destroying disabled ones, moving authentication services in/out of `AuthServiceStore`).

`BarWidgetRegistry` is populated by `shell.qml`'s `syncPluginWidgets()`: each enabled `bar-widget` plugin gets a `Component` compiled from its `barWidget` entry point and registered with metadata (`displayName`, `category`, `allowMultiple`, `defaults`, `schema`, `sourceDir`, `firstParty`). Unplaced widgets keep metadata-only registration so the bar editor still lists them.

`AuthServiceStore` is a plain JS object keyed by plugin id; authentication services are parented to `null` (not `serviceHost`) so no traversable path leads from the host to credentials.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Io`): `Quickshell.env`, `FileView`, `Process`, `StdioCollector`, `SplitParser`
- [[commons-library]] (`Util`): `isPlainObject`, `canonicalWidgetId`, `cloneJson`, `barSections`, `fileUrl`, `shellQuote`, `decodeBase64`, `normalizeLayout*`
- `inotifywait`, `bash`, `pgrep`, `ps`, `kill`, `mkdir`: the rescan script, local-plugin watcher, watcher reaper, and user-dir creation
- `~/.config/omarchy/plugins` dir: third-party plugin install location
- `shellConfigProvider`/`shellConfigMutator`: wired by [[shell-host]] (the registry does not own file IO)

### Build / development
- none (QML/JS interpreted)
- `qmllint` for linting

### Unverified
- Exact Quickshell version requirement

## Connections
- depends on: [[commons-library]] (Util), [[shell-host]] (wires shellConfigProvider/shellConfigMutator, calls pluginsChanged/_syncServices)
- depended on by: [[shell-host]] (PluginRegistry, BarWidgetRegistry, AppLibrary, AuthServiceStore, Plugin*Api facades), and every plugin note (registries + scoped shell facade injected by the host)
- independent of: [[ui-kit]], [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (services files import only QtQuick/Quickshell/Commons, never any plugin or Ui)

## Maturity
- Tests: none found in `services/`
- Docs: `docs/omarchy-shell.md` (Plugin manifest, shell.json sections reference the registry contract); full schema noted as `shell/services/PluginRegistry.qml`
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: `installedPlugins` is reassigned wholesale (not mutated) so bindings re-evaluate; third-party plugins run unsandboxed

## Reuse notes
- `PluginRegistry` (manifest scan + validate + enable/disable/placement) is a reusable plugin-discovery model, but coupled to Quickshell `Process`/`FileView` and the Omarchy shell.json shape
- `BarWidgetRegistry` is a small reusable widget-catalogue pattern
- `AuthServiceStore` is a reusable pattern for keeping credential-bearing objects out of a host's QML tree
