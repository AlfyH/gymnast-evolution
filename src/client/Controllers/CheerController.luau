-- Cheering from the benches by the freestyle mat: a button (or C) while sitting on one, and
-- everyone's cheers, which wave both arms and throw confetti.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local cheer =
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("Cheer") :: RemoteEvent

local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))

local SEAT_TAG = "BenchSeat"
local KEYS = { [Enum.KeyCode.C] = true, [Enum.KeyCode.ButtonY] = true }
local CHEER_SECONDS = 2.5
local BLEND_SECONDS = 0.2
local WAVES_PER_SECOND = 2.5
local CHEER_SOUND = "rbxassetid://9112766176" -- the same one as the arena crowd
local CHEER_VOLUME = 0.25

local CheerController = {}
local cheering: { [Model]: number } = {} -- when each character's cheer began

local function createButton(parent: Instance): TextButton
	local gui = Instance.new("ScreenGui")
	gui.Name = "CheerGui"
	gui.ResetOnSpawn = false

	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -90)
	button.Size = UDim2.fromOffset(150, 52)
	button.BackgroundColor3 = Color3.fromRGB(235, 80, 150)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 28
	button.Text = if UserInputService.KeyboardEnabled then "📣 🙌 C" else "📣 🙌"
	button.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	button.Parent = gui

	gui.Parent = parent
	return button
end

local function startCheer(character: Model)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	cheering[character] = os.clock()
	LandingEffects.confetti(head.Position, Color3.fromHSV(math.random(), 0.6, 1), 10)
	LandingEffects.confetti(head.Position, Color3.fromHSV(math.random(), 0.6, 1), 10)

	local sound = Instance.new("Sound")
	sound.SoundId = CHEER_SOUND
	sound.Volume = CHEER_VOLUME
	sound.RollOffMaxDistance = 80
	sound.Parent = head
	sound:Play()
	Debris:AddItem(sound, CHEER_SECONDS)
end

local function isSitting(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and CollectionService:HasTag(seat, SEAT_TAG)
end

local function updatePoses()
	for character, startTime in cheering do
		local time = os.clock() - startTime
		if time >= CHEER_SECONDS or not isSitting(character) then
			cheering[character] = nil
			BodyPose.clear(character)
			continue
		end
		local wave = math.sin(time * WAVES_PER_SECOND * 2 * math.pi)
		local weight = math.min(time / BLEND_SECONDS, (CHEER_SECONDS - time) / BLEND_SECONDS, 1)
		-- Arms only, so that the legs stay sitting.
		BodyPose.apply(character, {
			Arms = 165,
			ArmsOut = 15 + 22 * wave,
			Elbows = 12 - 12 * wave,
			Waist = -4 + 6 * wave,
			Neck = -10,
		}, weight)
	end
end

local function watchCharacter(character: Model)
	character:GetAttributeChangedSignal("CheerStart"):Connect(function()
		startCheer(character)
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

function CheerController.start()
	local player = Players.LocalPlayer
	Players.PlayerAdded:Connect(watchPlayer)
	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end
	Players.PlayerRemoving:Connect(function(leaving)
		if leaving.Character then
			cheering[leaving.Character] = nil
		end
	end)

	local button = createButton(player:WaitForChild("PlayerGui"))
	local function request()
		if button.Visible then
			cheer:FireServer() -- the server checks they are on a bench
		end
	end
	button.Activated:Connect(request)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if KEYS[input.KeyCode] and not gameProcessed then
			request()
		end
	end)

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		button.Visible = character ~= nil and isSitting(character)
	end)
	-- After Roblox's own animations have run for this frame, so that the cheer wins.
	RunService.PreSimulation:Connect(updatePoses)
end

return CheerController
