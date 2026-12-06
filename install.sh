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
        printf '%s\n' 'Usage: ./install.sh [sunshine|moonlight|rustdesk|rustdesk-vpn-only|both]'
        exit 0
        ;;
    sunshine|moonlight|rustdesk|rustdesk-vpn-only|both) target=$1 ;;
    *) fail "Unknown component: $1. See --help." ;;
esac
(( $# <= 1 )) || fail "See --help."
(( EUID != 0 )) || fail "Run ./install.sh as your normal user."
if [[ $target == rustdesk-vpn-only ]]; then
    [[ $STREAMING_PLATFORM == debian ]] ||
        fail "RustDesk Tailscale-only setup is Debian-only."
    streaming_binary rustdesk "${RUSTDESK_BIN:-}" >/dev/null ||
        fail "Install RustDesk first with ./install.sh rustdesk."
    # shellcheck source=/dev/null
    source "$STREAMING_ROOT/lib/platforms/debian-rustdesk-vpn-only.sh"
    debian_rustdesk_vpn_only enable
    exit 0
fi
case $target in both) roles=(sunshine moonlight) ;; *) roles=("$target") ;; esac
links=(streaming)
for role in "${roles[@]}"; do
    [[ $role == rustdesk ]] || links+=("$role")
done
if [[ $STREAMING_PLATFORM == termux ]]; then
    [[ $target == moonlight ]] ||
        fail "RustDesk Android is managed through its APK. Run ./install.sh rustdesk on Debian to manage the server."
    bin_dir="$PREFIX/bin"
else
    bin_dir="$HOME/.local/bin"
fi

# Older releases linked the official RustDesk command name to our CLI.
# Remove only that known stale symlink; never replace a real executable.
rustdesk_link="$bin_dir/rustdesk"
if [[ -L $rustdesk_link && $(readlink -f -- "$rustdesk_link") == "$STREAMING_ROOT/streaming" ]]; then
    rm -- "$rustdesk_link"
fi

if [[ $STREAMING_PLATFORM == debian ]]; then
    for role in "${roles[@]}"; do
        if [[ $role == sunshine ]]; then
            streaming_binary sunshine "${SUNSHINE_BIN:-}" >/dev/null ||
                fail "Install Sunshine from your trusted Debian package source first."
        elif [[ $role == moonlight ]]; then
            streaming_binary moonlight-qt "${MOONLIGHT_BIN:-}" >/dev/null ||
                fail "Install Moonlight Qt from your trusted package source first."
        fi
    done
    if [[ $target == rustdesk ]]; then
        if ! streaming_binary rustdesk "${RUSTDESK_BIN:-}" >/dev/null; then
            # shellcheck source=/dev/null
            source "$STREAMING_ROOT/lib/install/debian.sh"
            streaming_install_rustdesk_debian
        fi
        streaming_binary rustdesk "${RUSTDESK_BIN:-}" >/dev/null ||
            fail "RustDesk installation did not provide an executable."
    fi
fi

for name in "${links[@]}"; do
    destination="$bin_dir/$name"
    entry="$STREAMING_ROOT/streaming"
    if [[ -e $destination || -L $destination ]]; then
        if [[ -L $destination && ! $destination -ef $entry ]]; then
            old_target=$(readlink -f -- "$destination")
            case $old_target in
                "$STREAMING_ROOT/run_sunshine.sh"|"$STREAMING_ROOT/run_moonlight.sh") ;;
                *) fail "Existing $destination is not a streaming wrapper." ;;
            esac
        elif [[ ! -L $destination ]]; then
            fail "Existing $destination is not a streaming symlink."
        fi
    fi
done

mkdir -p -- "$bin_dir"
for name in "${links[@]}"; do
    destination="$bin_dir/$name"
    entry="$STREAMING_ROOT/streaming"
    if [[ -L $destination && ! $destination -ef $entry ]]; then
        ln -sfnT -- "$entry" "$destination"
    elif [[ ! -L $destination ]]; then
        ln -sT -- "$entry" "$destination"
    fi
    [[ $destination -ef $entry && -x $destination ]] || fail "Could not verify $destination."
    printf '%s\n' "$destination"
done
