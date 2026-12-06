---
type: component
source: /home/march/Projects/omarchy/shell/plugins/panels/clock/
scope: clock bar widget + calendar panel
studied: 2025-12-05
---

# plugin clock

## Purpose

The clock bar widget (`omarchy.clock`, kind `bar-widget`): a date/time label for the bar that also hosts a calendar popup. Left click reveals the calendar, right click cycles label formats, middle click opens the timezone picker. The label ticks on a Qt timer keyed to `CLOCK_MONOTONIC`, so after resume/timezone change it shows stale time until the next whole-minute (whole-second with seconds format) tick; `omarchy-clock-resync.timer` closes that gap via `omarchy-shell -q omarchy.clock resync`.

## Public surface

- `BarWidget.qml` (`root`): extends `BarWidget`; `moduleName: "omarchy.clock"`; properties `configuredFormat`, `configuredAltFormat`, `formatRing`, `activeFormat`, `showsSeconds`, `displayText`, `verticalLines`; functions `refresh()`, `resync()`, `cycleFormat()`, `open()`, `close()`
- `Model.js` (`Model`): `clockFormatRing`, `clockFormats`, `clockNeedsSeconds`, `nextClockFormat`, `isoWeekLiteral`
- `Panel.qml` (`Panel`): the calendar popup (loaded via `panelLoader`), with `open()`/`close()`/`refresh()`/`resync()`
- `BarWidget.qml` also exposes `open()`/`close()`/`opened` (shape contract for `Bar.findPanelWidget`) and `setting(name, fallback)` for inline shell.json settings (`format`, `verticalFormat`, …)

## How it works

A first-party bar widget registered in `BarWidgetRegistry` with default section `center`. Its Qt timer drives `displayDate = new Date()` on each tick; `showsSeconds` gates whether a seconds-paying format repaints every second. `formatted(date)` localizes day/month/week via `I18n.formatLocale` and `I18n.formatNumber` (Omathy language, not system locale). `cycleFormat()` walks `formatRing`, writes the new format to `root.settings`, and persists through `root.bar.shell.updateEntryInline(root.moduleName, entry)` — applied locally first so the label changes on the click itself.

The calendar popup is a separate `Panel` loaded by `panelLoader`; `open()`/`close()` delegate to `panelLoader.item`. `resync()` re-reads the time and arms the next tick from now without disturbing a browsed calendar month (unlike `refresh()`).

The `omarchy-clock-resync.timer` (systemd user, `OnClockChange=yes`/`OnTimezoneChange=yes` via a `timerfd` with `TFD_TIMER_CANCEL_ON_SET`) runs `omarchy-shell -q omarchy.clock resync` on resume/NTP-step/timezone change, so no process or poll is needed.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.I18n`, `Commons.Util`): tokens, palette, locale/number formatting
- [[ui-kit]] (`BarWidget`, `Panel`): bar widget base + calendar popup
- [[shell-host]]: bar surface, `updateEntryInline`, `summon`/`hide` for the calendar, `resync` IPC target (`omarchy.clock`)
- [[services-layer]] (`BarWidgetRegistry`): widget registration
- systemd user (`omarchy-clock-resync.timer`/`service`): resync on resume/timezone change

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Full clock format ring contents (read header of BarWidget.qml and Model.js references only)

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]], [[services-layer]]
- depended on by: [[shell-host]] (bar widget in default layout), `omarchy-clock-resync.timer` (external, out of scope)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (clock files import only QtQuick/Commons/Ui and Model.js)

## Maturity
- Tests: none found in `plugins/panels/clock/`
- Docs: `docs/omarchy-shell.md` (Keeping the clock current, shell.json clock format)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: label can be up to a minute stale after resume/timezone change without the resync timer

## Reuse notes
- `BarWidget.qml` + `Model.js` + calendar `Panel` is a reusable dated-label-with-popup bar widget pattern, coupled to Omathy bar sections and theming
