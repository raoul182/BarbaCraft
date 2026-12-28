local tocFile = assert(io.open("BarbaCraft.toc", "rb"))
local toc = tocFile:read("*a")
tocFile:close()
assert(not toc:find("UnlearnedRecipes.lua", 1, true),
    "the conflicting filter reactivation module is not loaded by the addon")
local module = io.open("UnlearnedRecipes.lua", "rb")
assert(module == nil, "the obsolete repeated-filter integration is removed from the package source")
for line in toc:gmatch("[^\r\n]+") do
    local path = line:match("^([^#].*)$")
    if path then
        path = path:gsub("^%s+", ""):gsub("%s+$", ""):gsub("\\", "/")
        if path:match("%.lua$") then
            local file = assert(io.open(path, "rb"), "cannot inspect TOC module " .. path)
            local source = file:read("*a")
            file:close()
            assert(not source:find("SetShowUnlearned", 1, true),
                "production modules do not write the native unlearned recipe filter")
        end
    end
end
assert(loadfile("RecipeRows.lua"), "native row decoration remains available without changing provider filters")
print("TestUnlearnedRecipes.lua: all assertions passed")
