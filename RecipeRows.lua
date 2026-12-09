local _, NS = ...

local ICON_SIZE = 14
local ICON_GAP = 2
local LABEL_PADDING = 10
local SLOT_ATLAS = {
    backpack = "bag-main",
}
local SLOT_TEXTURE = {
    bank = "Interface\\Minimap\\Tracking\\Banker",
    vendor = "Interface\\Icons\\INV_Misc_Coin_01",
}

local function getRecipeID(row)
    if type(row.GetElementData) ~= "function" then
        return nil
    end
    local ok, elementData = pcall(row.GetElementData, row)
    if not ok then
        if NS.ReportIssue then NS.ReportIssue("recipe-row-data", "Impossible de lire les données d'une ligne de recette") end
        return nil
    end
    local data = elementData and elementData.data
    local recipeInfo = data and data.recipeInfo
    local recipeID = recipeInfo and recipeInfo.recipeID
    if type(recipeID) ~= "number" and data then recipeID = data.recipeID end
    return type(recipeID) == "number" and recipeID > 0 and recipeID or nil
end

local function ensureSourceSlots(row)
    if row.__BarbaCraftSourceSlots then
        return row.__BarbaCraftSourceSlots
    end

    local slots = {}
    for index, sourceName in ipairs(NS.SourceOrder) do
        local texture = row:CreateTexture(nil, "OVERLAY", nil, 7)
        texture:SetSize(ICON_SIZE, ICON_SIZE)
        local atlas = SLOT_ATLAS[sourceName]
        if atlas then
            texture:SetAtlas(atlas)
        elseif SLOT_TEXTURE[sourceName] then
            texture:SetTexture(SLOT_TEXTURE[sourceName])
        end
        texture:Hide()
        local slot = { name = sourceName, texture = texture }
        if sourceName == "vendor" then
            local countText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            countText:SetJustifyH("RIGHT")
            countText:SetJustifyV("MIDDLE")
            countText:SetTextColor(1, 0.82, 0)
            countText:Hide()
            slot.countText = countText

            local hover = CreateFrame("Frame", nil, row)
            hover:EnableMouse(true)
            hover:SetAllPoints(texture)
            hover:SetScript("OnEnter", function(owner)
                local needs = row.__BarbaCraftVendorPurchaseNeeds
                if type(needs) ~= "table" or not next(needs) or not GameTooltip then return end
                GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
                GameTooltip:SetText("Fournitures à acheter", 1, 0.82, 0)
                GameTooltip:AddLine("Total : " .. tostring(row.__BarbaCraftVendorPurchaseTotal or 0), 1, 1, 1)
                local itemIDs = {}
                for itemID in pairs(needs) do itemIDs[#itemIDs + 1] = itemID end
                table.sort(itemIDs)
                for _, itemID in ipairs(itemIDs) do
                    local itemName = GetItemInfo and GetItemInfo(itemID)
                    GameTooltip:AddDoubleLine(itemName or ("Objet #" .. itemID), tostring(needs[itemID]), 1, 1, 1, 1, 0.82, 0)
                end
                GameTooltip:Show()
            end)
            hover:SetScript("OnLeave", function()
                if GameTooltip then GameTooltip:Hide() end
            end)
            hover:Hide()
            slot.hover = hover
        end
        slots[index] = slot
    end
    row.__BarbaCraftSourceSlots = slots
    return slots
end

local function hideSourceSlots(row)
    local slots = ensureSourceSlots(row)
    for _, slot in ipairs(slots) do
        slot.texture:Hide()
        if slot.hover then slot.hover:Hide() end
        if slot.countText then slot.countText:Hide() end
    end
    row.__BarbaCraftVendorLabelWidth = 0
    row.__BarbaCraftVendorPurchaseNeeds = nil
    row.__BarbaCraftVendorPurchaseTotal = nil
end

local function positionSourceSlots(row, activeSources, purchaseNeeds, purchaseTotal)
    local slots = ensureSourceSlots(row)
    local locked = row.LockedIcon
    local lockedWidth = locked and locked:IsShown() and locked:GetWidth() or 0
    local cursor = lockedWidth + ICON_GAP
    local vendorLabelWidth = 0

    if type(purchaseNeeds) == "table" and type(purchaseTotal) == "number" and purchaseTotal > 0 then
        row.__BarbaCraftVendorPurchaseNeeds = purchaseNeeds
        row.__BarbaCraftVendorPurchaseTotal = purchaseTotal
    end

    for index = #slots, 1, -1 do
        local slot = slots[index]
        local texture = slot.texture
        texture:ClearAllPoints()
        texture:SetPoint("RIGHT", row, "RIGHT", -cursor, 0)
        if activeSources[slot.name] then
            texture:Show()
            if slot.hover then slot.hover:Show() end
        else
            texture:Hide()
            if slot.hover then slot.hover:Hide() end
        end

        cursor = cursor + ICON_SIZE + ICON_GAP
        if slot.name == "vendor" and slot.countText and row.__BarbaCraftVendorPurchaseTotal then
            slot.countText:SetText("×" .. row.__BarbaCraftVendorPurchaseTotal)
            vendorLabelWidth = math.ceil(slot.countText:GetStringWidth())
            slot.countText:SetWidth(vendorLabelWidth)
            slot.countText:ClearAllPoints()
            slot.countText:SetPoint("RIGHT", texture, "LEFT", -ICON_GAP, 0)
            slot.countText:Show()
            cursor = cursor + vendorLabelWidth + ICON_GAP
        elseif slot.countText then
            slot.countText:Hide()
        end
    end
    row.__BarbaCraftVendorLabelWidth = vendorLabelWidth
end

local function setCount(row, count)
    if not row.Count then
        return
    end
    if count == NS.UNBOUNDED_CRAFTS then
        row.Count:SetText(" [∞] ")
        if row.__BarbaCraftHideCraftableCount then row.Count:Hide() else row.Count:Show() end
    elseif count > 0 then
        row.Count:SetFormattedText(" [%d] ", count)
        if row.__BarbaCraftHideCraftableCount then
            row.Count:Hide()
        else
            row.Count:Show()
        end
    else
        -- Only hide the native count after an authoritative zero calculation.
        row.Count:Hide()
    end
end

local function layoutRow(row, reserveSourceSlots)
    if not row.Label or not row.Count or not row.GetWidth then
        return
    end

    local label = row.Label
    local count = row.Count
    local width = row:GetWidth() or 0
    if width <= 0 then
        return
    end

    local leftOffset = 0
    if row.SkillUps and row.SkillUps.GetPoint then
        local _, _, _, xOffset = row.SkillUps:GetPoint(1)
        leftOffset = (xOffset or -9) + (row.SkillUps:GetWidth() or 26) + 4
    end
    if leftOffset < 0 then
        leftOffset = 0
    end

    local countWidth = count:IsShown() and (count:GetStringWidth() or 0) or 0
    local lockedWidth = row.LockedIcon and row.LockedIcon:IsShown() and (row.LockedIcon:GetWidth() or 0) or 0
    local sourceReserve = reserveSourceSlots and
        (#NS.SourceOrder * ICON_SIZE + (#NS.SourceOrder + 1) * ICON_GAP + (row.__BarbaCraftVendorLabelWidth or 0) +
            ((row.__BarbaCraftVendorLabelWidth or 0) > 0 and ICON_GAP or 0)) or 0
    local maximumLabelWidth = width - leftOffset - countWidth - lockedWidth - LABEL_PADDING - sourceReserve
    if maximumLabelWidth < 1 then
        maximumLabelWidth = 1
    end

    local naturalWidth = label:GetStringWidth() or maximumLabelWidth
    if naturalWidth < 1 then
        naturalWidth = maximumLabelWidth
    end
    label:SetWidth(math.min(maximumLabelWidth, naturalWidth))
end

function NS.RestoreNativeCount(row)
    if not row or type(row.SetCraftableCount) ~= "function" or row.__BarbaCraftRefreshingNative then return false end
    row.__BarbaCraftRefreshingNative = true
    local ok = pcall(row.SetCraftableCount, row, row.__BarbaCraftHideCraftableCount)
    row.__BarbaCraftRefreshingNative = nil
    if not ok and NS.ReportIssue then NS.ReportIssue("native-row-count", "Le compteur natif de cette ligne n'a pas pu être restauré") end
    return ok
end

function NS.RefreshRecipeRow(row, itemCounts, refreshNative)
    if not row or not row.Label or not row.Count or row.__BarbaCraftRefreshingNative then
        return
    end

    hideSourceSlots(row)
    local recipeID = getRecipeID(row)
    if not recipeID then
        NS.RestoreNativeCount(row)
        layoutRow(row, false)
        return
    end

    local materialPlan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeID)
    local currentItems = itemCounts or NS.GetCarriedItemCounts()

    if materialPlan ~= nil and currentItems ~= nil then
        local bagCount = NS.CountCraftsFromPlan(materialPlan, currentItems)
        if bagCount ~= nil then
            local nativeCount = NS.GetNativeCraftableCount(recipeID)
            if nativeCount == bagCount then
                local bankItems = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
                local combinedItems = NS.CombineItemCountsForPlan(materialPlan, currentItems, bankItems)
                local combinedCount = combinedItems and NS.CountCraftsFromPlan(materialPlan, combinedItems)
                local bankCount = bankItems and NS.CountCraftsFromPlan(materialPlan, bankItems) or 0

                local vendorCount = combinedItems and NS.CountCraftsWithVendorSupplies(materialPlan, combinedItems)
                if vendorCount == NS.UNBOUNDED_CRAFTS or (type(vendorCount) == "number" and vendorCount >= 0) then
                    if combinedCount ~= nil and vendorCount ~= NS.UNBOUNDED_CRAFTS then
                        vendorCount = math.max(combinedCount, vendorCount)
                    end
                    if vendorCount == NS.UNBOUNDED_CRAFTS then
                        if bankCount ~= nil then
                            local activeSources = NS.SelectCraftSourceIcons(bagCount, bankCount, combinedCount)
                            if not activeSources then
                                NS.RestoreNativeCount(row)
                                layoutRow(row, false)
                                return
                            end
                            setCount(row, vendorCount)
                            positionSourceSlots(row, activeSources)
                            layoutRow(row, true)
                            return
                        end
                    elseif type(vendorCount) == "number" and bankCount ~= nil then
                        local purchaseNeeds, purchaseTotal
                        if NS.GetVendorPurchaseNeeds then
                            purchaseNeeds, purchaseTotal = NS.GetVendorPurchaseNeeds(materialPlan, combinedItems, vendorCount)
                        end
                        if type(purchaseNeeds) == "table" and type(purchaseTotal) == "number" then
                            local activeSources
                            activeSources = NS.SelectCraftSourceIcons(bagCount, bankCount, combinedCount)
                            if activeSources and purchaseTotal > 0 then activeSources.vendor = true end
                            if not activeSources then
                                NS.RestoreNativeCount(row)
                                layoutRow(row, false)
                                return
                            end

                            setCount(row, vendorCount)
                            positionSourceSlots(row, activeSources, purchaseNeeds, purchaseTotal)
                            layoutRow(row, true)
                            return
                        end
                    elseif combinedCount == 0 then
                        setCount(row, 0)
                        positionSourceSlots(row, {})
                        layoutRow(row, false)
                        return
                    end
                end
            elseif NS.ReportIssue then
                if not row.__BarbaCraftCountRetryPending and not row.__BarbaCraftCountRetrying then
                    row.__BarbaCraftCountRetryPending = true
                    local checkedRecipeID = recipeID
                    local function confirmCount()
                        row.__BarbaCraftCountRetryPending = nil
                        if getRecipeID(row) ~= checkedRecipeID then return end
                        row.__BarbaCraftCountRetrying = true
                        NS.SafeRefreshRecipeRow(row, NS.GetCarriedItemCounts(), false)
                        row.__BarbaCraftCountRetrying = nil
                    end
                    if C_Timer and type(C_Timer.After) == "function" then
                        C_Timer.After(0.15, confirmCount)
                    else
                        confirmCount()
                    end
                    return
                end
                NS.ReportIssue("count-disagreement", "Le calcul des sacs ne correspond pas au compteur natif")
            end
        end
    end
    NS.RestoreNativeCount(row)

    hideSourceSlots(row)
    -- Unsupported/failed calculations must leave whatever Blizzard displayed.
    -- Never clear Count on this path. When asked to rebuild, delegate back to
    -- the native method first; its secure hook is suppressed by the guard above.
    layoutRow(row, false)
