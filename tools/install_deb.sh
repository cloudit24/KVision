#!/bin/sh
# ==============================================================================
# KVision (Station) - one-line installer for the pre-built packages
#
#   curl -fsSL <release-url>/install.sh | sh                    (asks about camera station)
#   curl -fsSL <release-url>/install.sh | sh -s -- --station    (camera station, no question)
#   curl -fsSL <release-url>/install.sh | sh -s -- --no-station (KVision only, no question)
#   sh /usr/share/kvision/install_deb.sh --gpu-driver           (only the graphics driver)
#   sh /usr/share/kvision/install_deb.sh --open-port 8787       (firewall, local network only; or --close-port)
#
# 1. Picks the package that matches this Debian / Ubuntu release, downloads it
#    from the release and installs it with apt (dependencies included).
#    NoCapOS installed from its ISO is a read-only system without apt: there it
#    installs the Flatpak from the same release, which survives restarts and updates.
# 2. Optionally sets the PC up as a camera station: GPU video-decode driver,
#    automatic login for this user, and KVision full screen at login.
#
# Environment overrides: KVISION_RELEASE_URL (download location),
# KVISION_PKG_VERSION, KVISION_LSPCI_FILE (use saved `lspci -nn` output; for tests).
# ==============================================================================
set -eu
# Debian leaves these out of a normal user's PATH, which would hide ufw and firewall-cmd.
PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"

RELEASE_URL="${KVISION_RELEASE_URL:-https://github.com/cloudit24/KVision/releases/download/v3.3.3-station.1}"
PKG_VERSION="${KVISION_PKG_VERSION:-3.3.3-2}"

say()  { printf '[*] %s\n' "$*"; }
ok()   { printf '[+] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[-] %s\n' "$*" >&2; exit 1; }

FLATPAK_ID=io.github.arkanista.KVision
FLATHUB_URL=https://dl.flathub.org/repo/flathub.flatpakrepo

STATION=ask
GPU_ONLY=no

# Remote-control port: allow or remove it for private networks in ufw or firewalld.
change_port() {
    action="$1"; port="$2"
    case "$port" in ''|*[!0-9]*) die "Invalid port: $port" ;; esac
    { [ "$port" -ge 1024 ] && [ "$port" -le 65535 ]; } || die "The port must be between 1024 and 65535."
    SUDO=""; [ "$(id -u)" -eq 0 ] || SUDO=sudo
    networks="10.0.0.0/8 172.16.0.0/12 192.168.0.0/16"
    if command -v ufw >/dev/null 2>&1 && $SUDO ufw status | grep -q '^Status: active'; then
        for net in $networks; do
            if [ "$action" = open ]; then
                $SUDO ufw allow proto tcp from "$net" to any port "$port" comment 'KVision remote control'
            else
                $SUDO ufw delete allow proto tcp from "$net" to any port "$port"
            fi || die "ufw refused the change."
        done
        ok "Port $port: $action (ufw)."
    elif command -v firewall-cmd >/dev/null 2>&1 && $SUDO firewall-cmd --state >/dev/null 2>&1; then
        [ "$action" = open ] && verb=add || verb=remove
        for net in $networks; do
            $SUDO firewall-cmd --quiet --permanent "--$verb-rich-rule=rule family=\"ipv4\" source address=\"$net\" port port=\"$port\" protocol=\"tcp\" accept" \
                || die "firewalld refused the change."
        done
        $SUDO firewall-cmd --quiet --reload || die "firewalld could not reload."
        ok "Port $port: $action (firewalld)."
    else
        ok "No active ufw or firewalld firewall, so there is nothing to change."
    fi
}
case "${1:-}" in
    --open-port)  change_port open "${2:-}"; exit 0 ;;
    --close-port) change_port close "${2:-}"; exit 0 ;;
esac

for arg in "$@"; do
    case "$arg" in
        --station)    STATION=yes ;;
        --no-station) STATION=no ;;
        --gpu-driver) GPU_ONLY=yes ;;
        -h|--help)    sed -n '2,21p' "$0" 2>/dev/null || true; exit 0 ;;
        *) die "Unknown option: $arg (use --station, --no-station or --gpu-driver)" ;;
    esac
done

# ------------------------------------------------------------------------------
# 1. Install KVision
# ------------------------------------------------------------------------------
[ "$(uname -s)" = "Linux" ] || die "KVision packages are for Linux only."

