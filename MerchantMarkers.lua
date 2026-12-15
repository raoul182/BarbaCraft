local _, NS = ...

local markers = {
    quest = { texture = "Interface\\GossipFrame\\AvailableQuestIcon" },
    commission = { atlas = "poi-workorders", itemID = 264127, texture = "Interface\\QuestFrame\\UI-QuestLog-BookIcon" },
    crate = { atlas = "ui_icon_chest_npcreward", itemID = 248684, texture = "Interface\\Icons\\INV_Misc_Crate_01" },
}

NS.MerchantMarkerSize = 16
NS.MerchantMarkerGap = 5

local function artwork(kind)
    local marker = markers[kind]
    if marker.atlas and C_Texture and C_Texture.GetAtlasInfo then
        local info = C_Texture.GetAtlasInfo(marker.atlas)
        if info and info.width and info.width > 0 and info.height and info.height > 0 then
            return marker.atlas, true, info.width / info.height
        end
    end
    local icon = marker.itemID and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(marker.itemID)
    return icon or marker.texture, false, 1
end

local function dimensions(ratio)
    local size = NS.MerchantMarkerSize
    return math.max(1, math.floor(size * math.min(1, ratio) + 0.5)),
        math.max(1, math.floor(size * math.min(1, 1 / ratio) + 0.5))
end

function NS.SetMerchantMarkerTexture(texture, kind)
    local asset, isAtlas, ratio = artwork(kind)
    local width, height = dimensions(ratio)
    if isAtlas then texture:SetAtlas(asset)
    else
        texture:SetTexture(asset)
        texture:SetTexCoord(0, 1, 0, 1)
    end
    texture:SetSize(width, height)
end

function NS.MerchantMarkerMarkup(kind)
    local asset, isAtlas, ratio = artwork(kind)
    local width, height = dimensions(ratio)
    if isAtlas then return ("|A:%s:%d:%d:0:0|a"):format(asset, height, width) end
    return ("|T%s:%d:%d:0:0|t"):format(asset, height, width)
end
