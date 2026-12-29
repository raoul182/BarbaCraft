local _, NS = ...

local scanner = CreateFrame("Frame")
local active
local scanGeneration = 0
local batchSize = 32
local scanStartPending, forcePending, diagnosticPending
local scheduleGeneration = 0

local function valueName(enumTable, value)
    if type(value) == "string" then return value:lower() end
    if type(enumTable) ~= "table" then return nil end
    for name, enumValue in pairs(enumTable) do
        if enumValue == value and type(name) == "string" then
            local normalized = name:lower():gsub("difficulty", "")
            if normalized == "trivial" then normalized = "gray" end
            if normalized == "medium" then normalized = "yellow" end
            if normalized == "easy" then normalized = "green" end
            if normalized == "optimal" then normalized = "orange" end
            if normalized == "orange" or normalized == "yellow" or normalized == "green" or normalized == "gray" then
                return normalized
            end
        end
    end
    return nil
end

local function knownOutputQuantity(info, schematic)
    local function firstValid(...)
        for index = 1, select("#", ...) do
            local quantity = select(index, ...)
            if type(quantity) == "number" and quantity > 0 and quantity == math.floor(quantity) then return quantity end
        end
    end
    return firstValid(info.quantityProduced, info.outputQuantity, info.quantityMin,
        schematic.quantityMin, schematic.quantityProduced, schematic.outputQuantity)
end

local function currentProfession()
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetBaseProfessionInfo) ~= "function" then return nil end
    local ok, info = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
    if not ok or type(info) ~= "table" then return nil end
    -- In Forever, ProfessionInfo.profession is Enum.Profession (e.g. 2 for
    -- Leatherworking), while professionID is the stable TradeSkillLineID
    -- (165). Treating the enum as a skill-line ID creates an artificial
    -- profession bucket and overwrites correctly catalogued recipe ownership.
    local professionID = info.professionID or info.skillLineID
    if not professionID and type(info.profession) == "number" and
        type(C_TradeSkillUI.GetProfessionSkillLineID) == "function" then
        local lineOK, skillLineID = pcall(C_TradeSkillUI.GetProfessionSkillLineID, info.profession)
        if lineOK then professionID = skillLineID end
    end
    if type(professionID) ~= "number" or professionID <= 0 then return nil end
    local name = info.professionName or info.name
    if (type(name) ~= "string" or name == "") and type(C_TradeSkillUI.GetTradeSkillDisplayName) == "function" then
        local nameOK, displayName = pcall(C_TradeSkillUI.GetTradeSkillDisplayName, professionID)
        if nameOK and type(displayName) == "string" then name = displayName end
    end
    local icon
    if type(C_TradeSkillUI.GetTradeSkillTexture) == "function" then
        local iconOK, texture = pcall(C_TradeSkillUI.GetTradeSkillTexture, professionID)
        if iconOK then icon = texture end
    end
    return professionID, name, info.skillLevel, info.maxSkillLevel, icon
end

