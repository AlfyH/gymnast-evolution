-- Adds commas to a whole number: 1000000 becomes "1,000,000".
local function formatNumber(value: number): string
	local digits = string.format("%d", value)
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

return formatNumber
