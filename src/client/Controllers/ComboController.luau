-- Combos (see Combos): a count over each landing, effects in the air from the third trick on, and
-- Skye's store, which sells better effects than the free one. During show time there are also
-- fireworks high above.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combos = require(Shared:WaitForChild("Combos"))
local ComboFlourishes = require(Shared:WaitForChild("Config"):WaitForChild("ComboFlourishes"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local rainbow = require(Shared:WaitForChild("rainbow"))
local Remotes = Shared:WaitForChild("Remotes")
local comboLanded = Remotes:WaitForChild("ComboLanded") :: RemoteEvent
local chooseComboFlourish = Remotes:WaitForChild("ChooseComboFlourish") :: RemoteEvent

local Client = script.Parent.Parent
local LandingEffects = require(Client:WaitForChild("LandingEffects"))
local StoreWindow = require(Client:WaitForChild("StoreWindow"))
local Theme = require(Client:WaitForChild("Theme"))
local TrickAnimations = require(Client:WaitForChild("TrickAnimations"))
local popUp = require(Client:WaitForChild("popUp"))

-- For players who haven't bought any.
local FREE: ComboFlourishes.ComboFlourish = {
	Name = "Sprinkles",
	Icon = "✨",
	Cost = 0,
	Color = Theme.PINK,
	Accent = Theme.YELLOW,
	Sparkles = 14,
}
local COUNT_COLORS = { Theme.PINK, Theme.YELLOW, Theme.BLUE, Theme.GREEN }
local ABOVE_HEAD = Vector3.yAxis * 7 -- clear of the "+strength"
local MOST_FIREWORKS = 6 -- for each trick, during show time
local FIREWORK_SECONDS = 0.18 -- between them
local PREVIEW_SECONDS = 1.5 -- when picking one in the store
-- Hands and feet, on both kinds of body.
local RIBBON_PARTS = {
	"LeftHand",
	"RightHand",
	"LeftFoot",
	"RightFoot",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}

local ComboController = {}

local function getFlourish(player: Player): ComboFlourishes.ComboFlourish?
	if ((player:GetAttribute("ComboFlourish") :: number?) or 0) == 0 then
		return FREE
	end
	return ComboFlourishes[(player:GetAttribute("ComboFlourishInUse") :: number?) or 0]
end

local function getColors(flourish: ComboFlourishes.ComboFlourish): ColorSequence
	return if flourish.Rainbow then rainbow else ColorSequence.new(flourish.Color, flourish.Accent)
end

local function addRibbon(part: BasePart, colors: ColorSequence, seconds: number): { Instance }
	local top = Instance.new("Attachment")
	top.Position = Vector3.yAxis * (-part.Size.Y / 2 + 0.35)
	top.Parent = part
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.yAxis * (-part.Size.Y / 2 - 0.15)
	bottom.Parent = part

	local ribbon = Instance.new("Trail")
	ribbon.Attachment0 = top
	ribbon.Attachment1 = bottom
	ribbon.Color = colors
	ribbon.Lifetime = seconds
	ribbon.Transparency = NumberSequence.new(0.1, 1)
	ribbon.LightEmission = 0.2
	ribbon.FaceCamera = true
	ribbon.Parent = part
	return { ribbon, top, bottom }
end

local function addSparkles(root: BasePart, colors: ColorSequence, rate: number): { Instance }
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Color = colors
	sparkles.Rate = rate
	sparkles.Lifetime = NumberRange.new(0.5, 1)
	sparkles.Speed = NumberRange.new(2, 6)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Size = NumberSequence.new(0.5, 0)
	sparkles.LightEmission = 0.3
	sparkles.Parent = root
	return { sparkles }
end

-- Follows the body around. Returns a function that ends it, leaving what's there to fade away.
local function startFlying(character: Model, flourish: ComboFlourishes.ComboFlourish): () -> ()
	local colors = getColors(flourish)
	local effects: { Instance } = {}
	local function add(new: { Instance })
		table.move(new, 1, #new, #effects + 1, effects)
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if flourish.Sparkles and root and root:IsA("BasePart") then
		add(addSparkles(root, colors, flourish.Sparkles))
	end
	for _, name in if flourish.Ribbons then RIBBON_PARTS else {} do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			add(addRibbon(part, colors, flourish.Ribbons :: number))
		end
	end

	return function()
		for _, effect in effects do
			if effect:IsA("ParticleEmitter") or effect:IsA("Trail") then
				effect.Enabled = false
			end
			Debris:AddItem(effect, 2)
		end
	end
end

-- At the top of the trick.
local function burst(position: Vector3, flourish: ComboFlourishes.ComboFlourish)
	local shades = if flourish.Rainbow then 6 else 2
	local function getColor(index: number): Color3
		if flourish.Rainbow then
			return Color3.fromHSV(index / shades, 0.7, 1)
		end
		return if index % 2 == 1 then flourish.Color else flourish.Accent
	end

	for index = 1, shades do
		if flourish.Confetti then
			local count = math.ceil(flourish.Confetti / shades)
			LandingEffects.confetti(position, getColor(index), count)
		end
		if flourish.Bubbles then
			local count = math.ceil(flourish.Bubbles / shades)
			LandingEffects.bubbles(position, getColor(index), count)
		end
	end
	for index = 1, flourish.Fireworks or 0 do
		local angle = index / (flourish.Fireworks :: number) * 2 * math.pi
		local offset = Vector3.new(math.cos(angle) * 7, 2, math.sin(angle) * 7)
		LandingEffects.firework(position + offset, getColor(index))
	end
end

-- Goes off high over a gymnast in the show, with more for longer combos.
local function showFireworks(position: Vector3, count: number)
	for index = 1, math.min(count - Combos.SHORTEST + 2, MOST_FIREWORKS) do
		task.delay((index - 1) * FIREWORK_SECONDS, function()
			local offset =
				Vector3.new(math.random(-16, 16), math.random(13, 20), math.random(-16, 16))
			LandingEffects.firework(position + offset, Color3.fromHSV(math.random(), 0.65, 1))
		end)
	end
end

local function watchCharacter(player: Player, character: Model)
	local stop: (() -> ())? = nil
	local function finish()
		if stop then
			stop()
			stop = nil
		end
	end

	character:GetAttributeChangedSignal("TrickStart"):Connect(function()
		finish()
		local startTime = character:GetAttribute("TrickStart") :: number?
		local trickId = character:GetAttribute("TrickId") :: string?
		local seconds = character:GetAttribute("TrickSeconds") :: number?
		local count = (character:GetAttribute("TrickCombo") :: number?) or 0
		if not startTime or not trickId or not seconds or count < Combos.SHORTEST then
			return
		end
		local from = character:GetAttribute("TrickFrom") :: CFrame?
		local floor = if from then TrickFloor.find(from.Position) else nil
		if
			from
			and floor
			and TrickFloor.isFreestyle(floor)
			and Workspace:GetAttribute("ShowEndsAt")
		then
			showFireworks(from.Position, count)
		end
		local flourish = getFlourish(player)
		if not flourish then
			return
		end

		local function isStillGoing(): boolean
			return character.Parent ~= nil and character:GetAttribute("TrickStart") == startTime
		end
		local takeoff = TrickAnimations.getTakeoff(trickId) * seconds
		local landing = TrickAnimations.getLanding(trickId) * seconds
		task.wait(takeoff)
		if not isStillGoing() then
			return
		end
		stop = startFlying(character, flourish)
		task.wait((landing - takeoff) / 2)
		local root = character:FindFirstChild("HumanoidRootPart")
		if not isStillGoing() then
			return
		end
		if root and root:IsA("BasePart") then
			burst(root.Position, flourish)
		end
		task.wait((landing - takeoff) / 2)
		if isStillGoing() then
			finish()
		end
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		watchCharacter(player, player.Character)
	end
end

-- What a flourish does, in pictures.
local function getPictures(flourish: ComboFlourishes.ComboFlourish): string
	return "🤸"
		.. (if flourish.Sparkles then "✨" else "")
		.. (if flourish.Ribbons then "🎀" else "")
		.. (if flourish.Confetti then "🎊" else "")
		.. (if flourish.Bubbles then "🔵" else "")
		.. (if flourish.Fireworks then "🎆" else "")
end

local function createStore(player: Player)
	local items = {}
	for tier, flourish in ComboFlourishes do
		items[tier] = {
			name = flourish.Name,
			icon = flourish.Icon,
			detail = `🔥 x{Combos.SHORTEST} ➜ {getPictures(flourish)}`,
			cost = flourish.Cost,
			color = flourish.Color,
			accent = flourish.Accent,
			rainbow = flourish.Rainbow,
		}
	end
	StoreWindow.create({
		player = player,
		title = "Skye's Combo Flourishes",
		tag = "ComboStore",
		items = items,
		ownedAttribute = "ComboFlourish",
		inUseAttribute = "ComboFlourishInUse",
		allOwnedSpeech = "You have them all. The sky is yours!",
		onChoose = function(tier)
			chooseComboFlourish:FireServer(tier)
		end,
	})
end

-- Shows one off when it is picked in the store.
local function preview(player: Player)
	local flourish = ComboFlourishes[(player:GetAttribute("ComboFlourishInUse") :: number?) or 0]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if flourish and character and root and root:IsA("BasePart") then
		local stop = startFlying(character, flourish)
		burst(root.Position + Vector3.yAxis * 3, flourish)
		task.delay(PREVIEW_SECONDS, stop)
	end
end

function ComboController.start()
	local player = Players.LocalPlayer
	Players.PlayerAdded:Connect(watchPlayer)
	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end

	comboLanded.OnClientEvent:Connect(function(count: number, position: Vector3)
		local color = COUNT_COLORS[count % #COUNT_COLORS + 1]
		popUp(position + ABOVE_HEAD, `🔥 x{count}`, color, math.min(1.4 + count * 0.15, 3))
	end)

	player:WaitForChild("leaderstats") -- progress has loaded once this exists
	createStore(player)
	player:GetAttributeChangedSignal("ComboFlourishInUse"):Connect(function()
		preview(player)
	end)
end

return ComboController
