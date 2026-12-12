// Offline validator for all 9 WoW: Forever profession guides, generated Lua modules,
// and the Wowhead "Choose Your Luck" probability math against the Alchemy benchmark.
// Usage: node tools/validate_data.mjs

import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT = path.resolve(__dirname, "..");
const REF_DIR = path.join(ROOT, "reference_guides");
const DATA_DIR = path.join(ROOT, "ForeverProfessionGuides", "Data");

const MERGED_JSON_PATH = path.join(REF_DIR, "wowhead_forever_guides.json");
const FISHING_JSON_PATH = path.join(REF_DIR, "wowhead_forever_fishing.json");

const EXPECTED_LUA_FILES = [
  "Alchemy.lua",
  "Blacksmithing.lua",
  "Enchanting.lua",
  "Engineering.lua",
  "Leatherworking.lua",
  "Tailoring.lua",
  "Cooking.lua",
  "FirstAid.lua",
  "Fishing.lua",
];

// Same formula implemented in Core/Calculator.lua
function computeStepMoments(fromSkill, toSkill, colors, skillUps = 1, recipeId = 1) {
  if (fromSkill >= toSkill) {
    return { mean: 0, variance: 0, m3: 0, minCrafts: 0 };
  }
  const span = toSkill - fromSkill;
  const stepGain = Math.max(1, skillUps || 1);

  // Special non-craft step (e.g. Enchanting Disenchanting recipe == 0)
  if (recipeId === 0 || !Array.isArray(colors) || colors.length < 4) {
    const c = Math.ceil(span / stepGain);
    return { mean: c, variance: 0, m3: 0, minCrafts: c };
  }

  const y = colors[1];
  const gr = colors[3];

  let mean = 0;
  let variance = 0;
  let m3 = 0;
  let minCrafts = 0;

  let s = fromSkill;
  while (s < toSkill) {
    let p;
    if (s < y) {
      p = 1.0;
    } else if (s >= gr) {
      p = 0.01;
    } else {
      p = Math.max(0.01, Math.min(1.0, (gr - s + 1) / Math.max(1, gr - y + 1)));
    }

    mean += 1 / p;
    variance += (1 - p) / (p * p);
    m3 += ((1 - p) * (2 - p)) / (p * p * p);
    minCrafts += 1;
    s += stepGain;
  }

  return { mean, variance, m3, minCrafts };
}

function summarizeMoments(moments) {
  const { mean, variance, m3, minCrafts } = moments;
  const avg = Math.max(minCrafts || 0, Math.round(mean));
  if (variance <= 1e-9) {
    return { avg, p90: avg, p99: avg, guaranteed: true, minCrafts };
  }

  const cornishFisher = (z) => {
    const skewTerm = ((z * z - 1) / 6) * (m3 / variance);
    const est = mean + z * Math.sqrt(variance) + skewTerm;
    return Math.max(avg, Math.ceil(est));
  };

  return {
    avg,
    p90: cornishFisher(1.28155),
    p99: cornishFisher(2.32635),
    guaranteed: false,
    minCrafts,
  };
}

