local _, NS = ...

local BANK_TEXTURE = "Interface\\Minimap\\Tracking\\Banker"
local BAG_ATLAS = "bag-main"
local VENDOR_TEXTURE = "Interface\\Cursor\\Buy"
local ICON_SCALE = 1.15
local ICON_SIZE = 14 * ICON_SCALE
local ICON_GAP = 6 * ICON_SCALE
local ICON_TEXT_GAP = 2 * ICON_SCALE
local BASE_SLOT_WIDTH = 180
local NAME_LEFT = 46
local NAME_RIGHT_GAP = 8
local NAME_TOP_PADDING = 7
local NAME_INDICATOR_GAP = 7
local SLOT_BOTTOM_PADDING = 6
local BASE_SLOT_HEIGHT = 50
local hooked = false
local nameHooked = false
local trackedSlots = setmetatable({}, { __mode = "k" })
local nativeNameLayouts = setmetatable({}, { __mode = "k" })
local nativeSlotLayouts = setmetatable({}, { __mode = "k" })
local installNameOnlyHook
local localizedItemNames = {}
local pendingItemNameLoads = {}

local function makeMarkup(texture, width, height)
    if texture == BAG_ATLAS and CreateAtlasMarkup then return CreateAtlasMarkup(texture, width, height) end
    return ("|T%s:%d:%d:0:0|t"):format(texture, height, width)
end

local function cleanLocalizedName(name)
    if type(name) ~= "string" then return nil end
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        :gsub("|H[^|]*|h(.-)|h", "%1")
    name = name:match("^%s*(.-)%s*$")
    -- Professions reagent labels may prefix the localized name with the
    -- selected/required quantity (for example "0 / 4 Light Leather"). Strip
    -- only that anchored numeric fraction; keep numbers that are part of names.
    name = name:gsub("^%d+%s*/%s*%d+%s+", "", 1)
    name = name:match("^%s*(.-)%s*$")
    if name == "" or name:match("^objet #%d+$") then return nil end
    return name
end

local function queryItemName(itemID)
    if C_Item then
        if type(C_Item.GetItemNameByID) == "function" then
            local ok, name = pcall(C_Item.GetItemNameByID, itemID)
            name = ok and cleanLocalizedName(name) or nil
            if name then return name end
        end
        if type(C_Item.GetItemInfo) == "function" then
            local ok, info = pcall(C_Item.GetItemInfo, itemID)
            if ok then
                if type(info) == "table" then
                    local name = cleanLocalizedName(info.itemName or info.name)
                    if name then return name end
                elseif type(info) == "string" then
                    local name = cleanLocalizedName(info)
                    if name then return name end
                end
            end
        end
    end
    if GetItemInfo then
        local ok, name = pcall(GetItemInfo, itemID)
        name = ok and cleanLocalizedName(name) or nil
        if name then return name end
    end
    return nil
end

local function requestItemName(itemID)
    if pendingItemNameLoads[itemID] then return end
    local request
    if C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        request = C_Item.RequestLoadItemDataByID
    elseif C_Item and type(C_Item.RequestLoadItemData) == "function" then
        request = C_Item.RequestLoadItemData
    end
    if request then
        local ok = pcall(request, itemID)
        if ok then pendingItemNameLoads[itemID] = true end
    end
end

function NS.GetLocalizedComponentName(itemID, nativeName)
    if type(itemID) ~= "number" or itemID <= 0 then return nil end
    local native = cleanLocalizedName(nativeName)
    if native then
        localizedItemNames[itemID] = native
        return native
    end
    if localizedItemNames[itemID] then return localizedItemNames[itemID] end
    local name = queryItemName(itemID)
    if name then
        localizedItemNames[itemID] = name
        return name
    end
    requestItemName(itemID)
    return nil
end

local function nativeComponentName(slot, itemID)
    if not slot or not slot.Name or type(slot.Name.GetText) ~= "function" then return nil end
    local current = slot.GetReagent and slot:GetReagent()
    if current and current.itemID ~= itemID then return nil end
    if not current then
        local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
        local first = schematic and schematic.reagents and schematic.reagents[1]
        if not first or first.itemID ~= itemID then return nil end
    end
    return cleanLocalizedName(slot.Name:GetText())
end

local function resolveIndicatorName(entry, slot)
    entry.localizedName = NS.GetLocalizedComponentName(entry.itemID, nativeComponentName(slot, entry.itemID))
    return entry.localizedName
