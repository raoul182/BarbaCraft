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
            verified = false,
            candidate = true,
            verification = "Range candidate; this individual item ID is not yet validated",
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

-- These ranges are a discovery index only. Membership is not treated as
-- individual validation; a record is promoted only by a per-item source or by
-- observing the item ID in a verified in-game inventory snapshot.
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
    verified = false,
    candidate = true,
    verification = "Range candidate; this individual item ID and state need validation",
    source = "Forever 1.60.1 item data; Wowhead Forever cross-check",
}

local individuallyVerified = {
    [248682] = {
        source = "Wowhead Forever item tooltip, current item record",
        confidence = "item_tooltip",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever tooltip: 20 Peacebloom OR 20 Silverleaf OR 10 Earthroot OR 10 Mageroyal OR 10 Briarthorn",
        requirements = {
            { alternatives = {
                { { itemID = 2447, quantity = 20 } },
                { { itemID = 765, quantity = 20 } },
                { { itemID = 2449, quantity = 10 } },
                { { itemID = 785, quantity = 10 } },
                { { itemID = 2450, quantity = 10 } },
            } },
        },
        alternativeMode = "one_bundle",
    },
    [248683] = {
        source = "ForeverChanges client item record 1.60.1.71346; corroborated by Wowhead Forever",
        confidence = "exact_build_client_data",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever item tooltip: 20 Copper Ore OR 20 Tin Ore",
        requirements = {
            { alternatives = {
                { { itemID = 2770, quantity = 20 } },
                { { itemID = 2771, quantity = 20 } },
            } },
        },
        alternativeMode = "one_bundle",
    },
    [248765] = {
        source = "Forever item tooltip, Sealed Apprentice Crate",
        confidence = "item_tooltip",
        tooltipText = "Deliver the completed crate to your faction's trade representative.",
        requirementsVerified = false,
    },
    [248775] = {
        source = "ForeverChanges client item record 1.60.1.71346",
        confidence = "exact_build_client_data",
        tooltipText = "Deliver the completed crate to your faction's trade representative.",
        requirementsVerified = false,
    },
    [264011] = {
        source = "Wowhead Forever item record, Craftsman's Writ: Elixir of Ogre's Strength",
        confidence = "item_tooltip",
        tooltipText = "This item begins a quest. A pending crafting order; acquire the requested items and deliver them for a reward.",
        requiredLevel = 10,
        requirementsVerified = false,
    },
}
for itemID, facts in pairs(individuallyVerified) do
    local record = records[itemID]
    if record then
        for key, value in pairs(facts) do record[key] = value end
        record.verified = true
        record.candidate = false
        record.verification = "Item ID individually verified; only fields listed in this record are established"
    end
end

NS.MerchantReputationData = {
    verifiedForBuild = "1.60.1.71346",
    catalogVerified = false,
    hasUnverifiedCandidates = true,
    recordsByItemID = records,
}

function NS.GetMerchantReputationRecord(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return nil end
    local data = NS.MerchantReputationData
    local record = data and data.recordsByItemID and data.recordsByItemID[itemID]
    if type(record) ~= "table" or (record.verified ~= true and record.candidate ~= true) then return nil end
    return record
end

function NS.GetMerchantReputationRecords()
    local recordsOut = {}
    local data = NS.MerchantReputationData
    if type(data) ~= "table" or type(data.recordsByItemID) ~= "table" then return recordsOut end
    for itemID, record in pairs(data.recordsByItemID) do
        if type(itemID) == "number" and type(record) == "table" and (record.verified == true or record.candidate == true) then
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

function NS.GetMerchantReputationVerificationCounts()
    local verified, candidates = 0, 0
    for _, record in pairs(NS.MerchantReputationData.recordsByItemID or {}) do
        if record.verified == true then verified = verified + 1
        elseif record.candidate == true then candidates = candidates + 1 end
    end
    return verified, candidates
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
