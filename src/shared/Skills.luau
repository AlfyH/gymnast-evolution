-- Skill progress: how many times a player has done each trick, until it is mastered.
-- Stored as attributes on the player. Only the server changes them; clients read them.
local Tricks = require(script.Parent.Config.Tricks)

local Skills = {}

local function attributeName(trick: Tricks.Trick): string
	return "Skill_" .. trick.Id
end

function Skills.getProgress(player: Player, trick: Tricks.Trick): number
	return (player:GetAttribute(attributeName(trick)) :: number?) or 0
end

function Skills.isMastered(player: Player, trick: Tricks.Trick): boolean
	return Skills.getProgress(player, trick) >= trick.RepsToMaster
end

-- Server only.
function Skills.addRep(player: Player, trick: Tricks.Trick)
	local progress = math.min(Skills.getProgress(player, trick) + 1, trick.RepsToMaster)
	player:SetAttribute(attributeName(trick), progress)
end

return Skills
