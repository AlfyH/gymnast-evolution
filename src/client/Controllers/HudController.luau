-- On-screen display: strength and coin totals, and a hint while training.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HudController = {}

local function createLabel(
	parent: Instance,
	name: string,
	position: UDim2,
	height: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = position
	label.Size = UDim2.fromOffset(340, height)
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = height * 0.5

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label

	label.Parent = parent
	return label
end

function HudController.start()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local statsLabel = createLabel(gui, "Stats", UDim2.new(0.5, 0, 0, 10), 44)
	local hintLabel = createLabel(gui, "Hint", UDim2.new(0.5, 0, 0, 60), 32)
	hintLabel.Text = "Jump to get off the bar"
	hintLabel.Visible = false

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		hintLabel.Visible = character ~= nil and character:GetAttribute("PullUpStart") ~= nil
	end)

	local leaderstats = player:WaitForChild("leaderstats")
	local strength = leaderstats:WaitForChild("Strength") :: IntValue
	local coins = leaderstats:WaitForChild("Coins") :: IntValue
	local function update()
		statsLabel.Text = `Strength: {strength.Value}   Coins: {coins.Value}`
	end
	strength.Changed:Connect(update)
	coins.Changed:Connect(update)
	update()
end

return HudController
