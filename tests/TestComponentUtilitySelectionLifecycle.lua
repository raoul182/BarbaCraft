local frames, fontStrings, textures, loadRequests = {}, {}, {}, {}
local loadedItems = {}
local function addChild(parent, child)
    if parent then parent.children = parent.children or {}; parent.children[#parent.children + 1] = child end
end
local function removeChild(parent, child)
    if not parent or not parent.children then return end
    for i = #parent.children, 1, -1 do if parent.children[i] == child then table.remove(parent.children, i) end end
end
local regionMethods = {}
function regionMethods:SetPoint(...) end
function regionMethods:ClearAllPoints() end
function regionMethods:SetWidth(v) self.width = v end
function regionMethods:SetHeight(v) self.height = v end
function regionMethods:SetSize(w, h) self.width, self.height = w, h end
function regionMethods:SetText(v) self.text = v end
function regionMethods:GetText() return self.text end
function regionMethods:SetTextColor(...) end
function regionMethods:SetFontObject(v) self.font = v end
function regionMethods:SetJustifyH(v) end
function regionMethods:SetJustifyV(v) end
function regionMethods:SetTexture(v) self.texture = v end
function regionMethods:SetTexCoord(...) self.texCoord = { ... } end
function regionMethods:SetVertexColor(...) self.vertexColor = { ... } end
function regionMethods:Show() self.shown = true end
function regionMethods:Hide() self.shown = false end
function regionMethods:SetParent(parent) removeChild(self.parent, self); self.parent = parent; addChild(parent, self) end

local frameMethods = {}
for name, fn in pairs(regionMethods) do frameMethods[name] = fn end
function frameMethods:RegisterEvent(event) self.events[event] = true end
function frameMethods:SetScript(name, callback) self.scripts[name] = callback end
function frameMethods:HasScript(name) return name == "OnHide" end
function frameMethods:HookScript(name, callback) self.scripts[name] = callback; return true end
function frameMethods:RegisterForDrag() end
function frameMethods:SetBackdrop() end
function frameMethods:SetClampedToScreen() end
function frameMethods:SetFrameStrata() end
function frameMethods:SetMovable() end
function frameMethods:EnableMouse() end
function frameMethods:EnableMouseWheel() end
function frameMethods:SetShown(value) if value then self:Show() else self:Hide() end end
function frameMethods:StartMoving() end
function frameMethods:StopMovingOrSizing() end
function frameMethods:SetScrollChild(child) self.scrollChild = child end
function frameMethods:SetVerticalScroll(v) self.verticalScroll = v end
function frameMethods:GetVerticalScroll() return self.verticalScroll or 0 end
function frameMethods:GetHeight() return self.height or 0 end
function frameMethods:GetWidth() return self.width or 0 end
function frameMethods:GetChildren()
    local result = {}
    for _, child in ipairs(self.children or {}) do if child.parent == self then result[#result + 1] = child end end
    return unpack(result)
end
function frameMethods:CreateFontString(name, layer, template)
    local value = setmetatable({ kind = "FontString", parent = self, text = "", shown = true }, { __index = regionMethods })
    self.regions = self.regions or {}; self.regions[#self.regions + 1] = value; fontStrings[#fontStrings + 1] = value
    return value
end
function frameMethods:CreateTexture(name, layer)
    local value = setmetatable({ kind = "Texture", parent = self, shown = true }, { __index = regionMethods })
    self.regions = self.regions or {}; self.regions[#self.regions + 1] = value; textures[#textures + 1] = value
    return value
end
function frameMethods:SetShown(value) if value then self:Show() else self:Hide() end end
function frameMethods:IsShown() return self.shown == true end
function frameMethods:SetText(value) self.text = value end
function frameMethods:GetText() return self.text end
function frameMethods:Show() self.shown = true end
function frameMethods:Hide() self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function frameMethods:SetParent(parent) removeChild(self.parent, self); self.parent = parent; addChild(parent, self) end

CreateFrame = function(frameType, name, parent)
    local frame = setmetatable({ type = frameType, name = name, parent = parent, shown = true, events = {}, scripts = {}, children = {} }, { __index = frameMethods })
    addChild(parent, frame); frames[#frames + 1] = frame
    return frame
end
UIParent = CreateFrame("Frame", "UIParent")
UISpecialFrames = {}
Enum = { TooltipDataType = { Item = 1 } }
C_TradeSkillUI = {
    GetTradeSkillTexture = function() return "Interface\\Icons\\Trade_Alchemy" end,
    GetTradeSkillDisplayName = function(id) return "Métier " .. tostring(id) end,
}
C_Item = {
    GetItemInfo = function(id)
        local item = loadedItems[id]
        if not item then return nil end
        return item.itemName, item.itemLink, item.quality, nil, nil, nil, nil, nil, nil, item.icon
    end,
    GetItemNameByID = function(id) return loadedItems[id] and loadedItems[id].itemName end,
    RequestLoadItemDataByID = function(id) loadRequests[id] = true end,
}
TooltipDataProcessor = { AddTooltipPostCall = function() end }
GetBuildInfo = function() return "1.60.1", "71427" end
GetProfessions = function() return nil, nil, nil, nil, nil end
C_QuestLog = {
    GetTitleForQuestID = function(id) if id == 42 then return "Quête de test" end end,
    GetQuestDifficultyLevel = function(id) if id == 42 then return 12 end end,
}
IsAltKeyDown = function() return false end
IsShiftKeyDown = function() return false end
GameTooltip = { IsShown = function() return false end }
local namespace = {
    GetComponentUtilityInfo = function(itemID)
        return { recipes = {
            { recipe = { recipeID = itemID + 10, outputItemID = itemID + 1000, professionID = 171, professionName = "Alchemy", orangeAt = 1, yellowAt = 5, greenAt = 8, grayAt = 10, learned = nil }, quantity = 2 },
            { recipe = { recipeID = itemID + 20, outputItemID = itemID + 2000, professionID = 171, professionName = "Alchemy", orangeAt = 2, yellowAt = 6, greenAt = 9, grayAt = 11, learned = false }, quantity = 1 },
            { recipe = { recipeID = itemID + 30, outputItemID = itemID + 3000, professionID = 171, professionName = "Alchemy", learned = true }, quantity = nil },
            { recipe = { recipeID = itemID + 40, outputItemID = itemID + 4000, professionID = 171, professionName = "Alchemy" }, quantity = 4 },
        }, demands = itemID == 100 and { quest = true } or {},
        questObjectives = itemID == 100 and { { questID = 42, amount = 2 } } or {},
        reason = "inconnu" }
    end,
    MergeComponentOrangeRanges = function() return {} end,
}
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
local controller = frames[#frames]
controller.scripts.OnEvent(controller, "PLAYER_LOGIN")

namespace.ShowComponentUtilityDetail(100)
local detail
local detailCount = 0
for _, frame in ipairs(frames) do if frame.name == "BarbaCraftComponentDetailFrame" then detail, detailCount = frame, detailCount + 1 end end
assert(detail and detailCount == 1 and detail.itemID == 100)
local questDetailFound = false
for _, label in ipairs(fontStrings) do
    if label.text and label.text:find("Objectif de niveau 12 — Quête de test × 2", 1, true) then questDetailFound = true end
end
assert(questDetailFound, "verified quest title, level, and quantity appear in the detail window")
local outer = detail.__scroll
local content = outer.scrollChild
local firstCategory = content:GetChildren()
assert(firstCategory and firstCategory.parent == content)
outer:SetVerticalScroll(90)
firstCategory.__recipeScroll:SetVerticalScroll(33)

namespace.ShowComponentUtilityDetail(200)
local framesAfterInitialWindow = #frames
local foundDetail, detailWindows = nil, 0
for _, frame in ipairs(frames) do if frame.name == "BarbaCraftComponentDetailFrame" then foundDetail, detailWindows = frame, detailWindows + 1 end end
assert(detailWindows == 1 and foundDetail == detail, "successive selections reuse the single analysis window")
assert(firstCategory.parent == content and firstCategory.shown == true, "the prior category frame is safely recycled into the new selection")
assert(detail.itemID == 200 and outer:GetVerticalScroll() == 0, "new selections replace the item and reset the general scroll")
for _, label in ipairs(fontStrings) do
    assert(not (label.text and label.text:find("Objectif de niveau 12 — Quête de test × 2", 1, true)),
        "reused detail frames clear stale quest demand text")
end
local currentCategory = content:GetChildren()
assert(currentCategory and currentCategory == firstCategory and currentCategory.__recipeScroll:GetVerticalScroll() == 0)
assert(currentCategory.__recipeScroll:GetHeight() == 108, "each profession initially shows only three rows")
local reusedToggle = currentCategory.children[1]
assert(reusedToggle and reusedToggle.text == "Replier", "a reused category starts expanded for the new selection")

loadedItems[100] = { itemName = "Ancien objet", icon = "old-icon" }
controller.scripts.OnEvent(controller, "GET_ITEM_INFO_RECEIVED", 100, true)
for _, label in ipairs(fontStrings) do assert(label.text ~= "Ancien objet", "a stale item-data response cannot change the current selection") end
loadedItems[200] = { itemName = "Objet actuel", itemLink = "|Hitem:200|h[Objet actuel]|h", icon = "current-icon", quality = 3 }
controller.scripts.OnEvent(controller, "GET_ITEM_INFO_RECEIVED", 200, true)
local foundCurrentName = false
for _, label in ipairs(fontStrings) do if label.text == "Objet actuel" then foundCurrentName = true end end
assert(foundCurrentName, "the selected object's asynchronous localized name is applied")
local foundCurrentIcon = false
for _, texture in ipairs(textures) do if texture.texture == "current-icon" then foundCurrentIcon = true end end
assert(foundCurrentIcon, "the tenth GetItemInfo return supplies the asynchronously loaded component icon")

loadedItems[1200] = { itemName = "Recette localisée", icon = "recipe-icon", quality = 2 }
controller.scripts.OnEvent(controller, "GET_ITEM_INFO_RECEIVED", 1200, true)
local foundRecipeName, foundRecipeIcon = false, false
for _, label in ipairs(fontStrings) do
    if label.text and label.text:find("Recette localisée", 1, true) then foundRecipeName = true end
end
for _, texture in ipairs(textures) do if texture.texture == "recipe-icon" then foundRecipeIcon = true end end
assert(foundRecipeName and foundRecipeIcon, "async recipe names and output icons update from the native tuple API")

for itemID = 301, 360 do
    namespace.ShowComponentUtilityDetail(itemID)
    assert(detail.itemID == itemID and outer:GetVerticalScroll() == 0)
end
assert(detailWindows == 1, "many rapid selections do not create additional analysis windows")
assert(#frames == framesAfterInitialWindow, "frames, rows, category buttons, and scroll frames are recycled across selections")
local attachedCategories = 0
for _, frame in ipairs(frames) do if frame.parent == content and frame.type == "Frame" then attachedCategories = attachedCategories + 1 end end
assert(attachedCategories == 1, "only the newest selection's category remains attached")
print("TestComponentUtilitySelectionLifecycle.lua: all assertions passed")
