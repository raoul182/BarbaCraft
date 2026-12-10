local namespace = {}
local createdFrames, requestedItemNames, loadedItemNames = {}, {}, {}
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
        function texture:SetTexture() end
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
    slot.Name:SetText(name)
    slot.width = width or 260
    slot.left = 0
    slot.top = 0
    function slot:GetWidth() return self.width end
    function slot:GetLeft() return self.left end
    function slot:GetRight() return self.left + self.width end
    function slot:GetTop() return self.top end
    function slot:GetBottom() return self.top - self.height end
    function slot:GetReagentSlotSchematic()
        return { required = true, reagents = alternatives or { { itemID = itemID } } }
    end
    function slot:GetReagent() return { itemID = itemID } end
    function slot:SetHeight(height) self.height = height end
    function slot:GetNameColor() return nil end
    return slot
end

local leatherSlot = reagentSlot(4234, "20 / 4 Cuir léger")
local threadSlot = reagentSlot(2321, "0 / 2 Bobine de fil raffiné", { { itemID = 2321 }, { itemID = 2320 } }, 180)
threadSlot.top = -100
local form = frame()
form.transaction = {}
form.recipeSchematic = {}
form.currentRecipeInfo = { recipeID = 101 }
form.reagentSlots = { [1] = { leatherSlot, threadSlot } }
form.Reagents = { Layout = function() end, GetRight = function() return 400 end }
function form:GetRecipeInfo() return { recipeID = 101 } end
ProfessionsFrame = { CraftingPage = { SchematicForm = form } }

loadAddonFile("ComponentDetails.lua")
assert(namespace.RefreshComponentDetails(form), "component details refresh succeeds")

local leatherIndicators = leatherSlot.__BarbaCraftIndicators
assert(leatherIndicators.bag.Count.text == "1", "bag icon displays actual carried leather quantity")
assert(leatherIndicators.bank.Count.text == "2", "bank icon displays actual verified bank leather quantity")
assert(leatherSlot.Name.text == "20 / 4 Cuir léger", "resolving the tooltip name never changes Blizzard's native quantity/name label")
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
neighborSlot.left = 150
neighborSlot.top = threadSlot.top
local reagentColumns = form.reagentSlots[1]
reagentColumns[#reagentColumns + 1] = neighborSlot
assert(namespace.RefreshComponentDetails(form), "two-column reagent detail refresh succeeds")
assert(alternateVendor.point[5] == vendor.point[5], "the wrapped vendor group stays aligned with its icon line")
assert(vendor.point[5] < -51, "indicators wrap when the neighboring column makes the actual space insufficient")
assert(threadSlot.height > 51 + 14 * 1.15 + 5, "wrapped icon row expands its reagent slot to avoid vertical overlap")
assert(alternateVendor.point[4] + alternateVendor.width < neighborSlot.left, "wrapped vendor hit area stays clear of the neighboring column")
GameTooltip.lines = {}
alternateVendor.scripts.OnEnter(alternateVendor)
assert(GameTooltip.lines[1] == "Bobine de fil grossier : 1 à acheter.", "asynchronously resolved localized name is used in the vendor tooltip")

print("TestComponentDetailsPresentation.lua: all assertions passed")
