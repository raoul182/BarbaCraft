local _, NS = ...

-- Enabled by default only on the Forever build whose account collection API
-- behavior was confirmed in game. Collection state is never inferred from a
-- character's armour type, item name or visual similarity.
local enabled, driver = false, nil
local cache, pending = {}, {}
local cacheSize = 0
local atlas = "lootroll-rollicon-yourolled-transmog"
local events = {
    "TRANSMOG_COLLECTION_UPDATED", "TRANSMOG_COLLECTION_SOURCE_ADDED",
    "TRANSMOG_COLLECTION_SOURCE_REMOVED", "TRANSMOG_COLLECTION_ITEM_UPDATE",
    "TRANSMOG_SOURCE_COLLECTABILITY_UPDATE", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT",
}
local function clearCache()
    cache, cacheSize = {}, 0
end
local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end
local function integer(value)
    return readable(value) and type(value) == "number" and value > 0 and value < math.huge and value == math.floor(value)
end

local function compatible()
    if type(GetBuildInfo) ~= "function" then return false end
    local version, build = GetBuildInfo()
    return version == "1.60.1" and tostring(build) == "71619"
end

local function evaluate(itemInfo)
    local api = C_TransmogCollection
    if not api or type(api.GetItemInfo) ~= "function" or
        type(api.GetAppearanceInfoBySource) ~= "function" or type(api.AccountCanCollectSource) ~= "function" then return nil end
    local appearanceID, sourceID = api.GetItemInfo(itemInfo)
    if not integer(appearanceID) or not integer(sourceID) then return nil end
    local info = api.GetAppearanceInfoBySource(sourceID)
    if not readable(info) or type(info) ~= "table" or not integer(info.appearanceID) or info.appearanceID ~= appearanceID then return nil end
    local flags = { "appearanceIsCollected", "sourceIsCollected", "sourceIsCollectedPermanent", "sourceIsCollectedConditional" }
    for _, key in ipairs(flags) do
        if not readable(info[key]) or type(info[key]) ~= "boolean" then return nil end
    end
    -- Appearance ownership is the account-level answer. A different source
    -- can unlock the same visual, so its individual collected bit is secondary.
    if info.appearanceIsCollected then return "collected" end
    -- A collected source also suppresses a false missing marker if Forever
    -- returns an older or partially refreshed appearance bit.
    for _, key in ipairs(flags) do
        if key ~= "appearanceIsCollected" and info[key] then return "collected" end
    end
    if not readable(info.sourceIsKnown) or info.sourceIsKnown ~= true then return nil end
    local hasItemData, canCollect = api.AccountCanCollectSource(sourceID)
    if not readable(hasItemData) or not readable(canCollect) or hasItemData ~= true then return nil end
    if canCollect == false then return "not_collectable" end
    if canCollect ~= true then return nil end
    -- appearanceIsUsable and restrictions on the current character are
    -- intentionally NOT criteria for account collection.
    return "missing"
end

function NS.GetRecipeAppearanceState(recipeID, itemID)
    if not enabled or not compatible() or not integer(recipeID) or not integer(itemID) then return nil end
    local itemInfo = itemID
    if C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeOutputItemData) == "function" then
        local ok, output = pcall(C_TradeSkillUI.GetRecipeOutputItemData, recipeID)
        if not ok or not readable(output) then return nil end
        if type(output) == "table" and not readable(output.hyperlink) then return nil end
        if type(output) == "table" and type(output.hyperlink) == "string" then
            -- Accept only the exact expected item; do not silently substitute
            -- a different output or an ambiguous item variant.
            if tonumber(output.hyperlink:match("item:(%d+)")) ~= itemID then return nil end
            itemInfo = output.hyperlink
        end
    end
    local cached = cache[itemInfo]
    if cached ~= nil then return cached end
    local ok, state = pcall(evaluate, itemInfo)
    if not ok then return nil end -- protected/secret/unsupported: no assertion
    if state then
        if cacheSize >= 128 then clearCache() end
        cache[itemInfo], cacheSize = state, cacheSize + 1
    elseif pending[itemID] == nil and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        pending[itemID] = true
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
    return state
end

function NS.GetTransmogMarkerAtlas()
    if not enabled or not C_Texture or type(C_Texture.GetAtlasInfo) ~= "function" then return nil end
    local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
    if ok and readable(info) and type(info) == "table" then return atlas end
end

function NS.SetTransmogExperimentalEnabled(value)
    if value ~= true then
        enabled = false
        if driver then driver:UnregisterAllEvents() end
    else
        if not compatible() or type(CreateFrame) ~= "function" then return false end
        if not driver then
            driver = CreateFrame("Frame")
            driver:SetScript("OnEvent", function(_, event, itemID)
                if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
                    if not integer(itemID) or pending[itemID] ~= true then return end
                    pending[itemID] = false
                else
                    pending = {}
                end
                clearCache()
                -- Existing coalescing path; don't rebuild Blizzard frames.
                if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
            end)
        end
        driver:UnregisterAllEvents()
        for _, event in ipairs(events) do
            local ok, registered = pcall(driver.RegisterEvent, driver, event)
            if not ok or registered == false then
                driver:UnregisterAllEvents()
                enabled = false
                clearCache()
                if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
                return false
            end
        end
        enabled = true
    end
    clearCache()
    pending = {}
    if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
    return true
end

-- A manual switch remains available for diagnosis; no enabled setting is
-- persisted in character SavedVariables.
if type(SlashCmdList) == "table" then
    SLASH_BARBACRAFTTRANSMOG1 = "/barbacrafttransmog"
    SlashCmdList.BARBACRAFTTRANSMOG = function(message)
        if message == "on" then
            if NS.SetTransmogExperimentalEnabled(true) then
                print("BarbaCraft : transmogrification expérimentale activée pour cette session.")
            else
                print("BarbaCraft : transmogrification indisponible sur ce client.")
            end
        elseif message == "off" then
            NS.SetTransmogExperimentalEnabled(false)
            print("BarbaCraft : transmogrification expérimentale désactivée.")
        else
            print("BarbaCraft : /barbacrafttransmog on ou off (expérimental).")
        end
    end
end

-- The 71619 account-wide behavior was confirmed on characters of both
-- factions. Other builds remain disabled until independently verified.
if compatible() then NS.SetTransmogExperimentalEnabled(true) end
