-- Beth's aura store, and the orbs that circle players wearing the better auras.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Config"):WaitForChild("Auras"))
local StoreWindow = require(script.Parent.Parent:WaitForChild("StoreWindow"))
local buyAura = Shared:WaitForChild("Remotes"):WaitForChild("BuyAura") :: RemoteEvent

local ORB_TAG = "AuraOrb"
local ORB_RADIUS = 3
local ORB_SECONDS = 3 -- to go around once

local AuraController = {}

local function animateOrbs()
	RunService.Heartbeat:Connect(function()
		local turns = os.clock() / ORB_SECONDS
		for _, weld in CollectionService:GetTagged(ORB_TAG) do
			if weld:IsA("Weld") then
				local place = (weld:GetAttribute("Place") :: number?) or 0
				local height = math.sin((turns + place * 2) * 2 * math.pi) * 0.8
				weld.C0 = CFrame.Angles(0, (turns + place) * 2 * math.pi, 0)
					* CFrame.new(ORB_RADIUS, height, 0)
			end
		end
	end)
end

function AuraController.start()
	animateOrbs()

	local items = {}
	for tier, aura in Auras do
		items[tier] = {
			name = aura.Name,
			icon = aura.Icon,
			detail = `🏆 x{aura.Multiplier}`,
			cost = aura.Cost,
			color = aura.Color,
			accent = aura.Accent,
			rainbow = aura.Rainbow,
		}
	end
	StoreWindow.create({
		player = Players.LocalPlayer,
		title = "Beth's Auras",
		keeper = "Beth",
		tag = "AuraStore",
		items = items,
		ownedAttribute = "Aura",
		inUseAttribute = "AuraInUse",
		allOwnedSpeech = "You have every aura I make. You look amazing!",
		onChoose = function(tier)
			buyAura:FireServer(tier)
		end,
	})
end

return AuraController
