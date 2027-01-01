-- What prizes are worked out from: the Wins of the best track section whose skill the player has
-- learnt and is strong enough for, times their aura and the 2x wins pass. 0 if they have none yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.Services.DataService)
local Shared = ReplicatedStorage.Shared
local Passes = require(Shared.Passes)
local Skills = require(Shared.Skills)
local Auras = require(Shared.Config.Auras)
local Sections = require(Shared.Config.Sections)
local Tricks = require(Shared.Config.Tricks)

local function getBestPayout(player: Player): number
	local best = 0
	for _, trick in Tricks do
		local section = Sections.List[trick.Section]
		if
			section
			and Skills.isLearnt(player, trick.Id)
			and DataService.getStrength(player) >= section.StrengthRequired
		then
			best = math.max(best, section.Wins)
		end
	end
	local aura = Auras[DataService.getTier(player, "Aura")]
	return best * (if aura then aura.Multiplier else 1) * Passes.getBoost(player, "DoubleWins")
end

return getBestPayout
