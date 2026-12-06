load helpers
setup() { setup_env; }

@test "RustDesk Tailscale-only enable installs and restarts the unit" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    tailscale() { printf '100.85.12.63 db2\n'; }
    ip() { printf 'tailscale0: <POINTOPOINT>\n'; }
    systemctl() { return 0; }
    sudo() { printf 'sudo %s\n' "$*"; }
    run debian_rustdesk_vpn_only enable
    [ "$status" -eq 0 ]
    [[ "$output" == *"$REPO/config/rustdesk-tailscale-only.conf"* ]]
    [[ "$output" == *"systemctl daemon-reload"* ]]
    [[ "$output" == *"systemctl restart rustdesk.service"* ]]
}

@test "RustDesk Tailscale-only disable resets its active unit filter" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    systemctl() {
        if [[ $* == *IPAddressAllow* ]]; then
            printf '127.0.0.0/8 fd7a:115c:a1e0::/48 ::1/128 100.64.0.0/10\n'
        else
            printf '0.0.0.0/0 ::/0\n'
        fi
    }
    sudo() { printf 'sudo %s\n' "$*"; }
    run debian_rustdesk_vpn_only disable
    [ "$status" -eq 0 ]
    [[ "$output" == *"$REPO/config/rustdesk-tailscale-reset.conf"* ]]
    [[ "$output" == *"RustDesk Tailscale-only filter disabled."* ]]
}

@test "RustDesk Tailscale-only disable leaves an unset policy alone" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    systemctl() { return 0; }
    sudo() { printf 'unexpected sudo call\n'; }
    run debian_rustdesk_vpn_only disable
    [ "$status" -eq 0 ]
    [[ "$output" == *"filter is not enabled"* ]]
    [[ "$output" != *"unexpected sudo call"* ]]
}

@test "RustDesk Tailscale-only disable preserves another IP policy" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    systemctl() {
        if [[ $* == *IPAddressAllow* ]]; then printf '127.0.0.1\n'; else printf 'any\n'; fi
    }
    sudo() { printf 'unexpected sudo call\n'; }
    run debian_rustdesk_vpn_only disable
    [ "$status" -ne 0 ]
    [[ "$output" == *"refusing to reset it"* ]]
    [[ "$output" != *"unexpected sudo call"* ]]
}

@test "RustDesk Tailscale-only enable preserves another IP policy" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    tailscale() { printf '100.85.12.63 db2\n'; }
    ip() { return 0; }
    systemctl() {
        if [[ $* == *IPAddressAllow* ]]; then printf '127.0.0.1\n'; elif [[ $* == *IPAddressDeny* ]]; then printf 'any\n'; fi
        return 0
    }
    sudo() { printf 'unexpected sudo call\n'; }
    run debian_rustdesk_vpn_only enable
    [ "$status" -ne 0 ]
    [[ "$output" == *"already has another IP access policy"* ]]
    [[ "$output" != *"unexpected sudo call"* ]]
}

@test "RustDesk Tailscale-only enable clears policy after failed systemd reload" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    reload_count=0
    tailscale() { return 0; }
    ip() { return 0; }
    systemctl() { return 0; }
    sudo() {
        printf 'sudo %s\n' "$*"
        if [[ $* == "systemctl daemon-reload" ]]; then
            reload_count=$((reload_count + 1))
            (( reload_count == 1 )) && return 1
        fi
        return 0
    }
    run debian_rustdesk_vpn_only enable
    [ "$status" -ne 0 ]
    [[ "$output" == *"$REPO/config/rustdesk-tailscale-reset.conf"* ]]
    [[ "$output" == *"unit IP policy was cleared"* ]]
}

@test "RustDesk Tailscale-only enable restores policy after failed restart" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    restart_count=0
    tailscale() { return 0; }
    ip() { return 0; }
    systemctl() { return 0; }
    sudo() {
        printf 'sudo %s\n' "$*"
        if [[ $* == "systemctl restart rustdesk.service" ]]; then
            restart_count=$((restart_count + 1))
            (( restart_count == 1 )) && return 1
        fi
        return 0
    }
    run debian_rustdesk_vpn_only enable
    [ "$status" -ne 0 ]
    [[ "$output" == *"$REPO/config/rustdesk-tailscale-reset.conf"* ]]
    [[ "$output" == *"unit IP policy was cleared"* ]]
}

@test "RustDesk Tailscale-only enable stops if the interface is missing" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    systemctl() { return 0; }
    tailscale() { printf '100.85.12.63 db2\n'; }
    ip() { return 1; }
    sudo() { printf 'unexpected sudo call\n'; }
    run debian_rustdesk_vpn_only enable
    [ "$status" -ne 0 ]
    [[ "$output" == *"Tailscale interface tailscale0 is unavailable."* ]]
    [[ "$output" != *"unexpected sudo call"* ]]
}

@test "RustDesk Tailscale-only enable stops if Tailscale is disconnected" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    systemctl() { return 0; }
    tailscale() { return 1; }
    ip() { printf 'unexpected ip call\n'; }
    sudo() { printf 'unexpected sudo call\n'; }
    run debian_rustdesk_vpn_only enable
    [ "$status" -ne 0 ]
    [[ "$output" == *"Tailscale is not connected"* ]]
    [[ "$output" != *"unexpected ip call"* ]]
    [[ "$output" != *"unexpected sudo call"* ]]
}

@test "RustDesk Tailscale-only config allows loopback and Tailscale ranges" {
    run cat "$REPO/config/rustdesk-tailscale-only.conf"
    [ "$status" -eq 0 ]
    [[ "$output" == *"IPAddressDeny=any"* ]]
    [[ "$output" == *"IPAddressAllow=localhost 100.64.0.0/10 fd7a:115c:a1e0::/48"* ]]
}

@test "RustDesk help lists the Tailscale filter commands" {
    run "$REPO/streaming" rustdesk --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"vpn-only status|enable|disable"* ]]
}

@test "RustDesk Tailscale filter command rejects Termux" {
    run env TERMUX_VERSION=test "$REPO/streaming" rustdesk vpn-only status
    [ "$status" -ne 0 ]
    [[ "$output" == *"RustDesk network restrictions require Debian."* ]]
}
@test "RustDesk Tailscale-only enable is a no-op when already applied" {
    source "$REPO/lib/platforms/debian-rustdesk-vpn-only.sh"
    systemctl() {
        if [[ $* == *IPAddressAllow* ]]; then
            printf '127.0.0.0/8 fd7a:115c:a1e0::/48 ::1/128 100.64.0.0/10\n'
        else
            printf '0.0.0.0/0 ::/0\n'
        fi
    }
    tailscale() { printf 'unexpected tailscale call\n'; }
    ip() { printf 'unexpected ip call\n'; }
    sudo() { printf 'unexpected sudo call\n'; }
    run debian_rustdesk_vpn_only enable
    [ "$status" -eq 0 ]
    [[ "$output" == *"already enabled"* ]]
    [[ "$output" != *"unexpected"* ]]
}

@test "Installer help lists the repeatable RustDesk policy target" {
    run env TERMUX_VERSION=test "$REPO/install.sh" --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"rustdesk-vpn-only"* ]]
}

@test "Installer rejects RustDesk policy target on Termux" {
    run env TERMUX_VERSION=test "$REPO/install.sh" rustdesk-vpn-only
    [ "$status" -ne 0 ]
    [[ "$output" == *"setup is Debian-only"* ]]
}
