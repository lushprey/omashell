# Issue 5 Investigation Report: Missing External Binaries in Omashell Package

## Executive Summary

The omashell package references **168 unique `omarchy-*` binaries** but only includes **8** in its `bin/` directory. Of the 160 missing binaries:
- **118** exist in the original Omarchy source (`~/Projects/omarchy/bin/`) — these are **critical missing dependencies**
- **42** do not exist in the original Omarchy source — these are **namespace strings, config references, or hint keys** (not actual binaries)

The two binaries specifically mentioned in the issue (`omarchy-hw-display` and `omarchy-theme-bg-boot-intro`) are both **present in the original Omarchy source but missing from the omashell package**.

---

## Detailed Findings

### 1. Binaries Referenced in Omashell (168 total)

All `omarchy-*` strings found via grep across `omashell/shell/`, `omashell/bin/`, and `omashell/config/`.

### 2. Categorization of Missing Binaries

#### ✅ CRITICAL: Missing from omashell but IN original Omarchy (118 binaries)

These are actual executable binaries that omashell code invokes via `Util.execArgv`, `Util.execDetached`, `Quickshell.execDetached`, `Process.command`, or `Connections.command`. They **must** be either bundled in the omashell package or declared as runtime dependencies.

| Binary | Invocation Context | File(s) |
|--------|-------------------|---------|
| `omarchy-hw-display` | `Process.command` (BrightnessKeys), `Util.execArgv` (shell.qml) | `BrightnessKeys.qml:120`, `shell.qml:1827` |
| `omarchy-theme-bg-boot-intro` | `Process.command` (BackgroundIntro, ImagePicker) | `BackgroundIntro.qml:483`, `ImagePicker.qml:398` |
| `omarchy-brightness-display` | `Util.execArgv` (shell.qml, lock), `Process.command` (monitor panel) | `shell.qml:1827`, `Lock/Service.qml:851`, `Panels/monitor/Panel.qml:409` |
| `omarchy-audio-output-volume` | `Util.execArgv` (shell.qml) | `shell.qml:1830` |
| `omarchy-agent` | `Util.execArgv`, `Process.command` | `Agents/Panel.qml` (multiple) |
| `omarchy-agent-account-add` | `Util.execArgv`, `Process.command` | `Agents/Panel.qml` |
| `omarchy-agent-account-remove` | `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-agent-account-rename` | `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-agent-account-use` | `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-agent-instructions` | `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-agent-launcher` | `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-agent-logo` | `Util.execArgv` (in bash -c) | `Agents/Panel.qml` |
| `omarchy-agent-make` | `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-agent-usage-update` | `Util.execArgv` | `Agents/Main.qml`, `Agents/Panel.qml` |
| `omarchy-audio-input-set-default` | `Process.command` | `Panels/audio/Panel.qml` |
| `omarchy-audio-mv7plus` | `Process.command` | `Panels/audio/Panel.qml` |
| `omarchy-audio-output-set-default` | `Process.command` | `Panels/audio/Panel.qml` |
| `omarchy-audio-output-sink` | `Process.command` | `Panels/audio/Panel.qml` |
| `omarchy-audio-sink-availability` | `Process.command` | `Panels/audio/Panel.qml` |
| `omarchy-bar-text-color` | `Process.command` | `Bar.qml` |
| `omarchy-battery-limit` | `Process.command` | `Panels/power/Panel.qml`, `Services/battery/Service.qml` |
| `omarchy-battery-low` | Signal name | `Services/battery/Service.qml` |
| `omarchy-battery-status` | `Process.command` | `Panels/power/Panel.qml` |
| `omarchy-bluetooth` | `Quickshell.execDetached` | `Panels/bluetooth/Panel.qml` |
| `omarchy-bluetooth-power` | (referenced) | — |
| `omarchy-boot-backend` | (referenced) | — |
| `omarchy-boot-sync` | (referenced) | — |
| `omarchy-brightness-keyboard` | `bash -c` command | `Lock/Service.qml:851` |
| `omarchy-camera` | `Process.command` | `Panels/camera/Panel.qml` |
| `omarchy-capture-screenrecording` | `Process.command`, `bar.run` | `Indicators/ScreenRecording.qml` |
| `omarchy-channel-current` | (referenced) | — |
| `omarchy-clipboard-open` | `Quickshell.execDetached` | `Clipboard/Clipboard.qml` |
| `omarchy-clipboard-paste-file` | `Quickshell.execDetached` | `Clipboard/Clipboard.qml` |
| `omarchy-clipboard-paste-text` | `Quickshell.execDetached` | `Clipboard/Clipboard.qml` |
| `omarchy-clipboard-send` | `Process.command` | `Clipboard/Clipboard.qml` |
| `omarchy-cmd-missing` | (referenced) | — |
| `omarchy-cmd-present` | (referenced) | — |
| `omarchy-default-agent` | `Process.command`, `Util.execArgv` | `Agents/Panel.qml` |
| `omarchy-default-browser` | (referenced) | — |
| `omarchy-default-dictation` | (referenced) | — |
| `omarchy-default-editor` | (referenced) | — |
| `omarchy-default-terminal` | (referenced) | — |
| `omarchy-disk-speedtest` | (referenced) | — |
| `omarchy-display-text-size` | (referenced) | — |
| `omarchy-dns` | `Process.command` | `Panels/network/Panel.qml` |
| `omarchy-drive-unlock` | (referenced in comment) | `Polkit/PolkitAgent.qml` |
| `omarchy-font-current` | (referenced) | — |
| `omarchy-font-list` | (referenced) | — |
| `omarchy-font-set` | (referenced in comment) | `Bar.qml`, `Style.qml` |
| `omarchy-hw-laptop-closed` | `bash -c` command | `Polkit/PolkitAgent.qml` |
| `omarchy-hyprland-corners` | (referenced) | — |
| `omarchy-hyprland-focus-app` | `Util.execArgv` | `Notifications/Service.qml` |
| `omarchy-hyprland-monitor-internal-mirror` | (referenced) | — |
| `omarchy-hyprland-monitor-layout` | (referenced) | — |
| `omarchy-hyprland-monitor-resolution` | (referenced) | — |
| `omarchy-hyprland-monitor-rotate` | (referenced) | — |
| `omarchy-hyprland-monitor-scaling` | (referenced) | — |
| `omarchy-hyprland-session-lock-stranded` | `bash -c` command | `Lock/Service.qml` |
| `omarchy-hyprland-window-transparency` | (referenced) | — |
| `omarchy-hyprland-workspace-layout-current` | `Process.command` | `Bar/Widgets/Workspaces.qml`, `Dock/Dock.qml` |
| `omarchy-hyprland-workspace-layout-default` | (referenced) | — |
| `omarchy-hyprland-workspace-layout-toggle` | `Util.execDetached`, `bash -c` | `Bar/Widgets/Workspaces.qml` |
| `omarchy-i18n` | `Util.execDetached` | `ImagePicker/ImagePicker.qml` |
| `omarchy-install-ai-cli` | `bash -c` command | `Agents/Panel.qml` |
| `omarchy-kernel` | (referenced) | — |
| `omarchy-language` | `bash -c` in capture.sh | `Clipboard/capture.sh` |
| `omarchy-launch-browser` | `Util.execArgv` | `Agents/Panel.qml`, `Panels/tailscale/Service.qml` |
| `omarchy-launch-floating-terminal-with-presentation` | `Util.execArgv` (heavily used) | `Agents/Panel.qml`, `Bar/Widgets/SystemUpdate.qml`, etc. |
| `omarchy-launch-screensaver` | `bash -c` command | `Services/idle/Service.qml` |
| `omarchy-launch-tui` | `Util.execArgv` | `Services/AppLibrary.qml` |
| `omarchy-launch-versions` | `Process.command` | `Services/AppLibrary.qml` |
| `omarchy-menu` | `bar.run` | `Dock/AppGrid.qml` |
| `omarchy-menu-emoji-insert` | `Quickshell.execDetached` | `Emojis/Emojis.qml` |
| `omarchy-menu-keybindings` | `Util.execArgv` | `Menu/Menu.qml` |
| `omarchy-menu-timezone` | (referenced) | — |
| `omarchy-models` | `Util.execArgv`, `Process.command` | `Agents/Panel.qml`, `LocalModels/Models.qml` |
| `omarchy-models-launchers` | `Util.execArgv` | `LocalModels/Models.qml` |
| `omarchy-monitor-state` | `Process.command` | `Panels/monitor/Panel.qml` |
| `omarchy-network-band` | `Process.command` | `Panels/network/Panel.qml` |
| `omarchy-network-captive-portal` | `Quickshell.execDetached` | `Panels/network/Panel.qml` |
| `omarchy-network-password` | `Process.command` | `Panels/wifiqr/Panel.qml` |
| `omarchy-network-qr` | `Process.command` | `Panels/wifiqr/Panel.qml` |
| `omarchy-network-speedtest` | (referenced) | — |
| `omarchy-network-status` | `Process.command` | `Panels/network/Panel.qml` |
| `omarchy-network-wifi` | `Quickshell.execDetached`, `Process.command` | `Panels/network/Panel.qml` |
| `omarchy-notification-send` | `Util.execArgv`, `Quickshell.execDetached` | Multiple files |
| `omarchy-osd` | (referenced in comments) | — |
| `omarchy-pkg-missing` | (referenced) | — |
| `omarchy-pkg-present` | (referenced) | — |
| `omarchy-powerprofiles-list` | `Process.command` | `Panels/power/Panel.qml` |
| `omarchy-powerprofiles-set` | `Process.command` | `Panels/power/Panel.qml`, `Services/battery/Service.qml` |
| `omarchy-provision-owner` | (referenced) | — |
| `omarchy-region` | (referenced) | — |
| `omarchy-reminder` | `Quickshell.execDetached`, `Process.command` | `Indicators/Reminder.qml`, `Reminders/ReminderFlow.qml` |
| `omarchy-remove-launcher-entry` | `Process.command` | `Services/AppLibrary.qml` |
| `omarchy-restart-hyprctl` | `bash -c` command | `BackgroundSwitch.qml` |
| `omarchy-runs-hyprsunset` | `bash -c` command | `Services/nightlight/Service.qml` |
| `omarchy-setup-security-fingerprint` | (referenced) | — |
| `omarchy-setup-security-fingerprint-enroll` | (referenced) | — |
| `omarchy-setup-security-passwordless-login` | `Process.command`, `bar.run` | `Indicators/PasswordlessLogin.qml` |
| `omarchy-snapshot` | (referenced) | — |
| `omarchy-sudo-passwordless` | `Process.command` | `Indicators/PasswordlessSudo.qml` |
| `omarchy-system-lock` | `bash -c` command | `Services/idle/Service.qml` |
| `omarchy-system-sleep-lock` | (referenced) | — |
| `omarchy-system-wake` | `bash -c` command | `Lock/Service.qml`, `Services/idle/Service.qml` |
| `omarchy-tailscale-send` | `Quickshell.execDetached` | `Panels/tailscale/Service.qml` |
| `omarchy-theme-bg-next` | (referenced) | — |
| `omarchy-theme-bg-set` | `Util.execArgv`, `Quickshell.execDetached` | `ImagePicker/ImagePicker.qml`, `BackgroundSwitch.qml` |
| `omarchy-theme-bg-switcher` | `Process.command` | `ImagePicker/ImagePicker.qml` |
| `omarchy-theme-remove` | (referenced) | — |
| `omarchy-theme-set` | `Util.execArgv` | `ImagePicker/ImagePicker.qml` |
| `omarchy-theme-switcher` | `Process.command` | `ImagePicker/ImagePicker.qml` |
| `omarchy-toggle-bar` | (referenced in comment) | `Bar.qml` |
| `omarchy-toggle-nightlight` | (referenced in comment) | `Services/nightlight/Service.qml` |
| `omarchy-tray-context-menu` | `Util.execArgv` | `Bar/Widgets/Tray.qml` |
| `omarchy-update` | `bar.run` | `Bar/Widgets/SystemUpdate.qml` |
| `omarchy-update-available` | `Process.command` | `Bar/Widgets/SystemUpdate.qml` |
| `omarchy-weather-icon` | (referenced in comment) | `Panels/weather/Panel.qml` |
| `omarchy-weather-location` | `Process.command` | `Panels/weather/Panel.qml` |
| `omarchy-weather-status` | `bash -c` command | `Panels/weather/BarWidget.qml` |

