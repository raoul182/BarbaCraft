local addonName, NS = ...

NS.Name = addonName or "BarbaCraft"
NS.Version = "0.5.0-alpha13-dev.10"
NS.SourceOrder = { "backpack", "bank", "vendor" }
NS.SourceDefinitions = {
    backpack = { atlas = "bag-main", enabled = true },
    bank = { texture = "Interface\\Minimap\\Tracking\\Banker", enabled = true },
    vendor = { texture = "Interface\\Cursor\\Buy", enabled = true },
}

local driver = CreateFrame("Frame")
local refreshPending = false
local refreshNative = false
local installedRows = setmetatable({}, { __mode = "k" })

function NS.ReportIssue(key, message)
    NS.Diagnostics = NS.Diagnostics or {}
    NS.Diagnostics[key] = (NS.Diagnostics[key] or 0) + 1
    NS.ReportedIssues = NS.ReportedIssues or {}
    if not NS.ReportedIssues[key] then
        NS.ReportedIssues[key] = true
        print("|cffffcc00BarbaCraft|r : " .. message .. " (le compteur natif est conservé).")
    end
end

function NS.SafeRefreshRecipeRow(row, itemCounts, refreshNative)
    if not NS.RefreshRecipeRow then return end
    local ok = pcall(NS.RefreshRecipeRow, row, itemCounts, refreshNative)
    if not ok then
        NS.ReportIssue("row-refresh", "Une ligne n'a pas pu être actualisée")
        if NS.RestoreNativeCount then NS.RestoreNativeCount(row) end
    end
end

local function scheduleRefresh(rebuildNative)
    if rebuildNative then
        refreshNative = true
    end
    if refreshPending then
        return
    end
    refreshPending = true

    local function runRefresh()
        refreshPending = false
        local rebuild = refreshNative
        refreshNative = false
        if NS.RefreshVisibleRows then
            NS.RefreshVisibleRows(rebuild)
        end
        if NS.RefreshProfessionTracker then
            NS.RefreshProfessionTracker()
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0, runRefresh)
    else
        runRefresh()
    end
end

function NS.RequestRowRefresh(rebuildNative)
    scheduleRefresh(rebuildNative)
end

function NS.TryInstallHooks()
    if NS.HooksInstalled then
        return true
    end

    local mixin = ProfessionsRecipeListRecipeMixin
    if type(mixin) ~= "table" or type(mixin.Init) ~= "function" or type(mixin.SetCraftableCount) ~= "function" then
        return false
    end
    if type(hooksecurefunc) ~= "function" then
        return false
    end

    -- Mixin hooks cover rows created after installation. Blizzard may have copied
    -- mixin methods onto instances already in the ScrollBox, so each row is also
    -- hooked directly when discovered by RefreshVisibleRows.
    local initOK = pcall(hooksecurefunc, mixin, "Init", function(row, node, hideCraftableCount)
        row.__BarbaCraftHideCraftableCount = not not hideCraftableCount
        NS.SafeRefreshRecipeRow(row, nil, false)
    end)
    local countOK = pcall(hooksecurefunc, mixin, "SetCraftableCount", function(row, hideCraftableCount)
        if row.__BarbaCraftRefreshingNative then return end
        if hideCraftableCount ~= nil then row.__BarbaCraftHideCraftableCount = not not hideCraftableCount end
        NS.SafeRefreshRecipeRow(row, nil, false)
    end)
    if not initOK or not countOK then
        NS.ReportIssue("mixin-hook", "Les hooks du modèle natif n'ont pas pu être installés")
        return false
    end
    NS.HooksInstalled = true
    scheduleRefresh(false)
    return true
end

