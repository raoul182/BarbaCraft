local _, NS = ...

-- Disabled by default. A player must explicitly start the bounded audit with
-- /bcmerchant audit start. It never uses an item or changes a quest state.
local driver = CreateFrame("Frame")
driver:RegisterEvent("ITEM_DATA_LOAD_RESULT")
driver:RegisterEvent("QUEST_DETAIL")
driver:RegisterEvent("QUEST_FINISHED")
driver:RegisterEvent("QUEST_ACCEPTED")
driver:RegisterEvent("QUEST_DATA_LOAD_RESULT")
driver:RegisterEvent("QUEST_TURNED_IN")

local audit
local itemQueue, itemIndex, questQueue, questIndex = {}, 1, {}, 1
local activeKind, activeID
local pendingStarterItemID
local queuedQuestIDs = {}

local function ensureAudit()
    if type(BarbaCraftDB) ~= "table" then BarbaCraftDB = {} end
    if type(BarbaCraftDB.merchantReputationAudit) ~= "table" then
        BarbaCraftDB.merchantReputationAudit = { items = {}, quests = {} }
    end
    local data = BarbaCraftDB.merchantReputationAudit
    data.items = type(data.items) == "table" and data.items or {}
    data.quests = type(data.quests) == "table" and data.quests or {}
    return data
end

