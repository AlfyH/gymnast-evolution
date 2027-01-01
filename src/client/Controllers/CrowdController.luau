-- The crowd: fans near a player jump and cheer when that player learns a new skill. They also jump,
-- without the noise, for landings in the training sections (see SectionController).
-- Fans are models tagged "CheerFan".
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local skillLearnt = ReplicatedStorage:WaitForChild("Shared")
	:WaitForChild("Remotes")
	:WaitForChild("SkillLearnt") :: RemoteEvent

local FAN_TAG = "CheerFan"
local CHEER_DISTANCE = 42 -- studs from the landing
local CHEER_SECONDS = 3
local JUMPS_PER_SECOND = 2.2
local JUMP_HEIGHT = 1.8

-- "Crowd Cheer And Applause 1" by ProSoundEffects, from Roblox's free sound library.
local CHEER_SOUND = "rbxassetid://9112766176"
local CHEER_VOLUME = 0.6

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 90, 140),
	Color3.fromRGB(255, 225, 90),
	Color3.fromRGB(110, 190, 255),
	Color3.fromRGB(120, 225, 175),
}

type Cheer = { home: CFrame, startTime: number, offset: number }

local CrowdController = {}
local cheering: { [Model]: Cheer } = {}

-- Sets off the fans within a distance of a landing.
function CrowdController.jump(position: Vector3, distance: number)
	for _, fan in CollectionService:GetTagged(FAN_TAG) do
		if fan:IsA("Model") then
			local current = cheering[fan]
			local home = if current then current.home else fan:GetPivot()
			if (home.Position - position).Magnitude <= distance then
				-- Each fan jumps in its own time, rather than all together.
				local offset = if current then current.offset else math.random()
				cheering[fan] = { home = home, startTime = os.clock(), offset = offset }
			end
		end
	end
end

local function updateFans()
	for fan, cheer in cheering do
		local elapsed = os.clock() - cheer.startTime
		if elapsed >= CHEER_SECONDS or not fan.Parent then
			cheering[fan] = nil
			fan:PivotTo(cheer.home)
			continue
		end
		local calm = math.min((CHEER_SECONDS - elapsed) / 0.6, 1) -- settle down at the end
		local beat = (os.clock() * JUMPS_PER_SECOND + cheer.offset) * math.pi
		local height = math.abs(math.sin(beat)) * JUMP_HEIGHT * calm
		local tilt = math.sin(beat) * math.rad(12) * calm
		fan:PivotTo((cheer.home + Vector3.yAxis * height) * CFrame.Angles(0, 0, tilt))
	end
end

-- Cheering and confetti that come from where the player landed.
local function celebrate(position: Vector3)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position + Vector3.yAxis * 3
	anchor.Parent = Workspace.Terrain
	Debris:AddItem(anchor, CHEER_SECONDS + 1)

	local sound = Instance.new("Sound")
	sound.SoundId = CHEER_SOUND
	sound.Volume = CHEER_VOLUME
	sound.RollOffMinDistance = 30
	sound.RollOffMaxDistance = 150
	sound.Parent = anchor
	sound:Play()
	local fade = TweenInfo.new(
		1,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.Out,
		0,
		false,
		CHEER_SECONDS - 1
	)
	TweenService:Create(sound, fade, { Volume = 0 }):Play()

	for _, color in CONFETTI_COLORS do
		local confetti = Instance.new("ParticleEmitter")
		confetti.Enabled = false
		confetti.Color = ColorSequence.new(color)
		confetti.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		confetti.Size = NumberSequence.new(0.6, 0.2)
		confetti.Lifetime = NumberRange.new(1, 2)
		confetti.Speed = NumberRange.new(14, 24)
		confetti.SpreadAngle = Vector2.new(50, 50)
		confetti.Acceleration = Vector3.new(0, -22, 0)
		confetti.Rotation = NumberRange.new(0, 360)
		confetti.Parent = anchor
		confetti:Emit(12)
	end
end

function CrowdController.start()
	skillLearnt.OnClientEvent:Connect(function(_, _, position: Vector3)
		CrowdController.jump(position, CHEER_DISTANCE)
		celebrate(position)
	end)
	RunService.Heartbeat:Connect(updateFans)
end

return CrowdController
