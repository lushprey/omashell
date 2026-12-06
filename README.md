# Omashell

Install the Omarchy shell experience on any Arch Linux system — via a
`curl` installer — and remove it just as cleanly, without leftovers.

> **Fan-made project.** Omashell is an unofficial, fan-made extraction of the Omarchy shell. It is **not affiliated with or endorsed by the Omarchy project**. Upstream Omarchy remains the property of its authors and is licensed under the MIT license; see `NOTICE` and `LICENSE`.

## What it is

Omashell brings the Omarchy shell runtime (Quickshell configuration with its
widgets, plugins, services, and shell-management commands) to a vanilla Arch
installation. It wraps an **unmodified** copy of the upstream Omarchy tree —
nothing inside `bin/`, `shell/`, `default/`, `config/`, or `icons/` is edited —
and installs it as a standalone package.

## What it installs

| Location | Contents |
|----------|----------|
| `/usr/share/omarshell` | The shell tree: `bin/`, `default/`, `shell/`, `config/`, `icons/`, `themes/` |
| `/usr/bin/omarchy-*` | The shell-management commands (`omarchy-shell`, `omarchy-launch-shell`, `omarchy-restart-shell`, `omarchy-bar`, `omarchy-plugin-enable/disable`, …) |
| `/usr/bin/omarshell-uninstall` | The uninstaller |
| `/etc/omarshell.conf` | `OMARCHY_PATH=/usr/share/omarshell` |
| `/etc/profile.d/omarshell.sh` | Exports `OMARCHY_PATH` and adds the commands to `PATH` for login/interactive shells |
| `/etc/environment.d/omarshell.conf` | `OMARCHY_PATH` for systemd user sessions |

`OMARCHY_PATH` is the key environment variable: every `omarchy-*` command reads
it to find `shell/shell.qml`, `config/omarchy/shell.json`, `default/`, and
`themes/`.

The installer does **not** touch your `~/.config` files. User configuration
(`~/.config/omarchy/shell.json`, plugins, themes, toggles) is left entirely to
you.

## Install

Run as root on Arch Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/lushprey/omashell/master/install.sh | sudo sh
```

Or from a local checkout:

```sh
cd Projects/omashell
sudo ./install.sh
```

Then open a new login shell (or `source /etc/profile.d/omarshell.sh`) and test:

```sh
omarchy-shell shell ping
```

To start the shell inside Hyprland:

```sh
omarchy-launch-shell
```

### Environment variables

The installer configures one required variable:

- **`OMARCHY_PATH=/usr/share/omarshell`** — tells the shell commands where the
  shell tree lives.

The remaining Omarchy variables (`OMARCHY_BOOT_ESP`, `OMARCHY_THEMES_PATH`,
`OMARCHY_SETS_PATH`, `OMARCHY_OEM_*`, `OMARCHY_V4L2_RELAYD_BIN`, …) belong to
Omarchy's full system provisioning, boot, and OEM flows. They are **not
required for the shell runtime** and are intentionally left unset; each command
derives sensible defaults from `OMARCHY_PATH` when it needs them. Set them
manually only if you use those specific subsystems.

## Uninstall

```sh
sudo omarshell-uninstall
```

or from the checkout:

```sh
sudo ./uninstall.sh
```

This removes the shell tree, the `omarchy-*` commands, the `/etc/omarshell*`
files, and nothing else. Your `~/.config` was never touched and is left alone.

## License

MIT. See `LICENSE`. Bundled upstream Omarchy code remains under Omarchy's MIT
license; see `NOTICE`.
