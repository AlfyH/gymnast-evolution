-- Body poses for each trick, as keyframes. TrickController applies them to the character.
--
-- Time runs from 0 (start) to 1 (finish). The body flips and travels between Takeoff and
-- Landing, and has its feet on the floor the rest of the time.
--
-- Angles are in degrees, and anything left out is 0 (standing straight, arms by the sides).
export type Pose = {
	Arms: number, -- raised forwards: 90 is straight ahead, 180 is overhead
	ArmsOut: number, -- raised sideways
	Elbows: number, -- bend
	Legs: number, -- raised forwards
	LegsOut: number, -- straddled sideways
	Split: number, -- left leg forwards and right leg back
	Knees: number, -- bend
	Waist: number, -- bend forwards; negative arches back
	Neck: number, -- chin to chest; negative looks up
}

type Keyframe = { Time: number, Pose: { [string]: number } }
export type TrickAnimation = { Takeoff: number, Landing: number, Keyframes: { Keyframe } }

local FIELDS = { "Arms", "ArmsOut", "Elbows", "Legs", "LegsOut", "Split", "Knees", "Waist", "Neck" }

local STAND = {}
local CROUCH = { Arms = -50, Legs = 55, Knees = 85, Waist = 25 }
local REACH = { Arms = 170, Waist = -8, Neck = -10 }
local TUCK = { Arms = 65, Elbows = 35, Legs = 115, Knees = 130, Waist = 30, Neck = 25 }
local TWIST = { Arms = 50, ArmsOut = -15, Elbows = 105, Waist = -6 }
local TWIST_TUCK = { Arms = 50, ArmsOut = -15, Elbows = 105, Legs = 95, Knees = 110, Waist = 20 }
local STAR = { ArmsOut = 125, LegsOut = 50, Waist = -10, Neck = -10 }
local HERO = { Arms = 25, ArmsOut = 55, Legs = 70, Knees = 105, Waist = 30, Neck = -25 }
local OPEN = { Arms = 110, ArmsOut = 25, Legs = 12 }
local ABSORB = { Arms = 80, ArmsOut = 20, Legs = 50, Knees = 75, Waist = 22 }
local FINISH = { Arms = 165, ArmsOut = 20, Waist = -8, Neck = -10 }

