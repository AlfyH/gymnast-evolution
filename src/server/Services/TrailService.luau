-- Lobby: sells running trails for wins at Summer's store. Players' best one shows behind them
-- and sets how fast they run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local TrailStyle = require(script.Parent.Parent.TrailStyle)
local Shared = ReplicatedStorage.Shared
local Trails = require(Shared.Config.Trails)

local NORMAL_SPEED = 16
local MIN_SPEED = 2
local MAX_SPEED = 256

local TrailService = {}
local factors: { [Player]: number } = {} -- set by the admin speed pads, and kept after respawning

local function getSpeed(player: Player): number
	local trail = Trails[DataService.getTier(player, "Trail")]
	return if trail then trail.Speed else NORMAL_SPEED
end

local function update(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		humanoid.WalkSpeed =
			math.clamp(getSpeed(player) * (factors[player] or 1), MIN_SPEED, MAX_SPEED)
		TrailStyle.apply(root, Trails[DataService.getTier(player, "Trail")])
	end
end

-- For testing: speeds the player up or slows them down, on top of their trail.
function TrailService.multiplySpeed(player: Player, factor: number)
	local speed = getSpeed(player)
	factors[player] =
		math.clamp((factors[player] or 1) * factor, MIN_SPEED / speed, MAX_SPEED / speed)
	update(player)
end

-- For testing: undoes multiplySpeed.
function TrailService.resetSpeed(player: Player)
	factors[player] = nil
	update(player)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		character:WaitForChild("HumanoidRootPart", 10)
		update(player)
	end)
	-- Fires when progress loads and when a trail is bought.
	player:GetAttributeChangedSignal("Trail"):Connect(function()
		update(player)
	end)
	update(player)
end

function TrailService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		factors[player] = nil
	end)

	Shared.Remotes.BuyTrail.OnServerEvent:Connect(function(player: Player, tier: unknown)
		local trail = if typeof(tier) == "number" then Trails[tier] else nil
		if trail then
			DataService.buyTier(player, "Trail", tier :: number, trail.Cost)
		end
	end)
end

return TrailService
