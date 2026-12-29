local namespace = {}
local objects = {}
NORMAL_FONT_COLOR = { r = 1, g = 1, b = 1 }

local function newObject()
    local object = { scripts = {}, points = {}, shown = false, text = "", width = 0, height = 0 }
    function object:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function object:ClearAllPoints() self.points = {} end
    function object:SetAllPoints(target) self.allPointsTarget = target end
    function object:SetWidth(value) self.width = value end
    function object:SetHeight(value) self.height = value end
    function object:SetFrameLevel(value) self.frameLevel = value end
    function object:SetParent(value) self.parent = value end
    function object:EnableMouse() end
    function object:EnableMouseWheel() end
    function object:RegisterForClicks() end
    function object:SetChecked(value) self.checked = value == true end
    function object:SetAutoFocus() end
    function object:SetTextInsets() end
    function object:SetFontObject(value) self.font = value end
    function object:SetTextColor(...) self.textColor = { ... } end
    function object:SetJustifyH() end
    function object:SetJustifyV() end
    function object:SetWordWrap(value) self.wordWrap = value end
    function object:SetColorTexture() end
    function object:SetVertexColor(...) self.vertexColor = { ... } end
    function object:SetStatusBarTexture(value) self.statusBarTexture = value end
    function object:SetStatusBarColor(...) self.statusBarColor = { ... } end
    function object:SetMinMaxValues(minimum, maximum) self.minimum, self.maximum = minimum, maximum end
    function object:SetValue(value) self.value = value end
    function object:SetBlendMode(value) self.blendMode = value end
    function object:SetAlpha(value) self.alpha = value end
    function object:SetSize(width, height) self.width, self.height = width, height end
    function object:SetTexture(value) self.texture = value end
    function object:SetAtlas(value, useAtlasSize) self.atlas, self.atlasUseSize = value, useAtlasSize end
    function object:SetTexCoord() end
    function object:SetText(value) self.text = value end
    function object:GetText() return self.text end
    function object:SetScript(name, callback) self.scripts[name] = callback end
    function object:HookScript(name, callback) self.scripts[name] = callback end
    function object:Show() self.shown = true end
    function object:Hide() self.shown = false end
    function object:SetShown(value) self.shown = value == true end
    function object:IsShown() return self.shown end
    function object:GetFrameLevel() return 100 end
    function object:GetHeight() return self.height end
    function object:GetWidth()
        if self.bounds then return self.bounds.right - self.bounds.left end
        if self.allPointsTarget and self.allPointsTarget.GetWidth then return self.allPointsTarget:GetWidth() end
        return self.width
    end
    function object:GetLeft()
        if self.bounds then return self.bounds.left end
        if self.allPointsTarget and self.allPointsTarget.GetLeft then return self.allPointsTarget:GetLeft() end
        local anchor = self.points[1]
        if anchor and anchor[2] and anchor[2].GetLeft then
            local edge = anchor[3] == "TOPRIGHT" and anchor[2]:GetRight() or anchor[2]:GetLeft()
            return edge + (anchor[4] or 0)
        end
        return 0
    end
    function object:GetRight()
        if self.bounds then return self.bounds.right end
        if self.allPointsTarget and self.allPointsTarget.GetRight then return self.allPointsTarget:GetRight() end
        local anchor = self.points[#self.points]
        if anchor and anchor[1] == "BOTTOMRIGHT" and anchor[2] and anchor[2].GetRight then
            return anchor[2]:GetRight() + (anchor[4] or 0)
        end
        return self:GetLeft() + (self.width or 0)
    end
    function object:GetBottom()
        if self.bounds then return self.bounds.bottom end
        if self.allPointsTarget and self.allPointsTarget.GetBottom then return self.allPointsTarget:GetBottom() end
        local anchor = self.points[#self.points]
        if anchor and (anchor[1] == "BOTTOMLEFT" or anchor[1] == "BOTTOMRIGHT") and
            anchor[2] and anchor[2].GetBottom then
            return anchor[2]:GetBottom() + (anchor[5] or 0)
        end
        return 0
    end
    function object:GetStringHeight() return math.max(14, math.ceil(#(self.text or "") / 40) * 14) end
    function object:GetVerticalScroll() return self.scrollOffset or 0 end
    function object:SetVerticalScroll(value) self.scrollOffset = value end
    function object:SetScrollChild(child) self.scrollChild = child end
    function object:UpdateScrollChildRect() end
    function object:CreateTexture() local child = newObject(); self.textures = self.textures or {}; self.textures[#self.textures + 1] = child; return child end
    function object:CreateFontString(_, _, font) local label = newObject(); label.font = font; return label end
    return object
end

CreateFrame = function(_, _, parent, template)
    local object = newObject()
    object.parent = parent
    object.template = template
    if template == "InsetFrameTemplate" then
        object.Bg = { Hide = function(self) self.hidden = true end }
        object.Background = { Hide = function(self) self.hidden = true end }
        object.MinimalBackground = { Hide = function(self) self.hidden = true end }
    end
    if template == "ProfessionsOutputButtonTemplate" then
        object.Icon = object:CreateTexture()
        object.CountShadow = newObject()
    end
    if template == "ProfessionsRecipeListRecipeTemplate" then
        object.Label = object:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        object.Count = object:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        object.SkillUps = newObject()
        object.Label:SetPoint("LEFT", object.SkillUps, "RIGHT", 4, 0)
        object.Count:SetPoint("LEFT", object.Label, "RIGHT", 0, 0)
        object.LockedIcon = newObject()
        object.SelectedOverlay = newObject()
    end
    if template == "ProfessionsReagentSlotBaseTemplate" then
        object.Button = newObject()
        object.Button.Icon = object:CreateTexture()
        object.Button.Count = object:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        object.Button.IconBorder = newObject()
        object.Button.CropFrame = newObject()
        object.Name = object:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    end
    if template == "ListHeaderVisualTemplate" or template == "ProfessionsRecipeListCategoryTemplate" then
        object.ButtonText = object:CreateFontString(nil, "ARTWORK", "Game15Font_Shadow")
        object.CollapseButton = { UpdateCollapsedState = function(self, collapsed) self.collapsed = collapsed end }
        object.RankBar = newObject()
        function object:GetCollapseButton() return self.CollapseButton end
        function object:SetTitleColor(enabled, color) self.titleColor = color end
    end
    objects[#objects + 1] = object
    return object
end
ScrollUtil = { InitScrollFrameWithScrollBar = function(scroll, bar)
    scroll.bar = bar
end }
wipe = function(value) for key in pairs(value) do value[key] = nil end end
local itemTooltipPostCall
local itemTooltipPostCallRegistrations = 0
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, callback)
    assert(kind == Enum.TooltipDataType.Item)
    itemTooltipPostCallRegistrations = itemTooltipPostCallRegistrations + 1
    itemTooltipPostCall = callback
end }
GameTooltip = {
    lines = {},
    SetOwner = function(self, owner) self.owner = owner end,
    GetOwner = function(self) return self.owner end,
    IsOwned = function(self, owner) return self.owner == owner end,
    SetText = function(self, text) self.title = text end,
    AddLine = function(self, text) self.lines[#self.lines + 1] = text end,
    SetItemByID = function(self, itemID)
        self.itemID = itemID
        self.lines = {}
        self.shown = true
        if itemTooltipPostCall then itemTooltipPostCall(self, { id = itemID }) end
    end,
    SetHyperlink = function(self, hyperlink)
        self.hyperlink = hyperlink
        self.lines = {}
        self.shown = true
        if itemTooltipPostCall then itemTooltipPostCall(self, { id = tonumber(hyperlink:match("item:(%d+)")) }) end
    end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
}
namespace.GetVendorSupply = function(itemID)
    if itemID == 2770 then return { priceCopper = 100 } end
end

assert(loadfile("MerchantCategories.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputationView.lua"))("BarbaCraft", namespace)
local parent = newObject()
parent.CraftingPage = newObject()
parent.CraftingPage.bounds = { left = 0, right = 942, top = 658, bottom = 0 }
parent.CraftingPage.RankBar = newObject()
parent.CraftingPage.RecipeList = newObject()
parent.CraftingPage.RecipeList.bounds = { left = 5, right = 279, top = 586, bottom = 5 }
parent.CraftingPage.RecipeList.SearchBox = newObject()
parent.CraftingPage.RecipeList.ScrollBox = newObject()
parent.CraftingPage.RecipeList.ScrollBar = newObject()
parent.CraftingPage.SchematicForm = newObject()
parent.CraftingPage.SchematicForm.bounds = { left = 281, right = 774, top = 586, bottom = 102 }
local frame = namespace.MerchantReputationView.Create(parent)
assert(frame and namespace.MerchantReputationView.left and namespace.MerchantReputationView.right,
    "the page owns separate list and detail regions")
assert(frame.allPointsTarget == parent.CraftingPage,
    "the custom page shares the native crafting page's exact dimensions and anchors")
local view = namespace.MerchantReputationView
assert(frame.parent == parent, "the page is an independently owned sibling of the native profession page")
assert(view.leftTitle == nil, "the list column begins directly with its searchable category controls")
assert(view.left.template == "InsetFrameTemplate" and view.right.template == "InsetFrameTemplate",
    "merchant list and detail panes use native Blizzard inset frames")
assert(view.search.template == "SearchBoxTemplate", "merchant search uses the native search box styling")
assert(view.left.points[1][2] == frame and view.left.points[2][2] == frame and
    view.right.points[1][2] == view.left and view.right.points[2][2] == frame,
    "merchant panes use explicit anchors inside the page instead of inheriting the schematic's shifting compact anchor")
assert(view.left:GetLeft() == 5 and view.left:GetRight() == 279 and
    view.right:GetLeft() == 281 and view.right:GetRight() == 774 and
    view.right:GetRight() <= frame:GetRight() and view.left:GetBottom() == view.right:GetBottom(),
    "effective pane bounds match the 942 px native page without overflow and share an aligned bottom edge")
assert(frame.frameLevel == parent.CraftingPage:GetFrameLevel() and
    view.right.frameLevel == parent.CraftingPage.SchematicForm:GetFrameLevel(),
    "merchant page and detail pane keep the exact native page and schematic frame levels")
assert(view.scroll.points[1][2] == view.left and view.scroll.points[2][2] == view.left and
    view.search.points[1][1] == "TOPLEFT" and view.search.points[1][4] == 13 and
    view.search.points[2][1] == "RIGHT" and view.search.points[2][4] == -13 and view.search.height == 20,
    "merchant scrolling follows native geometry and the filter-free search fills the available width")
assert(view.left.textures[1].atlas == "Professions-background-summarylist" and
    view.right.textures[1].atlas == "common-insideframe" and #view.right.textures == 1,
    "list and schematic panes use native artwork without a second artificial detail background")
assert(view.right.textures[1].allPointsTarget == view.right and view.right.textures[1].atlasUseSize == nil,
    "the inside-frame atlas fills the responsive pane without changing its anchor bounds")
assert(view.right.Bg.hidden and view.right.Background.hidden and view.right.MinimalBackground.hidden,
    "generic inset fills are hidden like the native schematic, leaving the profession frame surface visible")
assert(parent.scripts.OnSizeChanged and parent.CraftingPage.SchematicForm.scripts.OnSizeChanged and
    parent.CraftingPage.SchematicForm.scripts.OnShow and parent.CraftingPage.SchematicForm.scripts.OnHide and
    parent.CraftingPage.RecipeList.scripts.OnSizeChanged,
    "page, schematic visibility/size, and native list size changes all trigger responsive pane layout")
parent.CraftingPage.bounds = { left = 0, right = 404, top = 658, bottom = 0 }
parent.CraftingPage.SchematicForm.bounds = { left = 4, right = 399, top = 586, bottom = 181 }
frame.scripts.OnSizeChanged(frame, 404, 658)
assert(view.left:GetLeft() == 5 and view.left:GetRight() < view.right:GetLeft() and
    view.right:GetRight() == 399 and view.right:GetRight() <= frame:GetRight() and
    view.left:GetBottom() == view.right:GetBottom(),
    "effective compact bounds reflow both panes side by side and keep the detail pane inside the parent")
assert(view.reputationBar.statusBarTexture == "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar",
    "merchant reputation progression uses the native status bar texture")
assert(view.rankFrame.allPointsTarget == parent.CraftingPage.RankBar and
    view.reputationStanding.points[1][2] == view.reputationBar,
    "the reputation meter uses the native rank location and its text is inside the bar")
FACTION_STANDING_LABEL4 = "Neutre"
assert(view:SetReputationProgress({ name = "Azeroth Commerce Authority", reaction = 4,
    currentStanding = 350, currentReactionThreshold = 300, nextReactionThreshold = 900 }) and
    view.reputationBar.minimum == 300 and view.reputationBar.maximum == 900 and view.reputationBar.value == 350 and
    view.reputationStanding.text == "Neutre : 50 / 600",
    "rank and in-rank progress are derived from native faction thresholds")
assert(not view:SetReputationProgress(nil) and view.reputationBar.value == 0,
    "missing native reputation data remains explicitly unavailable")
view:SetEntries({}, {}, nil)
view:Show()
assert(view.frame.shown, "the BarbaCraft page appears")
view:Hide()
assert(not view.frame.shown, "the BarbaCraft page hides")
assert(#view.rows == 0 and view.detailBody.text:find("Banque non vérifiée.", 1, true),
    "unknown bank stock appears on the right while categories are empty")
assert(not (view.headers.orders and view.headers.orders:IsShown()) and
    not (view.headers.crates and view.headers.crates:IsShown()),
    "empty merchant categories remain hidden")
view:SetEntries({
    { record = { itemID = 601, name = "Caisse à remplir", category = "crates", verified = true }, name = "Caisse à remplir", ownedKnown = 1,
        displayCategory = "crates_fill", preparationCount = 1, delivery = { state = "unknown" } },
    { record = { itemID = 602, name = "Caisse scellée", category = "crates", verified = true, deliveryMode = "sealed_crate", filledState = "sealed", filledStateVerified = true }, name = "Caisse scellée", ownedKnown = 1,
        displayCategory = "crates_deliver", delivery = { state = "immediate", immediateCount = 1 } },
    { record = { itemID = 603, name = "Commission à réaliser", category = "orders", verified = true }, name = "Commission à réaliser", ownedKnown = 1,
        displayCategory = "orders_prepare", delivery = { state = "unknown" } },
    { record = { itemID = 604, name = "Commission à livrer", category = "orders", verified = true }, name = "Commission à livrer", ownedKnown = 1,
        materialReadyCount = 1,
        displayCategory = "orders_deliver", delivery = { state = "immediate", immediateCount = 1 } },
}, {}, {})
assert(view.headers.orders and view.headers.crates,
    "the two merchant categories are created when they have entries")
assert(view.headers.crates.ButtonText.text == "Caisses détournées" and
    view.headers.orders.ButtonText.text == "Commissions d’artisanat",
    "merchant categories use the requested order and labels")
assert(#view.rows == 4 and view.headers.orders:IsShown() and view.headers.crates:IsShown(),
    "all nonempty merchant categories remain visible")
assert(view.rows[1].Count.text == "" and view.rows[2].Count.text == " [1]" and
    view.rows[3].Count.text == "" and view.rows[4].Count.text == " [1]",
    "badges count only filled crates and commissions whose requested objects are actually available")
view:SetEntries({}, {}, {})
assert(#view.rows == 0 and not view.detailBody.text:find("Banque non vérifiée.", 1, true),
    "confirmed empty categories need no placeholder")
assert(view.headers.orders.template == "ProfessionsRecipeListCategoryTemplate" and
    view.headers.orders.ButtonText.font == "Game15Font_Shadow" and
    view.headers.orders.titleColor == NORMAL_FONT_COLOR and view.headers.orders.CollapseButton.collapsed == false and
    not view.headers.orders.RankBar.shown,
    "merchant categories reuse the native profession category visual and neutral title color")
assert(view.headers.orders:GetHeight() >= 25 and view.headers.orders.ButtonText.wordWrap == true,
    "merchant category headers support wrapped titles and allocate their measured height")
assert(view.detailHeader.points[1][4] == 28 and view.detailHeader.points[1][5] == -33 and
    view.detailTitle.points[1][1] == "TOPLEFT" and view.detailTitle.points[1][4] == 14 and
    view.detailTitle.points[1][5] == 0 and #view.detailTitle.points == 2,
    "detail icon and output title follow native schematic-form anchors and use the available width")
assert(view.detailBody.text:find("Choisissez une commission ou une caisse", 1, true),
    "the empty detail pane gives a short player-facing prompt")
local beltRecord = { itemID = 4329, name = "Ceinture de l’étoile", category = "orders", verified = true,
    requirementsVerified = true, requirements = { { alternatives = { { { itemID = 3864, quantity = 1 } } } } },
    requestedRecipe = { recipeID = 3864 } }
view:SetEntries({ { record = beltRecord, name = beltRecord.name, ownedKnown = 1,
    preparationReason = "recipe_unlearned", delivery = { state = "unknown" } } }, { [4329] = 1 }, {})
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailBody.text:find("Vous n'avez pas appris cette recette%."),
    "an explicitly unlearned Star Belt recipe gets a short and distinct player-facing explanation")
view:SetEntries({ { record = beltRecord, name = beltRecord.name, ownedKnown = 1,
    preparationReason = "recipe_data_unavailable", delivery = { state = "unknown" } } }, { [4329] = 1 }, {})
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailBody.text:find("inconnues %(données de recette indisponibles%)"),
    "an unavailable recipe response is not described as an unlearned recipe")
local envelope = { itemID = 262888, name = "Commission de compagnon scellée", category = "orders", sealedEnvelope = true }
view:SetEntries({ { record = envelope, name = envelope.name, ownedKnown = 1,
    displayCategory = "orders_prepare", delivery = { state = "unknown" } } }, { [262888] = 1 }, {})
assert(view.rows[1].Name.text == "Companion scellée" or view.rows[1].Name.text:find("scellée", 1, true),
    "a sealed envelope is listed as an item to open without fabricating its hidden order")
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailBody.text == "Ouvrez cette enveloppe dans vos sacs pour découvrir la commission." and #view.componentRows == 0,
    "sealed-envelope details give one concise manual-open instruction and no guessed components")
local record = {
    itemID = 123, name = "Commission d'artisan : Commande test", icon = 1,
    category = "orders", verified = true, requiredLevel = 10,
    completionType = "daily", dailyLimit = 1,
    individualRewards = { { itemID = 900, quantity = 2 } },
    requirementsVerified = true,
    requirements = { { alternatives = {
        { { itemID = 2770, quantity = 20 } },
        { { itemID = 2771, quantity = 20 } },
    } } },
}
view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
assert(#view.rows == 1, "an owned record appears in the list")
assert(view.rows[1].Icon == nil, "merchant reputation rows do not contain quest, commission or crate demand icons")
assert(view.rows[1].Name.text:find("Commande test", 1, true), "the list uses the shortened display name")
assert(not view.rows[1].Name.text:find("[?]", 1, true), "unknown counts do not appear in the list")
assert(not view.rows[1].Name.text:find("Poss", 1, true), "the owned count is omitted from list rows")
assert(view.rows[1].Icon == nil and view.rows[1].Count and view.rows[1].Count.text == "",
    "native recipe rows keep the standard count field empty unless a preparation count is known")
assert(view.rows[1].Name.points[1][1] == "LEFT" and view.rows[1].Name.points[1][2] == view.rows[1].SkillUps and
    view.rows[1].Count.points[1][1] == "LEFT" and view.rows[1].Count.points[1][2] == view.rows[1].Name,
    "native recipe label and count retain their original adjacent horizontal anchors")
view.detailScroll.scripts.OnSizeChanged(view.detailScroll, 440)
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailTitle.text == record.name, "the detail pane retains the full object name")
local function detailContains(fragment)
    for _, label in ipairs(view.detailLabels) do
        if label.text:find(fragment, 1, true) then return true end
    end
    return false
end
assert(detailContains("Récompenses et réputation") and view.itemTooltipRowPool[1].Name.text:find("Objet 900", 1, true),
    "identified individual rewards render as native-tooltip item rows")
assert(view.componentRows[1].width > 0 and view.componentRows[1].width <= view.detailContent:GetWidth() - 40 and view.componentRows[1].Name.text:find("/ 20 ", 1, true) and
    not view.componentRows[1].Name.text:find("×", 1, true),
    "component rows retain the native slot and show the required quantity before the name without a multiplication sign")
assert(detailContains("ou"), "alternative fulfillment bundles are visibly separated with « ou »")
local requiredLevelRows = 0
for _, label in ipairs(view.detailLabels) do
    if label.text:find("Niveau requis : 10", 1, true) then requiredLevelRows = requiredLevelRows + 1 end
end
assert(requiredLevelRows == 1, "the delivery panel does not repeat the required-level line")
assert(view.itemTooltipRowPool[1]:GetHeight() > 20,
    "long native-item detail lines expand vertically instead of being clipped to a fixed row")
assert(view.itemTooltipRowPool[1].Name.wordWrap == true and view.itemTooltipRowPool[1].Name.width > 0,
    "long reward names wrap inside their measured item row")
for _, label in ipairs(view.detailLabels) do
    assert(label.wordWrap == true and label.width > 0,
        "delivery and reward labels wrap within the measured detail pane")
end
view.itemTooltipRowPool[1].scripts.OnEnter(view.itemTooltipRowPool[1])
assert(GameTooltip.itemID == 900 and GameTooltip:GetOwner() == view.itemTooltipRowPool[1],
    "reward rows use the native item tooltip so other compatible addons can enrich them")
view.itemTooltipRowPool[1].scripts.OnLeave(view.itemTooltipRowPool[1])
GameTooltip.lines = {}
view.detailHeader.scripts.OnEnter(view.detailHeader)
local dailyStatusInTooltip = false
for _, line in ipairs(GameTooltip.lines) do
    if line:find("Quête quotidienne", 1, true) and line:find("disponibilité inconnue", 1, true) then dailyStatusInTooltip = true end
end
assert(dailyStatusInTooltip, "uncertain daily availability remains available in the private detail tooltip")
view.detailHeader.scripts.OnEnter(view.detailHeader)
local dailyStatusOccurrences = 0
for _, line in ipairs(GameTooltip.lines) do
    if line:find("Quête quotidienne", 1, true) then dailyStatusOccurrences = dailyStatusOccurrences + 1 end
end
assert(dailyStatusOccurrences == 1 and itemTooltipPostCallRegistrations == 1,
    "repeated and asynchronous native item tooltip renders do not add duplicate BarbaCraft callbacks or lines")
local refreshedEntry = {
    record = record, name = record.name, ownedKnown = 1,
    delivery = { state = "immediate", immediateCount = 1, potentialCount = 2 },
}
view:SetEntries({ refreshedEntry }, { [123] = 1 }, {})
assert(view.selectedEntry == refreshedEntry, "refresh rebinds the selected detail to current inventory results")
assert(detailContains("Livraisons immédiates : 1") and
    not view.detailBody.text:find("Livraisons immédiates", 1, true),
    "delivery totals stay in their own section instead of repeating in the summary")
view.scroll:SetVerticalScroll(12)
view.detailScroll:SetVerticalScroll(9)
local movedRecord = {
    itemID = record.itemID, name = "Commission d'artisan : élixir test", category = "orders", verified = true,
}
local movedEntry = { record = movedRecord, name = movedRecord.name, ownedKnown = 1,
    delivery = { state = "unknown", materialPotentialCount = 1, deliveryRestrictionsUnknown = true } }
view:SetEntries({ movedEntry }, { [123] = 0 }, { [123] = 1 })
assert(view.selected == movedRecord and view.selectedEntry == movedEntry,
    "selection follows the stable item ID through bank-to-bag inventory snapshots")
local movedBackEntry = {
    record = record, name = record.name, ownedKnown = 1,
    preparationCount = 1,
    delivery = { state = "unknown", materialPotentialCount = 1, deliveryRestrictionsUnknown = true },
}
view:SetEntries({ movedBackEntry }, { [123] = 0 }, { [123] = 1 })
assert(view.selected == record and view.selectedEntry == movedBackEntry,
    "selection also survives the reverse bag-to-bank transfer")
view:SetEntries({ movedBackEntry }, { [123] = 0 }, { [123] = 1 })
assert(view.selected == record and view.selectedEntry == movedBackEntry,
    "duplicate inventory events for one transfer keep the same selected record")
local partialPileRecord = { itemID = 248777, name = "Caisse scellée", category = "crates", verified = true }
local partialPile = { record = partialPileRecord, name = partialPileRecord.name, ownedKnown = 4,
    delivery = { state = "unknown", materialPotentialCount = 4 } }
view:SetEntries({ partialPile }, { [248777] = 4 }, {})
view.selected = partialPileRecord
view.selectedEntry = partialPile
view.selectedItemID = 248777
local partialPileAfterTurnIn = { record = partialPileRecord, name = partialPileRecord.name, ownedKnown = 3,
    delivery = { state = "unknown", materialPotentialCount = 3 } }
view:SetEntries({ partialPileAfterTurnIn }, { [248777] = 3 }, {})
assert(view.selectedItemID == 248777 and view.selectedEntry == partialPileAfterTurnIn and
    view.selectedEntry.ownedKnown == 3,
    "a partial pile delivery refreshes the count while keeping the selected item")
view:SetEntries({}, {}, nil)
assert(view.selectedItemID == 248777 and view.selectedEntry == nil,
    "a missing bag entry does not clear selection while bank contents are unknown")
view:SetEntries({}, {}, {})
assert(view.selectedItemID == nil and view.selected == nil and view.selectedEntry == nil,
    "the final item copy clears selection after both inventory sources prove zero")
local preservedListOffset = view.scroll:GetVerticalScroll()
view:SetEntries({ movedBackEntry }, { [123] = 0 }, { [123] = 1 })
local detailMaximum = math.max(0, view.detailContent:GetHeight() - view.detailScroll:GetHeight())
assert(view.scroll:GetVerticalScroll() == math.min(preservedListOffset, math.max(0, view.listContent:GetHeight() - view.scroll:GetHeight())) and
    view.detailScroll:GetVerticalScroll() == math.min(9, detailMaximum),
    "inventory refresh retains scroll offsets and clamps a shortened detail pane to its valid range")
assert(view.rows[1].scripts.OnEnter == nil and view.rows[1].scripts.OnLeave == nil,
    "commission-name hover does not replace native profession tooltips")
assert(view.rows[1].Count.text == "", "bank stock that only supports preparation does not claim delivery readiness")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    materialReadyCount = 1,
    delivery = { state = "immediate", immediateCount = 1 } } }, { [123] = 1 }, {})
