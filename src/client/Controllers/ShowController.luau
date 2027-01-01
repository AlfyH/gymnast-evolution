-- Show time in the lobby: a countdown and points at the top of the screen, evening light, and
-- colored spotlights sweeping over the mat. See ShowService.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local formatWait = require(Shared:WaitForChild("formatWait"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))

local LIGHTS_TWEEN = TweenInfo.new(2, Enum.EasingStyle.Sine)
local EVENING = {
	ClockTime = 18.4,
	Brightness = 0.9,
	Ambient = Color3.fromRGB(105, 85, 140),
	OutdoorAmbient = Color3.fromRGB(115, 90, 150),
}
local SPOTLIGHT_COLORS = {
	Color3.fromRGB(255, 110, 170),
	Color3.fromRGB(110, 190, 255),
	Color3.fromRGB(255, 215, 110),
	Color3.fromRGB(130, 235, 160),
}
local SPOTLIGHT_HEIGHT = 24 -- below the obstacle course
local OPEN_MIDDLE = -36 -- middle of the mat's open part, from the middle of the whole mat
local SPOTLIGHT_BRIGHTNESS = 3
local SWEEP_SECONDS = 5

local ShowController = {}

local function findMat(): BasePart?
	for _, floor in CollectionService:GetTagged("TrickFloor") do
		if
			floor:IsA("BasePart")
			and TrickFloor.isFreestyle(floor)
			and not floor:GetAttribute("Equipment")
		then
			return floor
		end
	end
	return nil
end

-- One over each corner of the open part of the mat.
local function createSpotlights(): { BasePart }
	local lamps = {}
	for index, color in SPOTLIGHT_COLORS do
		local lamp = Instance.new("Part")
		lamp.Name = "ShowLight"
		lamp.Size = Vector3.one
		lamp.Transparency = 1
		lamp.Anchored = true
		lamp.CanCollide = false
		lamp.CanTouch = false
		lamp.CanQuery = false
		local light = Instance.new("SpotLight")
		light.Color = color
		light.Brightness = SPOTLIGHT_BRIGHTNESS
		light.Range = 45
		light.Angle = 40
		light.Face = Enum.NormalId.Front
		light.Parent = lamp
		lamps[index] = lamp
	end
	return lamps
end

function ShowController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShowGui"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local banner = Theme.createBanner(gui, "Show", 96, 24)
	banner.Visible = false

	local day = {}
	for property in EVENING do
		day[property] = (Lighting :: any)[property]
	end
	local lamps = createSpotlights()
	local isEvening = false
	local function setEvening(value: boolean)
		if value ~= isEvening then
			isEvening = value
			TweenService:Create(Lighting, LIGHTS_TWEEN, if value then EVENING else day):Play()
			for _, lamp in lamps do
				lamp.Parent = if value then Workspace else nil
			end
		end
	end

	Workspace:GetAttributeChangedSignal("ShowStartsAt"):Connect(function()
		if Workspace:GetAttribute("ShowStartsAt") and banner.Visible then
			Speech.say("Show time is starting! Come to the mat!")
		end
	end)
	Workspace:GetAttributeChangedSignal("ShowEndsAt"):Connect(function()
		if Workspace:GetAttribute("ShowEndsAt") and banner.Visible then
			Speech.say("Show time! Do lots of different skills!")
		end
	end)
	player:GetAttributeChangedSignal("ShowPoints"):Connect(function()
		Theme.pop(banner, 1.2)
	end)

	RunService.Heartbeat:Connect(function()
		local now = Workspace:GetServerTimeNow()
		local startsAt = Workspace:GetAttribute("ShowStartsAt") :: number?
		local endsAt = Workspace:GetAttribute("ShowEndsAt") :: number?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		-- It carries on without bothering anyone on the track.
		local isInLobby = root ~= nil
			and root:IsA("BasePart")
			and TrickFloor.isFreeChoice(root.Position)

		banner.Visible = isInLobby and (startsAt ~= nil or endsAt ~= nil)
		if startsAt then
			banner.Text = `🎪 ⏳ {formatWait(startsAt - now)}`
		elseif endsAt then
			local points = (player:GetAttribute("ShowPoints") :: number?) or 0
			banner.Text = `🎪 {formatWait(endsAt - now)}   💯 {points}`
		end
		setEvening(isInLobby and endsAt ~= nil)

		local mat = if isEvening then findMat() else nil
		if mat then
			for index, lamp in lamps do
				local side = if index % 2 == 0 then 1 else -1
				local row = if index > 2 then 1 else -1
				local corner = mat.Position
					+ Vector3.new(side * 20, SPOTLIGHT_HEIGHT, OPEN_MIDDLE + row * 18)
				local turn = os.clock() / SWEEP_SECONDS * 2 * math.pi + index * math.pi / 2
				local aim = mat.Position
					+ Vector3.new(math.cos(turn) * 14, 0, OPEN_MIDDLE + math.sin(turn) * 18)
				lamp.CFrame = CFrame.lookAt(corner, aim)
			end
		end
	end)
end

return ShowController
