local _, NS = ...

local driver = CreateFrame("Frame")
local tabButton
local hookedFrames = setmetatable({}, { __mode = "k" })
local lifecycleCallbacksInstalled = false

local refreshEvents = {
    "BAG_UPDATE_DELAYED",
    "BANKFRAME_OPENED",
    "BANKFRAME_CLOSED",
    "PLAYERBANKSLOTS_CHANGED",
    "BANK_TABS_CHANGED",
    "BANK_TAB_SETTINGS_UPDATED",
    "BANK_BAG_SLOT_FLAGS_UPDATED",
    "QUEST_ACCEPTED",
    "QUEST_LOG_UPDATE",
    "QUEST_TURNED_IN",
    "UPDATE_FACTION",
    "TRADE_SKILL_LIST_UPDATE",
    "SKILL_LINES_CHANGED",
    "ITEM_DATA_LOAD_RESULT",
}

local function getCounts()
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts() or nil
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts() or nil
    return bags, bank
end

function NS.BuildMerchantReputationOwnedEntries(bags, bank)
    local entries = {}
    local records = NS.GetMerchantReputationRecords and NS.GetMerchantReputationRecords() or {}
    for _, record in ipairs(records) do
        local bagCount = type(bags) == "table" and bags[record.itemID] or nil
        local bankCount = type(bank) == "table" and bank[record.itemID] or nil
        local known = (bagCount or 0) + (bankCount or 0)
        -- Unknown sources are not converted to zero for availability. An item
        -- enters the list only when ownership in at least one source is proven.
        if known > 0 then
            entries[#entries + 1] = {
                record = record,
                name = NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record),
                ownedKnown = known,
                ownedUncertain = bags == nil or bank == nil,
                bagsUnknown = bags == nil,
                bankUnknown = bank == nil,
                bagCount = bagCount,
                bankCount = bankCount,
                delivery = NS.EvaluateMerchantDelivery(record, {
                    ownedCount = known,
                    deliveryCap = record.deliveryCap,
                    immediateCount = nil,
                    preparableCount = nil,
                }),
                observedInInventory = record.verified ~= true,
                verification = record.verification,
            }
            if record.requirementsVerified == true and NS.EvaluateMerchantRequirementsWithCrafting then
                entries[#entries].delivery = NS.EvaluateMerchantRequirementsWithCrafting(record, known, bags, bank)
            elseif record.requirementsVerified == true and NS.EvaluateMerchantRequirements then
                entries[#entries].delivery = NS.EvaluateMerchantRequirements(record, known, bags, bank)
            end
        end
    end
    return entries
end

local function refresh()
    local view = NS.MerchantReputationView
    if not view or not view.frame then return end
    local bags, bank = getCounts()
    view:SetEntries(NS.BuildMerchantReputationOwnedEntries(bags, bank), bags, bank)
end

local function deferBankRefresh(delay)
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay, refresh)
    else
        refresh()
    end
end

local function updateTabAnchor(frame)
    if not tabButton or not frame or type(frame.rightProfessionTabs) ~= "table" then return end
    local anchor = frame.ProfessionsOverviewTab
    for _, professionTab in ipairs(frame.rightProfessionTabs) do
        if professionTab and professionTab.IsShown and professionTab:IsShown() then
            anchor = professionTab
        end
    end
    if not anchor then return end
    tabButton:ClearAllPoints()
    tabButton:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    tabButton:Show()
end

local function restoreNativeHeader(frame)
    if not frame then return end
    if frame.BookPage and frame.BookPage:IsShown() then
        -- Match Blizzard's own SelectBookPage presentation.
        if frame.SetTitleFormatted and TRADE_SKILL_TITLE and TRADE_SKILLS then
            frame:SetTitleFormatted(TRADE_SKILL_TITLE, TRADE_SKILLS)
        end
        if frame.SetPortraitToAsset then
            frame:SetPortraitToAsset("Interface/ICONS/INV_SideTab_Professions_c60")
        end
        return
    end
    local info = frame.professionInfo
    if info then
        if frame.SetTitle then frame:SetTitle(info.professionName or info.parentProfessionName or "") end
        if frame.SetPortraitToAsset and C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillTexture then
            frame:SetPortraitToAsset(C_TradeSkillUI.GetTradeSkillTexture(info.professionID))
        end
    end
end

local function hidePage(restoreCraftingPage)
    local frame = ProfessionsFrame
    local view = NS.MerchantReputationView
    if view and view:IsShown() then
        view:Hide()
        if restoreCraftingPage and frame and frame.CraftingPage and
            not (frame.BookPage and frame.BookPage:IsShown()) and frame.selectedSkillLine then
            frame.CraftingPage:Show()
        end
        restoreNativeHeader(frame)
    end
    if frame then updateTabAnchor(frame) end
end

local function installNativeSelectionListeners(frame)
    if not frame or hookedFrames[frame] then return end
    hookedFrames[frame] = true

    -- Post-hook only: the native method and tab collection are left untouched.
    if type(frame.RightTabSelected) == "function" and type(hooksecurefunc) == "function" then
        hooksecurefunc(frame, "RightTabSelected", function() hidePage(true) end)
    end

    -- Blizzard emits this after its own named page tab changes.
    if EventRegistry and type(EventRegistry.RegisterCallback) == "function" then
        EventRegistry:RegisterCallback("ProfessionsFrame.TabSet", function() hidePage(false) end, NS)
    end
end

local function initialize()
    local frame = ProfessionsFrame
    if not frame or not frame.CraftingPage or not frame.rightProfessionTabs then return false end
    local view = NS.MerchantReputationView
    if not view or not view.Create then return false end

    local panel = view.Create(frame)
    if not panel then return false end

    if not tabButton then
        tabButton = CreateFrame("Frame", nil, frame, "ProfessionsFrameRightTabTemplate")
        tabButton.tooltipText = "Réputation des marchands"
        tabButton.iconTexture = "Interface\\Icons\\INV_Misc_Coin_01"
        if tabButton.Icon then
            tabButton.Icon:SetTexture(tabButton.iconTexture)
            tabButton.Icon:SetSize(30, 30)
            tabButton.Icon:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875)
        end
        tabButton.OnClick = function(button)
            if button.IsEnabled and not button:IsEnabled() then return end
            if frame.BookPage and frame.BookPage.IsShown and frame.BookPage:IsShown() then frame.BookPage:Hide() end
            if frame.CraftingPage and frame.CraftingPage.IsShown then frame.CraftingPage:Hide() end
            if frame.ProfessionsOverviewTab and frame.ProfessionsOverviewTab.SetChecked then
                frame.ProfessionsOverviewTab:SetChecked(false)
            end
            for _, professionTab in ipairs(frame.rightProfessionTabs or {}) do
                if professionTab.SetChecked then professionTab:SetChecked(false) end
            end
            if frame.SetTitle then frame:SetTitle("Réputation des marchands") end
            if frame.SetPortraitToAsset then frame:SetPortraitToAsset("Interface\\Icons\\INV_Misc_Coin_01") end
            view:Show()
            refresh()
        end
        view:SetTabButton(tabButton)
    end

    updateTabAnchor(frame)
    installNativeSelectionListeners(frame)
    refresh()
    return true
