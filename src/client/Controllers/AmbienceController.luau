-- The calm backdrop: soft clouds, and hot air balloons (models tagged "HotAirBalloon") that drift
-- gently up and down. It is kept quiet, so that tricks and flourishes stand out.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BALLOON_TAG = "HotAirBalloon"
local DRIFT_SECONDS = 24 -- up, down and back again
local DRIFT_HEIGHT = 7
local DRIFT_SIDEWAYS = 10

local AmbienceController = {}

local function createClouds()
	local terrain = Workspace.Terrain
	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.2
	clouds.Color = Color3.fromRGB(255, 230, 240)
	clouds.Parent = terrain
end

function AmbienceController.start()
	createClouds()

	local homes: { [Model]: CFrame } = {}
	RunService.Heartbeat:Connect(function()
		for index, balloon in CollectionService:GetTagged(BALLOON_TAG) do
			if balloon:IsA("Model") then
				local home = homes[balloon] or balloon:GetPivot()
				homes[balloon] = home
				-- Each is at a different point in its drift.
				local angle = (Workspace:GetServerTimeNow() / DRIFT_SECONDS + index * 0.37)
					* 2
					* math.pi
				local offset = Vector3.new(
					math.cos(angle / 2) * DRIFT_SIDEWAYS,
					math.sin(angle) * DRIFT_HEIGHT,
					0
				)
				balloon:PivotTo(home + offset)
			end
		end
	end)
end

return AmbienceController
