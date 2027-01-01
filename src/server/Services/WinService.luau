-- Gym: pays wins when a player who has learnt a section's trick steps on its win pad, then sends
-- them back to the lobby.
-- Win pads are parts tagged "WinPad" with a "Section" attribute.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Sections = require(ReplicatedStorage.Shared.Config.Sections)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Tricks = require(ReplicatedStorage.Shared.Config.Tricks)
local formatNumber = require(ReplicatedStorage.Shared.formatNumber)
local getPayout = require(ReplicatedStorage.Shared.getPayout)

local PAD_TAG = "WinPad"
local LOBBY_TAG = "LobbySpawn"
local CHECK_SECONDS = 0.2
-- Lets the player's game finish the landing first, so it can't undo the trip to the lobby.
local LANDING_SECONDS = 0.5
-- After paying, in case the player's game briefly puts them back on the pad.
local PAID_SECONDS = 2
local BODY_ROOM = 2.5 -- space a body needs beside a covered pad
local PAD_REACH = 8 -- how far above the pad still counts as being on it

local WinService = {}
local waitUntil: { [Player]: number } = {} -- when a pad may next pay this player

-- Moves a landing spot that is on the section's win pad to just beside it, on the side the
-- player started from.
function WinService.keepOffPad(sectionNumber: number, start: Vector3, landing: Vector3): Vector3
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		if pad:IsA("BasePart") and pad:GetAttribute("Section") == sectionNumber then
			local half = pad.Size / 2 + Vector3.one * BODY_ROOM
			local from = pad.CFrame:PointToObjectSpace(start)
			local to = pad.CFrame:PointToObjectSpace(landing)
			if math.abs(to.X) < half.X and math.abs(to.Z) < half.Z then
				-- Leave by whichever side the start is furthest out from.
				local moved = if math.abs(from.X) - half.X > math.abs(from.Z) - half.Z
					then Vector3.new(math.sign(from.X) * half.X, to.Y, to.Z)
					else Vector3.new(to.X, to.Y, (if from.Z < 0 then -1 else 1) * half.Z)
				return pad.CFrame:PointToWorldSpace(moved)
			end
		end
	end
	return landing
end

-- The section whose win pad this is on, if any.
local function findPadSection(position: Vector3): number?
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		if pad:IsA("BasePart") then
			local offset = pad.CFrame:PointToObjectSpace(position)
			if
				math.abs(offset.X) <= pad.Size.X / 2
				and math.abs(offset.Z) <= pad.Size.Z / 2
				and offset.Y >= 0
				and offset.Y <= PAD_REACH
			then
				return pad:GetAttribute("Section") :: number?
			end
		end
	end
	return nil
end

local function canClaim(player: Player, sectionNumber: number): boolean
	local section = Sections.List[sectionNumber]
	if not section or DataService.getStrength(player) < section.StrengthRequired then
		return false
	end
	for _, trick in Tricks do
		if trick.Section == sectionNumber then
			return Skills.isLearnt(player, trick.Id)
		end
	end
	return false
end

-- What the best win pad this player can use pays them, or 0 if they can't use any yet.
function WinService.getBestPayout(player: Player): number
	local best = 0
	for sectionNumber in Sections.List do
		if canClaim(player, sectionNumber) then
			best = math.max(best, getPayout(player, sectionNumber))
		end
	end
	return best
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
		return
	end
	if os.clock() < (waitUntil[player] or 0) then
		return
	end

	local sectionNumber = findPadSection(root.Position)
	if sectionNumber and canClaim(player, sectionNumber) then
		waitUntil[player] = os.clock() + PAID_SECONDS
		DataService.addWins(player, getPayout(player, sectionNumber))
		returnToLobby(character, root)
	end
end

local function addSign(pad: Instance)
	local section = Sections.List[pad:GetAttribute("Section") :: number]
	if not section then
		warn(`{pad:GetFullName()} needs a Section attribute matching a track section`)
		return
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(8, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	gui.MaxDistance = 100

	local label = Instance.new("TextLabel")
	label.Name = "Text" -- WinPadController adds each player's aura bonus
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 215, 60)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = `🏆 +{formatNumber(section.Wins)}`
	label.Parent = gui
	gui.Parent = pad
end

function WinService.start()
	CollectionService:GetInstanceAddedSignal(PAD_TAG):Connect(addSign)
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		addSign(pad)
	end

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

return WinService
