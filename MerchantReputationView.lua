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
    immediate = "Livraison immédiate",
    preparable = "Possible après préparation",
    impossible = "Impossible avec les ressources connues",
    unknown = "Données insuffisantes",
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
    row.Name = createLabel(row, "GameFontHighlightSmall")
    row.Name:SetWordWrap(true)
    row.Values = createLabel(row, "GameFontDisableSmall")
    row.Sources = createLabel(row, "GameFontDisableSmall")
    row.Name:SetWordWrap(true)
    row.Values:SetWordWrap(true)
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

local function renderRequirementRows(view, record, startY)
    local y, rowIndex, labelIndex = startY, 0, 0
    local function addLabel(text, template)
        labelIndex = labelIndex + 1
        y = detailLabel(view, labelIndex, text, template, y)
    end
    if record.deliveryMode == "sealed_crate" then
        addLabel("|cff55dd77Caisse remplie|r", "GameFontNormal")
        local delivery = view.selectedEntry and view.selectedEntry.delivery
        local eligibility = record.deliveryRestrictionsVerified == true and delivery and delivery.state or "unknown"
        addLabel("Livraison : " .. (STATE_LABEL[eligibility] or STATE_LABEL.unknown), "GameFontDisableSmall")
        view.detailContent:SetHeight(math.max(1, -y + 6))
        return
    end
    if record.requirementsVerified ~= true or type(record.requirements) ~= "table" then
        addLabel("Composants et conditions : pas encore confirmés.", "GameFontDisableSmall")
        view.detailContent:SetHeight(math.max(1, -y + 6))
        return
    end
    local detailWidth = math.max(1, view.detailContent:GetWidth() or 0)
    local columns = detailWidth >= 430 and 2 or 1
    local columnGap = 10
    local columnWidth = math.max(120, (detailWidth - 12 - (columns - 1) * columnGap) / columns)
    local rowIndex = 0
    for _, group in ipairs(record.requirements) do
        local alternatives = group.alternatives or {}
        if #alternatives > 1 then addLabel("Composants au choix", "GameFontNormal") end
        for alternativeIndex, bundle in ipairs(alternatives) do
            if #alternatives > 1 and alternativeIndex > 1 then
                addLabel("ou", "GameFontDisableSmall")
            elseif #alternatives == 1 then
                addLabel("Composants nécessaires", "GameFontNormal")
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
                row.Name:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 56, 0)
                row.Name:SetWidth(math.max(1, columnWidth - 98))
                row.Name:SetText(name)
                local nameHeight = math.max(14, row.Name.GetStringHeight and row.Name:GetStringHeight() or 14)
                row.Name:SetHeight(nameHeight)
                row.Values:ClearAllPoints()
                row.Values:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 5, 0)
                row.Values:SetWidth(47)
                local available = bags ~= nil and bank ~= nil and tostring(bags + bank) or "?"
                local quantityColor = missing == 0 and "|cff55dd77" or
                    (missing ~= nil and "|cffffa640" or "|cffaaaaaa")
                row.Values:SetText(quantityColor .. available .. "|r / " .. tostring(component.quantity))
                local valuesHeight = math.max(14, row.Values.GetStringHeight and row.Values:GetStringHeight() or 14)
                row.Values:SetHeight(valuesHeight)
                row.Sources:ClearAllPoints()
                row.Sources:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 5, -17)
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
                local rowHeight = math.max(36, math.max(nameHeight, valuesHeight) + sourceHeight + 8)
                row:SetHeight(rowHeight)
                maxRowHeights[rowNumber] = math.max(maxRowHeights[rowNumber] or 0, rowHeight)
                positions[#positions + 1] = row
                view.componentRows[#view.componentRows + 1] = row
            end
            for _, rowHeight in ipairs(maxRowHeights) do y = y - rowHeight - 5 end
        end
    end
    view.detailContent:SetHeight(math.max(1, -y + 6))
    if view.detailScroll and view.detailScroll.UpdateScrollChildRect then view.detailScroll:UpdateScrollChildRect() end
end

local function rowButton(view, index)
    local row = view.rowPool[index]
    if row then row:Show(); return row end

    row = CreateFrame("Button", nil, view.listContent)
    row:SetHeight(24)
    row.Highlight = row:CreateTexture(nil, "BACKGROUND")
    row.Highlight:SetAllPoints(row)
    row.Highlight:SetColorTexture(0.75, 0.58, 0.12, 0.18)
    row.Highlight:Hide()
    row.Name = createLabel(row, "GameFontHighlightSmall")
    row.Name:SetWordWrap(true)
    row.Name:SetPoint("TOPLEFT", row, "TOPLEFT", 7, -3)
    row.Name:SetPoint("RIGHT", row, "RIGHT", -5, 0)
    row:SetScript("OnEnter", function(button)
        local delivery = button.entry and button.entry.delivery
        if not delivery or delivery.materialPotentialCount == nil or not GameTooltip then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText("Potentiel matériel", 1, 0.82, 0)
        GameTooltip:AddLine(("Possibilités avec les ressources vérifiées : %d%s"):format(
            delivery.materialPotentialCount,
            delivery.materialPotentialIsLowerBound and " ou davantage" or ""), 1, 1, 1, true)
        if delivery.deliveryRestrictionsUnknown then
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
    local frame = CreateFrame("Frame", nil, parent)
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

    local backing = frame:CreateTexture(nil, "BACKGROUND")
    backing:SetAllPoints(frame)
    backing:SetColorTexture(0.055, 0.047, 0.035, 1)

    local left = makePanel(frame, {
        { "TOPLEFT", frame, "TOPLEFT", 4, -4 },
        { "BOTTOMLEFT", frame, "BOTTOMLEFT", 4, 4 },
    })
    left:SetWidth(274)
    local right = makePanel(frame, {
        { "TOPLEFT", left, "TOPRIGHT", 8, 0 },
        { "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4 },
    })

    local title = createLabel(left, "GameFontNormalLarge", "Commissions et caisses")
    title:SetPoint("TOPLEFT", left, "TOPLEFT", 5, -4)

    local search = CreateFrame("EditBox", nil, left, "InputBoxTemplate")
    search:SetAutoFocus(false)
    search:SetHeight(22)
    search:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    search:SetPoint("RIGHT", left, "RIGHT", -7, 0)
    search:SetTextInsets(5, 5, 0, 0)
    search:SetFontObject("GameFontHighlightSmall")
    search:SetScript("OnTextChanged", function() View:RefreshList() end)

    local scroll = CreateFrame("ScrollFrame", nil, left, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", search, "BOTTOMLEFT", -3, -7)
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
    detailHeader:SetPoint("TOPLEFT", right, "TOPLEFT", 8, -8)
    detailHeader:SetPoint("RIGHT", right, "RIGHT", -8, 0)
    detailHeader:SetHeight(36)
    detailHeader:EnableMouse(true)
    local detailIcon = detailHeader:CreateTexture(nil, "ARTWORK")
    detailIcon:SetSize(36, 36)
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
        GameTooltip:AddLine(("Identifiant : %d"):format(record.itemID), 1, 1, 1, true)
        if record.questID then GameTooltip:AddLine(("Quête associée : %d"):format(record.questID), 1, 1, 1, true) end
        if record.verification then GameTooltip:AddLine(record.verification, 0.8, 0.8, 0.8, true) end
        if record.source then GameTooltip:AddLine("Source : " .. record.source, 0.8, 0.8, 0.8, true) end
        if record.requirementSource then GameTooltip:AddLine("Conditions : " .. record.requirementSource, 0.8, 0.8, 0.8, true) end
        if record.tooltipText then GameTooltip:AddLine(record.tooltipText, 1, 1, 1, true) end
        if button.analysisNotes and button.analysisNotes ~= "" then
            GameTooltip:AddLine("Informations à confirmer", 1, 0.82, 0)
            GameTooltip:AddLine(button.analysisNotes, 0.8, 0.8, 0.8, true)
        end
        GameTooltip:Show()
    end)
    detailHeader:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    local detailBody = createLabel(right, "GameFontHighlightSmall")
    detailBody:SetPoint("TOPLEFT", detailHeader, "BOTTOMLEFT", 0, -10)
    detailBody:SetPoint("RIGHT", right, "RIGHT", -8, 0)
    detailBody:SetWordWrap(true)
    detailBody:SetHeight(88)

    local detailScroll = CreateFrame("ScrollFrame", nil, right, "ScrollFrameTemplate")
    detailScroll:SetPoint("TOPLEFT", detailBody, "BOTTOMLEFT", -3, -5)
    detailScroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -20, 2)
    local detailContent = CreateFrame("Frame", nil, detailScroll)
    detailContent:SetPoint("TOPLEFT", detailScroll, "TOPLEFT", 0, 0)
    detailContent:SetWidth(1)
    detailContent:SetHeight(1)
    detailScroll:SetScrollChild(detailContent)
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
    View.leftTitle = title
    View.left = left
    View.right = right
    View.search = search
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
    View.emptyLabels = {}
    View.collapsed = { orders = false, crates = false }
    View.entries = {}
    return frame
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
            header = CreateFrame("Button", nil, self.listContent)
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
        header:SetHeight(22)
        header:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 0, y)
        header:SetPoint("RIGHT", self.listContent, "RIGHT", 0, 0)
        if not header.Text then
            header.Text = createLabel(header, "GameFontNormal")
            header.Text:SetAllPoints(header)
        end
        header.Text:SetText((self.collapsed[category.key] and "+ " or "− ") .. category.label)
        y = y - 24

        if not self.collapsed[category.key] then
            local any = false
            for _, entry in ipairs(self.entries or {}) do
                local record = entry.record
                local recordCategory = record and record.category
                local name = entry.name or (record and NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record)) or (record and record.name) or ""
                if recordCategory == category.key and string.find(string.lower(name), query, 1, true) then
                    any = true
                    local row = rowButton(self, #self.rows + 1)
                    self.rows[#self.rows + 1] = row
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 2, y)
                    row:SetPoint("RIGHT", self.listContent, "RIGHT", -2, 0)
                    row.record = record
                    row.entry = entry
                    if self.selected == record then self.selectedEntry = entry end
                    local shortName = listDisplayName(name ~= "" and name or ("Objet " .. tostring(record.itemID)), recordCategory)
                    local state = entry.delivery and entry.delivery.state or "unknown"
                    local delivery = entry.delivery
                    local count = delivery and (delivery.potentialCount or delivery.materialPotentialCount)
                    local countText = count ~= nil and tostring(count) or "?"
                    if delivery and delivery.potentialCount == nil and delivery.materialPotentialCount ~= nil then
                        countText = "~" .. countText
                    elseif delivery and delivery.potentialIsLowerBound then
                        countText = "≥" .. countText
                    end
                    local suffix = type(count) == "number" and count == 0 and "" or " [" .. countText .. "]"
                    row.Name:SetText((COLOR[state] or COLOR.unknown) .. shortName .. suffix .. "|r")
                    local rowHeight = math.max(22, (row.Name.GetStringHeight and row.Name:GetStringHeight() or 16) + 6)
                    row.Name:SetHeight(rowHeight - 4)
                    row:SetHeight(rowHeight)
                    if row.Highlight then
                        if self.selected == record then row.Highlight:Show() else row.Highlight:Hide() end
                    end
                    y = y - rowHeight - 2
                end
            end
            if not any and #self.entries == 0 then
                local empty = self.emptyLabels[category.key]
                if not empty then
                    empty = createLabel(self.listContent, "GameFontDisableSmall")
                    self.emptyLabels[category.key] = trackBlock(self, empty)
                else
                    trackBlock(self, empty)
                end
                empty:Show()
                empty:SetText(category.key == "orders" and "Aucune commande Forever vérifiée dans le catalogue." or "Aucune caisse Forever vérifiée dans le catalogue.")
                empty:ClearAllPoints()
                empty:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 8, y)
                empty:SetWidth(228)
                empty:SetHeight(30)
                y = y - 32
            elseif not any and query == "" then
                local empty = self.emptyLabels[category.key]
                if not empty then
                    empty = createLabel(self.listContent, "GameFontDisableSmall")
                    self.emptyLabels[category.key] = trackBlock(self, empty)
                else
                    trackBlock(self, empty)
                end
                empty:Show()
                empty:SetText("Aucun élément possédé vérifié.")
                empty:ClearAllPoints()
                empty:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 8, y)
                empty:SetWidth(228)
                empty:SetHeight(18)
                y = y - 20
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
        self.detailIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        self.detailTitle:SetText("Sélectionnez une commande ou une caisse")
        self.detailBody:SetText("Les détails confirmés apparaîtront ici. Les quantités inconnues restent distinctes de zéro.")
        self.detailBody:SetHeight(58)
        self.detailContent:SetHeight(1)
        return
    end

    local title = displayName(record.itemID, record)
    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
    self.detailIcon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    self.detailTitle:SetText(title)
    local titleHeight = self.detailTitle.GetStringHeight and self.detailTitle:GetStringHeight() or 18
    self.detailHeader:SetHeight(math.max(36, titleHeight))
    self.detailHeader.record = record

    local lines, analysisNotes = {}, {}
    for _, entry in ipairs(self.entries or {}) do
        if entry.record == record then
            lines[#lines + 1] = "Possédé : " .. tostring(entry.ownedKnown or "?") .. (entry.ownedUncertain and " minimum" or "")
            local delivery = entry.delivery or { state = "unknown" }
            if record.deliveryMode == "sealed_crate" then
                lines[#lines + 1] = "|cff55dd77Caisse remplie|r"
            else
                lines[#lines + 1] = (COLOR[delivery.state] or COLOR.unknown) .. (STATE_LABEL[delivery.state] or STATE_LABEL.unknown) .. "|r"
            end
            if delivery.materialPotentialCount ~= nil then
                lines[#lines + 1] = "Préparations possibles : " .. tostring(delivery.materialPotentialCount)
                if delivery.deliveryRestrictionsUnknown then analysisNotes[#analysisNotes + 1] = "Les composants disponibles ne confirment pas l’éligibilité à la livraison." end
            elseif delivery.potentialCount ~= nil and record.deliveryMode ~= "sealed_crate" then
                lines[#lines + 1] = "Livraisons préparables : " .. (delivery.potentialIsLowerBound and "≥" or "") .. tostring(delivery.potentialCount)
            end
            if entry.bankUnknown then analysisNotes[#analysisNotes + 1] = "Le contenu de la banque n’est pas connu." end
            if entry.bagsUnknown then analysisNotes[#analysisNotes + 1] = "Le contenu des sacs n’est pas actualisé." end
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
    local translatedTooltip = record.tooltipText and TOOLTIP_TRANSLATIONS[record.tooltipText]
    if translatedTooltip then lines[#lines + 1] = translatedTooltip end
    local hasVerifiedDeliveryFact = false
    if record.faction then lines[#lines + 1] = "Destinataire : " .. tostring(record.faction); hasVerifiedDeliveryFact = true end
    if record.reputation then lines[#lines + 1] = "Réputation : " .. tostring(record.reputation); hasVerifiedDeliveryFact = true end
    local individualRewards = formatRewards(record.individualRewards)
    if individualRewards then lines[#lines + 1] = "Récompense individuelle : " .. individualRewards; hasVerifiedDeliveryFact = true end
    local multiDeliveryRewards = formatRewards(record.multiDeliveryRewards)
    if multiDeliveryRewards then lines[#lines + 1] = "Récompenses de quête multi-livraison : " .. multiDeliveryRewards; hasVerifiedDeliveryFact = true end
    if record.deliveryNPC then lines[#lines + 1] = "À livrer à : " .. tostring(record.deliveryNPC); hasVerifiedDeliveryFact = true end
    if record.deliveryLocation then lines[#lines + 1] = "Lieu : " .. tostring(record.deliveryLocation); hasVerifiedDeliveryFact = true end
    if not hasVerifiedDeliveryFact then analysisNotes[#analysisNotes + 1] = "Récompense, gain de réputation et destinataire non confirmés." end
    self.detailHeader.analysisNotes = table.concat(analysisNotes, "\n")
    self.detailBody:SetText(table.concat(lines, "\n"))
    local bodyHeight = self.detailBody.GetStringHeight and self.detailBody:GetStringHeight() or (#lines * 14)
    self.detailBody:SetHeight(math.max(58, bodyHeight))
    renderRequirementRows(self, record, -4)
end
