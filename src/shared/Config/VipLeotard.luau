-- The leotard that comes with the VIP pass (see RobuxShop). It only changes how players look: their
-- best leotard from Config.Leotards still sets their strength.
local Leotards = require(script.Parent:WaitForChild("Leotards"))

local VipLeotard: Leotards.Leotard = {
	Name = "VIP",
	Cost = 0, -- not sold for wins
	Multiplier = 1,
	Color = Color3.fromRGB(215, 40, 110),
	Accent = Color3.fromRGB(245, 195, 70),
	Material = Enum.Material.Foil,
	Gems = 13,
	GemColor = Color3.fromRGB(255, 215, 90),
	Sparkles = 10,
	Trail = true,
}

return VipLeotard
