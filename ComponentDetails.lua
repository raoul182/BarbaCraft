local _, NS = ...

local BANK_TEXTURE = "Interface\\Minimap\\Tracking\\Banker"
local BAG_ATLAS = "bag-main"
local VENDOR_TEXTURE = "Interface\\Icons\\INV_Misc_Coin_01"
local ICON_SIZE = 14
local ICON_GAP = 6
local DETAIL_TOP = -51
local BASE_SLOT_HEIGHT = 50
local DETAIL_SLOT_HEIGHT = 72
local hooked = false
local nameHooked = false
local trackedSlots = setmetatable({}, { __mode = "k" })
local installNameOnlyHook

local function makeMarkup(texture, width, height)
    if texture == BAG_ATLAS and CreateAtlasMarkup then return CreateAtlasMarkup(texture, width, height) end
    return ("|T%s:%d:%d:0:0|t"):format(texture, height, width)
end

local function getAvailableWidth(slot, form)
    local slotLeft = slot.GetLeft and slot:GetLeft()
    local formLeft = form.GetLeft and form:GetLeft()
    local formWidth = form.GetWidth and form:GetWidth()
    if type(slotLeft) == "number" and type(formLeft) == "number" and type(formWidth) == "number" then
        return math.max(128, formWidth - (slotLeft - formLeft) - 12)
    end
    local container = slot.GetParent and slot:GetParent()
    local width = container and container.GetWidth and container:GetWidth()
    return math.max(128, (type(width) == "number" and width or 186) - 12)
end

