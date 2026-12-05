# Known Issues

This document lists known issues with the omashell program and its installer/README.
It records symptoms, possible causes, and important files. No fixes or workarounds
are provided here yet.

## Issue: Installer requires `PACKAGE_SOURCE_DIR` but does not auto-detect the repo root

**Symptom:** Running `bash install.sh` fails with:

```
Package source not found at . Set PACKAGE_SOURCE_DIR or run from the omashell repo root.
```

The prefix (`/opt/omashell/`) may be created before the failure, but the package tree is never copied.

**Possible causes:**
- `install.sh` defaults `PACKAGE_SOURCE_DIR` to an empty string and never falls back to `$PWD` or the script's own directory.
- The error message suggests running from the repo root, but the script does not actually check or use the current working directory as the source.
- A raw `curl ... | bash` invocation has no local package tree available, so `PACKAGE_SOURCE_DIR` is unset/empty.

**Important files:**
- `install.sh` — `PACKAGE_SOURCE_DIR` default, `copy_package_tree()`, `die()` call.

---

## Issue: Installer cannot be used as a standalone `curl | bash` without external setup

**Symptom:** Piping the installer directly into `bash` fails at the package-copy step.

**Possible causes:**
- The installer header states that for `curl|bash` installs, either `PACKAGE_SOURCE_DIR` must be set or a release tarball must be fetched/extracted in a pre-step, but that pre-step is not implemented.
- The script only installs system dependencies and copies a source tree it expects to already exist locally; it does not download the omashell package files itself.

**Important files:**
- `install.sh` — header comments, `main()` flow, `copy_package_tree()`.

---

## Issue: Ambiguous `OMASHELL_PATH` in README and repo layout

**Symptom:** Running the development command from the git clone root fails to find `shell/`:

```
Could not open config file at "/home/march/omashell/shell"
```

**Possible causes:**
- `git clone` produces a nested directory (`<clone-root>/omashell/`) where the actual package tree (`shell/`, `bin/`, `config/`) lives inside a child `omashell/` folder.
- README instructs `export OMASHELL_PATH=/path/to/omashell` without clarifying that the path must point to the directory containing `shell/`, `bin/`, and `config/` (the inner package root), not necessarily the git clone root.
- Users who set `OMASHELL_PATH` to the clone root end up pointing quickshell at a non-existent `<clone-root>/shell/` directory.

**Important files:**
- `README.md` — Development section (`OMASHELL_PATH` example).
- Repository root layout (nested `omashell/omashell/` after clone).
- `install.sh` — uses `OMASHELL_PATH` for the install prefix.

---

## Issue: README/installer PATH exposure inconsistency

**Symptom:** The README says the `bin/` directory is exposed on PATH via `/etc/profile.d/omashell.sh`, but the installer creates symlinks in `/usr/local/bin/` instead.

**Possible causes:**
- README Installation section was written expecting `/etc/profile.d/omashell.sh`.
- Installer `create_bin_symlinks()` writes to `/usr/local/bin/` and does not create an `/etc/profile.d/` drop-in.
- No runtime script or profile drop-in is generated to export `OMASHELL_PATH` for login shells outside the installer's environment.d file.

**Important files:**
- `README.md` — Installation section.
- `install.sh` — `create_bin_symlinks()`, `write_env_dropin()`.

---

## Issue: Omashell references external binaries that may not be present

**Symptom:** After launching, quickshell logs warnings such as:

```
WARN: Process failed to start, Likely because the binary could not be found.
Command: QList("omarchy-hw-display")
WARN: Process failed to start, likely because the binary could not be found.
Command: QList("omarchy-theme-bg-boot-intro")
```

**Possible causes:**
- The shell or its plugins attempt to start external helper binaries (`omarchy-hw-display`, `omarchy-theme-bg-boot-intro`, etc.) that are not included in the omashell package and not declared as hard dependencies.
- These binaries are expected to exist from an Omarchy installation or another source, but omashell is distributed as a standalone package.

**Important files:**
- `shell/services/` — service implementations that spawn external commands.
- `shell/plugins/` — first-party plugins that may call helper binaries.
- `bin/` — omashell wrapper scripts (do not include the missing helpers).

---


## Issue: Qt version mismatch warning at runtime

**Symptom:**

```
WARN: Quickshell was built against Qt 6.12.0 but the system has updated to Qt 6.12.1 with
out rebuilding the package. This is likely to cause crashes, so the quickshell package must
be rebuilt.
```

**Possible causes:**
- The `quickshell` package installed on the system was built against a Qt 6 minor/patch version that differs from the currently installed Qt 6 libraries.
- This is an external dependency packaging mismatch, not an omashell source issue, but it affects omashell runtime stability.

**Important files:**
- None in omashell source; relates to system `quickshell` and `qt6-*` packages.
