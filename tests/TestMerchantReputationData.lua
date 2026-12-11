local namespace = {}
C_Item = {
    GetItemNameByID = function(itemID) return "Nom français " .. tostring(itemID) end,
    GetItemIconByID = function(itemID) return "icon-" .. tostring(itemID) end,
}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)

local data = namespace.MerchantReputationData
assert(data.verifiedForBuild == "1.60.1.71346")
assert(data.catalogVerified == false and data.hasUnverifiedCandidates == true)
assert(#namespace.GetMerchantReputationRecords() == 196,
    "candidate index includes 30 typed crates, 15 sealed crate variants, 150 writs and one generic crate")
local verified, candidates = namespace.GetMerchantReputationVerificationCounts()
assert(verified == 5 and candidates == 191,
    "individual validation counts are kept separate from range-only candidates")

for itemID = 248682, 248699 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "unfilled_waylaid")
    if itemID ~= 248682 and itemID ~= 248683 then assert(record.candidate == true and record.verified == false) end
end
for itemID = 248702, 248713 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "unfilled_waylaid")
end
assert(namespace.GetMerchantReputationRecord(248700) == nil and namespace.GetMerchantReputationRecord(248701) == nil,
    "gaps in the item ID ranges are not guessed")

for itemID = 248765, 248779 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "sealed_variant_unverified")
    assert(record.requirements == nil and record.deliveryCap == nil and record.individualRewards == nil,
        "sealed variants do not inherit unverified fill requirements or rewards")
end
for itemID = 264011, 264160 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "orders" and record.variant == "craftsmans_writ")
    assert(record.requirements == nil and record.questID == nil and record.deliveryCap == nil,
        "writ delivery details remain unknown pending per-item verification")
end
assert(namespace.GetMerchantReputationRecord(248549).variant == "waylaid_state_unverified")
assert(namespace.GetMerchantReputationRecord(264010) == nil)
local herbs = namespace.GetMerchantReputationRecord(248682)
assert(herbs.verified and herbs.requirementsVerified and #herbs.requirements[1].alternatives == 5)
assert(herbs.requirements[1].alternatives[1][1].itemID == 2447 and herbs.requirements[1].alternatives[1][1].quantity == 20)
local ore = namespace.GetMerchantReputationRecord(248683)
assert(ore.verified and ore.requirementsVerified and #ore.requirements[1].alternatives == 2)
assert(ore.requirements[1].alternatives[1][1].itemID == 2770 and ore.requirements[1].alternatives[2][1].itemID == 2771)
assert(namespace.GetMerchantReputationItemName(248765) == "Nom français 248765",
    "French/localized names are sourced from the client API")
assert(namespace.GetMerchantReputationItemIcon(248765) == "icon-248765")

print("TestMerchantReputationData.lua: all assertions passed")
