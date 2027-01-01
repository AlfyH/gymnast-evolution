-- Freddie's store, and the landing flourishes it sells: a pose and effects after each trick.
-- Moving or starting another trick ends the pose early, so flourishes never slow anyone down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Flourishes = require(Shared:WaitForChild("Config"):WaitForChild("Flourishes"))
local Skills = require(Shared:WaitForChild("Skills"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local chooseFlourish = Shared:WaitForChild("Remotes"):WaitForChild("ChooseFlourish") :: RemoteEvent

local Client = script.Parent.Parent
local BodyPose = require(Client:WaitForChild("BodyPose"))
local LandingEffects = require(Client:WaitForChild("LandingEffects"))
local StoreWindow = require(Client:WaitForChild("StoreWindow"))

local POSE_SECONDS = 1.2
local BLEND_IN = 0.15
local BLEND_OUT = 0.3
local MOVING_SPEED = 3 -- studs per second

local FlourishController = {}
local posing: { [Model]: { pose: BodyPose.Pose, startTime: number } } = {}

local function playEffects(flourish: Flourishes.Flourish, position: Vector3)
	-- The color for one of several pieces.
	local function getColor(index: number, count: number): Color3
		if flourish.Rainbow then
			return Color3.fromHSV(index / count, 0.7, 1)
		end
		return if index % 2 == 1 then flourish.Color else flourish.Accent
	end

	local shades = if flourish.Rainbow then 6 else 2
	for index = 1, shades do
		local color = getColor(index, shades)
		if flourish.Confetti then
			LandingEffects.confetti(position, color, math.ceil(flourish.Confetti / shades))
		end
		if flourish.Bubbles then
			LandingEffects.bubbles(position, color, math.ceil(flourish.Bubbles / shades))
		end
	end
	if flourish.Rings then
		local colors = {}
		for index = 1, flourish.Rings do
			colors[index] = getColor(index, flourish.Rings)
		end
		LandingEffects.shockwave(position, colors)
	end
	if flourish.Spotlight then
		LandingEffects.spotlight(position, flourish.Color)
	end
	for index = 1, flourish.Fireworks or 0 do
		task.delay((index - 1) * 0.15, function()
			local offset =
				Vector3.new(math.random(-12, 12), math.random(8, 14), math.random(-12, 12))
			LandingEffects.firework(
				position + offset,
				getColor(index, flourish.Fireworks :: number)
			)
		end)
	end
end

local function play(player: Player, character: Model, position: Vector3, withPose: boolean)
	local flourish = Flourishes[(player:GetAttribute("FlourishInUse") :: number?) or 0]
	if not flourish then
		return
	end
	playEffects(flourish, position)
	if withPose then
		posing[character] = { pose = flourish.Pose :: any, startTime = os.clock() }
	end
end

local function watchCharacter(player: Player, character: Model)
	local landing: CFrame? = nil
	local trickId = ""
	character:GetAttributeChangedSignal("TrickStart"):Connect(function()
		local isLinked = character:GetAttribute("TrickStart") ~= nil
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local hasFallen = not isLinked and character:GetAttribute("TrickFalls") ~= nil
		-- Only for skills they have learnt, including the go that learns it.
		local isLearnt = Skills.isLearnt(player, trickId)
		if landing and isLearnt and not hasFallen and humanoid and humanoid.Health > 0 then
			-- Outside the track, a chain or routine only gets a flourish after its last trick.
			if not (isLinked and TrickFloor.isFreeChoice(landing.Position)) then
				-- There's no time to pose when the next trick starts straight away.
				play(player, character, landing.Position, not isLinked)
			end
		end
		landing = if isLinked then character:GetAttribute("TrickTo") :: CFrame? else nil
		trickId = (character:GetAttribute("TrickId") :: string?) or ""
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

local function updatePoses()
	for character, current in posing do
		local time = os.clock() - current.startTime
		local root = character:FindFirstChild("HumanoidRootPart")
		if character:GetAttribute("TrickStart") ~= nil then
			posing[character] = nil -- TrickController is posing them now
		elseif
			time >= POSE_SECONDS
			or not root
			or not root:IsA("BasePart")
			or root.AssemblyLinearVelocity.Magnitude > MOVING_SPEED
		then
			posing[character] = nil
			BodyPose.clear(character)
		else
			local weight = math.min(time / BLEND_IN, (POSE_SECONDS - time) / BLEND_OUT, 1)
			BodyPose.apply(character, current.pose, weight)
		end
	end
end

-- What a flourish does, in pictures.
local function getPictures(flourish: Flourishes.Flourish): string
	return "🤸"
		.. (if flourish.Confetti then "🎊" else "")
		.. (if flourish.Bubbles then "🔵" else "")
		.. (if flourish.Rings then "💥" else "")
		.. (if flourish.Fireworks then "🎆" else "")
		.. (if flourish.Spotlight then "🔦" else "")
end

local function createStore(player: Player)
	local items = {}
	for tier, flourish in Flourishes do
		items[tier] = {
			name = flourish.Name,
			icon = flourish.Icon,
			detail = getPictures(flourish),
			cost = flourish.Cost,
			color = flourish.Color,
			accent = flourish.Accent,
			rainbow = flourish.Rainbow,
		}
	end
	StoreWindow.create({
		player = player,
		title = "Freddie's Flourishes",
		tag = "FlourishStore",
		items = items,
		ownedAttribute = "Flourish",
		inUseAttribute = "FlourishInUse",
		allOwnedSpeech = "That's every flourish I know. Take a bow!",
		onChoose = function(tier)
			chooseFlourish:FireServer(tier)
		end,
	})
end

function FlourishController.start()
	local player = Players.LocalPlayer
	Players.PlayerAdded:Connect(watchPlayer)
	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end
	Players.PlayerRemoving:Connect(function(leaving)
		if leaving.Character then
			posing[leaving.Character] = nil
		end
	end)
	-- After Roblox's own animations have run for this frame, so that the pose wins.
	RunService.PreSimulation:Connect(updatePoses)

	player:WaitForChild("leaderstats") -- progress has loaded once this exists
	createStore(player)

	-- Show a flourish off when it is picked in the store.
	player:GetAttributeChangedSignal("FlourishInUse"):Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and root and root:IsA("BasePart") then
			play(player, character, root.Position, true)
		end
	end)
end

return FlourishController
