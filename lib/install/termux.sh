#!/usr/bin/env bash

# Android owns APK installation. Open its confirmation UI, then let a second
# idempotent install.sh run create the Termux command link.
streaming_install_rustdesk_termux() {
    local version=1.5.1
    local sha256=cfc44193ef96dd601d25c9a29f1aa5385effdbaae33d2abbb1d88495797f6b84
    local package=com.carriez.flutter_hbb
    local apk_name="rustdesk-$version-aarch64-signed.apk"
    local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/streaming" apk
    if pm path "$package" >/dev/null 2>&1; then
        printf '%s\n' 'RustDesk Android is already installed.'
        return 0
    fi
    [[ $(getprop ro.product.cpu.abi) == arm64-v8a ]] ||
        fail "This verified RustDesk APK requires arm64-v8a Android."
    command -v curl >/dev/null || fail "Install curl in Termux to fetch the official RustDesk APK."
    command -v sha256sum >/dev/null || fail "Install coreutils in Termux to verify the RustDesk APK."
    command -v termux-open >/dev/null || fail "Install termux-tools to open Android's APK installer."
    mkdir -p -- "$cache_dir"
    apk="$cache_dir/$apk_name"
    if [[ ! -f $apk ]] || ! printf '%s  %s\n' "$sha256" "$apk" | sha256sum -c - >/dev/null 2>&1; then
        curl -fL --retry 2 --output "$apk" \
            "https://github.com/rustdesk/rustdesk/releases/download/$version/$apk_name" ||
            fail "Could not download the official RustDesk Android APK."
    fi
    printf '%s  %s\n' "$sha256" "$apk" | sha256sum -c - ||
        fail "RustDesk APK checksum does not match the official release."
    termux-open "$apk" || fail "Could not open Android's package installer."
    export STREAMING_ANDROID_INSTALL_PENDING=1
    printf '%s\n' 'Confirm installation in Android, then run ./install.sh rustdesk again to link the command.'
}
