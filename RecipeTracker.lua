local _, NS = ...

-- Profession-only presentation extension. Native completion state, colors,
-- icons and ordinary quest objectives are never changed.
local hookedTracker

local function knownSourceCounts(itemID)
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    if type(bags) ~= "table" then return nil end

    local bagCount = bags[itemID] or 0
    if type(bagCount) ~= "number" or bagCount < 0 or bagCount ~= math.floor(bagCount) then return nil end

    local total = bagCount
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    if type(bank) == "table" then
        local bankCount = bank[itemID] or 0
        if type(bankCount) ~= "number" or bankCount < 0 or bankCount ~= math.floor(bankCount) then return nil end
        total = total + bankCount
    end
    -- Unknown or invalidated bank data is intentionally omitted.
    return total
end

local function combinedPlanCounts(materialPlan)
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    if type(bags) ~= "table" then return nil end

    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    return NS.CombineItemCountsForPlan and NS.CombineItemCountsForPlan(materialPlan, bags, bank)
end

local function replaceDisplayedCount(nativeText, total)
    local changed, substitutions = nativeText:gsub("(%d+)%s*/%s*(%d+)", function(_, required)
        return tostring(total) .. "/" .. required
    end, 1)
    if substitutions > 0 then return changed end
    return nativeText
end

local function fitsNativeHeight(region, text)
    if not region or type(region.GetStringHeight) ~= "function" or type(region.GetHeight) ~= "function" then return false end
    local originalHeight = region:GetStringHeight()
    local height = math.max(region:GetHeight() or 0, originalHeight or 0)
    region:SetText(text)
    local textHeight = region:GetStringHeight()
    return type(height) == "number" and type(textHeight) == "number" and textHeight <= height + 0.5
end

local function annotateRecipe(module, recipeID, isRecraft)
    if isRecraft or type(recipeID) ~= "number" or recipeID <= 0 then return end

    -- Reuse BarbaCraft's strict plan validator. Unsupported schematics stay native.
    local requiredByItem = NS.GetBagRecipePlan and NS.GetBagRecipePlan(recipeID)
    if type(requiredByItem) ~= "table" then return end
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then return end

    local schematicOK, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not schematicOK or type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then return end

    local block = module.GetExistingBlock and module:GetExistingBlock(recipeID)
    if not block or type(block.GetExistingLine) ~= "function" then return end

    -- Informational potential uses bags, reagent bag, verified personal bank,
    -- and only the explicitly whitelisted unlimited vendor supplies. It never
    -- changes Blizzard's objective completion state or the owned-item lines.
    local materialPlan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeID)
    local counts = materialPlan and combinedPlanCounts(materialPlan)
    local craftable = counts and NS.CountCraftsWithVendorSupplies and NS.CountCraftsWithVendorSupplies(materialPlan, counts)
    local craftableText
    if craftable == NS.UNBOUNDED_CRAFTS then
        craftableText = "∞"
    elseif type(craftable) == "number" then
        craftableText = tostring(craftable)
    end
    if craftableText and block.HeaderText and type(block.HeaderText.GetText) == "function" then
        local header = block.HeaderText
        local nativeHeader = header:GetText()
        if type(nativeHeader) == "string" and nativeHeader ~= "" then
            if not fitsNativeHeight(header, nativeHeader .. " [" .. craftableText .. "]") then
                header:SetText(nativeHeader)
            end
        end
    end

    -- Show the known total in the reagent line. Native checkmark and color remain
    -- calculated by Forever from immediately carried items.
    for slotIndex, slot in ipairs(schematic.reagentSlotSchematics) do
        if type(slot) == "table" and slot.required == true and type(slot.reagents) == "table" then
            local reagent = slot.reagents[1]
            local itemID = type(reagent) == "table" and reagent.itemID
            if type(itemID) == "number" and requiredByItem[itemID] then
                local total = knownSourceCounts(itemID)
                local line = block:GetExistingLine(slotIndex)
                local fontString = line and line.Text
                if total ~= nil and fontString and type(fontString.GetText) == "function" then
                    local nativeText = fontString:GetText()
                    if type(nativeText) == "string" and nativeText ~= "" then
                        local displayText = replaceDisplayedCount(nativeText, total)
                        if not fitsNativeHeight(fontString, displayText) then
                            fontString:SetText(nativeText)
                        end
                    end
                end
            end
        end
    end
end

function NS.TryInstallProfessionTrackerHook()
    if hookedTracker then return true end
    if type(hooksecurefunc) ~= "function" then return false end

    local tracker = ProfessionsRecipeTracker
    if type(tracker) ~= "table" or type(tracker.AddRecipe) ~= "function" or type(tracker.GetExistingBlock) ~= "function" then
        return false
    end

    local ok = pcall(hooksecurefunc, tracker, "AddRecipe", function(module, recipeID, isRecraft)
        local success = pcall(annotateRecipe, module, recipeID, isRecraft)
        if not success and NS.ReportIssue then
            NS.ReportIssue("recipe-tracker-render", "Le suivi des sources n'a pas pu être actualisé")
        end
    end)
    if not ok then
        if NS.ReportIssue then NS.ReportIssue("recipe-tracker-hook", "Le suivi natif des recettes n'a pas pu être accroché") end
        return false
    end

    hookedTracker = tracker
    return true
end

function NS.RefreshProfessionTracker()
    local tracker = ProfessionsRecipeTracker
    if tracker and type(tracker.MarkDirty) == "function" then
        pcall(tracker.MarkDirty, tracker)
    end
end