#### ❓ NOT IN ORIGINAL OMARCHY (42 entries) — Not Actual Binaries

These are **not executable binaries**. They fall into these categories:

| Entry | Actual Type | Evidence |
|-------|-------------|----------|
| `omarchy-bar-drag-ghost` | WLR layer namespace | `Bar.qml:2364` |
| `omarchy-bar-mist` | WLR layer namespace | `Bar.qml:1918` |
| `omarchy-bar-move-ghost` | WLR layer namespace | `Bar.qml:2558` |
| `omarchy-dock-apps` | WLR layer namespace | `AppGrid.qml:194` |
| `omarchy-dock-preview` | WLR layer namespace | `DockMovePreview.qml:30` |
| `omarchy-keyboard-panel` | WLR layer namespace | `KeyboardPanel.qml:144` |
| `omarchy-keyboard-panel-dismiss` | WLR layer namespace | `KeyboardPanel.qml:500` |
| `omarchy-background` | WLR layer namespace | `Background.qml:519`, `BackgroundIntro.qml:376`, `startup-cover.qml:149` |
| `omarchy-restart-cover` | WLR layer namespace | `restart-cover.qml:46` |
| `omarchy-shutdown` | WLR layer namespace | `ShutdownCover.qml:139` |
| `omarchy-remote-screen-share` | Hyprland window rule name | `Services/remote-session/Service.qml:31` |
| `omarchy-clipboard` | WLR layer namespace | `Clipboard/Clipboard.qml:536` |
| `omarchy-emojis` | WLR layer namespace | `Emojis/Emojis.qml:170` |
| `omarchy-image-selector` | WLR layer namespace | `ImagePicker/ImagePicker.qml:813` |
| `omarchy-lock-preview` | WLR layer namespace | `Lock/Service.qml:569` |
| `omarchy-fingerprint` | WLR layer namespace | `Panels/fingerprint/Panel.qml:108` |
| `omarchy-notifications` | WLR layer namespace | `Notifications/Service.qml:1612` |
| `omarchy-reminders` | WLR layer namespace | `Reminders/ReminderFlow.qml:99` |
| `omarchy-polkit` | WLR layer namespace | `Polkit/PolkitAgent.qml:425` |
| `omarchy-speed-test` | Layer namespace property | `Ui/SpeedTestOverlay.qml:29` |
| `omarchy-screensaver` | pkill pattern | `Services/idle/Service.qml:324` |
| `omarchy-shell-` | IPC socket path prefix | `shell.qml` |
| `omarchy-splash-progress` | File path (`/run/omarchy-splash-progress`) | `startup-cover.qml:85` |
| `omarchy-splash-scale` | File path (`/run/omarchy-splash-scale`) | `startup-cover.qml:93` |
| `omarchy-battery` | Service reloadableId | `Services/battery/Service.qml:38` |
| `omarchy-battery-low` | Signal name | `Services/battery/Service.qml:99` |
| `omarchy-terminal` | Desktop entry ID | `Dock/DockModel.js:139` |
| `omarchy-browser` | Desktop entry ID | `Dock/DockModel.js:140` |
| `omarchy-lock-fingerprint` | PAM config file (`/etc/pam.d/omarchy-lock-fingerprint`) | `Lock/Service.qml:814, 950` |
| `omarchy-lock-password` | PAM config file (`/etc/pam.d/omarchy-lock-password`) | `Lock/Service.qml:601, 950` |
| `omarchy-menu-packages` | Cache directory path | `Menu/MenuModel.js:555` |
| `omarchy-tzupdate` | sudoers.d file | `Panels/elsewhen/Model.js:423` |
| `omarchy-platform` | Directory path (`/usr/share/omarchy-platform/`) | `Bar.qml:775`, `AudioNodes.qml:36` |
| `omarchy-notifications-state` | Process command arg | `Notifications/Service.qml:1420` |
| `omarchy-action` | Notification app name hint | `Notifications/Delivery.js:13`, `Icons.js`, `Markup.js`, `Security.js`, `Store.js`, `Toast.qml` |
| `omarchy-actions` | Notification hint key | `Notifications/Security.js:72`, `Store.js:39` |
| `omarchy-exec-argv` | Notification hint key | `Notifications/Security.js:50`, `Store.js:38` |
| `omarchy-glyph` | Notification hint key | `Notifications/Security.js:93`, `Store.js:47` |
| `omarchy-plain-body` | Notification hint key | `Notifications/Store.js:34` |
| `omarchy-sticky` | Notification hint key | `Notifications/Store.js:51` |
| `omarchy-local-ai` | Comment reference (model installer) | `LocalModels/Models.qml:249` |
| `omarchy-image-selector` | WLR layer namespace | (already listed) |

