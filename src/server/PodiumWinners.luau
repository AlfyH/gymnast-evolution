-- Copies of the last show's winners, cheering on the podium until the next show has new ones.
-- They stay even if the players themselves leave.
-- Podium steps are parts tagged "Podium" with a "Place" attribute.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local getStandingY = require(script.Parent.getStandingY)

-- Roblox's own cheer emotes, which every game can use.
local CHEERS = {
	[Enum.HumanoidRigType.R15] = "rbxassetid://507770677",
	[Enum.HumanoidRigType.R6] = "rbxassetid://129423030",
}
local NOT_COPIED = { "LuaSourceContainer", "ForceField", "BillboardGui", "Sound", "Tool" }
local SIGN_ABOVE_HEAD = 1.9
local MAX_DISTANCE = 90
local GOLD = Color3.fromRGB(255, 205, 70)

export type Winner = { player: Player, points: number }

local PodiumWinners = {}
local folder = Instance.new("Folder")
folder.Name = "PodiumWinners"

local function findStep(place: number): BasePart?
	for _, step in CollectionService:GetTagged("Podium") do
		if step:IsA("BasePart") and step:GetAttribute("Place") == place then
			return step
		end
	end
	return nil
end

-- A copy of how they look right now, or of their avatar if they have just fallen apart.
local function copyCharacter(player: Player): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.RootPart and humanoid.Health > 0 then
		local wasArchivable = character.Archivable
		character.Archivable = true -- characters can't be copied otherwise
		local copy = character:Clone()
		character.Archivable = wasArchivable
		return copy
	end
	local worked, avatar = pcall(function()
		return Players:CreateHumanoidModelFromUserIdAsync(player.UserId)
	end)
	return if worked then avatar else nil
end

local function addSign(root: BasePart, head: BasePart, name: string, points: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "WinnerSign"
	gui.Size = UDim2.fromScale(3.6, 1.5)
	gui.StudsOffsetWorldSpace = Vector3.yAxis
		* (root.CFrame:PointToObjectSpace(head.Position).Y + SIGN_ABOVE_HEAD)
	gui.MaxDistance = MAX_DISTANCE
	local function addLine(top: number, text: string, color: Color3)
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromScale(0, top)
		label.Size = UDim2.fromScale(1, 0.5)
		label.BackgroundTransparency = 1
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.3
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = text
		label.Parent = gui
	end
	addLine(0, name, GOLD)
	addLine(0.5, `💯 {points}`, Color3.new(1, 1, 1))
	gui.Parent = root
end

local function cheer(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	-- Without this they would still stand there, so it's fine if it can't be loaded.
	local worked, problem = pcall(function()
		local animation = Instance.new("Animation")
		animation.AnimationId = CHEERS[humanoid.RigType]
		local track = (animator :: Animator):LoadAnimation(animation)
		track.Looped = true
		track:Play()
	end)
	if not worked then
		warn(`Podium winners can't cheer: {problem}`)
	end
end

local function addWinner(step: BasePart, winner: Winner)
	local copy = copyCharacter(winner.player)
	local humanoid = copy and copy:FindFirstChildOfClass("Humanoid")
	local root = copy and copy:FindFirstChild("HumanoidRootPart")
	local head = copy and copy:FindFirstChild("Head")
	if
		not copy
		or not humanoid
		or not root
		or not root:IsA("BasePart")
		or not head
		or not head:IsA("BasePart")
	then
		return
	end

	copy.Name = winner.player.DisplayName
	for name in copy:GetAttributes() do -- such as the trick they were in the middle of
		copy:SetAttribute(name, nil)
	end
	for _, item in copy:GetDescendants() do
		for _, className in NOT_COPIED do
			if item:IsA(className) then
				item:Destroy()
				break
			end
		end
		if item:IsA("BasePart") then
			item.Anchored = item == root -- the rest hang off it, so that they can move
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		end
	end
	humanoid.EvaluateStateMachine = false -- only for show, so it needn't balance or walk
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local top = step.Position + Vector3.yAxis * step.Size.Y / 2
	local spot = Vector3.new(top.X, getStandingY(top.Y, humanoid, root), top.Z)
	copy.PrimaryPart = root
	copy:PivotTo(CFrame.lookAlong(spot, Vector3.zAxis)) -- facing the mat
	addSign(root, head, winner.player.DisplayName, winner.points)
	copy.Parent = folder
	cheer(humanoid)
end

-- Best first. Replaces the last winners.
function PodiumWinners.show(winners: { Winner })
	folder:ClearAllChildren()
	folder.Parent = Workspace
	for place, winner in winners do
		local step = findStep(place)
		if step then
			task.spawn(addWinner, step, winner)
		end
	end
end

return PodiumWinners
