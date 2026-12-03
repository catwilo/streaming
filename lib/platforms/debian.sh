#!/usr/bin/env bash
# Manage only our Debian user units. The desktop owns X11 and its credentials.
debian_service() {
    local role=$1 action=$2
    shift 2
    local unit="streaming-$role.service"
    case $action in
        status)
            if ! systemctl --user is-active --quiet "$unit"; then
                printf '%s is stopped.\n' "$role"
                return 0
            fi
            systemctl --user status --no-pager "$unit"
            ;;
        logs)
            local state
            state=$(systemctl --user show -p LoadState --value "$unit") || return
            if [[ $state == not-found ]]; then
                printf '%s has no service log yet.\n' "$role"
                return 0
            fi
            journalctl --user --unit "$unit" --no-pager -n 100
            ;;
        stop)
            local state
            state=$(systemctl --user show -p LoadState --value "$unit") || return
            if [[ $state == not-found ]]; then
                printf '%s is stopped.\n' "$role"
            else
                systemctl --user stop "$unit"
            fi
            ;;
        restart) systemctl --user restart "$unit" ;;
        start) _debian_start "$role" "$unit" "$@" ;;
    esac
}
_debian_start() {
    local role=$1 unit=$2 binary value key unset_env=""
    shift 2
    local -a args=() properties=() environment=()
    if systemctl --user is-active --quiet "$unit"; then
        printf '%s is already running.\n' "$role"
        return 0
    fi
    if [[ $role == sunshine ]]; then
        local manager_env manager_display manager_xauthority
        manager_env=$(systemctl --user show-environment) ||
            fail "Cannot read the systemd user environment."
        while IFS= read -r value; do
            case $value in
                DISPLAY=*) manager_display=${value#DISPLAY=} ;;
                XAUTHORITY=*) manager_xauthority=${value#XAUTHORITY=} ;;
            esac
        done <<< "$manager_env"
        export DISPLAY="${DISPLAY:-$manager_display}"
        export XAUTHORITY="${XAUTHORITY:-$manager_xauthority}"
        if pgrep -u "$EUID" -x sunshine >/dev/null; then
            fail "Another Sunshine is already running. Use that instance or stop it through its own manager."
        fi
        binary=$(streaming_binary sunshine "${SUNSHINE_BIN:-}") ||
            fail "Sunshine missing. Run ./install.sh sunshine."
        [[ -n $DISPLAY ]] || fail "No DISPLAY in the X11 session. Restart i3 to publish it to systemd."
        command -v xrandr >/dev/null || fail "Install x11-xserver-utils to check X11."
        xrandr --query >/dev/null ||
            fail "Cannot open DISPLAY=$DISPLAY. Run as the desktop user with its XAUTHORITY."
        properties=(-p Restart=on-failure -p RestartSec=5s -p StartLimitBurst=3 -p StartLimitIntervalSec=60s)
    else
        binary=$(streaming_binary moonlight-qt "${MOONLIGHT_BIN:-}") ||
            fail "Moonlight Qt missing. Run ./install.sh moonlight."
        [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]] ||
            fail "Run from the Debian graphical session."
        if (( $# == 2 )); then
            [[ -n $1 && -n $2 && $1 != -* ]] || fail "Expected a host and app."
            args=(stream "$1" "$2")
        fi
    fi
    for key in DISPLAY XAUTHORITY WAYLAND_DISPLAY XDG_SESSION_TYPE LIBVA_DRIVER_NAME LIBVA_DRIVERS_PATH; do
        if [[ -v $key ]]; then
            value=${!key}
            environment+=(--setenv="$key=$value")
        else
            unset_env+=" $key"
        fi
    done
    if [[ -n $unset_env ]]; then
        environment+=(-p "UnsetEnvironment=${unset_env# }")
    fi
    for key in "${!args[@]}"; do
        args[key]=${args[key]//\$/\$\$}
    done
    systemd-run --user --no-ask-password --collect --service-type=exec \
        --unit="$unit" "${properties[@]}" "${environment[@]}" -- "$binary" "${args[@]}"
}
