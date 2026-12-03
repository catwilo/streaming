# Architecture

- `streaming` is the only CLI entry point. It resolves the checkout and calls
  the common dispatcher in `lib/cli.sh`.
- `install.sh` idempotently installs RustDesk on Debian through APT using the
  checksum-verified official `.deb`; on Termux it opens Android's confirmation
  flow for the verified official APK. It then creates role symlinks to
  `streaming`. Existing Sunshine and Moonlight packages remain externally
  managed.
- `lib/platform.sh` detects Termux or Debian and resolves Debian binaries,
  excluding this repo's wrappers.
- `lib/platforms/debian.sh` passes the active display environment into
  separate systemd user units. The user manager owns process identity,
  logs, and bounded restart on Sunshine failure. X11 remains owned by
  the desktop session. The launcher checks X11 access before starting Sunshine.
- `lib/platforms/termux.sh` opens the installed Moonlight or RustDesk Android
  activity. Android owns app lifecycles, capture permissions, and settings.
- `lib/platforms/debian.sh` manages Sunshine in its own user unit and
  delegates RustDesk to the package's system service. Sunshine owns the
  display-environment and X11 checks; package-specific process management
  avoids running duplicate RustDesk clients.
- `lib/install/debian.sh` and `lib/install/termux.sh` own RustDesk's
  platform-specific, checksum-verified package installation flow.
