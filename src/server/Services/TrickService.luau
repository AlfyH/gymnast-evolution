-- Gym: validates floor gymnastics tricks. Finishing one gives strength and progress towards
-- learning it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local LeotardService = require(script.Parent.LeotardService)
local PetService = require(script.Parent.PetService)
local WinService = require(script.Parent.WinService)
local Shared = ReplicatedStorage.Shared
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
-- The most tricks that can be waiting to follow the current one on the freestyle mat.
local MAX_QUEUED = 3
-- Extra time to fall over and get up again after a trick that hasn't been learnt yet.
local FALL_SECONDS = 1.3

type Performance = {
	trick: Tricks.Trick,
	startTime: number,
	isRoutine: boolean,
	floor: BasePart,
	queue: { Tricks.Trick }, -- to do straight after this one
}
local performing: { [Player]: Performance } = {}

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

-- Strength, and one more towards learning the skill.
local function rewardSectionTrick(player: Player, trick: Tricks.Trick, position: Vector3)
	local section = Sections.List[trick.Section]
	local multiplier = LeotardService.getMultiplier(player) * PetService.getMultiplier(player)
	DataService.addStrength(player, section.StrengthPerTrick * multiplier)

	local wasLearnt = Skills.isLearnt(player, trick.Id)
	DataService.addSkillRep(player, trick.Id)
	if not wasLearnt and Skills.isLearnt(player, trick.Id) then
		Shared.Remotes.SkillLearnt:FireAllClients(player, trick.Id, position)
	end
end

-- How high the middle of the body is when standing on a floor.
local function getStandingY(floor: BasePart, humanoid: Humanoid, root: BasePart): number
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	return floor.Position.Y + floor.Size.Y / 2 + legs + root.Size.Y / 2
end

-- The way to face so that a trick fits on the floor: the current way if possible, or else
-- turned around or sideways.
local function findYaw(floor: BasePart, position: Vector3, yaw: number, trick: Tricks.Trick): number
	for _, turn in { 0, 180, 90, -90 } do
		local facing = CFrame.new(position) * CFrame.Angles(0, yaw + math.rad(turn), 0)
		local landing = facing:PointToWorldSpace(trick.Travel)
		if (TrickFloor.clamp(floor, landing) - landing).Magnitude < 0.5 then
			return yaw + math.rad(turn)
		end
	end
	return yaw
end

-- Does tricks one after another without stopping. Calls onLanded after each one with the landing
-- spot. adjustLanding can move each landing spot, given the start and the landing. With falls, the
-- player falls over after the first trick.
local function performTricks(
	player: Player,
	floor: BasePart,
	tricks: { Tricks.Trick },
	onLanded: (Vector3) -> (),
	adjustLanding: ((Vector3, Vector3) -> Vector3)?,
	falls: boolean?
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
		isRoutine = #tricks > 1,
		floor = floor,
		queue = {},
	}
	performing[player] = performance
	root.Anchored = true

	local function isAlive(): boolean
		return player.Character == character and humanoid.Health > 0
	end

	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local position = root.Position
	local index = 1
	while true do
		local trick = tricks[index]
		local isLinked = index > 1
		if performance.isRoutine then
			player:SetAttribute("RoutineStep", `{trick.Icon} {index}/{#tricks}`)
		end
		if performance.isRoutine or isLinked then
			yaw = findYaw(floor, position, yaw, trick)
		end

		local from = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
		local landing = TrickFloor.clamp(floor, from:PointToWorldSpace(trick.Travel))
		if adjustLanding then
			landing = adjustLanding(position, landing)
		end
		-- Always finish standing on the floor, even if the trick began mid-jump.
		position = Vector3.new(landing.X, getStandingY(floor, humanoid, root), landing.Z)
		local to = from.Rotation + position

		local skipped = if isLinked then trick.Seconds * LINK_IN else 0
		performance.trick = trick
		performance.startTime = Workspace:GetServerTimeNow() - skipped

		-- Clients read these to animate the trick (see TrickController).
		character:SetAttribute("TrickFrom", from)
		character:SetAttribute("TrickTo", to)
		character:SetAttribute("TrickId", trick.Id)
		character:SetAttribute("TrickFalls", if falls and not isLinked then FALL_SECONDS else nil)
		character:SetAttribute("TrickStart", performance.startTime)
		root.CFrame = to

		if falls and not isLinked then
			task.wait(trick.Seconds + FALL_SECONDS)
		else
			task.wait(trick.Seconds * LINK_OUT - skipped)
			if index == #tricks and #performance.queue == 0 then
				task.wait(trick.Seconds * (1 - LINK_OUT)) -- nothing to link to, so stand up
			end
		end
		if not isAlive() then
			break
		end
		onLanded(position)

		local nextTrick = table.remove(performance.queue, 1)
		if nextTrick then
			table.insert(tricks, nextTrick)
			showQueue(player, performance.queue)
		end
		if index == #tricks then
			break
		end
		index += 1
	end

	performing[player] = nil
	showQueue(player, {})
	player:SetAttribute("RoutineStep", nil)
	for _, name in { "TrickStart", "TrickFalls", "TrickId", "TrickFrom", "TrickTo" } do
		character:SetAttribute(name, nil)
	end
	root.Anchored = false