# NoCapOS puts this file in its system images only (ISO, USB stick), not in installs on top of Debian.
IMAGE_OS=no
[ -f /usr/lib/nocapos/image-os ] && IMAGE_OS=yes

ARCH="$(dpkg --print-architecture 2>/dev/null || true)"
[ -n "$ARCH" ] || die "This installer needs a Debian or Ubuntu based system (dpkg not found)."
[ "$ARCH" = "amd64" ] || die "Only amd64 (x86_64) packages are published; this system is $ARCH."

[ -r /etc/os-release ] || die "Cannot read /etc/os-release."
. /etc/os-release

# Ubuntu derivatives (Linux Mint, Pop!_OS, Zorin, ...) report their Ubuntu base
# through UBUNTU_CODENAME; Debian derivatives through VERSION_CODENAME.
CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
if [ "$IMAGE_OS" = no ]; then
case "$CODENAME" in
    jammy)    LABEL=ubuntu22.04 ;;
    noble)    LABEL=ubuntu24.04 ;;
    resolute) LABEL=ubuntu26.04 ;;
    stonking) LABEL=ubuntu26.10 ;;
    bookworm) LABEL=debian12 ;;
    trixie)   LABEL=debian13 ;;
    *) die "No package for ${PRETTY_NAME:-this system} (codename '${CODENAME:-unknown}'). Supported: Debian 12/13, Ubuntu 22.04/24.04/26.04/26.10 and their derivatives." ;;
esac
fi
IS_UBUNTU=no
if [ "${ID:-}" = "ubuntu" ] || printf '%s' "${ID_LIKE:-}" | grep -qw ubuntu || [ -n "${UBUNTU_CODENAME:-}" ]; then
    IS_UBUNTU=yes
fi

if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
else
    die "Run this as root, or install sudo."
fi

# The desktop user the station is set up for: whoever ran the script (through sudo or not).
if [ "$(id -u)" -ne 0 ]; then
    TARGET_USER="$(id -un)"
else
    TARGET_USER="${SUDO_USER:-}"
    [ "$TARGET_USER" = "root" ] && TARGET_USER=""
fi

if [ "$GPU_ONLY" = yes ] && [ "$IMAGE_OS" = yes ]; then
    ok "Nothing to install: on this system the graphics driver comes with KVision's Flatpak runtime."
    exit 0
fi

if [ "$GPU_ONLY" = no ]; then
if [ "$IMAGE_OS" = yes ]; then
    command -v flatpak >/dev/null 2>&1 || die "Flatpak is missing on this NoCapOS system."
    FILE="KVision-${PKG_VERSION%-*}-x86_64.flatpak"
else
    FILE="kvision_${PKG_VERSION}_${LABEL}_amd64.deb"
fi
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
chmod 755 "$TMP"

say "Downloading $FILE for ${PRETTY_NAME:-$LABEL}..."
if command -v curl >/dev/null 2>&1; then
    curl -fL --progress-bar -o "$TMP/$FILE" "$RELEASE_URL/$FILE" || die "Download failed: $RELEASE_URL/$FILE"
elif command -v wget >/dev/null 2>&1; then
    wget -q --show-progress -O "$TMP/$FILE" "$RELEASE_URL/$FILE" || die "Download failed: $RELEASE_URL/$FILE"
else
    die "Install curl or wget first."
fi
chmod 644 "$TMP/$FILE"

if [ "$IMAGE_OS" = yes ]; then
    say "Installing KVision (Station) as a Flatpak (you may be asked for your password)."
    say "The first time this also downloads the KDE runtime, several hundred MB, so it can take a while..."
    $SUDO flatpak remote-add --if-not-exists --system flathub "$FLATHUB_URL" || die "Could not add Flathub."
    # Also updates an older version, even while KVision is open. Not --reinstall: that removes the app first
    # and can then fail. Flatpak calls "same version already there" an error; the second try repairs a
    # half-removed app.
    flatpak_install() {
        $SUDO env LC_ALL=C flatpak install -y --noninteractive --system "$TMP/$FILE" 2>"$TMP/flatpak.log" && return 0
        grep -q 'already installed' "$TMP/flatpak.log" && flatpak info --system "$FLATPAK_ID" >/dev/null 2>&1
    }
    flatpak_install || flatpak_install || { cat "$TMP/flatpak.log" >&2; die "Flatpak could not install KVision."; }
    START_COMMAND="flatpak run $FLATPAK_ID"
    ICON="$FLATPAK_ID"
