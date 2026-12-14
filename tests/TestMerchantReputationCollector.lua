local namespace = {
    MerchantReputationData = { recordsByItemID = {
        [248682] = { itemID = 248682 },
        [248683] = { itemID = 248683 },
    } },
}
namespace.GetMerchantReputationRecords = function()
    return { namespace.MerchantReputationData.recordsByItemID[248682], namespace.MerchantReputationData.recordsByItemID[248683] }
end
namespace.GetMerchantReputationItemName = function(itemID) return "Nom FR " .. itemID end
namespace.GetMerchantReputationItemIcon = function(itemID) return "icone-" .. itemID end

local requestedItems, requestedQuests, timers = {}, {}, {}
C_Item = {
    IsItemDataCachedByID = function() return false end,
    RequestLoadItemDataByID = function(itemID) requestedItems[#requestedItems + 1] = itemID end,
    DoesItemExistByID = function() return true end,
    GetItemInfo = function(itemID) return { itemLink = "item:" .. itemID, itemMinLevel = 10, itemDescription = "Forever" } end,
}
C_TooltipInfo = { GetItemByID = function(itemID) return { lines = { { leftText = "Tooltip " .. itemID, type = 1 } } } end }
C_QuestLog = {
    RequestLoadQuestByID = function(questID) requestedQuests[#requestedQuests + 1] = questID end,
    GetTitleForQuestID = function(questID) return "Quête " .. questID end,
    GetQuestObjectives = function() return { { text = "Livrer les objets", type = "item", numFulfilled = 0, numRequired = 1 } } end,
    IsQuestFlaggedCompleted = function() return false end,
}
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
GetBuildInfo = function() return "1.60.1", "71346", "date", 16001 end
time = function() return 100 end
BarbaCraftDB = { existingSetting = "preserved" }
SlashCmdList = {}
local collectorFrame
CreateFrame = function()
    local frame = { events = {} }
    function frame:RegisterEvent(event) self.events[#self.events + 1] = event end
    function frame:SetScript(name, callback) self[name] = callback end
    collectorFrame = frame
    return frame
end
assert(loadfile("MerchantReputationCollector.lua"))("BarbaCraft", namespace)

assert(#requestedItems == 0 and BarbaCraftDB.merchantReputationAudit == nil,
    "collector is passive and does not request or persist anything before explicit activation")
local queued = namespace.StartMerchantReputationAudit()
assert(queued == 2 and #requestedItems == 1 and requestedItems[1] == 248682,
    "explicit audit starts a bounded queue with one item request at a time")

collectorFrame.OnEvent(collectorFrame, "ITEM_DATA_LOAD_RESULT", 248682, true)
local saved = BarbaCraftDB.merchantReputationAudit.items[248682]
assert(saved.exists == true and saved.name == "Nom FR 248682" and saved.icon == "icone-248682")
assert(saved.tooltipLines[1].left == "Tooltip 248682" and saved.buildInfo.build == "71346")
assert(#requestedItems == 1, "the next request waits for the scheduled queue step")
timers[1]()
assert(#requestedItems == 2 and requestedItems[2] == 248683)

namespace.PauseMerchantReputationAudit()
collectorFrame.OnEvent(collectorFrame, "ITEM_DATA_LOAD_RESULT", 248683, true)
assert(BarbaCraftDB.merchantReputationAudit.status == "paused")
assert(BarbaCraftDB.merchantReputationAudit.items[248683].checked == true)
assert(#requestedItems == 2, "pausing lets the in-flight response finish but sends no further request")

collectorFrame.OnEvent(collectorFrame, "QUEST_DETAIL", 248682)
collectorFrame.OnEvent(collectorFrame, "QUEST_ACCEPTED", 4, 99001)
local remaining = namespace.StartMerchantReputationAudit()
assert(remaining == 0 and requestedQuests[1] == 99001,
    "resuming the audit reads quest data only after observing player acceptance of an item-started quest")
collectorFrame.OnEvent(collectorFrame, "QUEST_DATA_LOAD_RESULT", 99001, true)
local quest = BarbaCraftDB.merchantReputationAudit.quests[99001]
assert(quest.sourceItemID == 248682 and quest.title == "Quête 99001")
assert(quest.objectives[1].text == "Livrer les objets" and quest.completedAtCapture == false)
timers[2]()
assert(BarbaCraftDB.merchantReputationAudit.status == "complete")
assert(BarbaCraftDB.existingSetting == "preserved", "collector adds a separate SavedVariables key")

print("TestMerchantReputationCollector.lua: all assertions passed")
