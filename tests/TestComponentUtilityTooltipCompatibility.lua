local frames = {}
local supportedEvents = {
    QUEST_DATA_LOAD_RESULT = true, SKILL_LINES_CHANGED = true, NEW_RECIPE_LEARNED = true,
    PLAYER_LOGIN = true, GLOBAL_MOUSE_UP = true, GET_ITEM_INFO_RECEIVED = true,
    PLAYER_LEVEL_UP = true, BAG_UPDATE_DELAYED = true, PLAYERBANKSLOTS_CHANGED = true,
    BANKFRAME_OPENED = true, BANKFRAME_CLOSED = true,
}
CreateFrame = function()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event)
        assert(supportedEvents[event], "tooltip controller uses a documented Forever event: " .. tostring(event))
        self.events[event] = true
    end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = frame
    return frame
end

local function makeTooltip(hookResult)
    local tooltip = { lines = {}, scripts = {}, shown = true, hookResult = hookResult, getItemCalls = 0 }
    function tooltip:HasScript(name) return name == "OnHide" end
    function tooltip:HookScript(name, callback)
        if name == "OnTooltipSetItem" or name == "OnTooltipCleared" then
            error("bad argument #2 to '?' (Usage: local success = self:HookScript(scriptTypeName, script [, bindingType]))")
        end
        assert(name == "OnHide", "only the native tooltip visibility script is hooked")
        if self.hookResult == true then self.scripts[name] = callback end
        return self.hookResult
    end
    function tooltip:AddLine(line, r, g, b)
        self.lines[#self.lines + 1] = line
        self.lastColor = { r, g, b }
        self.colors = self.colors or {}
        self.colors[#self.lines] = self.lastColor
    end
    function tooltip:GetItem()
        self.getItemCalls = self.getItemCalls + 1
        return "Tissu test", "|Hitem:12203|h[Tissu test]|h"
    end
    function tooltip:IsShown() return self.shown end
    return tooltip
end

local legacyTooltip = makeTooltip(false)
local legacyOK, legacyError = pcall(function()
    legacyTooltip:HookScript("OnTooltipSetItem", function() end)
end)
assert(not legacyOK and legacyError:find("HookScript", 1, true),
    "the fixture reproduces Forever rejecting the removed OnTooltipSetItem widget script")

Enum = { TooltipDataType = { Item = 1 } }
GameTooltip = makeTooltip(true)
ItemRefTooltip = makeTooltip(false)
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(tooltipType, callback)
    postCalls[#postCalls + 1] = { tooltipType = tooltipType, callback = callback }
end }
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
    tooltip:AddLine("Ligne d’un autre addon")
end)
TooltipUtil = { GetDisplayedItem = function() return "Tissu test", "|Hitem:12203|h[Tissu test]|h", 12203 end }
GetBuildInfo = function() return "1.60.1", "71427" end
local openedItem
local namespace = {
    GetComponentUtilityInfo = function(itemID)
        local profession = itemID == 12204 and { id = 165 } or { id = 171, icon = "Interface\\Icons\\Trade_Cooking" }
        return { professions = { profession }, demands = {}, canRecommendAuction = false }
    end,
}
assert(loadfile("MerchantMarkers.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
local controller = frames[#frames]
assert(controller.events.PLAYER_LOGIN and controller.events.GLOBAL_MOUSE_UP,
    "the hook controller registers only supported Forever events")
assert(controller.events.GET_ITEM_INFO_RECEIVED, "asynchronous localized item data uses a supported event")
assert(controller.events.PLAYER_LEVEL_UP and controller.events.BAG_UPDATE_DELAYED and
    controller.events.PLAYERBANKSLOTS_CHANGED and controller.events.BANKFRAME_OPENED and
    controller.events.BANKFRAME_CLOSED and not controller.events.PLAYER_SKILL_UPDATE,
    "all detail refresh events use known client event names and reject the invalid skill event")
controller.scripts.OnEvent(controller, "PLAYER_LOGIN")
controller.scripts.OnEvent(controller, "PLAYER_LOGIN")
assert(#postCalls == 2 and postCalls[2].tooltipType == Enum.TooltipDataType.Item,
    "BarbaCraft registers alongside an existing add-on tooltip callback")
assert(GameTooltip.__BarbaCraftComponentHook == true,
    "the marker is set only when HookScript confirms a successful OnHide hook")
assert(ItemRefTooltip.__BarbaCraftComponentHook == nil,
    "a false HookScript result leaves the tooltip marker unset")

local postCall = postCalls[2].callback
postCalls[1].callback(GameTooltip, { id = 12203 })
postCall(GameTooltip, { id = 12203 })
local hint = "Alt + clic gauche : plus d'infos."
assert(#GameTooltip.lines == 4 and GameTooltip.lines[1] == "Ligne d’un autre addon" and GameTooltip.lines[4] == hint,
    "BarbaCraft leaves another add-on's native tooltip line intact")
assert(GameTooltip.lines[2]:find("|TInterface\\Icons\\Trade_Cooking:16:16:0:0|t", 1, true),
    "the existing native icon presentation is retained")
-- Forever's TOOLTIP_DATA_UPDATE rebuild clears every line and replays the
-- registered post-calls. The icon line has to be present in that second build.
GameTooltip.lines = { "Ligne native reconstruite" }
postCalls[1].callback(GameTooltip, { id = 12203 })
postCall(GameTooltip, { id = 12203 })
assert(#GameTooltip.lines == 5 and GameTooltip.lines[5] == hint and GameTooltip.lines[3]:find("|TInterface\\Icons\\Trade_Cooking:16:16:0:0|t", 1, true),
    "item tooltip icons are restored after the native asynchronous rebuild")
GameTooltip.lines = { "Nouvel objet natif" }
postCall(GameTooltip, { id = 12204 })
assert(#GameTooltip.lines == 4 and GameTooltip.lines[2]:find("133611", 1, true) and
    not GameTooltip.lines[2]:find("Trade_Cooking", 1, true),
    "rapid item changes use only the current object's icon data")
GameTooltip.scripts.OnHide(GameTooltip)
GameTooltip.lines = {}
postCalls[1].callback(GameTooltip, { id = 12203 })
postCall(GameTooltip, { id = 12203 })
assert(#GameTooltip.lines == 4, "the OnHide hook resets the per-display marker for tooltip reuse")

ItemRefTooltip.hookResult = true
postCall(ItemRefTooltip, { id = 12203 })
assert(ItemRefTooltip.__BarbaCraftComponentHook == true,
    "a tooltip can be marked after a later successful hook installation")

namespace.ShowComponentUtilityDetail = function(itemID) openedItem = itemID end
local altDown, shiftDown = true, false
IsAltKeyDown = function() return altDown end
IsShiftKeyDown = function() return shiftDown end
controller.scripts.OnEvent(controller, "GLOBAL_MOUSE_UP", "LeftButton")
assert(openedItem == 12203 and GameTooltip.getItemCalls == 0,
    "Alt + left mouse-up uses the modern TooltipUtil item API to open the displayed item")
openedItem = nil
shiftDown = true
controller.scripts.OnEvent(controller, "GLOBAL_MOUSE_UP", "LeftButton")
assert(openedItem == nil, "Alt + Shift + left click remains available for native chat-link behavior")
shiftDown, altDown = false, false
controller.scripts.OnEvent(controller, "GLOBAL_MOUSE_UP", "LeftButton")
assert(openedItem == nil, "ordinary left clicks keep their native behavior")

local titles, requests = {}, {}
C_QuestLog = {
    GetTitleForQuestID = function(id) return titles[id] end,
    RequestLoadQuestByID = function(id) requests[id] = (requests[id] or 0) + 1 end,
    IsQuestFlaggedCompleted = function() error("display must not consult completion") end,
}
GetQuestDifficultyColor = function(level) return { r = level == 60 and 1 or 0, g = 0.8, b = 0.1 } end
local objectives = { { questID = 92911, level = 15 }, { questID = 7894, level = 60 }, { questID = 7894, level = 60 } }
namespace.GetComponentUtilityTooltipInfo = function(id)
    if id == 4363 then return { professions = {}, questObjectives = objectives } end
    return { professions = {}, demands = { quest_indirect = true } }
end
local data = { id = 4363 }
local rebuilds = 0
function GameTooltip:GetPrimaryTooltipData() return data end
function GameTooltip:GetProcessingTooltipInfo() return self.processing end
function GameTooltip:RefreshData()
    rebuilds = rebuilds + 1
    self.lines = { "Ligne native" }
    postCalls[1].callback(self, data)
    postCall(self, data)
end
GameTooltip:RefreshData()
assert(#GameTooltip.lines == 4 and GameTooltip.lines[4] == hint and requests[92911] == 1 and requests[7894] == 1,
    "without a confirmed title there are no empty or invented lines")
titles[92911], titles[7894] = "La récolte des moissonneurs", "Modulateurs de cuivre"
controller.scripts.OnEvent(controller, "QUEST_DATA_LOAD_RESULT", 92911, true)
assert(rebuilds == 2 and #GameTooltip.lines == 6 and GameTooltip.lines[2] == "Ligne d’un autre addon")
assert(GameTooltip.lines[3]:find("AvailableQuestIcon", 1, true) and
    GameTooltip.lines[3]:find("[15] La récolte des moissonneurs", 1, true) and
    GameTooltip.lines[4]:find("[60] Modulateurs de cuivre", 1, true) and GameTooltip.colors[4][1] == 1,
    "each direct quest gets one native difficulty-colored line alongside the other add-on")
GameTooltip.processing = { append = true }
postCall(GameTooltip, data)
GameTooltip.processing = nil
assert(#GameTooltip.lines == 6 and GameTooltip.lines[6] == hint, "appended tooltip blocks cannot duplicate the primary item markers or footer")
data = { id = 4364 }
controller.scripts.OnEvent(controller, "QUEST_DATA_LOAD_RESULT", 7894, true)
assert(rebuilds == 2, "a late quest response cannot rebuild a replacement item")

assert(loadfile("VerifiedRecipeDemands.lua"))("BarbaCraft", namespace)
local wool = namespace.VerifiedRecipeDemands.questsByItem[2592]
assert(#wool == 10)
local woolObjectives = { { questID = 99, level = 59 }, { questID = 100, level = 60 } }
for _, objective in ipairs(wool) do woolObjectives[#woolObjectives + 1] = objective end
namespace.GetComponentUtilityTooltipInfo = function(id)
    if id == 2592 then return { professions = {}, questObjectives = woolObjectives } end
end
titles[99], titles[100] = "Un don de laine", "Un autre don"
data = { id = 2592 }
GameTooltip:RefreshData()
assert(#GameTooltip.lines == 6 and GameTooltip.lines[6] == hint, "only resolved quest titles are shown")
for _, objective in ipairs(wool) do
    local id = objective.questID
    titles[id] = "Un don de laine"
    controller.scripts.OnEvent(controller, "QUEST_DATA_LOAD_RESULT", id, true)
    assert(#GameTooltip.lines == 7 and GameTooltip.lines[7] == hint, "newly resolved aliases join their existing display group")
    assert(GameTooltip.lines[3]:find("[59] Un don de laine", 1, true) and
        GameTooltip.lines[4]:find("[60] Un autre don", 1, true) and
        GameTooltip.lines[5]:find("[60] Un don de laine", 1, true))
end
assert(#wool == 10 and #woolObjectives == 12, "grouping leaves the original objective rows untouched")

function GameTooltip:SetOwner(owner) self.owner, self.lines = owner, {} end
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:SetText(line) self.lines = { line } end
function GameTooltip:Show() self.shown = true end
local marker = { __BarbaCraftDemandItemID = 2592 }
titles[wool[1].questID] = nil
namespace.ShowComponentQuestMarkerTooltip(GameTooltip, marker, 2592)
assert(#GameTooltip.lines == 3 and GameTooltip.lines[3]:find("[60] Un don de laine", 1, true))
titles[wool[1].questID] = "Un don de laine"
controller.scripts.OnEvent(controller, "QUEST_DATA_LOAD_RESULT", wool[1].questID, true)
assert(#GameTooltip.lines == 3, "the recipe marker tooltip redraws without repeated quest lines")
print("TestComponentUtilityTooltipCompatibility.lua: all assertions passed")
