-- The pet that comes with the LionPet pass (see RobuxShop). It counts towards strength like the
-- pets in Config.Pets.
local Pets = require(script.Parent:WaitForChild("Pets"))

local LionPet: Pets.Pet = {
	Name = "Sunny the Rainbow Lion",
	Icon = "🦁",
	Cost = 0, -- not sold for wins
	Multiplier = 5,
	Color = Color3.fromRGB(255, 196, 92),
	Accent = Color3.fromRGB(255, 238, 205),
	Ears = "Round",
	Tail = "Long",
	LionMane = true,
	Wings = Color3.fromRGB(255, 150, 200),
}

return LionPet
