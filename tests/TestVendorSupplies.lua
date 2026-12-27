local namespace = {}
local function loadAddonFile(path)
    local chunk = assert(loadfile(path))
    chunk("BarbaCraft", namespace)
end

loadAddonFile("VendorSupplies.lua")
loadAddonFile("RecipeSources.lua")

local function equal(actual, expected, message)
    assert(actual == expected, (message or "values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local springWater = namespace.GetVendorSupply(159)
assert(springWater and springWater.stock == "unlimited" and springWater.ordinary == true and
    springWater.priceVaries == true and springWater.priceCopper == 25,
    "Forever build 71619 spring-water vendor data is whitelisted with a variable reference price")
equal(namespace.GetVendorSupplierText(springWater, 5), "un fournisseur de cuisine",
    "spring water keeps its actual cooking supplier category")
assert(namespace.GetVendorSupply(3371) and namespace.GetVendorSupply(3371).stock == "unlimited",
    "the already confirmed Empty Vial remains an ordinary unlimited supply")

local materials = {
    { quantity = 4, itemIDs = { 4234 } }, -- Light Leather, not vendor-supplied
    { quantity = 2, itemIDs = { 2320 } }, -- Coarse Thread, unlimited vendor supply
}
local absentSupply = { [4234] = 24, [2320] = 0 }
equal(namespace.CountCraftsFromPlan(materials, absentSupply), 0, "inventory-only count stays unchanged")
equal(namespace.CountCraftsWithVendorSupplies(materials, absentSupply), 6, "absent vendor supply does not limit crafting")

absentSupply[2320] = 1
equal(namespace.CountCraftsWithVendorSupplies(materials, absentSupply), 6, "partial vendor supply remains non-limiting")
absentSupply[2320] = 100
equal(namespace.CountCraftsWithVendorSupplies(materials, absentSupply), 6, "owned vendor supply is still counted with real inventory")

local multipleSupplies = {
    { quantity = 2, itemIDs = { 2320 } },
    { quantity = 1, itemIDs = { 2880 } },
    { quantity = 3, itemIDs = { 4234 } },
}
equal(namespace.CountCraftsWithVendorSupplies(multipleSupplies, { [4234] = 15 }), 5, "multiple vendor supplies and a finite reagent")

local alternatives = {
    { quantity = 2, itemIDs = { 2320, 999999 } },
    { quantity = 3, itemIDs = { 4234 } },
}
equal(namespace.CountCraftsWithVendorSupplies(alternatives, { [4234] = 18, [999999] = 18 }), 6, "alternative reagent can select an unlimited option")

local rareVendorItemID = 999997
local mixedRecipe = {
    { quantity = 4, itemIDs = { 4234 } }, -- 24 Light Leather caps this recipe at 6
    { quantity = 2, itemIDs = { 2320 } }, -- confirmed ordinary unlimited supply
    { quantity = 1, itemIDs = { rareVendorItemID } }, -- merchant availability alone is not whitelist eligibility
}
namespace.VendorSupplyCatalog[rareVendorItemID] = {
    stock = "unknown", ordinary = false, verified = false,
    categories = { { label = "marchand particulier" } },
}
local expectedRareCounts = { 0, 1, 2, 6, 6 }
for index, ownedRareCount in ipairs({ 0, 1, 2, 6, 10 }) do
    local inventory = { [4234] = 24, [2320] = 0, [rareVendorItemID] = ownedRareCount }
    equal(namespace.CountCraftsWithVendorSupplies(mixedRecipe, inventory), expectedRareCounts[index],
        "ordinary supply cannot bypass rare vendor reagent (owned " .. ownedRareCount .. ")")
end
namespace.VendorSupplyCatalog[rareVendorItemID] = {
    stock = "limited", ordinary = false, verified = true,
    categories = { { label = "marchand particulier" } },
}
local rareInventory = { [4234] = 4, [2320] = 0, [rareVendorItemID] = 1 }
local rareCrafts = namespace.CountCraftsWithVendorSupplies(mixedRecipe, rareInventory)
local rareNeeds, rarePurchaseTotal = namespace.GetVendorPurchaseNeeds(mixedRecipe, rareInventory, rareCrafts)
equal(rareCrafts, 1, "limited vendor component remains the finite limiter")
equal(rareNeeds[2320], 2, "only the confirmed ordinary thread can be marked for purchase")
equal(rareNeeds[rareVendorItemID], nil, "limited vendor component is never placed on the buy list")
equal(rarePurchaseTotal, 2, "excluded rare component is not included in purchase total")
namespace.VendorSupplyCatalog[rareVendorItemID] = nil

local purchasePlan = {
    { quantity = 1, itemIDs = { 4234 } }, -- three owned leather permit three crafts
    { quantity = 2, itemIDs = { 2320 } }, -- two thread per craft, bought only as needed
}
local splitInventory = namespace.CombineItemCountsForPlan(purchasePlan,
    { [4234] = 1, [2320] = 0 }, { [4234] = 2, [2320] = 0 })
equal(namespace.CountCraftsWithVendorSupplies(purchasePlan, splitInventory), 3,
    "bag and verified-bank leather combine to permit three crafts")
local splitNeeds, splitTotal = namespace.GetVendorPurchaseNeeds(purchasePlan, splitInventory, 3)
equal(splitNeeds[2320], 6, "three crafts require six absent threads")
equal(splitTotal, 6, "six absent threads are the exact purchase total")
local expectedThreadPurchases = { 6, 5, 2, 0 }
for index, ownedThreads in ipairs({ 0, 1, 4, 6 }) do
    local inventory = { [4234] = 3, [2320] = ownedThreads }
    local crafts = namespace.CountCraftsWithVendorSupplies(purchasePlan, inventory)
    equal(crafts, 3, "finite components determine the maximum craft count before purchase")
    local needs, total = namespace.GetVendorPurchaseNeeds(purchasePlan, inventory, crafts)
    equal(needs[2320] or 0, expectedThreadPurchases[index], "exact vendor quantity still to buy")
    equal(total, expectedThreadPurchases[index], "single-supply purchase total")
end

local alternativesWithSharedStock = {
    { quantity = 1, itemIDs = { 2320, 900001 } },
    { quantity = 1, itemIDs = { 2320, 900001 } },
    { quantity = 1, itemIDs = { 4234 } },
}
local alternativeInventory = { [2320] = 0, [900001] = 1, [4234] = 1 }
local alternativeCrafts = namespace.CountCraftsWithVendorSupplies(alternativesWithSharedStock, alternativeInventory)
equal(alternativeCrafts, 1, "finite leather caps the alternative recipe")
local alternativeNeeds, alternativeTotal = namespace.GetVendorPurchaseNeeds(alternativesWithSharedStock, alternativeInventory, alternativeCrafts)
equal(alternativeNeeds[2320], 1, "one shared owned alternative covers only one slot")
equal(alternativeTotal, 1, "alternative purchase is not double-counted")

local multiplePurchasePlan = {
    { quantity = 2, itemIDs = { 2320 } },
    { quantity = 1, itemIDs = { 2880 } },
    { quantity = 1, itemIDs = { 4234 } },
}
local multipleInventory = { [2320] = 1, [2880] = 0, [4234] = 1 }
local multipleCrafts = namespace.CountCraftsWithVendorSupplies(multiplePurchasePlan, multipleInventory)
local multipleNeeds, multipleTotal = namespace.GetVendorPurchaseNeeds(multiplePurchasePlan, multipleInventory, multipleCrafts)
equal(multipleCrafts, 1, "finite leather sets a one-craft target")
equal(multipleNeeds[2320], 1, "one owned thread is deducted from the needed amount")
equal(multipleNeeds[2880], 1, "a second supply is listed separately")
equal(multipleTotal, 2, "multiple supply quantities are summed")
local fullyOwnedNeeds, fullyOwnedTotal = namespace.GetVendorPurchaseNeeds(multiplePurchasePlan,
    { [2320] = 2, [2880] = 1, [4234] = 1 }, 1)
equal(next(fullyOwnedNeeds), nil, "no items need buying when the owned stocks suffice")
equal(fullyOwnedTotal, 0, "purchase total is zero when no purchase is needed")

local vendorOnly = {
    { quantity = 2, itemIDs = { 2320 } },
    { quantity = 1, itemIDs = { 2880 } },
}
equal(namespace.CountCraftsWithVendorSupplies(vendorOnly, {}), namespace.UNBOUNDED_CRAFTS, "all-vendor recipe uses unbounded sentinel")
equal(namespace.GetVendorPurchaseNeeds(vendorOnly, {}, namespace.UNBOUNDED_CRAFTS), nil,
    "unbounded recipes have no finite purchase target")

local bagEntries = namespace.GetComponentDisplayEntries(4234, { [4234] = 1 }, { [4234] = 2 }, {})
equal(#bagEntries, 2, "owned non-vendor component has bag and verified-bank indicators")
equal(bagEntries[1].source, "bag", "bag indicator is first")
equal(bagEntries[1].count, 1, "bag indicator reports exact carried units")
equal(bagEntries[2].source, "bank", "bank indicator is second")
equal(bagEntries[2].count, 2, "bank indicator reports exact verified-bank units")
local unknownBankEntries = namespace.GetComponentDisplayEntries(4234, { [4234] = 1 }, nil, {})
equal(#unknownBankEntries, 1, "unverified bank does not create a guessed bank quantity")
local vendorEntries = namespace.GetComponentDisplayEntries(2320, { [2320] = 0 }, { [2320] = 4 }, { [2320] = 6 })
equal(#vendorEntries, 3, "eligible missing supply adds a vendor indicator")
equal(vendorEntries[3].source, "vendor", "vendor indicator is last")
equal(vendorEntries[3].count, 6, "vendor indicator reports missing units, not crafts")
local noVendorEntries = namespace.GetComponentDisplayEntries(2320, { [2320] = 8 }, { [2320] = 0 }, {})
equal(#noVendorEntries, 2, "fully owned supply hides its vendor indicator")
namespace.VendorSupplyCatalog[rareVendorItemID] = {
    stock = "limited", ordinary = false, verified = true,
    categories = { { label = "marchand particulier" } },
}
local excludedVendorEntries = namespace.GetComponentDisplayEntries(rareVendorItemID,
    { [rareVendorItemID] = 0 }, { [rareVendorItemID] = 0 }, { [rareVendorItemID] = 9 })
equal(#excludedVendorEntries, 2, "limited vendor item never gets a vendor display entry")
namespace.VendorSupplyCatalog[rareVendorItemID] = nil

local uncertainID = 999998
equal(namespace.CountCraftsWithVendorSupplies({ { quantity = 1, itemIDs = { uncertainID } } }, {}), 0, "unknown provenance is not virtualized")
equal(namespace.CountCraftsWithVendorSupplies({ { quantity = 1, itemIDs = { uncertainID } } }, { [uncertainID] = 7 }), 7, "unknown provenance still uses owned quantity")
namespace.VendorSupplyCatalog[uncertainID] = { stock = "limited", categories = { "test" } }
equal(namespace.CountCraftsWithVendorSupplies({ { quantity = 1, itemIDs = { uncertainID } } }, {}), 0, "limited vendor stock is not virtualized")
namespace.VendorSupplyCatalog[uncertainID] = nil

local bundlePrice = namespace.GetVendorSupply(3371)
equal(bundlePrice.lotSize, 5, "lot size recorded")
equal(bundlePrice.lotPriceCopper, 20, "lot price recorded")
equal(bundlePrice.priceCopper, 4, "integer unit price derived from a five-item lot")
namespace.VendorSupplyCatalog[uncertainID] = {
    stock = "unlimited", ordinary = true, verified = true,
    categories = { { label = "test" } }, lotSize = 5, lotPriceCopper = 18,
}
equal(namespace.GetVendorSupply(uncertainID).priceCopper, nil, "non-integral unit price remains unset")
namespace.VendorSupplyCatalog[uncertainID] = nil

local coarseThread = namespace.GetVendorSupply(2320)
equal(namespace.GetVendorSupplierText(coarseThread, 7), "un fournisseur de couture", "open profession category is preferred")
equal(namespace.GetVendorSupplierText(coarseThread, 2), "un fournisseur de travail du cuir", "alternate verified profession category is selected")
local fallbackSuppliers = namespace.GetVendorSupplierText(coarseThread, 9)
assert(fallbackSuppliers:find("marchand généraliste", 1, true), "fallback names the confirmed general merchant category")
assert(not fallbackSuppliers:find("fournisseur de métier", 1, true), "no generic profession-vendor label is emitted")
equal(namespace.GetVendorSupplierText({ stock = "limited", ordinary = true, verified = true, categories = { { label = "test" } } }, 7), nil,
    "limited stock is never classified as an ordinary supply")

-- Actual Forever camp recipes: Basic Campfire (one simple wood) and
-- Tanning Rack (5 medium leather, 3 fine thread, 2 simple wood).
local campfire = { { quantity = 1, itemIDs = { 4470 } } }
equal(namespace.CountCraftsWithVendorSupplies(campfire, {}), namespace.UNBOUNDED_CRAFTS)
local fireNeeds = namespace.GetVendorPurchaseNeeds(campfire, {}, 1)
equal(fireNeeds[4470], 1, "one campfire needs one vendor wood")
local tanningRack = {
    { quantity = 5, itemIDs = { 2319 } },
    { quantity = 3, itemIDs = { 2321 } },
    { quantity = 2, itemIDs = { 4470 } },
}
local combined = namespace.CombineItemCountsForPlan(tanningRack, { [2319] = 6 }, { [2319] = 3 })
equal(namespace.CountCraftsFromPlan(tanningRack, combined), 0)
equal(namespace.CountCraftsWithVendorSupplies(tanningRack, combined), 1)
local rackNeeds = namespace.GetVendorPurchaseNeeds(tanningRack, combined, 1)
equal(rackNeeds[2321], 3)
equal(rackNeeds[4470], 2)
equal(rackNeeds[2319], nil)
equal(namespace.GetVendorSupply(4470).priceCopper, nil, "conflicting prices remain unknown")
print("TestVendorSupplies.lua: all assertions passed")
