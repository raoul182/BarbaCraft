local _, NS = ...

-- Item identifiers are the only production facts in this initial catalog.
-- Localized names and icons come from the installed Forever client at runtime.
-- Requirements, quest IDs, delivery limits, rewards and NPCs stay unknown until
-- individually verified. In particular, sealed and unfilled crates are distinct.
local records = {}
local function addRange(first, last, category, variant, source)
    for itemID = first, last do
        records[itemID] = {
            itemID = itemID,
            category = category,
            variant = variant,
            verified = false,
            candidate = true,
            verification = "Range candidate; this individual item ID is not yet validated",
            source = source,
            requirements = nil,
            questID = nil,
            deliveryRestrictionsVerified = false,
            deliveryCap = nil,
            individualRewards = nil,
            multiDeliveryRewards = nil,
            faction = nil,
            deliveryNPC = nil,
        }
    end
end

-- These ranges are a discovery index only. Membership is not treated as
-- individual validation; a record is promoted only by a per-item source or by
-- observing the item ID in a verified in-game inventory snapshot.
addRange(248682, 248699, "crates", "unfilled_waylaid", "Forever 1.60.1 item data; Wowhead Forever / ForeverChanges cross-check")
addRange(248702, 248713, "crates", "unfilled_waylaid", "Forever 1.60.1 item data; Wowhead Forever / ForeverChanges cross-check")
addRange(248765, 248779, "crates", "sealed_variant_unverified", "Forever 1.60.1 item data; Wowhead Forever / ForeverChanges cross-check")
addRange(264011, 264160, "orders", "craftsmans_writ", "Forever 1.60.1 item data; Wowhead Forever / Raik's Easy Waylaids cross-check")

-- A generic Waylaid Crate appears in the Forever data but its exact state and
-- relationship to the typed crates are not yet established, so it remains
-- identified without a delivery classification.
records[248549] = {
    itemID = 248549,
    category = "crates",
    variant = "waylaid_state_unverified",
    verified = false,
    candidate = true,
    verification = "Range candidate; this individual item ID and state need validation",
    source = "Forever 1.60.1 item data; Wowhead Forever cross-check",
}
-- Sealed commission envelopes are known item identities, but their contents
-- are intentionally unknown until the player opens one in the inventory.
for _, itemID in ipairs({ 262888, 262889, 262890 }) do
    records[itemID] = {
        itemID = itemID,
        category = "orders",
        variant = "sealed_commission_envelope",
        verified = false,
        candidate = true,
        sealedEnvelope = true,
        source = "Identifiant et désignation fournis dans le brief dev.22; non recoupés dans les sources locales du build",
        requirementsVerified = false,
        deliveryRestrictionsVerified = false,
    }
end

