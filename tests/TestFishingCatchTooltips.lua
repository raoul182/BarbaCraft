local namespace = {}
local postCall, registeredType
Enum = { TooltipDataType = { Object = 4, Item = 0 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, callback)
    registeredType, postCall = kind, callback
end }
local mapID, fishing = 84, true
C_Map = { GetBestMapForUnit = function(unit) assert(unit == "player"); return mapID end }
namespace.GetPracticedComponentUtilityProfessions = function() return fishing and { [356] = true } or {} end
local loadedNames, requested = {}, {}
C_Item = {
    GetItemNameByID = function(itemID) return loadedNames[itemID] end,
    RequestLoadItemDataByID = function(itemID) requested[itemID] = true end,
}
GetProfessions = function() return nil, nil, 1 end
GetProfessionInfo = function() return "Cuisine", nil, 100, 150, 0, 0, 185 end
C_Spell = { GetSpellName = function(id) return id == 10 and "Recette apprise" or "Recette non apprise" end }
namespace.GetComponentUtilityInfo = function()
    return { recipes = {
        { recipe = { recipeID = 10, professionID = 185, learned = true, relativeDifficulty = "orange" } },
        { recipe = { recipeID = 11, professionID = 185, learned = false, relativeDifficulty = "green" } },
        { recipe = { recipeID = 12, professionID = 171, learned = true } },
    } }
end
namespace.EvaluateComponentRecipeProgression = function(recipe, skill)
    assert(skill == 100)
    return { difficulty = recipe.relativeDifficulty }
end

assert(loadfile("FishingCatchTooltips.lua"))("BarbaCraft", namespace)
assert(registeredType == Enum.TooltipDataType.Object and type(postCall) == "function")
assert(namespace.GetVerifiedFishingCatchObservation(35591, 84) == nil)
assert(namespace.GetVerifiedFishingCatchObservation(99999, 84) == nil, "production has no unverified pool association")
local verified = namespace.GetVerifiedFishingCatchObservation(572928)
assert(verified and #verified.catches == 1 and verified.catches[1].itemID == 251524 and
    verified.catches[1].rate == nil, "the confirmed Whimsyfin catch has no invented percentage")

-- Synthetic records confined to the test; no loot values are distributed.
local pool = { kind = "school", verified = true, mapID = 84, catches = {
    { itemID = 102, verified = true, rate = 20, rateVerified = true },
    { itemID = 101, verified = true, rate = 75, rateVerified = true },
    { itemID = 103, verified = true, rate = 5, rateVerified = false },
    { itemID = 104, verified = false },
    { itemID = 101, verified = true, rate = 75, rateVerified = true },
} }
local fixture = { [99999] = pool, [35591] = pool,
    [99998] = { kind = "open_water", verified = true, catches = pool.catches },
    [99997] = { kind = "school", verified = false, catches = pool.catches } }
local lookup = namespace.GetVerifiedFishingCatchObservation
assert(lookup(35591, 84, fixture) == nil and lookup(99998, 84, fixture) == nil and lookup(99997, 84, fixture) == nil)
assert(lookup(99999, 85, fixture) == nil and lookup(99999, 84, fixture) == pool)
namespace.GetVerifiedFishingCatchObservation = function(id, map) return lookup(id, map, fixture) end

local function makeTooltip(id)
    local tooltip = { data = { type = Enum.TooltipDataType.Object, id = id }, lines = {
        { "Banc natif" }, { "Pêche" },
    } }
    function tooltip:NumLines() return #self.lines end
    function tooltip:AddLine(...) self.lines[#self.lines + 1] = { ... } end
    function tooltip:AddDoubleLine(...) self.lines[#self.lines + 1] = { ... } end
    return tooltip
end
local bobber = makeTooltip(35591)
postCall(bobber, bobber.data)
assert(#bobber.lines == 2 and next(requested) == nil)
local tooltip = makeTooltip(99999)
fishing = false
postCall(tooltip, tooltip.data)
assert(#tooltip.lines == 2 and next(requested) == nil)
fishing = true
postCall(tooltip, tooltip.data)
assert(#tooltip.lines == 2 and requested[102], "missing localization defers rendering")
loadedNames[101], loadedNames[102], loadedNames[103] = "Poisson A", "Poisson B", "Poisson C"
postCall(tooltip, tooltip.data)
assert(#tooltip.lines == 9)
assert(tooltip.lines[1][1] == "Banc natif" and tooltip.lines[2][1] == "Pêche")
assert(tooltip.lines[4][1] == "Poisson A" and tooltip.lines[4][2] == "75 %")
assert(tooltip.lines[5][1] == "Poisson B" and tooltip.lines[5][2] == "20 %")
assert(tooltip.lines[6][1] == "Poisson C" and tooltip.lines[6][2] == 1, "unverified rates are omitted and names remain white")
assert(tooltip.lines[8][1] == "Recette : Recette apprise" and tooltip.lines[8][2] == 1 and tooltip.lines[8][3] == 0.5)
assert(tooltip.lines[9][1]:find("̶", 1, true) and tooltip.lines[9][2] == 0.25)
postCall(tooltip, tooltip.data)
assert(#tooltip.lines == 9, "repeated post-call is idempotent")
tooltip.lines = { { "Banc natif" }, { "Pêche" } }
postCall(tooltip, tooltip.data)
assert(#tooltip.lines == 9, "native reconstruction of the same pool restores lines")
mapID = 85
local other = makeTooltip(99999)
postCall(other, other.data)
assert(#other.lines == 2)
print("TestFishingCatchTooltips.lua: all assertions passed")
