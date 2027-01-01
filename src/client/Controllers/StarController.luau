-- Stars to catch around the freestyle mat and the obby park: hides the ones already found, and counts them at the
-- top of the screen while on or above either.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = Shared:WaitForChild("Remotes")
local formatWait = require(Shared:WaitForChild("formatWait"))
local collectStar = Remotes:WaitForChild("CollectStar") :: RemoteEvent
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local popUp = require(script.Parent.Parent:WaitForChild("popUp"))

local TAG = "Star"
local REACH = 4 -- studs from the middle of the body
local RETRY_SECONDS = 1 -- before asking for the same star again
local MARGIN = 3 -- around the edges
local BOB_HEIGHT = 0.4
local BOB_SECONDS = 2

local StarController = {}

local function isOver(part: BasePart, position: Vector3): boolean
	local offset = part.CFrame:PointToObjectSpace(position)
	return math.abs(offset.X) <= part.Size.X / 2 + MARGIN
		and math.abs(offset.Z) <= part.Size.Z / 2 + MARGIN
end

local function isNearStars(position: Vector3): boolean
	for _, floor in CollectionService:GetTagged("TrickFloor") do
		if
			floor:IsA("BasePart")
			and floor:GetAttribute("Freestyle")
			and isOver(floor, position)
		then
			return true
		end
	end
	for _, floor in CollectionService:GetTagged("ObbyFloor") do
		if floor:IsA("BasePart") and isOver(floor, position) then
			return true
		end
	end
	return false
end

function StarController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarGui"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local counter = Theme.createBanner(gui, "Counter", 96, 22) -- below the skill and save messages

	local askedAt: { [number]: number } = {}
	local explained = false

	local function isFound(index: number): boolean
		local found = player:GetAttribute("StarsFound") :: string?
		return not found or found:sub(index, index) ~= "0"
	end

	local function updateCounter()
		local readyAt = player:GetAttribute("StarsReadyAt") :: number?
		if readyAt then
			counter.Text = `⭐ ⏳ {formatWait(readyAt - Workspace:GetServerTimeNow())}`
		else
			local found = (player:GetAttribute("StarsFound") :: string?) or ""
			local _, count = found:gsub("1", "")
			counter.Text = `⭐ {count}/{#found}`
		end
	end

	player:GetAttributeChangedSignal("StarsFound"):Connect(function()
		updateCounter()
		Theme.pop(counter, 1.3)
	end)

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local position = if root and root:IsA("BasePart") then root.Position else nil
		local isNear = position ~= nil and isNearStars(position)
		-- The other games need the space while they are going.
		gui.Enabled = isNear
			and not player:GetAttribute("CoachTricks")
			and not Workspace:GetAttribute("ShowStartsAt")
			and not Workspace:GetAttribute("ShowEndsAt")
		if gui.Enabled then
			updateCounter()
			if not explained then
				explained = true
				Speech.say("Catch all the stars!")
			end
		end

		local bob = math.sin(os.clock() / BOB_SECONDS * 2 * math.pi) * BOB_HEIGHT
		for _, star in CollectionService:GetTagged(TAG) do
			local index = star:GetAttribute("Index") :: number?
			local picture = star:FindFirstChild("Picture") :: BillboardGui?
			if not star:IsA("BasePart") or not index or not picture then
				continue
			end
			local found = isFound(index)
			picture.Enabled = not found
			picture.StudsOffsetWorldSpace = Vector3.yAxis * bob
			if
				position
				and not found
				and (position - star.Position).Magnitude <= REACH
				and os.clock() - (askedAt[index] or -math.huge) > RETRY_SECONDS
			then
				askedAt[index] = os.clock()
				collectStar:FireServer(index)
				LandingEffects.confetti(star.Position, Theme.YELLOW, 12)
				popUp(star.Position, "⭐", Theme.YELLOW, 2)
			end
		end
	end)
end

return StarController
