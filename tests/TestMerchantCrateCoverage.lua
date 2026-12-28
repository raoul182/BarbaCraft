local namespace = {}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)

local expected = {
    [248682] = { 10, { {2447,20},{765,20},{2449,10},{785,10},{2450,10} }, "Apprentice" },
    [248683] = { 10, { {2770,20},{2771,20} }, "Apprentice" },
    [248684] = { 10, { {2589,40},{2318,20} }, "Apprentice" },
    [248685] = { 10, { {10940,20},{10939,4},{10978,6},{11084,2} }, "Apprentice" },
    [248686] = { 10, { {3820,10},{2453,10},{3355,10},{3369,10},{3356,10} }, "Journeyman" },
    [248687] = { 10, { {2775,10},{2772,20} }, "Journeyman" },
    [248688] = { 10, { {2592,20},{4306,40},{2319,20} }, "Journeyman" },
    [248689] = { 10, { {11083,20},{11082,4},{11138,6},{11139,2} }, "Journeyman" },
    [248690] = { 20, { {3357,20},{3818,10},{3821,10},{3358,10} }, "Expert" },
    [248691] = { 20, { {3819,10},{4625,10},{8831,20},{8836,10} }, "Expert" },
    [248692] = { 20, { {2776,10},{3858,20} }, "Expert" },
    [248693] = { 20, { {4338,40},{4234,20} }, "Expert" },
    [248694] = { 20, { {11137,20},{11135,4},{11177,6},{11178,2} }, "Expert" },
    [248695] = { 35, { {13464,10},{8838,20},{8839,10},{8845,10},{8846,10} }, "Artisan" },
    [248696] = { 35, { {13463,20},{13465,20},{13466,20},{13467,20} }, "Artisan" },
    [248697] = { 35, { {7911,10},{10620,20},{11370,20} }, "Artisan" },
    [248698] = { 35, { {14047,40},{4304,20},{8170,20} }, "Artisan" },
    [248699] = { 35, { {11176,20},{11175,4},{14343,6},{14344,2} }, "Artisan" },
    [248702] = { 10, { {4231,2},{2996,20} }, "Apprentice" },
    [248703] = { 10, { {2840,20},{3576,20},{2841,10} }, "Apprentice" },
    [248704] = { 10, { {4359,16},{4361,16},{4363,4} }, "Apprentice" },
    [248705] = { 10, { {2997,6},{4305,10},{4233,2} }, "Journeyman" },
    [248706] = { 10, { {2842,10},{3575,20} }, "Journeyman" },
    [248707] = { 10, { {4371,8},{4373,7},{4382,4},{10558,45} }, "Journeyman" },
    [248708] = { 20, { {4339,8},{8172,2} }, "Expert" },
    [248709] = { 20, { {3860,20},{3859,15},{3577,10} }, "Expert" },
    [248710] = { 20, { {4387,8},{10576,5},{10560,12},{10561,5} }, "Expert" },
    [248711] = { 35, { {14048,8},{15407,2} }, "Artisan" },
    [248712] = { 35, { {11371,2},{6037,10},{12359,20} }, "Artisan" },
    [248713] = { 35, { {15994,5},{18631,5},{16000,2} }, "Artisan" },
}

local count = 0
for itemID, expectedCrate in pairs(expected) do
    count = count + 1
    local record = namespace.GetMerchantReputationRecord(itemID)
    assert(record and record.verified == true and record.requirementsVerified == true,
        "every typed Forever crate is individually verified: " .. itemID)
    assert(record.requiredLevel == expectedCrate[1] and record.alternativeMode == "one_bundle",
        "level and one-of semantics match the Forever tooltip: " .. itemID)
    local alternatives = record.requirements[1].alternatives
    assert(#alternatives == #expectedCrate[2], "alternative count matches tooltip: " .. itemID)
    for index, pair in ipairs(expectedCrate[2]) do
        assert(#alternatives[index] == 1 and alternatives[index][1].itemID == pair[1] and
            alternatives[index][1].quantity == pair[2], "exact component ID and quantity: " .. itemID .. "/" .. index)
    end
    local rankIDs = record.filledVariantItemIDs
    assert(record.filledVariantRankVerified == true and record.filledVariantQualityVerified == false and
        #rankIDs == 3, "filled output rank is identified while quality is explicitly left uncertain")
    local expectedRank = expectedCrate[3]
    local rankIndex = ({ Apprentice = 1, Journeyman = 2, Expert = 3, Artisan = 4 })[expectedRank]
    assert(rankIDs[1] == 248764 + rankIndex and rankIDs[2] == 248769 + rankIndex and
        rankIDs[3] == 248774 + rankIndex, "all three same-rank sealed quality variants are linked")
end
assert(count == 30, "the complete typed-crate catalog contains 30 exact item IDs")

for itemID = 248765, 248779 do
    local sealed = namespace.GetMerchantReputationRecord(itemID)
    assert(sealed and sealed.verified and sealed.filledState == "sealed" and
        sealed.filledStateVerified == true and sealed.requirementsVerified == false and
        sealed.deliveryRecipient == "représentant commercial de votre faction")
    assert(sealed.individualRewards == nil and sealed.deliveryNPC == nil and sealed.deliveryLocation == nil,
        "a sealed crate has no invented materials, reward, or named delivery location")
end

print("TestMerchantCrateCoverage.lua: all assertions passed (30 typed crates, 15 sealed variants)")

