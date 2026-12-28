GetBuildInfo = function() return "1.60.1", "71427" end
CreateFrame = function() return { events = {}, RegisterEvent = function(self, event) self.events[event] = true end } end
BarbaCraftDB = {}
C_TradeSkillUI = {
    GetAllProfessionTradeSkillLines = function() return { 171, 164, 185 } end,
    GetProfessionSkillLineID = function(professionEnum) if professionEnum == 2 then return 165 end end,
}
local namespace = {}
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

local status = namespace.GetComponentUtilityCatalogStatus()
assert(status.sourceBuild == "1.60.1.71346" and status.sourceVersion == "LibProfessionDB 1.10.2")
assert(status.professionCount == 12 and status.recipeCount == 2242)
assert(status.reagentLinks == 7358 and status.distinctReagents == 537)
assert(status.requiredSkillKnown == 2189 and status.difficultyComplete == 2242)
assert(status.orangeKnown == 2242 and status.yellowKnown == 2242 and status.greenKnown == 2242 and status.grayKnown == 2242)
assert(status.complete == false, "an older static data build cannot prove current build completeness")
local tanningRack = namespace.RecipeCatalog.professions[165].recipes[1263031]
assert(tanningRack and tanningRack.outputItemID == 279941 and tanningRack.professionID == 165,
    "camp equipment remains in its native leatherworking recipe catalog after the custom Campfire page is removed")

