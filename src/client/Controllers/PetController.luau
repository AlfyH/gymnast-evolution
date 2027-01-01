-- Cassie's store, and the pets that trot along beside their owners.
-- Every player's game draws everyone's pets itself, so they move smoothly.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Config"):WaitForChild("Pets"))
local UnicornPet = require(Shared:WaitForChild("Config"):WaitForChild("UnicornPet"))
local Passes = require(Shared:WaitForChild("Passes"))
local choosePet = Shared:WaitForChild("Remotes"):WaitForChild("ChoosePet") :: RemoteEvent

local PetModel = require(script.Parent.Parent:WaitForChild("PetModel"))
local StoreWindow = require(script.Parent.Parent:WaitForChild("StoreWindow"))

local PLACE = Vector3.new(3, 0, 2.5) -- beside and a little behind the owner; further for big pets
local FOLLOW_SPEED = 7 -- higher keeps up more closely
local TURN_SPEED = 10
local TELEPORT_DISTANCE = 40 -- further behind than this, it appears beside its owner
local MOVING_SPEED = 2 -- studs per second
local HOPS_PER_SECOND = 3
local HOP_HEIGHT = 0.6
local EXCITED_HEIGHT = 1.4 -- while its owner does a trick
local FLIP_HEIGHT = 3
local FLIP_MIDDLE = 1.1 -- how high up the pet it turns around
local GROUND_ABOVE = 3 -- where to start looking for the ground, above the owner's middle
local GROUND_BELOW = 30
local UNICORN_TIER = -1 -- stands for the unicorn, which isn't in Config.Pets

type Follower = {
	tier: number,
	model: Model,
	parts: { BasePart },
	pieces: { PetModel.Piece },
	position: Vector3?, -- on the ground; nil until it has been placed
	yaw: number,
}

local PetController = {}
local followers: { [Player]: Follower } = {}
local folder = Instance.new("Folder")
folder.Name = "Pets"

local function remove(player: Player)
	local follower = followers[player]
	if follower then
		follower.model:Destroy()
		followers[player] = nil
	end
end

local function findGround(position: Vector3, ignore: { Instance }): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local from = position + Vector3.yAxis * GROUND_ABOVE
	local hit = Workspace:Raycast(from, -Vector3.yAxis * (GROUND_ABOVE + GROUND_BELOW), params)
	return hit and hit.Position.Y
end

local function getYaw(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

-- How far through its trick a character is, from 0 to 1.
local function getTrickProgress(character: Instance): number?
	local start = character:GetAttribute("TrickStart") :: number?
	local seconds = character:GetAttribute("TrickSeconds") :: number?
	if not start or not seconds then
		return nil
	end
	return math.clamp((Workspace:GetServerTimeNow() - start) / seconds, 0, 1)
end

local function update(player: Player, deltaTime: number, characters: { Instance })
	local isUnicorn = Passes.isUsing(player, "UnicornPet")
	local tier = if isUnicorn
		then UNICORN_TIER
		else (player:GetAttribute("PetInUse") :: number?) or 0
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local pet = if isUnicorn then UnicornPet else Pets[tier]
	if not pet or not character or not root or not root:IsA("BasePart") then
		remove(player)
		return
	end

	local follower = followers[player]
	if not follower or follower.tier ~= tier then
		local last = follower
		remove(player)
		local model, parts, pieces = PetModel.create(pet, folder)
		follower = {
			tier = tier,
			model = model,
			parts = parts,
			pieces = pieces,
			position = last and last.position,
			yaw = if last then last.yaw else 0,
		}
		followers[player] = follower
	end

	-- During a trick the body spins, so go by where it is going to land instead.
	local landing = character:GetAttribute("TrickTo") :: CFrame?
	local owner = landing or root.CFrame
	local ownerYaw = getYaw(owner.LookVector)
	local place = PLACE * (pet.Scale or 1)
	local target = (CFrame.new(owner.Position) * CFrame.Angles(0, ownerYaw, 0)) * place
	local ground = findGround(target, characters)
	local last = follower.position
	if not ground then
		ground = if last then last.Y else owner.Position.Y - 3
	end
	target = Vector3.new(target.X, ground :: number, target.Z)

	local position = target
	if last and (target - last).Magnitude < TELEPORT_DISTANCE then
		position = last:Lerp(target, 1 - math.exp(-FOLLOW_SPEED * deltaTime))
	end
	local moved = if last then (position - last) * Vector3.new(1, 0, 1) else Vector3.zero
	local isMoving = moved.Magnitude > MOVING_SPEED * deltaTime
	local wantedYaw = if isMoving then getYaw(moved) else ownerYaw
	local turn = (wantedYaw - follower.yaw + math.pi) % (2 * math.pi) - math.pi
	follower.yaw += turn * (1 - math.exp(-TURN_SPEED * deltaTime))
	follower.position = position

	local height = if landing then EXCITED_HEIGHT elseif isMoving then HOP_HEIGHT else 0
	local hop = math.abs(math.sin(os.clock() * HOPS_PER_SECOND * math.pi)) * height
	local base = CFrame.new(position + Vector3.yAxis * hop) * CFrame.Angles(0, follower.yaw, 0)
	local progress = if pet.Flips then getTrickProgress(character) else nil
	if progress then
		local rise = Vector3.yAxis * math.sin(progress * math.pi) * FLIP_HEIGHT
		local middle = CFrame.new(0, FLIP_MIDDLE * (pet.Scale or 1), 0)
		local flip = progress * progress * (3 - 2 * progress) * 2 * math.pi
		base = CFrame.new(position + rise)
			* CFrame.Angles(0, follower.yaw, 0)
			* middle
			* CFrame.Angles(flip, 0, 0)
			* middle:Inverse()
	end
	local places = {}
	for index, piece in follower.pieces do
		places[index] = base * PetModel.getOffset(pet, piece, os.clock())
	end
	Workspace:BulkMoveTo(follower.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function createStore(player: Player)
	local items = {}
	for tier, pet in Pets do
		items[tier] = {
			name = pet.Name,
			icon = pet.Icon,
			detail = `💪 x{pet.Multiplier}`,
			cost = pet.Cost,
			color = pet.Color,
			accent = pet.Accent,
			rainbow = pet.Rainbow,
		}
	end
	StoreWindow.create({
		player = player,
		title = "Cassie's Pets",
		tag = "PetStore",
		items = items,
		ownedAttribute = "Pet",
		inUseAttribute = "PetInUse",
		allOwnedSpeech = "You've given every pet a home. They love you!",
		onChoose = function(tier)
			choosePet:FireServer(tier)
		end,
	})
end

function PetController.start()
	folder.Parent = Workspace
	Players.PlayerRemoving:Connect(remove)
	RunService.PreRender:Connect(function(deltaTime)
		local players = Players:GetPlayers()
		local characters = {}
		for _, player in players do
			if player.Character then
				table.insert(characters, player.Character)
			end
		end
		for _, player in players do
			update(player, deltaTime, characters)
		end
	end)

	local player = Players.LocalPlayer
	player:WaitForChild("leaderstats") -- progress has loaded once this exists
	createStore(player)
end

return PetController
