-- Celebrates wins from the games in the lobby: a floating "+wins" for small ones, and fireworks
-- too for big ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = Shared:WaitForChild("Remotes")
local formatNumber = require(Shared:WaitForChild("formatNumber"))
local LandingEffects = require(script.Parent.Parent:WaitForChild("LandingEffects"))
local Speech = require(script.Parent.Parent:WaitForChild("Speech"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local popUp = require(script.Parent.Parent:WaitForChild("popUp"))

local PrizeController = {}

function PrizeController.start()
	local smallWin = Remotes:WaitForChild("SmallWin") :: RemoteEvent
	smallWin.OnClientEvent:Connect(function(position: Vector3, prize: number)
		LandingEffects.confetti(position + Vector3.yAxis * 2, Theme.YELLOW, 14)
		LandingEffects.confetti(position + Vector3.yAxis * 2, Theme.PINK, 14)
		popUp(position + Vector3.yAxis * 5, `🏆 +{formatNumber(prize)}`, Theme.YELLOW, 2)
	end)

	local celebrate = Remotes:WaitForChild("Celebrate") :: RemoteEvent
	celebrate.OnClientEvent:Connect(function(position: Vector3, prize: number)
		LandingEffects.firework(position + Vector3.yAxis * 5, Theme.YELLOW)
		LandingEffects.firework(position + Vector3.yAxis * 7, Theme.PINK)
		popUp(position + Vector3.yAxis * 4, `🏆 +{formatNumber(prize)}`, Theme.YELLOW, 2.5)
		Speech.say("Amazing! You won some trophies!")
	end)
end

return PrizeController
