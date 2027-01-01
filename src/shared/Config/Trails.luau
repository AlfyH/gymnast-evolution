-- Running trails, which are no longer sold but still work for players who bought them. Saves refer
-- to them by position, so keep the order. Running speed is in studs per second (16 is normal), and
-- TrailStyle draws the looks.
export type Trail = {
	Name: string,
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
		Speed = 18,
		Color = Color3.fromRGB(120, 220, 255),
		Accent = Color3.fromRGB(255, 255, 255),
		Seconds = 0.4,
	},
	{
		Name = "Lemonade",
		Speed = 20,
		Color = Color3.fromRGB(255, 235, 80),
		Accent = Color3.fromRGB(255, 255, 210),
		Seconds = 0.5,
	},
	{
		Name = "Watermelon",
		Speed = 22,
		Color = Color3.fromRGB(255, 80, 110),
		Accent = Color3.fromRGB(90, 220, 110),
		Seconds = 0.6,
	},
	{
		Name = "Sunset",
		Speed = 24,
		Color = Color3.fromRGB(255, 140, 50),
		Accent = Color3.fromRGB(200, 70, 190),
		Seconds = 0.8,
		Sparkles = 8,
	},
	{
		Name = "Tropical Storm",
		Speed = 27,
		Color = Color3.fromRGB(0, 220, 190),
		Accent = Color3.fromRGB(70, 90, 255),
		Seconds = 1,
		Sparkles = 14,
	},
	{
		Name = "Golden Hour",
		Speed = 30,
		Color = Color3.fromRGB(255, 205, 50),
		Accent = Color3.fromRGB(255, 120, 60),
		Seconds = 1.2,
		Sparkles = 22,
	},
	{
		Name = "Endless Summer",
		Speed = 35,
		Color = Color3.fromRGB(255, 90, 160),
		Accent = Color3.fromRGB(255, 255, 255),
		Seconds = 1.6,
		Sparkles = 36,
		Rainbow = true,
	},
}

return Trails
