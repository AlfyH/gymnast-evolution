-- The freestyle mat: hold the mouse button, E or the on-screen button, drag towards a skill on the
-- wheel and let go to do it. Doing the same during a skill links the next one on. A quick press
-- without dragging repeats the last skill. The Routine button plans several in advance instead.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local RoutineBuilder = require(script.Parent.Parent:WaitForChild("RoutineBuilder"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local SkillWheel = require(script.Parent.Parent:WaitForChild("SkillWheel"))
local performTrick = Shared:WaitForChild("Remotes"):WaitForChild("PerformTrick") :: RemoteEvent
local runRoutine = Shared:WaitForChild("Remotes"):WaitForChild("RunRoutine") :: RemoteEvent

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

local FreestyleController = {}

local function createTitle(gui: ScreenGui): TextLabel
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

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = title
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.Parent = title

	title.Parent = gui
	return title
end

-- Touch screens drag from this button, as dragging anywhere else turns the camera.
local function createTouchButton(gui: ScreenGui): TextButton
	local button = Instance.new("TextButton")
	button.Name = "SkillButton"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.new(1, -165, 0.45, 0)
	button.Size = UDim2.fromOffset(92, 92)
	button.BackgroundColor3 = Color3.fromRGB(235, 80, 150)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 32
	button.Text = "👆\n🤸"
	button.Visible = UserInputService.TouchEnabled
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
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
	gui.DisplayOrder = 1 -- the wheel covers the stats on small screens
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local title = createTitle(gui)

	local touchButton = createTouchButton(gui)
	local hold: Hold? = nil
	local lastTrickId: string? = nil
	local explained = false -- whether the instructions have been read aloud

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

	local builder = RoutineBuilder.create(gui, player, cancelHold, function(trickIds)
		while isDoingTrick() do
			task.wait() -- finish the current skill first
		end
		runRoutine:FireServer(trickIds) -- the server checks they have been learnt
	end)

	local function getLearnt(): { Tricks.Trick }
		local learnt = {}
		for _, trick in Tricks do
			if Skills.isLearnt(player, trick.Id) then
				table.insert(learnt, trick)
			end
		end
		return learnt
	end

	local function updateTitle()
		local routineStep = player:GetAttribute("RoutineStep")
		if routineStep then
			title.Text = `▶️ {routineStep}`
		elseif player:GetAttribute("NextTricks") then
			title.Text = `➡️ {player:GetAttribute("NextTricks")}`
		elseif #getLearnt() == 0 then
			title.Text = "🔒 🤸 ⭐⭐⭐"
		elseif UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			title.Text = "👆 ➡️ 🤸"
		else
			title.Text = "👆 E ➡️ 🤸"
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
		local busy = hold ~= nil or builder.isOpen() or player:GetAttribute("RoutineStep") ~= nil
		if not gui.Enabled or busy or #learnt == 0 then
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

	RunService.Heartbeat:Connect(function()
		-- Keep showing during a trick, as the body may rise well above the mat.
		if isDoingTrick() then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local floor = if root and root:IsA("BasePart") then TrickFloor.find(root.Position) else nil
		gui.Enabled = floor ~= nil and TrickFloor.isFreestyle(floor)
		if gui.Enabled and not explained then
			explained = true
			Speech.say(
				if #getLearnt() > 0
					then "Hold, drag to a picture, and let go!"
					else "Learn a skill in the candy arena first, then do it here!"
			)
		end
		if hold and not gui.Enabled then
			cancelHold() -- walked off the mat
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			beginHold(input, toVector2(input.Position))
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
