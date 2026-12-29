local frames, timers = {}, {}
CreateFrame = function()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = frame
    return frame
end
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
GetBuildInfo = function() return "1.60.1", "71346" end
Enum = { TradeskillRelativeDifficulty = { Orange = 1, Yellow = 2, Green = 3, Gray = 4 } }
C_TradeSkillUI = {
    GetBaseProfessionInfo = function() return { skillLineID = 171, name = "Cuisine", skillLevel = 120, maxSkillLevel = 300 } end,
    GetTradeSkillTexture = function() return "Interface\\Icons\\Trade_Cooking" end,
    GetAllRecipeIDs = function() return { 777 } end,
    GetRecipeInfo = function() return { outputItemID = 500, name = "Plat", learned = false, canSkillUp = true, relativeDifficulty = 1, maxTrivialLevel = 200 } end,
    GetRecipeSchematic = function() return { outputItemID = 500, reagentSlotSchematics = {
        { required = true, quantityRequired = 2, reagents = { { itemID = 12203 }, { itemID = 12204 } } },
    } } end,
    GetAllProfessionTradeSkillLines = function() return { 171 } end,
}
SlashCmdList = {}
BarbaCraftDB = {}
local namespace = { RecipeDemandData = { classicQuestItems = {}, commissions = {} }, MerchantReputationData = { recordsByItemID = {} } }
assert(loadfile("ComponentUtility.lua"))("BarbaCraft", namespace)
assert(loadfile("ComponentUtilityScanner.lua"))("BarbaCraft", namespace)
local storeProfession = namespace.StoreComponentUtilityProfession
local storeCount = 0
namespace.StoreComponentUtilityProfession = function(...)
    storeCount = storeCount + 1
    return storeProfession(...)
end
local scanner = frames[#frames]
scanner.scripts.OnEvent(scanner, "TRADE_SKILL_SHOW")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
local status = namespace.GetComponentUtilityScanStatus()
assert(status.professions == 1 and status.recipes == 1, "opening a profession indexes its complete recipe list")
assert(storeCount == 1, "the opening event stores one complete profession scan")
assert(BarbaCraftDB.componentUtility.professions[171].skill == 120 and
    BarbaCraftDB.componentUtility.professions[171].skillCap == 300,
    "the Forever profession info records the current skill and available maximum")
local stored = BarbaCraftDB.componentUtility.professions[171].recipes[1]
assert(stored.learned == false and stored.relativeDifficulty == "orange", "unlearned recipes and native difficulty are indexed")
assert(stored.reagents[1].itemID == 12203 and stored.reagents[2].itemID == 12204 and
    stored.reagents[1].quantity == 2, "all reagent alternatives and exact quantities are indexed")

scanner.scripts.OnEvent(scanner, "SKILL_LINES_CHANGED")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
assert(storeCount == 2, "a Forever skill-line change refreshes the current profession")

C_TradeSkillUI.GetRecipeSchematic = function() return { outputItemID = 500, reagentSlotSchematics = {} } end
scanner.scripts.OnEvent(scanner, "NEW_RECIPE_LEARNED")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
assert(#BarbaCraftDB.componentUtility.professions[171].recipes == 1,
    "an incomplete refresh never replaces the last complete scan")

C_TradeSkillUI.GetAllRecipeIDs = function() return { 777, 778 } end
C_TradeSkillUI.GetRecipeInfo = function(recipeID)
    return { outputItemID = recipeID == 777 and 500 or 501, name = "Plat " .. recipeID,
        quantityProduced = 2, learned = recipeID == 777, canSkillUp = true, relativeDifficulty = 1, maxTrivialLevel = 200 }
end
C_TradeSkillUI.GetRecipeSchematic = function(recipeID)
    if recipeID == 777 then return { outputItemID = 500, reagentSlotSchematics = {
        { required = true, quantityRequired = 2, reagents = { { itemID = 12203 } } },
    } } end
    return { outputItemID = 501, reagentSlotSchematics = {} }
end
scanner.scripts.OnEvent(scanner, "NEW_RECIPE_LEARNED")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
local refreshed = BarbaCraftDB.componentUtility.professions[171].recipes
assert(#refreshed == 2 and #refreshed[2].reagents == 0,
    "a recipe with no component slots is counted without making the profession scan incomplete")
assert(refreshed[1].outputQuantity == 2,
    "complete profession scans preserve a verified native recipe yield for intermediate crafting")
C_TradeSkillUI.GetBaseProfessionInfo = function()
    return { profession = 2, professionID = 165, professionName = "Travail du cuir", skillLevel = 120 }
end
C_TradeSkillUI.GetAllRecipeIDs = function() return { 777 } end
C_TradeSkillUI.GetAllProfessionTradeSkillLines = function() return { 165 } end
scanner.scripts.OnEvent(scanner, "TRADE_SKILL_SHOW")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
assert(BarbaCraftDB.componentUtility.professions[165] and not BarbaCraftDB.componentUtility.professions[2],
    "Forever Enum.Profession is resolved through its stable professionID instead of becoming a fake skill-line bucket")
local regularPrint, automaticPrints = print, 0
print = function() automaticPrints = automaticPrints + 1 end
C_TradeSkillUI.GetAllRecipeIDs = function() return { 888, 888 } end
C_TradeSkillUI.GetRecipeInfo = function() return { outputItemID = 800, name = "Recette observée", learned = true } end
C_TradeSkillUI.GetRecipeSchematic = function() return { outputItemID = 800, reagentSlotSchematics = {} } end
scanner.scripts.OnEvent(scanner, "TRADE_SKILL_SHOW")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
print = regularPrint
local forgeLikeStatus = namespace.GetComponentUtilityScanStatus()
assert(#BarbaCraftDB.componentUtility.professions[165].recipes == 1 and
    BarbaCraftDB.componentUtility.professions[165].recipes[1].recipeID == 888,
    "duplicate live recipe IDs are collapsed before storage instead of rejecting an otherwise complete profession")
assert(forgeLikeStatus.professions == 2 and forgeLikeStatus.recipes == 3 and forgeLikeStatus.learnedRecipes == 2,
    "status distinguishes complete recorded recipes from recipes explicitly learned by the character")
assert(automaticPrints == 0, "automatic profession-tab events do not repeat indexing messages in normal chat")
local diagnosticPrints = 0
print = function() diagnosticPrints = diagnosticPrints + 1 end
SlashCmdList.BCUTILITY("scan")
while #timers > 0 do local nextTimer = table.remove(timers, 1); nextTimer() end
print = regularPrint
assert(diagnosticPrints > 0, "explicit diagnostic scans retain their detailed result message")
print("TestComponentUtilityScanner.lua: all assertions passed")
