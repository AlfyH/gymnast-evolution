-- Lobby: sells pull-up bar upgrades for wins. Each player has their own bar level.
-- Upgrade stands are parts tagged "BarUpgrade".
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Config = ReplicatedStorage.Shared.Config
local Bars = require(Config.Bars)
local TrainingConfig = require(Config.Training)

local STAND_TAG = "BarUpgrade"

local BarService = {}

function BarService.getStrengthPerRep(player: Player): number
	local bar = Bars[DataService.getTier(player, "Bar")]
	return if bar then bar.StrengthPerRep else TrainingConfig.StrengthPerRep
end

local function buyNext(player: Player)
	local tier = DataService.getTier(player, "Bar") + 1
	local bar = Bars[tier]
	if bar then
		DataService.buyTier(player, "Bar", tier, bar.Cost)
	end
end

local function setUpStand(stand: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.ObjectText = "Pull-up bar"
	prompt.ActionText = "Upgrade"
	prompt.HoldDuration = 0.5
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(buyNext)
	prompt.Parent = stand
end

function BarService.start()
	CollectionService:GetInstanceAddedSignal(STAND_TAG):Connect(setUpStand)
	for _, stand in CollectionService:GetTagged(STAND_TAG) do
		setUpStand(stand)
	end
end

return BarService
