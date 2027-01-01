-- Lobby: the obby park. Touching its floor always puts a player back at the last checkpoint they
-- reached, or at the start, and getting to the end pays wins, again after a while ("ObbyReadyAt").
-- Parts are found by these tags:
--   ObbyStage   platforms to reach in order, by their "Index" attribute; 0 is the start
--   ObbyFinish  the last of those
--   ObbyFloor   what players fall onto
--   ObbyExit    signs on the platforms that take players back to the way in
--   ObbyHome    where that is
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local WinService = require(script.Parent.WinService)
local Remotes = ReplicatedStorage.Shared.Remotes

local CHECK_SECONDS = 0.1
local PRIZE_PAYOUTS = 8 -- as many wins as this many trips to the player's best win pad
local MIN_PRIZE = 20
local WAIT_SECONDS = 180
local REACH = 6 -- how far above a platform still counts as being on it
local FLOOR_REACH = 1.2 -- the same for the floor, above where a standing body would be
local STAND_HEIGHT = 3.5 -- above a platform, when put back on it
-- After being moved, until the player's game has caught up.
local MOVED_SECONDS = 1

local ObbyService = {}
local movedAt: { [Player]: number } = {}

local function isAbove(part: BasePart, position: Vector3, reach: number): boolean
	local offset = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(offset.X) <= half.X
		and math.abs(offset.Z) <= half.Z
		and offset.Y >= half.Y
		and offset.Y <= half.Y + reach
end

local function findStage(index: number): BasePart?
	for _, stage in CollectionService:GetTagged("ObbyStage") do
		if stage:IsA("BasePart") and stage:GetAttribute("Index") == index then
			return stage
		end
	end
	return nil
end

local function moveTo(player: Player, part: BasePart?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and part and root and root:IsA("BasePart") and not root.Anchored then
		movedAt[player] = os.clock()
		root.AssemblyLinearVelocity = Vector3.zero
		local spot = part.Position + Vector3.yAxis * (part.Size.Y / 2 + STAND_HEIGHT)
		character:PivotTo(root.CFrame.Rotation + spot)
	end
end

local function finish(player: Player, position: Vector3)
	player:SetAttribute("ObbyStage", nil)
	local now = Workspace:GetServerTimeNow()
	if now < ((player:GetAttribute("ObbyReadyAt") :: number?) or 0) then
		return
	end
	player:SetAttribute("ObbyReadyAt", now + WAIT_SECONDS)
	local prize = math.max(WinService.getBestPayout(player) * PRIZE_PAYOUTS, MIN_PRIZE)
	DataService.addWins(player, prize)
	Remotes.Celebrate:FireClient(player, position, prize)
end

local function checkPlayer(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	-- An anchored body is in the middle of a trick or a swing.
	if root.Anchored or os.clock() - (movedAt[player] or -math.huge) < MOVED_SECONDS then
		return
	end

	local reached = player:GetAttribute("ObbyStage") :: number?
	local nextStage = findStage(if reached then reached + 1 else 0)
	if nextStage and isAbove(nextStage, root.Position, REACH) then
		if nextStage:HasTag("ObbyFinish") then
			finish(player, root.Position)
		else
			player:SetAttribute("ObbyStage", nextStage:GetAttribute("Index"))
		end
		return
	end

	local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	local standing = legs + root.Size.Y / 2
	for _, floor in CollectionService:GetTagged("ObbyFloor") do
		if floor:IsA("BasePart") and isAbove(floor, root.Position, standing + FLOOR_REACH) then
			moveTo(player, findStage(reached or 0))
			return
		end
	end
end

local function addExitPrompt(sign: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = ""
	prompt.ActionText = "🏠"
	prompt.MaxActivationDistance = 4.5
	prompt.HoldDuration = 0.5 -- so that it isn't pressed by accident
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		local home = CollectionService:GetTagged("ObbyHome")[1]
		if home and home:IsA("BasePart") then
			player:SetAttribute("ObbyStage", nil)
			moveTo(player, home)
		end
	end)
	prompt.Parent = sign
end

function ObbyService.start()
	for _, sign in CollectionService:GetTagged("ObbyExit") do
		addExitPrompt(sign)
	end
	Players.PlayerRemoving:Connect(function(player)
		movedAt[player] = nil
	end)
	while true do
		task.wait(CHECK_SECONDS)
		for _, player in Players:GetPlayers() do
			checkPlayer(player)
		end
	end
end

return ObbyService
