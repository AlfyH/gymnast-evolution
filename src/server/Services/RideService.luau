-- Lobby: swinging on the bars and rings, and riding the zip lines. Jumping while swinging
-- flies to the next one, or down to the mat from the last, and waiting too long means falling off. RideController animates it.
-- Each is a part tagged "Ride", facing the way it swings, with these attributes:
--   RideName, Kind  "Bar", "Rings" or "Zip"
--   Length          of the ropes
--   Next            the RideName to fly to, if any
--   Landing         where to get off; without one, they can only go on to the next one
--   EndPoint        for a zip line, where the hands finish
-- A part tagged "RidePrompt" with the same RideName is where to stand to get on.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local getStrengthMultiplier = require(script.Parent.Parent.getStrengthMultiplier)
local Landings = require(script.Parent.Parent.Landings)
local RideMotion = require(ReplicatedStorage.Shared.RideMotion)

local RIDE_TAG = "Ride"
local PROMPT_TAG = "RidePrompt"
local PROMPT_DISTANCE = 6
local FLY_SECONDS = 0.8
local ZIP_SPEED = 20 -- studs per second
local MIN_SWING_SECONDS = 0.5 -- before letting go again
local MAX_SWING_SECONDS = 2 -- then they lose their grip and fall
local LATE_SECONDS = 0.2 -- for a jump just in time to get here from their device
local STRENGTH_PER_MOVE = 2
local PROMPT_TEXT = { Bar = "🤸 Swing", Rings = "⭕ Swing", Zip = "💨 Zip" }
local ATTRIBUTES =
	{ "RideKind", "RideStart", "RideSeconds", "RideFrom", "RideTo", "RideLength", "RideName" }

type Session = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	ride: BasePart?, -- what they are on or flying to, so that nobody else takes it
	canLetGo: boolean, -- only while swinging
	since: number,
	died: RBXScriptConnection,
}

local RideService = {}
local sessions: { [Player]: Session } = {}

local function findRide(name: unknown): BasePart?
	for _, ride in CollectionService:GetTagged(RIDE_TAG) do
		if name and ride:IsA("BasePart") and ride:GetAttribute("RideName") == name then
			return ride
		end
	end
	return nil
end

local function isTaken(ride: BasePart): boolean
	for _, session in sessions do
		if session.ride == ride then
			return true
		end
	end
	return false
end

local function getScale(root: BasePart): number
	return root.Size.Y / 2
end

