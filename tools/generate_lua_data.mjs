// Generate Lua 5.1 guide data modules from captured Wowhead Forever JSON.
// Usage: node tools/generate_lua_data.mjs

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT = path.resolve(__dirname, "..");
const REF_DIR = path.join(ROOT, "reference_guides");
const DATA_DIR = path.join(ROOT, "ForeverProfessionGuides", "Data");

const BATCH1_PATH = path.join(REF_DIR, "batch1.json");
const BATCH2_PATH = path.join(REF_DIR, "batch2.json");
const MERGED_JSON_PATH = path.join(REF_DIR, "wowhead_forever_guides.json");
const FISHING_JSON_PATH = path.join(REF_DIR, "wowhead_forever_fishing.json");

const STANDARD_TIERS = [
  { id: "apprentice", name: "Apprentice", from: 1, to: 75, minCharLevel: 1, reqSkill: 0 },
  { id: "journeyman", name: "Journeyman", from: 75, to: 150, minCharLevel: 10, reqSkill: 50 },
  { id: "expert", name: "Expert", from: 150, to: 225, minCharLevel: 20, reqSkill: 125 },
  { id: "artisan", name: "Artisan", from: 225, to: 300, minCharLevel: 35, reqSkill: 200 },
];

const SECONDARY_TIERS = [
  { id: "apprentice", name: "Apprentice", from: 1, to: 75, minCharLevel: 1, reqSkill: 0 },
  { id: "journeyman", name: "Journeyman", from: 75, to: 150, minCharLevel: 1, reqSkill: 50 },
  { id: "expert", name: "Expert", from: 150, to: 225, minCharLevel: 1, reqSkill: 125 },
  { id: "artisan", name: "Artisan", from: 225, to: 300, minCharLevel: 35, reqSkill: 200 },
];

const PROFESSION_META = {
  "171": { key: "alchemy", file: "Alchemy.lua", name: "Alchemy", category: "primary", icon: 136240, slug: "alchemy", tiers: STANDARD_TIERS },
  "164": { key: "blacksmithing", file: "Blacksmithing.lua", name: "Blacksmithing", category: "primary", icon: 136241, slug: "blacksmithing", tiers: STANDARD_TIERS },
  "333": { key: "enchanting", file: "Enchanting.lua", name: "Enchanting", category: "primary", icon: 136244, slug: "enchanting", tiers: STANDARD_TIERS },
  "202": { key: "engineering", file: "Engineering.lua", name: "Engineering", category: "primary", icon: 136243, slug: "engineering", tiers: STANDARD_TIERS },
  "165": { key: "leatherworking", file: "Leatherworking.lua", name: "Leatherworking", category: "primary", icon: 136247, slug: "leatherworking", tiers: STANDARD_TIERS },
  "197": { key: "tailoring", file: "Tailoring.lua", name: "Tailoring", category: "primary", icon: 136249, slug: "tailoring", tiers: STANDARD_TIERS },
  "185": { key: "cooking", file: "Cooking.lua", name: "Cooking", category: "secondary", icon: 136271, slug: "cooking", tiers: SECONDARY_TIERS },
  "129": { key: "firstaid", file: "FirstAid.lua", name: "First Aid", category: "secondary", icon: 135966, slug: "first-aid", tiers: SECONDARY_TIERS },
};

const LUA_IDENT_RE = /^[A-Za-z_][A-Za-z0-9_]*$/;
const LUA_KEYWORDS = new Set([
  "and", "break", "do", "else", "elseif", "end", "false", "for", "function",
  "if", "in", "local", "nil", "not", "or", "repeat", "return", "then",
  "true", "until", "while",
]);

function loadBatchJson(filePath, batchKey) {
  const joined = fs.readFileSync(filePath, "utf8").replace(/\r?\n/g, "").trim();
  const parsed = JSON.parse(joined);
  return parsed[batchKey] ?? parsed;
}

