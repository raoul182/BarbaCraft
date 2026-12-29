local _, NS = ...

local SCHEMA_VERSION = 1
local DIFFICULTY_ORDER = { orange = 1, yellow = 2, green = 3, gray = 4 }
local INDEX_CACHE
local tooltipInfoCache = {}

local function currentBuild()
    if type(GetBuildInfo) ~= "function" then return nil end
    local version, build = GetBuildInfo()
    if build ~= nil then build = tostring(build) end
    if type(version) == "string" and version ~= "" then
        if not build or build == "" or version:match("%." .. build:gsub("(%W)", "%%%1") .. "$") then
            return version
        end
        return version .. "." .. build
    end
    return build
end

local function sameBuild(stored, current)
    if stored == current then return true end
    return type(stored) == "string" and stored:match("^%d+$") ~= nil and
        type(current) == "string" and current:sub(-#stored - 1) == "." .. stored
end

local function ensureStore()
    if type(BarbaCraftDB) ~= "table" then BarbaCraftDB = {} end
    local store = BarbaCraftDB.componentUtility
    local build = currentBuild()
    if type(store) == "table" and store.schemaVersion == SCHEMA_VERSION and sameBuild(store.build, build) then
        store.build = build
    else
        store = { schemaVersion = SCHEMA_VERSION, build = build, professions = {} }
        BarbaCraftDB.componentUtility = store
    end
    store.professions = type(store.professions) == "table" and store.professions or {}
    return store
end

local function validPositiveInteger(value)
    return type(value) == "number" and value > 0 and value == math.floor(value)
end

local function canonicalProfessionID(professionID)
    professionID = tonumber(professionID)
    if not validPositiveInteger(professionID) then return nil end
    local catalog = NS.RecipeCatalog and NS.RecipeCatalog.professions
    if type(catalog) == "table" and catalog[professionID] then return professionID end
    if C_TradeSkillUI and type(C_TradeSkillUI.GetProfessionSkillLineID) == "function" then
        local ok, skillLineID = pcall(C_TradeSkillUI.GetProfessionSkillLineID, professionID)
        if ok and validPositiveInteger(skillLineID) then return skillLineID end
    end
    return professionID
end

NS.CanonicalComponentProfessionID = canonicalProfessionID

local function normalizeRecipe(recipe, professionID, professionName, sourceBuild)
    if type(recipe) ~= "table" or not validPositiveInteger(recipe.recipeID) or
        (recipe.outputItemID ~= nil and not validPositiveInteger(recipe.outputItemID)) or type(recipe.reagents) ~= "table" then return nil end
    local reagents, seen = {}, {}
    for _, reagent in ipairs(recipe.reagents) do
        if type(reagent) ~= "table" or not validPositiveInteger(reagent.itemID) or
            not validPositiveInteger(reagent.quantity) then return nil end
        local key = tostring(reagent.itemID) .. ":" .. tostring(reagent.group or 1)
        if not seen[key] then
            seen[key] = true
            reagents[#reagents + 1] = { itemID = reagent.itemID, quantity = reagent.quantity, group = reagent.group or 1 }
        end
    end
    local difficulty = type(recipe.relativeDifficulty) == "string" and recipe.relativeDifficulty:lower() or nil
    if difficulty and not DIFFICULTY_ORDER[difficulty] then difficulty = nil end
    local copy = {
        recipeID = recipe.recipeID,
        outputItemID = validPositiveInteger(recipe.outputItemID) and recipe.outputItemID or nil,
        outputQuantity = validPositiveInteger(recipe.outputQuantity) and recipe.outputQuantity or nil,
        outputStatus = recipe.outputStatus or (validPositiveInteger(recipe.outputItemID) and "verified" or "unknown"),
        name = type(recipe.name) == "string" and recipe.name or nil,
        professionID = professionID,
        professionName = professionName,
        professionIcon = recipe.professionIcon,
        learned = recipe.learned,
        canSkillUp = recipe.canSkillUp,
        relativeDifficulty = difficulty,
        skillRequired = validPositiveInteger(recipe.skillRequired) and recipe.skillRequired or nil,
        skillRequiredSource = recipe.skillRequiredSource,
        progressionSource = recipe.progressionSource or "Forever client DBC",
        progressionSourceBuild = sourceBuild or recipe.progressionSourceBuild or currentBuild(),
        restrictions = recipe.restrictions,
        restrictionsStatus = recipe.restrictionsStatus or "unknown",
        orangeAt = validPositiveInteger(recipe.orangeAt) and recipe.orangeAt or nil,
        yellowAt = validPositiveInteger(recipe.yellowAt) and recipe.yellowAt or nil,
        greenAt = validPositiveInteger(recipe.greenAt) and recipe.greenAt or nil,
        grayAt = validPositiveInteger(recipe.grayAt) and recipe.grayAt or nil,
        icon = recipe.icon,
        reagents = reagents,
    }
    return copy
end

function NS.StoreComponentUtilityProfession(professionID, professionName, skill, recipes, complete, skillCap)
    professionID = canonicalProfessionID(professionID)
    if not validPositiveInteger(professionID) or type(recipes) ~= "table" then return false end
    local store = ensureStore()
    store.build = currentBuild()
    local normalized, seen = {}, {}
    for _, recipe in ipairs(recipes) do
        local copy = normalizeRecipe(recipe, professionID, professionName)
        if not copy or seen[copy.recipeID] then return false end
        seen[copy.recipeID] = true
        normalized[#normalized + 1] = copy
    end
    if #normalized == 0 or complete ~= true then return false end
    table.sort(normalized, function(a, b) return a.recipeID < b.recipeID end)
    store.professions[professionID] = {
        professionID = professionID,
        name = professionName,
        skill = validPositiveInteger(skill) and skill or nil,
        skillCap = validPositiveInteger(skillCap) and skillCap or nil,
        complete = true,
        scannedAt = type(time) == "function" and time() or nil,
        recipes = normalized,
    }
    INDEX_CACHE = nil
    return true
end

function NS.GetComponentUtilitySnapshot()
    local store = type(BarbaCraftDB) == "table" and BarbaCraftDB.componentUtility or nil
    local build = currentBuild()
    if type(store) == "table" and store.schemaVersion == SCHEMA_VERSION and sameBuild(store.build, build) then
        if store.build ~= build then store.build = build end
        return store
    end
    if type(store) ~= "table" or store.schemaVersion ~= SCHEMA_VERSION or not sameBuild(store.build, build) then
        return { build = build, professions = {}, stale = type(store) == "table" }
    end
    return store
end

function NS.GetComponentUtilityCatalogStatus()
    local catalog = NS.RecipeCatalog or {}
    local metrics = catalog.metrics or {}
    return {
        sourceBuild = catalog.sourceBuild,
        sourceVersion = catalog.sourceVersion,
        professionCount = metrics.professionCount or 0,
        recipeCount = metrics.recipeCount or 0,
        reagentLinks = metrics.reagentLinks or 0,
        distinctReagents = metrics.distinctReagents or 0,
        requiredSkillKnown = metrics.requiredSkillKnown or 0,
        difficultyComplete = metrics.difficultyComplete or 0,
        orangeKnown = metrics.orangeKnown or 0,
        yellowKnown = metrics.yellowKnown or 0,
        greenKnown = metrics.greenKnown or 0,
        grayKnown = metrics.grayKnown or 0,
        complete = false,
    }
end

local function addDemand(demands, itemID, kind)
    itemID = tonumber(itemID)
    if not validPositiveInteger(itemID) then return end
    local kinds = demands[itemID] or {}
    kinds[kind] = true
    demands[itemID] = kinds
end

local function buildIndex()
    if INDEX_CACHE then return INDEX_CACHE end
    local snapshot = NS.GetComponentUtilitySnapshot()
    local index = { byReagent = {}, byOutput = {}, demands = {}, questObjectives = {}, commissionRequests = {}, crateRequests = {}, indirectUses = {},
        professions = {}, progressionByProfession = {}, catalogComplete = false,
        catalogSourceBuild = (NS.RecipeCatalog and NS.RecipeCatalog.sourceBuild) or nil }
    local recipesByProfession, professionNames = {}, {}
    local professionSkills = {}
    local scannedProfessionIDs, expectedProfessionIDs = {}, {}
    local staticCatalog = NS.RecipeCatalog
    for professionID, profession in pairs((staticCatalog and staticCatalog.professions) or {}) do
        recipesByProfession[professionID] = {}
        professionNames[professionID] = profession.name
        for recipeID, recipe in pairs(profession.recipes or {}) do
            local normalized = normalizeRecipe(recipe, professionID, profession.name, staticCatalog.sourceBuild)
            if normalized then
                local exactBuild = normalized.progressionSourceBuild == currentBuild() and
                    normalized.skillRequiredSource ~= "Classic fallback"
                if not exactBuild then
                    for _, key in ipairs({ "skillRequired", "orangeAt", "yellowAt", "greenAt", "grayAt" }) do
                        normalized[key] = nil
                    end
                end
                recipesByProfession[professionID][recipeID] = normalized
            end
        end
    end
    -- The in-game profession scan is the exact-build overlay. It updates
    -- character knowledge and replaces non-nil fields while preserving fields
    -- absent from that API response as unknown rather than inventing values.
    local stableSnapshots, aliasSnapshots = {}, {}
    for rawProfessionID, profession in pairs(snapshot.professions or {}) do
        if type(profession) == "table" and profession.complete == true and type(profession.recipes) == "table" then
            local rawID = tonumber(rawProfessionID)
            local stableID = canonicalProfessionID(rawID)
            if stableID then
                local destination = rawID == stableID and stableSnapshots or aliasSnapshots
                destination[stableID] = destination[stableID] or {}
                destination[stableID][#destination[stableID] + 1] = { rawID = rawID, profile = profession }
            end
        end
    end
    local function overlaySnapshots(groups, aliases)
        for professionID, profiles in pairs(groups) do
            local recipes = recipesByProfession[professionID] or {}
            recipesByProfession[professionID] = recipes
            for _, snapshotEntry in ipairs(profiles) do
                local profile = snapshotEntry.profile
                if not aliases or not stableSnapshots[professionID] then
                    scannedProfessionIDs[professionID] = true
                    professionNames[professionID] = profile.name or professionNames[professionID]
                    professionSkills[professionID] = {
                        skill = validPositiveInteger(profile.skill) and profile.skill or nil,
                        skillCap = validPositiveInteger(profile.skillCap) and profile.skillCap or nil,
                    }
                    for _, scannedRecipe in ipairs(profile.recipes) do
                        local normalized = normalizeRecipe(scannedRecipe, professionID, profile.name)
                        if normalized then
                            local existing = recipes[normalized.recipeID]
                            if existing then
                                local keepExactBuildThresholds = existing.progressionSourceBuild == currentBuild() and
                                    existing.skillRequiredSource ~= "Classic fallback"
                                for key, value in pairs(normalized) do existing[key] = value end
                                -- This client's learned state and present difficulty are
                                -- authoritative. Missing live thresholds may use the
                                -- exact-build Forever DBC catalogue, but never another
                                -- build or the explicitly marked Classic fallback.
                                for _, key in ipairs({ "learned", "canSkillUp", "relativeDifficulty" }) do
                                    if normalized[key] ~= nil then existing[key] = normalized[key] end
                                end
                                for _, key in ipairs({ "skillRequired", "orangeAt", "yellowAt", "greenAt", "grayAt" }) do
                                    if normalized[key] ~= nil then
                                        existing[key] = normalized[key]
                                    elseif not keepExactBuildThresholds then
                                        existing[key] = nil
                                    end
                                end
                            else
                                recipes[normalized.recipeID] = normalized
                            end
                        end
                    end
                end
            end
        end
    end
    -- Stable skill-line records always win over legacy enum-keyed snapshots.
    overlaySnapshots(stableSnapshots, false)
    overlaySnapshots(aliasSnapshots, true)
    for professionID, recipes in pairs(recipesByProfession) do
        local skillInfo = professionSkills[professionID] or {}
        local profession = { professionID = professionID, name = professionNames[professionID],
            skill = skillInfo.skill, skillCap = skillInfo.skillCap, complete = true, recipes = {} }
        index.professions[professionID] = profession
        for _, recipe in pairs(recipes) do
            if not recipe.professionName then recipe.professionName = profession.name end
            profession.recipes[#profession.recipes + 1] = recipe
            if recipe.outputItemID then
                local outputs = index.byOutput[recipe.outputItemID] or {}
                outputs[#outputs + 1] = recipe
                index.byOutput[recipe.outputItemID] = outputs
            end
            for _, reagent in ipairs(recipe.reagents or {}) do
                local uses = index.byReagent[reagent.itemID] or {}
                uses[#uses + 1] = { recipe = recipe, quantity = reagent.quantity, group = reagent.group }
                index.byReagent[reagent.itemID] = uses
            end
        end
    end
    if C_TradeSkillUI and type(C_TradeSkillUI.GetAllProfessionTradeSkillLines) == "function" then
        local ok, lines = pcall(C_TradeSkillUI.GetAllProfessionTradeSkillLines)
        if ok and type(lines) == "table" then
            for _, id in ipairs(lines) do
                local stableID = canonicalProfessionID(id)
                if stableID then expectedProfessionIDs[stableID] = true end
            end
        end
    end
    local scannedProfessions, expectedProfessions = 0, 0
    for _ in pairs(scannedProfessionIDs) do scannedProfessions = scannedProfessions + 1 end
    for _ in pairs(expectedProfessionIDs) do expectedProfessions = expectedProfessions + 1 end
    local staticBuildMatches = not staticCatalog or staticCatalog.sourceBuild == currentBuild()
    -- Character-scoped scans only establish completeness if every profession
    -- line is represented and the static catalogue (when present) matches the
    -- running client build. A nearby older dump is positive evidence only.
    index.catalogComplete = staticBuildMatches and expectedProfessions > 0 and scannedProfessions >= expectedProfessions

    for kind, byItem in pairs(NS.GetVerifiedDirectRecipeDemands and NS.GetVerifiedDirectRecipeDemands() or {}) do
        local destination = kind == "quest" and index.questObjectives or
            kind == "commission" and index.commissionRequests or index.crateRequests
        for itemID, relationships in pairs(byItem) do
            destination[itemID] = relationships
            addDemand(index.demands, itemID, kind)
        end
    end

    for professionID, profession in pairs(index.professions) do
        local neededItems, neededOutputs, queue, queued = {}, {}, {}, {}
        for _, recipe in ipairs(profession.recipes or {}) do
            if recipe.outputItemID and (recipe.canSkillUp or (recipe.relativeDifficulty and recipe.relativeDifficulty ~= "gray") or not recipe.learned) then
                if not queued[recipe.outputItemID] then
                    queued[recipe.outputItemID] = true
                    queue[#queue + 1] = recipe.outputItemID
                end
            end
        end
        local cursor = 1
        while cursor <= #queue do
            local outputID = queue[cursor]
            cursor = cursor + 1
            if not neededOutputs[outputID] then
                neededOutputs[outputID] = true
                for _, recipe in ipairs(index.byOutput[outputID] or {}) do
                    for _, reagent in ipairs(recipe.reagents or {}) do
                        neededItems[reagent.itemID] = true
                        if index.byOutput[reagent.itemID] and not queued[reagent.itemID] then
                            queued[reagent.itemID] = true
                            queue[#queue + 1] = reagent.itemID
                        end
                    end
                end
            end
        end
        index.progressionByProfession[professionID] = neededItems
    end

    -- If a crafted item is a verified quest, commission, or crate objective,
    -- its craftable components are also known uses. Missing graph edges never
    -- count as evidence that an item has no other use.
    local directByKind = { quest = index.questObjectives, commission = index.commissionRequests, crate = index.crateRequests }
    for kind, byItem in pairs(directByKind) do
        for targetID in pairs(byItem) do
            local queue, visited, cursor = { targetID }, { [targetID] = true }, 1
            while cursor <= #queue do
                local outputID = queue[cursor]
                cursor = cursor + 1
                for _, recipe in ipairs(index.byOutput[outputID] or {}) do
                    if recipe.outputStatus == "verified" then
                        for _, reagent in ipairs(recipe.reagents or {}) do
                            local id = reagent.itemID
                            if not visited[id] then
                                visited[id] = true
                                addDemand(index.demands, id, kind .. "_indirect")
                                local uses = index.indirectUses[id] or {}
                                index.indirectUses[id] = uses
                                uses[#uses + 1] = { kind = kind, productItemID = targetID }
                                if index.byOutput[id] then queue[#queue + 1] = id end
                            end
                        end
                    end
                end
            end
        end
    end
    INDEX_CACHE = index
    return index
end

function NS.InvalidateComponentUtilityIndex()
    INDEX_CACHE = nil
    tooltipInfoCache = {}
end

function NS.GetPracticedComponentUtilityProfessions()
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local indexes = { pcall(GetProfessions) }
    if not indexes[1] then return nil end
    local practiced = {}
    local complete, found = true, false
    for position, index in pairs(indexes) do
        if position ~= 1 then
            if type(index) == "number" then
                local values = { pcall(GetProfessionInfo, index) }
                local skillLine = values[1] and canonicalProfessionID(values[8])
                if validPositiveInteger(skillLine) then
                    practiced[skillLine] = true
                    found = true
                else
                    complete = false
                end
            else
                complete = false
            end
        end
    end
    return practiced, complete and found
end

function NS.MergeComponentOrangeRanges(recipes)
    local ranges = {}
    for _, recipe in ipairs(recipes or {}) do
        local first = recipe.orangeAt
        local nextColor = recipe.yellowAt
        if validPositiveInteger(first) and validPositiveInteger(nextColor) and nextColor > first then
            ranges[#ranges + 1] = { first = first, last = nextColor - 1 }
        end
    end
    table.sort(ranges, function(a, b)
        if a.first ~= b.first then return a.first < b.first end
        return a.last < b.last
    end)
    local merged = {}
    for _, range in ipairs(ranges) do
        local last = merged[#merged]
        if last and range.first <= last.last + 1 then
            last.last = math.max(last.last, range.last)
        else
            merged[#merged + 1] = { first = range.first, last = range.last }
        end
    end
    return merged
end

local recipeSkillBands = {
    { start = "orangeAt", finish = "yellowAt", color = "|cffff8040", text = "Vous fera progresser à coup sûr de %d à %d", detail = "Gain garanti" },
    { start = "yellowAt", finish = "greenAt", color = "|cffffff00", text = "Vous fera probablement progresser de %d à %d", detail = "Gain probable" },
    { start = "greenAt", finish = "grayAt", color = "|cff00ff00", text = "Peut vous faire progresser de %d à %d", detail = "Gain possible" },
    { start = "grayAt", color = "|cff808080", text = "Ne vous fera plus progresser", detail = "Aucun gain" },
}

local function skillRangeText(first, last)
    if not last then return tostring(first) .. "+" end
    return tostring(first) .. "–" .. tostring(last)
end

local function skillBandBounds(recipe, band)
    local first = recipe[band.start]
    local nextRank = band.finish and recipe[band.finish]
    if not validPositiveInteger(first) then return nil end
    if validPositiveInteger(nextRank) then return first, nextRank - 1 end
    return first
end

function NS.FormatComponentRecipeRanges(recipe)
    if type(recipe) ~= "table" then return "Progression inconnue" end
    local parts = {}
    for _, band in ipairs(recipeSkillBands) do
        local first, last = skillBandBounds(recipe, band)
        if first and (not last or last >= first) then
            parts[#parts + 1] = band.color .. skillRangeText(first, last) .. "|r"
        end
    end
    if #parts == 0 then return "Progression inconnue" end
    return table.concat(parts, "  ")
end

function NS.GetComponentRecipeSkillDetails(recipe)
    local lines = {}
    local build = currentBuild()
    if recipe and recipe.progressionSourceBuild and recipe.progressionSourceBuild ~= build then return lines end
    if recipe and recipe.skillRequiredSource == "Classic fallback" then return lines end
    for _, band in ipairs(recipeSkillBands) do
        local first, last = skillBandBounds(recipe, band)
        if first and (last and last >= first or not band.finish) then
            lines[#lines + 1] = band.color .. skillRangeText(first, last) .. " — " .. band.detail .. "|r"
        end
    end
    return lines
end

local function thresholdDifficulty(recipe, skill)
    local orange, yellow, green, gray = recipe.orangeAt, recipe.yellowAt, recipe.greenAt, recipe.grayAt
    if not (validPositiveInteger(orange) and validPositiveInteger(yellow) and
        validPositiveInteger(green) and validPositiveInteger(gray) and
        orange <= yellow and yellow <= green and green <= gray) then return nil end
    if skill >= gray then return "gray" end
    if skill >= green then return "green" end
    if skill >= yellow then return "yellow" end
    if skill >= orange then return "orange" end
    return nil
end

-- One decision is shared by the summary, recipe ordering, and detailed label.
-- A profession-rank ceiling is distinct from a recipe whose own threshold is gray.
function NS.EvaluateComponentRecipeProgression(recipe, skill, skillCap)
    if type(recipe) ~= "table" then return { status = "unknown" } end
    if recipe.learned == false then return { status = "unlearned" } end
    if recipe.learned ~= true or not validPositiveInteger(skill) then return { status = "unknown" } end
    local required = validPositiveInteger(recipe.skillRequired) and recipe.skillRequired or nil
    if required and skill < required then return { status = "inaccessible", required = required } end

    local exactDifficulty = thresholdDifficulty(recipe, skill)
    local difficulty = DIFFICULTY_ORDER[recipe.relativeDifficulty] and recipe.relativeDifficulty or exactDifficulty
    if not difficulty then return { status = "unknown" } end
    local capReached = validPositiveInteger(skillCap) and skill >= skillCap
    if difficulty == "gray" then return { status = "gray", difficulty = difficulty } end

    -- At the current rank ceiling a colored recipe can become useful again after
    -- training the next rank. Do not label it gray just because it cannot advance now.
    if capReached then return { status = "capped", difficulty = difficulty, skillCap = skillCap } end

    -- Forever exposes canSkillUp alongside per-recipe relativeDifficulty. It may
    -- remain true for trivial recipes, so it cannot override current difficulty.
    if recipe.canSkillUp == false then return { status = "unknown", difficulty = difficulty } end
    return { status = difficulty, difficulty = difficulty }
end

function NS.FormatComponentRecipeProgression(recipe, skill, professionName, skillCap)
    if not validPositiveInteger(skill) then
        local minimum = validPositiveInteger(recipe and recipe.skillRequired) and recipe.skillRequired or nil
        local gray = validPositiveInteger(recipe and recipe.grayAt) and recipe.grayAt or nil
        local first = recipe and recipe.orangeAt
        if gray and validPositiveInteger(first) then
            first = math.max(first, minimum or first)
            if first < gray then return skillRangeText(first, gray - 1) end
        end
        return ""
    end
    local evaluation = NS.EvaluateComponentRecipeProgression(recipe, skill, skillCap)
    local status = evaluation.status
    if status == "inaccessible" then
        return ("|cffff2020Requiert %d en %s|r"):format(evaluation.required,
            professionName or recipe.professionName or "métier")
    end
    if status == "capped" then return "|cffffcc66Plafond de compétence atteint|r" end
    if status == "unknown" or status == "unlearned" then return "|cffaaaaaaProgression indéterminée|r" end
    local bandIndex = status == "orange" and 1 or status == "yellow" and 2 or status == "green" and 3 or 4
    local band = recipeSkillBands[bandIndex]
    if status == "gray" then return band.color .. "Aucun gain|r" end
    local first, last = skillBandBounds(recipe, band)
    if first and last and skill >= first and skill <= last then
        -- State the current rank and next native threshold without promising a
        -- whole run of successful crafts.
        local nextLabel = bandIndex == 1 and "seuil jaune" or bandIndex == 2 and "seuil vert" or "seuil gris"
        return band.color .. band.detail .. " — rang actuel " .. tostring(skill) .. ", " .. nextLabel .. " " ..
            tostring(last + 1) .. "|r"
    end
    local short = status == "orange" and "Gain garanti" or status == "yellow" and "Gain probable" or "Gain possible"
    return band.color .. short .. "|r"
end

local POTENTIAL_PRIORITY = { orange = 1, yellow = 2, green = 3, capped = 4, gray = 5,
    inaccessible = 6, unknown = 7, unlearned = 8 }

function NS.ClassifyComponentRecipePotential(recipe, skill, skillCap)
    return NS.EvaluateComponentRecipeProgression(recipe, skill, skillCap).status
end

function NS.SortComponentRecipeUses(uses, skill, skillCap)
    local sorted = {}
    for _, use in ipairs(uses or {}) do sorted[#sorted + 1] = use end
    table.sort(sorted, function(a, b)
        local aRecipe, bRecipe = a.recipe or {}, b.recipe or {}
        local aPotential = NS.ClassifyComponentRecipePotential(aRecipe, skill, skillCap)
        local bPotential = NS.ClassifyComponentRecipePotential(bRecipe, skill, skillCap)
        local aPriority, bPriority = POTENTIAL_PRIORITY[aPotential] or 99, POTENTIAL_PRIORITY[bPotential] or 99
        if aPriority ~= bPriority then return aPriority < bPriority end
        local aAccessible = aRecipe.learned == true and (not aRecipe.skillRequired or not skill or aRecipe.skillRequired <= skill)
        local bAccessible = bRecipe.learned == true and (not bRecipe.skillRequired or not skill or bRecipe.skillRequired <= skill)
        if aAccessible ~= bAccessible then return aAccessible end
        local aQuantity, bQuantity = a.quantity or math.huge, b.quantity or math.huge
        if aQuantity ~= bQuantity then return aQuantity < bQuantity end
        return (aRecipe.recipeID or math.huge) < (bRecipe.recipeID or math.huge)
    end)
    return sorted
end

local PROFESSION_PROGRESS_PHRASE = {
    [129] = "en secourisme", [164] = "en forge", [165] = "en travail du cuir",
    [171] = "en alchimie", [182] = "en herboristerie", [185] = "en cuisine", [186] = "en minage",
    [197] = "en couture", [202] = "en ingénierie", [333] = "en enchantement",
    [356] = "en pêche", [393] = "en dépeçage",
}

function NS.GetComponentProfessionProgressSummary(uses, professionID, professionName, skill, skillCap)
    local phrase = PROFESSION_PROGRESS_PHRASE[professionID] or ("dans le métier " .. (professionName or "concerné"))
    local known, tiers, inaccessibleRequirements, unknownCouldChangeBest = 0, {}, {}, false
    for _, use in ipairs(uses or {}) do
        local recipe = use.recipe or {}
        local potential = NS.ClassifyComponentRecipePotential(recipe, skill, skillCap)
        if potential == "orange" or potential == "yellow" or potential == "green" or potential == "gray" or potential == "capped" then
            known = known + 1
            tiers[potential] = (tiers[potential] or 0) + 1
        elseif potential == "inaccessible" and validPositiveInteger(recipe.skillRequired) then
            inaccessibleRequirements[#inaccessibleRequirements + 1] = recipe.skillRequired
        elseif potential == "unknown" then
            unknownCouldChangeBest = true
        end
    end
    for _, tier in ipairs({ "orange", "yellow", "green", "capped", "gray" }) do
        if tiers[tier] then
            if unknownCouldChangeBest and tier ~= "orange" and tier ~= "capped" then
                return { tier = "unknown", text = "La progression ne peut pas être déterminée avec les recettes vérifiées.", verified = false }
            end
            if tier == "capped" then
                return { tier = "capped", text = ("Plafond de compétence atteint (%d). Progression bloquée jusqu’à l’apprentissage du rang supérieur %s.")
                    :format(skillCap, phrase), verified = true }
            end
            local sentence = tier == "orange" and "vous fera progresser à coup sûr" or
                tier == "yellow" and "vous fera probablement progresser" or
                tier == "green" and "peut encore vous faire progresser" or "ne vous fera plus progresser"
            if tier == "gray" then
                return { tier = tier, text = "Ce composant ne vous fera plus progresser " .. phrase .. ".", verified = true }
            end
            return { tier = tier, text = "Ce composant " .. sentence .. " " .. phrase .. ".", verified = true }
        end
    end
    if #inaccessibleRequirements > 0 then
        table.sort(inaccessibleRequirements)
        return { tier = "inaccessible", required = inaccessibleRequirements[1],
            text = ("Requiert %d en %s."):format(inaccessibleRequirements[1], professionName or "métier"), verified = true }
    end
    if known == 0 and not unknownCouldChangeBest then
        return { tier = "unknown", text = "Aucune recette apprise et accessible n’a été confirmée pour ce métier.", verified = false }
    end
    return { tier = "unknown", text = "La progression ne peut pas être déterminée avec les recettes vérifiées.", verified = false }
end

function NS.GetComponentUtilityInfo(itemID, context)
    if not validPositiveInteger(itemID) then return nil end
    local index = buildIndex()
    local uses = index.byReagent[itemID] or {}
    local professions, professionSeen = {}, {}
    local usefulForProgression, learnedUse, professionUse = false, false, false
    context = type(context) == "table" and context or {}
    if context.practicedProfessions == nil then
        context.practicedProfessions = NS.GetPracticedComponentUtilityProfessions()
    end
    for _, use in ipairs(uses) do
        local recipe = use.recipe
        local key = tostring(recipe.professionID)
        if not professionSeen[key] then
            professionSeen[key] = true
            professions[#professions + 1] = {
                id = recipe.professionID,
                name = recipe.professionName,
                icon = recipe.professionIcon,
            }
        end
        if recipe.learned then learnedUse = true end
        local practiced = context.practicedProfessions and context.practicedProfessions[recipe.professionID] == true
        if practiced then
            professionUse = true
            if recipe.canSkillUp or (recipe.relativeDifficulty and recipe.relativeDifficulty ~= "gray") or not recipe.learned then usefulForProgression = true end
        end
    end
    for professionID, practiced in pairs(context.practicedProfessions or {}) do
        if practiced and index.progressionByProfession[professionID] and index.progressionByProfession[professionID][itemID] then
            usefulForProgression, professionUse = true, true
            break
        end
    end
    table.sort(professions, function(a, b) return (a.name or "") < (b.name or "") end)
    local demand = index.demands[itemID] or {}
    local state = "indeterminate"
    local identifiedDemand = next(demand) ~= nil
    if usefulForProgression or identifiedDemand then
        state = "useful"
    elseif index.catalogComplete and context.questCoverageComplete == true and
        context.commissionCoverageComplete == true and context.crateCoverageComplete == true and
        context.transmogCoverageComplete == true and context.indirectCoverageComplete == true and
        context.auctionSellable == true and context.questNeed == false and
        context.commissionNeed == false and context.crateNeed == false and
        context.uncollectedAppearance == false then
        state = "no_remaining_use_identified"
    end
    return {
        itemID = itemID,
        state = state,
        professions = professions,
        recipes = uses,
        demands = demand,
        questObjectives = index.questObjectives[itemID] or {},
        commissionRequests = index.commissionRequests[itemID] or {},
        crateRequests = index.crateRequests[itemID] or {},
        indirectUses = index.indirectUses[itemID] or {},
        learnedUse = learnedUse,
        professionUse = professionUse,
        usefulForProgression = usefulForProgression,
        identifiedDemand = identifiedDemand,
        catalogComplete = index.catalogComplete,
        catalogSourceBuild = index.catalogSourceBuild,
        stale = NS.GetComponentUtilitySnapshot().stale,
        canRecommendAuction = state == "no_remaining_use_identified",
        reason = state == "useful" and "Une recette ou une demande connue utilise cet objet." or
            state == "no_remaining_use_identified" and "Aucune recette ni demande connue ne requiert cet objet après l’analyse complète." or
            "Les données disponibles ne permettent pas de conclure.",
    }
end

function NS.GetComponentUtilityTooltipInfo(itemID)
    if not validPositiveInteger(itemID) then return nil end
    local index = buildIndex()
    local cached = tooltipInfoCache[itemID]
    if cached and cached.index == index then return cached.info end
    local professions, seen = {}, {}
    for _, use in ipairs(index.byReagent[itemID] or {}) do
        local recipe = use.recipe
        local id = recipe.professionID
        if id and not seen[id] then
            seen[id] = true
            professions[#professions + 1] = { id = id, name = recipe.professionName, icon = recipe.professionIcon }
        end
    end
    table.sort(professions, function(a, b) return (a.name or "") < (b.name or "") end)
    local info = { professions = professions, demands = index.demands[itemID] or {},
        questObjectives = index.questObjectives[itemID] or {} }
    tooltipInfoCache[itemID] = { index = index, info = info }
    return info
end

function NS.GetComponentUtilityScanStatus()
    local snapshot = NS.GetComponentUtilitySnapshot()
    local seen, seenRecipes, recipes, learnedRecipes = {}, {}, 0, 0
    for rawID, profession in pairs(snapshot.professions or {}) do
        if profession.complete then
            local stableID = canonicalProfessionID(rawID)
            if stableID and not seen[stableID] then seen[stableID] = true end
            for _, recipe in ipairs(profession.recipes or {}) do
                if stableID and validPositiveInteger(recipe.recipeID) then
                    local key = tostring(stableID) .. ":" .. tostring(recipe.recipeID)
                    if not seenRecipes[key] then
                        seenRecipes[key] = true
                        recipes = recipes + 1
                        if recipe.learned == true then learnedRecipes = learnedRecipes + 1 end
                    end
                end
            end
        end
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    return { professions = count, recipes = recipes, learnedRecipes = learnedRecipes,
        build = snapshot.build, stale = snapshot.stale }
end
