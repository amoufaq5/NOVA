#!/usr/bin/env sh
# Nova one-shot installer.
#
# Usage:
#   curl -sSL https://raw.githubusercontent.com/amoufaq5/NOVA/claude/nova-language-design-dZn3q/tools/install.sh | sh
#
# Environment overrides:
#   NOVA_VERSION      pin to a specific release tag (default: v0.1.0)
#   NOVA_PREFIX       install destination (default: $HOME/.local/bin)
#   NOVA_REPO         GitHub repo, owner/name (default: amoufaq5/NOVA)
#   NOVA_URL          tarball URL (default: the GitHub release asset);
#                     file:// URLs are copied, for local testing
#   NOVA_SUMS_URL     SHA256SUMS URL (default: SHA256SUMS next to NOVA_URL,
#                     i.e. from the same release)
#   NOVA_SKIP_VERIFY  set to 1 to skip the checksum check (prints a warning;
#                     do not use for real installs)
#
# The script detects OS + arch, downloads the matching .tar.gz and the
# release's SHA256SUMS from GitHub Releases, verifies the tarball against
# SHA256SUMS (aborting on a missing file, missing entry or mismatch),
# extracts the `nova` binary to NOVA_PREFIX, and updates the user's PATH
# on a best-effort basis.

set -eu

NOVA_REPO="${NOVA_REPO:-amoufaq5/NOVA}"
NOVA_PREFIX="${NOVA_PREFIX:-$HOME/.local/bin}"
LATEST_VERSION="${NOVA_VERSION:-v0.1.0}"

# ---------------------------------------------------------------- helpers --
die() { printf 'install: %s\n' "$*" >&2; exit 1; }
info() { printf 'install: %s\n' "$*"; }
warn() { printf 'install: WARNING: %s\n' "$*" >&2; }

have() { command -v "$1" >/dev/null 2>&1; }

# ------------------------------------------------------- platform detection --
detect_os() {
    case "$(uname -s)" in
        Linux*)   echo linux ;;
        Darwin*)  echo macos ;;
        MINGW*|MSYS*|CYGWIN*) echo windows ;;
        *)        die "unsupported OS: $(uname -s)" ;;
    esac
}

detect_arch() {
    case "$(uname -m)" in
        x86_64|amd64) echo x86_64 ;;
        aarch64|arm64) echo arm64 ;;
        *) die "unsupported arch: $(uname -m)" ;;
    esac
}

OS="$(detect_os)"
ARCH="$(detect_arch)"
TARGET="${OS}-${ARCH}"

# Note: the release matrix in .github/workflows/release.yml currently
# publishes linux-x86_64, windows-x86_64 (.exe), and macos-x86_64 (.o
# for local link). arm64 builds will be added once cross-toolchains land.
case "$TARGET" in
    linux-x86_64)   ARTIFACT="nova" ; TARBALL="nova-linux-x86_64.tar.gz" ;;
    windows-x86_64) ARTIFACT="nova.exe" ; TARBALL="nova-windows-x86_64.tar.gz" ;;
    macos-x86_64)   ARTIFACT="nova_macos.o" ; TARBALL="nova-macos-x86_64.tar.gz" ;;
    *) die "no prebuilt release for ${TARGET} yet — please build from source (see INSTALL.md)" ;;
esac

# Default URL points at GitHub release; can be overridden via NOVA_URL
# for testing (e.g. `file:///path/to/local/dry-run/tarball`). The
# release-dry-run.sh script prints a one-liner using NOVA_URL.
URL="${NOVA_URL:-https://github.com/${NOVA_REPO}/releases/download/${LATEST_VERSION}/${TARBALL}}"
# The checksum file is published next to the tarballs in the same release
# (.github/workflows/release.yml), so by default it is fetched from the
# same directory as URL.
SUMS_URL="${NOVA_SUMS_URL:-${URL%/*}/SHA256SUMS}"
info "platform     : ${TARGET}"
info "version      : ${LATEST_VERSION}"
info "downloading  : ${URL}"

# --------------------------------------------------------------- fetcher --
TMPDIR_NOVA="$(mktemp -d 2>/dev/null || mktemp -d -t novainst)"
trap 'rm -rf "$TMPDIR_NOVA"' EXIT INT TERM

fetch() {
    src="$1"; dst="$2"
    # file:// URLs: just copy. Lets tools/release-dry-run.sh smoke-test
    # this script end-to-end without round-tripping through GitHub.
    case "$src" in
        file://*)
            cp "${src#file://}" "$dst" 2>/dev/null
            return ;;
    esac
    if have curl; then
        curl -fSL --retry 3 -o "$dst" "$src"
    elif have wget; then
        wget -q -O "$dst" "$src"
    else
        die "need curl or wget to download release artifacts"
    fi
}

