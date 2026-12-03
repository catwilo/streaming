#!/usr/bin/env bats
load helpers

setup() { setup_env; }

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
        [[ "$output" == *"Sunshine"* && "$output" == *"Moonlight"* ]]
        [[ "$output" == *"start"* && "$output" == *"stop"* && "$output" == *"logs"* ]]
        [[ "$output" != *$'\033['* ]]
    done
    run "$REPO/streaming"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage"* && "$output" == *"Examples"* ]]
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
