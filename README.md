# Omashell

A fan-made, standalone package that brings the **Omarchy shell** experience to
any Arch Linux installation, installed via a `curl` installer and removable
cleanly without leaving leftovers.

> **Fan-made project.** Omashell is an unofficial, fan-made extraction of the
Omarchy shell. It is **not affiliated with or endorsed by the Omarchy
project**. Upstream Omarchy remains the property of its authors and is licensed
under the MIT license; see `NOTICE` and `LICENSE`.

## What it is

Omashell installs the Omarchy shell runtime — the Quickshell configuration with
its widgets, plugins, services and shell-management commands (`omarchy-shell`,
`omarchy-launch-shell`, `omarchy-restart-shell`, `omarchy-bar`,
`omarchy-plugin-enable/disable`, …) — on a vanilla Arch system, without
modifying any upstream Omarchy code.

It is **Hyprland-only** for the shell itself (Quickshell + Hyprland are hard
dependencies of the upstream shell), but the installer never forces system
utilities, preinstalled apps, or a session manager on you.

## What it installs

| Where | What |
|-------|------|
| `/usr/share/omarshell` | The Omarchy shell tree: `bin/`, `default/`, `shell/`, `config/`, `icons/`, `themes/` |
| `/usr/bin/omarchy-*` | The shell-management commands |
| `/etc/omarshell.conf` | `OMARCHY_PATH=/usr/share/omarshell` |
| `/etc/profile.d/omarshell.sh` | Exports `OMARCHY_PATH` and adds the commands to `PATH` for login/interactive shells |
| `/etc/environment.d/omarshell.conf` | `OMARCHY_PATH` for systemd user sessions |

`OMARCHY_PATH` is the key environment variable: every shell command reads it to
find `shell/shell.qml`, `config/omarchy/shell.json`, `default/`, `themes/`, etc.

The installer does **not** touch your `~/.config` files. User configuration
(`~/.config/omarchy/shell.json`, plugins, themes, toggles) is left entirely to
you.

## Install

Run as root on Arch Linux:

```sh
curl -fsSL https://example.com/omashell/install.sh | sudo sh
```

Replace the URL with the actual installer location. From a local checkout:

<<<<<<< HEAD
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
curl -fsSL https://raw.githubusercontent.com/lushprey/omashell/master/install.sh | bash
=======
```sh
cd Projects/omashell
sudo ./install.sh
>>>>>>> cc5aa7a (remade project)
```

Then open a new login shell (or `source /etc/profile.d/omarshell.sh`) and test:

<<<<<<< HEAD
```bash
curl -fsSL https://raw.githubusercontent.com/lushprey/omashell/master/install.sh -o install.sh
bash install.sh
=======
```sh
omarchy-shell shell ping
>>>>>>> cc5aa7a (remade project)
```

To start the shell inside Hyprland:

<<<<<<< HEAD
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
# Clone the repository
git clone https://github.com/lushprey/omashell.git
cd omashell

# Install the dependencies listed above for your distro (manually or via install.sh)

# Point omashell at the checkout and launch
# OMASHELL_PATH must point to the nested inner package directory (the one containing shell/, bin/, config/)
# After `git clone` + `cd omashell`, the correct path is `$PWD/omashell`, NOT `$PWD`
export OMASHELL_PATH="$PWD/omashell"
quickshell -n -p "$OMASHELL_PATH/shell"
=======
```sh
omarchy-launch-shell
>>>>>>> cc5aa7a (remade project)
```

### Environment variables

The installer configures one variable:

- **`OMARCHY_PATH=/usr/share/omarshell`** — required. Tells the commands where
  the shell tree lives.

The remaining `OMARCHY_*` variables from Omarchy (`OMARCHY_BOOT_ESP`,
`OMARCHY_THEMES_PATH`, `OMARCHY_SETS_PATH`, `OMARCHY_OEM_*`, …) are specific to
Omarchy's full system provisioning / boot / OEM flows. They are **not required
for the shell runtime** and are intentionally left unset; each command derives
sensible defaults from `OMARCHY_PATH` when it needs them. Set them manually only
if you are using those specific subsystems.

<<<<<<< HEAD
```bash
# OMASHELL_PATH must point to the nested inner package directory (the one containing shell/, bin/, config/)
# If your checkout is at /path/to/omashell (git clone root), the correct path is /path/to/omashell/omashell
export OMASHELL_PATH=/path/to/omashell/omashell
quickshell -n -p "$OMASHELL_PATH/shell"
```
=======
## Uninstall

```sh
sudo omarshell-uninstall
```

or, from the checkout:

```sh
sudo ./uninstall.sh
```

This removes the shell tree, the `omarchy-*` commands, the `/etc/omarshell*`
files, and nothing else. Your `~/.config` is never touched.

## License

MIT. See `LICENSE`. Bundled upstream Omarchy code remains under Omarchy's MIT
license; see `NOTICE`.
>>>>>>> cc5aa7a (remade project)
