local _, NS = ...

local function validID(value)
    return type(value) == "number" and value > 0 and value < math.huge and value == math.floor(value)
end

local function read(reader, ...)
    if type(reader) ~= "function" then return nil end
    local ok, value = pcall(reader, ...)
    if ok then return value end
end

local function validCategory(category, id)
    return type(category) == "table" and category.categoryID == id and validID(id) and
        type(category.name) == "string" and category.name ~= "" and type(category.uiOrder) == "number"
end

-- The catalogue is the input, rather than the native filtered ID list. The
-- native API must explicitly verify learning state and category for every ID.
function NS.GetCatalogUnlearnedRecipes(professionID, learnedRecipeIDs, recipeInfoReader, categoryReader)
    if not validID(professionID) or type(recipeInfoReader) ~= "function" or type(categoryReader) ~= "function" then
        return nil, "unsupported"
    end
    local profession = NS.RecipeCatalog and NS.RecipeCatalog.professions and NS.RecipeCatalog.professions[professionID]
    if type(profession) ~= "table" or type(profession.recipes) ~= "table" then return nil, "unknown-profession" end
    local learned, rows, seen = {}, {}, {}
    for _, id in ipairs(learnedRecipeIDs or {}) do learned[id] = true end
    for recipeID in pairs(profession.recipes) do
        if validID(recipeID) and not learned[recipeID] then
            local info = read(recipeInfoReader, recipeID)
            if type(info) == "table" and validID(info.recipeID) and not learned[info.recipeID] and not seen[info.recipeID] and
                info.learned == false and validID(info.categoryID) and type(info.name) == "string" and info.name ~= "" then
                local category = read(categoryReader, info.categoryID)
                if validCategory(category, info.categoryID) then
                    seen[info.recipeID] = true
                    rows[#rows + 1] = { recipeID = info.recipeID, recipeInfo = info, categoryInfo = category }
                end
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.categoryInfo.uiOrder ~= b.categoryInfo.uiOrder then return a.categoryInfo.uiOrder < b.categoryInfo.uiOrder end
        return a.recipeID < b.recipeID
    end)
    return rows, "verified"
end

local function compareName(a, b)
    if type(strcmputf8i) == "function" then return strcmputf8i(a, b) < 0 end
    return a < b
end

local function categoryOrder(a, b)
    if a.uiOrder ~= b.uiOrder then return a.uiOrder < b.uiOrder end
    return compareName(a.name, b.name)
end

-- Same ordering keys as the native tree. Used only on new category nodes,
-- or a completely empty root that has not been assigned a comparator yet.
local function compareCategoryNodes(lhs, rhs)
    local a, b = lhs:GetData(), rhs:GetData()
    if a.categoryInfo or b.categoryInfo then
        if not a.categoryInfo then return false end
        if not b.categoryInfo then return true end
        return categoryOrder(a.categoryInfo, b.categoryInfo)
    end
    if a.order ~= b.order then return a.order < b.order end
    if not a.recipeInfo or not b.recipeInfo then return false end
    a, b = a.recipeInfo, b.recipeInfo
    if a.difficulty ~= b.difficulty then return a.difficulty < b.difficulty end
    if a.maxTrivialLevel ~= b.maxTrivialLevel then return a.maxTrivialLevel > b.maxTrivialLevel end
    if a.itemLevel ~= b.itemLevel then return a.itemLevel > b.itemLevel end
    return compareName(a.name, b.name)
end

local function compareRoots(lhs, rhs)
    local a, b = lhs:GetData(), rhs:GetData()
    if a.group ~= b.group then return a.group < b.group end
    return categoryOrder(a.categoryInfo, b.categoryInfo)
end

local function copyCategory(category, group)
    local copy = {}
    for key, value in pairs(category) do copy[key] = value end
    copy.group, copy.unlearned = group, false
    return copy
end

function NS.InsertUnlearnedRecipeRows(root, rows, categoryReader, strippedRoots, collapses, learnedGroup)
    if not root or type(root.GetNodes) ~= "function" or type(rows) ~= "table" then return 0, "unsupported" end
    local categories, present, recipeCategories, plannedCategories = {}, {}, {}, {}
    for _, row in ipairs(rows) do plannedCategories[row.categoryInfo.categoryID] = true end
    local function walk(node)
        local data = node:GetData()
        local category = data and data.categoryInfo
        if category and validID(category.categoryID) then
            local previous = categories[category.categoryID]
            if not previous or (not category.unlearned and previous:GetData().categoryInfo.unlearned) then
                categories[category.categoryID] = node
            end
        end
        local recipe = data and data.recipeInfo
        if recipe and validID(recipe.recipeID) then
            present[recipe.recipeID] = true
            if node:GetParent() then recipeCategories[node:GetParent()] = true end
        end
        for _, child in ipairs(node:GetNodes()) do walk(child) end
    end
    walk(root)
    local function findOrCreate(category, visiting)
        local id = category.categoryID
        if categories[id] then return categories[id] end
        if visiting[id] or learnedGroup == nil or type(root.Insert) ~= "function" then return nil end
        visiting[id] = true
        local parent = root
        if validID(category.parentCategoryID) then
            local parentID = category.parentCategoryID
            if categories[parentID] then
                parent = categories[parentID]
            elseif plannedCategories[parentID] or not (strippedRoots and strippedRoots[parentID]) then
                local parentInfo = read(categoryReader, parentID)
                if not validCategory(parentInfo, parentID) then return nil end
                parent = findOrCreate(parentInfo, visiting)
                if not parent then return nil end
            end
        end
        if parent == root and not root:HasSortComparator() then
            root:SetSortComparator(compareRoots, false, true)
        end
        local node = parent:Insert({ categoryInfo = copyCategory(category, learnedGroup), group = learnedGroup })
        if not node then return nil end
        node:SetSortComparator(compareCategoryNodes, false, true)
        if collapses and collapses[id] then node:SetCollapsed(true) end
        categories[id] = node
        return node
    end
    local inserted = 0
    for _, row in ipairs(rows) do
        if not present[row.recipeID] and type(row.recipeInfo.difficulty) == "number" and
            type(row.recipeInfo.maxTrivialLevel) == "number" and type(row.recipeInfo.itemLevel) == "number" then
            local node = findOrCreate(row.categoryInfo, {})
            if node then
                if not recipeCategories[node] then node:Insert({ topPadding = true, order = -1 }) end
                node:Insert({ recipeInfo = row.recipeInfo, order = 0, BarbaCraftUnlearned = true })
                if not recipeCategories[node] then node:Insert({ bottomPadding = true, order = 1 }) end
                recipeCategories[node], present[row.recipeID] = true, true
                inserted = inserted + 1
            end
        end
    end
    return inserted, "native-categories"
