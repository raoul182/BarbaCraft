local _, NS = ...

local ICON_SIZE = 16
local RECIPE_ROW_HEIGHT = 46
local CATEGORY_HEADER_HEIGHT = 32
local JOURNAL_ICON = "Interface\\Icons\\INV_Misc_Book_09"
local AUCTION_ICON = "Interface\\AuctionFrame\\UI-AuctionFrame-Auctioneer"
local TIP_TYPES = Enum and Enum.TooltipDataType
local PROFESSION_ICON_FALLBACKS = {
    [129] = 135966, -- First Aid
    [164] = 136241, -- Blacksmithing
    [171] = 136240, -- Alchemy
    [182] = 136246, -- Herbalism
    [185] = 136248, -- Mining
    [197] = 136249, -- Tailoring
    [202] = 136243, -- Engineering
    [333] = 136244, -- Enchanting
    [356] = 136245, -- Fishing
    [393] = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", -- Skinning
    [165] = 133611, -- Leatherworking
}
local PROFESSION_FRENCH_NAMES = {
    [129] = "Premiers soins",
    [164] = "Forge",
    [165] = "Travail du cuir",
    [171] = "Alchimie",
    [182] = "Herboristerie",
    [185] = "Minage",
    [197] = "Couture",
    [202] = "Ingénierie",
    [333] = "Enchantement",
    [356] = "Pêche",
    [393] = "Dépeçage",
}
local detailFrame, detailContent, detailHeaderIcon
local detailGeneration, activeItemID = 0, nil
local detailLabelPool, activeDetailLabels, nextDetailLabel = {}, {}, 0
local pendingItemData, requestedItemData = {}, {}
local requestedQuestData, visibleQuestRows = {}, {}
local tooltipQuestRows = setmetatable({}, { __mode = "k" })
local queuedTooltipRefresh = setmetatable({}, { __mode = "k" })
local itemDataCache = {}
local detailFramePools, detailFrameUsage = {}, {}

local function acquireDetailFrame(role, frameType, parent, template)
    local pool = detailFramePools[role] or {}
    detailFramePools[role] = pool
    local index = (detailFrameUsage[role] or 0) + 1
    detailFrameUsage[role] = index
    local frame = pool[index]
    if not frame then
        frame = CreateFrame(frameType, nil, parent, template)
        pool[index] = frame
    else
        frame:Hide()
        frame:SetParent(parent)
    end
    frame:ClearAllPoints()
    frame:Show()
    return frame
end
local tooltipDataHookInstalled = false

local function itemIDFromLink(link)
    if issecretvalue and issecretvalue(link) then return nil end
    if type(link) ~= "string" then return nil end
    local id = tonumber(link:match("item:(%d+)"))
    return id and id > 0 and id or nil
end

local function tooltipItem(tooltip)
    if not tooltip then return nil end
    if TooltipUtil and type(TooltipUtil.GetDisplayedItem) == "function" then
        local _, link, itemID = TooltipUtil.GetDisplayedItem(tooltip)
        if (not issecretvalue or not issecretvalue(itemID)) and type(itemID) == "number" and itemID > 0 then return itemID end
        return itemIDFromLink(link)
    end
    if type(tooltip.GetItem) ~= "function" then return nil end
    local _, link = tooltip:GetItem()
    return itemIDFromLink(link)
end

local function texturePath(value)
    if type(value) == "string" and value ~= "" then return value end
    if type(value) == "number" and value > 0 then return tostring(value) end
    return nil
end

local function iconMarkup(texture)
    local path = texturePath(texture)
    return path and ("|T%s:%d:%d:0:0|t"):format(path, ICON_SIZE, ICON_SIZE) or nil
end

local function journalIconMarkup(size)
    size = size or 14
    return ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t"):format(JOURNAL_ICON, size, size)
end

local function demandHas(info, kind)
    return (info.demands or {})[kind] == true
end

local function professionIconFor(profession)
    local path = texturePath(profession.icon)
    if path then return path end
    if C_TradeSkillUI and type(C_TradeSkillUI.GetTradeSkillTexture) == "function" then
        local path = texturePath(C_TradeSkillUI.GetTradeSkillTexture(profession.id))
        if path then return path end
    end
    return texturePath(PROFESSION_ICON_FALLBACKS[profession.id])
end

local function tooltipInfo(itemID)
    local info = NS.GetComponentUtilityTooltipInfo and NS.GetComponentUtilityTooltipInfo(itemID)
    if not info then info = NS.GetComponentUtilityInfo and NS.GetComponentUtilityInfo(itemID) or nil end
    return info
end

