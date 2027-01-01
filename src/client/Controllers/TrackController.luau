-- Opens track gates for the local player once they are strong enough, and labels them.
-- Only affects this player's view; the server checks strength before allowing tricks.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sections = require(Shared:WaitForChild("Config"):WaitForChild("Sections"))

local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local formatNumber = require(Shared:WaitForChild("formatNumber"))

local GATE_TAG = "TrackGate"

local TrackController = {}

local function getSign(gate: BasePart): TextLabel
	local existing = gate:FindFirstChild("Sign")
	if existing then
		return existing:FindFirstChild("Text") :: TextLabel
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Left -- the side players approach from
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 90
	label.Parent = gui

	gui.Parent = gate
	return label
end

function TrackController.start()
	local leaderstats = Players.LocalPlayer:WaitForChild("leaderstats")
	local strength = leaderstats:WaitForChild("Strength") :: IntValue

	local function updateGate(gate: Instance)
		local number = gate:GetAttribute("Section") :: number?
		local section = number and Sections.List[number]
		if not gate:IsA("BasePart") or not section then
			return
		end

		local open = strength.Value >= section.StrengthRequired
		gate.CanCollide = not open
		gate.Transparency = if open then 0.9 else 0.3
		local icon = ""
		for _, trick in Tricks do
			if trick.Section == number then
				icon = trick.Icon
			end
		end
		getSign(gate).Text = `{if open then "✅" else "🔒"} {icon}\n💪 {formatNumber(
			section.StrengthRequired
		)}\n{section.Name}`
	end

	local function updateAllGates()
		for _, gate in CollectionService:GetTagged(GATE_TAG) do
			updateGate(gate)
		end
	end

	CollectionService:GetInstanceAddedSignal(GATE_TAG):Connect(updateGate)
	strength.Changed:Connect(updateAllGates)
	updateAllGates()
end

return TrackController
