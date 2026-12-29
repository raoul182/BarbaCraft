local namespace = {}
assert(loadfile("MerchantReputationPlanner.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", namespace)

local states = namespace.MerchantDeliveryState
namespace.GetVendorSupply = function(itemID)
    if itemID == 500 then return { verified = true, ordinary = true, stock = "unlimited" } end
end

local function recipe(recipeID, outputItemID, outputQuantity, inputItemID, inputQuantity)
    assert(namespace.RegisterMerchantKnownRecipe({
        recipeID = recipeID, outputItemID = outputItemID, outputQuantity = outputQuantity,
        learned = true, verified = true,
        requirements = { { alternatives = { { { itemID = inputItemID, quantity = inputQuantity } } } } },
    }))
end

recipe(1, 200, 1, 100, 3)
recipe(2, 201, 1, 200, 2)
local record = {
    itemID = 900, verified = true, requirementsVerified = true, deliveryRestrictionsVerified = true,
    deliveryCap = 1,
    requirements = { { alternatives = { { { itemID = 201, quantity = 1 } } } } },
}
local ready = namespace.EvaluateMerchantRequirementsWithCrafting(record, 1, { [100] = 6 }, {})
assert(ready.state == states.PREPARABLE, "known intermediate recipes permit preparation")
assert(ready.potentialCount == 1, "potential deliveries remain capped by owned object count")
assert(ready.potentialIsLowerBound == true, "the incomplete observed recipe catalog labels potential counts as lower bounds")
assert(ready.resourcePlan.crafts[200] == 2 and ready.resourcePlan.crafts[201] == 1,
    "nested intermediate crafting is planned without assuming a single-step recipe")

local partiallyOwnedIntermediate = {
    itemID = 904, verified = true, requirementsVerified = true, deliveryRestrictionsVerified = true, deliveryCap = 1,
    requirements = { { alternatives = { { { itemID = 200, quantity = 2 } } } } },
}
local partialPlan = namespace.EvaluateMerchantRequirementsWithCrafting(
    partiallyOwnedIntermediate, 1, { [100] = 3, [200] = 1 }, {})
assert(partialPlan.state == states.PREPARABLE and partialPlan.resourcePlan.crafts[200] == 1,
    "an already owned intermediate is consumed once and only its shortfall is crafted")

local short = namespace.EvaluateMerchantRequirementsWithCrafting(record, 1, { [100] = 5 }, {})
assert(short.state == states.UNKNOWN and short.potentialCount == nil,
    "a partial observed recipe graph cannot prove a delivery impossible")

local direct = {
    itemID = 901, verified = true, requirementsVerified = true, deliveryRestrictionsVerified = true, deliveryCap = 2,
    requirements = {
        { alternatives = { { { itemID = 100, quantity = 2 } } } },
        { alternatives = { { { itemID = 100, quantity = 2 } } } },
    },
}
local shared = namespace.EvaluateMerchantRequirementsWithCrafting(direct, 2, { [100] = 6 }, {})
assert(shared.state == states.IMMEDIATE and shared.immediateCount == 1,
    "shared materials are reserved across requirement groups")
assert(shared.potentialCount == 1, "shared inventory is not double counted for potential deliveries")

recipe(3, 300, 1, 301, 1)
recipe(4, 301, 1, 300, 1)
local cyclic = {
    itemID = 902, verified = true, requirementsVerified = true, deliveryRestrictionsVerified = true, deliveryCap = 1,
    requirements = { { alternatives = { { { itemID = 300, quantity = 1 } } } } },
}
local cycleResult = namespace.EvaluateMerchantRequirementsWithCrafting(cyclic, 1, {}, {})
assert(cycleResult.state == states.UNKNOWN, "recursive recipe cycles remain unknown instead of looping")

local vendorRecord = {
    itemID = 903, verified = true, requirementsVerified = true, deliveryRestrictionsVerified = true, deliveryCap = 1,
    requirements = { { alternatives = { { { itemID = 500, quantity = 4 } } } } },
}
local vendorPlan = namespace.EvaluateMerchantRequirementsWithCrafting(vendorRecord, 1, {}, {})
assert(vendorPlan.state == states.PREPARABLE and vendorPlan.resourcePlan.bought[500] == 4,
    "only explicitly verified ordinary unlimited vendor goods are planned for purchase")

local crate = {
    itemID = 910, verified = true, variant = "unfilled_waylaid", requirementsVerified = true,
    deliveryRestrictionsVerified = true,
    requirements = { { alternatives = { { { itemID = 100, quantity = 10 } } } } },
}
local splitCrates = namespace.EvaluateMerchantRequirementsWithCrafting(
    crate, 2, { [910] = 1, [100] = 10 }, { [910] = 1, [100] = 10 })
assert(splitCrates.state == states.IMMEDIATE and splitCrates.immediateCount == 1 and splitCrates.potentialCount == 2,
    "a crate held in the bank is preparable but does not inflate immediate delivery")
local bankCrateOnly = namespace.EvaluateMerchantRequirementsWithCrafting(
    crate, 1, { [100] = 10 }, { [910] = 1 })
assert(bankCrateOnly.state == states.PREPARABLE and bankCrateOnly.potentialCount == 1,
    "an unfilled crate must be retrieved from the bank before it can be used")

local sealed = {
    itemID = 911, verified = true, variant = "sealed_crate", deliveryMode = "sealed_crate",
    filledState = "sealed", filledStateVerified = true,
    deliveryRestrictionsVerified = true,
}
local sealedPlan = namespace.EvaluateMerchantRequirementsWithCrafting(
    sealed, 2, { [911] = 1 }, { [911] = 1 })
assert(sealedPlan.state == states.IMMEDIATE and sealedPlan.immediateCount == 1 and sealedPlan.potentialCount == 2,
    "sealed crates are turned in directly and bank copies are not counted as immediate")
local exhaustedSealedRestriction = namespace.EvaluateMerchantRequirementsWithCrafting({
    itemID = 914, verified = true, variant = "sealed_crate", deliveryMode = "sealed_crate",
    filledState = "sealed", filledStateVerified = true, deliveryRestrictionsVerified = true, deliveryCap = 0,
}, 1, { [914] = 1 }, {})
assert(exhaustedSealedRestriction.state == states.IMPOSSIBLE and exhaustedSealedRestriction.potentialCount == 0,
    "a verified zero remaining delivery cap cannot be reported as preparable")

local writ = {
    itemID = 912, verified = true, deliveryMode = "crafted_order", itemMustBeInBags = true,
    requirementsVerified = true, deliveryRestrictionsVerified = true,
    requirements = { { alternatives = { { { itemID = 9187, quantity = 1 } } } } },
}
local bankWrit = namespace.EvaluateMerchantRequirementsWithCrafting(writ, 1, { [9187] = 1 }, { [912] = 1 })
assert(bankWrit.state == states.PREPARABLE and bankWrit.immediateCount == nil,
    "a writ in the bank must be retrieved before the crafted order can be started/turned in")
local unknownRestrictions = namespace.EvaluateMerchantRequirementsWithCrafting(
    { itemID = 913, verified = true, deliveryMode = "crafted_order", itemMustBeInBags = true,
        requirementsVerified = true, requirements = record.requirements },
    1, { [913] = 1, [201] = 1 }, {})
assert(unknownRestrictions.state == states.UNKNOWN and unknownRestrictions.potentialCount == nil,
    "known fill materials do not prove a delivery when quest repeatability or completion restrictions are unknown")
assert(unknownRestrictions.materialPotentialCount == 1 and unknownRestrictions.deliveryRestrictionsUnknown,
    "known materials still produce a separately marked physical potential while delivery eligibility stays unknown")

local observeNS = {
    GetRecipeMaterialPlan = function()
        return { { quantity = 2, itemIDs = { 510, 511 } } }
    end,
}
local observedChunk = assert(loadfile("MerchantReputationCrafting.lua"))
local savedAPI = C_TradeSkillUI
C_TradeSkillUI = {
    GetRecipeInfo = function(recipeID) return { learned = recipeID == 42 } end,
    GetRecipeSchematic = function() return { outputItemID = 520, quantityMin = 3 } end,
}
observedChunk("BarbaCraft", observeNS)
assert(observeNS.ObserveMerchantRecipe(42), "learned recipe data exposed by the live profession row is collected")
assert(not observeNS.ObserveMerchantRecipe(43), "unlearned/unavailable recipe records are ignored")
local batchNS = {}
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", batchNS)
assert(batchNS.RegisterObservedMerchantRecipes({
    { recipeID = 70, outputItemID = 700, outputQuantity = 2, learned = true,
        reagents = { { group = 2, itemID = 20, quantity = 3 }, { group = 2, itemID = 21, quantity = 3 },
            { group = 1, itemID = 10, quantity = 1 } } },
    { recipeID = 71, outputItemID = 701, outputQuantity = nil, learned = true,
        reagents = { { group = 1, itemID = 10, quantity = 1 } } },
    { recipeID = 72, outputItemID = 702, outputQuantity = 1, learned = false,
        reagents = { { group = 1, itemID = 10, quantity = 1 } } },
}) == 1, "complete profession scans register only learned recipes with exact output quantities and reagent groups")
local batchOrder = { category = "orders", verified = true, requirementsVerified = true,
    requirements = { { alternatives = { { { itemID = 700, quantity = 2 } } } } } }
assert(batchNS.GetMerchantPreparationCount(batchOrder, 1, { [10] = 1, [20] = 3 }, {}) == 1 and
    batchNS.GetMerchantPreparationCount(batchOrder, 1, { [10] = 1, [21] = 3 }, {}) == 1,
    "native recipe slots preserve alternative inputs and the exact two-item yield without merging required slots")
assert(batchNS.GetMerchantPreparationCount(batchOrder, 1, { [10] = 1, [20] = 2 }, {}) == nil,
    "incomplete alternative stock does not prove a preparation")
assert(batchNS.GetObservedMerchantRecipeCount() == 1,
    "missing-yield and unlearned scanned recipes are excluded from intermediate crafting")
batchNS.RegisterObservedMerchantRecipes({
    { recipeID = 70, outputItemID = 700, outputQuantity = 2, learned = true,
        reagents = { { group = 2, itemID = 20, quantity = 3 }, { group = 2, itemID = 21, quantity = 3 },
            { group = 1, itemID = 10, quantity = 1 } } },
})
assert(batchNS.GetObservedMerchantRecipeCount() == 1,
    "reloading the same complete recipe snapshot does not duplicate its crafting graph entry")
C_TradeSkillUI = savedAPI

local preparations = namespace.GetMerchantPreparationCount
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)
local apprentice = namespace.GetMerchantReputationRecord(248684)
assert(preparations(apprentice, 2, { [2589] = 40 }, { [2318] = 20 }) == 2,
    "two crates may use different complete bundles across the bags and verified bank")