function NS.HookRecipeRowInstance(row)
    if not row or installedRows[row] or type(hooksecurefunc) ~= "function" then return false end
    if type(row.Init) ~= "function" or type(row.SetCraftableCount) ~= "function" then return false end
    local initOK = pcall(hooksecurefunc, row, "Init", function(instance, node, hideCraftableCount)
        instance.__BarbaCraftHideCraftableCount = not not hideCraftableCount
        NS.SafeRefreshRecipeRow(instance, nil, false)
    end)
    local countOK = pcall(hooksecurefunc, row, "SetCraftableCount", function(instance, hideCraftableCount)
        if instance.__BarbaCraftRefreshingNative then return end
        if hideCraftableCount ~= nil then instance.__BarbaCraftHideCraftableCount = not not hideCraftableCount end
        NS.SafeRefreshRecipeRow(instance, nil, false)
    end)
    if not initOK or not countOK then
        NS.ReportIssue("row-hook", "Une ligne de recette n'a pas pu être accrochée")
        return false
    end
    installedRows[row] = true
    if type(row.HookScript) == "function" then
        local showCallOK, showInstalled = pcall(row.HookScript, row, "OnShow", function(instance)
            NS.SafeRefreshRecipeRow(instance, nil, false)
        end)
        if not showCallOK or showInstalled ~= true then NS.ReportIssue("row-show-hook", "Le suivi d'affichage d'une ligne a échoué") end
    end
    return true
end

local function isProfessionTemplateLoaded()
    if C_AddOns and type(C_AddOns.IsAddOnLoaded) == "function" then
        return C_AddOns.IsAddOnLoaded("Blizzard_ProfessionsTemplates")
    end
    if type(IsAddOnLoaded) == "function" then
        return IsAddOnLoaded("Blizzard_ProfessionsTemplates")
    end
    return false
end

driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("BAG_UPDATE_DELAYED")
driver:RegisterEvent("BAG_UPDATE")
driver:RegisterEvent("TRADE_SKILL_SHOW")
driver:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
driver:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
driver:RegisterEvent("TRADE_SKILL_CLOSE")
driver:RegisterEvent("QUEST_LOG_UPDATE")
driver:RegisterEvent("QUEST_ACCEPTED")
driver:RegisterEvent("QUEST_REMOVED")
driver:RegisterEvent("QUEST_TURNED_IN")
driver:RegisterEvent("PLAYER_LEVEL_UP")
driver:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" then
        if NS.TryInstallProfessionTrackerHook then
            NS.TryInstallProfessionTrackerHook()
        end
        if loadedAddon == "Blizzard_ProfessionsTemplates" or isProfessionTemplateLoaded() then
            NS.TryInstallHooks()
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        NS.TryInstallHooks()
        if NS.TryInstallProfessionTrackerHook then
            NS.TryInstallProfessionTrackerHook()
        end
        if not NS.LoginNoticeShown then
            print("|cffd9a441BarbaCraft v" .. NS.Version .. "|r chargé - sources sac et banque activées.")
            NS.LoginNoticeShown = true
        end
        scheduleRefresh(false)
        return
    end

    if event == "BAG_UPDATE" then
        if NS.InvalidateInventory then NS.InvalidateInventory() end
        scheduleRefresh(false)
        return
    end

    if event == "BAG_UPDATE_DELAYED" then
        if NS.InvalidateInventory then
            NS.InvalidateInventory()
        end
        scheduleRefresh(true)
        return
    end

    if event == "QUEST_LOG_UPDATE" or event == "QUEST_ACCEPTED" or event == "QUEST_REMOVED" or
        event == "QUEST_TURNED_IN" or event == "PLAYER_LEVEL_UP" then
        scheduleRefresh(false)
        return
    end

    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        if NS.InvalidateRecipeDemandRecipeCache then NS.InvalidateRecipeDemandRecipeCache() end
        NS.TryInstallHooks()
        if NS.TryInstallProfessionTrackerHook then
            NS.TryInstallProfessionTrackerHook()
        end
        scheduleRefresh(false)
    elseif event == "TRADE_SKILL_CLOSE" then
        scheduleRefresh(false)
    end
end)
