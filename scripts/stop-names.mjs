export function parseCsv(text) {
    const rows = [];
    let fields = [];
    let field = "";
    let isQuoted = false;
    let rowHasData = false;

    for (let index = 0; index < text.length; index++) {
        const character = text[index];
        if (character === '"') {
            if (isQuoted && text[index + 1] === '"') {
                field += character;
                index++;
            } else {
                isQuoted = !isQuoted;
            }
            rowHasData = true;
        } else if (character === "," && !isQuoted) {
            fields.push(field);
            field = "";
            rowHasData = true;
        } else if ((character === "\n" || character === "\r") && !isQuoted) {
            if (character === "\r" && text[index + 1] === "\n") index++;
            if (rowHasData || field.length > 0) {
                fields.push(field);
                rows.push(fields);
            }
            fields = [];
            field = "";
            rowHasData = false;
        } else {
            field += character;
        }
    }

    if (rowHasData || field.length > 0) {
        fields.push(field);
        rows.push(fields);
    }

    return rows;
}

export function parseCsvRow(line) {
    return parseCsv(line)[0] || [];
}

export function createStopNames(stopsCsv) {
    const rows = parseCsv(stopsCsv.replace(/^\uFEFF/, ""));
    if (rows.length === 0) throw new Error("stops.txt contains no rows");

    // GTFS guarantees column names, not column order.
    const header = rows[0].map(column => column.trim());
    const idColumn = header.indexOf("stop_id");
    const nameColumn = header.indexOf("stop_name");
    if (idColumn === -1 || nameColumn === -1) {
        throw new Error("stops.txt is missing the stop_id or stop_name column");
    }

    const stopNames = {};
    for (const row of rows.slice(1)) {
        const stopId = row[idColumn];
        const stopName = row[nameColumn];
        if (stopId && stopName) stopNames[stopId] = stopName;
    }

    return stopNames;
}

export function createStopNamesModule(stopNames) {
    const data = escapeNonAscii(JSON.stringify(stopNames, null, 4));
    return `.pragma library

// Generated from MARTA static GTFS stops.txt by update-stop-names.mjs.
const STOP_NAMES = ${data};

function nameFor(stopId) {
    return STOP_NAMES[String(stopId)] || "";
}
`;
}

function escapeNonAscii(value) {
    return value.replace(/[\u0080-\uFFFF]/g, character =>
        "\\u" + character.charCodeAt(0).toString(16).padStart(4, "0")
    );
}
