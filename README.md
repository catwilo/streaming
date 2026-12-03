# Streaming

Share the existing Debian X11 desktop with Sunshine. Use Moonlight Android on
tx2 or Moonlight Qt on Debian. No streaming components are needed in Debux.

## db2: Sunshine

Install Sunshine from a trusted Debian package for this system. From the repo,
as your desktop user, run `./install.sh sunshine`. If you have a local package
and want the installer to pass it to APT, use
`./install.sh sunshine /absolute/path/to/sunshine.deb`.
Sunshine needs access to the desktop and to its capture, encoder and input
devices. Use the permissions and setup provided by the Sunshine package.
Install Debian's `x11-xserver-utils` to make `xrandr` available.

Open a terminal in the X11 desktop you want to share and run:

    ./run_sunshine.sh start
    ./run_sunshine.sh status
    ./run_sunshine.sh logs

Pair Moonlight with db2 and select Desktop in the client. Keep the desktop
session open. Start, restart and stop operate on this repo's user service.
A package-managed Sunshine instance can also serve the same client. If
Sunshine is already running, use that instance or stop it through its own
manager before starting this service.

## tx2: Moonlight Android

With Moonlight Android installed, open it from the app drawer or run
`./install.sh moonlight` in Termux to link the launcher into the Termux prefix.
Use `moonlight start` from the foreground terminal to open the app. Pair and
manage the stream from the app. This path uses Android's display.

## Debian client

Install Moonlight Qt from a package or an existing executable appropriate to
the Debian release and architecture. Run `./install.sh moonlight`, optionally
passing a trusted local Moonlight Qt Debian package. Use `moonlight start`
for the UI or `moonlight start HOST APP` for a paired host. Use
`moonlight stop`, `moonlight restart`, `moonlight status` and
`moonlight logs` to manage this instance.

Both Debian launchers require a working systemd user manager. Set
`SUNSHINE_BIN` or `MOONLIGHT_BIN` to an absolute executable path if lookup
needs an override. Use the entry scripts directly if the install directory
is not on your PATH.

## Migration

The previous version could have a watchdog running in a Byobu pane. Identify
and stop that specific watchdog before changing services. Its old stop
commands can affect other X11 processes. Confirm the previous Sunshine
instance has stopped or continue managing it through its existing service.

Move aside verified old streaming wrappers at the link destinations printed
by the installer. Remove the old copied installation only after confirming
its location and reviewing its configuration. Existing system Xorg, udev,
shell, and Sunshine configuration require separate review before removal.
Check Sunshine's web UI access scope and keep WAN access restricted unless
intentionally configured. If you need a headless session, provision that
session separately and start Sunshine with its display and authorization.

## Tests

Run `./tests/run.sh` with Bats installed. The tests use command stubs and
leave the graphical session and services alone.
