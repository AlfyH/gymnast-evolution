-- Gym: validates and rewards floor gymnastics tricks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local Shared = ReplicatedStorage.Shared
local Skills = require(Shared.Skills)
local TrickFloor = require(Shared.TrickFloor)
local Sections = require(Shared.Config.Sections)
local Tricks = require(Shared.Config.Tricks)

local TrickService = {}
local performing: { [Player]: boolean } = {}

local function findTrick(id: unknown): Tricks.Trick?
	for _, trick in Tricks do
		if trick.Id == id then
			return trick
		end
	end
	return nil
end

-- Each section allows only its own tricks, and only if the player is strong enough.
local function canPerform(player: Player, trick: Tricks.Trick, sectionNumber: number?): boolean
	local section = sectionNumber and Sections.List[sectionNumber]
	if not section then
		return false
	end
	return trick.Section == sectionNumber
		and DataService.getStrength(player) >= section.StrengthRequired
end

local function performTrick(player: Player, id: unknown)
	local trick = findTrick(id)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not trick or not character or not humanoid or not root then
		return
	end

	-- An anchored body is already busy with something else, such as a pull-up bar.
	local floor = TrickFloor.find(root.Position)
	if performing[player] or root.Anchored or humanoid.Health <= 0 or not floor then
		return
	end
	if not canPerform(player, trick, TrickFloor.getSection(floor)) then
		return
	end
	performing[player] = true

	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local from = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	local to = from.Rotation + TrickFloor.clamp(floor, from:PointToWorldSpace(trick.Travel))

	-- Clients read these to animate the trick (see TrickController).
	character:SetAttribute("TrickFrom", from)
	character:SetAttribute("TrickTo", to)
	character:SetAttribute("TrickId", trick.Id)
	character:SetAttribute("TrickStart", Workspace:GetServerTimeNow())
	root.Anchored = true
	root.CFrame = to

	task.delay(trick.Seconds, function()
		performing[player] = nil
		for _, name in { "TrickStart", "TrickId", "TrickFrom", "TrickTo" } do
			character:SetAttribute(name, nil)
		end
		root.Anchored = false

		if player.Character == character and humanoid.Health > 0 then
			DataService.addCoins(player, trick.Coins)
			Skills.addRep(player, trick)
		end
	end)
end

function TrickService.start()
	Shared.Remotes.PerformTrick.OnServerEvent:Connect(performTrick)
end

return TrickService