local function itemName(itemID)
    if GetItemInfo then
        local ok, name = pcall(GetItemInfo, itemID)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return "objet #" .. tostring(itemID)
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
    local name = itemName(data.itemID)
    GameTooltip:SetOwner(indicator, "ANCHOR_RIGHT")
    if data.source == "bag" then
        GameTooltip:SetText("Sac", 1, 0.82, 0)
        GameTooltip:AddLine(("%d × %s dans vos sacs."):format(data.count, name), 1, 1, 1, true)
    elseif data.source == "bank" then
        GameTooltip:SetText("Banque", 1, 0.82, 0)
        GameTooltip:AddLine(("%d × %s stockés dans votre banque."):format(data.count, name), 1, 1, 1, true)
    elseif data.source == "vendor" then
        GameTooltip:SetText("Fournisseur", 1, 0.82, 0)
        GameTooltip:AddLine(("%d × %s à acheter."):format(data.count, name), 1, 1, 1, true)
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
    indicator:SetHeight(16)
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
    count:SetPoint("LEFT", icon, "RIGHT", 2, 0)
    indicator.Count = count
    indicator:SetScript("OnEnter", showIndicatorTooltip)
    indicator:SetScript("OnLeave", function()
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

local function displayIndicator(slot, form, entry, offset)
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
    indicator.Count:SetText(tostring(entry.count))
    local textWidth = math.max(7, math.ceil(indicator.Count:GetStringWidth() or 7))
    indicator:SetWidth(ICON_SIZE + 2 + textWidth)
    indicator:ClearAllPoints()
    indicator:SetPoint("TOPLEFT", slot, "TOPLEFT", 46 + offset, DETAIL_TOP)
    indicator:Show()
    return ICON_SIZE + 2 + textWidth + ICON_GAP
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

local function showNameOnly(slot)
    if not slot.Name then return end
    local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
    local reagent = slot.GetReagent and slot:GetReagent()
    reagent = reagent or (schematic and schematic.reagents and schematic.reagents[1])
    local itemID = reagent and reagent.itemID
    local name = itemID and itemName(itemID)
    if not name or name:match("^objet #") then return end
    local form = trackedSlots[slot]
    if form and slot.Name.SetWidth then
        slot.Name:SetWidth(getAvailableWidth(slot, form))
        slot.Name:SetWordWrap(false)
    end
    local color = slot.GetNameColor and slot:GetNameColor()
    slot.Name:SetText(color and color.WrapTextInColorCode and color:WrapTextInColorCode(name) or name)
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
        if owner == form then hideIndicators(slot); slot:SetHeight(BASE_SLOT_HEIGHT) end
    end
    local recipeInfo = form:GetRecipeInfo()
    if type(recipeInfo) ~= "table" or type(recipeInfo.recipeID) ~= "number" then return false end
    local slots = form.reagentSlots[Enum.CraftingReagentType.Basic]
    if type(slots) ~= "table" then return false end
    if #slots == 0 then
        for _, slot in ipairs(slots) do hideIndicators(slot); slot:SetHeight(BASE_SLOT_HEIGHT) end
        return true
    end

    local plan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeInfo.recipeID)
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    if type(plan) ~= "table" or type(bags) ~= "table" then
        for _, slot in ipairs(slots) do hideIndicators(slot); slot:SetHeight(BASE_SLOT_HEIGHT) end
        if form.Reagents and form.Reagents.Layout then form.Reagents:Layout() end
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
    if type(crafts) == "number" and crafts >= 0 and NS.GetVendorPurchaseNeeds then
        purchaseNeeds = NS.GetVendorPurchaseNeeds(plan, combined, crafts)
    end

    local planIndex, vendorDisplayed = 0, {}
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
        local offset, hasIndicator = 0, false

        if selectedID then
            local entries = NS.GetComponentDisplayEntries and NS.GetComponentDisplayEntries(selectedID, bags, bank, purchaseNeeds)
            for _, entry in ipairs(entries or {}) do
                if entry.source ~= "vendor" then
                    offset = offset + displayIndicator(slot, form, entry, offset)
                    hasIndicator = true
                end
            end
        end

        for _, itemID in ipairs(itemIDs) do
            if not vendorDisplayed[itemID] and purchaseNeeds and purchaseNeeds[itemID] then
                local entries = NS.GetComponentDisplayEntries and NS.GetComponentDisplayEntries(itemID, bags, bank, purchaseNeeds)
                for _, entry in ipairs(entries or {}) do
                    if entry.source == "vendor" then
                        offset = offset + displayIndicator(slot, form, entry, offset)
                        vendorDisplayed[itemID] = true
                        hasIndicator = true
                    end
                end
            end
        end

        if hasIndicator then
            slot:SetHeight(DETAIL_SLOT_HEIGHT)
            showNameOnly(slot)
        else
            slot:SetHeight(BASE_SLOT_HEIGHT)
        end
    end
    if form.Reagents and form.Reagents.Layout then form.Reagents:Layout() end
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

function NS.TryInstallComponentDetailsHook()
    installNameOnlyHook()
    if hooked or type(ProfessionsRecipeSchematicFormMixin) ~= "table" or
        type(ProfessionsRecipeSchematicFormMixin.Init) ~= "function" or type(hooksecurefunc) ~= "function" then return false end
    local ok = pcall(hooksecurefunc, ProfessionsRecipeSchematicFormMixin, "Init", deferRefresh)
    hooked = ok
    return ok
end

-- Kept separate so the label-only refresh can continue to hook the Blizzard
-- reagent-slot update without adding text or changing Blizzard's own elements.
installNameOnlyHook = function()
    if nameHooked or type(ProfessionsReagentSlotMixin) ~= "table" or
        type(ProfessionsReagentSlotMixin.Update) ~= "function" or type(hooksecurefunc) ~= "function" then return false end
    local ok = pcall(hooksecurefunc, ProfessionsReagentSlotMixin, "Update", showNameOnly)
    nameHooked = ok
    return ok
end

local driver = CreateFrame("Frame")
driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("BAG_UPDATE_DELAYED")
driver:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
driver:RegisterEvent("BANK_TABS_CHANGED")
driver:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" then
        if loadedAddon == "Blizzard_ProfessionsTemplates" or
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
