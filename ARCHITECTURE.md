# Architecture

- `install.sh` validates the platform and selected role, checks the installed
  Debian binaries or delegates a supplied Debian package to APT, and
  creates symlinks to the checked-out scripts.
- `run_sunshine.sh` and `run_moonlight.sh` resolve the checkout and call
  the common dispatcher in `lib/cli.sh`.
- `lib/platform.sh` detects Termux or Debian and resolves Debian binaries,
  excluding this repo's wrappers.
- `lib/platforms/debian.sh` passes the active display environment into
  separate systemd user units. The user manager owns process identity,
  logs, and bounded restart on Sunshine failure. X11 remains owned by
  the desktop session. The launcher checks X11 access before starting Sunshine.
- `lib/platforms/termux.sh` opens the installed Moonlight Android activity.
  Android owns the app lifecycle and settings.