#### ⚠️ SPECIAL CASE: `omarchy-clipboard-prune` and `omarchy-clipboard-init`

These **are invoked as commands** (`Process.command` in `Clipboard.qml:106, 450`) but **do not exist** in the original Omarchy `bin/` directory. The original Omarchy shell has related scripts:
- `shell/plugins/clipboard/capture.sh`
- `shell/plugins/clipboard/persist.sh`
- `shell/plugins/clipboard/sweep.sh`

These two binaries appear to be **missing from the upstream Omarchy source** but are expected by the omashell code. They need to be either:
1. Added to the omashell package as new binaries
2. Implemented as shell scripts in the omashell shell plugins
3. The omashell code refactored to use the existing `capture.sh`/`persist.sh`/`sweep.sh` scripts

---

## Current Omashell Package Binaries (8)

| Binary in Package | Original Name | Status |
|-------------------|---------------|--------|
| `omarchy-bar` | `omarchy-bar` | ✅ Bundled |
| `omarchy-dock` | `omarchy-dock` | ✅ Bundled |
| `omarchy-launch-shell` | `omarchy-launch-shell` | ✅ Bundled |
| `omarchy-menu-keybindings` | `omarchy-menu-keybindings` | ✅ Bundled |
| `omarchy-notification-send` | `omarchy-notification-send` | ✅ Bundled |
| `omarchy-restart-shell` | `omarchy-restart-shell` | ✅ Bundled |
| `omarchy-shell` | `omarchy-shell` | ✅ Bundled |
| `omarchy-shell-config` | `omarchy-shell-config` | ✅ Bundled |