end

local function installProfessionLifecycleCallbacks()
    if lifecycleCallbacksInstalled or not EventRegistry or type(EventRegistry.RegisterCallback) ~= "function" then return false end

    -- The modern Professions UI announces its own lifecycle. Legacy
    -- TRADE_SKILL_* events can arrive only after the user changes profession,
    -- which made the custom tab appear late on the first opening.
    EventRegistry:RegisterCallback("ProfessionsFrame.Show", initialize, NS)
    EventRegistry:RegisterCallback("Professions.ProfessionSelected", function()
        hidePage(true)
        initialize()
    end, NS)
    lifecycleCallbacksInstalled = true
    return true
end

installProfessionLifecycleCallbacks()

for _, event in ipairs(refreshEvents) do driver:RegisterEvent(event) end
driver:RegisterEvent("TRADE_SKILL_SHOW")
driver:RegisterEvent("TRADE_SKILL_CLOSE")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("ADDON_LOADED")
driver:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "TRADE_SKILL_CLOSE" then
        hidePage()
        return
    end

    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or
        event == "SKILL_LINES_CHANGED" or event == "ADDON_LOADED" then
        if event ~= "ADDON_LOADED" or loadedAddon == "Blizzard_Professions" or
            loadedAddon == "Blizzard_ProfessionsTemplates" then
            initialize()
        end
    end

    if event == "PLAYER_LOGIN" then
        installProfessionLifecycleCallbacks()
        initialize()
    end

    local frame = ProfessionsFrame
    if frame then updateTabAnchor(frame) end
    if NS.MerchantReputationView and NS.MerchantReputationView:IsShown() then
        if event == "BANKFRAME_OPENED" or event == "PLAYERBANKSLOTS_CHANGED" or
            event == "BANK_TABS_CHANGED" or event == "BANK_TAB_SETTINGS_UPDATED" or
            event == "BANK_BAG_SLOT_FLAGS_UPDATED" or event == "BAG_UPDATE_DELAYED" then
            deferBankRefresh(event == "BANKFRAME_OPENED" and 0.25 or 0.15)
        else
            refresh()
        end
    end
end)
