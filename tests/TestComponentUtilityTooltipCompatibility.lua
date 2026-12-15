local frames = {}
local supportedEvents = { PLAYER_LOGIN = true, GLOBAL_MOUSE_UP = true, GET_ITEM_INFO_RECEIVED = true }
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
    function tooltip:AddLine(line) self.lines[#self.lines + 1] = line end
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
    GetComponentUtilityInfo = function()
        return { professions = { { id = 171, icon = "Interface\\Icons\\Trade_Cooking" } }, demands = {}, canRecommendAuction = false }
    end,
}
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
local controller = frames[#frames]
assert(controller.events.PLAYER_LOGIN and controller.events.GLOBAL_MOUSE_UP,
    "the hook controller registers only supported Forever events")
assert(controller.events.GET_ITEM_INFO_RECEIVED, "asynchronous localized item data uses a supported event")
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
postCall(GameTooltip, { id = 12203 })
assert(#GameTooltip.lines == 2 and GameTooltip.lines[1] == "Ligne d’un autre addon",
    "BarbaCraft leaves another add-on's native tooltip line intact")
assert(GameTooltip.lines[2]:find("|TInterface\\Icons\\Trade_Cooking:16:16:0:0|t", 1, true),
    "the existing native icon presentation is retained")
GameTooltip.scripts.OnHide(GameTooltip)
GameTooltip.lines = {}
postCalls[1].callback(GameTooltip, { id = 12203 })
postCall(GameTooltip, { id = 12203 })
assert(#GameTooltip.lines == 2, "the OnHide hook resets the per-display marker for tooltip reuse")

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
print("TestComponentUtilityTooltipCompatibility.lua: all assertions passed")
