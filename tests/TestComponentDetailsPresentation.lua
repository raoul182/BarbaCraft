local namespace = {}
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
    function value:SetPoint() end
    function value:SetText(text) self.text = text end
    function value:GetStringWidth() return #self.text end
    function value:SetFontObject() end
    function value:SetWordWrap() end
    return value
end

local function frame()
    local value = { scripts = {}, visible = false }
    function value:SetHeight(height) self.height = height end
    function value:SetWidth(width) self.width = width end
    function value:SetSize(width, height) self.width, self.height = width, height end
    function value:EnableMouse() end
    function value:CreateTexture()
        local texture = {}
        function texture:SetSize() end
        function texture:SetPoint() end
        function texture:SetAtlas() end
        function texture:SetTexture() end
        return texture
    end
    function value:CreateFontString() return fontString() end
    function value:SetScript(name, callback) self.scripts[name] = callback end
    function value:ClearAllPoints() end
    function value:SetPoint() end
    function value:Show() self.visible = true end
    function value:Hide() self.visible = false end
    function value:RegisterEvent() end
    return value
end

CreateFrame = function() return frame() end
Enum = { CraftingReagentType = { Basic = 1 } }
C_TradeSkillUI = { GetBaseProfessionInfo = function() return { profession = 2 } end }
GetItemInfo = function(itemID)
    if itemID == 4234 then return "Cuir léger" end
    if itemID == 2321 then return "Bobine de fil raffiné" end
end
GameTooltip = { lines = {} }
function GameTooltip:SetOwner(owner) self.owner = owner end
function GameTooltip:SetText(text) self.title = text end
function GameTooltip:AddLine(text) self.lines[#self.lines + 1] = text end
function GameTooltip:Show() self.visible = true end
function GameTooltip:Hide() self.visible = false end

local recipePlan = {
    { quantity = 1, itemIDs = { 4234 } },
    { quantity = 2, itemIDs = { 2321 } },
}
namespace.GetRecipeMaterialPlan = function() return recipePlan end
namespace.GetCarriedItemCounts = function() return { [4234] = 1, [2321] = 4 } end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 2, [2321] = 0 } end
namespace.CombineItemCountsForPlan = function(_, bags, bank)
    return { [4234] = bags[4234] + bank[4234], [2321] = bags[2321] + bank[2321] }
end
namespace.CountCraftsFromPlan = function() return 2 end
namespace.CountCraftsWithVendorSupplies = function() return 3 end
namespace.GetVendorPurchaseNeeds = function() return { [2321] = 2 } end

local function reagentSlot(itemID)
    local slot = { Name = fontString(), height = 50 }
    function slot:GetReagentSlotSchematic()
        return { required = true, reagents = { { itemID = itemID } } }
    end
    function slot:GetReagent() return { itemID = itemID } end
    function slot:SetHeight(height) self.height = height end
    function slot:GetNameColor() return nil end
    return slot
end

local leatherSlot = reagentSlot(4234)
local threadSlot = reagentSlot(2321)
local form = frame()
form.transaction = {}
form.recipeSchematic = {}
form.currentRecipeInfo = { recipeID = 101 }
form.reagentSlots = { [1] = { leatherSlot, threadSlot } }
form.Reagents = { Layout = function() end }
function form:GetRecipeInfo() return { recipeID = 101 } end
ProfessionsFrame = { CraftingPage = { SchematicForm = form } }

loadAddonFile("ComponentDetails.lua")
assert(namespace.RefreshComponentDetails(form), "component details refresh succeeds")

local leatherIndicators = leatherSlot.__BarbaCraftIndicators
assert(leatherIndicators.bag.Count.text == "1", "bag icon displays actual carried leather quantity")
assert(leatherIndicators.bank.Count.text == "2", "bank icon displays actual verified bank leather quantity")
assert(leatherIndicators["vendor:4234"] == nil, "non-vendor leather has no supplier icon")

local threadIndicators = threadSlot.__BarbaCraftIndicators
assert(threadIndicators.bag.Count.text == "4", "bag icon displays owned thread units")
assert(threadIndicators.bank.Count.text == "0", "bank icon displays zero from a verified bank snapshot")
local vendor = threadIndicators["vendor:2321"]
assert(vendor and vendor.Count.text == "2", "supplier icon displays remaining thread units to buy")
vendor.scripts.OnEnter(vendor)
assert(GameTooltip.title == "Fournisseur", "supplier tooltip has an explanatory title")
assert(GameTooltip.lines[1]:find("2 × Bobine de fil raffiné à acheter", 1, true), "supplier tooltip describes exact component units")
assert(GameTooltip.lines[2]:find("Prix unitaire : 1 |TInterface\\MoneyFrame\\UI-SilverIcon", 1, true), "unit price uses the native silver icon")
assert(GameTooltip.lines[3]:find("Coût total : 2 |TInterface\\MoneyFrame\\UI-SilverIcon", 1, true), "total cost uses the native silver icon")
assert(GameTooltip.lines[4] == "Fournisseur de travail du cuir.", "supplier tooltip identifies the verified category")
assert(threadSlot.__BarbaCraftVendorInfo == nil, "no persistent price or summary line is added beneath the component")

print("TestComponentDetailsPresentation.lua: all assertions passed")