---

## Recommendations

### 1. Immediate Action Required: Bundle Critical Binaries

The **118 critical missing binaries** that exist in the original Omarchy source must be made available. Options:

**Option A: Bundle all in omashell package (Recommended)**
- Copy all 118 binaries from `~/Projects/omarchy/bin/` to `~/Projects/omashell/omashell/bin/`
- Update package installation to include them
- Pros: Self-contained, no external dependencies, guaranteed compatibility
- Cons: Larger package size, maintenance burden when upstream updates

**Option B: Declare as runtime dependencies on `omarchy` package**
- Add `depends=('omarchy')` to PKGBUILD
- Ensure `OMARCHY_PATH` environment variable points to `/usr/lib/omarchy` or similar
- Pros: Smaller package, automatic updates with upstream
- Cons: Requires Omarchy to be installed separately, version skew risk

**Option C: Hybrid approach (Recommended for now)**
- Bundle the **core shell binaries** that are tightly coupled to omashell's QML code
- Declare dependency on `omarchy` for the **utility binaries** (agents, network, power, etc.)
- Core binaries to bundle: `omarchy-hw-display`, `omarchy-theme-bg-boot-intro`, `omarchy-brightness-display`, `omarchy-audio-output-volume`, `omarchy-bar-text-color`, `omarchy-dock`, `omarchy-bar`, `omarchy-shell`, `omarchy-notification-send`, `omarchy-menu-keybindings`, `omarchy-launch-shell`, `omarchy-restart-shell`, `omarchy-shell-config`, `omarchy-clipboard-*`, `omarchy-tray-context-menu`, `omarchy-toggle-nightlight`, `omarchy-toggle-bar`

