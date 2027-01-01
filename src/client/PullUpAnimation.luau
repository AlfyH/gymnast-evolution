-- The body's movement through one pull-up. TrainingController applies it to the character.
-- The arms aren't here: the server pins the hands to the bar, and they bend to follow.
local PULL_START, PULL_END = 0.15, 0.42 -- a strong pull
local LOWER_START, LOWER_END = 0.52, 0.95 -- and a slower, controlled lower

export type Frame = {
	Height: number, -- 0 hanging, 1 chin over the bar
	Lean: number, -- degrees the body leans back
	Legs: number, -- these are as in BodyPose
	Split: number,
	Knees: number,
	Ankles: number,
	Neck: number,
}

local PullUpAnimation = {}

local function smooth(from: number, to: number, value: number): number
	local alpha = math.clamp((value - from) / (to - from), 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

-- rep counts up through every pull-up: 2.5 is halfway through the third.
function PullUpAnimation.sample(rep: number): Frame
	local phase = rep % 1
	local height = smooth(PULL_START, PULL_END, phase) - smooth(LOWER_START, LOWER_END, phase)
	-- The legs drive forwards as the pull begins, then settle.
	local drive = smooth(0.08, 0.24, phase) - smooth(0.24, 0.5, phase)
	-- A gentle swing that never quite repeats, so it doesn't look mechanical.
	local sway = math.sin(rep * 2 * math.pi) + 0.5 * math.sin(rep * 1.3 * math.pi)

	return {
		Height = height,
		Lean = 4 + 10 * height + 2 * sway,
		Legs = 4 + 22 * drive + 10 * height + 2 * sway,
		Split = 5, -- one foot slightly in front, as if crossed
		Knees = 18 + 20 * drive + 50 * height,
		Ankles = -25,
		Neck = -18 + 12 * height,
	}
end

return PullUpAnimation
