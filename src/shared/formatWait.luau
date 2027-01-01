-- Shows seconds left as minutes and seconds, such as 2:05.
local function formatWait(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", left // 60, left % 60)
end

return formatWait
