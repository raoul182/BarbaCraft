local namespace = {}
assert(loadfile("MerchantCategories.lua"))("BarbaCraft", namespace)
local order = { category = "orders" }
assert(namespace.GetMerchantReputationDisplayCategory(order, {}) == "orders_prepare")
assert(namespace.GetMerchantReputationDisplayCategory({ category = "orders", sealedEnvelope = true }, {}) == "orders_prepare",
    "sealed commission envelopes remain in the prepare group")
assert(namespace.GetMerchantReputationDisplayCategory({ category = "crates", requirementsVerified = true }, {}) == "crates_fill")
assert(namespace.GetMerchantReputationDisplayCategory({ category = "crates", deliveryMode = "sealed_crate",
    filledState = "sealed", filledStateVerified = true }, {}) == "crates_deliver")
assert(namespace.GetMerchantReputationDisplayCategory(order, { displayCategory = "orders_deliver",
    delivery = { state = "immediate", immediateCount = 1 } }) == "orders_deliver")
assert(namespace.GetMerchantReputationDisplayCategory(order, { displayCategory = "orders_deliver",
    delivery = { state = "immediate", immediateCount = 0 } }) == "orders_prepare",
    "a commission without an available quantity cannot enter the delivery group")
assert(namespace.GetMerchantReputationDisplayCategory(order, { displayCategory = "orders_deliver",
    delivery = { state = "unknown", immediateCount = 1 } }) == "orders_prepare",
    "unconfirmed eligibility never appears as ready to deliver")
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)
for _, itemID in ipairs({ 248765, 248775, 248776, 248777 }) do
    local sealedRecord = namespace.GetMerchantReputationRecord(itemID)
    assert(sealedRecord and namespace.GetMerchantReputationDisplayCategory(sealedRecord, {}) == "crates_deliver",
        "every individually confirmed sealed crate variant is routed to delivery, never fill")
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
        delivery = { state = "immediate", immediateCount = 1 },
    }
end
local first, second = commission(101), commission(102)
namespace.AllocateMerchantDeliveryStock({ second, first }, {}, { [900] = 1 })
assert(first.displayCategory == "orders_deliver" and first.deliveryFromBank == true and
    second.displayCategory == "orders_prepare",
    "one banked object is reserved once across repeated commissions and marked for retrieval")

print("TestMerchantCategories.lua: all assertions passed")
