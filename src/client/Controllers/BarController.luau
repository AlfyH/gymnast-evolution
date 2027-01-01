-- Shows the local player's own bar level: colors the bar, and labels the upgrade stand.
-- Only affects this player's view; the server checks every purchase.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bars = require(Shared:WaitForChild("Config"):WaitForChild("Bars"))

local BAR_TAG = "PullUpBar"
local STAND_TAG = "BarUpgrade"
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(110, 230, 130)
local RED = Color3.fromRGB(255, 120, 120)

local BarController = {}

local function getSign(stand: Instance): TextLabel
	local existing = stand:FindFirstChild("Sign")
	if existing then
		return existing:FindFirstChild("Text") :: TextLabel
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(8, 3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.MaxDistance = 80

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui

	gui.Parent = stand
	return label
end

function BarController.start()
	local player = Players.LocalPlayer
	local wins = player:WaitForChild("leaderstats"):WaitForChild("Wins") :: IntValue

	local function getTier(): number
		return (player:GetAttribute("Bar") :: number?) or 0
	end

	local function updateBar(part: Instance)
		local bar = Bars[getTier()]
		if bar and part:IsA("BasePart") then
			part.Color = bar.Color
		end
	end

	local function updateStand(stand: Instance)
		local prompt = stand:WaitForChild("BuyPrompt") :: ProximityPrompt
		local sign = getSign(stand)
		local nextBar = Bars[getTier() + 1]
		if not nextBar then
			sign.Text = "Bar fully upgraded"
			sign.TextColor3 = GREEN
			prompt.Enabled = false
			return
		end

		local canAfford = wins.Value >= nextBar.Cost
		sign.Text =
			`Upgrade to {nextBar.Name} Bar\n+{nextBar.StrengthPerRep} per pull-up\n{nextBar.Cost} Wins`
		sign.TextColor3 = if canAfford then WHITE else RED
		prompt.Enabled = canAfford
	end

	local function updateAll()
		for _, part in CollectionService:GetTagged(BAR_TAG) do
			updateBar(part)
		end
		for _, stand in CollectionService:GetTagged(STAND_TAG) do
			task.spawn(updateStand, stand)
		end
	end

	CollectionService:GetInstanceAddedSignal(BAR_TAG):Connect(updateBar)
	CollectionService:GetInstanceAddedSignal(STAND_TAG):Connect(updateStand)
	player:GetAttributeChangedSignal("Bar"):Connect(updateAll)
	wins.Changed:Connect(updateAll)
	updateAll()
end

return BarController
