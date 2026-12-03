#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

STREAMING_ROOT=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "$STREAMING_ROOT/lib/platform.sh"

case ${1:-} in
    ''|-h|--help)
        printf '%s\n' 'Usage: ./install.sh sunshine|moonlight|both [PACKAGE.deb]' \
            'Use PACKAGE.deb on Debian to install a trusted package for one component.'
        exit 0
        ;;
    sunshine|moonlight|both) target=$1 ;;
    *) fail "Unknown component: $1. See --help." ;;
esac
(( $# <= 2 )) || fail "See --help."
(( EUID != 0 )) || fail "Run ./install.sh as your normal user."
STREAMING_PLATFORM=$(platform_detect)
case $target in
    both) roles=(sunshine moonlight) ;;
    *) roles=("$target") ;;
esac
package_file=${2:-}
if [[ $STREAMING_PLATFORM == termux ]]; then
    [[ $target == moonlight && $# == 1 ]] ||
        fail "Termux supports only the installed Moonlight Android client."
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
        [[ -f $package_file && $target != both ]] ||
            fail "Give one existing .deb for either sunshine or moonlight."
        package_file=$(realpath -- "$package_file")
        expected=$target
        [[ $target != moonlight ]] || expected=moonlight-qt
        [[ $(dpkg-deb --field "$package_file" Package) == "$expected" ]] ||
            fail "Expected a Debian package named $expected."
        sudo apt-get install "$package_file"
    fi
    for role in "${roles[@]}"; do
        if [[ $role == sunshine ]]; then
            streaming_binary sunshine "${SUNSHINE_BIN:-}" ||
                fail "Install a trusted Sunshine package with ./install.sh sunshine /path/to/sunshine.deb."
        else
            streaming_binary moonlight-qt "${MOONLIGHT_BIN:-}" ||
                fail "Install Moonlight Qt first, or pass its official .deb for this Debian architecture."
        fi
    done
fi

mkdir -p -- "$bin_dir"
for role in "${roles[@]}"; do
    destination="$bin_dir/$role"
    entry="$STREAMING_ROOT/run_${role}.sh"
    if [[ ! -L $destination ]]; then
        ln -sT -- "$entry" "$destination"
    fi
    [[ $destination -ef $entry && -x $destination ]] ||
        fail "Could not verify $destination."
    printf '%s\n' "$destination"
done
