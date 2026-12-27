local namespace = {}
C_Item = {
    GetItemNameByID = function(itemID) return "Nom français " .. tostring(itemID) end,
    GetItemIconByID = function(itemID) return "icon-" .. tostring(itemID) end,
}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)

local data = namespace.MerchantReputationData
assert(data.verifiedForBuild == "1.60.1.71346")
assert(data.catalogVerified == false and data.hasUnverifiedCandidates == true)
assert(#namespace.GetMerchantReputationRecords() == 199,
    "candidate index includes the 196 prior records and three sealed commission envelopes")
local verified, candidates = namespace.GetMerchantReputationVerificationCounts()
assert(verified == 25 and candidates == 174,
    "individual validation counts are kept separate from range-only candidates")
for _, itemID in ipairs({ 262888, 262889, 262890 }) do
    local envelope = namespace.GetMerchantReputationRecord(itemID)
    assert(envelope and envelope.sealedEnvelope and envelope.candidate == true and envelope.verified == false and envelope.requirementsVerified == false and
        envelope.deliveryRestrictionsVerified == false,
        "sealed envelopes are recognized without guessing their hidden commission contents")
end
local heavyLeatherBallWrit = namespace.GetMerchantReputationRecord(264038)
assert(heavyLeatherBallWrit and heavyLeatherBallWrit.verified and heavyLeatherBallWrit.questID == 94238 and
    heavyLeatherBallWrit.requirements[1].alternatives[1][1].itemID == 18662,
    "the Heavy Leather Ball writ is linked only to its individually cross-checked output item and quest")
for _, itemID in ipairs({ 248765, 248775, 248776, 248777 }) do
    local sealed = namespace.GetMerchantReputationRecord(itemID)
    assert(sealed and sealed.verified and sealed.variant == "sealed_crate" and sealed.deliveryMode == "sealed_crate" and
        sealed.filledState == "sealed" and sealed.filledStateVerified == true and
        sealed.deliveryRecipient == "Représentant commercial de votre faction" and
        sealed.requirementsVerified == false and sealed.deliveryRestrictionsVerified == false,
        "both confirmed sealed crate IDs retain only the verified filled state and faction-neutral recipient")
    assert(sealed.deliveryNPC == nil and sealed.deliveryLocation == nil and sealed.reputation == nil and
        sealed.individualRewards == nil, "unverified recipients, locations, conditions, and rewards are not asserted")
end

for itemID = 248682, 248699 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "unfilled_waylaid")
    local individuallyChecked = itemID == 248682 or itemID == 248683 or itemID == 248684 or itemID == 248686 or
        itemID == 248687 or itemID == 248688 or itemID == 248689 or itemID == 248690 or
        itemID == 248691 or itemID == 248692 or itemID == 248694
    if not individuallyChecked then assert(record.candidate == true and record.verified == false) end
end
local apprentice = namespace.GetMerchantReputationRecord(248684)
local bundles = apprentice.requirements[1].alternatives
assert(apprentice.requiredLevel == 10 and apprentice.requirementsVerified and not apprentice.deliveryRestrictionsVerified)
assert(#bundles == 2 and bundles[1][1].itemID == 2589 and bundles[1][1].quantity == 40 and
    bundles[2][1].itemID == 2318 and bundles[2][1].quantity == 20)
for itemID = 248702, 248713 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates" and record.variant == "unfilled_waylaid")
end
assert(namespace.GetMerchantReputationRecord(248700) == nil and namespace.GetMerchantReputationRecord(248701) == nil,
    "gaps in the item ID ranges are not guessed")

for itemID = 248765, 248779 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "crates")
    if itemID == 248765 or itemID == 248775 or itemID == 248776 or itemID == 248777 then
        assert(record.verified and record.variant == "sealed_crate" and record.deliveryMode == "sealed_crate")
        assert(record.filledState == "sealed" and record.filledStateVerified == true)
        assert(record.requirementsVerified == false and record.deliveryRestrictionsVerified == false)
        assert(record.requirements == nil and record.individualRewards == nil,
            "sealed identification does not infer extra fill materials or rewards")
    else
        assert(itemID == 248766 or itemID == 248767 or itemID == 248768 or itemID == 248769 or
            itemID == 248770 or itemID == 248771 or itemID == 248772 or itemID == 248773 or
            itemID == 248774 or itemID == 248778 or itemID == 248779)
        assert(record.variant == "sealed_variant_unverified")
        assert(record.requirements == nil and record.deliveryCap == nil and record.individualRewards == nil,
            "uncertain sealed candidates do not inherit unverified facts")
    end
