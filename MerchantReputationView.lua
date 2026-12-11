local _, NS = ...

local View = {}
NS.MerchantReputationView = View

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
    row.Icon:SetSize(22, 22)
    row.Name = createLabel(row, "GameFontHighlightSmall")
    row.Name:SetWordWrap(true)
    row.Values = createLabel(row, "GameFontDisableSmall")
    row.Sources = createLabel(row, "GameFontDisableSmall")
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

local function renderRequirementRows(view, record, startY)
    local y, rowIndex, labelIndex = startY, 0, 0
    local function addLabel(text, template)
        labelIndex = labelIndex + 1
        y = detailLabel(view, labelIndex, text, template, y)
    end
    if record.requirementsVerified ~= true or type(record.requirements) ~= "table" then
        addLabel("Composants et conditions : données Forever non vérifiées.", "GameFontDisableSmall")
        view.detailContent:SetHeight(math.max(1, -y + 6))
        return
    end
    addLabel("Composants nécessaires", "GameFontNormal")
    for groupIndex, group in ipairs(record.requirements) do
        local alternatives = group.alternatives or {}
        if #alternatives > 1 then addLabel(("Choix %d — une seule alternative suffit"):format(groupIndex), "GameFontNormalSmall") end
        for alternativeIndex, bundle in ipairs(alternatives) do
            if #alternatives > 1 then addLabel("Option " .. alternativeIndex, "GameFontDisableSmall") end
            for _, component in ipairs(bundle) do
                rowIndex = rowIndex + 1
                local row = componentRow(view, rowIndex)
                local bags, bank, missing, supply, buy = componentCounts(view, component)
                local name = displayName(component.itemID)
                row.item = { itemID = component.itemID, quantity = component.quantity, name = name, bags = bags, bank = bank, missing = missing, vendor = supply, buy = buy }
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", view.detailContent, "TOPLEFT", 6, y)
                row:SetPoint("RIGHT", view.detailContent, "RIGHT", -6, 0)
                row.Icon:ClearAllPoints()
                row.Icon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
                local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(component.itemID)
                row.Icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                row.Name:ClearAllPoints()
                row.Name:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 5, 0)
                row.Name:SetPoint("RIGHT", row, "RIGHT", -2, 0)
                row.Name:SetText(name)
                local nameHeight = row.Name.GetStringHeight and row.Name:GetStringHeight() or math.max(14, math.ceil(#name / 36) * 14)
                nameHeight = math.max(14, nameHeight)
                row.Name:SetHeight(nameHeight)
                row.Values:ClearAllPoints()
                row.Values:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -1)
                row.Values:SetPoint("RIGHT", row, "RIGHT", -2, 0)
                row.Values:SetText(("Requis : %d  |  Manquant : %s"):format(component.quantity, missing ~= nil and tostring(missing) or "?"))
                row.Sources:ClearAllPoints()
                row.Sources:SetPoint("TOPLEFT", row.Values, "BOTTOMLEFT", 0, -1)
                row.Sources:SetPoint("RIGHT", row, "RIGHT", -2, 0)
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
                row:SetHeight(nameHeight + 40)
                view.componentRows[#view.componentRows + 1] = row
                y = y - nameHeight - 44
            end
        end
    end
    view.detailContent:SetHeight(math.max(1, -y + 6))
    if view.detailScroll and view.detailScroll.UpdateScrollChildRect then view.detailScroll:UpdateScrollChildRect() end
end

local function rowButton(view, index)
    local row = view.rowPool[index]
    if row then row:Show(); return row end

    row = CreateFrame("Button", nil, view.listContent)
    row:SetHeight(34)
    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(26, 26)
    row.Icon:SetPoint("LEFT", row, "LEFT", 2, 0)
    row.Name = createLabel(row, "GameFontHighlightSmall")
    row.Name:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 5, -1)
    row.Name:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.Count = createLabel(row, "GameFontDisableSmall")
    row.Count:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -2)
    row:SetScript("OnClick", function(button)
        view.selected = button.record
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

    local frame = CreateFrame("Frame", nil, professionsFrame.CraftingPage)
    -- Cover the old profession title/progress area while this owned page is
    -- selected. Native anchors and profession frames remain untouched.
    frame:SetPoint("TOPLEFT", professionsFrame.CraftingPage, "TOPLEFT", 5, -4)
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

    local title = createLabel(left, "GameFontNormalLarge", "Réputation des marchands")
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
    content:SetWidth(244)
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

    local detailIcon = right:CreateTexture(nil, "ARTWORK")
    detailIcon:SetSize(36, 36)
    detailIcon:SetPoint("TOPLEFT", right, "TOPLEFT", 8, -8)
    local detailTitle = createLabel(right, "GameFontNormalLarge")
    detailTitle:SetPoint("TOPLEFT", detailIcon, "TOPRIGHT", 8, -1)
    detailTitle:SetPoint("RIGHT", right, "RIGHT", -8, 0)
    local detailBody = createLabel(right, "GameFontHighlightSmall")
    detailBody:SetPoint("TOPLEFT", detailIcon, "BOTTOMLEFT", 0, -10)
    detailBody:SetPoint("RIGHT", right, "RIGHT", -8, 0)
    detailBody:SetWordWrap(true)
    detailBody:SetHeight(88)

    local detailScroll = CreateFrame("ScrollFrame", nil, right, "ScrollFrameTemplate")
    detailScroll:SetPoint("TOPLEFT", detailBody, "BOTTOMLEFT", -3, -5)
    detailScroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -20, 2)
    local detailContent = CreateFrame("Frame", nil, detailScroll)
    detailContent:SetPoint("TOPLEFT", detailScroll, "TOPLEFT", 0, 0)
    detailContent:SetWidth(300)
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
    View.left = left
    View.right = right
    View.search = search
    View.scroll = scroll
    View.listContent = content
    View.detailIcon = detailIcon
    View.detailTitle = detailTitle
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
    self.entries = entries or {}
    self.bagCounts = bagCounts
    self.bankCounts = bankCounts
    self:RefreshList()
    self:RefreshDetails()
