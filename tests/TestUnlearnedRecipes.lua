local namespace = {}
local state = { learned = true, unlearned = false }
local hooks, timers, eventFrame = {}, {}, nil

function CreateFrame()
    local frame = {}
    function frame:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
    function frame:SetScript(_, callback) self.callback = callback end
    eventFrame = frame
    return frame
end
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
local function flush()
    local work = timers
    timers = {}
    for _, callback in ipairs(work) do callback() end
end
C_TradeSkillUI = {
    GetShowLearned = function() return state.learned end,
    GetShowUnlearned = function() return state.unlearned end,
    SetShowLearned = function(value) state.learned = value end,
    SetShowUnlearned = function(value) state.unlearned = value end,
}
function hooksecurefunc(object, method, callback)
    assert(type(object[method]) == "function")
    hooks[method] = callback
end
Professions = {
    SetupFilterMenu = function() end,
    SetDefaultFilters = function() state.learned, state.unlearned = true, false end,
    GenerateCraftingDataProvider = function()
        -- Forever's Camelot wrapper resets this flag after making its provider.
        state.unlearned = false
        return { native = true }
    end,
}
BarbaCraftDB = { unrelated = { preserved = true }, professionFilterPreferences = { old = "kept but inert" } }

assert(loadfile("UnlearnedRecipes.lua"))("BarbaCraft", namespace)
eventFrame.callback(eventFrame, "PLAYER_LOGIN")
assert(hooks.GenerateCraftingDataProvider and not hooks.SetupFilterMenu and not hooks.SetDefaultFilters,
    "only the native recipe-provider lifecycle is hooked; Blizzard filter UI and reset remain untouched")
assert(eventFrame.events.TRADE_SKILL_SHOW and eventFrame.events.TRADE_SKILL_LIST_UPDATE and eventFrame.events.SKILL_LINES_CHANGED,
    "the native profession lifecycle rechecks visibility after profession and list changes")

local provider = Professions.GenerateCraftingDataProvider()
hooks.GenerateCraftingDataProvider()
assert(provider.native and state.unlearned == false, "the native provider remains the one that supplies recipe rows")
flush()
assert(state.unlearned == true and state.learned == true,
    "the Camelot reset is repaired after native list construction without changing learned recipes")

state.learned = false
Professions.GenerateCraftingDataProvider()
hooks.GenerateCraftingDataProvider()
flush()
assert(state.learned == false and state.unlearned == true,
    "other native learned-filter state is not overwritten by BarbaCraft")
state.unlearned = false
eventFrame.callback(eventFrame, "TRADE_SKILL_LIST_UPDATE")
flush()
assert(state.unlearned == true and state.learned == false,
    "unlearned techniques return after a native provider refresh without custom filter preferences")
assert(namespace.GetSavedProfessionFilter == nil and BarbaCraftDB.unrelated.preserved and
    BarbaCraftDB.professionFilterPreferences.old == "kept but inert",
    "the former learning-filter preference store is not read, mutated, or discarded")

print("TestUnlearnedRecipes.lua: all assertions passed")
