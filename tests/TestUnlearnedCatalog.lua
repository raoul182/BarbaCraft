-- Model the relevant actual Forever TreeNode and ScrollBox contracts, including
-- root traversal, sort notifications, selection, and native provider replacement.
local namespace = { RecipeCatalog = { professions = {
    [165] = { recipes = { [10490] = {}, [9070] = {}, [1003] = {}, [1004] = {}, [1005] = {}, [1006] = {} } },
    [185] = { recipes = { [2550] = {} } },
} } }
assert(loadfile("UnlearnedRecipes.lua"))("BarbaCraft", namespace)
local function info(id, learned, category, name, difficulty)
    return { recipeID = id, learned = learned, categoryID = category, name = name,
        difficulty = difficulty or 1, maxTrivialLevel = 200, itemLevel = 10 }
end
local infos = {
    [10490] = info(10490, false, 71, "Chapeau de cuir confortable", 2),
    [9070] = info(9070, true, 71, "Recette apprise", 1),
    [1003] = info(1003, nil, 71, "État inconnu"),
    [1004] = info(1004, false, 73, "Recette d'une catégorie absente"),
    [1005] = info(1005, false, 99, "Catégorie indéterminée"),
    [1006] = info(1006, false, 71, "Autre rang"),
    [2550] = info(2550, false, 75, "Cuisine"),
}
local categories = {
    [70] = { categoryID = 70, name = "Racine métier", uiOrder = 0 },
    [71] = { categoryID = 71, parentCategoryID = 70, name = "Armures", uiOrder = 4 },
    [72] = { categoryID = 72, parentCategoryID = 70, name = "Autres", uiOrder = 5 },
    [73] = { categoryID = 73, parentCategoryID = 72, name = "Sous-catégorie", uiOrder = 1 },
    [75] = { categoryID = 75, name = "Cuisine", uiOrder = 1 },
}
local function categoryReader(id) return categories[id] end
local function recipeReader(id) return infos[id] end
local Node = {}; Node.__index = Node
local function newNode(data, parent)
    return setmetatable({ data = data, parent = parent, nodes = {} }, Node)
