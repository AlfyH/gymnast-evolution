-- Gym: validates floor gymnastics tricks. Finishing one gives strength and progress towards
-- learning it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local ComboBonus = require(script.Parent.Parent.ComboBonus)
local getStandingY = require(script.Parent.Parent.getStandingY)
local getStrengthMultiplier = require(script.Parent.Parent.getStrengthMultiplier)
local Landings = require(script.Parent.Parent.Landings)
local OpenGround = require(script.Parent.Parent.OpenGround)
local TrickPlan = require(script.Parent.Parent.TrickPlan)
local Shared = ReplicatedStorage.Shared
local Combos = require(Shared.Combos)
local Gestures = require(Shared.Gestures)
local Skills = require(Shared.Skills)
local TrickFloor = require(Shared.TrickFloor)
local Sections = require(Shared.Config.Sections)
local Tricks = require(Shared.Config.Tricks)

local TrickService = {}

-- Linked tricks go from one landing straight into the next take-off. These are how far through
-- a trick to cut out after landing, and how far into the next to cut in.
local LINK_OUT = 0.9
local LINK_IN = 0.06
-- How far through a trick another press starts to count as asking for one more.
local QUEUE_FROM = 0.5
-- How far through a trick the next one has to be asked for by. This is just before landing, so
-- anyone slower finishes their combo, and gets their landing flourish.
local QUEUE_UNTIL = 0.8
-- The most tricks that can be waiting to follow the current one, outside the track.
local MAX_QUEUED = 3
-- Extra time to fall over and get up again after missing a swipe.
local FALL_SECONDS = 1.3

type Performance = {
	trick: Tricks.Trick,
	startTime: number,
	seconds: number, -- how long the trick lasts
	isRoutine: boolean,
	isFreeChoice: boolean, -- whether any learnt skill can follow, or only the same one again
	queue: { Tricks.Trick }, -- to do straight after this one
	gestures: { Gestures.Gesture }, -- swipes still to do, or they fall over
	hasFallen: boolean,
}
local performing: { [Player]: Performance } = {}

-- Where a trick starts from: a gym floor, or open ground. The ground is how high it is.
type Place = { floor: BasePart?, ground: number }

-- Where players last landed, and how many times in a row, so a trampoline can send them higher.
local lastBounce: { [Player]: { floor: BasePart, count: number, time: number } } = {}

local function countBounces(player: Player, floor: BasePart?): number
	local last = lastBounce[player]
	local isInTime = last and os.clock() - last.time <= TrickFloor.BOUNCE_SECONDS
	return if last and isInTime and last.floor == floor then last.count else 0
end