else
if [ "$IS_UBUNTU" = yes ] && ! apt-cache policy 2>/dev/null | grep -q '/universe'; then
    say "Enabling the Ubuntu 'universe' component (Qt 5 modules live there)..."
    $SUDO add-apt-repository -y universe >/dev/null 2>&1 || true
fi

say "Installing KVision (Station) and its dependencies (you may be asked for your password)..."
$SUDO apt-get update -qq
$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "$TMP/$FILE"
START_COMMAND=kvision
ICON=kvision
fi
ok "KVision (Station) installed."

# ------------------------------------------------------------------------------
# 2. Camera station (optional)
# ------------------------------------------------------------------------------
if [ "$STATION" = ask ]; then
    # Read the answer from the terminal: stdin is the script itself under `curl | sh`.
    if (exec </dev/tty) 2>/dev/null; then
        printf '\nSet this PC up as a camera station?\n'
        [ "$IMAGE_OS" = yes ] || printf '  - install the video-decoding driver for your graphics card\n'
        printf '  - log in automatically as %s after a restart or power cut\n' "${TARGET_USER:-<no user>}"
        printf '  - open KVision full screen at login\n'
        printf 'Answer [y/N]: '
        read -r answer </dev/tty || answer=""
        case "$answer" in y|Y|yes|YES|Yes) STATION=yes ;; *) STATION=no ;; esac
    else
        STATION=no
        say "No terminal to ask on; skipping camera-station setup. Re-run with: sh -s -- --station"
    fi
fi

if [ "$STATION" != yes ]; then
    say "Done. Start KVision from your application menu or run: $START_COMMAND"
    exit 0
fi
fi # GPU_ONLY = no

REBOOT_NEEDED=no
apt_has() {
    # Installable now. "apt-cache show" also succeeds for names that are only mentioned by other packages.
    apt-cache policy "$1" 2>/dev/null | grep -q 'Candidate: [^(]'
}
apt_try() {
    # Install packages that exist in the configured repositories; skip the rest quietly.
    for pkg in "$@"; do
        if apt_has "$pkg"; then
            $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$pkg" >/dev/null 2>&1 \
                && ok "Installed $pkg" || warn "Could not install $pkg"
        fi
    done
}

apt_first() {
    # Install the first of these packages that the repositories offer (alternatives that conflict).
    for pkg in "$@"; do
        if apt_has "$pkg"; then
            apt_try "$pkg"
            return 0
        fi
    done
    warn "None of these packages is available: $*"
}

if [ "$IMAGE_OS" = no ]; then
# --- 2a. GPU video-decode driver (KVision decodes on the GPU through VA-API or CUDA) ---
if [ -n "${KVISION_LSPCI_FILE:-}" ]; then
    PCI="$(cat "$KVISION_LSPCI_FILE")"
else
    command -v lspci >/dev/null 2>&1 || apt_try pciutils
    PCI="$(lspci -nn 2>/dev/null || true)"
fi
GPUS="$(printf '%s\n' "$PCI" | grep -E 'VGA compatible controller|3D controller|Display controller' || true)"
HAS_INTEL=no; HAS_AMD=no; HAS_NVIDIA=no
printf '%s\n' "$GPUS" | grep -q '\[8086:' && HAS_INTEL=yes
printf '%s\n' "$GPUS" | grep -q '\[1002:' && HAS_AMD=yes
printf '%s\n' "$GPUS" | grep -q '\[10de:' && HAS_NVIDIA=yes

if [ -z "$GPUS" ]; then
    warn "No graphics card found; skipping the GPU driver. Video will be decoded on the CPU."
else
    say "Graphics: $(printf '%s\n' "$GPUS" | sed 's/^[^:]*: //' | paste -sd ';' -)"
fi

GPU_PKGS="vainfo"
if [ "$HAS_INTEL" = yes ]; then
    say "Intel graphics: installing the VA-API driver..."
    # Newer Intel GPUs: iHD driver (non-free build has more codecs, Ubuntu multiverse); older: i965.
    apt_first intel-media-va-driver-non-free intel-media-va-driver
    GPU_PKGS="$GPU_PKGS i965-va-driver"
