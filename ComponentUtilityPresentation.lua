local _, NS = ...

local ICON_SIZE = 16
local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local COMMISSION_ICON = "Interface\\Icons\\INV_Shirt_GuildTabard_01"
local AUCTION_ICON = "Interface\\AuctionFrame\\UI-AuctionFrame-Auctioneer"
local CRATE_ICON_ITEM = 248682
local TIP_TYPES = Enum and Enum.TooltipDataType
local detailFrame, detailContent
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

local function demandHas(info, prefix)
    for kind in pairs(info.demands or {}) do
        if kind == prefix or kind:match("^" .. prefix .. "_indirect$") then return true end
    end
    return false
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
    if demandHas(info, "commission") then icons[#icons + 1] = COMMISSION_ICON end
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

local function itemQualityName(itemID)
    local name, link, quality, _, _, _, _, _, _, icon
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, info = pcall(C_Item.GetItemInfo, itemID)
        if ok and type(info) == "table" then
            name, link, quality, icon = info.itemName or info.name, info.itemLink, info.itemQuality or info.quality, info.icon
        end
    end
    if not name and type(GetItemInfo) == "function" then
        local ok
        ok, name, link, quality, _, _, _, _, _, icon = pcall(GetItemInfo, itemID)
        if not ok then name = nil end
    end
    local color = type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return name or ("Objet " .. itemID), link, icon, color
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

local function itemTexture(itemID)
    local _, _, icon = itemQualityName(itemID)
    return icon
end

local function scrollSetRange(scroll, content, rowHeight)
    local height = (content:GetHeight() or 0) - (scroll:GetHeight() or 0)
    scroll:SetVerticalScroll(math.max(0, math.min(height, (scroll:GetVerticalScroll() or 0) + rowHeight)))
end

local function createLabel(parent, text, template, x, y, width, height)
    local label = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetWidth(width)
    label:SetHeight(height)
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    label:SetText(text or "")
    return label
end

local function appendSection(y, title, rows)
    if not detailContent then return y end
    local heading = createLabel(detailContent, title, "GameFontNormalLarge", 12, -y, 590, 24)
    heading:SetTextColor(1, 0.82, 0)
    y = y + 28
    for _, row in ipairs(rows or {}) do
        createLabel(detailContent, "• " .. row, "GameFontHighlight", 22, -y, 570, 22)
        y = y + 22
    end
    return y + 8
end

local function makeRecipeRows(parent, uses, materialItemID)
    table.sort(uses, function(a, b)
        local aLevel, bLevel = a.recipe.skillRequired or math.huge, b.recipe.skillRequired or math.huge
        if aLevel ~= bLevel then return aLevel < bLevel end
        return (a.recipe.name or "") < (b.recipe.name or "")
    end)
    local view = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    view:SetPoint("TOPLEFT", parent, "TOPLEFT", 22, -28)
    view:SetSize(570, 66)
    view:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, view)
    content:SetSize(540, math.max(66, #uses * 22))
    view:SetScrollChild(content)
    view:SetScript("OnMouseWheel", function(self, delta) scrollSetRange(self, content, -delta * 22) end)
    parent.__recipeScroll = view
    local nativeBar = view.ScrollBar
    if nativeBar and #uses <= 3 then nativeBar:Hide() end
    for i, use in ipairs(uses) do
        local recipe = use.recipe
        local line = CreateFrame("Frame", nil, content)
        line:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * 22)
        line:SetSize(535, 22)
        local icon = line:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", line, "LEFT", 0, -2)
        icon:SetTexture(itemTexture(recipe.outputItemID))
        local materialName = select(1, itemQualityName(materialItemID))
        local name = recipe.name or itemQualityName(recipe.outputItemID)
        local difficulty = ({ orange = "Orange", yellow = "Jaune", green = "Vert", gray = "Gris" })[recipe.relativeDifficulty] or "Inconnue"
        local learned = recipe.learned and "Apprise" or "Non apprise"
        local quantity = tostring(use.quantity or "?")
        local text = ("%s — %s × %s · difficulté actuelle : %s · %s"):format(name, quantity, materialName or "composant", difficulty, learned)
        local label = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", icon, "RIGHT", 5, 0)
        label:SetWidth(505)
        label:SetJustifyH("LEFT")
        label:SetText(text)
        if recipe.orangeAt or recipe.yellowAt or recipe.greenAt or recipe.grayAt then
            label:SetText(text .. (" · |cffff8040Orange %s|r |cffffff00Jaune %s|r |cff00ff00Vert %s|r |cff808080Gris %s|r")
                :format(recipe.orangeAt or "?", recipe.yellowAt or "?", recipe.greenAt or "?", recipe.grayAt or "?"))
        else
            label:SetText(text .. " · seuils non fournis par le client")
        end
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
end

local function populateDetail(itemID)
    ensureDetailFrame()
    for _, child in ipairs({ detailContent:GetChildren() }) do child:Hide(); child:SetParent(nil) end
    local info = NS.GetComponentUtilityInfo(itemID)
    local name, link, icon, color = itemQualityName(itemID)
    local headerIcon = detailContent:CreateTexture(nil, "ARTWORK")
    headerIcon:SetSize(42, 42)
    headerIcon:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 8, -8)
    headerIcon:SetTexture(icon)
    local header = createLabel(detailContent, name, "GameFontNormalLarge", 60, -8, 520, 28)
    if color then header:SetTextColor(color.r, color.g, color.b) end
    local itemLine = createLabel(detailContent, ("Objet ID %d — Build %s"):format(itemID, info and NS.GetComponentUtilityScanStatus().build or "inconnu"), "GameFontDisableSmall", 60, -34, 520, 20)
    itemLine:SetText(("Objet ID %d — Build %s"):format(itemID, NS.GetComponentUtilityScanStatus().build or "inconnu"))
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
        local category = CreateFrame("Frame", nil, detailContent)
        category:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 0, -y)
        category:SetSize(590, 104)
        local professionName = group.profession.professionName or "Profession"
        local skill = professionLevel(group.id)
        local skillText = skill and (" (%d)"):format(skill) or ""
        local iconObject = category:CreateTexture(nil, "ARTWORK")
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
        local title = category:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("LEFT", iconObject, "RIGHT", 6, 0)
        title:SetText(professionName .. skillText .. rangeLabel)
        title:SetWidth(480)
        title:SetJustifyH("LEFT")
        local toggle = CreateFrame("Button", nil, category, "UIPanelButtonTemplate")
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
    for kind in pairs(demands) do
        if kind == "quest" or kind == "quest_indirect" then demandRows[#demandRows + 1] = "Objectif de quête classique — association identifiée." end
        if kind == "commission" or kind == "commission_indirect" then demandRows[#demandRows + 1] = "Commission d’artisan — association identifiée." end
        if kind == "crate" or kind == "crate_indirect" then demandRows[#demandRows + 1] = "Caisse détournée — association identifiée." end
    end
    table.sort(demandRows)
    for i = #demandRows, 2, -1 do if demandRows[i] == demandRows[i - 1] then table.remove(demandRows, i) end end
    if #demandRows > 0 then y = appendSection(y, "Autres utilisations identifiées", demandRows) end
    local statusText = info and info.reason or "Les données disponibles ne permettent pas de déterminer son utilité restante."
    y = appendSection(y, "Analyse BarbaCraft", { statusText })
    detailContent:SetHeight(math.max(y + 20, 90))
    detailFrame.itemID = itemID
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
hookDriver:SetScript("OnEvent", function(_, event, button)
    if event == "PLAYER_LOGIN" then
        installTooltipDataHook()
        installTooltipHook(GameTooltip)
        installTooltipHook(ItemRefTooltip)
    elseif event == "GLOBAL_MOUSE_UP" then
        openCurrentTooltipItem(button)
    end
end)
