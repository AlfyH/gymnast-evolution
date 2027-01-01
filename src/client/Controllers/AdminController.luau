-- Hides the admin area from players who aren't admins.
-- This is only for looks; the server checks who can use the pads.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local AREA_TAG = "AdminArea"

local AdminController = {}

function AdminController.start()
	local player = Players.LocalPlayer
	while player:GetAttribute("Admin") == nil do
		player:GetAttributeChangedSignal("Admin"):Wait()
	end
	if player:GetAttribute("Admin") then
		return
	end

	local function hide(area: Instance)
		area:Destroy()
	end
	CollectionService:GetInstanceAddedSignal(AREA_TAG):Connect(hide)
	for _, area in CollectionService:GetTagged(AREA_TAG) do
		hide(area)
	end
end

return AdminController
