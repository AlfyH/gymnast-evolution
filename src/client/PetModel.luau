-- Builds a pet out of parts. It stands on the ground at the origin, facing forwards (-Z).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Config"):WaitForChild("Pets"))

local RAINBOW_TAG = "RainbowLeotard" -- animated by RainbowController
local DARK = Color3.fromRGB(45, 32, 45)
local BEAK = Color3.fromRGB(255, 165, 50)
local GOLD = Color3.fromRGB(255, 215, 90)
local CHEEK = Color3.fromRGB(250, 145, 165)
local HEAD = Vector3.new(0, 1.75, -0.45) -- middle of the head

export type Piece = {
	size: Vector3,
	offset: CFrame,
	color: Color3,
	isBall: boolean,
	isBody: boolean, -- changes color on rainbow pets
}

local PetModel = {}

function PetModel.getPieces(pet: Pets.Pet): { Piece }
	local pieces: { Piece } = {}
	local function add(size: Vector3, offset: CFrame, color: Color3, isBall: boolean?)
		table.insert(pieces, {
			size = size,
			offset = offset,
			color = color,
			isBall = isBall == true,
			isBody = color == pet.Color,
		})
	end
	local function ball(size: number, x: number, y: number, z: number, color: Color3)
		add(Vector3.new(size, size, size), CFrame.new(x, y, z), color, true)
	end
	local function onHead(x: number, y: number, z: number): CFrame
		return CFrame.new(HEAD.X + x, HEAD.Y + y, HEAD.Z + z)
	end

	ball(1.3, 0, 0.8, 0.15, pet.Color)
	ball(0.95, 0, 0.72, -0.1, pet.Accent)
	ball(1.45, HEAD.X, HEAD.Y, HEAD.Z, pet.Color)
	for _, side in { -1, 1 } do
		for _, z in { -0.2, 0.5 } do
			ball(0.42, side * 0.38, 0.21, z, pet.Color)
		end

		if pet.Patches then
			add(Vector3.new(0.42, 0.46, 0.1), onHead(side * 0.3, 0.08, -0.63), pet.Patches)
		end
		add(Vector3.new(0.2, 0.3, 0.1), onHead(side * 0.3, 0.08, -0.69), DARK)
		add(
			Vector3.new(0.08, 0.1, 0.1),
			onHead(side * 0.3 + 0.04, 0.16, -0.71),
			Color3.new(1, 1, 1)
		)
		add(Vector3.new(0.18, 0.1, 0.1), onHead(side * 0.47, -0.16, -0.52), CHEEK)

		local earColor = pet.EarColor or pet.Color
		if pet.Ears == "Floppy" then
			local tilt = CFrame.Angles(0, 0, math.rad(side * 14))
			add(Vector3.new(0.22, 0.85, 0.5), onHead(side * 0.76, 0.05, 0.05) * tilt, earColor)
		elseif pet.Ears == "Pointy" then
			local tilt = CFrame.Angles(0, 0, math.rad(45 - side * 12))
			add(Vector3.new(0.5, 0.5, 0.2), onHead(side * 0.45, 0.62, 0) * tilt, earColor)
			add(Vector3.new(0.3, 0.3, 0.1), onHead(side * 0.45, 0.62, -0.08) * tilt, pet.Accent)
		elseif pet.Ears == "Round" then
			ball(0.55, side * 0.52, HEAD.Y + 0.6, HEAD.Z, earColor)
		end

		if pet.Wings then
			local tilt = CFrame.Angles(0, math.rad(side * 20), math.rad(side * 35))
			local size = if pet.Beak
				then Vector3.new(0.16, 0.8, 0.5)
				else Vector3.new(0.14, 1.1, 0.7)
			add(size, CFrame.new(side * 0.78, 0.95, 0.25) * tilt, pet.Wings)
		end
	end

	if pet.Beak then
		add(Vector3.new(0.42, 0.2, 0.4), onHead(0, -0.14, -0.78), BEAK)
	else
		ball(0.5, 0, HEAD.Y - 0.2, HEAD.Z - 0.55, pet.Accent)
		ball(0.18, 0, HEAD.Y - 0.08, HEAD.Z - 0.78, DARK)
	end
	if pet.Horn then
		for step = 0, 3 do
			local width = 0.26 - step * 0.055
			add(Vector3.new(width, 0.2, width), onHead(0, 0.76 + step * 0.18, -0.25), GOLD)
		end
	end
	if pet.Mane then
		for step = 0, 5 do
			local angle = math.rad(-20 + step * 32)
			local color = Color3.fromHSV(step / 6, 0.5, 1)
			ball(0.48, 0, HEAD.Y + math.cos(angle) * 0.68, HEAD.Z + math.sin(angle) * 0.68, color)
		end
	end
	if pet.LionMane then
		for step = 0, 11 do
			local angle = math.rad(step * 30)
			local color = Color3.fromHSV(step / 12, 0.5, 1)
			local x, y = math.sin(angle) * 0.8, math.cos(angle) * 0.76
			ball(0.58, x, HEAD.Y + y, HEAD.Z + 0.02, color)
		end
		ball(0.36, 0, 1.55, 1.3, Color3.fromHSV(0.9, 0.5, 1)) -- the tuft on its tail
	end
	if pet.Spikes then
		local turned = CFrame.Angles(math.rad(45), 0, 0)
		for step, place in
			{ Vector2.new(2.42, -0.2), Vector2.new(2, 0.22), Vector2.new(1.35, 0.55) }
		do
			local size = 0.42 - step * 0.04
			add(Vector3.new(0.14, size, size), CFrame.new(0, place.X, place.Y) * turned, pet.Spikes)
		end
	end

	if pet.Tail == "Short" then
		ball(0.38, 0, 0.85, 0.82, pet.EarColor or pet.Color)
	elseif pet.Tail == "Long" then
		local tilt = CFrame.Angles(math.rad(35), 0, 0)
		add(Vector3.new(0.2, 0.9, 0.2), CFrame.new(0, 1.15, 1) * tilt, pet.EarColor or pet.Color)
	else
		ball(0.6, 0, 1, 0.95, if pet.Mane then Color3.fromHSV(0.9, 0.45, 1) else pet.Color)
		ball(0.5, 0, 1.35, 1.2, if pet.Mane then Color3.fromHSV(0.55, 0.45, 1) else pet.Color)
		ball(0.36, 0, 1.65, 1.3, if pet.Mane then GOLD else pet.Accent)
	end
	return pieces
end

-- Returns the parts and where each goes, for moving them together.
function PetModel.create(pet: Pets.Pet, parent: Instance): (Model, { BasePart }, { CFrame })
	local model = Instance.new("Model")
	model.Name = pet.Name
	local parts, offsets = {}, {}
	for index, piece in PetModel.getPieces(pet) do
		local part = Instance.new("Part")
		part.Shape = if piece.isBall then Enum.PartType.Ball else Enum.PartType.Block
		part.Size = piece.size
		part.Color = piece.color
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		if pet.Rainbow and piece.isBody then
			CollectionService:AddTag(part, RAINBOW_TAG)
		end
		part.Parent = model
		parts[index] = part
		offsets[index] = piece.offset
	end
	model.Parent = parent
	return model, parts, offsets
end

return PetModel
