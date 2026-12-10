local namespace = {}
assert(loadfile("MerchantReputationPlanner.lua"))("BarbaCraft", namespace)

local function equal(actual, expected, message)
    assert(actual == expected, (message or "values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local states = namespace.MerchantDeliveryState
local record = { itemID = 10, verified = true, deliveryCap = 1 }

local unknown = namespace.EvaluateMerchantDelivery(record, {
    ownedCount = 1, deliveryCap = 1,
})
equal(unknown.state, states.UNKNOWN, "missing requirements do not imply zero availability")
equal(unknown.potentialCount, nil, "unknown potential stays nil")

local immediate = namespace.EvaluateMerchantDelivery(record, {
    ownedCount = 5, deliveryCap = 3, immediateCount = 9,
})
equal(immediate.state, states.IMMEDIATE, "known immediate materials are green")
equal(immediate.potentialCount, 3, "delivery potential is capped by real delivery limit")

local prepared = namespace.EvaluateMerchantDelivery(record, {
    ownedCount = 2, deliveryCap = 9, immediateCount = 0, preparableCount = 5,
})
equal(prepared.state, states.PREPARABLE, "preparation is distinguished from immediate delivery")
equal(prepared.potentialCount, 2, "potential count never exceeds item ownership")

local blocked = namespace.EvaluateMerchantDelivery(record, {
    ownedCount = 1, deliveryCap = 0, immediateCount = 1,
})
equal(blocked.state, states.IMPOSSIBLE, "a completed one-time quest blocks further turn-ins")
equal(blocked.potentialCount, 0, "blocked delivery has zero potential")

equal(namespace.GetMerchantPotentialCount(4, 8, 3), 3, "general potential count is capped")
equal(namespace.GetMerchantPotentialCount(2, 8, 3), 2, "general potential count is capped by owned count")
equal(namespace.GetMerchantPotentialCount(nil, 8, 3), nil, "unknown owned count remains unknown")

local combined, complete = namespace.GetMerchantOwnedCounts({ [10] = 2 }, nil)
equal(combined[10], 2, "known bag counts can be used without assuming bank contents")
equal(complete, false, "known counts identify that another source remains unknown")
equal(namespace.GetMerchantOwnedCounts(nil, nil), nil, "two unknown inventory sources remain unknown")

print("TestMerchantReputationPlanner.lua: all assertions passed")
