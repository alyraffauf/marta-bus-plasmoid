import QtQuick
import QtTest

import "../../contents/ui/lib/arrivals.js" as Arrivals

TestCase {
    name: "Arrivals"

    function test_normalizesConfiguredStops() {
        const stops = Arrivals.configuredStops(
            ["104076", "104076", "104078", ""],
            ["Westbound", "Duplicate", "Eastbound", "Ignored"]
        );

        compare(stops.length, 2);
        compare(stops[0].id, "104076");
        compare(stops[0].name, "Westbound");
        compare(stops[1].name, "Eastbound");
    }

    function test_preservesCompassAbbreviationsInOfficialNames() {
        compare(
            Arrivals.displayStopName("MEMORIAL DR SE @ PEARL ST SE"),
            "Memorial Dr SE @ Pearl St SE"
        );
    }

    function test_capitalizesInterstatesAfterPunctuation() {
        compare(Arrivals.displayStopName("PEACHTREE ST/I-85 RAMP"), "Peachtree St/I-85 Ramp");
        compare(Arrivals.displayStopName("MLK JR DR @ RAMP (I-20)"), "Mlk Jr Dr @ Ramp (I-20)");
    }

    function test_groupsUpcomingArrivalsByConfiguredStop() {
        const stops = [
            { id: "west", name: "Westbound", officialName: "West Stop" },
            { id: "east", name: "Eastbound", officialName: "East Stop" }
        ];
        const groups = Arrivals.groupArrivals([
            { stopId: "east", routeId: "22", timestamp: 300 },
            { stopId: "west", routeId: "21", timestamp: 200 },
            { stopId: "west", routeId: "22", timestamp: 100 },
            { stopId: "west", routeId: "21", timestamp: 400 }
        ], stops, 2);

        compare(groups.length, 2);
        compare(groups[0].name, "Westbound");
        compare(groups[0].arrivals.length, 2);
        compare(groups[0].arrivals[0].timestamp, 100);
        compare(groups[0].arrivals[1].timestamp, 200);
        compare(groups[1].name, "Eastbound");
    }

    function test_calculatesCountdownMinutes() {
        const currentTime = new Date(100000);
        compare(Arrivals.minutesUntil(161, currentTime), 2);
        compare(Arrivals.minutesUntil(100, currentTime), 0);
        verify(Arrivals.isImminent(340, currentTime));
        verify(!Arrivals.isImminent(401, currentTime));
    }
}
