-- Text that floats up from a point in the world and fades away. Only this player sees it.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent:WaitForChild("Theme"))

local SECONDS = 1.5
local RISE = 3.5 -- studs

-- The size is the height of the text in studs.
local function popUp(position: Vector3, text: string, color: Color3, size: number)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = Workspace.Terrain
	Debris:AddItem(anchor, SECONDS + 0.1)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size * 3, size)
	gui.MaxDistance = 80
	gui.AlwaysOnTop = true

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Font = Theme.FONT
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
	gui.Parent = anchor

	local rise = TweenInfo.new(SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, rise, { StudsOffsetWorldSpace = Vector3.yAxis * RISE }):Play()
	local fade = TweenInfo.new(SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

return popUp
