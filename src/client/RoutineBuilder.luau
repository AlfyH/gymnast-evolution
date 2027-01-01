-- The routine builder: a panel with a block for every skill. Tapping blocks turns them on or off,
-- numbered in the order they were tapped, and the Run button does them back to back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))

local PINK = Color3.fromRGB(235, 80, 150)
local BLUE = Color3.fromRGB(60, 130, 230)
local GREEN = Color3.fromRGB(50, 170, 95)
local GREY = Color3.fromRGB(85, 85, 105)
local LOCKED = Color3.fromRGB(50, 50, 66)
local COLUMNS = 5
local GAP = 8

local RoutineBuilder = {}

local function addCorner(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
end

local function createButton(parent: Instance, text: string, color: Color3): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = color
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextScaled = true
	button.Text = text
	addCorner(button)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 26
	limit.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = button
	button.Parent = parent
	return button
end

local function createPanel(gui: ScreenGui): (Frame, TextLabel, Frame)
	local panel = Instance.new("Frame")
	panel.Name = "RoutinePanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.55)
	panel.Size = UDim2.fromScale(0.85, 0.8)
	panel.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	panel.Active = true -- stops taps going through to the game
	panel.Visible = false
	panel.ZIndex = 5
	addCorner(panel)
	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(660, 330)
	maxSize.Parent = panel

	local heading = Instance.new("TextLabel")
	heading.Position = UDim2.fromOffset(14, 8)
	heading.Size = UDim2.new(1, -70, 0, 32)
	heading.BackgroundTransparency = 1
	heading.TextColor3 = Color3.new(1, 1, 1)
	heading.Font = Enum.Font.GothamBold
	heading.TextSize = 22
	heading.TextTruncate = Enum.TextTruncate.AtEnd
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Parent = panel

	local blocks = Instance.new("Frame")
	blocks.Name = "Blocks"
	blocks.Position = UDim2.fromOffset(12, 46)
	blocks.Size = UDim2.new(1, -24, 1, -106)
	blocks.BackgroundTransparency = 1
	local rows = math.ceil(#Tricks / COLUMNS)
	local grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(GAP, GAP)
	grid.CellSize = UDim2.new(1 / COLUMNS, -GAP, 1 / rows, -GAP)
	grid.FillDirectionMaxCells = COLUMNS
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = blocks
	blocks.Parent = panel

	panel.Parent = gui
	return panel, heading, blocks
end

-- onRun is called with the trick Ids, in order.
function RoutineBuilder.create(
	gui: ScreenGui,
	player: Player,
	onOpen: () -> (),
	onRun: ({ string }) -> ()
)
	local routine: { string } = {} -- trick Ids, in order

	local openButton = createButton(gui, "▶️ 🤸🐬", PINK)
	openButton.Position = UDim2.new(0, 12, 0.35, 52) -- under the Skills button
	openButton.Size = UDim2.fromOffset(84, 44)

	local panel, heading, blocks = createPanel(gui)

	local closeButton = createButton(panel, "❌", GREY)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -8, 0, 8)
	closeButton.Size = UDim2.fromOffset(36, 32)

	local clearButton = createButton(panel, "🗑️", GREY)
	clearButton.AnchorPoint = Vector2.new(0, 1)
	clearButton.Position = UDim2.new(0, 12, 1, -10)
	clearButton.Size = UDim2.new(0.3, -12, 0, 40)

	local runButton = createButton(panel, "▶️", GREEN)
	runButton.AnchorPoint = Vector2.new(1, 1)
	runButton.Position = UDim2.new(1, -12, 1, -10)
	runButton.Size = UDim2.new(0.7, -18, 0, 40)

	local trickButtons: { [string]: TextButton } = {}

	local function refresh()
		for _, trick in Tricks do
			local button = trickButtons[trick.Id]
			local place = table.find(routine, trick.Id)
			if not Skills.isLearnt(player, trick.Id) then
				button.Text = `🔒\n{trick.Icon}`
				button.BackgroundColor3 = LOCKED
			elseif place then
				button.Text = `{trick.Icon}\n{place}`
				button.BackgroundColor3 = PINK
			else
				button.Text = trick.Icon
				button.BackgroundColor3 = BLUE
			end
			button.TextTransparency = if Skills.isLearnt(player, trick.Id) then 0 else 0.4
		end
		local icons = {}
		for _, trick in Tricks do
			local place = table.find(routine, trick.Id)
			if place then
				icons[place] = trick.Icon
			end
		end
		heading.Text = if #routine > 0
			then table.concat(icons, "➡️")
			else "👆 1️⃣ 2️⃣ 3️⃣"
		runButton.BackgroundColor3 = if #routine > 0 then GREEN else GREY
	end

	for index, trick in Tricks do
		local button = createButton(blocks, trick.Icon, BLUE)
		button.LayoutOrder = index
		button.TextWrapped = true
		button.Activated:Connect(function()
			if not Skills.isLearnt(player, trick.Id) then
				return
			end
			local place = table.find(routine, trick.Id)
			if place then
				table.remove(routine, place)
			elseif #routine < Skills.MAX_ROUTINE then
				table.insert(routine, trick.Id)
			end
			refresh()
		end)
		trickButtons[trick.Id] = button
	end

	-- Start with the last routine they ran.
	local saved = (player:GetAttribute("Routine") :: string?) or ""
	for _, trickId in saved:split(",") do
		local isNew = trickButtons[trickId] ~= nil and not table.find(routine, trickId)
		if isNew and Skills.isLearnt(player, trickId) then
			table.insert(routine, trickId)
		end
	end
	refresh()

	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 6) == "Skill_" then
			refresh()
		end
	end)
	openButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			onOpen()
		end
	end)
	closeButton.Activated:Connect(function()
		panel.Visible = false
	end)
	clearButton.Activated:Connect(function()
		routine = {}
		refresh()
	end)
	runButton.Activated:Connect(function()
		if #routine > 0 then
			panel.Visible = false
			onRun(table.clone(routine))
		end
	end)

	return {
		isOpen = function(): boolean
			return panel.Visible
		end,
	}
end

return RoutineBuilder
