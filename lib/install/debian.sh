#!/usr/bin/env bash

# Install the latest official RustDesk Debian release after checking the
# SHA-256 digest published for its asset by the GitHub release API.
streaming_install_rustdesk_debian() (
    local arch release version package_name asset url digest sha256 installed tmpdir package tool
    case $(dpkg --print-architecture) in
        amd64) arch=x86_64 ;;
        arm64) arch=aarch64 ;;
        *) fail "RustDesk Debian releases support amd64 and arm64 on this installer." ;;
    esac
    for tool in curl jq sha256sum sudo; do
        command -v "$tool" >/dev/null || fail "Install $tool to install RustDesk."
    done
    release=$(curl -fLsS --retry 2 https://api.github.com/repos/rustdesk/rustdesk/releases/latest) ||
        fail "Could not query the latest official RustDesk release."
    version=$(jq -er '.tag_name | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))' <<< "$release") ||
        fail "The latest RustDesk release has no supported version tag."
    package_name="rustdesk-$version-$arch.deb"
    asset=$(jq -er --arg name "$package_name" \
        '.assets[] | select(.name == $name) | select(.digest | test("^sha256:[a-f0-9]{64}$")) | [.browser_download_url, .digest] | @tsv' \
        <<< "$release") || fail "The latest RustDesk release has no verified $package_name asset."
    IFS=$'\t' read -r url digest <<< "$asset"
    [[ $url == "https://github.com/rustdesk/rustdesk/releases/download/$version/$package_name" ]] ||
        fail "RustDesk release asset URL is unexpected."
    sha256=${digest#sha256:}
    installed=$(dpkg-query -W -f='${Version}' rustdesk 2>/dev/null || true)
    if [[ -n $installed ]] && dpkg --compare-versions "$installed" ge "$version"; then
        printf 'RustDesk %s is already installed; latest GitHub release is %s.\n' "$installed" "$version"
        return 0
    fi
    tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/streaming-rustdesk.XXXXXX") || return
    package="$tmpdir/$package_name"
    trap 'rm -f -- "$package"; rmdir -- "$tmpdir" 2>/dev/null || true' EXIT
    curl -fLsS --retry 2 --output "$package" "$url" || fail "Could not download RustDesk $version."
    printf '%s  %s\n' "$sha256" "$package" | sha256sum -c - ||
        fail "RustDesk package checksum does not match the GitHub release."
    sudo apt-get install -y "$package" || fail "APT could not install RustDesk $version."
)
