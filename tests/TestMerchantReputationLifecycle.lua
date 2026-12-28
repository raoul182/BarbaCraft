local namespace = {}
local callbacks = {}
local createdFrames = {}

local function newFrame(template)
    local frame = { points = {}, shown = false, template = template }
    function frame:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts = self.scripts or {}; self.scripts[name] = callback end
    function frame:ClearAllPoints() self.points = {} end
    function frame:SetPoint(point, ...)
        for index, anchor in ipairs(self.points) do
            if anchor[1] == point then self.points[index] = { point, ... }; return end
        end
        self.points[#self.points + 1] = { point, ... }
    end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:IsShown() return self.shown end
    function frame:SetParent(value) self.parent = value end
    function frame:SetTexture(value) self.texture = value end
    function frame:ClearAllPoints() self.points = {} end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:SetTexCoord(...) self.texCoord = { ... } end
    function frame:UpdateIconInterior()
        if self.fillToInterior then
            local extent = self.interiorExtent or 50
            self.Icon:SetSize(extent, extent)
            self.Icon:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875)
        end
    end
    function frame:SetChecked(value)
        self.checked = value
        self:UpdateIconInterior()
    end
    if template == "ProfessionsFrameRightTabTemplateWrapper" then
        frame.Icon = newFrame()
        frame.Icon:SetSize(30, 30)
        frame.Icon:SetPoint("CENTER", -4, 0)
        frame.fillToInterior = true
        function frame:OnEnter() self.hovered = true end
        function frame:OnLeave() self.hovered = false end
        function frame:OnMouseDown() self.Icon:SetPoint("CENTER", -3, -1) end
        function frame:OnMouseUp() self.Icon:SetPoint("CENTER", -4, 0) end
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
    target.__postHooks = target.__postHooks or {}
    target.__postHooks[method] = callback
end
TRADE_SKILL_TITLE = "Professions"
TRADE_SKILLS = "Professions"
UnitFactionGroup = function(unit) assert(unit == "player"); return "Alliance" end
local favorIcon = 123456
C_CurrencyInfo = { GetCurrencyInfo = function(id)
    assert(id == 3402, "the native merchant currency ID is used")
    return favorIcon and { iconFileID = favorIcon }
end }
C_TradeSkillUI = { GetTradeSkillTexture = function(id) return "profession-icon-" .. tostring(id) end }
namespace.MerchantReputationView = {
    shown = false,
    Create = function(frame) return frame.CraftingPage end,
    SetTabButton = function(self, button) self.tabButton = button end,
    SetEntries = function(self, entries) self.entries = entries end,
    IsShown = function(self) return self.shown end,
    Show = function(self) self.shown = true; self.tabButton:SetChecked(true) end,
    Hide = function(self) self.shown = false; self.tabButton:SetChecked(false) end,
}
namespace.GetCarriedItemCounts = function() return {} end
namespace.GetVerifiedBankItemCounts = function() return nil end
namespace.GetMerchantReputationRecords = function() return {} end
namespace.EvaluateMerchantDelivery = function() return { state = "unknown" } end
assert(loadfile("MerchantCategories.lua"))("BarbaCraft", namespace)
assert(loadfile("MerchantReputation.lua"))("BarbaCraft", namespace)
assert(callbacks["ProfessionsFrame.Show"], "the profession window lifecycle is observed directly")
assert(callbacks["Professions.ProfessionSelected"], "profession selection refreshes the custom tab anchor")

local professionTabs = {}
for index = 1, 5 do
    local tab = newFrame("ProfessionsFrameRightTabTemplateWrapper")
    tab:Show()
    tab:SetChecked(false)
    professionTabs[index] = tab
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
    Refresh = function(self)
        self:SetTitle(self.professionInfo.professionName)
        self:SetPortraitToAsset(C_TradeSkillUI.GetTradeSkillTexture(self.professionInfo.professionID))
        if self.__postHooks and self.__postHooks.Refresh then self.__postHooks.Refresh(self) end
    end,
}

callbacks["ProfessionsFrame.Show"].callback()
local tabButton = namespace.MerchantReputationView.tabButton
assert(tabButton and tabButton.shown and tabButton.points[1][2] == professionTabs[5],
    "merchant reputation is the only BarbaCraft side tab below the native profession tabs")
assert(tabButton.iconTexture == favorIcon and tabButton.Icon.texture == favorIcon,
    "the tab retrieves the currency texture from the client")
local function assertNativeTabIcon(checked)
    local icon = tabButton.Icon
    local point = icon.points[1]
    assert(tabButton.checked == checked and icon.width == 50 and icon.height == 50 and
        icon.texCoord[1] == 0.03125 and icon.texCoord[2] == 0.96875 and
        icon.texCoord[3] == 0.03125 and icon.texCoord[4] == 0.96875,
        "the tab uses the native wrapper interior in both selection states")
    assert(#icon.points == 1 and point[1] == "CENTER" and point[2] == -4 and point[3] == 0,
        "the addon leaves the native Camelot icon anchor intact")
    for _, native in ipairs(professionTabs) do
        assert(native.Icon.width == icon.width and native.Icon.height == icon.height)
        for index = 1, 4 do assert(native.Icon.texCoord[index] == icon.texCoord[index]) end
    end
