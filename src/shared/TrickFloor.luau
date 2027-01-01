-- Helpers for gym floors: any flat, upright part tagged "TrickFloor".
-- Its "Section" attribute says which track section it is, or "Freestyle" is true.
local CollectionService = game:GetService("CollectionService")

local TAG = "TrickFloor"
local MAX_HEIGHT = 15 -- how far above the floor still counts as being on it
local EDGE_MARGIN = 2 -- tricks finish at least this far from the edge

local TrickFloor = {}

function TrickFloor.find(position: Vector3): BasePart?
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
				return floor
			end
		end
	end
	return nil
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

return TrickFloor
