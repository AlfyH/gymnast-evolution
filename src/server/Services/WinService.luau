-- Gym: pays wins when a player who has learnt a section's trick does it and then steps on its
-- win pad, then sends them back to the lobby.
-- Win pads are parts tagged "WinPad" with a "Section" attribute.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local Sections = require(ReplicatedStorage.Shared.Config.Sections)
local formatNumber = require(ReplicatedStorage.Shared.formatNumber)
local getPayout = require(ReplicatedStorage.Shared.getPayout)

local PAD_TAG = "WinPad"
local LOBBY_TAG = "LobbySpawn"
local CHECK_SECONDS = 0.2
-- Lets the player's game finish the landing first, so it can't undo the trip to the lobby.
local LANDING_SECONDS = 0.3
local BODY_ROOM = 2.5 -- space a body needs beside a covered pad
local PAD_REACH = 8 -- how far above the pad still counts as being on it

local WinService = {}
local ready: { [Player]: number } = {} -- section whose win pad will pay this player

local function setReady(player: Player, sectionNumber: number?)
	ready[player] = sectionNumber
	player:SetAttribute("WinReady", sectionNumber) -- clients show a prompt from this
end

-- Called after a player finishes a section's trick, if they have learnt it. Each trick is good for one payout.
function WinService.trickFinished(player: Player, sectionNumber: number)
	task.delay(LANDING_SECONDS, function()
		if player.Parent then
			setReady(player, sectionNumber)
		end
	end)
end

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

local function isOnPad(position: Vector3, sectionNumber: number): boolean
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		if pad:IsA("BasePart") and pad:GetAttribute("Section") == sectionNumber then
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

local function checkPlayer(player: Player, sectionNumber: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or not root or humanoid.Health <= 0 or root.Anchored then
		return -- anchored means they are in the middle of another trick
	end
	if isOnPad(root.Position, sectionNumber) then
		setReady(player, nil)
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
		ready[player] = nil
	end)

	while true do
		task.wait(CHECK_SECONDS)
		for player, sectionNumber in table.clone(ready) do
			checkPlayer(player, sectionNumber)
		end
	end
end

return WinService
