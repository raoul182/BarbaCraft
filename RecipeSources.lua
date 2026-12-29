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

local function canSatisfy(plan, itemCounts, crafts, unlimitedItemIDs)
    if crafts == 0 then return true end

    local itemIDs, itemSeen = {}, {}
    local totalDemand = 0
    for _, slot in ipairs(plan) do
        local demand = slot.quantity * crafts
        if demand >= math.huge or totalDemand + demand >= math.huge then return nil end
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
        if unlimitedItemIDs and unlimitedItemIDs[itemID] then owned = totalDemand end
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

NS.UNBOUNDED_CRAFTS = NS.UNBOUNDED_CRAFTS or {}

-- Uses only items explicitly catalogued as unlimited vendor supplies. The
-- native inventory-only calculation above remains unchanged for verification.
function NS.CountCraftsWithVendorSupplies(plan, itemCounts)
    if type(plan) ~= "table" or #plan == 0 or type(itemCounts) ~= "table" then return nil end
    local unlimited, everySlotHasUnlimited = {}, true
    for _, slot in ipairs(plan) do
        if not isPositiveInteger(slot.quantity) or type(slot.itemIDs) ~= "table" or #slot.itemIDs == 0 then return nil end
        local hasUnlimited, seen = false, {}
        for _, itemID in ipairs(slot.itemIDs) do
            if not isPositiveInteger(itemID) then return nil end
            if not seen[itemID] then
                seen[itemID] = true
                local supply = NS.GetVendorSupply and NS.GetVendorSupply(itemID)
                if supply and supply.stock == "unlimited" then
                    unlimited[itemID] = true
                    hasUnlimited = true
                end
                local owned = itemCounts[itemID] or 0
                if not isNonNegativeInteger(owned) then return nil end
            end
        end
        if not hasUnlimited then everySlotHasUnlimited = false end
    end

    if everySlotHasUnlimited then return NS.UNBOUNDED_CRAFTS end

    local upper = math.huge
    for _, slot in ipairs(plan) do
        local hasUnlimited, available, seen = false, 0, {}
        for _, itemID in ipairs(slot.itemIDs) do
            if not seen[itemID] then
                seen[itemID] = true
                if unlimited[itemID] then
                    hasUnlimited = true
                else
                    available = available + (itemCounts[itemID] or 0)
                    if available >= math.huge then return nil end
                end
            end
        end
        if not hasUnlimited then
            upper = math.min(upper, math.floor(available / slot.quantity))
        end
    end
    if upper == math.huge then return NS.UNBOUNDED_CRAFTS end
    if upper == 0 then return 0 end

    local low, high = 0, upper
    while low < high do
        local middle = math.floor((low + high + 1) / 2)
        local feasible = canSatisfy(plan, itemCounts, middle, unlimited)
        if feasible == nil then return nil end
        if feasible then low = middle else high = middle - 1 end
    end
    return low
end

