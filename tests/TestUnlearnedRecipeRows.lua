local namespace = { ReportIssue = function() end }
assert(loadfile("RecipeRows.lua"))("BarbaCraft", namespace)

local createdTextures = 0
local function newRow(data, learned)
    local row = { learned = learned, Label = {} }
    function row:GetElementData() return data end
    function row:CreateTexture()
        createdTextures = createdTextures + 1
        local line = { shown = false }
        function line:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
        function line:SetHeight(value) self.height = value end
        function line:ClearAllPoints() self.points = {} end
        function line:SetPoint(...) self.points = { ... } end
        function line:SetWidth(value) self.width = value end
        function line:Show() self.shown = true end
        function line:Hide() self.shown = false end
        return line
    end
    function row.Label:GetStringWidth() return 75 end
    function row.Label:GetWidth() return 180 end
    function row.Label:GetVertexColor() return 0.8, 0.6, 0.2 end
    return row
end

local unlearned = newRow({ data = { recipeInfo = { learned = false } } })
assert(namespace.UpdateUnlearnedRecipeRowDecoration(unlearned) and unlearned.__BarbaCraftStrikeLine.shown,
    "an unlearned native recipe row is marked through an overlay on its existing label")
assert(unlearned.__BarbaCraftStrikeLine.width == 75 and unlearned.__BarbaCraftStrikeLine.height == 1,
    "the strike follows the actual native name width and does not change font, size, or alignment")
assert(unlearned.__BarbaCraftStrikeLine.color[1] == 0.8 and unlearned.__BarbaCraftStrikeLine.color[2] == 0.6,
    "the strike uses the native current label color")
unlearned.learned = true
namespace.UpdateUnlearnedRecipeRowDecoration(unlearned)
assert(not unlearned.__BarbaCraftStrikeLine.shown,
    "a recycled row for a learned recipe has no stale strike-through")
assert(createdTextures == 1, "recycled rows reuse the same overlay instead of accumulating textures")

local legacyFlag = newRow({ data = { recipeInfo = { isLearned = false } } })
namespace.UpdateUnlearnedRecipeRowDecoration(legacyFlag)
assert(legacyFlag.__BarbaCraftStrikeLine.shown,
    "Forever rows exposing isLearned are marked as unlearned")
local unknown = newRow({ data = { recipeInfo = {} } })
namespace.UpdateUnlearnedRecipeRowDecoration(unknown)
assert(not unknown.__BarbaCraftStrikeLine.shown,
    "an unknown learning state is never represented as unlearned")

print("TestUnlearnedRecipeRows.lua: all assertions passed")
