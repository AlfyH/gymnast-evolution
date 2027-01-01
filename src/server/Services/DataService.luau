-- Holds player progress (strength, and later owned leotards).
-- Progress lasts for the session only. TODO: load and save it with DataStoreService.
local Players = game:GetService("Players")

local DataService = {}

local function setUpPlayer(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end

	-- Roblox shows values inside a folder named "leaderstats" on the player list.
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local strength = Instance.new("IntValue")
	strength.Name = "Strength"
	strength.Parent = leaderstats

	leaderstats.Parent = player
end

function DataService.addStrength(player: Player, amount: number)
	local leaderstats = player:FindFirstChild("leaderstats")
	local strength = leaderstats and leaderstats:FindFirstChild("Strength")
	if strength and strength:IsA("IntValue") then
		strength.Value += amount
	end
end

function DataService.start()
	Players.PlayerAdded:Connect(setUpPlayer)
	for _, player in Players:GetPlayers() do
		setUpPlayer(player)
	end
end

return DataService
