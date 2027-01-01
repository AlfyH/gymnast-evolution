-- A hint at the bottom of the screen for how to start a skill: a tapping hand on touch screens, or the
-- E key being held down on a computer, then a few words. It has no box, so that it doesn't look like a
-- button, and presses on it go through to the world.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local DARK = Color3.fromRGB(110, 35, 80) -- reads well over anything
local KEY_COLOR = Color3.fromRGB(255, 240, 228)
local ICON_WIDTH = 48

local ActionHint = {}

function ActionHint.isTouchOnly(): boolean
	return UserInputService.TouchEnabled
		and not UserInputService.MouseEnabled
		and not UserInputService.KeyboardEnabled
end

local function createLabel(name: string, text: string, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Theme.FONT
	label.TextSize = textSize
	label.TextColor3 = Theme.TEXT
	label.Text = text
	return label
end

local function createHand(): TextLabel
	local hand = createLabel("Hand", "👆", 36)
	hand.Size = UDim2.fromOffset(44, 40)
	local tap = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(hand, tap, { Position = UDim2.fromOffset(0, 10) }):Play()
	return hand
end

-- Goes down, stays down for a while as if held, then comes back up.
local function createKey(): TextLabel
	local key = createLabel("Key", "E", 24)
	key.Size = UDim2.fromOffset(38, 38)
	key.BackgroundTransparency = 0
	key.BackgroundColor3 = KEY_COLOR
	key.TextColor3 = DARK
	Theme.addCorner(key, 8)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = DARK
	edge.Thickness = 2.5
	edge.Parent = key
	local press = TweenInfo.new(0.9, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, -1, true)
	TweenService:Create(key, press, { Position = UDim2.fromOffset(0, 8) }):Play()
	return key
end

-- Starts hidden. Set Visible to show it.
function ActionHint.create(gui: Instance, touchWords: string, keyWords: string): Frame
	local hint = Instance.new("Frame")
	hint.Name = "ActionHint"
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -18)
	hint.Size = UDim2.fromOffset(0, 48)
	hint.AutomaticSize = Enum.AutomaticSize.X
	hint.BackgroundTransparency = 1
	hint.Visible = false

	local hand, key = createHand(), createKey()
	hand.Parent = hint
	key.Parent = hint

	local words = createLabel("Words", "", 26)
	words.Position = UDim2.fromOffset(ICON_WIDTH, 0)
	words.Size = UDim2.fromOffset(0, 48)
	words.AutomaticSize = Enum.AutomaticSize.X
	words.Parent = hint
	local outline = Instance.new("UIStroke")
	outline.Color = DARK
	outline.Thickness = 2.5
	outline.Parent = words

	-- A keyboard or mouse may be connected, or noticed, after the game starts.
	local function refresh()
		local isTouchOnly = ActionHint.isTouchOnly()
		hand.Visible = isTouchOnly
		key.Visible = not isTouchOnly
		words.Text = if isTouchOnly then touchWords else keyWords
	end
	for _, property in { "TouchEnabled", "MouseEnabled", "KeyboardEnabled" } do
		UserInputService:GetPropertyChangedSignal(property):Connect(refresh)
	end
	refresh()

	hint.Parent = gui
	return hint
end

return ActionHint
