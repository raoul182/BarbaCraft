local _, NS = ...

NS.MerchantDeliveryState = {
    IMMEDIATE = "immediate",
    PREPARABLE = "preparable",
    IMPOSSIBLE = "impossible",
    UNKNOWN = "unknown",
}

local function isNonNegativeInteger(value)
    return type(value) == "number" and value == value and value >= 0 and
        value < math.huge and value == math.floor(value)
end

-- Conservative status resolver. Unknown inputs stay unknown; later planner
-- stages can provide these verified facts without changing the view contract.
function NS.EvaluateMerchantDelivery(record, facts)
    local unknown = NS.MerchantDeliveryState.UNKNOWN
    if type(record) ~= "table" or record.verified ~= true or type(facts) ~= "table" then
        return { state = unknown, potentialCount = nil }
    end

    if not isNonNegativeInteger(facts.ownedCount) or
        not isNonNegativeInteger(facts.deliveryCap) then
        return { state = unknown, potentialCount = nil }
    end

    if facts.deliveryCap == 0 then
        return { state = NS.MerchantDeliveryState.IMPOSSIBLE, potentialCount = 0 }
    end

    if isNonNegativeInteger(facts.immediateCount) and facts.immediateCount > 0 then
        return {
            state = NS.MerchantDeliveryState.IMMEDIATE,
            potentialCount = math.min(facts.ownedCount, facts.deliveryCap, facts.immediateCount),
        }
    end

    if isNonNegativeInteger(facts.preparableCount) and facts.preparableCount > 0 then
        return {
            state = NS.MerchantDeliveryState.PREPARABLE,
            potentialCount = math.min(facts.ownedCount, facts.deliveryCap, facts.preparableCount),
        }
    end

    if facts.impossible == true then
        return { state = NS.MerchantDeliveryState.IMPOSSIBLE, potentialCount = 0 }
    end

    return { state = unknown, potentialCount = nil }
end

function NS.GetMerchantOwnedCounts(bagCounts, bankCounts)
    if type(bagCounts) ~= "table" and type(bankCounts) ~= "table" then return nil end
    local result = {}
    local function addCounts(counts)
        for itemID, quantity in pairs(counts) do
            if type(itemID) ~= "number" or itemID <= 0 or not isNonNegativeInteger(quantity) then
                return false
            end
            result[itemID] = (result[itemID] or 0) + quantity
        end
        return true
    end
    if type(bagCounts) == "table" and not addCounts(bagCounts) then return nil end
    if type(bankCounts) == "table" and not addCounts(bankCounts) then return nil end
    return result, type(bagCounts) == "table" and type(bankCounts) == "table"
end

function NS.GetMerchantPotentialCount(ownedCount, possibleCount, deliveryCap)
    if not isNonNegativeInteger(ownedCount) or not isNonNegativeInteger(possibleCount) or
        not isNonNegativeInteger(deliveryCap) then return nil end
    return math.min(ownedCount, possibleCount, deliveryCap)
end

local function validQuantity(value)
    return isNonNegativeInteger(value) and value > 0
end

local function canBuyOrdinary(itemID)
    local supply = NS.GetVendorSupply and NS.GetVendorSupply(itemID)
    return type(supply) == "table" and supply.verified == true and
        supply.ordinary == true and supply.stock == "unlimited"
end

-- Each requirement group is satisfied by exactly one alternative bundle.
-- Backtracking reserves shared item counts across groups, avoiding double use.
local function canMeetGroups(groups, deliveries, capacities, vendorAllowed)
    local function visit(groupIndex, used)
        if groupIndex > #groups then return true end
        local group = groups[groupIndex]
        if type(group) ~= "table" or type(group.alternatives) ~= "table" or #group.alternatives == 0 then
            return false
        end
        for _, bundle in ipairs(group.alternatives) do
            if type(bundle) == "table" and #bundle > 0 then
                local nextUsed, valid = {}, true
                for itemID, count in pairs(used) do nextUsed[itemID] = count end
                for _, ingredient in ipairs(bundle) do
                    if type(ingredient) ~= "table" or type(ingredient.itemID) ~= "number" or
                        not validQuantity(ingredient.quantity) then
                        valid = false
                        break
                    end
                    local itemID = ingredient.itemID
                    local newUsed = (nextUsed[itemID] or 0) + ingredient.quantity * deliveries
                    if vendorAllowed and canBuyOrdinary(itemID) then
                        nextUsed[itemID] = newUsed
                    elseif newUsed <= (capacities[itemID] or 0) then
                        nextUsed[itemID] = newUsed
                    else
                        valid = false
                        break
                    end
                end
                if valid and visit(groupIndex + 1, nextUsed) then return true end
            end
        end
        return false
    end
    return visit(1, {})
end

local function maximumDeliveries(record, upperBound, capacities, vendorAllowed)
    local low, high = 0, upperBound
    while low < high do
        local middle = math.floor((low + high + 1) / 2)
        if canMeetGroups(record.requirements, middle, capacities, vendorAllowed) then
            low = middle
        else
            high = middle - 1
        end
    end
    return low
end

function NS.EvaluateMerchantRequirements(record, ownedCount, bagCounts, bankCounts)
    local unknown = NS.MerchantDeliveryState.UNKNOWN
    if type(record) ~= "table" or record.verified ~= true or record.requirementsVerified ~= true or
        type(record.requirements) ~= "table" or #record.requirements == 0 or
        not isNonNegativeInteger(ownedCount) then
        return { state = unknown, potentialCount = nil }
    end

    -- For each separately owned, fillable crate, its own count is the natural
    -- limit. Writ and sealed-crate quest limits need a verified quest ID/state.
    local cap = record.deliveryCap
    if cap == nil and record.variant == "unfilled_waylaid" then cap = ownedCount end
    if not isNonNegativeInteger(cap) then return { state = unknown, potentialCount = nil } end
    local upper = math.min(ownedCount, cap)
    if upper == 0 then return { state = NS.MerchantDeliveryState.IMPOSSIBLE, potentialCount = 0 } end
    if type(bagCounts) ~= "table" then return { state = unknown, potentialCount = nil } end

    local immediate = maximumDeliveries(record, upper, bagCounts, false)
    local bagAndVendor = maximumDeliveries(record, upper, bagCounts, true)
    if immediate == upper then
        return { state = NS.MerchantDeliveryState.IMMEDIATE, potentialCount = immediate }
    end
    if immediate > 0 then
        return { state = NS.MerchantDeliveryState.IMMEDIATE, potentialCount = immediate }
    end

    if type(bankCounts) ~= "table" then
        if bagAndVendor > 0 then
            return {
                state = NS.MerchantDeliveryState.PREPARABLE,
                potentialCount = bagAndVendor,
                potentialIsLowerBound = true,
            }
        end
        return { state = unknown, potentialCount = nil }
    end

    local total = {}
    for itemID, quantity in pairs(bagCounts) do total[itemID] = quantity end
    for itemID, quantity in pairs(bankCounts) do total[itemID] = (total[itemID] or 0) + quantity end
    local prep = maximumDeliveries(record, upper, total, true)
    if prep > immediate then
        return { state = NS.MerchantDeliveryState.PREPARABLE, potentialCount = prep }
    end

    -- A missing material may still be farmed or made by a known recipe. Alpha3
    -- deliberately has no recursive crafting graph, so absence is not a proof
    -- of impossibility.
    return { state = unknown, potentialCount = nil }
end
