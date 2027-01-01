-- Applies a leotard's looks to a set of parts: a player's body, or a shop display.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Leotards = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Leotards")
)

local EFFECT_NAME = "LeotardEffect"
local RAINBOW_TAG = "RainbowLeotard" -- animated by RainbowController

-- Where gems go on the front of the torso, in the order they are added.
-- From the centre (0, 0) to the edges (-1 or 1): X is across, Y is up.
local GEM_POSITIONS = {
	Vector2.new(0, 0.3),
	Vector2.new(-0.3, 0.5),
	Vector2.new(0.3, 0.5),
	Vector2.new(-0.6, 0.7),
	Vector2.new(0.6, 0.7),
	Vector2.new(0, -0.05),
	Vector2.new(0, -0.4),
	Vector2.new(-0.3, 0.1),
	Vector2.new(0.3, 0.1),
	Vector2.new(-0.6, 0.3),
	Vector2.new(0.6, 0.3),
	Vector2.new(-0.6, -0.1),
	Vector2.new(0.6, -0.1),
}

local LeotardStyle = {}

local function addEffect(className: string, parent: Instance): any
	local effect = Instance.new(className)
	effect.Name = EFFECT_NAME
	effect.Parent = parent
	return effect
end

local function addGems(torso: BasePart, count: number, color: Color3)
	local half = torso.Size / 2
	for index = 1, math.min(count, #GEM_POSITIONS) do
		local position = GEM_POSITIONS[index]
		local width = half.X * (if index == 1 then 0.3 else 0.2) -- the centre gem is bigger

		local gem = Instance.new("Part")
		gem.Name = EFFECT_NAME
		gem.Size = Vector3.new(width, width, 0.15)
		gem.Color = color
		gem.Material = Enum.Material.Glass
		gem.Reflectance = 0.3
		gem.CanCollide = false
		gem.CanTouch = false
		gem.CanQuery = false
		gem.Massless = true
		-- Turned 45 degrees to look like a cut diamond.
		gem.CFrame = torso.CFrame
			* CFrame.new(position.X * half.X, position.Y * half.Y, -half.Z)
			* CFrame.Angles(0, 0, math.rad(45))

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = gem
		weld.Parent = gem
		gem.Parent = torso
	end
end

local function addEffects(torso: BasePart, leotard: Leotards.Leotard)
	local colors = ColorSequence.new(leotard.Color, leotard.Accent)

	if leotard.Gems then
		addGems(torso, leotard.Gems, leotard.GemColor or leotard.Accent)
	end

	if leotard.Sparkles then
		local sparkles = addEffect("ParticleEmitter", torso)
		sparkles.Color = colors
		sparkles.Rate = leotard.Sparkles
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.Lifetime = NumberRange.new(0.8, 1.6)
		sparkles.Speed = NumberRange.new(1, 3)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.LightEmission = 0.4
	end

	if leotard.Glow then
		local light = addEffect("PointLight", torso)
		light.Color = leotard.Color
		light.Brightness = leotard.Glow
		light.Range = 7
	end

	if leotard.Trail then
		local left = addEffect("Attachment", torso)
		left.Position = Vector3.new(-torso.Size.X / 2, 0, 0)
		local right = addEffect("Attachment", torso)
		right.Position = Vector3.new(torso.Size.X / 2, 0, 0)

		local trail = addEffect("Trail", torso)
		trail.Attachment0 = left
		trail.Attachment1 = right
		trail.Color = colors
		trail.Transparency = NumberSequence.new(0.5, 1)
		trail.Lifetime = 0.5
		trail.LightEmission = 0.3
	end
end

-- The first body part should be the torso; effects are attached to it.
function LeotardStyle.apply(
	bodyParts: { BasePart },
	accentParts: { BasePart },
	leotard: Leotards.Leotard
)
	for _, part in bodyParts do
		part.Color = leotard.Color
		part.Material = leotard.Material
		if leotard.Rainbow then
			CollectionService:AddTag(part, RAINBOW_TAG)
		else
			CollectionService:RemoveTag(part, RAINBOW_TAG)
		end
	end
	for _, part in accentParts do
		part.Color = leotard.Accent
		part.Material = leotard.Material
	end

	local torso = bodyParts[1]
	if torso then
		for _, child in torso:GetChildren() do
			if child.Name == EFFECT_NAME then
				child:Destroy()
			end
		end
		addEffects(torso, leotard)
	end
end

return LeotardStyle
