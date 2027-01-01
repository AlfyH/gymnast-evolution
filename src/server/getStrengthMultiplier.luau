-- How much everything a player owns multiplies the strength they gain.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeotardService = require(script.Parent.Services.LeotardService)
local PetService = require(script.Parent.Services.PetService)
local Passes = require(ReplicatedStorage.Shared.Passes)

local function getStrengthMultiplier(player: Player): number
	return LeotardService.getMultiplier(player)
		* PetService.getMultiplier(player)
		* Passes.getBoost(player, "DoubleStrength")
end

return getStrengthMultiplier
