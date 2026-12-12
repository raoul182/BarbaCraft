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
assert(verified == 16 and candidates == 180,
    "individual validation counts are kept separate from range-only candidates")

for itemID = 248682, 248699 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "unfilled_waylaid")
    local individuallyChecked = itemID == 248682 or itemID == 248683 or itemID == 248686 or
        itemID == 248687 or itemID == 248691 or itemID == 248694
    if not individuallyChecked then assert(record.candidate == true and record.verified == false) end
end
for itemID = 248702, 248713 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "unfilled_waylaid")
end
assert(namespace.GetMerchantReputationRecord(248700) == nil and namespace.GetMerchantReputationRecord(248701) == nil,
    "gaps in the item ID ranges are not guessed")

for itemID = 248765, 248779 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates")
    if itemID == 248776 then
        assert(record.verified and record.variant == "sealed_crate" and record.questID == 91900)
        assert(record.deliveryMode == "sealed_crate" and record.requirementsVerified == false)
    elseif itemID == 248777 then
        assert(record.verified and record.variant == "sealed_crate" and record.deliveryMode == "sealed_crate")
        assert(record.requirementsVerified == false and record.deliveryRestrictionsVerified == false)
        assert(record.deliveryNPC == "Marcy Fournier (Alliance)")
    else
        assert(record.variant == "sealed_variant_unverified")
        assert(record.requirements == nil and record.deliveryCap == nil and record.individualRewards == nil,
        "sealed variants do not inherit unverified fill requirements or rewards")
    end
end
for itemID = 264011, 264160 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "orders" and record.variant == "craftsmans_writ")
    if itemID == 264011 then
        assert(record.verified and record.questID == 94004 and record.requirementsVerified)
        assert(record.requirements[1].alternatives[1][1].itemID == 3391)
        assert(record.deliveryNPC == "Sos'mol" and record.reputation == 175)
    elseif itemID == 264025 then
        assert(record.verified and record.questID == 94225 and record.requirementsVerified)
        assert(record.requirements[1].alternatives[1][1].itemID == 2865)
        assert(record.completionType == "daily" and record.dailyLimit == 1)
        assert(record.deliveryRestrictionsVerified == false,
            "daily availability remains unknown until current-day completion state can be checked")
        assert(record.individualRewards[1].itemID == 284584 and record.reputation == 75)
        assert(record.deliveryNPC == "Ziz Fizziks")
    elseif itemID == 264096 then
        assert(record.verified and record.questID == 94296 and record.requirementsVerified)
    elseif itemID == 264109 then
        assert(record.verified and record.questID == 94309 and record.requirementsVerified)
    else
        assert(record.requirements == nil and record.questID == nil and record.deliveryCap == nil,
            "unverified writ details remain unknown")
    end
end
local ogreWrit = namespace.GetMerchantReputationRecord(264011)
assert(ogreWrit.requirements[1].alternatives[1][1].itemID == 3391,
    "the Ogre Strength writ requests item 3391, not Greater Agility item 9187")
local shouldersWrit = namespace.GetMerchantReputationRecord(264096)
assert(shouldersWrit.verified and shouldersWrit.questID == 94296 and shouldersWrit.requirements[1].alternatives[1][1].itemID == 8210)
assert(shouldersWrit.reputation == 225 and shouldersWrit.deliveryNPC == "Scout Raroul")
local beltWrit = namespace.GetMerchantReputationRecord(264109)
assert(beltWrit.verified and beltWrit.questID == 94309 and beltWrit.requirements[1].alternatives[1][1].itemID == 4329)
assert(beltWrit.reputation == 225 and beltWrit.deliveryNPC == "Mylentha Riverbend")
assert(loadfile("MerchantReputationPlanner.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", namespace)
local bronzeLeggingsWrit = namespace.GetMerchantReputationRecord(264025)
local dailyStatus = namespace.EvaluateMerchantRequirementsWithCrafting(bronzeLeggingsWrit, 1, { [2865] = 1 }, {})
assert(dailyStatus.state == namespace.MerchantDeliveryState.UNKNOWN and dailyStatus.potentialCount == nil,
    "known requested item does not override the unverified current daily-completion state")
assert(namespace.GetMerchantReputationRecord(248549).variant == "waylaid_state_unverified")
assert(namespace.GetMerchantReputationRecord(264010) == nil)
local herbs = namespace.GetMerchantReputationRecord(248682)
assert(herbs.verified and herbs.requirementsVerified and #herbs.requirements[1].alternatives == 5)
assert(herbs.requirements[1].alternatives[1][1].itemID == 2447 and herbs.requirements[1].alternatives[1][1].quantity == 20)
local ore = namespace.GetMerchantReputationRecord(248683)
assert(ore.verified and ore.requirementsVerified and #ore.requirements[1].alternatives == 2)
assert(ore.requirements[1].alternatives[1][1].itemID == 2770 and ore.requirements[1].alternatives[2][1].itemID == 2771)
for _, itemID in ipairs({ 248686, 248687, 248691, 248694, 248706, 248708 }) do
    local crate = namespace.GetMerchantReputationRecord(itemID)
    assert(crate.verified and crate.requirementsVerified and #crate.requirements[1].alternatives > 1,
        "targeted Forever crate facts are individually verified with exclusive fill alternatives")
    assert(crate.confidence and crate.requirementSource)
end
assert(namespace.GetMerchantReputationItemName(248765) == "Nom français 248765",
    "French/localized names are sourced from the client API")
assert(namespace.GetMerchantReputationItemIcon(248765) == "icon-248765")

print("TestMerchantReputationData.lua: all assertions passed")
