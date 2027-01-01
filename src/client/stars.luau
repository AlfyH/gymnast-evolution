-- Progress as a row of stars, for players who can't read numbers: 3 of 10 is three gold stars
-- and seven empty circles.
local function stars(done: number, total: number): string
	done = math.clamp(done, 0, total)
	return string.rep("⭐", done) .. string.rep("⚪", total - done)
end

return stars
