local _, NS = ...
local cache

local function positiveInteger(value)
    return type(value) == "number" and value > 0 and value < math.huge and value == math.floor(value)
end

local function append(index, itemID, relationship)
    local entries = index[itemID] or {}
    entries[#entries + 1] = relationship
    index[itemID] = entries
end

function NS.GetVerifiedDirectRecipeDemands()
    if cache then return cache end
    local result = { quest = {}, commission = {}, crate = {} }
    local data = NS.VerifiedRecipeDemands or {}
    for itemID, rows in pairs(data.questsByItem or {}) do
        if positiveInteger(itemID) then
            for _, row in ipairs(rows) do
                if positiveInteger(row.questID) and positiveInteger(row.amount) and
                    (row.proof == "build_71427" or row.proof == "eg_71346_and_questie_forever" or
                     row.proof == "questie_forever_and_manual") then
                    append(result.quest, itemID, row)
                end
            end
        end
    end
    for itemID, rows in pairs(data.commissionsByProduct or {}) do
        if positiveInteger(itemID) then
            for _, row in ipairs(rows) do
                if row.confidence == "direct" and positiveInteger(row.questID) and positiveInteger(row.quantity) and
                    positiveInteger(row.commissionItemID) and row.commissionItemID >= 264011 and row.commissionItemID <= 264160 then
                    append(result.commission, itemID, row)
                end
            end
        end
    end
    for _, record in pairs((NS.MerchantReputationData or {}).recordsByItemID or {}) do
        if record.category == "crates" and record.verified == true and record.requirementsVerified == true and
            positiveInteger(record.itemID) then
            for _, group in ipairs(record.requirements or {}) do
                for _, bundle in ipairs(group.alternatives or {}) do
                    for _, item in ipairs(bundle) do
                        if positiveInteger(item.itemID) and positiveInteger(item.quantity) then
                            append(result.crate, item.itemID, { crateItemID = record.itemID, quantity = item.quantity })
                        end
                    end
                end
            end
        end
    end
    cache = result
    return result
end
