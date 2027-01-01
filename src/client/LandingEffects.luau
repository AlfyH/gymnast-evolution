-- One-off effects for landings: shockwaves, fireworks, confetti, bubbles and a spotlight.
-- Each one cleans up after itself.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local FEET = Vector3.yAxis * -2.5 -- from the middle of the body

local SPLASH_COLORS = {
	Color3.fromRGB(255, 95, 150),
	Color3.fromRGB(90, 190, 255),
	Color3.fromRGB(255, 210, 70),
	Color3.fromRGB(110, 225, 140),
}
local SPLASH_COUNT = 10 -- of each color

local LandingEffects = {}

local function createPart(name: string, shape: Enum.PartType, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- An emitter at a point, for use with Emit.
local function createEmitter(position: Vector3, colors: ColorSequence): ParticleEmitter
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = Workspace.Terrain
	Debris:AddItem(anchor, 4)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = colors
	emitter.LightEmission = 1
	emitter.Parent = anchor
	return emitter
end

function LandingEffects.firework(position: Vector3, color: Color3)
	local burst = createEmitter(position, ColorSequence.new(color))
	burst.Size = NumberSequence.new(1.6, 0)
	burst.Lifetime = NumberRange.new(1, 1.8)
	burst.Speed = NumberRange.new(18, 30)
	burst.Drag = 2
	burst.SpreadAngle = Vector2.new(180, 180)
	burst:Emit(45)
end

-- Rings spreading along the floor, one for each color.
function LandingEffects.shockwave(position: Vector3, colors: { Color3 })
	for index, color in colors do
		local ring = createPart("Shockwave", Enum.PartType.Cylinder, color)
		ring.Size = Vector3.new(0.3, 2, 2)
		ring.CFrame = CFrame.new(position + FEET) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.3
		ring.Parent = Workspace

		local width = 18 * index
		TweenService:Create(ring, TweenInfo.new(0.4 + 0.2 * index, Enum.EasingStyle.Quad), {
			Size = Vector3.new(0.3, width, width),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 1.5)
	end
end

function LandingEffects.confetti(position: Vector3, color: Color3, count: number)
	local confetti = createEmitter(position, ColorSequence.new(color))
	confetti.Size = NumberSequence.new(0.5, 0.3)
	confetti.Lifetime = NumberRange.new(1.2, 2)
	confetti.Speed = NumberRange.new(12, 22)
	confetti.Drag = 1.5
	confetti.Acceleration = Vector3.yAxis * -18
	confetti.SpreadAngle = Vector2.new(50, 50)
	confetti.Rotation = NumberRange.new(0, 360)
	confetti.RotSpeed = NumberRange.new(-300, 300)
	confetti.LightEmission = 0.3
	confetti:Emit(count)
end

function LandingEffects.bubbles(position: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local bubble = createPart("Bubble", Enum.PartType.Ball, color)
		bubble.Material = Enum.Material.Glass
		bubble.Transparency = 0.45
		bubble.Size = Vector3.one * (0.3 + math.random() * 0.7)
		local offset = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 7
		bubble.Position = position + FEET + offset
		bubble.Parent = Workspace

		local seconds = 1.2 + math.random() * 1.2
		TweenService:Create(bubble, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
			Position = bubble.Position + offset * 0.4 + Vector3.yAxis * (5 + math.random() * 5),
			Transparency = 1,
		}):Play()
		Debris:AddItem(bubble, seconds)
	end
end

-- Colorful balls and bubbles flying up, for landing in the ball pit.
function LandingEffects.ballSplash(position: Vector3)
	for _, color in SPLASH_COLORS do
		LandingEffects.bubbles(position, color, SPLASH_COUNT)
		LandingEffects.confetti(position, color, SPLASH_COUNT)
	end
end

function LandingEffects.spotlight(position: Vector3, color: Color3)
	local height = 40
	local beam = createPart("Spotlight", Enum.PartType.Cylinder, color)
	beam.Size = Vector3.new(height, 8, 8)
	beam.CFrame = CFrame.new(position + FEET + Vector3.yAxis * height / 2)
		* CFrame.Angles(0, 0, math.rad(90))
	beam.Transparency = 0.7
	beam.Parent = Workspace
	TweenService:Create(beam, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = Vector3.new(height, 3, 3),
		Transparency = 1,
	}):Play()
	Debris:AddItem(beam, 1.4)
end

return LandingEffects
