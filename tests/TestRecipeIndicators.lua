local namespace = {}
local recipeInfoCalls = 0
local unavailableOutput = false

C_Item = { GetItemIconByID = function(itemID) return "tabard-" .. itemID end }
C_TradeSkillUI = {
    GetRecipeInfo = function(recipeID)
        recipeInfoCalls = recipeInfoCalls + 1
        if unavailableOutput and recipeID == 4 then return {} end
        local outputs = { [1] = 9990, [2] = 18662, [3] = 3719, [5] = 2447, [6] = 9000 }
        return { outputItemID = outputs[recipeID] }
    end,
    GetRecipeSchematic = function() return {} end,
}
-- Personal quest state must not participate in static commercial demand markers.
C_QuestLog = { IsOnQuest = function() return false end, IsQuestFlaggedCompleted = function() return true end }
UnitLevel = function() return 1 end
UnitFactionGroup = function() return "Horde" end
local cursorX, cursorY = 30, 10
GetCursorPosition = function() return cursorX, cursorY end
GameTooltip = {
    SetOwner = function() end,
    SetText = function(self, text) self.title = text end,
    Show = function(self) self.visible = true end,
    Hide = function(self) self.visible = false end,
}

assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)
assert(loadfile("RecipeDemandData.lua"))("BarbaCraft", namespace)
namespace.GetMerchantReputationFactionTabardIcon = function() return "faction-tabard" end
namespace.RecipeDemandData.classicQuestItems[9990] = true
namespace.RecipeDemandData.commissions[999] = 9990
namespace.MerchantReputationData.recordsByItemID[999998] = {
    verified = true, category = "crates", requirementsVerified = true,
    requirements = { { itemID = 9990, quantity = 1 } },
}

local function region()
    local value = { visible = false }
    function value:SetAllPoints() end
    function value:SetTexture(texture) self.texture = texture end
    function value:SetSize(width, height) self.width, self.height = width, height end
    function value:SetPoint(...) self.point = { ... } end
    function value:ClearAllPoints() self.point = nil end
    function value:Show() self.visible = true end
    function value:Hide() self.visible = false end
    function value:IsShown() return self.visible end
    function value:GetLeft()
        if not self.point then return nil end
        local anchor = self.point[2]
        if anchor and type(anchor.GetRight) == "function" then return anchor:GetRight() + (self.point[4] or 0) end
        return self.point[4]
    end
    function value:GetRight() return self:GetLeft() and self:GetLeft() + (self.width or 0) or nil end
    function value:GetTop() return 14 end
    function value:GetBottom() return 14 - (self.height or 0) end
    return value
end

