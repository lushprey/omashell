---
type: component
source: /home/march/Projects/omarchy/shell/plugins/image-picker/
scope: image picker overlay plugin
studied: 2025-12-05
---

# plugin image picker

## Purpose

The image-picker overlay (`omarchy.image-picker`, kind `overlay`, `keepLoaded: true`). A fullscreen image-grid selector used by `omarchy-menu-images` (wallpaper picker), `omarchy-theme-switcher` (theme picker), and any caller that wants to present a directory of images with previews.

## Public surface

- `ImagePicker.qml`: the picker UI (overlay entry point)
- `ImagePickerModel.js` (`ImagePickerModel`): image list model
- `PreviewHold.qml`: preview interaction
- Two drive paths:
  1. Shell-level summon: `omarchy-shell shell summon omarchy.image-picker '<jsonPayload>'` — payload: `imageDirs`, `imageRows`, `selectedImage`, `selectionFile`, `doneFile`, `showLabels`, `filterable`
  2. Direct IPC target `image-selector` (`shell/shell.qml` `ShellIpc`): `open(imageDirs, imageRowsB64, selectedImage, selectionFile, doneFile, showLabels, filterable)`, `preload(...)`, `cancel(doneFile)`, `ping()` — `imageRowsB64` is base64 so embedded newlines/tabs survive bash argv

## How it works

A `keepLoaded` overlay, so its layer-shell window survives between summons within a session. The selection round-trip is file-based: the caller creates a private `mktemp -d` for `selection_file` and `done_file`, passes the paths, and polls `done_file`; the plugin writes the chosen path into `selection_file` and touches `done_file`; `cancel` IPC clears without writing.

Rendering: only the slices that fit on screen plus one prefetch slice per side are rendered, capped at 33 cards; overlapping delegates are preserved during navigation; images are decoded asynchronously at card size; the selected preview loads before its neighbors. Lazy thumbnail prep runs below normal CPU/IO priority in one shared worker pool per image list (one worker on single/dual-core, at most two on larger); opening/navigating doesn't wait for the queue.

Colors come from the central `Commons.Color` theme singleton; no per-call override. `ShellIpc` target `image-selector` is answered by `shell.qml` (first live handler per target).

## Dependencies

### Use / runtime
- QtQuick / Qt 6 (QML)
- Quickshell (`Quickshell`, `Quickshell.Wayland`): layer-shell window, screens
- [[commons-library]] (`Commons.Color`, `Commons.Style`, `Commons.Util`): palette, tokens, `decodeBase64`
- [[ui-kit]] (`OverlayWindow`, `SizedImage`, …): overlay surface
- [[shell-host]]: overlay Loader + `summon`/`hide`, `image-selector` IPC target, `keepLoaded` retention

### Build / development
- none (QML/JS interpreted); `qmllint` for linting

### Unverified
- Worker pool / card count details (read README summary only)

## Connections
- depends on: [[shell-host]], [[commons-library]], [[ui-kit]]
- depended on by: [[shell-host]] (`image-selector` IPC target), external callers (`omarchy-menu-images`, `omarchy-theme-switcher` — out of scope)
- independent of: [[plugin-bar]], [[plugin-notifications]], [[plugin-osd]], [[plugin-clock]], [[plugin-lock]], [[plugin-dock]], [[plugin-menu]], [[plugin-media]], [[plugin-agents]], [[other-plugins]] (image-picker files import only QtQuick/Quickshell/Commons/Ui and ImagePickerModel.js)

## Maturity
- Tests: none found in `plugins/image-picker/`
- Docs: `docs/omarchy-shell.md` (Image picker section)
- Activity: actively developed
- License: MIT (repo root)
- Known limitations: selection round-trip remains file-based (poll `done_file`); colors from theme singleton only, no per-call override

## Reuse notes
- `ImagePicker` + `ImagePickerModel` is a reusable image-grid overlay, coupled to Quickshell layer-shell and Omathy theming
