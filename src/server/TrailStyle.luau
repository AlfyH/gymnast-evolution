-- Puts a running trail behind a character, replacing any it already has.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Trails = require(Shared.Config.Trails)
local rainbow = require(Shared.rainbow)

local EFFECT_NAME = "RunningTrail"

local TrailStyle = {}

local function addEffect(className: string, root: BasePart): any
	local effect = Instance.new(className)
	effect.Name = EFFECT_NAME
	effect.Parent = root
	return effect
end

function TrailStyle.apply(root: BasePart, style: Trails.Trail?)
	for _, child in root:GetChildren() do
		if child.Name == EFFECT_NAME then
			child:Destroy()
		end
	end
	if not style then
		return
	end

	local colors = if style.Rainbow then rainbow else ColorSequence.new(style.Color, style.Accent)
	local top = addEffect("Attachment", root)
	top.Position = Vector3.new(0, 0.6, 0.4)
	local bottom = addEffect("Attachment", root)
	bottom.Position = Vector3.new(0, -2.2, 0.4)

	local trail = addEffect("Trail", root)
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = colors
	trail.Lifetime = style.Seconds
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.LightEmission = 0.7

	if style.Sparkles then
		local sparkles = addEffect("ParticleEmitter", root)
		sparkles.Color = colors
		sparkles.Rate = style.Sparkles
		sparkles.Lifetime = NumberRange.new(0.4, 0.9)
		sparkles.Speed = NumberRange.new(0.5, 2)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.LightEmission = 1
	end
end

return TrailStyle
