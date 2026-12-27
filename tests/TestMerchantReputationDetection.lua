local namespace = {
    MerchantReputationData = { catalogVerified = true, recordsByItemID = {} },
}
namespace.MerchantDeliveryState = { UNKNOWN = "unknown" }
namespace.GetMerchantReputationRecords = function()
    return {
        { itemID = 101, name = "Commande test", category = "orders", verified = true, deliveryCap = 1 },
        { itemID = 202, name = "Caisse test", category = "crates", verified = true, deliveryCap = 1 },
    }
end
namespace.EvaluateMerchantDelivery = function(_, facts)
    return { state = "unknown" }
end

local drivers = {}
CreateFrame = function()
    local frame = { events = {} }
    function frame:RegisterEvent(event) self.events[#self.events + 1] = event end
    function frame:SetScript(name, callback) self[name] = callback end
    drivers[#drivers + 1] = frame
    return frame
end

assert(loadfile("MerchantCategories.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputation.lua"))("BarbaCraft", namespace)
local eventSet = {}
for _, event in ipairs(drivers[1].events) do eventSet[event] = true end
assert(eventSet.BAG_UPDATE_DELAYED and eventSet.BANKFRAME_OPENED and eventSet.BANKFRAME_CLOSED and eventSet.PLAYERBANKSLOTS_CHANGED,
    "bag and bank changes trigger automatic data refreshes")

local bagOnly = namespace.BuildMerchantReputationOwnedEntries({ [101] = 2 }, nil)
assert(#bagOnly == 1 and bagOnly[1].record.itemID == 101,
    "only positively owned verified records are listed")
assert(bagOnly[1].ownedKnown == 2 and bagOnly[1].bankUnknown,
    "bag ownership is detected while the bank remains unknown")
assert(bagOnly[1].delivery.state == "unknown",
    "unknown delivery requirements are not classified as impossible")

local bankOnly = namespace.BuildMerchantReputationOwnedEntries(nil, { [202] = 3 })
assert(#bankOnly == 1 and bankOnly[1].record.itemID == 202,
    "verified bank ownership is detected while bags are unavailable")
assert(bankOnly[1].ownedKnown == 3 and bankOnly[1].bagsUnknown,
    "known bank quantity remains available without assuming bag count zero")

local empty = namespace.BuildMerchantReputationOwnedEntries({}, {})
assert(#empty == 0, "records with known zero ownership are excluded")

local unknownBoth = namespace.BuildMerchantReputationOwnedEntries(nil, nil)
assert(#unknownBoth == 0, "unknown sources do not falsely assert an owned item")

print("TestMerchantReputationDetection.lua: all assertions passed")
