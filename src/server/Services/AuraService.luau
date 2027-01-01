-- Lobby: sells auras for wins at Beth's store, and puts the one each player picked around them.
-- Their best one multiplies their wins whichever they show (see getBestPayout).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local AuraStyle = require(script.Parent.Parent.AuraStyle)
local Shared = ReplicatedStorage.Shared
local Auras = require(Shared.Config.Auras)

local AuraService = {}

local function showAura(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		AuraStyle.apply(character, root, Auras[(player:GetAttribute("AuraInUse") :: number?) or 0])
	end
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		showAura(player)
	end)
	-- Fires when progress loads and when another aura is picked.
	player:GetAttributeChangedSignal("AuraInUse"):Connect(function()
		showAura(player)
	end)
	showAura(player)
end

function AuraService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	-- Choosing one that isn't owned yet buys it first. Choosing 0 shows none.
	Shared.Remotes.BuyAura.OnServerEvent:Connect(function(player: Player, tier: unknown)
		if typeof(tier) ~= "number" then
			return
		end
		local aura = Auras[tier]
		if aura and tier > DataService.getTier(player, "Aura") then
			DataService.buyTier(player, "Aura", tier, aura.Cost)
		end
		if aura or tier == 0 then
			DataService.useTier(player, "Aura", tier)
		end
	end)
end

return AuraService
