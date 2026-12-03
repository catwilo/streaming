#!/usr/bin/env bash
# Validate CLI arguments and dispatch to one platform implementation.
streaming_cli() {
    local role=${1:-} action=${2:-}
    if [[ $role != sunshine && $role != moonlight ]]; then
        fail "Usage: streaming sunshine|moonlight COMMAND."
    fi
    shift
    if [[ -z $action ]]; then
        action=help
    else
        shift
    fi
    case $action in
        help|-h|--help)
            printf 'Usage: streaming %s start|status|logs|restart|stop\n' "$role"
            if [[ $role == sunshine ]]; then
                printf '%s\n' 'Start from the Debian desktop terminal or its user systemd manager.'
            else
                printf '%s\n' 'Termux opens Moonlight Android; Debian opens Moonlight Qt.'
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
