#!/usr/bin/env bats
load helpers

setup() { setup_env; }

stub_latest_rustdesk() {
    cat > "$1/bin/curl" <<'SH'
#!/usr/bin/env bash
printf '%s\n' '{"tag_name":"1.5.3","assets":[{"name":"rustdesk-1.5.3-x86_64.deb","digest":"sha256:0000000000000000000000000000000000000000000000000000000000000000","browser_download_url":"https://github.com/rustdesk/rustdesk/releases/download/1.5.3/rustdesk-1.5.3-x86_64.deb"}]}'
SH
    cat > "$1/bin/dpkg-query" <<'SH'
#!/usr/bin/env bash
printf '1.5.3'
SH
    chmod +x "$1/bin/curl" "$1/bin/dpkg-query"
}

@test "Sunshine rejects Termux before invoking a service manager" {
    run env TERMUX_VERSION=test "$REPO/streaming" sunshine start
    [ "$status" -eq 1 ]
    [[ "$output" == *"Sunshine runs on Debian only"* ]]
}

@test "old force-xorg flag cannot stop the desktop" {
    run "$REPO/streaming" sunshine stop --force-xorg
    [ "$status" -eq 1 ]
    [[ "$output" == *"takes no arguments"* ]]
}

@test "global help groups every subcommand and supports all help aliases" {
    for flag in -h --help; do
        run "$REPO/streaming" "$flag"
        [ "$status" -eq 0 ]
    [[ "$output" == *"Sunshine"* && "$output" == *"Moonlight"* && "$output" == *"RustDesk"* ]]
        [[ "$output" == *"start"* && "$output" == *"stop"* && "$output" == *"logs"* ]]
        [[ "$output" != *$'\033['* ]]
    done
    run "$REPO/streaming"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage"* && "$output" == *"Examples"* ]]
}

@test "install preserves the RustDesk command and exposes service controls through streaming" {
    tmp="$BATS_TEST_TMPDIR/rustdesk-home"
    mkdir -p "$tmp/bin"
    cat > "$tmp/bin/rustdesk" <<'SH'
#!/usr/bin/env bash
exit 0
SH
    chmod +x "$tmp/bin/rustdesk"
    stub_latest_rustdesk "$tmp"
    run env HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" bash "$REPO/install.sh" rustdesk
    [ "$status" -eq 0 ]
    [ ! -e "$tmp/.local/bin/rustdesk" ]
    [ "$(readlink -f "$tmp/.local/bin/streaming")" = "$REPO/streaming" ]
    run "$tmp/.local/bin/streaming" --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"RustDesk"* && "$output" == *"Moonlight"* ]]
    run env HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" bash "$REPO/install.sh" rustdesk
    [ "$status" -eq 0 ]
    [ ! -e "$tmp/.local/bin/rustdesk" ]
    [ "$(readlink -f "$tmp/.local/bin/streaming")" = "$REPO/streaming" ]
    run "$tmp/.local/bin/streaming" rustdesk --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage: streaming rustdesk"* ]]
}

@test "RustDesk install removes only the old wrapper symlink" {
    tmp="$BATS_TEST_TMPDIR/legacy-rustdesk-home"
    mkdir -p "$tmp/.local/bin" "$tmp/bin"
    ln -s "$REPO/streaming" "$tmp/.local/bin/rustdesk"
    cat > "$tmp/bin/rustdesk" <<'SH'
#!/usr/bin/env bash
exit 0
SH
    chmod +x "$tmp/bin/rustdesk"
    stub_latest_rustdesk "$tmp"
    run env HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" bash "$REPO/install.sh" rustdesk
    [ "$status" -eq 0 ]
    [ ! -L "$tmp/.local/bin/rustdesk" ]
    [ -x "$tmp/bin/rustdesk" ]
    [ "$(readlink -f "$tmp/.local/bin/streaming")" = "$REPO/streaming" ]
}

@test "RustDesk Debian installer skips the latest installed release" {
    source "$REPO/lib/install/debian.sh"
    curl() { printf '%s\n' '{"tag_name":"1.5.3","assets":[{"name":"rustdesk-1.5.3-x86_64.deb","digest":"sha256:0000000000000000000000000000000000000000000000000000000000000000","browser_download_url":"https://github.com/rustdesk/rustdesk/releases/download/1.5.3/rustdesk-1.5.3-x86_64.deb"}]}'; }
    dpkg-query() { printf '1.5.3'; }
    run streaming_install_rustdesk_debian
    [ "$status" -eq 0 ]
    [[ "$output" == *"1.5.3 is already installed"* ]]
}

