local _, NS = ...

-- Item identifiers are the only production facts in this initial catalog.
-- Localized names and icons come from the installed Forever client at runtime.
-- Requirements, quest IDs, delivery limits, rewards and NPCs stay unknown until
-- individually verified. In particular, sealed and unfilled crates are distinct.
local records = {}
local function addRange(first, last, category, variant, source)
    for itemID = first, last do
        records[itemID] = {
            itemID = itemID,
            category = category,
            variant = variant,
            verified = true,
            verification = "Forever item identifier confirmed; delivery data unknown",
            source = source,
            requirements = nil,
            questID = nil,
            deliveryCap = nil,
            individualRewards = nil,
            multiDeliveryRewards = nil,
            faction = nil,
            deliveryNPC = nil,
        }
    end
end

-- Forever-only item ranges, cross-checked against the Forever item database and
-- the 1.60.1 client-text list. Range membership verifies identity/class only.
addRange(248682, 248699, "crates", "unfilled_waylaid", "Forever 1.60.1 item data; Wowhead Forever / ForeverChanges cross-check")
addRange(248702, 248713, "crates", "unfilled_waylaid", "Forever 1.60.1 item data; Wowhead Forever / ForeverChanges cross-check")
addRange(248765, 248779, "crates", "sealed_variant_unverified", "Forever 1.60.1 item data; Wowhead Forever / ForeverChanges cross-check")
addRange(264011, 264160, "orders", "craftsmans_writ", "Forever 1.60.1 item data; Wowhead Forever / Raik's Easy Waylaids cross-check")

-- A generic Waylaid Crate appears in the Forever data but its exact state and
-- relationship to the typed crates are not yet established, so it remains
-- identified without a delivery classification.
records[248549] = {
    itemID = 248549,
    category = "crates",
    variant = "waylaid_state_unverified",
    verified = true,
    verification = "Forever item identifier confirmed; state and delivery data unknown",
    source = "Forever 1.60.1 item data; Wowhead Forever cross-check",
}

NS.MerchantReputationData = {
    verifiedForBuild = "1.60.1.71346",
    catalogVerified = true,
    recordsByItemID = records,
}

function NS.GetMerchantReputationRecord(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return nil end
    local data = NS.MerchantReputationData
    local record = data and data.recordsByItemID and data.recordsByItemID[itemID]
    if type(record) ~= "table" or record.verified ~= true then return nil end
    return record
end

function NS.GetMerchantReputationRecords()
    local recordsOut = {}
    local data = NS.MerchantReputationData
    if type(data) ~= "table" or type(data.recordsByItemID) ~= "table" then return recordsOut end
    for itemID, record in pairs(data.recordsByItemID) do
        if type(itemID) == "number" and type(record) == "table" and record.verified == true then
            recordsOut[#recordsOut + 1] = record
        end
    end
    table.sort(recordsOut, function(left, right)
        local leftName = type(left.name) == "string" and left.name or tostring(left.itemID or "")
        local rightName = type(right.name) == "string" and right.name or tostring(right.itemID or "")
        return leftName < rightName
    end)
    return recordsOut
end

function NS.GetMerchantReputationItemName(itemID, record)
    if type(record) == "table" and type(record.name) == "string" and record.name ~= "" then
        return record.name
    end
    if C_Item and type(C_Item.GetItemNameByID) == "function" then
        local name = C_Item.GetItemNameByID(itemID)
        if type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

function NS.GetMerchantReputationItemIcon(itemID, record)
    if type(record) == "table" and record.icon then return record.icon end
    if C_Item and type(C_Item.GetItemIconByID) == "function" then
        return C_Item.GetItemIconByID(itemID)
    end
    return nil
end
