-- Pull-up bar upgrades, in order: cost in wins, and strength per pull-up (before the leotard
-- multiplier). A player with no upgrades gets Training.StrengthPerRep.
export type Bar = {
	Name: string,
	Cost: number,
	StrengthPerRep: number,
	Color: Color3,
}

local Bars: { Bar } = {
	{ Name = "Steel", Cost = 25, StrengthPerRep = 2, Color = Color3.fromRGB(110, 150, 190) },
	{ Name = "Titanium", Cost = 150, StrengthPerRep = 3, Color = Color3.fromRGB(90, 220, 190) },
	{ Name = "Golden", Cost = 600, StrengthPerRep = 5, Color = Color3.fromRGB(255, 200, 40) },
	{ Name = "Cosmic", Cost = 2500, StrengthPerRep = 8, Color = Color3.fromRGB(190, 80, 255) },
}

return Bars
