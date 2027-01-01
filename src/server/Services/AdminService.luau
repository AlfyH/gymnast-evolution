-- Lobby: pads for testing, usable only by admins (see DataService.isAdmin).
-- Pads are parts tagged "AdminPad" with an "Action" attribute matching a name in ACTIONS.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataService = require(script.Parent.DataService)

local PAD_TAG = "AdminPad"
local PAD_REACH = 8 -- how far above the pad still counts as being on it
local WINS_PER_STEP = 100
local STRENGTH_PER_STEP = 100
local MIN_SPEED = 2
local MAX_SPEED = 256

local AdminService = {}
local speeds: { [Player]: number } = {} -- set by the pads, and kept after respawning
local standingOn: { [Player]: BasePart } = {}

local function multiplySpeed(player: Player, humanoid: Humanoid, factor: number)
	local speed = math.clamp(humanoid.WalkSpeed * factor, MIN_SPEED, MAX_SPEED)
	speeds[player] = speed
	humanoid.WalkSpeed = speed
end

local ACTIONS: { [string]: (Player, Humanoid) -> () } = {
	ClearStats = function(player)
		DataService.clearStats(player)
	end,
	AddWins = function(player)
		DataService.addWins(player, WINS_PER_STEP)
	end,
	AddStrength = function(player)
		DataService.addStrength(player, STRENGTH_PER_STEP)
	end,
	DoubleSpeed = function(player, humanoid)
		multiplySpeed(player, humanoid, 2)
	end,
	HalveSpeed = function(player, humanoid)
		multiplySpeed(player, humanoid, 0.5)
	end,
}

local function findPad(position: Vector3): BasePart?
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		if pad:IsA("BasePart") then
			local offset = pad.CFrame:PointToObjectSpace(position)
			if
				math.abs(offset.X) <= pad.Size.X / 2
				and math.abs(offset.Z) <= pad.Size.Z / 2
				and offset.Y >= 0
				and offset.Y <= PAD_REACH
			then
				return pad
			end
		end
	end
	return nil
end

-- Each pad works once per visit: step off and back on to use it again.
local function checkPlayer(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root or humanoid.Health <= 0 then
		standingOn[player] = nil
		return
	end

	local pad = findPad(root.Position)
	if pad and standingOn[player] ~= pad then
		local action = ACTIONS[pad:GetAttribute("Action") :: string]
		if action then
			action(player, humanoid)
		end
	end
	standingOn[player] = pad
end

local function watchPlayer(player: Player)
	player:SetAttribute("Admin", DataService.isAdmin(player)) -- AdminController reads this
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		if speeds[player] then
			humanoid.WalkSpeed = speeds[player]
		end
	end)
end

function AdminService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		speeds[player] = nil
		standingOn[player] = nil
	end)

	-- Every frame, so that fast players can't skip over a pad.
	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			if DataService.isAdmin(player) then
				checkPlayer(player)
			end
		end
	end)
end

return AdminService
