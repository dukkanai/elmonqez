import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

type GoldenVector = {
  engine_id: string;
  axis_id: string;
  seed: number;
  step_index: number;
  prompt_ar: string;
  choices_ar: [string, string, string, string];
  correct_index: 0 | 1 | 2 | 3;
  explanation_ar: string;
  difficulty: number;
  distractor_tags?: string[];
  params: Record<string, unknown>;
};

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const flutterRoot = path.resolve(__dirname, "..");
const outPath = path.resolve(
  flutterRoot,
  "docs",
  "foundation_golden_vectors.json",
);
const manifestPath = path.resolve(
  flutterRoot,
  "docs",
  "foundation_manifest.json",
);
const sampleCount = Number.parseInt(process.env.Foundation_VECTOR_COUNT ?? "20", 10);

async function main() {
  const manifest = JSON.parse(await fs.readFile(manifestPath, "utf8")) as {
    engines?: Array<{ engine_id: string; axes?: Array<{ axis_id: string }> }>;
  };
  const current = JSON.parse(await fs.readFile(outPath, "utf8")) as {
    vectors?: GoldenVector[];
  };

  const vectors = current.vectors ?? [];
  const byAxis = new Map<string, GoldenVector[]>();
  for (const row of vectors) {
    const key = `${row.engine_id}::${row.axis_id}`;
    if (!byAxis.has(key)) byAxis.set(key, []);
    byAxis.get(key)!.push(row);
  }

  const filtered: GoldenVector[] = [];
  for (const engine of manifest.engines ?? []) {
    for (const axis of engine.axes ?? []) {
      const key = `${engine.engine_id}::${axis.axis_id}`;
      const rows = byAxis.get(key) ?? [];
      if (rows.length === 0) {
        throw new Error(`Missing vectors for ${key}`);
      }
      filtered.push(...rows.slice(0, sampleCount));
    }
  }

  const payload = {
    schema: "flutter-foundation-vectors-v1",
    generated_at_utc: new Date().toISOString(),
    source_registry: "apps/flutter_app/docs/foundation_manifest.json",
    sample_count_per_axis: sampleCount,
    totals: {
      engines: manifest.engines?.length ?? 0,
      axes: (manifest.engines ?? []).reduce(
        (sum, e) => sum + (e.axes?.length ?? 0),
        0,
      ),
      vectors: filtered.length,
    },
    vectors: filtered,
  };

  await fs.writeFile(outPath, JSON.stringify(payload, null, 2) + "\n", "utf8");
  console.log(
    `Vectors exported (flutter-local): ${path.relative(flutterRoot, outPath)} (vectors=${filtered.length})`,
  );
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