local animations: { [string]: TrickAnimation } = {
	Cartwheel = {
		Takeoff = 0.15,
		Landing = 0.85,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.15, Pose = { ArmsOut = 155 } },
			{ Time = 0.35, Pose = { ArmsOut = 165, LegsOut = 50 } },
			{ Time = 0.65, Pose = { ArmsOut = 165, LegsOut = 50 } },
			{ Time = 0.85, Pose = { ArmsOut = 150 } },
			{ Time = 1, Pose = STAND },
		},
	},
	FrontHandspring = {
		Takeoff = 0.18,
		Landing = 0.82,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.1, Pose = { Arms = 150, Legs = 20, Knees = 35 } },
			{ Time = 0.18, Pose = REACH },
			{ Time = 0.36, Pose = { Arms = 175, Split = 45, Waist = -5, Neck = -20 } },
			{ Time = 0.56, Pose = { Arms = 180, Waist = -25, Neck = -25 } },
			{ Time = 0.82, Pose = { Arms = 175, Waist = -15, Neck = -15 } },
			{ Time = 0.9, Pose = { Arms = 150, Legs = 25, Knees = 40 } },
			{ Time = 1, Pose = STAND },
		},
	},
	Backflip = {
		Takeoff = 0.25,
		Landing = 0.82,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.14, Pose = CROUCH },
			{ Time = 0.25, Pose = REACH },
			{ Time = 0.4, Pose = TUCK },
			{ Time = 0.62, Pose = TUCK },
			{ Time = 0.76, Pose = OPEN },
			{ Time = 0.82, Pose = { Arms = 95, ArmsOut = 20 } },
			{ Time = 0.9, Pose = ABSORB },
			{ Time = 1, Pose = STAND },
		},
	},
	FullTwist = {
		Takeoff = 0.22,
		Landing = 0.8,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.12, Pose = CROUCH },
			{ Time = 0.22, Pose = REACH },
			{ Time = 0.35, Pose = TWIST },
			{ Time = 0.62, Pose = TWIST },
			{ Time = 0.74, Pose = { Arms = 60, ArmsOut = 70 } },
			{ Time = 0.8, Pose = { Arms = 80, ArmsOut = 40 } },
			{ Time = 0.87, Pose = ABSORB },
			{ Time = 0.95, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
	DoubleDouble = {
		Takeoff = 0.17,
		Landing = 0.82,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.1, Pose = CROUCH },
			{ Time = 0.17, Pose = REACH },
			{ Time = 0.28, Pose = TWIST_TUCK },
			{ Time = 0.66, Pose = TUCK },
			{ Time = 0.76, Pose = OPEN },
			{ Time = 0.82, Pose = { Arms = 95, ArmsOut = 20 } },
			{ Time = 0.88, Pose = ABSORB },
			{ Time = 0.95, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
	DoubleLayout = {
		Takeoff = 0.16,
		Landing = 0.83,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.09, Pose = CROUCH },
			{ Time = 0.16, Pose = REACH },
			{ Time = 0.28, Pose = { Arms = 20, ArmsOut = 20, Waist = -18, Neck = -15 } },
			{ Time = 0.7, Pose = { Arms = 20, ArmsOut = 20, Waist = -18, Neck = -15 } },
			{ Time = 0.83, Pose = { Arms = 95, ArmsOut = 20 } },
			{ Time = 0.89, Pose = ABSORB },
			{ Time = 0.95, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
	TripleBack = {
		Takeoff = 0.15,
		Landing = 0.84,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.08, Pose = CROUCH },
			{ Time = 0.15, Pose = REACH },
			{ Time = 0.24, Pose = TUCK },
			{ Time = 0.7, Pose = TUCK },
			{ Time = 0.79, Pose = OPEN },
			{ Time = 0.84, Pose = { Arms = 95, ArmsOut = 20 } },
			{ Time = 0.9, Pose = ABSORB },
			{ Time = 0.95, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
	QuadTwist = {
		Takeoff = 0.15,
		Landing = 0.84,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.08, Pose = CROUCH },
			{ Time = 0.15, Pose = REACH },
			{ Time = 0.24, Pose = TWIST },
			{ Time = 0.7, Pose = TWIST },
			{ Time = 0.79, Pose = { Arms = 60, ArmsOut = 70 } },
			{ Time = 0.84, Pose = { Arms = 80, ArmsOut = 40 } },
			{ Time = 0.9, Pose = ABSORB },
			{ Time = 0.95, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
	TripleTriple = {
		Takeoff = 0.13,
		Landing = 0.86,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.07, Pose = CROUCH },
			{ Time = 0.13, Pose = REACH },
			{ Time = 0.22, Pose = TWIST_TUCK },
			{ Time = 0.5, Pose = TWIST },
			{ Time = 0.72, Pose = TUCK },
			{ Time = 0.81, Pose = OPEN },
			{ Time = 0.86, Pose = { Arms = 95, ArmsOut = 20 } },
			{ Time = 0.91, Pose = ABSORB },
			{ Time = 0.96, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
	-- Tuck, burst open like a star, drill, star again, then a superhero landing.
	SugarRushSupernova = {
		Takeoff = 0.1,
		Landing = 0.86,
		Keyframes = {
			{ Time = 0, Pose = STAND },
			{ Time = 0.07, Pose = { Arms = -70, Legs = 75, Knees = 115, Waist = 35 } },
			{ Time = 0.1, Pose = REACH },
			{ Time = 0.18, Pose = TUCK },
			{ Time = 0.32, Pose = TUCK },
			{ Time = 0.38, Pose = STAR },
			{ Time = 0.48, Pose = STAR },
			{ Time = 0.53, Pose = TWIST },
			{ Time = 0.65, Pose = TWIST },
			{ Time = 0.7, Pose = STAR },
			{ Time = 0.78, Pose = STAR },
			{ Time = 0.86, Pose = { Arms = 60, ArmsOut = 60 } },
			{ Time = 0.89, Pose = HERO },
			{ Time = 0.94, Pose = HERO },
			{ Time = 0.97, Pose = FINISH },
			{ Time = 1, Pose = STAND },
		},
	},
}

-- Used if a trick has no animation of its own: the body stays straight.
local DEFAULT: TrickAnimation = {
	Takeoff = 0,
	Landing = 1,
	Keyframes = { { Time = 0, Pose = STAND }, { Time = 1, Pose = STAND } },
}

-- Falling over instead of sticking the landing: sits down hard, rolls onto the back, then gets
-- up. Time runs from touching down (0) to standing again (1). Tilt leans the body back in
-- degrees, and Drop is how far the hips come down: 1 is lying on the floor.
local FALL: { { Time: number, Pose: { [string]: number }, Tilt: number, Drop: number } } = {
	{
		Time = 0.1,
		Pose = { Arms = 60, ArmsOut = 70, Legs = 30, Knees = 45, Waist = 15 },
		Tilt = 4,
		Drop = 0.07,
	},
	{
		Time = 0.25,
		Pose = { Arms = -45, ArmsOut = 25, Legs = 95, Knees = 30, Waist = 10, Neck = 10 },
		Tilt = 14,
		Drop = 0.67,
	},
	{
		Time = 0.38,
		Pose = { ArmsOut = 85, Legs = 45, Knees = 35, LegsOut = 12, Neck = 15 },
		Tilt = 80,
		Drop = 1,
	},
	{
		Time = 0.62,
		Pose = { ArmsOut = 75, Legs = 22, Knees = 28, LegsOut = 12, Neck = 5 },
		Tilt = 80,
		Drop = 1,
	},
	{
		Time = 0.72,
		Pose = { Arms = 45, ArmsOut = 20, Legs = 95, Knees = 70, Waist = 25 },
		Tilt = 25,
		Drop = 0.7,
	},
	{
		Time = 0.8,
		Pose = { Arms = 75, Legs = 110, Knees = 110, Waist = 30, Neck = -10 },
		Tilt = 0,
		Drop = 0.56,
	},
	{
		Time = 0.9,
		Pose = { Arms = 20, Legs = 55, Knees = 85, Waist = 25 },
		Tilt = 0,
		Drop = 0.23,
	},
	{ Time = 1, Pose = STAND, Tilt = 0, Drop = 0 },
}

local TrickAnimations = {}

local function smooth(alpha: number): number
	return alpha * alpha * (3 - 2 * alpha)
end

-- The pose at a time from 0 to 1, and how far through the flip the body is (also 0 to 1).
function TrickAnimations.sample(trickId: string, time: number): (Pose, number)
	local animation = animations[trickId] or DEFAULT
	local keyframes = animation.Keyframes

	local nextIndex = #keyframes
	for index = 2, #keyframes do
		if time <= keyframes[index].Time then
			nextIndex = index
			break
		end
	end
	local before, after = keyframes[nextIndex - 1], keyframes[nextIndex]
	local alpha = smooth(math.clamp((time - before.Time) / (after.Time - before.Time), 0, 1))

	local pose: any = {}
	for _, field in FIELDS do
		local from, to = before.Pose[field] or 0, after.Pose[field] or 0
		pose[field] = from + (to - from) * alpha
	end

	local flight = (time - animation.Takeoff) / (animation.Landing - animation.Takeoff)
	return pose, math.clamp(flight, 0, 1)
end

-- When a trick's feet leave the floor, from 0 to 1.
function TrickAnimations.getTakeoff(trickId: string): number
	return (animations[trickId] or DEFAULT).Takeoff
end

-- When a trick's feet touch down, from 0 to 1.
function TrickAnimations.getLanding(trickId: string): number
	return (animations[trickId] or DEFAULT).Landing
end

-- The pose, tilt and drop at a time from 0 to 1 during a fall after a trick (see FALL).
function TrickAnimations.sampleFall(trickId: string, time: number): (Pose, number, number)
	local landing = TrickAnimations.sample(trickId, TrickAnimations.getLanding(trickId))
	local before = { Time = 0, Pose = landing :: any, Tilt = 0, Drop = 0 }
	local after = FALL[#FALL]
	for _, keyframe in FALL do
		if time <= keyframe.Time then
			after = keyframe
			break
		end
		before = keyframe
	end
	local length = math.max(after.Time - before.Time, 0.001)
	local alpha = smooth(math.clamp((time - before.Time) / length, 0, 1))

	local pose: any = {}
	for _, field in FIELDS do
		local from, to = before.Pose[field] or 0, after.Pose[field] or 0
		pose[field] = from + (to - from) * alpha
	end
	return pose,
		before.Tilt + (after.Tilt - before.Tilt) * alpha,
		before.Drop + (after.Drop - before.Drop) * alpha
end

return TrickAnimations
