-- Puts an aura's effects around a character, replacing any it already has.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Auras = require(ReplicatedStorage.Shared.Config.Auras)
local rainbow = require(ReplicatedStorage.Shared.rainbow)

local FOLDER_NAME = "Aura"
local ORB_TAG = "AuraOrb" -- AuraController moves these around the player

local AuraStyle = {}

local function getColors(aura: Auras.Aura): ColorSequence
	return if aura.Rainbow then rainbow else ColorSequence.new(aura.Color, aura.Accent)
end

local function addOrbs(folder: Folder, root: BasePart, aura: Auras.Aura, count: number)
	for index = 1, count do
		local orb = Instance.new("Part")
		orb.Name = "Orb"
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.one * 0.45
		orb.Material = Enum.Material.SmoothPlastic
		orb.Color = if aura.Rainbow
			then Color3.fromHSV(index / count, 0.75, 1)
			else aura.Color:Lerp(aura.Accent, index % 2)
		orb.CanCollide = false
		orb.CanTouch = false
		orb.CanQuery = false
		orb.CastShadow = false
		orb.Massless = true

		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = orb
		weld.C0 = CFrame.Angles(0, 2 * math.pi * index / count, 0) * CFrame.new(3, 0, 0)
		weld:SetAttribute("Place", index / count) -- how far around the circle
		weld.Parent = orb
		CollectionService:AddTag(weld, ORB_TAG)
		orb.Parent = folder
	end
end

function AuraStyle.apply(character: Model, root: BasePart, aura: Auras.Aura?)
	local old = character:FindFirstChild(FOLDER_NAME)
	if old then
		old:Destroy()
	end
	if not aura then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME

	-- Emitters and lights only work directly inside a part, so this invisible one holds them.
	local holder = Instance.new("Part")
	holder.Name = "Effects"
	holder.Size = Vector3.new(3, 4.5, 3)
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = holder
	weld.Parent = holder
	holder.Parent = folder

	local colors = getColors(aura)
	local wisps = Instance.new("ParticleEmitter")
	wisps.Texture = "rbxasset://textures/particles/smoke_main.dds"
	wisps.Color = colors
	wisps.Rate = aura.Wisps
	wisps.Lifetime = NumberRange.new(0.7, 1.2)
	wisps.Speed = NumberRange.new(2, 4)
	wisps.Size = NumberSequence.new(1.6, 0.3)
	wisps.Transparency = NumberSequence.new(0.82, 1) -- faint, so the player can still be seen
	wisps.Rotation = NumberRange.new(0, 360)
	wisps.LightEmission = 0.1 -- higher adds up to white where wisps overlap
	wisps.LightInfluence = 1 -- as dark or light as everything around it
	wisps.LockedToPart = true
	wisps.Parent = holder

	if aura.Sparkles then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Color = colors
		sparkles.Rate = aura.Sparkles
		sparkles.Lifetime = NumberRange.new(0.5, 1)
		sparkles.Speed = NumberRange.new(1, 3)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Size = NumberSequence.new(0.3, 0)
		sparkles.LightEmission = 0.3
		sparkles.LightInfluence = 1
		sparkles.Parent = holder
	end
	if aura.Glow then
		local light = Instance.new("PointLight")
		light.Color = aura.Color
		light.Brightness = aura.Glow
		light.Range = 7
		light.Parent = holder
	end
	if aura.Orbs then
		addOrbs(folder, root, aura, aura.Orbs)
	end
	folder.Parent = character
end

return AuraStyle
