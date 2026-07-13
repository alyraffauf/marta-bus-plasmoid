#!/usr/bin/env node
import { execFile } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdir, readFile, rm, writeFile } from "node:fs/promises";
import { basename, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const executeFile = promisify(execFile);
const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const metadata = JSON.parse(await readFile(resolve(projectRoot, "metadata.json"), "utf8"));
const version = metadata.KPlugin?.Version;
if (!version) throw new Error("metadata.json must define KPlugin.Version");

const outputFile = process.argv[2]
    ? resolve(process.argv[2])
    : resolve(projectRoot, "dist", `marta-bus-arrivals-${version}.plasmoid`);

await mkdir(dirname(outputFile), { recursive: true });
await rm(outputFile, { force: true });
await executeFile("zip", ["-r", "-q", outputFile, "metadata.json", "contents", "LICENSE.md"], {
    cwd: projectRoot
});

const archive = await readFile(outputFile);
const checksum = createHash("sha256").update(archive).digest("hex");
const checksumFile = resolve(dirname(outputFile), "SHA256SUMS");
await writeFile(checksumFile, `${checksum}  ${basename(outputFile)}\n`);

console.log(outputFile);
