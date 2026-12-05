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

### Automatic installer

> **Note:** Replace `your-repo` in the URLs below with your fork or the upstream repository.

Install omashell in one line:

```bash
curl -fsSL https://raw.githubusercontent.com/your-repo/omashell/main/install.sh | bash
```

Or download and run it manually:

```bash
curl -fsSL https://raw.githubusercontent.com/your-repo/omashell/main/install.sh -o install.sh
bash install.sh
```

The installer is idempotent — safe to re-run. It installs omashell to `/opt/omashell/` (overridable with `OMASHELL_PATH`) and exposes the `bin/` directory on PATH by creating symlinks in `/usr/local/bin/` (one per executable in `bin/`). It does not use `/etc/profile.d/omashell.sh`.

### Packages and dependencies installed

The installer installs these system packages, depending on your distribution family:

| Package | Purpose |
|---------|---------|
| `quickshell` | Quickshell runtime (QML shell) |
| `qt6-base`, `qt6-declarative`, `qt6-wayland` | Qt 6 libraries |
| `hyprland` | Hyprland compositor |
| `uwsm` | Session launcher |
| `wireplumber` | PipeWire session manager |
| `wl-clipboard` | Wayland clipboard tools |
| `grim`, `slurp` | Screenshot / region selection |
| `jq` | JSON processing |
| `pamixer`, `brightnessctl` | Audio / backlight control |
| `xdg-desktop-portal-hyprland` | XDG desktop portal for Hyprland |
| `socat` | Socket relay (used by IPC) |

Per distro family:

- **Arch / Manjaro / EndeavourOS / Garuda / Artix:** `pacman -Sy --needed quickshell qt6-base qt6-declarative qt6-wayland hyprland uwsm wireplumber wl-clipboard grim slurp jq pamixer brightnessctl xdg-desktop-portal-hyprland socat`
- **Fedora / RHEL / CentOS / Rocky / AlmaLinux / Nobara:** `dnf install qt6-qtbase qt6-qtdeclarative qt6-qtwayland quickshell hyprland uwsm wireplumber wl-clipboard grim slurp jq pamixer brightnessctl xdg-desktop-portal-hyprland socat` (note: `quickshell` may require a COPR repo)
- **Debian / Ubuntu / Mint / Pop / Elementary / Zorin:** `apt install qt6-base-dev qt6-declarative qt6-wayland quickshell hyprland uwsm wireplumber wl-clipboard grim slurp jq pamixer brightnessctl xdg-desktop-portal-hyprland socat` (note: `quickshell` may not be in official repos)

You need `sudo` (or root) for system package installation and writing to `/opt/omashell/` and `/usr/local/bin`.

### Compile / build from source

omashell is a QML + shell script package, so there is no traditional compilation step for omashell itself. To run it from a source checkout without the installer:

```bash
# Clone the repository (replace your-repo with your fork or the upstream repository)
git clone https://github.com/your-repo/omashell.git
cd omashell

# Install the dependencies listed above for your distro (manually or via install.sh)

# Point omashell at the checkout and launch
# OMASHELL_PATH must point to the nested inner package directory (the one containing shell/, bin/, config/)
# After `git clone` + `cd omashell`, the correct path is `$PWD/omashell`, NOT `$PWD`
export OMASHELL_PATH="$PWD/omashell"
quickshell -n -p "$OMASHELL_PATH/shell"
```

If you need to build `quickshell` itself from source (when it is not packaged for your distro), build and install Quickshell first, then run the commands above.

The shell expects a Hyprland compositor and the Quickshell runtime.

## Development

To run the shell from a development checkout:

```bash
# OMASHELL_PATH must point to the nested inner package directory (the one containing shell/, bin/, config/)
# If your checkout is at /path/to/omashell (git clone root), the correct path is /path/to/omashell/omashell
export OMASHELL_PATH=/path/to/omashell/omashell
quickshell -n -p "$OMASHELL_PATH/shell"
```