local namespace = {}
local state = { learned = true, unlearned = true }
local hooks = {}
local driver
function CreateFrame()
    driver = {}
    function driver:RegisterEvent() end
    function driver:SetScript(_, callback) self.callback = callback end
    return driver
end
C_TradeSkillUI = {
    GetShowLearned = function() return state.learned end,
    GetShowUnlearned = function() return state.unlearned end,
    SetShowLearned = function(value) state.learned = value end,
    SetShowUnlearned = function(value) state.unlearned = value end,
}
function hooksecurefunc(object, method, callback) hooks[method] = callback end
ProfessionsFrame = {
    professionInfo = { professionID = 165 }, selectedSkillLine = 16501,
    GetTab = function() return 1 end,
}
BarbaCraftDB = {}

assert(loadfile("ProfessionFilters.lua"))("BarbaCraft", namespace)
driver.callback(driver, "PLAYER_LOGIN")
assert(type(hooks.SetShowLearned) == "function" and type(hooks.SetShowUnlearned) == "function",
    "native Forever learned/unlearned setters are observed with post-hooks")
local leather = namespace.GetProfessionFilterContextKey(165, 16501, 1)
assert(leather == "165:16501:1", "filter keys use stable profession, skill-line and native-tab IDs")
state.learned, state.unlearned = false, true
hooks.SetShowLearned()
assert(namespace.GetSavedProfessionFilter(leather).showLearned == false and
    namespace.GetSavedProfessionFilter(leather).showUnlearned == true,
    "explicit native filter changes are stored independently for their profession/tab")
local cooking = namespace.GetProfessionFilterContextKey(185, 18501, 1)
assert(namespace.GetSavedProfessionFilter(cooking) == nil,
    "one profession's filters do not create or overwrite another profession's preferences")
local default = namespace.NormalizeLearnedFilterState(nil, true)
assert(default.showLearned == false and default.showUnlearned == true,
    "non-boolean or unavailable states are not upgraded to learned")
assert(namespace.GetSavedProfessionFilter("missing") == nil,
    "missing preferences stay absent so the native both-visible default remains authoritative")
assert(namespace.SaveProfessionFilter("campfire:recipes", false, true), "campfire filter state is saved in BarbaCraftDB")
assert(namespace.GetSavedProfessionFilter("campfire:recipes").showLearned == false and
    namespace.GetSavedProfessionFilter("campfire:recipes").showUnlearned == true,
    "explicit false values survive preference storage for the independent campfire tab")
assert(namespace.SaveProfessionFilter("campfire:recipes", false, true), "campfire filter state is saved in BarbaCraftDB")
assert(namespace.GetSavedProfessionFilter("campfire:recipes").showLearned == false and
    namespace.GetSavedProfessionFilter("campfire:recipes").showUnlearned == true,
    "explicit false values survive preference storage for the independent campfire tab")

print("TestProfessionFilters.lua: all assertions passed")
