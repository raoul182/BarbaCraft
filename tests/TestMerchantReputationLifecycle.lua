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
    function frame:SetTexture(value) self.texture = value end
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
hooksecurefunc = function() end
namespace.MerchantReputationView = {
    frame = {},
    Create = function(frame) return frame.CraftingPage end,
    SetTabButton = function(self, button) self.tabButton = button end,
    SetEntries = function(self, entries) self.entries = entries end,
    IsShown = function() return false end,
    Hide = function() end,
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
    professionTabs[index] = { IsShown = function() return true end, index = index }
end
ProfessionsFrame = {
    CraftingPage = { GetFrameLevel = function() return 100 end },
    rightProfessionTabs = professionTabs,
}

callbacks["ProfessionsFrame.Show"].callback()
local tabButton = namespace.MerchantReputationView.tabButton
assert(tabButton and tabButton.shown, "the sixth tab appears from the first ProfessionsFrame.Show event")
assert(tabButton.points[1][2] == professionTabs[5], "the sixth tab is anchored below the fifth native profession tab")

callbacks["Professions.ProfessionSelected"].callback()
assert(tabButton.shown, "native profession selection keeps the BarbaCraft tab available")

print("TestMerchantReputationLifecycle.lua: all assertions passed")
