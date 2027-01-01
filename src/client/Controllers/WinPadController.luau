-- Covers each win pad with a solid block until the local player has learnt that section's
-- skill. Only affects this player's view; the server also checks before paying wins.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))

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

function WinPadController.start()
	local player = Players.LocalPlayer
	player:WaitForChild("leaderstats") -- progress has loaded once this exists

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
				label.Text = `Learn to unlock\n{trick.Name} {reps}/{Skills.REPS_TO_LEARN}`
			end
		end
	end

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
