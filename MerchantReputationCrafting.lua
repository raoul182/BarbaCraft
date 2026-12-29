local _, NS = ...

local MAX_BRANCHES = 256
local MAX_DEPTH = 24
local recipesByOutput = {}
local observedRecipeIDs = {}
local recipeObservationState = {}
local solveItem

local function validInteger(value, minimum)
    return type(value) == "number" and value == value and value < math.huge and
        value >= minimum and value == math.floor(value)
end

-- Resolve a commission only through verified numeric relationships. A known
-- requested item remains useful when the recipe is absent or ambiguous; in
-- that case its crafting components deliberately stay unknown.
function NS.ResolveMerchantRequestedRecipe(record)
    if type(record) ~= "table" or record.category ~= "orders" or
        (record.verified ~= true and record.candidate ~= true) or record.sealedEnvelope == true or
        record.variant == "sealed_commission_envelope" or not validInteger(record.itemID, 1) then
        return nil, "commission_unverified"
    end
    local indexes = NS.GetVerifiedDirectRecipeDemands and NS.GetVerifiedDirectRecipeDemands()
    local byProduct = indexes and indexes.commission
    if type(byProduct) ~= "table" then return nil, "direct_demand_data_unavailable" end
    local products = {}
    for productID, relations in pairs(byProduct) do
        if validInteger(productID, 1) and type(relations) == "table" then
            for _, relation in ipairs(relations) do
                if type(relation) == "table" and relation.commissionItemID == record.itemID and
                    relation.confidence == "direct" and validInteger(relation.quantity, 1) then
                    local known = products[productID]
                    if known and known.quantity ~= relation.quantity then
                        return nil, "demand_quantity_ambiguous"
                    end
                    products[productID] = { quantity = relation.quantity }
                end
            end
        end
    end
    local productID, demand
    for id, value in pairs(products) do
        if productID then return nil, "requested_item_ambiguous" end
        productID, demand = id, value
    end
    if not productID then return nil, "requested_item_unknown" end

    local catalog = NS.RecipeCatalog and NS.RecipeCatalog.professions
    local matches = {}
    if type(catalog) == "table" then
        for professionID, profession in pairs(catalog) do
            for recipeID, recipe in pairs(type(profession) == "table" and profession.recipes or {}) do
                if type(recipe) == "table" and recipe.outputItemID == productID and
                    recipe.outputStatus == "verified" and validInteger(recipeID, 1) then
                    matches[#matches + 1] = { professionID = professionID, recipeID = recipeID, recipe = recipe }
                end
            end
        end
    end
    local explicit = record.requestedRecipe
    if type(explicit) == "table" then
        local selected
        for _, match in ipairs(matches) do
            if match.recipeID == explicit.recipeID and match.professionID == explicit.professionID then
                if selected then return { itemID = productID, quantity = demand.quantity }, "recipe_ambiguous" end
                selected = match
            end
        end
        if selected then
            return { itemID = productID, quantity = demand.quantity, professionID = selected.professionID,
                recipeID = selected.recipeID, recipe = selected.recipe }, "verified"
        end
        return { itemID = productID, quantity = demand.quantity }, "recipe_reference_unverified"
    end
    if #matches == 1 then
        local match = matches[1]
        return { itemID = productID, quantity = demand.quantity, professionID = match.professionID,
            recipeID = match.recipeID, recipe = match.recipe }, "verified"
    end
    return { itemID = productID, quantity = demand.quantity }, #matches == 0 and "recipe_unknown" or "recipe_ambiguous"
end

local function validGroups(groups)
    if type(groups) ~= "table" or #groups == 0 then return false end
    for _, group in ipairs(groups) do
        if type(group) ~= "table" or type(group.alternatives) ~= "table" or #group.alternatives == 0 then return false end
        for _, bundle in ipairs(group.alternatives) do
            if type(bundle) ~= "table" or #bundle == 0 then return false end
            for _, ingredient in ipairs(bundle) do
                if type(ingredient) ~= "table" or not validInteger(ingredient.itemID, 1) or
                    not validInteger(ingredient.quantity, 1) then return false end
            end
        end
    end
    return true
end

local function copyState(state)
    local copy = { counts = {}, bought = {}, crafts = {} }
    for key, value in pairs(state.counts) do copy.counts[key] = value end
    for key, value in pairs(state.bought) do copy.bought[key] = value end
    for key, value in pairs(state.crafts) do copy.crafts[key] = value end
    return copy
end

local function multiplyGroups(groups, multiplier)
    local result = {}
    for index, group in ipairs(groups or {}) do
        result[index] = { alternatives = {} }
        for alternativeIndex, bundle in ipairs(group.alternatives or {}) do
            result[index].alternatives[alternativeIndex] = {}
            for ingredientIndex, ingredient in ipairs(bundle) do
                result[index].alternatives[alternativeIndex][ingredientIndex] = {
                    itemID = ingredient.itemID,
                    quantity = ingredient.quantity * multiplier,
                }
            end
        end
    end
    return result
end

local function solveGroups(groups, index, state, recipes, allowCraft, allowVendor, path, budget, depth)
    if budget.left <= 0 or depth > MAX_DEPTH then return {}, true end
    if index > #groups then return { state }, false end
    local group = groups[index]
    if type(group) ~= "table" or type(group.alternatives) ~= "table" or #group.alternatives == 0 then
        return {}, false
    end
    local results, uncertain = {}, false
    for _, bundle in ipairs(group.alternatives) do
        if type(bundle) == "table" and #bundle > 0 then
            local partial = { state }
            for _, ingredient in ipairs(bundle) do
                if type(ingredient) ~= "table" or not validInteger(ingredient.itemID, 1) or
                    not validInteger(ingredient.quantity, 1) then
                    partial = {}
                    break
                end
                local nextPartial = {}
                for _, current in ipairs(partial) do
                    local fulfilled, wasUncertain = solveItem(ingredient.itemID, ingredient.quantity,
                        current, recipes, allowCraft, allowVendor, path, budget, depth + 1)
                    uncertain = uncertain or wasUncertain
                    for _, candidate in ipairs(fulfilled) do nextPartial[#nextPartial + 1] = candidate end
                end
                partial = nextPartial
                if #partial == 0 then break end
            end
            for _, candidate in ipairs(partial) do
                local rest, wasUncertain = solveGroups(groups, index + 1, candidate,
                    recipes, allowCraft, allowVendor, path, budget, depth + 1)
                uncertain = uncertain or wasUncertain
                for _, solved in ipairs(rest) do results[#results + 1] = solved end
            end
        end
        if #results > 0 and not budget.allRoutes then break end
    end
    return results, uncertain
end

solveItem = function(itemID, quantity, state, recipes, allowCraft, allowVendor, path, budget, depth)
    budget.left = budget.left - 1
    if budget.left < 0 or depth > MAX_DEPTH then return {}, true end
    local nextState = copyState(state)
    local available = nextState.counts[itemID] or 0
    local used = math.min(available, quantity)
    nextState.counts[itemID] = available - used
    local missing = quantity - used
    if missing == 0 then return { nextState }, false end

    if allowVendor and NS.GetVendorSupply then
        local supply = NS.GetVendorSupply(itemID)
        if type(supply) == "table" and supply.verified == true and supply.ordinary == true and supply.stock == "unlimited" then
            nextState.bought[itemID] = (nextState.bought[itemID] or 0) + missing
            return { nextState }, false
        end
    end

    local candidates = recipes[itemID] or {}
    local results, uncertain = {}, false
    if allowCraft and not path[itemID] then
        for _, recipe in ipairs(candidates) do
            if recipe.verified == true and recipe.learned == true and
                validInteger(recipe.outputQuantity, 1) and type(recipe.requirements) == "table" and
                #recipe.requirements > 0 then
                local crafts = math.ceil(missing / recipe.outputQuantity)
                local branchPath = {}
                for key, value in pairs(path) do branchPath[key] = value end
                branchPath[itemID] = true
                local requirements = multiplyGroups(recipe.requirements, crafts)
                local solved, wasUncertain = solveGroups(requirements, 1, nextState,
                    recipes, allowCraft, allowVendor, branchPath, budget, depth + 1)
                uncertain = uncertain or wasUncertain
                for _, outputState in ipairs(solved) do
                    outputState.counts[itemID] = (outputState.counts[itemID] or 0) + crafts * recipe.outputQuantity
                    outputState.counts[itemID] = outputState.counts[itemID] - missing
                    outputState.crafts[itemID] = (outputState.crafts[itemID] or 0) + crafts
                    results[#results + 1] = outputState
                end
                if #results > 0 and not budget.allRoutes then break end
            else
                uncertain = true
            end
        end
    elseif allowCraft and path[itemID] then
        uncertain = true
    end
    if #results > 0 then return results, uncertain end
    return {}, true
end

local function solve(record, deliveries, counts, recipes, allowCraft, allowVendor, mixed)
    if not validGroups(record.requirements) then return nil, true end
    local requirements = multiplyGroups(record.requirements, deliveries)
    if mixed then
        requirements = {}
        for _, group in ipairs(record.requirements) do
            if #group.alternatives == 1 then
                requirements[#requirements + 1] = multiplyGroups({ group }, deliveries)[1]
            else
                if deliveries > MAX_DEPTH then return nil, true end
                for _ = 1, deliveries do requirements[#requirements + 1] = group end
            end
        end
    end
    local budget = { left = MAX_BRANCHES, allRoutes = mixed }
    local initial = { counts = {}, bought = {}, crafts = {} }
    for itemID, count in pairs(counts or {}) do
        if not validInteger(itemID, 1) or not validInteger(count, 0) then return nil, true end
        initial.counts[itemID] = count
    end
    local results, uncertain = solveGroups(requirements, 1, initial, recipes,
        allowCraft, allowVendor, {}, budget, 0)
    return results[1], uncertain or budget.left <= 0
end

local function maxFeasible(record, upper, counts, recipes, allowCraft, allowVendor, mixed)
    local low, high, lastPlan = 0, upper, nil
    while low < high do
        local middle = math.floor((low + high + 1) / 2)
        local plan = solve(record, middle, counts, recipes, allowCraft, allowVendor, mixed)
        if plan then low, lastPlan = middle, plan else high = middle - 1 end
    end
    if low > 0 then lastPlan = solve(record, low, counts, recipes, allowCraft, allowVendor, mixed) end
    return low, lastPlan
end

-- Each copy reserves one bundle per group. Distribute copies over complete
-- alternatives and share the same stock across all groups.
local function maximumFromStock(groups, upper, stock)
    if #groups == 1 then
        local usedItems, total, disjoint = {}, 0, true
        for _, bundle in ipairs(groups[1].alternatives) do
            local item = bundle[1]
            if #bundle ~= 1 or usedItems[item.itemID] then disjoint = false; break end
            usedItems[item.itemID] = true
            total = total + math.floor((stock[item.itemID] or 0) / item.quantity)
        end
        if disjoint then return math.min(upper, total) end
    end
    local normalized = {}
    for groupIndex, group in ipairs(groups) do
        local alternatives = {}
        normalized[groupIndex] = alternatives
        for index, bundle in ipairs(group.alternatives) do
            local needs = {}
            for _, item in ipairs(bundle) do
                needs[item.itemID] = (needs[item.itemID] or 0) + item.quantity
            end
            alternatives[index] = needs
        end
    end
    local function canAllocate(total)
        local function visit(groupIndex, index, remaining)
            if groupIndex > #normalized then return true end
            if remaining == 0 then return visit(groupIndex + 1, 1, total) end
            local alternatives = normalized[groupIndex]
            local bundle = alternatives[index]
            if not bundle then return false end
            local maximum = remaining
            for id, quantity in pairs(bundle) do
                maximum = math.min(maximum, math.floor((stock[id] or 0) / quantity))
            end
            local minimum = index == #alternatives and remaining or 0
            for copies = maximum, minimum, -1 do
                for id, quantity in pairs(bundle) do stock[id] = (stock[id] or 0) - copies * quantity end
                local found = visit(groupIndex, index + 1, remaining - copies)
                for id, quantity in pairs(bundle) do stock[id] = stock[id] + copies * quantity end
                if found then return true end
            end
            return false
        end
        return visit(1, 1, total)
    end
    local low, high = 0, upper
    while low < high do
        local middle = math.floor((low + high + 1) / 2)
        if canAllocate(middle) then low = middle else high = middle - 1 end
    end
    return low
end

local function getPlanningRecord(record)
    if type(record) ~= "table" then return nil, "commission_unverified" end
    if record.requirementsVerified == true and validGroups(record.requirements) then
        return record, "verified"
    end
    local demand, state = NS.ResolveMerchantRequestedRecipe and NS.ResolveMerchantRequestedRecipe(record)
    if type(demand) ~= "table" or not validInteger(demand.itemID, 1) or
        not validInteger(demand.quantity, 1) then
        return nil, state or "requested_item_unknown"
    end
    local effective = {}
    for key, value in pairs(record) do effective[key] = value end
    effective.requirementsVerified = true
    effective.requirementSource = "Demande directe vérifiée dans VerifiedRecipeDemands"
    effective.requirements = { { alternatives = {
        { { itemID = demand.itemID, quantity = demand.quantity } },
    } } }
    if state == "verified" and validInteger(demand.recipeID, 1) and validInteger(demand.professionID, 1) then
        effective.requestedRecipe = { recipeID = demand.recipeID, professionID = demand.professionID }
    else
        effective.requestedRecipe = nil
    end
    effective.resolvedDemandItemID = demand.itemID
    effective.resolvedDemandQuantity = demand.quantity
    effective.demandResolution = state
    return effective, state, demand
end

NS.GetMerchantPlanningRecord = getPlanningRecord

function NS.GetMerchantPreparationCount(record, ownedCount, bags, bank)
    if type(record) ~= "table" or (record.verified ~= true and record.candidate ~= true) or
        not validInteger(ownedCount, 1) then return nil end
    local planningRecord, planningState = getPlanningRecord(record)
    if not planningRecord or planningRecord.requirementsVerified ~= true or
        not validGroups(planningRecord.requirements) then return nil, planningState end
    local stock = {}
    for _, source in pairs({ bags, bank }) do
        for id, quantity in pairs(source) do
            if not validInteger(id, 1) or not validInteger(quantity, 0) then return nil end
            stock[id] = (stock[id] or 0) + quantity
        end
    end
    local direct = maximumFromStock(planningRecord.requirements, ownedCount, stock)
    if planningRecord.category ~= "orders" or direct == ownedCount then
        if direct == 0 and (bags == nil or bank == nil) then return nil end
        return direct
    end
    -- Only a plan using verified stocks and observed learned recipes can
    -- raise the displayed minimum. Vendor purchases are not in stock.
    local crafted = maxFeasible(planningRecord, ownedCount, stock, recipesByOutput, true, false, true)
    local proven = math.max(direct, crafted)
    if proven > 0 then return proven end
    if type(planningRecord.requestedRecipe) == "table" and validInteger(planningRecord.requestedRecipe.recipeID, 1) and
        not observedRecipeIDs[planningRecord.requestedRecipe.recipeID] then
        local state = recipeObservationState[planningRecord.requestedRecipe.recipeID]
        if state == "unlearned" then return nil, "recipe_unlearned" end
        if state == "unavailable" then return nil, "recipe_data_unavailable" end
        return nil, "recipe_knowledge"
    end
    return nil, "components"
end

function NS.RegisterMerchantKnownRecipe(recipe)
    if type(recipe) ~= "table" or recipe.verified ~= true or recipe.learned ~= true or
        not validInteger(recipe.recipeID, 1) or not validInteger(recipe.outputItemID, 1) or
        not validInteger(recipe.outputQuantity, 1) or type(recipe.requirements) ~= "table" or
        #recipe.requirements == 0 or not validGroups(recipe.requirements) then return false end
    local list = recipesByOutput[recipe.outputItemID] or {}
    for _, existing in ipairs(list) do
        if existing.recipeID == recipe.recipeID then return true end
    end
    list[#list + 1] = recipe
    recipesByOutput[recipe.outputItemID] = list
    observedRecipeIDs[recipe.recipeID] = true
    recipeObservationState[recipe.recipeID] = "learned"
    return true
end

-- A complete native profession scan is a stronger source than the currently
-- visible rows. Import only explicitly learned recipes with exact output and
-- fully specified reagent slots; incomplete records remain unknown.
function NS.RegisterObservedMerchantRecipes(recipeRecords)
    if type(recipeRecords) ~= "table" then return 0 end
    local registered = 0
    for _, record in ipairs(recipeRecords) do
        if type(record) == "table" and record.learned == true and
            validInteger(record.recipeID, 1) and validInteger(record.outputItemID, 1) and
            validInteger(record.outputQuantity, 1) and type(record.reagents) == "table" and
            #record.reagents > 0 then
            local grouped = {}
            local complete = true
            for _, reagent in ipairs(record.reagents) do
                if type(reagent) ~= "table" or not validInteger(reagent.itemID, 1) or
                    not validInteger(reagent.quantity, 1) or not validInteger(reagent.group, 1) then
                    complete = false
                    break
                end
                local slot = grouped[reagent.group]
                if not slot then
                    slot = { alternatives = {} }
                    grouped[reagent.group] = slot
                end
                slot.alternatives[#slot.alternatives + 1] = { { itemID = reagent.itemID, quantity = reagent.quantity } }
            end
            if complete then
                local requirements = {}
                for _, groupID in ipairs((function()
                    local ids = {}
                    for id in pairs(grouped) do ids[#ids + 1] = id end
                    table.sort(ids)
                    return ids
                end)()) do
                    requirements[#requirements + 1] = grouped[groupID]
                end
                if #requirements > 0 and NS.RegisterMerchantKnownRecipe({
                    recipeID = record.recipeID,
                    outputItemID = record.outputItemID,
                    outputQuantity = record.outputQuantity,
                    requirements = requirements,
                    learned = true,
                    verified = true,
                    provenance = "complete character profession scan and exact native recipe schematic",
                }) then
                    registered = registered + 1
                end
            end
        end
    end
    return registered
end

-- Learn only from recipe rows actually exposed by the client, and only when
-- every required field is present. This catalog is intentionally incomplete.
function NS.ObserveMerchantRecipe(recipeID)
    if not validInteger(recipeID, 1) or observedRecipeIDs[recipeID] then return false end
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" or
        type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
        recipeObservationState[recipeID] = "unavailable"
        return false
    end
    local infoOK, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
    if not infoOK then
        recipeObservationState[recipeID] = "unavailable"
        if NS.ReportIssue then NS.ReportIssue("merchant-recipe-info", "Les informations d'une recette observée sont indisponibles") end
        return false
    end
    if type(info) ~= "table" then recipeObservationState[recipeID] = "unavailable"; return false end
    local learned = info.learned
    if learned == nil then learned = info.isLearned end
    if learned == false then recipeObservationState[recipeID] = "unlearned"; return false end
    if learned ~= true then recipeObservationState[recipeID] = "indeterminate"; return false end
    recipeObservationState[recipeID] = "unavailable"
    local schematicOK, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not schematicOK then
        if NS.ReportIssue then NS.ReportIssue("merchant-recipe-schematic", "Le schéma d'une recette observée est indisponible") end
        return false
    end
    if type(schematic) ~= "table" then return false end
    local outputID = info.outputItemID or schematic.outputItemID
    local outputQuantity
    local candidates = function() return info.quantityProduced, info.outputQuantity, info.quantityMin,
        schematic.quantityMin, schematic.quantityProduced, schematic.outputQuantity end
    for index = 1, select("#", candidates()) do
        local quantity = select(index, candidates())
        if validInteger(quantity, 1) then outputQuantity = quantity; break end
    end
    local plan = NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(recipeID)
    if not validInteger(outputID, 1) or not validInteger(outputQuantity, 1) or type(plan) ~= "table" then return false end
    local requirements = {}
    for _, slot in ipairs(plan) do
        local alternatives = {}
        for _, itemID in ipairs(slot.itemIDs or {}) do
            alternatives[#alternatives + 1] = { { itemID = itemID, quantity = slot.quantity } }
        end
        if #alternatives == 0 then return false end
        requirements[#requirements + 1] = { alternatives = alternatives }
    end
    return NS.RegisterMerchantKnownRecipe({
        recipeID = recipeID, outputItemID = outputID, outputQuantity = outputQuantity,
        requirements = requirements, learned = true, verified = true,
        provenance = "observed learned Forever profession recipe row and complete schematic",
    })
end

function NS.GetMerchantRecipeObservationState(recipeID)
    return recipeObservationState[recipeID]
end

function NS.GetObservedMerchantRecipeCount()
    local count = 0
    for _ in pairs(observedRecipeIDs) do count = count + 1 end
    return count
end

function NS.EvaluateMerchantRequirementsWithCrafting(record, ownedCount, bagCounts, bankCounts)
    local unknown = NS.MerchantDeliveryState.UNKNOWN
    if type(record) ~= "table" or (record.verified ~= true and record.candidate ~= true) or
        not validInteger(ownedCount, 0) then
        return { state = unknown, potentialCount = nil }
    end

    if record.deliveryMode == "sealed_crate" and record.filledState == "sealed" and
        record.filledStateVerified == true then
        local inBags = type(bagCounts) == "table" and (bagCounts[record.itemID] or 0) or nil
        if inBags ~= nil and not validInteger(inBags, 0) then return { state = unknown, potentialCount = nil } end
        local inBank = type(bankCounts) == "table" and (bankCounts[record.itemID] or 0) or nil
        if inBank ~= nil and not validInteger(inBank, 0) then return { state = unknown, potentialCount = nil } end

        -- Ownership is a material fact for a sealed crate: it is already
        -- filled. A known bag or verified-bank count contributes to physical
        -- potential; a missing source remains unknown and makes the count a
        -- lower bound. Only a known bag snapshot can establish immediacy.
        local observed = (inBags or 0) + (inBank or 0)
        local potential = math.min(ownedCount, observed)
        local immediate = inBags ~= nil and math.min(ownedCount, inBags) or nil
        local countIsLowerBound = inBags == nil or inBank == nil
        if record.deliveryRestrictionsVerified ~= true then
            return { state = unknown, potentialCount = nil, materialPotentialCount = potential,
                materialPotentialIsLowerBound = countIsLowerBound, observedInBags = inBags,
                observedInBank = inBank, deliveryRestrictionsUnknown = true,
                filledState = "sealed", filledStateVerified = true }
        end

        local cap = record.deliveryCap
        if cap ~= nil and not validInteger(cap, 0) then return { state = unknown, potentialCount = nil } end
        if cap ~= nil then
            potential = math.min(potential, cap)
            if immediate ~= nil then immediate = math.min(immediate, cap) end
        end
        if potential == 0 then
            return { state = NS.MerchantDeliveryState.IMPOSSIBLE, immediateCount = 0,
                potentialCount = 0, filledState = "sealed", filledStateVerified = true }
        end
        if immediate == nil then
            return { state = unknown, potentialCount = nil, materialPotentialCount = potential,
                materialPotentialIsLowerBound = true, observedInBags = nil, observedInBank = inBank,
                deliveryEligibilityUnknown = true, filledState = "sealed", filledStateVerified = true }
        end
        if immediate > 0 then
            return {
                state = NS.MerchantDeliveryState.IMMEDIATE,
                immediateCount = immediate,
                potentialCount = potential,
                potentialIsLowerBound = countIsLowerBound,
                filledState = "sealed", filledStateVerified = true,
            }
        end
        if inBank and inBank > 0 then
            return { state = NS.MerchantDeliveryState.PREPARABLE, potentialCount = potential,
                filledState = "sealed", filledStateVerified = true }
        end
        if inBank == nil then return { state = unknown, potentialCount = nil } end
        return { state = NS.MerchantDeliveryState.IMPOSSIBLE, potentialCount = 0,
            filledState = "sealed", filledStateVerified = true }
    end

    local planningRecord = record
    if record.category == "orders" and (record.requirementsVerified ~= true or not validGroups(record.requirements)) then
        planningRecord = getPlanningRecord(record)
    end
    if type(planningRecord) ~= "table" or planningRecord.requirementsVerified ~= true or
        not validGroups(planningRecord.requirements) then
        return { state = unknown, potentialCount = nil }
    end
    local cap = planningRecord.deliveryCap
    if cap == nil and (planningRecord.variant == "unfilled_waylaid" or planningRecord.deliveryMode == "crafted_order") then
        cap = ownedCount
    end
    if not validInteger(cap, 0) then return { state = unknown, potentialCount = nil } end
    local upper = math.min(ownedCount, cap)
    if upper == 0 then return { state = NS.MerchantDeliveryState.IMPOSSIBLE, potentialCount = 0 } end
    if type(bagCounts) ~= "table" then return { state = unknown, potentialCount = nil } end

    -- Unfilled crates and writs have to be carried to be used/turned in.
    -- A copy in the personal bank contributes only after retrieval.
    local immediateUpper, potentialUpper = upper, upper
    if record.itemMustBeInBags == true or record.variant == "unfilled_waylaid" or
        record.deliveryMode == "crafted_order" then
        local inBags = bagCounts[record.itemID] or 0
        if not validInteger(inBags, 0) then return { state = unknown, potentialCount = nil } end
        immediateUpper = math.min(upper, inBags)
        if type(bankCounts) == "table" then
            local inBank = bankCounts[record.itemID] or 0
            if not validInteger(inBank, 0) then return { state = unknown, potentialCount = nil } end
            potentialUpper = math.min(upper, inBags + inBank)
        else
            potentialUpper = immediateUpper
        end
    end

    local immediate, immediatePlan = maxFeasible(planningRecord, immediateUpper, bagCounts, recipesByOutput, false, false)
    local available = {}
    for itemID, count in pairs(bagCounts) do
        if not validInteger(itemID, 1) or not validInteger(count, 0) then return { state = unknown, potentialCount = nil } end
        available[itemID] = count
    end
    if type(bankCounts) == "table" then
        for itemID, count in pairs(bankCounts) do
            if not validInteger(itemID, 1) or not validInteger(count, 0) then return { state = unknown, potentialCount = nil } end
            available[itemID] = (available[itemID] or 0) + count
        end
    end
    local preparable, plan = maxFeasible(planningRecord, potentialUpper, available, recipesByOutput, true, true)
    if record.deliveryRestrictionsVerified ~= true then
        return { state = unknown, potentialCount = nil,
            materialPotentialCount = math.max(immediate, preparable),
            materialPotentialIsLowerBound = type(bankCounts) ~= "table" or immediatePlan == nil,
            fillableCount = math.max(immediate, preparable),
            resourcePlan = plan or immediatePlan, deliveryRestrictionsUnknown = true }
    end
    if immediate > 0 then
        return {
            state = NS.MerchantDeliveryState.IMMEDIATE,
            immediateCount = immediate,
            potentialCount = math.max(immediate, preparable),
            potentialIsLowerBound = true,
            resourcePlan = plan or immediatePlan,
        }
    end
    if preparable > 0 then
        return {
            state = NS.MerchantDeliveryState.PREPARABLE,
            potentialCount = preparable,
            potentialIsLowerBound = true,
            resourcePlan = plan,
        }
    end
    -- We have only observed a subset of learned recipes. Lack of a route in
    -- that partial graph is not proof that the delivery is impossible.
    return { state = unknown, potentialCount = nil }
end
