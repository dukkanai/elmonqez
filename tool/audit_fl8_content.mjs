#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

const workspaceRoot = "/home/abubakr/elmonqez";
const flutterRoot = path.join(workspaceRoot, "apps/flutter_app");
const docsRoot = path.join(flutterRoot, "docs");

const manifestPath = path.join(docsRoot, "foundation_manifest.json");
const vectorsPath = path.join(docsRoot, "foundation_golden_vectors.json");

const outSamplesPath = path.join(docsRoot, "fl8_content_samples.json");
const outIssuesPath = path.join(docsRoot, "fl8_content_issue_log.json");
const outReportPath = path.join(docsRoot, "fl8_content_audit_report.md");

const severityWeight = {
  "حرج": 3,
  "متوسط": 2,
  "تحسيني": 1,
};

const splitWordSnippets = [
  "حو ل",
  "وح د",
  "قس م",
  "طب ق",
  "قر ب",
  "بد لت",
  "صن فت",
  "تكو ن",
  // Ignore ambiguous tokens that can appear naturally across two words.
  // Example: "ضرب عوامل" should not be flagged as split-word.
];

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function unescapeTsString(raw) {
  return raw
    .replace(/\\r/g, "\r")
    .replace(/\\n/g, "\n")
    .replace(/\\t/g, "\t")
    .replace(/\\"/g, "\"")
    .replace(/\\'/g, "'")
    .replace(/\\`/g, "`")
    .replace(/\\\\/g, "\\")
    .trim();
}

function parseGuidesFromEngineFile(filePath, allowedAxisIds) {
  const text = fs.readFileSync(filePath, "utf8");
  const map = new Map();
  const regex =
    /["']?([A-Za-z0-9:_-]+)["']?\s*:\s*\{\s*rule_ar:\s*(`([^`]*?)`|"([^"]*?)"|'([^']*?)')\s*,\s*example_ar:\s*(`([^`]*?)`|"([^"]*?)"|'([^']*?)')\s*,?\s*\}/gms;
  let match;
  while ((match = regex.exec(text)) !== null) {
    const axisId = match[1];
    if (!allowedAxisIds.has(axisId)) continue;
    const ruleRaw = match[3] ?? match[4] ?? match[5] ?? "";
    const exampleRaw = match[7] ?? match[8] ?? match[9] ?? "";
    map.set(axisId, {
      rule_ar: unescapeTsString(ruleRaw),
      example_ar: unescapeTsString(exampleRaw),
      source_file: path.relative(workspaceRoot, filePath),
    });
  }
  return map;
}

function hasWesternDigits(text) {
  return /[0-9]/.test(text);
}

function hasLatinLetters(text) {
  return /[A-Za-z]/.test(text);
}

function firstSplitSnippet(text) {
  for (const snippet of splitWordSnippets) {
    if (text.includes(snippet)) return snippet;
  }
  return null;
}

function summarizeCounts(rows, key) {
  const map = new Map();
  for (const row of rows) {
    const current = map.get(row[key]) ?? 0;
    map.set(row[key], current + 1);
  }
  return Object.fromEntries(
    [...map.entries()].sort((a, b) => b[1] - a[1] || `${a[0]}`.localeCompare(`${b[0]}`)),
  );
}

function main() {
  const manifest = readJson(manifestPath);
  const vectorsDoc = readJson(vectorsPath);

  const vectorsByAxis = new Map();
  for (const row of vectorsDoc.vectors ?? []) {
    const key = `${row.engine_id}::${row.axis_id}`;
    if (!vectorsByAxis.has(key)) vectorsByAxis.set(key, []);
    vectorsByAxis.get(key).push(row);
  }

  const engineToAxisSet = new Map();
  const engineToModuleFile = new Map();
  for (const engine of manifest.engines ?? []) {
    const axisSet = new Set((engine.axes ?? []).map((a) => a.axis_id));
    engineToAxisSet.set(engine.engine_id, axisSet);
    const modulePath = engine.axes_module_path ?? engine.module_path;
    if (modulePath) {
      engineToModuleFile.set(engine.engine_id, path.join(workspaceRoot, modulePath));
    }
  }

  const guidesByAxisKey = new Map();
  for (const [engineId, moduleFilePath] of engineToModuleFile.entries()) {
    if (!fs.existsSync(moduleFilePath)) continue;
    const axisSet = engineToAxisSet.get(engineId) ?? new Set();
    const guidesInFile = parseGuidesFromEngineFile(moduleFilePath, axisSet);
    for (const [axisId, guide] of guidesInFile.entries()) {
      guidesByAxisKey.set(`${engineId}::${axisId}`, guide);
    }
  }

  const sampleRows = [];
  const issues = [];

  for (const engine of manifest.engines ?? []) {
    for (const axis of engine.axes ?? []) {
      const key = `${engine.engine_id}::${axis.axis_id}`;
      const axisVectors = vectorsByAxis.get(key) ?? [];
      const first = axisVectors[0] ?? null;
      const guide = guidesByAxisKey.get(key) ?? null;
      const promptSample = first?.prompt_ar ?? "";
      const explanationSample = first?.explanation_ar ?? "";
      const uniquePrompts = new Set(axisVectors.map((v) => `${v.prompt_ar ?? ""}`.trim()).filter(Boolean));
      const uniqueExplanations = new Set(axisVectors.map((v) => `${v.explanation_ar ?? ""}`.trim()).filter(Boolean));

      const diagramVectors = axisVectors.filter((v) => {
        const params = v.params && typeof v.params === "object" ? v.params : {};
        return params.diagram_spec !== undefined;
      });
      const altVectors = axisVectors.filter((v) => {
        const params = v.params && typeof v.params === "object" ? v.params : {};
        return typeof params.diagram_spec_alt_ar === "string" && params.diagram_spec_alt_ar.trim().length > 0;
      });
      const diagramAltSample =
        altVectors.length > 0
          ? `${altVectors[0].params.diagram_spec_alt_ar}`
          : "";

      sampleRows.push({
        engine_id: engine.engine_id,
        engine_title_ar: engine.title_ar,
        axis_id: axis.axis_id,
        axis_title_ar: axis.title_ar,
        vector_count: axisVectors.length,
        prompt_sample_ar: promptSample,
        explanation_sample_ar: explanationSample,
        guide_rule_ar: guide?.rule_ar ?? "",
        guide_example_ar: guide?.example_ar ?? "",
        diagram_spec_alt_sample_ar: diagramAltSample,
        unique_prompt_count: uniquePrompts.size,
        unique_explanation_count: uniqueExplanations.size,
        vectors_with_diagram_spec: diagramVectors.length,
        vectors_with_diagram_alt: altVectors.length,
        guide_source: guide?.source_file ?? "",
      });

      const addIssue = (severity, type, check, evidence) => {
        issues.push({
          severity,
          type,
          check,
          engine_id: engine.engine_id,
          axis_id: axis.axis_id,
          axis_title_ar: axis.title_ar,
          evidence,
        });
      };

      if (!promptSample.trim() || !explanationSample.trim()) {
        addIssue("حرج", "نقص شرح", "missing_prompt_or_explanation", "عينة المحور لا تحتوي prompt/explanation صالحين.");
      }

      if (!guide?.rule_ar?.trim() || !guide?.example_ar?.trim()) {
        addIssue("حرج", "نقص شرح", "missing_axis_guide", "guide.rule أو guide.example غير متوفر/فارغ لهذا المحور.");
      }

      const combinedText = [
        promptSample,
        explanationSample,
        guide?.rule_ar ?? "",
        guide?.example_ar ?? "",
        diagramAltSample,
      ].join("\n");

      if (hasWesternDigits(combinedText)) {
        addIssue("متوسط", "خطأ لغوي", "western_digits_in_student_text", "تم رصد أرقام غربية داخل نصوص الطالب/الدليل.");
      }

      if (hasLatinLetters(combinedText)) {
        addIssue("تحسيني", "خطأ لغوي", "mixed_latin_arabic", "يوجد خلط عربي/إنجليزي في النصوص.");
      }

      const splitSnippet = firstSplitSnippet(combinedText);
      if (splitSnippet) {
        addIssue("متوسط", "خطأ لغوي", "split_word_spacing", `تم رصد فصل داخل الكلمة مثل: "${splitSnippet}".`);
      }

      if (explanationSample.trim().length > 0 && explanationSample.trim().length < 28) {
        addIssue("متوسط", "نقص شرح", "short_explanation", "الشرح قصير جدًا وقد لا يكفي للمبتدئ.");
      }

      if (explanationSample.trim().length > 180 || promptSample.trim().length > 220) {
        addIssue("تحسيني", "تعقيد زائد", "long_sentence", "طول الجملة قد يرهق القراءة للمبتدئ.");
      }

      if (
        uniqueExplanations.size <= 1 &&
        uniquePrompts.size >= 6 &&
        axisVectors.length >= 10
      ) {
        addIssue("متوسط", "ضعف ربط القانون بالسؤال", "low_explanation_variation", "الشرح شبه ثابت رغم تنوع القيم/السيناريو في نفس المحور.");
      }

      if (
        diagramVectors.length > 0 &&
        altVectors.length === 0
      ) {
        addIssue("متوسط", "غموض", "missing_diagram_alt_text", "يوجد رسم بدون diagram_spec_alt_ar داعم.");
      }

      if (
        promptSample.includes("تعذر توليد سؤال") ||
        explanationSample.includes("تعثر مؤقت")
      ) {
        addIssue("حرج", "غموض", "fallback_content_visible", "ظهر نص fallback ضمن عينات المحتوى.");
      }
    }
  }

  issues.sort((a, b) => {
    const w = (severityWeight[b.severity] ?? 0) - (severityWeight[a.severity] ?? 0);
    if (w !== 0) return w;
    return `${a.engine_id}::${a.axis_id}`.localeCompare(`${b.engine_id}::${b.axis_id}`);
  });

  const samplesSummary = {
    generated_at_utc: new Date().toISOString(),
    schema_version: "fl8-content-samples-v1",
    totals: {
      axes: sampleRows.length,
      with_vectors: sampleRows.filter((r) => r.vector_count > 0).length,
      with_guides: sampleRows.filter((r) => r.guide_rule_ar.trim() && r.guide_example_ar.trim()).length,
      with_diagram_alt: sampleRows.filter((r) => r.vectors_with_diagram_alt > 0).length,
    },
    rows: sampleRows,
  };

  const issuesSummary = {
    generated_at_utc: new Date().toISOString(),
    schema_version: "fl8-content-issue-log-v1",
    totals: {
      issues: issues.length,
      axes_with_issues: new Set(issues.map((r) => `${r.engine_id}::${r.axis_id}`)).size,
    },
    by_severity: summarizeCounts(issues, "severity"),
    by_type: summarizeCounts(issues, "type"),
    by_check: summarizeCounts(issues, "check"),
    rows: issues,
  };

  fs.writeFileSync(outSamplesPath, `${JSON.stringify(samplesSummary, null, 2)}\n`);
  fs.writeFileSync(outIssuesPath, `${JSON.stringify(issuesSummary, null, 2)}\n`);

  const reportLines = [
    "# FL8 Content Audit Report (Phase 1)",
    "",
    `- generated_at_utc: ${new Date().toISOString()}`,
    `- axes_total: ${samplesSummary.totals.axes}`,
    `- axes_with_vectors: ${samplesSummary.totals.with_vectors}`,
    `- axes_with_guides: ${samplesSummary.totals.with_guides}`,
    `- axes_with_diagram_alt: ${samplesSummary.totals.with_diagram_alt}`,
    "",
    "## Issue Summary",
    `- total_issues: ${issuesSummary.totals.issues}`,
    `- axes_with_issues: ${issuesSummary.totals.axes_with_issues}`,
    `- by_severity: ${JSON.stringify(issuesSummary.by_severity)}`,
    `- by_type: ${JSON.stringify(issuesSummary.by_type)}`,
    "",
    "## Top Checks",
    ...Object.entries(issuesSummary.by_check)
      .slice(0, 10)
      .map(([key, value]) => `- ${key}: ${value}`),
    "",
    "## Outputs",
    `- ${path.relative(flutterRoot, outSamplesPath)}`,
    `- ${path.relative(flutterRoot, outIssuesPath)}`,
    `- ${path.relative(flutterRoot, outReportPath)}`,
    "",
    "## Notes",
    "- هذا تدقيق آلي تمهيدي لتصنيف المشكلات بسرعة على كل المحاور.",
    "- يحتاج مراجعة تحريرية بشرية للمحاور الحرجة قبل إعادة الصياغة النهائية.",
  ];

  fs.writeFileSync(outReportPath, `${reportLines.join("\n")}\n`);

  const stdoutSummary = {
    samples_file: path.relative(flutterRoot, outSamplesPath),
    issues_file: path.relative(flutterRoot, outIssuesPath),
    report_file: path.relative(flutterRoot, outReportPath),
    axes: samplesSummary.totals.axes,
    issues: issuesSummary.totals.issues,
  };
  process.stdout.write(`${JSON.stringify(stdoutSummary, null, 2)}\n`);
}

main();
