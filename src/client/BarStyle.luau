-- Dresses a pull-up bar and its posts in an upgrade's looks. Only affects this player's view.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Bars = require(Config:WaitForChild("Bars"))
local rainbow = require(ReplicatedStorage.Shared:WaitForChild("rainbow"))

local EFFECT_NAME = "BarEffect"
local RAINBOW_TAG = "RainbowLeotard" -- RainbowController cycles the color of anything with this
local ORB_LAPS_PER_SECOND = 0.25 -- from one end of the bar to the other
local ORB_TURNS = 4 -- around the bar on each lap

export type Orb = { part: Part, bar: BasePart, place: number }

local BarStyle = {}

local function getColors(bar: Bars.Bar): ColorSequence
	return if bar.Rainbow then rainbow else ColorSequence.new(bar.Color, bar.Accent)
end

local function addEffect(className: string, part: BasePart): any
	local effect = Instance.new(className)
	effect.Name = EFFECT_NAME
	effect.Parent = part
	return effect
end

local function paint(part: BasePart, color: Color3, bar: Bars.Bar)
	part.Color = color
	part.Material = bar.Material
	if bar.Rainbow then
		CollectionService:AddTag(part, RAINBOW_TAG)
	end
end

-- Takes off an upgrade's effects. The colors stay until something else changes them.
function BarStyle.clear(part: BasePart)
	CollectionService:RemoveTag(part, RAINBOW_TAG)
	for _, child in part:GetChildren() do
		if child.Name == EFFECT_NAME then
			child:Destroy()
		end
	end
end

-- Returns the orbs, which need moving every frame with moveOrbs.
function BarStyle.apply(part: BasePart, posts: { BasePart }, bar: Bars.Bar): { Orb }
	BarStyle.clear(part)
	paint(part, bar.Color, bar)
	part.Size = Vector3.new(part.Size.X, bar.Thickness, bar.Thickness)
	for _, post in posts do
		BarStyle.clear(post)
		paint(post, bar.Accent, bar)
	end

	-- Short bars, like the one on display, get fewer particles.
	local amount = math.min(part.Size.X / 12, 1)
	local colors = getColors(bar)
	if bar.Sparkles then
		local sparkles = addEffect("ParticleEmitter", part)
		sparkles.Color = colors
		sparkles.Rate = bar.Sparkles * amount
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.Lifetime = NumberRange.new(0.5, 1.2)
		sparkles.Speed = NumberRange.new(1, 3)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.LightEmission = 1
	end
	if bar.Flames then
		local flames = addEffect("ParticleEmitter", part)
		flames.Texture = "rbxasset://textures/particles/fire_main.dds"
		flames.Color = colors
		flames.Rate = bar.Flames * amount
		flames.Size = NumberSequence.new(0.9, 0.1)
		flames.Transparency = NumberSequence.new(0.35, 1)
		flames.Lifetime = NumberRange.new(0.4, 0.8)
		flames.Speed = NumberRange.new(2, 4)
		flames.Rotation = NumberRange.new(0, 360)
		flames.LightEmission = 1
	end
	if bar.Glow then
		local light = addEffect("PointLight", part)
		light.Color = bar.Color
		light.Brightness = bar.Glow
		light.Range = 16 * amount
	end

	local orbs: { Orb } = {}
	local count = math.ceil((bar.Orbs or 0) * amount)
	for index = 1, count do
		local orb = addEffect("Part", part)
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.one * 0.3
		orb.Material = Enum.Material.Neon
		orb.Color = if bar.Rainbow
			then Color3.fromHSV(index / count, 0.75, 1)
			else bar.Color:Lerp(Color3.new(1, 1, 1), index % 2 * 0.6)
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanTouch = false
		orb.CanQuery = false
		orb.CastShadow = false
		orbs[index] = { part = orb, bar = part, place = index / count }
	end
	return orbs
end

-- Spirals the orbs along their bar.
function BarStyle.moveOrbs(orbs: { Orb })
	for _, orb in orbs do
		local lap = (os.clock() * ORB_LAPS_PER_SECOND + orb.place) % 1
		local angle = lap * ORB_TURNS * 2 * math.pi
		orb.part.CFrame = orb.bar.CFrame
			* CFrame.new((lap - 0.5) * orb.bar.Size.X, 0, 0)
			* CFrame.Angles(angle, 0, 0)
			* CFrame.new(0, 0.6, 0)
	end
end

return BarStyle
