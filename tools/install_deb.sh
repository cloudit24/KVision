#!/bin/sh
# ==============================================================================
# KVision - one-line installer for the pre-built .deb packages
#
#   curl -fsSL <release-url>/install.sh | sh
#
# Picks the package that matches this Debian / Ubuntu release, downloads it
# from the release and installs it with apt (dependencies included).
# Override the download location with KVISION_RELEASE_URL.
# ==============================================================================
set -eu

RELEASE_URL="${KVISION_RELEASE_URL:-https://github.com/cloudit24/KVision/releases/download/v3.1.1-streamkey.1}"
PKG_VERSION="${KVISION_PKG_VERSION:-3.1.1-1}"

say() { printf '[*] %s\n' "$*"; }
die() { printf '[-] %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Linux" ] || die "KVision packages are for Linux only."

ARCH="$(dpkg --print-architecture 2>/dev/null || true)"
[ -n "$ARCH" ] || die "This installer needs a Debian or Ubuntu based system (dpkg not found)."
[ "$ARCH" = "amd64" ] || die "Only amd64 (x86_64) packages are published; this system is $ARCH."

[ -r /etc/os-release ] || die "Cannot read /etc/os-release."
. /etc/os-release

# Ubuntu derivatives (Linux Mint, Pop!_OS, Zorin, ...) report their Ubuntu base
# through UBUNTU_CODENAME; Debian derivatives through VERSION_CODENAME.
CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
case "$CODENAME" in
    jammy)    LABEL=ubuntu22.04 ;;
    noble)    LABEL=ubuntu24.04 ;;
    resolute) LABEL=ubuntu26.04 ;;
    stonking) LABEL=ubuntu26.10 ;;
    bookworm) LABEL=debian12 ;;
    trixie)   LABEL=debian13 ;;
    *) die "No package for ${PRETTY_NAME:-this system} (codename '${CODENAME:-unknown}'). Supported: Debian 12/13, Ubuntu 22.04/24.04/26.04/26.10 and their derivatives." ;;
esac

if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
else
    die "Run this as root, or install sudo."
fi

FILE="kvision_${PKG_VERSION}_${LABEL}_amd64.deb"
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

if [ "${ID:-}" = "ubuntu" ] || printf '%s' "${ID_LIKE:-}" | grep -qw ubuntu; then
    if ! apt-cache policy 2>/dev/null | grep -q '/universe'; then
        say "Enabling the Ubuntu 'universe' component (Qt 5 modules live there)..."
        $SUDO add-apt-repository -y universe >/dev/null 2>&1 || true
    fi
fi

say "Installing KVision and its dependencies (you may be asked for your password)..."
$SUDO apt-get update -qq
$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "$TMP/$FILE"

say "Done. Start it from your application menu or run: kvision"
