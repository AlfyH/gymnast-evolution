-- Helpers for gym floors: any flat, upright part tagged "TrickFloor", including equipment.
-- Its "Section" attribute says which track section it is, or "Freestyle" is true.
local CollectionService = game:GetService("CollectionService")

local TAG = "TrickFloor"
local OBSTACLE_TAG = "TrickObstacle" -- upright parts around things that tricks mustn't land in
local MAX_HEIGHT = 15 -- how far above the floor still counts as being on it
local EDGE_MARGIN = 2 -- tricks finish at least this far from the edge
local BODY_ROOM = 2 -- space a body needs beside an obstacle

local TrickFloor = {}

-- The floor under a position. Equipment stands on the mat, so this is the highest one.
function TrickFloor.find(position: Vector3): BasePart?
	local highest: BasePart? = nil
	local highestTop = -math.huge
	for _, floor in CollectionService:GetTagged(TAG) do
		if floor:IsA("BasePart") then
			local offset = floor.CFrame:PointToObjectSpace(position)
			local half = floor.Size / 2
			if
				math.abs(offset.X) <= half.X
				and math.abs(offset.Z) <= half.Z
				and offset.Y >= half.Y
				and offset.Y <= half.Y + MAX_HEIGHT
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

-- Whether this is a freestyle mat, where any learnt skill is allowed.
function TrickFloor.isFreestyle(floor: BasePart): boolean
	return floor:GetAttribute("Freestyle") == true
end

function TrickFloor.clamp(floor: BasePart, position: Vector3): Vector3
	local offset = floor.CFrame:PointToObjectSpace(position)
	local maxX = math.max(floor.Size.X / 2 - EDGE_MARGIN, 0)
	local maxZ = math.max(floor.Size.Z / 2 - EDGE_MARGIN, 0)
	return floor.CFrame:PointToWorldSpace(
		Vector3.new(math.clamp(offset.X, -maxX, maxX), offset.Y, math.clamp(offset.Z, -maxZ, maxZ))
	)
end

-- Moves a landing spot that is in an obstacle to the nearest side of it that is on the floor.
function TrickFloor.avoidObstacles(floor: BasePart, landing: Vector3): Vector3
	for _, obstacle in CollectionService:GetTagged(OBSTACLE_TAG) do
		if not obstacle:IsA("BasePart") then
			continue
		end
		local offset = obstacle.CFrame:PointToObjectSpace(landing)
		local half = obstacle.Size / 2 + Vector3.new(BODY_ROOM, 0, BODY_ROOM)
		if math.abs(offset.X) >= half.X or math.abs(offset.Z) >= half.Z then
			continue
		end
		local nearest = landing
		local shortest = math.huge
		for _, side in
			{
				Vector3.new(half.X, offset.Y, offset.Z),
				Vector3.new(-half.X, offset.Y, offset.Z),
				Vector3.new(offset.X, offset.Y, half.Z),
				Vector3.new(offset.X, offset.Y, -half.Z),
			}
		do
			local spot = obstacle.CFrame:PointToWorldSpace(side)
			local distance = (spot - landing).Magnitude
			local isOnFloor = (TrickFloor.clamp(floor, spot) - spot).Magnitude < 0.01
			if isOnFloor and distance < shortest then
				nearest, shortest = spot, distance
			end
		end
		landing = nearest
	end
	return landing
end

return TrickFloor
