local _, NS = ...

local materialPlanCache = {}

local function isPositiveInteger(value)
    return type(value) == "number" and value == value and value > 0 and value < math.huge and value == math.floor(value)
end

local function isNonNegativeInteger(value)
    return type(value) == "number" and value == value and value >= 0 and value < math.huge and value == math.floor(value)
end

local function hasEntries(value)
    return type(value) == "table" and next(value) ~= nil
end

function NS.GetRecipeMaterialPlan(recipeID)
    if not isPositiveInteger(recipeID) then return nil end
    local cached = materialPlanCache[recipeID]
    if cached ~= nil then return cached ~= false and cached or nil end

    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then return nil end
    local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not ok or type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then
        if NS.ReportIssue then NS.ReportIssue("recipe-schematic", "Schéma de recette indisponible") end
        return nil
    end

    local basicType = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
    local reagentSlotType = Enum and Enum.TradeskillSlotDataType and Enum.TradeskillSlotDataType.Reagent
    if basicType == nil or reagentSlotType == nil then return nil end

    local plan, foundRequired = {}, false
    for _, slot in ipairs(schematic.reagentSlotSchematics) do
        if type(slot) ~= "table" or type(slot.required) ~= "boolean" then
            materialPlanCache[recipeID] = false
            return nil
        end
        if slot.required then
            foundRequired = true
            if slot.reagentType ~= basicType or slot.dataSlotType ~= reagentSlotType or
                hasEntries(slot.variableQuantities) or (slot.variableQuantities ~= nil and type(slot.variableQuantities) ~= "table") or
                not isPositiveInteger(slot.quantityRequired) or type(slot.reagents) ~= "table" or #slot.reagents == 0 then
                materialPlanCache[recipeID] = false
                return nil
            end

            local choices, seen = {}, {}
            for _, reagent in ipairs(slot.reagents) do
                if type(reagent) ~= "table" or not isPositiveInteger(reagent.itemID) or reagent.currencyID ~= nil then
                    materialPlanCache[recipeID] = false
                    return nil
                end
                if not seen[reagent.itemID] then
                    choices[#choices + 1] = reagent.itemID
                    seen[reagent.itemID] = true
                end
            end
            if #choices == 0 then
                materialPlanCache[recipeID] = false
                return nil
            end
            plan[#plan + 1] = { quantity = slot.quantityRequired, itemIDs = choices }
        end
    end

    if not foundRequired or #plan == 0 then
        materialPlanCache[recipeID] = false
        return nil
    end
    materialPlanCache[recipeID] = plan
    return plan
end

local function addEdge(graph, from, to, capacity)
    local forward = { to = to, capacity = capacity, reverse = #graph[to] + 1 }
    local reverse = { to = from, capacity = 0, reverse = #graph[from] + 1 }
    graph[from][#graph[from] + 1] = forward
    graph[to][#graph[to] + 1] = reverse
end

local function canSatisfy(plan, itemCounts, crafts)
    if crafts == 0 then return true end

    local itemIDs, itemSeen = {}, {}
    local totalDemand = 0
    for _, slot in ipairs(plan) do
        local demand = slot.quantity * crafts
        totalDemand = totalDemand + demand
        for _, itemID in ipairs(slot.itemIDs) do
            if not itemSeen[itemID] then
                itemSeen[itemID] = true
                itemIDs[#itemIDs + 1] = itemID
            end
        end
    end

    local source, firstItem = 1, 2
    local firstSlot = firstItem + #itemIDs
    local sink = firstSlot + #plan
    local graph = {}
    for node = 1, sink do graph[node] = {} end

    local itemNode = {}
    for index, itemID in ipairs(itemIDs) do
        local owned = itemCounts[itemID] or 0
        if not isNonNegativeInteger(owned) then return nil end
        local node = firstItem + index - 1
        itemNode[itemID] = node
        addEdge(graph, source, node, owned)
    end

    for slotIndex, slot in ipairs(plan) do
        local slotNode = firstSlot + slotIndex - 1
        local demand = slot.quantity * crafts
        addEdge(graph, slotNode, sink, demand)
        for _, itemID in ipairs(slot.itemIDs) do
            addEdge(graph, itemNode[itemID], slotNode, demand)
        end
    end

    local flow = 0
    while flow < totalDemand do
        local visited = {}
        local function augment(node, available)
            if node == sink then return available end
            visited[node] = true
            for _, edge in ipairs(graph[node]) do
                if edge.capacity > 0 and not visited[edge.to] then
                    local pushed = augment(edge.to, math.min(available, edge.capacity))
                    if pushed > 0 then
                        edge.capacity = edge.capacity - pushed
                        local reverseEdge = graph[edge.to][edge.reverse]
                        reverseEdge.capacity = reverseEdge.capacity + pushed
                        return pushed
                    end
                end
            end
            return 0
        end
        local pushed = augment(source, totalDemand - flow)
        if pushed == 0 then break end
        flow = flow + pushed
    end
    return flow == totalDemand
end

function NS.CountCraftsFromPlan(plan, itemCounts)
    if type(plan) ~= "table" or #plan == 0 or type(itemCounts) ~= "table" then return nil end
    local upper = math.huge
    for _, slot in ipairs(plan) do
        if not isPositiveInteger(slot.quantity) or type(slot.itemIDs) ~= "table" or #slot.itemIDs == 0 then return nil end
        local available, seen = 0, {}
        for _, itemID in ipairs(slot.itemIDs) do
            if not isPositiveInteger(itemID) then return nil end
            if not seen[itemID] then
                seen[itemID] = true
                local count = itemCounts[itemID] or 0
                if not isNonNegativeInteger(count) then return nil end
                available = available + count
            end
        end
        upper = math.min(upper, math.floor(available / slot.quantity))
    end
    if upper == math.huge or upper == 0 then return 0 end

    local low, high = 0, upper
    while low < high do
        local middle = math.floor((low + high + 1) / 2)
        local feasible = canSatisfy(plan, itemCounts, middle)
        if feasible == nil then return nil end
        if feasible then low = middle else high = middle - 1 end
    end
    return low
end

function NS.CombineItemCountsForPlan(plan, firstCounts, secondCounts)
    if type(plan) ~= "table" or type(firstCounts) ~= "table" then return nil end
    local combined = {}
    for _, slot in ipairs(plan) do
        for _, itemID in ipairs(slot.itemIDs) do
            if combined[itemID] == nil then
                local first = firstCounts[itemID] or 0
                local second = type(secondCounts) == "table" and (secondCounts[itemID] or 0) or 0
                if not isNonNegativeInteger(first) or not isNonNegativeInteger(second) then return nil end
                combined[itemID] = first + second
            end
        end
    end
    return combined
end

function NS.SelectCraftSourceIcons(backpackCrafts, bankCrafts, combinedCrafts)
    if not isNonNegativeInteger(backpackCrafts) or not isNonNegativeInteger(bankCrafts) or
        not isNonNegativeInteger(combinedCrafts) then return nil end
    if combinedCrafts == 0 then return {} end
    if backpackCrafts >= combinedCrafts then return { backpack = true } end
    if bankCrafts >= combinedCrafts then return { bank = true } end
    return { backpack = true, bank = true }
end