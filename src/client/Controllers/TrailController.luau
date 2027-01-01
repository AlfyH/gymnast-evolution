-- Summer's store, which sells running trails. The server puts them on players.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Trails = require(Shared:WaitForChild("Config"):WaitForChild("Trails"))
local StoreWindow = require(script.Parent.Parent:WaitForChild("StoreWindow"))
local buyTrail = Shared:WaitForChild("Remotes"):WaitForChild("BuyTrail") :: RemoteEvent

local TrailController = {}

function TrailController.start()
	local items = {}
	for tier, trail in Trails do
		items[tier] = {
			name = trail.Name,
			icon = trail.Icon,
			detail = string.rep("👟", tier), -- more shoes are faster
			cost = trail.Cost,
			color = trail.Color,
			accent = trail.Accent,
			rainbow = trail.Rainbow,
		}
	end
	StoreWindow.create({
		player = Players.LocalPlayer,
		title = "Summer's Trails",
		keeper = "Summer",
		tag = "TrailStore",
		items = items,
		ownedAttribute = "Trail",
		inUseAttribute = "TrailInUse",
		allOwnedSpeech = "You've got every trail. Nobody can catch you now!",
		onChoose = function(tier)
			buyTrail:FireServer(tier)
		end,
	})
end

return TrailController
