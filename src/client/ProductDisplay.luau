-- Shows the real thing for sale floating over its Robux circle, slowly turning: the unicorn itself,
-- and a gymnast dressed as a VIP. Other items just have a picture on their sign.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local LeotardStyle = require(Shared:WaitForChild("LeotardStyle"))
local UnicornPet = require(Config:WaitForChild("UnicornPet"))
local VipLeotard = require(Config:WaitForChild("VipLeotard"))
local PetModel = require(script.Parent:WaitForChild("PetModel"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local TURN_SPEED = 0.8 -- radians per second
local BOB_SPEED = 2
local BOB_HEIGHT = 0.15
local MAX_DISTANCE = 120 -- from the camera; further away it keeps still
local UNICORN_SCALE = 1.1
local GYMNAST_SCALE = 0.75
local DARK = Color3.fromRGB(45, 32, 45)
local SKIN = Color3.fromRGB(225, 170, 130) -- until the player's own is known

local ProductDisplay = {}

type Move = (CFrame) -> ()

local function createUnicorn(parent: Instance): Move
	local pet = table.clone(UnicornPet)
	pet.Scale = UNICORN_SCALE
	pet.Ribbon = nil -- only looks right behind a pet on the move
	local _, parts, pieces = PetModel.create(pet, parent)
	return function(place)
		local places = {}
		for index, piece in pieces do
			places[index] = place * PetModel.getOffset(pet, piece, os.clock())
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function addName(head: BasePart, name: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(4.6, 0.8)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * 1.1
	gui.MaxDistance = 80
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Theme.YELLOW
	label.TextStrokeTransparency = 0.3
	label.Font = Theme.FONT
	label.TextScaled = true
	label.Text = `👑 {name}`
	label.Parent = gui
	gui.Parent = head
end

-- Stands on the origin facing forwards (-Z), arms up as if finishing a routine.
local function createVip(parent: Instance): Move
	local player = Players.LocalPlayer
	local character = player.Character
	local ownHead = character and character:FindFirstChild("Head")
	local skin = if ownHead and ownHead:IsA("BasePart") then ownHead.Color else SKIN

	local model = Instance.new("Model")
	model.Name = "VipGymnast"
	local function add(size: Vector3, place: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Size = size * GYMNAST_SCALE
		part.CFrame = place.Rotation + place.Position * GYMNAST_SCALE
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = model
		return part
	end

	local torso = add(Vector3.new(2, 1.5, 1), CFrame.new(0, 3.25, 0), skin)
	local hips = add(Vector3.new(2, 0.5, 1), CFrame.new(0, 2.25, 0), skin)
	local head = add(Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 4.65, 0), skin)
	local body, accents = { torso }, { hips }
	for _, side in { -1, 1 } do
		table.insert(body, add(Vector3.new(0.95, 1.6, 0.95), CFrame.new(side * 0.5, 1.2, 0), skin))
		add(Vector3.new(0.95, 0.4, 0.95), CFrame.new(side * 0.5, 0.2, 0), skin)

		local arm = CFrame.new(side * 1.2, 3.75, 0) * CFrame.Angles(0, 0, math.rad(side * -35))
		table.insert(accents, add(Vector3.new(0.7, 1.5, 0.7), arm * CFrame.new(0, 0.6, 0), skin))
		add(Vector3.new(0.7, 0.4, 0.7), arm * CFrame.new(0, 1.55, 0), skin)

		add(Vector3.new(0.18, 0.3, 0.08), CFrame.new(side * 0.28, 4.75, -0.66), DARK)
		local smile = CFrame.new(side * 0.13, 4.38, -0.66)
			* CFrame.Angles(0, 0, math.rad(side * 20))
		add(Vector3.new(0.3, 0.09, 0.08), smile, DARK)
	end

	local look = table.clone(VipLeotard)
	look.Trail = nil -- would smear as it turns
	LeotardStyle.apply(body, accents, look)
	addName(head, player.DisplayName)
	model.WorldPivot = CFrame.identity
	model.Parent = parent
	return function(place)
		model:PivotTo(place)
	end
end

local CREATORS: { [string]: (Instance) -> Move } = {
	UnicornPet = createUnicorn,
	VIP = createVip,
}

function ProductDisplay.has(key: string): boolean
	return CREATORS[key] ~= nil
end

-- Floats the item with its feet at a position. It goes when the parent does.
function ProductDisplay.show(key: string, position: Vector3, parent: Instance)
	local move = CREATORS[key](parent)
	move(CFrame.new(position))
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		if not parent:IsDescendantOf(Workspace) then
			connection:Disconnect()
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera or (camera.CFrame.Position - position).Magnitude > MAX_DISTANCE then
			return
		end
		local now = os.clock()
		local bob = Vector3.yAxis * math.sin(now * BOB_SPEED) * BOB_HEIGHT
		move(CFrame.new(position + bob) * CFrame.Angles(0, now * TURN_SPEED, 0))
	end)
end

return ProductDisplay
