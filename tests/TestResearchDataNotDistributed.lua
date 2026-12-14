local namespace = {}
assert(loadfile("MerchantReputationData.lua"))("BarbaCraft", namespace)

local toc = assert(io.open("BarbaCraft.toc", "r"))
local tocText = toc:read("*a")
toc:close()
assert(not tocText:find("MerchantReputationResearchData.lua", 1, true),
    "development-only research records must not be loaded by the addon")

local research = io.open("MerchantReputationResearchData.lua", "r")
assert(research == nil, "the raw research export must not be present in a distributable checkout")

print("TestResearchDataNotDistributed.lua: all assertions passed")
