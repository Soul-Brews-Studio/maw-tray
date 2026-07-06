# MawTray

MawTray is a lightweight macOS 13+ menu bar app for `maw serve`. It talks to maw only over HTTP and polls:

- `GET /api/health` every 5 seconds
- `GET /api/sessions` every 10 seconds
- `GET /api/teams` every 30 seconds

The menu bar icon uses `cat.fill` when healthy and `cat` when maw serve is down or unreachable.

## Build

```bash
swift build
```

Run from the package checkout:

```bash
swift run MawTray
```

## Configure

By default MawTray connects to `http://localhost:3456`.

Override with an environment variable:

```bash
MAW_SERVE_URL=http://localhost:3456 swift run MawTray
```

Or create `~/.config/maw-tray/config.json`:

```json
{
  "serveURL": "http://localhost:3456",
  "dashboardURL": "http://localhost:3456"
}
```

## Install

For development, keep the checkout and run `swift run MawTray`. To launch from a wrapper or login item, point it at the built executable in `.build/debug/MawTray` after `swift build`.

## Behavior

- Serve healthy: green menu state and live session/team counts.
- Serve down: red menu state with `unreachable`; the app keeps polling and does not crash.
