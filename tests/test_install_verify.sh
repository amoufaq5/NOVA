#!/bin/bash
# Checks the SHA256SUMS verification in tools/install.sh without network
# access: each case builds a fake release directory (tarball + SHA256SUMS)
# in a temp dir and points the installer at it with a file:// NOVA_URL.
#
#   bash tests/test_install_verify.sh
#
# Runs on linux-x86_64 only (the installer picks the tarball name from
# uname; the other targets ship different artifact names).

set -u
cd "$(dirname "$0")/.." || exit 2
INSTALL_SH="$PWD/tools/install.sh"

if [ "$(uname -s)" != "Linux" ] || [ "$(uname -m)" != "x86_64" ]; then
    echo "SKIP  test_install_verify (needs linux-x86_64 host)"
    exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
TARBALL="nova-linux-x86_64.tar.gz"
PASS=0
FAIL=0

# make_release DIR: DIR/nova-linux-x86_64.tar.gz containing nova/nova.
make_release() {
    mkdir -p "$1/stage/nova"
    printf '#!/bin/sh\necho "nova 0.0.0-test"\n' >"$1/stage/nova/nova"
    chmod +x "$1/stage/nova/nova"
    tar -C "$1/stage" -czf "$1/$TARBALL" nova
}

# run_install NAME DIR [ENV=VAL ...]: run the installer against DIR with
# an isolated HOME (the PATH hint must not touch the real shell profile).
run_install() {
    name="$1"; dir="$2"; shift 2
    rm -rf "$TMP/home" "$TMP/prefix"
    mkdir -p "$TMP/home"
    env HOME="$TMP/home" SHELL=/bin/sh \
        NOVA_URL="file://$dir/$TARBALL" NOVA_PREFIX="$TMP/prefix" "$@" \
        sh "$INSTALL_SH" >"$TMP/$name.out" 2>&1
}

check() {
    name="$1"; want_rc="$2"; rc="$3"; want_installed="$4"; want_msg="$5"
    ok=1
    if [ "$want_rc" = "0" ] && [ "$rc" != "0" ]; then ok=0; fi
    if [ "$want_rc" != "0" ] && [ "$rc" = "0" ]; then ok=0; fi
    if [ "$want_installed" = "yes" ] && [ ! -x "$TMP/prefix/nova" ]; then ok=0; fi
    if [ "$want_installed" = "no" ] && [ -e "$TMP/prefix/nova" ]; then ok=0; fi
    if [ -n "$want_msg" ] && ! grep -q "$want_msg" "$TMP/$name.out"; then ok=0; fi
    if [ $ok = 1 ]; then
        echo "  PASS  $name"
        PASS=$((PASS + 1))
    else
        echo "  FAIL  $name (exit $rc, want exit ${want_rc}, installed=$([ -e "$TMP/prefix/nova" ] && echo yes || echo no), want '$want_msg')"
        sed 's/^/        /' "$TMP/$name.out"
        FAIL=$((FAIL + 1))
    fi
}

# 1. Good checksum: installs.
make_release "$TMP/good"
( cd "$TMP/good" && sha256sum "$TARBALL" >SHA256SUMS && echo "0000000000000000000000000000000000000000000000000000000000000000  other.tar.gz" >>SHA256SUMS )
run_install good "$TMP/good"; rc=$?
check good 0 $rc yes "verified     : $TARBALL matches SHA256SUMS"

# 2. Wrong checksum: aborts before installing.
make_release "$TMP/bad"
echo "1111111111111111111111111111111111111111111111111111111111111111  $TARBALL" >"$TMP/bad/SHA256SUMS"
run_install bad "$TMP/bad"; rc=$?
check bad 1 $rc no "checksum MISMATCH"

# 3. Tarball changed after SHA256SUMS was written: aborts.
make_release "$TMP/tampered"
( cd "$TMP/tampered" && sha256sum "$TARBALL" >SHA256SUMS )
printf 'x' >>"$TMP/tampered/$TARBALL"
run_install tampered "$TMP/tampered"; rc=$?
check tampered 1 $rc no "checksum MISMATCH"

# 4. No SHA256SUMS in the release: aborts.
make_release "$TMP/nosums"
run_install nosums "$TMP/nosums"; rc=$?
check nosums 1 $rc no "could not download SHA256SUMS"

# 5. SHA256SUMS without an entry for this tarball: aborts.
make_release "$TMP/noentry"
echo "2222222222222222222222222222222222222222222222222222222222222222  nova-windows-x86_64.tar.gz" >"$TMP/noentry/SHA256SUMS"
run_install noentry "$TMP/noentry"; rc=$?
check noentry 1 $rc no "0 valid entries"

# 6. NOVA_SKIP_VERIFY=1 with a bad checksum: installs, with a warning.
run_install skip "$TMP/bad" NOVA_SKIP_VERIFY=1; rc=$?
check skip 0 $rc yes "WARNING: NOVA_SKIP_VERIFY=1"

echo ""
echo "test_install_verify: $PASS passed, $FAIL failed"
[ $FAIL -eq 0 ]
