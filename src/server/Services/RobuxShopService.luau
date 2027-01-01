-- Hands over what players buy with Robux, and checks which passes they own when they join.
-- The things for sale are in Config.RobuxShop.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DataService = require(script.Parent.DataService)
local ShowService = require(script.Parent.ShowService)
local Shared = ReplicatedStorage.Shared
local Passes = require(Shared.Passes)
local RobuxShop = require(Shared.Config.RobuxShop)

local CHECK_ATTEMPTS = 3
local RETRY_SECONDS = 2

local RobuxShopService = {}

local function findByKey(key: unknown): RobuxShop.Item?
	for _, item in RobuxShop do
		if item.Key == key then
			return item
		end
	end
	return nil
end

local function findById(kind: string, id: number): RobuxShop.Item?
	for _, item in RobuxShop do
		if item.Kind == kind and item.Id == id and id ~= 0 then
			return item
		end
	end
	return nil
end

local function givePass(player: Player, item: RobuxShop.Item)
	player:SetAttribute("Pass_" .. item.Key, true)
end

local function giveProduct(player: Player, item: RobuxShop.Item)
	if item.Wins then
		DataService.addWins(player, item.Wins)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			Shared.Remotes.Celebrate:FireClient(player, root.Position, item.Wins)
		end
	elseif item.Key == "StartShow" then
		ShowService.addShow()
	end
end

local function checkPasses(player: Player)
	player:WaitForChild("leaderstats") -- progress has loaded once this exists
	for _, item in RobuxShop do
		if item.Kind ~= "Pass" or item.Id == 0 then
			continue
		end
		task.spawn(function()
			for attempt = 1, CHECK_ATTEMPTS do
				local worked, owned = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Id)
				end)
				if worked then
					if owned then
						givePass(player, item)
					end
					return
				end
				if attempt == CHECK_ATTEMPTS then
					warn(`Could not check {item.Key} for {player.Name}: {owned}`)
				else
					task.wait(RETRY_SECONDS)
				end
			end
		end)
	end
end

-- Roblox asks again later, such as when the player next joins, unless this says it was granted. So
-- it only says so once the purchase is safely saved, and DataService never grants one twice.
local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local item = findById("Product", receipt.ProductId)
	if not item then
		warn(`No product in Config.RobuxShop has the Id {receipt.ProductId}`)
	end
	if player and item then
		local isSaved = DataService.applyReceipt(player, receipt.PurchaseId, function()
			giveProduct(player, item)
		end)
		if isSaved then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function RobuxShopService.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, id: number, wasPurchased: boolean)
			local item = findById("Pass", id)
			if item and wasPurchased then
				givePass(player, item)
			end
		end
	)

	Shared.Remotes.UsePass.OnServerEvent:Connect(
		function(player: Player, key: unknown, isOn: unknown)
			local item = findByKey(key)
			if item and item.CanSwitch and Passes.owns(player, item.Key) then
				DataService.setPassOff(player, item.Key, isOn ~= true)
			end
		end
	)

	-- For testing in Studio, before the real ones have been created. Passes last until the test ends.
	Shared.Remotes.TestPurchase.OnServerEvent:Connect(function(player: Player, key: unknown)
		local item = findByKey(key)
		if not RunService:IsStudio() or not item or item.Id ~= 0 then
			return
		end
		if item.Kind == "Pass" then
			givePass(player, item)
		else
			giveProduct(player, item)
		end
	end)

	Players.PlayerAdded:Connect(checkPasses)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPasses, player)
	end
end

return RobuxShopService
