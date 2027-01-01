-- Every color in turn, for particles, trails and gradients.
local points = {}
for step = 0, 6 do
	points[step + 1] = ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(step / 6, 0.75, 1))
end

return ColorSequence.new(points)
