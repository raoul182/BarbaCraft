local _, NS = ...

function NS.GetMerchantReputationDisplayCategory(record, entry)
    if type(record) ~= "table" then return nil end
    if record.category == "crates" then return "crates" end
    if record.category == "orders" then return "orders" end
    return nil
end

function NS.GetMerchantReputationReadyCount(record, entry)
    if type(record) ~= "table" or type(entry) ~= "table" then return nil end
    local owned = type(entry.ownedKnown) == "number" and math.max(0, math.floor(entry.ownedKnown)) or nil
    if record.category == "crates" and record.deliveryMode == "sealed_crate" and
        record.filledState == "sealed" and record.filledStateVerified == true then
        if not owned or owned == 0 then return nil end
        if type(record.deliveryCap) == "number" and record.deliveryCap >= 0 then
            owned = math.min(owned, math.floor(record.deliveryCap))
        end
        return owned > 0 and owned or nil
    end
    if record.category == "orders" and record.sealedEnvelope ~= true and entry.delivery and
        entry.delivery.state == "immediate" and type(entry.delivery.immediateCount) == "number" and
        entry.delivery.immediateCount > 0 then
        local count = math.floor(entry.delivery.immediateCount)
        if owned then count = math.min(count, owned) end
        return count > 0 and count or nil
    end
    return nil
end
