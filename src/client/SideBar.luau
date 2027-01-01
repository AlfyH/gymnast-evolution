-- The right edge of the screen: badges for totals, with a row of picture buttons underneath.
-- A tab beside the top badge slides it all out of the way and back again.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local EDGE = 12 -- from the side of the screen
-- The top of it is clear of the player list above, and leaves room for the jump button below.
local TOP = UDim.new(0.47, -90)
local SMALL_TOP = UDim.new(0, 8) -- on phones, where the jump button is nearer and the list is hidden
local SMALL_HEIGHT = 500
local GAP = 8
local BADGE_SIZE = Vector2.new(128, 36)
local BUTTON_SIZE = 50
local TAB_SIZE = Vector2.new(44, 36)
local SLIDE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local SideBar = {}

local function createList(name: string, direction: Enum.FillDirection): Frame
	local list = Instance.new("Frame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.AutomaticSize = Enum.AutomaticSize.XY
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = direction
	layout.Padding = UDim.new(0, GAP)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return list
end

local gui = Instance.new("ScreenGui")
gui.Name = "SideBar"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local bar = createList("Bar", Enum.FillDirection.Vertical)
bar.AnchorPoint = Vector2.new(1, 0)
bar.Parent = gui
local buttons = createList("Buttons", Enum.FillDirection.Horizontal)
buttons.LayoutOrder = 100 -- below the badges
buttons.Parent = bar

local tab = Instance.new("TextButton")
tab.Name = "DrawerTab"
tab.AnchorPoint = Vector2.new(1, 0)
tab.Size = UDim2.fromOffset(TAB_SIZE.X, TAB_SIZE.Y)
tab.BackgroundColor3 = Theme.PANEL
tab.BackgroundTransparency = 0.15
tab.TextColor3 = Theme.TEXT
tab.Font = Theme.FONT
tab.TextSize = 26
Theme.addCorner(tab, 12)
Theme.addOutline(tab, 2)
tab.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local isOpen = true
local width = 0 -- of the bar, in pixels

local function getPositions(): (UDim2, UDim2)
	local top = if gui.AbsoluteSize.Y < SMALL_HEIGHT then SMALL_TOP else TOP
	local edge = UDim.new(1, -EDGE)
	if isOpen then
		return UDim2.new(edge, top), UDim2.new(edge - UDim.new(0, BADGE_SIZE.X + GAP), top)
	end
	return UDim2.new(UDim.new(1, width + EDGE), top), UDim2.new(edge, top)
end

-- Puts everything in place, without sliding.
local function place()
	if isOpen then
		width = bar.AbsoluteSize.X
	end
	bar.Position, tab.Position = getPositions()
end
bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
tab.Text = ">"
SideBar.bar = bar -- for placing other things beside it

tab.Activated:Connect(function()
	isOpen = not isOpen
	tab.Text = if isOpen then ">" else "<"
	bar.Visible = true
	local barPosition, tabPosition = getPositions()
	local slide = TweenService:Create(bar, SLIDE, { Position = barPosition })
	slide.Completed:Connect(function()
		-- Hidden too, as phones with a notch have room to see past the edge.
		bar.Visible = isOpen
	end)
	slide:Play()
	TweenService:Create(tab, SLIDE, { Position = tabPosition }):Play()
end)

-- Lower orders are nearer the top. Returns a function that changes the badge's text, and the badge.
function SideBar.addBadge(
	icon: string,
	color: Color3,
	order: number
): ((string, boolean) -> (), Frame)
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.LayoutOrder = order
	badge.Size = UDim2.fromOffset(BADGE_SIZE.X, BADGE_SIZE.Y)
	badge.BackgroundColor3 = Theme.PANEL
	badge.BackgroundTransparency = 0.15
	Theme.addCorner(badge)
	Theme.addOutline(badge, 2)

	local picture = Instance.new("TextLabel")
	picture.Name = "Icon"
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromOffset(BADGE_SIZE.Y / 2, BADGE_SIZE.Y / 2)
	picture.Size = UDim2.fromOffset(BADGE_SIZE.Y, BADGE_SIZE.Y)
	picture.BackgroundColor3 = color
	picture.TextSize = 21
	picture.Text = icon
	Theme.addCorner(picture)
	picture.Parent = badge

	local amount = Instance.new("TextLabel")
	amount.Name = "Amount"
	amount.Position = UDim2.fromOffset(BADGE_SIZE.Y + GAP, 0)
	amount.Size = UDim2.new(1, -BADGE_SIZE.Y - GAP * 2, 1, 0)
	amount.BackgroundTransparency = 1
	amount.TextColor3 = Theme.TEXT
	amount.Font = Theme.FONT
	amount.TextSize = 21
	amount.TextXAlignment = Enum.TextXAlignment.Left
	amount.Parent = badge
	badge.Parent = bar

	local function setText(text: string, grew: boolean)
		amount.Text = text
		if grew then
			Theme.pop(picture, 1.35)
		end
	end
	return setText, badge
end

-- Lower orders are further left.
function SideBar.addButton(icon: string, color: Color3, order: number): TextButton
	local button = Instance.new("TextButton")
	button.LayoutOrder = order
	button.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
	button.BackgroundColor3 = color
	button.TextSize = 27
	button.Text = icon
	Theme.addCorner(button)
	Theme.addOutline(button, 2)
	button.Parent = buttons
	return button
end

return SideBar
