#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

STREAMING_ROOT=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "$STREAMING_ROOT/lib/platform.sh"

STREAMING_PLATFORM=$(platform_detect)
case ${1:-} in
    ''|auto)
        if [[ $STREAMING_PLATFORM == termux ]]; then target=moonlight; else target=sunshine; fi
        ;;
    -h|--help)
        printf '%s\n' 'Usage: ./install.sh [sunshine|moonlight|both [PACKAGE.deb]]'
        exit 0
        ;;
    sunshine|moonlight|both) target=$1 ;;
    *) fail "Unknown component: $1. See --help." ;;
esac
(( $# <= 2 )) || fail "See --help."
(( EUID != 0 )) || fail "Run ./install.sh as your normal user."
case $target in both) roles=(sunshine moonlight) ;; *) roles=("$target") ;; esac
package_file=${2:-}
if [[ $STREAMING_PLATFORM == termux ]]; then
    [[ $target == moonlight && $# -le 1 ]] || fail "Termux supports only Moonlight Android."
    bin_dir="$PREFIX/bin"
else
    bin_dir="$HOME/.local/bin"
fi

for role in "${roles[@]}"; do
    destination="$bin_dir/$role"
    entry="$STREAMING_ROOT/run_${role}.sh"
    if [[ -e $destination || -L $destination ]]; then
        [[ -L $destination && $destination -ef $entry ]] ||
            fail "Existing $destination. Move the old wrapper aside before installing."
    fi
done

if [[ $STREAMING_PLATFORM == debian ]]; then
    if (( $# == 2 )); then
        [[ -f $package_file && $target != both ]] || fail "Give one existing .deb for one component."
        package_file=$(realpath -- "$package_file")
        expected=$target
        [[ $target != moonlight ]] || expected=moonlight-qt
        [[ $(dpkg-deb --field "$package_file" Package) == "$expected" ]] ||
            fail "Expected Debian package $expected."
        sudo apt-get install "$package_file"
    fi
    for role in "${roles[@]}"; do
        if [[ $role == sunshine ]] && ! streaming_binary sunshine "${SUNSHINE_BIN:-}" >/dev/null; then
            command -v curl >/dev/null || fail "Install curl to configure the official Sunshine repository."
            curl -1sLf 'https://dl.cloudsmith.io/public/lizardbyte/stable/cfg/setup/bash.deb.sh' |
                sudo -E bash
            sudo apt-get update
            sudo apt-get install sunshine
        elif [[ $role == moonlight ]] && ! streaming_binary moonlight-qt "${MOONLIGHT_BIN:-}" >/dev/null; then
            fail "Install Moonlight Qt before linking its launcher."
        fi
    done
    for role in "${roles[@]}"; do
        if [[ $role == sunshine ]]; then
            streaming_binary sunshine "${SUNSHINE_BIN:-}" >/dev/null ||
                fail "Sunshine installation did not provide an executable."
        else
            streaming_binary moonlight-qt "${MOONLIGHT_BIN:-}" >/dev/null ||
                fail "Moonlight Qt installation did not provide an executable."
        fi
    done
fi

mkdir -p -- "$bin_dir"
for role in "${roles[@]}"; do
    destination="$bin_dir/$role"
    entry="$STREAMING_ROOT/run_${role}.sh"
    [[ -L $destination ]] || ln -sT -- "$entry" "$destination"
    [[ $destination -ef $entry && -x $destination ]] || fail "Could not verify $destination."
    printf '%s\n' "$destination"
done
