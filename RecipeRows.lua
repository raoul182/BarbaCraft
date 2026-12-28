local _, NS = ...

local LABEL_PADDING = 10

local function updateUnlearnedDecoration(row)
    local learned = row and row.learned
    if type(learned) ~= "boolean" and row and type(row.GetElementData) == "function" then
        local ok, elementData = pcall(row.GetElementData, row)
        local recipeInfo = ok and elementData and elementData.data and elementData.data.recipeInfo
        if recipeInfo then
            if type(recipeInfo.learned) == "boolean" then learned = recipeInfo.learned
            elseif type(recipeInfo.isLearned) == "boolean" then learned = recipeInfo.isLearned end
        end
    end
    if not row or type(row.CreateTexture) ~= "function" then return false end
    if not row.__BarbaCraftStrikeLine then
        local ok, line = pcall(row.CreateTexture, row, nil, "OVERLAY")
        if ok and line then
            row.__BarbaCraftStrikeLine = line
            if line.SetColorTexture then line:SetColorTexture(0.52, 0.52, 0.52, 0.9) end
            if line.SetHeight then line:SetHeight(1) end
        end
    end
    local line = row.__BarbaCraftStrikeLine
    if not line then return false end
    if learned ~= false or not row.Label then
        if line.Hide then line:Hide() end
        return true
    end
    local textWidth = row.Label.GetStringWidth and row.Label:GetStringWidth() or 0
    local labelWidth = row.Label.GetWidth and row.Label:GetWidth() or textWidth
    local width = math.max(1, math.min(textWidth > 0 and textWidth or labelWidth, labelWidth))
    if line.ClearAllPoints then line:ClearAllPoints() end
    if line.SetPoint then line:SetPoint("LEFT", row.Label, "LEFT", 0, 0) end
    if line.SetWidth then line:SetWidth(width) end
    if line.Show then line:Show() end
    return true
end

NS.UpdateUnlearnedRecipeRowDecoration = updateUnlearnedDecoration

local function getRecipeID(row)
    if type(row.GetElementData) ~= "function" then return nil end
    local ok, elementData = pcall(row.GetElementData, row)
    if not ok then
        if NS.ReportIssue then NS.ReportIssue("recipe-row-data", "Impossible de lire les données d'une ligne de recette") end
        return nil
    end
    local data = elementData and elementData.data
    local recipeInfo = data and data.recipeInfo
    local recipeID = recipeInfo and recipeInfo.recipeID
    if type(recipeID) ~= "number" and data then recipeID = data.recipeID end
    if type(recipeID) == "number" and NS.ObserveMerchantRecipe then
        NS.ObserveMerchantRecipe(recipeID)
    end
    return type(recipeID) == "number" and recipeID > 0 and recipeID or nil
end

local function recipeRowInfo(row)
    if type(row.GetElementData) ~= "function" then return nil end
    local ok, elementData = pcall(row.GetElementData, row)
    local data = ok and elementData and elementData.data
    local sourceInfo = data and data.recipeInfo
    local recipeID = sourceInfo and sourceInfo.recipeID or (data and data.recipeID)
    if type(recipeID) ~= "number" or recipeID <= 0 then return sourceInfo end
    local result = {}
    if type(sourceInfo) == "table" then
        result.outputItemID = sourceInfo.outputItemID or sourceInfo.itemID
        result.recipeName = sourceInfo.recipeName or sourceInfo.name or sourceInfo.localizedName
        result.learned = sourceInfo.learned
        if result.learned == nil then result.learned = sourceInfo.isLearned end
    end
    if type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetRecipeInfo) == "function" then
        local infoOK, loaded = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
        if infoOK and type(loaded) == "table" then
            result.outputItemID = result.outputItemID or loaded.outputItemID or loaded.itemID
            result.recipeName = result.recipeName or loaded.recipeName or loaded.name or loaded.localizedName
            if result.learned == nil then
                result.learned = loaded.learned
                if result.learned == nil then result.learned = loaded.isLearned end
            end
        end
    end
    return result
end

local function hideRecipeTooltip(row)
    if not GameTooltip or type(GameTooltip.GetOwner) ~= "function" or GameTooltip:GetOwner() ~= row then return end
    GameTooltip:Hide()
