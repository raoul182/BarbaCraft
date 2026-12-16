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
assert(loadfile("MerchantMarkers.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
local hooks = frames[#frames]
hooks.scripts.OnEvent(hooks, "PLAYER_LOGIN")
postCall(tooltip, { id = 12203 })
local hint = "Alt + clic gauche : plus d'infos."
assert(#tooltip.lines == 3 and tooltip.lines[2] == " " and tooltip.lines[3] == hint,
    "the shortcut hint follows the icon line with a gap")
tooltip.lines = { "Ligne native reconstruite" }
postCall(tooltip, { id = 12203 })
assert(#tooltip.lines == 4 and tooltip.lines[4] == hint, "a native rebuild restores the icon and the single hint")
assert(tooltip.lines[2]:find("|TInterface\\Icons\\Trade_Cooking:16:16:0:0|t", 1, true),
    "native profession textures are rendered at the established indicator size")
assert(not tooltip.lines[1]:find("AuctionFrame", 1, true), "partial coverage never shows an auction icon")
assert(tooltip.__BarbaCraftComponentHook == true, "the per-tooltip marker follows successful OnHide hook installation")
assert(tooltip.scripts.OnTooltipSetItem == nil and tooltip.scripts.OnTooltipCleared == nil,
    "the removed tooltip item scripts are not installed")
tooltip.scripts.OnHide(tooltip)
tooltip.lines = {}
postCall(tooltip, { id = 12203 })
assert(#tooltip.lines == 3 and tooltip.lines[3] == hint, "the reused tooltip receives one icon line and one hint")

namespace.GetMerchantReputationFactionTabardIcon = function() return "Interface\\Icons\\MerchantFactionTabard" end
namespace.GetComponentUtilityInfo = function()
    return {
        professions = {
            { id = 171, icon = "Interface\\Icons\\Trade_Alchemy" },
            { id = 171, icon = "Interface\\Icons\\Trade_Alchemy" },
        },
        demands = { quest_indirect = true, commission_indirect = true, crate_indirect = true },
    }
end
namespace.GetComponentUtilityTooltipInfo = function(itemID) return namespace.GetComponentUtilityInfo(itemID) end
tooltip.scripts.OnHide(tooltip)
tooltip.lines = {}
postCall(tooltip, { id = 40 })
assert(tooltip.lines[1] == "|TInterface\\Icons\\Trade_Alchemy:16:16:0:0|t",
    "indirect crafting demand adds no direct-demand icons and duplicate professions collapse")
namespace.GetComponentUtilityInfo = function()
    return { professions = {}, demands = { quest = true, commission = true, crate = true },
        questObjectives = { { questID = 92911, amount = 4, level = 15 } } }
end
C_QuestLog = { GetTitleForQuestID = function() return "La récolte des moissonneurs" end }
tooltip.scripts.OnHide(tooltip)
tooltip.lines = {}
postCall(tooltip, { id = 41 })
C_Texture = { GetAtlasInfo = function() error("demand icons must not look up a substitute atlas") end }
tooltip.lines = {}
postCall(tooltip, { id = 41 })
assert(#tooltip.lines == 4 and tooltip.lines[4] == hint and
    tooltip.lines[1] == "|T134327:16:16:0:0|t |T236994:16:16:0:0|t" and
    tooltip.lines[2]:find("AvailableQuestIcon", 1, true) and tooltip.lines[2]:find("[15] La récolte des moissonneurs", 1, true),
    "native object textures are used at their complete extent before the quest line and hint")
namespace.GetComponentUtilityInfo = function() return { canRecommendAuction = true } end
tooltip.lines = { "Ligne native" }
postCall(tooltip, { id = 42 })
assert(#tooltip.lines == 1, "unrelated item tooltips receive no shortcut hint or auction icon")

local previousCreateFrame, inserted = CreateFrame, 0
CreateFrame = function(...)
    local frame = previousCreateFrame(...)
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:IsShown() return self.shown end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:CreateFontString()
        self.label = {
            SetFont = function(self, path, size) self.font, self.size = path, size; return true end,
            SetPoint = function() end,
            SetText = function(self, value) self.text = value end,
            SetTextColor = function(self, ...) self.color = { ... } end,
            GetStringWidth = function() return 141 end,
            GetStringHeight = function() return 11 end,
        }
        return self.label
    end
    return frame
end
function tooltip:GetLeftLine() return { GetLineHeight = function() return 12 end } end
function tooltip:GetMinimumWidth() return self.minimumWidth or 140 end
function tooltip:GetCustomLineSpacing() return 2 end
function tooltip:NumLines() return #self.lines end
function tooltip:GetProcessingTooltipInfo() return self.processing end
GameTooltip_InsertFrame = function(owner, frame, padding)
    assert(owner == tooltip and padding == 4 and frame.width == 141 and frame.height == 11)
    owner.footer = frame
    frame:Show()
    inserted = inserted + 1
end
namespace.GetComponentUtilityInfo = function()
    return { professions = {}, demands = { commission = true } }
end
tooltip.lines = { "Ligne native" }
postCall(tooltip, { id = 41 })
assert(inserted == 1 and #tooltip.lines == 2 and tooltip.footer.label.text == hint and
    tooltip.footer.label.font:find("Barlow-Italic.ttf", 1, true) and tooltip.footer.label.size == 11)
tooltip.processing = { append = true }
postCall(tooltip, { id = 41 })
assert(inserted == 1, "comparison blocks do not append another hint")
tooltip.processing = nil
local footer = tooltip.footer
footer:Hide() -- Native clearing removes an inserted frame before the rebuild.
tooltip.lines = { "Ligne native reconstruite" }
postCall(tooltip, { id = 41 })
assert(inserted == 2 and tooltip.footer == footer, "the native rebuild reuses the same footer")
tooltip.scripts.OnHide(tooltip)
assert(not footer:IsShown())
local secret = {}
issecretvalue = function(value) return value == secret end
tooltip.minimumWidth = secret
tooltip.lines = { "Ligne native" }
postCall(tooltip, { id = 41 })
assert(inserted == 2 and tooltip.lines[#tooltip.lines] == hint and not footer:IsShown(),
    "restricted tooltip geometry uses the ordinary text fallback")
print("TestComponentUtilityPresentation.lua: all assertions passed")
