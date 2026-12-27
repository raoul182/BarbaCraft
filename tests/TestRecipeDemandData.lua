local namespace = {}

assert(loadfile("RecipeDemandData.lua"))("BarbaCraft", namespace)
local data = namespace.RecipeDemandData
assert(data and data.build == "1.60.1.71346" and data.schemaVersion == 2,
    "demand catalog records its target build and schema")

local questItemCount, commissionCount = 0, 0
for itemID, value in pairs(data.classicQuestItems) do
    assert(type(itemID) == "number" and itemID > 0 and value == true,
        "classic quest index keys are item IDs only")
    questItemCount = questItemCount + 1
end
for commissionID, itemID in pairs(data.commissions) do
    assert(commissionID >= 264011 and commissionID <= 264160 and type(itemID) == "number" and itemID > 0,
        "commission links identify a requested object by item IDs")
    commissionCount = commissionCount + 1
end
assert(questItemCount == 2854, "the imported quest objective snapshot covers 2,854 distinct item IDs")
assert(data.classicQuestItems[3719] == true,
    "Hillman's Cloak / Cape d’homme des collines is a verified classic-quest objective")
local capeQuestFound = false
for _, objective in ipairs(data.questObjectives[3719] or {}) do
    if objective.questID == 565 and objective.amount == 1 then capeQuestFound = true end
end
assert(capeQuestFound, "the runtime also carries verified quest ID and amount for concrete detail rows")
assert(data.commissions[264011] == 3391,
    "the alpha10-verified Ogre Strength Elixir relation remains preserved")
assert(data.commissions[264013] == 3385 and data.commissions[264015] == 5634 and
    data.commissions[264031] == 4383 and data.commissions[264078] == 9366,
    "direct EG Link objective IDs resolve four previously ambiguous exact-name matches")
assert(data.commissions[264089] == 10498 and data.commissions[264116] == 9224,
    "direct quest objective IDs resolve the former near-spelling and missing-name cases")
assert(data.commissions[264039] == 5958 and data.commissions[264067] == 9144 and data.commissions[264098] == 7391,
    "three missing objective rows use a unique exact-name and Forever recipe match")
assert(commissionCount == 150, "all 150 commission IDs now have a supported product link")
local directRequestFound, partialQuantityUnknown = false, false
for _, request in ipairs(data.commissionRequestsByProduct[3391] or {}) do
    if request.commissionItemID == 264011 and request.quantity == 1 and request.confidence == "direct" then directRequestFound = true end
end
for _, request in ipairs(data.commissionRequestsByProduct[5958] or {}) do
    if request.commissionItemID == 264039 and request.quantity == nil and request.confidence == "partial" then partialQuantityUnknown = true end
end
assert(directRequestFound and partialQuantityUnknown, "verified quantities and unknown partial quantities remain distinct")

assert(loadfile("VerifiedRecipeDemands.lua"))("BarbaCraft", namespace)
local verified = namespace.VerifiedRecipeDemands
assert(verified.build == "1.60.1.71427" and #verified.questsByItem[4363] == 2)
local copper = verified.questsByItem[4363][2]
assert(copper.questID == 92911 and copper.amount == 4 and copper.level == 15 and
    verified.frenchTitles[92911] == "La récolte des moissonneurs")
assert(verified.questsByItem[3719][1].questID == 565, "the older verified cape survives corroboration")
assert(verified.commissionsByProduct[5958][1].quantity == 1, "the exact-build objective replaces a historical partial inference")
verified.questsByItem[1] = { { questID = 1, amount = 1, proof = "unverified" } }
verified.commissionsByProduct[2] = { { commissionItemID = 264039, questID = 94239, quantity = 1, confidence = "partial" } }
assert(loadfile("DirectRecipeDemands.lua"))("BarbaCraft", namespace)
local direct = namespace.GetVerifiedDirectRecipeDemands()
assert(not direct.quest[1] and not direct.commission[2] and not direct.quest[264127],
    "quarantine, partial merchant relations and writ starters cannot produce direct markers")
assert(not direct.commission[4363] and direct.quest[4363] and direct.commission[5507])
print("TestRecipeDemandData.lua: all assertions passed")
