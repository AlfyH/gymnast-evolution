-- On-screen display: strength and win totals, a hint while training, and a button that turns
-- reading aloud on and off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local formatNumber = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("formatNumber"))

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

local function createSpeechButton(gui: ScreenGui)
	local button = Instance.new("TextButton")
	button.Name = "SpeechButton"
	button.Position = UDim2.new(0, 12, 0.35, -62) -- above the Skills button
	button.Size = UDim2.fromOffset(54, 54)
	button.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	button.BackgroundTransparency = 0.25
	button.TextSize = 30
	button.Text = "🔊"
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	button.Activated:Connect(function()
		Speech.setEnabled(not Speech.isEnabled())
		button.Text = if Speech.isEnabled() then "🔊" else "🔇"
	end)
	button.Parent = gui
end

function HudController.start()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local statsLabel = createLabel(gui, "Stats", UDim2.new(0.5, 0, 0, 10), 44)
	createSpeechButton(gui)
	local hintLabel = createLabel(gui, "Hint", UDim2.new(0.5, 0, 0, 60), 32)
	hintLabel.Text = "⬆️ Jump to get off"
	hintLabel.Visible = false

	-- Set by the server if this player's progress could not be loaded.
	local warningLabel = createLabel(gui, "SaveWarning", UDim2.new(0.5, 0, 0, 100), 32)
	warningLabel.Text = "⚠️ 💾 Not saving. Try rejoining."
	warningLabel.TextColor3 = Color3.fromRGB(255, 130, 130)
	local function updateWarning()
		warningLabel.Visible = player:GetAttribute("NotSaving") == true
	end
	player:GetAttributeChangedSignal("NotSaving"):Connect(updateWarning)
	updateWarning()

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		hintLabel.Visible = character ~= nil and character:GetAttribute("PullUpStart") ~= nil
	end)

	local leaderstats = player:WaitForChild("leaderstats")
	local strength = leaderstats:WaitForChild("Strength") :: IntValue
	local wins = leaderstats:WaitForChild("Wins") :: IntValue
	local function update()
		statsLabel.Text = `💪 {formatNumber(strength.Value)}     🏆 {formatNumber(wins.Value)}`
	end
	strength.Changed:Connect(update)
	wins.Changed:Connect(update)
	update()
end

return HudController
