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
local SHOULDER = Vector3.new(0.5, 1.05, 0.25) -- where big wings join on
local FLAP_ANGLE = math.rad(24)
local FLAPS_PER_SECOND = 1.6
local ORB_TURN_SPEED = 1.8 -- radians per second
local RIBBON_STRIPES = 6
local RIBBON_HEIGHT = 1.1 -- as a part of the body's size
local HEAD = Vector3.new(0, 1.75, -0.45) -- middle of the head

export type Piece = {
	size: Vector3,
	offset: CFrame,
	color: Color3,
	isBall: boolean,
	isBody: boolean, -- changes color on rainbow pets
	wingSide: number?, -- flaps; -1 or 1 for which side it is on
	isOrb: boolean?, -- circles the pet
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
			ball(0.42, side * 0.38, 0.21, z, pet.Hooves or pet.Color)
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
		if pet.RainbowWings then
			for feather = 0, 3 do
				local lean = math.rad(side * -(25 + feather * 22))
				local length = 1.5 - feather * 0.2
				local root = CFrame.new(side * SHOULDER.X, SHOULDER.Y, SHOULDER.Z + feather * 0.07)
				local place = root * CFrame.Angles(0, 0, lean) * CFrame.new(0, length / 2, 0)
				local color = Color3.fromHSV((0.92 + feather * 0.2) % 1, 0.45, 1)
				add(Vector3.new(0.42, length, 0.12), place, color)
				pieces[#pieces].wingSide = side
			end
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
	local orbs = pet.Orbs or 0
	for orb = 1, orbs do
		local turned = CFrame.Angles(0, orb / orbs * 2 * math.pi, 0)
		local place = turned * CFrame.new(0, if orb % 2 == 0 then 0.9 else 1.5, -1.5)
		add(Vector3.one * 0.3, place, Color3.fromHSV(orb / orbs, 0.5, 1), true)
		pieces[#pieces].isOrb = true
	end

	local scale = pet.Scale or 1
	for _, piece in pieces do
		piece.size *= scale
		piece.offset = piece.offset.Rotation + piece.offset.Position * scale
	end
	return pieces
end

-- Where a piece is at a time, compared with the pet, for the ones that move by themselves.
function PetModel.getOffset(pet: Pets.Pet, piece: Piece, time: number): CFrame
	local side = piece.wingSide
	if side then
		local joint = SHOULDER * (pet.Scale or 1)
		local hinge = CFrame.new(side * joint.X, joint.Y, joint.Z)
		local flap = math.sin(time * FLAPS_PER_SECOND * 2 * math.pi) * FLAP_ANGLE
		return hinge * CFrame.Angles(0, 0, side * flap) * hinge:Inverse() * piece.offset
	elseif piece.isOrb then
		return CFrame.Angles(0, time * ORB_TURN_SPEED, 0) * piece.offset
	end
	return piece.offset
end

-- Stripes side by side, each left behind by a pair of points on the back of the body.
local function addRibbon(body: BasePart)
	local stripe = body.Size.Y * RIBBON_HEIGHT / RIBBON_STRIPES
	local function addPoint(index: number): Attachment
		local point = Instance.new("Attachment")
		point.Position = Vector3.new(0, (RIBBON_STRIPES / 2 - index) * stripe, body.Size.Z / 2)
		point.Parent = body
		return point
	end
	local top = addPoint(0)
	for index = 1, RIBBON_STRIPES do
		local bottom = addPoint(index)
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Color = ColorSequence.new(Color3.fromHSV((index - 1) / RIBBON_STRIPES, 0.5, 1))
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.LightEmission = 0
		trail.Lifetime = 0.9
		trail.MaxLength = 14
		trail.Parent = body
		top = bottom
	end
end

-- Floats off the pet and hangs in the air, so it leaves a trail behind when it moves.
local function addSparkles(body: BasePart)
	local colors = {}
	for step = 0, 5 do
		colors[step + 1] = ColorSequenceKeypoint.new(step / 5, Color3.fromHSV(step / 6, 0.55, 1))
	end
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(colors)
	sparkles.LightEmission = 0
	sparkles.Size = NumberSequence.new(0.45, 0)
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = 9
	sparkles.Speed = NumberRange.new(0.3, 1)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = body
end

-- Returns the parts and the piece each was made from, for moving them together.
function PetModel.create(pet: Pets.Pet, parent: Instance): (Model, { BasePart }, { Piece })
	local model = Instance.new("Model")
	model.Name = pet.Name
	local parts = {}
	local pieces = PetModel.getPieces(pet)
	for index, piece in pieces do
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
	end
	if pet.Sparkles then
		addSparkles(parts[1])
	end
	if pet.Ribbon then
		addRibbon(parts[1])
	end
	model.Parent = parent
	return model, parts, pieces
end

return PetModel
