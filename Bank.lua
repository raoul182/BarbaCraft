local _, NS = ...

local CHARACTER_BANK_TYPE = Enum and Enum.BankType and Enum.BankType.Character
local bankOpen = false
local scanTicket = 0
local bankFrame = CreateFrame("Frame")

local function report(key, message)
    if NS.ReportIssue then NS.ReportIssue(key, message) end
end

local function characterIdentity()
    local name, realm = UnitName and UnitName("player")
    if not realm or realm == "" then
        realm = GetRealmName and GetRealmName() or "unknown-realm"
    end
    local guid = UnitGUID and UnitGUID("player") or "unknown-guid"
    return tostring(realm) .. ":" .. tostring(name or "unknown-player") .. ":" .. tostring(guid)
end

local function ensureDatabase()
    if type(BarbaCraftDB) ~= "table" then BarbaCraftDB = {} end
    local identity = characterIdentity()
    if BarbaCraftDB.characterKey ~= nil and BarbaCraftDB.characterKey ~= identity then
        BarbaCraftDB = {}
    end
    BarbaCraftDB.characterKey = identity
    BarbaCraftDB.schema = 1
    if type(BarbaCraftDB.bank) ~= "table" then
        BarbaCraftDB.bank = { known = false, counts = {}, verifiedAt = nil, tabIDs = {} }
    end
    if type(BarbaCraftDB.bank.counts) ~= "table" then BarbaCraftDB.bank.counts = {} end
    if type(BarbaCraftDB.bank.known) ~= "boolean" then BarbaCraftDB.bank.known = false end
    NS.BankDB = BarbaCraftDB.bank
end

function NS.GetVerifiedBankItemCounts()
    local data = NS.BankDB
    if data and data.known == true and type(data.counts) == "table" then
        return data.counts
    end
    return nil
end

function NS.GetBankSnapshotStatus()
    local data = NS.BankDB
    if not data then return { known = false, verifiedAt = nil } end
    return { known = data.known == true, verifiedAt = data.verifiedAt, tabIDs = data.tabIDs }
end

local function getOwnedCharacterTabs()
    if not Enum or not Enum.BagIndex or not C_Bank or type(C_Bank.FetchPurchasedBankTabIDs) ~= "function" then
        return nil
    end
    local allowed = {}
    for index = 1, 9 do
        local id = Enum.BagIndex["CharacterBankTab_" .. index]
        if type(id) == "number" then allowed[id] = true end
    end
    local ok, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, CHARACTER_BANK_TYPE)
    if not ok or type(ids) ~= "table" then return nil end

    local result, seen = {}, {}
    for _, id in ipairs(ids) do
        if type(id) ~= "number" or not allowed[id] then return nil end
        if not seen[id] then
            result[#result + 1] = id
            seen[id] = true
        end
    end
    if #result == 0 then return nil end
    return result
end

local function scanTab(counts, tabID)
    if not C_Container or type(C_Container.GetContainerNumSlots) ~= "function" or
        type(C_Container.GetContainerItemInfo) ~= "function" then
        return false
    end
    local slotsOK, slotCount = pcall(C_Container.GetContainerNumSlots, tabID)
    if not slotsOK or type(slotCount) ~= "number" or slotCount < 0 or slotCount ~= math.floor(slotCount) then
        return false
    end
    for slot = 1, slotCount do
        local infoOK, info = pcall(C_Container.GetContainerItemInfo, tabID, slot)
        if not infoOK then return false end
        if info ~= nil then
            if type(info) ~= "table" or type(info.itemID) ~= "number" or info.itemID <= 0 or
                type(info.stackCount) ~= "number" or info.stackCount < 1 or info.stackCount ~= math.floor(info.stackCount) then
                return false
            end
            counts[info.itemID] = (counts[info.itemID] or 0) + info.stackCount
        end
    end
    return true
end

function NS.ScanCharacterBank()
    if not bankOpen then return false end
    if not NS.BankDB then ensureDatabase() end
    if type(CHARACTER_BANK_TYPE) ~= "number" then
        report("bank-type", "Type de banque personnelle indisponible")
        return false
    end
    if not C_Bank or type(C_Bank.CanViewBank) ~= "function" then
        report("bank-api", "API de lecture de la banque indisponible")
        return false
    end

    local canViewOK, canView = pcall(C_Bank.CanViewBank, CHARACTER_BANK_TYPE)
    if not canViewOK or canView ~= true then
        report("bank-access", "Accès à la banque personnelle non confirmé")
        return false
    end

    local tabIDs = getOwnedCharacterTabs()
    if not tabIDs then
        report("bank-tabs", "Onglets personnels accessibles non déterminés")
        return false
    end

    local counts = {}
    for _, tabID in ipairs(tabIDs) do
        if not scanTab(counts, tabID) then
            report("bank-read", "Lecture incomplète de la banque personnelle")
            return false
        end
    end

    NS.BankDB.counts = counts
    NS.BankDB.tabIDs = tabIDs
    NS.BankDB.known = true
    NS.BankDB.verifiedAt = time and time() or 0
    NS.BankDB.schema = 1
    if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
    if NS.RefreshOpenComponentUtilityDetail then NS.RefreshOpenComponentUtilityDetail() end
    if NS.RefreshComponentDetails then
        local frame = ProfessionsFrame
        local form = frame and frame.CraftingPage and frame.CraftingPage.SchematicForm
        if form then NS.RefreshComponentDetails(form) end
    end
    return true
end

local function queueScan(delay)
    if not bankOpen then return end
    scanTicket = scanTicket + 1
    local thisTicket = scanTicket
    local function run()
        if thisTicket ~= scanTicket or not bankOpen then return end
        if not NS.ScanCharacterBank() and NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
    end
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay or 0, run)
    else
        run()
    end
end

local function invalidateAndQueue(delay)
    if NS.BankDB then NS.BankDB.known = false end
    if bankOpen then queueScan(delay) end
    if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
    if NS.RefreshOpenComponentUtilityDetail then NS.RefreshOpenComponentUtilityDetail() end
end

bankFrame:RegisterEvent("PLAYER_LOGIN")
bankFrame:RegisterEvent("BANKFRAME_OPENED")
bankFrame:RegisterEvent("BANKFRAME_CLOSED")
bankFrame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
bankFrame:RegisterEvent("BANK_TABS_CHANGED")
bankFrame:RegisterEvent("BANK_TAB_SETTINGS_UPDATED")
bankFrame:RegisterEvent("BANK_BAG_SLOT_FLAGS_UPDATED")
bankFrame:RegisterEvent("BAG_UPDATE_DELAYED")
bankFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ensureDatabase()
        return
    end
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        queueScan(0.2)
        return
    end
    if event == "BANKFRAME_CLOSED" then
        bankOpen = false
        scanTicket = scanTicket + 1
        if NS.RequestRowRefresh then NS.RequestRowRefresh(false) end
        return
    end
    if event == "PLAYERBANKSLOTS_CHANGED" or event == "BANK_TABS_CHANGED" or
        event == "BANK_TAB_SETTINGS_UPDATED" or event == "BANK_BAG_SLOT_FLAGS_UPDATED" then
        invalidateAndQueue(0.1)
        return
    end
    if event == "BAG_UPDATE_DELAYED" and bankOpen then
        invalidateAndQueue(0.1)
    end
end)
