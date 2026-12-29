local namespace = { UNBOUNDED_CRAFTS = {} }
assert(loadfile("RecipeSources.lua"))("BarbaCraft", namespace)
local materialPlan = { { quantity = 1, itemIDs = { 4234 } } }

namespace.GetRecipeMaterialPlan = function() return materialPlan end
namespace.GetCarriedItemCounts = function() return { [4234] = 3 } end
namespace.CountCraftsFromPlan = function(_, items) return items[4234] or 0 end
namespace.GetNativeCraftableCount = function() return 3 end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 0 } end
namespace.GetBankSnapshotStatus = function() return { state = "verified" } end
namespace.CombineItemCountsForPlan = function() return { [4234] = 3 } end
namespace.CountCraftsWithVendorSupplies = function() return 3 end
namespace.GetBagRecipePlan = function() return materialPlan end
namespace.CountCraftsFromItems = function(_, items) return items[4234] or 0 end

assert(loadfile("RecipeRows.lua"))("BarbaCraft", namespace)

GameTooltip = { shown = false }
function GameTooltip:SetOwner(owner) self.owner = owner end
function GameTooltip:SetItemByID(itemID) self.itemID = itemID; self.title = "item:" .. itemID end
function GameTooltip:SetText(text) self.title = text; self.lines = {} end
function GameTooltip:AddLine(text) self.lines = self.lines or {}; self.lines[#self.lines + 1] = text end
function GameTooltip:Show() self.shown = true end
function GameTooltip:Hide() self.shown = false end
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:IsShown() return self.shown end

local function makeRow()
    local count = { visible = false, text = "" }
    function count:SetText(value) self.text = value end
    function count:SetFormattedText(format, value) self.text = format:format(value) end
    function count:Show() self.visible = true end
    function count:Hide() self.visible = false end
    function count:IsShown() return self.visible end
    function count:GetStringWidth() return #self.text end

    local label = { width = 0 }
    function label:GetStringWidth() return 100 end
    function label:SetWidth(value) self.width = value end

    local row = { Count = count, Label = label, recipeInfo = { recipeID = 123, outputItemID = 4234 } }
    function row:GetElementData()
        return { data = { recipeInfo = self.recipeInfo } }
    end
    row.hooks = {}
    function row:HookScript(name, callback) self.hooks[name] = callback end
    function row:GetWidth() return 300 end
    function row:CreateTexture()
        local texture = { shown = false }
        function texture:SetColorTexture(...) self.color = { ... } end
        function texture:SetHeight(value) self.height = value end
        function texture:ClearAllPoints() self.points = {} end
        function texture:SetPoint(...) self.points = { ... } end
        function texture:SetWidth(value) self.width = value end
        function texture:Show() self.shown = true end
        function texture:Hide() self.shown = false end
        return texture
    end
    function row:SetCraftableCount()
        self.Count:SetText(" [?] ")
        self.Count:Show()
    end
    return row
end

local row = makeRow()
assert(namespace.HookRecipeRowTooltip == nil and row.hooks.OnEnter == nil and row.hooks.OnLeave == nil,
    "BarbaCraft does not attach hover tooltips to native recipe names")
row.recipeInfo = { recipeID = 123, recipeName = "Technique localisée", learned = true }
assert(not GameTooltip.shown, "recipe-name hover does not replace the tooltip supplied by the native profession UI")
namespace.RefreshRecipeRow(row, { [4234] = 3 })
assert(row.Count.visible, "recipe potential count is shown")
assert(row.Count.text == " [3]", "equal immediate and potential totals use brackets only")
assert(row.__BarbaCraftSourceSlots == nil, "list no longer creates BarbaCraft bag/bank/vendor icons")
row.learned = false
namespace.RefreshRecipeRow(row, nil, false)
assert(row.__BarbaCraftStrikeLine and row.__BarbaCraftStrikeLine.shown,
    "known-unlearned recipe rows receive a horizontal strike line")
assert(not row.Count.visible, "unlearned recipes never display a fabrication count")
row.learned = true
namespace.RefreshRecipeRow(row, nil, false)
assert(not row.__BarbaCraftStrikeLine.shown, "row recycling hides the line for a learned recipe")

namespace.GetBankSnapshotStatus = function() return { state = "remembered", verifiedAt = 1700000000 } end
namespace.GetCarriedItemCounts = function() return { [4234] = 1 } end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 2 } end
namespace.CombineItemCountsForPlan = function() return { [4234] = 3 } end
namespace.GetNativeCraftableCount = function() return 1 end
namespace.CountCraftsFromItems = function(_, items) return items[4234] or 0 end
namespace.CountCraftsWithVendorSupplies = function(_, items) return items[4234] or 0 end
local rememberedRow = makeRow()
namespace.RefreshRecipeRow(rememberedRow, { [4234] = 1 })
assert(rememberedRow.Count.visible and rememberedRow.Count.text == " [1] (3)",
    "immediate and potential totals are displayed separately")
namespace.GetBankSnapshotStatus = function() return { state = "verified" } end
namespace.GetCarriedItemCounts = function() return { [4234] = 3 } end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 0 } end
namespace.CountCraftsFromItems = function(_, items) return items[4234] or 0 end
namespace.CountCraftsWithVendorSupplies = function(_, items) return items[4234] or 0 end

