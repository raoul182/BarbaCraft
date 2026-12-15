local _, NS = ...

local ICON_SIZE, ICON_GAP = NS.MerchantMarkerSize, NS.MerchantMarkerGap
local demandByOutput = {}
local recipeOutputCache = {}
local activeHoverRow, activeHoverKind, hoverDriver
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

for kind, byItem in pairs(NS.GetVerifiedDirectRecipeDemands()) do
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
    craftedOutputCache = nil
    rawMaterialCache = {}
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
    -- Keep ingredient products in the tooltip index, but don't add recipe-list
    -- demand markers to raw leather, herbs, ore/stone, fish, or meat outputs.
    if demand and isCommonRawMaterial(demand.outputItemID) then
        demand.quest, demand.commission = false, false
    end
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
            NS.SetMerchantMarkerTexture(indicator, kind)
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
