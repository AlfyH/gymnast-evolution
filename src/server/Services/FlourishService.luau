-- Lobby: sells landing flourishes for wins at Freddie's store, and switches between owned ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Shared = ReplicatedStorage.Shared
local Flourishes = require(Shared.Config.Flourishes)

local FlourishService = {}

function FlourishService.start()
	-- Choosing one that isn't owned yet buys it first. Choosing 0 turns flourishes off.
	Shared.Remotes.ChooseFlourish.OnServerEvent:Connect(function(player: Player, tier: unknown)
		if typeof(tier) ~= "number" then
			return
		end
		local flourish = Flourishes[tier]
		if flourish and tier > DataService.getTier(player, "Flourish") then
			DataService.buyTier(player, "Flourish", tier, flourish.Cost)
		end
		if flourish or tier == 0 then
			DataService.useTier(player, "Flourish", tier)
		end
	end)
end

return FlourishService
