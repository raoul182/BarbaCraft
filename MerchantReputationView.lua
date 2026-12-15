local _, NS = ...

local View = {}
NS.MerchantReputationView = View
local requestedRewardItemData = {}

local COLOR = {
    immediate = "|cff55dd77",
    preparable = "|cffffa640",
    impossible = "|cffff5555",
    unknown = "|cffaaaaaa",
}

local STATE_LABEL = {
    immediate = "Prêt à livrer",
    preparable = "Préparation possible",
    impossible = "Non réalisable avec les stocks connus",
    unknown = "À vérifier",
}

local TOOLTIP_TRANSLATIONS = {
    ["Deliver the completed crate to your faction's trade representative."] =
        "Rapportez la caisse remplie au représentant commercial de votre faction.",
    ["This item begins a quest. A pending crafting order; acquire the requested items and deliver them for a reward."] =
        "Cet objet lance une quête. Obtenez les objets demandés par la commande d’artisan et livrez-les pour recevoir une récompense.",
}

local FRENCH_INITIALS = {
    ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë",
    ["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["ù"] = "Ù",
    ["û"] = "Û", ["ü"] = "Ü", ["î"] = "Î", ["ï"] = "Ï",
    ["ô"] = "Ô", ["ö"] = "Ö", ["ç"] = "Ç", ["œ"] = "Œ", ["æ"] = "Æ",
}

local function capitalizeFrenchInitial(text)
    if type(text) ~= "string" or text == "" then return text end
    local first = text:sub(1, 1)
    if first:byte() < 128 then return first:upper() .. text:sub(2) end
    for lower, upper in pairs(FRENCH_INITIALS) do
        if text:sub(1, #lower) == lower then return upper .. text:sub(#lower + 1) end
    end
    return text
end

local function itemName(itemID, record)
    if type(record) == "table" and type(record.name) == "string" and record.name ~= "" then return record.name end
    if C_Item and type(C_Item.GetItemNameByID) == "function" then
        return C_Item.GetItemNameByID(itemID)
    end
    return nil
end

local function displayName(itemID, record)
    local name = itemName(itemID, record)
    if not name and NS.GetLocalizedComponentName then name = NS.GetLocalizedComponentName(itemID) end
    return name or ("Objet " .. tostring(itemID))
end

-- Keep the full localized item name for the detail pane; shorten only list rows.
local function listDisplayName(name, category)
    name = type(name) == "string" and name or ""
    if category == "orders" then
        name = name:gsub("^Commission d[^:]*:%s*", "")
    elseif category == "crates" then
        name = name:gsub("^Caisse [^:]*:%s*", "")
    end
    return capitalizeFrenchInitial(name)
end

local function createLabel(parent, template, text)
    local label = parent:CreateFontString(nil, "ARTWORK", template or "GameFontNormal")
    label:SetText(text or "")
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    return label
end

local function clearRows(view)
    for _, row in ipairs(view.rowPool) do row:Hide() end
    wipe(view.rows)
    for _, block in ipairs(view.dynamicBlocks) do block:Hide() end
    wipe(view.dynamicBlocks)
end

local function componentRow(view, index)
    local row = view.componentRowPool[index]
    if row then row:Show(); return row end
    row = CreateFrame("Frame", nil, view.detailContent)
    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(32, 32)
    row.Name = createLabel(row, "GameFontHighlight")
    row.Name:SetWordWrap(true)
    row.Sources = createLabel(row, "GameFontDisableSmall")
    row.Name:SetWordWrap(true)
    row.Sources:SetWordWrap(true)
    row:SetScript("OnEnter", function(button)
        local item = button.item
        if not item or not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(item.name, 1, 0.82, 0)
        GameTooltip:AddLine(("Quantité requise par livraison : %d"):format(item.quantity), 1, 1, 1, true)
        GameTooltip:AddLine("Sacs : " .. (item.bags ~= nil and tostring(item.bags) or "?"), 1, 1, 1, true)
        GameTooltip:AddLine("Banque personnelle : " .. (item.bank ~= nil and tostring(item.bank) or "?"), 1, 1, 1, true)
        if item.vendor then GameTooltip:AddLine("À acheter : " .. (item.buy ~= nil and tostring(item.buy) or "?"), 1, 1, 1, true) end
        GameTooltip:AddLine("Manquant : " .. (item.missing ~= nil and tostring(item.missing) or "?"), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    view.componentRowPool[index] = row
    return row
end

local function detailLabel(view, index, text, template, y)
    local label = view.detailLabelPool[index]
    if not label then
        label = createLabel(view.detailContent, template or "GameFontNormalSmall")
        label:SetWordWrap(true)
        view.detailLabelPool[index] = label
    elseif label.SetFontObject then
        label:SetFontObject(template or "GameFontNormalSmall")
    end
    label:Show()
    label:SetText(text)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", view.detailContent, "TOPLEFT", 6, y)
    label:SetWidth(math.max(1, view.detailContent:GetWidth() - 12))
    local height = label.GetStringHeight and label:GetStringHeight() or math.max(14, math.ceil(#text / 55) * 14)
    label:SetHeight(math.max(14, height))
    view.detailLabels[#view.detailLabels + 1] = label
    return y - math.max(14, height) - 4
end

local function componentCounts(view, component)
    local bagsKnown, bankKnown = type(view.bagCounts) == "table", type(view.bankCounts) == "table"
    local bags = bagsKnown and (view.bagCounts[component.itemID] or 0) or nil
    local bank = bankKnown and (view.bankCounts[component.itemID] or 0) or nil
    local missing = bagsKnown and bankKnown and math.max(0, component.quantity - bags - bank) or nil
    local supply = NS.GetVendorSupply and NS.GetVendorSupply(component.itemID)
    local buy = supply and missing or nil
    return bags, bank, missing, supply, buy
end

local function moneyText(copper)
    if type(copper) ~= "number" or copper < 0 or copper ~= math.floor(copper) then return nil end
    local gold = math.floor(copper / 10000)
    local silver = math.floor(copper % 10000 / 100)
    local coins = copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = gold .. " po" end
    if silver > 0 then parts[#parts + 1] = silver .. " pa" end
    if coins > 0 or #parts == 0 then parts[#parts + 1] = coins .. " pc" end
    return table.concat(parts, " ")
end

local function formatRewards(rewards)
    if type(rewards) ~= "table" then return nil end
    local labels = {}
    for _, reward in ipairs(rewards) do
        if type(reward) == "string" then
            labels[#labels + 1] = reward
        elseif type(reward) == "table" then
            local name = reward.name
            if not name and reward.itemID then
                name = displayName(reward.itemID)
                if name == "Objet " .. tostring(reward.itemID) and C_Item and
                    type(C_Item.RequestLoadItemDataByID) == "function" and not requestedRewardItemData[reward.itemID] then
                    requestedRewardItemData[reward.itemID] = true
                    C_Item.RequestLoadItemDataByID(reward.itemID)
                end
            end
            if type(name) == "string" and name ~= "" then
                local quantity = reward.quantity
                labels[#labels + 1] = quantity and quantity > 1 and (name .. " × " .. quantity) or name
            end
        end
    end
    return #labels > 0 and table.concat(labels, ", ") or nil
end

local function renderRequirementRows(view, record, startY, sections)
    local y, rowIndex, labelIndex = startY, 0, 0
    local function addLabel(text, template)
        labelIndex = labelIndex + 1
        y = detailLabel(view, labelIndex, text, template, y)
    end
    local function finish()
        for _, section in ipairs(sections or {}) do
            y = y - 10
            addLabel(section.title, "GameFontNormal")
            addLabel(table.concat(section.lines, "\n"), "GameFontHighlightSmall")
        end
        view.detailContent:SetHeight(math.max(1, -y + 10))
        if view.detailScroll.UpdateScrollChildRect then view.detailScroll:UpdateScrollChildRect() end
    end
    if record.deliveryMode == "sealed_crate" then
        addLabel("|cff55dd77Caisse remplie|r", "GameFontNormal")
        local delivery = view.selectedEntry and view.selectedEntry.delivery
        local eligibility = record.deliveryRestrictionsVerified == true and delivery and delivery.state or "unknown"
        addLabel("Livraison : " .. (STATE_LABEL[eligibility] or STATE_LABEL.unknown), "GameFontDisableSmall")
        finish()
        return
    end
    if record.requirementsVerified ~= true or type(record.requirements) ~= "table" then
        if record.category == "orders" then addLabel("Objet demandé", "GameFontNormal") end
        addLabel("Composants et conditions : pas encore confirmés.", "GameFontDisableSmall")
        finish()
        return
    end
    local detailWidth = math.max(1, view.detailContent:GetWidth() or 0)
    local columns = detailWidth >= 430 and 2 or 1
    local columnGap = 10
    local columnWidth = math.max(120, (detailWidth - 12 - (columns - 1) * columnGap) / columns)
    local groups = {}
    for _, group in ipairs(record.requirements) do groups[#groups + 1] = group end
    local reference = record.requestedRecipe
    local catalog = NS.RecipeCatalog and NS.RecipeCatalog.professions
    local profession = reference and catalog and catalog[reference.professionID]
    local recipe = profession and profession.recipes[reference.recipeID]
    if recipe and type(recipe.reagents) == "table" and #recipe.reagents > 0 then
        groups[#groups + 1] = { alternatives = { recipe.reagents }, heading = "Composants pour une fabrication" }
    end
    for _, group in ipairs(groups) do
        local alternatives = group.alternatives or {}
        if #alternatives > 1 then addLabel("Composants au choix", "GameFontNormal") end
        for alternativeIndex, bundle in ipairs(alternatives) do
            if #alternatives > 1 and alternativeIndex > 1 then
                addLabel("ou", "GameFontDisableSmall")
            elseif #alternatives == 1 then
                addLabel(group.heading or (record.category == "orders" and "Objet demandé" or "Composants nécessaires"), "GameFontNormal")
            end
            local positions = {}
            local maxRowHeights = {}
            for _, component in ipairs(bundle) do
                rowIndex = rowIndex + 1
                local row = componentRow(view, rowIndex)
                local bags, bank, missing, supply, buy = componentCounts(view, component)
                local name = displayName(component.itemID)
                row.item = { itemID = component.itemID, quantity = component.quantity, name = name, bags = bags, bank = bank, missing = missing, vendor = supply, buy = buy }
                row:ClearAllPoints()
                local itemIndex = #positions
                local column = itemIndex % columns
                local rowNumber = math.floor(itemIndex / columns) + 1
                local x = 6 + column * (columnWidth + columnGap)
                local rowY = y
                for prior = 1, rowNumber - 1 do rowY = rowY - (maxRowHeights[prior] or 0) - 5 end
                row:SetPoint("TOPLEFT", view.detailContent, "TOPLEFT", x, rowY)
                row:SetWidth(columnWidth)
                row.Icon:ClearAllPoints()
                row.Icon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
                local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(component.itemID)
                row.Icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                row.Name:ClearAllPoints()
                row.Name:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 6, 0)
                row.Name:SetWidth(math.max(1, columnWidth - 42))
                local observed = (bags or 0) + (bank or 0)
                local available = bags ~= nil and bank ~= nil and tostring(observed) or
                    (observed > 0 and ("≥" .. observed) or "?")
                local quantityColor = observed >= component.quantity and "|cff55dd77" or
                    (missing ~= nil and "|cffffa640" or "|cffaaaaaa")
                row.Name:SetText(("%s%s / %d|r %s"):format(quantityColor, available, component.quantity, name))
                local nameHeight = math.max(14, row.Name.GetStringHeight and row.Name:GetStringHeight() or 14)
                row.Name:SetHeight(nameHeight)
                row.Sources:ClearAllPoints()
                row.Sources:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -3)
                row.Sources:SetWidth(math.max(1, columnWidth - 40))
                local bagIcon = CreateAtlasMarkup and CreateAtlasMarkup("bag-main", 13, 13) or "Sac"
                local text = bagIcon .. " " .. (bags ~= nil and tostring(bags) or "?") .. "  |TInterface\\Minimap\\Tracking\\Banker:13:13:0:0|t " .. (bank ~= nil and tostring(bank) or "?")
                if supply then
                    text = text .. "  |TInterface\\Cursor\\Buy:13:13:0:0|t " .. (buy ~= nil and tostring(buy) or "?")
                    if buy and supply.priceCopper then
                        local total = moneyText(buy * supply.priceCopper)
                        if total then text = text .. " (" .. total .. ")" end
                    end
                end
                row.Sources:SetText(text)
                local sourceHeight = math.max(14, row.Sources.GetStringHeight and row.Sources:GetStringHeight() or 14)
                row.Sources:SetHeight(sourceHeight)
                local rowHeight = math.max(39, nameHeight + sourceHeight + 8)
                row:SetHeight(rowHeight)
                maxRowHeights[rowNumber] = math.max(maxRowHeights[rowNumber] or 0, rowHeight)
                positions[#positions + 1] = row
                view.componentRows[#view.componentRows + 1] = row
            end
            for _, rowHeight in ipairs(maxRowHeights) do y = y - rowHeight - 5 end
        end
    end
    finish()
end

local function rowButton(view, index)
    local row = view.rowPool[index]
    if row then row:Show(); return row end

    row = CreateFrame("Button", nil, view.listContent)
    row:SetHeight(24)
    row.Highlight = row:CreateTexture(nil, "BACKGROUND")
    row.Highlight:SetAllPoints(row)
    row.Highlight:SetAtlas("Professions_Recipe_Active")
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(row)
    hover:SetAtlas("Professions_Recipe_Hover")
    hover:SetAlpha(0.5)
    row.Highlight:Hide()
    row.Name = createLabel(row, "GameFontHighlight_NoShadow")
    row.Name:SetWordWrap(true)
    row.Name:SetPoint("TOPLEFT", row, "TOPLEFT", 15, -3)
    row.Name:SetPoint("RIGHT", row, "RIGHT", -5, 0)
    row:SetScript("OnEnter", function(button)
        local entry = button.entry
        if not entry or not entry.preparationCount or entry.preparationCount < 1 or not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText("Ressources disponibles", 1, 0.82, 0)
        GameTooltip:AddLine(("Préparations confirmées par le stock : %d"):format(entry.preparationCount), 1, 1, 1, true)
        if entry.delivery and entry.delivery.deliveryRestrictionsUnknown then
            GameTooltip:AddLine("Les conditions de livraison restent à confirmer.", 0.75, 0.75, 0.75, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    row:SetScript("OnClick", function(button)
        view.selected = button.record
        view.selectedItemID = button.record and button.record.itemID
        view.selectedEntry = button.entry
        view:RefreshDetails()
        view:RefreshList()
    end)
    view.rowPool[index] = row
    return row
end

local function trackBlock(view, block)
    view.dynamicBlocks[#view.dynamicBlocks + 1] = block
    return block
end

local function makePanel(parent, points)
    local frame = CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
    for _, point in ipairs(points) do frame:SetPoint(unpack(point)) end
    frame:EnableMouse(true)
    return frame
end

function View.Create(professionsFrame)
    if View.frame or not professionsFrame or not professionsFrame.CraftingPage then return View.frame end

    local frame = CreateFrame("Frame", nil, professionsFrame)
    frame:SetParent(professionsFrame)
    -- This BarbaCraft page occupies the existing crafting-page bounds. The
    -- Blizzard page is hidden while selected, so none of its profession UI
    -- (rank bar, schematic details, Cost/Gains or previous title content) leaks through.
    frame:SetPoint("TOPLEFT", professionsFrame.CraftingPage, "TOPLEFT", 5, -72)
    frame:SetPoint("BOTTOMRIGHT", professionsFrame.CraftingPage, "BOTTOMRIGHT", -5, 5)
    frame:SetFrameLevel(professionsFrame.CraftingPage:GetFrameLevel() + 4)
    frame:EnableMouse(true)
    frame:Hide()

    local opaque = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    opaque:SetAllPoints(frame)
    opaque:SetColorTexture(0.10, 0.065, 0.04, 1)
    local backing = frame:CreateTexture(nil, "BACKGROUND")
    backing:SetAllPoints(frame)
    if backing.SetAtlas then backing:SetAtlas("Profession-Background-Template2")
    else backing:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background") end

    local left = makePanel(frame, {
        { "TOPLEFT", frame, "TOPLEFT", 0, 0 },
        { "BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0 },
    })
    left:SetWidth(274)
    local right = makePanel(frame, {
        { "TOPLEFT", left, "TOPRIGHT", 2, 0 },
        { "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4 },
    })

    local watermark = right:CreateTexture(nil, "BACKGROUND")
    watermark:SetPoint("BOTTOM", right, "BOTTOM", 0, 40)
    watermark:SetSize(108, 108)
    watermark:SetTexture("Interface\\Icons\\INV_Misc_Crate_01")
    watermark:SetAlpha(0.07)
    local rankFrame = CreateFrame("Frame", nil, frame)
    local nativeRank = professionsFrame.CraftingPage.RankBar
    if nativeRank then
        rankFrame:SetAllPoints(nativeRank)
    else
        rankFrame:SetPoint("BOTTOM", frame, "TOP", 0, 14)
        rankFrame:SetSize(453, 18)
    end
    local reputationBackground = rankFrame:CreateTexture(nil, "BACKGROUND")
    reputationBackground:SetAtlas("Professions-skillbar-bg", true)
    reputationBackground:SetPoint("TOPLEFT", rankFrame, "TOPLEFT", 0, 0)
    local reputationBar = CreateFrame("StatusBar", nil, rankFrame)
    reputationBar:SetPoint("TOPLEFT", rankFrame, "TOPLEFT", 5, -3)
    reputationBar:SetPoint("TOPRIGHT", rankFrame, "TOPRIGHT", -7, -3)
    reputationBar:SetHeight(18)
    reputationBar:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
    reputationBar:SetMinMaxValues(0, 1)
    reputationBar:SetValue(0)
    local rankBorder = reputationBar:CreateTexture(nil, "OVERLAY")
    rankBorder:SetAtlas("Professions-skillbar-frame")
    rankBorder:SetSize(451, 29)
    rankBorder:SetPoint("TOPLEFT", rankFrame, "TOPLEFT", 0, 0)
    local reputationStanding = createLabel(reputationBar, "Number12FontOutline", "Progression indisponible")
    reputationStanding:SetPoint("CENTER", reputationBar, "CENTER", 0, 0)

    local search = CreateFrame("EditBox", nil, left, "SearchBoxTemplate")
    search:SetAutoFocus(false)
    search:SetHeight(20)
    search:SetPoint("TOPLEFT", left, "TOPLEFT", 13, -8)
    search:SetPoint("RIGHT", left, "RIGHT", -7, 0)
    search:SetTextInsets(20, 5, 0, 0)
    search:SetFontObject("GameFontHighlightSmall")
    search:SetScript("OnTextChanged", function() View:RefreshList() end)

    local scroll = CreateFrame("ScrollFrame", nil, left, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", left, "TOPLEFT", 8, -35)
    scroll:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -20, 2)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
    content:SetWidth(1)
    content:SetHeight(1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnSizeChanged", function(self, width)
        content:SetWidth(math.max(1, width - 4))
        View:RefreshList()
    end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local maximum = math.max(0, content:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maximum, current - delta * 34)))
    end)

    local detailHeader = CreateFrame("Button", nil, right)
    detailHeader:SetPoint("TOPLEFT", right, "TOPLEFT", 18, -16)
    detailHeader:SetPoint("RIGHT", right, "RIGHT", -8, 0)
    detailHeader:SetHeight(36)
    detailHeader:EnableMouse(true)
    local detailIcon = detailHeader:CreateTexture(nil, "ARTWORK")
    detailIcon:SetSize(47, 47)
    detailIcon:SetPoint("LEFT", detailHeader, "LEFT", 0, 0)
    local detailTitle = createLabel(detailHeader, "GameFontNormalLarge")
    detailTitle:SetPoint("TOPLEFT", detailIcon, "TOPRIGHT", 8, -1)
    detailTitle:SetPoint("RIGHT", detailHeader, "RIGHT", 0, 0)
    detailTitle:SetWordWrap(true)
    detailHeader:SetScript("OnEnter", function(button)
        local record = button.record
        if not record or not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(displayName(record.itemID, record), 1, 0.82, 0)
        if record.tooltipText then GameTooltip:AddLine(record.tooltipText, 1, 1, 1, true) end
        if button.analysisNotes and button.analysisNotes ~= "" then
            GameTooltip:AddLine("Informations à confirmer", 1, 0.82, 0)
            GameTooltip:AddLine(button.analysisNotes, 0.8, 0.8, 0.8, true)
        end
        GameTooltip:Show()
    end)
    detailHeader:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    local detailScroll = CreateFrame("ScrollFrame", nil, right, "ScrollFrameTemplate")
    detailScroll:SetPoint("TOPLEFT", detailHeader, "BOTTOMLEFT", -3, -7)
    detailScroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -20, 2)
    local detailContent = CreateFrame("Frame", nil, detailScroll)
    detailContent:SetPoint("TOPLEFT", detailScroll, "TOPLEFT", 0, 0)
    detailContent:SetWidth(1)
    detailContent:SetHeight(1)
    detailScroll:SetScrollChild(detailContent)
    local detailBody = createLabel(detailContent, "GameFontHighlightSmall")
    detailBody:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 6, -4)
    detailBody:SetPoint("RIGHT", detailContent, "RIGHT", -6, 0)
    detailBody:SetWordWrap(true)
    detailScroll:SetScript("OnSizeChanged", function(self, width)
        detailContent:SetWidth(math.max(1, width - 4))
        if View.selected then View:RefreshDetails() end
    end)
    detailScroll:EnableMouseWheel(true)
    detailScroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local maximum = math.max(0, detailContent:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maximum, current - delta * 34)))
    end)

    View.frame = frame
    View.professionsFrame = professionsFrame
    View.leftTitle = nil
    View.left = left
    View.right = right
    View.search = search
    View.rankFrame = rankFrame
    View.reputationStanding = reputationStanding
    View.reputationBar = reputationBar
    View.scroll = scroll
    View.listContent = content
    View.detailIcon = detailIcon
    View.detailTitle = detailTitle
    View.detailHeader = detailHeader
    View.detailBody = detailBody
    View.detailScroll = detailScroll
    View.detailContent = detailContent
    View.rows = {}
    View.rowPool = {}
    View.dynamicBlocks = {}
    View.componentRowPool = {}
    View.componentRows = {}
    View.detailLabelPool = {}
    View.detailLabels = {}
    View.headers = {}
    View.collapsed = { orders = false, crates = false }
    View.entries = {}
    return frame
end

function View:SetReputationProgress(data)
    local label, bar = self.reputationStanding, self.reputationBar
    if not label or not bar then return false end
    local standing = type(data) == "table" and data.reaction and _G["FACTION_STANDING_LABEL" .. tostring(data.reaction)]
    if type(data) ~= "table" or type(data.currentStanding) ~= "number" or
        type(data.currentReactionThreshold) ~= "number" or type(data.nextReactionThreshold) ~= "number" or
        data.nextReactionThreshold <= data.currentReactionThreshold then
        label:SetText(type(standing) == "string" and (standing .. " : progression indisponible") or "Progression indisponible")
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        return false
    end
    local current = data.currentStanding
    local minimum, maximum = data.currentReactionThreshold, data.nextReactionThreshold
    local value = math.max(minimum, math.min(maximum, current))
    standing = type(standing) == "string" and standing or (data.name or "Réputation")
    local formatNumber = type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers or tostring
    label:SetText(standing .. " : " .. formatNumber(value - minimum) .. " / " .. formatNumber(maximum - minimum))
    bar:SetMinMaxValues(minimum, maximum)
    bar:SetValue(value)
    local color = type(data.reaction) == "number" and FACTION_BAR_COLORS and FACTION_BAR_COLORS[data.reaction]
    if color and bar.SetStatusBarColor then bar:SetStatusBarColor(color.r, color.g, color.b) end
    return true
end

function View:SetTabButton(button)
    self.tabButton = button
end

function View:Show()
    if not self.frame then return false end
    self.frame:Show()
    local listWidth = self.scroll and self.scroll:GetWidth() or 0
    if listWidth > 0 then self.listContent:SetWidth(math.max(1, listWidth - 4)) end
    local detailWidth = self.detailScroll and self.detailScroll:GetWidth() or 0
    if detailWidth > 0 then self.detailContent:SetWidth(math.max(1, detailWidth - 4)) end
    if self.tabButton then self.tabButton:SetChecked(true) end
    self:RefreshList()
    self:RefreshDetails()
    return true
end

function View:Hide()
    if self.frame then self.frame:Hide() end
    if self.tabButton then self.tabButton:SetChecked(false) end
end

function View:IsShown()
    return self.frame and self.frame:IsShown() or false
end

function View:SetEntries(entries, bagCounts, bankCounts)
    local listOffset = self.scroll and self.scroll.GetVerticalScroll and self.scroll:GetVerticalScroll() or 0
    local detailOffset = self.detailScroll and self.detailScroll.GetVerticalScroll and self.detailScroll:GetVerticalScroll() or 0
    local selectedItemID = self.selectedItemID or (self.selected and self.selected.itemID)
    self.entries = entries or {}
    self.bagCounts = bagCounts
    self.bankCounts = bankCounts
    if selectedItemID then
        self.selectedItemID = selectedItemID
        local matched
        for _, entry in ipairs(self.entries) do
            if entry.record and entry.record.itemID == selectedItemID then matched = entry; break end
        end
        if matched then
            self.selected = matched.record
            self.selectedEntry = matched
        else
            local bagCount = type(bagCounts) == "table" and (bagCounts[selectedItemID] or 0) or nil
            local bankCount = type(bankCounts) == "table" and (bankCounts[selectedItemID] or 0) or nil
            if type(bagCounts) == "table" and type(bankCounts) == "table" and
                (bagCount or 0) + (bankCount or 0) == 0 then
                self.selected, self.selectedEntry, self.selectedItemID = nil, nil, nil
            else
                self.selectedEntry = nil
            end
        end
    end
    self._refreshingEntries = true
    self:RefreshList()
    self:RefreshDetails()
    local function restoreOffset(scroll, child, offset)
        if not scroll or not scroll.SetVerticalScroll then return end
        local childHeight = child and child.GetHeight and child:GetHeight() or 0
        local viewportHeight = scroll.GetHeight and scroll:GetHeight() or 0
        scroll:SetVerticalScroll(math.max(0, math.min(math.max(0, childHeight - viewportHeight), offset or 0)))
    end
    restoreOffset(self.scroll, self.listContent, listOffset)
    restoreOffset(self.detailScroll, self.detailContent, detailOffset)
end

function View:RefreshList()
    if not self.frame then return end
    clearRows(self)

    local y = -2
    local query = self.search and string.lower(self.search:GetText() or "") or ""
    local categories = {
        { key = "orders", label = "Commissions d'artisans" },
        { key = "crates", label = "Caisses détournées" },
    }
    for _, category in ipairs(categories) do
        local header = self.headers[category.key]
        if not header then
            header = CreateFrame("Button", nil, self.listContent, "ListHeaderVisualTemplate")
            self.headers[category.key] = trackBlock(self, header)
            header:SetScript("OnClick", function()
                self.collapsed[category.key] = not self.collapsed[category.key]
                self:RefreshList()
            end)
        else
            trackBlock(self, header)
        end
        header:Show()
        header:ClearAllPoints()
        header:SetHeight(25)
        header:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 0, y)
        header:SetPoint("RIGHT", self.listContent, "RIGHT", 0, 0)
        header.ButtonText:SetText(category.label)
        header.ButtonText:SetTextColor(1, 0.82, 0)
        header.CollapseButton:UpdateCollapsedState(self.collapsed[category.key])
        y = y - 25

        if not self.collapsed[category.key] then
            for _, entry in ipairs(self.entries or {}) do
                local record = entry.record
                local recordCategory = record and record.category
                local name = entry.name or (record and NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record)) or (record and record.name) or ""
                if recordCategory == category.key and string.find(string.lower(name), query, 1, true) then
                    local row = rowButton(self, #self.rows + 1)
                    self.rows[#self.rows + 1] = row
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 2, y)
                    row:SetPoint("RIGHT", self.listContent, "RIGHT", -2, 0)
                    row.record = record
                    row.entry = entry
                    row.listOffset = -y
                    if self.selected == record then self.selectedEntry = entry end
                    local shortName = listDisplayName(name ~= "" and name or ("Objet " .. tostring(record.itemID)), recordCategory)
                    local state = entry.delivery and entry.delivery.state or "unknown"
                    local count = entry.preparationCount
                    local suffix = type(count) == "number" and count > 0 and (" [%d]"):format(count) or ""
                    row.Name:SetText((COLOR[state] or COLOR.unknown) .. shortName .. suffix .. "|r")
                    local rowHeight = math.max(20, (row.Name.GetStringHeight and row.Name:GetStringHeight() or 14) + 6)
                    row.Name:SetHeight(rowHeight - 4)
                    row:SetHeight(rowHeight)
                    if row.Highlight then
                        if self.selected == record then row.Highlight:Show() else row.Highlight:Hide() end
                    end
                    y = y - rowHeight - 2
                end
            end
        end
    end

    -- A selected record must still be represented by a visible result. Search
    -- and collapsed categories therefore clear stale detail state immediately.
    local selectedVisible = false
    for _, row in ipairs(self.rows) do
        if self.selectedItemID and row.record and row.record.itemID == self.selectedItemID then
            selectedVisible = true
            self.selected = row.record
            self.selectedEntry = row.entry
            break
        end
    end
    if self.selectedItemID and not selectedVisible and not self._refreshingEntries then
        self.selected = nil
        self.selectedEntry = nil
        self.selectedItemID = nil
        self:RefreshDetails()
    end
    self._refreshingEntries = false

    self.listContent:SetHeight(math.max(1, -y))
    if self.scroll and self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
end

function View:RefreshDetails()
    if not self.detailTitle then return end
    for _, row in ipairs(self.componentRowPool or {}) do row:Hide() end
    wipe(self.componentRows or {})
    for _, label in ipairs(self.detailLabelPool or {}) do label:Hide() end
    wipe(self.detailLabels or {})
    local record = self.selected
    if type(record) ~= "table" then
        self.detailHeader.record, self.detailHeader.analysisNotes = nil, nil
        self.detailHeader:SetHeight(47)
        self.detailIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        self.detailTitle:SetText("Détails")
        local instructions = "Choisissez une commission ou une caisse."
        if self.bankCounts == nil then instructions = instructions .. "\nBanque non vérifiée." end
        if self.bagCounts == nil then instructions = instructions .. "\nSacs non vérifiés." end
        self.detailBody:SetText(instructions)
        self.detailBody:SetHeight(58)
        self.detailContent:SetHeight(64)
        return
    end

    local title = displayName(record.itemID, record)
    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
    icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark"
    if SetPortraitToTexture then SetPortraitToTexture(self.detailIcon, icon)
    else self.detailIcon:SetTexture(icon) end
    self.detailTitle:SetText(title)
    local titleHeight = self.detailTitle.GetStringHeight and self.detailTitle:GetStringHeight() or 18
    self.detailHeader:SetHeight(math.max(47, titleHeight))
    self.detailHeader.record = record

    local isOrder = record.category == "orders"
    local lines, analysisNotes = {}, {}
    if isOrder then lines[#lines + 1] = "|cffffd100Commission possédée|r" end
    for _, entry in ipairs(self.entries or {}) do
        if entry.record == record then
            lines[#lines + 1] = "Possédé : " .. tostring(entry.ownedKnown or "?") .. (entry.ownedUncertain and " minimum" or "")
            local delivery = entry.delivery or { state = "unknown" }
            if record.deliveryMode ~= "sealed_crate" then
                local count = entry.preparationCount
                local observed = count == nil and "inconnues" or tostring(count)
                if count and count > 0 and (entry.bankUnknown or entry.bagsUnknown or isOrder and count < entry.ownedKnown) then
                    observed = "au moins " .. observed
                end
                lines[#lines + 1] = "Préparations possibles : " .. observed
            end
            if record.deliveryMode == "sealed_crate" then
                lines[#lines + 1] = "|cff55dd77Caisse remplie|r"
            elseif delivery.state ~= "unknown" or not isOrder then
                lines[#lines + 1] = (COLOR[delivery.state] or COLOR.unknown) .. (STATE_LABEL[delivery.state] or STATE_LABEL.unknown) .. "|r"
            end
            if delivery.materialPotentialCount ~= nil then
                if delivery.deliveryRestrictionsUnknown then analysisNotes[#analysisNotes + 1] = "Les composants disponibles ne confirment pas l’éligibilité à la livraison." end
            elseif delivery.potentialCount ~= nil and record.deliveryMode ~= "sealed_crate" then
                lines[#lines + 1] = "Livraisons préparables : " .. (delivery.potentialIsLowerBound and "≥" or "") .. tostring(delivery.potentialCount)
            end
            if entry.bankUnknown then
                analysisNotes[#analysisNotes + 1] = "Le contenu de la banque n’est pas connu."
                lines[#lines + 1] = "Banque non vérifiée"
            end
            if entry.bagsUnknown then
                analysisNotes[#analysisNotes + 1] = "Le contenu des sacs n’est pas actualisé."
                lines[#lines + 1] = "Sacs non actualisés"
            end
            if delivery.immediateCount ~= nil then
                lines[#lines + 1] = "Livraisons immédiates : " .. tostring(delivery.immediateCount)
            end
            break
        end
    end
    if record.requiredLevel then analysisNotes[#analysisNotes + 1] = "Niveau requis : " .. tostring(record.requiredLevel) end
    if record.completionType == "one_time" then
        analysisNotes[#analysisNotes + 1] = "Quête à faire une seule fois; le statut personnel n’est pas vérifié."
    elseif record.completionType == "daily" and record.dailyLimit then
        analysisNotes[#analysisNotes + 1] = "Quête quotidienne, limite " .. tostring(record.dailyLimit) .. "; disponibilité inconnue."
    elseif record.completionStatusUnknown then
        analysisNotes[#analysisNotes + 1] = "Disponibilité de cette quête inconnue."
    end
    if record.reputationStatusUnknown then
        analysisNotes[#analysisNotes + 1] = "Gain de réputation inconnu : les sources consultées ne concordent pas."
    end
    local selectedEntry = self.selectedEntry
    local resourcePlan = selectedEntry and selectedEntry.delivery and selectedEntry.delivery.resourcePlan
    if resourcePlan then
        local purchases, crafts = {}, {}
        local purchaseCost, costKnown = 0, true
        for itemID, quantity in pairs(resourcePlan.bought or {}) do
            purchases[#purchases + 1] = displayName(itemID) .. " × " .. tostring(quantity)
            local supply = NS.GetVendorSupply and NS.GetVendorSupply(itemID)
            if not supply or type(supply.priceCopper) ~= "number" or supply.priceCopper < 0 or
                supply.priceCopper ~= math.floor(supply.priceCopper) then
                costKnown = false
            else
                purchaseCost = purchaseCost + quantity * supply.priceCopper
            end
        end
        for itemID, quantity in pairs(resourcePlan.crafts or {}) do
            crafts[#crafts + 1] = displayName(itemID) .. " × " .. tostring(quantity)
        end
        table.sort(purchases)
        table.sort(crafts)
        if #crafts > 0 then lines[#lines + 1] = "Fabrications intermédiaires estimées : " .. table.concat(crafts, ", ") end
        if #purchases > 0 then lines[#lines + 1] = "Fournitures à acheter : " .. table.concat(purchases, ", ") end
        if #purchases > 0 and costKnown then
            lines[#lines + 1] = "Coût indicatif vérifié : " .. (moneyText(purchaseCost) or "inconnu")
        end
    end
    local deliveryLines, rewardLines = {}, {}
    local translatedTooltip = record.tooltipText and TOOLTIP_TRANSLATIONS[record.tooltipText]
    if translatedTooltip then deliveryLines[#deliveryLines + 1] = translatedTooltip end
    if record.faction then deliveryLines[#deliveryLines + 1] = "Faction : " .. tostring(record.faction) end
    if record.reputation then rewardLines[#rewardLines + 1] = "Réputation : " .. tostring(record.reputation) end
    local individualRewards = formatRewards(record.individualRewards)
    if individualRewards then rewardLines[#rewardLines + 1] = "Récompense individuelle : " .. individualRewards end
    local multiDeliveryRewards = formatRewards(record.multiDeliveryRewards)
    if multiDeliveryRewards then rewardLines[#rewardLines + 1] = "Récompenses de quête multi-livraison : " .. multiDeliveryRewards end
    if record.deliveryNPC then deliveryLines[#deliveryLines + 1] = "Destinataire indiqué : " .. tostring(record.deliveryNPC) end
    if record.deliveryLocation then deliveryLines[#deliveryLines + 1] = "Lieu : " .. tostring(record.deliveryLocation) end
    local sections
    if isOrder then
        if not record.reputation then rewardLines[#rewardLines + 1] = "Gain de réputation inconnu" end
        if not individualRewards and not multiDeliveryRewards then rewardLines[#rewardLines + 1] = "Récompenses non confirmées" end
        if not record.deliveryNPC then deliveryLines[#deliveryLines + 1] = "Destinataire non confirmé" end
        if not record.deliveryLocation then deliveryLines[#deliveryLines + 1] = "Lieu de livraison non confirmé" end
        if record.itemMustBeInBags then deliveryLines[#deliveryLines + 1] = "La commission doit être dans les sacs." end
        if record.requiredLevel then deliveryLines[#deliveryLines + 1] = "Niveau requis : " .. tostring(record.requiredLevel) end
        if record.accessNote then deliveryLines[#deliveryLines + 1] = record.accessNote
        elseif record.deliveryRestrictionsVerified ~= true then deliveryLines[#deliveryLines + 1] = "Conditions de livraison à confirmer." end
        sections = {
            { title = "Livraison", lines = deliveryLines },
            { title = "Récompenses et réputation", lines = rewardLines },
        }
    else
        if record.requiredLevel then lines[#lines + 1] = "Niveau requis : " .. tostring(record.requiredLevel) end
        for _, line in ipairs(deliveryLines) do lines[#lines + 1] = line end
        for _, line in ipairs(rewardLines) do lines[#lines + 1] = line end
    end
    self.detailHeader.analysisNotes = table.concat(analysisNotes, "\n")
    self.detailBody:SetText(table.concat(lines, "\n"))
    local bodyHeight = self.detailBody.GetStringHeight and self.detailBody:GetStringHeight() or (#lines * 14)
    self.detailBody:SetHeight(math.max(18, bodyHeight))
    renderRequirementRows(self, record, -12 - self.detailBody:GetHeight(), sections)
end

function View:NavigateToItem(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return false end
    local entry
    for _, candidate in ipairs(self.entries or {}) do
        if candidate.record and candidate.record.itemID == itemID and candidate.record.category == "orders" then
            entry = candidate
            break
        end
    end
    if not entry then return false end
    self.collapsed.orders = false
    if self.search and self.search.SetText and self.search:GetText() ~= "" then self.search:SetText("") end
    self.selectedItemID = itemID
    self.selected, self.selectedEntry = entry.record, entry
    self:RefreshList()
    self:RefreshDetails()
    for _, row in ipairs(self.rows or {}) do
        if row.record and row.record.itemID == itemID then
            local viewport = self.scroll and self.scroll.GetHeight and self.scroll:GetHeight() or 0
            local rowOffset = row.listOffset or 0
            local rowHeight = row.GetHeight and row:GetHeight() or 22
            local target = math.max(0, rowOffset + rowHeight - viewport)
            if self.scroll and self.scroll.SetVerticalScroll then self.scroll:SetVerticalScroll(target) end
            return true
        end
    end
    return false
end
