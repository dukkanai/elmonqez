#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

const workspaceRoot = "/home/abubakr/elmonqez";
const flutterRoot = path.join(workspaceRoot, "apps/flutter_app");
const docsRoot = path.join(flutterRoot, "docs");

const issueLogPath = path.join(docsRoot, "fl8_content_issue_log.json");
const rulepackPath = path.join(docsRoot, "fl8_phase2_rulepack.json");
const styleGuidePath = path.join(docsRoot, "fl8_arabic_style_guide_v1.md");
const glossaryPath = path.join(docsRoot, "fl8_glossary_v1.json");

const outJsonPath = path.join(docsRoot, "fl8_phase2_verification_report.json");
const outMdPath = path.join(docsRoot, "fl8_phase2_verification_report.md");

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
  const missingFiles = [issueLogPath, rulepackPath, styleGuidePath, glossaryPath].filter(
    (p) => !fs.existsSync(p),
  );
  if (missingFiles.length > 0) {
    const report = {
      schema_version: "fl8-phase2-verification-v1",
      generated_at_utc: new Date().toISOString(),
      success: false,
      blockers: missingFiles,
      gates: [fail("P2-Files", "Required files are missing", { missingFiles })],
    };
    fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);
    fs.writeFileSync(
      outMdPath,
      `# FL8 Phase 2 Verification\n\n- success: false\n- blocker: missing required files\n`,
    );
    process.exitCode = 1;
    return;
  }

  const issueLog = readJson(issueLogPath);
  const rulepack = readJson(rulepackPath);
  const glossary = readJson(glossaryPath);
  const styleGuideText = fs.readFileSync(styleGuidePath, "utf8");

  const gates = [];

  const observedChecks = new Set((issueLog.rows ?? []).map((r) => r.check));
  const mandatoryChecks = new Set(rulepack.mandatory_issue_checks ?? []);
  const uncoveredChecks = [...observedChecks].filter((c) => !mandatoryChecks.has(c));
  if (uncoveredChecks.length === 0) {
    gates.push(
      pass("P2-Coverage-IssueChecks", {
        observed_checks_count: observedChecks.size,
        mandatory_checks_count: mandatoryChecks.size,
      }),
    );
  } else {
    gates.push(
      fail("P2-Coverage-IssueChecks", "Some observed checks are not covered in rule pack", {
        uncoveredChecks,
      }),
    );
  }

  const entries = glossary.entries ?? [];
  const preferred = entries.map((e) => `${e.preferred ?? ""}`.trim()).filter(Boolean);
  const duplicatePreferred = preferred.filter(
    (value, index) => preferred.indexOf(value) !== index,
  );
  const requiredPreferred = [
    "نصف القطر",
    "القطر",
    "المحيط",
    "المساحة",
    "الحجم",
    "نسبة",
    "تناسب",
    "متوسط حسابي",
  ];
  const missingRequiredPreferred = requiredPreferred.filter((x) => !preferred.includes(x));

  if (entries.length >= 20 && duplicatePreferred.length === 0 && missingRequiredPreferred.length === 0) {
    gates.push(
      pass("P2-Glossary-Completeness", {
        entries_count: entries.length,
      }),
    );
  } else {
    gates.push(
      fail("P2-Glossary-Completeness", "Glossary is incomplete or has duplicate preferred terms", {
        entries_count: entries.length,
        duplicatePreferred,
        missingRequiredPreferred,
      }),
    );
  }

  const styleSections = [
    "## قواعد الصياغة الأساسية",
    "## نموذج الشرح المعتمد",
    "## قواعد الكتابة الرياضية",
    "## قواعد RTL للمسائل والمعادلات والكسور",
    "## التحقق الصارم قبل الدمج",
  ];
  const missingStyleSections = styleSections.filter((section) => !styleGuideText.includes(section));
  if (missingStyleSections.length === 0) {
    gates.push(pass("P2-StyleGuide-Structure", { sections: styleSections.length }));
  } else {
    gates.push(
      fail("P2-StyleGuide-Structure", "Missing mandatory style guide sections", {
        missingStyleSections,
      }),
    );
  }

  const prohibitedTokens = new Set(rulepack.split_word_prohibited_tokens ?? []);
  const ignoredAmbiguousTokens = new Set(rulepack.split_word_ambiguous_tokens_ignored ?? []);
  const splitIssues = (issueLog.rows ?? []).filter((r) => r.check === "split_word_spacing");
  const missingSplitCoverage = [];
  for (const row of splitIssues) {
    const match = /مثل:\s*"([^"]+)"/.exec(`${row.evidence ?? ""}`);
    const token = match?.[1];
    if (token && ignoredAmbiguousTokens.has(token)) {
      continue;
    }
    if (token && !prohibitedTokens.has(token)) {
      missingSplitCoverage.push(token);
    }
  }
  if (missingSplitCoverage.length === 0) {
    gates.push(
      pass("P2-SplitWord-Coverage", {
        prohibited_tokens_count: prohibitedTokens.size,
      }),
    );
  } else {
    gates.push(
      fail("P2-SplitWord-Coverage", "Split-word tokens from audit are missing in rule pack", {
        missingSplitCoverage: [...new Set(missingSplitCoverage)],
      }),
    );
  }

  const numericStyle = glossary.numeric_and_symbol_style ?? {};
  const requiredNumericKeys = [
    "digits",
    "decimal_separator",
    "percent_sign",
    "multiply_sign",
    "divide_sign",
    "fraction_slash",
  ];
  const missingNumericKeys = requiredNumericKeys.filter((k) => !(k in numericStyle));
  if (missingNumericKeys.length === 0) {
    gates.push(pass("P2-Numeric-Notation", { numeric_keys: requiredNumericKeys }));
  } else {
    gates.push(
      fail("P2-Numeric-Notation", "Numeric notation style is incomplete", {
        missingNumericKeys,
      }),
    );
  }

  const success = gates.every((g) => g.pass);
  const report = {
    schema_version: "fl8-phase2-verification-v1",
    generated_at_utc: new Date().toISOString(),
    success,
    gates,
    inputs: {
      issue_log: path.relative(flutterRoot, issueLogPath),
      rule_pack: path.relative(flutterRoot, rulepackPath),
      style_guide: path.relative(flutterRoot, styleGuidePath),
      glossary: path.relative(flutterRoot, glossaryPath),
    },
  };

  fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);

  const lines = [
    "# FL8 Phase 2 Verification",
    "",
    `- generated_at_utc: ${report.generated_at_utc}`,
    `- success: ${success}`,
    `- gates_total: ${gates.length}`,
    `- gates_passed: ${gates.filter((g) => g.pass).length}`,
    "",
    "## Gates",
    ...gates.map((g) => `- ${g.gate}: ${g.pass ? "PASS" : "FAIL"}`),
    "",
    "## Inputs",
    `- ${report.inputs.issue_log}`,
    `- ${report.inputs.rule_pack}`,
    `- ${report.inputs.style_guide}`,
    `- ${report.inputs.glossary}`,
  ];
  fs.writeFileSync(outMdPath, `${lines.join("\n")}\n`);

  process.stdout.write(
    `${JSON.stringify(
      {
        success,
        gates_total: gates.length,
        gates_passed: gates.filter((g) => g.pass).length,
        report_json: path.relative(flutterRoot, outJsonPath),
        report_md: path.relative(flutterRoot, outMdPath),
      },
      null,
      2,
    )}\n`,
  );

  if (!success) {
    process.exitCode = 1;
  }
}

main();