local function tooltipLines(itemID)
    if not C_TooltipInfo or type(C_TooltipInfo.GetItemByID) ~= "function" then return nil end
    local tooltip = C_TooltipInfo.GetItemByID(itemID)
    if type(tooltip) ~= "table" or type(tooltip.lines) ~= "table" then return nil end
    local lines = {}
    for index = 1, math.min(#tooltip.lines, 20) do
        local line = tooltip.lines[index]
        if type(line) == "table" then
            local left = type(line.leftText) == "string" and line.leftText:sub(1, 240) or nil
            local right = type(line.rightText) == "string" and line.rightText:sub(1, 120) or nil
            if left or right then lines[#lines + 1] = { left = left, right = right, type = line.type } end
        end
    end
    return lines
end

local function saveItem(itemID, success)
    local record = NS.MerchantReputationData.recordsByItemID[itemID]
    local exists
    if C_Item and type(C_Item.DoesItemExistByID) == "function" then
        exists = C_Item.DoesItemExistByID(itemID)
    end
    local info = C_Item and type(C_Item.GetItemInfo) == "function" and C_Item.GetItemInfo(itemID) or nil
    local name = NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(itemID, record)
    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(itemID, record)
    local version, build, buildDate, interface
    if type(GetBuildInfo) == "function" then version, build, buildDate, interface = GetBuildInfo() end
    audit.items[itemID] = {
        itemID = itemID,
        checked = true,
        exists = exists,
        success = success == true,
        validation = success == true and exists == true and "client_item_data_confirmed"
            or success == true and exists == false and "client_reports_item_absent"
            or "item_data_request_failed_or_incomplete",
        confidence = success == true and exists == true and "client" or "insufficient",
        name = name,
        icon = icon,
        itemLink = type(info) == "table" and info.itemLink or nil,
        requiredLevel = type(info) == "table" and info.itemMinLevel or nil,
        description = type(info) == "table" and info.itemDescription or nil,
        tooltipLines = success and tooltipLines(itemID) or nil,
        source = "WoW Forever client item API / C_TooltipInfo.GetItemByID",
        buildInfo = { version = version, build = build, date = buildDate, interface = interface },
        capturedAt = time and time() or nil,
    }
end

local function saveQuest(questID, success)
    local data = audit.quests[questID] or { questID = questID }
    if success and C_QuestLog then
        if type(C_QuestLog.GetTitleForQuestID) == "function" then
            data.title = C_QuestLog.GetTitleForQuestID(questID)
        end
        if type(C_QuestLog.GetQuestObjectives) == "function" then
            local objectives = C_QuestLog.GetQuestObjectives(questID)
            if type(objectives) == "table" then
                data.objectives = {}
                for _, objective in ipairs(objectives) do
                    data.objectives[#data.objectives + 1] = {
                        text = objective.text,
                        type = objective.type,
                        numFulfilled = objective.numFulfilled,
                        numRequired = objective.numRequired,
                    }
                end
            end
        end
        if type(C_QuestLog.IsQuestFlaggedCompleted) == "function" then
            data.completedAtCapture = C_QuestLog.IsQuestFlaggedCompleted(questID)
        end
    end
    data.success = success == true
    data.validation = success == true and "client_quest_data_loaded" or "quest_data_request_failed"
    data.confidence = success == true and "client" or "insufficient"
    data.source = "WoW Forever C_QuestLog after player-accepted quest"
    data.capturedAt = time and time() or nil
    audit.quests[questID] = data
end

local function scheduleNext()
    if audit and audit.status == "running" and C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.1, function() NS.MerchantReputationCollectorNext() end)
    elseif audit and audit.status == "running" then
        NS.MerchantReputationCollectorNext()
    end
end

function NS.MerchantReputationCollectorNext()
    if not audit or audit.status ~= "running" or activeID then return end

    if itemIndex <= #itemQueue then
        local itemID = itemQueue[itemIndex]
        itemIndex = itemIndex + 1
        activeKind, activeID = "item", itemID
        if C_Item and type(C_Item.IsItemDataCachedByID) == "function" and C_Item.IsItemDataCachedByID(itemID) then
            saveItem(itemID, true)
            activeKind, activeID = nil, nil
            scheduleNext()
            return
        end
        if not C_Item or type(C_Item.RequestLoadItemDataByID) ~= "function" then
            audit.status = "paused_api_unavailable"
            audit.error = "C_Item.RequestLoadItemDataByID indisponible"
            activeKind, activeID = nil, nil
            return
        end
        C_Item.RequestLoadItemDataByID(itemID)
        return -- One outstanding item request at a time; the result event advances the queue.
    end

    if questIndex <= #questQueue then
        local quest = questQueue[questIndex]
        questIndex = questIndex + 1
        activeKind, activeID = "quest", quest.questID
        audit.quests[quest.questID] = audit.quests[quest.questID] or { questID = quest.questID }
        audit.quests[quest.questID].sourceItemID = quest.sourceItemID
        if not C_QuestLog or type(C_QuestLog.RequestLoadQuestByID) ~= "function" then
            audit.status = "paused_api_unavailable"
            audit.error = "C_QuestLog.RequestLoadQuestByID indisponible"
            activeKind, activeID = nil, nil
            return
        end
        C_QuestLog.RequestLoadQuestByID(quest.questID)
        return
    end

    audit.status = "complete"
end

function NS.StartMerchantReputationAudit()
    audit = ensureAudit()
    if audit.status == "paused" and #itemQueue > 0 then
        audit.status = "running"
        if not activeID then NS.MerchantReputationCollectorNext() end
        return math.max(0, #itemQueue - itemIndex + 1)
    end
    itemQueue, itemIndex, questQueue, questIndex = {}, 1, {}, 1
    queuedQuestIDs = {}
    activeKind, activeID = nil, nil
    for _, record in ipairs(NS.GetMerchantReputationRecords()) do
        if not (audit.items[record.itemID] and audit.items[record.itemID].checked == true) then
            itemQueue[#itemQueue + 1] = record.itemID
        end
    end
    audit.status = "running"
    audit.startedAt = audit.startedAt or (time and time() or 0)
    audit.queuedItems = #itemQueue
    audit.error = nil
    NS.MerchantReputationCollectorNext()
    return #itemQueue
end

function NS.PauseMerchantReputationAudit()
    if not audit then audit = ensureAudit() end
    audit.status = "paused"
    return activeID
end

local function addAcceptedItemQuest(questID)
    if not audit or not pendingStarterItemID or type(questID) ~= "number" then return end
    local record = NS.MerchantReputationData.recordsByItemID[pendingStarterItemID]
    if not record then return end
    if not audit.quests[questID] and not queuedQuestIDs[questID] then
        questQueue[#questQueue + 1] = { questID = questID, sourceItemID = pendingStarterItemID }
        queuedQuestIDs[questID] = true
    end
    if audit.status == "complete" then
        audit.status = "running"
        if not activeID then NS.MerchantReputationCollectorNext() end
    end
end

driver:SetScript("OnEvent", function(_, event, first, second)
    if event == "QUEST_DETAIL" then
        pendingStarterItemID = type(first) == "number" and first or nil
        return
    end
    if event == "QUEST_FINISHED" then
        pendingStarterItemID = nil
        return
    end
    if event == "QUEST_ACCEPTED" then
        local questID = type(second) == "number" and second or first
        addAcceptedItemQuest(questID)
        pendingStarterItemID = nil
        return
    end
    if event == "QUEST_TURNED_IN" then
        local quest = audit and audit.quests[first]
        if quest then
            quest.turnedInAt = time and time() or 0
            quest.completedAtCapture = true
        end
        return
    end
    if not audit or first ~= activeID then return end
    if event == "ITEM_DATA_LOAD_RESULT" and activeKind == "item" then
        saveItem(first, second == true)
        activeKind, activeID = nil, nil
        if audit.status == "running" then scheduleNext() end
    elseif event == "QUEST_DATA_LOAD_RESULT" and activeKind == "quest" then
        saveQuest(first, second == true)
        activeKind, activeID = nil, nil
        if audit.status == "running" then scheduleNext() end
    end
end)

SLASH_BARBACRAFTMERCHANT1 = "/bcmerchant"
SlashCmdList.BARBACRAFTMERCHANT = function(message)
    local action = string.lower(message or ""):match("^%s*audit%s+(%S+)")
    if action == "start" then
        local count = NS.StartMerchantReputationAudit()
        print("BarbaCraft : audit démarré, " .. tostring(count) .. " ID d'objet en attente. Un appel est envoyé à la fois; les observations seront écrites dans BarbaCraftDB.merchantReputationAudit.")
    elseif action == "pause" then
        local pending = NS.PauseMerchantReputationAudit()
        print("BarbaCraft : audit en pause. Requête en attente : " .. tostring(pending or "aucune") .. "; elle finira sans lancer la suivante. Relancez start pour continuer.")
    elseif action == "status" then
        local data = ensureAudit()
        local checked, questCount = 0, 0
        for _ in pairs(data.items) do checked = checked + 1 end
        for _ in pairs(data.quests) do questCount = questCount + 1 end
        print("BarbaCraft : audit " .. tostring(data.status or "inactif") .. "; objets capturés : " .. checked .. "; quêtes capturées : " .. questCount .. ".")
    else
        print("BarbaCraft : commandes disponibles : /bcmerchant audit start | pause | status. Les données s'exportent via BarbaCraftDB dans les SavedVariables après fermeture du jeu.")
    end
end

NS.MerchantReputationCollector = { frame = driver }
