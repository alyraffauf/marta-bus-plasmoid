.pragma library

function readVarint(bytes, offset, end) {
    let value = 0;
    let multiplier = 1;
    let byteCount = 0;

    while (true) {
        if (offset >= end) throw new Error("Unexpected end of protobuf data");
        // Negative int32/int64 values (e.g. StopTimeEvent.delay for an early
        // bus) are sign-extended to ten bytes; values past 2^53 lose precision
        // but must still be skipped without aborting the parse.
        if (++byteCount > 10) throw new Error("Protobuf integer is too long");

        const currentByte = bytes[offset++];
        value += (currentByte & 0x7f) * multiplier;
        if ((currentByte & 0x80) === 0) {
            return { value: value, nextOffset: offset };
        }

        multiplier *= 128;
    }
}

function readUtf8(bytes, offset, length) {
    const end = offset + length;
    if (end > bytes.length) throw new Error("String extends beyond protobuf data");

    let text = "";
    while (offset < end) {
        const firstByte = bytes[offset++];
        if (firstByte < 0x80) {
            text += String.fromCharCode(firstByte);
        } else if (firstByte < 0xe0) {
            if (offset >= end) throw new Error("Incomplete UTF-8 sequence");
            text += String.fromCharCode(((firstByte & 0x1f) << 6) | (bytes[offset++] & 0x3f));
        } else if (firstByte < 0xf0) {
            if (offset + 1 >= end) throw new Error("Incomplete UTF-8 sequence");
            text += String.fromCharCode(
                ((firstByte & 0x0f) << 12) | ((bytes[offset++] & 0x3f) << 6) | (bytes[offset++] & 0x3f)
            );
        } else {
            if (offset + 2 >= end) throw new Error("Incomplete UTF-8 sequence");

            const codePoint = ((firstByte & 0x07) << 18)
                | ((bytes[offset++] & 0x3f) << 12)
                | ((bytes[offset++] & 0x3f) << 6)
                | (bytes[offset++] & 0x3f);
            const adjustedCodePoint = codePoint - 0x10000;
            text += String.fromCharCode(
                0xd800 + (adjustedCodePoint >> 10),
                0xdc00 + (adjustedCodePoint & 0x3ff)
            );
        }
    }

    return text;
}

function parseFields(bytes, offset, length) {
    const fields = {};
    const end = offset + length;
    if (offset < 0 || length < 0 || end > bytes.length) {
        throw new Error("Invalid protobuf field boundaries");
    }

    while (offset < end) {
        const key = readVarint(bytes, offset, end);
        offset = key.nextOffset;

        // Divide instead of bit-shifting so keys past 2^31 cannot be
        // truncated by 32-bit bitwise coercion.
        const fieldNumber = Math.floor(key.value / 8);
        const wireType = key.value % 8;
        if (fieldNumber === 0) throw new Error("Invalid protobuf field number");

        let entry;
        if (wireType === 0) {
            const value = readVarint(bytes, offset, end);
            offset = value.nextOffset;
            entry = { wireType: wireType, value: value.value };
        } else if (wireType === 2) {
            const fieldLength = readVarint(bytes, offset, end);
            offset = fieldLength.nextOffset;
            const fieldEnd = offset + fieldLength.value;
            if (fieldEnd > end) throw new Error("Length-delimited field exceeds protobuf data");

            entry = { wireType: wireType, offset: offset, length: fieldLength.value };
            offset = fieldEnd;
        } else if (wireType === 1 || wireType === 5) {
            const fieldLength = wireType === 1 ? 8 : 4;
            if (offset + fieldLength > end) throw new Error("Fixed-width field exceeds protobuf data");

            entry = { wireType: wireType, offset: offset };
            offset += fieldLength;
        } else {
            throw new Error("Unsupported protobuf wire type");
        }

        if (!fields[fieldNumber]) fields[fieldNumber] = [];
        fields[fieldNumber].push(entry);
    }

    return fields;
}

function firstEntry(fields, fieldNumber) {
    const entries = fields[fieldNumber];
    return entries && entries.length > 0 ? entries[0] : null;
}

function getString(fields, bytes, fieldNumber) {
    const entry = firstEntry(fields, fieldNumber);
    if (!entry) return null;
    if (entry.wireType !== 2) throw new Error("Expected a length-delimited protobuf field");

    return readUtf8(bytes, entry.offset, entry.length);
}

function getVarint(fields, fieldNumber) {
    const entry = firstEntry(fields, fieldNumber);
    if (!entry) return null;
    if (entry.wireType !== 0) throw new Error("Expected a varint protobuf field");

    return entry.value;
}

function getStopTimeEventTime(bytes, fields, fieldNumber) {
    const entry = firstEntry(fields, fieldNumber);
    if (!entry) return null;

    const eventFields = parseMessageFields(bytes, entry);
    return getVarint(eventFields, 2);
}

function parseMessageFields(bytes, entry) {
    if (entry.wireType !== 2) throw new Error("Expected a nested protobuf message");
    return parseFields(bytes, entry.offset, entry.length);
}

function parseFeedMessage(buffer, configuredStopIds) {
    const bytes = new Uint8Array(buffer);
    const nowSeconds = Date.now() / 1000;
    const arrivals = [];

    const feedFields = parseFields(bytes, 0, bytes.length);
    const entityEntries = feedFields[2];
    if (!entityEntries) return arrivals;

    for (const entityEntry of entityEntries) {
        const entityFields = parseMessageFields(bytes, entityEntry);
        const tripUpdateEntry = firstEntry(entityFields, 3);
        if (!tripUpdateEntry) continue;

        const tripUpdateFields = parseMessageFields(bytes, tripUpdateEntry);
        const routeId = getRouteId(bytes, tripUpdateFields);
        const stopTimeUpdateEntries = tripUpdateFields[2];
        if (!stopTimeUpdateEntries) continue;

        for (const stopTimeUpdateEntry of stopTimeUpdateEntries) {
            const stopTimeUpdateFields = parseMessageFields(bytes, stopTimeUpdateEntry);
            const stopId = getString(stopTimeUpdateFields, bytes, 4);
            if (!stopId || !configuredStopIds.has(stopId)) continue;

            let timestamp = getStopTimeEventTime(bytes, stopTimeUpdateFields, 2);
            if (timestamp == null) {
                timestamp = getStopTimeEventTime(bytes, stopTimeUpdateFields, 3);
            }
            if (timestamp == null || timestamp < nowSeconds - 60) continue;

            arrivals.push({
                stopId: stopId,
                routeId: routeId,
                timestamp: timestamp
            });
        }
    }

    arrivals.sort((firstArrival, secondArrival) => firstArrival.timestamp - secondArrival.timestamp);
    return arrivals;
}

function getRouteId(bytes, tripUpdateFields) {
    const tripDescriptorEntry = firstEntry(tripUpdateFields, 1);
    if (!tripDescriptorEntry) return "?";

    const tripDescriptorFields = parseMessageFields(bytes, tripDescriptorEntry);
    return getString(tripDescriptorFields, bytes, 5) || "?";
}
