local NS = {}
local requests, reads, refreshes, registered = 0, 0, 0, {}
local frame
GetBuildInfo = function() return "1.60.1", "71619" end
CreateFrame = function()
    frame = {
        RegisterEvent = function(_, event) registered[event] = true end,
        UnregisterAllEvents = function() registered = {} end,
        SetScript = function(self, _, handler) self.handler = handler end,
    }
    return frame
end
NS.RequestRowRefresh = function(native) assert(native == false); refreshes = refreshes + 1 end
C_Texture = { GetAtlasInfo = function() return {} end }
local info
local function resetInfo()
    info = { appearanceID = 122055, appearanceIsCollected = false,
        sourceIsCollected = false, sourceIsCollectedPermanent = false,
        sourceIsCollectedConditional = false, sourceIsKnown = true,
        appearanceIsUsable = false }
end
resetInfo()
local hasData, accountCanCollect = true, true
local secret = {}
issecretvalue = function(value) return value == secret end
C_TransmogCollection = {
    GetItemInfo = function(item)
        reads = reads + 1
        if item == 1 or item == 2 or item == "item:1:0" then return 122055, 200 + (item == 2 and 2 or 1) end
    end,
    GetAppearanceInfoBySource = function() return info end,
    AccountCanCollectSource = function() return hasData, accountCanCollect end,
}
C_TradeSkillUI = { GetRecipeOutputItemData = function(recipeID)
    if recipeID == 10 then return { hyperlink = "item:1:0" } end
    if recipeID == 99 then return { hyperlink = "item:2:0" } end
end }
C_Item = { RequestLoadItemDataByID = function() requests = requests + 1 end }
assert(loadfile("TransmogCollection.lua"))("BarbaCraft", NS)
assert(frame and registered.TRANSMOG_COLLECTION_UPDATED and registered.TRANSMOG_COLLECTION_SOURCE_ADDED,
    "the verified Forever build enables the account collection observer on login")
assert(NS.GetRecipeAppearanceState(10, 1) == "missing" and reads == 1,
    "the verified build is enabled by default without an opt-in command")
assert(NS.SetTransmogExperimentalEnabled(true) and registered.TRANSMOG_COLLECTION_UPDATED and
    registered.TRANSMOG_COLLECTION_SOURCE_ADDED and registered.GET_ITEM_INFO_RECEIVED)
reads = 0
assert(NS.GetRecipeAppearanceState(10, 1) == "missing" and NS.GetTransmogMarkerAtlas())
assert(NS.GetRecipeAppearanceState(10, 1) == "missing" and reads == 1, "resolved link is cached")
assert(NS.GetRecipeAppearanceState(99, 1) == nil, "wrong output variant must not be used")
info.appearanceIsCollected = true
info.sourceIsCollected = false
frame.handler(frame, "TRANSMOG_COLLECTION_SOURCE_ADDED", 202)
assert(NS.GetRecipeAppearanceState(10, 1) == "collected" and NS.GetRecipeAppearanceState(11, 2) == "collected",
    "a collected shared appearance suppresses the marker even when this item's source is not collected")
resetInfo(); info.sourceIsCollectedConditional = true
frame.handler(frame, "TRANSMOG_COLLECTION_UPDATED")
assert(NS.GetRecipeAppearanceState(10, 1) == "collected", "conditional source suppresses marker")
resetInfo(); info.appearanceIsCollected = secret
frame.handler(frame, "TRANSMOG_COLLECTION_UPDATED")
assert(NS.GetRecipeAppearanceState(10, 1) == nil, "secret value stays unknown")
local before = requests
NS.GetRecipeAppearanceState(10, 1)
assert(requests == before, "no repeated request while pending")
frame.handler(frame, "GET_ITEM_INFO_RECEIVED", 1)
NS.GetRecipeAppearanceState(10, 1)
assert(requests == before, "failed/incomplete item load does not enter a retry loop")
resetInfo(); hasData = false
frame.handler(frame, "TRANSMOG_COLLECTION_ITEM_UPDATE")
assert(NS.GetRecipeAppearanceState(10, 1) == nil)
hasData, accountCanCollect = true, false
frame.handler(frame, "TRANSMOG_SOURCE_COLLECTABILITY_UPDATE")
assert(NS.GetRecipeAppearanceState(10, 1) == "not_collectable")
accountCanCollect = true
C_TransmogCollection.GetAppearanceInfoBySource = function() error("protected") end
frame.handler(frame, "TRANSMOG_COLLECTION_UPDATED")
assert(NS.GetRecipeAppearanceState(10, 1) == nil, "API error never displays a false marker")
assert(NS.SetTransmogExperimentalEnabled(false) and next(registered) == nil)
assert(NS.GetRecipeAppearanceState(10, 1) == nil and NS.GetTransmogMarkerAtlas() == nil)
GetBuildInfo = function() return "1.60.1", "71620" end
assert(not NS.SetTransmogExperimentalEnabled(true), "unverified build does not enable")
local unsupportedNS = {}
assert(loadfile("TransmogCollection.lua"))("BarbaCraft", unsupportedNS)
assert(not registered.TRANSMOG_COLLECTION_UPDATED and unsupportedNS.GetRecipeAppearanceState(10, 1) == nil,
    "an unverified client build remains disabled by default")
print("TestTransmogCollection.lua: all assertions passed")
