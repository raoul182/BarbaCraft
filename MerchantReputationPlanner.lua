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
