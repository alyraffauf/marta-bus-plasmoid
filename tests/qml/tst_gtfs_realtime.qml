import QtQuick
import QtTest

import "../../contents/ui/lib/gtfs-realtime.js" as Gtfs

TestCase {
    name: "GtfsRealtime"

    function test_parsesTripUpdatesForConfiguredStops() {
        const expectedTimestamp = Math.floor(Date.now() / 1000) + 600;
        const feed = createFeed(expectedTimestamp);
        const arrivals = Gtfs.parseFeedMessage(feed.buffer, new Map([["104076", true]]));

        compare(arrivals.length, 1);
        compare(arrivals[0].stopId, "104076");
        compare(arrivals[0].routeId, "21");
        compare(arrivals[0].timestamp, expectedTimestamp);
    }

    function test_ignoresUnconfiguredStops() {
        const feed = createFeed(Math.floor(Date.now() / 1000) + 600);
        const arrivals = Gtfs.parseFeedMessage(feed.buffer, new Map());

        compare(arrivals.length, 0);
    }

    function test_survivesNegativeDelayVarints() {
        const expectedTimestamp = Math.floor(Date.now() / 1000) + 600;
        const stopTimeEvent = joinBytes([
            negativeVarintField(1, -30),
            varintField(2, expectedTimestamp)
        ]);
        const stopTimeUpdate = joinBytes([
            messageField(2, stopTimeEvent),
            stringField(4, "104076")
        ]);
        const tripUpdate = joinBytes([
            messageField(1, stringField(5, "21")),
            messageField(2, stopTimeUpdate)
        ]);
        const feed = new Uint8Array(messageField(2, messageField(3, tripUpdate)));
        const arrivals = Gtfs.parseFeedMessage(feed.buffer, new Map([["104076", true]]));

        compare(arrivals.length, 1);
        compare(arrivals[0].timestamp, expectedTimestamp);
    }

    function test_rejectsUnsupportedWireTypes() {
        let didThrow = false;
        try {
            Gtfs.parseFeedMessage(new Uint8Array([0x13]).buffer, new Map());
        } catch (error) {
            didThrow = true;
        }

        verify(didThrow);
    }

    function createFeed(timestamp) {
        const tripDescriptor = stringField(5, "21");
        const stopTimeEvent = varintField(2, timestamp);
        const stopTimeUpdate = joinBytes([
            messageField(2, stopTimeEvent),
            stringField(4, "104076")
        ]);
        const tripUpdate = joinBytes([
            messageField(1, tripDescriptor),
            messageField(2, stopTimeUpdate)
        ]);
        const entity = messageField(3, tripUpdate);
        return new Uint8Array(messageField(2, entity));
    }

    function varintField(fieldNumber, value) {
        return joinBytes([encodeVarint((fieldNumber << 3) | 0), encodeVarint(value)]);
    }

    // Protobuf sign-extends negative int32/int64 values to ten varint bytes.
    // Supports -128 < value < 0, which is enough for a realistic delay.
    function negativeVarintField(fieldNumber, value) {
        const bytes = [((value + 256) & 0x7f) | 0x80];
        for (let index = 1; index < 9; index++) bytes.push(0xff);
        bytes.push(0x01);
        return joinBytes([encodeVarint((fieldNumber << 3) | 0), bytes]);
    }

    function stringField(fieldNumber, value) {
        const bytes = [];
        for (let index = 0; index < value.length; index++) {
            bytes.push(value.charCodeAt(index));
        }
        return joinBytes([encodeVarint((fieldNumber << 3) | 2), encodeVarint(bytes.length), bytes]);
    }

    function messageField(fieldNumber, value) {
        return joinBytes([encodeVarint((fieldNumber << 3) | 2), encodeVarint(value.length), value]);
    }

    function encodeVarint(value) {
        const bytes = [];
        while (value > 0x7f) {
            bytes.push((value & 0x7f) | 0x80);
            value = Math.floor(value / 128);
        }
        bytes.push(value);
        return bytes;
    }

    function joinBytes(parts) {
        const bytes = [];
        for (const part of parts) {
            for (const byte of part) bytes.push(byte);
        }
        return bytes;
    }
}
