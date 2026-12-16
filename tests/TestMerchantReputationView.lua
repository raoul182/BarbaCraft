local namespace = {}
local objects = {}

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
    function object:SetAutoFocus() end
    function object:SetTextInsets() end
    function object:SetFontObject(value) self.font = value end
    function object:SetTextColor(...) self.textColor = { ... } end
    function object:SetJustifyH() end
    function object:SetJustifyV() end
    function object:SetWordWrap() end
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
    function object:SetAtlas(value) self.atlas = value end
    function object:SetTexCoord() end
    function object:SetText(value) self.text = value end
    function object:GetText() return self.text end
    function object:SetScript(name, callback) self.scripts[name] = callback end
    function object:Show() self.shown = true end
    function object:Hide() self.shown = false end
    function object:IsShown() return self.shown end
    function object:GetFrameLevel() return 100 end
    function object:GetHeight() return self.height end
    function object:GetWidth() return self.width end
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
    if template == "ListHeaderVisualTemplate" then
        object.ButtonText = object:CreateFontString(nil, "ARTWORK", "Game15Font_Shadow")
        object.CollapseButton = { UpdateCollapsedState = function(self, collapsed) self.collapsed = collapsed end }
    end
    objects[#objects + 1] = object
    return object
end
wipe = function(value) for key in pairs(value) do value[key] = nil end end
GameTooltip = {
    lines = {},
    SetOwner = function() end,
    SetText = function(self, text) self.title = text end,
    AddLine = function(self, text) self.lines[#self.lines + 1] = text end,
    Show = function() end,
    Hide = function() end,
}
namespace.GetVendorSupply = function(itemID)
    if itemID == 2770 then return { priceCopper = 100 } end
end

assert(loadfile("MerchantReputationView.lua"))("BarbaCraft", namespace)
local parent = { CraftingPage = newObject() }
parent.CraftingPage.RankBar = newObject()
local frame = namespace.MerchantReputationView.Create(parent)
assert(frame and namespace.MerchantReputationView.left and namespace.MerchantReputationView.right,
    "the page owns separate list and detail regions")
assert(frame.points[1][1] == "TOPLEFT" and frame.points[1][5] == -72,
    "the content panel keeps the alpha3 inset")
local view = namespace.MerchantReputationView
assert(frame.parent == parent, "the page is an independently owned sibling of the native profession page")
assert(view.leftTitle == nil, "the list column begins directly with its searchable category controls")
assert(view.left.template == "InsetFrameTemplate" and view.right.template == "InsetFrameTemplate",
    "merchant list and detail panes use native Blizzard inset frames")
assert(view.search.template == "SearchBoxTemplate", "merchant search uses the native search box styling")
assert(frame and frame.textures and frame.textures[2].atlas == "Profession-Background-Template2",
    "merchant reputation uses Forever's native crafting page atlas")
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
assert(view.headers.orders and view.headers.crates, "both collapsible categories are created")
assert(view.headers.orders.ButtonText.text:find("Commissions d'artisans", 1, true), "commission category uses the requested player-facing label")
assert(view.headers.crates.ButtonText.text:find("Caisses détournées", 1, true), "crate category identifies the diverted crates")
assert(#view.rows == 0 and view.detailBody.text:find("Banque non vérifiée.", 1, true), "unknown bank stock appears on the right")
view:SetEntries({}, {}, {})
assert(#view.rows == 0 and not view.detailBody.text:find("Banque non vérifiée.", 1, true),
    "confirmed empty categories need no placeholder")
assert(view.headers.orders.template == "ListHeaderVisualTemplate" and
    view.headers.orders.ButtonText.font == "Game15Font_Shadow" and view.headers.orders.CollapseButton.collapsed == false,
    "merchant categories use the native visual template and collapse state")
assert(view.detailBody.text:find("Choisissez une commission ou une caisse", 1, true),
    "the empty detail pane gives a short player-facing prompt")
local record = {
    itemID = 123, name = "Commission d'artisan : Commande test", icon = 1,
    category = "orders", verified = true,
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
assert(view.rows[1].Icon == nil and view.rows[1].Count == nil, "list rows have no item icon or secondary count line")
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailTitle.text == record.name, "the detail pane retains the full object name")
local function detailContains(fragment)
    for _, label in ipairs(view.detailLabels) do
        if label.text:find(fragment, 1, true) then return true end
    end
    return false
end
assert(detailContains("Récompenses et réputation") and detailContains("Objet 900"),
    "structured individual rewards render in their own section")
GameTooltip.lines = {}
view.detailHeader.scripts.OnEnter(view.detailHeader)
local dailyStatusInTooltip = false
for _, line in ipairs(GameTooltip.lines) do
    if line:find("Quête quotidienne", 1, true) and line:find("disponibilité inconnue", 1, true) then dailyStatusInTooltip = true end
end
assert(dailyStatusInTooltip, "uncertain daily availability remains available in the private detail tooltip")
local refreshedEntry = {
    record = record, name = record.name, ownedKnown = 1,
    delivery = { state = "immediate", immediateCount = 1, potentialCount = 2 },
}
view:SetEntries({ refreshedEntry }, { [123] = 1 }, {})
assert(view.selectedEntry == refreshedEntry, "refresh rebinds the selected detail to current inventory results")
assert(view.detailBody.text:find("Livraisons imm", 1, true), "detail refreshes immediate delivery count")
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
view:SetEntries({ movedBackEntry }, { [123] = 0 }, { [123] = 1 })
local detailMaximum = math.max(0, view.detailContent:GetHeight() - view.detailScroll:GetHeight())
assert(view.scroll:GetVerticalScroll() == 12 and view.detailScroll:GetVerticalScroll() == math.min(9, detailMaximum),
    "inventory refresh retains scroll offsets and clamps a shortened detail pane to its valid range")
view.rows[1].scripts.OnEnter(view.rows[1])
assert(view.rows[1].Name.text:find("[1]", 1, true), "a proved material count appears without a delivery qualifier")
view.search:SetText("aucun résultat")
view:RefreshList()
assert(view.selected == nil and view.selectedEntry == nil, "filtering out a selected record clears stale selection")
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
local missingUnknown = false
for _, line in ipairs(GameTooltip.lines) do if line:find("Manquant : ?", 1, true) then missingUnknown = true end end
assert(view.componentRows[1].item.missing == nil and missingUnknown,
    "unknown bank stock keeps missing quantity unknown in the component tooltip")
assert(view.componentRows[1].Sources.text:find("?", 1, true), "source indicators preserve unknown bank data")
assert(view.componentRows[1].Name.text:find(" / 20|r ", 1, true),
    "available quantity, requirement and item name share the same line")
assert(view.componentRows[1].Sources.text:find("|TInterface\\Cursor\\Buy:13:13:0:0|t", 1, true),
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
assert(not view.rows[1].Name.text:find("%[0%]"), "zero potential is omitted from merchant reputation list names")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1, bankUnknown = true,
    delivery = { state = "unknown", materialPotentialCount = 0, materialPotentialIsLowerBound = true } } }, { [123] = 1 }, nil)
assert(not view.rows[1].Name.text:find("[", 1, true), "an unchecked bank gives no badge when no preparation is verified")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    preparationCount = 2, delivery = { state = "unknown", potentialCount = 2 } } }, { [123] = 2 }, {})
assert(view.rows[1].Name.text:find("%[2%]"), "positive potential remains visible in merchant reputation list names")
view:SetEntries({ { record = record, name = record.name, ownedKnown = 1,
    delivery = { state = "unknown", potentialCount = nil } } }, { [123] = 1 }, {})
