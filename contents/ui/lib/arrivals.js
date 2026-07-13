.pragma library

.import "stop-names.js" as StopNames

const MINUTE_MILLISECONDS = 60000;

function configuredStops(stopIds, stopLabels) {
    const stops = [];
    const seenIds = new Set();
    const ids = stopIds || [];
    const labels = stopLabels || [];

    for (let index = 0; index < ids.length; index++) {
        const id = String(ids[index]).trim();
        if (id.length === 0 || seenIds.has(id)) continue;

        const label = String(labels[index] || "").trim();
        stops.push({
            id: id,
            name: label.length > 0 ? label : "Stop " + id,
            officialName: displayStopName(StopNames.nameFor(id))
        });
        seenIds.add(id);
    }

    return stops;
}

function displayStopName(officialStopName) {
    if (!officialStopName) return "";

    const directions = /\b(N|S|E|W|NE|NW|SE|SW)\b/gi;
    return officialStopName.toLowerCase()
        .replace(/(^|[\s\-(\/])([a-z])/g, function(match, prefix, letter) {
            return prefix + letter.toUpperCase();
        })
        .replace(directions, function(direction) {
            return direction.toUpperCase();
        });
}

function configuredStopIds(stops) {
    const configuredIds = new Map();
    for (const stop of stops) {
        configuredIds.set(stop.id, true);
    }
    return configuredIds;
}

function groupArrivals(arrivals, stops, arrivalsPerStop) {
    const arrivalsByStop = new Map();
    const limit = Math.max(1, arrivalsPerStop);

    for (const arrival of arrivals || []) {
        if (!arrivalsByStop.has(arrival.stopId)) {
            arrivalsByStop.set(arrival.stopId, []);
        }
        arrivalsByStop.get(arrival.stopId).push(arrival);
    }

    const groups = [];
    for (const stop of stops || []) {
        const stopArrivals = arrivalsByStop.get(stop.id) || [];
        if (stopArrivals.length === 0) continue;

        stopArrivals.sort((first, second) => first.timestamp - second.timestamp);
        groups.push({
            id: stop.id,
            name: stop.name,
            officialName: stop.officialName,
            arrivals: stopArrivals.slice(0, limit)
        });
    }

    return groups;
}

function minutesUntil(timestamp, currentTime) {
    const remainingMilliseconds = timestamp * 1000 - currentTime.getTime();
    return Math.ceil(remainingMilliseconds / MINUTE_MILLISECONDS);
}

function isImminent(timestamp, currentTime) {
    return minutesUntil(timestamp, currentTime) <= 5;
}
