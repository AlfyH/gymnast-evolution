-- Bends a character's joints into a pose. R15 avatars only; on R6 ones it does nothing.
-- Call apply every frame from RunService.PreSimulation, after Roblox's own animations have run.

-- Angles are in degrees. Anything left out keeps the character's normal animation.
export type Pose = {
	Arms: number?, -- raised forwards: 90 is straight ahead, 180 is overhead
	ArmsOut: number?, -- raised sideways
	Elbows: number?, -- bend
	Legs: number?, -- raised forwards
	LegsOut: number?, -- straddled sideways
	Split: number?, -- left leg forwards and right leg back
	Knees: number?, -- bend
	Ankles: number?, -- toes up; negative points the toes
	Waist: number?, -- bend forwards; negative arches back
	Neck: number?, -- chin to chest; negative looks up
}

type Joints = { [string]: any } -- Motor6D or AnimationConstraint, by name

local BodyPose = {}
local posed: { [Model]: Joints } = {}

local function findJoints(character: Model): Joints
	local joints = {}
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("Motor6D") or descendant:IsA("AnimationConstraint") then
			joints[descendant.Name] = descendant
		end
	end
	return joints
end

local function angles(x: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), 0, math.rad(z))
end

-- A weight of 1 is fully in the pose, and 0 is fully in the normal animation.
function BodyPose.apply(character: Model, pose: Pose, weight: number)
	local joints = posed[character]
	if not joints then
		joints = findJoints(character)
		posed[character] = joints
	end

	local function set(name: string, target: CFrame)
		local joint = joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, weight)
		end
	end

	if pose.Arms or pose.ArmsOut then
		local raise, out = pose.Arms or 0, pose.ArmsOut or 0
		set("LeftShoulder", angles(raise, -out))
		set("RightShoulder", angles(raise, out))
	end
	if pose.Elbows then
		set("LeftElbow", angles(pose.Elbows, 0))
		set("RightElbow", angles(pose.Elbows, 0))
	end
	if pose.Legs or pose.LegsOut or pose.Split then
		local raise, out, split = pose.Legs or 0, pose.LegsOut or 0, pose.Split or 0
		set("LeftHip", angles(raise + split, -out))
		set("RightHip", angles(raise - split, out))
	end
	if pose.Knees then
		set("LeftKnee", angles(-pose.Knees, 0))
		set("RightKnee", angles(-pose.Knees, 0))
	end
	if pose.Ankles then
		set("LeftAnkle", angles(pose.Ankles, 0))
		set("RightAnkle", angles(pose.Ankles, 0))
	end
	if pose.Waist then
		set("Waist", angles(-pose.Waist, 0))
	end
	if pose.Neck then
		set("Neck", angles(-pose.Neck, 0))
	end
end

-- Returns the character to its normal animation.
function BodyPose.clear(character: Model)
	local joints = posed[character]
	posed[character] = nil
	if joints then
		for _, joint in joints do
			joint.Transform = CFrame.identity
		end
	end
end

return BodyPose
