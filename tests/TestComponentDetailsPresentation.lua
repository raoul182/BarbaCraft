local namespace = {}
local createdFrames, requestedItemNames, loadedItemNames = {}, {}, {}
local nativeLayoutCalls, emulateNativeLayout = {}, false
local function loadAddonFile(path)
    assert(loadfile(path))("BarbaCraft", namespace)
end
loadAddonFile("VendorSupplies.lua")
loadAddonFile("RecipeSources.lua")

local function fontString()
    local value = { text = "" }
    function value:SetJustifyH() end
    function value:SetJustifyV() end
    function value:SetTextColor() end
    function value:SetPoint(...) self.point = { ... } end
    function value:SetText(text) self.text = text end
    function value:GetText() return self.text end
    function value:GetStringWidth() return #self.text * 7 end
    function value:GetStringHeight()
        local width = self.width or 108
        local lines = math.max(1, math.ceil((#self.text * 7) / width))
        return lines * 14
    end
    function value:SetWidth(width) self.width = width end
    function value:GetWidth() return self.width end
    function value:SetHeight(height) self.height = height end
    function value:GetHeight() return self.height end
    function value:ClearAllPoints() self.points = {} end
    function value:SetPoint(...) self.points = self.points or {}; self.points[#self.points + 1] = { ... } end
    function value:GetNumPoints() return #(self.points or {}) end
    function value:GetPoint(index) return unpack(self.points[index]) end
    function value:SetScale(scale) self.scale = scale end
    function value:SetFontObject() end
    function value:SetWordWrap() end
    return value
end

local function frame()
    local value = { scripts = {}, visible = false }
    function value:SetHeight(height) self.height = height end
    function value:SetWidth(width) self.width = width end
    function value:SetSize(width, height) self.width, self.height = width, height end
    function value:GetWidth() return self.width end
    function value:GetLeft() return self.left end
    function value:GetRight() return type(self.left) == "number" and type(self.width) == "number" and self.left + self.width or nil end
    function value:GetTop() return self.top end
    function value:GetBottom() return type(self.top) == "number" and type(self.height) == "number" and self.top - self.height or nil end
    function value:EnableMouse() end
    function value:CreateTexture()
        local texture = {}
        function texture:SetSize(width, height) self.width, self.height = width, height end
        function texture:SetPoint(...) self.point = { ... } end
        function texture:SetAtlas() end
        function texture:SetTexture(value) self.texture = value end
        return texture
    end
    function value:CreateFontString() return fontString() end
    function value:SetScript(name, callback) self.scripts[name] = callback end
    function value:ClearAllPoints() end
    function value:SetPoint(...) self.point = { ... } end
    function value:Show() self.visible = true end
    function value:Hide() self.visible = false end
    function value:RegisterEvent() end
    createdFrames[#createdFrames + 1] = value
    return value
end

CreateFrame = function() return frame() end
Enum = { CraftingReagentType = { Basic = 1 } }
GridLayoutMixin = { Direction = { TopLeftToBottomRightVertical = "vertical" } }
Professions = {
    LayoutReagentSlots = function(slots, container, spacingX, spacingY, stride, direction)
        local heights = {}
        for index, slot in ipairs(slots) do heights[index] = slot.height end
        nativeLayoutCalls[#nativeLayoutCalls + 1] = {
            spacingX = spacingX, spacingY = spacingY, stride = stride,
            direction = direction, heights = heights,
        }
        if emulateNativeLayout then
            local columns = math.max(1, math.ceil(#slots / stride))
            for index, slot in ipairs(slots) do
                local column = (index - 1) % columns
                local row = math.floor((index - 1) / columns)
                slot.left = 1 + column * ((slot.width or 180) + spacingX)
                slot.top = -20 + row * (spacingY - 50)
            end
        end
        if container.Layout then container:Layout() end
    end,
}
C_TradeSkillUI = { GetBaseProfessionInfo = function() return { profession = 2 } end }
C_Item = {
    GetItemNameByID = function(itemID) return loadedItemNames[itemID] end,
    RequestLoadItemDataByID = function(itemID) requestedItemNames[itemID] = true end,
}
GetItemInfo = function() return nil end
GameTooltip = { lines = {} }
function GameTooltip:SetOwner(owner) self.owner = owner end
function GameTooltip:SetText(text) self.title = text end
function GameTooltip:AddLine(text) self.lines[#self.lines + 1] = text end
function GameTooltip:Show() self.visible = true end
function GameTooltip:Hide() self.visible = false end

local recipePlan = {
    { quantity = 1, itemIDs = { 4234 } },
    { quantity = 2, itemIDs = { 2321, 2320 } },
}
namespace.GetRecipeMaterialPlan = function() return recipePlan end
namespace.GetCarriedItemCounts = function() return { [4234] = 1, [2321] = 4 } end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 2, [2321] = 0 } end
namespace.CombineItemCountsForPlan = function(_, bags, bank)
    return { [4234] = bags[4234] + bank[4234], [2321] = bags[2321] + bank[2321], [2320] = 0 }
end
namespace.CountCraftsFromPlan = function() return 2 end
namespace.CountCraftsWithVendorSupplies = function() return 3 end
namespace.GetVendorPurchaseNeeds = function() return { [2321] = 2, [2320] = 1 } end

local function reagentSlot(itemID, name, alternatives, width)
    local slot = { Name = fontString(), height = 50 }
    local imageButton = { points = { { "LEFT", slot, "LEFT", 0, 0 } } }
    function imageButton:GetNumPoints() return #self.points end
    function imageButton:GetPoint(index) return unpack(self.points[index]) end
    function imageButton:ClearAllPoints() self.points = {} end
    function imageButton:SetPoint(...) self.points[#self.points + 1] = { ... } end
    slot.Button = imageButton
    slot.Name.width, slot.Name.height = 108, 36
    slot.Name:SetPoint("LEFT", slot, "LEFT", 46, 0)
    slot.Name:SetText(name)
    slot.width = width or 180
    slot.left = 0
    slot.top = 0
    function slot:GetWidth() return self.width end
    function slot:GetHeight() return self.height end
    function slot:GetLeft() return self.left end
    function slot:GetRight() return self.left + self.width end
    function slot:GetTop() return self.top end
    function slot:GetBottom() return self.top - self.height end
    function slot:ClearAllPoints() end
    function slot:SetPoint(_, relativeTo, _, x, y)
        local left = relativeTo and (relativeTo.GetLeft and relativeTo:GetLeft() or relativeTo.left) or 0
        local top = relativeTo and (relativeTo.GetTop and relativeTo:GetTop() or relativeTo.top) or 0
        self.left, self.top = (left or 0) + (x or 0), (top or 0) + (y or 0)
    end
    function slot:GetReagentSlotSchematic()
        return { required = true, reagents = alternatives or { { itemID = itemID } } }
    end
    function slot:GetReagent() return { itemID = itemID } end
    function slot:SetHeight(height) self.height = height end
    function slot:SetWidth(width) self.width = width end
    function slot:GetNameColor() return nil end
    return slot
end

local leatherSlot = reagentSlot(4234, "20 / 4 Cuir léger")
local threadSlot = reagentSlot(2321, "0 / 2 Bobine de fil raffiné", { { itemID = 2321 }, { itemID = 2320 } }, 180)
threadSlot.top = -100
local form = frame()
form.left, form.width = 0, 600
form.transaction = {}
form.recipeSchematic = {}
form.currentRecipeInfo = { recipeID = 101 }
form.isRecraft = false
form.forCraftingOrders = false
form.reagentSlots = { [1] = { leatherSlot, threadSlot } }
form.Reagents = {
    left = 0, top = 0,
    Layout = function() end,
    GetLeft = function(self) return self.left end,
    GetTop = function(self) return self.top end,
    GetRight = function() return 400 end,
}
function form:GetRecipeInfo() return { recipeID = 101 } end
ProfessionsFrame = { CraftingPage = { SchematicForm = form } }

loadAddonFile("ComponentDetails.lua")
assert(namespace.RefreshComponentDetails(form), "component details refresh succeeds")

local leatherIndicators = leatherSlot.__BarbaCraftIndicators
assert(leatherIndicators.bag.Count.text == "1", "bag icon displays actual carried leather quantity")
assert(leatherIndicators.bank.Count.text == "2", "bank icon displays actual verified bank leather quantity")
assert(leatherSlot.Name.text == "20 / 4 Cuir léger", "resolving the tooltip name never changes Blizzard's native quantity/name label")
assert(leatherSlot.Name.width > 108, "a component without a right-side neighbor uses the free schematic width")
assert(leatherSlot.Name.points[1][1] == "TOPLEFT" and leatherSlot.Name.points[1][4] == 46,
    "component text and BarbaCraft indicators share the native horizontal inset")
assert(nativeLayoutCalls[1].spacingX == 5 and nativeLayoutCalls[1].spacingY == -5 and
    nativeLayoutCalls[1].stride == 4 and nativeLayoutCalls[1].direction == "vertical",
    "the base layout uses the Forever native reagent grid parameters")
assert(leatherIndicators["vendor:4234"] == nil, "non-vendor leather has no supplier icon")
leatherIndicators.bag.scripts.OnEnter(leatherIndicators.bag)
assert(GameTooltip.lines[1] == "Cuir léger : 1 dans vos sacs.", "bag tooltip uses a cleaned copy of the component's native localized name")
GameTooltip.lines = {}
leatherIndicators.bank.scripts.OnEnter(leatherIndicators.bank)
assert(GameTooltip.lines[1] == "Cuir léger : 2 en banque.", "bank tooltip uses a cleaned copy of the component's native localized name")
assert(leatherSlot.Name.text == "20 / 4 Cuir léger", "tooltip name cleanup leaves the native component label unchanged")

local threadIndicators = threadSlot.__BarbaCraftIndicators
assert(threadSlot.Name.text == "0 / 2 Bobine de fil raffiné", "resolving an alternative vendor tooltip name leaves the native component label unchanged")
assert(threadIndicators.bag.Count.text == "4", "bag icon displays owned thread units")
assert(threadIndicators.bank.Count.text == "0", "bank icon displays zero from a verified bank snapshot")
local vendor = threadIndicators["vendor:2321"]
assert(vendor and vendor.Count.text == "2", "supplier icon displays remaining thread units to buy")
assert(vendor.Icon.texture == "Interface\\Cursor\\Buy", "supplier indicator uses the native merchant buy cursor texture")
assert(threadSlot.__BarbaCraftIndicators.bag.point[4] == 46 and vendor.point[5] == -(7 + threadSlot.Name.height + 7),
    "indicator line is aligned under the measured component name with a consistent gap")
assert(vendor.Icon.width == 14 * 1.15 and vendor.Icon.height == 14 * 1.15, "all detail icons are enlarged by exactly 15 percent")
assert(vendor.Count.scale == 1.15, "source counters are enlarged by exactly 15 percent")
assert(vendor.width >= vendor.Icon.width and vendor.height >= vendor.Icon.height, "hover target covers enlarged icon and counter")
GameTooltip.lines = {}
vendor.scripts.OnEnter(vendor)
assert(GameTooltip.title == "Fournisseur", "supplier tooltip has an explanatory title")
assert(GameTooltip.lines[1] == "Bobine de fil raffiné : 2 à acheter.", "supplier tooltip describes exact component units with the native name")
assert(GameTooltip.lines[2]:find("Prix unitaire : 1 |TInterface\\MoneyFrame\\UI-SilverIcon", 1, true), "unit price uses the native silver icon")
assert(GameTooltip.lines[3]:find("Coût total : 2 |TInterface\\MoneyFrame\\UI-SilverIcon", 1, true), "total cost uses the native silver icon")
assert(GameTooltip.lines[4] == "Fournisseur de travail du cuir.", "supplier tooltip identifies the verified category")
assert(threadSlot.__BarbaCraftVendorInfo == nil, "no persistent price or summary line is added beneath the component")
assert(requestedItemNames[2320], "uncached alternative item name is requested asynchronously")
loadedItemNames[2320] = "Bobine de fil grossier"
local eventFrame
for _, candidate in ipairs(createdFrames) do
    if candidate.scripts.OnEvent then eventFrame = candidate end
end
assert(eventFrame, "item data load event handler was installed")
eventFrame.scripts.OnEvent(eventFrame, "ITEM_DATA_LOAD_RESULT", 2320, true)
local alternateVendor = threadIndicators["vendor:2320"]
assert(alternateVendor, "alternative supplier component receives its own icon")
assert(alternateVendor.point[2] == threadSlot and vendor.point[2] == threadSlot, "source icons remain anchored to their own component row")
assert(alternateVendor.point[5] == vendor.point[5], "all indicators use a single line when the actual column width permits")

local neighborSlot = reagentSlot(4234, "Composant voisin", { { itemID = 4234 } }, 180)
neighborSlot.left = 165
neighborSlot.top = threadSlot.top
local reagentColumns = form.reagentSlots[1]
reagentColumns[#reagentColumns + 1] = neighborSlot
assert(namespace.RefreshComponentDetails(form), "two-column reagent detail refresh succeeds")
assert(threadSlot.Name.width == 111, "a two-column component uses the width remaining before its right neighbor")
assert(threadSlot.Name.height > 14, "a long component name wraps and receives enough text height")
assert(alternateVendor.point[5] < vendor.point[5], "overflowing source indicators continue on a lower icon line")
assert(alternateVendor.Icon.point[2] == alternateVendor and alternateVendor.Count.points[1][2] == alternateVendor.Icon,
    "an indicator icon and its numeric value remain an indivisible horizontal pair")
assert(vendor.point[5] <= -(7 + threadSlot.Name.height + 7), "vendor indicators keep a readable gap below a multiline name")
assert(threadSlot.height > threadSlot.Name.height + 14 * 1.15 + 5, "wrapped icon rows expand their reagent slot to avoid overlap")
assert(alternateVendor.point[4] + alternateVendor.width < neighborSlot.left, "wrapped vendor hit area stays clear of the neighboring column")
assert(neighborSlot.top == threadSlot.top,
    "components in one native row stay top-aligned after their heights change")
assert(math.abs((leatherSlot.top - leatherSlot.height - threadSlot.top) - 5) < 0.01,
    "the following row starts after the previous row's tallest component and native spacing")
GameTooltip.lines = {}
alternateVendor.scripts.OnEnter(alternateVendor)
assert(GameTooltip.lines[1] == "Bobine de fil grossier : 1 à acheter.", "asynchronously resolved localized name is used in the vendor tooltip")

emulateNativeLayout = true
local columnSlots = {
    reagentSlot(4234, "20 / 4 Composant de cuir travaillé avec une finition renforcée pour les gants de cérémonie"),
    reagentSlot(4234, "0 / 2 Bobine de fil raffiné utilisée pour les travaux de cuir de qualité supérieure"),
    reagentSlot(4234, "0 / 3 Cuir moyen"),
    reagentSlot(4234, "0 / 1 Composant nécessitant plusieurs lignes pour vérifier la hauteur dynamique des rangées"),
    reagentSlot(4234, "0 / 2 Cuir léger"),
}
local columnForm = frame()
columnForm.left, columnForm.width = 0, 400
columnForm.transaction = {}
columnForm.recipeSchematic = {}
columnForm.currentRecipeInfo = { recipeID = 102 }
columnForm.isRecraft = false
columnForm.forCraftingOrders = false
columnForm.reagentSlots = { [1] = columnSlots }
columnForm.Reagents = {
    Layout = function() end, left = 0, top = 0,
    GetLeft = function(self) return self.left end,
    GetTop = function(self) return self.top end,
    GetRight = function() return 400 end,
}
function columnForm:GetRecipeInfo() return { recipeID = 102 } end
ProfessionsFrame.CraftingPage.SchematicForm = columnForm
assert(namespace.RefreshComponentDetails(columnForm), "single- and two-column native grid refresh succeeds")
assert(columnSlots[1].left < columnSlots[2].left and columnSlots[1].Name.width == 131,
    "the first native column stops its text before the neighboring component")
assert(columnSlots[1].Name.height > 14 and columnSlots[2].Name.height > 14,
    "long names wrap in both columns using their available widths")
assert(columnSlots[1].Name.height >= 42 or columnSlots[2].Name.height >= 42,
    "a particularly long component label is measured across at least three lines")
assert(math.abs((columnSlots[1].top - math.max(columnSlots[1].height, columnSlots[2].height) - columnSlots[3].top) - 5) < 0.01,
    "the next row begins after the tallest block in a two-column row")
assert(math.abs((columnSlots[3].top - math.max(columnSlots[3].height, columnSlots[4].height) - columnSlots[5].top) - 5) < 0.01,
    "successive rows use their own dynamic maximum heights")
assert(columnSlots[1].Name.text:find("Composant de cuir travaillé", 1, true),
    "resizing the native name region preserves its original text")
assert(columnSlots[5].Name.width > 108, "a component without a neighbor to its right uses the available width")
assert(columnSlots[1].Name.points[1][4] == columnSlots[1].__BarbaCraftIndicators.bag.point[4],
    "name and indicators remain horizontally aligned in the first of two columns")
assert(columnSlots[1].Button.points[1][1] == "TOPLEFT" and columnSlots[1].Button.points[1][4] == 0 and
    columnSlots[1].Button.points[1][5] == 0,
    "the native component image stays aligned to the block's upper-left corner")

local previousLongHeight = columnSlots[2].height
columnSlots[2].Name:SetText("0 / 1 Cuir léger")
columnForm.currentRecipeInfo.recipeID = 103
columnForm.reagentSlots = { [1] = { columnSlots[2] } }
assert(namespace.RefreshComponentDetails(columnForm), "refresh after a recipe change succeeds")
assert(columnSlots[2].Name.text == "0 / 1 Cuir léger" and columnSlots[2].Name.height == 14,
    "changing recipes restores the native label and recalculates its short text height")
assert(columnSlots[2].width > 180 and columnSlots[2].height < previousLongHeight,
    "changing recipes clears the old column width and tall-row dimensions")

-- The vendor-only sentinel has no finite maximum. Display purchases for
-- a single manufacture without passing infinity into the planner.
namespace.UNBOUNDED_CRAFTS = {}
namespace.CountCraftsWithVendorSupplies = function() return namespace.UNBOUNDED_CRAFTS end
namespace.GetVendorPurchaseNeeds = function(_, _, count)
    assert(count == 1, "vendor-only recipe is displayed per single craft")
    return { [2321] = 1 }
end
columnForm.reagentSlots = { [1] = { threadSlot } }
assert(namespace.RefreshComponentDetails(columnForm))
local singleVendor = threadSlot.__BarbaCraftIndicators["vendor:2321"]
assert(singleVendor.__BarbaCraftData.oneCraft == true and singleVendor.Count.text == "1")
GameTooltip.lines = {}
singleVendor.scripts.OnEnter(singleVendor)
assert(GameTooltip.lines[1]:find("pour une fabrication", 1, true))
print("TestComponentDetailsPresentation.lua: all assertions passed")
