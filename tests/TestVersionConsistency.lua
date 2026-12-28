local function source(path)
    local file = assert(io.open(path, "rb"), "cannot read " .. path)
    local text = file:read("*a")
    file:close()
    return text
end

local toc = source("BarbaCraft.toc")
local core = source("Core.lua")
local tocVersion = assert(toc:match("## Version:%s*([^\r\n]+)"), "TOC version is missing")
local coreVersion = assert(core:match('NS%.Version%s*=%s*"([^"]+)"'), "Core version is missing")

assert(tocVersion == coreVersion,
    "BarbaCraft.toc and Core.lua must declare the same version")
assert(tocVersion == "0.5.0-alpha13-dev.24.3",
    "TOC and Core.lua must agree on the dev.24.3 maintenance version")
for line in toc:gmatch("[^\r\n]+") do
    local relative = line:match("^([^#].*)$")
    if relative then
        relative = relative:gsub("^%s+", ""):gsub("%s+$", ""):gsub("\\", "/")
        if relative ~= "" then
            local file = io.open(relative, "rb")
            assert(file, "TOC runtime module is missing: " .. relative)
            file:close()
        end
    end
end

print("Version consistency tests passed.")

