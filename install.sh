#!/bin/bash

# omashell installer
# Usage: curl -fsSL <url> | bash
# Installs omashell standalone desktop shell

set -euo pipefail

# --- Constants and defaults ---
readonly INSTALLER_VERSION="1.0.0"
readonly DEFAULT_OMASHELL_PATH="/opt/omashell"
# PACKAGE_SOURCE_DIR must be set to a directory containing the omashell package tree
# (e.g., a local checkout or an extracted release artifact).
# The installer's copy_package_tree() will die with a clear message if the dir doesn't exist.
# For curl|bash installs, either set PACKAGE_SOURCE_DIR in the environment before piping,
# or host a release tarball and fetch/extract it in a pre-step (not implemented here).
# Compute script directory only if BASH_SOURCE[0] is a real file path (not stdin/curl|bash)
if [[ -n "${BASH_SOURCE[0]:-}" && "${BASH_SOURCE[0]}" != "bash" && "${BASH_SOURCE[0]}" != "-bash" && -f "${BASH_SOURCE[0]}" ]]; then
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    readonly SCRIPT_DIR="$script_dir"
else
    readonly SCRIPT_DIR=""
fi
# PACKAGE_SOURCE_DIR defaults to script directory if available, otherwise empty (triggers download)
readonly PACKAGE_SOURCE_DIR="${PACKAGE_SOURCE_DIR:-$SCRIPT_DIR}"
# Release URL for standalone curl|bash installs (tarball containing the package tree)
readonly RELEASE_URL="${RELEASE_URL:-https://github.com/omacom/omashell/releases/latest/download/omashell.tar.gz}"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m' # No Color

# --- Helper functions ---
log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_success() { echo -e "${GREEN}[OK]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }
log_step() { echo -e "\n${BLUE}==>${NC} $*"; }

die() {
    log_error "$*"
    exit 1
}

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "Required command '$1' not found"
}

