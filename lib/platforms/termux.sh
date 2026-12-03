#!/usr/bin/env bash
# Open the installed Android client from the foreground Termux session.
android_moonlight() {
    [[ $1 == start && $# == 1 ]] ||
        fail "Use moonlight start and manage the stream in Moonlight Android."
    command -v am >/dev/null || fail "Android activity manager not found. Open Moonlight from the app drawer."
    am start -a android.intent.action.MAIN \
        -c android.intent.category.LAUNCHER -n com.limelight/.PcView
}

# Manage only the RustDesk Android activity; Android owns capture permissions.
android_rustdesk() {
    local package=com.carriez.flutter_hbb pid
    if ! command -v pm >/dev/null || ! pm path "$package" >/dev/null 2>&1; then
        fail "RustDesk Android is not installed. Install it from Google Play or the official RustDesk release."
    fi
    case $1 in
        start)
            am start -a android.intent.action.MAIN \
                -c android.intent.category.LAUNCHER -n "$package/.MainActivity"
            ;;
        stop)
            am force-stop "$package"
            ;;
        restart)
            am force-stop "$package"
            am start -a android.intent.action.MAIN \
                -c android.intent.category.LAUNCHER -n "$package/.MainActivity"
            ;;
        status)
            pid=$(pidof "$package" 2>/dev/null || true)
            if [[ -n $pid ]]; then
                printf 'RustDesk Android is running (pid %s).\n' "$pid"
            else
                printf '%s\n' 'RustDesk Android is installed and stopped.'
            fi
            ;;
        logs)
            pid=$(pidof "$package" 2>/dev/null || true)
            [[ -n $pid ]] || { printf '%s\n' 'RustDesk Android is not running.'; return 0; }
            logcat -d --pid="$pid" -t 100
            ;;
    esac
}
