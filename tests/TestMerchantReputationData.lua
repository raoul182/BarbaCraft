local namespace = {}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)

assert(namespace.MerchantReputationData.verifiedForBuild == "1.60.1.71346")
assert(namespace.MerchantReputationData.catalogVerified == false)
assert(next(namespace.MerchantReputationData.recordsByItemID) == nil,
    "unverified production catalog must remain empty")
assert(namespace.GetMerchantReputationRecord(248682) == nil,
    "candidate third-party item IDs are not treated as verified production records")
assert(#namespace.GetMerchantReputationRecords() == 0)

namespace.MerchantReputationData.recordsByItemID[500001] = {
    itemID = 500001, name = "Test validé", category = "orders", verified = true,
}
assert(namespace.GetMerchantReputationRecord(500001).name == "Test validé")
assert(#namespace.GetMerchantReputationRecords() == 1)

print("TestMerchantReputationData.lua: all assertions passed")
