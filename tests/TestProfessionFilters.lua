local namespace = {}
local state = { learned = true, unlearned = false }
local hooks, timers = {}, {}
local driver
function CreateFrame()
    driver = {}
    function driver:RegisterEvent() end
    function driver:SetScript(_, callback) self.callback = callback end
    return driver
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
function hooksecurefunc(object, method, callback) assert(object[method]); hooks[method] = callback end
Professions = {
    GetProfessionInfo = function() return ProfessionsFrame.professionInfo end,
    SetupFilterMenu = function() end,
    SetDefaultFilters = function() state.learned, state.unlearned = true, true end,
    GenerateCraftingDataProvider = function()
        -- Forever's Camelot override resets this before returning its provider.
        state.unlearned = false
        return {}
    end,
}
GetLocale = function() return "frFR" end
MenuResponse = { Refresh = "refresh" }
PROFESSION_RECIPES_SHOW_LEARNED = "Afficher les techniques connues"
PROFESSION_RECIPES_SHOW_UNLEARNED = "Afficher les techniques non apprises"
ProfessionsFrame = {
    professionInfo = { professionID = 165 }, selectedSkillLine = 16501,
    GetTab = function() return 1 end,
}
BarbaCraftDB = { unrelated = { preserved = true } }

assert(loadfile("ProfessionFilters.lua"))("BarbaCraft", namespace)
driver.callback(driver, "PLAYER_LOGIN")
driver.callback(driver, "TRADE_SKILL_SHOW")
flush()
assert(type(hooks.SetupFilterMenu) == "function" and type(hooks.SetDefaultFilters) == "function" and
    type(hooks.GenerateCraftingDataProvider) == "function",
    "post-hooks attach to the final Forever menu, reset, and Camelot provider functions")

local boxes = {}
hooks.SetupFilterMenu(Professions, {
    SetTag = function() end,
    CreateCheckbox = function(_, label, isChecked, setChecked)
        boxes[#boxes + 1] = { label = label, isChecked = isChecked, setChecked = setChecked }
    end,
})
assert(#boxes == 2 and boxes[1].label == "Patrons connus" and boxes[2].label == "Patrons non appris",
    "the Camelot-native Filter menu receives profession-specific French learned checkboxes")
assert(boxes[1].isChecked() == true and boxes[2].isChecked() == true,
    "native checkbox state is read from the same C_TradeSkillUI filters used for the recipe list")

local leather = namespace.GetProfessionFilterContextKey(165, 16501, 1)
assert(namespace.GetSavedProfessionFilter(leather).showLearned == true and
    namespace.GetSavedProfessionFilter(leather).showUnlearned == true,
    "first use defaults both learned and unlearned recipes to visible")
assert(boxes[1].setChecked() == "refresh", "checkbox changes refresh the native recipe list")
assert(namespace.GetSavedProfessionFilter(leather).showLearned == false and
    namespace.GetSavedProfessionFilter(leather).showUnlearned == true,
    "a checkbox change is persisted in the active character/profession/tab key")

local cooking = namespace.GetProfessionFilterContextKey(185, 18501, 1)
ProfessionsFrame.professionInfo = { professionID = 185 }
ProfessionsFrame.selectedSkillLine = 18501
driver.callback(driver, "TRADE_SKILL_SHOW")
flush()
assert(state.learned == true and state.unlearned == true and namespace.GetSavedProfessionFilter(cooking).showLearned == true,
    "another profession gets independent first-use defaults")

ProfessionsFrame.professionInfo = { professionID = 165 }
ProfessionsFrame.selectedSkillLine = 16501
driver.callback(driver, "TRADE_SKILL_SHOW")
flush()
assert(state.learned == false and state.unlearned == true,
    "returning to a profession restores its separately saved state")
Professions.GenerateCraftingDataProvider()
hooks.GenerateCraftingDataProvider()
flush()
assert(state.unlearned == true and namespace.GetSavedProfessionFilter(leather).showUnlearned == true,
    "the Forever provider reset is repaired after list construction and never overwrites saved intent")

Professions.SetDefaultFilters()
hooks.SetDefaultFilters()
flush()
assert(namespace.GetSavedProfessionFilter(leather).showLearned == true and
    namespace.GetSavedProfessionFilter(leather).showUnlearned == true,
    "Blizzard Reset Filters records the same defaults and preserves other SavedVariables")
assert(BarbaCraftDB.unrelated.preserved == true, "existing BarbaCraft SavedVariables are preserved")
assert(namespace.SaveProfessionFilter("campfire:recipes", false, true), "campfire filter state is saved independently")
assert(namespace.GetSavedProfessionFilter("campfire:recipes").showLearned == false and
    namespace.GetSavedProfessionFilter("campfire:recipes").showUnlearned == true,
    "campfire filters persist independently from profession contexts")

print("TestProfessionFilters.lua: all assertions passed")