assert(view.rows[1].Count.text == " [1]", "confirmed ready commissions use the native count field")
view.search:SetText("aucun résultat")
view:RefreshList()
assert(view.selected == nil and view.selectedEntry == nil, "filtering out a selected record clears stale selection")
assert(not view.headers.orders:IsShown() and not view.headers.crates:IsShown(),
    "search results with no entries hide all category headers")
assert(view.detailTitle.text == "Détails", "detail pane returns to its neutral state after filtering")
view.search:SetText("")
local accentedRecord = { itemID = 126, name = "Commission d'artisan : élixir de test", category = "orders", verified = true }
view:SetEntries({ { record = accentedRecord, name = accentedRecord.name, ownedKnown = 1,
    delivery = { state = "unknown" } } }, { [126] = 1 }, {})
assert(view.rows[1].Name.text:find("Élixir de test", 1, true), "French accented initials are capitalized in list labels")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    delivery = { state = "unknown" } } }, { [123] = 1 }, {})
view.search:SetText("Commande test")
assert(view:NavigateToItem(123), "an owned commission can be opened directly from the component detail window")
assert(view.selectedItemID == 123 and view.collapsed.orders == false and view.search:GetText() == "",
    "direct commission navigation clears filters, expands orders, and selects the requested item ID")
assert(view.rows[1] and view.rows[1].record.itemID == 123,
    "direct commission navigation leaves the selected item visible in the list")