local function stop(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	session.died:Disconnect()
	for _, name in ATTRIBUTES do
		session.character:SetAttribute(name, nil)
	end
	session.root.Anchored = false
end

local function setMotion(
	session: Session,
	kind: string,
	from: CFrame,
	to: CFrame,
	seconds: number?,
	length: number?
)
	local character = session.character
	session.since = os.clock()
	character:SetAttribute("RideFrom", from)
	character:SetAttribute("RideTo", to)
	character:SetAttribute("RideSeconds", seconds)
	character:SetAttribute("RideLength", length)
	character:SetAttribute("RideName", session.ride and session.ride:GetAttribute("RideName"))
	character:SetAttribute("RideKind", kind)
	character:SetAttribute("RideStart", Workspace:GetServerTimeNow())
end

local function getLanding(session: Session, ride: BasePart): CFrame
	local spot = ride:GetAttribute("Landing") :: Vector3
	local isR15 = session.humanoid.RigType == Enum.HumanoidRigType.R15
	local legs = if isR15 then session.humanoid.HipHeight else 2
	return ride.CFrame.Rotation + spot + Vector3.yAxis * (legs + session.root.Size.Y / 2)
end

local function hang(player: Player, session: Session, ride: BasePart, from: CFrame)
	local length = (ride:GetAttribute("Length") :: number?) or 0
	session.ride = ride
	session.canLetGo = true
	session.root.CFrame = RideMotion.getHang(ride.CFrame, length, 0, getScale(session.root))
	setMotion(session, "Hang", from, ride.CFrame, MAX_SWING_SECONDS, length)
	local since = session.since
	task.delay(MAX_SWING_SECONDS + LATE_SECONDS, function()
		if sessions[player] == session and session.canLetGo and session.since == since then
			stop(player)
		end
	end)
end

local function finish(player: Player, session: Session, name: string, landing: CFrame)
	session.root.CFrame = landing
	stop(player)
	local multiplier = getStrengthMultiplier(player)
	DataService.addStrength(player, STRENGTH_PER_MOVE * multiplier)
	Landings.fire(player, name, landing.Position)
end

local function zip(player: Player, session: Session, ride: BasePart)
	local hands = Vector3.yAxis * RideMotion.HANG_DISTANCE * getScale(session.root)
	local finishAt = ride:GetAttribute("EndPoint") :: Vector3
	local direction = (finishAt - ride.Position) * Vector3.new(1, 0, 1)
	local facing = CFrame.lookAlong(Vector3.zero, direction.Unit)
	local seconds = (finishAt - ride.Position).Magnitude / ZIP_SPEED
	session.ride = ride
	setMotion(
		session,
		"Zip",
		facing + ride.Position - hands,
		facing + finishAt - hands,
		seconds,
		nil
	)
	task.wait(seconds)
	if sessions[player] == session then
		local landing = getLanding(session, ride)
		finish(player, session, "Zip", facing + landing.Position)
	end
end

local function getOn(player: Player, ride: BasePart)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	-- An anchored body is already busy with something else, such as a trick.
	if sessions[player] or root.Anchored then
		return
	end
	local isZip = ride:GetAttribute("Kind") == "Zip"
	if not isZip and isTaken(ride) then -- a zip line can carry several at once
		return
	end

	local session: Session = {
		character = character,
		humanoid = humanoid,
		root = root,
		canLetGo = false,
		since = os.clock(),
		died = humanoid.Died:Once(function()
			stop(player)
		end),
	}
	sessions[player] = session
	humanoid.Sit = false
	root.Anchored = true
	if isZip then
		zip(player, session, ride)
	else
		hang(player, session, ride, ride.CFrame.Rotation + root.Position)
	end
end

-- Lets go: flies to the next one if it's free, or else down to the mat.
local function onMoveRide(player: Player)
	local session = sessions[player]
	local ride = session and session.ride
	if not session or not ride or not session.canLetGo then
		return
	end
	if os.clock() - session.since < MIN_SWING_SECONDS then
		return
	end

	local scale = getScale(session.root)
	local now = Workspace:GetServerTimeNow()
	local motion = RideMotion.sample(session.character, now, scale)
	local from = if motion then motion.cframe else session.root.CFrame
	local nextRide = findRide(ride:GetAttribute("Next"))
	if nextRide and isTaken(nextRide) then
		nextRide = nil
	end
	if not nextRide and not ride:GetAttribute("Landing") then
		return
	end
	session.canLetGo = false

	if nextRide then
		local length = (nextRide:GetAttribute("Length") :: number?) or 0
		local target = RideMotion.getHang(nextRide.CFrame, length, 0, scale)
		session.ride = nextRide
		setMotion(session, "Fly", from, target, FLY_SECONDS, nil)
		session.root.CFrame = target
		task.wait(FLY_SECONDS)
		if sessions[player] == session then
			hang(player, session, nextRide, target)
			local multiplier = getStrengthMultiplier(player)
			DataService.addStrength(player, STRENGTH_PER_MOVE * multiplier)
		end
	else
		local landing = getLanding(session, ride)
		session.ride = nil
		setMotion(session, "Fly", from, landing, FLY_SECONDS, nil)
		session.root.CFrame = landing
		task.wait(FLY_SECONDS)
		if sessions[player] == session then
			finish(player, session, ride:GetAttribute("Kind") :: string, landing)
		end
	end
end

local function addPrompt(part: Instance)
	local ride = findRide(part:GetAttribute("RideName"))
	if not ride then
		warn(`{part:GetFullName()} needs a RideName attribute matching a ride`)
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = ""
	prompt.ActionText = PROMPT_TEXT[ride:GetAttribute("Kind") :: string]
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		getOn(player, ride)
	end)
	prompt.Parent = part
end

local function watchPlayer(player: Player)
	player.CharacterRemoving:Connect(function()
		stop(player)
	end)
end

function RideService.start()
	for _, part in CollectionService:GetTagged(PROMPT_TAG) do
		addPrompt(part)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(stop)
	ReplicatedStorage.Shared.Remotes.MoveRide.OnServerEvent:Connect(onMoveRide)
end

return RideService
