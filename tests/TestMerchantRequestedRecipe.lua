local namespace = {
    MerchantDeliveryState = { UNKNOWN = "unknown", IMPOSSIBLE = "impossible", IMMEDIATE = "immediate", PREPARABLE = "preparable" },
}
local demands = {
    commission = {
        [8174] = {
            { commissionItemID = 264092, questID = 94292, quantity = 1, confidence = "direct" },
            { commissionItemID = 264092, questID = 94292, quantity = 1, confidence = "direct" },
        },
        [18258] = { { commissionItemID = 264144, questID = 94344, quantity = 1, confidence = "direct" } },
        [10001] = { { commissionItemID = 264145, questID = 94345, quantity = 1, confidence = "direct" } },
        [10002] = { { commissionItemID = 264145, questID = 94345, quantity = 1, confidence = "direct" } },
    },
}
namespace.GetVerifiedDirectRecipeDemands = function() return demands end
namespace.RecipeCatalog = { professions = {
    [165] = { recipes = {
        [10490] = { recipeID = 10490, professionID = 165, outputItemID = 8174, outputStatus = "verified",
            outputQuantity = 1, reagents = { { itemID = 4234, quantity = 12 }, { itemID = 4236, quantity = 2 }, { itemID = 4291, quantity = 2 } } },
        [99901] = { recipeID = 99901, professionID = 165, outputItemID = 18258, outputStatus = "verified", reagents = {} },
    } },
    [197] = { recipes = {
        [99902] = { recipeID = 99902, professionID = 197, outputItemID = 18258, outputStatus = "verified", reagents = {} },
    } },
} }
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", namespace)

local record = { itemID = 264092, category = "orders", candidate = true }
local resolved, state = namespace.ResolveMerchantRequestedRecipe(record)
assert(state == "verified" and resolved.itemID == 8174 and resolved.quantity == 1 and
    resolved.recipeID == 10490 and resolved.professionID == 165,
    "verified direct commission, requested item and exact recipe IDs resolve even when the recipe is not learned")
assert(resolved.recipe.reagents[1].itemID == 4234 and resolved.recipe.reagents[1].quantity == 12 and
    resolved.recipe.reagents[2].itemID == 4236 and resolved.recipe.reagents[2].quantity == 2 and
    resolved.recipe.reagents[3].itemID == 4291 and resolved.recipe.reagents[3].quantity == 2,
    "recipe component IDs and quantities come from the verified static catalog")

local ambiguousRecipe, ambiguousState = namespace.ResolveMerchantRequestedRecipe({ itemID = 264144, category = "orders", candidate = true })
assert(ambiguousRecipe and ambiguousRecipe.itemID == 18258 and ambiguousState == "recipe_ambiguous" and
    ambiguousRecipe.recipe == nil,
    "a verified requested item remains visible while multiple exact-output recipes keep components unknown")
local ambiguousProduct, ambiguousProductState = namespace.ResolveMerchantRequestedRecipe({ itemID = 264145, category = "orders", candidate = true })
assert(ambiguousProduct == nil and ambiguousProductState == "requested_item_ambiguous",
    "multiple directly associated requested products are not guessed or treated as alternatives")
assert(namespace.ResolveMerchantRequestedRecipe({ itemID = 262888, category = "orders", candidate = true, sealedEnvelope = true }) == nil,
    "sealed unopened envelopes never inherit another commission's requested item")
assert(namespace.ResolveMerchantRequestedRecipe({ itemID = 248777, category = "crates", verified = true }) == nil,
    "crate records cannot enter the commission resolver")

local production = {}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", production)
assert(loadfile("VerifiedRecipeDemands.lua"))("BarbaCraft", production)
assert(loadfile("DirectRecipeDemands.lua"))("BarbaCraft", production)
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", production)
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", production)
local realRecord = production.GetMerchantReputationRecord(264092)
local realResolution, realState = production.ResolveMerchantRequestedRecipe(realRecord)
assert(realState == "verified" and realResolution.itemID == 8174 and realResolution.recipeID == 10490 and
    realResolution.recipe.reagents[1].itemID == 4234 and realResolution.recipe.reagents[1].quantity == 12 and
    realResolution.recipe.reagents[2].itemID == 4236 and realResolution.recipe.reagents[2].quantity == 2 and
    realResolution.recipe.reagents[3].itemID == 4291 and realResolution.recipe.reagents[3].quantity == 2,
    "the shipped Forever datasets resolve the Chapeau de cuir confortable chain without learning state")
local realAmbiguous, realAmbiguousState = production.ResolveMerchantRequestedRecipe(
    production.GetMerchantReputationRecord(264144))
assert(realAmbiguous and realAmbiguous.itemID == 18258 and realAmbiguousState == "recipe_ambiguous" and
    realAmbiguous.recipe == nil,
    "the shipped commission whose requested product maps to two recipes stays ambiguous")

print("TestMerchantRequestedRecipe.lua: all assertions passed")
