#!/usr/bin/env bash
# Limit the package RustDesk service to Tailscale IP traffic using systemd.
debian_rustdesk_vpn_only() {
    local action=${1:-} dropin=/etc/systemd/system/rustdesk.service.d/90-streaming-tailscale-only.conf
    local config policy
    case $action in
        status)
            systemctl show -p IPAddressAllow -p IPAddressDeny rustdesk.service
            ;;
        enable)
            policy=$(_debian_rustdesk_vpn_only_policy) || return
            case $policy in
                tailscale)
                    printf '%s\n' 'RustDesk Tailscale-only filter is already enabled.'
                    return 0
                    ;;
                none) ;;
                *) fail "RustDesk already has another IP access policy; inspect it before changing the filter." ;;
            esac
            tailscale status ||
                fail "Tailscale is not connected; refusing to change RustDesk network policy."
            ip link show dev tailscale0 ||
                fail "Tailscale interface tailscale0 is unavailable."
            systemctl is-active --quiet rustdesk.service ||
                fail "Start rustdesk.service before enabling the Tailscale-only filter."
            config=$STREAMING_ROOT/config/rustdesk-tailscale-only.conf
            sudo install -D -m 0644 "$config" "$dropin" || return
            if ! sudo systemctl daemon-reload; then
                printf '%s\n' 'Systemd reload failed; clearing the unit IP policy.' >&2
                _debian_rustdesk_vpn_only_reset "$dropin" ||
                    fail "Policy rollback failed. Run rustdesk vpn-only disable after fixing systemd."
                fail "Could not reload the Tailscale-only filter; the unit IP policy was cleared."
            fi
            if ! sudo systemctl restart rustdesk.service; then
                printf '%s\n' 'RustDesk restart failed; clearing the unit IP policy.' >&2
                _debian_rustdesk_vpn_only_reset "$dropin" ||
                    fail "Policy rollback failed. Run rustdesk vpn-only disable after fixing systemd."
                fail "Could not enable the Tailscale-only filter; the unit IP policy was cleared."
            fi
            if ! systemctl is-active --quiet rustdesk.service; then
                printf '%s\n' 'RustDesk did not become active; clearing the unit IP policy.' >&2
                _debian_rustdesk_vpn_only_reset "$dropin" ||
                    fail "Policy rollback failed. Run rustdesk vpn-only disable after fixing systemd."
                fail "RustDesk failed its post-restart check; the unit IP policy was cleared."
            fi
            printf '%s\n' 'RustDesk is restricted to loopback and Tailscale address ranges.'
            ;;
        disable)
            policy=$(_debian_rustdesk_vpn_only_policy) || return
            case $policy in
                none)
                    printf '%s\n' 'RustDesk Tailscale-only filter is not enabled.'
                    return 0
                    ;;
                tailscale) ;;
                *) fail "RustDesk has a different IP access policy; refusing to reset it." ;;
            esac
            _debian_rustdesk_vpn_only_reset "$dropin" || return
            printf '%s\n' 'RustDesk Tailscale-only filter disabled.'
            ;;
        *) fail "Use rustdesk vpn-only status|enable|disable." ;;
    esac
}

_debian_rustdesk_vpn_only_policy() {
    local allow deny
    allow=$(systemctl show -p IPAddressAllow --value rustdesk.service) || return
    deny=$(systemctl show -p IPAddressDeny --value rustdesk.service) || return
    if [[ -z $allow && -z $deny ]]; then
        printf '%s\n' none
    elif { _debian_rustdesk_values_match "$allow" 'localhost 100.64.0.0/10 fd7a:115c:a1e0::/48' ||
           _debian_rustdesk_values_match "$allow" '127.0.0.0/8 ::1/128 100.64.0.0/10 fd7a:115c:a1e0::/48'; } &&
         { _debian_rustdesk_values_match "$deny" any ||
           _debian_rustdesk_values_match "$deny" '0.0.0.0/0 ::/0'; }; then
        printf '%s\n' tailscale
    else
        printf '%s\n' custom
    fi
}

_debian_rustdesk_values_match() {
    local actual=$1 expected=$2 item candidate found
    local IFS=$' \t'
    local -a actual_values=() expected_values=()
    read -r -a actual_values <<< "$actual"
    read -r -a expected_values <<< "$expected"
    (( ${#actual_values[@]} == ${#expected_values[@]} )) || return 1
    for item in "${expected_values[@]}"; do
        found=0
        for candidate in "${actual_values[@]}"; do
            if [[ $candidate == "$item" ]]; then
                found=1
                break
            fi
        done
        (( found == 1 )) || return 1
    done
    return 0
}

_debian_rustdesk_vpn_only_reset() {
    local dropin=$1 config=$STREAMING_ROOT/config/rustdesk-tailscale-reset.conf
    sudo install -D -m 0644 "$config" "$dropin" || return
    sudo systemctl daemon-reload || return
    sudo systemctl restart rustdesk.service
}
