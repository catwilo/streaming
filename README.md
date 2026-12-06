# Streaming

Sunshine on the existing Debian X11 desktop streams to Moonlight on tx2.
The client uses Android's display; Debux does not need a second desktop.

## db2: server

Install Sunshine from a trusted Debian package source, then distribute this
repo with `ut distribute streaming`. Distribution creates the `sunshine`
command; it does not install system packages.

From the X11 desktop session, use:

```sh
sunshine start
sunshine status
sunshine logs
sunshine stop
```

The command manages only `streaming-sunshine.service` in the user's systemd
manager. The unit captures the existing X11 session and restarts Sunshine a
limited number of times after failure. Start must have the desktop's
`DISPLAY` and `XAUTHORITY`; `desktop` publishes these to the systemd user
manager when i3 starts. If those variables changed, restart i3 before starting
Sunshine. Pair Moonlight with db2 and select Desktop.

If a separate package-managed Sunshine process is already running, stop it
through its own manager before using this service.

## tx2: Android client

Install Moonlight Android from Android's app store. Distribute this repo for
Termux with `ut distribute streaming`, then run `moonlight start` to open the
installed Android activity. Pair and manage the stream in Moonlight. The
Termux command does not install another display server or Android app.

## Debian Moonlight Qt

Install Moonlight Qt from a trusted package source, distribute the repo, and
run `moonlight start`. Use `moonlight start HOST APP` to open a stream with
those arguments. `stop`, `restart`, `status`, and `logs` manage only this
repo's `streaming-moonlight.service` user unit.

Run `streaming --help` for the shared CLI overview. Set `SUNSHINE_BIN` or
`MOONLIGHT_BIN` to an absolute executable if binary lookup needs an override.

## RustDesk remote support

RustDesk is the interactive remote-support option; Sunshine/Moonlight remains
the low-latency full-desktop stream. On db2, `./install.sh rustdesk` downloads
the pinned official Debian package, verifies its SHA256, installs it through
APT, and links the `streaming` command. It skips package installation when that
RustDesk package is already present. The `rustdesk` command remains the
official RustDesk application. On tx2, use the RustDesk APK directly;
this repo does not wrap its Android app.

On Debian, use:

```sh
streaming rustdesk start
streaming rustdesk status
streaming rustdesk logs
streaming rustdesk restart
streaming rustdesk stop
```

These commands manage the package's `rustdesk.service`; start, stop and restart
use `sudo`.

On db2, after distributing the repo and installing RustDesk, apply the
service filter with the installer target:
```sh
./install.sh rustdesk-vpn-only
```

This target installs the systemd filter without hand-editing firewall files and
is safe to rerun. It requires Tailscale and `rustdesk.service` to be active;
the script performs the install, systemd reload, service restart, and rollback
on failure.
The grouped CLI also exposes the policy operations:
```sh
streaming rustdesk vpn-only status
streaming rustdesk vpn-only enable
streaming rustdesk vpn-only disable
```

Enabling installs a systemd IP access filter for `rustdesk.service`. It requires
systemd cgroup BPF IP filtering. The filter allows
loopback and Tailscale IPv4/IPv6 addresses, while blocking the service's other
inbound and outbound IP traffic, including public RustDesk ID and relay traffic.
This affects the package service only; it does not firewall SSH or other
programs on Debian. Connect from a tailnet device to db2's Tailscale IP using
RustDesk direct IP access. Test the connection from tx2 before ending an
existing remote session. Run `streaming rustdesk vpn-only disable` to remove
the filter.
If a systemd reload or RustDesk restart fails, enabling attempts to clear the
service-level filter and restart RustDesk.

Configure RustDesk's ID/relay settings and access password in its app. These
settings are separate from Sunshine's web UI credentials.

The installer also links `streaming` for the grouped, colored help. Sunshine
and Moonlight keep their short command links; RustDesk service commands use
the `streaming rustdesk` group so the official `rustdesk` application remains
available directly.

The Linux client needs X11 for access to the login screen; Wayland support
remains experimental.

## Tests

Run `./tests/run.sh` with Bats installed. Tests use command stubs and do not
start real services, launch Android activities, or access the graphical
session.
