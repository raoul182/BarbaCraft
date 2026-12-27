GetBuildInfo = function() return "1.60.1", "71427" end
CreateFrame = function() return { RegisterEvent = function() end } end
BarbaCraftDB = {}
C_TradeSkillUI = { GetAllProfessionTradeSkillLines = function() return {} end }
local namespace = {}
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

local info = namespace.GetComponentUtilityInfo(2319)
local professions = {}
for _, profession in ipairs(info.professions) do professions[profession.id] = profession.name end
assert(professions[164] == "Blacksmithing" and professions[202] == "Engineering" and
    professions[165] == "Leatherworking" and professions[197] == "Tailoring" and professions[393] == "Skinning",
    "Medium Leather lists each profession with a verified consuming recipe, including Skinning")

local skinningRecipe, recipeCount = false, 0
for _, use in ipairs(info.recipes) do
    recipeCount = recipeCount + 1
    if use.recipe.professionID == 393 and use.recipe.recipeID == 1262985 and use.quantity == 3 then
        skinningRecipe = true
    end
end
assert(recipeCount == 89, "all 89 catalog recipes consuming Medium Leather remain indexed")
assert(skinningRecipe, "Skinning recipe 1262985 consumes three Medium Leather; gathering is not confused with recipe use")
local tanningRack
for _, use in ipairs(info.recipes) do
    if use.recipe.professionID == 165 and use.recipe.recipeID == 1263031 then
        tanningRack = use.recipe.outputItemID == 279941 and use.quantity == 5
    end
end
assert(tanningRack, "the Forever Tanning Rack is indexed as a direct Leatherworking recipe using five Medium Leather")

local liveRecipes = {}
local knownAtSkill181 = { [2165] = true, [2167] = true, [3768] = true, [3764] = true, [1263031] = true }
for _, staticRecipe in pairs(namespace.RecipeCatalog.professions[165].recipes) do
    liveRecipes[#liveRecipes + 1] = {
        recipeID = staticRecipe.recipeID,
        outputItemID = staticRecipe.outputItemID,
        name = staticRecipe.name,
        learned = knownAtSkill181[staticRecipe.recipeID] == true,
        canSkillUp = true,
        relativeDifficulty = "gray",
        grayAt = 150,
        reagents = staticRecipe.reagents,
    }
end
assert(namespace.StoreComponentUtilityProfession(165, "Leatherworking", 181, liveRecipes, true, 225),
    "a complete native scan can overlay exact-build learned state and difficulty")
local scanned = namespace.GetComponentUtilityInfo(2319, { practicedProfessions = { [165] = true } })
local grayRecipeIDs, leatherUses = {}, {}
for _, use in ipairs(scanned.recipes) do
    if use.recipe.professionID == 165 then
        leatherUses[#leatherUses + 1] = use
        if knownAtSkill181[use.recipe.recipeID] then
            assert(namespace.ClassifyComponentRecipePotential(use.recipe, 181, 225) == "gray",
                "a learned Medium Leather recipe uses its current native gray difficulty")
            grayRecipeIDs[use.recipe.recipeID] = true
        end
    end
end
assert(grayRecipeIDs[2165] and grayRecipeIDs[2167] and grayRecipeIDs[3768] and grayRecipeIDs[3764],
    "the four reported learned recipes classify as gray at Leatherworking 181/225")
local scannedSummary = namespace.GetComponentProfessionProgressSummary(leatherUses, 165, "Travail du cuir", 181, 225)
assert(scannedSummary.tier == "gray" and scannedSummary.text:find("en travail du cuir", 1, true),
    "a complete scan no longer leaves the Medium Leather summary indeterminate")

assert(namespace.FormatComponentRecipeRanges({ orangeAt = 1, yellowAt = 5, greenAt = 8, grayAt = 10 }) ==
    "|cffff80401–4|r  |cffffff005–7|r  |cff00ff008–9|r  |cff80808010+|r",
    "skill thresholds render as numeric, separate color-coded ranges without translated band labels")
assert(namespace.FormatComponentRecipeRanges({ orangeAt = 140, yellowAt = 140, greenAt = 140, grayAt = 140 }) ==
    "|cff808080140+|r", "empty color ranges from equal thresholds are omitted")

local recipe = { learned = true, skillRequired = 180, orangeAt = 180, yellowAt = 195, greenAt = 215, grayAt = 240 }
local function progression(skill) return namespace.FormatComponentRecipeProgression(recipe, skill, "Travail du cuir") end
assert(progression(179) == "|cffff2020Requiert 180 en Travail du cuir|r")
assert(progression(180) == "|cffff8040Gain garanti — rang actuel 180, seuil jaune 195|r")
assert(progression(194) == "|cffff8040Gain garanti — rang actuel 194, seuil jaune 195|r")
assert(progression(195) == "|cffffff00Gain probable — rang actuel 195, seuil vert 215|r")
assert(progression(214) == "|cffffff00Gain probable — rang actuel 214, seuil vert 215|r")
assert(progression(215) == "|cff00ff00Gain possible — rang actuel 215, seuil gris 240|r")
assert(progression(239) == "|cff00ff00Gain possible — rang actuel 239, seuil gris 240|r")
assert(progression(240) == "|cff808080Aucun gain|r")
assert(progression(nil) == "180–239")
local skillDetails = namespace.GetComponentRecipeSkillDetails(recipe)
assert(#skillDetails == 4 and skillDetails[1] == "|cffff8040180–194 — Gain garanti|r" and
    skillDetails[4] == "|cff808080240+ — Aucun gain|r")
local partial = { learned = true, orangeAt = 180, yellowAt = 195 }
assert(namespace.FormatComponentRecipeProgression(partial, nil, "Travail du cuir") == "" and
    namespace.FormatComponentRecipeProgression(partial, 195, "Travail du cuir") == "|cffaaaaaaProgression indéterminée|r",
    "an unknown endpoint does not become an inferred progression band")

local disjoint = namespace.MergeComponentOrangeRanges({
    { orangeAt = 10, yellowAt = 12 }, { orangeAt = 20, yellowAt = 22 },
})
assert(#disjoint == 2 and disjoint[1].last == 11 and disjoint[2].first == 20,
    "crafting gaps without a recipe remain visible as separate progression ranges")
print("TestComponentUtilityMediumLeather.lua: all assertions passed")
