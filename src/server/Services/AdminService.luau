-- Lobby and track: pads for testing, usable by admins (see DataService.isAdmin).
-- Pads are parts tagged "AdminPad" with an "Action" attribute matching a name in ACTIONS. With a
-- "HoldSeconds" attribute, the player has to stand on the pad for that long first.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local DataService = require(script.Parent.DataService)
local ShowService = require(script.Parent.ShowService)
local TrailService = require(script.Parent.TrailService)
local Skills = require(Shared.Skills)
local Tricks = require(Shared.Config.Tricks)

local PAD_TAG = "AdminPad"
local PAD_REACH = 8 -- how far above the pad still counts as being on it
local WINS_PER_STEP = 100
local STRENGTH_PER_STEP = 100
local SKILL_REPS_PER_STEP = 10

local AdminService = {}
local standing: { [Player]: { pad: BasePart, since: number, used: boolean } } = {}

-- Counts towards the skill of the track section in the pad's "Section" attribute.
local function addSkillReps(player: Player, pad: BasePart)
	for _, trick in Tricks do
		if
			trick.Section == pad:GetAttribute("Section") and not Skills.isLearnt(player, trick.Id)
		then
			DataService.addSkillRep(player, trick.Id, SKILL_REPS_PER_STEP)
			if Skills.isLearnt(player, trick.Id) then
				Shared.Remotes.SkillLearnt:FireAllClients(player, trick.Id, pad.Position)
			end
		end
	end
end

local ACTIONS: { [string]: (Player, BasePart) -> () } = {
	AddSkillReps = function(player, pad)
		addSkillReps(player, pad)
	end,
	ClearStats = function(player)
		DataService.clearStats(player)
	end,
	AddWins = function(player)
		DataService.addWins(player, WINS_PER_STEP)
	end,
	AddStrength = function(player)
		DataService.addStrength(player, STRENGTH_PER_STEP)
	end,
	Unlimited = function(player)
		DataService.giveUnlimited(player)
	end,
	LearnAllSkills = function(player)
		for _, trick in Tricks do
			DataService.addSkillRep(player, trick.Id, Skills.REPS_TO_LEARN)
		end
	end,
	ResetEverything = function(player)
		DataService.resetEverything(player)
		TrailService.resetSpeed(player)
		player:LoadCharacterAsync() -- puts their own outfit back on, and starts them at the spawn
	end,
	StartShow = function()
		ShowService.startEarly()
	end,
	DoubleSpeed = function(player)
		TrailService.multiplySpeed(player, 2)
	end,
	HalveSpeed = function(player)
		TrailService.multiplySpeed(player, 0.5)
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
		standing[player] = nil
		return
	end

	local pad = findPad(root.Position)
	if not pad then
		standing[player] = nil
		return
	end
	local visit = standing[player]
	if not visit or visit.pad ~= pad then
		visit = { pad = pad, since = os.clock(), used = false }
		standing[player] = visit
	end
	local holdSeconds = (pad:GetAttribute("HoldSeconds") :: number?) or 0
	if visit.used or os.clock() - visit.since < holdSeconds then
		return
	end
	visit.used = true
	local action = ACTIONS[pad:GetAttribute("Action") :: string]
	if action then
		task.spawn(action, player, pad) -- some take a moment, and mustn't hold up other players
	end
end

local function watchPlayer(player: Player)
	player:SetAttribute("Admin", DataService.isAdmin(player)) -- AdminController reads this
end

function AdminService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		standing[player] = nil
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
