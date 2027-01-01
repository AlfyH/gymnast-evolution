-- Shows the local player's own pull-up bar level: the bar's looks, effects on every pull-up, the
-- upgrade stand with the next bar on display, and a celebration when they upgrade.
-- Only affects this player's view; the server checks every purchase and gives the strength.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Bars = require(Config:WaitForChild("Bars"))
local TrainingConfig = require(Config:WaitForChild("Training"))
local formatNumber = require(Shared:WaitForChild("formatNumber"))
local BarStyle = require(script.Parent.Parent:WaitForChild("BarStyle"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))

local BAR_TAG = "PullUpBar"
local STAND_TAG = "BarUpgrade"
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(110, 230, 130)
local RED = Color3.fromRGB(255, 120, 120)
local GOLD = Color3.fromRGB(255, 215, 60)
local DISPLAY_HEIGHT = 3.2 -- how far the bar on display floats above the middle of the stand
local COUNTDOWN_FROM = 3 -- pull-ups before a power pull-up

type Original = { Color: Color3, Material: Enum.Material, Size: Vector3 }

local BarController = {}
local originals: { [BasePart]: Original } = {} -- how parts looked before any upgrade
local orbs: { [BasePart]: { BarStyle.Orb } } = {} -- by bar

local function createText(size: UDim2, offset: Vector3): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = size
	gui.StudsOffsetWorldSpace = offset
	gui.MaxDistance = 80

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = WHITE
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	return gui, label
end

local function getSign(stand: Instance): TextLabel
	local existing = stand:FindFirstChild("Sign")
	if existing then
		return existing:FindFirstChild("Text") :: TextLabel
	end
	local gui, label = createText(UDim2.fromScale(9, 3.6), Vector3.new(0, 6.5, 0))
	gui.Parent = stand
	return label
end

-- The posts are the other parts in the bar's model.
local function getPosts(bar: BasePart): { BasePart }
	local posts = {}
	for _, sibling in (bar.Parent :: Instance):GetChildren() do
		if sibling ~= bar and sibling:IsA("BasePart") then
			table.insert(posts, sibling)
		end
	end
	return posts
end

local function styleBar(part: BasePart, tier: number)
	local posts = getPosts(part)
	local parts = table.clone(posts)
	table.insert(parts, part)
	for _, each in parts do
		if not originals[each] then
			originals[each] = { Color = each.Color, Material = each.Material, Size = each.Size }
		end
	end

	local bar = Bars[tier]
	if bar then
		orbs[part] = BarStyle.apply(part, posts, bar)
		return
	end
	orbs[part] = nil
	for _, each in parts do
		BarStyle.clear(each)
		local original = originals[each]
		each.Color, each.Material, each.Size = original.Color, original.Material, original.Size
	end
end

-- Floats the next bar above the stand.
local function showDisplay(stand: BasePart, bar: Bars.Bar?)
	local old = stand:FindFirstChild("Display")
	if old and old:IsA("BasePart") then
		orbs[old] = nil
		old:Destroy()
	end
	if not bar then
		return
	end
	local display = Instance.new("Part")
	display.Name = "Display"
	display.Shape = Enum.PartType.Block
	display.Size = Vector3.new(4, 0.3, 0.3)
	display.CFrame = stand.CFrame + Vector3.yAxis * DISPLAY_HEIGHT
	display.Anchored = true
	display.CanCollide = false
	display.CanTouch = false
	display.CanQuery = false
	display.Parent = stand
	orbs[display] = BarStyle.apply(display, {}, bar)
end

-- Text that floats up from a point and fades away.
local function popUp(position: Vector3, text: string, color: Color3, size: number)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = Workspace.Terrain
	Debris:AddItem(anchor, 1.6)

	local gui, label = createText(UDim2.fromScale(size * 3, size), Vector3.zero)
	gui.AlwaysOnTop = true
	label.Text = text
	label.TextColor3 = color
	gui.Parent = anchor

	local info = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0) }):Play()
	local fade = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function getBurstColor(bar: Bars.Bar): Color3
	return if bar.Rainbow then Color3.fromHSV(math.random(), 0.75, 1) else bar.Color
end

-- Fireworks and a big message over the bar.
local function celebrate(bar: Bars.Bar)
	for _, part in CollectionService:GetTagged(BAR_TAG) do
		if not part:IsA("BasePart") then
			continue
		end
		popUp(part.Position + Vector3.yAxis * 3, `🎉 {bar.Name} Bar! 🎉`, bar.Color, 3.5)
		LandingEffects.shockwave(
			part.Position - Vector3.yAxis * (part.Position.Y - 3),
			{ bar.Color, bar.Accent }
		)
		for index = -2, 2 do
			task.delay((index + 2) * 0.15, function()
				local position = part.Position
					+ part.CFrame.RightVector * index * 4
					+ Vector3.yAxis * 6
				LandingEffects.firework(position, getBurstColor(bar))
			end)
		end
	end
