-- Lobby: sells combo flourishes for wins at Skye's store, and switches between owned ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Shared = ReplicatedStorage.Shared
local ComboFlourishes = require(Shared.Config.ComboFlourishes)

local ComboFlourishService = {}

function ComboFlourishService.start()
	-- Choosing one that isn't owned yet buys it first. Choosing 0 turns them off.
	Shared.Remotes.ChooseComboFlourish.OnServerEvent:Connect(function(player: Player, tier: unknown)
		if typeof(tier) ~= "number" then
			return
		end
		local flourish = ComboFlourishes[tier]
		if flourish and tier > DataService.getTier(player, "ComboFlourish") then
			DataService.buyTier(player, "ComboFlourish", tier, flourish.Cost)
		end
		if flourish or tier == 0 then
			DataService.useTier(player, "ComboFlourish", tier)
		end
	end)
end

return ComboFlourishService