function luaStr(s) {
  const escaped = s
    .replace(/\\/g, "\\\\")
    .replace(/"/g, '\\"')
    .replace(/\r/g, "\\r")
    .replace(/\n/g, "\\n")
    .replace(/\t/g, "\\t");
  return `"${escaped}"`;
}

function luaKey(k) {
  if (/^\d+$/.test(k)) {
    return `[${Number(k)}]`;
  }
  if (LUA_IDENT_RE.test(k) && !LUA_KEYWORDS.has(k)) {
    return k;
  }
  return `[${luaStr(k)}]`;
}

function isPrimitive(val) {
  return val === null || val === undefined || typeof val === "boolean" || typeof val === "number" || typeof val === "string";
}

function toLua(val, indent = 0) {
  const pad = "    ".repeat(indent);
  const childPad = "    ".repeat(indent + 1);

  if (val === null || val === undefined) return "nil";
  if (typeof val === "boolean") return val ? "true" : "false";
  if (typeof val === "number") return String(val);
  if (typeof val === "string") return luaStr(val);

  if (Array.isArray(val)) {
    if (val.length === 0) return "{}";
    if (val.every(isPrimitive) && val.length <= 6) {
      const inline = val.map((x) => toLua(x, 0)).join(", ");
      if (inline.length < 90) return `{ ${inline} }`;
    }
    const lines = ["{"];
    for (const item of val) {
      lines.push(`${childPad}${toLua(item, indent + 1)},`);
    }
    lines.push(`${pad}}`);
    return lines.join("\n");
  }

  if (typeof val === "object") {
    const entries = Object.entries(val).filter(([, v]) => v !== null && v !== undefined);
    if (entries.length === 0) return "{}";
    entries.sort(([ka], [kb]) => {
      const aNum = /^\d+$/.test(ka);
      const bNum = /^\d+$/.test(kb);
      if (aNum && bNum) return Number(ka) - Number(kb);
      if (aNum) return -1;
      if (bNum) return 1;
      return ka.localeCompare(kb);
    });
    const lines = ["{"];
    for (const [k, v] of entries) {
      lines.push(`${childPad}${luaKey(k)} = ${toLua(v, indent + 1)},`);
    }
    lines.push(`${pad}}`);
    return lines.join("\n");
  }

  throw new TypeError(`Unsupported type: ${typeof val}`);
}

function normalizeRecipe(rawRecipe) {
  const reagents = (rawRecipe.reagents || []).map(([itemId, qty]) => ({ itemId, qty }));
  const vendor = (rawRecipe.vendor || []).map((v) => ({
    npc: v.npc,
    price: v.price,
    currency: v.currency ?? null,
    item: v.item ?? null,
    limited: Boolean(v.limited),
  }));

  const out = {
    id: rawRecipe.id,
    name: rawRecipe.name,
    learn: rawRecipe.learn ?? 1,
    colors: rawRecipe.colors ?? [1, 1, 1, 1],
    skillUps: rawRecipe.skillUps ?? 1,
    reagents,
    creates: rawRecipe.creates ?? null,
    trainer: Boolean(rawRecipe.trainer),
    cost: rawRecipe.cost ?? 0,
    cooldown: rawRecipe.cooldown ?? 0,
    starter: Boolean(rawRecipe.starter),
    drop: Boolean(rawRecipe.drop),
    quest: Boolean(rawRecipe.quest),
    event: Boolean(rawRecipe.event),
    recipeItem: rawRecipe.recipeItem ?? null,
    reputation: rawRecipe.reputation ?? null,
    specialization: rawRecipe.specialization ?? null,
    forever: Boolean(rawRecipe.forever),
    tools: rawRecipe.tools ?? [],
    focus: rawRecipe.focus ?? null,
  };
  if (vendor.length > 0) out.vendor = vendor;
  return out;
}

function buildProfessionPayload(skillId, raw) {
  const meta = PROFESSION_META[skillId];
  const guide = raw.guide;

  const stepAlternatives = {};
  for (const [k, v] of Object.entries(raw.stepAlternatives || {})) {
    if (Array.isArray(v) && v.length > 0) {
      stepAlternatives[String(Number(k) + 1)] = v;
    }
  }

  const recipes = {};
  for (const [rid, rec] of Object.entries(raw.recipes || {})) {
    recipes[rid] = normalizeRecipe(rec);
  }

  return {
    id: meta.key,
    skillLineID: Number(skillId),
    name: meta.name,
    category: meta.category,
    icon: meta.icon,
    maxSkill: 300,
    sourceUrl: `https://www.wowhead.com/forever/profession-leveling-guides/${meta.slug}`,
    guideMeta: {
      id: guide.id,
      name: guide.name,
      version: guide.version,
    },
    tiers: meta.tiers,
    steps: guide.steps || [],
    stepAlternatives,
    recipes,
    items: raw.items || {},
    vendors: raw.vendors || {},
    tools: raw.tools || {},
  };
}

function writeLuaModule(outPath, headerComment, registerMethod, payload) {
  const content = [
    `-- ${headerComment}`,
    "-- Auto-generated by tools/generate_lua_data.mjs. Do not edit manually.",
    "",
    "local _, ns = ...",
    "",
    `ns.Schema:${registerMethod}(${toLua(payload, 0)})`,
    "",
  ].join("\n");
  fs.writeFileSync(outPath, content, "utf8");
}

function main() {
  fs.mkdirSync(REF_DIR, { recursive: true });
  fs.mkdirSync(DATA_DIR, { recursive: true });

  let merged = {};
  if (fs.existsSync(BATCH1_PATH) && fs.existsSync(BATCH2_PATH)) {
    Object.assign(merged, loadBatchJson(BATCH1_PATH, "batch1"));
    Object.assign(merged, loadBatchJson(BATCH2_PATH, "batch2"));
    fs.writeFileSync(MERGED_JSON_PATH, JSON.stringify(merged, null, 2), "utf8");
    console.log(`Wrote merged archive: ${MERGED_JSON_PATH} (${Object.keys(merged).length} professions)`);
  } else if (fs.existsSync(MERGED_JSON_PATH)) {
    merged = JSON.parse(fs.readFileSync(MERGED_JSON_PATH, "utf8"));
    console.log(`Loaded existing merged archive: ${MERGED_JSON_PATH}`);
  } else {
    throw new Error("Missing Batch 1/2 step outputs and merged archive.");
  }

  for (const [skillId, meta] of Object.entries(PROFESSION_META)) {
    if (!merged[skillId]) {
      throw new Error(`Missing skillId ${skillId} (${meta.name}) in merged data`);
    }
    const payload = buildProfessionPayload(skillId, merged[skillId]);
    const outPath = path.join(DATA_DIR, meta.file);
    writeLuaModule(
      outPath,
      `WoW: Forever ${meta.name} Leveling Guide Data (1-300)`,
      "RegisterProfession",
      payload
    );
    console.log(
      `Generated ${meta.file}: ${payload.steps.length} steps, ${Object.keys(payload.recipes).length} recipes, ${Object.keys(payload.items).length} items, ${Object.keys(payload.vendors).length} vendors`
    );
  }

  const fishingRaw = JSON.parse(fs.readFileSync(FISHING_JSON_PATH, "utf8"));
  const fishingPayload = {
    id: "fishing",
    skillLineID: 356,
    name: "Fishing",
    category: "secondary",
    icon: 136245,
    maxSkill: 300,
    spellId: fishingRaw.spellId,
    sourceUrl: fishingRaw.sourceUrl,
    tiers: fishingRaw.tiers,
    trainers: fishingRaw.trainers,
    levelingBrackets: fishingRaw.levelingBrackets,
    poles: fishingRaw.poles,
    lures: fishingRaw.lures,
    boostFoodAndTemp: fishingRaw.boostFoodAndTemp,
    equipmentAndEnchants: fishingRaw.equipmentAndEnchants,
    foreverChanges: fishingRaw.foreverChanges,
  };
  const fishingOut = path.join(DATA_DIR, "Fishing.lua");
  writeLuaModule(
    fishingOut,
    "WoW: Forever Fishing Overview & Leveling Guide Data (1-300)",
    "RegisterFishingGuide",
    fishingPayload
  );
  console.log(`Generated Fishing.lua: ${fishingPayload.levelingBrackets.length} brackets`);
}

main();
