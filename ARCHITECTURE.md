# Architecture

- `streaming` is the only CLI entry point. It resolves the checkout and calls
  the common dispatcher in `lib/cli.sh`.
- `install.sh` checks prerequisites and creates `sunshine` and `moonlight`
  symlinks to `streaming`. System packages are installed separately by the
  system package manager.
- `lib/platform.sh` detects Termux or Debian and resolves Debian binaries,
  excluding this repo's wrappers.
- `lib/platforms/debian.sh` passes the active display environment into
  separate systemd user units. The user manager owns process identity,
  logs, and bounded restart on Sunshine failure. X11 remains owned by
  the desktop session. The launcher checks X11 access before starting Sunshine.
- `lib/platforms/termux.sh` opens the installed Moonlight Android activity.
  Android owns the app lifecycle and settings.