### 2. Handle the Two Missing Clipboard Binaries

`omarchy-clipboard-prune` and `omarchy-clipboard-init` are **invoked as commands but missing from upstream**. 

**Recommendation:** Implement them as shell scripts in `omashell/shell/plugins/clipboard/` and install to `omashell/bin/`. They can wrap or replace the existing `capture.sh`/`persist.sh`/`sweep.sh` logic.

### 3. Ignore the 42 Non-Binary Entries

The 42 entries categorized as "NOT IN ORIGINAL OMARCHY" are **not binaries** — they are:
- WLR layer shell namespaces (19)
- Config/file paths (7)
- Notification hint keys (6)
- Service IDs/signal names (4)
- Desktop entry IDs (2)
- Comment references (2)

**No action needed** for these — they are correctly referenced as strings.

### 4. Specific Fix for Issue 5 (The Two Reported Binaries)

| Binary | Location in Original | Action |
|--------|---------------------|--------|
| `omarchy-hw-display` | `~/Projects/omarchy/bin/omarchy-hw-display` | **Must bundle** — used by `BrightnessKeys.qml` and `shell.qml` for hardware brightness control |
| `omarchy-theme-bg-boot-intro` | `~/Projects/omarchy/bin/omarchy-theme-bg-boot-intro` | **Must bundle** — used by `BackgroundIntro.qml` and `ImagePicker.qml` for boot background intro |

Both are **critical for core functionality** (brightness keys and background intro animation) and have no fallback.

---

## Verification Commands

```bash
# Verify binaries exist in original Omarchy
ls -la ~/Projects/omarchy/bin/omarchy-hw-display ~/Projects/omarchy/bin/omarchy-theme-bg-boot-intro

# Check current omashell package binaries
ls -la ~/Projects/omashell/omashell/bin/

# Count referenced vs bundled
grep -rhoE 'omarchy-[a-z0-9-]+' ~/Projects/omashell/omashell/shell/ | sort -u | wc -l
ls ~/Projects/omashell/omashell/bin/ | grep -c '^omarchy-'
```

