local _, NS = ...

-- Forever 1.60.1.71427: SpellFocusObject, SpellCastingRequirements, Item,
-- ItemSparse and SpellMisc. Keep station identities independent of the UI.
local stations = {
    [2249] = { itemID = 279941, icon = 4559256, en = "Tanning Rack", fr = "Râtelier de tannage" },
    [2250] = { itemID = 279943, icon = 4777839, en = "Spinning Wheel", fr = "Rouet" },
    [2256] = { itemID = 279985, icon = 986482, en = "Arcane Salvager", fr = "Récupérateur arcanique" },
    [2257] = { itemID = 279982, icon = 629055, en = "Iron Oven", fr = "Four en fer" },
    [2258] = { itemID = 279947, icon = 656440, en = "Seed Hybridizer", fr = "Hybrideur de graines" },
    [2259] = { itemID = 279952, icon = 5931157, en = "Molten Foundry", fr = "Fonderie en fusion" },
    [2261] = { itemID = 279955, icon = 4374708, en = "Master Forge", fr = "Forge magistrale" },
    [2263] = { itemID = 279990, icon = 4777830, en = "Alchemy Laboratory", fr = "Laboratoire d’alchimie" },
    [2264] = { itemID = 279945, icon = 3622223, en = "Sewing Machine", fr = "Machine à coudre" },
    [2265] = { itemID = 279959, icon = 2067081, en = "Loom", fr = "Métier à tisser", requiresFocusID = true },
    [2266] = { itemID = 279987, icon = 3622205, en = "Arcane Forge", fr = "Forge arcanique" },
    [2267] = { itemID = 279989, icon = 4624728, en = "Anarchist's Workbench", fr = "Établi d’anarchiste" },
    [2341] = { spellID = 818, icon = 135805, en = "Camping Fire", fr = "Feu de camp" },
}

local spellsByFocus = {
    [2249] = {
        3778, 10619, 10621, 10630, 10632, 10647, 10650, 19047, 19050,
        22711, 23399, 1255000, 1255001, 1255002, 1255003, 1255004, 1255005, 1255006,
        1255007, 1255008, 1255009, 1255010, 1255011, 1255060, 1255061, 1255062, 1255063,
        1255064, 1255065, 1255066, 1255067, 1255068, 1255069, 1255070, 1255071, 1255075,
        1255076, 1255077, 1255078, 1255079, 1255080, 1255081, 1255082, 1255083, 1255084,
        1255085, 1255086, 1255087,
    },
    [2250] = {
        3862, 8770, 12067, 12070, 12092, 18422, 18436, 18440, 18447,
        18448, 18452, 19435, 22867, 22868, 22869, 22870, 22902, 23662,
        23664, 26086, 1257419, 1257420, 1257421, 1257422, 1257423, 1257424, 1257426,
        1257427, 1257428, 1257429, 1257430, 1257431, 1257436, 1257437, 1257438, 1257439,
        1257440, 1257441, 1257444, 1257445, 1257446, 1257447, 1257448, 1257449, 1257450,
        1257451, 1257452, 1257453, 1257454, 1257455, 1257456, 1257457, 1257458, 1257459,
        1257460, 1257461, 1257466, 1257467, 1257468, 1257469, 1257470, 1257471, 1257473,
        1257474, 1257475, 1257476, 1257477, 1257478, 1257479, 1257480, 1257481, 1257482,
        1257483, 1257484,
    },
    [2257] = {
        18240, 18242, 18244, 18245, 18246, 18247, 24801, 25659, 1250143,
        1250144, 1250145, 1250146, 1250147, 1250148, 1250149, 1250152, 1250158, 1255241,
        1294014,
    },
    [2259] = {
        1306126,
    },
    [2261] = {
        16724, 16729, 16741, 16742, 16744, 16745, 16986, 16987, 16988,
        16990, 16992, 16993, 16994, 16995, 23633, 27585, 27829, 27830,
        27832, 28461, 28462, 28463, 1252344, 1252345, 1252346, 1252347, 1252348,
        1252349, 1252350, 1252366, 1252367, 1252368, 1292945, 1292946, 1292947, 1292948,
        1292949, 1292950, 1292951, 1292952, 1292953, 1292954, 1292955, 1292956, 1292981,
        1292982, 1292983, 1292984, 1292985, 1292986, 1292987, 1292988, 1297138, 1297139,
        1297140, 1297141, 1297142, 1297143, 1306533, 1306534, 1306535, 1306536, 1306537,
        1306538, 1306539,
    },
    [2264] = {
        19054, 19093, 19094, 19095, 19097, 19106, 19107, 22921, 22922,
        22923, 22926, 22927, 22928, 23629, 23704, 23706, 23707, 24654,
        24703, 24846, 24847, 24848, 24849, 24850, 24851, 26279, 1254967,
        1254968, 1254969, 1254970, 1255012, 1255013, 1255014, 1255015, 1255016, 1255017,
        1292920, 1292921, 1292923, 1292924, 1292925, 1292926, 1292927, 1292928, 1292929,
        1292930, 1292931, 1292932, 1292933, 1292934, 1292935, 1292936, 1292937, 1292938,
        1292939, 1292940, 1292965, 1292966, 1292967, 1292968, 1292969, 1292970, 1292971,
        1292972, 1292973, 1292974, 1292975, 1292976, 1297126, 1297127, 1297128, 1297129,
        1297130, 1297131, 1297132, 1297133, 1297134, 1297135, 1297136, 1297137, 1299914,
        1299915, 1299916, 1299917, 1306526, 1306527, 1306528, 1306529, 1306530, 1306531,
        1306532,
    },
    [2265] = {
        18454, 18455, 18456, 18457, 18458, 20849, 22866, 23663, 23665,
        23666, 23667, 24901, 24902, 24903, 1257495, 1292941, 1292942, 1292943,
        1292944, 1292957, 1292958, 1292959, 1292960, 1292961, 1292962, 1292963, 1292964,
        1292977, 1292978, 1292979, 1292980, 1297120, 1297121, 1297122, 1297123, 1297124,
        1297125, 1306540, 1306541, 1306542, 1306543, 1306544, 1306545,
    },
    [2266] = {
        1248650, 1249128, 1249152, 1249154, 1306520, 1306521, 1306522, 1306523, 1306524,
        1306525,
    },
    [2267] = {
        1266930, 1266931, 1266932, 1266933, 1266941, 1266942, 1266943, 1293849, 1293850,
        1306546, 1306547, 1308178, 1308179, 1308180, 1308182, 1308183, 1308184, 1308185,
        1308186,
    },
    [2341] = {
        1302502, 1303543, 1307172, 1307174, 1307175, 1307176, 1307223, 1307226, 1307229,
        1307230, 1307234, 1307239, 1307240, 1307242, 1307243, 1307244, 1307245, 1307246,
        1307247, 1307248, 1307251, 1307254, 1307255, 1307257, 1307259, 1307261, 1307264,
        1307265, 1307266, 1307385, 1307386, 1307387, 1307391, 1307392, 1307393, 1307395,
        1307396, 1307397, 1325145,
    },
}

