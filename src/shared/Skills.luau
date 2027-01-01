-- Skill progress: how many times a player has done each trick in its track section.
-- Stored as attributes on the player. Only the server changes them; clients read them.
local Tricks = require(script.Parent:WaitForChild("Config"):WaitForChild("Tricks"))

local Skills = {}

-- At this many, the skill joins the player's index and works on the freestyle mat.
Skills.REPS_TO_LEARN = 10

-- Whether a name is a trick's Id, and not a piece of equipment's.
function Skills.isTrick(name: string): boolean
	for _, trick in Tricks do
		if trick.Id == name then
			return true
		end
	end
	return false
end

-- Players stop being shown hints once they have learnt this many.
Skills.BEGINNER_UNTIL = 2

-- The most skills in one routine.
Skills.MAX_ROUTINE = 10

function Skills.getReps(player: Player, trickId: string): number
	return (player:GetAttribute("Skill_" .. trickId) :: number?) or 0
end

function Skills.isLearnt(player: Player, trickId: string): boolean
	return Skills.getReps(player, trickId) >= Skills.REPS_TO_LEARN
end

-- Whether to show the player hints on how to play. Lasts until they have learnt a couple of skills,
-- so that they have also been shown the win pads and the freestyle mat.
function Skills.isBeginner(player: Player): boolean
	local learnt = 0
	for _, trick in Tricks do
		if Skills.isLearnt(player, trick.Id) then
			learnt += 1
		end
	end
	return learnt < Skills.BEGINNER_UNTIL
end

-- Server only. Use DataService.addSkillRep to give progress, so that it is saved.
function Skills.setReps(player: Player, trickId: string, reps: number)
	player:SetAttribute("Skill_" .. trickId, reps)
end

return Skills
