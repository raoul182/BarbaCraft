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
assert(namespace.FormatComponentRecipeProgression(liveRecipe, 125, "Travail du cuir", 300):find("Gain possible", 1, true),
    "the recipe detail uses the native current color when it conflicts with static thresholds")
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
assert(namespace.ClassifyComponentRecipePotential({ learned = true, canSkillUp = true,
    relativeDifficulty = "gray" }, 181, 225) == "gray",
    "Forever's profession-level canSkillUp flag does not override a learned recipe's native gray difficulty")
assert(namespace.ClassifyComponentRecipePotential({ learned = true, canSkillUp = false,
    relativeDifficulty = "green" }, 225, 300) == "unknown",
    "a native non-skill-up flag contradicting colored difficulty stays indeterminate away from a known cap")

local heavySilkBandage = { recipeID = 7929, learned = true, canSkillUp = false,
    relativeDifficulty = "green", skillRequired = 180, orangeAt = 180, yellowAt = 195,
    greenAt = 210, grayAt = 240 }
local silkBandage = { recipeID = 7928, learned = true, canSkillUp = false,
    relativeDifficulty = "gray", skillRequired = 150, orangeAt = 150, yellowAt = 165,
    greenAt = 180, grayAt = 210 }
assert(namespace.ClassifyComponentRecipePotential(heavySilkBandage, 225, 225) == "capped",
    "a learned green bandage is blocked by the current First Aid rank ceiling, not gray")
assert(namespace.ClassifyComponentRecipePotential(silkBandage, 225, 225) == "gray",
    "the ordinary silk bandage remains genuinely gray when its own trivial threshold is passed")
assert(namespace.FormatComponentRecipeProgression(heavySilkBandage, 225, "Secourisme", 225):find(
    "Plafond de compétence atteint", 1, true), "the recipe detail names the rank ceiling")
assert(namespace.FormatComponentRecipeProgression(silkBandage, 225, "Secourisme", 225):find(
    "Aucun gain", 1, true), "the recipe detail keeps gray distinct from a reached profession ceiling")
local silkSummary = namespace.GetComponentProfessionProgressSummary({
    { recipe = silkBandage }, { recipe = heavySilkBandage },
}, 129, "Secourisme", 225, 225)
assert(silkSummary.tier == "capped" and silkSummary.text:find("rang supérieur", 1, true) and
    silkSummary.text:find("en secourisme", 1, true),
    "the component summary reports progression blocked until the next trained rank")
local silkSorted = namespace.SortComponentRecipeUses({
    { recipe = silkBandage }, { recipe = heavySilkBandage },
}, 225, 225)
assert(silkSorted[1].recipe.recipeID == 7929 and silkSorted[2].recipe.recipeID == 7928,
    "the green heavy silk bandage precedes the gray ordinary bandage at the profession cap")
local nextRankBandage = { recipeID = 7929, learned = true, canSkillUp = true,
    relativeDifficulty = "green", skillRequired = 180, orangeAt = 180, yellowAt = 195,
    greenAt = 210, grayAt = 240 }
assert(namespace.ClassifyComponentRecipePotential(nextRankBandage, 225, 300) == "green" and
    namespace.FormatComponentRecipeProgression(nextRankBandage, 225, "Secourisme", 300):find("rang actuel 225, seuil gris 240", 1, true),
    "the numeric range is shown again when the next rank raises the cap")
assert(not namespace.FormatComponentRecipeProgression(nextRankBandage, 225, "Secourisme", 300):find(
    "selon la difficulté actuelle du client", 1, true), "the technical API wording is removed")

version, build = "1.60.1", "71347"
namespace.InvalidateComponentUtilityIndex()
local stale = namespace.GetComponentUtilityInfo(500, { practicedProfessions = { [165] = true } }).recipes[1].recipe
assert(stale.orangeAt == nil and #namespace.GetComponentRecipeSkillDetails(stale) == 0,
    "catalogue ranges from another build are never presented as current")
assert(namespace.GetComponentUtilitySnapshot().stale == true,
    "a saved profession scan from another build is invalidated without touching unrelated data")

namespace.RecipeCatalog.professions[186] = { name = "Minage", recipes = {
    [2657] = { recipeID = 2657, outputItemID = 2840, professionID = 186,
        orangeAt = 1, yellowAt = 25, greenAt = 47, grayAt = 70,
        reagents = { { itemID = 2770, quantity = 1 } } },
} }
version, build = "1.60.1", "71542"
namespace.InvalidateComponentUtilityIndex()
local copperOre = namespace.GetComponentUtilityInfo(2770, { practicedProfessions = { [186] = true } })
assert(copperOre.recipes[1].recipe.recipeID == 2657 and copperOre.recipes[1].recipe.grayAt == nil,
    "Copper Bar remains identified while old-build progression thresholds are excluded on Forever build 71542")

print("TestComponentUtilityBuildProgression.lua: all assertions passed")
