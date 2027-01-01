-- Running trails sold by Summer in the lobby, in the order they must be bought: cost in wins,
-- running speed (in studs per second; 16 is normal), and looks (see TrailStyle).
export type Trail = {
	Name: string,
	Icon: string, -- picture in the store
	Cost: number,
	Speed: number,
	Color: Color3,
	Accent: Color3,
	Seconds: number, -- how long the trail lasts, so how far it stretches
	Sparkles: number?, -- per second
	Rainbow: boolean?,
}

local Trails: { Trail } = {
	{
		Name = "Sea Breeze",
		Icon = "🌊",
		Cost = 20,
		Speed = 18,
		Color = Color3.fromRGB(120, 220, 255),
		Accent = Color3.fromRGB(255, 255, 255),
		Seconds = 0.4,
	},
	{
		Name = "Lemonade",
		Icon = "🍋",
		Cost = 120,
		Speed = 20,
		Color = Color3.fromRGB(255, 235, 80),
		Accent = Color3.fromRGB(255, 255, 210),
		Seconds = 0.5,
	},
	{
		Name = "Watermelon",
		Icon = "🍉",
		Cost = 600,
		Speed = 22,
		Color = Color3.fromRGB(255, 80, 110),
		Accent = Color3.fromRGB(90, 220, 110),
		Seconds = 0.6,
	},
	{
		Name = "Sunset",
		Icon = "🌇",
		Cost = 2500,
		Speed = 24,
		Color = Color3.fromRGB(255, 140, 50),
		Accent = Color3.fromRGB(200, 70, 190),
		Seconds = 0.8,
		Sparkles = 8,
	},
	{
		Name = "Tropical Storm",
		Icon = "🌴",
		Cost = 9000,
		Speed = 27,
		Color = Color3.fromRGB(0, 220, 190),
		Accent = Color3.fromRGB(70, 90, 255),
		Seconds = 1,
		Sparkles = 14,
	},
	{
		Name = "Golden Hour",
		Icon = "☀️",
		Cost = 30000,
		Speed = 30,
		Color = Color3.fromRGB(255, 205, 50),
		Accent = Color3.fromRGB(255, 120, 60),
		Seconds = 1.2,
		Sparkles = 22,
	},
	{
		Name = "Endless Summer",
		Icon = "🌈",
		Cost = 100000,
		Speed = 35,
		Color = Color3.fromRGB(255, 90, 160),
		Accent = Color3.fromRGB(255, 255, 255),
		Seconds = 1.6,
		Sparkles = 36,
		Rainbow = true,
	},
}

return Trails
