-- The candy look shared by everything on the screen: colors, font and the parts made from them.
local TweenService = game:GetService("TweenService")

local Theme = {
	FONT = Enum.Font.FredokaOne,
	PANEL = Color3.fromRGB(74, 42, 98), -- grape
	ROW = Color3.fromRGB(104, 64, 134),
	PINK = Color3.fromRGB(240, 88, 158),
	BLUE = Color3.fromRGB(66, 150, 240),
	GREEN = Color3.fromRGB(60, 185, 105),
	YELLOW = Color3.fromRGB(255, 205, 60),
	GREY = Color3.fromRGB(128, 104, 148),
	OUTLINE = Color3.fromRGB(255, 205, 228),
	TEXT = Color3.new(1, 1, 1),
}

local POP_SECONDS = 0.25

-- Without a radius, the ends are fully round.
function Theme.addCorner(parent: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if radius then UDim.new(0, radius) else UDim.new(1, 0)
	corner.Parent = parent
end

function Theme.addOutline(parent: Instance, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- around the shape, not its text
	stroke.Color = Theme.OUTLINE
	stroke.Thickness = thickness
	stroke.Parent = parent
end

-- Grows something to full size with a little bounce.
function Theme.pop(target: GuiObject, from: number)
	local scale = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = target
	local info = TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(scale, info, { Scale = 1 }):Play()
end

-- A rounded strip at the top of the screen that is as wide as its text.
function Theme.createBanner(
	parent: Instance,
	name: string,
	top: number,
	textSize: number
): TextLabel
	local banner = Instance.new("TextLabel")
	banner.Name = name
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, top)
	banner.Size = UDim2.fromOffset(0, textSize * 1.75)
	banner.AutomaticSize = Enum.AutomaticSize.X
	banner.BackgroundColor3 = Theme.PANEL
	banner.BackgroundTransparency = 0.15
	banner.TextColor3 = Theme.TEXT
	banner.Font = Theme.FONT
	banner.TextSize = textSize
	Theme.addCorner(banner)
	Theme.addOutline(banner, 2)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = banner
	banner.Parent = parent
	return banner
end

return Theme
