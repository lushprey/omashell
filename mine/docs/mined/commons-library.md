---
type: component
source: /home/march/Projects/omarchy/shell/Commons/
scope: Commons/ shared library
studied: 2025-12-05
---

# commons library

## Purpose

The shared QML/JS library (`qs.Commons` module) used by the shell host and every plugin. It provides stateless utilities (`Util`), the theme palette (`Color`), structural/state/motion tokens (`Style`), the IPC handler registry (`IpcRegistry` + `ShellIpc`), i18n (`I18n`/`Translations`), input/device state, audio nodes, watched files, and a `Border` helper — everything a plugin needs to render and behave consistently with the shell theme.

## Public surface (per `Commons/qmldir`)

Singletons:
- `AudioNodes` (`AudioNodes.qml`)
- `Border` (`Border.qml`) — border-spec helpers for QML surfaces
- `Color` (`Color.qml`) — palette (`foreground`, `background`, `accent`, `urgent`, …) and per-surface roles (`bar.*`, `popups.*`, `tooltip.*`, `notifications.*`, `menu.*`, `polkit.*`, `lock.*`, `imagePicker.*`); loads `colors.toml`/`shell.toml`
- `I18n` (`I18n.qml`) — language/right-to-left helpers
- `InputDevices` (`InputDevices.qml`)
- `InputMethodState` (`InputMethodState.qml`)
- `IpcRegistry` (`IpcRegistry.qml`) — registry of `IpcHandler`s; first live enabled handler per target leads
- `Style` (`Style.qml`) — corner radius, gaps, state tokens, spacing, typography scale, bar dimensions, motion durations/easing
- `UntypedInput` (`UntypedInput.qml`)
- `Util` (`Util.qml`) — pure helper functions (see below)
- `WatchedFile` (`WatchedFile.qml`) — synchronous file text with change watching

Non-singletons:
- `ShellIpc` (`ShellIpc.qml`) — an `IpcHandler` the shell answers over its own socket; registers with `IpcRegistry`
- `Translations` (`Translations.qml`)

Key `Util` functions: `itemContainsPoint`, `clamp`, `wheelSteps`, `mix`, `alpha`, `luminance`, `fileUrl`, `shellQuote`, `execDetached`, `execArgv` (argv vector run via `exec "$@"` — no shell re-tokenization), `isPlainObject`, `canonicalWidgetId`, `decodeBase64`, `cloneJson`, `parseModuleJson` (waybar-style JSON), `readingKey`/`editsFilter`/`editedFilter` (filter-input key handling), `normalizeLayoutEntry`/`normalizeLayoutSection`/`normalizeLayout`, `barSections` (`["left","centerBegin","center","centerEnd","right","tray"]`).

## How it works

All Commons singletons are declared `pragma Singleton` and registered in `qmldir` under `qs.Commons`. Plugins import `import qs.Commons` and `import qs.Commons as Commons`; per `omarchy-shell.md`, the palette singleton must be qualified (`Commons.Color`) because Qt 6.12 introduces its own `Color` type; `Style`, `Util`, `Border` can stay unqualified.

`Color` reads theme values from a flat `shellValues` dictionary (`"section.key" → raw string`); reassigning the whole property triggers surface re-evaluation. `pick(key, fallback)` / `pickAlpha(key, fallback)` read a surface token or fall back to the foundational palette.

`Style` holds state-token vocabulary (`normal`, `hover-cursor`, `selected`, `focus`) with color/fill-alpha/border tokens, plus typography derived from `[font] base-size`, spacing scaled by `[spacing] scale`, bar dimensions, and `Style.duration(ms)` (returns 0 when animations are off) and `Style.easeOut`.

`IpcRegistry` keeps a `handlers` list and a bumped `revision`; `leads(handler)` returns true only for the first registered enabled handler for a given target, so per-monitor bar-widget copies don't all answer IPC. `ShellIpc` is an `IpcHandler` that registers itself and answers `call(target, method, args)` against the handler's declared functions (argument count must match).

`WatchedFile` uses two `FileView`s (a reader and a watcher) on the same path so reads are synchronous and changes aren't lost between reload and re-watch.

`Util.execArgv` runs an argv vector via `bash -lc 'exec "$@"' "bash"` so untrusted data stays literal; `MALLOC_CONF` is scrubbed so jemalloc settings don't propagate into launched apps.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Io`, `Quickshell.Hyprland`): `Quickshell.env`, `Quickshell.execDetached`, `Quickshell.screens`, `FileView`, `Process`, `Socket`, `SplitParser`, `TextMetrics`
- [[commons-library]] internal: `Util` reads `I18n.rightToLeft`; `Style` reads `Util` and `Color`; `Color` reads `Util`

### Build / development
- none (QML is interpreted)
- `qmllint` for linting (`.qmllint.ini` at `shell/.qmllint.ini`)

### Unverified
- None significant; all Commons files were read

## Connections
- depends on: (within Commons only) `Util` → [[commons-library]] (`I18n`); `Style` → `Util`, `Color`; `Color` → `Util`; `ShellIpc` → `IpcRegistry`; `IpcRegistry` ↔ `ShellIpc`
- depended on by: [[shell-host]], [[services-layer]], [[ui-kit]], and every plugin note ([[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]])
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (checked imports: Commons files import only QtQuick/Quickshell and each other within Commons, never any plugin or shell.qml)

## Maturity
- Tests: none found in `Commons/`
- Docs: `docs/omarchy-shell.md` (Theme tokens, Interactive states, Spacing, Typography, Bar size sections) and `docs/theming.md`
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: `Color`/`Style` bindings re-evaluate only when `shellValues`/`styleOverrides` is reassigned wholesale, not mutated in place

## Reuse notes
- `Util`, `Color`, `Style`, `WatchedFile` are the most liftable pieces: pure/singleton, no plugin or host coupling
- `IpcRegistry` + `ShellIpc` are reusable as a small in-process IPC registry, but tied to Quickshell's `IpcHandler`/`SocketServer`
