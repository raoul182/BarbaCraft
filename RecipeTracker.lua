local _, NS = ...

-- Blizzard owns the native tracked recipes and all ObjectiveTracker state.
-- This panel only reads the tracked IDs and renders BarbaCraft's stock totals.
local panel, scroll, content, summary
local requestedItemNames = {}

local function createPanel()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 28, -155)
    panel:SetSize(280, 50)
    panel:SetClampedToScreen(true)

    local background = panel:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, 0.72)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, -8)
    title:SetText("BarbaCraft · Recettes suivies")

    scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -27)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local offset = self:GetVerticalScroll() - delta * 24
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), offset)))
    end)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(242, 1)
    scroll:SetScrollChild(content)
    summary = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT")
    summary:SetWidth(242)
    summary:SetJustifyH("LEFT")
    summary:SetWordWrap(true)
end

local function itemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if type(name) == "string" and name ~= "" then return name end
    if C_Item and C_Item.RequestLoadItemDataByID and not requestedItemNames[itemID] then
        requestedItemNames[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return ("Objet %d"):format(itemID)
end

local function appendRecipe(lines, recipeID, bags, bank)
    local required = NS.GetBagRecipePlan(recipeID)
    local plan = required and NS.GetRecipeMaterialPlan(recipeID)
    local counts = plan and NS.CombineItemCountsForPlan(plan, bags, bank)
    if not counts then return end

    local recipe = C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(recipeID)
    local recipeName = recipe and recipe.name or ("Recette %d"):format(recipeID)
    local craftable = NS.CountCraftsWithVendorSupplies(plan, counts)
    if craftable == NS.UNBOUNDED_CRAFTS then
        recipeName = recipeName .. " [∞]"
    elseif type(craftable) == "number" then
        recipeName = recipeName .. (" [%d]"):format(craftable)
    end
    if #lines > 0 then lines[#lines + 1] = "" end
    lines[#lines + 1] = recipeName

    local items = {}
    for itemID in pairs(required) do items[#items + 1] = itemID end
    table.sort(items)
    for _, itemID in ipairs(items) do
        lines[#lines + 1] = ("  %s  %d/%d"):format(itemName(itemID), counts[itemID], required[itemID])
    end
end

function NS.RefreshProfessionTracker()
    local tracked = C_TradeSkillUI and C_TradeSkillUI.GetRecipesTracked and C_TradeSkillUI.GetRecipesTracked(false)
    local lines = {}
    if type(tracked) == "table" and #tracked > 0 then
        local bags, bank = NS.GetCarriedItemCounts(), NS.GetVerifiedBankItemCounts()
        if type(bags) == "table" then
            for _, recipeID in ipairs(tracked) do appendRecipe(lines, recipeID, bags, bank) end
        end
    end
    if #lines == 0 then
        if panel then panel:Hide() end
        return
    end

    if not panel then createPanel() end
    summary:SetText(table.concat(lines, "\n"))
    local height = math.max(14, math.ceil(summary:GetStringHeight()))
    content:SetHeight(height)
    panel:SetHeight(35 + math.min(height, 220))
    scroll:UpdateScrollChildRect()
    scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()))
    panel:Show()
end

local events = CreateFrame("Frame")
events:RegisterEvent("TRACKED_RECIPE_UPDATE")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function(_, event, itemID, success)
    if event == "TRACKED_RECIPE_UPDATE" or (success and requestedItemNames[itemID]) then
        NS.RequestRowRefresh(false)
    end
end)
