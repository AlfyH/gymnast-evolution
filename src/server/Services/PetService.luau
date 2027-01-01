-- Lobby: sells pets for wins at Cassie's store, and switches between owned ones.
-- Each player's game draws the pets itself, from the PetInUse attribute (see PetController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Shared = ReplicatedStorage.Shared
local Pets = require(Shared.Config.Pets)

local PetService = {}

-- How much the player's best pet multiplies strength gained, even while it isn't following.
function PetService.getMultiplier(player: Player): number
	local pet = Pets[DataService.getTier(player, "Pet")]
	return if pet then pet.Multiplier else 1
end

function PetService.start()
	-- Choosing one that isn't owned yet buys it first. Choosing 0 sends the pet home.
	Shared.Remotes.ChoosePet.OnServerEvent:Connect(function(player: Player, tier: unknown)
		if typeof(tier) ~= "number" then
			return
		end
		local pet = Pets[tier]
		if pet and tier > DataService.getTier(player, "Pet") then
			DataService.buyTier(player, "Pet", tier, pet.Cost)
		end
		if pet or tier == 0 then
			DataService.useTier(player, "Pet", tier)
		end
	end)
end

return PetService
