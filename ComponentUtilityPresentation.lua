local _, NS = ...

local ICON_SIZE = 16
local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local AUCTION_ICON = "Interface\\AuctionFrame\\UI-AuctionFrame-Auctioneer"
local CRATE_ICON_ITEM = 248682
local TIP_TYPES = Enum and Enum.TooltipDataType
local detailFrame, detailContent, detailHeaderIcon
local detailGeneration, activeItemID = 0, nil
local detailLabelPool, activeDetailLabels, nextDetailLabel = {}, {}, 0
local pendingItemData, requestedItemData = {}, {}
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
    if type(link) ~= "string" then return nil end
    local id = tonumber(link:match("item:(%d+)"))
    return id and id > 0 and id or nil
end

local function tooltipItem(tooltip)
    if not tooltip then return nil end
    if TooltipUtil and type(TooltipUtil.GetDisplayedItem) == "function" then
        local _, link, itemID = TooltipUtil.GetDisplayedItem(tooltip)
        if type(itemID) == "number" and itemID > 0 then return itemID end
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

local function demandHas(info, kind)
    return (info.demands or {})[kind] == true
end

local function professionIconFor(profession)
    local path = texturePath(profession.icon)
    if path then return path end
    if C_TradeSkillUI and type(C_TradeSkillUI.GetTradeSkillTexture) == "function" then
        local ok, texture = pcall(C_TradeSkillUI.GetTradeSkillTexture, profession.id)
        if ok then return texturePath(texture) end
    end
    return nil
end