-- Clients show what is coming next from this.
local function showQueue(player: Player, queue: { Tricks.Trick })
	local names = {}
	for index, trick in queue do
		names[index] = trick.Icon
	end
	player:SetAttribute("NextTricks", if #names > 0 then table.concat(names, " ") else nil)
end

local function findSectionTrick(player: Player, sectionNumber: number): Tricks.Trick?
	local section = Sections.List[sectionNumber]
	if not section or DataService.getStrength(player) < section.StrengthRequired then
		return nil
	end
	for _, trick in Tricks do
		if trick.Section == sectionNumber then
			return trick
		end
	end
	return nil
end

local function findLearntTrick(player: Player, trickId: unknown): Tricks.Trick?
	for _, trick in Tricks do
		if trick.Id == trickId and Skills.isLearnt(player, trick.Id) then
			return trick
		end
	end
	return nil
end

-- A trick gives the same strength wherever it is done: as much as in its own track section.
local function rewardStrength(player: Player, trick: Tricks.Trick)
	local section = Sections.List[trick.Section]
	local multiplier = getStrengthMultiplier(player)
	DataService.addStrength(player, section.StrengthPerTrick * multiplier)
end

-- Strength, and one more towards learning the skill if they stayed on their feet.
local function rewardSectionTrick(
	player: Player,
	trick: Tricks.Trick,
	position: Vector3,
	hasFallen: boolean
)
	rewardStrength(player, trick)
	if hasFallen then
		return
	end

	local wasLearnt = Skills.isLearnt(player, trick.Id)
	DataService.addSkillRep(player, trick.Id)
	if not wasLearnt and Skills.isLearnt(player, trick.Id) then
		Shared.Remotes.SkillLearnt:FireAllClients(player, trick.Id, position)
	end
end

-- Outside the track: strength, and if they stayed on their feet, it counts in the games there.
local function rewardFreeTrick(
	player: Player,
	trick: Tricks.Trick,
	position: Vector3,
	hasFallen: boolean,
	combo: number
)
	rewardStrength(player, trick)
	if not hasFallen then
		Landings.fire(player, trick.Id, position, combo)
	end
end

-- Does tricks one after another without stopping, on a gym floor or on open ground. Calls onLanded
-- after each one with the landing spot, whether they fell over and how long their combo is. They fall unless they do each
-- trick's swipes in time, and that ends the chain.
local function performTricks(
	player: Player,
	place: Place,
	tricks: { Tricks.Trick },
	onLanded: (Vector3, Tricks.Trick, boolean, number) -> ()
)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or not root then
		return
	end

	local performance: Performance = {
		trick = tricks[1],
		startTime = 0,
		seconds = 0,
		isRoutine = #tricks > 1,
		isFreeChoice = not place.floor or TrickFloor.isFreestyle(place.floor),
		queue = {},
		gestures = {},
		hasFallen = false,
	}
	performing[player] = performance
	root.Anchored = true

	local function isAlive(): boolean
		return player.Character == character and humanoid.Health > 0
	end

	local floor, ground = place.floor, place.ground
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local position = root.Position
	local index = 1
	local combo = 0 -- how many tricks long (see Combos)
	while true do
		local trick = tricks[index]
		local isLinked = index > 1
		if performance.isRoutine then
			player:SetAttribute("RoutineStep", `{trick.Icon} {index}/{#tricks}`)
		end
		local bounces = countBounces(player, floor)
		local canTurn = performance.isRoutine or isLinked
		local plan = if floor
			then TrickPlan.make(floor, position, yaw, trick, canTurn, bounces)
			else TrickPlan.makeOnOpenGround(ground, position, yaw, trick, canTurn)
		local isSameFloor = plan.floor == floor
		local isLearnt = Skills.isLearnt(player, trick.Id)
		performance.gestures = table.clone(trick.Gestures)
		local seconds = Gestures.getSeconds(plan.seconds, #trick.Gestures, isLearnt)
		yaw = plan.yaw
		floor, ground = plan.floor, plan.ground -- a springboard sends them to another floor

		local from = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
		local landing = plan.landing
		-- Always finish standing on the floor, even if the trick began mid-jump.
		position = Vector3.new(landing.X, getStandingY(ground, humanoid, root), landing.Z)
		local to = from.Rotation + position

		local skipped = if isLinked then seconds * LINK_IN else 0
		performance.trick = trick
		performance.seconds = seconds
		performance.startTime = Workspace:GetServerTimeNow() - skipped

		-- Clients read these to animate the trick (see TrickController).
		character:SetAttribute("TrickFrom", from)
		character:SetAttribute("TrickTo", to)
		character:SetAttribute("TrickId", trick.Id)
		character:SetAttribute("TrickSeconds", seconds)
		character:SetAttribute("TrickHeight", plan.height)
		character:SetAttribute("TrickCombo", combo + 1)
		-- Cleared by onGesture once they have done every swipe. It is left alone after a fall, so
		-- that clients can tell how the trick ended.
		character:SetAttribute("TrickFalls", FALL_SECONDS)
		character:SetAttribute("TrickStart", performance.startTime)
		root.CFrame = to

		task.wait(seconds * LINK_OUT - skipped)
		local isLast = index == #tricks and #performance.queue == 0
		if isLast or #performance.gestures > 0 then
			-- Nothing to link to, so stand up. This also lets a last moment swipe arrive.
			task.wait(seconds * (1 - LINK_OUT))
		end
		local hasFallen = #performance.gestures > 0
		if hasFallen then
			performance.hasFallen = true
			performance.gestures = {} -- too late now
			table.clear(performance.queue)
			showQueue(player, {})
			task.wait(FALL_SECONDS)
		end
		if not isAlive() then
			break
		end
		if floor and not hasFallen then
			lastBounce[player] = {
				floor = floor,
				count = if isSameFloor then bounces + 1 else 0,
				time = os.clock(),
			}
		end
		onLanded(position, trick, hasFallen, combo + 1)

		local nextTrick = table.remove(performance.queue, 1)
		if nextTrick then
			table.insert(tricks, nextTrick)
			showQueue(player, performance.queue)
		end
		local isOver = hasFallen or index == #tricks
		if not hasFallen then
			combo += 1
			-- Doing the same trick twice in a row ends the combo and starts another.
			local isComboOver = isOver or tricks[index + 1] == trick
			if combo >= Combos.SHORTEST then
				ComboBonus.pay(player, combo, position)
				Shared.Remotes.ComboLanded:FireClient(player, combo, position)
			end
			if isComboOver then
				combo = 0
			end
			player:SetAttribute("Combo", combo)
		end
		if isOver then
			break
		end
		index += 1
	end

	performing[player] = nil
	showQueue(player, {})
	player:SetAttribute("RoutineStep", nil)
	player:SetAttribute("Combo", nil)
	for _, name in
		{
			"TrickStart",
			"TrickId",
			"TrickSeconds",
			"TrickHeight",
			"TrickCombo",
			"TrickFrom",
			"TrickTo",
		}
	do
		character:SetAttribute(name, nil)
	end
	root.Anchored = false
end

-- Asking for a trick during another one links it on to the end. Outside the track that can be any
-- learnt skill. In a track section it is the same one again, once it has been learnt.
local function queueAnother(player: Player, performance: Performance, trickId: unknown)
	if performance.isRoutine or performance.hasFallen then
		return
	end
	local elapsed = Workspace:GetServerTimeNow() - performance.startTime
	local queue = performance.queue
	if #queue == 0 and elapsed > performance.seconds * QUEUE_UNTIL then
		return
	end
	if performance.isFreeChoice then
		local trick = findLearntTrick(player, trickId)
		if trick and #queue < MAX_QUEUED then
			table.insert(queue, trick)
			showQueue(player, queue)
		end
		return
	end

	if
		#queue == 0
		and elapsed >= performance.trick.Seconds * QUEUE_FROM
		and Skills.isLearnt(player, performance.trick.Id)
	then
		table.insert(queue, performance.trick)
	end
end

-- A swipe during a trick. Only the next one in order counts, and wrong ones are let off.
local function onGesture(player: Player, gesture: unknown)
	local performance = performing[player]
	local gestures = performance and performance.gestures
	if not gestures or #gestures == 0 or gestures[1] ~= gesture then
		return
	end
	table.remove(gestures, 1)
	if #gestures == 0 and player.Character then
		player.Character:SetAttribute("TrickFalls", nil)
	end
end

-- Where the player is, if they are free to start a trick there.
local function getReadyPlace(player: Player): Place?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil
	end
	-- An anchored body is already busy with something else, such as a pull-up bar.
	if performing[player] or root.Anchored or humanoid.Sit then
		return nil
	end
	local floor = TrickFloor.find(root.Position)
	if floor then
		return { floor = floor, ground = floor.Position.Y + floor.Size.Y / 2 }
	end
	local ground = OpenGround.find(root.Position)
	return if ground then { floor = nil, ground = ground } else nil
end

-- In a track section, does that section's trick. Anywhere else, does the one asked for.
local function onPerformTrick(player: Player, trickId: unknown)
	local performance = performing[player]
	if performance then
		queueAnother(player, performance, trickId)
		return
	end

	local place = getReadyPlace(player)
	if not place then
		return
	end

	local sectionNumber = if place.floor then TrickFloor.getSection(place.floor) else nil
	if sectionNumber then
		local trick = findSectionTrick(player, sectionNumber)
		if trick then
			performTricks(player, place, { trick }, function(position, _, hasFallen)
				rewardSectionTrick(player, trick, position, hasFallen)
			end)
		end
	else
		local trick = findLearntTrick(player, trickId)
		if trick then
			performTricks(player, place, { trick }, function(position, landed, hasFallen, combo)
				rewardFreeTrick(player, landed, position, hasFallen, combo)
			end)
		end
	end
end

-- Does a list of learnt tricks outside the track, and remembers it for next time.
-- Nothing in the game asks for this at the moment, as the routine button has been removed.
local function onRunRoutine(player: Player, trickIds: unknown)
	local place = getReadyPlace(player)
	if not place or typeof(trickIds) ~= "table" then
		return
	end
	if place.floor and not TrickFloor.isFreestyle(place.floor) then
		return
	end

	local list = trickIds :: { unknown }
	if #list < 1 or #list > Skills.MAX_ROUTINE then
		return
	end
	local tricks: { Tricks.Trick } = {}
	local names: { string } = {}
	for index = 1, #list do
		local trick = findLearntTrick(player, list[index])
		if not trick then
			return
		end
		tricks[index] = trick
		names[index] = trick.Id
	end

	DataService.setRoutine(player, table.concat(names, ","))
	performTricks(player, place, tricks, function(position, landed, hasFallen, combo)
		rewardFreeTrick(player, landed, position, hasFallen, combo)
	end)
end

function TrickService.start()
	Shared.Remotes.PerformTrick.OnServerEvent:Connect(onPerformTrick)
	Shared.Remotes.TrickGesture.OnServerEvent:Connect(onGesture)
	Shared.Remotes.RunRoutine.OnServerEvent:Connect(onRunRoutine)
	Players.PlayerRemoving:Connect(function(player)
		lastBounce[player] = nil
	end)
end

return TrickService
