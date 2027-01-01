-- The swipes to do during a trick (see Gestures). Arrows show what to do and in what
-- order; missing one before landing means falling over. Works by swiping, dragging the mouse, or
-- with the arrow keys, WASD or a gamepad's D-pad.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combos = require(Shared:WaitForChild("Combos"))
local Gestures = require(Shared:WaitForChild("Gestures"))
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local trickGesture = Shared:WaitForChild("Remotes"):WaitForChild("TrickGesture") :: RemoteEvent

local Client = script.Parent.Parent
local ActionHint = require(script.Parent.Parent:WaitForChild("ActionHint"))
local Theme = require(Client:WaitForChild("Theme"))
local TrickAnimations = require(Client:WaitForChild("TrickAnimations"))

local SWIPE_DISTANCE = 36 -- pixels
local CARD_SIZE = 56
local CARD_GAP = 8
-- The arrows end this far left of the middle, as a part of the screen's height, to leave a clear
-- view of the gymnast. How big they look depends on the height too.
local CLEAR_OF_BODY = 0.21
local DOWN = 0.38 -- of the screen's height
local SCREEN_EDGE = 12
local HAND_SIZE = 60
local HAND_SLIDE = 84 -- pixels
local HAND_SECONDS = 0.7
local DONE_SECONDS = 0.35 -- how long the last tick stays up

local DIRECTIONS: { [Gestures.Gesture]: Vector2 } = {
	Up = Vector2.new(0, -1),
	Down = Vector2.new(0, 1),
	Left = Vector2.new(-1, 0),
	Right = Vector2.new(1, 0),
}
local KEYS: { [Enum.KeyCode]: Gestures.Gesture } = {
	[Enum.KeyCode.Up] = "Up",
	[Enum.KeyCode.W] = "Up",
	[Enum.KeyCode.DPadUp] = "Up",
	[Enum.KeyCode.Down] = "Down",
	[Enum.KeyCode.S] = "Down",
	[Enum.KeyCode.DPadDown] = "Down",
	[Enum.KeyCode.Left] = "Left",
	[Enum.KeyCode.A] = "Left",
	[Enum.KeyCode.DPadLeft] = "Left",
	[Enum.KeyCode.Right] = "Right",
	[Enum.KeyCode.D] = "Right",
	[Enum.KeyCode.DPadRight] = "Right",
}

type Round = {
	character: Model,
	startTime: number,
	deadline: number, -- when their feet touch down
	gestures: { Gestures.Gesture },
	done: number,
	cards: { TextLabel },
}

local GestureController = {}
local round: Round? = nil

-- Which way a drag went, or nil if it hasn't gone far enough to tell.
local function getSwipe(drag: Vector2): Gestures.Gesture?
	if math.max(math.abs(drag.X), math.abs(drag.Y)) < SWIPE_DISTANCE then
		return nil
	elseif math.abs(drag.X) > math.abs(drag.Y) then
		return if drag.X > 0 then "Right" else "Left"
	else
		return if drag.Y > 0 then "Down" else "Up"
	end
end

-- The whole screen catches swipes during a trick, so that they don't also turn the camera.
local function createScreen(parent: Instance): (ScreenGui, Frame, Frame, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "GestureGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5 -- above the thumbstick, but below the shop windows

	local catcher = Instance.new("Frame")
	catcher.Name = "Catcher"
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.BackgroundTransparency = 1
	catcher.Active = true
	catcher.Visible = false
	catcher.Parent = gui

	local row = Instance.new("Frame")
	row.Name = "Arrows"
	row.AnchorPoint = Vector2.new(0, 0.5)
	row.Size = UDim2.fromOffset(0, CARD_SIZE)
	row.BackgroundTransparency = 1
	row.Visible = false
	row.Parent = gui

	local track = Instance.new("Frame")
	track.Name = "TimeLeft"
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 1, 8)
	track.Size = UDim2.new(1, 0, 0, 8)
	track.BackgroundColor3 = Theme.PANEL
	Theme.addCorner(track)
	track.Parent = row

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Theme.YELLOW
	bar.BorderSizePixel = 0
	Theme.addCorner(bar)
	bar.Parent = track

	gui.Parent = parent
	return gui, catcher, row, bar