end

local processedProviders = setmetatable({}, { __mode = "k" })
local hookedBoxes = setmetatable({}, { __mode = "k" })

local function mayExtend(page)
    if InCombatLockdown and InCombatLockdown() then return false end
    local api = C_TradeSkillUI
    if not api or not Professions or not NS.GetPracticedComponentUtilityProfessions then return false end
    local professionID = page.professionInfo and page.professionInfo.professionID
    local practiced = NS.GetPracticedComponentUtilityProfessions()
    if not validID(professionID) or not practiced or not practiced[professionID] then return false end
    if read(Professions.InLocalCraftingMode) ~= true then return false end
    if not page.RecipeList.SearchBox or page.RecipeList.SearchBox:HasText() then return false end
    -- Preserve the native search and filters. The default Forever visibility
    -- excludes unlearned techniques, which is the one condition we extend.
    for _, key in ipairs({ "IsNPCCrafting", "IsTradeSkillLinked", "IsTradeSkillGuild", "IsRuneforging",
        "GetOnlyShowMakeableRecipes", "GetOnlyShowSkillUpRecipes", "GetOnlyShowFirstCraftRecipes",
        "AreAnyInventorySlotsFiltered", "AnyRecipeCategoriesFiltered" }) do
        if read(api[key]) ~= false then return false end
    end
    if read(api.GetShowLearned) ~= true or read(Professions.AreAllSourcesUnfiltered) ~= true then return false end
    if not ProfessionsUtil or read(ProfessionsUtil.IsCraftingMinimized) ~= false then return false end
    return true
end

local function extendProvider(page, provider)
    if not provider or processedProviders[provider] or not mayExtend(page) then return end
    if type(provider.GetRootNode) ~= "function" or type(C_TradeSkillUI.GetCategoryInfo) ~= "function" or
        not EnumUtil or type(EnumUtil.MakeEnum) ~= "function" then return end
    local root = provider:GetRootNode()
    if not root or type(root.GetNodes) ~= "function" then return end
    local professionID = page.professionInfo.professionID
    local function recipeReader(id)
        local info = read(C_TradeSkillUI.GetRecipeInfo, id)
        if type(info) ~= "table" or info.recipeID ~= id or info.learned ~= false then return nil end
        if read(C_TradeSkillUI.IsRecipeInSkillLine, id, professionID) ~= true then return nil end
        if info.isDummyRecipe or info.isGatheringRecipe or info.isRecraft then return nil end
        -- Ranked recipes are represented once, using the same base record as Blizzard.
        local base = read(Professions.GetFirstRecipe, info)
        if not base or base.learned ~= false or type(Professions.GetHighestLearnedRecipe) ~= "function" then return nil end
        local highestOK, highest = pcall(Professions.GetHighestLearnedRecipe, base)
        if not highestOK or highest then return nil end
        if read(C_TradeSkillUI.IsRecipeInSkillLine, base.recipeID, professionID) ~= true then return nil end
        local schematic = read(C_TradeSkillUI.GetRecipeSchematic, base.recipeID, false)
        if type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then return nil end
        return base
    end
    local rows = NS.GetCatalogUnlearnedRecipes(professionID, {}, recipeReader, C_TradeSkillUI.GetCategoryInfo)
    if not rows then return end
    local groups = EnumUtil.MakeEnum("Favorite", "Learned", "UnlearnedDivider", "Unlearned")
    local stripped = {}
    local nativeCategories = read(Professions.GetProfessionCategories)
    if type(nativeCategories) ~= "table" then return end
    for _, category in ipairs(nativeCategories) do stripped[category.categoryID] = true end
    -- Mark before insertion: provider notifications cannot re-enter this pass.
    processedProviders[provider] = true
    NS.InsertUnlearnedRecipeRows(root, rows, C_TradeSkillUI.GetCategoryInfo, stripped,
        type(page.GetCollapses) == "function" and page:GetCollapses() or nil, groups.Learned)
end

function NS.TryInstallUnlearnedRecipeProviderHook()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local list = page and page.RecipeList
    local box = list and list.ScrollBox
    if not box or type(box.SetDataProvider) ~= "function" or type(box.GetDataProvider) ~= "function" or
        type(hooksecurefunc) ~= "function" then return false end
    if hookedBoxes[box] then return true end
    -- Init assigns the provider before its native previous-recipe selection.
    -- Insertions notify the ScrollBox through the existing provider callbacks.
    -- No rebind, forced selection, native-filter write or refresh invocation.
    hooksecurefunc(box, "SetDataProvider", function(_, provider) extendProvider(page, provider) end)
    hookedBoxes[box] = true
    extendProvider(page, box:GetDataProvider())
    return true
end
