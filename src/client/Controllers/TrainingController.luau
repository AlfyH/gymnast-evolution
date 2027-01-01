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

local TrainingController = {}

local function isTraining(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute("PullUpStart") ~= nil
end

local function animate(character: Model)
	local startTime = character:GetAttribute("PullUpStart")
	local hangCFrame = character:GetAttribute("PullUpCFrame")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not startTime or not hangCFrame or not root or not root:IsA("BasePart") then
		return
	end

	-- Goes smoothly 0 -> 1 -> 0 once per rep.
	local reps = (Workspace:GetServerTimeNow() - startTime) / TrainingConfig.SecondsPerRep
	local height = (1 - math.cos(reps * 2 * math.pi)) / 2
	local scale = root.Size.Y / 2
	root.CFrame = hangCFrame + Vector3.yAxis * height * TrainingConfig.PullHeight * scale
end

function TrainingController.start()
	RunService.PreAnimation:Connect(function()
		for _, player in Players:GetPlayers() do
			if player.Character then
				animate(player.Character)
			end
		end
		-- Hide the "Train" prompt while already training.
		ProximityPromptService.Enabled = not isTraining(Players.LocalPlayer)
	end)

	UserInputService.JumpRequest:Connect(function()
		if isTraining(Players.LocalPlayer) then
			stopTraining:FireServer()
		end
	end)
end

return TrainingController
