-- Leotards, in the order they must be bought: cost in wins, strength multiplier, and looks.
-- Each needs a stand with a matching Tier in assets/map/Lobby/LeotardShop.model.json. The
-- display leotards on the stands take their looks from here when the game runs.
export type Leotard = {
	Name: string,
	Cost: number,
	Multiplier: number,
	Color: Color3, -- body and legs
	Accent: Color3, -- sleeves and hips, and blended into the effects
	Material: Enum.Material, -- not Neon, which makes the whole body glow
	Gems: number?, -- gems on the chest, up to 13 (see LeotardStyle)
	GemColor: Color3?,
	Sparkles: number?, -- sparkles per second
	Glow: number?, -- brightness of the light it gives off
	Trail: boolean?, -- leaves a streak behind when moving
	Rainbow: boolean?, -- body color cycles through the rainbow
}

local Leotards: { Leotard } = {
	{
		Name = "Bronze",
		Cost = 10,
		Multiplier = 2,
		Color = Color3.fromRGB(190, 115, 60),
		Accent = Color3.fromRGB(150, 85, 40),
		Material = Enum.Material.Fabric,
	},
	{
		Name = "Silver",
		Cost = 50,
		Multiplier = 4,
		Color = Color3.fromRGB(190, 200, 215),
		Accent = Color3.fromRGB(120, 130, 150),
		Material = Enum.Material.Metal,
	},
	{
		Name = "Gold",
		Cost = 250,
		Multiplier = 8,
		Color = Color3.fromRGB(255, 200, 40),
		Accent = Color3.fromRGB(255, 240, 170),
		Material = Enum.Material.Foil,
		Sparkles = 4,
	},
	{
		Name = "Diamond",
		Cost = 1000,
		Multiplier = 16,
		Color = Color3.fromRGB(70, 210, 255),
		Accent = Color3.fromRGB(225, 250, 255),
		Material = Enum.Material.Foil,
		Gems = 1,
		GemColor = Color3.fromRGB(255, 255, 255),
		Sparkles = 8,
		Glow = 0.2,
	},
	{
		Name = "Galaxy",
		Cost = 4000,
		Multiplier = 32,
		Color = Color3.fromRGB(80, 35, 160),
		Accent = Color3.fromRGB(215, 90, 255),
		Material = Enum.Material.Foil,
		Gems = 3,
		GemColor = Color3.fromRGB(255, 150, 240),
		Sparkles = 9,
		Glow = 0.25,
	},
	{
		Name = "Inferno",
		Cost = 8000,
		Multiplier = 48,
		Color = Color3.fromRGB(255, 70, 20),
		Accent = Color3.fromRGB(255, 190, 40),
		Material = Enum.Material.Foil,
		Gems = 5,
		GemColor = Color3.fromRGB(255, 225, 90),
		Sparkles = 10,
		Glow = 0.3,
	},
	{
		Name = "Aurora",
		Cost = 15000,
		Multiplier = 72,
		Color = Color3.fromRGB(40, 255, 170),
		Accent = Color3.fromRGB(90, 120, 255),
		Material = Enum.Material.Foil,
		Gems = 7,
		GemColor = Color3.fromRGB(255, 90, 200),
		Sparkles = 12,
		Glow = 0.35,
		Trail = true,
	},
	{
		Name = "Thunder",
		Cost = 30000,
		Multiplier = 110,
		Color = Color3.fromRGB(255, 235, 60),
		Accent = Color3.fromRGB(60, 90, 255),
		Material = Enum.Material.Foil,
		Gems = 9,
		GemColor = Color3.fromRGB(40, 70, 230),
		Sparkles = 14,
		Glow = 0.4,
		Trail = true,
	},
	{
		Name = "Solar",
		Cost = 60000,
		Multiplier = 170,
		Color = Color3.fromRGB(255, 140, 0),
		Accent = Color3.fromRGB(255, 255, 210),
		Material = Enum.Material.Foil,
		Gems = 11,
		GemColor = Color3.fromRGB(220, 20, 50),
		Sparkles = 16,
		Glow = 0.45,
		Trail = true,
	},
	{
		Name = "Celestial",
		Cost = 120000,
		Multiplier = 256,
		Color = Color3.fromRGB(255, 120, 220),
		Accent = Color3.fromRGB(220, 210, 230),
		Material = Enum.Material.Foil,
		Gems = 13,
		GemColor = Color3.fromRGB(255, 255, 255),
		Sparkles = 20,
		Glow = 0.5,
		Trail = true,
		Rainbow = true,
	},
}

return Leotards