fetch "$URL" "${TMPDIR_NOVA}/${TARBALL}" || die "failed to download ${URL}"

# ---------------------------------------------------------------- verify --
# Check the tarball against the release's SHA256SUMS before extracting
# anything. Any problem (no checksum file, no entry for this tarball, no
# hashing tool, mismatch) aborts the install unless NOVA_SKIP_VERIFY=1.
verify_tarball() {
    if [ "${NOVA_SKIP_VERIFY:-0}" = "1" ]; then
        warn "NOVA_SKIP_VERIFY=1: NOT verifying ${TARBALL} against SHA256SUMS."
        warn "the downloaded file has not been checked; use this only for testing."
        return 0
    fi
    sums="${TMPDIR_NOVA}/SHA256SUMS"
    info "checksums    : ${SUMS_URL}"
    fetch "$SUMS_URL" "$sums" && [ -s "$sums" ] ||
        die "could not download SHA256SUMS from ${SUMS_URL}; refusing to install an unverified tarball (set NOVA_SKIP_VERIFY=1 to override at your own risk)"

    # Keep only this tarball's line, in "<hash>  <name>" form. Accepts the
    # text ("  name") and binary (" *name") markers sha256sum writes.
    awk -v f="$TARBALL" '($2 == f || $2 == "*" f) && $1 ~ /^[0-9a-fA-F]+$/ && length($1) == 64 { print $1 "  " f }' \
        "$sums" >"${TMPDIR_NOVA}/tarball.sha256"
    n="$(wc -l <"${TMPDIR_NOVA}/tarball.sha256" | tr -d ' ')"
    [ "$n" = "1" ] ||
        die "SHA256SUMS from ${SUMS_URL} has ${n} valid entries for ${TARBALL} (expected exactly 1); refusing to install"

    if have sha256sum; then
        ( cd "$TMPDIR_NOVA" && sha256sum -c tarball.sha256 ) >/dev/null 2>&1 ||
            die "checksum MISMATCH for ${TARBALL}: it does not match SHA256SUMS from ${SUMS_URL}; refusing to install"
    elif have shasum; then
        ( cd "$TMPDIR_NOVA" && shasum -a 256 -c tarball.sha256 ) >/dev/null 2>&1 ||
            die "checksum MISMATCH for ${TARBALL}: it does not match SHA256SUMS from ${SUMS_URL}; refusing to install"
    else
        die "need sha256sum or shasum to verify ${TARBALL} (set NOVA_SKIP_VERIFY=1 to skip at your own risk)"
    fi
    info "verified     : ${TARBALL} matches SHA256SUMS"
}
verify_tarball

# --------------------------------------------------------------- extract --
info "extracting   : ${TMPDIR_NOVA}/${TARBALL}"
( cd "$TMPDIR_NOVA" && tar -xzf "$TARBALL" )

SRC_BIN="${TMPDIR_NOVA}/nova/${ARTIFACT}"
[ -f "$SRC_BIN" ] || die "tarball missing expected artifact: ${ARTIFACT}"

mkdir -p "$NOVA_PREFIX"
DEST_NAME="nova"
case "$OS" in
    windows) DEST_NAME="nova.exe" ;;
    macos)
        # macOS ships as a relocatable .o file for local linking.
        DEST_NAME="nova_macos.o"
        info "macOS object file extracted — link with: clang -o nova ${DEST_NAME}"
        ;;
esac
cp "$SRC_BIN" "${NOVA_PREFIX}/${DEST_NAME}"
chmod +x "${NOVA_PREFIX}/${DEST_NAME}" 2>/dev/null || true
info "installed    : ${NOVA_PREFIX}/${DEST_NAME}"

# ---------------------------------------------------------------- PATH ----
update_path_hint() {
    case ":${PATH}:" in
        *":${NOVA_PREFIX}:"*) info "PATH         : already contains ${NOVA_PREFIX}"; return ;;
    esac
    profile=""
    if [ -n "${ZSH_VERSION:-}" ] || [ "$(basename "${SHELL:-/bin/sh}")" = "zsh" ]; then
        profile="$HOME/.zshrc"
    elif [ -f "$HOME/.bashrc" ]; then
        profile="$HOME/.bashrc"
    elif [ -f "$HOME/.profile" ]; then
        profile="$HOME/.profile"
    fi
    if [ -n "$profile" ] && ! grep -qs "${NOVA_PREFIX}" "$profile"; then
        printf '\n# Added by Nova installer\nexport PATH="%s:$PATH"\n' "$NOVA_PREFIX" >>"$profile"
        info "PATH         : appended to ${profile} (re-source it to pick up nova)"
    else
        info "PATH         : add ${NOVA_PREFIX} to your shell init manually"
    fi
}
update_path_hint

info "done. Try:  nova --version"
