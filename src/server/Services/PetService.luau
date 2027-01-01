-- Lobby: sells pets for wins at Cassie's store, and switches between owned ones.
-- Each player's game draws the pets itself, from the PetInUse attribute (see PetController).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Shared = ReplicatedStorage.Shared
local UnicornPet = require(Shared.Config.UnicornPet)
local Passes = require(Shared.Passes)
local Pets = require(Shared.Config.Pets)

local PetService = {}

-- How much the player's best pet multiplies strength gained, even while it isn't following.
function PetService.getMultiplier(player: Player): number
	local pet = Pets[DataService.getTier(player, "Pet")]
	return math.max(
		if pet then pet.Multiplier else 1,
		if Passes.owns(player, "UnicornPet") then UnicornPet.Multiplier else 1
	)
end

-- Only one pet follows at a time, so the others stay home while the unicorn is out.
local function watchPlayer(player: Player)
	Passes.onChange(player, "UnicornPet", function()
		if Passes.isUsing(player, "UnicornPet") then
			DataService.useTier(player, "Pet", 0)
		end
	end)
end

function PetService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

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
		if
			pet
			and player:GetAttribute("PetInUse") == tier
			and Passes.isUsing(player, "UnicornPet")
		then
			DataService.setPassOff(player, "UnicornPet", true)
		end
	end)
end

return PetService
