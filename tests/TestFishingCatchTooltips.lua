local namespace = {}
local postCall, registeredType, tooltipFrame
Enum = { TooltipDataType = { Object = 4 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, callback)
    registeredType, postCall = kind, callback
end }
C_Map = { GetBestMapForUnit = function(unit) assert(unit == "player"); return 84 end }
local loadedNames = {}
local requested = {}
C_Item = {
    GetItemNameByID = function(itemID) return loadedNames[itemID] end,
    RequestLoadItemDataByID = function(itemID) requested[itemID] = true end,
}
CreateFrame = function()
    tooltipFrame = { events = {}, scripts = {} }
    function tooltipFrame:RegisterEvent(event) self.events[event] = true end
    function tooltipFrame:SetScript(name, callback) self.scripts[name] = callback end
    return tooltipFrame
end

assert(loadfile("FishingCatchTooltips.lua"))("BarbaCraft", namespace)
assert(registeredType == Enum.TooltipDataType.Object and type(postCall) == "function",
    "fishing observations register only through Blizzard's native Object tooltip post-call")
assert(namespace.GetVerifiedFishingCatchObservation(35591, 84) ~= nil and
    namespace.GetVerifiedFishingCatchObservation(35591, 85) == nil and
    namespace.GetVerifiedFishingCatchObservation(99999, 84) == nil,
    "observed fishing catches remain restricted to the verified object and Stormwind map")

local function makeTooltip()
    return {
        data = nil, lines = {}, showCount = 0,
        GetTooltipData = function(self) return self.data end,
        AddLine = function(self, text) self.lines[#self.lines + 1] = text end,
        Show = function(self) self.showCount = self.showCount + 1 end,
    }
end
local tooltip = makeTooltip()
tooltip.data = { type = Enum.TooltipDataType.Object, id = 35591 }
postCall(tooltip, tooltip.data)
assert(requested[6289] and requested[6308] and requested[6291] and #tooltip.lines == 0,
    "unavailable localized item names are requested asynchronously without inventing labels")
loadedNames[6289] = "Vivaneau à longue mâchoire cru"
tooltipFrame.scripts.OnEvent(tooltipFrame, "GET_ITEM_INFO_RECEIVED", 6289, true)
assert(#tooltip.lines == 2 and tooltip.lines[1] == "Vivaneau à longue mâchoire cru" and
    tooltip.lines[2]:find("fréquence non établie", 1, true),
    "a loaded catch name and a clear no-rate note are appended to the current native object tooltip")
postCall(tooltip, tooltip.data)
assert(#tooltip.lines == 2, "rebuilding the same tooltip does not duplicate observed catches")

local recycled = makeTooltip()
recycled.data = { type = Enum.TooltipDataType.Object, id = 35591 }
postCall(recycled, recycled.data)
local recycledLineCount = #recycled.lines
recycled.data = { type = Enum.TooltipDataType.Object, id = 77 }
loadedNames[6308] = "Poisson-chat moustachu cru"
tooltipFrame.scripts.OnEvent(tooltipFrame, "GET_ITEM_INFO_RECEIVED", 6308, true)
assert(#recycled.lines == recycledLineCount, "an asynchronous item response cannot write into a recycled unrelated tooltip")

local unrelated = makeTooltip()
unrelated.data = { type = Enum.TooltipDataType.Item, id = 35591 }
postCall(unrelated, unrelated.data)
assert(#unrelated.lines == 0, "item tooltips and unrelated tooltip data types are left untouched")
print("TestFishingCatchTooltips.lua: all assertions passed")