end

function View:RefreshList()
    if not self.frame then return end
    clearRows(self)

    local y = -2
    local query = self.search and string.lower(self.search:GetText() or "") or ""
    local categories = {
        { key = "orders", label = "Commandes" },
        { key = "crates", label = "Caisses" },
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
                    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
                    row.Icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                    row.Name:SetText(name ~= "" and name or ("Objet " .. tostring(record.itemID)))
                    local state = entry.delivery and entry.delivery.state or "unknown"
                    local count = entry.delivery and entry.delivery.potentialCount
                    row.Name:SetText((COLOR[state] or COLOR.unknown) .. row.Name:GetText() .. "|r")
                    local knownOwned = tostring(entry.ownedKnown or "?")
                    if entry.ownedUncertain and type(entry.ownedKnown) == "number" then knownOwned = "≥" .. knownOwned end
                    local countText = count ~= nil and tostring(count) or "?"
                    if entry.delivery and entry.delivery.potentialIsLowerBound then countText = "=" .. countText end
                    row.Count:SetText("[" .. countText .. "]  Possédé : " .. knownOwned)
                    if self.selected == record then row.Name:SetText("|cffffd100" .. name .. "|r") end
                    y = y - 36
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
        if row.record == self.selected then selectedVisible = true; break end
    end
    if self.selected and not selectedVisible then
        self.selected = nil
        self.selectedEntry = nil
        self:RefreshDetails()
    end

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
        self.detailBody:SetText("Les conditions détaillées apparaîtront ici lorsqu’elles auront été vérifiées.\n\nUne banque inconnue reste distincte d’une banque vérifiée vide.")
        self.detailBody:SetHeight(58)
        self.detailContent:SetHeight(1)
        return
    end

    local title = displayName(record.itemID, record)
    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
    self.detailIcon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    self.detailTitle:SetText(title)

    local lines = {}
    for _, entry in ipairs(self.entries or {}) do
        if entry.record == record then
            lines[#lines + 1] = "Possédé : " .. tostring(entry.ownedKnown or "?") .. (entry.ownedUncertain and " ou davantage (autre source inconnue)" or "")
            local delivery = entry.delivery or { state = "unknown" }
            lines[#lines + 1] = (COLOR[delivery.state] or COLOR.unknown) .. (STATE_LABEL[delivery.state] or STATE_LABEL.unknown) .. "|r"
            if delivery.potentialCount ~= nil then
                lines[#lines + 1] = "Livraisons potentielles : " .. (delivery.potentialIsLowerBound and "≥" or "") .. tostring(delivery.potentialCount)
            end
            if entry.bankUnknown then lines[#lines + 1] = "Banque : quantité inconnue (non assimilée à zéro)." end
            if entry.bagsUnknown then lines[#lines + 1] = "Sacs : quantité inconnue (non assimilée à zéro)." end
            if delivery.immediateCount ~= nil then
                lines[#lines + 1] = "Livraisons immédiates : " .. tostring(delivery.immediateCount)
            end
            break
        end
    end
    if record.candidate == true then
        local observed = self.selectedEntry and self.selectedEntry.observedInInventory
        lines[#lines + 1] = observed and "ID confirme par l'inventaire observe ; fiche de livraison encore candidate."
            or "ID candidat : non validé individuellement."
    end
    if record.requiredLevel then lines[#lines + 1] = "Niveau requis : " .. tostring(record.requiredLevel) end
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
    if record.tooltipText then lines[#lines + 1] = "Infobulle vérifiée : " .. record.tooltipText end
    lines[#lines + 1] = "Faction : " .. tostring(record.faction or "non vérifiée")
    lines[#lines + 1] = "Réputation individuelle : " .. tostring(record.reputation or "non vérifiée")
    lines[#lines + 1] = "Récompenses individuelles : " .. (type(record.individualRewards) == "table" and table.concat(record.individualRewards, ", ") or "non vérifiées")
    if type(record.multiDeliveryRewards) == "table" then
        lines[#lines + 1] = "Récompenses de quête multi-livraison : " .. table.concat(record.multiDeliveryRewards, ", ")
    end
    lines[#lines + 1] = "PNJ : " .. tostring(record.deliveryNPC or "non vérifié")
    self.detailBody:SetText(table.concat(lines, "\n"))
    local bodyHeight = self.detailBody.GetStringHeight and self.detailBody:GetStringHeight() or (#lines * 14)
    self.detailBody:SetHeight(math.max(58, bodyHeight))
    renderRequirementRows(self, record, -4)
end
