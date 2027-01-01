-- Helpers for gym floors: any flat, upright part tagged "TrickFloor", including equipment.
-- Its "Section" attribute says which track section it is, or "Freestyle" is true.
-- A trampoline has "BounceGain", the studs each bounce in a row adds, up to "MaxBounces" times.
local CollectionService = game:GetService("CollectionService")

local TAG = "TrickFloor"
local OBSTACLE_TAG = "TrickObstacle" -- upright parts around things that tricks mustn't land in
local MAX_HEIGHT = 15 -- how far above the floor still counts as being on it, unless it has a "MaxHeight"
local SEARCH_DISTANCE = 30 -- how far to look for a clear landing spot
local SEARCH_TURNS = 16 -- directions to look in
local EDGE_MARGIN = 2 -- tricks finish at least this far from the edge
local BODY_ROOM = 2 -- space a body needs beside an obstacle

local TrickFloor = {}

TrickFloor.BOUNCE_SECONDS = 1.5 -- stopping for longer than this starts the bounces again

-- The floor under a position. Equipment stands on the mat, so this is the highest one.
function TrickFloor.find(position: Vector3): BasePart?
	local highest: BasePart? = nil
	local highestTop = -math.huge
	for _, floor in CollectionService:GetTagged(TAG) do
		if floor:IsA("BasePart") then
			local offset = floor.CFrame:PointToObjectSpace(position)
			local half = floor.Size / 2
			local maxHeight = (floor:GetAttribute("MaxHeight") :: number?) or MAX_HEIGHT
			if
				math.abs(offset.X) <= half.X
				and math.abs(offset.Z) <= half.Z
				and offset.Y >= half.Y
				and offset.Y <= half.Y + maxHeight
			then
				local top = floor.Position.Y + half.Y
				if top > highestTop then
					highest, highestTop = floor, top
				end
			end
		end
	end
	return highest
end

function TrickFloor.getSection(floor: BasePart): number?
	return floor:GetAttribute("Section") :: number?
end

-- Whether any learnt skill is allowed at a position. That's everywhere except the track, where each
-- section has its own.
function TrickFloor.isFreeChoice(position: Vector3): boolean
	local floor = TrickFloor.find(position)
	return floor == nil or TrickFloor.isFreestyle(floor)
end

-- Whether this is the freestyle mat or its equipment.
function TrickFloor.isFreestyle(floor: BasePart): boolean
	return floor:GetAttribute("Freestyle") == true
end

-- How much higher to go after some bounces in a row. This is 0 for floors that don't bounce.
function TrickFloor.getBounceHeight(floor: BasePart, bounces: number): number
	local gain = (floor:GetAttribute("BounceGain") :: number?) or 0
	local most = (floor:GetAttribute("MaxBounces") :: number?) or 0
	return gain * math.min(bounces, most)
end

function TrickFloor.clamp(floor: BasePart, position: Vector3): Vector3
	local offset = floor.CFrame:PointToObjectSpace(position)
	local maxX = math.max(floor.Size.X / 2 - EDGE_MARGIN, 0)
	local maxZ = math.max(floor.Size.Z / 2 - EDGE_MARGIN, 0)
	return floor.CFrame:PointToWorldSpace(
		Vector3.new(math.clamp(offset.X, -maxX, maxX), offset.Y, math.clamp(offset.Z, -maxZ, maxZ))
	)
end

local function isInObstacle(position: Vector3): boolean
	for _, obstacle in CollectionService:GetTagged(OBSTACLE_TAG) do
		if obstacle:IsA("BasePart") then
			local offset = obstacle.CFrame:PointToObjectSpace(position)
			local half = obstacle.Size / 2
			if
				math.abs(offset.X) < half.X + BODY_ROOM
				and math.abs(offset.Z) < half.Z + BODY_ROOM
			then
				return true
			end
		end
	end
	return false
end

-- Moves a landing spot that is in an obstacle to the nearest clear place on the floor.
function TrickFloor.avoidObstacles(floor: BasePart, landing: Vector3): Vector3
	if not isInObstacle(landing) then
		return landing
	end
	for distance = 1, SEARCH_DISTANCE do
		for turn = 1, SEARCH_TURNS do
			local angle = 2 * math.pi * turn / SEARCH_TURNS
			local spot = landing + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
			local isOnFloor = (TrickFloor.clamp(floor, spot) - spot).Magnitude < 0.01
			if isOnFloor and not isInObstacle(spot) then
				return spot
			end
		end
	end
	return landing
end

return TrickFloor
