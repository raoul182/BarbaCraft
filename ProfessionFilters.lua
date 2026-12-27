local _, NS = ...

local DATA_VERSION = 1
local applying = false
local activeKey
local hooksInstalled = false

local function ensureStore()
    if type(BarbaCraftDB) ~= "table" then BarbaCraftDB = {} end
    local store = BarbaCraftDB.professionFilterPreferences
    if type(store) ~= "table" then
        store = { version = DATA_VERSION, byContext = {} }
        BarbaCraftDB.professionFilterPreferences = store
    end
    if type(store.byContext) ~= "table" then store.byContext = {} end
    -- Older or malformed preference entries are ignored, never rewritten into
    -- defaults. This keeps native Blizzard preferences and unknown fields safe.
    store.version = DATA_VERSION
    return store
end

function NS.GetProfessionFilterContextKey(professionID, skillLineID, tabID)
    if type(professionID) ~= "number" or professionID <= 0 then return nil end
    if type(skillLineID) ~= "number" or skillLineID <= 0 then skillLineID = 0 end
    if type(tabID) ~= "number" and type(tabID) ~= "string" then tabID = "recipes" end
    return tostring(professionID) .. ":" .. tostring(skillLineID) .. ":" .. tostring(tabID)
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

function NS.NormalizeLearnedFilterState(learned, unlearned)
    return {
        showLearned = learned == true,
        showUnlearned = unlearned == true,
    }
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
    local store = ensureStore()
    store.byContext[key] = NS.NormalizeLearnedFilterState(learned, unlearned)
    return true
end

local function currentState()
    if not C_TradeSkillUI then return nil end
    if type(C_TradeSkillUI.GetShowLearned) ~= "function" or type(C_TradeSkillUI.GetShowUnlearned) ~= "function" then return nil end
    local okLearned, learned = pcall(C_TradeSkillUI.GetShowLearned)
    local okUnlearned, unlearned = pcall(C_TradeSkillUI.GetShowUnlearned)
    if not okLearned or not okUnlearned or type(learned) ~= "boolean" or type(unlearned) ~= "boolean" then return nil end
    return { showLearned = learned, showUnlearned = unlearned }
end

local function capture()
    if applying then return false end
    local key = contextKey()
    local value = currentState()
    if not key or not value then return false end
    local store = ensureStore()
    store.byContext[key] = value
    activeKey = key
    return true
end

local function applyForCurrentContext()
    local key = contextKey()
    if not key or key == activeKey then return false end
    activeKey = key
    local saved = NS.GetSavedProfessionFilter(key)
    if not saved or not C_TradeSkillUI or type(C_TradeSkillUI.SetShowLearned) ~= "function" or
        type(C_TradeSkillUI.SetShowUnlearned) ~= "function" then return false end
    applying = true
    local ok = pcall(function()
        C_TradeSkillUI.SetShowLearned(saved.showLearned)
        C_TradeSkillUI.SetShowUnlearned(saved.showUnlearned)
    end)
    applying = false
    return ok
end

local function deferApply()
    local function run() applyForCurrentContext() end
    if C_Timer and type(C_Timer.After) == "function" then C_Timer.After(0, run) else run() end
end

local function installHooks()
    if hooksInstalled or not C_TradeSkillUI or type(hooksecurefunc) ~= "function" then return false end
    local installed = 0
    for _, method in ipairs({ "SetShowLearned", "SetShowUnlearned" }) do
        if type(C_TradeSkillUI[method]) == "function" then
            local ok = pcall(hooksecurefunc, C_TradeSkillUI, method, function() capture() end)
            if ok then installed = installed + 1 end
        end
    end
    hooksInstalled = installed == 2
    return hooksInstalled
end

local driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("TRADE_SKILL_SHOW")
driver:RegisterEvent("SKILL_LINES_CHANGED")
driver:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
driver:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then installHooks() end
    -- Only restore after the native profession context has changed. Existing
    -- filter setters remain the sole means of changing the native recipe list.
    if event == "TRADE_SKILL_SHOW" or event == "SKILL_LINES_CHANGED" then
        activeKey = nil
        deferApply()
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        if not activeKey then deferApply() end
    end
end)

if EventRegistry and type(EventRegistry.RegisterCallback) == "function" then
    EventRegistry:RegisterCallback("Professions.ProfessionSelected", function()
        activeKey = nil
        deferApply()
    end, NS)
    EventRegistry:RegisterCallback("ProfessionsFrame.TabSet", function()
        activeKey = nil
        deferApply()
    end, NS)
end
