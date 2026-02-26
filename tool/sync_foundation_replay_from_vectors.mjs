#!/usr/bin/env node

import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const flutterRoot = path.resolve(__dirname, "..");
const vectorsPath = path.resolve(
  flutterRoot,
  "docs",
  "foundation_golden_vectors.json",
);
const replayDir = path.resolve(
  flutterRoot,
  "lib",
  "features",
  "foundation",
  "engines",
  "replay",
);

const ENGINE_TO_REPLAY_BASE = new Map([
  ["eng:foundation:quant:maaser_core", "maaser_core"],
  ["eng:foundation:quant:counting_time_applied", "maaser_counting_time_applied"],
  ["foundation_probability_stats_count", "probability_stats_count"],
  ["eng:foundation:quant:maaser_strategy_playbook", "maaser_strategy_playbook"],
  ["maaserCyclesPatterns", "maaser_cycles_patterns"],
  ["maaserQuickOpsPlaybook", "maaser_quick_ops_playbook"],
  ["maaserEquationsAlgebra", "maaser_equations_algebra"],
  ["maaserDecimalsOps", "maaser_decimals_ops"],
  ["maaserFractionsPlaybook", "maaser_fractions_playbook"],
  ["maaserRootsRadicals", "maaser_roots_radicals"],
  ["maaserExponents", "maaser_exponents"],
  ["maaserSpeedMotion", "maaser_speed_motion"],
  ["maaserRatiosPercents", "maaser_ratios_percents"],
  ["maaserPercentCommerce", "maaser_percent_commerce"],
  ["maaserProportionsRatios", "maaser_proportions_ratios"],
  ["maaserGeometryDiagrams", "maaser_geometry_diagrams"],
  ["maaserArithmeticMean", "maaser_arithmetic_mean"],
  ["maaserTrianglesGeometry", "maaser_triangles_geometry"],
  ["maaserRectangle", "maaser_rectangle"],
  ["maaserSquareRhombus", "maaser_square_rhombus"],
  ["maaserCircleGeometry", "maaser_circle_geometry"],
  ["maaserParallelTransversal", "maaser_parallel_transversal"],
  ["three_dim_solids_v1", "three_dim_solids"],
]);

const REPLAY_BASE_TO_CONST_NAME = new Map([
  ["maaser_core", "kMaaserCoreReplayJsonByKey"],
  ["maaser_counting_time_applied", "kCountingTimeAppliedReplayJsonByKey"],
  ["probability_stats_count", "kProbabilityStatsCountReplayJsonByKey"],
  ["maaser_strategy_playbook", "kMaaserStrategyPlaybookReplayJsonByKey"],
  ["maaser_cycles_patterns", "kMaaserCyclesPatternsReplayJsonByKey"],
  ["maaser_quick_ops_playbook", "kMaaserQuickOpsReplayJsonByKey"],
  ["maaser_equations_algebra", "kMaaserEquationsAlgebraReplayJsonByKey"],
  ["maaser_decimals_ops", "kMaaserDecimalsOpsReplayJsonByKey"],
  ["maaser_fractions_playbook", "kMaaserFractionsReplayJsonByKey"],
  ["maaser_roots_radicals", "kMaaserRootsRadicalsReplayJsonByKey"],
  ["maaser_exponents", "kMaaserExponentsReplayJsonByKey"],
  ["maaser_speed_motion", "kMaaserSpeedMotionReplayJsonByKey"],
  ["maaser_ratios_percents", "kMaaserRatiosPercentsReplayJsonByKey"],
  ["maaser_percent_commerce", "kMaaserPercentCommerceReplayJsonByKey"],
  ["maaser_proportions_ratios", "kMaaserProportionsRatiosReplayJsonByKey"],
  ["maaser_geometry_diagrams", "kMaaserGeometryDiagramsReplayJsonByKey"],
  ["maaser_arithmetic_mean", "kMaaserArithmeticMeanReplayJsonByKey"],
  ["maaser_triangles_geometry", "kMaaserTrianglesGeometryReplayJsonByKey"],
  ["maaser_rectangle", "kMaaserRectangleReplayJsonByKey"],
  ["maaser_square_rhombus", "kMaaserSquareRhombusReplayJsonByKey"],
  ["maaser_circle_geometry", "kMaaserCircleGeometryReplayJsonByKey"],
  ["maaser_parallel_transversal", "kMaaserParallelTransversalReplayJsonByKey"],
  ["three_dim_solids", "kThreeDimSolidsReplayJsonByKey"],
]);

