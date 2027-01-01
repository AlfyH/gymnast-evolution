-- Lets players sitting on the benches by the freestyle mat cheer. CheerController animates it.
-- Bench seats are tagged "BenchSeat".
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ShowService = require(script.Parent.ShowService)

local SEAT_TAG = "BenchSeat"
local SECONDS_BETWEEN = 1.5

local CheerService = {}

function CheerService.start()
	ReplicatedStorage.Shared.Remotes.Cheer.OnServerEvent:Connect(function(player: Player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		if not character or not seat or not CollectionService:HasTag(seat, SEAT_TAG) then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local last = (character:GetAttribute("CheerStart") :: number?) or 0
		if now - last >= SECONDS_BETWEEN then
			character:SetAttribute("CheerStart", now)
			ShowService.addCheer()
		end
	end)
end

return CheerService
