---
type: component
source: /home/march/Projects/omarchy/shell/plugins/agents/
scope: AI agents plugin
studied: 2025-12-05
---

# plugin agents

## Purpose

The AI agent panel (`omarchy.agents`, kind `bar-widget`). A panel surfacing multiple AI agents (Claude, Codex, Copilot, Cursor, Grok, Kimi, Fireworks, Minimax, Alibaba, DeepSeek, Devin, Hermes, Kimchi, Local, BFL, Ace-Step, Agy, etc. — one SVG asset per agent) within the Omarchy shell.

## Public surface

- `Agent.qml` (`Agent`): single agent item
- `Main.qml` (`Main`): agent list/main view
- `Panel.qml` (`Panel`): agents panel (bar-widget entry point)
- `assets/*.svg`: agent icons

## How it works

A first-party `bar-widget` plugin registered in `BarWidgetRegistry`. Its panel UI lists agents, each with an SVG asset. Summoned/toggled through the shell like other bar-widget panels (via `shell.summon`/`hide`/`toggle` routed to the bar, since `isBarWidgetPanelPlugin` — agents has only the `bar-widget` kind, no panel/overlay/menu kind). Receives `shell`, `manifest`, `omarchyPath`, registries via host injection.

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- [[commons-library]] (`Commons.Style`, `Commons.Color`, `Commons.Util`): theming, helpers
- [[ui-kit]] (`BarWidget`, `Panel`, `Button`, …): panel controls
- [[shell-host]]: bar surface + `summon`/`hide`/`toggle` routing, `BarWidgetRegistry`
- [[services-layer]] (`BarWidgetRegistry`): widget registration

### Build / development
- none (QML interpreted); `qmllint` for linting

### Unverified
- Agent backend / how agents are actually invoked (read directory listing only)

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]], [[services-layer]]
- depended on by: [[shell-host]] (bar widget)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-image-picker]], [[plugin-media]], [[other-plugins]] (agents files import only QtQuick/Commons/Ui)

## Maturity
- Tests: none found in `plugins/agents/`
- Docs: `docs/omarchy-shell.md` (not specifically); `manual/`
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: agent invocation mechanism not determined from files read

## Reuse notes
- `Agent`/`Main`/`Panel` is a reusable agent-list panel pattern, coupled to Omathy theming and bar-widget contract