local individuallyVerified = {
    [248682] = {
        source = "Wowhead Forever item tooltip, current item record",
        confidence = "item_tooltip",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever tooltip: 20 Peacebloom OR 20 Silverleaf OR 10 Earthroot OR 10 Mageroyal OR 10 Briarthorn",
        requirements = {
            { alternatives = {
                { { itemID = 2447, quantity = 20 } },
                { { itemID = 765, quantity = 20 } },
                { { itemID = 2449, quantity = 10 } },
                { { itemID = 785, quantity = 10 } },
                { { itemID = 2450, quantity = 10 } },
            } },
        },
        alternativeMode = "one_bundle",
    },
    [248683] = {
        source = "ForeverChanges client item record 1.60.1.71346; corroborated by Wowhead Forever",
        confidence = "exact_build_client_data",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever item tooltip: 20 Copper Ore OR 20 Tin Ore",
        requirements = {
            { alternatives = {
                { { itemID = 2770, quantity = 20 } },
                { { itemID = 2771, quantity = 20 } },
            } },
        },
        alternativeMode = "one_bundle",
    },
    [248703] = {
        source = "Tooltip observé en jeu sur Forever 1.60.1.71619; Foreverhead spell 1247447 liste l'objet 248703 et les trois lots d'ingots (source 1.60.1.71542)",
        confidence = "current_build_item_tooltip_cross_checked",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Caisse détournée : lingots d'apprenti, tooltip Forever observé en jeu : 20 Barres de cuivre OU 20 Barres d'étain OU 10 Barres de bronze; recoupé par Foreverhead spell 1247447",
        requirements = { { alternatives = {
            { { itemID = 2840, quantity = 20 } }, -- Copper Bar
            { { itemID = 3576, quantity = 20 } }, -- Tin Bar
            { { itemID = 2841, quantity = 10 } }, -- Bronze Bar
        } } },
        alternativeMode = "one_bundle",
    },
    [248684] = {
        source = "Forever client tooltip reported in game and cross-checked with ForeverDB and Wowhead",
        confidence = "item_tooltip",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever tooltip: 40 Linen Cloth OR 20 Light Leather",
        alternativeMode = "one_bundle",
        requirements = { { alternatives = {
            { { itemID = 2589, quantity = 40 } },
            { { itemID = 2318, quantity = 20 } },
        } } },
    },
    [248765] = {
        source = "Forever item tooltip, Sealed Apprentice Crate",
        confidence = "item_tooltip",
        variant = "sealed_crate",
        deliveryMode = "sealed_crate",
        filledState = "sealed",
        filledStateVerified = true,
        deliveryRestrictionsVerified = false,
        tooltipText = "Deliver the completed crate to your faction's trade representative.",
        requirementsVerified = false,
        deliveryRecipient = "Représentant commercial de votre faction",
        verification = "Infobulle de l'objet identifiant une caisse scellée et son représentant; conditions et récompenses non confirmées",
    },
    [248775] = {
        source = "ForeverChanges Forever item record 1.60.1.71542; apprentice sealed crate and recipient tooltip confirmed in-game on dev.17",
        confidence = "current_build_item_record_and_in_game_tooltip",
        variant = "sealed_crate",
        deliveryMode = "sealed_crate",
        filledState = "sealed",
        filledStateVerified = true,
        deliveryRestrictionsVerified = false,
        tooltipText = "Deliver the completed crate to your faction's trade representative.",
        requirementsVerified = false,
        deliveryRecipient = "Représentant commercial de votre faction",
        verification = "Caisse d'apprenti scellée et texte du destinataire confirmés; conditions et récompenses non confirmées",
    },
    [264011] = {
        source = "Forever quest record 94004; requirement and turn-in NPC checked against build 1.60.1.71346",
        confidence = "exact_build_quest_data",
        tooltipText = "This item begins a quest. A pending crafting order; acquire the requested items and deliver them for a reward.",
        requiredLevel = 10,
        requirementsVerified = true,
        questID = 94004,
        questIndicatorVerified = true,
        questAccessVerified = true,
        questFaction = "both",
        deliveryRestrictionsVerified = false,
        deliveryCap = 1,
        completionType = "one_time",
        completionStatusUnknown = true,
        deliveryMode = "crafted_order",
        itemMustBeInBags = true,
        deliveryNPC = "Sos'mol",
        deliveryLocation = "Montagnes d'Alterac, 38.4, 61.3",
        faction = "Administration commerciale d'Azeroth / Transports logistiques Durotar (selon faction)",
        reputation = 175,
        requirementSource = "Quête Forever 94004 : 1 Commission d'artisan et 1 Élixir de force d'ogre (objet 3391)",
        requirements = { { alternatives = { { { itemID = 3391, quantity = 1 } } } } },
    },
    [264127] = {
        source = "BarbaCraft commission index 264127 → 7929 and Forever quest 94327 (QuestieDB build 71346)",
        confidence = "forever_quest_item_cross_checked",
        requiredLevel = 35,
        requirementsVerified = true,
        requirements = { { alternatives = { { { itemID = 7929, quantity = 1 } } } } },
        requestedRecipe = { professionID = 164, recipeID = 9957 },
        questID = 94327,
        questFaction = "both",
        deliveryRestrictionsVerified = false,
        completionStatusUnknown = true,
        reputationStatusUnknown = true,
        deliveryMode = "crafted_order",
        itemMustBeInBags = true,
        deliveryNPC = "Ugkragg",
        deliveryLocation = "Steppes ardentes, Forteresse Rochenoire (38,4 ; 35,4)",
        accessNote = "Accès selon la faction et conditions de remise à confirmer.",
    },
    [264038] = {
        source = "WoW Forever item/quest 264038/94238 cross-checked against Forever-specific item and recipe records; one-time writ status from Blizzard's December 8, 2026 hotfix",
        confidence = "forever_item_quest_and_recipe_cross_checked",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Craftsman's Writ: Heavy Leather Ball (264038) requests one Heavy Leather Ball (18662); item 18662 is crafted by the Forever Leatherworking recipe taught by pattern 18731",
        requirements = { { alternatives = { { { itemID = 18662, quantity = 1 } } } } },
        questID = 94238,
        questIndicatorVerified = true,
        questAccessVerified = true,
        questFaction = "both",
        completionType = "one_time",
        completionStatusUnknown = true,
        deliveryMode = "crafted_order",
        deliveryRestrictionsVerified = false,
        faction = "Les deux factions",
        verification = "Writ, quest ID, requested crafted product, minimum level and one-time writ policy identified; exact-build component recipe quantities, reward and delivery NPC/location are not included",
    },
    [264025] = {
        source = "Forever quest 94225 and item 264025; required item 2865 and reward item 284584 cross-checked against Forever quest data",
        confidence = "forever_quest_item_cross_checked",
        requiredLevel = 1,
        requirementsVerified = true,
        requirementSource = "Forever quest 94225: one Rough Bronze Leggings (item 2865)",
        requirements = { { alternatives = { { { itemID = 2865, quantity = 1 } } } } },
        questID = 94225,
        completionStatusUnknown = true,
        reputationStatusUnknown = true,
        deliveryRestrictionsVerified = false,
        deliveryMode = "crafted_order",
        itemMustBeInBags = true,
        deliveryNPC = "Ziz Fizziks",
        deliveryLocation = "Serres-Rocheuses (59, 62,6)",
        faction = "Administration commerciale d’Azeroth / Transports logistiques Durotar (les deux factions)",
        -- Exact item/quest sources disagree after the December 8 hotfix.
        -- Hide the individual reputation until this quest is rechecked in build 71346.
        reputation = nil,
        individualRewards = { { itemID = 284584, quantity = 1 } },
        verification = "Writ, quest, required item, reward item and turn-in NPC identified; daily/one-time status and reputation disagree between current general guides and this item-specific record",
    },
    [264096] = {
        source = "Forever quest 94296 and item 8210; NPC/zone cross-checked, reward sources conflict",
        confidence = "forever_quest_and_item_cross_checked",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Quête Forever 94296 : 1 Commission d'artisan et 1 Épaulières en cuir sauvage (objet 8210)",
        requestedRecipe = { professionID = 165, recipeID = 10529 },
        requirements = { { alternatives = { { { itemID = 8210, quantity = 1 } } } } },
        questID = 94296,
        completionStatusUnknown = true,
        reputationStatusUnknown = true,
        deliveryRestrictionsVerified = false,
        deliveryMode = "crafted_order",
        itemMustBeInBags = true,
        deliveryNPC = "Éclaireur Raroul",
        deliveryLocation = "Féralas, 72.4, 52.4",
        faction = "Administration commerciale d'Azeroth / Transports logistiques Durotar (selon faction)",
        reputation = nil,
        verification = "Order, required item and NPC identified; quest-specific and current rank reward sources conflict, so reputation is withheld",
    },
    [264109] = {
        source = "Forever quest 94309 and item 4329; item/reward references cross-checked in Icy Veins Forever database",
        confidence = "forever_quest_and_item_cross_checked",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Quête Forever 94309 : 1 Commission d'artisan et 1 Ceinture de l'étoile (objet 4329)",
        requestedRecipe = { professionID = 197, recipeID = 3864 }, -- output 4329 in RecipeCatalog
        requirements = { { alternatives = { { { itemID = 4329, quantity = 1 } } } } },
        questID = 94309,
        completionStatusUnknown = true,
        deliveryRestrictionsVerified = false,
        deliveryMode = "crafted_order",
        itemMustBeInBags = true,
        deliveryNPC = "Mylentha Riverbend",
        deliveryLocation = "Clairière de Lune, 51.8, 32.8",
        faction = "Administration commerciale d'Azeroth / Transports logistiques Durotar (selon faction)",
        reputation = 225,
        verification = "Commande, objet exigé, PNJ et gains de réputation vérifiés; complétion déjà effectuée non encore déterminée automatiquement",
    },
    [248686] = {
        source = "Forever item data, build 1.60.1.71346, read 2026-12-11",
        confidence = "exact_build_client_data",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Infobulle de l'objet Forever 248686 : cinq lots alternatifs, un seul lot remplit la caisse",
        requirements = { { alternatives = {
            { { itemID = 3820, quantity = 10 } }, -- Stranglekelp
            { { itemID = 2453, quantity = 10 } }, -- Bruiseweed
            { { itemID = 3355, quantity = 10 } }, -- Wild Steelbloom
            { { itemID = 3369, quantity = 10 } }, -- Grave Moss
            { { itemID = 3356, quantity = 10 } }, -- Kingsblood
        } } },
        alternativeMode = "one_bundle",
    },
    [248687] = {
        source = "Forever item record for build 1.60.1; tooltip corroborated by Forever-specific databases",
        confidence = "forever_tooltip_corroborated",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Infobulle Forever : 10 Minerai d'argent OU 20 Minerai de fer",
        requirements = { { alternatives = {
            { { itemID = 2775, quantity = 10 } }, -- Silver Ore
            { { itemID = 2772, quantity = 20 } }, -- Iron Ore
        } } },
        alternativeMode = "one_bundle",
    },
    [248688] = {
        source = "ForeverChanges client item record for build 1.60.1.71346; item tooltip verified",
        confidence = "exact_build_client_data",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever item 248688 tooltip: 20 Wool Cloth OR 40 Silk Cloth OR 20 Medium Leather",
        requirements = { { alternatives = {
            { { itemID = 2592, quantity = 20 } }, -- Wool Cloth
            { { itemID = 4306, quantity = 40 } }, -- Silk Cloth
            { { itemID = 2319, quantity = 20 } }, -- Medium Leather
        } } },
        alternativeMode = "one_bundle",
    },
    [248689] = {
        source = "Forever item 248689 tooltip, WoWhead Forever database",
        confidence = "forever_item_tooltip",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Forever item 248689 tooltip: 20 Soul Dust OR 4 Greater Astral Essence OR 6 Small Glowing Shard OR 2 Large Glowing Shard",
        requirements = { { alternatives = {
            { { itemID = 11083, quantity = 20 } }, -- Soul Dust
            { { itemID = 11082, quantity = 4 } }, -- Greater Astral Essence
            { { itemID = 11138, quantity = 6 } }, -- Small Glowing Shard
            { { itemID = 11139, quantity = 2 } }, -- Large Glowing Shard
        } } },
        alternativeMode = "one_bundle",
    },
    [248690] = {
        source = "Forever item 248690 tooltip, WoWhead Forever database",
        confidence = "forever_item_tooltip",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Forever item 248690 tooltip: 20 Liferoot OR 10 Fadeleaf OR 10 Goldthorn OR 10 Khadgar's Whisker",
        requirements = { { alternatives = {
            { { itemID = 3357, quantity = 20 } }, -- Liferoot
            { { itemID = 3818, quantity = 10 } }, -- Fadeleaf
            { { itemID = 3821, quantity = 10 } }, -- Goldthorn
            { { itemID = 3358, quantity = 10 } }, -- Khadgar's Whisker
        } } },
        alternativeMode = "one_bundle",
    },
    [248691] = {
        source = "Forever item record; tooltip confirmed in Forever-specific item data",
        confidence = "forever_tooltip_corroborated",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Infobulle Forever : 10 Hivernale OU 10 Fleur de feu OU 20 Lotus pourpre OU 10 Larmes d'Arthas",
        requirements = { { alternatives = {
            { { itemID = 3819, quantity = 10 } }, -- Wintersbite
            { { itemID = 4625, quantity = 10 } }, -- Firebloom
            { { itemID = 8831, quantity = 20 } }, -- Purple Lotus
            { { itemID = 8836, quantity = 10 } }, -- Arthas' Tears
        } } },
        alternativeMode = "one_bundle",
    },
    [248692] = {
        source = "Forever item 248692 tooltip, WoWhead Forever database",
        confidence = "forever_item_tooltip",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Forever item 248692 tooltip: 10 Gold Ore OR 20 Mithril Ore",
        requirements = { { alternatives = {
            { { itemID = 2776, quantity = 10 } }, -- Gold Ore
            { { itemID = 3858, quantity = 20 } }, -- Mithril Ore
        } } },
        alternativeMode = "one_bundle",
    },
    [248694] = {
        source = "Forever item data, build 1.60.1.71346, read 2026-12-11",
        confidence = "exact_build_client_data",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Infobulle de l'objet Forever 248694 : quatre lots alternatifs, un seul lot remplit la caisse",
        requirements = { { alternatives = {
            { { itemID = 11137, quantity = 20 } }, -- Vision Dust
            { { itemID = 11135, quantity = 4 } }, -- Greater Mystic Essence
            { { itemID = 11177, quantity = 6 } }, -- Small Radiant Shard
            { { itemID = 11178, quantity = 2 } }, -- Large Radiant Shard
        } } },
        alternativeMode = "one_bundle",
    },
    [248706] = {
        source = "Forever item data, build 1.60.1.71346, read 2026-12-11",
        confidence = "exact_build_client_data",
        requiredLevel = 10,
        requirementsVerified = true,
        requirementSource = "Infobulle de l'objet Forever 248706 : 10 Barre d'argent OU 20 Barre de fer",
        requirements = { { alternatives = {
            { { itemID = 2842, quantity = 10 } }, -- Silver Bar
            { { itemID = 3575, quantity = 20 } }, -- Iron Bar
        } } },
        alternativeMode = "one_bundle",
    },
    [248709] = {
        source = "ForeverChanges client item record for build 1.60.1.71346; tooltip verified",
        confidence = "exact_build_client_data",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Forever item 248709 tooltip: 20 Mithril Bar OR 15 Steel Bar OR 10 Gold Bar",
        requirements = { { alternatives = {
            { { itemID = 3860, quantity = 20 } }, -- Mithril Bar
            { { itemID = 3859, quantity = 15 } }, -- Steel Bar
            { { itemID = 3577, quantity = 10 } }, -- Gold Bar
        } } },
        alternativeMode = "one_bundle",
    },
    [248708] = {
        source = "Forever item data, build 1.60.1.71346, read 2026-12-11",
        confidence = "exact_build_client_data",
        requiredLevel = 20,
        requirementsVerified = true,
        requirementSource = "Infobulle de l'objet Forever 248708 : 8 Rouleaux de tisse-mage OU 2 Peaux lourdes traitées",
        requirements = { { alternatives = {
            { { itemID = 4339, quantity = 8 } }, -- Bolt of Mageweave
            { { itemID = 8172, quantity = 2 } }, -- Cured Heavy Hide
        } } },
        alternativeMode = "one_bundle",
    },
    [248776] = {
        source = "Forever item data and quest 91900; filled state and recipient instruction independently confirmed by the user in-game on dev.17",
        confidence = "exact_build_client_data",
        variant = "sealed_crate",
        deliveryMode = "sealed_crate",
        filledState = "sealed",
        filledStateVerified = true,
        questID = 91900,
        deliveryRestrictionsVerified = false,
        requirementsVerified = false,
        deliveryRecipient = "Représentant commercial de votre faction",
        faction = "Administration commerciale d'Azeroth / Transports logistiques Durotar (selon faction)",
        tooltipText = "Deliver the completed crate to your faction's trade representative.",
        verification = "État rempli et instruction de remise au représentant de faction confirmés en jeu; conditions et récompenses non confirmées",
    },
    [248777] = {
        source = "Forever item record 1.60.1.71542; expert sealed crate and recipient tooltip confirmed in-game on dev.17",
        confidence = "current_build_item_record_and_in_game_tooltip",
        variant = "sealed_crate",
        deliveryMode = "sealed_crate",
        filledState = "sealed",
        filledStateVerified = true,
        deliveryRestrictionsVerified = false,
        requirementsVerified = false,
        deliveryRecipient = "Représentant commercial de votre faction",
        tooltipText = "Deliver the completed crate to your faction's trade representative.",
        verification = "État rempli et instruction de remise au représentant de faction confirmés en jeu; conditions et récompenses non confirmées",
    },
}
for itemID, facts in pairs(individuallyVerified) do
    local record = records[itemID]
    if record then
        for key, value in pairs(facts) do record[key] = value end
        record.verified = true
        record.candidate = false
        record.verification = "Item ID individually verified; only fields listed in this record are established"
    end
