# PLANS.md — Omashell

> **Fan-made project.** Omashell is an unofficial, fan-made extraction of the Omarchy shell. It is not affiliated with or endorsed by the Omarchy project. This must be stated in the repo, the README, and the TUI installer (see step 9.1).

**Owner / PLANER:** the human maintainer. Final say on scope, guidelines, and every checkpoint.
**Orchestrator rules:** see the `plan-orchestrator` skill. The orchestrator reads everything, writes only `.md`, and delegates all implementation.
**Source of truth for the project's goals:** `Project-brief.md`. **Source of truth for what the upstream shell contains:** `docs/mined/` (the 16 mined notes; start at `00-overview.md`).

## How to use this file

- Work top to bottom. Each step has: **Goal**, **Delegate**, **Done when** (acceptance criteria), and a **Checkpoint** flag.
- `[ ]` = not started, `[~]` = in progress, `[x]` = done and approved at checkpoint, `[!]` = blocked / needs PLANER decision.
- 🛑 **CHECKPOINT** = stop, present to the PLANER, wait for QA/feedback, apply feedback, then record. Do not roll through.
- Add notes under each step's **Notes** line after approval. Do not rewrite step text; add to it.

---

## 1. Project goal (from the brief)

Ship a downloadable package, **`omashell`**, installed via a `curl` installer, that recreates the **shell runtime** of Omarchy (the Quickshell configuration, with its widgets, plugins, services, and shell-management commands) on vanilla Arch and other distros.

### In scope
- The Quickshell runtime: shell host, Commons, Ui kit, services layer, all first-party plugins (bar, notifications, osd, clock, lock, dock, menu, image-picker, media, agents, clipboard, emojis, reminders, fingerprint, audio, bluetooth, network, power, monitor, tailscale, weather, elsewhen, mv7plus, disk-speedtest, dropbox, camera, speedtest, wifiqr, battery, idle, nightlight, remote-session, polkit, background, dev-gallery).
- The shell-management commands (`omarchy-shell`, `omarchy-launch-shell`, `omarchy-restart-shell`, `omarchy-refresh-shell`, `omarchy-bar`, `omarchy-shell-config`, `omarchy-toggle-bar`, `omarchy-system-lock`, `omarchy-hyprland-session-locked`, `omarchy-plugin-enable/disable`).
- **Themes and wallpapers** (core, part of v1): the theme system the shell depends on (`applyTheme`, `Commons.Color` values, `omarchy-theme-switcher`, the image-picker) and Omarchy's wallpapers, so theme switching and the wallpaper picker work out of the box.
- A curl installer plus a TUI installer, and a clean uninstaller.

### Optional at install time (user chooses; never forced)
- **System utilities** from Omarchy: e.g. filo (file manager), foot (terminal), chrome (browser), omacalc (calculator), omacut (simple video editor), and others (not limited to these).
- **Hyprland config:** Omarchy's Hyprland configuration, offered as an opt-in in the installer. Omashell is **Hyprland-only**, so Hyprland itself is a hard dependency; the *configuration* is what's optional.
- **Session manager = the greeter** (login screen). Optional; the shell must work fully without it.
- **Preinstalls:** the apps managed by the shell's *Install → Preinstalls* and *Remove → Preinstalls* menu entries. The shell must be able to install/remove them from inside the shell, but **the package itself never bundles them**.

### Exception to the "never modify original code" rule
- The shell's **Update** button must run the host system's own upgrade (`pacman -Syu` on Arch, the native equivalent elsewhere) instead of Omarchy's update flow. This is the *only* place original files may be touched, and only as minimally as possible (see Phase 5).

## 2. Guidelines and philosophy (the orchestrator must pass these to every agent)