local function recipeRecord(recipeID, professionID, professionName, professionIcon)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" or
        type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then return nil end
    local infoOK, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    local schematicOK, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not infoOK or type(info) ~= "table" or not schematicOK or type(schematic) ~= "table" or
        type(schematic.reagentSlotSchematics) ~= "table" then return nil end
    local outputID = info.outputItemID or schematic.outputItemID
    if type(outputID) ~= "number" or outputID <= 0 then return nil end
    local outputQuantity = knownOutputQuantity(info, schematic)
    local reagents = {}
    for slotIndex, slot in ipairs(schematic.reagentSlotSchematics) do
        if type(slot) ~= "table" or type(slot.reagents) ~= "table" then return nil end
        if #slot.reagents == 0 then
            if slot.required == true then return nil end
        else
            local quantity = slot.quantityRequired
            if type(quantity) ~= "number" or quantity <= 0 then return nil end
            for _, reagent in ipairs(slot.reagents) do
                if type(reagent) ~= "table" or type(reagent.itemID) ~= "number" or reagent.itemID <= 0 then return nil end
                reagents[#reagents + 1] = { itemID = reagent.itemID, quantity = quantity, group = slotIndex }
            end
        end
    end
    local difficulty = valueName(Enum and Enum.TradeskillRelativeDifficulty, info.relativeDifficulty)
    local learned, canSkillUp
    if type(info.learned) == "boolean" then learned = info.learned end
    if type(info.canSkillUp) == "boolean" then canSkillUp = info.canSkillUp end
    return {
        recipeID = recipeID,
        outputItemID = outputID,
        outputQuantity = outputQuantity,
        name = info.name or schematic.name,
        professionID = professionID,
        professionName = professionName,
        professionIcon = professionIcon,
        learned = learned,
        canSkillUp = canSkillUp,
        relativeDifficulty = difficulty,
        skillRequired = info.skillRequired,
        orangeAt = info.orangeAt,
        yellowAt = info.yellowAt,
        greenAt = info.greenAt,
        grayAt = info.maxTrivialLevel,
        icon = info.icon or schematic.icon,
        reagents = reagents,
    }
end

local function stepScan(generation)
    if not active or generation ~= scanGeneration then return end
    local stop = math.min(#active.ids, active.index + batchSize - 1)
    for i = active.index, stop do
        local recipe = recipeRecord(active.ids[i], active.professionID, active.name, active.icon)
        if not recipe then
            active.failures = active.failures + 1
        else
            active.recipes[#active.recipes + 1] = recipe
        end
    end
    active.index = stop + 1
    if active.index <= #active.ids then
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(0, function() stepScan(generation) end)
        else
            stepScan(generation)
        end
        return
    end

    local expectedCount = #active.ids
    local good = expectedCount > 0 and active.failures == 0 and #active.recipes == expectedCount
    if good and NS.RegisterObservedMerchantRecipes then
        NS.RegisterObservedMerchantRecipes(active.recipes)
    end
    local stored = good and NS.StoreComponentUtilityProfession(active.professionID, active.name,
        active.skill, active.recipes, true, active.skillCap) == true or false
    if NS.InvalidateComponentUtilityIndex then NS.InvalidateComponentUtilityIndex() end
    if NS.RefreshOpenComponentUtilityDetail then NS.RefreshOpenComponentUtilityDetail() end
    if active.diagnostic and stored then
        local status = NS.GetComponentUtilityScanStatus()
        print(("BarbaCraft : %s — %d recettes observées, %d apprises; relevé enregistré (%d métiers, %d recettes enregistrées).")
            :format(active.name or "Profession", expectedCount, status.learnedRecipes or 0,
                status.professions, status.recipes))
    elseif active.diagnostic then
        print(("BarbaCraft : index %s incomplet (%d/%d recettes lisibles); aucune conclusion de revente ne sera tirée.")
            :format(active.name or "de la profession", #active.recipes, expectedCount))
        if good and not stored then
            print("BarbaCraft : le relevé complet n'a pas été enregistré; l'ancien relevé est conservé.")
        end
    end
    active = nil
end

local function beginScan(force, diagnostic)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetAllRecipeIDs) ~= "function" then return false end
    local professionID, name, skill, skillCap, icon = currentProfession()
    if not professionID then return false end
    local ok, recipeIDs = pcall(C_TradeSkillUI.GetAllRecipeIDs)
    if not ok or type(recipeIDs) ~= "table" or #recipeIDs == 0 then return false end
    local recipes = NS.GetComponentUtilitySnapshot().professions[professionID]
    local uniqueIDs, seenIDs = {}, {}
    for _, recipeID in ipairs(recipeIDs) do
        if type(recipeID) ~= "number" or recipeID <= 0 or recipeID ~= math.floor(recipeID) then return false end
        if not seenIDs[recipeID] then
            seenIDs[recipeID] = true
            uniqueIDs[#uniqueIDs + 1] = recipeID
        end
    end
    if #uniqueIDs == 0 then return false end
    if not force and recipes and recipes.complete and #recipes.recipes == #uniqueIDs then
        local same = true
        local storedIDs = {}
        for _, record in ipairs(recipes.recipes) do storedIDs[record.recipeID] = true end
        for _, recipeID in ipairs(uniqueIDs) do
            if not storedIDs[recipeID] then same = false; break end
        end
        if same then
            if NS.RegisterObservedMerchantRecipes then
                NS.RegisterObservedMerchantRecipes(recipes.recipes)
            end
            return false
        end
    end
    scanGeneration = scanGeneration + 1
    active = {
        professionID = professionID, name = name, skill = skill, skillCap = skillCap, icon = icon,
        ids = uniqueIDs, index = 1, recipes = {}, failures = 0, diagnostic = diagnostic == true,
    }
    stepScan(scanGeneration)
    return true
end

local function scheduleScan(force, diagnostic)
    forcePending = forcePending or force == true
    diagnosticPending = diagnosticPending or diagnostic == true
    if scanStartPending then return end
    scanStartPending = true
    scheduleGeneration = scheduleGeneration + 1
    local generation = scheduleGeneration
    local function run()
        if generation ~= scheduleGeneration then return end
        scanStartPending = false
        local shouldForce = forcePending
        local shouldDiagnose = diagnosticPending
        forcePending = false
        diagnosticPending = false
        if not active then beginScan(shouldForce, shouldDiagnose) end
    end
    if C_Timer and type(C_Timer.After) == "function" then C_Timer.After(0, run) else run() end
end

scanner:RegisterEvent("TRADE_SKILL_SHOW")
scanner:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
scanner:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
scanner:RegisterEvent("TRADE_SKILL_CLOSE")
scanner:RegisterEvent("SKILL_LINES_CHANGED")
scanner:RegisterEvent("NEW_RECIPE_LEARNED")
scanner:SetScript("OnEvent", function(_, event)
    if event == "TRADE_SKILL_CLOSE" then
        scanGeneration = scanGeneration + 1
        active = nil
        scheduleGeneration = scheduleGeneration + 1
        scanStartPending, forcePending, diagnosticPending = false, false, false
    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or
        event == "TRADE_SKILL_DATA_SOURCE_CHANGED" or event == "SKILL_LINES_CHANGED" or event == "NEW_RECIPE_LEARNED" then
        local force = event == "SKILL_LINES_CHANGED" or event == "NEW_RECIPE_LEARNED"
        scheduleScan(force, false)
    end
end)

SLASH_BCUTILITY1 = "/bcutility"
SlashCmdList = SlashCmdList or {}
SlashCmdList.BCUTILITY = function(command)
    local status = NS.GetComponentUtilityScanStatus and NS.GetComponentUtilityScanStatus() or { professions = 0, recipes = 0 }
    command = type(command) == "string" and command:lower():match("^%s*(.-)%s*$") or ""
    if command == "status" or command == "" then
        print(("BarbaCraft : index du build %s — %d métiers, %d recettes enregistrées (%d apprises). Ouvrez une fenêtre de métier pour compléter le relevé.")
            :format(status.build or "inconnu", status.professions, status.recipes, status.learnedRecipes or 0))
    elseif command == "scan" then
        if not beginScan(true, true) then print("BarbaCraft : ouvrez d’abord la fenêtre d’une profession prise en charge.") end
    else
        print("BarbaCraft : commandes disponibles : /bcutility status | scan.")
    end
end
