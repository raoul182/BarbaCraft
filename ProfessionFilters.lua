local _, NS = ...

local DATA_VERSION = 2
local applying = false
local hooksInstalled = false
local activeKey

local frenchFilterTerms = {
    [164] = { "Plans connus", "Plans non appris" },
    [165] = { "Patrons connus", "Patrons non appris" },
    [197] = { "Patrons connus", "Patrons non appris" },
    [202] = { "Schémas connus", "Schémas non appris" },
    [333] = { "Formules connues", "Formules non apprises" },
    [171] = { "Recettes connues", "Recettes non apprises" },
    [185] = { "Recettes connues", "Recettes non apprises" },
}

local function ensureStore()
    if type(BarbaCraftDB) ~= "table" then BarbaCraftDB = {} end
    local store = BarbaCraftDB.professionFilterPreferences
    if type(store) ~= "table" then
        store = { version = DATA_VERSION, byContext = {} }
        BarbaCraftDB.professionFilterPreferences = store
    end
    if type(store.byContext) ~= "table" then store.byContext = {} end
    store.version = DATA_VERSION
    return store
end

function NS.GetProfessionFilterContextKey(professionID, skillLineID, tabID)
    if type(professionID) ~= "number" or professionID <= 0 then return nil end
    if type(skillLineID) ~= "number" or skillLineID <= 0 then skillLineID = 0 end
    if type(tabID) ~= "number" and type(tabID) ~= "string" then tabID = "recipes" end
    return tostring(professionID) .. ":" .. tostring(skillLineID) .. ":" .. tostring(tabID)
end

function NS.NormalizeLearnedFilterState(learned, unlearned)
    return { showLearned = learned == true, showUnlearned = unlearned == true }
end

function NS.GetSavedProfessionFilter(key)
    if type(key) ~= "string" then return nil end
    local store = type(BarbaCraftDB) == "table" and BarbaCraftDB.professionFilterPreferences
    local value = type(store) == "table" and type(store.byContext) == "table" and store.byContext[key]
    if type(value) ~= "table" or type(value.showLearned) ~= "boolean" or type(value.showUnlearned) ~= "boolean" then
        return nil
    end
    return { showLearned = value.showLearned, showUnlearned = value.showUnlearned }
end

function NS.SaveProfessionFilter(key, learned, unlearned)
    if type(key) ~= "string" then return false end
    ensureStore().byContext[key] = NS.NormalizeLearnedFilterState(learned, unlearned)
    return true
end

local function contextKey(frame)
    frame = frame or ProfessionsFrame
    local info = frame and frame.professionInfo
    if type(info) ~= "table" then return nil end
    local skillLineID = frame.selectedSkillLine
    if C_TradeSkillUI and type(C_TradeSkillUI.GetProfessionChildSkillLineID) == "function" then
        local ok, value = pcall(C_TradeSkillUI.GetProfessionChildSkillLineID)
        if ok and type(value) == "number" and value > 0 then skillLineID = value end
    end
    local tabID = "recipes"
    if type(frame.GetTab) == "function" then
        local ok, value = pcall(frame.GetTab, frame)
        if ok and type(value) == "number" then tabID = value end
    end
    return NS.GetProfessionFilterContextKey(info.professionID, skillLineID, tabID)
end

local function readState()
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetShowLearned) ~= "function" or
        type(C_TradeSkillUI.GetShowUnlearned) ~= "function" then return nil end
    local ok1, learned = pcall(C_TradeSkillUI.GetShowLearned)
    local ok2, unlearned = pcall(C_TradeSkillUI.GetShowUnlearned)
    if not ok1 or not ok2 or type(learned) ~= "boolean" or type(unlearned) ~= "boolean" then return nil end
    return { showLearned = learned, showUnlearned = unlearned }
end

local function applyForCurrentContext(force)
    if applying then return false end
    local key = contextKey()
    if not key then return false end
    local saved = NS.GetSavedProfessionFilter(key)
    if not saved then
        saved = { showLearned = true, showUnlearned = true }
        NS.SaveProfessionFilter(key, true, true)
    end
    local current = readState()
    activeKey = key
    if not force and current and current.showLearned == saved.showLearned and
        current.showUnlearned == saved.showUnlearned then return false end
    if not C_TradeSkillUI or type(C_TradeSkillUI.SetShowLearned) ~= "function" or
        type(C_TradeSkillUI.SetShowUnlearned) ~= "function" then return false end
    applying = true
    local ok = pcall(function()
        C_TradeSkillUI.SetShowLearned(saved.showLearned)
        C_TradeSkillUI.SetShowUnlearned(saved.showUnlearned)
    end)
    applying = false
    return ok