fi
if [ "$HAS_AMD" = yes ]; then
    say "AMD graphics: installing the VA-API driver..."
    GPU_PKGS="$GPU_PKGS mesa-va-drivers"
fi
if [ "$HAS_NVIDIA" = yes ]; then
    if [ -d /sys/module/nvidia ] || dpkg -l 'nvidia-driver-*' 2>/dev/null | grep -q '^ii'; then
        say "NVIDIA graphics: the NVIDIA driver is already installed."
    elif [ "$IS_UBUNTU" = yes ]; then
        say "NVIDIA graphics: installing the recommended NVIDIA driver (this can take a few minutes)..."
        apt_try ubuntu-drivers-common
        if $SUDO ubuntu-drivers install && dpkg -l 'nvidia-driver-*' 2>/dev/null | grep -q '^ii'; then
            ok "NVIDIA driver installed."
            REBOOT_NEEDED=yes
        else
            warn "ubuntu-drivers could not install a driver; use 'Additional Drivers' in Software & Updates."
        fi
    else
        warn "NVIDIA graphics on Debian: the driver is in the 'non-free' repository, which this script does not change."
        warn "Enable 'contrib non-free non-free-firmware' in /etc/apt/sources.list, then: sudo apt install nvidia-driver nvidia-vaapi-driver"
    fi
    GPU_PKGS="$GPU_PKGS nvidia-vaapi-driver"
fi
# shellcheck disable=SC2086
apt_try $GPU_PKGS
fi # IMAGE_OS = no

if [ "$GPU_ONLY" = yes ]; then
    if [ "$REBOOT_NEEDED" = yes ]; then
        ok "Graphics driver installed. Restart the PC to load it."
    else
        ok "Graphics driver setup finished. Restart KVision to use it."
    fi
    exit 0
fi

# --- 2b. Automatic login and KVision at login ---
if [ -z "$TARGET_USER" ]; then
    warn "Run the installer as your desktop user (not as root) to set up automatic login and start-at-login."
