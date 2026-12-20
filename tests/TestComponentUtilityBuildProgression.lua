local version, build = "1.60.1", "71346"
GetBuildInfo = function() return version, build end
BarbaCraftDB = {}
local namespace = {
    RecipeCatalog = {
        sourceBuild = "1.60.1.71346",
        professions = { [165] = { name = "Travail du cuir", recipes = {
            [1001] = { recipeID = 1001, outputItemID = 2318, professionID = 165,
                skillRequired = 100, skillRequiredSource = "Forever DBC",
                orangeAt = 100, yellowAt = 120, greenAt = 140, grayAt = 160,
                reagents = { { itemID = 500, quantity = 1 } } },
            [1002] = { recipeID = 1002, outputItemID = 2319, professionID = 165,
                skillRequired = 100, skillRequiredSource = "Classic fallback",
                orangeAt = 100, yellowAt = 120, greenAt = 140, grayAt = 160,
                reagents = { { itemID = 501, quantity = 1 } } },
        } } },
    },
}
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

assert(namespace.GetComponentUtilitySnapshot().build == "1.60.1.71346",
    "the current client build key includes both GetBuildInfo version and build number")
assert(namespace.StoreComponentUtilityProfession(165, "Travail du cuir", 125, {
    { recipeID = 1001, outputItemID = 2318, learned = true, canSkillUp = true,
        relativeDifficulty = "green", reagents = { { itemID = 500, quantity = 1 } } },
    { recipeID = 1002, outputItemID = 2319, learned = true, canSkillUp = true,
        reagents = { { itemID = 501, quantity = 1 } } },
}, true, 300), "a full live scan is stored")

local info = namespace.GetComponentUtilityInfo(500, { practicedProfessions = { [165] = true } })
local liveRecipe = info.recipes[1].recipe
assert(liveRecipe.orangeAt == 100 and liveRecipe.grayAt == 160 and liveRecipe.relativeDifficulty == "green",
    "missing live thresholds preserve verified exact-build ranges while current API difficulty takes precedence")
assert(namespace.ClassifyComponentRecipePotential(liveRecipe, 125, 300) == "green",
    "native current difficulty restores the current color even when exact historical ranges are also available")
assert(namespace.FormatComponentRecipeProgression(liveRecipe, 125, "Travail du cuir", 300):find("Peut vous faire progresser", 1, true),
    "the practiced-profession summary uses the native current color")
assert(#namespace.GetComponentRecipeSkillDetails(liveRecipe) == 4,
    "reliable same-build numeric ranges remain available in the recipe tooltip")

local fallback = namespace.GetComponentUtilityInfo(501, { practicedProfessions = { [165] = true } }).recipes[1].recipe
assert(fallback.orangeAt == nil and namespace.ClassifyComponentRecipePotential(fallback, 125, 300) == "unknown",
    "Classic fallback ranges are not promoted to confirmed Forever progression data")
assert(namespace.ClassifyComponentRecipePotential({ learned = true, relativeDifficulty = "yellow" }, 125, 300) == "yellow",
    "native current difficulty remains useful when full historical ranges are unavailable")
assert(namespace.ClassifyComponentRecipePotential({ learned = nil, orangeAt = 100, yellowAt = 120,
    greenAt = 140, grayAt = 160 }, 125, 300) == "unknown",
    "unknown learned state remains distinct from an explicitly unlearned recipe")

version, build = "1.60.1", "71347"
namespace.InvalidateComponentUtilityIndex()
local stale = namespace.GetComponentUtilityInfo(500, { practicedProfessions = { [165] = true } }).recipes[1].recipe
assert(stale.orangeAt == nil and #namespace.GetComponentRecipeSkillDetails(stale) == 0,
    "catalogue ranges from another build are never presented as current")
assert(namespace.GetComponentUtilitySnapshot().stale == true,
    "a saved profession scan from another build is invalidated without touching unrelated data")

print("TestComponentUtilityBuildProgression.lua: all assertions passed")
