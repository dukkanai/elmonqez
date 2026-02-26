#!/usr/bin/env node

import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const flutterRoot = path.resolve(__dirname, "..");
const repoRoot = path.resolve(flutterRoot, "..", "..");
const legacyWord = ["p", "w", "a"].join("");
const legacyUpper = legacyWord.toUpperCase();
const pattern = [
  `\\b${legacyWord}\\b`,
  legacyUpper,
  `${legacyWord}_`,
  `flutter-${legacyWord}`,
  `apps/${legacyWord}`,
].join("|");

function runRg(args, cwd) {
  try {
    const output = execFileSync("rg", args, {
      cwd,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "pipe"],
    });
    return output.trim();
  } catch (error) {
    if (error && typeof error === "object" && "status" in error) {
      if (error.status === 1) return "";
      const stdout = String(error.stdout ?? "");
      const stderr = String(error.stderr ?? "");
      throw new Error(
        `rg failed (status=${error.status}):\n${stdout}\n${stderr}`.trim(),
      );
    }
    throw error;
  }
}

function existingFiles(files) {
  return files.filter((filePath) => fs.existsSync(filePath));
}

function main() {
  const appScopeArgs = [
    "-n",
    pattern,
    "--glob",
    "!tool/verify_identity_isolation.mjs",
    "lib",
    "test",
    "docs",
    "tool",
    "pubspec.yaml",
    "analysis_options.yaml",
  ];
  const appMatches = runRg(appScopeArgs, flutterRoot);

  const rootDocs = existingFiles([
    path.join(repoRoot, "fl.md"),
    path.join(repoRoot, "fl6.md"),
    path.join(repoRoot, "fl7.md"),
    path.join(repoRoot, "fl8.md"),
  ]);

  let rootMatches = "";
  if (rootDocs.length > 0) {
    const relFiles = rootDocs.map((filePath) => path.relative(repoRoot, filePath));
    rootMatches = runRg(["-n", pattern, ...relFiles], repoRoot);
  }

  const combined = [appMatches, rootMatches].filter((x) => x.length > 0).join("\n");
  if (combined.length > 0) {
    console.error("Identity isolation failed. Legacy references detected:");
    console.error(combined);
    process.exitCode = 1;
    return;
  }

  console.log("Identity isolation check passed.");
}

main();
