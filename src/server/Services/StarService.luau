-- Lobby: stars to find around the freestyle mat and the obby park. Finding them all pays wins, and they come back
-- after a while. Every player has their own set, in their "StarsFound" attribute: a 1 or 0 for each.
-- Stars are parts tagged "Star" with an "Index" attribute, counting up from 1.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local getBestPayout = require(script.Parent.Parent.getBestPayout)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Remotes = ReplicatedStorage.Shared.Remotes

local TAG = "Star"
local PRIZE_PAYOUTS = 5 -- times the player's best section (see getBestPayout)
local MIN_PRIZE = 10
local RETURN_SECONDS = 180
-- Sideways only and generous, as the server doesn't see how high the body goes during a trick.
local REACH = 15

local StarService = {}

local function reset(player: Player)
	player:SetAttribute("StarsReadyAt", nil)
	player:SetAttribute("StarsFound", string.rep("0", #CollectionService:GetTagged(TAG)))
end

local function findStar(index: unknown): BasePart?
	for _, star in CollectionService:GetTagged(TAG) do
		if star:IsA("BasePart") and star:GetAttribute("Index") == index then
			return star
		end
	end
	return nil
end

local function onCollectStar(player: Player, index: unknown)
	local star = findStar(index)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local found = player:GetAttribute("StarsFound") :: string?
	if not star or not root or not root:IsA("BasePart") or not found then
		return
	end
	local offset = (root.Position - star.Position) * Vector3.new(1, 0, 1)
	local place = index :: number
	if offset.Magnitude > REACH or found:sub(place, place) ~= "0" then
		return
	end

	found = found:sub(1, place - 1) .. "1" .. found:sub(place + 1)
	if not found:find("0") then
		local least = MIN_PRIZE * Passes.getBoost(player, "DoubleWins")
		local prize = math.max(getBestPayout(player) * PRIZE_PAYOUTS, least)
		DataService.addWins(player, prize)
		Remotes.Celebrate:FireClient(player, star.Position, prize)
		player:SetAttribute("StarsReadyAt", Workspace:GetServerTimeNow() + RETURN_SECONDS)
		task.delay(RETURN_SECONDS, function()
			if player.Parent then
				reset(player)
			end
		end)
	end
	player:SetAttribute("StarsFound", found)
end

function StarService.start()
	Players.PlayerAdded:Connect(reset)
	for _, player in Players:GetPlayers() do
		reset(player)
	end
	Remotes.CollectStar.OnServerEvent:Connect(onCollectStar)
end

return StarService
