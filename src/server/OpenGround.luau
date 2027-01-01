-- Lets tricks be done anywhere that isn't a gym floor, such as the plaza or a shop. A trick goes as
-- far as there is flat ground and a clear path, so it never ends inside or on the far side of
-- something, or over an edge.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TrickFloor = require(ReplicatedStorage.Shared.TrickFloor)

local REACH = 12 -- how far above the ground a trick can start, as on a jump
local STEP = 1 -- studs between the spots checked along the way
local STEP_HEIGHT = 1.2 -- most the ground can go up or down between them
local FLAT = 0.9 -- how upright the ground has to face: 1 is level
local BODY = Vector3.new(2.5, 3.6, 2.5)
local BODY_ABOVE = 1.3 -- from the ground to the bottom of the body, to clear kerbs
local MOVING_TAG = "SwingingPlatform" -- it would leave without them

local OpenGround = {}

local function getCharacters(): { Instance }
	local characters = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	return characters
end

-- How high the ground is under a position, or nil if it's no good for a trick.
local function findHeight(position: Vector3, reach: number, ignored: { Instance }): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(position, Vector3.yAxis * -reach, params)
	if not hit or hit.Normal.Y < FLAT or hit.Instance:HasTag(MOVING_TAG) then
		return nil
	end
	-- Track sections have their own rules, so tricks can't be used to get into one.
	local isInSection = hit.Instance:IsA("BasePart")
		and hit.Instance:HasTag("TrickFloor")
		and TrickFloor.getSection(hit.Instance) ~= nil
	return if isInSection then nil else hit.Position.Y
end

local function isClear(position: Vector3, ground: number, ignored: { Instance }): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	params.MaxParts = 1
	local middle = Vector3.new(position.X, ground + BODY_ABOVE + BODY.Y / 2, position.Z)
	return #Workspace:GetPartBoundsInBox(CFrame.new(middle), BODY, params) == 0
end

-- How high the ground is under someone who wants to do a trick, or nil if they can't do one there.
function OpenGround.find(position: Vector3): number?
	return findHeight(position, REACH, getCharacters())
end

-- Where a trick ends, with Y as the height of the ground there.
function OpenGround.travel(position: Vector3, ground: number, move: Vector3): Vector3
	local ignored = getCharacters()
	local landing = Vector3.new(position.X, ground, position.Z)
	local distance = move.Magnitude
	local steps = math.ceil(distance / STEP)
	for step = 1, steps do
		local spot = Vector3.new(position.X, landing.Y, position.Z) + move * (step / steps)
		local above = spot + Vector3.yAxis * (STEP_HEIGHT + 0.1)
		local height = findHeight(above, STEP_HEIGHT * 2 + 0.1, ignored)
		if not height or not isClear(spot, height, ignored) then
			break
		end
		landing = Vector3.new(spot.X, height, spot.Z)
	end
	return landing
end

return OpenGround
