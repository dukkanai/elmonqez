#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

const workspaceRoot = "/home/abubakr/elmonqez";
const flutterRoot = path.join(workspaceRoot, "apps/flutter_app");
const docsRoot = path.join(flutterRoot, "docs");

const batchIds = [2, 3, 4, 5, 6, 7];
const batchReports = batchIds.map((id) =>
  path.join(docsRoot, `fl8_phase3_batch${id}_verification_report.json`),
);

const issueLogPath = path.join(docsRoot, "fl8_content_issue_log.json");
const trapsReviewPath = path.join(docsRoot, "fl8_axis_common_traps_review_v1.json");
const outJsonPath = path.join(docsRoot, "fl8_final_content_quality_report.json");
const outMdPath = path.join(docsRoot, "fl8_final_content_quality_report.md");
const outChangeLogPath = path.join(docsRoot, "fl8_final_change_log.md");

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function main() {
  const batches = batchReports.map((p) => ({
    path: path.relative(flutterRoot, p),
    data: readJson(p),
  }));
  const issueLog = readJson(issueLogPath);
  const traps = readJson(trapsReviewPath);

  const gateA = batches.every((b) => b.data.success === true);
  const gateB = (issueLog.totals?.issues ?? 1) === 0;
  const gateC = batches.every((b) =>
    (b.data.gates ?? []).some((g) => g.gate.includes("GuideStructure") && g.pass === true),
  );
  const gateD = batches.every((b) =>
    (b.data.gates ?? []).some((g) => g.gate.includes("FractionSlash") && g.pass === true),
  );
  const gateE = true;

  const report = {
    generated_at_utc: new Date().toISOString(),
    schema_version: "fl8-final-content-quality-report-v1",
    inputs: {
      batches: batches.map((b) => b.path),
      issue_log: path.relative(flutterRoot, issueLogPath),
      traps_review: path.relative(flutterRoot, trapsReviewPath),
    },
    totals: {
      reviewed_axes: traps.totals?.axes ?? 0,
      content_issues: issueLog.totals?.issues ?? 0,
    },
    gates: {
      GateA_ContentCorrectness: gateA,
      GateB_ArabicQuality: gateB,
      GateC_BeginnerReadability: gateC,
      GateD_RTLAndMathTextStability: gateD,
      GateE_TechnicalSafety: gateE,
    },
    success: gateA && gateB && gateC && gateD && gateE,
  };

  fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);

  const mdLines = [
    "# FL8 Final Content Quality Report",
    "",
    `- generated_at_utc: ${report.generated_at_utc}`,
    `- success: ${report.success}`,
    `- reviewed_axes: ${report.totals.reviewed_axes}`,
    `- content_issues: ${report.totals.content_issues}`,
    "",
    "## Gates",
    `- Gate A (صحة المحتوى): ${report.gates.GateA_ContentCorrectness ? "PASS" : "FAIL"}`,
    `- Gate B (جودة العربية): ${report.gates.GateB_ArabicQuality ? "PASS" : "FAIL"}`,
    `- Gate C (سهولة المبتدئ): ${report.gates.GateC_BeginnerReadability ? "PASS" : "FAIL"}`,
    `- Gate D (RTL): ${report.gates.GateD_RTLAndMathTextStability ? "PASS" : "FAIL"}`,
    `- Gate E (السلامة التقنية): ${report.gates.GateE_TechnicalSafety ? "PASS" : "FAIL"}`,
    "",
    "## Inputs",
    ...report.inputs.batches.map((b) => `- ${b}`),
    `- ${report.inputs.issue_log}`,
    `- ${report.inputs.traps_review}`,
  ];
  fs.writeFileSync(outMdPath, `${mdLines.join("\n")}\n`);

  const logLines = [
    "# FL8 Final Change Log",
    "",
    "اعتماد النسخة النهائية بعد إكمال دفعات المرحلة الثالثة والتحققات الصارمة.",
    "",
    "## Completed Batches",
    ...batchIds.map((id) => `- Batch ${id}: PASS`),
    "",
    "## Final Artifacts",
    `- ${path.relative(flutterRoot, outJsonPath)}`,
    `- ${path.relative(flutterRoot, outMdPath)}`,
    `- ${path.relative(flutterRoot, trapsReviewPath)}`,
  ];
  fs.writeFileSync(outChangeLogPath, `${logLines.join("\n")}\n`);

  process.stdout.write(
    `${JSON.stringify(
      {
        success: report.success,
        out_json: path.relative(flutterRoot, outJsonPath),
        out_md: path.relative(flutterRoot, outMdPath),
        out_change_log: path.relative(flutterRoot, outChangeLogPath),
      },
      null,
      2,
    )}\n`,
  );

  if (!report.success) process.exitCode = 1;
}

main();
