-- The coach's copying game: shows the skills to do, then hides them, both on the screen and in a
-- bubble above the coach. See CoachService.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local formatWait = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("formatWait"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))

local HURRY_SECONDS = 15 -- shows the time left from here
local REPLY_SECONDS = 2.5
-- What the coach says and shows, by the "CoachSays" attribute.
local SAYINGS: { [string]: { text: string, picture: string } } = {
	Start = { text = "Copy me! Do these in the same order!", picture = "👀" },
	Round = { text = "Great! Now one more!", picture = "👏" },
	Mistake = { text = "Oops! Look again!", picture = "❌ 👀" },
	Won = { text = "Wow! You copied everything!", picture = "🏆 🎉" },
	Lost = { text = "Good try! Come and play again!", picture = "👋" },
	NoSkills = { text = "Learn a skill in the candy arena first!", picture = "🔒 🤸 ⭐" },
}

local CoachController = {}

local function createBubble(coach: BasePart): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.Size = UDim2.fromScale(9, 2)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * 5.2
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Theme.PANEL
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Theme.TEXT
	label.Font = Theme.FONT
	label.TextScaled = true
	Theme.addCorner(label)
	label.Parent = gui
	gui.Parent = coach
	return label
end

function CoachController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "CoachGui"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local banner = Theme.createBanner(gui, "Coach", 140, 28)
	banner.Visible = false

	local bubbles: { [BasePart]: TextLabel } = {}

	player:GetAttributeChangedSignal("CoachSaysAt"):Connect(function()
		local saying = SAYINGS[player:GetAttribute("CoachSays") :: string]
		if saying then
			Speech.say(saying.text)
			Theme.pop(banner, 1.3)
		end
	end)
	player:GetAttributeChangedSignal("CoachDone"):Connect(function()
		Theme.pop(banner, 1.15)
	end)

	-- Everything while it is being shown, then only the ones already done.
	local function getText(): string?
		local now = Workspace:GetServerTimeNow()
		local saysAt = (player:GetAttribute("CoachSaysAt") :: number?) or -math.huge
		local saying = SAYINGS[(player:GetAttribute("CoachSays") :: string?) or ""]
		local isReplying = now - saysAt < REPLY_SECONDS
		local tricks = player:GetAttribute("CoachTricks") :: string?
		if not tricks then
			return if saying and isReplying then saying.picture else nil
		end

		local done = (player:GetAttribute("CoachDone") :: number?) or 0
		local isShowing = now < ((player:GetAttribute("CoachShowUntil") :: number?) or 0)
		local pictures = {}
		for index, icon in tricks:split(" ") do
			pictures[index] = if index <= done then "✅" elseif isShowing then icon else "❓"
		end
		local left = ((player:GetAttribute("CoachEndsAt") :: number?) or 0) - now
		return table.concat(pictures, " ")
			.. (if left < HURRY_SECONDS then `   ⏳ {formatWait(left)}` else "")
			.. (
				if isReplying and player:GetAttribute("CoachSays") == "Mistake"
					then "   ❌"
					else ""
			)
	end

	RunService.Heartbeat:Connect(function()
		local text = getText()
		banner.Visible = text ~= nil
		if text then
			banner.Text = text
		end
		for _, coach in CollectionService:GetTagged("Coach") do
			if coach:IsA("BasePart") then
				local bubble = bubbles[coach] or createBubble(coach)
				bubbles[coach] = bubble
				bubble.Text = `  {text or "👀 ➡️ 🤸"}  `
			end
		end
	end)
end

return CoachController
