-- Floor tricks: one for each track section, and only done there.
local Gestures = require(script.Parent.Parent:WaitForChild("Gestures"))

export type Trick = {
	Id: string,
	Name: string,
	Icon: string, -- stands for the trick everywhere, for players who can't read
	Section: number, -- position in Sections.List
	Seconds: number,
	Height: number, -- studs the body rises at the top of the trick
	Travel: Vector3, -- studs moved: +X is right, -Z is forwards
	Turn: Vector3, -- whole turns: -X flips forwards, +X backwards, -Z cartwheels right, Y twists
	Gestures: { Gestures.Gesture }, -- swipes to do during it, in order (see Gestures)
	Effects: boolean?, -- fireworks and more (see TrickEffectsController)
}

local Tricks: { Trick } = {
	{
		Id = "Cartwheel",
		Name = "Cartwheel",
		Icon = "🤸",
		Section = 1,
		Seconds = 1.1,
		Height = 0.2,
		Travel = Vector3.new(8, 0, 0),
		Turn = Vector3.new(0, 0, -1),
		Gestures = { "Right" },
	},
	{
		Id = "FrontHandspring",
		Name = "Front Handspring",
		Icon = "🐰",
		Section = 2,
		Seconds = 1.1,
		Height = 0,
		Travel = Vector3.new(0, 0, -10),
		Turn = Vector3.new(-1, 0, 0),
		Gestures = { "Up" },
	},
	{
		Id = "Backflip",
		Name = "Backflip",
		Icon = "🐬",
		Section = 3,
		Seconds = 1.25,
		Height = 5,
		Travel = Vector3.new(0, 0, 4),
		Turn = Vector3.new(1, 0, 0),
		Gestures = { "Down" },
	},
	{
		Id = "FullTwist",
		Name = "Full Twist",
		Icon = "🌀",
		Section = 4,
		Seconds = 1.5,
		Height = 6.5,
		Travel = Vector3.new(0, 0, 6),
		Turn = Vector3.new(1, 1, 0),
		Gestures = { "Up", "Right" },
	},
	{
		Id = "DoubleDouble",
		Name = "Double Double",
		Icon = "🦋",
		Section = 5,
		Seconds = 1.9,
		Height = 9,
		Travel = Vector3.new(0, 0, 8),
		Turn = Vector3.new(2, 2, 0),
		Gestures = { "Down", "Left" },
	},
	{
		Id = "DoubleLayout",
		Name = "Double Layout",
		Icon = "🦅",
		Section = 6,
		Seconds = 2,
		Height = 11,
		Travel = Vector3.new(0, 0, 8),
		Turn = Vector3.new(2, 0, 0),
		Gestures = { "Up", "Down" },
	},
	{
		Id = "TripleBack",
		Name = "Triple Backflip",
		Icon = "🐵",
		Section = 7,
		Seconds = 2.3,
		Height = 14,
		Travel = Vector3.new(0, 0, 8),
		Turn = Vector3.new(3, 0, 0),
		Gestures = { "Down", "Up", "Down" },
	},
	{
		Id = "QuadTwist",
		Name = "Quad Twist",
		Icon = "🌪️",
		Section = 8,
		Seconds = 2.4,
		Height = 16,
		Travel = Vector3.new(0, 0, 8),
		Turn = Vector3.new(1, 4, 0),
		Gestures = { "Left", "Right", "Left" },
	},
	{
		Id = "TripleTriple",
		Name = "Triple Triple",
		Icon = "🚀",
		Section = 9,
		Seconds = 3,
		Height = 24,
		Travel = Vector3.new(0, 0, 10),
		Turn = Vector3.new(3, 3, 0),
		Gestures = { "Up", "Right", "Down" },
	},
	{
		Id = "SugarRushSupernova",
		Name = "SUGAR RUSH SUPERNOVA",
		Icon = "🌈",
		Section = 10,
		Seconds = 6,
		Height = 65,
		Travel = Vector3.new(0, 0, 12),
		Turn = Vector3.new(9, 12, 0),
		Gestures = { "Up", "Right", "Down", "Left" },
		Effects = true,
	},
}

return Tricks
