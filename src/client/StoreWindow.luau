-- A store window for upgrades bought in order with wins. It opens from the prompt on a shop's
-- counter: a part with the store's tag, holding a ProximityPrompt named "TalkPrompt".
-- The server checks every purchase.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local formatNumber = require(Shared:WaitForChild("formatNumber"))
local rainbow = require(Shared:WaitForChild("rainbow"))
local Speech = require(script.Parent:WaitForChild("Speech"))

local CLOSE_DISTANCE = 18 -- walking further than this from the counter closes the window
local PANEL_COLOR = Color3.fromRGB(30, 30, 45)
local ROW_COLOR = Color3.fromRGB(48, 48, 68)
local GREEN = Color3.fromRGB(50, 170, 95)
local BLUE = Color3.fromRGB(60, 130, 230)
local GREY = Color3.fromRGB(85, 85, 105)

export type Item = {
	name: string,
	icon: string,
	detail: string,
	cost: number,
	color: Color3,
	accent: Color3,
	rainbow: boolean?,
}

export type Store = {
	player: Player,
	title: string,
	keeper: string, -- the shopkeeper's name
	tag: string,
	items: { Item },
	ownedAttribute: string, -- player attribute holding the last item bought
	-- Player attribute holding the item in use, if players can switch between them. Otherwise
	-- the last one bought is always in use.
	inUseAttribute: string?,
	allOwnedSpeech: string,
	onChoose: (number) -> (), -- to buy or use an item, or 0 to use none
}

local StoreWindow = {}

local function addCorner(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
end

local function setUpText(label: TextLabel | TextButton, parent: Instance, textSize: number)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize
	label.Parent = parent
end

local function createLabel(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	textSize: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	setUpText(label, parent, textSize)
	return label
end

local function createButton(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	color: Color3
): TextButton
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = color
	addCorner(button)
	setUpText(button, parent, 14)
	return button
end

-- Returns the window, what the shopkeeper is saying, and the list for the items.
local function createWindow(gui: ScreenGui, titleText: string): (Frame, TextLabel, ScrollingFrame)
	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.85, 0.85)
	window.BackgroundColor3 = PANEL_COLOR
	window.Active = true -- stops taps going through to the game
	window.Visible = false
	addCorner(window)
	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(480, 560)
	maxSize.Parent = window

	createLabel(window, UDim2.fromOffset(16, 8), UDim2.new(1, -80, 0, 30), 21).Text = titleText
	local speech = createLabel(window, UDim2.fromOffset(16, 38), UDim2.new(1, -32, 0, 36), 14)
	speech.TextColor3 = Color3.fromRGB(255, 190, 220)

	local closeButton = createButton(window, UDim2.new(1, -8, 0, 8), UDim2.fromOffset(40, 32), GREY)
	closeButton.Text = "❌"
	closeButton.Modal = true -- frees the mouse in first person
	closeButton.Activated:Connect(function()
		window.Visible = false
	end)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 80)
	list.Size = UDim2.new(1, -24, 1, -92)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = window

	window.Parent = gui
	return window, speech, list
end

-- Creates one item's row. Returns its button, and a bar that fills up as the player saves for it.
local function createRow(list: Instance, tier: number, item: Item): (TextButton, Frame)
	local row = Instance.new("Frame")
	row.Name = item.name
	row.LayoutOrder = tier
	row.Size = UDim2.new(1, -10, 0, 70)
	row.BackgroundColor3 = ROW_COLOR
	addCorner(row)

	local swatch = Instance.new("Frame")
	swatch.Position = UDim2.fromOffset(8, 9)
	swatch.Size = UDim2.fromOffset(52, 52)
	swatch.BackgroundColor3 = Color3.new(1, 1, 1)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = swatch
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 45
	gradient.Color = if item.rainbow then rainbow else ColorSequence.new(item.color, item.accent)
	gradient.Parent = swatch
	swatch.Parent = row

	-- Tapping the picture reads the name aloud.
	local picture = Instance.new("TextButton")
	picture.Position = swatch.Position
	picture.Size = swatch.Size
	picture.BackgroundTransparency = 1
	picture.TextSize = 32
	picture.Text = item.icon
	picture.ZIndex = 2
	picture.Activated:Connect(function()
		Speech.say(item.name)
	end)
	picture.Parent = row

	createLabel(row, UDim2.fromOffset(70, 44), UDim2.new(1, -218, 0, 20), 13).Text = item.name
	local detail = createLabel(row, UDim2.fromOffset(70, 8), UDim2.new(1, -218, 0, 36), 24)
	detail.TextScaled = true
	detail.Text = item.detail
	detail.TextColor3 = Color3.fromRGB(255, 215, 60)

	local button = createButton(row, UDim2.new(1, -10, 0, 12), UDim2.fromOffset(128, 40), GREY)
	row.Parent = list
	button.TextSize = 20

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0)
	track.Position = UDim2.new(1, -10, 0, 57)
	track.Size = UDim2.fromOffset(128, 8)
	track.BackgroundColor3 = PANEL_COLOR
	addCorner(track)
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
	fill.Size = UDim2.fromScale(0, 1)
	addCorner(fill)
	fill.Parent = track
	track.Parent = row
	return button, fill
