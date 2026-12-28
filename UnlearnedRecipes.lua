local _, NS = ...

local hookInstalled = false
local applyQueued = false

local function applyFilter()
    applyQueued = false
    local api = C_TradeSkillUI
    if not api or type(api.SetShowUnlearned) ~= "function" then return false end
    if type(api.GetShowUnlearned) == "function" and api.GetShowUnlearned() == true then return true end
    -- Keep Blizzard's native provider and every other filter intact. The
    -- Forever Camelot wrapper resets only this flag after it builds the list.
    api.SetShowUnlearned(true)
    return type(api.GetShowUnlearned) ~= "function" or api.GetShowUnlearned() == true
end

local function queueApply()
    if applyQueued then return end
    applyQueued = true
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, applyFilter)
    else
        applyFilter()
    end
end

function NS.EnsureUnlearnedRecipesVisible()
    if not C_TradeSkillUI or type(C_TradeSkillUI.SetShowUnlearned) ~= "function" then return false end
    return applyFilter()
end

local function installProviderHook()
    if hookInstalled or type(hooksecurefunc) ~= "function" or not Professions or
        type(Professions.GenerateCraftingDataProvider) ~= "function" then return false end
    local ok = pcall(hooksecurefunc, Professions, "GenerateCraftingDataProvider", queueApply)
    if not ok then return false end
    hookInstalled = true
    return true
end

local driver = CreateFrame("Frame")
driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("TRADE_SKILL_SHOW")
driver:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
driver:RegisterEvent("SKILL_LINES_CHANGED")
driver:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" then
        if loadedAddon == "Blizzard_Professions" or loadedAddon == "Blizzard_ProfessionsTemplates" then
            installProviderHook()
            queueApply()
        end
    elseif event == "PLAYER_LOGIN" then
        installProviderHook()
    else
        installProviderHook()
        queueApply()
    end
end)
