local _, NS = ...

-- This is a deliberately small, location-scoped observation set. The public
-- Forever record is one Stormwind fishing spot, not a universal pool table.
local observations = {
    [35591] = {
        mapID = 84,
        itemIDs = { 6289, 6308, 6291 },
        location = "Hurlevent",
    },
}

local pendingItems = {}
local itemRequested = {}
local tooltipStates = setmetatable({}, { __mode = "k" })
local observationSourceText = "Présence observée en jeu à Hurlevent; fréquence non établie."

local function getCurrentMapID()
    if not C_Map or type(C_Map.GetBestMapForUnit) ~= "function" then return nil end
    return C_Map.GetBestMapForUnit("player")
end

local function currentObjectID(tooltip)
    if not tooltip or type(tooltip.GetTooltipData) ~= "function" then return nil end
    local data = tooltip:GetTooltipData()
    if type(data) ~= "table" or data.type ~= Enum.TooltipDataType.Object then return nil end
    return type(data.id) == "number" and data.id or nil
end

local function addSourceNote(tooltip, state)
    if state.sourceShown then return end
    state.sourceShown = true
    tooltip:AddLine(observationSourceText, 0.72, 0.72, 0.72, true)
    tooltip:Show()
end

local function queuePendingItem(itemID, tooltip, state)
    local entries = pendingItems[itemID]
    if not entries then
        entries = {}
        pendingItems[itemID] = entries
    end
    for _, entry in ipairs(entries) do
        if entry.tooltip == tooltip and entry.objectID == state.objectID and entry.state == state then return end
    end
    entries[#entries + 1] = { tooltip = tooltip, objectID = state.objectID, state = state }
end

local function addItemName(tooltip, itemID, state)
    if state.shownItems[itemID] then return true end
    local name = C_Item and type(C_Item.GetItemNameByID) == "function" and C_Item.GetItemNameByID(itemID)
    if type(name) ~= "string" or name == "" then
        if not itemRequested[itemID] and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
            itemRequested[itemID] = true
            C_Item.RequestLoadItemDataByID(itemID)
        end
        queuePendingItem(itemID, tooltip, state)
        return false
    end
    state.shownItems[itemID] = true
    tooltip:AddLine(name, 0.95, 0.95, 0.95, true)
    addSourceNote(tooltip, state)
    return true
end

function NS.GetVerifiedFishingCatchObservation(objectID, mapID)
    local observation = observations[objectID]
    if not observation or mapID ~= observation.mapID then return nil end
    return observation
end

local function addObservedCatches(tooltip, data)
    if type(data) ~= "table" or type(data.id) ~= "number" or
        data.type ~= Enum.TooltipDataType.Object then return end
    local observation = NS.GetVerifiedFishingCatchObservation(data.id, getCurrentMapID())
    if not observation then return end

    local state = tooltipStates[tooltip]
    if not state or state.objectID ~= data.id then
        state = { objectID = data.id, shownItems = {}, sourceShown = false }
        tooltipStates[tooltip] = state
    end
    for _, itemID in ipairs(observation.itemIDs) do addItemName(tooltip, itemID, state) end
end

if TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function" and
    Enum and Enum.TooltipDataType and Enum.TooltipDataType.Object ~= nil then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, addObservedCatches)
end

local itemEvents = CreateFrame("Frame")
itemEvents:RegisterEvent("GET_ITEM_INFO_RECEIVED")
itemEvents:SetScript("OnEvent", function(_, _, itemID, success)
    if not success or not pendingItems[itemID] then return end
    local pending = pendingItems[itemID]
    pendingItems[itemID] = nil
    for _, entry in ipairs(pending) do
        local tooltip = entry.tooltip
        local observation = observations[entry.objectID]
        if observation and tooltip and tooltipStates[tooltip] == entry.state and
            entry.state.objectID == entry.objectID and currentObjectID(tooltip) == entry.objectID and
            getCurrentMapID() == observation.mapID then
            addItemName(tooltip, itemID, entry.state)
        end
    end
end)