-- Finds the least number of whitelisted vendor items that must be bought to
-- satisfy a fixed craft count. Owned items (including owned vendor supplies)
-- have zero cost; only additional vendor units have cost one. This min-cost
-- flow handles shared alternatives without counting one item twice.
function NS.GetVendorPurchaseNeeds(plan, itemCounts, crafts)
    if type(plan) ~= "table" or #plan == 0 or type(itemCounts) ~= "table" or
        not isNonNegativeInteger(crafts) then
        return nil
    end
    if crafts == 0 then return {}, 0 end

    local itemIDs, itemSeen = {}, {}
    local totalDemand = 0
    for _, slot in ipairs(plan) do
        if type(slot) ~= "table" or not isPositiveInteger(slot.quantity) or
            type(slot.itemIDs) ~= "table" or #slot.itemIDs == 0 then
            return nil
        end
        local demand = slot.quantity * crafts
        if demand >= math.huge or totalDemand + demand >= math.huge then return nil end
        totalDemand = totalDemand + demand
        for _, itemID in ipairs(slot.itemIDs) do
            if not isPositiveInteger(itemID) then return nil end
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

    local function addCostEdge(from, to, capacity, cost)
        local forward = {
            to = to,
            capacity = capacity,
            originalCapacity = capacity,
            cost = cost,
            reverse = #graph[to] + 1,
        }
        local reverse = {
            to = from,
            capacity = 0,
            cost = -cost,
            reverse = #graph[from] + 1,
        }
        graph[from][#graph[from] + 1] = forward
        graph[to][#graph[to] + 1] = reverse
        return forward
    end

    local itemNode, purchaseEdges = {}, {}
    for index, itemID in ipairs(itemIDs) do
        local owned = itemCounts[itemID] or 0
        if not isNonNegativeInteger(owned) then return nil end
        local node = firstItem + index - 1
        itemNode[itemID] = node
        addCostEdge(source, node, owned, 0)
        if NS.GetVendorSupply and NS.GetVendorSupply(itemID) then
            purchaseEdges[itemID] = addCostEdge(source, node, totalDemand, 1)
        end
    end

    for slotIndex, slot in ipairs(plan) do
        local slotNode = firstSlot + slotIndex - 1
        local demand = slot.quantity * crafts
        addCostEdge(slotNode, sink, demand, 0)
        local seen = {}
        for _, itemID in ipairs(slot.itemIDs) do
            if not seen[itemID] then
                addCostEdge(itemNode[itemID], slotNode, demand, 0)
                seen[itemID] = true
            end
        end
    end

    local flow = 0
    while flow < totalDemand do
        local distance, previousNode, previousEdge = {}, {}, {}
        distance[source] = 0
        for _ = 1, sink - 1 do
            local changed = false
            for node = 1, sink do
                if distance[node] ~= nil then
                    for edgeIndex, edge in ipairs(graph[node]) do
                        if edge.capacity > 0 then
                            local candidate = distance[node] + edge.cost
                            if distance[edge.to] == nil or candidate < distance[edge.to] then
                                distance[edge.to] = candidate
                                previousNode[edge.to] = node
                                previousEdge[edge.to] = edgeIndex
                                changed = true
                            end
                        end
                    end
                end
            end
            if not changed then break end
        end

        if distance[sink] == nil then return nil end
        local pushed = totalDemand - flow
        local node = sink
        while node ~= source do
            local parent = previousNode[node]
            local edgeIndex = previousEdge[node]
            if not parent or not edgeIndex then return nil end
            pushed = math.min(pushed, graph[parent][edgeIndex].capacity)
            node = parent
        end
        if pushed <= 0 then return nil end

        node = sink
        while node ~= source do
            local parent = previousNode[node]
            local edgeIndex = previousEdge[node]
            local edge = graph[parent][edgeIndex]
            edge.capacity = edge.capacity - pushed
            graph[node][edge.reverse].capacity = graph[node][edge.reverse].capacity + pushed
            node = parent
        end
        flow = flow + pushed
    end

    local needs, total = {}, 0
    for itemID, edge in pairs(purchaseEdges) do
        local purchased = edge.originalCapacity - edge.capacity
        if purchased > 0 then
            needs[itemID] = purchased
            total = total + purchased
        end
    end
    return needs, total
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

function NS.GetFabricationCounts(plan, bags, bank)
    if type(plan) ~= "table" or type(bags) ~= "table" then return nil end
    local immediate = NS.CountCraftsFromPlan(plan, bags)
    if immediate == nil then return nil end
    local combined = NS.CombineItemCountsForPlan(plan, bags, bank)
    local potential = combined and NS.CountCraftsWithVendorSupplies(plan, combined)
    return immediate, potential
end

function NS.FormatFabricationCounts(immediate, potential)
    if not isNonNegativeInteger(immediate) then return "" end
    local text = immediate > 0 and (" [%d]"):format(immediate) or ""
    if potential == NS.UNBOUNDED_CRAFTS then
        return text .. " (∞)"
    end
    if isNonNegativeInteger(potential) and potential > immediate then
        text = text .. (" (%d)"):format(potential)
    end
    return text
end

-- Pure display model for the component source indicators. Bank counts remain
-- unknown until a verified personal-bank snapshot is available, and vendor
-- amounts are exposed only for explicitly whitelisted ordinary supplies.
function NS.GetComponentDisplayEntries(itemID, bagCounts, bankCounts, purchaseNeeds)
    if not isPositiveInteger(itemID) or type(bagCounts) ~= "table" then return nil end
    local bags = bagCounts[itemID] or 0
    if not isNonNegativeInteger(bags) then return nil end
    local entries = { { source = "bag", itemID = itemID, count = bags } }

    if type(bankCounts) == "table" then
        local bank = bankCounts[itemID] or 0
        if not isNonNegativeInteger(bank) then return nil end
        entries[#entries + 1] = { source = "bank", itemID = itemID, count = bank }
    end

    local purchase = type(purchaseNeeds) == "table" and purchaseNeeds[itemID] or nil
    if isPositiveInteger(purchase) and NS.GetVendorSupply and NS.GetVendorSupply(itemID) then
        entries[#entries + 1] = { source = "vendor", itemID = itemID, count = purchase }
    end
    return entries
end

function NS.SelectCraftSourceIcons(backpackCrafts, bankCrafts, combinedCrafts)
    if not isNonNegativeInteger(backpackCrafts) or not isNonNegativeInteger(bankCrafts) or
        not isNonNegativeInteger(combinedCrafts) then return nil end
    if combinedCrafts == 0 then return {} end
    if backpackCrafts >= combinedCrafts then return { backpack = true } end
    if bankCrafts >= combinedCrafts then return { bank = true } end
    return { backpack = true, bank = true }
end
