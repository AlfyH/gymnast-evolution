-- Animates everyone on the uneven bars, swinging rings and zip line, and swings the ropes. The local
-- player jumps to let go, with a bar that runs down to when they fall off. See RideService and RideMotion.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RideMotion = require(Shared:WaitForChild("RideMotion"))
local moveRide = Shared:WaitForChild("Remotes"):WaitForChild("MoveRide") :: RemoteEvent
local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))

local ROPE_TAG = "RideSwing"
local JUMP_SECONDS = 0.3 -- between jumps, as holding the button asks over and over
local IDLE_SWAY = math.rad(2)
local CAMERA_HEIGHT = Vector3.new(0, 1.5, 0) -- how far above the body Roblox's camera looks

local RideController = {}
local riding: { [Model]: RideMotion.Motion } = {}
local landings: { [Model]: CFrame } = {} -- where each rider's flight ends

local function getPose(motion: RideMotion.Motion): BodyPose.Pose
	if motion.flight then
		local tuck = math.sin(motion.flight * math.pi)
		return {
			Arms = 180 - 90 * tuck,
			Legs = 100 * tuck,
			Knees = 110 * tuck,
			Waist = 25 * tuck,
			Neck = 15 * tuck,
		}
	end
	-- Legs lead the swing forwards, and trail behind on the way back.
	local swing = math.deg(motion.angle)
	return {
		Arms = 178,
		Elbows = 4,
		Legs = 12 + swing * 0.7,
		Knees = 14 + math.max(-swing, 0) * 0.5,
		Ankles = -25,
		Neck = -8,
	}
end

local function moveBody(character: Model, isLocal: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root then
		return
	end
	local motion = RideMotion.sample(character, Workspace:GetServerTimeNow(), root.Size.Y / 2)
	if motion then
		riding[character] = motion
		landings[character] = if motion.flight
			then character:GetAttribute("RideTo") :: CFrame
			else CFrame.new(motion.cframe.Position) * root.CFrame.Rotation
		root.CFrame = motion.cframe
		if isLocal then
			-- Keeps the camera's point directly overhead while the body turns.
			humanoid.CameraOffset = root.CFrame:VectorToObjectSpace(CAMERA_HEIGHT) - CAMERA_HEIGHT
		end
	elseif riding[character] then
		riding[character] = nil
		BodyPose.clear(character)
		if isLocal then
			root.CFrame = landings[character]
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			humanoid.CameraOffset = Vector3.zero
		end
		landings[character] = nil
	end
end

local function forEachCharacter(callback: (Model, boolean) -> ())
	for _, player in Players:GetPlayers() do
		if player.Character then
			callback(player.Character, player == Players.LocalPlayer)
		end
	end
end

local function swingRopes(homes: { [BasePart]: CFrame })
	local angles: { [string]: number } = {}
	for character, motion in riding do
		local name = character:GetAttribute("RideName") :: string?
		if name and motion.isHanging then
			angles[name] = motion.angle
		end
	end
	local pivots: { [string]: CFrame } = {}
	for _, ride in CollectionService:GetTagged("Ride") do
		if ride:IsA("BasePart") then
			pivots[ride:GetAttribute("RideName") :: string] = ride.CFrame
		end
	end
	for _, rope in CollectionService:GetTagged(ROPE_TAG) do
		local name = rope:GetAttribute("RideName") :: string
		local pivot = pivots[name]
		if rope:IsA("BasePart") and pivot then
			local home = homes[rope] or rope.CFrame
			homes[rope] = home
			local angle = angles[name] or IDLE_SWAY * math.sin(os.clock() * 1.5 + pivot.Z)
			rope.CFrame = pivot * CFrame.Angles(angle, 0, 0) * pivot:ToObjectSpace(home)
		end
	end
end

-- "Jump!" over a bar of the time left, at the bottom of the screen.
local function createTimer(): (Frame, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "RideGui"
	gui.ResetOnSpawn = false

	local timer = Instance.new("Frame")
	timer.Name = "Timer"
	timer.AnchorPoint = Vector2.new(0.5, 1)
	timer.Position = UDim2.new(0.5, 0, 1, -22)
	timer.Size = UDim2.fromOffset(220, 58)
	timer.BackgroundTransparency = 1
	timer.Visible = false

	local words = Instance.new("TextLabel")
	words.Size = UDim2.new(1, 0, 0, 34)
	words.BackgroundTransparency = 1
	words.Font = Theme.FONT
	words.TextSize = 30
	words.TextColor3 = Theme.TEXT
	words.Text = "⬆️ Jump!"
	words.Parent = timer
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromRGB(110, 35, 80) -- dark, to read well over anything
	outline.Thickness = 2.5
	outline.Parent = words

	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 0, 1, -16)
	track.Size = UDim2.new(1, 0, 0, 14)
	track.BackgroundColor3 = Theme.PANEL
	Theme.addCorner(track)
	track.Parent = timer
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Theme.YELLOW
	bar.BorderSizePixel = 0
	Theme.addCorner(bar)
	bar.Parent = track

	timer.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return timer, bar
end

local function updateTimer(timer: Frame, bar: Frame)
	local character = Players.LocalPlayer.Character
	local start = character and character:GetAttribute("RideStart") :: number?
	local seconds = character and character:GetAttribute("RideSeconds") :: number?
	if
		not character
		or not start
		or not seconds
		or character:GetAttribute("RideKind") ~= "Hang"
	then
		timer.Visible = false
		return
	end
	local left = math.clamp(1 - (Workspace:GetServerTimeNow() - start) / seconds, 0, 1)
	timer.Visible = true
	bar.Size = UDim2.fromScale(left, 1)
	bar.BackgroundColor3 = if left < 0.4 then Theme.PINK else Theme.YELLOW
end

function RideController.start()
	local timer, bar = createTimer()
	local homes: { [BasePart]: CFrame } = {}
	RunService.PreAnimation:Connect(function()
		forEachCharacter(moveBody)
		swingRopes(homes)
		updateTimer(timer, bar)
	end)
	-- After Roblox's own animations have run for this frame, so that these win.
	RunService.PreSimulation:Connect(function()
		for character, motion in riding do
			BodyPose.apply(character, getPose(motion), 1)
		end
	end)
	Players.PlayerRemoving:Connect(function(leaving)
		local character = leaving.Character
		if character then
			riding[character] = nil
			landings[character] = nil
			BodyPose.clear(character)
		end
	end)

	local jumpedAt = 0
	UserInputService.JumpRequest:Connect(function()
		local character = Players.LocalPlayer.Character
		if character and riding[character] and os.clock() - jumpedAt > JUMP_SECONDS then
			jumpedAt = os.clock()
			moveRide:FireServer()
		end
	end)
end

return RideController