end

function NS.RefreshVisibleRows(refreshNative)
    if not NS.HooksInstalled then
        NS.TryInstallHooks()
    end

    local frame = ProfessionsFrame
    local recipeList = frame and frame.CraftingPage and frame.CraftingPage.RecipeList
    local scrollBox = recipeList and recipeList.ScrollBox
    if not scrollBox or type(scrollBox.ForEachFrame) ~= "function" then
        return
    end

    if not scrollBox.__BarbaCraftScrollHooked and type(scrollBox.HookScript) == "function" then
        scrollBox.__BarbaCraftScrollHooked = true
        local lastScan = 0
        local updateHookOK = pcall(scrollBox.HookScript, scrollBox, "OnUpdate", function(box)
            local updateOK = pcall(function()
                local now = GetTime and GetTime() or 0
                if now - lastScan < 0.25 then return end
                lastScan = now
                if not box:IsShown() then return end
                box:ForEachFrame(function(row, elementData)
                    if row and row.Label and row.Count and elementData and elementData.data and elementData.data.recipeInfo then
                        if NS.HookRecipeRowInstance and NS.HookRecipeRowInstance(row) then
                            NS.SafeRefreshRecipeRow(row, NS.GetCarriedItemCounts(), false)
                        end
                    end
                end)
            end)
            if not updateOK and NS.ReportIssue then NS.ReportIssue("scrollbox-scan", "Le suivi des lignes visibles a échoué") end
        end)
        if not updateHookOK then
            scrollBox.__BarbaCraftScrollHooked = nil
            if NS.ReportIssue then NS.ReportIssue("scrollbox-hook", "Le suivi du défilement natif n'a pas pu être installé") end
        end
    end

    local itemCounts = NS.GetCarriedItemCounts()
    scrollBox:ForEachFrame(function(row, elementData)
        if row and row.Label and row.Count and elementData and elementData.data and elementData.data.recipeInfo then
            if NS.HookRecipeRowInstance then NS.HookRecipeRowInstance(row) end
            NS.SafeRefreshRecipeRow(row, itemCounts, refreshNative)
        end
    end)
end
