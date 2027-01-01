-- The obby park: its swinging platforms, a cheer at each checkpoint, the sign at the end, and the
-- slide down into the ball pit.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local formatWait = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("formatWait"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local popUp = require(script.Parent.Parent:WaitForChild("popUp"))

local PLATFORM_TAG = "SwingingPlatform" -- attributes: Home, Swing (furthest it goes) and Seconds
local FINISH_TAG = "ObbyFinish"
local SLIDE_TAG = "Slide" -- faces downhill

local SLIDE_SPEED = 40 -- studs per second
local SLIDE_REACH = 4.5 -- how far above the slide still counts as being on it
local SITTING_HEIGHT = 1.6 -- middle of the body above the slide
local SPLASH_SECONDS = 0.25 -- from the end of the slide to landing in the balls

-- A ride down a slide.
type Ride = { slide: BasePart, distance: number }

local ObbyController = {}

-- Everyone's game moves these by the same clock. Giving an anchored part a velocity makes it carry
-- whoever is standing on it.
local function movePlatforms()
	local now = Workspace:GetServerTimeNow()
	for _, platform in CollectionService:GetTagged(PLATFORM_TAG) do
		if platform:IsA("BasePart") then
			local home = platform:GetAttribute("Home") :: Vector3
			local swing = platform:GetAttribute("Swing") :: Vector3
			local turn = 2 * math.pi / (platform:GetAttribute("Seconds") :: number)
			local angle = (now * turn) % (2 * math.pi)
			platform.CFrame = platform.CFrame.Rotation + home + swing * math.sin(angle)
			if platform.CanCollide then
				platform.AssemblyLinearVelocity = swing * turn * math.cos(angle)
			end
		end
	end
end

local function findRide(position: Vector3): Ride?
	for _, slide in CollectionService:GetTagged(SLIDE_TAG) do
		if slide:IsA("BasePart") then
			local offset = slide.CFrame:PointToObjectSpace(position)
			local half = slide.Size / 2
			if
				math.abs(offset.X) <= half.X
				and math.abs(offset.Z) <= half.Z
				and offset.Y >= half.Y
				and offset.Y <= half.Y + SLIDE_REACH
			then
				return { slide = slide, distance = half.Z - offset.Z }
			end
		end
	end
	return nil
end

local function updateSigns(player: Player)
	local readyAt = (player:GetAttribute("ObbyReadyAt") :: number?) or 0
	local left = readyAt - Workspace:GetServerTimeNow()
	for _, finish in CollectionService:GetTagged(FINISH_TAG) do
		local sign = finish:FindFirstChild("Sign")
		local label = sign and sign:FindFirstChild("Text") :: TextLabel?
		if label then
			label.Text = if left > 0 then `⏳ {formatWait(left)}` else "🏆"
		end
	end
end

local function celebrateStage(player: Player)
	local stage = player:GetAttribute("ObbyStage") :: number?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not stage or not root or not root:IsA("BasePart") then
		return
	end
	if stage == 0 then
		Speech.say("Get to the top! If you fall, you can try again!")
		return
	end
	LandingEffects.confetti(root.Position, Theme.GREEN, 15)
	LandingEffects.confetti(root.Position, Theme.YELLOW, 15)
	popUp(root.Position + Vector3.yAxis * 4, "🚩 ✅", Theme.GREEN, 2)
end

function ObbyController.start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("ObbyStage"):Connect(function()
		celebrateStage(player)
	end)
	local ride: Ride? = nil
	local rider: Humanoid? = nil

	local function slideDown(seconds: number)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		if not character or not humanoid or not root or humanoid.Health <= 0 then
			ride = nil
			return
		end
		if rider ~= humanoid then
			ride, rider = nil, humanoid -- respawned
		end
		if not ride and not root.Anchored then
			ride = findRide(root.Position)
		end
		local current = ride
		if not current then
			return
		end

		local slide = current.slide
		local length = slide.Size.Z
		current.distance += SLIDE_SPEED * seconds
		local along = math.min(current.distance, length) - length / 2
		local seat = slide.CFrame * CFrame.new(0, slide.Size.Y / 2 + SITTING_HEIGHT, -along)
		root.AssemblyLinearVelocity = slide.CFrame.LookVector * SLIDE_SPEED
		root.AssemblyAngularVelocity = Vector3.zero
		if current.distance < length then
			humanoid.Sit = true
			root.CFrame = seat
			return
		end

		-- Off the end, upright again.
		ride = nil
		humanoid.Sit = false
		local ahead = slide.CFrame.LookVector * Vector3.new(1, 0, 1)
		root.CFrame = CFrame.lookAt(seat.Position, seat.Position + ahead)
		task.delay(SPLASH_SECONDS, function()
			if root.Parent then
				LandingEffects.ballSplash(root.Position)
			end
		end)
	end

	RunService.PreSimulation:Connect(function(seconds)
		movePlatforms()
		slideDown(seconds)
	end)
	RunService.Heartbeat:Connect(function()
		updateSigns(player)
	end)
end

return ObbyController
