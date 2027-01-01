-- Makes the training sections livelier the further along the track they are. Landing a trick sets off
-- the section's confetti cannons (parts tagged "SectionCannon"), gets more of the crowd jumping, and
-- in the last few sections launches fireworks at the sides. The big candy decorations (models tagged
-- "SectionProp") turn by "Spin" degrees a second and bob up and down by "Bob" studs.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local CrowdController = require(script.Parent:WaitForChild("CrowdController"))
local LandingEffects = require(Client:WaitForChild("LandingEffects"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))

local PROP_TAG = "SectionProp"
local CANNON_TAG = "SectionCannon"
local VIEW_DISTANCE = 220 -- nothing further from the camera than this moves or goes off
local BOB_SECONDS = 4

local CROWD_FROM = 2 -- the first section whose crowd jumps for every landing
local CROWD_REACH = 18 -- studs from the landing, plus more for each section
local CROWD_REACH_PER_SECTION = 3
local CONFETTI_PER_SECTION = 2 -- pieces of each color from each cannon
local FIREWORKS_FROM = 7 -- one in this section, then one more in each after it
local FIREWORK_SIDE = 26 -- studs from the middle of the track, clear of the gymnast

local SectionController = {}

local function isInView(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= VIEW_DISTANCE
end

local function celebrate(section: number, position: Vector3)
	if section >= CROWD_FROM then
		CrowdController.jump(position, CROWD_REACH + CROWD_REACH_PER_SECTION * section)
	end
	for _, cannon in CollectionService:GetTagged(CANNON_TAG) do
		if cannon:IsA("BasePart") and cannon:GetAttribute("Section") == section then
			local top = cannon.Position + Vector3.yAxis * 2.5
			local count = CONFETTI_PER_SECTION * section
			LandingEffects.confetti(top, cannon.Color, count)
			LandingEffects.confetti(top, Color3.fromHSV(math.random(), 0.6, 1), count)
		end
	end
	for index = 1, section - FIREWORKS_FROM + 1 do
		task.delay((index - 1) * 0.2, function()
			local side = if index % 2 == 1 then 1 else -1
			local spot = Vector3.new(
				position.X + math.random(-14, 14),
				math.random(24, 34),
				side * FIREWORK_SIDE
			)
			LandingEffects.firework(spot, Color3.fromHSV(math.random(), 0.65, 1))
		end)
	end
end

local function watchCharacter(character: Model)
	local landing: CFrame? = nil
	character:GetAttributeChangedSignal("TrickStart"):Connect(function()
		local isLinked = character:GetAttribute("TrickStart") ~= nil
		local hasFallen = not isLinked and character:GetAttribute("TrickFalls") ~= nil
		if landing and not hasFallen and isInView(landing.Position) then
			local floor = TrickFloor.find(landing.Position)
			local section = floor and TrickFloor.getSection(floor)
			if section then
				celebrate(section, landing.Position)
			end
		end
		landing = if isLinked then character:GetAttribute("TrickTo") :: CFrame? else nil
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

function SectionController.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	local homes: { [Model]: CFrame } = {}
	RunService.Heartbeat:Connect(function()
		local now = Workspace:GetServerTimeNow()
		for index, prop in CollectionService:GetTagged(PROP_TAG) do
			if not prop:IsA("Model") then
				continue
			end
			local home = homes[prop] or prop:GetPivot()
			homes[prop] = home
			if not isInView(home.Position) then
				continue
			end
			local spin = (prop:GetAttribute("Spin") :: number?) or 0
			local bob = (prop:GetAttribute("Bob") :: number?) or 0
			local rise = bob * math.sin((now / BOB_SECONDS + index * 0.3) * 2 * math.pi)
			local turn = CFrame.Angles(0, math.rad(now * spin % 360), 0)
			prop:PivotTo(CFrame.new(home.Position + Vector3.yAxis * rise) * turn * home.Rotation)
		end
	end)
end

return SectionController
