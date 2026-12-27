local _, NS = ...

-- Static, Forever-specific merchant observations. A price is a reference for
-- one observed supplier/character; discounts can change it. Bundle prices are
-- retained separately where they do not produce a whole-copper unit price.
NS.VendorSupplyCatalog = {
    -- Forever player-recorded suppliers and unlimited vendor reference:
    -- https://zephras.com/forever/enUS/item/4470/
    -- https://forevergoldcraft.com/items/4470-simple-wood
    -- Sources disagree on price; do not promise a fixed price.
    [4470] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "marchand généraliste", general = true } }, source = "https://forevergoldcraft.com/items/4470-simple-wood", priceVaries = true },
    [2320]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 10, source = "wow-forever.gg/vendors/", priceVaries = true },
    [2321]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 100, source = "wow-forever.gg/vendors/", priceVaries = true },
    [4291]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 500, source = "wow-forever.gg/vendors/", priceVaries = true },
    [14341] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 } }, priceCopper = 5000, source = "wow-forever.gg/vendors/", priceVaries = true },
    [8343]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "marchand généraliste", general = true } }, priceCopper = 2000, source = "wow-forever.gg/vendors/" },
    [2324]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "marchand généraliste", general = true } }, priceCopper = 25, source = "wow-forever.gg/vendors/" },
    [2604]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 50, source = "wow-forever.gg/vendors/" },
    [2605]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 100, source = "wow-forever.gg/vendors/", priceVaries = true },
    [2325]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 1000, source = "wow-forever.gg/vendors/", priceVaries = true },
    [4340]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "marchand généraliste", general = true } }, priceCopper = 350, source = "wow-forever.gg/vendors/", priceVaries = true },
    [4341]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "marchand généraliste", general = true } }, priceCopper = 500, source = "wow-forever.gg/vendors/", priceVaries = true },
    [4342]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "marchand généraliste", general = true } }, priceCopper = 2500, source = "wow-forever.gg/vendors/", priceVaries = true },
    [6260]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 50, source = "wow-forever.gg/vendors/", priceVaries = true },
    [6261]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 } }, priceCopper = 1000, source = "wow-forever.gg/vendors/", priceVaries = true },
    [10290] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "couture", professionID = 7 }, { label = "travail du cuir", professionID = 2 } }, priceCopper = 2500, source = "wow-forever.gg/vendors/", priceVaries = true },
    [2880]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "forge", professionID = 1 }, { label = "ingénierie", professionID = 8 }, { label = "minage", professionID = 6 }, { label = "marchand généraliste", general = true } }, priceCopper = 100, source = "wow-forever.gg/vendors/", priceVaries = true },
    [3466]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "forge", professionID = 1 }, { label = "ingénierie", professionID = 8 }, { label = "minage", professionID = 6 }, { label = "marchand généraliste", general = true } }, priceCopper = 2000, source = "wow-forever.gg/vendors/", priceVaries = true },
    [18567] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "forge", professionID = 1 } }, priceCopper = 150000, source = "wow-forever.gg/vendors/", priceVaries = true },
    [3857]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "forge", professionID = 1 }, { label = "minage", professionID = 6 }, { label = "marchand généraliste", general = true } }, priceCopper = 500, source = "wow-forever.gg/vendors/", priceVaries = true },
    [4289]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "travail du cuir", professionID = 2 }, { label = "marchand généraliste", general = true } }, priceCopper = 50, source = "wow-forever.gg/vendors/", priceVaries = true },
    [4399]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "ingénierie", professionID = 8 }, { label = "marchand généraliste", general = true } }, priceCopper = 200, source = "wow-forever.gg/vendors/" },
    [4400]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "ingénierie", professionID = 8 }, { label = "marchand généraliste", general = true } }, priceCopper = 2000, source = "wow-forever.gg/vendors/" },
    [10647] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "ingénierie", professionID = 8 } }, priceCopper = 2000, source = "wow-forever.gg/vendors/" },
    [10648] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "ingénierie", professionID = 8 } }, priceCopper = 500, source = "wow-forever.gg/vendors/" },
    [2678]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "cuisine", professionID = 5 }, { label = "marchand généraliste", general = true } }, priceCopper = 2, lotSize = 5, lotPriceCopper = 10, source = "wow-forever.gg/vendors/" },
    [2692]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "cuisine", professionID = 5 }, { label = "marchand généraliste", general = true } }, priceCopper = 40, source = "wow-forever.gg/vendors/", priceVaries = true },
    [3713]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "cuisine", professionID = 5 }, { label = "marchand généraliste", general = true } }, priceCopper = 160, source = "wow-forever.gg/vendors/", priceVaries = true },
    [10284] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "cuisine", professionID = 5 }, { label = "marchand généraliste", general = true } }, priceCopper = 200, source = "wow-forever.gg/vendors/", priceVaries = true },
    [3371]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "alchimie", professionID = 3 }, { label = "marchand généraliste", general = true } }, priceCopper = 4, lotSize = 5, lotPriceCopper = 20, source = "ForeverWiki: https://foreverwiki.net/w/Empty_Vial/; Forever vendor reference", priceVaries = true },
    -- Item 159 is shown in Forever build 71619 at ordinary cooking vendors.
    -- Prices observed are 23c and 25c; the Forever Wiki explicitly reports
    -- unlimited stock. Keep 25c as a reference and disclose the variation.
    [159]   = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "cuisine", professionID = 5 } }, priceCopper = 25, source = "Endgame Tools Forever build 1.60.1.71619: https://endgametools.com/en/wow-forever/items/159; Forever Wiki: https://warcraftforever.wiki/wiki/Refreshing_Spring_Water", priceVaries = true },
    [3372]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "alchimie", professionID = 3 }, { label = "marchand généraliste", general = true } }, priceCopper = 40, lotSize = 5, lotPriceCopper = 200, source = "wow-forever.gg/vendors/", priceVaries = true },
    [8925]  = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "alchimie", professionID = 3 }, { label = "marchand généraliste", general = true } }, priceCopper = 500, lotSize = 5, lotPriceCopper = 2500, source = "wow-forever.gg/vendors/", priceVaries = true },
    [18256] = { stock = "unlimited", ordinary = true, verified = true, categories = { { label = "alchimie", professionID = 3 } }, priceCopper = 5400, lotSize = 5, lotPriceCopper = 27000, source = "wow-forever.gg/vendors/", priceVaries = true },
}

NS.VendorSupplyCatalogCheckedOn = "2026-12-26"
NS.VendorSupplyCatalogSource = "https://wow-forever.gg/vendors/"

function NS.GetVendorSupply(itemID)
    if type(itemID) ~= "number" then return nil end
    local supply = NS.VendorSupplyCatalog[itemID]
    if supply and supply.ordinary == true and supply.verified == true and supply.stock == "unlimited" then return supply end
    return nil
end

function NS.GetVendorSupplierText(supply, currentProfessionID)
    if type(supply) ~= "table" or supply.verified ~= true or supply.ordinary ~= true or supply.stock ~= "unlimited" then return nil end
    local categories = supply.categories or {}
    if type(currentProfessionID) == "number" then
        for _, category in ipairs(categories) do
            if category.professionID == currentProfessionID then
                return category.general and "un marchand généraliste" or "un fournisseur de " .. category.label
            end
        end
    end

    local labels, seen = {}, {}
    for _, category in ipairs(categories) do
        if type(category.label) == "string" and not seen[category.label] then
            labels[#labels + 1] = category.general and "un marchand généraliste" or "un fournisseur de " .. category.label
            seen[category.label] = true
        end
    end
    if #labels == 0 then return nil end
    return table.concat(labels, " ou ")
end
