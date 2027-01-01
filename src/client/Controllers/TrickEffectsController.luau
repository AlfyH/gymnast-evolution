-- Extra effects for tricks with Effects = true: a rainbow streak, a shower of sparkles and
-- fireworks on the way, then a shockwave on landing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 150)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
})
local SHOCKWAVE_COLORS = {
	Color3.fromHSV(1 / 3, 0.6, 1),
	Color3.fromHSV(2 / 3, 0.6, 1),
	Color3.fromHSV(1, 0.6, 1),
}
local FIREWORK_COUNT = 10

local TrickEffectsController = {}

local function hasEffects(trickId: unknown): boolean
	for _, trick in Tricks do
		if trick.Id == trickId then
			return trick.Effects == true
		end
	end
	return false
end

local function addBodyEffects(root: BasePart): { Instance }
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 2, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -2, 0)
	bottom.Parent = root

	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = RAINBOW
	trail.Lifetime = 1
	trail.LightEmission = 1
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = root

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Color = RAINBOW
	sparkles.Rate = 90
	sparkles.Size = NumberSequence.new(1, 0)
	sparkles.Lifetime = NumberRange.new(0.8, 1.6)
	sparkles.Speed = NumberRange.new(4, 12)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.LightEmission = 1
	sparkles.Parent = root

	return { top, bottom, trail, sparkles }
end

local function watchCharacter(character: Model)
	local effects: { Instance }? = nil
	local landing: CFrame? = nil

	local function finishEffects()
		if effects then
			for _, effect in effects do
				effect:Destroy()
			end
			effects = nil
			local hasFallen = character:GetAttribute("TrickStart") == nil
				and character:GetAttribute("TrickFalls") ~= nil
			if landing and not hasFallen then
				LandingEffects.shockwave(landing.Position, SHOCKWAVE_COLORS)
			end
		end
	end

	character:GetAttributeChangedSignal("TrickStart"):Connect(function()
		finishEffects() -- in a routine, the next trick starts straight after the last
		local root = character:FindFirstChild("HumanoidRootPart")
		local started = character:GetAttribute("TrickStart") ~= nil
		if started and root and root:IsA("BasePart") then
			if not hasEffects(character:GetAttribute("TrickId")) then
				return
			end
			landing = character:GetAttribute("TrickTo") :: CFrame?
			local current = addBodyEffects(root)
			effects = current

			task.spawn(function()
				for _ = 1, FIREWORK_COUNT do
					task.wait(0.45)
					if effects ~= current then
						return
					end
					LandingEffects.firework(
						root.Position
							+ Vector3.new(
								math.random(-25, 25),
								math.random(-5, 12),
								math.random(-25, 25)
							),
						Color3.fromHSV(math.random(), 0.7, 1)
					)
				end
			end)
		end
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

function TrickEffectsController.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return TrickEffectsController
