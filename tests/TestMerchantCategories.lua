local namespace = {}
assert(loadfile("MerchantCategories.lua"))("BarbaCraft", namespace)

local order = { category = "orders" }
assert(namespace.GetMerchantReputationDisplayCategory(order, {}) == "orders")
assert(namespace.GetMerchantReputationDisplayCategory({ category = "orders", sealedEnvelope = true }, {}) == "orders",
    "an unopened sealed commission stays in the only commission group")
assert(namespace.GetMerchantReputationDisplayCategory({ category = "crates", requirementsVerified = true }, {}) == "crates")
assert(namespace.GetMerchantReputationDisplayCategory({ category = "crates", deliveryMode = "sealed_crate",
    filledState = "sealed", filledStateVerified = true }, {}) == "crates",
    "filled and unfilled crates use one category")

local count = namespace.GetMerchantReputationReadyCount
assert(count({ category = "crates", deliveryMode = "sealed_crate", filledState = "sealed",
    filledStateVerified = true, deliveryCap = 2 }, { ownedKnown = 3 }) == 2,
    "a confirmed sealed crate counter is capped by possessed crates and delivery cap")
assert(count({ category = "crates", requirementsVerified = true },
    { ownedKnown = 3, preparationCount = 3, delivery = { state = "immediate", immediateCount = 3 } }) == nil,
    "materials that could fill an unfilled crate are not described as already-filled crates")
assert(count(order, { ownedKnown = 3, preparationCount = 3,
    materialReadyCount = 2, delivery = { state = "unknown" } }) == 2,
    "the commission counter reflects verified requested items on hand, independently of delivery eligibility")
assert(count(order, { ownedKnown = 3, preparationCount = 3,
    delivery = { state = "immediate", immediateCount = 2 } }) == nil,
    "a delivery state alone cannot create a material-preparation badge")
assert(count({ category = "orders", sealedEnvelope = true }, { ownedKnown = 4,
    delivery = { state = "immediate", immediateCount = 4 } }) == nil,
    "an unopened sealed envelope is not mistaken for a ready commission")
assert(count(order, { ownedKnown = 3, delivery = { state = "immediate", immediateCount = 0 } }) == nil,
    "zero-ready commissions have no [0] badge")

assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)
for _, itemID in ipairs({ 248765, 248775, 248776, 248777 }) do
    local sealedRecord = namespace.GetMerchantReputationRecord(itemID)
    assert(sealedRecord and namespace.GetMerchantReputationReadyCount(sealedRecord, { ownedKnown = 2 }) == 2,
        "every individually confirmed sealed crate, including the expert crate, counts as already filled")
end

function CreateFrame()
    local frame = {}
    function frame:RegisterEvent() end
    function frame:SetScript() end
    return frame
end
assert(loadfile("MerchantReputation.lua"))("BarbaCraft", namespace)
local function commission(itemID)
    return {
        record = {
            itemID = itemID, category = "orders", verified = true, requirementsVerified = true,
            deliveryRestrictionsVerified = true,
            requirements = { { alternatives = { { { itemID = 900, quantity = 1 } } } } },
        },
        ownedKnown = 1,
        materialDemand = { itemID = 900, quantity = 1 },
        delivery = { state = "immediate", immediateCount = 1 },
    }
end
local first, second = commission(101), commission(102)
namespace.AllocateMerchantDeliveryStock({ second, first }, {}, { [900] = 1 })
assert(first.delivery.immediateCount == 1 and second.delivery.immediateCount == 0 and
    namespace.GetMerchantReputationReadyCount(first.record, first) == 1 and
    namespace.GetMerchantReputationReadyCount(second.record, second) == nil,
    "one available requested object is counted for only one commission")

print("TestMerchantCategories.lua: all assertions passed")
