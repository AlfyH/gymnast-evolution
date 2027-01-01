-- Skill progress: how many times a player has done each trick in its track section.
-- Stored as attributes on the player. Only the server changes them; clients read them.
local Skills = {}

-- At this many, the skill joins the player's index and works on the freestyle mat.
Skills.REPS_TO_LEARN = 10

-- The most skills in one routine.
Skills.MAX_ROUTINE = 10

function Skills.getReps(player: Player, trickId: string): number
	return (player:GetAttribute("Skill_" .. trickId) :: number?) or 0
end

function Skills.isLearnt(player: Player, trickId: string): boolean
	return Skills.getReps(player, trickId) >= Skills.REPS_TO_LEARN
end

-- Server only. Use DataService.addSkillRep to give progress, so that it is saved.
function Skills.setReps(player: Player, trickId: string, reps: number)
	player:SetAttribute("Skill_" .. trickId, reps)
end

return Skills
