-- Pull-up bar settings: strength gained and how often.
return {
	StrengthPerRep = 1, -- before any upgrades (see Bars and Leotards)
	SecondsPerRep = 2,
	MaxSeconds = 180, -- on the pull-up bar before letting go, so that it can't be left running
	PowerRepEvery = 10, -- pull-ups in a row for a power pull-up, on the bars that have them

	-- Pose, in studs for a default-height avatar (scaled for taller/shorter ones).
	HangDistance = 2.6, -- how far the body's centre hangs below the bar
	PullHeight = 1.7, -- how far the body rises on each rep
	BodyOffset = 0.8, -- how far the body sits back from the bar
	GripHalfWidth = 1, -- distance from the body's centre to each hand
}
