-- Gym: sends players back to the lobby when they step on a section's home pad.
-- They work for everyone, whether or not the section's skill has been learnt.
-- Home pads are parts tagged "HomePad" with a "Section" attribute.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local PAD_TAG = "HomePad"
local LOBBY_TAG = "LobbySpawn"
local CHECK_SECONDS = 0.2
-- Lets the player's game finish the landing first, so it can't undo the trip to the lobby.
local LANDING_SECONDS = 0.5
local PAD_REACH = 8 -- how far above the pad still counts as being on it

local HomePadService = {}
local waitUntil: { [Player]: number } = {} -- when a pad may next move this player

local function isOnPad(position: Vector3): boolean
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		if pad:IsA("BasePart") then
			local offset = pad.CFrame:PointToObjectSpace(position)
			if
				math.abs(offset.X) <= pad.Size.X / 2
				and math.abs(offset.Z) <= pad.Size.Z / 2
				and offset.Y >= 0
				and offset.Y <= PAD_REACH
			then
				return true
			end
		end
	end
	return false
end

local function returnToLobby(character: Model, root: BasePart)
	local spawn = CollectionService:GetTagged(LOBBY_TAG)[1]
	if spawn and spawn:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(spawn.CFrame + Vector3.yAxis * 4)
	end
end

local function checkPlayer(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	if root.Anchored then -- in the middle of a trick
		waitUntil[player] = os.clock() + LANDING_SECONDS
	elseif os.clock() >= (waitUntil[player] or 0) and isOnPad(root.Position) then
		returnToLobby(character, root)
	end
end

function HomePadService.start()
	Players.PlayerRemoving:Connect(function(player)
		waitUntil[player] = nil
	end)
	while true do
		task.wait(CHECK_SECONDS)
		for _, player in Players:GetPlayers() do
			checkPlayer(player)
		end
	end
end

return HomePadService
