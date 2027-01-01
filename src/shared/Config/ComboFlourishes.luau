-- Combo flourishes sold by Skye in the lobby, in the order they must be bought. They are only for
-- show: effects around the gymnast while they are in the air, from the third trick of a combo.
-- Players can switch between the ones they own. ComboController plays them.
export type ComboFlourish = {
	Name: string,
	Icon: string, -- picture in the store
	Cost: number,
	Color: Color3,
	Accent: Color3,
	Sparkles: number?, -- per second
	Ribbons: number?, -- seconds that ribbons from the hands and feet last, so how long they are
	Confetti: number?, -- pieces thrown out at the top of the trick
	Bubbles: number?, -- the same
	Fireworks: number?, -- the same
	Rainbow: boolean?, -- effects in every color
}

local ComboFlourishes: { ComboFlourish } = {
	{
		Name = "Star Dust",
		Icon = "✨",
		Cost = 50,
		Color = Color3.fromRGB(255, 215, 90),
		Accent = Color3.fromRGB(255, 245, 205),
		Sparkles = 45,
	},
	{
		Name = "Ribbon Twirl",
		Icon = "🎀",
		Cost = 250,
		Color = Color3.fromRGB(255, 110, 175),
		Accent = Color3.fromRGB(255, 210, 230),
		Ribbons = 0.5,
	},
	{
		Name = "Bubble Burst",
		Icon = "🐳",
		Cost = 1000,
		Color = Color3.fromRGB(110, 200, 255),
		Accent = Color3.fromRGB(200, 180, 255),
		Sparkles = 25,
		Bubbles = 26,
	},
	{
		Name = "Candy Storm",
		Icon = "🍭",
		Cost = 4000,
		Color = Color3.fromRGB(255, 95, 130),
		Accent = Color3.fromRGB(100, 220, 170),
		Ribbons = 0.5,
		Confetti = 70,
	},
	{
		Name = "Comet Tail",
		Icon = "☄️",
		Cost = 12000,
		Color = Color3.fromRGB(90, 150, 255),
		Accent = Color3.fromRGB(190, 240, 255),
		Sparkles = 70,
		Ribbons = 1,
	},
	{
		Name = "Firebird",
		Icon = "🔥",
		Cost = 35000,
		Color = Color3.fromRGB(255, 110, 40),
		Accent = Color3.fromRGB(255, 205, 70),
		Sparkles = 80,
		Ribbons = 1.1,
		Fireworks = 2,
	},
	{
		Name = "Rainbow Galaxy",
		Icon = "🦄",
		Cost = 100000,
		Color = Color3.fromRGB(190, 110, 255),
		Accent = Color3.fromRGB(255, 130, 200),
		Sparkles = 100,
		Ribbons = 1.4,
		Confetti = 80,
		Bubbles = 18,
		Fireworks = 4,
		Rainbow = true,
	},
}

return ComboFlourishes