end

local function showRecipeTooltip(row)
    if not GameTooltip then return end
    local info = recipeRowInfo(row)
    if type(info) ~= "table" then return end
    local itemID = info.outputItemID or info.itemID
    if type(itemID) == "number" and itemID > 0 then
        local owner = type(GameTooltip.GetOwner) == "function" and GameTooltip:GetOwner()
        if owner == row and GameTooltip.IsShown and GameTooltip:IsShown() then return end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        if type(GameTooltip.SetItemByID) == "function" then
            GameTooltip:SetItemByID(itemID)
            GameTooltip:Show()
            return
        end
        if type(GameTooltip.SetHyperlink) == "function" then
            GameTooltip:SetHyperlink("item:" .. tostring(itemID))
            GameTooltip:Show()
            return
        end
    end
    local name = info.recipeName or info.name or info.localizedName
    if type(name) ~= "string" or name == "" then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(name, 1, 0.82, 0, 1, true)
    local learned = info.learned
    if learned == nil then learned = info.isLearned end
    if learned == true then GameTooltip:AddLine("Technique apprise", 0.75, 0.75, 0.75, true)
    elseif learned == false then GameTooltip:AddLine("Technique non apprise", 0.75, 0.75, 0.75, true) end
    GameTooltip:Show()
end

function NS.HookRecipeRowTooltip(row)
    if not row or row.__BarbaCraftRecipeTooltipHooked or type(row.HookScript) ~= "function" then return false end
    local enterOK = pcall(row.HookScript, row, "OnEnter", showRecipeTooltip)
    local leaveOK = pcall(row.HookScript, row, "OnLeave", hideRecipeTooltip)
    if not enterOK or not leaveOK then return false end
    row.__BarbaCraftRecipeTooltipHooked = true
    return true
end

local function setPotentialCount(row, count, estimated)
    if not row.Count then return end
    if count == NS.UNBOUNDED_CRAFTS then
        row.Count:SetText(" [∞] ")
        row.Count:Show()
    elseif type(count) == "number" and count >= 0 then
        if count == 0 then
            row.Count:Hide()
        else
            row.Count:SetFormattedText(estimated and " (%d) " or " [%d] ", count)
            row.Count:Show()
        end
    else
        return
    end
    -- This is the one BarbaCraft addition beside the recipe name. Keep the
    -- native count fontstring, and leave all other Blizzard row elements alone.
end

local function layoutRow(row)
    if not row.Label or not row.Count or not row.GetWidth then return end
    local label = row.Label
    local width = row:GetWidth() or 0
    if width <= 0 then return end

    local leftOffset = 0
    if row.SkillUps and row.SkillUps.GetPoint then
        local _, _, _, xOffset = row.SkillUps:GetPoint(1)
        leftOffset = (xOffset or -9) + (row.SkillUps:GetWidth() or 26) + 4
    end
    if leftOffset < 0 then leftOffset = 0 end
    local rightReserve = row.__BarbaCraftIndicatorReserve or 0

    local countWidth = row.Count:IsShown() and (row.Count:GetStringWidth() or 0) or 0
    local lockedWidth = row.LockedIcon and row.LockedIcon:IsShown() and (row.LockedIcon:GetWidth() or 0) or 0
    local maximumLabelWidth = math.max(1, width - leftOffset - countWidth - lockedWidth - rightReserve - LABEL_PADDING)
    local naturalWidth = label:GetStringWidth() or maximumLabelWidth
    if naturalWidth < 1 then naturalWidth = maximumLabelWidth end
    row.Label:SetWidth(math.min(maximumLabelWidth, naturalWidth))
    updateUnlearnedDecoration(row)
    if NS.LayoutRecipeDemandIndicators then
        pcall(NS.LayoutRecipeDemandIndicators, row)
    end
end