local info = namespace.GetComponentUtilityInfo(765)
assert(info and #info.recipes > 0, "global recipe records are indexed by reagent")
local foundAlchemy = false
for _, profession in ipairs(info.professions) do if profession.id == 171 then foundAlchemy = true end end
assert(foundAlchemy, "a character who has not scanned Alchemy still sees the global use")
assert(info.canRecommendAuction == false, "partial coverage keeps the auction indicator disabled")

local hasUnknownSkill, hasUnknownOutput = false, false
local usesByReagent = {}
local recipeIdentities, recipeRows, reagentAssociations = {}, 0, {}
for _, profession in pairs(namespace.RecipeCatalog.professions) do
    for _, recipe in pairs(profession.recipes) do
        recipeRows = recipeRows + 1
        local identity = tostring(profession.id) .. ":" .. tostring(recipe.recipeID)
        assert(not recipeIdentities[identity], "static catalogue has no repeated recipe identity")
        recipeIdentities[identity] = true
        if recipe.skillRequired == nil then hasUnknownSkill = true end
        if recipe.outputItemID == nil and recipe.outputStatus == "unknown" then hasUnknownOutput = true end
        for _, reagent in ipairs(recipe.reagents) do
            local association = tostring(profession.id) .. ":" .. tostring(recipe.recipeID) .. ":" .. tostring(reagent.itemID) .. ":" .. tostring(reagent.group or 1)
            assert(not reagentAssociations[association], "static catalogue has no duplicate component-to-recipe association")
            reagentAssociations[association] = true
            local uses = usesByReagent[reagent.itemID] or {}
            uses[#uses + 1] = { professionID = recipe.professionID, recipeID = recipe.recipeID }
            usesByReagent[reagent.itemID] = uses
        end
    end
end
assert(recipeRows == 2242 and (function() local n = 0; for _ in pairs(usesByReagent) do n = n + 1 end; return n end)() == 537,
    "the complete static audit covers 2,242 recipes and all 537 distinct components")
assert(hasUnknownSkill and hasUnknownOutput, "unknown skill and output fields remain explicit unknowns")
local manyUses, multipleProfessions = 0, false
for reagentID, uses in pairs(usesByReagent) do
    if #uses > manyUses then manyUses = #uses end
    local professions = {}
    for _, use in ipairs(uses) do professions[use.professionID] = true end
    local professionCount = 0
    for _ in pairs(professions) do professionCount = professionCount + 1 end
    if professionCount > 1 then multipleProfessions = true end
end
assert(manyUses >= 20, "high-use components keep all catalog recipe rows")
assert(multipleProfessions, "components shared across professions remain visible for every profession")

local function leatherworkingSnapshot(learned)
    return {
        professionID = 165,
        name = "Travail du cuir",
        skill = 174,
        complete = true,
        recipes = { {
            recipeID = 9070, outputItemID = 7283, name = "Gants en cuir de dragonnet rouge",
            learned = learned, canSkillUp = true,
            reagents = { { itemID = 7286, quantity = 12 } },
        } },
    }
end

local duplicateNameSnapshot = leatherworkingSnapshot(true)
duplicateNameSnapshot.recipes = {
    { recipeID = 9071, outputItemID = 7284, name = "Gants identiques", learned = true,
        reagents = { { itemID = 7286, quantity = 6 } } },
    { recipeID = 9072, outputItemID = 7285, name = "Gants identiques", learned = true,
        reagents = { { itemID = 7286, quantity = 6 } } },
}
assert(namespace.StoreComponentUtilityProfession(165, "Travail du cuir", 174, duplicateNameSnapshot.recipes, true),
    "two different recipe IDs with the same localized name remain valid distinct records")
namespace.InvalidateComponentUtilityIndex()
local sameNameInfo = namespace.GetComponentUtilityInfo(7286)
local distinctSameName = {}
for _, use in ipairs(sameNameInfo.recipes) do
    if use.recipe.name == "Gants identiques" then distinctSameName[use.recipe.recipeID] = true end
end
assert(distinctSameName[9071] and distinctSameName[9072],
    "recipe merging keys on stable profession and recipe IDs rather than localized names")

BarbaCraftDB.componentUtility = {
    schemaVersion = 1,
    build = "71427",
    professions = { [2] = leatherworkingSnapshot(true) },
}
namespace.InvalidateComponentUtilityIndex()
local legacyAliasInfo = namespace.GetComponentUtilityInfo(7286)
local countRecipe9070 = 0
for _, use in ipairs(legacyAliasInfo.recipes) do if use.recipe.recipeID == 9070 then countRecipe9070 = countRecipe9070 + 1 end end
assert(countRecipe9070 == 1 and #legacyAliasInfo.professions == 1 and legacyAliasInfo.professions[1].id == 165,
    "a verified Forever profession enum alias merges into the catalog's stable skill-line ID without duplicate uses")
assert(namespace.GetComponentUtilityScanStatus().professions == 1,
    "legacy alias and stable skill line count as one scanned profession")

local canonicalSnapshot = leatherworkingSnapshot(true)
canonicalSnapshot.professionID = 165
local staleEnumSnapshot = leatherworkingSnapshot(false)
staleEnumSnapshot.professionID = 2
staleEnumSnapshot.recipes[1].learned = false
staleEnumSnapshot.recipes[1].name = "Ancienne copie"
BarbaCraftDB.componentUtility.professions = { [165] = canonicalSnapshot, [2] = staleEnumSnapshot }
namespace.InvalidateComponentUtilityIndex()
local preferredInfo = namespace.GetComponentUtilityInfo(7286)
countRecipe9070 = 0
local canonicalLearned = false
for _, use in ipairs(preferredInfo.recipes) do
    if use.recipe.recipeID == 9070 then
        countRecipe9070 = countRecipe9070 + 1
        canonicalLearned = use.recipe.learned == true and use.recipe.name == "Gants en cuir de dragonnet rouge"
    end
end
assert(countRecipe9070 == 1 and canonicalLearned,
    "a complete stable skill-line scan takes priority over a stale enum-keyed snapshot")

local liveRecipe = {
    recipeID = 2329, outputItemID = 2454, name = "Potion de soins mineure",
    learned = true, canSkillUp = true, reagents = { { itemID = 765, quantity = 1 } },
}
assert(namespace.StoreComponentUtilityProfession(171, "Alchimie", 15, { liveRecipe }, true))
namespace.InvalidateComponentUtilityIndex()
local exactBuildInfo = namespace.GetComponentUtilityInfo(765)
local foundExactBuildRecipe = false
for _, use in ipairs(exactBuildInfo.recipes) do
    if use.recipe.recipeID == 2329 then
        foundExactBuildRecipe = true
        assert(use.recipe.learned == true and use.recipe.orangeAt == nil and use.recipe.yellowAt == nil,
            "a live Forever scan that omits thresholds clears stale values from the older static catalogue")
        assert(#namespace.GetComponentRecipeSkillDetails(use.recipe) == 0,
            "the Alt-click detail does not expose thresholds from a different client build")
    end
end
assert(foundExactBuildRecipe, "the exact-build recipe overlay is present")
liveRecipe.orangeAt, liveRecipe.yellowAt, liveRecipe.greenAt, liveRecipe.grayAt = 1, 2, 3, 4
assert(namespace.StoreComponentUtilityProfession(171, "Alchimie", 15, { liveRecipe }, true))
namespace.InvalidateComponentUtilityIndex()
local refreshedInfo = namespace.GetComponentUtilityInfo(765)
for _, use in ipairs(refreshedInfo.recipes) do
    if use.recipe.recipeID == 2329 then
        assert(#namespace.GetComponentRecipeSkillDetails(use.recipe) == 4,
            "exact-build thresholds remain available in the detailed hover")
    end
end
print("TestRecipeCatalog.lua: all assertions passed")