assert(not view.rows[1].Name.text:find("[", 1, true), "unknown potential gives no badge")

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
assert(not view.detailBody.text:find("ID candidat", 1, true), "technical verification status is not shown in the player-facing details")

local sealed = {
    itemID = 248776, name = "Caisse de compagnon scellee", icon = 1,
    category = "crates", verified = true, variant = "sealed_crate",
    deliveryMode = "sealed_crate", filledState = "sealed", filledStateVerified = true,
    questID = 91900, requirementsVerified = false,
    deliveryNPC = "Marcy Fournier / Dokimi",
}
view:SetEntries({ {
    record = sealed, name = sealed.name, ownedKnown = 1,
    delivery = { state = "immediate", immediateCount = 1, potentialCount = 1 },
} }, { [248776] = 1 }, {})
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailContent:GetHeight() > 0 and view.detailLabels[1].text:find("Caisse remplie", 1, true),
    "sealed crates show their filled state independently of unknown delivery eligibility and without fill components")
assert(view.detailLabels[2] and view.detailLabels[2].text:find("Livraison :", 1, true),
    "filled state and turn-in eligibility are shown separately")
assert(view.detailBody.text:find("Marcy Fournier / Dokimi", 1, true),
    "verified turn-in NPCs are shown in the player-facing details")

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

print("TestMerchantReputationView.lua: all assertions passed")