function escapeDartString(value) {
  return value
    .replace(/\\/g, "\\\\")
    .replace(/'/g, "\\'")
    .replace(/\r/g, "\\r")
    .replace(/\n/g, "\\n");
}

function ensureObject(value) {
  return value && typeof value === "object" && !Array.isArray(value);
}

function buildReplayPayload(row) {
  return {
    prompt_ar: row.prompt_ar ?? "",
    choices_ar: Array.isArray(row.choices_ar) ? row.choices_ar : [],
    correct_index:
      typeof row.correct_index === "number" ? row.correct_index : 0,
    explanation_ar: row.explanation_ar ?? "",
    difficulty: typeof row.difficulty === "number" ? row.difficulty : 1,
    distractor_tags: Array.isArray(row.distractor_tags)
      ? row.distractor_tags
      : [],
    params: ensureObject(row.params) ? row.params : {},
  };
}

async function main() {
  const decoded = JSON.parse(await fs.readFile(vectorsPath, "utf8"));
  if (!ensureObject(decoded)) {
    throw new Error("Invalid vectors root (expected object).");
  }
  if (!Array.isArray(decoded.vectors)) {
    throw new Error("Invalid vectors document (missing vectors array).");
  }

  const rowsByReplayBase = new Map();
  const unknownEngineIds = new Set();

  for (const rawRow of decoded.vectors) {
    if (!ensureObject(rawRow)) continue;
    const row = rawRow;
    const engineId = String(row.engine_id ?? "").trim();
    const axisId = String(row.axis_id ?? "").trim();
    const seed = row.seed;
    const stepIndex = row.step_index;
    if (
      engineId.length === 0 ||
      axisId.length === 0 ||
      typeof seed !== "number" ||
      typeof stepIndex !== "number"
    ) {
      continue;
    }

    const replayBase = ENGINE_TO_REPLAY_BASE.get(engineId);
    if (!replayBase) {
      unknownEngineIds.add(engineId);
      continue;
    }

    const key = `${axisId}|${seed}|${stepIndex}`;
    if (!rowsByReplayBase.has(replayBase)) {
      rowsByReplayBase.set(replayBase, new Map());
    }
    rowsByReplayBase.get(replayBase).set(key, buildReplayPayload(row));
  }

  if (unknownEngineIds.size > 0) {
    throw new Error(
      `Unknown engine_id values in vectors: ${Array.from(unknownEngineIds)
        .sort()
        .join(", ")}`,
    );
  }

  const replayBases = Array.from(new Set(ENGINE_TO_REPLAY_BASE.values())).sort(
    (a, b) => a.localeCompare(b),
  );
  const writes = [];
  let totalRows = 0;

  for (const replayBase of replayBases) {
    const entriesMap = rowsByReplayBase.get(replayBase) ?? new Map();
    const entries = Array.from(entriesMap.entries()).sort(([a], [b]) =>
      a.localeCompare(b),
    );
    totalRows += entries.length;

    const constName = REPLAY_BASE_TO_CONST_NAME.get(replayBase);
    if (!constName) {
      throw new Error(`Missing replay constant mapping for ${replayBase}.`);
    }
    const lines = [
      "// Generated from docs/foundation_golden_vectors.json for strict replay parity.",
      `const Map<String, String> ${constName} = {`,
    ];

    for (const [key, value] of entries) {
      const encoded = JSON.stringify(value);
      lines.push(`  '${escapeDartString(key)}':`);
      lines.push(`      '${escapeDartString(encoded)}',`);
    }

    lines.push("};", "");
    const outPath = path.resolve(replayDir, `${replayBase}_replay.dart`);
    writes.push(fs.writeFile(outPath, lines.join("\n"), "utf8"));
  }

  await Promise.all(writes);
  console.log(
    `Replay files synced from vectors: ${replayBases.length} files, ${totalRows} rows.`,
  );
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
});
