-- Makes the freestyle mat's equipment fun to use: bouncier jumps on anything with a "JumpHeight"
-- attribute, higher each time in a row on the trampoline, and a splash of balls when someone lands
-- in the ball pit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrickFloor = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickFloor"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))

local EquipmentController = {}

local function watchCharacter(character: Model)
	local landing: CFrame? = nil
	character:GetAttributeChangedSignal("TrickStart"):Connect(function()
		local floor = landing and TrickFloor.find(landing.Position)
		if landing and floor and floor:GetAttribute("Equipment") == "BallPit" then
			LandingEffects.ballSplash(landing.Position)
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

-- Counts the local player's jumps in a row on the same floor. The function returned gives how many
-- they have landed on a floor.
local function countJumps(player: Player): (BasePart) -> number
	local lastFloor: BasePart? = nil
	local jumps = 0
	local groundedAt = 0
	local isInAir = false

	local function watch(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		lastFloor, jumps, isInAir = nil, 0, false
		humanoid.StateChanged:Connect(function(_, state)
			if state == Enum.HumanoidStateType.Jumping then
				isInAir = true
			elseif
				isInAir
				and (
					state == Enum.HumanoidStateType.Landed
					or state == Enum.HumanoidStateType.Running
				)
			then
				isInAir = false
				groundedAt = os.clock()
				local root = humanoid.RootPart
				local floor = root and TrickFloor.find(root.Position)
				jumps = if floor and (floor == lastFloor or not lastFloor) then jumps + 1 else 0
				lastFloor = floor
			end
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end

	return function(floor)
		local isStopped = not isInAir and os.clock() - groundedAt > TrickFloor.BOUNCE_SECONDS
		if isStopped or (lastFloor and lastFloor ~= floor) then
			lastFloor, jumps = nil, 0
		end
		return jumps
	end
end

function EquipmentController.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	local getJumps = countJumps(Players.LocalPlayer)
	local boosted: Humanoid? = nil
	local normalHeight = 0
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		local floor = root and TrickFloor.find(root.Position)
		local height = floor and floor:GetAttribute("JumpHeight") :: number?
		if humanoid and floor and height then
			if boosted ~= humanoid then
				boosted = humanoid
				normalHeight = getJumpHeight(humanoid)
			end
			local bounceHeight = TrickFloor.getBounceHeight(floor, getJumps(floor))
			setJumpHeight(humanoid, height + bounceHeight)
		elseif boosted then
			setJumpHeight(boosted, normalHeight)
			boosted = nil
		end
	end)
end

return EquipmentController