view.search:SetText("")
view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
view.rows[1].scripts.OnClick(view.rows[1])
assert(#view.componentRows == 2, "each verified alternative has its own component row")
local hasAlternativesHeading = false
for _, label in ipairs(view.detailLabels) do
    if label.text == "Composants au choix" then hasAlternativesHeading = true end
    assert(not label.text:find("Option %d", 1, false), "numbered option labels are omitted")
end
assert(hasAlternativesHeading, "alternatives are clearly exclusive without numbered option labels")
GameTooltip.lines = {}
view.componentRows[1].scripts.OnEnter(view.componentRows[1])
assert(GameTooltip.itemID == 2770 and GameTooltip:GetOwner() == view.componentRows[1],
    "component rows open the native item tooltip for each alternative")
assert(view.componentRows[1].item.missing == nil and #GameTooltip.lines == 0,
    "component hover keeps the native tooltip uncluttered by extra counts or stock details")
local modifiedLink
IsModifiedClick = function(kind) return kind == "CHATLINK" end
HandleModifiedItemClick = function(link) modifiedLink = link end
view.componentRows[1].scripts.OnMouseUp(view.componentRows[1], "LeftButton")
assert(modifiedLink == "item:2770", "shift-click delegates the real item link to Blizzard's modified-click handler")
IsModifiedClick = function() return false end
IsAltKeyDown = function() return true end
IsShiftKeyDown = function() return false end
assert(namespace.HandleMerchantItemModifiedClick(view.componentRows[1], "LeftButton", 2770),
    "alt-click remains reserved for the existing BarbaCraft detail handler")
IsAltKeyDown = function() return false end
assert(view.componentRows[1].Sources.text:find("?", 1, true), "source indicators preserve unknown bank data")
assert(view.componentRows[1].Name.text:find("?", 1, true) and view.componentRows[1].Name.text:find("/ 20 ", 1, true) and
    not view.componentRows[1].Button.Count:IsShown(),
    "available and required amounts stay before the name without covering the native item icon")
assert(view.componentRows[1].Sources.text:find("|TInterface\\Cursor\\Buy:16:16:0:0|t", 1, true),
    "merchant reputation details use the native merchant buy cursor texture")
GameTooltip.lines = {}
view.detailHeader.scripts.OnEnter(view.detailHeader)
local bankUncertaintyInTooltip = false
for _, line in ipairs(GameTooltip.lines) do
    if line:find("contenu de la banque n’est pas connu", 1, true) then bankUncertaintyInTooltip = true end
end
assert(bankUncertaintyInTooltip, "technical bank coverage notes remain available in the private detail tooltip")

view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    delivery = { state = "unknown", potentialCount = 0 } } }, { [123] = 1 }, {})
assert(view.rows[1].Count.text == "", "zero potential is omitted from the native count field")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1, bankUnknown = true,
    delivery = { state = "unknown", materialPotentialCount = 0, materialPotentialIsLowerBound = true } } }, { [123] = 1 }, nil)
