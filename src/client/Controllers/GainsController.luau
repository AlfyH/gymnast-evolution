-- Floats "+strength" above the local player whenever they gain some, such as from a trick.
-- Pull-ups are left to BarController, which shows them over the bar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local popUp = require(script.Parent.Parent:WaitForChild("popUp"))
local formatNumber = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("formatNumber"))

local SIZE = 1.6 -- studs tall
local ABOVE_HEAD = 2
local SPREAD = 1.2 -- studs to either side, so that quick gains don't cover each other

local GainsController = {}

function GainsController.start()
	local player = Players.LocalPlayer
	local strength = player:WaitForChild("leaderstats"):WaitForChild("Strength") :: IntValue

	local last = strength.Value
	strength.Changed:Connect(function(value)
		local gained = value - last
		last = value
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		if gained <= 0 or not character or not head or not head:IsA("BasePart") then
			return
		end
		if character:GetAttribute("PullUpStart") then
			return
		end
		local offset = Vector3.new((math.random() * 2 - 1) * SPREAD, ABOVE_HEAD, 0)
		popUp(head.Position + offset, `💪 +{formatNumber(gained)}`, Theme.YELLOW, SIZE)
	end)
end

return GainsController
