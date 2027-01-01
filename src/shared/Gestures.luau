-- The swipes that keep a gymnast on their feet during a trick. Each skill always has the same
-- ones, in Config.Tricks.
local Gestures = {}

export type Gesture = "Up" | "Down" | "Left" | "Right"

Gestures.ICONS =
	{ Up = "⬆️", Down = "⬇️", Left = "⬅️", Right = "➡️" } :: { [Gesture]: string }

-- The trick is slowed down to last at least this long, so that there's time to do them all.
-- There's a little less time once the skill has been learnt.
local LEARNING = { base = 1, each = 0.9 }
local LEARNT = { base = 0.9, each = 0.6 }

function Gestures.getSeconds(seconds: number, count: number, isLearnt: boolean): number
	local pace = if isLearnt then LEARNT else LEARNING
	return math.max(seconds, pace.base + pace.each * count)
end

return Gestures