else
    USER_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
    backup() { [ -f "$1" ] && $SUDO cp -p "$1" "$1.kvision-backup-$(date +%Y%m%d%H%M%S)" || true; }

    DM=""
    if [ -L /etc/systemd/system/display-manager.service ]; then
        DM="$(basename "$(readlink -f /etc/systemd/system/display-manager.service)" .service)"
    elif [ -r /etc/X11/default-display-manager ]; then
        DM="$(basename "$(cat /etc/X11/default-display-manager)")"
    fi

    case "$DM" in
        gdm|gdm3)
            # Ubuntu: custom.conf; Debian: daemon.conf.
            CONF=/etc/gdm3/custom.conf
            [ -f "$CONF" ] || { [ -f /etc/gdm3/daemon.conf ] && CONF=/etc/gdm3/daemon.conf; }
            [ -f "$CONF" ] || { [ -d /etc/gdm ] && CONF=/etc/gdm/custom.conf; }
            backup "$CONF"
            $SUDO mkdir -p "$(dirname "$CONF")"
            [ -f "$CONF" ] || printf '[daemon]\n' | $SUDO tee "$CONF" >/dev/null
            # Drop any earlier AutomaticLogin lines, then set them in the [daemon] section.
            $SUDO sed -i -e '/^[#[:space:]]*AutomaticLoginEnable[[:space:]]*=/d' -e '/^[#[:space:]]*AutomaticLogin[[:space:]]*=/d' "$CONF"
            grep -q '^\[daemon\]' "$CONF" || printf '[daemon]\n' | $SUDO tee -a "$CONF" >/dev/null
            $SUDO sed -i "/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=$TARGET_USER" "$CONF"
            ok "Automatic login for $TARGET_USER set in $CONF (GDM)."
            ;;
        lightdm)
            CONF=/etc/lightdm/lightdm.conf.d/50-kvision-autologin.conf
            backup "$CONF"
            $SUDO mkdir -p /etc/lightdm/lightdm.conf.d
            printf '[Seat:*]\nautologin-user=%s\nautologin-user-timeout=0\n' "$TARGET_USER" | $SUDO tee "$CONF" >/dev/null
            $SUDO groupadd -f autologin && $SUDO usermod -aG autologin "$TARGET_USER" || true
            ok "Automatic login for $TARGET_USER set in $CONF (LightDM)."
            ;;
        sddm)
            CONF=/etc/sddm.conf.d/50-kvision-autologin.conf
            SESSION=""
            for s in /usr/share/wayland-sessions/plasma.desktop /usr/share/xsessions/plasma.desktop \
                     /usr/share/xsessions/plasmax11.desktop /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
                [ -f "$s" ] && { SESSION="$(basename "$s")"; break; }
            done
            backup "$CONF"
            $SUDO mkdir -p /etc/sddm.conf.d
            printf '[Autologin]\nUser=%s\nSession=%s\nRelogin=false\n' "$TARGET_USER" "$SESSION" | $SUDO tee "$CONF" >/dev/null
            ok "Automatic login for $TARGET_USER ($SESSION) set in $CONF (SDDM)."
            ;;
        greetd)
            # greetd starts a session by command, not by name. NoCapOS's is known; it keeps an
            # [initial_session] section (automatic sign-in, once per boot) when it updates this file.
            CONF=/etc/greetd/config.toml
            SESSION=/usr/libexec/nocapos/nocap-session
            if [ -x "$SESSION" ] && [ -f "$CONF" ]; then
                backup "$CONF"
                NEW_CONF="$(awk '/^[[:space:]]*\[/ { skip = ($0 ~ /^[[:space:]]*\[initial_session\]/) } !skip' "$CONF")"
                printf '%s\n\n[initial_session]\ncommand = "%s"\nuser = "%s"\n' "$NEW_CONF" "$SESSION" "$TARGET_USER" \
                    | $SUDO tee "$CONF" >/dev/null
                ok "Automatic login for $TARGET_USER set in $CONF (greetd, NoCapOS)."
            else
                warn "greetd: automatic login is only set up on NoCapOS; add an [initial_session] to $CONF yourself."
            fi
            ;;
        *)
            warn "Display manager '${DM:-unknown}' is not supported for automatic login; turn it on in your system's user settings."
            ;;
    esac

    if [ -n "$USER_HOME" ] && [ -d "$USER_HOME" ]; then
        # Written as that user, so nothing in the home folder ends up owned by root.
        as_user() {
            if [ "$(id -un)" = "$TARGET_USER" ]; then "$@"; else runuser -u "$TARGET_USER" -- "$@"; fi
        }
        AUTOSTART_DIR="$USER_HOME/.config/autostart"
        as_user mkdir -p "$AUTOSTART_DIR"
        [ "$IMAGE_OS" = yes ] && EXEC="$START_COMMAND" || EXEC=/usr/bin/kvision
        # Same entry the app writes for Settings -> Camera station -> Start at login.
        printf '[Desktop Entry]\nType=Application\nName=KVision (Station)\nComment=Open KVision (Station) full screen at login\nExec=%s --full-screen\nIcon=%s\nTerminal=false\nX-GNOME-Autostart-enabled=true\nX-GNOME-Autostart-Delay=5\n' "$EXEC" "$ICON" \
            | as_user tee "$AUTOSTART_DIR/kvision.desktop" >/dev/null
        if [ "$IMAGE_OS" = yes ]; then
            # The .deb puts this NoCapOS login fix in /usr/lib/systemd/user; here only the home folder is kept.
            DROPIN_DIR="$USER_HOME/.config/systemd/user/nocap-session.target.d"
            as_user mkdir -p "$DROPIN_DIR"
            as_user tee "$DROPIN_DIR/kvision.conf" >/dev/null \
                < "$(flatpak info --system --show-location "$FLATPAK_ID")/files/lib/systemd/user/nocap-session.target.d/kvision.conf"
        fi
        ok "KVision will open full screen when $TARGET_USER logs in."
    fi

    warn "Automatic login means anyone at this PC gets $TARGET_USER's desktop without a password."
    warn "If a 'keyring' password prompt appears after automatic login, set the keyring password to empty in 'Passwords and Keys'."
fi

if [ "$REBOOT_NEEDED" = yes ]; then
    ok "Camera station ready. Restart the PC to load the new graphics driver."
else
    ok "Camera station ready. It takes effect at the next restart; you can also start KVision now with: $START_COMMAND"
fi
