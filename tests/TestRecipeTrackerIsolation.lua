local namespace = {}
local frames, timers, objectiveAccess = {}, {}, {}
local protectedNames = {
    ObjectiveTrackerFrame = true, ProfessionsRecipeTracker = true,
    ObjectiveTrackerContainerMixin = true, ObjectiveTrackerModuleMixin = true,
    EditModeManagerFrame = true,
}
setmetatable(_G, { __index = function(_, key)
    if protectedNames[key] then objectiveAccess[#objectiveAccess + 1] = key end
end })
hooksecurefunc = function() error("tracking recipes must not install a Blizzard hook") end
UIParent = {}
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
local function flush()
    local queued = timers
    timers = {}
    for _, callback in ipairs(queued) do callback() end
end

local function createRegion()
    local region = { events = {}, scripts = {} }
    for _, noop in ipairs({ "SetPoint", "SetClampedToScreen", "SetAllPoints", "SetColorTexture", "EnableMouseWheel",
        "SetJustifyH", "SetWordWrap", "UpdateScrollChildRect" }) do region[noop] = function() end end
    function region:RegisterEvent(event) self.events[event] = true end
    function region:SetScript(script, callback) self.scripts[script] = callback end
    function region:SetSize(width, height) self.width, self.height = width, height end
    function region:SetWidth(width) self.width = width end
    function region:SetHeight(height) self.height = height end
    function region:SetText(text) self.text = text end
    function region:GetVerticalScroll() return self.offset or 0 end
    function region:GetVerticalScrollRange() return 0 end
    function region:SetVerticalScroll(offset) self.offset = offset end
    function region:GetStringHeight() return 12 end
    function region:Show() self.shown = true end
    function region:Hide() self.shown = false end
    function region:SetScrollChild(child) self.scrollChild = child end
    function region:CreateTexture() return createRegion() end
    function region:CreateFontString()
        self.label = createRegion()
        return self.label
    end
    return region
end
CreateFrame = function(_, _, parent)
    local region = createRegion()
    region.parent = parent
    frames[#frames + 1] = region
    return region
end

local tracked, bank, itemName = {}, { [2592] = 4 }
local loads = 0
Enum = { CraftingReagentType = { Basic = 1 }, TradeskillSlotDataType = { Reagent = 2 } }
C_TradeSkillUI = {
    GetRecipesTracked = function(recraft) assert(recraft == false); return tracked end,
    GetRecipeInfo = function() return { name = "Bandage" } end,
    GetRecipeSchematic = function(id)
        return { reagentSlotSchematics = { {
            required = true, quantityRequired = 2, reagentType = id == 10 and 1 or 3,
            dataSlotType = 2, reagents = { { itemID = 2592 } },
        } } }
    end,
}
C_Item = {
    GetItemNameByID = function(id) assert(id == 2592); return itemName end,
    RequestLoadItemDataByID = function(id) assert(id == 2592); loads = loads + 1 end,
}
namespace.GetCarriedItemCounts = function() return { [2592] = 2 } end
namespace.GetVerifiedBankItemCounts = function() return bank end
assert(loadfile("Recipes.lua"))("BarbaCraft", namespace)
assert(loadfile("RecipeSources.lua"))("BarbaCraft", namespace)
assert(loadfile("Core.lua"))("BarbaCraft", namespace)
assert(loadfile("RecipeRows.lua"))("BarbaCraft", namespace)
assert(loadfile("RecipeTracker.lua"))("BarbaCraft", namespace)

ProfessionsFrame = {
    IsVisible = function() return false end,
    CraftingPage = { RecipeList = { ScrollBox = {
        ForEachFrame = function() error("a hidden profession window must not have its rows refreshed") end,
    } } },
}
local core, tracker = frames[1], frames[2]
local function fire(driver, event, ...)
    assert(driver.events[event], event)
    driver.scripts.OnEvent(driver, event, ...)
end
fire(core, "ADDON_LOADED", "Blizzard_ObjectiveTracker")
fire(core, "PLAYER_LOGIN")
fire(core, "QUEST_LOG_UPDATE")
fire(core, "PLAYER_LEVEL_UP")
fire(core, "BAG_UPDATE_DELAYED")
flush()
assert(#objectiveAccess == 0, "quest, level and bag updates must not access the native objective tracker")
assert(#frames == 2, "with nothing tracked no panel is created")

tracked = { 10, 11 }
fire(tracker, "TRACKED_RECIPE_UPDATE", 10, true)
flush()
local panel, scroll = frames[3], frames[4]
local label = scroll.scrollChild.label
assert(panel.parent == UIParent and panel.shown, "the additional display has its own UIParent frame")
assert(label.text == "Bandage [1] (3)\n  Objet 2592  6/2" and loads == 1, "verified stocks and validated recipe plans are retained")

itemName = "Étoffe de laine"
fire(tracker, "GET_ITEM_INFO_RECEIVED", 2592, true)
flush()
assert(label.text:find(itemName, 1, true))
bank = nil
namespace.RequestRowRefresh(false)
flush()
assert(label.text == "Bandage [1]\n  Étoffe de laine  2/2", "invalidated bank stocks no longer contribute")
namespace.GetVendorSupply = function() return { stock = "unlimited" } end
namespace.RequestRowRefresh(false)
flush()
assert(label.text == "Bandage [1] (∞)\n  Étoffe de laine  2/2", "catalogued unlimited vendor supplies still count toward crafts")
tracked = {}
fire(tracker, "TRACKED_RECIPE_UPDATE", 10, false)
flush()
assert(not panel.shown and #objectiveAccess == 0, "untracking hides the panel without accessing the native tracker")
print("TestRecipeTrackerIsolation.lua: all assertions passed")
