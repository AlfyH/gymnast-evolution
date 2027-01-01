-- Auras sold by Beth in the lobby, in the order they must be bought: cost in wins, how much they
-- multiply wins from the track's win pads, and looks (see AuraStyle).
export type Aura = {
	Name: string,
	Icon: string, -- picture in the store
	Cost: number,
	Multiplier: number,
	Color: Color3,
	Accent: Color3,
	Wisps: number, -- rising wisps per second
	Sparkles: number?, -- sparkles per second
	Orbs: number?, -- balls of light circling the player
	Glow: number?, -- brightness of the light it gives off
	Rainbow: boolean?, -- wisps and orbs in every color
}

local Auras: { Aura } = {
	{
		Name = "Sugar Dust",
		Icon = "🤍",
		Cost = 30,
		Multiplier = 2,
		Color = Color3.fromRGB(255, 255, 255),
		Accent = Color3.fromRGB(255, 205, 230),
		Wisps = 8,
	},
	{
		Name = "Bubblegum",
		Icon = "💗",
		Cost = 200,
		Multiplier = 3,
		Color = Color3.fromRGB(255, 105, 180),
		Accent = Color3.fromRGB(255, 190, 225),
		Wisps = 14,
	},
	{
		Name = "Mint Frost",
		Icon = "❄️",
		Cost = 800,
		Multiplier = 4,
		Color = Color3.fromRGB(90, 240, 200),
		Accent = Color3.fromRGB(215, 255, 245),
		Wisps = 18,
		Sparkles = 8,
	},
	{
		Name = "Honey Flame",
		Icon = "🔥",
		Cost = 3000,
		Multiplier = 5,
		Color = Color3.fromRGB(255, 150, 20),
		Accent = Color3.fromRGB(255, 230, 90),
		Wisps = 24,
		Sparkles = 12,
		Glow = 1.5,
	},
	{
		Name = "Berry Storm",
		Icon = "⚡",
		Cost = 10000,
		Multiplier = 6,
		Color = Color3.fromRGB(120, 60, 255),
		Accent = Color3.fromRGB(90, 190, 255),
		Wisps = 28,
		Sparkles = 16,
		Orbs = 2,
		Glow = 2,
	},
	{
		Name = "Cosmic Candy",
		Icon = "🔮",
		Cost = 30000,
		Multiplier = 8,
		Color = Color3.fromRGB(230, 60, 255),
		Accent = Color3.fromRGB(70, 230, 255),
		Wisps = 32,
		Sparkles = 22,
		Orbs = 4,
		Glow = 2.5,
	},
	{
		Name = "Golden Syrup",
		Icon = "👑",
		Cost = 80000,
		Multiplier = 10,
		Color = Color3.fromRGB(255, 200, 40),
		Accent = Color3.fromRGB(255, 250, 200),
		Wisps = 38,
		Sparkles = 30,
		Orbs = 6,
		Glow = 3,
	},
	{
		Name = "Rainbow Rush",
		Icon = "🌈",
		Cost = 200000,
		Multiplier = 15,
		Color = Color3.fromRGB(255, 90, 160),
		Accent = Color3.fromRGB(255, 255, 255),
		Wisps = 46,
		Sparkles = 40,
		Orbs = 8,
		Glow = 4,
		Rainbow = true,
	},
}

return Auras
