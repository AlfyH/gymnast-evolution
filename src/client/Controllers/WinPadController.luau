-- Covers each win pad with a solid block until the local player has learnt that section's skill,
-- then points a bouncing arrow at it if they are a beginner in the section. Also shows what the pad pays
-- them. Only affects this player's view; the server also checks before paying wins.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local formatNumber = require(Shared:WaitForChild("formatNumber"))
local getPayout = require(Shared:WaitForChild("getPayout"))
local stars = require(script.Parent.Parent:WaitForChild("stars"))

local PAD_TAG = "WinPad"
local COVER_NAME = "LockedCover"
local COVER_HEIGHT = 12 -- too high to jump onto

local WinPadController = {}

local function createCover(pad: BasePart): Part
	local cover = Instance.new("Part")
	cover.Name = COVER_NAME
	cover.Anchored = true
	cover.Size = Vector3.new(pad.Size.X + 0.5, COVER_HEIGHT, pad.Size.Z + 0.5)
	cover.CFrame = pad.CFrame + Vector3.yAxis * COVER_HEIGHT / 2
	cover.Color = Color3.fromRGB(120, 90, 130)
	cover.Transparency = 0.5
	cover.CastShadow = false
	cover.CanQuery = false -- keeps it from blocking the camera

	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(10, 3)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 70

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = cover

	cover.Parent = pad
	return cover
end

local function createArrow(pad: Instance): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Arrow"
	gui.Size = UDim2.fromScale(6, 6)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = "⬇️"
	label.Parent = gui
	gui.Parent = pad
	return gui
end

-- The section to point out the win pad in: the one a beginner is in, if it will pay them.
local function getArrowSection(player: Player): number?
	if not Skills.isBeginner(player) then
		return nil
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local floor = if root and root:IsA("BasePart") then TrickFloor.find(root.Position) else nil
	local section = floor and TrickFloor.getSection(floor)
	for _, trick in Tricks do
		if section and trick.Section == section and Skills.isLearnt(player, trick.Id) then
			return section
		end
	end
	return nil
end

-- Bounces an arrow over that pad.
local function updateArrows(player: Player)
	local ready = getArrowSection(player)
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		local isReady = ready ~= nil and pad:GetAttribute("Section") == ready
		local arrow = pad:FindFirstChild("Arrow") :: BillboardGui?
		if isReady and not arrow then
			arrow = createArrow(pad)
		end
		if arrow then
			arrow.Enabled = isReady
			arrow.StudsOffsetWorldSpace =
				Vector3.new(0, 11 + math.abs(math.sin(os.clock() * 5)) * 2, 0)
		end
	end
end

function WinPadController.start()
	local player = Players.LocalPlayer
	player:WaitForChild("leaderstats") -- progress has loaded once this exists

	RunService.Heartbeat:Connect(function()
		updateArrows(player)
	end)

	local function updatePad(pad: Instance)
		for _, trick in Tricks do
			if pad:IsA("BasePart") and trick.Section == pad:GetAttribute("Section") then
				local cover = pad:FindFirstChild(COVER_NAME)
				if Skills.isLearnt(player, trick.Id) then
					if cover then
						cover:Destroy()
					end
					return
				end

				local sign = (cover or createCover(pad)):FindFirstChild("Sign") :: BillboardGui
				local label = sign:FindFirstChild("Text") :: TextLabel
				local reps = Skills.getReps(player, trick.Id)
				label.Text = `🔒 {trick.Icon}\n{stars(reps, Skills.REPS_TO_LEARN)}`
			end
		end
	end

	local function updateSign(pad: Instance)
		local label = pad:WaitForChild("Sign"):WaitForChild("Text") :: TextLabel
		local payout = getPayout(player, pad:GetAttribute("Section") :: number)
		label.Text = `🏆 +{formatNumber(payout)}`
	end
	local function updateSigns()
		for _, pad in CollectionService:GetTagged(PAD_TAG) do
			task.spawn(updateSign, pad)
		end
	end
	CollectionService:GetInstanceAddedSignal(PAD_TAG):Connect(updateSign)
	player:GetAttributeChangedSignal("Aura"):Connect(updateSigns)
	updateSigns()

	CollectionService:GetInstanceAddedSignal(PAD_TAG):Connect(updatePad)
	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 6) == "Skill_" then
			for _, pad in CollectionService:GetTagged(PAD_TAG) do
				updatePad(pad)
			end
		end
	end)
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		updatePad(pad)
	end
end

return WinPadController
