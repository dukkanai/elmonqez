#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

const workspaceRoot = "/home/abubakr/elmonqez";
const flutterRoot = path.join(workspaceRoot, "apps/flutter_app");
const docsRoot = path.join(flutterRoot, "docs");

const rulepackPath = path.join(docsRoot, "fl8_phase2_rulepack.json");
const outJsonPath = path.join(docsRoot, "fl8_phase3_batch2_verification_report.json");
const outMdPath = path.join(docsRoot, "fl8_phase3_batch2_verification_report.md");

const priorityGuideFiles = [
  "docs/fl8_guides_overrides/eng_foundation_quant_maaser_coreGuides.ts",
  "docs/fl8_guides_overrides/eng_foundation_quant_counting_time_appliedGuides.ts",
  "docs/fl8_guides_overrides/foundation_probability_stats_countGuides.ts",
  "docs/fl8_guides_overrides/eng_foundation_quant_maaser_strategy_playbookGuides.ts",
];

const expectedAxisCounts = {
  "eng_foundation_quant_maaser_coreGuides.ts": 8,
  "eng_foundation_quant_counting_time_appliedGuides.ts": 11,
  "foundation_probability_stats_countGuides.ts": 9,
  "eng_foundation_quant_maaser_strategy_playbookGuides.ts": 6,
};

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function pass(name, details = {}) {
  return { gate: name, pass: true, details };
}

function fail(name, reason, details = {}) {
  return { gate: name, pass: false, reason, details };
}

function parseLessons(text) {
  const rows = [];
  const re =
    /"([^"]+)":\s*\{\s*rule_ar:\s*"([^"]*)",\s*example_ar:\s*"([^"]*)",\s*\},/gms;
  let match = null;
  while ((match = re.exec(text)) !== null) {
    rows.push({
      axis_id: match[1],
      rule_ar: match[2],
      example_ar: match[3],
    });
  }
  return rows;
}

function findSplitTokenHits(text, splitTokens) {
  const hits = [];
  for (const token of splitTokens) {
    if (!token || !text.includes(token)) continue;
    hits.push(token);
  }
  return hits;
}

function main() {
  if (!fs.existsSync(rulepackPath)) {
    const report = {
      schema_version: "fl8-phase3-batch2-verification-v1",
      generated_at_utc: new Date().toISOString(),
      success: false,
      gates: [fail("B2-Prerequisite", "Missing phase2 rulepack", { rulepackPath })],
    };
    fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);
    fs.writeFileSync(outMdPath, "# FL8 Phase 3 Batch 2 Verification\n\n- success: false\n");
    process.exitCode = 1;
    return;
  }

  const rulepack = readJson(rulepackPath);
  const splitTokens = (rulepack.split_word_prohibited_tokens ?? []).filter(Boolean);

  const rows = [];
  const fileSummaries = [];
  const badFormatRows = [];
  const latinRows = [];
  const westernDigitRows = [];
  const slashRows = [];
  const splitWordRows = [];
  const countMismatches = [];

  for (const relPath of priorityGuideFiles) {
    const filePath = path.join(flutterRoot, relPath);
    if (!fs.existsSync(filePath)) {
      countMismatches.push({
        file: relPath,
        reason: "missing_file",
      });
      continue;
    }

    const raw = fs.readFileSync(filePath, "utf8");
    const lessons = parseLessons(raw);
    const fileName = path.basename(filePath);
    const expected = expectedAxisCounts[fileName];
    if (typeof expected === "number" && lessons.length !== expected) {
      countMismatches.push({
        file: relPath,
        expected_axes: expected,
        parsed_axes: lessons.length,
      });
    }

    fileSummaries.push({
      file: relPath,
      parsed_axes: lessons.length,
      expected_axes: expected ?? null,
    });

    for (const lesson of lessons) {
      const merged = `${lesson.rule_ar}\n${lesson.example_ar}`;
      const key = `${relPath}#${lesson.axis_id}`;
      rows.push({ key, ...lesson });

      if (
        !lesson.rule_ar.startsWith("القاعدة:") ||
        !lesson.example_ar.startsWith("التطبيق:") ||
        !lesson.example_ar.includes("تحقق:")
      ) {
        badFormatRows.push(key);
      }

      if (/[A-Za-z]/.test(merged)) {
        latinRows.push(key);
      }

      if (/[0-9]/.test(merged)) {
        westernDigitRows.push(key);
      }

      if (merged.includes("/")) {
        slashRows.push(key);
      }

      const splitHits = findSplitTokenHits(merged, splitTokens);
      if (splitHits.length > 0) {
        splitWordRows.push({
          key,
          tokens: splitHits,
        });
      }
    }
  }

  const gates = [];

  if (countMismatches.length === 0) {
    gates.push(
      pass("B2-PriorityCoverage", {
        files: fileSummaries,
        total_axes: rows.length,
      }),
    );
  } else {
    gates.push(
      fail("B2-PriorityCoverage", "Coverage mismatch in priority guide files", {
        file_mismatches: countMismatches,
        files: fileSummaries,
        total_axes: rows.length,
      }),
    );
  }

  if (badFormatRows.length === 0) {
    gates.push(pass("B2-GuideStructure", { checked_rows: rows.length }));
  } else {
    gates.push(
      fail("B2-GuideStructure", "Guide rows must include: القاعدة + التطبيق + تحقق", {
        invalid_rows: badFormatRows.slice(0, 60),
        invalid_count: badFormatRows.length,
      }),
    );
  }

  if (latinRows.length === 0 && westernDigitRows.length === 0) {
    gates.push(pass("B2-ArabicScriptAndDigits", { checked_rows: rows.length }));
  } else {
    gates.push(
      fail("B2-ArabicScriptAndDigits", "Latin characters or Western digits detected", {
        latin_rows: latinRows.slice(0, 60),
        latin_count: latinRows.length,
        western_digit_rows: westernDigitRows.slice(0, 60),
        western_digit_count: westernDigitRows.length,
      }),
    );
  }

  if (slashRows.length === 0) {
    gates.push(pass("B2-FractionSlash", { checked_rows: rows.length }));
  } else {
    gates.push(
      fail("B2-FractionSlash", "ASCII slash found; use typographic division/fraction form", {
        slash_rows: slashRows.slice(0, 60),
        slash_count: slashRows.length,
      }),
    );
  }

  if (splitWordRows.length === 0) {
    gates.push(pass("B2-SplitWordScan", { checked_rows: rows.length }));
  } else {
    gates.push(
      fail("B2-SplitWordScan", "Split-word token detected in guides", {
        hit_count: splitWordRows.length,
        hits: splitWordRows.slice(0, 60),
      }),
    );
  }

  const report = {
    schema_version: "fl8-phase3-batch2-verification-v1",
    generated_at_utc: new Date().toISOString(),
    success: gates.every((g) => g.pass),
    gates,
    scanned_scope: "docs/fl8_guides_overrides/* (priority engines 1..4)",
    priority_files: priorityGuideFiles,
  };

  fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);

  const lines = [
    "# FL8 Phase 3 Batch 2 Verification",
    "",
    `- generated_at_utc: ${report.generated_at_utc}`,
    `- success: ${report.success}`,
    `- scanned_scope: ${report.scanned_scope}`,
    "",
    "## Gates",
    ...gates.map((g) => `- ${g.gate}: ${g.pass ? "PASS" : "FAIL"}`),
    "",
    "## Priority Files",
    ...priorityGuideFiles.map((f) => `- ${f}`),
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
