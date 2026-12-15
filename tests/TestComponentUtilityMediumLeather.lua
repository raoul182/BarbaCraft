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
    "|cffff8040Orange 1–4|r  |cffffff00Jaune 5–7|r  |cff00ff00Vert 8–9|r  |cff808080Gris 10+|r",
    "skill thresholds render as separate color-coded ranges")
assert(namespace.FormatComponentRecipeRanges({ orangeAt = 140, yellowAt = 140, greenAt = 140, grayAt = 140 }) ==
    "|cff808080Gris 140+|r", "empty color ranges from equal thresholds are omitted")

local disjoint = namespace.MergeComponentOrangeRanges({
    { orangeAt = 10, yellowAt = 12 }, { orangeAt = 20, yellowAt = 22 },
})
assert(#disjoint == 2 and disjoint[1].last == 11 and disjoint[2].first == 20,
    "crafting gaps without a recipe remain visible as separate progression ranges")
print("TestComponentUtilityMediumLeather.lua: all assertions passed")
