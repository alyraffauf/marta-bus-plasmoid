# Contributing

## Development Environment

The checked-in Nix shell supplies Node, Qt 6 QML tools, Plasma Framework, Kirigami, KPackage, `zip`, and `unzip`:

```bash
nix develop .#ci
```

Without Nix, install equivalent KDE Plasma 6 development tools, Node 20 or later, `zip`, and `unzip` through your distribution.

## Local Workflow

Install the current checkout into Plasma:

```bash
kpackagetool6 --type Plasma/Applet --upgrade "$PWD"
```

Launch an isolated desktop representation:

```bash
plasmawindowed io.github.alyraffauf.martabusarrivals
```

Run the standard checks:

```bash
npm test
npm run test:qml
npm run format:check
npm run lint:qml
npm run package
unzip -t dist/marta-bus-arrivals-*.plasmoid
(cd dist && sha256sum --check SHA256SUMS)
```

## Static Stop Names

`contents/ui/lib/stop-names.js` is generated data. Do not edit it manually.

Refresh it from MARTA's static GTFS feed with:

```bash
node update-stop-names.mjs
```

The command requires `unzip`, downloads the current MARTA archive to a temporary directory, and removes that directory on completion. The monthly GitHub workflow opens a reviewable pull request when MARTA publishes changes.

## Pull Requests

- Keep UI, feed loading, parser, and generated-data concerns separate.
- Add or update tests for behavioral changes.
- Run the local checks above before opening a pull request.
- Do not add default stop IDs, direction names, or other personal configuration to package defaults.
- Do not modify MARTA branding outside the authorized mark usage.
