# omashell

The omashell package provides the Quickshell-based desktop shell for Omarchy-derived distributions. It is a standalone, independent package with no dependency on the Omarchy repository at runtime.

## Package Structure

```
omashell/
├── bin/
│   ├── omashell                      # IPC client for the running shell
│   ├── omashell-launch-shell         # Launch the shell under systemd-cat
│   ├── omashell-restart-shell        # Restart the shell gracefully
│   ├── omashell-refresh-shell        # Reset shell.json to defaults
│   ├── omashell-shell-config         # Shared helpers for shell.json (source only)
│   ├── omashell-notification-send    # Send desktop notifications
│   ├── omashell-dock                 # Configure the app dock
│   ├── omashell-bar                  # Configure the bar and widgets
│   ├── omashell-menu-keybindings     # Display Hyprland keybindings menu
│   └── omarchy-*                     # Compatibility wrappers (delegates to omashell-*)
├── shell/
│   ├── shell.qml                     # Main shell entry point (reads OMASHELL_PATH)
│   ├── startup-cover.qml             # First-login startup cover
│   ├── restart-cover.qml             # Restart transition cover
│   ├── Commons/                      # Shared QML utilities
│   ├── Ui/                           # UI components
│   ├── plugins/                      # First-party plugins (bar, panels, services)
│   └── services/                     # Service implementations
└── config/omarchy/
    └── shell.json                    # Fallback default configuration
```

## Configuration

The shell reads its configuration from:

1. **OMASHELL_PATH** (primary) — set by the session environment (uwsm)
2. **OMARCHY_PATH** (fallback) — for compatibility during transition

User configuration is stored at `~/.config/omashell/shell.json`.

Defaults are loaded from `$OMASHELL_PATH/config/omarchy/shell.json` (or the fallback path).

## Compatibility

The `omarchy-*` wrappers in `bin/` delegate to their `omashell-*` counterparts, allowing existing scripts and muscle memory to work unchanged during migration.

## Installation

This package is installed to `/opt/omashell/` by the omashell installer. The `bin/` directory is exposed on PATH via `/etc/profile.d/omashell.sh`.

## Development

To run the shell from a development checkout:

```bash
export OMASHELL_PATH=/path/to/omashell
quickshell -n -p "$OMASHELL_PATH/shell"
```

The shell expects a Hyprland compositor and the Quickshell runtime.