local function iconLine(info)
    if not info then return nil end
    local markup, seen = {}, {}
    local function append(texture)
        texture = texturePath(texture)
        if texture and not seen[texture] then
            seen[texture] = true
            markup[#markup + 1] = iconMarkup(texture)
        end
    end
    for _, profession in ipairs(info.professions or {}) do
        local texture = professionIconFor(profession)
        append(texture)
    end
    for _, kind in ipairs({ "commission", "crate" }) do
        if demandHas(info, kind) then markup[#markup + 1] = NS.MerchantMarkerMarkup(kind) end
    end
    if info.canRecommendAuction then append(AUCTION_ICON) end
    if #markup == 0 then return nil end
    return table.concat(markup, " ")
end

function NS.BuildComponentUtilityIconMarkup(itemID)
    return iconLine(tooltipInfo(itemID))
end

local function questMetadata(objective)
    local id = objective.questID
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    local level = C_QuestLog and C_QuestLog.GetQuestDifficultyLevel and C_QuestLog.GetQuestDifficultyLevel(id)
    if issecretvalue and issecretvalue(title) then title = nil end
    if issecretvalue and issecretvalue(level) then level = nil end
    local hasTitle = type(title) == "string" and title ~= ""
    local hasLevel = type(level) == "number" and level > 0
    local fallbacks = (NS.VerifiedRecipeDemands or {}).frenchTitles
    if not hasTitle then title = GetLocale and GetLocale() == "frFR" and fallbacks and fallbacks[id] or nil end
    if not hasLevel then level = objective.level end
    return title, level, hasTitle and hasLevel
end

local function requestQuestMetadata(questID)
    if not requestedQuestData[questID] and C_QuestLog and C_QuestLog.RequestLoadQuestByID then
        requestedQuestData[questID] = true
        C_QuestLog.RequestLoadQuestByID(questID)
    end
end

local function dataItemID(data)
    if type(data) ~= "table" then return nil end
    local id = data.id
    if issecretvalue and issecretvalue(id) then return nil end
    return tonumber(id)
end

local function refreshQuestTooltips(questID)
    for tooltip, tracked in pairs(tooltipQuestRows) do
        if tracked.waiting[questID] and not queuedTooltipRefresh[tooltip] and tooltip.RefreshData and
            tooltip.GetPrimaryTooltipData and tooltip.IsShown then
            local function refresh()
                queuedTooltipRefresh[tooltip] = nil
                local active = tooltipQuestRows[tooltip]
                if active and active.itemID == tracked.itemID and tooltip:IsShown() and
                    (not tooltip.IsForbidden or not tooltip:IsForbidden()) and
                    dataItemID(tooltip:GetPrimaryTooltipData()) == active.itemID then tooltip:RefreshData() end
            end
            queuedTooltipRefresh[tooltip] = true
            if C_Timer and C_Timer.After then C_Timer.After(0, refresh) else refresh() end
        end
    end
end

local function addTooltipIcons(tooltip, data)
    if not tooltip or type(tooltip.AddLine) ~= "function" then return end
    local processing = tooltip.GetProcessingTooltipInfo and tooltip:GetProcessingTooltipInfo()
    if processing and processing.append then return end
    if type(data) == "table" and issecretvalue and issecretvalue(data.id) then return end
    local itemID = dataItemID(data) or tooltipItem(tooltip)
    tooltipQuestRows[tooltip] = nil
    if not itemID then return end
    local info = tooltipInfo(itemID)
    local line = iconLine(info)
    if line then
        -- Forever rebuilds tooltip lines after sparse item data arrives. Its
        -- post-call runs again after ClearLines(), so this must be replayed on
        -- every native build; the per-tooltip marker is informational only.
        tooltip:AddLine(line, 1, 1, 1, true)
        tooltip.__BarbaCraftComponentIconsFor = itemID
    end
    if not info then return end
    local waiting, seen = {}, {}
    for _, objective in ipairs(info.questObjectives or {}) do
        local id = objective.questID
        if not seen[id] then
            seen[id] = true
            local title, level, complete = questMetadata(objective)
            if title and type(level) == "number" and level > 0 then
                local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
                tooltip:AddLine(("%s [%d] %s"):format(NS.MerchantMarkerMarkup("quest"), level, title),
                    color and color.r or 1, color and color.g or 0.82, color and color.b or 0, true)
            end
            if not complete then waiting[id] = true end
        end
    end
    if next(waiting) then
        tooltipQuestRows[tooltip] = { itemID = itemID, waiting = waiting }
        for id in pairs(waiting) do requestQuestMetadata(id) end
    end
end

local function itemQualityName(itemID, onLoaded)
    local name, link, quality, icon
    local cached = itemDataCache[itemID]
    if cached then
        name, link, quality, icon = cached.name, cached.link, cached.quality, cached.icon
    end
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        if not name or not icon then
            local values = { C_Item.GetItemInfo(itemID) }
            if type(values[1]) == "table" then
                local info = values[1]
                name = name or info.itemName or info.name
                link = link or info.itemLink or info.hyperlink
                quality = quality or info.itemQuality or info.quality
                icon = icon or info.icon or info.itemTexture
            else
                name = name or values[1]
                link = link or values[2]
                quality = quality or values[3]
                icon = icon or values[10]
            end
        end
    end
    if not name and C_Item and type(C_Item.GetItemNameByID) == "function" then
        name = C_Item.GetItemNameByID(itemID)
    end
    if not name and type(GetItemInfo) == "function" then
        local values = { GetItemInfo(itemID) }
        name, link, quality, icon = values[1], values[2], values[3], values[10]
    end
    if name or icon then
        itemDataCache[itemID] = { name = name, link = link, quality = quality, icon = icon }
    end
    if (not name or not icon) and onLoaded and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        local callbacks = pendingItemData[itemID] or {}
        callbacks[#callbacks + 1] = { generation = detailGeneration, selectedItemID = activeItemID, callback = onLoaded }
        pendingItemData[itemID] = callbacks
        if not requestedItemData[itemID] then
            requestedItemData[itemID] = true
            C_Item.RequestLoadItemDataByID(itemID)
        end
    end
    local color = type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return name or "Chargement…", link, icon, color, name ~= nil
end

local function flushItemData(itemID, success)
    requestedItemData[itemID] = nil
    local callbacks = pendingItemData[itemID]
    pendingItemData[itemID] = nil
    if success == true then
        -- Re-read the item API after the client reports the data is available.
        itemQualityName(itemID)
    end
    for _, request in ipairs(callbacks or {}) do
        if request.generation == detailGeneration and request.selectedItemID == activeItemID and
            detailFrame and detailFrame:IsShown() then
            request.callback(itemID, success == true)
        end
    end
end

local function professionLevel(professionID)
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local indexes = { GetProfessions() }
    for _, index in pairs(indexes) do
        if type(index) == "number" then
            local values = { GetProfessionInfo(index) }
            local skillLine = values[7]
            if skillLine == professionID then return values[3] end
        end
    end
    return nil
end

local function localizedProfessionName(professionID, fallback)
    if C_TradeSkillUI and type(C_TradeSkillUI.GetTradeSkillDisplayName) == "function" then
        local name = C_TradeSkillUI.GetTradeSkillDisplayName(professionID)
        if type(name) == "string" and name ~= "" and name ~= UNKNOWN and name ~= "Unknown" then return name end
    end
    return PROFESSION_FRENCH_NAMES[professionID] or fallback or "Métier"
end

local function itemTexture(itemID)
    local _, _, icon = itemQualityName(itemID)
    return icon
end

local function scrollSetRange(scroll, content, rowHeight)
    local height = (content:GetHeight() or 0) - (scroll:GetHeight() or 0)
    scroll:SetVerticalScroll(math.max(0, math.min(height, (scroll:GetVerticalScroll() or 0) + rowHeight)))
end

local function createLabel(parent, text, template, x, y, width, height)
    nextDetailLabel = nextDetailLabel + 1
    local label = detailLabelPool[nextDetailLabel]
    if not label then
        label = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
        detailLabelPool[nextDetailLabel] = label
    else
        label:SetFontObject(template or "GameFontNormal")
    end
    label:SetParent(parent)
    label:Show()
    activeDetailLabels[nextDetailLabel] = true
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetWidth(width)
    label:SetHeight(height)
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    label:SetText(text or "")
    return label
end

local function resetDetailContent()
    visibleQuestRows = {}
    for _, pool in pairs(detailFramePools) do
        for _, child in ipairs(pool) do
            child:Hide()
            child:ClearAllPoints()
            child:SetParent(nil)
        end
    end
    detailFrameUsage = {}
    for _, label in ipairs(detailLabelPool) do
        label:Hide()
        label:SetText("")
    end
    if detailHeaderIcon then
        detailHeaderIcon:Hide()
        detailHeaderIcon:SetTexture(nil)
    end
    activeDetailLabels, nextDetailLabel = {}, 0
    if detailFrame and detailFrame.__scroll then detailFrame.__scroll:SetVerticalScroll(0) end
end

local function appendSection(section, y, title, rows)
    local heading = createLabel(section, title, "GameFontNormalLarge", 12, -y, 590, 24)
    heading:SetTextColor(1, 0.82, 0)
    y = y + 28
    for _, row in ipairs(rows or {}) do
        local interactive = type(row) == "table" and (row.onClick or row.onEnter)
        local parent = section
        local x, rowWidth = 22, 570
        if interactive then
            parent = acquireDetailFrame("demandRow", "Button", section)
            parent:SetPoint("TOPLEFT", section, "TOPLEFT", 18, -y)
            parent:SetSize(578, 34)
            parent:EnableMouse(true)
            parent.__BarbaCraftDemandRow = row
            x, rowWidth = 4, 570
            parent:SetScript("OnClick", row.onClick)
            parent:SetScript("OnEnter", row.onEnter)
            parent:SetScript("OnLeave", row.onLeave)
        end
        local marker = type(row) == "table" and row.kind and NS.MerchantMarkerMarkup(row.kind) or "•"
        local label = createLabel(parent, marker .. " " .. (type(row) == "table" and row.text or row), "GameFontHighlight", x, interactive and 0 or -y, rowWidth, 34)
        label:SetTextColor(1, 1, 1)
        if label.SetWordWrap then label:SetWordWrap(true) end
        if type(row) == "table" and row.color then label:SetTextColor(row.color.r, row.color.g, row.color.b) end
        if type(row) == "table" and row.resolve then row.resolve(label, marker) end
        y = y + 34
    end
    return y + 8
end

local function itemDemandRow(prefix, itemID, quantity, confidence)
    local suffix = quantity and (" × " .. quantity) or (prefix == "Caisse détournée" and " · quantité inconnue" or "")
    if confidence == "partial" then suffix = suffix .. " · lien à confirmer" end
    local row = { text = prefix .. " — Chargement…" .. suffix, kind = prefix == "Caisse détournée" and "crate" or nil }
    local generation, selectedItem = detailGeneration, activeItemID
    row.resolve = function(label, marker)
        local name = itemQualityName(itemID, function(loadedItemID, success)
            if generation ~= detailGeneration or selectedItem ~= activeItemID then return end
            label:SetText(marker .. " " .. prefix .. " — " .. (success and itemQualityName(loadedItemID) or "Nom indisponible") .. suffix)
        end)
        label:SetText(marker .. " " .. prefix .. " — " .. name .. suffix)
    end
    if prefix == "Caisse détournée" then
        row.onEnter = function(button)
            if not GameTooltip then return end
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            GameTooltip:SetText("Caisse détournée", 1, 0.82, 0)
            GameTooltip:AddLine(NS.MerchantMarkerMarkup("crate") .. " " .. itemQualityName(itemID) .. suffix, 1, 0.82, 0, true)
            GameTooltip:Show()
        end
        row.onLeave = function() if GameTooltip then GameTooltip:Hide() end end
    end
    return row
end

local function questDemandRow(objective)
    local questID = objective.questID
    local row = { text = "", kind = "quest" }
    local function refresh(label, marker)
        local title, level, complete = questMetadata(objective)
        title = title or ("Quête n°%d (nom indisponible)"):format(questID)
        local prefix = type(level) == "number" and level > 0 and ("[%d] "):format(level) or ""
        row.text = prefix .. title .. (objective.amount and (" × %d"):format(objective.amount) or "")
        row.color = prefix ~= "" and GetQuestDifficultyColor and GetQuestDifficultyColor(level) or nil
        local color = row.color
        label:SetText(marker .. " " .. row.text)
        label:SetTextColor(color and color.r or 1, color and color.g or 0.82, color and color.b or 0)
        return complete
    end
    row.resolve = function(label, marker)
        if refresh(label, marker) then return end
        local updates = visibleQuestRows[questID] or {}
        visibleQuestRows[questID] = updates
        updates[#updates + 1] = function() refresh(label, marker) end
        requestQuestMetadata(questID)
    end
    row.onEnter = function(button)
        if not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        local color = row.color
        GameTooltip:SetText(NS.MerchantMarkerMarkup("quest") .. " " .. row.text,
            color and color.r or 1, color and color.g or 0.82, color and color.b or 0, 1, true)
        GameTooltip:Show()
    end
    row.onLeave = function() if GameTooltip then GameTooltip:Hide() end end
    return row
end

local function ownedCommissionState(itemID)
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts() or nil
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts() or nil
    local bagCount = type(bags) == "table" and (bags[itemID] or 0) or nil
    local bankCount = type(bank) == "table" and (bank[itemID] or 0) or nil
    if (bagCount or 0) > 0 or (bankCount or 0) > 0 then return "owned", bags, bank end
    if type(bags) == "table" and type(bank) == "table" then return "absent", bags, bank end
    return "unknown", bags, bank
end

local function commissionDemandRow(request)
    local itemID = request.commissionItemID
    local state = ownedCommissionState(itemID)
    local row = { text = itemQualityName(itemID), itemID = itemID, kind = "commission" }
    if state == "owned" then row.color = { r = 1, g = 0.82, b = 0 } -- WoW native gold.
    else row.color = { r = 0.55, g = 0.55, b = 0.55 } end
    local generation, selectedItem = detailGeneration, activeItemID
    row.resolve = function(label, marker)
        local resolved = itemQualityName(itemID, function(loadedID, success)
            if generation ~= detailGeneration or selectedItem ~= activeItemID then return end
            label:SetText(marker .. " " .. (success and itemQualityName(loadedID) or "Nom indisponible"))
        end)
        label:SetText(marker .. " " .. resolved)
    end
    row.onClick = state == "owned" and function()
        if NS.NavigateToMerchantReputationItem then NS.NavigateToMerchantReputationItem(itemID) end
    end or nil
    row.onEnter = function(button)
        if not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(itemQualityName(itemID), 1, 0.82, 0)
        GameTooltip:AddLine(NS.MerchantMarkerMarkup("commission") .. " Commission d’artisan", 0.85, 0.75, 0.5, true)
        GameTooltip:AddLine(request.quantity and ("Quantité demandée : %d"):format(request.quantity) or
            "Quantité demandée inconnue", 1, 1, 1, true)
        local current = ownedCommissionState(itemID)
        if current == "owned" then
            GameTooltip:AddLine("Commission possédée — cliquer pour ouvrir ses détails", 1, 0.82, 0, true)
        elseif current == "absent" then
            GameTooltip:AddLine("Commission non possédée", 0.55, 0.55, 0.55, true)
        else
            GameTooltip:AddLine("Possession inconnue; la banque n'est pas vérifiée", 0.75, 0.75, 0.75, true)
        end
        GameTooltip:Show()
    end
    row.onLeave = function() if GameTooltip then GameTooltip:Hide() end end
    return row
end

local function makeRecipeRows(parent, uses, materialItemID)
    table.sort(uses, function(a, b)
        local aLevel, bLevel = a.recipe.skillRequired or math.huge, b.recipe.skillRequired or math.huge
        if aLevel ~= bLevel then return aLevel < bLevel end
        local aOutput, bOutput = a.recipe.outputItemID or math.huge, b.recipe.outputItemID or math.huge
        if aOutput ~= bOutput then return aOutput < bOutput end
        return (a.recipe.recipeID or math.huge) < (b.recipe.recipeID or math.huge)
    end)
    local view = acquireDetailFrame("recipeScroll", "ScrollFrame", parent, "UIPanelScrollFrameTemplate")
    view:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, -CATEGORY_HEADER_HEIGHT)
    local visibleRows = math.min(3, #uses)
    local viewportHeight = visibleRows * RECIPE_ROW_HEIGHT
    view:SetSize(550, viewportHeight)
    view:EnableMouseWheel(true)
    local content = acquireDetailFrame("recipeContent", "Frame", view)
    content:SetSize(550, #uses * RECIPE_ROW_HEIGHT)
    view:SetScrollChild(content)
    view:SetVerticalScroll(0)
    view:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local row = math.floor(current / RECIPE_ROW_HEIGHT + 0.5)
        local nextRow = math.max(0, math.min(#uses - visibleRows, row - delta))
        local offset = nextRow * RECIPE_ROW_HEIGHT
        if offset ~= current then
            self:SetVerticalScroll(offset)
        else
            scrollSetRange(detailFrame.__scroll, detailContent, -delta * RECIPE_ROW_HEIGHT)
        end
    end)
    parent.__recipeScroll = view
    local nativeBar = view.ScrollBar
    if nativeBar then
        nativeBar:SetShown(#uses > 3)
        if nativeBar.SetValueStep then nativeBar:SetValueStep(RECIPE_ROW_HEIGHT) end
        if nativeBar.SetObeyStepOnDrag then nativeBar:SetObeyStepOnDrag(true) end
    end
    local generation, selectedItem = detailGeneration, activeItemID
    local materialName
    materialName = itemQualityName(materialItemID, function(loadedItemID, success)
        materialName = success and itemQualityName(loadedItemID) or "Nom indisponible"
        if generation == detailGeneration and selectedItem == activeItemID then
            for _, row in ipairs(content:GetChildren()) do if row.RefreshName then row:RefreshName() end end
        end
    end)
    for i, use in ipairs(uses) do
        local recipe = use.recipe
        local line = acquireDetailFrame("recipeRow", "Frame", content)
        line:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * RECIPE_ROW_HEIGHT)
        line:SetSize(550, RECIPE_ROW_HEIGHT)
        if not line.__separator then
            line.__separator = line:CreateTexture(nil, "BACKGROUND")
            line.__separator:SetPoint("BOTTOMLEFT", line, "BOTTOMLEFT", 0, 0)
            line.__separator:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT", 0, 0)
            line.__separator:SetSize(550, 1)
            line.__separator:SetColorTexture(0.55, 0.39, 0.20, 0.42)
        end
        local icon = line.__itemIcon
        if not icon then icon = line:CreateTexture(nil, "ARTWORK"); line.__itemIcon = icon end
        icon:Show()
        icon:SetSize(28, 28)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", line, "TOPLEFT", 2, -7)
        if recipe.outputItemID then icon:SetTexture(itemTexture(recipe.outputItemID)) else icon:SetTexture(nil) end
        if recipe.outputItemID then
            local _, _, _, _, outputLoaded = itemQualityName(recipe.outputItemID)
            if not outputLoaded then itemQualityName(recipe.outputItemID, function()
                if generation == detailGeneration and selectedItem == activeItemID then
                    local texture = select(3, itemQualityName(recipe.outputItemID))
                    icon:SetTexture(texture)
                end
            end) end
        end
        local label = line.__label
        if not label then label = line:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); line.__label = label end
        label:Show()
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", line, "TOPLEFT", 37, -2)
        label:SetWidth(510)
        label:SetHeight(27)
        if label.SetMaxLines then label:SetMaxLines(2) end
        label:SetJustifyV("TOP")
        label:SetJustifyH("LEFT")
        local ranges = line.__ranges
        if not ranges then ranges = line:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); line.__ranges = ranges end
        ranges:Show()
        ranges:ClearAllPoints()
        ranges:SetPoint("TOPLEFT", line, "TOPLEFT", 37, -29)
        ranges:SetWidth(510)
        ranges:SetHeight(16)
        ranges:SetJustifyH("LEFT")
        local difficultyText = NS.FormatComponentRecipeRanges and NS.FormatComponentRecipeRanges(recipe) or "Progression inconnue"
        local learned = recipe.learned == true and "Apprise" or recipe.learned == false and "À apprendre" or "État inconnu"
        local quantity = tostring(use.quantity or "?")
        local outputUnavailable = false
        local function refreshName()
            if generation ~= detailGeneration or selectedItem ~= activeItemID then return end
            local outputName, outputLink, outputIcon, quality
            if recipe.outputItemID then
                outputName, outputLink, outputIcon, quality = itemQualityName(recipe.outputItemID)
                if outputUnavailable then outputName = "Nom indisponible" end
            end
            if not recipe.outputItemID then
                outputName = C_Spell and type(C_Spell.GetSpellName) == "function" and C_Spell.GetSpellName(recipe.recipeID) or nil
                outputName = outputName or "Recette sans objet fabriqué identifié"
            end
            local text = outputName .. " · " .. quantity .. " × " .. materialName
            if recipe.outputItemID and quality and quality.r then
                local rr, gg, bb = math.floor(quality.r * 255), math.floor(quality.g * 255), math.floor(quality.b * 255)
                label:SetText(("|cff%02x%02x%02x%s|r · %s × %s")
                    :format(rr, gg, bb, outputName, quantity, materialName))
            else
                label:SetText(text)
            end
            ranges:SetText(difficultyText .. "  ·  " .. learned)
        end
        line.RefreshName = refreshName
        label:SetText((recipe.outputItemID and "Chargement…" or "Recette") .. " · " .. quantity .. " × " .. materialName)
        if recipe.outputItemID then
            itemQualityName(recipe.outputItemID, function(_, success)
                outputUnavailable = not success
                refreshName()
            end)
        end
        refreshName()
        line:EnableMouse(true)
        line:SetScript("OnEnter", function(row)
            if not GameTooltip then return end
            GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
            GameTooltip:SetText(label:GetText(), 1, 0.82, 0, 1, true)
            GameTooltip:AddLine(ranges:GetText(), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        line:SetScript("OnLeave", function(row)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
        end)
    end
end

local function ensureDetailFrame()
    if detailFrame then return end
    detailFrame = CreateFrame("Frame", "BarbaCraftComponentDetailFrame", UIParent, "PortraitFrameTemplate")
    detailFrame:SetSize(660, 530)
    detailFrame:SetPoint("CENTER")
    detailFrame:SetFrameStrata("DIALOG")
    detailFrame:SetMovable(true)
    detailFrame:EnableMouse(true)
    detailFrame:RegisterForDrag("LeftButton")
    detailFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    detailFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    detailFrame:SetClampedToScreen(true)
    detailFrame:Hide()
    table.insert(UISpecialFrames, "BarbaCraftComponentDetailFrame")

    local opaque = detailFrame:CreateTexture(nil, "BACKGROUND", nil, -8)
    opaque:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 6, -21)
    opaque:SetPoint("BOTTOMRIGHT", detailFrame, "BOTTOMRIGHT", -6, 6)
    opaque:SetColorTexture(0.22, 0.13, 0.07, 1)
    if detailFrame.Bg then
        detailFrame.Bg:SetVertexColor(0.87, 0.68, 0.48)
    end
    if detailFrame.SetTitle then detailFrame:SetTitle("BarbaCraft - Recettes de fabrication") end
    local outer = CreateFrame("ScrollFrame", nil, detailFrame, "UIPanelScrollFrameTemplate")
    outer:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 18, -54)
    outer:SetPoint("BOTTOMRIGHT", detailFrame, "BOTTOMRIGHT", -38, 18)
    outer:EnableMouseWheel(true)
    detailContent = CreateFrame("Frame", nil, outer)
    detailContent:SetWidth(594)
    outer:SetScrollChild(detailContent)
    outer:SetScript("OnMouseWheel", function(self, delta) scrollSetRange(self, detailContent, -delta * 28) end)
    detailFrame.__scroll = outer
    detailHeaderIcon = detailContent:CreateTexture(nil, "ARTWORK")
end

local function populateDetail(itemID)
    ensureDetailFrame()
    detailGeneration = detailGeneration + 1
    activeItemID = itemID
    resetDetailContent()
    local info = NS.GetComponentUtilityInfo(itemID)
    detailFrame.itemID = itemID
    local generation = detailGeneration
    local header, headerIcon = nil, detailHeaderIcon
    local name, link, icon, color = itemQualityName(itemID, function(loadedItemID, success)
        if generation ~= detailGeneration or activeItemID ~= itemID then return end
        local loadedName, loadedLink, loadedIcon, loadedColor
        if success then
            loadedName, loadedLink, loadedIcon, loadedColor = itemQualityName(loadedItemID)
        else
            loadedName = "Nom indisponible"
        end
        header:SetText(loadedName)
        if loadedColor then header:SetTextColor(loadedColor.r, loadedColor.g, loadedColor.b) end
        headerIcon:SetTexture(loadedIcon)
        if detailFrame.SetPortraitToAsset then
            detailFrame:SetPortraitToAsset(loadedIcon or "Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end)
    headerIcon:SetSize(42, 42)
    headerIcon:ClearAllPoints()
    headerIcon:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 8, -8)
    headerIcon:SetTexture(icon)
    if detailFrame.SetPortraitToAsset then
        detailFrame:SetPortraitToAsset(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    end
    headerIcon:Show()
    header = createLabel(detailContent, name, "GameFontNormalLarge", 60, -8, 520, 44)
    if color then header:SetTextColor(color.r, color.g, color.b) end
    local categories = {}
    local sections, sectionHeight
    local function layout()
        local y = 62
        for _, category in ipairs(categories) do
            category:ClearAllPoints()
            category:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 0, -y)
            y = y + category:GetHeight() + 5
        end
        if sections then
            sections:ClearAllPoints()
            sections:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 0, -y)
            y = y + sectionHeight
        end
        detailContent:SetHeight(y + 12)
        local scroll = detailFrame.__scroll
        if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
        scrollSetRange(scroll, detailContent, 0)
    end
    local grouped = {}
    for _, use in ipairs((info and info.recipes) or {}) do
        local id = use.recipe.professionID
        local group = grouped[id] or { profession = use.recipe, uses = {} }
        group.uses[#group.uses + 1] = use
        grouped[id] = group
    end
    local groups = {}
    for id, group in pairs(grouped) do group.id = id; groups[#groups + 1] = group end
    local practiced = NS.GetPracticedComponentUtilityProfessions and NS.GetPracticedComponentUtilityProfessions() or nil
    table.sort(groups, function(a, b)
        local aPracticed = practiced and practiced[a.id] == true or false
        local bPracticed = practiced and practiced[b.id] == true or false
        if aPracticed ~= bPracticed then return aPracticed end
        return localizedProfessionName(a.id, a.profession.professionName) < localizedProfessionName(b.id, b.profession.professionName)
    end)
    for _, group in ipairs(groups) do
        local category = acquireDetailFrame("category", "Frame", detailContent)
        local visibleRows = math.min(3, #group.uses)
        local categoryHeight = CATEGORY_HEADER_HEIGHT + visibleRows * RECIPE_ROW_HEIGHT
        category:SetSize(590, categoryHeight)
        categories[#categories + 1] = category
        local categoryBackdrop = category.__backdrop
        if not categoryBackdrop then
            categoryBackdrop = category:CreateTexture(nil, "BACKGROUND")
            category.__backdrop = categoryBackdrop
        end
        categoryBackdrop:Show()
        categoryBackdrop:ClearAllPoints()
        categoryBackdrop:SetPoint("TOPLEFT", category, "TOPLEFT", 4, -1)
        categoryBackdrop:SetPoint("TOPRIGHT", category, "TOPRIGHT", -4, -1)
        categoryBackdrop:SetSize(582, CATEGORY_HEADER_HEIGHT - 3)
        categoryBackdrop:SetAtlas("common-button-list-collapseExpand")
        local professionName = localizedProfessionName(group.id, group.profession.professionName)
        local skill = professionLevel(group.id)
        local skillText = skill and (" (%d)"):format(skill) or ""
        local iconObject = category.__professionIcon
        if not iconObject then iconObject = category:CreateTexture(nil, "ARTWORK"); category.__professionIcon = iconObject end
        iconObject:Show()
        iconObject:SetSize(24, 24)
        iconObject:ClearAllPoints()
        iconObject:SetPoint("TOPLEFT", category, "TOPLEFT", 8, -4)
        iconObject:SetTexture(professionIconFor({ id = group.id, icon = group.profession.professionIcon }))
        local iconButton = category.__professionIconButton
        if not iconButton then
            iconButton = CreateFrame("Button", nil, category)
            category.__professionIconButton = iconButton
        end
        iconButton:ClearAllPoints()
        iconButton:SetPoint("TOPLEFT", iconObject, "TOPLEFT", -2, 2)
        iconButton:SetSize(26, 26)
        iconButton:EnableMouse(true)
        iconButton:SetScript("OnEnter", function(button)
            if not GameTooltip then return end
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            local professionIcon = iconMarkup(professionIconFor({ id = group.id, icon = group.profession.professionIcon }))
            GameTooltip:SetText((professionIcon or journalIconMarkup(14)) .. " " .. professionName, 1, 0.82, 0)
            if skill then GameTooltip:AddLine(("Compétence : %d"):format(skill), 1, 1, 1, true) end
            GameTooltip:AddLine(("%d recette(s) référencée(s) pour cet objet."):format(#group.uses), 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        iconButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        local title = category.__title
        if not title then title = category:CreateFontString(nil, "OVERLAY", "Game15Font_Shadow"); category.__title = title end
        title:Show()
        title:ClearAllPoints()
        title:SetPoint("LEFT", iconObject, "RIGHT", 6, 0)
        title:SetText(professionName .. skillText)
        title:SetTextColor(1, 0.82, 0)
        title:SetWidth(480)
        title:SetJustifyH("LEFT")
        local toggle = acquireDetailFrame("categoryToggle", "Button", category, "CollapseButtonTemplate")
        toggle:SetSize(24, 24)
        toggle:SetPoint("TOPRIGHT", category, "TOPRIGHT", -4, -2)
        toggle:UpdateCollapsedState(false)
        local collapsed = false
        makeRecipeRows(category, group.uses, itemID)
        toggle:SetScript("OnClick", function(button)
            collapsed = not collapsed
            category:SetHeight(collapsed and CATEGORY_HEADER_HEIGHT or categoryHeight)
            category.__recipeScroll:SetShown(not collapsed)
            button:UpdateCollapsedState(collapsed)
            layout()
        end)
    end
    local demandRows = {}
    local demands = info and info.demands or {}
    if demands.quest then
        for _, objective in ipairs(info.questObjectives or {}) do
            demandRows[#demandRows + 1] = questDemandRow(objective)
        end
    end
    if demands.commission then
        local seenCommissions = {}
        for _, request in ipairs(info.commissionRequests or {}) do
            if request.commissionItemID and not seenCommissions[request.commissionItemID] then
                seenCommissions[request.commissionItemID] = true
                demandRows[#demandRows + 1] = commissionDemandRow(request)
            end
        end
        if #(info.commissionRequests or {}) == 0 then demandRows[#demandRows + 1] = "Commission d’artisan — nom ou quantité non disponibles." end
    end
    if demands.crate then
        local seenCrates = {}
        for _, request in ipairs(info.crateRequests or {}) do
            local key = tostring(request.crateItemID) .. ":" .. tostring(request.quantity or "?")
            if not seenCrates[key] then
                seenCrates[key] = true
                demandRows[#demandRows + 1] = itemDemandRow("Caisse détournée", request.crateItemID, request.quantity)
            end
        end
        if #(info.crateRequests or {}) == 0 then demandRows[#demandRows + 1] = "Caisse détournée — nom ou quantité non disponibles." end
    end
    sections = acquireDetailFrame("sections", "Frame", detailContent)
    sectionHeight = 0
    if #demandRows > 0 then sectionHeight = appendSection(sections, sectionHeight, "Demandes directes vérifiées", demandRows) end
    local indirectRows = {}
    local names = { quest = "Quête", commission = "Commission", crate = "Caisse" }
    local indirect = info and info.indirectUses or {}
    table.sort(indirect, function(a, b)
        if a.kind ~= b.kind then return a.kind < b.kind end
        return a.productItemID < b.productItemID
    end)
    for _, use in ipairs(indirect) do
        local row = itemDemandRow(names[use.kind] .. " · composant pour", use.productItemID)
        indirectRows[#indirectRows + 1] = row
    end
    if #indirectRows > 0 then
        sectionHeight = appendSection(sections, sectionHeight, "Utilisations indirectes vérifiées", indirectRows)
    end
    local statusText = info and info.reason or "Les données disponibles ne permettent pas de déterminer son utilité restante."
    sectionHeight = appendSection(sections, sectionHeight, "Analyse BarbaCraft", { statusText })
    sections:SetSize(594, sectionHeight)
    layout()
    detailFrame.__scroll:SetVerticalScroll(0)
    detailFrame:Show()
end

function NS.ShowComponentUtilityDetail(itemID)
    if type(itemID) == "number" and itemID > 0 then populateDetail(itemID) end
end

local function openCurrentTooltipItem(button)
    if button ~= "LeftButton" or type(IsAltKeyDown) ~= "function" or not IsAltKeyDown() then return end
    if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() then return end
    local tooltip = ItemRefTooltip and ItemRefTooltip:IsShown() and ItemRefTooltip or GameTooltip
    if not tooltip or not tooltip:IsShown() then return end
    local itemID = tooltipItem(tooltip)
    if itemID then NS.ShowComponentUtilityDetail(itemID) end
end

local function installTooltipHook(tooltip)
    if not tooltip or tooltip.__BarbaCraftComponentHook then return end
    if type(tooltip.HasScript) ~= "function" or type(tooltip.HookScript) ~= "function" or
        tooltip:HasScript("OnHide") ~= true then return end
    local installed = tooltip:HookScript("OnHide", function(self)
        self.__BarbaCraftComponentIconsFor = nil
        tooltipQuestRows[self] = nil
    end)
    if installed == true then tooltip.__BarbaCraftComponentHook = true end
end

local function installTooltipDataHook()
    if tooltipDataHookInstalled then return true end
    if not TooltipDataProcessor or type(TooltipDataProcessor.AddTooltipPostCall) ~= "function" or
        not TIP_TYPES or not TIP_TYPES.Item then return false end

    TooltipDataProcessor.AddTooltipPostCall(TIP_TYPES.Item, function(tooltip, data)
        installTooltipHook(tooltip)
        addTooltipIcons(tooltip, data)
    end)
    tooltipDataHookInstalled = true
    return true
end

local hookDriver = CreateFrame("Frame")
hookDriver:RegisterEvent("PLAYER_LOGIN")
hookDriver:RegisterEvent("GLOBAL_MOUSE_UP")
hookDriver:RegisterEvent("GET_ITEM_INFO_RECEIVED")
hookDriver:RegisterEvent("QUEST_DATA_LOAD_RESULT")
hookDriver:RegisterEvent("PLAYER_LEVEL_UP")
hookDriver:RegisterEvent("BAG_UPDATE_DELAYED")
hookDriver:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
hookDriver:RegisterEvent("BANKFRAME_OPENED")
hookDriver:RegisterEvent("BANKFRAME_CLOSED")
hookDriver:SetScript("OnEvent", function(_, event, button, success)
    if event == "PLAYER_LOGIN" then
        installTooltipDataHook()
        installTooltipHook(GameTooltip)
        installTooltipHook(ItemRefTooltip)
    elseif event == "GLOBAL_MOUSE_UP" then
        openCurrentTooltipItem(button)
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        local itemID = tonumber(button)
        if itemID and pendingItemData[itemID] then flushItemData(itemID, success) end
    elseif event == "QUEST_DATA_LOAD_RESULT" then
        if type(button) ~= "number" then return end
        local updates = visibleQuestRows[button]
        visibleQuestRows[button] = nil
        if success and updates and detailFrame and detailFrame:IsShown() then
            for _, update in ipairs(updates) do update() end
        end
        if success then refreshQuestTooltips(button) end
    elseif (event == "PLAYER_LEVEL_UP" or event == "BAG_UPDATE_DELAYED" or
        event == "PLAYERBANKSLOTS_CHANGED" or event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED") and
        detailFrame and detailFrame:IsShown() and activeItemID then
        populateDetail(activeItemID)
    end
end)
