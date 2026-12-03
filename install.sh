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
        printf '%s\n' 'Usage: ./install.sh [sunshine|moonlight|both]'
        exit 0
        ;;
    sunshine|moonlight|both) target=$1 ;;
    *) fail "Unknown component: $1. See --help." ;;
esac
(( $# <= 1 )) || fail "See --help."
(( EUID != 0 )) || fail "Run ./install.sh as your normal user."
case $target in both) roles=(sunshine moonlight) ;; *) roles=("$target") ;; esac
if [[ $STREAMING_PLATFORM == termux ]]; then
    [[ $target == moonlight ]] || fail "Termux supports only Moonlight Android."
    bin_dir="$PREFIX/bin"
else
    bin_dir="$HOME/.local/bin"
fi

if [[ $STREAMING_PLATFORM == debian ]]; then
    for role in "${roles[@]}"; do
        if [[ $role == sunshine ]]; then
            streaming_binary sunshine "${SUNSHINE_BIN:-}" >/dev/null ||
                fail "Install Sunshine from your trusted Debian package source first."
        elif ! streaming_binary moonlight-qt "${MOONLIGHT_BIN:-}" >/dev/null; then
            fail "Install Moonlight Qt from your trusted package source first."
        fi
    done
fi

for role in "${roles[@]}"; do
    destination="$bin_dir/$role"
    entry="$STREAMING_ROOT/streaming"
    if [[ -e $destination || -L $destination ]]; then
        if [[ -L $destination && ! $destination -ef $entry ]]; then
            old_target=$(readlink -f -- "$destination")
            case $old_target in
                "$STREAMING_ROOT/run_sunshine.sh"|"$STREAMING_ROOT/run_moonlight.sh") ;;
                "$STREAMING_ROOT/streaming") ;;
                *) fail "Existing $destination is not a streaming wrapper." ;;
            esac
        elif [[ ! -L $destination ]]; then
            fail "Existing $destination is not a streaming symlink."
        fi
    fi
done

mkdir -p -- "$bin_dir"
for role in "${roles[@]}"; do
    destination="$bin_dir/$role"
    entry="$STREAMING_ROOT/streaming"
    if [[ -L $destination && ! $destination -ef $entry ]]; then
        ln -sfnT -- "$entry" "$destination"
    elif [[ ! -L $destination ]]; then
        ln -sT -- "$entry" "$destination"
    fi
    [[ $destination -ef $entry && -x $destination ]] || fail "Could not verify $destination."
    printf '%s\n' "$destination"
done
