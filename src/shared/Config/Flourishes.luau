-- Landing flourishes sold by Freddie in the lobby, in the order they must be bought. They are
-- only for show: a pose after landing, and effects around the landing spot. Players can switch
-- between the ones they own. FlourishController plays them.
export type Flourish = {
	Name: string,
	Icon: string, -- picture in the store
	Cost: number,
	Pose: { [string]: number }, -- see BodyPose; keep the legs nearly straight
	Color: Color3,
	Accent: Color3,
	Confetti: number?, -- pieces thrown up
	Bubbles: number?,
	Rings: number?, -- shockwaves along the floor
	Fireworks: number?,
	Spotlight: boolean?,
	Rainbow: boolean?, -- effects in every color
}

local SALUTE = { Arms = 165, ArmsOut = 30, Waist = -12, Neck = -15 }
local STAR = { ArmsOut = 130, LegsOut = 16, Waist = -6, Neck = -12 }
local BOW = { Arms = -25, ArmsOut = 50, Waist = 65, Neck = 15 }
local POWER = { Arms = 35, ArmsOut = 55, Elbows = 60, Waist = 18, Neck = -15 }
local SHOWMAN = { ArmsOut = 95, Waist = -18, Neck = -20 }

local Flourishes: { Flourish } = {
	{
		Name = "Candy Salute",
		Icon = "🍬",
		Cost = 25,
		Pose = SALUTE,
		Color = Color3.fromRGB(255, 120, 180),
		Accent = Color3.fromRGB(255, 255, 255),
		Confetti = 14,
	},
	{
		Name = "Confetti Pop",
		Icon = "🎉",
		Cost = 150,
		Pose = STAR,
		Color = Color3.fromRGB(255, 200, 60),
		Accent = Color3.fromRGB(80, 170, 255),
		Confetti = 50,
	},
	{
		Name = "Bubble Bow",
		Icon = "🐠",
		Cost = 700,
		Pose = BOW,
		Color = Color3.fromRGB(150, 225, 255),
		Accent = Color3.fromRGB(230, 190, 255),
		Bubbles = 35,
	},
	{
		Name = "Sugar Quake",
		Icon = "💥",
		Cost = 2500,
		Pose = POWER,
		Color = Color3.fromRGB(255, 90, 60),
		Accent = Color3.fromRGB(255, 190, 70),
		Confetti = 20,
		Rings = 2,
	},
	{
		Name = "Firework Finale",
		Icon = "🎆",
		Cost = 9000,
		Pose = SALUTE,
		Color = Color3.fromRGB(190, 90, 255),
		Accent = Color3.fromRGB(90, 220, 255),
		Fireworks = 4,
	},
	{
		Name = "Golden Spotlight",
		Icon = "🌟",
		Cost = 25000,
		Pose = SHOWMAN,
		Color = Color3.fromRGB(255, 205, 50),
		Accent = Color3.fromRGB(255, 250, 200),
		Confetti = 45,
		Rings = 1,
		Spotlight = true,
	},
	{
		Name = "Rainbow Encore",
		Icon = "🌈",
		Cost = 70000,
		Pose = STAR,
		Color = Color3.fromRGB(255, 90, 160),
		Accent = Color3.fromRGB(255, 255, 255),
		Confetti = 80,
		Bubbles = 25,
		Rings = 3,
		Fireworks = 7,
		Spotlight = true,
		Rainbow = true,
	},
}

return Flourishes
