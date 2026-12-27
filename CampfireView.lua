local _, NS = ...

local View = { entries = {}, rows = {}, recipeInfoCache = {}, collapsed = {} }
NS.CampfireView = View

-- Individually identified recipes from the Forever 1.60.1.71346 numeric
-- catalog. The list is deliberately partial: absent equipment stays absent
-- until its recipe/output relationship is confirmed for Forever.
local equipment = {
    { recipeID = 1230564, professionID = 171, name = "Puits de mana", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263005, professionID = 171, name = "Fermenteur", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263078, itemID = 279990, professionID = 171, name = "Laboratoire d’alchimie", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1230171, professionID = 164, name = "Meule d’affûtage", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263041, professionID = 164, name = "Enclume", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263073, itemID = 279955, professionID = 164, name = "Forge magistrale", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1230643, professionID = 333, name = "Luth enchanté", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263056, itemID = 279985, professionID = 333, name = "Récupérateur arcanique", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263082, itemID = 279987, professionID = 333, name = "Forge arcanique", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1230656, professionID = 202, name = "Robot de réactifs", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263034, professionID = 202, name = "Robot de réparation", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263083, itemID = 279989, professionID = 202, name = "Établi d’anarchiste", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1229705, professionID = 182, name = "Bougie d’encens", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1262980, professionID = 182, name = "Serre", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263070, itemID = 279947, professionID = 182, name = "Hybrideur de graines", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263079, itemID = 279945, professionID = 165, name = "Machine à coudre", rank = 3, rankVerified = true, source = "Foreverhead guide; item replaces lower campsite tiers" },
    { recipeID = 1263031, itemID = 279941, professionID = 165, name = "Râtelier de tannage", rank = 2, rankVerified = true, learnItemID = 273096,
        source = "Foreverhead spell page: skill 125, reagents and May be placed over a Camp Tent" },
    { recipeID = 1229432, itemID = 279978, professionID = 165, name = "Tente du camp", rank = 1, rankVerified = true,
        source = "Foreverhead spell page and item page: Leatherworking 20; base tier" },
    { recipeID = 1230161, professionID = 186, name = "Lodestone", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1262975, professionID = 186, name = "Jardin de rocaille", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263071, itemID = 279952, professionID = 186, name = "Fonderie en fusion", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263425, professionID = 197, name = "Bannière de faction", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead 1.60.1; item product may vary by faction" },
    { recipeID = 1263032, itemID = 279943, professionID = 197, name = "Rouet", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263080, itemID = 279959, professionID = 197, name = "Métier à tisser", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1229737, itemID = 279981, professionID = 185, name = "Feu de camp basique", rank = 1, rankVerified = true, skillRequired = 1, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1283400, professionID = 185, name = "Feu de camp de compagnon", rank = 2, rankVerified = true, skillRequired = 90, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1291341, professionID = 185, name = "Feu de camp expert", rank = 3, rankVerified = true, skillRequired = 200, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1262978, professionID = 185, name = "Festin de Cookie", source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1263067, itemID = 279982, professionID = 185, name = "Four en fer", source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
    { recipeID = 1230117, itemID = 279968, professionID = 129, name = "Trousse de premiers soins", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead spell/item pages" },
    { recipeID = 1262996, itemID = 279940, professionID = 129, name = "Étude des toxines", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead spell/item pages; replaces First Aid Kit" },
    { recipeID = 1263001, itemID = 279951, professionID = 129, name = "Laboratoire du médecin de peste", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead spell/item pages; replaces First Aid Kit" },
    { recipeID = 1229745, itemID = 279967, professionID = 356, name = "Bocal à poissons", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead spell/item pages" },
    { recipeID = 1262990, itemID = 279965, professionID = 356, name = "Râtelier de pêche", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead spell/item pages; replaces Fish Bowl" },
    { recipeID = 1262998, itemID = 279966, professionID = 356, name = "Hutte de pêche", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead spell/item pages; replaces Fish Bowl" },
    { recipeID = 1229517, itemID = 279979, professionID = 393, name = "Chaise de camp", rank = 1, rankVerified = true, skillRequired = 20, source = "Foreverhead spell/item pages" },
    { recipeID = 1262985, itemID = 279969, professionID = 393, name = "Guide de terrain", rank = 2, rankVerified = true, skillRequired = 140, source = "Foreverhead spell/item pages; replaces Camp Chair" },
    { recipeID = 1262982, itemID = 279938, professionID = 393, name = "Établi de trappeur", rank = 3, rankVerified = true, skillRequired = 300, source = "Foreverhead 1.60.1; RecipeCatalog 1.60.1.71346" },
}
for index, entry in ipairs(equipment) do
    entry.catalogOrder = index
    local profession = NS.RecipeCatalog and NS.RecipeCatalog.professions and NS.RecipeCatalog.professions[entry.professionID]
    local recipe = profession and profession.recipes and profession.recipes[entry.recipeID]
    if recipe and recipe.outputStatus == "verified" then
        entry.itemID = entry.itemID or recipe.outputItemID
        entry.skillRequired = entry.skillRequired or recipe.skillRequired
        entry.outputSourceBuild = "1.60.1.71346"
    end
end
NS.CampfireEquipmentCandidates = equipment

function NS.GetCampfireCatalogCoverage()
    local coverage = {}
    for _, professionID in ipairs({ 171, 164, 333, 202, 182, 165, 186, 197, 185, 129, 356, 393 }) do
        coverage[professionID] = { count = 0, ranked = 0 }
    end
    for _, entry in ipairs(equipment) do
        local item = coverage[entry.professionID]
        if item then
            item.count = item.count + 1
            if entry.rankVerified then item.ranked = item.ranked + 1 end
        end
    end
    return coverage, #equipment
end

local professionLabels = {
    [171] = "Alchimie", [164] = "Forge", [333] = "Enchantement", [202] = "Ingénierie",
    [182] = "Herboristerie", [165] = "Travail du cuir", [186] = "Minage",
    [197] = "Couture", [185] = "Cuisine", [129] = "Secourisme", [393] = "Dépeçage", [356] = "Pêche",
}

function NS.IsCampfireRecipeLearnedState(value)
    if type(value) ~= "table" then return "unknown" end
    local learned = value.learned
    if learned == nil then learned = value.isLearned end
    if type(learned) ~= "boolean" then return "unknown" end
    return learned and "learned" or "unlearned"
end

function NS.ResolveCampfireSourceText(recipeID, recipeInfo, sourceAPI)
    if NS.IsCampfireRecipeLearnedState(recipeInfo) ~= "unlearned" then return nil end
    sourceAPI = sourceAPI or (C_TradeSkillUI and C_TradeSkillUI.GetRecipeSourceText)
    if type(sourceAPI) == "function" then
        local ok, text = pcall(sourceAPI, recipeID)
        if ok and type(text) == "string" and text ~= "" then return text end
    end
    return "Provenance inconnue"
end

local function knownProfessionIDs()
    local result = {}
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetAllProfessionTradeSkillLines) ~= "function" or
        type(C_TradeSkillUI.GetProfessionInfoBySkillLineID) ~= "function" then return result end
    local ok, lines = pcall(C_TradeSkillUI.GetAllProfessionTradeSkillLines)
    if not ok or type(lines) ~= "table" then return result end
    for _, skillLineID in ipairs(lines) do
        local infoOK, info = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, skillLineID)
        if infoOK and type(info) == "table" and type(info.professionID) == "number" and
            type(info.skillLevel) == "number" and info.skillLevel > 0 then
            result[info.professionID] = true
        end
    end
    local current = ProfessionsFrame and ProfessionsFrame.professionInfo
    if type(current) == "table" and type(current.professionID) == "number" and current.professionID > 0 and
        (type(current.skillLevel) ~= "number" or current.skillLevel > 0) then
        result[current.professionID] = true
    end
    return result
end

function NS.BuildCampfireEntries(known, recipeInfoByID, showLearned, showUnlearned)
    local result = {}
    known = type(known) == "table" and known or {}
    if showLearned == nil then showLearned = true end
    if showUnlearned == nil then showUnlearned = true end
    for _, entry in ipairs(equipment) do
        local info = type(recipeInfoByID) == "table" and recipeInfoByID[entry.recipeID] or nil
        if known[entry.professionID] then
            local copy = {}
            for key, value in pairs(entry) do copy[key] = value end
            copy.recipeInfo = info
            if type(info) == "table" and type(info.outputItemID) == "number" and info.outputItemID > 0 then
                copy.itemID = copy.itemID or info.outputItemID
            end
            copy.learnedState = NS.IsCampfireRecipeLearnedState(info)
            local visible = copy.learnedState == "learned" and showLearned or
                copy.learnedState == "unlearned" and showUnlearned or
                copy.learnedState == "unknown" and showLearned and showUnlearned
            if visible then result[#result + 1] = copy end
        end
    end
    table.sort(result, function(a, b)
        if a.professionID ~= b.professionID then return a.professionID < b.professionID end
        if a.rankVerified and b.rankVerified and a.rank ~= b.rank then return a.rank > b.rank end
        if a.rankVerified ~= b.rankVerified then return a.rankVerified == true end
        return (a.catalogOrder or 0) < (b.catalogOrder or 0)
    end)
    return result
end

local refreshContent

function NS.ResolveCampfireItemName(itemID, fallback, getName, requestLoad)
    getName = getName or (C_Item and C_Item.GetItemNameByID)
    requestLoad = requestLoad or (C_Item and C_Item.RequestLoadItemDataByID)
    if type(itemID) == "number" and type(getName) == "function" then
        local ok, name = pcall(getName, itemID)
        if ok and type(name) == "string" and name ~= "" then return name end
        if type(requestLoad) == "function" then pcall(requestLoad, itemID) end
    end
    return fallback
end

local function itemName(itemID, fallback)
    return NS.ResolveCampfireItemName(itemID, fallback)
end

local itemDataDriver = type(CreateFrame) == "function" and CreateFrame("Frame")
if itemDataDriver then
    if type(itemDataDriver.RegisterEvent) == "function" then pcall(itemDataDriver.RegisterEvent, itemDataDriver, "ITEM_DATA_LOAD_RESULT") end
    if type(itemDataDriver.SetScript) == "function" then
        itemDataDriver:SetScript("OnEvent", function(_, _, itemID)
            if type(itemID) == "number" and View.frame and View.frame:IsShown() then refreshContent(View) end
        end)
    end
end

local function makeScroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    return scroll, content
end

refreshContent = function(self)
    if not self.frame then return end
    local known = knownProfessionIDs()
    local recipeInfos = {}
    for _, candidate in ipairs(equipment) do
        if C_TradeSkillUI and type(C_TradeSkillUI.GetRecipeInfo) == "function" then
            local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, candidate.recipeID)
            if ok and type(info) == "table" then
                recipeInfos[candidate.recipeID] = info
                self.recipeInfoCache[candidate.recipeID] = info
            elseif self.recipeInfoCache[candidate.recipeID] then
                recipeInfos[candidate.recipeID] = self.recipeInfoCache[candidate.recipeID]
            end
        end
    end
    local saved = NS.GetSavedProfessionFilter and NS.GetSavedProfessionFilter("campfire:recipes")
    if saved then
        self.showLearned = saved.showLearned
        self.showUnlearned = saved.showUnlearned
    end
    if type(self.showLearned) ~= "boolean" then self.showLearned = true end
    if type(self.showUnlearned) ~= "boolean" then self.showUnlearned = true end
    self.entries = NS.BuildCampfireEntries(known, recipeInfos, self.showLearned, self.showUnlearned)
    for _, row in ipairs(self.rows) do row:Hide() end
    wipe(self.rows)
    local y = -6
    local currentProfession
    self.recipeRows = {}
    local searchText = self.searchBox and string.lower(self.searchBox:GetText() or "") or ""
    local matchingEntries = {}
    for _, entry in ipairs(self.entries) do
        local searchable = string.lower((itemName(entry.itemID, entry.name) or "") .. " " ..
            (professionLabels[entry.professionID] or ""))
        if searchText == "" or searchable:find(searchText, 1, true) then matchingEntries[#matchingEntries + 1] = entry end
    end
    for _, entry in ipairs(matchingEntries) do
        if currentProfession ~= entry.professionID then
            currentProfession = entry.professionID
            local header = CreateFrame("Button", nil, self.listContent, "ProfessionsRecipeListCategoryTemplate")
            header:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 0, y)
            header:SetPoint("RIGHT", self.listContent, "RIGHT", -3, 0)
            header:SetHeight(25)
            header.ButtonText:SetText(professionLabels[entry.professionID] or
                (entry.recipeInfo and entry.recipeInfo.professionName) or "Métier")
            if header.RankBar then header.RankBar:Hide() end
            local headerProfessionID = entry.professionID
            if header.CollapseButton then header.CollapseButton:Show() end
            header:SetScript("OnClick", function()
                self.collapsed[headerProfessionID] = not self.collapsed[headerProfessionID]
                refreshContent(self)
            end)
            if header.CollapseButton and header.CollapseButton.UpdateCollapsedState then
                header.CollapseButton:UpdateCollapsedState(self.collapsed[entry.professionID] == true)
            end
            header:Show()
            self.rows[#self.rows + 1] = header
            y = y - 26
        end
        if self.collapsed[entry.professionID] then
            -- The category header remains visible; the entire recipe group is collapsed.
        else
        local row = CreateFrame("Button", nil, self.listContent)
        row:SetHeight(25)
        row:SetPoint("TOPLEFT", self.listContent, "TOPLEFT", 8, y)
        row:SetPoint("RIGHT", self.listContent, "RIGHT", -4, 0)
        row.entry = entry
        row.Icon = row:CreateTexture(nil, "ARTWORK")
        row.Icon:SetSize(20, 20)
        row.Icon:SetPoint("LEFT", 0, 0)
        row.Label = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        row.Label:SetPoint("LEFT", row.Icon, "RIGHT", 5, 0)
        row.Label:SetPoint("RIGHT", -3, 0)
        row.Label:SetJustifyH("LEFT")
        row.Label:SetJustifyV("TOP")
        row.Label:SetWordWrap(true)
        row.Icon:SetTexture((entry.recipeInfo and entry.recipeInfo.icon) or
            (type(entry.itemID) == "number" and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(entry.itemID)) or
            "Interface\\Icons\\INV_Misc_QuestionMark")
        row.Label:SetText(itemName(entry.itemID, entry.name))
        local labelHeight = row.Label.GetStringHeight and row.Label:GetStringHeight() or 16
        row:SetHeight(math.max(25, labelHeight + 4))
        row.Icon:ClearAllPoints()
        row.Icon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
        row:SetScript("OnEnter", function(button)
            if button.entry.itemID and GameTooltip and GameTooltip.SetOwner and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink("item:" .. tostring(button.entry.itemID))
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        if entry.learnedState == "unlearned" then
            row.Label:SetTextColor(0.55, 0.55, 0.55)
            row.Strike = row:CreateTexture(nil, "OVERLAY")
            row.Strike:SetColorTexture(0.48, 0.48, 0.48, 0.9)
            row.Strike:SetHeight(1)
            row.Strike:SetPoint("LEFT", row.Label, "LEFT", 0, 0)
            row.Strike:SetPoint("RIGHT", row.Label, "RIGHT", -2, 0)
            row.Strike:Show()
        elseif entry.learnedState == "unknown" then
            row.Label:SetTextColor(0.85, 0.85, 0.85)
        end
        row:SetScript("OnClick", function(button)
            self.selected = button.entry
            self:RefreshDetails()
            for _, visible in ipairs(self.recipeRows) do
                if visible.Selected then visible.Selected:Hide() end
            end
            if button.Selected then button.Selected:Show() end
        end)
        row.Selected = row:CreateTexture(nil, "OVERLAY")
        row.Selected:SetAtlas("Professions_Recipe_Active")
        row.Selected:SetAllPoints(row)
        if self.selected == entry then row.Selected:Show() else row.Selected:Hide() end
        local highlight = row:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAtlas("Professions_Recipe_Hover")
        highlight:SetAllPoints(row)
        row:Show()
        self.rows[#self.rows + 1] = row
        self.recipeRows[#self.recipeRows + 1] = row
        y = y - row:GetHeight() - 3
        end
    end
    local selectedVisible = false
    for _, entry in ipairs(matchingEntries) do
        if entry == self.selected then selectedVisible = true; break end
    end
    if not selectedVisible then self.selected = nil end
    self.listContent:SetHeight(math.max(1, -y + 6))
    if self.listScroll and type(self.listScroll.UpdateScrollChildRect) == "function" then
        self.listScroll:UpdateScrollChildRect()
    end
    self:RefreshDetails()
end

function View:SetLearningFilters(learned, unlearned)
    self.showLearned, self.showUnlearned = learned == true, unlearned == true
    if NS.SaveProfessionFilter then NS.SaveProfessionFilter("campfire:recipes", self.showLearned, self.showUnlearned) end
    refreshContent(self)
end

function View:RefreshDetails()
    if not self.detailText then return end
    local entry = self.selected
    if not entry then
        self.detailIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        self.detailTitle:SetText("Équipement de campement")
        self.detailText:SetText("Sélectionnez un plan confirmé pour afficher ses composants et son état.")
        self.detailText:SetHeight(32)
        self.detailContent:SetHeight(32)
        if self.detailScroll and type(self.detailScroll.UpdateScrollChildRect) == "function" then self.detailScroll:UpdateScrollChildRect() end
        self.openButton:Disable()
        return
    end
    self.detailIcon:SetTexture((entry.itemID and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(entry.itemID)) or
        "Interface\\Icons\\INV_Misc_QuestionMark")
    self.detailTitle:SetText(itemName(entry.itemID, entry.name))
    local state = entry.learnedState == "learned" and "Plan connu" or
        entry.learnedState == "unlearned" and "Plan non appris" or "État d’apprentissage indéterminé"
    local lines = { state, professionLabels[entry.professionID] or "Métier" }
    local bags = NS.GetCarriedItemCounts and NS.GetCarriedItemCounts()
    local bank = NS.GetVerifiedBankItemCounts and NS.GetVerifiedBankItemCounts()
    local plan = entry.learnedState == "learned" and NS.GetRecipeMaterialPlan and NS.GetRecipeMaterialPlan(entry.recipeID)
    if entry.learnedState == "unlearned" then
        if type(entry.recipeInfo) == "table" and type(entry.recipeInfo.requiredSkill) == "number" then
            lines[#lines + 1] = "Niveau de métier requis : " .. tostring(entry.recipeInfo.requiredSkill)
        elseif entry.skillRequired then
            lines[#lines + 1] = "Niveau de métier requis : " .. tostring(entry.skillRequired)
        end
        local sourceText = NS.ResolveCampfireSourceText(entry.recipeID, entry.recipeInfo)
        lines[#lines + 1] = "Obtention : " .. (sourceText or "Provenance inconnue")
        if entry.learnItemID then
            lines[#lines + 1] = "Objet d’apprentissage confirmé : " .. itemName(entry.learnItemID, "objet " .. tostring(entry.learnItemID))
        end
    elseif entry.learnedState == "unknown" then
        lines[#lines + 1] = "État d’apprentissage indisponible; les informations de fabrication ne sont pas affichées."
        if entry.rankVerified then lines[#lines + 1] = "Rang d’amélioration confirmé : " .. tostring(entry.rank) end
    else
        local bagOutput = entry.itemID and type(bags) == "table" and (bags[entry.itemID] or 0) or "?"
        local bankOutput = entry.itemID and type(bank) == "table" and (bank[entry.itemID] or 0) or "?"
        lines[#lines + 1] = "Possédé : " .. tostring(bagOutput) .. " dans les sacs · " .. tostring(bankOutput) .. " en banque"
    end
    if type(plan) == "table" then
        lines[#lines + 1] = "Composants"
        for _, slot in ipairs(plan) do
            local options = {}
            for _, itemID in ipairs(slot.itemIDs or {}) do
                options[#options + 1] = itemName(itemID, "Objet " .. tostring(itemID))
            end
            local missing = "?"
            if type(bags) == "table" and type(bank) == "table" and type(slot.itemIDs) == "table" and #slot.itemIDs == 1 then
                local itemID = slot.itemIDs[1]
                missing = tostring(math.max(0, (slot.quantity or 0) - (bags[itemID] or 0) - (bank[itemID] or 0)))
            end
            lines[#lines + 1] = tostring(slot.quantity or "?") .. " × " .. table.concat(options, " ou ") .. " · manquant : " .. missing
        end
        local combined = type(bags) == "table" and NS.CombineItemCountsForPlan and NS.CombineItemCountsForPlan(plan, bags, bank)
        local potential = combined and NS.CountCraftsWithVendorSupplies and NS.CountCraftsWithVendorSupplies(plan, combined)
        if type(potential) == "number" then lines[#lines + 1] = "Fabrications potentielles : " .. tostring(potential) end
    end
    if entry.learnedState == "learned" then
        local stationRequirements = NS.GetRecipeCampStationRequirements and NS.GetRecipeCampStationRequirements(entry.recipeID)
        if type(stationRequirements) == "table" and #stationRequirements > 0 then
            local names = {}
            for _, station in ipairs(stationRequirements) do names[#names + 1] = station.name end
            lines[#lines + 1] = "Poste requis : " .. table.concat(names, ", ")
        end
    end
    self.detailText:SetText(table.concat(lines, "\n"))
    local detailHeight = self.detailText.GetStringHeight and self.detailText:GetStringHeight() or math.max(24, #lines * 18)
    self.detailText:SetHeight(math.max(24, detailHeight))
    self.detailContent:SetHeight(math.max(24, detailHeight))
    if self.detailScroll and type(self.detailScroll.UpdateScrollChildRect) == "function" then self.detailScroll:UpdateScrollChildRect() end
    if entry.learnedState == "learned" and C_TradeSkillUI and type(C_TradeSkillUI.OpenRecipe) == "function" then
        self.openButton:Enable()
    else
        self.openButton:Disable()
    end
end

function View:Refresh()
    refreshContent(self)
end

function View:SetTabButton(button) self.tabButton = button end
function View:IsShown() return self.frame and self.frame:IsShown() or false end
function View:Show()
    if not self.frame then return false end
    self.frame:Show()
    if self.tabButton then self.tabButton:SetChecked(true) end
    refreshContent(self)
    return true
end
function View:Hide()
    if self.frame then self.frame:Hide() end
    if self.tabButton then self.tabButton:SetChecked(false) end
end

function View.Create(professionsFrame)
    if View.frame or not professionsFrame or not professionsFrame.CraftingPage or not professionsFrame.CraftingPage.SchematicForm or
        type(NS.CreateCustomProfessionPage) ~= "function" then return View.frame end
    local frame, left, right = NS.CreateCustomProfessionPage(professionsFrame)
    View.frame, View.left, View.right = frame, left, right
    View.listScroll, View.listContent = makeScroll(left)
    View.filterDropdown = CreateFrame("DropdownButton", nil, left, "WowStyle1FilterDropdownTemplate")
    View.filterDropdown:SetPoint("TOPRIGHT", left, "TOPRIGHT", -8, -8)
    View.filterDropdown:SetupMenu(function(_, rootDescription)
        rootDescription:SetTag("MENU_PROFESSIONS_FILTER")
        rootDescription:CreateCheckbox("Plans connus", function() return View.showLearned end, function()
            View:SetLearningFilters(not View.showLearned, View.showUnlearned)
            return MenuResponse and MenuResponse.Refresh
        end)
        rootDescription:CreateCheckbox("Plans non appris", function() return View.showUnlearned end, function()
            View:SetLearningFilters(View.showLearned, not View.showUnlearned)
            return MenuResponse and MenuResponse.Refresh
        end)
    end)
    View.searchBox = CreateFrame("EditBox", nil, left, "SearchBoxTemplate")
    View.searchBox:SetAutoFocus(false)
    View.searchBox:SetPoint("TOPLEFT", left, "TOPLEFT", 13, -8)
    View.searchBox:SetPoint("RIGHT", View.filterDropdown, "LEFT", -4, 0)
    View.searchBox:SetHeight(20)
    View.searchBox:HookScript("OnTextChanged", function()
        if View.frame then refreshContent(View) end
    end)
    View.showLearned, View.showUnlearned = true, true
    View.listScroll:SetPoint("TOPLEFT", left, "TOPLEFT", 4, -30)
    View.listScroll:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -4, 4)
    View.detailIcon = right:CreateTexture(nil, "ARTWORK")
    View.detailIcon:SetSize(38, 38)
    View.detailIcon:SetPoint("TOPLEFT", right, "TOPLEFT", 12, -12)
    View.detailTitle = right:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    View.detailTitle:SetPoint("TOPLEFT", View.detailIcon, "TOPRIGHT", 8, -2)
    View.detailTitle:SetPoint("RIGHT", right, "RIGHT", -12, 0)
    View.detailScroll, View.detailContent = makeScroll(right)
    View.detailScroll:SetPoint("TOPLEFT", View.detailIcon, "BOTTOMLEFT", 0, -12)
    View.detailScroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -12, 44)
    View.detailText = View.detailContent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    View.detailText:SetPoint("TOPLEFT", View.detailContent, "TOPLEFT", 0, 0)
    View.detailText:SetPoint("RIGHT", View.detailContent, "RIGHT", 0, 0)
    View.detailText:SetJustifyH("LEFT")
    View.detailText:SetJustifyV("TOP")
    View.detailText:SetWordWrap(true)
    View.detailScroll:SetScript("OnSizeChanged", function(_, width)
        View.detailContent:SetWidth(math.max(1, width - 2))
        if View.frame then View:RefreshDetails() end
    end)
    View.openButton = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    View.openButton:SetSize(190, 24)
    View.openButton:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 12, 12)
    View.openButton:SetText("Ouvrir dans le métier")
    View.openButton:SetScript("OnClick", function()
        local entry = View.selected
        if entry and entry.learnedState == "learned" and C_TradeSkillUI and type(C_TradeSkillUI.OpenRecipe) == "function" then
            -- This navigation is called only from the player's explicit click.
            C_TradeSkillUI.OpenRecipe(entry.recipeID)
            if ProfessionsFrame and ProfessionsFrame.CraftingPage then ProfessionsFrame.CraftingPage:Show() end
            View:Hide()
        end
    end)
    View.recipeInfoCache = {}
    View.collapsed = {}
    View:RefreshDetails()
    return frame
end
