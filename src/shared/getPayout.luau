-- How many wins a track section's win pad pays a player, including their aura's multiplier.
local Config = script.Parent:WaitForChild("Config")
local Auras = require(Config:WaitForChild("Auras"))
local Sections = require(Config:WaitForChild("Sections"))

local function getPayout(player: Player, sectionNumber: number): number
	local aura = Auras[(player:GetAttribute("Aura") :: number?) or 0]
	return Sections.List[sectionNumber].Wins * (if aura then aura.Multiplier else 1)
end

return getPayout
