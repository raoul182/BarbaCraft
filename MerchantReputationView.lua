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
    unknown = "Conditions non établies",
}

local PROFESSION_ARTICLES = {
    [129] = "le secourisme", [164] = "la forge", [165] = "le travail du cuir",
    [171] = "l'alchimie", [182] = "l'herboristerie", [185] = "la cuisine",
    [186] = "le minage", [197] = "la couture", [202] = "l'ingénierie",
    [333] = "l'enchantement", [356] = "la pêche", [393] = "le dépeçage",
}

local function unpracticedProfessionMessage(requested)
    if not requested or not requested.professionID or not NS.GetPracticedComponentUtilityProfessions then return nil end
    local practiced, complete = NS.GetPracticedComponentUtilityProfessions()
    if type(practiced) ~= "table" or complete ~= true or practiced[requested.professionID] then return nil end
    local name = PROFESSION_ARTICLES[requested.professionID] or "ce métier"
    return "Vous ne pratiquez pas " .. name .. "."
end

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
local itemTooltipContexts = setmetatable({}, { __mode = "k" })
local itemTooltipContextHookInstalled = false

local function capitalizeFrenchInitial(text)
    if type(text) ~= "string" or text == "" then return text end
    local first = text:sub(1, 1)
    if first:byte() < 128 then return first:upper() .. text:sub(2) end
    for lower, upper in pairs(FRENCH_INITIALS) do
        if text:sub(1, #lower) == lower then return upper .. text:sub(#lower + 1) end
    end
    return text
end

local function unknownPreparationLabel(entry)
    if entry.bagsUnknown and entry.bankUnknown then return "inconnues (stocks non vérifiés)" end
    if entry.bagsUnknown then return "inconnues (sacs non vérifiés)" end
    if entry.bankUnknown then return "inconnues (banque non vérifiée)" end
    if entry.record and entry.record.requirementsVerified ~= true and entry.demandResolution ~= "verified" then
        return "inconnues (demande non confirmée)"
    end
    if entry.preparationReason == "recipe_knowledge" then
        return "inconnues (recette non observée)"
    end
    if entry.preparationReason == "recipe_unlearned" then
        return "inconnues (recette non apprise)"
    end
    if entry.preparationReason == "recipe_data_unavailable" then
        return "inconnues (données de recette indisponibles)"
    end
    if entry.preparationReason == "components" then
        return "inconnues (composants de fabrication incomplets)"
    end
    return "inconnues (stocks incomplets)"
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

local function installItemTooltipContextHook()
    local types = Enum and Enum.TooltipDataType
    if itemTooltipContextHookInstalled then return true end
    if not types or not types.Item or not TooltipDataProcessor or
        type(TooltipDataProcessor.AddTooltipPostCall) ~= "function" then return false end
    TooltipDataProcessor.AddTooltipPostCall(types.Item, function(tooltip, data)
        local owner = tooltip and type(tooltip.GetOwner) == "function" and tooltip:GetOwner()
        local context = owner and itemTooltipContexts[owner]
        if not context or context.itemID and data and data.id and context.itemID ~= data.id then return end
        for _, line in ipairs(context.lines or {}) do
            tooltip:AddLine(line.text, line.r, line.g, line.b, line.wrap == true)
        end
    end)
    itemTooltipContextHookInstalled = true
    return true
end

local function showNativeItemTooltip(owner, itemID, lines)
    if not owner or type(itemID) ~= "number" or itemID <= 0 or not GameTooltip then return false end
    itemTooltipContexts[owner] = { itemID = itemID, lines = lines or {} }
    installItemTooltipContextHook()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if type(GameTooltip.SetItemByID) == "function" then
        GameTooltip:SetItemByID(itemID)
        GameTooltip:Show()
        return true
    end
    if type(GameTooltip.SetHyperlink) == "function" then
        GameTooltip:SetHyperlink("item:" .. tostring(itemID))
        GameTooltip:Show()
        return true
    end
    return false
end

local function hideNativeItemTooltip(owner)
    if not GameTooltip or not owner then return end
    itemTooltipContexts[owner] = nil
    local owned = type(GameTooltip.IsOwned) == "function" and GameTooltip:IsOwned(owner)
    if not owned and type(GameTooltip.GetOwner) == "function" then owned = GameTooltip:GetOwner() == owner end
    if owned then GameTooltip:Hide() end
end

local function nativeItemLink(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return nil end
    if C_Item and type(C_Item.GetItemLink) == "function" then
        local ok, link = pcall(C_Item.GetItemLink, itemID)
        if ok and type(link) == "string" and link ~= "" then return link end
    end
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, first, link = pcall(C_Item.GetItemInfo, itemID)
        if ok and type(first) == "table" then link = first.hyperlink or first.itemLink end
        if ok and type(link) == "string" and link ~= "" then return link end
    end
    if type(GetItemInfo) == "function" then
        local ok, _, link = pcall(GetItemInfo, itemID)
        if ok and type(link) == "string" and link ~= "" then return link end
    end
    return "item:" .. tostring(itemID)
end

function NS.HandleMerchantItemModifiedClick(owner, mouseButton, itemID)
    if mouseButton ~= "LeftButton" then return false end
    if type(IsModifiedClick) == "function" and
        (IsModifiedClick("CHATLINK") or IsModifiedClick("DRESSUP")) then
        local link = nativeItemLink(itemID)
        if not link then return true end
        if type(HandleModifiedItemClick) == "function" then
            HandleModifiedItemClick(link)
        elseif ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" then
            ChatFrameUtil.InsertLink(link)
        elseif type(ChatEdit_InsertLink) == "function" then
            ChatEdit_InsertLink(link)
        end
        return true
    end
    if type(IsAltKeyDown) == "function" and IsAltKeyDown() and
        not (type(IsShiftKeyDown) == "function" and IsShiftKeyDown()) then return true end
    return false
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

local function displayCategory(entry)
    local record = type(entry) == "table" and entry.record
    if not record then return nil end
    return NS.GetMerchantReputationDisplayCategory and NS.GetMerchantReputationDisplayCategory(record, entry) or record.category
end

local function createLabel(parent, template, text)
    local label = parent:CreateFontString(nil, "ARTWORK", template or "GameFontNormal")
    label:SetText(text or "")
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    return label
end

local function clearRows(view)
    for _, row in ipairs(view.rowPool) do hideNativeItemTooltip(row); row:Hide() end
    wipe(view.rows)
    for _, block in ipairs(view.dynamicBlocks) do block:Hide() end
    wipe(view.dynamicBlocks)
end

local function componentRow(view, index)
    local row = view.componentRowPool[index]
    if row then row:Show(); return row end
    row = CreateFrame("Frame", nil, view.detailContent, "ProfessionsReagentSlotBaseTemplate")
    -- Keep native minimum height/visuals but size each column to its actual
    -- available width once the profession layout has been measured.
    row:SetWidth(180)
    row:EnableMouse(true)
    row.Button:EnableMouse(false)
    row.Button:ClearAllPoints()
    row.Button:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.Button.CropFrame:Hide()
    row.Icon = row.Button.Icon
    row.Icon:ClearAllPoints()
    row.Icon:SetPoint("TOPLEFT", row.Button, "TOPLEFT", 3, -3)
    row.Icon:SetPoint("BOTTOMRIGHT", row.Button, "BOTTOMRIGHT", -3, 3)
    row.Button.IconBorder:Show()
    row.Sources = createLabel(row, "GameFontDisableSmall")
    row.Sources:SetJustifyV("TOP")
    row.Sources:SetWordWrap(true)
    row:SetScript("OnEnter", function(button)
        local item = button.item
        if not item then return end
        showNativeItemTooltip(button, item.itemID)
    end)
    row:SetScript("OnLeave", function(button) hideNativeItemTooltip(button) end)
    row:SetScript("OnMouseUp", function(button, mouseButton)
        local item = button.item
        if item then NS.HandleMerchantItemModifiedClick(button, mouseButton, item.itemID) end
    end)
    view.componentRowPool[index] = row
    return row
end

local function detailLabel(view, index, text, template, y, sectionHeading)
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
    label:SetPoint("TOPLEFT", view.detailContent, "TOPLEFT", 28, y)
    label:SetWidth(math.max(1, view.detailContent:GetWidth() - 40))
    label:SetHeight(0)
    if sectionHeading and not label.Divider then
        label.Divider = view.detailContent:CreateTexture(nil, "ARTWORK")
        label.Divider:SetAtlas("Options_HorizontalDivider")
        label.Divider:SetPoint("BOTTOMLEFT", label, "TOPLEFT", 0, 5)
        label.Divider:SetPoint("BOTTOMRIGHT", label, "TOPRIGHT", 0, 5)
        label.Divider:SetHeight(2)
    end
    if label.Divider then label.Divider:SetShown(sectionHeading == true) end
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
    local labels, items = {}, {}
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
                if type(reward.itemID) == "number" and reward.itemID > 0 then
                    items[#items + 1] = { itemID = reward.itemID, quantity = quantity }
                else
                    labels[#labels + 1] = quantity and quantity > 1 and (name .. " × " .. quantity) or name
                end
            end
        end
    end
    return #labels > 0 and table.concat(labels, ", ") or nil, items
end

local function itemTooltipRow(view, index)
    local row = view.itemTooltipRowPool[index]
    if row then row:Show(); return row end
    row = CreateFrame("Frame", nil, view.detailContent)
    row:SetHeight(20)
    row:EnableMouse(true)
    row.Name = createLabel(row, "GameFontHighlightSmall")
    row.Name:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.Name:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.Name:SetWordWrap(true)
    row.Name:SetHeight(0)
    row.Name:SetJustifyV("TOP")
    row:SetScript("OnEnter", function(button)
        showNativeItemTooltip(button, button.itemID)
    end)
    row:SetScript("OnLeave", function(button)
        hideNativeItemTooltip(button)
    end)
    row:SetScript("OnMouseUp", function(button, mouseButton)
        NS.HandleMerchantItemModifiedClick(button, mouseButton, button.itemID)
    end)
    view.itemTooltipRowPool[index] = row
    return row
end

local function refreshScroll(scroll, content, offset)
    scroll:UpdateScrollChildRect()
    local viewportHeight = scroll:GetHeight()
    local range = math.max(0, content:GetHeight() - viewportHeight)
    scroll:SetVerticalScroll(math.min(range, offset or scroll:GetVerticalScroll()))
    scroll.bar:SetShown(viewportHeight > 0 and range > 0)
end

local function renderRequirementRows(view, record, startY, sections, suppressRequirements, requested, professionMessage)
    local y, rowIndex, labelIndex = startY, 0, 0
    local function addLabel(text, template, sectionHeading)
        labelIndex = labelIndex + 1
        y = detailLabel(view, labelIndex, text, template, y, sectionHeading)
    end
    local function finish()
        local itemRowIndex = 0
        for _, section in ipairs(sections or {}) do
            y = y - 20
            addLabel(section.title, "GameFontNormal", true)
            if #section.lines > 0 then addLabel(table.concat(section.lines, "\n"), "GameFontHighlightSmall") end
            for _, item in ipairs(section.items or {}) do
                if type(item.itemID) == "number" and item.itemID > 0 then
                    itemRowIndex = itemRowIndex + 1
                    local row = itemTooltipRow(view, itemRowIndex)
                    row.itemID = item.itemID
                    local name = displayName(item.itemID)
                    if name == "Objet " .. tostring(item.itemID) and C_Item and
                        type(C_Item.RequestLoadItemDataByID) == "function" and not requestedRewardItemData[item.itemID] then
                        requestedRewardItemData[item.itemID] = true
                        C_Item.RequestLoadItemDataByID(item.itemID)
                    end
                    local quantity = type(item.quantity) == "number" and item.quantity > 1 and (" × " .. item.quantity) or ""
                    row.Name:SetHeight(0)
                    row.Name:SetText((item.prefix and (item.prefix .. " : ") or "") .. name .. quantity)
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", view.detailContent, "TOPLEFT", 36, y)
                    row:SetPoint("RIGHT", view.detailContent, "RIGHT", -18, 0)
                    row.Name:SetWidth(math.max(1, view.detailContent:GetWidth() - 58))
                    local rowHeight = math.max(20, row.Name.GetStringHeight and row.Name:GetStringHeight() or 20)
                    row:SetHeight(rowHeight)
                    y = y - rowHeight - 3
                end
            end
        end
        for index = itemRowIndex + 1, #(view.itemTooltipRowPool or {}) do
            hideNativeItemTooltip(view.itemTooltipRowPool[index])
            view.itemTooltipRowPool[index]:Hide()
        end
        view.detailContent:SetHeight(math.max(1, -y + 10))
        refreshScroll(view.detailScroll, view.detailContent)
    end
    if record.deliveryMode == "sealed_crate" then
        addLabel("|cff55dd77Déjà remplie|r", "GameFontNormal")
        if record.deliveryRecipient then
            addLabel("À remettre au " .. tostring(record.deliveryRecipient) .. ".", "GameFontHighlightSmall")
        end
        finish()
        return
    end
    if suppressRequirements then finish(); return end
    local requirements = record.requirementsVerified == true and record.requirements or nil
    if not requirements and requested then
        requirements = { { alternatives = { { { itemID = requested.itemID, quantity = requested.quantity } } },
            heading = "Objet demandé" } }
    end
    if not requirements then
        if record.category == "orders" then
            addLabel("Objet demandé", "GameFontNormal")
            if requested then
                addLabel("La recette ou ses composants ne sont pas confirmés dans le catalogue.", "GameFontDisableSmall")
            elseif record.requestedRecipe then
                addLabel("La recette est identifiée, mais les composants requis ne sont pas confirmés.", "GameFontDisableSmall")
            else
                addLabel("L'objet demandé n'est pas identifié; ses composants de fabrication ne peuvent pas être listés.", "GameFontDisableSmall")
            end
        elseif record.category == "crates" then
            addLabel("Les alternatives de remplissage ne sont pas confirmées dans les données disponibles.", "GameFontDisableSmall")
        else
            addLabel("Les composants requis ne sont pas confirmés dans les données disponibles.", "GameFontDisableSmall")
        end
        finish()
        return
    end
    if professionMessage then
        addLabel(professionMessage, "GameFontDisableSmall")
        requirements = { { alternatives = { { { itemID = requested.itemID, quantity = requested.quantity } } }, heading = "Objet demandé" } }
    elseif requested and not requested.recipe then
        addLabel("Les composants de fabrication ne sont pas établis pour cette association.", "GameFontDisableSmall")
    end
    -- Two 180 px native reagent slots plus their spacing and panel inset must
    -- fit before arranging components in columns.
    local contentWidth = view.detailContent:GetWidth()
    if contentWidth < 100 then
        -- The first refresh can precede the native viewport's size event.
        -- Do not draw reagent slots outside an as-yet unmeasured panel.
        finish()
        return
    end
    local columns = contentWidth >= 410 and 2 or 1
    local slotWidth = math.max(1, math.floor((contentWidth - 28 - 12 - (columns - 1) * 8) / columns))
    local groups = {}
    for _, group in ipairs(requirements) do groups[#groups + 1] = group end
    local recipe = requested and requested.recipe
    if not professionMessage and recipe and type(recipe.reagents) == "table" and #recipe.reagents > 0 then
        local outputQuantity = type(recipe.outputQuantity) == "number" and recipe.outputQuantity > 0 and
            math.floor(recipe.outputQuantity) or 1
        local crafts = math.max(1, math.ceil((requested.quantity or 1) / outputQuantity))
        local reagents = {}
        for _, ingredient in ipairs(recipe.reagents) do
            if type(ingredient.itemID) == "number" and type(ingredient.quantity) == "number" then
                reagents[#reagents + 1] = { itemID = ingredient.itemID, quantity = ingredient.quantity * crafts }
            end
        end
        if #reagents > 0 then
            groups[#groups + 1] = { alternatives = { reagents }, heading = "Composants pour une fabrication" }
        end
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
                local x = 28 + column * (slotWidth + 8)
                local rowY = y
                for prior = 1, rowNumber - 1 do rowY = rowY - maxRowHeights[prior] end
                row:SetPoint("TOPLEFT", view.detailContent, "TOPLEFT", x, rowY)
                row:SetWidth(slotWidth)
                local textWidth = math.max(1, slotWidth - 54)
                row.Name:ClearAllPoints()
                row.Name:SetPoint("TOPLEFT", row, "TOPLEFT", 46, -4)
                row.Name:SetWidth(textWidth)
                row.Name:SetHeight(0)
                row.Name:SetJustifyV("TOP")
                row.Name:SetWordWrap(true)
                row.Sources:ClearAllPoints()
                row.Sources:SetWidth(textWidth)
                row.Sources:SetHeight(0)
                local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(component.itemID)
                row.Icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                local observed = (bags or 0) + (bank or 0)
                local available = bags ~= nil and bank ~= nil and tostring(observed) or
                    (observed > 0 and ("≥" .. observed) or "?")
                local quantityColor = observed >= component.quantity and "|cff55dd77" or
                    (missing ~= nil and "|cffffa640" or "|cffaaaaaa")
                -- Keep quantities in the native name column; the inventory
                -- button's count overlay would cover the original item art.
                row.Button.Count:Hide()
                row.Name:SetText(("%s%s|r / %d %s"):format(quantityColor, available, component.quantity, name))
                -- Match the 115% source-indicator scale used in the crafting
                -- component panel, while keeping each icon adjacent to its count.
                local bagIcon = CreateAtlasMarkup and CreateAtlasMarkup("bag-main", 16, 16) or "Sac"
                local text = bagIcon .. " " .. (bags ~= nil and tostring(bags) or "?") ..
                    "  |TInterface\\Minimap\\Tracking\\Banker:16:16:0:0|t " .. (bank ~= nil and tostring(bank) or "?")
                if supply and (buy == nil or buy > 0) then
                    text = text .. "  |TInterface\\Cursor\\Buy:16:16:0:0|t " .. (buy ~= nil and tostring(buy) or "?")
                end
                local nameHeight = math.max(14, row.Name.GetStringHeight and row.Name:GetStringHeight() or 14)
                row.Name:SetHeight(nameHeight)
                row.Sources:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -4)
                row.Sources:SetText(text)
                local sourceHeight = math.max(17, row.Sources.GetStringHeight and row.Sources:GetStringHeight() or 14)
                row.Sources:SetHeight(sourceHeight)
                local rowHeight = math.max(50, 4 + nameHeight + 4 + sourceHeight + 5)
                row:SetHeight(rowHeight)
                maxRowHeights[rowNumber] = math.max(maxRowHeights[rowNumber] or 0, rowHeight)
                positions[#positions + 1] = row
                view.componentRows[#view.componentRows + 1] = row
            end
            for _, rowHeight in ipairs(maxRowHeights) do y = y - rowHeight end
        end
    end
    finish()
end

local function rowButton(view, index)
    local row = view.rowPool[index]
    if row then row:Show(); return row end

    row = CreateFrame("Button", nil, view.listContent, "ProfessionsRecipeListRecipeTemplate")
    row:RegisterForClicks("LeftButtonUp")
    row.SkillUps:Hide()
    row.LockedIcon:Hide()
    row.Name = row.Label
    row.Name:SetWordWrap(false)
    row:SetScript("OnClick", function(button, mouseButton)
        if NS.HandleMerchantItemModifiedClick(button, mouseButton, button.record and button.record.itemID) then return end
        if view.selected ~= button.record then view.detailScroll:SetVerticalScroll(0) end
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

-- Native frames supply geometry only. All controls and data belong to the custom tab.
function NS.CreateCustomProfessionPage(professionsFrame)
    local native = professionsFrame.CraftingPage
    local page = CreateFrame("Frame", nil, professionsFrame)
    page:SetAllPoints(native)
    page:SetFrameLevel(native:GetFrameLevel())
    page:Hide()

    local list = CreateFrame("Frame", nil, page, "InsetFrameTemplate")
    list:SetPoint("TOPLEFT", page, "TOPLEFT", 5, -72)
    list:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 5)
    local listBackground = list:CreateTexture(nil, "BACKGROUND")
    listBackground:SetAllPoints(list)
    listBackground:SetAtlas("Professions-background-summarylist")

    local details = CreateFrame("Frame", nil, page, "InsetFrameTemplate")
    details:SetFrameLevel(native.SchematicForm:GetFrameLevel())
    for _, key in ipairs({ "Bg", "Background", "MinimalBackground" }) do
        if details[key] then details[key]:Hide() end
    end
    -- SchematicFormCraftingTemplate uses InsetFrameTemplate plus this exact
    -- native inside-frame atlas. Its full mixin is intentionally not created:
    -- it owns recipe selection, transaction state and secure crafting actions.
    local ornament = details:CreateTexture(nil, "BORDER")
    ornament:SetAllPoints(details)
    ornament:SetAtlas("common-insideframe")

    local function layoutPanes()
        local pageWidth = page:GetWidth() or 0
        if pageWidth <= 0 then return end

        local pageRight = page:GetRight()
        local schematicRight = native.SchematicForm:GetRight()
        local rightInset = pageRight and schematicRight and
            math.max(5, pageRight - schematicRight) or 5
        local nativeListWidth = native.RecipeList:GetWidth() or 274
        -- In Blizzard's compact state the native list is hidden and the
        -- schematic moves to the page's left edge. Keep our two custom panes
        -- side by side by narrowing the list while retaining the native right
        -- tab gutter and never growing the parent window.
        local listWidth = math.min(nativeListWidth,
            math.max(140, (pageWidth - rightInset - 16) * 0.4))
        list:SetWidth(listWidth)
        details:ClearAllPoints()
        details:SetPoint("TOPLEFT", list, "TOPRIGHT", 2, 0)
        details:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -rightInset, 5)
    end

    page:SetScript("OnSizeChanged", layoutPanes)
    page:HookScript("OnShow", layoutPanes)
    native.SchematicForm:HookScript("OnSizeChanged", layoutPanes)
    native.SchematicForm:HookScript("OnShow", layoutPanes)
    native.SchematicForm:HookScript("OnHide", layoutPanes)
    native.RecipeList:HookScript("OnSizeChanged", layoutPanes)
    professionsFrame:HookScript("OnSizeChanged", layoutPanes)
    layoutPanes()
    return page, list, details
end

local function createProfessionScroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    scroll.bar = bar
    bar:Hide()
    scroll:EnableMouseWheel(true)
    ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
    scroll:SetScrollChild(content)
    return scroll, content, bar
end

function View.Create(professionsFrame)
    local native = professionsFrame and professionsFrame.CraftingPage
    if View.frame or not native or not native.RecipeList or not native.SchematicForm then return View.frame end

    local frame, left, right = NS.CreateCustomProfessionPage(professionsFrame)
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
    -- The native profession search reserves width for its filter dropdown.
    -- This page has no filter, so retain Blizzard's 13 px inset and fill that
    -- otherwise unused width.
    search:SetPoint("TOPLEFT", left, "TOPLEFT", 13, -8)
    search:SetPoint("RIGHT", left, "RIGHT", -13, 0)
    search:SetHeight(20)
    search:HookScript("OnTextChanged", function()
        if not View.frame then return end
        View.scroll:SetVerticalScroll(0)
        View:RefreshList()
    end)

    local scroll, content, listBar = createProfessionScroll(left)
    scroll:SetPoint("TOPLEFT", left, "TOPLEFT", 8, -35)
    scroll:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -20, 5)
    listBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 0, 0)
    listBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 0, 0)
    scroll:SetScript("OnSizeChanged", function(self, width)
        content:SetWidth(math.max(1, width))
        if View.frame then View:RefreshList() end
    end)

    local detailScroll, detailContent, detailBar = createProfessionScroll(right)
    detailScroll:SetPoint("TOPLEFT", right, "TOPLEFT", 0, -5)
    detailScroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -20, 5)
    detailBar:SetPoint("TOPLEFT", detailScroll, "TOPRIGHT", 0, -5)
    detailBar:SetPoint("BOTTOMLEFT", detailScroll, "BOTTOMRIGHT", 0, 5)

    local detailHeader = CreateFrame("Frame", nil, detailContent)
    detailHeader:SetPoint("TOPLEFT", detailContent, "TOPLEFT", 28, -33)
    detailHeader:SetPoint("RIGHT", detailContent, "RIGHT", -12, 0)
    detailHeader:SetHeight(47)
    detailHeader:EnableMouse(true)
    local output = CreateFrame("Button", nil, detailHeader, "ProfessionsOutputButtonTemplate")
    output:SetPoint("TOPLEFT", detailHeader, "TOPLEFT", 0, 0)
    output:EnableMouse(false)
    output.CountShadow:Hide()
    local detailIcon = output.Icon
    local detailTitle = createLabel(detailHeader, "GameFontHighlightMed2")
    -- Align the top of wrapped titles with the output art; never center a
    -- multiline title above the pane.
    detailTitle:SetPoint("TOPLEFT", output, "TOPRIGHT", 14, 0)
    detailTitle:SetJustifyV("TOP")
    detailTitle:SetPoint("RIGHT", detailHeader, "RIGHT", -12, 0)
    detailTitle:SetWordWrap(true)
    detailHeader:SetScript("OnEnter", function(button)
        local record = button.record
        if not record then return end
        local lines = {}
        if record.tooltipText then lines[#lines + 1] = { text = record.tooltipText, r = 1, g = 1, b = 1, wrap = true } end
        if button.analysisNotes and button.analysisNotes ~= "" then
            lines[#lines + 1] = { text = "Informations à confirmer", r = 1, g = 0.82, b = 0 }
            lines[#lines + 1] = { text = button.analysisNotes, r = 0.8, g = 0.8, b = 0.8, wrap = true }
        end
        showNativeItemTooltip(button, record.itemID, lines)
    end)
    detailHeader:SetScript("OnLeave", function(button) hideNativeItemTooltip(button) end)
    detailHeader:SetScript("OnMouseUp", function(button, mouseButton)
        local record = button.record
        if record then NS.HandleMerchantItemModifiedClick(button, mouseButton, record.itemID) end
    end)
    local detailBody = createLabel(detailContent, "GameFontHighlightSmall")
    detailBody:SetPoint("TOPLEFT", detailHeader, "BOTTOMLEFT", 0, -12)
    detailBody:SetPoint("RIGHT", detailContent, "RIGHT", -12, 0)
    detailBody:SetWordWrap(true)
    detailScroll:SetScript("OnSizeChanged", function(self, width)
        -- Recompute both axes after UI scale / window-size changes. Content is
        -- clipped by this native-sized viewport, never by the screen edge.
        detailContent:SetWidth(math.max(1, width))
        if View.frame then View:RefreshDetails() end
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
    View.itemTooltipRowPool = {}
    View.detailLabelPool = {}
    View.detailLabels = {}
    View.headers = {}
    View.collapsed = { crates = false, orders = false }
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
    for _, row in ipairs(self.rowPool or {}) do hideNativeItemTooltip(row) end
    for _, row in ipairs(self.componentRowPool or {}) do hideNativeItemTooltip(row) end
    for _, row in ipairs(self.itemTooltipRowPool or {}) do hideNativeItemTooltip(row) end
    hideNativeItemTooltip(self.detailHeader)
    if self.frame then self.frame:Hide() end
    if self.tabButton then self.tabButton:SetChecked(false) end
end

function View:IsShown()
    return self.frame and self.frame:IsShown() or false
end

function View:SetEntries(entries, bagCounts, bankCounts, bankStatus)
    local listOffset = self.scroll and self.scroll.GetVerticalScroll and self.scroll:GetVerticalScroll() or 0
    local detailOffset = self.detailScroll and self.detailScroll.GetVerticalScroll and self.detailScroll:GetVerticalScroll() or 0
    local selectedItemID = self.selectedItemID or (self.selected and self.selected.itemID)
    self.entries = entries or {}
    self.bagCounts = bagCounts
    self.bankCounts = bankCounts
    self.bankStatus = bankStatus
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

    local y = -5
    local query = self.search and string.lower(self.search:GetText() or "") or ""
    local categories = {
        { key = "crates", label = "Caisses détournées" },
        { key = "orders", label = "Commissions d’artisanat" },
    }
    for _, category in ipairs(categories) do
        local matchingEntries = {}
        for _, entry in ipairs(self.entries or {}) do
            local record = entry.record
            local name = entry.name or (record and NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record)) or (record and record.name) or ""
            if displayCategory(entry) == category.key and string.find(string.lower(name), query, 1, true) then
                matchingEntries[#matchingEntries + 1] = entry
            end
        end
        local header = self.headers[category.key]
        if #matchingEntries == 0 then
            if header then header:Hide() end
        else
            if not header then
                header = CreateFrame("Button", nil, self.listContent, "ProfessionsRecipeListCategoryTemplate")
                self.headers[category.key] = trackBlock(self, header)
                -- The native category also reserves a skill-rank bar. These
                -- merchant groups have no profession rank, so retain its native
                -- frame and interaction styling but keep that unrelated bar hidden.
                if header.RankBar then header.RankBar:Hide() end
                header:SetScript("OnClick", function()
                    self.collapsed[category.key] = not self.collapsed[category.key]
                    self:RefreshList()
                end)
            else
                trackBlock(self, header)
            end
            header:Show()
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 0, y)
            header:SetPoint("RIGHT", self.listContent, "RIGHT", 0, 0)
            header.ButtonText:SetText(category.label)
            if header.ButtonText.SetWordWrap then header.ButtonText:SetWordWrap(true) end
            if header.ButtonText.SetWidth then header.ButtonText:SetWidth(math.max(1, self.listContent:GetWidth() - 34)) end
            local titleHeight = header.ButtonText.GetStringHeight and header.ButtonText:GetStringHeight() or 18
            local headerHeight = math.max(25, titleHeight + 8)
            header:SetHeight(headerHeight)
            if header.SetTitleColor and NORMAL_FONT_COLOR then
                header:SetTitleColor(false, NORMAL_FONT_COLOR)
            end
            header.CollapseButton:UpdateCollapsedState(self.collapsed[category.key])
            y = y - headerHeight - 1

            if not self.collapsed[category.key] then
                for _, entry in ipairs(matchingEntries) do
                    local record = entry.record
                    local name = entry.name or (record and NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record)) or (record and record.name) or ""
                    local row = rowButton(self, #self.rows + 1)
                    self.rows[#self.rows + 1] = row
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 10, y)
                    row:SetPoint("RIGHT", self.listContent, "RIGHT", -5, 0)
                    row.record = record
                    row.entry = entry
                    row.listOffset = -y
                    if self.selected == record then self.selectedEntry = entry end
                    local shortName = listDisplayName(name ~= "" and name or ("Objet " .. tostring(record.itemID)), record.category)
                    local count = NS.GetMerchantReputationReadyCount and
                        NS.GetMerchantReputationReadyCount(record, entry) or nil
                    local suffix = type(count) == "number" and count > 0 and (" [%d]"):format(count) or ""
                    row.fullName = name ~= "" and name or shortName
                    row.Count:SetText(suffix)
                    row.Count:SetShown(suffix ~= "")
                    row.Name:SetText(shortName)
                    row.SelectedOverlay:SetShown(self.selected == record)
                    y = y - 21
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

    self.listContent:SetHeight(math.max(1, -y + 4))
    refreshScroll(self.scroll, self.listContent)
end

function View:RefreshDetails()
    if not self.detailTitle then return end
    for _, row in ipairs(self.componentRowPool or {}) do hideNativeItemTooltip(row); row:Hide() end
    for _, row in ipairs(self.itemTooltipRowPool or {}) do hideNativeItemTooltip(row); row:Hide() end
    hideNativeItemTooltip(self.detailHeader)
    wipe(self.componentRows or {})
    for _, label in ipairs(self.detailLabelPool) do
        label:Hide()
        if label.Divider then label.Divider:Hide() end
    end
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
        self.detailContent:SetHeight(157)
        refreshScroll(self.detailScroll, self.detailContent, 0)
        return
    end

    local title = displayName(record.itemID, record)
    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(record.itemID, record) or record.icon
    icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark"
    self.detailIcon:SetTexture(icon)
    self.detailTitle:SetText(title)
    self.detailTitle:SetHeight(0)
    local titleHeight = self.detailTitle.GetStringHeight and self.detailTitle:GetStringHeight() or 18
    self.detailHeader:SetHeight(math.max(47, titleHeight + 4))
    self.detailTitle:SetHeight(math.max(18, titleHeight))
    self.detailHeader.record = record

    if record.sealedEnvelope then
        self.detailBody:SetText("Ouvrez cette enveloppe dans vos sacs pour découvrir la commission.")
        self.detailBody:SetHeight(32)
        self.detailContent:SetHeight(112 + self.detailHeader:GetHeight())
        self.openEnvelopeItemID = record.itemID
        return
    end

    local isOrder = record.category == "orders"
    local requested = isOrder and NS.ResolveMerchantRequestedRecipe and NS.ResolveMerchantRequestedRecipe(record)
    local professionMessage = unpracticedProfessionMessage(requested)
    local lines, analysisNotes = {}, {}
    local deliveryLines, rewardLines = {}, {}
    local selectedEntry = self.selectedEntry
    local readyDelivery = selectedEntry and selectedEntry.delivery
    local readyToDeliver = isOrder and readyDelivery and readyDelivery.state == "immediate" and
        type(readyDelivery.immediateCount) == "number" and readyDelivery.immediateCount > 0

    for _, entry in ipairs(self.entries or {}) do
        if entry.record == record then
            lines[#lines + 1] = "Possédé : " .. tostring(entry.ownedKnown or "?") .. (entry.ownedUncertain and " minimum" or "")
            local delivery = entry.delivery or { state = "unknown" }
            if readyToDeliver then
                local group = type(record.requirements) == "table" and record.requirements[1]
                local alternatives = group and group.alternatives
                local bundle = type(alternatives) == "table" and #alternatives == 1 and alternatives[1]
                local component = type(bundle) == "table" and #bundle == 1 and bundle[1]
                if component then
                    lines[#lines + 1] = "Objet à livrer : " .. displayName(component.itemID) .. " × " .. tostring(component.quantity)
                end
                lines[#lines + 1] = "À livrer : " .. tostring(delivery.immediateCount or 0)
                if entry.deliveryFromBank then lines[#lines + 1] = "À récupérer en banque" end
            elseif isOrder and type(entry.materialReadyCount) == "number" and entry.materialReadyCount > 0 and
                type(entry.materialDemand) == "table" then
                lines[#lines + 1] = "Objet demandé : " .. displayName(entry.materialDemand.itemID) ..
                    " × " .. tostring(entry.materialDemand.quantity)
                lines[#lines + 1] = "Objets disponibles : " .. tostring(entry.materialReadyCount)
                if entry.materialReadyFromBank then lines[#lines + 1] = "À récupérer en banque" end
            elseif record.deliveryMode ~= "sealed_crate" and not professionMessage then
                local count = entry.preparationCount
                local observed = count == nil and unknownPreparationLabel(entry) or tostring(count)
                if count and count > 0 and (entry.bankUnknown or entry.bagsUnknown or isOrder and count < entry.ownedKnown) then
                    observed = "au moins " .. observed
                end
                if count == nil and entry.preparationReason == "recipe_unlearned" then
                    lines[#lines + 1] = "Vous n'avez pas appris cette recette."
                else
                    lines[#lines + 1] = "Préparations possibles : " .. observed
                end
                if count == nil then
                    if entry.preparationReason == "recipe_knowledge" then
                        analysisNotes[#analysisNotes + 1] = "La connaissance de la recette n’est pas établie par le client."
                    elseif entry.preparationReason == "recipe_data_unavailable" then
                        analysisNotes[#analysisNotes + 1] = "Les données de recette ne sont pas disponibles."
                    elseif entry.preparationReason == "components" then
                        analysisNotes[#analysisNotes + 1] = "La fabrication intermédiaire n’est pas entièrement établie."
                    end
                end
            end
            if not professionMessage and delivery.materialPotentialCount ~= nil and delivery.deliveryRestrictionsUnknown then
                analysisNotes[#analysisNotes + 1] = "Les composants disponibles ne confirment pas l’éligibilité à la livraison."
            end
            if entry.bankUnknown then
                analysisNotes[#analysisNotes + 1] = "Le contenu de la banque n’est pas connu."
            end
            if entry.bagsUnknown then
                analysisNotes[#analysisNotes + 1] = "Le contenu des sacs n’est pas actualisé."
            end
            if record.deliveryMode == "sealed_crate" then
                -- A verified sealed crate is already filled. Its fill requirements
                -- are intentionally not rendered as preparation or eligibility data.
                if selectedEntry and type(selectedEntry.bankCount) == "number" and selectedEntry.bankCount > 0 and
                    (selectedEntry.bagCount or 0) < (selectedEntry.ownedKnown or 0) then
                    lines[#lines + 1] = "À récupérer en banque : " .. tostring(math.min(selectedEntry.bankCount,
                        (selectedEntry.ownedKnown or 0) - (selectedEntry.bagCount or 0)))
                end
            elseif (delivery.state ~= "unknown" or not isOrder) and (not professionMessage or delivery.state == "immediate") then
                deliveryLines[#deliveryLines + 1] = (COLOR[delivery.state] or COLOR.unknown) ..
                    (STATE_LABEL[delivery.state] or STATE_LABEL.unknown) .. "|r"
            elseif not isOrder and record.deliveryRestrictionsVerified ~= true then
                deliveryLines[#deliveryLines + 1] = "Conditions de livraison non confirmées par les données disponibles."
            end
            if isOrder and delivery.state == "unknown" then
                deliveryLines[#deliveryLines + 1] = "Éligibilité effective à la livraison : non confirmée."
            end
            if delivery.immediateCount ~= nil then
                deliveryLines[#deliveryLines + 1] = "Livraisons immédiates : " .. tostring(delivery.immediateCount)
            elseif not professionMessage and delivery.potentialCount ~= nil and delivery.materialPotentialCount == nil and record.deliveryMode ~= "sealed_crate" then
                deliveryLines[#deliveryLines + 1] = "Livraisons préparables : " ..
                    (delivery.potentialIsLowerBound and "≥" or "") .. tostring(delivery.potentialCount)
            end
            break
        end
    end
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
    local resourcePlan = selectedEntry and selectedEntry.delivery and selectedEntry.delivery.resourcePlan
    local itemSections = {}
    if resourcePlan and record.deliveryMode ~= "sealed_crate" and not readyToDeliver and not professionMessage then
        local purchases, crafts = {}, {}
        local purchaseCost, costKnown = 0, true
        for itemID, quantity in pairs(resourcePlan.bought or {}) do
            purchases[#purchases + 1] = { itemID = itemID, quantity = quantity }
            local supply = NS.GetVendorSupply and NS.GetVendorSupply(itemID)
            if not supply or type(supply.priceCopper) ~= "number" or supply.priceCopper < 0 or
                supply.priceCopper ~= math.floor(supply.priceCopper) then
                costKnown = false
            else
                purchaseCost = purchaseCost + quantity * supply.priceCopper
            end
        end
        for itemID, quantity in pairs(resourcePlan.crafts or {}) do
            crafts[#crafts + 1] = { itemID = itemID, quantity = quantity }
        end
        table.sort(purchases, function(a, b) return a.itemID < b.itemID end)
        table.sort(crafts, function(a, b) return a.itemID < b.itemID end)
        if #crafts > 0 then itemSections[#itemSections + 1] = { title = "Fabrications intermédiaires estimées", lines = {}, items = crafts } end
        if #purchases > 0 then itemSections[#itemSections + 1] = { title = "Fournitures à acheter", lines = {}, items = purchases } end
        if #purchases > 0 and costKnown then
            lines[#lines + 1] = "Coût indicatif vérifié : " .. (moneyText(purchaseCost) or "inconnu")
        end
    end
    if record.requiredLevel then deliveryLines[#deliveryLines + 1] = "Niveau requis : " .. tostring(record.requiredLevel) end
    local translatedTooltip = record.tooltipText and TOOLTIP_TRANSLATIONS[record.tooltipText]
    if translatedTooltip then deliveryLines[#deliveryLines + 1] = translatedTooltip end
    if record.faction then deliveryLines[#deliveryLines + 1] = "Faction : " .. tostring(record.faction) end
    if record.reputation then rewardLines[#rewardLines + 1] = "Réputation : " .. tostring(record.reputation) end
    local individualRewards, individualRewardItems = formatRewards(record.individualRewards)
    if individualRewards then rewardLines[#rewardLines + 1] = "Récompense individuelle : " .. individualRewards end
    for _, item in ipairs(individualRewardItems or {}) do
        item.prefix = "Récompense individuelle"
    end
    local multiDeliveryRewards, multiDeliveryRewardItems = formatRewards(record.multiDeliveryRewards)
    if multiDeliveryRewards then rewardLines[#rewardLines + 1] = "Récompenses de quête multi-livraison : " .. multiDeliveryRewards end
    for _, item in ipairs(multiDeliveryRewardItems or {}) do
        item.prefix = "Récompense de quête multi-livraison"
    end
    if record.deliveryNPC then deliveryLines[#deliveryLines + 1] = "Destinataire indiqué : " .. tostring(record.deliveryNPC) end
    if record.deliveryLocation then deliveryLines[#deliveryLines + 1] = "Lieu : " .. tostring(record.deliveryLocation) end
    if isOrder then
        if record.itemMustBeInBags then deliveryLines[#deliveryLines + 1] = "La commission doit être dans les sacs." end
        if record.accessNote then deliveryLines[#deliveryLines + 1] = record.accessNote end
    end
    local sections = itemSections
    if #deliveryLines > 0 then sections[#sections + 1] = { title = "Livraison", lines = deliveryLines } end
    if #rewardLines > 0 or #(individualRewardItems or {}) > 0 or #(multiDeliveryRewardItems or {}) > 0 then
        local rewards = { title = "Récompenses et réputation", lines = rewardLines, items = {} }
        for _, item in ipairs(individualRewardItems or {}) do rewards.items[#rewards.items + 1] = item end
        for _, item in ipairs(multiDeliveryRewardItems or {}) do rewards.items[#rewards.items + 1] = item end
        sections[#sections + 1] = rewards
    end
    self.detailHeader.analysisNotes = table.concat(analysisNotes, "\n")
    self.detailBody:SetText(table.concat(lines, "\n"))
    local bodyHeight = self.detailBody.GetStringHeight and self.detailBody:GetStringHeight() or (#lines * 14)
    self.detailBody:SetHeight(math.max(18, bodyHeight))
    renderRequirementRows(self, record, -45 - self.detailHeader:GetHeight() - self.detailBody:GetHeight(), sections,
        readyToDeliver and not professionMessage, requested, professionMessage)
end

function View:NavigateToItem(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return false end
    local entry
    for _, candidate in ipairs(self.entries or {}) do
        if candidate.record and candidate.record.itemID == itemID and
            (candidate.record.category == "orders" or candidate.record.category == "crates") then
            entry = candidate
            break
        end
    end
    if not entry then return false end
            self.collapsed[displayCategory(entry) or entry.record.category] = false
    if self.search and self.search.SetText and self.search:GetText() ~= "" then self.search:SetText("") end
    if self.selectedItemID ~= itemID then self.detailScroll:SetVerticalScroll(0) end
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