namespace.CountCraftsFromPlan = function() return 0 end
namespace.GetNativeCraftableCount = function() return 0 end
namespace.CombineItemCountsForPlan = function() return { [4234] = 0 } end
namespace.CountCraftsWithVendorSupplies = function() return 0 end
local zeroRow = makeRow()
namespace.RefreshRecipeRow(zeroRow, { [4234] = 0 })
assert(not zeroRow.Count.visible, "zero potential count is hidden")

namespace.CountCraftsFromPlan = function(_, items) return items[4234] or 0 end
namespace.GetNativeCraftableCount = function() return 3 end
namespace.CombineItemCountsForPlan = function() return { [4234] = 3 } end
namespace.CountCraftsWithVendorSupplies = function() return 3 end
namespace.RefreshRecipeRow(zeroRow, { [4234] = 3 })
assert(zeroRow.Count.visible and zeroRow.Count.text == " [3]", "positive count returns after a zero state")

namespace.GetRecipeMaterialPlan = function() return nil end
namespace.RefreshRecipeRow(zeroRow, { [4234] = 3 })
assert(zeroRow.Count.visible and zeroRow.Count.text == " [?] ", "unknown state restores the native unknown count")

namespace.GetRecipeMaterialPlan = function() return materialPlan end
namespace.GetBagRecipePlan = function() return nil end -- e.g. alternative or variable reagent slots
local unsupportedRow = makeRow()
namespace.RefreshRecipeRow(unsupportedRow, { [4234] = 3 })
assert(unsupportedRow.Count.visible and unsupportedRow.Count.text == " [3]",
    "a supported alternative plan uses the material planner")
namespace.GetBagRecipePlan = nil

namespace.CountCraftsFromPlan = function() return 0 end
namespace.GetNativeCraftableCount = function() return 0 end
namespace.CountCraftsWithVendorSupplies = function() return namespace.UNBOUNDED_CRAFTS end
local unboundedRow = makeRow()
namespace.GetRecipeMaterialPlan = function() return materialPlan end
namespace.RefreshRecipeRow(unboundedRow, { [4234] = 0 })
assert(unboundedRow.Count.visible and unboundedRow.Count.text == " (∞)", "unbounded vendor-only potential remains explicit")

-- Run the real planners for the camp recipes, not just stubbed counts.
for _, file in ipairs({ "Recipes.lua", "RecipeSources.lua", "VendorSupplies.lua" }) do
    assert(loadfile(file))("BarbaCraft", namespace)
end
Enum = { CraftingReagentType = { Basic = 0 }, TradeskillSlotDataType = { Reagent = 0 } }
local function slot(id, quantity)
    return { required = true, reagentType = 0, dataSlotType = 0, quantityRequired = quantity, reagents = { { itemID = id } } }
end
local campSchematics = {
    [1229737] = { reagentSlotSchematics = { slot(4470, 1) } },
    [1263031] = { reagentSlotSchematics = { slot(2319, 5), slot(2321, 3), slot(4470, 2) } },
}
C_TradeSkillUI = {
    GetRecipeSchematic = function(id) return campSchematics[id] end,
    GetCraftableCount = function() return 0 end,
}
namespace.GetCarriedItemCounts = function() return { [2319] = 6 } end
namespace.GetVerifiedBankItemCounts = function() return { [2319] = 3 } end
local function campRow(id)
    local result = makeRow()
    function result:GetElementData() return { data = { recipeInfo = { recipeID = id } } } end
    return result
end
local fire, rack = campRow(1229737), campRow(1263031)
namespace.RefreshRecipeRow(fire)
assert(fire.Count.text == " (∞)")
namespace.RefreshRecipeRow(rack)
assert(rack.Count.text == " (1)", "camp vendor supplies and verified stock yield exactly one rack")
namespace.GetCarriedItemCounts = function() return { [2319] = 4 } end
namespace.GetBankSnapshotStatus = function() return { state = "remembered" } end
namespace.RefreshRecipeRow(rack)
assert(rack.Count.text == " (1)", "a remembered bank uses parentheses for a potential craft count")

local simplePlan = { { quantity = 2, itemIDs = { 2319 } } }
local function counts(plan, bags, bank)
    local immediate, potential = namespace.GetFabricationCounts(plan, bags, bank)
    return namespace.FormatFabricationCounts(immediate, potential)
end
assert(counts(simplePlan, { [2319] = 4 }, { [2319] = 12 }) == " [2] (8)")
assert(counts(simplePlan, {}, { [2319] = 16 }) == " (8)")
assert(counts(simplePlan, { [2319] = 4 }, nil) == " [2]")
assert(counts(simplePlan, {}, {}) == "")
local mixedPlan = { { quantity = 2, itemIDs = { 2319 } }, { quantity = 1, itemIDs = { 2321 } } }
assert(counts(mixedPlan, { [2319] = 4, [2321] = 2 }, { [2319] = 12 }) == " [2] (8)")
assert(counts(mixedPlan, { [2319] = 4 }, nil) == " (2)")
local sharedPlan = { { quantity = 1, itemIDs = { 2319, 4234 } }, { quantity = 1, itemIDs = { 2319 } } }
assert(counts(sharedPlan, { [2319] = 2 }, { [4234] = 2 }) == " [1] (2)", "alternatives share stock without double counting")
print("TestDisplayPresentation.lua: all assertions passed")