assert(preparations(apprentice, 1, { [2589] = 400, [2318] = 200 }, {}) == 1, "verified ownership caps preparations")
assert(preparations(apprentice, 3, { [2589] = 60, [2318] = 10 }, nil) == 1, "bags alone can prove a positive minimum")
assert(preparations(apprentice, 1, nil, { [2318] = 20 }) == 1, "verified bank stock can prove a minimum by itself")
assert(preparations(apprentice, 3, { [2589] = 20, [2318] = 10 }, {}) == 0, "partial bundles cannot be combined")
assert(preparations(apprentice, 3, { [2589] = 20, [2318] = 10 }, nil) == nil,
    "an unchecked bank may contain the missing materials")

local overlapping = { category = "crates", verified = true, requirementsVerified = true, requirements = {
    { alternatives = {
        { { itemID = 10, quantity = 1 }, { itemID = 11, quantity = 1 } },
        { { itemID = 10, quantity = 1 }, { itemID = 12, quantity = 1 } },
    } },
    { alternatives = { { { itemID = 11, quantity = 1 } } } },
} }
assert(preparations(overlapping, 2, { [10] = 2, [11] = 2, [12] = 2 }, {}) == 2,
    "allocation backtracks to save the shared ingredient for the second group")
assert(preparations(overlapping, 2, { [10] = 2, [11] = 1, [12] = 1 }, {}) == 1,
    "the same ingredient is never spent twice")

