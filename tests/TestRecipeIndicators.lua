local namespace = {}
local recipeInfoCalls = 0
local unavailableOutput = false

C_Item = {
    GetItemIconByID = function(itemID) return "tabard-" .. itemID end,
    GetItemInfoInstant = function(itemID)
        local subclasses = { [4233] = 6, [7778] = 7, [7779] = 9, [7780] = 8 }
        if subclasses[itemID] then return itemID, "Trade Goods", "Raw material", "", 1, 7, subclasses[itemID] end
    end,
    GetItemInfo = function(itemID)
        local subclasses = { [4233] = 6, [7778] = 7, [7779] = 9, [7780] = 8 }
        if subclasses[itemID] then return "Raw material", "", 1, 1, 1, "Trade Goods", "Raw material", 20, "", 1, 1, 7, subclasses[itemID], 0, 0, nil, true end
    end,
}
C_TradeSkillUI = {
    GetRecipeInfo = function(recipeID)
        recipeInfoCalls = recipeInfoCalls + 1
        if unavailableOutput and recipeID == 4 then return {} end
        local outputs = { [1] = 9990, [2] = 18662, [3] = 3719, [5] = 2447, [6] = 9000, [7] = 4233,
            [8] = 7778, [9] = 7779, [10] = 7780, [11] = 2318, [12] = 2319, [13] = 4234 }
        return { outputItemID = outputs[recipeID] }
    end,
    GetRecipeSchematic = function() return {} end,
}
-- Personal quest state must not participate in static commercial demand markers.
C_QuestLog = { IsOnQuest = function() return false end, IsQuestFlaggedCompleted = function() return true end }
UnitLevel = function() return 1 end
UnitFactionGroup = function() return "Horde" end
GameTooltip = setmetatable({}, { __index = function() error("recipe markers must use their own tooltip") end })

assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)
assert(loadfile("VerifiedRecipeDemands.lua"))("BarbaCraft", namespace)
assert(loadfile("DirectRecipeDemands.lua"))("BarbaCraft", namespace)
local data = namespace.VerifiedRecipeDemands
local function includeQuest(itemID)
    data.questsByItem[itemID] = { { questID = 25, amount = 1, proof = "build_71427" } }
end
local function includeCommission(itemID)
    data.commissionsByProduct[itemID] = { { commissionItemID = 264011, questID = 94004, quantity = 1, confidence = "direct" } }
end
for _, itemID in ipairs({ 9990, 7777, 4233, 7778, 7779, 7780 }) do includeQuest(itemID) end
includeCommission(9990)
data.commissionsByProduct[9990][2] = { commissionItemID = 264012, questID = 94005, quantity = 1, confidence = "direct" }
data.commissionsByProduct[9990][3] = { commissionItemID = 264013, questID = 94006, quantity = 1, confidence = "partial" }
for _, itemID in ipairs({ 2318, 2319, 4234 }) do
    includeQuest(itemID)
    includeCommission(itemID)
end
namespace.MerchantReputationData.recordsByItemID[999998] = {
    itemID = 999998, verified = true, category = "crates", requirementsVerified = true,
    requirements = { { alternatives = { { { itemID = 9990, quantity = 1 }, { itemID = 2319, quantity = 1 } } } } },
}
namespace.MerchantReputationData.recordsByItemID[999997] = {
    itemID = 999997, verified = true, category = "crates", requirementsVerified = true,
    requirements = { { alternatives = { { { itemID = 9990, quantity = 1 } } } } },
}
namespace.RecipeCatalog = { professions = { [197] = { recipes = {
    [9876] = { outputItemID = 7778 },
    [9877] = { outputItemID = 2318 },
    [9878] = { outputItemID = 2319 },
    [9879] = { outputItemID = 4234 },
} } } }

local function region()
    local value = { visible = false }
    function value:SetAllPoints() end
    function value:SetTexture(texture) self.texture = texture end
    function value:SetAtlas(atlas) self.atlas = atlas end
    function value:SetTexCoord() end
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
    function value:GetWidth() return self.width or 0 end
    function value:GetTop() return 14 end
    function value:GetBottom() return 14 - (self.height or 0) end
    return value
end

