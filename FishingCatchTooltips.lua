local _, NS = ...

-- Only pool-specific Forever loot observations belong here. 35591 is the
-- summoned fishing bobber, not a school. The Whimsyfin school and its catch
-- are corroborated by the Forever database and reports of fishing in Redridge.
local pools = {
    [572928] = { kind = "school", verified = true, catches = {
        { itemID = 251524, verified = true }, -- Whimsyfin; no verified rate.
    } },
}
local tooltipStates = setmetatable({}, { __mode = "k" })
local requestedItems = {}
local SEPARATOR = "────────────────────────"
local COLORS = {
    orange = { 1, 0.5, 0 }, yellow = { 1, 1, 0 }, green = { 0.25, 0.75, 0.25 },
    gray = { 0.5, 0.5, 0.5 }, inaccessible = { 1, 0.125, 0.125 },
}
local WHITE = { 1, 1, 1 }

local function validID(id)
    return type(id) == "number" and id > 0 and id < math.huge and id == math.floor(id)
end

function NS.GetVerifiedFishingCatchObservation(objectID, mapID, catalog)
    if not validID(objectID) or objectID == 35591 then return nil end
    local pool = (catalog or pools)[objectID]
    if type(pool) ~= "table" or pool.kind ~= "school" or pool.verified ~= true or
        (pool.mapID and pool.mapID ~= mapID) then return nil end
    return pool
end

