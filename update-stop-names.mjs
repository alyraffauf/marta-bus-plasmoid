#!/usr/bin/env node
import { execFile } from "node:child_process";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";

import { createStopNames, createStopNamesModule } from "./scripts/stop-names.mjs";

const STATIC_GTFS_URL = process.env.MARTA_STATIC_GTFS_URL
    || "https://itsmarta.com/google_transit_feed/google_transit.zip";
const OUTPUT_FILE = new URL("./contents/ui/lib/stop-names.js", import.meta.url);
const executeFile = promisify(execFile);

async function downloadStopsCsv() {
    const response = await fetch(STATIC_GTFS_URL);
    if (!response.ok) throw new Error(`GTFS download failed with HTTP ${response.status}`);

    const directory = await mkdtemp(join(tmpdir(), "marta-gtfs-"));
    const archive = join(directory, "google_transit.zip");

    try {
        await writeFile(archive, new Uint8Array(await response.arrayBuffer()));
        // stops.txt is already within 2x of Node's default 1 MiB maxBuffer.
        const { stdout } = await executeFile("unzip", ["-p", archive, "stops.txt"], {
            maxBuffer: 64 * 1024 * 1024
        });
        return stdout;
    } finally {
        await rm(directory, { recursive: true, force: true });
    }
}

const stopsCsv = await downloadStopsCsv();
const stopNames = createStopNames(stopsCsv);
await writeFile(OUTPUT_FILE, createStopNamesModule(stopNames));
console.log(`Updated ${Object.keys(stopNames).length} MARTA stop names.`);