---

## Next Steps

1. **Decision needed**: Choose bundling strategy (Option A, B, or C)
2. **If bundling**: Copy 118 binaries from `~/Projects/omarchy/bin/` to `~/Projects/omashell/omashell/bin/`
3. **Implement missing clipboard binaries**: Create `omarchy-clipboard-prune` and `omarchy-clipboard-init` scripts
4. **Update PKGBUILD**: Ensure all bundled binaries are installed
5. **Test**: Launch omashell and verify no "command not found" warnings in quickshell logs

---

## Appendix: Full List of 118 Critical Missing Binaries

```
omarchy-agent
omarchy-agent-account-add
omarchy-agent-account-remove
omarchy-agent-account-rename
omarchy-agent-account-use
omarchy-agent-instructions
omarchy-agent-launcher
omarchy-agent-logo
omarchy-agent-make
omarchy-agent-usage-update
omarchy-audio-input-set-default
omarchy-audio-mv7plus
omarchy-audio-output-set-default
omarchy-audio-output-sink
omarchy-audio-output-volume
omarchy-audio-sink-availability
omarchy-bar-text-color
omarchy-battery-limit
omarchy-battery-low
omarchy-battery-status
omarchy-bluetooth
omarchy-bluetooth-power
omarchy-boot-backend
omarchy-boot-sync
omarchy-brightness-display
omarchy-brightness-keyboard
omarchy-camera
omarchy-capture-screenrecording
omarchy-channel-current
omarchy-clipboard-open
omarchy-clipboard-paste-file
omarchy-clipboard-paste-text
omarchy-clipboard-send
omarchy-cmd-missing
omarchy-cmd-present
omarchy-default-agent
omarchy-default-browser
omarchy-default-dictation
omarchy-default-editor
omarchy-default-terminal
omarchy-disk-speedtest
omarchy-display-text-size
omarchy-dns
omarchy-drive-unlock
omarchy-font-current
omarchy-font-list
omarchy-font-set
omarchy-hw-display
omarchy-hw-laptop-closed
omarchy-hyprland-corners
omarchy-hyprland-focus-app
omarchy-hyprland-monitor-internal-mirror
omarchy-hyprland-monitor-layout
omarchy-hyprland-monitor-resolution
omarchy-hyprland-monitor-rotate
omarchy-hyprland-monitor-scaling
omarchy-hyprland-session-lock-stranded
omarchy-hyprland-window-transparency
omarchy-hyprland-workspace-layout-current
omarchy-hyprland-workspace-layout-default
omarchy-hyprland-workspace-layout-toggle
omarchy-i18n
omarchy-install-ai-cli
omarchy-kernel
omarchy-language
omarchy-launch-browser
omarchy-launch-floating-terminal-with-presentation
omarchy-launch-screensaver
omarchy-launch-tui
omarchy-launch-versions
omarchy-menu
omarchy-menu-emoji-insert
omarchy-menu-timezone
omarchy-models
omarchy-models-launchers
omarchy-monitor-state
omarchy-network-band
omarchy-network-captive-portal
omarchy-network-password
omarchy-network-qr
omarchy-network-speedtest
omarchy-network-status
omarchy-network-wifi
omarchy-notification-send
omarchy-osd
omarchy-pkg-missing
omarchy-pkg-present
omarchy-powerprofiles-list
omarchy-powerprofiles-set
omarchy-provision-owner
omarchy-region
omarchy-reminder
omarchy-remove-launcher-entry
omarchy-restart-hyprctl
omarchy-runs-hyprsunset
omarchy-setup-security-fingerprint
omarchy-setup-security-fingerprint-enroll
omarchy-setup-security-passwordless-login
omarchy-snapshot
omarchy-sudo-passwordless
omarchy-system-lock
omarchy-system-sleep-lock
omarchy-system-wake
omarchy-tailscale-send
omarchy-theme-bg-boot-intro
omarchy-theme-bg-next
omarchy-theme-bg-set
omarchy-theme-bg-switcher
omarchy-theme-remove
omarchy-theme-set
omarchy-theme-switcher
omarchy-toggle-bar
omarchy-toggle-nightlight
omarchy-tray-context-menu
omarchy-update
omarchy-update-available
omarchy-weather-icon
omarchy-weather-location
omarchy-weather-status
```