end

-- Effects for one finished pull-up. count is how many they have done in a row.
local function showRep(bar: Bars.Bar?, hang: CFrame, gained: number, count: number)
	local top = hang.Position + Vector3.yAxis * TrainingConfig.HangDistance
	if not bar then
		popUp(top, `💪 +{formatNumber(gained)}`, WHITE, 1.2)
		return
	end

	local untilPower = -count % TrainingConfig.PowerRepEvery
	if bar.PowerRep and untilPower == 0 then
		popUp(top, `⚡ POWER! ⚡ 💪 +{formatNumber(gained)}`, GOLD, 2.6)
		LandingEffects.confetti(top, GOLD, bar.Burst * 2)
		LandingEffects.firework(top + Vector3.yAxis * 5, getBurstColor(bar))
		LandingEffects.shockwave(Vector3.new(top.X, 3, top.Z), { bar.Color, GOLD })
		return
	end
	LandingEffects.confetti(top, getBurstColor(bar), bar.Burst)
	local text = `💪 +{formatNumber(gained)}`
	if bar.PowerRep and untilPower <= COUNTDOWN_FROM then
		text ..= `  {string.rep("⚡", untilPower)}`
	end
	popUp(top, text, bar.Color, 1.4)
end

function BarController.start()
	local player = Players.LocalPlayer
	local leaderstats = player:WaitForChild("leaderstats")
	local wins = leaderstats:WaitForChild("Wins") :: IntValue
	local strength = leaderstats:WaitForChild("Strength") :: IntValue

	local function getTier(): number
		return (player:GetAttribute("Bar") :: number?) or 0
	end

	local function updateBar(part: Instance)
		if part:IsA("BasePart") then
			styleBar(part, getTier())
		end
	end

	local function updateSign(stand: Instance)
		local prompt = stand:WaitForChild("BuyPrompt") :: ProximityPrompt
		local sign = getSign(stand)
		local nextBar = Bars[getTier() + 1]
		if not nextBar then
			sign.Text = "✅ 🎉"
			sign.TextColor3 = GREEN
			prompt.Enabled = false
			return
		end

		local canAfford = wins.Value >= nextBar.Cost
		local power = if nextBar.PowerRep then `  ⚡ x{nextBar.PowerRep}` else ""
		sign.Text =
			`🏆 {formatNumber(nextBar.Cost)}\n💪 +{nextBar.StrengthPerRep}{power}\n{nextBar.Name} Bar`
		sign.TextColor3 = if canAfford then WHITE else RED
		prompt.Enabled = canAfford
	end

	local function updateStand(stand: Instance)
		if stand:IsA("BasePart") then
			showDisplay(stand, Bars[getTier() + 1])
		end
		updateSign(stand)
	end

	local function updateAll()
		for _, part in CollectionService:GetTagged(BAR_TAG) do
			updateBar(part)
		end
		for _, stand in CollectionService:GetTagged(STAND_TAG) do
			task.spawn(updateStand, stand)
		end
	end

	CollectionService:GetInstanceAddedSignal(BAR_TAG):Connect(updateBar)
	CollectionService:GetInstanceAddedSignal(STAND_TAG):Connect(updateStand)
	local lastTier = getTier()
	player:GetAttributeChangedSignal("Bar"):Connect(function()
		updateAll()
		local tier = getTier()
		if tier > lastTier then
			celebrate(Bars[tier])
		end
		lastTier = tier
	end)
	wins.Changed:Connect(function()
		for _, stand in CollectionService:GetTagged(STAND_TAG) do
			task.spawn(updateSign, stand)
		end
	end)
	updateAll()

	-- Strength only goes up on the bar when a pull-up is finished.
	local lastStrength = strength.Value
	local lastStart: number? = nil
	local count = 0
	strength.Changed:Connect(function(value)
		local gained = value - lastStrength
		lastStrength = value
		local character = player.Character
		local start = character and character:GetAttribute("PullUpStart") :: number?
		local hang = character and character:GetAttribute("PullUpCFrame") :: CFrame?
		if start and hang and gained > 0 then
			count = if start == lastStart then count + 1 else 1
			lastStart = start
			showRep(Bars[getTier()], hang, gained, count)
		end
	end)

	RunService.Heartbeat:Connect(function()
		for _, list in orbs do
			BarStyle.moveOrbs(list)
		end
		for _, stand in CollectionService:GetTagged(STAND_TAG) do
			local display = stand:FindFirstChild("Display")
			if stand:IsA("BasePart") and display and display:IsA("BasePart") then
				display.CFrame = (stand.CFrame + Vector3.yAxis * DISPLAY_HEIGHT)
					* CFrame.Angles(0, os.clock() * 1.2, 0)
			end
		end
	end)
end

return BarController
