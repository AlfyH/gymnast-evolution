-- Track sections, nearest first.
return {
	-- StrengthRequired: needed to open the gate.
	-- StrengthPerTrick: gained for each trick, before the leotard multiplier.
	-- Wins: what the lobby's games base their prizes on, once its skill is learnt.
	List = {
		{ Name = "Beginner", StrengthRequired = 0, StrengthPerTrick = 1, Wins = 1 },
		{ Name = "Intermediate", StrengthRequired = 50, StrengthPerTrick = 2, Wins = 5 },
		{ Name = "Advanced", StrengthRequired = 200, StrengthPerTrick = 4, Wins = 18 },
		{ Name = "Elite", StrengthRequired = 600, StrengthPerTrick = 8, Wins = 45 },
		{ Name = "Champion", StrengthRequired = 1500, StrengthPerTrick = 15, Wins = 120 },
		{ Name = "Master", StrengthRequired = 6000, StrengthPerTrick = 30, Wins = 300 },
		{ Name = "Legend", StrengthRequired = 25000, StrengthPerTrick = 60, Wins = 750 },
		{ Name = "Mythic", StrengthRequired = 100000, StrengthPerTrick = 120, Wins = 1800 },
		{ Name = "Superstar", StrengthRequired = 350000, StrengthPerTrick = 250, Wins = 4500 },
		{ Name = "IMPOSSIBLE", StrengthRequired = 1000000, StrengthPerTrick = 500, Wins = 12000 },
	},
}