end

function StoreWindow.create(store: Store)
	local player = store.player
	local wins = player:WaitForChild("leaderstats"):WaitForChild("Wins") :: IntValue

	local gui = Instance.new("ScreenGui")
	gui.Name = store.tag
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local window, speech, list = createWindow(gui, store.title)

	local function getOwned(): number
		return (player:GetAttribute(store.ownedAttribute) :: number?) or 0
	end
	local function getInUse(): number
		return (player:GetAttribute(store.inUseAttribute or store.ownedAttribute) :: number?) or 0
	end

	local buttons = {}
	local fills = {}
	local tracks = {}
	for tier, item in store.items do
		local button, fill = createRow(list, tier, item)
		fills[tier] = fill
		tracks[tier] = fill.Parent :: Frame
		button.Activated:Connect(function()
			local owned = getOwned()
			if tier == owned + 1 and wins.Value >= item.cost then
				store.onChoose(tier)
			elseif tier <= owned and store.inUseAttribute then
				store.onChoose(if tier == getInUse() then 0 else tier)
			end
		end)
		buttons[tier] = button
	end

	local function refresh()
		local owned = getOwned()
		local inUse = getInUse()
		for tier, button in buttons do
			local cost = store.items[tier].cost
			local canBuy = tier == owned + 1 and wins.Value >= cost
			local canUse = tier <= owned and store.inUseAttribute ~= nil
			if tier == inUse then
				button.Text = "✅"
			elseif tier <= owned then
				button.Text = if canUse then "👆" else "✔️"
			elseif tier == owned + 1 then
				button.Text = `🏆 {formatNumber(cost)}`
			else
				button.Text = `🔒 {formatNumber(cost)}`
			end
			button.BackgroundColor3 = if canBuy
				then GREEN
				elseif canUse and tier ~= inUse then BLUE
				else GREY
			button.AutoButtonColor = canBuy or canUse
			tracks[tier].Visible = tier == owned + 1
			fills[tier].Size = UDim2.fromScale(math.clamp(wins.Value / cost, 0, 1), 1)
		end

		local nextItem = store.items[owned + 1]
		if not nextItem then
			speech.Text = store.allOwnedSpeech
		elseif wins.Value >= nextItem.cost then
			speech.Text = `You can get {nextItem.name}! Press the green button!`
		else
			speech.Text = `Win some more trophies to get {nextItem.name}!`
		end
	end
	player:GetAttributeChangedSignal(store.ownedAttribute):Connect(refresh)
	if store.inUseAttribute then
		player:GetAttributeChangedSignal(store.inUseAttribute):Connect(refresh)
	end
	wins.Changed:Connect(refresh)
	refresh()

	local counter: BasePart? = nil
	local function setUpCounter(part: Instance)
		local prompt = part:WaitForChild("TalkPrompt") :: ProximityPrompt
		prompt.Triggered:Connect(function()
			counter = part :: BasePart
			window.Visible = true
			Speech.say(`Hi, I'm {store.keeper}! {speech.Text}`)
		end)
	end
	CollectionService:GetInstanceAddedSignal(store.tag):Connect(setUpCounter)
	for _, part in CollectionService:GetTagged(store.tag) do
		task.spawn(setUpCounter, part)
	end

	RunService.Heartbeat:Connect(function()
		if
			window.Visible
			and counter
			and player:DistanceFromCharacter(counter.Position) > CLOSE_DISTANCE
		then
			window.Visible = false
		end
	end)
end

return StoreWindow
