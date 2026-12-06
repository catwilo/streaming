#!/usr/bin/env bash
# Validate CLI arguments and dispatch to one platform implementation.
streaming_cli() {
    local role=${1:-} action=${2:-}
    if [[ $role != sunshine && $role != moonlight && $role != rustdesk ]]; then
        fail "Usage: streaming sunshine|moonlight|rustdesk COMMAND."
    fi
    shift
    if [[ -z $action ]]; then
        action=help
    else
        shift
    fi
    case $action in
        help|-h|--help)
            if [[ $role == rustdesk ]]; then
                printf '%s\n' 'Usage: streaming rustdesk start|status|logs|restart|stop'
                printf '%s\n' '       streaming rustdesk vpn-only status|enable|disable'
            else
                printf 'Usage: streaming %s start|status|logs|restart|stop\n' "$role"
            fi
            if [[ $role == sunshine ]]; then
                printf '%s\n' 'Start from the Debian desktop terminal or its user systemd manager.'
            elif [[ $role == moonlight ]]; then
                printf '%s\n' 'Termux opens Moonlight Android; Debian opens Moonlight Qt.'
            else
                printf '%s\n' 'RustDesk service commands are Debian-only; use the Android APK directly on tx2.'
            fi
            return 0
            ;;
        start)
            if [[ $role == moonlight ]]; then
                (( $# == 0 || $# == 2 )) || fail "Use moonlight start or moonlight start HOST APP."
            elif (( $# )); then
                fail "$role start takes no arguments."
            fi
            ;;
        vpn-only)
            [[ $role == rustdesk ]] || fail "vpn-only is available for RustDesk only."
            (( $# == 1 )) || fail "Use rustdesk vpn-only status|enable|disable."
            case $1 in status|enable|disable) ;; *) fail "Use rustdesk vpn-only status|enable|disable." ;; esac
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
    if [[ $action == vpn-only ]]; then
        [[ $STREAMING_PLATFORM == debian ]] || fail "RustDesk network restrictions require Debian."
        # shellcheck source=/dev/null
        source "$STREAMING_ROOT/lib/platforms/debian-rustdesk-vpn-only.sh"
        debian_rustdesk_vpn_only "$@"
        return
    fi
    if [[ $STREAMING_PLATFORM == termux ]]; then
        case $role in
            moonlight) android_moonlight "$action" "$@" ;;
            rustdesk) fail "RustDesk on Android is managed through its APK; RustDesk service commands run on Debian." ;;
            sunshine) fail "Sunshine runs on Debian only." ;;
        esac
    else
        debian_service "$role" "$action" "$@"
    fi
}
