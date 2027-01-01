-- Lobby: the foam tower on the freestyle mat. It tumbles when someone runs into it or lands a trick
-- near it, then builds itself again. Its blocks are parts tagged "FoamBlock".
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Landings = require(script.Parent.Parent.Landings)

local TAG = "FoamBlock"
local TOUCH_DISTANCE = 1.7 -- from the middle of a body to a block; just touching
local LANDING_DISTANCE = 6
local PUSH = 22 -- studs per second
local LIFT = 20
local SPIN = 8
local REBUILD_SECONDS = 6
local REBUILD_TWEEN = TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FOAM = PhysicalProperties.new(0.08, 0.6, 0.5)

local FoamService = {}
local homes: { [BasePart]: CFrame } = {}
local isStanding = true

local function knockOver(player: Player, from: Vector3)
	isStanding = false
	for block, home in homes do
		local away = (home.Position - from) * Vector3.new(1, 0, 1)
		local direction = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
		block.Anchored = false
		block:SetNetworkOwner(nil)
		block.AssemblyLinearVelocity = direction * PUSH * (0.5 + math.random() * 0.5)
			+ Vector3.yAxis * LIFT * math.random()
		block.AssemblyAngularVelocity = Vector3.new(
			math.random() - 0.5,
			math.random() - 0.5,
			math.random() - 0.5
		) * 2 * SPIN
	end
	Landings.fire(player, "Foam", from)

	task.wait(REBUILD_SECONDS)
	for block, home in homes do
		block.Anchored = true
		block.CanCollide = false
		TweenService:Create(block, REBUILD_TWEEN, { CFrame = home }):Play()
	end
	task.wait(REBUILD_TWEEN.Time + 0.1)
	for block, home in homes do
		block.CFrame = home
		block.CanCollide = true
	end
	isStanding = true
end

-- How far a position is from the nearest block that hasn't been knocked over.
local function getDistance(position: Vector3): number
	local nearest = math.huge
	for block, home in homes do
		local offset = home:PointToObjectSpace(position)
		local half = block.Size / 2
		local outside = Vector3.new(
			math.max(math.abs(offset.X) - half.X, 0),
			math.max(math.abs(offset.Y) - half.Y, 0),
			math.max(math.abs(offset.Z) - half.Z, 0)
		)
		nearest = math.min(nearest, outside.Magnitude)
	end
	return nearest
end

function FoamService.start()
	for _, block in CollectionService:GetTagged(TAG) do
		if block:IsA("BasePart") then
			homes[block] = block.CFrame
			block.CustomPhysicalProperties = FOAM
		end
	end

	Landings.connect(function(player, _, position)
		if isStanding and getDistance(position) <= LANDING_DISTANCE then
			knockOver(player, position)
		end
	end)
	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				isStanding
				and root
				and root:IsA("BasePart")
				and not root.Anchored
				and getDistance(root.Position) <= TOUCH_DISTANCE
			then
				task.spawn(knockOver, player, root.Position)
			end
		end
	end)
end

return FoamService
