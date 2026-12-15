local _, NS = ...

local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local CRATE_ICON_ITEM_ID = 248682
local CRATE_ICON_FALLBACK = "Interface\\Icons\\INV_Misc_Crate_01"
local ICON_SIZE, ICON_GAP = 14 * 1.15, 6 * 1.15
local demandByOutput = {}
local recipeOutputCache = {}
local activeHoverRow, activeHoverKind, hoverDriver
local crateIconRequested = false

local function addRequirementItems(value, items, depth)
    if type(value) ~= "table" or depth > 12 then return end
    if type(value.itemID) == "number" and value.itemID > 0 then
        items[value.itemID] = true
        return
    end
    for _, child in pairs(value) do addRequirementItems(child, items, depth + 1) end
end

local function indexVerifiedDemands()
    local function add(itemID, kind)
        if type(itemID) ~= "number" or itemID <= 0 then return end
        local entry = demandByOutput[itemID] or {}
        entry[kind] = true
        demandByOutput[itemID] = entry
    end

    local catalog = NS.RecipeDemandData
    for itemID, value in pairs(catalog and catalog.classicQuestItems or {}) do
        if value == true then add(tonumber(itemID), "quest") end
    end
    for _, itemID in pairs(catalog and catalog.commissions or {}) do
        add(itemID, "commission")
    end

    -- Crate fill requirements are their own demand category. They never enter
    -- the commission index and therefore can never produce a commercial tabard.
    local merchantData = NS.MerchantReputationData
    for _, record in pairs(merchantData and merchantData.recordsByItemID or {}) do
        if type(record) == "table" and record.category == "crates" and record.verified == true and
            record.requirementsVerified == true and type(record.requirements) == "table" then
            local resources = {}
            addRequirementItems(record.requirements, resources, 0)
            for itemID in pairs(resources) do add(itemID, "crate") end
        end
    end
end

indexVerifiedDemands()

local function outputItemID(recipeID)
    if type(recipeID) ~= "number" or recipeID <= 0 then return nil end
    local cached = recipeOutputCache[recipeID]
    if cached ~= nil then return cached ~= false and cached or nil end
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" or
        type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
        recipeOutputCache[recipeID] = false
        return nil
    end
    local infoOK, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    local schematicOK, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    local itemID = infoOK and type(info) == "table" and info.outputItemID or nil
    if not itemID and schematicOK and type(schematic) == "table" then itemID = schematic.outputItemID end
    if type(itemID) ~= "number" or itemID <= 0 then
        recipeOutputCache[recipeID] = false
        return nil
    end
    recipeOutputCache[recipeID] = itemID
    return itemID
end

function NS.InvalidateRecipeDemandRecipeCache()
    recipeOutputCache = {}
end

function NS.GetRecipeDemandIndicators(recipeID)
    local itemID = outputItemID(recipeID)
    if not itemID then return nil end
    local demand = demandByOutput[itemID]
    if not demand then return nil end
    return {
        outputItemID = itemID,
        quest = demand.quest == true,
        commission = demand.commission == true,
        crate = demand.crate == true,
    }
end

local function tooltipText(kind)
    if kind == "quest" then return "Objet recherché pour accomplir une quête." end
    if kind == "commission" then return "Objet recherché pour une commission d'artisan." end
    return "Ressource recherchée pour remplir une caisse détournée."
end

local function tooltipKindAtCursor(row)
    if type(GetCursorPosition) ~= "function" then return nil end
    local scale = type(row.GetEffectiveScale) == "function" and row:GetEffectiveScale() or 1
    if type(scale) ~= "number" or scale <= 0 then scale = 1 end
    local cursorX, cursorY = GetCursorPosition()
    if type(cursorX) ~= "number" or type(cursorY) ~= "number" then return nil end
    cursorX, cursorY = cursorX / scale, cursorY / scale
    for _, kind in ipairs({ "quest", "commission", "crate" }) do
        local texture = row.__BarbaCraftDemandTextures and row.__BarbaCraftDemandTextures[kind]
        if texture and texture.IsShown and texture:IsShown() and texture.GetLeft and texture.GetRight and
            texture.GetTop and texture.GetBottom then
            local left, right, top, bottom = texture:GetLeft(), texture:GetRight(), texture:GetTop(), texture:GetBottom()
            if left and right and top and bottom and cursorX >= left and cursorX <= right and cursorY <= top and cursorY >= bottom then
                return kind
            end
        end
    end
    return nil
end