end
for itemID = 264011, 264160 do
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.category == "orders" and record.variant == "craftsmans_writ")
    if itemID == 264011 then
        assert(record.verified and record.questID == 94004 and record.requirementsVerified)
        assert(record.requirements[1].alternatives[1][1].itemID == 3391)
        assert(record.deliveryNPC == "Sos'mol" and record.reputation == 175)
        assert(record.completionType == "one_time" and record.deliveryCap == 1)
    elseif itemID == 264025 then
        assert(record.verified and record.questID == 94225 and record.requirementsVerified)
        assert(record.requirements[1].alternatives[1][1].itemID == 2865)
        assert(record.completionType == nil and record.deliveryCap == nil)
        assert(record.deliveryRestrictionsVerified == false and record.completionStatusUnknown == true,
            "conflicting completion sources remain unresolved")
        assert(record.individualRewards[1].itemID == 284584 and record.reputation == nil,
            "conflicting reputation sources are withheld")
        assert(record.deliveryNPC == "Ziz Fizziks")
    elseif itemID == 264096 then
        assert(record.verified and record.questID == 94296 and record.requirementsVerified)
    elseif itemID == 264109 then
        assert(record.verified and record.questID == 94309 and record.requirementsVerified)
    elseif itemID == 264038 then
        assert(record.verified and record.questID == 94238 and record.requirementsVerified)
    elseif itemID == 264127 then
        local product = record.requirements[1].alternatives[1][1]
        assert(record.verified and record.questID == 94327 and product.itemID == 7929 and product.quantity == 1)
        assert(record.requestedRecipe.recipeID == 9957 and record.deliveryNPC == "Ugkragg" and
            record.reputation == nil and record.deliveryRestrictionsVerified == false)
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
assert(shouldersWrit.reputation == nil and shouldersWrit.deliveryNPC == "Éclaireur Raroul",
    "conflicting quest and post-hotfix rank rewards are not shown as verified")
local beltWrit = namespace.GetMerchantReputationRecord(264109)
assert(beltWrit.requestedRecipe.professionID == 197 and beltWrit.requestedRecipe.recipeID == 3864)
assert(beltWrit.verified and beltWrit.questID == 94309 and beltWrit.requirements[1].alternatives[1][1].itemID == 4329)
assert(beltWrit.reputation == 225 and beltWrit.deliveryNPC == "Mylentha Riverbend")
assert(loadfile("MerchantReputationPlanner.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", namespace)
local bronzeLeggingsWrit = namespace.GetMerchantReputationRecord(264025)
local oneTimeStatus = namespace.EvaluateMerchantRequirementsWithCrafting(bronzeLeggingsWrit, 1,
    { [264025] = 1, [2865] = 1 }, {})
assert(oneTimeStatus.state == namespace.MerchantDeliveryState.UNKNOWN and oneTimeStatus.potentialCount == nil and
    oneTimeStatus.materialPotentialCount == 1,
    "known material potential is shown separately while one-time completion state remains unknown")
assert(namespace.GetMerchantReputationRecord(248549).variant == "waylaid_state_unverified")
assert(namespace.GetMerchantReputationRecord(264010) == nil)
local herbs = namespace.GetMerchantReputationRecord(248682)
assert(herbs.verified and herbs.requirementsVerified and #herbs.requirements[1].alternatives == 5)
assert(herbs.requirements[1].alternatives[1][1].itemID == 2447 and herbs.requirements[1].alternatives[1][1].quantity == 20)
local ore = namespace.GetMerchantReputationRecord(248683)
assert(ore.verified and ore.requirementsVerified and #ore.requirements[1].alternatives == 2)
assert(ore.requirements[1].alternatives[1][1].itemID == 2770 and ore.requirements[1].alternatives[2][1].itemID == 2771)
local apprenticeIngots = namespace.GetMerchantReputationRecord(248703)
assert(apprenticeIngots.verified and apprenticeIngots.requirementsVerified and
    #apprenticeIngots.requirements[1].alternatives == 3 and apprenticeIngots.alternativeMode == "one_bundle",
    "the apprentice ingot crate has three mutually exclusive, verified fill bundles")
local ingotAlternatives = apprenticeIngots.requirements[1].alternatives
assert(ingotAlternatives[1][1].itemID == 2840 and ingotAlternatives[1][1].quantity == 20 and
    ingotAlternatives[2][1].itemID == 3576 and ingotAlternatives[2][1].quantity == 20 and
    ingotAlternatives[3][1].itemID == 2841 and ingotAlternatives[3][1].quantity == 10,
    "apprentice ingot alternatives preserve copper, tin and bronze bar quantities")
for _, itemID in ipairs({ 248686, 248687, 248688, 248689, 248690, 248691, 248692, 248694, 248706, 248708, 248709 }) do
    local crate = namespace.GetMerchantReputationRecord(itemID)
    assert(crate.verified and crate.requirementsVerified and #crate.requirements[1].alternatives > 1,
        "targeted Forever crate facts are individually verified with exclusive fill alternatives")
    assert(crate.confidence and crate.requirementSource)
end
local textileCrate = namespace.GetMerchantReputationRecord(248688)
assert(textileCrate.requirements[1].alternatives[3][1].itemID == 2319,
    "the Journeyman textile crate uses Medium Leather (item 2319), not Light Leather")
local journeymanEnchanting = namespace.GetMerchantReputationRecord(248689)
assert(journeymanEnchanting.requirements[1].alternatives[4][1].itemID == 11139,
    "the Journeyman curiosities crate has the specifically listed Large Glowing Shard option")
local expertOre = namespace.GetMerchantReputationRecord(248692)
assert(expertOre.requirements[1].alternatives[2][1].itemID == 3858,
    "the Expert Ore crate maps Mithril Ore to its item ID")
local expertIngots = namespace.GetMerchantReputationRecord(248709)
assert(expertIngots.requirements[1].alternatives[1][1].itemID == 3860,
    "the Expert Ingots crate maps Mithril Bar, not Mithril Ore")
assert(namespace.GetMerchantReputationItemName(248765) == "Nom français 248765",
    "French/localized names are sourced from the client API")
assert(namespace.GetMerchantReputationItemIcon(248765) == "icon-248765")

print("TestMerchantReputationData.lua: all assertions passed")