local function localizedItemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if type(name) == "string" and name ~= "" then return name end
    if not requestedItems[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
        requestedItems[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
end

local function cookingSkill()
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return end
    local indexes = { pcall(GetProfessions) }
    if not indexes[1] then return end
    for position, index in pairs(indexes) do
        if position ~= 1 and type(index) == "number" then
            local values = { pcall(GetProfessionInfo, index) }
            if values[1] and values[8] == 185 then return values[4], values[5] end
        end
    end
end

local function cookingRecipes(itemID)
    if not NS.GetComponentUtilityInfo then return {} end
    local info = NS.GetComponentUtilityInfo(itemID)
    local recipes = {}
    for _, use in ipairs(info and info.recipes or {}) do
        local recipe = use.recipe
        if recipe and recipe.professionID == 185 and validID(recipe.recipeID) then
            if C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeInfo) == "function" then
                local ok, native = pcall(C_TradeSkillUI.GetRecipeInfo, recipe.recipeID)
                if ok and type(native) == "table" and native.recipeID == recipe.recipeID and type(native.learned) == "boolean" then
                    local updated = {}
                    for key, value in pairs(recipe) do updated[key] = value end
                    updated.learned = native.learned
                    recipe = updated
                end
            end
            recipes[#recipes + 1] = recipe
        end
    end
    return recipes
end

local function recipeName(recipe)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(recipe.recipeID)
    if type(name) == "string" and name ~= "" then return name end
    if type(recipe.name) == "string" and recipe.name ~= "" then return recipe.name end
end

local function recipeColor(recipe, skill, cap)
    local build = GetBuildInfo and select(2, GetBuildInfo())
    if not NS.EvaluateComponentRecipeProgression or not skill then return WHITE end
    -- Use character-specific difficulty or exact build thresholds. For an
    -- unlearned recipe, evaluate difficulty independently of learning state.
    local copy = {}
    for k, v in pairs(recipe) do copy[k] = v end
    if copy.learned == false then copy.learned = true end
    if copy.progressionSourceBuild ~= build or copy.skillRequiredSource == "Classic fallback" then
        copy.orangeAt, copy.yellowAt, copy.greenAt, copy.grayAt, copy.skillRequired = nil, nil, nil, nil, nil
    end
    local evaluation = NS.EvaluateComponentRecipeProgression(copy, skill, cap)
    return COLORS[evaluation.difficulty or evaluation.status] or WHITE
end

local function strike(text)
    -- Apply the combining strike to whole UTF-8 characters, including accents.
    return (text:gsub("[%z\1-\127\194-\244][\128-\191]*", "%0̶"))
end

-- Pure presentation model, also used by the offline tooltip tests. An
-- unavailable name delays this section until the next native reconstruction.
function NS.BuildFishingPoolLines(pool, itemNameReader, recipeReader, nameReader, colorReader)
    if type(pool) ~= "table" or type(pool.catches) ~= "table" then return nil end
    local catches, recipes, seenItems, seenRecipes = {}, {}, {}, {}
    for _, catch in ipairs(pool.catches) do
        if catch.verified == true and validID(catch.itemID) and not seenItems[catch.itemID] then
            seenItems[catch.itemID] = true
            local name = itemNameReader(catch.itemID)
            if not name then return nil end
            local rate = catch.rateVerified == true and type(catch.rate) == "number" and
                catch.rate >= 0 and catch.rate <= 100 and catch.rate or nil
            catches[#catches + 1] = { itemID = catch.itemID, name = name, rate = rate }
            for _, recipe in ipairs(recipeReader(catch.itemID) or {}) do
                if recipe.professionID == 185 and validID(recipe.recipeID) and not seenRecipes[recipe.recipeID] then
                    local title = nameReader(recipe)
                    if title then
                        seenRecipes[recipe.recipeID] = true
                        recipes[#recipes + 1] = { id = recipe.recipeID, name = recipe.learned == false and strike(title) or title,
                            color = colorReader(recipe) or WHITE }
                    end
                end
            end
        end
    end
    if #catches == 0 then return nil end
    table.sort(catches, function(a, b)
        if a.rate ~= b.rate then return (a.rate or -1) > (b.rate or -1) end
        return a.itemID < b.itemID
    end)
    table.sort(recipes, function(a, b) return a.id < b.id end)
    return { catches = catches, recipes = recipes }
end

function NS.RenderFishingPoolLines(tooltip, lines)
    tooltip:AddLine(SEPARATOR, 0.55, 0.55, 0.55)
    for _, catch in ipairs(lines.catches) do
        if catch.rate ~= nil then
            tooltip:AddDoubleLine(catch.name, ("%g %%"):format(catch.rate), 1, 1, 1, 1, 1, 1)
        else
            tooltip:AddLine(catch.name, 1, 1, 1)
        end
    end
    if #lines.recipes > 0 then
        tooltip:AddLine(SEPARATOR, 0.55, 0.55, 0.55)
        for _, recipe in ipairs(lines.recipes) do
            tooltip:AddLine("Recette : " .. recipe.name, unpack(recipe.color))
        end
    end
end

local function addPoolCatches(tooltip, data)
    if type(data) ~= "table" or data.type ~= Enum.TooltipDataType.Object or
        (issecretvalue and issecretvalue(data.id)) or not validID(data.id) then return end
    local practiced = NS.GetPracticedComponentUtilityProfessions and NS.GetPracticedComponentUtilityProfessions()
    if type(practiced) ~= "table" or not practiced[356] then return end
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pool = NS.GetVerifiedFishingCatchObservation(data.id, mapID)
    if not pool then return end
    local count = tooltip.NumLines and tooltip:NumLines()
    local previous = tooltipStates[tooltip]
    if previous and previous.data == data and previous.count == count then return end
    local skill, cap = cookingSkill()
    local lines = NS.BuildFishingPoolLines(pool, localizedItemName, cookingRecipes, recipeName,
        function(recipe) return recipeColor(recipe, skill, cap) end)
    if not lines then return end
    -- The native header (name and Fishing skill) is untouched. No tooltip
    -- recreation or delayed writes can affect a recycled world tooltip.
    NS.RenderFishingPoolLines(tooltip, lines)
    tooltipStates[tooltip] = { data = data, count = tooltip.NumLines and tooltip:NumLines() }
end

if TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function" and
    Enum and Enum.TooltipDataType and Enum.TooltipDataType.Object ~= nil then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, addPoolCatches)
end