assert(view.rows[1].Count.text == "", "an unchecked bank gives no badge when no preparation is verified")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    preparationCount = 2, delivery = { state = "unknown", potentialCount = 2 } } }, { [123] = 2 }, {})
assert(view.rows[1].Count.text == "", "potential fabrication does not claim requested objects are ready to deliver")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    delivery = { state = "unknown", potentialCount = nil } } }, { [123] = 1 }, {})
assert(view.rows[1].Count.text == "", "unknown potential gives no badge")

local twoColumnRecord = {
    itemID = 125, name = "Commande à deux composants", category = "orders", verified = true,
    requirementsVerified = true,
    requirements = { { alternatives = { { { itemID = 2770, quantity = 2 }, { itemID = 2771, quantity = 3 } } } } },
}
view:SetEntries({ { record = twoColumnRecord, name = twoColumnRecord.name, ownedKnown = 1,
    delivery = { state = "unknown" } } }, {}, {})
view.rows[1].scripts.OnClick(view.rows[1])
view.detailContent:SetWidth(500)
view:RefreshDetails()
assert(#view.componentRows == 2 and view.componentRows[1].points[1][4] < view.componentRows[2].points[1][4],
    "wide detail panes place independent component rectangles in two columns")

view.headers.orders.scripts.OnClick(view.headers.orders)
assert(view.selected == nil, "collapsing the selected category clears the stale detail selection")
view.headers.orders.scripts.OnClick(view.headers.orders)