local order = { category = "orders", verified = true, requirementsVerified = true, deliveryCap = 1,
    requirements = record.requirements }
assert(preparations(order, 2, { [201] = 1, [100] = 6 }, nil) == 2,
    "use one finished object and craft only the shortfall regardless of a separate delivery cap")
recipe(6, 501, 1, 500, 1)
order.requirements = { { alternatives = { { { itemID = 501, quantity = 1 } } } } }
assert(preparations(order, 1, {}, {}) == nil, "unbought vendor items do not count as stock")
assert(preparations(order, 1, { [500] = 1 }, {}) == 1, "learned recipes with purchased ingredients already in stock count")

local wildLeatherShouldersOrder = {
    itemID = 264096, category = "orders", verified = true, requirementsVerified = true,
    requestedRecipe = { professionID = 165, recipeID = 10529 },
    requirements = { { alternatives = { { { itemID = 8210, quantity = 1 } } } } },
}
local unknownShoulders, shouldersReason = namespace.GetMerchantPreparationCount(
    wildLeatherShouldersOrder, 1, {}, { [4304] = 10, [8153] = 1, [8172] = 1 })
assert(unknownShoulders == nil and shouldersReason == "recipe_knowledge",
    "verified bag and bank snapshots do not turn an unobserved learned Wild Leather Shoulders recipe into a stock error")
