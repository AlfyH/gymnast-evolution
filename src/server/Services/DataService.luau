-- Holds each player's progress (strength, wins and upgrades) and saves it between sessions.
-- Other services change progress through the functions here.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Testing: these accounts have plenty of everything in the published game, and can use the
-- admin area there. The extra amount, and upgrades bought with it, are never saved.
-- Use the number from the profile link: roblox.com/users/<number>/profile
-- In Studio everyone is an admin, but starts with normal progress.
local TESTER_USER_IDS: { number } = { 10143054596 }
-- local TESTER_USER_IDS: { number } = {}
local UNLIMITED_AMOUNT = 1_000_000_000

-- Studio has its own saves, so testing never changes progress in the published game.
local STORE_NAME = if RunService:IsStudio() then "PlayerData_Studio" else "PlayerData"
local AUTOSAVE_SECONDS = 60
local MAX_ATTEMPTS = 3
local RETRY_SECONDS = 1

local STATS = { "Strength", "Wins" }

type Upgrade = "Leotard" | "Bar"

type Data = {
	Strength: number,
	Wins: number,
	Leotard: number, -- best one owned, as a position in Config.Leotards (0 for none)
	Bar: number, -- the same, for Config.Bars
}

type Profile = {
	key: string,
	userId: number,
	data: Data,
	bonus: number, -- testing amount added on top of the real stats
	tiers: { [Upgrade]: number }, -- upgrades in use; only differ from data when testing
	canSave: boolean, -- false if loading failed, so a good save is never overwritten
	changed: boolean,
	saving: boolean,
}

local DataService = {}
local profiles: { [Player]: Profile } = {}
local loading: { [Player]: boolean } = {}
local activeSaves = 0

-- Calls the data store, retrying if it fails.
local function request(action: string, callback: (DataStore) -> any): (boolean, any)
	local result
	for attempt = 1, MAX_ATTEMPTS do
		local success
		success, result = pcall(function()
			return callback(DataStoreService:GetDataStore(STORE_NAME))
		end)
		if success then
			return true, result
		end
		if attempt < MAX_ATTEMPTS then
			task.wait(RETRY_SECONDS)
		end
	end
	warn(`Could not {action}: {result}`)
	return false, nil
end

local function saveProfile(profile: Profile)
	activeSaves += 1
	-- One save at a time, so an older save can never land on top of a newer one.
	while profile.saving do
		task.wait()
	end

	if profile.canSave and profile.changed then
		profile.saving = true
		profile.changed = false
		local success = request(`save {profile.key}`, function(store)
			store:SetAsync(profile.key, profile.data, { profile.userId })
			return nil
		end)
		if not success then
			profile.changed = true
		end
		profile.saving = false
	end
	activeSaves -= 1
end

-- Admins can see and use the pads in the lobby's admin area.
function DataService.isAdmin(player: Player): boolean
	return RunService:IsStudio() or table.find(TESTER_USER_IDS, player.UserId) ~= nil
end

local function hasUnlimited(player: Player): boolean
	return not RunService:IsStudio() and table.find(TESTER_USER_IDS, player.UserId) ~= nil
end

local function setUpPlayer(player: Player)
	if loading[player] or profiles[player] then
		return
	end
	loading[player] = true

	local key = `Player_{player.UserId}`
	local loaded, saved = request(`load {key}`, function(store)
		return (store:GetAsync(key))
	end)
	loading[player] = nil
	if not player.Parent then
		return -- left while loading
	end

	saved = saved or {}
	local profile: Profile = {
		key = key,
		userId = player.UserId,
		data = {
			Strength = saved.Strength or 0,
			Wins = saved.Wins or 0,
			Leotard = saved.Leotard or 0,
			Bar = saved.Bar or 0,
		},
		bonus = if hasUnlimited(player) then UNLIMITED_AMOUNT else 0,
		tiers = { Leotard = saved.Leotard or 0, Bar = saved.Bar or 0 },
		canSave = loaded,
		changed = false,
		saving = false,
	}
	profiles[player] = profile

	if not loaded then
		player:SetAttribute("NotSaving", true) -- HudController shows a warning
	end

	for upgrade, tier in profile.tiers do
		player:SetAttribute(upgrade, tier)
	end

	-- Roblox shows values inside a folder named "leaderstats" on the player list.
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in STATS do
		local stat = Instance.new("IntValue")
		stat.Name = name
		stat.Value = (profile.data :: any)[name] + profile.bonus
		stat.Parent = leaderstats
	end
	leaderstats.Parent = player
end

local function showStat(player: Player, name: string, value: number)
	local leaderstats = player:FindFirstChild("leaderstats")
	local stat = leaderstats and leaderstats:FindFirstChild(name) :: IntValue?
	if stat then
		stat.Value = value
	end
end

function DataService.getStrength(player: Player): number
	local profile = profiles[player]
	return if profile then profile.data.Strength + profile.bonus else 0
end

function DataService.addStrength(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.data.Strength += amount
		profile.changed = true
		showStat(player, "Strength", profile.data.Strength + profile.bonus)
	end
end

function DataService.addWins(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.data.Wins += amount
		profile.changed = true
		showStat(player, "Wins", profile.data.Wins + profile.bonus)
	end
end

-- For testing: sets strength and wins to 0, and turns off unlimited until the player rejoins.
-- Keeps leotards and bar upgrades.
function DataService.clearStats(player: Player)
	local profile = profiles[player]
	if profile then
		profile.bonus = 0
		profile.data.Strength = 0
		profile.data.Wins = 0
		profile.changed = true
		showStat(player, "Strength", 0)
		showStat(player, "Wins", 0)
	end
end

-- The best one owned of an upgrade: its position in Config.Leotards or Config.Bars, or 0.
function DataService.getTier(player: Player, upgrade: Upgrade): number
	local profile = profiles[player]
	return if profile then profile.tiers[upgrade] else 0
end

-- Buys the next tier. Returns false if it isn't the next one or the player can't afford it.
function DataService.buyTier(player: Player, upgrade: Upgrade, tier: number, cost: number): boolean
	local profile = profiles[player]
	if
		not profile
		or tier ~= profile.tiers[upgrade] + 1
		or profile.data.Wins + profile.bonus < cost
	then
		return false
	end

	profile.tiers[upgrade] = tier
	if profile.bonus == 0 then
		local data: any = profile.data
		data.Wins -= cost
		data[upgrade] = tier
		profile.changed = true
		showStat(player, "Wins", profile.data.Wins)
	end
	player:SetAttribute(upgrade, tier)
	return true
end

function DataService.start()
	Players.PlayerAdded:Connect(setUpPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(setUpPlayer, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		profiles[player] = nil
		if profile then
			saveProfile(profile)
		end
	end)

	-- Save everyone, and wait for it to finish, before the server shuts down.
	game:BindToClose(function()
		for _, profile in profiles do
			task.spawn(saveProfile, profile)
		end
		while activeSaves > 0 do
			task.wait()
		end
	end)

	while true do
		task.wait(AUTOSAVE_SECONDS)
		for _, profile in profiles do
			task.spawn(saveProfile, profile)
		end
	end
end

return DataService
