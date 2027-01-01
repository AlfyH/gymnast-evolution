-- The pet that comes with the UnicornPet pass (see RobuxShop). It counts towards strength like the
-- pets in Config.Pets, and is stronger and fancier than all of them.
local Pets = require(script.Parent:WaitForChild("Pets"))

local UnicornPet: Pets.Pet = {
	Name = "Sprinkles the Unicorn",
	Icon = "🦄",
	Cost = 0, -- not sold for wins
	Multiplier = 15,
	Color = Color3.fromRGB(255, 245, 255),
	Accent = Color3.fromRGB(255, 200, 230),
	Ears = "Pointy",
	Horn = true,
	Mane = true,
	Tail = "Bushy",
	RainbowWings = true,
	Hooves = Color3.fromRGB(255, 215, 90),
	Sparkles = true,
	Ribbon = true,
	Orbs = 5,
	Flips = true,
	Scale = 1.4,
}

return UnicornPet
