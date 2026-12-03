#!/usr/bin/env bash
# Validate CLI arguments and dispatch to one platform implementation.
streaming_cli() {
    local role=$1 action=${2:-}
    shift
    case $action in
        ''|-h|--help)
            if [[ $role == sunshine ]]; then
                printf '%s\n' 'sunshine start|stop|restart|status|logs (Debian X11)'
            else
                printf '%s\n' 'moonlight start (Termux and Debian)' \
                    'moonlight start HOST APP | stop | restart | status | logs (Debian)'
            fi
            return 0
            ;;
    esac
    shift
    case $action in
        start)
            if (( $# )) && [[ $role != moonlight || $# != 2 ]]; then
                fail "Use start without arguments, or moonlight start HOST APP on Debian."
            fi
            ;;
        stop|restart|status|logs)
            (( $# == 0 )) || fail "$action takes no arguments. The desktop is managed separately."
            ;;
        *) fail "Unknown command: $action. See --help." ;;
    esac
    (( EUID != 0 )) || fail "Run as the desktop or Termux user."
    STREAMING_PLATFORM=$(platform_detect)
    # shellcheck source=/dev/null
    source "$STREAMING_ROOT/lib/platforms/$STREAMING_PLATFORM.sh"
    if [[ $STREAMING_PLATFORM == termux ]]; then
        [[ $role == moonlight ]] || fail "Sunshine runs on Debian only."
        android_moonlight "$action" "$@"
    else
        debian_service "$role" "$action" "$@"
    fi
}
