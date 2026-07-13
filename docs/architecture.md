# Architecture

## Runtime Flow

`contents/ui/main.qml` owns applet state, chooses desktop versus panel representation, schedules feed polling, and advances countdowns only when an ETA can change.

`components/FeedLoader.qml` fetches the MARTA GTFS-Realtime trip-update feed, applies a timeout, and preserves the last successful board when a later request fails.

`lib/gtfs-realtime.js` parses the protobuf payload into raw arrival facts:

```text
{ stopId, routeId, timestamp }
```

`lib/arrivals.js` combines those facts with configured direction names and generated official stop names, groups arrivals by stop, applies the per-stop limit, and calculates minute countdowns.

## Presentation

- `ArrivalBoard.qml`: header, data-state messaging, and scrollable departure board.
- `StopSection.qml`: configured direction and official MARTA stop context.
- `ArrivalRow.qml`: route, scheduled time, and ETA.
- `MartaMark.qml`: authorized rainbow mark shared by the board header and compact panel representation.

## Generated Data

`contents/ui/lib/stop-names.js` is generated from MARTA static GTFS `stops.txt`. `update-stop-names.mjs` downloads the archive, extracts that CSV, and writes the QML JavaScript lookup module. The widget reads this local lookup at runtime and does not download static GTFS data.