assert(namespace.RegisterMerchantKnownRecipe({
    recipeID = 10529, outputItemID = 8210, outputQuantity = 1, learned = true, verified = true,
    requirements = { { alternatives = { { { itemID = 4304, quantity = 10 } } } },
        { alternatives = { { { itemID = 8153, quantity = 1 } } } },
        { alternatives = { { { itemID = 8172, quantity = 1 } } } } },
}))
assert(namespace.GetMerchantPreparationCount(wildLeatherShouldersOrder, 1, {},
    { [4304] = 10, [8153] = 1, [8172] = 1 }) == 1,
    "once the learned recipe is observed, verified bank components establish one preparation")
local belt = namespace.GetMerchantReputationRecord(264109)
local beltStock = { [3864] = 1, [4234] = 4, [4291] = 1, [4339] = 4, [7071] = 1 }
local beltCount, beltReason = preparations(belt, 1, beltStock, {})
assert(beltCount == nil and beltReason == "recipe_knowledge")
assert(namespace.RegisterMerchantKnownRecipe({
    recipeID = 3864, outputItemID = 4329, outputQuantity = 1, learned = true, verified = true,
    requirements = {
        { alternatives = { { { itemID = 3864, quantity = 1 } } } },
        { alternatives = { { { itemID = 4234, quantity = 4 } } } },
        { alternatives = { { { itemID = 4291, quantity = 1 } } } },
        { alternatives = { { { itemID = 4339, quantity = 4 } } } },
        { alternatives = { { { itemID = 7071, quantity = 1 } } } },
    },
}))
assert(preparations(belt, 1, beltStock, {}) == 1)
local isolated = {}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", isolated)
C_TradeSkillUI = {
    GetRecipeInfo = function(recipeID)
        if recipeID == 3864 then return { learned = false } end
        return nil
    end,
    GetRecipeSchematic = function() return {} end,
}
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", isolated)
local isolatedBelt = isolated.GetMerchantReputationRecord(264109)
assert(not isolated.ObserveMerchantRecipe(3864), "an explicit Forever learned=false result is retained as unlearned")
local beltUnlearnedCount, beltUnlearnedReason = isolated.GetMerchantPreparationCount(isolatedBelt, 1, beltStock, {})
assert(beltUnlearnedCount == nil and beltUnlearnedReason == "recipe_unlearned" and
    isolated.GetMerchantRecipeObservationState(3864) == "unlearned",
    "the Star Belt distinguishes an explicitly unlearned recipe from unavailable recipe data")
C_TradeSkillUI = {
    GetRecipeInfo = function() error("temporary API failure") end,
    GetRecipeSchematic = function() return {} end,
}
assert(not isolated.ObserveMerchantRecipe(3865) and
    isolated.GetMerchantRecipeObservationState(3865) == "unavailable",
    "a failed recipe API observation is not mislabeled as unlearned")
print("TestMerchantReputationCrafting.lua: all assertions passed")
