local frames = {}
CreateFrame = function()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = frame
    return frame
end
GetBuildInfo = function() return "1.60.1", "71346" end
Enum = { TooltipDataType = { Item = 1 } }
C_TradeSkillUI = { GetAllProfessionTradeSkillLines = function() return { 171 } end,
    GetTradeSkillTexture = function() return "Interface\\Icons\\Trade_Cooking" end }
BarbaCraftDB = {}
local namespace = { RecipeDemandData = { classicQuestItems = {}, commissions = {} }, MerchantReputationData = { recordsByItemID = {} } }
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)
assert(namespace.StoreComponentUtilityProfession(171, "Cuisine", 120, {
    { recipeID = 1, outputItemID = 500, name = "Plat", learned = true, canSkillUp = true,
        relativeDifficulty = "yellow", reagents = { { itemID = 12203, quantity = 2 } } },
}, true))

local tooltip = { lines = {}, scripts = {}, shown = true }
function tooltip:HasScript(name) return name == "OnHide" end
function tooltip:HookScript(name, callback)
    assert(name == "OnHide", "legacy tooltip scripts are never hooked")
    self.scripts[name] = callback
    return true
end
function tooltip:AddLine(line) self.lines[#self.lines + 1] = line end
function tooltip:GetItem() return "Viande de loup rouge", "|Hitem:12203|h[Viande de loup rouge]|h" end
function tooltip:IsShown() return self.shown end
GameTooltip = tooltip
ItemRefTooltip = nil
local postCall
TooltipDataProcessor = { AddTooltipPostCall = function(_, callback) postCall = callback end }
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
local hooks = frames[#frames]
hooks.scripts.OnEvent(hooks, "PLAYER_LOGIN")
postCall(tooltip, { id = 12203 })
assert(#tooltip.lines == 1, "tooltip icons are not duplicated by both native post-call routes")
postCall(tooltip, { id = 12203 })
assert(#tooltip.lines == 1, "repeated post-calls for the same display do not duplicate the icon line")
assert(tooltip.lines[1]:find("|TInterface\\Icons\\Trade_Cooking:16:16:0:0|t", 1, true),
    "native profession textures are rendered at the established indicator size")
assert(not tooltip.lines[1]:find("AuctionFrame", 1, true), "partial coverage never shows an auction icon")
assert(tooltip.__BarbaCraftComponentHook == true, "the per-tooltip marker follows successful OnHide hook installation")
assert(tooltip.scripts.OnTooltipSetItem == nil and tooltip.scripts.OnTooltipCleared == nil,
    "the removed tooltip item scripts are not installed")
tooltip.scripts.OnHide(tooltip)
tooltip.lines = {}
postCall(tooltip, { id = 12203 })
assert(#tooltip.lines == 1, "the reused tooltip receives one icon line after clearing")
print("TestComponentUtilityPresentation.lua: all assertions passed")
