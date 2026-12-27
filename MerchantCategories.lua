local _, NS = ...

function NS.GetMerchantReputationDisplayCategory(record, entry)
    if type(record) ~= "table" then return nil end
    if record.sealedEnvelope == true then return "orders_prepare" end
    if record.category == "crates" then
        if record.deliveryMode == "sealed_crate" and record.filledState == "sealed" and record.filledStateVerified == true then
            return "crates_deliver"
        end
        return "crates_fill"
    end
    if record.category == "orders" then
        if type(entry) == "table" and entry.displayCategory == "orders_deliver" and entry.delivery and
            entry.delivery.state == "immediate" and type(entry.delivery.immediateCount) == "number" and
            entry.delivery.immediateCount > 0 then return "orders_deliver" end
        return "orders_prepare"
    end
    return nil
end
