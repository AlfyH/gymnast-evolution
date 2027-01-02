-- Holds each player's progress (strength, wins, upgrades, skills and routine) and saves it between sessions.
-- Other services change progress through the functions here.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Skills = require(Shared.Skills)
local Tricks = require(Shared.Config.Tricks)

-- Testing: lets every player see and use the admin pads, including in the published game.
-- Keep this false in the released game, so that only the accounts below can use them there.
local ADMIN_PADS_FOR_EVERYONE = false

-- Testing: these accounts have plenty of everything in the published game.
-- The extra amount, and upgrades bought with it, are never saved.
-- Use the number from the profile link: roblox.com/users/<number>/profile
-- In Studio everyone is an admin, but starts with normal progress.
-- local TESTER_USER_IDS: { number } = { 10143054596 }
local TESTER_USER_IDS: { number } = {}
local UNLIMITED_AMOUNT = 1_000_000_000

-- Studio has its own saves, so testing never changes progress in the published game.
local STORE_NAME = if RunService:IsStudio() then "PlayerData_Studio" else "PlayerData"
local AUTOSAVE_SECONDS = 60
local MAX_ATTEMPTS = 3
local RETRY_SECONDS = 1
local MAX_RECEIPTS = 50 -- Robux purchases to remember, so that none is given twice

local STATS = { "Strength", "Wins" }

type Upgrade = "Leotard" | "Bar" | "Aura" | "Flourish" | "ComboFlourish" | "Trail" | "Pet"

-- Upgrades where players can pick any one they own, saved as "<upgrade>InUse".
type Switchable = "Aura" | "Flourish" | "ComboFlourish" | "Trail" | "Pet"
local SWITCHABLE: { Switchable } = { "Aura", "Flourish", "ComboFlourish", "Trail", "Pet" }

type Data = {
	Strength: number,
	Wins: number,
	Leotard: number, -- best one owned, as a position in Config.Leotards (0 for none)
	Bar: number, -- the same, for Config.Bars
	Aura: number, -- the same, for Config.Auras
	Flourish: number, -- the same, for Config.Flourishes
	ComboFlourish: number, -- the same, for Config.ComboFlourishes
	Trail: number, -- the same, for Config.Trails
	Pet: number, -- the same, for Config.Pets
	AuraInUse: number, -- which owned aura to show (0 for none)
	TrailInUse: number, -- which owned trail to show (0 for none)
	FlourishInUse: number, -- which owned flourish to do on landing (0 for none)
	ComboFlourishInUse: number, -- the same, for combos
	PetInUse: number, -- which owned pet follows the player (0 for none)
	Routine: string, -- trick Ids in order, separated by commas
	Skills: { [string]: number }, -- trick Id -> times done, up to Skills.REPS_TO_LEARN
	Receipts: { string }, -- the latest Robux purchases that have been given
	PassesOff: { [string]: boolean }, -- Robux passes the player has switched off, by key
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

-- Returns whether everything up to now is saved.
local function saveProfile(profile: Profile): boolean
	activeSaves += 1
	local isSaved = profile.canSave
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
			isSaved = false
		end
		profile.saving = false
	end
	activeSaves -= 1
	return isSaved
end

-- Admins can see and use the admin pads in the lobby and on the track.
function DataService.isAdmin(player: Player): boolean
	return ADMIN_PADS_FOR_EVERYONE
		or RunService:IsStudio()
		or table.find(TESTER_USER_IDS, player.UserId) ~= nil
end

-- Whether progress may not be real: in Studio, or while everyone can use the admin pads.
function DataService.isTesting(): boolean
	return ADMIN_PADS_FOR_EVERYONE or RunService:IsStudio()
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
			Aura = saved.Aura or 0,
			Flourish = saved.Flourish or 0,
			ComboFlourish = saved.ComboFlourish or 0,
			Trail = saved.Trail or 0,
			Pet = saved.Pet or 0,
			-- Saves from before these could be picked have no choice yet, so show the best one.
			AuraInUse = math.min(saved.AuraInUse or saved.Aura or 0, saved.Aura or 0),
			TrailInUse = math.min(saved.TrailInUse or saved.Trail or 0, saved.Trail or 0),
			FlourishInUse = math.min(saved.FlourishInUse or 0, saved.Flourish or 0),
			ComboFlourishInUse = math.min(saved.ComboFlourishInUse or 0, saved.ComboFlourish or 0),
			PetInUse = math.min(saved.PetInUse or 0, saved.Pet or 0),
			Routine = saved.Routine or "",
			Skills = saved.Skills or {},
			Receipts = saved.Receipts or {},
			PassesOff = saved.PassesOff or {},
		},
		bonus = if hasUnlimited(player) then UNLIMITED_AMOUNT else 0,
		tiers = {
			Leotard = saved.Leotard or 0,
			Bar = saved.Bar or 0,
			Aura = saved.Aura or 0,
			Flourish = saved.Flourish or 0,
			ComboFlourish = saved.ComboFlourish or 0,
			Trail = saved.Trail or 0,
			Pet = saved.Pet or 0,
		},
		canSave = loaded,
		changed = false,
		saving = false,
	}
	profiles[player] = profile

	if not loaded then
		player:SetAttribute("NotSaving", true) -- HudController shows a warning
	end

	for _, trick in Tricks do
		Skills.setReps(player, trick.Id, profile.data.Skills[trick.Id] or 0)
	end
	player:SetAttribute("Routine", profile.data.Routine)
	for upgrade, tier in profile.tiers do
		player:SetAttribute(upgrade, tier)
	end
	for _, upgrade in SWITCHABLE do
		local name = upgrade .. "InUse"
		player:SetAttribute(name, (profile.data :: any)[name])
	end

	for pass in profile.data.PassesOff do
		player:SetAttribute("PassOff_" .. pass, true)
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