local focusByRecipe, focusByName = {}, {}
local function normalizedName(name)
    return (name:gsub("’", "'"))
end

for focusID, station in pairs(stations) do
    -- Loom is also the name of the older focus 2. Require the exact ID.
    if not station.requiresFocusID then
        focusByName[normalizedName(station.en)] = focusID
        focusByName[normalizedName(station.fr)] = focusID
    end
    for _, recipeID in ipairs(spellsByFocus[focusID] or {}) do
        local list = focusByRecipe[recipeID] or {}
        list[#list + 1] = focusID
        focusByRecipe[recipeID] = list
    end
end

local cache = {}
function NS.InvalidateRecipeCampStationRequirements()
    cache = {}
end

function NS.GetRecipeCampStationRequirements(recipeID)
    if type(recipeID) ~= "number" or recipeID <= 0 then return {} end
    if cache[recipeID] then return cache[recipeID] end
    local build = GetBuildInfo and select(2, GetBuildInfo())
    local recorded, byID, found = {}, nil, {}
    if tonumber(build) == 71427 then
        for _, focusID in ipairs(focusByRecipe[recipeID] or {}) do recorded[focusID] = true end
    end
    local spellFocus = Enum and Enum.RecipeRequirementType and Enum.RecipeRequirementType.SpellFocus
    if spellFocus ~= nil and C_TradeSkillUI and C_TradeSkillUI.GetRecipeRequirements then
        local requirements = C_TradeSkillUI.GetRecipeRequirements(recipeID)
        for _, requirement in ipairs(requirements or {}) do
            if requirement.type == spellFocus and type(requirement.name) == "string" then
                byID = byID or {}
                local focusID = focusByName[normalizedName(requirement.name)]
                if not focusID and recorded[2265] and
                    (requirement.name == stations[2265].en or requirement.name == stations[2265].fr) then focusID = 2265 end
                if focusID then byID[focusID] = requirement.name end
            end
        end
    end
    local french = GetLocale and GetLocale() == "frFR"
    for focusID, name in pairs(byID or recorded) do
        local station = stations[focusID]
        found[#found + 1] = { focusID = focusID, itemID = station.itemID, spellID = station.spellID,
            icon = station.icon, name = type(name) == "string" and name or (french and station.fr or station.en) }
    end
    table.sort(found, function(a, b) return a.focusID < b.focusID end)
    cache[recipeID] = found
    return found
end