local candidate = { itemID = 124, name = "Caisse detournee : Caisse candidate", icon = 1, category = "crates", candidate = true }
view:SetEntries({ {
    record = candidate, name = candidate.name, ownedKnown = 1, observedInInventory = true,
    bankUnknown = true, delivery = { state = "unknown" },
} }, { [124] = 1 }, nil)
assert(view.rows[1].Name.text:find("Caisse candidate", 1, true) and
    not view.rows[1].Name.text:find("Caisse detournee", 1, true),
    "crate list rows omit a redundant crate prefix")
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailHeader.record == candidate and view.detailHeader.scripts.OnEnter,
    "candidate ID and provenance are available in the private header tooltip rather than occupying the detail text")
assert(view.rows[1].scripts.OnEnter == nil and view.rows[1].scripts.OnLeave == nil,
    "crate-name hover does not create a custom tooltip")
assert(not view.detailBody.text:find("ID candidat", 1, true), "technical verification status is not shown in the player-facing details")

local sealed = {
    itemID = 248776, name = "Caisse de compagnon scellee", icon = 1,
    category = "crates", verified = true, variant = "sealed_crate",
    deliveryMode = "sealed_crate", filledState = "sealed", filledStateVerified = true,
    questID = 91900, requirementsVerified = false,
    deliveryRecipient = "représentant commercial de votre faction",
}
view:SetEntries({ {
    record = sealed, name = sealed.name, ownedKnown = 1,
    delivery = { state = "immediate", immediateCount = 1, potentialCount = 1,
        resourcePlan = { crafts = { [2770] = 2 }, bought = { [2771] = 1 } } },
} }, { [248776] = 1 }, {})
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.rows[1].Count.text:find("[1]", 1, true),
    "the crate row displays the number already filled and possessed, not a preparation potential (got " ..
    tostring(view.rows[1].Count.text) .. "; category " .. tostring(view.rows[1].record.category) .. ")")
