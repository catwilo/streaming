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

## Tests

Run `./tests/run.sh` with Bats installed. Tests use command stubs and do not
start real services or access the graphical session.
