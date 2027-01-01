-- Lobby: sells auras for wins at Beth's store, and puts players' best one around them.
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
		AuraStyle.apply(character, root, Auras[DataService.getTier(player, "Aura")])
	end
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		showAura(player)
	end)
	-- Fires when progress loads and when an aura is bought.
	player:GetAttributeChangedSignal("Aura"):Connect(function()
		showAura(player)
	end)
	showAura(player)
end

function AuraService.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	Shared.Remotes.BuyAura.OnServerEvent:Connect(function(player: Player, tier: unknown)
		local aura = if typeof(tier) == "number" then Auras[tier] else nil
		if aura then
			DataService.buyTier(player, "Aura", tier :: number, aura.Cost)
		end
	end)
end

return AuraService
