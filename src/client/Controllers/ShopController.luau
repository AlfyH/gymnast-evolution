-- Labels each leotard stand for the local player, and only offers the one they can buy next.
-- Only affects this player's view; the server checks every purchase.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Leotards = require(Shared:WaitForChild("Config"):WaitForChild("Leotards"))

local STAND_TAG = "LeotardStand"
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(110, 230, 130)
local RED = Color3.fromRGB(255, 120, 120)

local ShopController = {}

local function getSign(stand: Instance): TextLabel
	local existing = stand:FindFirstChild("Sign")
	if existing then
		return existing:FindFirstChild("Text") :: TextLabel
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(7, 3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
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

function ShopController.start()
	local player = Players.LocalPlayer
	local wins = player:WaitForChild("leaderstats"):WaitForChild("Wins") :: IntValue

	local function updateStand(stand: Instance)
		local tier = stand:GetAttribute("Tier") :: number
		local leotard = Leotards[tier]
		if not leotard then
			return
		end
		local prompt = stand:WaitForChild("BuyPrompt") :: ProximityPrompt

		local worn = (player:GetAttribute("Leotard") :: number?) or 0
		local isNext = tier == worn + 1
		local canAfford = wins.Value >= leotard.Cost
		local status, color
		if tier == worn then
			status, color = "Wearing", GREEN
		elseif tier < worn then
			status, color = "Owned", GREEN
		elseif isNext then
			status, color = `{leotard.Cost} Wins`, if canAfford then WHITE else RED
		else
			status, color = `{leotard.Cost} Wins (buy {Leotards[tier - 1].Name} first)`, RED
		end

		local sign = getSign(stand)
		sign.Text = `{leotard.Name}\nx{leotard.Multiplier} strength\n{status}`
		sign.TextColor3 = color
		prompt.Enabled = isNext and canAfford
	end

	local function updateAll()
		for _, stand in CollectionService:GetTagged(STAND_TAG) do
			task.spawn(updateStand, stand)
		end
	end

	CollectionService:GetInstanceAddedSignal(STAND_TAG):Connect(updateStand)
	player:GetAttributeChangedSignal("Leotard"):Connect(updateAll)
	wins.Changed:Connect(updateAll)
	updateAll()
end

return ShopController
