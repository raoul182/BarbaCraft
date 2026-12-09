local _, NS = ...

local function getBagRange()
    if not Enum or not Enum.BagIndex or type(Enum.BagIndex.Backpack) ~= "number" then
        return nil, nil
    end
    if not Constants or not Constants.InventoryConstants or type(Constants.InventoryConstants.NumBagSlots) ~= "number" then
        return nil, nil
    end
    local first = Enum.BagIndex.Backpack
    local last = Constants.InventoryConstants.NumBagSlots
    if last < first or last > first + 4 then
        return nil, nil
    end
    return first, last
end

local function addContainer(counts, bag)
    local slotsOK, slotCount = pcall(C_Container.GetContainerNumSlots, bag)
    if not slotsOK or type(slotCount) ~= "number" or slotCount < 0 or slotCount ~= math.floor(slotCount) then
        return false
    end
    for slot = 1, slotCount do
        local infoOK, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if not infoOK then return false end
        if info ~= nil then
            if type(info) ~= "table" or type(info.itemID) ~= "number" or info.itemID <= 0 or
                type(info.stackCount) ~= "number" or info.stackCount < 1 or info.stackCount ~= math.floor(info.stackCount) then
                return false
            end
            counts[info.itemID] = (counts[info.itemID] or 0) + info.stackCount
        end
    end
    return true
end

function NS.InvalidateInventory()
    NS.InventoryCache = nil
    NS.InventoryCacheValid = false
end

function NS.GetCarriedItemCounts()
    if NS.InventoryCacheValid then
        return NS.InventoryCache
    end

    if not C_Container or type(C_Container.GetContainerNumSlots) ~= "function" or type(C_Container.GetContainerItemInfo) ~= "function" then
        return nil
    end

    local firstBag, lastBag = getBagRange()
    if firstBag == nil or lastBag < firstBag then
        if NS.ReportIssue then NS.ReportIssue("bag-range", "Impossible de déterminer les sacs transportés") end
        return nil
    end

    local counts = {}
    for bag = firstBag, lastBag do
        if not addContainer(counts, bag) then
            if NS.ReportIssue then NS.ReportIssue("bag-read", "Lecture incomplète des sacs ordinaires") end
            return nil
        end
    end

    -- The reagent bag is a carried container too. It is intentionally scanned
    -- by its explicit enum value, never by extending the range into bank slots.
    local reagentBag = Enum.BagIndex.ReagentBag
    if type(reagentBag) == "number" and reagentBag >= firstBag and reagentBag <= lastBag then
        -- Already included in the ordinary range.
    elseif type(reagentBag) == "number" then
        if reagentBag < firstBag or reagentBag > firstBag + 5 or not addContainer(counts, reagentBag) then
            if NS.ReportIssue then NS.ReportIssue("reagent-bag-read", "Lecture du sac de composants impossible") end
            return nil
        end
    else
        if NS.ReportIssue then NS.ReportIssue("reagent-bag-enum", "Le sac de composants ne peut pas être vérifié par cette API") end
        return nil
    end

    NS.InventoryCache = counts
    NS.InventoryCacheValid = true
    return counts
end
