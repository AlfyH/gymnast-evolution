-- Lobby: the coach shows some skills, and the player does them in the same order anywhere outside
-- the track. Each round adds one more, and pays more wins. CoachController shows the pictures.
-- The coach is a part tagged "Coach". Only skills the player has learnt are used.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local getBestPayout = require(script.Parent.Parent.getBestPayout)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Landings = require(script.Parent.Parent.Landings)
local Shared = ReplicatedStorage.Shared
local Skills = require(Shared.Skills)
local Tricks = require(Shared.Config.Tricks)

local TAG = "Coach"
local FIRST_LENGTH = 2
local ROUNDS = 7
local PRIZE_PAYOUTS = 0.2 -- times the player's best section (see getBestPayout) and the round
local SHOW_SECONDS = 2 -- the pictures stay up for this long...
local SHOW_SECONDS_EACH = 1 -- ...and this much more for each one
local TIME_LIMIT = 25
local TIME_LIMIT_EACH = 6
local MISTAKES = 2 -- in one round; the last one ends the game

type Game = {
	list: { Tricks.Trick },
	round: number,
	done: number,
	mistakes: number,
	endsAt: number,
}

local CoachService = {}
local games: { [Player]: Game } = {}

local function getLearnt(player: Player): { Tricks.Trick }
	local learnt = {}
	for _, trick in Tricks do
		if Skills.isLearnt(player, trick.Id) then
			table.insert(learnt, trick)
		end
	end
	return learnt
end

-- Outcome is what the coach has to say: "Start", "Round", "Mistake", "Won", "Lost" or "NoSkills".
local function say(player: Player, outcome: string)
	player:SetAttribute("CoachSays", outcome)
	player:SetAttribute("CoachSaysAt", Workspace:GetServerTimeNow())
end

local function update(player: Player, current: Game)
	local icons = {}
	for index, trick in current.list do
		icons[index] = trick.Icon
	end
	player:SetAttribute("CoachDone", current.done)
	player:SetAttribute("CoachTricks", table.concat(icons, " "))
end

-- Shows the whole list from the start.
local function show(player: Player, current: Game)
	local now = Workspace:GetServerTimeNow()
	current.done = 0
	current.endsAt = now + TIME_LIMIT + TIME_LIMIT_EACH * #current.list
	player:SetAttribute("CoachShowUntil", now + SHOW_SECONDS + SHOW_SECONDS_EACH * #current.list)
	player:SetAttribute("CoachEndsAt", current.endsAt)
	update(player, current)
end

local function stop(player: Player, outcome: string)
	games[player] = nil
	player:SetAttribute("CoachTricks", nil)
	say(player, outcome)
end

local function addTrick(player: Player, list: { Tricks.Trick })
	local learnt = getLearnt(player)
	if #learnt > 0 then
		table.insert(list, learnt[math.random(#learnt)])
	end
end

local function begin(player: Player)
	if #getLearnt(player) == 0 then
		say(player, "NoSkills")
		return
	end
	local current: Game = { list = {}, round = 1, done = 0, mistakes = 0, endsAt = 0 }
	for _ = 1, FIRST_LENGTH do
		addTrick(player, current.list)
	end
	games[player] = current
	say(player, "Start")
	show(player, current)
end

local function onLanded(player: Player, name: string, position: Vector3)
	local current = games[player]
	if not current or not Skills.isTrick(name) then
		return
	end
	if current.list[current.done + 1].Id ~= name then
		current.mistakes += 1
		if current.mistakes >= MISTAKES then
			stop(player, "Lost")
		else
			say(player, "Mistake")
			show(player, current)
		end
		return
	end

	current.done += 1
	if current.done < #current.list then
		update(player, current)
		return
	end
	local payout = getBestPayout(player) * PRIZE_PAYOUTS * current.round
	local prize =
		math.max(math.round(payout), current.round * Passes.getBoost(player, "DoubleWins"))
	DataService.addWins(player, prize)
	if current.round == ROUNDS then
		Shared.Remotes.Celebrate:FireClient(player, position, prize)
		stop(player, "Won")
		return
	end
	Shared.Remotes.SmallWin:FireClient(player, position, prize)
	current.round += 1
	current.mistakes = 0
	addTrick(player, current.list)
	say(player, "Round")
	show(player, current)
end

local function setUpCoach(coach: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = ""
	prompt.ActionText = "👀 Copy me!"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(begin)
	prompt.Parent = coach
end

function CoachService.start()
	for _, coach in CollectionService:GetTagged(TAG) do
		setUpCoach(coach)
	end
	Landings.connect(onLanded)
	Players.PlayerRemoving:Connect(function(player)
		games[player] = nil
	end)
	while true do
		task.wait(0.5)
		for player, current in games do
			if Workspace:GetServerTimeNow() > current.endsAt then
				stop(player, "Lost")
			end
		end
	end
end

return CoachService
