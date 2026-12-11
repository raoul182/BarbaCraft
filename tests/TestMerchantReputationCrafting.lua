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
    itemID = 900, verified = true, requirementsVerified = true,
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
    itemID = 904, verified = true, requirementsVerified = true, deliveryCap = 1,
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
    itemID = 901, verified = true, requirementsVerified = true, deliveryCap = 2,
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
    itemID = 902, verified = true, requirementsVerified = true, deliveryCap = 1,
    requirements = { { alternatives = { { { itemID = 300, quantity = 1 } } } } },
}
local cycleResult = namespace.EvaluateMerchantRequirementsWithCrafting(cyclic, 1, {}, {})
assert(cycleResult.state == states.UNKNOWN, "recursive recipe cycles remain unknown instead of looping")

local vendorRecord = {
    itemID = 903, verified = true, requirementsVerified = true, deliveryCap = 1,
    requirements = { { alternatives = { { { itemID = 500, quantity = 4 } } } } },
}
local vendorPlan = namespace.EvaluateMerchantRequirementsWithCrafting(vendorRecord, 1, {}, {})
assert(vendorPlan.state == states.PREPARABLE and vendorPlan.resourcePlan.bought[500] == 4,
    "only explicitly verified ordinary unlimited vendor goods are planned for purchase")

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
C_TradeSkillUI = savedAPI

print("TestMerchantReputationCrafting.lua: all assertions passed")
