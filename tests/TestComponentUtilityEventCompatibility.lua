local frames = {}
local supportedEvents = {
    TRADE_SKILL_SHOW = true,
    TRADE_SKILL_LIST_UPDATE = true,
    TRADE_SKILL_DATA_SOURCE_CHANGED = true,
    TRADE_SKILL_CLOSE = true,
    SKILL_LINES_CHANGED = true,
    NEW_RECIPE_LEARNED = true,
}

CreateFrame = function()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event)
        if not supportedEvents[event] then
            error('Frame:RegisterEvent(): Attempt to register unknown event "' .. tostring(event) .. '"')
        end
        self.events[event] = true
    end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = frame
    return frame
end

local legacyOK, legacyError = pcall(function() frames[1] = CreateFrame(); frames[1]:RegisterEvent("PLAYER_SKILL_UPDATE") end)
assert(not legacyOK and legacyError:find('unknown event "PLAYER_SKILL_UPDATE"', 1, true),
    "the compatibility fixture reproduces Forever's rejected PLAYER_SKILL_UPDATE event")

local namespace = {}
SlashCmdList = {}
assert(loadfile("ComponentUtilityScanner.lua"))("BarbaCraft", namespace)
local scanner = frames[#frames]
assert(scanner.events.PLAYER_SKILL_UPDATE == nil, "the scanner never registers the unsupported event")
assert(scanner.events.SKILL_LINES_CHANGED and scanner.events.NEW_RECIPE_LEARNED,
    "the scanner uses Forever's skill-change and learned-recipe events")
for event in pairs(supportedEvents) do
    assert(scanner.events[event], "the scanner registers the documented event " .. event)
end
print("TestComponentUtilityEventCompatibility.lua: all assertions passed")