end
assertNativeTabIcon(false)
tabButton:OnEnter()
assert(tabButton.hovered)
assertNativeTabIcon(false)
tabButton:OnMouseDown()
assert(tabButton.Icon.points[1][2] == -3 and tabButton.Icon.points[1][3] == -1)
tabButton:OnMouseUp()
tabButton:OnLeave()
assert(not tabButton.hovered)
assertNativeTabIcon(false)
favorIcon = nil
createdFrames[1].scripts.OnEvent(createdFrames[1], "CURRENCY_DISPLAY_UPDATE", 3402)
assert(tabButton.Icon.texture == 135725, "an unavailable currency response keeps the exact native icon")
favorIcon = 123456
createdFrames[1].scripts.OnEvent(createdFrames[1], "CURRENCY_DISPLAY_UPDATE", 3402)
UnitFactionGroup = function(unit) assert(unit == "player"); return "Horde" end
createdFrames[1].scripts.OnEvent(createdFrames[1], "UNIT_FACTION", "player")
assert(tabButton.iconTexture == favorIcon, "both factions use the merchant currency")
UnitFactionGroup = function(unit) assert(unit == "player"); return "Alliance" end
createdFrames[1].scripts.OnEvent(createdFrames[1], "UNIT_FACTION", "player")
assert(tabButton.points[1][2] == professionTabs[5],
    "the merchant tab remains immediately below the native profession tabs")
for index = 1, 5 do professionTabs[index].shown = false end
callbacks["Professions.ProfessionSelected"].callback()
assert(tabButton.shown and tabButton.points[1][2] == overview,
    "the single merchant tab remains available on the professions overview")

tabButton.OnClick(tabButton)
assertNativeTabIcon(true)
tabButton:OnEnter()
assert(tabButton.hovered)
assertNativeTabIcon(true)
tabButton:OnLeave()
assert(not bookPage.shown and not craftPage.shown, "the custom page hides both previous Blizzard page contents")
assert(namespace.MerchantReputationView.shown and ProfessionsFrame.title == "Réputation des marchands",
    "the merchant page uses the native title area without a duplicate panel heading")
assert(ProfessionsFrame.portrait == favorIcon, "the portrait uses the same currency icon")
favorIcon = 123457
createdFrames[1].scripts.OnEvent(createdFrames[1], "CURRENCY_DISPLAY_UPDATE", 3402)
assert(tabButton.Icon.texture == favorIcon and ProfessionsFrame.portrait == 123456,
    "currency changes refresh the side-tab icon without rewriting the active page portrait")
assertNativeTabIcon(true)
ProfessionsFrame.title = "Travail du cuir"
ProfessionsFrame.portrait = "profession-icon-165"
callbacks["ProfessionsFrame.Show"].callback()
assert(ProfessionsFrame.title == "Réputation des marchands" and ProfessionsFrame.portrait == favorIcon,
    "the selected merchant page re-synchronizes its title and portrait when the profession frame is shown again")
ProfessionsFrame.title = "Travail du cuir"
ProfessionsFrame.portrait = "profession-icon-165"
createdFrames[1].scripts.OnEvent(createdFrames[1], "BAG_UPDATE_DELAYED")
assert(ProfessionsFrame.title == "Travail du cuir" and ProfessionsFrame.portrait == "profession-icon-165",
    "inventory refreshes do not rewrite the native title or portrait")
createdFrames[1].scripts.OnEvent(createdFrames[1], "TRADE_SKILL_LIST_UPDATE")
assert(ProfessionsFrame.title == "Travail du cuir" and ProfessionsFrame.portrait == "profession-icon-165",
    "profession list refreshes do not rewrite the native title or portrait")
ProfessionsFrame:Refresh()
assert(ProfessionsFrame.title == "Réputation des marchands" and ProfessionsFrame.portrait == favorIcon,
    "a native profession Refresh can rewrite the header, then the one-shot post-hook restores the selected merchant identity")
tabButton.OnClick(tabButton)
assert(ProfessionsFrame.title == "Réputation des marchands" and ProfessionsFrame.portrait == favorIcon,
    "selecting the merchant page changes its title and portrait at the actual page transition")
assert(not overview.checked and not professionTabs[1].checked, "native side tabs are unchecked while the custom page is selected")

ProfessionsFrame.selectedSkillLine = 165
namespace.MerchantReputationView.shown = true
ProfessionsFrame.__postHooks.RightTabSelected(ProfessionsFrame)
assertNativeTabIcon(false)
assert(not namespace.MerchantReputationView.shown and craftPage.shown,
    "selecting a profession restores the native crafting page")
assert(ProfessionsFrame.title == "Travail du cuir" and ProfessionsFrame.portrait == "profession-icon-165",
    "the native profession title and icon are restored from the currently selected profession")

callbacks["Professions.ProfessionSelected"].callback()
assert(tabButton.shown, "native profession selection keeps the BarbaCraft tab available")

local sealedRecord = { itemID = 248777, category = "crates", verified = true,
    deliveryMode = "sealed_crate", filledState = "sealed", filledStateVerified = true,
    requirementsVerified = false, deliveryRestrictionsVerified = false }
local preparationCalls = 0
namespace.GetMerchantReputationRecords = function() return { sealedRecord } end
namespace.GetCarriedItemCounts = function() return { [248777] = 2 } end
namespace.GetVerifiedBankItemCounts = function() return { [248777] = 1 } end
namespace.GetMerchantPreparationCount = function() preparationCalls = preparationCalls + 1; return nil, "unknown" end
namespace.EvaluateMerchantRequirementsWithCrafting = function(record, owned, bags, bank)
    return { state = "unknown", filledState = record.filledState, ownedCount = owned,
        bagCount = bags[record.itemID], bankCount = bank[record.itemID] }
end
local sealedEntries = namespace.BuildMerchantReputationOwnedEntries(
    namespace.GetCarriedItemCounts(), namespace.GetVerifiedBankItemCounts())
assert(#sealedEntries == 1 and sealedEntries[1].ownedKnown == 3 and preparationCalls == 0,
    "confirmed sealed crates retain their possessed count without requesting a fill-preparation calculation")

print("TestMerchantReputationLifecycle.lua: all assertions passed")