end

local function formatReferencePrice(copper)
    if type(copper) ~= "number" or copper < 0 or copper ~= math.floor(copper) then return nil end
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local remaining = copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = gold .. " |TInterface\\MoneyFrame\\UI-GoldIcon:12:12:0:0|t" end
    if silver > 0 then parts[#parts + 1] = silver .. " |TInterface\\MoneyFrame\\UI-SilverIcon:12:12:0:0|t" end
    if remaining > 0 or #parts == 0 then
        parts[#parts + 1] = remaining .. " |TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t"
    end
    return table.concat(parts, " ")
end

local function supplierCategory(supply, professionID)
    local text = NS.GetVendorSupplierText and NS.GetVendorSupplierText(supply, professionID)
    if type(text) ~= "string" or text == "" then return nil end
    text = text:gsub("un fournisseur de ", "Fournisseur de ")
        :gsub("un marchand généraliste", "Marchand généraliste")
    return text
end

local function currentProfessionID()
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetBaseProfessionInfo) ~= "function" then return nil end
    local ok, info = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
    return ok and type(info) == "table" and info.profession or nil
end

local function showIndicatorTooltip(indicator)
    local data = indicator.__BarbaCraftData
    if not data or not GameTooltip then return end
    local name = data.localizedName or NS.GetLocalizedComponentName(data.itemID) or "Nom localisé en cours de chargement…"
    GameTooltip.__BarbaCraftNameIndicator = indicator
    GameTooltip:SetOwner(indicator, "ANCHOR_RIGHT")
    if data.source == "bag" then
        GameTooltip:SetText("Sac", 1, 0.82, 0)
        GameTooltip:AddLine(("%s : %d dans vos sacs."):format(name, data.count), 1, 1, 1, true)
    elseif data.source == "bank" then
        GameTooltip:SetText("Banque", 1, 0.82, 0)
        GameTooltip:AddLine(("%s : %d en banque."):format(name, data.count), 1, 1, 1, true)
        local bankStatus = NS.GetBankSnapshotStatus and NS.GetBankSnapshotStatus()
        if bankStatus and bankStatus.state == "remembered" then
            GameTooltip:AddLine("Selon le relevé mémorisé du " ..
                (NS.FormatBankSnapshotTime and NS.FormatBankSnapshotTime(bankStatus.verifiedAt) or "date inconnue") .. ".", 0.8, 0.8, 0.8, true)
        end
    elseif data.source == "vendor" then
        GameTooltip:SetText("Fournisseur", 1, 0.82, 0)
        GameTooltip:AddLine(("%s : %d à acheter%s."):format(name, data.count, data.oneCraft and " pour une fabrication" or ""), 1, 1, 1, true)
        local supply = NS.GetVendorSupply and NS.GetVendorSupply(data.itemID)
        if supply then
            local unitPrice = formatReferencePrice(supply.priceCopper)
            if unitPrice then
                local qualifier = supply.priceVaries and " (prix de référence, variable selon le marchand)" or " (prix de référence)"
                GameTooltip:AddLine("Prix unitaire : " .. unitPrice .. qualifier, 1, 1, 1, true)
                local totalPrice = supply.priceCopper * data.count
                if totalPrice < math.huge and totalPrice == math.floor(totalPrice) then
                    local totalMarkup = formatReferencePrice(totalPrice)
                    if totalMarkup then GameTooltip:AddLine("Coût total : " .. totalMarkup, 1, 1, 1, true) end
                end
            end
            local category = supplierCategory(supply, currentProfessionID())
            if category then GameTooltip:AddLine(category .. ".", 0.8, 0.8, 0.8, true) end
        end
    end
    GameTooltip:Show()
end

local function ensureIndicator(slot, form, key, texturePath, atlas)
    slot.__BarbaCraftIndicators = slot.__BarbaCraftIndicators or {}
    local indicator = slot.__BarbaCraftIndicators[key]
    if indicator then
        trackedSlots[slot] = form
        return indicator
    end

    indicator = CreateFrame("Frame", nil, form)
    indicator:SetHeight(ICON_SIZE)
    indicator:EnableMouse(true)
    local icon = indicator:CreateTexture(nil, "OVERLAY")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", indicator, "LEFT", 0, 0)
    if atlas then icon:SetAtlas(atlas) else icon:SetTexture(texturePath) end
    indicator.Icon = icon

    local count = indicator:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    count:SetJustifyH("LEFT")
    count:SetJustifyV("MIDDLE")
    count:SetTextColor(1, 0.82, 0)
    count:SetScale(ICON_SCALE)
    count:SetPoint("LEFT", icon, "RIGHT", ICON_TEXT_GAP, 0)
    indicator.Count = count
    indicator:SetScript("OnEnter", showIndicatorTooltip)
    indicator:SetScript("OnLeave", function()
        if GameTooltip and GameTooltip.__BarbaCraftNameIndicator == indicator then
            GameTooltip.__BarbaCraftNameIndicator = nil
        end
        if GameTooltip then GameTooltip:Hide() end
    end)
    indicator:Hide()
    slot.__BarbaCraftIndicators[key] = indicator
    trackedSlots[slot] = form
    return indicator
end

local function hideIndicators(slot)
    for _, indicator in pairs(slot.__BarbaCraftIndicators or {}) do indicator:Hide() end
    for _, legacyKey in ipairs({ "__BarbaCraftBagInfo", "__BarbaCraftBankInfo", "__BarbaCraftVendorInfo" }) do
        if slot[legacyKey] then slot[legacyKey]:SetText("") end
    end
    if slot.__BarbaCraftBankIcon then slot.__BarbaCraftBankIcon:Hide() end
end

local function getFrameEdge(frame, edge)
    if not frame then return nil end
    local getter = frame[edge]
    if type(getter) == "function" then
        local ok, value = pcall(getter, frame)
        if ok and type(value) == "number" then return value end
    end
    if edge == "GetRight" and type(frame.GetLeft) == "function" and type(frame.GetWidth) == "function" then
        local okLeft, left = pcall(frame.GetLeft, frame)
        local okWidth, width = pcall(frame.GetWidth, frame)
        if okLeft and okWidth and type(left) == "number" and type(width) == "number" then return left + width end
    elseif edge == "GetBottom" and type(frame.GetTop) == "function" and type(frame.GetHeight) == "function" then
        local okTop, top = pcall(frame.GetTop, frame)
        local okHeight, height = pcall(frame.GetHeight, frame)
        if okTop and okHeight and type(top) == "number" and type(height) == "number" then return top - height end
    end
    return nil
end

local function captureNativeNameLayout(slot)
    local name = slot and slot.Name
    if not name or nativeNameLayouts[slot] then return end

    local layout = {
        width = name.GetWidth and name:GetWidth(),
        height = name.GetHeight and name:GetHeight(),
        points = {},
    }
    local pointCount = name.GetNumPoints and name:GetNumPoints() or 0
    for index = 1, pointCount do
        layout.points[#layout.points + 1] = { name:GetPoint(index) }
    end
    nativeNameLayouts[slot] = layout
end

local function restoreNativeNameLayout(slot)
    local name = slot and slot.Name
    local layout = name and nativeNameLayouts[slot]
    if not layout then return end

    if name.ClearAllPoints then name:ClearAllPoints() end
    if name.SetPoint then
        for _, point in ipairs(layout.points) do
            name:SetPoint(unpack(point))
        end
    end
    if type(layout.width) == "number" and name.SetWidth then name:SetWidth(layout.width) end
    if type(layout.height) == "number" and name.SetHeight then name:SetHeight(layout.height) end
end

local function captureNativeSlotLayout(slot)
    if not slot or nativeSlotLayouts[slot] then return end
    local layout = {
        width = slot.GetWidth and slot:GetWidth() or BASE_SLOT_WIDTH,
        height = slot.GetHeight and slot:GetHeight() or BASE_SLOT_HEIGHT,
        buttonPoints = {},
    }
    local button = slot.Button
    local pointCount = button and button.GetNumPoints and button:GetNumPoints() or 0
    for index = 1, pointCount do
        layout.buttonPoints[#layout.buttonPoints + 1] = { button:GetPoint(index) }
    end
    nativeSlotLayouts[slot] = layout
end

local function restoreNativeSlotLayout(slot)
    local layout = slot and nativeSlotLayouts[slot]
    if not layout then return end
    if slot.SetWidth then slot:SetWidth(layout.width) end
    if slot.SetHeight then slot:SetHeight(layout.height) end

    local button = slot.Button
    if button and button.ClearAllPoints then
        button:ClearAllPoints()
        for _, point in ipairs(layout.buttonPoints) do
            button:SetPoint(unpack(point))
        end
    end
end

local function getNativeLayoutSlots(form, slots)
    local layoutSlots = {}
    local salvage = form.salvageSlot
    if salvage and salvage.IsShown and salvage:IsShown() then
        layoutSlots[#layoutSlots + 1] = salvage
    end
    for _, slot in ipairs(slots or {}) do
        layoutSlots[#layoutSlots + 1] = slot
    end
    return layoutSlots
end

local function relayoutNativeReagentSlots(form, slots)
    local layoutSlots = getNativeLayoutSlots(form, slots)
    if Professions and type(Professions.LayoutReagentSlots) == "function" and
        GridLayoutMixin and GridLayoutMixin.Direction and
        GridLayoutMixin.Direction.TopLeftToBottomRightVertical then
        -- Forever's schematic uses this helper for its 180x50 reagent slots;
        -- rerun it after resizing so its native spacing follows taller rows.
        local spacingX = form.forCraftingOrders and 35 or 5
        local stride = form.isRecraft and 3 or 4
        local ok = pcall(Professions.LayoutReagentSlots, layoutSlots, form.Reagents, spacingX, -5,
            stride, GridLayoutMixin.Direction.TopLeftToBottomRightVertical)
        if ok then return true end
    end
    if form.Reagents and form.Reagents.Layout then form.Reagents:Layout() end
    return false
end

local function getComponentDisplayWidth(slot, form, slots)
    local left = getFrameEdge(slot, "GetLeft")
    local right = getFrameEdge(form, "GetRight") or getFrameEdge(form.Reagents, "GetRight")
    local top = getFrameEdge(slot, "GetTop")
    local bottom = getFrameEdge(slot, "GetBottom")

    if type(left) == "number" and type(right) == "number" then
        -- In two-column reagent layouts, stop at the nearest slot to the right
        -- that occupies the same vertical band instead of reserving only the
        -- current slot frame width or spilling into the neighboring column.
        for _, other in ipairs(slots or {}) do
            if other ~= slot then
                local otherLeft = getFrameEdge(other, "GetLeft")
                local otherTop = getFrameEdge(other, "GetTop")
                local otherBottom = getFrameEdge(other, "GetBottom")
                if type(otherLeft) == "number" and otherLeft > left and
                    type(top) == "number" and type(bottom) == "number" and
                    type(otherTop) == "number" and type(otherBottom) == "number" and
                    top > otherBottom and otherTop > bottom then
                    right = math.min(right, otherLeft)
                end
            end
        end
        return math.max(1, right - left - NAME_LEFT - NAME_RIGHT_GAP)
    end

    -- Before the first native layout, use the actual slot bounds rather than
    -- expanding into a neighboring component column.
    local slotWidth = slot.GetWidth and slot:GetWidth()
    if type(slotWidth) == "number" and slotWidth > 0 then
        return math.max(1, slotWidth - NAME_LEFT - NAME_RIGHT_GAP)
    end
    return 108
end

local function setComponentNameLayout(slot, width)
    local name = slot and slot.Name
    if not name then return 36 end

    captureNativeNameLayout(slot)
    if name.SetWidth then name:SetWidth(width) end
    if name.SetWordWrap then name:SetWordWrap(true) end
    local textHeight = name.GetStringHeight and name:GetStringHeight()
    if type(textHeight) ~= "number" or textHeight <= 0 then
        textHeight = name.GetHeight and name:GetHeight() or 36
    end
    textHeight = math.max(1, math.ceil(textHeight))

    if name.ClearAllPoints then name:ClearAllPoints() end
    if name.SetPoint then name:SetPoint("TOPLEFT", slot, "TOPLEFT", NAME_LEFT, -NAME_TOP_PADDING) end
    if name.SetHeight then name:SetHeight(textHeight) end
    return textHeight
end

local function anchorComponentImageTopLeft(slot)
    local button = slot and slot.Button
    if not button or not button.ClearAllPoints or not button.SetPoint then return end
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, 0)
end

local function getNativeSlotRows(slots)
    local rows = {}
    for _, slot in ipairs(slots or {}) do
        local left = getFrameEdge(slot, "GetLeft")
        local top = getFrameEdge(slot, "GetTop")
        if type(left) ~= "number" or type(top) ~= "number" then return nil end

        local row
        for _, candidate in ipairs(rows) do
            if math.abs(candidate.nativeTop - top) < 1 then
                row = candidate
                break
            end
        end
        if not row then
            row = { nativeTop = top, items = {} }
            rows[#rows + 1] = row
        end
        row.items[#row.items + 1] = { slot = slot, nativeLeft = left }
    end

    table.sort(rows, function(left, right) return left.nativeTop > right.nativeTop end)
    for _, row in ipairs(rows) do
        table.sort(row.items, function(left, right) return left.nativeLeft < right.nativeLeft end)
    end
    return rows
end

local function layoutVariableHeightRows(form, rows)
    local container = form and form.Reagents
    local containerLeft = getFrameEdge(container, "GetLeft")
    local containerTop = getFrameEdge(container, "GetTop")
    if type(containerLeft) ~= "number" or type(containerTop) ~= "number" or not rows or #rows == 0 then
        return false
    end

    local rowTop = rows[1].nativeTop
    for _, row in ipairs(rows) do
        local rowHeight = BASE_SLOT_HEIGHT
        for _, item in ipairs(row.items) do
            local slotHeight = item.slot.GetHeight and item.slot:GetHeight() or BASE_SLOT_HEIGHT
            rowHeight = math.max(rowHeight, slotHeight or BASE_SLOT_HEIGHT)
        end

        for _, item in ipairs(row.items) do
            local slot = item.slot
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", container, "TOPLEFT", item.nativeLeft - containerLeft, rowTop - containerTop)
        end
        rowTop = rowTop - rowHeight - 5
    end

    if container.Layout then pcall(container.Layout, container) end
    return true
end

local function displayIndicator(slot, form, entry, layout)
    local texture, atlas, key
    if entry.source == "bag" then
        key, atlas = "bag", BAG_ATLAS
    elseif entry.source == "bank" then
        key, texture = "bank", BANK_TEXTURE
    else
        key, texture = "vendor:" .. tostring(entry.itemID), VENDOR_TEXTURE
    end
    local indicator = ensureIndicator(slot, form, key, texture, atlas)
    indicator.__BarbaCraftData = entry
    resolveIndicatorName(entry, slot)
    indicator.Count:SetText(tostring(entry.count))
    local textWidth = math.max(7, math.ceil((indicator.Count:GetStringWidth() or 7) * ICON_SCALE))
    local width = ICON_SIZE + ICON_TEXT_GAP + textWidth
    if layout.offset > 0 and layout.offset + width > layout.availableWidth then
        layout.line = layout.line + 1
        layout.offset = 0
    end
    indicator:SetSize(width, ICON_SIZE)
    indicator:ClearAllPoints()
    indicator:SetPoint("TOPLEFT", slot, "TOPLEFT", NAME_LEFT + layout.offset,
        -(NAME_TOP_PADDING + layout.nameHeight + NAME_INDICATOR_GAP + layout.line * (ICON_SIZE + ICON_GAP)))
    indicator:Show()
    layout.offset = layout.offset + width + ICON_GAP
    return layout.line
end

local function getSlotItemIDs(slot, planSlot)
    local ids, seen = {}, {}
    local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
    for _, reagent in ipairs(schematic and type(schematic.reagents) == "table" and schematic.reagents or {}) do
        if type(reagent.itemID) == "number" and not seen[reagent.itemID] then
            ids[#ids + 1] = reagent.itemID
            seen[reagent.itemID] = true
        end
    end
    if #ids == 0 and planSlot and type(planSlot.itemIDs) == "table" then
        for _, itemID in ipairs(planSlot.itemIDs) do
            if type(itemID) == "number" and not seen[itemID] then
                ids[#ids + 1] = itemID
                seen[itemID] = true
            end
        end
    end
    return ids, schematic
end

local function cacheLocalizedName(slot)
    if not slot.Name then return end
    local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
    local reagent = slot.GetReagent and slot:GetReagent()
    reagent = reagent or (schematic and schematic.reagents and schematic.reagents[1])
    local itemID = reagent and reagent.itemID
    if itemID then
        -- Resolve from a cleaned copy for BarbaCraft tooltips. Blizzard's Name
        -- FontString owns the native quantity/name label and must stay intact.
        NS.GetLocalizedComponentName(itemID, nativeComponentName(slot, itemID))
    end
end

local function getPersonalForm()
    local frame = ProfessionsFrame
    return frame and frame.CraftingPage and frame.CraftingPage.SchematicForm
end

function NS.RefreshComponentDetails(form)
    if not form or form.isInspection or form ~= getPersonalForm() then return false end
    if type(form.reagentSlots) ~= "table" or not form.transaction or not form.recipeSchematic or
        type(form.GetRecipeInfo) ~= "function" then return false end

    for slot, owner in pairs(trackedSlots) do
        if owner == form then
            hideIndicators(slot)
            restoreNativeSlotLayout(slot)
            restoreNativeNameLayout(slot)
        end
    end
    local recipeInfo = form:GetRecipeInfo()
    if type(recipeInfo) ~= "table" or type(recipeInfo.recipeID) ~= "number" then return false end
    local slots = form.reagentSlots[Enum.CraftingReagentType.Basic]
    if type(slots) ~= "table" then return false end
    for _, slot in ipairs(slots) do
        hideIndicators(slot)
        captureNativeSlotLayout(slot)
        restoreNativeSlotLayout(slot)
        captureNativeNameLayout(slot)
        restoreNativeNameLayout(slot)
    end
    relayoutNativeReagentSlots(form, slots)
    if #slots == 0 then
        return true
    end

    local plan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeInfo.recipeID)
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    if type(plan) ~= "table" or type(bags) ~= "table" then
        for _, slot in ipairs(slots) do hideIndicators(slot); slot:SetHeight(BASE_SLOT_HEIGHT) end
        return false
    end

    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    local combined = NS.CombineItemCountsForPlan(plan, bags, bank)
    local ownedCrafts = combined and NS.CountCraftsFromPlan(plan, combined)
    local crafts = combined and NS.CountCraftsWithVendorSupplies(plan, combined)
    if type(crafts) == "number" and type(ownedCrafts) == "number" then
        crafts = math.max(crafts, ownedCrafts)
    end
    local purchaseNeeds
    local oneCraft = crafts ~= nil and crafts == NS.UNBOUNDED_CRAFTS
    if oneCraft and NS.GetVendorPurchaseNeeds then
        purchaseNeeds = NS.GetVendorPurchaseNeeds(plan, combined, 1)
    elseif type(crafts) == "number" and crafts >= 0 and NS.GetVendorPurchaseNeeds then
        purchaseNeeds = NS.GetVendorPurchaseNeeds(plan, combined, crafts)
    end

    local planIndex, vendorDisplayed = 0, {}
    local layoutSlots = getNativeLayoutSlots(form, slots)
    local nativeRows = getNativeSlotRows(layoutSlots)
    local componentWidths = {}
    for _, slot in ipairs(slots) do
        componentWidths[slot] = getComponentDisplayWidth(slot, form, layoutSlots)
    end
    for _, slot in ipairs(slots) do
        hideIndicators(slot)
        local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
        local planSlot
        if schematic and schematic.required then
            planIndex = planIndex + 1
            planSlot = plan[planIndex]
        end
        local itemIDs
        itemIDs, schematic = getSlotItemIDs(slot, planSlot)
        local selected = slot.GetReagent and slot:GetReagent()
        local selectedID = selected and selected.itemID or itemIDs[1]
        local availableWidth = componentWidths[slot]
        if slot.SetWidth then slot:SetWidth(availableWidth + NAME_LEFT + NAME_RIGHT_GAP) end
        anchorComponentImageTopLeft(slot)
        local nameHeight = setComponentNameLayout(slot, availableWidth)
        local layout = { offset = 0, line = 0, availableWidth = availableWidth, nameHeight = nameHeight }
        local hasIndicator = false

        if selectedID then
            local entries = NS.GetComponentDisplayEntries and NS.GetComponentDisplayEntries(selectedID, bags, bank, purchaseNeeds)
            for _, entry in ipairs(entries or {}) do
                if entry.source ~= "vendor" then
                    displayIndicator(slot, form, entry, layout)
                    hasIndicator = true
                end
            end
        end

        for _, itemID in ipairs(itemIDs) do
            if not vendorDisplayed[itemID] and purchaseNeeds and purchaseNeeds[itemID] then
                local entries = NS.GetComponentDisplayEntries and NS.GetComponentDisplayEntries(itemID, bags, bank, purchaseNeeds)
                for _, entry in ipairs(entries or {}) do
                    if entry.source == "vendor" then
                        entry.oneCraft = oneCraft
                        displayIndicator(slot, form, entry, layout)
                        vendorDisplayed[itemID] = true
                        hasIndicator = true
                    end
                end
            end
        end

        if hasIndicator then
            local indicatorRows = layout.line + 1
            local indicatorHeight = indicatorRows * ICON_SIZE + layout.line * ICON_GAP
            slot:SetHeight(math.max(BASE_SLOT_HEIGHT,
                NAME_TOP_PADDING + nameHeight + NAME_INDICATOR_GAP + indicatorHeight + SLOT_BOTTOM_PADDING))
            cacheLocalizedName(slot)
        else
            slot:SetHeight(math.max(BASE_SLOT_HEIGHT, NAME_TOP_PADDING + nameHeight + SLOT_BOTTOM_PADDING))
        end
    end
    if not layoutVariableHeightRows(form, nativeRows) then
        relayoutNativeReagentSlots(form, slots)
    end
    return true
end

local function deferRefresh(form)
    if not form or form.isInspection or form ~= getPersonalForm() then return end
    local recipeID = form.currentRecipeInfo and form.currentRecipeInfo.recipeID
    if not recipeID then return end
    local function run()
        if form ~= getPersonalForm() or form.isInspection or
            not form.currentRecipeInfo or form.currentRecipeInfo.recipeID ~= recipeID then return end
        NS.RefreshComponentDetails(form)
    end
    if C_Timer and type(C_Timer.After) == "function" then C_Timer.After(0, run) else run() end
end

local function refreshCurrent()
    deferRefresh(getPersonalForm())
end

local function onItemNameDataLoaded(itemID, success)
    if type(itemID) ~= "number" then return end
    pendingItemNameLoads[itemID] = nil
    if success then
        local name = queryItemName(itemID)
        if name then
            localizedItemNames[itemID] = name
            local indicator = GameTooltip and GameTooltip.__BarbaCraftNameIndicator
            if indicator and indicator.__BarbaCraftData and indicator.__BarbaCraftData.itemID == itemID then
                indicator.__BarbaCraftData.localizedName = name
                showIndicatorTooltip(indicator)
            end
        end
    end
end

function NS.TryInstallComponentDetailsHook()
    installNameOnlyHook()
    if hooked or type(ProfessionsRecipeSchematicFormMixin) ~= "table" or
        type(ProfessionsRecipeSchematicFormMixin.Init) ~= "function" or type(hooksecurefunc) ~= "function" then return false end
    local ok = pcall(hooksecurefunc, ProfessionsRecipeSchematicFormMixin, "Init", deferRefresh)
    hooked = ok
    return ok
end

-- Cache the localized name after Blizzard updates a reagent slot without
-- changing Blizzard's quantity/name label or any of its layout properties.
installNameOnlyHook = function()
    if nameHooked or type(ProfessionsReagentSlotMixin) ~= "table" or
        type(ProfessionsReagentSlotMixin.Update) ~= "function" or type(hooksecurefunc) ~= "function" then return false end
    local ok = pcall(hooksecurefunc, ProfessionsReagentSlotMixin, "Update", cacheLocalizedName)
    nameHooked = ok
    return ok
end

local driver = CreateFrame("Frame")
pcall(driver.RegisterEvent, driver, "ITEM_DATA_LOAD_RESULT")
pcall(driver.RegisterEvent, driver, "GET_ITEM_INFO_RECEIVED")
driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("BAG_UPDATE_DELAYED")
driver:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
driver:RegisterEvent("BANK_TABS_CHANGED")
driver:SetScript("OnEvent", function(_, event, firstArg, secondArg)
    if event == "ITEM_DATA_LOAD_RESULT" or event == "GET_ITEM_INFO_RECEIVED" then
        onItemNameDataLoaded(firstArg, secondArg)
    elseif event == "ADDON_LOADED" then
        if firstArg == "Blizzard_ProfessionsTemplates" or
            (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_ProfessionsTemplates")) then
            NS.TryInstallComponentDetailsHook()
        end
    elseif event == "PLAYER_LOGIN" then
        NS.TryInstallComponentDetailsHook()
        refreshCurrent()
    else
        if NS.InvalidateInventory then NS.InvalidateInventory() end
        if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
        refreshCurrent()
    end
end)
