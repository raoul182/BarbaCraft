local namespace = {}
C_Item = {
    GetItemNameByID = function(itemID) return "Objet " .. tostring(itemID) end,
    GetItemIconByID = function() return "icon" end,
}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)
assert(loadfile("VerifiedRecipeDemands.lua"))("BarbaCraft", namespace)
assert(loadfile("DirectRecipeDemands.lua"))("BarbaCraft", namespace)
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputationPlanner.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputationCrafting.lua"))("BarbaCraft", namespace)

local callbackQueue = {}
C_Timer = { After = function(delay, callback)
    callbackQueue[#callbackQueue + 1] = { delay = delay, callback = callback }
end }
local bagSnapshot, bankSnapshot = { [248777] = 4 }, {}
local updates = 0
namespace.GetCarriedItemCounts = function() return bagSnapshot end
namespace.GetVerifiedBankItemCounts = function() return bankSnapshot end
namespace.MerchantReputationView = {
    frame = {},
    IsShown = function() return true end,
    SetEntries = function(self, entries, bags, bank)
        updates = updates + 1
        self.entries, self.bags, self.bank = entries, bags, bank
    end,
}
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
local availableCommissionEntries = namespace.BuildMerchantReputationOwnedEntries(
    { [264092] = 1, [8174] = 1 }, {})
local chapeauOrder
for _, entry in ipairs(availableCommissionEntries) do
    if entry.record.itemID == 264092 then chapeauOrder = entry; break end
end
assert(chapeauOrder and chapeauOrder.materialDemand.itemID == 8174 and chapeauOrder.materialDemand.quantity == 1 and
    chapeauOrder.preparationCount == 1 and chapeauOrder.materialReadyCount == 1 and
    namespace.GetMerchantReputationReadyCount(chapeauOrder.record, chapeauOrder) == 1,
    "the verified 264092 → 8174 → 10490 chain supplies both preparation and material-ready count from the same demand")
local bankCommissionEntries = namespace.BuildMerchantReputationOwnedEntries(
    { [264092] = 1 }, { [8174] = 1 })
local bankChapeauOrder
for _, entry in ipairs(bankCommissionEntries) do
    if entry.record.itemID == 264092 then bankChapeauOrder = entry; break end
end
assert(bankChapeauOrder and bankChapeauOrder.materialReadyCount == 1 and bankChapeauOrder.materialReadyFromBank == true,
    "verified-bank requested items count as physically prepared but remain flagged for retrieval")
local apprenticeEntries = namespace.BuildMerchantReputationOwnedEntries(
    { [248684] = 2, [2589] = 40 }, { [2318] = 20 })
assert(#apprenticeEntries == 1 and apprenticeEntries[1].preparationCount == 2 and
    apprenticeEntries[1].delivery.potentialCount == nil, "the live-owned entry separates confirmed filling from possible delivery")

local function ownedEntry(itemID, bagCount, bankCounts)
    local bags = bagCount ~= nil and { [itemID] = bagCount } or {}
    local entries = namespace.BuildMerchantReputationOwnedEntries(bags, bankCounts)
    for _, entry in ipairs(entries) do
        if entry.record.itemID == itemID then return entry end
    end
end

local one = ownedEntry(248777, 1, {})
assert(one and one.record.filledStateVerified and one.record.requirementsVerified == false)
assert(one.delivery.materialPotentialCount == 1 and one.delivery.potentialCount == nil and
    one.delivery.state == namespace.MerchantDeliveryState.UNKNOWN,
    "one sealed crate contributes material potential without asserting turn-in eligibility")

local four = ownedEntry(248777, 4, {})
assert(four.delivery.materialPotentialCount == 4,
    "material potential for a stack of sealed crates is bounded by the owned quantity")

local split = namespace.BuildMerchantReputationOwnedEntries({ [248777] = 2 }, { [248777] = 3 })
local splitEntry
for _, entry in ipairs(split) do if entry.record.itemID == 248777 then splitEntry = entry end end
assert(splitEntry and splitEntry.ownedKnown == 5 and splitEntry.delivery.materialPotentialCount == 5 and
    splitEntry.delivery.materialPotentialIsLowerBound == false,
    "two bag crates and three crates in a verified bank produce a potential of five")

local unknownBank = ownedEntry(248777, 2, nil)
assert(unknownBank and unknownBank.bankUnknown and unknownBank.ownedKnown == 2 and
    unknownBank.delivery.materialPotentialCount == 2 and unknownBank.delivery.materialPotentialIsLowerBound == true,
    "unknown bank inventory is preserved as unknown and bag count remains only a lower bound")
local bankOnly = namespace.BuildMerchantReputationOwnedEntries(nil, { [248777] = 3 })
local bankOnlySealed
for _, entry in ipairs(bankOnly) do if entry.record.itemID == 248777 then bankOnlySealed = entry end end
assert(bankOnlySealed and bankOnlySealed.bagsUnknown and bankOnlySealed.ownedKnown == 3 and
    bankOnlySealed.delivery.materialPotentialCount == 3 and bankOnlySealed.delivery.materialPotentialIsLowerBound,
    "verified-bank possession contributes to material potential while unknown bags prevent an eligibility claim")

local uncertainVariant = ownedEntry(248769, 2, {})
assert(uncertainVariant and uncertainVariant.record.filledStateVerified == true and
    uncertainVariant.record.sealedRank == "Elite" and uncertainVariant.preparationCount == nil and
    namespace.GetMerchantReputationReadyCount(uncertainVariant.record, uncertainVariant) == 2,
    "the formerly ambiguous elite sealed variant is recognized as filled without fill preparation")

local getLocalizedName = C_Item.GetItemNameByID
C_Item.GetItemNameByID = function() return "Caisse d’apprenti scellée" end
local sameNameRows = namespace.BuildMerchantReputationOwnedEntries({ [248765] = 1, [248770] = 1 }, {})
local sameNameIDs = {}
for _, entry in ipairs(sameNameRows) do sameNameIDs[entry.record.itemID] = true end
C_Item.GetItemNameByID = getLocalizedName
assert(sameNameIDs[248765] and sameNameIDs[248770] and #sameNameRows == 2,
    "two IDs with the same localized name remain separate owned records")

local writ = namespace.GetMerchantReputationRecord(264011)
assert(writ.requirementsVerified and writ.individualRewards == nil)
local writEntries = namespace.BuildMerchantReputationOwnedEntries({ [264011] = 1, [3391] = 1 }, {})
local writEntry
for _, entry in ipairs(writEntries) do if entry.record.itemID == 264011 then writEntry = entry end end
assert(writEntry and writEntry.delivery.materialPotentialCount == 1,
    "verified commission components can be planned even when reward data is absent")

local emptyCrate = ownedEntry(248686, 1, {})
local transformed = namespace.BuildMerchantReputationOwnedEntries({ [248777] = 1 }, {})
local sawUnfilled, sawSealed = false, false
for _, entry in ipairs(transformed) do
    if entry.record.itemID == 248686 then sawUnfilled = true end
    if entry.record.itemID == 248777 then sawSealed = true end
end
assert(emptyCrate and sawSealed and not sawUnfilled,
    "a fill-state transition replaces the no-longer-owned unfilled record with the sealed item")

local driver = drivers[1]
driver.OnEvent(driver, "BAG_UPDATE_DELAYED")
driver.OnEvent(driver, "QUEST_TURNED_IN")
driver.OnEvent(driver, "BANKFRAME_CLOSED")
assert(#callbackQueue == 1 and updates == 0,
    "coincident bag, delivery and bank events coalesce into one scheduled refresh")
callbackQueue[1].callback()
assert(updates == 1 and #namespace.MerchantReputationView.entries > 0,
    "the coalesced refresh reads the latest inventory snapshot")

bagSnapshot = { [248777] = 3 } -- partial pile turn-in
driver.OnEvent(driver, "BAG_UPDATE_DELAYED")
assert(#callbackQueue == 2)
callbackQueue[2].callback()
local remaining
for _, entry in ipairs(namespace.MerchantReputationView.entries) do
    if entry.record.itemID == 248777 then remaining = entry end
end
assert(remaining and remaining.ownedKnown == 3 and remaining.delivery.materialPotentialCount == 3,
    "partial delivery updates the owned count and material potential")

bagSnapshot = { [264011] = 1, [3391] = 1 }
driver.OnEvent(driver, "BAG_UPDATE_DELAYED")
callbackQueue[3].callback()
local writVisible = false
for _, entry in ipairs(namespace.MerchantReputationView.entries) do
    if entry.record.itemID == 264011 then writVisible = true end
end
assert(writVisible, "a commission held in bags is visible before turn-in")
bagSnapshot = { [3391] = 1 }
driver.OnEvent(driver, "QUEST_TURNED_IN")
driver.OnEvent(driver, "BAG_UPDATE_DELAYED")
assert(#callbackQueue == 4, "commission turn-in and bag change are coalesced")
callbackQueue[4].callback()
writVisible = false
for _, entry in ipairs(namespace.MerchantReputationView.entries) do
    if entry.record.itemID == 264011 then writVisible = true end
end
assert(not writVisible, "a delivered commission disappears after the updated bag snapshot")

bagSnapshot = {}
bankSnapshot = nil -- the last visible bag copy disappeared, but the bank is not verified
driver.OnEvent(driver, "BAG_UPDATE_DELAYED")
callbackQueue[5].callback()
assert(#namespace.MerchantReputationView.entries == 0 and namespace.MerchantReputationView.bank == nil,
    "disappearance from bags does not get misreported as an empty verified bank")

print("TestMerchantReputationAlpha9.lua: all assertions passed")
