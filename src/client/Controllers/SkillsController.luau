-- Skills index: a panel listing every skill with its counter, and a message when one is learnt.
-- Learnt skills show what to swipe instead of the counter.
-- Opened with the Skills button or the K key.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Tricks = require(Config:WaitForChild("Tricks"))
local Gestures = require(Shared:WaitForChild("Gestures"))
local Skills = require(Shared:WaitForChild("Skills"))
local skillLearnt = Shared:WaitForChild("Remotes"):WaitForChild("SkillLearnt") :: RemoteEvent

local SideBar = require(script.Parent.Parent:WaitForChild("SideBar"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local TrickFigure = require(script.Parent.Parent:WaitForChild("TrickFigure"))
local stars = require(script.Parent.Parent:WaitForChild("stars"))

local TOGGLE_KEY = Enum.KeyCode.K
local MESSAGE_SECONDS = 5

local SkillsController = {}

local function createText(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	textSize: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.TextColor3 = Theme.TEXT
	label.Font = Theme.FONT
	label.TextSize = textSize
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function createPanel(gui: ScreenGui): (Frame, ScrollingFrame, TextButton)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.85, 0.8)
	panel.BackgroundColor3 = Theme.PANEL
	panel.Active = true -- stops taps going through to the game
	panel.Visible = false
	Theme.addCorner(panel, 18)
	Theme.addOutline(panel, 4)

	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(460, 560)
	maxSize.Parent = panel

	local title = createText(panel, UDim2.fromOffset(16, 8), UDim2.new(1, -80, 0, 36), 22)
	title.Text = "⭐ Skills"

	local closeButton = Instance.new("TextButton")
	closeButton.BackgroundColor3 = Theme.PINK
	closeButton.TextSize = 18
	closeButton.Text = "❌"
	Theme.addCorner(closeButton)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -8, 0, 8)
	closeButton.Size = UDim2.fromOffset(38, 38)
	closeButton.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(12, 52)
	list.Size = UDim2.new(1, -24, 1, -64)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	panel.Parent = gui
	return panel, list, closeButton
end

local function getSwipes(trick: Tricks.Trick): string
	local icons = {}
	for index, gesture in trick.Gestures do
		icons[index] = Gestures.ICONS[gesture]
	end
	return table.concat(icons, " ")
end

-- Creates one skill's row and returns a function that updates it.
local function createRow(list: Instance, index: number, trick: Tricks.Trick): () -> ()
	local row = Instance.new("Frame")
	row.Name = trick.Id
	row.LayoutOrder = index
	row.Size = UDim2.new(1, -10, 0, 82)
	row.BackgroundColor3 = Theme.ROW
	Theme.addCorner(row, 14)

	local name = createText(row, UDim2.fromOffset(92, 8), UDim2.new(1, -140, 0, 28), 16)
	name.Text = `{trick.Icon} {trick.Name}`
	TrickFigure.create(row, trick.Id).frame.Size = UDim2.fromOffset(82, 82)

	local status = createText(row, UDim2.new(1, -48, 0, 8), UDim2.fromOffset(38, 28), 24)
	status.TextXAlignment = Enum.TextXAlignment.Right

	local progress = createText(row, UDim2.fromOffset(92, 44), UDim2.new(1, -104, 0, 26), 20)
	progress.TextScaled = true
	row.Parent = list

	return function()
		local reps = Skills.getReps(Players.LocalPlayer, trick.Id)
		local isLearnt = Skills.isLearnt(Players.LocalPlayer, trick.Id)
		progress.Text = if isLearnt then getSwipes(trick) else stars(reps, Skills.REPS_TO_LEARN)
		status.Text = if isLearnt then "✅" else ""
	end
end

local function showLearntMessage(gui: ScreenGui, trick: Tricks.Trick)
	local message = createText(gui, UDim2.fromScale(0.5, 0.22), UDim2.fromScale(0.7, 0.2), 48)
	message.AnchorPoint = Vector2.new(0.5, 0)
	message.TextXAlignment = Enum.TextXAlignment.Center
	message.TextColor3 = Color3.fromRGB(255, 225, 90)
	message.TextStrokeTransparency = 0
	message.TextWrapped = true
	message.Text = `🎉 {trick.Icon} 🎉\n{trick.Name}!`
	task.delay(MESSAGE_SECONDS, function()
		message:Destroy()
	end)
	Theme.pop(message, 0.3)
end

function SkillsController.start()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "SkillsGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10 -- above the trick buttons
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local openButton = SideBar.addButton("⭐", Theme.PINK, 1)

	local panel, list, closeButton = createPanel(gui)
	local updates = {}
	for index, trick in Tricks do
		updates[index] = createRow(list, index, trick)
	end

	local function updateAll()
		for _, update in updates do
			update()
		end
	end
	player.AttributeChanged:Connect(updateAll)
	updateAll()

	skillLearnt.OnClientEvent:Connect(function(learner: Player, trickId: string)
		for _, trick in Tricks do
			if learner == player and trick.Id == trickId then
				showLearntMessage(gui, trick)
			end
		end
	end)

	local function toggle()
		panel.Visible = not panel.Visible
		if panel.Visible then
			Theme.pop(panel, 0.85)
		end
	end
	openButton.Activated:Connect(toggle)
	closeButton.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if input.KeyCode == TOGGLE_KEY and not gameProcessed then
			toggle()
		end
	end)
end

return SkillsController
