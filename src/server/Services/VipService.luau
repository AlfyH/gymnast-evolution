-- Shows a gold name with a crown over players using the VIP pass. LeotardService dresses them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(ReplicatedStorage.Shared.Passes)

local TAG_NAME = "VipName"
local GOLD = Color3.fromRGB(255, 205, 70)
local MAX_DISTANCE = 100

local VipService = {}

local function createTag(player: Player, head: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = TAG_NAME
	gui.Size = UDim2.fromScale(7, 1)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * 2
	gui.MaxDistance = MAX_DISTANCE
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = `👑 {player.DisplayName}`
	label.Parent = gui
	gui.Parent = head
end

local function update(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not humanoid or not head or not head:IsA("BasePart") then
		return
	end
	local isVip = Passes.isUsing(player, "VIP")
	local tag = head:FindFirstChild(TAG_NAME)
	if isVip and not tag then
		createTag(player, head)
	elseif tag and not isVip then
		tag:Destroy()
	end
	-- Hides the normal name while the gold one is showing.
	humanoid.DisplayDistanceType = if isVip
		then Enum.HumanoidDisplayDistanceType.None
		else Enum.HumanoidDisplayDistanceType.Viewer
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		character:WaitForChild("Head", 10)
		update(player)
	end)
	Passes.onChange(player, "VIP", function()
		update(player)
	end)
	update(player)
end

function VipService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return VipService
