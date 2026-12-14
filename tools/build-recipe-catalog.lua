-- Build BarbaCraft's compact, numeric recipe catalog from LibProfessionDB's
-- MIT-licensed Forever core files. Usage: luajit tools/build-recipe-catalog.lua
-- <ProfessionDB/Data/Forever/_core> <output.lua>
local sourceDir, outputPath = arg[1], arg[2]
assert(sourceDir and outputPath, "source and output paths are required")

local rowsByProfession, borrowed, hidden = {}, {}, {}
local activeLibrary = {
    IsGameVersion = function() return true end,
    LoadCore = function(self, professionID, recipes)
        rowsByProfession[professionID] = recipes
    end,
    LoadBorrowed = function(self, field, source, recipeIDs)
        borrowed[field] = borrowed[field] or {}
        for _, recipeID in ipairs(recipeIDs) do borrowed[field][recipeID] = source end
    end,
    LoadHiddenRecipes = function(self, recipes)
        for recipeID in pairs(recipes) do hidden[recipeID] = true end
    end,
    LoadEnchantsCore = function() end,
}
LibStub = function() return activeLibrary end

local professions = {
    { id = 171, name = "Alchemy", file = "Alchemy.lua" },
    { id = 164, name = "Blacksmithing", file = "Blacksmithing.lua" },
    { id = 185, name = "Cooking", file = "Cooking.lua" },
    { id = 333, name = "Enchanting", file = "Enchanting.lua" },
    { id = 202, name = "Engineering", file = "Engineering.lua" },
    { id = 129, name = "First Aid", file = "Firstaid.lua" },
    { id = 356, name = "Fishing", file = "Fishing.lua" },
    { id = 182, name = "Herbalism", file = "Herbalism.lua" },
    { id = 165, name = "Leatherworking", file = "Leatherworking.lua" },
    { id = 186, name = "Mining", file = "Mining.lua" },
    { id = 393, name = "Skinning", file = "Skinning.lua" },
    { id = 197, name = "Tailoring", file = "Tailoring.lua" },
}

for _, profession in ipairs(professions) do
    local path = sourceDir .. "/" .. profession.file
    local chunk, err = loadfile(path)
    assert(chunk, err)
    chunk()
    assert(type(rowsByProfession[profession.id]) == "table", "missing profession data: " .. profession.name)
end
local hiddenChunk, hiddenError = loadfile(sourceDir .. "/HiddenRecipes.lua")
assert(hiddenChunk, hiddenError)
hiddenChunk()

local function number(value)
    if type(value) == "number" and value > 0 and value == math.floor(value) then
        return tostring(value)
    end
    return "nil"
end

local out = assert(io.open(outputPath, "w"))
out:write("-- Generated numeric Forever recipe relationships. Names are localized at runtime.\n")
out:write("-- Source: LibProfessionDB 1.10.2, MIT, Forever client DBC build 1.60.1.71346.\n")
out:write("local _, NS = ...\nNS.RecipeCatalog = { schema = 1, sourceBuild = '1.60.1.71346', sourceVersion = 'LibProfessionDB 1.10.2', professions = {\n")
local total, links, reagentItems = 0, 0, {}
local requiredSkillKnown, difficultyComplete, thresholdsKnown = 0, 0, { 0, 0, 0, 0 }
local catalogProfessionCount = 0
for _, profession in ipairs(professions) do
    local records = rowsByProfession[profession.id]
    local ids = {}
    for recipeID in pairs(records) do ids[#ids + 1] = recipeID end
    table.sort(ids)
    out:write(("[%d] = { name = %q, recipes = {\n"):format(profession.id, profession.name))
    local includedProfession = false
    for _, recipeID in ipairs(ids) do
        local recipe = records[recipeID]
        local outputID = recipe.craftedItemId
        if not hidden[recipeID] then
            local reagents = recipe.reagents or {}
            local reagentIDs = {}
            for itemID in pairs(reagents) do reagentIDs[#reagentIDs + 1] = itemID end
            table.sort(reagentIDs)
            total = total + 1
            includedProfession = true
            for _, itemID in ipairs(reagentIDs) do reagentItems[itemID] = true; links = links + 1 end
            local difficulty = recipe.difficulty or {}
            if recipe.requiredSkill then requiredSkillKnown = requiredSkillKnown + 1 end
            local allTiers = true
            for tier = 1, 4 do
                if number(difficulty[tier]) ~= "nil" then thresholdsKnown[tier] = thresholdsKnown[tier] + 1 else allTiers = false end
            end
            if allTiers then difficultyComplete = difficultyComplete + 1 end
            out:write(("[%d] = { recipeID = %d, outputItemID = %s, outputStatus = %q, professionID = %d, professionName = %q, skillRequired = %s, skillRequiredSource = %q, orangeAt = %s, yellowAt = %s, greenAt = %s, grayAt = %s, restrictionsStatus = 'unknown', reagents = {"):format(
                recipeID, recipeID, number(outputID), outputID and "verified" or "unknown", profession.id, profession.name,
                number(recipe.requiredSkill), borrowed.requiredSkill and borrowed.requiredSkill[recipeID] and "Classic fallback" or "Forever DBC",
                number(difficulty[1]), number(difficulty[2]), number(difficulty[3]), number(difficulty[4])))
            for _, itemID in ipairs(reagentIDs) do
                out:write(("{ itemID = %d, quantity = %s },"):format(itemID, number(reagents[itemID])))
            end
            out:write("} },\n")
        end
    end
    if includedProfession then catalogProfessionCount = catalogProfessionCount + 1 end
    out:write("} },\n")
end
out:write("} }\n")
local distinct = 0
for _ in pairs(reagentItems) do distinct = distinct + 1 end
out:write(("NS.RecipeCatalog.metrics = { professionCount = %d, recipeCount = %d, reagentLinks = %d, distinctReagents = %d, requiredSkillKnown = %d, difficultyComplete = %d, orangeKnown = %d, yellowKnown = %d, greenKnown = %d, grayKnown = %d }\n"):format(
    catalogProfessionCount, total, links, distinct, requiredSkillKnown, difficultyComplete,
    thresholdsKnown[1], thresholdsKnown[2], thresholdsKnown[3], thresholdsKnown[4]))
out:close()
io.write(("generated %d recipes, %d reagent links, %d distinct reagents\n"):format(total, links, distinct))
