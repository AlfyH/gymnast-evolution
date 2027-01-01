-- Lobby: show time. Every few minutes, everyone on the freestyle mat has a minute to earn points.
-- Doing different things earns the most, as repeats are worth less each time. Harder tricks and long
-- combos multiply what each landing is worth. Then copies of
-- the top three cheer on the podium, and everyone who joined in wins something.
-- Clients follow it from attributes on Workspace: "ShowNextAt" while waiting for the
-- next one, "ShowStartsAt" just before it, and "ShowEndsAt" during it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local FameService = require(script.Parent.FameService)
local getBestPayout = require(script.Parent.Parent.getBestPayout)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Landings = require(script.Parent.Parent.Landings)
local PodiumWinners = require(script.Parent.Parent.PodiumWinners)
local Shared = ReplicatedStorage.Shared
local Combos = require(Shared.Combos)
local TrickFloor = require(Shared.TrickFloor)
local Tricks = require(Shared.Config.Tricks)

local SECONDS_BETWEEN = 240
local WARNING_SECONDS = 10
local SHOW_SECONDS = 60
local FINISH_SECONDS = 3 -- for the last tricks to land before the podium
local POINTS = { 10, 5, 3, 2 } -- for the first time doing something, the second, and so on
local LEAST_POINTS = 1
local EXTRA_PER_SECTION = 0.2 -- each track section further along a trick is from adds this much
local EXTRA_PER_COMBO = 0.25 -- and so does each trick in a combo, from the one that makes it a combo
local MOST_COMBO_EXTRA = 2
local CHEER_POINTS = 1 -- for everyone taking part, each time someone on a bench cheers
local PRIZE_PAYOUTS = { 5, 3, 2 } -- times the player's best section (see getBestPayout), by place
local JOINING_PAYOUTS = 1

type Score = { points: number, times: { [string]: number }, reachedAt: number }

local ShowService = {}
local scores: { [Player]: Score } = {}
local isOn = false
local startEarly = false
local extraShows = 0 -- bought, and still to come

local function addPoints(player: Player, score: Score, points: number)
	score.points += points
	player:SetAttribute("ShowPoints", score.points)
end

-- What to multiply a landing's points by, for how hard it is and the combo it is part of.
local function getBonus(name: string, combo: number): number
	local difficulty = 1
	for _, trick in Tricks do
		if trick.Id == name then
			difficulty += (trick.Section - 1) * EXTRA_PER_SECTION
		end
	end
	local extraTricks = math.max(combo - Combos.SHORTEST + 1, 0)
	return difficulty * (1 + math.min(extraTricks * EXTRA_PER_COMBO, MOST_COMBO_EXTRA))
end

local function onLanded(player: Player, name: string, position: Vector3, combo: number)
	local floor = TrickFloor.find(position)
	if not isOn or not floor or not TrickFloor.isFreestyle(floor) then
		return
	end
	local score = scores[player]
	if not score then
		score = { points = 0, times = {}, reachedAt = 0 }
		scores[player] = score
	end
	local times = (score.times[name] or 0) + 1
	score.times[name] = times
	score.reachedAt = os.clock() -- cheers don't change this, so they can't decide a tie
	local points = POINTS[times] or LEAST_POINTS
	addPoints(player, score, math.round(points * getBonus(name, combo)))
end

-- Someone on a bench cheered.
function ShowService.addCheer()
	if isOn then
		for player, score in scores do
			addPoints(player, score, CHEER_POINTS)
		end
	end
end

-- For testing: starts the next show straight away.
function ShowService.startEarly()
	startEarly = true
end

-- Adds a show straight away, or after the one that is on.
function ShowService.addShow()
	extraShows += 1
end

-- Best first. Whoever got there first wins a tie.
local function getRanking(): { Player }
	local ranking = {}
	for player in scores do
		if player.Parent then
			table.insert(ranking, player)
		end
	end
	table.sort(ranking, function(a, b)
		local first, second = scores[a], scores[b]
		if first.points ~= second.points then
			return first.points > second.points
		end
		return first.reachedAt < second.reachedAt
	end)
	return ranking
end

local function giveResults()
	local ranking = getRanking()
	local winners = {}
	for place = 1, math.min(#ranking, #PRIZE_PAYOUTS) do
		winners[place] = { player = ranking[place], points = scores[ranking[place]].points }
	end
	if #winners > 0 then -- otherwise the last ones stay up
		PodiumWinners.show(winners)
	end

	for place, player in ranking do
		FameService.addShowScore(player, scores[player].points)
		local payouts = PRIZE_PAYOUTS[place] or JOINING_PAYOUTS
		local least = payouts * Passes.getBoost(player, "DoubleWins")
		local prize = math.max(math.round(getBestPayout(player) * payouts), least)
		DataService.addWins(player, prize)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			Shared.Remotes.Celebrate:FireClient(player, root.Position, prize)
		end
	end
end

local function runShow()
	startEarly = false
	extraShows = math.max(extraShows - 1, 0)
	Workspace:SetAttribute("ShowNextAt", nil)
	Workspace:SetAttribute("ShowStartsAt", Workspace:GetServerTimeNow() + WARNING_SECONDS)
	task.wait(WARNING_SECONDS)

	table.clear(scores)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("ShowPoints", 0)
	end
	isOn = true
	Workspace:SetAttribute("ShowStartsAt", nil)
	Workspace:SetAttribute("ShowEndsAt", Workspace:GetServerTimeNow() + SHOW_SECONDS)
	task.wait(SHOW_SECONDS)
	isOn = false
	Workspace:SetAttribute("ShowEndsAt", nil)
	task.wait(FINISH_SECONDS)
	giveResults()
	table.clear(scores)
end

function ShowService.start()
	Landings.connect(onLanded)
	Players.PlayerRemoving:Connect(function(player)
		scores[player] = nil
	end)
	while true do
		local nextAt = os.clock() + SECONDS_BETWEEN
		Workspace:SetAttribute(
			"ShowNextAt",
			Workspace:GetServerTimeNow() + SECONDS_BETWEEN + WARNING_SECONDS
		)
		while os.clock() < nextAt and not startEarly and extraShows == 0 do
			task.wait(0.5)
		end
		if #Players:GetPlayers() > 0 then
			runShow()
		else
			startEarly = false
			extraShows = 0
		end
	end
end

return ShowService
