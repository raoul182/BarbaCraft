GetBuildInfo = function() return "1.60.1", "71427" end
CreateFrame = function() return { events = {}, RegisterEvent = function(self, event) self.events[event] = true end } end
BarbaCraftDB = {}
C_TradeSkillUI = { GetAllProfessionTradeSkillLines = function() return { 171, 164, 185 } end }
local namespace = {}
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

local status = namespace.GetComponentUtilityCatalogStatus()
assert(status.sourceBuild == "1.60.1.71346" and status.sourceVersion == "LibProfessionDB 1.10.2")
assert(status.professionCount == 12 and status.recipeCount == 2242)
assert(status.reagentLinks == 7358 and status.distinctReagents == 537)
assert(status.requiredSkillKnown == 2189 and status.difficultyComplete == 2242)
assert(status.orangeKnown == 2242 and status.yellowKnown == 2242 and status.greenKnown == 2242 and status.grayKnown == 2242)
assert(status.complete == false, "an older static data build cannot prove current build completeness")

local info = namespace.GetComponentUtilityInfo(765)
assert(info and #info.recipes > 0, "global recipe records are indexed by reagent")
local foundAlchemy = false
for _, profession in ipairs(info.professions) do if profession.id == 171 then foundAlchemy = true end end
assert(foundAlchemy, "a character who has not scanned Alchemy still sees the global use")
assert(info.canRecommendAuction == false, "partial coverage keeps the auction indicator disabled")

local hasUnknownSkill, hasUnknownOutput = false, false
local usesByReagent = {}
for _, profession in pairs(namespace.RecipeCatalog.professions) do
    for _, recipe in pairs(profession.recipes) do
        if recipe.skillRequired == nil then hasUnknownSkill = true end
        if recipe.outputItemID == nil and recipe.outputStatus == "unknown" then hasUnknownOutput = true end
        for _, reagent in ipairs(recipe.reagents) do
            local uses = usesByReagent[reagent.itemID] or {}
            uses[#uses + 1] = { professionID = recipe.professionID, recipeID = recipe.recipeID }
            usesByReagent[reagent.itemID] = uses
        end
    end
end
assert(hasUnknownSkill and hasUnknownOutput, "unknown skill and output fields remain explicit unknowns")
local manyUses, multipleProfessions = 0, false
for reagentID, uses in pairs(usesByReagent) do
    if #uses > manyUses then manyUses = #uses end
    local professions = {}
    for _, use in ipairs(uses) do professions[use.professionID] = true end
    local professionCount = 0
    for _ in pairs(professions) do professionCount = professionCount + 1 end
    if professionCount > 1 then multipleProfessions = true end
end
assert(manyUses >= 20, "high-use components keep all catalog recipe rows")
assert(multipleProfessions, "components shared across professions remain visible for every profession")
print("TestRecipeCatalog.lua: all assertions passed")
