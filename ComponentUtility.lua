local _, NS = ...

local SCHEMA_VERSION = 1
local DIFFICULTY_ORDER = { orange = 1, yellow = 2, green = 3, gray = 4 }
local INDEX_CACHE

local function currentBuild()
    if type(GetBuildInfo) ~= "function" then return nil end
    local _, build = GetBuildInfo()
    return type(build) == "string" and build or type(build) == "number" and tostring(build) or nil
end

local function ensureStore()
    if type(BarbaCraftDB) ~= "table" then BarbaCraftDB = {} end
    local store = BarbaCraftDB.componentUtility
    local build = currentBuild()
    if type(store) ~= "table" or store.schemaVersion ~= SCHEMA_VERSION or store.build ~= build then
        store = { schemaVersion = SCHEMA_VERSION, build = build, professions = {} }
        BarbaCraftDB.componentUtility = store
    end
    store.professions = type(store.professions) == "table" and store.professions or {}
    return store
end

local function validPositiveInteger(value)
    return type(value) == "number" and value > 0 and value == math.floor(value)
end

local function normalizeRecipe(recipe, professionID, professionName)
    if type(recipe) ~= "table" or not validPositiveInteger(recipe.recipeID) or
        not validPositiveInteger(recipe.outputItemID) or type(recipe.reagents) ~= "table" then return nil end
    local reagents, seen = {}, {}
    for _, reagent in ipairs(recipe.reagents) do
        if type(reagent) ~= "table" or not validPositiveInteger(reagent.itemID) or
            not validPositiveInteger(reagent.quantity) then return nil end
        local key = tostring(reagent.itemID) .. ":" .. tostring(reagent.group or 1)
        if not seen[key] then
            seen[key] = true
            reagents[#reagents + 1] = { itemID = reagent.itemID, quantity = reagent.quantity, group = reagent.group or 1 }
        end
    end
    local difficulty = type(recipe.relativeDifficulty) == "string" and recipe.relativeDifficulty:lower() or nil
    if difficulty and not DIFFICULTY_ORDER[difficulty] then difficulty = nil end
    local copy = {
        recipeID = recipe.recipeID,
        outputItemID = recipe.outputItemID,
        name = type(recipe.name) == "string" and recipe.name or nil,
        professionID = professionID,
        professionName = professionName,
        professionIcon = recipe.professionIcon,
        learned = recipe.learned == true,
        canSkillUp = recipe.canSkillUp == true,
        relativeDifficulty = difficulty,
        skillRequired = validPositiveInteger(recipe.skillRequired) and recipe.skillRequired or nil,
        orangeAt = validPositiveInteger(recipe.orangeAt) and recipe.orangeAt or nil,
        yellowAt = validPositiveInteger(recipe.yellowAt) and recipe.yellowAt or nil,
        greenAt = validPositiveInteger(recipe.greenAt) and recipe.greenAt or nil,
        grayAt = validPositiveInteger(recipe.grayAt) and recipe.grayAt or nil,
        icon = recipe.icon,
        reagents = reagents,
    }
    return copy
end

function NS.StoreComponentUtilityProfession(professionID, professionName, skill, recipes, complete)
    if not validPositiveInteger(professionID) or type(recipes) ~= "table" then return false end
    local store = ensureStore()
    store.build = currentBuild()
    local normalized, seen = {}, {}
    for _, recipe in ipairs(recipes) do
        local copy = normalizeRecipe(recipe, professionID, professionName)
        if not copy or seen[copy.recipeID] then return false end
        seen[copy.recipeID] = true
        normalized[#normalized + 1] = copy
    end
    if #normalized == 0 or complete ~= true then return false end
    table.sort(normalized, function(a, b) return a.recipeID < b.recipeID end)
    store.professions[professionID] = {
        professionID = professionID,
        name = professionName,
        skill = validPositiveInteger(skill) and skill or nil,
        complete = true,
        scannedAt = type(time) == "function" and time() or nil,
        recipes = normalized,
    }
    INDEX_CACHE = nil
    return true
end

function NS.GetComponentUtilitySnapshot()
    local store = type(BarbaCraftDB) == "table" and BarbaCraftDB.componentUtility or nil
    if type(store) ~= "table" or store.schemaVersion ~= SCHEMA_VERSION or store.build ~= currentBuild() then
        return { build = currentBuild(), professions = {}, stale = type(store) == "table" }
    end
    return store
end

local function addDemand(demands, itemID, kind)
    itemID = tonumber(itemID)
    if not validPositiveInteger(itemID) then return end
    local kinds = demands[itemID] or {}
    kinds[kind] = true
    demands[itemID] = kinds
end

local function addNestedRequirement(value, demands, depth)
    if type(value) ~= "table" or depth > 12 then return end
    if validPositiveInteger(value.itemID) then
        addDemand(demands, value.itemID, "crate")
        return
    end
    for _, child in pairs(value) do addNestedRequirement(child, demands, depth + 1) end
end

local function buildIndex()
    if INDEX_CACHE then return INDEX_CACHE end
    local snapshot = NS.GetComponentUtilitySnapshot()
    local index = { byReagent = {}, byOutput = {}, demands = {}, professions = {}, progressionByProfession = {}, catalogComplete = false }
    local scanned, expected = 0, 0
    for professionID, profession in pairs(snapshot.professions or {}) do
        if type(profession) == "table" and profession.complete == true and type(profession.recipes) == "table" then
            scanned = scanned + 1
            index.professions[professionID] = profession
            for _, recipe in ipairs(profession.recipes) do
                local outputs = index.byOutput[recipe.outputItemID] or {}
                outputs[#outputs + 1] = recipe
                index.byOutput[recipe.outputItemID] = outputs
                for _, reagent in ipairs(recipe.reagents or {}) do
                    local uses = index.byReagent[reagent.itemID] or {}
                    uses[#uses + 1] = { recipe = recipe, quantity = reagent.quantity, group = reagent.group }
                    index.byReagent[reagent.itemID] = uses
                end
            end
        end
    end
    if C_TradeSkillUI and type(C_TradeSkillUI.GetAllProfessionTradeSkillLines) == "function" then
        local ok, lines = pcall(C_TradeSkillUI.GetAllProfessionTradeSkillLines)
        if ok and type(lines) == "table" then
            for _, id in ipairs(lines) do if validPositiveInteger(id) then expected = expected + 1 end end
        end
    end
    index.catalogComplete = expected > 0 and scanned >= expected

    local data = NS.RecipeDemandData or {}
    for itemID in pairs(data.classicQuestItems or {}) do addDemand(index.demands, itemID, "quest") end
    for _, productID in pairs(data.commissions or {}) do addDemand(index.demands, productID, "commission") end
    for _, record in pairs((NS.MerchantReputationData and NS.MerchantReputationData.recordsByItemID) or {}) do
        if type(record) == "table" and record.verified == true and record.requirementsVerified == true and
            record.category == "crates" and type(record.requirements) == "table" then
            addNestedRequirement(record.requirements, index.demands, 0)
        end
    end

    for professionID, profession in pairs(index.professions) do
        local neededItems, neededOutputs, queue, queued = {}, {}, {}, {}
        for _, recipe in ipairs(profession.recipes or {}) do
            if recipe.canSkillUp or (recipe.relativeDifficulty and recipe.relativeDifficulty ~= "gray") or not recipe.learned then
                if not queued[recipe.outputItemID] then
                    queued[recipe.outputItemID] = true
                    queue[#queue + 1] = recipe.outputItemID
                end
            end
        end
        local cursor = 1
        while cursor <= #queue do
            local outputID = queue[cursor]
            cursor = cursor + 1
            if not neededOutputs[outputID] then
                neededOutputs[outputID] = true
                for _, recipe in ipairs(index.byOutput[outputID] or {}) do
                    for _, reagent in ipairs(recipe.reagents or {}) do
                        neededItems[reagent.itemID] = true
                        if index.byOutput[reagent.itemID] and not queued[reagent.itemID] then
                            queued[reagent.itemID] = true
                            queue[#queue + 1] = reagent.itemID
                        end
                    end
                end
            end
        end
        index.progressionByProfession[professionID] = neededItems
    end

    -- If a crafted item is a verified quest, commission, or crate objective,
    -- its craftable components are also known uses. Missing graph edges never
    -- count as evidence that an item has no other use.
    local demandQueue, demandOutputs, demandCursor = {}, {}, 1
    for itemID in pairs(index.demands) do demandQueue[#demandQueue + 1] = itemID end
    while demandCursor <= #demandQueue do
        local outputID = demandQueue[demandCursor]
        demandCursor = demandCursor + 1
        if not demandOutputs[outputID] then
            demandOutputs[outputID] = true
            for _, recipe in ipairs(index.byOutput[outputID] or {}) do
                local kinds = index.demands[outputID] or {}
                for _, reagent in ipairs(recipe.reagents or {}) do
                    for kind in pairs(kinds) do
                        local baseKind = kind:gsub("_indirect$", "")
                        addDemand(index.demands, reagent.itemID, baseKind .. "_indirect")
                    end
                    if index.byOutput[reagent.itemID] then demandQueue[#demandQueue + 1] = reagent.itemID end
                end
            end
        end
    end
    INDEX_CACHE = index
    return index
end

function NS.InvalidateComponentUtilityIndex()
    INDEX_CACHE = nil
end

function NS.GetPracticedComponentUtilityProfessions()
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local indexes = { GetProfessions() }
    local practiced = {}
    for _, index in ipairs(indexes) do
        if type(index) == "number" then
            local values = { GetProfessionInfo(index) }
            local skillLine = values[7]
            if validPositiveInteger(skillLine) then practiced[skillLine] = true end
        end
    end
    return practiced
end

function NS.MergeComponentOrangeRanges(recipes)
    local ranges = {}
    for _, recipe in ipairs(recipes or {}) do
        local first = recipe.orangeAt
        local nextColor = recipe.yellowAt
        if validPositiveInteger(first) and validPositiveInteger(nextColor) and nextColor > first then
            ranges[#ranges + 1] = { first = first, last = nextColor - 1 }
        end
    end
    table.sort(ranges, function(a, b)
        if a.first ~= b.first then return a.first < b.first end
        return a.last < b.last
    end)
    local merged = {}
    for _, range in ipairs(ranges) do
        local last = merged[#merged]
        if last and range.first <= last.last + 1 then
            last.last = math.max(last.last, range.last)
        else
            merged[#merged + 1] = { first = range.first, last = range.last }
        end
    end
    return merged
end

function NS.GetComponentUtilityInfo(itemID, context)
    if not validPositiveInteger(itemID) then return nil end
    local index = buildIndex()
    local uses = index.byReagent[itemID] or {}
    local professions, professionSeen = {}, {}
    local usefulForProgression, learnedUse, professionUse = false, false, false
    context = type(context) == "table" and context or {}
    if context.practicedProfessions == nil then
        context.practicedProfessions = NS.GetPracticedComponentUtilityProfessions()
    end
    for _, use in ipairs(uses) do
        local recipe = use.recipe
        local key = tostring(recipe.professionID)
        if not professionSeen[key] then
            professionSeen[key] = true
            professions[#professions + 1] = {
                id = recipe.professionID,
                name = recipe.professionName,
                icon = recipe.professionIcon,
            }
        end
        if recipe.learned then learnedUse = true end
        local practiced = context.practicedProfessions and context.practicedProfessions[recipe.professionID] == true
        if practiced then
            professionUse = true
            if recipe.canSkillUp or (recipe.relativeDifficulty and recipe.relativeDifficulty ~= "gray") or not recipe.learned then usefulForProgression = true end
        end
    end
    for professionID, practiced in pairs(context.practicedProfessions or {}) do
        if practiced and index.progressionByProfession[professionID] and index.progressionByProfession[professionID][itemID] then
            usefulForProgression, professionUse = true, true
            break
        end
    end
    table.sort(professions, function(a, b) return (a.name or "") < (b.name or "") end)
    local demand = index.demands[itemID] or {}
    local state = "indeterminate"
    local identifiedDemand = next(demand) ~= nil
    if usefulForProgression or identifiedDemand then
        state = "useful"
    elseif index.catalogComplete and context.questCoverageComplete == true and
        context.commissionCoverageComplete == true and context.crateCoverageComplete == true and
        context.transmogCoverageComplete == true and context.indirectCoverageComplete == true and
        context.auctionSellable == true and context.questNeed == false and
        context.commissionNeed == false and context.crateNeed == false and
        context.uncollectedAppearance == false then
        state = "no_remaining_use_identified"
    end
    return {
        itemID = itemID,
        state = state,
        professions = professions,
        recipes = uses,
        demands = demand,
        learnedUse = learnedUse,
        professionUse = professionUse,
        usefulForProgression = usefulForProgression,
        identifiedDemand = identifiedDemand,
        catalogComplete = index.catalogComplete,
        stale = NS.GetComponentUtilitySnapshot().stale,
        canRecommendAuction = state == "no_remaining_use_identified",
        reason = state == "useful" and "Une utilisation est identifiée dans les données vérifiées." or
            state == "no_remaining_use_identified" and "Aucune utilité restante n’a été identifiée après une analyse complète." or
            "Les données disponibles ne suffisent pas à exclure une utilisation.",
    }
end

function NS.GetComponentUtilityScanStatus()
    local snapshot = NS.GetComponentUtilitySnapshot()
    local count, recipes = 0, 0
    for _, profession in pairs(snapshot.professions or {}) do
        if profession.complete then
            count = count + 1
            recipes = recipes + #(profession.recipes or {})
        end
    end
    return { professions = count, recipes = recipes, build = snapshot.build, stale = snapshot.stale }
end
