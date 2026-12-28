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
function regionMethods:SetPoint(...) self.point = { ... } end
function regionMethods:SetAllPoints() end
function regionMethods:ClearAllPoints() end
function regionMethods:SetWidth(v) self.width = v end
function regionMethods:SetHeight(v) self.height = v end
function regionMethods:SetSize(w, h) self.width, self.height = w, h end
function regionMethods:SetText(v) self.text = v end
function regionMethods:GetText() return self.text end
function regionMethods:SetTextColor(...) self.textColor = { ... } end
function regionMethods:SetFontObject(v) self.font = v end
function regionMethods:SetJustifyH(v) end
function regionMethods:SetJustifyV(v) end
function regionMethods:SetMaxLines(v) self.maxLines = v end
function regionMethods:SetTexture(v) self.texture = v end
function regionMethods:SetAtlas(v) self.atlas = v end
function regionMethods:SetColorTexture(...) self.color = { ... } end
function regionMethods:SetTexCoord(...) self.texCoord = { ... } end
function regionMethods:SetVertexColor(...) self.vertexColor = { ... } end
function regionMethods:SetAlpha(alpha) self.alpha = alpha end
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
function frameMethods:SetMouseMotionEnabled(value) self.mouseMotionEnabled = value end
function frameMethods:SetMouseClickEnabled(value) self.mouseClickEnabled = value end
function frameMethods:EnableMouseWheel() end
function frameMethods:IsMouseOver() return self.hovered == true end
function frameMethods:SetEnabled(value) self.enabled = value end
function frameMethods:GetParent() return self.parent end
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

