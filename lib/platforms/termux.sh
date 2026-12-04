#!/usr/bin/env bash
# Open the installed Android client from the foreground Termux session.
android_moonlight() {
    [[ $1 == start && $# == 1 ]] ||
        fail "Use moonlight start and manage the stream in Moonlight Android."
    command -v am >/dev/null || fail "Android activity manager not found. Open Moonlight from the app drawer."
    am start -a android.intent.action.MAIN \
        -c android.intent.category.LAUNCHER -n com.limelight/.PcView
}