-- Strength to show on the Wall of Fame, or nil until it has loaded. The testing amount only counts while
-- testing, so testers' accounts can't take over the real wall.
function DataService.getFameStrength(player: Player): number?
	local profile = profiles[player]
	if not profile or not (profile.canSave or DataService.isTesting()) then
		return nil
	end
	local bonus = if DataService.isTesting() then profile.bonus else 0
	return math.floor(profile.data.Strength + bonus)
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

-- Counts once towards learning a skill, or several times if given an amount.
function DataService.addSkillRep(player: Player, trickId: string, amount: number?)
	local profile = profiles[player]
	local reps = profile and profile.data.Skills[trickId] or 0
	if profile and reps < Skills.REPS_TO_LEARN then
		reps = math.min(reps + (amount or 1), Skills.REPS_TO_LEARN)
		profile.data.Skills[trickId] = reps
		profile.changed = true
		Skills.setReps(player, trickId, reps)
	end
end

function DataService.setRoutine(player: Player, routine: string)
	local profile = profiles[player]
	if profile and profile.data.Routine ~= routine then
		profile.data.Routine = routine
		profile.changed = true
		player:SetAttribute("Routine", routine)
	end
end

-- Switches to an aura, flourish, trail or pet the player owns, or to none with 0.
function DataService.useTier(player: Player, upgrade: Switchable, tier: number)
	local profile = profiles[player]
	if profile and tier >= 0 and tier <= profile.tiers[upgrade] then
		local name = upgrade .. "InUse"
		local data: any = profile.data
		data[name] = tier
		profile.changed = true
		player:SetAttribute(name, tier)
	end
end

-- Switches one of the player's Robux passes off or back on (see Shared.Passes).
function DataService.setPassOff(player: Player, key: string, isOff: boolean)
	local profile = profiles[player]
	if profile then
		profile.data.PassesOff[key] = if isOff then true else nil
		profile.changed = true
		player:SetAttribute("PassOff_" .. key, isOff)
	end
end

-- Gives a Robux purchase, unless it has been given already, and saves straight away. Returns whether
-- it is safely saved; if not, call this again later with the same purchase. Yields.
function DataService.applyReceipt(player: Player, purchaseId: string, give: () -> ()): boolean
	while player.Parent and not profiles[player] do
		task.wait(RETRY_SECONDS) -- still loading
	end
	local profile = profiles[player]
	if not profile or not profile.canSave then
		return false
	end
	local receipts = profile.data.Receipts
	if not table.find(receipts, purchaseId) then
		give()
		table.insert(receipts, purchaseId)
		if #receipts > MAX_RECEIPTS then
			table.remove(receipts, 1)
		end
		profile.changed = true
	end
	return saveProfile(profile)
end

-- For testing: gives plenty of strength and wins until the player leaves or clears their stats.
-- Buying is free meanwhile, and neither the extra amount nor the purchases are saved.
function DataService.giveUnlimited(player: Player)
	local profile = profiles[player]
	if profile then
		profile.bonus = UNLIMITED_AMOUNT
		showStat(player, "Strength", profile.data.Strength + profile.bonus)
		showStat(player, "Wins", profile.data.Wins + profile.bonus)
	end
end

-- For testing: sets strength and wins to 0, and turns off unlimited until the player rejoins.
-- Keeps skills, and upgrades that were paid for, but takes back any bought while unlimited.
function DataService.clearStats(player: Player)
	local profile = profiles[player]
	if profile then
		profile.bonus = 0
		profile.data.Strength = 0
		profile.data.Wins = 0
		profile.changed = true
		showStat(player, "Strength", 0)
		showStat(player, "Wins", 0)
		for upgrade in profile.tiers do
			local owned = (profile.data :: any)[upgrade]
			profile.tiers[upgrade] = owned
			player:SetAttribute(upgrade, owned)
		end
		for _, upgrade in SWITCHABLE do
			local inUse = (profile.data :: any)[upgrade .. "InUse"]
			DataService.useTier(player, upgrade, math.min(inUse, profile.tiers[upgrade]))
		end
	end
end

-- For testing: takes the player back to being brand new. Once saved, this can't be undone.
function DataService.resetEverything(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local data: any = profile.data
	for upgrade in profile.tiers do
		data[upgrade] = 0
	end
	data.Skills = {}
	for _, trick in Tricks do
		Skills.setReps(player, trick.Id, 0)
	end
	DataService.setRoutine(player, "")
	DataService.clearStats(player) -- also takes the upgrades off the player
end

-- The best one owned of an upgrade: its position in its Config list, or 0.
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