end
function Node:GetData() return self.data end
function Node:GetNodes() return self.nodes end
function Node:GetParent() return self.parent end
function Node:HasSortComparator() return self.compare ~= nil end
function Node:SetSortComparator(compare) self.compare = compare end
function Node:SetCollapsed(value) self.collapsed = value end
function Node:Insert(data)
    local node = newNode(data, self)
    self.nodes[#self.nodes + 1] = node
    if self.compare then table.sort(self.nodes, self.compare) end
    return node
end
local function tree()
    local root = newNode()
    local category = root:Insert({ categoryInfo = categories[71], group = 2 })
    category:SetSortComparator(function(a, b)
        local left, right = a:GetData(), b:GetData()
        if left.order ~= right.order then return left.order < right.order end
        if left.recipeInfo and right.recipeInfo then return left.recipeInfo.difficulty < right.recipeInfo.difficulty end
        return false
    end)
    category:Insert({ topPadding = true, order = -1 })
    category:Insert({ recipeInfo = infos[9070], order = 0 })
    category:Insert({ bottomPadding = true, order = 1 })
    return root
end
local function find(node, id)
    local data = node:GetData()
    if data and data.recipeInfo and data.recipeInfo.recipeID == id then return node end
    for _, child in ipairs(node:GetNodes()) do
        local found = find(child, id)
        if found then return found end
    end
end
local rows = namespace.GetCatalogUnlearnedRecipes(165, {9070}, recipeReader, categoryReader)
assert(#rows == 3, "explicit false only; unknown state and unknown category excluded")
local root = tree()
assert(namespace.InsertUnlearnedRecipeRows(root, rows, categoryReader, { [70] = true }, { [73] = true }, 2) == 3)
assert(find(root, 10490):GetParent():GetData().categoryInfo.categoryID == 71)
local sorted = find(root, 10490):GetParent():GetNodes()
assert(sorted[1]:GetData().topPadding and sorted[#sorted]:GetData().bottomPadding and
    sorted[2]:GetData().recipeInfo.recipeID == 9070, "native ordering and padding are preserved")
local absent = find(root, 1004):GetParent()
assert(absent:GetData().categoryInfo.categoryID == 73 and absent.collapsed)
assert(absent:GetParent():GetData().categoryInfo.categoryID == 72)
assert(categories[73].group == nil, "category records returned by the client are not rewritten")
assert(namespace.InsertUnlearnedRecipeRows(root, rows, categoryReader, {}, {}, 2) == 0)

-- The runtime hook gets the newly assigned provider before native selection.
-- GetAllRecipeIDs is intentionally unavailable, so absent recipes cannot be
-- accidentally excluded by confusing all IDs with learned IDs.
local inCombat, searching, practiced = false, false, { [165] = true, [185] = true }
local providerAssignments, hookCount = 0, 0
InCombatLockdown = function() return inCombat end
namespace.GetPracticedComponentUtilityProfessions = function() return practiced end
EnumUtil = { MakeEnum = function() return { Learned = 2 } end }
C_TradeSkillUI = { GetRecipeInfo = recipeReader, GetCategoryInfo = categoryReader,
    GetRecipeSchematic = function(id) return { recipeID = id, reagentSlotSchematics = {}, outputItemID = 8174 } end,
    IsRecipeInSkillLine = function(id, skill) return skill == 185 and id == 2550 or skill == 165 and id ~= 2550 end,
    GetShowLearned = function() return true end }
for _, key in ipairs({ "IsNPCCrafting", "IsTradeSkillLinked", "IsTradeSkillGuild", "IsRuneforging",
    "GetOnlyShowMakeableRecipes", "GetOnlyShowSkillUpRecipes", "GetOnlyShowFirstCraftRecipes",
    "AreAnyInventorySlotsFiltered", "AnyRecipeCategoriesFiltered" }) do C_TradeSkillUI[key] = function() return false end end
Professions = { InLocalCraftingMode = function() return true end, AreAllSourcesUnfiltered = function() return true end,
    GetFirstRecipe = function(recipe) return recipe.recipeID == 1006 and infos[10490] or recipe end,
    GetHighestLearnedRecipe = function(recipe) return recipe.learned and recipe or nil end,
    GetProfessionCategories = function() return { categories[70] } end }
ProfessionsUtil = { IsCraftingMinimized = function() return false end }
local box = {}
function box:SetDataProvider(provider) self.provider = provider; providerAssignments = providerAssignments + 1 end
function box:GetDataProvider() return self.provider end
local page = { professionInfo = { professionID = 165 }, RecipeList = { ScrollBox = box,
    SearchBox = { HasText = function() return searching end } }, GetCollapses = function() return {} end }
ProfessionsFrame = { CraftingPage = page }
hooksecurefunc = function(object, method, callback)
    assert(object == box and method == "SetDataProvider")
    local original = object[method]
    object[method] = function(self, provider) original(self, provider); callback(self, provider) end
    hookCount = hookCount + 1
end
assert(namespace.TryInstallUnlearnedRecipeProviderHook())
assert(namespace.TryInstallUnlearnedRecipeProviderHook() and hookCount == 1)
local function provider(rootNode) return { GetRootNode = function() return rootNode end } end
local current = provider(tree())
box:SetDataProvider(current)
local selected = find(current:GetRootNode(), 10490)
assert(selected and selected:GetData().recipeInfo == infos[10490] and selected:GetData().recipeInfo.learned == false)
-- The native selection event sends this very recipeInfo to the schematic
-- form. Verify its lookup contract without manufacturing a learned flag.
C_TradeSkillUI.GetRecipeSourceText = function(id) return id == 10490 and "Source vérifiée" or nil end
local selectedInfo = selected:GetData().recipeInfo
local selectedSchematic = C_TradeSkillUI.GetRecipeSchematic(selectedInfo.recipeID, false)
assert(selectedSchematic.outputItemID == 8174 and type(selectedSchematic.reagentSlotSchematics) == "table" and
    C_TradeSkillUI.GetRecipeSourceText(selectedInfo.recipeID) == "Source vérifiée" and not selectedInfo.learned)
assert(find(current:GetRootNode(), 1006) == nil, "rank aliases do not create extra rows")
assert(find(current:GetRootNode(), 1004), "completely absent category inserted before native selection")
assert(providerAssignments == 1, "no recursive rebind")
box:SetDataProvider(current)
assert(providerAssignments == 2 and find(current:GetRootNode(), 10490) == selected)
infos[10490] = info(10490, true, 71, "Chapeau appris", 1)
local learnedRoot = tree()
learnedRoot:GetNodes()[1]:Insert({ recipeInfo = infos[10490], order = 0 })
box:SetDataProvider(provider(learnedRoot))
assert(find(learnedRoot, 10490):GetData().BarbaCraftUnlearned == nil, "native learned row replaces the previous injected row")
searching = true
local searchRoot = tree(); box:SetDataProvider(provider(searchRoot)); assert(not find(searchRoot, 1004))
searching = false; inCombat = true
local combatRoot = tree(); box:SetDataProvider(provider(combatRoot)); assert(not find(combatRoot, 1004))
inCombat = false; practiced = {}; local unknownRoot = tree(); box:SetDataProvider(provider(unknownRoot)); assert(not find(unknownRoot, 1004))
practiced = { [185] = true }; page.professionInfo.professionID = 185
local cookingRoot = newNode(); box:SetDataProvider(provider(cookingRoot)); assert(find(cookingRoot, 2550))
assert(not find(cookingRoot, 1004), "only the currently practiced profession is extended")
print("TestUnlearnedCatalog.lua: all assertions passed")
