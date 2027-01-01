-- Skills index: a panel listing every skill with its counter, and a message when one is learnt.
-- Opened with the Skills button or the K key.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Sections = require(Config:WaitForChild("Sections"))
local Tricks = require(Config:WaitForChild("Tricks"))
local Skills = require(Shared:WaitForChild("Skills"))
local skillLearnt = Shared:WaitForChild("Remotes"):WaitForChild("SkillLearnt") :: RemoteEvent

local TOGGLE_KEY = Enum.KeyCode.K
local PANEL_COLOR = Color3.fromRGB(30, 30, 45)
local ROW_COLOR = Color3.fromRGB(48, 48, 68)
local TRACK_COLOR = Color3.fromRGB(25, 25, 35)
local PROGRESS_COLOR = Color3.fromRGB(60, 140, 255)
local LEARNT_COLOR = Color3.fromRGB(60, 190, 100)
local MESSAGE_SECONDS = 5

local SkillsController = {}

local function addCorner(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
end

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
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function createButton(parent: Instance, text: string): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = PROGRESS_COLOR
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.Text = text
	addCorner(button)
	button.Parent = parent
	return button
end

local function createPanel(gui: ScreenGui): (Frame, ScrollingFrame, TextButton)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.85, 0.8)
	panel.BackgroundColor3 = PANEL_COLOR
	panel.Active = true -- stops taps going through to the game
	panel.Visible = false
	addCorner(panel)

	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(460, 560)
	maxSize.Parent = panel

	local title = createText(panel, UDim2.fromOffset(16, 8), UDim2.new(1, -80, 0, 36), 22)
	title.Text = "Skills"

	local closeButton = createButton(panel, "X")
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -8, 0, 8)
	closeButton.Size = UDim2.fromOffset(40, 36)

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

-- Creates one skill's row and returns a function that updates it.
local function createRow(list: Instance, index: number, trick: Tricks.Trick): () -> ()
	local row = Instance.new("Frame")
	row.Name = trick.Id
	row.LayoutOrder = index
	row.Size = UDim2.new(1, -10, 0, 62)
	row.BackgroundColor3 = ROW_COLOR
	addCorner(row)

	local name = createText(row, UDim2.fromOffset(12, 6), UDim2.new(0.6, -12, 0, 26), 16)
	name.Text = trick.Name

	local status = createText(row, UDim2.new(0.6, 0, 0, 6), UDim2.new(0.4, -12, 0, 26), 14)
	status.TextXAlignment = Enum.TextXAlignment.Right

	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(12, 38)
	track.Size = UDim2.new(1, -24, 0, 14)
	track.BackgroundColor3 = TRACK_COLOR
	addCorner(track)
	track.Parent = row

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = PROGRESS_COLOR
	addCorner(fill)
	fill.Parent = track

	row.Parent = list

	local section = Sections.List[trick.Section]
	return function()
		local reps = math.min(Skills.getReps(Players.LocalPlayer, trick.Id), Skills.REPS_TO_LEARN)
		local learnt = Skills.isLearnt(Players.LocalPlayer, trick.Id)
		fill.Size = UDim2.fromScale(reps / Skills.REPS_TO_LEARN, 1)
		fill.Visible = reps > 0
		fill.BackgroundColor3 = if learnt then LEARNT_COLOR else PROGRESS_COLOR
		status.Text = if learnt then "Learnt" else `{section.Name}  {reps}/{Skills.REPS_TO_LEARN}`
	end
end

local function showLearntMessage(gui: ScreenGui, trickName: string)
	local message = createText(gui, UDim2.fromScale(0.5, 0.22), UDim2.fromScale(0.7, 0.14), 28)
	message.AnchorPoint = Vector2.new(0.5, 0)
	message.TextXAlignment = Enum.TextXAlignment.Center
	message.TextColor3 = Color3.fromRGB(255, 225, 90)
	message.TextStrokeTransparency = 0
	message.TextWrapped = true
	message.Text = `New skill: {trickName}!\nUse it on the freestyle mat in the lobby`
	task.delay(MESSAGE_SECONDS, function()
		message:Destroy()
	end)
end

function SkillsController.start()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "SkillsGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10 -- above the trick buttons
	gui.Parent = player:WaitForChild("PlayerGui")

	local openButton = createButton(gui, "Skills")
	openButton.Position = UDim2.new(0, 12, 0.35, 0)
	openButton.Size = UDim2.fromOffset(84, 44)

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
				showLearntMessage(gui, trick.Name)
			end
		end
	end)

	local function toggle()
		panel.Visible = not panel.Visible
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