function NS.RestoreNativeCount(row)
    if not row or type(row.SetCraftableCount) ~= "function" or row.__BarbaCraftRefreshingNative then return false end
    row.__BarbaCraftRefreshingNative = true
    local ok = pcall(row.SetCraftableCount, row, row.__BarbaCraftHideCraftableCount)
    row.__BarbaCraftRefreshingNative = nil
    if not ok and NS.ReportIssue then NS.ReportIssue("native-row-count", "Le compteur natif de cette ligne n'a pas pu être restauré") end
    return ok
end

function NS.RefreshRecipeRow(row, itemCounts)
    if not row or not row.Label or not row.Count or row.__BarbaCraftRefreshingNative then return end
    local recipeID = getRecipeID(row)
    if NS.RefreshRecipeDemandIndicators then
        pcall(NS.RefreshRecipeDemandIndicators, row, recipeID)
    end
    if not recipeID then
        NS.RestoreNativeCount(row)
        layoutRow(row)
        return
    end

    local materialPlan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeID)
    local carriedItems = itemCounts or NS.GetCarriedItemCounts()
    if materialPlan ~= nil and carriedItems ~= nil then
        -- The broad material planner supports alternatives and can compute
        -- allocations the native count does not expose. Compare to Blizzard
        -- only for the strict one-item-per-slot plan; unsupported/ambiguous
        -- schematics keep the native count without a misleading mismatch.
        local exactPlan = NS.GetBagRecipePlan and NS.GetBagRecipePlan(recipeID)
        local carriedCount
        if exactPlan and NS.CountCraftsFromItems then
            carriedCount = NS.CountCraftsFromItems(exactPlan, carriedItems)
        elseif type(NS.GetBagRecipePlan) ~= "function" then
            -- Compatibility for the isolated presentation harness; production
            -- loads Recipes.lua before this module and always takes the strict path.
            carriedCount = NS.CountCraftsFromPlan(materialPlan, carriedItems)
        end
        if carriedCount ~= nil then
            local nativeCount = NS.GetNativeCraftableCount(recipeID)
            if nativeCount == carriedCount then
                local bankItems = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
                local combinedItems = NS.CombineItemCountsForPlan(materialPlan, carriedItems, bankItems)
                local combinedCount = combinedItems and NS.CountCraftsFromPlan(materialPlan, combinedItems)
                local potential = combinedItems and NS.CountCraftsWithVendorSupplies(materialPlan, combinedItems)
                if potential == NS.UNBOUNDED_CRAFTS then
                    setPotentialCount(row, potential)
                    layoutRow(row)
                    return
                elseif type(potential) == "number" and potential >= 0 then
                    if combinedCount ~= nil then potential = math.max(combinedCount, potential) end
                    local bankStatus = NS.GetBankSnapshotStatus and NS.GetBankSnapshotStatus()
                    local bagPotential = NS.CountCraftsWithVendorSupplies(materialPlan, carriedItems)
                    local estimated = bankStatus and bankStatus.state == "remembered" and
                        type(bagPotential) == "number" and potential > bagPotential
                    setPotentialCount(row, potential, estimated)
                    layoutRow(row)
                    return
                end
            elseif nativeCount ~= nil and NS.ReportIssue then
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
                NS.ReportIssue("count-disagreement", ("Écart de comptage pour la recette %d : BarbaCraft %d, client %d")
                    :format(recipeID, carriedCount, nativeCount))
            end
        end
    end

    NS.RestoreNativeCount(row)
    -- Unsupported/failed calculations leave Blizzard's own count untouched.
    layoutRow(row)
end

function NS.RefreshVisibleRows(refreshNative)
    local frame = ProfessionsFrame
    if not frame or not frame:IsVisible() then return end
    if not NS.HooksInstalled then NS.TryInstallHooks() end
    local recipeList = frame.CraftingPage and frame.CraftingPage.RecipeList
    local scrollBox = recipeList and recipeList.ScrollBox
    if not scrollBox or type(scrollBox.ForEachFrame) ~= "function" then return end

    if not scrollBox.__BarbaCraftScrollHooked and type(scrollBox.HookScript) == "function" then
        local lastScan = 0
        local callOK, hookInstalled = pcall(scrollBox.HookScript, scrollBox, "OnUpdate", function(box)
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
        if callOK and hookInstalled == true then
            scrollBox.__BarbaCraftScrollHooked = true
        else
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

