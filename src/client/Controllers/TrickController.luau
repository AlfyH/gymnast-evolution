-- Does the current section's trick on E, click or tap, and animates everyone's tricks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local Sections = require(Shared:WaitForChild("Config"):WaitForChild("Sections"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local formatNumber = require(Shared:WaitForChild("formatNumber"))
local getPayout = require(Shared:WaitForChild("getPayout"))
local performTrick = Shared:WaitForChild("Remotes"):WaitForChild("PerformTrick") :: RemoteEvent

local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local TrickAnimations = require(script.Parent.Parent:WaitForChild("TrickAnimations"))
local stars = require(script.Parent.Parent:WaitForChild("stars"))

local BLEND_TIME = 0.08 -- as a fraction of the trick
local LINK_BLEND_SECONDS = 0.18 -- between linked tricks
local LYING_HEIGHT = 0.6 -- middle of the body above the floor after a fall
local FALL_BACK = 1.5 -- studs the body moves back as it falls

-- How a character is moving in its current trick.
type Motion = {
	startTime: number,
	noticedAt: number,
	last: Motion?, -- the trick this one is linked to
	pose: { [string]: number },
	weight: number,
	turn: CFrame,
}

local CAMERA_HEIGHT = Vector3.new(0, 1.5, 0) -- how far above the body Roblox's camera looks

local TrickController = {}
local steadying = false
local motions: { [Model]: Motion } = {} -- characters in the middle of a trick

local tricksById: { [string]: Tricks.Trick } = {}
for _, trick in Tricks do
	tricksById[trick.Id] = trick
end

local function getTrick(character: Model): (Tricks.Trick?, number)
	local startTime = character:GetAttribute("TrickStart")
	local trick = tricksById[character:GetAttribute("TrickId") or ""]
	if not startTime or not trick then
		return nil, 0
	end
	local time = (Workspace:GetServerTimeNow() - startTime) / trick.Seconds
	return trick, math.clamp(time, 0, 1)
end

-- Blends from how the last trick ended, so that linked tricks flow together.
local function blendFromLast(motion: Motion)
	local last = motion.last
	local alpha = (os.clock() - motion.noticedAt) / LINK_BLEND_SECONDS
	if not last or alpha >= 1 then
		return
	end
	alpha = alpha * alpha * (3 - 2 * alpha)
	for field, value in motion.pose do
		local from = last.pose[field] or 0
		motion.pose[field] = from + (value - from) * alpha
	end
	motion.weight = last.weight + (motion.weight - last.weight) * alpha
	motion.turn = last.turn:Lerp(motion.turn, alpha)
end

-- How far through falling over the character is, from 0 to 1, or nil if they aren't. They fall
-- from touching down until the end of the trick plus the seconds in "TrickFalls".
local function getFallTime(character: Model, trick: Tricks.Trick): number?
	local fallSeconds = character:GetAttribute("TrickFalls") :: number?
	local startTime = character:GetAttribute("TrickStart") :: number?
	if not fallSeconds or not startTime then
		return nil
	end
	local touchdown = trick.Seconds * TrickAnimations.getLanding(trick.Id)
	local elapsed = Workspace:GetServerTimeNow() - startTime - touchdown
	if elapsed < 0 then
		return nil
	end
	return math.min(elapsed / (trick.Seconds - touchdown + fallSeconds), 1)
end

-- Poses a character falling over where they landed, then getting back up.
local function fallOver(
	motion: Motion,
	trickId: string,
	time: number,
	to: CFrame,
	humanoid: Humanoid,
	root: BasePart
)
	local pose, tilt, drop = TrickAnimations.sampleFall(trickId, time)
	motion.pose = pose :: any
	motion.turn = to.Rotation * CFrame.Angles(math.rad(tilt), 0, 0)
	motion.weight = math.min((1 - time) / BLEND_TIME, 1)

	local legs = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight else 2
	local height = drop * (legs + root.Size.Y / 2 - LYING_HEIGHT)
	local back = FALL_BACK * math.sin(math.rad(tilt))
	root.CFrame = motion.turn + to.Position + to.LookVector * -back - Vector3.yAxis * height
end

-- Works out the trick's pose for this frame, then moves and turns the whole body.
local function moveBody(character: Model)
	local trick, time = getTrick(character)
	local from = character:GetAttribute("TrickFrom")
	local to = character:GetAttribute("TrickTo")
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (trick and from and to and humanoid and root and root:IsA("BasePart")) then
		return
	end

	local startTime = character:GetAttribute("TrickStart")
	local motion = motions[character]
	if not motion or motion.startTime ~= startTime then
		-- If the last trick is still going, then this one is linked to it.
		if motion then
			motion.last = nil
		end
		motion = {
			startTime = startTime,
			noticedAt = os.clock(),
			last = motion,
			pose = {},
			weight = 0,
			turn = from.Rotation,
		}
		motions[character] = motion
	end

	local fallTime = getFallTime(character, trick)
	if fallTime then
		fallOver(motion, trick.Id, fallTime, to, humanoid, root)
		return
	end

	local pose, flight = TrickAnimations.sample(trick.Id, time)
	local turn = trick.Turn * flight * 2 * math.pi
	motion.pose = pose :: any
	motion.turn = from.Rotation * CFrame.Angles(turn.X, turn.Y, turn.Z)
	-- Blends in from, and back out to, the normal standing or walking animation.
	local weightIn = if motion.last then 1 else time / BLEND_TIME
	motion.weight = math.min(weightIn, (1 - time) / BLEND_TIME, 1)
	blendFromLast(motion)

	local height = 4 * trick.Height * flight * (1 - flight)
	if (flight == 0 or flight == 1) and humanoid.RigType == Enum.HumanoidRigType.R15 then
		-- On the floor: lower the body as the knees bend, so the feet stay down.
		local legs, knees = motion.pose.Legs, motion.pose.Knees
		local thigh, shin = math.rad(legs), math.rad(legs - knees)
		height = -humanoid.HipHeight * (1 - (math.cos(thigh) + math.cos(shin)) / 2)
	end
	root.CFrame = motion.turn + from.Position:Lerp(to.Position, flight) + Vector3.yAxis * height
end

-- The camera follows a point above the body, which would swing around during flips. This
-- shifts that point so that it stays directly overhead.
local function steadyCamera(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	if getTrick(character) then
		humanoid.CameraOffset = root.CFrame:VectorToObjectSpace(CAMERA_HEIGHT) - CAMERA_HEIGHT
		steadying = true
	elseif steadying then
		humanoid.CameraOffset = Vector3.zero
		steadying = false
	end
end

-- Bends the arms, legs and back.
local function poseBody(character: Model)
	local motion = motions[character]
	if not motion then
		return
	end
	if not getTrick(character) then
		motions[character] = nil
		BodyPose.clear(character)
		return
	end
	local pose = table.clone(motion.pose) :: any
	pose.Ankles = math.clamp(pose.Knees - pose.Legs, -30, 30) -- keeps the feet flat in a crouch
	BodyPose.apply(character, pose, motion.weight)
end

-- Stops Roblox treating the local player's flips as tripping or falling.
local function preventFalling(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart

	-- Never trip over, in or out of a trick.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	local landing: CFrame? = nil
	local function update()
		local doingTrick = character:GetAttribute("TrickStart") ~= nil
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, not doingTrick)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not doingTrick)
		if doingTrick then
			landing = character:GetAttribute("TrickTo") :: CFrame?
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		elseif landing then
			-- Finish upright and still.
			root.CFrame = landing
			landing = nil
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end
	character:GetAttributeChangedSignal("TrickStart"):Connect(update)
	if character:GetAttribute("TrickStart") ~= nil then
		update()
	end
end

local function forEachCharacter(callback: (Model) -> ())
	for _, player in Players:GetPlayers() do
		if player.Character then
			callback(player.Character)
		end
	end
end

local function createTitle(parent: Instance): TextLabel
	local gui = Instance.new("ScreenGui")
	gui.Name = "TrickGui"
	gui.ResetOnSpawn = false

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 60)
	title.Size = UDim2.fromOffset(0, 44)
	title.AutomaticSize = Enum.AutomaticSize.X
	title.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	title.BackgroundTransparency = 0.25
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 24
	title.Visible = false

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.Parent = title

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = title

	title.Parent = gui
	gui.Parent = parent
	return title
end

function TrickController.start()
	local player = Players.LocalPlayer

	player.CharacterAdded:Connect(preventFalling)
	if player.Character then
		task.spawn(preventFalling, player.Character)
	end

	RunService.PreAnimation:Connect(function()
		forEachCharacter(moveBody)
		if player.Character then
			steadyCamera(player.Character)
		end
	end)
	-- After Roblox's own animations have run for this frame, so that these win.
	RunService.PreSimulation:Connect(function()
		forEachCharacter(poseBody)
	end)
	Players.PlayerRemoving:Connect(function(leaving)
		if leaving.Character then
			motions[leaving.Character] = nil
			BodyPose.clear(leaving.Character)
		end
	end)

	local title = createTitle(player:WaitForChild("PlayerGui"))
	local currentSection: number? = nil
	local said: { [string]: boolean } = {}
	local function sayOnce(text: string)
		if not said[text] then
			said[text] = true
			Speech.say(text)
		end
	end

	local function refresh()
		local section = currentSection and Sections.List[currentSection]
		title.Visible = section ~= nil
		if not section then
			return
		end

		if player:GetAttribute("WinReady") == currentSection then
			title.Text = `🏆 +{formatNumber(getPayout(player, currentSection))}  ⬇️`
			sayOnce("Well done! Follow the arrow to get your wins!")
			return
		end
		local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		local action = if touchOnly then "👆" else "👆 E"
		for _, trick in Tricks do
			if trick.Section == currentSection then
				local progress = if Skills.isLearnt(player, trick.Id)
					then "✅"
					else stars(Skills.getReps(player, trick.Id), Skills.REPS_TO_LEARN)
				title.Text = `{action}  {trick.Icon}  {progress}`
				sayOnce(`This is the {trick.Name:lower()}. Do it ten times to learn it!`)
			end
		end
	end
	player.AttributeChanged:Connect(function(name)
		if name == "WinReady" or name == "Aura" or name:sub(1, 6) == "Skill_" then
			refresh()
		end
	end)

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local floor = if root and root:IsA("BasePart") then TrickFloor.find(root.Position) else nil
		local section = floor and TrickFloor.getSection(floor)
		if section ~= currentSection then
			currentSection = section
			refresh()
		end
	end)

	-- The server works out which trick to do from where the player is standing.
	local function requestTrick()
		if currentSection then
			performTrick:FireServer()
		end
	end
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		local pressed = input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonX
			or input.UserInputType == Enum.UserInputType.MouseButton1
		if pressed and not gameProcessed then
			requestTrick()
		end
	end)
	-- Taps only, so dragging to move or look around doesn't set off a trick.
	UserInputService.TouchTapInWorld:Connect(function(_, processedByUI)
		if not processedByUI then
			requestTrick()
		end
	end)
end

return TrickController
