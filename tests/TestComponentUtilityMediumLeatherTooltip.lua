local frames = {}
CreateFrame = function()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = frame
    return frame
end
GetBuildInfo = function() return "1.60.1", "71427" end
Enum = { TooltipDataType = { Item = 1 } }
C_TradeSkillUI = {
    GetAllProfessionTradeSkillLines = function() return {} end,
    GetTradeSkillTexture = function() return nil end,
}
BarbaCraftDB = {}
local namespace = {}
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

local tooltip = { lines = {}, scripts = {} }
function tooltip:AddLine(line) self.lines[#self.lines + 1] = line end
function tooltip:HasScript(name) return name == "OnHide" end
function tooltip:HookScript(name, callback) self.scripts[name] = callback; return true end
function tooltip:IsShown() return true end
GameTooltip, ItemRefTooltip = tooltip, nil
local callbacks = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, callback) callbacks[#callbacks + 1] = callback end }
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
frames[#frames].scripts.OnEvent(frames[#frames], "PLAYER_LOGIN")
assert(#callbacks == 1, "the native item tooltip callback is installed once")
callbacks[1](tooltip, { id = 2319 })
assert(#tooltip.lines == 1, "all consuming professions are appended on one icon-only line")
local icons = tooltip.lines[1]
for _, nativeTexture in ipairs({ "136241", "136243", "133611", "136249", "INV_Misc_Pelt_Wolf_01" }) do
    assert(icons:find(nativeTexture, 1, true), "Medium Leather tooltip includes native profession texture " .. nativeTexture)
end
assert(not icons:find("AuctionFrame", 1, true), "the auction icon stays disabled without complete data coverage")
callbacks[1](tooltip, { id = 2319 })
assert(#tooltip.lines == 1, "repeated processing of the same item does not duplicate BarbaCraft icons")
print("TestComponentUtilityMediumLeatherTooltip.lua: all assertions passed")
