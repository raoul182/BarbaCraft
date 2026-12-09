local _, NS = ...

local recipePlanCache = {}

local function isPositiveInteger(value)
    return type(value) == "number" and value == value and value > 0 and value < math.huge and value == math.floor(value)
end

local function hasEntries(value)
    return type(value) == "table" and next(value) ~= nil
end

function NS.GetBagRecipePlan(recipeID)
    if type(recipeID) ~= "number" or recipeID <= 0 then
        return nil
    end

    local cached = recipePlanCache[recipeID]
    if cached ~= nil then
        return cached ~= false and cached or nil
    end

    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
        return nil
    end

    local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not ok or type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then
        if NS.ReportIssue then NS.ReportIssue("recipe-schematic", "Schéma de recette indisponible") end
        return nil
    end

    local requiredByItem = {}
    local foundRequired = false

    for _, slot in ipairs(schematic.reagentSlotSchematics) do
        if type(slot) ~= "table" or type(slot.required) ~= "boolean" then
            return nil
        end
        if slot.required then
            foundRequired = true
            local reagentEnum = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
            local slotEnum = Enum and Enum.TradeskillSlotDataType and Enum.TradeskillSlotDataType.Reagent
            if reagentEnum == nil or slotEnum == nil or slot.reagentType ~= reagentEnum or slot.dataSlotType ~= slotEnum then
                recipePlanCache[recipeID] = false
                return nil
            end
            if hasEntries(slot.variableQuantities) then
                recipePlanCache[recipeID] = false
                return nil
            end
            if type(slot.reagents) ~= "table" or #slot.reagents ~= 1 then
                recipePlanCache[recipeID] = false
                return nil
            end
            if not isPositiveInteger(slot.quantityRequired) then
                recipePlanCache[recipeID] = false
                return nil
            end

            local reagent = slot.reagents[1]
            if type(reagent) ~= "table" or type(reagent.itemID) ~= "number" or reagent.itemID <= 0 or reagent.currencyID ~= nil then
                recipePlanCache[recipeID] = false
                return nil
            end

            requiredByItem[reagent.itemID] = (requiredByItem[reagent.itemID] or 0) + slot.quantityRequired
        end
    end

    if not foundRequired or next(requiredByItem) == nil then
        recipePlanCache[recipeID] = false
        return nil
    end

    recipePlanCache[recipeID] = requiredByItem
    return requiredByItem
end

function NS.GetNativeCraftableCount(recipeID)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetCraftableCount) ~= "function" then
        return nil
    end
    local ok, count = pcall(C_TradeSkillUI.GetCraftableCount, recipeID)
    if not ok or type(count) ~= "number" or count ~= count or count < 0 or count == math.huge then
        if NS.ReportIssue then NS.ReportIssue("native-count", "Compteur natif indisponible") end
        return nil
    end
    return math.floor(count)
end

function NS.CountCraftsFromItems(requiredByItem, itemCounts)
    if type(requiredByItem) ~= "table" or type(itemCounts) ~= "table" then
        return nil
    end
    local possible = math.huge
    for itemID, quantityRequired in pairs(requiredByItem) do
        if not isPositiveInteger(quantityRequired) then
            return nil
        end
        local owned = itemCounts[itemID] or 0
        if type(owned) ~= "number" or owned < 0 then
            return nil
        end
        possible = math.min(possible, math.floor(owned / quantityRequired))
    end
    if possible == math.huge then
        return nil
    end
    return possible
end

