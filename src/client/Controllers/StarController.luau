-- Stars to catch around the freestyle mat and the obby park: hides the ones already found, and counts them at the
-- side of the screen while on or above either.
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
local SideBar = require(script.Parent.Parent:WaitForChild("SideBar"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local popUp = require(script.Parent.Parent:WaitForChild("popUp"))

local TAG = "Star"
local REACH = 4 -- studs from the middle of the body
local RETRY_SECONDS = 1 -- before asking for the same star again
local MARGIN = 3 -- around the edges
local BADGE_ORDER = 50 -- below wins and strength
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
	local setCounter, badge = SideBar.addBadge("⭐", Theme.YELLOW, BADGE_ORDER)
	badge.Visible = false

	local askedAt: { [number]: number } = {}

	local function isFound(index: number): boolean
		local found = player:GetAttribute("StarsFound") :: string?
		return not found or found:sub(index, index) ~= "0"
	end

	local function updateCounter(grew: boolean)
		local readyAt = player:GetAttribute("StarsReadyAt") :: number?
		if readyAt then
			setCounter(`⏳ {formatWait(readyAt - Workspace:GetServerTimeNow())}`, grew)
		else
			local found = (player:GetAttribute("StarsFound") :: string?) or ""
			local _, count = found:gsub("1", "")
			setCounter(`{count}/{#found}`, grew)
		end
	end

	player:GetAttributeChangedSignal("StarsFound"):Connect(function()
		updateCounter(true)
	end)

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local position = if root and root:IsA("BasePart") then root.Position else nil
		badge.Visible = position ~= nil and isNearStars(position)
		if badge.Visible then
			updateCounter(false)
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
