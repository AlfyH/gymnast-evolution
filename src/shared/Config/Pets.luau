-- Pets, in the order they must be bought: cost in wins, how much they multiply strength gained,
-- and looks. PetModel turns the looks into parts.
export type Pet = {
	Name: string,
	Icon: string, -- picture in the store
	Cost: number,
	Multiplier: number, -- the best one owned counts, whichever one is following
	Color: Color3,
	Accent: Color3, -- tummy, muzzle and inner details
	Ears: ("Floppy" | "Pointy" | "Round")?,
	EarColor: Color3?, -- the same as the body if left out
	Tail: "Short" | "Long" | "Bushy",
	Beak: boolean?, -- instead of a muzzle and nose
	Patches: Color3?, -- around the eyes
	Horn: boolean?,
	Mane: boolean?, -- rainbow colored, down the back of the head
	LionMane: boolean?, -- rainbow colored, all around the face
	Wings: Color3?,
	RainbowWings: boolean?, -- bigger feathered ones that flap
	Hooves: Color3?, -- paws are the same as the body if left out
	Sparkles: boolean?, -- leaves colorful sparkles behind it
	Ribbon: boolean?, -- a rainbow streams out behind it
	Orbs: number?, -- little balls circling it
	Flips: boolean?, -- does a flip whenever its owner does a trick
	Scale: number?, -- how big it is, compared with the others
	Spikes: Color3?, -- along the back
	Rainbow: boolean?, -- body color cycles through the rainbow
}

local Pets: { Pet } = {
	{
		Name = "Biscuit the Puppy",
		Icon = "🐶",
		Cost = 40,
		Multiplier = 2,
		Color = Color3.fromRGB(225, 170, 110),
		Accent = Color3.fromRGB(255, 240, 220),
		Ears = "Floppy",
		EarColor = Color3.fromRGB(150, 95, 60),
		Tail = "Long",
	},
	{
		Name = "Mallow the Kitten",
		Icon = "🐱",
		Cost = 300,
		Multiplier = 3,
		Color = Color3.fromRGB(255, 190, 215),
		Accent = Color3.fromRGB(255, 250, 250),
		Ears = "Pointy",
		Tail = "Long",
	},
	{
		Name = "Cookie the Panda",
		Icon = "🐼",
		Cost = 1200,
		Multiplier = 4,
		Color = Color3.fromRGB(250, 250, 250),
		Accent = Color3.fromRGB(235, 235, 240),
		Ears = "Round",
		EarColor = Color3.fromRGB(60, 50, 65),
		Patches = Color3.fromRGB(60, 50, 65),
		Tail = "Short",
	},
	{
		Name = "Toffee the Fox",
		Icon = "🦊",
		Cost = 5000,
		Multiplier = 5,
		Color = Color3.fromRGB(245, 130, 50),
		Accent = Color3.fromRGB(255, 245, 235),
		Ears = "Pointy",
		Tail = "Bushy",
	},
	{
		Name = "Minty the Penguin",
		Icon = "🐧",
		Cost = 18000,
		Multiplier = 6,
		Color = Color3.fromRGB(70, 190, 175),
		Accent = Color3.fromRGB(245, 255, 252),
		Beak = true,
		Wings = Color3.fromRGB(50, 150, 140),
		Tail = "Short",
	},
	{
		Name = "Sunny the Rainbow Lion",
		Icon = "🦁",
		Cost = 60000,
		Multiplier = 8,
		Color = Color3.fromRGB(255, 196, 92),
		Accent = Color3.fromRGB(255, 238, 205),
		Ears = "Round",
		Tail = "Long",
		LionMane = true,
		Wings = Color3.fromRGB(255, 150, 200),
	},
	{
		Name = "Jellybean the Dragon",
		Icon = "🐲",
		Cost = 150000,
		Multiplier = 10,
		Color = Color3.fromRGB(150, 110, 255),
		Accent = Color3.fromRGB(255, 240, 170),
		Ears = "Pointy",
		Wings = Color3.fromRGB(255, 205, 60),
		Spikes = Color3.fromRGB(255, 205, 60),
		Tail = "Long",
		Rainbow = true,
	},
}

return Pets