function checkLuaSyntaxBasics(filePath) {
  const content = fs.readFileSync(filePath, "utf8");
  const name = path.basename(filePath);
  assert(content.length > 100, `${name} is unexpectedly small`);
  assert(/local\s+\w+\s*,\s*ns\s*=\s*\.\.\./.test(content), `${name} missing 'local _, ns = ...' namespace line`);

  let braceDepth = 0;
  let parenDepth = 0;
  let inStr = false;
  let strChar = "";
  let escaped = false;
  let inLineComment = false;
  let codeOnly = "";

  for (let i = 0; i < content.length; i++) {
    const ch = content[i];
    if (inLineComment) {
      if (ch === "\n") {
        inLineComment = false;
        codeOnly += "\n";
      }
      continue;
    }
    if (inStr) {
      if (escaped) {
        escaped = false;
      } else if (ch === "\\") {
        escaped = true;
      } else if (ch === strChar) {
        inStr = false;
        codeOnly += " ";
      }
      continue;
    }
    if (ch === "-" && content[i + 1] === "-") {
      inLineComment = true;
      i++;
      continue;
    }
    if (ch === '"' || ch === "'") {
      inStr = true;
      strChar = ch;
      continue;
    }
    if (ch === "/" && content[i + 1] === "/") {
      throw new Error(`${name} contains Lua 5.3+ '//' floor division operator at index ${i}`);
    }
    if (ch === "{") braceDepth++;
    if (ch === "}") {
      braceDepth--;
      assert(braceDepth >= 0, `${name} has unmatched '}' at index ${i}`);
    }
    if (ch === "(") parenDepth++;
    if (ch === ")") {
      parenDepth--;
      assert(parenDepth >= 0, `${name} has unmatched ')' at index ${i}`);
    }
    codeOnly += ch;
  }
  assert(!inStr, `${name} has unterminated string literal`);
  assert.equal(braceDepth, 0, `${name} has unbalanced '{' (depth=${braceDepth})`);
  assert.equal(parenDepth, 0, `${name} has unbalanced '(' (depth=${parenDepth})`);
  assert(!/\bgoto\b/.test(codeOnly), `${name} contains Lua 5.2+ 'goto' keyword`);

  // Check block balance for Core/ and UI/ files (function/then/do vs end, ignoring elseif)
  if (!filePath.includes(`${path.sep}Data${path.sep}`) || name === "Schema.lua") {
    const tokens = codeOnly.match(/\b(function|elseif|then|do|end|repeat|until)\b/g) || [];
    let blockDepth = 0;
    for (const tok of tokens) {
      if (tok === "function" || tok === "then" || tok === "do" || tok === "repeat") {
        blockDepth++;
      } else if (tok === "elseif") {
        // elseif is paired with a subsequent 'then', which shouldn't increment net depth
        blockDepth--;
      } else if (tok === "end" || tok === "until") {
        blockDepth--;
        assert(blockDepth >= 0, `${name} has unmatched '${tok}'`);
      }
    }
    assert.equal(blockDepth, 0, `${name} has unbalanced block keywords (depth=${blockDepth})`);
  }
}

function validateTocAndAllLua() {
  const addonDir = path.join(ROOT, "ForeverProfessionGuides");
  const tocPath = path.join(addonDir, "ForeverProfessionGuides.toc");
  assert(fs.existsSync(tocPath), "Missing ForeverProfessionGuides.toc");

  const tocLines = fs
    .readFileSync(tocPath, "utf8")
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l.length > 0 && !l.startsWith("#"));

  const tocSet = new Set();
  for (const rel of tocLines) {
    const norm = rel.replace(/\\/g, path.sep);
    const full = path.join(addonDir, norm);
    assert(fs.existsSync(full), `Missing file referenced in .toc: ${rel}`);
    checkLuaSyntaxBasics(full);
    tocSet.add(path.resolve(full));
  }

  // Ensure no stray .lua files exist outside .toc
  const walk = (dir) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) {
        walk(full);
      } else if (entry.name.endsWith(".lua")) {
        assert(tocSet.has(path.resolve(full)), `Lua file missing from .toc: ${full}`);
      }
    }
  };
  walk(addonDir);
  return tocLines.length;
}

function validateCraftingGuides(guides) {
  const expectedIds = ["171", "164", "333", "202", "165", "197", "185", "129"];
  for (const id of expectedIds) {
    assert(guides[id], `Missing skillId ${id} in merged JSON`);
    const g = guides[id];
    const steps = g.guide?.steps || [];
    assert(steps.length > 0, `Skill ${id} has no steps`);
    assert.equal(steps[0].from, 1, `Skill ${id} should start at 1 (got ${steps[0].from})`);
    assert.equal(steps[steps.length - 1].to, 300, `Skill ${id} should end at 300 (got ${steps[steps.length - 1].to})`);

    let prevTo = 1;
    for (let i = 0; i < steps.length; i++) {
      const st = steps[i];
      assert(st.from < st.to, `Skill ${id} step ${i}: from (${st.from}) >= to (${st.to})`);
      assert.equal(st.from, prevTo, `Skill ${id} step ${i}: gap/overlap (${prevTo} -> ${st.from})`);
      prevTo = st.to;

      if (st.recipe !== 0) {
        assert(g.recipes[String(st.recipe)], `Skill ${id} step ${i}: missing recipe ${st.recipe}`);
      }
    }

    for (const [rid, rec] of Object.entries(g.recipes)) {
      assert(Array.isArray(rec.colors) && rec.colors.length === 4, `Skill ${id} recipe ${rid}: invalid colors`);
      for (const [itemId, qty] of rec.reagents || []) {
        assert(qty > 0, `Skill ${id} recipe ${rid}: reagent ${itemId} has qty <= 0`);
        assert(g.items[String(itemId)], `Skill ${id} recipe ${rid}: missing item ${itemId}`);
      }
      if (rec.creates) {
        assert(g.items[String(rec.creates[0])], `Skill ${id} recipe ${rid}: missing created item ${rec.creates[0]}`);
      }
      for (const v of rec.vendor || []) {
        assert(g.vendors[String(v.npc)], `Skill ${id} recipe ${rid}: missing vendor ${v.npc}`);
      }
    }
  }
}

