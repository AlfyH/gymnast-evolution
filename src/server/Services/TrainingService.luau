-- Lobby: passively grants strength while a player is on the pull-up bar, for a few minutes at a time.
-- Any part tagged "PullUpBar" works as a bar; its long side must be its X axis.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BarService = require(script.Parent.BarService)
local DataService = require(script.Parent.DataService)
local getStrengthMultiplier = require(script.Parent.Parent.getStrengthMultiplier)
local Shared = ReplicatedStorage.Shared
local TrainingConfig = require(Shared.Config.Training)

local BAR_TAG = "PullUpBar"

type Session = {
	character: Model,
	root: BasePart,
	temporary: { Instance },
	diedConnection: RBXScriptConnection?,
}

local TrainingService = {}
local sessions: { [Player]: Session } = {}

-- Where the character hangs: below the bar, on the side they approached from, facing it.
local function getHangCFrame(bar: BasePart, root: BasePart, scale: number): CFrame
	local offset = bar.CFrame:PointToObjectSpace(root.Position)
	local maxX = math.max(bar.Size.X / 2 - 1.5, 0)
	local grip = bar.CFrame:PointToWorldSpace(Vector3.new(math.clamp(offset.X, -maxX, maxX), 0, 0))

	local axis = bar.CFrame.RightVector
	local facing = axis:Cross(Vector3.yAxis).Unit
	if facing:Dot(root.Position - bar.Position) > 0 then
		facing = -facing
	end

	local position = grip
		- facing * TrainingConfig.BodyOffset * scale
		- Vector3.yAxis * TrainingConfig.HangDistance * scale
	return CFrame.lookAt(position, position + facing)
end

-- Keeps one hand on the bar while the body moves. R15 avatars only.
local function gripBar(
	session: Session,
	humanoid: Humanoid,
	bar: BasePart,
	side: string,
	position: Vector3
)
	local hand = session.character:FindFirstChild(side .. "Hand")
	local upperArm = session.character:FindFirstChild(side .. "UpperArm")
	if not hand or not upperArm then
		return
	end

	local target = Instance.new("Attachment")
	target.Name = "PullUpGrip"
	target.Parent = bar
	target.WorldPosition = position

	local ik = Instance.new("IKControl")
	ik.Name = "PullUp" .. side .. "Arm"
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = upperArm
	ik.EndEffector = hand
	ik.Target = target
	ik.Parent = humanoid

	table.insert(session.temporary, target)
	table.insert(session.temporary, ik)
end

local function stopTraining(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil

	if session.diedConnection then
		session.diedConnection:Disconnect()
	end
	for _, instance in session.temporary do
		instance:Destroy()
	end
	session.character:SetAttribute("PullUpStart", nil)
	session.character:SetAttribute("PullUpFrom", nil)
	session.character:SetAttribute("PullUpCFrame", nil)
	session.root.Anchored = false
end

local function startTraining(player: Player, bar: BasePart)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if sessions[player] or not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	if root.Anchored then -- busy with something else, such as a trick
		return
	end

	local session: Session = { character = character, root = root, temporary = {} }
	sessions[player] = session

	local scale = root.Size.Y / 2
	local hangCFrame = getHangCFrame(bar, root, scale)
	local fromCFrame = hangCFrame.Rotation + root.Position
	humanoid.Sit = false
	root.Anchored = true
	root.CFrame = hangCFrame

	local offset = bar.CFrame:PointToObjectSpace(hangCFrame.Position)
	local grip = bar.CFrame:PointToWorldSpace(Vector3.new(offset.X, 0, 0))
	local handOffset = hangCFrame.RightVector * TrainingConfig.GripHalfWidth * scale
	gripBar(session, humanoid, bar, "Left", grip - handOffset)
	gripBar(session, humanoid, bar, "Right", grip + handOffset)

	-- Clients read these to animate the pull-up (see TrainingController).
	character:SetAttribute("PullUpFrom", fromCFrame)
	character:SetAttribute("PullUpCFrame", hangCFrame)
	character:SetAttribute("PullUpStart", Workspace:GetServerTimeNow())

	session.diedConnection = humanoid.Died:Once(function()
		stopTraining(player)
	end)

	task.spawn(function()
		local count = 0
		while true do
			task.wait(TrainingConfig.SecondsPerRep)
			if sessions[player] ~= session then
				return
			end
			count += 1
			local amount = BarService.getStrengthForRep(player, count)
				* getStrengthMultiplier(player)
			DataService.addStrength(player, amount)
			if count * TrainingConfig.SecondsPerRep >= TrainingConfig.MaxSeconds then
				stopTraining(player)
				return
			end
		end
	end)
end

local function setUpBar(bar: Instance)
	if not bar:IsA("BasePart") then
		warn(`{bar:GetFullName()} is tagged {BAR_TAG} but is not a part`)
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Pull-up bar"
	prompt.ActionText = "💪 Train"
	prompt.MaxActivationDistance = 8 -- so that it can't be reached from the freestyle mat
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		startTraining(player, bar)
	end)
	prompt.Parent = bar
end

local function watchPlayer(player: Player)
	player.CharacterRemoving:Connect(function()
		stopTraining(player)
	end)
end

function TrainingService.start()
	CollectionService:GetInstanceAddedSignal(BAR_TAG):Connect(setUpBar)
	for _, bar in CollectionService:GetTagged(BAR_TAG) do
		setUpBar(bar)
	end

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(stopTraining)

	Shared.Remotes.StopTraining.OnServerEvent:Connect(stopTraining)
end

return TrainingService
