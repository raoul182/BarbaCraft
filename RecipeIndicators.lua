local _, NS = ...

local ICON_SIZE, ICON_GAP = NS.MerchantMarkerSize, NS.MerchantMarkerGap
local demandByOutput = {}
local recipeOutputCache = {}
local activeMarker, markerTooltip
local rawMaterialCache = {}

local RAW_MATERIAL_SUBCLASSES = { [6] = true, [7] = true, [8] = true, [9] = true }
-- These base leathers remain materials even when a conversion produces them.
local BASE_LEATHER = { [2318] = true, [2319] = true, [4234] = true, [4304] = true, [8170] = true }
-- These cured hides are explicitly treated as common leather materials in
-- the quest/reagent catalog even though they are themselves crafted outputs.
local TRANSFORMED_LEATHER = { [4231] = true, [4233] = true, [4236] = true, [8167] = true, [15407] = true }
local craftedOutputCache

local function knownCraftedOutput(itemID)
    if not craftedOutputCache then
        craftedOutputCache = {}
        local function addRecipes(professions)
            for _, profession in pairs(professions or {}) do
                for _, recipe in pairs(profession.recipes or {}) do
                    if type(recipe.outputItemID) == "number" and recipe.outputItemID > 0 then
                        craftedOutputCache[recipe.outputItemID] = true
                    end
                end
            end
        end
        local catalog = NS.RecipeCatalog
        addRecipes(catalog and catalog.professions)
        local snapshot = NS.GetComponentUtilitySnapshot and NS.GetComponentUtilitySnapshot()
        addRecipes(snapshot and snapshot.professions)
    end
    return craftedOutputCache[itemID] == true
end

