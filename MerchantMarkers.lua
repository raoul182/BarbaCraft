local _, NS = ...

-- Native FileDataIDs of the verified objects in Forever 1.60.1.71427.
local textures = {
    quest = "Interface\\GossipFrame\\AvailableQuestIcon",
    commission = 134327,
    crate = 236994,
}

NS.MerchantMarkerSize = 16
NS.MerchantMarkerGap = 5

function NS.SetMerchantMarkerTexture(texture, kind)
    texture:SetTexture(textures[kind])
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetSize(NS.MerchantMarkerSize, NS.MerchantMarkerSize)
end

function NS.MerchantMarkerMarkup(kind)
    return ("|T%s:%d:%d:0:0|t"):format(textures[kind], NS.MerchantMarkerSize, NS.MerchantMarkerSize)
end
