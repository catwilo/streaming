#!/usr/bin/env bash

# Install the official RustDesk Debian package through APT, verifying the
# pinned upstream release before handing the local package to APT.
streaming_install_rustdesk_debian() {
    local version=1.5.1 sha256=b5d682ad90cb7571ecbdbf26eef58d3c4514e726a74ef6d08ce3f0b114ef0bd9
    local package="rustdesk-$version-x86_64.deb" tmpdir
    if [[ $(dpkg-query -W -f='${db:Status-Status}' rustdesk 2>/dev/null || true) == installed ]]; then
        printf 'RustDesk package is already installed (%s).\n' "$(dpkg-query -W -f='${Version}' rustdesk)"
        return 0
    fi
    [[ $(dpkg --print-architecture) == amd64 ]] ||
        fail "Pinned RustDesk package is amd64; this Debian host is $(dpkg --print-architecture)."
    command -v curl >/dev/null || fail "Install curl to fetch the official RustDesk package."
    command -v sha256sum >/dev/null || fail "Install coreutils to verify the RustDesk package."
    command -v sudo >/dev/null || fail "Install sudo to install the RustDesk Debian package."
    tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/streaming-rustdesk.XXXXXX")
    package="$tmpdir/$package"
    if ! curl -fL --retry 2 --output "$package" \
        "https://github.com/rustdesk/rustdesk/releases/download/$version/rustdesk-$version-x86_64.deb"; then
        rmdir "$tmpdir" 2>/dev/null || true
        fail "Could not download RustDesk $version from its official release."
    fi
    if ! printf '%s  %s\n' "$sha256" "$package" | sha256sum -c -; then
        rm -f -- "$package"
        rmdir "$tmpdir" 2>/dev/null || true
        fail "RustDesk package checksum does not match the official release."
    fi
    if ! sudo apt-get install -y "$package"; then
        rm -f -- "$package"
        rmdir "$tmpdir" 2>/dev/null || true
        fail "APT could not install the RustDesk package or its dependencies."
    fi
    rm -f -- "$package"
    rmdir "$tmpdir" 2>/dev/null || true
}
