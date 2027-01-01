-- Cycles the color of rainbow leotards, on players and in the shop, and rainbow pull-up bars.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local RAINBOW_TAG = "RainbowLeotard"
local SECONDS_PER_CYCLE = 4

local RainbowController = {}

function RainbowController.start()
	RunService.Heartbeat:Connect(function()
		local color = Color3.fromHSV(os.clock() / SECONDS_PER_CYCLE % 1, 0.7, 1)
		for _, part in CollectionService:GetTagged(RAINBOW_TAG) do
			if part:IsA("BasePart") then
				part.Color = color
			end
		end
	end)
end

return RainbowController