# --- Download and extract package tree from release URL ---
download_and_extract() {
    log_step "Downloading package tree from release URL"

    need_cmd curl
    need_cmd tar

    local temp_dir
    temp_dir="$(mktemp -d -t omashell-pkg-XXXXXX)"
    log_info "Extracting to temporary directory: $temp_dir"

    # Download and extract in one pipe to avoid writing the tarball to disk
    if ! curl -fsSL "$RELEASE_URL" | tar -xz -C "$temp_dir"; then
        rm -rf "$temp_dir"
        die "Failed to download and extract package tree from $RELEASE_URL"
    fi

    # The tarball may extract to a subdirectory (e.g., omashell-1.0.0/)
    # Find the actual package root (directory containing shell/, bin/, config/)
    local pkg_root="$temp_dir"
    local subdir
    for subdir in "$temp_dir"/*/; do
        if [[ -d "${subdir}shell" && -d "${subdir}bin" && -d "${subdir}config" ]]; then
            pkg_root="${subdir%/}"
            log_info "Found package root at: $pkg_root"
            break
        fi
    done

    if [[ ! -d "$pkg_root/shell" || ! -d "$pkg_root/bin" || ! -d "$pkg_root/config" ]]; then
        rm -rf "$temp_dir"
        die "Downloaded package tree does not have expected structure (missing shell/, bin/, config/)"
    fi

    # Export the package source dir for use by copy_package_tree
    PACKAGE_SOURCE_DIR="$pkg_root"
    export PACKAGE_SOURCE_DIR
    log_success "Package tree downloaded and extracted"
}

# --- Detect distribution ---
detect_distro() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck source=/dev/null
        . /etc/os-release
        DISTRO_ID="${ID:-}"
        DISTRO_VERSION="${VERSION_ID:-}"
    else
        die "Cannot detect distribution: /etc/os-release not found"
    fi

    case "$DISTRO_ID" in
        arch|manjaro|endeavouros|garuda|artix)
            DISTRO_FAMILY="arch"
            PKG_MANAGER="pacman"
            ;;
        fedora|rhel|centos|rocky|almalinux|nobara)
            DISTRO_FAMILY="fedora"
            PKG_MANAGER="dnf"
            ;;
        ubuntu|debian|linuxmint|pop|elementary|zorin|kubuntu|xubuntu)
            DISTRO_FAMILY="debian"
            PKG_MANAGER="apt"
            ;;
        *)
            die "Unsupported distribution: $DISTRO_ID (only Arch, Fedora, Ubuntu/Debian families supported)"
            ;;
    esac

    log_info "Detected distribution: $DISTRO_ID ($DISTRO_FAMILY family)"
    log_info "Package manager: $PKG_MANAGER"
}

# --- Detect architecture ---
detect_arch() {
    ARCH=$(uname -m)
    case "$ARCH" in
        x86_64|amd64) ARCH="x86_64" ;;
        aarch64|arm64) ARCH="aarch64" ;;
        *) die "Unsupported architecture: $ARCH" ;;
    esac
    log_info "Architecture: $ARCH"
}

# --- Check root/sudo ---
check_privileges() {
    if [[ $EUID -eq 0 ]]; then
        IS_ROOT=1
        SUDO=""
        log_warn "Running as root. Installing system-wide."
    else
        IS_ROOT=0
        need_cmd sudo
        SUDO="sudo"
        log_info "Running as user. Will use sudo for system operations."
    fi
}

# --- Install system dependencies ---
install_dependencies() {
    log_step "Installing system dependencies for $DISTRO_FAMILY"

    case "$DISTRO_FAMILY" in
        arch)
            $SUDO pacman -Sy --needed --noconfirm \
                quickshell \
                qt6-base qt6-declarative qt6-wayland \
                hyprland uwsm wireplumber \
                wl-clipboard grim slurp jq pamixer brightnessctl \
                xdg-desktop-portal-hyprland \
                socat \
                || die "Failed to install Arch dependencies"
            ;;
        fedora)
            $SUDO dnf install -y \
                qt6-qtbase qt6-qtdeclarative qt6-qtwayland \
                quickshell \
                hyprland uwsm wireplumber \
                wl-clipboard grim slurp jq pamixer brightnessctl \
                xdg-desktop-portal-hyprland \
                socat \
                || die "Failed to install Fedora dependencies"
            # Note: quickshell may not be in official Fedora repos; user may need COPR
            log_warn "Note: quickshell may require a COPR repository on Fedora (e.g., 'sudo dnf copr enable atomintern/quickshell')"
            ;;
        debian)
            $SUDO apt update
            $SUDO apt install -y \
                qt6-base-dev qt6-declarative qt6-wayland \
                quickshell \
                hyprland uwsm wireplumber \
                wl-clipboard grim slurp jq pamixer brightnessctl \
                xdg-desktop-portal-hyprland \
                socat \
                || die "Failed to install Debian/Ubuntu dependencies"
            # Note: quickshell may not be in official Ubuntu/Debian repos
            log_warn "Note: quickshell may not be in official Ubuntu/Debian repos; you may need to build from source or use a PPA"
            ;;
    esac

    log_success "System dependencies installed"
}

# --- Create install prefix ---
create_prefix() {
    log_step "Creating install prefix: $OMASHELL_PATH"

    if [[ -d "$OMASHELL_PATH" ]]; then
        log_info "Prefix already exists: $OMASHELL_PATH"
    else
        $SUDO mkdir -p "$OMASHELL_PATH"
        $SUDO chown "$(id -u):$(id -g)" "$OMASHELL_PATH"
        log_success "Created prefix: $OMASHELL_PATH"
    fi
}

# --- Check if a directory contains the omashell package tree ---
has_package_tree() {
    local dir="$1"
    [[ -d "$dir/shell" && -d "$dir/bin" && -d "$dir/config" ]]
}

# --- Copy package tree ---
copy_package_tree() {
    log_step "Copying package tree to $OMASHELL_PATH"

    # If PACKAGE_SOURCE_DIR is not set, doesn't exist, or doesn't contain the package tree,
    # try to download from release URL
    if [[ -z "$PACKAGE_SOURCE_DIR" || ! -d "$PACKAGE_SOURCE_DIR" || ! $(has_package_tree "$PACKAGE_SOURCE_DIR") ]]; then
        log_warn "Package source not found or incomplete at: ${PACKAGE_SOURCE_DIR:-'(empty)'}"
        log_info "Attempting to download from release URL: $RELEASE_URL"
        download_and_extract
    fi

    if [[ ! -d "$PACKAGE_SOURCE_DIR" ]]; then
        die "Package source not found at $PACKAGE_SOURCE_DIR. Set PACKAGE_SOURCE_DIR or use a release build with RELEASE_URL."
    fi

    # Final verification that the source has the expected structure
    if ! has_package_tree "$PACKAGE_SOURCE_DIR"; then
        die "Package source at $PACKAGE_SOURCE_DIR does not have expected structure (missing shell/, bin/, config/)."
    fi

    # Use rsync to copy, excluding .git
    if command -v rsync >/dev/null 2>&1; then
        rsync -a --exclude='.git' --exclude='.git/' "$PACKAGE_SOURCE_DIR/" "$OMASHELL_PATH/"
    else
        # Fallback: tar pipe (excludes .git via find)
        (cd "$PACKAGE_SOURCE_DIR" && find . -not -path './.git/*' -not -path './.git' -print0 | tar --null -cf - -T -) | (cd "$OMASHELL_PATH" && tar -xf -)
    fi

    log_success "Package tree copied"
}

# --- Create compatibility wrappers in /usr/local/bin ---
create_bin_symlinks() {
    log_step "Creating /usr/local/bin symlinks"

    $SUDO mkdir -p /usr/local/bin

    # List of primary omashell binaries to symlink
    local binaries=(
        omashell
        omashell-launch-shell
        omashell-restart-shell
        omashell-refresh-shell
        omashell-shell-config
        omashell-notification-send
        omashell-dock
        omashell-bar
        omashell-menu-keybindings
    )

    # Create symlinks for primary binaries
    for bin in "${binaries[@]}"; do
        if [[ -f "$OMASHELL_PATH/bin/$bin" ]]; then
            $SUDO ln -sf "$OMASHELL_PATH/bin/$bin" "/usr/local/bin/$bin"
            log_info "Symlinked /usr/local/bin/$bin -> $OMASHELL_PATH/bin/$bin"
        else
            log_warn "Binary not found: $OMASHELL_PATH/bin/$bin (skipping)"
        fi
    done

    # Compat wrappers (omarchy-* -> omashell-*) are already in the package tree
    # Ensure they're also symlinked
    local compat_wrappers=(
        omarchy-shell
        omarchy-launch-shell
        omarchy-restart-shell
        omarchy-notification-send
        omarchy-dock
        omarchy-bar
        omarchy-menu-keybindings
    )

    for wrapper in "${compat_wrappers[@]}"; do
        if [[ -f "$OMASHELL_PATH/bin/$wrapper" ]]; then
            $SUDO ln -sf "$OMASHELL_PATH/bin/$wrapper" "/usr/local/bin/$wrapper"
            log_info "Symlinked /usr/local/bin/$wrapper -> $OMASHELL_PATH/bin/$wrapper"
        fi
    done

    log_success "Bin symlinks created"
}

# --- Create user config directories ---
create_user_config() {
    log_step "Creating user config directories"

    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omashell"
    local plugins_dir="$config_dir/plugins"

    mkdir -p "$config_dir" "$plugins_dir"
    log_info "Created: $config_dir"
    log_info "Created: $plugins_dir"

    # Write default shell.json if not present
    local shell_json="$config_dir/shell.json"
    if [[ ! -f "$shell_json" ]]; then
        cat > "$shell_json" <<'EOF'
{
  "version": 1,
  "idle": {
    "screensaver": 150,
    "lock": 300
  },
  "bar": {
    "position": "top",
    "background": "none",
    "layout": {
      "left": [{ "id": "omarchy.menu" }, { "id": "omarchy.workspaces" }],
      "centerBegin": [],
      "center": [{ "id": "omarchy.clock", "format": "dddd HH:mm" }],
      "centerEnd": [],
      "right": [{ "id": "omarchy.audio" }]
    }
  },
  "plugins": []
}
EOF
        log_success "Created default shell.json at $shell_json"
    else
        log_info "shell.json already exists at $shell_json (preserving)"
    fi
}

# --- Write environment drop-in ---
write_env_dropin() {
    log_step "Writing environment drop-in"

    local env_dir="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d"
    local env_file="$env_dir/omashell.conf"

    mkdir -p "$env_dir"

    cat > "$env_file" <<EOF
# omashell environment variables
# This file is sourced by systemd user session and login shells
OMASHELL_PATH=$OMASHELL_PATH
OMARCHY_PATH=$OMASHELL_PATH
EOF

    log_success "Created $env_file"
    log_info "Environment variables will be available on next login or after: systemctl --user daemon-reload"
}

# --- Register uwsm/Hyprland session entry ---
register_session_entry() {
    log_step "Registering uwsm/Hyprland session entry"

    # uwsm session directory
    local uwsm_dir="${XDG_CONFIG_HOME:-$HOME/.config}/uwsm"
    mkdir -p "$uwsm_dir"

    # Create a session entry for omashell
    local session_file="$uwsm_dir/omashell-session"
    cat > "$session_file" <<'EOF'
#!/bin/bash
# omashell session launcher for uwsm/Hyprland
# This is invoked by uwsm to start the omashell desktop shell

export OMASHELL_PATH="${OMASHELL_PATH:-/opt/omashell}"
export OMARCHY_PATH="$OMASHELL_PATH"

# Launch the shell via the omashell launcher
exec "$OMASHELL_PATH/bin/omashell-launch-shell"
EOF

    chmod +x "$session_file"
    log_success "Created uwsm session entry: $session_file"

    # Also create a Hyprland autostart entry as fallback
    local hypr_autostart_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
    mkdir -p "$hypr_autostart_dir"

    local autostart_file="$hypr_autostart_dir/autostart.conf"
    local autostart_entry="exec-once = $session_file"

    if [[ ! -f "$autostart_file" ]] || ! grep -q "omashell-session" "$autostart_file"; then
        echo "$autostart_entry" >> "$autostart_file"
        log_success "Added omashell to Hyprland autostart: $autostart_file"
    else
        log_info "Hyprland autostart already contains omashell-session"
    fi
}

# --- Verify installation ---
verify_installation() {
    log_step "Verifying installation"

    # Source the environment
    export OMASHELL_PATH="$OMASHELL_PATH"
    export OMARCHY_PATH="$OMASHELL_PATH"

    # Check that omashell binary is accessible
    if ! command -v omashell >/dev/null 2>&1; then
        # Try direct path
        if [[ -x "$OMASHELL_PATH/bin/omashell" ]]; then
            log_info "omashell not in PATH, using direct path"
            OMASHELL_BIN="$OMASHELL_PATH/bin/omashell"
        else
            die "omashell binary not found"
        fi
    else
        OMASHELL_BIN="omashell"
    fi

    # Wait a moment for any background services
    sleep 1

    # Try ping (may fail if shell not running, which is expected post-install)
    log_info "Running: $OMASHELL_BIN shell ping"
    if "$OMASHELL_BIN" -q shell ping 2>/dev/null; then
        log_success "omashell shell ping returned OK (shell is running)"
    else
        log_warn "omashell shell ping did not return OK (shell not yet running - this is normal after install)"
        log_info "Start a Hyprland session with uwsm to launch the shell, then run 'omashell shell ping' to verify"
    fi

    # Verify key files exist
    local required_files=(
        "$OMASHELL_PATH/shell/shell.qml"
        "$OMASHELL_PATH/bin/omashell"
        "$OMASHELL_PATH/bin/omashell-launch-shell"
        "$OMASHELL_PATH/config/omarchy/shell.json"
    )

    for f in "${required_files[@]}"; do
        if [[ -f "$f" ]]; then
            log_success "Found: $f"
        else
            log_error "Missing: $f"
        fi
    done
}

# --- Print post-install instructions ---
print_post_install() {
    cat <<EOF

${GREEN}============================================================${NC}
${GREEN}  omashell installed successfully!${NC}
${GREEN}============================================================${NC}

Install prefix: ${BLUE}$OMASHELL_PATH${NC}
Config directory: ${BLUE}~/.config/omashell/${NC}
Environment drop-in: ${BLUE}~/.config/environment.d/omashell.conf${NC}

${YELLOW}Next steps:${NC}
1. ${BLUE}Log out and log back in${NC} (or reboot) to load the environment variables.
   Or run: ${BLUE}systemctl --user daemon-reload${NC} and restart your session.

2. Start a Hyprland session with uwsm:
   ${BLUE}uwsm start -- hyprland${NC}
   The omashell session entry will auto-launch the shell.

3. Verify the shell is running:
   ${BLUE}omashell shell ping${NC}
   Should return: ${GREEN}ok${NC}

${YELLOW}Notes:${NC}
- This installer is idempotent -- safe to re-run.
- omashell installs to a separate prefix ($OMASHELL_PATH) and config dir (~/.config/omashell/),
  so it coexists with Omarchy without conflicts.
- Compatibility wrappers (omarchy-*) are provided for existing Omarchy plugins.
- If quickshell is not available in your distro's repos, you may need to build it from source.

${BLUE}Documentation:${NC} https://github.com/your-repo/omashell
EOF
}

# --- Main ---
main() {
    echo -e "${BLUE}============================================================${NC}"
    echo -e "${BLUE}  omashell installer v$INSTALLER_VERSION${NC}"
    echo -e "${BLUE}============================================================${NC}"

    # Allow OMASHELL_PATH override via env
    OMASHELL_PATH="${OMASHELL_PATH:-$DEFAULT_OMASHELL_PATH}"
    export OMASHELL_PATH

    detect_distro
    detect_arch
    check_privileges

    log_step "Installing omashell to $OMASHELL_PATH"

    install_dependencies
    create_prefix
    copy_package_tree
    create_bin_symlinks
    create_user_config
    write_env_dropin
    register_session_entry
    verify_installation
    print_post_install

    log_success "Installation complete!"
}

main "$@"