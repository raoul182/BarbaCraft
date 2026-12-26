local _, NS = ...

local ICON_SIZE = 16
local RECIPE_ROW_HEIGHT = 46
local CATEGORY_HEADER_HEIGHT = 32
local DETAIL_WIDTH, DETAIL_HEIGHT = 930, 608
local SUMMARY_WIDTH, USES_WIDTH = 238, 594
local JOURNAL_ICON = "Interface\\Icons\\INV_Misc_Book_09"
local FORGE_ICON = 136241
local COMMISSION_ICON, CRATE_ICON = 134327, 236994
local COMPONENT_HINT = "Alt + clic gauche : plus d'infos."
local COMPONENT_HINT_FONT = "Interface\\AddOns\\BarbaCraft\\Data\\Fonts\\Barlow-Italic.ttf"
local TIP_TYPES = Enum and Enum.TooltipDataType
local PROFESSION_ICON_FALLBACKS = {
    [129] = 135966, -- First Aid
    [164] = 136241, -- Blacksmithing
    [171] = 136240, -- Alchemy
    [182] = 136246, -- Herbalism
    [186] = 136248, -- Mining
    [197] = 136249, -- Tailoring
    [202] = 136243, -- Engineering
    [333] = 136244, -- Enchanting
    [356] = 136245, -- Fishing
    [393] = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", -- Skinning
    [165] = 133611, -- Leatherworking
}
local PROFESSION_FRENCH_NAMES = {
    [129] = "Secourisme",
    [164] = "Forge",
    [165] = "Travail du cuir",
    [171] = "Alchimie",
    [182] = "Herboristerie",
    [185] = "Cuisine",
    [186] = "Minage",
    [197] = "Couture",
    [202] = "Ingénierie",
    [333] = "Enchantement",
    [356] = "Pêche",
    [393] = "Dépeçage",
}
local detailFrame, detailContent, detailSummary, detailHeaderIcon
local bankEstimateTooltipFrame
local detailGeneration, activeItemID = 0, nil
local collapsedDetailCategories = {}
local expandedProfessionDetails = {}
local detailLabelPool, activeDetailLabels, nextDetailLabel = {}, {}, 0
local pendingItemData, requestedItemData = {}, {}
local requestedQuestData, detailWaitingForQuests = {}, {}
local tooltipQuestRows = setmetatable({}, { __mode = "k" })
local queuedTooltipRefresh = setmetatable({}, { __mode = "k" })
local tooltipHints = setmetatable({}, { __mode = "k" })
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
        if demandHas(info, kind) then
            markup[#markup + 1] = NS.MerchantMarkerMarkup(kind)
        end
    end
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

local function groupQuestObjectives(objectives)
    local groups, byTitle, seen, waiting = {}, {}, {}, {}
    for _, objective in ipairs(objectives or {}) do
        local id = objective.questID
        if not seen[id] then
            seen[id] = true
            local title, level, complete = questMetadata(objective)
            level = type(level) == "number" and level > 0 and level or nil
            if not complete then waiting[id] = true end
            local levels
            if title and level then
                levels = byTitle[title] or {}
                byTitle[title] = levels
            end
            local group = levels and levels[level]
            if group then
                if group.amount ~= objective.amount then group.amount = nil end
            else
                group = { questID = id, title = title, level = level, amount = objective.amount }
                groups[#groups + 1] = group
                if levels then levels[level] = group end
            end
        end
    end
    return groups, waiting
end

local function questLine(group, includeAmount)
    local title = group.title or ("Quête n°%d (nom indisponible)"):format(group.questID)
    local level = group.level and ("[%d] "):format(group.level) or ""
    local amount = includeAmount and group.amount and (" × %d"):format(group.amount) or ""
    return level .. title .. amount
end

local function questColor(level)
    local color = level and GetQuestDifficultyColor and GetQuestDifficultyColor(level)
    return color and color.r or 1, color and color.g or 0.82, color and color.b or 0
end

local function dataItemID(data)
    if type(data) ~= "table" then return nil end
    local id = data.id
    if issecretvalue and issecretvalue(id) then return nil end
    return tonumber(id)
end

local function hasDetails(info)
    if not info then return false end
    if info.professions and #info.professions > 0 then return true end
    if info.questObjectives and #info.questObjectives > 0 then return true end
    for _, kind in ipairs({ "quest", "commission", "crate", "quest_indirect", "commission_indirect", "crate_indirect" }) do
        if demandHas(info, kind) then return true end
    end
    return false
end

local function hintFrame(tooltip)
    if tooltipHints[tooltip] ~= nil then return tooltipHints[tooltip] end
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if not label:SetFont(COMPONENT_HINT_FONT, 11) then
        tooltipHints[tooltip] = false
        return nil
    end
    label:SetPoint("TOPLEFT")
    label:SetTextColor(0.76, 0.76, 0.76)
    label:SetText(COMPONENT_HINT)
    frame:SetSize(math.ceil(label:GetStringWidth()), math.ceil(label:GetStringHeight()))
    tooltipHints[tooltip] = frame
    return frame
end

local function addComponentHint(tooltip)
    -- Let the native embedded-frame helper reserve the space and clear the
    -- footer on tooltip reuse. Regular tooltip font strings stay untouched.
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    if GameTooltip_InsertFrame and tooltip.GetLeftLine and tooltip.GetMinimumWidth and
        tooltip.GetCustomLineSpacing and tooltip.NumLines then
        local line = tooltip:GetLeftLine(2)
        local height = line and line:GetLineHeight()
        local width, spacing = tooltip:GetMinimumWidth(), tooltip:GetCustomLineSpacing()
        local lineCount = tooltip:NumLines()
        local secret = issecretvalue and
            (issecretvalue(height) or issecretvalue(width) or issecretvalue(spacing) or issecretvalue(lineCount))
        if not secret and type(height) == "number" and height > 0 and type(width) == "number" and
            (spacing == nil or type(spacing) == "number") and type(lineCount) == "number" and lineCount >= 1 then
            local frame = hintFrame(tooltip)
            if frame then
                if not frame:IsShown() then GameTooltip_InsertFrame(tooltip, frame, 4) end
                return
            end
        end
    end
    tooltip:AddLine(" ")
    tooltip:AddLine(COMPONENT_HINT, 0.76, 0.76, 0.76, true)
end

local function refreshQuestTooltips(questID)
    for tooltip, tracked in pairs(tooltipQuestRows) do
        if tracked.waiting[questID] and not queuedTooltipRefresh[tooltip] and tooltip.IsShown then
            local function refresh()
                queuedTooltipRefresh[tooltip] = nil
                local active = tooltipQuestRows[tooltip]
                if active ~= tracked or not tooltip:IsShown() or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
                if active.markerOwner then
                    if tooltip.GetOwner and tooltip:GetOwner() == active.markerOwner and
                        active.markerOwner.__BarbaCraftDemandItemID == active.itemID then
                        NS.ShowComponentQuestMarkerTooltip(tooltip, active.markerOwner, active.itemID)
                    end
                elseif tooltip.RefreshData and tooltip.GetPrimaryTooltipData and
                    dataItemID(tooltip:GetPrimaryTooltipData()) == active.itemID then
                    tooltip:RefreshData()
                end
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
    local groups, waiting = groupQuestObjectives(info.questObjectives)
    local marker = NS.MerchantMarkerMarkup("quest")
    for _, group in ipairs(groups) do
        if group.title and group.level then
            local r, g, b = questColor(group.level)
            tooltip:AddLine(marker .. " " .. questLine(group), r, g, b, true)
        end
    end
    if next(waiting) then
        tooltipQuestRows[tooltip] = { itemID = itemID, waiting = waiting }
        for id in pairs(waiting) do requestQuestMetadata(id) end
    end
    if hasDetails(info) then addComponentHint(tooltip) end
end

function NS.ShowComponentQuestMarkerTooltip(tooltip, owner, itemID)
    local info = tooltipInfo(itemID)
    local groups, waiting = groupQuestObjectives(info and info.questObjectives)
    tooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local marker = NS.MerchantMarkerMarkup("quest")
    local first = true
    for _, group in ipairs(groups) do
        if group.title and group.level then
            local text = marker .. " " .. questLine(group)
            local r, g, b = questColor(group.level)
            if first then tooltip:SetText(text, r, g, b, 1, true)
            else tooltip:AddLine(text, r, g, b, true) end
            first = false
        end
    end
    if first then tooltip:SetText("Objet recherché pour accomplir une quête.", 1, 0.82, 0, 1, true) end
    tooltipQuestRows[tooltip] = next(waiting) and { itemID = itemID, markerOwner = owner, waiting = waiting } or nil
    for questID in pairs(waiting) do requestQuestMetadata(questID) end
    tooltip:Show()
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

local function professionSkill(professionID)
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local indexes = { GetProfessions() }
    for _, index in pairs(indexes) do
        if type(index) == "number" then
            local values = { GetProfessionInfo(index) }
            local skillLine = NS.CanonicalComponentProfessionID and NS.CanonicalComponentProfessionID(values[7]) or values[7]
            if skillLine == professionID then return values[3], values[4] end
        end
    end
    return nil
end

local function localizedProfessionName(professionID, fallback)
    local preferredName = PROFESSION_FRENCH_NAMES[professionID]
    -- Forever's current French name for this skill line is conventionally
    -- displayed as Secourisme in BarbaCraft, while other profession names come
    -- from the client's native localization.
    if professionID == 129 and preferredName then return preferredName end
    if C_TradeSkillUI and type(C_TradeSkillUI.GetTradeSkillDisplayName) == "function" then
        local name = C_TradeSkillUI.GetTradeSkillDisplayName(professionID)
        if type(name) == "string" and name ~= "" and name ~= UNKNOWN and name ~= "Unknown" then return name end
    end
    return preferredName or fallback or "Métier"
end

local function itemTexture(itemID)
    local _, _, icon = itemQualityName(itemID)
    return icon
end

local function scrollSetRange(scroll, content, rowHeight)
    local height = (content:GetHeight() or 0) - (scroll:GetHeight() or 0)
    scroll:SetVerticalScroll(math.max(0, math.min(height, (scroll:GetVerticalScroll() or 0) + rowHeight)))
end

local function refreshDetailPaneScroll(scroll, content, offset)
    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
    scrollSetRange(scroll, content, offset)
    local height = scroll:GetHeight()
    scroll.__bar:SetShown(height > 0 and content:GetHeight() > height)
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
    detailWaitingForQuests = {}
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

local function makeDemandRows(section, rows)
    local y = 0
    for _, row in ipairs(rows) do
        local interactive = type(row) == "table" and (row.onClick or row.onEnter)
        local parent = section
        local x, rowWidth = 30, USES_WIDTH - 48
        if interactive then
            parent = acquireDetailFrame("demandRow", "Button", section)
            parent:SetPoint("TOPLEFT", section, "TOPLEFT", 30, -y)
            parent:SetSize(rowWidth, 32)
            parent:EnableMouse(true)
            parent.__BarbaCraftDemandRow = row
            x = 0
            parent:SetScript("OnClick", row.onClick)
            parent:SetScript("OnEnter", row.onEnter)
            parent:SetScript("OnLeave", row.onLeave)
        end
        local marker = row.icon and iconMarkup(row.icon) or (row.kind and NS.MerchantMarkerMarkup(row.kind))
        marker = marker and marker .. " " or ""
        local label = createLabel(parent, marker .. row.text, "GameFontHighlight", x, interactive and -4 or -y - 4, rowWidth, 28)
        label:SetTextColor(1, 1, 1)
        if label.SetWordWrap then label:SetWordWrap(true) end
        if label.SetMaxLines then label:SetMaxLines(2) end
        if type(row) == "table" and row.color then label:SetTextColor(row.color.r, row.color.g, row.color.b) end
        if type(row) == "table" and row.resolve then row.resolve(label, marker) end
        y = y + 32
    end
    return y
end

local function itemDemandRow(itemID, quantities, crate)
    local row = { text = "Chargement…", kind = crate and "crate" or nil, icon = crate and CRATE_ICON or nil }
    local generation, selectedItem = detailGeneration, activeItemID
    row.resolve = function(label, marker)
        local name = itemQualityName(itemID, function(loadedItemID, success)
            if generation ~= detailGeneration or selectedItem ~= activeItemID then return end
            label:SetText(marker .. (success and itemQualityName(loadedItemID) or "Nom indisponible"))
        end)
        label:SetText(marker .. name)
    end
    if crate then
        row.onEnter = function(button)
            if not GameTooltip then return end
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            GameTooltip:SetText(itemQualityName(itemID), 1, 0.82, 0, 1, true)
            if #quantities > 0 then
                local label = #quantities == 1 and "Quantité demandée : " or "Quantités possibles : "
                GameTooltip:AddLine(label .. table.concat(quantities, " / "), 1, 1, 1, true)
            end
            GameTooltip:Show()
        end
        row.onLeave = function() if GameTooltip then GameTooltip:Hide() end end
    end
    return row
end

local function questDemandRow(group)
    local r, g, b = questColor(group.level)
    local row = { text = questLine(group), kind = "quest", color = { r = r, g = g, b = b } }
    row.onEnter = function(button)
        if not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(NS.MerchantMarkerMarkup("quest") .. " " .. questLine(group, true),
            r, g, b, 1, true)
        GameTooltip:Show()
    end
    row.onLeave = function() if GameTooltip then GameTooltip:Hide() end end
    return row
end

function NS.GetCommissionPossessionState(itemID)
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
    local state = NS.GetCommissionPossessionState(itemID)
    local row = { text = itemQualityName(itemID), itemID = itemID, kind = "commission", icon = COMMISSION_ICON }
    if state == "owned" then row.color = { r = 1, g = 0.82, b = 0 } -- WoW native gold.
    elseif state == "absent" then row.color = { r = 0.55, g = 0.55, b = 0.55 } end
    local generation, selectedItem = detailGeneration, activeItemID
    row.resolve = function(label, marker)
        local resolved = itemQualityName(itemID, function(loadedID, success)
            if generation ~= detailGeneration or selectedItem ~= activeItemID then return end
            label:SetText(marker .. (success and itemQualityName(loadedID) or "Nom indisponible"))
        end)
        label:SetText(marker .. resolved)
    end
    row.onClick = state == "owned" and function()
        if NS.NavigateToMerchantReputationItem then NS.NavigateToMerchantReputationItem(itemID) end
    end or nil
    row.onEnter = function(button)
        if not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(itemQualityName(itemID), 1, 0.82, 0)
        GameTooltip:AddLine("Commission d’artisan", 0.85, 0.75, 0.5, true)
        GameTooltip:AddLine(request.quantity and ("Quantité demandée : %d"):format(request.quantity) or
            "Quantité demandée inconnue", 1, 1, 1, true)
        local current = NS.GetCommissionPossessionState(itemID)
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

local function setRecipeScrollArrows(view, category, lastOffset, step, wheel)
    local arrows = view.__arrows
    local parent = view:GetParent()
    if not arrows and lastOffset > 0 then
        arrows = {}
        for index, direction in ipairs({ "top", "bottom" }) do
            local button = CreateFrame("Button", nil, parent)
            button:SetSize(14, 14)
            local icon = button:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("CENTER")
            icon:SetSize(12, 8)
            icon:SetAtlas("minimal-scrollbar-arrow-" .. direction)
            button:Hide()
            arrows[index] = button
        end
        view.__arrows = arrows
        view:SetScript("OnHide", function()
            arrows[1]:Hide()
            arrows[2]:Hide()
        end)
    end
    if not arrows or lastOffset <= 0 then
        view:SetScript("OnUpdate", nil)
        if arrows then arrows[1]:Hide(); arrows[2]:Hide() end
        return
    end

    for index, button in ipairs(arrows) do
        local go = index == 1 and -1 or 1
        local point = index == 1 and "TOPRIGHT" or "BOTTOMRIGHT"
        button:SetParent(parent)
        button:ClearAllPoints()
        button:SetPoint(point, parent, point, -4, index == 1 and -3 or 3)
        button:SetScript("OnClick", function() step(go) end)
        button:EnableMouseWheel(true)
        button:SetScript("OnMouseWheel", wheel)
    end
    view:SetScript("OnUpdate", function(self)
        local hovered = category:IsMouseOver() and detailFrame.__scroll:IsMouseOver()
        local offset = self:GetVerticalScroll()
        arrows[1]:SetShown(hovered)
        arrows[2]:SetShown(hovered)
        if hovered then
            arrows[1]:SetEnabled(offset > 0)
            arrows[1]:SetAlpha(offset > 0 and 1 or 0.35)
            arrows[2]:SetEnabled(offset < lastOffset)
            arrows[2]:SetAlpha(offset < lastOffset and 1 or 0.35)
        end
    end)
end

local function makeRecipeRows(parent, group, materialItemID, category)
    local uses = NS.SortComponentRecipeUses and
        NS.SortComponentRecipeUses(group.uses, group.skill, group.skillCap) or group.uses
    local view = acquireDetailFrame("recipeScroll", "ScrollFrame", parent)
    view:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, 0)
    local visibleRows = math.min(3, #uses)
    local viewportHeight = visibleRows * RECIPE_ROW_HEIGHT
    view:SetSize(550, viewportHeight)
    view:EnableMouseWheel(true)
    local content = acquireDetailFrame("recipeContent", "Frame", view)
    content:SetSize(550, #uses * RECIPE_ROW_HEIGHT)
    view:SetScrollChild(content)
    view:SetVerticalScroll(0)
    local function step(direction)
        local current = view:GetVerticalScroll()
        local row = math.floor(current / RECIPE_ROW_HEIGHT + 0.5)
        local nextRow = math.max(0, math.min(#uses - visibleRows, row + direction))
        local offset = nextRow * RECIPE_ROW_HEIGHT
        if offset == current then return false end
        view:SetVerticalScroll(offset)
        return true
    end
    local function wheel(_, delta)
        if delta ~= 0 and not step(delta > 0 and -1 or 1) then
            scrollSetRange(detailFrame.__scroll, detailContent, -delta * RECIPE_ROW_HEIGHT)
        end
    end
    view:SetScript("OnMouseWheel", wheel)
    parent.__recipeScroll = view
    setRecipeScrollArrows(view, category, (#uses - visibleRows) * RECIPE_ROW_HEIGHT, step, wheel)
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
        local spellIcon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(recipe.recipeID)
        icon:SetTexture((recipe.outputItemID and itemTexture(recipe.outputItemID)) or spellIcon)
        if recipe.outputItemID then
            local _, _, _, _, outputLoaded = itemQualityName(recipe.outputItemID)
            if not outputLoaded then itemQualityName(recipe.outputItemID, function()
                if generation == detailGeneration and selectedItem == activeItemID then
                    local texture = select(3, itemQualityName(recipe.outputItemID))
                    icon:SetTexture(texture or spellIcon)
                end
            end) end
        end
        local label = line.__label
        if not label then label = line:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); line.__label = label end
        label:Show()
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", line, "TOPLEFT", 37, -2)
        label:SetWidth(322)
        label:SetHeight(27)
        if label.SetMaxLines then label:SetMaxLines(2) end
        label:SetJustifyV("TOP")
        label:SetJustifyH("LEFT")
        local personalSkill = type(group.skill) == "number" and group.skill > 0
        local progressionFont = personalSkill and "GameFontNormal" or "GameFontNormalSmall"
        local ranges = line.__ranges
        if not ranges then ranges = line:CreateFontString(nil, "OVERLAY"); line.__ranges = ranges end
        ranges:SetFontObject(progressionFont)
        ranges:Show()
        ranges:ClearAllPoints()
        ranges:SetPoint("TOPRIGHT", line, "TOPRIGHT", -4, -5)
        ranges:SetWidth(177)
        ranges:SetHeight(personalSkill and 40 or 34)
        ranges:SetJustifyH("RIGHT")
        ranges:SetJustifyV("TOP")
        if ranges.SetMaxLines then ranges:SetMaxLines(3) end
        if ranges.SetWordWrap then ranges:SetWordWrap(true) end
        local potential = NS.ClassifyComponentRecipePotential and
            NS.ClassifyComponentRecipePotential(recipe, group.skill, group.skillCap) or "unknown"
        local progression
        if potential == "unlearned" then progression = "|cffaaaaaaRecette non apprise|r"
        elseif potential == "inaccessible" then
            progression = ("|cffff2020Requiert %d en %s|r"):format(recipe.skillRequired, group.name)
        elseif potential == "unknown" then progression = "|cffaaaaaaProgression indéterminée|r"
        else progression = NS.FormatComponentRecipeProgression(recipe, group.skill, group.name, group.skillCap) end
        ranges:SetText(progression)
        local skillLines = NS.GetComponentRecipeSkillDetails(recipe)
        local skillArea = line.__skillArea
        if not skillArea then
            skillArea = CreateFrame("Frame", nil, line)
            skillArea:SetAllPoints(ranges)
            skillArea.__BarbaCraftProgressionTooltip = true
            line.__skillArea = skillArea
        end
        skillArea:SetScript("OnEnter", function(area)
            if not GameTooltip then return end
            GameTooltip:SetOwner(area, "ANCHOR_RIGHT")
            GameTooltip:SetText("Plages de progression", 1, 0.82, 0, 1, true)
            for _, skillLine in ipairs(skillLines) do GameTooltip:AddLine(skillLine, 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        skillArea:SetScript("OnLeave", function(area)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(area) then GameTooltip:Hide() end
        end)
        skillArea:SetMouseMotionEnabled(true)
        skillArea:SetMouseClickEnabled(false)
        skillArea:SetShown(progression ~= "" and #skillLines > 0)
        local quantityLabel = line.__quantity
        if not quantityLabel then
            quantityLabel = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            quantityLabel:SetPoint("TOPLEFT", line, "TOPLEFT", 37, -29)
            quantityLabel:SetWidth(322)
            quantityLabel:SetHeight(16)
            quantityLabel:SetJustifyH("LEFT")
            quantityLabel:SetTextColor(0.7, 0.7, 0.7)
            if quantityLabel.SetMaxLines then quantityLabel:SetMaxLines(1) end
            line.__quantity = quantityLabel
        end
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
            if recipe.outputItemID and quality and quality.r then
                local rr, gg, bb = math.floor(quality.r * 255), math.floor(quality.g * 255), math.floor(quality.b * 255)
                label:SetText(("|cff%02x%02x%02x%s|r"):format(rr, gg, bb, outputName))
            else
                label:SetText(outputName)
            end
            quantityLabel:SetText(quantity .. " × " .. materialName)
        end
        line.RefreshName = refreshName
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
            GameTooltip:AddLine(quantityLabel:GetText(), 0.76, 0.76, 0.76, true)
            if recipe.learned ~= nil then GameTooltip:AddLine(recipe.learned and "Apprise" or "Recette non apprise", 0.76, 0.76, 0.76, true) end
            GameTooltip:Show()
        end)
        line:SetScript("OnLeave", function(row)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
        end)
    end
    return view, viewportHeight
end

local function createDetailPane(left, right, width)
    local panel = CreateFrame("Frame", nil, detailFrame, "InsetFrameTemplate3")
    panel:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", left, -31)
    panel:SetPoint("BOTTOMRIGHT", detailFrame, "BOTTOMRIGHT", right, 14)
    local scroll = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 9, -10)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 10)
    scroll:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(width)
    local bar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 5, 0)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 5, 0)
    bar:Hide()
    scroll.__bar = bar
    ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
    scroll:SetPanExtent(28)
    scroll:SetScrollChild(content)
    scroll:HookScript("OnSizeChanged", function(self) refreshDetailPaneScroll(self, content, 0) end)
    return scroll, content
end

local function ensureDetailFrame()
    if detailFrame then return end
    detailFrame = CreateFrame("Frame", "BarbaCraftComponentDetailFrame", UIParent, "PortraitFrameTemplate")
    detailFrame:SetSize(DETAIL_WIDTH, DETAIL_HEIGHT)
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
    opaque:SetColorTexture(0.06, 0.055, 0.05, 1)
    if detailFrame.SetTitle then detailFrame:SetTitle("BarbaCraft – Détails du composant") end
    detailFrame.__summaryScroll, detailSummary = createDetailPane(12, -645, SUMMARY_WIDTH)
    detailFrame.__scroll, detailContent = createDetailPane(290, -11, USES_WIDTH)
    detailHeaderIcon = detailSummary:CreateTexture(nil, "ARTWORK")
end

local function separator(parent, y, width)
    local rule = acquireDetailFrame("detailRule", "Frame", parent)
    rule:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
    rule:SetSize(width, 1)
    if not rule.texture then
        rule.texture = rule:CreateTexture(nil, "ARTWORK")
        rule.texture:SetAllPoints()
        rule.texture:SetColorTexture(0.52, 0.43, 0.29, 0.45)
    end
end

local function heading(parent, y, width, text, icon)
    local markup = icon and iconMarkup(icon)
    local label = createLabel(parent, (markup and markup .. "  " or "") .. text,
        "GameFontNormalLarge", 3, -y, width - 6, 24)
    label:SetTextColor(1, 0.82, 0)
end

local function addCategory(blocks, key, title, icon, layout)
    local category = acquireDetailFrame("category", "Frame", detailContent)
    category:SetSize(USES_WIDTH, CATEGORY_HEADER_HEIGHT)
    blocks[#blocks + 1] = category
    local background = category.__backdrop
    if not background then
        background = category:CreateTexture(nil, "BACKGROUND")
        background:SetPoint("TOPLEFT", category, "TOPLEFT", 1, -2)
        background:SetSize(USES_WIDTH - 4, CATEGORY_HEADER_HEIGHT - 4)
        background:SetAtlas("common-button-list-collapseExpand")
        category.__backdrop = background
    end
    local titleLeft = 34
    if icon then
        local iconButton = category.__professionIconButton
        if not iconButton then
            iconButton = CreateFrame("Button", nil, category)
            iconButton:SetPoint("TOPLEFT", category, "TOPLEFT", 29, -4)
            iconButton:SetSize(22, 22)
            iconButton.texture = iconButton:CreateTexture(nil, "ARTWORK")
            iconButton.texture:SetAllPoints()
            category.__professionIconButton = iconButton
        end
        iconButton.texture:SetTexture(icon)
        iconButton:Show()
        iconButton:EnableMouse(true)
        iconButton:SetScript("OnEnter", function(button)
            if not GameTooltip then return end
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            GameTooltip:SetText(title, 1, 0.82, 0, 1, true)
            GameTooltip:Show()
        end)
        iconButton:SetScript("OnLeave", function(button)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
        end)
        titleLeft = 57
    elseif category.__professionIconButton then
        category.__professionIconButton:Hide()
    end
    local label = createLabel(category, title, "GameFontHighlight", titleLeft, -8, USES_WIDTH - titleLeft - 8, 20)
    label:SetTextColor(1, 1, 1)
    if label.SetMaxLines then label:SetMaxLines(1) end
    local body = acquireDetailFrame("categoryBody", "Frame", category)
    body:SetPoint("TOPLEFT", category, "TOPLEFT", 0, -CATEGORY_HEADER_HEIGHT)
    body:SetWidth(USES_WIDTH)
    category.__body = body
    category.__key = key
    local toggle = acquireDetailFrame("categoryToggle", "Button", category, "CollapseButtonTemplate")
    toggle:SetSize(24, 24)
    toggle:SetPoint("TOPLEFT", category, "TOPLEFT", 3, -3)
    category.__toggle = toggle
    local function apply()
        local collapsed = collapsedDetailCategories[key] == true
        body:SetShown(not collapsed)
        category:SetHeight(CATEGORY_HEADER_HEIGHT + (collapsed and 0 or body:GetHeight()))
        toggle:UpdateCollapsedState(collapsed)
    end
    toggle:SetScript("OnClick", function()
        collapsedDetailCategories[key] = not collapsedDetailCategories[key]
        apply()
        layout()
    end)
    return category, body, apply
end

local function populateDetail(itemID, preserveScroll)
    ensureDetailFrame()
    local outer, left = detailFrame.__scroll, detailFrame.__summaryScroll
    local previousScroll = preserveScroll and outer:GetVerticalScroll() or 0
    local previousSummaryScroll = preserveScroll and left:GetVerticalScroll() or 0
    local previousRecipeScroll = {}
    if preserveScroll then
        for _, category in ipairs(detailFramePools.category or {}) do
            if category:IsShown() and category.__body.__recipeScroll then
                previousRecipeScroll[category.__key] = category.__body.__recipeScroll:GetVerticalScroll()
            end
        end
    else
        collapsedDetailCategories = {}
        expandedProfessionDetails = {}
    end
    if GameTooltip and GameTooltip.GetOwner then
        local owner = GameTooltip:GetOwner()
        if owner and (owner.__BarbaCraftDemandRow or owner.RefreshName or owner.__BarbaCraftProgressionTooltip) then
            GameTooltip:Hide()
        end
    end

    detailGeneration = detailGeneration + 1
    activeItemID = itemID
    resetDetailContent()
    left:SetVerticalScroll(0)
    local info = NS.GetComponentUtilityInfo(itemID) or {}
    detailFrame.itemID = itemID
    local generation = detailGeneration
    local header = createLabel(detailSummary, "", "GameFontNormalLarge", 76, -9, SUMMARY_WIDTH - 79, 58)
    if header.SetMaxLines then header:SetMaxLines(3) end
    if header.SetWordWrap then header:SetWordWrap(true) end
    local function updateIdentity(name, icon, color)
        header:SetText(name)
        header:SetTextColor(color and color.r or 1, color and color.g or 1, color and color.b or 1)
        detailHeaderIcon:SetTexture(icon)
        if detailFrame.SetPortraitToAsset then
            detailFrame:SetPortraitToAsset(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end
    local name, _, icon, qualityColor = itemQualityName(itemID, function(loadedID, success)
        if generation ~= detailGeneration or itemID ~= activeItemID then return end
        if success then
            local localized, _, texture, color = itemQualityName(loadedID)
            updateIdentity(localized, texture, color)
        else
            updateIdentity("Nom indisponible")
        end
    end)
    detailHeaderIcon:SetSize(66, 66)
    detailHeaderIcon:ClearAllPoints()
    detailHeaderIcon:SetPoint("TOPLEFT", detailSummary, "TOPLEFT", 3, -2)
    detailHeaderIcon:Show()
    updateIdentity(name, icon, qualityColor)

    separator(detailSummary, 80, SUMMARY_WIDTH)
    heading(detailSummary, 91, SUMMARY_WIDTH, "Quantités possédées", "Interface\\Icons\\INV_Misc_Coin_01")
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    local bankStatus = NS.GetBankSnapshotStatus and NS.GetBankSnapshotStatus() or { state = bank and "verified" or "unknown" }
    local bagCount = type(bags) == "table" and (bags[itemID] or 0) or nil
    local bankCount = type(bank) == "table" and (bank[itemID] or 0) or nil
    local function stockRow(y, title, value, icon)
        local text = (icon and iconMarkup(icon) .. "  " or "") .. title
        -- Leave enough room for the remembered-bank label and its icon while
        -- preserving a separate, right-aligned value column.
        createLabel(detailSummary, text, "GameFontHighlight", 12, -y, 118, 21):SetTextColor(1, 1, 1)
        local label = createLabel(detailSummary, value, "GameFontHighlight", 132, -y, SUMMARY_WIDTH - 138, 21)
        label:SetTextColor(1, 1, 1)
        label:SetJustifyH("RIGHT")
    end
    stockRow(119, "Sacs", bagCount and tostring(bagCount) or "Inconnus", 133633)
    local bankTitle = bankStatus.state == "remembered" and "Banque mémorisée" or "Banque"
    stockRow(141, bankTitle, bankCount and tostring(bankCount) or "Non vérifiée", "Interface\\Minimap\\Tracking\\Banker")
    separator(detailSummary, 162, SUMMARY_WIDTH)
    local total = bagCount and bankCount and tostring(bagCount + bankCount) or
        ((bagCount or bankCount) and ("≥ %d"):format((bagCount or 0) + (bankCount or 0)) or "Inconnu")
    local totalTitle = bankStatus.state == "remembered" and "Total estimé  " or "Total  "
    local totalLabel = createLabel(detailSummary, totalTitle .. total, "GameFontNormalLarge", 12, -170, SUMMARY_WIDTH - 18, 24)
    totalLabel:SetJustifyH("RIGHT")
    totalLabel:SetTextColor(1, 0.82, 0)
    if bankEstimateTooltipFrame then bankEstimateTooltipFrame:Hide() end
    if bankStatus.state == "remembered" then
        if not bankEstimateTooltipFrame and CreateFrame then
            bankEstimateTooltipFrame = CreateFrame("Frame", nil, detailSummary)
            bankEstimateTooltipFrame:EnableMouse(true)
            bankEstimateTooltipFrame:SetScript("OnEnter", function(frame)
            if not GameTooltip then return end
            GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
            GameTooltip:SetText("Relevé bancaire mémorisé", 1, 0.82, 0)
            GameTooltip:AddLine("Dernière vérification : " ..
                    (NS.FormatBankSnapshotTime and NS.FormatBankSnapshotTime(frame.verifiedAt) or "date inconnue"), 1, 1, 1, true)
            GameTooltip:Show()
            end)
            bankEstimateTooltipFrame:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        end
        if bankEstimateTooltipFrame then
            bankEstimateTooltipFrame.verifiedAt = bankStatus.verifiedAt
            bankEstimateTooltipFrame:ClearAllPoints()
            bankEstimateTooltipFrame:SetAllPoints(totalLabel)
            bankEstimateTooltipFrame:Show()
        end
    end

    local grouped, professions = {}, {}
    local practiced = NS.GetPracticedComponentUtilityProfessions and NS.GetPracticedComponentUtilityProfessions() or {}
    for _, use in ipairs(info.recipes or {}) do
        local recipe = use.recipe
        local id = recipe.professionID
        local group = grouped[id]
        if not group then
            group = { id = id, uses = {}, name = localizedProfessionName(id, recipe.professionName),
                icon = professionIconFor({ id = id, icon = recipe.professionIcon }), practiced = practiced[id] == true }
            if group.practiced then group.skill, group.skillCap = professionSkill(id) end
            grouped[id] = group
            professions[#professions + 1] = group
        end
        group.uses[#group.uses + 1] = use
    end
    table.sort(professions, function(a, b)
        if a.practiced ~= b.practiced then return a.practiced end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)

    local y = 201
    if #professions > 0 then
        separator(detailSummary, y, SUMMARY_WIDTH)
        heading(detailSummary, y + 9, SUMMARY_WIDTH, "Métiers utilisateurs", FORGE_ICON)
        y = y + 36
        for _, group in ipairs(professions) do
            local text = (group.icon and iconMarkup(group.icon) .. "  " or "") .. group.name
            if group.skill then text = text .. (" |cff80e349(%d)|r"):format(group.skill) end
            local label = createLabel(detailSummary, text, "GameFontHighlight", 11, -y, SUMMARY_WIDTH - 14, 25)
            if label.SetMaxLines then label:SetMaxLines(2) end
            label:SetTextColor(1, 1, 1)
            y = y + 27
        end
    end

    local uses = {}
    local function addUses(key, title, rows, icon)
        if #rows > 0 then uses[#uses + 1] = { key = key, title = title, rows = rows, icon = icon } end
    end
    local quests
    quests, detailWaitingForQuests = groupQuestObjectives(info.questObjectives)
    local questRows = {}
    for _, group in ipairs(quests) do
        if group.title and group.level then questRows[#questRows + 1] = questDemandRow(group) end
    end
    for questID in pairs(detailWaitingForQuests) do requestQuestMetadata(questID) end
    addUses("quest", "Quêtes", questRows, "Interface\\GossipFrame\\AvailableQuestIcon")

    local commissions, seenCommissions = {}, {}
    for _, request in ipairs(info.commissionRequests or {}) do
        local id = request.commissionItemID
        if not seenCommissions[id] then
            seenCommissions[id] = true
            commissions[#commissions + 1] = commissionDemandRow(request)
        end
    end
    addUses("commission", "Commissions d’artisans", commissions, COMMISSION_ICON)

    local crates, crateIDs, quantitiesByCrate = {}, {}, {}
    for _, request in ipairs(info.crateRequests or {}) do
        local id = request.crateItemID
        local quantities = quantitiesByCrate[id]
        if not quantities then
            quantities = {}
            quantitiesByCrate[id] = quantities
            crateIDs[#crateIDs + 1] = id
        end
        if request.quantity then quantities[request.quantity] = true end
    end
    table.sort(crateIDs)
    for _, id in ipairs(crateIDs) do
        local amounts = {}
        for amount in pairs(quantitiesByCrate[id]) do amounts[#amounts + 1] = amount end
        table.sort(amounts)
        crates[#crates + 1] = itemDemandRow(id, amounts, true)
    end
    addUses("crate", "Caisses détournées", crates, CRATE_ICON)

    local indirect, seenIndirect = {}, {}
    for _, use in ipairs(info.indirectUses or {}) do
        local id = use.productItemID
        if not seenIndirect[id] then
            seenIndirect[id] = true
            indirect[#indirect + 1] = itemDemandRow(id)
        end
    end
    addUses("indirect", "Utilisations indirectes", indirect, JOURNAL_ICON)

    if #uses > 0 then
        separator(detailSummary, y, SUMMARY_WIDTH)
        heading(detailSummary, y + 9, SUMMARY_WIDTH, "Autres utilisations", JOURNAL_ICON)
        y = y + 36
        for _, group in ipairs(uses) do
            local summary = ("%s  %s"):format(iconMarkup(group.icon), group.title)
            createLabel(detailSummary, summary, "GameFontHighlight", 12, -y, SUMMARY_WIDTH - 48, 23):SetTextColor(1, 1, 1)
            local count = createLabel(detailSummary, tostring(#group.rows), "GameFontHighlight", SUMMARY_WIDTH - 36, -y, 30, 21)
            count:SetJustifyH("RIGHT")
            count:SetTextColor(1, 0.82, 0)
            y = y + 24
        end
    end
    detailSummary:SetHeight(y + 8)
    refreshDetailPaneScroll(left, detailSummary, previousSummaryScroll)

    local blocks = {}
    local function layout()
        local offset = 0
        for _, block in ipairs(blocks) do
            block:ClearAllPoints()
            block:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 0, -offset)
            offset = offset + block:GetHeight() + 5
        end
        detailContent:SetHeight(offset + 8)
        refreshDetailPaneScroll(outer, detailContent, 0)
    end
    local function addHeading(title, texture, divided)
        local headerBlock = acquireDetailFrame("detailHeading", "Frame", detailContent)
        headerBlock:SetSize(USES_WIDTH, divided and 32 or 25)
        if divided then separator(headerBlock, 1, USES_WIDTH) end
        heading(headerBlock, divided and 9 or 2, USES_WIDTH, title, texture)
        blocks[#blocks + 1] = headerBlock
    end
    if #professions > 0 then
        addHeading("Recettes utilisant ce composant", FORGE_ICON)
        for _, group in ipairs(professions) do
            local title = group.name
            if group.skill then title = title .. ("  |cff80e349%d|r"):format(group.skill) end
            local category, body, apply = addCategory(blocks, group.id, title, group.icon, layout)
            if body.__progressRecipes then
                body.__progressRecipes:Hide()
                body.__progressRecipes:SetParent(nil)
                body.__progressRecipes = nil
            end
            -- Show the same expandable recipe detail for unpracticed jobs, but
            -- keep their progression summary neutral because their rank is unknown.
            local summary = acquireDetailFrame("progressSummary", "Frame", body)
            summary:SetPoint("TOPLEFT", body, "TOPLEFT", 30, -7)
            summary:SetSize(USES_WIDTH - 48, 42)
            if not summary.__label then
                summary.__label = summary:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                summary.__label:SetPoint("TOPLEFT", summary, "TOPLEFT", 0, 0)
                summary.__label:SetWidth(USES_WIDTH - 52)
                summary.__label:SetJustifyH("LEFT")
                summary.__label:SetJustifyV("TOP")
                if summary.__label.SetWordWrap then summary.__label:SetWordWrap(true) end
            end
            local analysis = NS.GetComponentProfessionProgressSummary and
                NS.GetComponentProfessionProgressSummary(group.uses, group.id, group.name,
                    group.practiced and group.skill or nil, group.practiced and group.skillCap or nil) or
                { tier = "unknown", text = "La progression ne peut pas être déterminée avec les recettes vérifiées." }
            if not group.practiced then
                analysis = { tier = "unknown", text = "Ce composant est utilisé en " .. group.name .. "." }
            end
            summary.__label:SetText(analysis.text)
            local color = analysis.tier == "orange" and {1, 0.5, 0.25} or
                analysis.tier == "yellow" and {1, 0.82, 0} or
                analysis.tier == "green" and {0.25, 1, 0.25} or
                analysis.tier == "capped" and {1, 0.8, 0.35} or
                analysis.tier == "inaccessible" and {1, 0.2, 0.2} or {0.68, 0.68, 0.68}
            summary.__label:SetTextColor(color[1], color[2], color[3])
            local summaryHeight = math.max(24, summary.__label.GetStringHeight and summary.__label:GetStringHeight() or 24)
            summary:SetHeight(summaryHeight)
            local toggle = acquireDetailFrame("progressToggle", "Button", body)
            toggle:SetSize(174, 22)
            toggle:SetPoint("TOPLEFT", body, "TOPLEFT", 30, -(summaryHeight + 13))
            toggle.__expanded = expandedProfessionDetails[group.id] == true
            body.__progressToggle = toggle
            if not toggle.__label then
                toggle.__label = toggle:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                toggle.__label:SetAllPoints()
                toggle.__label:SetJustifyH("LEFT")
                toggle.__label:SetTextColor(1, 0.82, 0)
            end
            toggle.__label:SetText(toggle.__expanded and "Masquer les précisions" or "Afficher les précisions")
            toggle:SetScript("OnClick", function(button)
                button.__expanded = not button.__expanded
                expandedProfessionDetails[group.id] = button.__expanded
                button.__label:SetText(button.__expanded and "Masquer les précisions" or "Afficher les précisions")
                local detail = body.__progressRecipes
                if button.__expanded and not detail then
                    detail = acquireDetailFrame("progressRecipes", "Frame", body)
                    detail:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -(summaryHeight + 40))
                    detail:SetWidth(USES_WIDTH)
                    detail:SetHeight(math.min(3, #group.uses) * RECIPE_ROW_HEIGHT)
                    body.__progressRecipes = detail
                    local view = makeRecipeRows(detail, group, itemID, category)
                    body.__recipeScroll = view
                    local offset = previousRecipeScroll[group.id]
                    if offset and view then view:SetVerticalScroll(math.min(offset,
                        math.max(0, #group.uses - 3) * RECIPE_ROW_HEIGHT)) end
                end
                if detail then detail:SetShown(button.__expanded) end
                local detailHeight = detail and detail:GetHeight() or math.min(3, #group.uses) * RECIPE_ROW_HEIGHT
                body:SetHeight(summaryHeight + 41 + (button.__expanded and detailHeight or 0))
                apply()
                layout()
            end)
            body:SetHeight(summaryHeight + 41)
            if toggle.__expanded and toggle.GetScript then
                local onClick = toggle:GetScript("OnClick")
                if onClick then onClick(toggle) end
            end
            apply()
        end
    end
    if #uses > 0 then
        addHeading("Autres utilisations", JOURNAL_ICON, #professions > 0)
        for _, group in ipairs(uses) do
            local _, body, apply = addCategory(blocks, group.key, ("%s  (%d)"):format(group.title, #group.rows), group.icon, layout)
            body:SetHeight(makeDemandRows(body, group.rows))
            apply()
        end
    end
    layout()
    scrollSetRange(outer, detailContent, previousScroll)
    detailFrame:Show()
end

function NS.ShowComponentUtilityDetail(itemID)
    if type(itemID) == "number" and itemID > 0 then
        local preserve = activeItemID == itemID and detailFrame and detailFrame:IsShown()
        populateDetail(itemID, preserve)
    end
end

function NS.RefreshOpenComponentUtilityDetail()
    if detailFrame and detailFrame:IsShown() and activeItemID then populateDetail(activeItemID, true) end
end

local function openCurrentTooltipItem(button)
    if button ~= "LeftButton" or type(IsAltKeyDown) ~= "function" or not IsAltKeyDown() then return end
    if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() then return end
    local tooltip = ItemRefTooltip and ItemRefTooltip:IsShown() and ItemRefTooltip or GameTooltip
    if not tooltip or not tooltip:IsShown() then return end
    local itemID = tooltipItem(tooltip)
    if itemID then
        local record = NS.GetMerchantReputationRecord and NS.GetMerchantReputationRecord(itemID)
        if record and record.category == "crates" and NS.NavigateToMerchantReputationItem and
            NS.NavigateToMerchantReputationItem(itemID) then return end
        NS.ShowComponentUtilityDetail(itemID)
    end
end

local function installTooltipHook(tooltip)
    if not tooltip or tooltip.__BarbaCraftComponentHook then return end
    if type(tooltip.HasScript) ~= "function" or type(tooltip.HookScript) ~= "function" or
        tooltip:HasScript("OnHide") ~= true then return end
    local installed = tooltip:HookScript("OnHide", function(self)
        self.__BarbaCraftComponentIconsFor = nil
        tooltipQuestRows[self] = nil
        local hint = tooltipHints[self]
        if hint then hint:Hide() end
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
hookDriver:RegisterEvent("SKILL_LINES_CHANGED")
hookDriver:RegisterEvent("NEW_RECIPE_LEARNED")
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
        local updateDetail = detailWaitingForQuests[button]
        detailWaitingForQuests[button] = nil
        if success and updateDetail and detailFrame and detailFrame:IsShown() and activeItemID then
            populateDetail(activeItemID, true)
        end
        if success then refreshQuestTooltips(button) end
    elseif (event == "PLAYER_LEVEL_UP" or event == "SKILL_LINES_CHANGED" or event == "NEW_RECIPE_LEARNED" or event == "BAG_UPDATE_DELAYED" or
        event == "PLAYERBANKSLOTS_CHANGED" or event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED") and
        detailFrame and detailFrame:IsShown() and activeItemID then
        NS.RefreshOpenComponentUtilityDetail()
    end
end)
