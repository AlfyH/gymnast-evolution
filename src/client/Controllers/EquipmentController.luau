-- Makes the freestyle mat's equipment fun to use: bouncier jumps on anything with a "JumpHeight"
-- attribute, and a splash of balls when someone lands in the ball pit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrickFloor = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickFloor"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))

local SPLASH_COLORS = {
	Color3.fromRGB(255, 95, 150),
	Color3.fromRGB(90, 190, 255),
	Color3.fromRGB(255, 210, 70),
	Color3.fromRGB(110, 225, 140),
}
local SPLASH_COUNT = 10 -- of each color

local EquipmentController = {}

local function splash(position: Vector3)
	for _, color in SPLASH_COLORS do
		LandingEffects.bubbles(position, color, SPLASH_COUNT)
		LandingEffects.confetti(position, color, SPLASH_COUNT)
	end
end

local function watchCharacter(character: Model)
	local landing: CFrame? = nil
	character:GetAttributeChangedSignal("TrickStart"):Connect(function()
		local floor = landing and TrickFloor.find(landing.Position)
		if landing and floor and floor:GetAttribute("Equipment") == "BallPit" then
			splash(landing.Position)
		end
		landing = if character:GetAttribute("TrickStart") ~= nil
			then character:GetAttribute("TrickTo") :: CFrame?
			else nil
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

local function setJumpHeight(humanoid: Humanoid, height: number)
	if humanoid.UseJumpPower then
		humanoid.JumpPower = math.sqrt(2 * Workspace.Gravity * height)
	else
		humanoid.JumpHeight = height
	end
end

local function getJumpHeight(humanoid: Humanoid): number
	return if humanoid.UseJumpPower
		then humanoid.JumpPower ^ 2 / (2 * Workspace.Gravity)
		else humanoid.JumpHeight
end

function EquipmentController.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	local boosted: Humanoid? = nil
	local normalHeight = 0
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		local floor = root and TrickFloor.find(root.Position)
		local height = floor and floor:GetAttribute("JumpHeight") :: number?
		if humanoid and height then
			if boosted ~= humanoid then
				boosted = humanoid
				normalHeight = getJumpHeight(humanoid)
			end
			setJumpHeight(humanoid, height)
		elseif boosted then
			setJumpHeight(boosted, normalHeight)
			boosted = nil
		end
	end)
end

return EquipmentController