local function iconLine(itemID)
    local info = NS.GetComponentUtilityInfo and NS.GetComponentUtilityInfo(itemID) or nil
    if not info then return nil end
    local icons, seen = {}, {}
    for _, profession in ipairs(info.professions or {}) do
        local texture = professionIconFor(profession)
        if texture and not seen["p:" .. profession.id] then
            seen["p:" .. profession.id] = true
            icons[#icons + 1] = texture
        end
    end
    if demandHas(info, "quest") then icons[#icons + 1] = QUEST_ICON end
    if demandHas(info, "commission") and NS.GetMerchantReputationFactionTabardIcon then
        local tabard = texturePath(NS.GetMerchantReputationFactionTabardIcon())
        if tabard then icons[#icons + 1] = tabard end
    end
    if demandHas(info, "crate") then
        local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(CRATE_ICON_ITEM)
        icons[#icons + 1] = texturePath(icon) or "Interface\\Icons\\INV_Misc_Crate_01"
    end
    if info.canRecommendAuction then icons[#icons + 1] = AUCTION_ICON end
    if #icons == 0 then return nil end
    local markup = {}
    for _, texture in ipairs(icons) do markup[#markup + 1] = iconMarkup(texture) end
    return table.concat(markup, " ")
end

NS.BuildComponentUtilityIconMarkup = iconLine

local function addTooltipIcons(tooltip, data)
    if not tooltip or type(tooltip.AddLine) ~= "function" then return end
    local itemID = (type(data) == "table" and tonumber(data.id)) or tooltipItem(tooltip)
    if not itemID or tooltip.__BarbaCraftComponentIconsFor == itemID then return end
    local line = iconLine(itemID)
    if line then
        tooltip:AddLine(line, 1, 1, 1, true)
        tooltip.__BarbaCraftComponentIconsFor = itemID
    end
end

local function itemQualityName(itemID, onLoaded)
    local name, link, quality, icon
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        local info = C_Item.GetItemInfo(itemID)
        if type(info) == "table" then
            name, link, quality, icon = info.itemName or info.name, info.itemLink, info.itemQuality or info.quality, info.icon
        end
    elseif type(GetItemInfo) == "function" then
        name, link, quality, _, _, _, _, _, _, icon = GetItemInfo(itemID)
    end
    if not name and onLoaded and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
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
    for _, index in ipairs(indexes) do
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
        if type(name) == "string" and name ~= "" then return name end
    end
    return fallback or "Métier"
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

local function appendSection(y, title, rows)
    if not detailContent then return y end
    local heading = createLabel(detailContent, title, "GameFontNormalLarge", 12, -y, 590, 24)
    heading:SetTextColor(1, 0.82, 0)
    y = y + 28
    for _, row in ipairs(rows or {}) do
        local label = createLabel(detailContent, "• " .. (type(row) == "table" and row.text or row), "GameFontHighlight", 22, -y, 570, 22)
        if type(row) == "table" and row.resolve then row.resolve(label) end
        y = y + 22
    end
    return y + 8
end

local function itemDemandRow(prefix, itemID, quantity, confidence)
    local suffix = quantity and (" × " .. quantity) or " · quantité inconnue"
    if confidence == "partial" then suffix = suffix .. " · association partielle" end
    local row = { text = prefix .. " — Chargement…" .. suffix }
    local generation, selectedItem = detailGeneration, activeItemID
    row.resolve = function(label)
        local name = itemQualityName(itemID, function(loadedItemID, success)
            if generation ~= detailGeneration or selectedItem ~= activeItemID then return end
            label:SetText("• " .. prefix .. " — " .. (success and itemQualityName(loadedItemID) or "Nom indisponible") .. suffix)
        end)
        label:SetText("• " .. prefix .. " — " .. name .. suffix)
    end
    return row
end

local function makeRecipeRows(parent, uses, materialItemID)
    table.sort(uses, function(a, b)
        local aLevel, bLevel = a.recipe.skillRequired or math.huge, b.recipe.skillRequired or math.huge
        if aLevel ~= bLevel then return aLevel < bLevel end
        return (a.recipe.name or "") < (b.recipe.name or "")
    end)
    local view = acquireDetailFrame("recipeScroll", "ScrollFrame", parent, "UIPanelScrollFrameTemplate")
    view:SetPoint("TOPLEFT", parent, "TOPLEFT", 22, -28)
    view:SetSize(570, 66)
    view:EnableMouseWheel(true)
    local content = acquireDetailFrame("recipeContent", "Frame", view)
    content:SetSize(540, math.max(66, #uses * 22))
    view:SetScrollChild(content)
    view:SetVerticalScroll(0)
    view:SetScript("OnMouseWheel", function(self, delta) scrollSetRange(self, content, -delta * 22) end)
    parent.__recipeScroll = view
    local nativeBar = view.ScrollBar
    if nativeBar then nativeBar:SetShown(#uses > 3) end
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
        line:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * 22)
        line:SetSize(535, 22)
        local icon = line.__itemIcon
        if not icon then icon = line:CreateTexture(nil, "ARTWORK"); line.__itemIcon = icon end
        icon:Show()
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", line, "LEFT", 0, -2)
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
        if not label then label = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); line.__label = label end
        label:Show()
        label:SetPoint("LEFT", icon, "RIGHT", 5, 0)
        label:SetWidth(505)
        label:SetJustifyH("LEFT")
        local difficultyText
        if recipe.orangeAt or recipe.yellowAt or recipe.greenAt or recipe.grayAt then
            difficultyText = ("|cffff8040O %s|r |cffffff00J %s|r |cff00ff00V %s|r |cff808080G %s|r")
                :format(recipe.orangeAt or "?", recipe.yellowAt or "?", recipe.greenAt or "?", recipe.grayAt or "?")
        else
            difficultyText = "Seuils inconnus"
        end
        local learned = recipe.learned == true and "Apprise" or recipe.learned == false and "Non apprise" or "À vérifier"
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
            local text = outputName .. " · " .. quantity .. " × " .. materialName .. "  ·  " .. difficultyText .. "  ·  " .. learned
            if recipe.outputItemID and quality and quality.r then
                local rr, gg, bb = math.floor(quality.r * 255), math.floor(quality.g * 255), math.floor(quality.b * 255)
                label:SetText(("|cff%02x%02x%02x%s|r · %s × %s  ·  %s  ·  %s")
                    :format(rr, gg, bb, outputName, quantity, materialName, difficultyText, learned))
            else
                label:SetText(text)
            end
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
    end
end

local function ensureDetailFrame()
    if detailFrame then return end
    detailFrame = CreateFrame("Frame", "BarbaCraftComponentDetailFrame", UIParent, "BackdropTemplate")
    detailFrame:SetSize(660, 500)
    detailFrame:SetPoint("CENTER")
    detailFrame:SetFrameStrata("DIALOG")
    detailFrame:SetMovable(true)
    detailFrame:EnableMouse(true)
    detailFrame:RegisterForDrag("LeftButton")
    detailFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    detailFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    detailFrame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    detailFrame:SetClampedToScreen(true)
    detailFrame:SetMovable(true)
    detailFrame:Hide()
    table.insert(UISpecialFrames, "BarbaCraftComponentDetailFrame")

    local close = CreateFrame("Button", nil, detailFrame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", detailFrame, "TOPRIGHT", -4, -4)
    local outer = CreateFrame("ScrollFrame", nil, detailFrame, "UIPanelScrollFrameTemplate")
    outer:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 18, -18)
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
    pendingItemData, requestedItemData = {}, {}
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
    end)
    headerIcon:SetSize(42, 42)
    headerIcon:ClearAllPoints()
    headerIcon:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 8, -8)
    headerIcon:SetTexture(icon)
    headerIcon:Show()
    header = createLabel(detailContent, name, "GameFontNormalLarge", 60, -8, 520, 28)
    if color then header:SetTextColor(color.r, color.g, color.b) end
    local itemLine = createLabel(detailContent, "Usages vérifiés des recettes · noms français chargés depuis le client", "GameFontDisableSmall", 60, -34, 520, 20)
    local y = 62
    local grouped = {}
    for _, use in ipairs((info and info.recipes) or {}) do
        local id = use.recipe.professionID
        local group = grouped[id] or { profession = use.recipe, uses = {} }
        group.uses[#group.uses + 1] = use
        grouped[id] = group
    end
    local groups = {}
    for id, group in pairs(grouped) do group.id = id; groups[#groups + 1] = group end
    table.sort(groups, function(a, b) return (a.profession.professionName or "") < (b.profession.professionName or "") end)
    for _, group in ipairs(groups) do
        local category = acquireDetailFrame("category", "Frame", detailContent)
        category:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 0, -y)
        category:SetSize(590, 104)
        local professionName = localizedProfessionName(group.id, group.profession.professionName)
        local skill = professionLevel(group.id)
        local skillText = skill and (" (%d)"):format(skill) or ""
        local iconObject = category.__professionIcon
        if not iconObject then iconObject = category:CreateTexture(nil, "ARTWORK"); category.__professionIcon = iconObject end
        iconObject:Show()
        iconObject:SetSize(18, 18)
        iconObject:SetPoint("TOPLEFT", category, "TOPLEFT", 8, -4)
        iconObject:SetTexture(professionIconFor({ id = group.id, icon = group.profession.professionIcon }))
        local orangeRanges = NS.MergeComponentOrangeRanges and NS.MergeComponentOrangeRanges(group.uses and (function()
            local values = {}
            for _, use in ipairs(group.uses) do values[#values + 1] = use.recipe end
            return values
        end)() or {}) or {}
        local rangeLabel = ""
        if #orangeRanges > 0 then
            local parts = {}
            for _, range in ipairs(orangeRanges) do parts[#parts + 1] = ("%d–%d"):format(range.first, range.last) end
            rangeLabel = " (" .. table.concat(parts, ", ") .. ")"
        end
        local title = category.__title
        if not title then title = category:CreateFontString(nil, "OVERLAY", "GameFontNormal"); category.__title = title end
        title:Show()
        title:ClearAllPoints()
        title:SetPoint("LEFT", iconObject, "RIGHT", 6, 0)
        title:SetText(professionName .. skillText .. rangeLabel)
        title:SetWidth(480)
        title:SetJustifyH("LEFT")
        local toggle = acquireDetailFrame("categoryToggle", "Button", category, "UIPanelButtonTemplate")
        toggle:SetSize(60, 20)
        toggle:SetPoint("TOPRIGHT", category, "TOPRIGHT", -4, -2)
        toggle:SetText("Replier")
        local collapsed = false
        makeRecipeRows(category, group.uses, itemID)
        toggle:SetScript("OnClick", function(button)
            collapsed = not collapsed
            category:SetHeight(collapsed and 26 or 104)
            category.__recipeScroll:SetShown(not collapsed)
            button:SetText(collapsed and "Déplier" or "Replier")
        end)
        y = y + 108
    end
    local demandRows = {}
    local demands = info and info.demands or {}
    if demands.quest then
        for _, objective in ipairs(info.questObjectives or {}) do
            local questID = objective.questID
            local title = C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" and C_QuestLog.GetTitleForQuestID(questID) or nil
            local level = C_QuestLog and type(C_QuestLog.GetQuestDifficultyLevel) == "function" and C_QuestLog.GetQuestDifficultyLevel(questID) or nil
            local levelText = type(level) == "number" and level > 0 and tostring(level) or "inconnu"
            local questName = type(title) == "string" and title ~= "" and title or "Nom de quête indisponible"
            local quantity = type(objective.amount) == "number" and (" × " .. objective.amount) or " · quantité inconnue"
            demandRows[#demandRows + 1] = ("Objectif de niveau %s — %s%s"):format(levelText, questName, quantity)
        end
        if #(info.questObjectives or {}) == 0 then demandRows[#demandRows + 1] = "Objectif de quête classique — nom et quantité non disponibles." end
    elseif demands.quest_indirect then
        demandRows[#demandRows + 1] = "Composant d’une recette liée à une quête classique."
    end
    if demands.commission then
        for _, request in ipairs(info.commissionRequests or {}) do
            demandRows[#demandRows + 1] = itemDemandRow("Commission d’artisan", request.commissionItemID, request.quantity, request.confidence)
        end
        if #(info.commissionRequests or {}) == 0 then demandRows[#demandRows + 1] = "Commission d’artisan — nom ou quantité non disponibles." end
    elseif demands.commission_indirect then
        demandRows[#demandRows + 1] = "Composant d’une recette de commission; ce composant n’est pas le produit demandé directement."
    end
    if demands.crate then
        for _, request in ipairs(info.crateRequests or {}) do
            demandRows[#demandRows + 1] = itemDemandRow("Caisse détournée", request.crateItemID, request.quantity)
        end
        if #(info.crateRequests or {}) == 0 then demandRows[#demandRows + 1] = "Caisse détournée — nom ou quantité non disponibles." end
    elseif demands.crate_indirect then
        demandRows[#demandRows + 1] = "Composant d’une recette liée à une caisse détournée."
    end
    if #demandRows > 0 then y = appendSection(y, "Autres utilisations identifiées", demandRows) end
    local statusText = info and info.reason or "Les données disponibles ne permettent pas de déterminer son utilité restante."
    y = appendSection(y, "Analyse BarbaCraft", { statusText })
    detailContent:SetHeight(math.max(y + 20, 90))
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
    end
end)
