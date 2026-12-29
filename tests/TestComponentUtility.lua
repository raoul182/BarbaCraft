GetBuildInfo = function() return "1.60.1", "71346" end
local namespace = {
    VerifiedRecipeDemands = {
        questsByItem = { [999] = { { questID = 25, amount = 1, proof = "build_71427" } } },
        commissionsByProduct = { [9000] = { { commissionItemID = 264011, questID = 94004, quantity = 1, confidence = "direct" } } },
    },
    MerchantReputationData = { recordsByItemID = {} },
}
C_TradeSkillUI = { GetAllProfessionTradeSkillLines = function() return { 101, 202 } end }
BarbaCraftDB = {}
assert(loadfile("DirectRecipeDemands.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

GetProfessions = function() return 1, nil, 3 end
GetProfessionInfo = function(index)
    return "Métier", nil, 1, 150, 0, 0, index == 1 and 165 or 185
end
local practiced, complete = namespace.GetPracticedComponentUtilityProfessions()
assert(complete and practiced[165] and practiced[185] and not practiced[164])
GetProfessionInfo = function(index)
    if index == 1 then return "Travail du cuir", nil, 1, 150, 0, 0, 165 end
end
practiced, complete = namespace.GetPracticedComponentUtilityProfessions()
assert(practiced[165] and complete == false, "an unreadable profession leaves absence unknown")
GetProfessions = function() error("unavailable") end
assert(namespace.GetPracticedComponentUtilityProfessions() == nil)
GetProfessions, GetProfessionInfo = nil, nil

assert(namespace.StoreComponentUtilityProfession(101, "Cuisine", 150, {
    { recipeID = 1, outputItemID = 500, name = "Plat de progression", learned = true, canSkillUp = true,
        relativeDifficulty = "orange", orangeAt = 120, yellowAt = 160, greenAt = 180, grayAt = 200,
        reagents = { { itemID = 100, quantity = 2 } } },
}, true), "complete practiced-profession scan is stored")
assert(namespace.StoreComponentUtilityProfession(202, "Travail du cuir", 300, {
    { recipeID = 2, outputItemID = 100, name = "Composant intermédiaire", learned = true, canSkillUp = false,
        relativeDifficulty = "gray", reagents = { { itemID = 12203, quantity = 3 } } },
    { recipeID = 3, outputItemID = 600, name = "Recette non apprise", learned = false, canSkillUp = false,
        reagents = { { itemID = 700, quantity = 1 } } },
}, true), "second complete scan is stored")

local wolfMeat = namespace.GetComponentUtilityInfo(12203, { practicedProfessions = { [101] = true } })
assert(wolfMeat.state == "useful" and wolfMeat.usefulForProgression,
    "an intermediate ingredient is useful when it feeds a component needed by an orange recipe")
assert(wolfMeat.professions[1].name == "Travail du cuir", "non-practiced professions remain informative")

local otherProfession = namespace.GetComponentUtilityInfo(12203)
assert(otherProfession.state == "indeterminate" and not otherProfession.usefulForProgression,
    "a recipe in a non-practiced profession does not automatically become the character's progression need")
assert(not otherProfession.canRecommendAuction, "an incomplete personal analysis never recommends auctioning")

local knownQuest = namespace.GetComponentUtilityInfo(999)
assert(knownQuest.state == "useful" and knownQuest.demands.quest, "a positive quest relationship is retained")
local knownCommission = namespace.GetComponentUtilityInfo(9000)
assert(knownCommission.state == "useful" and knownCommission.demands.commission, "a positive commission product is retained")

local completeNegativeContext = {
    practicedProfessions = {}, questCoverageComplete = true, commissionCoverageComplete = true,
    crateCoverageComplete = true, transmogCoverageComplete = true, indirectCoverageComplete = true,
    auctionSellable = true, questNeed = false, commissionNeed = false, crateNeed = false,
    uncollectedAppearance = false,
}
local noKnownUses = namespace.GetComponentUtilityInfo(8000, completeNegativeContext)
assert(noKnownUses.state == "no_remaining_use_identified" and noKnownUses.canRecommendAuction,
    "only a complete negative analysis can enable a sale recommendation")
local incomplete = namespace.GetComponentUtilityInfo(8001, {
    practicedProfessions = {}, questCoverageComplete = true, commissionCoverageComplete = true,
    crateCoverageComplete = true, transmogCoverageComplete = false, indirectCoverageComplete = true,
    auctionSellable = true, questNeed = false, commissionNeed = false, crateNeed = false,
    uncollectedAppearance = false,
})
assert(incomplete.state == "indeterminate" and not incomplete.canRecommendAuction,
    "an appearance-coverage gap prevents an auction recommendation")

local orangeRanges = namespace.MergeComponentOrangeRanges({
    { orangeAt = 100, yellowAt = 120 }, { orangeAt = 110, yellowAt = 130 },
    { orangeAt = 130, yellowAt = 141 }, { orangeAt = 150, yellowAt = 160 },
    { orangeAt = 0, yellowAt = 10 },
})
assert(#orangeRanges == 2 and orangeRanges[1].first == 100 and orangeRanges[1].last == 140 and
    orangeRanges[2].first == 150 and orangeRanges[2].last == 159,
    "overlapping/consecutive orange ranges merge while skill gaps remain distinct")

local recipe = { learned = true, skillRequired = 10, orangeAt = 10, yellowAt = 20, greenAt = 30, grayAt = 40 }
assert(namespace.ClassifyComponentRecipePotential(recipe, 15, 75) == "orange")
assert(namespace.ClassifyComponentRecipePotential(recipe, 20, 75) == "yellow")
assert(namespace.ClassifyComponentRecipePotential(recipe, 30, 75) == "green")
assert(namespace.ClassifyComponentRecipePotential(recipe, 40, 75) == "gray")
assert(namespace.ClassifyComponentRecipePotential(recipe, 15, 15) == "capped",
    "a colored recipe at the trained rank ceiling is distinct from a gray recipe")
assert(namespace.ClassifyComponentRecipePotential({ learned = false, orangeAt = 10 }, 15, 75) == "unlearned")
assert(namespace.ClassifyComponentRecipePotential({ learned = true, skillRequired = 25,
    orangeAt = 25, yellowAt = 30, greenAt = 35, grayAt = 40 }, 20, 75) == "inaccessible")
assert(namespace.ClassifyComponentRecipePotential({ learned = true, orangeAt = 10 }, 15, 75) == "unknown",
    "missing difficulty thresholds remain unknown instead of being called orange")
local progression = namespace.GetComponentProfessionProgressSummary({ { recipe = recipe } }, 165,
    "Travail du cuir", 15, 75)
assert(progression.tier == "orange" and progression.text:find("à coup sûr", 1, true))
local grayTradeRecipe = { learned = true, canSkillUp = true, relativeDifficulty = "gray" }
local cookingSummary = namespace.GetComponentProfessionProgressSummary({ { recipe = grayTradeRecipe } },
    185, "Cuisine", 246, 300)
local miningSummary = namespace.GetComponentProfessionProgressSummary({ { recipe = grayTradeRecipe } },
    186, "Minage", 246, 300)
local leatherSummary = namespace.GetComponentProfessionProgressSummary({ { recipe = grayTradeRecipe } },
    165, "Travail du cuir", 181, 225)
assert(cookingSummary.text:find("en cuisine", 1, true) and
    miningSummary.text:find("en minage", 1, true) and
    leatherSummary.text:find("en travail du cuir", 1, true),
    "stable Forever skill-line IDs produce the right natural French profession phrases")
local uncertain = namespace.GetComponentProfessionProgressSummary({ { recipe = recipe },
    { recipe = { learned = nil, orangeAt = 1, yellowAt = 2, greenAt = 3, grayAt = 4 } } },
    165, "Travail du cuir", 20, 75)
assert(uncertain.tier == "unknown", "unknown learned state prevents an unjustified best-potential claim")
local sorted = namespace.SortComponentRecipeUses({
    { recipe = { recipeID = 3, learned = true, orangeAt = 10, yellowAt = 20, greenAt = 30, grayAt = 40 }, quantity = 9 },
    { recipe = { recipeID = 2, learned = true, orangeAt = 10, yellowAt = 20, greenAt = 30, grayAt = 40 }, quantity = 2 },
    { recipe = { recipeID = 1, learned = false, orangeAt = 10, yellowAt = 20, greenAt = 30, grayAt = 40 }, quantity = 1 },
}, 15, 75)
assert(sorted[1].recipe.recipeID == 2 and sorted[2].recipe.recipeID == 3 and sorted[3].recipe.recipeID == 1,
    "recipes sort by potential, then learned/accessibility and component quantity")

local rejected = namespace.StoreComponentUtilityProfession(101, "Cuisine", 150, {
    { recipeID = 9, outputItemID = 9, reagents = { { itemID = 12203, quantity = 0 } } },
}, true)
assert(not rejected, "malformed or missing quantities never enter the index")
print("TestComponentUtility.lua: all assertions passed")
