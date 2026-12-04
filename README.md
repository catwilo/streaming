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
APT, and links the `rustdesk` command. It skips package installation when that
RustDesk package is already present. On tx2, first distribute this repo, then
run `./install.sh rustdesk`; Android opens its APK confirmation screen. After
confirming installation, run the command once more to link the Termux command.

Use the same commands on either platform:

```sh
rustdesk start
rustdesk status
rustdesk logs
rustdesk restart
rustdesk stop
```

On Debian, these commands manage the package's `rustdesk.service` (start,
stop, restart and status); start/stop/restart use `sudo`. On Termux, they open
or force-stop the RustDesk Android app; Android controls its screen-capture
and input permissions. Configure RustDesk's ID/relay settings and access
password in its app. These settings are separate from Sunshine's web UI
credentials.

The installer also links `streaming` for the grouped, colored help; invoke a
role directly (`sunshine`, `moonlight`, or `rustdesk`) for daily commands.

Download the Debian `.deb` and Android APK from the
[official RustDesk releases](https://github.com/rustdesk/rustdesk/releases)
and choose each device's architecture. The Linux client needs X11 for access
to the login screen; Wayland support remains experimental.

## Tests

Run `./tests/run.sh` with Bats installed. Tests use command stubs and do not
start real services, launch Android activities, or access the graphical
session.
