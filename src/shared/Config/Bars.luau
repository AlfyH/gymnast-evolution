-- Pull-up bar upgrades, in the order they must be bought: cost in wins, strength per pull-up
-- (before the leotard multiplier), and looks (see BarStyle). A player with no upgrades gets
-- Training.StrengthPerRep. Saves store a position in this list, so only add new bars to the end.
export type Bar = {
	Name: string,
	Cost: number,
	StrengthPerRep: number,
	PowerRep: number?, -- multiplies the strength from every 10th pull-up in a row
	Color: Color3, -- the bar
	Accent: Color3, -- the posts, and blended into the effects
	Material: Enum.Material,
	Thickness: number,
	Burst: number, -- pieces thrown out on every pull-up
	Sparkles: number?, -- per second
	Flames: number?, -- per second
	Orbs: number?, -- balls of light spiralling along the bar
	Glow: number?, -- brightness of the light it gives off
	Rainbow: boolean?, -- cycles through every color
}

local Bars: { Bar } = {
	{
		Name = "Steel",
		Cost = 25,
		StrengthPerRep = 2,
		Color = Color3.fromRGB(110, 150, 190),
		Accent = Color3.fromRGB(215, 230, 245),
		Material = Enum.Material.DiamondPlate,
		Thickness = 0.3,
		Burst = 6,
	},
	{
		Name = "Titanium",
		Cost = 150,
		StrengthPerRep = 3,
		Color = Color3.fromRGB(90, 220, 190),
		Accent = Color3.fromRGB(40, 110, 130),
		Material = Enum.Material.Foil,
		Thickness = 0.32,
		Burst = 10,
		Sparkles = 6,
	},
	{
		Name = "Golden",
		Cost = 600,
		StrengthPerRep = 5,
		PowerRep = 3,
		Color = Color3.fromRGB(255, 200, 40),
		Accent = Color3.fromRGB(255, 240, 170),
		Material = Enum.Material.Foil,
		Thickness = 0.34,
		Burst = 14,
		Sparkles = 14,
		Glow = 1,
	},
	{
		Name = "Cosmic",
		Cost = 2500,
		StrengthPerRep = 8,
		PowerRep = 4,
		Color = Color3.fromRGB(190, 80, 255),
		Accent = Color3.fromRGB(60, 40, 130),
		Material = Enum.Material.Neon,
		Thickness = 0.36,
		Burst = 18,
		Sparkles = 18,
		Orbs = 3,
		Glow = 1.5,
	},
	{
		Name = "Lava Cake",
		Cost = 10000,
		StrengthPerRep = 13,
		PowerRep = 5,
		Color = Color3.fromRGB(255, 90, 20),
		Accent = Color3.fromRGB(95, 35, 25),
		Material = Enum.Material.Neon,
		Thickness = 0.38,
		Burst = 24,
		Flames = 30,
		Glow = 2,
	},
	{
		Name = "Thunder Pop",
		Cost = 30000,
		StrengthPerRep = 20,
		PowerRep = 6,
		Color = Color3.fromRGB(255, 240, 80),
		Accent = Color3.fromRGB(50, 80, 255),
		Material = Enum.Material.Neon,
		Thickness = 0.4,
		Burst = 30,
		Sparkles = 40,
		Orbs = 6,
		Glow = 2.5,
	},
	{
		Name = "Frozen Star",
		Cost = 80000,
		StrengthPerRep = 32,
		PowerRep = 8,
		Color = Color3.fromRGB(120, 235, 255),
		Accent = Color3.fromRGB(235, 250, 255),
		Material = Enum.Material.Neon,
		Thickness = 0.42,
		Burst = 38,
		Sparkles = 50,
		Flames = 20,
		Orbs = 8,
		Glow = 3,
	},
	{
		Name = "Rainbow Blaze",
		Cost = 200000,
		StrengthPerRep = 50,
		PowerRep = 10,
		Color = Color3.fromRGB(255, 90, 160),
		Accent = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.Neon,
		Thickness = 0.45,
		Burst = 50,
		Sparkles = 60,
		Flames = 40,
		Orbs = 12,
		Glow = 4,
		Rainbow = true,
	},
}

return Bars
