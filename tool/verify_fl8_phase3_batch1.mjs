#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";
import { execSync } from "node:child_process";

const workspaceRoot = "/home/abubakr/elmonqez";
const flutterRoot = path.join(workspaceRoot, "apps/flutter_app");
const docsRoot = path.join(flutterRoot, "docs");

const rulepackPath = path.join(docsRoot, "fl8_phase2_rulepack.json");
const outJsonPath = path.join(docsRoot, "fl8_phase3_batch1_verification_report.json");
const outMdPath = path.join(docsRoot, "fl8_phase3_batch1_verification_report.md");

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function pass(name, details = {}) {
  return { gate: name, pass: true, details };
}

function fail(name, reason, details = {}) {
  return { gate: name, pass: false, reason, details };
}

function main() {
  if (!fs.existsSync(rulepackPath)) {
    const report = {
      schema_version: "fl8-phase3-batch1-verification-v1",
      generated_at_utc: new Date().toISOString(),
      success: false,
      gates: [fail("B1-Prerequisite", "Missing phase2 rulepack", { rulepackPath })],
    };
    fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);
    fs.writeFileSync(outMdPath, `# FL8 Phase 3 Batch 1 Verification\n\n- success: false\n`);
    process.exitCode = 1;
    return;
  }

  const rulepack = readJson(rulepackPath);
  const tokens = rulepack.split_word_prohibited_tokens ?? [];
  const escapedPattern = tokens.map((t) => t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("|");

  const rgCmd = `rg -n "${escapedPattern}" ${path.join(
    flutterRoot,
    "lib/features/foundation/engines",
  )} -g '*.dart' -g '!**/replay/**'`;

  let rgOutput = "";
  let splitHitCount = 0;
  try {
    rgOutput = execSync(rgCmd, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
    splitHitCount = rgOutput
      .trim()
      .split("\n")
      .filter(Boolean).length;
  } catch (error) {
    const code = error?.status ?? 1;
    if (code === 1) {
      splitHitCount = 0;
      rgOutput = "";
    } else {
      throw error;
    }
  }

  const gates = [];
  if (splitHitCount === 0) {
    gates.push(pass("B1-SplitWord-Scan", { split_hit_count: splitHitCount }));
  } else {
    gates.push(
      fail("B1-SplitWord-Scan", "Split-word patterns still exist in generator files", {
        split_hit_count: splitHitCount,
        sample_hits: rgOutput.split("\n").filter(Boolean).slice(0, 30),
      }),
    );
  }

  const report = {
    schema_version: "fl8-phase3-batch1-verification-v1",
    generated_at_utc: new Date().toISOString(),
    success: gates.every((g) => g.pass),
    gates,
    scanned_scope: "lib/features/foundation/engines/**/*.dart (excluding replay)",
  };

  fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);

  const lines = [
    "# FL8 Phase 3 Batch 1 Verification",
    "",
    `- generated_at_utc: ${report.generated_at_utc}`,
    `- success: ${report.success}`,
    `- scanned_scope: ${report.scanned_scope}`,
    "",
    "## Gates",
    ...gates.map((g) => `- ${g.gate}: ${g.pass ? "PASS" : "FAIL"}`),
  ];
  fs.writeFileSync(outMdPath, `${lines.join("\n")}\n`);

  process.stdout.write(
    `${JSON.stringify(
      {
        success: report.success,
        gates_total: gates.length,
        gates_passed: gates.filter((g) => g.pass).length,
        report_json: path.relative(flutterRoot, outJsonPath),
        report_md: path.relative(flutterRoot, outMdPath),
      },
      null,
      2,
    )}\n`,
  );

  if (!report.success) {
    process.exitCode = 1;
  }
}

main();
