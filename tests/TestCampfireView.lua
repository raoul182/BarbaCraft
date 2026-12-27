local namespace = {}
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("CampfireView.lua"))("BarbaCraft", namespace)
assert(namespace.IsCampfireRecipeLearnedState({ learned = true }) == "learned")
assert(namespace.IsCampfireRecipeLearnedState({ learned = false }) == "unlearned")
assert(namespace.IsCampfireRecipeLearnedState({ isLearned = true }) == "learned",
    "Forever recipe rows that expose isLearned are recognized without calling them unknown")
assert(namespace.IsCampfireRecipeLearnedState({}) == "unknown")
assert(namespace.IsCampfireRecipeLearnedState(nil) == "unknown")
assert(namespace.ResolveCampfireSourceText(100, { learned = false }, function(id) return "Vendeur vérifié " .. id end) == "Vendeur vérifié 100",
    "unlearned recipe acquisition details can come from the client source-text API")
assert(namespace.ResolveCampfireSourceText(100, { learned = false }, function() return nil end) == "Provenance inconnue",
    "missing client provenance is explicitly unknown")
assert(namespace.ResolveCampfireSourceText(100, { learned = nil }, function() return "source" end) == nil,
    "unknown learning state does not infer a source for an unlearned recipe")
local requestedItemID
assert(namespace.ResolveCampfireItemName(100, "Nom de secours", function() return nil end,
    function(itemID) requestedItemID = itemID end) == "Nom de secours" and requestedItemID == 100,
    "an unavailable localized name requests native item data and keeps a safe visible fallback")
assert(namespace.ResolveCampfireItemName(100, "Nom de secours", function() return "Nom français" end) == "Nom français",
    "loaded native item data replaces the fallback with the localized item name")

local known = { [165] = true, [197] = true, [185] = true }
local infos = {
    [1263031] = { learned = false }, [1263079] = { learned = true }, [1229432] = { learned = nil },
    [1263032] = { learned = true }, [1263080] = { learned = false },
    [1263067] = { learned = true }, [1229737] = { learned = true },
    [1263078] = { learned = false }, -- Alchemy is not practiced; must not appear.
}
local entries = namespace.BuildCampfireEntries(known, infos)
assert(#entries == 11, "all listed camp equipment for the three practiced professions appears")
assert(entries[1].professionID == 165 and entries[1].recipeID == 1263079 and entries[1].learnedState == "learned")
assert(entries[1].rank == 3 and entries[2].professionID == 165 and entries[2].recipeID == 1263031 and
    entries[2].learnedState == "unlearned" and entries[2].rank == 2 and entries[3].recipeID == 1229432 and entries[3].rank == 1,
    "confirmed leatherworking improvements are ordered high-to-low independent of learning state")
assert(entries[4].professionID == 185 and entries[4].recipeID == 1291341 and entries[5].recipeID == 1283400 and
    entries[6].recipeID == 1229737 and entries[7].recipeID == 1262978 and entries[8].recipeID == 1263067,
    "cooking kits sort high-to-low by confirmed rank and independent Cookie's Feast and Iron Oven remain stable")
assert(entries[9].professionID == 197 and entries[9].recipeID == 1263080 and
    entries[10].recipeID == 1263032 and entries[11].recipeID == 1263425,
    "tailoring equipment sorts by confirmed rank without tying it to recipe IDs")
assert(entries[1].itemID == 279945 and entries[3].itemID == 279978 and entries[5].itemID == 279961,
    "verified product ItemIDs are recovered from the numeric Forever recipe catalog")
local unknown = namespace.BuildCampfireEntries({ [165] = true }, { [1263031] = { name = "Râtelier" } })
local unknownRack
for _, entry in ipairs(unknown) do if entry.recipeID == 1263031 then unknownRack = entry end end
assert(unknownRack and unknownRack.learnedState == "unknown",
    "missing learned state remains indeterminate instead of being called unlearned")
assert(#namespace.BuildCampfireEntries(known, infos, true, false) == 4,
    "learned-only camp filter hides confirmed unlearned plans")
assert(#namespace.BuildCampfireEntries(known, infos, false, true) == 2,
    "unlearned-only camp filter shows only confirmed unlearned plans")
assert(#namespace.BuildCampfireEntries(known, { [1263031] = { name = "Râtelier" } }, true, false) == 0,
    "indeterminate learning state is not silently treated as a learned plan")
local notPracticed = namespace.BuildCampfireEntries({}, { [1263031] = { learned = false } })
assert(#notPracticed == 0, "an unlearned trade is not represented as a practiced profession")
local coverage, total = namespace.GetCampfireCatalogCoverage()
assert(total == 38, "the structured catalog covers all 12 professions plus the two independent cooking camp items")
for _, professionID in ipairs({ 171, 164, 333, 202, 182, 165, 186, 197, 185, 129, 356, 393 }) do
    assert(coverage[professionID].count >= 3 and coverage[professionID].ranked >= 3,
        "every profession has all three catalogued camping ranks")
end

print("TestCampfireView.lua: all assertions passed")