CreateFrame = function(frameType, name, parent, template)
    local frame = setmetatable({ type = frameType, name = name, parent = parent, shown = true, events = {}, scripts = {}, children = {}, template = template }, { __index = frameMethods })
    if template == "CollapseButtonTemplate" then
        function frame:UpdateCollapsedState(collapsed) self.text = collapsed and "+" or "−" end
    end
    addChild(parent, frame); frames[#frames + 1] = frame
    return frame
end
UIParent = CreateFrame("Frame", "UIParent")
UISpecialFrames = {}
ScrollUtil = { InitScrollFrameWithScrollBar = function(scroll, bar)
    assert(scroll.template == "ScrollFrameTemplate" and bar.template == "MinimalScrollBar")
    function scroll:SetPanExtent(value) self.panExtent = value end
    function bar:DragTo(fraction)
        scroll:SetVerticalScroll(math.max(0, scroll.scrollChild:GetHeight() - scroll:GetHeight()) * fraction)
    end
end }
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
local professionSkill = 6
GetProfessions = function() return 1 end
GetProfessionInfo = function(index)
    assert(index == 1)
    return "Alchimie", nil, professionSkill, 300, nil, nil, 171
end
local questLevel = 12
C_QuestLog = {
    GetTitleForQuestID = function(id) if id == 42 then return "Quête de test" end end,
    GetQuestDifficultyLevel = function(id) if id == 42 then return questLevel end end,
}
GetQuestDifficultyColor = function(level) return { r = level <= 12 and 1 or 0, g = 0.5, b = 0.1 } end
IsAltKeyDown = function() return false end
IsShiftKeyDown = function() return false end
GameTooltip = {
    IsShown = function() return false end,
    SetOwner = function(self, owner) self.owner, self.lines = owner, {} end,
    IsOwned = function(self, owner) return self.owner == owner end,
    SetItemByID = function(self, itemID)
        self.itemID = itemID
        self.title = loadedItems[itemID] and loadedItems[itemID].itemName or "Chargement…"
        self.shown = true
    end,
    SetHyperlink = function(self, link)
        self.itemID = tonumber(link:match("item:(%d+)"))
        self.title = loadedItems[self.itemID] and loadedItems[self.itemID].itemName or "Chargement…"
        self.shown = true
    end,
    SetText = function(self, text, r, g, b, alpha, wrap)
        assert(type(text) == "string")
        for _, value in pairs({ r, g, b, alpha }) do
            assert(type(value) == "number" and value == value and math.abs(value) <= 3.402823e38,
                "native SetText requires finite numeric color and alpha arguments")
        end
        assert(wrap == nil or type(wrap) == "boolean")
        self.title, self.alpha, self.wrap = text, alpha, wrap
    end,
    AddLine = function(self, text) self.lines = self.lines or {}; self.lines[#self.lines + 1] = text end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
}
local acceptedLegacyCall = pcall(GameTooltip.SetText, GameTooltip, "Cuir léger", 1, 0.82, 0, true)
assert(not acceptedLegacyCall, "the native alpha slot rejects the dev.7 call")
local namespace
local bankCounts
local progression = {}
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", progression)
namespace = {
    GetPracticedComponentUtilityProfessions = progression.GetPracticedComponentUtilityProfessions,
    FormatComponentRecipeProgression = progression.FormatComponentRecipeProgression,
    GetComponentRecipeSkillDetails = progression.GetComponentRecipeSkillDetails,
    GetComponentProfessionProgressSummary = progression.GetComponentProfessionProgressSummary,
    ClassifyComponentRecipePotential = progression.ClassifyComponentRecipePotential,
    SortComponentRecipeUses = progression.SortComponentRecipeUses,
    GetComponentUtilityInfo = function(itemID)
        return { recipes = {
            { recipe = { recipeID = itemID + 10, outputItemID = itemID + 1000, professionID = 171, professionName = "Alchemy", orangeAt = 1, yellowAt = 5, greenAt = 8, grayAt = 10, learned = nil }, quantity = 2 },
            { recipe = { recipeID = itemID + 20, outputItemID = itemID + 2000, professionID = 171, professionName = "Alchemy", orangeAt = 2, yellowAt = 6, greenAt = 9, grayAt = 11, learned = false }, quantity = 1 },
            { recipe = { recipeID = itemID + 30, outputItemID = itemID + 3000, professionID = 171, professionName = "Alchemy", learned = true }, quantity = nil },
            { recipe = { recipeID = itemID + 40, outputItemID = itemID + 4000, professionID = 171, professionName = "Alchemy" }, quantity = 4 },
        }, demands = itemID == 100 and { quest = true, commission = true, crate = true } or {},
        questObjectives = itemID == 100 and { { questID = 42, amount = 2 } } or {},
        commissionRequests = itemID == 100 and { { commissionItemID = 264011, quantity = 1 } } or {},
        crateRequests = itemID == 100 and { { crateItemID = 248682, quantity = 2 } } or {},
        reason = "inconnu" }
    end,
    MergeComponentOrangeRanges = function() return {} end,
    GetCarriedItemCounts = function() return { [264011] = 1, [100] = 12 } end,
    GetVerifiedBankItemCounts = function() return bankCounts end,
    NavigateToMerchantReputationItem = function(itemID) namespace.navigatedItemID = itemID end,
}
assert(loadfile("MerchantMarkers.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtilityPresentation.lua"))("BarbaCraft", namespace)
local controller = frames[#frames]
controller.scripts.OnEvent(controller, "PLAYER_LOGIN")

namespace.ShowComponentUtilityDetail(100)
local detail
local detailCount = 0
for _, frame in ipairs(frames) do if frame.name == "BarbaCraftComponentDetailFrame" then detail, detailCount = frame, detailCount + 1 end end
assert(detail and detailCount == 1 and detail.itemID == 100 and detail.template == "PortraitFrameTemplate")
local function countLabels(fragment)
    local count = 0
    for _, label in ipairs(fontStrings) do
        if label.text and label.text:find(fragment, 1, true) then count = count + 1 end
    end
    return count
end
assert(detail.__scroll ~= detail.__summaryScroll and countLabels("Non vérifiée") == 1 and countLabels("Total  ≥ 12") == 1)
bankCounts = { [100] = 28 }
namespace.RefreshOpenComponentUtilityDetail()
assert(countLabels("Non vérifiée") == 0 and countLabels("Total  40") == 1, "the verified bank updates only the current summary")
local questDetailFound = false
for _, label in ipairs(fontStrings) do
    if label.text and label.text:find("[12] Quête de test", 1, true) then
        questDetailFound = true
        assert(label.textColor and label.textColor[1] == 1, "quest name uses the native difficulty color")
    end
end
assert(questDetailFound, "quest demand uses the [level] title format without a misleading quantity")
local outer = detail.__scroll
local summaryScroll = detail.__summaryScroll
outer:SetHeight(160)
summaryScroll:SetHeight(500)
outer.scripts.OnSizeChanged(outer)
summaryScroll.scripts.OnSizeChanged(summaryScroll)
assert(outer.__bar:IsShown() and outer.__bar.template == "MinimalScrollBar" and not summaryScroll.__bar:IsShown(),
    "the right pane shows a native scroll bar while the fitting summary hides its entire bar")
summaryScroll:SetHeight(130)
summaryScroll.scripts.OnSizeChanged(summaryScroll)
assert(summaryScroll.__bar:IsShown())
summaryScroll:SetHeight(500)
summaryScroll.scripts.OnSizeChanged(summaryScroll)
assert(not summaryScroll.__bar:IsShown())
outer.__bar:DragTo(1)
assert(outer:GetVerticalScroll() > 0)
outer.__bar:DragTo(0)
local content = outer.scrollChild
local firstCategory
for _, child in ipairs(content.children or {}) do if child.__professionIconButton then firstCategory = child; break end end
assert(firstCategory and firstCategory.parent == content)
assert(firstCategory.__body.__progressToggle and
    firstCategory.__body.__progressToggle.__label.text == "Afficher les précisions",
    "the component window opens in concise mode with an explicit details command")
firstCategory.__body.__progressToggle.scripts.OnClick(firstCategory.__body.__progressToggle)
assert(firstCategory.__body.__progressToggle.__label.text == "Masquer les précisions" and
    firstCategory.__body.__recipeScroll and firstCategory.__body.__recipeScroll:GetHeight() == 138,
    "expanding details reveals the three-row recipe viewport")
local professionIconButton = firstCategory.__professionIconButton
assert(professionIconButton and professionIconButton.scripts.OnEnter,
    "profession icons in the interactive utility window have an owned secondary tooltip")
professionIconButton.scripts.OnEnter(professionIconButton)
assert(GameTooltip.title:find("Métier 171", 1, true) and GameTooltip.shown,
    "hovering a profession icon opens its localized secondary tooltip")
professionIconButton.scripts.OnLeave(professionIconButton)
questLevel = 13
controller.scripts.OnEvent(controller, "PLAYER_LEVEL_UP", questLevel)
local updatedQuestLevel = false
for _, label in ipairs(fontStrings) do
    if label.text and label.text:find("[13] Quête de test", 1, true) then updatedQuestLevel = true end
end
assert(updatedQuestLevel, "quest details refresh from the native level-up event")
local commissionActionFound, commissionHoverFound, questHoverFound, crateHoverFound = false, false, false, false
local demandRows = {}
for _, child in ipairs(content.children or {}) do
    if child.__body then
        for _, row in ipairs(child.__body.children or {}) do demandRows[#demandRows + 1] = row end
    end
end
for _, candidate in ipairs(demandRows) do
    local row = candidate.__BarbaCraftDemandRow
    if row and row.itemID == 264011 and candidate.scripts.OnClick then
        candidate.scripts.OnClick(candidate)
        commissionActionFound = namespace.navigatedItemID == 264011
        candidate.scripts.OnEnter(candidate)
        commissionHoverFound = GameTooltip.title == "Chargement…" and GameTooltip.shown
    elseif row and row.text and row.text:find("[13] Quête de test", 1, true) and candidate.scripts.OnEnter then
        candidate.scripts.OnEnter(candidate)
        questHoverFound = GameTooltip.title:find("AvailableQuestIcon", 1, true) and GameTooltip.shown
    elseif row and row.kind == "crate" and candidate.scripts.OnEnter then
        candidate.scripts.OnEnter(candidate)
        crateHoverFound = GameTooltip.title == "Chargement…" and GameTooltip.shown
    end
end
assert(commissionActionFound, "an owned commission row dispatches navigation with its commission item ID")
assert(commissionHoverFound, "commission hover uses the native item tooltip")
assert(questHoverFound, "quest hover uses the shared native marker with its difficulty-colored title")
assert(crateHoverFound, "crate demand rows expose a secondary tooltip")
namespace.navigatedItemID = nil
questLevel = 12
namespace.ShowComponentUtilityDetail(100)
outer:SetVerticalScroll(90)
firstCategory.__body.__recipeScroll:SetVerticalScroll(33)

namespace.ShowComponentUtilityDetail(200)
local foundDetail, detailWindows = nil, 0
for _, frame in ipairs(frames) do if frame.name == "BarbaCraftComponentDetailFrame" then foundDetail, detailWindows = frame, detailWindows + 1 end end
assert(detailWindows == 1 and foundDetail == detail, "successive selections reuse the single analysis window")
assert(firstCategory.parent == content and firstCategory.shown == true, "the prior category frame is safely recycled into the new selection")
assert(detail.itemID == 200 and outer:GetVerticalScroll() == 0, "new selections replace the item and reset the general scroll")
for _, label in ipairs(fontStrings) do
    assert(not (label.text and label.text:find("[12] Quête de test", 1, true)),
        "reused detail frames clear stale quest demand text")
end
local currentCategory
for _, child in ipairs(content.children or {}) do if child.__professionIconButton then currentCategory = child; break end end
assert(currentCategory)
currentCategory.__body.__progressToggle.scripts.OnClick(currentCategory.__body.__progressToggle)
assert(currentCategory and currentCategory == firstCategory and currentCategory.__body.__recipeScroll:GetVerticalScroll() == 0)
local framesAfterInitialWindow = #frames
assert(currentCategory.__body.__recipeScroll:GetHeight() == 138, "three complete 46-pixel rows fit in the viewport")
local innerScroll = currentCategory.__body.__recipeScroll
local up, down = unpack(innerScroll.__arrows)
assert(not innerScroll.template and not up:IsShown() and not down:IsShown(), "nested recipes use arrows and have no bar")
currentCategory.hovered = true
innerScroll.scripts.OnUpdate(innerScroll)
assert(not up:IsShown() and not down:IsShown(), "an off-viewport category has no visible controls")
outer.hovered = true
innerScroll.scripts.OnUpdate(innerScroll)
assert(up:IsShown() and down:IsShown() and not up.enabled and down.enabled)
down.scripts.OnClick()
innerScroll.scripts.OnUpdate(innerScroll)
assert(innerScroll:GetVerticalScroll() == 46 and up.enabled and not down.enabled, "arrows advance by one full row")
up.scripts.OnClick()
currentCategory.hovered = false
innerScroll.scripts.OnUpdate(innerScroll)
assert(innerScroll:GetVerticalScroll() == 0 and not up:IsShown() and not down:IsShown(), "arrows hide when the cursor leaves")
innerScroll.scripts.OnMouseWheel(innerScroll, -1)
assert(innerScroll:GetVerticalScroll() == 46, "the mouse wheel advances by one complete row")
innerScroll.scripts.OnMouseWheel(innerScroll, -1)
assert(innerScroll:GetVerticalScroll() == 46 and outer:GetVerticalScroll() == 46,
    "the outer window scrolls once the inner list reaches its limit")
innerScroll.scripts.OnMouseWheel(innerScroll, 1)
assert(innerScroll:GetVerticalScroll() == 0, "upward scrolling returns to the first complete row")
local reusedToggle
for _, child in ipairs(currentCategory.children or {}) do if child.text == "−" then reusedToggle = child; break end end
assert(reusedToggle and reusedToggle.text == "−", "a reused category starts expanded with the native compact collapse mark")
local expandedHeight = content:GetHeight()
local expandedBodyHeight = currentCategory.__body:GetHeight()
reusedToggle.scripts.OnClick(reusedToggle)
assert(reusedToggle.text == "+" and not currentCategory.__body:IsShown() and
    content:GetHeight() == expandedHeight - expandedBodyHeight and
    outer.__bar:IsShown() == (content:GetHeight() > outer:GetHeight()),
    "collapsing a category reflows the view and updates the main bar only when needed")
reusedToggle.scripts.OnClick(reusedToggle)
assert(currentCategory.__body:IsShown() and content:GetHeight() == expandedHeight,
    "expanding restores the viewport and total content height")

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

loadedItems[1200] = { itemName = "Recette localisée au nom particulièrement long qui doit rester lisible dans la petite colonne sans recouvrir les seuils de progression", icon = "recipe-icon", quality = 2 }
controller.scripts.OnEvent(controller, "GET_ITEM_INFO_RECEIVED", 1200, true)
local foundRecipeName, foundRecipeIcon = false, false
for _, label in ipairs(fontStrings) do
    if label.text and label.text:find("Recette localisée", 1, true) then foundRecipeName = true end
end
for _, texture in ipairs(textures) do if texture.texture == "recipe-icon" then foundRecipeIcon = true end end
assert(foundRecipeName and foundRecipeIcon, "async recipe names and output icons update from the native tuple API")
local hoveredRecipe
for _, row in ipairs(currentCategory.__body.__recipeScroll.scrollChild.children) do
    if row.__label and row.__label:GetText():find("Recette localisée", 1, true) then hoveredRecipe = row; break end
end
assert(hoveredRecipe)
assert(hoveredRecipe.__label.maxLines == 2 and hoveredRecipe.__label.width == 322 and hoveredRecipe.__ranges.width == 177,
    "long recipe titles have an independent two-line column before the progression range")
assert(hoveredRecipe.__ranges:GetText():find("Progression indéterminée", 1, true),
    "a recipe whose learned state or thresholds are unknown is not assigned a progression color")
assert(hoveredRecipe.__ranges.font == "GameFontNormal", "practiced professions use a larger font")
assert(hoveredRecipe.__skillArea:IsShown() and hoveredRecipe.__skillArea.mouseMotionEnabled and
    not hoveredRecipe.__skillArea.mouseClickEnabled, "the progression cell receives hover without consuming clicks")
hoveredRecipe.__skillArea.scripts.OnEnter(hoveredRecipe.__skillArea)
assert(GameTooltip.title == "Plages de progression" and #GameTooltip.lines == 4 and
    GameTooltip.lines[1]:find("1–4 — Gain garanti", 1, true))
professionSkill = 8
controller.scripts.OnEvent(controller, "SKILL_LINES_CHANGED")
assert(hoveredRecipe.__ranges:GetText():find("Progression indéterminée", 1, true),
    "a profession skill change does not invent a potential while the recipe's learned state is unknown")
local getProfessions = GetProfessions
GetProfessions = function() end
controller.scripts.OnEvent(controller, "SKILL_LINES_CHANGED")
assert(countLabels("Ce composant est utilisé en ") > 0,
    "an unpracticed profession gets a natural component-use summary")
GetProfessions = getProfessions
controller.scripts.OnEvent(controller, "SKILL_LINES_CHANGED")
hoveredRecipe = nil
for _, frame in ipairs(frames) do
    if frame.__ranges and frame.__label and frame.__label:GetText():find("Recette localisée", 1, true) then
        hoveredRecipe = frame
        break
    end
end
assert(hoveredRecipe, "practiced profession details can be reopened after the snapshot refresh")
hoveredRecipe.scripts.OnEnter(hoveredRecipe)
assert(GameTooltip.owner == hoveredRecipe and GameTooltip.alpha == 1 and GameTooltip.wrap and
    GameTooltip.title:find("Recette localisée", 1, true), "recipe hover supplies alpha before the wrap flag")

for itemID = 301, 360 do
    namespace.ShowComponentUtilityDetail(itemID)
    assert(detail.itemID == itemID and outer:GetVerticalScroll() == 0)
end
assert(detailWindows == 1, "many rapid selections do not create additional analysis windows")
assert(#frames <= framesAfterInitialWindow + 1, "lazy detail controls allocate at most one frame on first reuse")
local warmedFrameCount = #frames
for itemID = 401, 420 do namespace.ShowComponentUtilityDetail(itemID) end
assert(#frames == warmedFrameCount, "detail frames and rows stop growing after their first reuse")
local attachedCategories = 0
for _, frame in ipairs(frames) do if frame.parent == content and frame.__professionIconButton then attachedCategories = attachedCategories + 1 end end
assert(attachedCategories == 1, "only the newest selection's category remains attached")

local titles = { [101] = "Un don de laine", [103] = "Un don de laine", [104] = "Un autre don" }
C_QuestLog.GetTitleForQuestID = function(id) return titles[id] end
local originalInfo = namespace.GetComponentUtilityInfo
namespace.GetComponentUtilityInfo = function(itemID)
    if itemID ~= 2592 then return originalInfo(itemID) end
    return { demands = { quest = true }, questObjectives = {
        { questID = 101, level = 60, amount = 60 },
        { questID = 102, level = 60, amount = 60 },
        { questID = 103, level = 59, amount = 60 },
        { questID = 104, level = 60, amount = 60 },
    } }
end
namespace.ShowComponentUtilityDetail(2592)
assert(countLabels("Quête n°102") == 0 and countLabels("[60] Un don de laine") == 1)
titles[102] = "Un don de laine"
controller.scripts.OnEvent(controller, "QUEST_DATA_LOAD_RESULT", 102, true)
assert(countLabels("Quête n°102") == 0 and countLabels("[60] Un don de laine") == 1 and
    countLabels("[59] Un don de laine") == 1 and countLabels("[60] Un autre don") == 1,
    "the Alt-click view merges late aliases while preserving different names and levels")
local questCategory
for _, block in ipairs(content.children) do
    if block.__key == "quest" then questCategory = block end
end
assert(questCategory and questCategory.__body:IsShown())
questCategory.__toggle.scripts.OnClick()
assert(not questCategory.__body:IsShown() and countLabels("Total  0") == 1,
    "collapsing other uses preserves the stock summary")
questCategory.__toggle.scripts.OnClick()
assert(questCategory.__body:IsShown())
namespace.GetComponentUtilityInfo = function(itemID)
    local info = originalInfo(itemID)
    info.recipes[4] = nil
    return info
end
namespace.ShowComponentUtilityDetail(200)
for _, block in ipairs(content.children) do
    if block.__key == 171 then
        block.__body.__progressToggle.scripts.OnClick(block.__body.__progressToggle)
        local scroll = block.__body.__recipeScroll
        assert(not scroll.scripts.OnUpdate and not scroll.__arrows[1]:IsShown() and not scroll.__arrows[2]:IsShown(),
            "a recycled list with exactly three recipes hides both controls")
    end
end
print("TestComponentUtilitySelectionLifecycle.lua: all assertions passed")