1. **Never modify the original Omarchy code.** Wrap it. Omashell is a layer around an unmodified upstream copy. The only sanctioned exception is the Update button (Phase 5), and it must be minimal, documented, reversible, and approved by the PLANER.
2. **Standalone and removable.** Easy to install, easy to remove. Uninstall must leave no omashell files, units, or config behind (except user-owned data the user chooses to keep).
3. **Optional means optional.** System utilities, preinstalls, and the session manager are never hard dependencies of the shell.
4. **Fan-made, stated plainly.** Disclosure appears in the repo, the README, and the TUI installer. Upstream MIT license and attribution are preserved.
5. **Distro-neutral where possible.** Anything Arch-specific lives behind a distro adapter, not scattered through scripts.
6. **No silent workarounds.** If a step would violate 1–5, the orchestrator stops and escalates (see the skill's "Guideline conflicts" section).

> Step 0.2 turns these into `AGENTS.md` / `PHILOSOPHY.md` in the repo so the orchestrator and delegated agents can find them.

## 3. Known facts and risks from the mined notes

Use these to brief agents; they shape the plan.

- **Quickshell + Hyprland are hard dependencies of the upstream shell** (decided: omashell is Hyprland-only). The host imports `Quickshell.Hyprland`; commands call `hyprctl`; `omarchy-restart-shell` spawns the shell with a Hyprland Lua dispatch (`hl.dsp.exec_cmd(...)`), implying a recent Lua-configured Hyprland. Exact minimum Quickshell/Qt/Hyprland versions are **unverified**.
- **Everything is keyed on `OMARCHY_PATH`.** `omarchy-shell` requires `$OMARCHY_PATH/shell/shell.qml`, derives the IPC socket name from `OMARCHY_PATH/shell` + `WAYLAND_DISPLAY`, and re-resolves `OMARCHY_PATH` from the systemd user environment. The wrapper must provide a valid `OMARCHY_PATH` tree.
- **The shell reaches outside `shell/`.** Known external inputs: `default/omarchy/shortcuts` (global shortcuts), `default/omarchy/omarchy-menu.jsonc` (menu definition), `config/omarchy/shell.json` (packaged defaults), user config in `~/.config/omarchy/` (`shell.json`, `plugins/`, `extensions/omarchy-menu.jsonc`), and state in `$XDG_STATE_HOME/omarchy/toggles/`. Themes, wallpapers, and the Hyprland config tree are **not covered by the notes**; they are now in scope (themes and wallpapers as core, Hyprland config as optional), so Phase 1 must inventory them.
- **Many external `omarchy-*` commands are called from the shell/menu but are not in scope of the mined notes**, for example `omarchy-theme-switcher`, `omarchy-menu-images`, `omarchy-menu`, `omarchy-toggle`, `omarchy-refresh-config`, `omarchy-lock-password`, `omarchy-lock-fingerprint`, `omarchy-hyprland-workspace-layout-current`, `omarchy-clock-resync`, `omarchy-crash-watch`, `omarchy-setup-security-fingerprint(-enroll)`, `omarchy-runs-*`, and `omarchy-tiny`. Menu `action:` strings will call many more. **A full inventory is Phase 1's job.**
- **Runtime tools required by the commands:** `bash`, `jq`, `socat`, `timeout`, `pidwait`, `flock`, `inotifywait`, `systemd-cat`, `systemctl --user`, `busctl`, `md5sum`, `pkexec`, PAM.
- **Systemd user units exist upstream** (e.g. `omarchy-clock-resync.timer/service`, `omarchy-*-invitation.service`) and are outside the notes' scope.
- **Plugins run unsandboxed** inside the shell process; third-party plugin dir is `~/.config/omarchy/plugins`.
- **No upstream tests** exist for the host, services, plugins, or commands. Omashell must build its own verification.
- **Notes are marked "unverified"** on: minimum Quickshell/Qt versions, per-plugin backends and full IPC surfaces, PAM service configs, and the full notifications IPC surface.

## 4. Decisions and open questions

### Decided by the PLANER

| # | Topic | Decision |
|---|-------|----------|
| Q1 | Compositor | **Hyprland only.** |
| Q3 | v1 distros | **Arch, Fedora, and Debian-based** distros. |
| Q4 | Theming | **In scope for v1:** themes and wallpapers are core, added as missing inputs (steps 1.3, 4.4). |
| Q5 | Session manager | **The greeter.** Optional in the installer. |
| Q6 | Installer TUI toolkit | **Open choice** for the implementer: anything that does the job and works from the curl bootstrap on a fresh system. |
| Q7 | License | **MIT.** |
| New | Hyprland config | **Optional in the installer** (step 6.4). |

### Still open

| # | Question | Needed by |
|---|----------|-----------|
| Q2 | **Upstream source strategy** (fetch a pinned ref at install time vs. vendor a snapshot). Deliberately deferred; expected to be easy because no upstream files are modified. Until decided, steps 2.1 and 9.3 are written to work with either. | 2.1 |

---

## Phase 0 — Foundations

### 0.1 Decisions record
- [ ] **Goal:** Record the decisions in section 4 as short ADRs in `docs/decisions/`.
- **Delegate:** none (orchestrator drafts `.md`; PLANER approves).
- **Done when:** ADRs exist for: Hyprland-only, v1 distros (Arch, Fedora, Debian-based), themes/wallpapers in scope, greeter as the optional session manager, Hyprland config as optional, MIT license. The upstream-strategy ADR (Q2) is created as `Status: deferred` and is closed later.
- 🛑 **CHECKPOINT** — PLANER confirms the ADRs.
- **Notes:**

### 0.2 Repo skeleton and guidelines docs
- [ ] **Goal:** Create the repo layout and the guideline documents the orchestrator will pass to agents.
- **Delegate:** one implementation agent for the skeleton; orchestrator writes the `.md` guideline docs itself.
- **Done when:**
  - `AGENTS.md` and `PHILOSOPHY.md` contain section 2 above verbatim in spirit.
  - `LICENSE` (MIT) and `NOTICE`/`THIRD_PARTY.md` credit the upstream Omarchy project and its MIT license.
  - Skeleton directories exist: `installer/`, `wrapper/`, `adapters/`, `components/`, `systemd/`, `tests/`, `docs/` (with `docs/mined/` copied in from `mined.zip`).
  - `README.md` stub already carries the fan-made statement.
- 🛑 **CHECKPOINT**
- **Notes:**

---

## Phase 1 — Discovery and gap analysis

> Goal of the phase: close the "unverified" gaps before building. Agents here are **read-only** on the upstream repo; findings go into `docs/mined/` or `docs/discovery/` as `.md`.

### 1.1 Upstream external-dependency inventory
- [ ] **Goal:** Produce the complete list of everything the shell touches outside `shell/`.
- **Delegate:** a research agent using the `repo-miner` approach on the upstream repo.
- **Done when:** `docs/discovery/external-inventory.md` lists, with file/line citations:
  - every `omarchy-*` command referenced by `shell/` QML/JS, `default/omarchy/shortcuts`, and `omarchy-menu.jsonc` `action:`/`when:`/`checked:` strings, each tagged **required-by-shell / required-by-menu-only / optional-feature**;
  - every file/dir read or written (`~/.config/omarchy/*`, `$XDG_STATE_HOME/omarchy/*`, `/etc/omarchy.conf`, theme dirs, Hyprland config fragments);
  - every systemd user unit, D-Bus name, PAM service, polkit rule, and udev/sudoers touchpoint;
  - every third-party binary and its Arch package name (and, where known, the Fedora and Debian equivalents);
  - the **greeter** Omarchy uses (which package, config files, and theming it ships) and the **Hyprland config** tree (files, sourced fragments, what depends on what).
- 🛑 **CHECKPOINT**
- **Notes:**

### 1.2 Version and compatibility matrix
- [ ] **Goal:** Resolve the "unverified" version items.
- **Delegate:** research agent.
- **Done when:** `docs/discovery/versions.md` states minimum Quickshell, Qt 6.x, and Hyprland versions (including whether Hyprland's Lua config API is required), and which upstream commit/tag omashell would pin (input to the deferred Q2). Also records whether Quickshell and Hyprland at those versions are packaged on Arch, Fedora, and Debian/Ubuntu, and how.
- **Notes:**

### 1.3 Theme, wallpaper, and Hyprland-config coupling
- [ ] **Goal:** Document the missing inputs now in scope: how `applyTheme`, `Commons.Color`'s `shellValues`, `omarchy-theme-switcher`, `omarchy-menu-images`, and backgrounds get their data; where Omarchy's themes and wallpapers live and in what format; how a theme change propagates (shell, Hyprland, terminal, other apps); and which parts of the Hyprland config the shell expects (e.g. `bar-glassy.lua` toggles, workspace-layout command, keybind sources).
- **Delegate:** research agent (read-only).
- **Done when:** `docs/discovery/theme-and-hyprland.md` exists and:
  - lists every theme and wallpaper asset, its size, and its **license/redistribution status** (wallpapers may carry their own licenses; flag any that can't be redistributed);
  - separates what the **shell** needs (core) from what the **Hyprland config** provides (optional, step 6.4);
  - states whether the shell still works if the user declines the Hyprland config, and what degrades.
- 🛑 **CHECKPOINT**
- **Notes:**

### 1.4 Component classification
- [ ] **Goal:** Classify every plugin and every external command as **core**, **optional-component**, or **out-of-scope**, honoring the brief.
- **Delegate:** orchestrator drafts from 1.1–1.3; PLANER approves.
- **Done when:** `docs/discovery/classification.md` is approved. Core = what's needed for the shell to run and for its menu/bar/panels to function. Optional = system utilities, preinstalls, session manager.
- 🛑 **CHECKPOINT**
- **Notes:**

---

## Phase 2 — Wrapper runtime (the heart of the "never modify" rule)

### 2.1 Upstream acquisition
- [ ] **Goal:** A reproducible way to get the pinned, unmodified upstream shell tree onto a system.
- **Delegate:** implementation agent.
- **Done when:** an acquisition script gets the unmodified upstream tree (fetched at a pinned ref **or** unpacked from a vendored snapshot; Q2 is deferred, so the script is written behind one function that can do either), verifies a checksum/commit hash, and places it in a read-only location (e.g. `/usr/share/omashell/upstream/`). A test proves the fetched tree is byte-identical to upstream.
- **Notes:**

### 2.2 Composed `OMARCHY_PATH` tree
- [ ] **Goal:** Provide a valid `OMARCHY_PATH` without editing upstream files.
- **Delegate:** implementation agent.
- **Done when:** omashell builds a composed tree (symlinks to upstream + omashell-owned additions such as shims and config defaults) at a known path; `$OMARCHY_PATH/shell/shell.qml` resolves; a script verifies no upstream file differs from the pin. Document the overlay precedence rules.
- **Notes:**

### 2.3 Environment and path wiring
- [ ] **Goal:** Make `OMARCHY_PATH`, `PATH` (shims first, upstream `bin/` second), `XDG_*` defaults, and the systemd user environment consistent, including the "session path vs caller path" recovery that `omarchy-shell` performs from `/etc/omarchy.conf`.
- **Delegate:** implementation agent.
- **Done when:** `omarchy-shell shell ping` works from a TTY/ssh caller and from inside Hyprland; behavior of the `/etc/omarchy.conf` special case is decided (replicate, shim, or document as N/A).
- 🛑 **CHECKPOINT** — present Phase 2: composed tree demo, proof of byte-identical upstream, env wiring.
- **Notes:**

---

## Phase 3 — Runtime bring-up on a clean system

### 3.1 Dependency resolution
- [ ] **Goal:** Turn the 1.1 inventory into a core runtime dependency list per distro adapter (names only; installation logic comes in Phase 7).
- **Delegate:** implementation agent.
- **Done when:** `adapters/<distro>/deps-core.txt` for each v1 distro (Arch, Fedora, Debian-based), with any package unavailable on a distro flagged.
- **Notes:**

### 3.2 First boot of the shell
- [ ] **Goal:** The upstream shell launches via the wrapper in a clean Hyprland session (VM or container with nested Hyprland).
- **Delegate:** implementation agent + a test agent.
- **Done when:** `omarchy-launch-shell` starts supervised Quickshell, `shell ping` and `shell desktopReady` succeed, the bar renders, and the journal shows logs under `omarchy-shell`. A documented smoke test (`tests/smoke/boot.sh`) exists.
- **Notes:**

### 3.3 Autostart and session integration
- [ ] **Goal:** The shell starts on login and restarts safely.
- **Delegate:** implementation agent.
- **Done when:** exec-once/systemd user unit starts the shell; `omarchy-restart-shell` works (including the lock-preservation and cover logic); upstream systemd units the shell expects (e.g. `omarchy-clock-resync.timer`) are installed from `systemd/` as omashell-owned copies or enabled from upstream without editing them.
- **Notes:**

### 3.4 Keybindings and global shortcuts
- [ ] **Goal:** The `default/omarchy/shortcuts` shortcuts work, and the Hyprland binds that summon the shell (menu, panels, audio, brightness, media, ipc kinds) exist even when the user declines the full Omarchy Hyprland config.
- **Delegate:** implementation agent.
- **Done when:** a minimal omashell-owned Hyprland `source =` fragment with only the shell-summoning binds is offered by the installer (one-line opt-in; never overwrites the user's config); uninstalling removes it cleanly. *Assumption for PLANER review:* this minimal fragment is part of the core install; the full Omarchy Hyprland config is the separate optional component in 6.4.
- 🛑 **CHECKPOINT** — present Phase 3: video/screenshots/logs of a booted shell, restart test, keybind test.
- **Notes:**

---

## Phase 4 — Compatibility layer for missing `omarchy-*` commands

### 4.1 Shim policy
- [ ] **Goal:** Decide for each external command from 1.1: **use upstream as-is**, **shim** (omashell-owned replacement in the shims dir), or **stub** (no-op with a clear message).
- **Delegate:** orchestrator drafts; PLANER approves.
- **Done when:** `docs/discovery/shim-policy.md` approved. Rule: prefer upstream-as-is; shim only when upstream behavior assumes an Omarchy-only system (e.g. `omarchy-tiny`, `/etc/omarchy.conf`, Omarchy-only package repos).
- 🛑 **CHECKPOINT**
- **Notes:**

### 4.2 Shim implementation
- [ ] **Goal:** Implement approved shims and stubs.
- **Delegate:** one implementation agent per group of related commands (lock/auth, theme/wallpaper, system/toggles, hyprland helpers).
- **Done when:** each shim has a test and a header comment saying which upstream command it stands in for and why; none edit upstream files.
- **Notes:**

### 4.3 Per-plugin functional pass
- [ ] **Goal:** Verify each first-party plugin actually works on a clean system.
- **Delegate:** test agent(s), batch by category: bar and widgets; overlays (clipboard, emojis, reminders, image-picker); panels (audio, bluetooth, network, power, monitor, weather, etc.); services (battery, idle, nightlight, notifications, polkit, media, dock, lock).
- **Done when:** `docs/discovery/plugin-status.md` has a table: plugin, works / degraded / broken, why, and the missing dependency if any. Anything broken has a follow-up item added to this plan.
- 🛑 **CHECKPOINT** — present the status table; PLANER decides what's fixed now vs deferred.
- **Notes:**

### 4.4 Themes and wallpapers (core)
- [ ] **Goal:** Ship the theme system and wallpapers the shell needs, without modifying upstream files.
- **Delegate:** implementation agent; research agent for the license check.
- **Done when:**
  - themes and wallpapers are exposed in the composed `OMARCHY_PATH` tree (or an omashell-owned data dir the tree points to), with upstream provenance recorded;
  - `omarchy-theme-switcher`, `omarchy-menu-images`, the image-picker overlay, and `applyTheme` work end to end: choose a theme, the shell recolors; choose a wallpaper, the background changes;
  - theme propagation to non-shell targets (terminal, Hyprland colors, etc.) is handled **only** where the corresponding optional component or Hyprland config is installed, and degrades quietly otherwise;
  - the license check from 1.3 is applied: anything not redistributable is fetched from upstream at install time or excluded, never copied into the omashell package;
  - tests cover theme switch and wallpaper switch on every v1 distro.
- 🛑 **CHECKPOINT** — screenshots/recordings of theme and wallpaper switching.
- **Notes:**

---

## Phase 5 — The Update exception

> The brief makes one explicit exception to "never modify original files". Handle it as narrowly as possible.

### 5.1 Locate the update path
- [ ] **Goal:** Find exactly how the shell's Update button reaches Omarchy's update flow (menu `action:`, an `omarchy-update*` command, or QML).
- **Delegate:** research agent (read-only).
- **Done when:** `docs/discovery/update-path.md` names the exact file(s)/line(s) and the call chain.
- **Notes:**

### 5.2 Choose the least invasive mechanism
- [ ] **Goal:** Pick, in this order of preference: (a) a **shim** earlier in `PATH` replacing the update command (no upstream edit at all); (b) an **override via the user extension file** `~/.config/omarchy/extensions/omarchy-menu.jsonc` if it can replace the entry; (c) a **minimal, documented patch** applied at install time to a copy in the composed tree and reverted on uninstall.
- **Delegate:** orchestrator writes the recommendation; PLANER chooses.
- **Done when:** decision recorded. If (c) is chosen, the exact diff is listed, and the patch is checksum-guarded so it fails loudly if upstream changes under it.
- 🛑 **CHECKPOINT** — guideline-exception approval by the PLANER.
- **Notes:**

### 5.3 Distro-aware update command
- [ ] **Goal:** The Update button runs the right system upgrade via the distro adapter (`pacman -Syu` on Arch; apt/dnf/zypper/etc. elsewhere), in a terminal or with privilege prompts handled properly (pkexec/sudo), with clear output and failure handling.
- **Delegate:** implementation agent.
- **Done when:** works on Arch (`pacman -Syu`), Fedora (`dnf upgrade`), and Debian-based (`apt update && apt upgrade`) systems, with the choice made by the adapter; never touches upstream-updating logic; doesn't self-update omashell silently (omashell updates itself via re-running the installer or a documented command, decided here).
- **Notes:**

---

## Phase 6 — Optional components

### 6.1 Component manifest format
- [ ] **Goal:** Define how optional components are declared (id, description, category, per-distro package names or install recipe, post-install hooks, uninstall hooks).
- **Delegate:** implementation agent; orchestrator reviews against the brief.
- **Done when:** a schema doc + validator exist; categories are `system-utility`, `session-manager` (the greeter), `hyprland-config`, and `preinstall-support`.
- 🛑 **CHECKPOINT**
- **Notes:**

### 6.2 System utilities
- [ ] **Goal:** Manifests for filo, foot, chrome, omacalc, omacut, and the rest identified in Phase 1.4, each installable and removable on its own.
- **Delegate:** one agent per few components.
- **Done when:** each component installs and uninstalls cleanly on every v1 distro or is explicitly marked unavailable there. Where an Omarchy-specific app has no distro package, document the build/fetch recipe (never bundle binaries without a license check).
- **Notes:**

### 6.3 Session manager: the greeter (optional)
- [ ] **Goal:** Provide the greeter (login screen) as an optional component.
- **Delegate:** implementation agent.
- **Done when:** installing it is a TUI opt-in, **off by default**; the installer warns that it changes the login screen and shows how to revert; it registers/enables the display-manager service through the adapter on Arch, Fedora, and Debian-based systems, and handles an already-installed display manager safely (asks, never silently replaces); omitting it leaves the shell fully working; removing it restores the previous display manager setting and leaves no residue.
- **Notes:**

### 6.4 Hyprland config (optional)
- [ ] **Goal:** Offer Omarchy's Hyprland configuration as an opt-in component, using the classification from 1.3.
- **Delegate:** implementation agent.
- **Done when:**
  - the installer asks whether to install it, **off by default**, with a plain-language description of what it changes;
  - it never overwrites an existing `~/.config/hypr`: it backs up what it would touch, and prefers a sourced omashell-owned fragment over replacing the user's files;
  - declining it leaves a working shell with only the minimal binds from 3.4;
  - uninstall restores the backup state exactly;
  - tested on Arch, Fedora, and Debian-based, including a system that already has a custom Hyprland config.

### 6.5 Preinstalls support (not bundled)
- [ ] **Goal:** The shell's *Install → Preinstalls* and *Remove → Preinstalls* menu entries work on the user's distro without omashell bundling any of those apps.
- **Delegate:** implementation agent.
- **Done when:** the menu actions resolve to adapter-based install/remove commands; the package contains zero preinstall payloads (a test greps the built package to prove it).
- 🛑 **CHECKPOINT** — present Phase 6: install/remove matrix per component (utilities, greeter, Hyprland config, preinstalls) per distro.
- **Notes:**

---

## Phase 7 — Installer and uninstaller

### 7.1 TUI installer
- [ ] **Goal:** An interactive installer (any toolkit that does the job and runs from the curl bootstrap on a fresh system) that: shows the **fan-made disclosure first**; detects distro; lists core vs optional components with descriptions, including the optional **Hyprland config**, the optional **greeter**, and the system utilities, all clearly marked optional; supports non-interactive flags (`--yes`, `--components a,b`, `--no-greeter`, `--no-hyprland-config`, `--dry-run`); records an install manifest of everything it creates.
- **Delegate:** implementation agent.
- **Done when:** dry-run output is accurate; the install manifest lists every file, unit, and config line created.
- **Notes:**

### 7.2 Curl bootstrap
- [ ] **Goal:** `curl -fsSL <url> | sh` fetches the installer, verifies it (checksum/signature), and hands off to the TUI.
- **Delegate:** implementation agent.
- **Done when:** works on a fresh system with only `curl` + `sh`; refuses to proceed on checksum mismatch; the script is short and auditable; the README documents a "download, read, then run" alternative.
- **Notes:**

### 7.3 Uninstaller
- [ ] **Goal:** `omashell uninstall` reverses the install manifest exactly (files, units, Hyprland fragment, patches from 5.2, optional components the user chose to remove) and offers to keep or delete user config.
- **Delegate:** implementation agent + test agent.
- **Done when:** in a clean VM, install → uninstall → filesystem diff shows no omashell residue.
- 🛑 **CHECKPOINT** — present Phase 7: full install/uninstall round trip with evidence.
- **Notes:**

---

## Phase 8 — Multi-distro support

### 8.1 Adapter interface
- [ ] **Goal:** A single adapter contract (detect, install-packages, remove-packages, upgrade-system, service-manager, package-name map).
- **Delegate:** implementation agent.
- **Done when:** the Arch adapter fully implements it; no distro-specific commands appear outside `adapters/`.
- **Notes:**

### 8.2 Additional adapters
- [ ] **Goal:** Implement the adapters for **Fedora** and **Debian-based** distros (Arch is done in 8.1), one at a time. Anticipated risk: Hyprland and Quickshell may not be in the default repos of Fedora or Debian-based distros; the fallback (COPR, PPA/third-party repo, or build from source) is chosen per distro in Phase 1.2/3.1.
- **Delegate:** one agent per distro.
- **Done when:** for each: core install succeeds, shell boots (3.2 smoke test), Update button works (5.3), uninstall is clean. Gaps (e.g. missing Quickshell or Hyprland package) are documented with the chosen fallback, each needing PLANER approval if it adds a third-party repo.
- 🛑 **CHECKPOINT** after each distro.
- **Notes:**

---

## Phase 9 — Docs, disclosure, release

### 9.1 Fan-made disclosure and credits
- [ ] **Goal:** The fan-made notice appears in: repo description/top of `README.md`, `NOTICE`, installer first screen, `--help` output, and the uninstall screen footer.
- **Delegate:** orchestrator writes the docs text; implementation agent wires the installer strings.
- **Done when:** a checklist test greps each location. Upstream MIT license text is shipped with attribution.
- **Notes:**

### 9.2 User and contributor docs
- [ ] **Goal:** Install guide, component guide, troubleshooting, "how omashell wraps upstream", how to bump the upstream pin, and known limitations.
- **Delegate:** orchestrator writes; agents supply technical facts.
- **Done when:** a new user can follow the docs on a fresh VM without outside help.
- **Notes:**

### 9.3 Upstream-bump procedure
- [ ] **Goal:** A documented and scripted process to move to a new upstream release (a new pin, or a refreshed snapshot, depending on the Q2 outcome), re-run the inventory diff (1.1) and smoke tests, and flag shims/patches that may need updating.
- **Delegate:** implementation agent.
- **Done when:** a dry run against a newer upstream commit produces a readable diff report.
- **Notes:**

### 9.4 Release readiness
- [ ] **Goal:** Versioned release, signed checksums, changelog, issue templates.
- **Delegate:** implementation agent.
- **Done when:** a release candidate passes the full matrix below.
- 🛑 **FINAL CHECKPOINT** — PLANER signs off on v1.0.

---

## Verification matrix (run at every phase checkpoint where relevant)

| Check | How |
|-------|-----|
| Upstream untouched | Checksum/diff of the pinned tree against upstream (exception: the approved 5.2 patch, if any) |
| Shell boots | `tests/smoke/boot.sh`: `shell ping`, `desktopReady`, bar visible |
| IPC works from anywhere | `omarchy-shell` from Hyprland, TTY, and ssh |
| Restart safe | `omarchy-restart-shell` normal and while locked |
| Plugins | The `plugin-status.md` table has no unexplained "broken" |
| Optional really optional | Install with zero optional components; shell still fully works |
| Preinstalls not bundled | Grep built package for preinstall payloads: none |
| Themes and wallpapers | Theme switch and wallpaper switch work on each v1 distro; no non-redistributable assets in the package |
| Hyprland config optional | Install with and without it; shell works both ways; uninstall restores the user's original config |
| Greeter optional | Install with and without it; shell works both ways; removal restores the previous display manager |
| Update button | Runs the distro's native upgrade command (pacman / dnf / apt) |
| Clean removal | Install → uninstall → filesystem diff is empty |
| Disclosure present | Grep README, NOTICE, installer, `--help` for the fan-made notice |

## Guideline-conflict watchlist (escalate immediately if hit)

- Any change that requires editing a file inside the pinned upstream tree other than the approved Update exception.
- Any hard dependency on a preinstall app, system utility, or session manager.
- Bundling third-party binaries or assets without a license check.
- Adding a third-party package repository to a user's system without explicit installer consent.
- Overwriting (rather than sourcing from, or backing up) the user's Hyprland or shell config.
- Replacing the user's existing display manager or greeter without explicit consent.
- Copying wallpapers or theme assets into the package without confirming their license.
- Omitting or weakening the fan-made disclosure.

## Progress log

_The orchestrator appends dated entries here after each approved checkpoint: step id, decision, deviations, anything the next step needs._

| Date | Step | Outcome / decision | Notes for next step |
|------|------|--------------------|---------------------|
| | | | |