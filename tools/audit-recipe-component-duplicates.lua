-- Run from the repository root with LuaJIT.
local namespace = {}
GetBuildInfo = function() return "1.60.1", "71427" end
local professionAliases = { [2] = 165 }
C_TradeSkillUI = {
    GetProfessionSkillLineID = function(id) return professionAliases[id] end,
    GetAllProfessionTradeSkillLines = function() return {} end,
}
BarbaCraftDB = {}
assert(loadfile("Data/RecipeCatalog.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)

local professionCount, recipeCount, componentLinks = 0, 0, 0
local professionsSeen, recipeIdentitySeen, recipeIDOwners, componentsSeen, linksSeen = {}, {}, {}, {}, {}
local duplicateProfessions, duplicateRecipeIdentities, duplicateLinks = {}, {}, {}
for key, profession in pairs(namespace.RecipeCatalog.professions) do
    local professionID = tonumber(key)
    if professionID then
        professionCount = professionCount + 1
        if professionsSeen[professionID] then duplicateProfessions[#duplicateProfessions + 1] = professionID end
        professionsSeen[professionID] = true
        for recipeKey, recipe in pairs(profession.recipes or {}) do
            recipeCount = recipeCount + 1
            local recipeID = tonumber(recipe.recipeID or recipeKey)
            local identity = tostring(professionID) .. ":" .. tostring(recipeID)
            if recipeIdentitySeen[identity] then duplicateRecipeIdentities[#duplicateRecipeIdentities + 1] = identity end
            recipeIdentitySeen[identity] = true
            recipeIDOwners[recipeID] = recipeIDOwners[recipeID] or {}
            recipeIDOwners[recipeID][professionID] = true
            for _, reagent in ipairs(recipe.reagents or {}) do
                componentLinks = componentLinks + 1
                componentsSeen[reagent.itemID] = true
                local link = identity .. ":" .. tostring(reagent.itemID) .. ":" .. tostring(reagent.group or 1)
                if linksSeen[link] then duplicateLinks[#duplicateLinks + 1] = link end
                linksSeen[link] = true
            end
        end
    end
end
local componentCount = 0
for _ in pairs(componentsSeen) do componentCount = componentCount + 1 end
local repeatedIDsAcrossProfessions = 0
for _, owners in pairs(recipeIDOwners) do
    local count = 0
    for _ in pairs(owners) do count = count + 1 end
    if count > 1 then repeatedIDsAcrossProfessions = repeatedIDsAcrossProfessions + 1 end
end

assert(namespace.CanonicalComponentProfessionID(2) == 165,
    "Forever Enum.Profession 2 resolves to stable skill-line ID 165 through the client mapping")
assert(professionCount == 12 and recipeCount == 2242 and componentLinks == 7358 and componentCount == 537,
    "audit totals match the complete catalog snapshot")
assert(#duplicateProfessions == 0 and #duplicateRecipeIdentities == 0 and
    repeatedIDsAcrossProfessions == 0 and #duplicateLinks == 0,
    "static catalog has no duplicate profession IDs, recipe identities/IDs or component links")

print(("Catalog build %s / %s"):format(namespace.RecipeCatalog.sourceBuild, namespace.RecipeCatalog.sourceVersion))
print(("Professions: %d (duplicate IDs: %d)"):format(professionCount, #duplicateProfessions))
print(("Recipes: %d (duplicate identities: %d; IDs repeated across professions: %d)"):format(
    recipeCount, #duplicateRecipeIdentities, repeatedIDsAcrossProfessions))
print(("Component links: %d; distinct components: %d; duplicate links: %d"):format(
    componentLinks, componentCount, #duplicateLinks))
print("Forever enum alias 2 -> stable skill-line ID " .. namespace.CanonicalComponentProfessionID(2))
