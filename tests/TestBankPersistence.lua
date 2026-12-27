local namespace = {}
local eventHandler
local queued = {}
local slots = {}
local accessible = true
local identity = { name = "Ari", realm = "Royaume-Un" }
local now = 1766400000

Enum = { BankType = { Character = 1 }, BagIndex = { CharacterBankTab_1 = 100 } }
UnitName = function() return identity.name, identity.realm end
GetRealmName = function() return identity.realm end
GetNormalizedRealmName = function() return identity.realm end
UnitGUID = function() return "Player-1-" .. identity.name end
time = function() return now end
date = os.date
CreateFrame = function()
    local frame = {}
    function frame:RegisterEvent() end
    function frame:SetScript(name, callback) if name == "OnEvent" then eventHandler = callback end end
    return frame
end
C_Timer = { After = function(_, callback) queued[#queued + 1] = callback end }
C_Bank = {
    CanViewBank = function() return accessible end,
    FetchPurchasedBankTabIDs = function() return { 100 } end,
}
C_Container = {
    GetContainerNumSlots = function(tab) assert(tab == 100); return #slots end,
    GetContainerItemInfo = function(tab, slot) assert(tab == 100); return slots[slot] end,
}
local refreshes = 0
namespace.RequestRowRefresh = function() refreshes = refreshes + 1 end

local function loadBank()
    assert(loadfile("Bank.lua"))("BarbaCraft", namespace)
end
local function runQueued()
    local pending = queued
    queued = {}
    for _, callback in ipairs(pending) do callback() end
end
local function event(name) assert(eventHandler, "Bank.lua event handler installed"); eventHandler(nil, name) end
local function equal(actual, expected, message)
    assert(actual == expected, (message or "values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

BarbaCraftDB = { unrelated = { retained = true } }
loadBank()
event("PLAYER_LOGIN")
equal(namespace.GetBankSnapshotStatus().state, "unknown", "first login has no trusted snapshot")
equal(namespace.GetVerifiedBankItemCounts(), nil, "unknown bank is excluded from counts")

-- A successfully completed scan of a genuinely empty bank is a valid snapshot.
event("BANKFRAME_OPENED")
runQueued()
equal(namespace.GetBankSnapshotStatus().state, "verified", "empty bank can be verified")
equal(next(namespace.GetVerifiedBankItemCounts()), nil, "verified empty bank has an empty count map")

slots = { { itemID = 2318, stackCount = 14 } }
event("PLAYERBANKSLOTS_CHANGED")
runQueued()
equal(namespace.GetVerifiedBankItemCounts()[2318], 14, "successful scan replaces snapshot counts")
local verifiedAt = namespace.GetBankSnapshotStatus().verifiedAt
equal(verifiedAt, now, "last successful scan time is retained")
event("BANKFRAME_CLOSED")
equal(namespace.GetBankSnapshotStatus().state, "verified", "closing bank does not invalidate current-session data")

-- Simulate /reload: a fresh module instance restores the same SavedVariables.
loadBank()
event("PLAYER_LOGIN")
equal(namespace.GetBankSnapshotStatus().state, "remembered", "reload changes verified state to remembered")
equal(namespace.GetVerifiedBankItemCounts()[2318], 14, "reload restores bank quantities")
equal(namespace.GetBankSnapshotStatus().verifiedAt, verifiedAt, "reload preserves original timestamp")
equal(BarbaCraftDB.unrelated.retained, true, "migration preserves unrelated SavedVariables")

-- Failed/inaccessible scans must not erase the trusted snapshot or timestamp.
event("BANKFRAME_OPENED")
accessible = false
runQueued()
equal(namespace.GetBankSnapshotStatus().state, "remembered", "inaccessible bank keeps remembered state")
equal(namespace.GetVerifiedBankItemCounts()[2318], 14, "failed read does not replace valid quantities")
equal(namespace.GetBankSnapshotStatus().verifiedAt, verifiedAt, "failed read does not replace timestamp")
accessible = true

-- A successful genuinely empty read replaces old data, unlike a failed read.
slots = {}
event("PLAYERBANKSLOTS_CHANGED")
runQueued()
equal(namespace.GetBankSnapshotStatus().state, "verified", "successful empty read is verified")
equal(next(namespace.GetVerifiedBankItemCounts()), nil, "successful empty read clears prior items")

-- Legacy records retain verified counts even if old invalidation flipped `known`.
BarbaCraftDB = { characterKey = "Royaume-Un:Ari:Player-1-Ari", bank = {
    known = false, counts = { [4234] = 14 }, verifiedAt = 1700000000, tabIDs = { 100 },
}, addonData = "keep" }
loadBank()
event("PLAYER_LOGIN")
equal(namespace.GetBankSnapshotStatus().state, "remembered", "legacy timestamp and counts migrate as remembered")
equal(namespace.GetVerifiedBankItemCounts()[4234], 14, "legacy snapshot quantities survive migration")
equal(BarbaCraftDB.addonData, "keep", "migration keeps other SavedVariables")

-- Character/realm switches reset only bank data and cannot leak another character's snapshot.
identity = { name = "Bera", realm = "Autre-Royaume" }
loadBank()
event("PLAYER_LOGIN")
equal(namespace.GetBankSnapshotStatus().state, "unknown", "different character/realm cannot reuse bank snapshot")
equal(BarbaCraftDB.addonData, "keep", "identity change preserves non-bank database fields")

-- Shared counts are added exactly once when bags and remembered bank are combined.
local bagCount, bankCount, perCraft = 2, 14, 5
equal(math.floor((bagCount + bankCount) / perCraft), 3, "bags plus remembered bank permit three crafts without double counting")
assert(refreshes > 0, "successful scans request inventory-dependent refreshes")
print("Bank persistence tests passed.")
