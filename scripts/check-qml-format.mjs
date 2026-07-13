#!/usr/bin/env node
import { execFile } from "node:child_process";
import { readdir, readFile } from "node:fs/promises";
import { join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const executeFile = promisify(execFile);
const projectRoot = resolve(fileURLToPath(new URL("..", import.meta.url)));
const uiDirectory = join(projectRoot, "contents", "ui");
const qmlFiles = await collectQmlFiles(uiDirectory);
let hasFormattingErrors = false;

for (const file of qmlFiles) {
    const [source, formatted] = await Promise.all([
        readFile(file, "utf8"),
        executeFile("qmlformat", [file]).then(result => result.stdout)
    ]);

    if (source !== formatted) {
        console.error(`Formatting differs: ${relative(projectRoot, file)}`);
        hasFormattingErrors = true;
    }
}

if (hasFormattingErrors) process.exit(1);

async function collectQmlFiles(directory) {
    const entries = await readdir(directory, { withFileTypes: true });
    const files = [];

    for (const entry of entries) {
        const path = join(directory, entry.name);
        if (entry.isDirectory()) {
            files.push(...await collectQmlFiles(path));
        } else if (entry.name.endsWith(".qml")) {
            files.push(path);
        }
    }

    return files.sort();
}