local drivers, tooltip = {}
CreateFrame = function(kind, _, parent)
    local frame = region()
    frame.parent, frame.scripts = parent, {}
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    function frame:Hide()
        if self.visible and self.scripts.OnHide then self.scripts.OnHide(self) end
        self.visible = false
    end
    function frame:IsVisible() return self.visible end
    function frame:CreateTexture() self.art = region(); return self.art end
    function frame:RegisterForClicks(value) self.clickType = value end
    function frame:SetMouseClickEnabled(value) self.clicks = value end
    function frame:SetMouseMotionEnabled(value) self.motion = value end
    function frame:RegisterEvent() end
    if kind == "Frame" then drivers[#drivers + 1] = frame end
    if kind == "GameTooltip" then
        tooltip = frame
        function frame:SetOwner(owner) self.owner, self.lines = owner, {} end
        function frame:ClearLines() self.lines = {} end
        function frame:NumLines() return #self.lines end
        function frame:AddLine(text, r, g, b) self.lines[#self.lines + 1] = { text, r, g, b } end
        function frame:SetText(text, r, g, b) self:ClearLines(); self:AddLine(text, r, g, b) end
    end
    return frame
end

assert(loadfile("MerchantMarkers.lua"))("BarbaCraft", namespace)
assert(loadfile("CraftingStations.lua"))("BarbaCraft", namespace)
GetBuildInfo = function() return "1.60.1", "71427" end
GetLocale = function() return "frFR" end
Enum = { RecipeRequirementType = { SpellFocus = 0, Totem = 1 } }
C_TradeSkillUI.GetRecipeRequirements = function(id)
    if id ~= 1 then return {} end
    return {
        { name = "Râtelier de tannage", type = 0, met = false },
        { name = "Four en fer", type = 0, met = true },
        { name = "Forge magistrale", type = 1, met = true },
        { name = "Râtelier de tannage", type = 0, met = true },
        { name = "Métier à tisser", type = 0, met = true },
    }
end
local knownStations = namespace.GetRecipeCampStationRequirements(10619)
assert(#knownStations == 1 and knownStations[1].focusID == 2249 and knownStations[1].itemID == 279941)
GetBuildInfo = function() return "1.60.1", "71428" end
namespace.InvalidateRecipeCampStationRequirements()
assert(#namespace.GetRecipeCampStationRequirements(10619) == 0, "fixed-build relations do not leak across builds")
GetBuildInfo = function() return "1.60.1", "71619" end
C_TradeSkillUI.GetRecipeRequirements = function(id)
    if id ~= 10619 then return {} end
    return { { name = "Râtelier de tannage", type = 0, met = false } }
end
namespace.InvalidateRecipeCampStationRequirements()
local live71619Stations = namespace.GetRecipeCampStationRequirements(10619)
assert(#live71619Stations == 1 and live71619Stations[1].focusID == 2249,
    "live camp-station requirements are used on build 71619 without reusing the 71427 static list")
GetBuildInfo = function() return "1.60.1", "71427" end
namespace.InvalidateRecipeCampStationRequirements()
C_TradeSkillUI.GetRecipeRequirements = function(id)
    if id ~= 1 then return {} end
    return {
        { name = "Râtelier de tannage", type = 0, met = false },
        { name = "Four en fer", type = 0, met = true },
        { name = "Forge magistrale", type = 1, met = true },
        { name = "Râtelier de tannage", type = 0, met = true },
        { name = "Métier à tisser", type = 0, met = true },
    }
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
    "a craftsman's writ remains a direct commission without becoming an ordinary quest")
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
    local row = { Label = label, Count = count, width = 240, height = 24 }
    function row:GetWidth() return self.width end
    function row:GetHeight() return self.height end
    return row
end

local row = makeRow()
namespace.RefreshRecipeDemandIndicators(row, 1)
namespace.LayoutRecipeDemandIndicators(row)
local markers = row.__BarbaCraftDemandMarkers
assert(row.__BarbaCraftIndicatorReserve == 105, "two stations and three uses reserve their icon widths and spacing")
assert(markers.quest:IsShown() and markers.commission:IsShown() and markers.crate:IsShown())
assert(markers.quest.art.texture == "Interface\\GossipFrame\\AvailableQuestIcon",
    "quest uses the native available quest icon")
assert(markers.commission.art.texture == 134327 and markers.crate.art.texture == 236994,
    "commission and crate markers refer to the original client art")
assert(markers.quest.width == 16 and markers.commission.width == 16 and markers.crate.width == 16)
assert(markers.crate.point[2] == row and markers.crate.point[3] == "RIGHT" and
    markers.commission.point[2] == markers.crate and markers.quest.point[2] == markers.commission,
    "the usage markers align to the row edge in quest, commission, crate order")
local stations = row.__BarbaCraftStationMarkers
assert(#stations == 2 and stations[1].art.texture == 4559256 and stations[2].art.texture == 629055 and
    stations[1].point[2] == row.Count and stations[2].point[2] == stations[1],
    "only verified stations follow the count, including an unmet station")
stations[1].scripts.OnEnter(stations[1])
assert(tooltip.lines[1][1] == "Requiert : Râtelier de tannage" and not stations[1].clicks)
stations[1].scripts.OnLeave(stations[1])
assert(row.Label.text == "Recipe name", "indicator layout never mutates the native recipe label")
local rawMaterialRow = makeRow()
for recipeID = 11, 13 do
    local conversionRow = makeRow()
    namespace.RefreshRecipeDemandIndicators(conversionRow, recipeID)
    local demand = namespace.GetRecipeDemandIndicators(recipeID)
    local hasCrate = true
    assert(demand.quest and demand.commission and demand.crate == hasCrate and
        conversionRow.__BarbaCraftIndicatorReserve == (hasCrate and 21 or 0),
        "verified light, medium, and heavy leather remain marked when they directly fill a crate")
end
namespace.RefreshRecipeDemandIndicators(rawMaterialRow, 7)
namespace.LayoutRecipeDemandIndicators(rawMaterialRow)
assert(namespace.GetRecipeDemandIndicators(7).quest and namespace.GetRecipeDemandIndicators(7).crate and
    rawMaterialRow.__BarbaCraftIndicatorReserve > 0,
    "transformed leather quest demand stays indexed while its verified direct crate marker remains visible")
local craftedReagentRow = makeRow()
namespace.RefreshRecipeDemandIndicators(craftedReagentRow, 8)
namespace.LayoutRecipeDemandIndicators(craftedReagentRow)
assert(namespace.GetRecipeDemandIndicators(8).quest and craftedReagentRow.__BarbaCraftIndicatorReserve > 0,
    "a manufactured trade-good output remains marked even when the client also flags it as a crafting reagent")
for _, recipeID in ipairs({ 9, 10 }) do
    local rawRow = makeRow()
    namespace.RefreshRecipeDemandIndicators(rawRow, recipeID)
    namespace.LayoutRecipeDemandIndicators(rawRow)
    assert(rawRow.__BarbaCraftIndicatorReserve == 0,
        "ore/stone, herbs, and raw cooking reagents have no profession-list demand marker")
end
namespace.ShowComponentQuestMarkerTooltip = function(frame, owner, itemID)
    assert(frame == tooltip and owner == markers.quest and owner.__BarbaCraftDemandItemID == itemID)
    frame:SetOwner(owner)
    frame:AddLine(tostring(itemID))
    frame:Show()
end
markers.quest.scripts.OnEnter(markers.quest)
assert(tooltip.lines[1][1] == "9990" and not markers.quest.clicks)
namespace.RefreshRecipeDemandIndicators(row, 3)
assert(tooltip.lines[1][1] == "3719", "recycling a hovered row shows the new recipe objective")
namespace.RefreshRecipeDemandIndicators(row, 4)
assert(not tooltip.visible, "removing the marker on row reuse dismisses its tooltip")
namespace.RefreshRecipeDemandIndicators(row, 1)

local names = { [264011] = "Commission : bandage", [264012] = "Commission : cape", [264013] = "Non vérifiée" }
local requests, possession = {}, { [264011] = "owned", [264012] = "absent" }
C_Item.GetItemNameByID = function(id) return names[id] end
C_Item.RequestLoadItemDataByID = function(id) requests[id] = true end
namespace.GetCommissionPossessionState = function(id) return possession[id] or "unknown" end
local opened
namespace.NavigateToMerchantReputationItem = function(id) opened = id end
markers.commission.scripts.OnEnter(markers.commission)
assert(#tooltip.lines == 2 and tooltip.lines[1][1] == names[264011] and tooltip.lines[1][2] == 1)
assert(tooltip.lines[2][1] == names[264012] and tooltip.lines[2][2] == 1 and markers.commission.clicks,
    "owned and absent commissions use the same text color")
markers.commission.scripts.OnClick(markers.commission)
assert(opened == 264011)
possession[264012] = "owned"
namespace.RefreshRecipeDemandIndicators(row, 1)
local choices = {}
MenuUtil = { CreateContextMenu = function(owner, build)
    assert(owner == markers.commission or owner == markers.crate)
    build(owner, { CreateButton = function(_, name, callback) choices[name] = callback end })
end }
markers.commission.scripts.OnClick(markers.commission)
assert(choices[names[264011]] and choices[names[264012]])
choices[names[264012]]()
assert(opened == 264012, "the menu opens the selected owned commission")
namespace.RefreshRecipeDemandIndicators(row, 3)
choices[names[264011]]()
assert(opened == 264012, "a menu callback cannot use a recycled marker")
namespace.RefreshRecipeDemandIndicators(row, 1)
markers.commission.scripts.OnEnter(markers.commission)
possession[264011], possession[264012] = "unknown", "unknown"
namespace.RefreshRecipeDemandIndicators(row, 1)
assert(#tooltip.lines == 2 and tooltip.lines[1][1] == names[264011] and tooltip.lines[2][1] == names[264012] and
    tooltip.lines[1][2] == 1 and tooltip.lines[2][2] == 1 and not markers.commission.clicks,
    "unknown ownership does not change the names or colors and cannot open a commission")

markers.crate.scripts.OnEnter(markers.crate)
assert(#tooltip.lines == 0 and not tooltip.visible, "an unloaded crate name produces no placeholder")
assert(requests[999997] and requests[999998], "both crate names are loaded asynchronously")
names[999997], names[999998] = "Caisse détournée A", "Caisse détournée B"
drivers[1].scripts.OnEvent(drivers[1], "GET_ITEM_INFO_RECEIVED", 999997, true)
drivers[1].scripts.OnEvent(drivers[1], "GET_ITEM_INFO_RECEIVED", 999998, true)
assert(#tooltip.lines == 2 and tooltip.lines[1][1] == names[999997] and tooltip.lines[2][1] == names[999998] and
    tooltip.lines[1][2] == 1 and tooltip.visible, "the crate tooltip shows localized names once after asynchronous loading")
assert(not markers.crate.clicks, "unknown crate possession does not enable navigation")
possession[999998] = "owned"
markers.crate.scripts.OnEnter(markers.crate)
assert(markers.crate.clicks and #tooltip.lines == 2,
    "owned crates expose navigation without adding possession text to their names")
markers.crate.scripts.OnClick(markers.crate)
assert(opened == 999998, "a single owned crate opens its exact merchant entry")
possession[999997] = "owned"
markers.crate.scripts.OnEnter(markers.crate)
markers.crate.scripts.OnClick(markers.crate)
assert(choices[names[999997]] and choices[names[999998]], "multiple owned crates open a selector")
choices[names[999997]]()
assert(opened == 999997, "the crate selector navigates to the selected verified item ID")
markers.crate:Hide()
assert(not tooltip.visible, "hiding a scrolled marker closes the owned tooltip")

local questDemandAfterCharacterChanges = namespace.GetRecipeDemandIndicators(3)
assert(questDemandAfterCharacterChanges and questDemandAfterCharacterChanges.quest,
    "quest demand stays visible regardless of active/completed state, faction or level")
row.Count.visible = false
namespace.RefreshRecipeDemandIndicators(row, 3)
namespace.LayoutRecipeDemandIndicators(row)
assert(row.__BarbaCraftIndicatorReserve == 21 and
    markers.quest.point[2] == row and markers.quest.point[3] == "RIGHT" and not stations[1]:IsShown(),
    "a lone quest stays flush to the far edge and recycled station markers disappear")
namespace.RefreshRecipeDemandIndicators(row, 4)
namespace.LayoutRecipeDemandIndicators(row)
assert(row.__BarbaCraftIndicatorReserve == 0 and not markers.quest:IsShown(),
    "row reuse hides all absent markers and reserves no empty space")

namespace.GetTransmogMarkerAtlas = function() return "native-transmog-test-atlas" end
namespace.GetRecipeAppearanceState = function(id)
    return id == 1 and "missing" or "collected"
end
namespace.RefreshRecipeDemandIndicators(row, 1)
namespace.LayoutRecipeDemandIndicators(row)
assert(markers.transmog:IsShown() and markers.transmog.art.atlas == "native-transmog-test-atlas")
assert(markers.transmog.width == 24 and markers.transmog.height == 24, "transmog marker is 150% size when the row has 24px of vertical room")
assert(markers.transmog.point[2] == row and markers.crate.point[2] == markers.transmog and
    row.__BarbaCraftIndicatorReserve == 134, "transmog uses 150% size and its wider footprint is reserved after the demand markers")
markers.transmog.scripts.OnEnter(markers.transmog)
assert(tooltip.lines[2][1] == "Apparence manquante dans votre collection" and not markers.transmog.clicks)
namespace.RefreshRecipeDemandIndicators(row, 3)
assert(not markers.transmog:IsShown() and not tooltip.visible, "recycled collected recipe hides the marker and tooltip")
print("TestRecipeIndicators.lua: all assertions passed")