assert(view.detailContent:GetHeight() > 0 and view.detailLabels[1].text:find("Déjà remplie", 1, true),
    "sealed crates show their filled state independently of unknown delivery eligibility and without fill components")
assert(view.detailLabels[2].text:find("représentant commercial de votre faction", 1, true),
    "sealed crate details name the faction trade representative as recipient")
assert(#view.componentRows == 0 and not view.itemTooltipRowPool[1].shown,
    "sealed crates suppress both requirement rows and optional crafting plans")
assert(not detailContains("Éligibilité :") and not detailContains("Conditions non établies") and
    not view.detailBody.text:find("Préparations possibles", 1, true),
    "verified sealed crates suppress unknown eligibility and preparation diagnostics")
assert(detailContains("représentant commercial de votre faction"),
    "the faction-neutral recipient is shown without inventing a faction-specific NPC")
assert(view:NavigateToItem(248776) and view.selectedItemID == 248776,
    "an Alt-click destination can select a possessed crate in the merchant tab")
local bankSealed = { record = sealed, name = sealed.name, ownedKnown = 2, bagCount = 1, bankCount = 1,
    delivery = { state = "immediate", immediateCount = 1 } }
view:SetEntries({ bankSealed }, { [248776] = 1 }, { [248776] = 1 })
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailBody.text:find("À récupérer en banque : 1", 1, true),
    "sealed crate detail shows only the verified number that must be retrieved from the bank")
