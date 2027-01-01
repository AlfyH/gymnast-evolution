-- Holds strength and coins, and later owned leotards. Skill progress is in Shared.Skills.
-- Progress lasts for the session only. TODO: load and save it with DataStoreService.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataService = {}

local STATS = { "Strength", "Coins" }

-- Testing: start with plenty of everything.
-- In Studio this applies to everyone. Set to false to play with normal progression.
local UNLIMITED_IN_STUDIO = true
-- In the published game it applies only to these accounts. Use the number from the profile
-- link: roblox.com/users/<number>/profile
local TESTER_USER_IDS: { number } = { 10143054596 }
local UNLIMITED_AMOUNT = 1_000_000_000

local function hasUnlimited(player: Player): boolean
	if RunService:IsStudio() then
		return UNLIMITED_IN_STUDIO
	end
	return table.find(TESTER_USER_IDS, player.UserId) ~= nil
end

local function setUpPlayer(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end

	-- Roblox shows values inside a folder named "leaderstats" on the player list.
	local startingAmount = if hasUnlimited(player) then UNLIMITED_AMOUNT else 0
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in STATS do
		local stat = Instance.new("IntValue")
		stat.Name = name
		stat.Value = startingAmount
		stat.Parent = leaderstats
	end
	leaderstats.Parent = player
end

local function getStat(player: Player, name: string): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	return leaderstats and leaderstats:FindFirstChild(name) :: IntValue?
end

local function addToStat(player: Player, name: string, amount: number)
	local stat = getStat(player, name)
	if stat then
		stat.Value += amount
	end
end

function DataService.getStrength(player: Player): number
	local stat = getStat(player, "Strength")
	return if stat then stat.Value else 0
end

function DataService.addStrength(player: Player, amount: number)
	addToStat(player, "Strength", amount)
end

function DataService.addCoins(player: Player, amount: number)
	addToStat(player, "Coins", amount)
end

function DataService.start()
	Players.PlayerAdded:Connect(setUpPlayer)
	for _, player in Players:GetPlayers() do
		setUpPlayer(player)
	end
end

return DataService
