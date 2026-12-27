import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const root = process.argv[2] ?? "dist/dev10-audit";
const read = name => readFileSync(join(root, name), "utf8");
const dataset = read("eg-71427-enUS.json");
const digest = createHash("sha256").update(dataset).digest("hex");
if (digest !== "11dad5bbdbf3dd4ee4ee6a9730de1f3cf4af38e72a24e3c781730f1d86f7572e") {
  throw new Error("Snapshot digest differs from the audited input");
}
const { meta, quests } = JSON.parse(dataset);
if (meta.clientBuild !== "1.60.1.71427" || meta.product !== "wowf" || meta.dataset !== "quests") {
  throw new Error("Wrong client build or product");
}
const legacy = readFileSync("docs/research/alpha12-eglink-item-objectives.jsonl", "utf8")
  .trim().split(/\r?\n/).map(line => JSON.parse(line));

// Read foreign Lua as text, without executing it or importing its prose.
function fields(table) {
  const result = [];
  let depth = 0, quote = "", escape = false, start = 1;
  for (let i = 1; i < table.length - 1; i++) {
    const c = table[i];
    if (quote) {
      if (escape) escape = false;
      else if (c === "\\") escape = true;
      else if (c === quote) quote = "";
    } else if (c === '"' || c === "'") quote = c;
    else if (c === "{") depth++;
    else if (c === "}") depth--;
    else if (c === "," && depth === 0) {
      result.push(table.slice(start, i).trim());
      start = i + 1;
    }
  }
  result.push(table.slice(start, -1).trim());
  return result;
}
const qdb = new Map();
for (const match of read("foreverQuestDB.lua").matchAll(/^\[(\d+)\] = (\{.*\}),\r?$/gm)) {
  const quest = fields(match[2]);
  const objectives = quest[9]?.startsWith("{") ? fields(quest[9]) : [];
  qdb.set(Number(match[1]), { level: Number(quest[4]), items: itemIDs(objectives[2]) });
}
function itemIDs(table = "") {
  return new Set([...table.matchAll(/\{\s*(\d+)(?:\s*[,}])/g)].map(m => Number(m[1])));
}
const traces = new Map();
for (const m of read("foreverQuestTraces.lua").matchAll(/^ {8}\[(\d+)\] = \{\r?\n([\s\S]*?)^ {8}\},/gm)) {
  const applied = m[2].match(/\[questKeys\.objectives\] = (\{.*\}),/);
  traces.set(Number(m[1]), {
    items: applied ? itemIDs(fields(applied[1])[2]) : null,
    level: Number(m[2].match(/\[questKeys\.questLevel\] = (\d+)/)?.[1]),
  });
}
function isWrit(id) { return id >= 264011 && id <= 264160; }
function isCrate(id) {
  return id === 248549 || (id >= 248682 && id <= 248699) ||
    (id >= 248702 && id <= 248713) || (id >= 248765 && id <= 248779);
}
function objective(o) {
  return o.type === "item" && o.typeId === 1 && Number.isSafeInteger(o.objectId) &&
    o.objectId > 0 && Number.isSafeInteger(o.amount) && o.amount > 0;
}
function kind(id, q) {
  if (q.questType === 1 || /^(?:\s*\[?(?:DND|PH|NYI|DEBUG|TEST|DEPRECATED)\b|\s*<PH>)/i.test(q.title ?? "")) return "test_or_placeholder";
  const ids = [q.startItemId, ...(q.objectives ?? []).filter(objective).map(o => o.objectId)];
  if (ids.some(isWrit) || /^Craftsman.s Writ:/i.test(q.title ?? "")) return "commission";
  if (ids.some(isCrate) || [100360, 100361, 100362, 100363].includes(id)) return "crate";
  return "ordinary";
}
function sorted(list) { return list.sort((a, b) => a.itemID - b.itemID || a.questID - b.questID); }
const direct = new Map(), merchant = new Map(), decisions = [], quarantine = [];
const diagnostics = { duplicateItemObjectiveRows: 0, invalidItemObjectiveRows: 0,
  objectivesAlsoStartingQuest: 0, objectivesAlsoRewards: 0, ordinaryQuestWithoutLevel: 0 };
const key = (item, quest) => `${item}/${quest}`;
for (const [id, q] of Object.entries(quests)) {
  const questID = Number(id);
  const category = kind(questID, q);
  const unique = new Map();
  for (const o of q.objectives ?? []) {
    if (!objective(o)) {
      if (o.type === "item" || o.typeId === 1) diagnostics.invalidItemObjectiveRows++;
      continue;
    }
    const amounts = unique.get(o.objectId) ?? new Set();
    if (amounts.has(o.amount)) diagnostics.duplicateItemObjectiveRows++;
    amounts.add(o.amount);
    unique.set(o.objectId, amounts);
  }
  for (const [itemID, amounts] of unique) {
    const amount = amounts.values().next().value;
    if (category === "ordinary" && amounts.size === 1) {
      if (q.startItemId === itemID) diagnostics.objectivesAlsoStartingQuest++;
      if ([...(q.rewards?.items ?? []), ...(q.rewards?.choices ?? [])].some(o => o.itemId === itemID)) diagnostics.objectivesAlsoRewards++;
      if (!(q.level > 0)) diagnostics.ordinaryQuestWithoutLevel++;
      direct.set(key(itemID, questID), { itemID, questID, amount, level: q.level, proof: "build_71427" });
    } else if (category === "commission" && !isWrit(itemID) && !isCrate(itemID) && amounts.size === 1) {
      const writs = [...new Set([q.startItemId, ...unique.keys()].filter(isWrit))];
      if (writs.length === 1) {
        const commissionItemID = writs[0];
        merchant.set(key(itemID, commissionItemID), { itemID, questID, amount, commissionItemID, proof: "build_71427" });
      }
    } else if (category === "test_or_placeholder" || (category === "ordinary" && amounts.size > 1)) {
      quarantine.push({ itemID, questID, reason: category === "ordinary" ? "conflicting_quantities" : category });
    }
  }
}
const seen = new Set();
for (const row of legacy) {
  const { itemID, questID, amount, kind: previousKind } = row;
  const pair = key(itemID, questID);
  const quest = quests[questID];
  const current = direct.get(pair);
  const trace = traces.get(questID), base = qdb.get(questID);
  let decision;
  if (seen.has(pair)) decision = "duplicate_legacy";
  else if (previousKind !== "classic_quest") decision = "merchant_separate";
  else if (current) decision = current.amount === amount ? "verified_current" : "corrected_quantity";
  else if (quest && kind(questID, quest) !== "ordinary") decision = "invalid_ordinary_category";
  else if (quest && (quest.objectives ?? []).some(o => objective(o) && o.objectId === itemID)) decision = "quarantined_conflict";
  else if (quest?.startItemId === itemID) decision = "quarantined_start_only";
  else if ([...(quest?.rewards?.items ?? []), ...(quest?.rewards?.choices ?? [])].some(o => o.itemId === itemID)) {
    decision = "quarantined_reward_only";
  } else if (!quest && /^1\.60\.1\./.test(row.sourceBuild) && trace &&
      (trace.items ?? base?.items)?.has(itemID)) {
    decision = "verified_corroborated_forever";
    direct.set(pair, { itemID, questID, amount, level: trace.level || base?.level, proof: "eg_71346_and_questie_forever" });
  } else decision = !quest ? "quarantined_missing_quest" : "quarantined_missing_objective";
  seen.add(pair);
    decisions.push({ itemID, questID, amount, previousKind, decision, ...(quest ? { currentCategory: kind(questID, quest) } : {}) });
}
// Questie’s observed Forever record corroborates the inherited Darkmoon
// objective. The amount is independently documented in the item/quest audit.
if (!direct.has("4363/7894") && !quests[7894] && traces.has(7894) && qdb.get(7894)?.items.has(4363)) {
  direct.set("4363/7894", { itemID: 4363, questID: 7894, amount: 5, level: 60, proof: "questie_forever_and_manual" });
}
const french = new Map([[92911, "La récolte des moissonneurs"], [7894, "Modulateurs de cuivre"], [565, "La cape en fourrure de yéti de Bartolo"]]);
const luaString = value => JSON.stringify(value);
function groupByItem(values, format) {
  const groups = new Map();
  for (const row of sorted([...values])) {
    if (!groups.has(row.itemID)) groups.set(row.itemID, []);
    groups.get(row.itemID).push(format(row));
  }
  return [...groups].map(([id, entries]) => `        [${id}] = { ${entries.join(", ")} },`).join("\n");
}
const lua = `local _, NS = ...
-- Data from Efficient Games, licensed CC BY 4.0. Numeric objective cross-check
-- with QuestieDB Forever and manually checked French names. See dev.10 audit.
NS.VerifiedRecipeDemands = {
    build = "1.60.1.71427",
    questsByItem = {
${groupByItem(direct.values(), r => `{ questID = ${r.questID}, amount = ${r.amount}${r.level > 0 ? `, level = ${r.level}` : ""}, proof = ${luaString(r.proof)} }`)}
    },
    commissionsByProduct = {
${groupByItem(merchant.values(), r => `{ commissionItemID = ${r.commissionItemID}, questID = ${r.questID}, quantity = ${r.amount}, confidence = "direct" }`)}
    },
    frenchTitles = { ${[...french].map(([id, name]) => `[${id}] = ${luaString(name)}`).join(", ")} },
}
`;
writeFileSync("VerifiedRecipeDemands.lua", lua);
const tally = {};
for (const r of decisions.filter(row => row.previousKind === "classic_quest")) {
  tally[r.decision] = (tally[r.decision] ?? 0) + 1;
}
const report = { build: meta.clientBuild, snapshotSha256: digest, quests: Object.keys(quests).length, diagnostics,
  legacyOrdinary: legacy.filter(row => row.kind === "classic_quest").length, tally,
  currentVerified: [...direct.values()].filter(r => r.proof === "build_71427").length,
  verifiedRelations: direct.size, commissionRelations: merchant.size, decisions: sorted(decisions), quarantine: sorted(quarantine) };
writeFileSync("docs/research/DEV10_QUEST_AUDIT.json", JSON.stringify(report, null, 2) + "\n");
console.log(JSON.stringify({ ...report, decisions: undefined, quarantine: quarantine.length }, null, 2));
