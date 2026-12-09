local _, NS = ...

local BANK_TEXTURE = "Interface\\Minimap\\Tracking\\Banker"
local BAG_ATLAS = "bag-main"
local BASE_SLOT_HEIGHT = 50
local hooked = false
local nameHooked = false
local trackedSlots = setmetatable({}, { __mode = "k" })

local function getRequiredSingleItemPlan(recipeID)
    local plan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeID)
    if type(plan) ~= "table" or #plan == 0 then return nil end
    local requiredByItem = {}
    for _, planSlot in ipairs(plan) do
        if type(planSlot) ~= "table" or type(planSlot.itemIDs) ~= "table" or #planSlot.itemIDs ~= 1 or
            type(planSlot.quantity) ~= "number" or planSlot.quantity < 1 then
            return nil
        end
        local itemID = planSlot.itemIDs[1]
        requiredByItem[itemID] = (requiredByItem[itemID] or 0) + planSlot.quantity
    end
    return plan, requiredByItem
end

local function makeMarkup(texture, width, height)
    if texture == BAG_ATLAS and CreateAtlasMarkup then
        return CreateAtlasMarkup(texture, width, height)
    end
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

local function createInfo(slot, form)
    if slot.__BarbaCraftBagInfo and slot.__BarbaCraftBankInfo and slot.__BarbaCraftVendorInfo then
        trackedSlots[slot] = form
        return slot.__BarbaCraftBagInfo, slot.__BarbaCraftBankInfo, slot.__BarbaCraftVendorInfo
    end
    local function makeLine(key, y)
        local line = form:CreateFontString(nil, "OVERLAY")
        line:SetFontObject(slot.Name:GetFontObject())
        local r, g, b, a = slot.Name:GetTextColor()
        line:SetTextColor(r, g, b, a)
        line:SetJustifyH("LEFT")
        line:SetJustifyV("TOP")
        line:SetWordWrap(true)
        line:SetPoint("TOPLEFT", slot, "TOPLEFT", 46, y)
        line:SetWidth(math.max(128, getAvailableWidth(slot, form) - 18))
        line:SetHeight(1)
        slot[key] = line
        return line
    end
    local bag = makeLine("__BarbaCraftBagInfo", -51)
    local bank = makeLine("__BarbaCraftBankInfo", -68)
    local vendor = makeLine("__BarbaCraftVendorInfo", -85)
    trackedSlots[slot] = form
    return bag, bank, vendor
end

local function clearInfo(slots)
    for _, slot in ipairs(slots or {}) do
        if slot.__BarbaCraftBagInfo then slot.__BarbaCraftBagInfo:SetText("") end
        if slot.__BarbaCraftBankInfo then slot.__BarbaCraftBankInfo:SetText("") end
        if slot.__BarbaCraftVendorInfo then slot.__BarbaCraftVendorInfo:SetText("") end
        if slot.__BarbaCraftBankIcon then slot.__BarbaCraftBankIcon:Hide() end
        slot:SetHeight(BASE_SLOT_HEIGHT)
    end
end

local function formatReferencePrice(copper)
    if type(copper) ~= "number" or copper < 0 or copper ~= math.floor(copper) then return nil end
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local remaining = copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = gold .. " |TInterface\\MoneyFrame\\UI-GoldIcon:12:12:0:0|t" end
    if silver > 0 then parts[#parts + 1] = silver .. " |TInterface\\MoneyFrame\\UI-SilverIcon:12:12:0:0|t" end
    if remaining > 0 or #parts == 0 then parts[#parts + 1] = remaining .. " |TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t" end
    return table.concat(parts, " ")
end

local function getCurrentProfessionID()
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetBaseProfessionInfo) ~= "function" then return nil end
    local ok, info = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
    return ok and type(info) == "table" and info.profession or nil
end