end

local function deferApply(force)
    local callback = function() applyForCurrentContext(force) end
    if C_Timer and type(C_Timer.After) == "function" then C_Timer.After(0, callback) else callback() end
end

local function labelsForCurrentProfession()
    local info = Professions and type(Professions.GetProfessionInfo) == "function" and Professions.GetProfessionInfo()
    local professionID = type(info) == "table" and info.professionID or
        (ProfessionsFrame and ProfessionsFrame.professionInfo and ProfessionsFrame.professionInfo.professionID)
    if GetLocale and GetLocale() == "frFR" and frenchFilterTerms[professionID] then
        return frenchFilterTerms[professionID][1], frenchFilterTerms[professionID][2]
    end
    return PROFESSION_RECIPES_SHOW_LEARNED or "Show learned", PROFESSION_RECIPES_SHOW_UNLEARNED or "Show unlearned"
end

local function setExplicitFilter(which, value)
    local key = contextKey()
    if not key or not C_TradeSkillUI then return end
    local state = readState() or { showLearned = true, showUnlearned = true }
    state[which] = value == true
    NS.SaveProfessionFilter(key, state.showLearned, state.showUnlearned)
    activeKey = key
    applying = true
    local setter = which == "showLearned" and C_TradeSkillUI.SetShowLearned or C_TradeSkillUI.SetShowUnlearned
    if type(setter) == "function" then pcall(setter, value == true) end
    applying = false
end

function NS.AddProfessionLearnedFilters(rootDescription)
    if not rootDescription or type(rootDescription.CreateCheckbox) ~= "function" or not C_TradeSkillUI then return false end
    local learnedLabel, unlearnedLabel = labelsForCurrentProfession()
    rootDescription:CreateCheckbox(learnedLabel,
        function() return C_TradeSkillUI.GetShowLearned() end,
        function() setExplicitFilter("showLearned", not C_TradeSkillUI.GetShowLearned()); return MenuResponse and MenuResponse.Refresh end)
    rootDescription:CreateCheckbox(unlearnedLabel,
        function() return C_TradeSkillUI.GetShowUnlearned() end,
        function() setExplicitFilter("showUnlearned", not C_TradeSkillUI.GetShowUnlearned()); return MenuResponse and MenuResponse.Refresh end)
    return true
end

local function installHooks()
    if hooksInstalled or type(hooksecurefunc) ~= "function" or not Professions then return false end
    local menuHooked = type(Professions.SetupFilterMenu) == "function" and pcall(hooksecurefunc, Professions, "SetupFilterMenu",
        function(_, rootDescription) NS.AddProfessionLearnedFilters(rootDescription) end)
    local resetHooked = type(Professions.SetDefaultFilters) == "function" and pcall(hooksecurefunc, Professions, "SetDefaultFilters",
        function()
            local key = contextKey()
            if key then NS.SaveProfessionFilter(key, true, true) end
            deferApply(true)
        end)
    local providerHooked = type(Professions.GenerateCraftingDataProvider) == "function" and
        pcall(hooksecurefunc, Professions, "GenerateCraftingDataProvider", function() deferApply(true) end)
    hooksInstalled = menuHooked == true and resetHooked == true and providerHooked == true
    return hooksInstalled
end

local driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("TRADE_SKILL_SHOW")
driver:RegisterEvent("SKILL_LINES_CHANGED")
driver:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
driver:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then installHooks() end
    if event == "TRADE_SKILL_SHOW" or event == "SKILL_LINES_CHANGED" then
        activeKey = nil
        deferApply(false)
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        deferApply(true)
    end
end)

if EventRegistry and type(EventRegistry.RegisterCallback) == "function" then
    EventRegistry:RegisterCallback("Professions.ProfessionSelected", function()
        activeKey = nil
        deferApply(false)
    end, NS)
    EventRegistry:RegisterCallback("ProfessionsFrame.TabSet", function()
        activeKey = nil
        deferApply(false)
    end, NS)
end
