local namespace = {}
local callbacks = {}
local createdFrames = {}

local function newFrame(template)
    local frame = { points = {}, shown = false, template = template }
    function frame:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts = self.scripts or {}; self.scripts[name] = callback end
    function frame:ClearAllPoints() self.points = {} end
    function frame:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:IsShown() return self.shown end
    function frame:SetParent(value) self.parent = value end
    function frame:SetTexture(value) self.texture = value end
    function frame:ClearAllPoints() self.points = {} end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:SetTexCoord() end
    function frame:SetChecked(value) self.checked = value end
    if template == "ProfessionsFrameRightTabTemplate" then
        frame.Icon = newFrame()
    end
    createdFrames[#createdFrames + 1] = frame
    return frame
end

CreateFrame = function(_, _, _, template) return newFrame(template) end
EventRegistry = {
    RegisterCallback = function(_, event, callback, owner)
        callbacks[event] = { callback = callback, owner = owner }
    end,
}
hooksecurefunc = function(target, method, callback)
    target.__postHook = callback
end
TRADE_SKILL_TITLE = "Professions"
TRADE_SKILLS = "Professions"
UnitFactionGroup = function(unit) assert(unit == "player"); return "Alliance" end
C_Item = { GetItemIconByID = function(itemID) return "faction-tabard-" .. itemID end }
C_TradeSkillUI = { GetTradeSkillTexture = function(id) return "profession-icon-" .. tostring(id) end }
namespace.MerchantReputationView = {
    shown = false,
    Create = function(frame) return frame.CraftingPage end,
    SetTabButton = function(self, button) self.tabButton = button end,
    SetEntries = function(self, entries) self.entries = entries end,
    IsShown = function(self) return self.shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
}
namespace.GetCarriedItemCounts = function() return {} end
namespace.GetVerifiedBankItemCounts = function() return nil end
namespace.GetMerchantReputationRecords = function() return {} end
namespace.EvaluateMerchantDelivery = function() return { state = "unknown" } end

assert(loadfile("MerchantReputation.lua"))("BarbaCraft", namespace)
assert(callbacks["ProfessionsFrame.Show"], "the profession window lifecycle is observed directly")
assert(callbacks["Professions.ProfessionSelected"], "profession selection refreshes the custom tab anchor")

local professionTabs = {}
for index = 1, 5 do
    professionTabs[index] = {
        shown = true, IsShown = function(self) return self.shown end,
        SetChecked = function(self, value) self.checked = value end, index = index,
    }
end
local craftPage = newFrame(); craftPage.shown = true; craftPage.GetFrameLevel = function() return 100 end
local bookPage = newFrame(); bookPage.shown = true
local overview = newFrame(); overview.shown = true
ProfessionsFrame = {
    CraftingPage = craftPage,
    BookPage = bookPage,
    ProfessionsOverviewTab = overview,
    rightProfessionTabs = professionTabs,
    professionInfo = { professionName = "Travail du cuir", professionID = 165 },
    selectedSkillLine = nil,
    SetTitle = function(self, value) self.title = value end,
    SetTitleFormatted = function(self, value) self.title = value end,
    SetPortraitToAsset = function(self, value) self.portrait = value end,
    RightTabSelected = function() end,
}

callbacks["ProfessionsFrame.Show"].callback()
local tabButton = namespace.MerchantReputationView.tabButton
assert(tabButton and tabButton.shown, "the sixth tab appears from the first ProfessionsFrame.Show event")
assert(tabButton.iconTexture == "faction-tabard-262765" and tabButton.Icon.texture == "faction-tabard-262765",
    "the Alliance faction identity uses its Forever tabard item icon")
assert(#tabButton.Icon.points == 2 and tabButton.Icon.points[1][1] == "TOPLEFT" and
    tabButton.Icon.points[2][1] == "BOTTOMRIGHT",
    "the tabard image fills the inner tab area while leaving the native frame edge visible")
assert(tabButton.Icon.points[1][4] == 4 and tabButton.Icon.points[1][5] == -4 and
    tabButton.Icon.points[2][4] == -4 and tabButton.Icon.points[2][5] == 4 and tabButton.Icon.width == nil,
    "the native tab template retains its own icon dimensions")
UnitFactionGroup = function(unit) assert(unit == "player"); return "Horde" end
createdFrames[1].scripts.OnEvent(createdFrames[1], "UNIT_FACTION", "player")
assert(tabButton.iconTexture == "faction-tabard-262764", "the Horde faction identity uses its Forever tabard item icon")
UnitFactionGroup = function(unit) assert(unit == "player"); return "Alliance" end
createdFrames[1].scripts.OnEvent(createdFrames[1], "UNIT_FACTION", "player")
assert(tabButton.points[1][2] == professionTabs[5], "the sixth tab is anchored below the fifth native profession tab")
for index = 1, 5 do professionTabs[index].shown = false end
callbacks["Professions.ProfessionSelected"].callback()
assert(tabButton.shown and tabButton.points[1][2] == overview,
    "the custom tab remains available on the professions overview when no profession tab is visible")

tabButton.OnClick(tabButton)
assert(not bookPage.shown and not craftPage.shown, "the custom page hides both previous Blizzard page contents")
assert(namespace.MerchantReputationView.shown and ProfessionsFrame.title == "Réputation des marchands",
    "the merchant page uses the native title area without a duplicate panel heading")
assert(ProfessionsFrame.portrait == "faction-tabard-262765", "the portrait uses the same faction tabard identity")
ProfessionsFrame.title = "Travail du cuir"
ProfessionsFrame.portrait = "profession-icon-165"
callbacks["ProfessionsFrame.Show"].callback()
assert(ProfessionsFrame.title == "Réputation des marchands" and ProfessionsFrame.portrait == "faction-tabard-262765",
    "the selected merchant page re-synchronizes its title and portrait when the profession frame is shown again")
ProfessionsFrame.title = "Travail du cuir"
ProfessionsFrame.portrait = "profession-icon-165"
createdFrames[1].scripts.OnEvent(createdFrames[1], "BAG_UPDATE_DELAYED")
assert(ProfessionsFrame.title:find("marchands", 1, true) and ProfessionsFrame.portrait == "faction-tabard-262765",
    "an inventory refresh cannot leave the visible merchant page with a stale native profession header")
assert(not overview.checked and not professionTabs[1].checked, "native side tabs are unchecked while the custom page is selected")

ProfessionsFrame.selectedSkillLine = 165
namespace.MerchantReputationView.shown = true
ProfessionsFrame.__postHook(ProfessionsFrame)
assert(not namespace.MerchantReputationView.shown and craftPage.shown,
    "selecting a profession restores the native crafting page")
assert(ProfessionsFrame.title == "Travail du cuir" and ProfessionsFrame.portrait == "profession-icon-165",
    "the native profession title and icon are restored from the currently selected profession")

callbacks["Professions.ProfessionSelected"].callback()
assert(tabButton.shown, "native profession selection keeps the BarbaCraft tab available")

print("TestMerchantReputationLifecycle.lua: all assertions passed")
