-- Gym: validates floor gymnastics tricks. Finishing one gives strength, and lets the player
-- claim a win from the section's win pad.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local LeotardService = require(script.Parent.LeotardService)
local WinService = require(script.Parent.WinService)
local Shared = ReplicatedStorage.Shared
local TrickFloor = require(Shared.TrickFloor)
local Sections = require(Shared.Config.Sections)
local Tricks = require(Shared.Config.Tricks)

local TrickService = {}
local performing: { [Player]: boolean } = {}

local function findTrick(sectionNumber: number): Tricks.Trick?
	for _, trick in Tricks do
		if trick.Section == sectionNumber then
			return trick
		end
	end
	return nil
end

-- How high the middle of the body is when standing on a floor.
local function getStandingY(floor: BasePart, humanoid: Humanoid, root: BasePart): number
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	return floor.Position.Y + floor.Size.Y / 2 + legs + root.Size.Y / 2
end

-- Does the trick for whichever section the player is standing in.
local function performTrick(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or not root then
		return
	end

	-- An anchored body is already busy with something else, such as a pull-up bar.
	if performing[player] or root.Anchored or humanoid.Health <= 0 then
		return
	end

	local floor = TrickFloor.find(root.Position)
	local sectionNumber = floor and TrickFloor.getSection(floor)
	local section = sectionNumber and Sections.List[sectionNumber]
	local trick = sectionNumber and findTrick(sectionNumber)
	if not floor or not section or not trick then
		return
	end
	if DataService.getStrength(player) < section.StrengthRequired then
		return
	end
	performing[player] = true

	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local from = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	local landing = TrickFloor.clamp(floor, from:PointToWorldSpace(trick.Travel))
	-- Always finish standing on the floor, even if the trick began mid-jump.
	local to = from.Rotation
		+ Vector3.new(landing.X, getStandingY(floor, humanoid, root), landing.Z)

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
			local amount = section.StrengthPerTrick * LeotardService.getMultiplier(player)
			DataService.addStrength(player, amount)
			WinService.trickFinished(player, trick.Section)
		end
	end)
end

function TrickService.start()
	Shared.Remotes.PerformTrick.OnServerEvent:Connect(performTrick)
end

return TrickService
