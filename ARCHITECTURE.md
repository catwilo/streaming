# Architecture

- `streaming` is the only CLI entry point. It resolves the checkout and calls
  the common dispatcher in `lib/cli.sh`.
- `install.sh` installs RustDesk on Debian through APT using the
  checksum-verified official `.deb`, creates role symlinks, and provides the
  `rustdesk-vpn-only` target to apply its systemd IP filter. Sunshine and
  Moonlight packages and the RustDesk Android APK remain externally managed.
- `lib/platform.sh` detects Termux or Debian and resolves Debian binaries,
  excluding this repo's wrappers.
- `lib/platforms/debian.sh` passes the active display environment into
  separate systemd user units. The user manager owns process identity,
  logs, and bounded restart on Sunshine failure. X11 remains owned by
  the desktop session. The launcher checks X11 access before starting Sunshine.
- `lib/platforms/termux.sh` opens the installed Moonlight Android activity.
  Android owns the app lifecycle and settings.
- `lib/platforms/debian.sh` manages Sunshine in its own user unit and
  delegates RustDesk to the package's system service. Sunshine owns the
  display-environment and X11 checks; package-specific process management
  avoids running duplicate RustDesk clients.
- `lib/platforms/debian-rustdesk-vpn-only.sh` manages a systemd IP
  allow-list for the RustDesk package service. The drop-in permits loopback
  and Tailscale IPv4/IPv6 ranges, blocking other service traffic without
  changing the host firewall or other units.
- `lib/install/debian.sh` owns the checksum-verified RustDesk APT install.
