local function source(path)
    local file = assert(io.open(path, "rb"), "cannot read " .. path)
    local text = file:read("*a")
    file:close()
    return text
end

local utility = source("ComponentUtility.lua")
local presentation = source("ComponentUtilityPresentation.lua")
local merchant = source("MerchantReputationView.lua")
local data = source("MerchantReputationData.lua")

assert(utility:find('return version .. "." .. build', 1, true),
    "progression matching uses the complete Forever build string")
assert(utility:find('existing.progressionSourceBuild == currentBuild()', 1, true),
    "same-build thresholds survive a live API response with omitted values")
assert(utility:find('recipe.learned ~= true or not validPositiveInteger(skill) then return { status = "unknown" }', 1, true),
    "an absent learned flag remains unknown rather than being treated as learned")
assert(presentation:find('Ce composant est utilisé en ', 1, true) and
    presentation:find('[129] = "Secourisme"', 1, true),
    "unpracticed jobs use a natural component-use sentence and the French Secourisme name")
assert(presentation:find('button.__expanded = not button.__expanded', 1, true) and
    presentation:find('math.min(3, #group.uses)', 1, true),
    "both practiced and unpracticed job groups share expandable three-row details")

assert(merchant:find('"%s%s|r / %d %s"', 1, true) and
    not merchant:find('"%s%s|r / %d × %s"', 1, true),
    "required quantity is shown without a multiplication sign")
assert(merchant:find('bag-main", 15, 15', 1, true) and
    merchant:find([[Tracking\\Banker:15:15]], 1, true) and merchant:find([[Cursor\\Buy:15:15]], 1, true),
    "bag, bank and supplier indicators use the 115-percent presentation size")
assert(merchant:find('detailScroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -20, 5)', 1, true),
    "merchant details remain inside the scrollable native detail pane")
assert(merchant:find('if record.deliveryMode == "sealed_crate" then', 1, true) and
    merchant:find('Déjà remplie', 1, true),
    "sealed crates show their filled state without invoking preparation requirements")
assert(data:find('itemID = 8210', 1, true) and data:find('requirementsVerified = true', 1, true),
    "the verified Wild Leather Shoulders commission demand remains represented")

print("Alpha16 presentation contracts passed.")