end

local function createCard(row: Frame, index: number, gesture: Gestures.Gesture): TextLabel
	local card = Instance.new("TextLabel")
	card.Name = gesture
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position =
		UDim2.fromOffset((index - 1) * (CARD_SIZE + CARD_GAP) + CARD_SIZE / 2, CARD_SIZE / 2)
	card.Size = UDim2.fromOffset(CARD_SIZE, CARD_SIZE)
	card.BackgroundColor3 = Theme.ROW
	card.TextColor3 = Theme.TEXT
	card.Font = Theme.FONT
	card.TextSize = CARD_SIZE * 0.6
	card.Text = Gestures.ICONS[gesture]
	Theme.addCorner(card, 14)
	Theme.addOutline(card, 3)
	card.Parent = row
	return card
end

-- A big hand that slides across the arrow the way to swipe, over and over.
local function addHand(card: TextLabel, gesture: Gestures.Gesture)
	local slide = DIRECTIONS[gesture] * HAND_SLIDE / 2
	local hand = Instance.new("TextLabel")
	hand.Name = "Hand"
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.Position = UDim2.new(0.5, -slide.X, 0.5, -slide.Y)
	hand.Size = UDim2.fromOffset(HAND_SIZE, HAND_SIZE)
	hand.BackgroundTransparency = 1
	hand.Text = "👆"
	hand.TextScaled = true
	hand.ZIndex = 2
	hand.Parent = card
	local move = TweenInfo.new(HAND_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
	TweenService:Create(hand, move, { Position = UDim2.new(0.5, slide.X, 0.5, slide.Y) }):Play()
	-- Fades as it finishes, so that it doesn't look like it slides back again.
	local fade = TweenInfo.new(HAND_SECONDS, Enum.EasingStyle.Quint, Enum.EasingDirection.In, -1)
	TweenService:Create(hand, fade, { TextTransparency = 1 }):Play()
end

-- The words under the arrows, for those who can read.
local function createHint(row: Frame): TextLabel
	local hint = Theme.createBanner(row, "Hint", 0, 18)
	hint.AnchorPoint = Vector2.new(1, 0) -- grows away from the gymnast
	hint.Position = UDim2.new(1, 0, 1, 24)
	return hint
end

-- How long their combo is so far, above the arrows.
local function createCombo(row: Frame): TextLabel
	local combo = Theme.createBanner(row, "Combo", 0, 20)
	combo.AnchorPoint = Vector2.new(1, 1)
	combo.Position = UDim2.new(1, 0, 0, -10)
	combo.Visible = false
	return combo
end

local function getHintText(): string
	if ActionHint.isTouchOnly() then
		return "Swipe!"
	end
	return "Swipe or press the arrow keys!"
end

-- Makes the next arrow stand out.
local function highlightNext(current: Round)
	local card = current.cards[current.done + 1]
	if card then
		card.BackgroundColor3 = Theme.PINK
		Theme.pop(card, 0.7)
		addHand(card, current.gestures[current.done + 1])
	end
end

-- A little side to side wobble, for a swipe the wrong way.
local function shake(card: TextLabel)
	card.Rotation = 12
	local info = TweenInfo.new(0.3, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
	TweenService:Create(card, info, { Rotation = 0 }):Play()
end

local function onGesture(gesture: Gestures.Gesture)
	local current = round
	if not current or current.done >= #current.gestures then
		return
	end
	local card = current.cards[current.done + 1]
	if current.gestures[current.done + 1] ~= gesture then
		shake(card)
		return
	end

	trickGesture:FireServer(gesture)
	current.done += 1
	local hand = card:FindFirstChild("Hand")
	if hand then
		hand:Destroy()
	end
	card.Text = "✅"
	card.BackgroundColor3 = Theme.GREEN
	Theme.pop(card, 1.3)
	if current.done == #current.gestures then
		-- Only on this device, so that they don't start to fall while the server catches up.
		current.character:SetAttribute("TrickSaved", current.startTime)
		task.delay(DONE_SECONDS, function()
			if round == current then
				round = nil
			end
		end)
	else
		highlightNext(current)
	end
end

-- Puts the arrows beside the gymnast, who is always in the middle of the screen.
local function placeRow(row: Frame, count: number)
	local width = count * (CARD_SIZE + CARD_GAP) - CARD_GAP
	local screen = (row.Parent :: ScreenGui).AbsoluteSize
	local left = screen.X / 2 - screen.Y * CLEAR_OF_BODY - width
	row.Size = UDim2.fromOffset(width, CARD_SIZE)
	row.Position = UDim2.new(0, math.max(left, SCREEN_EDGE), DOWN, 0)
end

-- The swipes for the trick a character has just started, or nil if it doesn't need any.
local function createRound(character: Model, row: Frame): Round?
	local startTime = character:GetAttribute("TrickStart") :: number?
	local seconds = character:GetAttribute("TrickSeconds") :: number?
	if not startTime or not seconds or not character:GetAttribute("TrickFalls") then
		return nil
	end
	for _, trick in Tricks do
		if trick.Id ~= character:GetAttribute("TrickId") then
			continue
		end
		local cards = {}
		for index, gesture in trick.Gestures do
			cards[index] = createCard(row, index, gesture)
		end
		placeRow(row, #cards)
		local new = {
			character = character,
			startTime = startTime,
			deadline = startTime + seconds * TrickAnimations.getLanding(trick.Id),
			gestures = trick.Gestures,
			done = 0,
			cards = cards,
		}
		highlightNext(new)
		return new
	end
	return nil
end

function GestureController.start()
	local player = Players.LocalPlayer
	local gui, catcher, row, bar = createScreen(player:WaitForChild("PlayerGui"))

	local hint = createHint(row)
	local combo = createCombo(row)

	-- The screen gui itself stays enabled, as its size isn't known until it has been. Without that, the
	-- first arrows would be put in the wrong place.
	local function setShown(isShown: boolean)
		catcher.Visible = isShown
		row.Visible = isShown
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if round then
			placeRow(row, #round.cards)
		end
	end)

	local function watchCharacter(character: Model)
		character:GetAttributeChangedSignal("TrickStart"):Connect(function()
			for _, card in row:GetChildren() do
				if card:IsA("TextLabel") and card ~= hint and card ~= combo then
					card:Destroy()
				end
			end
			round = createRound(character, row)
			local landed = (player:GetAttribute("Combo") :: number?) or 0
			combo.Text = `🔥 x{landed}`
			combo.Visible = landed >= Combos.SHORTEST
			hint.Text = getHintText()
			setShown(round ~= nil)
		end)
	end
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end

	RunService.RenderStepped:Connect(function()
		local current = round
		if not current then
			setShown(false)
			return
		end
		local left = current.deadline - Workspace:GetServerTimeNow()
		if current.done < #current.gestures then
			bar.Size =
				UDim2.fromScale(math.clamp(left / (current.deadline - current.startTime), 0, 1), 1)
		end
		if left <= 0 or not current.character.Parent then
			round = nil
		end
	end)

	-- Each press or touch makes one swipe, as soon as it has gone far enough.
	local held: InputObject? = nil
	local from = Vector2.zero
	catcher.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			held = input
			from = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local isMouse = held
			and held.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if not held or not (isMouse or input == held) then
			return
		end
		local swipe = getSwipe(Vector2.new(input.Position.X, input.Position.Y) - from)
		if swipe then
			held = nil
			onGesture(swipe)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == held then
			held = nil
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		local gesture = KEYS[input.KeyCode]
		if gesture and not UserInputService:GetFocusedTextBox() then
			onGesture(gesture)
		end
	end)
end

return GestureController