function validateFishingGuide(fishing) {
  assert.equal(fishing.skillId, 356);
  assert.equal(fishing.tiers.length, 4);
  const artisan = fishing.tiers.find((t) => t.rank === "Artisan");
  assert(artisan?.quest?.requiredFish?.length === 4, "Fishing Artisan quest must list 4 fish");
  assert.equal(fishing.levelingBrackets[0].from, 1);
  assert.equal(fishing.levelingBrackets[fishing.levelingBrackets.length - 1].to, 300);
}

function verifyAlchemyBenchmark(alchemy) {
  console.log("\n=== Alchemy (171) Probability Parity Check (Tried & Tested in Forever) ===");
  const totalMoments = { mean: 0, variance: 0, m3: 0, minCrafts: 0 };

  for (const st of alchemy.guide.steps) {
    const rec = alchemy.recipes[String(st.recipe)];
    const m = computeStepMoments(st.from, st.to, rec.colors, rec.skillUps, st.recipe);
    totalMoments.mean += m.mean;
    totalMoments.variance += m.variance;
    totalMoments.m3 += m.m3;
    totalMoments.minCrafts += m.minCrafts;
    const res = summarizeMoments(m);
    console.log(
      `  ${String(st.from).padStart(3)} -> ${String(st.to).padEnd(3)} | ${rec.name.padEnd(32)} | avg=${String(res.avg).padStart(2)}  p90=${String(res.p90).padStart(2)}  p99=${String(res.p99).padStart(2)} ${res.guaranteed ? "(guaranteed)" : ""}`
    );
  }

  const tot = summarizeMoments(totalMoments);
  console.log(`  TOTAL (joint distribution): avg=${tot.avg} (Wowhead: 319), p90=${tot.p90} (Wowhead: 326), p99=${tot.p99} (Wowhead: 334)`);
  assert(Math.abs(tot.avg - 319) <= 2, `Alchemy avg ${tot.avg} drifted too far from 319`);
  assert(Math.abs(tot.p90 - 326) <= 2, `Alchemy p90 ${tot.p90} drifted too far from 326`);
  assert(Math.abs(tot.p99 - 334) <= 2, `Alchemy p99 ${tot.p99} drifted too far from 334`);
}

function main() {
  const tocCount = validateTocAndAllLua();
  console.log(`Verified .toc and all ${tocCount} AddOn Lua files (Core, Data, UI) pass Lua 5.1 structural checks.`);

  for (const file of EXPECTED_LUA_FILES) {
    const p = path.join(DATA_DIR, file);
    assert(fs.existsSync(p), `Missing Lua data file: ${p}`);
  }

  if (fs.existsSync(MERGED_JSON_PATH) && fs.existsSync(FISHING_JSON_PATH)) {
    const guides = JSON.parse(fs.readFileSync(MERGED_JSON_PATH, "utf8"));
    validateCraftingGuides(guides);
    console.log("Verified all 8 crafting/secondary guides (steps, recipes, reagents, items, vendors).");

    const fishing = JSON.parse(fs.readFileSync(FISHING_JSON_PATH, "utf8"));
    validateFishingGuide(fishing);
    console.log("Verified Fishing guide (4 tiers, 4 Nat Pagle fish, 1-300 brackets).");

    verifyAlchemyBenchmark(guides["171"]);
  } else {
    console.log("Skipped reference_guides/ JSON validation (gitignored local reference archives not present).");
  }
  console.log("\nALL DATA & MATH CHECKS PASSED.");
}

main();
