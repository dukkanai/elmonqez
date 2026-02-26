#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";

const ROOT = process.cwd();
const OUTPUT_PATH = path.join(ROOT, "apps/flutter_app/docs/foundation_manifest.json");

function sha256(content) {
  return crypto.createHash("sha256").update(content).digest("hex");
}

function main() {
  if (!fs.existsSync(OUTPUT_PATH)) {
    throw new Error(`Missing manifest file: ${path.relative(ROOT, OUTPUT_PATH)}`);
  }

  const payload = JSON.parse(fs.readFileSync(OUTPUT_PATH, "utf8"));
  const engines = payload.engines ?? [];
  const sourceFiles = new Set([OUTPUT_PATH]);

  for (const engine of engines) {
    for (const key of ["module_path", "axes_module_path"]) {
      const rel = `${engine[key] ?? ""}`;
      if (!rel) continue;
      const abs = path.join(ROOT, rel);
      if (!fs.existsSync(abs)) {
        throw new Error(`Missing source file referenced by manifest: ${rel}`);
      }
      sourceFiles.add(abs);
    }
  }

  const digestParts = [...sourceFiles]
    .sort()
    .map((filePath) => {
      const rel = path.relative(ROOT, filePath);
      const content = fs.readFileSync(filePath);
      return `${rel}\n${sha256(content)}\n`;
    });

  const generatedAtUtc = new Date().toISOString().replace(/\.\d{3}Z$/, "Z");
  const digest = sha256(digestParts.join(""));

  payload.schema_version = payload.schema_version ?? "flutter-foundation-manifest-v1";
  payload.generated_at_utc = generatedAtUtc;
  payload.source_reference = {
    type: "snapshot_hash",
    note: "Flutter-local snapshot hash with internal sources only.",
    source_digest_sha256: digest,
    registry_path: "apps/flutter_app/docs/foundation_manifest.json",
    files_hashed: [...sourceFiles]
      .map((p) => path.relative(ROOT, p))
      .sort(),
  };

  payload.totals = {
    engines: engines.length,
    axes: engines.reduce((sum, e) => sum + Number(e.axes_count ?? (e.axes ?? []).length ?? 0), 0),
  };

  fs.writeFileSync(OUTPUT_PATH, `${JSON.stringify(payload, null, 2)}\n`);
  console.log(
    `Manifest exported (flutter-local): ${path.relative(ROOT, OUTPUT_PATH)} (${payload.totals.engines} engines, ${payload.totals.axes} axes)`,
  );
  console.log(`Source digest SHA256: ${digest}`);
}

main();
