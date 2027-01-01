-- How a body moves on swinging equipment and the zip line, shared so that the server knows where
-- everyone's game has put it. Reads the attributes RideService sets on the character:
--   RideKind     "Hang" from something, "Fly" through the air to somewhere, or "Zip" along a line
--   RideStart    server time it began
--   RideSeconds  how long it takes, or for hanging, how long until they fall off
--   RideFrom     where the body starts
--   RideTo       where it ends; for hanging, what it swings around, facing forwards
--   RideLength   for hanging, how long the ropes are
local RideMotion = {}

RideMotion.HANG_DISTANCE = 2.6 -- middle of the body below the hands, for a default-height avatar

local SWING_SECONDS = 2.2
local SWING_ANGLE = math.rad(48)
local BUILD_SECONDS = 2 -- to reach the full swing
local GRAB_SECONDS = 0.35
local FLY_HEIGHT = 2.5

export type Motion = {
	cframe: CFrame,
	angle: number, -- how far the ropes have swung
	flight: number?, -- how far through a flight, from 0 to 1
	isHanging: boolean,
}

function RideMotion.getSwing(seconds: number): number
	local build = math.clamp(seconds / BUILD_SECONDS, 0.3, 1)
	return SWING_ANGLE * build * math.sin(seconds / SWING_SECONDS * 2 * math.pi)
end

-- Where the body is while hanging, for an angle.
function RideMotion.getHang(pivot: CFrame, length: number, angle: number, scale: number): CFrame
	return pivot
		* CFrame.Angles(angle, 0, 0)
		* CFrame.new(0, -(length + RideMotion.HANG_DISTANCE * scale), 0)
end

function RideMotion.sample(character: Model, now: number, scale: number): Motion?
	local kind = character:GetAttribute("RideKind") :: string?
	local from = character:GetAttribute("RideFrom") :: CFrame?
	local to = character:GetAttribute("RideTo") :: CFrame?
	local start = character:GetAttribute("RideStart") :: number?
	if not kind or not from or not to or not start then
		return nil
	end
	local elapsed = math.max(now - start, 0)

	if kind == "Hang" then
		local angle = RideMotion.getSwing(elapsed)
		local length = (character:GetAttribute("RideLength") :: number?) or 0
		local hang = RideMotion.getHang(to, length, angle, scale)
		local grab = math.clamp(elapsed / GRAB_SECONDS, 0, 1)
		return { cframe = from:Lerp(hang, grab), angle = angle, isHanging = true }
	end

	local seconds = (character:GetAttribute("RideSeconds") :: number?) or 1
	local time = math.clamp(elapsed / seconds, 0, 1)
	if kind == "Zip" then
		-- Speeds up at the start.
		local along = time * time * (2 - time)
		return { cframe = from:Lerp(to, along), angle = 0, isHanging = true }
	end
	local rise = Vector3.yAxis * 4 * FLY_HEIGHT * time * (1 - time)
	local flip = CFrame.Angles(-2 * math.pi * time, 0, 0)
	return {
		cframe = CFrame.new(from.Position:Lerp(to.Position, time) + rise) * to.Rotation * flip,
		angle = 0,
		flight = time,
		isHanging = false,
	}
end

return RideMotion