local drivers = {}
CreateFrame = function(_, _, parent)
    local frame = { parent = parent, scripts = {} }
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    function frame:Show() self.visible = true end
    function frame:Hide() self.visible = false end
    function frame:IsShown() return self.visible end
    drivers[#drivers + 1] = frame
    return frame
end

assert(loadfile("RecipeIndicators.lua"))("BarbaCraft", namespace)

local hillmansCape = namespace.GetRecipeDemandIndicators(3)
assert(hillmansCape and hillmansCape.outputItemID == 3719 and hillmansCape.quest and
    not hillmansCape.commission and not hillmansCape.crate,
    "Hillman's Cloak is indexed as the direct item objective of classic quest 565 only")
local both = namespace.GetRecipeDemandIndicators(1)
assert(both and both.outputItemID == 9990 and both.quest and both.commission and both.crate,
    "quest, commission and crate demands coexist in separate fields")
assert(namespace.GetRecipeDemandIndicators(1).commission and recipeInfoCalls == 2,
    "output item lookup is cached")
local crateResource = namespace.GetRecipeDemandIndicators(5)
assert(crateResource and crateResource.crate and not crateResource.commission,
    "a resource listed only in crate requirements gets the crate category, not a tabard")
local verifiedCommission = namespace.GetRecipeDemandIndicators(2)
assert(verifiedCommission and verifiedCommission.commission and not verifiedCommission.quest and
    not verifiedCommission.crate,
    "a craftsmans-writ product gets the tabard without treating the writ itself as a classic quest")
unavailableOutput = true
assert(namespace.GetRecipeDemandIndicators(4) == nil, "missing asynchronous recipe data produces no speculative marker")
unavailableOutput = false
namespace.InvalidateRecipeDemandRecipeCache()
local loadedOutput = namespace.GetRecipeDemandIndicators(4)
assert(loadedOutput == nil and recipeInfoCalls == 6,
    "profession data refresh clears a temporarily incomplete recipe-output cache")

local function makeRow()
    local label = { text = "Recipe name", width = 58, left = 24 }
    function label:GetStringWidth() return self.width end
    function label:GetLeft() return self.left end
    function label:GetRight() return self.left + self.width end
    local count = { visible = true, width = 30, right = 110 }
    function count:IsShown() return self.visible end
    function count:GetRight() return self.right end
    local row = { Label = label, Count = count, width = 240 }
    function row:GetWidth() return self.width end
    row.scripts = {}
    function row:HookScript(name, callback) self.scripts[name] = callback; return true end
    function row:CreateTexture() return region() end
    return row
end

local row = makeRow()
namespace.RefreshRecipeDemandIndicators(row, 1)
namespace.LayoutRecipeDemandIndicators(row)
assert(math.abs(row.__BarbaCraftIndicatorReserve - 69) < 0.01, "three icons and their right-side gaps reserve exact label width")
assert(row.__BarbaCraftDemandTextures.quest:IsShown() and row.__BarbaCraftDemandTextures.commission:IsShown() and
    row.__BarbaCraftDemandTextures.crate:IsShown(), "all three independent indicators can be visible")
assert(row.__BarbaCraftDemandTextures.quest.texture == "Interface\\GossipFrame\\AvailableQuestIcon",
    "quest uses the native available quest icon")
assert(math.abs(row.__BarbaCraftDemandTextures.quest.width - 16.1) < 0.01 and
    math.abs(row.__BarbaCraftDemandTextures.commission.width - 16.1) < 0.01 and
    math.abs(row.__BarbaCraftDemandTextures.crate.width - 16.1) < 0.01,
    "demand icons match the existing 115-percent indicator scale")
assert(row.__BarbaCraftDemandTextures.commission.texture == "faction-tabard",
    "commission requests use the faction commercial tabard icon")
assert(row.__BarbaCraftDemandTextures.crate.texture == "tabard-248682",
    "crate requests use the native icon of a Forever diverted crate")
assert(row.__BarbaCraftDemandTextures.quest.point[2] == row.Count and
    row.__BarbaCraftDemandTextures.quest.point[3] == "RIGHT" and
    row.__BarbaCraftDemandTextures.commission.point[2] == row.__BarbaCraftDemandTextures.quest and
    row.__BarbaCraftDemandTextures.crate.point[2] == row.__BarbaCraftDemandTextures.commission,
    "icons follow the count in quest, commission, crate order without moving the native label")
assert(row.Label.text == "Recipe name", "indicator layout never mutates the native recipe label")
row.scripts.OnEnter(row)
assert(drivers[#drivers].visible, "hover driver starts only while a recipe row is hovered")
cursorX = row.__BarbaCraftDemandTextures.quest:GetLeft() + 2
drivers[#drivers].scripts.OnUpdate()
assert(GameTooltip.title == "Objet recherché pour accomplir une quête.", "quest icon hover uses its individual tooltip")
cursorX = row.__BarbaCraftDemandTextures.commission:GetLeft() + 2
drivers[#drivers].scripts.OnUpdate()
assert(GameTooltip.title == "Objet recherché pour une commission d'artisan.", "commission icon hover uses its individual tooltip")
cursorX = row.__BarbaCraftDemandTextures.crate:GetLeft() + 2
drivers[#drivers].scripts.OnUpdate()
assert(GameTooltip.title == "Ressource recherchée pour remplir une caisse détournée.", "crate icon hover uses its individual tooltip")
cursorX = 200
drivers[#drivers].scripts.OnUpdate()
assert(not GameTooltip.visible, "moving off an icon hides the BarbaCraft tooltip")
row.scripts.OnLeave(row)

local questDemandAfterCharacterChanges = namespace.GetRecipeDemandIndicators(3)
assert(questDemandAfterCharacterChanges and questDemandAfterCharacterChanges.quest,
    "quest demand stays visible regardless of active/completed state, faction or level")
row.Count.visible = false
namespace.RefreshRecipeDemandIndicators(row, 3)
namespace.LayoutRecipeDemandIndicators(row)
assert(math.abs(row.__BarbaCraftIndicatorReserve - 23) < 0.01 and
    row.__BarbaCraftDemandTextures.quest.point[2] == row.Label and
    row.__BarbaCraftDemandTextures.quest.point[3] == "RIGHT",
    "when the count is hidden, the quest icon follows the recipe name directly")
namespace.RefreshRecipeDemandIndicators(row, 4)
namespace.LayoutRecipeDemandIndicators(row)
assert(row.__BarbaCraftIndicatorReserve == 0 and not row.__BarbaCraftDemandTextures.quest:IsShown() and
    not row.__BarbaCraftDemandTextures.commission:IsShown() and not row.__BarbaCraftDemandTextures.crate:IsShown(),
    "row reuse hides all absent markers and reserves no empty space")

print("TestRecipeIndicators.lua: all assertions passed")
