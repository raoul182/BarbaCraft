local _, NS = ...

-- Production entries are added only after the Forever client data and the
-- in-game quest/item behavior have both been verified. In particular, do not
-- seed this table from Classic or Retail records.
NS.MerchantReputationData = {
    verifiedForBuild = "1.60.1.71346",
    catalogVerified = false,
    recordsByItemID = {},
}

function NS.GetMerchantReputationRecord(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return nil end
    local data = NS.MerchantReputationData
    local record = data and data.recordsByItemID and data.recordsByItemID[itemID]
    if type(record) ~= "table" or record.verified ~= true then return nil end
    return record
end

function NS.GetMerchantReputationRecords()
    local records = {}
    local data = NS.MerchantReputationData
    if type(data) ~= "table" or type(data.recordsByItemID) ~= "table" then return records end
    for itemID, record in pairs(data.recordsByItemID) do
        if type(itemID) == "number" and type(record) == "table" and record.verified == true then
            records[#records + 1] = record
        end
    end
    table.sort(records, function(left, right)
        local leftName = type(left.name) == "string" and left.name or tostring(left.itemID or "")
        local rightName = type(right.name) == "string" and right.name or tostring(right.itemID or "")
        return leftName < rightName
    end)
    return records
end