@test "RustDesk Debian installer verifies and upgrades an older release" {
    source "$REPO/lib/install/debian.sh"
    local hash fixture
    hash=$(printf 'fake-deb' | sha256sum)
    hash=${hash%% *}
    fixture="{\"tag_name\":\"1.5.3\",\"assets\":[{\"name\":\"rustdesk-1.5.3-x86_64.deb\",\"digest\":\"sha256:$hash\",\"browser_download_url\":\"https://github.com/rustdesk/rustdesk/releases/download/1.5.3/rustdesk-1.5.3-x86_64.deb\"}]}"
    dpkg-query() { printf '1.5.1'; }
    curl() {
        local argument previous=
        for argument in "$@"; do
            if [[ $previous == --output ]]; then printf 'fake-deb' > "$argument"; return; fi
            previous=$argument
        done
        printf '%s\n' "$fixture"
    }
    sudo() { printf 'sudo %s\n' "$*"; }
    run streaming_install_rustdesk_debian
    [[ $status -eq 0 ]] || printf '%s\n' "$output" >&3
    [ "$status" -eq 0 ]
    [[ "$output" == *'OK'* ]]
    [[ "$output" == *'sudo apt-get install -y '* ]]
}

@test "install links Sunshine name to the unified streaming CLI" {
    # Exercise the installer's linking logic in an isolated HOME/PATH.
    tmp="$BATS_TEST_TMPDIR/install-home"
    mkdir -p "$tmp/bin"
    cat > "$tmp/bin/sunshine" <<'SH'
#!/usr/bin/env bash
exit 0
SH
    chmod +x "$tmp/bin/sunshine"
    run env HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" bash "$REPO/install.sh" sunshine
    [ "$status" -eq 0 ]
    [ "$(readlink -f "$tmp/.local/bin/sunshine")" = "$REPO/streaming" ]
    run "$tmp/.local/bin/sunshine" --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage: streaming sunshine"* ]]
}

@test "Sunshine probes the caller's display and starts only its dedicated unit" {
    source "$REPO/lib/platforms/debian.sh"
    systemctl() { return 1; }
    pgrep() { return 1; }
    streaming_binary() { printf '%s\n' /usr/bin/sunshine; }
    xrandr() { [[ $DISPLAY == :7 && $XAUTHORITY == '/tmp/test cookie' ]]; }
    systemd-run() { printf '<%s>\n' "$@"; }
    export DISPLAY=:7 XAUTHORITY='/tmp/test cookie'
    run debian_service sunshine start
    [ "$status" -eq 0 ]
    [[ "$output" == *'<--unit=streaming-sunshine.service>'* ]]
    [[ "$output" == *'<--setenv=XAUTHORITY=/tmp/test cookie>'* ]]
    [[ "$output" == *'</usr/bin/sunshine>'* ]]
}

@test "RustDesk delegates to the package system service idempotently" {
    source "$REPO/lib/platforms/debian.sh"
    systemctl() { [[ $* != *is-active* ]] && return 0; return 3; }
    sudo() { printf '<%s>\n' "$@"; }
    run debian_service rustdesk start
    [ "$status" -eq 0 ]
    [[ "$output" == *'<systemctl>'* && "$output" == *'<start>'* && "$output" == *'<rustdesk.service>'* ]]
    systemctl() { return 0; }
    run debian_service rustdesk start
    [ "$status" -eq 0 ]
    [[ "$output" == *'already running'* ]]
    systemctl() { printf 'Failed to connect to system bus\n' >&2; return 1; }
    run debian_service rustdesk status
    [ "$status" -eq 1 ]
    [[ "$output" == *'Cannot query rustdesk.service'* ]]
}

@test "RustDesk status includes the server ID when active" {
    source "$REPO/lib/platforms/debian.sh"
    systemctl() {
        if [[ $* == *is-active* ]]; then return 0; fi
        printf 'RustDesk service status\n'
    }
    command() { builtin command "$@"; }
    rustdesk() { [[ $1 == --get-id ]] && printf '54053751\n'; }
    run debian_service rustdesk status
    [ "$status" -eq 0 ]
    [[ "$output" == *'RustDesk service status'* ]]
    [[ "$output" == *'RustDesk ID: 54053751'* ]]
}

@test "Moonlight keeps the app name as a single literal argument" {
    source "$REPO/lib/platforms/debian.sh"
    systemctl() { return 1; }
    streaming_binary() { printf '%s\n' /usr/bin/moonlight-qt; }
    systemd-run() { printf '<%s>\n' "$@"; }
    export DISPLAY=:7
    run debian_service moonlight start db2 'My $Desktop'
    [ "$status" -eq 0 ]
    [[ "$output" == *$'<stream>\n<db2>\n<My $$Desktop>'* ]]
}

@test "Termux opens the Android client through the activity manager" {
    source "$REPO/lib/platforms/termux.sh"
    am() { printf '<%s>\n' "$@"; }
    run android_moonlight start
    [ "$status" -eq 0 ]
    [[ "$output" == *'<com.limelight/.PcView>'* ]]
}

@test "Termux leaves RustDesk Android to its APK" {
    run env TERMUX_VERSION=test "$REPO/streaming" rustdesk start
    [ "$status" -eq 1 ]
    [[ "$output" == *"managed through its APK"* ]]
}
