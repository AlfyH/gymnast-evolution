-- Animates everyone on a pull-up bar, and lets the local player jump to get off.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrainingConfig = require(Shared:WaitForChild("Config"):WaitForChild("Training"))
local stopTraining = Shared:WaitForChild("Remotes"):WaitForChild("StopTraining") :: RemoteEvent

local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))
local PullUpAnimation = require(script.Parent.Parent:WaitForChild("PullUpAnimation"))

local MOUNT_SECONDS = 0.35 -- the hop from the floor up to the bar

local TrainingController = {}
local posing: { [Model]: boolean } = {} -- characters on a bar

local function isTraining(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute("PullUpStart") ~= nil
end

local function getRep(character: Model): (number?, number)
	local startTime = character:GetAttribute("PullUpStart") :: number?
	if not startTime then
		return nil, 0
	end
	local elapsed = math.max(Workspace:GetServerTimeNow() - startTime, 0)
	return elapsed / TrainingConfig.SecondsPerRep, elapsed
end

-- Moves the whole body: a hop up to the bar, then pull-ups.
local function moveBody(character: Model)
	local rep, elapsed = getRep(character)
	local from = character:GetAttribute("PullUpFrom")
	local hang = character:GetAttribute("PullUpCFrame")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not rep or not from or not hang or not root or not root:IsA("BasePart") then
		return
	end

	local frame = PullUpAnimation.sample(rep)
	local rise = frame.Height * TrainingConfig.PullHeight * root.Size.Y / 2
	local target = (hang + Vector3.yAxis * rise) * CFrame.Angles(math.rad(frame.Lean), 0, 0)

	local mount = math.clamp(elapsed / MOUNT_SECONDS, 0, 1)
	root.CFrame = from:Lerp(target, 1 - (1 - mount) ^ 2)
end

local function poseBody(character: Model)
	local rep, elapsed = getRep(character)
	if not rep then
		if posing[character] then
			posing[character] = nil
			BodyPose.clear(character)
		end
		return
	end
	posing[character] = true

	local frame = PullUpAnimation.sample(rep)
	BodyPose.apply(character, {
		Legs = frame.Legs,
		Split = frame.Split,
		Knees = frame.Knees,
		Ankles = frame.Ankles,
		Neck = frame.Neck,
	}, math.min(elapsed / MOUNT_SECONDS, 1))
end

local function forEachCharacter(callback: (Model) -> ())
	for _, player in Players:GetPlayers() do
		if player.Character then
			callback(player.Character)
		end
	end
end

function TrainingController.start()
	RunService.PreAnimation:Connect(function()
		forEachCharacter(moveBody)
		-- Hide prompts while already on the bar, or on other equipment.
		local character = Players.LocalPlayer.Character
		local isRiding = character ~= nil and character:GetAttribute("RideStart") ~= nil
		ProximityPromptService.Enabled = not isTraining(Players.LocalPlayer) and not isRiding
	end)

	RunService.PreSimulation:Connect(function()
		forEachCharacter(poseBody)
	end)
	Players.PlayerRemoving:Connect(function(leaving)
		if leaving.Character then
			posing[leaving.Character] = nil
			BodyPose.clear(leaving.Character)
		end
	end)

	UserInputService.JumpRequest:Connect(function()
		if isTraining(Players.LocalPlayer) then
			stopTraining:FireServer()
		end
	end)
end

return TrainingController
