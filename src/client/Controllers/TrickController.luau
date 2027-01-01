-- Shows buttons for the tricks allowed on the current gym floor, and animates everyone's tricks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local Sections = require(Shared:WaitForChild("Config"):WaitForChild("Sections"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local performTrick = Shared:WaitForChild("Remotes"):WaitForChild("PerformTrick") :: RemoteEvent

local NUMBER_KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
	Enum.KeyCode.Nine,
}

local TrickController = {}

local tricksById: { [string]: Tricks.Trick } = {}
for _, trick in Tricks do
	tricksById[trick.Id] = trick
end

local function animate(character: Model)
	local startTime = character:GetAttribute("TrickStart")
	local from = character:GetAttribute("TrickFrom")
	local to = character:GetAttribute("TrickTo")
	local trick = tricksById[character:GetAttribute("TrickId") or ""]
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (startTime and from and to and trick and root and root:IsA("BasePart")) then
		return
	end

	local progress = math.clamp((Workspace:GetServerTimeNow() - startTime) / trick.Seconds, 0, 1)
	local height = 4 * trick.Height * progress * (1 - progress)
	local turn = trick.Turn * progress * 2 * math.pi
	root.CFrame = (from:Lerp(to, progress) + Vector3.yAxis * height)
		* CFrame.Angles(turn.X, turn.Y, turn.Z)
end

local function addCorner(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = parent
end

local function createGui(parent: Instance): (TextLabel, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "TrickGui"
	gui.ResetOnSpawn = false

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 60)
	title.Size = UDim2.fromOffset(340, 32)
	title.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	title.BackgroundTransparency = 0.25
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 16
	title.Visible = false
	addCorner(title)
	title.Parent = gui

	local bar = Instance.new("Frame")
	bar.Name = "TrickBar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -20)
	bar.Size = UDim2.new(0.8, 0, 0, 250)
	bar.BackgroundTransparency = 1

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(150, 56)
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	bar.Parent = gui
	gui.Parent = parent
	return title, bar
end

local function createButton(parent: Instance, index: number, text: string): TextButton
	local button = Instance.new("TextButton")
	button.LayoutOrder = index
	button.BackgroundColor3 = Color3.fromRGB(40, 110, 220)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Text = text
	addCorner(button)
	button.Parent = parent
	return button
end

function TrickController.start()
	local player = Players.LocalPlayer

	RunService.PreAnimation:Connect(function()
		for _, otherPlayer in Players:GetPlayers() do
			if otherPlayer.Character then
				animate(otherPlayer.Character)
			end
		end
	end)

	local leaderstats = player:WaitForChild("leaderstats")
	local strength = leaderstats:WaitForChild("Strength") :: IntValue
	local title, bar = createGui(player:WaitForChild("PlayerGui"))

	local currentFloor: BasePart? = nil
	local available: { Tricks.Trick } = {} -- tricks shown on the buttons, in order

	-- Shows the current section's tricks, if the player is strong enough for it.
	local function refresh()
		for _, child in bar:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		available = {}

		local sectionNumber = currentFloor and TrickFloor.getSection(currentFloor)
		local section = sectionNumber and Sections.List[sectionNumber]
		title.Visible = section ~= nil
		if not section then
			return
		end
		if strength.Value < section.StrengthRequired then
			title.Text = `{section.Name}: needs {section.StrengthRequired} strength`
			return
		end
		title.Text = `{section.Name} section`

		for _, trick in Tricks do
			if trick.Section ~= sectionNumber then
				continue
			end
			table.insert(available, trick)
			local index = #available
			local detail = `+{trick.Coins} {if trick.Coins == 1 then "coin" else "coins"}`
			if not Skills.isMastered(player, trick) then
				detail ..= ` ({Skills.getProgress(player, trick)}/{trick.RepsToMaster})`
			end
			local button = createButton(bar, index, `{index}. {trick.Name}\n{detail}`)
			button.Activated:Connect(function()
				performTrick:FireServer(trick.Id)
			end)
		end
	end

	player.AttributeChanged:Connect(refresh)
	strength.Changed:Connect(refresh)

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local floor = if root and root:IsA("BasePart") then TrickFloor.find(root.Position) else nil
		if floor ~= currentFloor then
			currentFloor = floor
			refresh()
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		local index = table.find(NUMBER_KEYS, input.KeyCode)
		local trick = index and available[index]
		if trick and not gameProcessed then
			performTrick:FireServer(trick.Id)
		end
	end)
end

return TrickController