end

NS.MerchantReputationData = {
    verifiedForBuild = "1.60.1.71346",
    catalogVerified = false,
    hasUnverifiedCandidates = true,
    recordsByItemID = records,
}

function NS.GetMerchantReputationRecord(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return nil end
    local data = NS.MerchantReputationData
    local record = data and data.recordsByItemID and data.recordsByItemID[itemID]
    if type(record) ~= "table" or (record.verified ~= true and record.candidate ~= true) then return nil end
    return record
end

function NS.GetMerchantReputationRecords()
    local recordsOut = {}
    local data = NS.MerchantReputationData
    if type(data) ~= "table" or type(data.recordsByItemID) ~= "table" then return recordsOut end
    for itemID, record in pairs(data.recordsByItemID) do
        if type(itemID) == "number" and type(record) == "table" and (record.verified == true or record.candidate == true) then
            recordsOut[#recordsOut + 1] = record
        end
    end
    table.sort(recordsOut, function(left, right)
        local leftName = type(left.name) == "string" and left.name or tostring(left.itemID or "")
        local rightName = type(right.name) == "string" and right.name or tostring(right.itemID or "")
        return leftName < rightName
    end)
    return recordsOut
end

function NS.GetMerchantReputationVerificationCounts()
    local verified, candidates = 0, 0
    for _, record in pairs(NS.MerchantReputationData.recordsByItemID or {}) do
        if record.verified == true then verified = verified + 1
        elseif record.candidate == true then candidates = candidates + 1 end
    end
    return verified, candidates
end

function NS.GetMerchantReputationItemName(itemID, record)
    if type(record) == "table" and type(record.name) == "string" and record.name ~= "" then
        return record.name
    end
    if C_Item and type(C_Item.GetItemNameByID) == "function" then
        local name = C_Item.GetItemNameByID(itemID)
        if type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

function NS.GetMerchantReputationItemIcon(itemID, record)
    if type(record) == "table" and record.icon then return record.icon end
    if C_Item and type(C_Item.GetItemIconByID) == "function" then
        return C_Item.GetItemIconByID(itemID)
    end
    return nil
end
