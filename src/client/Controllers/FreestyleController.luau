-- Doing any learnt skill, outside the track: hold the mouse button, E or the on-screen button, drag towards a skill on the
-- wheel and let go to do it. Doing the same during a skill links the next one on. A quick press
-- without dragging repeats the last skill.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local ActionHint = require(script.Parent.Parent:WaitForChild("ActionHint"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local SideBar = require(script.Parent.Parent:WaitForChild("SideBar"))
local SkillWheel = require(script.Parent.Parent:WaitForChild("SkillWheel"))
local performTrick = Shared:WaitForChild("Remotes"):WaitForChild("PerformTrick") :: RemoteEvent

local DRAG_START = 10 -- pixels of movement before a press counts as a drag
local TAP_SECONDS = 0.18 -- holding still for longer than this opens the wheel
local STICK_DEAD_ZONE = 0.5

-- A press that hasn't been let go of yet.
type Hold = {
	input: InputObject,
	learnt: { Tricks.Trick },
	start: Vector2,
	dragged: boolean,
	wheel: SkillWheel.Wheel?,
}

local BUTTON_SIZE = 64
local BUTTON_GAP = 14 -- from the side bar
local BUTTON_DOWN = 113 -- from the top of the side bar to the middle of the button
local BUTTON_FROM_EDGE = 165 -- at least this far in, so that the wheel has room to open around it

local FreestyleController = {}

-- Touch screens drag from this button, as dragging anywhere else turns the camera.
local function createTouchButton(gui: ScreenGui): TextButton
	local button = Instance.new("TextButton")
	button.Name = "SkillButton"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
	button.BackgroundColor3 = Theme.PINK
	button.TextSize = 36
	button.Text = "🤸"
	button.Visible = UserInputService.TouchEnabled
	Theme.addCorner(button)
	Theme.addOutline(button, 3)
	-- Stays beside the side bar as it slides in and out.
	local bar = SideBar.bar
	local function follow()
		local corner = bar.AbsolutePosition
		button.Position = UDim2.fromOffset(
			math.min(corner.X - BUTTON_GAP - BUTTON_SIZE / 2, gui.AbsoluteSize.X - BUTTON_FROM_EDGE),
			corner.Y + BUTTON_DOWN
		)
	end
	bar:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow) -- not known until it is first shown
	follow()
	button.Parent = gui
	return button
end

local function toVector2(position: Vector3): Vector2
	return Vector2.new(position.X, position.Y)
end

function FreestyleController.start()
	local player = Players.LocalPlayer
	player:WaitForChild("leaderstats") -- progress has loaded once this exists

	local gui = Instance.new("ScreenGui")
	gui.Name = "FreestyleGui"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 6 -- above GestureController's, so the next skill can be picked mid-trick
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local title = Theme.createBanner(gui, "Title", 10, 24)

	-- Only for computers, as touch screens have the button.
	local keyHint = ActionHint.create(gui, "", "Hold E for skills!")
	local touchButton = createTouchButton(gui)
	local hold: Hold? = nil
	local lastTrickId: string? = nil
	local isOnMat = false

	-- E and X belong to shopkeepers, stands and the pull-up bar while their prompts are showing.
	local prompts: { [ProximityPrompt]: boolean } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt)
		prompts[prompt] = true
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		prompts[prompt] = nil
	end)

	local function cancelHold()
		if hold and hold.wheel then
			hold.wheel.close()
		end
		hold = nil
	end
	local function isDoingTrick(): boolean
		local character = player.Character
		return character ~= nil and character:GetAttribute("TrickStart") ~= nil
	end

	local function getLearnt(): { Tricks.Trick }
		local learnt = {}
		for _, trick in Tricks do
			if Skills.isLearnt(player, trick.Id) then
				table.insert(learnt, trick)
			end
		end
		return learnt
	end

	-- Shows the skills coming next, or how to play for beginners. On a computer, the key hint does that
	-- once they have a skill to do.
	local function updateTitle()
		local needsHelp = ActionHint.isTouchOnly() or #getLearnt() == 0
		title.Visible = player:GetAttribute("NextTricks") ~= nil
			or (isOnMat and needsHelp and Skills.isBeginner(player))
		if player:GetAttribute("NextTricks") then
			title.Text = player:GetAttribute("NextTricks") :: string
		elseif #getLearnt() == 0 then
			title.Text = "🔒 🤸 ⭐⭐⭐"
		else
			title.Text = "👆 ➡️ 🤸"
		end
	end

	local function perform(trickId: string)
		lastTrickId = trickId
		performTrick:FireServer(trickId) -- the server checks it has been learnt
	end

	local function openWheel(current: Hold)
		if not current.wheel then
			local items = {}
			for index, trick in current.learnt do
				items[index] = { id = trick.Id, name = trick.Name, icon = trick.Icon }
			end
			current.wheel = SkillWheel.open(gui, items, current.start)
		end
	end

	local function beginHold(input: InputObject, start: Vector2)
		local learnt = getLearnt()
		if not gui.Enabled or hold or #learnt == 0 then
			return
		end
		local current: Hold =
			{ input = input, learnt = learnt, start = start, dragged = false, wheel = nil }
		hold = current
		task.delay(TAP_SECONDS, function()
			if hold == current then
				openWheel(current)
			end
		end)
	end

	local function dragTo(position: Vector2)
		local current = hold
		if not current then
			return
		end
		if (position - current.start).Magnitude >= DRAG_START then
			current.dragged = true
		end
		if current.dragged then
			openWheel(current)
			local wheel = current.wheel :: SkillWheel.Wheel
			wheel.pointTo(position - wheel.center)
		end
	end

	local function endHold()
		local current = hold
		cancelHold()
		if not current then
			return
		end
		local picked = current.wheel and current.wheel.getPicked()
		if picked then
			perform(current.learnt[picked].Id)
		elseif not current.wheel and lastTrickId and not player:GetAttribute("NextTricks") then
			perform(lastTrickId) -- a quick press, without opening the wheel
		end
	end

	player.AttributeChanged:Connect(updateTitle)
	updateTitle()

	-- Shows everywhere outside the track once they have a skill to do. Hidden while E would do something
	-- else, and during a skill, so that it doesn't cover anything.
	local function updateKeyHint()
		keyHint.Visible = not ActionHint.isTouchOnly()
			and not hold
			and not isDoingTrick()
			and next(prompts) == nil
			and #getLearnt() > 0
	end

	RunService.Heartbeat:Connect(function()
		updateKeyHint()
		-- Keep showing during a trick, as the body may rise well above the mat.
		if isDoingTrick() then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		local floor = if root then TrickFloor.find(root.Position) else nil
		local wasOnMat = isOnMat
		isOnMat = floor ~= nil and TrickFloor.isFreestyle(floor)
		if isOnMat ~= wasOnMat then
			updateTitle()
		end
		-- Everywhere else, only once there's a skill to do.
		local isBusy = not character
			or not humanoid
			or humanoid.Sit
			or character:GetAttribute("PullUpStart") ~= nil
			or character:GetAttribute("RideStart") ~= nil
		gui.Enabled = not isBusy and (isOnMat or (floor == nil and #getLearnt() > 0))
		if hold and not gui.Enabled then
			cancelHold() -- walked onto the track, or sat down
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			beginHold(input, toVector2(input.Position))
		elseif next(prompts) then
			return
		elseif input.KeyCode == Enum.KeyCode.E then
			-- The mouse location includes the top bar, but positions in the gui don't.
			beginHold(input, UserInputService:GetMouseLocation() - GuiService:GetGuiInset())
		elseif input.KeyCode == Enum.KeyCode.ButtonX then
			beginHold(input, gui.AbsoluteSize / 2)
		end
	end)
	touchButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			beginHold(input, touchButton.AbsolutePosition + touchButton.AbsoluteSize / 2)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not hold then
			return
		end
		local heldBy = hold.input
		if heldBy.UserInputType == Enum.UserInputType.Touch then
			if input == heldBy then
				dragTo(toVector2(input.Position))
			end
		elseif heldBy.KeyCode == Enum.KeyCode.ButtonX then
			local stick = toVector2(input.Position)
			if input.KeyCode == Enum.KeyCode.Thumbstick2 and stick.Magnitude > STICK_DEAD_ZONE then
				-- Far enough out to always be past the middle. Up is positive on a thumbstick.
				dragTo(hold.start + Vector2.new(stick.X, -stick.Y) * gui.AbsoluteSize.Y)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseMovement then
			dragTo(toVector2(input.Position))
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if not hold then
			return
		end
		local heldBy = hold.input
		local isTouch = heldBy.UserInputType == Enum.UserInputType.Touch
		if isTouch and input ~= heldBy then
			return
		end
		if input.UserInputType == heldBy.UserInputType and input.KeyCode == heldBy.KeyCode then
			if isTouch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragTo(toVector2(input.Position)) -- a fast flick may not have been seen moving yet
			end
			endHold()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(cancelHold)
end

return FreestyleController
