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
    if type(record.name) == "string" and record.name ~= "" then return record.name end
    if C_Item and type(C_Item.GetItemNameByID) == "function" then
        return C_Item.GetItemNameByID(itemID)
    end
    return nil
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
    frame:SetPoint("TOPLEFT", professionsFrame.CraftingPage, "TOPLEFT", 5, -72)
    frame:SetPoint("BOTTOMRIGHT", professionsFrame.CraftingPage, "BOTTOMRIGHT", -5, 5)
    frame:SetFrameLevel(professionsFrame.CraftingPage:GetFrameLevel() + 4)
    frame:EnableMouse(true)
    frame:Hide()

    local backing = frame:CreateTexture(nil, "BACKGROUND")
    backing:SetAllPoints(frame)
    backing:SetColorTexture(0.055, 0.047, 0.035, 0.96)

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

    View.frame = frame
    View.left = left
    View.right = right
    View.search = search
    View.scroll = scroll
    View.listContent = content
    View.detailIcon = detailIcon
    View.detailTitle = detailTitle
    View.detailBody = detailBody
    View.rows = {}
    View.rowPool = {}
    View.dynamicBlocks = {}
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
                    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
                    row.Icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                    row.Name:SetText(name ~= "" and name or ("Objet " .. tostring(record.itemID)))
                    local state = entry.delivery and entry.delivery.state or "unknown"
                    local count = entry.delivery and entry.delivery.potentialCount
                    row.Name:SetText((COLOR[state] or COLOR.unknown) .. row.Name:GetText() .. "|r")
                    local knownOwned = tostring(entry.ownedKnown or "?")
                    if entry.ownedUncertain and type(entry.ownedKnown) == "number" then knownOwned = "≥" .. knownOwned end
                    row.Count:SetText("[" .. (count ~= nil and tostring(count) or "?") .. "]  Possédé : " .. knownOwned)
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

    self.listContent:SetHeight(math.max(1, -y))
    if self.scroll and self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
end

function View:RefreshDetails()
    if not self.detailTitle then return end
    local record = self.selected
    if type(record) ~= "table" then
        self.detailIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        self.detailTitle:SetText("Sélectionnez une commande ou une caisse")
        self.detailBody:SetText("Les objets ne seront listés qu’après validation de leur identifiant et de leurs données Forever.\n\nLa banque inconnue reste distincte d’une banque vérifiée vide.")
        return
    end

    local title = (NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record)) or record.name or ("Objet " .. tostring(record.itemID))
    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
    self.detailIcon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    self.detailTitle:SetText(title)

    local lines = {}
    for _, entry in ipairs(self.entries or {}) do
        if entry.record == record then
            lines[#lines + 1] = "Possédé : " .. tostring(entry.ownedKnown or "?") .. (entry.ownedUncertain and " ou davantage (autre source inconnue)" or "")
            local delivery = entry.delivery or { state = "unknown" }
            lines[#lines + 1] = (COLOR[delivery.state] or COLOR.unknown) .. (STATE_LABEL[delivery.state] or STATE_LABEL.unknown) .. "|r"
            if delivery.potentialCount ~= nil then lines[#lines + 1] = "Livraisons potentielles : " .. tostring(delivery.potentialCount) end
            if entry.bankUnknown then lines[#lines + 1] = "Banque : quantité inconnue (aucune quantité n’est supposée nulle)." end
            if entry.bagsUnknown then lines[#lines + 1] = "Sacs : quantité inconnue (aucune quantité n’est supposée nulle)." end
            break
        end
    end
    if type(record.requirements) == "table" then
        lines[#lines + 1] = "Composants requis :"
        for _, requirement in ipairs(record.requirements) do
            local optionNames = {}
            for _, itemID in ipairs(requirement.itemIDs or {}) do
                local name = C_Item and type(C_Item.GetItemNameByID) == "function" and C_Item.GetItemNameByID(itemID)
                optionNames[#optionNames + 1] = name or ("objet " .. tostring(itemID))
            end
            local choice = #optionNames > 1 and ("Au choix : " .. table.concat(optionNames, " ou ")) or (optionNames[1] or "objet non identifié")
            local required = type(requirement.quantity) == "number" and tostring(requirement.quantity) or "?"
            local bag, bank = self.bagCounts, self.bankCounts
            local availableText
            if type(bag) == "table" and type(bank) == "table" and type(requirement.itemIDs) == "table" and #requirement.itemIDs == 1 then
                local itemID = requirement.itemIDs[1]
                local bagCount, bankCount = bag[itemID] or 0, bank[itemID] or 0
                local missing = math.max(0, (requirement.quantity or 0) - bagCount - bankCount)
                availableText = string.format("Sacs : %d | Banque : %d | Manquant : %d", bagCount, bankCount, missing)
            elseif type(bag) == "table" and type(requirement.itemIDs) == "table" and #requirement.itemIDs == 1 then
                local bagCount = bag[requirement.itemIDs[1]] or 0
                availableText = "Sacs : " .. tostring(bagCount) .. " | Banque : ? | Manquant : ?"
            else
                availableText = "Disponibilité : ? (alternatives ou source non vérifiées)"
            end
            lines[#lines + 1] = string.format("• %s — requis : %s", choice, required)
            lines[#lines + 1] = "  " .. availableText
        end
    else
        lines[#lines + 1] = "Exigences : données Forever non vérifiées."
    end
    lines[#lines + 1] = "Faction : " .. tostring(record.faction or "à vérifier")
    lines[#lines + 1] = "Réputation de cette livraison : " .. tostring(record.reputation or "à vérifier")
    if type(record.individualRewards) == "table" then
        lines[#lines + 1] = "Récompenses individuelles : " .. table.concat(record.individualRewards, ", ")
    else
        lines[#lines + 1] = "Récompenses individuelles : à vérifier"
    end
    if type(record.multiDeliveryRewards) == "table" then
        lines[#lines + 1] = "Récompenses de quête multi-livraison : " .. table.concat(record.multiDeliveryRewards, ", ")
    end
    lines[#lines + 1] = "PNJ : " .. tostring(record.deliveryNPC or "à vérifier")
    self.detailBody:SetText(table.concat(lines, "\n"))
end
