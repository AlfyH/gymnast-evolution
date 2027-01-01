-- On-screen display: strength and win totals, a hint for beginners while training, a warning if progress can't be
-- saved, and a button that turns reading aloud on and off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SideBar = require(script.Parent.Parent:WaitForChild("SideBar"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local formatNumber = require(Shared:WaitForChild("formatNumber"))

local SHORTEN_FROM = 100_000 -- the badges have no room for longer numbers
local UNITS = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

local HudController = {}

local function shorten(value: number): string
	if value >= SHORTEN_FROM then
		for _, unit in UNITS do
			local size, letter = unit[1] :: number, unit[2] :: string
			if value >= size then
				-- Rounded down, so that it never looks like enough when it isn't.
				return `{math.floor(value / size * 10) / 10}{letter}`
			end
		end
	end
	return formatNumber(value)
end

local function addSpeechButton()
	local button = SideBar.addButton("🔊", Theme.BLUE, 2)
	button.Activated:Connect(function()
		Speech.setEnabled(not Speech.isEnabled())
		button.Text = if Speech.isEnabled() then "🔊" else "🔇"
		button.BackgroundColor3 = if Speech.isEnabled() then Theme.BLUE else Theme.GREY
	end)
end

local function showTotal(total: IntValue, icon: string, color: Color3, order: number)
	local setText = SideBar.addBadge(icon, color, order)
	local last = total.Value
	setText(shorten(last), false)
	total.Changed:Connect(function(value)
		setText(shorten(value), value > last)
		last = value
	end)
end

function HudController.start()
	local player = Players.LocalPlayer
	addSpeechButton()

	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local hint = Theme.createBanner(gui, "Hint", 10, 22)
	hint.Text = "⬆️ Jump!"
	hint.Visible = false

	-- Set by the server if this player's progress could not be loaded.
	local warning = Theme.createBanner(gui, "SaveWarning", 62, 16)
	warning.Text = "⚠️ 💾 Not saving. Try rejoining."
	warning.TextColor3 = Color3.fromRGB(255, 190, 190)
	local function updateWarning()
		warning.Visible = player:GetAttribute("NotSaving") == true
	end
	player:GetAttributeChangedSignal("NotSaving"):Connect(updateWarning)
	updateWarning()

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		hint.Visible = character ~= nil
			and (character:GetAttribute("PullUpStart") ~= nil or character:GetAttribute("RideKind") == "Hang")
			and Skills.isBeginner(player)
	end)

	local leaderstats = player:WaitForChild("leaderstats")
	showTotal(leaderstats:WaitForChild("Strength") :: IntValue, "💪", Theme.PINK, 1)
	showTotal(leaderstats:WaitForChild("Wins") :: IntValue, "🏆", Theme.YELLOW, 2)
end

return HudController