local function ensureHoverHooks(row)
    if row.__BarbaCraftDemandHoverHooked or type(row.HookScript) ~= "function" then return end
    local enterOK = row.__BarbaCraftDemandHoverEnterHooked == true
    if not enterOK then
        local callOK, installed = pcall(row.HookScript, row, "OnEnter", function(frame)
        activeHoverRow = frame
        if not hoverDriver and type(CreateFrame) == "function" then
            local ok, driver = pcall(CreateFrame, "Frame")
            if ok and driver then
                hoverDriver = driver
                driver:SetScript("OnUpdate", function()
                    local current = activeHoverRow
                    if not current then driver:Hide(); return end
                    local kind = tooltipKindAtCursor(current)
                    if kind ~= activeHoverKind then
                        activeHoverKind = kind
                        if kind and GameTooltip then
                            GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
                            GameTooltip:SetText(tooltipText(kind), 1, 0.82, 0)
                            GameTooltip:Show()
                        elseif GameTooltip then
                            GameTooltip:Hide()
                        end
                    end
                end)
            end
        end
        if hoverDriver then hoverDriver:Show() end
        end)
        enterOK = callOK and installed == true
        if enterOK then row.__BarbaCraftDemandHoverEnterHooked = true end
    end
    local leaveOK = row.__BarbaCraftDemandHoverLeaveHooked == true
    if not leaveOK then
        local callOK, installed = pcall(row.HookScript, row, "OnLeave", function(frame)
        if activeHoverRow == frame then
            activeHoverRow, activeHoverKind = nil, nil
            if hoverDriver then hoverDriver:Hide() end
            if GameTooltip then GameTooltip:Hide() end
        end
        end)
        leaveOK = callOK and installed == true
        if leaveOK then row.__BarbaCraftDemandHoverLeaveHooked = true end
    end
    if enterOK and leaveOK then row.__BarbaCraftDemandHoverHooked = true end
end

local function createIndicator(row, kind)
    local textures = row.__BarbaCraftDemandTextures or {}
    row.__BarbaCraftDemandTextures = textures
    local texture = textures[kind]
    if texture then return texture end
    if type(row.CreateTexture) ~= "function" then return nil end
    local ok, region = pcall(row.CreateTexture, row, nil, "OVERLAY")
    if not ok or not region then return nil end
    region:SetSize(ICON_SIZE, ICON_SIZE)
    textures[kind] = region
    ensureHoverHooks(row)
    return region
end

function NS.RefreshRecipeDemandIndicators(row, recipeID)
    if not row or not row.Label then return end
    local demand = NS.GetRecipeDemandIndicators and NS.GetRecipeDemandIndicators(recipeID) or nil
    local kinds = {}
    if demand and demand.quest then kinds[#kinds + 1] = "quest" end
    if demand and demand.commission then kinds[#kinds + 1] = "commission" end
    if demand and demand.crate then kinds[#kinds + 1] = "crate" end
    local reserve = #kinds > 0 and (#kinds * ICON_SIZE + #kinds * ICON_GAP) or 0
    row.__BarbaCraftIndicatorReserve = reserve
    row.__BarbaCraftActiveDemandKinds = kinds
    for _, kind in ipairs({ "quest", "commission", "crate" }) do
        local show = demand and demand[kind] == true
        local indicator = row.__BarbaCraftDemandTextures and row.__BarbaCraftDemandTextures[kind]
        if show and not indicator then indicator = createIndicator(row, kind) end
        if indicator and show then
            local path
            if kind == "quest" then
                path = QUEST_ICON
            elseif kind == "commission" and NS.GetMerchantReputationFactionTabardIcon then
                path = NS.GetMerchantReputationFactionTabardIcon()
            elseif kind == "crate" then
                path = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(CRATE_ICON_ITEM_ID)
                if not path and C_Item and type(C_Item.GetItemIconByID) == "function" then
                    path = C_Item.GetItemIconByID(CRATE_ICON_ITEM_ID)
                end
                if not path and not crateIconRequested and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
                    crateIconRequested = true
                    C_Item.RequestLoadItemDataByID(CRATE_ICON_ITEM_ID)
                end
                path = path or CRATE_ICON_FALLBACK
            end
            if path then indicator:SetTexture(path) end
            indicator:Show()
        elseif indicator then
            indicator:Hide()
        end
    end
end

function NS.LayoutRecipeDemandIndicators(row)
    if not row or not row.Label or not row.GetWidth then return end
    local kinds = row.__BarbaCraftActiveDemandKinds or {}
    local icons = row.__BarbaCraftDemandTextures or {}
    local anchor = row.Label
    if row.Count and row.Count.IsShown and row.Count:IsShown() then anchor = row.Count end
    local xOffset = ICON_GAP
    for _, kind in ipairs({ "quest", "commission", "crate" }) do
        local icon = icons[kind]
        local active = false
        for _, activeKind in ipairs(kinds) do if activeKind == kind then active = true; break end end
        if active and icon then
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", anchor, "RIGHT", xOffset, 0)
            icon:Show()
            anchor = icon
            xOffset = ICON_GAP
        elseif icon then
            icon:Hide()
        end
    end
end
