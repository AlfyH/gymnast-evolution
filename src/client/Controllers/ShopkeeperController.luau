-- Shopkeepers wave at the local player when they come near. Their waving arms are parts tagged
-- "WavingArm".
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ARM_TAG = "WavingArm"
local WAVE_DISTANCE = 22

local ShopkeeperController = {}

function ShopkeeperController.start()
	local player = Players.LocalPlayer
	local homes: { [BasePart]: CFrame } = {}
	RunService.Heartbeat:Connect(function()
		for _, arm in CollectionService:GetTagged(ARM_TAG) do
			if not arm:IsA("BasePart") then
				continue
			end
			local home = homes[arm] or arm.CFrame
			homes[arm] = home
			local distance = player:DistanceFromCharacter(home.Position) -- 0 without a character
			if distance > 0 and distance < WAVE_DISTANCE then
				-- Turns about the shoulder: arm up, swinging from side to side.
				local shoulder = Vector3.yAxis * arm.Size.Y * 0.4
				local angle = math.rad(150 + 18 * math.sin(os.clock() * 7))
				arm.CFrame = home
					* CFrame.new(shoulder)
					* CFrame.Angles(0, 0, angle)
					* CFrame.new(-shoulder)
			else
				arm.CFrame = home
			end
		end
	end)
end

return ShopkeeperController
