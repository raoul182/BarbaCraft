local _, NS = ...

local driver = CreateFrame("Frame")
local tabButton
local campfireTabButton
local hookedFrames = setmetatable({}, { __mode = "k" })
local lifecycleCallbacksInstalled = false
local MERCHANT_FAVOR_CURRENCY_ID = 3402
local MERCHANT_FAVOR_ICON_FILE_ID = 135725
local DEFAULT_MERCHANT_ICON = "Interface\\Icons\\INV_Misc_Coin_01"

local function merchantIcon(fallback)
    local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and
        C_CurrencyInfo.GetCurrencyInfo(MERCHANT_FAVOR_CURRENCY_ID)
    local fileID = info and info.iconFileID
    return type(fileID) == "number" and fileID > 0 and fileID or fallback or DEFAULT_MERCHANT_ICON
end

local function applyMerchantIdentity()
    if not tabButton then return end
    local icon = merchantIcon(MERCHANT_FAVOR_ICON_FILE_ID)
    tabButton.iconTexture = icon
    if tabButton.Icon then tabButton.Icon:SetTexture(icon) end
end
local function syncMerchantHeader(frame)
    local view = NS.MerchantReputationView
    if not frame or not view or not view:IsShown() then return false end
    local icon = merchantIcon()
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

function NS.AllocateMerchantDeliveryStock(entries, bags, bank)
    local remaining = {}
    local ordered = {}
    for _, entry in ipairs(entries or {}) do ordered[#ordered + 1] = entry end
    table.sort(ordered, function(a, b)
        local left = a.record and a.record.itemID or 0
        local right = b.record and b.record.itemID or 0
        return left < right
    end)
    for _, entry in ipairs(ordered) do
        local record = entry.record
        if record and record.category == "orders" and record.sealedEnvelope ~= true and
            record.requirementsVerified == true and record.deliveryRestrictionsVerified == true and
            type(record.requirements) == "table" and #record.requirements == 1 then
            local group = record.requirements[1]
            local alternatives = group and group.alternatives
            local bundle = type(alternatives) == "table" and #alternatives == 1 and alternatives[1] or nil
            local component = type(bundle) == "table" and #bundle == 1 and bundle[1] or nil
            if type(component) == "table" and type(component.itemID) == "number" and
                type(component.quantity) == "number" and component.quantity > 0 then
                local itemID = component.itemID
                if remaining[itemID] == nil then
                    remaining[itemID] = (type(bags) == "table" and (bags[itemID] or 0) or 0) +
                        (type(bank) == "table" and (bank[itemID] or 0) or 0)
                end
                local availableOrders = math.floor(remaining[itemID] / component.quantity)
                local count = math.min(availableOrders, record.deliveryCap or availableOrders)
                if entry.delivery and entry.delivery.state == "immediate" and count > 0 then
                    entry.delivery.immediateCount = math.min(entry.delivery.immediateCount or count, count)
                    entry.displayCategory = "orders_deliver"
                    local requiredNow = component.quantity * entry.delivery.immediateCount
                    local inBags = type(bags) == "table" and (bags[itemID] or 0) or 0
                    local inBank = type(bank) == "table" and (bank[itemID] or 0) or 0
                    entry.deliveryFromBank = inBags < requiredNow and inBags + inBank >= requiredNow
                    remaining[itemID] = remaining[itemID] - entry.delivery.immediateCount * component.quantity
                else
                    entry.displayCategory = "orders_prepare"
                end
            else
                entry.displayCategory = "orders_prepare"
            end
        elseif record and record.category == "orders" then
            entry.displayCategory = "orders_prepare"
        end
    end
    return entries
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
            local preparationCount, preparationReason
            -- Only query the explicitly identified recipe of an owned order.
            -- The observer accepts a complete live schematic and learned=true;
            -- an unavailable API response never becomes a known recipe.
            if record.category == "orders" and record.verified == true and record.requirementsVerified == true and
                record.requestedRecipe and NS.ObserveMerchantRecipe then
                NS.ObserveMerchantRecipe(record.requestedRecipe.recipeID)
            end
            local sealed = record.deliveryMode == "sealed_crate" and
                record.filledState == "sealed" and record.filledStateVerified == true
            if not sealed and NS.GetMerchantPreparationCount then
                preparationCount, preparationReason = NS.GetMerchantPreparationCount(record, known, bags, bank)
            end
            entries[#entries + 1] = {
                record = record,
                name = NS.GetMerchantReputationItemName and NS.GetMerchantReputationItemName(record.itemID, record),
                ownedKnown = known,
                ownedUncertain = bags == nil or bank == nil,
                bagsUnknown = bags == nil,
                bankUnknown = bank == nil,
                bagCount = bagCount,
                bankCount = bankCount,
                preparationCount = preparationCount,
                preparationReason = preparationReason,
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
            if sealed and
                NS.EvaluateMerchantRequirementsWithCrafting then
                entries[#entries].delivery = NS.EvaluateMerchantRequirementsWithCrafting(record, known, bags, bank)
            elseif record.requirementsVerified == true and NS.EvaluateMerchantRequirementsWithCrafting then
                entries[#entries].delivery = NS.EvaluateMerchantRequirementsWithCrafting(record, known, bags, bank)
            elseif record.requirementsVerified == true and NS.EvaluateMerchantRequirements then
                entries[#entries].delivery = NS.EvaluateMerchantRequirements(record, known, bags, bank)
            end
        end
    end
    -- Reserve immediately deliverable inventory across commissions in a
    -- stable item-ID order. This prevents one stack from making two different
    -- commission rows look ready at the same time.
    NS.AllocateMerchantDeliveryStock(entries, bags, bank)
    for _, entry in ipairs(entries) do
        local record = entry.record
        entry.displayCategory = NS.GetMerchantReputationDisplayCategory(record, entry)
    end
    return entries
end

local function refresh()
    local view = NS.MerchantReputationView
    if not view or not view.frame then return end
    if view.SetReputationProgress then
        local faction = UnitFactionGroup and UnitFactionGroup("player")
        local factionID = faction == "Alliance" and 2586 or faction == "Horde" and 2587 or nil
        local data = factionID and C_Reputation and type(C_Reputation.GetFactionDataByID) == "function" and
            C_Reputation.GetFactionDataByID(factionID) or nil
        view:SetReputationProgress(data)
    end
    local bags, bank = getCounts()
    view:SetEntries(NS.BuildMerchantReputationOwnedEntries(bags, bank), bags, bank,
        NS.GetBankSnapshotStatus and NS.GetBankSnapshotStatus() or nil)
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
    if not frame or type(frame.rightProfessionTabs) ~= "table" then return end
    local anchor = frame.ProfessionsOverviewTab
    for _, professionTab in ipairs(frame.rightProfessionTabs) do
        if professionTab and professionTab.IsShown and professionTab:IsShown() then
            anchor = professionTab
        end
    end
    if not anchor then return end
    if campfireTabButton then
        campfireTabButton:ClearAllPoints()
        campfireTabButton:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        campfireTabButton:Show()
        anchor = campfireTabButton
    end
    if tabButton then
        tabButton:ClearAllPoints()
        tabButton:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        tabButton:Show()
    end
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
    local campfire = NS.CampfireView
    if campfire and campfire:IsShown() then
        campfire:Hide()
        if restoreCraftingPage and frame and frame.CraftingPage and
            not (frame.BookPage and frame.BookPage:IsShown()) and frame.selectedSkillLine then
            frame.CraftingPage:Show()
        end
        restoreNativeHeader(frame)
    end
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
    if NS.CampfireView and NS.CampfireView.Create then NS.CampfireView.Create(frame) end

    if not campfireTabButton then
        campfireTabButton = CreateFrame("Frame", nil, frame, "ProfessionsFrameRightTabTemplateWrapper")
        campfireTabButton.iconTexture = "Interface/Icons/Spell_Fire_Fire"
        if campfireTabButton.Icon then campfireTabButton.Icon:SetTexture(campfireTabButton.iconTexture) end
        campfireTabButton:SetChecked(false)
        campfireTabButton.tooltipText = "Feu de camp"
        campfireTabButton.OnClick = function(button)
            if button.IsEnabled and not button:IsEnabled() then return end
            if frame.BookPage and frame.BookPage.IsShown and frame.BookPage:IsShown() then frame.BookPage:Hide() end
            if frame.CraftingPage and frame.CraftingPage.IsShown then frame.CraftingPage:Hide() end
            if view:IsShown() then view:Hide() end
            if frame.ProfessionsOverviewTab and frame.ProfessionsOverviewTab.SetChecked then
                frame.ProfessionsOverviewTab:SetChecked(false)
            end
            for _, professionTab in ipairs(frame.rightProfessionTabs or {}) do
                if professionTab.SetChecked then professionTab:SetChecked(false) end
            end
            if frame.SetTitle then frame:SetTitle("Feu de camp") end
            if frame.SetPortraitToAsset then frame:SetPortraitToAsset("Interface\\Icons\\Spell_Fire_Fire") end
            NS.CampfireView:Show()
        end
        if NS.CampfireView then NS.CampfireView:SetTabButton(campfireTabButton) end
    end

    if not tabButton then
        tabButton = CreateFrame("Frame", nil, frame, "ProfessionsFrameRightTabTemplateWrapper")
        -- Forever applies the wrapper's interior size and crop in SetChecked.
        tabButton:SetChecked(false)
        tabButton.tooltipText = "Réputation des marchands"
        tabButton.OnClick = function(button)
            if button.IsEnabled and not button:IsEnabled() then return end
            if frame.BookPage and frame.BookPage.IsShown and frame.BookPage:IsShown() then frame.BookPage:Hide() end
            if frame.CraftingPage and frame.CraftingPage.IsShown then frame.CraftingPage:Hide() end
            if NS.CampfireView and NS.CampfireView:IsShown() then NS.CampfireView:Hide() end
            if frame.ProfessionsOverviewTab and frame.ProfessionsOverviewTab.SetChecked then
                frame.ProfessionsOverviewTab:SetChecked(false)
            end
            for _, professionTab in ipairs(frame.rightProfessionTabs or {}) do
                if professionTab.SetChecked then professionTab:SetChecked(false) end
            end
            applyMerchantIdentity()
            view:Show()
            syncMerchantHeader(frame)
            refresh()
        end
        view:SetTabButton(tabButton)
    end

    applyMerchantIdentity()
    updateTabAnchor(frame)
    installNativeSelectionListeners(frame)
    refresh()
    return true
end

function NS.NavigateToMerchantReputationItem(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return false end
    local frame = ProfessionsFrame
    if not frame and C_AddOns and type(C_AddOns.LoadAddOn) == "function" then
        C_AddOns.LoadAddOn("Blizzard_Professions")
        frame = ProfessionsFrame
    elseif not frame and type(LoadAddOn) == "function" then
        LoadAddOn("Blizzard_Professions")
        frame = ProfessionsFrame
    end
    if not frame then return false end
    if not frame.IsShown or not frame:IsShown() then
        if type(ShowUIPanel) == "function" then ShowUIPanel(frame)
        elseif type(frame.Show) == "function" then frame:Show() end
    end
    if not initialize() then return false end
    refresh()
    local view = NS.MerchantReputationView
    if view and not view:IsShown() and tabButton and type(tabButton.OnClick) == "function" then
        tabButton.OnClick(tabButton)
    end
    return view and view.NavigateToItem and view:NavigateToItem(itemID) or false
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
driver:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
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
    if event == "PLAYER_LOGIN" or (event == "CURRENCY_DISPLAY_UPDATE" and
        (loadedAddon == nil or loadedAddon == MERCHANT_FAVOR_CURRENCY_ID)) then
        applyMerchantIdentity()
    end
    if frame then updateTabAnchor(frame) end
    if frame and (event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or
        event == "SKILL_LINES_CHANGED" or event == "PLAYER_LOGIN" or event == "UNIT_FACTION" or
        event == "ADDON_LOADED") then
        syncMerchantHeader(frame)
    end
    if NS.CampfireView and NS.CampfireView:IsShown() then
        syncMerchantHeader(frame)
        if NS.CampfireView.Refresh then NS.CampfireView:Refresh() end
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