local function isCommonRawMaterial(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return false end
    if BASE_LEATHER[itemID] then return true end
    if not C_Item then return false end
    local cached = rawMaterialCache[itemID]
    if cached ~= nil then return cached end
    local classID, subclassID
    if type(C_Item.GetItemInfoInstant) == "function" then
        local values = { C_Item.GetItemInfoInstant(itemID) }
        if type(values[1]) == "table" then
            classID = values[1].classID or values[1].itemClassID
            subclassID = values[1].subClassID or values[1].subclassID or values[1].itemSubClassID
        else
            classID, subclassID = values[6], values[7]
        end
    end
    if classID ~= 7 or not RAW_MATERIAL_SUBCLASSES[subclassID] then return false end
    if knownCraftedOutput(itemID) and not TRANSFORMED_LEATHER[itemID] then
        rawMaterialCache[itemID] = false
        return false
    end
    if type(C_Item.GetItemInfo) ~= "function" then return false end
    local values = { C_Item.GetItemInfo(itemID) }
    local isCraftingReagent
    if type(values[1]) == "table" then
        isCraftingReagent = values[1].isCraftingReagent
    else
        isCraftingReagent = values[17]
    end
    if type(isCraftingReagent) ~= "boolean" then return false end
    rawMaterialCache[itemID] = isCraftingReagent
    return isCraftingReagent
end

local directDemands = NS.GetVerifiedDirectRecipeDemands()
for kind, byItem in pairs(directDemands) do
    for itemID in pairs(byItem) do
        local entry = demandByOutput[itemID] or {}
        entry[kind] = true
        demandByOutput[itemID] = entry
    end
end
local function outputItemID(recipeID)
    if type(recipeID) ~= "number" or recipeID <= 0 then return nil end
    local cached = recipeOutputCache[recipeID]
    if cached ~= nil then return cached ~= false and cached or nil end
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" or
        type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
        return nil
    end
    local infoOK, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    local schematicOK, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    local itemID = infoOK and type(info) == "table" and info.outputItemID or nil
    if not itemID and schematicOK and type(schematic) == "table" then itemID = schematic.outputItemID end
    if type(itemID) ~= "number" or itemID <= 0 then
        return nil
    end
    recipeOutputCache[recipeID] = itemID
    return itemID
end

function NS.InvalidateRecipeDemandRecipeCache()
    recipeOutputCache = {}
    craftedOutputCache = nil
    rawMaterialCache = {}
    if NS.InvalidateRecipeCampStationRequirements then NS.InvalidateRecipeCampStationRequirements() end
end

function NS.GetRecipeDemandIndicators(recipeID)
    local itemID = outputItemID(recipeID)
    if not itemID then return nil end
    local demand = demandByOutput[itemID]
    local transmogAtlas
    if NS.GetRecipeAppearanceState and NS.GetTransmogMarkerAtlas and
        NS.GetRecipeAppearanceState(recipeID, itemID) == "missing" then
        transmogAtlas = NS.GetTransmogMarkerAtlas()
    end
    if not demand and not transmogAtlas then return nil end
    demand = demand or {}
    return {
        transmog = transmogAtlas ~= nil,
        transmogAtlas = transmogAtlas,
        outputItemID = itemID,
        quest = demand.quest == true,
        commission = demand.commission == true,
        crate = demand.crate == true,
    }
end

local markerKinds = { "quest", "commission", "crate", "transmog" }
-- Original object textures from the Forever client. Their baked backgrounds
-- stay visible until a faithful transparent version is available.
local recipeIcons = { commission = 134327, crate = 236994 }
local itemNameRequests = {}

local function requestedItems(marker)
    local kind = marker.kind
    local field = kind == "commission" and "commissionItemID" or "crateItemID"
    local rows = directDemands[kind][marker.__BarbaCraftDemandItemID]
    local items, seen = {}, {}
    for _, row in ipairs(rows or {}) do
        local id = row[field]
        if not seen[id] then
            items[#items + 1] = id
            seen[id] = true
        end
    end
    table.sort(items)
    return items
end

local function localizedItemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if type(name) == "string" and name ~= "" then return name end
    if itemNameRequests[itemID] == false then return nil end
    if not itemNameRequests[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
        itemNameRequests[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return nil
end

local function itemPossessionState(itemID)
    if type(NS.GetCommissionPossessionState) == "function" then
        return NS.GetCommissionPossessionState(itemID)
    end
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    if type(bags) == "table" and (bags[itemID] or 0) > 0 or
        type(bank) == "table" and (bank[itemID] or 0) > 0 then return "owned" end
    if type(bags) == "table" and type(bank) == "table" then return "absent" end
    return "unknown"
end

local function renderMarkerTooltip(marker)
    if not markerTooltip then
        markerTooltip = CreateFrame("GameTooltip", "BarbaCraftRecipeDemandTooltip", UIParent, "GameTooltipTemplate")
    end
    if marker.kind == "quest" then
        NS.ShowComponentQuestMarkerTooltip(markerTooltip, marker, marker.__BarbaCraftDemandItemID)
        return
    end
    if marker.kind == "transmog" then
        markerTooltip:SetOwner(marker, "ANCHOR_RIGHT")
        markerTooltip:SetText("Transmogrification", 1, 0.82, 0)
        markerTooltip:AddLine("Apparence manquante dans votre collection", 1, 1, 1, true)
        markerTooltip:Show()
        return
    end
    if marker.kind == "station" then
        markerTooltip:SetOwner(marker, "ANCHOR_RIGHT")
        markerTooltip:SetText(("Requiert : %s"):format(marker.station.name), 1, 0.82, 0, 1, true)
        markerTooltip:Show()
        return
    end

    markerTooltip:SetOwner(marker, "ANCHOR_RIGHT")
    markerTooltip:ClearLines()
    local owned = {}
    for _, itemID in ipairs(requestedItems(marker)) do
        local name = localizedItemName(itemID)
        if itemPossessionState(itemID) == "owned" then owned[#owned + 1] = itemID end
        if name then markerTooltip:AddLine(name, 1, 1, 1, true) end
    end
    marker:SetMouseClickEnabled(#owned > 0)
    if markerTooltip:NumLines() > 0 then markerTooltip:Show() else markerTooltip:Hide() end
end

local function hideMarkerTooltip(marker)
    if activeMarker ~= marker then return end
    activeMarker = nil
    markerTooltip:Hide()
    marker:SetMouseClickEnabled(false)
end

local function navigateMerchantDemand(marker)
    if activeMarker ~= marker or not NS.NavigateToMerchantReputationItem then return end
    local owned = {}
    local recipeOutput = marker.__BarbaCraftDemandItemID
    for _, id in ipairs(requestedItems(marker)) do
        if itemPossessionState(id) == "owned" then owned[#owned + 1] = id end
    end
    if #owned == 1 then
        NS.NavigateToMerchantReputationItem(owned[1])
    elseif #owned > 1 and MenuUtil and type(MenuUtil.CreateContextMenu) == "function" then
        MenuUtil.CreateContextMenu(marker, function(_, menu)
            for _, id in ipairs(owned) do
                local merchantItemID = id
                local name = localizedItemName(merchantItemID) or
                    ((marker.kind == "crate" and "Caisse nº %d" or "Commission nº %d"):format(merchantItemID))
                menu:CreateButton(name, function()
                    if marker.__BarbaCraftDemandItemID == recipeOutput and marker:IsVisible() and
                        itemPossessionState(merchantItemID) == "owned" then
                        NS.NavigateToMerchantReputationItem(merchantItemID)
                    end
                end)
            end
        end)
    end
end

local nameDriver = CreateFrame("Frame")
nameDriver:RegisterEvent("GET_ITEM_INFO_RECEIVED")
nameDriver:RegisterEvent("PLAYER_LEVEL_UP")
nameDriver:SetScript("OnEvent", function(_, event, itemID)
    local marker = activeMarker
    if event == "GET_ITEM_INFO_RECEIVED" then
        if itemNameRequests[itemID] ~= true then return end
        -- Re-read the localized name, even if a previous request failed.
        itemNameRequests[itemID] = false
        if not marker or marker.kind == "quest" or marker.kind == "station" or marker.kind == "transmog" then return end
        for _, id in ipairs(requestedItems(marker)) do
            if itemID == id then renderMarkerTooltip(marker); break end
        end
    elseif marker and marker.kind == "quest" then
        renderMarkerTooltip(marker)
    end
end)

local function markerSizeForRow(row, kind)
    local size = ICON_SIZE
    if kind == "transmog" then
        size = ICON_SIZE * 1.5
        local rowHeight = row and type(row.GetHeight) == "function" and row:GetHeight() or nil
        if type(rowHeight) == "number" and rowHeight > 0 then size = math.min(size, rowHeight) end
    end
    return size
end

local function createIndicator(row, kind)
    local marker = CreateFrame("Button", nil, row)
    marker.kind = kind
    local markerSize = markerSizeForRow(row, kind)
    marker:SetSize(markerSize, markerSize)
    local texture = marker:CreateTexture(nil, "ARTWORK")
    marker.artwork = texture
    texture:SetAllPoints()
    if kind == "quest" then
        NS.SetMerchantMarkerTexture(texture, kind)
    elseif recipeIcons[kind] then
        texture:SetTexture(recipeIcons[kind])
    end
    marker:SetScript("OnEnter", function(self)
        if activeMarker and activeMarker ~= self then hideMarkerTooltip(activeMarker) end
        activeMarker = self
        renderMarkerTooltip(self)
    end)
    marker:SetScript("OnLeave", hideMarkerTooltip)
    marker:SetScript("OnHide", hideMarkerTooltip)
    if kind == "commission" or kind == "crate" then
        marker:RegisterForClicks("LeftButtonUp")
        marker:SetScript("OnClick", navigateMerchantDemand)
    end
    marker:SetMouseMotionEnabled(true)
    marker:SetMouseClickEnabled(false)
    return marker
end

function NS.RefreshRecipeDemandIndicators(row, recipeID)
    if not row or not row.Label then return end
    local demand = NS.GetRecipeDemandIndicators and NS.GetRecipeDemandIndicators(recipeID) or nil
    -- Keep ingredient products in the tooltip index, but don't add recipe-list
    -- demand markers to raw leather, herbs, ore/stone, fish, or meat outputs.
    if demand and isCommonRawMaterial(demand.outputItemID) then
        demand.quest, demand.commission = false, false
    end
    local markers = row.__BarbaCraftDemandMarkers or {}
    row.__BarbaCraftDemandMarkers = markers
    local count = 0
    for _, kind in ipairs(markerKinds) do
        local marker = markers[kind]
        if demand and demand[kind] then
            if not marker then
                marker = createIndicator(row, kind)
                markers[kind] = marker
            end
            marker.__BarbaCraftDemandItemID = demand.outputItemID
            local markerSize = markerSizeForRow(row, kind)
            marker:SetSize(markerSize, markerSize)
            if kind == "transmog" then marker.artwork:SetAtlas(demand.transmogAtlas, false) end
            marker:Show()
            if activeMarker == marker then renderMarkerTooltip(marker) end
            count = count + 1
        elseif marker then
            marker.__BarbaCraftDemandItemID = nil
            marker:Hide()
        end
    end
    local stations = NS.GetRecipeCampStationRequirements and NS.GetRecipeCampStationRequirements(recipeID) or {}
    local stationMarkers = row.__BarbaCraftStationMarkers or {}
    row.__BarbaCraftStationMarkers = stationMarkers
    for i, station in ipairs(stations) do
        local marker = stationMarkers[i]
        if not marker then
            marker = createIndicator(row, "station")
            stationMarkers[i] = marker
        end
        marker.station = station
        local markerSize = markerSizeForRow(row, "station")
        marker:SetSize(markerSize, markerSize)
        marker.artwork:SetTexture(station.icon)
        marker:Show()
        if activeMarker == marker then renderMarkerTooltip(marker) end
    end
    for i = #stations + 1, #stationMarkers do
        stationMarkers[i]:Hide()
        stationMarkers[i].station = nil
    end
    local reservedWidth = 0
    for _, kind in ipairs(markerKinds) do
        local marker = markers[kind]
        if marker and marker:IsShown() then reservedWidth = reservedWidth + marker:GetWidth() + ICON_GAP end
    end
    for _, marker in ipairs(stationMarkers) do
        if marker:IsShown() then reservedWidth = reservedWidth + marker:GetWidth() + ICON_GAP end
    end
    row.__BarbaCraftIndicatorReserve = reservedWidth
end

function NS.LayoutRecipeDemandIndicators(row)
    if not row or not row.Label or not row.GetWidth then return end
    local anchor = row.Label
    if row.Count and row.Count.IsShown and row.Count:IsShown() then anchor = row.Count end
    for _, marker in ipairs(row.__BarbaCraftStationMarkers or {}) do
        if marker:IsShown() then
            marker:ClearAllPoints()
            marker:SetPoint("LEFT", anchor, "RIGHT", ICON_GAP, 0)
            anchor = marker
        end
    end

    local markers = row.__BarbaCraftDemandMarkers
    if not markers then return end
    anchor = row
    local point = "RIGHT"
    if row.LockedIcon and row.LockedIcon:IsShown() then
        anchor, point = row.LockedIcon, "LEFT"
    end
    for i = #markerKinds, 1, -1 do
        local marker = markers[markerKinds[i]]
        if marker and marker:IsShown() then
            marker:ClearAllPoints()
            marker:SetPoint("RIGHT", anchor, point, -ICON_GAP, 0)
            anchor, point = marker, "LEFT"
        end
    end
end

