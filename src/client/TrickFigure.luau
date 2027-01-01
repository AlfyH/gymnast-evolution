-- A little stick gymnast that acts out a trick over and over, so that players can see what it is
-- without reading its name. Uses the same movements as the real tricks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tricks = require(Shared:WaitForChild("Config"):WaitForChild("Tricks"))
local TrickAnimations = require(script.Parent:WaitForChild("TrickAnimations"))

local REST_SECONDS = 0.5 -- between goes
local VIEW_STUDS = 9 -- how much fits in the picture, from top to bottom
local MAX_RISE = 2.5 -- studs; the real tricks go too high to fit
local FLOOR = 0.94 -- how far down the picture the floor is
local BODY_COLOR = Color3.fromRGB(255, 120, 180)
local LEG_COLOR = Color3.fromRGB(120, 215, 255)
local SKIN_COLOR = Color3.fromRGB(255, 220, 190)

export type Figure = {
	frame: Frame,
	setTrick: (string?) -> (), -- nil hides the figure
	destroy: () -> (),
}

type Line = { part: Frame, from: string, to: string }

local TrickFigure = {}

local function turn(x: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), 0, math.rad(z))
end

-- Where each joint is, in studs from the floor under the body.
function TrickFigure.getJoints(trick: Tricks.Trick, time: number): { [string]: Vector3 }
	local pose, flight = TrickAnimations.sample(trick.Id, time)
	local rise = math.min(trick.Height, MAX_RISE) * 4 * flight * (1 - flight)
	if flight == 0 or flight == 1 then
		local thigh, shin = math.rad(pose.Legs), math.rad(pose.Legs - pose.Knees)
		rise = math.cos(thigh) + math.cos(shin) - 2
	end
	local spin = trick.Turn * flight * 2 * math.pi
	local body = CFrame.new(0, 3 + rise, 0) * CFrame.Angles(spin.X, spin.Y, spin.Z)

	local chest = body * CFrame.new(0, -0.4, 0) * turn(-pose.Waist, 0)
	local neck = chest * CFrame.new(0, 1.3, 0)
	local joints = {
		Hips = (body * CFrame.new(0, -1, 0)).Position,
		Neck = neck.Position,
		Head = (neck * turn(-pose.Neck, 0) * CFrame.new(0, 0.7, 0)).Position,
	}
	for side, sign in { Left = -1, Right = 1 } do
		local upperArm = chest
			* CFrame.new(sign * 0.9, 1.1, 0)
			* turn(pose.Arms, sign * pose.ArmsOut)
		local elbow = upperArm * CFrame.new(0, -0.9, 0)
		joints[side .. "Shoulder"] = upperArm.Position
		joints[side .. "Elbow"] = elbow.Position
		joints[side .. "Hand"] = (elbow * turn(pose.Elbows, 0) * CFrame.new(0, -1, 0)).Position

		local thigh = body
			* CFrame.new(sign * 0.4, -1, 0)
			* turn(pose.Legs - sign * pose.Split, sign * pose.LegsOut)
		local knee = thigh * CFrame.new(0, -1, 0)
		joints[side .. "Knee"] = knee.Position
		joints[side .. "Foot"] = (knee * turn(-pose.Knees, 0) * CFrame.new(0, -1, 0)).Position
	end
	return joints
end

local function isShown(frame: GuiObject): boolean
	local instance: Instance? = frame
	while instance do
		if instance:IsA("GuiObject") and not instance.Visible then
			return false
		elseif instance:IsA("LayerCollector") then
			return instance.Enabled
		end
		instance = instance.Parent
	end
	return false
end

-- Fills the parent unless the frame is moved or resized afterwards.
function TrickFigure.create(parent: Instance, trickId: string?): Figure
	local frame = Instance.new("Frame")
	frame.Name = "TrickFigure"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1

	local function createLine(from: string, to: string, color: Color3): Line
		local part = Instance.new("Frame")
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.BackgroundColor3 = color
		part.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = part
		part.Parent = frame
		return { part = part, from = from, to = to }
	end
	local lines = { createLine("Hips", "Neck", BODY_COLOR) }
	for _, side in { "Left", "Right" } do
		table.insert(lines, createLine(side .. "Shoulder", side .. "Elbow", SKIN_COLOR))
		table.insert(lines, createLine(side .. "Elbow", side .. "Hand", SKIN_COLOR))
		table.insert(lines, createLine("Hips", side .. "Knee", LEG_COLOR))
		table.insert(lines, createLine(side .. "Knee", side .. "Foot", LEG_COLOR))
	end
	local head = createLine("Head", "Head", SKIN_COLOR).part
	frame.Parent = parent

	local trick: Tricks.Trick? = nil
	local startTime = os.clock()
	local function setTrick(id: string?)
		trick = nil
		for _, each in Tricks do
			if each.Id == id then
				trick = each
			end
		end
		frame.Visible = trick ~= nil
		startTime = os.clock()
	end

	local connection = RunService.Heartbeat:Connect(function()
		if not trick or not isShown(frame) then
			return
		end
		local elapsed = (os.clock() - startTime) % (trick.Seconds + REST_SECONDS)
		local joints = TrickFigure.getJoints(trick, math.min(elapsed / trick.Seconds, 1))

		local size = frame.AbsoluteSize
		local scale = math.min(size.X, size.Y) / VIEW_STUDS
		-- Sideways tricks are seen from the front, and the rest from the side.
		local fromFront = trick.Turn.Z ~= 0
		local function project(point: Vector3): Vector2
			local across = if fromFront then point.X else -point.Z
			return Vector2.new(size.X / 2 + across * scale, size.Y * FLOOR - point.Y * scale)
		end
		for _, line in lines do
			local from, to = project(joints[line.from]), project(joints[line.to])
			local middle, along = (from + to) / 2, to - from
			local width = math.max(scale * 0.6, 2)
			line.part.Position = UDim2.fromOffset(middle.X, middle.Y)
			line.part.Size = UDim2.fromOffset(along.Magnitude + width * 0.6, width)
			line.part.Rotation = math.deg(math.atan2(along.Y, along.X))
		end
		local top = project(joints.Head)
		head.Position = UDim2.fromOffset(top.X, top.Y)
		head.Size = UDim2.fromOffset(scale * 1.5, scale * 1.5)
	end)
	setTrick(trickId)

	return {
		frame = frame,
		setTrick = setTrick,
		destroy = function()
			connection:Disconnect()
			frame:Destroy()
		end,
	}
end

return TrickFigure