end

-- Asking for a trick during another one links it on to the end. On the freestyle mat that can be
-- any learnt skill. In a track section it is the same one again, once it has been learnt.
local function queueAnother(player: Player, performance: Performance, trickId: unknown)
	if performance.isRoutine then
		return
	end
	local queue = performance.queue
	if TrickFloor.isFreestyle(performance.floor) then
		local trick = findLearntTrick(player, trickId)
		if trick and #queue < MAX_QUEUED then
			table.insert(queue, trick)
			showQueue(player, queue)
		end
		return
	end

	local elapsed = Workspace:GetServerTimeNow() - performance.startTime
	if
		#queue == 0
		and elapsed >= performance.trick.Seconds * QUEUE_FROM
		and Skills.isLearnt(player, performance.trick.Id)
	then
		table.insert(queue, performance.trick)
	end
end

-- The floor the player is on, if they are free to start a trick.
local function getReadyFloor(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil
	end
	-- An anchored body is already busy with something else, such as a pull-up bar.
	if performing[player] or root.Anchored then
		return nil
	end
	return TrickFloor.find(root.Position)
end

-- In a track section, does that section's trick. On the freestyle mat, does the one asked for.
local function onPerformTrick(player: Player, trickId: unknown)
	local performance = performing[player]
	if performance then
		queueAnother(player, performance, trickId)
		return
	end

	local floor = getReadyFloor(player)
	if not floor then
		return
	end

	local sectionNumber = TrickFloor.getSection(floor)
	if sectionNumber then
		local trick = findSectionTrick(player, sectionNumber)
		if trick then
			-- They stay on their feet from the go that learns it.
			local falls = Skills.getReps(player, trick.Id) + 1 < Skills.REPS_TO_LEARN
			performTricks(player, floor, { trick }, function(position)
				rewardSectionTrick(player, trick, position)
			end, function(start, landing)
				-- The pad is covered by a solid block until the skill is learnt.
				if Skills.isLearnt(player, trick.Id) then
					return landing
				end
				return WinService.keepOffPad(sectionNumber, start, landing)
			end, falls)
		end
	elseif TrickFloor.isFreestyle(floor) then
		local trick = findLearntTrick(player, trickId)
		if trick then
			performTricks(player, floor, { trick }, function() end)
		end
	end
end

-- Does a list of learnt tricks on the freestyle mat, and remembers it for next time.
-- Nothing in the game asks for this at the moment, as the routine button has been removed.
local function onRunRoutine(player: Player, trickIds: unknown)
	local floor = getReadyFloor(player)
	if not floor or not TrickFloor.isFreestyle(floor) or typeof(trickIds) ~= "table" then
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
	performTricks(player, floor, tricks, function() end)
end

function TrickService.start()
	Shared.Remotes.PerformTrick.OnServerEvent:Connect(onPerformTrick)
	Shared.Remotes.RunRoutine.OnServerEvent:Connect(onRunRoutine)
end

return TrickService
