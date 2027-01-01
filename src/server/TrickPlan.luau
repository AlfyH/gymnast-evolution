-- Works out how a trick goes on whatever the player is standing on: which way it faces, where it
-- lands, and how high and long it is. Equipment is a TrickFloor part with these attributes:
--   Equipment     "Beam" keeps tricks going along it, and "Springboard" sends them somewhere else
--   LandsIn       for a springboard: the Equipment name of where to land
--   HeightBoost   studs added to how high tricks go
--   TravelScale   multiplies how far tricks travel
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local TrickFloor = require(Shared.TrickFloor)
local Tricks = require(Shared.Config.Tricks)

local LOWEST_ARC = 4 -- studs; flat tricks count as this high when working out the longer airtime
local LONGEST = 1.5 -- most a boost can multiply a trick's length by
local LANDING_SPREAD = 2.5 -- studs either way from the middle, after a springboard

export type Plan = {
	yaw: number,
	landing: Vector3,
	floor: BasePart, -- where the next trick starts from
	seconds: number,
	height: number,
}

local TrickPlan = {}

-- The turn that takes straight ahead (-Z) to a direction.
local function getHeading(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

-- The way to face so that a trick moves in a direction. Most tricks move backwards or sideways.
local function faceToMove(trick: Tricks.Trick, direction: Vector3): number
	return getHeading(direction) - getHeading(trick.Travel)
end

local function getLanding(position: Vector3, yaw: number, travel: Vector3): Vector3
	return (CFrame.new(position) * CFrame.Angles(0, yaw, 0)):PointToWorldSpace(travel)
end

local function fits(floor: BasePart, landing: Vector3): boolean
	return (TrickFloor.clamp(floor, landing) - landing).Magnitude < 0.5
end

-- The way to face so that a trick fits on the floor: the current way if possible, or else
-- turned around or sideways.
local function findYaw(floor: BasePart, position: Vector3, yaw: number, travel: Vector3): number
	for _, turn in { 0, 180, 90, -90 } do
		local turned = yaw + math.rad(turn)
		if fits(floor, getLanding(position, turned, travel)) then
			return turned
		end
	end
	return yaw
end

-- Along the beam, in whichever direction is nearer to where the trick was heading, if it fits.
local function findBeamYaw(
	beam: BasePart,
	position: Vector3,
	yaw: number,
	trick: Tricks.Trick
): number
	local along = beam.CFrame.RightVector
	if (getLanding(position, yaw, trick.Travel) - position):Dot(along) < 0 then
		along = -along
	end
	local ahead, back = faceToMove(trick, along), faceToMove(trick, -along)
	local middle = TrickFloor.clamp(beam, position)
	if
		not fits(beam, getLanding(middle, ahead, trick.Travel))
		and fits(beam, getLanding(middle, back, trick.Travel))
	then
		return back
	end
	return ahead
end

local function findEquipment(name: unknown): BasePart?
	for _, floor in CollectionService:GetTagged("TrickFloor") do
		if name and floor:IsA("BasePart") and floor:GetAttribute("Equipment") == name then
			return floor
		end
	end
	return nil
end

function TrickPlan.make(
	floor: BasePart,
	position: Vector3,
	yaw: number,
	trick: Tricks.Trick,
	isLinked: boolean
): Plan
	local equipment = floor:GetAttribute("Equipment")
	local boost = (floor:GetAttribute("HeightBoost") :: number?) or 0
	local arc = math.max(trick.Height, LOWEST_ARC)
	local plan = {
		yaw = yaw,
		landing = position,
		floor = floor,
		seconds = trick.Seconds * math.min(math.sqrt((arc + boost) / arc), LONGEST),
		height = trick.Height + boost,
	}

	local target = findEquipment(floor:GetAttribute("LandsIn"))
	if target then
		local function spread(): number
			return (math.random() * 2 - 1) * LANDING_SPREAD
		end
		plan.landing = target.Position + Vector3.new(spread(), 0, spread())
		plan.yaw = faceToMove(trick, plan.landing - position)
		plan.floor = target
		return plan
	end

	local travel = trick.Travel * ((floor:GetAttribute("TravelScale") :: number?) or 1)
	if equipment == "Beam" then
		plan.yaw = findBeamYaw(floor, position, yaw, trick)
	elseif isLinked then
		plan.yaw = findYaw(floor, position, yaw, travel)
	end
	plan.landing = TrickFloor.clamp(floor, getLanding(position, plan.yaw, travel))
	if TrickFloor.isFreestyle(floor) and not equipment then
		plan.landing = TrickFloor.avoidObstacles(floor, plan.landing)
	end
	return plan
end

return TrickPlan
