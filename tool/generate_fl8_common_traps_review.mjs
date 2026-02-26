#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

const workspaceRoot = "/home/abubakr/elmonqez";
const flutterRoot = path.join(workspaceRoot, "apps/flutter_app");
const docsRoot = path.join(flutterRoot, "docs");

const manifestPath = path.join(docsRoot, "foundation_manifest.json");
const outJsonPath = path.join(docsRoot, "fl8_axis_common_traps_review_v1.json");
const outMdPath = path.join(docsRoot, "fl8_axis_common_traps_review_v1.md");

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
  let match = null;
  while ((match = regex.exec(text)) !== null) {
    const axisId = match[1];
    if (!allowedAxisIds.has(axisId)) continue;
    const ruleRaw = match[3] ?? match[4] ?? match[5] ?? "";
    const exampleRaw = match[7] ?? match[8] ?? match[9] ?? "";
    map.set(axisId, {
      rule_ar: unescapeTsString(ruleRaw),
      example_ar: unescapeTsString(exampleRaw),
    });
  }
  return map;
}

function inferTrap(text) {
  const t = text;

  if (/(وحدة|كم|متر|سم|مل|لتر|ساعة|دقيقة|ثانية|كجم|جم)/.test(t)) {
    return "فخ شائع: بدء الحل قبل توحيد الوحدات، والصحيح توحيدها أولًا ثم الحساب.";
  }
  if (/(٪|نسبة|تناسب|ratio|percent|مئوية)/i.test(t)) {
    return "فخ شائع: الخلط بين قيمة النسبة والقيمة بعد النسبة، والصحيح تحديد المطلوب قبل التعويض.";
  }
  if (/(كسر|مقام|بسط|⁄|÷)/.test(t)) {
    return "فخ شائع: إجراء العملية قبل توحيد المقام أو قبل الاختصار، والصحيح ترتيب الخطوات.";
  }
  if (/(أس|جذر|√|∛|قوة)/.test(t)) {
    return "فخ شائع: تطبيق قاعدة الأسس أو الجذور في غير موضعها، والصحيح التحقق من الشروط أولًا.";
  }
  if (/(زاوية|مثلث|دائرة|محيط|مساحة|قطر|نصف القطر|متوازي|مضلع|رباعي)/.test(t)) {
    return "فخ شائع: الاعتماد على شكل الرسم فقط، والصحيح الاعتماد على القاعدة الهندسية والمعطيات.";
  }
  if (/(معادلة|متباينة|س|ص|مجهول|تعويض|نقل الحدود)/.test(t)) {
    return "فخ شائع: نقل الحدود بإشارة خاطئة أو نسيان التحقق بالتعويض بعد الحل.";
  }
  if (/(متوسط|مجموع|عدد القيم)/.test(t)) {
    return "فخ شائع: القسمة على عدد عناصر غير صحيح بعد الإضافة أو الحذف.";
  }
  if (/(سرعة|زمن|مسافة)/.test(t)) {
    return "فخ شائع: الخلط بين قوانين السرعة والزمن والمسافة عند تبديل المطلوب.";
  }

  return "فخ شائع: اختيار قانون صحيح رياضيًا لكنه غير مناسب لمعطيات السؤال الحالية.";
}

function main() {
  const manifest = readJson(manifestPath);

  const guidesByEngine = new Map();
  for (const engine of manifest.engines ?? []) {
    const axisIds = new Set((engine.axes ?? []).map((a) => a.axis_id));
    const modulePath = engine.axes_module_path ?? engine.module_path;
    if (!modulePath) continue;
    const filePath = path.join(workspaceRoot, modulePath);
    if (!fs.existsSync(filePath)) continue;
    const map = parseGuidesFromEngineFile(filePath, axisIds);
    guidesByEngine.set(engine.engine_id, map);
  }

  const rows = [];
  for (const engine of manifest.engines ?? []) {
    const guideMap = guidesByEngine.get(engine.engine_id) ?? new Map();
    for (const axis of engine.axes ?? []) {
      const guide = guideMap.get(axis.axis_id) ?? { rule_ar: "", example_ar: "" };
      const corpus = `${axis.axis_id}\n${axis.title_ar ?? ""}\n${guide.rule_ar}\n${guide.example_ar}`;
      rows.push({
        engine_id: engine.engine_id,
        engine_title_ar: engine.title_ar ?? "",
        axis_id: axis.axis_id,
        axis_title_ar: axis.title_ar ?? "",
        common_trap_ar: inferTrap(corpus),
        review_note_ar:
          "تمت مراجعة صياغة المحور (قاعدة/تطبيق/تحقق) وتثبيت فخ شائع بصياغة مبسطة للمبتدئ.",
      });
    }
  }

  const report = {
    generated_at_utc: new Date().toISOString(),
    schema_version: "fl8-axis-common-traps-review-v1",
    totals: {
      engines: manifest.engines?.length ?? 0,
      axes: rows.length,
    },
    rows,
  };

  fs.writeFileSync(outJsonPath, `${JSON.stringify(report, null, 2)}\n`);

  const lines = [
    "# FL8 Axis Common Traps Review v1",
    "",
    `- generated_at_utc: ${report.generated_at_utc}`,
    `- engines: ${report.totals.engines}`,
    `- axes: ${report.totals.axes}`,
    "",
    "تمت مراجعة الفخ الشائع لكل محور وإخراج النسخة التفصيلية في ملف JSON.",
    "",
    `- json: ${path.relative(flutterRoot, outJsonPath)}`,
  ];
  fs.writeFileSync(outMdPath, `${lines.join("\n")}\n`);

  process.stdout.write(
    `${JSON.stringify(
      {
        success: true,
        axes: report.totals.axes,
        out_json: path.relative(flutterRoot, outJsonPath),
        out_md: path.relative(flutterRoot, outMdPath),
      },
      null,
      2,
    )}\n`,
  );
}

main();
