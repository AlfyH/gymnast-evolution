-- A wheel of skills to drag towards: each slice shows a skill's picture, and the middle acts out
-- the one being pointed at. This only draws it and works out which is being pointed at; FreestyleController handles the dragging.
local TweenService = game:GetService("TweenService")

local TrickFigure = require(script.Parent:WaitForChild("TrickFigure"))

local RADIUS = 190
local INNER_RADIUS = 56
local EDGE = 5 -- width of the rim and of the gaps between slices
local SPOKES = 180 -- roughly how many thin lines fill in the slices
local SCREEN_HEIGHT = 0.9 -- the most of the screen's height to fill
local OPEN_SECONDS = 0.08

local RIM_COLOR = Color3.fromRGB(255, 190, 220)
local SLICE_COLOR = Color3.fromRGB(48, 48, 68)
local PICKED_COLOR = Color3.fromRGB(235, 80, 150)
local HUB_COLOR = Color3.fromRGB(30, 30, 45)
local HUB_TEXT = "👆"

local SkillWheel = {}

export type Item = { id: string, name: string, icon: string }

export type Wheel = {
	-- Lights up the name in a direction from the middle, in pixels across and down.
	-- There is no limit on how far away it is, but very near the middle counts as none.
	pointTo: (Vector2) -> (),
	getPicked: () -> number?, -- position in the list
	center: Vector2,
	close: () -> (),
}

-- Angles are in degrees clockwise from the top. The first slice is centred there.
local function sliceCenter(index: number, count: number): number
	return (index - 1) * 360 / count
end

local function sliceAt(x: number, y: number, count: number): number
	local angle = math.deg(math.atan2(x, -y))
	return math.floor((angle / 360 * count + 0.5) % count) + 1
end

local function pointAt(angle: number, distance: number): UDim2
	local radians = math.rad(angle)
	return UDim2.new(0.5, math.sin(radians) * distance, 0.5, -math.cos(radians) * distance)
end

local function createCircle(parent: Instance, radius: number, color: Color3): Frame
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
	circle.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle
	circle.Parent = parent
	return circle
end

-- A line pointing outwards from the middle, between the hub and the rim.
local function createSpoke(parent: Instance, angle: number, width: number, color: Color3): Frame
	local outer = RADIUS - EDGE
	local spoke = Instance.new("Frame")
	spoke.AnchorPoint = Vector2.new(0.5, 0.5)
	spoke.Position = pointAt(angle, (INNER_RADIUS + outer) / 2)
	spoke.Size = UDim2.fromOffset(width, outer - INNER_RADIUS)
	spoke.Rotation = angle
	spoke.BorderSizePixel = 0
	spoke.BackgroundColor3 = color
	spoke.Parent = parent
	return spoke
end

local function createLabel(parent: Instance, text: string, width: number, height: number): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromOffset(width, height)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.ZIndex = 4
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 17
	limit.Parent = label
	label.Parent = parent
	return label
end

local function setMaxTextSize(label: TextLabel, size: number)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = size
	end
end

-- Draws the slices. Returns the lines that fill each one, so that they can change colour.
local function createSlices(parent: Instance, items: { Item }): { { Frame } }
	local count = #items
	local sliceAngle = 360 / count
	local perSlice = math.ceil(SPOKES / count)
	local spokeWidth = 2 * math.pi * RADIUS / (perSlice * count) + 1
	local labelRadius = (INNER_RADIUS + RADIUS) / 2 + 6
	local labelWidth = math.min(110, 2 * math.pi * labelRadius / count - 8)

	local slices = {}
	for index, item in items do
		local center = sliceCenter(index, count)
		local start = center - sliceAngle / 2
		local spokes = {}
		for spoke = 1, perSlice do
			local angle = start + (spoke - 0.5) * sliceAngle / perSlice
			spokes[spoke] = createSpoke(parent, angle, spokeWidth, SLICE_COLOR)
		end
		slices[index] = spokes

		if count > 1 then
			createSpoke(parent, start, EDGE, RIM_COLOR).ZIndex = 2
		end
		local middle = pointAt(center, labelRadius)
		local icon = createLabel(parent, item.icon, labelWidth, 44)
		icon.Position = middle - UDim2.fromOffset(0, 8)
		setMaxTextSize(icon, 40)
		local name = createLabel(parent, item.name, labelWidth, 22)
		name.Position = middle + UDim2.fromOffset(0, 24)
		setMaxTextSize(name, 11)
	end
	return slices
end

local function getScale(gui: ScreenGui): number
	return math.min(1, gui.AbsoluteSize.Y * SCREEN_HEIGHT / (RADIUS * 2))
end

-- Opens around a point on the screen, or as near to it as fits.
function SkillWheel.open(gui: ScreenGui, items: { Item }, position: Vector2): Wheel
	local fullScale = getScale(gui)
	local room = Vector2.one * RADIUS * fullScale
	local center = position:Max(room):Min((gui.AbsoluteSize - room):Max(room))

	local holder = Instance.new("Frame")
	holder.Name = "SkillWheel"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromOffset(center.X, center.Y)
	holder.Size = UDim2.fromOffset(RADIUS * 2, RADIUS * 2)
	holder.ZIndex = 3

	createCircle(holder, RADIUS, RIM_COLOR)
	local slices = createSlices(holder, items)
	createCircle(holder, INNER_RADIUS, HUB_COLOR).ZIndex = 3
	local hubLabel = createLabel(holder, HUB_TEXT, INNER_RADIUS * 1.7, 50)
	setMaxTextSize(hubLabel, 44)
	local figure = TrickFigure.create(holder)
	figure.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	figure.frame.Position = UDim2.fromScale(0.5, 0.5)
	figure.frame.Size = UDim2.fromOffset(INNER_RADIUS * 1.6, INNER_RADIUS * 1.6)
	figure.frame.ZIndex = 5

	local scale = Instance.new("UIScale")
	scale.Scale = fullScale * 0.8
	scale.Parent = holder
	holder.Parent = gui
	TweenService:Create(scale, TweenInfo.new(OPEN_SECONDS), { Scale = fullScale }):Play()

	local picked: number? = nil
	local function colorSlice(index: number?, color: Color3)
		for _, spoke in slices[index or 0] or {} do
			spoke.BackgroundColor3 = color
		end
	end

	return {
		pointTo = function(offset: Vector2)
			local index = if offset.Magnitude < INNER_RADIUS * fullScale
				then nil
				else sliceAt(offset.X, offset.Y, #items)
			if index ~= picked then
				colorSlice(picked, SLICE_COLOR)
				colorSlice(index, PICKED_COLOR)
				picked = index
				hubLabel.Visible = index == nil
				figure.setTrick(if index then items[index].id else nil)
			end
		end,
		getPicked = function(): number?
			return picked
		end,
		center = center,
		close = function()
			figure.destroy()
			holder:Destroy()
		end,
	}
end

return SkillWheel
