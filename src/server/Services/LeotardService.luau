-- Lobby: sells leotards for wins, and dresses players in their best one, or the VIP one.
-- Shop stands are parts tagged "LeotardStand" with a "Tier" attribute (position in Config.Leotards).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local LeotardStyle = require(ReplicatedStorage.Shared.LeotardStyle)
local Leotards = require(ReplicatedStorage.Shared.Config.Leotards)
local Passes = require(ReplicatedStorage.Shared.Passes)
local VipLeotard = require(ReplicatedStorage.Shared.Config.VipLeotard)

local STAND_TAG = "LeotardStand"

-- Together these are everything but the head, hands and feet, on R15 and R6 avatars.
local BODY_PARTS = {
	"UpperTorso",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"RightUpperLeg",
	"RightLowerLeg",
	"Torso",
	"Left Leg",
	"Right Leg",
}
local ACCENT_PARTS = {
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"RightUpperArm",
	"RightLowerArm",
	"Left Arm",
	"Right Arm",
}

-- Clothing that would hide the leotard.
local CLOTHING_ACCESSORIES = {
	[Enum.AccessoryType.TShirt] = true,
	[Enum.AccessoryType.Shirt] = true,
	[Enum.AccessoryType.Pants] = true,
	[Enum.AccessoryType.Jacket] = true,
	[Enum.AccessoryType.Sweater] = true,
	[Enum.AccessoryType.Shorts] = true,
	[Enum.AccessoryType.DressSkirt] = true,
}

local LeotardService = {}

-- How much the player's leotard multiplies strength gained from training.
function LeotardService.getMultiplier(player: Player): number
	local leotard = Leotards[DataService.getTier(player, "Leotard")]
	return if leotard then leotard.Multiplier else 1
end

local function findParts(model: Instance, names: { string }): { BasePart }
	local parts = {}
	for _, name in names do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	return parts
end

local function dress(player: Player)
	local character = player.Character
	local leotard = if Passes.isUsing(player, "VIP")
		then VipLeotard
		else Leotards[DataService.getTier(player, "Leotard")]
	if not character or not leotard then
		return -- no leotard yet, so keep the player's own outfit
	end

	for _, item in character:GetChildren() do
		if
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or (item:IsA("Accessory") and CLOTHING_ACCESSORIES[item.AccessoryType])
		then
			item:Destroy()
		end
	end
	LeotardStyle.apply(
		findParts(character, BODY_PARTS),
		findParts(character, ACCENT_PARTS),
		leotard
	)
end

local function watchPlayer(player: Player)
	player.CharacterAppearanceLoaded:Connect(function()
		dress(player)
	end)
	-- Fires when progress loads and when a leotard is bought.
	player:GetAttributeChangedSignal("Leotard"):Connect(function()
		dress(player)
	end)
	local wasVip = Passes.isUsing(player, "VIP")
	Passes.onChange(player, "VIP", function()
		local isVip = Passes.isUsing(player, "VIP")
		if wasVip and not isVip and DataService.getTier(player, "Leotard") == 0 then
			player:LoadCharacterAsync() -- puts their own outfit back on
		elseif wasVip ~= isVip then
			dress(player)
		end
		wasVip = isVip
	end)
	dress(player)
end

local function setUpStand(stand: Instance)
	local tier = stand:GetAttribute("Tier") :: number
	local leotard = Leotards[tier]
	if not leotard then
		warn(`{stand:GetFullName()} needs a Tier attribute matching a leotard`)
		return
	end

	-- The display leotard sits beside the stand, in the same model.
	local display = stand.Parent :: Instance
	LeotardStyle.apply(
		findParts(display, { "Torso" }),
		findParts(display, { "Hips", "LeftSleeve", "RightSleeve" }),
		leotard
	)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.ObjectText = `{leotard.Name} Leotard`
	prompt.ActionText = `🛒 Buy: 🏆 {leotard.Cost}`
	prompt.HoldDuration = 0.5
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		DataService.buyTier(player, "Leotard", tier, leotard.Cost)
	end)
	prompt.Parent = stand
end

function LeotardService.start()
	CollectionService:GetInstanceAddedSignal(STAND_TAG):Connect(setUpStand)
	for _, stand in CollectionService:GetTagged(STAND_TAG) do
		setUpStand(stand)
	end

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return LeotardService