local function refreshVendorInfo(slot, form)
    local _, _, vendorInfo = createInfo(slot, form)
    local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
    local reagents = schematic and schematic.reagents
    local seen, lines = {}, {}
    for _, reagent in ipairs(type(reagents) == "table" and reagents or {}) do
        local itemID = reagent.itemID
        local supply = itemID and NS.GetVendorSupply and NS.GetVendorSupply(itemID)
        if supply and supply.stock == "unlimited" and not seen[itemID] then
            seen[itemID] = true
            local supplierText = NS.GetVendorSupplierText and NS.GetVendorSupplierText(supply, getCurrentProfessionID())
            local price = supply.priceCopper and formatReferencePrice(supply.priceCopper)
            if price and supplierText then
                local qualifier = supply.priceVaries and " (prix de référence, variable selon le marchand)" or " (prix de référence)"
                lines[#lines + 1] = price .. " l’unité chez " .. supplierText .. qualifier
            elseif supplierText then
                lines[#lines + 1] = "Disponible chez " .. supplierText
            end
        end
    end
    vendorInfo:SetText(table.concat(lines, "\n"))
    if #lines > 0 then
        local formWidth = getAvailableWidth(slot, form)
        vendorInfo:SetWidth(math.max(110, formWidth - 18))
        vendorInfo:SetHeight(math.max(14, math.ceil(vendorInfo:GetStringHeight())))
        return vendorInfo:GetHeight()
    end
    vendorInfo:SetHeight(1)
    return 0
end

local function getPersonalForm()
    local frame = ProfessionsFrame
    return frame and frame.CraftingPage and frame.CraftingPage.SchematicForm
end

local function showNameOnly(slot)
    if not trackedSlots[slot] or not slot.Name then return end
    local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
    local reagent = slot.GetReagent and slot:GetReagent()
    reagent = reagent or (schematic and schematic.reagents and schematic.reagents[1])
    local itemID = reagent and reagent.itemID
    local name = itemID and GetItemInfo and GetItemInfo(itemID)

    if not name then return end
    local form = trackedSlots[slot]
    if form and slot.Name.SetWidth then
        slot.Name:SetWidth(getAvailableWidth(slot, form))
        slot.Name:SetWordWrap(false)
    end
    local color = slot.GetNameColor and slot:GetNameColor()
    if color and color.WrapTextInColorCode then
        slot.Name:SetText(color:WrapTextInColorCode(name))
    else
        slot.Name:SetText(name)
    end
end

local function installNameOnlyHook()
    if nameHooked or type(ProfessionsReagentSlotMixin) ~= "table" or
        type(ProfessionsReagentSlotMixin.Update) ~= "function" or type(hooksecurefunc) ~= "function" then
        return false
    end
    local ok = pcall(hooksecurefunc, ProfessionsReagentSlotMixin, "Update", showNameOnly)
    nameHooked = ok
    return ok
end

function NS.RefreshComponentDetails(form)
    if not form or form.isInspection or form ~= getPersonalForm() then return false end
    if type(form.reagentSlots) ~= "table" or not form.transaction or not form.recipeSchematic then return false end
    if type(form.GetRecipeInfo) ~= "function" then return false end

    for slot, owner in pairs(trackedSlots) do
        if owner == form then
            if slot.__BarbaCraftBagInfo then slot.__BarbaCraftBagInfo:SetText("") end
            if slot.__BarbaCraftBankInfo then slot.__BarbaCraftBankInfo:SetText("") end
            if slot.__BarbaCraftVendorInfo then slot.__BarbaCraftVendorInfo:SetText("") end
            slot:SetHeight(BASE_SLOT_HEIGHT)
        end
    end
    local recipeInfo = form:GetRecipeInfo()
    if type(recipeInfo) ~= "table" or type(recipeInfo.recipeID) ~= "number" then return false end
    local slots = form.reagentSlots[Enum.CraftingReagentType.Basic]
    if type(slots) ~= "table" then return false end
    if #slots == 0 then clearInfo(slots); return true end

    local vendorHeights = {}
    for _, slot in ipairs(slots) do vendorHeights[slot] = refreshVendorInfo(slot, form) end

    local plan, requiredByItem = getRequiredSingleItemPlan(recipeInfo.recipeID)
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    if not plan or not bags then
        for _, slot in ipairs(slots) do
            if vendorHeights[slot] and vendorHeights[slot] > 0 then
                slot:SetHeight(85 + vendorHeights[slot] + 3)
            else
                slot:SetHeight(BASE_SLOT_HEIGHT)
            end
        end
        if form.Reagents and form.Reagents.Layout then form.Reagents:Layout() end
        return false
    end
    local bankKnown = bank ~= nil
    bank = bank or {}

    local combined = NS.CombineItemCountsForPlan(plan, bags, bank)
    local ownedCrafts = combined and NS.CountCraftsFromPlan(plan, combined)
    local vendorCrafts = combined and NS.CountCraftsWithVendorSupplies and NS.CountCraftsWithVendorSupplies(plan, combined)
    local crafts = ownedCrafts
    if vendorCrafts == NS.UNBOUNDED_CRAFTS then
        -- The detail lines still report only owned items. There is no finite
        -- withdrawal target when every required slot has an unlimited source.
        crafts = ownedCrafts
    elseif type(vendorCrafts) == "number" and type(ownedCrafts) == "number" then
        crafts = math.max(ownedCrafts, vendorCrafts)
    end
    if type(crafts) ~= "number" then
        for _, slot in ipairs(slots) do
            if slot.__BarbaCraftBagInfo then slot.__BarbaCraftBagInfo:SetText("") end
            if slot.__BarbaCraftBankInfo then slot.__BarbaCraftBankInfo:SetText("") end
            slot:SetHeight(vendorHeights[slot] and vendorHeights[slot] > 0 and (85 + vendorHeights[slot] + 3) or BASE_SLOT_HEIGHT)
        end
        if form.Reagents and form.Reagents.Layout then form.Reagents:Layout() end
        return false
    end

    local firstSlotForItem = {}
    for _, slot in ipairs(slots) do
        local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
        local reagent = schematic and schematic.reagents and schematic.reagents[1]
        if schematic and schematic.required and reagent and reagent.itemID then
            firstSlotForItem[reagent.itemID] = firstSlotForItem[reagent.itemID] or slot
        end
    end

    for _, slot in ipairs(slots) do
        local bagInfo, bankInfo = createInfo(slot, form)
        local detailWidth = math.max(110, getAvailableWidth(slot, form) - 18)
        bagInfo:SetWidth(detailWidth)
        bankInfo:SetWidth(detailWidth)
        local schematic = slot.GetReagentSlotSchematic and slot:GetReagentSlotSchematic()
        local reagent = schematic and schematic.reagents and schematic.reagents[1]
        local itemID = reagent and reagent.itemID
        if itemID and firstSlotForItem[itemID] == slot then
            local perCraft = requiredByItem[itemID]
            local bagCount = bags[itemID] or 0
            local bankCount = bank[itemID] or 0
            local needed = perCraft * crafts
            local supply = NS.GetVendorSupply and NS.GetVendorSupply(itemID)
            local withdraw = supply and 0 or math.min(bankCount, math.max(0, needed - bagCount))
            bagInfo:SetText(makeMarkup(BAG_ATLAS, 14, 14) .. " " .. bagCount .. " / " .. perCraft)
            local bagHeight = math.max(14, math.ceil(bagInfo:GetStringHeight()))
            bagInfo:SetHeight(bagHeight)
            if bankKnown and withdraw > 0 then
                bankInfo:SetText(makeMarkup(BANK_TEXTURE, 14, 14) .. " " .. withdraw .. " à récupérer à la banque")
                local bankHeight = math.max(14, math.ceil(bankInfo:GetStringHeight()))
                bankInfo:SetHeight(bankHeight)
                slot:SetHeight(51 + bagHeight + bankHeight + 5)
            else
                bankInfo:SetText("")
                bankInfo:SetHeight(1)
                slot:SetHeight(51 + bagHeight + 3)
            end
            showNameOnly(slot)
        else
            bagInfo:SetText("")
            bankInfo:SetText("")
            slot:SetHeight(vendorHeights[slot] and vendorHeights[slot] > 0 and (85 + vendorHeights[slot] + 3) or BASE_SLOT_HEIGHT)
        end
        if vendorHeights[slot] and vendorHeights[slot] > 0 then
            slot:SetHeight(math.max(slot:GetHeight(), 85 + vendorHeights[slot] + 3))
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
            not form.currentRecipeInfo or form.currentRecipeInfo.recipeID ~= recipeID then
            return
        end
        NS.RefreshComponentDetails(form)
    end
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, run)
    else
        run()
    end
end

local function refreshCurrent()
    deferRefresh(getPersonalForm())
end

function NS.TryInstallComponentDetailsHook()
    installNameOnlyHook()
    if hooked or type(ProfessionsRecipeSchematicFormMixin) ~= "table" or
        type(ProfessionsRecipeSchematicFormMixin.Init) ~= "function" or type(hooksecurefunc) ~= "function" then
        return false
    end
    local ok = pcall(hooksecurefunc, ProfessionsRecipeSchematicFormMixin, "Init", deferRefresh)
    hooked = ok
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
