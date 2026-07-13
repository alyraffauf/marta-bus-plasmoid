#!/usr/bin/env node
import { readFile } from "node:fs/promises";

const tag = process.argv[2];
if (!tag) throw new Error("Usage: node scripts/verify-release-version.mjs vX.Y.Z");

const metadata = JSON.parse(await readFile(new URL("../metadata.json", import.meta.url), "utf8"));
const version = metadata.KPlugin?.Version;
if (!version) throw new Error("metadata.json must define KPlugin.Version");

if (tag !== `v${version}`) {
    throw new Error(`Tag ${tag} does not match metadata version v${version}`);
}
