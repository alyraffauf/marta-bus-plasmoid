import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
    createStopNames,
    createStopNamesModule,
    parseCsv,
    parseCsvRow
} from "../../scripts/stop-names.mjs";

test("parses quoted CSV fields", () => {
    assert.deepEqual(parseCsvRow('100002,100002,"MARTIN LUTHER KING JR DR, SE",Downtown'), [
        "100002",
        "100002",
        "MARTIN LUTHER KING JR DR, SE",
        "Downtown"
    ]);
    assert.deepEqual(parseCsvRow('100003,100003,"QUOTE ""STOP""",Test'), [
        "100003",
        "100003",
        'QUOTE "STOP"',
        "Test"
    ]);
});

test("creates a stop lookup from static GTFS data", async () => {
    const fixture = await readFile(new URL("../fixtures/stops.csv", import.meta.url), "utf8");
    assert.deepEqual(createStopNames(fixture), {
        "100001": "PEACHTREE ST NE @ 10TH ST NE",
        "100002": "MARTIN LUTHER KING JR DR, SE",
        "100003": 'QUOTE "STOP"'
    });
});

test("locates columns from the header instead of assuming their order", () => {
    const reordered = "stop_name,stop_desc,stop_id\nPEACHTREE ST NE @ 10TH ST NE,,100001\n";
    assert.deepEqual(createStopNames(reordered), {
        "100001": "PEACHTREE ST NE @ 10TH ST NE"
    });
});

test("rejects stops data without the required columns", () => {
    assert.throws(() => createStopNames("stop_lat,stop_lon\n1,2\n"), /stop_id or stop_name/);
});

test("parses quoted fields containing embedded newlines", () => {
    assert.deepEqual(parseCsv('stop_id,stop_name\n100005,"MAIN ST\n@ OAK AVE"\n'), [
        ["stop_id", "stop_name"],
        ["100005", "MAIN ST\n@ OAK AVE"]
    ]);
    assert.deepEqual(createStopNames('stop_id,stop_name\r\n100005,"MAIN ST\n@ OAK AVE"\r\n'), {
        "100005": "MAIN ST\n@ OAK AVE"
    });
});

test("ignores a UTF-8 byte order mark before the header", () => {
    assert.deepEqual(createStopNames("\uFEFFstop_id,stop_name\n100001,PEACHTREE\n"), {
        "100001": "PEACHTREE"
    });
});

test("generates an ASCII QML JavaScript module", () => {
    const module = createStopNamesModule({ "100004": "PEACHTR\u00c9E" });
    assert.match(module, /^\.pragma library/m);
    assert.match(module, /"100004": "PEACHTR\\u00c9E"/);
});
