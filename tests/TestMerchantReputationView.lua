local namespace = {}
local objects = {}

local function newObject()
    local object = { scripts = {}, points = {}, shown = false, text = "", width = 0, height = 0 }
    function object:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function object:ClearAllPoints() self.points = {} end
    function object:SetAllPoints() end
    function object:SetWidth(value) self.width = value end
    function object:SetHeight(value) self.height = value end
    function object:SetFrameLevel(value) self.frameLevel = value end
    function object:EnableMouse() end
    function object:EnableMouseWheel() end
    function object:SetAutoFocus() end
    function object:SetTextInsets() end
    function object:SetFontObject() end
    function object:SetJustifyH() end
    function object:SetJustifyV() end
    function object:SetColorTexture() end
    function object:SetSize(width, height) self.width, self.height = width, height end
    function object:SetTexture(value) self.texture = value end
    function object:SetTexCoord() end
    function object:SetText(value) self.text = value end
    function object:GetText() return self.text end
    function object:SetScript(name, callback) self.scripts[name] = callback end
    function object:Show() self.shown = true end
    function object:Hide() self.shown = false end
    function object:IsShown() return self.shown end
    function object:GetFrameLevel() return 100 end
    function object:GetHeight() return self.height end
    function object:GetVerticalScroll() return 0 end
    function object:SetVerticalScroll(value) self.scrollOffset = value end
    function object:SetScrollChild(child) self.scrollChild = child end
    function object:UpdateScrollChildRect() end
    function object:CreateTexture() return newObject() end
    function object:CreateFontString() return newObject() end
    return object
end

CreateFrame = function(_, _, parent)
    local object = newObject()
    object.parent = parent
    objects[#objects + 1] = object
    return object
end
wipe = function(value) for key in pairs(value) do value[key] = nil end end

assert(loadfile("MerchantReputationView.lua"))("BarbaCraft", namespace)
local parent = { CraftingPage = newObject() }
local frame = namespace.MerchantReputationView.Create(parent)
assert(frame and namespace.MerchantReputationView.left and namespace.MerchantReputationView.right,
    "the page owns separate list and detail regions")

local view = namespace.MerchantReputationView
view:SetEntries({}, {}, nil)
assert(view.headers.orders and view.headers.crates, "both collapsible categories are created")
assert(view.detailBody.text:find("banque inconnue", 1, true), "detail placeholder preserves unknown bank state")
local record = {
    itemID = 123, name = "Commande test", icon = 1,
    category = "orders", verified = true,
}
view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
assert(#view.rows == 1, "an owned record appears in the list")
assert(view.rows[1].Name.text:find("Commande test", 1, true), "the list uses the verified name")
assert(view.rows[1].Count.text:find("%[%?%]"), "unknown delivery count is rendered as [?]")
assert(view.rows[1].Count.text:find("≥2", 1, true), "partial ownership is shown as a lower bound")
view.rows[1].scripts.OnClick(view.rows[1])
assert(view.detailTitle.text == "Commande test", "selecting a record updates the detail pane")
assert(view.detailBody.text:find("Banque : quantité inconnue", 1, true), "details do not present unknown bank stock as zero")

view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
local allocatedBlocks, allocatedObjects = #view.dynamicBlocks, #objects
view:SetEntries({ {
    record = record, name = record.name, ownedKnown = 2, ownedUncertain = true,
    bankUnknown = true, delivery = { state = "unknown", potentialCount = nil },
} }, { [123] = 2 }, nil)
assert(#view.dynamicBlocks == allocatedBlocks and #objects == allocatedObjects,
    "repeated refresh reuses category, empty-state, and item-row frames (blocks " .. #view.dynamicBlocks .. "/" .. allocatedBlocks .. "; frames " .. #objects .. "/" .. allocatedObjects .. ")")
assert(#view.rows == 1, "refresh reuses the visible item-row pool")

print("TestMerchantReputationView.lua: all assertions passed")
