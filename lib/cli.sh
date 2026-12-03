#!/usr/bin/env bash
# Validate CLI arguments and dispatch to one platform implementation.
streaming_cli() {
    local role=$1 action=${2:-}
    shift
    if [[ -z $action ]]; then
        action=help
    else
        shift
    fi
    case $action in
        help|-h|--help)
            if [[ $role == sunshine ]]; then
                printf '%s\n' \
                    'Usage: sunshine start|status|logs|restart|stop' \
                    'Start from the Debian desktop terminal so Sunshine inherits its X11 session.'
            else
                printf '%s\n' \
                    'Usage: moonlight start|status|logs|restart|stop' \
                    'On Termux, start opens Moonlight Android. On Debian, start opens Moonlight Qt.'
            fi
            return 0
            ;;
        start)
            if (( $# )) && [[ $role != moonlight || $# != 2 ]]; then
                fail "Use start without arguments, or moonlight start HOST APP."
            fi
            ;;
        stop|restart|status|logs)
            (( $# == 0 )) || fail "$action takes no arguments."
            ;;
        *) fail "Unknown command: $action. Run $role --help." ;;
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