assert(not detailContains("Composants nécessaires") and not detailContains("alternatives de remplissage"),
    "bank retrieval does not reintroduce crate fill requirements")

view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
local allocatedBlocks, allocatedObjects = #view.dynamicBlocks, #objects
view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
assert(#view.dynamicBlocks == allocatedBlocks and #objects == allocatedObjects,
    "repeated refresh reuses category, empty-state, and item-row frames (blocks " .. #view.dynamicBlocks .. "/" .. allocatedBlocks .. "; frames " .. #objects .. "/" .. allocatedObjects .. ")")
assert(#view.rows == 1, "refresh reuses the visible item-row pool")

local requestedRecipe = { recipeID = 10490, professionID = 165, reagents = {
    { itemID = 4234, quantity = 12 }, { itemID = 4236, quantity = 2 }, { itemID = 4291, quantity = 2 },
} }
namespace.ResolveMerchantRequestedRecipe = function(candidate)
    assert(candidate.itemID == 264092)
    return { itemID = 8174, quantity = 1, recipeID = 10490, professionID = 165, recipe = requestedRecipe }, "verified"
end
local unlearnedOrder = { itemID = 264092, name = "Commission test", category = "orders", candidate = true,
    requirementsVerified = false }
view:SetEntries({ { record = unlearnedOrder, name = unlearnedOrder.name, ownedKnown = 1,
    delivery = { state = "unknown" } } }, { [264092] = 1 }, {})
view.rows[1].scripts.OnClick(view.rows[1])
assert(#view.componentRows == 4 and view.componentRows[1].item.itemID == 8174 and
    view.componentRows[2].item.itemID == 4234 and view.componentRows[2].item.quantity == 12 and
    view.componentRows[3].item.itemID == 4236 and view.componentRows[3].item.quantity == 2 and
    view.componentRows[4].item.itemID == 4291 and view.componentRows[4].item.quantity == 2,
    "an unlearned commission recipe shows its exact demanded item and all verified recipe components")

local testedProfession = 164
namespace.ResolveMerchantRequestedRecipe = function(candidate)
    assert(candidate.itemID == 264092)
    return { itemID = 8174, quantity = 1, recipeID = 10490, professionID = testedProfession, recipe = requestedRecipe }, "verified"
end
local orderEntry = { record = unlearnedOrder, name = unlearnedOrder.name, ownedKnown = 1,
    preparationReason = "recipe_unlearned", delivery = { state = "preparable", potentialCount = 1,
        resourcePlan = { crafts = { [4234] = 12 }, bought = { [4291] = 2 } } } }
namespace.GetPracticedComponentUtilityProfessions = function() return { [165] = true }, true end
view:SetEntries({ orderEntry }, { [264092] = 1, [8174] = 1 }, {})
view:RefreshDetails()
assert(#view.componentRows == 1 and view.componentRows[1].item.itemID == 8174)
assert(detailContains("Vous ne pratiquez pas la forge."))
assert(not detailContains("Composants pour une fabrication") and not detailContains("Fabrications intermédiaires estimées") and
    not detailContains("Fournitures à acheter") and not detailContains("Préparations possibles") and
    not detailContains("Livraisons préparables") and not detailContains("Vous n'avez pas appris cette recette."))
assert(view.detailBody.text:find("Possédé : 1", 1, true))
orderEntry.delivery = { state = "immediate", immediateCount = 1 }
view:RefreshDetails()
assert(#view.componentRows == 1 and view.componentRows[1].item.itemID == 8174 and
    detailContains("Livraisons immédiates : 1"), "an already acquired product remains deliverable without its profession")
orderEntry.delivery = { state = "unknown" }
namespace.GetPracticedComponentUtilityProfessions = function() return { [164] = true }, true end
view:RefreshDetails()
assert(#view.componentRows == 4 and not detailContains("Vous ne pratiquez pas la forge."))
namespace.GetPracticedComponentUtilityProfessions = function() return { [165] = true }, false end
view:RefreshDetails()
assert(#view.componentRows == 4 and not detailContains("Vous ne pratiquez pas la forge."), "incomplete profession data preserves verified components")
namespace.GetPracticedComponentUtilityProfessions = nil

namespace.ResolveMerchantRequestedRecipe = function(candidate)
    assert(candidate.itemID == 264144)
    return { itemID = 18258, quantity = 1 }, "recipe_ambiguous"
end
local ambiguousOrder = { itemID = 264144, name = "Commission ambiguë", category = "orders", candidate = true,
    requirementsVerified = false }
view:SetEntries({ { record = ambiguousOrder, name = ambiguousOrder.name, ownedKnown = 1,
    delivery = { state = "unknown" } } }, { [264144] = 1 }, {})
view.rows[1].scripts.OnClick(view.rows[1])
assert(#view.componentRows == 1 and view.componentRows[1].item.itemID == 18258 and
    detailContains("Les composants de fabrication ne sont pas établis"),
    "an ambiguous recipe shows the verified requested object and explicitly retains unknown components")

print("TestMerchantReputationView.lua: all assertions passed")
