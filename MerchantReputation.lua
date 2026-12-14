local _, NS = ...

local driver = CreateFrame("Frame")
local tabButton
local hookedFrames = setmetatable({}, { __mode = "k" })
local lifecycleCallbacksInstalled = false
local requestedTabardIcons = {}
local DEFAULT_MERCHANT_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local ALLIANCE_TABARD_ICON_FALLBACK = "Interface\\Icons\\INV_Tabard_MerchantAlliancec60"

local function getFactionTabardInfo()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local itemID
    if faction == "Alliance" then itemID = 262765
    elseif faction == "Horde" then itemID = 262764 end

    if not itemID then return nil, DEFAULT_MERCHANT_ICON end

    local icon = NS.GetMerchantReputationItemIcon and NS.GetMerchantReputationItemIcon(itemID)
    if not icon and C_Item and type(C_Item.GetItemIconByID) == "function" then
        icon = C_Item.GetItemIconByID(itemID)
    end
    if not icon and GetItemInfo then
        local _, _, _, _, _, _, _, _, _, itemTexture = GetItemInfo(itemID)
        icon = itemTexture
    end
    if not icon and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" and not requestedTabardIcons[itemID] then
        requestedTabardIcons[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    if not icon and faction == "Alliance" then icon = ALLIANCE_TABARD_ICON_FALLBACK end
    return itemID, icon or DEFAULT_MERCHANT_ICON
end

function NS.GetMerchantReputationFactionTabardIcon()
    local _, icon = getFactionTabardInfo()
    return icon
end

local function applyFactionIdentity(frame)
    if not tabButton then return DEFAULT_MERCHANT_ICON end
    local itemID, icon = getFactionTabardInfo()
    tabButton.iconTexture = icon
    if tabButton.Icon then
        tabButton.Icon:SetTexture(icon)
        -- Use the full inner tab area while leaving the native frame edge and
        -- selection/highlight layers visible. The outside button dimensions
        -- and its Blizzard template remain unchanged.
        if tabButton.Icon.ClearAllPoints and tabButton.Icon.SetPoint then
            tabButton.Icon:ClearAllPoints()
            tabButton.Icon:SetPoint("TOPLEFT", tabButton, "TOPLEFT", 4, -4)
            tabButton.Icon:SetPoint("BOTTOMRIGHT", tabButton, "BOTTOMRIGHT", -4, 4)
        end
    end
    if frame and NS.MerchantReputationView and NS.MerchantReputationView:IsShown() and frame.SetPortraitToAsset then
        frame:SetPortraitToAsset(icon)
    end
    return icon, itemID
end

local function syncMerchantHeader(frame)
    local view = NS.MerchantReputationView
    if not frame or not view or not view:IsShown() then return false end
    local _, icon = getFactionTabardInfo()
    if frame.SetTitle then frame:SetTitle("Réputation des marchands") end
    if frame.SetPortraitToAsset then frame:SetPortraitToAsset(icon) end
    return true
end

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
            -- Sealed status is an independent fact: these crates are already
            -- filled, so they have no fill requirements. Route only records
            -- whose sealed state was individually verified through the
            -- specialized planner; uncertain variants stay unknown.
            if record.filledState == "sealed" and record.filledStateVerified == true and
                NS.EvaluateMerchantRequirementsWithCrafting then
                entries[#entries].delivery = NS.EvaluateMerchantRequirementsWithCrafting(record, known, bags, bank)
            elseif record.requirementsVerified == true and NS.EvaluateMerchantRequirementsWithCrafting then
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
    -- Inventory callbacks can coincide with a native professions refresh.
    -- Keep the page header tied to the currently visible BarbaCraft page.
    syncMerchantHeader(ProfessionsFrame)
end

local refreshQueued = false
local function queueRefresh(delay)
    if refreshQueued then return end
    refreshQueued = true
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay or 0, function()
            refreshQueued = false
            refresh()
        end)
    else
        refreshQueued = false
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
            applyFactionIdentity(frame)
            view:Show()
            syncMerchantHeader(frame)
            refresh()
        end
        view:SetTabButton(tabButton)
    end

    applyFactionIdentity(frame)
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
    EventRegistry:RegisterCallback("ProfessionsFrame.Show", function(...)
        initialize(...)
        syncMerchantHeader(ProfessionsFrame)
    end, NS)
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
driver:RegisterEvent("UNIT_FACTION")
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
    if event == "PLAYER_LOGIN" or (event == "UNIT_FACTION" and loadedAddon == "player") then
        applyFactionIdentity(frame)
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        local tabardItemID = getFactionTabardInfo()
        if loadedAddon == tabardItemID then applyFactionIdentity(frame) end
    end
    if frame then updateTabAnchor(frame) end
    if frame and (event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or
        event == "SKILL_LINES_CHANGED" or event == "PLAYER_LOGIN" or event == "UNIT_FACTION" or
        event == "ADDON_LOADED") then
        syncMerchantHeader(frame)
    end
    if NS.MerchantReputationView and NS.MerchantReputationView:IsShown() then
        syncMerchantHeader(frame)
        if event == "BANKFRAME_OPENED" or event == "PLAYERBANKSLOTS_CHANGED" or
            event == "BANK_TABS_CHANGED" or event == "BANK_TAB_SETTINGS_UPDATED" or
            event == "BANK_BAG_SLOT_FLAGS_UPDATED" or event == "BAG_UPDATE_DELAYED" then
            queueRefresh(event == "BANKFRAME_OPENED" and 0.25 or 0.15)
        else
            queueRefresh(0)
        end
    end
end)
