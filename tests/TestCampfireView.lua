local namespace = {}
assert(loadfile("CampfireView.lua"))("BarbaCraft", namespace)
assert(namespace.IsCampfireRecipeLearnedState({ learned = true }) == "learned")
assert(namespace.IsCampfireRecipeLearnedState({ learned = false }) == "unlearned")
assert(namespace.IsCampfireRecipeLearnedState({}) == "unknown")
assert(namespace.IsCampfireRecipeLearnedState(nil) == "unknown")
assert(namespace.ResolveCampfireSourceText(100, { learned = false }, function(id) return "Vendeur vérifié " .. id end) == "Vendeur vérifié 100",
    "unlearned recipe acquisition details can come from the client source-text API")
assert(namespace.ResolveCampfireSourceText(100, { learned = false }, function() return nil end) == "Provenance inconnue",
    "missing client provenance is explicitly unknown")
assert(namespace.ResolveCampfireSourceText(100, { learned = nil }, function() return "source" end) == nil,
    "unknown learning state does not infer a source for an unlearned recipe")

local known = { [165] = true, [197] = true, [185] = true }
local infos = {
    [1263031] = { learned = false }, [1263079] = { learned = true },
    [1263032] = { learned = true }, [1263080] = { learned = false },
    [1263067] = { learned = true }, [1229737] = { learned = true },
    [1263078] = { learned = false }, -- Alchemy is not practiced; must not appear.
}
local entries = namespace.BuildCampfireEntries(known, infos)
assert(#entries == 6, "only camp equipment belonging to current practiced professions appears")
assert(entries[1].professionID == 165 and entries[1].recipeID == 1263079 and entries[1].learnedState == "learned")
assert(entries[2].professionID == 165 and entries[2].recipeID == 1263031 and entries[2].learnedState == "unlearned",
    "the explicit leatherworking upgrade order is retained irrespective of learning state")
assert(entries[3].professionID == 185 and entries[3].recipeID == 1229737 and entries[4].recipeID == 1263067,
    "independent cooking equipment is listed deterministically without claiming an upgrade chain")
assert(entries[5].professionID == 197 and entries[5].recipeID == 1263032 and entries[6].recipeID == 1263080,
    "unverified tailoring order is deterministic without claiming a false upgrade relationship")
local unknown = namespace.BuildCampfireEntries({ [165] = true }, { [1263031] = { name = "Râtelier" } })
assert(#unknown == 1 and unknown[1].learnedState == "unknown",
    "missing learned state remains indeterminate instead of being called unlearned")
assert(#namespace.BuildCampfireEntries(known, infos, true, false) == 4,
    "learned-only camp filter hides confirmed unlearned plans")
assert(#namespace.BuildCampfireEntries(known, infos, false, true) == 2,
    "unlearned-only camp filter shows only confirmed unlearned plans")
assert(#namespace.BuildCampfireEntries(known, { [1263031] = { name = "Râtelier" } }, true, false) == 0,
    "indeterminate learning state is not silently treated as a learned plan")
local notPracticed = namespace.BuildCampfireEntries({}, { [1263031] = { learned = false } })
assert(#notPracticed == 0, "an unlearned trade is not represented as a practiced profession")

print("TestCampfireView.lua: all assertions passed")
