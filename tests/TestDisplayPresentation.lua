local namespace = { UNBOUNDED_CRAFTS = {} }
local materialPlan = { { quantity = 1, itemIDs = { 4234 } } }

namespace.GetRecipeMaterialPlan = function() return materialPlan end
namespace.GetCarriedItemCounts = function() return { [4234] = 3 } end
namespace.CountCraftsFromPlan = function() return 3 end
namespace.GetNativeCraftableCount = function() return 3 end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 0 } end
namespace.GetBankSnapshotStatus = function() return { state = "verified" } end
namespace.CombineItemCountsForPlan = function() return { [4234] = 3 } end
namespace.CountCraftsWithVendorSupplies = function() return 3 end
namespace.GetBagRecipePlan = function() return materialPlan end
namespace.CountCraftsFromItems = function(_, items) return items[4234] or 0 end

assert(loadfile("RecipeRows.lua"))("BarbaCraft", namespace)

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

    local row = { Count = count, Label = label }
    function row:GetElementData()
        return { data = { recipeInfo = { recipeID = 123 } } }
    end
    function row:GetWidth() return 300 end
    function row:CreateTexture() error("recipe rows must not create BarbaCraft source icons") end
    function row:SetCraftableCount()
        self.Count:SetText(" [?] ")
        self.Count:Show()
    end
    return row
end

local row = makeRow()
namespace.RefreshRecipeRow(row, { [4234] = 3 })
assert(row.Count.visible, "recipe potential count is shown")
assert(row.Count.text == " [3] ", "list displays only the total potential craft count")
assert(row.__BarbaCraftSourceSlots == nil, "list no longer creates BarbaCraft bag/bank/vendor icons")

namespace.GetBankSnapshotStatus = function() return { state = "remembered", verifiedAt = 1700000000 } end
namespace.GetCarriedItemCounts = function() return { [4234] = 1 } end
namespace.GetVerifiedBankItemCounts = function() return { [4234] = 2 } end
namespace.CombineItemCountsForPlan = function() return { [4234] = 3 } end
namespace.GetNativeCraftableCount = function() return 1 end
namespace.CountCraftsFromItems = function(_, items) return items[4234] or 0 end
namespace.CountCraftsWithVendorSupplies = function(_, items) return items[4234] or 0 end
local rememberedRow = makeRow()
namespace.RefreshRecipeRow(rememberedRow, { [4234] = 1 })
assert(rememberedRow.Count.visible and rememberedRow.Count.text == " [~3] ",
    "a single potential count is marked estimated only when a remembered bank increases it")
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

namespace.CountCraftsFromPlan = function() return 3 end
namespace.GetNativeCraftableCount = function() return 3 end
namespace.CombineItemCountsForPlan = function() return { [4234] = 3 } end
namespace.CountCraftsWithVendorSupplies = function() return 3 end
namespace.RefreshRecipeRow(zeroRow, { [4234] = 3 })
assert(zeroRow.Count.visible and zeroRow.Count.text == " [3] ", "positive count returns after a zero state")

namespace.GetRecipeMaterialPlan = function() return nil end
namespace.RefreshRecipeRow(zeroRow, { [4234] = 3 })
assert(zeroRow.Count.visible and zeroRow.Count.text == " [?] ", "unknown state restores the native unknown count")

namespace.GetRecipeMaterialPlan = function() return materialPlan end
namespace.GetBagRecipePlan = function() return nil end -- e.g. alternative or variable reagent slots
local unsupportedRow = makeRow()
namespace.RefreshRecipeRow(unsupportedRow, { [4234] = 3 })
assert(unsupportedRow.Count.visible and unsupportedRow.Count.text == " [?] ",
    "an alternative/variable schematic is not compared with a custom count; Blizzard's count remains authoritative")
namespace.GetBagRecipePlan = nil

namespace.CountCraftsFromPlan = function() return 0 end
namespace.GetNativeCraftableCount = function() return 0 end
namespace.CountCraftsWithVendorSupplies = function() return namespace.UNBOUNDED_CRAFTS end
local unboundedRow = makeRow()
namespace.GetRecipeMaterialPlan = function() return materialPlan end
namespace.RefreshRecipeRow(unboundedRow, { [4234] = 0 })
assert(unboundedRow.Count.visible and unboundedRow.Count.text == " [∞] ", "unbounded vendor-only potential remains explicit")

print("TestDisplayPresentation.lua: all assertions passed")
