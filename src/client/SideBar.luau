-- The left edge of the screen: badges for totals, with a row of picture buttons underneath.
local Players = game:GetService("Players")

local Theme = require(script.Parent:WaitForChild("Theme"))

local EDGE = 12 -- from the side of the screen
local MIDDLE = 0.47 -- how far down; clear of the chat above and the thumbstick below
local GAP = 8
local BADGE_SIZE = Vector2.new(128, 36)
local BUTTON_SIZE = 50

local SideBar = {}

local function createList(name: string, direction: Enum.FillDirection): Frame
	local list = Instance.new("Frame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.AutomaticSize = Enum.AutomaticSize.XY
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = direction
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return list
end

local gui = Instance.new("ScreenGui")
gui.Name = "SideBar"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local bar = createList("Bar", Enum.FillDirection.Vertical)
bar.AnchorPoint = Vector2.new(0, 0.5)
bar.Position = UDim2.new(0, EDGE, MIDDLE, 0)
bar.Parent = gui
local buttons = createList("Buttons", Enum.FillDirection.Horizontal)
buttons.LayoutOrder = 100 -- below the badges
buttons.Parent = bar
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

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
