-- How high the middle of the body is when standing on ground at a height.
local function getStandingY(ground: number, humanoid: Humanoid, root: BasePart): number
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	return ground + legs + root.Size.Y / 2
end

return getStandingY
