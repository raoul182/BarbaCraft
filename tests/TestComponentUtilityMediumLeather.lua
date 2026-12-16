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

assert(namespace.FormatComponentRecipeRanges({ orangeAt = 1, yellowAt = 5, greenAt = 8, grayAt = 10 }) ==
    "|cffff80401–4|r  |cffffff005–7|r  |cff00ff008–9|r  |cff80808010+|r",
    "skill thresholds render as numeric, separate color-coded ranges without translated band labels")
assert(namespace.FormatComponentRecipeRanges({ orangeAt = 140, yellowAt = 140, greenAt = 140, grayAt = 140 }) ==
    "|cff808080140+|r", "empty color ranges from equal thresholds are omitted")

local recipe = { skillRequired = 180, orangeAt = 180, yellowAt = 195, greenAt = 215, grayAt = 240 }
local function progression(skill) return namespace.FormatComponentRecipeProgression(recipe, skill, "Travail du cuir") end
assert(progression(179) == "|cffff2020Requiert 180 en Travail du cuir|r")
assert(progression(180) == "|cffff8040Vous fera progresser à coup sûr de 180 à 195|r")
assert(progression(194) == "|cffff8040Vous fera progresser à coup sûr de 194 à 195|r")
assert(progression(195) == "|cffffff00Vous fera probablement progresser de 195 à 215|r")
assert(progression(214) == "|cffffff00Vous fera probablement progresser de 214 à 215|r")
assert(progression(215) == "|cff00ff00Peut vous faire progresser de 215 à 240|r")
assert(progression(239) == "|cff00ff00Peut vous faire progresser de 239 à 240|r")
assert(progression(240) == "|cff808080Ne vous fera plus progresser|r")
assert(progression(nil) == "180–239")
local skillDetails = namespace.GetComponentRecipeSkillDetails(recipe)
assert(#skillDetails == 4 and skillDetails[1] == "|cffff8040180–194 — Gain garanti|r" and
    skillDetails[4] == "|cff808080240+ — Aucun gain|r")
local partial = { orangeAt = 180, yellowAt = 195 }
assert(namespace.FormatComponentRecipeProgression(partial, nil, "Travail du cuir") == "" and
    namespace.FormatComponentRecipeProgression(partial, 195, "Travail du cuir") == "",
    "an unknown endpoint and color are omitted rather than inferred")

local disjoint = namespace.MergeComponentOrangeRanges({
    { orangeAt = 10, yellowAt = 12 }, { orangeAt = 20, yellowAt = 22 },
})
assert(#disjoint == 2 and disjoint[1].last == 11 and disjoint[2].first == 20,
    "crafting gaps without a recipe remain visible as separate progression ranges")
print("TestComponentUtilityMediumLeather.lua: all assertions passed")
